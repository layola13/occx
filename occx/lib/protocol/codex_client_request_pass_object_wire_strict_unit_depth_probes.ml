(* Protocol unit-test surface round 17 (2026-12-27, protocol
   line): client-request Pass_object params wire strictness
   cluster.  The depth tail is 0 named cases, so this opens
   the neighbouring fail-open surface left by round 16:
   eleven client_request_definitions! variants (protocol/
   common.rs) still carried Pass_object params in the
   envelope, so any JSON object decoded as a valid request --
   thread/start with a forged approvalPolicy / sandbox /
   ephemeral, thread/resume and thread/fork with no threadId
   at all, plugin/install with no pluginName, mcpServer/
   oauth/login with no server name, mcpServer/resource/read
   with no server/uri.  The typed params codecs existed
   beside the envelope (v2 thread/plugin wire codecs) but
   the main client_request_of_json path never reached them,
   and the thread lifecycle specs themselves did not
   type-check present fields.  No upstream cases are
   transcribed (these envelope arms have no upstream unit
   cases of their own beyond the already-pinned common.rs
   surface), so the 399 denominator is unchanged; every pin
   is the upstream production serde semantics, semantic 1:1,
   no assertion weakened to pass.  Unknown fields stay
   ignored (duplicated unknown fields too); Option fields
   absent-or-null read None; duplicate known fields error
   (never first-wins); AskForApproval is kebab-case with the
   granular struct variant in snake_case fields and no
   on-failure alias on the app-server wire; SandboxMode is
   kebab-case (the camelCase dangerFullAccess spelling is
   the SandboxPolicy tag, not a mode); ApprovalsReviewer
   reads the guardian_subagent alias and renders auto_review.
   Lion four-way: pure semantics 28 checks; mock IO 0;
   blocked 0 in this surface (the single blocked case stays
   the round-2 macOS intersection case); impl detail 0.
   Deviations are fixed in production bodies, never here. *)

module J = Codex_json
module C = Codex_app_server_common_envelope_codecs

let parse s = J.of_string s
let is_error = function Error _ -> true | Ok _ -> false
let is_ok = function Ok _ -> true | Error _ -> false

let request method_ params =
  C.client_request_of_json
    (J.Object
       [ ("method", J.String method_); ("id", J.int 1);
         ("params", parse params) ])

let params_of method_ params =
  match request method_ params with
  | Ok req -> (
      match J.find "params" (C.client_request_to_json req) with
      | Some params -> params
      | None -> J.Null)
  | Error _ -> J.Null

(* ---------- ThreadStart ---------- *)

let start = "thread/start"

