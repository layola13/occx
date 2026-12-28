(* Cli completeness deepening round 30: live-test
   helper-body environment + configuration surface
   (2026-12-25; upstream 52baeae).

   Remaining untranscribed cli surface was 0; rounds
   15/16 transcribed the environment and
   configuration surfaces of the 424 live case bodies
   (373 + 607 entries) and rounds 20/22/24/26-29 the
   helper definitions, imports, attributes and
   helper-body async/time, filesystem, JSON and
   network surfaces, but no round extracted the
   environment and configuration the 141 helper fns
   themselves install -- the codex_command builders
   that strip credentials, the daemon/worktree
   scenario builders that assemble an env map and
   seed config.toml, and the doctor fixture that
   plants a PATH of decoy helpers.  This module
   transcribes that combined surface 1:1 per helper,
   in body order, over all 67 live-test .rs files
   (string/comment/raw-string aware, nested fn
   bodies excluded from their parent; the fn census
   reconciles exactly 565 = 424 cases + 141
   helpers, the (file, name, line) row set equals
   the round-20 Helper_fn set and the round-29 rows
   exactly with async agreement, and the same
   extractor over case bodies reproduces rounds
   15/16 entry for entry except the漏登记 below):
   318 entries in 54 helpers, the other 87 setting
   no environment or configuration in-body;
   environment kinds hold 149, configuration kinds
   169.  Sync-led, unlike the network surface: 32
   of 86 sync helpers carry entries against 22 of
   55 async.  Domains: integration 247 entries in
   39 helpers, doctor 49/5, exec 15/6, support 7/4;
   39 files define helpers, 30 carry entries; max
   61 in worktree_start_and_fork, then 55 in
   daemon_startup -- the two scenario builders hold
   116 of the 318.  The bool is the literal-key
   flag for env set/remove and map insert/remove,
   literal-tuple for env overrides, std::-qualified
   for process reads, option_env! for macros, long
   --config form for overrides, enable for feature
   toggles, array-of-tables for TOML sections,
   quoted key for TOML keys and write context for
   config paths; it is always false for bulk envs,
   env_clear and builder methods.  Keys, sections
   and feature names are transcribed verbatim;
   values never are, only their form, so no fixture
   credential wording enters.

   - Command_env_set 71 in 36 helpers, 68 literal
     keys (26 distinct) and 3 const: keys in the
     login workload-identity builder.  Value forms:
     literal 27, ident 24, path 19, uri 1, no
     format/home_path/cwd_path.  CODEX_HOME leads
     (ident 18 + path 15 = 33, the codex_command
     idiom), then the NO_PROXY/no_proxy literal
     pair 6 each, together in all 6 helpers, and
     HOME:path 3.  Command_env_remove 34 in 9
     helpers (29 literal, 3 const:, dynamic:name
     and dynamic:key loop removals): the credential
     trio CODEX_ACCESS_TOKEN 5, OPENAI_API_KEY 5,
     CODEX_API_KEY 4, together in 4 helpers, then
     the workload-identity trio 3 each.  9 helpers
     both set and remove.
   - Env_map_insert 20 and Env_map_remove 7, both
     in the same 2 helpers (daemon_startup,
     worktree_start_and_fork) -- the env-map
     assembly rounds 15/16 never needed, because
     case bodies set the command directly.  Every
     insert key is literal (TERM:literal 2, forms
     literal 13, ident 4, path 3); removals are 5
     literal (the OSC7577/PROGRAM_RESUME token
     pair and the AWS credential trio) plus 2
     dynamic:key loop removals over the inherited
     map.  Command_envs 6 in 4 helpers (envs:&env
     4, envs:command.env 1, envs:get_envs 1) and
     Env_clear 4 in 2, every clear paired with an
     envs(&env) forward in the same helper -- the
     env_clear/envs(&env) pair round 15 found
     helper-only.  Env_overrides 1, the dynamic
     env_overrides variable remote_exec forwards;
     no literal override tuple in helpers.
   - Process_env_read 5 in 4 helpers, all std::env::
     qualified: vars 2 (the two env-map builders
     inheriting the process environment),
     split_paths 1 and var_os:PATH 1 (the doctor
     PATH probe), var:const:IN_SANDBOX_ENV_VAR 1
     (the sandbox re-exec gate).  Env_macro 1,
     env!:CARGO_PKG_VERSION; no option_env!.
     Zero census in helper bodies: set_var,
     remove_var, vars_os, env::home_dir.
   - Override_arg 8 in 3 helpers, 1 long --config
     form and no inline --config=; log_dir:bare 2,
     forms bool 3, bare 2, table 2, string 1.
     Excluded and counted: 3 -c literals whose next
     argument is not key=value (a dynamic
     chatgpt_base_url override and 2 shell -c).
     Feature_toggle_arg 7 in 2 helpers (enable 4,
     all worktrees; disable 3, daemon_auto_start /
     auth_elicitation / api_key_model_discovery);
     every toggle helper also passes an override.
     Profile_arg zero -- profiles are case-only.
   - Toml_section 25 in 13 helpers from 27
     TOML-shaped literals (a section header or at
     least two key=value lines), 14 distinct, no
     array-of-tables: [projects.{}] 5, [features]
     4, [model_providers.local] 3, the permissions
     filesystem/network pair 2 each, and the
     named-capture sections
     [mcp_servers.{MANAGED_SERVER_NAME}] (+ .oauth)
     and [plugins."{plugin_key}"] round 16's
     extractor could not see.  Toml_key 100 in 18
     helpers (44 distinct keys, 2 quoted, both the
     "/" filesystem root): cli_auth_credentials_
     store:string 10, chatgpt_base_url:string 6,
     analytics.enabled:bool 5; forms string 66,
     bool 28, array 4, table 1, dynamic 1, no
     number.  Inline-table inner keys are not
     separate entries.  12 helpers both seed a
     section and keys; 3 both override and seed.
   - Config_path 28 in 18 helpers: config.toml 19,
     .codex/config.toml 8, managed_config.toml 1,
     no requirements.toml; 24 in write context
     (fs::write before the path in the same
     statement), 4 read or bound first.  12 helpers
     both name a config path and seed TOML keys, 7
     both set environment and seed keys.
     Builder_config 1, the support with_root_config
     in remote_exec start.  Zero census in helper
     bodies: with_config, write_config,
     with_approval_policy, with_extra_config,
     with_provider_config, with_model.
   - Outside the taxonomy, counted here:
     std::env::consts::* 4, current_exe 2, args 1
     and join_paths 1 in helper bodies (probes, not
     variable reads); 6 single-key=value literals
     below the TOML-shaped threshold (2 of them
     config.toml writes: cli_auth_credentials_store
     and model_provider; the rest auth/config
     fragments); 4 .join(CONFIG_TOML_FILE) const
     config paths; 4 snapshot-placeholder section
     literals ([AUTHORIZATION_URL] 2, [WORKSPACE],
     [CODEX_HOME]) excluded like round 16's
     [PID]/[HOME]/[thread-id]; and 14 file-level
     TOML entries in 3 const templates outside any
     fn (sandbox_cloud_config 7, exec_mcp_shutdown
     4, login 3), which no fn row can hold.

   Recheck of rounds 15/16 against this extractor
   (registered, rounds 15/16 not rewritten): round
   15's 373 entries reproduce exactly except 8
   env-map operations outside its taxonomy --
   Env_map_insert 7 and Env_map_remove 1 in 2
   cases (interactive_tmux_startup_does_not_execute_
   workspace_helpers, sandbox_blocks_terminal_input_
   injection), the case-body analogue of the helper
   env-map kinds above.  Round 16's 607 entries
   reproduce exactly except 8 entries in 5 cases
   its section pattern missed because the section
   carries a named format capture --
   [projects.{project_key}] + trust_level twice,
   [projects.{workspace_key}],
   [mcp_servers."{name}"] and
   [plugins."{PLUGIN_KEY}"] + enabled -- where a
   section-plus-one-key literal fell below its
   TOML-shaped threshold whole.  Its 9 excluded
   non-configuration literals (2 execpolicy
   prefix_rule bodies, git-credential input, env
   assignments, a python script, [PID]/[HOME] x2/
   [thread-id] placeholders) stay excluded here.
   No production deviation found this round.
   Goldens cross-check the row set against the
   round-20 Helper_fn registry and the round-29
   rows (exact set equality on file/name/line,
   async agreement), pin every aggregate and
   per-domain split, the credential-trio and
   NO_PROXY pairings, cross-kind overlaps and
   detail shapes.  Nothing here sets an environment
   variable or writes a config file; live replay of
   the 424 stays with the differential loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (helper environment/configuration data is
   upstream semantics copied 1:1; values
   deliberately not copied, only keys, sections and
   value forms). *)

