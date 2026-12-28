(* Cli unit-test surface, twelfth executable-pinning round
   (2026-12-27; upstream 52baeae).  Cluster: the residual
   31 after round 11, minus the genuinely platform/D-class
   remainder.

   Registry (cli line only, no cross-track sum):
   - Denominator 447; pinned before: 416; remaining was 31.
   - Re-census: the round-11 cluster sizes summed to 32
     because main windows-update was counted in both the
     main cluster (5) and the platform cluster (9); unique
     remainder is 31 = mcp 7, login 5, main 5, platform
     arg0/pid/dev-drive 8, logs_client 2, daemon 1, exec
     tracing 2, blocked_probe_fixture 1.
   - This round: +20 pinned executably (mcp 7/7, login
     5/5, updater factory 3/3 of main, logs_client 2/2,
     exec tracing 2/2, daemon package_update 1/1).
     Cumulative pinned: 436 of 447.  Remaining: 11.
   - Remaining, blocked with needs stated, not fake-pinned:
     platform 8 (arg0 windows batch alias 2 + janitor
     windows removal/open-lock 2 need a Windows host;
     pid_tracker list/tracker 3 need macOS
     kqueue/proc_listchildpids; windows_dev_drive 1 needs
     real DeviceIoControl volume flags), main 2
     (windows update command resolution needs Windows
     PATHEXT/batch-shim semantics; interactive TUI future
     size is a D-class implementation detail),
     blocked_probe_fixture 1 (ignored subprocess fixture
     by upstream design; the bounded-probe timeout case it
     serves is already pinned).
   - Lion classes: B mock-IO at classified config/auth
     seams with real filesystem fixtures, real localhost
     sockets (denial-before-connect proven by would-block
     accept), a real HTTP discovery server and a real
     package-manager child process; A pure policy/filter/
     trace-context semantics.
   - Fail-open sweep: bare [application.network] header
     now enables the policy (was allow-all -- true
     deviation fixed in codex_cli_debug_sandbox_config);
     malformed managed domains fail config load; denied
     destinations never connect; login diagnostics never
     contain the key or the home path; excluded update
     shells skip before reading broken daemon state.
   - Parameter differentials pinned alongside: policy
     enabled vs disabled, allow vs deny vs unlisted,
     identity match vs mismatch, auto vs keyring storage,
     direct-db vs home config, excluded vs pending update.

   Assertions are upstream input -> output/status/error
   semantics 1:1, never loosened. *)

open Codex_cli_parse

module M = Managed_network
module D = Debug_sandbox_config

let contains = M.contains

let temp_dir tag =
  let base = Filename.get_temp_dir_name () in
  let rec go attempt =
    let path =
      Printf.sprintf "%s/occx-ut12-cli-%s-%d-%d" base tag (Unix.getpid ())
        attempt
    in
    try
      Unix.mkdir path 0o700;
      path
    with Unix.Unix_error (Unix.EEXIST, _, _) -> go (attempt + 1)
  in
  go 0

let rec remove_tree path =
  if Sys.file_exists path || (try ignore (Unix.lstat path); true with _ -> false)
  then
    match (Unix.lstat path).Unix.st_kind with
    | Unix.S_DIR ->
        Array.iter
          (fun entry -> remove_tree (Filename.concat path entry))
          (Sys.readdir path);
        Unix.rmdir path
    | _ -> (try Sys.remove path with Sys_error _ -> Unix.rmdir path)

let write path text =
  M.mkdir_all (Filename.dirname path);
  M.write_file path text

let listener () =
  let fd = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  Unix.setsockopt fd Unix.SO_REUSEADDR true;
  Unix.bind fd (Unix.ADDR_INET (Unix.inet_addr_loopback, 0));
  Unix.listen fd 4;
  Unix.set_nonblock fd;
  let port =
    match Unix.getsockname fd with
    | Unix.ADDR_INET (_, p) -> p
    | _ -> 0
  in
  (fd, port)

let would_block fd =
  try
    let client, _ = Unix.accept fd in
    Unix.close client;
    false
  with Unix.Unix_error (Unix.EAGAIN, _, _) -> true

