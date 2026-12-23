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
        approve_exec = (fun ~cmd:_ ~escalated:_ ~prefix:_ -> Error "denied-by-gate");
      }
  in
  check "assembly exec gate denial"
    (Assembly.dispatch_model_call denied
       (Assembly.model_call ~name:"exec_command"
          ~arguments:"{\"cmd\":\"echo x\"}")
     = "denied-by-gate");
  denied.Assembly.close ();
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
         (if contains first_line "DELETE" then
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
            Http.terminate client);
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
       (* https is explicit host-injection failure, not a downgrade *)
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
          | Some message -> contains message "host injection"
          | None -> false);
       https_assembly.Assembly.close ())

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
  check "http https unsupported scheme"
    (match Http.parse_url "https://example.com/mcp" with
     | Error (Http.Unsupported_scheme "https") -> true
     | _ -> false)

let () =
  Printf.printf "codex_tools_selftest: %d/%d passed\n%!"
    (!total - !failures) !total;
  if !failures > 0 then exit 1