type helper_env_config_kind =
  | Command_env_set
  | Command_env_remove
  | Env_map_insert
  | Env_map_remove
  | Env_overrides
  | Command_envs
  | Env_clear
  | Process_env_read
  | Env_macro
  | Override_arg
  | Feature_toggle_arg
  | Profile_arg
  | Toml_section
  | Toml_key
  | Config_path
  | Builder_config

type helper_env_config_domain =
  | Doctor_helper
  | Integration_helper
  | Exec_helper
  | Support_helper

type live_helper_env_config_case = {
  hec_file : string;
  hec_name : string;
  hec_line : int;
  hec_async : bool;
  hec_entries : (helper_env_config_kind * bool * string) list;
      (* kind, literal-key / qualified / long-form /
         enable / array-of-tables / quoted-key /
         write-context flag, detail (key:value-form /
         key / section / path / method), in body
         order *)
}

let hec file name line async_ entries =
  {
    hec_file = file;
    hec_name = name;
    hec_line = line;
    hec_async = async_;
    hec_entries = entries;
  }

let support_files =
  [
    "cli/tests/app_server_daemon/support.rs";
    "cli/tests/common/remote_exec.rs";
    "exec/tests/all.rs";
    "exec/tests/suite/mod.rs";
  ]

let domain_of_file file =
  if List.mem file support_files then Support_helper
  else if
    file = "cli/tests/doctor_enterprise_network.rs"
    || file = "cli/tests/doctor_path_safety.rs"
  then Doctor_helper
  else if String.length file >= 5 && String.sub file 0 5 = "exec/"
  then Exec_helper
  else Integration_helper