(* config_with_application_network fixture, upstream shape. *)
let config_with_network home requirements extra =
  write (Filename.concat home "config.toml")
    ("forced_login_method = 'api'\n\
      cli_auth_credentials_store = 'file'\n\
      mcp_oauth_credentials_store = 'file'\n\
      [features]\nplugins = false\nrecommended_plugins = false\n" ^ extra);
  let requirements_path = Filename.concat home "requirements.toml" in
  write requirements_path requirements;
  M.load_config ~codex_home:home
    ~system_config_path:(Some (Filename.concat home "absent-system-config.toml"))
    ~system_requirements_path:(Some requirements_path) ~cli_overrides:[]

let must_config = function Ok c -> c | Error e -> failwith e

(* ---- mcp application network (6) + admin helper (1) ---- *)

let mcp_add_denies () =
  let home = temp_dir "mcp-deny" in
  let fd, port = listener () in
  let url = Printf.sprintf "https://127.0.0.1:%d/mcp" port in
  let config = must_config (config_with_network home "[application.network]\n" "") in
  let ok = M.mcp_run_add config ~name:"policy-probe" ~transport:(M.Mcp_http url) in
  let saved = M.read_file (Filename.concat home "config.toml") in
  let result =
    ok = Ok ()
    && contains saved ("url = \"" ^ url ^ "\"")
    && would_block fd
  in
  Unix.close fd;
  remove_tree home;
  result

let mcp_add_discovers_when_disabled () =
  let home = temp_dir "mcp-discover" in
  let fd, port = listener () in
  Unix.clear_nonblock fd;
  let receipt = Filename.concat home "requests.txt" in
  (match Unix.fork () with
  | 0 ->
      (try
         let client, _ = Unix.accept fd in
         let buf = Bytes.create 4096 in
         let n = Unix.read client buf 0 4096 in
         write receipt (Bytes.sub_string buf 0 n);
         let response = "HTTP/1.1 404 Not Found\r\nContent-Length: 0\r\n\r\n" in
         ignore (Unix.write_substring client response 0 (String.length response));
         Unix.close client
       with _ -> ());
      exit 0
  | _ -> ());
  let url = Printf.sprintf "http://127.0.0.1:%d/mcp" port in
  let config =
    must_config
      (config_with_network home "[application.network]\nenabled = false\n" "")
  in
  let ok = M.mcp_run_add config ~name:"policy-probe" ~transport:(M.Mcp_http url) in
  let _, _ = Unix.waitpid [] (-1) in
  let requests = if Sys.file_exists receipt then M.read_file receipt else "" in
  let result = ok = Ok () && contains requests "GET /mcp " in
  Unix.close fd;
  remove_tree home;
  result

let mcp_login_denies_even_allowed () =
  let home = temp_dir "mcp-login" in
  let fd, port = listener () in
  let url = Printf.sprintf "https://127.0.0.1:%d/mcp" port in
  let requirements =
    Printf.sprintf
      "[application.network]\n[mcp_servers.policy-probe.identity]\nurl = %S\n"
      url
  in
  let extra = Printf.sprintf "[mcp_servers.policy-probe]\nurl = %S\n" url in
  let config = must_config (config_with_network home requirements extra) in
  let server =
    List.find (fun s -> s.M.server_name = "policy-probe") config.M.mcp_servers
  in
  let error = M.mcp_run_login config ~name:"policy-probe" in
  let result =
    server.M.server_enabled
    && server.M.server_disabled_reason = None
    && (match error with
       | Error message ->
           contains message "destination denied by application network policy"
       | Ok () -> false)
    && would_block fd
  in
  Unix.close fd;
  remove_tree home;
  result

let loader_denies_unlisted () =
  let home = temp_dir "loader-deny" in
  let fd, port = listener () in
  let url = Printf.sprintf "https://127.0.0.1:%d/must-not-connect" port in
  let config =
    must_config
      (config_with_network home
         "[application.network.domains]\n'allowed.example' = 'allow'\n" "")
  in
  let factory = M.factory_of_config config in
  let allowed = M.network_policy_acquire factory "https://allowed.example/v1" in
  let denied = M.http_get factory url in
  let result =
    allowed = Ok ()
    && denied = Error M.Policy_denied
    && would_block fd
  in
  Unix.close fd;
  remove_tree home;
  result

