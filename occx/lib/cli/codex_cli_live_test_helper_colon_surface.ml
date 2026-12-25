(* Cli completeness deepening round 58: live-test
   helper-body colon surface (2026-12-25;
   upstream 52baeae).

   Remaining untranscribed cli surface was 0; rounds
   20/22/24/26-57 transcribed the helper definitions,
   imports, attributes and helper-body async/time,
   filesystem, JSON, network, environment/
   configuration, process-launch, assertion/failure,
   text, collection/iterator, conversion/ownership,
   control-flow, macro-invocation, scalar-literal,
   binding, value-operator, projection, method-call,
   free/path-call, constructor/variant, borrow/
   reference, closure, aggregate, explicit-type,
   postfix-operator, named-entry, pattern, brace-block,
   bracket-group, string-escape, comment,
   trailing-comma and semicolon surfaces, but no round
   registered the single colons the 141 helper fns
   themselves spell -- the json! keys that build every
   RPC fixture, the struct-literal fields that spell
   out the protocol events, and the type ascriptions
   round 48 counted only from the type side.  This
   module transcribes that surface 1:1 per helper, in
   body order, over all 67 live-test .rs files
   (string/comment/raw-string aware, nested fn bodies
   excluded from their parent and counted in their
   own row, closure bodies included; the fn census
   reconciles exactly 565 = 424 cases + 141 helpers,
   the (file, name, line) row set and order equal the
   round-20 Helper_fn set and the round-57 rows
   exactly with async agreement): 302 entries in 33
   helpers, the other 108 spelling no single colon
   in-body.  Async-led: 21 of 55 async helpers carry
   226 entries against 12 of 86 sync carrying 76.
   Domains integration 211 entries in 23 helpers,
   exec 75/8, support 16/2, doctor 0/0 -- no doctor
   helper spells a colon at all; 39 files define
   helpers, 18 carry entries; max 30 in
   respond_to_queue_request, then
   configured_daybreak_exec 29, the two scenario
   helpers 27 each -- the four hold 113 of the 302;
   the widest sync helper is
   check_streamed_final_message at 23.  The subject
   is the key as written for a json! entry
   (computed:flag for the one computed key),
   owner.field for a struct-literal field, and the
   bound, parameter or const name for a type
   ascription (Ok(item) for the two let-else
   extractions); the detail is the value head form
   after the colon (string, object, array, bool,
   number, null, name:/call:/chain:/macro:/
   path:/path-call:/path-struct:/struct: with the
   head, string-chain, slice) or the normalized type
   spelling itself; the int is the brace depth of
   the colon inside the helper body (0 at body top
   level; struct and json! braces count, so it is
   syntactic nesting, not block nesting alone).
   Keys, field names and type spellings only, no
   fixture values.

   - Json_key_colon 194 in 16 helpers (161 async
     against 33 sync), 193 string keys plus the one
     computed (flag) key in daemon_startup, the
     only colon in the helpers whose left side is
     not a literal: 102 distinct keys, id 14 the
     mode, then name 12, source 9, enterprise_
     managed 8, config_toml 7, contents 5; 68 keys
     are singletons.  Value heads string 87, object
     29, array 23, name 22, bool 10, macro 8
     (format 7, env 1), number 6, chain 5, call 2,
     null 2; never a path, path-call or slice --
     json! values are literals, interpolations and
     nested containers only.  Depth never 0: the
     shallowest key sits inside the json! object
     brace at depth 1 (71), then 2 holds 61, 3
     holds 27, 4 holds 16, 5 holds 18 and the
     deepest 8 holds 1.
   - Field_colon 68 in 10 helpers (37 sync against
     31 async, the only sync-led kind), 58 distinct
     owner.field subjects over 14 owners:
     AgentMessage, Turn and ExecParams 9 each,
     RemoteAppServerConnectArgs and TerminalSize 8
     each, MarketplaceConfigUpdate 7, Self 5;
     TerminalSize.rows and .cols 4 each the modal
     fields.  Value heads name 24 (None 20 of
     them -- the protocol-event fixtures are mostly
     spelled-out absences), number 9, string-chain
     7, path-call 7 (default 3, new 2), path 6,
     bool and string 3 each, chain and slice 2
     each, path-struct, call and macro 1 each.
     Depth 1 holds 48, 2 holds 16, 3 and 5 hold 2
     each; never depth 0, a field always sits
     inside its literal brace.  No struct-pattern
     field colon anywhere: the one struct pattern
     (round 51 SpawnedProcess) spells shorthand
     fields only, and no label, range or
     qualified-path colon occurs in-body either.
   - Let_type_colon 34 in 17 helpers, reconciling
     term for term with round 48 Let_annotation:
     Value 11 plus serde_json::Value 4, BTreeMap
     <_, _> 4, Vec<_> 3, Vec<String> and
     Result<Value, _> 2 each, the VecDeque and Vec
     tuple queues, &[u8], String,
     ThreadStartResponse, BTreeMap<String, Value>,
     HashMap<String, String> and the &mut (dyn
     tokio::io::AsyncRead + Unpin) reader
     singletons; subjects body 3, output, settings,
     params and Ok(item) 2 each.  20 of the 34 sit
     at depth 0, the only kind that does besides
     the closure and const ascriptions.
     Closure_param_colon 5 in 4 helpers, every one
     integration, reconciling with round 48
     Closure_param_type: &wiremock::Request 4
     (request 3, the wildcard 1) and the contents
     &str 1.  Const_type_colon 1, the MODEL_LABEL
     &str in daemon_startup.  The 40 type colons
     are exactly round 48's in-body ascription
     layer (34 let + 5 closure + 1 const) seen from
     the punctuation side; its turbofish and cast
     spellings carry no single colon and its
     signature colons sit outside the body.
   - 186 distinct subjects, id 14 the mode; 138
     singletons.  68 distinct details, string 90
     the mode, then object 29 and array 23.
     Brace depth 0 holds 24 entries (20 let, 3
     closure, 1 const -- every depth-0 colon is a
     type ascription), 1 holds 126, 2 holds 80, 3
     holds 31, 4 holds 16, 5 holds 22, 7 holds 2
     (the two resume let-else extractions), 8 the
     deepest 1; depth 6 holds none.  Kinds per
     helper: 23 carry one kind, 7 two, 1 three, 2
     four, 108 none; no helper spells all five.
     Doctor carries nothing, support only field
     and let (15/1), exec no closure or const.

   Outside the taxonomy, counted here: the 141
   bodies spell 2,714 colon characters in all --
   these 302 single colons plus 2,412 inside the
   1,206 path separators ::, which stay with the
   call, constructor and type rounds; signature
   parameter and bound colons sit outside the body
   with round 48.  Recheck of rounds 28/39/48/51/57
   against this extractor (registered, earlier
   rounds not rewritten): the row set, order and
   async flags reproduce round 57 exactly; the 40
   type colons reproduce round 48's let, closure
   and const ascriptions spelling for spelling;
   round 39's 34 ascribed bindings are the 34
   Let_type_colon entries; the 194 json! keys sit
   inside round 28's 39 Json_macro sites; round
   51's struct pattern contributes no field colon.
   Extractor deviations found and fixed this round,
   each pinned by the goldens: the computed
   (flag) json! key first read as an odd
   predecessor, the two let Ok(item) : Result
   ascriptions first lost their subject to the
   closing paren, and field colons inside
   let-bound struct literals first read as type
   ascriptions until the intervening = was
   required to be absent.  The漏登记 is the colon
   layer itself: 302 separators no round registered
   as a surface, in particular the 194 json! keys
   and the 68 spelled-out protocol fields.  No
   production deviation found this round (test-only
   surface, no production cli code touched).
   Goldens cross-check the row set against the
   round-20 Helper_fn registry and the round-57
   rows (exact set and order equality on
   file/name/line, async agreement), pin every
   kind, subject and shape, per-domain splits and
   depths.  Nothing here runs a test; live replay
   of the 424 stays with the differential loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (helper colon data is upstream semantics
   copied 1:1; keys, field names, type spellings
   and counts only, no fixture values). *)


