(* Cli completeness deepening round 50: live-test
   helper-body named-entry surface
   (2026-12-25; upstream 52baeae).

   Remaining untranscribed cli surface was 0; rounds
   20/22/24/26-49 transcribed the helper definitions,
   imports, attributes and helper-body async/time,
   filesystem, JSON, network, environment/
   configuration, process-launch, assertion/failure,
   text, collection/iterator, conversion/ownership,
   control-flow, macro-invocation, scalar-literal,
   binding, value-operator, projection, method-call,
   free/path-call, constructor/variant, borrow/
   reference, closure, aggregate, explicit-type and
   postfix-operator surfaces, but no round extracted
   the named entries the 141 helper fns themselves
   spell -- every key: value pair inside their json!
   payloads and every field of their struct literals,
   each previously counted only as a shape or a field
   count of its own round's taxonomy (round 28 kept
   the json! constructed shape and first key, round
   44 the struct literal fields:<n> count).  This
   module transcribes that surface 1:1 per helper, in
   body order, over all 67 live-test .rs files
   (string/comment/raw-string aware, nested fn bodies
   excluded from their parent and counted in their
   own row, closure bodies included, attribute spans
   excluded; the fn census reconciles exactly 565 =
   424 cases + 141 helpers, the (file, name, line)
   row set and order equal the round-20 Helper_fn set
   and the round-49 rows exactly with async
   agreement): 296 entries in 30 helpers, the other
   111 spelling no named entry in-body.  Async-led:
   20 of 55 async helpers carry entries (215) against
   10 of 86 sync (81).  Domains integration 195
   entries in 21 helpers, exec 75/6, support 20/2,
   doctor 6/1; 39 files define helpers, 18 carry
   entries; max 29 in configured_daybreak_exec, then
   respond_to_queue_request 26 and
   check_streamed_final_message 24 -- the three hold
   79 of the 296.  The subject is the entry name as
   written (json key verbatim, dynamic:<ident> for
   the one computed key, field name, .. for the
   pattern spread), the detail is value:<head form>
   for a json entry (string/object/array/name:/
   index:/field:/method:/call:/macro:/bool:/number:/
   neg-number:/null), owner:<type>/value:<head form>
   or owner:<type>/form:shorthand for a struct field
   and owner:<type>/form:<shorthand|mut-shorthand|
   spread> for a pattern field, the int is the brace
   depth of the entry inside the helper body (never
   0: an entry always sits inside its object or
   struct braces).

   - Json_entry 194 in 16 helpers (161 async against
     33 sync; integration 161, exec 33, support and
     doctor none -- the RPC/config payload builders),
     max 29 in configured_daybreak_exec, then
     respond_to_queue_request 26 and daemon_startup
     18.  Keys 102 distinct, 68 singletons: id 14,
     name 12, source 9, enterprise_managed 8,
     config_toml 7, contents 5, version/type/message/
     code 4 each; 8 keys are camelCase protocol
     spellings (authPolicy, clientUserMessageId,
     codexHome, installPolicy, marketplaceName,
     pluginId, queuedSubmission, userAgent), the rest
     snake_case, and dynamic:flag is the sole computed
     key (the daemon_startup feature-override probe,
     also the sole depth-8 entry).  Values: string
     87, object 29 (the nested payloads), array 23,
     name: 16 (thread_id and REMOTE_ID 2 each),
     bool: 10 (false 7, true 3), macro: 8 (format 7,
     env 1), index: 6 (request 5, initialize 1 --
     the relayed request ids), field:issuer 4,
     neg-number: 3 (the JSON-RPC error codes -32600,
     -32601, -32603), number: 3, call:layer 2, null
     2, method:join 1; no json value is a struct
     literal, borrow, path or paren form.
   - Struct_field 98 in 16 helpers (50 async against
     48 sync, the balanced kind; exec 42, integration
     30, support 20, doctor 6), max 24 in
     check_streamed_final_message (the exec event
     items), then start 17 and
     spawn_command_under_sandbox 11.  Explicit
     name: value 68 against shorthand 30; owners 17
     distinct: Self 25 over the 6 fixture
     constructors, ExecParams 11, Turn 10,
     AgentMessage 9, RemoteAppServerConnectArgs,
     TerminalSize and MarketplaceConfigUpdate 8
     each, Login 4, seven owners with 2, three
     singletons.  Explicit values: none 20 (the
     unset optional fields), string 10, number: 9
     (rows/cols 40 and 120, 80, 240, 1000),
     path-call: 7 (default 3, new 2), path: 6 (the
     unit variants Full/Completed/InitiateShutdown/
     ShellTool/UseDefault/Disabled), name: 4, bool:
     3, struct: 3 (the nested UnixSocket,
     ExecThreadItem and Turn literals), method: 2,
     borrow:array 2, call:Some 1, macro:vec 1; no
     struct-update .. spread in any literal.
     Subjects 75 distinct, 60 singletons, home/rows/
     cols 4 each the mode.
   - Pattern_field 4 in the one helper run_probe,
     the sole struct pattern SpawnedProcess { session,
     mut stdout_rx, exit_rx, .. }: shorthand 2,
     mut-shorthand 1, spread 1; no rename field
     (name: pattern) anywhere in the helpers.
     27 helpers spell one kind, 3 spell both json and
     struct entries (daemon_startup,
     worktree_start_and_fork and the plugin_cli new),
     none spells all three.  Subjects 174 distinct
     overall, details 86.  Brace depth 1 holds 151
     entries, 2 holds 79, 3 holds 29, 4 holds 16, 5
     holds 20 (the select!/match nests), 8 holds the
     one dynamic key; no entry at depth 0, 6 or 7.

   Outside the taxonomy, counted here: the 302 colon
   tokens of the 141 bodies reconcile exactly as 193
   json string keys + 68 explicit struct fields + 34
   let type ascriptions (round 39) + 5 typed closure
   parameters (round 46) + 1 const ascription
   (MODEL_LABEL) + 1 dynamic json key; map entries
   built by insert calls or (key, value) tuple pairs
   are the method/aggregate surfaces, field reads
   are round 41 projections and json index keys are
   round 28 navigation, none re-registered here.
   Recheck of rounds 28/39/44/46 against this
   extractor (registered, earlier rounds not
   rewritten): round 28's 39 json! macros carry
   these 194 entries (its 36 object first keys are
   the depth-1 object entries' firsts, its
   object:dynamic:flag the dynamic:flag entry);
   round 44's 19 struct literals, 8 path struct
   variants and 1 struct pattern are the 28 owner
   spans here, their fields:<n> counts summing to
   the 98 struct fields plus the 3 pattern fields,
   the pattern +spread the fourth Pattern_field;
   rounds 39/46's ascription and typed-parameter
   counts close the colon census above.  The
   漏登记 is the named-entry layer itself: 296
   entries no round registered as a surface, in
   particular the 87 string-valued json entries, the
   30 shorthand struct fields and the 20 none-valued
   optional fields.  No production deviation found
   this round (test-only surface, no production cli
   code touched).  Goldens cross-check the row set
   against the round-20 Helper_fn registry and the
   round-49 rows (exact set and order equality on
   file/name/line, async agreement), pin every key,
   field, owner and value-head shape, per-domain
   splits and depths.  Nothing here runs a test;
   live replay of the 424 stays with the
   differential loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (helper named-entry data is upstream
   semantics copied 1:1; key and field names, owner
   types, value-head forms and counts only, no
   string or fixture values). *)