let loader_allows_listed () =
  let home = temp_dir "loader-allow" in
  let fd, port = listener () in
  let url = Printf.sprintf "https://127.0.0.1:%d/allowed" port in
  let config =
    must_config
      (config_with_network home
         "[application.network.domains]\n'127.0.0.1' = 'allow'\n" "")
  in
  let factory = M.factory_of_config config in
  (* Accept in a child so the parent's connect completes;
     the raw listener provides no TLS. *)
  (match Unix.fork () with
  | 0 ->
      (try
         Unix.clear_nonblock fd;
         let client, _ = Unix.accept fd in
         Unix.close client
       with _ -> ());
      exit 0
  | _ -> ());
  let response = M.http_get factory url in
  let _, _ = Unix.waitpid [] (-1) in
  let result =
    match response with
    | Error (M.Transport_error _) -> true
    | _ -> false
  in
  Unix.close fd;
  remove_tree home;
  result

let loader_rejects_malformed () =
  let home = temp_dir "loader-malformed" in
  let result =
    match
      config_with_network home
        "[application.network.domains]\n'*.example.com' = 'allow'\n" ""
    with
    | Error message ->
        contains message "requirements.toml"
        && contains message
             "application.network.domains requires exact ASCII domain names"
    | Ok _ -> false
  in
  remove_tree home;
  result

let admin_helper_grants_preserved () =
  let home = temp_dir "admin-helper" in
  let system_config = Filename.concat home "system.toml" in
  let helper = Filename.concat home "header helper" in
  write system_config
    (Printf.sprintf
       "[mcp_servers.gateway]\nurl = \"https://example.com/mcp\"\n\
        http_headers_helper = %S\n\
        http_headers_helper_env_vars = [\"HTTPS_PROXY\"]\n"
       helper);
  let user_config = Filename.concat home "config.toml" in
  write user_config "[mcp_servers.gateway]\nenabled = true\n";
  let load () =
    must_config
      (M.load_config ~codex_home:home ~system_config_path:(Some system_config)
         ~system_requirements_path:None ~cli_overrides:[])
  in
  let gateway_intact () =
    let saved = M.read_file user_config in
    contains saved "[mcp_servers.gateway]\nenabled = true"
    && not (contains saved "http_headers_helper")
    && not (contains saved "example.com")
  in
  let config = load () in
  let added =
    M.mcp_run_add config ~name:"docs"
      ~transport:(M.Mcp_stdio ("echo", [ "hello" ]))
  in
  let after_add = gateway_intact () in
  let config = load () in
  let removed = M.mcp_run_remove config ~name:"docs" in
  let result =
    added = Ok () && removed = Ok () && after_add && gateway_intact ()
    && not (contains (M.read_file user_config) "mcp_servers.docs")
  in
  remove_tree home;
  result

(* ---- login (5) ---- *)

let logout_rejects_in_progress () =
  let home = temp_dir "logout-progress" in
  let requirements_path = Filename.concat home "requirements.toml" in
  write requirements_path
    "[config_server]\nbase_url = \"https://config.example.test\"\n\
     [config_server.oauth]\n\
     authorization_url = \"https://login.example.test/authorize\"\n\
     token_url = \"https://login.example.test/token\"\nclient_id = \"cli\"\n";
  let config =
    must_config
      (M.load_config ~codex_home:home ~system_config_path:None
         ~system_requirements_path:(Some requirements_path) ~cli_overrides:[])
  in
  let started = M.try_start_config_server_login config in
  let error = M.logout_config_server config in
  M.release_config_server_login config;
  let result =
    started = Ok ()
    && (match error with
       | Error e -> e.M.logout_kind = "WouldBlock"
       | Ok _ -> false)
  in
  remove_tree home;
  result

let logout_respects_network_policy () =
  let home = temp_dir "logout-policy" in
  let fd, port = listener () in
  let requirements_path = Filename.concat home "requirements.toml" in
  write requirements_path
    (Printf.sprintf
       "[config_server]\nbase_url = \"https://127.0.0.1:%d\"\n\n\
        [application.network.domains]\n\"127.0.0.1\" = \"deny\"\n"
       port);
  let config =
    must_config
      (M.load_config ~codex_home:home ~system_config_path:None
         ~system_requirements_path:(Some requirements_path) ~cli_overrides:[])
  in
  let error = M.logout_config_server config in
  let result =
    (match error with
    | Error e -> e.M.logout_message = "OAuth discovery failed"
    | Ok _ -> false)
    && would_block fd
  in
  Unix.close fd;
  remove_tree home;
  result