type helper_colon_kind =
  | Json_key_colon
  | Field_colon
  | Let_type_colon
  | Closure_param_colon
  | Const_type_colon

type helper_colon_domain =
  | Doctor_helper
  | Integration_helper
  | Exec_helper
  | Support_helper

type live_helper_colon_case = {
  hcol_file : string;
  hcol_name : string;
  hcol_line : int;
  hcol_async : bool;
  hcol_entries :
    (helper_colon_kind * string * string * int) list;
      (* kind, key/owner.field/bound name, value head
         form or type spelling, brace depth, in body
         order *)
}

let hcol file name line async_ entries =
  {
    hcol_file = file;
    hcol_name = name;
    hcol_line = line;
    hcol_async = async_;
    hcol_entries = entries;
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

let live_helper_colon_cases =
  [

    (* cli/tests/app_server.rs *)
    hcol "cli/tests/app_server.rs" "codex_command" 14 false
      [];

    (* cli/tests/app_server_daemon/package.rs *)
    hcol "cli/tests/app_server_daemon/package.rs" "packaged_daemon_launch" 21 false
      [(Json_key_colon, "version", "macro:env", 1);
       (Json_key_colon, "target", "name:target", 1);
       (Json_key_colon, "entrypoint", "string", 1);
       (Let_type_colon, "output", "Value", 0);
       (Let_type_colon, "output", "Value", 1)];

    (* cli/tests/app_server_daemon/support.rs *)
    hcol "cli/tests/app_server_daemon/support.rs" "new" 24 false
      [(Field_colon, "Self.unmanaged", "name:None", 1)];
    hcol "cli/tests/app_server_daemon/support.rs" "command" 75 false
      [];
    hcol "cli/tests/app_server_daemon/support.rs" "lifecycle" 81 false
      [];
    hcol "cli/tests/app_server_daemon/support.rs" "pid" 94 false
      [];
    hcol "cli/tests/app_server_daemon/support.rs" "drop" 104 false
      [];
    hcol "cli/tests/app_server_daemon/support.rs" "signal" 116 false
      [];
    hcol "cli/tests/app_server_daemon/support.rs" "wait_for_exit" 126 false
      [];

    (* cli/tests/app_server_daemon_windows.rs *)
    hcol "cli/tests/app_server_daemon_windows.rs" "drop" 56 false
      [];

    (* cli/tests/cloud_config.rs *)
    hcol "cli/tests/cloud_config.rs" "for_backend" 59 true
      [];
    hcol "cli/tests/cloud_config.rs" "new" 105 true
      [(Json_key_colon, "config_toml", "object", 1);
       (Json_key_colon, "enterprise_managed", "array", 2);
       (Json_key_colon, "id", "string", 3);
       (Json_key_colon, "name", "string", 3);
       (Json_key_colon, "contents", "name:managed_config", 3)];
    hcol "cli/tests/cloud_config.rs" "command" 142 false
      [];
    hcol "cli/tests/cloud_config.rs" "output" 160 true
      [];
    hcol "cli/tests/cloud_config.rs" "assert_user_config_unchanged" 173 false
      [];
    hcol "cli/tests/cloud_config.rs" "mock_startup_bundle" 475 true
      [(Closure_param_colon, "contents", "&str", 0);
       (Json_key_colon, "enterprise_managed", "array", 2);
       (Json_key_colon, "id", "string", 3);
       (Json_key_colon, "name", "string", 3);
       (Json_key_colon, "contents", "name:contents", 3);
       (Json_key_colon, "config_toml", "call:layer", 1);
       (Json_key_colon, "requirements_toml", "call:layer", 1)];
    hcol "cli/tests/cloud_config.rs" "successful_json" 535 true
      [];
    hcol "cli/tests/cloud_config.rs" "check_registration" 764 true
      [(Let_type_colon, "paths", "Vec<_>", 0)];

    (* cli/tests/common/remote_exec.rs *)
    hcol "cli/tests/common/remote_exec.rs" "start" 38 true
      [(Field_colon, "RemoteAppServerConnectArgs.required_human_approval", "bool", 1);
       (Field_colon, "RemoteAppServerConnectArgs.endpoint", "path-struct:UnixSocket", 1);
       (Field_colon, "RemoteAppServerConnectArgs.client_name", "string-chain", 1);
       (Field_colon, "RemoteAppServerConnectArgs.client_version", "string-chain", 1);
       (Field_colon, "RemoteAppServerConnectArgs.experimental_api", "bool", 1);
       (Field_colon, "RemoteAppServerConnectArgs.mcp_server_openai_form_elicitation", "bool", 1);
       (Field_colon, "RemoteAppServerConnectArgs.opt_out_notification_methods", "path-call:new", 1);
       (Field_colon, "RemoteAppServerConnectArgs.channel_capacity", "name:DEFAULT_IN_PROCESS_CHANNEL_CAPACITY", 1);
       (Let_type_colon, "started", "ThreadStartResponse", 0);
       (Field_colon, "ThreadStart.request_id", "path-call:Integer", 1);
       (Field_colon, "ThreadStart.params", "path-call:default", 1);
       (Field_colon, "Self.caller_home", "path-call:new", 1);
       (Field_colon, "Self.codex", "chain:codex", 1);
       (Field_colon, "Self._server", "name:server", 1);
       (Field_colon, "Self._model", "name:model", 1)];
    hcol "cli/tests/common/remote_exec.rs" "caller_command" 109 false
      [];

    (* cli/tests/daemon_startup.rs *)
    hcol "cli/tests/daemon_startup.rs" "check_terminal_resume_procfs" 16 false
      [];
    hcol "cli/tests/daemon_startup.rs" "daemon_startup" 241 true
      [(Const_type_colon, "MODEL_LABEL", "&str", 0);
       (Let_type_colon, "steps", "VecDeque<(&str, &[u8])>", 0);
       (Let_type_colon, "input", "&[u8]", 2);
       (Json_key_colon, "timestamp", "string", 4);
       (Json_key_colon, "type", "string", 4);
       (Json_key_colon, "payload", "object", 4);
       (Json_key_colon, "session_id", "name:thread_id", 5);
       (Json_key_colon, "id", "name:thread_id", 5);
       (Json_key_colon, "timestamp", "string", 5);
       (Json_key_colon, "cwd", "name:workspace_path", 5);
       (Json_key_colon, "originator", "string", 5);
       (Json_key_colon, "cli_version", "string", 5);
       (Json_key_colon, "source", "string", 5);
       (Json_key_colon, "model_provider", "string", 5);
       (Json_key_colon, "timestamp", "string", 4);
       (Json_key_colon, "type", "string", 4);
       (Json_key_colon, "payload", "object", 4);
       (Json_key_colon, "type", "string", 5);
       (Json_key_colon, "message", "string", 5);
       (Json_key_colon, "kind", "string", 5);
       (Field_colon, "TerminalSize.rows", "number", 2);
       (Field_colon, "TerminalSize.cols", "number", 2);
       (Let_type_colon, "queries", "Vec<(&str, &[u8])>", 1);
       (Let_type_colon, "text", "String", 3);
       (Let_type_colon, "settings", "serde_json::Value", 5);
       (Let_type_colon, "settings", "serde_json::Value", 7);
       (Json_key_colon, "computed:flag", "bool", 8)];

    (* cli/tests/debug_clear_memories.rs *)
    hcol "cli/tests/debug_clear_memories.rs" "codex_command" 9 false
      [];

    (* cli/tests/debug_models.rs *)
    hcol "cli/tests/debug_models.rs" "codex_command" 6 false
      [];

    (* cli/tests/doctor_enterprise_network.rs *)
    hcol "cli/tests/doctor_enterprise_network.rs" "local_provider" 24 true
      [];
    hcol "cli/tests/doctor_enterprise_network.rs" "local_command" 46 false
      [];
    hcol "cli/tests/doctor_enterprise_network.rs" "doctor_report" 454 false
      [];

    (* cli/tests/doctor_path_safety.rs *)
    hcol "cli/tests/doctor_path_safety.rs" "new" 36 false
      [];
    hcol "cli/tests/doctor_path_safety.rs" "command" 118 false
      [];

    (* cli/tests/exec_server.rs *)
    hcol "cli/tests/exec_server.rs" "codex_command" 64 false
      [];
    hcol "cli/tests/exec_server.rs" "assert_pat_registry_reload" 219 true
      [(Json_key_colon, "config_toml", "object", 1);
       (Json_key_colon, "enterprise_managed", "array", 2);
       (Json_key_colon, "requirements_toml", "object", 1);
       (Json_key_colon, "enterprise_managed", "array", 2);
       (Json_key_colon, "personal_access_token", "string", 1);
       (Json_key_colon, "chatgpt_user_id", "string", 1);
       (Json_key_colon, "chatgpt_account_id", "string", 1);
       (Json_key_colon, "chatgpt_plan_type", "string", 1);
       (Json_key_colon, "chatgpt_account_is_fedramp", "bool", 1);
       (Json_key_colon, "chatgpt_user_id", "string", 2);
       (Json_key_colon, "chatgpt_account_id", "name:account", 2);
       (Json_key_colon, "chatgpt_plan_type", "string", 2);
       (Json_key_colon, "chatgpt_account_is_fedramp", "bool", 2);
       (Closure_param_colon, "_", "&wiremock::Request", 0);
       (Json_key_colon, "detail", "object", 2);
       (Json_key_colon, "code", "string", 3)];
    hcol "cli/tests/exec_server.rs" "accept_parent_lifetime_websocket" 1041 true
      [];
    hcol "cli/tests/exec_server.rs" "registered_parent_lifetime_executor_public_key" 1054 true
      [(Let_type_colon, "body", "serde_json::Value", 0)];
    hcol "cli/tests/exec_server.rs" "proxy_parent_lifetime_relay" 1069 true
      [];
    hcol "cli/tests/exec_server.rs" "send_json_line" 1241 true
      [];
    hcol "cli/tests/exec_server.rs" "wait_for_response" 1300 true
      [(Let_type_colon, "message", "serde_json::Value", 1)];
    hcol "cli/tests/exec_server.rs" "assert_metric_point" 1320 false
      [];

    (* cli/tests/features.rs *)
    hcol "cli/tests/features.rs" "codex_command" 22 false
      [];

    (* cli/tests/login.rs *)
    hcol "cli/tests/login.rs" "codex_command" 33 false
      [];
    hcol "cli/tests/login.rs" "workload_identity_command" 39 false
      [];
    hcol "cli/tests/login.rs" "write_file_auth_config" 51 false
      [];
    hcol "cli/tests/login.rs" "read_auth_json" 59 false
      [];

    (* cli/tests/marketplace_add.rs *)
    hcol "cli/tests/marketplace_add.rs" "codex_command" 11 false
      [];
    hcol "cli/tests/marketplace_add.rs" "write_marketplace_source" 17 false
      [];

    (* cli/tests/marketplace_remove.rs *)
    hcol "cli/tests/marketplace_remove.rs" "codex_command" 12 false
      [];
    hcol "cli/tests/marketplace_remove.rs" "configured_marketplace_update" 18 false
      [(Field_colon, "MarketplaceConfigUpdate.source_type", "string", 1);
       (Field_colon, "MarketplaceConfigUpdate.source", "string", 1);
       (Field_colon, "MarketplaceConfigUpdate.ref_name", "call:Some", 1);
       (Field_colon, "MarketplaceConfigUpdate.sparse_paths", "slice", 1)];
    hcol "cli/tests/marketplace_remove.rs" "write_installed_marketplace" 27 false
      [];

    (* cli/tests/marketplace_upgrade.rs *)
    hcol "cli/tests/marketplace_upgrade.rs" "codex_command" 10 false
      [];

    (* cli/tests/mcp_add_remove.rs *)
    hcol "cli/tests/mcp_add_remove.rs" "codex_command" 17 false
      [];

    (* cli/tests/mcp_list.rs *)
    hcol "cli/tests/mcp_list.rs" "codex_command" 32 false
      [];
    hcol "cli/tests/mcp_list.rs" "configure_http_oauth_server" 38 true
      [];

    (* cli/tests/mcp_login.rs *)
    hcol "cli/tests/mcp_login.rs" "new" 41 true
      [];
    hcol "cli/tests/mcp_login.rs" "with_scopes" 45 true
      [];
    hcol "cli/tests/mcp_login.rs" "mount_oauth" 75 true
      [(Json_key_colon, "issuer", "chain:self", 1);
       (Json_key_colon, "authorization_endpoint", "macro:format", 1);
       (Json_key_colon, "token_endpoint", "macro:format", 1);
       (Json_key_colon, "response_types_supported", "array", 1);
       (Json_key_colon, "code_challenge_methods_supported", "array", 1);
       (Json_key_colon, "scopes_supported", "array", 1);
       (Json_key_colon, "authorization_response_iss_parameter_supported", "bool", 1);
       (Json_key_colon, "token_endpoint_auth_methods_supported", "array", 1);
       (Closure_param_colon, "request", "&wiremock::Request", 0);
       (Let_type_colon, "body", "BTreeMap<_, _>", 1);
       (Json_key_colon, "access_token", "string", 1);
       (Json_key_colon, "token_type", "string", 1);
       (Json_key_colon, "refresh_token", "string", 1);
       (Json_key_colon, "scope", "string", 1)];
    hcol "cli/tests/mcp_login.rs" "mount_resource_metadata" 112 true
      [(Json_key_colon, "resource", "chain:self", 1);
       (Json_key_colon, "authorization_servers", "array", 1);
       (Json_key_colon, "scopes_supported", "name:scopes", 1)];
    hcol "cli/tests/mcp_login.rs" "start" 136 true
      [];
    hcol "cli/tests/mcp_login.rs" "read_authorization_url" 173 true
      [];
    hcol "cli/tests/mcp_login.rs" "callback" 201 false
      [(Let_type_colon, "params", "BTreeMap<_, _>", 0)];
    hcol "cli/tests/mcp_login.rs" "finish" 212 true
      [];
    hcol "cli/tests/mcp_login.rs" "assert_no_browser_exchanges_pasted_callback_and_saves_credentials" 332 true
      [(Let_type_colon, "params", "BTreeMap<_, _>", 0);
       (Let_type_colon, "tokens", "Vec<_>", 0);
       (Let_type_colon, "exchange", "BTreeMap<_, _>", 0);
       (Let_type_colon, "credentials", "BTreeMap<String, Value>", 0);
       (Json_key_colon, "server_name", "string", 1);
       (Json_key_colon, "server_url", "chain:fixture", 1);
       (Json_key_colon, "issuer", "chain:fixture", 1);
       (Json_key_colon, "client_id", "string", 1);
       (Json_key_colon, "access_token", "string", 1);
       (Json_key_colon, "refresh_token", "string", 1);
       (Json_key_colon, "expires_at", "null", 1);
       (Json_key_colon, "scopes", "array", 1)];

    (* cli/tests/plugin_cli.rs *)
    hcol "cli/tests/plugin_cli.rs" "marketplace_list_row" 38 false
      [];
    hcol "cli/tests/plugin_cli.rs" "codex_command" 46 false
      [];
    hcol "cli/tests/plugin_cli.rs" "codex_command_in" 53 false
      [];
    hcol "cli/tests/plugin_cli.rs" "configured_local_marketplace" 59 false
      [(Field_colon, "MarketplaceConfigUpdate.source_type", "string", 1);
       (Field_colon, "MarketplaceConfigUpdate.ref_name", "name:None", 1);
       (Field_colon, "MarketplaceConfigUpdate.sparse_paths", "slice", 1)];
    hcol "cli/tests/plugin_cli.rs" "write_plugins_enabled_config" 68 false
      [];
    hcol "cli/tests/plugin_cli.rs" "write_marketplace_source_with_manifest" 78 false
      [];
    hcol "cli/tests/plugin_cli.rs" "write_marketplace_source" 99 false
      [];
    hcol "cli/tests/plugin_cli.rs" "write_marketplace_source_with_explicit_empty_products" 117 false
      [];
    hcol "cli/tests/plugin_cli.rs" "setup_local_marketplace" 138 false
      [];
    hcol "cli/tests/plugin_cli.rs" "setup_unconfigured_local_marketplace" 152 false
      [];
    hcol "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_explicit_empty_products" 160 false
      [];
    hcol "cli/tests/plugin_cli.rs" "setup_configured_marketplace_without_manifest" 174 false
      [];
    hcol "cli/tests/plugin_cli.rs" "setup_configured_marketplace_with_malformed_manifest" 187 false
      [];
    hcol "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_implicit_system_roots" 209 false
      [];
    hcol "cli/tests/plugin_cli.rs" "setup_custom_marketplace_under_implicit_system_root" 244 false
      [];
    hcol "cli/tests/plugin_cli.rs" "remove_installed_plugin_config" 264 false
      [];
    hcol "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_missing_source" 288 false
      [];
    hcol "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_invalid_name" 302 false
      [];
    hcol "cli/tests/plugin_cli.rs" "assert_configured_marketplace_snapshot_failure" 317 false
      [];
    hcol "cli/tests/plugin_cli.rs" "assert_marketplace_failure" 332 false
      [];
    hcol "cli/tests/plugin_cli.rs" "assert_plugin_list_succeeds_when_stdout_closes_early" 654 true
      [(Json_key_colon, "name", "macro:format", 2);
       (Json_key_colon, "source", "object", 2);
       (Json_key_colon, "source", "string", 3);
       (Json_key_colon, "package", "string", 3);
       (Json_key_colon, "name", "string", 1);
       (Json_key_colon, "plugins", "name:plugins", 1)];
    hcol "cli/tests/plugin_cli.rs" "sample_remote_plugin_bundle" 1194 false
      [];
    hcol "cli/tests/plugin_cli.rs" "new" 1222 true
      [(Json_key_colon, "id", "name:REMOTE_ID", 1);
       (Json_key_colon, "name", "string", 1);
       (Json_key_colon, "scope", "string", 1);
       (Json_key_colon, "installation_policy", "string", 1);
       (Json_key_colon, "authentication_policy", "string", 1);
       (Json_key_colon, "release", "object", 1);
       (Json_key_colon, "version", "string", 2);
       (Json_key_colon, "display_name", "string", 2);
       (Json_key_colon, "description", "string", 2);
       (Json_key_colon, "interface", "object", 2);
       (Json_key_colon, "bundle_download_url", "macro:format", 2);
       (Json_key_colon, "plugins", "array", 1);
       (Json_key_colon, "pagination", "object", 1);
       (Json_key_colon, "next_page_token", "null", 2)];
    hcol "cli/tests/plugin_cli.rs" "write_local_curated_marketplace" 1262 false
      [(Json_key_colon, "name", "string", 1);
       (Json_key_colon, "plugins", "array", 1);
       (Json_key_colon, "name", "string", 2);
       (Json_key_colon, "source", "object", 2);
       (Json_key_colon, "source", "string", 3);
       (Json_key_colon, "path", "string", 3);
       (Json_key_colon, "pluginId", "string", 1);
       (Json_key_colon, "name", "string", 1);
       (Json_key_colon, "marketplaceName", "string", 1);
       (Json_key_colon, "version", "string", 1);
       (Json_key_colon, "installed", "bool", 1);
       (Json_key_colon, "enabled", "bool", 1);
       (Json_key_colon, "source", "object", 1);
       (Json_key_colon, "source", "string", 2);
       (Json_key_colon, "path", "chain:source", 2);
       (Json_key_colon, "installPolicy", "string", 1);
       (Json_key_colon, "authPolicy", "string", 1)];
    hcol "cli/tests/plugin_cli.rs" "run" 1295 true
      [];
    hcol "cli/tests/plugin_cli.rs" "success" 1309 true
      [];
    hcol "cli/tests/plugin_cli.rs" "expected_remote_installation" 1320 false
      [(Json_key_colon, "installed", "array", 1);
       (Json_key_colon, "pluginId", "name:PLUGIN_KEY", 2);
       (Json_key_colon, "name", "string", 2);
       (Json_key_colon, "marketplaceName", "name:MARKETPLACE", 2);
       (Json_key_colon, "version", "string", 2);
       (Json_key_colon, "installed", "bool", 2);
       (Json_key_colon, "enabled", "name:enabled", 2);
       (Json_key_colon, "source", "object", 2);
       (Json_key_colon, "source", "string", 3);
       (Json_key_colon, "id", "name:REMOTE_ID", 3);
       (Json_key_colon, "installPolicy", "string", 2);
       (Json_key_colon, "authPolicy", "string", 2);
       (Json_key_colon, "available", "array", 1)];

    (* cli/tests/queue.rs *)
    hcol "cli/tests/queue.rs" "socket_test_home" 31 false
      [];
    hcol "cli/tests/queue.rs" "respond_to_queue_request" 40 true
      [(Let_type_colon, "initialize", "Value", 0);
       (Json_key_colon, "id", "name:initialize", 1);
       (Json_key_colon, "result", "object", 1);
       (Json_key_colon, "userAgent", "string", 2);
       (Json_key_colon, "codexHome", "name:codex_home", 2);
       (Let_type_colon, "initialized", "Value", 0);
       (Let_type_colon, "request", "Value", 0);
       (Json_key_colon, "id", "name:request", 2);
       (Json_key_colon, "result", "object", 2);
       (Json_key_colon, "queuedSubmission", "object", 3);
       (Json_key_colon, "id", "string", 4);
       (Json_key_colon, "input", "name:request", 4);
       (Json_key_colon, "clientUserMessageId", "name:request", 4);
       (Json_key_colon, "id", "name:request", 2);
       (Json_key_colon, "error", "object", 2);
       (Json_key_colon, "code", "number", 3);
       (Json_key_colon, "message", "string", 3);
       (Json_key_colon, "id", "name:request", 2);
       (Json_key_colon, "error", "object", 2);
       (Json_key_colon, "code", "number", 3);
       (Json_key_colon, "message", "string", 3);
       (Json_key_colon, "result", "object", 2);
       (Json_key_colon, "thread", "object", 3);
       (Json_key_colon, "status", "object", 4);
       (Json_key_colon, "type", "string", 5);
       (Json_key_colon, "cwd", "string", 4);
       (Json_key_colon, "error", "object", 2);
       (Json_key_colon, "code", "number", 3);
       (Json_key_colon, "message", "string", 3);
       (Let_type_colon, "rpc", "Value", 2)];
    hcol "cli/tests/queue.rs" "run_remote_queue_command" 225 true
      [];
    hcol "cli/tests/queue.rs" "wait_for_socket" 273 true
      [];
    hcol "cli/tests/queue.rs" "assert_queue_rejects_daemon_bypass" 991 true
      [];

    (* cli/tests/rollout_trace.rs *)
    hcol "cli/tests/rollout_trace.rs" "reduce_with_recording_binary" 333 true
      [];

    (* cli/tests/sandbox_cloud_config.rs *)
    hcol "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox" 253 true
      [];
    hcol "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox_command" 271 true
      [(Let_type_colon, "cloud_bundle_request_paths", "Vec<_>", 0)];

    (* cli/tests/sandbox_network_proxy.rs *)
    hcol "cli/tests/sandbox_network_proxy.rs" "sandbox_unavailable" 18 false
      [];

    (* cli/tests/sandbox_tty.rs *)
    hcol "cli/tests/sandbox_tty.rs" "run_probe" 93 true
      [];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hcol "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 29 false
      [];
    hcol "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 46 false
      [];
    hcol "cli/tests/shared_sandbox_launcher.rs" "spawn_launcher" 95 false
      [];
    hcol "cli/tests/shared_sandbox_launcher.rs" "start_launcher" 111 true
      [];
    hcol "cli/tests/shared_sandbox_launcher.rs" "next_event" 120 true
      [(Let_type_colon, "event", "Value", 0)];
    hcol "cli/tests/shared_sandbox_launcher.rs" "stop_launcher" 160 true
      [];

    (* cli/tests/update.rs *)
    hcol "cli/tests/update.rs" "codex_command" 6 false
      [];

    (* cli/tests/worktree.rs *)
    hcol "cli/tests/worktree.rs" "git" 20 false
      [];
    hcol "cli/tests/worktree.rs" "feed" 44 false
      [];
    hcol "cli/tests/worktree.rs" "rejected_start" 77 true
      [(Field_colon, "TerminalSize.rows", "number", 1);
       (Field_colon, "TerminalSize.cols", "number", 1)];
    hcol "cli/tests/worktree.rs" "worktree_start_and_fork" 151 true
      [(Let_type_colon, "env", "HashMap<String, String>", 0);
       (Let_type_colon, "worktree_args", "Vec<String>", 0);
       (Let_type_colon, "previous", "Vec<String>", 0);
       (Closure_param_colon, "request", "&wiremock::Request", 1);
       (Json_key_colon, "config_toml", "object", 2);
       (Json_key_colon, "enterprise_managed", "array", 3);
       (Json_key_colon, "id", "string", 4);
       (Json_key_colon, "name", "string", 4);
       (Json_key_colon, "contents", "string", 4);
       (Closure_param_colon, "request", "&wiremock::Request", 1);
       (Let_type_colon, "metadata", "Value", 3);
       (Field_colon, "TerminalSize.rows", "number", 2);
       (Field_colon, "TerminalSize.cols", "number", 2);
       (Let_type_colon, "body", "Value", 5);
       (Field_colon, "TerminalSize.rows", "number", 5);
       (Field_colon, "TerminalSize.cols", "number", 5);
       (Let_type_colon, "payload", "Value", 7);
       (Json_key_colon, "config_toml", "object", 3);
       (Json_key_colon, "enterprise_managed", "array", 4);
       (Json_key_colon, "id", "string", 5);
       (Json_key_colon, "name", "string", 5);
       (Json_key_colon, "contents", "macro:format", 5);
       (Json_key_colon, "config_toml", "object", 3);
       (Json_key_colon, "enterprise_managed", "array", 4);
       (Json_key_colon, "id", "string", 5);
       (Json_key_colon, "name", "string", 5);
       (Json_key_colon, "contents", "macro:format", 5)];
    hcol "cli/tests/worktree.rs" "drop" 279 false
      [];

    (* exec/tests/event_processor_with_json_output.rs *)
    hcol "exec/tests/event_processor_with_json_output.rs" "final_answer_events" 1596 false
      [(Field_colon, "ItemCompletedEvent.item", "struct:ExecThreadItem", 1);
       (Field_colon, "ExecThreadItem.id", "chain:id", 2);
       (Field_colon, "ExecThreadItem.details", "path-call:AgentMessage", 2);
       (Field_colon, "AgentMessageItem.text", "string-chain", 3);
       (Field_colon, "AgentMessageItem.phase", "name:None", 3);
       (Field_colon, "TurnCompletedEvent.usage", "path-call:default", 1)];
    hcol "exec/tests/event_processor_with_json_output.rs" "check_streamed_final_message" 1831 false
      [(Field_colon, "AgentMessage.file_environment", "name:None", 1);
       (Field_colon, "AgentMessage.moderation", "name:None", 1);
       (Field_colon, "AgentMessage.id", "string-chain", 1);
       (Field_colon, "AgentMessage.text", "string-chain", 1);
       (Field_colon, "AgentMessage.phase", "name:None", 1);
       (Field_colon, "AgentMessage.memory_citation", "name:None", 1);
       (Field_colon, "AgentMessage.delivery", "name:None", 1);
       (Field_colon, "AgentMessage.questions", "name:None", 1);
       (Field_colon, "AgentMessage.intelligent_ui", "name:None", 1);
       (Field_colon, "TurnCompletedNotification.thread_id", "string-chain", 1);
       (Field_colon, "TurnCompletedNotification.turn", "struct:Turn", 1);
       (Field_colon, "Turn.id", "string-chain", 2);
       (Field_colon, "Turn.client_turn_id", "name:None", 2);
       (Field_colon, "Turn.root_turn_id", "name:None", 2);
       (Field_colon, "Turn.items_view", "path:Full", 2);
       (Field_colon, "Turn.status", "path:Completed", 2);
       (Field_colon, "Turn.error", "name:None", 2);
       (Field_colon, "Turn.started_at", "name:None", 2);
       (Field_colon, "Turn.completed_at", "name:None", 2);
       (Field_colon, "Turn.duration_ms", "name:None", 2);
       (Field_colon, "CollectedThreadEvents.events", "macro:vec", 1);
       (Field_colon, "TurnCompletedEvent.usage", "path-call:default", 2);
       (Field_colon, "CollectedThreadEvents.status", "path:InitiateShutdown", 1)];

    (* exec/tests/suite/approval_policy.rs *)
    hcol "exec/tests/suite/approval_policy.rs" "run_exec_with_config" 7 true
      [];
    hcol "exec/tests/suite/approval_policy.rs" "run_exec_with_auto_review_config" 34 true
      [];

    (* exec/tests/suite/completion_backfill_tests.rs *)
    hcol "exec/tests/suite/completion_backfill_tests.rs" "body_contains" 17 false
      [];

    (* exec/tests/suite/daybreak.rs *)
    hcol "exec/tests/suite/daybreak.rs" "started_thread" 9 false
      [];
    hcol "exec/tests/suite/daybreak.rs" "configured_daybreak_exec" 225 true
      [(Json_key_colon, "auth_mode", "string", 1);
       (Json_key_colon, "tokens", "object", 1);
       (Json_key_colon, "id_token", "name:token", 2);
       (Json_key_colon, "access_token", "string", 2);
       (Json_key_colon, "refresh_token", "string", 2);
       (Json_key_colon, "account_id", "string", 2);
       (Json_key_colon, "last_refresh", "string", 1);
       (Json_key_colon, "models", "array", 1);
       (Json_key_colon, "slug", "string", 2);
       (Json_key_colon, "display_name", "string", 2);
       (Json_key_colon, "base_instructions", "string", 2);
       (Json_key_colon, "supported_reasoning_levels", "array", 2);
       (Json_key_colon, "shell_type", "string", 2);
       (Json_key_colon, "visibility", "string", 2);
       (Json_key_colon, "supported_in_api", "bool", 2);
       (Json_key_colon, "priority", "number", 2);
       (Json_key_colon, "support_verbosity", "bool", 2);
       (Json_key_colon, "truncation_policy", "object", 2);
       (Json_key_colon, "mode", "string", 3);
       (Json_key_colon, "limit", "number", 3);
       (Json_key_colon, "experimental_supported_tools", "array", 2);
       (Json_key_colon, "available_access_programs", "object", 2);
       (Json_key_colon, "cyber", "array", 3);
       (Json_key_colon, "config_toml", "object", 1);
       (Json_key_colon, "enterprise_managed", "array", 2);
       (Json_key_colon, "accounts", "array", 1);
       (Json_key_colon, "id", "string", 2);
       (Json_key_colon, "workspace_backend_origin", "string", 2);
       (Json_key_colon, "account_routing_override", "string", 2)];

    (* exec/tests/suite/ephemeral.rs *)
    hcol "exec/tests/suite/ephemeral.rs" "exec_sse_response" 10 false
      [];
    hcol "exec/tests/suite/ephemeral.rs" "session_rollout_count" 18 false
      [];

    (* exec/tests/suite/resume.rs *)
    hcol "exec/tests/suite/resume.rs" "find_session_file_containing_marker" 20 false
      [(Let_type_colon, "Ok(item)", "Result<Value, _>", 2)];
    hcol "exec/tests/suite/resume.rs" "extract_conversation_id" 68 false
      [(Let_type_colon, "meta", "Value", 0)];
    hcol "exec/tests/suite/resume.rs" "last_user_image_count" 80 false
      [(Let_type_colon, "Ok(item)", "Result<Value, _>", 1)];
    hcol "exec/tests/suite/resume.rs" "exec_sse_response" 113 false
      [];
    hcol "exec/tests/suite/resume.rs" "mount_exec_responses" 123 true
      [];

    (* exec/tests/suite/sandbox.rs *)
    hcol "exec/tests/suite/sandbox.rs" "spawn_command_under_sandbox" 15 true
      [(Field_colon, "ExecParams.cwd", "name:command_cwd", 1);
       (Field_colon, "ExecParams.expiration", "number", 1);
       (Field_colon, "ExecParams.capture_policy", "path:ShellTool", 1);
       (Field_colon, "ExecParams.network", "name:None", 1);
       (Field_colon, "ExecParams.network_environment_id", "name:None", 1);
       (Field_colon, "ExecParams.sandbox_permissions", "path:UseDefault", 1);
       (Field_colon, "ExecParams.windows_sandbox_level", "path:Disabled", 1);
       (Field_colon, "ExecParams.justification", "name:None", 1);
       (Field_colon, "ExecParams.arg0", "name:None", 1)];
    hcol "exec/tests/suite/sandbox.rs" "linux_sandbox_test_env" 101 true
      [];
    hcol "exec/tests/suite/sandbox.rs" "can_apply_linux_sandbox_policy" 124 true
      [];
    hcol "exec/tests/suite/sandbox.rs" "unix_sock_body" 419 false
      [];
    hcol "exec/tests/suite/sandbox.rs" "run_code_under_sandbox" 505 true
      [];

    (* exec/tests/suite/seatbelt.rs *)
    hcol "exec/tests/suite/seatbelt.rs" "workspace_fixture" 122 false
      [];
    hcol "exec/tests/suite/seatbelt.rs" "permission_profile" 133 false
      [];
    hcol "exec/tests/suite/seatbelt.rs" "denied_glob_profile" 154 false
      [];
    hcol "exec/tests/suite/seatbelt.rs" "run_sandboxed_command" 164 true
      [];
    hcol "exec/tests/suite/seatbelt.rs" "run_path_command" 184 true
      [];
    hcol "exec/tests/suite/seatbelt.rs" "assert_denied_read" 198 true
      [];
    hcol "exec/tests/suite/seatbelt.rs" "assert_file_contents" 212 false
      [];
    hcol "exec/tests/suite/seatbelt.rs" "run_shell_command" 216 true
      [];
    hcol "exec/tests/suite/seatbelt.rs" "run_after_policy_applied" 236 true
      [];

    (* exec/tests/suite/server_error_exit.rs *)
    hcol "exec/tests/suite/server_error_exit.rs" "command" 33 false
      [];
    hcol "exec/tests/suite/server_error_exit.rs" "check_sigterm_cleanup" 102 true
      [(Json_key_colon, "cmd", "macro:format", 1);
       (Json_key_colon, "shell", "string", 1);
       (Json_key_colon, "login", "bool", 1);
       (Json_key_colon, "yield_time_ms", "number", 1);
       (Let_type_colon, "reader", "&mut (dyn tokio::io::AsyncRead + Unpin)", 0)];

    (* exec/tests/suite/worktree.rs *)
    hcol "exec/tests/suite/worktree.rs" "git" 24 false
      [];
    hcol "exec/tests/suite/worktree.rs" "started_thread" 43 false
      [];
  ]


let live_helper_colon_case_count =
  List.length live_helper_colon_cases

let key file name line =
  file ^ "\t" ^ name ^ "\t" ^ string_of_int line

let row_keys =
  List.sort String.compare
    (List.map
       (fun c -> key c.hcol_file c.hcol_name c.hcol_line)
       live_helper_colon_cases)

let all_entries =
  List.concat_map (fun c -> c.hcol_entries)
    live_helper_colon_cases

let kind_count kind =
  List.length
    (List.filter (fun (k, _, _, _) -> k = kind)
       all_entries)

let kind_cases kind =
  List.length
    (List.filter
       (fun c ->
         List.exists (fun (k, _, _, _) -> k = kind)
           c.hcol_entries)
       live_helper_colon_cases)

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

let subject_contains_count needle =
  List.length
    (List.filter
       (fun (_, s, _, _) -> contains s needle)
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

let domain_entries domain =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.hcol_file = domain then
          List.length c.hcol_entries
        else 0)
    0 live_helper_colon_cases

let domain_kind_count domain kind =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.hcol_file = domain then
          List.length
            (List.filter
               (fun (k, _, _, _) -> k = kind)
               c.hcol_entries)
        else 0)
    0 live_helper_colon_cases