let checks_thread_start =
  [
    ( "thread_start_minimal_and_full_roundtrip",
      is_ok (request start {|{}|})
      && is_ok
           (request start
              {|{"model":"gpt-5","cwd":"/repo","approvalPolicy":"never","approvalsReviewer":"user","sandbox":"workspace-write","ephemeral":true,"serviceTier":null,"personality":"friendly","historyMode":"paginated","sessionStartSource":"clear","threadSource":"feature-x","multiAgentMode":"proactive","useSearchMcp":false,"daybreakEnabled":true}|})
      && is_ok
           (request start
              {|{"approvalPolicy":{"granular":{"sandbox_approval":true,"rules":false,"mcp_elicitations":true}}}|})
      && is_ok (request start {|{"future":1,"future":2}|}) );
    ( "thread_start_approval_policy_forged_never_decodes",
      (* a near-miss approval policy must never read as never /
         on-request, and the core on-failure alias is not part
         of the app-server wire *)
      is_error (request start {|{"approvalPolicy":"never-ish"}|})
      && is_error (request start {|{"approvalPolicy":"on-failure"}|})
      && is_error (request start {|{"approvalPolicy":"on_failure"}|})
      && is_error (request start {|{"approvalPolicy":true}|})
      && is_error
           (request start
              {|{"approvalPolicy":{"granular":{"sandbox_approval":true}}}|})
      && is_error
           (request start
              {|{"approvalPolicy":{"granular":{"sandbox_approval":"yes","rules":true,"mcp_elicitations":true}}}|})
      && is_error
           (request start
              {|{"approvalPolicy":{"granular":{"sandbox_approval":true,"sandbox_approval":false,"rules":true,"mcp_elicitations":true}}}|})
      && is_error
           (request start
              {|{"approvalPolicy":{"granular":{"sandbox_approval":true,"rules":true,"mcp_elicitations":true},"never":{}}}|}) );
    ( "thread_start_sandbox_mode_kebab_only",
      is_ok (request start {|{"sandbox":"read-only"}|})
      && is_ok (request start {|{"sandbox":"danger-full-access"}|})
      && is_error (request start {|{"sandbox":"dangerFullAccess"}|})
      && is_error (request start {|{"sandbox":"danger-full-accesss"}|})
      && is_error (request start {|{"sandbox":{"type":"dangerFullAccess"}}|})
      && is_error (request start {|{"sandbox":true}|}) );
    ( "thread_start_reviewer_alias_renders_canonical",
      J.find "approvalsReviewer"
        (params_of start {|{"approvalsReviewer":"guardian_subagent"}|})
      = Some (J.String "auto_review")
      && is_error (request start {|{"approvalsReviewer":"guardian"}|})
      && is_error (request start {|{"approvalsReviewer":1}|}) );
    ( "thread_start_scalar_fields_typed",
      is_error (request start {|{"model":1}|})
      && is_error (request start {|{"cwd":[]}|})
      && is_error (request start {|{"ephemeral":"yes"}|})
      && is_error (request start {|{"useSearchMcp":1}|})
      && is_error (request start {|{"daybreakEnabled":"true"}|})
      && is_error (request start {|{"allowProviderModelFallback":"yes"}|})
      && is_error (request start {|{"serviceTier":1}|})
      && is_error (request start {|{"permissions":1}|})
      && is_error (request start {|{"config":[]}|})
      && is_error (request start {|{"config":"x"}|})
      && is_error (request start {|{"runtimeWorkspaceRoots":"/tmp"}|})
      && is_error (request start {|{"runtimeWorkspaceRoots":[1]}|})
      && is_error (request start {|{"projectId":1}|})
      && is_error (request start {|{"threadSource":1}|}) );
    ( "thread_start_closed_enums_stay_closed",
      is_error (request start {|{"personality":"kind"}|})
      && is_error (request start {|{"personality":1}|})
      && is_error (request start {|{"historyMode":"full"}|})
      && is_error (request start {|{"sessionStartSource":"resume"}|})
      && is_error (request start {|{"multiAgentMode":"bogus"}|})
      && is_ok (request start {|{"personality":"none"}|})
      && is_ok (request start {|{"historyMode":"legacy"}|})
      && is_ok (request start {|{"sessionStartSource":"startup"}|}) );
    ( "thread_start_dynamic_tools_typed",
      is_ok
        (request start
           {|{"dynamicTools":[{"type":"function","name":"f","description":"d","inputSchema":{}}]}|})
      && is_ok
           (request start
              {|{"dynamicTools":[{"name":"f","description":"d","inputSchema":{}}]}|})
      && is_error
           (request start {|{"dynamicTools":[{"type":"function","name":"f"}]}|})
      && is_error
           (request start
              {|{"dynamicTools":[{"type":"bogus","name":"f","description":"d","inputSchema":{}}]}|})
      && is_error (request start {|{"dynamicTools":"f"}|})
      && is_error
           (request start
              {|{"dynamicTools":[{"type":"function","name":"f","description":"d","inputSchema":{}},{"name":"g","description":"d","inputSchema":{}}]}|}) );
    ( "thread_start_environments_and_capability_roots_typed",
      is_ok
        (request start
           {|{"environments":[{"environmentId":"e1","cwd":"/repo"}]}|})
      && is_error (request start {|{"environments":[{"cwd":"/repo"}]}|})
      && is_error
           (request start
              {|{"environments":[{"environmentId":1,"cwd":"/repo"}]}|})
      && is_error (request start {|{"environments":{}}|})
      && is_ok
           (request start
              {|{"selectedCapabilityRoots":[{"id":"r1","location":{"type":"environment","environmentId":"e1","path":"/tmp"}}]}|})
      && is_error
           (request start
              {|{"selectedCapabilityRoots":[{"location":{"type":"environment","environmentId":"e1","path":"/tmp"}}]}|})
      && is_error
           (request start
              {|{"selectedCapabilityRoots":[{"id":"r1","location":{"type":"bogus","environmentId":"e1","path":"/tmp"}}]}|})
      && is_error
           (request start
              {|{"selectedCapabilityRoots":[{"id":"r1","location":{"type":"environment","path":"/tmp"}}]}|})
      && is_error
           (request start
              {|{"selectedCapabilityRoots":[{"id":"r1","location":{"type":"environment","environmentId":"e1","path":1}}]}|}) );
    ( "thread_start_duplicate_known_fields_rejected",
      is_error (request start {|{"model":"a","model":"b"}|})
      && is_error
           (request start
              {|{"approvalPolicy":"never","approvalPolicy":"on-request"}|})
      && is_error (request start {|{"sandbox":"read-only","sandbox":"danger-full-access"}|}) );
  ]