let clears_existing_auth () =
  let home = temp_dir "clears-auth" in
  let saved =
    M.login_with_api_key ~home ~api_key:"sk-existing" ~mode:M.Store_file
      ~backend:M.Backend_default ~log:(fun _ -> ())
  in
  M.clear_existing_auth_before_login ~home ~mode:M.Store_file
    ~backend:M.Backend_default;
  let auth =
    M.load_auth_dot_json ~home ~mode:M.Store_file ~backend:M.Backend_default
  in
  let result = saved = Ok () && auth = Ok None in
  remove_tree home;
  result

let storage_fallback_sanitized () =
  let home = temp_dir "storage-fallback" in
  let secrets = M.secrets_path home in
  M.mkdir_all secrets;
  let logs = ref [] in
  let result_login =
    M.login_with_api_key ~home ~api_key:"private-api-key" ~mode:M.Store_auto
      ~backend:M.Backend_secrets ~log:(fun line -> logs := line :: !logs)
  in
  let lines = List.rev !logs in
  let joined = String.concat "\n" lines in
  let cause = "Is a directory (os error 21)" in
  let normalized =
    let replace hay needle repl =
      let n = String.length needle in
      let buf = Buffer.create (String.length hay) in
      let rec go i =
        if i + n <= String.length hay && String.sub hay i n = needle then (
          Buffer.add_string buf repl;
          go (i + n))
        else if i < String.length hay then (
          Buffer.add_char buf hay.[i];
          go (i + 1))
      in
      go 0;
      Buffer.contents buf
    in
    replace (replace joined secrets "[SECRETS_PATH]") cause "[OS_ERROR]"
  in
  let expected =
    " WARN codex_login::auth::storage: failed to save auth to keyring, \
     falling back to file storage: failed to write OAuth tokens to \
     encrypted auth storage: failed to read secrets file at \
     [SECRETS_PATH]: [OS_ERROR]\n\
    \ WARN codex_otel::auth_storage: credential storage file fallback \
     completed credential_kind=\"codex\" store_mode=\"auto\" \
     selected_store=\"secrets\" actual_store=\"file\" operation=\"save\" \
     secure_outcome=\"error\" outcome=\"success\" \
     fallback_reason=\"secure_error\" secure_error=\"other\" \
     storage_phase=\"policy\" originator=\"none\""
  in
  let completion = match List.rev lines with last :: _ -> last | [] -> "" in
  let result =
    result_login = Ok ()
    && List.length lines = 2
    && normalized = expected
    && not (contains joined "private-api-key")
    && not (contains completion home)
    && Sys.file_exists (M.auth_json_path home)
  in
  remove_tree home;
  result

let storage_error_context_cause () =
  let home = temp_dir "storage-error" in
  let secrets = M.secrets_path home in
  M.mkdir_all secrets;
  let error =
    M.login_with_api_key ~home ~api_key:"private-api-key"
      ~mode:M.Store_keyring ~backend:M.Backend_secrets ~log:(fun _ -> ())
  in
  let cause = "Is a directory (os error 21)" in
  let result =
    match error with
    | Error message ->
        message
        = "failed to write OAuth tokens to encrypted auth storage: failed \
           to read secrets file at " ^ secrets ^ ": " ^ cause
        && not (contains message "private-api-key")
    | Ok () -> false
  in
  remove_tree home;
  result

(* ---- updater factory (3) ---- *)

let updater_respects_proxy () =
  let home = temp_dir "updater-proxy" in
  let config =
    must_config
      (M.load_config ~codex_home:home ~system_config_path:None
         ~system_requirements_path:None
         ~cli_overrides:[ ("features.respect_system_proxy", true) ])
  in
  let plain =
    must_config
      (M.load_config ~codex_home:home ~system_config_path:None
         ~system_requirements_path:None ~cli_overrides:[])
  in
  let result =
    (match M.updater_http_client_factory (Ok config) with
    | Ok factory -> M.outbound_proxy_policy factory = M.Respect_system_proxy
    | Error _ -> false)
    && (match M.updater_http_client_factory (Ok plain) with
       | Ok factory -> M.outbound_proxy_policy factory = M.Reqwest_default
       | Error _ -> false)
  in
  remove_tree home;
  result

let updater_propagates_errors () =
  M.updater_http_client_factory (Error "invalid config") = Error "invalid config"

