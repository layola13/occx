(* T5 tools selftest (in-repo; first pass check was not).
   Covers: tool_search BM25, MCP naming/specs, multi-agent specs,
   request_permissions preparation, context tools, view_image,
   apply_patch heredoc, registry exposure, exec pipe + real PTY
   (tty=true), exec-server surface, code-mode specs. *)

module Json = Codex_tools.Codex_json
module Spec = Codex_tools.Codex_tool_spec
module Exec = Codex_tools.Codex_exec
module Extra = Codex_tools.Codex_plan_view_image_context_tools
module Search = Codex_tools.Codex_tool_search
module Mcp = Codex_tools.Codex_mcp_tools
module Agents = Codex_tools.Codex_multi_agents
module Registry = Codex_tools.Codex_registry
module Patch = Codex_tools.Codex_apply_patch

let total = ref 0
let failures = ref 0

let check name condition =
  incr total;
  if not condition then begin
    incr failures;
    Printf.printf "FAIL %s\n%!" name
  end

let check_eq name expected actual =
  incr total;
  if expected <> actual then begin
    incr failures;
    Printf.printf "FAIL %s: expected %S got %S\n%!" name expected actual
  end

let contains haystack needle =
  let n = String.length haystack and m = String.length needle in
  let rec go i = i + m <= n && (String.sub haystack i m = needle || go (i + 1)) in
  go 0

let fn_tool name description : Spec.tool_spec =
  Spec.Function
    {
      Spec.name;
      description;
      strict = false;
      defer_loading = None;
      parameters = Spec.schema_object [] None (Some (Spec.Additional_bool false));
      output_schema = None;
    }

(* ---- tool_search ---- *)
let () =
  let entries =
    List.filter_map
      (fun spec -> Search.entry_of_spec spec)
      [
        fn_tool "create_calendar_event" "Create a calendar event with attendees";
        fn_tool "send_email" "Send an email message to a recipient";
        fn_tool "read_file" "Read a file from disk";
      ]
  in
  let index = Search.build_index entries in
  (match
     Search.run_tool_search index { Search.query = "calendar event"; limit = Some 1 }
   with
   | Ok [ Spec.Loadable_namespace ns ] ->
       check_eq "tool_search top namespace" "functions" ns.Spec.name;
       (match ns.Spec.tools with
        | [ Spec.Namespace_function tool ] ->
            check_eq "tool_search top hit" "create_calendar_event" tool.Spec.name;
            check "tool_search defer_loading" (tool.Spec.defer_loading = Some true)
        | _ -> check "tool_search top shape" false)
   | _ -> check "tool_search calendar" false);
  check "tool_search empty query"
    (Search.run_tool_search index { Search.query = "  "; limit = None }
     = Error "query must not be empty");
  check "tool_search zero limit"
    (Search.run_tool_search index { Search.query = "email"; limit = Some 0 }
     = Error "limit must be greater than zero");
  check "tool_search default limit"
    (Search.tool_search_default_limit = 8);
  (* select rejection does not consume limit *)
  (match
     Search.run_tool_search
       ~select:(fun entry ->
         if contains entry.Search.search_text "calendar" then None
         else Some (Search.entry_to_loadable_spec entry))
       index
       { Search.query = "calendar email"; limit = Some 1 }
   with
   | Ok [ _ ] -> check "tool_search select skip" true
   | _ -> check "tool_search select skip" false)

(* ---- MCP naming ---- *)
let mcp_info server raw namespace name : Mcp.tool_info =
  {
    Mcp.server_name = server;
    raw_tool_name = raw;
    callable_namespace = namespace;
    callable_name = name;
    namespace_description = None;
    description = Some "does things";
    input_schema = Json.Object [ ("type", Json.String "object") ];
    output_schema = None;
    supports_parallel_tool_calls = false;
    connector_id = None;
    environment_id = None;
  }