(* ---------- ThreadResume / ThreadFork ---------- *)

let resume = "thread/resume"
let fork = "thread/fork"

let checks_thread_resume_fork =
  [
    ( "thread_resume_requires_typed_thread_id",
      is_ok (request resume {|{"threadId":"t1"}|})
      && is_error (request resume {|{}|})
      && is_error (request resume {|{"threadId":1}|})
      && is_error (request resume {|{"threadId":null}|}) );
    ( "thread_resume_approval_and_sandbox_forged",
      is_error
        (request resume {|{"threadId":"t1","approvalPolicy":"never-ish"}|})
      && is_error
           (request resume {|{"threadId":"t1","sandbox":"dangerFullAccess"}|})
      && is_ok (request resume {|{"threadId":"t1","ephemeral":true}|})
      && is_ok
           (request resume
              {|{"threadId":"t1","approvalPolicy":"on-request","sandbox":"read-only"}|}) );
    ( "thread_resume_history_items_typed",
      is_ok
        (request resume
           {|{"threadId":"t1","history":[{"type":"compaction_trigger"}]}|})
      && is_error (request resume {|{"threadId":"t1","history":[1]}|})
      && is_error
           (request resume
              {|{"threadId":"t1","history":[{"type":"function_call","name":"f"}]}|})
      && is_error (request resume {|{"threadId":"t1","history":{}}|}) );
    ( "thread_resume_path_and_initial_page_typed",
      J.find "path" (params_of resume {|{"threadId":"t1","path":""}|})
      = Some J.Null
      && is_error (request resume {|{"threadId":"t1","path":1}|})
      && is_ok
           (request resume
              {|{"threadId":"t1","initialTurnsPage":{"limit":25,"sortDirection":"asc","itemsView":"full"}}|})
      && is_error
           (request resume
              {|{"threadId":"t1","initialTurnsPage":{"limit":-1}}|})
      && is_error
           (request resume
              {|{"threadId":"t1","initialTurnsPage":{"limit":1.5}}|})
      && is_error
           (request resume
              {|{"threadId":"t1","initialTurnsPage":{"limit":"25"}}|})
      && is_error
           (request resume
              {|{"threadId":"t1","initialTurnsPage":{"sortDirection":"up"}}|})
      && is_error
           (request resume
              {|{"threadId":"t1","initialTurnsPage":{"itemsView":"all"}}|})
      && is_error (request resume {|{"threadId":"t1","excludeTurns":"yes"}|})
      && is_error (request resume {|{"threadId":"t1","personality":"kind"}|}) );
    ( "thread_fork_requires_typed_thread_id_and_flags",
      is_ok (request fork {|{"threadId":"t1","ephemeral":true}|})
      && is_error (request fork {|{}|})
      && is_error (request fork {|{"threadId":1}|})
      && is_error (request fork {|{"threadId":"t1","ephemeral":"yes"}|})
      && is_error (request fork {|{"threadId":"t1","lastTurnId":1}|})
      && is_error (request fork {|{"threadId":"t1","beforeTurnId":[]}|})
      && is_error (request fork {|{"threadId":"t1","attachToSource":1}|})
      && is_error
           (request fork {|{"threadId":"t1","approvalPolicy":"never-ish"}|})
      && is_error (request fork {|{"threadId":"t1","sandbox":"workspaceWrite"}|}) );
  ]