let updater_enforces_requirements () =
  let home = temp_dir "updater-req" in
  let requirements = Filename.concat home "requirements.toml" in
  write requirements
    "[application.network]\nenabled = true\n\
     [application.network.domains]\n\
     \"bedrock-mantle.us-gov-west-1.api.aws\" = \"allow\"\n\
     \"chatgpt.com\" = \"deny\"\n\"releases.openai.com\" = \"deny\"\n";
  let config =
    must_config
      (M.load_config ~codex_home:home ~system_config_path:None
         ~system_requirements_path:(Some requirements) ~cli_overrides:[])
  in
  let result =
    match M.updater_http_client_factory (Ok config) with
    | Error _ -> false
    | Ok factory ->
        List.for_all
          (fun host ->
            M.network_policy_acquire factory ("https://" ^ host ^ "/")
            = Error M.Policy_denied)
          [ "chatgpt.com"; "releases.openai.com"; "unlisted.example" ]
        && M.network_policy_acquire factory
             "https://bedrock-mantle.us-gov-west-1.api.aws/"
           = Ok ()
  in
  remove_tree home;
  result

(* ---- logs_client (2) ---- *)

let logs_direct_db_skips_home () =
  let home = temp_dir "logs-home" in
  write (Filename.concat home "config.toml") "model = [";
  let sqlite_home = temp_dir "logs-sqlite" in
  let db_path = Filename.concat sqlite_home "logs_2.sqlite" in
  let direct =
    M.resolve_logs_sqlite_config
      { M.logs_codex_home = Some home; M.logs_db = Some db_path }
  in
  let via_home =
    M.resolve_logs_sqlite_config
      { M.logs_codex_home = Some home; M.logs_db = None }
  in
  let result =
    direct = Ok db_path
    && (match via_home with Error _ -> true | Ok _ -> false)
  in
  remove_tree home;
  remove_tree sqlite_home;
  result

let logs_direct_db_non_utf8 () =
  let dir = temp_dir "logs-nonutf8" in
  let db_path = dir ^ "/non-utf8-\xff/logs_2.sqlite" in
  let result =
    M.resolve_logs_sqlite_config
      { M.logs_codex_home = None; M.logs_db = Some db_path }
    = Ok db_path
  in
  remove_tree dir;
  result

(* ---- exec tracing (2) ---- *)

let exec_filter_suppresses_otel () =
  let logs =
    [
      ("opentelemetry_sdk", "telemetry export failed");
      ("opentelemetry_otlp", "telemetry request failed");
      ("codex_exec_test", "real exec error");
    ]
    |> List.filter (fun (target, _) ->
           M.env_filter_allows M.exec_default_log_filter ~target
             ~level:M.Level_error)
    |> List.map snd
    |> String.concat "\n"
  in
  (not (contains logs "telemetry export failed"))
  && (not (contains logs "telemetry request failed"))
  && contains logs "real exec error"
  (* negative neighbour: warn from codex_mcp_startup passes,
     info does not *)
  && M.env_filter_allows M.exec_default_log_filter
       ~target:"codex_mcp_startup" ~level:M.Level_warn
  && not
       (M.env_filter_allows M.exec_default_log_filter
          ~target:"codex_mcp_startup" ~level:M.Level_info)

let exec_span_parented () =
  let span = M.exec_root_span () in
  let ok =
    M.set_parent_from_w3c_trace_context span
      ~traceparent:
        (Some "00-00000000000000000000000000000077-0000000000000088-01")
      ~tracestate:(Some "vendor=value")
  in
  ok
  && span.M.span_trace_id = Some "00000000000000000000000000000077"
  && not
       (M.set_parent_from_w3c_trace_context (M.exec_root_span ())
          ~traceparent:(Some "not-a-traceparent") ~tracestate:None)

(* ---- daemon package update (1) ---- *)