type helper_named_entry_kind =
  | Json_entry
  | Struct_field
  | Pattern_field

type helper_named_entry_domain =
  | Doctor_helper
  | Integration_helper
  | Exec_helper
  | Support_helper

type live_helper_named_entry_case = {
  hn_file : string;
  hn_name : string;
  hn_line : int;
  hn_async : bool;
  hn_entries :
    (helper_named_entry_kind * string * string * int)
    list;
      (* kind, entry name, value/owner detail, brace
         depth, in body order *)
}

let hn file name line async_ entries =
  {
    hn_file = file;
    hn_name = name;
    hn_line = line;
    hn_async = async_;
    hn_entries = entries;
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

let live_helper_named_entry_cases =
  [


    (* cli/tests/app_server.rs *)
    hn "cli/tests/app_server.rs" "codex_command" 14 false [];

    (* cli/tests/app_server_daemon/package.rs *)
    hn "cli/tests/app_server_daemon/package.rs" "packaged_daemon_launch" 21 false
      [(Json_entry, "version", "value:macro:env", 1);
        (Json_entry, "target", "value:name:target", 1);
        (Json_entry, "entrypoint", "value:string", 1)];

    (* cli/tests/app_server_daemon/support.rs *)
    hn "cli/tests/app_server_daemon/support.rs" "new" 24 false
      [(Struct_field, "home", "owner:Self/form:shorthand", 1);
        (Struct_field, "codex", "owner:Self/form:shorthand", 1);
        (Struct_field, "unmanaged", "owner:Self/value:none", 1)];
    hn "cli/tests/app_server_daemon/support.rs" "command" 75 false [];
    hn "cli/tests/app_server_daemon/support.rs" "lifecycle" 81 false [];
    hn "cli/tests/app_server_daemon/support.rs" "pid" 94 false [];
    hn "cli/tests/app_server_daemon/support.rs" "drop" 104 false [];
    hn "cli/tests/app_server_daemon/support.rs" "signal" 116 false [];
    hn "cli/tests/app_server_daemon/support.rs" "wait_for_exit" 126 false [];

    (* cli/tests/app_server_daemon_windows.rs *)
    hn "cli/tests/app_server_daemon_windows.rs" "drop" 56 false [];

    (* cli/tests/cloud_config.rs *)
    hn "cli/tests/cloud_config.rs" "for_backend" 59 true
      [(Struct_field, "server", "owner:Self/form:shorthand", 1);
        (Struct_field, "codex_home", "owner:Self/form:shorthand", 1);
        (Struct_field, "user_config", "owner:Self/form:shorthand", 1);
        (Struct_field, "mcp_url", "owner:Self/form:shorthand", 1)];
    hn "cli/tests/cloud_config.rs" "new" 105 true
      [(Json_entry, "config_toml", "value:object", 1);
        (Json_entry, "enterprise_managed", "value:array", 2);
        (Json_entry, "id", "value:string", 3);
        (Json_entry, "name", "value:string", 3);
        (Json_entry, "contents", "value:name:managed_config", 3)];
    hn "cli/tests/cloud_config.rs" "command" 142 false [];
    hn "cli/tests/cloud_config.rs" "output" 160 true [];
    hn "cli/tests/cloud_config.rs" "assert_user_config_unchanged" 173 false [];
    hn "cli/tests/cloud_config.rs" "mock_startup_bundle" 475 true
      [(Json_entry, "enterprise_managed", "value:array", 2);
        (Json_entry, "id", "value:string", 3);
        (Json_entry, "name", "value:string", 3);
        (Json_entry, "contents", "value:name:contents", 3);
        (Json_entry, "config_toml", "value:call:layer", 1);
        (Json_entry, "requirements_toml", "value:call:layer", 1)];
    hn "cli/tests/cloud_config.rs" "successful_json" 535 true [];
    hn "cli/tests/cloud_config.rs" "check_registration" 764 true [];

    (* cli/tests/common/remote_exec.rs *)
    hn "cli/tests/common/remote_exec.rs" "start" 38 true
      [(Struct_field, "required_human_approval", "owner:RemoteAppServerConnectArgs/value:bool:false", 1);
        (Struct_field, "endpoint", "owner:RemoteAppServerConnectArgs/value:struct:UnixSocket", 1);
        (Struct_field, "socket_path", "owner:UnixSocket/form:shorthand", 2);
        (Struct_field, "client_name", "owner:RemoteAppServerConnectArgs/value:string", 1);
        (Struct_field, "client_version", "owner:RemoteAppServerConnectArgs/value:string", 1);
        (Struct_field, "experimental_api", "owner:RemoteAppServerConnectArgs/value:bool:true", 1);
        (Struct_field, "mcp_server_openai_form_elicitation", "owner:RemoteAppServerConnectArgs/value:bool:false", 1);
        (Struct_field, "opt_out_notification_methods", "owner:RemoteAppServerConnectArgs/value:path-call:new", 1);
        (Struct_field, "channel_capacity", "owner:RemoteAppServerConnectArgs/value:name:DEFAULT_IN_PROCESS_CHANNEL_CAPACITY", 1);
        (Struct_field, "request_id", "owner:ThreadStart/value:path-call:Integer", 1);
        (Struct_field, "params", "owner:ThreadStart/value:path-call:default", 1);
        (Struct_field, "endpoint", "owner:Self/form:shorthand", 1);
        (Struct_field, "caller_home", "owner:Self/value:path-call:new", 1);
        (Struct_field, "requests", "owner:Self/form:shorthand", 1);
        (Struct_field, "codex", "owner:Self/value:method:to_path_buf", 1);
        (Struct_field, "_server", "owner:Self/value:name:server", 1);
        (Struct_field, "_model", "owner:Self/value:name:model", 1)];
    hn "cli/tests/common/remote_exec.rs" "caller_command" 109 false [];

    (* cli/tests/daemon_startup.rs *)
    hn "cli/tests/daemon_startup.rs" "check_terminal_resume_procfs" 16 false [];
    hn "cli/tests/daemon_startup.rs" "daemon_startup" 241 true
      [(Json_entry, "timestamp", "value:string", 4);
        (Json_entry, "type", "value:string", 4);
        (Json_entry, "payload", "value:object", 4);
        (Json_entry, "session_id", "value:name:thread_id", 5);
        (Json_entry, "id", "value:name:thread_id", 5);
        (Json_entry, "timestamp", "value:string", 5);
        (Json_entry, "cwd", "value:name:workspace_path", 5);
        (Json_entry, "originator", "value:string", 5);
        (Json_entry, "cli_version", "value:string", 5);
        (Json_entry, "source", "value:string", 5);
        (Json_entry, "model_provider", "value:string", 5);
        (Json_entry, "timestamp", "value:string", 4);
        (Json_entry, "type", "value:string", 4);
        (Json_entry, "payload", "value:object", 4);
        (Json_entry, "type", "value:string", 5);
        (Json_entry, "message", "value:string", 5);
        (Json_entry, "kind", "value:string", 5);
        (Struct_field, "rows", "owner:TerminalSize/value:number:40", 2);
        (Struct_field, "cols", "owner:TerminalSize/value:number:120", 2);
        (Json_entry, "dynamic:flag", "value:bool:false", 8)];

    (* cli/tests/debug_clear_memories.rs *)
    hn "cli/tests/debug_clear_memories.rs" "codex_command" 9 false [];

    (* cli/tests/debug_models.rs *)
    hn "cli/tests/debug_models.rs" "codex_command" 6 false [];

    (* cli/tests/doctor_enterprise_network.rs *)
    hn "cli/tests/doctor_enterprise_network.rs" "local_provider" 24 true [];
    hn "cli/tests/doctor_enterprise_network.rs" "local_command" 46 false [];
    hn "cli/tests/doctor_enterprise_network.rs" "doctor_report" 454 false [];

    (* cli/tests/doctor_path_safety.rs *)
    hn "cli/tests/doctor_path_safety.rs" "new" 36 false
      [(Struct_field, "root", "owner:Self/form:shorthand", 1);
        (Struct_field, "program", "owner:Self/form:shorthand", 1);
        (Struct_field, "workspace", "owner:Self/form:shorthand", 1);
        (Struct_field, "home", "owner:Self/form:shorthand", 1);
        (Struct_field, "marker", "owner:Self/form:shorthand", 1);
        (Struct_field, "path", "owner:Self/form:shorthand", 1)];
    hn "cli/tests/doctor_path_safety.rs" "command" 118 false [];

    (* cli/tests/exec_server.rs *)
    hn "cli/tests/exec_server.rs" "codex_command" 64 false [];
    hn "cli/tests/exec_server.rs" "assert_pat_registry_reload" 219 true
      [(Json_entry, "config_toml", "value:object", 1);
        (Json_entry, "enterprise_managed", "value:array", 2);
        (Json_entry, "requirements_toml", "value:object", 1);
        (Json_entry, "enterprise_managed", "value:array", 2);
        (Json_entry, "personal_access_token", "value:string", 1);
        (Json_entry, "chatgpt_user_id", "value:string", 1);
        (Json_entry, "chatgpt_account_id", "value:string", 1);
        (Json_entry, "chatgpt_plan_type", "value:string", 1);
        (Json_entry, "chatgpt_account_is_fedramp", "value:bool:false", 1);
        (Json_entry, "chatgpt_user_id", "value:string", 2);
        (Json_entry, "chatgpt_account_id", "value:name:account", 2);
        (Json_entry, "chatgpt_plan_type", "value:string", 2);
        (Json_entry, "chatgpt_account_is_fedramp", "value:bool:false", 2);
        (Json_entry, "detail", "value:object", 2);
        (Json_entry, "code", "value:string", 3)];
    hn "cli/tests/exec_server.rs" "accept_parent_lifetime_websocket" 1041 true [];
    hn "cli/tests/exec_server.rs" "registered_parent_lifetime_executor_public_key" 1054 true [];
    hn "cli/tests/exec_server.rs" "proxy_parent_lifetime_relay" 1069 true [];
    hn "cli/tests/exec_server.rs" "send_json_line" 1241 true [];
    hn "cli/tests/exec_server.rs" "wait_for_response" 1300 true [];
    hn "cli/tests/exec_server.rs" "assert_metric_point" 1320 false [];

    (* cli/tests/features.rs *)
    hn "cli/tests/features.rs" "codex_command" 22 false [];

    (* cli/tests/login.rs *)
    hn "cli/tests/login.rs" "codex_command" 33 false [];
    hn "cli/tests/login.rs" "workload_identity_command" 39 false [];
    hn "cli/tests/login.rs" "write_file_auth_config" 51 false [];
    hn "cli/tests/login.rs" "read_auth_json" 59 false [];

    (* cli/tests/marketplace_add.rs *)
    hn "cli/tests/marketplace_add.rs" "codex_command" 11 false [];
    hn "cli/tests/marketplace_add.rs" "write_marketplace_source" 17 false [];

    (* cli/tests/marketplace_remove.rs *)
    hn "cli/tests/marketplace_remove.rs" "codex_command" 12 false [];
    hn "cli/tests/marketplace_remove.rs" "configured_marketplace_update" 18 false
      [(Struct_field, "source_type", "owner:MarketplaceConfigUpdate/value:string", 1);
        (Struct_field, "source", "owner:MarketplaceConfigUpdate/value:string", 1);
        (Struct_field, "ref_name", "owner:MarketplaceConfigUpdate/value:call:Some", 1);
        (Struct_field, "sparse_paths", "owner:MarketplaceConfigUpdate/value:borrow:array", 1)];
    hn "cli/tests/marketplace_remove.rs" "write_installed_marketplace" 27 false [];

    (* cli/tests/marketplace_upgrade.rs *)
    hn "cli/tests/marketplace_upgrade.rs" "codex_command" 10 false [];

    (* cli/tests/mcp_add_remove.rs *)
    hn "cli/tests/mcp_add_remove.rs" "codex_command" 17 false [];

    (* cli/tests/mcp_list.rs *)
    hn "cli/tests/mcp_list.rs" "codex_command" 32 false [];
    hn "cli/tests/mcp_list.rs" "configure_http_oauth_server" 38 true [];

    (* cli/tests/mcp_login.rs *)
    hn "cli/tests/mcp_login.rs" "new" 41 true [];
    hn "cli/tests/mcp_login.rs" "with_scopes" 45 true
      [(Struct_field, "server", "owner:Self/form:shorthand", 1);
        (Struct_field, "home", "owner:Self/form:shorthand", 1);
        (Struct_field, "issuer", "owner:Self/form:shorthand", 1)];
    hn "cli/tests/mcp_login.rs" "mount_oauth" 75 true
      [(Json_entry, "issuer", "value:field:issuer", 1);
        (Json_entry, "authorization_endpoint", "value:macro:format", 1);
        (Json_entry, "token_endpoint", "value:macro:format", 1);
        (Json_entry, "response_types_supported", "value:array", 1);
        (Json_entry, "code_challenge_methods_supported", "value:array", 1);
        (Json_entry, "scopes_supported", "value:array", 1);
        (Json_entry, "authorization_response_iss_parameter_supported", "value:bool:true", 1);
        (Json_entry, "token_endpoint_auth_methods_supported", "value:array", 1);
        (Json_entry, "access_token", "value:string", 1);
        (Json_entry, "token_type", "value:string", 1);
        (Json_entry, "refresh_token", "value:string", 1);
        (Json_entry, "scope", "value:string", 1)];
    hn "cli/tests/mcp_login.rs" "mount_resource_metadata" 112 true
      [(Json_entry, "resource", "value:field:issuer", 1);
        (Json_entry, "authorization_servers", "value:array", 1);
        (Json_entry, "scopes_supported", "value:name:scopes", 1)];
    hn "cli/tests/mcp_login.rs" "start" 136 true
      [(Struct_field, "child", "owner:Login/form:shorthand", 1);
        (Struct_field, "stdout", "owner:Login/form:shorthand", 1);
        (Struct_field, "transcript", "owner:Login/form:shorthand", 1);
        (Struct_field, "authorization_url", "owner:Login/form:shorthand", 1)];
    hn "cli/tests/mcp_login.rs" "read_authorization_url" 173 true [];
    hn "cli/tests/mcp_login.rs" "callback" 201 false [];
    hn "cli/tests/mcp_login.rs" "finish" 212 true [];
    hn "cli/tests/mcp_login.rs" "assert_no_browser_exchanges_pasted_callback_and_saves_credentials" 332 true
      [(Json_entry, "server_name", "value:string", 1);
        (Json_entry, "server_url", "value:field:issuer", 1);
        (Json_entry, "issuer", "value:field:issuer", 1);
        (Json_entry, "client_id", "value:string", 1);
        (Json_entry, "access_token", "value:string", 1);
        (Json_entry, "refresh_token", "value:string", 1);
        (Json_entry, "expires_at", "value:null", 1);
        (Json_entry, "scopes", "value:array", 1)];

    (* cli/tests/plugin_cli.rs *)
    hn "cli/tests/plugin_cli.rs" "marketplace_list_row" 38 false [];
    hn "cli/tests/plugin_cli.rs" "codex_command" 46 false [];
    hn "cli/tests/plugin_cli.rs" "codex_command_in" 53 false [];
    hn "cli/tests/plugin_cli.rs" "configured_local_marketplace" 59 false
      [(Struct_field, "source_type", "owner:MarketplaceConfigUpdate/value:string", 1);
        (Struct_field, "source", "owner:MarketplaceConfigUpdate/form:shorthand", 1);
        (Struct_field, "ref_name", "owner:MarketplaceConfigUpdate/value:none", 1);
        (Struct_field, "sparse_paths", "owner:MarketplaceConfigUpdate/value:borrow:array", 1)];
    hn "cli/tests/plugin_cli.rs" "write_plugins_enabled_config" 68 false [];
    hn "cli/tests/plugin_cli.rs" "write_marketplace_source_with_manifest" 78 false [];
    hn "cli/tests/plugin_cli.rs" "write_marketplace_source" 99 false [];
    hn "cli/tests/plugin_cli.rs" "write_marketplace_source_with_explicit_empty_products" 117 false [];
    hn "cli/tests/plugin_cli.rs" "setup_local_marketplace" 138 false [];
    hn "cli/tests/plugin_cli.rs" "setup_unconfigured_local_marketplace" 152 false [];
    hn "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_explicit_empty_products" 160 false [];
    hn "cli/tests/plugin_cli.rs" "setup_configured_marketplace_without_manifest" 174 false [];
    hn "cli/tests/plugin_cli.rs" "setup_configured_marketplace_with_malformed_manifest" 187 false [];
    hn "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_implicit_system_roots" 209 false [];
    hn "cli/tests/plugin_cli.rs" "setup_custom_marketplace_under_implicit_system_root" 244 false [];
    hn "cli/tests/plugin_cli.rs" "remove_installed_plugin_config" 264 false [];
    hn "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_missing_source" 288 false [];
    hn "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_invalid_name" 302 false [];
    hn "cli/tests/plugin_cli.rs" "assert_configured_marketplace_snapshot_failure" 317 false [];
    hn "cli/tests/plugin_cli.rs" "assert_marketplace_failure" 332 false [];
    hn "cli/tests/plugin_cli.rs" "assert_plugin_list_succeeds_when_stdout_closes_early" 654 true
      [(Json_entry, "name", "value:macro:format", 2);
        (Json_entry, "source", "value:object", 2);
        (Json_entry, "source", "value:string", 3);
        (Json_entry, "package", "value:string", 3);
        (Json_entry, "name", "value:string", 1);
        (Json_entry, "plugins", "value:name:plugins", 1)];
    hn "cli/tests/plugin_cli.rs" "sample_remote_plugin_bundle" 1194 false [];
    hn "cli/tests/plugin_cli.rs" "new" 1222 true
      [(Json_entry, "id", "value:name:REMOTE_ID", 1);
        (Json_entry, "name", "value:string", 1);
        (Json_entry, "scope", "value:string", 1);
        (Json_entry, "installation_policy", "value:string", 1);
        (Json_entry, "authentication_policy", "value:string", 1);
        (Json_entry, "release", "value:object", 1);
        (Json_entry, "version", "value:string", 2);
        (Json_entry, "display_name", "value:string", 2);
        (Json_entry, "description", "value:string", 2);
        (Json_entry, "interface", "value:object", 2);
        (Json_entry, "bundle_download_url", "value:macro:format", 2);
        (Json_entry, "plugins", "value:array", 1);
        (Json_entry, "pagination", "value:object", 1);
        (Json_entry, "next_page_token", "value:null", 2);
        (Struct_field, "home", "owner:Self/form:shorthand", 1);
        (Struct_field, "server", "owner:Self/form:shorthand", 1);
        (Struct_field, "plugin", "owner:Self/form:shorthand", 1)];
    hn "cli/tests/plugin_cli.rs" "write_local_curated_marketplace" 1262 false
      [(Json_entry, "name", "value:string", 1);
        (Json_entry, "plugins", "value:array", 1);
        (Json_entry, "name", "value:string", 2);
        (Json_entry, "source", "value:object", 2);
        (Json_entry, "source", "value:string", 3);
        (Json_entry, "path", "value:string", 3);
        (Json_entry, "pluginId", "value:string", 1);
        (Json_entry, "name", "value:string", 1);
        (Json_entry, "marketplaceName", "value:string", 1);
        (Json_entry, "version", "value:string", 1);
        (Json_entry, "installed", "value:bool:false", 1);
        (Json_entry, "enabled", "value:bool:false", 1);
        (Json_entry, "source", "value:object", 1);
        (Json_entry, "source", "value:string", 2);
        (Json_entry, "path", "value:method:join", 2);
        (Json_entry, "installPolicy", "value:string", 1);
        (Json_entry, "authPolicy", "value:string", 1)];
    hn "cli/tests/plugin_cli.rs" "run" 1295 true [];
    hn "cli/tests/plugin_cli.rs" "success" 1309 true [];
    hn "cli/tests/plugin_cli.rs" "expected_remote_installation" 1320 false
      [(Json_entry, "installed", "value:array", 1);
        (Json_entry, "pluginId", "value:name:PLUGIN_KEY", 2);
        (Json_entry, "name", "value:string", 2);
        (Json_entry, "marketplaceName", "value:name:MARKETPLACE", 2);
        (Json_entry, "version", "value:string", 2);
        (Json_entry, "installed", "value:bool:true", 2);
        (Json_entry, "enabled", "value:name:enabled", 2);
        (Json_entry, "source", "value:object", 2);
        (Json_entry, "source", "value:string", 3);
        (Json_entry, "id", "value:name:REMOTE_ID", 3);
        (Json_entry, "installPolicy", "value:string", 2);
        (Json_entry, "authPolicy", "value:string", 2);
        (Json_entry, "available", "value:array", 1)];

    (* cli/tests/queue.rs *)
    hn "cli/tests/queue.rs" "socket_test_home" 31 false [];
    hn "cli/tests/queue.rs" "respond_to_queue_request" 40 true
      [(Json_entry, "id", "value:index:initialize", 1);
        (Json_entry, "result", "value:object", 1);
        (Json_entry, "userAgent", "value:string", 2);
        (Json_entry, "codexHome", "value:name:codex_home", 2);
        (Json_entry, "id", "value:index:request", 2);
        (Json_entry, "result", "value:object", 2);
        (Json_entry, "queuedSubmission", "value:object", 3);
        (Json_entry, "id", "value:string", 4);
        (Json_entry, "input", "value:index:request", 4);
        (Json_entry, "clientUserMessageId", "value:index:request", 4);
        (Json_entry, "id", "value:index:request", 2);
        (Json_entry, "error", "value:object", 2);
        (Json_entry, "code", "value:neg-number:32601", 3);
        (Json_entry, "message", "value:string", 3);
        (Json_entry, "id", "value:index:request", 2);
        (Json_entry, "error", "value:object", 2);
        (Json_entry, "code", "value:neg-number:32600", 3);
        (Json_entry, "message", "value:string", 3);
        (Json_entry, "result", "value:object", 2);
        (Json_entry, "thread", "value:object", 3);
        (Json_entry, "status", "value:object", 4);
        (Json_entry, "type", "value:string", 5);
        (Json_entry, "cwd", "value:string", 4);
        (Json_entry, "error", "value:object", 2);
        (Json_entry, "code", "value:neg-number:32603", 3);
        (Json_entry, "message", "value:string", 3)];
    hn "cli/tests/queue.rs" "run_remote_queue_command" 225 true [];
    hn "cli/tests/queue.rs" "wait_for_socket" 273 true [];
    hn "cli/tests/queue.rs" "assert_queue_rejects_daemon_bypass" 991 true [];

    (* cli/tests/rollout_trace.rs *)
    hn "cli/tests/rollout_trace.rs" "reduce_with_recording_binary" 333 true [];

    (* cli/tests/sandbox_cloud_config.rs *)
    hn "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox" 253 true [];
    hn "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox_command" 271 true [];

    (* cli/tests/sandbox_network_proxy.rs *)
    hn "cli/tests/sandbox_network_proxy.rs" "sandbox_unavailable" 18 false [];

    (* cli/tests/sandbox_tty.rs *)
    hn "cli/tests/sandbox_tty.rs" "run_probe" 93 true
      [(Pattern_field, "session", "owner:SpawnedProcess/form:shorthand", 1);
        (Pattern_field, "stdout_rx", "owner:SpawnedProcess/form:mut-shorthand", 1);
        (Pattern_field, "exit_rx", "owner:SpawnedProcess/form:shorthand", 1);
        (Pattern_field, "..", "owner:SpawnedProcess/form:spread", 1)];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hn "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 29 false [];
    hn "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 46 false [];
    hn "cli/tests/shared_sandbox_launcher.rs" "spawn_launcher" 95 false [];
    hn "cli/tests/shared_sandbox_launcher.rs" "start_launcher" 111 true [];
    hn "cli/tests/shared_sandbox_launcher.rs" "next_event" 120 true [];
    hn "cli/tests/shared_sandbox_launcher.rs" "stop_launcher" 160 true [];

    (* cli/tests/update.rs *)
    hn "cli/tests/update.rs" "codex_command" 6 false [];

    (* cli/tests/worktree.rs *)
    hn "cli/tests/worktree.rs" "git" 20 false [];
    hn "cli/tests/worktree.rs" "feed" 44 false [];
    hn "cli/tests/worktree.rs" "rejected_start" 77 true
      [(Struct_field, "rows", "owner:TerminalSize/value:number:40", 1); (Struct_field, "cols", "owner:TerminalSize/value:number:120", 1)];
    hn "cli/tests/worktree.rs" "worktree_start_and_fork" 151 true
      [(Json_entry, "config_toml", "value:object", 2);
        (Json_entry, "enterprise_managed", "value:array", 3);
        (Json_entry, "id", "value:string", 4);
        (Json_entry, "name", "value:string", 4);
        (Json_entry, "contents", "value:string", 4);
        (Struct_field, "rows", "owner:TerminalSize/value:number:40", 2);
        (Struct_field, "cols", "owner:TerminalSize/value:number:120", 2);
        (Struct_field, "rows", "owner:TerminalSize/value:number:80", 5);
        (Struct_field, "cols", "owner:TerminalSize/value:number:240", 5);
        (Json_entry, "config_toml", "value:object", 3);
        (Json_entry, "enterprise_managed", "value:array", 4);
        (Json_entry, "id", "value:string", 5);
        (Json_entry, "name", "value:string", 5);
        (Json_entry, "contents", "value:macro:format", 5);
        (Json_entry, "config_toml", "value:object", 3);
        (Json_entry, "enterprise_managed", "value:array", 4);
        (Json_entry, "id", "value:string", 5);
        (Json_entry, "name", "value:string", 5);
        (Json_entry, "contents", "value:macro:format", 5)];
    hn "cli/tests/worktree.rs" "drop" 279 false [];

    (* exec/tests/event_processor_with_json_output.rs *)
    hn "exec/tests/event_processor_with_json_output.rs" "final_answer_events" 1596 false
      [(Struct_field, "item", "owner:ItemCompletedEvent/value:struct:ExecThreadItem", 1);
        (Struct_field, "id", "owner:ExecThreadItem/value:method:to_string", 2);
        (Struct_field, "details", "owner:ExecThreadItem/value:path-call:AgentMessage", 2);
        (Struct_field, "text", "owner:AgentMessageItem/value:string", 3);
        (Struct_field, "phase", "owner:AgentMessageItem/value:none", 3);
        (Struct_field, "usage", "owner:TurnCompletedEvent/value:path-call:default", 1)];
    hn "exec/tests/event_processor_with_json_output.rs" "check_streamed_final_message" 1831 false
      [(Struct_field, "file_environment", "owner:AgentMessage/value:none", 1);
        (Struct_field, "moderation", "owner:AgentMessage/value:none", 1);
        (Struct_field, "id", "owner:AgentMessage/value:string", 1);
        (Struct_field, "text", "owner:AgentMessage/value:string", 1);
        (Struct_field, "phase", "owner:AgentMessage/value:none", 1);
        (Struct_field, "memory_citation", "owner:AgentMessage/value:none", 1);
        (Struct_field, "delivery", "owner:AgentMessage/value:none", 1);
        (Struct_field, "questions", "owner:AgentMessage/value:none", 1);
        (Struct_field, "intelligent_ui", "owner:AgentMessage/value:none", 1);
        (Struct_field, "thread_id", "owner:TurnCompletedNotification/value:string", 1);
        (Struct_field, "turn", "owner:TurnCompletedNotification/value:struct:Turn", 1);
        (Struct_field, "id", "owner:Turn/value:string", 2);
        (Struct_field, "client_turn_id", "owner:Turn/value:none", 2);
        (Struct_field, "root_turn_id", "owner:Turn/value:none", 2);
        (Struct_field, "items_view", "owner:Turn/value:path:Full", 2);
        (Struct_field, "items", "owner:Turn/form:shorthand", 2);
        (Struct_field, "status", "owner:Turn/value:path:Completed", 2);
        (Struct_field, "error", "owner:Turn/value:none", 2);
        (Struct_field, "started_at", "owner:Turn/value:none", 2);
        (Struct_field, "completed_at", "owner:Turn/value:none", 2);
        (Struct_field, "duration_ms", "owner:Turn/value:none", 2);
        (Struct_field, "events", "owner:CollectedThreadEvents/value:macro:vec", 1);
        (Struct_field, "usage", "owner:TurnCompletedEvent/value:path-call:default", 2);
        (Struct_field, "status", "owner:CollectedThreadEvents/value:path:InitiateShutdown", 1)];

    (* exec/tests/suite/approval_policy.rs *)
    hn "exec/tests/suite/approval_policy.rs" "run_exec_with_config" 7 true [];
    hn "exec/tests/suite/approval_policy.rs" "run_exec_with_auto_review_config" 34 true [];

    (* exec/tests/suite/completion_backfill_tests.rs *)
    hn "exec/tests/suite/completion_backfill_tests.rs" "body_contains" 17 false [];

    (* exec/tests/suite/daybreak.rs *)
    hn "exec/tests/suite/daybreak.rs" "started_thread" 9 false [];
    hn "exec/tests/suite/daybreak.rs" "configured_daybreak_exec" 225 true
      [(Json_entry, "auth_mode", "value:string", 1);
        (Json_entry, "tokens", "value:object", 1);
        (Json_entry, "id_token", "value:name:token", 2);
        (Json_entry, "access_token", "value:string", 2);
        (Json_entry, "refresh_token", "value:string", 2);
        (Json_entry, "account_id", "value:string", 2);
        (Json_entry, "last_refresh", "value:string", 1);
        (Json_entry, "models", "value:array", 1);
        (Json_entry, "slug", "value:string", 2);
        (Json_entry, "display_name", "value:string", 2);
        (Json_entry, "base_instructions", "value:string", 2);
        (Json_entry, "supported_reasoning_levels", "value:array", 2);
        (Json_entry, "shell_type", "value:string", 2);
        (Json_entry, "visibility", "value:string", 2);
        (Json_entry, "supported_in_api", "value:bool:true", 2);
        (Json_entry, "priority", "value:number:0", 2);
        (Json_entry, "support_verbosity", "value:bool:false", 2);
        (Json_entry, "truncation_policy", "value:object", 2);
        (Json_entry, "mode", "value:string", 3);
        (Json_entry, "limit", "value:number:10000", 3);
        (Json_entry, "experimental_supported_tools", "value:array", 2);
        (Json_entry, "available_access_programs", "value:object", 2);
        (Json_entry, "cyber", "value:array", 3);
        (Json_entry, "config_toml", "value:object", 1);
        (Json_entry, "enterprise_managed", "value:array", 2);
        (Json_entry, "accounts", "value:array", 1);
        (Json_entry, "id", "value:string", 2);
        (Json_entry, "workspace_backend_origin", "value:string", 2);
        (Json_entry, "account_routing_override", "value:string", 2)];

    (* exec/tests/suite/ephemeral.rs *)
    hn "exec/tests/suite/ephemeral.rs" "exec_sse_response" 10 false [];
    hn "exec/tests/suite/ephemeral.rs" "session_rollout_count" 18 false [];

    (* exec/tests/suite/resume.rs *)
    hn "exec/tests/suite/resume.rs" "find_session_file_containing_marker" 20 false [];
    hn "exec/tests/suite/resume.rs" "extract_conversation_id" 68 false [];
    hn "exec/tests/suite/resume.rs" "last_user_image_count" 80 false [];
    hn "exec/tests/suite/resume.rs" "exec_sse_response" 113 false [];
    hn "exec/tests/suite/resume.rs" "mount_exec_responses" 123 true [];

    (* exec/tests/suite/sandbox.rs *)
    hn "exec/tests/suite/sandbox.rs" "spawn_command_under_sandbox" 15 true
      [(Struct_field, "command", "owner:ExecParams/form:shorthand", 1);
        (Struct_field, "cwd", "owner:ExecParams/value:name:command_cwd", 1);
        (Struct_field, "expiration", "owner:ExecParams/value:number:1000", 1);
        (Struct_field, "capture_policy", "owner:ExecParams/value:path:ShellTool", 1);
        (Struct_field, "env", "owner:ExecParams/form:shorthand", 1);
        (Struct_field, "network", "owner:ExecParams/value:none", 1);
        (Struct_field, "network_environment_id", "owner:ExecParams/value:none", 1);
        (Struct_field, "sandbox_permissions", "owner:ExecParams/value:path:UseDefault", 1);
        (Struct_field, "windows_sandbox_level", "owner:ExecParams/value:path:Disabled", 1);
        (Struct_field, "justification", "owner:ExecParams/value:none", 1);
        (Struct_field, "arg0", "owner:ExecParams/value:none", 1)];
    hn "exec/tests/suite/sandbox.rs" "linux_sandbox_test_env" 101 true [];
    hn "exec/tests/suite/sandbox.rs" "can_apply_linux_sandbox_policy" 124 true [];
    hn "exec/tests/suite/sandbox.rs" "unix_sock_body" 419 false [];
    hn "exec/tests/suite/sandbox.rs" "run_code_under_sandbox" 505 true [];

    (* exec/tests/suite/seatbelt.rs *)
    hn "exec/tests/suite/seatbelt.rs" "workspace_fixture" 122 false [];
    hn "exec/tests/suite/seatbelt.rs" "permission_profile" 133 false [];
    hn "exec/tests/suite/seatbelt.rs" "denied_glob_profile" 154 false
      [(Struct_field, "pattern", "owner:GlobPattern/form:shorthand", 1)];
    hn "exec/tests/suite/seatbelt.rs" "run_sandboxed_command" 164 true [];
    hn "exec/tests/suite/seatbelt.rs" "run_path_command" 184 true [];
    hn "exec/tests/suite/seatbelt.rs" "assert_denied_read" 198 true [];
    hn "exec/tests/suite/seatbelt.rs" "assert_file_contents" 212 false [];
    hn "exec/tests/suite/seatbelt.rs" "run_shell_command" 216 true [];
    hn "exec/tests/suite/seatbelt.rs" "run_after_policy_applied" 236 true [];

    (* exec/tests/suite/server_error_exit.rs *)
    hn "exec/tests/suite/server_error_exit.rs" "command" 33 false [];
    hn "exec/tests/suite/server_error_exit.rs" "check_sigterm_cleanup" 102 true
      [(Json_entry, "cmd", "value:macro:format", 1);
        (Json_entry, "shell", "value:string", 1);
        (Json_entry, "login", "value:bool:false", 1);
        (Json_entry, "yield_time_ms", "value:number:60_000", 1)];

    (* exec/tests/suite/worktree.rs *)
    hn "exec/tests/suite/worktree.rs" "git" 24 false [];
    hn "exec/tests/suite/worktree.rs" "started_thread" 43 false [];
  ]


let live_helper_named_entry_case_count =
  List.length live_helper_named_entry_cases

let key file name line =
  file ^ "\t" ^ name ^ "\t" ^ string_of_int line

let row_keys =
  List.sort String.compare
    (List.map
       (fun c -> key c.hn_file c.hn_name c.hn_line)
       live_helper_named_entry_cases)

let all_entries =
  List.concat_map (fun c -> c.hn_entries)
    live_helper_named_entry_cases

let kind_count kind =
  List.length
    (List.filter (fun (k, _, _, _) -> k = kind)
       all_entries)

let kind_cases kind =
  List.length
    (List.filter
       (fun c ->
         List.exists (fun (k, _, _, _) -> k = kind)
           c.hn_entries)
       live_helper_named_entry_cases)

let subject_count subject =
  List.length
    (List.filter
       (fun (_, s, _, _) -> s = subject)
       all_entries)

let detail_count detail =
  List.length
    (List.filter
       (fun (_, _, d, _) -> d = detail)
       all_entries)

let contains hay needle =
  let n = String.length needle in
  let rec go i =
    i + n <= String.length hay
    && (String.sub hay i n = needle || go (i + 1))
  in
  go 0

let kind_subject_contains_count kind needle =
  List.length
    (List.filter
       (fun (k, s, _, _) -> k = kind && contains s needle)
       all_entries)

let kind_subject_count kind subject =
  List.length
    (List.filter
       (fun (k, s, _, _) -> k = kind && s = subject)
       all_entries)

let kind_detail_count kind detail =
  List.length
    (List.filter
       (fun (k, _, d, _) -> k = kind && d = detail)
       all_entries)

let kind_detail_contains_count kind needle =
  List.length
    (List.filter
       (fun (k, _, d, _) -> k = kind && contains d needle)
       all_entries)

let distinct strings =
  List.length (List.sort_uniq String.compare strings)

let subject_counts =
  List.map
    (fun s -> (s, subject_count s))
    (List.sort_uniq String.compare
       (List.map (fun (_, s, _, _) -> s) all_entries))

let domain_entries domain =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.hn_file = domain then
          List.length c.hn_entries
        else 0)
    0 live_helper_named_entry_cases