(* ---------- ThreadTurnsList / ThreadItemsList ---------- *)

let checks_thread_lists =
  [
    ( "thread_turns_list_typed",
      is_ok
        (request "thread/turns/list"
           {|{"threadId":"t1","cursor":null,"limit":25,"sortDirection":"desc","itemsView":"notLoaded"}|})
      && is_error (request "thread/turns/list" {|{}|})
      && is_error (request "thread/turns/list" {|{"threadId":1}|})
      && is_error (request "thread/turns/list" {|{"threadId":"t1","cursor":1}|})
      && is_error (request "thread/turns/list" {|{"threadId":"t1","limit":-1}|})
      && is_error
           (request "thread/turns/list" {|{"threadId":"t1","limit":1.5}|})
      && is_error
           (request "thread/turns/list" {|{"threadId":"t1","limit":"25"}|})
      && is_error
           (request "thread/turns/list"
              {|{"threadId":"t1","limit":4294967296}|})
      && is_error
           (request "thread/turns/list"
              {|{"threadId":"t1","sortDirection":"ascending"}|})
      && is_error
           (request "thread/turns/list" {|{"threadId":"t1","itemsView":"all"}|})
      && is_error
           (request "thread/turns/list" {|{"threadId":"t1","deferImages":"yes"}|}) );
    ( "thread_items_list_typed",
      is_ok
        (request "thread/items/list"
           {|{"threadId":"t1","turnId":"u1","cursor":{"type":"item","itemId":"i1"},"limit":10,"sortDirection":"asc","deferOutput":{"commandExecution":true,"mcpToolCall":true}}|})
      && is_ok
           (request "thread/items/list" {|{"threadId":"t1","cursor":"opaque"}|})
      && is_error (request "thread/items/list" {|{}|})
      && is_error (request "thread/items/list" {|{"threadId":"t1","turnId":1}|})
      && is_error (request "thread/items/list" {|{"threadId":"t1","cursor":1}|})
      && is_error
           (request "thread/items/list"
              {|{"threadId":"t1","cursor":{"type":"item"}}|})
      && is_error
           (request "thread/items/list"
              {|{"threadId":"t1","cursor":{"type":"bogus","itemId":"i1"}}|})
      && is_error (request "thread/items/list" {|{"threadId":"t1","limit":-1}|})
      && is_error
           (request "thread/items/list"
              {|{"threadId":"t1","sortDirection":"up"}|})
      && is_error
           (request "thread/items/list"
              {|{"threadId":"t1","deferOutput":{"commandExecution":"yes"}}|})
      && is_error
           (request "thread/items/list" {|{"threadId":"t1","deferOutput":true}|})
      && is_error
           (request "thread/items/list"
              {|{"threadId":"t1","deferOutput":{"commandExecution":true,"commandExecution":false}}|}) );
  ]

(* ---------- Plugin ---------- *)

let checks_plugin =
  [
    ( "plugin_list_typed",
      is_ok (request "plugin/list" {|{"cwds":["/tmp"],"forceRefetch":true}|})
      && is_ok (request "plugin/list" {|{"marketplaceKinds":["local"]}|})
      && is_error (request "plugin/list" {|{"cwds":["relative"]}|})
      && is_error (request "plugin/list" {|{"cwds":"/tmp"}|})
      && is_error (request "plugin/list" {|{"marketplaceKinds":["bogus"]}|})
      && is_error (request "plugin/list" {|{"forceRefetch":"yes"}|}) );
    ( "plugin_installed_typed",
      is_ok (request "plugin/installed" {|{}|})
      && is_error
           (request "plugin/installed"
              {|{"installSuggestionPluginNames":[1]}|})
      && is_error (request "plugin/installed" {|{"cwds":[1]}|}) );
    ( "plugin_read_requires_typed_plugin_name",
      is_ok
        (request "plugin/read"
           {|{"marketplacePath":"/tmp/marketplace","pluginName":"plugin-a"}|})
      && is_error (request "plugin/read" {|{}|})
      && is_error (request "plugin/read" {|{"pluginName":1}|})
      && is_error
           (request "plugin/read"
              {|{"marketplacePath":"relative","pluginName":"plugin-a"}|})
      && is_error
           (request "plugin/read"
              {|{"remoteMarketplaceName":1,"pluginName":"plugin-a"}|}) );
    ( "plugin_install_requires_typed_plugin_name",
      (* a forged install must never decode without the plugin
         it would install *)
      is_ok
        (request "plugin/install"
           {|{"marketplacePath":"/tmp/marketplace","pluginName":"plugin-a"}|})
      && is_error (request "plugin/install" {|{}|})
      && is_error (request "plugin/install" {|{"pluginName":null}|})
      && is_error
           (request "plugin/install"
              {|{"pluginName":"plugin-a","installAttemptId":1}|})
      && is_error
           (request "plugin/install"
              {|{"pluginName":"plugin-a","marketplacePath":1}|}) );
  ]

