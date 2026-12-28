(* Cli round-19 environment-variable surface
   (2026-12-23, no-network/no-debug; hard rule to
   2026-12-24 07:36 CST).

   The env surface of cli/, exec/ and arg0/ was
   transcribed piecemeal in earlier rounds (doctor env
   rows, login secret env names, arg0 scrub, clap env =
   injection, daemon handoff).  This module pins the
   whole surface as one inventory so the differential
   loop can drive each variable deliberately instead of
   discovering it: every literal name read/written via
   env::var / var_os / set_var / remove_var / Command
   .env / env_remove in cli/src, cli/tests, exec/src,
   exec/tests and arg0/src at upstream 52baeae, with
   per-scope site counts.  76 distinct names, 442 sites.
   Names only: no values are transcribed, and
   credential-shaped names are classified so replay
   fixtures never embed a real secret (masking decision
   deferred per copy rule; classification is the
   registration).

   Semantics carried with the inventory:
   - arg0 load_dotenv (arg0/src/lib.rs): ~/.codex/.env
     via dotenvy::from_path_iter, set_filtered drops any
     key whose ASCII-uppercase form starts with "CODEX_"
     (ILLEGAL_ENV_VAR_PREFIX) and drops
     OSC7577_TOKEN / PROGRAM_RESUME_TOKEN
     case-insensitively; InvalidData io errors are
     skipped line-wise (read_line consumes invalid UTF-8
     lines), other io errors break the loop, other
     dotenv errors continue.  set_var is unsafe-but-safe
     by the single-threaded-startup invariant.
   - arg0 linux_startup_env::scrub_value: walks libc
     environ directly (duplicate entries scrubbed too),
     overwrites matching values in place with '*' via
     volatile stores before unsetenv, because Linux
     procfs reads the original execve strings; the CLI
     is deliberately not made non-dumpable (terminal
     must validate executable + cwd).  The C body is
     already in codex_arg0_stubs.c (round 2); the rule
     is restated here as the env-surface contract.
   - TERMINAL_RESUME_TOKEN_ENV = "OSC7577_TOKEN" is a
     pane-scoped credential only the interactive CLI may
     retain a private copy of; LEGACY_RESUME_TOKEN_ENV =
     "PROGRAM_RESUME_TOKEN" is stripped and never
     reported with.
   - clap env injection in this partition: logs_client
     --codex-home env = "CODEX_HOME" (cli/src/bin/
     logs_client.rs); exec-server proxy/exit env args
     were transcribed in round 5.  Env-sourced values go
     through the same value_parser + invalid-env error.
   - child-process marker names (test-only re-exec
     guards, const CHILD in *_tests.rs):
     CODEX_TEST_PACKAGE_UPDATE_CHILD (daemon_update),
     CODEX_MCP_NETWORK_TEST_CHILD (mcp_cmd),
     CODEX_EXEC_MCP_PROGRESS_TEST_CHILD and
     CODEX_EXEC_TURN_DIFF_TEST_CHILD (exec human output).
     They are set by the parent test process, never by
     shipped code paths.
   - proxy family is read in both cases (HTTP_PROXY /
     http_proxy, HTTPS_PROXY / https_proxy, ALL_PROXY /
     all_proxy, NO_PROXY / no_proxy): doctor reports
     proxy-env diagnostics RAW verbatim (round 6), the
     names are distinct inventory entries because
     upstream spells both.

   Reuse: ococ env handling carries opencode names;
   nothing carried verbatim per lion criterion; no link
   to ocaml_opencode_lib.  In-library reuse: Codex_arg0
   scrub/dotenv bodies, Codex_doctor env rows.
   New-write share: 100% (names/counts are upstream data
   copied 1:1). *)

type env_site = {
  es_name : string;
  es_scope : string; (* cli/src | cli/tests | exec/src | exec/tests | arg0/src *)
  es_sites : int;
}

let es name scope sites = { es_name = name; es_scope = scope; es_sites = sites }