let domain_kind_count domain kind =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.hn_file = domain then
          List.length
            (List.filter
               (fun (k, _, _, _) -> k = kind)
               c.hn_entries)
        else 0)
    0 live_helper_named_entry_cases

let domain_rows domain =
  List.length
    (List.filter
       (fun c -> domain_of_file c.hn_file = domain)
       live_helper_named_entry_cases)

let domain_cases_with_entries domain =
  List.length
    (List.filter
       (fun c ->
         domain_of_file c.hn_file = domain
         && c.hn_entries <> [])
       live_helper_named_entry_cases)

let cases_with_kind_count n =
  List.length
    (List.filter
       (fun c ->
         List.length
           (List.sort_uniq compare
              (List.map (fun (k, _, _, _) -> k)
                 c.hn_entries))
         = n)
       live_helper_named_entry_cases)

let entries_of_async async_ =
  List.fold_left
    (fun acc c ->
      acc
      + if c.hn_async = async_ then
          List.length c.hn_entries
        else 0)
    0 live_helper_named_entry_cases

let max_entries kind_opt =
  List.fold_left
    (fun acc c ->
      max acc
        (List.length
           (List.filter
              (fun (k, _, _, _) ->
                match kind_opt with
                | None -> true
                | Some kind -> k = kind)
              c.hn_entries)))
    0 live_helper_named_entry_cases

