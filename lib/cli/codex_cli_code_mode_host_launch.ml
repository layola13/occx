(* Cli round-21 code-mode host + plugin MCP launch body
   semantics (2026-12-23, no-network/no-debug; hard rule
   to 2026-12-24 07:36 CST).

   Upstream sources (baseline 52baeae):
   codex-rs/app-server/src/code_mode_host.rs (83 lines)
   + code_mode_host_tests.rs (74),
   codex-rs/app-server/src/plugin_mcp_launch.rs (140)
   + plugin_mcp_launch_tests.rs (97).  Through round 20
   only the flag surface (codex_cli_spec) and the
   into_settings validation (codex_cli_subcommand_logic) were
   transcribed.  This module transcribes the remaining
   bodies: RedactedHostUrlParser error-kind discipline
   and parse_host_url check order, the
   AppServerCodeModeHostArgs -> CodeModeHostTransport
   conversion, plugin launch chunking/order/overwrite
   semantics restated against codex_cli_subcommand_logic, the
   windows env-key casefold arm, and both test-file
   inventories with their exact input tables.  The
   gRPC host transport and Core McpLaunchSettings
   consumption stay their owners'.

   Reuse: ococ lib/cli.ml / sqrequest checked --
   opencode URL/transport semantics, nothing carried
   verbatim per lion criterion; no link to
   ocaml_opencode_lib (copy-style reuse only).
   In-library reuse: Codex_clap.validate_value
   Code_mode_host_url (the parse_host_url body),
   Codex_cli_subcommand_logic.plugin_mcp_launch_settings +
   parse_plugin_id + absolute_path_checked.
   New-write share: 100% (wording/test tables are
   upstream data copied 1:1). *)

module Clap = Codex_clap
module Logic = Codex_cli_subcommand_logic

(* ---- code_mode_host.rs args + transport ---- *)

let code_mode_host_arg =
  ( "code_mode_host",
    "--code-mode-host",
    "URL",
    "Connect to a remote code-mode host instead of starting a local host.",
    "value_parser = RedactedHostUrlParser" )

let code_mode_host_struct_doc =
  "Selects the code-mode host for a single app-server process."

let code_mode_transport_doc =
  "Process-scoped transport used to reach the code-mode host."