let () =
  check_eq "sanitize" "a_b_c_d" (Mcp.sanitize_responses_api_tool_name "a.b-c d");
  check_eq "sanitize empty" "_" (Mcp.sanitize_responses_api_tool_name "");
  check_eq "sha1 empty" "da39a3ee5e6b4b0d3255bfef95601890afd80709"
    (Mcp.sha1_hex "");
  check_eq "sha1 abc" "a9993e364706816aba3e25717850c26c9cd0d89d"
    (Mcp.sha1_hex "abc");
  let normalized =
    Mcp.normalize_tools_for_model ~prefix_mcp_tool_names:true
      ~non_prefixed_mcp_tool_servers:[]
      [ mcp_info "filesystem" "read_file" "filesystem" "read_file" ]
  in
  (match normalized with
   | [ info ] ->
       check_eq "mcp prefix" "mcp__filesystem" info.Mcp.callable_namespace;
       check_eq "hook name" "mcp__filesystem__read_file"
         (Mcp.hook_tool_name (Mcp.canonical_tool_name info))
   | _ -> check "mcp normalize shape" false);
  (* collision: same sanitized name from different raw identities *)
  let colliding =
    Mcp.normalize_tools_for_model ~prefix_mcp_tool_names:true
      ~non_prefixed_mcp_tool_servers:[]
      [
        mcp_info "foo" "read.file" "foo" "read.file";
        mcp_info "foo" "read-file" "foo" "read-file";
      ]
  in
  (match colliding with
   | [ a; b ] ->
       check "mcp collision disambiguated"
         (a.Mcp.callable_name <> b.Mcp.callable_name);
       check "mcp collision hash suffix"
         (contains a.Mcp.callable_name "_" && String.length a.Mcp.callable_name > 9)
   | _ -> check "mcp collision shape" false);
  (* long names fit 128 budget *)
  let long =
    Mcp.normalize_tools_for_model ~prefix_mcp_tool_names:true
      ~non_prefixed_mcp_tool_servers:[]
      [ mcp_info (String.make 100 's') (String.make 100 't')
          (String.make 100 's') (String.make 100 't') ]
  in
  (match long with
   | [ info ] ->
       check "mcp name budget"
         (String.length info.Mcp.callable_namespace
          + String.length info.Mcp.callable_name
          + 2
          <= 128)
   | _ -> check "mcp long shape" false);
  (* parse_mcp_tool inserts properties *)
  let definition = Mcp.parse_mcp_tool (mcp_info "s" "t" "s" "t") in
  check "mcp definition properties"
    (definition.Mcp.input_schema.Spec.properties = Some []);
  check "mcp output schema"
    (match definition.Mcp.output_schema with
     | Some schema -> contains (Json.to_string schema) "structuredContent"
     | None -> false);
  (* resource specs *)
  (match Mcp.create_read_mcp_resource_tool Mcp.Mcp_utils true false with
   | Spec.Namespace ns ->
       check_eq "resource namespace" "mcp_utils" ns.Spec.name;
       check "resource env id"
         (contains (Json.to_string (Spec.spec_to_json (Spec.Namespace ns)))
            "environment_id")
   | _ -> check "resource spec shape" false);
  check "resource namespace lookup"
    (Mcp.mcp_resource_tool_namespace_of_name "read_mcp_resource"
     = Some "mcp_utils");
  (* plugin discovery *)
  let entries =
    Mcp.collect_request_plugin_install_entries
      [
        Mcp.Discoverable_connector
          { Mcp.id = "c1"; name = "Gmail"; description = None; install_url = None };
      ]
  in
  (match entries with
   | [ entry ] ->
       check "discovery entry"
         (entry.Mcp.tool_type = Mcp.Connector && not entry.Mcp.has_skills)
   | _ -> check "discovery shape" false);
  check "tui filter drops plugins"
    (Mcp.filter_discoverable_tools_for_client
       [
         Mcp.Discoverable_plugin
           {
             Mcp.id = "p";
             remote_plugin_id = None;
             name = "P";
             description = None;
             has_skills = false;
             mcp_server_names = [];
             app_connector_ids = [];
           };
       ]
       (Some "codex-tui")
     = [])