let env_sites =
  [
    es "ALL_PROXY" "cli/tests" 5;
    es "AWS_ACCESS_KEY_ID" "cli/tests" 1;
    es "AWS_SECRET_ACCESS_KEY" "cli/tests" 1;
    es "CARGO_BIN_EXE_bwrap" "cli/tests" 1;
    es "CODEX_ACCESS_TOKEN" "cli/src" 1;
    es "CODEX_ACCESS_TOKEN" "cli/tests" 18;
    es "CODEX_ACCESS_TOKEN" "exec/tests" 15;
    es "CODEX_AGENT_IDENTITY_AUTHAPI_BASE_URL" "cli/tests" 2;
    es "CODEX_AGENT_IDENTITY_JWKS_BASE_URL" "cli/tests" 1;
    es "CODEX_ANALYTICS_EVENTS_CAPTURE_FILE" "exec/tests" 1;
    es "CODEX_API_KEY" "cli/src" 1;
    es "CODEX_API_KEY" "cli/tests" 18;
    es "CODEX_API_KEY" "exec/tests" 13;
    es "CODEX_AUTHAPI_BASE_URL" "cli/tests" 3;
    es "CODEX_CA_CERTIFICATE" "cli/tests" 1;
    es "CODEX_EXEC_SERVER_NOISE_ENVIRONMENT_ID" "cli/tests" 1;
    es "CODEX_EXEC_SERVER_URL" "cli/tests" 3;
    es "CODEX_EXEC_SERVER_URL" "exec/tests" 1;
    es "CODEX_HOME" "cli/src" 4;
    es "CODEX_HOME" "cli/tests" 82;
    es "CODEX_HOME" "exec/tests" 1;
    es "CODEX_INTERNAL_APP_SERVER_REMOTE_CONTROL_DISABLED" "cli/tests" 1;
    es "CODEX_INTERNAL_ORIGINATOR_OVERRIDE" "exec/tests" 1;
    es "CODEX_LINUX_SANDBOX_PID_NAMESPACE" "cli/tests" 1;
    es "CODEX_MANAGED_BY_BUN" "cli/src" 2;
    es "CODEX_MANAGED_BY_NPM" "cli/src" 2;
    es "CODEX_MANAGED_BY_NPM" "cli/tests" 1;
    es "CODEX_MANAGED_BY_PNPM" "cli/src" 2;
    es "CODEX_MANAGED_BY_VITE_PLUS" "cli/src" 2;
    es "CODEX_MANAGED_PACKAGE_ROOT" "cli/src" 1;
    es "CODEX_OSS_BASE_URL" "cli/tests" 1;
    es "CODEX_OSS_BASE_URL" "exec/tests" 1;
    es "CODEX_OSS_PORT" "cli/tests" 1;
    es "CODEX_QUEUE_SERVER_API_KEY" "cli/tests" 3;
    es "CODEX_REMOTE_TOKEN" "cli/tests" 1;
    es "CODEX_SANDBOX" "cli/src" 1;
    es "CODEX_SANDBOX" "cli/tests" 1;
    es "CODEX_SQLITE_HOME" "cli/tests" 9;
    es "CODEX_TEST_ALLOW_HTTP_REMOTE_PLUGIN_BUNDLE_DOWNLOADS" "cli/tests" 1;
    es "CODEX_TEST_HELPER_MARKER" "cli/tests" 1;
    es "CODEX_TEST_REMOTE_TOKEN" "cli/tests" 1;
    es "CODEX_TEST_REQUIRED_CREDENTIAL_PROJECTION_PARENT" "cli/tests" 1;
    es "GH_HOST" "cli/tests" 1;
    es "GH_TOKEN" "cli/tests" 1;
    es "GIT_CONFIG_COUNT" "cli/tests" 3;
    es "GIT_CONFIG_KEY_0" "cli/tests" 3;
    es "GIT_CONFIG_VALUE_0" "cli/tests" 3;
    es "GIT_DIR" "exec/tests" 1;
    es "HOME" "cli/src" 7;
    es "HOME" "cli/tests" 8;
    es "HOME" "exec/tests" 1;
    es "HTTPS_PROXY" "cli/tests" 7;
    es "HTTP_PROXY" "cli/tests" 7;
    es "LC_ALL" "cli/tests" 3;
    es "LOCALAPPDATA" "cli/src" 1;
    es "LOG_FORMAT" "cli/tests" 2;
    es "MCP_TEST_PROXY" "cli/tests" 2;
    es "NO_COLOR" "cli/src" 1;
    es "NO_PROXY" "cli/src" 1;
    es "NO_PROXY" "cli/tests" 26;
    es "OPENAI_API_KEY" "cli/src" 1;
    es "OPENAI_API_KEY" "cli/tests" 17;
    es "OPENAI_API_KEY" "exec/tests" 12;
    es "OPENAI_FEDERATION_RULE_ID" "cli/tests" 4;
    es "OPENAI_IDENTITY_TOKEN_FILE" "cli/tests" 4;
    es "OPENAI_WORKLOAD_IDENTITY_CONTEXT" "cli/tests" 4;
    es "OSC7577_TOKEN" "cli/tests" 1;
    es "PATH" "arg0/src" 2;
    es "PATH" "cli/src" 3;
    es "PATH" "cli/tests" 6;
    es "PATHEXT" "cli/src" 1;
    es "PROGRAM_RESUME_TOKEN" "cli/tests" 1;
    es "RUST_LOG" "cli/tests" 4;
    es "RUST_LOG" "exec/tests" 9;
    es "SystemRoot" "arg0/src" 1;
    es "SystemRoot" "cli/src" 3;
    es "TERM" "cli/src" 3;
    es "TERM" "cli/tests" 14;
    es "TERMINFO" "cli/tests" 1;
    es "TERMINFO_DIRS" "cli/tests" 1;
    es "TERM_PROGRAM" "cli/tests" 3;
    es "TMPDIR" "cli/src" 2;
    es "TMUX" "cli/tests" 2;
    es "TMUX_PANE" "cli/tests" 1;
    es "TOKIO_WORKER_THREADS" "cli/tests" 1;
    es "TZ" "cli/tests" 3;
    es "USER" "cli/src" 1;
    es "USERNAME" "cli/src" 1;
    es "USERPROFILE" "cli/src" 1;
    es "USERPROFILE" "cli/tests" 1;
    es "ZELLIJ" "cli/tests" 1;
    es "ZELLIJ_SESSION_NAME" "cli/tests" 1;
    es "ZELLIJ_VERSION" "cli/tests" 1;
    es "all_proxy" "cli/tests" 5;
    es "http_proxy" "cli/tests" 6;
    es "https_proxy" "cli/tests" 6;
    es "no_proxy" "cli/src" 1;
    es "no_proxy" "cli/tests" 26;
  ]