(* ---------- MCP ---------- *)

let checks_mcp =
  [
    ( "mcp_oauth_login_requires_typed_name",
      is_ok (request "mcpServer/oauth/login" {|{"name":"server-a"}|})
      && is_ok
           (request "mcpServer/oauth/login"
              {|{"name":"server-a","clientRegistration":"cimd","scopes":["read"],"timeoutSecs":30}|})
      && is_error (request "mcpServer/oauth/login" {|{}|})
      && is_error (request "mcpServer/oauth/login" {|{"name":1}|})
      && is_error
           (request "mcpServer/oauth/login"
              {|{"name":"server-a","environmentId":1}|})
      && is_error
           (request "mcpServer/oauth/login"
              {|{"name":"server-a","clientRegistration":"bogus"}|})
      && is_error
           (request "mcpServer/oauth/login"
              {|{"name":"server-a","scopes":"read"}|})
      && is_error
           (request "mcpServer/oauth/login"
              {|{"name":"server-a","scopes":[1]}|})
      && is_error
           (request "mcpServer/oauth/login"
              {|{"name":"server-a","timeoutSecs":"30"}|})
      && is_error
           (request "mcpServer/oauth/login"
              {|{"name":"server-a","timeoutSecs":1.5}|}) );
    ( "mcp_oauth_login_skip_fields_omitted_when_absent",
      let params = params_of "mcpServer/oauth/login" {|{"name":"server-a"}|} in
      J.find "scopes" params = None && J.find "timeoutSecs" params = None
      && J.find "name" params = Some (J.String "server-a") );
    ( "mcp_resource_read_requires_typed_server_uri",
      is_ok
        (request "mcpServer/resource/read"
           {|{"server":"server-a","uri":"file:///tmp/resource"}|})
      && is_ok
           (request "mcpServer/resource/read"
              {|{"_meta":{},"threadId":"t1","server":"server-a","uri":"file:///tmp/resource","target":{"connectorId":"c1","linkId":null}}|})
      && is_error (request "mcpServer/resource/read" {|{}|})
      && is_error
           (request "mcpServer/resource/read"
              {|{"server":1,"uri":"file:///tmp/resource"}|})
      && is_error (request "mcpServer/resource/read" {|{"server":"server-a"}|})
      && is_error
           (request "mcpServer/resource/read"
              {|{"threadId":1,"server":"server-a","uri":"file:///tmp/resource"}|})
      && is_error
           (request "mcpServer/resource/read"
              {|{"_meta":[],"server":"server-a","uri":"file:///tmp/resource"}|})
      && is_error
           (request "mcpServer/resource/read"
              {|{"originCallId":1,"server":"server-a","uri":"file:///tmp/resource"}|})
      && is_error
           (request "mcpServer/resource/read"
              {|{"environmentId":1,"server":"server-a","uri":"file:///tmp/resource"}|})
      && is_error
           (request "mcpServer/resource/read"
              {|{"connectorId":1,"server":"server-a","uri":"file:///tmp/resource"}|}) );
    ( "mcp_resource_read_target_required_nullable_link",
      is_error
        (request "mcpServer/resource/read"
           {|{"server":"server-a","uri":"file:///tmp/resource","target":{"connectorId":"c1"}}|})
      && is_error
           (request "mcpServer/resource/read"
              {|{"server":"server-a","uri":"file:///tmp/resource","target":{"connectorId":1,"linkId":"l1"}}|})
      && is_error
           (request "mcpServer/resource/read"
              {|{"server":"server-a","uri":"file:///tmp/resource","target":"c1"}|})
      && is_ok
           (request "mcpServer/resource/read"
              {|{"server":"server-a","uri":"file:///tmp/resource","target":{"connectorId":"c1","linkId":"l1"}}|}) );
  ]