type code_mode_host_transport =
  | Code_mode_local (* #[default] Start and own the local host. *)
  | Code_mode_grpc of string (* Share an HTTP/2 gRPC connection. *)

(* impl From<AppServerCodeModeHostArgs>: Some(url) ->
   Grpc(url), None -> Local.  No other state. *)
let code_mode_transport_of_args = function
  | Some url -> Code_mode_grpc url
  | None -> Code_mode_local

let code_mode_transport_name = function
  | Code_mode_local -> "Local"
  | Code_mode_grpc _ -> "Grpc"

(* ---- RedactedHostUrlParser (code_mode_host.rs:40-83) ---- *)

(* TypedValueParser with Value = Url.  Non-UTF8 input is
   ErrorKind::InvalidUtf8 with the wording below;
   parse_host_url failures are ErrorKind::ValueValidation
   carrying the message verbatim.  Both are
   clap::Error::raw(...).with_cmd(command), so rendering
   (exit 2, stderr, usage) is clap's.  "Redacted": no
   error ever echoes the supplied URL or its credentials
   (asserted by the credentials test below). *)
type code_mode_parse_error_kind =
  | Code_mode_invalid_utf8
  | Code_mode_value_validation

let code_mode_invalid_utf8_message =
  "code-mode host URL must contain valid UTF-8"

(* parse_host_url check order, upstream:
   1. Url::parse, error -> "invalid code-mode host URL: {error}"
      (url crate Display; exotic-host wording is the
      round-5 registered approximation in codex_clap);
   2. scheme http|https and host present;
   3. no fragment;
   4. no username/password;
   5. path == "/" and no query.
   Delegates to the in-library body so the spec parser
   and this module cannot drift. *)
let code_mode_parse_host_url value =
  Clap.validate_value Clap.Code_mode_host_url value

let code_mode_parse_steps =
  [
    "value.to_str() else InvalidUtf8 \"code-mode host URL must contain valid UTF-8\"";
    "Url::parse else ValueValidation \"invalid code-mode host URL: {error}\"";
    "scheme not http/https or no host -> \"code-mode host URL must use http:// or https:// with a host\"";
    "fragment present -> \"code-mode host URL must not contain a fragment\"";
    "username nonempty or password present -> \"gRPC code-mode host URL must not contain credentials\"";
    "path != \"/\" or query present -> \"gRPC code-mode host URL must not contain a path or query\"";
    "Ok(url) -- stored as Url, redacted from every error";
  ]

(* ---- code_mode_host_tests.rs inventory (5 tests) ---- *)

let code_mode_host_tests =
  [
    "grpc_host_accepts_local_and_secure_endpoints";
    "grpc_host_rejects_credentials_without_disclosing_them";
    "code_mode_host_rejects_invalid_endpoints";
    "omitted_host_selects_local_transport";
    "explicit_grpc_host_selects_remote_transport";
  ]

(* Exact input tables.  Credential-bearing inputs are
   upstream synthetic test fixtures; they stay in code
   and are never echoed in reports beyond this table. *)
let code_mode_accept_endpoints =
  [ "http://127.0.0.1:8765"; "https://example.test" ]

let code_mode_credential_endpoints =
  [
    "http://alice:secret@example.test";
    "https://alice:secret@example.test";
    "https://alice@example.test";
    "https://:secret@example.test";
  ]

let code_mode_reject_endpoints =
  [
    "ftp://127.0.0.1:8765";
    "ws://";
    "ws://127.0.0.1:8765";
    "wss://example.test/code-mode";
    "ws://alice:secret@example.test/code-mode";
    "wss://alice:secret@example.test/code-mode";
    "wss://example.test/code-mode#fragment";
    "http://";
    "not a host endpoint";
    "https://example.test/code-mode#fragment";
    "https://example.test/code-mode";
    "http://example.test/?token=secret";
  ]

(* Note the reject table pins check order: ws/wss with
   credentials or fragment still fail (scheme arm), and
   the query arm fires only after credentials pass. *)

(* ---- plugin_mcp_launch.rs restated (140 lines) ---- *)

let plugin_launch_module_doc =
  "Parses the host's process-local launch settings for stdio MCP \
   servers. Validates server names, plugin IDs, and absolute paths \
   before passing the settings to Core. These overrides are never \
   written to shared config."

(* Args table: all hide = true, num_args = 3,
   repeatable Vec<OsString>; value_names verbatim.
   The env flag doc carries the non-secret warning. *)
let plugin_launch_args_table =
  [
    ( "plugin_cwds",
      "--plugin-mcp-launch-cwd",
      [ "PLUGIN_ID"; "SERVER"; "DIRECTORY" ],
      "" );
    ( "plugin_commands",
      "--plugin-mcp-launch-command",
      [ "PLUGIN_ID"; "SERVER"; "EXECUTABLE" ],
      "" );
    ( "plugin_envs",
      "--plugin-mcp-launch-env",
      [ "PLUGIN_ID"; "SERVER"; "NON_SECRET_ENV_JSON" ],
      "Only pass non-secret metadata such as paths and build \
       identifiers here. Process arguments are visible to other \
       processes. Use the server's authentication or inherited \
       env_vars for credentials." );
    ( "configured_entries",
      "--mcp-launch-cwd",
      [ "SERVER"; "EXECUTABLE"; "DIRECTORY" ],
      "" );
  ]

(* into_settings order and per-field overwrite policy:
   cwds, then commands, then envs, then configured.
   as_chunks::<3>().0 silently drops a trailing partial
   chunk (clap num_args=3 makes it unreachable from
   argv).  Duplicate cwd overwrites (plain assignment);
   duplicate command/env is InvalidInput with the
   Debug-quoted ids; configured insert overwrites.
   All errors are io::ErrorKind::InvalidInput except
   AbsolutePathBuf checked-path errors, which propagate
   their own io error. *)
let plugin_launch_into_settings_plan =
  [
    "settings = McpLaunchSettings::default()";
    "for [plugin_id, server, directory] in plugin_cwds chunks: launch = plugin_launch_mut; launch.cwd = Some(AbsolutePathBuf::from_absolute_path_checked(directory)?) -- duplicate overwrites";
    "for [plugin_id, server, executable] in plugin_commands: if launch.executable.is_some() -> InvalidInput duplicate --plugin-mcp-launch-command for {plugin_id:?} and {server:?}; launch.executable = Some(parse_executable(executable)?)";
    "for [plugin_id, server, env] in plugin_envs: if launch.env.is_some() -> InvalidInput duplicate --plugin-mcp-launch-env for {plugin_id:?} and {server:?}; launch.env = Some(parse_launch_env(env)?)";
    "for [server, executable, directory] in configured_entries: server_name, parse_executable, checked cwd; settings.configured.insert(server, (executable, cwd)) -- duplicate overwrites";
    "Ok(settings)";
  ]

(* Helper wordings, verbatim. *)
let plugin_launch_wordings =
  [
    ("server_name", "server name must be nonempty UTF-8");
    ("plugin_launch_mut plugin id", "plugin ID must be UTF-8");
    ("parse_launch_env utf8", "launch environment must be UTF-8");
    ("parse_launch_env invalid", "invalid launch environment");
    ("parse_executable utf8", "executable must be UTF-8");
  ]

(* parse_launch_env validation, upstream order: UTF-8,
   serde HashMap<String,String> (non-string values are
   serde errors, InvalidInput), then any key empty /
   containing '=' or NUL, any value containing NUL, or
   -- windows only -- a case-insensitively duplicate key
   (to_uppercase insert) is "invalid launch
   environment".  The windows arm is cfg!(windows) at
   runtime-check position: on Linux duplicate-case keys
   are accepted.  Iteration is HashMap order, so which
   offending pair trips first is unspecified; the error
   is the same. *)
let plugin_launch_env_key_valid ~windows seen_upper key value =
  if
    key = "" || String.contains key '=' || String.contains key '\000'
    || String.contains value '\000'
  then Error "invalid launch environment"
  else if windows && List.mem (String.uppercase_ascii key) seen_upper then
    Error "invalid launch environment"
  else Ok (String.uppercase_ascii key :: seen_upper)

(* plugin_launch_mut: plugin id UTF-8, PluginId::parse
   (error passthrough as InvalidInput), server_name;
   entry().or_default() two levels (plugin, server).
   parse_executable: UTF-8, then checked absolute path,
   returns the original string slice. *)
let plugin_launch_helper_plan =
  [
    "server_name: to_str + nonempty else InvalidInput \"server name must be nonempty UTF-8\"";
    "plugin_launch_mut: plugin id UTF-8 else \"plugin ID must be UTF-8\"; PluginId::parse err -> InvalidInput(err); server_name; plugins.entry(plugin).or_default().entry(server).or_default()";
    "parse_executable: UTF-8 else \"executable must be UTF-8\"; AbsolutePathBuf::from_absolute_path_checked; Ok(original slice)";
    "parse_launch_env: UTF-8 else \"launch environment must be UTF-8\"; serde HashMap<String,String> else InvalidInput(serde err); key/value/windows-casefold validation else \"invalid launch environment\"";
  ]

(* Cross-check against the in-library body: the round-21
   plan above is the same order codex_cli_subcommand_logic
   implements; expose it so the integrator wires one
   body, not two. *)
let plugin_launch_settings = Logic.plugin_mcp_launch_settings

(* ---- plugin_mcp_launch_tests.rs inventory (3 tests) ---- *)

let plugin_launch_tests =
  [
    "plugin_launch_flags_compose_per_server";
    "rejects_repeated_overrides_of_the_same_field";
    "rejects_invalid_plugin_launch_inputs";
  ]

(* Compose test shape: env+command+cwd for server
   "both", env-only "env", command-only "cmd", plugin
   sample@test, env {"BUILD":"my app"}; flag order in
   argv is env, command, cwd, env, command -- proving
   into_settings regroups by field, not argv order. *)
let plugin_launch_compose_shape =
  [
    ("--plugin-mcp-launch-env", "sample@test", "both", "{\"BUILD\":\"my app\"}");
    ("--plugin-mcp-launch-command", "sample@test", "cmd", "<cwd>/helper");
    ("--plugin-mcp-launch-cwd", "sample@test", "both", "<cwd>");
    ("--plugin-mcp-launch-env", "sample@test", "env", "{\"BUILD\":\"my app\"}");
    ("--plugin-mcp-launch-command", "sample@test", "both", "<cwd>/helper");
  ]

(* Invalid-input table: (flag, value, windows_only).
   All assert ErrorKind::InvalidInput. *)
let plugin_launch_invalid_inputs =
  [
    ("--plugin-mcp-launch-command", "relative", false);
    ("--plugin-mcp-launch-env", "{\"KEY\":42}", false);
    ("--plugin-mcp-launch-env", "{\"INVALID=KEY\":\"value\"}", false);
    ("--plugin-mcp-launch-env", "{\"PATH\":\"one\",\"Path\":\"two\"}", true);
    ( "--plugin-mcp-launch-env",
      "{\"ÄPP\":\"one\",\"äpp\":\"two\"}",
      true );
    ("--plugin-mcp-launch-env", "{\"KEY\":\"invalid\\u0000value\"}", false);
  ]

(* ---- file inventory for the round-21 scope ---- *)

let flattened_file_inventory =
  [
    ("tui/src/cli.rs", 175, "src");
    ("app-server/src/startup_config.rs", 313, "src");
    ("app-server/src/startup_config/oauth.rs", 261, "src");
    ("app-server/src/startup_config/oauth_tests.rs", 98, "test");
    ("app-server/src/code_mode_host.rs", 83, "src");
    ("app-server/src/code_mode_host_tests.rs", 74, "test");
    ("app-server/src/plugin_mcp_launch.rs", 140, "src");
    ("app-server/src/plugin_mcp_launch_tests.rs", 97, "test");
  ]

let flattened_upstream_lines =
  List.fold_left (fun acc (_, n, _) -> acc + n) 0 flattened_file_inventory

let flattened_test_count =
  List.length code_mode_host_tests + List.length plugin_launch_tests + 1
(* +1 oauth test, inventoried in codex_cli_startup_config *)

let host_launch21_goldens_check () =
  [
    ("8 files inventoried", List.length flattened_file_inventory = 8);
    ("1241 upstream lines", flattened_upstream_lines = 1241);
    ("9 tests inventoried", flattened_test_count = 9);
    ( "omitted host is local",
      code_mode_transport_of_args None = Code_mode_local );
    ( "explicit host is grpc",
      code_mode_transport_of_args (Some "https://example.test")
      = Code_mode_grpc "https://example.test" );
    ( "accept endpoints parse",
      List.for_all
        (fun u -> Result.is_ok (code_mode_parse_host_url u))
        code_mode_accept_endpoints );
    ( "credential endpoints rejected without disclosure",
      List.for_all
        (fun u ->
          match code_mode_parse_host_url u with
          | Ok _ -> false
          | Error e ->
              e = "gRPC code-mode host URL must not contain credentials")
        code_mode_credential_endpoints );
    ( "reject endpoints all fail",
      List.for_all
        (fun u -> Result.is_error (code_mode_parse_host_url u))
        code_mode_reject_endpoints );
    ( "windows casefold duplicate rejected",
      match
        plugin_launch_env_key_valid ~windows:true [ "PATH" ] "Path" "two"
      with
      | Error _ -> true
      | Ok _ -> false );
    ( "linux casefold duplicate accepted",
      Result.is_ok
        (plugin_launch_env_key_valid ~windows:false [ "PATH" ] "Path" "two")
    );
    ("4 launch args", List.length plugin_launch_args_table = 4);
    ("5 wordings pinned", List.length plugin_launch_wordings = 5);
  ]
