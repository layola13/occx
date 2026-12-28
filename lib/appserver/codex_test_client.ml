(* App-server test client semantic surface: the whole
   codex-rs/app-server-test-client crate (baseline openai/codex
   52baeae) transcribed as pure decisions / state machines /
   request builders / harness plans / validation over values.
   No socket is opened, no process is spawned, no login or
   dialogue flow runs (hard rule to 2026-12-24 07:36 CST): the
   live transports and child processes behind these decisions
   are the integrator/live backends, represented here by the
   exact plans, routing rules, and wording upstream uses.

   Upstream modules, one section each below:
   - src/main.rs (7 lines): tokio current_thread runtime,
     block_on(run()).
   - src/lib.rs (2319): Cli/CliCommand clap surface, run()
     dispatch, Endpoint resolution, BackgroundAppServer, serve
     + kill_listeners_on_same_port + shell_quote, every command
     harness (send-message[-v2], resume-message-v2,
     thread-resume, watch, trigger-*/no-trigger-* approvals,
     send-follow-up-v2, test-login, test-logout,
     get-account-rate-limits, model-list, thread-list,
     thread-{increment,decrement}-elicitation,
     live-elicitation-timeout-pause), dynamic-tools arg
     parsing, CodexClient construction (stdio spawn / websocket
     connect-with-retry), typed request wrappers, initialize
     handshake, send_request/write_request (trace injection +
     apiKey redaction), wait_for_response / next_notification
     routing, read_jsonrpc_message, handle_server_request
     (command/file-change approval auto-accept,
     request_user_input), write/read payload framing per
     transport, tracing init + TraceSummary, Drop shutdown.
   - src/request_user_input.rs (145) + _tests.rs (127):
     interactive prompt state machine and its two golden tests.
   - src/loopback_responses_server.rs (145): loopback Responses
     SSE stub server decisions (routing, canned body, HTTP
     request framing, content-length parsing).
   - src/plugin_analytics_capture.rs (107) + _tests.rs (97):
     JSONL capture reading + mutation-event validation.
   - src/plugin_analytics_smoke.rs (504): plugin-analytics-smoke
     harness plan, mock-provider config overrides, capture
     waiting/validation.
   - src/plugin_analytics_mutation_smoke.rs (488):
     install/uninstall mutation smoke + cleanup recovery,
     PASS/FAIL-* classification.
   - scripts/live_elicitation_hold.sh: elicitation hold helper
     script semantics (env contract, trap cleanup).
   - README.md / Cargo.toml / BUILD.bazel: command surface and
     dependency/data facts recorded as constants below.

   Reuse note (iron rule): Codex_json (ococ lib/json.ml shape,
   see its header) and Codex_rpc (JSONRPCMessage / RequestId,
   ococ lib/mcp.ml + lib/acp.ml JSON-RPC framing ancestry) are
   reused for every wire value; Codex_methods is the method
   table the wrappers name; dynamic-tool normalisation
   semantics already live in Codex_params
   (decode_dynamic_tool_specs), so parse_dynamic_tools_arg
   here only does the arg/file/array-vs-object layer upstream
   owns and hands values to that layer.  ococ lib/websocket.ml
   is a server-side RFC6455 frame codec for PTY routes, not a
   tungstenite client, and ococ has no app-server test client,
   approval auto-accepter, or analytics smoke harness, so
   those surfaces are new write. *)

module J = Codex_json
module R = Codex_rpc

(* ================= crate / packaging facts ================= *)

(* Cargo.toml: package codex-app-server-test-client, [lib]
   doctest = false, dev-dependency pretty_assertions; deps
   anyhow, clap(derive,env), codex-app-server-protocol,
   codex-core, codex-otel, codex-protocol,
   codex-utils-cargo-bin, codex-utils-cli, serde(derive),
   serde_json, tokio(rt), tracing, tracing-subscriber,
   tungstenite, url, uuid(v4).  BUILD.bazel: codex_rust_crate
   name app-server-test-client, crate_name
   codex_app_server_test_client, lib_data_extra carries
   scripts/live_elicitation_hold.sh (find_resource! target). *)
let crate_name = "codex_app_server_test_client"
let binary_name = "codex-app-server-test-client"
let lib_data_extra = [ "scripts/live_elicitation_hold.sh" ]

(* main.rs: Builder::new_current_thread().enable_all().build()?,
   runtime.block_on(codex_app_server_test_client::run()). *)
type main_runtime = { flavor : string; enable_all : bool; entry : string }

let main_runtime =
  { flavor = "current_thread"; enable_all = true; entry = "run" }

(* ================= constants (verbatim) ================= *)

(* lib.rs NOTIFICATIONS_TO_OPT_OUT: v2 item deltas the client
   opts out of at initialize (so stream_turn never sees them
   except command/exec/outputDelta-shaped deltas it prints via
   other variants). *)
let notifications_to_opt_out =
  [
    "command/exec/outputDelta";
    "item/agentMessage/delta";
    "item/plan/delta";
    "item/fileChange/outputDelta";
    "item/reasoning/summaryTextDelta";
    "item/reasoning/textDelta";
  ]

let app_server_graceful_shutdown_timeout_secs = 5
let app_server_graceful_shutdown_poll_interval_ms = 100
let default_analytics_enabled = true
let otel_service_name = "codex-app-server-test-client"

let trace_disabled_message =
  "Not enabled - enable tracing in $CODEX_HOME/config.toml to get a trace URL!"

let default_websocket_url = "ws://127.0.0.1:4222"
let websocket_connect_deadline_secs = 10
let websocket_connect_retry_sleep_ms = 50
let kill_listeners_term_grace_ms = 300
let serve_runtime_dir = "/tmp/codex-app-server-test-client"
let serve_log_file_name = "app-server.log"

(* initialize client_info (lib.rs): name/title fixed, version is
   env!("CARGO_PKG_VERSION") of this crate. *)
let client_info_name = "codex-toy-app-server"
let client_info_title = "Codex Toy App Server"

(* ================= Cli surface (clap) ================= *)

(* #[command(author = "Codex", version,
   about = "Bootstrap Codex app-server", long_about = None)] *)
let cli_author = "Codex"
let cli_about = "Bootstrap Codex app-server"

(* Global args, in declaration order.  All four are
   global = true (accepted before or after the subcommand). *)
type global_arg = {
  flag : string;
  short : char option;
  env : string option;
  value_name : string option;
  repeatable : bool;
  help : string;
}

let global_args =
  [
    {
      flag = "--codex-bin";
      short = None;
      env = Some "CODEX_BIN";
      value_name = None;
      repeatable = false;
      help =
        "Path to the `codex` CLI binary. When set, requests use stdio by \
         spawning `codex app-server` as a child process.";
    };
    {
      flag = "--url";
      short = None;
      env = Some "CODEX_APP_SERVER_URL";
      value_name = None;
      repeatable = false;
      help =
        "Existing websocket server URL to connect to. If neither \
         `--codex-bin` nor `--url` is provided, defaults to \
         `ws://127.0.0.1:4222`.";
    };
    {
      flag = "--config";
      short = Some 'c';
      env = None;
      value_name = Some "key=value";
      repeatable = true (* ArgAction::Append *);
      help = "Forwarded to the `codex` CLI as `--config key=value`. Repeatable.";
    };
    {
      flag = "--dynamic-tools";
      short = None;
      env = None;
      value_name = Some "json-or-@file";
      repeatable = false;
      help =
        "JSON array of dynamic tool specs or a single tool object. Prefix a \
         filename with '@' to read from a file.";
    };
  ]

(* CliCommand variants in declaration order with clap names
   (kebab-case of the variant unless #[command(name = ..)]
   overrides, which upstream sets exactly where kebab-casing
   would differ or for emphasis), positional/option shape, and
   doc-comment help first line. *)
type command_spec = {
  variant : string;
  name : string;
  args : string list;
  help : string;
  (* run() calls ensure_dynamic_tools_unused for this command *)
  dynamic_tools_forbidden : bool;
  (* run() resolves a plain Endpoint vs a shared websocket URL
     vs requiring --codex-bin only *)
  endpoint_kind : [ `Endpoint | `Shared_ws | `Codex_bin_only | `Serve ];
}

let command_specs =
  [
    {
      variant = "Serve";
      name = "serve";
      args = [ "--listen <ws://127.0.0.1:4222>"; "--kill" ];
      help = "Start `codex app-server` on a websocket endpoint in the background.";
      dynamic_tools_forbidden = true;
      endpoint_kind = `Serve;
    };
    {
      variant = "SendMessage";
      name = "send-message";
      args = [ "<USER_MESSAGE>" ];
      help = "Send a user message through the Codex app-server.";
      dynamic_tools_forbidden = true;
      endpoint_kind = `Endpoint;
    };
    {
      variant = "SendMessageV2";
      name = "send-message-v2";
      args = [ "--experimental-api"; "<USER_MESSAGE>" ];
      help = "Send a user message through the app-server V2 thread/turn APIs.";
      dynamic_tools_forbidden = false;
      endpoint_kind = `Endpoint;
    };
    {
      variant = "ResumeMessageV2";
      name = "resume-message-v2";
      args = [ "<THREAD_ID>"; "<USER_MESSAGE>" ];
      help = "Resume a V2 thread by id, then send a user message.";
      (* forbidden check happens inside resume_message_v2, not run() *)
      dynamic_tools_forbidden = true;
      endpoint_kind = `Endpoint;
    };
    {
      variant = "ThreadResume";
      name = "thread-resume";
      args = [ "<THREAD_ID>" ];
      help =
        "Resume a V2 thread and continuously stream notifications/events. \
         This command does not auto-exit; stop it with SIGINT/SIGTERM/SIGKILL.";
      dynamic_tools_forbidden = true;
      endpoint_kind = `Endpoint;
    };
    {
      variant = "Watch";
      name = "watch";
      args = [];
      help =
        "Initialize the app-server and dump all inbound messages until \
         interrupted. This command does not auto-exit; stop it with \
         SIGINT/SIGTERM/SIGKILL.";
      dynamic_tools_forbidden = true;
      endpoint_kind = `Endpoint;
    };
    {
      variant = "TriggerCmdApproval";
      name = "trigger-cmd-approval";
      args = [ "[USER_MESSAGE]" ];
      help = "Start a V2 turn that elicits an ExecCommand approval.";
      dynamic_tools_forbidden = false;
      endpoint_kind = `Endpoint;
    };
    {
      variant = "TriggerPatchApproval";
      name = "trigger-patch-approval";
      args = [ "[USER_MESSAGE]" ];
      help = "Start a V2 turn that elicits an ApplyPatch approval.";
      dynamic_tools_forbidden = false;
      endpoint_kind = `Endpoint;
    };
    {
      variant = "NoTriggerCmdApproval";
      name = "no-trigger-cmd-approval";
      args = [];
      help = "Start a V2 turn that should not elicit an ExecCommand approval.";
      dynamic_tools_forbidden = false;
      endpoint_kind = `Endpoint;
    };
    {
      variant = "SendFollowUpV2";
      name = "send-follow-up-v2";
      args = [ "<FIRST_MESSAGE>"; "<FOLLOW_UP_MESSAGE>" ];
      help = "Send two sequential V2 turns in the same thread to test follow-up behavior.";
      dynamic_tools_forbidden = false;
      endpoint_kind = `Endpoint;
    };
    {
      variant = "TestLogin";
      name = "test-login";
      args =
        [
          "--device-code (conflicts --amazon-bedrock)";
          "--amazon-bedrock (conflicts --device-code)";
          "--api-key <API_KEY>";
          "--region <REGION>";
        ];
      help = "Trigger a ChatGPT or Amazon Bedrock login flow.";
      dynamic_tools_forbidden = true;
      endpoint_kind = `Endpoint;
    };
    {
      variant = "TestLogout";
      name = "test-logout";
      args = [];
      help = "Log out of the current account and wait for the account update.";
      dynamic_tools_forbidden = true;
      endpoint_kind = `Endpoint;
    };
    {
      variant = "GetAccountRateLimits";
      name = "get-account-rate-limits";
      args = [];
      help = "Fetch the current account rate limits from the Codex app-server.";
      dynamic_tools_forbidden = true;
      endpoint_kind = `Endpoint;
    };
    {
      variant = "ModelList";
      name = "model-list";
      args = [];
      help = "List the available models from the Codex app-server.";
      dynamic_tools_forbidden = true;
      endpoint_kind = `Endpoint;
    };
    {
      variant = "ThreadList";
      name = "thread-list";
      args = [ "--limit <20>" ];
      help = "List stored threads from the Codex app-server.";
      dynamic_tools_forbidden = true;
      endpoint_kind = `Endpoint;
    };
    {
      variant = "ThreadIncrementElicitation";
      name = "thread-increment-elicitation";
      args = [ "<THREAD_ID>" ];
      help = "Increment the out-of-band elicitation pause counter for a thread.";
      dynamic_tools_forbidden = true;
      endpoint_kind = `Shared_ws;
    };
    {
      variant = "ThreadDecrementElicitation";
      name = "thread-decrement-elicitation";
      args = [ "<THREAD_ID>" ];
      help = "Decrement the out-of-band elicitation pause counter for a thread.";
      dynamic_tools_forbidden = true;
      endpoint_kind = `Shared_ws;
    };
    {
      variant = "LiveElicitationTimeoutPause";
      name = "live-elicitation-timeout-pause";
      args =
        [
          "--model <gpt-5> (env CODEX_E2E_MODEL)";
          "--workspace <path=.>";
          "--script <path>";
          "--hold-seconds <15>";
        ];
      help =
        "Run the live websocket harness that proves elicitation pause \
         prevents a 10s unified exec timeout from killing a 15s helper script.";
      dynamic_tools_forbidden = true;
      endpoint_kind = `Endpoint;
    };
    {
      variant = "PluginAnalyticsSmoke";
      name = "plugin-analytics-smoke";
      args = [ "--plugin-id <id>"; "--capture-file <path>" ];
      help = "Exercise remote plugin analytics through production app-server RPC paths.";
      dynamic_tools_forbidden = true;
      endpoint_kind = `Codex_bin_only;
    };
    {
      variant = "PluginAnalyticsMutationSmoke";
      name = "plugin-analytics-mutation-smoke";
      args =
        [
          "--remote-plugin-id <id>";
          "--confirm-account-mutation";
          "--capture-file <path>";
        ];
      help = "Install and uninstall one remote plugin while validating analytics capture.";
      dynamic_tools_forbidden = true;
      endpoint_kind = `Codex_bin_only;
    };
    {
      variant = "PluginRemoteUninstall";
      name = "plugin-remote-uninstall";
      args = [ "--remote-plugin-id <id>"; "--confirm-account-mutation" ];
      help = "Best-effort recovery command that uninstalls one remote plugin.";
      dynamic_tools_forbidden = true;
      endpoint_kind = `Codex_bin_only;
    };
  ]

let find_command name =
  List.find_opt (fun c -> String.equal c.name name) command_specs

(* ensure_dynamic_tools_unused: bail wording verbatim. *)
let ensure_dynamic_tools_unused ~dynamic_tools_present ~command :
    (unit, string) result =
  if dynamic_tools_present then
    Error
      (Printf.sprintf
         "dynamic tools are only supported for v2 thread/start; remove \
          --dynamic-tools for %s or use send-message-v2"
         command)
  else Ok ()

(* ================= run() dispatch decisions ================= *)

type test_login_mode =
  | Chatgpt_browser
  | Chatgpt_device_code
  | Amazon_bedrock of { api_key : string; region : string }

(* test-login mode selection in run(): amazon_bedrock wins the
   branch order, then device_code, else browser; missing
   --api-key/--region are context errors in that order (clap
   already rejects --device-code + --amazon-bedrock together
   via conflicts_with both ways). *)
let resolve_test_login_mode ~device_code ~amazon_bedrock ~api_key ~region :
    (test_login_mode, string) result =
  if amazon_bedrock then
    match (api_key, region) with
    | None, _ -> Error "--api-key is required with --amazon-bedrock"
    | Some _, None -> Error "--region is required with --amazon-bedrock"
    | Some api_key, Some region -> Ok (Amazon_bedrock { api_key; region })
  else if device_code then Ok Chatgpt_device_code
  else Ok Chatgpt_browser

(* Plugin smoke commands: --url rejected first, then missing
   --codex-bin; wording is per-command. *)
let resolve_codex_bin_only ~command ~codex_bin ~url : (string, string) result =
  match (url, codex_bin) with
  | Some _, _ ->
      Error
        (Printf.sprintf "%s requires --codex-bin and does not support --url"
           command)
  | None, None -> Error (Printf.sprintf "%s requires --codex-bin" command)
  | None, Some bin -> Ok bin

(* serve: codex_bin defaults to bare "codex" (PATH lookup), no
   endpoint resolution. *)
let serve_codex_bin = function None -> "codex" | Some bin -> bin

(* ================= Endpoint ================= *)

type endpoint = Spawn_codex of string | Connect_ws of string

(* resolve_endpoint: both set is an error even though clap
   would accept them; neither defaults to the shared ws URL. *)
let resolve_endpoint ~codex_bin ~url : (endpoint, string) result =
  match (codex_bin, url) with
  | Some _, Some _ -> Error "--codex-bin and --url are mutually exclusive"
  | Some bin, None -> Ok (Spawn_codex bin)
  | None, Some url -> Ok (Connect_ws url)
  | None, None -> Ok (Connect_ws default_websocket_url)

(* resolve_shared_websocket_url: elicitation counter commands
   must hit the already-running shared server, so --codex-bin
   (private stdio server) is rejected outright. *)
let resolve_shared_websocket_url ~codex_bin ~url ~command :
    (string, string) result =
  match codex_bin with
  | Some _ ->
      Error
        (Printf.sprintf
           "%s requires --url or an already-running websocket app-server; \
            --codex-bin would spawn a private stdio app-server instead"
           command)
  | None -> Ok (Option.value url ~default:default_websocket_url)

(* ================= process spawn plans ================= *)

(* PATH augmentation shared by BackgroundAppServer::spawn and
   CodexClient::spawn_stdio_with_env: if the codex binary path
   has a parent, prepend it to PATH (parent alone when PATH is
   unset).  Note Path::parent of a bare "codex" is Some(""),
   so PATH becomes ":<existing>" upstream; of "/codex" it is
   "/".  Modelled on the string form. *)
let parent_dir path =
  match String.rindex_opt path '/' with
  | None -> Some ""
  | Some 0 -> Some "/"
  | Some i -> Some (String.sub path 0 i)

let augmented_path ~codex_bin ~existing_path =
  match parent_dir codex_bin with
  | None -> existing_path
  | Some parent -> (
      match existing_path with
      | None -> Some parent
      | Some existing -> Some (parent ^ ":" ^ existing))

type spawn_plan = {
  program : string;
  args : string list;
  env : (string * string) list;
  stdin : [ `Null | `Piped ];
  stdout : [ `Null | `Piped | `Log_file ];
  stderr : [ `Inherit | `Log_file ];
}