(* ---- multi-agent specs ---- *)
let () =
  (match Agents.create_spawn_agent_tool_v1 Agents.default_spawn_agent_tool_options with
   | Spec.Namespace ns ->
       check_eq "v1 namespace" "multi_agent_v1" ns.Spec.name
   | _ -> check "v1 spawn shape" false);
  (match Agents.create_spawn_agent_tool_v2 Agents.default_spawn_agent_tool_options with
   | Spec.Function tool ->
       check_eq "v2 spawn name" "spawn_agent" tool.Spec.name;
       check "v2 spawn required"
         (tool.Spec.parameters.Spec.required = Some [ "task_name"; "message" ])
   | _ -> check "v2 spawn shape" false);
  check "wait clamp"
    (Agents.clamp_wait_timeout Agents.default_wait_agent_timeout_options 1
     = Agents.min_wait_timeout_ms);
  check "agent tool names" (List.length Agents.v2_tool_names = 6)

(* ---- request_permissions ---- *)
let () =
  (match
     Exec.parse_request_permissions_args
       {|{"reason":"need it","permissions":{"network":{"enabled":true}}}|}
   with
   | Ok args -> check "reqperm network" (args.Exec.reason = Some "need it")
   | Error e -> check ("reqperm parse: " ^ e) false);
  check "reqperm empty"
    (Exec.parse_request_permissions_args {|{"permissions":{}}|}
     = Error "request_permissions requires at least one permission");
  (match
     Exec.parse_request_permissions_args
       {|{"permissions":{"file_system":{"read":["/tmp/a"],"write":["/tmp/b"]}}}|}
   with
   | Ok args ->
       let json = Json.to_string args.Exec.permissions_json in
       check "reqperm legacy entries"
         (contains json "\"entries\"" && contains json "\"access\":\"read\"")
   | Error e -> check ("reqperm legacy: " ^ e) false);
  check "reqperm duplicate env"
    (Exec.parse_request_permissions_args
       {|{"environment_id":"a","environmentId":"b","permissions":{"network":{"enabled":true}}}|}
     = Error "duplicate field `environment_id`")

(* ---- context tools ---- *)
let () =
  check_eq "tokens left" "You have 42 tokens left in this context window."
    (Extra.render_tokens_left (Some 42));
  check_eq "tokens unknown"
    "You have unknown tokens left in this context window."
    (Extra.render_tokens_left None);
  check "new context disabled"
    (Extra.run_new_context_window ~resets_enabled:false
     = Error "Context resets are disabled for this thread.");
  check "curr time format" (contains (Extra.format_current_time_utc ()) "UTC");
  (match Extra.run_sleep { Extra.duration_ms = 1 } with
   | Ok text -> check "sleep output" (contains text "Sleep completed.")
   | Error _ -> check "sleep output" false)

(* ---- view_image ---- *)
let () =
  let dir = Filename.temp_file "occx-tools-test" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o755;
  let png = Filename.concat dir "x.png" in
  let oc = open_out_bin png in
  output_string oc "\x89PNG\r\n\x1a\nrest";
  close_out oc;
  (match
     Extra.run_view_image ~cwd:dir
       { Extra.path = "x.png"; detail = None; environment_id = None }
   with
   | Ok output ->
       check "view_image data url"
         (contains output.Extra.image_url "data:image/png;base64,")
   | Error e -> check ("view_image: " ^ e) false);
  check "view_image bad detail"
    (match
       Extra.run_view_image ~cwd:dir
         { Extra.path = "x.png"; detail = Some "low"; environment_id = None }
     with
     | Error message -> contains message "only supports `high` or `original`"
     | Ok _ -> false);
  Sys.remove png;
  Unix.rmdir dir

(* ---- apply_patch heredoc ---- *)
let () =
  let script =
    "apply_patch <<'PATCH'\n*** Begin Patch\n*** End Patch\nPATCH\n"
  in
  (match Patch.extract_heredoc_body script with
   | Some body -> check "heredoc body" (contains body "*** Begin Patch")
   | None -> check "heredoc body" false);
  check "heredoc absent" (Patch.extract_heredoc_body "echo hi" = None)

(* ---- registry exposure ---- *)
let () =
  let registry = Registry.create_registry () in
  let handler name : Registry.handler =
    {
      Registry.tool_name = Spec.plain name;
      spec = fn_tool name "d";
      supports_parallel_tool_calls = true;
      handle = (fun _ -> Ok { Registry.text = "ok"; success = Some true });
    }
  in
  Registry.register_trusted_with_exposure registry (handler "visible")
    Registry.Direct;
  Registry.register_trusted_with_exposure registry (handler "deferred_tool")
    Registry.Deferred;
  check "model visible count"
    (List.length (Registry.model_visible_specs registry) = 1);
  check "deferred count"
    (List.length (Registry.deferred_handlers registry) = 1);
  check_eq "fatal error wording" "Fatal error: boom"
    (Registry.function_call_error_to_string (Registry.Fatal "boom"))

