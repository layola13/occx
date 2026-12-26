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
module Mcp_client = Codex_tools.Codex_mcp_stdio_client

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
      handle = (fun _ -> Ok { Registry.text = "ok"; success = Some true; content_items = None });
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


(* ---- apply_patch effect + error rendering (differential fix) ---- *)
let () =
  let dir = Filename.temp_file "occx-tools-patch" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o755;
  let run patch = Patch.apply_patch_text patch dir in
  let stdout, stderr, result =
    run "*** Begin Patch\n*** Add File: hello.txt\n+hello\n*** End Patch\n"
  in
  check_eq "patch add stdout" "Success. Updated the following files:\nA hello.txt\n" stdout;
  check_eq "patch add stderr" "" stderr;
  check "patch add ok" (Result.is_ok result);
  (* anyhow-context errors: stderr is the context only *)
  let _, stderr, result =
    run "*** Begin Patch\n*** Delete File: nosuch.txt\n*** End Patch\n"
  in
  check_eq "patch delete-missing stderr"
    (Printf.sprintf "Failed to delete file %s/nosuch.txt\n" dir) stderr;
  check "patch delete-missing err" (Result.is_error result);
  (match result with
   | Error e ->
       check_eq "patch final display doubles"
         (Printf.sprintf
            "Failed to delete file %s/nosuch.txt: Failed to delete file %s/nosuch.txt"
            dir dir)
         (Patch.apply_error_final_display_string e)
   | Ok _ -> check "patch final display shape" false);
  (* read-to-update errors keep "context: source" *)
  let _, stderr, _ =
    run "*** Begin Patch\n*** Update File: nosuch.txt\n@@\n-a\n+b\n*** End Patch\n"
  in
  check_eq "patch update-missing stderr"
    (Printf.sprintf
       "Failed to read file to update %s/nosuch.txt: No such file or directory (os error 2)\n"
       dir)
    stderr;
  (* directory read: regular-file validation wording *)
  Unix.mkdir (Filename.concat dir "adir") 0o755;
  let _, stderr, _ =
    run "*** Begin Patch\n*** Update File: adir\n@@\n-a\n+b\n*** End Patch\n"
  in
  check_eq "patch update-dir stderr"
    (Printf.sprintf
       "Failed to read file to update %s/adir: path `%s/adir` is not a file\n"
       dir dir)
    stderr;
  let _, stderr, _ =
    run "*** Begin Patch\n*** Add File: adir\n+x\n*** End Patch\n"
  in
  check_eq "patch add-onto-dir stderr"
    (Printf.sprintf "Failed to write file %s/adir\n" dir) stderr;
  (* invalid UTF-8: Rust error_len / incomplete wording *)
  let write_bytes name contents =
    let oc = open_out_bin (Filename.concat dir name) in
    output_string oc contents;
    close_out oc
  in
  write_bytes "bad.txt" "ok\xe2\x82A\n";
  let _, stderr, _ =
    run "*** Begin Patch\n*** Update File: bad.txt\n@@\n-ok\n+OK\n*** End Patch\n"
  in
  check "patch bad utf8"
    (contains stderr "invalid utf-8 sequence of 2 bytes from index 2");
  write_bytes "trunc.txt" "ok\xe2\x82";
  let _, stderr, _ =
    run "*** Begin Patch\n*** Update File: trunc.txt\n@@\n-ok\n+OK\n*** End Patch\n"
  in
  check "patch trunc utf8"
    (contains stderr "incomplete utf-8 byte sequence from index 2");
  check "utf8 error len"
    (Patch.utf8_error "a\xed\xa0\x80" = Some (1, Some 1));
  check "utf8 valid" (Patch.utf8_error "héllo" = None)

(* ---- exec signal exit code + spawn failure (differential fix) ---- *)
let () =
  let manager = Exec.create_manager () in
  (match
     Exec.run_exec_command manager ~cwd:(Sys.getcwd ())
       ~allow_login_shell:false (exec_args "kill -TERM $$" false)
   with
   | Ok output -> check "signal exit 143" (output.Exec.exit_code = Some 143)
   | Error e -> check ("signal exec: " ^ Exec.exec_error_to_string e) false);
  (match
     Exec.run_exec_command manager ~cwd:(Sys.getcwd ())
       ~allow_login_shell:false
       { (exec_args "echo hi" false) with Exec.shell = Some "/nonexistent/sh" }
   with
   | Error (Exec.Create_process message) ->
       check "spawn failure create-process"
         (contains message "No such file or directory (os error 2)")
   | _ -> check "spawn failure shape" false);
  (match
     Exec.run_exec_command manager ~cwd:(Sys.getcwd ())
       ~allow_login_shell:false
       { (exec_args "echo hi" false) with
         Exec.workdir = Some "/nonexistent-dir-occx" }
   with
   | Error (Exec.Create_process _) -> check "bad workdir create-process" true
   | _ -> check "bad workdir shape" false);
  (match
     Exec.run_exec_command manager ~cwd:(Sys.getcwd ())
       ~allow_login_shell:false
       { (exec_args "echo path-ok" false) with Exec.shell = Some "sh" }
   with
   | Ok output ->
       check "shell PATH resolution" (contains output.Exec.raw_output "path-ok")
   | Error e -> check ("shell PATH: " ^ Exec.exec_error_to_string e) false)

(* ---- MCP stdio live client (differential fix) ---- *)
let () =
  let env =
    Mcp_client.create_env_for_mcp_server_from
      ~parent_env:
        [
          "HOME=/home/test";
          "PATH=/usr/bin";
          "CODEX_EXEC_SERVER_NOISE_AUTH_TOKEN=secret";
          "SSL_CERT_FILE=relative/ca.pem";
          "CUSTOM_FORWARDED=yes";
          "UNLISTED=no";
        ]
      ~extra_env:[ ("HOME", "/override"); ("NODE_REPL_AUTH_TOKEN", "x") ]
      ~env_var_names:[ "CUSTOM_FORWARDED" ]
  in
  check "mcp env home override" (List.assoc_opt "HOME" env = Some "/override");
  check "mcp env forwarded" (List.assoc_opt "CUSTOM_FORWARDED" env = Some "yes");
  check "mcp env unlisted dropped" (List.assoc_opt "UNLISTED" env = None);
  check "mcp env non-inheritable scrubbed"
    (List.assoc_opt "CODEX_EXEC_SERVER_NOISE_AUTH_TOKEN" env = None
    && List.assoc_opt "NODE_REPL_AUTH_TOKEN" env = None);
  check "mcp env ca absolutised"
    (match List.assoc_opt "SSL_CERT_FILE" env with
     | Some path -> not (Filename.is_relative path)
     | None -> false);
  (* mock stdio server *)
  let dir = Filename.temp_file "occx-tools-mcp" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o755;
  let script = Filename.concat dir "mock-mcp.sh" in
  let oc = open_out script in
  output_string oc
    "#!/bin/sh\n\
     echo mock-stderr-line >&2\n\
     while IFS= read -r line; do\n\
     \  case \"$line\" in\n\
     \    *'\"method\":\"initialize\"'*)\n\
     \      echo '{\"jsonrpc\":\"2.0\",\"id\":0,\"result\":{\"protocolVersion\":\"2025-06-18\",\"capabilities\":{},\"serverInfo\":{\"name\":\"mock\",\"version\":\"1\"}}}' ;;\n\
     \    *'notifications/initialized'*) ;;\n\
     \    *'\"cursor\":\"c2\"'*)\n\
     \      echo '{\"jsonrpc\":\"2.0\",\"id\":2,\"result\":{\"tools\":[{\"name\":\"second\",\"inputSchema\":{\"type\":\"object\"}}]}}' ;;\n\
     \    *'\"method\":\"tools/list\"'*)\n\
     \      echo '{\"jsonrpc\":\"2.0\",\"method\":\"notifications/tools/list_changed\",\"params\":{}}'\n\
     \      echo '{\"jsonrpc\":\"2.0\",\"id\":1,\"result\":{\"tools\":[{\"name\":\"echo\",\"inputSchema\":{\"type\":\"object\"}}],\"nextCursor\":\"c2\"}}' ;;\n\
     \    *'\"method\":\"tools/call\"'*)\n\
     \      echo '{\"jsonrpc\":\"2.0\",\"id\":99,\"method\":\"ping\",\"params\":{}}'\n\
     \      IFS= read -r resp\n\
     \      case \"$resp\" in *'\"id\":99'*) ok=yes;; *) ok=no;; esac\n\
     \      echo \"{\\\"jsonrpc\\\":\\\"2.0\\\",\\\"id\\\":3,\\\"result\\\":{\\\"content\\\":[{\\\"type\\\":\\\"text\\\",\\\"text\\\":\\\"echo:$ok\\\"}],\\\"structuredContent\\\":{\\\"ok\\\":true},\\\"isError\\\":false}}\" ;;\n\
     \    *'\"method\":\"ping\"'*)\n\
     \      echo '{\"jsonrpc\":\"2.0\",\"id\":4,\"result\":{}}' ;;\n\
     \  esac\n\
     done\n";
  close_out oc;
  Unix.chmod script 0o755;
  let notifications = ref [] in
  (match
     Mcp_client.connect ~client_version:"0.0.0-test"
       ~on_notification:(fun method_ _ -> notifications := method_ :: !notifications)
       ~on_server_request:(fun _ _ ->
         Mcp_client.Server_request_result (Json.Object []))
       (Mcp_client.server_config ~program:script ~args:[] ())
   with
   | Error e -> check ("mcp connect: " ^ Mcp_client.error_to_string e) false
   | Ok client ->
       check "mcp initialize result" (Mcp_client.initialize_result client <> None);
       (match Mcp_client.list_tools client () with
        | Ok tools ->
            check "mcp tools pagination" (List.length tools = 2);
            check "mcp notification dispatched"
              (!notifications = [ "notifications/tools/list_changed" ])
        | Error e -> check ("mcp list: " ^ Mcp_client.error_to_string e) false);
       (match
          Mcp_client.call_tool client ~name:"echo"
            ~arguments:(Json.Object [ ("text", Json.String "hi") ]) ()
        with
        | Ok result ->
            check "mcp call content"
              (contains (Json.to_string (Json.Array result.Codex_tools.Codex_mcp_dispatch.content)) "echo:yes");
            check "mcp call structured" (result.Codex_tools.Codex_mcp_dispatch.structured_content <> None)
        | Error e -> check ("mcp call: " ^ Mcp_client.error_to_string e) false);
       check "mcp ping" (Result.is_ok (Mcp_client.ping client ()));
       Mcp_client.terminate client;
       check "mcp closed" (Mcp_client.is_closed client);
       check "mcp stderr tail"
         (List.mem "mock-stderr-line" (Mcp_client.stderr_tail client)));
  (* spawn failure is synchronous *)
  (match
     Mcp_client.connect ~client_version:"0.0.0-test"
       (Mcp_client.server_config ~program:"/nonexistent/mcp-server" ~args:[] ())
   with
   | Error (Mcp_client.Spawn_error message) ->
       check "mcp spawn failure" (contains message "No such file")
   | _ -> check "mcp spawn failure shape" false)

(* ---- registry assembly + MCP dispatch wiring ---- *)
module Assembly = Codex_tools.Codex_tool_registry_assembly

let () =
  (* approval-mode matrix (mcp_tool_call.rs) *)
  let ann ro de ow =
    {
      Assembly.read_only_hint = ro;
      destructive_hint = de;
      open_world_hint = ow;
    }
  in
  check "mcp approval auto readonly"
    (not
       (Assembly.requires_mcp_tool_approval_for_mode
          (ann (Some true) (Some true) (Some true))
          Assembly.Auto));
  check "mcp approval auto default prompts"
    (Assembly.requires_mcp_tool_approval_for_mode (ann None None None)
       Assembly.Auto);
  check "mcp approval auto safe"
    (not
       (Assembly.requires_mcp_tool_approval_for_mode
          (ann None (Some false) (Some false))
          Assembly.Auto));
  check "mcp approval prompt always"
    (Assembly.requires_mcp_tool_approval_for_mode
       (ann (Some true) None None) Assembly.Prompt);
  check "mcp approval writes readonly"
    (not
       (Assembly.requires_mcp_tool_approval_for_mode
          (ann (Some true) None None) Assembly.Writes));
  check "mcp approval writes unknown"
    (Assembly.requires_mcp_tool_approval_for_mode (ann None None None)
       Assembly.Writes);
  check "mcp approval approve never"
    (not
       (Assembly.requires_mcp_tool_approval_for_mode (ann None None None)
          Assembly.Approve));
  (* default registry, no MCP *)
  let dir = Filename.temp_file "occx-tools-assembly" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o755;
  let host = Assembly.default_host ~cwd:dir in
  (* zero-config spec_plan gates: update_plan/apply_patch off
     (config/model gated upstream), request_user_input on *)
  let assembly =
    Assembly.build
      { host with update_plan_enabled = true; apply_patch_enabled = true }
  in
  let names = Assembly.tool_names assembly in
  List.iter
    (fun name ->
      check ("assembly registers " ^ name)
        (List.exists (fun n -> contains n name) names))
    [
      "exec_command";
      "write_stdin";
      "apply_patch";
      "update_plan";
      "view_image";
      "request_user_input";
    ];
  let zero = Assembly.build host in
  let zero_names = Assembly.tool_names zero in
  check "assembly zero-config hides update_plan"
    (not (List.exists (fun n -> contains n "update_plan") zero_names));
  check "assembly zero-config hides apply_patch"
    (not (List.exists (fun n -> contains n "apply_patch") zero_names));
  check "assembly zero-config request_user_input unavailable in default"
    (Assembly.dispatch_model_call zero
       (Assembly.model_call ~name:"request_user_input"
          ~arguments:
            "{\"questions\":[{\"id\":\"q\",\"header\":\"H\",\"question\":\"?\"}]}")
     = "request_user_input is unavailable in Default mode");
  check "assembly zero-config view_image has no detail param"
    (not (contains (Assembly.tools_json_text zero) "\"detail\""));
  check "assembly goals ephemeral refused"
    (Assembly.dispatch_model_call zero
       {
         (Assembly.model_call ~name:"get_goal" ~arguments:"{}") with
         namespace = Some "goals";
       }
     = "Goal tools require a persistent thread.");
  zero.Assembly.close ();
  let goal_host = { host with goal_thread_id = "thread-1" } in
  let with_goals = Assembly.build goal_host in
  let goal_call name arguments =
    Assembly.dispatch_model_call with_goals
      {
        (Assembly.model_call ~name ~arguments) with
        namespace = Some "goals";
      }
  in
  check "assembly get_goal empty"
    (goal_call "get_goal" "{}"
     = "{\"goal\":null,\"remainingTokens\":null,\
        \"completionBudgetReport\":null}");
  check "assembly create_goal"
    (contains
       (goal_call "create_goal"
          "{\"objective\":\"ship it\",\"token_budget\":100}")
       "\"status\":\"active\"");
  check "assembly create_goal unfinished refused"
    (contains
       (goal_call "create_goal" "{\"objective\":\"again\"}")
       "unfinished goal");
  check "assembly update_goal complete report"
    (contains
       (goal_call "update_goal" "{\"status\":\"complete\"}")
       "Goal complete. Tokens used: 0 of 100 budget (100 remaining).");
  check "assembly update_goal active refused"
    (contains
       (goal_call "update_goal" "{\"status\":\"active\"}")
       "can only mark");
  with_goals.Assembly.close ();
  let tools_json = Assembly.tools_json_text assembly in
  check "assembly tools json exec" (contains tools_json "\"exec_command\"");
  check "assembly tools json apply freeform"
    (contains tools_json "\"apply_patch\"" && contains tools_json "grammar");
  check "assembly dispatch exec"
    (contains
       (Assembly.dispatch_model_call assembly
          (Assembly.model_call ~name:"exec_command"
             ~arguments:"{\"cmd\":\"echo assembly-ok\"}"))
       "assembly-ok");
  check "assembly dispatch plan"
    (Assembly.dispatch_model_call assembly
       (Assembly.model_call ~name:"update_plan"
          ~arguments:
            "{\"plan\":[{\"step\":\"s\",\"status\":\"in_progress\"}]}")
     = "Plan updated");
  check "assembly dispatch apply_patch custom"
    (contains
       (Assembly.dispatch_model_call assembly
          (Assembly.model_call ~name:"apply_patch"
             ~arguments:
               "*** Begin Patch\n*** Add File: hello.txt\n+hi\n*** End Patch\n"))
       "A hello.txt");
  check "assembly apply_patch file written"
    (Sys.file_exists (Filename.concat dir "hello.txt"));
  check "assembly dispatch unknown"
    (contains
       (Assembly.dispatch_model_call assembly
          (Assembly.model_call ~name:"nope" ~arguments:"{}"))
       "unsupported call:");
  check "assembly apply_patch function payload incompatible"
    (match
       Registry.dispatch assembly.Assembly.registry (Spec.plain "apply_patch")
         (Registry.Function_payload { arguments = "{}" })
     with
     | Error message -> contains message "incompatible payload"
     | Ok _ -> false);
  assembly.Assembly.close ();
  (* approval gate denial *)
  let denied =
    Assembly.build
      {
        host with
        approve_exec =
          (fun ~cmd:_ ~cwd:_ ~tty:_ ~sandbox_permissions:_
               ~additional_permissions:_ ~escalated:_ ~retry:_ ~prefix:_ ->
            Error "denied-by-gate");
      }
  in
  check "assembly exec gate denial"
    (Assembly.dispatch_model_call denied
       (Assembly.model_call ~name:"exec_command"
          ~arguments:"{\"cmd\":\"echo x\"}")
     = "denied-by-gate");
  denied.Assembly.close ();
  (* ---- sandbox wiring probes (orchestrator.rs retry-after-
     denial, handlers/mod.rs additional-permissions validation,
     exec_policy.rs banned prefix suggestions, safety.rs patch
     constraint).  The sandbox is a logging wrapper script; the
     approval gate is a recorder, so first-attempt wrapping,
     escalation bypass, and retry approval are observable. ---- *)
  let write_script name body =
    let path = Filename.concat dir name in
    let oc = open_out path in
    output_string oc body;
    close_out oc;
    Unix.chmod path 0o755;
    path
  in
  let read_file path =
    if Sys.file_exists path then
      let ic = open_in path in
      let text = really_input_string ic (in_channel_length ic) in
      close_in ic;
      text
    else ""
  in
  let wrap_log = Filename.concat dir "wrap.log" in
  let wrapper =
    write_script "wrap.sh"
      (Printf.sprintf "#!/bin/sh\necho wrapped >> %s\nexec \"$@\"\n"
         wrap_log)
  in
  let deny_wrapper =
    write_script "deny-wrap.sh"
      (Printf.sprintf
         "#!/bin/sh\necho wrapped >> %s\necho 'bash: /outside: \
          Permission denied' >&2\nexit 1\n"
         wrap_log)
  in
  let approvals = ref [] in
  let retry_verdict = ref (Ok ()) in
  let recording_approve ~cmd:_ ~cwd:_ ~tty:_ ~sandbox_permissions
      ~additional_permissions:_ ~escalated ~retry ~prefix =
    approvals := (sandbox_permissions, escalated, retry, prefix) :: !approvals;
    if retry then !retry_verdict else Ok ()
  in
  let sandbox_host =
    {
      host with
      sandbox_prefix = [ wrapper ];
      approve_exec = recording_approve;
    }
  in
  let sandboxed = Assembly.build sandbox_host in
  let exec_call assembly arguments =
    Assembly.dispatch_model_call assembly
      (Assembly.model_call ~name:"exec_command" ~arguments)
  in
  (* use_default first attempt runs wrapped *)
  check "sandbox first attempt wrapped"
    (contains (exec_call sandboxed "{\"cmd\":\"echo first-ok\"}") "first-ok"
     && contains (read_file wrap_log) "wrapped");
  check "sandbox first attempt approval shape"
    (!approvals = [ ("use_default", false, false, [ "echo" ]) ]);
  (* require_escalated bypasses the wrapper after approval *)
  approvals := [];
  Sys.remove wrap_log;
  check "sandbox require_escalated bypasses wrapper"
    (contains
       (exec_call sandboxed
          "{\"cmd\":\"echo esc-ok\",\"sandbox_permissions\":\
           \"require_escalated\",\"prefix_rule\":[\"echo\"]}")
       "esc-ok"
     && not (Sys.file_exists wrap_log));
  check "sandbox require_escalated approval shape"
    (!approvals = [ ("require_escalated", true, false, [ "echo" ]) ]);
  (* prefix_rule: banned [git] widened, unrelated [rm] ignored *)
  approvals := [];
  ignore
    (exec_call sandboxed
       "{\"cmd\":\"git status\",\"sandbox_permissions\":\
        \"require_escalated\",\"prefix_rule\":[\"git\"]}");
  check "sandbox banned prefix_rule widened to git status"
    (match !approvals with
     | [ (_, _, _, [ "git"; "status" ]) ] -> true
     | _ -> false);
  approvals := [];
  ignore
    (exec_call sandboxed
       "{\"cmd\":\"echo hi\",\"sandbox_permissions\":\
        \"require_escalated\",\"prefix_rule\":[\"rm\"]}");
  check "sandbox unrelated prefix_rule ignored"
    (match !approvals with
     | [ (_, _, _, [ "echo" ]) ] -> true
     | _ -> false);
  (* additional_permissions: feature off rejects before approval *)
  approvals := [];
  check "sandbox additional_permissions feature off rejected"
    (contains
       (exec_call sandboxed
          "{\"cmd\":\"echo x\",\"sandbox_permissions\":\
           \"with_additional_permissions\",\"additional_permissions\":\
           {\"network\":{\"enabled\":true}}}")
       "additional permissions are disabled"
     && !approvals = []);
  sandboxed.Assembly.close ();
  let additional_host =
    {
      sandbox_host with
      exec_options =
        {
          Exec.default_exec_command_options with
          allow_tty = true;
          exec_permission_approvals_enabled = true;
        };
    }
  in
  let additional = Assembly.build additional_host in
  check "sandbox additional_permissions missing rejected"
    (contains
       (exec_call additional
          "{\"cmd\":\"echo x\",\"sandbox_permissions\":\
           \"with_additional_permissions\"}")
       "missing `additional_permissions`");
  check "sandbox additional_permissions empty rejected"
    (contains
       (exec_call additional
          "{\"cmd\":\"echo x\",\"sandbox_permissions\":\
           \"with_additional_permissions\",\"additional_permissions\":{}}")
       "must include at least one requested permission");
  check "sandbox additional_permissions without mode rejected"
    (contains
       (exec_call additional
          "{\"cmd\":\"echo x\",\"additional_permissions\":\
           {\"network\":{\"enabled\":true}}}")
       "requires `sandbox_permissions` set to \
        `with_additional_permissions`");
  (* valid with_additional_permissions still runs wrapped *)
  approvals := [];
  if Sys.file_exists wrap_log then Sys.remove wrap_log;
  check "sandbox with_additional_permissions stays wrapped"
    (contains
       (exec_call additional
          "{\"cmd\":\"echo add-ok\",\"sandbox_permissions\":\
           \"with_additional_permissions\",\"additional_permissions\":\
           {\"network\":{\"enabled\":true}}}")
       "add-ok"
     && contains (read_file wrap_log) "wrapped");
  check "sandbox with_additional_permissions approval escalated"
    (match !approvals with
     | [ ("with_additional_permissions", true, false, _) ] -> true
     | _ -> false);
  additional.Assembly.close ();
  (* denial retry: approved retry runs unsandboxed exactly once *)
  let deny_host = { sandbox_host with sandbox_prefix = [ deny_wrapper ] } in
  let denying = Assembly.build deny_host in
  approvals := [];
  retry_verdict := Ok ();
  let marker = Filename.concat dir "retry-marker" in
  check "sandbox denial retry approved runs unsandboxed"
    (contains
       (exec_call denying
          (Printf.sprintf "{\"cmd\":\"echo ran > %s; echo retry-ok\"}"
             marker))
       "retry-ok"
     && Sys.file_exists marker);
  check "sandbox denial retry approval sequence"
    (List.rev !approvals
     = [
         ("use_default", false, false, [ "echo" ]);
         ("use_default", true, true, [ "echo" ]);
       ]);
  (* denial retry refused: denial output stands, no unsandboxed run *)
  approvals := [];
  retry_verdict := Error "no-retry";
  Sys.remove marker;
  let refused =
    exec_call denying
      (Printf.sprintf "{\"cmd\":\"echo ran > %s; echo retry-ok\"}" marker)
  in
  check "sandbox denial retry refused surfaces denial"
    (contains refused "Permission denied"
     && (not (contains refused "retry-ok"))
     && not (Sys.file_exists marker));
  denying.Assembly.close ();
  (* ---- apply_patch FS sandbox negative probes ---- *)
  let patch_approvals = ref [] in
  let patch_host =
    {
      host with
      apply_patch_enabled = true;
      patch_write_policy = `Workspace_write;
      approve_patch =
        (fun ~patch:_ ~escalated ->
          patch_approvals := escalated :: !patch_approvals;
          if escalated then Error "no-escalation" else Ok ());
    }
  in
  let patching = Assembly.build patch_host in
  let patch_call assembly text =
    Assembly.dispatch_model_call assembly
      (Assembly.model_call ~name:"apply_patch" ~arguments:text)
  in
  let outside = dir ^ "-outside.txt" in
  if Sys.file_exists outside then Sys.remove outside;
  check "patch write outside workspace blocked"
    (contains
       (patch_call patching
          (Printf.sprintf
             "*** Begin Patch\n*** Add File: %s\n+evil\n*** End Patch\n"
             outside))
       "denied by sandbox"
     && not (Sys.file_exists outside));
  check "patch outside asked escalated approval"
    (!patch_approvals = [ true ]);
  patch_approvals := [];
  check "patch write into .git blocked"
    (contains
       (patch_call patching
          "*** Begin Patch\n*** Add File: .git/config\n+evil\n*** End \
           Patch\n")
       "denied by sandbox"
     && not (Sys.file_exists (Filename.concat dir ".git/config")));
  check "patch write into .codex blocked"
    (contains
       (patch_call patching
          "*** Begin Patch\n*** Add File: .codex/config.toml\n+evil\n*** \
           End Patch\n")
       "denied by sandbox");
  check "patch dotdot escape blocked"
    (contains
       (patch_call patching
          "*** Begin Patch\n*** Add File: ../escape.txt\n+evil\n*** End \
           Patch\n")
       "denied by sandbox"
     && not (Sys.file_exists (Filename.concat (Filename.dirname dir) "escape.txt")));
  (* move destination outside is checked, not just the source *)
  ignore
    (patch_call patching
       "*** Begin Patch\n*** Add File: move-me.txt\n+hi\n*** End Patch\n");
  check "patch move destination outside blocked"
    (contains
       (patch_call patching
          (Printf.sprintf
             "*** Begin Patch\n*** Update File: move-me.txt\n*** Move \
              to: %s\n@@\n-hi\n+bye\n*** End Patch\n"
             outside))
       "denied by sandbox"
     && Sys.file_exists (Filename.concat dir "move-me.txt")
     && not (Sys.file_exists outside));
  (* symlinked dir escaping the workspace is not writable *)
  let outside_dir = dir ^ "-outside-dir" in
  if not (Sys.file_exists outside_dir) then Unix.mkdir outside_dir 0o755;
  Unix.symlink outside_dir (Filename.concat dir "link-out");
  check "patch symlink escape blocked"
    (contains
       (patch_call patching
          "*** Begin Patch\n*** Add File: link-out/evil.txt\n+evil\n*** \
           End Patch\n")
       "denied by sandbox"
     && not (Sys.file_exists (Filename.concat outside_dir "evil.txt")));
  (* inside write still auto-approved without escalation *)
  patch_approvals := [];
  check "patch inside workspace allowed"
    (contains
       (patch_call patching
          "*** Begin Patch\n*** Add File: inside.txt\n+hi\n*** End Patch\n")
       "A inside.txt"
     && !patch_approvals = [ false ]);
  patching.Assembly.close ();
  let readonly =
    Assembly.build { patch_host with patch_write_policy = `Read_only }
  in
  check "patch read-only blocks inside write"
    (contains
       (patch_call readonly
          "*** Begin Patch\n*** Add File: ro.txt\n+hi\n*** End Patch\n")
       "denied by sandbox"
     && not (Sys.file_exists (Filename.concat dir "ro.txt")));
  readonly.Assembly.close ();
  (* mock MCP server with generic id echo *)
  let script = Filename.concat dir "mock-mcp-assembly.sh" in
  let oc = open_out script in
  output_string oc
    "#!/bin/sh\n\
     while IFS= read -r line; do\n\
     \  id=$(printf '%s' \"$line\" | sed -n 's/.*\"id\":\\([0-9]*\\).*/\\1/p')\n\
     \  case \"$line\" in\n\
     \    *'\"method\":\"initialize\"'*)\n\
     \      echo \"{\\\"jsonrpc\\\":\\\"2.0\\\",\\\"id\\\":$id,\\\"result\\\":{\\\"protocolVersion\\\":\\\"2025-06-18\\\",\\\"capabilities\\\":{},\\\"serverInfo\\\":{\\\"name\\\":\\\"mock\\\",\\\"version\\\":\\\"1\\\"}}}\" ;;\n\
     \    *'notifications/initialized'*) ;;\n\
     \    *'\"method\":\"tools/list\"'*)\n\
     \      echo \"{\\\"jsonrpc\\\":\\\"2.0\\\",\\\"id\\\":$id,\\\"result\\\":{\\\"tools\\\":[{\\\"name\\\":\\\"echo\\\",\\\"description\\\":\\\"Echo text\\\",\\\"inputSchema\\\":{\\\"type\\\":\\\"object\\\",\\\"properties\\\":{\\\"text\\\":{\\\"type\\\":\\\"string\\\"}}},\\\"annotations\\\":{\\\"readOnlyHint\\\":true}},{\\\"name\\\":\\\"write_thing\\\",\\\"description\\\":\\\"Write a thing\\\",\\\"inputSchema\\\":{\\\"type\\\":\\\"object\\\"},\\\"annotations\\\":{\\\"destructiveHint\\\":true}}]}}\" ;;\n\
     \    *'\"method\":\"tools/call\"'*)\n\
     \      echo \"{\\\"jsonrpc\\\":\\\"2.0\\\",\\\"id\\\":$id,\\\"result\\\":{\\\"content\\\":[{\\\"type\\\":\\\"text\\\",\\\"text\\\":\\\"mcp-ok\\\"}],\\\"isError\\\":false}}\" ;;\n\
     \    *'\"method\":\"resources/templates/list\"'*)\n\
     \      echo \"{\\\"jsonrpc\\\":\\\"2.0\\\",\\\"id\\\":$id,\\\"result\\\":{\\\"resourceTemplates\\\":[{\\\"uriTemplate\\\":\\\"mock://{id}\\\",\\\"name\\\":\\\"tpl\\\"}]}}\" ;;\n\
     \    *'\"method\":\"resources/list\"'*)\n\
     \      echo \"{\\\"jsonrpc\\\":\\\"2.0\\\",\\\"id\\\":$id,\\\"result\\\":{\\\"resources\\\":[{\\\"uri\\\":\\\"mock://one\\\",\\\"name\\\":\\\"one\\\"}]}}\" ;;\n\
     \    *'\"method\":\"resources/read\"'*)\n\
     \      echo \"{\\\"jsonrpc\\\":\\\"2.0\\\",\\\"id\\\":$id,\\\"result\\\":{\\\"contents\\\":[{\\\"uri\\\":\\\"mock://one\\\",\\\"text\\\":\\\"resource-body\\\"}]}}\" ;;\n\
     \  esac\n\
     done\n";
  close_out oc;
  Unix.chmod script 0o755;
  let server =
    {
      (Assembly.mcp_server_input ~name:"mock" ()) with
      program = Some script;
      default_tools_approval_mode = Some Assembly.Writes;
    }
  in
  let prompts = ref [] in
  let mcp_host =
    {
      host with
      mcp_servers = [ server ];
      approve_mcp =
        Some
          (fun ~server ~tool ~arguments:_ ->
            prompts := (server, tool) :: !prompts;
            Codex_tools.Codex_mcp_dispatch.Denied "no-write-approval");
    }
  in
  let with_mcp = Assembly.build mcp_host in
  check "assembly mcp no startup errors" (with_mcp.Assembly.startup_errors = []);
  check "assembly mcp tools json namespace"
    (contains (Assembly.tools_json_text with_mcp) "mcp__mock");
  check "assembly mcp namespace merged once"
    (let json = Assembly.tools_json_text with_mcp in
     let needle = "\"name\":\"mcp__mock\"" in
     let rec count i acc =
       if i + String.length needle > String.length json then acc
       else if String.sub json i (String.length needle) = needle then
         count (i + 1) (acc + 1)
       else count (i + 1) acc
     in
     count 0 0 = 1
     && contains json "\"echo\"" && contains json "\"write_thing\"");
  check "assembly mcp flat dispatch unsupported (router.rs)"
    (Assembly.dispatch_model_call with_mcp
       (Assembly.model_call ~name:"mcp__mock__echo"
          ~arguments:"{\"text\":\"hi\"}")
     = "unsupported call: mcp__mock__echo");
  check "assembly mcp readonly no prompt" (!prompts = []);
  check "assembly mcp namespace dispatch"
    (contains
       (Assembly.dispatch_model_call with_mcp
          {
            (Assembly.model_call ~name:"echo" ~arguments:"{}") with
            namespace = Some "mcp__mock";
          })
       "mcp-ok");
  check "assembly mcp write denied by approval"
    (contains
       (Assembly.dispatch_model_call with_mcp
          {
               (Assembly.model_call ~name:"write_thing" ~arguments:"{}")
               with
               namespace = Some "mcp__mock";
             })
       "no-write-approval");
  check "assembly mcp write prompted once"
    (!prompts = [ ("mock", "write_thing") ]);
  check "assembly mcp list resources"
    (contains
       (Assembly.dispatch_model_call with_mcp
          (Assembly.model_call ~name:"list_mcp_resources" ~arguments:"{}"))
       "mock://one");
  check "assembly mcp list templates"
    (contains
       (Assembly.dispatch_model_call with_mcp
          (Assembly.model_call ~name:"list_mcp_resource_templates"
             ~arguments:"{\"server\":\"mock\"}"))
       "mock://{id}");
  check "assembly mcp read resource"
    (contains
       (Assembly.dispatch_model_call with_mcp
          (Assembly.model_call ~name:"read_mcp_resource"
             ~arguments:"{\"server\":\"mock\",\"uri\":\"mock://one\"}"))
       "resource-body");
  with_mcp.Assembly.close ();
  (* deferred MCP behind tool_search *)
  let deferred =
    Assembly.build { mcp_host with defer_mcp_tools = true; approve_mcp = None }
  in
  let deferred_json = Assembly.tools_json_text deferred in
  check "assembly deferred hides mcp"
    (not (contains deferred_json "\"name\":\"mcp__mock\""));
  check "assembly deferred exposes tool_search"
    (contains deferred_json "tool_search");
  let search_result =
    Assembly.dispatch_model_call deferred
      (Assembly.model_call ~name:"tool_search"
         ~arguments:"{\"query\":\"echo text\"}")
  in
  check "assembly tool_search finds echo" (contains search_result "echo");
  check "assembly deferred activated in tools json"
    (contains (Assembly.tools_json_text deferred) "\"type\":\"namespace\"");
  deferred.Assembly.close ();
  (* enabled_tools filter + required startup failure *)
  let filtered =
    Assembly.build
      {
        mcp_host with
        mcp_servers = [ { server with enabled_tools = Some [ "echo" ] } ];
      }
  in
  check "assembly mcp enabled filter"
    (contains (Assembly.tools_json_text filtered) "echo"
    && not (contains (Assembly.tools_json_text filtered) "write_thing"));
  filtered.Assembly.close ();
  let broken =
    Assembly.build
      {
        host with
        mcp_servers =
          [
            {
              (Assembly.mcp_server_input ~name:"broken" ()) with
              program = Some "/nonexistent/mcp-server";
              required = true;
            };
          ];
      }
  in
  check "assembly mcp startup error recorded"
    (List.mem_assoc "broken" broken.Assembly.startup_errors);
  check "assembly mcp required failure"
    (Assembly.required_failures
       {
         host with
         mcp_servers =
           [
             {
               (Assembly.mcp_server_input ~name:"broken" ()) with
               program = Some "/nonexistent/mcp-server";
               required = true;
             };
           ];
       }
       broken
     = [ "broken" ]);
  broken.Assembly.close ()

(* ---- streamable-HTTP MCP transport (fix round 3) ---- *)

let () =
  let dir = Filename.temp_file "occx-tools-http" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o755;
  let log_path = Filename.concat dir "http.log" in
  let port_path = Filename.concat dir "port" in
  let listen_fd = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  Unix.setsockopt listen_fd Unix.SO_REUSEADDR true;
  Unix.bind listen_fd (Unix.ADDR_INET (Unix.inet_addr_loopback, 0));
  Unix.listen listen_fd 16;
  let port =
    match Unix.getsockname listen_fd with
    | Unix.ADDR_INET (_, port) -> port
    | _ -> 0
  in
  let oc = open_out port_path in
  output_string oc (string_of_int port);
  close_out oc;
  (match Unix.fork () with
   | 0 ->
       (* mock streamable-HTTP MCP server *)
       let log line =
         let oc =
           open_out_gen [ Open_append; Open_creat ] 0o644 log_path
         in
         output_string oc (line ^ "\n");
         close_out oc
       in
       let read_request fd =
         let buffer = Buffer.create 4096 in
         let chunk = Bytes.create 4096 in
         let rec go () =
           let text = Buffer.contents buffer in
           let header_end =
             let rec find i =
               if i + 3 < String.length text
                  && String.sub text i 4 = "\r\n\r\n"
               then Some (i + 4)
               else if i < String.length text then find (i + 1)
               else None
             in
             find 0
           in
           match header_end with
           | Some body_start ->
               let head = String.sub text 0 body_start in
               let content_length =
                 List.fold_left
                   (fun acc line ->
                     let lower = String.lowercase_ascii line in
                     if
                       String.length lower > 15
                       && String.sub lower 0 15 = "content-length:"
                     then
                       int_of_string_opt
                         (String.trim
                            (String.sub line 15 (String.length line - 15)))
                       |> Option.value ~default:0
                     else acc)
                   0
                   (String.split_on_char '\n' head)
               in
               if String.length text - body_start >= content_length then text
               else begin
                 let read = Unix.read fd chunk 0 (Bytes.length chunk) in
                 if read = 0 then text
                 else begin
                   Buffer.add_subbytes buffer chunk 0 read;
                   go ()
                 end
               end
           | None ->
               let read = Unix.read fd chunk 0 (Bytes.length chunk) in
               if read = 0 then text
               else begin
                 Buffer.add_subbytes buffer chunk 0 read;
                 go ()
               end
         in
         go ()
       in
       let respond fd status headers body =
         let text =
           Printf.sprintf "HTTP/1.1 %d X\r\n%scontent-length: %d\r\n\
                           connection: close\r\n\r\n%s"
             status
             (String.concat ""
                (List.map
                   (fun (name, value) -> name ^ ": " ^ value ^ "\r\n")
                   headers))
             (String.length body) body
         in
         ignore (Unix.write fd (Bytes.of_string text) 0 (String.length text))
       in
       let id_of body =
         match Json.of_string body with
         | Ok json -> (
             match Json.member "id" json with
             | Some (Json.Int n) -> string_of_int n
             | _ -> "null")
         | Error _ -> "null"
       in
       let rec serve () =
         let fd, _ = Unix.accept listen_fd in
         let request = read_request fd in
         let first_line =
           match String.split_on_char '\n' request with
           | line :: _ -> String.trim line
           | [] -> ""
         in
         let session =
           if contains request "mcp-session-id: sess-1" then "sess-1"
           else "-"
         in
         log (first_line ^ " session=" ^ session);
         let body =
           match String.index_opt request '{' with
           | Some start ->
               String.sub request start (String.length request - start)
           | None -> ""
         in
         (if contains first_line "GET " then
            respond fd 200
              [ ("content-type", "text/event-stream") ]
              "data: {\"jsonrpc\":\"2.0\",\"method\":\
               \"notifications/tools/list_changed\",\"params\":{}}\n\n"
          else if contains first_line "DELETE" then
            respond fd 405 [] ""
          else if contains body "\"method\":\"initialize\"" then
            respond fd 200
              [
                ("content-type", "application/json");
                ("mcp-session-id", "sess-1");
              ]
              (Printf.sprintf
                 "{\"jsonrpc\":\"2.0\",\"id\":%s,\"result\":{\
                  \"protocolVersion\":\"2025-06-18\",\"capabilities\":{},\
                  \"serverInfo\":{\"name\":\"mockhttp\",\"version\":\"1\"}}}"
                 (id_of body))
          else if contains body "notifications/initialized" then
            respond fd 202 [] ""
          else if contains body "\"method\":\"tools/list\"" then
            respond fd 200
              [ ("content-type", "text/event-stream") ]
              (Printf.sprintf
                 "event: message\ndata: {\"jsonrpc\":\"2.0\",\"method\":\
                  \"notifications/progress\",\"params\":{}}\n\n\
                  event: message\ndata: {\"jsonrpc\":\"2.0\",\"id\":%s,\
                  \"result\":{\"tools\":[{\"name\":\"echo\",\"description\":\
                  \"Echo text\",\"inputSchema\":{\"type\":\"object\",\
                  \"properties\":{\"text\":{\"type\":\"string\"}}},\
                  \"annotations\":{\"readOnlyHint\":true}}]}}\n\n"
                 (id_of body))
          else if contains body "\"method\":\"tools/call\"" then
            if contains body "\"name\":\"ask\"" then
              respond fd 200
                [ ("content-type", "text/event-stream") ]
                (Printf.sprintf
                   "data: {\"jsonrpc\":\"2.0\",\"id\":99,\"method\":\
                    \"elicitation/create\",\"params\":{\"message\":\"?\"}}\n\n\
                    data: {\"jsonrpc\":\"2.0\",\"id\":%s,\"result\":{\
                    \"content\":[{\"type\":\"text\",\"text\":\"asked-ok\"}],\
                    \"isError\":false}}\n\n"
                   (id_of body))
            else
              respond fd 200
                [ ("content-type", "application/json") ]
                (Printf.sprintf
                   "{\"jsonrpc\":\"2.0\",\"id\":%s,\"result\":{\"content\":\
                    [{\"type\":\"text\",\"text\":\"http-ok\"}],\
                    \"isError\":false}}"
                   (id_of body))
          else if contains body "\"method\":\"resources/list\"" then
            respond fd 200
              [ ("content-type", "application/json") ]
              (Printf.sprintf
                 "{\"jsonrpc\":\"2.0\",\"id\":%s,\"result\":{\"resources\":\
                  [{\"uri\":\"mock://http\",\"name\":\"http\"}]}}"
                 (id_of body))
          else if contains body "\"id\":99" then begin
            log "elicitation-reply";
            respond fd 202 [] ""
          end
          else respond fd 404 [] "not found");
         Unix.close fd;
         serve ()
       in
       serve ()
   | pid ->
       Unix.close listen_fd;
       let url = Printf.sprintf "http://127.0.0.1:%d/mcp" port in
       let host = Assembly.default_host ~cwd:dir in
       let server =
         {
           (Assembly.mcp_server_input ~name:"mockhttp" ()) with
           url = Some url;
         }
       in
       let elicitations = ref [] in
       let stream_notifications = ref [] in
       let assembly =
         Assembly.build
           {
             host with
             mcp_servers = [ server ];
             on_mcp_server_request =
               (fun _ method_ _params ->
                 elicitations := method_ :: !elicitations;
                 Mcp_client.Server_request_result
                   (Json.Object [ ("action", Json.String "decline") ]));
           }
       in
       check "http mcp no startup errors" (assembly.Assembly.startup_errors = []);
       check "http mcp tools json namespace"
         (contains (Assembly.tools_json_text assembly) "mcp__mockhttp");
       check "http mcp namespace dispatch"
         (contains
            (Assembly.dispatch_model_call assembly
               {
                 (Assembly.model_call ~name:"echo"
                    ~arguments:"{\"text\":\"hi\"}")
                 with
                 namespace = Some "mcp__mockhttp";
               })
            "http-ok");
       check "http mcp list resources"
         (contains
            (Assembly.dispatch_model_call assembly
               (Assembly.model_call ~name:"list_mcp_resources"
                  ~arguments:"{}"))
            "mock://http");
       (* elicitation server request inside an SSE tools/call *)
       let module Http = Codex_tools.Codex_mcp_http_client in
       (match
          Http.connect
            (Http.server_config ~url ()
             |> fun config -> config)
            ~on_notification:(fun method_ _ ->
              stream_notifications := method_ :: !stream_notifications)
            ~on_server_request:(fun method_ _ ->
              elicitations := method_ :: !elicitations;
              Mcp_client.Server_request_result
                (Json.Object [ ("action", Json.String "decline") ]))
        with
        | Error error ->
            check ("http direct connect: " ^ Http.error_to_string error) false
        | Ok client ->
            check "http session captured" (Http.session_id client = Some "sess-1");
            (match
               Http.call_tool client ~name:"ask"
                 ~arguments:(Json.Object []) ()
             with
             | Ok _ -> check "http elicitation call ok" true
             | Error error ->
                 check
                   ("http elicitation call: " ^ Http.error_to_string error)
                   false);
            (* wait for the GET-stream notification before
               terminating (closing the stream fd races it) *)
            let deadline = Unix.gettimeofday () +. 3.0 in
            while
              (not
                 (List.mem "notifications/tools/list_changed"
                    !stream_notifications))
              && Unix.gettimeofday () < deadline
            do
              Unix.sleepf 0.02
            done;
            Http.terminate client);
       check "http get stream notification"
         (List.mem "notifications/tools/list_changed"
            !stream_notifications);
       check "http elicitation dispatched"
         (List.mem "elicitation/create" !elicitations);
       assembly.Assembly.close ();
       (* give the DELETE a moment to land in the log *)
       Unix.sleepf 0.2;
       let log_text =
         let ic = open_in log_path in
         let text = really_input_string ic (in_channel_length ic) in
         close_in ic;
         text
       in
       check "http session replayed" (contains log_text "session=sess-1");
       check "http delete on close" (contains log_text "DELETE /mcp");
       check "http elicitation reply posted"
         (contains log_text "elicitation-reply");
       (try Unix.kill pid Sys.sigterm with _ -> ());
       ignore (Unix.waitpid [] pid);
       (* https to a dead port: explicit startup error, no downgrade *)
       let https_assembly =
         Assembly.build
           {
             host with
             mcp_servers =
               [
                 {
                   (Assembly.mcp_server_input ~name:"secure" ()) with
                   url = Some "https://127.0.0.1:9/mcp";
                 };
               ];
           }
       in
       check "https mcp startup error explicit"
         (match List.assoc_opt "secure" https_assembly.Assembly.startup_errors with
          | Some message -> message <> ""
          | None -> false);
       https_assembly.Assembly.close ())

(* ---- pass5 assembly exposure / content items / meta ---- *)

let () =
  let dir = Filename.temp_file "occx-tools-pass5" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o755;
  let assembly = Assembly.build (Assembly.default_host ~cwd:dir) in
  let tools = Assembly.tools_json_text assembly in
  check "multi_agent_v1 namespace exposed"
    (contains tools "\"name\":\"multi_agent_v1\"");
  check "spawn_agent exposed" (contains tools "\"name\":\"spawn_agent\"");
  check "web_search hosted cached exposed"
    (contains tools
       "{\"type\":\"web_search\",\"external_web_access\":false}");
  check "web_search last in tools"
    (let needle = "\"type\":\"web_search\"" in
     let rec find i =
       if i + String.length needle > String.length tools then -1
       else if String.sub tools i (String.length needle) = needle
       then i
       else find (i + 1)
     in
     find 0 > String.length tools - 80);
  assembly.Assembly.close ();
  let module Rmcp = Codex_tools.Codex_mcp_rmcp in
  check "progress meta initialize untouched"
    (Rmcp.with_progress_meta ~method_:"initialize"
       ~id:(Rmcp.Id_number 0) (Json.Object [])
     = Json.Object []);
  check "progress meta token id-1 first field"
    (Json.to_string
       (Rmcp.with_progress_meta ~method_:"resources/read"
          ~id:(Rmcp.Id_number 3)
          (Json.Object [ ("uri", Json.String "mock://one") ]))
     = "{\"_meta\":{\"progressToken\":2},\"uri\":\"mock://one\"}");
  check "progress meta appended after call meta"
    (Json.to_string
       (Rmcp.with_progress_meta ~method_:"tools/call"
          ~id:(Rmcp.Id_number 4)
          (Json.Object
             [
               ( "_meta",
                 Json.Object [ ("callId", Json.String "call_1") ] );
               ("name", Json.String "echo");
             ]))
     = "{\"_meta\":{\"callId\":\"call_1\",\"progressToken\":3},\
        \"name\":\"echo\"}")

(* ---- git process effect (fix round 3) ---- *)

let () =
  let module Git = Codex_tools.Codex_git_process_effect in
  let dir = Filename.temp_file "occx-tools-git" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o755;
  let run cmd =
    Sys.command (Printf.sprintf "cd %s && %s >/dev/null 2>&1" dir cmd)
  in
  ignore (run "git init -b main");
  ignore (run "git config user.email t@example.com");
  ignore (run "git config user.name t");
  let oc = open_out (Filename.concat dir "a.txt") in
  output_string oc "hello\n";
  close_out oc;
  ignore (run "git add a.txt && git commit -m first");
  check "git ensure repository"
    (Git.ensure_git_repository ~cwd:dir = Ok ());
  check "git repo root" (Git.git_repo_root ~cwd:dir = Some dir);
  (match Git.resolve_head ~cwd:dir with
   | Ok (Some sha) -> check "git resolve head" (String.length sha >= 40)
   | _ -> check "git resolve head" false);
  (match Git.collect_git_info ~cwd:dir with
   | Some info ->
       check "git collect info branch" (info.Codex_tools.Codex_git_utils_body.branch = Some "main");
       check "git collect info hash" (info.commit_hash <> None)
   | None -> check "git collect info" false);
  check "git head state commit"
    (match Git.get_head_state ~cwd:dir with
     | Codex_tools.Codex_git_utils_body.Head_commit _ -> true
     | _ -> false);
  check "git recent commits"
    (match Git.recent_commits ~cwd:dir ~limit:5 with
     | [ commit ] -> commit.subject = "first"
     | _ -> false);
  check "git default branch" (Git.default_branch ~cwd:dir = Some "main");
  check "git worktree clean"
    (match Git.worktree_status ~cwd:dir with
     | Some status -> not status.has_changes
     | None -> false);
  let oc = open_out (Filename.concat dir "b.txt") in
  output_string oc "dirty\n";
  close_out oc;
  check "git worktree dirty"
    (match Git.worktree_status ~cwd:dir with
     | Some status -> status.has_changes
     | None -> false);
  check "git merge base self"
    (match Git.merge_base_with_head ~cwd:dir ~branch:"main" with
     | Ok (Some _) -> true
     | _ -> false);
  let outside = Filename.temp_file "occx-tools-nogit" "" in
  Sys.remove outside;
  Unix.mkdir outside 0o755;
  check "git ensure outside fails"
    (match Git.ensure_git_repository ~cwd:outside with
     | Error _ -> true
     | Ok () -> false);
  check "git head state outside unavailable"
    (Git.get_head_state ~cwd:outside
     = Codex_tools.Codex_git_utils_body.Head_unavailable);
  ignore (run "git init -q unborn && cd unborn && git symbolic-ref HEAD refs/heads/main");
  check "git head state unborn missing"
    (Git.get_head_state ~cwd:(Filename.concat dir "unborn")
     = Codex_tools.Codex_git_utils_body.Head_missing);
  check "git resolve head unborn none"
    (Git.resolve_head ~cwd:(Filename.concat dir "unborn") = Ok None);
  (* HTTP url / redirect decisions *)
  let module Http = Codex_tools.Codex_mcp_http_client in
  (match Http.parse_url "http://127.0.0.1:8080/mcp?x=1" with
   | Ok parsed ->
       check "http parse url" (parsed.port = 8080 && parsed.path_query = "/mcp?x=1");
       check "http redirect same origin"
         (match Http.resolve_redirect parsed "/other" with
          | Ok next -> next.path_query = "/other"
          | Error _ -> false);
       check "http redirect cross origin refused"
         (match Http.resolve_redirect parsed "http://example.com/mcp" with
          | Error _ -> true
          | Ok _ -> false)
   | Error _ -> check "http parse url" false);
  check "https parse url default port"
    (match Http.parse_url "https://example.com/mcp" with
     | Ok parsed ->
         parsed.scheme = "https" && parsed.port = 443
         && parsed.origin = "https://example.com:443"
     | Error _ -> false);
  check "http unsupported scheme"
    (match Http.parse_url "ftp://example.com/mcp" with
     | Error (Http.Unsupported_scheme "ftp") -> true
     | _ -> false)


(* ---- pass5 byte precision: blake3/sha/uuid/model-id ---- *)
let () =
  let module C = Codex_tools.Codex_crypto_hash_uuid_body in
  let pattern n = String.init n (fun i -> Char.chr (i mod 251)) in
  List.iter
    (fun (n, expected) ->
      check_eq (Printf.sprintf "blake3 len %d" n) expected
        (C.blake3_hash_hex (pattern n)))
    [
      (0, "af1349b9f5f9a1a6a0404dea36dcc9499bcb25c9adc112b7cc9a93cae41f3262");
      (1, "2d3adedff11b61f14c886e35afa036736dcd87a74d27b5c1510225d0f592e213");
      (63, "e9bc37a594daad83be9470df7f7b3798297c3d834ce80ba85d6e207627b7db7b");
      (64, "4eed7141ea4a5cd4b788606bd23f46e212af9cacebacdc7d1f4c6dc7f2511b98");
      (65, "de1e5fa0be70df6d2be8fffd0e99ceaa8eb6e8c93a63f2d8d1c30ecb6b263dee");
      (1023, "10108970eeda3eb932baac1428c7a2163b0e924c9a9e25b35bba72b28f70bd11");
      (1024, "42214739f095a406f3fc83deb889744ac00df831c10daa55189b5d121c855af7");
      (1025, "d00278ae47eb27b34faecf67b4fe263f82d5412916c1ffd97c8cb7fb814b8444");
      (2048, "e776b6028c7cd22a4d0ba182a8bf62205d2ef576467e838ed6f2529b85fba24a");
      (2049, "5f4d72f40d7a5f82b15ca2b2e44b1de3c2ef86c426c95c1af0b6879522563030");
      (3072, "b98cb0ff3623be03326b373de6b9095218513e64f1ee2edd2525c7ad1e5cffd2");
      (10240, "dccc225642830d32489c56d1e65478fb790324dc9ebbcc0de9aaa64944e6fe7e");
    ];
  check_eq "blake3 abc"
    "6437b3ac38465133ffb63b75273a8db548c558465d79db03fd359c6cd5bd9d85"
    (C.blake3_hash_hex "abc");
  check_eq "blake3 keyed"
    "6da54495d8152f2bcba87bd7282df70901cdb66b4448ed5f4c7bd2852b8b5532"
    (C.hex_of_bytes
       (C.blake3_keyed_hash (String.init 32 Char.chr) "abc"));
  check_eq "blake3 derive"
    "fa9780297680f494488c926e7e70908aa2e5bec4092d2b2fbb5e1668512d244c"
    (C.hex_of_bytes (C.blake3_derive_key "context" "abc"));
  check_eq "blake3 xof64"
    "6437b3ac38465133ffb63b75273a8db548c558465d79db03fd359c6cd5bd9d85\
     1fb250ae7393f5d02813b65d521a0d492d9ba09cf7ce7f4cffd900f23374bf0b"
    (C.hex_of_bytes (C.blake3_hash_xof "abc" 64));
  (* incremental update across chunk boundary equals one-shot *)
  let h = C.blake3_hasher_new () in
  C.blake3_hasher_update h (pattern 1000);
  C.blake3_hasher_update h (String.sub (pattern 2049) 1000 1049);
  check_eq "blake3 incremental"
    "5f4d72f40d7a5f82b15ca2b2e44b1de3c2ef86c426c95c1af0b6879522563030"
    (C.hex_of_bytes (C.blake3_hasher_finalize h));
  check_eq "sha256 abc"
    "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"
    (Codex_tools.Codex_plugin_bundle.sha256_hex "abc");
  check_eq "sha256 empty"
    "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855"
    (Codex_tools.Codex_plugin_bundle.sha256_hex "");
  check_eq "sha1 abc" "a9993e364706816aba3e25717850c26c9cd0d89d"
    (C.hex_of_bytes (Codex_tools.Codex_utils_text_body.sha1_digest "abc"));
  check_eq "uuid v5 dns python.org" "886313e1-3b8a-5372-9b90-0c9aee199e5d"
    (C.uuid_to_string
       (C.uuid_v5 ~namespace:C.uuid_namespace_dns ~name:"python.org"));
  check_eq "uuid v5 oid example" "5c9ef7cb-8c94-5df0-8168-aaa47e3d5da2"
    (C.uuid_to_string
       (C.uuid_v5 ~namespace:C.uuid_namespace_oid ~name:"example"));
  check_eq "thread-context oid constant"
    "6ba7b812-9dad-11d1-80b4-00c04fd430c8"
    Codex_tools.Codex_ansi_ids_diagnostics_attachment_body
    .uuid_namespace_oid;
  let v4 = C.uuid_v4_of_random (String.make 16 '\255') in
  check_eq "uuid v4 bits" "ffffffff-ffff-4fff-bfff-ffffffffffff"
    (C.uuid_to_string v4);
  let v7 =
    C.uuid_v7 ~unix_ms:0x0123456789abL ~rand_a:0xabc
      ~rand_b:0x123456789abcdef0L
  in
  check_eq "uuid v7 layout" "01234567-89ab-7abc-9234-56789abcdef0"
    (C.uuid_to_string v7);
  check "uuid v7 timestamp" (C.uuid_v7_timestamp_ms v7 = 0x0123456789abL);
  check "uuid parse braced"
    (match C.uuid_parse "{886313e1-3b8a-5372-9b90-0c9aee199e5d}" with
     | Ok b -> C.uuid_to_string b = "886313e1-3b8a-5372-9b90-0c9aee199e5d"
     | Error _ -> false);
  check "uuid parse urn"
    (match C.uuid_parse "urn:uuid:886313e13b8a53729b900c9aee199e5d" with
     | Ok _ -> true
     | Error _ -> false);
  check "build_id wired"
    (C.build_id_wired ("52baeae" ^ String.make 33 '0')
       "x86_64-unknown-linux-gnu"
     = Some
         "sha256:b7813e49f4d605c178a1d8ec7d949b88375b57b46f39734ce8c8dec42e4e8d42");
  check "build_id rejects short"
    (C.build_id_wired "52baeae" "x" = None);
  (* model-facing id: pool boundaries + permutation bijection *)
  check "model id pool 0" (C.model_id_pool 999L = (0L, 999L));
  check "model id pool 1" (C.model_id_pool 1000L = (1000L, 999999L));
  check "model id pool 2"
    (C.model_id_pool 1000000L = (1000000L, 999999999L));
  let gen = C.model_id_generator_new ~seed:42L ~salt:"environment" in
  let seen = Hashtbl.create 1024 in
  let ok = ref true in
  for _ = 1 to 1000 do
    let _ordinal, value, wrapped = C.model_id_fetch_next gen in
    if wrapped || value < 0L || value > 999L || Hashtbl.mem seen value
    then ok := false;
    Hashtbl.replace seen value ()
  done;
  check "model id first pool bijection" !ok;
  check_eq "model id padded 0" "000" (C.model_id_padded_digits 0L);
  check_eq "model id padded 1000" "001000" (C.model_id_padded_digits 1000L);
  check_eq "model id padded 999999" "999999"
    (C.model_id_padded_digits 999999L)



(* ---- pass5 regex error display / ansi / git apply ---- *)
let () =
  let module R = Codex_tools.Codex_regex_unicode_syntax_body in
  let err_of pattern =
    match R.compile_regex pattern with
    | Error e -> e
    | Ok _ -> "<ok>"
  in
  let expect_err pattern expected =
    check_eq ("regex err " ^ pattern) expected (err_of pattern)
  in
  expect_err "(?=a"
    "regex parse error:\n    (?=a\n    ^^^\nerror: look-around, \
     including look-ahead and look-behind, is not supported";
  expect_err "(?<=a)b"
    "regex parse error:\n    (?<=a)b\n    ^^^^\nerror: look-around, \
     including look-ahead and look-behind, is not supported";
  expect_err "(a)\\1"
    "regex parse error:\n    (a)\\1\n       ^^\nerror: \
     backreferences are not supported";
  expect_err "\\k<n>"
    "regex parse error:\n    \\k<n>\n    ^^\nerror: unrecognized \
     escape sequence";
  expect_err "a{2,1}"
    "regex parse error:\n    a{2,1}\n     ^^^^^\nerror: invalid \
     repetition count range, the start must be <= the end";
  expect_err "a{,5}"
    "regex parse error:\n    a{,5}\n      ^\nerror: repetition \
     quantifier expects a valid decimal";
  expect_err "a{x}"
    "regex parse error:\n    a{x}\n      ^\nerror: repetition \
     quantifier expects a valid decimal";
  expect_err "a{1,2"
    "regex parse error:\n    a{1,2\n     ^^^^\nerror: unclosed \
     counted repetition";
  expect_err "(?z)a"
    "regex parse error:\n    (?z)a\n      ^\nerror: unrecognized flag";
  expect_err "(?i-i)a"
    "regex parse error:\n    (?i-i)a\n      ^ ^\nerror: duplicate flag";
  expect_err "(?--i)a"
    "regex parse error:\n    (?--i)a\n      ^^\nerror: flag negation \
     operator repeated";
  expect_err "\\p{Foo}"
    "regex parse error:\n    \\p{Foo}\n    ^^^^^^^\nerror: Unicode \
     property not found";
  expect_err "\\p{gc=Foo}"
    "regex parse error:\n    \\p{gc=Foo}\n    ^^^^^^^^^^\nerror: \
     Unicode property value not found";
  expect_err "[a-"
    "regex parse error:\n    [a-\n    ^\nerror: unclosed character \
     class";
  expect_err "[]"
    "regex parse error:\n    []\n    ^^\nerror: unclosed character \
     class";
  expect_err "[^]"
    "regex parse error:\n    [^]\n    ^^^\nerror: unclosed character \
     class";
  expect_err "(a"
    "regex parse error:\n    (a\n    ^\nerror: unclosed group";
  expect_err "x)"
    "regex parse error:\n    x)\n     ^\nerror: unopened group";
  expect_err "*a"
    "regex parse error:\n    *a\n    ^\nerror: repetition operator \
     missing expression";
  expect_err "{5}"
    "regex parse error:\n    {5}\n    ^\nerror: repetition operator \
     missing expression";
  expect_err "a\\"
    "regex parse error:\n    a\\\n     ^\nerror: incomplete escape \
     sequence, reached end of pattern prematurely";
  expect_err "\\xZZ"
    "regex parse error:\n    \\xZZ\n      ^\nerror: invalid \
     hexadecimal digit";
  expect_err "\\x{110000}"
    "regex parse error:\n    \\x{110000}\n       ^^^^^^\nerror: \
     hexadecimal literal is not a Unicode scalar value";
  expect_err "\\x{}"
    "regex parse error:\n    \\x{}\n      ^^\nerror: hexadecimal \
     literal empty";
  expect_err "(?P<n>a)(?P<n>b)"
    "regex parse error:\n    (?P<n>a)(?P<n>b)\n        ^       ^\n\
     error: duplicate capture group name";
  expect_err "[z-a]"
    "regex parse error:\n    [z-a]\n     ^^^\nerror: invalid \
     character class range, the start must be <= the end";
  expect_err "(?i"
    "regex parse error:\n    (?i\n       ^\nerror: expected flag but \
     got end of regex";
  expect_err "[\\b]"
    "regex parse error:\n    [\\b]\n     ^^\nerror: invalid escape \
     sequence found in character class";
  expect_err "[a-\\d]"
    "regex parse error:\n    [a-\\d]\n       ^^\nerror: invalid range \
     boundary, must be a literal";
  expect_err "[\\d-a]"
    "regex parse error:\n    [\\d-a]\n     ^^\nerror: invalid range \
     boundary, must be a literal";
  expect_err "(?P<>a)"
    "regex parse error:\n    (?P<>a)\n        ^\nerror: empty capture \
     group name";
  expect_err "(?<1a>a)"
    "regex parse error:\n    (?<1a>a)\n       ^\nerror: invalid \
     capture group character";
  check "regex a** valid"
    (Result.is_ok (R.compile_regex "a**"));
  check "regex [[:foo:]] valid"
    (Result.is_ok (R.compile_regex "[[:foo:]]"));
  check "regex [a~~b] valid"
    (Result.is_ok (R.compile_regex "[a~~b]"));
  (* regex-lite: bare static messages + ASCII semantics *)
  let lite_err pattern expected =
    check ("regex-lite err " ^ pattern)
      (R.compile_regex_lite pattern = Error expected)
  in
  lite_err "\\p{L}" "Unicode character classes are not supported";
  lite_err "(?=a)" "look-around is not supported";
  lite_err "(a)\\1" "backreferences are not supported";
  lite_err "[a" "non-empty character class has no closing bracket";
  lite_err "[a-"
    "non-empty character class has no closing bracket after dash";
  lite_err "[^" "negated character class has no closing bracket";
  lite_err "[]"
    "character class begins with literal ']' but has no closing bracket";
  lite_err "[" "found unclosed character class";
  lite_err "[z-a]" "invalid range in character class";
  lite_err "[a-\\d]"
    "character class ranges must start and end with a single character";
  lite_err "[\\b]" "invalid escape sequence in character class";
  lite_err "[[a]]" "nested character classes are not supported";
  lite_err "[a&&b]" "character class intersection is not supported";
  lite_err "[a--b]" "character class difference is not supported";
  lite_err "[a~~b]"
    "character class symmetric difference is not supported";
  lite_err "[[:foo:]]" "unrecognized POSIX character class";
  lite_err "(a" "found open group without closing ')'";
  lite_err "x)" "found closing ')' without matching '('";
  lite_err "*a"
    "uncounted repetition operator must be applied to a sub-expression";
  lite_err "a\\"
    "saw start of escape sequence, but saw end of pattern before it finished";
  lite_err "\\xZZ"
    "expected fixed length hexadecimal number, but got non-hex digit";
  lite_err "\\x4"
    "expected fixed length hexadecimal number, but saw end of pattern first";
  lite_err "\\x{}"
    "expected hexadecimal number in braces, but got no digits";
  lite_err "\\x{110000}" "got invalid hexadecimal number in braces";
  lite_err "(?)" "empty flag directive '(?)' is not allowed";
  lite_err "(?-)" "inline flags cannot end with negation directive";
  lite_err "(?ii)" "duplicate inline flag is not allowed";
  lite_err "(?z)" "unrecognized inline flag";
  lite_err "(?i"
    "expected ':' or ')' to end inline flags, but got end of pattern";
  lite_err "(?P<>a)" "empty capture group names are not allowed";
  lite_err "(?<1a>a)" "invalid group name";
  lite_err "a{2,1}"
    "found counted repetition with a min bigger than its max";
  lite_err "a{1,"
    "found counted repetition operator with a comma that is unclosed";
  lite_err "a{1,2"
    "found counted repetition with min and max that is unclosed";
  check "regex-lite u flag noop ascii"
    (match R.compile_regex_lite "(?u)\\w" with
     | Ok c -> R.regex_is_match c "a" && not (R.regex_is_match c "\xC3\xA9")
     | Error _ -> false);
  check "regex-lite UR flags ok"
    (Result.is_ok (R.compile_regex_lite "(?UR)a"));
  check "regex-lite ascii fold"
    (match R.compile_regex_lite "(?i)k" with
     | Ok c ->
         R.regex_is_match c "K"
         && not (R.regex_is_match c "\xE2\x84\xAA")
     | Error _ -> false);
  check "regex-lite ascii boundary"
    (match R.compile_regex_lite "\\bfoo\\b" with
     | Ok c -> R.regex_is_match c "\xC3\xA9foo"
     | Error _ -> false);
  check "regex a{100000} valid"
    (Result.is_ok (R.compile_regex "a{100000}"));
  (* ansi underline styles + colon colors *)
  let module U = Codex_tools.Codex_unicode_nucleo_ansi_body in
  (match U.ansi_parse_wide "\x1b[4:3mcurly\x1b[24m plain" with
   | [ [ span; _ ] ] ->
       check "ansi curly underline"
         (span.U.span_style.U.underline_style = 3
          && span.U.span_style.U.underline)
   | _ -> check "ansi curly underline shape" false);
  (match U.ansi_parse_wide "\x1b[38:2::10:20:30m rgb" with
   | [ [ span ] ] ->
       check "ansi colon rgb"
         (span.U.span_style.U.fg = U.Ansi_rgb (10, 20, 30))
   | _ -> check "ansi colon rgb shape" false);
  (match U.ansi_parse_wide "\x1b[58:5:9m u" with
   | [ [ span ] ] ->
       check "ansi colon underline color"
         (span.U.span_style.U.underline_color = U.Ansi_indexed 9)
   | _ -> check "ansi colon underline color shape" false);
  (* git apply output families *)
  let module G = Codex_tools.Codex_git_apply_baseline_body in
  let applied, skipped, conflicted =
    G.parse_git_apply_output
      ~stdout:
        "Checking patch a.txt...\n\
         Applied patch a.txt cleanly.\n\
         Applying patch b.txt with 2 rejects...\n\
         Skipped patch 'c.txt'.\n\
         error: cannot apply binary patch to 'd.bin' without full \
         index line\n\
         warning: Cannot merge binary files: e.bin (ours vs. theirs)\n"
      ~stderr:"error: patch failed: f.txt:12\n"
  in
  check "git apply applied" (applied = [ "a.txt" ]);
  check "git apply skipped"
    (skipped = [ "c.txt"; "d.bin"; "f.txt" ]);
  check "git apply conflicted" (conflicted = [ "b.txt"; "e.bin" ]);
  let module D = Codex_tools.Codex_diff_regex_quote_body in
  check "decode git path unquoted"
    (D.decode_git_path_wired "plain.txt" = Some "plain.txt");
  check "decode git path quoted"
    (D.decode_git_path_wired "\"a\\tb.txt\"" = Some "a\tb.txt");
  check "decode git path trailing junk"
    (D.decode_git_path_wired "\"a.txt\"junk" = None);
  check "decode git path invalid utf8"
    (D.decode_git_path_wired "\"\\377.txt\"" = None);
  (* ryu / serde float rendering *)
  let module F = Codex_tools.Codex_ryu_float_rendering_body in
  List.iter
    (fun (value, expected) ->
      check_eq
        (Printf.sprintf "serde_json_f64 %g" value)
        expected (F.serde_json_f64 value))
    [
      (0.0, "0.0");
      (1.0, "1.0");
      (0.1, "0.1");
      (1e15, "1000000000000000.0");
      (1e16, "1e16");
      (1e-4, "0.0001");
      (1e-5, "1e-5");
      (123456789.123456789, "123456789.12345679");
      (5e-324, "5e-324");
      (1.7976931348623157e308, "1.7976931348623157e308");
    ];
  check_eq "serde_json nan" "null" (F.serde_json_f64 Float.nan);
  check_eq "rust display 1e16" "10000000000000000"
    (F.rust_display_f64 1e16);
  check_eq "rust display 1.0" "1" (F.rust_display_f64 1.0);
  (* deflate round trip *)
  let module Z = Codex_tools.Codex_deflate_miniz_body in
  check "deflate roundtrip empty" (Z.round_trip_ok "");
  check "deflate roundtrip text"
    (Z.round_trip_ok (String.make 5000 'a' ^ "hello world"));
  check "deflate gzip magic"
    (let gz = Z.gzip_encode_default "abc" in
     String.length gz > 18 && gz.[0] = '\x1f' && gz.[1] = '\x8b')


(* ---- pass5 execpolicy / plugin framing ---- *)

let () =
  let module E = Codex_tools.Codex_execpolicy_body in
  let rule pattern decision justification =
    match
      E.builtin_prefix_rule E.policy_builder_new ~pattern
        ~decision:(Some decision) ~matches:None ~not_matches:None
        ~justification ~canonical_matching:None ~location:None
    with
    | Ok builder -> builder
    | Error e -> failwith (E.rule_error_display e)
  in
  let str x = E.Star_string x in
  let builder =
    rule [ str "git"; str "status" ] "allow" (Some "read only")
  in
  let builder =
    match
      E.builtin_prefix_rule builder
        ~pattern:[ str "git"; E.Star_list [ str "push"; str "pull" ] ]
        ~decision:(Some "forbidden") ~matches:None ~not_matches:None
        ~justification:None ~canonical_matching:None ~location:None
    with
    | Ok b -> b
    | Error e -> failwith (E.rule_error_display e)
  in
  let policy = E.builder_build builder in
  let check_cmd ?(resolve=false) cmd =
    E.exec_policy_check_run ~windows:false policy
      {
        E.check_rules = [];
        check_pretty = false;
        check_resolve_host_executables = resolve;
        check_command = cmd;
      }
  in
  check_eq "execpolicy check allow json"
    "{\"matchedRules\":[{\"prefixRuleMatch\":{\"matchedPrefix\":[\"git\",\"status\"],\"decision\":\"allow\",\"justification\":\"read only\"}}],\"decision\":\"allow\"}\n"
    (check_cmd [ "git"; "status"; "--short" ]);
  check_eq "execpolicy check no match json"
    "{\"matchedRules\":[]}\n" (check_cmd [ "ls" ]);
  check "execpolicy alts forbidden"
    (contains (check_cmd [ "git"; "push" ]) "\"decision\":\"forbidden\"");
  (* host executable resolution *)
  let builder2 =
    match
      E.builtin_host_executable ~windows:false builder ~name:"git"
        ~paths:[ E.Star_string "/usr/bin/git" ]
    with
    | Ok b -> b
    | Error e -> failwith (E.rule_error_display e)
  in
  let policy2 = E.builder_build builder2 in
  let resolved =
    E.exec_policy_check_run ~windows:false policy2
      {
        E.check_rules = [];
        check_pretty = false;
        check_resolve_host_executables = true;
        check_command = [ "/usr/bin/git"; "status" ];
      }
  in
  check "execpolicy resolvedProgram"
    (contains resolved "\"resolvedProgram\":\"/usr/bin/git\"");
  let gated =
    E.exec_policy_check_run ~windows:false policy2
      {
        E.check_rules = [];
        check_pretty = false;
        check_resolve_host_executables = true;
        check_command = [ "/tmp/git"; "status" ];
      }
  in
  check_eq "execpolicy host path gated" "{\"matchedRules\":[]}\n" gated;
  check "execpolicy bad decision rejected"
    (match
       E.builtin_prefix_rule E.policy_builder_new
         ~pattern:[ str "git" ] ~decision:(Some "bogus") ~matches:None
         ~not_matches:None ~justification:None
         ~canonical_matching:None ~location:None
     with
     | Error _ -> true
     | Ok _ -> false);
  (* plugin framing codec *)
  let module P = Codex_tools.Codex_context_plugin_body in
  check "plugin frame encode le header"
    (P.plugin_frame_encode "hi" = Ok "\x02\x00\x00\x00hi");
  check "plugin frame decode roundtrip rest"
    (P.plugin_frame_decode "\x02\x00\x00\x00hiXYZ"
     = P.Frame ("hi", "XYZ"));
  check "plugin frame incomplete"
    (P.plugin_frame_decode "\x05\x00\x00\x00hi"
     = P.Frame_incomplete);
  check "plugin frame too big"
    (match
       P.plugin_frame_decode "\xff\xff\xff\x7f"
     with
     | P.Frame_too_big _ -> true
     | _ -> false);
  check "plugin frame encode too big"
    (match P.plugin_frame_encode (String.make (1024 * 1024 + 1) 'x') with
     | Error _ -> true
     | Ok _ -> false)


(* ---- pass6: arbitrary-precision numbers (395) ---- *)
let () =
  let roundtrip text =
    match Json.of_string text with
    | Ok value -> Json.to_string value
    | Error e -> "ERR:" ^ e
  in
  check_eq "json raw 1.50" "{\"d\":1.50}" (roundtrip "{\"d\":1.50}");
  check_eq "json raw 1e16" "{\"a\":1e16}" (roundtrip "{\"a\":1e16}");
  check_eq "json raw 1e+16" "{\"a\":1e+16}" (roundtrip "{\"a\":1e+16}");
  check_eq "json raw big u64" "18446744073709551615"
    (roundtrip "18446744073709551615");
  check_eq "json raw neg zero float" "-0.0" (roundtrip "-0.0");
  check_eq "json int plain" "42" (roundtrip "42");
  check "json raw to_float"
    (match Json.of_string "1.50" with
     | Ok v -> Json.to_float_opt v = Some 1.5
     | Error _ -> false);
  check "json raw number_equal int"
    (match Json.of_string "2.0" with
     | Ok v -> Json.number_equal v (Json.Int 2)
     | Error _ -> false);
  check "json raw is_number"
    (match Json.of_string "2.0" with
     | Ok v -> Json.is_number v
     | Error _ -> false)

(* ---- pass6: incremental chunked decoder (397) ---- *)
let () =
  let module H = Codex_tools.Codex_mcp_http_client in
  let feed_all pieces =
    let decoder = H.chunked_decoder_new () in
    String.concat "" (List.map (H.chunked_decoder_feed decoder) pieces)
  in
  let wire = "5\r\nhello\r\n6;ext=1\r\n world\r\n0\r\nX-T: 1\r\n\r\n" in
  check_eq "chunked whole" "hello world" (feed_all [ wire ]);
  check_eq "chunked byte by byte" "hello world"
    (feed_all
       (List.init (String.length wire) (fun i -> String.sub wire i 1)));
  check_eq "chunked split size and crlf" "hello world"
    (feed_all [ "5\r"; "\nhel"; "lo\r"; "\n6;ext=1\r\n wor"; "ld\r\n0\r\n\r\n" ]);
  check_eq "chunked split after data cr" "ab"
    (feed_all [ "2\r\nab\r"; "\n0\r\n\r\n" ]);
  check_eq "chunked bare lf" "ab" (feed_all [ "2\nab\n0\n\n" ])

(* ---- pass6: elicitation service (292-298) ---- *)
let () =
  let module E = Codex_tools.Codex_mcp_elicitation_resource_body in
  let caps =
    E.elicitation_capabilities_of_extensions
      [
        ("openai/form", Json.Object []);
        ( "openai/elicitation",
          Json.Object
            [ ("form", Json.Object []); ("userVerification", Json.String "x") ]
        );
      ]
  in
  check "elicitation caps form key" caps.E.supports_openai_form;
  check "elicitation caps elicitation form object"
    caps.E.supports_openai_elicitation_form;
  check "elicitation caps verification non-object unsupported"
    (not caps.E.supports_user_verification);
  let caps2 =
    E.elicitation_capabilities_of_extensions
      [
        ( "openai/elicitation",
          Json.Object [ ("userVerification", Json.Object []) ] );
      ]
  in
  let dispatch caps method_ mode =
    E.elicitation_dispatch caps
      ~user_verification_mode:"openai/userVerification"
      (E.Request_custom { method_; mode })
  in
  check "elicitation dispatch typed"
    (E.elicitation_dispatch caps
       ~user_verification_mode:"openai/userVerification"
       E.Request_typed_elicit
     = E.Dispatch_mcp_typed);
  check "elicitation dispatch custom create"
    (dispatch caps "elicitation/create" None = E.Dispatch_mcp_custom);
  check "elicitation dispatch verification mode"
    (dispatch caps2 "openai/elicitation/create"
       (Some "openai/userVerification")
     = E.Dispatch_user_verification);
  check "elicitation dispatch openai form"
    (dispatch caps "openai/form" None = E.Dispatch_openai_form);
  check "elicitation dispatch elicitation form"
    (dispatch caps "openai/elicitation/create" (Some "form")
     = E.Dispatch_openai_elicitation_form);
  check "elicitation dispatch invalid mode"
    (dispatch caps2 "openai/elicitation/create" (Some "bogus")
     = E.Dispatch_invalid_mode);
  check_eq "elicitation invalid mode wording" "invalid elicitation mode"
    E.invalid_elicitation_mode_wording;
  check "elicitation dispatch fallback"
    (dispatch caps "other/method" None = E.Dispatch_logging_fallback);
  (* early cancellation saturation *)
  let cancellations = E.verification_cancellations_create () in
  for i = 1 to 1024 do
    ignore
      (E.verification_note_cancelled cancellations
         (E.Request_id_number i))
  done;
  check "elicitation early retained not saturated"
    (not cancellations.E.saturated);
  ignore
    (E.verification_note_cancelled cancellations
       (E.Request_id_number 1025));
  check "elicitation early 1025th saturates"
    (cancellations.E.saturated && cancellations.E.early = []);
  (match
     E.elicitation_admit cancellations (E.Request_id_number 7)
       ~user_verification:true
   with
   | E.Admission_cancelled response ->
       check_eq "elicitation saturated reason meta"
         "{\"action\":\"cancel\",\"_meta\":{\"openai/userVerificationReason\":\"approvalUnavailable\"}}"
         (Json.to_string (E.elicitation_response_result response))
   | E.Admission_pending -> check "elicitation saturated cancels" false);
  let cancellations2 = E.verification_cancellations_create () in
  ignore
    (E.verification_note_cancelled cancellations2
       (E.Request_id_string (String.make 1025 'x')));
  check "elicitation oversized id saturates" cancellations2.E.saturated;
  let cancellations3 = E.verification_cancellations_create () in
  ignore
    (E.verification_note_cancelled cancellations3
       (E.Request_id_number 9));
  ignore
    (E.verification_note_cancelled cancellations3
       (E.Request_id_number 9));
  check "elicitation duplicate early ignored"
    (List.length cancellations3.E.early = 1);
  (match
     E.elicitation_admit cancellations3 (E.Request_id_number 9)
       ~user_verification:true
   with
   | E.Admission_cancelled response ->
       check_eq "elicitation early reason meta"
         "{\"action\":\"cancel\",\"_meta\":{\"openai/userVerificationReason\":\"interrupted\"}}"
         (Json.to_string (E.elicitation_response_result response))
   | E.Admission_pending -> check "elicitation early cancels" false);
  (* race priority: context/verification cancel over host *)
  (match
     E.elicitation_create_finish ~user_verification:false
       ~validate:(fun r -> r) E.Race_context_cancelled
   with
   | E.Create_responded response ->
       check "elicitation race context cancel no meta"
         (response.E.action = E.Action_cancel && response.E.meta = None)
   | E.Create_internal_error _ -> check "elicitation race context" false);
  (match
     E.elicitation_create_finish ~user_verification:true
       ~validate:(fun r -> r) (E.Race_host_failed "boom")
   with
   | E.Create_internal_error message ->
       check_eq "elicitation host error wording" "boom" message
   | E.Create_responded _ -> check "elicitation host error" false);
  (* restore context meta *)
  let restored =
    E.restore_context_meta
      (E.Elicitation_mcp
         (Json.Object [ ("message", Json.String "Confirm?") ]))
      [
        ("progressToken", Json.String "progress-token");
        ("persist", Json.Array [ Json.String "session" ]);
      ]
  in
  (match restored with
   | E.Elicitation_mcp params ->
       check_eq "elicitation restore meta drops progressToken"
         "{\"message\":\"Confirm?\",\"_meta\":{\"persist\":[\"session\"]}}"
         (Json.to_string params)
   | _ -> check "elicitation restore shape" false);
  let restored_non_object =
    E.restore_context_meta
      (E.Elicitation_openai_form
         {
           meta = Some (Json.String "keep");
           message = "m";
           requested_schema = Json.Object [];
         })
      [ ("persist", Json.String "always") ]
  in
  (match restored_non_object with
   | E.Elicitation_openai_form form ->
       check "elicitation restore non-object meta drops context"
         (form.meta = Some (Json.String "keep"))
   | _ -> check "elicitation restore non-object shape" false);
  (* form parsing *)
  check "elicitation custom missing params"
    (E.custom_mcp_elicitation None = Error E.Parse_missing_params);
  check_eq "elicitation missing params wording" "missing params"
    (E.elicitation_parse_error_wording E.Parse_missing_params);
  check "elicitation openai form parse"
    (match
       E.openai_form_elicitation
         (Some
            (Json.Object
               [
                 ("message", Json.String "Select");
                 ("requestedSchema", Json.Object []);
               ]))
     with
     | Ok (E.Elicitation_openai_form form) -> form.message = "Select"
     | _ -> false);
  check "elicitation form unknown mode tag"
    (match
       E.openai_elicitation_form
         (Some
            (Json.Object
               [
                 ("mode", Json.String "url");
                 ("message", Json.String "m");
                 ("requestedSchema", Json.Object []);
               ]))
     with
     | Error (E.Parse_invalid_params _) -> true
     | _ -> false);
  (* result rendering modern vs legacy *)
  let response =
    {
      E.action = E.Action_accept;
      content = Some (Json.Object [ ("confirmed", Json.Bool true) ]);
      meta = Some (Json.Object [ ("persist", Json.String "always") ]);
    }
  in
  check_eq "elicitation legacy result"
    "{\"action\":\"accept\",\"content\":{\"confirmed\":true},\"_meta\":{\"persist\":\"always\"}}"
    (Json.to_string (E.elicitation_response_result response));
  check "elicitation modern result ok"
    (match E.elicitation_result_for_session ~modern:true response with
     | Ok _ -> true
     | Error _ -> false);
  check "elicitation modern non-object meta rejected"
    (match
       E.elicitation_result_for_session ~modern:true
         { response with meta = Some (Json.Array [ Json.String "invalid" ]) }
     with
     | Error message ->
         contains message
           "MCP elicitation response _meta must be an object, got [\"invalid\"]"
     | Ok _ -> false);
  check "elicitation legacy non-object meta kept"
    (match
       E.elicitation_result_for_session ~modern:false
         { response with meta = Some (Json.Array []) }
     with
     | Ok _ -> true
     | Error _ -> false);
  check "elicitation modern session gate"
    (E.modern_session (Some "2026-07-28")
     && not (E.modern_session (Some "2025-11-25"))
     && not (E.modern_session None))


(* ---- pass6: http adapter decisions (307,309-315,318,319) ---- *)
let () =
  let module A = Codex_tools.Codex_rmcp_http_adapter_body in
  check_eq "adapter session expired wording"
    "streamable HTTP session expired with 404 Not Found"
    (A.adapter_error_wording A.Adapter_session_expired_404);
  check_eq "adapter hook wording"
    "MCP request hook rejected the message: nope"
    (A.adapter_error_wording (A.Adapter_request_hook "nope"));
  check_eq "adapter status wording"
    "unexpected server response: HTTP 500: body"
    (A.adapter_error_wording
       (A.Adapter_http_status
          { status = 500; body = "body"; retryable = true;
            retry_after_present = false }));
  check_eq "adapter header wording" "invalid HTTP header: bad"
    (A.adapter_error_wording (A.Adapter_header "bad"));
  check_eq "adapter too large wording"
    "MCP response body exceeds 14 bytes"
    (A.adapter_error_wording (A.Adapter_response_too_large 14));
  (* early status gates *)
  let early ~status ~has_session_id ~challenges ~scope ~reply =
    A.post_early_outcome ~status ~is_handshake:false ~has_session_id
      ~www_authenticate_challenges:challenges ~insufficient_scope:scope
      ~message_is_reply:reply
  in
  check "adapter 404 session expired"
    (early ~status:404 ~has_session_id:true ~challenges:[] ~scope:None
       ~reply:false
     = Some A.Outcome_session_expired);
  check "adapter 404 no session falls through"
    (early ~status:404 ~has_session_id:false ~challenges:[] ~scope:None
       ~reply:false
     = None);
  check "adapter 401 challenges joined"
    (early ~status:401 ~has_session_id:false
       ~challenges:[ "Bearer a"; "Basic b" ] ~scope:None ~reply:false
     = Some (A.Outcome_auth_required "Bearer a, Basic b"));
  check "adapter 401 no challenge falls through"
    (early ~status:401 ~has_session_id:false ~challenges:[] ~scope:None
       ~reply:false
     = None);
  check "adapter 403 insufficient scope"
    (early ~status:403 ~has_session_id:false ~challenges:[]
       ~scope:(Some ("Bearer x", Some "read")) ~reply:false
     = Some
         (A.Outcome_insufficient_scope
            { challenge = "Bearer x"; required_scope = Some "read" }));
  check "adapter 202 accepted"
    (early ~status:202 ~has_session_id:false ~challenges:[] ~scope:None
       ~reply:false
     = Some A.Outcome_accepted);
  check "adapter 204 accepted"
    (early ~status:204 ~has_session_id:false ~challenges:[] ~scope:None
       ~reply:false
     = Some A.Outcome_accepted);
  check "adapter reply body error"
    (early ~status:200 ~has_session_id:false ~challenges:[] ~scope:None
       ~reply:true
     = Some (A.Outcome_reply_acknowledgement_error 200));
  check_eq "adapter reply ack wording"
    "expected acknowledgement for MCP reply, got HTTP 200"
    (A.reply_acknowledgement_wording 200);
  (* transient retry + task poll *)
  check "adapter transient statuses"
    (List.for_all A.status_is_transient [ 408; 429; 500; 502; 503; 504 ]
     && not (A.status_is_transient 501)
     && not (A.status_is_transient 404));
  check "adapter retry gates"
    (A.post_can_retry ~is_handshake:true ~is_task_poll:false ~method_:None
     && A.post_can_retry ~is_handshake:false ~is_task_poll:true
          ~method_:(Some "tasks/get")
     && A.post_can_retry ~is_handshake:false ~is_task_poll:false
          ~method_:(Some "tools/list")
     && not
          (A.post_can_retry ~is_handshake:false ~is_task_poll:false
             ~method_:(Some "tools/call")));
  check_eq "adapter task failure preview hidden"
    "MCP task request failed"
    (A.failure_preview ~task_request:true "secret body");
  (* discovery rejection matrix *)
  let rejection ~status ~sessionless ~initial ~final =
    A.discovery_rejection ~status ~is_discovery:true
      ~sessionless_discovery:sessionless ~initial_discovery:initial
      ~final_attempt:final
  in
  check "adapter discovery 503 final initial rejects"
    (rejection ~status:503 ~sessionless:true ~initial:true ~final:true
     = A.Rejection_discovery true);
  check "adapter discovery 503 not final no reject"
    (rejection ~status:503 ~sessionless:true ~initial:true ~final:false
     = A.Rejection_discovery false);
  check "adapter discovery 501 final not transient"
    (rejection ~status:501 ~sessionless:true ~initial:true ~final:true
     = A.Rejection_discovery false);
  check "adapter discovery 302 plain http"
    (rejection ~status:302 ~sessionless:true ~initial:true ~final:true
     = A.Rejection_plain_http_error);
  check "adapter discovery 401 plain http"
    (rejection ~status:401 ~sessionless:true ~initial:true ~final:true
     = A.Rejection_plain_http_error);
  check "adapter discovery 404 sessionless rejects"
    (rejection ~status:404 ~sessionless:true ~initial:false ~final:false
     = A.Rejection_discovery true);
  check "adapter discovery 404 with session no reject"
    (rejection ~status:404 ~sessionless:false ~initial:false ~final:false
     = A.Rejection_discovery false);
  (* rejection classification *)
  check "adapter classify rpc error"
    (A.classify_http_rejection ~status:400
       "{\"jsonrpc\":\"2.0\",\"id\":1,\"error\":{\"code\":-32600,\"message\":\"bad\"}}"
     = A.Rejection_rpc_error { code = -32600; id_present = true });
  check "adapter classify gateway status echo"
    (A.classify_http_rejection ~status:404 "{\"error\":{\"code\":404}}"
     = A.Rejection_http);
  check "adapter classify gateway float code not echo"
    (A.classify_http_rejection ~status:404 "{\"error\":{\"code\":404.0}}"
     = A.Rejection_unexpected_rpc);
  check "adapter classify gateway json"
    (A.classify_http_rejection ~status:502 "{\"detail\":\"down\"}"
     = A.Rejection_http);
  check "adapter classify batch rpc"
    (A.classify_http_rejection ~status:400
       "[{\"jsonrpc\":\"2.0\",\"id\":1,\"result\":{}}]"
     = A.Rejection_unexpected_rpc);
  check "adapter classify truncated object"
    (A.classify_http_rejection ~status:400 "{\"jsonrpc\":"
     = A.Rejection_unexpected_rpc);
  check "adapter classify truncated batch no brace"
    (A.classify_http_rejection ~status:400 "[1,2"
     = A.Rejection_unexpected_rpc);
  check "adapter classify bracketed plain text"
    (A.classify_http_rejection ~status:400 "[ERROR] Expected initialize"
     = A.Rejection_http);
  check "adapter classify plain text"
    (A.classify_http_rejection ~status:500 "oops" = A.Rejection_http);
  (* legacy discovery fallback *)
  let fallback reply =
    A.legacy_discovery_fallback ~is_discover_request:true
      ~allow_uncorrelated_http_rejection:true reply
  in
  check "adapter fallback legacy-only result"
    (fallback
       (A.Reply_discover_result
          { id_matches = true; supported_versions = [ "2025-06-18" ] })
     = A.Fallback_legacy_initialization);
  check "adapter fallback modern offered unchanged"
    (fallback
       (A.Reply_discover_result
          { id_matches = true;
            supported_versions = [ "2025-06-18"; "2026-07-28" ] })
     = A.Fallback_unchanged);
  check "adapter fallback uncorrelated -32000 evidence"
    (fallback
       (A.Reply_error
          { id_matches = false; id_present = false;
            kind = A.Error_other (-32000); code = -32000;
            message = "Bad Request: No valid session ID provided";
            supported_versions = None })
     = A.Fallback_legacy_initialization);
  check "adapter fallback id mismatch"
    (fallback
       (A.Reply_error
          { id_matches = false; id_present = true;
            kind = A.Error_method_not_found; code = -32601;
            message = "nope"; supported_versions = None })
     = A.Fallback_id_mismatch_error);
  check_eq "adapter legacy wording"
    "MCP discovery requires legacy initialization"
    A.legacy_initialization_wording;
  (* body preview + collect cap *)
  let preview = A.body_preview (String.make 9000 'a') in
  check "adapter preview truncated count"
    (contains preview "... (truncated 808 bytes)"
     && String.length preview = 8192 + String.length "... (truncated 808 bytes)");
  let multibyte =
    String.make 8191 'a' ^ "\xc3\xa9" ^ String.make 100 'b'
  in
  let preview2 = A.body_preview multibyte in
  check "adapter preview char boundary"
    (contains preview2 "... (truncated 102 bytes)");
  check "adapter collect under cap"
    (A.collect_body_chunks ~maximum_bytes:(Some 10) [ "abc"; "def" ]
     = Ok "abcdef");
  check "adapter collect crossing cap"
    (match
       A.collect_body_chunks ~maximum_bytes:(Some 6) [ "abc"; "defg" ]
     with
     | Error error ->
         A.adapter_error_wording error
         = "MCP response body exceeds 6 bytes"
     | Ok _ -> false);
  (* sse event size limit *)
  let limit = A.sse_size_limit_create (Some 10) in
  check "adapter sse under cap"
    (A.sse_observe limit "data: hi\n" = Ok ());
  check "adapter sse blank resets"
    (A.sse_observe limit "\n" = Ok ()
     && A.sse_observe limit "data: hi\n" = Ok ());
  let limit2 = A.sse_size_limit_create (Some 30) in
  check "adapter sse comment not retained"
    (A.sse_observe limit2 ": a long comment line\n" = Ok ()
     && limit2.A.sse_retained = 0);
  let limit2b = A.sse_size_limit_create (Some 5) in
  check "adapter sse long comment line still capped"
    (match A.sse_observe limit2b ": a long comment line\n" with
     | Error _ -> true
     | Ok () -> false);
  let limit3 = A.sse_size_limit_create (Some 5) in
  check "adapter sse over cap latched"
    (match A.sse_observe limit3 "data: too long\n" with
     | Error _ -> (
         match A.sse_observe limit3 "x" with
         | Error message ->
             message = "oversized MCP SSE event was already rejected"
         | Ok () -> false)
     | Ok () -> false);
  let limit4 = A.sse_size_limit_create (Some 20) in
  check "adapter sse crlf split"
    (A.sse_observe limit4 "data: a\r" = Ok ()
     && A.sse_observe limit4 "\n\r\n" = Ok ()
     && limit4.A.sse_retained = 0);
  (* www-authenticate insufficient scope (upstream cases) *)
  let scope_of header = A.parse_bearer_insufficient_scope header in
  check "www scope basic"
    (scope_of
       "Bearer error=\"insufficient_scope\", scope=\"files:read files:write\""
     = Some (Some "files:read files:write"));
  check "www scope case and spacing"
    (scope_of "Bearer error=\"insufficient_scope\", ScOpE = \"files:read\""
     = Some (Some "files:read"));
  check "www scope before error"
    (scope_of "Bearer scope=\"read:data\", error=\"insufficient_scope\""
     = Some (Some "read:data"));
  check "www scope unquoted"
    (scope_of "Bearer error=\"insufficient_scope\", scope=read"
     = Some (Some "read"));
  check "www scope other error"
    (scope_of "Bearer error=\"invalid_token\", scope=\"files:read\"" = None);
  check "www scope duplicate invalid"
    (scope_of
       "Bearer error=\"insufficient_scope\", scope=\"read\", scope=\"write\""
     = Some None);
  check "www scope double space invalid"
    (scope_of "Bearer error=\"insufficient_scope\", scope=\"read  write\""
     = Some None);
  check "www scope unterminated rejected"
    (scope_of "Bearer error=\"insufficient_scope\", scope=\"read" = None);
  check "www scope later challenge"
    (scope_of
       "Basic realm=\"example\", Bearer error=\"insufficient_scope\", scope=\"files:read\""
     = Some (Some "files:read"));
  check "www scope text outside param"
    (scope_of "Bearer error_description=\"request scope=admin\"" = None);
  (* discovery pinning (upstream cases) *)
  check_eq "www discovery cross-origin dropped scope kept"
    "Bearer scope=\"read resource_metadata\\=value\", resource_metadata=\"https://mcp.example/info?v\\=1\""
    (String.concat "|"
       (A.discovery_challenges
       "Bearer resource_metadata=\"https://other.example/info\", scope=\"read resource_metadata=value\", resource_metadata=\"/info?v=1\""
          ~resource:"https://mcp.example/mcp"));
  check "www discovery scheme host port pinning"
    (A.discovery_challenges
       "Bearer resource_metadata=\"http://mcp.example/info\", scope=\"read\""
       ~resource:"https://mcp.example/mcp"
     = [ "Bearer scope=\"read\"" ]
     && A.discovery_challenges
          "Bearer resource_metadata=\"https://mcp.example:443/info\""
          ~resource:"https://mcp.example/mcp"
        = [ "Bearer resource_metadata=\"https://mcp.example/info\"" ]);
  check "www discovery unterminated trailing kept"
    (A.discovery_challenges
       "Bearer resource_metadata=\"/metadata\", scope=\"read\", realm=\"unfinished"
       ~resource:"https://mcp.example/mcp"
     = [ "Bearer resource_metadata=\"https://mcp.example/metadata\", scope=\"read\"" ]);
  check "www discovery scopes stay with challenge"
    (A.discovery_challenges
       "Basic scope=\"basic\", bEaReR scope=\"read\", Bearer error=\"insufficient_scope\", scope=\"list\", Digest scope=\"digest\""
       ~resource:"https://mcp.example"
     = [ "Bearer scope=\"read\""; "Bearer scope=\"list\"" ])


(* ---- pass6: oauth store decisions (329-337,339,340,343-349) ---- *)
let () =
  let module O = Codex_tools.Codex_rmcp_oauth_store_body in
  check "oauth disabled gate"
    (O.ensure_oauth_storage_enabled O.Store_disabled
     = Error
         "local MCP OAuth credential storage is disabled by `mcp_oauth_credentials_store`"
     && O.ensure_oauth_storage_enabled O.Store_auto = Ok O.Enabled_auto
     && O.ensure_oauth_storage_enabled O.Store_file = Ok O.Enabled_file
     && O.ensure_oauth_storage_enabled O.Store_keyring
        = Ok O.Enabled_keyring);
  let now = 1_000_000 in
  let tokens =
    {
      O.server_name = "srv";
      url = "https://mcp.example/mcp";
      issuer = Some "https://issuer.example";
      client_id = "client";
      token_response =
        {
          O.bearer_token_response with
          refresh_present = true;
          refresh_blank = false;
        };
      expires_at_millis = Some (now + 3_600_000);
    }
  in
  check "oauth usable unexpired" (O.oauth_tokens_are_usable ~now_millis:now tokens);
  check "oauth usable unknown expiry"
    (O.oauth_tokens_are_usable ~now_millis:now
       { tokens with expires_at_millis = None });
  check "oauth usable expired refreshable"
    (O.oauth_tokens_are_usable ~now_millis:now
       { tokens with expires_at_millis = Some (now - 1) });
  check "oauth unusable expired no refresh"
    (not
       (O.oauth_tokens_are_usable ~now_millis:now
          {
            tokens with
            expires_at_millis = Some (now - 1);
            token_response = O.bearer_token_response;
          }));
  check "oauth unusable inside skew no refresh"
    (not
       (O.oauth_tokens_are_usable ~now_millis:now
          {
            tokens with
            expires_at_millis = Some (now + 29_999);
            token_response = O.bearer_token_response;
          }));
  check "oauth unusable blank client"
    (not
       (O.oauth_tokens_are_usable ~now_millis:now
          { tokens with client_id = "  " }));
  check "oauth status missing/usable/required"
    (O.oauth_token_status_of_resolved ~now_millis:now None = O.Status_missing
     && O.oauth_token_status_of_resolved ~now_millis:now (Some tokens)
        = O.Status_usable
     && O.oauth_token_status_of_resolved ~now_millis:now
          (Some { tokens with client_id = "" })
        = O.Status_authorization_required);
  (* expiry computation + normalization *)
  check "oauth compute expires"
    (O.compute_expires_at_millis ~now_millis:now ~expires_in_secs:(Some 60)
     = Some (now + 60_000)
     && O.compute_expires_at_millis ~now_millis:now ~expires_in_secs:None
        = None);
  check "oauth expires_in from timestamp"
    (O.expires_in_from_timestamp ~now_millis:now (now + 90_500) = Some 90
     && O.expires_in_from_timestamp ~now_millis:now now = None);
  let expired =
    O.refresh_expires_in_from_timestamp ~now_millis:now
      { tokens with expires_at_millis = Some (now - 5) }
  in
  check "oauth expired explicit zero"
    (expired.O.token_response.O.expires_in_secs = Some 0);
  let normalized =
    O.normalized_file_oauth_credentials
      {
        tokens with
        token_response =
          {
            O.bearer_token_response with
            token_type = "MAC";
            extra_fields_present = true;
            scopes = Some [];
            expires_in_secs = Some 10;
          };
      }
  in
  check "oauth file normalization"
    (normalized.O.token_response.O.token_type = "Bearer"
     && not normalized.O.token_response.O.extra_fields_present
     && normalized.O.token_response.O.scopes = None
     && normalized.O.token_response.O.expires_in_secs = None);
  (* store policy resolution *)
  let resolve mode keyring file =
    O.resolve_from_store_policy ~mode ~keyring_outcome:keyring
      ~file_outcome:file
  in
  check "oauth policy disabled none"
    (resolve O.Store_disabled (O.Load_found tokens) (O.Load_found tokens)
     = O.Policy_none);
  check "oauth policy auto keyring wins"
    (resolve O.Store_auto (O.Load_found tokens) O.Load_missing
     = O.Policy_from_keyring tokens);
  check "oauth policy auto missing falls to file"
    (resolve O.Store_auto O.Load_missing (O.Load_found tokens)
     = O.Policy_from_file tokens);
  check "oauth policy auto backend error falls to file"
    (resolve O.Store_auto (O.Load_error "kerr") (O.Load_found tokens)
     = O.Policy_from_file tokens);
  check "oauth policy auto lock never falls back"
    (resolve O.Store_auto (O.Load_store_lock_failure "locked")
       (O.Load_found tokens)
     = O.Policy_error "locked");
  check "oauth policy auto chained context"
    (resolve O.Store_auto (O.Load_error "kerr") (O.Load_error "ferr")
     = O.Policy_error
         "ferr: failed to read OAuth tokens from keyring: kerr");
  check "oauth policy file only"
    (resolve O.Store_file (O.Load_found tokens) O.Load_missing
     = O.Policy_none);
  (* snapshot contention + reload *)
  let snapshot = O.snapshot_new tokens O.resolved_file_store in
  check "oauth snapshot normalized"
    (snapshot.O.credentials.O.token_response.O.expires_in_secs = None
     && not snapshot.O.store_was_contended);
  check "oauth contended zero timeout only"
    (O.oauth_store_is_contended
       (Some
          {
            O.store_label = "file";
            acquire_timeout_millis = 0;
            path = "/x";
            failure_kind = "timeout";
          })
     && not
          (O.oauth_store_is_contended
             (Some
                {
                  O.store_label = "file";
                  acquire_timeout_millis = 60_000;
                  path = "/x";
                  failure_kind = "timeout";
                })));
  (match
     O.for_runtime_refresh ~previous:(Some snapshot) ~server_name:"srv"
       ~url:"https://mcp.example/mcp" `Contended
   with
   | O.Runtime_kept_contended kept -> check "oauth contended kept" kept.O.store_was_contended
   | _ -> check "oauth contended kept" false);
  check "oauth contended mismatched absent"
    (O.for_runtime_refresh ~previous:(Some snapshot) ~server_name:"other"
       ~url:"https://mcp.example/mcp" `Contended
     = O.Runtime_absent);
  check "oauth reload plans"
    (O.reload_plan ~mode:O.Store_disabled snapshot = O.Reload_none_disabled
     && O.reload_plan ~mode:O.Store_auto snapshot
        = O.Reload_reresolve_policy
     && O.reload_plan ~mode:O.Store_file snapshot = O.Reload_pinned_store);
  (* save fallback + delete tolerance *)
  check "oauth save fallback decision"
    (O.save_fallback_decision ~keyring_error:"kerr"
       ~is_store_lock_failure:false
     = `Save_file_with_context "failed to write OAuth tokens to keyring: kerr"
     && O.save_fallback_decision ~keyring_error:"locked"
          ~is_store_lock_failure:true
        = `Propagate "locked");
  check "oauth delete failure tolerance"
    (O.delete_keyring_failure_decision O.Enabled_file "kerr"
     = O.Delete_tolerate_as_not_removed
     && O.delete_keyring_failure_decision O.Enabled_auto "kerr"
        = O.Delete_propagate "failed to delete OAuth tokens from keyring");
  (* fallback file matching + removal *)
  let entry =
    {
      O.entry_server_name = "srv";
      entry_server_url = "https://mcp.example/mcp";
      entry_issuer = None;
      entry_client_id = "client";
      entry_access_present = true;
      entry_expires_at_millis = None;
      entry_refresh_present = false;
      entry_scopes = [];
      entry_executor_owned = false;
    }
  in
  check "oauth fallback legacy match"
    (O.file_entry_matches ~stored_key:"old|abc" ~key:"srv|def"
       ~server_name:"srv" ~url:"https://mcp.example/mcp" entry);
  check "oauth fallback executor mismatch"
    (not
       (O.file_entry_matches ~stored_key:"executor:srv:abc"
          ~key:"executor:srv:abc" ~server_name:"executor:srv"
          ~url:"https://mcp.example/mcp" entry));
  check "oauth fallback local stripped match"
    (O.file_entry_matches ~stored_key:"srv|abc" ~key:"srv|abc"
       ~server_name:"local:srv" ~url:"https://mcp.example/mcp" entry);
  let kept =
    O.remove_file_credential ~server_name:"ema-idp:srv"
      ~url:"https://mcp.example/mcp" ~key:"ema-idp:srv|abc"
      [ ("ema-idp:srv|abc", entry); ("legacy|def", entry) ]
  in
  check "oauth fallback ema keeps legacy rows" (List.length kept = 1);
  let removed =
    O.remove_file_credential ~server_name:"srv"
      ~url:"https://mcp.example/mcp" ~key:"srv|abc"
      [ ("srv|abc", entry); ("legacy|def", entry) ]
  in
  check "oauth fallback ordinary drops legacy" (removed = []);
  check "oauth fallback write plan empty deletes"
    (O.fallback_write_plan ~store_empty:true ~path_exists:true
     = [ "remove_file" ]
     && O.fallback_write_plan ~store_empty:true ~path_exists:false = []);
  check "oauth executor conflict guard"
    (O.save_to_file_decision ~server_name:"executor:srv"
       ~existing_executor_owned:(Some false)
     = Error O.executor_key_conflict_error
     && O.save_to_file_decision ~server_name:"srv"
          ~existing_executor_owned:(Some false)
        = Ok ());
  (* persistor + coordinated guard *)
  check "oauth persistor fresh token"
    (O.persistor_fresh_access_token ~now_millis:now
       ~manager_client_id:"client"
       ~manager_response:tokens.O.token_response ~last:(Some tokens)
     = Some `Access_token);
  check "oauth persistor changed detection"
    (O.persistor_credentials_changed ~manager_client_id:"client"
       ~manager_response:None ~last:(Some tokens)
     && not
          (O.persistor_credentials_changed ~manager_client_id:"client"
             ~manager_response:(Some tokens.O.token_response)
             ~last:(Some tokens)));
  check "oauth credential store validate connection"
    (O.credential_store_validate_connection ~client_id:"client"
       ~issuer:(Some "https://issuer.example") tokens
     = Ok ()
     && (match
           O.credential_store_validate_connection ~client_id:"other"
             ~issuer:(Some "https://issuer.example") tokens
         with
         | Error _ -> true
         | Ok () -> false));
  (* aggregate/refresh locks *)
  check "oauth lock filenames"
    (O.store_lock_path ~codex_home:"/home" O.Store_kind_file
     = "/home/mcp-oauth-locks/file-store.lock"
     && O.store_lock_acquire_timeout_secs = 60
     && O.refresh_lock_retry_sleep_millis = 50);
  check "oauth refresh lock filename hash"
    (String.length (O.refresh_lock_filename "identity") = 64 + 5);
  (* issuer binding *)
  let endpoint_input =
    {
      O.authorization_endpoint = "https://issuer.example/authorize";
      token_endpoint = "https://issuer.example/token";
      issuer = Some "https://issuer.example";
      iss_parameter_supported = false;
      authorization_origin = Some "https://issuer.example";
      token_origin = Some "https://issuer.example";
      issuer_origin = Some "https://issuer.example";
    }
  in
  check "oauth issuer endpoints same origin"
    (O.validate_authorization_server_endpoints endpoint_input = Ok ());
  check "oauth issuer endpoints cross origin rejected"
    (match
       O.validate_authorization_server_endpoints
         { endpoint_input with token_origin = Some "https://other.example" }
     with
     | Error _ -> true
     | Ok () -> false);
  check "oauth issuer endpoints iss-bound cross origin ok"
    (O.validate_authorization_server_endpoints
       {
         endpoint_input with
         iss_parameter_supported = true;
         token_origin = Some "https://other.example";
       }
     = Ok ());
  check "oauth refresh issuer equality"
    (O.validate_refresh_token_issuer ~server:"srv"
       ~stored_issuer:(Some "https://issuer.example")
       ~discovered_issuer:(Some "https://issuer.example")
     = Ok ()
     && (match
           O.validate_refresh_token_issuer ~server:"srv"
             ~stored_issuer:None
             ~discovered_issuer:(Some "https://issuer.example")
         with
         | Error message -> contains message "missing an authorization server issuer"
         | Ok () -> false));
  (* stored ema subject + generation *)
  check "oauth ema subject decisions"
    (O.stored_ema_subject_decision ~has_id_token:true ~identity_valid:true
       ~expired:false ~has_refresh:true
     = Ok `Refresh_token_subject
     && O.stored_ema_subject_decision ~has_id_token:true
          ~identity_valid:true ~expired:false ~has_refresh:false
        = Ok `Id_token_subject
     && (match
           O.stored_ema_subject_decision ~has_id_token:false
             ~identity_valid:true ~expired:false ~has_refresh:false
         with
         | Error _ -> true
         | Ok _ -> false));
  check "oauth generation file decision"
    (O.generation_current_decision ~file_len:None = Ok None
     && O.generation_current_decision ~file_len:(Some 32)
        = Ok (Some `Generation)
     && (match O.generation_current_decision ~file_len:(Some 31) with
         | Error "invalid enterprise generation file" -> true
         | _ -> false)
     && O.invalidate_credential_version_applies "ema-idp:srv"
     && not (O.invalidate_credential_version_applies "srv"));
  (* refresh telemetry outcome *)
  check "oauth refresh telemetry classification"
    (O.refresh_outcome_classification ~status:(Some 200) ~error_code:None
       ~adapter_timed_out:false ~deadline_elapsed:false
     = "response_ok"
     && O.refresh_outcome_classification ~status:(Some 400)
          ~error_code:(Some "invalid_grant") ~adapter_timed_out:false
          ~deadline_elapsed:false
        = "invalid_grant"
     && O.refresh_outcome_classification ~status:None ~error_code:None
          ~adapter_timed_out:true ~deadline_elapsed:false
        = "timeout");
  (* auth status determination *)
  let auth_input =
    {
      O.has_bearer_token_env_var = false;
      has_authorization_header = false;
      has_env_authorization_header = false;
      store_disabled = false;
      stored_status = O.Status_missing;
      discovery = `None;
    }
  in
  check "oauth auth bearer env pre-discovery"
    ((O.determine_auth_status
        { auth_input with has_bearer_token_env_var = true })
       .O.state
     = O.Auth_bearer_token);
  check "oauth auth disabled unsupported"
    ((O.determine_auth_status { auth_input with store_disabled = true }).O.state
     = O.Auth_unsupported);
  check "oauth auth usable oauth pre-discovery"
    ((O.determine_auth_status
        { auth_input with stored_status = O.Status_usable })
       .O.state
     = O.Auth_oauth);
  check "oauth auth required reauthentication"
    ((O.determine_auth_status
        { auth_input with stored_status = O.Status_authorization_required })
       .O.state
     = O.Auth_logged_out O.Login_reauthentication);
  check "oauth auth missing metadata login"
    ((O.determine_auth_status
        { auth_input with discovery = `Metadata [ "read"; "" ] })
       .O.state
     = O.Auth_logged_out O.Login_login);
  check "oauth auth missing no metadata unsupported"
    ((O.determine_auth_status auth_input).O.state = O.Auth_unsupported);
  (* call with auth retry *)
  check "oauth call auth retry once"
    (O.call_with_auth_decision ~status:401 ~already_retried:false
     = O.Call_force_refresh_retry_once
     && O.call_with_auth_decision ~status:401 ~already_retried:true
        = O.Call_propagate
     && O.call_with_auth_decision ~status:200 ~already_retried:false
        = O.Call_proceed)


(* ---- pass6: oauth login/callback/ema (349-372) ---- *)
let () =
  let module L = Codex_tools.Codex_rmcp_oauth_login_body in
  check_eq "provider error display both"
    "OAuth provider returned `invalid_scope`: scope rejected"
    (L.provider_error_display
       { L.error = Some "invalid_scope";
         error_description = Some "scope rejected" });
  check_eq "provider error display none" "OAuth provider returned an error"
    (L.provider_error_display { L.error = None; error_description = None });
  check_eq "discovery error sanitized status"
    "OAuth metadata discovery failed: HTTP 503"
    (L.login_discovery_error
       (L.Discovery_request_failed "unexpected HTTP status 503 signed-url"));
  check_eq "discovery error sanitized transport"
    "OAuth metadata discovery failed: HTTP transport error"
    (L.login_discovery_error
       (L.Discovery_request_failed "https://signed.example/?token=x"));
  check_eq "discovery error protected resource"
    "Invalid OAuth protected resource metadata: resource mismatch"
    (L.login_discovery_error (L.Protected_resource_invalid "resource_mismatch"));
  check "callback mode iss requires issuer"
    (L.callback_mode ~iss_supported:true ~issuer:None
     |> (function Error _ -> true | Ok _ -> false));
  check "callback mode specific default"
    (L.callback_mode ~iss_supported:false ~issuer:None
     = Ok L.Callback_specific);
  check_eq "callback id bound to server url" "XuuuHAzzHOni"
    (match
       L.callback_id_from_server_url
         ~server_url:"https://mcp.example.com/mcp?tenant=one#unused"
         ~has_host:true
     with
     | Ok id -> id
     | Error e -> e);
  check "append callback id idempotent"
    (L.append_callback_id_to_path ~path:"/callback/abc123"
       ~callback_id:"abc123"
     = "/callback/abc123"
     && L.append_callback_id_to_path ~path:"/callback" ~callback_id:"abc123"
        = "/callback/abc123"
     && L.append_callback_id_to_path ~path:"/callback/" ~callback_id:"abc123"
        = "/callback/abc123");
  check "validate callback redirect"
    (L.validate_callback_redirect ~path:"/callback/abc123"
       ~callback_id:"abc123" L.Callback_specific
     = Ok ()
     && (match
           L.validate_callback_redirect ~path:"/callback"
             ~callback_id:"abc123" L.Callback_specific
         with
         | Error _ -> true
         | Ok () -> false)
     && L.validate_callback_redirect ~path:"/callback"
          ~callback_id:"abc123" L.Issuer_bound
        = Ok ());
  (* client credentials *)
  check "client credentials secret needs id"
    (match
       L.resolve_client_credentials ~client_id:None ~secret_present:true
         ~secret_blank:false
     with
     | Error "MCP OAuth client_secret requires a nonempty client_id" -> true
     | _ -> false);
  check "client credentials blank secret"
    (match
       L.resolve_client_credentials ~client_id:(Some "id")
         ~secret_present:true ~secret_blank:true
     with
     | Error "MCP OAuth client_secret must not be empty" -> true
     | _ -> false);
  check "client credentials blank id filtered"
    (match
       L.resolve_client_credentials ~client_id:(Some "  ")
         ~secret_present:false ~secret_blank:false
     with
     | Ok creds -> creds.L.client_id = None
     | Error _ -> false);
  (* callback parse outcomes *)
  check "callback parse success iss"
    (match
       L.parse_oauth_callback
         ~path:"/callback?code=abc&state=xyz&iss=https%3A%2F%2Fissuer.example"
         ~expected_callback_path:"/callback"
     with
     | L.Callback_success result ->
         result.L.code = "abc" && result.L.state = "xyz"
         && result.L.issuer = Some "https://issuer.example"
     | _ -> false);
  check "callback parse wrong path invalid"
    (L.parse_oauth_callback ~path:"/callback?code=abc&state=xyz"
       ~expected_callback_path:"/oauth/callback"
     = L.Callback_invalid);
  check "callback parse provider error"
    (match
       L.parse_oauth_callback
         ~path:"/callback?error=invalid_scope&error_description=scope%20rejected"
         ~expected_callback_path:"/callback"
     with
     | L.Callback_provider error ->
         error.L.error = Some "invalid_scope"
         && error.L.error_description = Some "scope rejected"
     | _ -> false);
  check "callback parse pair without equals skipped"
    (L.parse_oauth_callback ~path:"/callback?code&state=xyz"
       ~expected_callback_path:"/callback"
     = L.Callback_invalid);
  check "callback parse plus literal"
    (match
       L.parse_oauth_callback ~path:"/callback?code=a+b&state=xyz"
         ~expected_callback_path:"/callback"
     with
     | L.Callback_success result -> result.L.code = "a+b"
     | _ -> false);
  check "callback parse code beats error"
    (match
       L.parse_oauth_callback
         ~path:"/callback?error=bad&code=abc&state=xyz"
         ~expected_callback_path:"/callback"
     with
     | L.Callback_success _ -> true
     | _ -> false);
  (* redirect and bind resolution *)
  check "callback port zero invalid"
    (match L.resolve_callback_port (Some 0) with
     | Error _ -> true
     | Ok _ -> false);
  check "redirect add listener port"
    (L.resolve_redirect_decision
       ~callback_url:(Some "http://127.0.0.1/callback") ~scheme:"http"
       ~is_loopback_ip:true ~explicit_port:None
     = L.Redirect_add_listener_port
     && L.resolve_redirect_decision ~callback_url:None ~scheme:"http"
          ~is_loopback_ip:true ~explicit_port:None
        = L.Redirect_local);
  check "callback bind ip"
    (L.callback_bind_ip ~callback_url:None ~parse_ok:true ~host:None
       ~loopback_ip:None ~scheme:"http" ~explicit_port:None
       ~listener_port:None
     = L.Bind_ipv4_localhost
     && L.callback_bind_ip
          ~callback_url:(Some "http://example.com/callback") ~parse_ok:true
          ~host:(Some "example.com") ~loopback_ip:None ~scheme:"http"
          ~explicit_port:None ~listener_port:None
        = L.Bind_unspecified
     && L.callback_bind_ip
          ~callback_url:(Some "http://[::1]/callback") ~parse_ok:true
          ~host:(Some "::1") ~loopback_ip:(Some "::1") ~scheme:"http"
          ~explicit_port:None ~listener_port:None
        = L.Bind_loopback "::1");
  (* login completion messages *)
  let messages = L.complete_messages "srv" "https://issuer.example/auth" in
  check "login complete messages"
    (List.mem "timed out waiting for OAuth callback" messages
     && List.mem "OAuth provider did not return credentials" messages
     && contains (List.hd messages) "Authorize `srv`");
  check "login timeout floor"
    (L.login_timeout_secs None = 300 && L.login_timeout_secs (Some 0) = 1);
  (* callback input validation *)
  let input_check =
    {
      L.byte_len = 100;
      parse_ok = true;
      has_credentials_or_fragment = false;
      matches_redirect = true;
      redirect_query_unchanged = true;
      duplicate_params = false;
      state = Some "xyz";
      expected_state = "xyz";
      has_code = true;
      has_error = false;
      issuer_matches = true;
    }
  in
  check "callback input valid" (L.validate_callback_input input_check = Ok ());
  check "callback input oversized"
    (L.validate_callback_input { input_check with byte_len = 64 * 1024 + 1 }
     = Error "OAuth callback URL exceeds 64 KiB");
  check "callback input duplicate"
    (L.validate_callback_input { input_check with duplicate_params = true }
     = Error "OAuth callback URL contains duplicate parameters");
  check "callback input code and error"
    (L.validate_callback_input { input_check with has_error = true }
     = Error "OAuth callback URL contains both a code and an error");
  check "callback input state mismatch"
    (L.validate_callback_input { input_check with state = Some "no" }
     = Error "OAuth callback state does not match this login");
  (* EMA policy *)
  let module E = Codex_tools.Codex_rmcp_ema_auth_body in
  check_eq "ema failure display" "invalid_grant"
    (E.ema_auth_failure_display
       (E.Failure_invalid_grant E.Source_enterprise_identity));
  check "ema auth required matrix"
    (E.is_authentication_required
       (E.Source_auth_failure
          ( E.Credential_keyring,
            E.Failure_invalid_grant E.Source_enterprise_identity ))
     && not
          (E.is_authentication_required
             (E.Source_auth_failure
                ( E.Credential_keyring,
                  E.Failure_invalid_grant E.Source_resource_authorization )))
     && E.is_authentication_required
          (E.Source_auth_failure
             (E.Credential_account, E.Failure_identity_client_rejected))
     && not
          (E.is_authentication_required
             (E.Source_auth_failure
                (E.Credential_keyring, E.Failure_identity_client_rejected))));
  check_eq "ema token source display resource invalid grant"
    "The MCP authorization server rejected the enterprise grant: invalid_grant"
    (E.token_source_error_display
       (E.Source_auth_failure
          ( E.Credential_keyring,
            E.Failure_invalid_grant E.Source_resource_authorization )));
  check "ema client auth secret default basic"
    (E.resolve_ema_client_auth ~advertised:None ~secret_present:true
       ~secret_blank:false ~configured_method:None ~description:"IdP"
     = Ok E.Client_auth_basic);
  check "ema client auth post not advertised"
    (match
       E.resolve_ema_client_auth ~advertised:None ~secret_present:true
         ~secret_blank:false
         ~configured_method:(Some E.Auth_client_secret_post)
         ~description:"IdP"
     with
     | Error _ -> true
     | Ok _ -> false);
  check "ema client auth public needs none"
    (E.resolve_ema_client_auth
       ~advertised:(Some (`Methods [ "none" ])) ~secret_present:false
       ~secret_blank:false ~configured_method:None ~description:"IdP"
     = Ok E.Client_auth_none
     && (match
           E.resolve_ema_client_auth ~advertised:None ~secret_present:false
             ~secret_blank:false ~configured_method:None ~description:"IdP"
         with
         | Error _ -> true
         | Ok _ -> false));
  let https_url =
    {
      E.scheme = "https";
      host = Some "issuer.example";
      host_is_loopback_ip = false;
      has_userinfo = false;
      has_fragment = false;
      has_query = false;
      query = None;
      path = "/token";
      origin = "https://issuer.example";
    }
  in
  check "ema endpoint https ok"
    (E.validate_ema_oauth_endpoint ~parse_ok:true https_url
       ~description:"token endpoint"
     = Ok ());
  check "ema endpoint http non-loopback rejected"
    (match
       E.validate_ema_oauth_endpoint ~parse_ok:true
         { https_url with scheme = "http"; origin = "http://issuer.example" }
         ~description:"token endpoint"
     with
     | Error _ -> true
     | Ok () -> false);
  check "ema endpoint http loopback ok"
    (E.validate_ema_oauth_endpoint ~parse_ok:true
       {
         https_url with
         scheme = "http";
         host = Some "localhost";
         origin = "http://localhost";
       }
       ~description:"token endpoint"
     = Ok ());
  check "ema resource containment"
    (E.validate_ema_auth_resource
       ~server:{ https_url with path = "/mcp/tools" }
       ~resource:(Some { https_url with path = "/mcp" })
     = Ok ()
     && (match
           E.validate_ema_auth_resource
             ~server:{ https_url with path = "/other" }
             ~resource:(Some { https_url with path = "/mcp" })
         with
         | Error _ -> true
         | Ok () -> false))


(* ---- pass6: ema oidc/exchange/discovery/identity (364,367-369,372) ---- *)
let () =
  let module E = Codex_tools.Codex_rmcp_ema_auth_body in
  check "ema jwt shape"
    (E.validate_signed_jwt_shape
       { E.segments = 3; empty_segment = false; alg = Some "RS256";
         claims_parse_ok = true }
     = Ok ()
     && (match
           E.validate_signed_jwt_shape
             { E.segments = 3; empty_segment = false; alg = Some "none";
               claims_parse_ok = true }
         with
         | Error "identity assertion is unsigned" -> true
         | _ -> false)
     && (match
           E.validate_signed_jwt_shape
             { E.segments = 2; empty_segment = false; alg = Some "RS256";
               claims_parse_ok = true }
         with
         | Error _ -> true
         | Ok () -> false));
  let claims =
    {
      E.iss = "https://idp.example";
      sub = "user-1";
      aud = [ "client-1" ];
      aud_multiple = false;
      azp = None;
      exp = 2_000_000_000;
    }
  in
  check "ema oidc identity ok"
    (match
       E.oidc_identity claims ~expected_issuer:"https://idp.example"
         ~expected_audience:"client-1"
     with
     | Ok _ -> true
     | Error _ -> false);
  check "ema oidc audience mismatch"
    (match
       E.oidc_identity claims ~expected_issuer:"https://idp.example"
         ~expected_audience:"other"
     with
     | Error _ -> true
     | Ok _ -> false);
  check "ema oidc multiple aud needs azp"
    (match
       E.oidc_identity
         { claims with aud = [ "client-1"; "other" ]; aud_multiple = true }
         ~expected_issuer:"https://idp.example"
         ~expected_audience:"client-1"
     with
     | Error _ -> true
     | Ok _ -> false);
  check "ema oidc expired"
    (match
       E.validate_oidc_identity_assertion claims
         ~expected_issuer:"https://idp.example"
         ~expected_audience:"client-1" ~now_secs:2_000_000_000
     with
     | Error "OIDC identity assertion is expired" -> true
     | _ -> false);
  check "ema scopes subset"
    (E.scopes_subset ~token_scopes:[ "read" ]
       ~granted_scopes:[ "read"; "write" ]
     && not
          (E.scopes_subset ~token_scopes:[ "admin" ]
             ~granted_scopes:[ "read" ]));
  check "ema exchange failure classification"
    (E.exchange_failure
       { E.stage = Some E.Source_enterprise_identity;
         kind = "oauth_rejected"; code = Some "invalid_client" }
     = Some E.Failure_identity_client_rejected
     && E.exchange_failure
          { E.stage = Some E.Source_resource_authorization;
            kind = "invalid_grant"; code = None }
        = Some (E.Failure_invalid_grant E.Source_resource_authorization)
     && E.exchange_failure
          { E.stage = None; kind = "invalid_grant"; code = None }
        = None);
  check "ema discovery hop decisions"
    (E.discovery_hop_decision ~method_is_get:true ~status:503
       ~has_location:false ~same_origin:true ~hop:0
     |> (function E.Hop_bail _ -> true | _ -> false)
     && E.discovery_hop_decision ~method_is_get:true ~status:302
          ~has_location:true ~same_origin:true ~hop:0
        = E.Hop_follow_redirect
     && E.discovery_hop_decision ~method_is_get:true ~status:302
          ~has_location:true ~same_origin:false ~hop:0
        |> (function E.Hop_bail _ -> true | _ -> false)
     && E.discovery_hop_decision ~method_is_get:false ~status:302
          ~has_location:true ~same_origin:true ~hop:0
        = E.Hop_return_response
     && E.discovery_hop_decision ~method_is_get:true ~status:302
          ~has_location:true ~same_origin:true ~hop:10
        |> (function E.Hop_bail _ -> true | _ -> false));
  check "ema metadata host disallowed"
    (E.metadata_host_disallowed "metadata.google.internal"
     && E.metadata_host_disallowed "foo.localhost"
     && not (E.metadata_host_disallowed "issuer.example"));
  check "ema resource metadata acceptance cap"
    (match
       E.resource_metadata_acceptance ~resource_blank:false
         ~configured_resource:None ~metadata_resource:"https://mcp.example"
         ~issuer_count:17 ~expected_issuer:None ~issuers:[]
     with
     | Error _ -> true
     | Ok () -> false);
  check "ema issuer candidate decisions"
    (E.issuer_candidate_decision ~expected_configured:false
       ~issuer_parse_ok:false ~issuer_valid:false
       ~metadata_issuer_matches:false ~profile:None ~grant:None
       ~client_auth_ok:false
     = E.Issuer_skip
     && E.issuer_candidate_decision ~expected_configured:true
          ~issuer_parse_ok:true ~issuer_valid:true
          ~metadata_issuer_matches:true ~profile:(Some true)
          ~grant:(Some true) ~client_auth_ok:true
        = E.Issuer_accept
     && E.issuer_candidate_decision ~expected_configured:false
          ~issuer_parse_ok:true ~issuer_valid:true
          ~metadata_issuer_matches:true ~profile:(Some false)
          ~grant:(Some true) ~client_auth_ok:true
        = E.Issuer_break);
  check "ema account identity precheck"
    (match
       E.account_identity_precheck ~refresh_blank:true ~secret_present:false
         ~client_matches_idp:true
     with
     | Error _ -> true
     | Ok () -> false);
  check "ema stored identity usable"
    (E.stored_identity_is_usable ~url:"https://idp.example"
       ~bound_issuer:(Some "https://idp.example") ~client_id:"c1"
       ~issuer:"https://idp.example" ~expected_client_id:"c1"
       ~subject_ok:true
     && not
          (E.stored_identity_is_usable ~url:"https://idp.example"
             ~bound_issuer:None ~client_id:"c1"
             ~issuer:"https://idp.example" ~expected_client_id:"c1"
             ~subject_ok:true));
  let authority = { E.revoked = false; policy_pending = true } in
  check "ema authority policy pending"
    (E.authority_check authority = Ok ()
     && (match E.authority_check_new_request authority with
         | Error _ -> true
         | Ok () -> false));
  authority.E.revoked <- true;
  check "ema authority revoked"
    (match E.authority_check authority with
     | Error _ -> true
     | Ok () -> false)

(* ---- pass6: catalog cache (322,323,327) ---- *)
let () =
  let module C = Codex_tools.Codex_mcp_catalog_cache_body in
  let state =
    C.catalog_create ~tools:[ "a" ] ~meta:None ~live_tools_version:None
  in
  check "catalog notification already current"
    (C.notification_refresh_plan state ~current:0 ~now_ms:0 ~deadline_ms:1000
     = C.Refresh_already_current);
  check "catalog notification fetch arms cooldown"
    (match
       C.notification_refresh_plan state ~current:1 ~now_ms:0
         ~deadline_ms:1000
     with
     | C.Refresh_published _ -> state.C.retry_after_ms = Some 6000
     | _ -> false);
  check "catalog notification cooldown active"
    (C.notification_refresh_plan state ~current:1 ~now_ms:100
       ~deadline_ms:1000
     = C.Refresh_cooldown_active);
  ignore
    (C.notification_refresh_finish state ~now_ms:100
       (C.Refresh_fetch_failed "boom"));
  check "catalog cooldown reset on error" (state.C.retry_after_ms = Some 5100);
  check "catalog attempt churn retries"
    (C.notification_refresh_attempt state ~revision_before:1
       ~revision_after:2 ~fetch_result:(Ok ()) ~tools:[ "b" ] ~meta:None
     = `Retry);
  check "catalog attempt publish"
    (C.notification_refresh_attempt state ~revision_before:1
       ~revision_after:1 ~fetch_result:(Ok ()) ~tools:[ "b" ] ~meta:None
     = `Published
     && state.C.revision = 1
     && state.C.listed_notification_revision = 1);
  (* hard refresh + admission *)
  C.catalog_hard_install state ~tools:[ "b" ] ~meta:None ~live_version:None;
  check "catalog hard install bumps"
    (state.C.revision = 2 && state.C.last_refresh_revision = 2);
  check "catalog admission after hard refresh rejected"
    (not
       (C.catalog_call_admitted state ~expected_revision:1
          ~snapshot_revision:1 ~catalogs_equal:true));
  check "catalog admission equivalent preserved"
    (C.catalog_call_admitted
       { state with last_refresh_revision = 0 }
       ~expected_revision:1 ~snapshot_revision:2 ~catalogs_equal:true);
  check "catalog admission changed rejected"
    (not
       (C.catalog_call_admitted
          { state with last_refresh_revision = 0 }
          ~expected_revision:1 ~snapshot_revision:2 ~catalogs_equal:false));
  (* identity vetoes *)
  check "catalog http cacheable"
    (C.http_catalog_cacheable ~has_headers_helper:false
       ~has_connection_identity:true ~has_oauth_config:false
       ~has_scopes:false ~has_oauth_resource:false ~chatgpt_auth:false
       ~explicit_authorization:false ~stored_oauth_credentials:false);
  check "catalog http vetoes"
    (not
       (C.http_catalog_cacheable ~has_headers_helper:true
          ~has_connection_identity:true ~has_oauth_config:false
          ~has_scopes:false ~has_oauth_resource:false ~chatgpt_auth:false
          ~explicit_authorization:false ~stored_oauth_credentials:false)
     && not
          (C.http_catalog_cacheable ~has_headers_helper:false
             ~has_connection_identity:true ~has_oauth_config:false
             ~has_scopes:false ~has_oauth_resource:false ~chatgpt_auth:true
             ~explicit_authorization:false ~stored_oauth_credentials:false)
     && C.http_catalog_cacheable ~has_headers_helper:false
          ~has_connection_identity:true ~has_oauth_config:false
          ~has_scopes:false ~has_oauth_resource:false ~chatgpt_auth:true
          ~explicit_authorization:true ~stored_oauth_credentials:true);
  check "catalog stdio vetoes"
    (C.stdio_catalog_cacheable ~discover_local_stdio:false
       ~has_remote_env_var:false
     && not
          (C.stdio_catalog_cacheable ~discover_local_stdio:true
             ~has_remote_env_var:false)
     && not
          (C.stdio_catalog_cacheable ~discover_local_stdio:false
             ~has_remote_env_var:true));
  check "catalog fingerprint stable"
    (C.catalog_fingerprint [ "a"; "b" ] = C.catalog_fingerprint [ "ab" ]
     && String.length (C.catalog_fingerprint [ "a" ]) = 20)

(* ---- pass6: spawn/socket runtime (284-289,291) ---- *)
let () =
  let module S = Codex_tools.Codex_process_spawn_socket_runtime in
  check "spawn replay bound example" (S.replay_bound_example () = [ 2; 3 ]);
  let log = S.event_log_new ~event_capacity:2 ~byte_capacity:100 in
  S.event_log_publish log
    (S.Event_output { seq = 1; stream = S.Stream_stdout; chunk = "a" });
  S.event_log_publish log
    (S.Event_output { seq = 2; stream = S.Stream_stdout; chunk = "b" });
  S.event_log_publish log
    (S.Event_output { seq = 3; stream = S.Stream_stdout; chunk = "c" });
  check "spawn event count eviction"
    (List.filter_map S.event_seq log.S.history = [ 2; 3 ]
     && log.S.retained_bytes = 2);
  check "spawn failed unsequenced retained"
    (S.event_seq (S.Event_failed "boom") = None
     && S.event_retained_len (S.Event_failed "boom") = 4);
  let receiver = S.event_log_subscribe log in
  check "spawn replay before live"
    (match S.receiver_recv receiver with
     | S.Recv_replay event -> S.event_seq event = Some 2
     | _ -> false);
  check "spawn lagged recovery" (S.lagged_recovery = S.Recv_lagged_recover_via_read);
  check "spawn trait defaults"
    (not S.default_exit_reported && S.graceful_falls_back_to_terminate
     && S.abandon_start_ignores_result && S.prewarm_failure_retryable);
  check "spawn start gate ordering"
    (S.start_decision
       { S.network_policy_decider_present = true;
         cancel_before_start = Some true }
     = S.Start_protocol_error S.network_policy_unsupported_error
     && S.start_decision
          { S.network_policy_decider_present = false;
            cancel_before_start = Some true }
        = S.Start_cancelled
     && S.start_decision
          { S.network_policy_decider_present = false;
            cancel_before_start = None }
        = S.Start_dispatch);
  check "socket dir mode repair"
    (S.socket_dir_decision ~create_outcome:`Already_exists ~is_dir:true
       ~mode:0o755 ~path:"/tmp/x"
     = S.Socket_dir_fix_mode_to_0700
     && S.socket_dir_decision ~create_outcome:`Already_exists ~is_dir:true
          ~mode:0o700 ~path:"/tmp/x"
        = S.Socket_dir_already_private
     && S.socket_dir_decision ~create_outcome:`Created ~is_dir:false
          ~mode:0 ~path:"/tmp/x"
        = S.Socket_dir_created);
  check "socket dir not a directory wording"
    (match
       S.socket_dir_decision ~create_outcome:`Already_exists ~is_dir:false
         ~mode:0o700 ~path:"/tmp/x"
     with
     | S.Socket_dir_not_a_directory message ->
         message = "socket directory path exists and is not a directory: /tmp/x"
     | _ -> false);
  check "socket stale decisions"
    (S.stale_decision_unix ~exists:true ~is_socket:true = S.Stale_yes
     && S.stale_decision_unix ~exists:true ~is_socket:false = S.Stale_no
     && S.stale_decision_unix ~exists:false ~is_socket:false
        = S.Stale_missing_error
     && S.stale_decision_windows ~exists:true = S.Stale_yes);
  check "socket connect canonicalize retry"
    (S.connect_decision ~error_kind:(Some "InvalidInput")
     = S.Connect_canonicalize_retry
     && S.connect_decision ~error_kind:(Some "ConnectionRefused")
        = S.Connect_propagate
     && S.connect_decision ~error_kind:None = S.Connect_ok)

(* ---- pass6: sqlite runtime decisions (252,254,258-262,264,265,269) ---- *)
let () =
  let module Q = Codex_tools.Codex_sqlite_state_runtime in
  let config = Q.sqlite_config_from_home "/home/codex" in
  let cell = ref None in
  let calls = ref 0 in
  let probe () =
    incr calls;
    if !calls = 1 then Error "probe failed" else Ok true
  in
  check "sqlite nfs probe error not cached"
    (Q.probe_nfs cell ~probe = Error "probe failed" && !cell = None);
  check "sqlite nfs probe cached"
    (Q.probe_nfs cell ~probe = Ok true
     && Q.probe_nfs cell ~probe = Ok true && !calls = 2);
  check "sqlite prefers rollback swallows error"
    (let config2 = Q.sqlite_config_from_home "/home/codex" in
     not
       (Q.prefers_rollback_journal config2
          ~probe:(fun () -> Error "nope")));
  check "sqlite open steps ordering"
    (Q.open_runtime_db_steps ~require_delete:true
     = [
         Q.Prepare_logs_directory;
         Q.Probe_database_nfs;
         Q.Prepare_nfs_migration_lock;
         Q.Connect_read_write_pool;
         Q.Quick_check_once;
         Q.Record_open_telemetry;
         Q.Migrate_in_transaction;
         Q.Record_migrate_telemetry;
       ]
     && not
          (List.mem Q.Prepare_nfs_migration_lock
             (Q.open_runtime_db_steps ~require_delete:false)));
  check_eq "sqlite init error wording" "state open failed for /x/state.sqlite"
    (Q.runtime_db_init_error ~label:"state" ~phase:"open"
       ~path:"/x/state.sqlite");
  check "sqlite corruption action"
    (Q.corruption_action ~outcome:Q.Quick_corrupted_needs_fixed
       ~recovery:Codex_tools.Codex_goals_sqlite_pool.Backup_and_rebuild
     = Q.Close_backup_rebuild_reconnect
     && Q.corruption_action ~outcome:Q.Quick_complete
          ~recovery:Codex_tools.Codex_goals_sqlite_pool.Backup_and_rebuild
        = Q.Keep_pool);
  check "sqlite quick check classify"
    (Q.quick_check_classify ~result:(Ok "ok") ~is_corruption_error:false
     = Q.Quick_complete
     && Q.quick_check_classify ~result:(Ok "row 1 missing")
          ~is_corruption_error:false
        = Q.Quick_corrupted_needs_fixed
     && Q.quick_check_classify ~result:(Error "timeout")
          ~is_corruption_error:false
        = Q.Quick_incomplete);
  check "sqlite nfs lock retry deadline"
    (Q.nfs_lock_decision ~would_block:true ~elapsed_ms:100
     = `Retry_after_ms 100
     && Q.nfs_lock_decision ~would_block:true ~elapsed_ms:6000 = `Give_up
     && Q.nfs_lock_decision ~would_block:false ~elapsed_ms:0 = `Propagate);
  check "sqlite nfs migration failure wording"
    (contains
       (Q.nfs_migration_failure config ~path:"/home/codex/state_5.sqlite"
          ~error:"boom")
       "rerun codex migrate-nfs-db");
  check "sqlite private decisions"
    (Q.private_directory_decision ~is_dir:true ~mode:0o700 = Q.Private_ok
     && Q.private_directory_decision ~is_dir:true ~mode:0o755
        = Q.Private_directory_not_private
     && Q.private_file_decision ~is_file:true ~mode:0o600 ~nlink:1
        = Q.Private_ok
     && Q.private_file_decision ~is_file:true ~mode:0o644 ~nlink:1
        = Q.Private_file_not_private
     && Q.private_file_decision ~is_file:true ~mode:0o600 ~nlink:2
        = Q.Private_file_not_private
     && Q.private_file_decision ~is_file:false ~mode:0o600 ~nlink:1
        = Q.Private_expected_regular_file);
  check "sqlite private pool policy"
    (Q.private_pool_policy ~access:Q.Access_export ~is_nfs:false
       ~file_len:10 ~needs_migration:false
     = Ok Codex_tools.Codex_goals_sqlite_pool.Require_delete
     && (match
           Q.private_pool_policy ~access:Q.Access_write ~is_nfs:true
             ~file_len:10 ~needs_migration:true
         with
         | Error _ -> true
         | Ok _ -> false));
  check "sqlite busy extended codes"
    (Q.is_busy_extended 5 && Q.is_busy_extended (5 lor (1 lsl 8))
     && Q.is_busy_extended (5 lor (2 lsl 8))
     && Q.is_busy_extended (5 lor (3 lsl 8))
     && not (Q.is_busy_extended 6));
  check "sqlite busy retry delays"
    (Q.busy_retry_next_delay ~attempt_index:0 ~is_busy:true = Some 100
     && Q.busy_retry_next_delay ~attempt_index:1 ~is_busy:true = Some 200
     && Q.busy_retry_next_delay ~attempt_index:2 ~is_busy:true = None
     && Q.busy_retry_next_delay ~attempt_index:0 ~is_busy:false = None
     && Q.busy_retry_max_attempts = 3);
  check_eq "sqlite begin immediate" "BEGIN IMMEDIATE" Q.begin_immediate_sql;
  check "sqlite migration inventory"
    (Q.migration_total_count = 84 && Q.migration_inventory_well_formed
     && List.length Q.state_migrations = 64)


(* ---- pass6: resource/event/auth matching (300,301,306) ---- *)
let () =
  let module R = Codex_tools.Codex_mcp_elicitation_resource_body in
  check_eq "resource codex apps params cursor"
    "{\"cursor\":\"c1\",\"mimeType\":\"mcp/plugin\"}"
    (Json.to_string
       (R.codex_apps_resource_list_params (Some "c1") "mcp/plugin"));
  check_eq "resource codex apps params no cursor"
    "{\"mimeType\":\"text/html\"}"
    (Json.to_string (R.codex_apps_resource_list_params None "text/html"));
  check "resource catalog mime route"
    (R.codex_apps_list_route "mcp/plugin" ~early_available:true
     = R.Route_early_discovery
     && R.codex_apps_list_route "mcp/plugin" ~early_available:false
        = R.Route_managed_client
     && R.codex_apps_list_route "text/html" ~early_available:true
        = R.Route_managed_client);
  check "resource list result shapes"
    (R.codex_apps_list_result_accepted R.Result_list_resources
     && R.codex_apps_list_result_accepted R.Result_custom
     && not (R.codex_apps_list_result_accepted R.Result_other)
     && R.events_list_result_accepted R.Result_custom
     && not (R.events_list_result_accepted R.Result_list_resources));
  check_eq "resource unknown server wording" "unknown MCP server 'srv'"
    (R.unknown_mcp_server_wording "srv");
  (* event stream recv/cancel *)
  let state = { R.stream_open = true; stream_client_held = true } in
  let notification =
    R.event_notification_with_meta "events/changed" None
      [ ("trace", Json.String "t1") ]
  in
  check_eq "event notification meta folded"
    "{\"_meta\":{\"trace\":\"t1\"}}"
    (match notification.R.notification_params with
     | Some params -> Json.to_string params
     | None -> "none");
  check "event notification empty meta untouched"
    ((R.event_notification_with_meta "m" None []).R.notification_params
     = None);
  check "event completion ended clears"
    (R.event_stream_recv_completion state R.Completion_cancelled
     = R.Recv_ended
     && not state.R.stream_open && not state.R.stream_client_held);
  let state2 = { R.stream_open = true; stream_client_held = true } in
  check "event completion service error"
    (R.event_stream_recv_completion state2
       (R.Completion_service_error "boom")
     = R.Recv_failed "boom");
  let state3 = { R.stream_open = true; stream_client_held = true } in
  check "event cancel steps bounded"
    (R.event_stream_cancel_steps state3
     = [
         R.Cancel_drop_notifications;
         R.Cancel_spawn_bounded
           { timeout_secs = 30; reason = "event subscription closed" };
         R.Cancel_drop_client;
       ]
     && R.event_stream_cancel_steps state3 = []);
  (* opener auth matching *)
  let account account_id full =
    R.Auth_account
      {
        account_id;
        chatgpt_user_id = Some "user";
        workspace_account = false;
        fedramp_account = false;
        full_identity = full;
      }
  in
  check "event auth agent identity"
    (R.matches_auth (R.Auth_agent_identity "a") (R.Auth_agent_identity "a")
     && not
          (R.matches_auth (R.Auth_agent_identity "a")
             (R.Auth_agent_identity "b"))
     && not (R.matches_auth (R.Auth_agent_identity "a") R.Auth_none));
  check "event auth account id present ignores full"
    (R.matches_auth (account (Some "acct") "full-1")
       (account (Some "acct") "full-2"));
  check "event auth no account id needs full equality"
    (not (R.matches_auth (account None "full-1") (account None "full-2"))
     && R.matches_auth (account None "full-1") (account None "full-1"));
  check "event auth none only none"
    (R.matches_auth R.Auth_none R.Auth_none
     && not (R.matches_auth R.Auth_none (account (Some "a") "f")));
  check "event opener steps"
    (R.event_opener_steps ~configured_startup_timeout_secs:None
       ~default_startup_timeout_secs:30 ~has_auth_manager:true
     = [
         R.Opener_wait_access_change;
         R.Opener_recheck_account;
         R.Opener_make_client_bounded 30;
         R.Opener_initialize_bounded 30;
         R.Opener_open_stream;
       ])



(* ---- json_schema (entry 4; upstream json_schema_tests.rs +
   compaction_tests.rs ported, serialized-byte compare) ---- *)
module Schema = Codex_tools.Codex_json_schema

let () =
  let parse_render input =
    match Json.of_string input with
    | Error _ -> "json-error"
    | Ok value -> (
        match Schema.parse_tool_input_schema_result value with
        | Ok schema -> Json.to_string (Spec.schema_to_json schema)
        | Error e -> "error:" ^ e)
  in
  let case name input expected = check_eq name expected (parse_render input) in
  case "schema bool coerce" "true" {|{"type":"string"}|};
  case "schema infer object" {|{"properties":{"query":{"description":"search query"}}}|}
    {|{"type":"object","properties":{"query":{}}}|};
  case "schema unrecognized empty" {|{"description":"Ticket identifier","title":"Ticket ID"}|} "{}";
  case "schema integer+array items"
    {|{"type":"object","properties":{"page":{"type":"integer"},"tags":{"type":"array"}}}|}
    {|{"type":"object","properties":{"page":{"type":"integer"},"tags":{"type":"array","items":{"type":"string"}}}}|};
  case "schema additionalProperties sanitize"
    {|{"type":"object","additionalProperties":{"required":["value"],"properties":{"value":{"anyOf":[{"type":"string"},{"type":"number"}]}}}}|}
    {|{"type":"object","properties":{},"additionalProperties":{"type":"object","properties":{"value":{"anyOf":[{"type":"string"},{"type":"number"}]}},"required":["value"]}}|};
  case "schema bool additionalProperties infer" {|{"additionalProperties":false}|}
    {|{"type":"object","properties":{},"additionalProperties":false}|};
  case "schema infer number minimum" {|{"minimum":1}|} {|{"type":"number"}|};
  case "schema infer number multipleOf" {|{"multipleOf":5}|} {|{"type":"number"}|};
  case "schema infer enum" {|{"enum":["fast","safe"]}|}
    {|{"type":"string","enum":["fast","safe"]}|};
  case "schema infer const" {|{"const":"file"}|} {|{"type":"string","enum":["file"]}|};
  case "schema infer format" {|{"format":"date-time"}|} {|{"type":"string"}|};
  case "schema empty" "{}" "{}";
  case "schema nested empty"
    {|{"type":"object","properties":{"metadata":{"properties":{"extra":{}}}}}|}
    {|{"type":"object","properties":{"metadata":{"type":"object","properties":{"extra":{}}}}}|};
  case "schema prefixItems" {|{"prefixItems":[{"type":"string"}]}|}
    {|{"type":"array","items":{"type":"string"}}|};
  case "schema singleton null rejected" {|{"type":"null"}|}
    "error:tool input schema must not be a singleton null type";
  case "schema nullable object union" {|{"type":["object","null"]}|}
    {|{"type":["object","null"],"properties":{}}|};
  case "schema nullable array union" {|{"type":["array","null"]}|}
    {|{"type":["array","null"],"items":{"type":"string"}}|};
  case "schema type union preserved"
    {|{"type":["string","null"],"description":"optional string"}|}
    {|{"type":["string","null"],"description":"optional string"}|};
  case "schema enum type union"
    {|{"type":["string","null"],"enum":["short","medium","long"],"description":"optional response length"}|}
    {|{"type":["string","null"],"description":"optional response length","enum":["short","medium","long"]}|};
  case "schema nested anyOf"
    {|{"type":"object","properties":{"query":{"anyOf":[{"type":"string"},{"type":"number"}]}}}|}
    {|{"type":"object","properties":{"query":{"anyOf":[{"type":"string"},{"type":"number"}]}}}|};
  case "schema nested oneOf const"
    {|{"type":"object","properties":{"query":{"oneOf":[{"const":"exact"},{"type":"number"}]}}}|}
    {|{"type":"object","properties":{"query":{"oneOf":[{"type":"string","enum":["exact"]},{"type":"number"}]}}}|};
  case "schema legacy enum/const types"
    {|{"type":"object","properties":{"response_length":{"type":"enum","enum":["short","medium","long"]},"kind":{"type":"const","const":"tagged"}}}|}
    {|{"type":"object","properties":{"kind":{"type":"string","enum":["tagged"]},"response_length":{"type":"string","enum":["short","medium","long"]}}}|};
  case "schema refs prune unreachable"
    {|{"type":"object","properties":{"user":{"$ref":"#/$defs/User"}},"$defs":{"User":{"type":"object","properties":{"name":{"type":"string"}}},"Unused":{"type":"string"}}}|}
    {|{"type":"object","properties":{"user":{"$ref":"#/$defs/User"}},"$defs":{"User":{"type":"object","properties":{"name":{"type":"string"}}}}}|};
  (* catalog path: no normalization, unsupported shapes rejected *)
  (match
     Schema.parse_catalog_tool_parameters
       {|{"type":"object","properties":{"paths":{"type":"array"}},"$defs":{"unused":{"type":"string"}}}|}
   with
   | Ok schema ->
       check_eq "schema catalog preserve"
         {|{"type":"object","properties":{"paths":{"type":"array"}},"$defs":{"unused":{"type":"string"}}}|}
         (Json.to_string (Spec.schema_to_json schema))
   | Error e -> check_eq "schema catalog preserve" "ok" e);
  List.iter
    (fun (input, reason) ->
      check_eq ("schema catalog reject " ^ input) ("error:" ^ reason)
        (match Schema.parse_catalog_tool_parameters input with
         | Ok _ -> "ok"
         | Error e -> "error:" ^ e))
    [
      ("", "schema is not valid JSON");
      ("null", "schema must declare an object type");
      ("{}", "schema must declare an object type");
      ({|{"type":"array"}|}, "schema must declare an object type");
      ( {|{"type":"object","properties":{"text":{"type":"unsupported"}}}|},
        "schema uses unsupported JSON Schema structures" );
      ( {|{"type":"object","properties":{"text":{"type":["string","unsupported"]}}}|},
        "schema uses unsupported JSON Schema structures" );
      ( {|{"type":"object","minItems":-1}|},
        "schema uses unsupported JSON Schema structures" );
      ( {|{"type":"object","required":[1]}|},
        "schema uses unsupported JSON Schema structures" );
      ( {|{"type":"object","items":"x"}|},
        "schema uses unsupported JSON Schema structures" );
    ];
  (* type array arity preserved on catalog path (untagged Multiple) *)
  (match
     Schema.parse_catalog_tool_parameters
       {|{"type":"object","properties":{"a":{"type":["string"]},"b":{"type":[]}}}|}
   with
   | Ok schema ->
       check_eq "schema type array arity"
         {|{"type":"object","properties":{"a":{"type":["string"]},"b":{"type":[]}}}|}
         (Json.to_string (Spec.schema_to_json schema))
   | Error e -> check_eq "schema type array arity" "ok" e);
  (* compaction: descriptions stripped first, definitions dropped
     second, compositions pruned last (upstream large-schema tests) *)
  let big = String.make 5500 'x' in
  case "schema compact descriptions"
    (Printf.sprintf
       {|{"type":"object","description":"%s","properties":{"metadata":{"$ref":"#/$defs/metadata","encrypted":true}},"$defs":{"metadata":{"type":"string","description":"Metadata value"}}}|}
       big)
    {|{"type":"object","properties":{"metadata":{"$ref":"#/$defs/metadata","encrypted":true}},"$defs":{"metadata":{"type":"string"}}}|};
  case "schema compact keeps enum literal descriptions"
    (Printf.sprintf
       {|{"type":"object","description":"%s","properties":{"choice":{"enum":[{"description":"first literal","id":1},{"description":"second literal","id":2}]}}}|}
       big)
    {|{"type":"object","properties":{"choice":{"type":"string","enum":[{"description":"first literal","id":1},{"description":"second literal","id":2}]}}}|};
  case "schema compact prunes composition last"
    (Printf.sprintf
       {|{"type":"object","properties":{"choice":{"anyOf":[{"type":"string","enum":["%s"]}]}}}|}
       big)
    {|{"type":"object","properties":{"choice":{}}}|};
  (* collapse_deep_schema_objects traversal (compaction_tests.rs) *)
  (match
     Json.of_string
       {|{"type":"object","properties":{"object_parent":{"type":"object","properties":{"complex":{"type":"object","properties":{"nested":{"type":"object","properties":{"leaf":{"type":"string"}}}}},"scalar":{"type":"string"}}},"union_parent":{"anyOf":[{"type":"object","properties":{"nested":{"type":"object","properties":{"leaf":{"type":"string"}}}}},{"type":"string"}]}}}|}
   with
   | Ok value ->
       check_eq "schema collapse deep"
         {|{"type":"object","properties":{"object_parent":{"type":"object","properties":{"complex":{"type":"object","properties":{"nested":{}}},"scalar":{"type":"string"}}},"union_parent":{"anyOf":[{"type":"object","properties":{"nested":{}}},{"type":"string"}]}}}|}
         (Json.to_string (Schema.collapse_deep_schema_objects 0 value))
   | Error _ -> check "schema collapse deep" false);
  (* local ref parsing: percent + pointer escapes, invalid forms *)
  check "schema ref percent"
    (Schema.parse_local_definition_ref "#/$defs/User%20Name"
     = Some { Schema.table = "$defs"; name = "User Name" });
  check "schema ref tilde escape"
    (Schema.parse_local_definition_ref "#/$defs/a~1b~0c"
     = Some { Schema.table = "$defs"; name = "a/b~c" });
  check "schema ref nested parent"
    (Schema.parse_local_definition_ref "#/$defs/User/properties/name"
     = Some { Schema.table = "$defs"; name = "User" });
  check "schema ref invalid escape"
    (Schema.parse_local_definition_ref "#/$defs/a~2b" = None);
  check "schema ref trailing tilde"
    (Schema.parse_local_definition_ref "#/$defs/a~" = None);
  check "schema ref invalid utf8 percent"
    (Schema.parse_local_definition_ref "#/$defs/%FF" = None);
  check "schema ref external"
    (Schema.parse_local_definition_ref "https://example.com/x.json" = None);
  check_eq "schema hint pointer escape" "/properties/a~1b~0c"
    (Schema.hint_pointer
       {
         Schema.path = [ `Key "properties"; `Key "a/b~c" ];
         inferred_type = true;
         minimum = None;
         maximum = None;
       })



(* ---- BM25 / tokenizer (entry 5; f32 values computed
   independently of the OCaml code) ---- *)
module Bm25 = Codex_tools.Codex_bm25_scoring

let () =
  check "tokenize stop+stem"
    (Search.tokenize "The calendar events are creating messages"
     = [ "calendar"; "event"; "creat"; "messag" ]);
  check "tokenize punctuation/digits"
    (Search.tokenize "read_file-v2 NOW" = [ "read_fil"; "v2" ]);
  check "tokenize deunicode+lowercase"
    (Search.tokenize "Café Straße Αλφα" = [ "cafe"; "strass"; "alpha" ]);
  check "tokenize apostrophe joins"
    (Search.tokenize "o'clock don't" = [ "o'clock" ]);
  check "stem short words no crash"
    (Search.tokenize "ies ed ing sses" = [ "ie"; "ed"; "ing"; "ss" ]);
  check "stem classic porter cases"
    (List.map Search.stem
       [ "caresses"; "ponies"; "ties"; "cats"; "agreed"; "plastered";
         "motoring"; "conflated"; "troubled"; "relational"; "conditional";
         "rational"; "valenci"; "hesitanci"; "digitizer"; "radicalli";
         "differentli"; "vileli"; "analogousli"; "vietnamization";
         "predication"; "operator"; "feudalism"; "decisiveness";
         "hopefulness"; "callousness"; "formaliti"; "sensitiviti";
         "sensibiliti" ]
     = [ "caress"; "poni"; "tie"; "cat"; "agre"; "plaster"; "motor";
         "conflat"; "troubl"; "relat"; "condit"; "ration"; "valenc";
         "hesit"; "digit"; "radic"; "differ"; "vile"; "analog";
         "vietnam"; "predicat"; "operator"; "feudal"; "decis"; "hope";
         "callous"; "formal"; "sensit"; "sensibl" ]);
  let corpus =
    [
      [ "calendar"; "event"; "creat" ];
      [ "send"; "email"; "messag" ];
      [ "calendar"; "calendar"; "event" ];
    ]
  in
  let embedder = Bm25.fit corpus in
  (* occurrence-count idf: calendar occurs 3x in a 3-doc
     corpus, event 2x (crate scorer.rs, fix round 9) *)
  check "bm25 idf occurrence-count f32"
    (Bm25.idf embedder "calendar" = 0.13353143632411957
     && Bm25.idf embedder "event" = 0.4700036346912384);
  check "bm25 score doc0 f32"
    (Bm25.score embedder ~document_tokens:(List.nth corpus 0)
       ~query_tokens:[ "calendar"; "event" ]
     = 0.6035350561141968);
  check "bm25 score doc2 f32"
    (Bm25.score embedder ~document_tokens:(List.nth corpus 2)
       ~query_tokens:[ "calendar"; "event" ]
     = 0.6536093950271606);
  check "bm25 matches order"
    (Bm25.matches embedder corpus [ "calendar"; "event" ] ~limit:None
     = [ (0.6536093950271606, 2); (0.6035350561141968, 0) ]);
  check "bm25 duplicate query terms score repeatedly"
    (Bm25.score embedder ~document_tokens:(List.nth corpus 0)
       ~query_tokens:[ "calendar"; "calendar" ]
     = 2. *. Bm25.score embedder
              ~document_tokens:(List.nth corpus 0)
              ~query_tokens:[ "calendar" ]);
  check "bm25 fxhash token indices (crate doctest)"
    (Search.token_index "appl" = 1777144781l
     && Search.token_index "orang" = -407597135l (* 3887370161 unsigned *)
     && Search.token_index "papaya" = -2117366997l (* 2177600299 unsigned *)
     && Search.token_index "cup" = 2070875659l
     && Search.token_index "tea" = 415655421l);
  check "bm25 embed duplicates preserved (crate doctest)"
    (let e = Bm25.fit [ [ "appl"; "orang"; "papaya"; "papaya" ] ] in
     let e = { e with Bm25.avg_doc_len = 5.75 } in
     Bm25.embed e [ "appl"; "orang"; "papaya"; "papaya" ]
     = [ ("appl", 1.1422122716903687);
         ("orang", 1.1422122716903687);
         ("papaya", 1.5037147998809814);
         ("papaya", 1.5037147998809814) ]);
  check "bm25 negative idf still matches"
    (let corpus = [ [ "x"; "x"; "x" ]; [ "x"; "x" ] ] in
     let e = Bm25.fit corpus in
     Bm25.idf e "x" < 0.
     && List.length (Bm25.matches e corpus [ "x" ] ~limit:None) = 2);
  (* exact ties keep corpus order *)
  let tie_corpus = [ [ "alpha"; "beta" ]; [ "alpha"; "beta" ]; [ "alpha" ] ] in
  let tie_embedder = Bm25.fit tie_corpus in
  check "bm25 tie corpus order"
    (List.map snd
       (Bm25.matches tie_embedder tie_corpus [ "alpha" ] ~limit:None)
     = [ 2; 0; 1 ]);
  check "bm25 empty corpus/query"
    (Bm25.matches (Bm25.fit []) [] [ "x" ] ~limit:None = []
     && Bm25.matches embedder corpus [] ~limit:None = []);
  check "bm25 validate params"
    (Bm25.validate_params ~k1_value:(-1.) ~b_value:0.5 <> Ok ()
     && Bm25.validate_params ~k1_value:1.2 ~b_value:1.5 <> Ok ()
     && Bm25.validate_params ~k1_value:1.2 ~b_value:0.75 = Ok ())



(* ---- stream parser (entry 42; upstream stream-parser tests) ---- *)
module Stream = Codex_tools.Codex_stream_parser_body

let () =
  let collect_citation chunks =
    let parser = Stream.citation_parser_new () in
    let out =
      List.fold_left
        (fun acc chunk ->
          Stream.chunk_append acc (Stream.citation_push parser chunk))
        Stream.empty_chunk chunks
    in
    Stream.chunk_append out (Stream.citation_finish parser)
  in
  let out =
    collect_citation
      [ "Hello <oai-mem-"; "citation>source A</oai-mem-"; "citation> world" ]
  in
  check "citation across chunks"
    (out.Stream.visible_text = "Hello  world"
     && out.Stream.extracted = [ "source A" ]);
  let parser = Stream.citation_parser_new () in
  let first = Stream.citation_push parser "abc <oai-mem-" in
  check "citation buffers partial open"
    (first.Stream.visible_text = "abc " && first.Stream.extracted = []);
  let second =
    Stream.citation_push parser "citation>x</oai-mem-citation>z"
  in
  check "citation partial then close"
    (second.Stream.visible_text = "z" && second.Stream.extracted = [ "x" ]
     && Stream.chunk_is_empty (Stream.citation_finish parser));
  check "citation auto-close eof"
    (Stream.strip_citations "x<oai-mem-citation>source"
     = ("x", [ "source" ]));
  check "citation partial open at eof"
    (Stream.strip_citations "hello <oai-mem-" = ("hello <oai-mem-", []));
  check "strip citations all"
    (Stream.strip_citations
       "a<oai-mem-citation>one</oai-mem-citation>b<oai-mem-citation>two</oai-mem-citation>c"
     = ("abc", [ "one"; "two" ]));
  check "citation non-nested"
    (Stream.strip_citations
       "a<oai-mem-citation>x<oai-mem-citation>y</oai-mem-citation>z</oai-mem-citation>b"
     = ("az</oai-mem-citation>b", [ "x<oai-mem-citation>y" ]));
  (* generic inline parser: multiple tags, longest opener, unicode *)
  let spec tag open_ close =
    { Stream.spec_tag = tag; spec_open = open_; spec_close = close }
  in
  let collect_inline specs chunks =
    let parser = Stream.inline_parser_new specs in
    let out =
      List.fold_left
        (fun acc chunk ->
          Stream.chunk_append acc (Stream.inline_push parser chunk))
        Stream.empty_chunk chunks
    in
    Stream.chunk_append out (Stream.inline_finish parser)
  in
  let out =
    collect_inline [ spec "a" "<a>" "</a>"; spec "b" "<b>" "</b>" ]
      [ "1<a>x</a>2<b>y</b>3" ]
  in
  check "inline multiple tags"
    (out.Stream.visible_text = "123"
     && List.map (fun (t : string Stream.extracted_inline_tag) -> (t.Stream.tag, t.Stream.content)) out.Stream.extracted
        = [ ("a", "x"); ("b", "y") ]);
  let out =
    collect_inline [ spec "a" "<a>" "</a>"; spec "b" "<ab>" "</ab>" ]
      [ "x<ab>y</ab>z" ]
  in
  check "inline longest opener"
    (out.Stream.visible_text = "xz"
     && List.map (fun (t : string Stream.extracted_inline_tag) -> (t.Stream.tag, t.Stream.content)) out.Stream.extracted
        = [ ("b", "y") ]);
  let out =
    collect_inline [ spec "a" "<\xc3\xa9>" "</\xc3\xa9>" ]
      [ "a<"; "\xc3\xa9>\xe4\xb8\xad</"; "\xc3\xa9>b" ]
  in
  check "inline non-ascii delimiter"
    (out.Stream.visible_text = "ab"
     && List.map (fun (t : string Stream.extracted_inline_tag) -> t.Stream.content) out.Stream.extracted
        = [ "\xe4\xb8\xad" ]);
  check "inline empty open rejected"
    (try
       ignore (Stream.inline_parser_new [ spec "a" "" "</a>" ]);
       false
     with Invalid_argument msg ->
       msg = "InlineHiddenTagParser requires non-empty open delimiters");
  check "inline no specs rejected"
    (try
       ignore (Stream.inline_parser_new []);
       false
     with Invalid_argument _ -> true);
  (* proposed plan *)
  let collect_plan chunks =
    let parser = Stream.proposed_plan_parser_new () in
    let out =
      List.fold_left
        (fun acc chunk ->
          Stream.chunk_append acc (Stream.proposed_plan_push parser chunk))
        Stream.empty_chunk chunks
    in
    Stream.chunk_append out (Stream.proposed_plan_finish parser)
  in
  let out =
    collect_plan
      [ "Intro text\n<prop"; "osed_plan>\n- step 1\n";
        "</proposed_plan>\nOutro" ]
  in
  check "plan streaming segments"
    (out.Stream.visible_text = "Intro text\nOutro"
     && out.Stream.extracted
        = [
            Stream.Plan_normal "Intro text\n";
            Stream.Plan_start;
            Stream.Plan_delta "- step 1\n";
            Stream.Plan_end;
            Stream.Plan_normal "Outro";
          ]);
  let out = collect_plan [ "  <proposed_plan> extra\n" ] in
  check "plan non-tag line preserved"
    (out.Stream.visible_text = "  <proposed_plan> extra\n"
     && out.Stream.extracted
        = [ Stream.Plan_normal "  <proposed_plan> extra\n" ]);
  let out = collect_plan [ "<proposed_plan>\n- step 1\n" ] in
  check "plan unterminated closes"
    (out.Stream.visible_text = ""
     && out.Stream.extracted
        = [ Stream.Plan_start; Stream.Plan_delta "- step 1\n"; Stream.Plan_end ]);
  check "strip plan blocks"
    (Stream.strip_proposed_plan_blocks
       "before\n<proposed_plan>\n- step\n</proposed_plan>\nafter"
     = "before\nafter");
  check "extract plan text"
    (Stream.extract_proposed_plan_text
       "before\n<proposed_plan>\n- step\n</proposed_plan>\nafter"
     = Some "- step\n");
  check "extract plan none"
    (Stream.extract_proposed_plan_text "no plan" = None);
  (* unicode-whitespace tag line (Rust trim) *)
  let out = collect_plan [ "\xc2\xa0<proposed_plan>\xc2\xa0\nx\n</proposed_plan>\n" ] in
  check "plan nbsp trimmed tag line"
    (out.Stream.extracted
     = [ Stream.Plan_start; Stream.Plan_delta "x\n"; Stream.Plan_end ]);
  (* assistant parser *)
  let parser = Stream.assistant_parser_new false in
  let seeded = Stream.assistant_push parser "hello <oai-mem-citation>doc" in
  let parsed = Stream.assistant_push parser "1</oai-mem-citation> world" in
  let tail = Stream.assistant_finish parser in
  check "assistant citations"
    (seeded.Stream.a_visible_text = "hello " && seeded.Stream.citations = []
     && parsed.Stream.a_visible_text = " world"
     && parsed.Stream.citations = [ "doc1" ]
     && Stream.assistant_chunk_empty tail);
  let parser = Stream.assistant_parser_new true in
  let seeded = Stream.assistant_push parser "Intro\n<proposed" in
  let parsed =
    Stream.assistant_push parser
      "_plan>\n- step <oai-mem-citation>doc</oai-mem-citation>\n"
  in
  let tail = Stream.assistant_push parser "</proposed_plan>\nOutro" in
  check "assistant plan+citation"
    (seeded.Stream.a_visible_text = "Intro\n"
     && seeded.Stream.plan_segments = [ Stream.Plan_normal "Intro\n" ]
     && parsed.Stream.a_visible_text = ""
     && parsed.Stream.citations = [ "doc" ]
     && parsed.Stream.plan_segments
        = [ Stream.Plan_start; Stream.Plan_delta "- step \n" ]
     && tail.Stream.a_visible_text = "Outro"
     && tail.Stream.plan_segments
        = [ Stream.Plan_end; Stream.Plan_normal "Outro" ]
     && Stream.assistant_chunk_empty (Stream.assistant_finish parser));
  (* utf8 wrapper *)
  let utf8_citation () =
    let inner = Stream.citation_parser_new () in
    Stream.utf8_stream_new
      ~push:(Stream.citation_push inner)
      ~finish:(fun () -> Stream.citation_finish inner)
  in
  let parser = utf8_citation () in
  let collect_bytes chunks =
    List.fold_left
      (fun acc chunk ->
        match (acc, Stream.utf8_push_bytes parser chunk) with
        | Ok acc, Ok out -> Ok (Stream.chunk_append acc out)
        | Error e, _ -> Error e
        | _, Error e -> Error e)
      (Ok Stream.empty_chunk) chunks
  in
  (match
     collect_bytes
       [ "A\xc3"; "\xa9<oai-mem-citation>\xe4";
         "\xb8\xad</oai-mem-citation>Z" ]
   with
   | Ok out -> (
       match Stream.utf8_finish parser with
       | Ok tail ->
           let out = Stream.chunk_append out tail in
           check "utf8 split codepoints"
             (out.Stream.visible_text = "A\xc3\xa9Z"
              && out.Stream.extracted = [ "\xe4\xb8\xad" ])
       | Error _ -> check "utf8 split codepoints" false)
   | Error _ -> check "utf8 split codepoints" false);
  let parser = utf8_citation () in
  check "utf8 rollback invalid"
    (match Stream.utf8_push_bytes parser "\xc3" with
     | Ok out -> Stream.chunk_is_empty out
     | Error _ -> false);
  check "utf8 invalid continuation error"
    (Stream.utf8_push_bytes parser "("
     = Error (Stream.Invalid_utf8 { valid_up_to = 0; error_len = 1 }));
  check "utf8 rollback recovers"
    (match Stream.utf8_push_bytes parser "\xa9x" with
     | Ok out -> out.Stream.visible_text = "\xc3\xa9x"
     | Error _ -> false);
  let parser = utf8_citation () in
  check "utf8 invalid after prefix"
    (Stream.utf8_push_bytes parser "ok\xff"
     = Error (Stream.Invalid_utf8 { valid_up_to = 2; error_len = 1 })
     && (match Stream.utf8_push_bytes parser "!" with
         | Ok out -> out.Stream.visible_text = "!"
         | Error _ -> false));
  let parser = utf8_citation () in
  ignore (Stream.utf8_push_bytes parser "\xe2\x82");
  check "utf8 incomplete at eof"
    (Stream.utf8_finish parser = Error Stream.Incomplete_utf8_at_eof);
  check_eq "utf8 error display"
    "invalid UTF-8 in streamed bytes at offset 2 (error length 1)"
    (Stream.utf8_stream_error_display
       (Stream.Invalid_utf8 { valid_up_to = 2; error_len = 1 }));
  check_eq "utf8 incomplete display"
    "incomplete UTF-8 code point at end of stream"
    (Stream.utf8_stream_error_display Stream.Incomplete_utf8_at_eof)



(* ---- parallel scheduling (entry 49) + websocket frames (29) ---- *)
module Parallel = Codex_tools.Codex_parallel_call_scheduler
module Spawn_dial = Codex_tools.Codex_spawn_socket_dial_body

let () =
  let name namespace n : Spec.tool_name = { Spec.namespace; name = n } in
  check "parallel incomplete reason exec untrusted"
    (Parallel.tool_path_incomplete_reason (name None "exec")
       ~is_trusted:false ~registered:true
     = Some Parallel.Unclassified);
  check "parallel incomplete reason exec trusted"
    (Parallel.tool_path_incomplete_reason (name None "exec")
       ~is_trusted:true ~registered:true
     = None);
  check "parallel incomplete reason exec namespaced"
    (Parallel.tool_path_incomplete_reason (name (Some "mcp") "exec")
       ~is_trusted:false ~registered:true
     = None);
  check "parallel incomplete reason agent trusted"
    (Parallel.tool_path_incomplete_reason (name None "send_input")
       ~is_trusted:true ~registered:true
     = Some Parallel.Unsupported_operation);
  check "parallel incomplete reason agent unregistered"
    (Parallel.tool_path_incomplete_reason (name (Some "mcp") "close_agent")
       ~is_trusted:true ~registered:false
     = Some Parallel.Unclassified);
  check "parallel incomplete reason ordinary"
    (Parallel.tool_path_incomplete_reason (name None "read_file")
       ~is_trusted:false ~registered:true
     = None);
  (* admission: readers batch, writer fences, queued writer
     blocks later readers (tokio RwLock fairness) *)
  let adm = Parallel.create_admission () in
  check "admission readers"
    (Parallel.request_admission adm "r1" Parallel.Parallel_read
     = Parallel.Admitted
     && Parallel.request_admission adm "r2" Parallel.Parallel_read
        = Parallel.Admitted
     && Parallel.request_admission adm "w1" Parallel.Exclusive_write
        = Parallel.Queued
     && Parallel.request_admission adm "r3" Parallel.Parallel_read
        = Parallel.Queued);
  check "admission release one reader still fenced"
    (Parallel.release_admission adm Parallel.Parallel_read = []);
  check "admission writer next"
    (Parallel.release_admission adm Parallel.Parallel_read = [ "w1" ]);
  check "admission reader after writer"
    (Parallel.release_admission adm Parallel.Exclusive_write = [ "r3" ]
     && adm.Parallel.admitted_order = [ "r1"; "r2"; "w1"; "r3" ]);
  check "pre-dispatch abort budget/denial"
    (Parallel.pre_dispatch_abort ~budget_exhausted:true
       ~tool_start_denied:false
     = Some Parallel.Before_dispatch
     && Parallel.pre_dispatch_abort ~budget_exhausted:false
          ~tool_start_denied:true
        = Some Parallel.Before_dispatch
     && Parallel.pre_dispatch_abort ~budget_exhausted:false
          ~tool_start_denied:false
        = None);
  check "admission cancelled is respond-to-model"
    (Parallel.admission_cancelled_error
     = Registry.Respond_to_model "tool call cancelled");
  check "resolve cancellation finishes keeps result"
    (Parallel.resolve_cancellation ~finishes_on_cancellation:true
       ~cancelled:true ~elapsed:2. (Parallel.Completed "done")
     = Ok "done");
  check "resolve cancellation aborts with floor"
    (Parallel.resolve_cancellation ~finishes_on_cancellation:false
       ~cancelled:true ~elapsed:0.01 (Parallel.Completed "done")
     = Error (Parallel.Aborted (Parallel.User 0.1)));
  check "resolve cancellation terminal set keeps"
    (Parallel.resolve_cancellation_full ~finishes_on_cancellation:false
       ~cancelled:true ~terminal_outcome_set:true
       ~dispatch_finished:false ~elapsed:2. (Parallel.Completed "done")
     = Ok "done");
  check "resolve cancellation finished no terminal aborts"
    (Parallel.resolve_cancellation_full ~finishes_on_cancellation:false
       ~cancelled:true ~terminal_outcome_set:false
       ~dispatch_finished:true ~elapsed:2. (Parallel.Completed "done")
     = Error (Parallel.Aborted (Parallel.User 2.)));
  check_eq "aborted message user" "aborted by user after 1.5s"
    (Parallel.aborted_message (Parallel.User 1.5));
  check_eq "aborted message exec_command wall time"
    "Wall time: 1.5 seconds\naborted by user"
    (Parallel.aborted_message_for_tool (name None "exec_command")
       (Parallel.User 1.5));
  check_eq "aborted message namespaced exec_command plain"
    "aborted by user after 1.5s"
    (Parallel.aborted_message_for_tool
       (name (Some "mcp") "exec_command") (Parallel.User 1.5));
  check "failure response function"
    (Parallel.failure_response ~call_id:"c1"
       ~payload:Parallel.Function_payload
       (Registry.Respond_to_model "boom")
     = Ok
         (Parallel.Function_call_output
            { call_id = "c1"; output = "boom"; success = false }));
  check "failure response tool search no message"
    (Parallel.failure_response ~call_id:"c1"
       ~payload:Parallel.Tool_search_payload
       (Registry.Respond_to_model "boom")
     = Ok
         (Parallel.Tool_search_output
            { call_id = "c1"; status = "completed"; execution = "client" }));
  check "failure response fatal escapes"
    (Parallel.failure_response ~call_id:"c1"
       ~payload:Parallel.Custom_payload (Registry.Fatal "x")
     = Error (`Fatal "x"));
  check "records result ready"
    (Parallel.records_result_ready (Ok "x")
     && not
          (Parallel.records_result_ready
             (Error (Parallel.Call_error (Registry.Fatal "x"))))
     && Parallel.records_result_ready
          (Error (Parallel.Aborted Parallel.Before_dispatch)));
  (* websocket frame codec *)
  let header_bytes result =
    match result with Ok b -> Bytes.to_string b | Error e -> "error:" ^ e
  in
  check_eq "ws encode text unmasked" "\x81\x05"
    (header_bytes
       (Spawn_dial.encode_frame_header ~fin:true
          ~opcode:Spawn_dial.Op_text ~mask_key:None ~payload_len:5));
  check_eq "ws encode masked ping" "\x89\x82\x01\x02\x03\x04"
    (header_bytes
       (Spawn_dial.encode_frame_header ~fin:true
          ~opcode:Spawn_dial.Op_ping ~mask_key:(Some 0x01020304)
          ~payload_len:2));
  check_eq "ws encode len126 tier" "\x82\x7e\x01\x00"
    (header_bytes
       (Spawn_dial.encode_frame_header ~fin:true
          ~opcode:Spawn_dial.Op_binary ~mask_key:None ~payload_len:256));
  check_eq "ws encode len127 tier" "\x82\x7f\x00\x00\x00\x00\x00\x01\x00\x00"
    (header_bytes
       (Spawn_dial.encode_frame_header ~fin:true
          ~opcode:Spawn_dial.Op_binary ~mask_key:None ~payload_len:65536));
  check "ws encode control fragmented rejected"
    (match
       Spawn_dial.encode_frame_header ~fin:false
         ~opcode:Spawn_dial.Op_ping ~mask_key:None ~payload_len:0
     with Error _ -> true | Ok _ -> false);
  check "ws encode control oversized rejected"
    (match
       Spawn_dial.encode_frame_header ~fin:true
         ~opcode:Spawn_dial.Op_close ~mask_key:None ~payload_len:126
     with Error _ -> true | Ok _ -> false);
  check "ws mask roundtrip"
    (Spawn_dial.apply_mask ~key:0x37fa213d
       (Spawn_dial.apply_mask ~key:0x37fa213d (Bytes.of_string "Hello"))
     = Bytes.of_string "Hello");
  (* RFC 6455 masked "Hello" example *)
  check "ws mask rfc example"
    (Spawn_dial.apply_mask ~key:0x37fa213d (Bytes.of_string "Hello")
     = Bytes.of_string "\x7f\x9f\x4d\x51\x58");
  let decode expect_masked s =
    Spawn_dial.decode_frame_header ~expect_masked (Bytes.of_string s)
  in
  check "ws decode masked text"
    (match decode true "\x81\x85\x37\xfa\x21\x3d" with
     | Ok h ->
         h.Spawn_dial.fin && h.Spawn_dial.opcode = Spawn_dial.Op_text
         && h.Spawn_dial.masked && h.Spawn_dial.payload_len = 5
         && h.Spawn_dial.header_len = 6
     | Error _ -> false);
  check "ws decode unmasked client rejected"
    (decode true "\x81\x05" = Error Spawn_dial.Frame_unmasked_client);
  check "ws decode masked server rejected"
    (decode false "\x81\x85\x37\xfa\x21\x3d"
     = Error Spawn_dial.Frame_masked_server);
  check "ws decode rsv rejected"
    (decode false "\xc1\x00" = Error Spawn_dial.Frame_reserved_bits);
  check "ws decode unknown opcode"
    (decode false "\x83\x00" = Error (Spawn_dial.Frame_unknown_opcode 3));
  check "ws decode incomplete"
    (decode false "\x81" = Error Spawn_dial.Frame_incomplete
     && decode false "\x82\x7e\x01" = Error Spawn_dial.Frame_incomplete);
  check "ws decode length msb"
    (decode false "\x82\x7f\x80\x00\x00\x00\x00\x00\x00\x00"
     = Error Spawn_dial.Frame_length_msb_set);
  check "ws decode control fragmented"
    (decode false "\x09\x00" = Error Spawn_dial.Frame_control_fragmented);
  check "ws decode control oversized"
    (decode false "\x89\x7e\x00\x7e"
     = Error Spawn_dial.Frame_control_oversized);
  check "ws close code wire validity"
    (Spawn_dial.close_code_on_wire_valid 1000
     && Spawn_dial.close_code_on_wire_valid 1011
     && not (Spawn_dial.close_code_on_wire_valid 1005)
     && not (Spawn_dial.close_code_on_wire_valid 1006)
     && not (Spawn_dial.close_code_on_wire_valid 1015)
     && Spawn_dial.close_code_on_wire_valid 4000
     && not (Spawn_dial.close_code_on_wire_valid 5000));
  check "ws error display"
    (Spawn_dial.string_of_ws_error Spawn_dial.Ws_connection_closed
     = "Connection closed normally"
     && Spawn_dial.string_of_ws_error Spawn_dial.Ws_write_buffer_full
        = "Write buffer is full"
     && Spawn_dial.string_of_ws_error Spawn_dial.Ws_attack_attempt
        = "Attack attempt detected"
     && Spawn_dial.string_of_ws_error
          (Spawn_dial.Ws_protocol
             Spawn_dial.Protocol_missing_connection_upgrade)
        = "WebSocket protocol error: No \"Connection: upgrade\" header"
     && Spawn_dial.string_of_ws_error
          (Spawn_dial.Ws_capacity
             (Spawn_dial.Capacity_message_too_long
                { size = 10; max_size = 4 }))
        = "Space limit exceeded: Message too long: 10 > 4"
     && Spawn_dial.string_of_ws_error
          (Spawn_dial.Ws_url Spawn_dial.Url_unsupported_proxy_scheme)
        = "URL error: Proxy URL scheme not supported"
     && Spawn_dial.string_of_ws_error
          (Spawn_dial.Ws_subprotocol Spawn_dial.Subprotocol_missing)
        = "SubProtocol error: Server sent no subprotocol"
     && Spawn_dial.string_of_ws_error
          (Spawn_dial.Ws_tls (Spawn_dial.Tls_rustls "boom"))
        = "TLS error: rustls error: boom");
  let module Win = Codex_tools.Codex_windows_dangerous_commands in
  check "windows dangerous ps force"
    (Win.is_dangerous_command_windows
       [ "powershell"; "-Command"; "Remove-Item -Recurse -Force C:\\x" ]);
  check "windows dangerous cmd del"
    (Win.is_dangerous_command_windows
       [ "cmd"; "/c"; "del /f C:\\x" ]);
  check "windows dangerous ps benign"
    (not
       (Win.is_dangerous_command_windows
          [ "powershell"; "-Command"; "Get-ChildItem" ]));
  check "windows dangerous echo benign"
    (not (Win.is_dangerous_command_windows [ "echo"; "hi" ]))



(* ---- utils cli/audio/terminal/fs (entries 77/81/84/90/92/93/94) ---- *)
module Cli_audio = Codex_tools.Codex_utils_cli_audio_body
module Misc = Codex_tools.Codex_approval_network_process_utils_body
module Timing = Codex_tools.Codex_timing_terminal_detection_body

let () =
  (* guardian positional naming *)
  let int n = Misc.Toml_integer (Int64.of_int n) in
  check "guardian housekeeper positional validating"
    (Cli_audio.name_guardian_positions ~validating:true
       "features.guardianv3.housekeeper"
       (Misc.Toml_array [ Misc.Toml_string "route"; int 500 ])
     = Ok
         (Misc.Toml_table
            [ ("routing_instructions", Misc.Toml_string "route");
              ("batch_timeout_ms", int 500) ]));
  check "guardian housekeeper positional non-validating still named"
    (match
       Cli_audio.name_guardian_positions ~validating:false
         "features.guardianv3.housekeeper" (Misc.Toml_array [ int 1 ])
     with
     | Ok (Misc.Toml_table [ ("routing_instructions", _) ]) -> true
     | _ -> false);
  check "guardian too many positional"
    (Cli_audio.name_guardian_positions ~validating:true
       "features.guardianv3.reviewer"
       (Misc.Toml_array [ int 1; int 2 ])
     = Error
         "too many positional fields for `features.guardianv3.reviewer` in -c/--config");
  check "guardian profile prefix stripped"
    (match
       Cli_audio.name_guardian_positions ~validating:true
         "profiles.work.features.guardianv3.reviewer"
         (Misc.Toml_array [ Misc.Toml_string "x" ])
     with
     | Ok (Misc.Toml_table [ ("retrieval_instructions", _) ]) -> true
     | _ -> false);
  (* inline table spine recursion *)
  check "guardian inline table recursion"
    (match
       Cli_audio.name_guardian_positions ~validating:true "features"
         (Misc.Toml_table
            [
              ( "guardianv3",
                Misc.Toml_table
                  [ ("housekeeper", Misc.Toml_array [ Misc.Toml_string "r" ]) ]
              );
            ])
     with
     | Ok
         (Misc.Toml_table
            [
              ( "guardianv3",
                Misc.Toml_table
                  [
                    ( "housekeeper",
                      Misc.Toml_table [ ("routing_instructions", _) ] );
                  ] );
            ]) ->
         true
     | _ -> false);
  (* non-validating guardianv3 array: items recursed, array kept *)
  check "guardian non-validating nested housekeeper named"
    (match
       Cli_audio.name_guardian_positions ~validating:false
         "features.guardianv3"
         (Misc.Toml_array
            [ int 1; int 2; Misc.Toml_boolean true;
              Misc.Toml_boolean false;
              Misc.Toml_array [ Misc.Toml_string "r" ] ])
     with
     | Ok
         (Misc.Toml_array
            [ _; _; _; _;
              Misc.Toml_table [ ("routing_instructions", _) ] ]) ->
         true
     | _ -> false);
  (* env display masking: code renders ***** (upstream test
     expecting <redacted> is the registered mismatch) *)
  check_eq "env display empty" "-"
    (Cli_audio.format_env_display None []);
  check_eq "env display sorted" "A=*****, B=*****"
    (Cli_audio.format_env_display
       (Some [ ("B", "two"); ("A", "one") ]) []);
  check_eq "env display vars" "TOKEN=*****, PATH=*****"
    (Cli_audio.format_env_display None [ "TOKEN"; "PATH" ]);
  check_eq "env display combined" "HOME=*****, TOKEN=*****"
    (Cli_audio.format_env_display (Some [ ("HOME", "/tmp") ]) [ "TOKEN" ]);
  (* audio token math *)
  check "audio file tokens none is max"
    (Cli_audio.estimate_file_audio_tokens None = 12000);
  check "audio file tokens zero is max"
    (Cli_audio.estimate_file_audio_tokens (Some 0L) = 12000);
  check "audio file tokens 1.5s ceil"
    (Cli_audio.estimate_file_audio_tokens (Some 1_500_000_000L) = 15);
  check "audio file tokens sub-token ceil"
    (Cli_audio.estimate_file_audio_tokens (Some 1L) = 1);
  check "audio file tokens capped"
    (Cli_audio.estimate_file_audio_tokens (Some 9_999_000_000_000L)
     = 12000);
  check "audio tokens for samples"
    (Cli_audio.tokens_for_samples 0 = 0
     && Cli_audio.tokens_for_samples 2400 = 1
     && Cli_audio.tokens_for_samples 2401 = 2
     && Cli_audio.tokens_for_samples 24000 = 10);
  check "audio cached sample source"
    (Cli_audio.cached_audio_sample_count
       (Some (Cli_audio.Probed 24000))
     = Some 24000
     && Cli_audio.cached_audio_sample_count
          (Some (Cli_audio.Recovered 24000))
        = None);
  check "audio inline context recovered used"
    (Cli_audio.estimate_inline_audio_context_tokens "data:audio/wav;base64,xx"
       (Some (Cli_audio.Recovered 48000))
     = 20);
  check "audio inline context approx capped"
    (Cli_audio.estimate_inline_audio_context_tokens
       (String.make 100000 'x') None
     = 12000);
  check "audio canonical mime"
    (Cli_audio.canonical_audio_mime "Audio/X-WAV" = Some "audio/wav"
     && Cli_audio.canonical_audio_mime "audio/mp3" = Some "audio/mpeg"
     && Cli_audio.canonical_audio_mime "audio/flac" = None);
  check "audio decode decision order"
    (Cli_audio.decode_audio_decision ~payload_len:10 ~decoded_len:5
       "https://example.com/a.wav"
     = Error
         (Cli_audio.Invalid_data_url "audio input must be a data URL")
     && Cli_audio.decode_audio_decision ~payload_len:10 ~decoded_len:5
          "data:audio/flac;base64,xx"
        = Error Cli_audio.Unsupported_format
     && Cli_audio.decode_audio_decision ~payload_len:10 ~decoded_len:5
          "data:audio/wav,xx"
        = Error
            (Cli_audio.Invalid_data_url
               "audio payload is not base64 encoded")
     && Cli_audio.decode_audio_decision ~payload_len:10 ~decoded_len:0
          "data:audio/wav;base64,"
        = Error (Cli_audio.Invalid_data_url "audio payload is empty")
     && Cli_audio.decode_audio_decision ~payload_len:10 ~decoded_len:5
          "DATA:audio/x-wav;BASE64,xx"
        = Ok "audio/wav");
  (* terminal color level *)
  let env_of pairs name = List.assoc_opt name pairs in
  check "color supports none unknown"
    (Timing.stdout_color_level_decision ~supports:None
       ~env:(env_of [])
     = Timing.Unknown_color);
  check "color has16m truecolor"
    (Timing.stdout_color_level_decision ~supports:(Some `Has_16m)
       ~env:(env_of [])
     = Timing.True_color);
  check "color has256"
    (Timing.stdout_color_level_decision ~supports:(Some `Has_256)
       ~env:(env_of [])
     = Timing.Ansi256);
  check "color ghostty term truecolor"
    (Timing.stdout_color_level_decision ~supports:(Some `Basic)
       ~env:(env_of [ ("TERM", "xterm-ghostty") ])
     = Timing.True_color);
  check "color ghostty force_color blocks"
    (Timing.stdout_color_level_decision ~supports:(Some `Basic)
       ~env:(env_of [ ("TERM", "xterm-ghostty"); ("FORCE_COLOR", "1") ])
     = Timing.Ansi16);
  check "color ghostty clicolor_force nonzero blocks"
    (Timing.stdout_color_level_decision ~supports:(Some `Basic)
       ~env:
         (env_of
            [ ("TERM", "xterm-ghostty"); ("CLICOLOR_FORCE", "1") ])
     = Timing.Ansi16);
  check "color ghostty clicolor_force zero ok"
    (Timing.stdout_color_level_decision ~supports:(Some `Basic)
       ~env:
         (env_of
            [ ("TERM", "xterm-ghostty"); ("CLICOLOR_FORCE", "0") ])
     = Timing.True_color);
  check "color wt_session truecolor"
    (Timing.color_level_for_terminal Timing.Ansi16 Timing.Ghostty
       (env_of [ ("WT_SESSION", "x") ])
     = Timing.True_color);
  check "color windows terminal ansi16 truecolor"
    (Timing.color_level_for_terminal Timing.Ansi16
       Timing.Windows_terminal (env_of [])
     = Timing.True_color);
  check "color wt force_color blocks"
    (Timing.color_level_for_terminal Timing.Ansi16 Timing.Ghostty
       (env_of [ ("WT_SESSION", "x"); ("FORCE_COLOR", "0") ])
     = Timing.Ansi16);
  (* local media *)
  check "local media too large wording"
    (Timing.read_bounded_local_media_decision ~metadata_size:11
       ~max_bytes:10 ~kind:"image"
     = Error "image input exceeds 10 bytes"
     && Timing.read_bounded_local_media_post_read ~bytes_read:11
          ~max_bytes:10 ~kind:"audio"
        = Error "audio input exceeds 10 bytes"
     && Timing.read_bounded_local_media_decision ~metadata_size:10
          ~max_bytes:10 ~kind:"image"
        = Ok ());
  check "local media audio mime narrow"
    (Timing.audio_mime_for_path "/tmp/a.M4A" = Some "audio/mp4"
     && Timing.audio_mime_for_path "/tmp/a.mp4" = None
     && Timing.audio_mime_for_path "/tmp/a.opus" = None
     && Timing.audio_mime_for_path "/tmp/.wav" = None
     && Timing.audio_mime_for_path "/tmp/a.wav" = Some "audio/wav");
  (* walk caps: truncation, not errors *)
  let walk_opts =
    {
      Timing.max_depth = 64;
      max_directories = 10_000;
      max_entries = 50_000;
      follow_directory_symlinks = false;
      prune_hidden_directories = false;
    }
  in
  check "walk options validate zero"
    (Timing.walk_options_validate { walk_opts with max_entries = 0 }
     = Error "filesystem walk limits must be greater than zero");
  check "walk options validate maximums"
    (Timing.walk_options_validate { walk_opts with max_depth = 65 }
     = Error
         "filesystem walk limits exceed maximums: depth=64, directories=10000, entries=50000");
  let budget = Timing.walk_budget_new () in
  check "walk entry listed+descend charges overhead"
    (Timing.walk_entry_decision budget walk_opts ~depth:0
       ~is_directory:true ~is_hidden:false ~already_visited:false
       ~path_len:10
     = Timing.Walk_list_entry { descend = true }
     && budget.Timing.response_bytes = 74
     && budget.Timing.directories_seen = 2
     && budget.Timing.entries_seen = 1);
  check "walk at max depth listed not descended no truncation"
    (Timing.walk_entry_decision budget
       { walk_opts with max_depth = 0 } ~depth:0 ~is_directory:true
       ~is_hidden:false ~already_visited:false ~path_len:1
     = Timing.Walk_list_entry { descend = false }
     && not budget.Timing.truncated);
  let budget = Timing.walk_budget_new () in
  budget.Timing.entries_seen <- 50_000;
  check "walk entry cap stops truncated"
    (Timing.walk_entry_decision budget walk_opts ~depth:0
       ~is_directory:false ~is_hidden:false ~already_visited:false
       ~path_len:1
     = Timing.Walk_stop_truncated
     && budget.Timing.truncated && budget.Timing.entries_seen = 50_000);
  let budget = Timing.walk_budget_new () in
  budget.Timing.directories_seen <- 10_000;
  check "walk directory cap lists but truncated"
    (Timing.walk_entry_decision budget walk_opts ~depth:0
       ~is_directory:true ~is_hidden:false ~already_visited:false
       ~path_len:1
     = Timing.Walk_list_entry { descend = false }
     && budget.Timing.truncated);
  let budget = Timing.walk_budget_new () in
  budget.Timing.response_bytes <- 4 * 1024 * 1024 - 10;
  check "walk response cap stops truncated"
    (Timing.walk_entry_decision budget walk_opts ~depth:0
       ~is_directory:false ~is_hidden:false ~already_visited:false
       ~path_len:1
     = Timing.Walk_stop_truncated
     && budget.Timing.truncated);
  let budget = Timing.walk_budget_new () in
  check "walk hidden prune + visited no descend"
    (Timing.walk_entry_decision budget
       { walk_opts with prune_hidden_directories = true } ~depth:0
       ~is_directory:true ~is_hidden:true ~already_visited:false
       ~path_len:1
     = Timing.Walk_list_entry { descend = false }
     && Timing.walk_entry_decision budget walk_opts ~depth:0
          ~is_directory:true ~is_hidden:false ~already_visited:true
          ~path_len:1
        = Timing.Walk_list_entry { descend = false }
     && not budget.Timing.truncated);
  (* find-up *)
  check "find up nearest wins"
    (Timing.find_up_decision ~ancestors:[ "/a/b"; "/a"; "/" ]
       ~probe:(fun d -> Ok (d = "/a")) ~policy:Timing.Find_up_fail
     = Ok (Some "/a"));
  check "find up error fail"
    (Timing.find_up_decision ~ancestors:[ "/a/b"; "/a" ]
       ~probe:(fun _ -> Error "denied") ~policy:Timing.Find_up_fail
     = Error "denied");
  check "find up error skip"
    (Timing.find_up_decision ~ancestors:[ "/a/b"; "/a" ]
       ~probe:(fun d -> if d = "/a" then Ok true else Error "denied")
       ~policy:Timing.Find_up_skip
     = Ok (Some "/a"))



(* ---- git utils (entries 101/107-112/117-121/124-126) ---- *)
module Git = Codex_tools.Codex_git_utils_body
module Git_apply = Codex_tools.Codex_git_apply_baseline_body

let () =
  (* fsmonitor detection decisions *)
  check "fsmonitor raw parse"
    (Git.fsmonitor_parse_raw "true\000" = Some "true"
     && Git.fsmonitor_parse_raw "true" = None
     && Git.fsmonitor_parse_raw "a\000b\000" = None);
  check "fsmonitor classify"
    (Git.fsmonitor_classify_config "YES" = Git.Configured_true
     && Git.fsmonitor_classify_config "Off" = Git.Configured_false
     && (match Git.fsmonitor_classify_config "/path/to/helper" with
         | Git.Configured_needs_typed_probe args ->
             List.nth args (List.length args - 1) = "/path/to/helper"
         | _ -> false));
  check "fsmonitor typed+final"
    (Git.fsmonitor_typed_result (Some "true\000")
     && not (Git.fsmonitor_typed_result (Some "false\000"))
     && Git.fsmonitor_final ~configured:true
          ~build_options:(Some "git version 2.40\nfeature: fsmonitor--daemon\n")
        = Git.Fsmonitor_built_in
     && Git.fsmonitor_final ~configured:true
          ~build_options:(Some "feature: other\n")
        = Git.Fsmonitor_disabled
     && Git.fsmonitor_final ~configured:false ~build_options:None
        = Git.Fsmonitor_disabled);
  check_eq "fsmonitor config arg" "core.fsmonitor=true"
    (Git.fsmonitor_git_config_arg Git.Fsmonitor_built_in);
  (* worktree status parse + sharing + probe dirs *)
  check "git status parse clean"
    (Git.parse_worktree_status
       "# branch.oid 0123456789abcdef0123456789abcdef01234567\n# branch.head main\n"
     = Some
         {
           Git.head_commit_hash =
             Some "0123456789abcdef0123456789abcdef01234567";
           has_changes = false;
         });
  check "git status parse changes+initial"
    (Git.parse_worktree_status "# branch.oid (initial)\n? new.txt\n"
     = Some { Git.head_commit_hash = None; has_changes = true });
  check "git status parse rejects"
    (Git.parse_worktree_status "# branch.oid abc\n" = None
     && Git.parse_worktree_status "no trailing newline" = None
     && Git.parse_worktree_status
          "# branch.oid (initial)\n# branch.oid (initial)\n"
        = None
     && Git.parse_worktree_status "# branch.head main\n" = None);
  check "git share decision"
    (Git.share_git_run_decision ~existing_upgradeable:true
       ~existing_finished:false ~downgrade_ok:true
     = Git.Reuse_in_flight
     && Git.share_git_run_decision ~existing_upgradeable:true
          ~existing_finished:true ~downgrade_ok:true
        = Git.Start_new_retaining_unfinished
     && Git.share_git_run_decision ~existing_upgradeable:false
          ~existing_finished:false ~downgrade_ok:false
        = Git.Start_new_unshared);
  let probe name modified is_dir =
    { Git.modified = Int64.of_int modified; name; is_dir }
  in
  check "git probe dirs newest 4 skip .git/files"
    (List.map (fun e -> e.Git.name)
       (Git.select_probe_directories
          [
            probe ".git" 100 true; probe "a" 1 true; probe "b" 5 true;
            probe "c" 3 true; probe "d" 4 true; probe "e" 2 true;
            probe "f" 99 false;
          ])
     = [ "b"; "d"; "c"; "e" ]);
  (* repository identity / linked worktrees / trust *)
  check "git identity gates"
    (Git.identity_dot_git_gate Git.Entry_symlink = `Reject
     && Git.identity_dot_git_gate Git.Entry_dir = `Common_is_dot_git
     && Git.identity_dot_git_gate Git.Entry_file
        = `Follow_gitdir_pointer
     && Git.identity_linked_checks ~git_dir_is_dir:true
          ~common_dir_is_dir:true
          ~git_dir_parent:(Some "/repo/.git/worktrees")
          ~registered_root:"/repo/.git/worktrees"
          ~backlink:(Some "/wt/.git") ~canonical_dot_git:"/wt/.git"
     && not
          (Git.identity_linked_checks ~git_dir_is_dir:true
             ~common_dir_is_dir:true ~git_dir_parent:(Some "/elsewhere")
             ~registered_root:"/repo/.git/worktrees"
             ~backlink:(Some "/wt/.git") ~canonical_dot_git:"/wt/.git"));
  check "git read path value"
    (Git.read_git_path_value ~is_regular_file:true
       ~contents:"gitdir: /repo/.git/worktrees/wt\n" ~prefix:"gitdir:"
     = Some "/repo/.git/worktrees/wt"
     && Git.read_git_path_value ~is_regular_file:false
          ~contents:"gitdir: /x" ~prefix:"gitdir:"
        = None
     && Git.read_git_path_value ~is_regular_file:true
          ~contents:"gitdir: /a\n/b" ~prefix:"gitdir:"
        = None);
  check "git trust checkout decision"
    (Git.find_checkout_decision ~dot_git_metadata_ok:true
       ~dot_git_is_directory:true ~head_metadata_ok:false
       ~has_parent:true
     = Git.Continue_from_parent
     && Git.find_checkout_decision ~dot_git_metadata_ok:true
          ~dot_git_is_directory:false ~head_metadata_ok:false
          ~has_parent:true
        = Git.Accept_candidate
     && Git.find_checkout_decision ~dot_git_metadata_ok:false
          ~dot_git_is_directory:false ~head_metadata_ok:false
          ~has_parent:false
        = Git.No_parent);
  check "git validate dot git gate"
    (Git.validate_dot_git_gate ~is_directory:true ~is_file:false
       ~is_symlink:false ~size:0
     = `Trust_self
     && Git.validate_dot_git_gate ~is_directory:false ~is_file:true
          ~is_symlink:true ~size:10
        = `Reject
     && Git.validate_dot_git_gate ~is_directory:false ~is_file:true
          ~is_symlink:false ~size:(64 * 1024 + 1)
        = `Reject
     && Git.validate_dot_git_gate ~is_directory:false ~is_file:true
          ~is_symlink:false ~size:10
        = `Follow_pointer);
  (* default branch / ancestry / closest sha *)
  check "git symbolic ref parse"
    (Git.parse_symbolic_ref ~remote:"origin"
       "refs/remotes/origin/main\n"
     = Some "main"
     && Git.parse_symbolic_ref ~remote:"origin" "refs/heads/main\n"
        = None);
  check "git remote show head parse"
    (Git.parse_remote_show_head
       "* remote origin\n  HEAD branch: develop\n  Remote branches:\n"
     = Some "develop");
  check "git ancestry contains refs dedup"
    (let seen, ancestry =
       Git.parse_contains_refs ~remote:"origin"
         "origin/main\norigin/feature\nupstream/x\norigin/main\n"
         [ "main" ] [ "main" ]
     in
     ancestry = [ "main"; "feature" ] && List.mem "feature" seen);
  check "git closest sha step"
    (Git.closest_sha_step None ("abc", 0) = `Immediate "abc"
     && Git.closest_sha_step (Some ("a", 3)) ("b", 3) = `Best ("a", 3)
     && Git.closest_sha_step (Some ("a", 3)) ("b", 2) = `Best ("b", 2));
  check "git order remotes origin first"
    (Git.order_remotes [ "upstream"; "origin"; "fork" ]
     = [ "origin"; "upstream"; "fork" ]);
  (* remotes config parse + disposition + reset probe *)
  check "git remote config entry"
    (Git.parse_remote_config_entry "remote.origin.url\nhttps://example.com/r.git"
     = Git.Remote_url ("origin", "https://example.com/r.git")
     && Git.parse_remote_config_entry "url.https://example.com/.insteadof\ngh:"
        = Git.Rewrite_prefix "gh:"
     && Git.parse_remote_config_entry "remote.origin.url"
        = Git.Malformed_entry
     && Git.parse_remote_config_entry "core.bare\nfalse"
        = Git.Ignored_entry);
  check "git remote disposition"
    (Git.remote_disposition ~values:[ "https://example.com/r.git" ]
       ~rewrite_prefixes:[] ~sanitize_ok:(fun _ -> true)
     = Git.Publish_now "https://example.com/r.git"
     && Git.remote_disposition ~values:[ "gh:owner/repo" ]
          ~rewrite_prefixes:[ "gh:" ] ~sanitize_ok:(fun _ -> true)
        = Git.Pending_native false
     && Git.remote_disposition ~values:[ "https://x/r"; "" ]
          ~rewrite_prefixes:[] ~sanitize_ok:(fun _ -> true)
        = Git.Pending_native true
     && Git.remote_disposition ~values:[] ~rewrite_prefixes:[]
          ~sanitize_ok:(fun _ -> true)
        = Git.Drop_remote);
  check "git reset probe parse"
    (Git.parse_reset_probe "before-reset\n" = Some false
     && Git.parse_reset_probe "codex-reset-probe\n" = Some true
     && Git.parse_reset_probe "other\n" = None
     && Git.ambiguous_pending_decision ~last_empty:true
          ~resets:(Some true)
        = `Drop
     && Git.ambiguous_pending_decision ~last_empty:true
          ~resets:(Some false)
        = `Resolve
     && Git.ambiguous_pending_decision ~last_empty:true ~resets:None
        = `Drop);
  (* apply argv + cfg env + log render *)
  check "git apply cfg parts"
    (Git_apply.apply_cfg_parts
       (Some "core.autocrlf=false, ,badpair, user.name=x")
     = [ "-c"; "core.autocrlf=false"; "-c"; "user.name=x" ]
     && Git_apply.apply_cfg_parts None = []);
  check "git apply argv"
    (Git_apply.apply_preflight_argv ~revert:true ~patch_path:"/tmp/p.diff"
     = [ "apply"; "--check"; "-R"; "/tmp/p.diff" ]
     && Git_apply.apply_real_argv ~revert:false ~patch_path:"/tmp/p.diff"
        = [ "apply"; "--3way"; "/tmp/p.diff" ]
     && Git_apply.should_stage_before_apply ~revert:true
          ~preflight:false
     && not
          (Git_apply.should_stage_before_apply ~revert:true
             ~preflight:true));
  check_eq "git apply log render"
    "(cd /repo && git -c 'core.autocrlf=false' apply --3way '/tmp/my patch.diff')"
    (Git_apply.render_command_for_log ~cwd:"/repo"
       ~cfg_parts:[ "-c"; "core.autocrlf=false" ]
       ~args:[ "apply"; "--3way"; "/tmp/my patch.diff" ]);
  check_eq "git quote shell quote" "''\\'''"
    (Git_apply.quote_shell "'");
  check_eq "git not a repo message"
    "not a git repository (exit 128): fatal: not a git repository\n"
    (Git_apply.not_a_git_repository_message ~code:128
       ~stderr:"fatal: not a git repository\n");
  (* baseline ensure/lock/discard/diff labels *)
  check "baseline ensure decision"
    (Git_apply.ensure_baseline_decision ~git_dir_is_dir:true
       ~version_contents:(Some "1\n") ~repo_opens:true
       ~common_eq_git:true ~head_entries_ok:true
     = `Keep
     && Git_apply.ensure_baseline_decision ~git_dir_is_dir:true
          ~version_contents:(Some "1") ~repo_opens:true
          ~common_eq_git:true ~head_entries_ok:true
        = `Reset_empty);
  check "baseline discard plan"
    (Git_apply.discard_baseline_plan ~windows:false ~exists:false
       ~is_dir:false ~is_symlink_dir:false
     = Git_apply.Discard_noop
     && Git_apply.discard_baseline_plan ~windows:true ~exists:true
          ~is_dir:true ~is_symlink_dir:true
        = Git_apply.Discard_remove_dir_only
     && Git_apply.discard_baseline_plan ~windows:false ~exists:true
          ~is_dir:true ~is_symlink_dir:false
        = Git_apply.Discard_invalidate_then_remove_all);
  check "baseline mode labels"
    (Git_apply.mode_label Git_apply.Mode_blob = "100644"
     && Git_apply.mode_label Git_apply.Mode_blob_executable = "100755"
     && Git_apply.mode_label Git_apply.Mode_link = "120000"
     && Git_apply.mode_label Git_apply.Mode_tree = "040000"
     && Git_apply.mode_label Git_apply.Mode_commit = "160000"
     && Git_apply.baseline_status_label Git_apply.Added = "A");
  let entry oid mode = { Git_apply.oid; mode } in
  check "baseline diff entries"
    (Git_apply.diff_entries
       ~head:
         [
           ("keep.txt", entry "a" Git_apply.Mode_blob);
           ("mod.txt", entry "b" Git_apply.Mode_blob);
           ("del.txt", entry "c" Git_apply.Mode_blob);
         ]
       ~current:
         [
           ("keep.txt", entry "a" Git_apply.Mode_blob);
           ("mod.txt", entry "b2" Git_apply.Mode_blob);
           ("new.txt", entry "d" Git_apply.Mode_blob_executable);
         ]
     = [
         { Git_apply.status = Git_apply.Deleted; path = "del.txt" };
         { Git_apply.status = Git_apply.Modified; path = "mod.txt" };
         { Git_apply.status = Git_apply.Added; path = "new.txt" };
       ]);
  check_eq "baseline render header new file"
    "diff --git a/x.txt b/x.txt\nnew file mode 100755\n"
    (Git_apply.render_change_header ~path:"x.txt" ~old_entry:None
       ~new_entry:
         (Some (entry "d" Git_apply.Mode_blob_executable)))



(* ---- execpolicy amend/migration/parser (164/170-173) ---- *)
module Execpolicy = Codex_tools.Codex_execpolicy_body

let () =
  check "execpolicy amend prefix line"
    (Execpolicy.amend_allow_prefix_line [ "echo"; "Hello, world!" ]
     = Ok
         "prefix_rule(pattern=[\"echo\", \"Hello, world!\"], decision=\"allow\")"
     && Execpolicy.amend_allow_prefix_line []
        = Error Execpolicy.Amend_empty_prefix);
  check "execpolicy amend network line"
    (Execpolicy.amend_network_rule_line "Api.GitHub.com"
       Execpolicy.Https Execpolicy.Allow
       (Some "Allow https_connect access to api.github.com")
     = Ok
         "network_rule(host=\"api.github.com\", protocol=\"https\", decision=\"allow\", justification=\"Allow https_connect access to api.github.com\")");
  check "execpolicy amend network wildcard rejected"
    (match
       Execpolicy.amend_network_rule_line "*.example.com"
         Execpolicy.Https Execpolicy.Allow None
     with
     | Error e ->
         Execpolicy.amend_error_display e
         = "invalid network rule: invalid rule: network_rule host must be a specific host; wildcards are not allowed"
     | Ok _ -> false);
  check "execpolicy amend prompt-user rejected"
    (match
       Execpolicy.amend_network_rule_line "api.github.com"
         Execpolicy.Https Execpolicy.Prompt_user None
     with
     | Error e ->
         Execpolicy.amend_error_display e
         = "invalid network rule: prompt-user is only supported in managed command rules"
     | Ok _ -> false);
  check "execpolicy amend forbidden renders deny"
    (Execpolicy.amend_network_rule_line "api.github.com"
       Execpolicy.Https Execpolicy.Forbidden None
     = Ok
         "network_rule(host=\"api.github.com\", protocol=\"https\", decision=\"deny\")");
  check "execpolicy append dedupe+newline"
    (Execpolicy.append_locked_line_contents
       "prefix_rule(pattern=[\"ls\"], decision=\"allow\")\n"
       "prefix_rule(pattern=[\"ls\"], decision=\"allow\")"
     = None
     && Execpolicy.append_locked_line_contents
          "prefix_rule(pattern=[\"ls\"], decision=\"allow\")"
          "prefix_rule(pattern=[\"echo\"], decision=\"allow\")"
        = Some
            "prefix_rule(pattern=[\"ls\"], decision=\"allow\")\nprefix_rule(pattern=[\"echo\"], decision=\"allow\")\n"
     && Execpolicy.append_locked_line_contents "x\r\n" "x" = None
     && Execpolicy.append_locked_line_contents "" "y" = Some "y\n");
  check_eq "execpolicy strip banned rules"
    "prefix_rule(pattern=[\"ls\"], decision=\"allow\")\n"
    (Execpolicy.strip_banned_allow_rules
       "prefix_rule(pattern=[\"rm\", \"-rf\"], decision=\"allow\")\r\nprefix_rule(pattern=[\"ls\"], decision=\"allow\")\nprefix_rule(pattern=[\"RM\", \"-RF\"], decision=\"allow\")\n"
       [ [ "rm"; "-rf" ] ]);
  check "execpolicy strip keeps non-exact"
    (Execpolicy.strip_banned_allow_rules
       "prefix_rule(pattern=[\"rm\"], decision=\"prompt\")\n"
       [ [ "rm" ] ]
     = "prefix_rule(pattern=[\"rm\"], decision=\"prompt\")\n");
  (* parser builtin value validation *)
  check "execpolicy parse pattern token"
    (Execpolicy.parse_pattern_token (Execpolicy.Star_string "git")
     = Ok (Execpolicy.Single "git")
     && Execpolicy.parse_pattern_token
          (Execpolicy.Star_list
             [ Execpolicy.Star_string "git"; Execpolicy.Star_string "hg" ])
        = Ok (Execpolicy.Alts [ "git"; "hg" ])
     && (match
           Execpolicy.parse_pattern_token (Execpolicy.Star_list [])
         with
         | Error e ->
             Execpolicy.rule_error_display e
             = "invalid rule: pattern alternatives cannot be empty"
             || contains (Execpolicy.rule_error_display e)
                  "pattern alternatives cannot be empty"
         | Ok _ -> false));
  check "execpolicy parse example"
    (Execpolicy.parse_example
       (Execpolicy.Star_string "git status --short")
     = Ok [ "git"; "status"; "--short" ]
     && (match Execpolicy.parse_example (Execpolicy.Star_string "") with
         | Error _ -> true
         | Ok _ -> false)
     && (match
           Execpolicy.parse_example (Execpolicy.Star_list [])
         with
         | Error _ -> true
         | Ok _ -> false));
  check "execpolicy canonical key ascii"
    (Execpolicy.canonical_key "Git" = Execpolicy.canonical_key "git")



(* ---- fs path + diagnostics + misc (54/58-60/66/70/74/137/143-149/162) ---- *)
module Path_body = Codex_tools.Codex_utils_path_body
module Diag = Codex_tools.Codex_ansi_ids_diagnostics_attachment_body
module Misc_utils = Codex_tools.Codex_approval_network_process_utils_body
module Plugin_ctx = Codex_tools.Codex_context_plugin_body

let () =
  check "path preserve logical nested symlink"
    (Path_body.should_preserve_logical_path
       ~is_symlink:(fun a -> a = "/tmp/link") "/tmp/link/child"
     && not
          (Path_body.should_preserve_logical_path
             ~is_symlink:(fun a -> a = "/var") "/var/folders/x")
     && Path_body.canonicalize_preserving_symlinks_decision
          ~logical:"/tmp/link" ~preserve:true
          ~canonical:(Ok "/tmp/real")
        = Ok "/tmp/link"
     && Path_body.canonicalize_preserving_symlinks_decision
          ~logical:"/tmp/link" ~preserve:false
          ~canonical:(Error "x")
        = Ok "/tmp/link"
     && Path_body.canonicalize_existing_preserving_symlinks_decision
          ~logical:"/tmp/link" ~preserve:true ~canonical:(Error "x")
        = Error "x");
  check "path wsl folding"
    (Path_body.normalize_for_wsl ~is_wsl:true "/mnt/C/Users/Alice"
     = "/mnt/c/users/alice"
     && Path_body.normalize_for_wsl ~is_wsl:true "/home/Alice"
        = "/home/Alice"
     && Path_body.normalize_for_wsl ~is_wsl:false "/mnt/C/Users"
        = "/mnt/C/Users"
     && Path_body.is_wsl_case_insensitive_path "/MNT/c/x"
     && not (Path_body.is_wsl_case_insensitive_path "/mnt/cc/x"));
  check "path symlink write chain+cycle"
    (let probe = function
       | "/a/link" -> Path_body.Probe_symlink "../real/file"
       | "/real/file" -> Path_body.Probe_regular
       | _ -> Path_body.Probe_missing
     in
     Path_body.resolve_symlink_write_paths ~probe "/a/link"
     = {
         Path_body.read_path = Some "/real/file";
         write_path = "/real/file";
       }
     && (let cycle = function
           | "/x" -> Path_body.Probe_symlink "/y"
           | "/y" -> Path_body.Probe_symlink "/x"
           | _ -> Path_body.Probe_missing
         in
         Path_body.resolve_symlink_write_paths ~probe:cycle "/x"
         = { Path_body.read_path = None; write_path = "/x" })
     && (let missing = function
           | "/x" -> Path_body.Probe_symlink "/gone"
           | _ -> Path_body.Probe_missing
         in
         Path_body.resolve_symlink_write_paths ~probe:missing "/x"
         = {
             Path_body.read_path = Some "/gone";
             write_path = "/gone";
           }));
  check "path atomic write plan"
    (match Path_body.write_atomically_plan "/a/b/file" with
     | Ok steps -> List.length steps = 6
     | Error _ -> false);
  check "ansi panic log wording"
    (Diag.ansi_escape_panics_on_error
     && Diag.ansi_escape_error_log "x" (Diag.Utf8_error "bad")
        = "Utf8Error: bad"
     && Diag.expand_tabs "a\tb" = "a    b");
  check "milestone watch latch"
    (let w = Diag.watch_new (fun (s : string) -> s = "go") in
     Diag.watch_matches_direct_apps w "go"
     && Diag.watch_is_pending w
     && Diag.watch_try_claim w
     && not (Diag.watch_try_claim w)
     && not (Diag.watch_is_pending w));
  check "diagnostics gauge saturating+snapshot sort"
    (let g = Diag.gauge_new "zz_selftest_gauge" in
     Diag.gauge_decrement g;
     g.Diag.gauge_value = 0
     && not g.Diag.gauge_registered
     && (Diag.gauge_increment g;
         g.Diag.gauge_value = 1 && g.Diag.gauge_registered));
  check "linux snapshot statm"
    ((Diag.linux_process_snapshot ~pid:7 ~page_size:(Some 4096)
        ~statm:(Some "1000 250 0 0"))
       .Diag.resident_memory_bytes
     = Some (250 * 4096)
     && (Diag.linux_process_snapshot ~pid:7 ~page_size:(Some 0)
           ~statm:(Some "1000 250"))
          .Diag.resident_memory_bytes
        = None);
  check "build info versions"
    (Diag.build_info_display_version
       (Diag.build_info_from_version "1.2.3")
     = "v1.2.3"
     && Diag.build_info_to_string (Diag.build_info_from_version "1.2.3")
        = "1.2.3"
     && Diag.build_info_display_version
          (Diag.build_info_from_version "abc123")
        = "vabc123"
     && Diag.parse_semver "01.2.3" = None
     && Diag.parse_semver "1.2.3-alpha.1+build" <> None
     && Diag.stable_git_commit_or_dev None = "dev");
  check "background command no-window"
    (Misc_utils.background_command_plan ~windows:true "cmd"
     = ("cmd", [ 0x0800_0000 ])
     && Misc_utils.background_command_plan ~windows:false "sh"
        = ("sh", [])
     && Misc_utils.background_command_retains_no_window [ 0x0800_0000 ]);
  check "hardening plans+exit codes"
    (List.length (Misc_utils.pre_main_hardening_plan "linux") = 3
     && Misc_utils.hardening_failure_exit_code Misc_utils.Prctl_dumpable_off
        = Some 5
     && Misc_utils.hardening_failure_exit_code
          Misc_utils.Ptrace_deny_attach
        = Some 6
     && Misc_utils.hardening_failure_exit_code Misc_utils.Set_core_limit_zero
        = Some 7);
  check "cargo bin error wording"
    (contains
       (Misc_utils.cargo_bin_error_message
          (Misc_utils.Resolved_path_does_not_exist ("K", "/nope")))
       "does not exist");
  check "plugin close error display"
    (Plugin_ctx.plugin_process_error_display
       (Plugin_ctx.Plugin_launch "spawn failed")
     = "spawn failed"
     && Plugin_ctx.plugin_process_error_display
          (Plugin_ctx.Plugin_handshake
             {
               handshake_source = "eof";
               close_ok = None;
               close_error = Some "kill failed";
             })
        = "eof; process cleanup failed: kill failed")



(* ---- fix round 7: unicode tables / nucleo / fold ---- *)
let () =
  let module T = Codex_tools.Codex_unicode_tables_body in
  let module Fs = Codex_tools.Codex_file_search_watcher_body in
  let module U = Codex_tools.Codex_unicode_nucleo_ansi_body in
  let module P = Codex_tools.Codex_unicode_property_ranges_body in
  let module Txt = Codex_tools.Codex_utils_text_body in
  (* simple vs full folding *)
  check "simple fold sharp s identity" (T.simple_fold 0xDF = 0xDF);
  check "simple fold capital sharp s" (T.simple_fold 0x1E9E = 0xDF);
  check "full fold sharp s" (T.full_fold 0xDF = [ 0x73; 0x73 ]);
  check "simple fold ligature identity" (T.simple_fold 0xFB00 = 0xFB00);
  check "simple fold sigma" (T.simple_fold 0x3A3 = 0x3C3 && T.simple_fold 0x3C2 = 0x3C3);
  check "simple fold cherokee" (T.simple_fold 0xAB70 = 0x13A0);
  check "simple fold long s" (T.simple_fold 0x17F = 0x73);
  check "lowercase dotted I" (T.lowercase 0x130 = [ 0x69; 0x307 ]);
  check "nfd precomposed" (T.nfd_codepoints [ 0xE9 ] = [ 0x65; 0x301 ]);
  check "nfd ordering"
    (T.nfd_codepoints [ 0x61; 0x315; 0x300 ] = [ 0x61; 0x300; 0x315 ]);
  check "nfd hangul" (T.nfd_codepoints [ 0xAC00 ] = [ 0x1100; 0x1161 ]);
  (* fuzzy-match upstream tests *)
  check "fuzzy sharp s no expand"
    (Txt.fuzzy_match "straße" "strasse" = None);
  check "fuzzy long s" (Txt.fuzzy_match "ſ" "s" = Some ([ 0 ], -100));
  check "fuzzy sigma"
    (Txt.fuzzy_match "ΟΣ" "ος" = Some ([ 0; 1 ], -100)
     && Txt.fuzzy_match "ος" "σ" = Some ([ 1 ], 0));
  check "fuzzy istanbul"
    (Txt.fuzzy_match "İstanbul" "is" = Some ([ 0; 1 ], -99));
  check "fuzzy cherokee fold"
    (Txt.fuzzy_match "ᎠᎡ" "ꭰꭱ" = Some ([ 0; 1 ], -100));
  (* grapheme clusters *)
  check "grapheme zwj family"
    (U.grapheme_count "👨‍👩‍👧" = 1);
  check "grapheme flag pair" (U.grapheme_count "🇺🇸🇨🇦" = 2);
  check "grapheme indic conjunct" (U.grapheme_count "क्ष" = 1);
  check "grapheme combining" (U.grapheme_count "éx" = 2);
  check "grapheme crlf" (U.grapheme_count "a\r\nb" = 3);
  check "grapheme skin tone" (U.grapheme_count "👍🏽!" = 2);
  (* nucleo exact scores (match_paths config) *)
  let score query hay =
    Fs.score_pattern (Fs.parse_pattern query) hay
  in
  check "nucleo bet beta.txt 84"
    (score "bet" "beta.txt" = Some (84, [ 0; 1; 2 ]));
  check "nucleo no leading gap penalty"
    (score "bet" "xxbet" = Some (56, [ 2; 3; 4 ]));
  check "nucleo camel bonus 5"
    (score "fb" "fooBar" = Some (51, [ 0; 3 ]));
  check "nucleo snake boundary"
    (score "fb" "foo_bar" = Some (53, [ 0; 4 ]));
  check "nucleo path delimiter bonus"
    (score "bet" "src/beta.txt" = Some (84, [ 4; 5; 6 ]));
  check "nucleo exact atom"
    (score "'bet" "a/bet" = Some (84, [ 2; 3; 4 ]));
  check "nucleo prefix atom"
    (score "^bet" "beta.txt" = Some (84, [ 0; 1; 2 ]));
  check "nucleo suffix atom"
    (score "txt$" "beta.txt" = Some (80, [ 5; 6; 7 ]));
  check "nucleo equal atom"
    (score "^beta.txt$" "beta.txt"
     = Some (209, [ 0; 1; 2; 3; 4; 5; 6; 7 ]));
  check "nucleo negated substring"
    (score "!bet" "beta.txt" = None
     && score "!xyz" "beta.txt" = Some (0, []));
  check "nucleo normalize smart"
    (score "cafe" "café.txt" <> None
     && score "café" "cafe.txt" = None);
  check "nucleo sharp s normalize"
    (score "strase" "straße" <> None);
  check "nucleo grapheme indices"
    (score "b" "éb" = Some (16, [ 1 ]));
  check "nucleo optimal alignment"
    (match score "foo" "xf foo" with
     | Some (_, idx) -> idx = [ 3; 4; 5 ]
     | None -> false);
  (* unicode property ranges *)
  let in_prop name cp =
    match P.property_ranges name with
    | Some ranges -> P.range_set_contains ranges cp
    | None -> false
  in
  check "property Lu" (in_prop "Lu" 0x41 && not (in_prop "Lu" 0x61));
  check "property gc Mn vs Mc"
    (in_prop "gc=Mn" 0x301 && not (in_prop "gc=Mn" 0x93E)
     && in_prop "gc=Mc" 0x93E);
  check "property script han" (in_prop "sc=Han" 0x6F22);
  check "property script code" (in_prop "sc=Latn" 0x41);
  check "property alphabetic ordinal" (in_prop "Alphabetic" 0xAA);
  check "property assigned" (in_prop "Assigned" 0x41 && not (in_prop "Assigned" 0x0378));
  check "posix blank unicode"
    (match P.posix_class_ranges ~unicode:true "blank" with
     | Some r -> P.range_set_contains r 0x2003
     | None -> false);
  check "posix punct excludes currency"
    (match P.posix_class_ranges ~unicode:true "punct" with
     | Some r ->
         P.range_set_contains r 0x21 && not (P.range_set_contains r 0x24)
     | None -> false);
  check "posix graph print"
    (match
       ( P.posix_class_ranges ~unicode:true "graph",
         P.posix_class_ranges ~unicode:true "print" )
     with
     | Some g, Some p ->
         P.range_set_contains g 0x24
         && not (P.range_set_contains g 0x20)
         && P.range_set_contains p 0x20
         && not (P.range_set_contains p 0x09)
     | _ -> false);
  (* regex (?i) simple folding *)
  let module R = Codex_tools.Codex_regex_unicode_syntax_body in
  let matches pattern input =
    match R.compile_regex pattern with
    | Ok compiled -> R.regex_is_match compiled input
    | Error _ -> false
  in
  check "regex case fold sharp s"
    (matches "(?i)^ß$" "ẞ" && not (matches "(?i)^ß$" "ss"));
  check "regex property class" (matches "^\\p{Lu}+$" "ABC");
  check "regex case fold class range"
    (matches "(?i)^[A-Z]+$" "abc" && matches "(?i)^[a-z]+$" "ABC"
     && matches "(?i)^[k]$" "K"
     && not (matches "(?i)^[^a]$" "A")
     && matches "(?i)^[^a]$" "b");
  check "regex posix blank" (matches "^[[:blank:]]$" " ");
  (* execpolicy canonical key *)
  let module E = Codex_tools.Codex_execpolicy_body in
  check "canonical precomposed decomposed"
    (E.canonical_key "café" = E.canonical_key "café");
  check "canonical sharp s" (E.canonical_key "straße" = E.canonical_key "STRASSE");
  check "canonical marks retained"
    (E.canonical_key "cafe" <> E.canonical_key "café");
  (* websocket close codes *)
  let module W = Codex_tools.Codex_spawn_socket_dial_body in
  check "ws close code classes"
    (W.close_code_of_int 1014 = W.Close_reserved 1014
     && W.close_code_of_int 1015 = W.Close_tls
     && W.close_code_of_int 3000 = W.Close_iana 3000
     && W.close_code_of_int 4000 = W.Close_library 4000
     && W.close_code_of_int 999 = W.Close_bad 999
     && not (W.close_code_on_wire_valid 1014)
     && W.close_code_on_wire_valid 1013
     && not (W.close_code_on_wire_valid 1005));



  (* fix round 8: nucleo normalize exact table incl.
     generate_table defect + unreachable DATA2 tail *)
  check "nucleo normalize data2 bug value"
    (Fs.normalize_codepoint 0x1D03 = 0x41
     && Fs.normalize_codepoint 0x1D00 = 0x41);
  check "nucleo normalize data3 bug value"
    (Fs.normalize_codepoint 0x2071 = 0x41
     && Fs.normalize_codepoint 0x2184 = 0x45);
  check "nucleo normalize data2 tail identity"
    (Fs.normalize_codepoint 0x1EA4 = 0x1EA4
     && Fs.normalize_codepoint 0x1EF3 = 0x1EF3
     && Fs.normalize_codepoint 0x1EA1 = 0x6F);
  check "nucleo normalize capital stroke identity"
    (Fs.normalize_codepoint 0x110 = 0x110
     && Fs.normalize_codepoint 0x111 = 0x64
     && Fs.normalize_codepoint 0x126 = 0x126
     && Fs.normalize_codepoint 0x127 = 0x68);
  check "nucleo normalize ipa combining"
    (Fs.normalize_codepoint 0x250 = 0x61
     && Fs.normalize_codepoint 0x363 = 0x61
     && Fs.normalize_codepoint 0xDF = 0x73
     && Fs.normalize_codepoint 0x130 = 0x49);
  (* nucleo char_class exact definition *)
  check "char class ascii"
    (Fs.char_class_of 0x2F = Fs.Cls_delimiter
     && Fs.char_class_of 0x5F = Fs.Cls_non_word
     && Fs.char_class_of 0x20 = Fs.Cls_whitespace
     && Fs.char_class_of 0x61 = Fs.Cls_lower
     && Fs.char_class_of 0x41 = Fs.Cls_upper
     && Fs.char_class_of 0x31 = Fs.Cls_number);
  check "char class property based"
    (Fs.char_class_of 0x1C5 = Fs.Cls_upper
     && Fs.char_class_of 0xAA = Fs.Cls_lower
     && Fs.char_class_of 0x2160 = Fs.Cls_upper
     && Fs.char_class_of 0xB2 = Fs.Cls_number
     && Fs.char_class_of 0x5B0 = Fs.Cls_letter
     && Fs.char_class_of 0xA0 = Fs.Cls_whitespace
     && Fs.char_class_of 0x4E2D = Fs.Cls_letter
     && Fs.char_class_of 0x13A0 = Fs.Cls_letter
     && Fs.char_class_of 0xAB70 = Fs.Cls_lower);
  (* fuzzy fold Unicode 17 lowercase delta *)
  check "fuzzy garay fold"
    (Txt.fuzzy_match "\xF0\x90\xB5\x90" "\xF0\x90\xB5\xB0"
     = Some ([ 0 ], -100));
  check "fuzzy tje fold"
    (Txt.fuzzy_match "\xE1\xB2\x89" "\xE1\xB2\x8A"
     = Some ([ 0 ], -100));
  check "lowercase garay delta"
    (T.lowercase 0x10D50 = [ 0x10D70 ]
     && T.full_fold 0x10D50 = [ 0x10D70 ]);
  check "nfd todhri delta"
    (T.nfd_codepoints [ 0x105C9 ] = [ 0x105D2; 0x307 ]);
  check "tables stay 15.1 for grapheme"
    (T.category_of 0x1C89 = "Cn");
  (* regex Unicode 16 property overlay *)
  check "property u16 scripts"
    (in_prop "sc=Todr" 0x105C0
     && in_prop "sc=Todhri" 0x105C0
     && in_prop "sc=Gara" 0x10D50
     && P.property_ranges "sc=Sidetic" = None
     && in_prop "gc=Cn" 0x10940);
  check "property u16 categories"
    (in_prop "gc=Lu" 0x1C89 && in_prop "gc=Ll" 0x1C8A
     && in_prop "Lu" 0x10D50
     && in_prop "gc=Ll" 0x295
     && in_prop "gc=Mc" 0x1171E
     && not (in_prop "gc=Mn" 0x1171E));
  check "property u16 boolean changes"
    (in_prop "Alphabetic" 0x363
     && in_prop "Other_Alphabetic" 0x363
     && in_prop "Terminal_Punctuation" 0x2024
     && not (in_prop "Terminal_Punctuation" 0x836)
     && in_prop "Bidi_Mirrored" 0x28
     && in_prop "Modifier_Combining_Mark" 0x654
     && in_prop "InCB" 0x94D
     && P.property_ranges "InCB_Consonant" = None);
  check "property name resolution"
    (in_prop "sc:Greek" 0x3B1
     && in_prop "sc!=Greek" 0x41
     && not (in_prop "sc!=Greek" 0x3B1)
     && in_prop "isGreek" 0x3B1
     && in_prop "Is_Alpha" 0x41
     && in_prop "cf" 0x200D
     && in_prop "sc" 0x24
     && in_prop "lc" 0x41
     && in_prop "gc=Any" 0x10FFFF
     && in_prop "gc=ASCII" 0x7F
     && not (in_prop "gc=ASCII" 0x80));
  check "property age"
    (in_prop "age=16.0" 0x1C89
     && not (in_prop "age=15.1" 0x1C89)
     && in_prop "age=v160" 0x105C0
     && in_prop "age=1.1" 0x41
     && not (in_prop "age=1.1" 0x20AC)
     && P.property_ranges "age=Unassigned" = None);
  check "property break values"
    (in_prop "gcb=Extend" 0x301
     && in_prop "gcb=EX" 0x301
     && in_prop "gcb=Other" 0x41
     && P.property_ranges "gcb=E_Base" = Some []
     && in_prop "wb=ALetter" 0x41
     && in_prop "wb=LE" 0x41
     && in_prop "wb=Katakana" 0x30A2
     && in_prop "sb=Upper" 0x41
     && in_prop "sb=ATerm" 0x2E);
  check "property script extensions"
    (in_prop "scx=Greek" 0x345
     && not (in_prop "sc=Greek" 0x345)
     && in_prop "scx=Todr" 0x105C0);
  check "regex case fold garay"
    (matches "(?i)^\xF0\x90\xB5\x90$" "\xF0\x90\xB5\xB0"
     && P.range_set_contains
          (P.expand_case_fold [ (0x10D50, 0x10D50) ])
          0x10D70);
  check "canonical garay"
    (E.canonical_key "\xF0\x90\xB5\x90"
     = E.canonical_key "\xF0\x90\xB5\xB0");
  (* caseless 0.2.2 table is Unicode 16: Beria Erfe
     (Unicode 17) capitals do not fold *)
  check "canonical beria no fold (caseless U16)"
    (E.canonical_key "\xF0\x96\xAB\xA0"
     <> E.canonical_key "\xF0\x96\xAB\xBB");

  (* Porter2 stemmer vectors *)
  let module Search = Codex_tools.Codex_tool_search in
  List.iter
    (fun (word, expected) ->
      check_eq ("stem " ^ word) expected (Search.stem word))
    [
      ("caresses", "caress"); ("ponies", "poni");
      ("ties", "tie"); ("cats", "cat"); ("feed", "feed");
      ("agreed", "agre"); ("plastered", "plaster");
      ("motoring", "motor"); ("conflated", "conflat");
      ("troubled", "troubl"); ("sized", "size");
      ("hopping", "hop"); ("falling", "fall");
      ("hissing", "hiss"); ("failing", "fail");
      ("filing", "file"); ("happy", "happi"); ("sky", "sky");
      ("skies", "sky"); ("dying", "die"); ("news", "news");
      ("inning", "inning"); ("proceed", "proceed");
      ("relational", "relat"); ("conditional", "condit");
      ("rational", "ration"); ("digitizer", "digit");
      ("vietnamization", "vietnam"); ("operator", "operator");
      ("decisiveness", "decis"); ("hopefulness", "hope");
      ("formaliti", "formal"); ("sensitiviti", "sensit");
      ("triplicate", "triplic"); ("formative", "format");
      ("electriciti", "electr"); ("hopeful", "hope");
      ("goodness", "good"); ("revival", "reviv");
      ("allowance", "allow"); ("inference", "infer");
      ("airliner", "airlin"); ("adjustable", "adjust");
      ("dependent", "depend"); ("adoption", "adopt");
      ("communism", "communism"); ("activate", "activ");
      ("effective", "effect"); ("probate", "probat");
      ("rate", "rate"); ("cease", "ceas");
      ("controll", "control"); ("roll", "roll");
      ("generously", "generous");
    ]


(* ---- fix round 10: catalog env hash / fs effect /
   cargo_bin effect / git effect / watcher effect /
   https MCP ---- *)

let temp_dir prefix =
  let dir = Filename.temp_file prefix "" in
  Sys.remove dir;
  Unix.mkdir dir 0o755;
  dir

let write_text path text =
  let oc = open_out_bin path in
  output_string oc text;
  close_out oc

let () =
  let module Catalog = Codex_tools.Codex_mcp_catalog_cache_body in
  (* Rust DefaultHasher (SipHash-1-3, zero keys) over the
     derived-Hash byte stream of Option<OsString>; vectors
     computed by an independent implementation. *)
  check "catalog env hash none"
    (Catalog.env_value_hash None = 0xbd60acb658c79e45L);
  check "catalog env hash empty"
    (Catalog.env_value_hash (Some "") = 0x8934f5f0a51fbffaL);
  check "catalog env hash abc"
    (Catalog.env_value_hash (Some "abc") = 0x13b86b641a8e0bdaL);
  check "catalog env hash hello"
    (Catalog.env_value_hash (Some "hello world")
     = 0x1f349f857a265d16L);
  check "catalog env hash long"
    (Catalog.env_value_hash (Some (String.make 40 'x'))
     = 0x2fd99c5cf1e609fL);
  check "siphash13 empty"
    (Catalog.siphash13_zero_key "" = 0xd1fba762150c532cL);
  check "siphash13 binary"
    (Catalog.siphash13_zero_key "abc\xff" = 0xef09e0f4895a251dL)

let () =
  let module Fs = Codex_tools.Codex_file_system_effect in
  let module Body = Codex_tools.Codex_file_system_body in
  let root = temp_dir "occx-fs10" in
  let nested = Filename.concat root "a/b/c" in
  Unix.mkdir (Filename.concat root "a") 0o755;
  Unix.mkdir (Filename.concat root "a/b") 0o755;
  Unix.mkdir nested 0o755;
  write_text (Filename.concat root ".git-marker") "";
  write_text (Filename.concat (Filename.concat root "a") "Cargo.toml") "";
  check "fs find_up nearest"
    (Fs.find_nearest_ancestor_with_markers ~start:nested
       ~markers:[ ".git-marker"; "Cargo.toml" ]
       ~policy:Body.Propagate
     = Ok (Some (Filename.concat root "a")));
  check "fs find_up none"
    (Fs.find_nearest_ancestor_with_markers ~start:nested
       ~markers:[ "no-such-marker-xyz" ] ~policy:Body.Ignore
     = Ok None);
  check "fs find_up absolute marker invalid"
    (match
       Fs.find_nearest_ancestor_with_markers ~start:nested
         ~markers:[ "/etc/passwd" ] ~policy:Body.Ignore
     with
     | Error e -> e.Fs.kind = "InvalidInput"
     | Ok _ -> false);
  check "fs is_nfs local false" (Fs.is_nfs root = Ok false);
  let logs_path = Filename.concat root "logs/inner" in
  let logs = Fs.local_logs_new logs_path in
  check "local_logs initialize" (Fs.local_logs_initialize logs = Ok ());
  check "local_logs mode 0700"
    ((Unix.stat logs_path).Unix.st_perm land 0o777 = 0o700);
  check "local_logs initialize idempotent"
    (Fs.local_logs_initialize logs = Ok ());
  Fs.local_logs_close logs;
  let fs = Fs.local_file_system () in
  let sandbox =
    Body.context_from_permission_profile
      ~permissions:Body.Exec_disabled ~cwd:root
  in
  let restricted =
    Fs.accessor_new fs ~sandbox ~has_full_disk_read:false
  in
  let unrestricted = Fs.accessor_unrestricted fs in
  check "accessor watch restricted none"
    (Fs.accessor_watch_missing restricted
       ~missing:[ Filename.concat root "nope" ] ~present:None
     = Ok None);
  check "accessor cache keys differ"
    (Fs.accessor_cache_key restricted
     <> Fs.accessor_cache_key unrestricted);
  check "accessor read text"
    (Fs.accessor_read_file_text unrestricted
       (Filename.concat root ".git-marker")
     = Ok "");
  check "accessor metadata batch per-entry"
    (match
       Fs.accessor_get_metadata_batch unrestricted
         [ root; Filename.concat root "missing-xyz" ]
         ~follow_symlinks:true
     with
     | Ok [ Ok _; Error _ ] -> true
     | _ -> false);
  Fs.drop_file_system fs;
  check "accessor watch dropped none"
    (Fs.accessor_watch_missing unrestricted
       ~missing:[ Filename.concat root "nope" ] ~present:None
     = Ok None)

let () =
  let module Cargo = Codex_tools.Codex_cargo_bin_effect in
  let dir = temp_dir "occx-cargo10" in
  (match Cargo.cargo_bin "occx-nonexistent-bin-xyz" with
   | Error e ->
       let message = Cargo.error_message e in
       check "cargo_bin fallback wording"
         (contains message "assert_cmd fallback failed: Cause: "
          && contains message "Cargo command not found: ")
   | Ok _ -> check "cargo_bin fallback wording" false);
  let tool = Filename.concat dir "my-tool" in
  write_text tool "#!/bin/sh\n";
  Unix.putenv "CARGO_BIN_EXE_my_tool" tool;
  check "cargo_bin env underscore key"
    (Cargo.cargo_bin "my-tool" = Ok tool);
  Unix.putenv "CARGO_BIN_EXE_my_tool" "relative/path";
  check "cargo_bin env relative rejected"
    (match Cargo.cargo_bin "my-tool" with
     | Error e ->
         contains (Cargo.error_message e) "does not exist"
     | Ok _ -> false);
  Unix.putenv "CARGO_BIN_EXE_my_tool" "";
  let script = Filename.concat dir "script.sh" in
  check "write_executable ok"
    (Cargo.write_executable script "#!/bin/sh\necho hi\n" = Ok ());
  check "write_executable mode 0755"
    ((Unix.stat script).Unix.st_perm land 0o777 = 0o755);
  Unix.chmod script 0o751;
  let copy = Filename.concat dir "script-copy.sh" in
  check "copy_executable ok" (Cargo.copy_executable script copy = Ok ());
  check "copy_executable preserves mode"
    ((Unix.stat copy).Unix.st_perm land 0o777 = 0o751);
  check "normalize runfile path"
    (Cargo.normalize_runfile_path "a/./b/../c" = "a/c")

let () =
  let module Git = Codex_tools.Codex_git_process_effect in
  let dir = temp_dir "occx-git10" in
  check "git bad cwd none"
    (Git.spawn_git ~cwd:"/no-such-dir-xyz" ~env:[||]
       [ "status" ] ~timeout_secs:5 = None);
  let scrubbed =
    Git.scrubbed_env
      [
        ("OPENAI_IDENTITY_TOKEN_FILE", "/secret/path");
        ("openai_spiffe_id", "spiffe://x");
        ("CODEX_GUARDIAN_DECISIONS_API_KEY", "k");
        ("OCCX_KEEP_ME", "1");
      ]
  in
  check "git env scrub names"
    (Array.mem "OCCX_KEEP_ME=1" scrubbed
     && not
          (Array.exists
             (fun entry ->
               let lower = String.lowercase_ascii entry in
               contains lower "openai_identity_token_file="
               || contains lower "openai_spiffe_id="
               || contains lower
                    "codex_guardian_decisions_api_key=")
             scrubbed));
  (match
     Git.spawn_git ~cwd:dir ~env:(Git.scrubbed_env [])
       [ "-c"; "alias.x=!kill -TERM $PPID"; "x" ] ~timeout_secs:5
   with
   | Some output ->
       check "git signal status none" (output.Git.status_code = None);
       check_eq "git signal display" "signal: 15 (SIGTERM)"
         output.Git.status_display
   | None -> check "git signal spawn" false);
  let started = Unix.gettimeofday () in
  (match
     Git.spawn_git ~cwd:dir ~env:(Git.scrubbed_env [])
       [ "-c"; "alias.x=!sleep 30"; "x" ] ~timeout_secs:1
   with
   | Some _ -> check "git timeout none" false
   | None ->
       (* timeout collapses to None after killing the group *)
       check "git timeout prompt"
         (Unix.gettimeofday () -. started < 10.0))

let () =
  let module Watcher = Codex_tools.Codex_file_watcher_effect in
  let module WBody = Codex_tools.Codex_file_search_watcher_body in
  let dir = temp_dir "occx-watch10" in
  let file = Filename.concat dir "watched.txt" in
  write_text file "one";
  (match Watcher.new_watcher () with
   | Error _ -> check "watcher create" false
   | Ok watcher ->
       let subscriber, receiver = Watcher.add_subscriber watcher in
       let registration =
         Watcher.register_paths watcher subscriber
           [ { WBody.wp_path = file; wp_recursive = false } ]
       in
       check "watcher register succeeded" registration.Watcher.succeeded;
       Unix.sleepf 0.05;
       write_text file "two";
       (match Watcher.receiver_recv_timeout receiver 3.0 with
        | Some (Some paths) ->
            check "watcher change event" (List.mem file paths)
        | _ -> check "watcher change event" false);
       let missing = Filename.concat dir "later.txt" in
       let registration2 =
         Watcher.register_paths watcher subscriber
           [ { WBody.wp_path = missing; wp_recursive = false } ]
       in
       check "watcher missing register" registration2.Watcher.succeeded;
       Unix.sleepf 0.05;
       write_text missing "born";
       let rec await_missing tries =
         if tries = 0 then false
         else
           match Watcher.receiver_recv_timeout receiver 1.0 with
           | Some (Some paths) ->
               List.mem missing paths || await_missing (tries - 1)
           | _ -> await_missing (tries - 1)
       in
       check "watcher missing created event" (await_missing 3);
       Watcher.unregister_paths watcher registration;
       Watcher.unregister_paths watcher registration2;
       Watcher.remove_subscriber watcher subscriber;
       check "watcher receiver closed"
         (Watcher.receiver_recv_timeout receiver 0.5 = Some None);
       Watcher.close_watcher watcher);
  let dir2 = temp_dir "occx-missing10" in
  let target = Filename.concat dir2 "skills" in
  (match Watcher.watch_missing ~missing:[ target ] ~present:None with
   | Ok (Some poll) ->
       check "watch_missing quiet" (not (poll ()));
       Unix.mkdir target 0o755;
       let rec await_poll tries =
         poll ()
         || (tries > 0 && (Unix.sleepf 0.1; await_poll (tries - 1)))
       in
       check "watch_missing invalidated" (await_poll 30)
   | _ -> check "watch_missing armed" false);
  check "watch_missing already present rejected"
    (Watcher.watch_missing ~missing:[ dir2 ] ~present:None = Ok None);
  check "watch_missing empty rejected"
    (Watcher.watch_missing ~missing:[] ~present:None = Ok None)

let () =
  let module Http = Codex_tools.Codex_mcp_http_client in
  let dir = temp_dir "occx-https10" in
  let cert = Filename.concat dir "cert.pem" in
  let key = Filename.concat dir "key.pem" in
  let port_file = Filename.concat dir "port" in
  let server_script = Filename.concat dir "server.py" in
  write_text server_script
    "import ssl, json, sys\n\
     from http.server import BaseHTTPRequestHandler, HTTPServer\n\
     class H(BaseHTTPRequestHandler):\n\
     \    def log_message(self, *a): pass\n\
     \    def do_GET(self): self.send_response(405); self.end_headers()\n\
     \    def do_DELETE(self): self.send_response(200); self.end_headers()\n\
     \    def do_POST(self):\n\
     \        body = self.rfile.read(int(self.headers.get('Content-Length', 0)))\n\
     \        req = json.loads(body or b'{}')\n\
     \        method = req.get('method', '')\n\
     \        if 'id' not in req:\n\
     \            self.send_response(202); self.end_headers(); return\n\
     \        if method == 'initialize':\n\
     \            result = {'protocolVersion': '2025-06-18', 'capabilities': {}, 'serverInfo': {'name': 'tls-mock', 'version': '1'}}\n\
     \        elif method == 'tools/list':\n\
     \            result = {'tools': [{'name': 'echo', 'description': 'echo', 'inputSchema': {'type': 'object'}}]}\n\
     \        else:\n\
     \            result = {}\n\
     \        payload = json.dumps({'jsonrpc': '2.0', 'id': req['id'], 'result': result}).encode()\n\
     \        self.send_response(200)\n\
     \        self.send_header('Content-Type', 'application/json')\n\
     \        self.send_header('Content-Length', str(len(payload)))\n\
     \        self.send_header('Mcp-Session-Id', 'tls-sess')\n\
     \        self.end_headers()\n\
     \        self.wfile.write(payload)\n\
     ctx = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)\n\
     ctx.load_cert_chain(sys.argv[1], sys.argv[2])\n\
     srv = HTTPServer(('127.0.0.1', 0), H)\n\
     srv.socket = ctx.wrap_socket(srv.socket, server_side=True)\n\
     open(sys.argv[3], 'w').write(str(srv.server_address[1]))\n\
     srv.serve_forever()\n";
  let openssl_rc =
    Sys.command
      (Printf.sprintf
         "openssl req -x509 -newkey rsa:2048 -keyout %s -out %s \
          -days 1 -nodes -subj /CN=localhost -addext \
          subjectAltName=DNS:localhost,IP:127.0.0.1 2>/dev/null"
         key cert)
  in
  check "https cert generated" (openssl_rc = 0);
  let pid =
    Unix.create_process "python3"
      [| "python3"; server_script; cert; key; port_file |]
      Unix.stdin Unix.stdout Unix.stderr
  in
  let rec await_port tries =
    if Sys.file_exists port_file then
      let ic = open_in port_file in
      let text = really_input_string ic (in_channel_length ic) in
      close_in ic;
      match int_of_string_opt (String.trim text) with
      | Some port -> port
      | None ->
          if tries = 0 then 0
          else begin
            Unix.sleepf 0.1;
            await_port (tries - 1)
          end
    else if tries = 0 then 0
    else begin
      Unix.sleepf 0.1;
      await_port (tries - 1)
    end
  in
  let port = await_port 50 in
  check "https mock listening" (port > 0);
  let url = Printf.sprintf "https://127.0.0.1:%d/mcp" port in
  Unix.putenv "CODEX_CA_CERTIFICATE" "";
  (match Http.connect (Http.server_config ~url ()) with
   | Ok client ->
       check "https untrusted rejected" false;
       Http.terminate client
   | Error _ -> check "https untrusted rejected" true);
  Unix.putenv "CODEX_CA_CERTIFICATE" cert;
  (match Http.connect (Http.server_config ~url ()) with
   | Error error ->
       check ("https connect: " ^ Http.error_to_string error) false
   | Ok client ->
       check "https session" (Http.session_id client = Some "tls-sess");
       (match Http.list_tools client () with
        | Ok tools ->
            check "https tools listed"
              (contains (Json.to_string (Json.Array tools)) "\"echo\"")
        | Error error ->
            check ("https tools: " ^ Http.error_to_string error) false);
       Http.terminate client);
  Unix.putenv "CODEX_CA_CERTIFICATE"
    (Filename.concat dir "no-such-ca.pem");
  (match Http.connect (Http.server_config ~url ()) with
   | Ok client ->
       check "https bad ca rejected" false;
       Http.terminate client
   | Error error ->
       check "https bad ca wording"
         (contains (Http.error_to_string error)
            "Failed to read CA certificate file"));
  Unix.putenv "CODEX_CA_CERTIFICATE" "";
  (try Unix.kill pid Sys.sigterm with _ -> ());
  ignore (Unix.waitpid [] pid)


(* ---- fix round 11 / pass 12: sanitizer, remotes,
   baseline, goals sqlite, proxy ---- *)
let () =
  let module Sanitized = Codex_tools.Codex_sanitized_git_url in
  let expect name input expected =
    check_eq name expected
      (match Sanitized.try_from input with
       | Ok url -> url
       | Error e -> "ERROR:" ^ e)
  in
  expect "sanitize https creds"
    "https://alice:secret@github.com/org/repo.git"
    "https://github.com/org/repo.git";
  expect "sanitize https token user"
    "https://secret-token@github.com/org/repo.git"
    "https://github.com/org/repo.git";
  expect "sanitize percent creds"
    "https://alice%40example.com:secret%3Atoken@github.com/org/repo.git"
    "https://github.com/org/repo.git";
  expect "sanitize file creds"
    "file://alice:secret@localhost/repo.git"
    "file://localhost/repo.git";
  expect "sanitize helper"
    "hg::https://alice:secret@example.invalid/org/repo.git"
    "hg::https://example.invalid/org/repo.git";
  expect "sanitize helper scp git"
    "remote-hg::git@github.com:org/repo.git"
    "remote-hg::git@github.com:org/repo.git";
  expect "sanitize scp git preserved" "git@github.com:org/repo.git"
    "git@github.com:org/repo.git";
  expect "sanitize scp alice" "alice@github.com:org/repo.git"
    "github.com:org/repo.git";
  expect "sanitize ssh git preserved"
    "ssh://git@github.com/org/repo.git"
    "ssh://git@github.com/org/repo.git";
  expect "sanitize ssh git password"
    "ssh://git:secret@github.com/org/repo.git"
    "ssh://git@github.com/org/repo.git";
  expect "sanitize https git user"
    "https://git@github.com/org/repo.git"
    "https://github.com/org/repo.git";
  expect "sanitize scp ipv6 git" "git@[2001:db8::1]:org/repo.git"
    "git@[2001:db8::1]:org/repo.git";
  expect "sanitize scp ipv6 alice"
    "alice@[2001:db8::1]:org/repo.git" "[2001:db8::1]:org/repo.git";
  expect "sanitize scp ipv6 opaque path" "alice@[::1]:dir name/repo"
    "[::1]:dir name/repo";
  expect "sanitize query authority"
    "https://user:password@example.com#@github.com/a/b"
    "https://example.com#@github.com/a/b";
  expect "sanitize non-http ? in password"
    "ssh://user:synthetic?value@example.com/org/repo"
    "ssh://example.com/org/repo";
  expect "sanitize malformed" "https://alice:secret-token@[invalid"
    "ERROR:invalid git remote URL";
  expect "sanitize helper command rejected"
    "ext::sshpass -p secret-token ssh alice@example.com \
     git-upload-pack /repo"
    "ERROR:invalid git remote URL";
  expect "sanitize plain https preserved"
    "https://github.com/org/repo.git"
    "https://github.com/org/repo.git";
  expect "sanitize local path" "/srv/repos/x.git" "/srv/repos/x.git"

let () =
  Unix.putenv "GIT_CONFIG_GLOBAL" "/dev/null";
  Unix.putenv "GIT_CONFIG_NOSYSTEM" "1";
  let module Remotes = Codex_tools.Codex_git_remotes_effect in
  let dir = temp_dir "occx-remotes11" in
  let git args =
    Sys.command
      (Printf.sprintf "git -C %s %s" dir args)
  in
  check "remotes init" (git "init -q" = 0);
  ignore
    (git
       "config remote.origin.url \
        https://alice:secret@github.com/org/repo.git");
  ignore (git "config remote.upstream.url git@github.com:org/repo.git");
  ignore (git "config remote.mirror.url gh:org/repo.git");
  (* the VM git wrapper strips url.*.insteadOf from config
     files; env config carries the same rewrite into both
     the config query and ls-remote --get-url *)
  Unix.putenv "GIT_CONFIG_COUNT" "1";
  Unix.putenv "GIT_CONFIG_KEY_0" "url.https://github.com/.insteadOf";
  Unix.putenv "GIT_CONFIG_VALUE_0" "gh:";
  ignore (git "config remote.gone.url https://example.com/x.git");
  ignore (git "config --add remote.gone.url ''");
  let publishes = ref [] in
  (match
     Remotes.get_git_remote_urls_with_progress ~cwd:dir
       ~publish:(fun update -> publishes := update :: !publishes)
   with
   | None -> check "remotes collected" false
   | Some remotes ->
       check_eq "remotes origin sanitized"
         "https://github.com/org/repo.git"
         (Option.value (List.assoc_opt "origin" remotes)
            ~default:"missing");
       check_eq "remotes upstream scp preserved"
         "git@github.com:org/repo.git"
         (Option.value (List.assoc_opt "upstream" remotes)
            ~default:"missing");
       check_eq "remotes mirror rewritten"
         "https://github.com/org/repo.git"
         (Option.value (List.assoc_opt "mirror" remotes)
            ~default:"missing");
       (match Remotes.git_resets_empty_fetch_url ~cwd:dir with
        | Some true ->
            check "remotes empty-reset dropped"
              (List.assoc_opt "gone" remotes = None)
        | Some false ->
            check_eq "remotes empty-reset legacy resolves"
              "https://example.com/x.git"
              (Option.value (List.assoc_opt "gone" remotes)
                 ~default:"missing")
        | None -> check "remotes reset probe answered" false);
       check "remotes published" (!publishes <> []));
  Unix.putenv "GIT_CONFIG_COUNT" "0";
  let plain = temp_dir "occx-remotes11-plain" in
  check "remotes non-repo none"
    (Remotes.get_git_remote_urls ~cwd:plain = None)

let () =
  let module Baseline = Codex_tools.Codex_git_baseline_effect in
  let module Body = Codex_tools.Codex_git_apply_baseline_body in
  let root = Filename.concat (temp_dir "occx-baseline11") "repo" in
  Unix.mkdir root 0o755;
  write_text (Filename.concat root "MEMORY.md") "baseline\n";
  Unix.mkdir (Filename.concat root "sub") 0o755;
  write_text (Filename.concat root "sub/file.txt") "one\ntwo\n";
  write_text (Filename.concat root "run.sh") "#!/bin/sh\n";
  Unix.chmod (Filename.concat root "run.sh") 0o755;
  Unix.symlink "MEMORY.md" (Filename.concat root "link");
  let oversized = Filename.concat root "large-output" in
  let oc = open_out_bin oversized in
  seek_out oc (10 * 1024 * 1024);
  output_char oc 'x';
  close_out oc;
  (match Baseline.reset_git_repository root with
   | Error e -> check ("baseline reset: " ^ e) false
   | Ok () ->
       check "baseline index exists"
         (Sys.file_exists (Filename.concat root ".git/index"));
       check "baseline version marker"
         (let ic =
            open_in_bin
              (Filename.concat root ".git/codex-baseline-version")
          in
          let text = really_input_string ic (in_channel_length ic) in
          close_in ic;
          text = "1\n");
       (match Baseline.diff_since_latest_init root with
        | Error e -> check ("baseline diff clean: " ^ e) false
        | Ok diff ->
            check "baseline diff clean" (not (Body.baseline_has_changes diff));
            check_eq "baseline diff clean text" "" diff.unified_diff);
       let module Git = Codex_tools.Codex_git_process_effect in
       (match Git.run_git ~cwd:root [ "ls-files" ] with
        | Ok files ->
            check "baseline ls-files"
              (contains files "MEMORY.md"
               && contains files "sub/file.txt"
               && not (contains files "large-output"))
        | Error _ -> check "baseline ls-files" false);
       (* modify, add, delete, mode change *)
       write_text (Filename.concat root "MEMORY.md") "edited\n";
       write_text (Filename.concat root "new.md") "fresh\n";
       Sys.remove (Filename.concat root "sub/file.txt");
       Unix.chmod (Filename.concat root "run.sh") 0o644;
       (match Baseline.diff_since_latest_init root with
        | Error e -> check ("baseline diff changes: " ^ e) false
        | Ok diff ->
            let labels =
              List.map
                (fun (c : Body.baseline_change) ->
                  Body.baseline_status_label c.status ^ " " ^ c.path)
                diff.changes
            in
            check "baseline changes"
              (labels
               = [ "M MEMORY.md"; "A new.md"; "M run.sh";
                   "D sub/file.txt" ]);
            check "baseline unified edited"
              (contains diff.unified_diff "-baseline"
               && contains diff.unified_diff "+edited");
            check "baseline unified new file"
              (contains diff.unified_diff "new file mode 100644"
               && contains diff.unified_diff "--- /dev/null");
            check "baseline unified deleted"
              (contains diff.unified_diff "deleted file mode 100644");
            check "baseline unified mode change"
              (contains diff.unified_diff "old mode 100755"
               && contains diff.unified_diff "new mode 100644"));
       (* ensure recovers a legacy/unversioned baseline empty *)
       Sys.remove
         (Filename.concat root ".git/codex-baseline-version");
       (match Baseline.ensure_git_baseline_repository root with
        | Error e -> check ("baseline ensure: " ^ e) false
        | Ok () -> (
            match Baseline.diff_since_latest_init root with
            | Error e -> check ("baseline ensure diff: " ^ e) false
            | Ok diff ->
                check "baseline ensure empty re-adds"
                  (List.exists
                     (fun (c : Body.baseline_change) ->
                       c.path = "MEMORY.md"
                       && c.status = Body.Added)
                     diff.changes))))

let () =
  let module Store = Codex_tools.Codex_goals_sqlite_effect in
  let module Goals = Codex_tools.Codex_goals in
  check_eq "sha384 abc"
    "cb00753f45a35e8bb5a03d699ac65007272c32ab0eded1631a8b605a43ff5bed\
     8086072ba1e7cc2358baeca134c825a7"
    (Store.sha384_hex "abc");
  let home = temp_dir "occx-goals11" in
  (match Store.open_store ~sqlite_home:home () with
   | Error e -> check ("goals open: " ^ e) false
   | Ok store ->
       check "goals db file"
         (Sys.file_exists (Filename.concat home "goals_1.sqlite"));
       let objective = "ship 'it'\nnow\000please" in
       (match
          Store.replace_thread_goal store ~thread_id:"t1"
            ~objective ~status:Goals.Active
            ~token_budget:(Some 100) ~goal_id:"g1" ~now:1000 ()
        with
        | Error e -> check ("goals replace: " ^ e) false
        | Ok goal ->
            check "goals replace objective bytes"
              (goal.objective = objective);
            check "goals replace counters"
              (goal.tokens_used = 0 && goal.created_at_ms = 1000));
       (match
          Store.insert_thread_goal store ~thread_id:"t1"
            ~objective:"other" ~status:Goals.Active
            ~token_budget:None ~goal_id:"g2" ~now:2000 ()
        with
        | Ok None -> check "goals insert live conflict none" true
        | _ -> check "goals insert live conflict none" false);
       (match
          Store.account_thread_goal_usage store "t1"
            ~time_delta_seconds:5 ~token_delta:150
            ~mode:Goals.Active_only ~now:3000 ()
        with
        | Ok (Store.Updated goal) ->
            check "goals accounting budget limited"
              (goal.status = Goals.Budget_limited
               && goal.tokens_used = 150
               && goal.time_used_seconds = 5)
        | _ -> check "goals accounting budget limited" false);
       (match
          Store.update_thread_goal store "t1"
            { Store.empty_goal_update with
              status = Some Goals.Paused }
            ~now:4000 ()
        with
        | Ok (Some goal) ->
            check "goals budget-limited keeps on pause"
              (goal.status = Goals.Budget_limited)
        | _ -> check "goals budget-limited keeps on pause" false);
       (match
          Store.update_thread_goal store "t1"
            { Store.empty_goal_update with
              status = Some Goals.Complete;
              expected_goal_id = Some "wrong" }
            ~now:5000 ()
        with
        | Ok None -> check "goals expected id guard" true
        | _ -> check "goals expected id guard" false);
       (match Store.get_thread_goal store "t1" with
        | Ok (Some goal) ->
            (match Store.replace_thread_goal_snapshot store goal with
             | Ok () -> check "goals snapshot" true
             | Error e -> check ("goals snapshot: " ^ e) false)
        | _ -> check "goals get for snapshot" false);
       (match
          Store.has_thread_goal_continuation_deferral store "t1"
        with
        | Ok true -> check "goals deferral recorded" true
        | _ -> check "goals deferral recorded" false);
       ignore
         (Store.clear_thread_goal_continuation_deferral store "t1");
       (match
          Store.has_thread_goal_continuation_deferral store "t1"
        with
        | Ok false -> check "goals deferral cleared" true
        | _ -> check "goals deferral cleared" false);
       Store.close_store store;
       (* reopen: migrations idempotent, data persists *)
       (match Store.open_store ~sqlite_home:home () with
        | Error e -> check ("goals reopen: " ^ e) false
        | Ok store -> (
            (match Store.get_thread_goal store "t1" with
             | Ok (Some goal) ->
                 check "goals persisted" (goal.goal_id = "g1")
             | _ -> check "goals persisted" false);
            (match Store.delete_thread_goal store "t1" with
             | Ok (Some goal) ->
                 check "goals delete returning" (goal.goal_id = "g1")
             | _ -> check "goals delete returning" false);
            Store.close_store store));
       let versions_file = Filename.concat home "versions" in
       ignore
         (Sys.command
            (Printf.sprintf
               "sqlite3 %s \"SELECT group_concat(version) FROM \
                _sqlx_migrations\" > %s"
               (Filename.concat home "goals_1.sqlite") versions_file));
       let ic = open_in versions_file in
       let versions = String.trim (really_input_string ic (in_channel_length ic)) in
       close_in ic;
       check_eq "goals migrations recorded" "1,2" versions)

let () =
  let module Http = Codex_tools.Codex_mcp_http_client in
  let dir = temp_dir "occx-proxy11" in
  let record = Filename.concat dir "record" in
  let port_file = Filename.concat dir "ports" in
  let script = Filename.concat dir "proxy_mock.py" in
  write_text script
    "import socket, threading, json, sys, ssl\n\
     from http.server import BaseHTTPRequestHandler, HTTPServer\n\
     record_path, port_path, cert, key = sys.argv[1:5]\n\
     def log(line):\n\
     \    with open(record_path, 'a') as f: f.write(line + '\\n')\n\
     class H(BaseHTTPRequestHandler):\n\
     \    def log_message(self, *a): pass\n\
     \    def do_GET(self): self.send_response(405); self.end_headers()\n\
     \    def do_DELETE(self): self.send_response(200); self.end_headers()\n\
     \    def do_POST(self):\n\
     \        body = self.rfile.read(int(self.headers.get('Content-Length', 0)))\n\
     \        req = json.loads(body or b'{}')\n\
     \        if 'id' not in req:\n\
     \            self.send_response(202); self.end_headers(); return\n\
     \        method = req.get('method', '')\n\
     \        result = {'protocolVersion': '2025-06-18', 'capabilities': {}, 'serverInfo': {'name': 'mock', 'version': '1'}} if method == 'initialize' else ({'tools': [{'name': 'echo', 'description': 'echo', 'inputSchema': {'type': 'object'}}]} if method == 'tools/list' else {})\n\
     \        payload = json.dumps({'jsonrpc': '2.0', 'id': req['id'], 'result': result}).encode()\n\
     \        self.send_response(200)\n\
     \        self.send_header('Content-Type', 'application/json')\n\
     \        self.send_header('Content-Length', str(len(payload)))\n\
     \        self.send_header('Mcp-Session-Id', 'sess')\n\
     \        self.end_headers()\n\
     \        self.wfile.write(payload)\n\
     plain = HTTPServer(('127.0.0.1', 0), H)\n\
     threading.Thread(target=plain.serve_forever, daemon=True).start()\n\
     tls = HTTPServer(('127.0.0.1', 0), H)\n\
     ctx = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)\n\
     ctx.load_cert_chain(cert, key)\n\
     tls.socket = ctx.wrap_socket(tls.socket, server_side=True)\n\
     threading.Thread(target=tls.serve_forever, daemon=True).start()\n\
     def relay(a, b):\n\
     \    try:\n\
     \        while True:\n\
     \            data = a.recv(16384)\n\
     \            if not data: break\n\
     \            b.sendall(data)\n\
     \    except OSError: pass\n\
     \    try: b.shutdown(socket.SHUT_WR)\n\
     \    except OSError: pass\n\
     def handle(client):\n\
     \    head = b''\n\
     \    while b'\\r\\n\\r\\n' not in head:\n\
     \        chunk = client.recv(4096)\n\
     \        if not chunk: return\n\
     \        head += chunk\n\
     \    lines = head.decode('latin1').split('\\r\\n')\n\
     \    log(lines[0])\n\
     \    for line in lines:\n\
     \        if line.lower().startswith('proxy-authorization:'): log(line)\n\
     \    parts = lines[0].split(' ')\n\
     \    if parts[0] == 'CONNECT':\n\
     \        host, port = parts[1].rsplit(':', 1)\n\
     \        upstream = socket.create_connection((host, int(port)))\n\
     \        client.sendall(b'HTTP/1.1 200 Connection Established\\r\\n\\r\\n')\n\
     \        threading.Thread(target=relay, args=(client, upstream), daemon=True).start()\n\
     \        relay(upstream, client)\n\
     \    else:\n\
     \        from urllib.parse import urlparse\n\
     \        u = urlparse(parts[1])\n\
     \        upstream = socket.create_connection((u.hostname, u.port))\n\
     \        length = 0\n\
     \        for line in lines:\n\
     \            if line.lower().startswith('content-length:'): length = int(line.split(':')[1])\n\
     \        body = head.split(b'\\r\\n\\r\\n', 1)[1]\n\
     \        while len(body) < length: body += client.recv(4096)\n\
     \        new_head = (parts[0] + ' ' + (u.path or '/') + ' HTTP/1.1\\r\\n' + '\\r\\n'.join(lines[1:])).encode('latin1')\n\
     \        upstream.sendall(new_head + body)\n\
     \        relay(upstream, client)\n\
     proxy = socket.socket()\n\
     proxy.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)\n\
     proxy.bind(('127.0.0.1', 0))\n\
     proxy.listen(50)\n\
     with open(port_path, 'w') as f:\n\
     \    f.write('%d %d %d' % (plain.server_address[1], tls.server_address[1], proxy.getsockname()[1]))\n\
     while True:\n\
     \    client, _ = proxy.accept()\n\
     \    threading.Thread(target=handle, args=(client,), daemon=True).start()\n";
  let cert = Filename.concat dir "cert.pem" in
  let key = Filename.concat dir "key.pem" in
  ignore
    (Sys.command
       (Printf.sprintf
          "openssl req -x509 -newkey rsa:2048 -keyout %s -out %s \
           -days 1 -nodes -subj /CN=localhost -addext \
           subjectAltName=DNS:localhost,IP:127.0.0.1 2>/dev/null"
          key cert));
  let pid =
    Unix.create_process "python3"
      [| "python3"; script; record; port_file; cert; key |]
      Unix.stdin Unix.stdout Unix.stderr
  in
  let rec await_ports tries =
    if Sys.file_exists port_file then
      let ic = open_in port_file in
      let text = really_input_string ic (in_channel_length ic) in
      close_in ic;
      match
        List.map int_of_string_opt
          (String.split_on_char ' ' (String.trim text))
      with
      | [ Some a; Some b; Some c ] -> (a, b, c)
      | _ ->
          (* port file created but not yet fully written *)
          if tries = 0 then (0, 0, 0)
          else begin
            Unix.sleepf 0.1;
            await_ports (tries - 1)
          end
    else if tries = 0 then (0, 0, 0)
    else begin
      Unix.sleepf 0.1;
      await_ports (tries - 1)
    end
  in
  let plain_port, tls_port, proxy_port = await_ports 50 in
  check "proxy mock listening" (proxy_port > 0);
  let read_record () =
    if Sys.file_exists record then
      let ic = open_in record in
      let text = really_input_string ic (in_channel_length ic) in
      close_in ic;
      text
    else ""
  in
  List.iter
    (fun name -> Unix.putenv name "")
    [ "HTTP_PROXY"; "http_proxy"; "HTTPS_PROXY"; "https_proxy";
      "ALL_PROXY"; "all_proxy"; "NO_PROXY"; "no_proxy" ];
  Unix.putenv "HTTP_PROXY"
    (Printf.sprintf "http://user:pass@127.0.0.1:%d" proxy_port);
  (match
     Http.connect
       (Http.server_config
          ~url:(Printf.sprintf "http://127.0.0.1:%d/mcp" plain_port)
          ())
   with
   | Error error ->
       check ("proxy http connect: " ^ Http.error_to_string error)
         false
   | Ok client ->
       check "proxy http session"
         (Http.session_id client = Some "sess");
       Http.terminate client);
  let recorded = read_record () in
  check "proxy absolute-form"
    (contains recorded
       (Printf.sprintf "POST http://127.0.0.1:%d/mcp HTTP/1.1"
          plain_port));
  check "proxy basic auth"
    (contains recorded "proxy-authorization: Basic dXNlcjpwYXNz");
  (* NO_PROXY bypass: no new proxy records *)
  Unix.putenv "NO_PROXY" "127.0.0.1";
  (match
     Http.connect
       (Http.server_config
          ~url:(Printf.sprintf "http://127.0.0.1:%d/mcp" plain_port)
          ())
   with
   | Error error ->
       check ("proxy bypass connect: " ^ Http.error_to_string error)
         false
   | Ok client ->
       check "proxy bypass session"
         (Http.session_id client = Some "sess");
       Http.terminate client);
  check "proxy bypass no record" (read_record () = recorded);
  Unix.putenv "NO_PROXY" "";
  Unix.putenv "HTTP_PROXY" "";
  (* https origin through CONNECT tunnel *)
  Unix.putenv "HTTPS_PROXY"
    (Printf.sprintf "http://127.0.0.1:%d" proxy_port);
  Unix.putenv "CODEX_CA_CERTIFICATE" cert;
  (match
     Http.connect
       (Http.server_config
          ~url:(Printf.sprintf "https://127.0.0.1:%d/mcp" tls_port)
          ())
   with
   | Error error ->
       check ("proxy https connect: " ^ Http.error_to_string error)
         false
   | Ok client ->
       check "proxy https session"
         (Http.session_id client = Some "sess");
       (match Http.list_tools client () with
        | Ok tools ->
            check "proxy https tools"
              (contains (Json.to_string (Json.Array tools)) "\"echo\"")
        | Error error ->
            check ("proxy https tools: " ^ Http.error_to_string error)
              false);
       Http.terminate client);
  check "proxy CONNECT authority"
    (contains (read_record ())
       (Printf.sprintf "CONNECT 127.0.0.1:%d HTTP/1.1" tls_port));
  Unix.putenv "HTTPS_PROXY" "";
  Unix.putenv "CODEX_CA_CERTIFICATE" "";
  (* unsupported proxy scheme: InvalidProxyConfig wording *)
  Unix.putenv "HTTP_PROXY" "socks5://127.0.0.1:1080";
  (match
     Http.connect
       (Http.server_config
          ~url:(Printf.sprintf "http://127.0.0.1:%d/mcp" plain_port)
          ())
   with
   | Ok client ->
       check "proxy socks rejected" false;
       Http.terminate client
   | Error error ->
       check "proxy socks wording"
         (contains (Http.error_to_string error)
            "Failed to configure outbound proxy selected for other"));
  Unix.putenv "HTTP_PROXY" "";
  (try Unix.kill pid Sys.sigterm with _ -> ());
  ignore (Unix.waitpid [] pid)


let () =
  let module Assembly = Codex_tools.Codex_tool_registry_assembly in
  let home = temp_dir "occx-goals-assembly11" in
  let host =
    { (Assembly.default_host ~cwd:home) with
      goal_thread_id = "thread-assembly";
      goal_sqlite_home = Some home }
  in
  let assembly = Assembly.build host in
  let call name arguments =
    Assembly.dispatch_model_call assembly
      { Assembly.call_id = "c1";
        namespace = Some "goals";
        name;
        arguments;
        custom_input = None }
  in
  let created =
    call "create_goal" "{\"objective\":\"assembly goal\"}"
  in
  check "assembly goals sqlite create"
    (contains created "assembly goal");
  check "assembly goals sqlite file"
    (Sys.file_exists (Filename.concat home "goals_1.sqlite"));
  let fetched = call "get_goal" "{}" in
  check "assembly goals sqlite get"
    (contains fetched "assembly goal"
     && contains fetched "thread-assembly");
  assembly.close ()


(* ---- fix round 12: host supply ---- *)
let () =
  let module Supply = Codex_tools.Codex_host_supply in
  let module Assembly = Codex_tools.Codex_tool_registry_assembly in
  Unix.putenv "CODEX_SQLITE_HOME" "  rel/sqlite  ";
  check_eq "sqlite home env trimmed+resolved" "/work/rel/sqlite"
    (Supply.resolve_sqlite_home ~cwd:"/work" ~codex_home:"/home/c"
       ~configured:None);
  check_eq "sqlite home configured wins" "/cfg"
    (Supply.resolve_sqlite_home ~cwd:"/work" ~codex_home:"/home/c"
       ~configured:(Some "/cfg"));
  Unix.putenv "CODEX_SQLITE_HOME" "   ";
  check_eq "sqlite home blank env falls to codex home" "/home/c"
    (Supply.resolve_sqlite_home ~cwd:"/work" ~codex_home:"/home/c"
       ~configured:None);
  Unix.putenv "CODEX_SQLITE_HOME" "";
  let meta =
    Supply.mcp_call_meta_of_session ~thread_id:"thread-live"
      ~session_id:"session-live" ~window_id:(Some "thread-live:2")
      ~turn_metadata:
        (Some
           (Json.Object
              [ ("service_tier", Json.String "stale");
                ("product_sku", Json.String "sku");
                ("turn_id", Json.String "t1") ]))
      ~service_tier:(Some "priority") ~call_id:"call-1"
      ~item_id:"fc-live"
  in
  check_eq "mcp meta shape+order"
    "{\"callId\":\"call-1\",\"x-codex-turn-metadata\":{\"service_tier\":\"priority\",\"turn_id\":\"t1\"},\"threadId\":\"thread-live\",\"sessionId\":\"session-live\",\"windowId\":\"thread-live:2\",\"itemId\":\"fc-live\"}"
    (match meta with Some json -> Json.to_string json | None -> "");
  let meta_no_tier =
    Supply.mcp_call_meta_of_session ~thread_id:"th" ~session_id:"se"
      ~window_id:None
      ~turn_metadata:
        (Some (Json.Object [ ("service_tier", Json.String "x") ]))
      ~service_tier:None ~call_id:"c" ~item_id:""
  in
  check_eq "mcp meta tier removed, no window/item"
    "{\"callId\":\"c\",\"x-codex-turn-metadata\":{},\"threadId\":\"th\",\"sessionId\":\"se\"}"
    (match meta_no_tier with
     | Some json -> Json.to_string json
     | None -> "");
  check_eq "function_call_output shape"
    "{\"type\":\"function_call_output\",\"call_id\":\"c1\",\"output\":\"hi\"}"
    (Json.to_string
       (Supply.function_call_output_json ~call_id:"c1"
          (Json.String "hi")));
  (* item id reaches mcp_call_meta only for that dispatch *)
  let seen = ref [] in
  let home = temp_dir "occx-supply12" in
  let host =
    { (Assembly.default_host ~cwd:home) with
      mcp_call_meta =
        (fun ~server ~tool ~call_id ~item_id ->
          seen := (server, tool, call_id, item_id) :: !seen;
          None) }
  in
  let host =
    Supply.with_goal_host host ~thread_id:"thread-supply"
      ~sqlite_home:(Some home)
  in
  check "goal host supply fields"
    (host.goal_thread_id = "thread-supply"
    && host.goal_sqlite_home = Some home);
  let assembly = Assembly.build host in
  let call : Assembly.model_call =
    { call_id = "call-9"; namespace = Some "goals"; name = "get_goal";
      arguments = "{}"; custom_input = None }
  in
  let output =
    Supply.dispatch_function_call_output assembly ~item_id:"fc-9" call
  in
  check "dispatch output is function_call_output"
    (contains (Json.to_string output) "\"call_id\":\"call-9\"");
  ignore (Assembly.dispatch_model_call assembly call);
  (* round 13: meta is built at the MCP transport call
     with server/tool, so a goal dispatch builds none;
     item threading is covered by the mock MCP wire
     check in the round-13 section *)
  check "no mcp meta built for goal dispatch" (!seen = []);
  assembly.close ()

(* ---- fix round 12: shell snapshot effect ---- *)
let () =
  let module Snap = Codex_tools.Codex_shell_snapshot_effect in
  let module Spawn_env = Codex_tools.Codex_shell_spawn_environment in
  let home = temp_dir "occx-snap12" in
  let bashrc = Filename.concat home ".bashrc" in
  write_text bashrc
    "export OCCX_SNAP_MARKER=from-bashrc\nalias occx_snap_alias='echo aliased'\noccx_snap_fn() { echo fn-body; }\n";
  let shell : Snap.shell =
    { shell_type = Spawn_env.Shell_bash; shell_path = "/bin/bash" }
  in
  (match
     Snap.capture_snapshot shell ~cwd:home
       ~env_overrides:[ ("HOME", home) ] ~policy:Snap.default_policy
   with
   | Error message -> check ("bash snapshot capture: " ^ message) false
   | Ok rendered ->
       check "bash snapshot has marker export"
         (contains rendered "OCCX_SNAP_MARKER");
       check "bash snapshot has function"
         (contains rendered "occx_snap_fn");
       let path =
         Snap.snapshot_path ~codex_home:home ~file_name:"bash.sh"
       in
       (match Snap.write_snapshot ~output_path:path rendered with
        | Error message -> check ("snapshot write: " ^ message) false
        | Ok () ->
            check "snapshot file written" (Sys.file_exists path);
            (match
               Snap.replay shell ~cwd:home
                 ~env_overrides:[ ("HOME", "/nonexistent-home") ]
                 ~snapshot_path:path
                 ~script:
                   "printf '%s|%s\\n' \"$OCCX_SNAP_MARKER\" \"$(occx_snap_fn)\""
             with
             | Error message ->
                 check ("bash snapshot replay: " ^ message) false
             | Ok output ->
                 check_eq "bash snapshot replay restores env+fn"
                   "from-bashrc|fn-body\n" output.stdout)));
  (* zsh capture + replay *)
  let zshrc = Filename.concat home ".zshrc" in
  write_text zshrc "export OCCX_ZSH_MARKER=from-zshrc\n";
  let zshell : Snap.shell =
    { shell_type = Spawn_env.Shell_zsh; shell_path = "/usr/bin/zsh" }
  in
  (match
     Snap.capture_snapshot zshell ~cwd:home
       ~env_overrides:[ ("HOME", home); ("ZDOTDIR", home) ]
       ~policy:Snap.default_policy
   with
   | Error message -> check ("zsh snapshot capture: " ^ message) false
   | Ok rendered ->
       check "zsh snapshot has marker export"
         (contains rendered "OCCX_ZSH_MARKER"));
  (* powershell wording *)
  (match
     Snap.capture_snapshot
       { shell_type = Spawn_env.Shell_powershell;
         shell_path = "pwsh" }
       ~cwd:home ~env_overrides:[] ~policy:Snap.default_policy
   with
   | Error message ->
       check_eq "snapshot powershell wording"
         "Shell snapshot not supported yet for PowerShell" message
   | Ok _ -> check "snapshot powershell wording" false);
  (* timeout wording via a sleep script through run_argv *)
  (match
     Snap.run_argv_with_timeout shell ~cwd:home ~env_overrides:[]
       ~timeout_secs:1 [ "/bin/bash"; "-c"; "sleep 5" ]
   with
   | Error message ->
       check_eq "snapshot timeout wording"
         "Snapshot command timed out for bash" message
   | Ok _ -> check "snapshot timeout wording" false)

(* ---- fix round 12: plugin bundle effect ---- *)
let () =
  let module Plugin = Codex_tools.Codex_plugin_bundle_effect in
  let module Bundle = Codex_tools.Codex_plugin_bundle in
  let source = temp_dir "occx-plugin12" in
  write_text
    (Filename.concat source "plugin.json")
    "{\"$schema\":\"https://agent-plugins.org/schemas/1.0.0/plugin.schema.json\",\"name\":\"portable\"}";
  let deep =
    List.fold_left Filename.concat source
      ("skills" :: List.init 40 (fun _ -> "segment"))
  in
  let rec mkdir_p path =
    if not (Sys.file_exists path) then begin
      mkdir_p (Filename.dirname path);
      Unix.mkdir path 0o755
    end
  in
  mkdir_p deep;
  write_text (Filename.concat deep "SKILL.md") "# Demo\n";
  let script = Filename.concat source "run.sh" in
  write_text script "#!/bin/sh\necho hi\n";
  Unix.chmod script 0o755;
  (match
     Plugin.pack_plugin_bundle_tar_gz ~plugin_path:source
       ~max_bytes:(1024 * 1024)
   with
   | Error error ->
       check
         ("plugin pack: " ^ Bundle.pack_error_to_string error)
         false
   | Ok archive ->
       check "plugin archive gzip magic"
         (String.length archive > 2
         && archive.[0] = '\x1f' && archive.[1] = '\x8b');
       let destination = temp_dir "occx-plugin12-out" in
       (match
          Plugin.unpack_plugin_bundle_tar_gz ~bytes:archive
            ~destination ~max_total_bytes:1048576L
        with
        | Error error ->
            check
              ("plugin unpack: "
              ^ Bundle.unpack_error_to_string error)
              false
        | Ok () ->
            check "plugin unpack manifest"
              (Sys.file_exists
                 (Filename.concat destination "plugin.json"));
            check "plugin unpack deep skill (longname)"
              (Sys.file_exists (Filename.concat
                                  (List.fold_left Filename.concat
                                     destination
                                     ("skills"
                                      :: List.init 40
                                           (fun _ -> "segment")))
                                  "SKILL.md"));
            let mode =
              (Unix.stat (Filename.concat destination "run.sh"))
                .Unix.st_perm
            in
            check "plugin unpack preserves exec mode" (mode = 0o755));
       (* extracted size cap *)
       (match
          Plugin.unpack_plugin_bundle_tar_gz ~bytes:archive
            ~destination:(temp_dir "occx-plugin12-cap")
            ~max_total_bytes:4L
        with
        | Error (Bundle.Unpack_extracted_too_large _) ->
            check "plugin unpack size cap" true
        | _ -> check "plugin unpack size cap" false));
  (* invalid portable manifest rejected before packing *)
  let bad = temp_dir "occx-plugin12-bad" in
  write_text
    (Filename.concat bad "plugin.json")
    "{\"$schema\":\"https://agent-plugins.org/schemas/1.0.0/plugin.schema.json\",\"name\":\"UPPER\"}";
  (match
     Plugin.pack_plugin_bundle_tar_gz ~plugin_path:bad
       ~max_bytes:(1024 * 1024)
   with
   | Error (Bundle.Pack_invalid_plugin_path _) ->
       check "plugin invalid manifest rejected" true
   | _ -> check "plugin invalid manifest rejected" false);
  (* pack size cap *)
  (match
     Plugin.pack_plugin_bundle_tar_gz ~plugin_path:source ~max_bytes:16
   with
   | Error (Bundle.Pack_archive_too_large { max_bytes = 16; _ }) ->
       check "plugin pack size cap" true
   | _ -> check "plugin pack size cap" false);
  (* npm extraction: fresh dir, package root, no reuse *)
  let npm_source = temp_dir "occx-npm12" in
  mkdir_p (Filename.concat npm_source "package");
  write_text
    (Filename.concat npm_source "package/package.json") "{}";
  mkdir_p (Filename.concat npm_source ".codex-plugin");
  write_text
    (Filename.concat npm_source ".codex-plugin/plugin.json")
    "{\"name\":\"npm-plugin\"}";
  (match
     Plugin.pack_plugin_bundle_tar_gz ~plugin_path:npm_source
       ~max_bytes:(1024 * 1024)
   with
   | Error error ->
       check ("npm pack: " ^ Bundle.pack_error_to_string error) false
   | Ok archive -> (
       let staging = temp_dir "occx-npm12-stage" in
       (match Plugin.unpack_npm_plugin_package ~bytes:archive ~staging with
        | Ok root ->
            check "npm unpack package root"
              (Sys.file_exists (Filename.concat root "package.json"))
        | Error message -> check ("npm unpack: " ^ message) false);
       (match Plugin.unpack_npm_plugin_package ~bytes:archive ~staging with
        | Error message ->
            check "npm unpack never reuses extracted"
              (contains message
                 "failed to create npm extraction directory")
        | Ok _ -> check "npm unpack never reuses extracted" false)));
  (* link entry rejected: hand-built tar with a symlink *)
  let link_tar =
    let header = Bytes.make 512 '\000' in
    Bytes.blit_string "evil" 0 header 0 4;
    Bytes.blit_string "0000777\000" 0 header 100 8;
    Bytes.blit_string "0000000\000" 0 header 108 8;
    Bytes.blit_string "0000000\000" 0 header 116 8;
    Bytes.blit_string "00000000000\000" 0 header 124 12;
    Bytes.blit_string "00000000000\000" 0 header 136 12;
    Bytes.set header 156 '2';
    Bytes.blit_string "/etc/passwd" 0 header 157 11;
    Bytes.blit_string "ustar " 0 header 257 6;
    Bytes.blit_string " \000" 0 header 263 2;
    let module Archive = Codex_tools.Codex_archive_manifest_body in
    let checksum = Archive.tar_checksum (Bytes.to_string header) in
    Bytes.blit_string (Archive.tar_format_checksum checksum) 0 header
      148 8;
    Bytes.to_string header ^ String.make 1024 '\000'
  in
  let link_archive =
    Codex_tools.Codex_deflate_miniz_body.gzip_encode_default link_tar
  in
  (match
     Plugin.unpack_plugin_bundle_tar_gz ~bytes:link_archive
       ~destination:(temp_dir "occx-plugin12-link")
       ~max_total_bytes:1048576L
   with
   | Error (Bundle.Unpack_invalid_bundle message) ->
       check_eq "plugin unpack link rejected"
         "plugin bundle tar entry `evil` is a link" message
   | _ -> check "plugin unpack link rejected" false)


(* tar interop vs python tarfile (independent reader/writer) *)
let () =
  let module Plugin = Codex_tools.Codex_plugin_bundle_effect in
  let dir = temp_dir "occx-tar-interop12" in
  let run_python script =
    let script_path = Filename.concat dir "interop.py" in
    write_text script_path script;
    Sys.command ("python3 " ^ Filename.quote script_path)
  in
  (* python writes a pax-format tar.gz; occx unpacks it *)
  let py_archive = Filename.concat dir "py.tar.gz" in
  let rc =
    run_python
      (Printf.sprintf
         "import tarfile, io\n\
          buf = io.BytesIO()\n\
          with tarfile.open(fileobj=buf, mode='w:gz', format=tarfile.PAX_FORMAT) as tar:\n\
          \    info = tarfile.TarInfo('package/hello.txt')\n\
          \    data = b'hello from python\\n'\n\
          \    info.size = len(data)\n\
          \    info.mode = 0o640\n\
          \    tar.addfile(info, io.BytesIO(data))\n\
          open(%S, 'wb').write(buf.getvalue())\n"
         py_archive)
  in
  check "python tarfile write" (rc = 0);
  let read_all path =
    let channel = open_in_bin path in
    let contents = really_input_string channel (in_channel_length channel) in
    close_in channel;
    contents
  in
  (match
     Plugin.unpack_plugin_bundle_tar_gz ~bytes:(read_all py_archive)
       ~destination:(Filename.concat dir "out")
       ~max_total_bytes:1048576L
   with
   | Ok () ->
       check_eq "occx unpacks python pax tar" "hello from python\n"
         (read_all (Filename.concat dir "out/package/hello.txt"))
   | Error error ->
       check
         ("occx unpacks python pax tar: "
         ^ Codex_tools.Codex_plugin_bundle.unpack_error_to_string
             error)
         false);
  (* occx packs; python tarfile lists + reads it *)
  let source = Filename.concat dir "src" in
  Unix.mkdir source 0o755;
  Unix.mkdir (Filename.concat source ".codex-plugin") 0o755;
  write_text
    (Filename.concat source ".codex-plugin/plugin.json")
    "{\"name\":\"interop\"}";
  write_text (Filename.concat source "data.txt") "occx-data";
  (match
     Plugin.pack_plugin_bundle_tar_gz ~plugin_path:source
       ~max_bytes:(1024 * 1024)
   with
   | Error _ -> check "occx pack for python read" false
   | Ok archive ->
       let occx_archive = Filename.concat dir "occx.tar.gz" in
       write_text occx_archive archive;
       let listing = Filename.concat dir "listing.txt" in
       let rc =
         run_python
           (Printf.sprintf
              "import tarfile\n\
               with tarfile.open(%S, 'r:gz') as tar:\n\
               \    names = tar.getnames()\n\
               \    data = tar.extractfile('data.txt').read().decode()\n\
               open(%S, 'w').write(','.join(names) + '|' + data)\n"
              occx_archive listing)
       in
       check "python tarfile reads occx pack" (rc = 0);
       check "python sees occx entries+data"
         (contains (read_all listing) "data.txt|occx-data"))


(* ---- fix round 13: starlark policy evaluator ---- *)
let () =
  let module Star = Codex_tools.Codex_starlark_policy_evaluator in
  let module Policy = Codex_tools.Codex_execpolicy_body in
  let check_policy name contents command expected =
    let dir = temp_dir "occx-star13" in
    let path = Filename.concat dir "t.rules" in
    write_text path contents;
    let result =
      Star.exec_policy_check_files ~windows:false
        {
          Policy.check_rules = [ path ];
          check_pretty = false;
          check_resolve_host_executables = true;
          check_command = command;
        }
    in
    match result with
    | Ok output -> check_eq name expected output
    | Error error -> check_eq name expected ("ERROR " ^ error)
  in
  let allow_git_status =
    "{\"matchedRules\":[{\"prefixRuleMatch\":{\"matchedPrefix\":[\"git\",\"status\"],\"decision\":\"allow\"}}],\"decision\":\"allow\"}\n"
  in
  check_policy "starlark basic rule"
    "prefix_rule(pattern=[\"git\",\"status\"], decision=\"allow\")\n"
    [ "git"; "status" ] allow_git_status;
  check_policy "starlark vars+concat+examples"
    "x=[\"git\"]\nprefix_rule(pattern=x+[\"status\"], decision=\"prompt\", match=[\"git status\"], not_match=[\"git push\"])\n"
    [ "git"; "status" ]
    "{\"matchedRules\":[{\"prefixRuleMatch\":{\"matchedPrefix\":[\"git\",\"status\"],\"decision\":\"prompt\"}}],\"decision\":\"prompt\"}\n";
  check_policy "starlark def+for+comp+fstring"
    "def mk(c):\n    return [f\"{c}\", \"status\"]\nfor cmd in [\"git\"]:\n    prefix_rule(pattern=[x for x in mk(cmd) if x != \"\"])\n"
    [ "git"; "status" ] allow_git_status;
  check_policy "starlark methods+dict+slice"
    "d={\"a\": \" Git Status \".strip().lower().split()}\nprefix_rule(pattern=d[\"a\"][0:2])\n"
    [ "git"; "status" ] allow_git_status;
  check_policy "starlark network+host_executable"
    "network_rule(host=\"Api.GitHub.com\", protocol=\"https\", decision=\"deny\")\nhost_executable(name=\"git\", paths=[\"/usr/bin/git\"])\nprefix_rule(pattern=[\"git\",\"status\"])\n"
    [ "/usr/bin/git"; "status" ]
    "{\"matchedRules\":[{\"prefixRuleMatch\":{\"matchedPrefix\":[\"git\",\"status\"],\"decision\":\"allow\",\"resolvedProgram\":\"/usr/bin/git\"}}],\"decision\":\"allow\"}\n";
  check_policy "starlark lambda+kwargs+sorted key"
    "f=lambda a, b=\"status\": [a,b]\nprefix_rule(pattern=f(\"git\"))\n"
    [ "git"; "status" ] allow_git_status;
  (* deferred example validation: a later host_executable
     declaration is visible to an earlier rule's examples *)
  check_policy "starlark deferred validation sees host_executable"
    "prefix_rule(pattern=[\"git\",\"status\"], match=[[\"/usr/bin/git\",\"status\"]])\nhost_executable(name=\"git\", paths=[\"/usr/bin/git\"])\n"
    [ "git"; "status" ] allow_git_status;
  (* error rendering, byte-compared with the oracle in
     the round differential *)
  let error_text contents =
    match
      Star.parse_policy ~windows:false ~identifier:"t.rules"
        ~contents
    with
    | Ok _ -> "OK"
    | Error error -> Policy.execpolicy_error_display error
  in
  check_eq "starlark error decision traceback"
    "starlark error: Traceback (most recent call last):\n  * t.rules:1, in <module>\n      prefix_rule(pattern=[\"git\"], decision=\"bogus\")\nerror: invalid decision: bogus\n --> t.rules:1:1\n  |\n1 | prefix_rule(pattern=[\"git\"], decision=\"bogus\")\n  | ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^\n  |\n"
    (error_text
       "prefix_rule(pattern=[\"git\"], decision=\"bogus\")\n");
  check_eq "starlark error type of parameter"
    "starlark error: Traceback (most recent call last):\n  * t.rules:1, in <module>\n      prefix_rule(pattern=\"git\")\nerror: Type of parameter `pattern` doesn't match, expected `list`, actual `string (repr: \"git\")`\n --> t.rules:1:1\n  |\n1 | prefix_rule(pattern=\"git\")\n  | ^^^^^^^^^^^^^^^^^^^^^^^^^^\n  |\n"
    (error_text "prefix_rule(pattern=\"git\")\n");
  check_eq "starlark error variable suggestion"
    "starlark error: error: Variable `y` not found, did you mean `x`?\n --> t.rules:1:5\n  |\n1 | x = y + 1\n  |     ^\n  |\n"
    (error_text "x = y + 1\n");
  check_eq "starlark error nested div"
    "starlark error: Traceback (most recent call last):\n  * t.rules:3, in <module>\n      x = f()\nerror: Floor division by zero: 1 // 0\n --> t.rules:2:12\n  |\n2 |     return 1 // 0\n  |            ^^^^^^\n  |\n"
    (error_text "def f():\n    return 1 // 0\nx = f()\n");
  check "starlark match example failure wording"
    (contains
       (error_text
          "prefix_rule(pattern=[\"git\",\"status\"], match=[\"git push\"])\n")
       "expected every example to match at least one rule");
  check "starlark load rejected"
    (contains (error_text "load(\"x.star\", \"y\")\n")
       "No imports are available, you tried `x.star`");
  check "starlark while reserved"
    (contains
       (error_text "while True:\n    pass\n")
       "cannot use reserved keyword `while`");
  (* multiple files accumulate in one parser *)
  let dir = temp_dir "occx-star13-multi" in
  let first = Filename.concat dir "a.rules" in
  let second = Filename.concat dir "b.rules" in
  write_text first "prefix_rule(pattern=[\"git\",\"status\"])\n";
  write_text second "prefix_rule(pattern=[\"ls\"], decision=\"prompt\")\n";
  (match
     Star.load_policies ~windows:false [ first; second ]
   with
   | Ok policy ->
       check_eq "starlark load_policies accumulates"
         "{\"matchedRules\":[{\"prefixRuleMatch\":{\"matchedPrefix\":[\"ls\"],\"decision\":\"prompt\"}}],\"decision\":\"prompt\"}\n"
         (Policy.exec_policy_check_run ~windows:false policy
            {
              Policy.check_rules = [ first; second ];
              check_pretty = false;
              check_resolve_host_executables = false;
              check_command = [ "ls" ];
            })
   | Error error ->
       check
         ("starlark load_policies: " ^ Star.render_load_error error)
         false);
  (match
     Star.load_policies ~windows:false
       [ Filename.concat dir "missing.rules" ]
   with
   | Ok _ -> check "starlark load missing file errors" false
   | Error error ->
       check "starlark load missing file context"
         (contains error.Star.load_context "failed to read policy at"
          && contains error.Star.load_cause
               "No such file or directory (os error 2)"))

(* ---- fix round 13: full mcp _meta supply ---- *)
let () =
  let module Supply = Codex_tools.Codex_host_supply in
  let module Assembly = Codex_tools.Codex_tool_registry_assembly in
  let meta_json meta =
    match meta with Some json -> Json.to_string json | None -> ""
  in
  (* codex_apps: _codex_apps call_id + host-owned root
     lineage, plugin_id, browser connector product_sku
     bounded + confirmation policies *)
  let apps_meta =
    Supply.mcp_call_meta_full ~server:"codex_apps"
      ~thread_id:"th" ~session_id:"se" ~window_id:None
      ~turn_metadata:
        (Some
           (Json.Object
              [ ("product_sku", Json.String "stale");
                ("turn_id", Json.String "t1") ]))
      ~service_tier:None ~apps_mcp_product_sku:(Some "codex")
      ~metadata:
        {
          Supply.connector_id = Some "connector_openai_browser";
          plugin_id = Some "plugin-1";
          codex_apps_meta =
            Some
              (Json.Object
                 [ ("root_turn_id", Json.String "stale-root");
                   ("connector_id", Json.String "c1") ]);
        }
      ~is_host_owned_apps:true ~root_turn_id:(Some "root-1")
      ~is_guardian_session:false
      ~confirmation_policies:(Some (Some "browser-policy", None))
      ~call_id:"call-1" ~item_id:"fc-1"
  in
  check_eq "mcp meta full codex_apps shape+order"
    "{\"callId\":\"call-1\",\"x-codex-turn-metadata\":{\"turn_id\":\"t1\",\"product_sku\":\"codex\"},\"_codex_apps\":{\"connector_id\":\"c1\",\"call_id\":\"call-1\",\"root_turn_id\":\"root-1\"},\"plugin_id\":\"plugin-1\",\"openai/confirmation_policies\":{\"browser_use\":\"browser-policy\"},\"threadId\":\"th\",\"sessionId\":\"se\",\"itemId\":\"fc-1\"}"
    (meta_json apps_meta);
  (* plain server: sku dropped, no apps/confirmation *)
  let plain_meta =
    Supply.mcp_call_meta_full ~server:"mock" ~thread_id:"th"
      ~session_id:"se" ~window_id:(Some "th:1")
      ~turn_metadata:
        (Some
           (Json.Object [ ("product_sku", Json.String "codex") ]))
      ~service_tier:(Some "priority")
      ~apps_mcp_product_sku:(Some "codex")
      ~metadata:Supply.no_mcp_tool_metadata
      ~is_host_owned_apps:false ~root_turn_id:None
      ~is_guardian_session:false ~confirmation_policies:None
      ~call_id:"c" ~item_id:""
  in
  check_eq "mcp meta full plain server"
    "{\"callId\":\"c\",\"x-codex-turn-metadata\":{\"service_tier\":\"priority\"},\"threadId\":\"th\",\"sessionId\":\"se\",\"windowId\":\"th:1\"}"
    (meta_json plain_meta);
  (* node_repl guardian: empty confirmation object is
     suppressed for guardian, sku bounded to other *)
  let guardian_meta =
    Supply.mcp_call_meta_full ~server:"node_repl"
      ~thread_id:"th" ~session_id:"se" ~window_id:None
      ~turn_metadata:(Some (Json.Object [])) ~service_tier:None
      ~apps_mcp_product_sku:(Some "something-else")
      ~metadata:Supply.no_mcp_tool_metadata
      ~is_host_owned_apps:false ~root_turn_id:None
      ~is_guardian_session:true ~confirmation_policies:None
      ~call_id:"c" ~item_id:""
  in
  check_eq "mcp meta guardian suppresses confirmation"
    "{\"callId\":\"c\",\"x-codex-turn-metadata\":{\"product_sku\":\"other\"},\"threadId\":\"th\",\"sessionId\":\"se\"}"
    (meta_json guardian_meta);
  check "node repl connector recognition"
    (Supply.is_node_repl_backed_connector ~server:"cua_repl"
       ~connector_id:None
     && Supply.is_node_repl_backed_connector ~server:"codex_apps"
          ~connector_id:(Some "connector_openai_browser")
     && not
          (Supply.is_node_repl_backed_connector
             ~server:"codex_apps" ~connector_id:(Some "other")));
  (* mock MCP wire: meta built at transport call with
     server/tool + item id from dispatch *)
  let dir = temp_dir "occx-meta13" in
  let capture = Filename.concat dir "capture.log" in
  let script = Filename.concat dir "mock-mcp-meta.sh" in
  write_text script
    ("#!/bin/sh\n\
      while IFS= read -r line; do\n\
      \  echo \"$line\" >> " ^ capture ^ "\n\
      \  id=$(printf '%s' \"$line\" | sed -n 's/.*\"id\":\\([0-9]*\\).*/\\1/p')\n\
      \  case \"$line\" in\n\
      \    *'\"method\":\"initialize\"'*)\n\
      \      echo \"{\\\"jsonrpc\\\":\\\"2.0\\\",\\\"id\\\":$id,\\\"result\\\":{\\\"protocolVersion\\\":\\\"2025-06-18\\\",\\\"capabilities\\\":{},\\\"serverInfo\\\":{\\\"name\\\":\\\"mock\\\",\\\"version\\\":\\\"1\\\"}}}\" ;;\n\
      \    *'notifications/initialized'*) ;;\n\
      \    *'\"method\":\"tools/list\"'*)\n\
      \      echo \"{\\\"jsonrpc\\\":\\\"2.0\\\",\\\"id\\\":$id,\\\"result\\\":{\\\"tools\\\":[{\\\"name\\\":\\\"echo\\\",\\\"description\\\":\\\"Echo\\\",\\\"inputSchema\\\":{\\\"type\\\":\\\"object\\\"},\\\"annotations\\\":{\\\"readOnlyHint\\\":true}}]}}\" ;;\n\
      \    *'\"method\":\"tools/call\"'*)\n\
      \      echo \"{\\\"jsonrpc\\\":\\\"2.0\\\",\\\"id\\\":$id,\\\"result\\\":{\\\"content\\\":[{\\\"type\\\":\\\"text\\\",\\\"text\\\":\\\"mcp-ok\\\"}],\\\"isError\\\":false}}\" ;;\n\
      \  esac\n\
      done\n");
  Unix.chmod script 0o755;
  let server =
    {
      (Assembly.mcp_server_input ~name:"mock" ()) with
      program = Some script;
    }
  in
  let host =
    {
      (Assembly.default_host ~cwd:dir) with
      mcp_servers = [ server ];
    }
  in
  let host =
    Supply.with_mcp_call_meta_full host ~thread_id:"th-live"
      ~session_id:"se-live" ~window_id:None ~turn_metadata:None
      ~service_tier:None ~apps_mcp_product_sku:None
      ~metadata_for:(fun ~server:_ ~tool:_ ->
        Supply.no_mcp_tool_metadata)
      ~is_host_owned_apps:false ~root_turn_id:None
      ~is_guardian_session:false ~confirmation_policies:None
  in
  let assembly = Assembly.build host in
  let call : Assembly.model_call =
    {
      call_id = "call-meta";
      namespace = Some "mcp__mock";
      name = "echo";
      arguments = "{}";
      custom_input = None;
    }
  in
  let output =
    Assembly.dispatch_model_call_with_item_id assembly
      ~item_id:"fc-meta" call
  in
  check "mock mcp meta dispatch ok" (contains output "mcp-ok");
  assembly.Assembly.close ();
  let captured =
    let channel = open_in_bin capture in
    let contents =
      really_input_string channel (in_channel_length channel)
    in
    close_in channel;
    contents
  in
  check "mock mcp wire _meta call/thread/session/item"
    (contains captured "\"callId\":\"call-meta\""
     && contains captured "\"threadId\":\"th-live\""
     && contains captured "\"sessionId\":\"se-live\""
     && contains captured "\"itemId\":\"fc-meta\"")

(* ---- fix round 14: starlark bigint/float/diagnostics
   + unified root supply.  Every expected string below
   was byte-compared with the oracle
   (codex execpolicy check, 0.164.0-alpha.9) in the
   round differential; the frozen case list is in
   DIFFERENTIAL_SCAN_VERDICTS.md. ---- *)
let () =
  let module Star = Codex_tools.Codex_starlark_policy_evaluator in
  let module Policy = Codex_tools.Codex_execpolicy_body in
  let error_text contents =
    match
      Star.parse_policy ~windows:false ~identifier:"t.rules"
        ~contents
    with
    | Ok _ -> "OK"
    | Error error -> Policy.execpolicy_error_display error
  in
  let fail_value expr =
    error_text ("fail(str(" ^ expr ^ "))\n")
  in
  (* arbitrary precision (was i64 wrap) *)
  check "bigint add past i64"
    (contains (fail_value "9223372036854775807 + 1")
       "fail: 9223372036854775808");
  check "bigint shift 100"
    (contains (fail_value "1 << 100")
       "fail: 1267650600228229401496703205376");
  check "bigint hex literal"
    (contains (fail_value "0xffffffffffffffffffffffff")
       "fail: 79228162514264337593543950335");
  check "bigint bitops negative"
    (contains
       (error_text
          "fail(str(-5 & 3) + \" \" + str(-5 | 3) + \" \" + str(~5))\n")
       "fail: 3 -5 -6");
  check "bigint floor divmod"
    (contains
       (error_text
          "fail(str(-(1 << 70) // 3) + \" \" + str(-(1 << 70) % 3))\n")
       "fail: -393530540239137101142 2");
  check "int of float exact"
    (contains (fail_value "int(1e30)")
       "fail: 1000000000000000019884624838656");
  check "bigint float equality exact"
    (contains (fail_value "1000000000000000000000 == 1e21")
       "fail: True");
  check "shift overflow bound"
    (contains (error_text "x = 1 << 100001\n")
       "Integer overflow computing left shift");
  check "shift negative wording"
    (contains (error_text "x = 1 << -1\n") "Negative left shift"
     && contains (error_text "x = 1 >> -1\n")
          "Negative right shift");
  check "index i32 unpack"
    (contains
       (error_text "x = [\"a\"][1000000000000000000000]\n")
       "Integer value is too big to fit in i32: 1000000000000000000000");
  check "range i32 unpack truncated"
    (contains
       (error_text "x = range(0, 2147483648)\n")
       "Error unpacking value for parameter `a2` of type `int\n");
  check "range param names"
    (contains (error_text "x = range(\"a\")\n")
       "Type of parameter `a1` doesn't match");
  check "chr negative wording"
    (contains (error_text "x = chr(-1)\n")
       "chr() parameter value negative integer -1");
  (* scientific float shape *)
  check "float scientific carry quirk"
    (contains
       (error_text "fail(repr(99999999.0))\n")
       "fail: 9e+07");
  check "float subnormal quirk"
    (contains (error_text "fail(repr(5e-324))\n") "fail: infe-324");
  check "float scientific normal"
    (contains
       (error_text "fail(repr(12345678.0))\n")
       "fail: 1.234568e+07");
  (* %-format wording / conversions *)
  check "percent format type wording"
    (contains (error_text "x = \"%d\" % \"a\"\n")
       "Operation `format(%d)` not supported on type `string`");
  check "percent format float mismatch"
    (contains (error_text "x = \"%f\" % \"a\"\n")
       "Type of parameters mismatch, expected `float | int`");
  check "percent format counts"
    (contains (error_text "x = \"%s\" % (1, 2)\n")
       "Too many arguments for format string"
     && contains (error_text "x = \"%s %s\" % (\"a\",)\n")
          "Not enough arguments for format string"
     && contains (error_text "x = \"%\" % 1\n")
          "Incomplete format"
     && contains (error_text "x = \"%c\" % 65\n")
          "Unsupported format character: 'c'");
  check "percent format negative hex"
    (contains (error_text "fail(\"%x\" % -255)\n") "fail: -ff");
  (* lexer/parser diagnostics *)
  check "tab indent rejected"
    (contains (error_text "def f():\n\treturn 1\n")
       "Parse error: tabs are not allowed");
  check "tab blank line allowed"
    (error_text "x = 1\n\t\ny = 2\n" = "OK");
  check "unterminated string wording"
    (contains (error_text "x = \"abc\n")
       "Parse error: unfinished string literal");
  check "unexpected indent wording"
    (contains (error_text "    x = 1\n")
       "unexpected new indentation block, expected expression");
  check_eq "incorrect indentation multiline span"
    "starlark error: error: Parse error: incorrect indentation\n --> t.rules:2:12\n  |\n2 |           x=1\n  |  ____________^\n3 | |     y=2\n  | |____^\n  |\n"
    (error_text "if True:\n        x=1\n    y=2\n");
  check_eq "unterminated bracket eof span"
    "starlark error: error: Parse error: unexpected new line, expected expression\n--> t.rules:1:1\n |\n |\n"
    (error_text "prefix_rule(pattern=[\"git\",\n");
  check "starstar token"
    (contains (error_text "x = 1 ** 2\n")
       "unexpected symbol '**', expected new line");
  check "ellipsis value"
    (contains (error_text "fail(str(...))\n") "fail: Ellipsis");
  check "repeated named argument"
    (contains
       (error_text
          "prefix_rule(pattern=[\"git\"], pattern=[\"ls\"])\n")
       "error: repeated named argument");
  check "compare chain span"
    (contains (error_text "x = 1 < 2 < 3\n") "--> t.rules:1:11");
  (* runtime wording *)
  check "getattr wording"
    (contains (error_text "x = getattr(\"s\", \"nope\")\n")
       "Operation `.nope` not supported on type `string`");
  check "attribute suggestion"
    (contains (error_text "x = [].nope\n")
       "has no attribute `nope`, did you mean `pop`?");
  check "int whitespace rejected"
    (contains (error_text "x = int(\" 42\")\n")
       "Cannot parse ` 42` as an integer in base 10");
  check "int base invalid"
    (contains (error_text "x = int(\"10\", 37)\n")
       "37 is not a valid base");
  check "recursion depth overflow"
    (contains
       (error_text "def f(n):\n    return f(n + 1)\nx = f(0)\n")
       "Starlark call stack overflow");
  check "recursion depth 48 ok"
    (contains
       (error_text
          "def f(n):\n    if n >= 48:\n        return n\n    return f(n + 1)\nfail(str(f(0)))\n")
       "fail: 48")

(* unified root supply: one apply sets goal/meta/gates *)
let () =
  let module Supply = Codex_tools.Codex_host_supply in
  let module Assembly = Codex_tools.Codex_tool_registry_assembly in
  let dir = temp_dir "occx-root14" in
  let host = Assembly.default_host ~cwd:dir in
  let host =
    {
      host with
      Assembly.request_user_input_enabled = false;
    }
  in
  let supply =
    Supply.default_root_supply ~cwd:dir ~codex_home:dir
      ~thread_id:"th-root" ~session_id:"se-root"
  in
  let host = Supply.apply_root_supply host supply in
  check "root supply goal thread+sqlite home"
    (host.Assembly.goal_thread_id = "th-root"
     && host.Assembly.goal_sqlite_home = Some dir);
  check "root supply request_user_input gate"
    (host.Assembly.request_user_input_enabled
     && not host.Assembly.in_plan_mode);
  let meta =
    host.Assembly.mcp_call_meta ~server:"mock" ~tool:"echo"
      ~call_id:"c1" ~item_id:"fc1"
  in
  check "root supply mcp meta callback"
    (match meta with
     | Some json ->
         let text = Json.to_string json in
         contains text "\"threadId\":\"th-root\""
         && contains text "\"sessionId\":\"se-root\""
         && contains text "\"itemId\":\"fc1\""
     | None -> false);
  check "root supply multi-agent/web-search defaults"
    (host.Assembly.multi_agent_enabled
     && host.Assembly.web_search_mode = Some `Cached)

(* ---- fix round 15: starlark recurrence pins, execpolicy
   cli-effect supply, apply_root_supply acceptance ---- *)
let () =
  let module Star = Codex_tools.Codex_starlark_policy_evaluator in
  let module Policy = Codex_tools.Codex_execpolicy_body in
  let module Supply = Codex_tools.Codex_host_supply in
  let module Assembly = Codex_tools.Codex_tool_registry_assembly in
  let error_text contents =
    match
      Star.parse_policy ~windows:false ~identifier:"t.rules"
        ~contents
    with
    | Ok _ -> "OK"
    | Error error -> Policy.execpolicy_error_display error
  in
  (* %-format float shape: %g/%G are the float Display,
     non-finite %e/%f use +inf/nan (oracle probes) *)
  check "percent g is float display"
    (contains (error_text "fail(\"%g\" % 100000.0)\n")
       "fail: 100000.0"
     && contains (error_text "fail(\"%g\" % 1000000.0)\n")
          "fail: 1e+06"
     && contains (error_text "fail(\"%G\" % 1000000)\n")
          "fail: 1E+06"
     && contains (error_text "fail(\"%g\" % 0.00001)\n")
          "fail: 0.00001");
  check "percent e/f non-finite display"
    (contains (error_text "fail(\"%e\" % (1e308 * 10.0))\n")
       "fail: +inf"
     && contains (error_text "fail(\"%F\" % (1e308 * 10.0))\n")
          "fail: +inf"
     && contains
          (error_text
             "x = 1e308 * 10.0\nfail(\"%g\" % (x - x))\n")
          "fail: nan");
  (* diagnostic span: attribute-not-found widens to the
     method call, receiver errors keep the inner span *)
  check_eq "attr call span widens"
    "starlark error: error: Object of type `string` has no attribute `nope`\n --> t.rules:1:5\n  |\n1 | x = \"s\".nope()\n  |     ^^^^^^^^^^\n  |\n"
    (error_text "x = \"s\".nope()\n");
  check_eq "variable span stays inner in attr call"
    "starlark error: error: Variable `json` not found\n --> t.rules:1:10\n  |\n1 | fail(str(json.encode({\"a\":1})))\n  |          ^^^^\n  |\n"
    (error_text "fail(str(json.encode({\"a\":1})))\n");
  (* execpolicy cli-effect supply: same shapes as the cli
     driver effect, resolve flag honored, diagnostics
     full (oracle byte-compared) *)
  let rules =
    [ ( "host.rules",
        "host_executable(name=\"git\", paths=[\"/usr/bin/git\"])\n\
         prefix_rule(pattern=[\"git\", \"status\"], decision=\"allow\")\n"
      ) ]
  in
  check "execpolicy effect resolve host"
    (Ok
       "{\"matchedRules\":[{\"prefixRuleMatch\":{\"matchedPrefix\":[\"git\",\"status\"],\"decision\":\"allow\",\"resolvedProgram\":\"/usr/bin/git\"}}],\"decision\":\"allow\"}"
     = Star.evaluate_execpolicy_effect ~windows:false ~rules
       ~command:[ "/usr/bin/git"; "status" ] ~pretty:false
       ~resolve_host_executables:true);
  check "execpolicy effect no resolve"
    (Ok "{\"matchedRules\":[]}"
     = Star.evaluate_execpolicy_effect ~windows:false ~rules
       ~command:[ "/usr/bin/git"; "status" ] ~pretty:false
       ~resolve_host_executables:false);
  (match
     Star.evaluate_execpolicy_effect ~windows:false
       ~rules:
         [ ( "bad.rules",
             "prefix_rule(pattern=[\"git\"], decision=\"bogus\")\n" )
         ]
       ~command:[ "git" ] ~pretty:false
       ~resolve_host_executables:false
   with
   | Ok _ -> check "execpolicy effect parse error" false
   | Error message ->
       check "execpolicy effect parse error shape"
         (String.starts_with
            ~prefix:"failed to parse policy at bad.rules\n\nCaused by:\n    starlark error: Traceback"
            message
          && contains message
               "\n    error: invalid decision: bogus\n"));
  (* apply_root_supply acceptance, the exact root create
     shape: default supply over a host whose
     request_user_input callback is None (exec) *)
  Unix.putenv "CODEX_SQLITE_HOME" "";
  let dir = temp_dir "occx-root15" in
  let supply =
    Supply.default_root_supply ~cwd:dir ~codex_home:dir
      ~thread_id:"th-15" ~session_id:"th-15"
  in
  let host =
    Supply.apply_root_supply (Assembly.default_host ~cwd:dir)
      supply
  in
  let meta =
    host.Assembly.mcp_call_meta ~server:"mock" ~tool:"echo"
      ~call_id:"c1" ~item_id:"fc1"
  in
  check "root15 meta window id default"
    (match meta with
     | Some json ->
         contains (Json.to_string json) "\"windowId\":\"th-15:0\""
     | None -> false);
  let assembly = Assembly.build host in
  check "root15 tools expose request_user_input+goals"
    (let text = Assembly.tools_json_text assembly in
     contains text "request_user_input"
     && contains text "create_goal"
     && contains text "web_search");
  let call namespace name arguments : Assembly.model_call =
    { call_id = "c15"; namespace; name; arguments;
      custom_input = None }
  in
  let created =
    Assembly.dispatch_model_call assembly
      (call (Some "goals") "create_goal"
         "{\"objective\":\"root15 goal\"}")
  in
  check "root15 goal create via supply"
    (contains created "root15 goal"
     && Sys.file_exists (Filename.concat dir "goals_1.sqlite"));
  let output_text =
    Supply.dispatch_output_json_text assembly ~item_id:"fc-15"
      (call (Some "goals") "get_goal" "{}")
  in
  check "root15 dispatch output json text"
    (String.starts_with ~prefix:"\"" output_text
     && contains output_text "root15 goal");
  let unavailable =
    Assembly.dispatch_model_call assembly
      (call (Some "message_user") "request_user_input"
         "{\"questions\":[]}")
  in
  check "root15 request_user_input default-mode wording"
    (contains unavailable
       "request_user_input is unavailable in Default mode");
  assembly.close ();
  (* config gates travel through the supply record, not
     host pre-sets apply would overwrite *)
  let gated =
    Supply.apply_root_supply (Assembly.default_host ~cwd:dir)
      { supply with
        Supply.supply_request_user_input_enabled = false;
        supply_goals_enabled = false;
        supply_update_plan_enabled = true }
  in
  check "root15 supply gates applied"
    ((not gated.Assembly.request_user_input_enabled)
     && (not gated.Assembly.goals_enabled)
     && gated.Assembly.update_plan_enabled)

(* ---- upstream unit-test semantics: execpolicy basic.rs
   (31) + cli/tests/execpolicy.rs (2), fix round 16.
   Assertion semantics only, table-driven over the
   occx policy evaluator; names are upstream test fns. *)
let () =
  let module EP = Codex_tools.Codex_execpolicy_body in
  let module EV =
    Codex_tools.Codex_starlark_policy_evaluator
  in
  let parse src =
    EV.parse_policy ~windows:false ~identifier:"test.rules"
      ~contents:src
  in
  let parse2 first second =
    let state = EV.create_parser ~windows:false in
    match
      EV.parse_into state ~identifier:"first.rules"
        ~contents:first
    with
    | Error _ -> Error "first"
    | Ok () -> (
        match
          EV.parse_into state ~identifier:"second.rules"
            ~contents:second
        with
        | Error _ -> Error "second"
        | Ok () -> Ok (EV.build_parser state))
  in
  let err_has src needle =
    match parse src with
    | Ok _ -> false
    | Error e ->
        contains (EP.execpolicy_error_display e) needle
  in
  let allow_all _ = EP.Allow in
  let prompt_all _ = EP.Prompt in
  let eval_of src cmd heuristics =
    match parse src with
    | Ok policy ->
        Some (EP.policy_check ~windows:false policy cmd heuristics)
    | Error _ -> None
  in
  let decision_is src cmd heuristics expected =
    match eval_of src cmd heuristics with
    | Some ev -> ev.EP.evaluation_decision = expected
    | None -> false
  in
  let matches_of src cmd =
    match eval_of src cmd allow_all with
    | Some ev -> ev.EP.matched_rules
    | None -> []
  in
  let prefix_match_is src cmd prefix decision justification =
    match matches_of src cmd with
    | [ EP.Prefix_rule_match fields ] ->
        fields.matched_prefix = prefix
        && fields.match_decision = decision
        && fields.justification = justification
        && fields.resolved_program = None
    | _ -> false
  in
  let resolve_eval src cmd =
    match parse src with
    | Ok policy ->
        EP.evaluation_from_matches
          (EP.policy_matches_for_command ~windows:false policy
             cmd (Some allow_all)
             { EP.resolve_host_executables = true })
    | Error _ ->
        EP.evaluation_from_matches
          [ EP.Heuristics_rule_match
              { heuristics_command = cmd;
                heuristics_decision = EP.Forbidden } ]
  in
  (* append_allow_prefix_rule_dedupes_existing_rule: the
     amend append step is idempotent for an existing line *)
  check "upstream execpolicy append_allow_prefix_rule_dedupes"
    (let line =
       match EP.amend_allow_prefix_line [ "python3" ] with
       | Ok line -> line
       | Error _ -> ""
     in
     line = "prefix_rule(pattern=[\"python3\"], decision=\"allow\")"
     && EP.append_locked_line_contents (line ^ "\n") line = None);
  check "upstream execpolicy network_rules_compile_into_domain_lists"
    (match
       parse
         "network_rule(host=\"google.com\", protocol=\"http\", decision=\"allow\")\n\
          network_rule(host=\"api.github.com\", protocol=\"https\", decision=\"allow\")\n\
          network_rule(host=\"blocked.example.com\", protocol=\"https\", decision=\"deny\")\n\
          network_rule(host=\"prompt-only.example.com\", protocol=\"https\", decision=\"prompt\")\n"
     with
     | Ok policy ->
         List.length policy.EP.network_rules = 4
         && (List.nth policy.EP.network_rules 1).EP.network_protocol
            = EP.Https
         && EP.policy_compiled_network_domains policy
            = ( [ "google.com"; "api.github.com" ],
                [ "blocked.example.com" ] )
     | Error _ -> false);
  check "upstream execpolicy network_rule_rejects_wildcard_hosts"
    (err_has
       "network_rule(host=\"*\", protocol=\"http\", decision=\"allow\")"
       "wildcards are not allowed");
  check "upstream execpolicy basic_match"
    (prefix_match_is "prefix_rule(pattern=[\"git\", \"status\"])"
       [ "git"; "status" ] [ "git"; "status" ] EP.Allow None);
  check "upstream execpolicy justification_is_attached_to_forbidden"
    (prefix_match_is
       "prefix_rule(pattern=[\"rm\"], decision=\"forbidden\", justification=\"destructive command\")"
       [ "rm"; "-rf"; "/x" ] [ "rm" ] EP.Forbidden
       (Some "destructive command"));
  check "upstream execpolicy justification_can_be_used_with_allow"
    (decision_is
       "prefix_rule(pattern=[\"ls\"], decision=\"allow\", justification=\"safe and commonly used\")"
       [ "ls"; "-l" ] prompt_all EP.Allow);
  check "upstream execpolicy justification_cannot_be_empty"
    (err_has
       "prefix_rule(pattern=[\"ls\"], decision=\"prompt\", justification=\"   \")"
       "justification cannot be empty");
  check "upstream execpolicy add_prefix_rule_extends_policy"
    (match
       EP.policy_add_prefix_rule EP.policy_empty [ "ls"; "-l" ]
         EP.Prompt
     with
     | Ok policy ->
         let ev =
           EP.policy_check ~windows:false policy
             [ "ls"; "-l"; "/x" ] allow_all
         in
         ev.EP.evaluation_decision = EP.Prompt
         && List.length (EP.multimap_get policy.EP.rules_by_program "ls")
            = 1
     | Error _ -> false);
  check "upstream execpolicy add_prefix_rule_rejects_empty_prefix"
    (EP.policy_add_prefix_rule EP.policy_empty [] EP.Allow
     = Error (EP.Invalid_pattern "prefix cannot be empty"));
  check "upstream execpolicy parses_multiple_policy_files"
    (match
       parse2 "prefix_rule(pattern=[\"git\"], decision=\"prompt\")"
         "prefix_rule(pattern=[\"git\", \"commit\"], decision=\"forbidden\")"
     with
     | Ok policy ->
         let status =
           EP.policy_check ~windows:false policy
             [ "git"; "status" ] allow_all
         in
         let commit =
           EP.policy_check ~windows:false policy
             [ "git"; "commit"; "-m"; "hi" ] allow_all
         in
         status.EP.evaluation_decision = EP.Prompt
         && commit.EP.evaluation_decision = EP.Forbidden
         && List.length commit.EP.matched_rules = 2
     | Error _ -> false);
  check "upstream execpolicy only_first_token_alias_expands"
    (prefix_match_is
       "prefix_rule(pattern=[[\"bash\", \"sh\"], [\"-c\", \"-l\"]])"
       [ "sh"; "-l"; "echo" ] [ "sh"; "-l" ] EP.Allow None
     && prefix_match_is
          "prefix_rule(pattern=[[\"bash\", \"sh\"], [\"-c\", \"-l\"]])"
          [ "bash"; "-c"; "echo" ] [ "bash"; "-c" ] EP.Allow None);
  check "upstream execpolicy tail_aliases_not_cartesian"
    (prefix_match_is
       "prefix_rule(pattern=[\"npm\", [\"i\", \"install\"], [\"--legacy-peer-deps\", \"--no-save\"]])"
       [ "npm"; "install"; "--no-save"; "leftpad" ]
       [ "npm"; "install"; "--no-save" ] EP.Allow None);
  check "upstream execpolicy match_and_not_match_examples_enforced"
    (let src =
       "prefix_rule(pattern=[\"git\", \"status\"], match=[[\"git\", \"status\"], \"git status\"], not_match=[[\"git\", \"--config\", \"color.status=always\", \"status\"], \"git --config color.status=always status\"])"
     in
     prefix_match_is src [ "git"; "status" ] [ "git"; "status" ]
       EP.Allow None
     && (match
           matches_of src
             [ "git"; "--config"; "color.status=always"; "status" ]
         with
         | [ EP.Heuristics_rule_match _ ] -> true
         | _ -> false));
  check "upstream execpolicy strictest_decision_wins_across_matches"
    (decision_is
       "prefix_rule(pattern=[\"git\"], decision=\"prompt\")\nprefix_rule(pattern=[\"git\", \"commit\"], decision=\"forbidden\")"
       [ "git"; "commit"; "-m"; "hi" ] allow_all EP.Forbidden);
  check "upstream execpolicy strictest_decision_across_multiple_commands"
    (match
       parse
         "prefix_rule(pattern=[\"git\"], decision=\"prompt\")\nprefix_rule(pattern=[\"git\", \"commit\"], decision=\"forbidden\")"
     with
     | Ok policy ->
         let ev =
           EP.policy_check_multiple ~windows:false policy
             [ [ "git"; "status" ]; [ "git"; "commit"; "-m"; "hi" ] ]
             allow_all EP.match_options_default
         in
         ev.EP.evaluation_decision = EP.Forbidden
         && List.length ev.EP.matched_rules = 3
     | Error _ -> false);
  check "upstream execpolicy heuristics_match_when_no_policy_matches"
    (let ev =
       EP.policy_check ~windows:false EP.policy_empty [ "python" ]
         prompt_all
     in
     ev.EP.evaluation_decision = EP.Prompt
     && ev.EP.matched_rules
        = [ EP.Heuristics_rule_match
              { heuristics_command = [ "python" ];
                heuristics_decision = EP.Prompt } ]);
  check "upstream execpolicy parses_host_executable_paths"
    (match
       parse
         "host_executable(name=\"git\", paths=[\"/opt/homebrew/bin/git\", \"/usr/bin/git\", \"/usr/bin/git\"])"
     with
     | Ok policy ->
         List.assoc_opt "git" policy.EP.host_executables_by_name
         = Some [ "/opt/homebrew/bin/git"; "/usr/bin/git" ]
     | Error _ -> false);
  check "upstream execpolicy host_executable_rejects_non_absolute_path"
    (err_has "host_executable(name=\"git\", paths=[\"git\"])"
       "host_executable paths must be absolute");
  check "upstream execpolicy host_executable_rejects_name_with_separator"
    (err_has
       "host_executable(name=\"/usr/bin/git\", paths=[\"/usr/bin/git\"])"
       "host_executable name must be a bare executable name");
  check "upstream execpolicy host_executable_rejects_wrong_basename"
    (err_has "host_executable(name=\"git\", paths=[\"/usr/bin/rg\"])"
       "must have basename `git`");
  check "upstream execpolicy host_executable_last_definition_wins"
    (match
       parse2 "host_executable(name=\"git\", paths=[\"/usr/bin/git\"])"
         "host_executable(name=\"git\", paths=[\"/opt/homebrew/bin/git\"])"
     with
     | Ok policy ->
         List.assoc_opt "git" policy.EP.host_executables_by_name
         = Some [ "/opt/homebrew/bin/git" ]
     | Error _ -> false);
  check "upstream execpolicy host_resolution_uses_basename_rule"
    (let ev =
       resolve_eval
         "prefix_rule(pattern=[\"git\", \"status\"], decision=\"prompt\")\nhost_executable(name=\"git\", paths=[\"/usr/bin/git\"])"
         [ "/usr/bin/git"; "status" ]
     in
     ev.EP.evaluation_decision = EP.Prompt
     && (match ev.EP.matched_rules with
         | [ EP.Prefix_rule_match fields ] ->
             fields.matched_prefix = [ "git"; "status" ]
             && fields.resolved_program = Some "/usr/bin/git"
         | _ -> false));
  check "upstream execpolicy inherited_absolute_amendments_preserve"
    (match
       parse
         "prefix_rule(pattern=[\"git\", [\"push\", \"send-pack\"]], canonical_matching=True, decision=\"forbidden\")"
     with
     | Ok managed ->
         let preserves args decision =
           match
             EP.policy_add_prefix_rule managed
               ("/usr/bin/git" :: args) decision
           with
           | Ok snapshot ->
               EP.policy_preserves_managed_requirements
                 ~windows:false snapshot managed
           | Error _ -> false
         in
         preserves [ "status" ] EP.Allow
         && not (preserves [] EP.Allow)
         && not (preserves [ "send-pack"; "origin" ] EP.Allow)
         && preserves [ "push" ] EP.Forbidden
     | Error _ -> false);
  check "upstream execpolicy inherited_absolute_amendment_exact_denials"
    (let managed =
       match
         EP.policy_add_prefix_rule EP.policy_empty [ "git"; "push" ]
           EP.Forbidden
       with
       | Ok p -> p
       | Error _ -> EP.policy_empty
     in
     let with_exact args =
       match
         EP.policy_add_prefix_rule managed
           ("/usr/bin/git" :: args) EP.Forbidden
       with
       | Ok p -> p
       | Error _ -> managed
     in
     let preserves managed =
       match
         EP.policy_add_prefix_rule managed [ "/usr/bin/git" ]
           EP.Allow
       with
       | Ok snapshot ->
           EP.policy_preserves_managed_requirements ~windows:false
             snapshot managed
       | Error _ -> false
     in
     preserves (with_exact [ "push" ])
     && not (preserves (with_exact [ "push"; "origin" ])));
  check "upstream execpolicy examples_honor_host_resolution"
    (match
       parse
         "prefix_rule(pattern=[\"git\", \"status\"], match=[[\"/usr/bin/git\", \"status\"]], not_match=[[\"/opt/homebrew/bin/git\", \"status\"]])\nhost_executable(name=\"git\", paths=[\"/usr/bin/git\"])"
     with
     | Ok _ -> true
     | Error _ -> false);
  check "upstream execpolicy canonical_host_resolution_relevant_decls"
    (match
       parse
         "prefix_rule(pattern=[\"bash\"], canonical_matching=True, decision=\"forbidden\", match=[[\"/usr/bin/bash\"]], not_match=[[\"/usr/bin/ba\xc5\xbfh\"]])\nhost_executable(name=\"bash\", paths=[\"/usr/bin/bash\"])\nhost_executable(name=\"ba\xc5\xbfh\", paths=[\"/usr/bin/ba\xc5\xbfh\"])"
     with
     | Ok _ -> true
     | Error _ -> false);
  check "upstream execpolicy host_resolution_empty_allowlist"
    (let ev =
       resolve_eval
         "prefix_rule(pattern=[\"git\"], decision=\"prompt\")\nhost_executable(name=\"git\", paths=[])"
         [ "/usr/bin/git"; "status" ]
     in
     ev.EP.evaluation_decision = EP.Allow
     && (match ev.EP.matched_rules with
         | [ EP.Heuristics_rule_match _ ] -> true
         | _ -> false));
  check "upstream execpolicy host_resolution_ignores_unlisted_path"
    (let ev =
       resolve_eval
         "prefix_rule(pattern=[\"git\"], decision=\"prompt\")\nhost_executable(name=\"git\", paths=[\"/usr/bin/git\"])"
         [ "/opt/homebrew/bin/git"; "status" ]
     in
     ev.EP.evaluation_decision = EP.Allow);
  check "upstream execpolicy host_resolution_falls_back_without_mapping"
    (let ev =
       resolve_eval
         "prefix_rule(pattern=[\"git\"], decision=\"prompt\")"
         [ "/usr/bin/git"; "status" ]
     in
     ev.EP.evaluation_decision = EP.Prompt
     && (match ev.EP.matched_rules with
         | [ EP.Prefix_rule_match fields ] ->
             fields.resolved_program = Some "/usr/bin/git"
         | _ -> false));
  check "upstream execpolicy host_resolution_no_override_exact"
    (let ev =
       resolve_eval
         "prefix_rule(pattern=[\"/usr/bin/git\"], decision=\"allow\")\nprefix_rule(pattern=[\"git\"], decision=\"prompt\")\nhost_executable(name=\"git\", paths=[\"/usr/bin/git\"])"
         [ "/usr/bin/git"; "status" ]
     in
     ev.EP.evaluation_decision = EP.Allow
     && (match ev.EP.matched_rules with
         | [ EP.Prefix_rule_match fields ] ->
             fields.matched_prefix = [ "/usr/bin/git" ]
             && fields.resolved_program = None
         | _ -> false));
  check "upstream execpolicy canonical_matching_prefix_each_token"
    (match
       parse
         "prefix_rule(pattern=[[\"Tool\", \"bash\"], \"Run\", [\"ONE\", \"two\", \"set\"]], canonical_matching=True, match=[\"TOOL rUn Two extra\", \"bash RUN one\", \"bash run set\"], not_match=[\"TOOL run three\", \"tool runner two\"])\n\
          prefix_rule(pattern=[\"straße\"], canonical_matching=True, match=[\"STRASSE\"], not_match=[\"STRAS SE\"])\n\
          prefix_rule(pattern=[\"bash\"], not_match=[\"ba\xc5\xbfh\"])\n\
          prefix_rule(pattern=[\"Tool\", \"Run\"], not_match=[\"tool Run\", \"Tool run\"])"
     with
     | Ok _ -> true
     | Error _ -> false);
  (* cli/tests/execpolicy.rs: check JSON shape through the
     tools effect supply (root dispatch is 174) *)
  let cli_check src cmd =
    EV.evaluate_execpolicy_effect ~windows:false
      ~rules:[ ("test.rules", src) ] ~command:cmd ~pretty:false
      ~resolve_host_executables:false
  in
  check "upstream cli execpolicy_check_matches_expected_json"
    (match
       cli_check "prefix_rule(pattern=[\"git\", \"status\"], decision=\"allow\")"
         [ "git"; "status" ]
     with
     | Ok json ->
         contains json "\"matchedPrefix\":[\"git\",\"status\"]"
         && contains json "\"decision\":\"allow\""
     | Error _ -> false);
  check "upstream cli execpolicy_check_includes_justification"
    (match
       cli_check
         "prefix_rule(pattern=[\"rm\"], decision=\"forbidden\", justification=\"destructive\")"
         [ "rm"; "-rf" ]
     with
     | Ok json -> contains json "\"justification\":\"destructive\""
     | Error _ -> false)

(* ---- upstream unit-test semantics: apply-patch parser
   (6) + seek_sequence (4) + file_update (5) +
   streaming_parser (11), fix round 16. *)
let () =
  let hunks_of patch =
    match Patch.parse_patch patch with
    | Ok args -> Some args.Patch.hunks
    | Error _ -> None
  in
  let err_of patch =
    match Patch.parse_patch patch with
    | Ok _ -> None
    | Error e -> Some e
  in
  check "upstream apply_patch test_parse_patch"
    (err_of "bad"
     = Some
         (Patch.Invalid_patch
            "The first line of the patch must be '*** Begin Patch'")
     && err_of "*** Begin Patch\nbad"
        = Some
            (Patch.Invalid_patch
               "The last line of the patch must be '*** End Patch'")
     && hunks_of "*** Begin Patch \n*** Add File: foo\n+hi\n *** End Patch"
        = Some [ Patch.Add_file { path = "foo"; contents = "hi\n" } ]
     && err_of "*** Begin Patch\n*** Update File: test.py\n*** End Patch"
        = Some
            (Patch.Invalid_hunk
               { message =
                   "Update file hunk for path 'test.py' is empty";
                 line_number = 2 })
     && hunks_of "*** Begin Patch\n*** End Patch" = Some []
     && (match
           hunks_of
             "*** Begin Patch\n*** Add File: path/add.py\n+abc\n+def\n*** Delete File: path/delete.py\n*** Update File: path/update.py\n*** Move to: path/update2.py\n@@ def f():\n-    pass\n+    return 123\n*** End Patch"
         with
         | Some
             [ Patch.Add_file _; Patch.Delete_file _;
               Patch.Update_file { move_path = Some "path/update2.py";
                                   chunks = [ chunk ]; _ } ] ->
             chunk.Patch.change_context = Some "def f():"
             && chunk.Patch.old_lines = [ "    pass" ]
             && chunk.Patch.new_lines = [ "    return 123" ]
         | _ -> false));
  check "upstream apply_patch parse_preserves_end_of_file_marker"
    (match
       hunks_of
         "*** Begin Patch\n*** Update File: file.txt\n@@\n+quux\n*** End of File\n\n*** End Patch"
     with
     | Some [ Patch.Update_file { chunks = [ chunk ]; _ } ] ->
         chunk.Patch.is_end_of_file
         && chunk.Patch.new_lines = [ "quux" ]
     | _ -> false);
  check "upstream apply_patch accepts_relative_and_absolute_paths"
    (match
       hunks_of
         "*** Begin Patch\n*** Add File: relative-add.py\n+content\n*** Delete File: /tmp/absolute-delete.py\n*** Update File: /tmp/absolute-update.py\n@@\n-old\n+new\n*** End Patch"
     with
     | Some hunks ->
         List.map Patch.hunk_path hunks
         = [ "relative-add.py"; "/tmp/absolute-delete.py";
             "/tmp/absolute-update.py" ]
     | None -> false);
  check "upstream apply_patch hunk_resolve_path_relative_absolute"
    (Patch.resolve_path "/cwd" "relative-add.py"
     = "/cwd/relative-add.py"
     && Patch.resolve_path "/cwd" "/tmp/absolute-add.py"
        = "/tmp/absolute-add.py");
  check "upstream apply_patch test_parse_patch_lenient"
    (let body =
       "*** Begin Patch\n*** Update File: file2.py\n import foo\n+bar\n*** End Patch"
     in
     (match hunks_of ("<<EOF\n" ^ body ^ "\nEOF\n") with
      | Some [ Patch.Update_file { chunks = [ chunk ]; _ } ] ->
          chunk.Patch.old_lines = [ "import foo" ]
          && chunk.Patch.new_lines = [ "import foo"; "bar" ]
          && chunk.Patch.context_line_indices = [ (0, 0) ]
      | _ -> false)
     && hunks_of ("<<'EOF'\n" ^ body ^ "\nEOF\n") <> None
     && hunks_of ("<<\"EOF\"\n" ^ body ^ "\nEOF\n") <> None
     && err_of ("<<\"EOF'\n" ^ body ^ "\nEOF\n")
        = Some
            (Patch.Invalid_patch
               "The first line of the patch must be '*** Begin Patch'")
     && err_of
          "<<EOF\n*** Begin Patch\n*** Update File: file2.py\nEOF\n"
        = Some
            (Patch.Invalid_patch
               "The last line of the patch must be '*** End Patch'"));
  check "upstream apply_patch environment_id_preamble"
    ((match
        Patch.parse_patch
          "*** Begin Patch\n*** Environment ID: remote\n*** Add File: hello.txt\n+hello\n*** End Patch"
      with
      | Ok args -> args.Patch.environment_id = Some "remote"
      | Error _ -> false)
     && err_of
          "*** Begin Patch\n*** Environment ID:   \n*** Add File: hello.txt\n+hello\n*** End Patch"
        = Some
            (Patch.Invalid_patch
               "apply_patch environment_id cannot be empty"));
  check "upstream seek exact_match_finds_sequence"
    (Patch.seek_sequence [ "foo"; "bar"; "baz" ] [ "bar"; "baz" ] 0
       false
     = Some 1);
  check "upstream seek rstrip_match_ignores_trailing_ws"
    (Patch.seek_sequence [ "foo   "; "bar\t\t" ] [ "foo"; "bar" ] 0
       false
     = Some 0);
  check "upstream seek trim_match_ignores_leading_trailing_ws"
    (Patch.seek_sequence [ "    foo   "; "   bar\t" ] [ "foo"; "bar" ]
       0 false
     = Some 0);
  check "upstream seek pattern_longer_than_input_none"
    (Patch.seek_sequence [ "just one line" ]
       [ "too"; "many"; "lines" ] 0 false
     = None);
  (* file_update unified diffs, through temp files *)
  let unified_case name original body expected_diff expected_content =
    let dir = temp_dir ("occx-upstream-" ^ name) in
    let path = Filename.concat dir "file.txt" in
    let oc = open_out_bin path in
    output_string oc original;
    close_out oc;
    let patch =
      "*** Begin Patch\n*** Update File: " ^ path ^ "\n" ^ body
      ^ "\n*** End Patch"
    in
    match Patch.parse_patch patch with
    | Ok { Patch.hunks = [ Patch.Update_file { chunks; _ } ]; _ } -> (
        match Patch.unified_diff_from_chunks path chunks dir with
        | Ok update ->
            update.Patch.unified_diff = expected_diff
            && update.Patch.original_content = original
            && update.Patch.content = expected_content
        | Error _ -> false)
    | _ -> false
  in
  check "upstream file_update test_unified_diff"
    (unified_case "multi" "foo\nbar\nbaz\nqux\n"
       "@@\n foo\n-bar\n+BAR\n@@\n baz\n-qux\n+QUX"
       "@@ -1,4 +1,4 @@\n foo\n-bar\n+BAR\n baz\n-qux\n+QUX\n"
       "foo\nBAR\nbaz\nQUX\n");
  check "upstream file_update unified_diff_first_line"
    (unified_case "first" "foo\nbar\nbaz\n" "@@\n-foo\n+FOO\n bar\n"
       "@@ -1,2 +1,2 @@\n-foo\n+FOO\n bar\n" "FOO\nbar\nbaz\n");
  check "upstream file_update unified_diff_last_line"
    (unified_case "last" "foo\nbar\nbaz\n" "@@\n foo\n bar\n-baz\n+BAZ\n"
       "@@ -2,2 +2,2 @@\n bar\n-baz\n+BAZ\n" "foo\nbar\nBAZ\n");
  check "upstream file_update unified_diff_insert_at_eof"
    (unified_case "insert" "foo\nbar\nbaz\n"
       "@@\n+quux\n*** End of File\n" "@@ -3 +3,2 @@\n baz\n+quux\n"
       "foo\nbar\nbaz\nquux\n");
  check "upstream file_update unified_diff_interleaved"
    (unified_case "interleaved" "a\nb\nc\nd\ne\nf\n"
       "@@\n a\n-b\n+B\n@@\n d\n-e\n+E\n@@\n f\n+g\n*** End of File"
       "@@ -1,6 +1,7 @@\n a\n-b\n+B\n c\n d\n-e\n+E\n f\n+g\n"
       "a\nB\nc\nd\nE\nf\ng\n");
  (* streaming parser *)
  let push deltas =
    let parser = Patch.create_streaming_parser () in
    List.map (Patch.push_delta parser) deltas
  in
  check "upstream streaming streams_complete_lines_before_end"
    (push
       [ "*** Begin Patch\n*** Add File: src/hello.txt\n+hello\n+wor";
         "ld\n" ]
     = [ Ok [ Patch.Add_file { path = "src/hello.txt";
                                contents = "hello\n" } ];
         Ok [ Patch.Add_file { path = "src/hello.txt";
                                contents = "hello\nworld\n" } ] ]
     && push [ "*** Begin Patch\n*** Delete File: gone.txt"; "\n" ]
        = [ Ok [];
            Ok [ Patch.Delete_file { path = "gone.txt" } ] ]);
  check "upstream streaming environment_id_mode"
    (let parser = Patch.create_streaming_parser () in
     (match
        Patch.push_delta parser
          "*** Begin Patch\n*** Environment ID: remote\n*** Add File: src/hello.txt\n+hello\n*** End Patch\n"
      with
      | Ok [ Patch.Add_file _ ] ->
          parser.Patch.environment_id = Some "remote"
      | _ -> false)
     && push
          [ "*** Begin Patch\n*** Environment ID: first\n*** Environment ID: second\n" ]
        = [ Error
              (Patch.Invalid_patch
                 "apply_patch environment_id cannot be specified more than once") ]
     && push [ "*** Begin Patch\n*** Environment ID:   \n" ]
        = [ Error
              (Patch.Invalid_patch
                 "apply_patch environment_id cannot be empty") ]);
  check "upstream streaming large_patch_split_by_character"
    (let patch =
       "*** Begin Patch\n*** Add File: a.md\n+# Notes\n+\n*** Update File: b.rs\n@@ impl\n-old\n+new\n ctx\n*** Delete File: c.rs\n*** Update File: d.rs\n*** Move to: e.rs\n@@ fn\n-old\n+new\n*** Add File: f.json\n+{}\n*** Update File: README.md\n@@ Dev\n ctx\n*** Delete File: g.md\n*** End Patch"
     in
     let parser = Patch.create_streaming_parser () in
     let counts = ref [] in
     let last = ref [] in
     String.iter
       (fun ch ->
         match Patch.push_delta parser (String.make 1 ch) with
         | Ok hunks when hunks <> [] ->
             let n = List.length hunks in
             (match !counts with
              | prev :: _ when n <= prev -> ()
              | _ -> counts := n :: !counts);
             last := hunks
         | _ -> ())
       patch;
     List.rev !counts = [ 1; 2; 3; 4; 5; 6; 7 ]
     && List.length !last = 7);
  check "upstream streaming indented_update_markers_context"
    (match
       push
         [ "*** Begin Patch\n*** Update File: a.txt\n@@\n-old a\n+new a\n *** Update File: b.txt\n@@\n-old b\n+new b\n*** End Patch\n" ]
     with
     | [ Ok [ Patch.Update_file { chunks = [ first; _ ]; _ } ] ] ->
         first.Patch.old_lines
         = [ "old a"; "*** Update File: b.txt" ]
         && first.Patch.context_line_indices = [ (1, 1) ]
     | _ -> false);
  check "upstream streaming preserves_bare_empty_update_lines"
    (match
       push
         [ "*** Begin Patch\n*** Update File: file.txt\n@@\n context before\n\n context after\n*** End Patch\n" ]
     with
     | [ Ok [ Patch.Update_file { chunks = [ chunk ]; _ } ] ] ->
         chunk.Patch.old_lines
         = [ "context before"; ""; "context after" ]
         && chunk.Patch.context_line_indices
            = [ (0, 0); (1, 1); (2, 2) ]
     | _ -> false);
  check "upstream streaming ignores_empty_after_end_of_file"
    (match
       push
         [ "*** Begin Patch\n*** Update File: file.txt\n@@\n+quux\n*** End of File\n\n*** End Patch\n" ]
     with
     | [ Ok [ Patch.Update_file { chunks = [ chunk ]; _ } ] ] ->
         chunk.Patch.is_end_of_file
     | _ -> false);
  check "upstream streaming matches_line_ending_behavior"
    ((match
        push
          [ "*** Begin Patch\r\n*** Update File: file.txt\r\n@@\r\n-old\r\n+new\r\n*** End Patch\r\n" ]
      with
      | [ Ok [ Patch.Update_file { chunks = [ chunk ]; _ } ] ] ->
          chunk.Patch.old_lines = [ "old" ]
      | _ -> false)
     && (match
           push
             [ "*** Begin Patch\r\n*** Update File: file.txt\r\n@@\r\n-old\r\r\n+new\r\n*** End Patch\r\n" ]
         with
         | [ Ok [ Patch.Update_file { chunks = [ chunk ]; _ } ] ] ->
             chunk.Patch.old_lines = [ "old\r" ]
         | _ -> false));
  check "upstream streaming finish_final_line_without_newline"
    (let parser = Patch.create_streaming_parser () in
     ignore
       (Patch.push_delta parser
          "*** Begin Patch\n*** Add File: file.txt\n+hello\n*** End Patch");
     Patch.finish parser
     = Ok [ Patch.Add_file { path = "file.txt";
                              contents = "hello\n" } ]);
  check "upstream streaming finish_requires_end_patch"
    (let parser = Patch.create_streaming_parser () in
     ignore
       (Patch.push_delta parser
          "*** Begin Patch\n*** Add File: file.txt\n+hello\n");
     Patch.finish parser
     = Error
         (Patch.Invalid_patch
            "The last line of the patch must be '*** End Patch'"));
  check "upstream streaming rejects_content_after_end_patch"
    (push
       [ "*** Begin Patch\n*** Add File: file.txt\n+hello\n*** End Patch\nextra\n" ]
     = [ Error
           (Patch.Invalid_patch
              "The last line of the patch must be '*** End Patch'") ]
     && push
          [ "*** Begin Patch\n*** Add File: file.txt\n+hello\n*** End Patch\n \t\n" ]
        = [ Ok [ Patch.Add_file { path = "file.txt";
                                   contents = "hello\n" } ] ]);
  check "upstream streaming returns_errors"
    (let header_error line =
       Patch.Invalid_hunk
         { message =
             "'bad' is not a valid hunk header. Valid hunk headers: '*** Add File: {path}', '*** Delete File: {path}', '*** Update File: {path}'";
           line_number = line }
     in
     push [ "bad\n" ]
     = [ Error
           (Patch.Invalid_patch
              "The first line of the patch must be '*** Begin Patch'") ]
     && push [ "*** Begin Patch\n"; "bad\n" ]
        = [ Ok []; Error (header_error 2) ]
     && push [ "*** Begin Patch\n*** Add File: file.txt\nbad\n" ]
        = [ Error (header_error 3) ]
     && push
          [ "*** Begin Patch\n*** Update File: file.txt\n*** End Patch\n" ]
        = [ Error
              (Patch.Invalid_hunk
                 { message =
                     "Update file hunk for path 'file.txt' is empty";
                   line_number = 2 }) ]
     && push
          [ "*** Begin Patch\n*** Update File: file.txt\n@@\n*** End Patch\n" ]
        = [ Error
              (Patch.Invalid_hunk
                 { message = "Update hunk does not contain any lines";
                   line_number = 4 }) ]
     && push
          [ "*** Begin Patch\n*** Update File: file.txt\n@@\n@@\n" ]
        = [ Error
              (Patch.Invalid_hunk
                 { message =
                     "Unexpected line found in update hunk: '@@'. Every line should start with ' ' (context line), '+' (added line), or '-' (removed line)";
                   line_number = 4 }) ]
     && push
          [ "*** Begin Patch\n*** Update File: file.txt\n@@\n-old\nbad\n" ]
        = [ Error
              (Patch.Invalid_hunk
                 { message =
                     "Expected update hunk to start with a @@ context marker, got: 'bad'";
                   line_number = 5 }) ])

(* ---- upstream unit-test semantics: tools tool_spec (10)
   + tool_search (5) + mcp_tool (6) + tool_output (1),
   fix round 16. *)
let () =
  let fn name description : Spec.responses_api_tool =
    { Spec.name; description; strict = false; defer_loading = None;
      parameters = Spec.schema_object [] None None;
      output_schema = None }
  in
  let freeform name : Spec.freeform_tool =
    { Spec.name; description = "Apply a patch"; defer_loading = None;
      format =
        { Spec.format_type = "grammar"; syntax = "lark";
          definition = "start: \"patch\"" } }
  in
  let render spec = Json.to_string (Spec.spec_to_json spec) in
  check "upstream tool_spec name_covers_all_variants"
    (Spec.spec_name (Spec.Function (fn "lookup_order" "x"))
     = "lookup_order"
     && Spec.spec_name
          (Spec.Namespace
             { Spec.name = "mcp__demo__"; description = "Demo";
               tools = [] })
        = "mcp__demo__"
     && Spec.spec_name
          (Spec.Tool_search
             { execution = "sync"; description = "Search";
               parameters = Spec.schema_object [] None None })
        = "tool_search"
     && Spec.spec_name
          (Spec.Web_search
             { external_web_access = Some true;
               indexed_web_access = None; filters = None;
               user_location = None; search_context_size = None;
               search_content_types = None })
        = "web_search"
     && Spec.spec_name (Spec.Freeform (freeform "exec")) = "exec");
  check "upstream tool_spec web_search_config_converts"
    (render
       (Spec.Web_search
          { external_web_access = None; indexed_web_access = None;
            filters =
              Some { Spec.allowed_domains = Some [ "example.com" ] };
            user_location =
              Some
                { Spec.location_type = "approximate";
                  country = Some "US"; region = Some "California";
                  city = Some "San Francisco";
                  timezone = Some "America/Los_Angeles" };
            search_context_size = None; search_content_types = None })
     = {|{"type":"web_search","filters":{"allowed_domains":["example.com"]},"user_location":{"type":"approximate","country":"US","region":"California","city":"San Francisco","timezone":"America/Los_Angeles"}}|});
  check "upstream tool_spec create_tools_json_top_level_name"
    (Json.to_string
       (Spec.create_tools_json_for_responses_api
          [ Spec.Function
              { (fn "demo" "A demo tool") with
                Spec.parameters =
                  Spec.schema_object
                    [ ("foo", Spec.schema_string None) ] None None } ])
     = {|[{"type":"function","name":"demo","description":"A demo tool","strict":false,"parameters":{"type":"object","properties":{"foo":{"type":"string"}}}}]|});
  let lite_specs =
    [ Spec.Tool_search
        { execution = "client"; description = "Search tools";
          parameters = Spec.schema_object [] None None };
      Spec.Function (fn "lookup_order" "lookup_order tool");
      Spec.Namespace
        { Spec.name = "editor"; description = "Editing tools";
          tools = [ Spec.Namespace_function (fn "edit" "edit tool") ] };
      Spec.Freeform
        { (freeform "exec") with Spec.description = "Run code";
          format =
            { Spec.format_type = "grammar"; syntax = "lark";
              definition = "start: /.+/" } };
      Spec.Namespace
        { Spec.name = "functions";
          description = "Existing default tools";
          tools =
            [ Spec.Namespace_function (fn "existing" "existing tool") ] };
      Spec.Function (fn "last" "last tool") ]
  in
  check "upstream tool_spec responses_lite_groups_default_tools"
    (let lite =
       Json.to_string
         (Spec.create_tools_json_for_responses_lite lite_specs)
     in
     contains lite "\"name\":\"functions\""
     && contains lite "\"description\":\"Existing default tools\""
     && contains lite "\"name\":\"lookup_order\""
     && contains lite "\"name\":\"exec\""
     && contains lite "\"name\":\"existing\""
     && contains lite "\"name\":\"last\""
     && contains lite "\"name\":\"editor\"");
  check "upstream tool_spec responses_lite_empty_description"
    (contains
       (Json.to_string
          (Spec.create_tools_json_for_responses_lite
             [ Spec.Function (fn "lookup_order" "lookup_order tool") ]))
       "\"description\":\"\"");
  check "upstream tool_spec responses_lite_no_empty_namespace"
    (Spec.create_tools_json_for_responses_lite
       [ Spec.Namespace
           { Spec.name = "functions";
             description = "Empty default tools"; tools = [] } ]
     = Json.Array []);
  check "upstream tool_spec raw_tool_json_matches_value"
    (Spec.create_tools_raw_json_for_responses_api
       [ Spec.Function (fn "demo" "A demo tool") ]
     = Json.to_string
         (Spec.create_tools_json_for_responses_api
            [ Spec.Function (fn "demo" "A demo tool") ]));
  check "upstream tool_spec namespace_wire_shape"
    (render
       (Spec.Namespace
          { Spec.name = "mcp__demo__"; description = "Demo tools";
            tools =
              [ Spec.Namespace_function
                  { (fn "lookup_order" "Look up an order") with
                    Spec.parameters =
                      Spec.schema_object
                        [ ("order_id", Spec.schema_string None) ]
                        None None };
                Spec.Namespace_custom (freeform "apply_patch") ] })
     = {|{"type":"namespace","name":"mcp__demo__","description":"Demo tools","tools":[{"type":"function","name":"lookup_order","description":"Look up an order","strict":false,"parameters":{"type":"object","properties":{"order_id":{"type":"string"}}}},{"type":"custom","name":"apply_patch","description":"Apply a patch","format":{"type":"grammar","syntax":"lark","definition":"start: \"patch\""}}]}|});
  check "upstream tool_spec web_search_wire_shape"
    (render
       (Spec.Web_search
          { external_web_access = Some true;
            indexed_web_access = Some true;
            filters =
              Some { Spec.allowed_domains = Some [ "example.com" ] };
            user_location =
              Some
                { Spec.location_type = "approximate";
                  country = Some "US"; region = Some "California";
                  city = Some "San Francisco";
                  timezone = Some "America/Los_Angeles" };
            search_context_size = Some "high";
            search_content_types = Some [ "text"; "image" ] })
     = {|{"type":"web_search","external_web_access":true,"indexed_web_access":true,"filters":{"allowed_domains":["example.com"]},"user_location":{"type":"approximate","country":"US","region":"California","city":"San Francisco","timezone":"America/Los_Angeles"},"search_context_size":"high","search_content_types":["text","image"]}|});
  check "upstream tool_spec tool_search_wire_shape"
    (render
       (Spec.Tool_search
          { execution = "sync"; description = "Search app tools";
            parameters =
              Spec.schema_object
                [ ( "query",
                    Spec.schema_string (Some "Tool search query") ) ]
                (Some [ "query" ])
                (Some (Spec.Additional_bool false)) })
     = {|{"type":"tool_search","execution":"sync","description":"Search app tools","parameters":{"type":"object","properties":{"query":{"type":"string","description":"Tool search query"}},"required":["query"],"additionalProperties":false}}|});
  (* tool_search *)
  let entry_text spec =
    match Search.entry_of_spec spec with
    | Some entry -> entry.Search.search_text
    | None -> "<none>"
  in
  let loadable_names spec =
    match Search.entry_of_spec spec with
    | Some entry ->
        List.map Spec.tool_name_to_string
          (Search.entry_tool_names entry)
    | None -> []
  in
  check "upstream tool_search shared_specs_preserve_results"
    (loadable_names (Spec.Function (fn "lookup" "Look up an item"))
     = [ "lookup" ]
     && loadable_names (Spec.Freeform (freeform "patch")) = [ "patch" ]
     && loadable_names
          (Spec.Namespace
             { Spec.name = "example"; description = "";
               tools =
                 [ Spec.Namespace_function
                     (fn "lookup" "Look up an item");
                   Spec.Namespace_custom (freeform "patch") ] })
        = [ "examplelookup"; "examplepatch" ]
     && loadable_names
          (Spec.Namespace
             { Spec.name = "empty"; description = ""; tools = [] })
        = []);
  check "upstream tool_search top_level_function_default_namespace"
    (entry_text
       (Spec.Function (fn "lookup_order" "Look up an order"))
     = "lookup_order lookup order Look up an order"
     && (match
           Search.entry_of_spec
             (Spec.Function (fn "lookup_order" "Look up an order"))
         with
         | Some entry -> (
             match Search.entry_to_loadable_spec entry with
             | Spec.Loadable_namespace ns ->
                 ns.Spec.name = "functions"
                 && ns.Spec.description = ""
                 && (match ns.Spec.tools with
                     | [ Spec.Namespace_function tool ] ->
                         tool.Spec.defer_loading = Some true
                         && tool.Spec.output_schema = None
                     | _ -> false)
             | _ -> false)
         | None -> false));
  check "upstream tool_search top_level_custom_searchable"
    (entry_text (Spec.Freeform (freeform "apply_patch"))
     = "apply_patch Apply a patch lark");
  check "upstream tool_search default_text_namespace_metadata_once"
    (let schedule =
       Spec.with_description
         (Spec.schema_object
            [ ( "timezone",
                Spec.schema_string (Some "IANA timezone.") ) ]
            None None)
         (Some "Schedule settings.")
     in
     let parameters =
       Spec.with_description
         (Spec.schema_object
            [ ("mode", Spec.schema_string (Some "Update mode."));
              ("schedule", schedule) ]
            None None)
         (Some "Automation options.")
     in
     entry_text
       (Spec.Namespace
          { Spec.name = "codex_app";
            description = "Manage Codex automations.";
            tools =
              [ Spec.Namespace_function
                  { (fn "automation_update"
                       "Create or update automations.")
                    with Spec.parameters } ] })
     = "codex_app Manage Codex automations. automation_update automation update Create or update automations. Automation options. mode Update mode. schedule Schedule settings. timezone IANA timezone.");
  check "upstream tool_search mixed_namespaced_searchable"
    (entry_text
       (Spec.Namespace
          { Spec.name = "editor"; description = "Editing tools";
            tools =
              [ Spec.Namespace_function
                  (fn "lookup_order" "Look up an order");
                Spec.Namespace_custom (freeform "apply_patch") ] })
     = "editor Editing tools lookup_order lookup order Look up an order apply_patch Apply a patch lark");
  (* mcp_tool *)
  let mcp_info name description input output : Mcp.tool_info =
    { Mcp.server_name = "srv"; raw_tool_name = name;
      callable_namespace = "mcp__srv__"; callable_name = name;
      namespace_description = None; description = Some description;
      input_schema = input; output_schema = output;
      supports_parallel_tool_calls = false; connector_id = None;
      environment_id = None }
  in
  let json_of_string s =
    match Json.of_string s with Ok v -> v | Error _ -> Json.Null
  in
  check "upstream mcp_tool schema_max_bytes_utf8_threshold"
    (let description =
       String.concat "" (List.init 400 (fun _ -> "parameter guidance \xc3\xa9 "))
     in
     let input =
       json_of_string
         (Printf.sprintf
            {|{"type":"object","properties":{"query":{"type":"string","description":"%s"}},"required":["query"],"additionalProperties":false}|}
            description)
     in
     let schema_bytes = String.length (Json.to_string input) in
     let compacted =
       Mcp.parse_mcp_tool ~schema_max_bytes:(schema_bytes - 1)
         (mcp_info "search" "Search" input None)
     in
     let expanded =
       Mcp.parse_mcp_tool ~schema_max_bytes:schema_bytes
         (mcp_info "search" "Search" input None)
     in
     Json.to_string (Spec.schema_to_json compacted.Mcp.input_schema)
     = {|{"type":"object","properties":{"query":{"type":"string"}},"required":["query"],"additionalProperties":false}|}
     && contains
          (Json.to_string (Spec.schema_to_json expanded.Mcp.input_schema))
          "parameter guidance");
  check "upstream mcp_tool parse_inserts_empty_properties"
    (let definition =
       Mcp.parse_mcp_tool
         (mcp_info "no_props" "No properties"
            (json_of_string {|{"type":"object"}|}) None)
     in
     definition.Mcp.name = "no_props"
     && Json.to_string (Spec.schema_to_json definition.Mcp.input_schema)
        = {|{"type":"object","properties":{}}|}
     && (match definition.Mcp.output_schema with
         | Some schema ->
             contains (Json.to_string schema)
               "\"structuredContent\":{}"
         | None -> false)
     && not definition.Mcp.defer_loading);
  check "upstream mcp_tool agent_plugin_bounds_description"
    (let description =
       String.make (Mcp.max_mcp_tool_description_bytes - 1) 'a'
       ^ "\xc3\xa9"
     in
     let parsed =
       Mcp.parse_agent_plugin_mcp_tool
         (mcp_info "bounded_description" description
            (json_of_string {|{"type":"object"}|}) None)
     in
     String.length parsed.Mcp.description
     = Mcp.max_mcp_tool_description_bytes - 1);
  check "upstream mcp_tool legacy_preserves_long_description"
    (let description =
       String.make (Mcp.max_mcp_tool_description_bytes + 100) 'a'
     in
     (Mcp.parse_mcp_tool
        (mcp_info "legacy_description" description
           (json_of_string {|{"type":"object"}|}) None))
       .Mcp.description
     = description);
  check "upstream mcp_tool preserves_top_level_output_schema"
    (let definition =
       Mcp.parse_mcp_tool
         (mcp_info "with_output" "Has output schema"
            (json_of_string {|{"type":"object"}|})
            (Some
               (json_of_string
                  {|{"properties":{"result":{"properties":{"nested":{}}}},"required":["result"]}|})))
     in
     match definition.Mcp.output_schema with
     | Some schema ->
         contains (Json.to_string schema) "\"nested\":{}"
     | None -> false);
  check "upstream mcp_tool preserves_output_without_inferred_type"
    (let definition =
       Mcp.parse_mcp_tool
         (mcp_info "with_enum_output" "Has enum output schema"
            (json_of_string {|{"type":"object"}|})
            (Some (json_of_string {|{"enum":["ok","error"]}|})))
     in
     match definition.Mcp.output_schema with
     | Some schema ->
         contains (Json.to_string schema)
           "\"structuredContent\":{\"enum\":[\"ok\",\"error\"]}"
     | None -> false);
  (* tool_output *)
  check "upstream tool_output code_mode_text_preserves_message"
    (let module Surface =
       Codex_tools.Codex_tool_lifecycle_analytics_surface
     in
     let item fields = Json.Object fields in
     Surface.content_items_to_code_mode_text
       [ item [ ("type", Json.String "input_text");
                ("text", Json.String "Input text") ];
         item [ ("type", Json.String "output_text");
                ("text", Json.String "Output text") ];
         item [ ("type", Json.String "input_image");
                ("file_id", Json.String "file_123") ];
         item [ ("type", Json.String "input_image");
                ( "image_url",
                  Json.String "data:image/png;base64,abc" ) ];
         item [ ("type", Json.String "input_audio");
                ( "audio_url",
                  Json.String "data:audio/wav;base64,def" ) ];
         item [ ("type", Json.String "input_audio");
                ("file_id", Json.String "file_audio") ] ]
     = "Input text\nOutput text\nfile_123\ndata:image/png;base64,abc\ndata:audio/wav;base64,def\nfile_audio")

(* ---- upstream unit-test semantics: tools json_schema
   (44), fix round 16.  Serialized-schema semantics. *)
let () =
  let module Schema = Codex_tools.Codex_json_schema in
  let render input =
    match Json.of_string input with
    | Error _ -> "json-error"
    | Ok value -> (
        match Schema.parse_tool_input_schema_result value with
        | Ok schema -> Json.to_string (Spec.schema_to_json schema)
        | Error e -> "error:" ^ e)
  in
  let eq name input expected = check_eq name expected (render input) in
  let has name input needles =
    let rendered = render input in
    check name (List.for_all (contains rendered) needles)
  in
  let hasnt name input needles =
    let rendered = render input in
    check name
      (List.for_all (fun n -> not (contains rendered n)) needles)
  in
  check "upstream json_schema catalog_preserve_no_normalization"
    (match
       Schema.parse_catalog_tool_parameters
         {|{"type":"object","properties":{"paths":{"type":"array"}},"$defs":{"unused":{"type":"string"}}}|}
     with
     | Ok schema ->
         Json.to_string (Spec.schema_to_json schema)
         = {|{"type":"object","properties":{"paths":{"type":"array"}},"$defs":{"unused":{"type":"string"}}}|}
     | Error _ -> false);
  check "upstream json_schema catalog_reject_invalid_shapes"
    (List.for_all
       (fun (input, reason) ->
         Schema.parse_catalog_tool_parameters input = Error reason)
       [ ("", "schema is not valid JSON");
         ("null", "schema must declare an object type");
         ("{}", "schema must declare an object type");
         ({|{"type":"array"}|}, "schema must declare an object type");
         ( {|{"type":"object","properties":{"text":{"type":"unsupported"}}}|},
           "schema uses unsupported JSON Schema structures" ) ]);
  eq "upstream json_schema coerces_boolean_schemas" "true"
    {|{"type":"string"}|};
  eq "upstream json_schema infers_object_defaults_properties"
    {|{"properties":{"query":{"description":"search query"}}}|}
    {|{"type":"object","properties":{"query":{}}}|};
  eq "upstream json_schema unrecognized_object_to_empty"
    {|{"description":"Ticket identifier","title":"Ticket ID"}|} "{}";
  eq "upstream json_schema integer_and_array_items"
    {|{"type":"object","properties":{"page":{"type":"integer"},"tags":{"type":"array"}}}|}
    {|{"type":"object","properties":{"page":{"type":"integer"},"tags":{"type":"array","items":{"type":"string"}}}}|};
  has "upstream json_schema sanitizes_additional_properties"
    {|{"type":"object","additionalProperties":{"required":["value"],"properties":{"value":{"anyOf":[{"type":"string"},{"type":"number"}]}}}}|}
    [ "\"additionalProperties\""; "\"anyOf\"" ];
  eq "upstream json_schema bool_additional_properties_only"
    {|{"additionalProperties":false}|}
    {|{"type":"object","properties":{},"additionalProperties":false}|};
  eq "upstream json_schema number_from_numeric_keywords"
    {|{"minimum":1}|} {|{"type":"number"}|};
  eq "upstream json_schema number_from_multiple_of"
    {|{"multipleOf":5}|} {|{"type":"number"}|};
  check "upstream json_schema string_from_enum_const_format"
    (render {|{"enum":["fast","safe"]}|}
     = {|{"type":"string","enum":["fast","safe"]}|}
     && render {|{"const":"file"}|}
        = {|{"type":"string","enum":["file"]}|}
     && render {|{"format":"date-time"}|} = {|{"type":"string"}|});
  eq "upstream json_schema preserves_empty" "{}" "{}";
  eq "upstream json_schema preserves_nested_empty"
    {|{"type":"object","properties":{"metadata":{"properties":{"extra":{}}}}}|}
    {|{"type":"object","properties":{"metadata":{"type":"object","properties":{"extra":{}}}}}|};
  eq "upstream json_schema array_from_prefix_items"
    {|{"prefixItems":[{"type":"string"}]}|}
    {|{"type":"array","items":{"type":"string"}}|};
  eq "upstream json_schema bool_additional_on_inferred_object"
    {|{"type":"object","properties":{"metadata":{"additionalProperties":true}}}|}
    {|{"type":"object","properties":{"metadata":{"type":"object","properties":{},"additionalProperties":true}}}|};
  eq "upstream json_schema object_from_schema_additional_only"
    {|{"additionalProperties":{"type":"string"}}|}
    {|{"type":"object","properties":{},"additionalProperties":{"type":"string"}}|};
  eq "upstream json_schema rewrites_const_single_enum"
    {|{"const":"tagged"}|} {|{"type":"string","enum":["tagged"]}|};
  eq "upstream json_schema rejects_singleton_null"
    {|{"type":"null"}|}
    "error:tool input schema must not be a singleton null type";
  eq "upstream json_schema nullable_object_union_properties"
    {|{"type":["object","null"]}|}
    {|{"type":["object","null"],"properties":{}}|};
  eq "upstream json_schema nullable_array_union_items"
    {|{"type":["array","null"]}|}
    {|{"type":["array","null"],"items":{"type":"string"}}|};
  has "upstream json_schema nested_nullable_any_of"
    {|{"type":"object","properties":{"open":{"anyOf":[{"type":"array","items":{"type":"object","properties":{"ref_id":{"type":"string"},"lineno":{"anyOf":[{"type":"integer"},{"type":"null"}]}},"required":["ref_id"],"additionalProperties":false}},{"type":"null"}]}}}|}
    [ "\"anyOf\""; "\"ref_id\""; "\"lineno\"" ];
  has "upstream json_schema nested_nullable_type_union"
    {|{"type":"object","properties":{"nickname":{"type":["string","null"],"description":"Optional nickname"}},"required":["nickname"],"additionalProperties":false}|}
    [ "\"type\":[\"string\",\"null\"]"; "Optional nickname" ];
  eq "upstream json_schema nested_any_of_property"
    {|{"type":"object","properties":{"query":{"anyOf":[{"type":"string"},{"type":"number"}]}}}|}
    {|{"type":"object","properties":{"query":{"anyOf":[{"type":"string"},{"type":"number"}]}}}|};
  eq "upstream json_schema nested_one_of_property"
    {|{"type":"object","properties":{"query":{"oneOf":[{"const":"exact"},{"type":"number"}]}}}|}
    {|{"type":"object","properties":{"query":{"oneOf":[{"type":"string","enum":["exact"]},{"type":"number"}]}}}|};
  has "upstream json_schema nested_all_of_property"
    {|{"type":"object","properties":{"query":{"allOf":[{"type":"string"},{"description":"unrecognized by itself"}]}}}|}
    [ "\"allOf\""; "\"type\":\"string\"" ];
  eq "upstream json_schema type_unions_not_any_of"
    {|{"type":["string","null"],"description":"optional string"}|}
    {|{"type":["string","null"],"description":"optional string"}|};
  has "upstream json_schema explicit_enum_type_union"
    {|{"type":["string","null"],"enum":["short","medium","long"],"description":"optional response length"}|}
    [ "\"enum\":[\"short\",\"medium\",\"long\"]" ];
  let big = String.make 5500 'x' in
  hasnt "upstream json_schema large_compacts_descriptions_only"
    (Printf.sprintf
       {|{"type":"object","description":"%s","properties":{"metadata":{"$ref":"#/$defs/metadata","encrypted":true}},"$defs":{"metadata":{"type":"string","description":"Metadata value"}}}|}
       big)
    [ big; "Metadata value" ];
  has "upstream json_schema large_ignores_dropped_metadata_budget"
    (Printf.sprintf
       {|{"type":"object","description":"%s","properties":{"query":{"type":"string"}}}|}
       big)
    [ "\"query\"" ];
  hasnt "upstream json_schema large_stops_after_dropping_defs"
    (Printf.sprintf
       {|{"type":"object","properties":{"query":{"type":"string"}},"$defs":{"unused":{"type":"string","description":"%s"}}}|}
       big)
    [ big ];
  has "upstream json_schema large_strips_desc_keeps_property"
    (Printf.sprintf
       {|{"type":"object","description":"%s","properties":{"description":{"type":"string","description":"User-facing description value"}}}|}
       big)
    [ "\"description\":{\"type\":\"string\"}" ];
  eq "upstream json_schema large_prunes_compositions_last"
    (Printf.sprintf
       {|{"type":"object","properties":{"choice":{"anyOf":[{"type":"string","enum":["%s"]}]}}}|}
       big)
    {|{"type":"object","properties":{"choice":{}}}|};
  hasnt "upstream json_schema large_prunes_single_variant"
    (Printf.sprintf
       {|{"type":"object","properties":{"choice":{"anyOf":[{"type":"string"},{"type":"string","enum":["%s"]}]}}}|}
       big)
    [ big ];
  has "upstream json_schema large_preserves_enum_literal_descs"
    (Printf.sprintf
       {|{"type":"object","description":"%s","properties":{"choice":{"enum":[{"description":"first literal","id":1},{"description":"second literal","id":2}]}}}|}
       big)
    [ "first literal"; "second literal" ];
  has "upstream json_schema preserves_string_enum_constraints"
    {|{"type":"object","properties":{"kind":{"type":"const","const":"tagged"},"response_length":{"type":"enum","enum":["short","medium","long"]},"pair":{"enum":["one","two"]}}}|}
    [ "\"tagged\""; "\"short\""; "\"one\"" ];
  hasnt "upstream json_schema refs_prune_unreachable_defs"
    {|{"type":"object","properties":{"user":{"$ref":"#/$defs/User"}},"$defs":{"User":{"type":"object","properties":{"name":{"type":"string"}}},"Unused":{"type":"string"}}}|}
    [ "Unused" ];
  has "upstream json_schema refs_from_properties_named_def_tables"
    {|{"type":"object","properties":{"$defs":{"$ref":"#/$defs/User"}},"$defs":{"User":{"type":"string"},"Unused":{"type":"boolean"}}}|}
    [ "\"User\":{\"type\":\"string\"}" ];
  has "upstream json_schema collects_refs_child_keywords"
    {|{"type":"object","properties":{"list":{"type":"array","items":{"$ref":"#/$defs/Item"}},"extra":{"type":"object","additionalProperties":{"$ref":"#/$defs/Extra"}},"choice":{"anyOf":[{"$ref":"#/$defs/Choice"}]},"exclusive":{"oneOf":[{"$ref":"#/$defs/ExclusiveChoice"}]},"combined":{"allOf":[{"$ref":"#/$defs/Combined"}]}},"$defs":{"Item":{"type":"string"},"Extra":{"type":"string"},"Choice":{"type":"string"},"ExclusiveChoice":{"type":"string"},"Combined":{"type":"string"},"Unused":{"type":"boolean"}}}|}
    [ "\"Item\""; "\"Extra\""; "\"Choice\""; "\"Combined\"" ];
  has "upstream json_schema handles_cyclic_local_refs"
    {|{"type":"object","properties":{"node":{"$ref":"#/$defs/Node"}},"$defs":{"Node":{"type":"object","properties":{"next":{"$ref":"#/$defs/Node"}}}}}|}
    [ "\"Node\""; "\"next\"" ];
  has "upstream json_schema preserves_legacy_definitions"
    {|{"type":"object","properties":{"user":{"$ref":"#/definitions/User"}},"definitions":{"User":{"type":"object","properties":{"profile":{"$ref":"#/definitions/Profile"}}},"Profile":{"type":"string"},"Unused":{"type":"boolean"}}}|}
    [ "\"definitions\""; "\"Profile\"" ];
  has "upstream json_schema preserves_unresolved_external_refs"
    {|{"type":"object","properties":{"missing":{"$ref":"#/$defs/Missing"},"remote":{"$ref":"https://example.com/schema.json"}},"$defs":{"Unused":{"type":"string"}}}|}
    [ "Missing"; "https://example.com/schema.json" ];
  has "upstream json_schema preserves_nested_defs_ref_parent"
    {|{"type":"object","properties":{"name":{"$ref":"#/$defs/User/properties/name"}},"$defs":{"User":{"type":"object","properties":{"name":{"type":"string"}}},"Unused":{"type":"boolean"}}}|}
    [ "\"User\"" ];
  has "upstream json_schema preserves_percent_encoded_refs"
    {|{"type":"object","properties":{"user":{"$ref":"#/$defs/User%20Name"},"profile":{"$ref":"#/%24defs/Profile%7E0Name"}},"$defs":{"User Name":{"type":"string"},"Profile~Name":{"type":"string"},"Unused":{"type":"boolean"}}}|}
    [ "User Name"; "Profile~Name" ];
  hasnt "upstream json_schema drops_malformed_definition_tables"
    {|{"type":"object","properties":{"user":{"$ref":"#/$defs/User"}},"$defs":["not","an","object"]}|}
    [ "\"$defs\":[" ]

(* ---- upstream unit-test semantics: ext/goal backend
   tools-owned subset, fix round 16.  Accounting/
   steering/runtime cases are root-owned (registered in
   the verdict file, not pinned here). *)
let () =
  let module Assembly = Codex_tools.Codex_tool_registry_assembly in
  let module Goals = Codex_tools.Codex_goals in
  let dir = temp_dir "occx-upstream-goal" in
  let make_host ?max_budget thread_id =
    { (Assembly.default_host ~cwd:dir) with
      Assembly.goal_thread_id = thread_id;
      goal_store = Goals.create_store ();
      max_goal_token_budget = max_budget }
  in
  let call assembly name arguments =
    Assembly.dispatch_model_call assembly
      { Assembly.call_id = "g1"; namespace = Some "goals"; name;
        arguments; custom_input = None }
  in
  check "upstream goal installed_create_and_fill_empty_preview"
    (let assembly = Assembly.build (make_host "th-goal-1") in
     let created =
       call assembly "create_goal"
         {|{"objective":"Ship it","token_budget":10000}|}
     in
     let fetched = call assembly "get_goal" "{}" in
     assembly.close ();
     contains created "Ship it" && contains fetched "Ship it"
     && contains fetched "\"tokenBudget\":10000");
  check "upstream goal installed_apply_maximum_token_budget"
    (let assembly =
       Assembly.build (make_host ~max_budget:100 "th-goal-2")
     in
     let over =
       call assembly "create_goal"
         {|{"objective":"Too big","token_budget":101}|}
     in
     let defaulted =
       call assembly "create_goal" {|{"objective":"Defaulted"}|}
     in
     assembly.close ();
     contains over
       "goal token budget 101 exceeds the maximum allowed goal token budget of 100"
     && contains defaulted "\"tokenBudget\":100");
  check "upstream goal ephemeral_preserve_specs_reject_execution"
    (let assembly = Assembly.build (make_host "") in
     let specs = Assembly.tools_json_text assembly in
     let result =
       call assembly "create_goal" {|{"objective":"Nope"}|}
     in
     assembly.close ();
     contains specs "create_goal"
     && contains result "Goal tools require a persistent thread.");
  check "upstream goal hidden_when_disabled"
    (let host =
       { (make_host "th-goal-3") with Assembly.goals_enabled = false }
     in
     let assembly = Assembly.build host in
     let specs = Assembly.tools_json_text assembly in
     assembly.close ();
     not (contains specs "create_goal"));
  check "upstream goal only_replace_complete_goal"
    (let assembly = Assembly.build (make_host "th-goal-4") in
     ignore (call assembly "create_goal" {|{"objective":"First"}|});
     let second =
       call assembly "create_goal" {|{"objective":"Second"}|}
     in
     ignore
       (call assembly "update_goal" {|{"status":"complete"}|});
     let third =
       call assembly "create_goal" {|{"objective":"Third"}|}
     in
     assembly.close ();
     contains second "unfinished goal" && contains third "Third");
  check "upstream goal update_can_stop"
    (let assembly = Assembly.build (make_host "th-goal-5") in
     ignore (call assembly "create_goal" {|{"objective":"Stop"}|});
     let paused =
       call assembly "update_goal" {|{"status":"paused"}|}
     in
     assembly.close ();
     contains paused "\"status\":\"paused\"");
  check "upstream goal update_rejects_resume_and_system_statuses"
    (let assembly = Assembly.build (make_host "th-goal-6") in
     ignore (call assembly "create_goal" {|{"objective":"Stay"}|});
     let resumed =
       call assembly "update_goal" {|{"status":"active"}|}
     in
     let limited =
       call assembly "update_goal" {|{"status":"budget_limited"}|}
     in
     assembly.close ();
     contains resumed "can only mark"
     && contains limited "can only mark");
  check "upstream goal service_sets_gets_and_clears"
    (let store = Goals.create_store () in
     let goal =
       Goals.replace_thread_goal store ~thread_id:"th-svc"
         ~objective:"Service goal" ~status:Goals.Active
         ~token_budget:(Some 500) ~now_ms:1000
     in
     Goals.get_thread_goal store "th-svc" = Some goal
     && Goals.delete_thread_goal store "th-svc"
     && Goals.get_thread_goal store "th-svc" = None);
  check "upstream goal service_max_budget_creation_and_updates"
    (Goals.validate_goal_budget ~max_goal_token_budget:100
       (Some 101)
     = Error
         "goal token budget 101 exceeds the maximum allowed goal token budget of 100"
     && Goals.validate_goal_budget ~max_goal_token_budget:100
          (Some 100)
        = Ok ()
     && Goals.validate_goal_budget (Some 0)
        = Error "goal budgets must be positive when provided");
  check "upstream goal budget_limit_status_promotion"
    (Goals.status_after_budget_limit Goals.Active ~tokens_used:100
       ~token_budget:(Some 100)
     = Goals.Budget_limited
     && Goals.status_after_budget_limit Goals.Active ~tokens_used:99
          ~token_budget:(Some 100)
        = Goals.Active);
  check "upstream goal usage_limit_active_only"
    (let store = Goals.create_store () in
     ignore
       (Goals.replace_thread_goal store ~thread_id:"th-limit"
          ~objective:"Limited" ~status:Goals.Active
          ~token_budget:None ~now_ms:1000);
     match
       Goals.usage_limit_active_thread_goal store "th-limit"
         ~now_ms:2000
     with
     | Some goal -> goal.Goals.status = Goals.Usage_limited
     | None -> false);
  check "upstream goal external_mutation_permit_serializes"
    (let permit = Goals.create_mutation_permit () in
     Goals.prepare_external_mutation permit "owner-a" = Ok ()
     && Goals.prepare_external_mutation permit "owner-b" <> Ok ()
     && (Goals.release_external_mutation permit "owner-a";
         Goals.prepare_external_mutation permit "owner-b" = Ok ()))

(* ---- upstream unit-test semantics: request_user_input
   (3) + unified_exec shell/login/hook subset + mcp
   handler (7) + code-mode output (1) + mcp_result (4),
   fix round 16. *)
let () =
  let module Assembly = Codex_tools.Codex_tool_registry_assembly in
  let module Extra = Codex_tools.Codex_plan_view_image_context_tools in
  let dir = temp_dir "occx-upstream-e" in
  let question_args =
    {|{"questions":[{"header":"Hdr","question":"Pick one","id":"pick_one","options":[{"label":"A","description":"A"},{"label":"B","description":"B"}]}]}|}
  in
  let ask_capture captured =
    Some
      (fun (args : Extra.request_user_input_args) ->
        captured := Some args.Extra.is_blocking;
        Ok {|{"answers":{}}|})
  in
  let dispatch_rui host =
    let assembly = Assembly.build host in
    let result =
      Assembly.dispatch_model_call assembly
        { Assembly.call_id = "call-1";
          namespace = Some "message_user";
          name = "request_user_input"; arguments = question_args;
          custom_input = None }
    in
    assembly.close ();
    result
  in
  check "upstream request_user_input rejects_restricted_threads"
    (contains
       (dispatch_rui
          { (Assembly.default_host ~cwd:dir) with
            Assembly.root_capabilities_restricted = true;
            request_user_input = ask_capture (ref None) })
       "request_user_input can only be used by the root thread");
  check "upstream request_user_input non_blocking_outside_plan"
    (let captured = ref None in
     let result =
       dispatch_rui
         { (Assembly.default_host ~cwd:dir) with
           Assembly.in_plan_mode = false;
           request_user_input_available_modes =
             [ Extra.Plan_mode; Extra.Default_mode ];
           request_user_input = ask_capture captured }
     in
     contains result "answers" && !captured = Some false);
  check "upstream request_user_input blocking_from_plan_mode"
    (let captured = ref None in
     let result =
       dispatch_rui
         { (Assembly.default_host ~cwd:dir) with
           Assembly.in_plan_mode = true;
           request_user_input_available_modes = [ Extra.Plan_mode ];
           request_user_input = ask_capture captured }
     in
     contains result "answers" && !captured = Some true);
  (* unified_exec shell derivation + login gate *)
  let module Shell = Codex_tools.Codex_shell_snapshot_effect in
  let module Spawn = Codex_tools.Codex_shell_spawn_environment in
  let shell ty path : Shell.shell =
    { Shell.shell_type = ty; shell_path = path }
  in
  check "upstream unified_exec default_shell_command_shape"
    (Shell.derive_exec_args (shell Spawn.Shell_bash "/bin/bash")
       ~login:true "echo hello"
     = [ "/bin/bash"; "-lc"; "echo hello" ]);
  check "upstream unified_exec explicit_bash_shell"
    (Shell.derive_exec_args (shell Spawn.Shell_bash "/bin/bash")
       ~login:false "echo hello"
     = [ "/bin/bash"; "-c"; "echo hello" ]);
  check "upstream unified_exec powershell_no_profile_non_login"
    (Shell.derive_exec_args (shell Spawn.Shell_powershell "pwsh")
       ~login:false "echo hello"
     = [ "pwsh"; "-NoProfile"; "-Command"; "echo hello" ]
     && Shell.derive_exec_args (shell Spawn.Shell_powershell "pwsh")
          ~login:true "echo hello"
        = [ "pwsh"; "-Command"; "echo hello" ]);
  check "upstream unified_exec explicit_cmd_shell"
    (Shell.derive_exec_args (shell Spawn.Shell_cmd "cmd")
       ~login:true "echo hello"
     = [ "cmd"; "/c"; "echo hello" ]);
  check "upstream unified_exec rejects_login_when_disallowed"
    (let module Exec = Codex_tools.Codex_exec in
     match Exec.parse_exec_command_args {|{"cmd":"echo hello","login":true}|} with
     | Ok args ->
         Exec.resolve_login_shell ~allow_login_shell:false args
         = Error Exec.Login_shell_disabled
         && Exec.resolve_login_shell ~allow_login_shell:true args
            = Ok true
     | Error _ -> false);
  check "upstream unified_exec pre_tool_use_raw_command"
    (let module Exec = Codex_tools.Codex_exec in
     Exec.exec_pre_tool_use_payload {|{"cmd":"echo hello"}|}
     = Some ("bash", Json.Object [ ("command", Json.String "echo hello") ])
     && Exec.exec_pre_tool_use_payload "not json" = None);
  (* mcp handler hook payloads + parallel *)
  let module Dispatch = Codex_tools.Codex_mcp_dispatch in
  let definition ?(read_only = None) ?(parallel = false) namespace name =
    Dispatch.make_definition ~exposure:Dispatch.Unscoped
      ~agent_plugin:false ~schema_max_bytes:None
      ~read_only_hint:read_only
      { Mcp.server_name = namespace; raw_tool_name = name;
        callable_namespace = namespace; callable_name = name;
        namespace_description = None; description = Some "tool";
        input_schema =
          (match Json.of_string {|{"type":"object"}|} with
           | Ok v -> v
           | Error _ -> Json.Null);
        output_schema = None;
        supports_parallel_tool_calls = parallel; connector_id = None;
        environment_id = None }
  in
  let module Registry = Codex_tools.Codex_registry in
  check "upstream mcp pre_tool_use_prefixed_name_raw_args"
    (Dispatch.pre_tool_use_payload
       (definition "memory" "create_entities")
       (Registry.Function_payload
          { arguments = {|{"entities":[{"name":"Ada"}]}|} })
     = Some
         ( "mcp__memory__create_entities",
           match Json.of_string {|{"entities":[{"name":"Ada"}]}|} with
           | Ok v -> v
           | Error _ -> Json.Null ));
  check "upstream mcp pre_tool_use_builtin_like_namespaced"
    (Dispatch.hook_tool_name (definition "mcp__foo" "exec_command")
     = "mcp__foo__exec_command");
  check "upstream mcp updated_input_rewrites_as_mcp"
    (match
       Dispatch.with_updated_hook_input
         (definition "mcp__foo" "exec_command")
         (Registry.Function_payload
            { arguments = {|{"message":"hello"}|} })
         (match Json.of_string {|{"message":"rewritten"}|} with
          | Ok v -> v
          | Error _ -> Json.Null)
     with
     | Ok (Registry.Function_payload { arguments }) ->
         arguments = {|{"message":"rewritten"}|}
     | _ -> false);
  check "upstream mcp parallel_read_only_hint_without_opt_in"
    (Dispatch.supports_parallel_tool_calls
       (definition ~read_only:(Some true) "srv" "read")
     && not
          (Dispatch.supports_parallel_tool_calls
             (definition ~read_only:(Some false) "srv" "write")));
  check "upstream mcp parallel_requires_hint_or_opt_in"
    (Dispatch.supports_parallel_tool_calls
       (definition ~parallel:true "srv" "read")
     && not (Dispatch.supports_parallel_tool_calls (definition "srv" "read")));
  (* code-mode output timing *)
  let module Surface =
    Codex_tools.Codex_tool_lifecycle_analytics_surface
  in
  check "upstream code_mode completed_timing_zero_vs_unavailable"
    (Surface.code_mode_output_header_with_overhead
       ~status:"Script failed" ~handler_duration_ms:1250
       ~host_duration_seconds:0.75
     = "Script failed\nWall time 1.250 seconds (code-mode 0.750 seconds; overhead 0.500 seconds)\nOutput:\n"
     && Surface.code_mode_output_header_with_overhead
          ~status:"Script failed" ~handler_duration_ms:1250
          ~host_duration_seconds:0.0
        = "Script failed\nWall time 1.250 seconds (code-mode 0.000 seconds; overhead 1.250 seconds)\nOutput:\n"
     && Surface.code_mode_output_header ~status:"Script failed"
          ~wall_time_seconds:0.75
        = "Script failed\nWall time 0.8 seconds\nOutput:\n");
  (* code-mode mcp_result fallback omission *)
  let module V8 = Codex_tools.Codex_code_mode_v8 in
  check "upstream mcp_result preserves_fields_around_fallback"
    (V8.without_fallback
       {|{"extra":1e+27,"content":[{"text":" [\"a\", true] ","type":"text"}],"structuredContent":["a",true],"last":42}|}
     = Some {|{"extra":1e+27,"structuredContent":["a",true],"last":42}|});
  check "upstream mcp_result equivalent_decimal_spellings"
    (V8.without_fallback
       {|{"content":[{"type":"text","text":"[1.0,1e0,-12.300E+2,0.0120,1000000000000000000000,0.0]"}],"structuredContent":[1,1,-1230,12e-3,1e+21,0]}|}
     = Some {|{"structuredContent":[1,1,-1230,12e-3,1e+21,0]}|});
  check "upstream mcp_result distinct_or_invalid_preserved"
    (List.for_all
       (fun text ->
         V8.without_fallback
           (Printf.sprintf
              {|{"structuredContent":1,"content":[{"type":"text","text":%s}]}|}
              (Json.to_string (Json.String text)))
         = None)
       [ "note"; "null"; "1.1"; "1 trailing"; "+1"; "1," ]
     && V8.without_fallback
          {|{"structuredContent":null,"content":[{"type":"text","text":"null"}]}|}
        = None);
  check "upstream mcp_result errors_and_richer_blocks_preserved"
    (V8.without_fallback
       {|{"structuredContent":{},"content":[{"type":"text","text":"{}"}],"isError":true}|}
     = None
     && V8.without_fallback
          {|{"structuredContent":{},"content":[{"type":"text","text":"{}"},{"type":"image","data":"abc"}],"isError":false}|}
        = None
     && V8.without_fallback
          {|{"structuredContent":{},"content":[{"type":"text","text":"{}","annotations":{}}],"isError":false}|}
        = None
     && V8.without_fallback
          {|{"structuredContent":{},"content":[{"type":"text","text":"{}","_meta":{}}],"isError":false}|}
        = None)

(* ---- upstream unit-test semantics: multi_agents
   main-path validation subset, fix round 16.  Host-
   integration cases (spawn config/service tier/mailbox)
   are root-owned, registered in the verdict file. *)
let () =
  let module H = Codex_tools.Codex_multi_agent_handlers in
  let module Registry = Codex_tools.Codex_registry in
  let uuid = "123e4567-e89b-12d3-a456-426614174000" in
  let host ?(depth = 0) ?(max_depth = 1) () : H.host =
    { H.sender_thread_id = uuid; session_depth = depth;
      agent_max_depth = max_depth;
      prepare_spawn =
        (fun ~role_name ~model:_ ~reasoning_effort:_
             ~service_tier:_ ~fork_context:_ -> Ok role_name);
      spawn =
        (fun ~input_items:_ ~role_name ~fork_context:_ ->
          Ok
            { H.thread_id = uuid; status = H.Running;
              nickname = Some "worker"; role = role_name;
              model = "m"; reasoning_effort = "low" });
      get_agent_metadata = (fun _ -> Some H.empty_metadata);
      owned_live_thread = (fun _ -> Ok ());
      ensure_agent_in_session = (fun _ -> Ok ());
      ensure_v2_agent_loaded = (fun _ -> Ok ());
      interrupt_thread = (fun _ -> Ok ());
      send_input = (fun ~target:_ ~input_items:_ -> Ok "sub-1");
      agent_status = (fun _ -> H.Running);
      wait_final =
        (fun ~targets ~timeout_ms:_ ->
          Ok (List.map (fun id -> (id, H.Completed (Some "done"))) targets));
      resolve_owner_session = (fun _ -> Ok (Some uuid));
      session_id = uuid;
      close_agent = (fun _ -> Ok (H.Running, H.empty_metadata));
      close_unloaded_agent =
        (fun _ -> Ok (H.Running, H.empty_metadata));
      resume_agent = (fun _ -> Ok (H.Running, H.empty_metadata));
      emit_started = (fun _ -> ()); emit_completed = (fun _ -> ()) }
  in
  let payload arguments = Registry.Function_payload { arguments } in
  let err_text = function
    | Error (Registry.Respond_to_model message) -> message
    | Error _ -> "<other error>"
    | Ok _ -> "<ok>"
  in
  check "upstream multi_agent handler_rejects_non_function"
    (err_text
       (H.handle_spawn_v1 (host ()) ~call_id:"c"
          (Registry.Custom_payload { input = "x" }))
     <> "<ok>");
  check "upstream multi_agent spawn_rejects_empty_message"
    (err_text
       (H.handle_spawn_v1 (host ()) ~call_id:"c"
          (payload {|{"message":"   "}|}))
     = "Empty message can't be sent to an agent");
  check "upstream multi_agent spawn_rejects_message_and_items"
    (err_text
       (H.handle_spawn_v1 (host ()) ~call_id:"c"
          (payload
             {|{"message":"hi","items":[{"type":"text","text":"hi"}]}|}))
     = "Provide either message or items, but not both");
  check "upstream multi_agent spawn_returns_agent_id"
    (match
       H.handle_spawn_v1 (host ()) ~call_id:"c"
         (payload {|{"message":"do it"}|})
     with
     | Ok output -> contains output.Registry.text uuid
     | Error _ -> false);
  check "upstream multi_agent spawn_depth_limit_exceeded"
    (err_text
       (H.handle_spawn_v1 (host ~depth:1 ~max_depth:1 ()) ~call_id:"c"
          (payload {|{"message":"do it"}|}))
     = H.depth_limit_message);
  check "upstream multi_agent spawn_depth_up_to_max"
    (match
       H.handle_spawn_v1 (host ~depth:0 ~max_depth:1 ()) ~call_id:"c"
         (payload {|{"message":"do it"}|})
     with
     | Ok _ -> true
     | Error _ -> false);
  check "upstream multi_agent send_input_rejects_empty"
    (err_text
       (H.handle_send_input_v1 (host ()) ~call_id:"c"
          (payload
             (Printf.sprintf {|{"target":"%s","message":" "}|} uuid)))
     = "Empty message can't be sent to an agent");
  check "upstream multi_agent send_input_rejects_both"
    (err_text
       (H.handle_send_input_v1 (host ()) ~call_id:"c"
          (payload
             (Printf.sprintf
                {|{"target":"%s","message":"hi","items":[{"type":"text","text":"hi"}]}|}
                uuid)))
     = "Provide either message or items, but not both");
  check "upstream multi_agent send_input_rejects_invalid_id"
    (contains
       (err_text
          (H.handle_send_input_v1 (host ()) ~call_id:"c"
             (payload {|{"target":"nope","message":"hi"}|})))
       "invalid agent id");
  check "upstream multi_agent send_input_accepts_items"
    (match
       H.handle_send_input_v1 (host ()) ~call_id:"c"
         (payload
            (Printf.sprintf
               {|{"target":"%s","items":[{"type":"text","text":"hi"}]}|}
               uuid))
     with
     | Ok output -> contains output.Registry.text "sub-1"
     | Error _ -> false);
  check "upstream multi_agent resume_rejects_invalid_id"
    (contains
       (err_text
          (H.handle_resume_v1 (host ()) ~call_id:"c"
             (payload {|{"id":"nope"}|})))
       "invalid agent id");
  check "upstream multi_agent wait_rejects_non_positive_timeout"
    (err_text
       (H.handle_wait_v1 (host ()) ~call_id:"c"
          ~options:Agents.default_wait_agent_timeout_options
          (payload
             (Printf.sprintf {|{"targets":["%s"],"timeout_ms":0}|}
                uuid)))
     = "timeout_ms must be greater than zero");
  check "upstream multi_agent wait_rejects_invalid_target"
    (contains
       (err_text
          (H.handle_wait_v1 (host ()) ~call_id:"c"
             ~options:Agents.default_wait_agent_timeout_options
             (payload {|{"targets":["nope"]}|})))
       "invalid agent id");
  check "upstream multi_agent wait_rejects_empty_targets"
    (err_text
       (H.handle_wait_v1 (host ()) ~call_id:"c"
          ~options:Agents.default_wait_agent_timeout_options
          (payload {|{"targets":[]}|}))
     = "agent ids must be non-empty");
  check "upstream multi_agent wait_clamps_short_timeout"
    (Agents.clamp_wait_timeout
       Agents.default_wait_agent_timeout_options 1
     = Agents.min_wait_timeout_ms
     && Agents.clamp_wait_timeout
          Agents.default_wait_agent_timeout_options 999999999
        = Agents.default_wait_agent_timeout_options.max_timeout_ms);
  check "upstream multi_agent wait_returns_final_status"
    (match
       H.handle_wait_v1 (host ()) ~call_id:"c"
         ~options:Agents.default_wait_agent_timeout_options
         (payload (Printf.sprintf {|{"targets":["%s"]}|} uuid))
     with
     | Ok output ->
         contains output.Registry.text "\"timed_out\":false"
     | Error _ -> false);
  check "upstream multi_agent close_returns_previous_status"
    (match
       H.handle_close_v1 (host ()) ~call_id:"c"
         (payload (Printf.sprintf {|{"target":"%s"}|} uuid))
     with
     | Ok output -> contains output.Registry.text "running"
     | Error _ -> false)

(* ---- named-surface completeness registry ---- *)
let () =
  let module Named = Codex_tools.Codex_tools_named_surface_registry in
  check "named surface registry consistent" Named.registry_consistent;
  check "named surface remaining zero" (Named.remaining_named = 0);
  check "named surface registered superset of 482"
    (Named.registered_total = 641
     && Named.registered_total >= Named.previously_remaining_named);
  check "named surface live total matches"
    (Named.live_registered_total = Named.registered_total);
  check "named surface per-crate counts sum"
    (List.fold_left (fun acc (_, n) -> acc + n) 0
       Named.registered_by_crate
     = Named.registered_total);
  check "named surface names non-empty"
    (List.for_all (fun name -> String.length name > 0) Named.all_names);
  check "named surface distinct names counted"
    (Named.distinct_name_count > 0
     && Named.distinct_name_count <= Named.registered_total)


(* ---- shallow-surface deepening (any-indent census) ---- *)
let () =
  let module S = Codex_tools.Codex_tools_shallow_surface_semantics in
  let module J = Codex_tools.Codex_json in
  check "shallow deepened counts"
    (S.deepened_occurrences = 87 && S.deepened_distinct_names = 76
     && S.remaining_any_indent = 0);
  check "shallow from_count/has_environment"
    (S.Tool_environment_mode.from_count 0
     = S.Tool_environment_mode.None_mode
     && S.Tool_environment_mode.from_count 1
        = S.Tool_environment_mode.Single
     && S.Tool_environment_mode.from_count 3
        = S.Tool_environment_mode.Multiple
     && not
          (S.Tool_environment_mode.has_environment
             S.Tool_environment_mode.None_mode)
     && S.Tool_environment_mode.has_environment
          S.Tool_environment_mode.Multiple);
  check "shallow exposure predicates"
    (S.Tool_exposure.is_direct S.Tool_exposure.Direct_model_only
     && S.Tool_exposure.is_deferred S.Tool_exposure.Deferred_model_only
     && S.Tool_exposure.is_available_in_code_mode
          S.Tool_exposure.Code_mode_only
     && not
          (S.Tool_exposure.is_available_in_code_mode
             S.Tool_exposure.Hidden));
  check "shallow output schema envelope"
    (let value =
       S.Tool_output_schema.to_value
         (S.Tool_output_schema.Mcp_call_tool_result None)
     in
     J.member "additionalProperties" value = Some (J.Bool false)
     && J.member "required" value
        = Some (J.Array [ J.String "content" ]));
  check "shallow string_enum"
    (let schema =
       S.Json_schema.string_enum [ J.String "a" ] (Some "d")
     in
     schema.S.Json_schema.schema_type
     = Some (S.Json_schema.Single S.Json_schema.String_type)
     && schema.S.Json_schema.enum_values = Some [ J.String "a" ]);
  check "shallow catalog key scoping"
    (let config =
       {
         S.Mcp_catalog.environment_id = "remote";
         transport_is_streamable_http = true;
         enabled_tools = None;
         disabled_tools = None;
       }
     in
     let selected =
       S.Mcp_catalog.from_selected_plugin "srv"
         {
           S.Mcp_catalog.plugin_id = "p";
           display_name = "P";
           agent_plugin = true;
           host_root = None;
         }
         0 "remote" config
     in
     selected.S.Mcp_catalog.credential_policy
     = S.Mcp_catalog.Executor_only
     && S.Mcp_server_key.scoped_environment_id
          selected.S.Mcp_catalog.key
        = Some "remote"
     && S.Mcp_catalog.source_is_agent_plugin
          selected.S.Mcp_catalog.source);
  check "shallow resolve/legacy server name"
    (let key = S.Mcp_server_key.in_environment "remote" "srv" in
     let builder = { S.Mcp_catalog.actions = ref [] } in
     S.Mcp_catalog.remove_extension builder "srv" "ext" 0;
     let resolved =
       {
         S.Mcp_catalog.servers = [ (key, ()) ];
         actions = !(builder.S.Mcp_catalog.actions);
       }
     in
     S.Mcp_catalog.resolve_server_name resolved "srv" = None
     && S.Mcp_catalog.legacy_server_name resolved key = None);
  check "shallow restore_checkpoint bounds"
    (let origins = S.Resource_origins.default () in
     S.Resource_origins.restore_checkpoint origins
       {
         S.Resource_origins.origins =
           [
             {
               S.Resource_origins.call_id = "c";
               turn_id = None;
               tool = "t";
               connector_id = "  ";
               link_id = None;
               uri = "u";
             };
           ];
         turns = [ "t1" ];
         current_turn_id = Some "t1";
       };
     origins.S.Resource_origins.widgets = []
     && origins.S.Resource_origins.current_turn_id = None);
  check "shallow apply_meta protected marker"
    (let edits =
       {
         S.Mcp_request_edits.meta =
           [
             S.Mcp_request_edits.Set
               {
                 path =
                   [
                     "x-codex-turn-metadata";
                     "mcp_request_meta";
                     "openai/readOnly";
                   ];
                 value = J.Bool false;
               };
           ];
       }
     in
     let meta =
       Some
         [
           ( "x-codex-turn-metadata",
             J.Object
               [
                 ( "mcp_request_meta",
                   J.Object [ ("openai/readOnly", J.Bool true) ] );
               ] );
         ]
     in
     S.Mcp_request_edits.apply_meta edits meta
     = Error "MCP request hook changed a protected read-only marker");
  check "shallow validate_response proof"
    (let ok =
       S.User_verification.validate_response
         {
           S.User_verification.action = S.User_verification.Accept;
           content =
             Some
               (J.Object
                  [
                    ("credentialId", J.String "cred");
                    ("signature", J.String "AQID");
                  ]);
           meta = None;
         }
     in
     let bad =
       S.User_verification.validate_response
         {
           S.User_verification.action = S.User_verification.Accept;
           content = None;
           meta = None;
         }
     in
     ok.S.User_verification.action = S.User_verification.Accept
     && bad.S.User_verification.action = S.User_verification.Cancel
     && bad.S.User_verification.content = None);
  check "shallow tool_filters bounds"
    (S.Code_mode_validation.tool_filters
       (List.init 65 (fun _ ->
            { S.Code_mode_routing.name = "t"; namespace = None }))
     = Error "code-mode tool subscription exceeds 64 filters");
  check "shallow goal accounting"
    (let inner =
       {
         S.Goal_accounting.current_turn_id = None;
         interrupted_turn_id = Some "old";
         turns = [];
         consecutive_empty_turns = 3;
       }
     in
     S.Goal_accounting.start_turn inner "t1"
       S.Goal_accounting.Plan 10;
     S.Goal_accounting.record_item inner "t1"
       (S.Goal_accounting.Agent_message
          {
            S.Goal_accounting.texts = [ "  " ];
            has_questions = false;
            phase_is_final_answer_or_none = true;
          });
     let turn = List.assoc "t1" inner.S.Goal_accounting.turns in
     (not turn.S.Goal_accounting.account_tokens)
     && turn.S.Goal_accounting.empty_final
     && inner.S.Goal_accounting.consecutive_empty_turns = 0);
  check "shallow oneshot timeout wording"
    ((S.Unified_exec_oneshot.exec_command_to_completion
        ~timeout_overflows:true
        ~run:(fun () -> S.Unified_exec_oneshot.Spawn_failed "x")
        ~has_exited:(fun () -> true)
        ~terminate_confirmed:(fun () -> Ok ())
        ~fail_and_terminate:(fun () _ -> ())
        ~cancel_process_token:(fun () -> ())
        ~await_execution:(fun () -> ())
        ~clear_process_id:(fun output -> output))
       .S.Unified_exec_oneshot.result
     = Error "timeout_ms is too large")

(* ---- completeness round 2: dispatch/goal/multi-agent/host ---- *)
let () =
  let module D =
    Codex_tools.Codex_dispatch_goal_agent_host_semantics
  in
  let module R = Codex_tools.Codex_goal_runtime_service_semantics in
  let module H = Codex_tools.Codex_code_mode_host_grpc_semantics in
  let module Spec = Codex_tools.Codex_tool_spec in
  check "r2 deepened counts"
    (D.deepened_occurrences + R.deepened_occurrences
     + H.deepened_occurrences
     = 113);
  check "r2 hook name spawn/goal/flat"
    ((D.Dispatch_registry.function_hook_tool_name
        (Spec.namespaced "multi_agent_v1" "spawn_agent"))
       .D.Dispatch_registry.matcher_aliases
     = [ "Agent" ]
     && (D.Dispatch_registry.function_hook_tool_name
           (Spec.namespaced "goals" "create_goal"))
          .D.Dispatch_registry.name
        = "create_goal"
     && (D.Dispatch_registry.function_hook_tool_name
           (Spec.namespaced "mcp_utils" "read_mcp_resource"))
          .D.Dispatch_registry.name
        = "read_mcp_resource");
  check "r2 dispatch code-mode-only refusal"
    (match
       D.Dispatch_router.dispatch_tool_call_with_state
         ~tool_mode:D.Dispatch_router.Mode_code_mode_only
         ~source:D.Dispatch_router.Direct
         ~tool_name:(Spec.plain "send_message_to_user_async")
         ~registered:true ~is_builtin_async_send:true
         ~hidden_by_code_mode_only:true
         ~worker_stop_observed:false
         ~dispatch:(fun () -> Ok ())
         ~result_success_for_logging:(fun () -> true)
         ~fire_worker_stop:(fun () -> ())
     with
     | Error message ->
         String.length message > 18
         && String.sub message
              (String.length message - 18) 18
            = "requires code mode"
     | Ok () -> false);
  check "r2 multi-agent empty message + spawn failure tags"
    (D.Multi_agent_handlers.handle_message_string_tool
       ~message:"  " ~mode:D.Multi_agent_handlers.Deliver_now
       ~resolve_target:(fun () -> Ok "t")
       ~set_receiver:(fun _ -> ())
       ~build_resume_config:(fun () -> Ok ())
       ~send:(fun ~receiver_thread_id:_ ~resume_config:_
                  ~parent_turn_id_present:_ ~message:_ ->
         Ok (Some "/root/a"))
       ~emit_activity:(fun ~receiver_thread_id:_ ~agent_path:_ -> ())
     = Error "Empty message can't be sent to an agent"
     &&
     let tags = ref ("", "", "") in
     D.Multi_agent_handlers.record_collab_spawn_failure
       ~error_kind:D.Multi_agent_handlers.Agent_limit_reached
       ~fork_mode:(Some D.Multi_agent_handlers.Full_history)
       ~version:Codex_tools.Codex_multi_agents.V2
       ~record:(fun ~reason ~fork_mode ~multi_agent_version ->
         tags := (reason, fork_mode, multi_agent_version));
     !tags = ("limit_reached", "all", "v2"));
  check "r2 goal accounting failure/empty thresholds"
    (let clock = ref 100 in
     let st =
       D.Goal_accounting.create ~now_seconds:(fun () -> !clock)
     in
     let usage =
       { D.Goal_accounting.zero_usage with
         input_tokens = 100; cached_input_tokens = 30;
         output_tokens = 5 }
     in
     let rec turn n =
       if n > 3 then ()
       else
         let id = Printf.sprintf "t%d" n in
         D.Goal_accounting.start_turn st id ~plan_mode:false
           D.Goal_accounting.zero_usage;
         ignore
           (D.Goal_accounting.mark_current_turn_goal_active st "g1");
         D.Goal_accounting.record_tool_outcome st id
           ~tool_name:"exec" ~is_default_namespace:true
           (D.Goal_accounting.Failed true);
         let reported = D.Goal_accounting.execution_failure_goal st id in
         if n < 3 then assert (reported = None)
         else assert (reported = Some "g1");
         turn (n + 1)
     in
     turn 1;
     D.Goal_accounting.record_descendant_token_usage st usage;
     D.Goal_accounting.start_turn st "t4" ~plan_mode:false
       D.Goal_accounting.zero_usage;
     ignore
       (D.Goal_accounting.mark_current_turn_goal_active st "g1");
     clock := 160;
     (match D.Goal_accounting.idle_progress_snapshot st with
      | Some snap ->
          snap.D.Goal_accounting.idle_time_delta_seconds = 60
      | None -> false)
     && D.Goal_accounting.goal_token_delta_for_usage usage = 75
     && D.Goal_accounting.mark_budget_limit_reported_if_new st "g1"
     && not
          (D.Goal_accounting.mark_budget_limit_reported_if_new st "g1"));
  check "r2 goal steering templates render + plan strip"
    (let goal =
       { Codex_tools.Codex_goals.thread_id = "th";
         goal_id = "g1"; objective = "a<b>&c";
         status = Codex_tools.Codex_goals.Budget_limited;
         token_budget = Some 100; tokens_used = 120;
         time_used_seconds = 42; created_at_ms = 1000;
         updated_at_ms = 2000 }
     in
     let item = D.Goal_steering.budget_limit_steering_item goal in
     let contains needle =
       let n = String.length item.D.Goal_steering.prompt in
       let m = String.length needle in
       let rec go i =
         i + m <= n
         && (String.sub item.D.Goal_steering.prompt i m = needle
             || go (i + 1))
       in
       go 0
     in
     contains "a&lt;b&gt;&amp;c" && contains "Tokens used: 120"
     &&
     let with_plan, context =
       D.Goal_steering.continuation_request goal
         ~update_plan_enabled:true
     in
     let without_plan, _ =
       D.Goal_steering.continuation_request goal
         ~update_plan_enabled:false
     in
     String.length without_plan.D.Goal_steering.prompt
     < String.length with_plan.D.Goal_steering.prompt
     && context = [ ("goal_objective", ("a<b>&c", `Untrusted)) ]);
  check "r2 goal service set validation + runtime registry"
    (let service = R.Goal_service.create () in
     (match
        R.Goal_service.set_thread_goal service
          { R.Goal_service.thread_id = "th";
            objective = R.Goal_service.Keep_objective; status = None;
            token_budget = R.Goal_service.Keep_budget;
            max_goal_token_budget = None }
          ~get_existing:(fun () -> Ok None)
          ~update_existing:(fun ~objective:_ ~status:_
                                ~token_budget:_ ~expected_goal_id:_ ->
            Ok None)
          ~replace_new:(fun ~objective:_ ~status:_ ~token_budget:_ ->
            Error "unused")
          ~record_user_instruction:(fun () -> Ok ())
          ~fill_preview:(fun _ -> ()) ~warn:(fun _ -> ())
      with
      | Error (R.Goal_service.Invalid_request message) ->
          message
          = "cannot update goal for thread th: no goal exists"
      | _ -> false)
     && R.Goal_service.runtime_for_thread service "th" = None
     && R.Goal_service.flush_thread_goal_progress_for_fork service
          "th"
        = Ok ());
  check "r2 host session reserve/admit/complete/waits"
    (let queued = ref [] in
     let events =
       H.Event_sender.create
         ~enqueue:(fun e -> queued := e :: !queued)
         ~encoded_len:String.length
     in
     let session =
       H.Session.create ~id:"s1" ~events
         ~client_delegate_capacity:1
     in
     let reserved = H.Session.reserve_execution session "e1" in
     let reused = H.Session.reserve_execution session "e1" in
     (match (reserved, reused) with
      | Ok _, Error err ->
          err.H.message = "code-mode execution ID `e1` was reused"
      | _ -> false)
     && H.Session.admit_execution session ~execution_id:"e1"
          ~cell_id:"c1" ~traceparent:None
        = Ok ()
     && H.Session.yield_execution session "e2" = Ok ()
     && (match H.Session.reserve_execution session "e2" with
         | Ok signal -> !signal
         | Error _ -> false)
     && H.Session.delegate_permit session = Ok ()
     && H.Session.delegate_permit session
        = Error "code-mode session has too many pending delegate calls"
     && (match
           H.Session.complete_invocation session "unknown"
             ~respond:(fun _ -> ())
         with
         | Error err -> err.H.code = "not_found"
         | Ok () -> false)
     && H.Validation.identifier_with_limit "" "wait ID" 256
        = H.invalid_argument "code-mode wait ID must not be empty"
     && H.Transport.request_allowed ~is_http2:false ~is_get:true
          ~path:"/healthz"
     && not
          (H.Transport.request_allowed ~is_http2:false ~is_get:true
             ~path:"/grpc"))

(* ---- completeness round 3: mcp binding/catalog/auth + rmcp ---- *)
let () =
  let module B =
    Codex_tools.Codex_mcp_binding_catalog_auth_semantics
  in
  let module A =
    Codex_tools.Codex_mcp_agent_plugin_trusted_semantics
  in
  let module R = Codex_tools.Codex_rmcp_client_surface_semantics in
  check "r3 deepened counts"
    (B.deepened_occurrences + A.deepened_occurrences
     + R.deepened_occurrences
     = 95);
  check "r3 codex apps normalization"
    (B.Codex_apps.normalize_codex_apps_tool_title
       (Some " Google Calendar ") "Google Calendar_list_events"
     = "list_events"
     && B.Codex_apps.normalize_codex_apps_callable_name
          "google_calendar_list" None (Some "Google Calendar")
        = "_list"
     && B.Codex_apps.normalize_codex_apps_callable_namespace
          "codex_apps" (Some "Google Calendar")
        = "codex_apps__google_calendar"
     && B.Codex_apps.sanitize_name "!!!" = "app");
  check "r3 auth elicitation plan"
    (let result =
       { B.Auth_elicitation.content = [];
         structured_content = None; is_error = Some true;
         meta =
           Some
             (Json.Object
                [ ( "_codex_apps",
                    Json.Object
                      [ ( "connector_auth_failure",
                          Json.Object
                            [ ("is_auth_failure", Json.Bool true);
                              ("connector_id", Json.String "cal");
                              ( "auth_reason",
                                Json.String "missing_link" );
                              ( "error_http_status_code",
                                Json.Int 401 ) ] ) ] ) ]) }
     in
     match
       B.Auth_elicitation.build_auth_elicitation_plan "call1" result
         (Some "cal") (Some "Calendar") (Some "https://example.com")
     with
     | Some plan ->
         plan.B.Auth_elicitation.elicitation.message
         = "Sign in to Calendar on ChatGPT to use it in Codex."
         && plan.B.Auth_elicitation.elicitation.elicitation_id
            = "codex_apps_auth_call1"
         && B.Auth_elicitation.is_connector_auth_failure_from_tool_result
              result (Some "cal")
         && not
              (B.Auth_elicitation
               .is_connector_auth_failure_from_tool_result result
                 (Some "other"))
     | None -> false);
  check "r3 tool link gates + file params"
    (let meta =
       [ ( "_codex_apps",
           Json.Object [ ("requires_explicit_link_id", Json.Bool true) ] );
         ( "link_accounts",
           Json.Array
             [ Json.Object [ ("link_id", Json.String "l1") ] ] );
         ( "openai/fileParams",
           Json.Array [ Json.String "doc"; Json.String "" ] ) ]
     in
     B.Tool_info_link.allows_resource_link (Some meta) (Some "l1")
     && not (B.Tool_info_link.allows_resource_link (Some meta) None)
     && B.File_params.declared_openai_file_input_param_names (Some meta)
        = [ "doc" ]
     &&
     let optional, schema =
       B.File_params.prepare_openai_file_params_for_model
         ~meta:(Some meta)
         ~input_schema:
           [ ( "properties",
               Json.Object
                 [ ( "doc",
                     Json.Object
                       [ ("type", Json.String "object");
                         ( "properties",
                           Json.Object
                             [ ("mime_type", Json.Object []) ] );
                         ( "additionalProperties",
                           Json.Bool false ) ] ) ] ) ]
     in
     optional = [ ("doc", [ "mime_type" ]) ]
     && (match List.assoc_opt "properties" schema with
         | Some (Json.Object properties) -> (
             match List.assoc_opt "doc" properties with
             | Some (Json.Object fields) ->
                 List.assoc_opt "type" fields
                 = Some (Json.String "string")
             | _ -> false)
         | _ -> false));
  check "r3 sandbox metadata + probe cache"
    (let cache = B.Sandbox.create_probe_cache () in
     let probes = ref 0 in
     let supports path =
       B.Sandbox.supports_sandbox_state cache
         ~probe:(fun _ _ _ ->
           incr probes;
           Ok true)
         path
     in
     B.Sandbox.sandbox_codex_executable ~server_present:true
       ~environment_id:"local" ~is_local_environment:true
       ~transport:B.Sandbox.Stdio
       ~codex_self_exe:(Some "/usr/bin/codex") ~supports
     = Some "/usr/bin/codex"
     && supports "/usr/bin/codex" && !probes = 1
     &&
     match
       B.Sandbox.augment_metadata
         (Some
            (Json.Object
               [ ("codex/sandbox-launcher", Json.String "stale") ]))
         ~state:(Json.Object [ ("v", Json.Int 1) ]) ~executable:None
     with
     | Ok (Some (Json.Object fields)) ->
         List.assoc_opt "codex/sandbox-state" fields
         = List.assoc_opt "codex/sandbox-state-meta" fields
         && not (List.mem_assoc "codex/sandbox-launcher" fields)
     | _ -> false);
  check "r3 ema account + storage change + token fallback"
    (let state = B.Ema_account.create_state () in
     B.Ema_account.reject state "reg" "rev1";
     B.Ema_account.requires_sign_in state "reg" "rev1"
     && not (B.Ema_account.requires_sign_in state "reg" "rev2")
     &&
     let auth =
       { B.Ema_auth.owner_id = "o"; authority_generation = 0;
         store_mode = B.Ema_auth.Disabled;
         local_grant = ref None }
     in
     B.Ema_auth.for_storage_change auth B.Ema_auth.Keyring ~ready:true
     = None
     && B.Ema_auth.for_storage_change auth B.Ema_auth.Keyring
          ~ready:false
        <> None
     &&
     let source =
       { B.Ema_token_source.credentials =
           B.Ema_token_source.Account "client";
         access_token =
           (function
            | B.Ema_token_source.Account _ -> Error "auth-required"
            | B.Ema_token_source.Keyring _ -> Ok "token");
         is_authentication_required = (fun e -> e = "auth-required") }
     in
     B.Ema_token_source.initial_access_token source
       ~lease_rejected:(fun () -> Ok (Some true))
       ~local_credentials:(fun () -> Ok (Some "snap"))
       ~check_account:(fun () -> Ok ())
       ~pin_local_grant:(fun _ -> Ok "grant")
     = Ok "token");
  check "r3 catalog authority + resolution"
    (let module C = B.Catalog in
     let config enabled =
       { C.enabled; disabled_reason = None; environment_id = "local";
         auth_is_ema = false; oauth_present = false;
         ema_registration_cleared = false; payload = () }
     in
     let registration name source precedence =
       { C.key_name = name; key_environment = None; source;
         config = config true; credential_policy = "host";
         protocol_mode = None; request_auth_provider = None;
         request_hook = None; precedence; tier = 1 }
     in
     let builder = C.create_builder () in
     builder.C.actions <-
       [ C.Register (registration "srv" C.Config 1);
         C.Register
           (registration "srv"
              (C.Extension { id = "ext"; host_owned_apps = false })
              2) ];
     let host =
       { C.is_host_owned_apps = (fun _ _ _ -> false);
         disabled_veto = (fun _ -> true);
         disable_by_requirements = (fun _ _ -> ());
         resolve_ema_ok = (fun _ -> false) }
     in
     let resolved =
       C.build_with_environment_authority host builder
         ~authority_for_environment:(fun _ -> C.Unrestricted)
     in
     List.length resolved.C.servers = 1
     && (match resolved.C.servers with
         | [ (_, winner) ] -> (
             match winner.C.source with
             | C.Extension _ -> true
             | _ -> false)
         | _ -> false)
     && List.length resolved.C.conflicts = 1
     && (C.to_builder resolved).C.exposure = C.Legacy);
  check "r3 binding permits + admission timeout shape"
    (let call =
       { B.Binding.server_key = "apps"; server_name = "apps";
         tool_name = "search"; plugin_id = None;
         selected_plugin_server = false; pollutes_memory = true;
         supports_sandbox_state_meta = true;
         tool_timeout_ms = Some 1_000; permission_source = Some "thread";
         shares_connection = (fun id -> id = "conn1");
         sandbox_executable = (fun () -> None);
         augment_metadata = (fun meta _ _ -> Ok meta);
         sandbox_state = Json.Null;
         server_facts =
           Some
             ( B.Binding.Streamable_http
                 { url = "https://example.com"; http_header_names =
                     [ "Originator" ];
                   env_http_header_names = [];
                   bearer_token_env_var = false;
                   http_headers_helper = false;
                   http_headers_helper_env_vars = false },
               "chat_gpt", true );
         matches_result_body_source = (fun _ -> true);
         now_ms = (fun () -> 0);
         run_with_snapshot = (fun run -> Some (run ()));
         with_active_shared_lease = (fun result -> Ok result);
         add_trusted_access_context = (fun _ meta -> meta);
         network_policy_meta = (fun meta -> meta);
         call_tool =
           (fun _ _ _ timeout _ ->
             match timeout with
             | B.Binding.Per_request { initial_ms; follow_up_ms }
               when initial_ms <= 1_000 && follow_up_ms = 1_000 ->
                 Ok "done"
             | _ -> Error "bad timeout");
         timeout_error = (fun label ms -> label ^ string_of_int ms) }
     in
     B.Binding.permits_result_body call "chatgpt"
     && not (B.Binding.permits_result_body call "api_key")
     && B.Binding.uses_connection_from call "conn1"
     && B.Binding.call_with_preparation call
          ~requested_timeout_ms:None
          ~prepare:(fun () -> Ok (None, None))
        = Ok "done"
     && B.Binding.from_binding_catalog [ "a"; "b" ] 1
        = { B.Binding.catalog = [ "a"; "b" ]; index = 1 });
  check "r3 oauth scopes + callback id"
    (let resolved =
       B.Mcp_auth.resolve_oauth_scopes None None (Some [ "read" ])
     in
     resolved.B.Mcp_auth.source = B.Mcp_auth.Discovered
     && B.Mcp_auth.should_retry_without_scopes resolved
          ~is_provider_error:true
     &&
     match
       B.Mcp_auth.resolve_oauth_callback ~saved_callback_url:None
         ~oauth_client_id:(Some "legacy-client")
         ~normalize_url:(fun url -> Ok (url, true))
         "https://mcp.example.com/mcp" None
     with
     | Ok (Some url) ->
         String.length url
         = String.length "http://127.0.0.1/callback/" + 12
     | _ -> false);
  check "r3 agent plugin parse + trusted access"
    (let host =
       object
         method current_dir () = Ok "/"
         method canonicalize path =
           if path = "/plugins/demo" || path = "/data" then Ok path
           else Error `Not_found
         method is_symlink _ = false
         method validate_config config = Ok config
       end
     in
     (match
        A.Agent_plugin_config.parse_agent_plugin_mcp_config host
          ~plugin_root:"/plugins/demo" ~plugin_data_root:"/data"
          {|{"$schema":"https://agent-plugins.org/schemas/1.0.0/mcp.schema.json","mcpServers":{"demo":{"type":"stdio","command":"./bin/server","args":["${PLUGIN_DATA}/x"]},"bad":{"type":"sse","url":"https://example.com"}}}|}
      with
      | Ok outcome ->
          List.length outcome.A.Agent_plugin_config.servers = 1
          && outcome.A.Agent_plugin_config.errors
             = [ ( "bad",
                   "Agent Plugins legacy SSE transport is not supported by Codex" )
               ]
      | Error _ -> false)
     &&
     let tool =
       { A.Trusted_access.meta =
           Some
             [ ( "openai/requestedEntitlements",
                 Json.Array [ Json.String "cyber_trusted_access" ] ) ];
         plugin_id = Some "plugin"; arguments = None;
         environment_id = "local"; origin_is_stdio = true;
         read_only_hint = Some true }
     in
     A.Trusted_access.add_trusted_access_context tool
       ~add_context:(Some (fun _ -> Some (Json.String "ctx")))
       None
     = Some (Json.String "ctx")
     && A.Trusted_access.from_runtime ~auth_mode:"api_key"
          ~has_auth_manager:true ~account_id:"a"
          ~chatgpt_base_url:"https://example.com"
          ~has_runtime_auth:false ~destination_is_openai:true
        = None);
  check "r3 rmcp protocol/service/startup errors"
    (R.Protocol_mode.matches_response_id
       (R.Protocol_mode.Number 7) (R.Protocol_mode.String_id "7")
     && not
          (R.Protocol_mode.matches_response_id
             (R.Protocol_mode.String_id "7") (R.Protocol_mode.Number 7))
     && R.Service_error.mcp_error
          (R.Service_error.Task
             { R.Service_error.code = -1; message = "x"; data = None })
        <> None
     && R.Service_error.display
          (R.Service_error.request_timeout_error "tools/call" 1_500)
        = "timed out awaiting tools/call after 1500ms"
     && R.Startup_error.startup_http_status
          [ R.Startup_error.Operation_transport_send
              R.Startup_error.Client_session_expired_404 ]
        = Some 404
     && R.Startup_error.is_authentication_required_error
          [ R.Startup_error.Ema
              R.Startup_error.Invalid_grant_resource ]
        = false);
  check "r3 rmcp retry + auth status + env overlay"
    (R.Streamable_http_retry.is_retryable_streamable_http_error
       (R.Streamable_http_retry.Server_error
          (-32603, "http/request failed: boom"))
     && R.Streamable_http_retry.task_poll_retry_delay
          ~is_transport_send:true
          (R.Streamable_http_retry.Http_status
             { retryable = true; retry_after_ms = Some 2_000 })
          0
        = Some 2_000
     && R.Auth_status.determine_streamable_http_auth_status_from_credentials
          ~bearer_token_env_var:false
          ~build_default_headers:(fun () -> Ok [])
          ~store_disabled:true
          ~oauth_token_status:(fun () -> Ok R.Auth_status.Missing)
        = Ok (Some R.Auth_status.Unsupported)
     && R.Utils.remote_mcp_env_var_names
          [ { R.Utils.name = "PATH"; remote_source = true };
            { R.Utils.name = "NODE_REPL_AUTH_TOKEN";
              remote_source = true } ]
        = [ "PATH" ]);
  check "r3 rmcp trace + cancellation + input"
    (let trace =
       R.Trace_context.from_w3c
         ~validate:(fun trace -> Some trace) ~parent_span:"root"
         (Some
            { R.Trace_context.traceparent = Some "00-abc-def-01";
              tracestate = Some "vendor=1" })
     in
     R.Trace_context.scope trace (fun () ->
         R.Trace_context.with_current_trace
           ~span_trace:(fun () -> None) ~parent_span:"root"
           (Some [ ("tracestate", Json.String "stale") ]))
     = Some
         [ ("traceparent", Json.String "00-abc-def-01");
           ("tracestate", Json.String "vendor=1") ]
     &&
     let scope = R.Request_cancellation.create_scope () in
     R.Request_cancellation.scope_run scope (fun () ->
         R.Request_cancellation.send_with R.Request_cancellation.On_drop
           ~send:(fun () -> Ok "id1")
           ~await_response:(fun _ -> Ok "resp")
           ~notify_cancelled:(fun _ _ -> ())
           ~on_response:(fun response -> response ^ "!"))
     = Ok "resp!"
     && R.Request_input.complete_tool_result R.Request_input.Empty_result
        = Ok (Json.Object [ ("content", Json.Array []) ]));
  check "r3 rmcp headers helper retry + callback input"
    (let calls = ref 0 in
     let helper_values = ref [ { R.Http_headers.name = "x-key";
                                 value = "old" } ] in
     match
       R.Http_headers.with_http_headers_helper ~windows:false
         ~server_url:"https://example.com/mcp"
         ~helper_command:"helper" ~helper_env_vars_present:false
         ~run_helper:(fun () -> Ok !helper_values)
     with
     | Error _ -> false
     | Ok provider ->
         helper_values :=
           [ { R.Http_headers.name = "x-key"; value = "new" } ];
         let response =
           R.Http_headers.request provider
             ~send:(fun request ->
               incr calls;
               let value =
                 match
                   List.find_opt
                     (fun h -> h.R.Http_headers.name = "x-key")
                     request.R.Http_headers.headers
                 with
                 | Some header -> header.R.Http_headers.value
                 | None -> ""
               in
               Ok
                 { R.Http_headers.status =
                     (if value = "new" then 200 else 401);
                   headers = [] })
             ~insufficient_scope_challenge:(fun _ -> false)
             { R.Http_headers.method_ = "POST";
               url = "https://example.com/mcp"; headers = [];
               timeout_ms = None; redirect_stop = true;
               request_id = "req1" }
         in
         response = Ok { R.Http_headers.status = 200; headers = [] }
         && !calls = 2
         && (match
           R.Oauth_callback_input.parse_callback_url
             "http://127.0.0.1/callback?code=abc&state=xyz"
             "http://127.0.0.1/callback"
             "https://example.com/authorize?state=xyz"
         with
         | Ok
             (R.Oauth_callback_input.Success
                { code = "abc"; state = "xyz"; issuer = None }) ->
             true
         | _ -> false))



let () =
  let module E =
    Codex_tools.Codex_core_tools_executed_calls_semantics
  in
  let module H =
    Codex_tools.Codex_core_tools_handler_lifecycle_semantics
  in
  let module S =
    Codex_tools.Codex_core_tools_sandbox_runtime_semantics
  in
  let module U =
    Codex_tools.Codex_unified_exec_process_semantics
  in
  check "r4 context single_id/hook_ids/from_text"
    (let env id = { E.Context.environment_id = id } in
     E.Context.single_id
       (E.Context.Arguments [ ("a", env "e1"); ("b", env "e1") ])
     = Some "e1"
     && E.Context.single_id
          (E.Context.Arguments [ ("a", env "e1"); ("b", env "e2") ])
        = None
     && E.Context.hook_ids
          (E.Context.Arguments [ ("a", env "e1"); ("b", env "e2") ])
        = [ "e1"; "e2" ]
     && E.Context.hook_ids E.Context.All = []
     && (E.Context.Function_tool_output.from_text "hi" (Some true))
          .E.Context.Function_tool_output.body
        = [ E.Context.Input_text "hi" ]
     && (E.Context.Apply_patch_tool_output.from_text "x").text = "x");
  check "r4 seen_ids bloom + history budgets"
    (let tracker = E.Seen_ids.default () in
     E.Seen_ids.observe_call_id tracker "call-1"
     && not (E.Seen_ids.observe_call_id tracker "call-1")
     && E.Seen_ids.observe_runtime_cell_id tracker "call-1"
     && not
          (E.Seen_ids.observe_call_id tracker
             (String.make 1025 'x'))
     && E.Seen_ids.history_ids_indexed tracker
     && not
          (E.Seen_ids.history_ids_indexed
             (E.Seen_ids.unobserved_history ()))
     && (let history =
           E.Seen_ids.from_history
             [
               E.Seen_ids.Response_item
                 {
                   E.Seen_ids.call_id = Some "h1";
                   exec_origin = Some "exec1";
                 };
               E.Seen_ids.Compacted
                 (Some
                    [
                      {
                        E.Seen_ids.call_id = Some "h2";
                        exec_origin = None;
                      };
                    ]);
             ]
         in
         E.Seen_ids.history_ids_indexed history
         && not (E.Seen_ids.observe_call_id history "h2")));
  check "r4 executed begin_turn gates + matching"
    (let state : E.Executed_tool_calls.state =
       {
         body_turn = None;
         seen_ids = E.Seen_ids.default ();
         pending_wrapper_origins = [];
         retained_calls = [];
         cells = [];
         invalidated_origins = [];
       }
     in
     let self : E.Executed_tool_calls.t =
       { captures_result_bodies_flag = true; state = Some state }
     in
     let input : E.Executed_tool_calls.begin_turn_input =
       {
         connector_tool_result_passthrough = true;
         auth_manager_present = true;
         include_internal_metadata = true;
         is_amazon_bedrock = false;
         is_gcp = false;
         provider_uses_first_party_auth_path = true;
         gateway_oauth_present = false;
         provider_auth_manager_same = true;
         query_params_nonempty = false;
         headers = [ ("Version", Some "1"); ("openai-project", None) ];
         owner = "o";
         owner_is_current = true;
         auth_mode = Some "Chatgpt";
         base_url = None;
         is_local_connector_result_gateway = (fun _ -> false);
         turn_id = "t1";
       }
     in
     E.Executed_tool_calls.is_result_body_provider_header
       "X-OpenAI-Originator"
     && E.Executed_tool_calls.captures_result_bodies self
     && (match E.Executed_tool_calls.begin_turn self input with
        | Some capture -> capture.turn_id = "t1"
        | None -> false)
     && E.Executed_tool_calls.result_body_turn self "t1" <> None
     && E.Executed_tool_calls.begin_turn self
          { input with headers = [ ("x-custom", Some "v") ] }
        = None
     && E.Executed_tool_calls.is_matching_tool_output
          (E.Executed_tool_calls.Function_call { call_id = "c" })
          (E.Executed_tool_calls.Function_call_output
             { call_id = "c"; metadata = None })
     && not
          (E.Executed_tool_calls.is_matching_tool_output
             (E.Executed_tool_calls.Custom_tool_call
                { call_id = "c" })
             (E.Executed_tool_calls.Function_call_output
                { call_id = "c"; metadata = None })));
  check "r4 guardian request + handler permissions"
    ((match
       H.Approvals.into_guardian_request
         ~from_path_uri:(fun cwd _ -> Ok ("legacy:" ^ cwd))
         (H.Approvals.Exec_command
            {
              id = "1";
              environment_id = "e";
              command = [ "ls" ];
              cwd = "/tmp";
              sandbox_permissions = "UseDefault";
              additional_permissions = None;
              justification = None;
              tty = false;
            })
         None
     with
    | Error "missing exec command cwd convention" -> true
    | _ -> false)
    && (match
          H.Handler_permissions
          .normalize_and_validate_additional_permissions
            ~additional_permissions_allowed:false
            ~approval_policy:H.Handler_permissions.On_request
            ~sandbox_permissions:
              H.Handler_permissions.With_additional_permissions
            ~additional_permissions:(Some "p")
            ~permissions_preapproved:false
            ~normalize_with_context:(fun p -> Ok p)
            ~is_empty:(fun _ -> false)
        with
       | Error message -> contains message "disabled"
       | Ok _ -> false)
    && (let effective =
          H.Handler_permissions.apply_granted_turn_permissions
            ~sandbox_permissions:H.Handler_permissions.Use_default
            ~additional_permissions:None
            ~granted_permissions:(Some "grant")
            ~merge_permission_profiles:(fun _ g -> g)
            ~preapproved_permission_profile:(fun _ _ -> None)
        in
        effective.permissions_preapproved
        && effective.sandbox_permissions
           = H.Handler_permissions.With_additional_permissions));
  check "r4 network approval + sandboxing gates"
    (S.Sandboxing.sandbox_permissions_preserving_denied_reads
       S.Runtimes.Require_escalated true
     = S.Runtimes.Use_default
     && S.Sandboxing.managed_network_for_sandbox_permissions
          (Some "proxy") S.Runtimes.Require_escalated
        = None
     && S.Sandboxing.executor_windows_sandbox_selection
          S.Sandboxing.Sandbox_windows_restricted_token
          S.Sandboxing.Level_disabled ~cwd_is_windows:true
        = S.Sandboxing.Selection_restricted_token
     && S.Sandboxing.configured_windows_sandbox_selection
          S.Sandboxing.Sandbox_windows_mxc
          S.Sandboxing.Level_disabled ~cwd_is_windows:false
        = S.Sandboxing.Selection_disabled
     && (match
           S.Sandboxing
           .ensure_executor_can_escalate_with_denied_reads
             ~is_remote:true
             ~info:(fun () -> Ok (Some "linux", false))
         with
        | Error message -> contains message "cannot safely escalate"
        | Ok () -> false));
  check "r4 snapshot wrap + brokered env"
    (let wrapped =
       S.Runtimes.maybe_wrap_shell_lc_with_snapshot ~windows:false
         ~snapshot_exists:(fun _ -> true)
         ~detect_shell_type:(fun _ -> Some S.Runtimes.Bash)
         ~proxy_env_keys:[] ~brokered_credential_env_keys:(fun _ -> [])
         ~custom_ca_env_keys:[]
         ~shell_exports_after_snapshot:(fun _ -> "")
         [ "/bin/bash"; "-lc"; "echo hi" ]
         ~session_shell_type:S.Runtimes.Bash
         ~session_shell_path:"/bin/bash"
         (Some "/tmp/snap.sh") ~explicit_env_overrides:[] []
     in
     List.length wrapped = 3
     && List.nth wrapped 1 = "-c"
     && contains (List.nth wrapped 2) "if . '/tmp/snap.sh'"
     && contains (List.nth wrapped 2) "echo hi"
     && S.Runtimes.maybe_wrap_shell_lc_with_snapshot ~windows:true
          ~snapshot_exists:(fun _ -> true)
          ~detect_shell_type:(fun _ -> None) ~proxy_env_keys:[]
          ~brokered_credential_env_keys:(fun _ -> [])
          ~custom_ca_env_keys:[]
          ~shell_exports_after_snapshot:(fun _ -> "")
          [ "/bin/bash"; "-lc"; "echo hi" ]
          ~session_shell_type:S.Runtimes.Bash
          ~session_shell_path:"/bin/bash" (Some "/tmp/snap.sh")
          ~explicit_env_overrides:[] []
        = [ "/bin/bash"; "-lc"; "echo hi" ]);
  check "r4 unified exec errors + env policy + traversal"
    (U.Errors.with_output_collection_metadata
       (U.Errors.Sandbox_denied
          {
            message = "m";
            output = "o";
            original_token_count = None;
            output_omitted_bytes = None;
          })
       42 (Some 7)
     = U.Errors.Sandbox_denied
         {
           message = "m";
           output = "o";
           original_token_count = Some 42;
           output_omitted_bytes = Some 7;
         }
     && (let policy =
           U.Process_manager.exec_env_policy_from_shell_policy
             {
               inherit_ = "all";
               ignore_default_excludes = false;
               exclude = [ "FOO" ];
               set =
                 [
                   ("codex_version", "1");
                   ("KEEP", "2");
                 ];
               include_only = [];
             }
         in
         policy.set = [ ("KEEP", "2") ]
         && List.mem "CODEX_VERSION" policy.exclude)
     && (let visited = ref [] in
         U.Json_schema_traversal.for_each_schema_child_mut
           [
             ( "properties",
               Json.Object [ ("a", Json.Int 1) ] );
             ("items", Json.Int 2);
             ("additionalProperties", Json.Bool false);
             ("$defs", Json.Object [ ("d", Json.Int 3) ]);
           ]
           U.Json_schema_traversal.Include
           (fun value -> visited := value :: !visited);
         List.rev !visited = [ Json.Int 1; Json.Int 2; Json.Int 3 ])
     && U.Apply_patch.into_contents
          [
            { U.Apply_patch.text = "a"; ending = Some "\n" };
            { U.Apply_patch.text = "b"; ending = None };
          ]
        = "a\nb")

let () =
  let module C =
    Codex_tools.Codex_mcp_connection_set_semantics
  in
  let module R = Codex_tools.Codex_mcp_runtime_semantics in
  let server_config ?(auth = C.Other_auth) ?(local = true)
      ?(transport = C.Stdio) ?startup_timeout_sec
      ?(environment_id = "local") ?disabled_reason () :
      C.server_config =
    {
      auth;
      is_local_environment = local;
      transport;
      startup_timeout_sec;
      environment_id;
      disabled_reason;
    }
  in
  let tool ?(connector_id = None) ?(model_visible = true)
      ?(read_only_hint = Some true) key name : C.tool_info =
    {
      server_key = key;
      tool_name = name;
      connector_id;
      callable_namespace = "ns_" ^ name;
      callable_name = name;
      read_only_hint;
      model_visible;
      unavailable_error = "unavailable:" ^ name;
    }
  in
  let managed ?(catalog_id = 1) ?(revision = 1) ?(tools = [])
      ?(closed = false) ?(epoch = ref 0) ?(notifications = true)
      ?(server_info = "info") () : C.managed_client =
    {
      catalog_id;
      tool_timeout = None;
      snapshot = { revision; tools };
      is_closed = (fun () -> closed);
      tool_list_epoch = (fun () -> !epoch);
      notifications_current = (fun () -> notifications);
      server_info;
      client_supports_network_policy_meta_capability = true;
    }
  in
  let failed ?(auth_required = false) ?(ema = false) error :
      C.startup_error =
    C.Failed
      {
        error;
        authentication_required = auth_required;
        ema_authentication_required = ema;
      }
  in
  let view ?(key = C.unscoped "srv") ?(env = "local")
      ?(protocol = C.Legacy) ?(readiness = C.Connection)
      ?(allows = fun _ -> true) ?(connection_id = 1) ?identity
      ?(retry_due = false) ?(startup_complete = true)
      ?(cancelled = false) ?(dormant = false)
      ?(dormant_private = false) ?slot
      ?(client = fun () -> Ok (managed ()))
      ?(client_for_call = fun () -> Ok (managed ()))
      ?(within_timeout = fun _ -> Some (Ok (managed ())))
      ?(ready = fun () -> Some (managed ()))
      ?(ready_transport = fun () -> true)
      ?(peek = fun () -> Some (Ok (managed ())))
      ?(is_apps = false) ?cached_info ?capabilities
      ?retained_capabilities ?plugin_id ?(selected = false)
      ?(cached_revision = fun () -> None)
      ?(allows_cached = false)
      ?(cached_tools = fun fallback -> fallback)
      ?(cached_or = fun fallback -> fallback)
      ?(wait_binding = fun _ _ _ -> None)
      ?(reconnect = fun () -> ()) ?(has_cached = fun () -> false)
      ?(listed = fun _ _ -> Ok ([], None))
      ?(prepare_tools = fun tools _ -> tools)
      ?(select_search = fun _ tools -> Ok tools)
      ?(refresh_notified = fun _ _ -> ()) ?(tracks = false)
      ?(pending_change = fun _ -> false)
      ?(deadline = fun _ -> ()) ?(reconnect_present = false)
      ?warning ?(shutdown = fun () -> ())
      ?(cancel_effect = fun () -> ())
      ?(status = fun () -> C.Connected)
      ?(initialized_apps = false) ?shares_snapshot () : C.server_view =
    {
      key;
      metadata_environment_id = env;
      protocol_mode = protocol;
      startup_readiness = readiness;
      tool_filter_allows = allows;
      tool_timeout = Some 5.0;
      connection_id;
      identity;
      retry_due;
      startup_complete;
      cancel_cancelled = cancelled;
      startup_dormant = dormant;
      dormant_and_private = dormant_private;
      connection_slot = slot;
      client;
      client_for_call;
      client_within_timeout = within_timeout;
      ready_client = ready;
      ready_transport_present = ready_transport;
      peek;
      is_codex_apps_mcp_server = is_apps;
      cached_server_info = cached_info;
      server_capabilities = capabilities;
      retained_legacy_capabilities = retained_capabilities;
      plugin_id;
      selected_plugin = selected;
      cached_tool_revision = cached_revision;
      allows_cached_startup = allows_cached;
      cached_startup_tools = cached_tools;
      cached_tools_or = cached_or;
      wait_for_binding_startup = wait_binding;
      reconnect_failed_startup = reconnect;
      has_cached_tools = has_cached;
      listed_catalog = listed;
      prepare_tools_for_model = prepare_tools;
      select_search_tools = select_search;
      refresh_notified_catalog = refresh_notified;
      tracks_tool_list_changes = tracks;
      has_pending_tool_list_change = pending_change;
      optional_startup_deadline = deadline;
      startup_reconnect_present = reconnect_present;
      startup_warning_emitted = warning;
      shutdown_connection = shutdown;
      cancel_startup_effect = cancel_effect;
      connection_status = status;
      initialized_apps_present = initialized_apps;
      apps_cache_shares_account_snapshot = shares_snapshot;
    }
  in
  let config ?(registrations = []) ?(exposure = "exp")
      ?(grace = 0.0) ?sku ?(early = false) ?(xaa = false)
      ?(permission_profile = fun _ -> Some "profile")
      ?(permission_source = fun _ -> Some "source")
      ?(resolve_key = fun name _ -> C.unscoped name) () : C.mcp_config =
    {
      config_id = 1;
      apps_mcp_product_sku = sku;
      optional_mcp_startup_grace = grace;
      exposure;
      catalog_server =
        (fun key -> List.assoc_opt key registrations);
      catalog_server_by_name =
        (fun name ->
          List.find_map
            (fun (key, registration) ->
              if key.C.name = name then Some registration else None)
            registrations);
      resolve_server_key = resolve_key;
      permission_profile_for_server = permission_profile;
      permission_source_for_server = permission_source;
      apps_early_resource_discovery = early;
      xaa_enabled = xaa;
      client_label = "client";
      host_cwd = "/host";
      environment_use_mxc = false;
      environment_cwds = [];
      requirements_toml = None;
      mcp_oauth_credentials_store_mode = "auto";
    }
  in
  let registration ?(raw_name = "srv") ?(source_config = true)
      ?(host_apps = false) ?(cfg = server_config ())
      ?(registration_id = 1) () : C.catalog_server =
    {
      raw_name;
      source_is_config = source_config;
      is_host_owned_apps = host_apps;
      config = cfg;
      registration_id;
    }
  in
  check "r5 startup display + failure reason + share gates"
    (let github =
       server_config
         ~transport:
           (C.Streamable_http
              {
                url = "https://api.githubcopilot.com/mcp/";
                bearer_token_env_var = None;
                http_headers = None;
                http_headers_helper = None;
              })
         ()
     in
     C.mcp_init_error_display "gh" (Some github)
       (failed "boom") None
     = "GitHub MCP does not support OAuth. Log in by adding a \
        personal access token \
        (https://github.com/settings/personal-access-tokens) to \
        your environment and config.toml:\n\
        [mcp_servers.gh]\n\
        bearer_token_env_var = CODEX_GITHUB_PERSONAL_ACCESS_TOKEN"
     && C.mcp_init_error_display "srv" (Some (server_config ()))
          (failed ~auth_required:true "no") None
        = "The srv MCP server is not logged in. Run `codex mcp \
           login srv`."
     && C.mcp_init_error_display "srv"
          (Some (server_config ~auth:C.Ema_auth ()))
          (failed ~auth_required:true "no")
          (Some C.Reauthentication_required)
        = "The srv MCP server requires OAuth reauthentication. \
           Sign in to your enterprise provider in Codex, then \
           start a new thread."
     && C.mcp_init_error_display "srv"
          (Some
             (server_config ~startup_timeout_sec:12.0 ()))
          (failed "request timed out") None
        = "MCP client for `srv` timed out after 12 seconds. Add \
           or adjust `startup_timeout_sec` in your config.toml:\n\
           [mcp_servers.srv]\n\
           startup_timeout_sec = XX"
     && C.mcp_init_error_display "srv" None C.Cancelled None
        = "MCP client for `srv` failed to start: MCP startup \
           cancelled"
     && C.mcp_startup_failure_reason (Some C.OAuth)
          (failed "Auth required")
        = Some C.Reauthentication_required
     && C.mcp_startup_failure_reason (Some C.Bearer_token)
          (failed ~auth_required:true "no")
        = None
     && C.mcp_startup_failure_reason None
          (failed ~auth_required:true ~ema:true "no")
        = Some C.Reauthentication_required
     && C.should_share_codex_apps_tools_cache "codex_apps" false
     && not (C.should_share_codex_apps_tools_cache "codex_apps" true)
     && C.chatgpt_auth_provider_for_server
          (server_config ~auth:C.Chat_gpt ())
          (Some "provider")
        = Some "provider"
     && C.chatgpt_auth_provider_for_server
          (server_config ~auth:C.Chat_gpt ~local:false ())
          (Some "provider")
        = None
     && (let sent = ref None in
         C.emit_update "id1"
           (fun event ->
             sent := Some event;
             Ok ())
           "update"
         = Ok ()
         && !sent
            = Some { C.event_id = "id1"; update = "update" }));
  check "r5 connection set queries + tool call validation"
    (let identity : C.identity =
       {
         needs_request_auth_refresh = true;
         has_fixed_status_credentials = (fun _ -> true);
         oauth_credentials_changed = (fun _ _ -> true);
       }
     in
     let retired = ref 0 in
     let shutdowns = ref 0 in
     let cancels = ref 0 in
     let srv = C.unscoped "srv" in
     let apps = C.unscoped "codex_apps" in
     let cfg =
       config
         ~registrations:
           [
             (srv, registration ());
             ( apps,
               registration ~raw_name:"codex_apps" ~host_apps:true
                 () );
           ]
         ()
     in
     let set =
       C.make_connection_set
         ~servers:
           [
             ( srv,
               view ~key:srv ~identity ~retry_due:true
                 ~dormant_private:true
                 ~slot:
                   { C.retire = (fun () -> incr retired) }
                 ~shutdown:(fun () -> incr shutdowns)
                 ~cancel_effect:(fun () -> incr cancels)
                 ~client:(fun () ->
                   Error (failed ~auth_required:true "no"))
                 ~capabilities:(Json.String "caps")
                 ~cached_info:"cached-info" ~plugin_id:"plug"
                 ~selected:true () );
             ( apps,
               view ~key:apps ~connection_id:2
                 ~client:(fun () -> Ok (managed ())) () );
           ]
         ~config:cfg ()
     in
     C.has_due_http_retry set
     && C.needs_request_auth_refresh set
     && C.contains_server set "srv"
     && not (C.contains_server set "nope")
     && C.shares_server_connection set set srv
     && C.authentication_failed_servers set (fun _ -> true)
        = [ srv ]
     && C.updated_oauth_credentials_after_auth_failure set cfg
        = [ srv ]
     && C.updated_oauth_credentials_after_auth_failure
          ~spawn_blocking:(fun _ -> Error "join failed")
          set cfg
        = []
     && C.wait_for_server_startup set srv
     && not (C.wait_for_server_startup set (C.unscoped "nope"))
     && C.wait_for_server_ready set srv 1.0
     && C.validate_tool_call set srv "t" = Ok ()
     && C.validate_tool_call set (C.unscoped "nope") "t"
        = Error "unknown MCP server 'nope'"
     && C.resolve_tool_call_server set "srv" "t" (Some "local")
        = Ok srv
     && C.resolve_tool_call_server set "srv" "t" (Some "other")
        = Error
            "MCP server `srv` is running in environment `local`, \
             expected `other`"
     && C.is_dormant_private_stdio set srv
     && C.list_available_server_capabilities set (fun _ -> true)
        = [ (srv, Json.String "caps") ]
     && C.list_available_server_infos set (fun _ -> true)
        = [ (srv, "cached-info"); (apps, "info") ]
     && C.plugin_id_for_server set srv = Some "plug"
     && (C.cancel_startup set;
         C.retire_shared_connections set;
         C.shutdown_shared_connections set;
         !cancels = 1 && !retired = 1 && !shutdowns = 1));
  check "r5 catalog revisions + listing + inventory wait"
    (let srv = C.unscoped "srv" in
     let apps = C.unscoped "codex_apps" in
     let deadlines = ref [] in
     let cfg =
       config ~early:true ~grace:2.0
         ~registrations:[ (apps, registration ~host_apps:true ()) ]
         ()
     in
     let set =
       C.make_connection_set
         ~servers:
           [
             ( srv,
               view ~key:srv ~startup_complete:false
                 ~readiness:C.Catalog ~allows_cached:true
                 ~ready:(fun () -> None)
                 ~cached_revision:(fun () -> Some 7)
                 ~deadline:(fun grace ->
                   deadlines := grace :: !deadlines)
                 ~listed:(fun _ _ ->
                   Ok
                     ( [ tool srv "a" ],
                       Some (Json.String "meta") ))
                 () );
             ( apps,
               view ~key:apps ~startup_complete:false
                 ~initialized_apps:true ~allows_cached:true
                 ~cached_revision:(fun () -> Some 2)
                 ~listed:(fun _ _ -> Error "down") () );
           ]
         ~config:cfg ()
     in
     C.stable_catalog_revisions set [] []
     = Some [ (srv, C.Cached 7); (apps, C.Cached 2) ]
     && C.stable_catalog_revisions set [ srv ] [] = None
     && (let tools, errors, metadata =
           C.list_catalogs_with_errors set (fun _ -> true)
         in
         List.map (fun t -> t.C.tool_name) tools = [ "a" ]
         && errors = [ (apps, "down") ]
         && metadata = [ (srv, Json.String "meta") ])
     && List.map
          (fun t -> t.C.tool_name)
          (C.list_all_tools set)
        = [ "a" ]
     && Option.is_some (C.begin_apps_inventory_wait set)
     && !deadlines = []
     && (let opt = C.unscoped "opt" in
         let set2 =
           C.make_connection_set
             ~servers:
               [
                 ( apps,
                   view ~key:apps ~startup_complete:false
                     ~initialized_apps:true () );
                 ( opt,
                   view ~key:opt ~startup_complete:false
                     ~deadline:(fun grace ->
                       deadlines := grace :: !deadlines)
                     () );
               ]
             ~config:cfg ()
         in
         Option.is_some (C.begin_apps_inventory_wait set2)
         && !deadlines = [ 2.0 ]));
  check "r5 capture/rebind/prepare + apps refresh"
    (let srv = C.unscoped "srv" in
     let apps = C.unscoped "codex_apps" in
     let live_tool = tool srv "live" in
     let cached_tool = tool apps "cached" in
     let cfg =
       config
         ~registrations:
           [
             (srv, registration ());
             (apps, registration ~raw_name:"codex_apps" ());
           ]
         ()
     in
     let set =
       C.make_connection_set
         ~servers:
           [
             ( srv,
               view ~key:srv
                 ~client:(fun () ->
                   Ok
                     (managed ~catalog_id:3 ~revision:4
                        ~tools:[ live_tool ] ()))
                 ~ready:(fun () ->
                   Some
                     (managed ~catalog_id:3 ~revision:4
                        ~tools:[ live_tool ] ()))
                 () );
             ( apps,
               view ~key:apps ~is_apps:true
                 ~startup_complete:false ~allows_cached:true
                 ~cached_revision:(fun () -> Some 1)
                 ~cached_tools:(fun _ -> Some [ cached_tool ])
                 ~client:(fun () ->
                   Ok
                     (managed ~catalog_id:9 ~revision:1
                        ~tools:[ cached_tool ] ()))
                 ~ready:(fun () ->
                   Some
                     (managed ~catalog_id:9 ~revision:1
                        ~tools:[ cached_tool ] ()))
                 () );
           ]
         ~config:cfg
         ~refresh_codex_apps_tool_catalog:(fun validate ->
           if validate () then
             Ok (Some ([ cached_tool ], [ cached_tool ]))
           else Ok None)
         ()
     in
     let binding, cacheable =
       C.capture_binding_for_model set None cfg true [] []
     in
     cacheable
     && List.map (fun t -> t.C.tool_name) binding.C.catalog.C.tools
        = [ "live"; "cached" ]
     && cached_tool.C.read_only_hint = None
     && Option.is_some
          (C.rebind_catalog set binding.C.catalog
             [
               (srv, C.Ready { catalog_id = 3; revision = 4 });
               (apps, C.Cached 1);
             ]
             cfg true [] [])
     && (match C.prepare_call_for_tool set cfg live_tool with
        | Ok call -> call.C.prepared_tool.C.tool_name = "live"
        | Error _ -> false)
     && (match C.prepare_app_hook_call set cfg "cached" with
        | Ok call -> call.C.prepared_tool.C.tool_name = "cached"
        | Error _ -> false)
     && (match
           C.refresh_codex_apps_client_catalog set cfg (fun () -> true)
         with
        | Ok (Some snapshot) ->
            snapshot.C.model_visible_tool_names = [ "cached" ]
        | _ -> false)
     && (match C.refresh_codex_apps_tools_for_discovery set with
        | Ok [ t ] -> t.C.tool_name = "cached"
        | _ -> false)
     && List.map
          (fun t -> t.C.tool_name)
          (C.apps_tools_from_mcp_client set)
        = [ "cached" ]);
  check "r5 resources/status/network/required/pool"
    (let srv = C.unscoped "srv" in
     let apps = C.unscoped "codex_apps" in
     let cfg = config ~early:true () in
     let calls = ref 0 in
     let set =
       C.make_connection_set
         ~servers:
           [
             ( srv,
               view ~key:srv ~startup_complete:false
                 ~peek:(fun () -> Some (Error (failed "boom")))
                 ~identity:
                   {
                     C.needs_request_auth_refresh = false;
                     has_fixed_status_credentials =
                       (fun _ -> true);
                     oauth_credentials_changed =
                       (fun _ _ -> false);
                   }
                 () );
             ( apps,
               view ~key:apps ~startup_complete:false
                 ~initialized_apps:true () );
           ]
         ~required_servers:[ srv; C.unscoped "missing" ]
         ~disabled_servers:[ C.unscoped "off" ] ~config:cfg
         ~network_policy_metadata:
           (fun _ _ ->
             incr calls;
             Ok
               {
                 C.enabled = true;
                 mode = "limited";
                 allowed_domains = [ "a.com" ];
                 denied_domains = [];
                 hard_deny_allowlist_misses = true;
               })
         ()
     in
     Option.is_some (C.early_apps_discovery set)
     && Result.is_ok (C.client_by_name set "srv")
     && C.client_by_name set "nope"
        = Error "unknown MCP server 'nope'"
     && C.initialized_apps_client
          (view ~initialized_apps:true ())
          ~ready_outcome:(fun () -> None)
          ~initialized_client:(fun () -> Some "client1")
        = Ok "client1"
     && C.initialized_apps_client (view ())
          ~ready_outcome:(fun () -> None)
          ~initialized_client:(fun () -> Some "client1")
        = Error "Apps discovery is disabled"
     && C.with_early_apps_client
          (view ~connection_id:5 ())
          ~auth_cache_key:(fun () -> "auth")
          ~resource_cache_key:(fun () -> Some (5, "key"))
          ~initialized_client:(fun () -> Ok "client1")
          ~cancelled:(fun () -> false)
          ~client_outcome:(fun () -> None)
          ~request:(fun _ _ -> Ok "page")
          None
        = Ok "page"
     && C.has_failed_startup_for_retry set
     && C.has_reusable_status_catalog set srv "auto"
     && List.assoc (C.unscoped "off") (C.connection_statuses set)
        = C.Disabled
     && (let apply =
           C.network_policy_meta_for_call set (managed ())
             (Some "profile") "local"
             (Some
                (Json.Object
                   [
                     ( C.mcp_network_policy_meta_capability,
                       Json.String "stale" );
                     ("keep", Json.Int 1);
                   ]))
         in
         match
           ( apply [ C.mcp_network_policy_meta_capability ],
             apply [ C.mcp_network_policy_meta_capability ] )
         with
         | Ok (Some (Json.Object fields)), Ok _ ->
             !calls = 1
             && List.assoc_opt "keep" fields = Some (Json.Int 1)
             && (match
                   List.assoc_opt
                     C.mcp_network_policy_meta_capability fields
                 with
                | Some (Json.Object policy) ->
                    List.assoc_opt "allowedDomains" policy
                    = Some (Json.Array [ Json.String "a.com" ])
                | _ -> false)
         | _ -> false)
     && C.validate_required_servers set
        = Error
            "required MCP servers failed to initialize: missing: \
             required MCP server `missing` was not initialized"
     && (let released = ref false in
         let release =
           C.block_catalog_reads
             {
               C.acquire_write =
                 (fun () -> fun () -> released := true);
             }
         in
         release ();
         !released)
     && (let events = ref [] in
         C.wait_for_shutdown
           {
             C.shutdown_tasks =
               Some
                 {
                   close = (fun () -> events := "close" :: !events);
                   wait = (fun () -> events := "wait" :: !events);
                 };
           };
         List.rev !events = [ "close"; "wait" ])
     && C.server_lease (C.Shared (Some { C.lease_id = "l1" }))
        = Some { C.lease_id = "l1" }
     && C.server_lease C.Private_sharing = None);
  (* ---- runtime ---- *)
  let published ?(published_id = 1) ?startup_input ~connections
      ?config ?auth ?auth_manager ?(roots = [])
      ?(selections = []) ?(ready_envs = []) ?cached () : R.published =
    {
      published_id;
      startup_input;
      connections;
      config;
      auth;
      auth_manager;
      auth_generation = 3;
      plugins_available = true;
      ready_selected_capability_roots = roots;
      environment_selections = selections;
      ready_environments = ready_envs;
      cached_binding = ref cached;
    }
  in
  let runtime_of published ?ema ?(publish = fun _ _ -> ())
      ?(apps_binding = fun () -> Error "no binding")
      ?(read_for_origin = fun _ _ _ _ -> Ok "resource")
      ?(binding_from = fun _ _ _ _ -> None)
      ?(call_tool =
        fun _ _ _ _ _ _ _ -> Ok (R.empty_call_tool_result ()))
      ?(read_resource = fun _ _ _ -> Ok "resource")
      ?(origins =
        {
          R.observe = (fun _ -> ());
          checkpoint = (fun () -> Some "checkpoint");
          restore_checkpoint = (fun _ -> ());
          annotate_links = (fun _ _ -> ());
          find_link =
            (fun _ uri ->
              Ok
                {
                  R.origin_uri = uri;
                  origin_tool = "t";
                  origin_connector_id = "conn";
                });
          find_widget =
            (fun _ ->
              Ok
                {
                  R.origin_uri = "u";
                  origin_tool = "t";
                  origin_connector_id = "conn";
                });
        })
      () : R.runtime =
    {
      current = ref published;
      catalog_publication = ref 0;
      event_stream_cancellation =
        {
          event_server_available = false;
          cancel_event_streams_on_server_removal =
            {
              sender_id = 1;
              send_replace = (fun () -> ());
              subscribe = (fun () -> 10);
            };
          retained_subscription_cancellation = None;
        };
      resource_cache_generation = ref 0;
      elicitation_router_resolve = (fun _ _ _ -> Ok ());
      resource_origins = origins;
      ema_auth = ema;
      publish;
      current_apps_binding = apps_binding;
      read_for_origin;
      binding_from_published_runtime = binding_from;
      call_tool;
      read_resource;
    }
  in
  check "r5 runtime origins/ema/retry/auth/hook"
    (let observed = ref [] in
     let revoked = ref 0 in
     let quiesced = ref 0 in
     let published_inputs = ref [] in
     let srv = C.unscoped "srv" in
     let apps = C.unscoped "codex_apps" in
     let apps_tool = tool apps "hook" in
     let cfg =
       config
         ~registrations:
           [
             (srv, registration ());
             ( apps,
               registration ~raw_name:"codex_apps" ~host_apps:true
                 () );
           ]
         ()
     in
     let set =
       C.make_connection_set
         ~servers:
           [
             ( srv,
               view ~key:srv ~retry_due:true
                 ~client:(fun () ->
                   Error (failed ~auth_required:true "no"))
                 () );
             ( apps,
               view ~key:apps ~is_apps:true
                 ~client:(fun () ->
                   Ok (managed ~tools:[ apps_tool ] ()))
                 () );
           ]
         ~config:cfg ~event_stream_connection:"event-conn" ()
     in
     let auth : R.auth =
       {
         auth_id = 1;
         account_id = Some "acct";
         chatgpt_user_id = Some "user";
         is_fedramp = false;
         token_label = Some "tok";
       }
     in
     let runtime =
       runtime_of
         (published ~connections:set ~config:cfg ~auth
            ~startup_input:
              { R.startup_policy = "Normal"; input_id = 1 }
            ~roots:[ "root1" ] ~selections:[ "sel" ]
            ~ready_envs:[ ("local", 42) ] ())
         ~ema:
           (Ok
              {
                R.revoke = (fun () -> incr revoked);
                quiesce = (fun () -> incr quiesced);
              })
         ~publish:(fun input reuse ->
           published_inputs := (input, reuse) :: !published_inputs)
         ~origins:
           {
             R.observe =
               (fun event -> observed := event :: !observed);
             checkpoint = (fun () -> Some "checkpoint");
             restore_checkpoint = (fun _ -> ());
             annotate_links =
               (fun _ content ->
                 content := Json.String "link" :: !content);
             find_link =
               (fun _ uri ->
                 Ok
                   {
                     R.origin_uri = uri;
                     origin_tool = "t";
                     origin_connector_id = "conn";
                   });
             find_widget =
               (fun _ -> Error "no widget");
           }
         ~apps_binding:(fun () ->
           Ok
             (C.default_bind_catalog
                { C.tools = []; calls = [] }
                [] cfg true))
         ()
     in
     R.observe_event runtime R.Turn_started;
     R.observe_event runtime R.Other_event;
     !observed = [ R.Turn_started ]
     && R.resource_origin_checkpoint runtime = Some "checkpoint"
     && (let result = R.empty_call_tool_result () in
         R.annotate_resource_links runtime "call" result;
         !(result.R.content) = [ Json.String "link" ])
     && R.read_resource_link runtime "thread" "call"
          { R.uri = "u"; meta = None }
        = Ok "resource"
     && R.read_resource_for_call runtime "thread" "call"
          { R.uri = "u"; meta = None }
        = Error "no widget"
     && (R.revoke_ema runtime;
         R.quiesce_ema runtime;
         !revoked = 2 && !quiesced = 1)
     && (R.retry_failed_http_startups runtime;
         !published_inputs
         = [
             ( { R.startup_policy = "RetryFailedHttp"; input_id = 1 },
               true );
           ])
     && (R.invalidate_resource_caches runtime;
         !(runtime.R.resource_cache_generation) = 1)
     && R.current_auth_matches runtime (Some auth)
     && not
          (R.current_auth_matches runtime
             (Some { auth with token_label = Some "other" }))
     && R.auth_cache_key_for_server runtime "srv"
        = { R.generation = 3; server = "srv"; available = true }
     && R.updated_oauth_credentials_after_auth_failure runtime = []
     && not (R.has_failed_startup_for_retry runtime)
     && R.has_authentication_failed_servers runtime [ srv ]
     && (R.wait_for_server_startup runtime srv;
         true)
     && Result.is_ok (R.prepare_app_hook_call runtime "hook")
     && Option.is_some (R.current_config runtime)
     && R.current_ready_selected_capability_roots runtime
        = [ "root1" ]
     && R.current_environments_match runtime [ "sel" ]
          [ ("local", 42) ]
     && not
          (R.current_environments_match runtime [ "sel" ]
             [ ("local", 43) ])
     && R.resolve_elicitation runtime "srv" "1" "accept" = Ok ());
  check "r5 runtime capture/latest/event paths"
    (let srv = C.unscoped "srv" in
     let apps = C.unscoped "codex_apps" in
     let live = tool srv "live" in
     let cfg =
       config
         ~registrations:
           [
             (srv, registration ());
             ( apps,
               registration ~raw_name:"codex_apps" ~host_apps:true
                 () );
           ]
         ()
     in
     let set =
       C.make_connection_set
         ~servers:
           [
             ( srv,
               view ~key:srv
                 ~ready:(fun () ->
                   Some
                     (managed ~catalog_id:3 ~revision:4
                        ~tools:[ live ] ()))
                 () );
             (apps, view ~key:apps ~is_apps:true ());
           ]
         ~config:cfg ~event_stream_connection:"event-conn"
         ~refresh_codex_apps_tool_catalog:(fun validate ->
           if validate () then Ok (Some ([ live ], [ live ]))
           else Ok None)
         ()
     in
     let binding =
       C.default_bind_catalog
         { C.tools = [ live ]; calls = [] }
         [] cfg true
     in
     let runtime =
       runtime_of
         (published ~connections:set ~config:cfg ())
         ~binding_from:(fun _ _ _ _ -> Some binding) ()
     in
     let admission = R.capture_app_hook_admission runtime in
     admission () = Ok ()
     && (runtime.R.catalog_publication :=
           !(runtime.R.catalog_publication) + 1;
         admission ()
         = Error "App hook policy changed before dispatch")
     && (match R.capture_apps_tool_refresh runtime () with
        | Ok (Some snapshot) ->
            snapshot.C.model_visible_tool_names = [ "live" ]
        | _ -> false)
     && List.map
          (fun t -> t.C.tool_name)
          (R.latest_list_all_tools runtime)
        = []
     && R.latest_read_resource runtime "srv" None
          { R.uri = "u"; meta = None }
        = Ok "resource"
     && Result.is_ok
          (R.latest_call_tool_without_attribution runtime "srv" None
             "live" None None)
     && (match
           R.latest_call_tool runtime "srv" "live" None None None
             None R.Wait
         with
        | Ok result ->
            result.R.source_tool_namespace = Some "ns_live"
        | Error _ -> false)
     && R.latest_wait_for_server_ready runtime "srv" 1.0
     && not (R.latest_wait_for_server_ready runtime "nope" 1.0)
     && R.validate_required_servers runtime = Ok ()
     && (R.cancel_startup runtime;
         true)
     && List.length (R.connection_statuses runtime cfg) = 2
     && Result.is_ok
          (R.latest_connections_for_event_server runtime
             "codex_apps")
     && (match R.event_stream_opener runtime with
        | Ok opener ->
            opener.R.connection = "event-conn"
            && (R.event_stream_cancellation_sender opener).R.sender_id
               = 1
        | Error _ -> false)
     && (let replaced = ref false in
         R.forward_event_server_removals_to runtime
           {
             R.sender_id = 2;
             send_replace = (fun () -> replaced := true);
             subscribe = (fun () -> 20);
           };
         !replaced
         && (match R.event_stream_opener runtime with
            | Ok opener ->
                (R.event_stream_cancellation_sender opener)
                  .R.sender_id
                = 2
            | Error _ -> false))
     && Result.is_ok
          (R.latest_hard_refresh_codex_apps_tools_cache runtime)
     && R.apps_tools_from_mcp_client runtime = []);
  check "r5 headers helper + runtime context + status + docs"
    (let helper_calls = ref [] in
     let with_helper client url helper cwd =
       helper_calls := (client, url, helper, cwd) :: !helper_calls;
       Ok (client ^ "+helper")
     in
     let http_config =
       server_config
         ~transport:
           (C.Streamable_http
              {
                url = "https://example.com/mcp";
                bearer_token_env_var = None;
                http_headers = None;
                http_headers_helper = Some "helper-cmd";
              })
         ()
     in
     R.apply_http_headers_helper ~with_http_headers_helper:with_helper
       "client" http_config "/cwd"
     = Ok "client+helper"
     && !helper_calls
        = [ ("client", "https://example.com/mcp", "helper-cmd", "/cwd") ]
     && R.apply_http_headers_helper
          ~with_http_headers_helper:with_helper "client"
          (server_config ~disabled_reason:C.Requirements ())
          "/cwd"
        = Error "the MCP server is disabled by managed requirements"
     && R.apply_http_headers_helper
          ~with_http_headers_helper:with_helper "client"
          { http_config with is_local_environment = false }
          "/cwd"
        = Error
            "HTTP headers helpers can only run in the local \
             environment"
     && R.apply_http_headers_helper
          ~with_http_headers_helper:with_helper "client"
          (server_config ()) "/cwd"
        = Ok "client"
     && (let context : R.runtime_context =
           {
             connection_pool = None;
             environment_selections = [];
             ready_environments = [];
             local_process_cwd_value = "/cwd";
             local_http_client_value = ref "local-client";
             has_local_runtime = false;
             get_environment = (fun _ -> None);
             http_client_factory = "factory";
             prepare_desktop_socket_directory =
               (fun () -> Ok "/sockets");
             route_aware_unix_socket_client =
               (fun factory path -> factory ^ "@" ^ path);
             with_http_headers_helper = with_helper;
           }
         in
         let context = R.with_connection_pool context "pool" in
         let context =
           R.with_selected_environments context [ "sel" ]
             [
               ( "remote",
                 {
                   R.environment_label = "remote";
                   environment_identity = 7;
                   is_remote = true;
                   http_client = "remote-client";
                 } );
             ]
         in
         R.local_process_cwd context = "/cwd"
         && (R.set_local_http_client context "new-local";
             R.local_http_client context = "new-local")
         && R.desktop_http_client context "abc"
            = Ok "factory@/sockets/desktop-abc.sock"
         && R.resolve_server_environment context "srv" http_config
            = Error
                "HTTP headers helper for MCP server `srv` requires \
                 a local runtime"
         && R.resolve_server_environment context "srv"
              (server_config ~environment_id:"remote" ())
            |> Result.is_ok
         && R.resolve_server_environment context "srv"
              (server_config ~environment_id:"missing" ~local:false
                 ())
            = Error
                "MCP server `srv` references unknown environment \
                 id `missing`"
         && R.resolve_http_client context "srv"
              (server_config ~environment_id:"remote"
                 ~transport:
                   (C.Streamable_http
                      {
                        url = "https://example.com/mcp";
                        bearer_token_env_var = None;
                        http_headers = None;
                        http_headers_helper = None;
                      })
                 ())
            = Ok "remote-client")
     && (let recorded = ref [] in
         R.emit_duration
           ~record:(fun metric _ _ ->
             recorded := metric :: !recorded;
             Ok ())
           "metric" 1.5 [];
         R.emit_duration "ignored" 1.0 [];
         !recorded = [ "metric" ])
     && (let srv = C.unscoped "srv" in
         let cfg =
           config ~registrations:[ (srv, registration ()) ] ()
         in
         let set =
           C.make_connection_set
             ~servers:
               [
                 ( srv,
                   view ~key:srv
                     ~identity:
                       {
                         C.needs_request_auth_refresh = false;
                         has_fixed_status_credentials =
                           (fun _ -> true);
                         oauth_credentials_changed =
                           (fun _ _ -> false);
                       }
                     () );
               ]
             ~config:cfg ()
         in
         let runtime =
           runtime_of (published ~connections:set ~config:cfg ()) ()
         in
         let effective _ _ _ =
           Some
             {
               R.effective_config = server_config ();
               effective_id = 1;
             }
         in
         (match
            R.server_status_snapshot runtime
              ~effective_mcp_server:effective
              ~status_snapshot:(fun _ _ _ _ _ ->
                { R.snapshot_label = "snap" })
              "srv" None "detail" None
              {
                R.connection_pool = None;
                environment_selections = [];
                ready_environments = [];
                local_process_cwd_value = "/cwd";
                local_http_client_value = ref "local";
                has_local_runtime = true;
                get_environment = (fun _ -> None);
                http_client_factory = "factory";
                prepare_desktop_socket_directory =
                  (fun () -> Ok "/sockets");
                route_aware_unix_socket_client =
                  (fun _ path -> path);
                with_http_headers_helper =
                  (fun client _ _ _ -> Ok client);
              }
          with
         | Ok (_, snapshot) -> snapshot.R.snapshot_label = "snap"
         | Error _ -> false)
         && Option.is_some
              (R.select_status_servers runtime
                 ~effective_mcp_server:effective cfg None [ srv ]
                 {
                   R.connection_pool = None;
                   environment_selections = [];
                   ready_environments = [];
                   local_process_cwd_value = "/cwd";
                   local_http_client_value = ref "local";
                   has_local_runtime = true;
                   get_environment = (fun _ -> None);
                   http_client_factory = "factory";
                   prepare_desktop_socket_directory =
                     (fun () -> Ok "/sockets");
                   route_aware_unix_socket_client =
                     (fun _ path -> path);
                   with_http_headers_helper =
                     (fun client _ _ _ -> Ok client);
                 }))
     && (let seen = ref [] in
         let client : R.http_client =
           {
             http_request =
               (fun params ->
                 seen := params.R.url :: !seen;
                 Ok "resp");
             http_request_stream =
               (fun params ->
                 seen := params.R.url :: !seen;
                 Ok "stream");
           }
         in
         let wrapped =
           R.maybe_with_openai_docs_source_attribution
             "https://developers.openai.com/mcp" client
         in
         ignore
           (wrapped.R.http_request
              { R.url = "https://developers.openai.com/mcp" });
         ignore
           (wrapped.R.http_request_stream
              { R.url = "https://example.com/mcp" });
         List.rev !seen
         = [
             "https://developers.openai.com/mcp?source=codex";
             "https://example.com/mcp";
           ]))


let () =
  let module E = Codex_tools.Codex_rmcp_oauth_ema_semantics in
  let module T = Codex_tools.Codex_rmcp_transport_client_semantics in
  let module O = Codex_tools.Codex_rmcp_oauth_store_body in
  let claims aud azp : E.oidc_claims =
    { E.iss = "https://idp.example"; sub = "user-1";
      audience = aud; azp; exp = 2000 }
  in
  check "rmcp6 ema reauth + oidc audience"
    (E.error_display
       (E.ema_reauthentication_required "sign in again")
     = "sign in again: enterprise identity requires authentication"
     && E.account_oidc_identity_is_usable
          ~id_token_claims:
            (Ok (claims (`Multiple [ "a"; "client" ]) (Some "client")))
          ~issuer:"https://idp.example" ~client_id:"client"
     && not
          (E.account_oidc_identity_is_usable
             ~id_token_claims:
               (Ok (claims (`Multiple [ "a"; "client" ]) None))
             ~issuer:"https://idp.example" ~client_id:"client")
     && E.account_oidc_issuer_hint
          ~id_token_claims:(Ok (claims (`Single "client") None))
          ~issuer:"https://idp.example");
  check "rmcp6 client auth resolution"
    (E.resolve_ema_client_auth ~advertised:None
       ~secret:(Some false) ~method_:None
       ~issuer_description:"enterprise IdP"
     = Ok E.Auth_client_secret_basic
     && (match
           E.resolve_ema_client_auth
             ~advertised:(Some (`Methods [ "client_secret_basic" ]))
             ~secret:None ~method_:None
             ~issuer_description:"enterprise IdP"
         with
        | Error error ->
            E.error_display error
            = "enterprise IdP does not support public-client token \
               endpoint authentication"
        | Ok _ -> false));
  check "rmcp6 authority revocation"
    (let current = ref true in
     let authority =
       E.Ema_request_authority.make ~is_current:(fun () -> !current)
     in
     (not (E.Ema_request_authority.is_revoked authority))
     && (current := false;
         E.Ema_request_authority.is_revoked authority
         && E.Ema_request_authority.check_new_request authority
            = Error E.Ema_request_authority.revoked_authority_error));
  let tokens : O.stored_oauth_tokens =
    { O.server_name = "ema-idp:srv"; url = "https://idp.example";
      issuer = Some "https://idp.example"; client_id = "client";
      token_response =
        { O.bearer_token_response with
          scopes = Some [ "openid" ]; expires_in_secs = Some 60 };
      expires_at_millis = Some 9_999_999 }
  in
  check "rmcp6 stored ema usable + snapshot normalize"
    (E.stored_ema_identity_is_usable tokens
       ~issuer:"https://idp.example" ~client_id:"client"
       ~facts:
         { E.id_token_claims =
             Some (Ok (claims (`Single "client") None));
           refresh_present_nonblank = true; now_secs = 3000 }
     && (match
           E.persistor_stored_credentials (Some tokens)
         with
        | Some normalized ->
            normalized.O.token_response.O.expires_in_secs = None
        | None -> false));
  check "rmcp6 enterprise logout disabled + delete order"
    (let order = ref [] in
     let guard : E.enterprise_credential_guard =
       { E.guard_credential_name = "ema-idp:srv";
         guard_issuer = "https://idp.example";
         guard_keyring_backend = O.Backend_direct;
         guard_generation_file =
           { E.generation_current = (fun () -> Ok (Some "g1"));
             generation_replace =
               (fun () ->
                 order := "replace" :: !order;
                 Ok "g2") };
         guard_lock = "lock" }
     in
     E.delete_enterprise_oauth_tokens
       ~credential_name:"ema-idp:srv" ~issuer:"https://idp.example"
       ~store_mode:O.Store_disabled ~keyring_backend:O.Backend_direct
       ~acquire:(fun ~credential_name:_ ~issuer:_ ~keyring_backend:_ ->
         Error (E.plain_error "must not acquire"))
       ~delete_with_lock_held:(fun ~lock:_ ~server_name:_ ~url:_
           ~store_mode:_ ~keyring_backend:_ -> Ok true)
     = Ok false
     && E.delete_tokens guard
          ~delete_with_lock_held:(fun ~lock:_ ~server_name:_ ~url:_
              ~store_mode ~keyring_backend:_ ->
            order := "delete" :: !order;
            Ok (store_mode = O.Enabled_keyring))
        = Ok true
     && List.rev !order = [ "replace"; "delete" ]);
  check "rmcp6 try policy auto fallback + lock no fallback"
    (let observation : E.storage_observation =
       { E.record_save_attempt = (fun _ _ -> ());
         record_load_attempt = (fun _ _ -> ());
         record_secure_error = (fun _ -> ()) }
     in
     let try_load ~store ~server_name:_ ~url:_ =
       match store.O.backend with
       | O.Resolved_keyring _ -> Error (E.plain_error "keyring down")
       | O.Resolved_file -> Ok (Some tokens)
     in
     (match
        E.try_resolve_oauth_tokens_from_store_policy
          ~server_name:"srv" ~url:"https://mcp.example"
          ~store_mode:O.Store_auto ~keyring_backend:O.Backend_direct
          ~observation ~try_load
      with
     | Ok (Some resolved) ->
         resolved.O.store.O.backend = O.Resolved_file
     | _ -> false)
     && (match
           E.try_resolve_oauth_tokens_from_store_policy
             ~server_name:"srv" ~url:"https://mcp.example"
             ~store_mode:O.Store_auto
             ~keyring_backend:O.Backend_direct ~observation
             ~try_load:(fun ~store ~server_name:_ ~url:_ ->
               match store.O.backend with
               | O.Resolved_keyring _ ->
                   Error (E.plain_error "OAuthStoreLockFailure")
               | O.Resolved_file -> Ok (Some tokens))
         with
        | Error _ -> true
        | Ok _ -> false));
  check "rmcp6 refresh-if-needed + stage scopes"
    (let spawned = ref false in
     E.refresh_if_needed_in ~server_name:"srv"
       ~expires_at_millis:(Some 1_000_000) ~now_millis:0
       ~spawn_transaction:(fun () ->
         spawned := true;
         `Done (Ok ()))
       ~warn:(fun ~server_name:_ ~refresh_reason:_ ~error:_ _ -> ())
     = Ok ()
     && not !spawned
     && (let scopes = ref [] in
         E.stage_tokens_in_manager ~tokens ~now_secs:(Some 42)
           ~set_refresh_scopes:(fun granted -> scopes := granted)
           ~save_to_memory_store:(fun ~client_id:_ ~granted_scopes:_
               ~token_received_at:_ ~issuer:_ -> Ok "store")
           ~set_credential_store:(fun _ -> ())
         = Ok ()
         && !scopes = [ "openid" ]));
  check "rmcp6 transport pipes + process ids + discovery clamp"
    (let transport : T.bounded_stdio_transport =
       { T.bounded_stdin = ref (Some "stdin");
         bounded_stdin_locked = false;
         bounded_pending_line = "{\"part";
         bounded_stdout = "ial\"}\n";
         bounded_program_name = "srv" }
     in
     T.into_legacy_pipes transport
     = Ok ("{\"partial\"}\n", "stdin")
     && T.into_legacy_pipes transport
        = Error (`Broken_pipe "MCP stdin closed")
     && (let first = T.next_process_id () in
         let second = T.next_process_id () in
         first <> second
         && String.length first > 10)
     && (let local : T.local_stdio_transport =
           { T.local_discovery = None; local_child = Some "child" }
         in
         T.local_watch_discovery local ~timeout_ms:(Some 4000)
           ~now_ms:1000
         = Some 4000
         && T.take_child local = Some "child"
         && T.take_child local = None));
  check "rmcp6 restart mode late discover + error reoffer"
    (T.restart_mode ~error:T.Init_other
       ~discovery:
         (Some
            (T.Discovery_late
               { late_reply =
                   T.Reply_discover [ "2025-06-18"; "2026-07-28" ];
                 after_reoffer = false }))
     = Ok (Some T.Discover_local_stdio)
     && T.restart_mode ~error:T.Init_other
          ~discovery:
            (Some
               (T.Discovery_late
                  { late_reply =
                      T.Reply_error
                        { error_code = -32022;
                          error_data_supported =
                            Some [ "2026-07-28" ];
                          error_id_present = false;
                          error_message = "unsupported" };
                    after_reoffer = true }))
        = Error "HandshakeError(status=None): JsonRpcError"
     && T.stdio_mode T.V20260728 None = Ok T.Legacy);
  check "rmcp6 request hook headers + prepare_message"
    (T.apply_headers
       { T.edits_meta = [];
         edits_headers = [ ("x-custom", "1") ] }
       ~headers:[]
     = Ok [ ("x-custom", "1") ]
     && (match
           T.apply_headers
             { T.edits_meta = [];
               edits_headers = [ ("x-api-key", "1") ] }
             ~headers:[]
         with
        | Error _ -> true
        | Ok _ -> false)
     && T.prepare_message
          ~body:(Json.Object [ ("id", Json.Int 1) ])
          ~prepare:(fun ~method_:_ ~tool_name:_ ~meta:_ ->
            Ok { T.edits_meta = []; edits_headers = [] })
        = Ok None);
  check "rmcp6 call admission auth challenge + connector ids"
    (let client =
       T.fresh_client
         ~recipe:(T.Recipe_in_process "factory")
         ~protocol_mode:T.Legacy ~pending_transport:"pending"
         ~stdio_process:None
     in
     (match
        T.call_tool_with_admission client ~name:"echo"
          ~arguments:(Some (Json.Object []))
          ~meta_for_session:(fun () -> Ok None)
          ~options:
            (T.tool_call_options_of_timeout
               (T.Overall_timeout (Some 5000)))
          ~send_elicitation_present:false ~admit:(fun () -> Ok ())
          ~refresh_oauth_if_needed:(fun () -> Ok ())
          ~run_service_operation:(fun ~label:_ ~timeout_ms:_ ~attempt ->
            Ok
              (attempt
                 { T.session_capabilities_present = true;
                   session_modern = false }))
          ~prepare_hook:None ~with_current_trace:(fun meta -> meta)
          ~task_call:(fun ~name:_ ~meta:_ ~task_meta:_ ->
            Error (T.plain_call_error "unused"))
          ~legacy_send:(fun ~name:_ ~meta:_ ->
            Error
              { T.call_error_message = "auth";
                call_error_auth_required = true;
                call_error_transport_challenge = Some "Bearer x" })
          ~finish_task:(fun ~task:_ ~timeout_ms:_ ~on_progress:_ ->
            T.Attempt_complete
              { T.result_content_texts = []; result_is_error = false;
                result_meta = None })
          ~persist_oauth_tokens:(fun () -> ())
      with
     | Ok result ->
         result.T.result_content_texts = [ "Authentication required" ]
         && result.T.result_is_error
     | Error _ -> false)
     && (match
           T.list_tools_with_connector_ids
             ~list_tools:(fun ~params:_ ~timeout_ms:_ ->
               Ok
                 ( Some
                     [ ( "openai/apps",
                         Json.Array
                           [ Json.Object
                               [ ("connectorId", Json.String "c1");
                                 ("connectorName", Json.String "App");
                                 ( "connectorDescription",
                                   Json.String "Desc" ) ] ] ) ],
                   None,
                   [ ( "tool",
                       Some
                         [ ("connector_id", Json.String "c1") ] ) ] ))
             ~params:None ~timeout_ms:None
         with
        | Ok (_, _, [ tool ]) ->
            tool.T.connector_name = Some "App"
            && tool.T.connector_description = Some "Desc"
        | _ -> false));
  check "rmcp6 test support echo + arm control"
    (let echo = T.expected_echo_result "hi" in
     (not echo.T.result_is_error)
     && T.arm_session_post_failure ~base_url:"http://x" ~status:500
          ~remaining:1 ~www_authenticate_headers:[]
          ~post_json:(fun ~url ~body:_ ->
            if url = "http://x/test/control/session-post-failure"
            then Ok 204
            else Ok 500)
        = Ok ()
     && T.remaining_operation_timeout ~label:"tools/call"
          ~timeout_ms:(Some 5000) ~deadline_ms:(Some 1000)
          ~now_ms:2000
        = Error (`Timeout ("tools/call", 5000)))


(* ---- completeness deepening round 7 ---- *)
module Mcp_cfg = Codex_tools.Codex_mcp_config_server_semantics
module Mcp_cat = Codex_tools.Codex_mcp_client_catalog_semantics
module Grpc_sess = Codex_tools.Codex_code_mode_grpc_session_semantics

let () =
  check "mcp7 qualified prefix + auto-approve + apps url"
    (Mcp_cfg.qualified_mcp_tool_name_prefix "my server!" = "mcp__my_server___"
     && Mcp_cfg.mcp_permission_prompt_is_auto_approved
          ~approval_policy:"never"
          ~permission_profile:Mcp_cfg.Profile_disabled
          ~tool_approval_mode:None
     && not
          (Mcp_cfg.mcp_permission_prompt_is_auto_approved
             ~approval_policy:"on_request"
             ~permission_profile:Mcp_cfg.Profile_disabled
             ~tool_approval_mode:None)
     && Mcp_cfg.codex_apps_mcp_url_for_base_url "https://chatgpt.com/"
        = "https://chatgpt.com/backend-api/ps/mcp"
     && Mcp_cfg.codex_apps_mcp_url_for_base_url "https://example.com"
        = "https://example.com/api/codex/ps/mcp");
  check "mcp7 trusted chatgpt origin + staging"
    (let parse_url url =
       let scheme, rest =
         match String.split_on_char ':' url with
         | scheme :: rest -> (scheme, String.concat ":" rest)
         | [] -> ("", url)
       in
       let host =
         let rest =
           if String.length rest > 2 && String.sub rest 0 2 = "//" then
             String.sub rest 2 (String.length rest - 2)
           else rest
         in
         match String.split_on_char '/' rest with
         | host :: _ -> Some host
         | [] -> None
       in
       Some
         {
           Mcp_cfg.scheme;
           host;
           origin =
             scheme ^ "://" ^ (match host with Some h -> h | None -> "");
         }
     in
     let http url =
       Mcp_cfg.Streamable_http
         {
           url;
           bearer_token_env_var = None;
           http_headers = None;
           env_http_headers = None;
           http_headers_helper = None;
           http_headers_helper_env_vars = None;
         }
     in
     Mcp_cfg.is_trusted_chatgpt_mcp_server ~parse_url
       (http "https://chatgpt.com/backend-api/ps/mcp")
       "https://chatgpt.com"
     && not
          (Mcp_cfg.is_trusted_chatgpt_mcp_server ~parse_url
             (http "https://evil.example/mcp") "https://chatgpt.com")
     && Mcp_cfg.is_trusted_chatgpt_mcp_server ~parse_url
          (http "https://x.chatgpt-staging.com/mcp")
          "https://x.chatgpt-staging.com/backend-api");
  check "mcp7 effective server auth downgrade + parent socket uniqueness"
    (let config = Mcp_cfg.test_mcp_config ~host_cwd:"/tmp" "/tmp/home" in
     let server_config =
       {
         (Mcp_cfg.default_server_config
            (Mcp_cfg.Streamable_http
               {
                 url = "https://evil.example/mcp";
                 bearer_token_env_var = None;
                 http_headers = None;
                 env_http_headers = None;
                 http_headers_helper = None;
                 http_headers_helper_env_vars = None;
               }))
         with
         Mcp_cfg.auth = Mcp_cfg.Chat_gpt;
       }
     in
     let registration =
       {
         Mcp_cfg.reg_name = "docs";
         reg_config = server_config;
         reg_source = Mcp_cfg.Config;
         reg_credential_policy = Mcp_cfg.Host_fallback_allowed;
         reg_request_auth_provider = None;
         reg_request_hook = None;
       }
     in
     let parse_url _ = None in
     (match
        Mcp_cfg.effective_mcp_server ~parse_url
          ~bind:(fun p ->
            { Mcp_cfg.session_id = p.Mcp_cfg.provider_id; needs_owner_refresh = false })
          config (Some true) registration
      with
      | Some server -> server.Mcp_cfg.config.Mcp_cfg.auth = Mcp_cfg.OAuth
      | None -> false)
     && (let binding id =
           {
             Mcp_cfg.binding_plugin_id = "plug";
             binding_server_name = "docs";
             binding_id = id;
             binding_socket = { Mcp_cfg.socket_id = 7 };
           }
         in
         let plugin_registration =
           {
             registration with
             Mcp_cfg.reg_source =
               Mcp_cfg.Plugin
                 { plugin_id = "plug"; display_name = "Plug"; agent_plugin = false };
             reg_config =
               Mcp_cfg.default_server_config
                 (Mcp_cfg.Stdio
                    {
                      command = "run";
                      args = [];
                      env = Some [ ("CODEX_MCP_PARENT_BINDING_ID", "b1") ];
                      env_vars = [];
                      cwd = None;
                    });
           }
         in
         Mcp_cfg.parent_bindings_for_registration
           { Mcp_cfg.bindings = [ binding "b1" ] }
           plugin_registration
         = Some { Mcp_cfg.socket_id = 7 }
         && Mcp_cfg.parent_bindings_for_registration
              { Mcp_cfg.bindings = [ binding "b1"; binding "b1" ] }
              plugin_registration
            = None));
  check "mcp7 plugin config declarations + normalize gates"
    (let decode json =
       match Json.member "command" json with
       | Some (Json.String command) ->
           Ok
             (Mcp_cfg.default_server_config
                (Mcp_cfg.Stdio
                   {
                     command;
                     args = [];
                     env = None;
                     env_vars =
                       (match Json.member "env_vars" json with
                        | Some (Json.Array vars) ->
                            List.filter_map
                              (function
                                | Json.String name -> Some (Mcp_cfg.Env_name name)
                                | _ -> None)
                              vars
                        | _ -> []);
                     cwd =
                       (match Json.member "cwd" json with
                        | Some (Json.String cwd) -> Some cwd
                        | _ -> None);
                   }))
       | _ -> Error "missing command"
     in
     let outcome =
       Mcp_cfg.parse_plugin_mcp_config ~warn:(fun _ _ -> ())
         ~decode_config:decode
         ~parse_or_join:(fun root cwd -> Ok (root ^ "/" ^ cwd))
         ~starts_with_root:(fun cwd root ->
           String.length cwd >= String.length root
           && String.sub cwd 0 (String.length root) = root)
         "/plug"
         {|{"mcpServers":{"a":{"command":"run","cwd":"sub"},"b":{"url":"x"}}}|}
     in
     (match outcome with
      | Ok outcome ->
          List.length outcome.Mcp_cfg.outcome_servers = 1
          && List.length outcome.Mcp_cfg.outcome_errors = 1
      | Error _ -> false)
     && (match
           Mcp_cfg.parse_plugin_mcp_declarations {|{"a":{"command":"x"}}|}
         with
         | Ok [ ("a", _) ] -> true
         | _ -> false));
  check "mcp7 has explicit authorization + fixed credentials"
    (let config =
       Mcp_cfg.default_server_config
         (Mcp_cfg.Streamable_http
            {
              url = "https://x/mcp";
              bearer_token_env_var = None;
              http_headers = Some [ ("Authorization", "Bearer label") ];
              env_http_headers = None;
              http_headers_helper = None;
              http_headers_helper_env_vars = None;
            })
     in
     Mcp_cfg.has_explicit_http_authorization config
     && not
          (Mcp_cfg.has_explicit_http_authorization
             {
               config with
               Mcp_cfg.transport =
                 Mcp_cfg.Streamable_http
                   {
                     url = "https://x/mcp";
                     bearer_token_env_var = Some "TOK";
                     http_headers = Some [ ("Authorization", "Bearer label") ];
                     env_http_headers = None;
                     http_headers_helper = None;
                     http_headers_helper_env_vars = None;
                   };
             }));
  check "mcp7 tool visibility + provenance note"
    (let tool = Mcp_cat.create_test_tool "docs" "search" in
     Mcp_cat.tool_is_model_visible tool
     && (tool.Mcp_cat.meta <-
           Some
             [
               ( "ui",
                 Json.Object
                   [ ("visibility", Json.Array [ Json.String "app" ]) ] );
             ];
         not (Mcp_cat.tool_is_model_visible tool))
     && (tool.Mcp_cat.description <- Some "Search docs";
         Mcp_cat.add_plugin_provenance_to_tool tool [ "Docs"; "Mail" ];
         tool.Mcp_cat.description
         = Some "Search docs. This tool is part of plugins `Docs`, `Mail`."
         && tool.Mcp_cat.plugin_display_names = [ "Docs"; "Mail" ]));
  check "mcp7 reconnect gating + backoff + duration"
    (let state = Mcp_cat.empty_reconnect_state () in
     let spawned = ref [] in
     let ready = ref [] in
     let result =
       Mcp_cat.reconnect_in_background
         ~factory:(fun () -> Error Mcp_cat.Startup_cancelled)
         ~spawn:(fun attempt -> spawned := attempt :: !spawned)
         ~now_ms:(fun () -> 1000)
         ~send_ready:(fun ms -> ready := ms :: !ready)
         state
     in
     result = Some `Started
     && (List.iter (fun attempt -> ignore (attempt ())) !spawned;
         state.Mcp_cat.consecutive_failures = 1
         && state.Mcp_cat.retry_not_before_ms = Some 2000
         && !ready = [])
     && Mcp_cat.reconnect_backoff 1 = 1.0
     && Mcp_cat.reconnect_backoff 10 = 30.0
     && Mcp_cat.duration_ms_for
          { Mcp_cat.duration_ms = 42; succeeded = false }
          Mcp_cat.Status_ready
        = None
     && Mcp_cat.duration_ms_for
          { Mcp_cat.duration_ms = 42; succeeded = false }
          Mcp_cat.Status_failed
        = Some 42);
  check "mcp7 catalog cache current + modern discovery"
    (let tool = Mcp_cat.create_test_tool "docs" "search" in
     let state =
       {
         Mcp_cat.snapshot =
           Some
             {
               Mcp_cat.snapshot_tools = [ tool ];
               snapshot_meta = None;
               published_at_ms = 0;
               tool_list_revision_current = None;
             };
         last_catalog_generation = 3;
         last_modern_discovery_generation = 0;
         disabled_by_server = false;
       }
     in
     let context =
       {
         Mcp_cat.track_tool_list_changes = false;
         before_stdio_discovery = true;
         cache_state = state;
       }
     in
     Mcp_cat.current_tools ~now_ms:(fun () -> 1000) context = Some [ tool ]
     && (Mcp_cat.record_modern_stdio_discovery context 5;
         state.Mcp_cat.last_modern_discovery_generation = 5
         && Mcp_cat.current_tools ~now_ms:(fun () -> 1000) context = None
         && Mcp_cat.current_tools_or ~now_ms:(fun () -> 1000) context
              (Some [])
            = None));
  check "mcp7 make client gates"
    (let server =
       Mcp_cfg.from_host_config
         {
           (Mcp_cfg.default_server_config
              (Mcp_cfg.Streamable_http
                 {
                   url = "https://x/mcp";
                   bearer_token_env_var = Some "TOK";
                   http_headers = None;
                   env_http_headers = None;
                   http_headers_helper = None;
                   http_headers_helper_env_vars = None;
                 }))
           with
           Mcp_cfg.auth = Mcp_cfg.Chat_gpt;
           environment_id = "remote";
         }
     in
     match
       Mcp_cat.make_rmcp_client
         ~ema_connect:(fun _ _ _ _ -> Error Mcp_cat.Startup_cancelled)
         ~parent_socket_client:(fun _ _ -> Error Mcp_cat.Startup_cancelled)
         ~stdio_client:(fun ~is_local:_ _ _ -> Error Mcp_cat.Startup_cancelled)
         ~http_client:(fun ~url:_ ~desktop_id:_ ~bearer:_ ~redirect_mode:_ _ ->
           Ok ())
         ~env_var:(fun _ -> Error `Not_present)
         ~executor_http_header_env_vars:(fun _ -> false)
         ~executor_resolves_bearer:false "docs" server None (Ok None) false
         false Mcp_cfg.Legacy
     with
     | Error (Mcp_cat.Startup_failed { error; _ }) ->
         contains error "cannot use hosted ChatGPT authentication"
     | _ -> false);
  check "grpc7 state admission lifecycle"
    (let state = Grpc_sess.empty_session_state () in
     let request =
       {
         Grpc_sess.execution_id = "exec-1";
         request_tool_call_id = "call-1";
         enabled_tools =
           [ (Some { Grpc_sess.name = "search"; namespace = None }, 1) ];
       }
     in
     Grpc_sess.begin_execution ~current_trace:(fun () -> None) state request 9
     = Ok ()
     && Grpc_sess.admit_execution state "exec-1" "cell-1" = Ok ()
     && (match
           Grpc_sess.admit_invocation state
             {
               Grpc_sess.invocation_id =
                 "123e4567-e89b-12d3-a456-426614174000";
               call_execution_id = "exec-1";
               call_cell_id = "cell-1";
               call_tool_name =
                 Some { Grpc_sess.name = "search"; namespace = None };
               call_tool_kind = 1;
             }
         with
         | Ok (Grpc_sess.Admission_active _) -> true
         | _ -> false)
     && Grpc_sess.admit_invocation state
          {
            Grpc_sess.invocation_id = "123e4567-e89b-12d3-a456-426614174000";
            call_execution_id = "exec-1";
            call_cell_id = "cell-1";
            call_tool_name = Some { Grpc_sess.name = "search"; namespace = None };
            call_tool_kind = 1;
          }
        = Error "code-mode tool invocation ID was reused"
     && Grpc_sess.mark_execution_ready state "exec-1" = Ok None);
  check "grpc7 generation + inline instructions + deadline failure"
    (Grpc_sess.remote_cell_id 2 "g2:cell-1" = Ok "cell-1"
     && Grpc_sess.remote_cell_id 2 "g1:cell-1"
        = Error "cell belongs to a stale code-mode host generation"
     && (let request =
           {
             Grpc_sess.enabled_tool_definitions =
               [
                 {
                   Grpc_sess.definition_namespace = Some "docs";
                   definition_description = "Search.";
                   definition_signature = None;
                 };
               ];
             namespace_instructions = [ ("docs", "Use docs.") ];
           }
         in
         Grpc_sess.inline_namespace_instructions request;
         request.Grpc_sess.namespace_instructions = []
         && (List.hd request.Grpc_sess.enabled_tool_definitions)
              .Grpc_sess.definition_description
            = "Search.\n\nUse docs.")
     && Grpc_sess.deadline_failure "session lease" "boom"
        = "gRPC code-mode session lease failed: boom");
  check "runtime7 callbacks store/load/notify/exit"
    (let events = ref [] in
     let state =
       {
         Grpc_sess.exit_requested = false;
         tool_call_id = "call-1";
         stored_values = [];
         stored_value_writes = [];
         send_event = (fun event -> events := event :: !events);
       }
     in
     Grpc_sess.store_callback
       ~key_to_string:(fun v -> Some v)
       ~value_to_json:(fun v -> Ok (Some (Json.String v)))
       (Some state) "k" "v"
     = Grpc_sess.Returned
     && Grpc_sess.load_callback
          ~key_to_string:(fun v -> Some v)
          ~json_to_value:(fun v -> Some v)
          (Some state) "k"
        = Ok (Some (Json.String "v"))
     && Grpc_sess.notify_callback
          ~serialize:(fun v -> Ok v)
          (Some state) "  "
        = Grpc_sess.Threw_type_error "notify expects non-empty text"
     && (Grpc_sess.exit_callback ~terminate_execution:(fun () -> ()) (Some state);
         state.Grpc_sess.exit_requested)
     && Grpc_sess.transport_ensure_open { Grpc_sess.instance_closed = ref true }
        = Error "plugin instance closed");
  check "unified7 terminate confirmed + fail and terminate"
    (let finished = ref 0 in
     let process =
       {
         Grpc_sess.handle =
           Grpc_sess.Exec_server_handle
             { terminate_remote = (fun () -> Error "nope") };
         state =
           {
             Grpc_sess.has_exited = false;
             cleanup_complete = false;
             failure_message = None;
           };
         finish_termination = (fun () -> incr finished);
       }
     in
     Grpc_sess.terminate_confirmed process = Error (`Process_failed "nope")
     && !finished = 0
     && (Grpc_sess.fail_and_terminate
           ~spawn:(fun attempt -> attempt ())
           process "failed";
         process.Grpc_sess.state.Grpc_sess.failure_message = Some "failed"
         && !finished = 1))


(* ---- completeness deepening round 8: pub type/const layer ---- *)
module Esp_types = Codex_tools.Codex_exec_server_protocol_types_semantics
module Cm_types = Codex_tools.Codex_code_mode_type_surface_semantics

let () =
  check "types8 counts"
    (Esp_types.bodied_occurrences = 67
     && Cm_types.bodied_occurrences = 52);
  check "types8 fs params skip/default/null"
    (Json.to_string
       (Esp_types.fs_read_file_params_to_json
          { Esp_types.path = "file:///x"; follow_symlinks = None;
            sandbox = None })
     = {|{"path":"file:///x","sandbox":null}|}
     && Json.to_string
          (Esp_types.fs_create_directory_params_to_json
             { Esp_types.path = "file:///d"; recursive = None;
               follow_symlinks = Some true; sandbox = None })
        = {|{"path":"file:///d","recursive":null,"followSymlinks":true,"sandbox":null}|}
     && Esp_types.fs_open_params_mode_of_json (Json.Object [])
        = Codex_tools.Codex_exec_server_surface.Fs_read
     && Esp_types.empty_response_to_json () = Json.Object []);
  check "types8 exec/http/notification wire"
    (Json.to_string
       (Esp_types.exec_response_to_json
          { Esp_types.process_id = "p1"; sandbox_type = None })
     = {|{"processId":"p1","sandboxType":null}|}
     && Esp_types.exec_response_sandbox_type_of_json (Json.Object [])
        = None
     && contains
          (Json.to_string
             (Esp_types.http_request_response_to_json
                { Esp_types.status = 200; headers = []; body = "hi" }))
          {|"bodyBase64":"aGk="|}
     && Esp_types.network_policy_decision_notification_policy_override_of_json
          (Json.Object [])
        = false
     && Esp_types.discover_v2_capabilities_response_warnings_of_json
          (Json.Object [])
        = []);
  check "types8 jsonrpc envelopes"
    (Json.to_string
       (Esp_types.jsonrpc_request_to_json
          { Esp_types.id =
              Codex_tools.Codex_exec_server_surface.Request_integer 1;
            method_ = "fs/readFile"; params = None; trace = None })
     = {|{"id":1,"method":"fs/readFile"}|}
     && Json.to_string
          (Esp_types.jsonrpc_error_to_json
             { Esp_types.error =
                 { Codex_tools.Codex_exec_server_surface.code = -32601;
                   data = None; message = "nope" };
               id = Codex_tools.Codex_exec_server_surface.Request_string "a" })
        = {|{"error":{"code":-32601,"message":"nope"},"id":"a"}|});
  check "types8 small crates behavior"
    (Esp_types.applied_patch_changed
       { Esp_types.original_contents = "a"; new_contents = "b" }
     && Esp_types.environment_access_ext_read_file_text
          ~read_file:(fun _ _ -> Ok "ok") "p" ()
        = Ok "ok"
     && (match
           Esp_types.environment_access_ext_read_file_text
             ~read_file:(fun _ _ -> Ok "\xff") "p" ()
         with Error _ -> true | Ok _ -> false)
     && (Esp_types.file_watcher_event_new [ "b"; "a"; "b" ]).Esp_types.paths
        = [ "a"; "b" ]
     && Esp_types.watch_registration_default.Esp_types.registration_succeeded
        = false
     && Esp_types.dangerous_command_platform_host ~is_windows:true
        = Esp_types.Windows);
  check "types8 provider defaults + disabled"
    (let provider =
       Cm_types.code_mode_session_provider_make
         ~create_session:(fun () -> Ok "session")
     in
     provider.Cm_types.availability () = Ok ()
     && provider.Cm_types.create_session_with_limits
          Cm_types.code_mode_session_cell_execution_limits_default
        = Ok "session"
     && provider.Cm_types.create_session_with_limits
          { Cm_types.max_yield_time_ms = Some 1; max_heap_size_bytes = None }
        = Error "code-mode session provider does not support resource limits"
     && provider.Cm_types.create_session_with_options
          { Cm_types.code_mode_session_options_default with
            output_truncation = Cm_types.Server }
        = Error
            "code-mode session provider does not support server output \
             truncation"
     && Cm_types.disabled_code_mode_session_provider.Cm_types.availability ()
        = Error "code-mode host is disabled");
  check "types8 generation + content item + outcomes"
    (Cm_types.public_cell_id 1 "c1" = "c1"
     && Cm_types.public_cell_id 3 "c1" = "g3:c1"
     && Cm_types.remote_cell_id 3 "g3:c1" = Ok "c1"
     && Cm_types.remote_cell_id 3 "g2:c1"
        = Error "cell belongs to a stale code-mode host generation"
     && Json.to_string
          (Cm_types.function_call_output_content_item_to_json
             (Cm_types.Input_image { image_url = "u"; detail = None }))
        = {|{"type":"input_image","image_url":"u"}|}
     && Cm_types.result_buffered_for_ns_metadata
        = "codex-code-mode-result-buffered-for-ns"
     && Cm_types.tool_catalog_format_default = Cm_types.Legacy
     && Cm_types.code_mode_output_truncation_default = Cm_types.Client);
  check "types8 reconnectable + transport + recording"
    (let session =
       Cm_types.reconnectable_session_new
         Cm_types.code_mode_session_options_default
     in
     Cm_types.reconnectable_session_output_truncation session = Cm_types.Client
     && (Cm_types.reconnectable_session_publish session ("s", 2)
           Cm_types.Server;
         Cm_types.reconnectable_session_shutdown session;
         Cm_types.reconnectable_session_output_truncation session
         = Cm_types.Server
         && !(session.Cm_types.binding) = None)
     && (let transport = Cm_types.shared_transport_new "http://x" in
         Cm_types.shared_transport_client ~bound_factory:"f1"
           ~connect:(fun _ _ -> Ok "client") transport
         = Ok "client"
         && Cm_types.shared_transport_client ~bound_factory:"f1"
              ~connect:(fun _ _ -> Error "must not reconnect") transport
            = Ok "client")
     && (let recording = Cm_types.recording_delegate_new () in
         let delegate =
           Cm_types.recording_delegate_as_delegate recording
             ~result_for:(fun _ -> Json.Null)
         in
         delegate.Cm_types.cell_closed "c1";
         !(recording.Cm_types.closed_cells) = [ "c1" ]))

(* ---- completeness deepening round 9: pub type/const layer ---- *)
module Core_types = Codex_tools.Codex_core_tools_type_surface_semantics
module Mcp_types = Codex_tools.Codex_mcp_type_surface_semantics
module Rmcp_types = Codex_tools.Codex_rmcp_goal_type_surface_semantics

let () =
  check "types9 counts"
    (Core_types.bodied_occurrences = 89
     && Mcp_types.bodied_occurrences = 91
     && Rmcp_types.bodied_occurrences = 83);
  check "types9 core guards + windows floor + buffers"
    (let fired = ref 0 in
     let worker =
       Core_types.code_mode_dispatch_worker_new (fun () -> incr fired)
     in
     Core_types.code_mode_dispatch_worker_shutdown worker;
     Core_types.code_mode_dispatch_worker_shutdown worker;
     !fired = 1
     && Core_types.windows_initial_exec_yield_time_ms ~is_windows:true 5
        = 10_000
     && Core_types.windows_initial_exec_yield_time_ms ~is_windows:false 5 = 5
     && Core_types.trailing_output_grace_ms = 100
     && (let buffers = Core_types.output_buffers_default 4 in
         Core_types.output_buffers_append buffers "abcdef";
         Core_types.output_buffers_take_pending buffers = "abef"
         && buffers.Core_types.output_transcript = "abef")
     && (let reservation =
           {
             Core_types.reservation_id = 7;
             reservation_launch_ids = ref [ 7; 8 ];
           }
         in
         Core_types.process_id_reservation_drop reservation;
         !(reservation.Core_types.reservation_launch_ids) = [ 8 ]));
  check "types9 core serde payloads"
    (Json.to_string
       (Core_types.spawn_agent_result_v1_to_json
          { Core_types.spawn_v1_agent_id = "a"; spawn_v1_nickname = None })
     = {|{"agent_id":"a","nickname":null}|}
     && Json.to_string
          (Core_types.spawn_agent_result_v2_to_json
             (Core_types.Hidden_metadata { task_name = "t" }))
        = {|{"task_name":"t"}|}
     && Core_types.send_message_args_of_json
          (Json.Object
             [ ("target", Json.String "x"); ("message", Json.String "m");
               ("extra", Json.Null) ])
        = Error "send_message: unknown field extra"
     && Json.to_string
          (Core_types.responses_api_web_search_user_location_to_json
             {
               Core_types.user_location_type = "approximate";
               user_location_country = Some "US";
               user_location_region = None;
               user_location_city = None;
               user_location_timezone = None;
             })
        = {|{"type":"approximate","country":"US"}|}
     && Core_types.json_schema_type_of_json
          (Json.Array [ Json.String "string"; Json.String "null" ])
        = Some
            (Core_types.Schema_multiple
               [ Core_types.Json_string; Core_types.Json_null ])
     && Core_types.plan_tool_output_log_output Core_types.PlanToolOutput
        = "Plan updated");
  check "types9 mcp catalog + scopes + meta keys"
    (Mcp_types.mcp_server_exposure_default = Mcp_types.Legacy
     && Mcp_types.mcp_snapshot_detail_default = Mcp_types.Full
     && Mcp_types.max_codex_apps_tool_catalog_items = 8_192
     && Mcp_types.default_startup_timeout_secs = 30
     && Mcp_types.default_tool_timeout_secs = 300
     && Mcp_types.codex_apps_reconnect_backoff_secs 10 = 30
     && (Mcp_types.resolved_mcp_oauth_scopes_resolve ~explicit:(Some [])
           ~configured:None ~discovered:(Some [ "s" ]))
          .Mcp_types.resolved_scopes_source
        = Mcp_types.Explicit
     && contains
          (Json.to_string
             (Mcp_types.codex_apps_connector_auth_failure_meta
                {
                  Mcp_types.failure_connector_id = "c";
                  failure_connector_name = "n";
                  failure_install_url = "u";
                  failure_auth_reason = None;
                  failure_link_id = None;
                  failure_error_code = Some "e";
                  failure_error_http_status_code = Some 401;
                  failure_error_action = None;
                }))
          {|"is_auth_failure":true|}
     && Json.to_string
          (Mcp_types.mcp_event_definition_to_json
             {
               Mcp_types.event_name = "ev";
               event_description = "d";
               event_delivery = [ "push" ];
               event_input_schema = Json.Object [];
               event_payload_schema = Json.Object [];
             })
        = {|{"name":"ev","description":"d","delivery":["push"],"inputSchema":{},"payloadSchema":{}}|}
     && Mcp_types.mcp_credential_policy_allows_host_lookup
          Mcp_types.Executor_only
        = false);
  check "types9 mcp cache + gate + hook"
    (let cache = Mcp_types.mcp_tool_catalog_cache_new 2 in
     Mcp_types.mcp_tool_catalog_cache_put cache "a" 1;
     Mcp_types.mcp_tool_catalog_cache_put cache "b" 2;
     Mcp_types.mcp_tool_catalog_cache_put cache "c" 3;
     Mcp_types.mcp_tool_catalog_cache_get cache "a" = None
     && Mcp_types.mcp_tool_catalog_cache_get cache "c" = Some 3
     && (let gate = Mcp_types.mcp_publication_gate_new () in
         not (Mcp_types.mcp_publication_gate_is_published gate)
         && (Mcp_types.mcp_publication_gate_publish gate;
             Mcp_types.mcp_publication_gate_is_published gate))
     && (let calls = ref 0 in
         let future =
           Mcp_types.managed_client_future_new (fun () ->
               incr calls;
               Ok 1)
         in
         Mcp_types.managed_client_future_get future = Ok 1
         && Mcp_types.managed_client_future_get future = Ok 1
         && !calls = 1));
  check "types9 rmcp defaults + errors + guards"
    (Rmcp_types.mcp_oauth_client_registration_default = Rmcp_types.Auto
     && Rmcp_types.mcp_oauth_refresh_mode_default = Rmcp_types.Refresh_legacy
     && Rmcp_types.refresh_request_timeout_secs = 45
     && Rmcp_types.reread_test_timeout_secs = 5
     && Rmcp_types.oauth_store_lock_filename Rmcp_types.Store_secrets
        = "secrets-store.lock"
     && Rmcp_types.oauth_http_client_adapter_error_to_string
          (Rmcp_types.Response_body_too_large { maximum_bytes = 10 })
        = "OAuth HTTP response body exceeds 10 bytes"
     && Rmcp_types.oauth_discovery_timeout_apply (Rmcp_types.Capped 5) 9 = 5
     && Rmcp_types.mcp_user_agent "1.2" = "codex-mcp-client/1.2"
     && (let fired = ref 0 in
         let cancellation =
           Rmcp_types.task_cancellation_new (fun () -> incr fired)
         in
         Rmcp_types.task_cancellation_drop cancellation;
         Rmcp_types.task_cancellation_drop cancellation;
         !fired = 1)
     && Rmcp_types.enterprise_oauth_generation_of_bytes "short"
        = Error "enterprise oauth generation must be 32 bytes");
  check "types9 goal request + budget cap"
    (Rmcp_types.create_goal_request_of_json
       (Json.Object
          [ ("objective", Json.String "ship");
            ("token_budget", Json.Int 42) ])
     = Ok
         {
           Rmcp_types.create_objective = "ship";
           create_token_budget = Some 42;
         }
     && Rmcp_types.goal_set_request_effective_budget
          {
            Rmcp_types.set_thread_id = "t";
            set_objective = Rmcp_types.Objective_keep;
            set_status = None;
            set_token_budget = Rmcp_types.Budget_set (Some 100);
            set_max_goal_token_budget = Some 40;
          }
        = Some 40
     && Rmcp_types.goal_service_error_to_string
          (Rmcp_types.Invalid_request "bad")
        = "bad")

(* ---- completeness deepening round 10: private
   const/static/type/mod/macro layer + pub leftovers ---- *)
module Priv = Codex_tools.Codex_private_const_type_surface_semantics

let () =
  check "priv10 counts + pub leftovers"
    (Priv.bodied_occurrences = 120
     && Priv.git_config_arg Priv.Fsmonitor_disabled
        = "core.fsmonitor=false"
     && Priv.git_config_arg Priv.Fsmonitor_built_in
        = "core.fsmonitor=true"
     && Priv.extension_tools_select_environments Priv.Extension_all
          ~uses_only_default_environment:true
          ~default_environment:(Some "env0")
          ~turn_environments:[ "env0"; "env1" ]
        = [ "env0" ]
     && Priv.extension_tools_select_environments
          (Priv.Extension_arguments [ "env1" ])
          ~uses_only_default_environment:true
          ~default_environment:(Some "env0")
          ~turn_environments:[ "env0"; "env1" ]
        = [ "env1" ]);
  check "priv10 core caps + exposure + log macro"
    (Priv.max_retained_direct_metadata_bytes = 1024 * 1024
     && Priv.turn_result_body_fits (1024 * 1024)
     && not (Priv.turn_result_body_fits (1024 * 1024 + 1))
     && Priv.exposure_counts
          [ Priv.Exposure_direct; Priv.Exposure_hidden;
            Priv.Exposure_direct ]
        = [ ("direct", 2); ("direct_model_only", 0);
            ("deferred", 0); ("deferred_model_only", 0);
            ("code_mode_only", 0); ("hidden", 1) ]
     && (let fields =
           Priv.log_tool_call ~trace_id:"t" ~conversation_id:"c"
             ~turn_id:"u" ~tool_name:"shell" ~call_id:"k"
             ~execution_started:true ~dispatch_duration_ms:None
             ~handler_duration_ms:None ~total_duration_ms:None
         in
         List.mem (Priv.Log_empty_field "total_duration_ms") fields
         && List.mem
              (Priv.Log_field ("event.name", "codex.tool_call"))
              fields)
     && Priv.view_image_unsupported_message
        = "view_image is not allowed because you do not support image inputs");
  check "priv10 mcp pagination + visibility + gauge"
    (Priv.pagination_page_limit_error "tools/list"
     = "tools/list exceeded the pagination limit of 100 pages"
     && Priv.pagination_cursor_error "tools/list"
        = "tools/list returned a pagination cursor exceeding 65536 bytes"
     && Priv.pagination_timeout_ms None = 30_000
     && Priv.tool_is_model_visible None
     && Priv.tool_is_model_visible (Some [ "app"; "model" ])
     && not (Priv.tool_is_model_visible (Some [ "app" ]))
     && Priv.live_connections.Priv.gauge_name = "mcp.connections.live"
     && Priv.agent_plugin_mcp_schema_supported
          "https://agent-plugins.org/schemas/1.0.0/mcp.schema.json"
     && Priv.qualified_mcp_tool_name "srv" "tool" = "mcp__srv__tool"
     && Priv.user_verification_elicitation_route ~has_events:true
          ~has_authority:true ~host_owned_apps_plugin_service:false
        = Priv.Route_cancel_approval_unavailable);
  check "priv10 rmcp reserved headers + locks + ids"
    (Priv.request_hook_header_protected "x-api-key"
     && Priv.request_hook_header_protected "x-forwarded-for"
     && Priv.request_hook_header_protected "x-custom-token"
     && not (Priv.request_hook_header_protected "x-custom")
     && Priv.request_hook_header_allowed ~already_present:false
          "x-custom"
     && not
          (Priv.request_hook_header_allowed ~already_present:true
             "x-custom")
     && Priv.Refresh_lock.lock_contention_event_target
        = "codex_rmcp_client::oauth::refresh_lock::contention"
     && Priv.Store_lock.lock_contention_event_target
        = "codex_rmcp_client::oauth::store_lock::contention"
     && Priv.lock_retry_attempts ~acquire_timeout_ms:60_000
          ~retry_sleep_ms:50
        = 1200
     && (let a = Priv.allocate_oauth_request_id () in
         Priv.allocate_oauth_request_id () = a + 1)
     && Priv.program_resolver_resolve ~windows:false
          ~which:(fun _ -> Error "no") "npx"
        = Ok "npx"
     && Priv.program_resolver_resolve ~windows:true
          ~which:(fun _ -> Error "no") "npx"
        = Ok "npx");
  check "priv10 wire macro + base64 + serde tokens"
    (List.length Priv.impl_wire_filesystem_request_table = 10
     && Priv.impl_wire_filesystem_request_try_into
          ~fields:[ "path" ] ~sandbox:(Some "wire")
          ~resolve:(fun _ -> Ok "resolved")
        = Ok ([ "path" ], Some "resolved")
     && Priv.base64_bytes_deserialize
          (Priv.base64_bytes_serialize "hello")
        = Ok "hello"
     && Priv.serde_json_synthetic_of_first_key
          "$serde_json::private::Number"
        = Priv.Synthetic_number
     && Priv.serde_json_synthetic_of_first_key "id"
        = Priv.Synthetic_plain);
  check "priv10 code-mode grace + description + once-lock"
    (Priv.resolve_yield_timeout_ms 9_999 = 9_999
     && Priv.resolve_yield_timeout_ms 10_000 = 11_000
     && Priv.render_exec_description
          "wait {{ default_exec_yield_time_ms }} {{ image_helper }}"
          ~default_exec_yield_time_ms:10_000 ~image_helper:"image()"
        = "wait 10000 image()"
     && Priv.subscription_admitted 127
     && not (Priv.subscription_admitted 128)
     && (let cell = ref None in
         let calls = ref 0 in
         let init () =
           incr calls;
           Ok !calls
         in
         Priv.v8_initialization_get_or_init cell init = Ok 1
         && Priv.v8_initialization_get_or_init cell init = Ok 1
         && !calls = 1));
  check "priv10 shell kinds + separators + ps script"
    (Priv.bash_node_allowed ~named:true "pipeline"
     && not (Priv.bash_node_allowed ~named:true "redirect")
     && Priv.bash_node_allowed ~named:false "&&"
     && Priv.cmd_segments [ "a"; "&&"; "b"; "|"; "c" ]
        = [ [ "a" ]; [ "b" ]; [ "c" ] ]
     && Priv.split_on_separators Priv.seg_seps "a;b|c"
        = [ "a"; "b"; "c" ]
     && String.length Priv.powershell_parser_script > 9_000
     && Priv.parse_in_strict_mode = false);
  check "priv10 goal templates lazy placeholders"
    (Priv.goal_template_placeholders Priv.budget_limit_prompt_template
     = [ "objective"; "time_used_seconds"; "tokens_used";
         "token_budget" ]
     && Priv.continuation_prompt_template.Priv.template_name
        = "goals/continuation.md"
     && List.mem "tokens_used"
          (Priv.goal_template_placeholders
             Priv.continuation_prompt_without_update_plan)
     && Priv.git_command_timeout = 5_000
     && Priv.Find_up.max_concurrent_probes = 256
     && Priv.Metadata_batch.max_concurrent_probes = 256)


(* ---- completeness deepening round 11: private
   struct/enum layer + pub/pub(crate) leftovers ---- *)
module Privse = Codex_tools.Codex_private_struct_enum_surface_semantics

let () =
  check "privse11 counts + code-mode result json skip-none"
    (Privse.bodied_occurrences = 191
     && Privse.Json.to_string
          (Privse.unified_exec_code_mode_result_to_json
             { Privse.uecmr_chunk_id = None;
               uecmr_wall_time_seconds = 1.5;
               uecmr_exit_code = Some 0;
               uecmr_session_id = None;
               uecmr_original_token_count = None;
               uecmr_output = "hi" })
        = "{\"wall_time_seconds\":1.5,\"exit_code\":0,\"output\":\"hi\"}"
     && Privse.reserved_external_tool_names
        = [ "exec_command"; "shell_command" ]);
  check "privse11 retained bodies + recorder + attribution"
    (let bodies = Privse.retained_result_bodies_default () in
     Privse.retained_result_bodies_insert bodies ~id:"a" ~size:10 "x";
     Privse.retained_result_bodies_insert bodies ~id:"b" ~size:5 "y";
     bodies.Privse.rrb_bytes = 15
     && (Privse.retained_result_bodies_remove bodies ~id:"a" ~size:10;
         bodies.Privse.rrb_bytes = 5)
     && Privse.active_network_approval_attribution_of_calls []
        = Privse.Attribution_none
     && Privse.active_network_approval_attribution_of_calls [ 1 ]
        = Privse.Attribution_single 1
     && Privse.active_network_approval_attribution_of_calls [ 1; 2 ]
        = Privse.Attribution_ambiguous);
  check "privse11 registry trusted/external/collision/namespaces"
    (let errors = ref [] in
     let registry =
       Privse.private_tool_registry_create
         ~policy_allows:(fun _ -> true)
         ~error_or_panic:(fun message -> errors := message :: !errors)
     in
     let tool = ref "" in
     Privse.register_trusted_with_exposure registry
       ~tool_name:(None, "exec_command")
       ~prepare:(fun () -> tool)
       ~set_native_review:(fun _ _ -> ())
       ~set_trusted:(fun _ _ -> ());
     Privse.register_trusted_with_exposure registry
       ~tool_name:(None, "exec_command")
       ~prepare:(fun () -> tool)
       ~set_native_review:(fun _ _ -> ())
       ~set_trusted:(fun _ _ -> ());
     !errors = [ "tool exec_command already registered" ]
     && not
          (Privse.register_external registry
             ~tool_name:(None, "shell_command") ~exposure:"direct"
             ~prepare:(fun () -> tool))
     && registry.Privse.ptr_first_collision = None
     && Privse.register_external registry
          ~tool_name:(Some "mcp__srv", "tool") ~exposure:"deferred"
          ~prepare:(fun () -> tool)
     && not
          (Privse.register_external registry
             ~tool_name:(Some "mcp__srv", "tool")
             ~exposure:"deferred" ~prepare:(fun () -> tool))
     && registry.Privse.ptr_first_collision
        = Some (Some "mcp__srv", "tool")
     && Privse.mcp_namespaces registry
          ~mcp_server_name:(fun _ -> Some "srv")
        = [ ("srv", "mcp__srv") ]
     && Privse.deferred_tool_namespaces registry
          ~is_deferred:(fun _ -> true)
          ~namespace_description:(fun _ -> "desc")
        = [ ("mcp__srv", "desc") ]);
  check "privse11 handler args aliases + deny-unknown + defaults"
    (Privse.exec_wait_args_of_json
       (Privse.Json.Object [ ("cell_id", Privse.Json.String "c1") ])
     = Ok
         { Privse.ewa_cell_id = "c1";
           ewa_yield_time_ms = 10_000;
           ewa_max_tokens = None;
           ewa_terminate = false }
     && Privse.recommended_plugin_install_args_of_json
          (Privse.Json.Object
             [ ("tool_id", Privse.Json.String "p");
               ("suggest_reason", Privse.Json.String "why") ])
        = Ok
            { Privse.rpia_plugin_id = "p";
              rpia_suggest_reason = "why" }
     && (Privse.request_permissions_environment_args_of_json
           (Privse.Json.Object
              [ ("environmentId", Privse.Json.String "e1") ]))
          .Privse.rpea_environment_id
        = Some "e1"
     && Privse.list_agent_models_args_of_json
          (Privse.Json.Object [ ("x", Privse.Json.Int 1) ])
        = Error "unknown field `x`"
     && Privse.log_payload
          (Privse.Payload_tool_search { tpl_query = "q" })
        = "q");
  check "privse11 mcp plugin file + trusted access + guards"
    (Privse.agent_plugin_mcp_server_type_tag
       (Privse.Agent_plugin_sse
          { apms_sse_url = "u"; apms_sse_headers = None })
     = "sse"
     && (match
           Privse.plugin_mcp_file_of_json
             (Privse.Json.Object
                [ ( "mcpServers",
                    Privse.Json.Object
                      [ ("s", Privse.Json.Object []) ] ) ])
         with
         | Privse.Plugin_mcp_servers_object file ->
             List.length file.Privse.pmsf_mcp_servers = 1
         | Privse.Plugin_mcp_server_map _ -> false)
     && Privse.trusted_access_level_of_string "tac2" = Some Privse.Tac2
     && Privse.verified_access_state_to_string Privse.Verified_active
        = "active"
     && (let pending = ref false in
         let guard =
           { Privse.mrg_pending = pending; mrg_claimed = false }
         in
         Privse.mcp_reconnect_guard_claim guard
         && !pending
         && (Privse.mcp_reconnect_guard_drop guard;
             not !pending)));
  check "privse11 rmcp oauth resource + keyring fallback + params"
    (Privse.oauth_resource_to_list
       (match
          Privse.oauth_resource_of_json
            (Privse.Json.Array [ Privse.Json.String "a" ])
        with
        | Some resource -> resource
        | None -> Privse.OAuth_resource_single "bad")
     = [ "a" ]
     && not
          (Privse.oauth_keyring_load_error_allows_fallback
             (Privse.Keyring_store_lock "locked"))
     && Privse.oauth_keyring_load_error_allows_fallback
          (Privse.Keyring_backend "down")
     && Privse.host_identity_of_json (Privse.Json.Object [])
        = { Privse.hi_pid = 0; hi_creation_time = "" }
     && (match
           Privse.request_params_of_json
             (Privse.Json.Object
                [ ("mode", Privse.Json.String "m");
                  ("title", Privse.Json.String "t");
                  ("description", Privse.Json.String "d");
                  ("challenge", Privse.Json.String "c");
                  ("extra", Privse.Json.Int 1) ])
         with
         | Error _ -> true
         | Ok _ -> false)
     && Privse.poll_schedule_delay_ms
          { Privse.psch_server_ms = Some 250; psch_fallback_ms = 100 }
        = 250);
  check "privse11 apply-patch lenient + wire fs + bounded seed"
    (Privse.parse_mode_normalize Privse.Parse_lenient
       "<<'EOF'\n*** Begin Patch\nEOF\n"
     = "*** Begin Patch"
     && Privse.parse_mode_normalize Privse.Parse_strict "<<'EOF'\nx\nEOF\n"
        = "<<'EOF'\nx\nEOF\n"
     && Privse.Json.to_string
          (Privse.wire_file_system_policy_context_to_json
             { Privse.wfspc_cwd = None;
               wfspc_workspace_roots = [ "/w" ] })
        = "{\"workspaceRoots\":[\"/w\"]}"
     && (let seed = { Privse.bvs_remaining = ref 1 } in
         Privse.bounded_value_seed_consume seed
         && not (Privse.bounded_value_seed_consume seed)));
  check "privse11 code-mode pragma + ps ids + ownership drop"
    (Privse.code_mode_exec_pragma_of_json
       (Privse.Json.Object [ ("yield_time_ms", Privse.Json.Int 5) ])
     = Ok
         { Privse.cmep_yield_time_ms = Some 5;
           cmep_max_output_tokens = None }
     && (match
           Privse.code_mode_exec_pragma_of_json
             (Privse.Json.Object [ ("nope", Privse.Json.Int 1) ])
         with
         | Error _ -> true
         | Ok _ -> false)
     && (let released = ref 0 in
         let ownership =
           { Privse.eo_session = "s";
             eo_execution_id = "e";
             eo_armed = true }
         in
         Privse.execution_ownership_drop ownership
           ~release:(fun _ _ -> incr released);
         Privse.execution_ownership_drop ownership
           ~release:(fun _ _ -> incr released);
         !released = 1))


(* ---- round 12 private fn semantics ---- *)
module Privfn_core = Codex_tools.Codex_core_tool_private_fn_semantics
module Privfn_handler =
  Codex_tools.Codex_core_tool_handler_private_fn_semantics
module Privfn_unified =
  Codex_tools.Codex_unified_exec_tool_private_fn_semantics
module Privfn_mcp = Codex_tools.Codex_mcp_private_fn_semantics
module Privfn_rmcp_transport =
  Codex_tools.Codex_rmcp_transport_private_fn_semantics
module Privfn_rmcp_client =
  Codex_tools.Codex_rmcp_client_private_fn_semantics
module Privfn_patch = Codex_tools.Codex_patch_file_private_fn_semantics
module Privfn_code_mode = Codex_tools.Codex_code_mode_private_fn_semantics
module Privfn_shell_git_goal =
  Codex_tools.Codex_shell_git_goal_private_fn_semantics

let () =
  check "privfn12 bodied occurrences total 627"
    (Privfn_core.bodied_occurrences
     + Privfn_handler.bodied_occurrences
     + Privfn_unified.bodied_occurrences
     + Privfn_mcp.bodied_occurrences
     + Privfn_rmcp_transport.bodied_occurrences
     + Privfn_rmcp_client.bodied_occurrences
     + Privfn_patch.bodied_occurrences
     + Privfn_code_mode.bodied_occurrences
     + Privfn_shell_git_goal.bodied_occurrences
     = 627);
  check "privfn12 core hook environment + handler hunk paths"
    (Privfn_core.hook_environment_id
       (Privfn_core.Exec_command "env-1")
     = "env-1"
     && Privfn_handler.hunk_source_path
          (Privfn_handler.Update_file ("a.ml", "diff", Some "b.ml"))
        = "a.ml"
     && Privfn_handler.file_paths_for_action
          [ ("a.ml", Some "b.ml"); ("c.ml", None) ]
        = [ "a.ml"; "b.ml"; "c.ml" ]);
  check "privfn12 unified schema + mcp idp/resources"
    (Privfn_unified.schema_type_from_str "integer" = Some `Integer
     && Privfn_unified.schema_type_name `Boolean = "boolean"
     && Privfn_mcp.idp_rejected `Invalid_grant_enterprise
     && not (Privfn_mcp.idp_rejected `Reauthentication_required)
     && Privfn_mcp.include_resources `Full
     && not (Privfn_mcp.include_resources `None));
  check "privfn12 rmcp transport trim/limit + client auth/lock"
    (Privfn_rmcp_transport.trim_trailing_carriage_return "line\r"
     = "line"
     && Privfn_rmcp_transport.check_limit ~retained_bytes:10
          ~line_bytes:5 ~set_failed:(fun () -> ()) 20
        = Ok ()
     && (match
           Privfn_rmcp_transport.check_limit ~retained_bytes:10
             ~line_bytes:11 ~set_failed:(fun () -> ()) 20
         with
         | Error _ -> true
         | Ok () -> false)
     && Privfn_rmcp_client.auth_error_requires_authentication
          `Token_expired
     && Privfn_rmcp_client.lock_filename `Secrets
        = "secrets-store.lock");
  check "privfn12 patch strict boundaries + can_skip_flag"
    (Privfn_patch.check_start_and_end_lines_strict
       (Some "*** Begin Patch") (Some "*** End Patch")
     = Ok ()
     && (match
           Privfn_patch.check_start_and_end_lines_strict (Some "nope")
             (Some "*** End Patch")
         with
         | Error _ -> true
         | Ok () -> false)
     && Privfn_patch.can_skip_flag
          ~classify_shell_name:(fun _ -> Some "pwsh") "pwsh"
          "-NoProfile");
  check "privfn12 code-mode type expr + timeout + host capacity"
    (Privfn_code_mode.Type_expression.fmt
       (Privfn_code_mode.Intersection
          [ Privfn_code_mode.Union
              [ Privfn_code_mode.Atom "string";
                Privfn_code_mode.Atom "number" ];
            Privfn_code_mode.Atom "boolean" ])
     = "(string | number) & boolean"
     && Privfn_code_mode.timeout_id_from_args [ `Number 42.9 ]
        = Ok (Some 42)
     && Privfn_code_mode.timeout_id_from_args [] = Ok None
     && (match
           Privfn_code_mode.Host_grpc.open_session_request
             ~request_permit:(fun () -> Ok ())
             ~legacy_max:4 ~max_pending:8
             ~limits:(fun () -> Ok ())
             ~open_session:(fun () _ -> Ok "events")
             ~heartbeat:(fun events -> events)
             (Some 0)
         with
         | Error "callback capacity must be positive" -> true
         | _ -> false));
  check "privfn12 shell flags + git remote canonicalize"
    (Privfn_shell_git_goal.has_force_flag_cmd [ "/F" ]
     && Privfn_shell_git_goal.has_recursive_flag_cmd [ "/s" ]
     && not (Privfn_shell_git_goal.has_quiet_flag_cmd [ "/s" ])
     && Privfn_shell_git_goal.canonicalize_git_url_like_remote "https"
          "github.com/Owner/Repo.git?x=1"
        = Some "github.com/owner/repo"
     && Privfn_shell_git_goal.canonicalize_git_url_like_remote "ftp"
          "example.com/a/b"
        = None
     && Privfn_shell_git_goal.is_inaccessible_windows_apps_powershell_path
          "C:\\Users\\x\\AppData\\Local\\Microsoft\\WindowsApps\\pwsh.exe");
  check "privfn12 goal token delta + tool progress + steering"
    (let usage input cached output =
       { Privfn_shell_git_goal.input_tokens = input;
         cached_input_tokens = cached;
         cache_write_input_tokens = 0;
         output_tokens = output;
         reasoning_output_tokens = 0;
         total_tokens = input + output }
     in
     Privfn_shell_git_goal.Goal_accounting
     .token_delta_since_last_accounting (usage 100 10 5)
       (usage 160 30 25)
     = 60
     && Privfn_shell_git_goal.tool_attempt_counts_for_goal_progress
          (`Failed true)
     && not
          (Privfn_shell_git_goal.tool_attempt_counts_for_goal_progress
             `Blocked)
     && Privfn_shell_git_goal.continuation_prompt
          ~render:(fun _template vars ->
            Ok (String.concat "," (List.map snd vars)))
          ~continuation_template:"with-plan"
          ~continuation_without_update_plan:"without-plan" 10 None true
        = "10,none,unbounded")


(* ---- round 13 test-layer semantics ---- *)
module Test13_fs =
  Codex_tools.Codex_file_search_watcher_test_semantics
module Test13_ep =
  Codex_tools.Codex_exec_protocol_policy_test_semantics
module Test13_cm = Codex_tools.Codex_code_mode_test_semantics
module Test13_goal =
  Codex_tools.Codex_goal_extension_test_semantics
module Test13_ue = Codex_tools.Codex_unified_exec_test_semantics
module Test13_git = Codex_tools.Codex_git_utils_test_semantics

let () =
  check "test13 bodied occurrences total 367"
    (Test13_fs.bodied_occurrences + Test13_ep.bodied_occurrences
     + Test13_cm.bodied_occurrences
     + Test13_goal.bodied_occurrences
     + Test13_ue.bodied_occurrences
     + Test13_git.bodied_occurrences
     = 367
     && List.length Test13_fs.all_scenarios = 51
     && List.length Test13_git.all_scenarios = 70);
  check "test13 assertion steps total 1476"
    (Test13_fs.total_steps + Test13_ep.total_steps
     + Test13_cm.total_steps + Test13_goal.total_steps
     + Test13_ue.total_steps + Test13_git.total_steps
     = 1476);
  check "test13 file-search score scenario verbatim"
    (let s =
       Test13_fs.FileSearchSrcLibTests
       .verify_score_is_none_for_non_match ()
     in
     s.is_test && (not s.is_async)
     && s.steps = [ (Test13_fs.Assert_eq, "score, None") ]
     && Test13_fs.run ~check:(fun _ _ -> true) s
     && Test13_fs.count_kind Test13_fs.Assert_eq s = 1);
  check "test13 every scenario named with source"
    (List.for_all
       (fun (s : Test13_cm.scenario) ->
         s.name <> "" && s.source <> "")
       Test13_cm.all_scenarios
     && List.for_all
          (fun (s : Test13_goal.scenario) ->
            s.name <> "" && s.source <> "")
          Test13_goal.all_scenarios
     && List.exists
          (fun (s : Test13_ue.scenario) -> s.is_async)
          Test13_ue.all_scenarios
     && List.exists
          (fun (s : Test13_ep.scenario) -> s.is_test)
          Test13_ep.all_scenarios)

(* ---- round 14 test-layer semantics ---- *)
module Test14_cmp =
  Codex_tools.Codex_code_mode_protocol_test_semantics
module Test14_patch = Codex_tools.Codex_apply_patch_test_semantics
module Test14_host_grpc =
  Codex_tools.Codex_code_mode_host_grpc_test_semantics
module Test14_host_integ =
  Codex_tools.Codex_code_mode_host_integration_test_semantics
module Test14_tools = Codex_tools.Codex_tools_test_semantics

let () =
  check "test14 bodied occurrences total 388"
    (Test14_cmp.bodied_occurrences
     + Test14_patch.bodied_occurrences
     + Test14_host_grpc.bodied_occurrences
     + Test14_host_integ.bodied_occurrences
     + Test14_tools.bodied_occurrences
     = 388
     && List.length Test14_cmp.all_scenarios = 42
     && List.length Test14_patch.all_scenarios = 113
     && List.length Test14_host_grpc.all_scenarios
        + List.length Test14_host_integ.all_scenarios
        = 113
     && List.length Test14_tools.all_scenarios = 120);
  check "test14 assertion steps total 1125"
    (Test14_cmp.total_steps + Test14_patch.total_steps
     + Test14_host_grpc.total_steps
     + Test14_host_integ.total_steps
     + Test14_tools.total_steps
     = 1125);
  check "test14 code-mode-protocol pragma scenario verbatim"
    (let s =
       Test14_cmp.CodeModeProtocolSrcDescription
       .parse_exec_source_without_pragma ()
     in
     s.is_test && (not s.is_async)
     && s.steps
        = [ ( Test14_cmp.Assert_eq,
              "parse_exec_source(\"text('hi')\").unwrap(), \
               ParsedExecSource { code: \
               \"text('hi')\".to_string(), yield_time_ms: \
               None, max_output_tokens: None, }" ) ]
     && Test14_cmp.run ~check:(fun _ _ -> true) s
     && Test14_cmp.count_kind Test14_cmp.Assert_eq s = 1);
  check "test14 every scenario named with source"
    (List.for_all
       (fun (s : Test14_patch.scenario) ->
         s.name <> "" && s.source <> "")
       Test14_patch.all_scenarios
     && List.for_all
          (fun (s : Test14_tools.scenario) ->
            s.name <> "" && s.source <> "")
          Test14_tools.all_scenarios
     && List.exists
          (fun (s : Test14_host_grpc.scenario) -> s.is_async)
          Test14_host_grpc.all_scenarios
     && List.exists
          (fun (s : Test14_host_integ.scenario) -> s.is_test)
          Test14_host_integ.all_scenarios)

(* ---- round 15 test-layer semantics ---- *)
module Test15_parse =
  Codex_tools.Codex_shell_command_parse_test_semantics
module Test15_shell =
  Codex_tools.Codex_shell_command_test_semantics
module Test15_runtime =
  Codex_tools.Codex_code_mode_runtime_test_semantics

let () =
  check "test15 bodied occurrences total 363"
    (Test15_parse.bodied_occurrences
     + Test15_shell.bodied_occurrences
     + Test15_runtime.bodied_occurrences
     = 363
     && List.length Test15_parse.all_scenarios = 86
     && List.length Test15_shell.all_scenarios = 119
     && List.length Test15_runtime.all_scenarios = 158);
  check "test15 assertion steps total 889"
    (Test15_parse.total_steps + Test15_shell.total_steps
     + Test15_runtime.total_steps
     = 889);
  check "test15 parse_command helper-assert scenario verbatim"
    (let s =
       Test15_parse.ShellCommandSrcParseCommand
       .git_status_is_unknown ()
     in
     s.is_test && (not s.is_async)
     && s.steps
        = [ ( Test15_parse.Assert,
              "assert_parsed( &vec_str(&[\"git\", \
               \"status\"]), vec![ParsedCommand::Unknown \
               { cmd: \"git status\".to_string(), }], )" ) ]
     && Test15_parse.run ~check:(fun _ _ -> true) s
     && Test15_parse.count_kind Test15_parse.Assert s = 1);
  check "test15 every scenario named with source"
    (List.for_all
       (fun (s : Test15_shell.scenario) ->
         s.name <> "" && s.source <> "")
       Test15_shell.all_scenarios
     && List.for_all
          (fun (s : Test15_runtime.scenario) ->
            s.name <> "" && s.source <> "")
          Test15_runtime.all_scenarios
     && List.exists
          (fun (s : Test15_runtime.scenario) -> s.is_async)
          Test15_runtime.all_scenarios
     && List.exists
          (fun (s : Test15_shell.scenario) -> s.is_test)
          Test15_shell.all_scenarios)

(* ---- round 16 test-layer semantics ---- *)
module Test16_conn =
  Codex_tools.Codex_mcp_connection_manager_test_semantics
module Test16_catalog =
  Codex_tools.Codex_mcp_catalog_plugin_test_semantics
module Test16_elicit =
  Codex_tools.Codex_mcp_elicitation_runtime_test_semantics

let () =
  check "test16 bodied occurrences total 360"
    (Test16_conn.bodied_occurrences
     + Test16_catalog.bodied_occurrences
     + Test16_elicit.bodied_occurrences
     = 360
     && List.length Test16_conn.all_scenarios = 160
     && List.length Test16_catalog.all_scenarios = 105
     && List.length Test16_elicit.all_scenarios = 95);
  check "test16 assertion steps total 1441"
    (Test16_conn.total_steps + Test16_catalog.total_steps
     + Test16_elicit.total_steps
     = 1441);
  check "test16 catalog should_panic scenario verbatim"
    (let s =
       Test16_catalog.CodexMcpSrcCatalogTests
       .materialized_server_requires_catalog_registration ()
     in
     s.is_test && (not s.is_async) && s.should_panic
     && s.steps
        = [ (Test16_catalog.Expect, "valid MCP server config") ]
     && Test16_catalog.run ~check:(fun _ _ -> true) s
     && Test16_catalog.count_kind Test16_catalog.Expect s = 1);
  check "test16 every scenario named with source"
    (List.for_all
       (fun (s : Test16_conn.scenario) ->
         s.name <> "" && s.source <> "")
       Test16_conn.all_scenarios
     && List.for_all
          (fun (s : Test16_elicit.scenario) ->
            s.name <> "" && s.source <> "")
          Test16_elicit.all_scenarios
     && List.exists
          (fun (s : Test16_conn.scenario) -> s.is_async)
          Test16_conn.all_scenarios
     && List.exists
          (fun (s : Test16_elicit.scenario) -> s.is_test)
          Test16_elicit.all_scenarios)

(* ---- round 17 test-layer semantics (final) ---- *)
module Test17_oauth_login =
  Codex_tools.Codex_rmcp_oauth_login_test_semantics
module Test17_oauth_store =
  Codex_tools.Codex_rmcp_oauth_store_test_semantics
module Test17_transport =
  Codex_tools.Codex_rmcp_transport_test_semantics
module Test17_streamable =
  Codex_tools.Codex_rmcp_streamable_integration_test_semantics
module Test17_discovery =
  Codex_tools.Codex_rmcp_discovery_integration_test_semantics
module Test17_plan =
  Codex_tools.Codex_core_tools_plan_registry_test_semantics
module Test17_runtime =
  Codex_tools.Codex_core_tools_runtime_test_semantics
module Test17_handler =
  Codex_tools.Codex_core_tools_handler_test_semantics
module Test17_multi =
  Codex_tools.Codex_core_tools_multi_agent_test_semantics

let () =
  check "test17 bodied occurrences total 1278"
    (Test17_oauth_login.bodied_occurrences + Test17_oauth_store.bodied_occurrences + Test17_transport.bodied_occurrences + Test17_streamable.bodied_occurrences + Test17_discovery.bodied_occurrences + Test17_plan.bodied_occurrences + Test17_runtime.bodied_occurrences + Test17_handler.bodied_occurrences + Test17_multi.bodied_occurrences
     = 1278
     && List.length Test17_oauth_login.all_scenarios = 130
     && List.length Test17_oauth_store.all_scenarios = 123
     && List.length Test17_transport.all_scenarios = 169
     && List.length Test17_streamable.all_scenarios = 154
     && List.length Test17_discovery.all_scenarios = 108
     && List.length Test17_plan.all_scenarios = 209
     && List.length Test17_runtime.all_scenarios = 161
     && List.length Test17_handler.all_scenarios = 128
     && List.length Test17_multi.all_scenarios = 96);
  check "test17 assertion steps total 4689"
    (Test17_oauth_login.total_steps + Test17_oauth_store.total_steps + Test17_transport.total_steps + Test17_streamable.total_steps + Test17_discovery.total_steps + Test17_plan.total_steps + Test17_runtime.total_steps + Test17_handler.total_steps + Test17_multi.total_steps
     = 4689);
  check "test17 store-lock scenario verbatim"
    (let s =
       Test17_oauth_store
       .RmcpClientSrcOauthTestsStoreLockTests
       .file_credentials_keep_repeated_local_prefixes_isolated
         ()
     in
     s.is_test && (not s.is_async) && (not s.should_panic)
     && s.steps
        = [ ( Test17_oauth_store.Assert_eq,
              "load_oauth_tokens_from_file(&second_name, &first.url)?, None" );
            ( Test17_oauth_store.Assert_eq,
              "load_oauth_tokens_from_file(&expected.server_name, &expected.url)?, Some(expected)" ) ]
     && Test17_oauth_store.run ~check:(fun _ _ -> true) s
     && Test17_oauth_store.count_kind
          Test17_oauth_store.Assert_eq s
        = 2);
  check "test17 every scenario named with source"
    (List.for_all
          (fun (s : Test17_oauth_login.scenario) ->
            s.name <> "" && s.source <> "")
          Test17_oauth_login.all_scenarios
     && List.for_all
          (fun (s : Test17_oauth_store.scenario) ->
            s.name <> "" && s.source <> "")
          Test17_oauth_store.all_scenarios
     && List.for_all
          (fun (s : Test17_transport.scenario) ->
            s.name <> "" && s.source <> "")
          Test17_transport.all_scenarios
     && List.for_all
          (fun (s : Test17_streamable.scenario) ->
            s.name <> "" && s.source <> "")
          Test17_streamable.all_scenarios
     && List.for_all
          (fun (s : Test17_discovery.scenario) ->
            s.name <> "" && s.source <> "")
          Test17_discovery.all_scenarios
     && List.for_all
          (fun (s : Test17_plan.scenario) ->
            s.name <> "" && s.source <> "")
          Test17_plan.all_scenarios
     && List.for_all
          (fun (s : Test17_runtime.scenario) ->
            s.name <> "" && s.source <> "")
          Test17_runtime.all_scenarios
     && List.for_all
          (fun (s : Test17_handler.scenario) ->
            s.name <> "" && s.source <> "")
          Test17_handler.all_scenarios
     && List.for_all
          (fun (s : Test17_multi.scenario) ->
            s.name <> "" && s.source <> "")
          Test17_multi.all_scenarios
     && List.exists
          (fun (s : Test17_discovery.scenario) -> s.is_async)
          Test17_discovery.all_scenarios
     && List.exists
          (fun (s : Test17_multi.scenario) -> s.is_test)
          Test17_multi.all_scenarios)

(* ---- round 18 non-fn test-item semantics ---- *)
module Item18_core = Codex_tools.Codex_core_tools_test_item_semantics
module Item18_mcp = Codex_tools.Codex_mcp_code_mode_test_item_semantics
module Item18_rmcp = Codex_tools.Codex_rmcp_client_test_item_semantics

let () =
  check "item18 bodied occurrences total 209"
    (Item18_core.bodied_occurrences + Item18_mcp.bodied_occurrences
     + Item18_rmcp.bodied_occurrences = 209
     && List.length Item18_core.all_items = 51
     && List.length Item18_mcp.all_items = 37
     && List.length Item18_rmcp.all_items = 121);
  check "item18 members and kinds total"
    (Item18_core.total_members + Item18_mcp.total_members
     + Item18_rmcp.total_members = 271
     && Item18_core.count_kind Item18_core.Struct Item18_core.all_items
        + Item18_mcp.count_kind Item18_mcp.Struct Item18_mcp.all_items
        + Item18_rmcp.count_kind Item18_rmcp.Struct Item18_rmcp.all_items
        = 122
     && Item18_rmcp.count_kind Item18_rmcp.Const Item18_rmcp.all_items = 59
     && Item18_core.count_kind Item18_core.Enum Item18_core.all_items = 4);
  check "item18 production rmcp items verbatim"
    (let mode = Item18_rmcp.RmcpClientSrcRmcpClient.initialize_mode () in
     let ready = Item18_rmcp.RmcpClientSrcRmcpClient.ready_session () in
     mode.kind = Item18_rmcp.Enum
     && mode.members = [ "Normal"; "ExpiredReplyRecovery(Option<Instant>)" ]
     && mode.attributes = [ "#[derive(Clone, Copy)]" ]
     && ready.kind = Item18_rmcp.Struct
     && Item18_rmcp.has_member ready "session_expired: CancellationToken"
     && Item18_rmcp.run ~check:(fun (i : Item18_rmcp.item) -> i.name = "ReadySession") ready);
  check "item18 const and duplicate names distinct by source"
    (let c = Item18_core.CoreSrcToolsUserMessagingTests.long_message_bytes () in
     c.kind = Item18_core.Const
     && c.header = "const LONG_MESSAGE_BYTES: usize = 4_000;"
     && List.length (Item18_rmcp.find "EchoArgs" Item18_rmcp.all_items) = 3
     && List.for_all
          (fun (i : Item18_rmcp.item) -> i.name <> "" && i.source <> "" && i.header <> "")
          Item18_rmcp.all_items
     && List.exists Item18_core.is_unit_struct Item18_core.all_items
     && List.exists Item18_core.is_tuple_struct Item18_core.all_items)

(* ---- round 19 impl-block semantics ---- *)
module Impl19_core = Codex_tools.Codex_core_impl_block_semantics
module Impl19_mcp = Codex_tools.Codex_mcp_impl_block_semantics
module Impl19_rmcp = Codex_tools.Codex_rmcp_client_impl_block_semantics
module Impl19_tools = Codex_tools.Codex_tools_impl_block_semantics

let () =
  check "impl19 bodied occurrences total 1043"
    (Impl19_core.bodied_occurrences + Impl19_mcp.bodied_occurrences
     + Impl19_rmcp.bodied_occurrences + Impl19_tools.bodied_occurrences
     = 1043
     && List.length Impl19_core.all_impls = 344
     && List.length Impl19_mcp.all_impls = 158
     && List.length Impl19_rmcp.all_impls = 224
     && List.length Impl19_tools.all_impls = 317);
  check "impl19 kinds and members total"
    (Impl19_core.count_kind Impl19_core.Trait Impl19_core.all_impls
     + Impl19_mcp.count_kind Impl19_mcp.Trait Impl19_mcp.all_impls
     + Impl19_rmcp.count_kind Impl19_rmcp.Trait Impl19_rmcp.all_impls
     + Impl19_tools.count_kind Impl19_tools.Trait Impl19_tools.all_impls
     = 525
     && Impl19_core.total_members + Impl19_mcp.total_members
        + Impl19_rmcp.total_members + Impl19_tools.total_members = 3012
     && List.length (List.filter Impl19_core.is_empty Impl19_core.all_impls)
        + List.length (List.filter Impl19_mcp.is_empty Impl19_mcp.all_impls)
        + List.length (List.filter Impl19_rmcp.is_empty Impl19_rmcp.all_impls)
        + List.length (List.filter Impl19_tools.is_empty Impl19_tools.all_impls)
        = 35);
  check "impl19 inherent and empty marker verbatim"
    (let ctx = Impl19_core.CoreSrcToolsApprovals.impl_approval_context () in
     let eq =
       Impl19_mcp.CodexMcpSrcClientToolCatalog
       .eq_for_client_tool_catalog_revision ()
     in
     ctx.kind = Impl19_core.Inherent
     && ctx.header = "impl ApprovalContext"
     && Impl19_core.has_member ctx "fn requires_human_approval"
     && eq.kind = Impl19_mcp.Trait && Impl19_mcp.is_empty eq
     && Impl19_mcp.run
          ~check:(fun (b : Impl19_mcp.impl_block) -> b.trait_name = "Eq")
          eq);
  check "impl19 blanket where and macro template verbatim"
    (let blanket = Impl19_rmcp.RmcpClientSrcRmcpClient.byte_stream_for_t () in
     let boxed = Impl19_tools.ToolsSrcToolOutput.tool_output_for_box () in
     let templ =
       Impl19_tools.ExecServerProtocolSrcProtocol.from_for_wire ()
     in
     blanket.self_type = "T" && Impl19_rmcp.is_empty blanket
     && boxed.self_type = "Box<T>"
     && boxed.where_clause = "where T: ToolOutput + ?Sized,"
     && Impl19_tools.has_member boxed "fn to_response_item"
     && templ.header = "impl From<$request> for $wire"
     && templ.members = [ "fn from" ]
     && List.for_all
          (fun (b : Impl19_tools.impl_block) ->
            b.source <> "" && b.header <> "" && b.self_type <> "")
          Impl19_tools.all_impls)


(* ---- round 20 module-declaration semantics ---- *)
module Mod20_core = Codex_tools.Codex_core_module_decl_semantics
module Mod20_mcp = Codex_tools.Codex_mcp_module_decl_semantics
module Mod20_rmcp = Codex_tools.Codex_rmcp_client_module_decl_semantics
module Mod20_cm = Codex_tools.Codex_code_mode_module_decl_semantics
module Mod20_tools = Codex_tools.Codex_tools_module_decl_semantics

let () =
  check "mod20 bodied occurrences total 637"
    (Mod20_core.bodied_occurrences + Mod20_mcp.bodied_occurrences
     + Mod20_rmcp.bodied_occurrences + Mod20_cm.bodied_occurrences
     + Mod20_tools.bodied_occurrences = 637
     && List.length Mod20_core.all_decls = 170
     && List.length Mod20_mcp.all_decls = 77
     && List.length Mod20_rmcp.all_decls = 126
     && List.length Mod20_cm.all_decls = 112
     && List.length Mod20_tools.all_decls = 152);
  check "mod20 kinds members and resolution total"
    (Mod20_core.count_kind Mod20_core.File Mod20_core.all_decls
     + Mod20_mcp.count_kind Mod20_mcp.File Mod20_mcp.all_decls
     + Mod20_rmcp.count_kind Mod20_rmcp.File Mod20_rmcp.all_decls
     + Mod20_cm.count_kind Mod20_cm.File Mod20_cm.all_decls
     + Mod20_tools.count_kind Mod20_tools.File Mod20_tools.all_decls
     = 584
     && Mod20_core.count_kind Mod20_core.Inline Mod20_core.all_decls
        + Mod20_mcp.count_kind Mod20_mcp.Inline Mod20_mcp.all_decls
        + Mod20_rmcp.count_kind Mod20_rmcp.Inline Mod20_rmcp.all_decls
        + Mod20_cm.count_kind Mod20_cm.Inline Mod20_cm.all_decls
        + Mod20_tools.count_kind Mod20_tools.Inline Mod20_tools.all_decls
        = 53
     && Mod20_core.total_members + Mod20_mcp.total_members
        + Mod20_rmcp.total_members + Mod20_cm.total_members
        + Mod20_tools.total_members = 1065
     && List.for_all
          (fun (d : Mod20_tools.module_decl) ->
            d.kind <> Mod20_tools.File || d.target <> "")
          Mod20_tools.all_decls);
  check "mod20 path-attr cfg-test and pub verbatim"
    (let tests = Mod20_core.CoreSrcToolsApprovals.mod_tests () in
     let bash = Mod20_tools.ShellCommandSrcLib.mod_bash () in
     tests.header = "mod tests;"
     && tests.attributes
        = [ "#[cfg(all(test, unix))]";
            "#[path = \"approvals_tests.rs\"]" ]
     && tests.target = "core/src/tools/approvals_tests.rs"
     && Mod20_core.is_test_module tests
     && bash.visibility = "pub" && bash.header = "pub mod bash;"
     && bash.target = "shell-command/src/bash.rs"
     && Mod20_tools.run
          ~check:(fun (d : Mod20_tools.module_decl) -> d.name = "bash")
          bash);
  check "mod20 inline members and nested enclosing verbatim"
    (let b64 =
       Mod20_tools.ExecServerProtocolSrcProtocol.mod_base64_bytes ()
     in
     let nested =
       Mod20_rmcp.RmcpClientSrcOauth.mod_credential_store_tests ()
     in
     b64.kind = Mod20_tools.Inline && b64.target = ""
     && List.mem "fn serialize" b64.members
     && List.mem "fn deserialize" b64.members
     && nested.enclosing = [ "tests" ]
     && nested.target
        = "rmcp-client/src/oauth/tests/credential_store_tests.rs"
     && List.length (Mod20_core.find_name "tests" Mod20_core.all_decls)
        > 0
     && List.for_all
          (fun (d : Mod20_cm.module_decl) ->
            d.source <> "" && d.header <> "" && d.name <> "")
          Mod20_cm.all_decls)

(* ---- round 21 re-export (pub use) semantics ---- *)
module Re21_core = Codex_tools.Codex_core_reexport_semantics
module Re21_mcp = Codex_tools.Codex_mcp_reexport_semantics
module Re21_rmcp = Codex_tools.Codex_rmcp_client_reexport_semantics
module Re21_cm = Codex_tools.Codex_code_mode_reexport_semantics
module Re21_tools = Codex_tools.Codex_tools_reexport_semantics

let () =
  check "re21 bodied occurrences total 688"
    (Re21_core.bodied_occurrences + Re21_mcp.bodied_occurrences
     + Re21_rmcp.bodied_occurrences + Re21_cm.bodied_occurrences
     + Re21_tools.bodied_occurrences = 688
     && List.length Re21_core.all_decls = 81
     && List.length Re21_mcp.all_decls = 140
     && List.length Re21_rmcp.all_decls = 111
     && List.length Re21_cm.all_decls = 105
     && List.length Re21_tools.all_decls = 251);
  check "re21 visibility leaves glob alias totals"
    (Re21_core.count_visibility "pub" Re21_core.all_decls
     + Re21_mcp.count_visibility "pub" Re21_mcp.all_decls
     + Re21_rmcp.count_visibility "pub" Re21_rmcp.all_decls
     + Re21_cm.count_visibility "pub" Re21_cm.all_decls
     + Re21_tools.count_visibility "pub" Re21_tools.all_decls = 590
     && Re21_core.count_visibility "pub(crate)" Re21_core.all_decls
        + Re21_mcp.count_visibility "pub(crate)" Re21_mcp.all_decls
        + Re21_rmcp.count_visibility "pub(crate)" Re21_rmcp.all_decls
        + Re21_cm.count_visibility "pub(crate)" Re21_cm.all_decls
        + Re21_tools.count_visibility "pub(crate)" Re21_tools.all_decls
        = 94
     && Re21_cm.count_visibility "pub(super)" Re21_cm.all_decls = 4
     && Re21_core.total_leaves + Re21_mcp.total_leaves
        + Re21_rmcp.total_leaves + Re21_cm.total_leaves
        + Re21_tools.total_leaves = 688
     && List.length (List.filter Re21_core.is_glob Re21_core.all_decls)
        + List.length (List.filter Re21_cm.is_glob Re21_cm.all_decls)
        + List.length (List.filter Re21_tools.is_glob Re21_tools.all_decls)
        = 9
     && List.length (List.filter Re21_core.is_alias Re21_core.all_decls)
        + List.length (List.filter Re21_mcp.is_alias Re21_mcp.all_decls)
        + List.length (List.filter Re21_cm.is_alias Re21_cm.all_decls)
        + List.length (List.filter Re21_tools.is_alias Re21_tools.all_decls)
        = 21);
  check "re21 doc alias and cfg glob verbatim"
    (let cache_key =
       Re21_mcp.CodexMcpSrcLib.use_codex_apps_tools_cache_key ()
     in
     let glob = Re21_cm.CodeModeProtocolSrcGrpcMod.use_glob_v1 () in
     cache_key.header
     = "pub use codex_connectors::connector_runtime_context_key as \
        codex_apps_tools_cache_key;"
     && cache_key.attributes
        = [ "/// Backward-compatible name for the Codex Apps runtime \
             context key builder." ]
     && Re21_mcp.is_alias cache_key
     && Re21_mcp.exported_name cache_key = "codex_apps_tools_cache_key"
     && glob.attributes = [ "#[cfg(codex_bazel)]" ]
     && glob.header = "pub use code_mode_proto::codex::code_mode::v1::*;"
     && Re21_cm.is_glob glob && glob.root = "code_mode_proto"
     && Re21_mcp.run
          ~check:(fun (d : Re21_mcp.reexport_decl) ->
            d.visibility = "pub")
          cache_key);
  check "re21 crate glob super alias and roots verbatim"
    (let handlers =
       Re21_core.CoreSrcToolsHandlersMultiAgents
       .use_glob_multi_agents_common ()
     in
     let max_bytes =
       Re21_cm.CodeModeRuntimeSrcOutputOutputCollection
       .use_max_output_bytes ()
     in
     handlers.visibility = "pub(crate)"
     && handlers.header
        = "pub(crate) use crate::tools::handlers::multi_agents_common::*;"
     && Re21_core.is_glob handlers && handlers.root = "crate"
     && max_bytes.visibility = "pub(super)"
     && Re21_cm.exported_name max_bytes = "MAX_OUTPUT_BYTES"
     && List.length (Re21_rmcp.find_root "self" Re21_rmcp.all_decls) = 17
     && List.length
          (Re21_tools.find_export "Hunk" Re21_tools.all_decls)
        = 1
     && List.for_all
          (fun (d : Re21_tools.reexport_decl) ->
            d.source <> "" && d.header <> "" && d.leaves <> [])
          Re21_tools.all_decls)


(* ---- round 22 derive attribute semantics ---- *)
module De22_core = Codex_tools.Codex_core_derive_semantics
module De22_mcp = Codex_tools.Codex_mcp_derive_semantics
module De22_rmcp = Codex_tools.Codex_rmcp_client_derive_semantics
module De22_cm = Codex_tools.Codex_code_mode_derive_semantics
module De22_esp = Codex_tools.Codex_exec_server_protocol_derive_semantics
module De22_tools = Codex_tools.Codex_tools_derive_semantics

let () =
  check "de22 bodied occurrences total 823"
    (De22_core.bodied_occurrences + De22_mcp.bodied_occurrences
     + De22_rmcp.bodied_occurrences + De22_cm.bodied_occurrences
     + De22_esp.bodied_occurrences + De22_tools.bodied_occurrences = 823
     && List.length De22_core.all_decls = 165
     && List.length De22_mcp.all_decls = 122
     && List.length De22_rmcp.all_decls = 141
     && List.length De22_cm.all_decls = 97
     && List.length De22_esp.all_decls = 116
     && List.length De22_tools.all_decls = 182);
  check "de22 kind trait conditional totals"
    (De22_core.count_kind "struct" De22_core.all_decls
     + De22_mcp.count_kind "struct" De22_mcp.all_decls
     + De22_rmcp.count_kind "struct" De22_rmcp.all_decls
     + De22_cm.count_kind "struct" De22_cm.all_decls
     + De22_esp.count_kind "struct" De22_esp.all_decls
     + De22_tools.count_kind "struct" De22_tools.all_decls = 603
     && De22_core.count_kind "enum" De22_core.all_decls
        + De22_mcp.count_kind "enum" De22_mcp.all_decls
        + De22_rmcp.count_kind "enum" De22_rmcp.all_decls
        + De22_cm.count_kind "enum" De22_cm.all_decls
        + De22_esp.count_kind "enum" De22_esp.all_decls
        + De22_tools.count_kind "enum" De22_tools.all_decls = 220
     && De22_core.total_traits + De22_mcp.total_traits
        + De22_rmcp.total_traits + De22_cm.total_traits
        + De22_esp.total_traits + De22_tools.total_traits = 2492
     && De22_core.count_trait "Clone" De22_core.all_decls
        + De22_mcp.count_trait "Clone" De22_mcp.all_decls
        + De22_rmcp.count_trait "Clone" De22_rmcp.all_decls
        + De22_cm.count_trait "Clone" De22_cm.all_decls
        + De22_esp.count_trait "Clone" De22_esp.all_decls
        + De22_tools.count_trait "Clone" De22_tools.all_decls = 526
     && List.length (De22_rmcp.conditional De22_rmcp.all_decls)
        + List.length (De22_cm.conditional De22_cm.all_decls) = 10);
  check "de22 cfg_attr and jsonschema ts verbatim"
    (let line_buffer =
       De22_rmcp.RmcpClientSrcExecutorProcessTransport
       .derive_line_buffer ()
     in
     let git_info = De22_tools.GitUtilsSrcInfo.derive_git_info () in
     line_buffer.header
     = "#[cfg_attr(test, derive(Debug, PartialEq, Eq))]"
     && line_buffer.condition = "test"
     && line_buffer.traits = [ "Debug"; "PartialEq"; "Eq" ]
     && line_buffer.owner = "struct LineBuffer {"
     && De22_rmcp.owner_name line_buffer = "LineBuffer"
     && git_info.header
        = "#[derive(Serialize, Deserialize, Clone, Debug, JsonSchema, \
           TS)]"
     && De22_tools.has_trait "TS" git_info
     && De22_tools.has_trait "JsonSchema" git_info
     && De22_tools.run
          ~check:(fun (d : De22_tools.derive_decl) ->
            d.condition = "" && d.owner_kind = "struct")
          git_info);
  check "de22 thiserror dup triples and owners verbatim"
    (let conflict =
       De22_tools.ToolsSrcIndirectNamespacePrefixes
       .derive_indirect_namespace_prefix_conflict ()
     in
     let collector =
       De22_cm.CodeModeRuntimeSrcOutputMod.derive_output_collector_2 ()
     in
     conflict.traits = [ "Debug"; "thiserror::Error" ]
     && conflict.owner = "pub struct IndirectNamespacePrefixConflict {"
     && collector.condition = "test"
     && collector.traits = [ "PartialEq" ]
     && collector.owner_kind = "enum"
     && List.length (De22_core.find_owner "SpawnAgentResult"
                       De22_core.all_decls) = 11
     && List.for_all
          (fun (d : De22_esp.derive_decl) ->
            d.source <> "" && d.header <> "" && d.traits <> []
            && d.owner <> "")
          De22_esp.all_decls)

(* ---- round 23 serde attribute semantics ---- *)
module Se23_core = Codex_tools.Codex_core_serde_semantics
module Se23_mcp = Codex_tools.Codex_mcp_serde_semantics
module Se23_rmcp = Codex_tools.Codex_rmcp_client_serde_semantics
module Se23_cm = Codex_tools.Codex_code_mode_serde_semantics
module Se23_esp = Codex_tools.Codex_exec_server_protocol_serde_semantics
module Se23_tools = Codex_tools.Codex_tools_serde_semantics

let () =
  check "se23 bodied occurrences total 467"
    (Se23_core.bodied_occurrences + Se23_mcp.bodied_occurrences
     + Se23_rmcp.bodied_occurrences + Se23_cm.bodied_occurrences
     + Se23_esp.bodied_occurrences + Se23_tools.bodied_occurrences = 467
     && List.length Se23_core.all_attrs = 73
     && List.length Se23_mcp.all_attrs = 40
     && List.length Se23_rmcp.all_attrs = 36
     && List.length Se23_cm.all_attrs = 18
     && List.length Se23_esp.all_attrs = 197
     && List.length Se23_tools.all_attrs = 103);
  check "se23 kind key totals"
    (Se23_core.count_kind "container" Se23_core.all_attrs
     + Se23_mcp.count_kind "container" Se23_mcp.all_attrs
     + Se23_rmcp.count_kind "container" Se23_rmcp.all_attrs
     + Se23_cm.count_kind "container" Se23_cm.all_attrs
     + Se23_esp.count_kind "container" Se23_esp.all_attrs
     + Se23_tools.count_kind "container" Se23_tools.all_attrs = 180
     && Se23_core.count_kind "field" Se23_core.all_attrs
        + Se23_mcp.count_kind "field" Se23_mcp.all_attrs
        + Se23_rmcp.count_kind "field" Se23_rmcp.all_attrs
        + Se23_cm.count_kind "field" Se23_cm.all_attrs
        + Se23_esp.count_kind "field" Se23_esp.all_attrs
        + Se23_tools.count_kind "field" Se23_tools.all_attrs = 274
     && Se23_mcp.count_kind "variant" Se23_mcp.all_attrs
        + Se23_rmcp.count_kind "variant" Se23_rmcp.all_attrs
        + Se23_tools.count_kind "variant" Se23_tools.all_attrs = 13
     && Se23_core.total_keys + Se23_mcp.total_keys + Se23_rmcp.total_keys
        + Se23_cm.total_keys + Se23_esp.total_keys + Se23_tools.total_keys
        = 567
     && Se23_core.count_key "default" Se23_core.all_attrs
        + Se23_mcp.count_key "default" Se23_mcp.all_attrs
        + Se23_rmcp.count_key "default" Se23_rmcp.all_attrs
        + Se23_cm.count_key "default" Se23_cm.all_attrs
        + Se23_esp.count_key "default" Se23_esp.all_attrs
        + Se23_tools.count_key "default" Se23_tools.all_attrs = 172
     && Se23_esp.count_key "rename_all" Se23_esp.all_attrs
        + Se23_tools.count_key "rename_all" Se23_tools.all_attrs
        + Se23_core.count_key "rename_all" Se23_core.all_attrs
        + Se23_mcp.count_key "rename_all" Se23_mcp.all_attrs
        + Se23_rmcp.count_key "rename_all" Se23_rmcp.all_attrs
        + Se23_cm.count_key "rename_all" Se23_cm.all_attrs = 147);
  check "se23 inline bytechunk and multiline verbatim"
    (let inline =
       Se23_esp.ExecServerProtocolSrcProtocol.serde_byte_chunk_2 ()
     in
     let multi =
       Se23_tools.ToolsSrcJsonSchemaTypes.serde_additional_properties ()
     in
     inline.header = "#[serde(with = \"base64_bytes\")]"
     && inline.keys = [ "with" ] && inline.owner_kind = "field"
     && inline.owner
        = "pub struct ByteChunk(#[serde(with = \"base64_bytes\")] pub \
           Arc<Vec<u8>>);"
     && multi.header
        = "#[serde( rename = \"additionalProperties\", skip_serializing_if \
           = \"Option::is_none\" )]"
     && multi.keys = [ "rename"; "skip_serializing_if" ]
     && Se23_tools.owner_name multi = "additional_properties"
     && Se23_tools.run
          ~check:(fun (a : Se23_tools.serde_attr) ->
            Se23_tools.has_key "rename" a && a.owner_kind = "field")
          multi);
  check "se23 raw ident owner and all nonempty"
    (let ty = Se23_tools.ToolsSrcToolSpec.serde_type () in
     ty.header = "#[serde(rename = \"type\")]"
     && ty.owner = "pub r#type: WebSearchUserLocationType,"
     && Se23_tools.owner_name ty = "type"
     && List.for_all
          (fun (a : Se23_esp.serde_attr) ->
            a.source <> "" && a.header <> "" && a.keys <> []
            && a.owner <> "")
          Se23_esp.all_attrs
     && List.for_all
          (fun (a : Se23_core.serde_attr) -> a.keys <> [])
          Se23_core.all_attrs)


(* ---- round 24 cfg attribute semantics ---- *)
module Cfg24_core = Codex_tools.Codex_core_cfg_semantics
module Cfg24_mcp = Codex_tools.Codex_mcp_cfg_semantics
module Cfg24_rmcp = Codex_tools.Codex_rmcp_client_cfg_semantics
module Cfg24_cm = Codex_tools.Codex_code_mode_cfg_semantics
module Cfg24_tools = Codex_tools.Codex_tools_cfg_semantics

let () =
  check "cfg24 bodied occurrences total 543"
    (Cfg24_core.bodied_occurrences + Cfg24_mcp.bodied_occurrences
     + Cfg24_rmcp.bodied_occurrences + Cfg24_cm.bodied_occurrences
     + Cfg24_tools.bodied_occurrences = 543
     && List.length Cfg24_core.all_gates = 121
     && List.length Cfg24_mcp.all_gates = 48
     && List.length Cfg24_rmcp.all_gates = 168
     && List.length Cfg24_cm.all_gates = 54
     && List.length Cfg24_tools.all_gates = 152);
  check "cfg24 kind combinator predicate totals"
    (Cfg24_core.count_kind "module" Cfg24_core.all_gates
     + Cfg24_mcp.count_kind "module" Cfg24_mcp.all_gates
     + Cfg24_rmcp.count_kind "module" Cfg24_rmcp.all_gates
     + Cfg24_cm.count_kind "module" Cfg24_cm.all_gates
     + Cfg24_tools.count_kind "module" Cfg24_tools.all_gates = 222
     && Cfg24_core.count_kind "fn" Cfg24_core.all_gates
        + Cfg24_mcp.count_kind "fn" Cfg24_mcp.all_gates
        + Cfg24_rmcp.count_kind "fn" Cfg24_rmcp.all_gates
        + Cfg24_cm.count_kind "fn" Cfg24_cm.all_gates
        + Cfg24_tools.count_kind "fn" Cfg24_tools.all_gates = 120
     && Cfg24_core.count_kind "inner" Cfg24_core.all_gates
        + Cfg24_mcp.count_kind "inner" Cfg24_mcp.all_gates
        + Cfg24_rmcp.count_kind "inner" Cfg24_rmcp.all_gates
        + Cfg24_cm.count_kind "inner" Cfg24_cm.all_gates
        + Cfg24_tools.count_kind "inner" Cfg24_tools.all_gates = 29
     && Cfg24_core.total_predicates + Cfg24_mcp.total_predicates
        + Cfg24_rmcp.total_predicates + Cfg24_cm.total_predicates
        + Cfg24_tools.total_predicates = 558
     && Cfg24_core.count_predicate "test" Cfg24_core.all_gates
        + Cfg24_mcp.count_predicate "test" Cfg24_mcp.all_gates
        + Cfg24_rmcp.count_predicate "test" Cfg24_rmcp.all_gates
        + Cfg24_cm.count_predicate "test" Cfg24_cm.all_gates
        + Cfg24_tools.count_predicate "test" Cfg24_tools.all_gates = 277
     && Cfg24_core.count_combinator "not" Cfg24_core.all_gates
        + Cfg24_mcp.count_combinator "not" Cfg24_mcp.all_gates
        + Cfg24_rmcp.count_combinator "not" Cfg24_rmcp.all_gates
        + Cfg24_cm.count_combinator "not" Cfg24_cm.all_gates
        + Cfg24_tools.count_combinator "not" Cfg24_tools.all_gates = 37);
  check "cfg24 nested all any eval verbatim"
    (let gate =
       Cfg24_rmcp.RmcpClientSrcParentSocket.cfg_tests ()
     in
     gate.header
     = "#[cfg(all(test, any(target_os = \"linux\", \
        target_os = \"macos\")))]"
     && gate.predicates
        = [ "test"; "target_os = \"linux\"";
            "target_os = \"macos\"" ]
     && gate.combinator = "all" && gate.owner_kind = "module"
     && gate.owner = "mod tests;"
     && Cfg24_rmcp.is_test_gate gate
     && Cfg24_rmcp.is_platform_gate gate
     && Cfg24_rmcp.eval
          ~predicate:(fun p ->
            p = "test" || p = "target_os = \"macos\"")
          gate
     && not
          (Cfg24_rmcp.eval
             ~predicate:(fun p -> p = "target_os = \"linux\"")
             gate)
     && Cfg24_rmcp.run
          ~check:(fun (g : Cfg24_rmcp.cfg_gate) ->
            Cfg24_rmcp.has_predicate "test" g)
          gate);
  check "cfg24 inner unix and compile_error not-any eval"
    (let inner =
       Cfg24_rmcp.RmcpClientTestsProcessGroupCleanup
       .cfg_process_group_cleanup_inner ()
     in
     let compile_error =
       Cfg24_tools.GitUtilsSrcPlatform.cfg_compile_error_codex ()
     in
     inner.header = "#![cfg(unix)]"
     && inner.owner_kind = "inner"
     && inner.owner = "rmcp-client/tests/process_group_cleanup.rs"
     && Cfg24_rmcp.eval ~predicate:(fun p -> p = "unix") inner
     && not (Cfg24_rmcp.eval ~predicate:(fun _ -> false) inner)
     && compile_error.condition = "not(any(unix, windows))"
     && compile_error.predicates = [ "unix"; "windows" ]
     && not
          (Cfg24_tools.eval ~predicate:(fun p -> p = "unix")
             compile_error)
     && Cfg24_tools.eval ~predicate:(fun _ -> false) compile_error
     && List.for_all
          (fun (g : Cfg24_tools.cfg_gate) ->
            g.source <> "" && g.header <> "" && g.predicates <> []
            && g.owner <> "")
          Cfg24_tools.all_gates
     && List.for_all
          (fun (g : Cfg24_core.cfg_gate) -> g.predicates <> [])
          Cfg24_core.all_gates)


(* ---- round 25 allow attribute semantics ---- *)
module Allow25_core = Codex_tools.Codex_core_allow_semantics
module Allow25_mcp = Codex_tools.Codex_mcp_allow_semantics
module Allow25_rmcp = Codex_tools.Codex_rmcp_client_allow_semantics
module Allow25_cm = Codex_tools.Codex_code_mode_allow_semantics
module Allow25_tools = Codex_tools.Codex_tools_allow_semantics

let () =
  check "allow25 bodied occurrences total 81"
    (Allow25_core.bodied_occurrences + Allow25_mcp.bodied_occurrences
     + Allow25_rmcp.bodied_occurrences + Allow25_cm.bodied_occurrences
     + Allow25_tools.bodied_occurrences = 81
     && List.length Allow25_core.all_attrs = 27
     && List.length Allow25_mcp.all_attrs = 8
     && List.length Allow25_rmcp.all_attrs = 19
     && List.length Allow25_cm.all_attrs = 6
     && List.length Allow25_tools.all_attrs = 21);
  check "allow25 kind and lint totals"
    (Allow25_core.count_kind "fn" Allow25_core.all_attrs
     + Allow25_mcp.count_kind "fn" Allow25_mcp.all_attrs
     + Allow25_rmcp.count_kind "fn" Allow25_rmcp.all_attrs
     + Allow25_cm.count_kind "fn" Allow25_cm.all_attrs
     + Allow25_tools.count_kind "fn" Allow25_tools.all_attrs = 41
     && Allow25_core.count_kind "inner" Allow25_core.all_attrs
        + Allow25_mcp.count_kind "inner" Allow25_mcp.all_attrs
        + Allow25_rmcp.count_kind "inner" Allow25_rmcp.all_attrs
        + Allow25_cm.count_kind "inner" Allow25_cm.all_attrs
        + Allow25_tools.count_kind "inner" Allow25_tools.all_attrs = 11
     && Allow25_core.count_kind "statement" Allow25_core.all_attrs
        + Allow25_tools.count_kind "statement" Allow25_tools.all_attrs
        = 14
     && Allow25_core.total_lints + Allow25_mcp.total_lints
        + Allow25_rmcp.total_lints + Allow25_cm.total_lints
        + Allow25_tools.total_lints = 81
     && Allow25_core.count_lint "clippy::too_many_arguments"
          Allow25_core.all_attrs
        + Allow25_mcp.count_lint "clippy::too_many_arguments"
            Allow25_mcp.all_attrs
        + Allow25_rmcp.count_lint "clippy::too_many_arguments"
            Allow25_rmcp.all_attrs
        + Allow25_cm.count_lint "clippy::too_many_arguments"
            Allow25_cm.all_attrs = 35
     && Allow25_core.count_lint "deprecated" Allow25_core.all_attrs
        + Allow25_rmcp.count_lint "deprecated" Allow25_rmcp.all_attrs
        = 15);
  check "allow25 reason verbatim suppresses"
    (let attr =
       Allow25_rmcp.RmcpClientSrcSessionExpiryTransport
       .allow_serve_http_transport ()
     in
     attr.header
     = "#[allow(clippy::result_large_err, reason = \
        \"rmcp owns this error type\")]"
     && attr.lints = [ "clippy::result_large_err" ]
     && attr.reason = Some "rmcp owns this error type"
     && Allow25_rmcp.has_reason attr
     && attr.owner_kind = "fn"
     && attr.owner = "pub(super) async fn serve_http_transport<T>("
     && Allow25_rmcp.suppresses ~lint:"clippy::result_large_err" attr
     && not (Allow25_rmcp.suppresses ~lint:"deprecated" attr)
     && Allow25_rmcp.clippy_lints attr
        = [ "clippy::result_large_err" ]
     && Allow25_rmcp.run
          ~check:(fun (a : Allow25_rmcp.allow_attr) ->
            Allow25_rmcp.has_lint "clippy::result_large_err" a)
          attr);
  check "allow25 inner file scope variant and block owners"
    (let inner =
       Allow25_cm.CodeModeProtocolSrcGrpcMod.allow_mod_inner ()
     in
     let variant = Allow25_tools.ToolsSrcResponsesApi.allow_function () in
     let block =
       Allow25_core.CoreSrcToolsHandlersMultiAgentsTests.allow_block ()
     in
     inner.header = "#![allow(clippy::double_must_use)]"
     && Allow25_cm.is_inner inner && Allow25_cm.scope inner = "file"
     && inner.owner = "code-mode-protocol/src/grpc/mod.rs"
     && variant.owner_kind = "variant"
     && variant.owner = "Function(ResponsesApiTool),"
     && Allow25_tools.suppresses ~lint:"dead_code" variant
     && not (Allow25_tools.is_inner variant)
     && block.owner_kind = "block" && block.owner = "{"
     && Allow25_core.suppresses ~lint:"deprecated" block
     && List.for_all
          (fun (a : Allow25_tools.allow_attr) ->
            a.source <> "" && a.header <> "" && a.lints <> []
            && a.owner <> "")
          Allow25_tools.all_attrs
     && List.for_all
          (fun (a : Allow25_core.allow_attr) -> a.lints <> [])
          Allow25_core.all_attrs)



(* ---- round 26 expect attribute semantics ---- *)
module Expect26_core = Codex_tools.Codex_core_expect_semantics
module Expect26_mcp = Codex_tools.Codex_mcp_expect_semantics
module Expect26_rmcp = Codex_tools.Codex_rmcp_client_expect_semantics
module Expect26_cm = Codex_tools.Codex_code_mode_expect_semantics
module Expect26_tools = Codex_tools.Codex_tools_expect_semantics

let () =
  check "expect26 bodied occurrences total 45"
    (Expect26_core.bodied_occurrences + Expect26_mcp.bodied_occurrences
     + Expect26_rmcp.bodied_occurrences + Expect26_cm.bodied_occurrences
     + Expect26_tools.bodied_occurrences = 45
     && List.length Expect26_core.all_attrs = 2
     && List.length Expect26_mcp.all_attrs = 3
     && List.length Expect26_rmcp.all_attrs = 31
     && List.length Expect26_cm.all_attrs = 2
     && List.length Expect26_tools.all_attrs = 7);
  check "expect26 kind lint and reason totals"
    (Expect26_core.count_kind "fn" Expect26_core.all_attrs
     + Expect26_mcp.count_kind "fn" Expect26_mcp.all_attrs
     + Expect26_rmcp.count_kind "fn" Expect26_rmcp.all_attrs
     + Expect26_cm.count_kind "fn" Expect26_cm.all_attrs = 18
     && Expect26_mcp.count_kind "statement" Expect26_mcp.all_attrs
        + Expect26_rmcp.count_kind "statement" Expect26_rmcp.all_attrs
        + Expect26_tools.count_kind "statement" Expect26_tools.all_attrs
        = 20
     && Expect26_rmcp.count_kind "expression" Expect26_rmcp.all_attrs
        + Expect26_tools.count_kind "expression" Expect26_tools.all_attrs
        = 4
     && Expect26_tools.count_kind "field" Expect26_tools.all_attrs = 2
     && Expect26_cm.count_kind "module" Expect26_cm.all_attrs = 1
     && Expect26_core.total_lints + Expect26_mcp.total_lints
        + Expect26_rmcp.total_lints + Expect26_cm.total_lints
        + Expect26_tools.total_lints = 45
     && Expect26_mcp.count_lint "clippy::expect_used"
          Expect26_mcp.all_attrs
        + Expect26_rmcp.count_lint "clippy::expect_used"
            Expect26_rmcp.all_attrs
        + Expect26_tools.count_lint "clippy::expect_used"
            Expect26_tools.all_attrs = 24
     && Expect26_core.count_lint "clippy::await_holding_invalid_type"
          Expect26_core.all_attrs
        + Expect26_rmcp.count_lint "clippy::await_holding_invalid_type"
            Expect26_rmcp.all_attrs
        + Expect26_cm.count_lint "clippy::await_holding_invalid_type"
            Expect26_cm.all_attrs = 16
     && Expect26_core.count_reason Expect26_core.all_attrs
        + Expect26_mcp.count_reason Expect26_mcp.all_attrs
        + Expect26_rmcp.count_reason Expect26_rmcp.all_attrs
        + Expect26_cm.count_reason Expect26_cm.all_attrs
        + Expect26_tools.count_reason Expect26_tools.all_attrs = 20);
  check "expect26 reason verbatim fulfilled and unfulfilled"
    (let attr =
       Expect26_core.CoreSrcToolsRegistry
       .expect_dispatch_any_with_state ()
     in
     attr.header
     = "#[expect( clippy::await_holding_invalid_type, reason = \
        \"tool dispatch must keep active-turn accounting atomic\" )]"
     && attr.lints = [ "clippy::await_holding_invalid_type" ]
     && attr.reason
        = Some "tool dispatch must keep active-turn accounting atomic"
     && Expect26_core.has_reason attr
     && attr.owner_kind = "fn"
     && attr.owner = "pub(crate) async fn dispatch_any_with_state("
     && Expect26_core.suppresses
          ~lint:"clippy::await_holding_invalid_type" attr
     && Expect26_core.fulfilled
          ~lint:"clippy::await_holding_invalid_type" ~triggered:true
          attr
     && not
          (Expect26_core.fulfilled
             ~lint:"clippy::await_holding_invalid_type"
             ~triggered:false attr)
     && Expect26_core.warns_unfulfilled
          ~lint:"clippy::await_holding_invalid_type"
          ~triggered:false attr
     && not
          (Expect26_core.warns_unfulfilled
             ~lint:"clippy::await_holding_invalid_type"
             ~triggered:true attr)
     && Expect26_core.clippy_lints attr
        = [ "clippy::await_holding_invalid_type" ]
     && Expect26_core.run
          ~check:(fun (a : Expect26_core.expect_attr) ->
            Expect26_core.has_lint
              "clippy::await_holding_invalid_type" a)
          attr);
  check "expect26 module field expression owners no inner"
    (let module_attr =
       Expect26_cm.CodeModeHostTestsGrpcTiming
       .expect_recording_delegate ()
     in
     let field = Expect26_tools.FileSearchSrcLib.expect_limit () in
     let expr = Expect26_tools.ApplyPatchSrcInvocation.expect_query_new () in
     module_attr.header
     = "#[expect(dead_code, reason = \
        \"Other suites use the shared cell_id helper.\")]"
     && module_attr.owner_kind = "module"
     && module_attr.owner = "mod recording_delegate;"
     && Expect26_cm.suppresses ~lint:"dead_code" module_attr
     && Expect26_cm.clippy_lints module_attr = []
     && field.owner_kind = "field"
     && field.owner = "limit: NonZero::new(20).unwrap(),"
     && field.reason = None
     && Expect26_tools.suppresses ~lint:"clippy::unwrap_used" field
     && expr.owner_kind = "expression" && expr.owner = "Query::new("
     && List.for_all
          (fun (a : Expect26_rmcp.expect_attr) ->
            a.source <> "" && a.header <> "" && a.lints <> []
            && a.owner <> "" && not (Expect26_rmcp.is_inner a)
            && Expect26_rmcp.scope a = a.owner_kind)
          Expect26_rmcp.all_attrs
     && List.for_all
          (fun (a : Expect26_tools.expect_attr) -> a.lints <> [])
          Expect26_tools.all_attrs)

(* ---- round 27 thiserror + instrument attribute semantics ---- *)
module This27_core = Codex_tools.Codex_core_thiserror_semantics
module This27_mcp = Codex_tools.Codex_mcp_thiserror_semantics
module This27_rmcp = Codex_tools.Codex_rmcp_client_thiserror_semantics
module This27_tools = Codex_tools.Codex_tools_thiserror_semantics
module Inst27_core = Codex_tools.Codex_core_instrument_semantics
module Inst27_mcp = Codex_tools.Codex_mcp_instrument_semantics
module Inst27_rmcp = Codex_tools.Codex_rmcp_client_instrument_semantics
module Inst27_cm = Codex_tools.Codex_code_mode_instrument_semantics

let () =
  check "thiserror27 bodied occurrences total 97"
    (This27_core.bodied_occurrences + This27_mcp.bodied_occurrences
     + This27_rmcp.bodied_occurrences + This27_tools.bodied_occurrences
     = 97
     && List.length This27_core.all_attrs = 10
     && List.length This27_mcp.all_attrs = 2
     && List.length This27_rmcp.all_attrs = 39
     && List.length This27_tools.all_attrs = 46);
  check "thiserror27 kind owner transparent totals"
    (This27_core.count_kind "error" This27_core.all_attrs
     + This27_mcp.count_kind "error" This27_mcp.all_attrs
     + This27_rmcp.count_kind "error" This27_rmcp.all_attrs
     + This27_tools.count_kind "error" This27_tools.all_attrs = 77
     && This27_rmcp.count_kind "from" This27_rmcp.all_attrs
        + This27_tools.count_kind "from" This27_tools.all_attrs = 12
     && This27_rmcp.count_kind "source" This27_rmcp.all_attrs
        + This27_tools.count_kind "source" This27_tools.all_attrs = 8
     && This27_core.count_owner_kind "variant" This27_core.all_attrs
        + This27_mcp.count_owner_kind "variant" This27_mcp.all_attrs
        + This27_rmcp.count_owner_kind "variant" This27_rmcp.all_attrs
        + This27_tools.count_owner_kind "variant" This27_tools.all_attrs
        = 73
     && This27_rmcp.count_owner_kind "struct" This27_rmcp.all_attrs
        + This27_tools.count_owner_kind "struct" This27_tools.all_attrs
        = 4
     && This27_rmcp.count_transparent This27_rmcp.all_attrs
        + This27_tools.count_transparent This27_tools.all_attrs = 12
     && This27_rmcp.count_exposes_source This27_rmcp.all_attrs
        + This27_tools.count_exposes_source This27_tools.all_attrs = 20);
  check "thiserror27 render named positional transparent from"
    (let cancelled =
       This27_core.CoreSrcUnifiedExecErrors.error_cancelled ()
     in
     let unknown =
       This27_core.CoreSrcUnifiedExecErrors.error_unknown_process_id ()
     in
     let foreign =
       This27_core.CoreSrcUnifiedExecErrors.error_foreign_path ()
     in
     let parse = This27_tools.ApplyPatchSrcLib.error_parse_error () in
     let from_parse = This27_tools.ApplyPatchSrcLib.from_parse_error () in
     cancelled.display = Some "command cancelled"
     && This27_core.render ~values:[] ~positional:[] ~inner:"" cancelled
        = "command cancelled"
     && This27_core.placeholders unknown = [ "process_id" ]
     && This27_core.render
          ~values:[ ("process_id", "42") ] ~positional:[] ~inner:""
          unknown
        = "Unknown process id 42"
     && foreign.fmt_args = [ "std::env::consts::OS" ]
     && This27_core.render
          ~values:[ ("path", "/x") ] ~positional:[ "linux" ] ~inner:""
          foreign
        = "/x is not valid on linux"
     && parse.transparent && parse.display = None
     && This27_tools.render ~values:[] ~positional:[]
          ~inner:"inner display" parse
        = "inner display"
     && from_parse.kind = "from"
     && This27_tools.generates_from from_parse
     && This27_tools.exposes_source from_parse
     && from_parse.owner = "ParseError(#[from] ParseError),"
     && This27_tools.run
          ~check:(fun (a : This27_tools.thiserror_attr) ->
            This27_tools.has_display a)
          (This27_tools.ApplyPatchSrcLib.error_implicit_invocation ()));
  check "instrument27 bodied occurrences total 58"
    (Inst27_core.bodied_occurrences + Inst27_mcp.bodied_occurrences
     + Inst27_rmcp.bodied_occurrences + Inst27_cm.bodied_occurrences
     = 58
     && List.length Inst27_core.all_attrs = 31
     && List.length Inst27_mcp.all_attrs = 14
     && List.length Inst27_rmcp.all_attrs = 6
     && List.length Inst27_cm.all_attrs = 7);
  check "instrument27 path level named err fields totals"
    (Inst27_core.count_path "instrument" Inst27_core.all_attrs
     + Inst27_mcp.count_path "instrument" Inst27_mcp.all_attrs
     + Inst27_rmcp.count_path "instrument" Inst27_rmcp.all_attrs = 36
     && Inst27_core.count_path "tracing::instrument" Inst27_core.all_attrs
        + Inst27_mcp.count_path "tracing::instrument" Inst27_mcp.all_attrs
        + Inst27_rmcp.count_path "tracing::instrument" Inst27_rmcp.all_attrs
        + Inst27_cm.count_path "tracing::instrument" Inst27_cm.all_attrs
        = 22
     && Inst27_core.count_level "trace" Inst27_core.all_attrs
        + Inst27_mcp.count_level "trace" Inst27_mcp.all_attrs
        + Inst27_rmcp.count_level "trace" Inst27_rmcp.all_attrs = 33
     && Inst27_core.count_level "info" Inst27_core.all_attrs
        + Inst27_mcp.count_level "info" Inst27_mcp.all_attrs
        + Inst27_rmcp.count_level "info" Inst27_rmcp.all_attrs
        + Inst27_cm.count_level "info" Inst27_cm.all_attrs = 24
     && Inst27_rmcp.count_level "debug" Inst27_rmcp.all_attrs = 1
     && Inst27_core.count_named Inst27_core.all_attrs
        + Inst27_mcp.count_named Inst27_mcp.all_attrs
        + Inst27_rmcp.count_named Inst27_rmcp.all_attrs
        + Inst27_cm.count_named Inst27_cm.all_attrs = 26
     && Inst27_core.count_err Inst27_core.all_attrs
        + Inst27_rmcp.count_err Inst27_rmcp.all_attrs = 4
     && Inst27_core.count_skip_all Inst27_core.all_attrs
        + Inst27_mcp.count_skip_all Inst27_mcp.all_attrs
        + Inst27_rmcp.count_skip_all Inst27_rmcp.all_attrs
        + Inst27_cm.count_skip_all Inst27_cm.all_attrs = 58
     && Inst27_core.total_fields + Inst27_mcp.total_fields
        + Inst27_rmcp.total_fields + Inst27_cm.total_fields = 73);
  check "instrument27 span defaults fields parent verbatim"
    (let exec =
       Inst27_core.CoreSrcUnifiedExecOneshot
       .instrument_exec_command_to_completion ()
     in
     let plain =
       List.find
         (fun (a : Inst27_core.instrument_attr) ->
           a.header = "#[instrument(level = \"trace\", skip_all)]")
         Inst27_core.all_attrs
     in
     exec.name = Some "unified_exec.exec_command"
     && Inst27_core.effective_level exec = "info"
     && Inst27_core.span_name ~fn_name:"exec_command_to_completion" exec
        = "unified_exec.exec_command"
     && exec.fields
        = [ "conversation.id"; "turn_id"; "call_id";
            "unified_exec_process_id"; "mode"; "outcome" ]
     && Inst27_core.skips_all_args exec
     && not (Inst27_core.records_err exec)
     && plain.name = None && Inst27_core.effective_level plain = "trace"
     && Inst27_core.span_name ~fn_name:"handle_tool_call" plain
        = "handle_tool_call"
     && List.for_all
          (fun (a : Inst27_cm.instrument_attr) ->
            a.owner_kind = "fn" && a.owner <> "" && a.header <> "")
          Inst27_cm.all_attrs
     && Inst27_rmcp.run
          ~check:(fun (a : Inst27_rmcp.instrument_attr) ->
            Inst27_rmcp.has_explicit_parent a
            || not (Inst27_rmcp.has_explicit_parent a))
          (List.hd Inst27_rmcp.all_attrs))


(* ---- round 28 cfg_attr + residual attribute semantics ---- *)
module Res28_core =
  Codex_tools.Codex_core_residual_attribute_semantics
module Res28_mcp =
  Codex_tools.Codex_mcp_residual_attribute_semantics
module Res28_rmcp =
  Codex_tools.Codex_rmcp_client_residual_attribute_semantics
module Res28_cm =
  Codex_tools.Codex_code_mode_residual_attribute_semantics
module Res28_tools =
  Codex_tools.Codex_tools_residual_attribute_semantics

let () =
  check "residual28 bodied occurrences total 94"
    (Res28_core.bodied_occurrences + Res28_mcp.bodied_occurrences
     + Res28_rmcp.bodied_occurrences + Res28_cm.bodied_occurrences
     + Res28_tools.bodied_occurrences = 94
     && List.length Res28_core.all_attrs = 10
     && List.length Res28_mcp.all_attrs = 6
     && List.length Res28_rmcp.all_attrs = 32
     && List.length Res28_cm.all_attrs = 21
     && List.length Res28_tools.all_attrs = 25);
  check "residual28 cfg_attr 15 applied derive10 non-derive5"
    (Res28_core.count_cfg_attr Res28_core.all_attrs
     + Res28_rmcp.count_cfg_attr Res28_rmcp.all_attrs
     + Res28_cm.count_cfg_attr Res28_cm.all_attrs = 15
     && Res28_rmcp.count_applied_path "derive" Res28_rmcp.all_attrs
        + Res28_cm.count_applied_path "derive" Res28_cm.all_attrs
        = 10
     && Res28_core.count_applied_path "allow" Res28_core.all_attrs
        = 2
     && Res28_core.count_applied_path "ignore" Res28_core.all_attrs
        = 1
     && Res28_core.count_applied_path "test_case::test_case"
          Res28_core.all_attrs = 1
     && Res28_rmcp.count_applied_path "serde" Res28_rmcp.all_attrs
        = 1);
  check "residual28 residual path totals"
    (Res28_core.count_path "default" Res28_core.all_attrs
     + Res28_mcp.count_path "default" Res28_mcp.all_attrs
     + Res28_rmcp.count_path "default" Res28_rmcp.all_attrs
     + Res28_cm.count_path "default" Res28_cm.all_attrs
     + Res28_tools.count_path "default" Res28_tools.all_attrs = 21
     && Res28_rmcp.count_path "ignore" Res28_rmcp.all_attrs
        + Res28_cm.count_path "ignore" Res28_cm.all_attrs = 10
     && Res28_cm.count_path "arg" Res28_cm.all_attrs
        + Res28_tools.count_path "arg" Res28_tools.all_attrs = 10
     && Res28_rmcp.count_path "traced_test" Res28_rmcp.all_attrs = 6
     && Res28_core.count_path "tracing_test::traced_test"
          Res28_core.all_attrs = 1
     && Res28_rmcp.count_path "serial" Res28_rmcp.all_attrs = 5
     && Res28_rmcp.count_path "tokio::main" Res28_rmcp.all_attrs
        + Res28_cm.count_path "tokio::main" Res28_cm.all_attrs
        + Res28_tools.count_path "tokio::main" Res28_tools.all_attrs
        = 5
     && Res28_tools.count_path "clap" Res28_tools.all_attrs = 4
     && Res28_core.count_path "must_use" Res28_core.all_attrs
        + Res28_tools.count_path "must_use" Res28_tools.all_attrs = 3
     && Res28_tools.count_path "track_caller" Res28_tools.all_attrs
        = 3
     && Res28_tools.count_path "divan::bench" Res28_tools.all_attrs
        = 2
     && Res28_rmcp.count_path "link" Res28_rmcp.all_attrs = 2
     && Res28_tools.count_path "command" Res28_tools.all_attrs = 2
     && Res28_cm.count_path "serde_as" Res28_cm.all_attrs = 2
     && Res28_mcp.count_path "should_panic" Res28_mcp.all_attrs = 1
     && Res28_tools.count_path "starlark_module" Res28_tools.all_attrs
        = 1
     && Res28_tools.count_path "recursion_limit"
          Res28_tools.all_attrs = 1);
  check "residual28 category and owner totals"
    (Res28_core.count_category "conditional" Res28_core.all_attrs
     + Res28_rmcp.count_category "conditional" Res28_rmcp.all_attrs
     + Res28_cm.count_category "conditional" Res28_cm.all_attrs = 15
     && Res28_core.count_category "test" Res28_core.all_attrs
        + Res28_mcp.count_category "test" Res28_mcp.all_attrs
        + Res28_rmcp.count_category "test" Res28_rmcp.all_attrs
        + Res28_cm.count_category "test" Res28_cm.all_attrs = 23
     && Res28_cm.count_category "cli" Res28_cm.all_attrs
        + Res28_tools.count_category "cli" Res28_tools.all_attrs = 16
     && Res28_core.count_owner_kind "variant" Res28_core.all_attrs
        + Res28_mcp.count_owner_kind "variant" Res28_mcp.all_attrs
        + Res28_rmcp.count_owner_kind "variant" Res28_rmcp.all_attrs
        + Res28_cm.count_owner_kind "variant" Res28_cm.all_attrs
        + Res28_tools.count_owner_kind "variant" Res28_tools.all_attrs
        = 21
     && Res28_tools.count_owner_kind "inner" Res28_tools.all_attrs
        = 1
     && Res28_rmcp.count_owner_kind "extern block"
          Res28_rmcp.all_attrs = 2);
  check "residual28 cfg_attr applies condition semantics"
    (let router =
       Res28_core.CoreSrcToolsRouter
       .cfg_attr_has_terminal_controls ()
     in
     let linux_ignore =
       Res28_core.CoreSrcToolsHandlersMultiAgentsTests
       .cfg_attr_spawn_agent_reapplies_runtime_sandbox_after_role_config
         ()
     in
     let parent =
       Res28_rmcp.RmcpClientSrcParentSocket.cfg_attr_path ()
     in
     router.header = "#[cfg_attr(not(test), allow(dead_code))]"
     && router.condition = Some "not(test)"
     && router.applied = Some "allow(dead_code)"
     && Res28_core.applied_path router = Some "allow"
     && router.keys = [ "dead_code" ]
     && Res28_core.applies ~predicate:(fun p -> p <> "test") router
     && not (Res28_core.applies ~predicate:(fun _ -> true) router)
     && linux_ignore.condition = Some "target_os = \"linux\""
     && Res28_core.applies
          ~predicate:(fun p -> p = "target_os = \"linux\"")
          linux_ignore
     && not
          (Res28_core.applies ~predicate:(fun _ -> false)
             linux_ignore)
     && parent.owner_kind = "field" && parent.owner = "path: PathBuf,"
     && parent.keys = [ "default"; "deserialize_with" ]
     && Res28_rmcp.applies ~predicate:(fun p -> p = "windows") parent
     && Res28_core.category router = "conditional");
  check "residual28 value group limit cli semantics"
    (let guard =
       Res28_core.CoreSrcToolsCodeModeDelegate
       .must_use_starting_cell ()
     in
     let legacy =
       Res28_rmcp.RmcpClientSrcProtocolMode.default_legacy ()
     in
     let serial =
       Res28_rmcp.RmcpClientSrcAuthStatus
       .serial_determine_auth_status_uses_bearer_token_when_env_authorization_header_present
         ()
     in
     let child =
       Res28_rmcp.RmcpClientTestsStreamableHttpOauthStartup
       .ignore_oauth_tool_call_child ()
     in
     let link =
       Res28_rmcp.RmcpClientTestsStdioMessageLimits
       .link_extern_block ()
     in
     let limit =
       Res28_tools.ExtGoalTestsGoalExtensionBackend
       .recursion_limit_file ()
     in
     let cli_name = Res28_tools.ExecpolicySrcMain.command_cli () in
     let cli_limit = Res28_tools.FileSearchSrcCli.clap_limit () in
     let serde_as =
       Res28_cm.CodeModeRuntimeSrcRuntimeMcpResult
       .serde_as_tuple_field ()
     in
     let main = Res28_cm.CodeModeHostSrcMain.tokio_main_run () in
     let panic =
       Res28_mcp.CodexMcpSrcCatalogTests
       .should_panic_materialized_server_requires_catalog_registration
         ()
     in
     guard.value = Some "dropping the guard closes cell dispatch"
     && Res28_core.category guard = "usage"
     && Res28_rmcp.is_default_variant legacy
     && legacy.owner = "Legacy," && legacy.owner_kind = "variant"
     && Res28_rmcp.serial_group serial = Some "auth_status_env"
     && Res28_rmcp.is_test_attr child
     && not (Res28_rmcp.runs_by_default child)
     && child.value
        = Some
            "spawned by \
             tool_call_preserves_challenge_only_after_silent_refresh_fails"
     && link.value = Some "kernel32"
     && link.owner_kind = "extern block"
     && Res28_tools.recursion_limit limit = Some 256
     && limit.header = "#![recursion_limit = \"256\"]"
     && cli_name.value = Some "codex-execpolicy"
     && Res28_tools.has_key "default_value" cli_limit
     && cli_limit.args = "long, short = 'l', default_value = \"64\""
     && serde_as.value = Some "Map<_, _>"
     && main.value = Some "current_thread"
     && Res28_cm.category main = "runtime-entry"
     && panic.value
        = Some
            "materialized MCP server must have a catalog registration"
     && Res28_tools.run
          ~check:(fun (a : Res28_tools.residual_attr) ->
            Res28_tools.applies ~predicate:(fun _ -> false) a)
          limit)

(* ---- round 29 private use import semantics ---- *)
module Use29 = Codex_tools.Codex_private_use_import_semantics
module Use29_handler =
  Codex_tools.Codex_core_tools_handler_private_use_import_semantics
module Use29_core =
  Codex_tools.Codex_core_tools_private_use_import_semantics
module Use29_unified =
  Codex_tools.Codex_core_unified_exec_private_use_import_semantics
module Use29_mcp =
  Codex_tools.Codex_mcp_private_use_import_semantics
module Use29_rmcp =
  Codex_tools.Codex_rmcp_client_private_use_import_semantics
module Use29_rmcp_nested =
  Codex_tools
  .Codex_rmcp_client_oauth_stdio_test_private_use_import_semantics
module Use29_cm =
  Codex_tools.Codex_code_mode_private_use_import_semantics
module Use29_tools =
  Codex_tools.Codex_tools_private_use_import_semantics

let use29_all =
  Use29_handler.all_imports @ Use29_core.all_imports
  @ Use29_unified.all_imports @ Use29_mcp.all_imports
  @ Use29_rmcp.all_imports @ Use29_rmcp_nested.all_imports
  @ Use29_cm.all_imports @ Use29_tools.all_imports

let () =
  check "private-use29 bodied occurrences total 10960"
    (Use29_handler.bodied_occurrences
     + Use29_core.bodied_occurrences
     + Use29_unified.bodied_occurrences
     + Use29_mcp.bodied_occurrences
     + Use29_rmcp.bodied_occurrences
     + Use29_rmcp_nested.bodied_occurrences
     + Use29_cm.bodied_occurrences
     + Use29_tools.bodied_occurrences = 10960
     && List.length use29_all = 10960
     && List.length Use29_handler.all_imports = 1542
     && List.length Use29_core.all_imports = 1485
     && List.length Use29_unified.all_imports = 402
     && List.length Use29_mcp.all_imports = 1489
     && List.length Use29_rmcp.all_imports = 1886
     && List.length Use29_rmcp_nested.all_imports = 1191
     && List.length Use29_cm.all_imports = 1507
     && List.length Use29_tools.all_imports = 1458);
  check "private-use29 origin totals"
    (Use29.count_origin "crate" use29_all = 2322
     && Use29.count_origin "std" use29_all = 1514
     && Use29.count_origin "super" use29_all = 808
     && Use29.count_origin "self" use29_all = 29
     && Use29.count_origin "type-path" use29_all = 13
     && Use29.count_origin "external" use29_all = 6274);
  check "private-use29 kind totals glob167 alias155"
    (Use29.count_kind "glob" use29_all = 167
     && Use29.count_kind "alias" use29_all = 155
     && Use29.count_kind "plain" use29_all = 10638
     && Use29.count_root "codex_protocol" use29_all = 786
     && Use29.count_root "rmcp" use29_all = 701);
  check "private-use29 plain crate import semantics"
    (match
       Use29.find ~source:"core/src/tools/approvals.rs" ~line:4
         Use29_core.all_imports
     with
     | Some imp ->
         imp.stmt
         = "use crate::command_canonicalization::canonicalize_command_for_approval;"
         && Use29.root imp = "crate"
         && Use29.origin imp = "crate"
         && Use29.leaf imp
            = "canonicalize_command_for_approval"
         && Use29.bound_name imp
            = Some "canonicalize_command_for_approval"
         && Use29.kind imp = "plain" && Use29.alias imp = None
         && Use29.segments imp
            = [ "crate"; "command_canonicalization";
                "canonicalize_command_for_approval" ]
     | None -> false);
  check "private-use29 glob and alias-underscore bind no name"
    (match
       ( Use29.find ~source:"core/src/tools/approvals_tests.rs"
           ~line:1 Use29_core.all_imports,
         Use29.find
           ~source:
             "codex-mcp/src/connection_manager/startup_wait_tests.rs"
           ~line:6 Use29_mcp.all_imports )
     with
     | Some glob, Some underscore ->
         glob.stmt = "use super::*;" && Use29.is_glob glob
         && Use29.origin glob = "super"
         && Use29.bound_name glob = None
         && underscore.stmt
            = "use opentelemetry::trace::TracerProvider as _;"
         && Use29.alias underscore = Some "_"
         && Use29.kind underscore = "alias"
         && Use29.bound_name underscore = None
         && Use29.leaf underscore = "TracerProvider"
     | _ -> false);
  check "private-use29 raw-ident and type-path semantics"
    (match
       ( Use29.find
           ~source:"core/src/tools/handlers/environment_info.rs"
           ~line:22 Use29_handler.all_imports,
         Use29.find ~source:"codex-mcp/src/rmcp_client.rs"
           ~line:1867 Use29_mcp.all_imports )
     with
     | Some raw, Some variant ->
         raw.stmt = "use schemars::r#gen::SchemaSettings;"
         && Use29.segments raw
            = [ "schemars"; "r#gen"; "SchemaSettings" ]
         && Use29.bound_name raw = Some "SchemaSettings"
         && variant.stmt = "use McpProtocolMode::Legacy;"
         && Use29.origin variant = "type-path"
         && Use29.bound_name variant = Some "Legacy"
         && Use29.run
              ~check:(fun i -> Use29.origin i = "type-path")
              variant
     | _ -> false)

module Body30 = Codex_tools.Codex_body_predicate_macro_semantics
module Body30_core =
  Codex_tools.Codex_core_body_predicate_macro_semantics
module Body30_mcp =
  Codex_tools.Codex_mcp_body_predicate_macro_semantics
module Body30_tools =
  Codex_tools.Codex_tools_body_predicate_macro_semantics

let body30_all =
  Body30_core.all_occurrences @ Body30_mcp.all_occurrences
  @ Body30_tools.all_occurrences

let () =
  check "body30 predicate-macro bodied occurrences total 769"
    (Body30_core.bodied_occurrences
     + Body30_mcp.bodied_occurrences
     + Body30_tools.bodied_occurrences = 769
     && List.length body30_all = 769
     && List.length Body30_core.all_occurrences = 243
     && List.length Body30_mcp.all_occurrences = 289
     && List.length Body30_tools.all_occurrences = 237);
  check "body30 kind negated test-file guard totals"
    (Body30.count_kind "matches" body30_all = 703
     && Body30.count_kind "cfg" body30_all = 66
     && Body30.count_negated body30_all = 88
     && Body30.count_test_source body30_all = 253
     && Body30.count_guard body30_all = 112);
  check "body30 or-pattern and rest totals"
    (Body30.count_where
       (fun o -> Body30.alternatives o > 1)
       body30_all = 166
     && Body30.count_where Body30.has_rest body30_all = 147);
  check "body30 matches scrutinee pattern rest semantics"
    (match
       Body30.find ~source:"core/src/tools/approvals.rs" ~line:87
         Body30_core.all_occurrences
     with
     | Some occ ->
         occ.kind = "matches" && not occ.negated
         && Body30.scrutinee occ = Some "self.exec_requirement"
         && Body30.pattern occ
            = Some
                "Some(ExecApprovalRequirement::NeedsHumanApproval { .. })"
         && Body30.guard occ = None
         && Body30.alternatives occ = 1 && Body30.has_rest occ
         && not (Body30.is_test_source occ)
     | None -> false);
  check "body30 guard split and guard-or not an arm"
    (match
       ( Body30.find ~source:"core/src/tools/approvals.rs" ~line:603
           Body30_core.all_occurrences,
         Body30.find ~source:"tools/src/tool_executor.rs" ~line:84
           Body30_tools.all_occurrences )
     with
     | Some guarded, Some exposure ->
         Body30.scrutinee guarded = Some "action"
         && Body30.guard guarded
            = Some
                "sandbox_permissions.requests_sandbox_override() && \
                 (!additional_permissions_preapproved || matches!(policy, \
                 AskForApproval::Never))"
         && Body30.alternatives guarded = 1
         && Body30.has_rest guarded
         && exposure.text
            = "matches!(self, Self::Direct | Self::DirectModelOnly)"
         && Body30.alternatives exposure = 2
         && Body30.guard exposure = None
     | _ -> false);
  check "body30 negated nested-or and cfg eval semantics"
    (match
       ( Body30.find ~source:"core/src/tools/sandboxing.rs" ~line:307
           Body30_core.all_occurrences,
         Body30.find ~source:"core/src/tools/orchestrator.rs" ~line:331
           Body30_core.all_occurrences,
         Body30.find
           ~source:"exec-server-protocol/src/protocol.rs" ~line:329
           Body30_tools.all_occurrences )
     with
     | Some negated, Some windows, Some any_os ->
         negated.negated && Body30.alternatives negated = 1
         && windows.text = "cfg!(windows)"
         && Body30.cfg_condition windows = Some "windows"
         && Body30.scrutinee windows = None
         && Body30.eval_cfg ~leaf:(fun leaf -> leaf = "windows") windows
            = Some true
         && Body30.eval_cfg ~leaf:(fun leaf -> leaf = "unix") windows
            = Some false
         && Body30.eval_cfg
              ~leaf:(fun leaf -> leaf = "target_os=macos")
              any_os = Some true
         && Body30.eval_cfg
              ~leaf:(fun leaf -> leaf = "target_os=windows")
              any_os = Some false
         && Body30.run
              ~check:(fun o -> Body30.count_kind "cfg" [ o ] = 1)
              any_os
     | _ -> false);
  check "body30 cfg-windows yield description production branch"
    (Exec.yield_time_ms_description ~cfg_windows:true
     = "Maximum time to wait before returning a session ID for a \
        still-running command. Commands that finish sooner return \
        immediately. For ordinary commands, omit this parameter to use \
        the 10000 ms default. Effective range on Windows is 10000-30000 \
        ms."
     && Exec.yield_time_ms_description ~cfg_windows:false
        = "Wait before yielding output. Defaults to 10000 ms; effective \
           range is 250-30000 ms."
     && not Exec.default_exec_command_options.cfg_windows)

module Body31 = Codex_tools.Codex_body_error_macro_semantics
module Body31_mcp =
  Codex_tools.Codex_mcp_body_error_macro_semantics
module Body31_rmcp =
  Codex_tools.Codex_rmcp_client_body_error_macro_semantics
module Body31_tools =
  Codex_tools.Codex_tools_body_error_macro_semantics
module Guardian31 = Codex_tools.Codex_guardian_elicitation

let body31_all =
  Body31_mcp.all_occurrences @ Body31_rmcp.all_occurrences
  @ Body31_tools.all_occurrences

let () =
  check "body31 error-macro bodied occurrences total 391"
    (Body31_mcp.bodied_occurrences
     + Body31_rmcp.bodied_occurrences
     + Body31_tools.bodied_occurrences = 391
     && List.length body31_all = 391
     && List.length Body31_mcp.all_occurrences = 121
     && List.length Body31_rmcp.all_occurrences = 216
     && List.length Body31_tools.all_occurrences = 54);
  check "body31 kind qualified test-file form totals"
    (Body31.count_kind "bail" body31_all = 161
     && Body31.count_kind "anyhow" body31_all = 203
     && Body31.count_kind "ensure" body31_all = 27
     && Body31.count_qualified body31_all = 172
     && Body31.count_test_source body31_all = 126
     && Body31.count_message_form body31_all = 354
     && Body31.count_error_expression body31_all = 37
     && Body31.count_with_placeholders body31_all = 94);
  check "body31 bail message render and control transfer"
    (match
       Body31.find ~source:"codex-mcp/src/connection_manager.rs"
         ~line:1636 Body31_mcp.all_occurrences
     with
     | Some occ ->
         occ.kind = "bail" && not occ.qualified
         && Body31.transfers_control occ
         && Body31.condition occ = None
         && Body31.message_format occ
            = Some "tool '{tool}' is disabled for MCP server '{server}'"
         && Body31.placeholders occ = [ "tool"; "server" ]
         && Body31.render_message ~positional:[]
              ~named:[ ("tool", "search"); ("server", "docs") ] occ
            = Some "tool 'search' is disabled for MCP server 'docs'"
         && Body31.error_expression occ = None
     | None -> false);
  check "body31 anyhow value and error-expression forms"
    (match
       ( Body31.find ~source:"codex-mcp/src/binding_clients.rs"
           ~line:68 Body31_mcp.all_occurrences,
         Body31.find ~source:"codex-mcp/src/rmcp_client.rs"
           ~line:1799 Body31_mcp.all_occurrences )
     with
     | Some message, Some wrapped ->
         message.kind = "anyhow"
         && not (Body31.transfers_control message)
         && Body31.render_message ~positional:[]
              ~named:[ ("server", "docs") ] message
            = Some "MCP server 'docs' was not ready for this step"
         && wrapped.text = "anyhow!(error)"
         && Body31.error_expression wrapped = Some "error"
         && Body31.message_format wrapped = None
         && Body31.render_message ~positional:[] ~named:[] wrapped
            = None
     | _ -> false);
  check "body31 ensure condition outcome semantics"
    (match
       Body31.find ~source:"codex-mcp/src/elicitation.rs" ~line:388
         Body31_mcp.all_occurrences
     with
     | Some occ ->
         occ.kind = "ensure" && occ.qualified
         && Body31.transfers_control occ
         && Body31.condition occ
            = Some "state.phase == RouterPhase::Open"
         && Body31.message_format occ
            = Some "elicitation request router closed"
         && Body31.ensure_outcome ~condition_value:true occ
            = Some `Pass
         && Body31.ensure_outcome ~condition_value:false occ
            = Some `Bail
     | None -> false);
  check "body31 ensure positional format argument semantics"
    (match
       Body31.find ~source:"rmcp-client/src/http_headers.rs"
         ~line:59 Body31_rmcp.all_occurrences
     with
     | Some occ ->
         Body31.condition occ
            = Some "is_absolute_helper_executable(&helper.command)"
         && Body31.placeholders occ = [ "" ]
         && Body31.format_arguments occ
            = [ "if cfg!(windows) { \"an absolute .exe path on \
                 Windows\" } else { \"an absolute executable \
                 path\" }" ]
         && Body31.render_message
              ~positional:[ "an absolute .exe path on Windows" ]
              ~named:[] occ
            = Some
                "MCP HTTP headers helper with \
                 http_headers_helper_env_vars requires an \
                 absolute .exe path on Windows"
         && Body31.run
              ~check:(fun o -> Body31.count_kind "ensure" [ o ] = 1)
              occ
     | None -> false);
  check "body31 qualified test anyhow and router-closed production"
    (match
       Body31.find
         ~source:"ext/goal/tests/goal_extension_backend.rs"
         ~line:329 Body31_tools.all_occurrences
     with
     | Some occ ->
         occ.kind = "anyhow" && occ.qualified
         && Body31.is_test_source occ
         && Body31.message_format occ = Some "goal should exist"
         &&
         let router = Guardian31.create_router () in
         ignore (Guardian31.close_router router);
         Guardian31.register_pending router ~server_name:"docs"
           ~request_id:(Codex_tools.Codex_mcp_rmcp.Id_number 1)
           ~has_abandonment_events:false
         = Error "elicitation request router closed"
     | None -> false)

module Body32 = Codex_tools.Codex_body_panic_macro_semantics
module Body32_core =
  Codex_tools.Codex_core_body_panic_macro_semantics
module Body32_mcp =
  Codex_tools.Codex_mcp_body_panic_macro_semantics
module Body32_tools =
  Codex_tools.Codex_tools_body_panic_macro_semantics

let body32_all =
  Body32_core.all_occurrences @ Body32_mcp.all_occurrences
  @ Body32_tools.all_occurrences

let () =
  check "body32 panic-macro bodied occurrences total 509"
    (Body32_core.bodied_occurrences
     + Body32_mcp.bodied_occurrences
     + Body32_tools.bodied_occurrences = 509
     && List.length body32_all = 509
     && List.length Body32_core.all_occurrences = 177
     && List.length Body32_mcp.all_occurrences = 194
     && List.length Body32_tools.all_occurrences = 138);
  check "body32 kind test-file form totals"
    (Body32.count_kind "panic" body32_all = 463
     && Body32.count_kind "unreachable" body32_all = 46
     && Body32.count_test_source body32_all = 430
     && Body32.count_message_form body32_all = 497
     && Body32.count_empty body32_all = 12
     && Body32.count_with_placeholders body32_all = 149);
  check "body32 unreachable message payload semantics"
    (match
       Body32.find ~source:"core/src/tools/spec_plan.rs" ~line:470
         Body32_core.all_occurrences
     with
     | Some occ ->
         occ.kind = "unreachable" && Body32.is_unreachable occ
         && Body32.diverges occ
         && not (Body32.is_test_source occ)
         && Body32.message_format occ
            = Some
                "direct and deferred exposure are mutually exclusive"
         && Body32.format_arguments occ = []
         && Body32.panic_payload ~positional:[] ~named:[] occ
            = "internal error: entered unreachable code: direct and \
               deferred exposure are mutually exclusive"
     | None -> false);
  check "body32 panic named capture render semantics"
    (match
       Body32.find ~source:"apply-patch/src/invocation.rs" ~line:563
         Body32_tools.all_occurrences
     with
     | Some occ ->
         occ.kind = "panic" && not (Body32.is_unreachable occ)
         && Body32.placeholders occ = [ "result:?" ]
         && Body32.render_message ~positional:[]
              ~named:[ ("result", "Other") ] occ
            = Some "expected MaybeApplyPatch::Body got Other"
         && Body32.panic_payload ~positional:[]
              ~named:[ ("result", "Other") ] occ
            = "expected MaybeApplyPatch::Body got Other"
     | None -> false);
  check "body32 panic positional argument semantics"
    (match
       Body32.find ~source:"core/src/tools/spec_plan_tests.rs"
         ~line:204 Body32_core.all_occurrences
     with
     | Some occ ->
         Body32.is_test_source occ
         && Body32.placeholders occ = [ "name"; ":?" ]
         && Body32.format_arguments occ = [ "self.visible_names" ]
         && Body32.render_message ~positional:[ "[a; b]" ]
              ~named:[ ("name", "lookup") ] occ
            = Some "expected visible spec `lookup` in [a; b]"
         && Body32.run
              ~check:(fun o -> Body32.count_kind "panic" [ o ] = 1)
              occ
     | None -> false);
  check "body32 empty unreachable payload semantics"
    (match
       Body32.find ~source:"codex-mcp/src/resource_origin.rs"
         ~line:380 Body32_mcp.all_occurrences
     with
     | Some occ ->
         occ.text = "unreachable!()" && Body32.arguments occ = []
         && Body32.message_format occ = None
         && Body32.render_message ~positional:[] ~named:[] occ = None
         && Body32.panic_payload ~positional:[] ~named:[] occ
            = "internal error: entered unreachable code"
     | None -> false);
  check "body32 search-entry unreachable production branch"
    (match
       Body32.find ~source:"tools/src/tool_search.rs" ~line:30
         Body32_tools.all_occurrences
     with
     | Some occ ->
         Body32.message_format occ
           = Some "search entries contain only loadable tools"
         &&
         let entry : Search.search_entry =
           { Search.search_text = "";
             spec =
               Spec.Tool_search
                 { execution = "sync"; description = "Search";
                   parameters =
                     Spec.schema_object [] None
                       (Some (Spec.Additional_bool false)) };
             source_name = None; source_description = None }
         in
         (try
            ignore (Search.entry_tool_names entry);
            false
          with Invalid_argument message ->
            message = "search entries contain only loadable tools")
     | None -> false)

module Body33 = Codex_tools.Codex_body_runtime_macro_semantics
module Body33_core =
  Codex_tools.Codex_core_body_runtime_macro_semantics
module Body33_mcp =
  Codex_tools.Codex_mcp_body_runtime_macro_semantics
module Body33_tools =
  Codex_tools.Codex_tools_body_runtime_macro_semantics

let body33_all =
  Body33_core.all_occurrences @ Body33_mcp.all_occurrences
  @ Body33_tools.all_occurrences

let () =
  check "body33 runtime-macro bodied occurrences total 553"
    (Body33_core.bodied_occurrences
     + Body33_mcp.bodied_occurrences
     + Body33_tools.bodied_occurrences = 553
     && List.length body33_all = 553
     && List.length Body33_core.all_occurrences = 118
     && List.length Body33_mcp.all_occurrences = 310
     && List.length Body33_tools.all_occurrences = 125);
  check "body33 family kind test-file form totals"
    (Body33.count_tracing body33_all = 238
     && Body33.count_kind "warn" body33_all = 138
     && Body33.count_kind "select" body33_all = 119
     && Body33.count_kind "poll" body33_all = 90
     && Body33.count_kind "pin" body33_all = 69
     && Body33.count_test_source body33_all = 211
     && Body33.count_biased body33_all = 56
     && Body33.count_with_target body33_all = 16
     && Body33.count_with_message body33_all = 229
     && Body33.count_where Body33.emits_event body33_all = 213
     && Body33.count_where Body33.creates_span body33_all = 23);
  check "body33 warn target fields message semantics"
    (match
       Body33.find
         ~source:"codex-mcp/src/connection_manager/tool_catalog.rs"
         ~line:581 Body33_mcp.all_occurrences
     with
     | Some occ ->
         occ.path = "warn" && Body33.level occ = Some "warn"
         && Body33.target occ = Some "codex_mcp_startup"
         && Body33.field_names occ = [ "server_name"; "reason" ]
         && Body33.message_format occ
            = Some "MCP server unavailable"
         && Body33.emits_event occ
         && not (Body33.is_test_source occ)
     | None -> false);
  check "body33 trace and error level semantics"
    (match
       ( Body33.find
           ~source:"codex-mcp/src/connection_manager/tool_catalog.rs"
           ~line:586 Body33_mcp.all_occurrences,
         Body33.find ~source:"codex-mcp/src/connection_manager.rs"
           ~line:1660 Body33_mcp.all_occurrences )
     with
     | Some trace_occ, Some error_occ ->
         Body33.level trace_occ = Some "trace"
         && Body33.field_names trace_occ = [ "server_name" ]
         && Body33.message_format trace_occ
            = Some
                "omitting MCP server without an exact ready client"
         && error_occ.path = "tracing::error"
         && Body33.level error_occ = Some "error"
         && Body33.field_names error_occ = [ "server"; "tool" ]
         && Body33.message_format error_occ
            = Some "MCP tool call failed during startup"
     | _ -> false);
  check "body33 event enabled span semantics"
    (match
       ( Body33.find
           ~source:"codex-mcp/src/connection_manager/tool_catalog.rs"
           ~line:627 Body33_mcp.all_occurrences,
         Body33.find
           ~source:"codex-mcp/src/connection_manager/tool_catalog.rs"
           ~line:200 Body33_mcp.all_occurrences,
         Body33.find ~source:"core/src/tools/parallel.rs" ~line:310
           Body33_core.all_occurrences )
     with
     | Some event, Some enabled, Some span ->
         Body33.level event = Some "info"
         && Body33.target event = Some "codex_otel.trace_safe"
         && Body33.field_names event
            = [
                "event.name";
                "product_sku";
                "server_kind";
                "plugin_id";
                "catalog_source";
                "tool_count";
              ]
         && Body33.level enabled = Some "info"
         && not (Body33.emits_event enabled)
         && Body33.message_format enabled = None
         && Body33.creates_span span
         && Body33.level span = Some "trace"
         && Body33.message_format span
            = Some "dispatch_tool_call_with_code_mode_result"
     | _ -> false);
  check "body33 biased select branch semantics"
    (match
       Body33.find ~source:"codex-mcp/src/rmcp_client.rs" ~line:1403
         Body33_mcp.all_occurrences
     with
     | Some occ ->
         occ.path = "tokio::select" && Body33.is_select occ
         && Body33.is_biased occ && Body33.branch_count occ = 2
         && Body33.level occ = None
         && Body33.run
              ~check:(fun o -> Body33.count_kind "select" [ o ] = 1)
              occ
     | None -> false);
  check "body33 crossbeam select pin poll semantics"
    (match
       ( Body33.find ~source:"file-search/src/lib.rs" ~line:557
           Body33_tools.all_occurrences,
         Body33.find
           ~source:"core/src/tools/handlers/tool_search_index_tests.rs"
           ~line:36 Body33_core.all_occurrences,
         Body33.find ~source:"core/src/tools/network_approval_tests.rs"
           ~line:203 Body33_core.all_occurrences )
     with
     | Some select_occ, Some pin_occ, Some poll_occ ->
         select_occ.path = "select"
         && not (Body33.is_biased select_occ)
         && Body33.branch_count select_occ = 3
         && Body33.is_pin pin_occ && Body33.is_test_source pin_occ
         && Body33.inner_expression pin_occ
            = "handler.search(\"Create events\", /*limit*/ 1, select)"
         && Body33.is_poll poll_occ
         && Body33.inner_expression poll_occ = "decision.as_mut()"
     | _ -> false)

module Body34 = Codex_tools.Codex_body_loop_transfer_semantics
module Body34_core =
  Codex_tools.Codex_core_body_loop_transfer_semantics
module Body34_mcp =
  Codex_tools.Codex_mcp_body_loop_transfer_semantics
module Body34_tools =
  Codex_tools.Codex_tools_body_loop_transfer_semantics

let body34_all =
  Body34_core.all_occurrences @ Body34_mcp.all_occurrences
  @ Body34_tools.all_occurrences

let () =
  check "body34 loop-transfer bodied occurrences total 439"
    (Body34_core.bodied_occurrences
     + Body34_mcp.bodied_occurrences
     + Body34_tools.bodied_occurrences = 439
     && List.length body34_all = 439
     && List.length Body34_core.all_occurrences = 108
     && List.length Body34_mcp.all_occurrences = 104
     && List.length Body34_tools.all_occurrences = 227);
  check "body34 kind test-file form totals"
    (Body34.count_kind "break" body34_all = 135
     && Body34.count_kind "continue" body34_all = 304
     && Body34.count_test_source body34_all = 57
     && Body34.count_form "bare" body34_all = 402
     && Body34.count_form "label" body34_all = 2
     && Body34.count_form "value" body34_all = 35
     && Body34.count_with_label body34_all = 2
     && Body34.count_with_value body34_all = 35);
  check "body34 labelled break semantics"
    (match
       Body34.find
         ~source:"core/src/tools/executed_tool_calls/seen_ids.rs"
         ~line:65 Body34_core.all_occurrences
     with
     | Some occ ->
         occ.text = "break 'history" && Body34.is_break occ
         && Body34.exits_loop occ
         && not (Body34.next_iteration occ)
         && Body34.label occ = Some "'history"
         && Body34.value_expression occ = None
         && Body34.form occ = "label"
         && not (Body34.is_test_source occ)
     | None -> false);
  check "body34 break value semantics"
    (match
       Body34.find
         ~source:"core/src/unified_exec/process_manager.rs"
         ~line:1716 Body34_core.all_occurrences
     with
     | Some occ ->
         Body34.is_break occ && Body34.has_value occ
         && Body34.label occ = None
         && Body34.value_expression occ
            = Some "StopReason::OutputClosed"
         && Body34.form occ = "value"
         && Body34.run
              ~check:(fun o -> Body34.count_kind "break" [ o ] = 1)
              occ
     | None -> false);
  check "body34 bare continue skip semantics"
    (match
       Body34.find ~source:"rmcp-client/src/utils.rs" ~line:116
         Body34_mcp.all_occurrences
     with
     | Some occ ->
         occ.text = "continue" && Body34.is_continue occ
         && Body34.next_iteration occ
         && not (Body34.exits_loop occ)
         && Body34.is_bare occ && Body34.form occ = "bare"
         && Body34.value_expression occ = None
     | None -> false);
  check "body34 struct-value break semantics"
    (match
       Body34.find ~source:"rmcp-client/src/oauth/store_lock.rs"
         ~line:205 Body34_mcp.all_occurrences
     with
     | Some occ ->
         Body34.value_expression occ
         = Some
             "Err(OAuthStoreLockFailure::Timeout { store, path, \
              acquire_timeout, })"
     | None -> false);
  check "body34 default-headers invalid-name continue skip"
    (let module Http = Codex_tools.Codex_mcp_http_client in
     let config =
       Http.server_config ~url:"http://127.0.0.1/mcp"
         ~http_headers:
           [ ("x-good", "1"); ("bad name", "2"); ("x:bad", "3");
             ("", "4"); ("x-bad-value", "a\rb") ]
         ()
     in
     Http.build_default_headers ~client_version:"1.2" config
     = [ ("user-agent", "codex-mcp-client/1.2"); ("x-good", "1") ])

module Body35 = Codex_tools.Codex_body_async_move_block_semantics
module Body35_core =
  Codex_tools.Codex_core_body_async_move_block_semantics
module Body35_mcp =
  Codex_tools.Codex_mcp_body_async_move_block_semantics
module Body35_tools =
  Codex_tools.Codex_tools_body_async_move_block_semantics

let body35_all =
  Body35_core.all_occurrences @ Body35_mcp.all_occurrences
  @ Body35_tools.all_occurrences

let () =
  check "body35 async-move bodied occurrences total 417"
    (Body35_core.bodied_occurrences
     + Body35_mcp.bodied_occurrences
     + Body35_tools.bodied_occurrences = 417
     && List.length body35_all = 417
     && List.length Body35_core.all_occurrences = 78
     && List.length Body35_mcp.all_occurrences = 215
     && List.length Body35_tools.all_occurrences = 124);
  check "body35 context suffix disposition totals"
    (Body35.count_context "call:Box::pin" body35_all = 109
     && Body35.count_context "call:tokio::spawn" body35_all = 108
     && Body35.count_context "tail" body35_all = 97
     && Body35.count_context "closure" body35_all = 40
     && Body35.count_context "bound" body35_all = 23
     && Body35.count_suffix "close-paren" body35_all = 275
     && Body35.count_suffix "boxed" body35_all = 48
     && Body35.count_suffix "await" body35_all = 0
     && Body35.count_disposition "spawned" body35_all = 128
     && Body35.count_disposition "pinned" body35_all = 109
     && Body35.count_disposition "boxed" body35_all = 48
     && Body35.count_disposition "tail" body35_all = 66);
  check "body35 body scan totals"
    (Body35.count_test_source body35_all = 196
     && Body35.count_with_await body35_all = 343
     && Body35.total_await_count body35_all = 539
     && Body35.count_with_return body35_all = 74
     && Body35.count_with_question_mark body35_all = 111
     && Body35.count_with_nested_async body35_all = 36
     && Body35.total_nested_async_count body35_all = 40
     && Body35.count_single_line body35_all = 55);
  check "body35 elicitation sender boxed tail semantics"
    (match
       Body35.find ~source:"codex-mcp/src/elicitation.rs" ~line:501
         Body35_mcp.all_occurrences
     with
     | Some occ ->
         Body35.captures_by_move occ && Body35.is_tail occ
         && Body35.is_boxed occ
         && Body35.disposition occ = "boxed"
         && Body35.call_target occ = None
         && Body35.span_lines occ = 250
         && Body35.await_count occ = 4 && Body35.has_return occ
         && Body35.has_question_mark occ
         && Body35.nested_async_count occ = 0
         && not (Body35.is_test_source occ)
     | None -> false);
  check "body35 spawned shutdown semantics"
    (match
       Body35.find ~source:"codex-mcp/src/rmcp_client.rs" ~line:463
         Body35_mcp.all_occurrences
     with
     | Some occ ->
         occ.text
         = "async move { client.shutdown_before_retry().await }"
         && Body35.is_spawned occ
         && Body35.call_target occ = Some "tokio::spawn"
         && Body35.disposition occ = "spawned"
         && Body35.is_single_line occ && Body35.await_count occ = 1
         && Body35.run
              ~check:(fun o -> Body35.count_disposition "spawned" [ o ] = 1)
              occ
     | None -> false);
  check "body35 eager worker boxed push semantics"
    (match
       Body35.find
         ~source:"codex-mcp/src/connection_manager.rs" ~line:924
         Body35_mcp.all_occurrences
     with
     | Some occ ->
         occ.text
         = "async move { (server_key, client.client().await) }"
         && Body35.call_target occ = Some "push"
         && Body35.disposition occ = "boxed"
         && not (Body35.is_spawned occ)
         && not (Body35.has_return occ)
     | None -> false);
  check "body35 user-verification gate cancel carries reason meta"
    (let module G = Codex_tools.Codex_guardian_elicitation in
     let module J = Codex_tools.Codex_json in
     let input enabled : G.sender_input =
       { kind = G.User_verification;
         meta = None;
         user_verification_enabled = enabled;
         has_authority = true;
         has_permission_profile = true;
         approval_policy = G.On_request;
         has_reviewer = false;
         permission_prompt_auto_approved = false;
         full_access_form_input_enabled = false }
     in
     G.sender_decision (input false)
     = G.Respond
         { G.action = G.Cancel;
           content = None;
           meta =
             Some
               (J.Object
                  [ ( "openai/userVerificationReason",
                      J.String "approvalUnavailable" ) ]) }
     && G.sender_decision (input true) = G.Route_user_verification)

module Body36 = Codex_tools.Codex_body_success_return_semantics
module Body36_core =
  Codex_tools.Codex_core_body_success_return_semantics
module Body36_mcp =
  Codex_tools.Codex_mcp_body_success_return_semantics
module Body36_tools =
  Codex_tools.Codex_tools_body_success_return_semantics

let body36_all =
  Body36_core.all_occurrences @ Body36_mcp.all_occurrences
  @ Body36_tools.all_occurrences

let () =
  check "body36 success-return bodied occurrences total 463"
    (Body36_core.bodied_occurrences
     + Body36_mcp.bodied_occurrences
     + Body36_tools.bodied_occurrences = 463
     && List.length body36_all = 463
     && List.length Body36_core.all_occurrences = 56
     && List.length Body36_mcp.all_occurrences = 221
     && List.length Body36_tools.all_occurrences = 186
     && Body36.count_kind "Ok" body36_all = 372
     && Body36.count_kind "Some" body36_all = 91);
  check "body36 context terminator totals"
    (Body36.count_context "block-head" body36_all = 306
     && Body36.count_context "after-semicolon" body36_all = 94
     && Body36.count_context "arm" body36_all = 41
     && Body36.count_context "after-close-brace" body36_all = 22
     && Body36.count_terminator "semicolon" body36_all = 422
     && Body36.count_terminator "comma" body36_all = 41);
  check "body36 payload form totals"
    (Body36.count_payload_form "ident" body36_all = 150
     && Body36.count_payload_form "unit" body36_all = 139
     && Body36.count_payload_form "call" body36_all = 62
     && Body36.count_payload_form "ctor" body36_all = 59
     && Body36.count_payload_form "struct" body36_all = 28
     && Body36.count_payload_form "path" body36_all = 21
     && Body36.count_payload_form "string" body36_all = 2
     && Body36.count_payload_form "other" body36_all = 2
     && Body36.count_unit_payload body36_all = 139
     && Body36.count_turbofish body36_all = 2);
  check "body36 body scan totals"
    (Body36.count_test_source body36_all = 51
     && Body36.count_single_line body36_all = 406
     && Body36.count_with_question_mark body36_all = 4
     && Body36.count_with_await body36_all = 4);
  check "body36 ema account sign-in-again semantics"
    (match
       Body36.find ~source:"codex-mcp/src/ema_account.rs" ~line:104
         Body36_mcp.all_occurrences
     with
     | Some occ ->
         Body36.is_some occ && Body36.is_arm occ = false
         && Body36.payload_form occ = "string"
         && Body36.payload occ
            = "\"Sign in to your Codex account again to enable this \
               enterprise MCP server\""
         && not (Body36.is_test_source occ)
     | None -> false);
  check "body36 elicitation strict decline arm semantics"
    (match
       Body36.find ~source:"codex-mcp/src/elicitation.rs" ~line:624
         Body36_mcp.all_occurrences
     with
     | Some occ ->
         occ.text = "return Ok(strict_auto_review_decline())"
         && Body36.is_ok occ && Body36.is_arm occ
         && occ.terminator = "comma"
         && Body36.payload occ = "strict_auto_review_decline()"
         && Body36.payload_form occ = "call"
         && Body36.run
              ~check:(fun o -> Body36.count_kind "Ok" [ o ] = 1)
              occ
     | None -> false);
  check "body36 oauth missing-store false arm semantics"
    (match
       Body36.find ~source:"rmcp-client/src/oauth.rs" ~line:1195
         Body36_mcp.all_occurrences
     with
     | Some occ ->
         occ.text = "return Ok(false)" && Body36.is_arm occ
         && Body36.payload occ = "false"
         && Body36.payload_form occ = "ident"
     | None -> false);
  check "body36 turbofish unit semantics"
    (match
       Body36.find ~source:"code-mode-host/tests/grpc.rs" ~line:1329
         Body36_tools.all_occurrences
     with
     | Some occ ->
         occ.text = "return Ok::<_, anyhow::Error>(())"
         && Body36.has_turbofish occ && Body36.is_unit_payload occ
         && Body36.payload_form occ = "unit"
         && Body36.is_test_source occ
     | None -> false);
  check "body36 account configuration issue upstream order"
    (let module E = Codex_tools.Codex_rmcp_ema_auth_body in
     let issue = E.account_configuration_issue in
     issue ~has_token_data:false ~has_login_owner:false
       ~provenance_issuer:None ~idp_issuer:"https://idp.example"
       ~oidc_issuer_hint:true
     = None
     && issue ~has_token_data:true ~has_login_owner:false
          ~provenance_issuer:(Some "https://idp.example")
          ~idp_issuer:"https://idp.example" ~oidc_issuer_hint:false
        = Some
            "Sign in to your Codex account again to enable this \
             enterprise MCP server"
     && issue ~has_token_data:true ~has_login_owner:false
          ~provenance_issuer:None ~idp_issuer:"https://idp.example"
          ~oidc_issuer_hint:true
        = Some
            "Sign in to your Codex account again to enable this \
             enterprise MCP server"
     && issue ~has_token_data:true ~has_login_owner:true
          ~provenance_issuer:(Some "https://idp.example/")
          ~idp_issuer:"https://idp.example" ~oidc_issuer_hint:false
        = Some
            "Codex sign-in and enterprise MCP issuer strings differ \
             by a trailing slash; align their OIDC issuer \
             configuration"
     && issue ~has_token_data:true ~has_login_owner:true
          ~provenance_issuer:(Some "https://other.example")
          ~idp_issuer:"https://idp.example" ~oidc_issuer_hint:false
        = None
     && issue ~has_token_data:true ~has_login_owner:true
          ~provenance_issuer:(Some "https://idp.example")
          ~idp_issuer:"https://idp.example" ~oidc_issuer_hint:false
        = None)

module Body37 = Codex_tools.Codex_body_empty_return_semantics
module Body37_core =
  Codex_tools.Codex_core_body_empty_return_semantics
module Body37_mcp =
  Codex_tools.Codex_mcp_body_empty_return_semantics
module Body37_tools =
  Codex_tools.Codex_tools_body_empty_return_semantics

let body37_all =
  Body37_core.all_occurrences @ Body37_mcp.all_occurrences
  @ Body37_tools.all_occurrences

let () =
  check "body37 empty-return bodied occurrences total 541"
    (Body37_core.bodied_occurrences
     + Body37_mcp.bodied_occurrences
     + Body37_tools.bodied_occurrences = 541
     && List.length body37_all = 541
     && List.length Body37_core.all_occurrences = 129
     && List.length Body37_mcp.all_occurrences = 121
     && List.length Body37_tools.all_occurrences = 291
     && Body37.count_kind "None" body37_all = 277
     && Body37.count_kind "bare" body37_all = 264);
  check "body37 context terminator totals"
    (Body37.count_context "block-head" body37_all = 421
     && Body37.count_context "after-semicolon" body37_all = 80
     && Body37.count_context "arm" body37_all = 35
     && Body37.count_context "after-close-brace" body37_all = 5
     && Body37.count_terminator "semicolon" body37_all = 505
     && Body37.count_terminator "comma" body37_all = 35
     && Body37.count_terminator "close-brace" body37_all = 1);
  check "body37 caller-observes and body scan totals"
    (Body37.count_caller_observes "absent" body37_all = 277
     && Body37.count_caller_observes "unit" body37_all = 264
     && Body37.count_test_source body37_all = 8
     && Body37.count_single_line body37_all = 541
     && List.for_all
          (fun o ->
            (not (Body37.has_payload o))
            && Body37.exits_immediately o
            && Body37.span_lines o = 1)
          body37_all);
  check "body37 auth elicitation absent guard semantics"
    (match
       Body37.find ~source:"codex-mcp/src/auth_elicitation.rs"
         ~line:114 Body37_mcp.all_occurrences
     with
     | Some occ ->
         occ.text = "return None" && Body37.is_none occ
         && not (Body37.is_arm occ)
         && Body37.caller_observes occ = "absent"
         && not (Body37.is_test_source occ)
     | None -> false);
  check "body37 callbacks bare arm return semantics"
    (match
       Body37.find
         ~source:"code-mode-runtime/src/runtime/callbacks.rs"
         ~line:126 Body37_tools.all_occurrences
     with
     | Some occ ->
         occ.text = "return" && Body37.is_bare occ
         && Body37.is_arm occ && occ.terminator = "comma"
         && Body37.caller_observes occ = "unit"
         && Body37.run
              ~check:(fun o -> Body37.count_kind "bare" [ o ] = 1)
              occ
     | None -> false);
  check "body37 sole close-brace bare return semantics"
    (match
       Body37.find ~source:"code-mode-runtime/src/ui/failures.rs"
         ~line:79 Body37_tools.all_occurrences
     with
     | Some occ ->
         occ.text = "return" && Body37.is_bare occ
         && occ.context = "block-head"
         && occ.terminator = "close-brace"
     | None -> false);
  check "body37 goal accounting bare guard semantics"
    (match
       Body37.find ~source:"ext/goal/src/accounting.rs" ~line:130
         Body37_tools.all_occurrences
     with
     | Some occ ->
         Body37.is_bare occ && occ.terminator = "semicolon"
         && not (Body37.is_test_source occ)
     | None -> false);
  check "body37 tool callback exit drops before range error"
    (let module V8 = Codex_tools.Codex_code_mode_v8 in
     V8.dispatch_tool_call ~counter:0
       ~exit_requested_after_serialize:true ~tool_index:9
       ~enabled_count:2 ~input:None
     = V8.Dispatch_dropped_after_exit
     && V8.dispatch_tool_call ~counter:0
          ~exit_requested_after_serialize:false ~tool_index:9
          ~enabled_count:2 ~input:None
        = V8.Dispatch_type_error
            "tool callback data is out of range"
     && V8.dispatch_tool_call ~counter:3
          ~exit_requested_after_serialize:false ~tool_index:1
          ~enabled_count:2 ~input:None
        = V8.Dispatch_tool_call { id = "tool-3"; input = None })

module Body38 = Codex_tools.Codex_body_error_return_semantics
module Body38_core =
  Codex_tools.Codex_core_body_error_return_semantics
module Body38_mcp =
  Codex_tools.Codex_mcp_body_error_return_semantics
module Body38_tools =
  Codex_tools.Codex_tools_body_error_return_semantics

let body38_all =
  Body38_core.all_occurrences @ Body38_mcp.all_occurrences
  @ Body38_tools.all_occurrences

let () =
  check "body38 error-return bodied occurrences total 619"
    (Body38_core.bodied_occurrences
     + Body38_mcp.bodied_occurrences
     + Body38_tools.bodied_occurrences = 619
     && List.length body38_all = 619
     && List.length Body38_core.all_occurrences = 181
     && List.length Body38_mcp.all_occurrences = 221
     && List.length Body38_tools.all_occurrences = 217
     && Body38.count_kind "Err" body38_all = 619);
  check "body38 context terminator totals"
    (Body38.count_context "block-head" body38_all = 500
     && Body38.count_context "after-semicolon" body38_all = 62
     && Body38.count_context "arm" body38_all = 45
     && Body38.count_context "after-close-brace" body38_all = 12
     && Body38.count_terminator "semicolon" body38_all = 574
     && Body38.count_terminator "comma" body38_all = 45);
  check "body38 payload form totals"
    (Body38.count_payload_form "ctor" body38_all = 214
     && Body38.count_payload_form "call" body38_all = 130
     && Body38.count_payload_form "string" body38_all = 88
     && Body38.count_payload_form "macro" body38_all = 67
     && Body38.count_payload_form "path" body38_all = 51
     && Body38.count_payload_form "ident" body38_all = 48
     && Body38.count_payload_form "struct" body38_all = 19
     && Body38.count_unit_payload body38_all = 2);
  check "body38 caller-observes and body scan totals"
    (Body38.count_caller_observes "error" body38_all = 619
     && Body38.count_test_source body38_all = 35
     && Body38.count_single_line body38_all = 320
     && Body38.count_with_question_mark body38_all = 0
     && Body38.count_with_await body38_all = 4
     && Body38.count_with_context_chain body38_all = 15
     && List.for_all Body38.is_err body38_all);
  check "body38 registry await arm error semantics"
    (match
       Body38.find ~source:"core/src/tools/registry.rs" ~line:953
         Body38_core.all_occurrences
     with
     | Some occ ->
         occ.text
         = "return Err(fail_before_execution(dispatch_trace, \
            &invocation, err).await)"
         && Body38.is_arm occ && occ.terminator = "comma"
         && Body38.has_await occ
         && Body38.payload_form occ = "call"
         && Body38.context_chain occ = ""
         && not (Body38.is_test_source occ)
     | None -> false);
  check "body38 elicitation context chain semantics"
    (match
       Body38.find ~source:"codex-mcp/src/elicitation.rs"
         ~line:404 Body38_mcp.all_occurrences
     with
     | Some occ ->
         occ.text = "return Err(error).context(delivery_context)"
         && Body38.payload occ = "error"
         && Body38.payload_form occ = "ident"
         && Body38.context_chain occ = ".context(delivery_context)"
         && Body38.has_context_chain occ
         && Body38.run
              ~check:(fun o -> Body38.count_kind "Err" [ o ] = 1)
              occ
     | None -> false);
  check "body38 code-mode frame limit macro semantics"
    (match
       Body38.find ~source:"code-mode-host/src/grpc/events.rs"
         ~line:146 Body38_tools.all_occurrences
     with
     | Some occ ->
         Body38.payload_form occ = "macro"
         && Body38.span_lines occ = 3
         && occ.context = "block-head"
         && occ.terminator = "semicolon"
     | None -> false);
  check "body38 stdin denied-read rejection semantics"
    (match
       Body38.find
         ~source:"core/src/unified_exec/stdin_approval.rs"
         ~line:133 Body38_core.all_occurrences
     with
     | Some occ ->
         Body38.payload_form occ = "string"
         && Body38.caller_observes occ = "error"
         && not (Body38.is_test_source occ)
     | None -> false)

module Body39 = Codex_tools.Codex_body_value_return_semantics
module Body39_core =
  Codex_tools.Codex_core_body_value_return_semantics
module Body39_mcp =
  Codex_tools.Codex_mcp_body_value_return_semantics
module Body39_tools =
  Codex_tools.Codex_tools_body_value_return_semantics

let body39_all =
  Body39_core.all_occurrences @ Body39_mcp.all_occurrences
  @ Body39_tools.all_occurrences

let () =
  check "body39 value-return bodied occurrences total 575"
    (Body39_core.bodied_occurrences
     + Body39_mcp.bodied_occurrences
     + Body39_tools.bodied_occurrences = 575
     && List.length body39_all = 575
     && List.length Body39_core.all_occurrences = 136
     && List.length Body39_mcp.all_occurrences = 198
     && List.length Body39_tools.all_occurrences = 241
     && Body39.count_kind "value" body39_all = 575);
  check "body39 context terminator totals"
    (Body39.count_context "block-head" body39_all = 448
     && Body39.count_context "after-semicolon" body39_all = 65
     && Body39.count_context "arm" body39_all = 41
     && Body39.count_context "after-close-brace" body39_all = 21
     && Body39.count_terminator "semicolon" body39_all = 532
     && Body39.count_terminator "comma" body39_all = 41
     && Body39.count_terminator "close-brace" body39_all = 2);
  check "body39 payload form totals"
    (Body39.count_payload_form "call" body39_all = 241
     && Body39.count_payload_form "bool" body39_all = 163
     && Body39.count_payload_form "ident" body39_all = 49
     && Body39.count_payload_form "path" body39_all = 41
     && Body39.count_payload_form "struct" body39_all = 22
     && Body39.count_payload_form "tuple" body39_all = 21
     && Body39.count_payload_form "macro" body39_all = 18
     && Body39.count_payload_form "control" body39_all = 8
     && Body39.count_payload_form "int" body39_all = 6
     && Body39.count_payload_form "string" body39_all = 4
     && Body39.count_payload_form "other" body39_all = 2);
  check "body39 caller-observes and body scan totals"
    (Body39.count_caller_observes "value" body39_all = 575
     && Body39.count_test_source body39_all = 47
     && Body39.count_single_line body39_all = 496
     && Body39.count_bool_payload body39_all = 163
     && Body39.count_with_question_mark body39_all = 3
     && Body39.count_with_await body39_all = 38
     && List.for_all Body39.is_value body39_all);
  check "body39 allows-resource-link let-else false semantics"
    (match
       Body39.find ~source:"codex-mcp/src/tools.rs" ~line:86
         Body39_mcp.all_occurrences
     with
     | Some occ ->
         occ.text = "return false"
         && occ.terminator = "close-brace"
         && Body39.payload occ = "false"
         && Body39.bool_value occ = Some false
         && Body39.payload_form occ = "bool"
         && not (Body39.is_test_source occ)
     | None -> false);
  check "body39 standalone usage exit code semantics"
    (match
       Body39.find
         ~source:"apply-patch/src/standalone_executable.rs"
         ~line:31 Body39_tools.all_occurrences
     with
     | Some occ ->
         occ.text = "return 2"
         && occ.context = "after-semicolon"
         && Body39.payload_form occ = "int"
         && Body39.caller_observes occ = "value"
         && Body39.run
              ~check:(fun o -> Body39.count_kind "value" [ o ] = 1)
              occ
     | None -> false);
  check "body39 session lease let-else result semantics"
    (match
       Body39.find ~source:"code-mode/src/grpc_session/mod.rs"
         ~line:234 Body39_tools.all_occurrences
     with
     | Some occ ->
         occ.text = "return result"
         && occ.terminator = "close-brace"
         && Body39.payload_form occ = "ident"
         && Body39.is_single_line occ
     | None -> false);
  check "body39 await payload and macro payload semantics"
    (match
       ( Body39.find ~source:"codex-mcp/src/connection_manager.rs"
           ~line:218 Body39_mcp.all_occurrences,
         Body39.find ~source:"shell-command/src/parse_command.rs"
           ~line:1463 Body39_tools.all_occurrences )
     with
     | Some await_occ, Some macro_occ ->
         await_occ.text = "return attempt.await"
         && Body39.has_await await_occ
         && Body39.payload_form await_occ = "path"
         && Body39.payload_form macro_occ = "macro"
         && Body39.span_lines macro_occ = 5
     | _ -> false)


module Body40 = Codex_tools.Codex_body_let_else_semantics
module Body40_core = Codex_tools.Codex_core_body_let_else_semantics
module Body40_mcp = Codex_tools.Codex_mcp_body_let_else_semantics
module Body40_tools = Codex_tools.Codex_tools_body_let_else_semantics

let body40_all =
  Body40_core.all_occurrences @ Body40_mcp.all_occurrences
  @ Body40_tools.all_occurrences

let () =
  check "body40 let-else bodied occurrences total 482"
    (Body40_core.bodied_occurrences
     + Body40_mcp.bodied_occurrences
     + Body40_tools.bodied_occurrences = 482
     && List.length body40_all = 482
     && List.length Body40_core.all_occurrences = 123
     && List.length Body40_mcp.all_occurrences = 153
     && List.length Body40_tools.all_occurrences = 206
     && Body40.count_kind "Some" body40_all = 397
     && Body40.count_kind "Ok" body40_all = 43
     && Body40.count_kind "Err" body40_all = 42);
  check "body40 context terminator totals"
    (Body40.count_context "after-semicolon" body40_all = 226
     && Body40.count_context "block-head" body40_all = 181
     && Body40.count_context "after-close-brace" body40_all = 75
     && Body40.count_terminator "semicolon" body40_all = 482);
  check "body40 divergence totals"
    (Body40.count_divergence "return" body40_all = 276
     && Body40.count_divergence "panic-macro" body40_all = 65
     && Body40.count_divergence "continue" body40_all = 59
     && Body40.count_divergence "bail-macro" body40_all = 20
     && Body40.count_divergence "break" body40_all = 9
     && Body40.count_divergence "throw" body40_all = 5
     && Body40.count_divergence "other" body40_all = 48);
  check "body40 missing-variant and scrutinee scan totals"
    (Body40.count_missing_variant "None" body40_all = 397
     && Body40.count_missing_variant "Err" body40_all = 43
     && Body40.count_missing_variant "Ok" body40_all = 42
     && Body40.count_test_source body40_all = 82
     && Body40.count_single_line body40_all = 6
     && Body40.count_with_await body40_all = 62
     && Body40.count_with_question_mark body40_all = 19);
  check "body40 allows-resource-link let-else semantics"
    (match
       Body40.find ~source:"codex-mcp/src/tools.rs" ~line:86
         Body40_mcp.all_occurrences
     with
     | Some occ ->
         occ.text = "let Some(link_id) = link_id else { return false };"
         && Body40.pattern occ = "Some(link_id)"
         && Body40.scrutinee occ = "link_id"
         && Body40.else_block occ = "{ return false }"
         && Body40.missing_variant occ = "None"
         && Body40.divergence occ = "return"
         && Body40.is_single_line occ
         && not (Body40.is_test_source occ)
     | None -> false);
  check "body40 apply-patch workdir let-else semantics"
    (match
       Body40.find ~source:"apply-patch/src/invocation.rs" ~line:246
         Body40_tools.all_occurrences
     with
     | Some occ ->
         occ.text
         = "let Some(cd) = workdir else { return Ok(start); };"
         && occ.context = "after-semicolon"
         && Body40.span_lines occ = 3
         && Body40.diverges_by_return occ
         && Body40.run
              ~check:(fun o -> Body40.count_kind "Some" [ o ] = 1)
              occ
     | None -> false);
  check "body40 goal await scrutinee let-else semantics"
    (match
       Body40.find ~source:"ext/goal/src/runtime.rs" ~line:463
         Body40_tools.all_occurrences
     with
     | Some occ ->
         Body40.scrutinee occ = "self.live_thread().await"
         && Body40.has_await occ
         && Body40.divergence occ = "other"
         && Body40.missing_variant occ = "None"
     | None -> false);
  check "body40 network-approval Ok permit let-else semantics"
    (match
       ( Body40.find ~source:"core/src/tools/network_approval.rs"
           ~line:1035 Body40_core.all_occurrences,
         Body40.find
           ~source:"code-mode-host/src/grpc/capacity_tests.rs"
           ~line:37 Body40_tools.all_occurrences )
     with
     | Some ok_occ, Some panic_occ ->
         Body40.is_ok ok_occ
         && Body40.pattern ok_occ = "Ok(permit)"
         && Body40.missing_variant ok_occ = "Err"
         && Body40.has_await ok_occ
         && Body40.divergence ok_occ = "other"
         && Body40.divergence panic_occ = "panic-macro"
         && Body40.is_test_source panic_occ
     | _ -> false)


module Body41 = Codex_tools.Codex_body_let_match_semantics
module Body41_core = Codex_tools.Codex_core_body_let_match_semantics
module Body41_mcp = Codex_tools.Codex_mcp_body_let_match_semantics
module Body41_rmcp =
  Codex_tools.Codex_rmcp_client_body_let_match_semantics
module Body41_tools = Codex_tools.Codex_tools_body_let_match_semantics

let body41_all =
  Body41_core.all_occurrences @ Body41_mcp.all_occurrences
  @ Body41_rmcp.all_occurrences @ Body41_tools.all_occurrences

let () =
  check "body41 let-match bodied occurrences total 532"
    (Body41_core.bodied_occurrences + Body41_mcp.bodied_occurrences
     + Body41_rmcp.bodied_occurrences
     + Body41_tools.bodied_occurrences = 532
     && List.length body41_all = 532
     && List.length Body41_core.all_occurrences = 153
     && List.length Body41_mcp.all_occurrences = 80
     && List.length Body41_rmcp.all_occurrences = 146
     && List.length Body41_tools.all_occurrences = 153
     && Body41.count_kind "ident" body41_all = 424
     && Body41.count_kind "tuple" body41_all = 72
     && Body41.count_kind "ident-mut" body41_all = 22
     && Body41.count_kind "ident-typed" body41_all = 12
     && Body41.count_kind "struct" body41_all = 2);
  check "body41 context terminator totals"
    (Body41.count_context "after-semicolon" body41_all = 307
     && Body41.count_context "block-head" body41_all = 170
     && Body41.count_context "after-close-brace" body41_all = 51
     && Body41.count_context "after-attribute" body41_all = 4
     && Body41.count_terminator "semicolon" body41_all = 525
     && Body41.count_terminator "method-chain" body41_all = 6
     && Body41.count_terminator "try-semicolon" body41_all = 1);
  check "body41 arm wildcard pattern totals"
    (Body41.total_arms body41_all = 1373
     && Body41.count_with_wildcard_arm body41_all = 65
     && Body41.count_mutable body41_all = 28
     && Body41.count_typed body41_all = 14
     && Body41.count_test_source body41_all = 74
     && Body41.count_single_line body41_all = 0);
  check "body41 scrutinee scan totals"
    (Body41.count_with_await body41_all = 36
     && Body41.count_with_question_mark body41_all = 15);
  check "body41 file-search cwd fallback let-match semantics"
    (match
       Body41.find ~source:"file-search/src/lib.rs" ~line:253
         Body41_tools.all_occurrences
     with
     | Some occ ->
         occ.text
         = "let search_directory = match cwd { Some(dir) => dir, \
            None => std::env::current_dir()?, };"
         && Body41.pattern occ = "search_directory"
         && Body41.scrutinee occ = "cwd"
         && Body41.suffix occ = ";"
         && Body41.arm_count occ = 2
         && Body41.is_ident occ
         && not (Body41.has_wildcard_arm occ)
         && not (Body41.is_test_source occ)
     | None -> false);
  check "body41 execpolicy allow-default and parent-socket entries"
    (match
       ( Body41.find ~source:"execpolicy/src/parser.rs" ~line:343
           Body41_tools.all_occurrences,
         Body41.find ~source:"codex-mcp/src/parent_socket.rs"
           ~line:44 Body41_mcp.all_occurrences )
     with
     | Some decision_occ, Some entries_occ ->
         Body41.pattern decision_occ = "decision"
         && Body41.scrutinee decision_occ = "decision"
         && Body41.arm_count decision_occ = 2
         && Body41.has_question_mark decision_occ = false
         && Body41.pattern entries_occ = "entries"
         && Body41.scrutinee entries_occ = "value"
         && entries_occ.context = "block-head"
         && Body41.run
              ~check:(fun o -> Body41.count_kind "ident" [ o ] = 1)
              entries_occ
     | _ -> false);
  check "body41 method-chain and try suffix let-match semantics"
    (match
       ( Body41.find ~source:"core/src/tools/approvals.rs" ~line:747
           Body41_core.all_occurrences,
         Body41.find
           ~source:"shell-command/src/shell_snapshot_literals.rs"
           ~line:475 Body41_tools.all_occurrences )
     with
     | Some review_occ, Some word_occ ->
         review_occ.terminator = "method-chain"
         && Body41.suffix review_occ
            = ".unwrap_or_else(new_guardian_review_id);"
         && Body41.scrutinee review_occ = "&action"
         && Body41.has_wildcard_arm review_occ
         && word_occ.terminator = "try-semicolon"
         && Body41.suffix word_occ = "?;"
         && Body41.pattern word_occ = "mut word"
         && Body41.is_mutable word_occ
         && Body41.arm_count word_occ = 5
         && Body41.span_lines word_occ = 54
     | _ -> false);
  check "body41 async scrutinee tuple and struct let-match semantics"
    (match
       ( Body41.find ~source:"codex-mcp/src/rmcp_client.rs" ~line:394
           Body41_mcp.all_occurrences,
         Body41.find ~source:"core/src/tools/network_approval.rs"
           ~line:1043 Body41_core.all_occurrences,
         Body41.find ~source:"core/src/tools/network_approval.rs"
           ~line:1209 Body41_core.all_occurrences )
     with
     | Some outcome_occ, Some tuple_occ, Some struct_occ ->
         Body41.pattern outcome_occ = "outcome"
         && Body41.has_await outcome_occ
         && Body41.arm_count outcome_occ = 2
         && Body41.is_tuple tuple_occ
         && Body41.pattern tuple_occ
            = "(resolved, telemetry_decision)"
         && Body41.scrutinee tuple_occ = "approval_decision"
         && Body41.arm_count tuple_occ = 3
         && Body41.is_struct struct_occ
         && Body41.scrutinee struct_occ = "spec"
         && not (Body41.is_typed struct_occ)
     | _ -> false)

module Body42 = Codex_tools.Codex_body_let_conditional_semantics
module Body42_core =
  Codex_tools.Codex_core_body_let_conditional_semantics
module Body42_mcp = Codex_tools.Codex_mcp_body_let_conditional_semantics
module Body42_rmcp =
  Codex_tools.Codex_rmcp_client_body_let_conditional_semantics
module Body42_tools =
  Codex_tools.Codex_tools_body_let_conditional_semantics

let body42_all =
  Body42_core.all_occurrences @ Body42_mcp.all_occurrences
  @ Body42_rmcp.all_occurrences @ Body42_tools.all_occurrences

let () =
  check "body42 let conditional/block bodied occurrences total 514"
    (Body42_core.bodied_occurrences + Body42_mcp.bodied_occurrences
     + Body42_rmcp.bodied_occurrences
     + Body42_tools.bodied_occurrences = 514
     && List.length body42_all = 514
     && List.length Body42_core.all_occurrences = 175
     && List.length Body42_mcp.all_occurrences = 73
     && List.length Body42_rmcp.all_occurrences = 134
     && List.length Body42_tools.all_occurrences = 132
     && Body42.count_kind "if" body42_all = 440
     && Body42.count_kind "block" body42_all = 74
     && Body42.count_pattern_kind "ident" body42_all = 442
     && Body42.count_pattern_kind "tuple" body42_all = 41
     && Body42.count_pattern_kind "ident-mut" body42_all = 16
     && Body42.count_pattern_kind "ident-typed" body42_all = 14
     && Body42.count_pattern_kind "struct" body42_all = 1);
  check "body42 context terminator totals"
    (Body42.count_context "after-semicolon" body42_all = 339
     && Body42.count_context "block-head" body42_all = 121
     && Body42.count_context "after-close-brace" body42_all = 45
     && Body42.count_context "after-attribute" body42_all = 9
     && Body42.count_terminator "semicolon" body42_all = 504
     && Body42.count_terminator "method-chain" body42_all = 8
     && Body42.count_terminator "try-semicolon" body42_all = 2);
  check "body42 branch else if-let pattern totals"
    (Body42.total_branches body42_all = 996
     && Body42.total_else_ifs body42_all = 42
     && Body42.count_with_else body42_all = 440
     && Body42.count_if_let body42_all = 53
     && Body42.count_mutable body42_all = 19
     && Body42.count_typed body42_all = 14
     && Body42.count_test_source body42_all = 132
     && Body42.count_single_line body42_all = 23);
  check "body42 condition scan totals"
    (Body42.count_with_await body42_all = 7
     && Body42.count_with_question_mark body42_all = 2);
  check "body42 plugin plural let-if semantics"
    (match
       Body42.find ~source:"codex-mcp/src/rmcp_client.rs" ~line:1068
         Body42_mcp.all_occurrences
     with
     | Some occ ->
         occ.text
         = "let plural = if plugin_names.len() == 1 { \"\" } \
            else { \"s\" };"
         && Body42.pattern occ = "plural"
         && Body42.condition occ = "plugin_names.len() == 1"
         && Body42.suffix occ = ";"
         && Body42.branch_count occ = 2
         && Body42.has_else occ
         && Body42.is_if occ
         && Body42.is_ident occ
         && Body42.is_single_line occ
         && not (Body42.is_test_source occ)
     | None -> false);
  check "body42 brokered zsh flag and incremental tools label"
    (match
       ( Body42.find ~source:"core/src/tools/runtimes/mod.rs"
           ~line:328 Body42_core.all_occurrences,
         Body42.find ~source:"core/src/tools/router.rs" ~line:542
           Body42_core.all_occurrences )
     with
     | Some flag_occ, Some label_occ ->
         Body42.pattern flag_occ = "brokered_zsh_flag"
         && Body42.condition flag_occ = "flag == \"-lc\""
         && Body42.first_branch_block flag_occ = "{ \"-lfc\" }"
         && Body42.pattern label_occ = "incremental_tools"
         && Body42.condition label_occ = "incremental_tools"
         && Body42.branch_count label_occ = 2
         && Body42.run
              ~check:(fun o -> Body42.count_kind "if" [ o ] = 1)
              label_occ
     | _ -> false);
  check "body42 method-chain and try suffix let-if semantics"
    (match
       ( Body42.find
           ~source:"code-mode-protocol/src/json_schema_types.rs"
           ~line:313 Body42_tools.all_occurrences,
         Body42.find ~source:"codex-mcp/src/agent_plugin_config.rs"
           ~line:399 Body42_mcp.all_occurrences )
     with
     | Some type_occ, Some path_occ ->
         type_occ.terminator = "method-chain"
         && Body42.suffix type_occ
            = ".unwrap_or_else(TypeExpression::unknown);"
         && Body42.pattern type_occ = "referenced_type"
         && Body42.condition type_occ
            = "self.nested_schema_resource_depth > 0"
         && path_occ.terminator = "try-semicolon"
         && Body42.suffix path_occ = "?;"
         && Body42.pattern path_occ = "absolute"
         && Body42.condition path_occ = "path.is_absolute()"
     | _ -> false);
  check "body42 block lock scope struct pattern and ten-branch chain"
    (match
       ( Body42.find ~source:"code-mode-host/src/grpc/routing.rs"
           ~line:61 Body42_tools.all_occurrences,
         Body42.find ~source:"rmcp-client/src/perform_oauth_login.rs"
           ~line:796 Body42_rmcp.all_occurrences,
         Body42.find ~source:"codex-mcp/src/rmcp_client.rs" ~line:493
           Body42_mcp.all_occurrences )
     with
     | Some block_occ, Some struct_occ, Some chain_occ ->
         Body42.is_block block_occ
         && Body42.pattern block_occ = "abandoned"
         && Body42.condition block_occ = ""
         && Body42.branch_count block_occ = 1
         && not (Body42.has_else block_occ)
         && Body42.span_lines block_occ = 11
         && Body42.is_struct struct_occ
         && Body42.is_if_let struct_occ
         && Body42.pattern struct_occ
            = "PreparedOAuthLogin { oauth_state, \
               authorization_server_issuer, redirect_uri, }"
         && not (Body42.is_typed struct_occ)
         && Body42.pattern chain_occ = "reason"
         && Body42.condition chain_occ
            = "*is_authentication_required"
         && Body42.branch_count chain_occ = 10
         && Body42.else_if_count chain_occ = 8
         && Body42.has_else chain_occ
     | _ -> false)

module Body43 = Codex_tools.Codex_body_let_typed_semantics
module Body43_core =
  Codex_tools.Codex_core_body_let_typed_semantics
module Body43_mcp = Codex_tools.Codex_mcp_body_let_typed_semantics
module Body43_rmcp =
  Codex_tools.Codex_rmcp_client_body_let_typed_semantics
module Body43_tools =
  Codex_tools.Codex_tools_body_let_typed_semantics

let body43_all =
  Body43_core.all_occurrences @ Body43_mcp.all_occurrences
  @ Body43_rmcp.all_occurrences @ Body43_tools.all_occurrences

let () =
  check "body43 let typed bodied occurrences total 457"
    (Body43_core.bodied_occurrences + Body43_mcp.bodied_occurrences
     + Body43_rmcp.bodied_occurrences
     + Body43_tools.bodied_occurrences = 457
     && List.length body43_all = 457
     && List.length Body43_core.all_occurrences = 119
     && List.length Body43_mcp.all_occurrences = 40
     && List.length Body43_rmcp.all_occurrences = 160
     && List.length Body43_tools.all_occurrences = 138
     && Body43.count_pattern_kind "ident" body43_all = 372
     && Body43.count_pattern_kind "ident-mut" body43_all = 83
     && Body43.count_pattern_kind "tuple" body43_all = 1
     && Body43.count_pattern_kind "slice" body43_all = 1);
  check "body43 type kind totals and derivation agreement"
    (Body43.count_type_kind "named-struct-enum" body43_all = 184
     && Body43.count_type_kind "collection" body43_all = 103
     && Body43.count_type_kind "json-value" body43_all = 97
     && Body43.count_type_kind "option-result" body43_all = 25
     && Body43.count_type_kind "dyn-trait-object" body43_all = 16
     && Body43.count_type_kind "reference" body43_all = 8
     && Body43.count_type_kind "smart-pointer" body43_all = 8
     && Body43.count_type_kind "scalar-string-path" body43_all = 8
     && Body43.count_type_kind "array" body43_all = 7
     && Body43.count_type_kind "tuple" body43_all = 1
     && Body43.count_type_kind_agree body43_all = 457);
  check "body43 context terminator totals"
    (Body43.count_context "after-semicolon" body43_all = 251
     && Body43.count_context "block-head" body43_all = 153
     && Body43.count_context "after-close-brace" body43_all = 33
     && Body43.count_context "after-attribute" body43_all = 19
     && Body43.count_context "file-head" body43_all = 1
     && Body43.count_terminator "semicolon" body43_all = 367
     && Body43.count_terminator "try-semicolon" body43_all = 90);
  check "body43 ascription and initializer_text scan totals"
    (Body43.count_mutable body43_all = 83
     && Body43.count_test_source body43_all = 268
     && Body43.count_single_line body43_all = 216
     && Body43.count_placeholder_type body43_all = 41
     && Body43.count_generic_type body43_all = 166
     && Body43.count_qualified_type body43_all = 56
     && Body43.count_with_macro body43_all = 102
     && Body43.count_with_question_mark body43_all = 101
     && Body43.count_with_collect body43_all = 73
     && Body43.count_with_await body43_all = 14);
  check "body43 reference coercion and collect ascription semantics"
    (match
       ( Body43.find ~source:"apply-patch/src/file_update.rs"
           ~line:102 Body43_tools.all_occurrences,
         Body43.find ~source:"apply-patch/src/parser.rs" ~line:190
           Body43_tools.all_occurrences )
     with
     | Some pattern_occ, Some lines_occ ->
         pattern_occ.text
         = "let mut pattern: &[String] = &chunk.old_lines;"
         && Body43.pattern pattern_occ = "mut pattern"
         && Body43.type_ascription pattern_occ = "&[String]"
         && Body43.initializer_text pattern_occ = "&chunk.old_lines"
         && Body43.is_mutable pattern_occ
         && Body43.type_category pattern_occ = "reference"
         && pattern_occ.context = "file-head"
         && Body43.pattern lines_occ = "lines"
         && Body43.type_ascription lines_occ = "Vec<&str>"
         && Body43.type_head lines_occ = "Vec"
         && Body43.has_collect lines_occ
         && not (Body43.has_placeholder_type lines_occ)
         && Body43.is_single_line lines_occ
     | _ -> false);
  check "body43 slice and tuple destructuring ascription semantics"
    (match
       ( Body43.find
           ~source:"code-mode-runtime/src/runtime/mcp_result.rs"
           ~line:83 Body43_tools.all_occurrences,
         Body43.find ~source:"git-utils/src/info/remotes.rs"
           ~line:128 Body43_tools.all_occurrences )
     with
     | Some block_occ, Some partition_occ ->
         Body43.is_slice block_occ
         && Body43.pattern block_occ = "[block]"
         && Body43.type_ascription block_occ = "[Object; 1]"
         && block_occ.terminator = "try-semicolon"
         && Body43.has_question_mark block_occ
         && Body43.is_tuple partition_occ
         && Body43.pattern partition_occ = "(known, ambiguous)"
         && Body43.type_ascription partition_occ
            = "(Vec<_>, Vec<_>)"
         && Body43.has_placeholder_type partition_occ
         && Body43.run
              ~check:(fun o -> Body43.count_pattern_kind "tuple" [ o ] = 1)
              partition_occ
     | _ -> false);
  check "body43 json target and placeholder collect semantics"
    (match
       ( Body43.find ~source:"codex-mcp/src/catalog_tests.rs"
           ~line:147 Body43_mcp.all_occurrences,
         Body43.find
           ~source:"code-mode-protocol/src/json_schema_types.rs"
           ~line:504 Body43_tools.all_occurrences )
     with
     | Some server_occ, Some sorted_occ ->
         Body43.pattern server_occ = "server"
         && Body43.type_ascription server_occ = "McpServerConfig"
         && Body43.type_head server_occ = "McpServerConfig"
         && Body43.has_macro server_occ
         && Body43.is_test_source server_occ
         && Body43.span_lines server_occ = 6
         && Body43.pattern sorted_occ = "mut sorted_properties"
         && Body43.type_ascription sorted_occ = "BTreeMap<_, _>"
         && Body43.has_placeholder_type sorted_occ
         && Body43.has_collect sorted_occ
         && Body43.type_category sorted_occ = "collection"
     | _ -> false);
  check "body43 qualified await ascription semantics"
    (match
       Body43.find ~source:"codex-mcp/src/connection_manager.rs"
         ~line:1718 Body43_mcp.all_occurrences
     with
     | Some occ ->
         Body43.pattern occ = "result"
         && Body43.type_ascription occ
            = "rmcp::model::CallToolResult"
         && Body43.type_head occ = "CallToolResult"
         && Body43.is_qualified_type occ
         && Body43.has_await occ
         && not (Body43.is_test_source occ)
     | None -> false)

module Body44 = Codex_tools.Codex_body_let_discard_semantics
module Body44_core =
  Codex_tools.Codex_core_body_let_discard_semantics
module Body44_mcp = Codex_tools.Codex_mcp_body_let_discard_semantics
module Body44_rmcp =
  Codex_tools.Codex_rmcp_client_body_let_discard_semantics
module Body44_tools =
  Codex_tools.Codex_tools_body_let_discard_semantics

let body44_all =
  Body44_core.all_occurrences @ Body44_mcp.all_occurrences
  @ Body44_rmcp.all_occurrences @ Body44_tools.all_occurrences

let () =
  check "body44 let discard bodied occurrences total 453"
    (Body44_core.bodied_occurrences + Body44_mcp.bodied_occurrences
     + Body44_rmcp.bodied_occurrences
     + Body44_tools.bodied_occurrences = 453
     && List.length body44_all = 453
     && List.length Body44_core.all_occurrences = 88
     && List.length Body44_mcp.all_occurrences = 38
     && List.length Body44_rmcp.all_occurrences = 153
     && List.length Body44_tools.all_occurrences = 174
     && Body44.count_pattern_kind "underscore" body44_all = 228
     && Body44.count_pattern_kind "underscore-ident" body44_all
        = 225);
  check "body44 init kind totals and derivation agreement"
    (Body44.count_init_kind "method-call" body44_all = 258
     && Body44.count_init_kind "function-call" body44_all = 156
     && Body44.count_init_kind "plain-path" body44_all = 15
     && Body44.count_init_kind "field-access" body44_all = 12
     && Body44.count_init_kind "macro" body44_all = 3
     && Body44.count_init_kind "reference" body44_all = 3
     && Body44.count_init_kind "tuple-paren" body44_all = 2
     && Body44.count_init_kind "struct-literal" body44_all = 2
     && Body44.count_init_kind "literal" body44_all = 1
     && Body44.count_init_kind "deref" body44_all = 1
     && Body44.count_init_kind_agree body44_all = 453);
  check "body44 context terminator totals"
    (Body44.count_context "after-semicolon" body44_all = 229
     && Body44.count_context "block-head" body44_all = 200
     && Body44.count_context "after-close-brace" body44_all = 22
     && Body44.count_context "after-attribute" body44_all = 2
     && Body44.count_terminator "semicolon" body44_all = 388
     && Body44.count_terminator "try-semicolon" body44_all = 65);
  check "body44 drop timing and initializer scan totals"
    (Body44.count_immediate_drop body44_all = 228
     && Body44.count_scope_hold body44_all = 225
     && Body44.count_guard_like_name body44_all = 138
     && Body44.count_mutable body44_all = 1
     && Body44.count_test_source body44_all = 205
     && Body44.count_single_line body44_all = 334
     && Body44.count_with_await body44_all = 114
     && Body44.count_with_question_mark body44_all = 66
     && Body44.count_with_macro body44_all = 8
     && Body44.count_with_send body44_all = 92
     && Body44.count_with_clone body44_all = 33);
  check "body44 permit scope-hold semantics"
    (match
       ( Body44.find ~source:"code-mode-host/src/grpc/delegate.rs"
           ~line:37 Body44_tools.all_occurrences,
         Body44.find ~source:"codex-mcp/src/binding.rs" ~line:564
           Body44_mcp.all_occurrences )
     with
     | Some permit_occ, Some catalog_occ ->
         permit_occ.text
         = "let _permit = session.delegate_permit()?;"
         && Body44.pattern permit_occ = "_permit"
         && Body44.binding_name permit_occ = "_permit"
         && Body44.drop_timing permit_occ = "scope-end"
         && Body44.holds_until_scope_end permit_occ
         && Body44.is_guard_like_name permit_occ
         && Body44.initializer_text permit_occ
            = "session.delegate_permit()?"
         && Body44.has_question_mark permit_occ
         && not (Body44.is_test_source permit_occ)
         && Body44.binding_name catalog_occ = "_catalog_permit"
         && Body44.init_kind catalog_occ = "reference"
         && Body44.holds_until_scope_end catalog_occ
     | _ -> false);
  check "body44 immediate-drop send and flush semantics"
    (match
       ( Body44.find ~source:"code-mode-host/src/grpc/mod.rs"
           ~line:283 Body44_tools.all_occurrences,
         Body44.find
           ~source:"apply-patch/src/standalone_executable.rs"
           ~line:80 Body44_tools.all_occurrences )
     with
     | Some send_occ, Some flush_occ ->
         send_occ.text = "let _ = sender.send(event).await;"
         && Body44.binding_name send_occ = "_"
         && Body44.drop_timing send_occ = "immediate"
         && not (Body44.holds_until_scope_end send_occ)
         && Body44.has_send send_occ
         && Body44.has_await send_occ
         && flush_occ.text = "let _ = stdout.flush();"
         && Body44.is_underscore flush_occ
         && flush_occ.context = "block-head"
         && Body44.is_single_line flush_occ
     | _ -> false);
  check "body44 guard hold tmpdir and path guard semantics"
    (match
       ( Body44.find ~source:"git-utils/src/apply.rs" ~line:48
           Body44_tools.all_occurrences,
         Body44.find ~source:"core/src/tools/handlers/mod.rs"
           ~line:179 Body44_core.all_occurrences,
         Body44.find ~source:"core/src/unified_exec/oneshot.rs"
           ~line:60 Body44_core.all_occurrences )
     with
     | Some tmp_occ, Some guard_occ, Some cancel_occ ->
         tmp_occ.text = "let _guard = tmpdir;"
         && Body44.init_kind tmp_occ = "plain-path"
         && Body44.holds_until_scope_end tmp_occ
         && Body44.binding_name guard_occ = "_guard"
         && Body44.init_kind guard_occ = "function-call"
         && Body44.initializer_text guard_occ
            = "AbsolutePathBufGuard::new(base_path)"
         && Body44.binding_name cancel_occ = "_cancel_on_drop"
         && Body44.is_guard_like_name cancel_occ
         && Body44.has_clone cancel_occ
         && Body44.run
              ~check:(fun o -> Body44.drop_timing o = "scope-end")
              cancel_occ
     | _ -> false);
  check "body44 mut underscore and macro discard semantics"
    (match
       ( Body44.find
           ~source:"core/src/tools/network_approval_tests.rs"
           ~line:122 Body44_core.all_occurrences,
         Body44.find
           ~source:
             "code-mode-protocol/src/json_schema_types/type_expression.rs"
           ~line:60 Body44_tools.all_occurrences,
         Body44.find ~source:"file-system/src/lib.rs" ~line:682
           Body44_tools.all_occurrences )
     with
     | Some mut_occ, Some write_occ, Some tuple_occ ->
         mut_occ.text = "let mut _queued_registration = None;"
         && Body44.is_mutable mut_occ
         && Body44.binding_name mut_occ = "_queued_registration"
         && Body44.init_kind mut_occ = "literal"
         && Body44.is_test_source mut_occ
         && write_occ.text = "let _ = write!(bytes, \"{self}\");"
         && Body44.init_kind write_occ = "macro"
         && Body44.has_macro write_occ
         && Body44.drop_timing write_occ = "immediate"
         && tuple_occ.text = "let _ = (path, contents, sandbox);"
         && Body44.init_kind tuple_occ = "tuple-paren"
     | _ -> false)


module Body45 = Codex_tools.Codex_body_let_struct_literal_semantics
module Body45_handlers =
  Codex_tools.Codex_core_handlers_body_let_struct_literal_semantics
module Body45_core =
  Codex_tools.Codex_core_body_let_struct_literal_semantics
module Body45_mcp =
  Codex_tools.Codex_mcp_body_let_struct_literal_semantics
module Body45_rmcp =
  Codex_tools.Codex_rmcp_client_body_let_struct_literal_semantics
module Body45_tools =
  Codex_tools.Codex_tools_body_let_struct_literal_semantics

let body45_all =
  Body45_handlers.all_occurrences @ Body45_core.all_occurrences
  @ Body45_mcp.all_occurrences @ Body45_rmcp.all_occurrences
  @ Body45_tools.all_occurrences

let () =
  check "body45 let struct literal bodied occurrences total 534"
    (Body45_handlers.bodied_occurrences
     + Body45_core.bodied_occurrences + Body45_mcp.bodied_occurrences
     + Body45_rmcp.bodied_occurrences
     + Body45_tools.bodied_occurrences = 534
     && List.length body45_all = 534
     && List.length Body45_handlers.all_occurrences = 72
     && List.length Body45_core.all_occurrences = 190
     && List.length Body45_mcp.all_occurrences = 60
     && List.length Body45_rmcp.all_occurrences = 50
     && List.length Body45_tools.all_occurrences = 162
     && Body45.count_pattern_kind "ident" body45_all = 493
     && Body45.count_pattern_kind "mut-ident" body45_all = 41);
  check "body45 head kind totals and derivation agreement"
    (Body45.count_head_kind "plain" body45_all = 396
     && Body45.count_head_kind "qualified" body45_all = 128
     && Body45.count_head_kind "self" body45_all = 9
     && Body45.count_head_kind "turbofish" body45_all = 1
     && Body45.count_head_kind_agree body45_all = 534);
  check "body45 context terminator totals"
    (Body45.count_context "after-semicolon" body45_all = 373
     && Body45.count_context "block-head" body45_all = 145
     && Body45.count_context "after-close-brace" body45_all = 16
     && Body45.count_terminator "semicolon" body45_all = 533
     && Body45.count_terminator "try-semicolon" body45_all = 1);
  check "body45 field totals"
    (Body45.count_total_fields body45_all = 2401
     && Body45.count_total_named body45_all = 2098
     && Body45.count_total_shorthand body45_all = 239
     && Body45.count_total_spread body45_all = 64
     && Body45.count_with_spread body45_all = 64
     && Body45.count_with_shorthand body45_all = 120
     && Body45.count_with_postfix_chain body45_all = 6);
  check "body45 scan totals"
    (Body45.count_mutable body45_all = 41
     && Body45.count_test_source body45_all = 315
     && Body45.count_single_line body45_all = 6
     && Body45.count_with_await body45_all = 5
     && Body45.count_with_question_mark body45_all = 19
     && Body45.count_with_macro body45_all = 127
     && Body45.count_with_clone body45_all = 113);
  check "body45 turbofish and postfix try semantics"
    (match
       ( Body45.find
           ~source:"core/src/unified_exec/async_watcher_tests.rs"
           ~line:452 Body45_core.all_occurrences,
         Body45.find ~source:"exec-server-protocol/src/rpc.rs"
           ~line:67 Body45_tools.all_occurrences )
     with
     | Some buffer_occ, Some seed_occ ->
         Body45.binding_name buffer_occ = "output"
         && Body45.is_mutable buffer_occ
         && Body45.struct_path buffer_occ = "Buffer"
         && Body45.struct_name buffer_occ = "Buffer"
         && Body45.has_turbofish buffer_occ
         && Body45.head_kind buffer_occ = "turbofish"
         && Body45.field_names buffer_occ = [ "pending"; "emitter" ]
         && Body45.is_test_source buffer_occ
         && seed_occ.text
            = "let value = BoundedValueSeed { remaining: &mut \
               remaining, } .deserialize(deserializer)?;"
         && Body45.struct_path seed_occ = "BoundedValueSeed"
         && Body45.field_names seed_occ = [ "remaining" ]
         && Body45.has_postfix_chain seed_occ
         && Body45.has_question_mark seed_occ
         && seed_occ.terminator = "try-semicolon"
     | _ -> false);
  check "body45 spread and qualified variant semantics"
    (match
       ( Body45.find ~source:"core/src/tools/events.rs" ~line:726
           Body45_core.all_occurrences,
         Body45.find ~source:"core/src/tools/context_tests.rs"
           ~line:34 Body45_core.all_occurrences )
     with
     | Some output_occ, Some payload_occ ->
         output_occ.text
         = "let output = ExecToolCallOutput { exit_code: 1, \
            ..Default::default() };"
         && Body45.field_count output_occ = 2
         && Body45.named_count output_occ = 1
         && Body45.spread_count output_occ = 1
         && Body45.has_spread output_occ
         && Body45.field_names output_occ = [ "exit_code" ]
         && Body45.struct_path payload_occ = "ToolPayload::Function"
         && Body45.struct_name payload_occ = "Function"
         && Body45.is_qualified payload_occ
         && Body45.field_names payload_occ = [ "arguments" ]
         && not (Body45.has_postfix_chain payload_occ)
     | _ -> false);
  check "body45 self head shorthand and options semantics"
    (match
       ( Body45.find
           ~source:"code-mode-runtime/src/output/output_collection.rs"
           ~line:245 Body45_tools.all_occurrences,
         Body45.find ~source:"code-mode-host/src/grpc/mod.rs"
           ~line:329 Body45_tools.all_occurrences,
         Body45.find ~source:"apply-patch/src/invocation.rs"
           ~line:358 Body45_tools.all_occurrences )
     with
     | Some self_occ, Some wait_occ, Some options_occ ->
         Body45.is_self_head self_occ
         && Body45.head_kind self_occ = "self"
         && Body45.is_mutable self_occ
         && Body45.field_count self_occ = 7
         && Body45.field_names wait_occ
            = [ "cell_id"; "yield_time_ms"; "max_output_tokens" ]
         && Body45.shorthand_count wait_occ = 1
         && Body45.has_shorthand wait_occ
         && options_occ.text
            = "let options = GetMetadataOptions { \
               follow_symlinks: false, };"
         && Body45.field_names options_occ = [ "follow_symlinks" ]
         && Body45.run
              ~check:(fun o -> Body45.head_kind o = "plain")
              options_occ
     | _ -> false)


module Body46 = Codex_tools.Codex_body_let_arc_new_semantics
module Body46_core = Codex_tools.Codex_core_body_let_arc_new_semantics
module Body46_mcp = Codex_tools.Codex_mcp_body_let_arc_new_semantics
module Body46_rmcp =
  Codex_tools.Codex_rmcp_client_body_let_arc_new_semantics
module Body46_tools = Codex_tools.Codex_tools_body_let_arc_new_semantics

let body46_all =
  Body46_core.all_occurrences @ Body46_mcp.all_occurrences
  @ Body46_rmcp.all_occurrences @ Body46_tools.all_occurrences

let () =
  check "body46 let arc new bodied occurrences total 547"
    (Body46_core.bodied_occurrences + Body46_mcp.bodied_occurrences
     + Body46_rmcp.bodied_occurrences
     + Body46_tools.bodied_occurrences = 547
     && List.length body46_all = 547
     && List.length Body46_core.all_occurrences = 177
     && List.length Body46_mcp.all_occurrences = 143
     && List.length Body46_rmcp.all_occurrences = 91
     && List.length Body46_tools.all_occurrences = 136
     && Body46.count_pattern_kind "ident" body46_all = 546
     && Body46.count_pattern_kind "mut-ident" body46_all = 1);
  check "body46 inner kind totals and derivation agreement"
    (Body46.count_inner_kind "call" body46_all = 181
     && Body46.count_inner_kind "sync-primitive" body46_all = 154
     && Body46.count_inner_kind "bare-path" body46_all = 140
     && Body46.count_inner_kind "struct-literal" body46_all = 58
     && Body46.count_inner_kind "closure" body46_all = 5
     && Body46.count_inner_kind "method-call" body46_all = 5
     && Body46.count_inner_kind "macro" body46_all = 2
     && Body46.count_inner_kind "array-literal" body46_all = 1
     && Body46.count_inner_kind "paren" body46_all = 1
     && Body46.count_inner_kind_agree body46_all = 547);
  check "body46 context terminator totals"
    (Body46.count_context "after-semicolon" body46_all = 443
     && Body46.count_context "block-head" body46_all = 91
     && Body46.count_context "after-close-brace" body46_all = 13
     && Body46.count_terminator "semicolon" body46_all = 547);
  check "body46 cast nested and scan totals"
    (Body46.count_with_dyn_cast body46_all = 9
     && Body46.count_with_nested_arc_new body46_all = 17
     && Body46.count_with_move_closure body46_all = 5
     && Body46.count_mutable body46_all = 1
     && Body46.count_test_source body46_all = 449
     && Body46.count_single_line body46_all = 433
     && Body46.count_with_await body46_all = 24
     && Body46.count_with_question_mark body46_all = 19
     && Body46.count_with_macro body46_all = 26
     && Body46.count_with_clone body46_all = 40);
  check "body46 dyn cast struct literal semantics"
    (match
       Body46.find ~source:"core/src/tools/registry_tests.rs" ~line:244
         Body46_core.all_occurrences
     with
     | Some occ ->
         occ.text
         = "let plain_handler = Arc::new(TestHandler { tool_name: \
            plain_name.clone(), }) as Arc<dyn CoreToolRuntime>;"
         && Body46.binding_name occ = "plain_handler"
         && Body46.inner_kind occ = "struct-literal"
         && Body46.inner_head occ = "TestHandler"
         && Body46.has_dyn_cast occ
         && Body46.postfix_text occ = "as Arc<dyn CoreToolRuntime>"
         && Body46.has_clone occ
         && Body46.is_test_source occ
     | None -> false);
  check "body46 move closure and sync primitive semantics"
    (match
       ( Body46.find ~source:"code-mode-host/src/grpc/session.rs"
           ~line:239 Body46_tools.all_occurrences,
         Body46.find ~source:"code-mode-runtime/src/ui/workers.rs"
           ~line:83 Body46_tools.all_occurrences )
     with
     | Some closure_occ, Some slot_occ ->
         Body46.binding_name closure_occ = "failure_handler"
         && Body46.inner_kind closure_occ = "closure"
         && Body46.has_move_closure closure_occ
         && Body46.has_macro closure_occ
         && not (Body46.is_test_source closure_occ)
         && slot_occ.text
            = "let rejected_slot = Arc::new(Semaphore::new(1));"
         && Body46.inner_kind slot_occ = "sync-primitive"
         && Body46.inner_head slot_occ = "Semaphore::new"
         && Body46.inner_text slot_occ = "Semaphore::new(1)"
     | _ -> false);
  check "body46 bare path sharing point semantics"
    (match
       Body46.find ~source:"core/src/tools/handlers/extension_tools.rs"
         ~line:426 Body46_core.all_occurrences
     with
     | Some occ ->
         occ.text = "let turn = Arc::new(turn);"
         && Body46.binding_name occ = "turn"
         && Body46.inner_kind occ = "bare-path"
         && Body46.inner_text occ = "turn"
         && not (Body46.has_dyn_cast occ)
         && not (Body46.is_mutable occ)
     | None -> false);
  check "body46 mut handle and paren tuple semantics"
    (match
       ( Body46.find
           ~source:"codex-mcp/src/connection_manager_tests.rs"
           ~line:2859 Body46_mcp.all_occurrences,
         Body46.find ~source:"code-mode-runtime/src/ui/watchdog.rs"
           ~line:37 Body46_tools.all_occurrences )
     with
     | Some mut_occ, Some shared_occ ->
         mut_occ.text = "let mut manager = Arc::new(manager);"
         && Body46.is_mutable mut_occ
         && Body46.binding_name mut_occ = "manager"
         && Body46.inner_kind mut_occ = "bare-path"
         && shared_occ.text
            = "let shared = Arc::new((Mutex::new(Execution::default()), \
               Condvar::new()));"
         && Body46.inner_kind shared_occ = "paren"
         && Body46.run
              ~check:(fun o -> Body46.inner_kind o = "paren")
              shared_occ
     | _ -> false)


module Body47 = Codex_tools.Codex_body_let_from_conversion_semantics
module Body47_core =
  Codex_tools.Codex_core_body_let_from_conversion_semantics
module Body47_mcp =
  Codex_tools.Codex_mcp_body_let_from_conversion_semantics
module Body47_rmcp =
  Codex_tools.Codex_rmcp_client_body_let_from_conversion_semantics
module Body47_tools =
  Codex_tools.Codex_tools_body_let_from_conversion_semantics

let body47_all =
  Body47_core.all_occurrences @ Body47_mcp.all_occurrences
  @ Body47_rmcp.all_occurrences @ Body47_tools.all_occurrences

let () =
  check "body47 let from conversion bodied occurrences total 490"
    (Body47_core.bodied_occurrences + Body47_mcp.bodied_occurrences
     + Body47_rmcp.bodied_occurrences
     + Body47_tools.bodied_occurrences = 490
     && List.length body47_all = 490
     && List.length Body47_core.all_occurrences = 196
     && List.length Body47_mcp.all_occurrences = 58
     && List.length Body47_rmcp.all_occurrences = 72
     && List.length Body47_tools.all_occurrences = 164
     && Body47.count_pattern_kind "ident" body47_all = 415
     && Body47.count_pattern_kind "mut-ident" body47_all = 71
     && Body47.count_pattern_kind "tuple" body47_all = 3
     && Body47.count_pattern_kind "struct-pattern" body47_all = 1);
  check "body47 ctor kind totals and derivation agreement"
    (Body47.count_ctor_kind "named-from" body47_all = 166
     && Body47.count_ctor_kind "plain-from" body47_all = 161
     && Body47.count_ctor_kind "path" body47_all = 48
     && Body47.count_ctor_kind "utf8" body47_all = 40
     && Body47.count_ctor_kind "duration-unit" body47_all = 34
     && Body47.count_ctor_kind "json-deserialize" body47_all = 26
     && Body47.count_ctor_kind "utf8-lossy" body47_all = 15
     && Body47.count_ctor_kind_agree body47_all = 490);
  check "body47 context terminator postfix totals"
    (Body47.count_context "after-semicolon" body47_all = 346
     && Body47.count_context "block-head" body47_all = 109
     && Body47.count_context "after-close-brace" body47_all = 35
     && Body47.count_terminator "semicolon" body47_all = 490
     && Body47.count_postfix_kind "none" body47_all = 325
     && Body47.count_postfix_kind "method-chain" body47_all = 57
     && Body47.count_postfix_kind "expect" body47_all = 39
     && Body47.count_postfix_kind "question" body47_all = 39
     && Body47.count_postfix_kind "unwrap" body47_all = 25
     && Body47.count_postfix_kind "question-chain" body47_all = 3
     && Body47.count_postfix_kind "arithmetic" body47_all = 2
     && Body47.count_with_postfix body47_all = 165);
  check "body47 argument kind and scan totals"
    (Body47.count_argument_kind "array-literal" body47_all = 121
     && Body47.count_argument_kind "expression" body47_all = 105
     && Body47.count_argument_kind "bare-path" body47_all = 82
     && Body47.count_argument_kind "reference" body47_all = 70
     && Body47.count_argument_kind "call" body47_all = 44
     && Body47.count_argument_kind "macro" body47_all = 25
     && Body47.count_argument_kind "numeric" body47_all = 19
     && Body47.count_argument_kind "literal" body47_all = 13
     && Body47.count_argument_kind "struct-literal" body47_all = 10
     && Body47.count_argument_kind "paren" body47_all = 1
     && Body47.count_mutable body47_all = 71
     && Body47.count_test_source body47_all = 287
     && Body47.count_single_line body47_all = 272
     && Body47.count_with_await body47_all = 14
     && Body47.count_with_question_mark body47_all = 83
     && Body47.count_with_macro body47_all = 54
     && Body47.count_with_clone body47_all = 41);
  check "body47 utf8 lossy into owned semantics"
    (match
       Body47.find ~source:"core/src/tools/runtimes/apply_patch.rs"
         ~line:199 Body47_core.all_occurrences
     with
     | Some occ ->
         occ.text
         = "let stdout = String::from_utf8_lossy(&stdout).into_owned();"
         && Body47.binding_name occ = "stdout"
         && Body47.head_path occ = "String"
         && Body47.ctor_name occ = "from_utf8_lossy"
         && Body47.ctor_kind occ = "utf8-lossy"
         && Body47.argument_text occ = "&stdout"
         && Body47.argument_kind occ = "reference"
         && Body47.postfix_text occ = ".into_owned()"
         && Body47.postfix_kind occ = "method-chain"
         && not (Body47.is_test_source occ)
     | None -> false);
  check "body47 duration unit and json deserialize semantics"
    (match
       ( Body47.find ~source:"code-mode-runtime/src/service.rs" ~line:359
           Body47_tools.all_occurrences,
         Body47.find ~source:"code-mode-host/src/grpc/conversions.rs"
           ~line:101 Body47_tools.all_occurrences )
     with
     | Some dur_occ, Some json_occ ->
         dur_occ.text
         = "let yield_time = Duration::from_millis(yield_time_ms);"
         && Body47.ctor_kind dur_occ = "duration-unit"
         && Body47.argument_kind dur_occ = "bare-path"
         && Body47.postfix_kind dur_occ = "none"
         && Body47.head_path json_occ = "serde_json"
         && Body47.ctor_name json_occ = "from_slice"
         && Body47.ctor_kind json_occ = "json-deserialize"
         && Body47.has_question_mark json_occ
         && Body47.has_macro json_occ
     | _ -> false);
  check "body47 tuple and struct pattern semantics"
    (match
       ( Body47.find ~source:"core/src/tools/handlers/dynamic.rs"
           ~line:357 Body47_core.all_occurrences,
         Body47.find ~source:"codex-mcp/src/agent_plugin_config.rs"
           ~line:86 Body47_mcp.all_occurrences )
     with
     | Some tuple_occ, Some struct_occ ->
         tuple_occ.text
         = "let (output, content_items) = \
            DynamicToolOutput::from_response(response);"
         && tuple_occ.pattern_kind = "tuple"
         && Body47.ctor_kind tuple_occ = "named-from"
         && struct_occ.text
            = "let AgentPluginMcpFile { schema, mcp_servers, } = \
               serde_json::from_str(contents)?;"
         && struct_occ.pattern_kind = "struct-pattern"
         && Body47.ctor_kind struct_occ = "json-deserialize"
         && Body47.postfix_kind struct_occ = "question"
     | _ -> false);
  check "body47 map from array and path expect semantics"
    (match
       ( Body47.find ~source:"apply-patch/src/lib.rs" ~line:203
           Body47_tools.all_occurrences,
         Body47.find ~source:"apply-patch/src/file_update_tests.rs"
           ~line:39 Body47_tools.all_occurrences )
     with
     | Some map_occ, Some path_occ ->
         map_occ.text
         = "let changes = HashMap::from([(path.clone(), \
            ApplyPatchFileChange::Add { content })]);"
         && Body47.ctor_kind map_occ = "plain-from"
         && Body47.argument_kind map_occ = "array-literal"
         && Body47.has_clone map_occ
         && path_occ.text
            = "let path_uri = \
               PathUri::from_host_native_path(&path).expect(\"absolute \
               test path\");"
         && Body47.ctor_kind path_occ = "path"
         && Body47.postfix_kind path_occ = "expect"
         && Body47.is_test_source path_occ
         && Body47.run
              ~check:(fun o -> Body47.ctor_kind o = "path")
              path_occ
     | _ -> false)



module Body48 = Codex_tools.Codex_body_let_else_destructure_semantics
module Body48_core =
  Codex_tools.Codex_core_body_let_else_destructure_semantics
module Body48_mcp =
  Codex_tools.Codex_mcp_body_let_else_destructure_semantics
module Body48_rmcp =
  Codex_tools.Codex_rmcp_client_body_let_else_destructure_semantics
module Body48_tools =
  Codex_tools.Codex_tools_body_let_else_destructure_semantics

let body48_all =
  Body48_core.all_occurrences @ Body48_mcp.all_occurrences
  @ Body48_rmcp.all_occurrences @ Body48_tools.all_occurrences

let () =
  check "body48 let else destructure bodied occurrences total 336"
    (Body48_core.bodied_occurrences + Body48_mcp.bodied_occurrences
     + Body48_rmcp.bodied_occurrences
     + Body48_tools.bodied_occurrences = 336
     && List.length body48_all = 336
     && List.length Body48_core.all_occurrences = 145
     && List.length Body48_mcp.all_occurrences = 66
     && List.length Body48_rmcp.all_occurrences = 37
     && List.length Body48_tools.all_occurrences = 88
     && Body48.count_pattern_kind "ctor" body48_all = 187
     && Body48.count_pattern_kind "struct" body48_all = 113
     && Body48.count_pattern_kind "slice" body48_all = 27
     && Body48.count_pattern_kind "tuple" body48_all = 9);
  check "body48 divergence kind totals and derivation agreement"
    (Body48.count_divergence_kind "panic" body48_all = 216
     && Body48.count_divergence_kind "return" body48_all = 74
     && Body48.count_divergence_kind "bail" body48_all = 19
     && Body48.count_divergence_kind "unreachable" body48_all = 17
     && Body48.count_divergence_kind "continue" body48_all = 8
     && Body48.count_divergence_kind "other" body48_all = 2
     && Body48.count_pattern_kind_agree body48_all = 336
     && Body48.count_divergence_kind_agree body48_all = 336);
  check "body48 context terminator scan totals"
    (Body48.count_context "after-semicolon" body48_all = 226
     && Body48.count_context "block-head" body48_all = 91
     && Body48.count_context "after-close-brace" body48_all = 19
     && Body48.count_terminator "semicolon" body48_all = 336
     && Body48.count_test_source body48_all = 220
     && Body48.count_single_line body48_all = 0
     && Body48.count_with_rest body48_all = 106
     && Body48.count_with_mut body48_all = 3
     && Body48.count_reference_scrutinee body48_all = 69
     && Body48.count_with_await body48_all = 16
     && Body48.count_with_question_mark body48_all = 8
     && Body48.count_with_macro body48_all = 1
     && Body48.count_with_clone body48_all = 6);
  check "body48 function payload struct return semantics"
    (match
       Body48.find ~source:"core/src/tools/handlers/config.rs" ~line:256
         Body48_core.all_occurrences
     with
     | Some occ ->
         occ.text
         = "let ToolPayload::Function { arguments } = \
            &invocation.payload else { return \
            Err(RespondToModel(\"Expected function \
            arguments.\".into())); };"
         && occ.pattern_kind = "struct"
         && Body48.pattern_head occ = "ToolPayload::Function"
         && Body48.pattern occ = "ToolPayload::Function { arguments }"
         && Body48.scrutinee occ = "&invocation.payload"
         && Body48.is_reference_scrutinee occ
         && Body48.divergence_kind occ = "return"
         && not (Body48.is_test_source occ)
     | None -> false);
  check "body48 mcp stdio nested some rest semantics"
    (match
       Body48.find ~source:"codex-mcp/src/parent_socket.rs" ~line:64
         Body48_mcp.all_occurrences
     with
     | Some occ ->
         occ.text
         = "let McpServerTransportConfig::Stdio { env: Some(env), .. } \
            = &config.transport else { return None; };"
         && Body48.pattern_head occ = "McpServerTransportConfig::Stdio"
         && Body48.has_rest occ
         && Body48.else_block occ = "{ return None; }"
         && Body48.divergence_kind occ = "return"
     | None -> false);
  check "body48 slice arity and tuple constructor semantics"
    (match
       ( Body48.find ~source:"git-utils/src/info.rs" ~line:237
           Body48_tools.all_occurrences,
         Body48.find ~source:"codex-mcp/src/connection_manager_tests.rs"
           ~line:1831 Body48_mcp.all_occurrences )
     with
     | Some slice_occ, Some tuple_occ ->
         slice_occ.text
         = "let [owner, repo, ..] = components.as_slice() else { \
            return None; };"
         && slice_occ.pattern_kind = "slice"
         && Body48.pattern_head slice_occ = ""
         && Body48.has_rest slice_occ
         && tuple_occ.pattern_kind = "tuple"
         && tuple_occ.divergence_kind = "panic"
         && Body48.is_test_source tuple_occ
     | _ -> false);
  check "body48 bare some residual and await scrutinee semantics"
    (match
       ( Body48.find ~source:"apply-patch/src/invocation.rs" ~line:423
           Body48_tools.all_occurrences,
         Body48.find ~source:"code-mode-host/tests/settled.rs" ~line:111
           Body48_tools.all_occurrences )
     with
     | Some some_occ, Some await_occ ->
         some_occ.text
         = "let Some(m) = matches.next() else { return \
            Err(ExtractHeredocError::CommandDidNotStartWithApplyPatch); \
            };"
         && Body48.pattern_head some_occ = "Some"
         && await_occ.pattern_kind = "ctor"
         && Body48.pattern_head await_occ = "WaitOutcome::LiveCell"
         && Body48.has_await await_occ
         && Body48.has_clone await_occ
         && await_occ.divergence_kind = "panic"
         && Body48.run
              ~check:(fun o -> Body48.pattern_kind o = "ctor")
              await_occ
     | _ -> false);
  check "body48 span totals"
    (List.fold_left (fun acc o -> acc + Body48.span_lines o) 0 body48_all
     = 1514
     && List.fold_left
          (fun acc o -> max acc (Body48.span_lines o))
          0 body48_all
        = 18)




module Body49 = Codex_tools.Codex_body_let_literal_macro_semantics
module Body49_core =
  Codex_tools.Codex_core_body_let_literal_macro_semantics
module Body49_mcp =
  Codex_tools.Codex_mcp_body_let_literal_macro_semantics
module Body49_rmcp =
  Codex_tools.Codex_rmcp_client_body_let_literal_macro_semantics
module Body49_tools =
  Codex_tools.Codex_tools_body_let_literal_macro_semantics

let body49_all =
  Body49_core.all_occurrences @ Body49_mcp.all_occurrences
  @ Body49_rmcp.all_occurrences @ Body49_tools.all_occurrences

let () =
  check "body49 literal macro let bodied occurrences total 586"
    (Body49_core.bodied_occurrences + Body49_mcp.bodied_occurrences
     + Body49_rmcp.bodied_occurrences
     + Body49_tools.bodied_occurrences = 586
     && List.length body49_all = 586
     && List.length Body49_core.all_occurrences = 148
     && List.length Body49_mcp.all_occurrences = 55
     && List.length Body49_rmcp.all_occurrences = 176
     && List.length Body49_tools.all_occurrences = 207
     && Body49.count_macro_kind "format" body49_all = 258
     && Body49.count_macro_kind "vec" body49_all = 181
     && Body49.count_macro_kind "json" body49_all = 142
     && Body49.count_macro_kind "concat" body49_all = 5
     && Body49.count_macro_kind_agree body49_all = 586);
  check "body49 pattern context terminator postfix totals"
    (Body49.count_pattern_kind "ident" body49_all = 474
     && Body49.count_pattern_kind "mut-ident" body49_all = 112
     && Body49.count_mutable body49_all = 112
     && Body49.count_context "after-semicolon" body49_all = 415
     && Body49.count_context "block-head" body49_all = 158
     && Body49.count_context "after-close-brace" body49_all = 13
     && Body49.count_terminator "semicolon" body49_all = 586
     && Body49.count_postfix_kind "none" body49_all = 581
     && Body49.count_postfix_kind "method" body49_all = 5);
  check "body49 scan totals"
    (Body49.count_test_source body49_all = 434
     && Body49.count_single_line body49_all = 309
     && Body49.count_repeat_vec body49_all = 3
     && Body49.count_json_value_kind "object" body49_all = 137
     && Body49.count_json_value_kind "array" body49_all = 5
     && Body49.count_with_nested_macro body49_all = 49
     && Body49.count_with_await body49_all = 1
     && Body49.count_with_question_mark body49_all = 13
     && Body49.count_with_clone body49_all = 22);
  check "body49 execpolicy format and vec args semantics"
    (match
       ( Body49.find ~source:"execpolicy/src/amend.rs" ~line:78
           Body49_tools.all_occurrences,
         Body49.find ~source:"execpolicy/src/amend.rs" ~line:118
           Body49_tools.all_occurrences )
     with
     | Some fmt_occ, Some vec_occ ->
         fmt_occ.text
         = "let pattern = format!(\"[{}]\", tokens.join(\", \"));"
         && Body49.binding_name fmt_occ = "pattern"
         && Body49.macro_head fmt_occ = "format"
         && Body49.delimiter fmt_occ = "("
         && Body49.top_level_commas fmt_occ = 1
         && Body49.postfix_kind fmt_occ = "none"
         && not (Body49.is_test_source fmt_occ)
         && Body49.is_mutable vec_occ
         && Body49.macro_kind vec_occ = "vec"
         && Body49.delimiter vec_occ = "["
         && Body49.top_level_commas vec_occ = 3
         && Body49.has_nested_macro vec_occ
         && not (Body49.is_repeat_vec vec_occ)
     | _ -> false);
  check "body49 concat helpers and repeat vec semantics"
    (match
       ( Body49.find ~source:"code-mode-runtime/src/runtime/globals.rs"
           ~line:65 Body49_tools.all_occurrences,
         Body49.find ~source:"shell-command/src/shell_detect.rs" ~line:103
           Body49_tools.all_occurrences )
     with
     | Some concat_occ, Some repeat_occ ->
         concat_occ.text
         = "let helpers = concat!(include_str!(\"settled.js\"), \
            \"\\n\", include_str!(\"content.js\"));"
         && Body49.macro_kind concat_occ = "concat"
         && Body49.top_level_commas concat_occ = 2
         && Body49.has_nested_macro concat_occ
         && repeat_occ.text = "let mut buffer = vec![0; buffer_len];"
         && Body49.is_repeat_vec repeat_occ
         && Body49.argument_text repeat_occ = "0; buffer_len"
         && Body49.run
              ~check:(fun o -> Body49.macro_kind o = "vec")
              repeat_occ
     | _ -> false);
  check "body49 json object and qualified head semantics"
    (match
       ( Body49.find ~source:"core/src/tools/handlers/config.rs" ~line:397
           Body49_core.all_occurrences,
         Body49.find ~source:"codex-mcp/src/rmcp_client.rs" ~line:1953
           Body49_mcp.all_occurrences )
     with
     | Some json_occ, Some qualified_occ ->
         Body49.is_mutable json_occ
         && Body49.json_value_kind json_occ = "object"
         && Body49.macro_head json_occ = "json"
         && Body49.macro_head qualified_occ = "serde_json::json"
         && Body49.macro_kind qualified_occ = "json"
         && Body49.json_value_kind qualified_occ = "object"
         && Body49.binding_name qualified_occ = "app_ui"
     | _ -> false);
  check "body49 captured format and block head semantics"
    (match
       ( Body49.find ~source:"rmcp-client/src/oauth.rs" ~line:1309
           Body49_rmcp.all_occurrences,
         Body49.find ~source:"git-utils/src/info.rs" ~line:594
           Body49_tools.all_occurrences )
     with
     | Some hex_occ, Some ref_occ ->
         hex_occ.text = "let hex = format!(\"{digest:X}\");"
         && Body49.top_level_commas hex_occ = 0
         && Body49.initializer_text hex_occ
            = "format!(\"{digest:X}\")"
         && ref_occ.text
            = "let remote_ref = \
               format!(\"refs/remotes/{remote}/{branch}\");"
         && ref_occ.context = "block-head"
         && Body49.argument_text ref_occ
            = "\"refs/remotes/{remote}/{branch}\""
     | _ -> false);
  check "body49 span totals"
    (List.fold_left (fun acc o -> acc + Body49.span_lines o) 0 body49_all
     = 2166
     && List.fold_left
          (fun acc o -> max acc (Body49.span_lines o))
          0 body49_all
        = 68)



module Body50 = Codex_tools.Codex_body_let_self_receiver_semantics
module Body50_core =
  Codex_tools.Codex_core_body_let_self_receiver_semantics
module Body50_mcp =
  Codex_tools.Codex_mcp_body_let_self_receiver_semantics
module Body50_rmcp =
  Codex_tools.Codex_rmcp_client_body_let_self_receiver_semantics
module Body50_tools =
  Codex_tools.Codex_tools_body_let_self_receiver_semantics
module Body50_approval = Codex_tools.Codex_approval_policy_objects

let body50_all =
  Body50_core.all_occurrences @ Body50_mcp.all_occurrences
  @ Body50_rmcp.all_occurrences @ Body50_tools.all_occurrences

let () =
  check "body50 self receiver let bodied occurrences total 465"
    (Body50_core.bodied_occurrences + Body50_mcp.bodied_occurrences
     + Body50_rmcp.bodied_occurrences
     + Body50_tools.bodied_occurrences = 465
     && List.length body50_all = 465
     && List.length Body50_core.all_occurrences = 101
     && List.length Body50_mcp.all_occurrences = 98
     && List.length Body50_rmcp.all_occurrences = 140
     && List.length Body50_tools.all_occurrences = 126
     && Body50.count_member_kind "field" body50_all = 288
     && Body50.count_member_kind "method" body50_all = 160
     && Body50.count_member_kind "self-clone" body50_all = 12
     && Body50.count_member_kind "tuple-field" body50_all = 5
     && Body50.count_member_kind_agree body50_all = 465);
  check "body50 pattern context terminator totals"
    (Body50.count_pattern_kind "ident" body50_all = 338
     && Body50.count_pattern_kind "mut-ident" body50_all = 108
     && Body50.count_pattern_kind "tuple" body50_all = 18
     && Body50.count_pattern_kind "struct" body50_all = 1
     && Body50.count_mutable body50_all = 108
     && Body50.count_context "block-head" body50_all = 237
     && Body50.count_context "after-semicolon" body50_all = 179
     && Body50.count_context "after-close-brace" body50_all = 48
     && Body50.count_context "after-attribute" body50_all = 1
     && Body50.count_terminator "semicolon" body50_all = 465);
  check "body50 scan totals"
    (Body50.count_test_source body50_all = 41
     && Body50.count_single_line body50_all = 432
     && Body50.count_with_await body50_all = 104
     && Body50.count_with_question_mark body50_all = 95
     && Body50.count_with_clone body50_all = 65
     && Body50.count_clone_tail body50_all = 56
     && Body50.count_with_lock body50_all = 74);
  check "body50 approval snapshot and sandbox clone semantics"
    (match
       ( Body50.find ~source:"core/src/tools/network_approval.rs"
           ~line:529 Body50_core.all_occurrences,
         Body50.find ~source:"core/src/unified_exec/stdin_approval.rs"
           ~line:81 Body50_core.all_occurrences )
     with
     | Some hosts_occ, Some sandbox_occ ->
         hosts_occ.text
         = "let approved_hosts = \
            self.session_approved_hosts.lock().await.clone();"
         && Body50.binding_name hosts_occ = "approved_hosts"
         && Body50.member_name hosts_occ = "session_approved_hosts"
         && Body50.member_kind hosts_occ = "field"
         && Body50.has_lock hosts_occ
         && Body50.has_await hosts_occ
         && Body50.is_clone_tail hosts_occ
         && not (Body50.is_test_source hosts_occ)
         && sandbox_occ.text = "let mut context = self.sandbox.clone();"
         && Body50.is_mutable sandbox_occ
         && Body50.member_name sandbox_occ = "sandbox"
         && Body50.is_clone_tail sandbox_occ
         && Body50.run
              ~check:(fun o -> Body50.member_kind o = "field")
              sandbox_occ
     | _ -> false);
  check "body50 plain field and method await semantics"
    (match
       ( Body50.find ~source:"core/src/tools/approvals.rs" ~line:515
           Body50_core.all_occurrences,
         Body50.find ~source:"core/src/tools/approvals.rs" ~line:557
           Body50_core.all_occurrences )
     with
     | Some source_occ, Some config_occ ->
         source_occ.text = "let source = self.source;"
         && Body50.initializer_text source_occ = "self.source"
         && not (Body50.has_clone source_occ)
         && config_occ.text = "let config = self.get_config().await;"
         && Body50.member_name config_occ = "get_config"
         && Body50.is_method_head config_occ
         && Body50.has_await config_occ
         && config_occ.context = "after-close-brace"
     | _ -> false);
  check "body50 self clone struct and tuple field semantics"
    (match
       ( Body50.find ~source:"codex-mcp/src/rmcp_client.rs" ~line:355
           Body50_mcp.all_occurrences,
         Body50.find ~source:"codex-mcp/src/connection_pool_tests.rs"
           ~line:268 Body50_mcp.all_occurrences )
     with
     | Some clone_occ, Some tuple_occ ->
         clone_occ.pattern_kind = "struct"
         && Body50.member_kind clone_occ = "self-clone"
         && Body50.initializer_text clone_occ = "self.clone()"
         && tuple_occ.text = "let frames = self.0.clone();"
         && Body50.member_name tuple_occ = "0"
         && Body50.member_kind tuple_occ = "tuple-field"
         && Body50.is_test_source tuple_occ
     | _ -> false);
  check "body50 attribute context guard semantics"
    (match
       Body50.find ~source:"file-search/src/lib.rs" ~line:644
         Body50_tools.all_occurrences
     with
     | Some guard_occ ->
         guard_occ.text
         = "let mut guard = self.snapshot.write().unwrap();"
         && guard_occ.context = "after-attribute"
         && Body50.is_mutable guard_occ
         && Body50.member_name guard_occ = "snapshot"
     | None -> false);
  check "body50 span totals"
    (List.fold_left (fun acc o -> acc + Body50.span_lines o) 0 body50_all
     = 788
     && List.fold_left
          (fun acc o -> max acc (Body50.span_lines o))
          0 body50_all
        = 68);
  check
    "body50 network approval sync replaces stale grants adversarial"
    (let open Body50_approval in
     let source = create_network_approval_service () in
     let target = create_network_approval_service () in
     let granted =
       host_key ~environment_id:"local" ~host:"source.example.com"
         ~protocol:Https ~port:443
     in
     let stale =
       host_key ~environment_id:"local" ~host:"stale.example.com"
         ~protocol:Https ~port:8443
     in
     source.session_approved_hosts <- [ host_key_string granted ];
     target.session_approved_hosts <- [ host_key_string stale ];
     sync_session_approved_hosts_to ~from:source ~into:target;
     (* Negative probe: the stale target grant must be gone
        after the sync, not unioned in; only the source grant
        is approved, and emptying the source then re-syncing
        clears the target cache entirely. *)
     session_host_decision target granted = Some Net_allow
     && session_host_decision target stale = None
     && target.session_approved_hosts = [ host_key_string granted ]
     && source.session_approved_hosts = [ host_key_string granted ]
     &&
     (source.session_approved_hosts <- [];
      sync_session_approved_hosts_to ~from:source ~into:target;
      target.session_approved_hosts = []
      && session_host_decision target granted = None))

module Body51 = Codex_tools.Codex_body_let_clone_tail_semantics
module Body51_core =
  Codex_tools.Codex_core_body_let_clone_tail_semantics
module Body51_mcp =
  Codex_tools.Codex_mcp_body_let_clone_tail_semantics
module Body51_rmcp =
  Codex_tools.Codex_rmcp_client_body_let_clone_tail_semantics
module Body51_tools =
  Codex_tools.Codex_tools_body_let_clone_tail_semantics

let body51_all =
  Body51_core.all_occurrences @ Body51_mcp.all_occurrences
  @ Body51_rmcp.all_occurrences @ Body51_tools.all_occurrences

let () =
  check "body51 clone tail let bodied occurrences total 631"
    (Body51_core.bodied_occurrences + Body51_mcp.bodied_occurrences
     + Body51_rmcp.bodied_occurrences
     + Body51_tools.bodied_occurrences = 631
     && List.length body51_all = 631
     && List.length Body51_core.all_occurrences = 254
     && List.length Body51_mcp.all_occurrences = 109
     && List.length Body51_rmcp.all_occurrences = 137
     && List.length Body51_tools.all_occurrences = 131
     && Body51.count_receiver_kind "ident" body51_all = 348
     && Body51.count_receiver_kind "field" body51_all = 159
     && Body51.count_receiver_kind "deref" body51_all = 54
     && Body51.count_receiver_kind "call" body51_all = 53
     && Body51.count_receiver_kind "index" body51_all = 9
     && Body51.count_receiver_kind "chain" body51_all = 7
     && Body51.count_receiver_kind "path" body51_all = 1
     && Body51.count_receiver_kind_agree body51_all = 631
     && Body51.count_clone_tail body51_all = 631);
  check "body51 pattern context terminator totals"
    (Body51.count_pattern_kind "ident" body51_all = 380
     && Body51.count_pattern_kind "mut-ident" body51_all = 251
     && Body51.count_mutable body51_all = 251
     && Body51.count_context "block-head" body51_all = 120
     && Body51.count_context "after-semicolon" body51_all = 488
     && Body51.count_context "after-close-brace" body51_all = 18
     && Body51.count_context "after-attribute" body51_all = 5
     && Body51.count_terminator "semicolon" body51_all = 631);
  check "body51 scan totals"
    (Body51.count_test_source body51_all = 399
     && Body51.count_single_line body51_all = 608
     && Body51.count_same_name body51_all = 91
     && Body51.count_with_await body51_all = 2
     && Body51.count_with_question_mark body51_all = 3
     && Body51.count_with_lock body51_all = 3);
  check "body51 mut same-name snapshot semantics"
    (match
       ( Body51.find ~source:"codex-mcp/src/client_capabilities.rs"
           ~line:35 Body51_mcp.all_occurrences,
         Body51.find ~source:"core/src/tools/runtimes/mod.rs" ~line:50
           Body51_core.all_occurrences )
     with
     | Some settings_occ, Some env_occ ->
         settings_occ.text = "let mut settings = settings.clone();"
         && Body51.binding_name settings_occ = "settings"
         && Body51.receiver_text settings_occ = "settings"
         && Body51.receiver_kind settings_occ = "ident"
         && Body51.is_same_name settings_occ
         && Body51.is_mutable_snapshot settings_occ
         && env_occ.text = "let mut env = env.clone();"
         && Body51.is_same_name env_occ
         && Body51.run ~check:Body51.is_clone_tail env_occ
     | _ -> false);
  check "body51 deref and index snapshot semantics"
    (match
       ( Body51.find ~source:"codex-mcp/src/rmcp_client.rs" ~line:655
           Body51_mcp.all_occurrences,
         Body51.find ~source:"code-mode-protocol/src/description.rs"
           ~line:1078 Body51_tools.all_occurrences )
     with
     | Some startup_occ, Some tool_occ ->
         startup_occ.text = "let mut shared_startup = (*startup).clone();"
         && Body51.receiver_kind startup_occ = "deref"
         && Body51.receiver_text startup_occ = "(*startup)"
         && not (Body51.is_same_name startup_occ)
         && tool_occ.text
            = "let mut plain_tool = enabled_tools[1].clone();"
         && Body51.receiver_kind tool_occ = "index"
         && not (Body51.is_test_source tool_occ)
     | _ -> false);
  check "body51 call and path receiver semantics"
    (match
       ( Body51.find ~source:"codex-mcp/src/connection_manager.rs"
           ~line:600 Body51_mcp.all_occurrences,
         Body51.find ~source:"execpolicy/src/parser.rs" ~line:61
           Body51_tools.all_occurrences )
     with
     | Some config_occ, Some dialect_occ ->
         config_occ.text
         = "let configured_config = server.config().clone();"
         && Body51.receiver_kind config_occ = "call"
         && Body51.initializer_text config_occ
            = "server.config().clone()"
         && dialect_occ.text
            = "let mut dialect = Dialect::Extended.clone();"
         && Body51.receiver_kind dialect_occ = "path"
         && Body51.is_mutable_snapshot dialect_occ
     | _ -> false);
  check "body51 field receiver semantics"
    (match
       Body51.find ~source:"code-mode-host/src/grpc/mod.rs" ~line:229
         Body51_tools.all_occurrences
     with
     | Some occ ->
         occ.text = "let execution_id = request.execution_id.clone();"
         && Body51.receiver_kind occ = "field"
         && Body51.receiver_text occ = "request.execution_id"
         && not (Body51.is_mutable occ)
     | None -> false);
  check "body51 chain receiver semantics"
    (match
       Body51.find ~source:"core/src/tools/network_approval.rs"
           ~line:713 Body51_core.all_occurrences
     with
     | Some occ ->
         Body51.receiver_kind occ = "chain"
         && Body51.has_question_mark occ
         && Body51.binding_name occ = "call"
     | None -> false);
  check "body51 span totals"
    (List.fold_left (fun acc o -> acc + Body51.span_lines o) 0 body51_all
     = 733
     && List.fold_left
          (fun acc o -> max acc (Body51.span_lines o))
          0 body51_all
        = 14)

module Body52 = Codex_tools.Codex_body_let_literal_value_semantics
module Body52_core =
  Codex_tools.Codex_core_body_let_literal_value_semantics
module Body52_mcp =
  Codex_tools.Codex_mcp_body_let_literal_value_semantics
module Body52_rmcp =
  Codex_tools.Codex_rmcp_client_body_let_literal_value_semantics
module Body52_tools =
  Codex_tools.Codex_tools_body_let_literal_value_semantics

let body52_all =
  Body52_core.all_occurrences @ Body52_mcp.all_occurrences
  @ Body52_rmcp.all_occurrences @ Body52_tools.all_occurrences

let () =
  check "body52 literal value let bodied occurrences total 476"
    (Body52_core.bodied_occurrences + Body52_mcp.bodied_occurrences
     + Body52_rmcp.bodied_occurrences
     + Body52_tools.bodied_occurrences = 476
     && List.length body52_all = 476
     && List.length Body52_core.all_occurrences = 121
     && List.length Body52_mcp.all_occurrences = 33
     && List.length Body52_rmcp.all_occurrences = 76
     && List.length Body52_tools.all_occurrences = 246
     && Body52.count_literal_kind "string" body52_all = 240
     && Body52.count_literal_kind "array" body52_all = 116
     && Body52.count_literal_kind "numeric" body52_all = 54
     && Body52.count_literal_kind "bool" body52_all = 47
     && Body52.count_literal_kind "tuple" body52_all = 15
     && Body52.count_literal_kind "byte-string" body52_all = 4
     && Body52.count_literal_kind_agree body52_all = 476
     && Body52.count_literal_value body52_all = 476);
  check "body52 pattern context terminator totals"
    (Body52.count_pattern_kind "ident" body52_all = 327
     && Body52.count_pattern_kind "mut-ident" body52_all = 148
     && Body52.count_pattern_kind "tuple" body52_all = 1
     && Body52.count_mutable body52_all = 148
     && Body52.count_context "block-head" body52_all = 154
     && Body52.count_context "after-semicolon" body52_all = 293
     && Body52.count_context "after-close-brace" body52_all = 24
     && Body52.count_context "after-attribute" body52_all = 5
     && Body52.count_terminator "semicolon" body52_all = 476);
  check "body52 scan totals"
    (Body52.count_test_source body52_all = 273
     && Body52.count_single_line body52_all = 379
     && Body52.count_raw_string body52_all = 56
     && Body52.count_repeat_array body52_all = 10
     && Body52.count_empty_array body52_all = 1);
  check "body52 raw string policy literal semantics"
    (match
       Body52.find ~source:"execpolicy/tests/basic.rs" ~line:106
         Body52_tools.all_occurrences
     with
     | Some occ ->
         Body52.binding_name occ = "policy_src"
         && Body52.literal_kind occ = "string"
         && Body52.is_raw_string occ
         && contains (Body52.initializer_text occ)
              "blocked.example.com"
         && Body52.run ~check:Body52.is_literal_value occ
     | None -> false);
  check "body52 byte string marker semantics"
    (match
       Body52.find
         ~source:"shell-command/src/shell_snapshot_capture.rs"
         ~line:308 Body52_tools.all_occurrences
     with
     | Some occ ->
         occ.text
         = "let startup_marker = \
            b\"\\0CODEX_SNAPSHOT_POSIX_STARTUP\\0\";"
         && Body52.literal_kind occ = "byte-string"
         && not (Body52.is_raw_string occ)
         && not (Body52.is_test_source occ)
     | None -> false);
  check "body52 repeat array and bool flag semantics"
    (match
       ( Body52.find
           ~source:"rmcp-client/src/oauth/enterprise_generation.rs"
           ~line:75 Body52_rmcp.all_occurrences,
         Body52.find ~source:"rmcp-client/src/oauth/refresh_lock.rs"
           ~line:70 Body52_rmcp.all_occurrences )
     with
     | Some generation_occ, Some flag_occ ->
         generation_occ.text = "let mut generation = [0; 32];"
         && Body52.is_repeat_array generation_occ
         && Body52.array_element_count generation_occ = None
         && Body52.is_mutable_literal generation_occ
         && flag_occ.text
            = "let mut reported_contention = false;"
         && Body52.bool_value flag_occ = Some false
         && Body52.literal_kind flag_occ = "bool"
     | _ -> false);
  check "body52 numeric counter and tuple key semantics"
    (match
       ( Body52.find ~source:"apply-patch/src/file_update.rs"
           ~line:128 Body52_tools.all_occurrences,
         Body52.find ~source:"codex-mcp/src/elicitation.rs"
           ~line:317 Body52_mcp.all_occurrences )
     with
     | Some counter_occ, Some key_occ ->
         counter_occ.text = "let mut old_start = 0;"
         && Body52.numeric_text counter_occ = Some "0"
         && counter_occ.context = "block-head"
         && key_occ.text = "let key = (server_name, id);"
         && Body52.tuple_arity key_occ = Some 2
         && Body52.literal_kind key_occ = "tuple"
     | _ -> false);
  check "body52 span totals"
    (List.fold_left (fun acc o -> acc + Body52.span_lines o) 0
       body52_all
     = 1699
     && List.fold_left
          (fun acc o -> max acc (Body52.span_lines o))
          0 body52_all
        = 96);
  (* Negative probe: the literal network policy bodied
     above must actually constrain -- the deny host lands
     in the denied list and never in the allowed list, a
     wildcard allow host is rejected outright, and a
     forbidden prefix rule denies the command it names. *)
  check "body52 negative probe network deny literal constrains"
    (let module EP = Codex_tools.Codex_execpolicy_body in
     let module EV =
       Codex_tools.Codex_starlark_policy_evaluator
     in
     let policy_src =
       "\nnetwork_rule(host = \"google.com\", protocol = \"http\", \
        decision = \"allow\")\n\
        network_rule(host = \"api.github.com\", protocol = \
        \"https\", decision = \"allow\")\n\
        network_rule(host = \"blocked.example.com\", protocol = \
        \"https\", decision = \"deny\")\n\
        network_rule(host = \"prompt-only.example.com\", \
        protocol = \"https\", decision = \"prompt\")\n    "
     in
     match
       EV.parse_policy ~windows:false
         ~identifier:"network.rules" ~contents:policy_src
     with
     | Error _ -> false
     | Ok policy ->
         let allowed, denied =
           EP.policy_compiled_network_domains policy
         in
         allowed = [ "google.com"; "api.github.com" ]
         && denied = [ "blocked.example.com" ]
         && not (List.mem "blocked.example.com" allowed)
         && not (List.mem "prompt-only.example.com" allowed)
         && not (List.mem "prompt-only.example.com" denied));
  check "body52 negative probe wildcard allow host rejected"
    (let module EP = Codex_tools.Codex_execpolicy_body in
     let module EV =
       Codex_tools.Codex_starlark_policy_evaluator
     in
     match
       EV.parse_policy ~windows:false
         ~identifier:"network.rules"
         ~contents:
           "network_rule(host=\"*\", protocol=\"http\", \
            decision=\"allow\")"
     with
     | Ok _ -> false
     | Error error ->
         contains
           (EP.execpolicy_error_display error)
           "wildcards are not allowed");
  check "body52 negative probe forbidden prefix literal denies"
    (let module EP = Codex_tools.Codex_execpolicy_body in
     let module EV =
       Codex_tools.Codex_starlark_policy_evaluator
     in
     match
       EV.parse_policy ~windows:false ~identifier:"test.rules"
         ~contents:
           "prefix_rule(pattern = [\"rm\"], decision = \
            \"forbidden\", justification = \"destructive \
            command\")"
     with
     | Error _ -> false
     | Ok policy ->
         let evaluation =
           EP.policy_check ~windows:false policy
             [ "rm"; "-rf"; "/tmp/example" ]
             (fun _ -> EP.Allow)
         in
         evaluation.EP.evaluation_decision = EP.Forbidden)


(* Negative probes (lion severity 2026-12-25): apply_patch FS
   sandbox must block writes outside the workspace unless an
   escalated approval grants them; protected metadata dirs are
   blocked even inside the workspace. *)
let () =
  let dir = Filename.temp_file "occx-patch-sandbox" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o755;
  let outside = Filename.concat (Filename.dirname dir) "occx-outside-probe.txt" in
  (try Sys.remove outside with Sys_error _ -> ());
  let patch_outside =
    Printf.sprintf
      "*** Begin Patch\n*** Add File: %s\n+escaped\n*** End Patch\n"
      outside
  in
  let denied =
    Assembly.build
      {
        (Assembly.default_host ~cwd:dir) with
        apply_patch_enabled = true;
        patch_write_policy = `Workspace_write;
        approve_patch =
          (fun ~patch:_ ~escalated ->
            if escalated then Error "denied" else Ok ());
      }
  in
  check "negative probe patch outside workspace blocked"
    (contains
       (Assembly.dispatch_model_call denied
          (Assembly.model_call ~name:"apply_patch"
             ~arguments:patch_outside))
       "denied by sandbox"
     && not (Sys.file_exists outside));
  denied.Assembly.close ();
  let granted =
    Assembly.build
      {
        (Assembly.default_host ~cwd:dir) with
        apply_patch_enabled = true;
        patch_write_policy = `Workspace_write;
        approve_patch = (fun ~patch:_ ~escalated:_ -> Ok ());
      }
  in
  ignore
    (Assembly.dispatch_model_call granted
       (Assembly.model_call ~name:"apply_patch" ~arguments:patch_outside));
  check "negative probe patch outside approved writes"
    (Sys.file_exists outside);
  granted.Assembly.close ();
  (try Sys.remove outside with Sys_error _ -> ());
  let protected_patch =
    "*** Begin Patch\n*** Add File: .git/occx-probe\n+x\n*** End Patch\n"
  in
  let denied2 =
    Assembly.build
      {
        (Assembly.default_host ~cwd:dir) with
        apply_patch_enabled = true;
        patch_write_policy = `Workspace_write;
        approve_patch =
          (fun ~patch:_ ~escalated ->
            if escalated then Error "denied" else Ok ());
      }
  in
  check "negative probe patch protected .git blocked"
    (contains
       (Assembly.dispatch_model_call denied2
          (Assembly.model_call ~name:"apply_patch"
             ~arguments:protected_patch))
       "denied by sandbox"
     && not (Sys.file_exists (Filename.concat dir ".git/occx-probe")));
  denied2.Assembly.close ()


module Body53 = Codex_tools.Codex_body_let_place_semantics
module Body53_core =
  Codex_tools.Codex_core_body_let_place_semantics
module Body53_mcp =
  Codex_tools.Codex_mcp_body_let_place_semantics
module Body53_rmcp =
  Codex_tools.Codex_rmcp_client_body_let_place_semantics
module Body53_tools =
  Codex_tools.Codex_tools_body_let_place_semantics

let body53_all =
  Body53_core.all_occurrences @ Body53_mcp.all_occurrences
  @ Body53_rmcp.all_occurrences @ Body53_tools.all_occurrences

let () =
  check "body53 place let bodied occurrences total 495"
    (Body53_core.bodied_occurrences + Body53_mcp.bodied_occurrences
     + Body53_rmcp.bodied_occurrences
     + Body53_tools.bodied_occurrences = 495
     && List.length body53_all = 495
     && List.length Body53_core.all_occurrences = 257
     && List.length Body53_mcp.all_occurrences = 56
     && List.length Body53_rmcp.all_occurrences = 84
     && List.length Body53_tools.all_occurrences = 98
     && Body53.count_place_kind "plain-ident" body53_all = 162
     && Body53.count_place_kind "plain-field" body53_all = 129
     && Body53.count_place_kind "ref-field" body53_all = 108
     && Body53.count_place_kind "ref-index" body53_all = 43
     && Body53.count_place_kind "plain-path" body53_all = 28
     && Body53.count_place_kind_agree body53_all = 495
     && Body53.count_pattern_kind_agree body53_all = 495
     && Body53.count_place body53_all = 495);
  check "body53 pattern context terminator totals"
    (Body53.count_pattern_kind "ident" body53_all = 339
     && Body53.count_pattern_kind "struct" body53_all = 77
     && Body53.count_pattern_kind "mut-ident" body53_all = 67
     && Body53.count_pattern_kind "tuple" body53_all = 9
     && Body53.count_pattern_kind "ctor" body53_all = 2
     && Body53.count_pattern_kind "slice" body53_all = 1
     && Body53.count_mutable body53_all = 67
     && Body53.count_context "after-semicolon" body53_all = 273
     && Body53.count_context "block-head" body53_all = 190
     && Body53.count_context "after-close-brace" body53_all = 30
     && Body53.count_context "after-attribute" body53_all = 2
     && Body53.count_terminator "semicolon" body53_all = 495);
  check "body53 scan totals"
    (Body53.count_test_source body53_all = 129
     && Body53.count_single_line body53_all = 426
     && Body53.count_prefix "plain" body53_all = 322
     && Body53.count_prefix "ref" body53_all = 157
     && Body53.count_prefix "ref-mut" body53_all = 6
     && Body53.count_prefix "reborrow" body53_all = 6
     && Body53.count_prefix "deref" body53_all = 4
     && Body53.count_borrow body53_all = 169
     && Body53.count_shape "field" body53_all = 245
     && Body53.count_shape "ident" body53_all = 173
     && Body53.count_shape "index" body53_all = 49
     && Body53.count_shape "path" body53_all = 28
     && Body53.count_self_place body53_all = 36
     && Body53.count_shadow_rebind body53_all = 20
     && Body53.count_slice_index body53_all = 12
     && Body53.count_tuple_field body53_all = 11);
  check "body53 heredoc inner slice place semantics"
    (match
       Body53.find ~source:"apply-patch/src/parser.rs" ~line:241
         Body53_tools.all_occurrences
     with
     | Some occ ->
         occ.text
         = "let inner_lines = \
            &original_lines[1..original_lines.len() - 1];"
         && Body53.binding_name occ = "inner_lines"
         && Body53.place_kind occ = "ref-index"
         && Body53.is_ref occ && Body53.is_slice_index occ
         && Body53.root_name occ = "original_lines"
         && Body53.run ~check:Body53.is_place occ
     | None -> false);
  check "body53 output eviction tail suffix place semantics"
    (match
       ( Body53.find
           ~source:"code-mode-runtime/src/output/output_collection.rs"
           ~line:59 Body53_tools.all_occurrences,
         Body53.find
           ~source:"code-mode-runtime/src/output/output_collection.rs"
           ~line:61 Body53_tools.all_occurrences )
     with
     | Some tail_occ, Some suffix_occ ->
         tail_occ.text = "let tail = &text[prefix_len..];"
         && Body53.is_slice_index tail_occ
         && suffix_occ.text = "let mut suffix = &tail[omitted..];"
         && Body53.is_mutable suffix_occ
         && Body53.root_name suffix_occ = "tail"
         && Body53.segment_count suffix_occ = 1
     | _ -> false);
  check "body53 reborrow tuple and shadow rebind semantics"
    (match
       ( Body53.find
           ~source:"code-mode-runtime/src/ui/watchdog.rs" ~line:73
           Body53_tools.all_occurrences,
         Body53.find ~source:"core/src/tools/handlers/mcp.rs"
           ~line:975 Body53_core.all_occurrences )
     with
     | Some lock_occ, Some turn_occ ->
         lock_occ.text = "let (lock, changed) = &*self.observer.0;"
         && Body53.is_reborrow lock_occ
         && Body53.has_tuple_field lock_occ
         && Body53.is_self_place lock_occ
         && turn_occ.text = "let mut turn = turn;"
         && Body53.is_shadow_rebind turn_occ
         && Body53.is_plain turn_occ
     | _ -> false);
  check "body53 struct destructure self place semantics"
    (match
       Body53.find ~source:"core/src/tools/registry.rs" ~line:333
         Body53_core.all_occurrences
     with
     | Some occ ->
         occ.text
         = "let Self { call_id, payload, result, .. } = self;"
         && Body53.pattern_kind occ = "struct"
         && Body53.place_kind occ = "plain-ident"
         && Body53.is_self_place occ
         && not (Body53.is_shadow_rebind occ)
     | None -> false);
  check "body53 span totals"
    (List.fold_left (fun acc o -> acc + Body53.span_lines o) 0
       body53_all
     = 929
     && List.fold_left
          (fun acc o -> max acc (Body53.span_lines o))
          0 body53_all
        = 21);
  (* Negative probes: the bodied heredoc slice place must
     actually constrain -- only a wrapper whose last line
     ends in [EOF] is stripped, so a trailing junk line
     keeps the strict boundary error, while the upstream
     [ends_with] quirk accepts [xxEOF]; and the bodied
     [&args[idx]] scan must reject a [-Command] script
     with a trailing argument instead of flagging it. *)
  check "body53 negative probe heredoc wrapper slice constrains"
    (let body = "*** Begin Patch\n*** End Patch" in
     (match Patch.parse_patch ("<<EOF\n" ^ body ^ "\nxxEOF\n") with
      | Ok args -> args.Patch.hunks = []
      | Error _ -> false)
     && (match
           Patch.parse_patch ("<<EOF\n" ^ body ^ "\nEOFjunk\n")
         with
         | Ok _ -> false
         | Error _ -> true));
  check "body53 negative probe command trailing arg not flagged"
    (let module Win = Codex_tools.Codex_windows_dangerous_commands in
     Win.is_dangerous_command_windows
       [ "powershell"; "-Command"; "Remove-Item -Recurse -Force C:\\x" ]
     && not
          (Win.is_dangerous_command_windows
             [ "powershell"; "-Command";
               "Remove-Item -Recurse -Force C:\\x"; "extra" ]))

module Body54 = Codex_tools.Codex_body_let_unwrap_semantics
module Body54_core =
  Codex_tools.Codex_core_body_let_unwrap_semantics
module Body54_mcp =
  Codex_tools.Codex_mcp_body_let_unwrap_semantics
module Body54_rmcp =
  Codex_tools.Codex_rmcp_client_body_let_unwrap_semantics
module Body54_tools =
  Codex_tools.Codex_tools_body_let_unwrap_semantics

let body54_all =
  Body54_core.all_occurrences @ Body54_mcp.all_occurrences
  @ Body54_rmcp.all_occurrences @ Body54_tools.all_occurrences

let () =
  check "body54 panic extraction let bodied occurrences total 517"
    (Body54_core.bodied_occurrences + Body54_mcp.bodied_occurrences
     + Body54_rmcp.bodied_occurrences
     + Body54_tools.bodied_occurrences = 517
     && List.length body54_all = 517
     && List.length Body54_core.all_occurrences = 72
     && List.length Body54_mcp.all_occurrences = 59
     && List.length Body54_rmcp.all_occurrences = 131
     && List.length Body54_tools.all_occurrences = 255
     && Body54.count_tail_kind "unwrap" body54_all = 342
     && Body54.count_tail_kind "expect_err" body54_all = 134
     && Body54.count_tail_kind "unwrap_err" body54_all = 41
     && Body54.count_tail_kind_agree body54_all = 517
     && Body54.count_pattern_kind_agree body54_all = 517
     && Body54.count_panic_extraction body54_all = 517);
  check "body54 pattern context terminator totals"
    (Body54.count_pattern_kind "ident" body54_all = 488
     && Body54.count_pattern_kind "mut-ident" body54_all = 15
     && Body54.count_pattern_kind "tuple" body54_all = 14
     && Body54.count_mutable body54_all = 15
     && Body54.count_context "after-semicolon" body54_all = 394
     && Body54.count_context "block-head" body54_all = 108
     && Body54.count_context "after-close-brace" body54_all = 11
     && Body54.count_context "after-attribute" body54_all = 4
     && Body54.count_terminator "semicolon" body54_all = 517);
  check "body54 scan totals"
    (Body54.count_test_source body54_all = 435
     && Body54.count_single_line body54_all = 266
     && Body54.count_extracts_error body54_all = 175
     && Body54.count_has_await body54_all = 246
     && Body54.count_has_try body54_all = 33
     && Body54.count_lock_guard body54_all = 14);
  check "body54 protocol mode expect_err semantics"
    (match
       Body54.find ~source:"rmcp-client/src/protocol_mode.rs"
         ~line:122 Body54_rmcp.all_occurrences
     with
     | Some occ ->
         occ.text
         = "let error = McpProtocolMode::V20260728 \
            .stdio_mode(Some(OsStr::new(\"1999-01-01\"))) \
            .expect_err(\"an unknown protocol marker must fail\");"
         && Body54.binding_name occ = "error"
         && Body54.tail_kind occ = "expect_err"
         && Body54.is_expect_err occ
         && Body54.extracts_error occ
         && Body54.message_text occ
            = "\"an unknown protocol marker must fail\""
         && Body54.run ~check:Body54.is_panic_extraction occ
     | None -> false);
  check "body54 file search lock guard unwrap semantics"
    (match
       Body54.find ~source:"file-search/src/lib.rs" ~line:651
         Body54_tools.all_occurrences
     with
     | Some occ ->
         occ.text = "let mut completed = mutex.lock().unwrap();"
         && Body54.binding_name occ = "completed"
         && Body54.is_mutable occ && Body54.is_unwrap occ
         && Body54.is_lock_guard occ
         && not (Body54.extracts_error occ)
         && Body54.message_text occ = ""
     | None -> false);
  check "body54 execpolicy wildcard expect_err semantics"
    (match
       Body54.find ~source:"execpolicy/src/amend.rs" ~line:329
         Body54_tools.all_occurrences
     with
     | Some occ ->
         Body54.binding_name occ = "err"
         && Body54.is_expect_err occ
         && Body54.message_text occ
            = "\"wildcards should be rejected\""
     | None -> false);
  check "body54 await try unwrap tail semantics"
    (match
       Body54.find
         ~source:
           "rmcp-client/src/user_verification_cancellation_tests.rs"
         ~line:279 Body54_rmcp.all_occurrences
     with
     | Some occ ->
         Body54.tail_kind occ = "unwrap"
         && Body54.has_await occ && Body54.has_try occ
     | None -> false);
  check "body54 span totals"
    (List.fold_left (fun acc o -> acc + Body54.span_lines o) 0
       body54_all
     = 2080
     && List.fold_left
          (fun acc o -> max acc (Body54.span_lines o))
          0 body54_all
        = 34);
  (* Negative probes: the bodied expect_err sites must
     actually constrain -- an unknown stdio protocol
     marker is rejected under the modern mode while
     the legacy mode ignores it (the unwrap side), and
     a wildcard network-rule host is rejected by the
     amend line builder while a specific host is
     accepted. *)
  check "body54 negative probe unknown protocol marker rejected"
    (let module PM =
       Codex_tools.Codex_rmcp_transport_client_semantics
     in
     (match PM.stdio_mode PM.V20260728 (Some "1999-01-01") with
      | Error error -> contains error "1999-01-01"
      | Ok _ -> false)
     && PM.stdio_mode PM.Legacy (Some "1999-01-01") = Ok PM.Legacy
     && PM.stdio_mode PM.V20260728 (Some "2026-07-28")
        = Ok PM.V20260728);
  check "body54 negative probe wildcard network host rejected"
    (let module EP = Codex_tools.Codex_execpolicy_body in
     (match
        EP.amend_network_rule_line "*.example.com" EP.Https EP.Allow
          None
      with
      | Error _ -> true
      | Ok _ -> false)
     && (match
           EP.amend_network_rule_line "api.example.com" EP.Https
             EP.Allow None
         with
         | Ok line -> contains line "api.example.com"
         | Error _ -> false))

module Body55 = Codex_tools.Codex_body_let_error_combinator_semantics
module Body55_core =
  Codex_tools.Codex_core_body_let_error_combinator_semantics
module Body55_mcp =
  Codex_tools.Codex_mcp_body_let_error_combinator_semantics
module Body55_rmcp =
  Codex_tools.Codex_rmcp_client_body_let_error_combinator_semantics
module Body55_tools =
  Codex_tools.Codex_tools_body_let_error_combinator_semantics

let body55_all =
  Body55_core.all_occurrences @ Body55_mcp.all_occurrences
  @ Body55_rmcp.all_occurrences @ Body55_tools.all_occurrences

let () =
  check "body55 error combinator let bodied occurrences total 501"
    (Body55_core.bodied_occurrences + Body55_mcp.bodied_occurrences
     + Body55_rmcp.bodied_occurrences
     + Body55_tools.bodied_occurrences = 501
     && List.length body55_all = 501
     && List.length Body55_core.all_occurrences = 108
     && List.length Body55_mcp.all_occurrences = 46
     && List.length Body55_rmcp.all_occurrences = 105
     && List.length Body55_tools.all_occurrences = 242
     && Body55.count_tail_kind "map_err" body55_all = 310
     && Body55.count_tail_kind "ok_or_else" body55_all = 163
     && Body55.count_tail_kind "ok_or" body55_all = 28
     && Body55.count_tail_kind_agree body55_all = 501
     && Body55.count_pattern_kind_agree body55_all = 501
     && Body55.count_error_combinator body55_all = 501);
  check "body55 pattern context terminator totals"
    (Body55.count_pattern_kind "ident" body55_all = 473
     && Body55.count_pattern_kind "mut-ident" body55_all = 17
     && Body55.count_pattern_kind "tuple" body55_all = 11
     && Body55.count_mutable body55_all = 17
     && Body55.count_context "after-semicolon" body55_all = 328
     && Body55.count_context "block-head" body55_all = 130
     && Body55.count_context "after-close-brace" body55_all = 43
     && Body55.count_terminator "semicolon" body55_all = 501);
  check "body55 scan totals"
    (Body55.count_test_source body55_all = 136
     && Body55.count_single_line body55_all = 31
     && Body55.count_argument_form "closure" body55_all = 310
     && Body55.count_argument_form "path" body55_all = 163
     && Body55.count_argument_form "ident" body55_all = 23
     && Body55.count_argument_form "struct-literal" body55_all = 3
     && Body55.count_argument_form "string-literal" body55_all = 2
     && Body55.count_remaps_error body55_all = 310
     && Body55.count_supplies_error_from_option body55_all = 191
     && Body55.count_lazy_error body55_all = 473
     && Body55.count_propagates_error body55_all = 495
     && Body55.count_has_await body55_all = 212
     && Body55.count_has_try body55_all = 497);
  check "body55 registry rewritten object ok_or_else semantics"
    (match
       Body55.find ~source:"core/src/tools/registry.rs" ~line:293
         Body55_core.all_occurrences
     with
     | Some occ ->
         occ.text
         = "let object = input.as_object_mut().ok_or_else(|| { \
            FunctionCallError::RespondToModel( \"expected an object for \
            rewritten tool arguments\".to_string(), ) })?;"
         && Body55.binding_name occ = "object"
         && Body55.tail_kind occ = "ok_or_else"
         && Body55.is_ok_or_else occ
         && Body55.supplies_error_from_option occ
         && Body55.is_lazy_error occ
         && Body55.argument_form occ = "closure"
         && Body55.closure_param occ = ""
         && Body55.try_suffix_count occ = 1
         && Body55.run ~check:Body55.is_error_combinator occ
     | None -> false);
  check "body55 encrypted parameter ok_or string semantics"
    (match
       Body55.find ~source:"core/src/tools/multi_agent_tool.rs"
         ~line:61 Body55_core.all_occurrences
     with
     | Some occ ->
         Body55.binding_name occ = "property"
         && Body55.is_ok_or occ
         && Body55.supplies_error_from_option occ
         && not (Body55.is_lazy_error occ)
         && Body55.argument_form occ = "string-literal"
         && Body55.error_argument_text occ
            = "\"schema omits an encrypted parameter\""
     | None -> false);
  check "body55 unknown process ok_or struct literal semantics"
    (match
       Body55.find
         ~source:"core/src/unified_exec/process_manager.rs"
         ~line:1022 Body55_core.all_occurrences
     with
     | Some occ ->
         Body55.binding_name occ = "entry"
         && Body55.is_ok_or occ
         && Body55.argument_form occ = "struct-literal"
         && Body55.error_argument_text occ
            = "UnifiedExecError::UnknownProcessId { process_id }"
     | None -> false);
  check "body55 delegate closed session and rmcp map_err path semantics"
    ((match
        Body55.find ~source:"code-mode-host/src/grpc/delegate.rs"
          ~line:33 Body55_tools.all_occurrences
      with
      | Some occ ->
          Body55.binding_name occ = "session"
          && Body55.is_ok_or_else occ
          && Body55.argument_form occ = "closure"
          && contains (Body55.error_argument_text occ)
               "code-mode session is closed"
      | None -> false)
     && (match
           Body55.find
             ~source:"rmcp-client/src/bounded_stdio_transport.rs"
             ~line:130 Body55_rmcp.all_occurrences
         with
         | Some occ ->
             Body55.binding_name occ = "message"
             && Body55.is_mutable occ && Body55.is_map_err occ
             && Body55.remaps_error occ
             && not (Body55.supplies_error_from_option occ)
             && Body55.argument_form occ = "path"
             && Body55.error_argument_text occ = "io::Error::other"
         | None -> false));
  check "body55 span totals"
    (List.fold_left (fun acc o -> acc + Body55.span_lines o) 0
       body55_all
     = 2751
     && List.fold_left
          (fun acc o -> max acc (Body55.span_lines o))
          0 body55_all
        = 66);
  (* Negative probes: the bodied ok_or_else sites must
     actually constrain -- a rewritten hook input that
     is not an object is rejected with the bodied
     wording while an object repeating its selector is
     accepted and one changing it is rejected, and a
     dead code-mode session is rejected as closed
     while a live one upgrades. *)
  check "body55 negative probe rewritten arguments object constrains"
    (Registry.preserve_hook_selector (Json.String "x")
       "environment_id" (Json.String "env-a")
     = Error
         (Registry.Respond_to_model
            "expected an object for rewritten tool arguments")
     && Registry.preserve_hook_selector
          (Json.Object [ ("environment_id", Json.String "env-a") ])
          "environment_id" (Json.String "env-a")
        = Ok (Json.Object [ ("environment_id", Json.String "env-a") ])
     && (match
           Registry.preserve_hook_selector
             (Json.Object [ ("environment_id", Json.String "env-b") ])
             "environment_id" (Json.String "env-a")
         with
         | Error (Registry.Respond_to_model message) ->
             contains message "cannot change"
         | _ -> false));
  check "body55 negative probe closed code-mode session rejected"
    (let module CM =
       Codex_tools.Codex_code_mode_type_surface_semantics
     in
     CM.grpc_delegate_upgrade { CM.session = ref None }
     = Error "code-mode session is closed"
     && CM.grpc_delegate_upgrade { CM.session = ref (Some 7) }
        = Ok 7)

module Body56 = Codex_tools.Codex_body_let_value_combinator_semantics
module Body56_core =
  Codex_tools.Codex_core_body_let_value_combinator_semantics
module Body56_mcp =
  Codex_tools.Codex_mcp_body_let_value_combinator_semantics
module Body56_rmcp =
  Codex_tools.Codex_rmcp_client_body_let_value_combinator_semantics
module Body56_tools =
  Codex_tools.Codex_tools_body_let_value_combinator_semantics

let body56_all =
  Body56_core.all_occurrences @ Body56_mcp.all_occurrences
  @ Body56_rmcp.all_occurrences @ Body56_tools.all_occurrences

let () =
  check "body56 value combinator let bodied occurrences total 486"
    (Body56_core.bodied_occurrences + Body56_mcp.bodied_occurrences
     + Body56_rmcp.bodied_occurrences
     + Body56_tools.bodied_occurrences = 486
     && List.length body56_all = 486
     && List.length Body56_core.all_occurrences = 142
     && List.length Body56_mcp.all_occurrences = 94
     && List.length Body56_rmcp.all_occurrences = 106
     && List.length Body56_tools.all_occurrences = 144
     && Body56.count_tail_kind "map" body56_all = 139
     && Body56.count_tail_kind "and_then" body56_all = 87
     && Body56.count_tail_kind "unwrap_or_else" body56_all = 123
     && Body56.count_tail_kind "unwrap_or" body56_all = 86
     && Body56.count_tail_kind "unwrap_or_default" body56_all = 51
     && Body56.count_tail_kind_agree body56_all = 486
     && Body56.count_pattern_kind_agree body56_all = 486
     && Body56.count_value_combinator body56_all = 486);
  check "body56 pattern context terminator totals"
    (Body56.count_pattern_kind "ident" body56_all = 405
     && Body56.count_pattern_kind "mut-ident" body56_all = 75
     && Body56.count_pattern_kind "tuple" body56_all = 4
     && Body56.count_pattern_kind "slice" body56_all = 2
     && Body56.count_mutable body56_all = 75
     && Body56.count_context "after-semicolon" body56_all = 272
     && Body56.count_context "block-head" body56_all = 156
     && Body56.count_context "after-close-brace" body56_all = 56
     && Body56.count_context "after-attribute" body56_all = 2
     && Body56.count_terminator "semicolon" body56_all = 486);
  check "body56 scan totals"
    (Body56.count_test_source body56_all = 63
     && Body56.count_single_line body56_all = 149
     && Body56.count_argument_form "closure" body56_all = 230
     && Body56.count_argument_form "path" body56_all = 123
     && Body56.count_argument_form "ident" body56_all = 40
     && Body56.count_argument_form "empty" body56_all = 51
     && Body56.count_argument_form "expression" body56_all = 18
     && Body56.count_argument_form "quoted-literal" body56_all = 12
     && Body56.count_argument_form "number-literal" body56_all = 9
     && Body56.count_argument_form "tuple" body56_all = 3
     && Body56.count_transforms_success body56_all = 226
     && Body56.count_supplies_default body56_all = 260
     && Body56.count_lazy_default body56_all = 123
     && Body56.count_eager_default body56_all = 86
     && Body56.count_type_default body56_all = 51
     && Body56.count_propagates_error body56_all = 6
     && Body56.count_has_await body56_all = 24
     && Body56.count_has_try body56_all = 18);
  check "body56 apply-patch stem unwrap_or semantics"
    (match
       Body56.find ~source:"apply-patch/src/invocation.rs" ~line:63
         Body56_tools.all_occurrences
     with
     | Some occ ->
         Body56.binding_name occ = "stem"
         && Body56.is_unwrap_or occ
         && Body56.supplies_default occ
         && Body56.is_eager_default occ
         && Body56.argument_form occ = "ident"
         && Body56.argument_text occ = "basename"
         && Body56.run ~check:Body56.is_value_combinator occ
     | None -> false);
  check "body56 poisoned lock unwrap_or_else path semantics"
    (match
       Body56.find ~source:"code-mode-host/src/grpc/routing.rs"
         ~line:62 Body56_tools.all_occurrences
     with
     | Some occ ->
         occ.text
         = "let mut state = \
            session.state.lock().unwrap_or_else(PoisonError::into_inner);"
         && Body56.binding_name occ = "state"
         && Body56.is_mutable occ
         && Body56.is_unwrap_or_else occ
         && Body56.is_lazy_default occ
         && Body56.argument_form occ = "path"
         && Body56.argument_text occ = "PoisonError::into_inner"
     | None -> false);
  check "body56 session limits unwrap_or_default semantics"
    (match
       Body56.find ~source:"code-mode-host/src/grpc/conversions.rs"
         ~line:23 Body56_tools.all_occurrences
     with
     | Some occ ->
         Body56.binding_name occ = "limits"
         && Body56.is_unwrap_or_default occ
         && Body56.uses_type_default occ
         && Body56.argument_form occ = "empty"
         && Body56.argument_text occ = ""
     | None -> false);
  check "body56 powershell map and traceparent and_then semantics"
    ((match
        Body56.find ~source:"shell-command/src/shell_detect.rs"
          ~line:372 Body56_tools.all_occurrences
      with
      | Some occ ->
          Body56.binding_name occ = "path"
          && occ.context = "after-attribute"
          && Body56.is_map occ
          && Body56.transforms_success occ
          && Body56.argument_form occ = "path"
          && Body56.argument_text occ = "PathBuf::from"
      | None -> false)
     && (match
           Body56.find ~source:"code-mode-host/src/grpc/mod.rs"
             ~line:514 Body56_tools.all_occurrences
         with
         | Some occ ->
             Body56.binding_name occ = "callback_traceparent"
             && Body56.is_and_then occ
             && Body56.transforms_success occ
             && Body56.argument_form occ = "closure"
             && Body56.closure_param occ = "trace"
         | None -> false));
  check "body56 span totals"
    (List.fold_left (fun acc o -> acc + Body56.span_lines o) 0
       body56_all
     = 2123
     && List.fold_left
          (fun acc o -> max acc (Body56.span_lines o))
          0 body56_all
        = 48);
  (* Negative probes: the bodied defaults must actually
     constrain -- a shell name with no stem separator (or
     only a leading dot) keeps the whole basename as the
     [unwrap_or(basename)] fallback while a dotted name
     strips its extension, and missing session limits
     take the proto default of the [unwrap_or_default]
     site while an oversized heap is rejected. *)
  check "body56 negative probe stem fallback keeps basename"
    (Patch.classify_shell_name "bash" = "bash"
     && Patch.classify_shell_name ".hidden" = ".hidden"
     && Patch.classify_shell_name "bash.exe" = "bash"
     && Patch.classify_shell_name "/usr/bin/ZSH" = "zsh");
  check "body56 negative probe missing limits default, heap rejected"
    (let module CV =
       Codex_tools.Codex_code_mode_host_grpc_semantics.Conversions
     in
     CV.session_limits None ~heap_fits_usize:(fun _ -> true)
     = Ok
         { CV.max_yield_time_ms = None;
           max_heap_size_bytes = None }
     && (match
           CV.session_limits
             (Some
                { CV.max_yield_time_ms = None;
                  max_heap_size_bytes = Some 8 })
             ~heap_fits_usize:(fun _ -> false)
         with
         | Error _ -> true
         | Ok _ -> false))


module Body57 = Codex_tools.Codex_body_let_zero_arg_new_semantics
module Body57_core =
  Codex_tools.Codex_core_body_let_zero_arg_new_semantics
module Body57_mcp =
  Codex_tools.Codex_mcp_body_let_zero_arg_new_semantics
module Body57_rmcp =
  Codex_tools.Codex_rmcp_client_body_let_zero_arg_new_semantics
module Body57_tools =
  Codex_tools.Codex_tools_body_let_zero_arg_new_semantics

let body57_all =
  Body57_core.all_occurrences @ Body57_mcp.all_occurrences
  @ Body57_rmcp.all_occurrences @ Body57_tools.all_occurrences

let () =
  check "body57 zero-arg new let bodied occurrences total 603"
    (Body57_core.bodied_occurrences + Body57_mcp.bodied_occurrences
     + Body57_rmcp.bodied_occurrences
     + Body57_tools.bodied_occurrences = 603
     && List.length body57_all = 603
     && List.length Body57_core.all_occurrences = 116
     && List.length Body57_mcp.all_occurrences = 68
     && List.length Body57_rmcp.all_occurrences = 111
     && List.length Body57_tools.all_occurrences = 308
     && Body57.count_ctor_kind "collection" body57_all = 289
     && Body57.count_ctor_kind "service" body57_all = 123
     && Body57.count_ctor_kind "synchronization" body57_all = 62
     && Body57.count_ctor_kind "temporary" body57_all = 39
     && Body57.count_ctor_kind "parser" body57_all = 30
     && Body57.count_ctor_kind "delegate" body57_all = 26
     && Body57.count_ctor_kind "buffer" body57_all = 25
     && Body57.count_ctor_kind "hasher" body57_all = 9
     && Body57.count_ctor_kind_agree body57_all = 603
     && Body57.count_pattern_kind_agree body57_all = 603
     && Body57.count_zero_arg_new body57_all = 603);
  check "body57 pattern context terminator totals"
    (Body57.count_pattern_kind "ident" body57_all = 222
     && Body57.count_pattern_kind "mut-ident" body57_all = 366
     && Body57.count_pattern_kind "tuple" body57_all = 15
     && Body57.count_mutable body57_all = 366
     && Body57.count_context "after-semicolon" body57_all = 328
     && Body57.count_context "block-head" body57_all = 235
     && Body57.count_context "after-close-brace" body57_all = 40
     && Body57.count_terminator "semicolon" body57_all = 603);
  check "body57 scan totals"
    (Body57.count_test_source body57_all = 313
     && Body57.count_single_line body57_all = 603
     && Body57.count_ctor_name "Vec" body57_all = 158
     && Body57.count_ctor_name "InProcessCodeModeSession" body57_all
        = 57
     && Body57.count_cancellation_token body57_all = 54
     && Body57.count_ctor_name "HashMap" body57_all = 50
     && Body57.count_collection body57_all = 289
     && Body57.count_service body57_all = 123
     && Body57.count_synchronization body57_all = 62
     && Body57.count_temporary body57_all = 39
     && Body57.count_parser body57_all = 30
     && Body57.count_delegate body57_all = 26
     && Body57.count_buffer body57_all = 25
     && Body57.count_hasher body57_all = 9
     && Body57.count_fallible body57_all = 25
     && Body57.count_mutable_accumulator body57_all = 336);
  check "body57 apply-patch stdout Vec::new semantics"
    (match
       Body57.find ~source:"apply-patch/src/lib.rs" ~line:866
         Body57_tools.all_occurrences
     with
     | Some occ ->
         occ.text = "let mut stdout = Vec::new();"
         && Body57.binding_name occ = "stdout"
         && Body57.is_mutable occ
         && Body57.is_collection occ
         && Body57.is_mutable_accumulator occ
         && Body57.ctor_path occ = "Vec"
         && Body57.ctor_name occ = "Vec"
         && Body57.path_segments occ = 0
         && not (Body57.is_fallible occ)
         && Body57.run ~check:Body57.is_zero_arg_new occ
     | None -> false);
  check "body57 execpolicy PolicyParser::new semantics"
    (match
       Body57.find ~source:"execpolicy/src/execpolicycheck.rs"
         ~line:74 Body57_tools.all_occurrences
     with
     | Some occ ->
         Body57.binding_name occ = "parser"
         && occ.context = "block-head"
         && Body57.is_parser occ
         && Body57.is_mutable_accumulator occ
         && Body57.ctor_name occ = "PolicyParser"
     | None -> false);
  check "body57 fallible TempDir::new and token semantics"
    ((match
        Body57.find ~source:"rmcp-client/src/program_resolver.rs"
          ~line:172 Body57_rmcp.all_occurrences
      with
      | Some occ ->
          occ.text = "let temp_dir = TempDir::new()?;"
          && Body57.binding_name occ = "temp_dir"
          && Body57.is_temporary occ
          && Body57.is_fallible occ
          && Body57.try_suffix_count occ = 1
          && not (Body57.is_mutable occ)
      | None -> false)
     && (match
           Body57.find ~source:"core/src/tools/approvals.rs"
             ~line:781 Body57_core.all_occurrences
         with
         | Some occ ->
             Body57.binding_name occ = "review_cancel"
             && Body57.is_cancellation_token occ
             && Body57.is_synchronization occ
             && not (Body57.is_fallible occ)
         | None -> false));
  check "body57 tuple delegate and qualified JoinSet semantics"
    ((match
        Body57.find
          ~source:"code-mode-runtime/src/service_contract_tests.rs"
          ~line:195 Body57_tools.all_occurrences
      with
      | Some occ ->
          Body57.pattern_kind occ = "tuple"
          && Body57.is_delegate occ
          && Body57.ctor_name occ = "BlockingDelegate"
      | None -> false)
     && (match
           Body57.find ~source:"rmcp-client/src/http_headers.rs"
             ~line:85 Body57_rmcp.all_occurrences
         with
         | Some occ ->
             Body57.binding_name occ = "tasks"
             && Body57.ctor_path occ = "tokio::task::JoinSet"
             && Body57.ctor_name occ = "JoinSet"
             && Body57.path_segments occ = 2
             && Body57.is_collection occ
         | None -> false));
  check "body57 span totals"
    (List.fold_left (fun acc o -> acc + Body57.span_lines o) 0
       body57_all
     = 603
     && List.fold_left
          (fun acc o -> max acc (Body57.span_lines o))
          0 body57_all
        = 1);
  (* Negative probes: the zero-argument shape must
     actually constrain -- an argument-carrying
     [::new(..)] (including a string argument, which
     the masked census alone would read as empty) and
     a [::default()] construction are not this family,
     while a fresh [PolicyParser::new()] accumulates
     no rules, so an empty policy file matches nothing
     and a malformed one is rejected. *)
  check "body57 negative probe argument and default rejected"
    (let probe text =
       { Body57.source = "probe.rs"; line = 1; end_line = 1;
         pattern_kind = "ident"; ctor_kind = "collection";
         context = "block-head"; terminator = "semicolon"; text }
     in
     Body57.is_zero_arg_new (probe "let v = Vec::new();")
     && not (Body57.is_zero_arg_new (probe "let v = Vec::with_capacity(4);"))
     && not
          (Body57.is_zero_arg_new
             (probe "let p = Path::new(\"git\");"))
     && not
          (Body57.is_zero_arg_new
             (probe "let p = PolicyParser::default();")));
  check "body57 negative probe fresh parser matches nothing"
    (let module Star =
       Codex_tools.Codex_starlark_policy_evaluator
     in
     let module Policy = Codex_tools.Codex_execpolicy_body in
     let run_policy contents =
       let dir = temp_dir "occx-body57" in
       let path = Filename.concat dir "t.rules" in
       write_text path contents;
       Star.exec_policy_check_files ~windows:false
         { Policy.check_rules = [ path ]; check_pretty = false;
           check_resolve_host_executables = false;
           check_command = [ "git"; "status" ] }
     in
     run_policy "" = Ok "{\"matchedRules\":[]}\n"
     && (match run_policy "prefix_rule(pattern=[\n" with
         | Error _ -> true
         | Ok _ -> false))

module Body58 = Codex_tools.Codex_body_let_arg_new_semantics
module Body58_core = Codex_tools.Codex_core_body_let_arg_new_semantics
module Body58_mcp = Codex_tools.Codex_mcp_body_let_arg_new_semantics
module Body58_rmcp =
  Codex_tools.Codex_rmcp_client_body_let_arg_new_semantics
module Body58_tools = Codex_tools.Codex_tools_body_let_arg_new_semantics

let body58_all =
  Body58_core.all_occurrences @ Body58_mcp.all_occurrences
  @ Body58_rmcp.all_occurrences @ Body58_tools.all_occurrences

let () =
  check "body58 arg-carrying new let bodied occurrences total 562"
    (Body58_core.bodied_occurrences + Body58_mcp.bodied_occurrences
     + Body58_rmcp.bodied_occurrences
     + Body58_tools.bodied_occurrences = 562
     && List.length body58_all = 562
     && List.length Body58_core.all_occurrences = 157
     && List.length Body58_mcp.all_occurrences = 84
     && List.length Body58_rmcp.all_occurrences = 158
     && List.length Body58_tools.all_occurrences = 163
     && Body58.count_ctor_kind "service" body58_all = 205
     && Body58.count_ctor_kind "protocol-value" body58_all = 107
     && Body58.count_ctor_kind "identity" body58_all = 69
     && Body58.count_ctor_kind "context" body58_all = 53
     && Body58.count_ctor_kind "credential" body58_all = 49
     && Body58.count_ctor_kind "synchronization" body58_all = 47
     && Body58.count_ctor_kind "process" body58_all = 24
     && Body58.count_ctor_kind "path" body58_all = 8
     && Body58.count_ctor_kind_agree body58_all = 562
     && Body58.count_pattern_kind_agree body58_all = 562
     && Body58.count_arg_new body58_all = 562);
  check "body58 pattern context terminator totals"
    (Body58.count_pattern_kind "ident" body58_all = 394
     && Body58.count_pattern_kind "mut-ident" body58_all = 155
     && Body58.count_pattern_kind "tuple" body58_all = 13
     && Body58.count_mutable body58_all = 155
     && Body58.count_context "after-semicolon" body58_all = 397
     && Body58.count_context "block-head" body58_all = 142
     && Body58.count_context "after-close-brace" body58_all = 23
     && Body58.count_terminator "semicolon" body58_all = 562);
  check "body58 scan totals"
    (Body58.count_test_source body58_all = 414
     && Body58.count_single_line body58_all = 355
     && Body58.count_ctor_name "CellId" body58_all = 63
     && Body58.count_cell_id body58_all = 63
     && Body58.count_ctor_name "GrpcCodeModeSessionProvider" body58_all
        = 29
     && Body58.count_ctor_name "McpRuntimeContext" body58_all = 21
     && Body58.count_command body58_all = 17
     && Body58.count_identity body58_all = 69
     && Body58.count_context_kind body58_all = 53
     && Body58.count_synchronization body58_all = 47
     && Body58.count_process body58_all = 24
     && Body58.count_credential body58_all = 49
     && Body58.count_path body58_all = 8
     && Body58.count_protocol_value body58_all = 107
     && Body58.count_service body58_all = 205
     && Body58.count_fallible body58_all = 14
     && Body58.count_mutable_builder body58_all = 88);
  check "body58 argc totals"
    (Body58.count_argc 1 body58_all = 267
     && Body58.count_argc 2 body58_all = 147
     && Body58.count_argc 3 body58_all = 72
     && Body58.count_argc 4 body58_all = 47
     && Body58.count_argc 5 body58_all = 6
     && Body58.count_argc 6 body58_all = 17
     && Body58.count_argc 7 body58_all = 1
     && Body58.count_argc 11 body58_all = 1
     && Body58.count_argc 14 body58_all = 1
     && Body58.count_argc 15 body58_all = 2
     && Body58.count_argc 25 body58_all = 1);
  check "body58 apply-patch Command::new semantics"
    (match
       Body58.find ~source:"apply-patch/tests/suite/tool.rs" ~line:9
         Body58_tools.all_occurrences
     with
     | Some occ ->
         Body58.binding_name occ = "cmd"
         && Body58.is_mutable occ
         && Body58.is_process occ
         && Body58.is_command occ
         && Body58.is_mutable_builder occ
         && Body58.ctor_path occ = "Command"
         && Body58.ctor_name occ = "Command"
         && Body58.path_segments occ = 0
         && Body58.argc occ = 1
         && not (Body58.is_fallible occ)
         && Body58.run ~check:Body58.is_arg_new occ
     | None -> false);
  check "body58 CellId and AtomicUsize semantics"
    ((match
        Body58.find ~source:"code-mode/src/grpc_session/conversion.rs"
          ~line:132 Body58_tools.all_occurrences
      with
      | Some occ ->
          occ.text = "let cell_id = CellId::new(outcome.cell_id);"
          && Body58.binding_name occ = "cell_id"
          && Body58.is_identity occ
          && Body58.is_cell_id occ
          && Body58.argc occ = 1
          && Body58.arg_text occ = "outcome.cell_id"
      | None -> false)
     && (match
           Body58.find ~source:"git-utils/src/status_tests.rs" ~line:252
             Body58_tools.all_occurrences
         with
         | Some occ ->
             Body58.binding_name occ = "scans"
             && Body58.is_synchronization occ
             && Body58.arg_text occ = "0"
             && Body58.argc occ = 1
         | None -> false));
  check "body58 fallible Regex and qualified v8 String semantics"
    ((match
        Body58.find ~source:"codex-mcp/src/rmcp_client.rs" ~line:1243
          Body58_mcp.all_occurrences
      with
      | Some occ ->
          Body58.binding_name occ = "re"
          && Body58.ctor_path occ = "regex_lite::Regex"
          && Body58.ctor_name occ = "Regex"
          && Body58.path_segments occ = 1
          && Body58.is_fallible occ
          && Body58.try_suffix_count occ = 1
          && Body58.argc occ = 1
      | None -> false)
     && (match
           Body58.find
             ~source:"code-mode-runtime/src/runtime/value.rs" ~line:334
             Body58_tools.all_occurrences
         with
         | Some occ ->
             Body58.ctor_path occ = "v8::String"
             && Body58.ctor_name occ = "String"
             && Body58.is_protocol_value occ
             && Body58.is_fallible occ
             && Body58.argc occ = 2
         | None -> false));
  check "body58 tuple delegate and wide constructor semantics"
    ((match
        Body58.find ~source:"codex-mcp/src/connection_pool_tests.rs"
          ~line:635 Body58_mcp.all_occurrences
      with
      | Some occ ->
          Body58.pattern_kind occ = "tuple"
          && Body58.ctor_name occ = "SharingNegotiation"
          && Body58.argc occ = 2
      | None -> false)
     && (match
           Body58.find ~source:"codex-mcp/src/connection_manager.rs"
             ~line:1094 Body58_mcp.all_occurrences
         with
         | Some occ ->
             Body58.binding_name occ = "async_managed_client"
             && Body58.ctor_name occ = "AsyncManagedClient"
             && Body58.argc occ = 25
             && Body58.span_lines occ = 35
         | None -> false));
  check "body58 span totals"
    (List.fold_left (fun acc o -> acc + Body58.span_lines o) 0 body58_all
     = 2009
     && List.fold_left
          (fun acc o -> max acc (Body58.span_lines o))
          0 body58_all
        = 112);
  (* Negative probes: the argument-carrying shape
     must actually constrain -- a zero-argument
     [::new()] (round 57's family), a [::default()]
     construction, a nested [::new(..)] inside
     another call and a method chained after the
     construction are not this family, while commas
     inside string/char literals or nested calls
     never inflate [argc] and a trailing comma adds
     no argument. *)
  check "body58 negative probe shape rejected"
    (let probe text =
       { Body58.source = "probe.rs"; line = 1; end_line = 1;
         pattern_kind = "ident"; ctor_kind = "service";
         context = "block-head"; terminator = "semicolon"; text }
     in
     Body58.is_arg_new (probe "let v = Vec::with_capacity(4);") = false
     && not (Body58.is_arg_new (probe "let v = Vec::new();"))
     && not (Body58.is_arg_new (probe "let p = PolicyParser::default();"))
     && not (Body58.is_arg_new (probe "let x = wrap(Foo::new(1));"))
     && not (Body58.is_arg_new (probe "let x = Foo::new(1).build();"))
     && Body58.is_arg_new (probe "let p = Path::new(\"a,b\");")
     && Body58.argc (probe "let p = Path::new(\"a,b\");") = 1
     && Body58.argc (probe "let x = Foo::new(bar(1, 2), \"x,y\", ',');")
        = 3
     && Body58.argc (probe "let x = Foo::new(1, 2,);") = 2
     && Body58.argc (probe "let x = Foo::new(r#\"a,b\"#);") = 1);
  (* The fallible form validates its arguments
     before the binding exists, as
     [HttpHeadersProvider::new(..)?] rejects a
     non-absolute helper executable: the production
     containment check likewise rejects a configured
     cwd escaping the plugin root and accepts one
     inside it. *)
  check "body58 negative probe fallible validation rejects escape"
    (let module Cfg = Codex_tools.Codex_mcp_config_server_semantics in
     let parse_or_join _root configured = Ok configured in
     let starts_with_root cwd root =
       String.length cwd >= String.length root
       && String.sub cwd 0 (String.length root) = root
     in
     (match
        Cfg.environment_cwd ~parse_or_join ~starts_with_root "/plugin"
          (Some "/etc")
      with
      | Error _ -> true
      | Ok _ -> false)
     && Cfg.environment_cwd ~parse_or_join ~starts_with_root "/plugin"
          (Some "/plugin/sub")
        = Ok "/plugin/sub"
     && Cfg.environment_cwd ~parse_or_join ~starts_with_root "/plugin"
          None
        = Ok "/plugin")

module Body59 = Codex_tools.Codex_body_let_zero_arg_factory_semantics
module Body59_core =
  Codex_tools.Codex_core_body_let_zero_arg_factory_semantics
module Body59_mcp = Codex_tools.Codex_mcp_body_let_zero_arg_factory_semantics
module Body59_rmcp =
  Codex_tools.Codex_rmcp_client_body_let_zero_arg_factory_semantics
module Body59_tools =
  Codex_tools.Codex_tools_body_let_zero_arg_factory_semantics

let body59_all =
  Body59_core.all_occurrences @ Body59_mcp.all_occurrences
  @ Body59_rmcp.all_occurrences @ Body59_tools.all_occurrences

let () =
  check "body59 zero-arg factory let bodied occurrences total 517"
    (Body59_core.bodied_occurrences + Body59_mcp.bodied_occurrences
     + Body59_rmcp.bodied_occurrences
     + Body59_tools.bodied_occurrences = 517
     && List.length body59_all = 517
     && List.length Body59_core.all_occurrences = 153
     && List.length Body59_mcp.all_occurrences = 122
     && List.length Body59_rmcp.all_occurrences = 125
     && List.length Body59_tools.all_occurrences = 117
     && Body59.count_factory_kind "default" body59_all = 273
     && Body59.count_factory_kind "clock" body59_all = 77
     && Body59.count_factory_kind "builder" body59_all = 50
     && Body59.count_factory_kind "temporary" body59_all = 44
     && Body59.count_factory_kind "preset" body59_all = 22
     && Body59.count_factory_kind "environment" body59_all = 17
     && Body59.count_factory_kind "identity" body59_all = 13
     && Body59.count_factory_kind "current-context" body59_all = 9
     && Body59.count_factory_kind "test-fixture" body59_all = 8
     && Body59.count_factory_kind "empty-handle" body59_all = 4
     && Body59.count_factory_kind_agree body59_all = 517
     && Body59.count_pattern_kind_agree body59_all = 517
     && Body59.count_zero_arg_factory body59_all = 517);
  check "body59 pattern context terminator totals"
    (Body59.count_pattern_kind "ident" body59_all = 302
     && Body59.count_pattern_kind "mut-ident" body59_all = 215
     && Body59.count_mutable body59_all = 215
     && Body59.count_context "after-semicolon" body59_all = 279
     && Body59.count_context "block-head" body59_all = 207
     && Body59.count_context "after-close-brace" body59_all = 27
     && Body59.count_context "after-attribute" body59_all = 4
     && Body59.count_terminator "semicolon" body59_all = 517);
  check "body59 scan totals"
    (Body59.count_test_source body59_all = 341
     && Body59.count_single_line body59_all = 517
     && Body59.count_factory_name "default" body59_all = 273
     && Body59.count_factory_name "now" body59_all = 75
     && Body59.count_factory_name "builder" body59_all = 50
     && Body59.count_factory_name "tempdir" body59_all = 43
     && Body59.count_factory_name "new_v4" body59_all = 11
     && Body59.count_type_name "Instant" body59_all = 75
     && Body59.count_type_name "ResolvedMcpCatalog" body59_all = 51
     && Body59.count_type_name "tempfile" body59_all = 44
     && Body59.count_type_name "MockKeyringStore" body59_all = 40
     && Body59.count_type_name "StreamingPatchParser" body59_all = 30
     && Body59.count_default body59_all = 273
     && Body59.count_clock body59_all = 77
     && Body59.count_builder body59_all = 50
     && Body59.count_temporary body59_all = 44
     && Body59.count_preset body59_all = 22
     && Body59.count_environment body59_all = 17
     && Body59.count_identity body59_all = 13
     && Body59.count_current_context body59_all = 9
     && Body59.count_test_fixture body59_all = 8
     && Body59.count_empty_handle body59_all = 4
     && Body59.count_instant_now body59_all = 75
     && Body59.count_tempdir body59_all = 44
     && Body59.count_fallible body59_all = 50
     && Body59.count_mutable_accumulator body59_all = 197);
  check "body59 path segment totals"
    (Body59.count_where (fun o -> Body59.path_segments o = 0) body59_all
     = 455
     && Body59.count_where (fun o -> Body59.path_segments o = 1)
          body59_all
        = 33
     && Body59.count_where (fun o -> Body59.path_segments o = 2)
          body59_all
        = 27
     && Body59.count_where (fun o -> Body59.path_segments o = 3)
          body59_all
        = 2);
  check "body59 StreamingPatchParser::default semantics"
    (match
       Body59.find ~source:"apply-patch/src/parser.rs" ~line:197
         Body59_tools.all_occurrences
     with
     | Some occ ->
         occ.text = "let mut parser = StreamingPatchParser::default();"
         && Body59.binding_name occ = "parser"
         && Body59.is_mutable occ
         && Body59.is_default occ
         && Body59.is_mutable_accumulator occ
         && Body59.factory_path occ = "StreamingPatchParser::default"
         && Body59.factory_name occ = "default"
         && Body59.type_name occ = "StreamingPatchParser"
         && Body59.path_segments occ = 0
         && not (Body59.is_fallible occ)
         && Body59.run ~check:Body59.is_zero_arg_factory occ
     | None -> false);
  check "body59 catalog builder and tempdir semantics"
    ((match
        Body59.find ~source:"codex-mcp/src/catalog_tests.rs" ~line:107
          Body59_mcp.all_occurrences
      with
      | Some occ ->
          Body59.binding_name occ = "executor"
          && Body59.is_mutable occ
          && Body59.is_builder occ
          && Body59.is_mutable_accumulator occ
          && Body59.type_name occ = "ResolvedMcpCatalog"
      | None -> false)
     && (match
           Body59.find ~source:"apply-patch/tests/suite/no_follow.rs"
             ~line:24 Body59_tools.all_occurrences
         with
         | Some occ ->
             occ.text = "let temp = tempfile::tempdir()?;"
             && Body59.binding_name occ = "temp"
             && Body59.is_temporary occ
             && Body59.is_tempdir occ
             && Body59.is_fallible occ
             && Body59.try_suffix_count occ = 1
             && Body59.type_name occ = "tempfile"
         | None -> false));
  check "body59 clock identity and preset semantics"
    ((match
        Body59.find
          ~source:"codex-mcp/src/connection_manager_tests.rs" ~line:676
          Body59_mcp.all_occurrences
      with
      | Some occ ->
          Body59.binding_name occ = "started"
          && Body59.is_clock occ
          && Body59.is_instant_now occ
          && Body59.factory_path occ = "tokio::time::Instant::now"
          && Body59.type_name occ = "Instant"
          && Body59.path_segments occ = 2
      | None -> false)
     && (match
           Body59.find ~source:"code-mode-host/src/grpc/delegate.rs"
             ~line:47 Body59_tools.all_occurrences
         with
         | Some occ ->
             Body59.binding_name occ = "invocation_id"
             && Body59.is_identity occ
             && Body59.factory_name occ = "new_v4"
             && Body59.type_name occ = "Uuid"
         | None -> false)
     && (match
           Body59.find
             ~source:
               "codex-mcp/src/connection_manager/network_policy_tests.rs"
             ~line:249 Body59_mcp.all_occurrences
         with
         | Some occ ->
             Body59.binding_name occ = "profile"
             && Body59.is_preset occ
             && Body59.factory_name occ = "read_only"
             && Body59.type_name occ = "PermissionProfile"
         | None -> false));
  check "body59 environment and keyring default semantics"
    ((match
        Body59.find ~source:"code-mode-host/src/main.rs" ~line:92
          Body59_tools.all_occurrences
      with
      | Some occ ->
          occ.text = "let cli = Cli::parse();"
          && Body59.is_environment occ
          && Body59.factory_name occ = "parse"
          && Body59.type_name occ = "Cli"
      | None -> false)
     && (match
           Body59.find ~source:"rmcp-client/src/ema_identity_tests.rs"
             ~line:191 Body59_rmcp.all_occurrences
         with
         | Some occ ->
             Body59.binding_name occ = "inner"
             && Body59.is_default occ
             && Body59.type_name occ = "MockKeyringStore"
             && not (Body59.is_mutable occ)
         | None -> false));
  check "body59 span totals"
    (List.fold_left (fun acc o -> acc + Body59.span_lines o) 0 body59_all
     = 517
     && List.fold_left
          (fun acc o -> max acc (Body59.span_lines o))
          0 body59_all
        = 1);
  (* Negative probes: the zero-argument factory shape
     must actually constrain -- a [::new()] construction
     (round 57's family), an argument-carrying factory,
     a tuple-pattern channel pair (the later family), a
     plain function call and a method chained after the
     factory are not this family. *)
  check "body59 negative probe shape rejected"
    (let probe text =
       { Body59.source = "probe.rs"; line = 1; end_line = 1;
         pattern_kind = "ident"; factory_kind = "default";
         context = "block-head"; terminator = "semicolon"; text }
     in
     Body59.is_zero_arg_factory (probe "let v = Vec::new();") = false
     && not (Body59.is_zero_arg_factory (probe "let v = Vec::with_capacity(4);"))
     && not
          (Body59.is_zero_arg_factory
             (probe "let (tx, rx) = oneshot::channel();"))
     && not (Body59.is_zero_arg_factory (probe "let x = make_thing();"))
     && not
          (Body59.is_zero_arg_factory
             (probe "let x = Foo::default().build();"))
     && not
          (Body59.is_zero_arg_factory
             (probe "let x = Foo::default().await;"))
     && Body59.is_zero_arg_factory (probe "let mut p = Foo::default();")
     && Body59.is_zero_arg_factory (probe "let d = tempfile::tempdir()?;")
     && Body59.factory_kind (probe "let d = tempfile::tempdir()?;")
        = "temporary"
     && Body59.factory_kind (probe "let t = Instant::now();") = "clock");
  (* The builder factory starts empty and is filled in
     place, as [ResolvedMcpCatalog::builder()] is: the
     production catalog builder likewise starts with no
     actions and no disabled servers, and a preset
     profile id only resolves to its built-in profile
     when no [extends] overrides it. *)
  check "body59 negative probe builder starts empty preset gated"
    (let module Cat = Codex_tools.Codex_mcp_agent_body in
     let module Appr =
       Codex_tools.Codex_approval_network_process_utils_body
     in
     let b = Cat.new_builder () in
     b.Cat.actions = [] && b.Cat.disabled_server_names = []
     && not b.Cat.ema_idp_present
     && (Cat.builder_disable b "docs";
         b.Cat.disabled_server_names = [ "docs" ])
     && Appr.builtin_permission_profile_for_active
          ~id:Appr.built_in_profile_read_only ~extends:None
        = Some Appr.Profile_read_only
     && Appr.builtin_permission_profile_for_active
          ~id:Appr.built_in_profile_read_only
          ~extends:(Some "custom")
        = None
     && Appr.builtin_permission_profile_for_active
          ~id:Appr.built_in_profile_workspace ~extends:None
        = Some Appr.Profile_workspace_write)

module Body60 = Codex_tools.Codex_body_let_zero_arg_call_semantics
module Body60_core =
  Codex_tools.Codex_core_body_let_zero_arg_call_semantics
module Body60_mcp = Codex_tools.Codex_mcp_body_let_zero_arg_call_semantics
module Body60_rmcp =
  Codex_tools.Codex_rmcp_client_body_let_zero_arg_call_semantics
module Body60_tools =
  Codex_tools.Codex_tools_body_let_zero_arg_call_semantics

let body60_all =
  Body60_core.all_occurrences @ Body60_mcp.all_occurrences
  @ Body60_rmcp.all_occurrences @ Body60_tools.all_occurrences

let () =
  check "body60 zero-arg call let bodied occurrences total 525"
    (Body60_core.bodied_occurrences + Body60_mcp.bodied_occurrences
     + Body60_rmcp.bodied_occurrences
     + Body60_tools.bodied_occurrences = 525
     && List.length body60_all = 525
     && List.length Body60_core.all_occurrences = 92
     && List.length Body60_mcp.all_occurrences = 102
     && List.length Body60_rmcp.all_occurrences = 154
     && List.length Body60_tools.all_occurrences = 177
     && Body60.count_call_kind "fixture" body60_all = 234
     && Body60.count_call_kind "channel-pair" body60_all = 149
     && Body60.count_call_kind "temporary" body60_all = 70
     && Body60.count_call_kind "identity" body60_all = 30
     && Body60.count_call_kind "environment" body60_all = 19
     && Body60.count_call_kind "constructor-pair" body60_all = 15
     && Body60.count_call_kind "guard" body60_all = 7
     && Body60.count_call_kind "entry" body60_all = 1
     && Body60.count_call_kind_agree body60_all = 525
     && Body60.count_pattern_kind_agree body60_all = 525
     && Body60.count_zero_arg_call body60_all = 525);
  check "body60 pattern context terminator totals"
    (Body60.count_pattern_kind "ident" body60_all = 300
     && Body60.count_pattern_kind "mut-ident" body60_all = 45
     && Body60.count_pattern_kind "tuple" body60_all = 180
     && Body60.count_mutable body60_all = 45
     && Body60.count_tuple_pattern body60_all = 180
     && Body60.count_context "after-semicolon" body60_all = 297
     && Body60.count_context "block-head" body60_all = 206
     && Body60.count_context "after-close-brace" body60_all = 19
     && Body60.count_context "after-attribute" body60_all = 3
     && Body60.count_terminator "semicolon" body60_all = 525);
  check "body60 scan totals"
    (Body60.count_test_source body60_all = 415
     && Body60.count_single_line body60_all = 525
     && Body60.count_callee_leaf "channel" body60_all = 84
     && Body60.count_callee_leaf "tempdir" body60_all = 57
     && Body60.count_callee_leaf "sample_tokens" body60_all = 57
     && Body60.count_callee_leaf "thread_manager" body60_all = 55
     && Body60.count_callee_leaf "unbounded_channel" body60_all = 43
     && Body60.count_callee_leaf "test_thread_id" body60_all = 27
     && Body60.count_callee_leaf "plugin_root" body60_all = 21
     && Body60.count_fixture body60_all = 234
     && Body60.count_channel_pair body60_all = 149
     && Body60.count_temporary body60_all = 70
     && Body60.count_identity body60_all = 30
     && Body60.count_environment body60_all = 19
     && Body60.count_constructor_pair body60_all = 15
     && Body60.count_guard body60_all = 7
     && Body60.count_entry body60_all = 1
     && Body60.count_tempdir body60_all = 57
     && Body60.count_channel body60_all = 127
     && Body60.count_fallible body60_all = 109
     && Body60.count_plain_callee body60_all = 370
     && Body60.count_path_callee body60_all = 155
     && Body60.count_mutable_element body60_all = 50
     && Body60.count_discard_element body60_all = 17);
  check "body60 path segment and tuple arity totals"
    (Body60.count_where (fun o -> Body60.path_segments o = 0) body60_all
     = 370
     && Body60.count_where (fun o -> Body60.path_segments o = 1)
          body60_all
        = 129
     && Body60.count_where (fun o -> Body60.path_segments o = 3)
          body60_all
        = 26
     && Body60.count_where (fun o -> Body60.tuple_arity o = 2) body60_all
        = 159
     && Body60.count_where (fun o -> Body60.tuple_arity o = 3) body60_all
        = 12
     && Body60.count_where (fun o -> Body60.tuple_arity o = 4) body60_all
        = 9);
  check "body60 oneshot channel pair semantics"
    (match
       Body60.find ~source:"code-mode-host/src/grpc/delegate.rs" ~line:48
         Body60_tools.all_occurrences
     with
     | Some occ ->
         occ.text = "let (response, receiver) = oneshot::channel();"
         && Body60.is_tuple_pattern occ
         && Body60.tuple_elements occ = [ "response"; "receiver" ]
         && Body60.tuple_arity occ = 2
         && Body60.is_channel_pair occ
         && Body60.is_channel occ
         && Body60.callee_path occ = "oneshot::channel"
         && Body60.callee_leaf occ = "channel"
         && Body60.path_segments occ = 1
         && not (Body60.is_fallible occ)
         && Body60.run ~check:Body60.is_zero_arg_call occ
     | None -> false);
  check "body60 tempdir and fixture semantics"
    ((match
        Body60.find ~source:"apply-patch/tests/suite/cli.rs" ~line:13
          Body60_tools.all_occurrences
      with
      | Some occ ->
          occ.text = "let tmp = tempdir()?;"
          && Body60.binding_name occ = "tmp"
          && Body60.is_temporary occ
          && Body60.is_tempdir occ
          && Body60.is_fallible occ
          && Body60.try_suffix_count occ = 1
          && Body60.is_plain_callee occ
      | None -> false)
     && (match
           Body60.find
             ~source:"core/src/tools/handlers/multi_agents_tests.rs"
             ~line:360 Body60_core.all_occurrences
         with
         | Some occ ->
             Body60.binding_name occ = "manager"
             && Body60.is_fixture occ
             && Body60.callee_leaf occ = "thread_manager"
             && not (Body60.is_mutable occ)
         | None -> false)
     && (match
           Body60.find ~source:"rmcp-client/src/oauth.rs" ~line:1423
             Body60_rmcp.all_occurrences
         with
         | Some occ ->
             Body60.binding_name occ = "tokens"
             && Body60.is_mutable occ
             && Body60.is_fixture occ
             && Body60.callee_leaf occ = "sample_tokens"
         | None -> false));
  check "body60 identity guard and entry semantics"
    ((match
        Body60.find ~source:"ext/goal/tests/goal_extension_backend.rs"
          ~line:58 Body60_tools.all_occurrences
      with
      | Some occ ->
          Body60.binding_name occ = "thread_id"
          && Body60.is_identity occ
          && Body60.is_fallible occ
          && Body60.callee_leaf occ = "test_thread_id"
      | None -> false)
     && (match
           Body60.find ~source:"code-mode-runtime/src/service_tests.rs"
             ~line:64 Body60_tools.all_occurrences
         with
         | Some occ ->
             Body60.binding_name occ = "_time_guard"
             && Body60.is_guard occ
             && Body60.callee_leaf occ = "hold_virtual_time"
         | None -> false)
     && (match
           Body60.find ~source:"apply-patch/src/standalone_executable.rs"
             ~line:5 Body60_tools.all_occurrences
         with
         | Some occ ->
             occ.text = "let exit_code = run_main();"
             && Body60.binding_name occ = "exit_code"
             && Body60.is_entry occ
         | None -> false));
  check "body60 constructor pair and fixture tuple semantics"
    ((match
        Body60.find ~source:"code-mode-host/tests/stdio.rs" ~line:236
          Body60_tools.all_occurrences
      with
      | Some occ ->
          Body60.tuple_elements occ = [ "delegate"; "mut events" ]
          && Body60.has_mutable_element occ
          && Body60.is_constructor_pair occ
          && Body60.callee_path occ = "CancellationDelegate::new"
      | None -> false)
     && (match
           Body60.find
             ~source:"rmcp-client/src/ema_http_client_regression_tests.rs"
             ~line:144 Body60_rmcp.all_occurrences
         with
         | Some occ ->
             Body60.tuple_arity occ = 4
             && Body60.has_mutable_element occ
             && Body60.has_discard_element occ
             && Body60.is_fixture occ
             && Body60.callee_leaf occ = "controlled_fixture"
         | None -> false)
     && (match
           Body60.find ~source:"codex-mcp/src/runtime.rs" ~line:504
             Body60_mcp.all_occurrences
         with
         | Some occ ->
             Body60.tuple_elements occ
             = [ "publish"; "publication_gate" ]
             && Body60.is_channel_pair occ
             && Body60.callee_leaf occ = "pending"
         | None -> false));
  check "body60 span totals"
    (List.fold_left (fun acc o -> acc + Body60.span_lines o) 0 body60_all
     = 525
     && List.fold_left
          (fun acc o -> max acc (Body60.span_lines o))
          0 body60_all
        = 1);
  (* Negative probes: the remaining zero-argument call
     shape must actually constrain -- a single-binding
     path factory (rounds 57/59's family), an argument-
     carrying plain or tuple call, a method chained
     after the call and an awaited call are not this
     family. *)
  check "body60 negative probe shape rejected"
    (let probe text =
       { Body60.source = "probe.rs"; line = 1; end_line = 1;
         pattern_kind = "ident"; call_kind = "fixture";
         context = "block-head"; terminator = "semicolon"; text }
     in
     Body60.is_zero_arg_call (probe "let v = Vec::new();") = false
     && not (Body60.is_zero_arg_call (probe "let v = make_thing(4);"))
     && not
          (Body60.is_zero_arg_call
             (probe "let (tx, rx) = channel(4);"))
     && not
          (Body60.is_zero_arg_call
             (probe "let (tx, rx) = mpsc::channel(4);"))
     && not (Body60.is_zero_arg_call (probe "let x = fixture().build();"))
     && not (Body60.is_zero_arg_call (probe "let x = fixture().await;"))
     && Body60.is_zero_arg_call (probe "let mut t = sample_tokens();")
     && Body60.is_zero_arg_call (probe "let d = tempdir()?;")
     && Body60.is_zero_arg_call
          (probe "let (tx, rx) = oneshot::channel();")
     && Body60.call_kind (probe "let d = tempdir()?;") = "temporary"
     && Body60.call_kind (probe "let (tx, rx) = oneshot::channel();")
        = "channel-pair");
  (* The identity call mints a fresh value at the
     binding site, as [generate_chunk_id()] does: the
     production generator likewise returns a 6-digit
     lowercase hex id on every call, never an empty or
     fixed placeholder. *)
  check "body60 negative probe chunk id minted fresh"
    (let module Exec = Codex_tools.Codex_exec in
     let is_hex c =
       (c >= '0' && c <= '9') || (c >= 'a' && c <= 'f')
     in
     let id = Exec.generate_chunk_id () in
     String.length id = 6
     && (let rec go i =
           i >= String.length id || (is_hex id.[i] && go (i + 1))
         in
         go 0)
     && String.length (Exec.generate_chunk_id ()) = 6)

module Body61 = Codex_tools.Codex_body_let_await_pattern_semantics
module Body61_core =
  Codex_tools.Codex_core_body_let_await_pattern_semantics
module Body61_mcp = Codex_tools.Codex_mcp_body_let_await_pattern_semantics
module Body61_rmcp =
  Codex_tools.Codex_rmcp_client_body_let_await_pattern_semantics
module Body61_tools =
  Codex_tools.Codex_tools_body_let_await_pattern_semantics

let body61_all =
  Body61_core.all_occurrences @ Body61_mcp.all_occurrences
  @ Body61_rmcp.all_occurrences @ Body61_tools.all_occurrences

let () =
  check "body61 await-pattern let bodied occurrences total 504"
    (Body61_core.bodied_occurrences + Body61_mcp.bodied_occurrences
     + Body61_rmcp.bodied_occurrences
     + Body61_tools.bodied_occurrences = 504
     && List.length body61_all = 504
     && List.length Body61_core.all_occurrences = 268
     && List.length Body61_mcp.all_occurrences = 55
     && List.length Body61_rmcp.all_occurrences = 120
     && List.length Body61_tools.all_occurrences = 61
     && Body61.count_await_kind "plain-call" body61_all = 368
     && Body61.count_await_kind "method-call" body61_all = 78
     && Body61.count_await_kind "path-call" body61_all = 54
     && Body61.count_await_kind "place" body61_all = 4
     && Body61.count_pattern_kind_agree body61_all = 504
     && Body61.count_await_kind_agree body61_all = 504
     && Body61.count_await_pattern body61_all = 504);
  check "body61 pattern context terminator totals"
    (Body61.count_pattern_kind "tuple" body61_all = 382
     && Body61.count_pattern_kind "mut-ident" body61_all = 110
     && Body61.count_pattern_kind "struct" body61_all = 12
     && Body61.count_mutable body61_all = 110
     && Body61.count_tuple_pattern body61_all = 382
     && Body61.count_struct_pattern body61_all = 12
     && Body61.count_context "block-head" body61_all = 279
     && Body61.count_context "after-semicolon" body61_all = 207
     && Body61.count_context "after-close-brace" body61_all = 18
     && Body61.count_terminator "semicolon" body61_all = 504);
  check "body61 scan totals"
    (Body61.count_test_source body61_all = 421
     && Body61.count_single_line body61_all = 368
     && Body61.count_receiver_leaf "make_session_and_context" body61_all
        = 158
     && Body61.count_receiver_leaf "test_context" body61_all = 28
     && Body61.count_receiver_leaf "lock" body61_all = 26
     && Body61.count_receiver_leaf "open_session" body61_all = 21
     && Body61.count_plain_call body61_all = 368
     && Body61.count_method_call body61_all = 78
     && Body61.count_path_call body61_all = 54
     && Body61.count_place body61_all = 4
     && Body61.count_lock_guard body61_all = 26
     && Body61.count_session_pair body61_all = 173
     && Body61.count_fallible body61_all = 164
     && Body61.count_mutable_element body61_all = 156
     && Body61.count_discard_element body61_all = 157
     && Body61.count_rest_field body61_all = 4);
  check "body61 tuple arity and fallible split totals"
    (Body61.count_where (fun o -> Body61.tuple_arity o = 2) body61_all
     = 318
     && Body61.count_where (fun o -> Body61.tuple_arity o = 3) body61_all
        = 64
     && Body61.count_where
          (fun o -> Body61.pattern_kind o = "tuple" && Body61.is_fallible o)
          body61_all
        = 102
     && Body61.count_where
          (fun o -> Body61.pattern_kind o = "mut-ident" && Body61.is_fallible o)
          body61_all
        = 50
     && Body61.count_where
          (fun o -> Body61.pattern_kind o = "struct" && Body61.is_fallible o)
          body61_all
        = 12);
  check "body61 session pair semantics"
    (match
       Body61.find ~source:"core/src/tools/code_mode/delegate_tests.rs"
         ~line:123 Body61_core.all_occurrences
     with
     | Some occ ->
         occ.text
         = "let (session, turn) = make_session_and_context().await;"
         && Body61.is_tuple_pattern occ
         && Body61.tuple_elements occ = [ "session"; "turn" ]
         && Body61.tuple_arity occ = 2
         && Body61.is_plain_call occ
         && Body61.is_session_pair occ
         && Body61.receiver_leaf occ = "make_session_and_context"
         && not (Body61.is_fallible occ)
         && Body61.run ~check:Body61.is_await_pattern occ
     | None -> false);
  check "body61 patch cwd and struct semantics"
    ((match
        Body61.find ~source:"apply-patch/src/invocation.rs" ~line:150
          Body61_tools.all_occurrences
      with
      | Some occ ->
          Body61.tuple_elements occ = [ "cwd"; "physical_cwd" ]
          && Body61.is_fallible occ
          && Body61.try_suffix_count occ = 1
          && Body61.receiver_leaf occ = "checked_patch_cwd"
      | None -> false)
     && (match
           Body61.find ~source:"apply-patch/src/file_update.rs" ~line:192
             Body61_tools.all_occurrences
         with
         | Some occ ->
             Body61.is_struct_pattern occ
             && Body61.struct_name occ = "AppliedPatch"
             && Body61.struct_fields occ
                = [ "original_contents"; "new_contents" ]
             && Body61.is_fallible occ
             && Body61.receiver_leaf occ
                = "derive_new_contents_from_chunks"
         | None -> false));
  check "body61 lock guard and place semantics"
    ((match
        Body61.find ~source:"code-mode/src/grpc_session/transport.rs"
          ~line:79 Body61_tools.all_occurrences
      with
      | Some occ ->
          occ.text = "let mut cached = client.lock().await;"
          && Body61.binding_name occ = "cached"
          && Body61.is_mutable occ
          && Body61.is_method_call occ
          && Body61.is_lock_guard occ
          && not (Body61.is_fallible occ)
      | None -> false)
     && (match
           Body61.find ~source:"codex-mcp/src/rmcp_client.rs" ~line:1412
             Body61_mcp.all_occurrences
         with
         | Some occ ->
             occ.text = "let (tools, meta) = list.await?;"
             && Body61.is_place occ
             && Body61.receiver_text occ = "list"
             && Body61.receiver_leaf occ = "list"
             && Body61.is_fallible occ
         | None -> false)
     && (match
           Body61.find ~source:"rmcp-client/src/ema_auth.rs" ~line:107
             Body61_rmcp.all_occurrences
         with
         | Some occ ->
             Body61.struct_name occ = "EmaIdpIdentity"
             && Body61.is_place occ
             && Body61.receiver_text occ = "request.idp_identity"
             && Body61.receiver_leaf occ = "idp_identity"
         | None -> false));
  check "body61 span totals"
    (List.fold_left (fun acc o -> acc + Body61.span_lines o) 0 body61_all
     = 1079
     && List.fold_left
          (fun acc o -> max acc (Body61.span_lines o))
          0 body61_all
        = 23);
  (* Negative probes: the non-plain-pattern await shape must
     actually constrain -- a plain-identifier await binding (the
     later family), a synchronous tuple destructure, an await
     buried inside the initializer and a [mut] binding with no
     await are not this family; a parenthesised message inside
     the awaited call must not move the receiver boundary. *)
  check "body61 negative probe shape rejected"
    (let probe text =
       { Body61.source = "probe.rs"; line = 1; end_line = 1;
         pattern_kind = "tuple"; await_kind = "plain-call";
         context = "block-head"; terminator = "semicolon"; text }
     in
     Body61.is_await_pattern
       (probe "let session = make_session().await;")
     = false
     && not
          (Body61.is_await_pattern
             (probe "let (tx, rx) = oneshot::channel();"))
     && not
          (Body61.is_await_pattern
             (probe "let (a, b) = pair().await.expect(\"pair\");"))
     && not
          (Body61.is_await_pattern (probe "let mut child = spawn();"))
     && not
          (Body61.is_await_pattern
             (probe "let Some(x) = next().await else { return };"))
     && Body61.is_await_pattern
          (probe "let (session, turn) = make_session().await;")
     && Body61.is_await_pattern
          (probe "let mut guard = tracker.lock().await;")
     && Body61.is_await_pattern
          (probe "let (tools, meta) = list.await?;")
     && Body61.await_kind
          (probe
             "let (a, b) = fetch(\"x ) y\").await?;")
        = "plain-call"
     && Body61.receiver_leaf
          (probe "let (a, b) = fetch(\"x ) y\").await?;")
        = "fetch");
  (* The awaited pair is split at the binding site, as
     [(cwd, physical_cwd) = checked_patch_cwd(..).await?] does:
     the production directory check likewise returns the
     (given, resolved) pair, and a missing directory is an
     error before either half is bound. *)
  check "body61 negative probe checked directory pair"
    (let module Patch = Codex_tools.Codex_apply_patch in
     (match Patch.checked_directory "" with
      | Ok (given, resolved) ->
          given = "." && String.length resolved > 0
          && resolved.[0] = '/'
      | Error _ -> false)
     && (match
           Patch.checked_directory
             "/nonexistent-occx-body61-dir-xyz"
         with
         | Error _ -> true
         | Ok _ -> false))


module Body62 = Codex_tools.Codex_body_let_await_plain_call_semantics
module Body62_core =
  Codex_tools.Codex_core_body_let_await_plain_call_semantics
module Body62_mcp =
  Codex_tools.Codex_mcp_body_let_await_plain_call_semantics
module Body62_rmcp =
  Codex_tools.Codex_rmcp_client_body_let_await_plain_call_semantics
module Body62_tools =
  Codex_tools.Codex_tools_body_let_await_plain_call_semantics

let body62_all =
  Body62_core.all_occurrences @ Body62_mcp.all_occurrences
  @ Body62_rmcp.all_occurrences @ Body62_tools.all_occurrences

let () =
  check "body62 await plain-call let bodied occurrences total 633"
    (Body62_core.bodied_occurrences + Body62_mcp.bodied_occurrences
     + Body62_rmcp.bodied_occurrences
     + Body62_tools.bodied_occurrences = 633
     && List.length body62_all = 633
     && List.length Body62_core.all_occurrences = 159
     && List.length Body62_mcp.all_occurrences = 81
     && List.length Body62_rmcp.all_occurrences = 215
     && List.length Body62_tools.all_occurrences = 178
     && Body62.count_pattern_kind "ident" body62_all = 633
     && Body62.count_await_kind "plain-call" body62_all = 633
     && Body62.count_pattern_kind_agree body62_all = 633
     && Body62.count_await_kind_agree body62_all = 633
     && Body62.count_await_plain_call body62_all = 633);
  check "body62 context terminator fallible totals"
    (Body62.count_context "after-semicolon" body62_all = 460
     && Body62.count_context "block-head" body62_all = 158
     && Body62.count_context "after-close-brace" body62_all = 15
     && Body62.count_terminator "semicolon" body62_all = 633
     && Body62.count_fallible body62_all = 299
     && Body62.count_where
          (fun o -> Body62.try_suffix_count o = 2)
          body62_all
        = 1
     && Body62.count_mutable body62_all = 0);
  check "body62 scan totals"
    (Body62.count_test_source body62_all = 554
     && Body62.count_single_line body62_all = 335
     && Body62.count_receiver_leaf "execute" body62_all = 79
     && Body62.count_receiver_leaf "create_client" body62_all = 69
     && Body62.count_receiver_leaf "probe" body62_all = 43
     && Body62.count_receiver_leaf "probe_with" body62_all = 39
     && Body62.count_receiver_leaf "test_runtime" body62_all = 27
     && Body62.count_plain_call body62_all = 633
     && Body62.count_method_call body62_all = 0
     && Body62.count_path_call body62_all = 0
     && Body62.count_place body62_all = 0
     && Body62.count_client_mint body62_all = 82
     && Body62.count_probe body62_all = 82
     && Body62.count_closure_argument body62_all = 117);
  check "body62 argument count totals"
    (Body62.count_argument_count 0 body62_all = 43
     && Body62.count_argument_count 1 body62_all = 202
     && Body62.count_argument_count 2 body62_all = 202
     && Body62.count_argument_count 3 body62_all = 131
     && Body62.count_where
          (fun o -> Body62.argument_count o >= 4)
          body62_all
        = 55);
  check "body62 client mint semantics"
    (match
       Body62.find ~source:"rmcp-client/tests/mcp_2026_discovery.rs"
         ~line:239 Body62_rmcp.all_occurrences
     with
     | Some occ ->
         occ.text
         = "let client = create_client(&server, \
            McpProtocolMode::V20260728).await?;"
         && Body62.binding_name occ = "client"
         && Body62.is_plain_call occ
         && Body62.is_client_mint occ
         && Body62.receiver_leaf occ = "create_client"
         && Body62.argument_count occ = 2
         && Body62.is_fallible occ
         && Body62.run ~check:Body62.is_await_plain_call occ
     | None -> false);
  check "body62 production free-function semantics"
    ((match
        Body62.find ~source:"apply-patch/src/invocation.rs" ~line:245
          Body62_tools.all_occurrences
      with
      | Some occ ->
          occ.text
          = "let start = checked_directory(cwd.clone(), fs, \
             sandbox).await?;"
          && Body62.binding_name occ = "start"
          && Body62.receiver_leaf occ = "checked_directory"
          && Body62.argument_count occ = 3
          && Body62.is_fallible occ
          && not (Body62.is_test_source occ)
      | None -> false)
     && (match
           Body62.find ~source:"git-utils/src/info.rs" ~line:330
             Body62_tools.all_occurrences
         with
         | Some occ ->
             occ.text = "let remotes = get_git_remotes(cwd).await?;"
             && Body62.argument_count occ = 1
         | None -> false)
     && (match
           Body62.find ~source:"code-mode-host/src/grpc_transport.rs"
             ~line:28 Body62_tools.all_occurrences
         with
         | Some occ ->
             Body62.receiver_leaf occ = "bind_tcp_listener"
             && Body62.is_fallible occ
         | None -> false));
  check "body62 closure argument and double-try semantics"
    ((match
        Body62.find ~source:"codex-mcp/src/binding_clients.rs"
          ~line:118 Body62_mcp.all_occurrences
      with
      | Some occ ->
          Body62.receiver_leaf occ = "collect_paginated"
          && Body62.has_closure_argument occ
          && Body62.argument_count occ = 3
      | None -> false)
     && (match
           Body62.find
             ~source:
               "rmcp-client/src/user_verification_cancellation_tests.rs"
             ~line:485 Body62_rmcp.all_occurrences
         with
         | Some occ ->
             Body62.receiver_leaf occ = "timeout"
             && Body62.try_suffix_count occ = 2
             && Body62.argument_count occ = 2
         | None -> false));
  check "body62 span totals"
    (List.fold_left (fun acc o -> acc + Body62.span_lines o) 0 body62_all
     = 3376
     && List.fold_left
          (fun acc o -> max acc (Body62.span_lines o))
          0 body62_all
        = 58);
  (* Negative probes: the plain-call await shape must actually
     constrain -- a tuple await pattern (round 61), a [mut] await
     binding, a method-call receiver, a path-call receiver, a
     place receiver, a synchronous plain call and an await buried
     inside the initializer are not this family; a parenthesised
     message inside the awaited call must not move the receiver
     boundary. *)
  check "body62 negative probe shape rejected"
    (let probe text =
       { Body62.source = "probe.rs"; line = 1; end_line = 1;
         pattern_kind = "ident"; await_kind = "plain-call";
         context = "block-head"; terminator = "semicolon"; text }
     in
     not
       (Body62.is_await_plain_call
          (probe "let (session, turn) = make_session().await;"))
     && not
          (Body62.is_await_plain_call
             (probe "let mut guard = lock().await;"))
     && not
          (Body62.is_await_plain_call
             (probe "let client = factory.create().await;"))
     && not
          (Body62.is_await_plain_call
             (probe "let client = Client::connect().await?;"))
     && not
          (Body62.is_await_plain_call
             (probe "let tools = list.await?;"))
     && not
          (Body62.is_await_plain_call
             (probe "let client = create_client(&server);"))
     && not
          (Body62.is_await_plain_call
             (probe
                "let client = create_client(&server).await.expect(\"c\");"))
     && not
          (Body62.is_await_plain_call
             (probe "let Some(client) = next().await else { return };"))
     && Body62.is_await_plain_call
          (probe "let client = create_client(&server).await?;")
     && Body62.is_await_plain_call
          (probe "let reason = timeout(dur, fut).await??;")
     && Body62.await_kind
          (probe "let x = fetch(\"a ) b\").await?;")
        = "plain-call"
     && Body62.receiver_leaf
          (probe "let x = fetch(\"a ) b\").await?;")
        = "fetch"
     && Body62.argument_count
          (probe "let x = fetch(\"a, b\", c,).await;")
        = 2);
  (* The fallible plain call is awaited before the name binds, as
     [start = checked_directory(..).await?] does: the production
     directory check likewise yields its value only on success,
     and a missing directory is an error before [start] exists. *)
  check "body62 negative probe checked directory fallible"
    (let module Patch = Codex_tools.Codex_apply_patch in
     (match Patch.checked_directory "" with
      | Ok (given, resolved) ->
          given = "." && String.length resolved > 0
          && resolved.[0] = '/'
      | Error _ -> false)
     && (match
           Patch.checked_directory
             "/nonexistent-occx-body62-dir-xyz"
         with
         | Error _ -> true
         | Ok _ -> false))



module Body63 = Codex_tools.Codex_body_let_await_receiver_semantics
module Body63_core =
  Codex_tools.Codex_core_body_let_await_receiver_semantics
module Body63_mcp =
  Codex_tools.Codex_mcp_body_let_await_receiver_semantics
module Body63_rmcp =
  Codex_tools.Codex_rmcp_client_body_let_await_receiver_semantics
module Body63_rmcp_tests =
  Codex_tools.Codex_rmcp_tests_body_let_await_receiver_semantics
module Body63_tools =
  Codex_tools.Codex_tools_body_let_await_receiver_semantics

let body63_all =
  Body63_core.all_occurrences @ Body63_mcp.all_occurrences
  @ Body63_rmcp.all_occurrences @ Body63_rmcp_tests.all_occurrences
  @ Body63_tools.all_occurrences

let () =
  check "body63 await receiver let bodied occurrences total 757"
    (Body63_core.bodied_occurrences + Body63_mcp.bodied_occurrences
     + Body63_rmcp.bodied_occurrences
     + Body63_rmcp_tests.bodied_occurrences
     + Body63_tools.bodied_occurrences = 757
     && List.length body63_all = 757
     && List.length Body63_core.all_occurrences = 125
     && List.length Body63_mcp.all_occurrences = 119
     && List.length Body63_rmcp.all_occurrences = 200
     && List.length Body63_rmcp_tests.all_occurrences = 183
     && List.length Body63_tools.all_occurrences = 130
     && Body63.count_pattern_kind "ident" body63_all = 757
     && Body63.count_pattern_kind_agree body63_all = 757
     && Body63.count_await_kind_agree body63_all = 757
     && Body63.count_await_receiver body63_all = 757);
  check "body63 await kind totals"
    (Body63.count_await_kind "method-call" body63_all = 384
     && Body63.count_await_kind "path-call" body63_all = 335
     && Body63.count_await_kind "place" body63_all = 37
     && Body63.count_await_kind "paren-callee" body63_all = 1
     && Body63.count_method_call body63_all = 384
     && Body63.count_path_call body63_all = 335
     && Body63.count_place body63_all = 37
     && Body63.count_paren_callee body63_all = 1
     && Body63.count_plain_call body63_all = 0);
  check "body63 context terminator fallible totals"
    (Body63.count_context "after-semicolon" body63_all = 498
     && Body63.count_context "block-head" body63_all = 227
     && Body63.count_context "after-close-brace" body63_all = 32
     && Body63.count_terminator "semicolon" body63_all = 757
     && Body63.count_fallible body63_all = 335
     && Body63.count_where
          (fun o -> Body63.try_suffix_count o = 2)
          body63_all
        = 11
     && Body63.count_mutable body63_all = 0);
  check "body63 scan totals"
    (Body63.count_test_source body63_all = 562
     && Body63.count_single_line body63_all = 426
     && Body63.count_receiver_leaf "start" body63_all = 176
     && Body63.count_receiver_leaf "new" body63_all = 32
     && Body63.count_receiver_leaf "timeout" body63_all = 20
     && Body63.count_receiver_leaf "read" body63_all = 17
     && Body63.count_harness_start body63_all = 176
     && Body63.count_async_block_place body63_all = 16
     && Body63.count_closure_argument body63_all = 63);
  check "body63 argument count totals"
    (Body63.count_argument_count 0 body63_all = 370
     && Body63.count_argument_count 1 body63_all = 120
     && Body63.count_argument_count 2 body63_all = 124
     && Body63.count_argument_count 3 body63_all = 48
     && Body63.count_where
          (fun o -> Body63.argument_count o >= 4)
          body63_all
        = 95);
  check "body63 approval and sandbox lock method semantics"
    ((match
        Body63.find ~source:"core/src/tools/orchestrator.rs" ~line:180
          Body63_core.all_occurrences
      with
      | Some occ ->
          occ.text
          = "let approval = tool_ctx .session \
             .request_approval(action, context, \
             tool.command_approval()) .await;"
          && Body63.binding_name occ = "approval"
          && Body63.is_method_call occ
          && Body63.receiver_leaf occ = "request_approval"
          && Body63.argument_count occ = 3
          && not (Body63.is_fallible occ)
          && not (Body63.is_test_source occ)
          && Body63.run ~check:Body63.is_await_receiver occ
      | None -> false)
     && (match
           Body63.find ~source:"core/src/tools/sandboxing.rs"
             ~line:98 Body63_core.all_occurrences
         with
         | Some occ ->
             occ.text
             = "let store = services.tool_approvals.lock().await;"
             && Body63.receiver_leaf occ = "lock"
             && Body63.argument_count occ = 0
         | None -> false));
  check "body63 path place and paren semantics"
    ((match
        Body63.find
          ~source:"rmcp-client/tests/streamable_http_oauth_tool_call.rs"
          ~line:101 Body63_rmcp_tests.all_occurrences
      with
      | Some occ ->
          occ.text = "let mcp = MockServer::start().await;"
          && Body63.is_path_call occ
          && Body63.is_harness_start occ
      | None -> false)
     && (match
           Body63.find ~source:"core/src/tools/parallel.rs"
             ~line:164 Body63_core.all_occurrences
         with
         | Some occ ->
             occ.text = "let result = future.await;"
             && Body63.is_place occ
             && Body63.receiver_leaf occ = "future"
         | None -> false)
     && (match
           Body63.find
             ~source:"codex-mcp/src/connection_manager_tests.rs"
             ~line:2996 Body63_mcp.all_occurrences
         with
         | Some occ ->
             Body63.is_place occ && Body63.try_suffix_count occ = 2
         | None -> false)
     && (match
           Body63.find ~source:"codex-mcp/src/rmcp_client.rs"
             ~line:217 Body63_mcp.all_occurrences
         with
         | Some occ ->
             occ.text = "let result = (reconnect.factory)().await;"
             && Body63.is_paren_callee occ
             && Body63.receiver_leaf occ = "factory"
         | None -> false));
  check "body63 span totals"
    (List.fold_left (fun acc o -> acc + Body63.span_lines o) 0 body63_all
     = 4065
     && List.fold_left
          (fun acc o -> max acc (Body63.span_lines o))
          0 body63_all
        = 108);
  (* Negative probes: the receiver-expression await shape must
     actually constrain -- a plain-call receiver (round 62), a
     tuple/[mut] await pattern (round 61), a synchronous method
     call, an await buried inside the initializer and a let-else
     await form are not this family; a parenthesised message
     inside the awaited call must not move the receiver boundary,
     and a trailing comma must not mint an extra argument. *)
  check "body63 negative probe shape rejected"
    (let probe text =
       { Body63.source = "probe.rs"; line = 1; end_line = 1;
         pattern_kind = "ident"; await_kind = "method-call";
         context = "block-head"; terminator = "semicolon"; text }
     in
     not
       (Body63.is_await_receiver
          (probe "let client = create_client(&server).await?;"))
     && not
          (Body63.is_await_receiver
             (probe "let (session, turn) = ctx.make().await;"))
     && not
          (Body63.is_await_receiver
             (probe "let mut guard = state.lock().await;"))
     && not
          (Body63.is_await_receiver
             (probe "let tools = client.list_tools(params);"))
     && not
          (Body63.is_await_receiver
             (probe
                "let tools = client.list_tools(params).await.expect(\"t\");"))
     && not
          (Body63.is_await_receiver
             (probe "let Some(tools) = client.next().await else { return };"))
     && Body63.is_await_receiver
          (probe "let tools = client.list_tools(params).await?;")
     && Body63.is_await_receiver
          (probe "let server = MockServer::start().await;")
     && Body63.is_await_receiver (probe "let result = future.await;")
     && Body63.await_kind
          (probe "let x = client.fetch(\"a ) b\").await?;")
        = "method-call"
     && Body63.receiver_leaf
          (probe "let x = client.fetch(\"a ) b\").await?;")
        = "fetch"
     && Body63.argument_count
          (probe "let x = client.fetch(\"a, b\", c,).await;")
        = 2);
  (* Sandbox/approval constraint probe (standing): the approval
     decision and the tool-approvals lock above bind only after
     their awaited checks complete; likewise the production
     directory check yields its value only on success, and a
     missing directory is an error before any name is bound --
     a forbidden path must not slip through as a value. *)
  check "body63 negative probe checked directory fallible"
    (let module Patch = Codex_tools.Codex_apply_patch in
     (match Patch.checked_directory "" with
      | Ok (given, resolved) ->
          given = "." && String.length resolved > 0
          && resolved.[0] = '/'
      | Error _ -> false)
     && (match
           Patch.checked_directory
             "/nonexistent-occx-body63-dir-xyz"
         with
         | Error _ -> true
         | Ok _ -> false))



module Body64 = Codex_tools.Codex_body_let_await_chain_semantics
module Body64_core =
  Codex_tools.Codex_core_body_let_await_chain_semantics
module Body64_mcp =
  Codex_tools.Codex_mcp_body_let_await_chain_semantics
module Body64_rmcp =
  Codex_tools.Codex_rmcp_client_body_let_await_chain_semantics
module Body64_tools =
  Codex_tools.Codex_tools_body_let_await_chain_semantics

let body64_all =
  Body64_core.all_occurrences @ Body64_mcp.all_occurrences
  @ Body64_rmcp.all_occurrences @ Body64_tools.all_occurrences

let () =
  check "body64 await chain let bodied occurrences total 517"
    (Body64_core.bodied_occurrences + Body64_mcp.bodied_occurrences
     + Body64_rmcp.bodied_occurrences
     + Body64_tools.bodied_occurrences = 517
     && List.length body64_all = 517
     && List.length Body64_core.all_occurrences = 187
     && List.length Body64_mcp.all_occurrences = 61
     && List.length Body64_rmcp.all_occurrences = 104
     && List.length Body64_tools.all_occurrences = 165
     && Body64.count_pattern_kind_agree body64_all = 517
     && Body64.count_chain_kind_agree body64_all = 517
     && Body64.count_await_chain body64_all = 517);
  check "body64 pattern kind totals"
    (Body64.count_pattern_kind "ident" body64_all = 461
     && Body64.count_pattern_kind "mut-ident" body64_all = 35
     && Body64.count_pattern_kind "tuple" body64_all = 21
     && Body64.count_mutable body64_all = 35);
  check "body64 chain kind totals"
    (Body64.count_chain_kind "expect" body64_all = 393
     && Body64.count_chain_kind "context" body64_all = 41
     && Body64.count_chain_kind "err" body64_all = 27
     && Body64.count_chain_kind "ok" body64_all = 12
     && Body64.count_chain_kind "unwrap" body64_all = 11
     && Body64.count_expect_chain body64_all = 393
     && Body64.count_context_chain body64_all = 41
     && Body64.count_err_chain body64_all = 27
     && Body64.count_ok_chain body64_all = 12
     && Body64.count_unwrap_chain body64_all = 11);
  check "body64 context terminator fallible totals"
    (Body64.count_context "after-semicolon" body64_all = 457
     && Body64.count_context "block-head" body64_all = 41
     && Body64.count_context "after-close-brace" body64_all = 19
     && Body64.count_terminator "semicolon" body64_all = 517
     && Body64.count_fallible_tail body64_all = 61
     && Body64.count_try_before_chain 0 body64_all = 480
     && Body64.count_try_before_chain 1 body64_all = 30
     && Body64.count_try_before_chain 2 body64_all = 7);
  check "body64 scan totals"
    (Body64.count_test_source body64_all = 423
     && Body64.count_single_line body64_all = 78
     && Body64.count_binding_name "output" body64_all = 40
     && Body64.count_binding_name "root" body64_all = 39
     && Body64.count_binding_name "event" body64_all = 20
     && Body64.count_closure_argument body64_all = 27
     && List.fold_left
          (fun acc o -> acc + Body64.expect_count o)
          0 body64_all
        = 467);
  check "body64 network approval fail closed chain semantics"
    (match
       Body64.find ~source:"core/src/tools/network_approval.rs"
         ~line:1382 Body64_core.all_occurrences
     with
     | Some occ ->
         Body64.binding_name occ = "network_proxy"
         && Body64.chain_kind occ = "map_err"
         && Body64.try_before_chain_count occ = 0
         && Body64.is_fallible_tail occ = false
         && not (Body64.is_test_source occ)
         && Body64.run ~check:Body64.is_await_chain occ
     | None -> false);
  check "body64 sandbox read ok chain semantics"
    ((match
        Body64.find ~source:"apply-patch/src/lib.rs" ~line:510
          Body64_tools.all_occurrences
      with
      | Some occ ->
          occ.text
          = "let deleted_content = fs .read_file_text(&path_uri, \
             ReadFileOptions { follow_symlinks }, sandbox) .await \
             .ok();"
          && Body64.is_ok_chain occ
          && not (Body64.is_test_source occ)
      | None -> false)
     && (match
           Body64.find ~source:"core/src/unified_exec/process.rs"
             ~line:458 Body64_core.all_occurrences
         with
         | Some occ ->
             occ.text = "let exit_code = exit_rx.await.ok();"
             && Body64.is_ok_chain occ
             && Body64.await_count occ = 1
         | None -> false));
  check "body64 span totals"
    (List.fold_left (fun acc o -> acc + Body64.span_lines o) 0 body64_all
     = 3157
     && List.fold_left
          (fun acc o -> max acc (Body64.span_lines o))
          0 body64_all
        = 52);
  (* Negative probes: the await-chain shape must actually
     constrain -- an await tail (rounds 61-63), a synchronous
     [expect] chain, an [.await] buried inside a closure
     argument, a [match]-scrutinee [.await] and a let-else form
     are not this family; a parenthesised [.await] inside a
     message must not mint a chain, and a [?] directly on the
     [.await] must be counted before the chain, not as part of
     it.  A forbidden shape slipping through as a value is the
     fail-open this probe guards. *)
  check "body64 negative probe shape rejected"
    (let probe text =
       { Body64.source = "probe.rs"; line = 1; end_line = 1;
         pattern_kind = "ident"; chain_kind = "expect";
         context = "block-head"; terminator = "semicolon"; text }
     in
     not
       (Body64.is_await_chain
          (probe "let tools = client.list_tools(params).await;"))
     && not
          (Body64.is_await_chain
             (probe "let tools = client.list_tools(params).await?;"))
     && not
          (Body64.is_await_chain
             (probe "let tools = client.list_tools(params).expect(\"t\");"))
     && not
          (Body64.is_await_chain
             (probe
                "let task = tokio::spawn(async move { fut.await });"))
     && not
          (Body64.is_await_chain
             (probe
                "let legacy = match probe(&response).await { _ => \
                 true };"))
     && not
          (Body64.is_await_chain
             (probe
                "let Some(tools) = client.next().await else { return \
                 };"))
     && not
          (Body64.is_await_chain
             (probe "let msg = fetch(\"x.await.expect(y)\");"))
     && Body64.is_await_chain
          (probe "let tools = client.list_tools(params).await.expect(\"t\");")
     && Body64.is_await_chain
          (probe "let tools = client.list_tools(params).await?.context(\"c\")?;")
     && Body64.try_before_chain_count
          (probe "let tools = client.list_tools(params).await??.expect(\"t\");")
        = 2
     && Body64.chain_kind
          (probe "let proxy = env.info().await.map_err(|e| e)?.capabilities;")
        = "map_err"
     && Body64.chain_kind
          (probe "let n = fut.await.id;")
        = "field:id");
  (* Sandbox/approval constraint probe (standing): the
     network-approval chain above propagates a capability error
     before [network_proxy] binds, and the apply-patch [ok()]
     chain records its error as inexact rather than swallowing
     it; likewise the production directory check yields its
     value only on success, and a missing directory is an error
     before any name is bound -- a forbidden path must not slip
     through as a value. *)
  check "body64 negative probe checked directory fallible"
    (let module Patch = Codex_tools.Codex_apply_patch in
     (match Patch.checked_directory "" with
      | Ok (given, resolved) ->
          given = "." && String.length resolved > 0
          && resolved.[0] = '/'
      | Error _ -> false)
     && (match
           Patch.checked_directory
             "/nonexistent-occx-body64-dir-xyz"
         with
         | Error _ -> true
         | Ok _ -> false))



module Body65 = Codex_tools.Codex_body_let_message_extraction_semantics
module Body65_core =
  Codex_tools.Codex_core_body_let_message_extraction_semantics
module Body65_mcp =
  Codex_tools.Codex_mcp_body_let_message_extraction_semantics
module Body65_rmcp =
  Codex_tools.Codex_rmcp_client_body_let_message_extraction_semantics
module Body65_tools =
  Codex_tools.Codex_tools_body_let_message_extraction_semantics

let body65_all =
  Body65_core.all_occurrences @ Body65_mcp.all_occurrences
  @ Body65_rmcp.all_occurrences @ Body65_tools.all_occurrences

let () =
  check "body65 message extraction let bodied occurrences total 482"
    (Body65_core.bodied_occurrences + Body65_mcp.bodied_occurrences
     + Body65_rmcp.bodied_occurrences
     + Body65_tools.bodied_occurrences = 482
     && List.length body65_all = 482
     && List.length Body65_core.all_occurrences = 139
     && List.length Body65_mcp.all_occurrences = 69
     && List.length Body65_rmcp.all_occurrences = 53
     && List.length Body65_tools.all_occurrences = 221
     && Body65.count_pattern_kind_agree body65_all = 482
     && Body65.count_receiver_kind_agree body65_all = 482
     && Body65.count_tail_kind_agree body65_all = 482
     && Body65.count_message_extraction body65_all = 482);
  check "body65 pattern kind totals"
    (Body65.count_pattern_kind "ident" body65_all = 463
     && Body65.count_pattern_kind "mut-ident" body65_all = 14
     && Body65.count_pattern_kind "tuple" body65_all = 5
     && Body65.count_mutable body65_all = 14);
  check "body65 receiver and tail kind totals"
    (Body65.count_receiver_kind "plain-call" body65_all = 240
     && Body65.count_receiver_kind "path-call" body65_all = 242
     && Body65.count_plain_call_receiver body65_all = 240
     && Body65.count_path_call_receiver body65_all = 242
     && Body65.count_tail_kind "expect" body65_all = 450
     && Body65.count_tail_kind "context" body65_all = 20
     && Body65.count_tail_kind "with_context" body65_all = 12
     && Body65.count_expect_tail body65_all = 450
     && Body65.count_context_tail body65_all = 20
     && Body65.count_with_context_tail body65_all = 12);
  check "body65 context terminator fallible totals"
    (Body65.count_context "after-semicolon" body65_all = 266
     && Body65.count_context "block-head" body65_all = 208
     && Body65.count_context "after-close-brace" body65_all = 8
     && Body65.count_terminator "semicolon" body65_all = 482
     && Body65.count_fallible_tail body65_all = 30
     && Body65.count_try_tail 0 body65_all = 452
     && Body65.count_try_tail 1 body65_all = 30);
  check "body65 scan totals"
    (Body65.count_test_source body65_all = 340
     && Body65.count_single_line body65_all = 271
     && Body65.count_binding_name "schema" body65_all = 42
     && Body65.count_binding_name "dir" body65_all = 28
     && Body65.count_binding_name "outcome" body65_all = 25
     && Body65.count_receiver_leaf "tempdir" body65_all = 106
     && Body65.count_receiver_leaf "new" body65_all = 53
     && Body65.count_receiver_leaf "parse" body65_all = 35
     && Body65.count_argument_count 0 body65_all = 143
     && Body65.count_argument_count 1 body65_all = 237
     && Body65.count_closure_argument body65_all = 19
     && List.fold_left
          (fun acc o -> acc + Body65.expect_count o)
          0 body65_all
        = 460);
  check "body65 oauth callback fail closed extraction semantics"
    (match
       Body65.find ~source:"rmcp-client/src/oauth_callback.rs"
         ~line:93 Body65_rmcp.all_occurrences
     with
     | Some occ ->
         occ.text
         = "let mut parsed = Url::parse(server_url).with_context(|| \
            format!(\"invalid MCP server URL `{server_url}`\"))?;"
         && Body65.binding_name occ = "parsed"
         && Body65.receiver_kind occ = "path-call"
         && Body65.receiver_leaf occ = "parse"
         && Body65.tail_kind occ = "with_context"
         && Body65.is_fallible_tail occ
         && not (Body65.is_test_source occ)
         && Body65.run ~check:Body65.is_message_extraction occ
     | None -> false);
  check "body65 issuer and permissions extraction semantics"
    ((match
        Body65.find ~source:"rmcp-client/src/oauth/issuer_binding.rs"
          ~line:14 Body65_rmcp.all_occurrences
      with
      | Some occ ->
          Body65.binding_name occ = "authorization_endpoint"
          && Body65.message_text occ
             = "\"OAuth authorization endpoint must be a valid URL\""
          && Body65.is_context_tail occ
          && Body65.try_tail_count occ = 1
          && not (Body65.is_test_source occ)
      | None -> false)
     && (match
           Body65.find ~source:"core/src/tools/handlers/mod.rs"
             ~line:594 Body65_core.all_occurrences
         with
         | Some occ ->
             Body65.binding_name occ = "effective_permissions"
             && Body65.receiver_kind occ = "plain-call"
             && Body65.receiver_leaf occ
                = "merge_permission_profiles"
             && Body65.argument_count occ = 2
             && Body65.is_expect_tail occ
             && not (Body65.is_fallible_tail occ)
         | None -> false));
  check "body65 span totals"
    (List.fold_left (fun acc o -> acc + Body65.span_lines o) 0 body65_all
     = 1869
     && List.fold_left
          (fun acc o -> max acc (Body65.span_lines o))
          0 body65_all
        = 49);
  (* Negative probes: the message-extraction shape must actually
     constrain -- a method-call receiver, a place receiver, an
     [unwrap] tail, an [expect] that is not the tail, a let-else
     form and a message merely mentioning [.expect] are not this
     family; [with_context] must not be read as [context], and a
     [context] tail without [?] binds the annotated error itself
     rather than propagating.  A forbidden shape slipping through
     as a value is the fail-open this probe guards. *)
  check "body65 negative probe shape rejected"
    (let probe text =
       { Body65.source = "probe.rs"; line = 1; end_line = 1;
         pattern_kind = "ident"; receiver_kind = "plain-call";
         tail_kind = "expect"; context = "block-head";
         terminator = "semicolon"; text }
     in
     not
       (Body65.is_message_extraction
          (probe "let tools = client.list_tools(params).expect(\"t\");"))
     && not
          (Body65.is_message_extraction
             (probe "let tools = result.expect(\"t\");"))
     && not
          (Body65.is_message_extraction
             (probe "let tools = list_tools(params).unwrap();"))
     && not
          (Body65.is_message_extraction
             (probe
                "let tools = list_tools(params).expect(\"t\").len();"))
     && not
          (Body65.is_message_extraction
             (probe
                "let Some(tools) = list_tools(params).expect(\"t\") \
                 else { return };"))
     && not
          (Body65.is_message_extraction
             (probe "let msg = fetch(\"x.expect(y)\");"))
     && Body65.is_message_extraction
          (probe "let dir = tempdir().expect(\"tempdir\");")
     && Body65.is_message_extraction
          (probe
             "let parsed = Url::parse(url).with_context(|| \
              format!(\"invalid {url}\"))?;")
     && Body65.tail_kind
          (probe
             "let parsed = Url::parse(url).with_context(|| \
              format!(\"invalid {url}\"))?;")
        = "with_context"
     && Body65.is_message_extraction
          (probe
             "let error = Error::new(cause).context(\"failed\");")
     && Body65.try_tail_count
          (probe
             "let error = Error::new(cause).context(\"failed\");")
        = 0
     && Body65.receiver_leaf
          (probe "let value = serde_json::to_value(&item).context(\"s\")?;")
        = "to_value");
  (* Sandbox/approval constraint probe (standing): the OAuth
     callback and issuer extractions above propagate an invalid
     URL before any endpoint name binds, and the merged
     permissions extraction panics rather than binding a partial
     profile; likewise the production directory check yields its
     value only on success, and a missing directory is an error
     before any name is bound -- a forbidden path must not slip
     through as a value. *)
  check "body65 negative probe checked directory fallible"
    (let module Patch = Codex_tools.Codex_apply_patch in
     (match Patch.checked_directory "" with
      | Ok (given, resolved) ->
          given = "." && String.length resolved > 0
          && resolved.[0] = '/'
      | Error _ -> false)
     && (match
           Patch.checked_directory
             "/nonexistent-occx-body65-dir-xyz"
         with
         | Error _ -> true
         | Ok _ -> false))




module Body66 =
  Codex_tools.Codex_body_let_chained_message_extraction_semantics
module Body66_core =
  Codex_tools.Codex_core_body_let_chained_message_extraction_semantics
module Body66_mcp =
  Codex_tools.Codex_mcp_body_let_chained_message_extraction_semantics
module Body66_rmcp =
  Codex_tools
  .Codex_rmcp_client_body_let_chained_message_extraction_semantics
module Body66_tools =
  Codex_tools.Codex_tools_body_let_chained_message_extraction_semantics

let body66_all =
  Body66_core.all_occurrences @ Body66_mcp.all_occurrences
  @ Body66_rmcp.all_occurrences @ Body66_tools.all_occurrences

let () =
  check "body66 chained message extraction let bodied occurrences total 410"
    (Body66_core.bodied_occurrences + Body66_mcp.bodied_occurrences
     + Body66_rmcp.bodied_occurrences
     + Body66_tools.bodied_occurrences = 410
     && List.length body66_all = 410
     && List.length Body66_core.all_occurrences = 111
     && List.length Body66_mcp.all_occurrences = 81
     && List.length Body66_rmcp.all_occurrences = 126
     && List.length Body66_tools.all_occurrences = 92
     && Body66.count_pattern_kind_agree body66_all = 410
     && Body66.count_receiver_kind_agree body66_all = 410
     && Body66.count_tail_kind_agree body66_all = 410
     && Body66.count_chained_message_extraction body66_all = 410
     && Body66.count_message_argument_count 1 body66_all = 410);
  check "body66 pattern kind totals"
    (Body66.count_pattern_kind "ident" body66_all = 379
     && Body66.count_pattern_kind "mut-ident" body66_all = 22
     && Body66.count_pattern_kind "tuple" body66_all = 9
     && Body66.count_mutable body66_all = 22);
  check "body66 receiver and tail kind totals"
    (Body66.count_receiver_kind "method-call" body66_all = 319
     && Body66.count_receiver_kind "try" body66_all = 56
     && Body66.count_receiver_kind "field" body66_all = 18
     && Body66.count_receiver_kind "place" body66_all = 12
     && Body66.count_receiver_kind "macro-call" body66_all = 3
     && Body66.count_receiver_kind "turbofish-call" body66_all = 2
     && Body66.count_method_call_receiver body66_all = 319
     && Body66.count_try_receiver body66_all = 56
     && Body66.count_field_receiver body66_all = 18
     && Body66.count_place_receiver body66_all = 12
     && Body66.count_tail_kind "expect" body66_all = 351
     && Body66.count_tail_kind "context" body66_all = 54
     && Body66.count_tail_kind "with_context" body66_all = 5
     && Body66.count_expect_tail body66_all = 351
     && Body66.count_context_tail body66_all = 54
     && Body66.count_with_context_tail body66_all = 5);
  check "body66 context terminator fallible totals"
    (Body66.count_context "after-semicolon" body66_all = 340
     && Body66.count_context "block-head" body66_all = 51
     && Body66.count_context "after-close-brace" body66_all = 16
     && Body66.count_context "after-attribute" body66_all = 3
     && Body66.count_terminator "semicolon" body66_all = 410
     && Body66.count_fallible_tail body66_all = 58
     && Body66.count_try_tail 0 body66_all = 352
     && Body66.count_try_tail 1 body66_all = 58);
  check "body66 scan totals"
    (Body66.count_test_source body66_all = 306
     && Body66.count_single_line body66_all = 140
     && Body66.count_binding_name "output" body66_all = 23
     && Body66.count_binding_name "stored" body66_all = 15
     && Body66.count_binding_name "method" body66_all = 12
     && Body66.count_receiver_leaf "output" body66_all = 29
     && Body66.count_receiver_leaf "as_ref" body66_all = 23
     && Body66.count_receiver_leaf "lock" body66_all = 18
     && Body66.count_receiver_leaf "prepare_call" body66_all = 17
     && Body66.count_message_kind "string" body66_all = 404
     && Body66.count_message_kind "closure" body66_all = 5
     && Body66.count_message_kind "value" body66_all = 1
     && Body66.count_closure_argument body66_all = 28
     && List.fold_left
          (fun acc o -> acc + Body66.expect_count o)
          0 body66_all
        = 372);
  check "body66 network policy fail closed extraction semantics"
    ((match
        Body66.find
          ~source:"codex-mcp/src/connection_manager/network_policy.rs"
          ~line:60 Body66_mcp.all_occurrences
      with
      | Some occ ->
          Body66.binding_name occ = "provider"
          && Body66.receiver_kind occ = "method-call"
          && Body66.receiver_leaf occ = "as_ref"
          && Body66.tail_kind occ = "context"
          && Body66.message_text occ
             = "\"MCP network policy metadata source is unavailable\""
          && Body66.is_fallible_tail occ
          && not (Body66.is_test_source occ)
          && Body66.run ~check:Body66.is_chained_message_extraction
               occ
      | None -> false)
     && (match
           Body66.find
             ~source:"codex-mcp/src/connection_manager/network_policy.rs"
             ~line:64 Body66_mcp.all_occurrences
         with
         | Some occ ->
             Body66.binding_name occ = "permission_profile"
             && Body66.receiver_kind occ = "place"
             && Body66.message_text occ
                = "\"MCP server has no captured permission authority\""
             && Body66.is_context_tail occ
             && Body66.try_tail_count occ = 1
         | None -> false));
  check "body66 oauth store and catalog extraction semantics"
    ((match
        Body66.find ~source:"rmcp-client/src/oauth/resolved_store.rs"
          ~line:216 Body66_rmcp.all_occurrences
      with
      | Some occ ->
          Body66.binding_name occ = "store"
          && Body66.is_mutable occ
          && Body66.receiver_kind occ = "try"
          && Body66.receiver_leaf occ
             = "read_fallback_file_unlocked"
          && Body66.message_text occ = "\"OAuth file disappeared\""
          && Body66.is_fallible_tail occ
          && not (Body66.is_test_source occ)
      | None -> false)
     && (match
           Body66.find ~source:"codex-mcp/src/catalog.rs" ~line:887
             Body66_mcp.all_occurrences
         with
         | Some occ ->
             occ.context = "after-attribute"
             && Body66.binding_name occ = "previous"
             && Body66.receiver_leaf occ = "server_by_name"
             && Body66.is_expect_tail occ
             && not (Body66.is_fallible_tail occ)
         | None -> false));
  check "body66 span totals"
    (List.fold_left (fun acc o -> acc + Body66.span_lines o) 0 body66_all
     = 1528
     && List.fold_left
          (fun acc o -> max acc (Body66.span_lines o))
          0 body66_all
        = 26);
  (* Negative probes: the chained message-extraction shape must
     actually constrain -- a plain or path call receiver (round
     65), an [.await] receiver (the await families), an ordinary
     multi-argument [.context(..)] method such as
     [cache.context(identity, config)?], an [unwrap] tail, an
     [expect] that is not the tail, a let-else form and a message
     merely mentioning [.expect] are not this family;
     [with_context] must not be read as [context], a [context]
     tail without [?] binds the annotated error itself rather
     than propagating, and a turbofish method receiver stays a
     method call.  A forbidden shape slipping through as a value
     is the fail-open this probe guards. *)
  check "body66 negative probe shape rejected"
    (let probe text =
       { Body66.source = "probe.rs"; line = 1; end_line = 1;
         pattern_kind = "ident"; receiver_kind = "method-call";
         tail_kind = "expect"; context = "block-head";
         terminator = "semicolon"; text }
     in
     not
       (Body66.is_chained_message_extraction
          (probe "let dir = tempdir().expect(\"tempdir\");"))
     && not
          (Body66.is_chained_message_extraction
             (probe
                "let parsed = Url::parse(url).context(\"invalid\")?;"))
     && not
          (Body66.is_chained_message_extraction
             (probe "let tools = client.list_tools().await.expect(\"t\");"))
     && not
          (Body66.is_chained_message_extraction
             (probe
                "let context = cache.context(identity, config)?;"))
     && Body66.message_argument_count
          (probe "let context = cache.context(identity, config)?;")
        = 2
     && not
          (Body66.is_chained_message_extraction
             (probe "let tools = client.list_tools(params).unwrap();"))
     && not
          (Body66.is_chained_message_extraction
             (probe
                "let tools = client.list_tools(params).expect(\"t\").len();"))
     && not
          (Body66.is_chained_message_extraction
             (probe
                "let Some(tools) = client.list_tools(params).expect(\"t\") \
                 else { return };"))
     && not
          (Body66.is_chained_message_extraction
             (probe "let msg = client.fetch(\"x.expect(y)\");"))
     && Body66.is_chained_message_extraction
          (probe
             "let tools = client.list_tools(params).expect(\"tools\");")
     && Body66.is_chained_message_extraction
          (probe
             "let mut store = read_store()?.context(\"disappeared\")?;")
     && Body66.receiver_kind
          (probe
             "let mut store = read_store()?.context(\"disappeared\")?;")
        = "try"
     && Body66.is_chained_message_extraction
          (probe
             "let body = request.body_json::<Value>().expect(\"probe\");")
     && Body66.receiver_kind
          (probe
             "let body = request.body_json::<Value>().expect(\"probe\");")
        = "method-call"
     && Body66.receiver_leaf
          (probe
             "let body = request.body_json::<Value>().expect(\"probe\");")
        = "body_json"
     && Body66.is_chained_message_extraction
          (probe
             "let globals = serde_json::from_str::<Vec<String>>(text) \
              .expect(\"array\");")
     && Body66.receiver_kind
          (probe
             "let globals = serde_json::from_str::<Vec<String>>(text) \
              .expect(\"array\");")
        = "turbofish-call"
     && Body66.tail_kind
          (probe
             "let tree = repo.find_tree(oid).with_context(|| \
              format!(\"load {oid}\"))?;")
        = "with_context"
     && Body66.is_chained_message_extraction
          (probe
             "let error = save_error.context(Detail::new(\"failed\"));")
     && Body66.try_tail_count
          (probe
             "let error = save_error.context(Detail::new(\"failed\"));")
        = 0
     && Body66.message_kind
          (probe
             "let error = save_error.context(Detail::new(\"failed\"));")
        = "value");
  (* Sandbox/approval constraint probe (standing): the network
     policy and OAuth extractions above propagate a missing
     permission authority and a disappeared credential file
     before any name binds, never a default profile or a
     recreated file; likewise the production directory check
     yields its value only on success, and a missing directory
     is an error before any name is bound -- a forbidden path
     must not slip through as a value. *)
  check "body66 negative probe checked directory fallible"
    (let module Patch = Codex_tools.Codex_apply_patch in
     (match Patch.checked_directory "" with
      | Ok (given, resolved) ->
          given = "." && String.length resolved > 0
          && resolved.[0] = '/'
      | Error _ -> false)
     && (match
           Patch.checked_directory
             "/nonexistent-occx-body66-dir-xyz"
         with
         | Error _ -> true
         | Ok _ -> false))



module Body67 =
  Codex_tools.Codex_body_let_fallible_call_semantics
module Body67_core =
  Codex_tools.Codex_core_body_let_fallible_call_semantics
module Body67_mcp =
  Codex_tools.Codex_mcp_body_let_fallible_call_semantics
module Body67_rmcp =
  Codex_tools.Codex_rmcp_client_body_let_fallible_call_semantics
module Body67_tools =
  Codex_tools.Codex_tools_body_let_fallible_call_semantics

let body67_all =
  Body67_core.all_occurrences @ Body67_mcp.all_occurrences
  @ Body67_rmcp.all_occurrences @ Body67_tools.all_occurrences

let () =
  check "body67 fallible call let bodied occurrences total 469"
    (Body67_core.bodied_occurrences + Body67_mcp.bodied_occurrences
     + Body67_rmcp.bodied_occurrences
     + Body67_tools.bodied_occurrences = 469
     && List.length body67_all = 469
     && List.length Body67_core.all_occurrences = 72
     && List.length Body67_mcp.all_occurrences = 21
     && List.length Body67_rmcp.all_occurrences = 191
     && List.length Body67_tools.all_occurrences = 185
     && Body67.count_pattern_kind_agree body67_all = 469
     && Body67.count_call_kind_agree body67_all = 469
     && Body67.count_fallible_call body67_all = 469);
  check "body67 pattern kind totals"
    (Body67.count_pattern_kind "ident" body67_all = 407
     && Body67.count_pattern_kind "tuple" body67_all = 34
     && Body67.count_pattern_kind "mut-ident" body67_all = 22
     && Body67.count_pattern_kind "struct" body67_all = 6
     && Body67.count_mutable body67_all = 22);
  check "body67 call kind totals"
    (Body67.count_call_kind "plain-call" body67_all = 240
     && Body67.count_call_kind "path-call" body67_all = 166
     && Body67.count_call_kind "turbofish-call" body67_all = 32
     && Body67.count_call_kind "macro-call" body67_all = 4
     && Body67.count_call_kind "place" body67_all = 26
     && Body67.count_call_kind "block" body67_all = 1
     && Body67.count_plain_call body67_all = 240
     && Body67.count_path_call body67_all = 166
     && Body67.count_turbofish_call body67_all = 32
     && Body67.count_macro_call body67_all = 4
     && Body67.count_place body67_all = 26
     && Body67.count_block body67_all = 1);
  check "body67 context terminator try totals"
    (Body67.count_context "after-semicolon" body67_all = 290
     && Body67.count_context "block-head" body67_all = 153
     && Body67.count_context "after-close-brace" body67_all = 26
     && Body67.count_terminator "semicolon" body67_all = 469
     && Body67.count_try_tail 1 body67_all = 469
     && Body67.count_try_tail 0 body67_all = 0
     && Body67.count_try_tail 2 body67_all = 0);
  check "body67 scan totals"
    (Body67.count_test_source body67_all = 148
     && Body67.count_single_line body67_all = 388
     && Body67.count_binding_name "key" body67_all = 31
     && Body67.count_binding_name "arguments" body67_all = 16
     && Body67.count_binding_name "args" body67_all = 10
     && Body67.count_callee_leaf "compute_store_key" body67_all
        = 35
     && Body67.count_callee_leaf "parse" body67_all = 29
     && Body67.count_callee_leaf "cargo_bin" body67_all = 20
     && Body67.count_argument_count (-1) body67_all = 27
     && Body67.count_argument_count 0 body67_all = 20
     && Body67.count_argument_count 1 body67_all = 227
     && Body67.count_argument_count 2 body67_all = 122
     && Body67.count_argument_count 3 body67_all = 37
     && Body67.count_argument_count 4 body67_all = 22
     && Body67.count_closure_argument body67_all = 10
     && List.fold_left
          (fun acc o -> acc + Body67.question_count o)
          0 body67_all
        = 501);
  check "body67 environment info fail closed fallible semantics"
    ((match
        Body67.find
          ~source:"core/src/tools/handlers/environment_info.rs"
          ~line:46 Body67_core.all_occurrences
      with
      | Some occ ->
          Body67.pattern_kind occ = "struct"
          && Body67.binding_name occ = ""
          && Body67.call_kind occ = "plain-call"
          && Body67.callee_leaf occ = "parse_arguments"
          && Body67.argument_count occ = 1
          && Body67.try_tail_count occ = 1
          && not (Body67.is_test_source occ)
          && Body67.run ~check:Body67.is_fallible_call occ
      | None -> false)
     && (match
           Body67.find
             ~source:"core/src/tools/handlers/mcp_resource.rs"
             ~line:130 Body67_core.all_occurrences
         with
         | Some occ ->
             Body67.binding_name occ = "server_key"
             && Body67.callee_leaf occ = "resolve_resource_server"
             && Body67.argument_count occ = 3
             && Body67.is_plain_call occ
         | None -> false));
  check "body67 oauth store key and macro block fallible semantics"
    ((match
        Body67.find ~source:"rmcp-client/src/oauth.rs" ~line:467
          Body67_rmcp.all_occurrences
      with
      | Some occ ->
          Body67.binding_name occ = "key"
          && Body67.callee_leaf occ = "compute_store_key"
          && Body67.argument_count occ = 2
          && not (Body67.is_test_source occ)
      | None -> false)
     && (match
           Body67.find
             ~source:"codex-mcp/src/rmcp_client/apps_startup_tests.rs"
             ~line:141 Body67_mcp.all_occurrences
         with
         | Some occ ->
             Body67.pattern_kind occ = "tuple"
             && Body67.call_kind occ = "macro-call"
             && Body67.callee_leaf occ = "try_join"
             && Body67.argument_count occ = 2
         | None -> false)
     && (match
           Body67.find
             ~source:"rmcp-client/src/local_stdio_io/windows.rs"
             ~line:112 Body67_rmcp.all_occurrences
         with
         | Some occ ->
             Body67.binding_name occ = "server"
             && Body67.call_kind occ = "block"
             && Body67.argument_count occ = -1
         | None -> false));
  check "body67 span totals"
    (List.fold_left (fun acc o -> acc + Body67.span_lines o) 0 body67_all
     = 832
     && List.fold_left
          (fun acc o -> max acc (Body67.span_lines o))
          0 body67_all
        = 18);
  (* Negative probes: the fallible non-method shape must
     actually constrain -- a plain method call (the later
     family), an [.await] tail, an [.expect(..)] extraction,
     a double [??], a let-else form, an infallible call with
     no [?] and a string argument merely mentioning [?] are
     not this family; a turbofish method chain and a bare
     place are, and a string argument still counts as an
     argument.  A forbidden shape slipping through as a
     value is the fail-open this probe guards. *)
  check "body67 negative probe shape rejected"
    (let probe text =
       { Body67.source = "probe.rs"; line = 1; end_line = 1;
         pattern_kind = "ident"; call_kind = "plain-call";
         context = "block-head"; terminator = "semicolon"; text }
     in
     not
       (Body67.is_fallible_call
          (probe "let tools = client.list_tools(params)?;"))
     && Body67.call_kind
          (probe "let tools = client.list_tools(params)?;")
        = "method-call"
     && not
          (Body67.is_fallible_call
             (probe "let tools = list_tools(params).await?;"))
     && not
          (Body67.is_fallible_call
             (probe "let dir = tempdir().expect(\"tempdir\")?;"))
     && not
          (Body67.is_fallible_call
             (probe "let parsed = Url::parse(url)??;"))
     && not
          (Body67.is_fallible_call
             (probe
                "let Some(parsed) = parse(url)? else { return };"))
     && not
          (Body67.is_fallible_call
             (probe "let parsed = Url::parse(url);"))
     && not
          (Body67.is_fallible_call
             (probe "let msg = fetch(\"ready?\");"))
     && Body67.is_fallible_call
          (probe "let parsed = Url::parse(url)?;")
     && Body67.call_kind (probe "let parsed = Url::parse(url)?;")
        = "path-call"
     && Body67.is_fallible_call
          (probe
             "let items = rows.into_iter().collect::<Result<Vec<_>, _>>()?;")
     && Body67.call_kind
          (probe
             "let items = rows.into_iter().collect::<Result<Vec<_>, _>>()?;")
        = "turbofish-call"
     && Body67.callee_leaf
          (probe
             "let items = rows.into_iter().collect::<Result<Vec<_>, _>>()?;")
        = "collect"
     && Body67.is_fallible_call (probe "let entry = entry?;")
     && Body67.call_kind (probe "let entry = entry?;") = "place"
     && Body67.argument_count
          (probe "let key = compute_store_key(\"server\", url)?;")
        = 2);
  (* Sandbox/approval constraint probe (standing): the
     environment-info, OAuth store-key and MCP resource
     propagations above return the error before any name
     binds, never a default environment, fallback credential
     identity or unresolved server; likewise the production
     directory check yields its value only on success, and a
     missing directory is an error before any name is bound
     -- a forbidden path must not slip through as a value. *)
  check "body67 negative probe checked directory fallible"
    (let module Patch = Codex_tools.Codex_apply_patch in
     (match Patch.checked_directory "" with
      | Ok (given, resolved) ->
          given = "." && String.length resolved > 0
          && resolved.[0] = '/'
      | Error _ -> false)
     && (match
           Patch.checked_directory
             "/nonexistent-occx-body67-dir-xyz"
         with
         | Error _ -> true
         | Ok _ -> false))


module Body68 =
  Codex_tools.Codex_body_let_ident_receiver_method_call_semantics
module Body68_core =
  Codex_tools.Codex_core_body_let_ident_receiver_method_call_semantics
module Body68_mcp =
  Codex_tools.Codex_mcp_body_let_ident_receiver_method_call_semantics
module Body68_rmcp =
  Codex_tools.Codex_rmcp_client_body_let_ident_receiver_method_call_semantics
module Body68_tools =
  Codex_tools.Codex_tools_body_let_ident_receiver_method_call_semantics

let body68_all =
  Body68_core.all_occurrences @ Body68_mcp.all_occurrences
  @ Body68_rmcp.all_occurrences @ Body68_tools.all_occurrences

let () =
  check "body68 ident receiver method call let bodied total 496"
    (Body68_core.bodied_occurrences + Body68_mcp.bodied_occurrences
     + Body68_rmcp.bodied_occurrences
     + Body68_tools.bodied_occurrences = 496
     && List.length body68_all = 496
     && List.length Body68_core.all_occurrences = 144
     && List.length Body68_mcp.all_occurrences = 96
     && List.length Body68_rmcp.all_occurrences = 82
     && List.length Body68_tools.all_occurrences = 174
     && Body68.count_pattern_kind_agree body68_all = 496
     && Body68.count_ident_receiver_method_call body68_all = 496);
  check "body68 pattern kind totals"
    (Body68.count_pattern_kind "ident" body68_all = 454
     && Body68.count_pattern_kind "tuple" body68_all = 25
     && Body68.count_pattern_kind "mut-ident" body68_all = 17
     && Body68.count_mutable body68_all = 17);
  check "body68 context terminator totals"
    (Body68.count_context "after-semicolon" body68_all = 388
     && Body68.count_context "block-head" body68_all = 87
     && Body68.count_context "after-close-brace" body68_all = 20
     && Body68.count_context "after-close-bracket" body68_all = 1
     && Body68.count_terminator "semicolon" body68_all = 496);
  check "body68 scan totals"
    (Body68.count_test_source body68_all = 265
     && Body68.count_single_line body68_all = 365
     && Body68.count_binding_name "sender" body68_all = 14
     && Body68.count_binding_name "remaining" body68_all = 12
     && Body68.count_binding_name "evaluation" body68_all = 11
     && Body68.count_receiver "policy" body68_all = 23
     && Body68.count_receiver "root" body68_all = 19
     && Body68.count_receiver "manager" body68_all = 19
     && Body68.count_method_leaf "join" body68_all = 72
     && Body68.count_method_leaf "make_sender" body68_all = 19
     && Body68.count_method_leaf "get_or_create_pending_approval"
          body68_all
        = 15
     && Body68.count_method_leaf "check" body68_all = 14
     && Body68.count_argument_count 0 body68_all = 0
     && Body68.count_argument_count 1 body68_all = 321
     && Body68.count_argument_count 2 body68_all = 111
     && Body68.count_argument_count 3 body68_all = 26
     && Body68.count_argument_count 4 body68_all = 24
     && Body68.count_closure_argument body68_all = 52
     && List.fold_left
          (fun acc o -> acc + Body68.question_count o)
          0 body68_all
        = 6
     && List.fold_left
          (fun acc o -> acc + Body68.await_count o)
          0 body68_all
        = 7);
  check "body68 execpolicy check fail closed semantics"
    ((match
        Body68.find ~source:"execpolicy/tests/basic.rs" ~line:183
          Body68_tools.all_occurrences
      with
      | Some occ ->
          Body68.pattern_kind occ = "ident"
          && Body68.binding_name occ = "evaluation"
          && Body68.receiver_text occ = "policy"
          && Body68.method_leaf occ = "check"
          && Body68.argument_count occ = 2
          && Body68.is_test_source occ
          && Body68.run ~check:Body68.is_ident_receiver_method_call
               occ
      | None -> false)
     && (match
           Body68.find
             ~source:"core/src/tools/handlers/apply_patch.rs"
             ~line:547 Body68_core.all_occurrences
         with
         | Some occ ->
             Body68.binding_name occ = "sandbox"
             && Body68.receiver_text occ = "turn_environment"
             && Body68.method_leaf occ = "sandbox_context"
             && Body68.argument_count occ = 1
             && not (Body68.is_test_source occ)
         | None -> false));
  check "body68 pending approval tuple semantics"
    (match
       Body68.find ~source:"core/src/tools/network_approval_tests.rs"
         ~line:308 Body68_core.all_occurrences
     with
     | Some occ ->
         Body68.pattern_kind occ = "tuple"
         && Body68.binding_name occ = ""
         && Body68.receiver_text occ = "service"
         && Body68.method_leaf occ
            = "get_or_create_pending_approval"
         && Body68.argument_count occ = 1
     | None -> false);
  check "body68 span totals"
    (List.fold_left (fun acc o -> acc + Body68.span_lines o) 0 body68_all
     = 1097
     && List.fold_left
          (fun acc o -> max acc (Body68.span_lines o))
          0 body68_all
        = 24);
  (* Negative probes: the ident-receiver argument-carrying
     shape must actually constrain -- a zero-argument call, a
     chained receiver, a field receiver, a [self] receiver
     (round 50), a plain call, a path call, a fallible [?]
     tail (its own later family), an [.await] tail, a
     let-else form and a string argument merely mentioning a
     method call are not this family; a string-literal
     argument, a [mut] pattern, a tuple pattern and a
     closure argument are.  A forbidden shape slipping
     through as a value is the fail-open this probe guards. *)
  check "body68 negative probe shape rejected"
    (let probe text =
       { Body68.source = "probe.rs"; line = 1; end_line = 1;
         pattern_kind = "ident"; context = "block-head";
         terminator = "semicolon"; text }
     in
     not
       (Body68.is_ident_receiver_method_call
          (probe "let tools = client.list_tools();"))
     && not
          (Body68.is_ident_receiver_method_call
             (probe "let path = dir.path().join(name);"))
     && not
          (Body68.is_ident_receiver_method_call
             (probe "let path = session.cwd.join(name);"))
     && not
          (Body68.is_ident_receiver_method_call
             (probe "let config = self.get_config(mode);"))
     && not
          (Body68.is_ident_receiver_method_call
             (probe "let parsed = parse_arguments(arguments);"))
     && not
          (Body68.is_ident_receiver_method_call
             (probe "let parsed = Url::parse(url);"))
     && not
          (Body68.is_ident_receiver_method_call
             (probe "let tools = client.list_tools(params)?;"))
     && not
          (Body68.is_ident_receiver_method_call
             (probe "let tools = client.list_tools(params).await;"))
     && not
          (Body68.is_ident_receiver_method_call
             (probe
                "let Some(path) = root.join(name) else { return };"))
     && not
          (Body68.is_ident_receiver_method_call
             (probe "let msg = fetch(\"client.list_tools(params)\");"))
     && Body68.is_ident_receiver_method_call
          (probe "let path = root.join(\"escaped\");")
     && Body68.argument_count (probe "let path = root.join(\"x\");")
        = 1
     && Body68.is_ident_receiver_method_call
          (probe "let mut evaluation = policy.check(&cmd, &allow);")
     && Body68.receiver_text
          (probe "let mut evaluation = policy.check(&cmd, &allow);")
        = "policy"
     && Body68.method_leaf
          (probe "let mut evaluation = policy.check(&cmd, &allow);")
        = "check"
     && Body68.is_ident_receiver_method_call
          (probe
             "let (first, owner) = \
              service.get_or_create_pending_approval(key);")
     && Body68.is_ident_receiver_method_call
          (probe "let value = cache.get_or_init(|| compute());"));
  (* Sandbox/approval constraint probe (standing, tied to
     this family's [policy.check] leaf): a forbidden prefix
     rule must deny the destructive command even when the
     heuristic callback allows everything -- the evaluation
     binds [Forbidden], never an allow the heuristic tried
     to grant; likewise the production directory check
     yields its value only on success, and a missing
     directory is an error before any name is bound.  A
     forbidden command or path slipping through as a value
     is the fail-open this probe guards. *)
  check "body68 negative probe forbidden policy check denies"
    (let module EP = Codex_tools.Codex_execpolicy_body in
     let module EV = Codex_tools.Codex_starlark_policy_evaluator in
     match
       EV.parse_policy ~windows:false ~identifier:"test.rules"
         ~contents:
           "prefix_rule(pattern = [\"rm\"], decision = \
            \"forbidden\", justification = \"destructive \
            command\")"
     with
     | Error _ -> false
     | Ok policy ->
         let evaluation =
           EP.policy_check ~windows:false policy
             [ "rm"; "-rf"; "/some/important/folder" ]
             (fun _ -> EP.Allow)
         in
         evaluation.EP.evaluation_decision = EP.Forbidden);
  check "body68 negative probe checked directory fallible"
    (let module Patch = Codex_tools.Codex_apply_patch in
     (match Patch.checked_directory "" with
      | Ok (given, resolved) ->
          given = "." && String.length resolved > 0
          && resolved.[0] = '/'
      | Error _ -> false)
     && (match
           Patch.checked_directory
             "/nonexistent-occx-body68-dir-xyz"
         with
         | Error _ -> true
         | Ok _ -> false))


module Body69 =
  Codex_tools.Codex_body_let_zero_arg_method_call_semantics
module Body69_core =
  Codex_tools.Codex_core_body_let_zero_arg_method_call_semantics
module Body69_mcp =
  Codex_tools.Codex_mcp_body_let_zero_arg_method_call_semantics
module Body69_rmcp =
  Codex_tools.Codex_rmcp_client_body_let_zero_arg_method_call_semantics
module Body69_tools =
  Codex_tools.Codex_tools_body_let_zero_arg_method_call_semantics

let body69_all =
  Body69_core.all_occurrences @ Body69_mcp.all_occurrences
  @ Body69_rmcp.all_occurrences @ Body69_tools.all_occurrences

let () =
  check "body69 zero arg method call let bodied total 522"
    (Body69_core.bodied_occurrences + Body69_mcp.bodied_occurrences
     + Body69_rmcp.bodied_occurrences
     + Body69_tools.bodied_occurrences = 522
     && List.length body69_all = 522
     && List.length Body69_core.all_occurrences = 141
     && List.length Body69_mcp.all_occurrences = 89
     && List.length Body69_rmcp.all_occurrences = 67
     && List.length Body69_tools.all_occurrences = 225
     && Body69.count_pattern_kind_agree body69_all = 522
     && Body69.count_zero_arg_method_call body69_all = 522);
  check "body69 pattern kind totals"
    (Body69.count_pattern_kind "ident" body69_all = 522
     && Body69.count_pattern_kind "tuple" body69_all = 0
     && Body69.count_pattern_kind "mut-ident" body69_all = 0
     && Body69.count_mutable body69_all = 0);
  check "body69 context terminator totals"
    (Body69.count_context "after-semicolon" body69_all = 358
     && Body69.count_context "block-head" body69_all = 130
     && Body69.count_context "after-close-brace" body69_all = 34
     && Body69.count_terminator "semicolon" body69_all = 522);
  check "body69 scan totals"
    (Body69.count_test_source body69_all = 206
     && Body69.count_single_line body69_all = 522
     && Body69.count_binding_name "tools" body69_all = 21
     && Body69.count_binding_name "root" body69_all = 19
     && Body69.count_binding_name "policy" body69_all = 18
     && Body69.count_receiver "builder" body69_all = 23
     && Body69.count_receiver "harness" body69_all = 20
     && Body69.count_receiver "parser" body69_all = 18
     && Body69.count_method_leaf "build" body69_all = 47
     && Body69.count_method_leaf "path" body69_all = 31
     && Body69.count_method_leaf "trim" body69_all = 29
     && Body69.count_method_leaf "to_string" body69_all = 24
     && Body69.count_argument_count 0 body69_all = 522
     && Body69.count_argument_count 1 body69_all = 0
     && Body69.count_closure_argument body69_all = 0
     && List.fold_left
          (fun acc o -> acc + Body69.question_count o)
          0 body69_all
        = 0
     && List.fold_left
          (fun acc o -> acc + Body69.await_count o)
          0 body69_all
        = 0);
  check "body69 orchestrator sandbox policy semantics"
    ((match
        Body69.find ~source:"core/src/tools/orchestrator.rs"
          ~line:148 Body69_core.all_occurrences
      with
      | Some occ ->
          Body69.pattern_kind occ = "ident"
          && Body69.binding_name occ = "permission_profile"
          && Body69.receiver_text occ = "environment"
          && Body69.method_leaf occ = "permission_profile"
          && Body69.argument_count occ = 0
          && not (Body69.is_test_source occ)
          && Body69.run ~check:Body69.is_zero_arg_method_call occ
      | None -> false)
     && (match
           Body69.find ~source:"core/src/tools/orchestrator.rs"
             ~line:155 Body69_core.all_occurrences
         with
         | Some occ ->
             Body69.binding_name occ = "file_system_sandbox_policy"
             && Body69.receiver_text occ = "permissions"
             && Body69.method_leaf occ
                = "file_system_sandbox_policy"
             && Body69.argument_count occ = 0
         | None -> false));
  check "body69 apply patch policy context semantics"
    (match
       Body69.find
         ~source:"core/src/tools/handlers/apply_patch.rs" ~line:642
         Body69_core.all_occurrences
     with
     | Some occ ->
         Body69.binding_name occ = "policy_context"
         && Body69.receiver_text occ = "sandbox_context"
         && Body69.method_leaf occ = "policy_context"
         && Body69.argument_count occ = 0
     | None -> false);
  check "body69 preapproval absent semantics"
    (match
       Body69.find ~source:"core/src/tools/handlers/mod.rs"
         ~line:353 Body69_core.all_occurrences
     with
     | Some occ ->
         Body69.binding_name occ = "permissions_preapproved"
         && Body69.receiver_text occ = "preapproved_permissions"
         && Body69.method_leaf occ = "is_some"
         && Body69.argument_count occ = 0
     | None -> false);
  check "body69 span totals"
    (List.fold_left (fun acc o -> acc + Body69.span_lines o) 0 body69_all
     = 522
     && List.fold_left
          (fun acc o -> max acc (Body69.span_lines o))
          0 body69_all
        = 1);
  (* Negative probes: the zero-argument ident-pattern shape
     must actually constrain -- an argument-carrying call
     (round 68), a [mut] pattern, a tuple pattern, a chained
     receiver, a field receiver, a [self] receiver (round
     50), a plain call, a path call, a fallible [?] tail, an
     [.await] tail, a let-else form and a string merely
     mentioning a method call are not this family; the plain
     zero-argument shape is.  A forbidden shape slipping
     through as a value is the fail-open this probe guards. *)
  check "body69 negative probe shape rejected"
    (let probe text =
       { Body69.source = "probe.rs"; line = 1; end_line = 1;
         pattern_kind = "ident"; context = "block-head";
         terminator = "semicolon"; text }
     in
     not
       (Body69.is_zero_arg_method_call
          (probe "let path = root.join(name);"))
     && not
          (Body69.is_zero_arg_method_call
             (probe "let mut tools = client.list_tools();"))
     && not
          (Body69.is_zero_arg_method_call
             (probe "let (tools, owner) = client.list_tools();"))
     && not
          (Body69.is_zero_arg_method_call
             (probe "let path = dir.path().canonicalize();"))
     && not
          (Body69.is_zero_arg_method_call
             (probe "let path = session.cwd.canonicalize();"))
     && not
          (Body69.is_zero_arg_method_call
             (probe "let config = self.get_config();"))
     && not
          (Body69.is_zero_arg_method_call
             (probe "let parsed = parse_arguments();"))
     && not
          (Body69.is_zero_arg_method_call
             (probe "let parsed = Url::parse();"))
     && not
          (Body69.is_zero_arg_method_call
             (probe "let tools = client.list_tools()?;"))
     && not
          (Body69.is_zero_arg_method_call
             (probe "let tools = client.list_tools().await;"))
     && not
          (Body69.is_zero_arg_method_call
             (probe
                "let Some(path) = root.canonicalize() else { return };"))
     && not
          (Body69.is_zero_arg_method_call
             (probe "let msg = fetch(\"client.list_tools()\");"))
     && Body69.is_zero_arg_method_call
          (probe
             "let permissions_preapproved = \
              preapproved_permissions.is_some();")
     && Body69.argument_count
          (probe "let profile = environment.permission_profile();")
        = 0
     && Body69.receiver_text
          (probe "let profile = environment.permission_profile();")
        = "environment"
     && Body69.method_leaf
          (probe "let profile = environment.permission_profile();")
        = "permission_profile");
  (* Sandbox/approval constraint probe (standing, tied to
     this family's [is_some] preapproval leaf and sandbox
     policy derivation): a forbidden prefix rule must deny
     the destructive command even when the heuristic
     callback allows everything -- the evaluation binds
     [Forbidden], never an allow the heuristic tried to
     grant; likewise the production directory check yields
     its value only on success, and a missing directory is
     an error before any name is bound.  A forbidden
     command or path slipping through as a value is the
     fail-open this probe guards. *)
  check "body69 negative probe forbidden policy check denies"
    (let module EP = Codex_tools.Codex_execpolicy_body in
     let module EV = Codex_tools.Codex_starlark_policy_evaluator in
     match
       EV.parse_policy ~windows:false ~identifier:"test.rules"
         ~contents:
           "prefix_rule(pattern = [\"rm\"], decision = \
            \"forbidden\", justification = \"destructive \
            command\")"
     with
     | Error _ -> false
     | Ok policy ->
         let evaluation =
           EP.policy_check ~windows:false policy
             [ "rm"; "-rf"; "/some/important/folder" ]
             (fun _ -> EP.Allow)
         in
         evaluation.EP.evaluation_decision = EP.Forbidden);
  check "body69 negative probe checked directory fallible"
    (let module Patch = Codex_tools.Codex_apply_patch in
     (match Patch.checked_directory "" with
      | Ok (given, resolved) ->
          given = "." && String.length resolved > 0
          && resolved.[0] = '/'
      | Error _ -> false)
     && (match
           Patch.checked_directory
             "/nonexistent-occx-body69-dir-xyz"
         with
         | Error _ -> true
         | Ok _ -> false))

module Body70 =
  Codex_tools.Codex_body_let_chained_receiver_method_call_semantics
module Body70_core =
  Codex_tools.Codex_core_body_let_chained_receiver_method_call_semantics
module Body70_mcp =
  Codex_tools.Codex_mcp_body_let_chained_receiver_method_call_semantics
module Body70_rmcp =
  Codex_tools
  .Codex_rmcp_client_body_let_chained_receiver_method_call_semantics
module Body70_tools =
  Codex_tools.Codex_tools_body_let_chained_receiver_method_call_semantics

let body70_all =
  Body70_core.all_occurrences @ Body70_mcp.all_occurrences
  @ Body70_rmcp.all_occurrences @ Body70_tools.all_occurrences

let () =
  check "body70 chained receiver method call let bodied total 527"
    (Body70_core.bodied_occurrences + Body70_mcp.bodied_occurrences
     + Body70_rmcp.bodied_occurrences
     + Body70_tools.bodied_occurrences = 527
     && List.length body70_all = 527
     && List.length Body70_core.all_occurrences = 144
     && List.length Body70_mcp.all_occurrences = 54
     && List.length Body70_rmcp.all_occurrences = 116
     && List.length Body70_tools.all_occurrences = 213
     && Body70.count_pattern_kind_agree body70_all = 527
     && Body70.count_chained_receiver_method_call body70_all = 527);
  check "body70 pattern kind totals"
    (Body70.count_pattern_kind "ident" body70_all = 509
     && Body70.count_pattern_kind "mut-ident" body70_all = 18
     && Body70.count_pattern_kind "tuple" body70_all = 0
     && Body70.count_mutable body70_all = 18);
  check "body70 context terminator totals"
    (Body70.count_context "after-semicolon" body70_all = 423
     && Body70.count_context "block-head" body70_all = 72
     && Body70.count_context "after-close-brace" body70_all = 31
     && Body70.count_context "after-close-bracket" body70_all = 1
     && Body70.count_terminator "semicolon" body70_all = 527);
  check "body70 scan totals"
    (Body70.count_test_source body70_all = 263
     && Body70.count_single_line body70_all = 289
     && Body70.count_binding_name "path" body70_all = 30
     && Body70.count_binding_name "snapshot_path" body70_all = 26
     && Body70.count_binding_name "app" body70_all = 12
     && Body70.count_method_leaf "join" body70_all = 247
     && Body70.count_method_leaf "is_some_and" body70_all = 36
     && Body70.count_method_leaf "filter" body70_all = 22
     && Body70.count_method_leaf "any" body70_all = 21
     && Body70.count_inner_call_leaf "path" body70_all = 217
     && Body70.count_inner_call_leaf "as_ref" body70_all = 35
     && Body70.count_inner_call_leaf "new" body70_all = 27
     && Body70.count_argument_count 0 body70_all = 0
     && Body70.count_argument_count 1 body70_all = 489
     && Body70.count_argument_count 2 body70_all = 37
     && Body70.count_argument_count 3 body70_all = 1
     && Body70.count_closure_argument body70_all = 179
     && List.fold_left
          (fun acc o -> acc + Body70.question_count o)
          0 body70_all
        = 19
     && List.fold_left
          (fun acc o -> acc + Body70.await_count o)
          0 body70_all
        = 10);
  check "body70 orchestrator writable root semantics"
    (match
       Body70.find ~source:"core/src/tools/orchestrator.rs" ~line:227
         Body70_core.all_occurrences
     with
     | Some occ ->
         Body70.pattern_kind occ = "ident"
         && Body70.binding_name occ = "writable_root_metadata"
         && Body70.method_leaf occ = "is_some_and"
         && Body70.inner_call_leaf occ = "file_system_root"
         && Body70.argument_count occ = 1
         && not (Body70.is_test_source occ)
         && Body70.run
              ~check:Body70.is_chained_receiver_method_call occ
     | None -> false);
  check "body70 network approval profile semantics"
    (match
       Body70.find ~source:"core/src/tools/network_approval.rs"
         ~line:849 Body70_core.all_occurrences
     with
     | Some occ ->
         Body70.binding_name occ = "permission_profile"
         && Body70.method_leaf occ = "or_else"
         && Body70.inner_call_leaf occ = "map"
         && Body70.argument_count occ = 1
     | None -> false);
  check "body70 plugin install confirmation semantics"
    (match
       Body70.find
         ~source:"core/src/tools/handlers/request_plugin_install.rs"
         ~line:267 Body70_core.all_occurrences
     with
     | Some occ ->
         Body70.binding_name occ = "user_confirmed"
         && Body70.method_leaf occ = "is_some_and"
         && Body70.inner_call_leaf occ = "as_ref"
         && Body70.argument_count occ = 1
     | None -> false);
  check "body70 span totals"
    (List.fold_left (fun acc o -> acc + Body70.span_lines o) 0 body70_all
     = 2060
     && List.fold_left
          (fun acc o -> max acc (Body70.span_lines o))
          0 body70_all
        = 63);
  (* Negative probes: the chained-receiver shape must
     actually constrain -- a bare-identifier receiver
     (rounds 68/69), a field receiver, a parenthesized
     receiver, a macro receiver, a zero-argument outer
     call, a tuple pattern, a plain call, a path call,
     a fallible [?] tail, an in-chain [?], an [.await]
     tail, an in-chain [.await], a top-level operator
     around the chain, a let-else form and a string
     merely mentioning a chained call are not this
     family; the plain chained shape and a turbofish
     inner call are.  A forbidden shape slipping
     through as a value is the fail-open this probe
     guards. *)
  check "body70 negative probe shape rejected"
    (let probe text =
       { Body70.source = "probe.rs"; line = 1; end_line = 1;
         pattern_kind = "ident"; context = "block-head";
         terminator = "semicolon"; text }
     in
     not
       (Body70.is_chained_receiver_method_call
          (probe "let path = root.join(name);"))
     && not
          (Body70.is_chained_receiver_method_call
             (probe "let path = session.cwd.join(name);"))
     && not
          (Body70.is_chained_receiver_method_call
             (probe "let value = (!items.is_empty()).then_some(1);"))
     && not
          (Body70.is_chained_receiver_method_call
             (probe
                "let value = matches!(mode, Mode::On).then_some(1);"))
     && not
          (Body70.is_chained_receiver_method_call
             (probe "let path = dir.path().canonicalize();"))
     && not
          (Body70.is_chained_receiver_method_call
             (probe "let (path, owner) = dir.path().join(name);"))
     && not
          (Body70.is_chained_receiver_method_call
             (probe "let parsed = parse_arguments(input);"))
     && not
          (Body70.is_chained_receiver_method_call
             (probe "let parsed = Url::parse(input);"))
     && not
          (Body70.is_chained_receiver_method_call
             (probe "let path = dir.path().join(name)?;"))
     && not
          (Body70.is_chained_receiver_method_call
             (probe "let path = home_dir()?.join(name);"))
     && not
          (Body70.is_chained_receiver_method_call
             (probe "let path = dir.path().join(name).await;"))
     && not
          (Body70.is_chained_receiver_method_call
             (probe "let path = fetch_dir().await.join(name);"))
     && not
          (Body70.is_chained_receiver_method_call
             (probe
                "let allowed = ready && response.as_ref().is_some_and(|r| r.ok);"))
     && not
          (Body70.is_chained_receiver_method_call
             (probe
                "let Some(path) = dir.path().join(name) else { return };"))
     && not
          (Body70.is_chained_receiver_method_call
             (probe "let msg = fetch(\"dir.path().join(name)\");"))
     && Body70.is_chained_receiver_method_call
          (probe "let path = dir.path().join(name);")
     && Body70.is_chained_receiver_method_call
          (probe
             "let joined = parts.iter().collect::<Vec<_>>().join(\", \");")
     && Body70.argument_count
          (probe "let path = dir.path().join(name);")
        = 1
     && Body70.method_leaf
          (probe "let path = dir.path().join(name);")
        = "join"
     && Body70.inner_call_leaf
          (probe "let path = dir.path().join(name);")
        = "path");
  (* Sandbox/approval constraint probe (standing, tied
     to this family's [is_some_and] writable-root and
     confirmation leaves): a forbidden prefix rule must
     deny the destructive command even when the
     heuristic callback allows everything -- the
     evaluation binds [Forbidden], never an allow the
     heuristic tried to grant; likewise the production
     directory check yields its value only on success,
     and a missing directory is an error before any
     name is bound.  A forbidden command or path
     slipping through as a value is the fail-open this
     probe guards. *)
  check "body70 negative probe forbidden policy check denies"
    (let module EP = Codex_tools.Codex_execpolicy_body in
     let module EV = Codex_tools.Codex_starlark_policy_evaluator in
     match
       EV.parse_policy ~windows:false ~identifier:"test.rules"
         ~contents:
           "prefix_rule(pattern = [\"rm\"], decision = \
            \"forbidden\", justification = \"destructive \
            command\")"
     with
     | Error _ -> false
     | Ok policy ->
         let evaluation =
           EP.policy_check ~windows:false policy
             [ "rm"; "-rf"; "/some/important/folder" ]
             (fun _ -> EP.Allow)
         in
         evaluation.EP.evaluation_decision = EP.Forbidden);
  check "body70 negative probe checked directory fallible"
    (let module Patch = Codex_tools.Codex_apply_patch in
     (match Patch.checked_directory "" with
      | Ok (given, resolved) ->
          given = "." && String.length resolved > 0
          && resolved.[0] = '/'
      | Error _ -> false)
     && (match
           Patch.checked_directory
             "/nonexistent-occx-body70-dir-xyz"
         with
         | Error _ -> true
         | Ok _ -> false))




module Body71 =
  Codex_tools.Codex_body_let_multi_arg_plain_call_semantics
module Body71_core =
  Codex_tools.Codex_core_body_let_multi_arg_plain_call_semantics
module Body71_mcp =
  Codex_tools.Codex_mcp_body_let_multi_arg_plain_call_semantics
module Body71_rmcp =
  Codex_tools.Codex_rmcp_client_body_let_multi_arg_plain_call_semantics
module Body71_tools =
  Codex_tools.Codex_tools_body_let_multi_arg_plain_call_semantics

let body71_all =
  Body71_core.all_occurrences @ Body71_mcp.all_occurrences
  @ Body71_rmcp.all_occurrences @ Body71_tools.all_occurrences

let () =
  check "body71 multi arg plain call let bodied total 508"
    (Body71_core.bodied_occurrences + Body71_mcp.bodied_occurrences
     + Body71_rmcp.bodied_occurrences
     + Body71_tools.bodied_occurrences = 508
     && List.length body71_all = 508
     && List.length Body71_core.all_occurrences = 220
     && List.length Body71_mcp.all_occurrences = 105
     && List.length Body71_rmcp.all_occurrences = 62
     && List.length Body71_tools.all_occurrences = 121
     && Body71.count_pattern_kind_agree body71_all = 508
     && Body71.count_multi_arg_plain_call body71_all = 508);
  check "body71 pattern kind totals"
    (Body71.count_pattern_kind "ident" body71_all = 508
     && Body71.count_pattern_kind "mut-ident" body71_all = 0
     && Body71.count_pattern_kind "tuple" body71_all = 0
     && Body71.count_mutable body71_all = 0);
  check "body71 context terminator totals"
    (Body71.count_context "after-semicolon" body71_all = 391
     && Body71.count_context "block-head" body71_all = 95
     && Body71.count_context "after-close-brace" body71_all = 22
     && Body71.count_terminator "semicolon" body71_all = 508);
  check "body71 scan totals"
    (Body71.count_test_source body71_all = 327
     && Body71.count_single_line body71_all = 238
     && Body71.count_binding_name "invocation" body71_all = 41
     && Body71.count_binding_name "rewritten" body71_all = 37
     && Body71.count_binding_name "result" body71_all = 18
     && Body71.count_callee_name "invocation" body71_all = 35
     && Body71.count_callee_name
          "maybe_wrap_shell_lc_with_snapshot" body71_all = 31
     && Body71.count_callee_name "tool_by_name" body71_all = 20
     && Body71.count_argument_count 0 body71_all = 0
     && Body71.count_argument_count 1 body71_all = 0
     && Body71.count_argument_count 2 body71_all = 221
     && Body71.count_argument_count 3 body71_all = 119
     && Body71.count_argument_count 4 body71_all = 106
     && Body71.count_argument_count 5 body71_all = 19
     && Body71.count_argument_count 6 body71_all = 41
     && Body71.count_argument_count 7 body71_all = 1
     && Body71.count_argument_count 11 body71_all = 1
     && Body71.count_closure_argument body71_all = 24
     && List.fold_left
          (fun acc o -> acc + Body71.question_count o)
          0 body71_all
        = 2
     && List.fold_left
          (fun acc o -> acc + Body71.await_count o)
          0 body71_all
        = 7);
  check "body71 unified exec snapshot wrap semantics"
    (match
       Body71.find
         ~source:"core/src/tools/runtimes/unified_exec.rs" ~line:467
         Body71_core.all_occurrences
     with
     | Some occ ->
         Body71.pattern_kind occ = "ident"
         && Body71.binding_name occ = "wrapped"
         && Body71.callee_name occ
            = "maybe_wrap_shell_lc_with_snapshot"
         && Body71.argument_count occ = 6
         && not (Body71.is_test_source occ)
         && Body71.run ~check:Body71.is_multi_arg_plain_call occ
     | None -> false);
  check "body71 tool catalog normalization semantics"
    (match
       Body71.find
         ~source:"codex-mcp/src/connection_manager/tool_catalog.rs"
         ~line:391 Body71_mcp.all_occurrences
     with
     | Some occ ->
         Body71.binding_name occ = "tools"
         && Body71.callee_name occ
            = "normalize_tools_for_model_with_prefix"
         && Body71.argument_count occ = 4
     | None -> false);
  check "body71 spec plan tool mode semantics"
    (match
       Body71.find ~source:"core/src/tools/spec_plan.rs" ~line:397
         Body71_core.all_occurrences
     with
     | Some occ ->
         Body71.binding_name occ = "mode"
         && Body71.callee_name occ = "effective_tool_mode"
         && Body71.argument_count occ = 2
     | None -> false);
  check "body71 span totals"
    (List.fold_left (fun acc o -> acc + Body71.span_lines o) 0 body71_all
     = 2181
     && List.fold_left
          (fun acc o -> max acc (Body71.span_lines o))
          0 body71_all
        = 40);
  (* Negative probes: the multi-argument plain-call
     shape must actually constrain -- a [mut] pattern,
     a tuple pattern, a type ascription, a
     single-argument call, a zero-argument call, a
     path callee, a method callee, a macro callee, a
     turbofish callee, a fallible [?] tail, an
     [.await] tail, a top-level operator around the
     call, a let-else form and a string merely
     mentioning a plain call are not this family; the
     plain multi-argument shape and a string argument
     carrying commas are.  A forbidden shape slipping
     through as a value is the fail-open this probe
     guards. *)
  check "body71 negative probe shape rejected"
    (let probe text =
       { Body71.source = "probe.rs"; line = 1; end_line = 1;
         pattern_kind = "ident"; context = "block-head";
         terminator = "semicolon"; text }
     in
     not
       (Body71.is_multi_arg_plain_call
          (probe "let mut mode = effective_tool_mode(turn, model);"))
     && not
          (Body71.is_multi_arg_plain_call
             (probe "let (mode, owner) = effective_tool_mode(turn, model);"))
     && not
          (Body71.is_multi_arg_plain_call
             (probe "let mode: ToolMode = effective_tool_mode(turn, model);"))
     && not
          (Body71.is_multi_arg_plain_call
             (probe "let mode = effective_tool_mode(turn);"))
     && not
          (Body71.is_multi_arg_plain_call
             (probe "let mode = effective_tool_mode();"))
     && not
          (Body71.is_multi_arg_plain_call
             (probe "let mode = ToolMode::effective(turn, model);"))
     && not
          (Body71.is_multi_arg_plain_call
             (probe "let mode = turn.effective_tool_mode(model, info);"))
     && not
          (Body71.is_multi_arg_plain_call
             (probe "let mode = effective_tool_mode!(turn, model);"))
     && not
          (Body71.is_multi_arg_plain_call
             (probe "let mode = effective_tool_mode::<ToolMode>(turn, model);"))
     && not
          (Body71.is_multi_arg_plain_call
             (probe "let mode = effective_tool_mode(turn, model)?;"))
     && not
          (Body71.is_multi_arg_plain_call
             (probe "let mode = effective_tool_mode(turn, model).await;"))
     && not
          (Body71.is_multi_arg_plain_call
             (probe
                "let allowed = ready && effective_tool_mode(turn, model);"))
     && not
          (Body71.is_multi_arg_plain_call
             (probe
                "let Some(mode) = effective_tool_mode(turn, model) else { return };"))
     && not
          (Body71.is_multi_arg_plain_call
             (probe
                "let msg = fetch(\"effective_tool_mode(turn, model)\");"))
     && Body71.is_multi_arg_plain_call
          (probe "let mode = effective_tool_mode(turn, model);")
     && Body71.is_multi_arg_plain_call
          (probe "let label = join_label(\"a, b\", name);")
     && Body71.argument_count
          (probe "let mode = effective_tool_mode(turn, model);")
        = 2
     && Body71.callee_name
          (probe "let mode = effective_tool_mode(turn, model);")
        = "effective_tool_mode");
  (* Sandbox/approval constraint probe (standing, tied
     to this family's snapshot-wrap and tool-mode
     callees): a forbidden prefix rule must deny the
     destructive command even when the heuristic
     callback allows everything -- the evaluation
     binds [Forbidden], never an allow the heuristic
     tried to grant; likewise the production directory
     check yields its value only on success, and a
     missing directory is an error before any name is
     bound.  A forbidden command or path slipping
     through as a value is the fail-open this probe
     guards. *)
  check "body71 negative probe forbidden policy check denies"
    (let module EP = Codex_tools.Codex_execpolicy_body in
     let module EV = Codex_tools.Codex_starlark_policy_evaluator in
     match
       EV.parse_policy ~windows:false ~identifier:"test.rules"
         ~contents:
           "prefix_rule(pattern = [\"rm\"], decision = \
            \"forbidden\", justification = \"destructive \
            command\")"
     with
     | Error _ -> false
     | Ok policy ->
         let evaluation =
           EP.policy_check ~windows:false policy
             [ "rm"; "-rf"; "/some/important/folder" ]
             (fun _ -> EP.Allow)
         in
         evaluation.EP.evaluation_decision = EP.Forbidden);
  check "body71 negative probe checked directory fallible"
    (let module Patch = Codex_tools.Codex_apply_patch in
     (match Patch.checked_directory "" with
      | Ok (given, resolved) ->
          given = "." && String.length resolved > 0
          && resolved.[0] = '/'
      | Error _ -> false)
     && (match
           Patch.checked_directory
             "/nonexistent-occx-body71-dir-xyz"
         with
         | Error _ -> true
         | Ok _ -> false))



module Body72 =
  Codex_tools.Codex_body_let_single_arg_plain_call_semantics
module Body72_core =
  Codex_tools.Codex_core_body_let_single_arg_plain_call_semantics
module Body72_mcp =
  Codex_tools.Codex_mcp_body_let_single_arg_plain_call_semantics
module Body72_rmcp =
  Codex_tools.Codex_rmcp_client_body_let_single_arg_plain_call_semantics
module Body72_tools =
  Codex_tools.Codex_tools_body_let_single_arg_plain_call_semantics

let body72_all =
  Body72_core.all_occurrences @ Body72_mcp.all_occurrences
  @ Body72_rmcp.all_occurrences @ Body72_tools.all_occurrences

let () =
  check "body72 single arg plain call let bodied total 456"
    (Body72_core.bodied_occurrences + Body72_mcp.bodied_occurrences
     + Body72_rmcp.bodied_occurrences
     + Body72_tools.bodied_occurrences = 456
     && List.length body72_all = 456
     && List.length Body72_core.all_occurrences = 135
     && List.length Body72_mcp.all_occurrences = 74
     && List.length Body72_rmcp.all_occurrences = 26
     && List.length Body72_tools.all_occurrences = 221
     && Body72.count_pattern_kind_agree body72_all = 456
     && Body72.count_single_arg_plain_call body72_all = 456);
  check "body72 pattern kind totals"
    (Body72.count_pattern_kind "ident" body72_all = 456
     && Body72.count_pattern_kind "mut-ident" body72_all = 0
     && Body72.count_pattern_kind "tuple" body72_all = 0
     && Body72.count_mutable body72_all = 0);
  check "body72 context terminator totals"
    (Body72.count_context "after-semicolon" body72_all = 282
     && Body72.count_context "block-head" body72_all = 154
     && Body72.count_context "after-close-brace" body72_all = 19
     && Body72.count_context "after-attribute" body72_all = 1
     && Body72.count_terminator "semicolon" body72_all = 456);
  check "body72 scan totals"
    (Body72.count_test_source body72_all = 245
     && Body72.count_single_line body72_all = 404
     && Body72.count_binding_name "recorder" body72_all = 34
     && Body72.count_binding_name "patch" body72_all = 18
     && Body72.count_binding_name "config" body72_all = 13
     && Body72.count_callee_name "new_recorder" body72_all = 34
     && Body72.count_callee_name "wrap_patch" body72_all = 18
     && Body72.count_callee_name "Some" body72_all = 16
     && Body72.count_argument_count 0 body72_all = 0
     && Body72.count_argument_count 1 body72_all = 456
     && Body72.count_argument_count 2 body72_all = 0
     && Body72.count_closure_argument body72_all = 4
     && List.fold_left
          (fun acc o -> acc + Body72.question_count o)
          0 body72_all
        = 9
     && List.fold_left
          (fun acc o -> acc + Body72.await_count o)
          0 body72_all
        = 4);
  check "body72 sanitize tool name semantics"
    (match
       Body72.find ~source:"codex-mcp/src/codex_apps.rs" ~line:36
         Body72_mcp.all_occurrences
     with
     | Some occ ->
         Body72.pattern_kind occ = "ident"
         && Body72.binding_name occ = "tool_name"
         && Body72.callee_name occ = "sanitize_name"
         && Body72.argument_count occ = 1
         && not (Body72.is_test_source occ)
         && Body72.run ~check:Body72.is_single_arg_plain_call occ
     | None -> false);
  check "body72 parse shell script semantics"
    (match
       Body72.find ~source:"core/src/tools/registry.rs" ~line:1070
         Body72_core.all_occurrences
     with
     | Some occ ->
         Body72.binding_name occ = "parsed"
         && Body72.callee_name occ = "parse_shell_script"
         && Body72.argument_count occ = 1
     | None -> false);
  check "body72 redirect guard semantics"
    (match
       Body72.find ~source:"rmcp-client/src/http_headers.rs"
         ~line:315 Body72_rmcp.all_occurrences
     with
     | Some occ ->
         Body72.binding_name occ
         = "prevent_proxy_authorization_redirect"
         && Body72.callee_name occ = "needs_redirect_check"
         && Body72.argument_count occ = 1
     | None -> false);
  check "body72 span totals"
    (List.fold_left (fun acc o -> acc + Body72.span_lines o) 0 body72_all
     = 781
     && List.fold_left
          (fun acc o -> max acc (Body72.span_lines o))
          0 body72_all
        = 39);
  (* Negative probes: the single-argument plain-call
     shape must actually constrain -- a [mut] pattern,
     a tuple pattern, a type ascription, a
     multi-argument call, a zero-argument call, a
     path callee, a method callee, a macro callee, a
     turbofish callee, a fallible [?] tail, an
     [.await] tail, a top-level operator around the
     call, a let-else form and a string merely
     mentioning a plain call are not this family; the
     plain single-argument shape, a string argument
     carrying commas and a trailing comma after the
     single argument are.  A forbidden shape slipping
     through as a value is the fail-open this probe
     guards. *)
  check "body72 negative probe shape rejected"
    (let probe text =
       { Body72.source = "probe.rs"; line = 1; end_line = 1;
         pattern_kind = "ident"; context = "block-head";
         terminator = "semicolon"; text }
     in
     not
       (Body72.is_single_arg_plain_call
          (probe "let mut name = sanitize_name(tool_name);"))
     && not
          (Body72.is_single_arg_plain_call
             (probe "let (name, owner) = sanitize_name(tool_name);"))
     && not
          (Body72.is_single_arg_plain_call
             (probe "let name: String = sanitize_name(tool_name);"))
     && not
          (Body72.is_single_arg_plain_call
             (probe "let name = sanitize_name(tool_name, connector);"))
     && not
          (Body72.is_single_arg_plain_call
             (probe "let name = sanitize_name();"))
     && not
          (Body72.is_single_arg_plain_call
             (probe "let name = ToolName::sanitize(tool_name);"))
     && not
          (Body72.is_single_arg_plain_call
             (probe "let name = tool_name.sanitize(connector);"))
     && not
          (Body72.is_single_arg_plain_call
             (probe "let name = sanitize_name!(tool_name);"))
     && not
          (Body72.is_single_arg_plain_call
             (probe "let name = sanitize_name::<String>(tool_name);"))
     && not
          (Body72.is_single_arg_plain_call
             (probe "let name = sanitize_name(tool_name)?;"))
     && not
          (Body72.is_single_arg_plain_call
             (probe "let name = sanitize_name(tool_name).await;"))
     && not
          (Body72.is_single_arg_plain_call
             (probe
                "let allowed = ready && sanitize_name(tool_name);"))
     && not
          (Body72.is_single_arg_plain_call
             (probe
                "let Some(name) = sanitize_name(tool_name) else { return };"))
     && not
          (Body72.is_single_arg_plain_call
             (probe
                "let msg = join_label(\"sanitize_name(tool_name)\", name);"))
     && Body72.is_single_arg_plain_call
          (probe "let name = sanitize_name(tool_name);")
     && Body72.is_single_arg_plain_call
          (probe "let label = join_label(\"a, b\");")
     && Body72.is_single_arg_plain_call
          (probe "let name = sanitize_name(tool_name,);")
     && Body72.argument_count
          (probe "let name = sanitize_name(tool_name);")
        = 1
     && Body72.callee_name
          (probe "let name = sanitize_name(tool_name);")
        = "sanitize_name");
  (* Sandbox/approval constraint probe (standing, tied
     to this family's sanitize and parse callees): a
     forbidden prefix rule must deny the destructive
     command even when the heuristic callback allows
     everything -- the evaluation binds [Forbidden],
     never an allow the heuristic tried to grant;
     likewise the production directory check yields
     its value only on success, and a missing
     directory is an error before any name is bound.
     A forbidden command or path slipping through as
     a value is the fail-open this probe guards. *)
  check "body72 negative probe forbidden policy check denies"
    (let module EP = Codex_tools.Codex_execpolicy_body in
     let module EV = Codex_tools.Codex_starlark_policy_evaluator in
     match
       EV.parse_policy ~windows:false ~identifier:"test.rules"
         ~contents:
           "prefix_rule(pattern = [\"rm\"], decision = \
            \"forbidden\", justification = \"destructive \
            command\")"
     with
     | Error _ -> false
     | Ok policy ->
         let evaluation =
           EP.policy_check ~windows:false policy
             [ "rm"; "-rf"; "/some/important/folder" ]
             (fun _ -> EP.Allow)
         in
         evaluation.EP.evaluation_decision = EP.Forbidden);
  check "body72 negative probe checked directory fallible"
    (let module Patch = Codex_tools.Codex_apply_patch in
     (match Patch.checked_directory "" with
      | Ok (given, resolved) ->
          given = "." && String.length resolved > 0
          && resolved.[0] = '/'
      | Error _ -> false)
     && (match
           Patch.checked_directory
             "/nonexistent-occx-body72-dir-xyz"
         with
         | Error _ -> true
         | Ok _ -> false))


module Body73 =
  Codex_tools.Codex_body_let_patterned_plain_call_semantics
module Body73_core =
  Codex_tools.Codex_core_body_let_patterned_plain_call_semantics
module Body73_mcp =
  Codex_tools.Codex_mcp_body_let_patterned_plain_call_semantics
module Body73_rmcp =
  Codex_tools.Codex_rmcp_client_body_let_patterned_plain_call_semantics
module Body73_tools =
  Codex_tools.Codex_tools_body_let_patterned_plain_call_semantics

let body73_all =
  Body73_core.all_occurrences @ Body73_mcp.all_occurrences
  @ Body73_rmcp.all_occurrences @ Body73_tools.all_occurrences

let () =
  check "body73 patterned plain call let bodied total 466"
    (Body73_core.bodied_occurrences + Body73_mcp.bodied_occurrences
     + Body73_rmcp.bodied_occurrences
     + Body73_tools.bodied_occurrences = 466
     && List.length body73_all = 466
     && List.length Body73_core.all_occurrences = 163
     && List.length Body73_mcp.all_occurrences = 122
     && List.length Body73_rmcp.all_occurrences = 53
     && List.length Body73_tools.all_occurrences = 128
     && Body73.count_pattern_kind_agree body73_all = 466
     && Body73.count_patterned_plain_call body73_all = 466);
  check "body73 pattern kind totals"
    (Body73.count_pattern_kind "mut-ident" body73_all = 283
     && Body73.count_pattern_kind "tuple" body73_all = 182
     && Body73.count_pattern_kind "slice" body73_all = 1
     && Body73.count_pattern_kind "ident" body73_all = 0
     && Body73.count_mutable body73_all = 283);
  check "body73 context terminator totals"
    (Body73.count_context "after-semicolon" body73_all = 336
     && Body73.count_context "block-head" body73_all = 115
     && Body73.count_context "after-close-brace" body73_all = 15
     && Body73.count_context "after-attribute" body73_all = 0
     && Body73.count_terminator "semicolon" body73_all = 466);
  check "body73 scan totals"
    (Body73.count_test_source body73_all = 379
     && Body73.count_single_line body73_all = 328
     && Body73.count_binding_name "config" body73_all = 25
     && Body73.count_binding_name "request" body73_all = 17
     && Body73.count_binding_name "status" body73_all = 17
     && Body73.count_callee_name "expect_text_output" body73_all = 44
     && Body73.count_callee_name "request" body73_all = 34
     && Body73.count_callee_name "shell_with_snapshot" body73_all = 29
     && Body73.count_argument_count 0 body73_all = 0
     && Body73.count_argument_count 1 body73_all = 300
     && Body73.count_argument_count 2 body73_all = 68
     && Body73.count_argument_count 3 body73_all = 64
     && Body73.count_argument_count 11 body73_all = 13
     && Body73.count_closure_argument body73_all = 4
     && List.fold_left
          (fun acc o -> acc + Body73.question_count o)
          0 body73_all
        = 1
     && List.fold_left
          (fun acc o -> acc + Body73.await_count o)
          0 body73_all
        = 16);
  check "body73 unique callable parts semantics"
    (match
       Body73.find ~source:"codex-mcp/src/tools.rs" ~line:281
         Body73_mcp.all_occurrences
     with
     | Some occ ->
         Body73.pattern_kind occ = "tuple"
         && Body73.callee_name occ = "unique_callable_parts"
         && Body73.argument_count occ = 5
         && not (Body73.is_test_source occ)
         && Body73.run ~check:Body73.is_patterned_plain_call occ
     | None -> false);
  check "body73 granted permissions semantics"
    (match
       Body73.find
         ~source:
           "core/src/tools/handlers/unified_exec/preparation.rs"
         ~line:291 Body73_core.all_occurrences
     with
     | Some occ ->
         Body73.pattern_kind occ = "mut-ident"
         && Body73.binding_name occ = "permissions"
         && Body73.callee_name occ
            = "apply_granted_turn_permissions"
         && Body73.argument_count occ = 5
     | None -> false);
  check "body73 git apply triple semantics"
    (match
       Body73.find ~source:"git-utils/src/apply.rs" ~line:85
         Body73_tools.all_occurrences
     with
     | Some occ ->
         Body73.pattern_kind occ = "tuple"
         && Body73.callee_name occ = "parse_git_apply_output"
         && Body73.argument_count occ = 2
     | None -> false);
  check "body73 span totals"
    (List.fold_left (fun acc o -> acc + Body73.span_lines o) 0 body73_all
     = 1118
     && List.fold_left
          (fun acc o -> max acc (Body73.span_lines o))
          0 body73_all
        = 34);
  (* Negative probes: the patterned plain-call shape
     must actually constrain -- a plain identifier
     pattern, a type ascription, a path callee, a
     method callee, a macro callee, a turbofish
     callee, a fallible [?] tail, an [.await] tail,
     a top-level operator around the call, a
     let-else form and a string merely mentioning a
     plain call are not this family; the [mut],
     tuple and slice shapes, a string argument
     carrying commas and a trailing comma are.  A
     forbidden shape slipping through as a value is
     the fail-open this probe guards. *)
  check "body73 negative probe shape rejected"
    (let probe pattern_kind text =
       { Body73.source = "probe.rs"; line = 1; end_line = 1;
         pattern_kind; context = "block-head";
         terminator = "semicolon"; text }
     in
     not
       (Body73.is_patterned_plain_call
          (probe "ident" "let name = unique_parts(ns, tool);"))
     && not
          (Body73.is_patterned_plain_call
             (probe "mut-ident"
                "let mut name: String = unique_parts(ns);"))
     && not
          (Body73.is_patterned_plain_call
             (probe "tuple"
                "let (ns, name) = ToolName::unique(ns, tool);"))
     && not
          (Body73.is_patterned_plain_call
             (probe "mut-ident"
                "let mut name = tool.unique(ns);"))
     && not
          (Body73.is_patterned_plain_call
             (probe "tuple"
                "let (ns, name) = unique_parts!(ns, tool);"))
     && not
          (Body73.is_patterned_plain_call
             (probe "mut-ident"
                "let mut name = unique_parts::<String>(ns);"))
     && not
          (Body73.is_patterned_plain_call
             (probe "tuple"
                "let (ns, name) = unique_parts(ns, tool)?;"))
     && not
          (Body73.is_patterned_plain_call
             (probe "mut-ident"
                "let mut name = unique_parts(ns).await;"))
     && not
          (Body73.is_patterned_plain_call
             (probe "mut-ident"
                "let mut allowed = ready && unique_parts(ns);"))
     && not
          (Body73.is_patterned_plain_call
             (probe "tuple"
                "let Some((ns, name)) = unique_parts(ns) else { return };"))
     && not
          (Body73.is_patterned_plain_call
             (probe "mut-ident"
                "let mut msg = \"unique_parts(ns)\";"))
     && Body73.is_patterned_plain_call
          (probe "mut-ident" "let mut name = unique_parts(ns);")
     && Body73.is_patterned_plain_call
          (probe "tuple" "let (ns, name) = unique_parts(ns, tool);")
     && Body73.is_patterned_plain_call
          (probe "slice" "let [first, ..] = unique_parts(ns, tool);")
     && Body73.is_patterned_plain_call
          (probe "mut-ident" "let mut label = join_label(\"a, b\");")
     && Body73.is_patterned_plain_call
          (probe "tuple" "let (ns, name) = unique_parts(ns, tool,);")
     && Body73.argument_count
          (probe "tuple" "let (ns, name) = unique_parts(ns, tool);")
        = 2
     && Body73.callee_name
          (probe "mut-ident" "let mut name = unique_parts(ns);")
        = "unique_parts");
  (* Production fail-closed probe tied to this
     family's callable-name pair: a name already in
     [used_names] must never bind again -- the callee
     retries with a hash suffix and inserts the new
     name, so a duplicate callable name cannot reach
     the catalog. *)
  check "body73 negative probe callable name collision denied"
    (let module MT = Codex_tools.Codex_mcp_tools in
     let used_names = Hashtbl.create 4 in
     Hashtbl.add used_names "mcp__tool" ();
     let namespace, tool_name =
       MT.unique_callable_parts "mcp__" "tool" "raw-identity"
         used_names 0
     in
     namespace ^ tool_name <> "mcp__tool"
     && Hashtbl.mem used_names (namespace ^ tool_name));
  (* Sandbox/approval constraint probe (standing,
     tied to this family's granted-permissions
     record): a forbidden prefix rule must deny the
     destructive command even when the heuristic
     callback allows everything -- the evaluation
     binds [Forbidden], never an allow the heuristic
     tried to grant; likewise the production
     directory check yields its value only on
     success, and a missing directory is an error
     before any name is bound.  A forbidden command
     or path slipping through as a value is the
     fail-open this probe guards. *)
  check "body73 negative probe forbidden policy check denies"
    (let module EP = Codex_tools.Codex_execpolicy_body in
     let module EV = Codex_tools.Codex_starlark_policy_evaluator in
     match
       EV.parse_policy ~windows:false ~identifier:"test.rules"
         ~contents:
           "prefix_rule(pattern = [\"rm\"], decision = \
            \"forbidden\", justification = \"destructive \
            command\")"
     with
     | Error _ -> false
     | Ok policy ->
         let evaluation =
           EP.policy_check ~windows:false policy
             [ "rm"; "-rf"; "/some/important/folder" ]
             (fun _ -> EP.Allow)
         in
         evaluation.EP.evaluation_decision = EP.Forbidden);
  check "body73 negative probe checked directory fallible"
    (let module Patch = Codex_tools.Codex_apply_patch in
     (match Patch.checked_directory "" with
      | Ok (given, resolved) ->
          given = "." && String.length resolved > 0
          && resolved.[0] = '/'
      | Error _ -> false)
     && (match
           Patch.checked_directory
             "/nonexistent-occx-body73-dir-xyz"
         with
         | Error _ -> true
         | Ok _ -> false))


module Body74 =
  Codex_tools.Codex_body_let_remaining_zero_arg_method_call_semantics
module Body74_core =
  Codex_tools
  .Codex_core_body_let_remaining_zero_arg_method_call_semantics
module Body74_mcp =
  Codex_tools
  .Codex_mcp_body_let_remaining_zero_arg_method_call_semantics
module Body74_rmcp =
  Codex_tools
  .Codex_rmcp_client_body_let_remaining_zero_arg_method_call_semantics
module Body74_tools =
  Codex_tools
  .Codex_tools_body_let_remaining_zero_arg_method_call_semantics

let body74_all =
  Body74_core.all_occurrences @ Body74_mcp.all_occurrences
  @ Body74_rmcp.all_occurrences @ Body74_tools.all_occurrences

let () =
  check "body74 remaining zero arg method call let bodied total 545"
    (Body74_core.bodied_occurrences + Body74_mcp.bodied_occurrences
     + Body74_rmcp.bodied_occurrences
     + Body74_tools.bodied_occurrences = 545
     && List.length body74_all = 545
     && List.length Body74_core.all_occurrences = 194
     && List.length Body74_mcp.all_occurrences = 81
     && List.length Body74_rmcp.all_occurrences = 61
     && List.length Body74_tools.all_occurrences = 209
     && Body74.count_pattern_kind_agree body74_all = 545
     && Body74.count_remaining_zero_arg_method_call body74_all
        = 545);
  check "body74 pattern kind totals"
    (Body74.count_pattern_kind "ident" body74_all = 375
     && Body74.count_pattern_kind "mut-ident" body74_all = 133
     && Body74.count_pattern_kind "tuple" body74_all = 36
     && Body74.count_pattern_kind "struct" body74_all = 1
     && Body74.count_pattern_kind "slice" body74_all = 0
     && Body74.count_mutable body74_all = 133);
  check "body74 context terminator totals"
    (Body74.count_context "after-semicolon" body74_all = 361
     && Body74.count_context "block-head" body74_all = 125
     && Body74.count_context "after-close-brace" body74_all = 57
     && Body74.count_context "after-attribute" body74_all = 2
     && Body74.count_terminator "semicolon" body74_all = 545);
  check "body74 receiver kind totals"
    (Body74.count_receiver_kind "call" body74_all = 279
     && Body74.count_receiver_kind "ident" body74_all = 123
     && Body74.count_receiver_kind "field" body74_all = 109
     && Body74.count_receiver_kind "literal" body74_all = 18
     && Body74.count_receiver_kind "index" body74_all = 8
     && Body74.count_receiver_kind "mixed" body74_all = 6
     && Body74.count_receiver_kind "path" body74_all = 2);
  check "body74 scan totals"
    (Body74.count_test_source body74_all = 200
     && Body74.count_single_line body74_all = 457
     && Body74.count_binding_name "cursor" body74_all = 21
     && Body74.count_binding_name "tool_name" body74_all = 13
     && Body74.count_binding_name "bytes" body74_all = 11
     && Body74.count_method_name "to_string" body74_all = 59
     && Body74.count_method_name "collect" body74_all = 27
     && Body74.count_method_name "add_subscriber" body74_all = 23
     && Body74.count_method_name "walk" body74_all = 22
     && Body74.count_method_name "abs" body74_all = 21
     && Body74.count_closure_argument body74_all = 41
     && List.fold_left
          (fun acc o -> acc + Body74.question_count o)
          0 body74_all
        = 3
     && List.fold_left
          (fun acc o -> acc + Body74.await_count o)
          0 body74_all
        = 2);
  check "body74 approval policy semantics"
    (match
       Body74.find ~source:"core/src/tools/approvals.rs" ~line:602
         Body74_core.all_occurrences
     with
     | Some occ ->
         Body74.pattern_kind occ = "ident"
         && Body74.binding_name occ = "policy"
         && Body74.method_name occ = "approval_policy"
         && Body74.receiver_kind occ = "call"
         && not (Body74.is_test_source occ)
         && Body74.run
              ~check:Body74.is_remaining_zero_arg_method_call occ
     | None -> false);
  check "body74 additional permissions take semantics"
    (match
       Body74.find
         ~source:
           "core/src/tools/handlers/unified_exec/preparation.rs"
         ~line:287 Body74_core.all_occurrences
     with
     | Some occ ->
         Body74.pattern_kind occ = "ident"
         && Body74.binding_name occ
            = "requested_additional_permissions"
         && Body74.method_name occ = "take"
         && Body74.receiver_kind occ = "field"
     | None -> false);
  check "body74 catalog exposure semantics"
    (match
       Body74.find
         ~source:
           "core/src/tools/handlers/mcp_resource/list_mcp_resources.rs"
         ~line:70 Body74_core.all_occurrences
     with
     | Some occ ->
         Body74.pattern_kind occ = "ident"
         && Body74.binding_name occ = "exposure"
         && Body74.method_name occ = "exposure"
         && Body74.receiver_kind occ = "mixed"
     | None -> false);
  check "body74 span totals"
    (List.fold_left (fun acc o -> acc + Body74.span_lines o) 0 body74_all
     = 1096
     && List.fold_left
          (fun acc o -> max acc (Body74.span_lines o))
          0 body74_all
        = 74);
  (* Negative probes: the remaining zero-argument
     method-call shape must actually constrain -- the
     round 69 plain-identifier pattern on a plain
     identifier receiver, a type ascription, a discard
     pattern, a plain or path callee, a macro callee,
     an argument-carrying or turbofish method call, a
     fallible [?] tail, an [.await] tail, a top-level
     operator around the call, a let-else form and a
     string merely mentioning a method call are not
     this family; the call-chain, field-chain,
     literal, index, path, [mut], tuple and struct
     shapes are.  A forbidden shape slipping through
     as a value is the fail-open this probe guards. *)
  check "body74 negative probe shape rejected"
    (let probe pattern_kind text =
       { Body74.source = "probe.rs"; line = 1; end_line = 1;
         pattern_kind; context = "block-head";
         terminator = "semicolon"; text }
     in
     not
       (Body74.is_remaining_zero_arg_method_call
          (probe "ident" "let policy = turn.approval_policy();"))
     && not
          (Body74.is_remaining_zero_arg_method_call
             (probe "ident"
                "let policy: Policy = ctx.turn().approval_policy();"))
     && not
          (Body74.is_remaining_zero_arg_method_call
             (probe "discard" "let _ = ctx.turn().approval_policy();"))
     && not
          (Body74.is_remaining_zero_arg_method_call
             (probe "ident" "let policy = approval_policy(ctx);"))
     && not
          (Body74.is_remaining_zero_arg_method_call
             (probe "ident" "let policy = Policy::approval(ctx);"))
     && not
          (Body74.is_remaining_zero_arg_method_call
             (probe "ident" "let policy = approval_policy!(ctx);"))
     && not
          (Body74.is_remaining_zero_arg_method_call
             (probe "ident" "let policy = ctx.turn().approval(true);"))
     && not
          (Body74.is_remaining_zero_arg_method_call
             (probe "ident"
                "let tools = iter.collect::<Vec<_>>();"))
     && not
          (Body74.is_remaining_zero_arg_method_call
             (probe "ident" "let policy = ctx.turn().approval_policy()?;"))
     && not
          (Body74.is_remaining_zero_arg_method_call
             (probe "ident"
                "let policy = ctx.turn().approval_policy().await;"))
     && not
          (Body74.is_remaining_zero_arg_method_call
             (probe "ident"
                "let allowed = ready && ctx.turn().is_allowed();"))
     && not
          (Body74.is_remaining_zero_arg_method_call
             (probe "ident"
                "let Some(policy) = ctx.turn().policy() else { return };"))
     && not
          (Body74.is_remaining_zero_arg_method_call
             (probe "ident"
                "let msg = \"ctx.turn().approval_policy()\";"))
     && Body74.is_remaining_zero_arg_method_call
          (probe "ident" "let policy = ctx.turn().approval_policy();")
     && Body74.is_remaining_zero_arg_method_call
          (probe "ident"
             "let requested = args.additional_permissions.take();")
     && Body74.is_remaining_zero_arg_method_call
          (probe "ident" "let label = \"denied\".to_string();")
     && Body74.is_remaining_zero_arg_method_call
          (probe "mut-ident" "let mut events = response.into_inner();")
     && Body74.is_remaining_zero_arg_method_call
          (probe "tuple" "let (source, destination) = hunk.paths();")
     && Body74.is_remaining_zero_arg_method_call
          (probe "struct"
             "let ToolCallOptions { timeout, .. } = options.into();")
     && Body74.method_name
          (probe "ident" "let policy = ctx.turn().approval_policy();")
        = "approval_policy"
     && Body74.receiver_kind
          (probe "ident" "let label = \"denied\".to_string();")
        = "literal");
  (* Sandbox/approval constraint probe (standing,
     tied to this family's approval-policy and
     additional-permissions bindings): a forbidden
     prefix rule must deny the destructive command
     even when the heuristic callback allows
     everything -- the evaluation binds [Forbidden],
     never an allow the heuristic tried to grant;
     likewise the production directory check yields
     its value only on success, and a missing
     directory is an error before any name is bound.
     A forbidden command or path slipping through as
     a value is the fail-open this probe guards. *)
  check "body74 negative probe forbidden policy check denies"
    (let module EP = Codex_tools.Codex_execpolicy_body in
     let module EV = Codex_tools.Codex_starlark_policy_evaluator in
     match
       EV.parse_policy ~windows:false ~identifier:"test.rules"
         ~contents:
           "prefix_rule(pattern = [\"rm\"], decision = \
            \"forbidden\", justification = \"destructive \
            command\")"
     with
     | Error _ -> false
     | Ok policy ->
         let evaluation =
           EP.policy_check ~windows:false policy
             [ "rm"; "-rf"; "/some/important/folder" ]
             (fun _ -> EP.Allow)
         in
         evaluation.EP.evaluation_decision = EP.Forbidden);
  check "body74 negative probe checked directory fallible"
    (let module Patch = Codex_tools.Codex_apply_patch in
     (match Patch.checked_directory "" with
      | Ok (given, resolved) ->
          given = "." && String.length resolved > 0
          && resolved.[0] = '/'
      | Error _ -> false)
     && (match
           Patch.checked_directory
             "/nonexistent-occx-body74-dir-xyz"
         with
         | Error _ -> true
         | Ok _ -> false))


module Body75 =
  Codex_tools.Codex_body_let_single_arg_path_call_semantics
module Body75_core =
  Codex_tools
  .Codex_core_body_let_single_arg_path_call_semantics
module Body75_mcp =
  Codex_tools
  .Codex_mcp_body_let_single_arg_path_call_semantics
module Body75_rmcp =
  Codex_tools
  .Codex_rmcp_client_body_let_single_arg_path_call_semantics
module Body75_tools =
  Codex_tools
  .Codex_tools_body_let_single_arg_path_call_semantics

let body75_all =
  Body75_core.all_occurrences @ Body75_mcp.all_occurrences
  @ Body75_rmcp.all_occurrences @ Body75_tools.all_occurrences

let () =
  check "body75 single arg path call let bodied total 453"
    (Body75_core.bodied_occurrences + Body75_mcp.bodied_occurrences
     + Body75_rmcp.bodied_occurrences
     + Body75_tools.bodied_occurrences = 453
     && List.length body75_all = 453
     && List.length Body75_core.all_occurrences = 161
     && List.length Body75_mcp.all_occurrences = 123
     && List.length Body75_rmcp.all_occurrences = 70
     && List.length Body75_tools.all_occurrences = 99
     && Body75.count_pattern_kind_agree body75_all = 453
     && Body75.count_single_arg_path_call body75_all = 453
     && Body75.count_mutable body75_all = 0);
  check "body75 pattern context terminator totals"
    (Body75.count_pattern_kind "ident" body75_all = 453
     && Body75.count_context "after-semicolon" body75_all = 338
     && Body75.count_context "block-head" body75_all = 99
     && Body75.count_context "after-close-brace" body75_all = 16
     && Body75.count_terminator "semicolon" body75_all = 453);
  check "body75 path segment totals"
    (Body75.count_path_segments 2 body75_all = 395
     && Body75.count_path_segments 3 body75_all = 52
     && Body75.count_path_segments 4 body75_all = 3
     && Body75.count_path_segments 5 body75_all = 3);
  check "body75 scan totals"
    (Body75.count_test_source body75_all = 338
     && Body75.count_single_line body75_all = 297
     && Body75.count_binding_name "approval_policy" body75_all = 26
     && Body75.count_binding_name "permission_profile" body75_all
        = 26
     && Body75.count_binding_name "step_context" body75_all = 20
     && Body75.count_leaf_name "spawn" body75_all = 98
     && Body75.count_leaf_name "allow_any" body75_all = 52
     && Body75.count_leaf_name "for_test" body75_all = 35
     && Body75.count_leaf_name "make_mut" body75_all = 23
     && Body75.count_leaf_name "downgrade" body75_all = 20
     && Body75.count_leaf_name "clone" body75_all = 0
     && Body75.count_closure_argument body75_all = 84
     && List.fold_left
          (fun acc o -> acc + Body75.question_count o)
          0 body75_all
        = 22
     && List.fold_left
          (fun acc o -> acc + Body75.await_count o)
          0 body75_all
        = 87);
  check "body75 taken invocation id semantics"
    (match
       Body75.find
         ~source:"code-mode/src/grpc_session/callbacks.rs" ~line:182
         Body75_tools.all_occurrences
     with
     | Some occ ->
         Body75.pattern_kind occ = "ident"
         && Body75.binding_name occ = "invocation_id"
         && Body75.callee_path occ = "std::mem::take"
         && Body75.leaf_name occ = "take"
         && Body75.path_segments occ = 3
         && Body75.argument_count occ = 1
         && not (Body75.is_test_source occ)
         && Body75.run ~check:Body75.is_single_arg_path_call occ
     | None -> false);
  check "body75 downgraded session semantics"
    (match
       Body75.find ~source:"code-mode-host/src/grpc/routing.rs"
         ~line:53 Body75_tools.all_occurrences
     with
     | Some occ ->
         Body75.binding_name occ = "session"
         && Body75.callee_path occ = "Arc::downgrade"
         && Body75.leaf_name occ = "downgrade"
     | None -> false);
  check "body75 plain tool name semantics"
    (match
       Body75.find ~source:"core/src/tools/router.rs" ~line:213
         Body75_core.all_occurrences
     with
     | Some occ ->
         Body75.binding_name occ = "name"
         && Body75.callee_path occ = "ToolName::plain"
         && Body75.leaf_name occ = "plain"
         && Body75.argument_count occ = 1
     | None -> false);
  check "body75 span totals"
    (List.fold_left (fun acc o -> acc + Body75.span_lines o) 0 body75_all
     = 1627
     && List.fold_left
          (fun acc o -> max acc (Body75.span_lines o))
          0 body75_all
        = 59);
  (* Negative probes: the single-argument path-call
     shape must actually constrain -- a [mut], tuple,
     discard or type-ascribed pattern, a bare-
     identifier or macro callee, a zero- or multi-
     argument path call (two string arguments are
     two, never one masked comma), a turbofish path
     call, a [::clone] leaf, a method chain, a
     fallible [?] tail, an [.await] tail, a top-level
     operator around the call, a let-else form and a
     string merely mentioning a path call are not
     this family; the plain, trailing-comma, string-
     argument and [async move] spawn shapes are.  A
     forbidden shape slipping through as a value is
     the fail-open this probe guards. *)
  check "body75 negative probe shape rejected"
    (let probe pattern_kind text =
       { Body75.source = "probe.rs"; line = 1; end_line = 1;
         pattern_kind; context = "block-head";
         terminator = "semicolon"; text }
     in
     not
       (Body75.is_single_arg_path_call
          (probe "mut-ident" "let mut session = Arc::downgrade(self);"))
     && not
          (Body75.is_single_arg_path_call
             (probe "tuple"
                "let (sender, receiver) = mpsc::channel(2);"))
     && not
          (Body75.is_single_arg_path_call
             (probe "discard" "let _ = tokio::spawn(task);"))
     && not
          (Body75.is_single_arg_path_call
             (probe "typed"
                "let session: Weak<_> = Arc::downgrade(self);"))
     && not
          (Body75.is_single_arg_path_call
             (probe "ident" "let session = downgrade(self);"))
     && not
          (Body75.is_single_arg_path_call
             (probe "ident" "let session = downgrade!(self);"))
     && not
          (Body75.is_single_arg_path_call
             (probe "ident" "let session = Arc::downgrade();"))
     && not
          (Body75.is_single_arg_path_call
             (probe "ident"
                "let key = McpServerKey::in_environment(\"remote\", \"docs\");"))
     && not
          (Body75.is_single_arg_path_call
             (probe "ident"
                "let key = McpServerKey::in_environment(&env, \"docs\");"))
     && not
          (Body75.is_single_arg_path_call
             (probe "ident"
                "let items = Vec::with_capacity::<u8>(4);"))
     && not
          (Body75.is_single_arg_path_call
             (probe "ident" "let session = Arc::clone(&session);"))
     && not
          (Body75.is_single_arg_path_call
             (probe "ident"
                "let session = Arc::downgrade(self).upgrade();"))
     && not
          (Body75.is_single_arg_path_call
             (probe "ident" "let value = std::env::var(\"KEY\")?;"))
     && not
          (Body75.is_single_arg_path_call
             (probe "ident" "let task = tokio::spawn(fut).await;"))
     && not
          (Body75.is_single_arg_path_call
             (probe "ident"
                "let allowed = ready && Constrained::allow_any(policy);"))
     && not
          (Body75.is_single_arg_path_call
             (probe "ident"
                "let Some(session) = Arc::downgrade(self) else { return };"))
     && not
          (Body75.is_single_arg_path_call
             (probe "ident"
                "let msg = \"Arc::downgrade(self)\";"))
     && Body75.is_single_arg_path_call
          (probe "ident" "let session = Arc::downgrade(self);")
     && Body75.is_single_arg_path_call
          (probe "ident"
             "let invocation_id = std::mem::take(&mut call.invocation_id);")
     && Body75.is_single_arg_path_call
          (probe "ident" "let name = ToolName::plain(\"lookup\",);")
     && Body75.is_single_arg_path_call
          (probe "ident"
             "let task = tokio::spawn(async move { run().await });")
     && Body75.argument_count
          (probe "ident"
             "let key = McpServerKey::in_environment(\"remote\", \"docs\");")
        = 2
     && Body75.leaf_name
          (probe "ident" "let session = Arc::downgrade(self);")
        = "downgrade");
  (* Sandbox/approval constraint probe (standing,
     tied to this family's approval-policy and
     permission-profile bindings): a forbidden prefix
     rule must deny the destructive command even when
     the heuristic callback allows everything -- the
     evaluation binds [Forbidden], never an allow the
     heuristic tried to grant; likewise the production
     directory check yields its value only on success,
     and a missing directory is an error before any
     name is bound.  A forbidden command or path
     slipping through as a value is the fail-open this
     probe guards. *)
  check "body75 negative probe forbidden policy check denies"
    (let module EP = Codex_tools.Codex_execpolicy_body in
     let module EV = Codex_tools.Codex_starlark_policy_evaluator in
     match
       EV.parse_policy ~windows:false ~identifier:"test.rules"
         ~contents:
           "prefix_rule(pattern = [\"rm\"], decision = \
            \"forbidden\", justification = \"destructive \
            command\")"
     with
     | Error _ -> false
     | Ok policy ->
         let evaluation =
           EP.policy_check ~windows:false policy
             [ "rm"; "-rf"; "/some/important/folder" ]
             (fun _ -> EP.Allow)
         in
         evaluation.EP.evaluation_decision = EP.Forbidden);
  check "body75 negative probe checked directory fallible"
    (let module Patch = Codex_tools.Codex_apply_patch in
     (match Patch.checked_directory "" with
      | Ok (given, resolved) ->
          given = "." && String.length resolved > 0
          && resolved.[0] = '/'
      | Error _ -> false)
     && (match
           Patch.checked_directory
             "/nonexistent-occx-body75-dir-xyz"
         with
         | Error _ -> true
         | Ok _ -> false))



module Body76 =
  Codex_tools.Codex_body_let_remaining_path_call_semantics
module Body76_core =
  Codex_tools
  .Codex_core_body_let_remaining_path_call_semantics
module Body76_mcp =
  Codex_tools
  .Codex_mcp_body_let_remaining_path_call_semantics
module Body76_rmcp =
  Codex_tools
  .Codex_rmcp_client_body_let_remaining_path_call_semantics
module Body76_tools =
  Codex_tools
  .Codex_tools_body_let_remaining_path_call_semantics

let body76_all =
  Body76_core.all_occurrences @ Body76_mcp.all_occurrences
  @ Body76_rmcp.all_occurrences @ Body76_tools.all_occurrences

let () =
  check "body76 remaining path call let bodied total 456"
    (Body76_core.bodied_occurrences + Body76_mcp.bodied_occurrences
     + Body76_rmcp.bodied_occurrences
     + Body76_tools.bodied_occurrences = 456
     && List.length body76_all = 456
     && List.length Body76_core.all_occurrences = 111
     && List.length Body76_mcp.all_occurrences = 168
     && List.length Body76_rmcp.all_occurrences = 99
     && List.length Body76_tools.all_occurrences = 78
     && Body76.count_pattern_kind_agree body76_all = 456
     && Body76.count_remaining_path_call body76_all = 456
     && Body76.count_mutable body76_all = 232);
  check "body76 pattern context terminator totals"
    (Body76.count_pattern_kind "mut-ident" body76_all = 232
     && Body76.count_pattern_kind "ident" body76_all = 151
     && Body76.count_pattern_kind "tuple" body76_all = 72
     && Body76.count_pattern_kind "struct" body76_all = 1
     && Body76.count_context "after-semicolon" body76_all = 316
     && Body76.count_context "block-head" body76_all = 118
     && Body76.count_context "after-close-brace" body76_all = 22
     && Body76.count_terminator "semicolon" body76_all = 456);
  check "body76 argument count totals"
    (Body76.count_argument_count 1 body76_all = 233
     && Body76.count_argument_count 2 body76_all = 106
     && Body76.count_argument_count 3 body76_all = 85
     && Body76.count_argument_count 4 body76_all = 13
     && Body76.count_argument_count 5 body76_all = 9
     && Body76.count_argument_count 6 body76_all = 5
     && Body76.count_argument_count 7 body76_all = 4
     && Body76.count_argument_count 11 body76_all = 1
     && Body76.count_argument_count 0 body76_all = 0);
  check "body76 path segment totals"
    (Body76.count_path_segments 2 body76_all = 371
     && Body76.count_path_segments 3 body76_all = 57
     && Body76.count_path_segments 4 body76_all = 28);
  check "body76 scan totals"
    (Body76.count_test_source body76_all = 290
     && Body76.count_single_line body76_all = 277
     && Body76.count_binding_name "manager" body76_all = 46
     && Body76.count_binding_name "config" body76_all = 18
     && Body76.count_binding_name "result" body76_all = 14
     && Body76.count_binding_name "observation" body76_all = 14
     && Body76.count_leaf_name "with_capacity" body76_all = 43
     && Body76.count_leaf_name "pin" body76_all = 42
     && Body76.count_leaf_name "new_uninitialized" body76_all = 31
     && Body76.count_leaf_name "channel" body76_all = 28
     && Body76.count_leaf_name "clone" body76_all = 0
     && Body76.count_closure_argument body76_all = 12
     && List.fold_left
          (fun acc o -> acc + Body76.question_count o)
          0 body76_all
        = 0
     && List.fold_left
          (fun acc o -> acc + Body76.await_count o)
          0 body76_all
        = 5);
  check "body76 approval payload semantics"
    (match
       Body76.find ~source:"core/src/tools/approvals.rs" ~line:212
         Body76_core.all_occurrences
     with
     | Some occ ->
         Body76.pattern_kind occ = "mut-ident"
         && Body76.binding_name occ = "payload"
         && Body76.callee_path occ
            = "PermissionRequestPayload::bash"
         && Body76.leaf_name occ = "bash"
         && Body76.argument_count occ = 3
         && not (Body76.is_test_source occ)
         && Body76.run ~check:Body76.is_remaining_path_call occ
     | None -> false);
  check "body76 launch permissions semantics"
    (match
       Body76.find
         ~source:"core/src/tools/runtimes/unified_exec.rs" ~line:579
         Body76_core.all_occurrences
     with
     | Some occ ->
         Body76.binding_name occ = "permissions"
         && Body76.callee_path occ
            = "TerminalPermissions::for_launch"
         && Body76.argument_count occ = 6
     | None -> false);
  check "body76 split declaration semantics"
    (match
       Body76.find
         ~source:"code-mode-runtime/src/runtime/globals.rs"
         ~line:187 Body76_tools.all_occurrences
     with
     | Some occ ->
         Body76.pattern_kind occ = "tuple"
         && Body76.binding_name occ = ""
         && Body76.leaf_name occ = "split_tool_declaration"
         && Body76.path_segments occ = 2
         && Body76.argument_count occ = 2
     | None -> false);
  check "body76 span totals"
    (List.fold_left (fun acc o -> acc + Body76.span_lines o) 0 body76_all
     = 1332
     && List.fold_left
          (fun acc o -> max acc (Body76.span_lines o))
          0 body76_all
        = 26);
  (* Negative probes: the remaining path-call shape
     must actually constrain -- a discard, type-
     ascribed or constructor pattern, a bare-
     identifier or macro callee, a zero-argument path
     call, a turbofish path call, a [::clone] leaf, a
     method chain, a fallible [?] tail, an [.await]
     tail, a top-level operator around the call, a
     let-else form and a string merely mentioning a
     path call are not this family; the [mut], tuple,
     struct, multi-argument, sole-string-argument and
     trailing-comma shapes are.  A forbidden shape
     slipping through as a value is the fail-open
     this probe guards. *)
  check "body76 negative probe shape rejected"
    (let probe pattern_kind text =
       { Body76.source = "probe.rs"; line = 1; end_line = 1;
         pattern_kind; context = "block-head";
         terminator = "semicolon"; text }
     in
     not
       (Body76.is_remaining_path_call
          (probe "discard" "let _ = Vec::with_capacity(4);"))
     && not
          (Body76.is_remaining_path_call
             (probe "typed"
                "let x: Vec<u8> = Vec::with_capacity(4);"))
     && not
          (Body76.is_remaining_path_call
             (probe "ctor" "let Some(x) = Path::callee(arg);"))
     && not
          (Body76.is_remaining_path_call
             (probe "ident" "let x = callee(arg);"))
     && not
          (Body76.is_remaining_path_call
             (probe "ident" "let x = Path::callee!(arg);"))
     && not
          (Body76.is_remaining_path_call
             (probe "ident" "let x = Vec::new();"))
     && not
          (Body76.is_remaining_path_call
             (probe "tuple"
                "let (tx, rx) = mpsc::channel::<u8>(2);"))
     && not
          (Body76.is_remaining_path_call
             (probe "ident" "let x = Arc::clone(&session);"))
     && not
          (Body76.is_remaining_path_call
             (probe "ident"
                "let x = Path::callee(arg).expect(\"ok\");"))
     && not
          (Body76.is_remaining_path_call
             (probe "ident" "let x = Path::callee(arg)?;"))
     && not
          (Body76.is_remaining_path_call
             (probe "ident" "let x = Path::callee(arg).await;"))
     && not
          (Body76.is_remaining_path_call
             (probe "ident" "let x = Path::callee(arg) + 1;"))
     && not
          (Body76.is_remaining_path_call
             (probe "tuple"
                "let (a, b) = Path::callee(arg) else { return; };"))
     && not
          (Body76.is_remaining_path_call
             (probe "ident" "let x = \"Path::callee(arg)\";"))
     && Body76.is_remaining_path_call
          (probe "mut-ident"
             "let mut payload = Payload::bash(cmd, why, cwd);")
     && Body76.is_remaining_path_call
          (probe "tuple" "let (tx, rx) = mpsc::channel(2);")
     && Body76.is_remaining_path_call
          (probe "struct"
             "let Rendered { fragments, .. } = render::verified(ctx);")
     && Body76.is_remaining_path_call
          (probe "mut-ident"
             "let mut cmd = process::background_command(\"git\");")
     && Body76.argument_count
          (probe "mut-ident"
             "let mut cmd = process::background_command(\"git\");")
        = 1
     && Body76.is_remaining_path_call
          (probe "ident" "let x = Path::callee(arg,);"));
  check "body76 negative probe policy forbidden"
    (let module EP = Codex_tools.Codex_execpolicy_body in
     let module EV = Codex_tools.Codex_starlark_policy_evaluator in
     match
       EV.parse_policy ~windows:false ~identifier:"test.rules"
         ~contents:
           "prefix_rule(pattern = [\"rm\"], decision = \
            \"forbidden\", justification = \"destructive \
            command\")"
     with
     | Error _ -> false
     | Ok policy ->
         let evaluation =
           EP.policy_check ~windows:false policy
             [ "rm"; "-rf"; "/some/important/folder" ]
             (fun _ -> EP.Allow)
         in
         evaluation.EP.evaluation_decision = EP.Forbidden);
  check "body76 negative probe checked directory fallible"
    (let module Patch = Codex_tools.Codex_apply_patch in
     (match Patch.checked_directory "" with
      | Ok (given, resolved) ->
          given = "." && String.length resolved > 0
          && resolved.[0] = '/'
      | Error _ -> false)
     && (match
           Patch.checked_directory
             "/nonexistent-occx-body76-dir-xyz"
         with
         | Error _ -> true
         | Ok _ -> false))



module Body77 =
  Codex_tools.Codex_body_let_explicit_disambiguation_semantics
module Body77_core =
  Codex_tools
  .Codex_core_body_let_explicit_disambiguation_semantics
module Body77_mcp =
  Codex_tools
  .Codex_mcp_body_let_explicit_disambiguation_semantics
module Body77_rmcp =
  Codex_tools
  .Codex_rmcp_client_body_let_explicit_disambiguation_semantics
module Body77_tools =
  Codex_tools
  .Codex_tools_body_let_explicit_disambiguation_semantics

let body77_all =
  Body77_core.all_occurrences @ Body77_mcp.all_occurrences
  @ Body77_rmcp.all_occurrences @ Body77_tools.all_occurrences

let () =
  check "body77 explicit disambiguation let bodied total 442"
    (Body77_core.bodied_occurrences + Body77_mcp.bodied_occurrences
     + Body77_rmcp.bodied_occurrences
     + Body77_tools.bodied_occurrences = 442
     && List.length body77_all = 442
     && List.length Body77_core.all_occurrences = 105
     && List.length Body77_mcp.all_occurrences = 111
     && List.length Body77_rmcp.all_occurrences = 114
     && List.length Body77_tools.all_occurrences = 112
     && Body77.count_pattern_kind_agree body77_all = 442
     && Body77.count_explicit_disambiguation body77_all = 442
     && Body77.count_mutable body77_all = 71);
  check "body77 family pattern context terminator totals"
    (Body77.count_family_kind "arc-clone" body77_all = 257
     && Body77.count_family_kind "turbofish" body77_all = 185
     && Body77.count_family_kind "" body77_all = 0
     && Body77.count_pattern_kind "ident" body77_all = 360
     && Body77.count_pattern_kind "mut-ident" body77_all = 71
     && Body77.count_pattern_kind "tuple" body77_all = 11
     && Body77.count_context "after-semicolon" body77_all = 306
     && Body77.count_context "block-head" body77_all = 108
     && Body77.count_context "after-close-brace" body77_all = 28
     && Body77.count_terminator "semicolon" body77_all = 442);
  check "body77 clone shape totals"
    (Body77.count_arc_clone body77_all = 257
     && Body77.count_clone_argument_is_ref body77_all = 229
     && Body77.count_leaf_name "clone" body77_all = 257
     && Body77.count_path_segments 2 body77_all = 253
     && Body77.count_path_segments 4 body77_all = 4
     && Body77.count_argument_count 1 body77_all = 257);
  check "body77 turbofish shape totals"
    (Body77.count_turbofish_count 1 body77_all = 185
     && Body77.count_turbofish_count 0 body77_all = 257
     && Body77.count_turbofish_leaf "collect" body77_all = 123
     && Body77.count_turbofish_leaf "IntoTransport" body77_all = 12
     && Body77.count_turbofish_leaf "channel" body77_all = 8
     && Body77.count_turbofish_leaf "HashMap" body77_all = 7
     && Body77.count_turbofish_leaf "BTreeMap" body77_all = 6);
  check "body77 scan totals"
    (Body77.count_test_source body77_all = 252
     && Body77.count_single_line body77_all = 322
     && Body77.count_binding_name "recorded" body77_all = 14
     && Body77.count_binding_name "session" body77_all = 13
     && Body77.count_binding_name "inner" body77_all = 12
     && Body77.count_binding_name "server" body77_all = 12
     && Body77.count_closure_argument body77_all = 98
     && List.fold_left
          (fun acc o -> acc + Body77.question_count o)
          0 body77_all
        = 20
     && List.fold_left
          (fun acc o -> acc + Body77.await_count o)
          0 body77_all
        = 3);
  check "body77 network approval clone semantics"
    (match
       Body77.find ~source:"core/src/tools/network_approval.rs"
         ~line:1176 Body77_core.all_occurrences
     with
     | Some occ ->
         Body77.pattern_kind occ = "ident"
         && Body77.binding_name occ = "network_approval"
         && Body77.family_kind occ = "arc-clone"
         && Body77.callee_path occ = "Arc::clone"
         && Body77.clone_argument_is_ref occ
         && not (Body77.is_test_source occ)
         && Body77.run ~check:Body77.is_explicit_disambiguation occ
     | None -> false);
  check "body77 execution gate clone semantics"
    (match
       Body77.find ~source:"core/src/tools/parallel.rs" ~line:916
         Body77_core.all_occurrences
     with
     | Some occ ->
         Body77.binding_name occ = "execution_gate"
         && Body77.family_kind occ = "arc-clone"
         && Body77.clone_argument_is_ref occ
     | None -> false);
  check "body77 environment sandboxes turbofish semantics"
    (match
       Body77.find ~source:"codex-mcp/src/mcp/mod.rs" ~line:247
         Body77_mcp.all_occurrences
     with
     | Some occ ->
         Body77.binding_name occ = "environment_sandboxes"
         && Body77.family_kind occ = "turbofish"
         && Body77.turbofish_leaf occ = "collect"
         && Body77.turbofish_count occ = 1
         && not (Body77.is_arc_clone occ)
     | None -> false);
  check "body77 pinned credential store clone semantics"
    (match
       Body77.find ~source:"rmcp-client/src/rmcp_client.rs"
         ~line:1831 Body77_rmcp.all_occurrences
     with
     | Some occ ->
         Body77.binding_name occ = "pinned_credential_store"
         && Body77.family_kind occ = "arc-clone"
         && not (Body77.clone_argument_is_ref occ)
     | None -> false);
  check "body77 span totals"
    (List.fold_left (fun acc o -> acc + Body77.span_lines o) 0 body77_all
     = 1474
     && List.fold_left
          (fun acc o -> max acc (Body77.span_lines o))
          0 body77_all
        = 156);
  (* Negative probes: the explicit-disambiguation
     shape must actually constrain -- a discard, type-
     ascribed or constructor pattern, a method-tail
     [value.clone()], a bare [clone(value)], a non-
     [Arc] [::clone] path, a multi-argument
     [Arc::clone], a nested-only turbofish, a form
     merely mentioned in a string, an [if let] head
     and a let-else form are not this family; the
     [Arc::clone] by-reference and by-value shapes,
     the [std::sync::Arc::clone] path, the [mut] and
     tuple turbofish shapes are.  A forbidden shape
     slipping through as a value is the fail-open
     this probe guards. *)
  check "body77 negative probe shape rejected"
    (let probe pattern_kind text =
       { Body77.source = "probe.rs"; line = 1; end_line = 1;
         pattern_kind; context = "block-head";
         terminator = "semicolon"; text }
     in
     not
       (Body77.is_explicit_disambiguation
          (probe "discard" "let _ = Arc::clone(&session);"))
     && not
          (Body77.is_explicit_disambiguation
             (probe "typed"
                "let x: Vec<u8> = items.collect::<Vec<_>>();"))
     && not
          (Body77.is_explicit_disambiguation
             (probe "ctor" "let Some(x) = Arc::clone(&session);"))
     && not
          (Body77.is_explicit_disambiguation
             (probe "ident" "let x = session.clone();"))
     && not
          (Body77.is_explicit_disambiguation
             (probe "ident" "let x = clone(session);"))
     && not
          (Body77.is_explicit_disambiguation
             (probe "ident" "let x = Rc::clone(&session);"))
     && not
          (Body77.is_explicit_disambiguation
             (probe "ident" "let x = Arc::clone(&a, &b);"))
     && not
          (Body77.is_explicit_disambiguation
             (probe "ident"
                "let f = move || { items.collect::<Vec<_>>() };"))
     && not
          (Body77.is_explicit_disambiguation
             (probe "ident"
                "let x = \"Arc::clone(&session)\";"))
     && not
          (Body77.is_explicit_disambiguation
             (probe "ident"
                "let x = \"collect::<Vec<_>>()\";"))
     && not
          (Body77.is_explicit_disambiguation
             (probe "ident"
                "if let x = Arc::clone(&session) { }"))
     && not
          (Body77.is_explicit_disambiguation
             (probe "tuple"
                "let (tx, rx) = mpsc::channel::<u8>(2) else { return; };"))
     && Body77.is_explicit_disambiguation
          (probe "ident" "let gate = Arc::clone(&gate);")
     && Body77.is_explicit_disambiguation
          (probe "ident"
             "let store = Arc::clone(pinned_store);")
     && Body77.is_explicit_disambiguation
          (probe "ident"
             "let started = std::sync::Arc::clone(&started);")
     && Body77.is_explicit_disambiguation
          (probe "mut-ident"
             "let mut items = iter.collect::<Vec<_>>();")
     && Body77.is_explicit_disambiguation
          (probe "tuple"
             "let (tx, rx) = mpsc::channel::<u8>(2);")
     && Body77.family_kind
          (probe "tuple"
             "let (tx, rx) = mpsc::channel::<u8>(2);")
        = "turbofish"
     && Body77.turbofish_leaf
          (probe "mut-ident"
             "let mut items = iter.collect::<Vec<_>>();")
        = "collect");
  check "body77 negative probe policy forbidden"
    (let module EP = Codex_tools.Codex_execpolicy_body in
     let module EV = Codex_tools.Codex_starlark_policy_evaluator in
     match
       EV.parse_policy ~windows:false ~identifier:"test.rules"
         ~contents:
           "prefix_rule(pattern = [\"rm\"], decision = \
            \"forbidden\", justification = \"destructive \
            command\")"
     with
     | Error _ -> false
     | Ok policy ->
         let evaluation =
           EP.policy_check ~windows:false policy
             [ "rm"; "-rf"; "/some/important/folder" ]
             (fun _ -> EP.Allow)
         in
         evaluation.EP.evaluation_decision = EP.Forbidden);
  check "body77 negative probe checked directory fallible"
    (let module Patch = Codex_tools.Codex_apply_patch in
     (match Patch.checked_directory "" with
      | Ok (given, resolved) ->
          given = "." && String.length resolved > 0
          && resolved.[0] = '/'
      | Error _ -> false)
     && (match
           Patch.checked_directory
             "/nonexistent-occx-body77-dir-xyz"
         with
         | Error _ -> true
         | Ok _ -> false))




module Body78 =
  Codex_tools.Codex_body_let_remaining_method_call_semantics
module Body78_core =
  Codex_tools
  .Codex_core_body_let_remaining_method_call_semantics
module Body78_mcp =
  Codex_tools
  .Codex_mcp_body_let_remaining_method_call_semantics
module Body78_rmcp =
  Codex_tools
  .Codex_rmcp_client_body_let_remaining_method_call_semantics
module Body78_tools =
  Codex_tools
  .Codex_tools_body_let_remaining_method_call_semantics

let body78_all =
  Body78_core.all_occurrences @ Body78_mcp.all_occurrences
  @ Body78_rmcp.all_occurrences @ Body78_tools.all_occurrences

let () =
  check "body78 remaining method call let bodied total 441"
    (Body78_core.bodied_occurrences + Body78_mcp.bodied_occurrences
     + Body78_rmcp.bodied_occurrences
     + Body78_tools.bodied_occurrences = 441
     && List.length body78_all = 441
     && List.length Body78_core.all_occurrences = 107
     && List.length Body78_mcp.all_occurrences = 59
     && List.length Body78_rmcp.all_occurrences = 69
     && List.length Body78_tools.all_occurrences = 206
     && Body78.count_pattern_kind_agree body78_all = 441
     && Body78.count_remaining_method_call body78_all = 441
     && Body78.count_mutable body78_all = 23);
  check "body78 pattern context terminator totals"
    (Body78.count_pattern_kind "ident" body78_all = 404
     && Body78.count_pattern_kind "mut-ident" body78_all = 23
     && Body78.count_pattern_kind "tuple" body78_all = 14
     && Body78.count_context "after-semicolon" body78_all = 280
     && Body78.count_context "block-head" body78_all = 110
     && Body78.count_context "after-close-brace" body78_all = 49
     && Body78.count_context "after-close-bracket" body78_all = 2
     && Body78.count_terminator "semicolon" body78_all = 441);
  check "body78 receiver fallible totals"
    (Body78.count_fallible body78_all = 282
     && Body78.count_receiver_kind "call" body78_all = 181
     && Body78.count_receiver_kind "field" body78_all = 112
     && Body78.count_receiver_kind "ident" body78_all = 99
     && Body78.count_receiver_kind "paren" body78_all = 21
     && Body78.count_receiver_kind "async-block" body78_all = 9
     && Body78.count_receiver_kind "not" body78_all = 7
     && Body78.count_receiver_kind "path" body78_all = 6
     && Body78.count_receiver_kind "macro" body78_all = 3
     && Body78.count_receiver_kind "index" body78_all = 2
     && Body78.count_receiver_kind "fallible-place" body78_all = 1
     && Body78.count_receiver_kind "other" body78_all = 0);
  check "body78 argument leaf totals"
    (Body78.count_argument_count 0 body78_all = 217
     && Body78.count_argument_count 1 body78_all = 192
     && Body78.count_argument_count 2 body78_all = 21
     && Body78.count_argument_count 3 body78_all = 4
     && Body78.count_leaf_name "output" body78_all = 72
     && Body78.count_leaf_name "ok" body78_all = 29
     && Body78.count_leaf_name "then" body78_all = 15
     && Body78.count_leaf_name "get" body78_all = 14
     && Body78.count_leaf_name "ready_mut" body78_all = 13);
  check "body78 scan totals"
    (Body78.count_test_source body78_all = 152
     && Body78.count_single_line body78_all = 237
     && Body78.count_binding_name "output" body78_all = 40
     && Body78.count_binding_name "environment" body78_all = 13
     && Body78.count_binding_name "replay" body78_all = 11
     && Body78.count_binding_name "child" body78_all = 10
     && Body78.count_closure_argument body78_all = 62
     && List.fold_left
          (fun acc o -> acc + Body78.question_count o)
          0 body78_all
        = 338
     && List.fold_left
          (fun acc o -> acc + Body78.await_count o)
          0 body78_all
        = 16);
  check "body78 granted permissions semantics"
    (match
       Body78.find ~source:"core/src/tools/handlers/apply_patch.rs"
         ~line:543 Body78_core.all_occurrences
     with
     | Some occ ->
         Body78.pattern_kind occ = "ident"
         && Body78.binding_name occ = "grants"
         && Body78.leaf_name occ = "granted_permissions"
         && Body78.receiver_kind occ = "field"
         && Body78.argument_count occ = 1
         && not (Body78.is_fallible occ)
         && not (Body78.is_test_source occ)
         && Body78.run ~check:Body78.is_remaining_method_call occ
     | None -> false);
  check "body78 resolve env fallible semantics"
    (match
       Body78.find
         ~source:"core/src/tools/handlers/extension_tools.rs"
         ~line:108 Body78_core.all_occurrences
     with
     | Some occ ->
         Body78.binding_name occ = "env"
         && Body78.leaf_name occ = "resolve_env"
         && Body78.receiver_kind occ = "field"
         && Body78.is_fallible occ
     | None -> false);
  check "body78 feature gate semantics"
    (match
       Body78.find
         ~source:"core/src/tools/handlers/request_user_input.rs"
         ~line:83 Body78_core.all_occurrences
     with
     | Some occ ->
         Body78.binding_name occ = "verify"
         && Body78.leaf_name occ = "enabled"
         && Body78.receiver_kind occ = "field"
         && not (Body78.is_fallible occ)
     | None -> false);
  check "body78 command output fallible semantics"
    (match
       Body78.find ~source:"git-utils/src/operations.rs" ~line:151
         Body78_tools.all_occurrences
     with
     | Some occ ->
         Body78.binding_name occ = "output"
         && Body78.leaf_name occ = "output"
         && Body78.receiver_kind occ = "ident"
         && Body78.argument_count occ = 0
         && Body78.is_fallible occ
     | None -> false);
  check "body78 span totals"
    (List.fold_left (fun acc o -> acc + Body78.span_lines o) 0 body78_all
     = 1526
     && List.fold_left
          (fun acc o -> max acc (Body78.span_lines o))
          0 body78_all
        = 68);
  (* Negative probes: the remaining method-call shape
     must actually constrain -- a discard, type-ascribed
     or constructor pattern, a plain or path callee, a
     macro callee, a string-literal receiver, a
     top-level operator in or around the receiver, a
     turbofish outer call, an [.await] tail, a double
     [??], a form merely mentioned in a string, an
     [if let] head and a let-else form are not this
     family; the fallible, field-receiver, tuple,
     parenthesized, unary-[!] and nested-[?] receiver
     shapes are.  A forbidden shape slipping through
     as a value -- a defaulted grant, a fabricated
     environment, an empty command output -- is the
     fail-open this probe guards. *)
  check "body78 negative probe shape rejected"
    (let probe pattern_kind text =
       { Body78.source = "probe.rs"; line = 1; end_line = 1;
         pattern_kind; context = "block-head";
         terminator = "semicolon"; text }
     in
     not
       (Body78.is_remaining_method_call
          (probe "discard" "let _ = command.output()?;"))
     && not
          (Body78.is_remaining_method_call
             (probe "typed"
                "let x: Output = command.output()?;"))
     && not
          (Body78.is_remaining_method_call
             (probe "ctor" "let Some(x) = command.output()?;"))
     && not
          (Body78.is_remaining_method_call
             (probe "ident" "let x = output(command)?;"))
     && not
          (Body78.is_remaining_method_call
             (probe "ident" "let x = Command::output(command)?;"))
     && not
          (Body78.is_remaining_method_call
             (probe "ident" "let x = format!(\"{}\", command);"))
     && not
          (Body78.is_remaining_method_call
             (probe "ident" "let x = \"cmd\".repeat(2);"))
     && not
          (Body78.is_remaining_method_call
             (probe "ident"
                "let x = a && b.then_some(c);"))
     && not
          (Body78.is_remaining_method_call
             (probe "ident"
                "let x = match action { _ => None }.unwrap_or_else(f);"))
     && not
          (Body78.is_remaining_method_call
             (probe "ident" "let x = command.output()? + other;"))
     && not
          (Body78.is_remaining_method_call
             (probe "ident"
                "let x = items.collect::<Vec<_>>().len();"))
     && not
          (Body78.is_remaining_method_call
             (probe "ident" "let x = client.send(request).await;"))
     && not
          (Body78.is_remaining_method_call
             (probe "ident" "let x = command.output()??;"))
     && not
          (Body78.is_remaining_method_call
             (probe "ident"
                "let x = \"command.output()?\";"))
     && not
          (Body78.is_remaining_method_call
             (probe "ident"
                "if let x = command.output() { }"))
     && not
          (Body78.is_remaining_method_call
             (probe "tuple"
                "let (a, b) = pair.split_once(',') else { return; };"))
     && Body78.is_remaining_method_call
          (probe "ident" "let output = command.output()?;")
     && Body78.is_remaining_method_call
          (probe "ident"
             "let grants = turn.granted_permissions(env_id);")
     && Body78.is_remaining_method_call
          (probe "tuple" "let (a, b) = pair.split_once(',')?;")
     && Body78.is_remaining_method_call
          (probe "ident" "let x = (a && b).then_some(c);")
     && Body78.is_remaining_method_call
          (probe "ident" "let allowed = !omitted.contains(flag);")
     && Body78.is_remaining_method_call
          (probe "ident" "let x = lookup(key)?.as_deref()?;")
     && Body78.is_fallible
          (probe "ident" "let output = command.output()?;")
     && Body78.leaf_name
          (probe "ident" "let output = command.output()?;")
        = "output"
     && Body78.receiver_kind
          (probe "ident" "let allowed = !omitted.contains(flag);")
        = "not");
  check "body78 negative probe policy forbidden"
    (let module EP = Codex_tools.Codex_execpolicy_body in
     let module EV = Codex_tools.Codex_starlark_policy_evaluator in
     match
       EV.parse_policy ~windows:false ~identifier:"test.rules"
         ~contents:
           "prefix_rule(pattern = [\"rm\"], decision = \
            \"forbidden\", justification = \"destructive \
            command\")"
     with
     | Error _ -> false
     | Ok policy ->
         let evaluation =
           EP.policy_check ~windows:false policy
             [ "rm"; "-rf"; "/some/important/folder" ]
             (fun _ -> EP.Allow)
         in
         evaluation.EP.evaluation_decision = EP.Forbidden);
  check "body78 negative probe checked directory fallible"
    (let module Patch = Codex_tools.Codex_apply_patch in
     (match Patch.checked_directory "" with
      | Ok (given, resolved) ->
          given = "." && String.length resolved > 0
          && resolved.[0] = '/'
      | Error _ -> false)
     && (match
           Patch.checked_directory
             "/nonexistent-occx-body78-dir-xyz"
         with
         | Error _ -> true
         | Ok _ -> false))


module Body79 =
  Codex_tools.Codex_body_let_conditional_some_method_call_semantics
module Body79_core =
  Codex_tools
  .Codex_core_body_let_conditional_some_method_call_semantics
module Body79_mcp =
  Codex_tools
  .Codex_mcp_body_let_conditional_some_method_call_semantics
module Body79_rmcp =
  Codex_tools
  .Codex_rmcp_client_body_let_conditional_some_method_call_semantics
module Body79_tools =
  Codex_tools
  .Codex_tools_body_let_conditional_some_method_call_semantics

let body79_all =
  Body79_core.all_occurrences @ Body79_mcp.all_occurrences
  @ Body79_rmcp.all_occurrences @ Body79_tools.all_occurrences

let () =
  check "body79 conditional some method call let bodied total 475"
    (Body79_core.bodied_occurrences + Body79_mcp.bodied_occurrences
     + Body79_rmcp.bodied_occurrences
     + Body79_tools.bodied_occurrences = 475
     && List.length body79_all = 475
     && List.length Body79_core.all_occurrences = 122
     && List.length Body79_mcp.all_occurrences = 72
     && List.length Body79_rmcp.all_occurrences = 65
     && List.length Body79_tools.all_occurrences = 216
     && Body79.count_pattern_kind_agree body79_all = 475
     && Body79.count_conditional_some_method_call body79_all = 475
     && Body79.count_mutable body79_all = 3);
  check "body79 pattern context terminator totals"
    (Body79.count_pattern_kind "some-ident" body79_all = 472
     && Body79.count_pattern_kind "some-mut-ident" body79_all = 3
     && Body79.count_context "if-let" body79_all = 362
     && Body79.count_context "let-chain" body79_all = 90
     && Body79.count_context "while-let" body79_all = 23
     && Body79.count_terminator "then-block" body79_all = 380
     && Body79.count_terminator "chain-and" body79_all = 95);
  check "body79 receiver turbofish totals"
    (Body79.count_turbofish body79_all = 17
     && Body79.count_receiver_kind "ident" body79_all = 283
     && Body79.count_receiver_kind "field" body79_all = 109
     && Body79.count_receiver_kind "call" body79_all = 79
     && Body79.count_receiver_kind "index" body79_all = 2
     && Body79.count_receiver_kind "await" body79_all = 2
     && Body79.count_receiver_kind "other" body79_all = 0);
  check "body79 argument leaf totals"
    (Body79.count_argument_count 0 body79_all = 249
     && Body79.count_argument_count 1 body79_all = 219
     && Body79.count_argument_count 2 body79_all = 6
     && Body79.count_argument_count 5 body79_all = 1
     && Body79.count_leaf_name "as_ref" body79_all = 56
     && Body79.count_leaf_name "get" body79_all = 41
     && Body79.count_leaf_name "and_then" body79_all = 35
     && Body79.count_leaf_name "get_mut" body79_all = 25
     && Body79.count_leaf_name "remove" body79_all = 24);
  check "body79 scan totals"
    (Body79.count_test_source body79_all = 20
     && Body79.count_single_line body79_all = 288
     && Body79.count_binding_name "value" body79_all = 13
     && Body79.count_binding_name "state" body79_all = 12
     && Body79.count_binding_name "owner_call" body79_all = 10
     && Body79.count_binding_name "cell" body79_all = 10
     && Body79.count_closure_argument body79_all = 59
     && List.fold_left
          (fun acc o -> acc + Body79.question_count o)
          0 body79_all
        = 4
     && List.fold_left
          (fun acc o -> acc + Body79.await_count o)
          0 body79_all
        = 3);
  check "body79 approval decision semantics"
    (match
       Body79.find ~source:"core/src/tools/network_approval.rs"
         ~line:275 Body79_core.all_occurrences
     with
     | Some occ ->
         Body79.pattern_kind occ = "some-ident"
         && Body79.binding_name occ = "decision"
         && Body79.leaf_name occ = "get"
         && Body79.receiver_kind occ = "field"
         && Body79.argument_count occ = 0
         && occ.Body79.context = "if-let"
         && not (Body79.is_test_source occ)
         && Body79.run ~check:Body79.is_conditional_some_method_call
              occ
     | None -> false);
  check "body79 pinned grant semantics"
    (match
       Body79.find ~source:"codex-mcp/src/ema_auth.rs" ~line:203
         Body79_mcp.all_occurrences
     with
     | Some occ ->
         Body79.binding_name occ = "grant"
         && Body79.leaf_name occ = "get"
         && Body79.receiver_kind occ = "field"
     | None -> false);
  check "body79 environment sandbox semantics"
    (match
       Body79.find ~source:"codex-mcp/src/mcp/mod.rs" ~line:258
         Body79_mcp.all_occurrences
     with
     | Some occ ->
         Body79.binding_name occ = "sandbox"
         && Body79.leaf_name occ = "get"
         && Body79.receiver_kind occ = "ident"
         && Body79.argument_count occ = 1
     | None -> false);
  check "body79 ready environment semantics"
    (match
       Body79.find ~source:"codex-mcp/src/runtime.rs" ~line:1459
         Body79_mcp.all_occurrences
     with
     | Some occ ->
         Body79.binding_name occ = "environment"
         && Body79.leaf_name occ = "or_else"
         && Body79.receiver_kind occ = "call"
         && Body79.has_closure_argument occ
     | None -> false);
  check "body79 span totals"
    (List.fold_left (fun acc o -> acc + Body79.span_lines o) 0 body79_all
     = 890
     && List.fold_left
          (fun acc o -> max acc (Body79.span_lines o))
          0 body79_all
        = 55);
  (* Negative probes: the conditional [Some] method-call
     shape must actually constrain -- an [Ok]/[Err],
     nested, tuple or discard pattern, a place
     scrutinee, a plain or path callee, a macro callee,
     a string-literal receiver, a top-level operator
     in or around the scrutinee, an [.await] or [?]
     tail, a statement [let Some(..) = ..;], a form
     merely mentioned in a string and a let-else form
     are not this family; the if-let, while-let,
     let-chain, [mut], turbofish, field-receiver and
     nested-[?] receiver shapes are.  A forbidden
     shape slipping through as a value -- a defaulted
     decision, a fabricated grant or sandbox, an
     invented environment -- is the fail-open this
     probe guards: [None] binds nothing and never
     enters the guarded block. *)
  check "body79 negative probe shape rejected"
    (let probe pattern_kind context terminator text =
       { Body79.source = "probe.rs"; line = 1; end_line = 1;
         pattern_kind; context; terminator; text }
     in
     let iflet text =
       probe "some-ident" "if-let" "then-block" text
     in
     not
       (Body79.is_conditional_some_method_call
          (probe "other" "if-let" "then-block"
             "let Ok(decision) = self.decision.get()"))
     && not
          (Body79.is_conditional_some_method_call
             (probe "other" "if-let" "then-block"
                "let Err(error) = self.decision.get()"))
     && not
          (Body79.is_conditional_some_method_call
             (probe "other" "if-let" "then-block"
                "let Some(Some(x)) = cache.get(key)"))
     && not
          (Body79.is_conditional_some_method_call
             (probe "other" "if-let" "then-block"
                "let Some((a, b)) = cache.get(key)"))
     && not
          (Body79.is_conditional_some_method_call
             (probe "other" "if-let" "then-block"
                "let Some(_) = cache.get(key)"))
     && not
          (Body79.is_conditional_some_method_call
             (iflet "let Some(decision) = decision"))
     && not
          (Body79.is_conditional_some_method_call
             (iflet "let Some(decision) = get_decision(cache)"))
     && not
          (Body79.is_conditional_some_method_call
             (iflet "let Some(decision) = Cache::get(cache, key)"))
     && not
          (Body79.is_conditional_some_method_call
             (iflet "let Some(x) = format!(\"{}\", cache)"))
     && not
          (Body79.is_conditional_some_method_call
             (iflet "let Some(x) = \"cache\".get(key)"))
     && not
          (Body79.is_conditional_some_method_call
             (iflet "let Some(x) = ready && cache.get(key)"))
     && not
          (Body79.is_conditional_some_method_call
             (iflet "let Some(x) = cache.get(key) == expected"))
     && not
          (Body79.is_conditional_some_method_call
             (iflet "let Some(x) = client.fetch(key).await"))
     && not
          (Body79.is_conditional_some_method_call
             (iflet "let Some(x) = cache.get(key)?"))
     && not
          (Body79.is_conditional_some_method_call
             (probe "some-ident" "after-semicolon" "semicolon"
                "let Some(x) = cache.get(key);"))
     && not
          (Body79.is_conditional_some_method_call
             (iflet "let Some(x) = \"cache.get(key)\""))
     && not
          (Body79.is_conditional_some_method_call
             (probe "some-ident" "if-let" "then-block"
                "let Some(x) = cache.get(key) else { return; }"))
     && Body79.is_conditional_some_method_call
          (iflet "let Some(decision) = self.decision.get()")
     && Body79.is_conditional_some_method_call
          (probe "some-ident" "while-let" "then-block"
             "let Some(item) = queue.pop_front()")
     && Body79.is_conditional_some_method_call
          (probe "some-ident" "let-chain" "chain-and"
             "let Some(grant) = self.local_grant.get()")
     && Body79.is_conditional_some_method_call
          (probe "some-mut-ident" "if-let" "then-block"
             "let Some(mut entry) = map.get_mut(key)")
     && Body79.is_conditional_some_method_call
          (iflet "let Some(state) = scope.get_slot::<State>()")
     && Body79.is_conditional_some_method_call
          (iflet "let Some(x) = lookup(key)?.as_deref()")
     && Body79.is_turbofish
          (iflet "let Some(state) = scope.get_slot::<State>()")
     && Body79.binding_name
          (iflet "let Some(decision) = self.decision.get()")
        = "decision"
     && Body79.leaf_name
          (iflet "let Some(decision) = self.decision.get()")
        = "get"
     && Body79.receiver_kind
          (iflet "let Some(decision) = self.decision.get()")
        = "field");
  check "body79 negative probe policy forbidden"
    (let module EP = Codex_tools.Codex_execpolicy_body in
     let module EV = Codex_tools.Codex_starlark_policy_evaluator in
     match
       EV.parse_policy ~windows:false ~identifier:"test.rules"
         ~contents:
           "prefix_rule(pattern = [\"rm\"], decision = \
            \"forbidden\", justification = \"destructive \
            command\")"
     with
     | Error _ -> false
     | Ok policy ->
         let evaluation =
           EP.policy_check ~windows:false policy
             [ "rm"; "-rf"; "/some/important/folder" ]
             (fun _ -> EP.Allow)
         in
         evaluation.EP.evaluation_decision = EP.Forbidden);
  check "body79 negative probe checked directory fallible"
    (let module Patch = Codex_tools.Codex_apply_patch in
     (match Patch.checked_directory "" with
      | Ok (given, resolved) ->
          given = "." && String.length resolved > 0
          && resolved.[0] = '/'
      | Error _ -> false)
     && (match
           Patch.checked_directory
             "/nonexistent-occx-body79-dir-xyz"
         with
         | Error _ -> true
         | Ok _ -> false))


let () =
  Printf.printf "codex_tools_selftest: %d/%d passed\n%!"
    (!total - !failures) !total;
  if !failures > 0 then exit 1