(* BackgroundAppServer::spawn: reserve an ephemeral loopback
   port by binding 127.0.0.1:0 then dropping the listener,
   url = ws://<addr>; args are [--config kv]* app-server
   --listen <url>, stdin/stdout null, stderr inherited.
   Bind failure context and spawn failure context verbatim. *)
let background_bind_error = "failed to reserve a local port for websocket app-server"

let background_spawn_plan ~codex_bin ~config_overrides ~existing_path ~addr :
    spawn_plan * string =
  let url = "ws://" ^ addr in
  let env =
    match augmented_path ~codex_bin ~existing_path with
    | Some path -> [ ("PATH", path) ]
    | None -> []
  in
  let args =
    List.concat_map (fun kv -> [ "--config"; kv ]) config_overrides
    @ [ "app-server"; "--listen"; url ]
  in
  ( {
      program = codex_bin;
      args;
      env;
      stdin = `Null;
      stdout = `Null;
      stderr = `Inherit;
    },
    url )

let spawn_failure_context codex_bin =
  Printf.sprintf "failed to start `%s` app-server" codex_bin

(* BackgroundAppServer Drop: already exited -> print
   "[background app-server exited: {status}]"; else kill +
   wait immediately (no graceful window, unlike CodexClient). *)
type background_drop = Already_exited of string | Kill_and_wait

let background_drop_decision ~try_wait_status =
  match try_wait_status with
  | Some status -> Already_exited status
  | None -> Kill_and_wait

let background_exited_line status =
  Printf.sprintf "[background app-server exited: %s]" status

(* shell_quote: single-quote, embedded ' becomes '\'' . *)
let shell_quote input =
  let buf = Buffer.create (String.length input + 2) in
  Buffer.add_char buf '\'';
  String.iter
    (fun c ->
      if c = '\'' then Buffer.add_string buf "'\\''" else Buffer.add_char buf c)
    input;
  Buffer.add_char buf '\'';
  Buffer.contents buf

(* serve(): create /tmp/codex-app-server-test-client, optional
   kill, open app-server.log append (create), clone handle for
   stderr, then nohup sh -c <cmdline> with stdin null and both
   outputs to the log.  The cmdline keeps stdin open via
   `tail -f /dev/null |` and forces RUST_BACKTRACE=full
   RUST_LOG=warn,codex_=trace.  Prints started/listen/pid
   (launcher)/log and returns without waiting. *)
let serve_cmdline ~codex_bin ~config_overrides ~listen =
  let base =
    Printf.sprintf
      "tail -f /dev/null | RUST_BACKTRACE=full RUST_LOG=warn,codex_=trace %s"
      (shell_quote codex_bin)
  in
  let with_overrides =
    List.fold_left
      (fun acc kv -> acc ^ Printf.sprintf " --config %s" (shell_quote kv))
      base config_overrides
  in
  with_overrides ^ Printf.sprintf " app-server --listen %s" (shell_quote listen)

let serve_log_path = serve_runtime_dir ^ "/" ^ serve_log_file_name

let serve_create_dir_context =
  Printf.sprintf "failed to create runtime dir %s" serve_runtime_dir

let serve_open_log_context =
  Printf.sprintf "failed to open log file %s" serve_log_path

let serve_clone_log_context =
  Printf.sprintf "failed to clone log file handle %s" serve_log_path

let serve_output_lines ~listen ~pid =
  [
    "started codex app-server";
    Printf.sprintf "listen: %s" listen;
    Printf.sprintf "pid: %d (launcher process)" pid;
    Printf.sprintf "log: %s" serve_log_path;
  ]

(* kill_listeners_on_same_port: parse --listen as URL, port =
   port_or_known_default (ws 80 / wss 443); lsof -nP
   -tiTCP:<port> -sTCP:LISTEN; non-success lsof (no matches)
   is Ok; parse pids line-wise ignoring unparseable lines;
   SIGTERM each (skip failures), sleep 300ms, re-check, then
   SIGKILL (-9) remaining, ignoring kill errors. *)
let known_default_port scheme =
  match scheme with "ws" | "http" -> Some 80 | "wss" | "https" -> Some 443 | _ -> None

(* Minimal URL split for the listen URL: scheme://host[:port][/..].
   Upstream uses url::Url; invalid URL / no inferable port are
   context errors verbatim. *)
let parse_listen_port listen : (int, string) result =
  let invalid = Printf.sprintf "invalid --listen URL `%s`" listen in
  match String.index_opt listen ':' with
  | None -> Error invalid
  | Some colon -> (
      let scheme = String.sub listen 0 colon in
      let rest =
        String.sub listen (colon + 1) (String.length listen - colon - 1)
      in
      if not (String.starts_with ~prefix:"//" rest) then Error invalid
      else
        let authority = String.sub rest 2 (String.length rest - 2) in
        let authority =
          match String.index_opt authority '/' with
          | Some i -> String.sub authority 0 i
          | None -> authority
        in
        (* strip userinfo *)
        let authority =
          match String.rindex_opt authority '@' with
          | Some i ->
              String.sub authority (i + 1) (String.length authority - i - 1)
          | None -> authority
        in
        let explicit_port =
          if String.starts_with ~prefix:"[" authority then
            match String.index_opt authority ']' with
            | Some close
              when close + 1 < String.length authority
                   && authority.[close + 1] = ':' ->
                Some
                  (String.sub authority (close + 2)
                     (String.length authority - close - 2))
            | _ -> None
          else
            match String.rindex_opt authority ':' with
            | Some i ->
                Some
                  (String.sub authority (i + 1)
                     (String.length authority - i - 1))
            | None -> None
        in
        match explicit_port with
        | Some text -> (
            match int_of_string_opt text with
            | Some port when port >= 0 && port <= 65535 -> Ok port
            | _ -> Error invalid)
        | None -> (
            match known_default_port scheme with
            | Some port -> Ok port
            | None ->
                Error
                  (Printf.sprintf "unable to infer port from --listen URL `%s`"
                     listen)))

let lsof_args port = [ "-nP"; Printf.sprintf "-tiTCP:%d" port; "-sTCP:LISTEN" ]

let lsof_failure_context port =
  Printf.sprintf "failed to run lsof for port %d" port

let lsof_recheck_failure_context port =
  Printf.sprintf "failed to re-check listeners on port %d" port

(* lines().filter_map(|l| l.trim().parse::<u32>().ok()) *)
let parse_lsof_pids stdout =
  String.split_on_char '\n' stdout
  |> List.filter_map (fun line ->
         let line = String.trim line in
         match int_of_string_opt line with
         | Some pid when pid >= 0 -> Some pid
         | _ -> None)

type kill_step =
  | Term of int (* kill <pid>, context on spawn failure *)
  | Sleep_ms of int
  | Force_kill of int (* kill -9 <pid>, errors ignored *)

let kill_term_line ~pid ~port =
  Printf.sprintf "killing listener pid %d on port %d" pid port

let kill_force_line ~pid ~port =
  Printf.sprintf "force killing remaining listener pid %d on port %d" pid port

let kill_term_context pid = Printf.sprintf "failed to send SIGTERM to pid %d" pid

(* Plan given both lsof snapshots; empty first snapshot ends
   the function before any sleep. *)
let kill_listeners_plan ~first_pids ~remaining_pids =
  match first_pids with
  | [] -> []
  | _ ->
      List.map (fun pid -> Term pid) first_pids
      @ [ Sleep_ms kill_listeners_term_grace_ms ]
      @ List.map (fun pid -> Force_kill pid) remaining_pids

(* ================= dynamic tools arg ================= *)

(* parse_dynamic_tools_arg: None -> None; '@path' reads the
   file (context "read dynamic tools file {path}"), else the
   arg itself is JSON (context "parse dynamic tools JSON");
   array stays, single object wraps into a one-element vec,
   anything else bails; then normalize_dynamic_tool_specs
   (context "decode dynamic tools") — normalisation semantics
   in Codex_params.decode_dynamic_tool_specs. *)
type dynamic_tools_source = Inline_json of string | File_json of string

let dynamic_tools_source = function
  | None -> None
  | Some raw ->
      if String.starts_with ~prefix:"@" raw then
        Some (File_json (String.sub raw 1 (String.length raw - 1)))
      else Some (Inline_json raw)

let dynamic_tools_read_context path =
  Printf.sprintf "read dynamic tools file %s" path

let dynamic_tools_parse_context = "parse dynamic tools JSON"
let dynamic_tools_decode_context = "decode dynamic tools"
let dynamic_tools_shape_error = "dynamic tools JSON must be an object or array"

let dynamic_tools_values (value : J.t) : (J.t list, string) result =
  match value with
  | J.Array values -> Ok values
  | J.Object _ -> Ok [ value ]
  | _ -> Error dynamic_tools_shape_error

let parse_dynamic_tools_json (raw_json : string) : (J.t list, string) result =
  match J.parse raw_json with
  | Error _ -> Error dynamic_tools_parse_context
  | Ok value -> dynamic_tools_values value

(* ================= CodexClient construction ================= *)

type transport_kind = Stdio_transport | Websocket_transport of string

(* CodexClient fields: transport, pending_notifications queue,
   and the elicitation-harness bookkeeping counters stream_turn
   maintains (all zero/empty/None at construction, both
   transports). *)
type client_state = {
  transport : transport_kind;
  pending_notifications : (string * J.t option) list; (* FIFO queue *)
  command_approval_count : int;
  command_execution_statuses : string list;
  command_execution_outputs : string list;
  command_output_stream : string;
  command_item_started : bool;
  helper_done_seen : bool;
  turn_completed_before_helper_done : bool;
  unexpected_items_before_helper_done : J.t list;
  last_turn_status : string option;
  last_turn_error_message : string option;
}

let fresh_client transport =
  {
    transport;
    pending_notifications = [];
    command_approval_count = 0;
    command_execution_statuses = [];
    command_execution_outputs = [];
    command_output_stream = "";
    command_item_started = false;
    helper_done_seen = false;
    turn_completed_before_helper_done = false;
    unexpected_items_before_helper_done = [];
    last_turn_status = None;
    last_turn_error_message = None;
  }

(* connect(): Endpoint dispatch only. *)
let connect_transport = function
  | Spawn_codex _ -> Stdio_transport
  | Connect_ws url -> Websocket_transport url

(* spawn_stdio_with_env plan: PATH augmentation, then
   [--config kv]*, then extra environment pairs (applied after
   PATH, so an env PATH would override), arg "app-server"
   (no --listen: stdio is the default transport), stdin/stdout
   piped, stderr inherited.  Missing pipe ends are context
   errors. *)
let stdio_spawn_plan ~codex_bin ~config_overrides ~environment ~existing_path :
    spawn_plan =
  let path_env =
    match augmented_path ~codex_bin ~existing_path with
    | Some path -> [ ("PATH", path) ]
    | None -> []
  in
  {
    program = codex_bin;
    args =
      List.concat_map (fun kv -> [ "--config"; kv ]) config_overrides
      @ [ "app-server" ];
    env = path_env @ environment;
    stdin = `Piped;
    stdout = `Piped;
    stderr = `Inherit;
  }

let stdio_stdin_unavailable = "codex app-server stdin unavailable"
let stdio_stdout_unavailable = "codex app-server stdout unavailable"

(* connect_websocket: Url::parse first (context verbatim),
   then retry tungstenite::connect every 50ms until a 10s
   deadline; the final error carries the serve hint.  The
   handshake response is discarded. *)
let websocket_invalid_url_context url =
  Printf.sprintf "invalid websocket URL `%s`" url

let websocket_connect_failure_context url =
  Printf.sprintf
    "failed to connect to websocket app-server at `%s`; if no server is \
     running, start one with `codex-app-server-test-client serve --listen %s`"
    url url

type websocket_connect_step = Connected | Retry_after_ms of int | Give_up

(* One retry-loop iteration decision: success breaks; failure
   at/past the deadline gives up with the context above;
   otherwise sleep 50ms.  Deadline is checked after the failed
   attempt, so an attempt starting before the deadline still
   runs to completion. *)
let websocket_connect_step ~succeeded ~now_ms ~deadline_ms =
  if succeeded then Connected
  else if now_ms >= deadline_ms then Give_up
  else Retry_after_ms websocket_connect_retry_sleep_ms

(* note_helper_output: append to the cumulative stream and
   latch helper_done_seen once the done marker appears
   anywhere in the concatenation (split markers across deltas
   still count). *)
let helper_done_marker = "[elicitation-hold] done"
let helper_marker = "[elicitation-hold]"

let contains_substring haystack needle =
  let h = String.length haystack and n = String.length needle in
  if n = 0 then true
  else
    let rec go i =
      if i + n > h then false
      else if String.equal (String.sub haystack i n) needle then true
      else go (i + 1)
    in
    go 0

let note_helper_output state output =
  let stream = state.command_output_stream ^ output in
  {
    state with
    command_output_stream = stream;
    helper_done_seen =
      state.helper_done_seen || contains_substring stream helper_done_marker;
  }

(* item_started_before_helper_done_is_unexpected: only while a
   command item has started and the helper is not done, and
   user-message items are never unexpected. *)
let item_started_before_helper_done_is_unexpected ~item_type
    ~command_item_started ~helper_done_seen =
  if (not command_item_started) || helper_done_seen then false
  else not (String.equal item_type "userMessage")

(* ================= request construction ================= *)

(* request_id(): fresh UUIDv4 string id for every request
   (never integer, never reused; the same id value is cloned
   into the ClientRequest and kept for wait_for_response). *)
let request_id_of_uuid uuid = R.String_id uuid

let client_request ~request_id ~method_ ~params : R.message =
  R.Request { id = request_id; method_; params; trace = None }

(* Typed wrappers: each builds the ClientRequest variant and
   calls send_request with the wire method name.  Params ride
   as JSON here (typed shapes in Codex_params /
   Codex_protocol_surface); the table pins variant -> method
   -> params presence exactly as lib.rs writes them. *)
type request_wrapper = {
  fn_name : string;
  variant : string;
  method_ : string;
  params_kind : [ `Typed | `None_params | `Initialize ];
  response_type : string;
}

let request_wrappers =
  [
    {
      fn_name = "initialize_with_experimental_api";
      variant = "Initialize";
      method_ = "initialize";
      params_kind = `Initialize;
      response_type = "InitializeResponse";
    };
    {
      fn_name = "thread_start";
      variant = "ThreadStart";
      method_ = "thread/start";
      params_kind = `Typed;
      response_type = "ThreadStartResponse";
    };
    {
      fn_name = "thread_resume";
      variant = "ThreadResume";
      method_ = "thread/resume";
      params_kind = `Typed;
      response_type = "ThreadResumeResponse";
    };
    {
      fn_name = "turn_start";
      variant = "TurnStart";
      method_ = "turn/start";
      params_kind = `Typed;
      response_type = "TurnStartResponse";
    };
    {
      fn_name = "login_account_chatgpt";
      variant = "LoginAccount";
      method_ = "account/login/start";
      params_kind = `Typed;
      response_type = "LoginAccountResponse";
    };
    {
      fn_name = "login_account_chatgpt_device_code";
      variant = "LoginAccount";
      method_ = "account/login/start";
      params_kind = `Typed;
      response_type = "LoginAccountResponse";
    };
    {
      fn_name = "get_account_rate_limits";
      variant = "GetAccountRateLimits";
      method_ = "account/rateLimits/read";
      params_kind = `None_params;
      response_type = "GetAccountRateLimitsResponse";
    };
    {
      fn_name = "logout_account";
      variant = "LogoutAccount";
      method_ = "account/logout";
      params_kind = `None_params;
      response_type = "LogoutAccountResponse";
    };
    {
      fn_name = "model_list";
      variant = "ModelList";
      method_ = "model/list";
      params_kind = `Typed;
      response_type = "ModelListResponse";
    };
    {
      fn_name = "thread_list";
      variant = "ThreadList";
      method_ = "thread/list";
      params_kind = `Typed;
      response_type = "ThreadListResponse";
    };
    {
      fn_name = "thread_increment_elicitation";
      variant = "ThreadIncrementElicitation";
      method_ = "thread/increment_elicitation";
      params_kind = `Typed;
      response_type = "ThreadIncrementElicitationResponse";
    };
    {
      fn_name = "thread_decrement_elicitation";
      variant = "ThreadDecrementElicitation";
      method_ = "thread/decrement_elicitation";
      params_kind = `Typed;
      response_type = "ThreadDecrementElicitationResponse";
    };
  ]

(* initialize() = initialize_with_experimental_api(true); only
   send-message (non-v2) passes false, via policies. *)
let initialize_default_experimental_api = true

(* InitializeParams JSON: client_info + capabilities with every
   flag false except experimental_api, opt-out list always
   present, extensions None (omitted).  Field names are the
   protocol wire names (Codex_params descriptors). *)
let initialize_params ~version ~experimental_api : J.t =
  J.Object
    [
      ( "clientInfo",
        J.Object
          [
            ("name", J.String client_info_name);
            ("title", J.String client_info_title);
            ("version", J.String version);
          ] );
      ( "capabilities",
        J.Object
          [
            ("requiredHumanApproval", J.Bool false);
            ("explicitGatewayOauth", J.Bool false);
            ("experimentalApi", J.Bool experimental_api);
            ("requestAttestation", J.Bool false);
            ( "optOutNotificationMethods",
              J.Array (List.map (fun m -> J.String m) notifications_to_opt_out) );
            ("mcpServerOpenaiFormElicitation", J.Bool false);
          ] );
    ]

(* After the initialize response, the handshake completes with
   a bare "initialized" notification (params None). *)
let initialized_notification : R.message =
  R.Notification { method_ = "initialized"; params = None }

(* Login params shapes (LoginAccountParams tagged union):
   Chatgpt{appBrand:None, codexStreamlinedLogin:false,
   useHostedLoginSuccessPage:false}, ChatgptDeviceCode unit,
   AmazonBedrock{apiKey, region, providerId:None}. *)
let login_params_chatgpt : J.t =
  J.Object
    [
      ("type", J.String "chatgpt");
      ("codexStreamlinedLogin", J.Bool false);
      ("useHostedLoginSuccessPage", J.Bool false);
    ]

let login_params_chatgpt_device_code : J.t =
  J.Object [ ("type", J.String "chatgptDeviceCode") ]

let login_params_amazon_bedrock ~api_key ~region : J.t =
  J.Object
    [
      ("type", J.String "amazonBedrock");
      ("apiKey", J.String api_key);
      ("region", J.String region);
    ]

(* ThreadListParams as thread_list() builds it: only limit is
   Some, include_attached_threads/current_account_only/
   use_state_db_only false, every other field None. *)
let thread_list_params ~limit : J.t =
  J.Object
    [
      ("includeAttachedThreads", J.Bool false);
      ("currentAccountOnly", J.Bool false);
      ("limit", J.int limit);
      ("useStateDbOnly", J.Bool false);
    ]

let elicitation_params ~thread_id : J.t =
  J.Object [ ("threadId", J.String thread_id) ]

(* TurnStartParams text input: single UserInput::Text with
   empty text_elements ("Test client sends plain text without
   UI element ranges"), client_user_message_id None. *)
let text_user_input ~text : J.t =
  J.Object
    [
      ("type", J.String "text");
      ("text", J.String text);
      ("textElements", J.Array []);
    ]

(* ================= write_request / logging ================= *)

(* write_request: ClientRequest -> Value -> JSONRPCRequest
   (context if that round-trip fails), inject
   current_span_w3c_trace_context() as trace, serialize
   compact for the wire, pretty for the log with "> " prefix
   per line.  account/login/start logs redact
   /params/apiKey to "<redacted>" when present (README:
   "The test client redacts apiKey from its outbound request
   log"); the wire payload itself is NOT redacted. *)
let write_request_roundtrip_context =
  "client request was not a valid JSON-RPC request"

let redacted_value = "<redacted>"

let redact_request_for_logging (request_json : J.t) : J.t =
  match request_json with
  | J.Object fields
    when J.string_field "method" request_json = Some "account/login/start" ->
      let redact_params = function
        | J.Object pfields ->
            J.Object
              (List.map
                 (fun (k, v) ->
                   if String.equal k "apiKey" then (k, J.String redacted_value)
                   else (k, v))
                 pfields)
        | other -> other
      in
      J.Object
        (List.map
           (fun (k, v) -> if String.equal k "params" then (k, redact_params v) else (k, v))
           fields)
  | other -> other

(* print_multiline_with_prefix: prefix every line; a trailing
   newline does not produce an extra prefixed empty line
   (str::lines semantics). *)
let prefixed_lines ~prefix payload =
  let lines = String.split_on_char '\n' payload in
  let lines =
    match List.rev lines with
    | "" :: rest when String.ends_with ~suffix:"\n" payload -> List.rev rest
    | _ -> lines
  in
  List.map (fun line -> prefix ^ line) lines

let outbound_log_lines payload = prefixed_lines ~prefix:"> " payload
let inbound_log_lines payload = prefixed_lines ~prefix:"< " payload

(* send_request span: info_span "app_server_test_client.request"
   with otel.kind=client, otel.name=method, rpc.system=jsonrpc,
   rpc.method=method, rpc.request_id; write+wait run in scope
   (so write_request's trace injection sees this span). *)
let request_span_name = "app_server_test_client.request"
let command_span_name = "app_server_test_client.command"

let request_span_fields ~method_ ~request_id =
  [
    ("otel.kind", "client");
    ("otel.name", method_);
    ("rpc.system", "jsonrpc");
    ("rpc.method", method_);
    ("rpc.request_id", R.request_id_to_string request_id);
  ]

let command_span_fields ~command_name =
  [
    ("otel.kind", "client");
    ("otel.name", command_name);
    ("app_server_test_client.command", command_name);
  ]

(* ================= inbound routing ================= *)

(* wait_for_response loop, one message at a time:
   - Response with matching id: deserialize result as T
     (context "{method} response missing payload" on failure)
   - Error with matching id: bail "{method} failed: {err:?}"
   - Notification: queue to pending_notifications (FIFO)
   - Request (server request): handle inline, keep waiting
   - Response/Error with a different id: silently dropped
     (loop continues; nothing queued) *)
type wait_step =
  | Wait_done of J.t
  | Wait_failed of string
  | Wait_queue_notification of string * J.t option
  | Wait_handle_server_request of R.message
  | Wait_ignore

let wait_for_response_step ~request_id ~method_ (message : R.message) : wait_step =
  match message with
  | R.Response { id; result } ->
      if id = request_id then Wait_done result else Wait_ignore
  | R.Error_message { id; error } ->
      if id = request_id then
        Wait_failed
          (Printf.sprintf "%s failed: { code: %d, message: %S }" method_
             error.R.code error.R.message)
      else Wait_ignore
  | R.Notification { method_; params } ->
      Wait_queue_notification (method_, params)
  | R.Request _ -> Wait_handle_server_request message

let response_decode_context method_ =
  Printf.sprintf "%s response missing payload" method_

(* next_notification: pending queue first (pop_front); else
   read messages: Notification returns, stray Response/Error
   ignored ("No outstanding requests, so ignore stray
   responses/errors for now"), server Request handled inline. *)
type next_step =
  | Next_notification of string * J.t option
  | Next_handle_server_request of R.message
  | Next_ignore

let next_notification_step (message : R.message) : next_step =
  match message with
  | R.Notification { method_; params } -> Next_notification (method_, params)
  | R.Response _ | R.Error_message _ -> Next_ignore
  | R.Request _ -> Next_handle_server_request message

let pop_pending_notification state =
  match state.pending_notifications with
  | [] -> (None, state)
  | first :: rest ->
      (Some first, { state with pending_notifications = rest })

let queue_notification state notification =
  {
    state with
    pending_notifications = state.pending_notifications @ [ notification ];
  }

(* read_jsonrpc_message: read payload, trim, skip empty
   payloads entirely; parse JSON (context "response was not
   valid JSON-RPC"), log pretty with "< " prefix BEFORE
   decoding as JSONRPCMessage (context "response was not a
   valid JSON-RPC message"), so even undecodable messages are
   logged. *)
let read_payload_not_json_context = "response was not valid JSON-RPC"
let read_payload_not_message_context = "response was not a valid JSON-RPC message"

type read_step =
  | Read_skip_empty
  | Read_message of R.message
  | Read_error of string

let read_jsonrpc_message_step (raw : string) : read_step =
  let trimmed = String.trim raw in
  if String.equal trimmed "" then Read_skip_empty
  else
    match J.parse_preserving_duplicates trimmed with
    | Error _ -> Read_error read_payload_not_json_context
    | Ok value -> (
        match R.message_of_json value with
        | Some message -> Read_message message
        | None -> Read_error read_payload_not_message_context)

(* ================= payload framing ================= *)

(* write_payload: stdio writeln + flush (context on flush,
   bail if stdin already taken/closed); websocket sends one
   Text frame (context names the URL). *)
let write_flush_context = "failed to flush payload to codex app-server"
let write_stdin_closed_error = "codex app-server stdin closed"

let write_websocket_context url =
  Printf.sprintf "failed to write websocket message to `%s`" url

let stdio_wire_payload payload = payload ^ "\n"

(* read_payload: stdio read_line (context on IO error; 0 bytes
   bails "codex app-server closed stdout"); websocket loop:
   Text returns, Binary/Ping/Pong/Frame continue, Close bails
   naming the URL, read error context names the URL. *)
let read_stdio_context = "failed to read from codex app-server"
let read_stdio_closed_error = "codex app-server closed stdout"

let read_websocket_context url =
  Printf.sprintf "failed to read websocket message from `%s`" url

let websocket_closed_error url =
  Printf.sprintf "websocket app-server at `%s` closed the connection" url

type websocket_frame =
  | Frame_text of string
  | Frame_binary
  | Frame_ping
  | Frame_pong
  | Frame_close
  | Frame_raw

type read_payload_step = Payload of string | Read_continue | Read_bail of string

let websocket_read_step ~url = function
  | Frame_text text -> Payload text
  | Frame_binary | Frame_ping | Frame_pong | Frame_raw -> Read_continue
  | Frame_close -> Read_bail (websocket_closed_error url)

let stdio_read_step ~bytes_read ~line =
  if bytes_read = 0 then Read_bail read_stdio_closed_error else Payload line

(* write_jsonrpc_message / send_server_request_response: any
   JSONRPCMessage serializes compact for the wire and pretty
   for the "> " log; server-request replies are Response
   messages carrying the original request id. *)
let server_request_response ~request_id ~result : R.message =
  R.Response { id = request_id; result }

(* ================= handle_server_request ================= *)

(* ServerRequest::try_from failure context; only three server
   requests are handled, everything else bails with the Debug
   of the request.  Approvals are always Accept — the test
   client never prompts for command/file-change approval. *)
let server_request_decode_context =
  "failed to deserialize ServerRequest from JSONRPCRequest"

type server_request_action =
  | Accept_command_execution
  | Accept_file_change
  | Prompt_request_user_input
  | Unsupported_server_request of string

let server_request_action ~method_ =
  match method_ with
  | "item/commandExecution/requestApproval" -> Accept_command_execution
  | "item/fileChange/requestApproval" -> Accept_file_change
  | "item/tool/requestUserInput" -> Prompt_request_user_input
  | other ->
      Unsupported_server_request
        (Printf.sprintf "received unsupported server request: %s" other)

let approval_accept_result : J.t =
  J.Object [ ("decision", J.String "accept") ]

(* handle_command_execution_request_approval printing: header
   line always (approval id or "<none>"), count incremented
   before the decision line, then each Some field in
   destructure order: environment, reason, network approval
   context, available decisions, command, cwd, command actions
   (only when non-empty), additional permissions, proposed
   execpolicy amendment, proposed network policy amendments.
   kind/started_at_ms are ignored.  Decision line after the
   response is sent. *)
type command_approval_params = {
  thread_id : string;
  turn_id : string;
  item_id : string;
  approval_id : string option;
  environment_id : string option;
  reason : string option;
  network_approval_context : J.t option;
  command : string option;
  cwd : string option;
  command_actions : J.t list option;
  additional_permissions : J.t option;
  proposed_execpolicy_amendment : J.t option;
  proposed_network_policy_amendments : J.t option;
  available_decisions : J.t option;
}

let command_approval_lines (p : command_approval_params) ~approval_count =
  let lines =
    [
      Printf.sprintf
        "\n< commandExecution approval requested for thread %s, turn %s, \
         item %s, approval %s"
        p.thread_id p.turn_id p.item_id
        (Option.value p.approval_id ~default:"<none>");
    ]
  in
  let add opt render lines =
    match opt with None -> lines | Some v -> lines @ [ render v ]
  in
  let lines =
    add p.environment_id (fun v -> Printf.sprintf "< environment: %s" v) lines
  in
  let lines = add p.reason (fun v -> Printf.sprintf "< reason: %s" v) lines in
  let lines =
    add p.network_approval_context
      (fun v -> Printf.sprintf "< network approval context: %s" (J.to_string v))
      lines
  in
  let lines =
    add p.available_decisions
      (fun v -> Printf.sprintf "< available decisions: %s" (J.to_string v))
      lines
  in
  let lines = add p.command (fun v -> Printf.sprintf "< command: %s" v) lines in
  let lines = add p.cwd (fun v -> Printf.sprintf "< cwd: %s" v) lines in
  let lines =
    match p.command_actions with
    | Some (_ :: _ as actions) ->
        lines
        @ [
            Printf.sprintf "< command actions: %s"
              (J.to_string (J.Array actions));
          ]
    | _ -> lines
  in
  let lines =
    add p.additional_permissions
      (fun v -> Printf.sprintf "< additional permissions: %s" (J.to_string v))
      lines
  in
  let lines =
    add p.proposed_execpolicy_amendment
      (fun v ->
        Printf.sprintf "< proposed execpolicy amendment: %s" (J.to_string v))
      lines
  in
  let lines =
    add p.proposed_network_policy_amendments
      (fun v ->
        Printf.sprintf "< proposed network policy amendments: %s"
          (J.to_string v))
      lines
  in
  lines
  @ [
      Printf.sprintf
        "< commandExecution decision for approval #%d on item %s: Accept"
        approval_count p.item_id;
    ]

(* approve_file_change_request printing: header, optional
   reason, optional grant root; Accept; confirmation line. *)
let file_change_approval_lines ~thread_id ~turn_id ~item_id ~reason ~grant_root =
  let lines =
    [
      Printf.sprintf
        "\n< fileChange approval requested for thread %s, turn %s, item %s"
        thread_id turn_id item_id;
    ]
  in
  let lines =
    match reason with
    | None -> lines
    | Some r -> lines @ [ Printf.sprintf "< reason: %s" r ]
  in
  let lines =
    match grant_root with
    | None -> lines
    | Some root -> lines @ [ Printf.sprintf "< grant root: %s" root ]
  in
  lines @ [ Printf.sprintf "< approved fileChange request for item %s" item_id ]

(* ================= stream_turn reducer ================= *)

(* stream_turn: loop next_notification; notifications that do
   not decode as ServerNotification are skipped (continue);
   the match below is exhaustive in effect — unlisted variants
   print "[UNKNOWN SERVER NOTIFICATION] {..:?}".  Only a
   TurnCompleted for the awaited turn_id breaks the loop
   (other threads'/turns' events still print/record).
   AgentMessageDelta is opted out at initialize, yet the arm
   exists and prints the delta without newline + flush;
   CommandExecutionOutputDelta likewise and feeds
   note_helper_output. *)
type stream_event =
  | Ev_thread_started of { thread_id : string; thread : J.t }
  | Ev_turn_started of { turn_id : string; status : string }
  | Ev_agent_message_delta of string
  | Ev_command_execution_output_delta of string
  | Ev_terminal_interaction of string (* stdin *)
  | Ev_item_started of { item_type : string; item : J.t }
  | Ev_item_completed of {
      item_type : string;
      item : J.t;
      command_status : string option;
      aggregated_output : string option;
    }
  | Ev_turn_completed of {
      turn_id : string;
      status : string;
      error_message : string option;
    }
  | Ev_mcp_tool_call_progress of string
  | Ev_unknown of string (* Debug rendering *)
  | Ev_undecodable

type stream_output =
  | Print_line of string
  | Print_delta of string (* print! + flush, no newline *)

type stream_step = {
  state : client_state;
  outputs : stream_output list;
  finished : bool;
}

let stream_turn_step state ~thread_id ~turn_id event : stream_step =
  let keep outputs = { state; outputs; finished = false } in
  match event with
  | Ev_undecodable -> keep []
  | Ev_thread_started { thread_id = started; thread } ->
      if String.equal started thread_id then
        keep
          [
            Print_line
              (Printf.sprintf "< thread/started notification: %s"
                 (J.to_string thread));
          ]
      else keep []
  | Ev_turn_started { turn_id = started; status } ->
      if String.equal started turn_id then
        keep
          [ Print_line (Printf.sprintf "< turn/started notification: %s" status) ]
      else keep []
  | Ev_agent_message_delta delta -> keep [ Print_delta delta ]
  | Ev_command_execution_output_delta delta ->
      {
        state = note_helper_output state delta;
        outputs = [ Print_delta delta ];
        finished = false;
      }
  | Ev_terminal_interaction stdin ->
      keep [ Print_line (Printf.sprintf "[stdin sent: %s]" stdin) ]
  | Ev_item_started { item_type; item } ->
      let state =
        if String.equal item_type "commandExecution" then
          let state =
            if state.command_item_started && not state.helper_done_seen then
              {
                state with
                unexpected_items_before_helper_done =
                  state.unexpected_items_before_helper_done @ [ item ];
              }
            else state
          in
          { state with command_item_started = true }
        else if
          item_started_before_helper_done_is_unexpected ~item_type
            ~command_item_started:state.command_item_started
            ~helper_done_seen:state.helper_done_seen
        then
          {
            state with
            unexpected_items_before_helper_done =
              state.unexpected_items_before_helper_done @ [ item ];
          }
        else state
      in
      {
        state;
        outputs =
          [ Print_line (Printf.sprintf "\n< item started: %s" (J.to_string item)) ];
        finished = false;
      }
  | Ev_item_completed { item; command_status; aggregated_output; _ } ->
      let state =
        match command_status with
        | None -> state
        | Some status ->
            let state =
              {
                state with
                command_execution_statuses =
                  state.command_execution_statuses @ [ status ];
              }
            in
            (match aggregated_output with
            | None -> state
            | Some output ->
                let state = note_helper_output state output in
                {
                  state with
                  command_execution_outputs =
                    state.command_execution_outputs @ [ output ];
                })
      in
      {
        state;
        outputs =
          [
            Print_line
              (Printf.sprintf "< item completed: %s" (J.to_string item));
          ];
        finished = false;
      }
  | Ev_turn_completed { turn_id = completed; status; error_message } ->
      if not (String.equal completed turn_id) then keep []
      else
        let state =
          {
            state with
            last_turn_status = Some status;
            turn_completed_before_helper_done =
              state.turn_completed_before_helper_done
              || (state.command_item_started && not state.helper_done_seen);
            last_turn_error_message = error_message;
          }
        in
        let outputs =
          [
            Print_line
              (Printf.sprintf "\n< turn/completed notification: %s" status);
          ]
        in
        let outputs =
          if String.equal status "failed" then
            match error_message with
            | Some message ->
                outputs @ [ Print_line (Printf.sprintf "[turn error] %s" message) ]
            | None -> outputs
          else outputs
        in
        { state; outputs; finished = true }
  | Ev_mcp_tool_call_progress message ->
      keep [ Print_line (Printf.sprintf "< MCP tool progress: %s" message) ]
  | Ev_unknown debug ->
      keep
        [ Print_line (Printf.sprintf "[UNKNOWN SERVER NOTIFICATION] %s" debug) ]

(* stream_notifications_forever: next_notification in a loop,
   discarding each (printing already happened in
   read_jsonrpc_message); only an error or process termination
   ends it.  watch/thread-resume share it. *)
let stream_notifications_forever_never_returns = true

(* ================= command harness plans ================= *)

(* SendMessagePolicies + the three policy presets. *)
type send_message_policies = {
  command_name : string;
  experimental_api : bool;
  approval_policy : string option; (* AskForApproval wire *)
  sandbox_policy : J.t option;
  dynamic_tools_present : bool;
}

let read_only_sandbox_policy : J.t =
  J.Object
    [ ("type", J.String "readOnly"); ("networkAccess", J.Bool false) ]

let danger_full_access_sandbox_policy : J.t =
  J.Object [ ("type", J.String "dangerFullAccess") ]

let send_message_policies =
  {
    command_name = "send-message";
    experimental_api = false;
    approval_policy = None;
    sandbox_policy = None;
    dynamic_tools_present = false;
  }

let send_message_v2_policies ~experimental_api ~dynamic_tools_present =
  {
    command_name = "send-message-v2";
    experimental_api;
    approval_policy = None;
    sandbox_policy = None;
    dynamic_tools_present;
  }

let trigger_cmd_approval_default_prompt =
  "Run `touch /tmp/should-trigger-approval` so I can confirm the file exists."

let trigger_patch_approval_default_prompt =
  "Create a file named APPROVAL_DEMO.txt containing a short hello message \
   using apply_patch."

let no_trigger_cmd_approval_prompt = "Run `touch should_not_trigger_approval.txt`"

let trigger_policies ~command_name ~dynamic_tools_present =
  {
    command_name;
    experimental_api = true;
    approval_policy = Some "on-request";
    sandbox_policy = Some read_only_sandbox_policy;
    dynamic_tools_present;
  }

let no_trigger_policies ~dynamic_tools_present =
  {
    command_name = "no-trigger-cmd-approval";
    experimental_api = true;
    approval_policy = None;
    sandbox_policy = None;
    dynamic_tools_present;
  }

(* send_message_v2_endpoint guard: dynamic tools need the
   experimental API opt-in for send-message-v2. *)
let send_message_v2_guard ~dynamic_tools_present ~experimental_api :
    (unit, string) result =
  if dynamic_tools_present && not experimental_api then
    Error "--dynamic-tools requires --experimental-api for send-message-v2"
  else Ok ()

(* pub send_message_v2 (library entry): always SpawnCodex +
   experimental_api = true. *)
let library_send_message_v2_experimental_api = true

(* Harness step plans: the exact request/print/stream sequence
   each command performs inside with_client.  Print steps are
   the "< x response: {..:?}" lines. *)
type harness_step =
  | H_initialize of { experimental_api : bool }
  | H_request of { method_ : string; print_label : string option }
  | H_stream_turn
  | H_stream_forever
  | H_print of string
  | H_wait_login_completion of { expected_login_id : bool }
  | H_wait_account_updated

let initialize_print_label = "initialize response"

let send_message_v2_with_policies_plan (p : send_message_policies) =
  [
    H_initialize { experimental_api = p.experimental_api };
    H_request { method_ = "thread/start"; print_label = Some "thread/start response" };
    H_request { method_ = "turn/start"; print_label = Some "turn/start response" };
    H_stream_turn;
  ]

(* thread/start params in the policies harness: only
   dynamic_tools set, rest Default.  turn/start: thread_id
   from the thread response, one text input, approval/sandbox
   overwritten from policies after construction. *)
let policies_thread_start_params ~dynamic_tools : J.t =
  match dynamic_tools with
  | None -> J.Object []
  | Some tools -> J.Object [ ("dynamicTools", J.Array tools) ]

let policies_turn_start_params ~thread_id ~user_message
    (p : send_message_policies) : J.t =
  let fields =
    [
      ("threadId", J.String thread_id);
      ("input", J.Array [ text_user_input ~text:user_message ]);
    ]
  in
  let fields =
    match p.approval_policy with
    | None -> fields
    | Some policy -> fields @ [ ("approvalPolicy", J.String policy) ]
  in
  let fields =
    match p.sandbox_policy with
    | None -> fields
    | Some policy -> fields @ [ ("sandboxPolicy", policy) ]
  in
  J.Object fields

let resume_message_v2_plan =
  [
    H_initialize { experimental_api = true };
    H_request
      { method_ = "thread/resume"; print_label = Some "thread/resume response" };
    H_request { method_ = "turn/start"; print_label = Some "turn/start response" };
    H_stream_turn;
  ]

(* resume uses thread id from the RESUME response (not the CLI
   argument) for turn/start and stream_turn. *)
let thread_resume_follow_plan =
  [
    H_initialize { experimental_api = true };
    H_request
      { method_ = "thread/resume"; print_label = Some "thread/resume response" };
    H_print "< streaming notifications until process is terminated";
    H_stream_forever;
  ]

let watch_plan =
  [
    H_initialize { experimental_api = true };
    H_print "< streaming inbound messages until process is terminated";
    H_stream_forever;
  ]

(* send-follow-up-v2: initialize() (experimental), thread/start
   with dynamic tools, two sequential turn/start+stream_turn
   on the same thread; print labels distinguish initial vs
   follow-up. *)
let send_follow_up_v2_plan =
  [
    H_initialize { experimental_api = true };
    H_request { method_ = "thread/start"; print_label = Some "thread/start response" };
    H_request
      { method_ = "turn/start"; print_label = Some "turn/start response (initial)" };
    H_stream_turn;
    H_request
      {
        method_ = "turn/start";
        print_label = Some "turn/start response (follow-up)";
      };
    H_stream_turn;
  ]

let simple_request_plan ~method_ ~print_label =
  [
    H_initialize { experimental_api = true };
    H_request { method_; print_label = Some print_label };
  ]

let get_account_rate_limits_plan =
  simple_request_plan ~method_:"account/rateLimits/read"
    ~print_label:"account/rateLimits/read response"

let model_list_plan =
  simple_request_plan ~method_:"model/list" ~print_label:"model/list response"

let thread_list_plan =
  simple_request_plan ~method_:"thread/list"
    ~print_label:"thread/list response"

(* model_list passes ModelListParams::default(). *)
let model_list_params_default : J.t = J.Object []

(* Elicitation counter commands run WITHOUT with_client /
   tracing: connect websocket directly, initialize, one
   request, print, exit.  Config overrides are not forwarded
   (empty slice). *)
let elicitation_counter_plan ~method_ ~print_label =
  [
    H_initialize { experimental_api = true };
    H_request { method_; print_label = Some print_label };
  ]

let thread_increment_elicitation_plan =
  elicitation_counter_plan ~method_:"thread/increment_elicitation"
    ~print_label:"thread/increment_elicitation response"

let thread_decrement_elicitation_plan =
  elicitation_counter_plan ~method_:"thread/decrement_elicitation"
    ~print_label:"thread/decrement_elicitation response"

(* ================= login / logout waits ================= *)

(* wait_for_account_login_completion: loop next_notification;
   undecodable notifications skipped; AccountLoginCompleted
   returns only when login_id matches expected (None matches
   only a completion with login_id None — the Amazon Bedrock
   path); mismatch prints the ignoring line and keeps
   waiting; AccountRateLimitsUpdated prints; all other server
   notifications silently ignored. *)
type login_wait_event =
  | Lw_completed of { login_id : string option; success : bool; error : string option }
  | Lw_rate_limits_updated of J.t
  | Lw_other
  | Lw_undecodable

type login_wait_step =
  | Login_wait_done of { success : bool; error : string option }
  | Login_wait_continue of string list

let wait_for_account_login_completion_step ~expected_login_id = function
  | Lw_completed { login_id; success; error } ->
      if login_id = expected_login_id then Login_wait_done { success; error }
      else
        Login_wait_continue
          [
            Printf.sprintf
              "[ignoring account/login/completed for unexpected login_id: %s]"
              (match login_id with
              | None -> "None"
              | Some id -> Printf.sprintf "Some(%S)" id);
          ]
  | Lw_rate_limits_updated snapshot ->
      Login_wait_continue
        [
          Printf.sprintf "< accountRateLimitsUpdated notification: %s"
            (J.to_string snapshot);
        ]
  | Lw_other | Lw_undecodable -> Login_wait_continue []

(* test_login ChatGPT paths: print auth/verification URL
   instructions, wait for completion with the login_id, then
   success prints "Login succeeded." and failure bails
   "login failed: {error|unknown...}".  A non-ChatGPT login
   response variant bails "expected chatgpt login response".
   Amazon Bedrock path: prints login response, waits with
   expected None, then loops for account/updated and returns
   Ok regardless of completion success. *)
let login_browser_instruction auth_url =
  Printf.sprintf "Open the following URL in your browser to continue:\n%s"
    auth_url

let login_device_code_instruction ~verification_url ~user_code =
  Printf.sprintf
    "Open the following URL and enter the code to continue:\n%s\n\nCode: %s"
    verification_url user_code

let login_unexpected_response_error = "expected chatgpt login response"
let login_succeeded_line = "Login succeeded."

let login_failed_error error =
  Printf.sprintf "login failed: %s"
    (Option.value error
       ~default:"unknown error from account/login/completed")

type login_response_kind =
  | Login_chatgpt of { login_id : string; auth_url : string }
  | Login_chatgpt_device_code of {
      login_id : string;
      verification_url : string;
      user_code : string;
    }
  | Login_other

let login_response_instruction = function
  | Login_chatgpt { login_id; auth_url } ->
      Ok (login_id, login_browser_instruction auth_url)
  | Login_chatgpt_device_code { login_id; verification_url; user_code } ->
      Ok (login_id, login_device_code_instruction ~verification_url ~user_code)
  | Login_other -> Error login_unexpected_response_error

let test_login_plan = function
  | Amazon_bedrock _ ->
      [
        H_initialize { experimental_api = true };
        H_request
          {
            method_ = "account/login/start";
            print_label = Some "account/login/start response";
          };
        H_wait_login_completion { expected_login_id = false };
        H_print "< account/login/completed notification";
        H_wait_account_updated;
      ]
  | Chatgpt_browser | Chatgpt_device_code ->
      [
        H_initialize { experimental_api = true };
        H_request
          {
            method_ = "account/login/start";
            print_label = Some "account/login/start response";
          };
        H_wait_login_completion { expected_login_id = true };
        H_print "< account/login/completed notification";
      ]

(* test_logout / bedrock tail: loop next_notification until
   AccountUpdated decodes, print it, return; everything else
   (including undecodable) is skipped. *)
type account_updated_step = Account_updated_done of J.t | Account_updated_continue

let wait_account_updated_step ~method_ ~params =
  if String.equal method_ "account/updated" then
    Account_updated_done (Option.value params ~default:J.Null)
  else Account_updated_continue

let account_updated_line payload =
  Printf.sprintf "< account/updated notification: %s" (J.to_string payload)

let test_logout_plan =
  [
    H_initialize { experimental_api = true };
    H_request
      { method_ = "account/logout"; print_label = Some "account/logout response" };
    H_wait_account_updated;
  ]

(* ================= with_client / tracing ================= *)

(* with_client: initialize tracing first (config load can
   fail before any connection), capture TraceSummary inside
   the command span, connect + run inside the span, print the
   trace summary AFTER the command finishes (even on error),
   then return the command result. *)
type with_client_step =
  | Wc_init_tracing
  | Wc_capture_trace_summary
  | Wc_connect
  | Wc_run_command
  | Wc_print_trace_summary
  | Wc_return_result

let with_client_plan =
  [
    Wc_init_tracing;
    Wc_capture_trace_summary;
    Wc_connect;
    Wc_run_command;
    Wc_print_trace_summary;
    Wc_return_result;
  ]

(* TestClientTracing::initialize: parse -c overrides
   (CliConfigOverrides, error "error parsing -c overrides:
   {e}"), Config::load_with_cli_overrides (context "error
   loading config"), otel build_provider(config,
   CARGO_PKG_VERSION, Some(OTEL_SERVICE_NAME),
   DEFAULT_ANALYTICS_ENABLED) (error "error loading otel
   config: {e}"); traces_enabled iff provider exists AND has
   a tracer_provider; only then install the tracing
   subscriber layer (try_init, result ignored). *)
let tracing_parse_overrides_error e =
  Printf.sprintf "error parsing -c overrides: %s" e

let tracing_load_config_context = "error loading config"

let tracing_otel_error e = Printf.sprintf "error loading otel config: %s" e

let traces_enabled ~provider_present ~tracer_provider_present =
  provider_present && tracer_provider_present

let tracing_install_subscriber ~provider_present ~tracer_provider_present =
  traces_enabled ~provider_present ~tracer_provider_present

(* TraceSummary::capture: disabled when traces off; else
   current span W3C context -> trace_url_from_context, any
   miss is Disabled (not an error). *)
type trace_summary = Trace_enabled of string | Trace_disabled

(* trace_url_from_context: traceparent split('-') must yield
   at least version/trace_id/span_id/flags with trace_id
   exactly 32 chars; url is the internal "go/trace/{id}".
   Extra dash-separated parts are ignored (only four next()
   calls). *)
let trace_url_from_traceparent traceparent =
  match String.split_on_char '-' traceparent with
  | _version :: trace_id :: _span_id :: _flags :: _ ->
      if String.length trace_id = 32 then Some ("go/trace/" ^ trace_id)
      else None
  | _ -> None

let capture_trace_summary ~traces_enabled ~traceparent =
  if not traces_enabled then Trace_disabled
  else
    match traceparent with
    | Some tp -> (
        match trace_url_from_traceparent tp with
        | Some url -> Trace_enabled url
        | None -> Trace_disabled)
    | None -> Trace_disabled

let print_trace_summary_lines = function
  | Trace_enabled url -> [ "\n[Datadog trace]"; url ^ "\n" ]
  | Trace_disabled -> [ "\n[Datadog trace]"; trace_disabled_message ^ "\n" ]

(* ================= CodexClient Drop ================= *)

(* Drop: websocket transport is a no-op (socket just closes);
   stdio drops stdin first (EOF signal), then polls try_wait
   every 100ms up to 5s printing "[codex app-server exited:
   {status}]" on exit, else kill + wait silently. *)
type client_drop_step =
  | Drop_noop_websocket
  | Drop_close_stdin
  | Drop_poll_until_deadline of { timeout_secs : int; poll_ms : int }
  | Drop_kill_and_wait
  | Drop_exited_line of string

let client_drop_plan ~transport ~already_exited_status =
  match transport with
  | Websocket_transport _ -> [ Drop_noop_websocket ]
  | Stdio_transport -> (
      match already_exited_status with
      | Some status -> [ Drop_close_stdin; Drop_exited_line status ]
      | None ->
          [
            Drop_close_stdin;
            Drop_poll_until_deadline
              {
                timeout_secs = app_server_graceful_shutdown_timeout_secs;
                poll_ms = app_server_graceful_shutdown_poll_interval_ms;
              };
            Drop_kill_and_wait;
          ])

let client_exited_line status =
  Printf.sprintf "[codex app-server exited: %s]" status

(* One poll iteration: exited -> print+return; deadline
   reached -> break to kill; else sleep poll interval. *)
type drop_poll_step = Drop_poll_exited | Drop_poll_kill | Drop_poll_sleep

let drop_poll_step ~exited ~now_reached_deadline =
  if exited then Drop_poll_exited
  else if now_reached_deadline then Drop_poll_kill
  else Drop_poll_sleep

(* ================= live-elicitation-timeout-pause ================= *)

(* Guards, in order: Windows bails; hold_seconds must exceed
   the 10s unified exec timeout. *)
let live_elicitation_windows_error =
  "live-elicitation-timeout-pause currently requires a POSIX shell"

let live_elicitation_hold_error =
  "--hold-seconds must be greater than 10 to exceed the unified exec timeout"

let live_elicitation_guard ~is_windows ~hold_seconds : (unit, string) result =
  if is_windows then Error live_elicitation_windows_error
  else if hold_seconds <= 10 then Error live_elicitation_hold_error
  else Ok ()

(* Endpoint choice: both set bails (same wording as
   resolve_endpoint); codex_bin spawns a BackgroundAppServer
   kept alive for the whole harness; url used as-is; neither
   defaults to the shared ws URL.  The client itself always
   connects over websocket with NO config overrides (they went
   to the background server spawn only). *)
type live_elicitation_endpoint =
  | Live_background_server of string (* codex_bin *)
  | Live_existing_url of string

let live_elicitation_endpoint ~codex_bin ~url :
    (live_elicitation_endpoint, string) result =
  match (codex_bin, url) with
  | Some _, Some _ -> Error "--codex-bin and --url are mutually exclusive"
  | Some bin, None -> Ok (Live_background_server bin)
  | None, Some url -> Ok (Live_existing_url url)
  | None, None -> Ok (Live_existing_url default_websocket_url)

let live_elicitation_default_script = "scripts/live_elicitation_hold.sh"

let live_elicitation_script_not_found path =
  Printf.sprintf "helper script not found: %s" path

let live_elicitation_workspace_context workspace =
  Printf.sprintf "failed to resolve workspace `%s`" workspace

let live_elicitation_current_exe_context =
  "failed to resolve codex-app-server-test-client binary path"

(* Helper command + prompt, verbatim formats.  Env assignment
   prefix carries url/bin/hold into the script; every path is
   shell-quoted, hold_seconds is not. *)
let live_elicitation_helper_command ~websocket_url ~test_client_bin
    ~hold_seconds ~script_path =
  Printf.sprintf
    "APP_SERVER_URL=%s APP_SERVER_TEST_CLIENT_BIN=%s \
     ELICITATION_HOLD_SECONDS=%d sh %s"
    (shell_quote websocket_url) (shell_quote test_client_bin) hold_seconds
    (shell_quote script_path)

let live_elicitation_prompt command =
  Printf.sprintf
    "Use the `exec_command` tool exactly once. Set its `cmd` field to the \
     exact shell command below. Do not rewrite it, do not split it, do not \
     call any other tool, do not set `yield_time_ms`, and wait for the \
     command to finish before replying.\n\n%s\n\nAfter the command \
     finishes, reply with exactly `DONE`."
    command

(* thread/start {model} only; turn/start approval Never,
   sandbox DangerFullAccess, effort High, cwd canonicalised
   workspace.  Timer starts before turn/start. *)
let live_elicitation_thread_start_params ~model : J.t =
  J.Object [ ("model", J.String model) ]

let live_elicitation_turn_start_params ~thread_id ~prompt ~workspace : J.t =
  J.Object
    [
      ("threadId", J.String thread_id);
      ("input", J.Array [ text_user_input ~text:prompt ]);
      ("approvalPolicy", J.String "never");
      ("sandboxPolicy", danger_full_access_sandbox_policy);
      ("effort", J.String "high");
      ("cwd", J.String workspace);
    ]

(* Validation closure, checks in upstream order; the first
   failure wins.  minimum_elapsed = hold_seconds - 1
   (saturating).  Cleanup decrement runs regardless of the
   validation outcome and its own failure is only eprintln'd;
   summary line prints after validation passes. *)
type live_elicitation_facts = {
  stream_error : string option;
  command_execution_outputs : string list;
  last_turn_status : string option;
  last_turn_error_message : string option;
  command_execution_statuses : string list;
  helper_done_seen : bool;
  unexpected_items_before_helper_done : J.t list;
  turn_completed_before_helper_done : bool;
  elapsed_secs : float;
  hold_seconds : int;
}

let live_elicitation_validate (f : live_elicitation_facts) :
    (unit, string) result =
  match f.stream_error with
  | Some err -> Error err
  | None -> (
      let helper_output =
        List.find_opt
          (fun output -> contains_substring output helper_marker)
          f.command_execution_outputs
      in
      match helper_output with
      | None -> Error "expected helper script markers in command output"
      | Some helper_output ->
          if f.last_turn_status <> Some "completed" then
            Error
              (Printf.sprintf
                 "expected completed turn, got %s (last error: %s)"
                 (match f.last_turn_status with
                 | None -> "None"
                 | Some s -> Printf.sprintf "Some(%s)" s)
                 (match f.last_turn_error_message with
                 | None -> "None"
                 | Some m -> Printf.sprintf "Some(%S)" m))
          else if
            not (List.mem "completed" f.command_execution_statuses)
          then
            Error
              (Printf.sprintf
                 "expected a completed command execution, got [%s]"
                 (String.concat "; " f.command_execution_statuses))
          else if
            (not f.helper_done_seen)
            || not (contains_substring helper_output helper_done_marker)
          then
            Error
              (Printf.sprintf
                 "expected helper script completion marker in command \
                  output, got: %S"
                 helper_output)
          else if f.unexpected_items_before_helper_done <> [] then
            Error
              (Printf.sprintf
                 "turn started new items before helper completion: [%s]"
                 (String.concat "; "
                    (List.map J.to_string
                       f.unexpected_items_before_helper_done)))
          else if f.turn_completed_before_helper_done then
            Error "turn completed before helper script finished"
          else
            let minimum = float_of_int (max 0 (f.hold_seconds - 1)) in
            if f.elapsed_secs < minimum then
              Error
                (Printf.sprintf
                   "turn completed too quickly to prove timeout pause \
                    worked: elapsed=%fs, expected at least %fs"
                   f.elapsed_secs minimum)
            else Ok ())

let live_elicitation_cleanup_ok_line response_debug =
  Printf.sprintf
    "[cleanup] thread/decrement_elicitation response after harness: %s"
    response_debug

let live_elicitation_cleanup_err_line err =
  Printf.sprintf "[cleanup] thread/decrement_elicitation ignored: %s" err

let live_elicitation_summary_line ~thread_id ~turn_id ~elapsed_debug
    ~command_statuses =
  Printf.sprintf
    "[live elicitation timeout pause summary] thread_id=%s, turn_id=%s, \
     elapsed=%s, command_statuses=[%s]"
    thread_id turn_id elapsed_debug
    (String.concat "; " command_statuses)

(* scripts/live_elicitation_hold.sh semantics: set -eu;
   requires APP_SERVER_URL + APP_SERVER_TEST_CLIENT_BIN
   (missing -> "missing required env var: X" on stderr, exit
   1, checked in that order); thread id from CODEX_THREAD_ID
   falling back to THREAD_ID (empty counts as missing, error
   names CODEX_THREAD_ID); hold from ELICITATION_HOLD_SECONDS
   default 15; trap EXIT/INT/TERM/HUP decrements iff the
   increment succeeded and the final decrement has not run
   (incremented flag), swallowing cleanup errors; echo lines
   verbatim. *)
let hold_script_required_env = [ "APP_SERVER_URL"; "APP_SERVER_TEST_CLIENT_BIN" ]
let hold_script_default_hold_seconds = 15

let hold_script_missing_env name =
  Printf.sprintf "missing required env var: %s" name

let hold_script_thread_id ~codex_thread_id ~thread_id =
  match codex_thread_id with
  | Some id when not (String.equal id "") -> Some id
  | _ -> (
      match thread_id with
      | Some id when not (String.equal id "") -> Some id
      | _ -> None)

let hold_script_lines ~thread_id ~hold_seconds =
  [
    Printf.sprintf "[elicitation-hold] increment thread=%s" thread_id;
    Printf.sprintf "[elicitation-hold] sleeping %ds" hold_seconds;
    Printf.sprintf "[elicitation-hold] decrement thread=%s" thread_id;
    "[elicitation-hold] done";
  ]

type hold_script_step =
  | Hold_increment
  | Hold_sleep of int
  | Hold_decrement
  | Hold_trap_decrement_if_incremented

let hold_script_plan ~hold_seconds =
  [
    Hold_increment;
    Hold_sleep hold_seconds;
    Hold_decrement;
    Hold_trap_decrement_if_incremented;
  ]

(* ================= request_user_input.rs ================= *)

(* prompt_for_answers: stdin must be a terminal, else bail;
   then prompt_for_answers_with over locked stdin/stdout. *)
let request_user_input_not_terminal_error =
  "request_user_input requires an interactive stdin terminal"

type user_input_option = { label : string; description : string }

type user_input_question = {
  id : string;
  header : string;
  question : string;
  is_other : bool;
  is_secret : bool; (* carried in params; prompt ignores it *)
  options : user_input_option list option;
}

type user_input_params = {
  thread_id : string;
  turn_id : string;
  item_id : string;
  questions : user_input_question list;
  is_blocking : bool;
  auto_resolution_ms : int option;
}

(* Header block: blank line, "[request_user_input for thread
   {t}, turn {u}]", plus "This request is non-blocking." only
   when !is_blocking.  Per question: blank line, "{header}:
   {question}". *)
let user_input_header_lines (p : user_input_params) =
  let lines =
    [
      Printf.sprintf "\n[request_user_input for thread %s, turn %s]"
        p.thread_id p.turn_id;
    ]
  in
  if p.is_blocking then lines else lines @ [ "This request is non-blocking." ]

let user_input_question_line (q : user_input_question) =
  Printf.sprintf "\n%s: %s" q.header q.question

(* Options are used only when Some and non-empty; empty vec
   falls through to the free-form "Answer: " loop. *)
let user_input_effective_options (q : user_input_question) =
  match q.options with Some (_ :: _ as opts) -> Some opts | _ -> None

let user_input_option_lines (q : user_input_question) =
  match user_input_effective_options q with
  | None -> []
  | Some opts ->
      let lines =
        List.mapi
          (fun i o -> Printf.sprintf "  %d. %s - %s" (i + 1) o.label o.description)
          opts
      in
      if q.is_other then lines @ [ "  o. Other (free-form)" ] else lines

let user_input_choose_prompt (q : user_input_question) =
  match user_input_effective_options q with
  | None -> "Answer: "
  | Some opts ->
      if q.is_other then Printf.sprintf "Choose 1-%d or o: " (List.length opts)
      else Printf.sprintf "Choose 1-%d: " (List.length opts)

(* One selection attempt, in upstream precedence: 1-based
   index (checked_sub, so 0 fails), then case-insensitive
   exact label match, then 'o' (case-insensitive, only when
   is_other) which reads a second free-form line.  Anything
   else prints "Invalid selection; try again." and loops.
   Chosen option answers with the label verbatim; free-form
   answers are "user_note: {trimmed}". *)
type selection_outcome =
  | Selected_label of string
  | Selected_other (* caller reads the free-form line *)
  | Invalid_selection

let classify_selection (q : user_input_question) (raw_line : string) :
    selection_outcome =
  let selection = String.trim raw_line in
  match user_input_effective_options q with
  | None -> Invalid_selection
  | Some opts -> (
      let by_index =
        match int_of_string_opt selection with
        | Some index when index >= 1 ->
            List.nth_opt opts (index - 1)
        | _ -> None
      in
      match by_index with
      | Some option -> Selected_label option.label
      | None -> (
          match
            List.find_opt
              (fun o ->
                String.equal
                  (String.lowercase_ascii o.label)
                  (String.lowercase_ascii selection))
              opts
          with
          | Some option -> Selected_label option.label
          | None ->
              if
                q.is_other
                && String.equal (String.lowercase_ascii selection) "o"
              then Selected_other
              else Invalid_selection))

let user_note_answer trimmed = "user_note: " ^ trimmed
let invalid_selection_line = "Invalid selection; try again."
let empty_answer_line = "Answer cannot be empty; try again."
let other_prompt = "Other: "

(* EOF (read_line == 0) bails, wording per read site; IO
   errors carry the matching context.  An empty free-form
   "Other:" answer is NOT an error message: it falls through
   to "Invalid selection; try again." and re-prompts the
   choice.  The plain free-form loop instead prints "Answer
   cannot be empty; try again." *)
let eof_selection_error =
  "stdin closed while waiting for request_user_input selection"

let eof_other_error =
  "stdin closed while waiting for request_user_input free-form answer"

let eof_answer_error = "stdin closed while waiting for request_user_input answer"
let read_selection_context = "failed to read request_user_input selection"
let read_other_context = "failed to read request_user_input free-form answer"
let read_answer_context = "failed to read request_user_input answer"

(* Full prompt state machine over a list of input lines:
   returns (answers by question id in question order, exact
   output text) or the bail message.  Output accumulation
   mirrors writeln!/write!+flush ordering; prompts have no
   trailing newline.  Answers map is a HashMap upstream
   (iteration order unspecified); insertion is per question. *)
let prompt_for_answers_with (p : user_input_params) (input_lines : string list) :
    ((string * string list) list * string, string) result =
  let output = Buffer.create 256 in
  let emit_line line =
    Buffer.add_string output line;
    Buffer.add_char output '\n'
  in
  let emit text = Buffer.add_string output text in
  List.iter emit_line (user_input_header_lines p);
  let lines = ref input_lines in
  let next_line () =
    match !lines with
    | [] -> None
    | line :: rest ->
        lines := rest;
        Some line
  in
  let answer_question (q : user_input_question) :
      (string list, string) result =
    emit_line (user_input_question_line q);
    match user_input_effective_options q with
    | Some _ ->
        List.iter emit_line (user_input_option_lines q);
        let rec choose () =
          emit (user_input_choose_prompt q);
          match next_line () with
          | None -> Error eof_selection_error
          | Some raw -> (
              match classify_selection q raw with
              | Selected_label label -> Ok [ label ]
              | Selected_other -> (
                  emit other_prompt;
                  match next_line () with
                  | None -> Error eof_other_error
                  | Some raw ->
                      let answer = String.trim raw in
                      if String.equal answer "" then (
                        emit_line invalid_selection_line;
                        choose ())
                      else Ok [ user_note_answer answer ])
              | Invalid_selection ->
                  emit_line invalid_selection_line;
                  choose ())
        in
        choose ()
    | None ->
        let rec free_form () =
          emit "Answer: ";
          match next_line () with
          | None -> Error eof_answer_error
          | Some raw ->
              let answer = String.trim raw in
              if String.equal answer "" then (
                emit_line empty_answer_line;
                free_form ())
              else Ok [ user_note_answer answer ]
        in
        free_form ()
  in
  let rec go questions acc =
    match questions with
    | [] -> Ok (List.rev acc, Buffer.contents output)
    | q :: rest -> (
        match answer_question q with
        | Error e -> Error e
        | Ok answers -> go rest ((q.id, answers) :: acc))
  in
  go p.questions []

(* ToolRequestUserInputResponse wire shape: {answers: {id:
   {answers: [...]}}}. *)
let user_input_response_json (answers : (string * string list) list) : J.t =
  J.Object
    [
      ( "answers",
        J.Object
          (List.map
             (fun (id, values) ->
               ( id,
                 J.Object
                   [
                     ( "answers",
                       J.Array (List.map (fun v -> J.String v) values) );
                   ] ))
             answers) );
    ]

(* request_user_input_tests.rs golden cases, transcribed as
   data: (1) option pick by index "2" -> TUI plus free-form
   details, exact stdout; (2) invalid "9" then "o" then
   free-form "SDK wrapper", stdout contains the invalid line. *)
let user_input_test1_params =
  {
    thread_id = "thread-1";
    turn_id = "turn-1";
    item_id = "item-1";
    questions =
      [
        {
          id = "target";
          header = "Target";
          question = "Which target?";
          is_other = true;
          is_secret = false;
          options =
            Some
              [
                { label = "Core"; description = "Inspect core" };
                { label = "TUI"; description = "Inspect TUI" };
              ];
        };
        {
          id = "details";
          header = "Details";
          question = "Anything else?";
          is_other = true;
          is_secret = false;
          options = None;
        };
      ];
    is_blocking = false;
    auto_resolution_ms = Some 60000;
  }

let user_input_test1_input = [ "2"; "include snapshots" ]

let user_input_test1_expected_output =
  "\n[request_user_input for thread thread-1, turn turn-1]\n\
   This request is non-blocking.\n\
   \nTarget: Which target?\n\
  \  1. Core - Inspect core\n\
  \  2. TUI - Inspect TUI\n\
  \  o. Other (free-form)\n\
   Choose 1-2 or o: \n\
   Details: Anything else?\n\
   Answer: "

let user_input_test2_input = [ "9"; "o"; "SDK wrapper" ]

(* ================= loopback_responses_server.rs ================= *)

(* LoopbackResponsesServer::start: bind 127.0.0.1:0
   (context), set_nonblocking(true) (context), spawn accept
   thread polling the shutdown AtomicBool; WouldBlock sleeps
   10ms, other accept errors eprintln + break the thread,
   per-connection errors eprintln and keep serving.
   base_url = http://<addr>.  Drop: store shutdown, join. *)
let loopback_bind_context = "bind loopback Responses API server"

let loopback_nonblocking_context =
  "set loopback Responses API server nonblocking"

let loopback_accept_poll_ms = 10
let loopback_read_timeout_secs = 2
let loopback_read_buffer_bytes = 4096

let loopback_base_url addr = "http://" ^ addr

let loopback_connection_error_line err =
  Printf.sprintf "loopback Responses API server error: %s" err

let loopback_accept_error_line err =
  Printf.sprintf "loopback Responses API accept error: %s" err

type loopback_accept_step =
  | Accept_handle_connection
  | Accept_sleep_ms of int
  | Accept_break_with_error of string
  | Accept_shutdown

let loopback_accept_step ~shutdown ~outcome =
  if shutdown then Accept_shutdown
  else
    match outcome with
    | `Accepted -> Accept_handle_connection
    | `Would_block -> Accept_sleep_ms loopback_accept_poll_ms
    | `Error err -> Accept_break_with_error (loopback_accept_error_line err)

(* handle_model_connection: stream back to blocking, 2s read
   timeout, read whole HTTP request; route on the FIRST line
   only: starts_with "POST " AND contains "/responses "
   (note trailing space: path must be followed by the HTTP
   version) -> canned SSE; anything else 404 JSON. *)
let loopback_sse_body =
  "event: response.created\n\
   data: {\"type\":\"response.created\",\"response\":{\"id\":\"resp-plugin-analytics\"}}\n\n\
   event: response.completed\n\
   data: {\"type\":\"response.completed\",\"response\":{\"id\":\"resp-plugin-analytics\",\"usage\":{\"input_tokens\":0,\"input_tokens_details\":null,\"output_tokens\":0,\"output_tokens_details\":null,\"total_tokens\":0}}}\n\n"

let loopback_not_found_body = "{\"error\":\"not found\"}"

type loopback_response = {
  status : string;
  content_type : string;
  body : string;
}

let loopback_route request =
  let request_line =
    match String.split_on_char '\n' request with
    | first :: _ -> first
    | [] -> ""
  in
  if
    String.starts_with ~prefix:"POST " request_line
    && contains_substring request_line "/responses "
  then
    { status = "200 OK"; content_type = "text/event-stream"; body = loopback_sse_body }
  else
    {
      status = "404 Not Found";
      content_type = "application/json";
      body = loopback_not_found_body;
    }

(* write_http_response framing, byte-exact. *)
let loopback_http_response (r : loopback_response) =
  Printf.sprintf
    "HTTP/1.1 %s\r\nContent-Type: %s\r\nContent-Length: %d\r\nConnection: \
     close\r\n\r\n%s"
    r.status r.content_type (String.length r.body) r.body

(* read_http_request: read until \r\n\r\n (EOF before headers
   returns whatever arrived), then read until
   header_end + content_length bytes (EOF breaks early).
   parse_content_length: first header line whose name
   case-insensitively equals content-length and whose trimmed
   value parses; unparseable values are skipped (find_map
   continues), default 0. *)
let parse_content_length headers =
  let lines = String.split_on_char '\n' headers in
  let rec go = function
    | [] -> 0
    | line :: rest -> (
        match String.index_opt line ':' with
        | None -> go rest
        | Some colon ->
            let name = String.sub line 0 colon in
            if
              String.equal
                (String.lowercase_ascii name)
                "content-length"
            then
              let value =
                String.trim
                  (String.sub line (colon + 1)
                     (String.length line - colon - 1))
              in
              match int_of_string_opt value with
              | Some n when n >= 0 -> n
              | _ -> go rest
            else go rest)
  in
  go lines

(* How many body bytes are still owed given the bytes read so
   far; None while headers are incomplete. *)
let loopback_bytes_owed request =
  let rec find_header_end i =
    if i + 4 > String.length request then None
    else if String.equal (String.sub request i 4) "\r\n\r\n" then Some (i + 4)
    else find_header_end (i + 1)
  in
  match find_header_end 0 with
  | None -> None
  | Some header_end ->
      let content_length =
        parse_content_length (String.sub request 0 header_end)
      in
      Some (max 0 (header_end + content_length - String.length request))

(* ================= plugin_analytics_capture.rs ================= *)

(* Shared JSONL capture reading (capture.rs
   read_events_for_remote_plugin and smoke.rs
   read_capture_events share the shape): missing file -> no
   events; blank lines skipped; each line parses as a payload
   object (context names 1-based line + path) whose "events"
   must be an array (context "analytics capture payload is
   missing events"); events flatten in file order. *)
let capture_missing_events_context = "analytics capture payload is missing events"

let capture_parse_line_context ~line ~path =
  Printf.sprintf "parse analytics capture line %d from %s" line path

let capture_read_context path = Printf.sprintf "read capture file %s" path

let parse_capture_contents ~path contents : (J.t list, string) result =
  let lines = String.split_on_char '\n' contents in
  let rec go index acc = function
    | [] -> Ok (List.concat (List.rev acc))
    | line :: rest ->
        if String.equal (String.trim line) "" then go (index + 1) acc rest
        else
          match J.parse line with
          | Error _ ->
              Error (capture_parse_line_context ~line:(index + 1) ~path)
          | Ok payload -> (
              match J.find "events" payload with
              | Some (J.Array events) -> go (index + 1) (events :: acc) rest
              | _ -> Error capture_missing_events_context)
  in
  go 0 [] lines

let event_type event = J.string_field "event_type" event
let event_params event = J.find "event_params" event

let event_param_string event field =
  match event_params event with
  | Some params -> J.string_field field params
  | None -> None

(* read_events_for_remote_plugin: keep events whose
   event_params.remote_plugin_id equals the id (non-string /
   missing never matches). *)
let filter_events_for_remote_plugin events remote_plugin_id =
  List.filter
    (fun e -> event_param_string e "remote_plugin_id" = Some remote_plugin_id)
    events

type plugin_event_identity = {
  plugin_id : string;
  remote_plugin_id : string;
  plugin_name : string;
  marketplace_name : string;
}

(* require_string: actual must be exactly the expected string;
   error shows Debug of Option<&str>. *)
let require_string params field expected : (unit, string) result =
  let actual = J.string_field field params in
  if actual = Some expected then Ok ()
  else
    Error
      (Printf.sprintf "expected `%s` to be `%s`, got %s" field expected
         (match actual with
         | None -> "None"
         | Some a -> Printf.sprintf "Some(%S)" a))

let validate_identity_fields event (expected : plugin_event_identity) :
    (unit, string) result =
  let params = Option.value (event_params event) ~default:J.Null in
  match require_string params "plugin_id" expected.plugin_id with
  | Error e -> Error e
  | Ok () -> (
      match require_string params "remote_plugin_id" expected.remote_plugin_id with
      | Error e -> Error e
      | Ok () -> (
          match require_string params "plugin_name" expected.plugin_name with
          | Error e -> Error e
          | Ok () ->
              require_string params "marketplace_name" expected.marketplace_name))

(* validate_event (capture.rs): identity strings, then
   has_skills/mcp_server_count/connector_ids/
   product_client_id must be present and non-null. *)
let mutation_capability_fields =
  [ "has_skills"; "mcp_server_count"; "connector_ids"; "product_client_id" ]

let validate_non_null_fields event fields : (unit, string) result =
  let params = Option.value (event_params event) ~default:J.Null in
  let rec go = function
    | [] -> Ok ()
    | field :: rest -> (
        match J.find field params with
        | None | Some J.Null ->
            Error
              (Printf.sprintf "%s event has null or missing `%s`"
                 (match event_type event with
                 | Some t -> t
                 | None -> "null")
                 field)
        | Some _ -> go rest)
  in
  go fields

(* Exactly-one-of-each-type validation shared by mutation
   (installed, uninstalled) and smoke (disabled, enabled,
   used): count mismatch bails naming type, identity key, and
   found count; validated events return in required-type
   order, not file order. *)
let exactly_one_event events ~event_type_wanted ~identity_key :
    (J.t, string) result =
  let matching =
    List.filter (fun e -> event_type e = Some event_type_wanted) events
  in
  match matching with
  | [ event ] -> Ok event
  | _ ->
      Error
        (Printf.sprintf "expected exactly one `%s` event for `%s`, found %d"
           event_type_wanted identity_key (List.length matching))

let validate_mutation_events events (expected : plugin_event_identity) :
    (J.t list, string) result =
  let rec go acc = function
    | [] -> Ok (List.rev acc)
    | event_type_wanted :: rest -> (
        match
          exactly_one_event events ~event_type_wanted
            ~identity_key:expected.remote_plugin_id
        with
        | Error e -> Error e
        | Ok event -> (
            match validate_identity_fields event expected with
            | Error e -> Error e
            | Ok () -> (
                match validate_non_null_fields event mutation_capability_fields with
                | Error e -> Error e
                | Ok () -> go (event :: acc) rest)))
  in
  go [] [ "codex_plugin_installed"; "codex_plugin_uninstalled" ]

(* plugin_analytics_capture_tests.rs facts: remote id
   "plugins~Plugin_test", identity sample@openai-curated-remote
   / sample / openai-curated-remote, unrelated-plugin events
   filtered out, duplicate install rejected ("found 2"),
   null has_skills rejected naming the field. *)
let capture_test_remote_plugin_id = "plugins~Plugin_test"

let capture_test_identity =
  {
    plugin_id = "sample@openai-curated-remote";
    remote_plugin_id = capture_test_remote_plugin_id;
    plugin_name = "sample";
    marketplace_name = "openai-curated-remote";
  }

(* ================= plugin_analytics_smoke.rs ================= *)

let analytics_capture_env_var = "CODEX_ANALYTICS_EVENTS_CAPTURE_FILE"
let test_user_config_env_var = "CODEX_APP_SERVER_TEST_USER_CONFIG_FILE"
let capture_ready_timeout_secs = 5
let capture_timeout_secs = 10
let capture_poll_interval_ms = 50
let plugin_ready_timeout_secs = 30
let plugin_ready_retry_interval_ms = 250
let mock_model_slug = "plugin-analytics-smoke"
let mock_provider_id = "plugin_analytics_smoke"

(* Default capture path: temp_dir/codex-plugin-analytics-{pid}.jsonl *)
let smoke_default_capture_file ~temp_dir ~pid =
  Printf.sprintf "%s/codex-plugin-analytics-%d.jsonl" temp_dir pid

let mutation_default_capture_file ~temp_dir ~pid =
  Printf.sprintf "%s/codex-plugin-analytics-mutation-%d.jsonl" temp_dir pid

let temporary_config_path ~temp_dir ~pid =
  Printf.sprintf "%s/codex-plugin-analytics-config-%d.toml" temp_dir pid

(* prepare_capture_file: parent must exist as a directory;
   remove previous file, NotFound is fine, other errors carry
   context. *)
let prepare_capture_parent_context = "capture file must have a parent directory"

let prepare_capture_parent_missing parent =
  Printf.sprintf "capture file parent directory does not exist: %s" parent

let prepare_capture_remove_context path =
  Printf.sprintf "remove previous capture file %s" path

(* TemporaryConfigFile: create empty temp toml (context on
   failure), Drop removes it ignoring errors.  Its path is
   passed via CODEX_APP_SERVER_TEST_USER_CONFIG_FILE so
   config/value/write targets it, never the real profile. *)
let temporary_config_create_context path =
  Printf.sprintf "create temporary config file %s" path

(* smoke_config_overrides: appended AFTER user overrides.
   Strings are JSON-quoted (serde_json::to_string, context
   "serialize config string" / base URL its own context). *)
let quoted_config_string value = J.to_string (J.String value)
let quoted_config_context = "serialize config string"
let provider_base_url_context = "serialize mock provider base URL"

let smoke_config_overrides ~responses_base_url =
  [
    "analytics.enabled=true";
    "features.plugins=true";
    Printf.sprintf "model=%s" (quoted_config_string mock_model_slug);
    Printf.sprintf "model_provider=%s" (quoted_config_string mock_provider_id);
    Printf.sprintf "model_providers.%s.name=%s" mock_provider_id
      (quoted_config_string "Plugin analytics smoke mock provider");
    Printf.sprintf "model_providers.%s.base_url=%s" mock_provider_id
      (quoted_config_string (responses_base_url ^ "/v1"));
    Printf.sprintf "model_providers.%s.wire_api=%s" mock_provider_id
      (quoted_config_string "responses");
    Printf.sprintf "model_providers.%s.requires_openai_auth=false"
      mock_provider_id;
    Printf.sprintf "model_providers.%s.request_max_retries=0" mock_provider_id;
    Printf.sprintf "model_providers.%s.stream_max_retries=0" mock_provider_id;
  ]

(* run() sequence: prepare capture, temp config, loopback
   server, spawn stdio with capture+temp-config env, wait
   capture ready, initialize, plugin/installed, expected
   plugin, disable then enable via config writes, wait for
   usage turns, wait for events, validate, print validated
   JSON + capture path (file left in place). *)
type smoke_step =
  | Smoke_prepare_capture
  | Smoke_create_temp_config
  | Smoke_start_loopback
  | Smoke_spawn_client
  | Smoke_wait_capture_ready
  | Smoke_initialize
  | Smoke_plugin_installed
  | Smoke_write_enabled of bool
  | Smoke_wait_for_usage
  | Smoke_wait_for_events
  | Smoke_validate_and_print

let plugin_analytics_smoke_plan =
  [
    Smoke_prepare_capture;
    Smoke_create_temp_config;
    Smoke_start_loopback;
    Smoke_spawn_client;
    Smoke_wait_capture_ready;
    Smoke_initialize;
    Smoke_plugin_installed;
    Smoke_write_enabled false;
    Smoke_write_enabled true;
    Smoke_wait_for_usage;
    Smoke_wait_for_events;
    Smoke_validate_and_print;
  ]

let smoke_child_environment ~capture_path ~temp_config_path =
  [
    (analytics_capture_env_var, capture_path);
    (test_user_config_env_var, temp_config_path);
  ]

let smoke_validated_header = "\n[plugin analytics smoke validated]"

let capture_file_line path = Printf.sprintf "capture file: %s" path

(* wait_until_capture_is_ready: poll metadata every 50ms for
   5s; NotFound keeps waiting, other IO errors context
   "inspect capture file {path}"; timeout bails pointing at
   debug builds (capture is debug-only). *)
let capture_inspect_context path =
  Printf.sprintf "inspect capture file %s" path

let capture_ready_timeout_error path =
  Printf.sprintf
    "analytics capture did not become ready at %s; use a debug Codex binary"
    path

type poll_step = Poll_ready | Poll_sleep_ms of int | Poll_timeout of string

let capture_ready_step ~exists ~now_reached_deadline ~path =
  if exists then Poll_ready
  else if now_reached_deadline then
    Poll_timeout (capture_ready_timeout_error path)
  else Poll_sleep_ms capture_poll_interval_ms

(* plugin/installed request params: cwds/install suggestion
   names both None. *)
let plugin_installed_params : J.t = J.Object []
let plugin_installed_method = "plugin/installed"

(* expected_plugin: exactly one match across all marketplaces
   by local id; must be installed, enabled, availability
   Available, and carry a remote_plugin_id.  Checks in that
   order. *)
type installed_plugin = {
  id : string;
  name : string;
  installed : bool;
  enabled : bool;
  availability : string; (* PluginAvailability wire/debug *)
  remote_plugin_id : string option;
  marketplace_name : string;
}

let expected_plugin plugins ~plugin_id :
    (plugin_event_identity, string) result =
  let matches = List.filter (fun p -> String.equal p.id plugin_id) plugins in
  match matches with
  | [ plugin ] ->
      if not plugin.installed then
        Error (Printf.sprintf "plugin `%s` is not installed" plugin_id)
      else if not plugin.enabled then
        Error
          (Printf.sprintf "plugin `%s` is installed remotely but disabled"
             plugin_id)
      else if not (String.equal plugin.availability "available") then
        Error
          (Printf.sprintf "plugin `%s` is not available: %s" plugin_id
             plugin.availability)
      else
        (match plugin.remote_plugin_id with
        | None ->
            Error
              (Printf.sprintf "plugin `%s` does not have a remote plugin id"
                 plugin_id)
        | Some remote_plugin_id ->
            Ok
              {
                plugin_id = plugin.id;
                remote_plugin_id;
                plugin_name = plugin.name;
                marketplace_name = plugin.marketplace_name;
              })
  | _ ->
      Error
        (Printf.sprintf
           "expected exactly one installed plugin with local id `%s`, found %d"
           plugin_id (List.length matches))

(* write_plugin_enabled: config/value/write key
   plugins.{id}.enabled, JSON bool, MergeStrategy::Replace,
   file_path = temp config, expected_version None; print
   status; non-Ok WriteStatus bails with overridden
   metadata. *)
let write_plugin_enabled_params ~config_path ~plugin_id ~enabled : J.t =
  J.Object
    [
      ("keyPath", J.String (Printf.sprintf "plugins.%s.enabled" plugin_id));
      ("value", J.Bool enabled);
      ("mergeStrategy", J.String "replace");
      ("filePath", J.String config_path);
    ]

let write_plugin_enabled_line ~plugin_id ~enabled ~status =
  Printf.sprintf "< config/value/write plugin=%s enabled=%b status=%s" plugin_id
    enabled status

let write_plugin_enabled_overridden_error ~plugin_id ~enabled ~metadata =
  Printf.sprintf
    "config/value/write for plugin `%s` enabled=%b was overridden: %s" plugin_id
    enabled metadata

(* run_plugin_turn: ephemeral thread on the mock model/
   provider with empty base+developer instructions, turn
   input is a single structured Mention plugin://{id};
   stream; non-Completed bails with status+error. *)
let plugin_turn_thread_start_params : J.t =
  J.Object
    [
      ("model", J.String mock_model_slug);
      ("modelProvider", J.String mock_provider_id);
      ("baseInstructions", J.String "");
      ("developerInstructions", J.String "");
      ("ephemeral", J.Bool true);
    ]

let plugin_mention_input ~plugin_name ~plugin_id : J.t =
  J.Object
    [
      ("type", J.String "mention");
      ("name", J.String plugin_name);
      ("path", J.String ("plugin://" ^ plugin_id));
    ]

let plugin_turn_incomplete_error ~status ~error =
  Printf.sprintf "plugin analytics smoke turn did not complete: status=%s, error=%s"
    (match status with None -> "None" | Some s -> Printf.sprintf "Some(%s)" s)
    (match error with None -> "None" | Some e -> Printf.sprintf "Some(%S)" e)

(* wait_for_plugin_usage: retry ephemeral turns for up to 30s
   (250ms between) until a codex_plugin_used event for THIS
   turn+plugin appears; the turn's codex_turn_event is the
   barrier waited on first (wait_for_turn_analytics, 10s).
   Success after retries prints the attempt count. *)
let plugin_used_for_turn events ~turn_id ~plugin_id =
  List.exists
    (fun e ->
      event_type e = Some "codex_plugin_used"
      && event_param_string e "turn_id" = Some turn_id
      && event_param_string e "plugin_id" = Some plugin_id)
    events

let turn_analytics_seen events ~turn_id =
  List.exists
    (fun e ->
      event_type e = Some "codex_turn_event"
      && event_param_string e "turn_id" = Some turn_id)
    events

let plugin_ready_line attempts =
  Printf.sprintf "remote plugin bundle became ready after %d turn attempts"
    attempts

let plugin_ready_timeout_error ~plugin_id ~attempts =
  Printf.sprintf
    "timed out waiting for remote plugin bundle `%s` to become usable after \
     %d turn attempts"
    plugin_id attempts

let turn_analytics_timeout_error turn_id path =
  Printf.sprintf "timed out waiting for turn analytics for `%s` in %s" turn_id
    path

(* wait_for_plugin_events: poll 50ms up to 10s until each
   required type count >= 1 among events filtered by local
   plugin_id; timeout lists found event types. *)
let required_smoke_event_types =
  [ "codex_plugin_disabled"; "codex_plugin_enabled"; "codex_plugin_used" ]

let event_count events wanted =
  List.length (List.filter (fun e -> event_type e = Some wanted) events)

let filter_events_for_plugin events plugin_id =
  List.filter
    (fun e -> event_param_string e "plugin_id" = Some plugin_id)
    events

let smoke_events_ready events =
  List.for_all (fun t -> event_count events t >= 1) required_smoke_event_types

let smoke_events_timeout_error ~path events =
  Printf.sprintf "timed out waiting for plugin analytics events in %s: found [%s]"
    path
    (String.concat "; "
       (List.filter_map event_type events))

(* validate_plugin_events: exactly one of each required type
   (identity key = local plugin_id), identity fields, and for
   codex_plugin_used the capability metadata + model_slug
   must equal the mock slug. *)
let used_metadata_fields =
  [
    "has_skills";
    "mcp_server_count";
    "connector_ids";
    "mcp_server_names";
    "thread_id";
    "turn_id";
    "model_slug";
  ]

let validate_plugin_events events (expected : plugin_event_identity) :
    (J.t list, string) result =
  let rec go acc = function
    | [] -> Ok (List.rev acc)
    | event_type_wanted :: rest -> (
        match
          exactly_one_event events ~event_type_wanted
            ~identity_key:expected.plugin_id
        with
        | Error e -> Error e
        | Ok event -> (
            match validate_identity_fields event expected with
            | Error e -> Error e
            | Ok () ->
                let used_check =
                  if String.equal event_type_wanted "codex_plugin_used" then
                    match validate_non_null_fields event used_metadata_fields with
                    | Error e -> Error e
                    | Ok () ->
                        let params =
                          Option.value (event_params event) ~default:J.Null
                        in
                        require_string params "model_slug" mock_model_slug
                  else Ok ()
                in
                (match used_check with
                | Error e -> Error e
                | Ok () -> go (event :: acc) rest)))
  in
  go [] required_smoke_event_types

(* ================= plugin_analytics_mutation_smoke.rs ================= *)

let remote_marketplace_hint = "openai-curated-remote"
let mutation_state_timeout_secs = 15
let mutation_capture_timeout_secs = 10
let mutation_poll_interval_ms = 100

(* AccountMutationConfirmation::from_flag + require: checked
   before anything else in both run and run_cleanup. *)
type account_mutation_confirmation = Confirmed | Missing

let confirmation_of_flag = function true -> Confirmed | false -> Missing

let require_confirmation = function
  | Confirmed -> Ok ()
  | Missing ->
      Error
        "this command installs and uninstalls a plugin on the active \
         account; rerun with --confirm-account-mutation"

(* spawn_client overrides: user overrides + analytics on +
   plugins feature; cleanup overrides analytics OFF + plugins
   (no capture env: recovery needs neither capture nor a
   debug binary, per README). *)
let mutation_spawn_overrides config_overrides =
  config_overrides @ [ "analytics.enabled=true"; "features.plugins=true" ]

let cleanup_overrides config_overrides =
  config_overrides @ [ "analytics.enabled=false"; "features.plugins=true" ]

let mutation_child_environment ~capture_path =
  [ (analytics_capture_env_var, capture_path) ]

(* read_remote_plugin: plugin/read with marketplace_path None,
   remote_marketplace_name = hint, plugin_name = the REMOTE
   id; response summary must carry the same remote id. *)
let plugin_read_params ~remote_plugin_id : J.t =
  J.Object
    [
      ("remoteMarketplaceName", J.String remote_marketplace_hint);
      ("pluginName", J.String remote_plugin_id);
    ]

type remote_plugin_expectation = {
  identity : plugin_event_identity;
  installed : bool;
  install_policy : string; (* PluginInstallPolicy *)
  availability : string;
}

let read_remote_plugin_check ~requested_id ~actual_remote_id :
    (unit, string) result =
  match actual_remote_id with
  | None ->
      Error
        (Printf.sprintf "plugin/read returned no remote id for `%s`"
           requested_id)
  | Some actual when not (String.equal actual requested_id) ->
      Error
        (Printf.sprintf
           "plugin/read returned remote id `%s` for requested id `%s`" actual
           requested_id)
  | Some _ -> Ok ()

(* validate_initial_plugin: refuse already-installed, then
   availability, then install policy NotAvailable. *)
let validate_initial_plugin (p : remote_plugin_expectation) ~remote_plugin_id :
    (unit, string) result =
  if p.installed then
    Error
      (Printf.sprintf
         "refusing to run: remote plugin `%s` is already installed; choose \
          an initially uninstalled plugin"
         remote_plugin_id)
  else if not (String.equal p.availability "available") then
    Error
      (Printf.sprintf "remote plugin `%s` is not available: %s"
         remote_plugin_id p.availability)
  else if String.equal p.install_policy "notAvailable" then
    Error
      (Printf.sprintf "remote plugin `%s` is not available for install"
         remote_plugin_id)
  else Ok ()

let mutation_header_line (p : remote_plugin_expectation) =
  Printf.sprintf
    "remote plugin mutation smoke: local_id=%s remote_id=%s marketplace=%s"
    p.identity.plugin_id p.identity.remote_plugin_id
    p.identity.marketplace_name

(* install/uninstall request params.  Install keys on
   marketplace NAME (from the read response) + remote id as
   plugin_name; uninstall keys on the remote id alone. *)
let plugin_install_params (p : remote_plugin_expectation) : J.t =
  J.Object
    [
      ("remoteMarketplaceName", J.String p.identity.marketplace_name);
      ("pluginName", J.String p.identity.remote_plugin_id);
    ]

let plugin_uninstall_params ~remote_plugin_id : J.t =
  J.Object [ ("pluginId", J.String remote_plugin_id) ]

type expected_installed_state = Installed | Uninstalled

let expected_is_installed = function Installed -> true | Uninstalled -> false

let expected_state_debug = function
  | Installed -> "Installed"
  | Uninstalled -> "Uninstalled"

(* wait_for_installed_state: poll plugin/read every 100ms up
   to 15s; a read error before the deadline is swallowed and
   retried, at/past the deadline it propagates; wrong state
   at the deadline bails with the timeout wording. *)
type installed_state_step =
  | State_reached
  | State_sleep_ms of int
  | State_propagate_error of string
  | State_timeout of string

let wait_for_installed_state_step ~remote_plugin_id ~expected ~outcome
    ~now_reached_deadline =
  match outcome with
  | `Read plugin ->
      if plugin.installed = expected_is_installed expected then State_reached
      else if now_reached_deadline then
        State_timeout
          (Printf.sprintf
             "timed out waiting for remote plugin `%s` to become %s"
             remote_plugin_id (expected_state_debug expected))
      else State_sleep_ms mutation_poll_interval_ms
  | `Error err ->
      if now_reached_deadline then State_propagate_error err
      else State_sleep_ms mutation_poll_interval_ms

(* wait_for_remote_plugin_event: poll capture every 100ms up
   to 10s for any event of the type (already filtered to the
   remote id by read_events_for_remote_plugin). *)
let remote_plugin_event_seen events event_type_wanted =
  List.exists (fun e -> event_type e = Some event_type_wanted) events

let remote_plugin_event_timeout_error ~event_type_wanted ~remote_plugin_id =
  Printf.sprintf "timed out waiting for `%s` for remote plugin `%s`"
    event_type_wanted remote_plugin_id

(* run_mutation_sequence order: install, wait Installed, wait
   installed event, uninstall (error captured, not fatal yet),
   wait Uninstalled (state error combined with uninstall
   error when both), wait uninstalled event, read+validate
   mutation events, and only then surface a captured
   uninstall error with its context.  uninstall_rpc_failed
   records whether the uninstall RPC itself errored. *)
type mutation_sequence_step =
  | Seq_install
  | Seq_wait_installed
  | Seq_wait_installed_event
  | Seq_uninstall_capture_error
  | Seq_wait_uninstalled
  | Seq_wait_uninstalled_event
  | Seq_validate_events
  | Seq_surface_uninstall_error

let mutation_sequence_plan =
  [
    Seq_install;
    Seq_wait_installed;
    Seq_wait_installed_event;
    Seq_uninstall_capture_error;
    Seq_wait_uninstalled;
    Seq_wait_uninstalled_event;
    Seq_validate_events;
    Seq_surface_uninstall_error;
  ]

let uninstall_state_combined_error ~uninstall_err ~state_err =
  Printf.sprintf "plugin/uninstall failed: %s; final state check failed: %s"
    uninstall_err state_err

let uninstall_late_error_context =
  "plugin/uninstall reported an error after the backend became uninstalled"

(* restore_uninstalled_state classification: read failure ->
   Unknown; already uninstalled -> Clean (no uninstall RPC);
   else uninstall + wait Uninstalled: success splits on the
   uninstall RPC result (Clean vs LocalCleanupFailure),
   failure is Dirty with combined error when both failed. *)
type restoration_status =
  | Restoration_clean
  | Restoration_local_cleanup_failure of string
  | Restoration_dirty of string
  | Restoration_unknown of string

let restore_decision ~read_outcome ~uninstall_result ~wait_outcome :
    restoration_status =
  match read_outcome with
  | `Error err -> Restoration_unknown err
  | `Read plugin ->
      if not plugin.installed then Restoration_clean
      else
        match wait_outcome with
        | `Reached -> (
            match uninstall_result with
            | Ok () -> Restoration_clean
            | Error err -> Restoration_local_cleanup_failure err)
        | `Failed state_err -> (
            match uninstall_result with
            | Ok () -> Restoration_dirty state_err
            | Error uninstall_err ->
                Restoration_dirty
                  (Printf.sprintf
                     "cleanup uninstall failed: %s; state verification \
                      failed: %s"
                     uninstall_err state_err))

(* Final run() classification (README PASS/FAIL-*: sequence
   result x restoration, with the uninstall_rpc_failed flag
   splitting FAIL-LOCAL-CACHE from FAIL-CLEAN when the state
   is clean.  Which error propagates is part of the
   semantics: sequence error wins except Dirty/Unknown
   propagate the cleanup error. *)
type mutation_verdict =
  | Verdict_pass
  | Verdict_fail_clean of string
  | Verdict_fail_local_cache of string
  | Verdict_fail_dirty of string
  | Verdict_fail_unknown of string

let mutation_verdict ~sequence_result ~uninstall_rpc_failed ~restoration :
    mutation_verdict =
  match (sequence_result, restoration) with
  | Ok _, Restoration_clean -> Verdict_pass
  | Error err, Restoration_clean ->
      if uninstall_rpc_failed then Verdict_fail_local_cache err
      else Verdict_fail_clean err
  | _, Restoration_local_cleanup_failure cleanup_err ->
      (* sequence error if present, else the cleanup error *)
      Verdict_fail_local_cache
        (match sequence_result with Error err -> err | Ok _ -> cleanup_err)
  | _, Restoration_dirty cleanup_err -> Verdict_fail_dirty cleanup_err
  | _, Restoration_unknown cleanup_err -> Verdict_fail_unknown cleanup_err

let mutation_pass_line =
  "PASS: analytics validated; original uninstalled state restored"

let mutation_validated_header = "\n[plugin analytics mutation smoke validated]"

let fail_clean_lines err =
  [
    Printf.sprintf "FAIL-CLEAN: %s" err;
    "The original uninstalled account state was restored.";
  ]

let fail_local_cache_uninstall_line err =
  Printf.sprintf
    "FAIL-LOCAL-CACHE: backend state is uninstalled, but the uninstall RPC \
     failed after the backend mutation: %s"
    err

let fail_local_cache_cleanup_line err =
  Printf.sprintf
    "FAIL-LOCAL-CACHE: backend state is uninstalled, but local cleanup \
     reported an error: %s"
    err

let fail_dirty_line ~remote_plugin_id ~err =
  Printf.sprintf
    "FAIL-DIRTY: remote plugin `%s` still appears installed after cleanup: %s"
    remote_plugin_id err

let fail_unknown_line ~remote_plugin_id ~err =
  Printf.sprintf
    "FAIL-UNKNOWN: could not verify whether `%s` is installed: %s"
    remote_plugin_id err

let mutation_failed_before_cleanup_line err =
  Printf.sprintf "mutation smoke failed before cleanup: %s" err

let mutation_failed_before_verify_line err =
  Printf.sprintf "mutation smoke failed before final state verification: %s" err

(* print_recovery_command: current exe (fallback bare name),
   shell-quoted, preserves global --config overrides so
   cleanup targets the same backend/account. *)
let recovery_command ~test_client ~codex_bin ~config_overrides
    ~remote_plugin_id =
  let base =
    Printf.sprintf "%s --codex-bin %s" (shell_quote test_client)
      (shell_quote codex_bin)
  in
  let with_overrides =
    List.fold_left
      (fun acc kv -> acc ^ Printf.sprintf " --config %s" (shell_quote kv))
      base config_overrides
  in
  with_overrides
  ^ Printf.sprintf
      " plugin-remote-uninstall --remote-plugin-id %s \
       --confirm-account-mutation"
      (shell_quote remote_plugin_id)

let recovery_command_lines command = [ "Recovery command:"; "  " ^ command ]

(* run_cleanup verdicts: same restoration classification,
   PASS wording names the plugin; note Dirty prints recovery
   but Unknown does NOT print the recovery command here
   (unlike run()). *)
let cleanup_pass_line remote_plugin_id =
  Printf.sprintf "PASS: `%s` is uninstalled" remote_plugin_id

let cleanup_prints_recovery = function
  | Restoration_dirty _ -> true
  | Restoration_clean | Restoration_local_cleanup_failure _
  | Restoration_unknown _ ->
      false

let run_prints_recovery = function
  | Restoration_dirty _ | Restoration_unknown _ -> true
  | Restoration_clean | Restoration_local_cleanup_failure _ -> false

(* run() top-level sequence: confirmation, capture prepare,
   spawn (analytics on), capture ready, initialize, read +
   validate initial, header, mutation sequence, restoration
   (always attempted), capture-file line, verdict. *)
type mutation_run_step =
  | Mut_require_confirmation
  | Mut_prepare_capture
  | Mut_spawn_client
  | Mut_wait_capture_ready
  | Mut_initialize
  | Mut_read_and_validate_initial
  | Mut_sequence
  | Mut_restore
  | Mut_print_capture_file
  | Mut_verdict

let mutation_run_plan =
  [
    Mut_require_confirmation;
    Mut_prepare_capture;
    Mut_spawn_client;
    Mut_wait_capture_ready;
    Mut_initialize;
    Mut_read_and_validate_initial;
    Mut_sequence;
    Mut_restore;
    Mut_print_capture_file;
    Mut_verdict;
  ]

(* ================= README command surface ================= *)

(* README quickstart facts: build codex-cli, serve on
   ws://127.0.0.1:4222 --kill, model-list defaults to that
   URL; app-server log at /tmp/codex-app-server-test-client/
   app-server.log; bedrock login needs isolated CODEX_HOME
   with cli_auth_credentials_store = "file"; plugin smoke
   needs a debug binary and an already installed+enabled
   remote plugin; mutation smoke is manual-only (not cargo
   test / just test / CI). *)
let readme_serve_example =
  "cargo run -p codex-app-server-test-client -- --codex-bin \
   ./target/debug/codex serve --listen ws://127.0.0.1:4222 --kill"

let readme_model_list_example =
  "cargo run -p codex-app-server-test-client -- model-list"

let readme_bedrock_config_line = "cli_auth_credentials_store = \"file\""
let mutation_smoke_manual_only = true