let package_update_outside_project () =
  let project = temp_dir "pkg-project" in
  let bin = temp_dir "pkg-bin" in
  let pnpm = Filename.concat bin "pnpm" in
  write pnpm "#!/bin/sh\npwd -P > \"$0.cwd\"\n";
  Unix.chmod pnpm 0o755;
  let run env codex_home =
    M.update_cli_and_daemon ~env ~codex_home ~path_env:bin
  in
  let no_env _ = None in
  let first = run no_env (Filename.concat project "missing") in
  let second = run no_env project in
  let cwd = String.trim (M.read_file (pnpm ^ ".cwd")) in
  let outside =
    not (D.starts_with cwd project)
  in
  (* pinned managed release *)
  let release = "1.0.0-aarch64-apple-darwin" in
  let root = Filename.concat project "packages/app-server-daemon" in
  let selected = Filename.concat (Filename.concat root "releases") release in
  M.mkdir_all (Filename.concat selected "bin");
  write (Filename.concat selected "bin/codex") "";
  Unix.symlink selected (Filename.concat root "current");
  let pinned = run no_env project in
  (* automatic updates disabled *)
  write (Filename.concat root "auto-update-version") release;
  let state = Filename.concat project "app-server-daemon" in
  let settings = Filename.concat state "settings.json" in
  write settings "{\"updater\":{\"autoUpdateEnabled\":false}}";
  let disabled = run no_env project in
  (* excluded shells skip even broken daemon configuration *)
  write settings "{invalid";
  let excluded_ok =
    List.for_all
      (fun (key, reason) ->
        let outcome =
          run (fun k -> if k = key then Some "test" else None) project
        in
        outcome.M.update_success
        && contains outcome.M.update_stdout "Update ran successfully"
        && contains outcome.M.update_stderr reason)
      [
        ("CODEX_ACCESS_TOKEN", "CODEX_ACCESS_TOKEN is set");
        ("CODEX_EXEC_SERVER_URL", "CODEX_EXEC_SERVER_URL is set");
        ("OPENAI_FEDERATION_RULE_ID", "workload identity");
      ]
  in
  (* config loading fails before any network request *)
  Sys.remove settings;
  write (Filename.concat project "config.toml") "[invalid";
  let broken = run no_env project in
  let result =
    first.M.update_success && second.M.update_success && outside
    && pinned.M.update_success
    && contains pinned.M.update_stderr "pinned"
    && disabled.M.update_success
    && contains disabled.M.update_stderr "automatic updates are disabled"
    && excluded_ok
    && not broken.M.update_success
    && contains broken.M.update_stderr "CLI update succeeded"
    && contains broken.M.update_stderr "codex app-server daemon update"
    && contains broken.M.update_stderr "/daemon"
    && contains broken.M.update_stderr "codex app-server daemon start"
  in
  remove_tree project;
  remove_tree bin;
  result

let probes () =
  [
    ("mcp application_network_mcp_add_denies_initial_oauth_discovery_before_connect", mcp_add_denies ());
    ("mcp application_network_mcp_add_discovers_when_policy_is_disabled", mcp_add_discovers_when_disabled ());
    ("mcp application_network_mcp_login_denies_even_an_allowed_mcp_server", mcp_login_denies_even_allowed ());
    ("mcp application_network_loader_denies_unlisted_destination_before_connect", loader_denies_unlisted ());
    ("mcp application_network_loader_allows_listed_https_destination_to_connect", loader_allows_listed ());
    ("mcp application_network_loader_rejects_malformed_managed_policy", loader_rejects_malformed ());
    ("mcp unrelated_edits_leave_admin_helper_grants_in_system_config", admin_helper_grants_preserved ());
    ("login logout_config_server_rejects_an_in_progress_first_login", logout_rejects_in_progress ());
    ("login logout_config_server_respects_local_network_policy", logout_respects_network_policy ());
    ("login clears_existing_auth_before_login", clears_existing_auth ());
    ("login login_default_filter_records_sanitized_storage_fallback", storage_fallback_sanitized ());
    ("login login_storage_error_displays_context_and_cause", storage_error_context_cause ());
    ("main updater_http_client_factory_honors_respect_system_proxy", updater_respects_proxy ());
    ("main updater_http_client_factory_propagates_config_errors", updater_propagates_errors ());
    ("main updater_http_client_factory_enforces_application_requirements", updater_enforces_requirements ());
    ("logs_client direct_db_skips_codex_home_config", logs_direct_db_skips_home ());
    ("logs_client direct_db_preserves_non_utf8_path", logs_direct_db_non_utf8 ());
    ("exec exec_default_stderr_filter_suppresses_otel_self_diagnostics", exec_filter_suppresses_otel ());
    ("exec exec_root_span_can_be_parented_from_trace_context", exec_span_parented ());
    ("daemon package_update_runs_outside_the_project", package_update_outside_project ());
  ]