let domain_rows domain =
  List.length
    (List.filter
       (fun c -> domain_of_file c.hcol_file = domain)
       live_helper_colon_cases)

let domain_cases_with_entries domain =
  List.length
    (List.filter
       (fun c ->
         domain_of_file c.hcol_file = domain
         && c.hcol_entries <> [])
       live_helper_colon_cases)

let cases_with_kind_count n =
  List.length
    (List.filter
       (fun c ->
         List.length
           (List.sort_uniq compare
              (List.map (fun (k, _, _, _) -> k)
                 c.hcol_entries))
         = n)
       live_helper_colon_cases)

let entries_of_async async_ =
  List.fold_left
    (fun acc c ->
      acc
      + if c.hcol_async = async_ then
          List.length c.hcol_entries
        else 0)
    0 live_helper_colon_cases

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
              c.hcol_entries)))
    0 live_helper_colon_cases

let depth_count n =
  List.length
    (List.filter (fun (_, _, _, d) -> d = n)
       all_entries)


let live_helper_colon_goldens_check () =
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
  let round57_keys =
    List.sort String.compare
      (List.map
         (fun c ->
           let open
             Codex_cli_live_test_helper_semicolon_surface
           in
           key c.hsemi_file c.hsemi_name c.hsemi_line)
         Codex_cli_live_test_helper_semicolon_surface
         .live_helper_semicolon_cases)
  in
  [
    ( "141 helper rows, set equals round-20 Helper_fn \
       registry and round-57 rows",
      live_helper_colon_case_count = 141
      && row_keys = registry_keys
      && row_keys = round57_keys );
    ( "row order and async flags agree with round 57, \
       55 async",
      List.length
        (List.filter (fun c -> c.hcol_async)
           live_helper_colon_cases)
      = 55
      && List.for_all2
           (fun c d ->
             let open
               Codex_cli_live_test_helper_semicolon_surface
             in
             c.hcol_file = d.hsemi_file
             && c.hcol_name = d.hsemi_name
             && c.hcol_line = d.hsemi_line
             && c.hcol_async = d.hsemi_async)
           live_helper_colon_cases
           Codex_cli_live_test_helper_semicolon_surface
           .live_helper_semicolon_cases );
    ( "302 entries in 33 helpers, 108 spelling none",
      List.length all_entries = 302
      && List.length
           (List.filter
              (fun c -> c.hcol_entries <> [])
              live_helper_colon_cases)
         = 33 );
    ( "async 226 against sync 76 entries, 21 async \
       and 12 sync helpers carrying",
      entries_of_async true = 226
      && entries_of_async false = 76
      && List.length
           (List.filter
              (fun c -> c.hcol_async && c.hcol_entries <> [])
              live_helper_colon_cases)
         = 21
      && List.length
           (List.filter
              (fun c ->
                (not c.hcol_async) && c.hcol_entries <> [])
              live_helper_colon_cases)
         = 12 );
    ( "211 integration, 75 exec, 16 support, 0 doctor \
       entries",
      domain_entries Integration_helper = 211
      && domain_entries Exec_helper = 75
      && domain_entries Support_helper = 16
      && domain_entries Doctor_helper = 0 );
    ( "95/32/5/9 rows, 23/8/0/2 carrying entries by \
       domain",
      domain_rows Integration_helper = 95
      && domain_rows Exec_helper = 32
      && domain_rows Doctor_helper = 5
      && domain_rows Support_helper = 9
      && domain_cases_with_entries Integration_helper
         = 23
      && domain_cases_with_entries Exec_helper = 8
      && domain_cases_with_entries Doctor_helper = 0
      && domain_cases_with_entries Support_helper = 2 );
    ( "39 files define helpers, 18 carry entries",
      distinct
        (List.map (fun c -> c.hcol_file)
           live_helper_colon_cases)
      = 39
      && distinct
           (List.map (fun c -> c.hcol_file)
              (List.filter
                 (fun c -> c.hcol_entries <> [])
                 live_helper_colon_cases))
         = 18 );
    ( "max 30 entries in one helper, top two hold 59, \
       scenario pair 27 each",
      max_entries None = 30
      && List.fold_left
           (fun acc c ->
             acc
             + if
                 c.hcol_name = "respond_to_queue_request"
                 || c.hcol_name
                    = "configured_daybreak_exec"
               then List.length c.hcol_entries
               else 0)
           0 live_helper_colon_cases
         = 59
      && List.for_all
           (fun c ->
             (c.hcol_name <> "worktree_start_and_fork"
              && c.hcol_name <> "daemon_startup")
             || List.length c.hcol_entries = 27)
           live_helper_colon_cases );
    ( "Json_key_colon 194 in 16: id 14, name 12, \
       source 9, computed flag 1",
      kind_count Json_key_colon = 194
      && kind_cases Json_key_colon = 16
      && kind_subject_count Json_key_colon "id" = 14
      && kind_subject_count Json_key_colon "name" = 12
      && kind_subject_count Json_key_colon "source" = 9
      && kind_subject_count Json_key_colon
           "enterprise_managed"
         = 8
      && kind_subject_count Json_key_colon
           "computed:flag"
         = 1 );
    ( "json value heads string 87, object 29, array \
       23, bool 10, macro 8, null 2",
      kind_detail_count Json_key_colon "string" = 87
      && kind_detail_count Json_key_colon "object" = 29
      && kind_detail_count Json_key_colon "array" = 23
      && kind_detail_count Json_key_colon "bool" = 10
      && kind_detail_contains_count Json_key_colon
           "macro:"
         = 8
      && kind_detail_count Json_key_colon "macro:format"
         = 7
      && kind_detail_count Json_key_colon "null" = 2
      && kind_detail_contains_count Json_key_colon
           "path:"
         = 0
      && kind_detail_contains_count Json_key_colon
           "path-"
         = 0 );
    ( "Field_colon 68 in 10: TerminalSize rows and \
       cols 4 each, None values 20",
      kind_count Field_colon = 68
      && kind_cases Field_colon = 10
      && kind_subject_count Field_colon
           "TerminalSize.rows"
         = 4
      && kind_subject_count Field_colon
           "TerminalSize.cols"
         = 4
      && kind_detail_count Field_colon "name:None" = 20
      && kind_detail_count Field_colon "number" = 9
      && kind_detail_count Field_colon "string-chain"
         = 7
      && subject_contains_count "AgentMessage" = 11
      && subject_contains_count "ExecParams." = 9 );
    ( "Let_type_colon 34 in 17: Value 11, \
       serde_json::Value 4, BTreeMap<_, _> 4",
      kind_count Let_type_colon = 34
      && kind_cases Let_type_colon = 17
      && kind_detail_count Let_type_colon "Value" = 11
      && kind_detail_count Let_type_colon
           "serde_json::Value"
         = 4
      && kind_detail_count Let_type_colon "BTreeMap<_, _>"
         = 4
      && kind_detail_count Let_type_colon "Vec<_>" = 3
      && kind_subject_count Let_type_colon "Ok(item)"
         = 2
      && kind_detail_count Let_type_colon
           "Result<Value, _>"
         = 2 );
    ( "Closure_param_colon 5 in 4, Const_type_colon 1 \
       the MODEL_LABEL",
      kind_count Closure_param_colon = 5
      && kind_cases Closure_param_colon = 4
      && kind_detail_count Closure_param_colon
           "&wiremock::Request"
         = 4
      && kind_subject_count Closure_param_colon "request"
         = 3
      && kind_count Const_type_colon = 1
      && kind_subject_count Const_type_colon
           "MODEL_LABEL"
         = 1
      && kind_detail_count Const_type_colon "&str" = 1 );
    ( "type colons 40 in all, round 48 ascription \
       layer; json and field never depth 0",
      kind_count Let_type_colon
      + kind_count Closure_param_colon
      + kind_count Const_type_colon
      = 40
      && List.for_all
           (fun (k, _, _, d) ->
             (k <> Json_key_colon && k <> Field_colon)
             || d >= 1)
           all_entries
      && List.for_all
           (fun (k, _, _, d) ->
             d <> 0
             || k = Let_type_colon
             || k = Closure_param_colon
             || k = Const_type_colon)
           all_entries );
    ( "one kind 23 helpers, two 7, three 1, four 2, \
       empty 108",
      cases_with_kind_count 1 = 23
      && cases_with_kind_count 2 = 7
      && cases_with_kind_count 3 = 1
      && cases_with_kind_count 4 = 2
      && cases_with_kind_count 0 = 108 );
    ( "186 distinct subjects, id 14 the mode; 68 \
       distinct details, string 90 in all",
      distinct (List.map (fun (_, s, _, _) -> s)
                  all_entries)
      = 186
      && subject_count "id" = 14
      && detail_count "string" = 90
      && distinct (List.map (fun (_, _, d, _) -> d)
                     all_entries)
         = 68 );
    ( "doctor nothing; support field 15 and let 1; \
       exec no closure or const",
      domain_kind_count Doctor_helper Json_key_colon = 0
      && domain_kind_count Support_helper Field_colon
         = 15
      && domain_kind_count Support_helper Let_type_colon
         = 1
      && domain_kind_count Exec_helper
           Closure_param_colon
         = 0
      && domain_kind_count Exec_helper Const_type_colon
         = 0
      && domain_kind_count Integration_helper
           Json_key_colon
         = 161 );
    ( "brace depth 0/1/2/3/4/5/7/8 as \
       24/126/80/31/16/22/2/1, depth 6 none",
      depth_count 0 = 24
      && depth_count 1 = 126
      && depth_count 2 = 80
      && depth_count 3 = 31
      && depth_count 4 = 16
      && depth_count 5 = 22
      && depth_count 6 = 0
      && depth_count 7 = 2
      && depth_count 8 = 1 );
    ( "json async-led 161 against 33, field sync-led \
       37 against 31",
      List.fold_left
        (fun acc c ->
          acc
          + if c.hcol_async then
              List.length
                (List.filter
                   (fun (k, _, _, _) ->
                     k = Json_key_colon)
                   c.hcol_entries)
            else 0)
        0 live_helper_colon_cases
      = 161
      && List.fold_left
           (fun acc c ->
             acc
             + if c.hcol_async then
                 List.length
                   (List.filter
                      (fun (k, _, _, _) ->
                        k = Field_colon)
                      c.hcol_entries)
               else 0)
           0 live_helper_colon_cases
         = 31 );
  ]