let live_helper_env_config_cases =
  [

    (* cli/tests/app_server.rs *)
    hec "cli/tests/app_server.rs" "codex_command" 14 false
      [(Command_env_set, true, "CODEX_HOME:ident"); (Command_env_remove,
       true, "CODEX_ACCESS_TOKEN"); (Command_env_remove, true,
       "CODEX_API_KEY"); (Command_env_remove, true, "OPENAI_API_KEY");
       (Command_env_remove, true, "OPENAI_FEDERATION_RULE_ID");
       (Command_env_remove, true, "OPENAI_IDENTITY_TOKEN_FILE");
       (Command_env_remove, true, "OPENAI_WORKLOAD_IDENTITY_CONTEXT")];

    (* cli/tests/app_server_daemon/package.rs *)
    hec "cli/tests/app_server_daemon/package.rs" "packaged_daemon_launch" 21 false
      [(Env_macro, false, "env!:CARGO_PKG_VERSION")];

    (* cli/tests/app_server_daemon/support.rs *)
    hec "cli/tests/app_server_daemon/support.rs" "new" 24 false
      [(Command_env_set, true, "CODEX_HOME:path")];
    hec "cli/tests/app_server_daemon/support.rs" "command" 75 false
      [(Command_env_set, true, "CODEX_HOME:path")];
    hec "cli/tests/app_server_daemon/support.rs" "lifecycle" 81 false [];
    hec "cli/tests/app_server_daemon/support.rs" "pid" 94 false [];
    hec "cli/tests/app_server_daemon/support.rs" "drop" 104 false [];
    hec "cli/tests/app_server_daemon/support.rs" "signal" 116 false [];
    hec "cli/tests/app_server_daemon/support.rs" "wait_for_exit" 126 false [];

    (* cli/tests/app_server_daemon_windows.rs *)
    hec "cli/tests/app_server_daemon_windows.rs" "drop" 56 false [];

    (* cli/tests/cloud_config.rs *)
    hec "cli/tests/cloud_config.rs" "for_backend" 59 true
      [(Toml_key, false, "cli_auth_credentials_store:string"); (Toml_key,
       false, "chatgpt_base_url:string"); (Config_path, true,
       "config.toml")];
    hec "cli/tests/cloud_config.rs" "new" 105 true
      [(Toml_key, false, "mcp_oauth_credentials_store:string");
       (Toml_section, false, "[mcp_servers.{MANAGED_SERVER_NAME}]");
       (Toml_key, false, "url:string"); (Toml_key, false, "auth:string");
       (Toml_key, false, "scopes:array"); (Toml_section, false,
       "[mcp_servers.{MANAGED_SERVER_NAME}.oauth]"); (Toml_key, false,
       "client_id:string"); (Toml_section, false,
       "[marketplaces.managed]"); (Toml_key, false, "source_type:string");
       (Toml_key, false, "source:string")];
    hec "cli/tests/cloud_config.rs" "command" 142 false
      [(Command_env_set, true, "CODEX_HOME:path"); (Command_env_set, true,
       "NO_PROXY:literal"); (Command_env_set, true, "no_proxy:literal");
       (Command_env_remove, true, "CODEX_ACCESS_TOKEN");
       (Command_env_remove, true, "CODEX_API_KEY"); (Command_env_remove,
       true, "OPENAI_API_KEY"); (Command_env_remove, true,
       "OPENAI_FEDERATION_RULE_ID"); (Command_env_remove, true,
       "OPENAI_IDENTITY_TOKEN_FILE"); (Command_env_remove, true,
       "OPENAI_WORKLOAD_IDENTITY_CONTEXT")];
    hec "cli/tests/cloud_config.rs" "output" 160 true [];
    hec "cli/tests/cloud_config.rs" "assert_user_config_unchanged" 173 false
      [(Config_path, false, "config.toml")];
    hec "cli/tests/cloud_config.rs" "mock_startup_bundle" 475 true [];
    hec "cli/tests/cloud_config.rs" "successful_json" 535 true [];
    hec "cli/tests/cloud_config.rs" "check_registration" 764 true
      [(Config_path, true, "config.toml"); (Command_env_set, true,
       "CODEX_API_KEY:literal")];

    (* cli/tests/common/remote_exec.rs *)
    hec "cli/tests/common/remote_exec.rs" "start" 38 true
      [(Builder_config, false, "with_root_config"); (Toml_key, false,
       "features.plugins:bool"); (Toml_key, false,
       "analytics.enabled:bool"); (Env_overrides, false,
       "dynamic:env_overrides")];
    hec "cli/tests/common/remote_exec.rs" "caller_command" 109 false
      [(Command_env_set, true, "CODEX_HOME:path")];

    (* cli/tests/daemon_startup.rs *)
    hec "cli/tests/daemon_startup.rs" "check_terminal_resume_procfs" 16 false [];
    hec "cli/tests/daemon_startup.rs" "daemon_startup" 241 true
      [(Command_env_set, true, "CODEX_HOME:path"); (Config_path, true,
       ".codex/config.toml"); (Config_path, true, "config.toml");
       (Toml_key, false, "cli_auth_credentials_store:string"); (Toml_key,
       false, "suppress_unstable_features_warning:bool"); (Toml_key, false,
       "analytics.enabled:bool"); (Toml_key, false,
       "windows.sandbox:string"); (Toml_key, false,
       "tui.disable_paste_burst:bool"); (Toml_section, false,
       "[projects.{}]"); (Toml_key, false, "tui.status_line:array");
       (Toml_key, false, "model_providers.local.name:string"); (Toml_key,
       false, "model_providers.local.base_url:string"); (Toml_key, false,
       "model_providers.local.requires_openai_auth:bool"); (Toml_key,
       false, "tui.status_line:array"); (Toml_key, false,
       "features.daemon_auto_start:bool"); (Toml_key, false,
       "otel.metrics_exporter:string"); (Toml_key, false,
       "check_for_update_on_startup:bool"); (Toml_key, false,
       "web_search:string"); (Toml_key, false, "model_provider:string");
       (Toml_key, false, "model_providers.local:table"); (Toml_key, false,
       "default_permissions:string"); (Toml_key, false,
       "tui.status_line:array"); (Toml_key, false,
       "features.gcp_setup_wizard:bool"); (Toml_key, false,
       "features.gateway_setup_wizard:bool"); (Process_env_read, true,
       "vars"); (Env_map_remove, false, "dynamic:key"); (Env_map_insert,
       true, "HOME:path"); (Env_map_insert, true, "CODEX_HOME:path");
       (Env_map_insert, true, "CODEX_SQLITE_HOME:path"); (Env_map_insert,
       true, "TERM:literal"); (Env_map_remove, true, "OSC7577_TOKEN");
       (Env_map_remove, true, "PROGRAM_RESUME_TOKEN"); (Env_map_insert,
       true, "OSC7577_TOKEN:ident"); (Env_map_insert, true,
       "PROGRAM_RESUME_TOKEN:ident"); (Env_map_insert, true,
       "OSC7577_TOKEN_CONTROL:literal"); (Env_map_insert, true,
       "AWS_CONFIG_FILE:literal"); (Env_map_insert, true,
       "AWS_SHARED_CREDENTIALS_FILE:literal"); (Env_map_remove, true,
       "AWS_ACCESS_KEY_ID"); (Env_map_remove, true,
       "AWS_SECRET_ACCESS_KEY"); (Env_map_insert, true,
       "AWS_REGION:literal"); (Env_map_insert, true,
       "AWS_BEARER_TOKEN_BEDROCK:literal"); (Env_clear, false,
       "env_clear"); (Command_envs, false, "envs:&env"); (Override_arg,
       false, "log_dir:bare"); (Override_arg, true, "log_dir:bare");
       (Feature_toggle_arg, false, "daemon_auto_start");
       (Feature_toggle_arg, false, "auth_elicitation");
       (Feature_toggle_arg, false, "api_key_model_discovery");
       (Env_map_remove, true, "AWS_BEARER_TOKEN_BEDROCK"); (Env_map_insert,
       true, "CODEX_TEST_RESTRICTIVE_DAEMON_START:literal"); (Env_clear,
       false, "env_clear"); (Command_envs, false, "envs:&env");
       (Config_path, false, "config.toml"); (Env_clear, false,
       "env_clear"); (Command_envs, false, "envs:&env")];

    (* cli/tests/debug_clear_memories.rs *)
    hec "cli/tests/debug_clear_memories.rs" "codex_command" 9 false
      [(Command_env_set, true, "CODEX_HOME:ident")];

    (* cli/tests/debug_models.rs *)
    hec "cli/tests/debug_models.rs" "codex_command" 6 false
      [(Command_env_set, true, "CODEX_HOME:ident")];

    (* cli/tests/doctor_enterprise_network.rs *)
    hec "cli/tests/doctor_enterprise_network.rs" "local_provider" 24 true
      [(Config_path, true, "config.toml"); (Toml_key, false,
       "cli_auth_credentials_store:string"); (Toml_key, false,
       "check_for_update_on_startup:bool"); (Toml_key, false,
       "model_provider:string"); (Toml_section, false,
       "[model_providers.local]"); (Toml_key, false, "name:string");
       (Toml_key, false, "base_url:string"); (Toml_key, false,
       "wire_api:string")];
    hec "cli/tests/doctor_enterprise_network.rs" "local_command" 46 false
      [(Command_env_set, true, "CODEX_HOME:path"); (Command_env_set, true,
       "NO_PROXY:literal"); (Command_env_set, true, "no_proxy:literal");
       (Command_env_remove, false, "dynamic:name")];
    hec "cli/tests/doctor_enterprise_network.rs" "doctor_report" 454 false
      [(Command_env_set, true, "CODEX_HOME:ident")];

    (* cli/tests/doctor_path_safety.rs *)
    hec "cli/tests/doctor_path_safety.rs" "new" 36 false
      [(Command_env_set, true, "CODEX_HOME:ident"); (Config_path, true,
       "config.toml"); (Toml_key, false,
       "cli_auth_credentials_store:string"); (Toml_key, false,
       "check_for_update_on_startup:bool"); (Toml_key, false,
       "model_provider:string"); (Toml_section, false, "[analytics]");
       (Toml_key, false, "enabled:bool"); (Toml_section, false,
       "[model_providers.local]"); (Toml_key, false, "name:string");
       (Toml_key, false, "base_url:string"); (Toml_key, false,
       "wire_api:string"); (Process_env_read, true, "split_paths");
       (Process_env_read, true, "var_os:PATH")];
    hec "cli/tests/doctor_path_safety.rs" "command" 118 false
      [(Command_env_set, true, "CODEX_HOME:ident"); (Command_env_set, true,
       "HOME:path"); (Command_env_set, true, "PATH:ident");
       (Command_env_set, true, "CODEX_TEST_HELPER_MARKER:ident");
       (Command_env_set, true, "CODEX_MANAGED_BY_NPM:literal");
       (Command_env_set, true, "CODEX_MANAGED_PACKAGE_ROOT:ident");
       (Command_env_set, true,
       "CODEX_APP_SERVER_MANAGED_CONFIG_PATH:ident"); (Config_path, false,
       "managed_config.toml"); (Command_env_set, true,
       "HTTPS_PROXY:literal"); (Command_env_set, true,
       "HTTP_PROXY:literal"); (Command_env_set, true, "ALL_PROXY:literal");
       (Command_env_set, true, "https_proxy:literal"); (Command_env_set,
       true, "http_proxy:literal"); (Command_env_set, true,
       "all_proxy:literal"); (Command_env_set, true, "NO_PROXY:literal");
       (Command_env_set, true, "no_proxy:literal"); (Command_env_remove,
       true, "TMUX"); (Command_env_remove, true, "TMUX_PANE");
       (Command_env_remove, true, "ZELLIJ_VERSION"); (Command_env_remove,
       true, "ZELLIJ_SESSION_NAME"); (Command_env_remove, true,
       "TERM_PROGRAM"); (Command_env_set, true, "TERM:literal");
       (Command_env_set, true, "ZELLIJ:literal")];

    (* cli/tests/exec_server.rs *)
    hec "cli/tests/exec_server.rs" "codex_command" 64 false
      [(Command_env_set, true, "CODEX_HOME:ident")];
    hec "cli/tests/exec_server.rs" "assert_pat_registry_reload" 219 true
      [(Config_path, true, "config.toml"); (Toml_key, false,
       "cli_auth_credentials_store:string"); (Toml_key, false,
       "chatgpt_base_url:string"); (Command_env_set, true,
       "CODEX_HOME:path"); (Command_env_remove, true,
       "CODEX_ACCESS_TOKEN"); (Command_env_set, true,
       "CODEX_AUTHAPI_BASE_URL:uri"); (Command_env_remove, true,
       "CODEX_API_KEY"); (Command_env_remove, true, "OPENAI_API_KEY");
       (Command_env_set, true, "NO_PROXY:literal"); (Command_env_set, true,
       "no_proxy:literal")];
    hec "cli/tests/exec_server.rs" "accept_parent_lifetime_websocket" 1041 true [];
    hec "cli/tests/exec_server.rs" "registered_parent_lifetime_executor_public_key" 1054 true [];
    hec "cli/tests/exec_server.rs" "proxy_parent_lifetime_relay" 1069 true [];
    hec "cli/tests/exec_server.rs" "send_json_line" 1241 true [];
    hec "cli/tests/exec_server.rs" "wait_for_response" 1300 true [];
    hec "cli/tests/exec_server.rs" "assert_metric_point" 1320 false [];

    (* cli/tests/features.rs *)
    hec "cli/tests/features.rs" "codex_command" 22 false
      [(Command_env_set, true, "CODEX_HOME:ident")];

    (* cli/tests/login.rs *)
    hec "cli/tests/login.rs" "codex_command" 33 false
      [(Command_env_set, true, "CODEX_HOME:ident")];
    hec "cli/tests/login.rs" "workload_identity_command" 39 false
      [(Command_env_remove, false, "const:CODEX_ACCESS_TOKEN_ENV_VAR");
       (Command_env_remove, false, "const:OPENAI_SPIFFE_AUDIENCE_ENV_VAR");
       (Command_env_remove, false, "const:OPENAI_SPIFFE_ID_ENV_VAR");
       (Command_env_set, false,
       "const:OPENAI_IDENTITY_TOKEN_SOURCE_ENV_VAR:literal");
       (Command_env_set, false,
       "const:OPENAI_IDENTITY_TOKEN_FILE_ENV_VAR:ident"); (Command_env_set,
       false, "const:OPENAI_FEDERATION_RULE_ID_ENV_VAR:literal")];
    hec "cli/tests/login.rs" "write_file_auth_config" 51 false
      [(Config_path, true, "config.toml")];
    hec "cli/tests/login.rs" "read_auth_json" 59 false [];

    (* cli/tests/marketplace_add.rs *)
    hec "cli/tests/marketplace_add.rs" "codex_command" 11 false
      [(Command_env_set, true, "CODEX_HOME:ident")];
    hec "cli/tests/marketplace_add.rs" "write_marketplace_source" 17 false [];

    (* cli/tests/marketplace_remove.rs *)
    hec "cli/tests/marketplace_remove.rs" "codex_command" 12 false
      [(Command_env_set, true, "CODEX_HOME:ident")];
    hec "cli/tests/marketplace_remove.rs" "configured_marketplace_update" 18 false [];
    hec "cli/tests/marketplace_remove.rs" "write_installed_marketplace" 27 false [];

    (* cli/tests/marketplace_upgrade.rs *)
    hec "cli/tests/marketplace_upgrade.rs" "codex_command" 10 false
      [(Command_env_set, true, "CODEX_HOME:ident")];

    (* cli/tests/mcp_add_remove.rs *)
    hec "cli/tests/mcp_add_remove.rs" "codex_command" 17 false
      [(Command_env_set, true, "CODEX_HOME:ident")];

    (* cli/tests/mcp_list.rs *)
    hec "cli/tests/mcp_list.rs" "codex_command" 32 false
      [(Command_env_set, true, "CODEX_HOME:ident")];
    hec "cli/tests/mcp_list.rs" "configure_http_oauth_server" 38 true [];

    (* cli/tests/mcp_login.rs *)
    hec "cli/tests/mcp_login.rs" "new" 41 true [];
    hec "cli/tests/mcp_login.rs" "with_scopes" 45 true
      [(Config_path, true, "config.toml"); (Toml_key, false,
       "mcp_oauth_credentials_store:string"); (Toml_section, false,
       "[mcp_servers.manual]"); (Toml_key, false, "url:string");
       (Toml_section, false, "[mcp_servers.manual.oauth]"); (Toml_key,
       false, "client_id:string")];
    hec "cli/tests/mcp_login.rs" "mount_oauth" 75 true [];
    hec "cli/tests/mcp_login.rs" "mount_resource_metadata" 112 true [];
    hec "cli/tests/mcp_login.rs" "start" 136 true
      [(Command_env_set, true, "CODEX_HOME:path"); (Command_env_set, true,
       "NO_PROXY:literal"); (Command_env_set, true, "no_proxy:literal")];
    hec "cli/tests/mcp_login.rs" "read_authorization_url" 173 true [];
    hec "cli/tests/mcp_login.rs" "callback" 201 false [];
    hec "cli/tests/mcp_login.rs" "finish" 212 true [];
    hec "cli/tests/mcp_login.rs" "assert_no_browser_exchanges_pasted_callback_and_saves_credentials" 332 true [];

    (* cli/tests/plugin_cli.rs *)
    hec "cli/tests/plugin_cli.rs" "marketplace_list_row" 38 false [];
    hec "cli/tests/plugin_cli.rs" "codex_command" 46 false
      [(Command_env_set, true, "CODEX_HOME:ident"); (Command_env_set, true,
       "HOME:ident")];
    hec "cli/tests/plugin_cli.rs" "codex_command_in" 53 false [];
    hec "cli/tests/plugin_cli.rs" "configured_local_marketplace" 59 false [];
    hec "cli/tests/plugin_cli.rs" "write_plugins_enabled_config" 68 false
      [(Toml_section, false, "[features]"); (Toml_key, false,
       "plugins:bool")];
    hec "cli/tests/plugin_cli.rs" "write_marketplace_source_with_manifest" 78 false [];
    hec "cli/tests/plugin_cli.rs" "write_marketplace_source" 99 false [];
    hec "cli/tests/plugin_cli.rs" "write_marketplace_source_with_explicit_empty_products" 117 false [];
    hec "cli/tests/plugin_cli.rs" "setup_local_marketplace" 138 false [];
    hec "cli/tests/plugin_cli.rs" "setup_unconfigured_local_marketplace" 152 false [];
    hec "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_explicit_empty_products" 160 false [];
    hec "cli/tests/plugin_cli.rs" "setup_configured_marketplace_without_manifest" 174 false [];
    hec "cli/tests/plugin_cli.rs" "setup_configured_marketplace_with_malformed_manifest" 187 false [];
    hec "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_implicit_system_roots" 209 false [];
    hec "cli/tests/plugin_cli.rs" "setup_custom_marketplace_under_implicit_system_root" 244 false [];
    hec "cli/tests/plugin_cli.rs" "remove_installed_plugin_config" 264 false
      [(Toml_section, false, "[plugins.\"{plugin_key}\"]")];
    hec "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_missing_source" 288 false
      [(Toml_section, false, "[features]"); (Toml_key, false,
       "plugins:bool"); (Toml_section, false, "[marketplaces.debug]");
       (Toml_key, false, "source_type:string")];
    hec "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_invalid_name" 302 false
      [(Toml_section, false, "[features]"); (Toml_key, false,
       "plugins:bool"); (Toml_key, false, "source_type:string"); (Toml_key,
       false, "source:string")];
    hec "cli/tests/plugin_cli.rs" "assert_configured_marketplace_snapshot_failure" 317 false [];
    hec "cli/tests/plugin_cli.rs" "assert_marketplace_failure" 332 false [];
    hec "cli/tests/plugin_cli.rs" "assert_plugin_list_succeeds_when_stdout_closes_early" 654 true
      [(Command_env_set, true, "CODEX_HOME:path"); (Command_env_set, true,
       "HOME:path")];
    hec "cli/tests/plugin_cli.rs" "sample_remote_plugin_bundle" 1194 false [];
    hec "cli/tests/plugin_cli.rs" "new" 1222 true
      [(Config_path, true, "config.toml"); (Toml_key, false,
       "cli_auth_credentials_store:string"); (Toml_key, false,
       "chatgpt_base_url:string"); (Toml_section, false, "[features]");
       (Toml_key, false, "plugins:bool"); (Toml_key, false,
       "remote_plugin:bool")];
    hec "cli/tests/plugin_cli.rs" "write_local_curated_marketplace" 1262 false [];
    hec "cli/tests/plugin_cli.rs" "run" 1295 true
      [(Command_env_set, true, "CODEX_HOME:path"); (Command_env_set, true,
       "HOME:path"); (Command_env_remove, true, "OPENAI_API_KEY");
       (Command_env_remove, true, "CODEX_API_KEY"); (Command_env_remove,
       true, "CODEX_ACCESS_TOKEN"); (Command_env_set, true,
       "CODEX_TEST_ALLOW_HTTP_REMOTE_PLUGIN_BUNDLE_DOWNLOADS:literal")];
    hec "cli/tests/plugin_cli.rs" "success" 1309 true [];
    hec "cli/tests/plugin_cli.rs" "expected_remote_installation" 1320 false [];

    (* cli/tests/queue.rs *)
    hec "cli/tests/queue.rs" "socket_test_home" 31 false [];
    hec "cli/tests/queue.rs" "respond_to_queue_request" 40 true [];
    hec "cli/tests/queue.rs" "run_remote_queue_command" 225 true
      [(Config_path, true, "config.toml"); (Command_env_set, true,
       "CODEX_HOME:path"); (Command_env_set, true,
       "CODEX_REMOTE_TOKEN:literal")];
    hec "cli/tests/queue.rs" "wait_for_socket" 273 true [];
    hec "cli/tests/queue.rs" "assert_queue_rejects_daemon_bypass" 991 true
      [(Command_env_remove, false, "dynamic:key"); (Command_env_set, true,
       "CODEX_HOME:path"); (Command_env_set, true,
       "CODEX_SQLITE_HOME:path"); (Command_env_remove, true,
       "CODEX_EXEC_SERVER_URL")];

    (* cli/tests/rollout_trace.rs *)
    hec "cli/tests/rollout_trace.rs" "reduce_with_recording_binary" 333 true
      [(Command_env_set, true, "CODEX_HOME:ident")];

    (* cli/tests/sandbox_cloud_config.rs *)
    hec "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox" 253 true [];
    hec "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox_command" 271 true
      [(Config_path, true, "config.toml"); (Toml_key, false,
       "cli_auth_credentials_store:string"); (Toml_key, false,
       "chatgpt_base_url:string"); (Command_env_set, true,
       "CODEX_HOME:path"); (Command_env_set, true, "NO_PROXY:literal");
       (Command_env_set, true, "no_proxy:literal"); (Command_env_remove,
       true, "CODEX_ACCESS_TOKEN"); (Command_env_remove, true,
       "OPENAI_API_KEY"); (Command_env_remove, true,
       "OPENAI_FEDERATION_RULE_ID"); (Command_env_remove, true,
       "OPENAI_IDENTITY_TOKEN_FILE"); (Command_env_remove, true,
       "OPENAI_WORKLOAD_IDENTITY_CONTEXT"); (Override_arg, false,
       "cli_auth_credentials_store:string")];

    (* cli/tests/sandbox_network_proxy.rs *)
    hec "cli/tests/sandbox_network_proxy.rs" "sandbox_unavailable" 18 false [];

    (* cli/tests/sandbox_tty.rs *)
    hec "cli/tests/sandbox_tty.rs" "run_probe" 93 true [];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hec "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 29 false [];
    hec "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 46 false
      [(Config_path, true, "config.toml"); (Toml_key, false,
       "default_permissions:string"); (Toml_section, false,
       "[permissions.p.filesystem]"); (Toml_key, true, "\"/\":string");
       (Toml_section, false, "[permissions.p.network]"); (Toml_key, false,
       "enabled:bool"); (Command_env_set, true, "CODEX_HOME:path")];
    hec "cli/tests/shared_sandbox_launcher.rs" "spawn_launcher" 95 false
      [(Config_path, true, "config.toml"); (Toml_key, false,
       "default_permissions:string"); (Toml_section, false,
       "[permissions.p.filesystem]"); (Toml_key, true, "\"/\":string");
       (Toml_section, false, "[permissions.p.network]"); (Toml_key, false,
       "enabled:bool"); (Command_env_set, true, "CODEX_HOME:path")];
    hec "cli/tests/shared_sandbox_launcher.rs" "start_launcher" 111 true [];
    hec "cli/tests/shared_sandbox_launcher.rs" "next_event" 120 true [];
    hec "cli/tests/shared_sandbox_launcher.rs" "stop_launcher" 160 true [];

    (* cli/tests/update.rs *)
    hec "cli/tests/update.rs" "codex_command" 6 false
      [(Command_env_set, true, "CODEX_HOME:ident")];

    (* cli/tests/worktree.rs *)
    hec "cli/tests/worktree.rs" "git" 20 false [];
    hec "cli/tests/worktree.rs" "feed" 44 false [];
    hec "cli/tests/worktree.rs" "rejected_start" 77 true [];
    hec "cli/tests/worktree.rs" "worktree_start_and_fork" 151 true
      [(Config_path, true, ".codex/config.toml"); (Config_path, true,
       ".codex/config.toml"); (Toml_key, false, "model:string"); (Toml_key,
       false, "analytics.enabled:bool"); (Toml_key, false,
       "cli_auth_credentials_store:string"); (Config_path, true,
       "config.toml"); (Toml_key, false,
       "cli_auth_credentials_store:string"); (Toml_key, false,
       "chatgpt_base_url:string"); (Toml_key, false,
       "analytics.enabled:bool"); (Toml_key, false,
       "check_for_update_on_startup:bool"); (Toml_key, false,
       "features.daemon_auto_start:dynamic"); (Toml_key, false,
       "features.mcp_oauth_refresh_coordination:bool"); (Toml_key, false,
       "model_provider:string"); (Toml_key, false, "model:string");
       (Toml_key, false, "web_search:string"); (Toml_key, false,
       "sandbox_mode:string"); (Toml_key, false, "windows.sandbox:string");
       (Toml_key, false, "tui.disable_paste_burst:bool"); (Toml_section,
       false, "[otel]"); (Toml_key, false, "metrics_exporter:string");
       (Toml_section, false, "[model_providers.local]"); (Toml_key, false,
       "name:string"); (Toml_key, false, "base_url:string"); (Toml_key,
       false, "wire_api:string"); (Toml_section, false, "[projects.{}]");
       (Toml_key, false, "trust_level:string"); (Toml_section, false,
       "[projects.{}]"); (Toml_key, false, "trust_level:string");
       (Config_path, true, ".codex/config.toml"); (Toml_key, false,
       "model:string"); (Toml_key, false, "analytics.enabled:bool");
       (Command_env_set, true, "CODEX_HOME:ident"); (Process_env_read,
       true, "vars"); (Env_map_insert, true, "CODEX_HOME:ident");
       (Env_map_insert, true, "CODEX_SQLITE_HOME:ident"); (Env_map_insert,
       true, "NO_PROXY:literal"); (Env_map_insert, true,
       "no_proxy:literal"); (Env_map_insert, true, "TERM:literal");
       (Env_map_insert, true, "TERM_PROGRAM:literal"); (Env_map_insert,
       true, "OTEL_METRIC_EXPORT_INTERVAL:literal"); (Env_map_insert, true,
       "OTEL_EXPORTER_OTLP_METRICS_TEMPORALITY_PREFERENCE:literal");
       (Env_map_remove, false, "dynamic:key"); (Command_envs, false,
       "envs:&env"); (Feature_toggle_arg, true, "worktrees");
       (Override_arg, false, "suppress_unstable_features_warning:bool");
       (Config_path, true, ".codex/config.toml"); (Config_path, true,
       ".codex/config.toml"); (Override_arg, false,
       "features.auth_elicitation:bool"); (Override_arg, false,
       "analytics.enabled:bool"); (Override_arg, false,
       "otel.metrics_exporter:table"); (Override_arg, false,
       "projects:table"); (Config_path, false, "config.toml");
       (Toml_section, false, "[projects.{}]"); (Toml_key, false,
       "trust_level:string"); (Feature_toggle_arg, true, "worktrees");
       (Toml_section, false, "[projects.{}]"); (Toml_key, false,
       "trust_level:string"); (Feature_toggle_arg, true, "worktrees");
       (Config_path, true, ".codex/config.toml"); (Config_path, true,
       ".codex/config.toml"); (Feature_toggle_arg, true, "worktrees")];
    hec "cli/tests/worktree.rs" "drop" 279 false [];

    (* exec/tests/event_processor_with_json_output.rs *)
    hec "exec/tests/event_processor_with_json_output.rs" "final_answer_events" 1596 false [];
    hec "exec/tests/event_processor_with_json_output.rs" "check_streamed_final_message" 1831 false [];

    (* exec/tests/suite/approval_policy.rs *)
    hec "exec/tests/suite/approval_policy.rs" "run_exec_with_config" 7 true
      [(Config_path, true, "config.toml")];
    hec "exec/tests/suite/approval_policy.rs" "run_exec_with_auto_review_config" 34 true
      [(Toml_key, false, "approval_policy:string"); (Toml_key, false,
       "approvals_reviewer:string")];

    (* exec/tests/suite/completion_backfill_tests.rs *)
    hec "exec/tests/suite/completion_backfill_tests.rs" "body_contains" 17 false [];

    (* exec/tests/suite/daybreak.rs *)
    hec "exec/tests/suite/daybreak.rs" "started_thread" 9 false [];
    hec "exec/tests/suite/daybreak.rs" "configured_daybreak_exec" 225 true
      [(Config_path, true, "config.toml"); (Toml_key, false,
       "cli_auth_credentials_store:string"); (Toml_key, false,
       "chatgpt_base_url:string"); (Toml_key, false,
       "model_catalog_json:string"); (Toml_key, false, "model:string");
       (Toml_key, false, "daybreak:bool"); (Toml_key, false,
       "features.cli_daybreak:bool")];

    (* exec/tests/suite/ephemeral.rs *)
    hec "exec/tests/suite/ephemeral.rs" "exec_sse_response" 10 false [];
    hec "exec/tests/suite/ephemeral.rs" "session_rollout_count" 18 false [];

    (* exec/tests/suite/resume.rs *)
    hec "exec/tests/suite/resume.rs" "find_session_file_containing_marker" 20 false [];
    hec "exec/tests/suite/resume.rs" "extract_conversation_id" 68 false [];
    hec "exec/tests/suite/resume.rs" "last_user_image_count" 80 false [];
    hec "exec/tests/suite/resume.rs" "exec_sse_response" 113 false [];
    hec "exec/tests/suite/resume.rs" "mount_exec_responses" 123 true [];

    (* exec/tests/suite/sandbox.rs *)
    hec "exec/tests/suite/sandbox.rs" "spawn_command_under_sandbox" 15 true
      [(Env_clear, false, "env_clear"); (Command_envs, false,
       "envs:command.env")];
    hec "exec/tests/suite/sandbox.rs" "linux_sandbox_test_env" 101 true [];
    hec "exec/tests/suite/sandbox.rs" "can_apply_linux_sandbox_policy" 124 true [];
    hec "exec/tests/suite/sandbox.rs" "unix_sock_body" 419 false [];
    hec "exec/tests/suite/sandbox.rs" "run_code_under_sandbox" 505 true
      [(Process_env_read, true, "var:const:IN_SANDBOX_ENV_VAR")];

    (* exec/tests/suite/seatbelt.rs *)
    hec "exec/tests/suite/seatbelt.rs" "workspace_fixture" 122 false [];
    hec "exec/tests/suite/seatbelt.rs" "permission_profile" 133 false [];
    hec "exec/tests/suite/seatbelt.rs" "denied_glob_profile" 154 false [];
    hec "exec/tests/suite/seatbelt.rs" "run_sandboxed_command" 164 true [];
    hec "exec/tests/suite/seatbelt.rs" "run_path_command" 184 true [];
    hec "exec/tests/suite/seatbelt.rs" "assert_denied_read" 198 true [];
    hec "exec/tests/suite/seatbelt.rs" "assert_file_contents" 212 false [];
    hec "exec/tests/suite/seatbelt.rs" "run_shell_command" 216 true [];
    hec "exec/tests/suite/seatbelt.rs" "run_after_policy_applied" 236 true [];

    (* exec/tests/suite/server_error_exit.rs *)
    hec "exec/tests/suite/server_error_exit.rs" "command" 33 false
      [(Command_envs, false, "envs:get_envs"); (Command_env_set, true,
       "RUST_LOG:literal")];
    hec "exec/tests/suite/server_error_exit.rs" "check_sigterm_cleanup" 102 true [];

    (* exec/tests/suite/worktree.rs *)
    hec "exec/tests/suite/worktree.rs" "git" 24 false [];
    hec "exec/tests/suite/worktree.rs" "started_thread" 43 false [];
  ]