(* ---------- envelope level ---------- *)

let checks_envelope =
  [
    ( "client_request_pass_object_methods_all_known",
      List.for_all
        (fun (method_, params) -> is_ok (request method_ params))
        [
          (start, {|{}|});
          (resume, {|{"threadId":"t1"}|});
          (fork, {|{"threadId":"t1"}|});
          ("thread/turns/list", {|{"threadId":"t1"}|});
          ("thread/items/list", {|{"threadId":"t1"}|});
          ("plugin/list", {|{}|});
          ("plugin/installed", {|{}|});
          ("plugin/read", {|{"pluginName":"plugin-a"}|});
          ("plugin/install", {|{"pluginName":"plugin-a"}|});
          ("mcpServer/oauth/login", {|{"name":"server-a"}|});
          ( "mcpServer/resource/read",
            {|{"server":"server-a","uri":"file:///tmp/resource"}|} );
        ] );
    ( "client_request_absent_or_malformed_params_rejected",
      is_error
        (C.client_request_of_json
           (parse {|{"method":"thread/start","id":1}|}))
      && is_error
           (C.client_request_of_json
              (parse {|{"method":"thread/start","id":1,"params":null}|}))
      && is_error
           (C.client_request_of_json
              (parse {|{"method":"thread/resume","id":1,"params":[]}|}))
      && is_error
           (C.client_request_of_json
              (parse
                 {|{"method":"plugin/install","id":1,"params":{"pluginName":"a"},"params":{"pluginName":"b"}}|})) );
    ( "client_request_unknown_fields_dropped_on_render",
      let params = params_of start {|{"model":"gpt-5","future":1}|} in
      J.find "model" params = Some (J.String "gpt-5")
      && J.find "future" params = None
      && J.find "ephemeral" params = Some J.Null );
    ( "client_request_scopes_survive_strict_params",
      (match request resume {|{"threadId":"t1"}|} with
       | Ok req ->
           C.client_request_serialization_scope req = Some (C.Thread "t1")
       | Error _ -> false)
      && (match request "plugin/install" {|{"pluginName":"plugin-a"}|} with
          | Ok req ->
              C.client_request_serialization_scope req
              = Some (C.Global "config")
          | Error _ -> false)
      && (match request "mcpServer/oauth/login" {|{"name":"server-a"}|} with
          | Ok req ->
              C.client_request_serialization_scope req
              = Some (C.Mcp_oauth "server-a")
          | Error _ -> false)
      && (match
            request "mcpServer/resource/read"
              {|{"threadId":"t1","server":"server-a","uri":"file:///tmp/resource"}|}
          with
          | Ok req ->
              C.client_request_serialization_scope req = Some (C.Thread "t1")
          | Error _ -> false) );
  ]

let checks =
  checks_thread_start @ checks_thread_resume_fork @ checks_thread_lists
  @ checks_plugin @ checks_mcp @ checks_envelope

(* Zero upstream cases for these envelope arms: nothing
   transcribed into the 399 denominator, which stays
   unchanged. *)
let transcribed_case_count = 0
let blocked_case_count = 0
let check_count = List.length checks

(* Wiring: the gate re-exports the strict client-request
   envelope decoder so the cluster is reachable on the sub
   path, not only from the selfcheck. *)
let client_request_pass_object_wire_strict_depth_gate wire =
  C.client_request_of_json wire

let wiring_registry =
  [
    ("client_request_of_json", "main");
    ("make_client_request", "main");
    ("client_request_pass_object_wire_strict_depth_gate", "sub");
  ]