let depth_count n =
  List.length
    (List.filter (fun (_, _, _, d) -> d = n)
       all_entries)

let live_helper_named_entry_goldens_check () =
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
  let round49_keys =
    List.sort String.compare
      (List.map
         (fun c ->
           let open
             Codex_cli_live_test_helper_postfix_surface
           in
           key c.hp_file c.hp_name c.hp_line)
         Codex_cli_live_test_helper_postfix_surface
         .live_helper_postfix_cases)
  in
  [
    ( "141 helper rows, set equals round-20 Helper_fn \
       registry and round-49 rows",
      live_helper_named_entry_case_count = 141
      && row_keys = registry_keys
      && row_keys = round49_keys );
    ( "row order and async flags agree with round 49, \
       55 async",
      List.length
        (List.filter (fun c -> c.hn_async)
           live_helper_named_entry_cases)
      = 55
      && List.for_all2
           (fun c d ->
             let open
               Codex_cli_live_test_helper_postfix_surface
             in
             c.hn_file = d.hp_file
             && c.hn_name = d.hp_name
             && c.hn_line = d.hp_line
             && c.hn_async = d.hp_async)
           live_helper_named_entry_cases
           Codex_cli_live_test_helper_postfix_surface
           .live_helper_postfix_cases );
    ( "296 entries in 30 helpers, 111 spelling none",
      List.length all_entries = 296
      && List.length
           (List.filter
              (fun c -> c.hn_entries <> [])
              live_helper_named_entry_cases)
         = 30 );
    ( "async 215 against sync 81 entries, 20 async \
       and 10 sync helpers carrying",
      entries_of_async true = 215
      && entries_of_async false = 81
      && List.length
           (List.filter
              (fun c -> c.hn_async && c.hn_entries <> [])
              live_helper_named_entry_cases)
         = 20
      && List.length
           (List.filter
              (fun c ->
                (not c.hn_async) && c.hn_entries <> [])
              live_helper_named_entry_cases)
         = 10 );
    ( "195 integration, 75 exec, 20 support, 6 doctor \
       entries",
      domain_entries Integration_helper = 195
      && domain_entries Exec_helper = 75
      && domain_entries Support_helper = 20
      && domain_entries Doctor_helper = 6 );
    ( "95/32/5/9 rows, 21/6/1/2 carrying entries by \
       domain",
      domain_rows Integration_helper = 95
      && domain_rows Exec_helper = 32
      && domain_rows Doctor_helper = 5
      && domain_rows Support_helper = 9
      && domain_cases_with_entries Integration_helper
         = 21
      && domain_cases_with_entries Exec_helper = 6
      && domain_cases_with_entries Doctor_helper = 1
      && domain_cases_with_entries Support_helper
         = 2 );
    ( "39 files define helpers, 18 carry entries",
      distinct
        (List.map (fun c -> c.hn_file)
           live_helper_named_entry_cases)
      = 39
      && distinct
           (List.map (fun c -> c.hn_file)
              (List.filter
                 (fun c -> c.hn_entries <> [])
                 live_helper_named_entry_cases))
         = 18 );
    ( "max 29 entries in one helper, top three hold \
       79",
      max_entries None = 29
      && List.fold_left
           (fun acc c ->
             acc
             + if
                 c.hn_name = "configured_daybreak_exec"
                 || c.hn_name
                    = "respond_to_queue_request"
                 || c.hn_name
                    = "check_streamed_final_message"
               then List.length c.hn_entries
               else 0)
           0 live_helper_named_entry_cases
         = 79 );
    ( "Json_entry 194 in 16, integration 161, exec \
       33, support/doctor none, max 29",
      kind_count Json_entry = 194
      && kind_cases Json_entry = 16
      && domain_kind_count Integration_helper
           Json_entry
         = 161
      && domain_kind_count Exec_helper Json_entry = 33
      && domain_kind_count Support_helper Json_entry
         = 0
      && domain_kind_count Doctor_helper Json_entry
         = 0
      && max_entries (Some Json_entry) = 29 );
    ( "json keys id 14, name 12, source 9, \
       enterprise_managed 8, config_toml 7, contents 5",
      kind_subject_count Json_entry "id" = 14
      && kind_subject_count Json_entry "name" = 12
      && kind_subject_count Json_entry "source" = 9
      && kind_subject_count Json_entry
           "enterprise_managed"
         = 8
      && kind_subject_count Json_entry "config_toml"
         = 7
      && kind_subject_count Json_entry "contents" = 5
      && kind_subject_count Json_entry "dynamic:flag"
         = 1 );
    ( "json values string 87, object 29, array 23, \
       name 16, bool 10, macro 8",
      kind_detail_count Json_entry "value:string" = 87
      && kind_detail_count Json_entry "value:object"
         = 29
      && kind_detail_count Json_entry "value:array"
         = 23
      && kind_detail_contains_count Json_entry
           "value:name:"
         = 16
      && kind_detail_contains_count Json_entry
           "value:bool:"
         = 10
      && kind_detail_count Json_entry "value:bool:false"
         = 7
      && kind_detail_contains_count Json_entry
           "value:macro:"
         = 8
      && kind_detail_count Json_entry
           "value:macro:format"
         = 7 );
    ( "json values index 6, field issuer 4, neg-number \
       3, number 3, call layer 2, null 2",
      kind_detail_contains_count Json_entry
        "value:index:"
      = 6
      && kind_detail_count Json_entry
           "value:index:request"
         = 5
      && kind_detail_count Json_entry
           "value:field:issuer"
         = 4
      && kind_detail_contains_count Json_entry
           "value:neg-number:"
         = 3
      && kind_detail_contains_count Json_entry
           "value:number:"
         = 3
      && kind_detail_count Json_entry "value:call:layer"
         = 2
      && kind_detail_count Json_entry "value:null" = 2
      && kind_detail_count Json_entry
           "value:method:join"
         = 1 );
    ( "Struct_field 98 in 16, exec 42, integration \
       30, support 20, doctor 6, max 24",
      kind_count Struct_field = 98
      && kind_cases Struct_field = 16
      && domain_kind_count Exec_helper Struct_field
         = 42
      && domain_kind_count Integration_helper
           Struct_field
         = 30
      && domain_kind_count Support_helper Struct_field
         = 20
      && domain_kind_count Doctor_helper Struct_field
         = 6
      && max_entries (Some Struct_field) = 24 );
    ( "struct explicit 68 against shorthand 30, no \
       spread in a literal",
      kind_detail_contains_count Struct_field "/value:"
      = 68
      && kind_detail_contains_count Struct_field
           "/form:shorthand"
         = 30
      && kind_subject_count Struct_field ".." = 0 );
    ( "struct owners Self 25, ExecParams 11, Turn 10, \
       AgentMessage 9, three owners at 8",
      kind_detail_contains_count Struct_field
        "owner:Self/"
      = 25
      && kind_detail_contains_count Struct_field
           "owner:ExecParams/"
         = 11
      && kind_detail_contains_count Struct_field
           "owner:Turn/"
         = 10
      && kind_detail_contains_count Struct_field
           "owner:AgentMessage/"
         = 9
      && kind_detail_contains_count Struct_field
           "owner:RemoteAppServerConnectArgs/"
         = 8
      && kind_detail_contains_count Struct_field
           "owner:TerminalSize/"
         = 8
      && kind_detail_contains_count Struct_field
           "owner:MarketplaceConfigUpdate/"
         = 8 );
    ( "struct values none 20, string 10, number 9, \
       path-call 7, path 6, struct 3",
      kind_detail_contains_count Struct_field
        "/value:none"
      = 20
      && kind_detail_contains_count Struct_field
           "/value:string"
         = 10
      && kind_detail_contains_count Struct_field
           "/value:number:"
         = 9
      && kind_detail_contains_count Struct_field
           "/value:path-call:"
         = 7
      && kind_detail_contains_count Struct_field
           "/value:path:"
         = 6
      && kind_detail_contains_count Struct_field
           "/value:struct:"
         = 3
      && kind_detail_contains_count Struct_field
           "/value:borrow:array"
         = 2 );
    ( "Pattern_field 4 in run_probe: shorthand 2, \
       mut-shorthand 1, spread 1",
      kind_count Pattern_field = 4
      && kind_cases Pattern_field = 1
      && kind_detail_contains_count Pattern_field
           "owner:SpawnedProcess/form:shorthand"
         = 2
      && kind_detail_count Pattern_field
           "owner:SpawnedProcess/form:mut-shorthand"
         = 1
      && kind_subject_count Pattern_field ".." = 1
      && kind_subject_count Pattern_field "session" = 1
      && kind_subject_count Pattern_field "stdout_rx"
         = 1
      && kind_subject_count Pattern_field "exit_rx" = 1 );
    ( "one kind 27 helpers, two kinds 3, three kinds \
       none, empty 111",
      cases_with_kind_count 1 = 27
      && cases_with_kind_count 2 = 3
      && cases_with_kind_count 3 = 0
      && cases_with_kind_count 0 = 111 );
    ( "174 distinct subjects, id 17 the mode, home/rows/\
       cols 4 each among struct fields",
      distinct (List.map (fun (_, s, _, _) -> s)
                  all_entries)
      = 174
      && subject_count "id" = 17
      && kind_subject_count Struct_field "home" = 4
      && kind_subject_count Struct_field "rows" = 4
      && kind_subject_count Struct_field "cols" = 4
      && List.length
           (List.filter (fun (_, n) -> n = 1)
              subject_counts)
         = 127 );
    ( "86 distinct details, value:string 87 the mode",
      distinct (List.map (fun (_, _, d, _) -> d)
                  all_entries)
      = 86
      && detail_count "value:string" = 87
      && detail_count "owner:Self/form:shorthand" = 20 );
    ( "brace depth 1/2/3/4/5/8 as 151/79/29/16/20/1, \
       none at 0/6/7",
      depth_count 1 = 151
      && depth_count 2 = 79
      && depth_count 3 = 29
      && depth_count 4 = 16
      && depth_count 5 = 20
      && depth_count 8 = 1
      && depth_count 0 = 0
      && depth_count 6 = 0
      && depth_count 7 = 0 );
    ( "recheck rounds 28/44: json 194 with one dynamic \
       key, struct+pattern fields 102",
      kind_count Json_entry = 194
      && kind_subject_contains_count Json_entry
           "dynamic:"
         = 1
      && kind_count Struct_field
         + kind_count Pattern_field
         = 102
      && kind_count Struct_field
         + kind_count Pattern_field
         - 1
         = 101 );
  ]