let live_helper_env_config_case_count =
  List.length live_helper_env_config_cases

let key file name line =
  file ^ "\t" ^ name ^ "\t" ^ string_of_int line

let row_keys =
  List.sort String.compare
    (List.map
       (fun c -> key c.hec_file c.hec_name c.hec_line)
       live_helper_env_config_cases)

let all_entries =
  List.concat_map (fun c -> c.hec_entries)
    live_helper_env_config_cases

let kind_count kind =
  List.length
    (List.filter (fun (k, _, _) -> k = kind) all_entries)

let kind_cases kind =
  List.length
    (List.filter
       (fun c ->
         List.exists (fun (k, _, _) -> k = kind)
           c.hec_entries)
       live_helper_env_config_cases)

let detail_count kind detail =
  List.length
    (List.filter
       (fun (k, _, d) -> k = kind && d = detail)
       all_entries)

let flagged_count kind =
  List.length
    (List.filter (fun (k, f, _) -> k = kind && f)
       all_entries)

let has_suffix suffix s =
  let n = String.length suffix and m = String.length s in
  m >= n && String.sub s (m - n) n = suffix

let form_count kind form =
  List.length
    (List.filter
       (fun (k, _, d) -> k = kind && has_suffix (":" ^ form) d)
       all_entries)