let env_names =
  List.sort_uniq compare (List.map (fun s -> s.es_name) env_sites)

let env_total_sites =
  List.fold_left (fun acc s -> acc + s.es_sites) 0 env_sites

let env_sites_of name =
  List.filter (fun s -> s.es_name = name) env_sites

let env_site_total name =
  List.fold_left (fun acc s -> acc + s.es_sites) 0 (env_sites_of name)

let env_scopes_of name = List.map (fun s -> s.es_scope) (env_sites_of name)

(* Names reached only through a const / clap attribute,
   not a literal var()/env() call site, so they do not
   appear in env_sites.  Registered so the inventory is
   closed: replay must not treat them as unknown. *)
let env_names_via_const =
  [
    ("OSC7577_TOKEN", "arg0 TERMINAL_RESUME_TOKEN_ENV, pane credential");
    ("PROGRAM_RESUME_TOKEN", "arg0 LEGACY_RESUME_TOKEN_ENV, strip-only");
    ("CODEX_TEST_PACKAGE_UPDATE_CHILD", "cli daemon_update_tests CHILD");
    ("CODEX_MCP_NETWORK_TEST_CHILD", "cli mcp_cmd_tests CHILD");
    ("CODEX_EXEC_MCP_PROGRESS_TEST_CHILD", "exec human-output tests CHILD");
    ("CODEX_EXEC_TURN_DIFF_TEST_CHILD", "exec human-output tests CHILD");
  ]

type env_family =
  | Codex_family (* CODEX_* : dotenv-illegal, scrub-aware *)
  | Openai_family (* OPENAI_* *)
  | Proxy_family (* *_PROXY / *_proxy, both cases upstream *)
  | Terminal_family (* TERM*, TMUX*, ZELLIJ*, NO_COLOR, TERMINFO* *)
  | Locale_family (* LANG / LC_* / TZ *)
  | Platform_family (* HOME/PATH/TMPDIR/USER*/SystemRoot/... *)
  | Other_family

let starts_with prefix s =
  let lp = String.length prefix in
  String.length s >= lp && String.sub s 0 lp = prefix