(* ---- exec pipe + PTY ---- *)
let exec_args cmd tty : Exec.exec_command_args =
  {
    Exec.cmd;
    workdir = None;
    shell = Some "/bin/sh";
    login = Some false;
    tty;
    yield_time_ms = 5000;
    timeout_ms = None;
    max_output_tokens = None;
    sandbox_permissions = None;
    additional_permissions = None;
    justification = None;
    prefix_rule = None;
    environment_id = None;
  }

let () =
  let manager = Exec.create_manager () in
  (match
     Exec.run_exec_command manager ~cwd:(Sys.getcwd ())
       ~allow_login_shell:false (exec_args "echo pipe-ok; echo $TERM" false)
   with
   | Ok output ->
       check "pipe output" (contains output.Exec.raw_output "pipe-ok");
       check "unified env TERM=dumb" (contains output.Exec.raw_output "dumb");
       check "pipe exit" (output.Exec.exit_code = Some 0)
   | Error e -> check ("pipe exec: " ^ Exec.exec_error_to_string e) false);
  (* tty=true: real PTY — child sees a terminal, write_stdin
     delivers keystrokes, interrupt byte works. *)
  let manager = Exec.create_manager () in
  (match
     Exec.run_exec_command manager ~cwd:(Sys.getcwd ())
       ~allow_login_shell:false
       (exec_args "test -t 0 && echo is-tty; read line; echo got:$line" true)
   with
   | Ok output -> (
       check "pty is-tty" (contains output.Exec.raw_output "is-tty");
       match output.Exec.process_id with
       | Some session_id -> (
           match
             Exec.run_write_stdin manager
               {
                 Exec.session_id;
                 chars = "hello\n";
                 yield_time_ms = 5000;
                 max_output_tokens = None;
               }
           with
           | Ok output2 ->
               check "pty write_stdin echo"
                 (contains output2.Exec.raw_output "got:hello");
               check "pty exit" (output2.Exec.exit_code = Some 0)
           | Error e ->
               check ("pty write_stdin: " ^ Exec.exec_error_to_string e) false)
       | None -> check "pty session id" false)
   | Error e -> check ("pty exec: " ^ Exec.exec_error_to_string e) false);
  (* interrupt a tty sleep with \003 *)
  let manager = Exec.create_manager () in
  (match
     Exec.run_exec_command manager ~cwd:(Sys.getcwd ())
       ~allow_login_shell:false
       { (exec_args "sleep 30" true) with Exec.yield_time_ms = 300 }
   with
   | Ok output -> (
       match output.Exec.process_id with
       | Some session_id -> (
           match
             Exec.run_write_stdin manager
               {
                 Exec.session_id;
                 chars = "\003";
                 yield_time_ms = 5000;
                 max_output_tokens = None;
               }
           with
           | Ok output2 ->
               check "pty interrupt exits" (output2.Exec.exit_code <> None)
           | Error e ->
               check ("pty interrupt: " ^ Exec.exec_error_to_string e) false)
       | None -> check "pty interrupt session" false)
   | Error e -> check ("pty sleep: " ^ Exec.exec_error_to_string e) false)

(* ---- exec-server surface + code mode ---- *)
let () =
  check "exec-server methods"
    (List.length Codex_tools.Codex_exec_server_surface.all_methods = 32);
  check_eq "code mode name" "mcp__foo__bar"
    (Codex_tools.Codex_code_mode_tools.code_mode_name_for_tool_name
       (Spec.namespaced "mcp__foo" "bar"));
  (match Codex_tools.Codex_code_mode_tools.create_wait_tool () with
   | Spec.Function tool -> check_eq "wait tool" "wait" tool.Spec.name
   | _ -> check "wait shape" false)

let () =
  Printf.printf "codex_tools_selftest: %d/%d passed\n%!"
    (!total - !failures) !total;
  if !failures > 0 then exit 1