let cases_with kinds =
  List.length
    (List.filter
       (fun c ->
         List.for_all
           (fun kind ->
             List.exists (fun (k, _, _) -> k = kind)
               c.hec_entries)
           kinds)
       live_helper_env_config_cases)

let domain_entries domain =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.hec_file = domain then
          List.length c.hec_entries
        else 0)
    0 live_helper_env_config_cases

let domain_cases domain =
  List.length
    (List.filter
       (fun c ->
         domain_of_file c.hec_file = domain
         && c.hec_entries <> [])
       live_helper_env_config_cases)

let domain_rows domain =
  List.length
    (List.filter
       (fun c -> domain_of_file c.hec_file = domain)
       live_helper_env_config_cases)

let live_helper_env_config_goldens_check () =
  let registry_keys =
    List.sort String.compare
      (List.filter_map
         (fun i ->
           let open Codex_cli_live_test_fixture_surface in
           if i.lf_kind = Helper_fn then
             Some (key i.lf_file i.lf_name i.lf_line)
           else None)
         Codex_cli_live_test_fixture_surface
         .live_fixture_items)
  in
  let round29_keys =
    List.sort String.compare
      (List.map
         (fun c ->
           let open
             Codex_cli_live_test_helper_network_surface
           in
           key c.hn_file c.hn_name c.hn_line)
         Codex_cli_live_test_helper_network_surface
         .live_helper_network_cases)
  in
  [
    ( "141 helper rows, set equals round-20 Helper_fn \
       registry and round-29 rows",
      live_helper_env_config_case_count = 141
      && row_keys = registry_keys
      && row_keys = round29_keys );
    ( "async flags agree with round 29, 55 async",
      List.length
        (List.filter (fun c -> c.hec_async)
           live_helper_env_config_cases)
      = 55
      && List.for_all2
           (fun c d ->
             let open
               Codex_cli_live_test_helper_network_surface
             in
             c.hec_file = d.hn_file && c.hec_name = d.hn_name
             && c.hec_line = d.hn_line
             && c.hec_async = d.hn_async)
           live_helper_env_config_cases
           Codex_cli_live_test_helper_network_surface
           .live_helper_network_cases );
    ( "318 entries in 54 helpers, 87 without, env 149 \
       and config 169",
      List.length all_entries = 318
      && List.length
           (List.filter
              (fun c -> c.hec_entries <> [])
              live_helper_env_config_cases)
         = 54
      && List.length
           (List.filter
              (fun c -> c.hec_entries = [])
              live_helper_env_config_cases)
         = 87
      && kind_count Command_env_set
         + kind_count Command_env_remove
         + kind_count Env_map_insert
         + kind_count Env_map_remove
         + kind_count Env_overrides
         + kind_count Command_envs + kind_count Env_clear
         + kind_count Process_env_read
         + kind_count Env_macro
         = 149
      && kind_count Override_arg
         + kind_count Feature_toggle_arg
         + kind_count Profile_arg
         + kind_count Toml_section + kind_count Toml_key
         + kind_count Config_path
         + kind_count Builder_config
         = 169 );
    ( "sync-led: 32 of 86 sync, 22 of 55 async carry \
       entries",
      List.length
        (List.filter
           (fun c -> c.hec_async && c.hec_entries <> [])
           live_helper_env_config_cases)
      = 22
      && List.length
           (List.filter
              (fun c ->
                (not c.hec_async) && c.hec_entries <> [])
              live_helper_env_config_cases)
         = 32 );
    ( "247 integration, 49 doctor, 15 exec, 7 support \
       entries",
      domain_entries Integration_helper = 247
      && domain_entries Doctor_helper = 49
      && domain_entries Exec_helper = 15
      && domain_entries Support_helper = 7 );
    ( "95 integration, 32 exec, 9 support, 5 doctor rows",
      domain_rows Integration_helper = 95
      && domain_rows Exec_helper = 32
      && domain_rows Support_helper = 9
      && domain_rows Doctor_helper = 5 );
    ( "39 integration, 6 exec, 5 doctor, 4 support \
       helpers with entries",
      domain_cases Integration_helper = 39
      && domain_cases Exec_helper = 6
      && domain_cases Doctor_helper = 5
      && domain_cases Support_helper = 4 );
    ( "max 61 entries in one helper, two builders hold \
       116",
      List.fold_left
        (fun acc c -> max acc (List.length c.hec_entries))
        0 live_helper_env_config_cases
      = 61
      && List.fold_left
           (fun acc c ->
             acc
             + if
                 c.hec_name = "worktree_start_and_fork"
                 || c.hec_name = "daemon_startup"
               then List.length c.hec_entries
               else 0)
           0 live_helper_env_config_cases
         = 116 );
    ( "71 env sets in 36 helpers, 68 literal keys, \
       CODEX_HOME 33",
      kind_count Command_env_set = 71
      && kind_cases Command_env_set = 36
      && flagged_count Command_env_set = 68
      && detail_count Command_env_set "CODEX_HOME:ident"
         = 18
      && detail_count Command_env_set "CODEX_HOME:path"
         = 15
      && detail_count Command_env_set "NO_PROXY:literal"
         = 6
      && detail_count Command_env_set "no_proxy:literal"
         = 6 );
    ( "env set forms: literal 27, ident 24, path 19, \
       uri 1",
      form_count Command_env_set "literal" = 27
      && form_count Command_env_set "ident" = 24
      && form_count Command_env_set "path" = 19
      && form_count Command_env_set "uri" = 1
      && form_count Command_env_set "format" = 0 );
    ( "34 env removals in 9 helpers, credential trio \
       pinned",
      kind_count Command_env_remove = 34
      && kind_cases Command_env_remove = 9
      && flagged_count Command_env_remove = 29
      && detail_count Command_env_remove
           "CODEX_ACCESS_TOKEN"
         = 5
      && detail_count Command_env_remove "OPENAI_API_KEY"
         = 5
      && detail_count Command_env_remove "CODEX_API_KEY"
         = 4
      && detail_count Command_env_remove "dynamic:name" = 1
      && detail_count Command_env_remove "dynamic:key" = 1
      && cases_with
           [ Command_env_set; Command_env_remove ]
         = 9 );
    ( "env map insert 20, remove 7, same 2 helpers",
      kind_count Env_map_insert = 20
      && kind_cases Env_map_insert = 2
      && flagged_count Env_map_insert = 20
      && detail_count Env_map_insert "TERM:literal" = 2
      && kind_count Env_map_remove = 7
      && kind_cases Env_map_remove = 2
      && detail_count Env_map_remove "dynamic:key" = 2
      && cases_with [ Env_map_insert; Env_map_remove ] = 2 );
    ( "6 bulk envs in 4 helpers, 4 clears paired, 1 \
       dynamic overrides",
      kind_count Command_envs = 6
      && kind_cases Command_envs = 4
      && detail_count Command_envs "envs:&env" = 4
      && detail_count Command_envs "envs:command.env" = 1
      && detail_count Command_envs "envs:get_envs" = 1
      && kind_count Env_clear = 4
      && kind_cases Env_clear = 2
      && cases_with [ Env_clear; Command_envs ] = 2
      && kind_count Env_overrides = 1
      && detail_count Env_overrides "dynamic:env_overrides"
         = 1 );
    ( "5 process reads in 4 helpers, all qualified, 1 \
       env macro",
      kind_count Process_env_read = 5
      && kind_cases Process_env_read = 4
      && flagged_count Process_env_read = 5
      && detail_count Process_env_read "vars" = 2
      && detail_count Process_env_read "split_paths" = 1
      && detail_count Process_env_read "var_os:PATH" = 1
      && detail_count Process_env_read
           "var:const:IN_SANDBOX_ENV_VAR"
         = 1
      && kind_count Env_macro = 1
      && flagged_count Env_macro = 0
      && detail_count Env_macro "env!:CARGO_PKG_VERSION"
         = 1 );
    ( "8 override args in 3 helpers, 1 long-form, forms \
       pinned",
      kind_count Override_arg = 8
      && kind_cases Override_arg = 3
      && flagged_count Override_arg = 1
      && detail_count Override_arg "log_dir:bare" = 2
      && form_count Override_arg "bool" = 3
      && form_count Override_arg "bare" = 2
      && form_count Override_arg "table" = 2
      && form_count Override_arg "string" = 1 );
    ( "7 feature toggles in 2 helpers, 4 enable \
       worktrees, profile zero",
      kind_count Feature_toggle_arg = 7
      && kind_cases Feature_toggle_arg = 2
      && flagged_count Feature_toggle_arg = 4
      && detail_count Feature_toggle_arg "worktrees" = 4
      && detail_count Feature_toggle_arg
           "daemon_auto_start"
         = 1
      && kind_count Profile_arg = 0
      && cases_with [ Feature_toggle_arg; Override_arg ]
         = 2 );
    ( "25 TOML sections in 13 helpers, no \
       array-of-tables",
      kind_count Toml_section = 25
      && kind_cases Toml_section = 13
      && flagged_count Toml_section = 0
      && detail_count Toml_section "[projects.{}]" = 5
      && detail_count Toml_section "[features]" = 4
      && detail_count Toml_section
           "[model_providers.local]"
         = 3
      && detail_count Toml_section
           "[mcp_servers.{MANAGED_SERVER_NAME}]"
         = 1 );
    ( "100 TOML keys in 18 helpers, 2 quoted, forms \
       pinned",
      kind_count Toml_key = 100
      && kind_cases Toml_key = 18
      && flagged_count Toml_key = 2
      && detail_count Toml_key
           "cli_auth_credentials_store:string"
         = 10
      && detail_count Toml_key "chatgpt_base_url:string"
         = 6
      && form_count Toml_key "string" = 66
      && form_count Toml_key "bool" = 28
      && form_count Toml_key "array" = 4
      && form_count Toml_key "table" = 1
      && form_count Toml_key "dynamic" = 1 );
    ( "28 config paths in 18 helpers, 24 write-context",
      kind_count Config_path = 28
      && kind_cases Config_path = 18
      && flagged_count Config_path = 24
      && detail_count Config_path "config.toml" = 19
      && detail_count Config_path ".codex/config.toml" = 8
      && detail_count Config_path "managed_config.toml"
         = 1 );
    ( "1 builder config, with_root_config only",
      kind_count Builder_config = 1
      && kind_cases Builder_config = 1
      && detail_count Builder_config "with_root_config" = 1
      && flagged_count Builder_config = 0 );
    ( "cross-kind overlaps pinned",
      cases_with [ Config_path; Toml_key ] = 12
      && cases_with [ Toml_section; Toml_key ] = 12
      && cases_with [ Override_arg; Toml_key ] = 3
      && cases_with [ Command_env_set; Override_arg ] = 3
      && cases_with [ Command_env_set; Toml_key ] = 7 );
    ( "credential trio together in 4 helpers, NO_PROXY \
       pair in 6",
      List.length
        (List.filter
           (fun c ->
             let ds =
               List.map
                 (fun (k, _, d) ->
                   if k = Command_env_remove then d else "")
                 c.hec_entries
             in
             List.mem "CODEX_ACCESS_TOKEN" ds
             && List.mem "OPENAI_API_KEY" ds
             && List.mem "CODEX_API_KEY" ds)
           live_helper_env_config_cases)
      = 4
      && List.length
           (List.filter
              (fun c ->
                let ds =
                  List.map
                    (fun (k, _, d) ->
                      if k = Command_env_set then d else "")
                    c.hec_entries
                in
                List.mem "NO_PROXY:literal" ds
                && List.mem "no_proxy:literal" ds)
              live_helper_env_config_cases)
         = 6 );
    ( "39 files define helpers, 30 carry entries",
      List.length
        (List.sort_uniq String.compare
           (List.map (fun c -> c.hec_file)
              live_helper_env_config_cases))
      = 39
      && List.length
           (List.sort_uniq String.compare
              (List.filter_map
                 (fun c ->
                   if c.hec_entries <> [] then
                     Some c.hec_file
                   else None)
                 live_helper_env_config_cases))
         = 30 );
    ( "flag discipline: bulk envs, clear and builder \
       never flagged",
      flagged_count Command_envs = 0
      && flagged_count Env_clear = 0
      && flagged_count Env_overrides = 0 );
    ( "detail shapes bounded: printable ASCII, at most \
       60 chars",
      List.for_all
        (fun (_, _, d) ->
          d <> "" && String.length d <= 60
          && String.for_all
               (fun ch -> ch >= ' ' && ch <= '~')
               d)
        all_entries );
  ]