let ends_with suffix s =
  let ls = String.length suffix and l = String.length s in
  l >= ls && String.sub s (l - ls) ls = suffix

let env_family name =
  if starts_with "CODEX_" name then Codex_family
  else if starts_with "OPENAI_" name then Openai_family
  else if ends_with "_PROXY" name || ends_with "_proxy" name then
    Proxy_family
  else if
    starts_with "TERM" name || starts_with "TMUX" name
    || starts_with "ZELLIJ" name || name = "NO_COLOR"
  then Terminal_family
  else if name = "LANG" || starts_with "LC_" name || name = "TZ" then
    Locale_family
  else if
    List.mem name
      [
        "HOME";
        "PATH";
        "PATHEXT";
        "TMPDIR";
        "USER";
        "USERNAME";
        "USERPROFILE";
        "LOCALAPPDATA";
        "SystemRoot";
        "GIT_DIR";
      ]
  then Platform_family
  else Other_family

let env_family_name = function
  | Codex_family -> "codex"
  | Openai_family -> "openai"
  | Proxy_family -> "proxy"
  | Terminal_family -> "terminal"
  | Locale_family -> "locale"
  | Platform_family -> "platform"
  | Other_family -> "other"

(* Credential-shaped names: values must never be
   transcribed into fixtures or reports; replay uses
   synthetic values and doctor/feedback redaction rules
   (rounds 6/precision) apply.  Name-shape rule only. *)
let env_name_credential_shaped name =
  let contains needle =
    let ln = String.length needle and l = String.length name in
    let rec go i =
      i + ln <= l && (String.sub name i ln = needle || go (i + 1))
    in
    ln > 0 && go 0
  in
  contains "TOKEN" || contains "API_KEY" || contains "SECRET"
  || contains "ACCESS_KEY"

let credential_shaped_env_names =
  List.filter env_name_credential_shaped env_names

(* arg0 set_filtered decision, 1:1 (see header). *)
let dotenv_key_allowed key =
  let upper = String.uppercase_ascii key in
  (not (starts_with "CODEX_" upper))
  && upper <> "OSC7577_TOKEN"
  && upper <> "PROGRAM_RESUME_TOKEN"

type dotenv_step =
  | Dotenv_set of string (* key passes the filter *)
  | Dotenv_drop of string (* CODEX_* / resume-token key *)
  | Dotenv_skip_line (* invalid UTF-8 / other dotenv error *)
  | Dotenv_break (* non-InvalidData io error *)

(* One dotenvy iterator item, classified as upstream:
   Ok entry -> filter; Err(Io(InvalidData)) -> skip;
   Err(Io(other)) -> break; Err(_) -> skip. *)
let dotenv_classify = function
  | `Entry key ->
      if dotenv_key_allowed key then Dotenv_set key else Dotenv_drop key
  | `Io_invalid_data -> Dotenv_skip_line
  | `Io_other -> Dotenv_break
  | `Other_error -> Dotenv_skip_line

let env19_goldens_check () =
  [
    ("76 distinct env names", List.length env_names = 76);
    ("442 env sites", env_total_sites = 442);
    ( "CODEX_HOME is the most-read name",
      List.for_all
        (fun n -> env_site_total n <= env_site_total "CODEX_HOME")
        env_names );
    ( "proxy family spelled in both cases",
      List.mem "HTTP_PROXY" env_names && List.mem "http_proxy" env_names
      && List.mem "NO_PROXY" env_names && List.mem "no_proxy" env_names );
    ( "dotenv filter drops CODEX_* any case",
      not (dotenv_key_allowed "CODEX_HOME")
      && not (dotenv_key_allowed "codex_home")
      && not (dotenv_key_allowed "osc7577_token")
      && dotenv_key_allowed "OPENAI_API_KEY"
      && dotenv_key_allowed "EDITOR" );
    ( "credential-shaped names classified, values absent",
      List.mem "CODEX_ACCESS_TOKEN" credential_shaped_env_names
      && List.mem "OPENAI_API_KEY" credential_shaped_env_names
      && not (List.mem "CODEX_HOME" credential_shaped_env_names) );
    ( "const-only names registered",
      List.length env_names_via_const = 6 );
    ( "every site row has positive count",
      List.for_all (fun s -> s.es_sites > 0) env_sites );
  ]
