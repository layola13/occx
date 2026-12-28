(* Protocol unit-test surface round 18 (2026-12-27, protocol
   line): client-request Object_specs params wire strictness
   cluster, the residual registered in round 17.  The depth
   tail is 0 named cases, so this continues the neighbouring
   fail-open surface: the mutating / exec / fs / environment /
   initialize client_request_definitions! variants still
   carried Object_specs params in the envelope, and
   normalize_specs checks presence/defaults/duplicates but
   not the type of a present field -- command/exec with a
   string command, a forged sandboxPolicy type or a
   wrong-typed env decoded as a valid standalone exec,
   fs/readFile with a relative or numeric path, environment/
   add with a numeric bearer token field or negative connect
   timeout, thread/goal/set with a near-miss status or
   origin, initialize with a numeric client name or a
   string experimentalApi capability.  Strict params codecs
   already existed beside the envelope for some arms
   (fs/readFile, skills/extraRoots/set, plugin/uninstall)
   but the main client_request_of_json path never reached
   them, and command_exec_params_of_json itself did not
   type-check present fields.  No upstream cases are
   transcribed (these envelope arms have no upstream unit
   cases of their own beyond the already-pinned common.rs
   surface), so the 399 denominator is unchanged; every pin
   is the upstream production serde semantics, semantic 1:1,
   no assertion weakened to pass.  Unknown fields stay
   ignored; Option fields absent-or-null read None;
   duplicate known fields error (never first-wins);
   AbsolutePathBuf fields reject relative paths;
   ThreadGoalStatus / ThreadGoalMutationOrigin are
   camelCase closed enums; AddCreditsNudgeCreditType is
   snake_case; the guardian-denied-action event is an
   opaque JsonValue upstream and stays opaque (null is a
   legitimate value).  Lion four-way: pure semantics 30
   checks; mock IO 0; blocked 0 in this surface (the single
   blocked case stays the round-2 macOS intersection case);
   impl detail 0.  Deviations are fixed in production
   bodies, never here. *)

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

(* ---------- command/exec ---------- *)

let exec = "command/exec"

let checks_command_exec =
  [
    ( "command_exec_minimal_and_full_roundtrip",
      is_ok (request exec {|{"command":["pwd"]}|})
      && is_ok
           (request exec
              {|{"command":["ls","-la"],"processId":"p1","tty":true,"streamStdin":true,"streamStdoutStderr":true,"outputBytesCap":1024,"timeoutMs":5000,"cwd":"/repo","env":{"A":"1","B":null},"size":{"rows":24,"cols":80},"permissionProfile":":read-only"}|})
      && is_ok
           (request exec
              {|{"command":["pwd"],"sandboxPolicy":{"type":"workspaceWrite","writableRoots":["/repo"],"networkAccess":false}}|})
      && is_ok
           (request exec
              {|{"command":["pwd"],"sandboxPolicy":{"type":"dangerFullAccess"}}|})
      && is_ok (request exec {|{"command":["pwd"],"future":1,"future":2}|}) );
    ( "command_exec_command_must_be_string_argv",
      (* a forged command must never decode as an argv the
         server would run *)
      is_error (request exec {|{}|})
      && is_error (request exec {|{"command":"pwd"}|})
      && is_error (request exec {|{"command":[1]}|})
      && is_error (request exec {|{"command":null}|})
      && is_error (request exec {|{"command":["pwd",null]}|}) );
    ( "command_exec_sandbox_policy_forged_never_decodes",
      is_error
        (request exec
           {|{"command":["pwd"],"sandboxPolicy":{"type":"danger-full-access"}}|})
      && is_error
           (request exec
              {|{"command":["pwd"],"sandboxPolicy":{"type":"workspaceWrite","writableRoots":"/repo"}}|})
      && is_error
           (request exec
              {|{"command":["pwd"],"sandboxPolicy":{"type":"readOnly","networkAccess":"yes"}}|})
      && is_error
           (request exec {|{"command":["pwd"],"sandboxPolicy":"readOnly"}|})
      && is_error
           (request exec
              {|{"command":["pwd"],"sandboxPolicy":{"type":"externalSandbox","networkAccess":"open"}}|})
      && is_error (request exec {|{"command":["pwd"],"permissionProfile":1}|}) );
    ( "command_exec_numeric_fields_typed",
      is_error (request exec {|{"command":["pwd"],"outputBytesCap":-1}|})
      && is_error (request exec {|{"command":["pwd"],"outputBytesCap":1.5}|})
      && is_error (request exec {|{"command":["pwd"],"outputBytesCap":"1024"}|})
      && is_error (request exec {|{"command":["pwd"],"timeoutMs":1.5}|})
      && is_error (request exec {|{"command":["pwd"],"timeoutMs":"5000"}|})
      && is_ok (request exec {|{"command":["pwd"],"timeoutMs":-1}|}) );
    ( "command_exec_env_and_size_typed",
      is_error (request exec {|{"command":["pwd"],"env":[]}|})
      && is_error (request exec {|{"command":["pwd"],"env":{"A":1}}|})
      && is_error (request exec {|{"command":["pwd"],"size":{"rows":24}}|})
      && is_error
           (request exec {|{"command":["pwd"],"size":{"rows":-1,"cols":80}}|})
      && is_error
           (request exec {|{"command":["pwd"],"size":{"rows":65536,"cols":80}}|})
      && is_error
           (request exec {|{"command":["pwd"],"size":{"rows":"24","cols":80}}|})
      && is_error (request exec {|{"command":["pwd"],"size":true}|}) );
    ( "command_exec_scalar_fields_typed",
      is_error (request exec {|{"command":["pwd"],"processId":1}|})
      && is_error (request exec {|{"command":["pwd"],"cwd":1}|})
      && is_error (request exec {|{"command":["pwd"],"tty":"yes"}|})
      && is_error
           (request exec {|{"command":["pwd"],"command":["ls"]}|}) );
  ]

(* ---------- fs / skills roots ---------- *)

let checks_fs =
  [
    ( "fs_read_file_absolute_path_only",
      is_ok (request "fs/readFile" {|{"path":"/tmp/example"}|})
      && is_error (request "fs/readFile" {|{}|})
      && is_error (request "fs/readFile" {|{"path":"relative/path"}|})
      && is_error (request "fs/readFile" {|{"path":1}|})
      && is_error (request "fs/readFile" {|{"path":null}|}) );
    ( "fs_get_metadata_absolute_path_only",
      is_ok (request "fs/getMetadata" {|{"path":"/tmp/example"}|})
      && is_error (request "fs/getMetadata" {|{"path":"relative"}|})
      && is_error (request "fs/getMetadata" {|{"path":[]}|}) );
    ( "fs_watch_typed_watch_id_and_absolute_path",
      is_ok (request "fs/watch" {|{"watchId":"w1","path":"/tmp/repo"}|})
      && is_error (request "fs/watch" {|{"path":"/tmp/repo"}|})
      && is_error (request "fs/watch" {|{"watchId":1,"path":"/tmp/repo"}|})
      && is_error (request "fs/watch" {|{"watchId":"w1","path":"relative"}|})
      && is_error (request "fs/watch" {|{"watchId":"w1","path":1}|}) );
    ( "skills_extra_roots_absolute_path_list",
      is_ok (request "skills/extraRoots/set" {|{"extraRoots":["/tmp/skills"]}|})
      && is_ok (request "skills/extraRoots/set" {|{"extraRoots":[]}|})
      && is_error (request "skills/extraRoots/set" {|{}|})
      && is_error
           (request "skills/extraRoots/set" {|{"extraRoots":["relative"]}|})
      && is_error (request "skills/extraRoots/set" {|{"extraRoots":"/tmp"}|})
      && is_error (request "skills/extraRoots/set" {|{"extraRoots":[1]}|}) );
  ]

(* ---------- environment/add ---------- *)

let checks_environment =
  [
    ( "environment_add_minimal_and_full_roundtrip",
      is_ok
        (request "environment/add"
           {|{"environmentId":"remote-a","execServerUrl":"ws://127.0.0.1:8765"}|})
      && is_ok
           (request "environment/add"
              {|{"environmentId":"remote-a","execServerUrl":"wss://example.invalid","authBearerToken":"sample","websocketRequestId":"r1","connectTimeoutMs":300000,"skills":{"required":["skill-a"]}}|})
      && is_ok
           (request "environment/add"
              {|{"environmentId":"remote-a","execServerUrl":"ws://127.0.0.1:8765","skills":null}|}) );
    ( "environment_add_identity_fields_typed",
      is_error (request "environment/add" {|{}|})
      && is_error
           (request "environment/add"
              {|{"environmentId":1,"execServerUrl":"ws://127.0.0.1:8765"}|})
      && is_error
           (request "environment/add" {|{"environmentId":"remote-a"}|})
      && is_error
           (request "environment/add"
              {|{"environmentId":"remote-a","execServerUrl":1}|})
      && is_error
           (request "environment/add"
              {|{"environmentId":"remote-a","execServerUrl":"ws://127.0.0.1:8765","websocketRequestId":1}|}) );
    ( "environment_add_token_and_timeout_typed",
      (* a wrong-typed bearer token field must never decode
         as an authenticated executor registration *)
      is_error
        (request "environment/add"
           {|{"environmentId":"remote-a","execServerUrl":"ws://127.0.0.1:8765","authBearerToken":1}|})
      && is_error
           (request "environment/add"
              {|{"environmentId":"remote-a","execServerUrl":"ws://127.0.0.1:8765","connectTimeoutMs":-1}|})
      && is_error
           (request "environment/add"
              {|{"environmentId":"remote-a","execServerUrl":"ws://127.0.0.1:8765","connectTimeoutMs":1.5}|})
      && is_error
           (request "environment/add"
              {|{"environmentId":"remote-a","execServerUrl":"ws://127.0.0.1:8765","connectTimeoutMs":"300000"}|}) );
    ( "environment_add_skills_typed",
      is_error
        (request "environment/add"
           {|{"environmentId":"remote-a","execServerUrl":"ws://127.0.0.1:8765","skills":[]}|})
      && is_error
           (request "environment/add"
              {|{"environmentId":"remote-a","execServerUrl":"ws://127.0.0.1:8765","skills":{"required":"skill-a"}}|})
      && is_error
           (request "environment/add"
              {|{"environmentId":"remote-a","execServerUrl":"ws://127.0.0.1:8765","skills":{"required":[1]}}|})
      && is_error
           (request "environment/add"
              {|{"environmentId":"remote-a","execServerUrl":"ws://127.0.0.1:8765","skills":{"required":["a"],"required":["b"]}}|}) );
  ]

(* ---------- initialize ---------- *)

let checks_initialize =
  [
    ( "initialize_minimal_and_full_roundtrip",
      is_ok
        (request "initialize"
           {|{"clientInfo":{"name":"codex_vscode","title":null,"version":"0.1.0"}}|})
      && is_ok
           (request "initialize"
              {|{"clientInfo":{"name":"codex_vscode","title":"Codex","version":"0.1.0"},"capabilities":{"experimentalApi":true,"requestAttestation":true,"optOutNotificationMethods":["thread/started"],"extensions":{"io.modelcontextprotocol/ui":{}}}}|}) );
    ( "initialize_client_info_typed",
      is_error (request "initialize" {|{}|})
      && is_error
           (request "initialize"
              {|{"clientInfo":{"name":1,"version":"0.1.0"}}|})
      && is_error
           (request "initialize" {|{"clientInfo":{"name":"codex_vscode"}}|})
      && is_error
           (request "initialize"
              {|{"clientInfo":{"name":"codex_vscode","version":1}}|})
      && is_error
           (request "initialize"
              {|{"clientInfo":{"name":"codex_vscode","title":1,"version":"0.1.0"}}|})
      && is_error (request "initialize" {|{"clientInfo":"codex_vscode"}|}) );
    ( "initialize_capabilities_typed",
      (* a string experimentalApi must never read as an
         experimental-API opt-in *)
      is_error
        (request "initialize"
           {|{"clientInfo":{"name":"a","version":"1"},"capabilities":{"experimentalApi":"yes"}}|})
      && is_error
           (request "initialize"
              {|{"clientInfo":{"name":"a","version":"1"},"capabilities":{"requiredHumanApproval":1}}|})
      && is_error
           (request "initialize"
              {|{"clientInfo":{"name":"a","version":"1"},"capabilities":{"optOutNotificationMethods":"thread/started"}}|})
      && is_error
           (request "initialize"
              {|{"clientInfo":{"name":"a","version":"1"},"capabilities":{"optOutNotificationMethods":[1]}}|})
      && is_error
           (request "initialize"
              {|{"clientInfo":{"name":"a","version":"1"},"capabilities":{"extensions":[]}}|})
      && is_error
           (request "initialize"
              {|{"clientInfo":{"name":"a","version":"1"},"capabilities":true}|}) );
  ]

(* ---------- thread admin / goal ---------- *)

let checks_thread_admin =
  [
    ( "thread_archive_goal_get_clear_typed_thread_id",
      is_ok (request "thread/archive" {|{"threadId":"t1"}|})
      && is_error (request "thread/archive" {|{}|})
      && is_error (request "thread/archive" {|{"threadId":1}|})
      && is_ok (request "thread/goal/get" {|{"threadId":"t1"}|})
      && is_error (request "thread/goal/get" {|{"threadId":null}|})
      && is_ok
           (request "thread/goal/clear"
              {|{"threadId":"t1","origin":"user"}|})
      && is_error
           (request "thread/goal/clear"
              {|{"threadId":"t1","origin":"system"}|})
      && is_error (request "thread/goal/clear" {|{"threadId":1}|}) );
    ( "thread_goal_set_closed_enums_and_typed_fields",
      is_ok
        (request "thread/goal/set"
           {|{"threadId":"t1","origin":"automatic","objective":"ship","status":"usageLimited","tokenBudget":1000}|})
      && is_ok
           (request "thread/goal/set"
              {|{"threadId":"t1","status":"active","tokenBudget":null}|})
      && is_error (request "thread/goal/set" {|{"status":"active"}|})
      && is_error
           (request "thread/goal/set"
              {|{"threadId":"t1","status":"usage_limited"}|})
      && is_error
           (request "thread/goal/set" {|{"threadId":"t1","status":"done"}|})
      && is_error
           (request "thread/goal/set" {|{"threadId":"t1","origin":"User"}|})
      && is_error
           (request "thread/goal/set" {|{"threadId":"t1","objective":1}|})
      && is_error
           (request "thread/goal/set"
              {|{"threadId":"t1","tokenBudget":1.5}|})
      && is_error
           (request "thread/goal/set"
              {|{"threadId":"t1","tokenBudget":"1000"}|}) );
    ( "thread_section_move_required_nullable_section",
      is_ok
        (request "thread/section/move"
           {|{"threadId":"t1","sectionId":null}|})
      && is_ok
           (request "thread/section/move"
              {|{"threadId":"t1","sectionId":"s1","beforeThreadId":"t2"}|})
      && is_error (request "thread/section/move" {|{"threadId":"t1"}|})
      && is_error
           (request "thread/section/move"
              {|{"threadId":"t1","sectionId":1}|})
      && is_error
           (request "thread/section/move"
              {|{"threadId":1,"sectionId":null}|})
      && is_error
           (request "thread/section/move"
              {|{"threadId":"t1","sectionId":null,"beforeThreadId":1}|}) );
    ( "thread_approve_guardian_denied_action_typed_thread_opaque_event",
      is_ok
        (request "thread/approveGuardianDeniedAction"
           {|{"threadId":"t1","event":{"id":"g1"}}|})
      && is_ok
           (request "thread/approveGuardianDeniedAction"
              {|{"threadId":"t1","event":null}|})
      && is_error
           (request "thread/approveGuardianDeniedAction"
              {|{"threadId":"t1"}|})
      && is_error
           (request "thread/approveGuardianDeniedAction"
              {|{"threadId":1,"event":{}}|}) );
    ( "thread_background_terminals_typed",
      is_ok (request "thread/backgroundTerminals/clean" {|{"threadId":"t1"}|})
      && is_error
           (request "thread/backgroundTerminals/clean" {|{"threadId":1}|})
      && is_ok
           (request "thread/backgroundTerminals/list"
              {|{"threadId":"t1","cursor":null,"limit":25}|})
      && is_error
           (request "thread/backgroundTerminals/list"
              {|{"threadId":"t1","cursor":1}|})
      && is_error
           (request "thread/backgroundTerminals/list"
              {|{"threadId":"t1","limit":-1}|})
      && is_error
           (request "thread/backgroundTerminals/list"
              {|{"threadId":"t1","limit":4294967296}|})
      && is_ok
           (request "thread/backgroundTerminals/terminate"
              {|{"threadId":"t1","processId":"p1"}|})
      && is_error
           (request "thread/backgroundTerminals/terminate"
              {|{"threadId":"t1"}|})
      && is_error
           (request "thread/backgroundTerminals/terminate"
              {|{"threadId":"t1","processId":1}|}) );
  ]

(* ---------- config / account / search ---------- *)

let checks_config_account =
  [
    ( "marketplace_remove_and_plugin_uninstall_typed",
      is_ok (request "marketplace/remove" {|{"marketplaceName":"m1"}|})
      && is_error (request "marketplace/remove" {|{}|})
      && is_error (request "marketplace/remove" {|{"marketplaceName":1}|})
      && is_ok (request "plugin/uninstall" {|{"pluginId":"plugin-a"}|})
      && is_error (request "plugin/uninstall" {|{}|})
      && is_error (request "plugin/uninstall" {|{"pluginId":null}|}) );
    ( "send_add_credits_nudge_email_credit_type_closed",
      is_ok
        (request "account/sendAddCreditsNudgeEmail"
           {|{"creditType":"credits"}|})
      && is_ok
        (request "account/sendAddCreditsNudgeEmail"
           {|{"creditType":"usage_limit"}|})
      && is_error (request "account/sendAddCreditsNudgeEmail" {|{}|})
      && is_error
           (request "account/sendAddCreditsNudgeEmail"
              {|{"creditType":"usageLimit"}|})
      && is_error
           (request "account/sendAddCreditsNudgeEmail"
              {|{"creditType":1}|}) );
    ( "fuzzy_file_search_session_update_typed",
      is_ok
        (request "fuzzyFileSearch/sessionUpdate"
           {|{"sessionId":"s1","query":"main"}|})
      && is_error
           (request "fuzzyFileSearch/sessionUpdate" {|{"sessionId":"s1"}|})
      && is_error
           (request "fuzzyFileSearch/sessionUpdate"
              {|{"sessionId":1,"query":"main"}|})
      && is_error
           (request "fuzzyFileSearch/sessionUpdate"
              {|{"sessionId":"s1","query":1}|}) );
  ]

(* ---------- envelope level ---------- *)

let checks_envelope =
  [
    ( "client_request_object_specs_methods_all_known",
      List.for_all
        (fun (method_, params) -> is_ok (request method_ params))
        [
          ("initialize", {|{"clientInfo":{"name":"a","version":"1"}}|});
          ("thread/archive", {|{"threadId":"t1"}|});
          ("thread/goal/set", {|{"threadId":"t1"}|});
          ("thread/goal/get", {|{"threadId":"t1"}|});
          ("thread/goal/clear", {|{"threadId":"t1"}|});
          ("thread/section/move", {|{"threadId":"t1","sectionId":null}|});
          ( "thread/approveGuardianDeniedAction",
            {|{"threadId":"t1","event":{}}|} );
          ("thread/backgroundTerminals/clean", {|{"threadId":"t1"}|});
          ("thread/backgroundTerminals/list", {|{"threadId":"t1"}|});
          ( "thread/backgroundTerminals/terminate",
            {|{"threadId":"t1","processId":"p1"}|} );
          ("skills/extraRoots/set", {|{"extraRoots":[]}|});
          ("marketplace/remove", {|{"marketplaceName":"m1"}|});
          ("fs/readFile", {|{"path":"/tmp/example"}|});
          ("fs/getMetadata", {|{"path":"/tmp/example"}|});
          ("fs/watch", {|{"watchId":"w1","path":"/tmp/repo"}|});
          ("plugin/uninstall", {|{"pluginId":"plugin-a"}|});
          ( "environment/add",
            {|{"environmentId":"remote-a","execServerUrl":"ws://127.0.0.1:8765"}|} );
          ( "account/sendAddCreditsNudgeEmail",
            {|{"creditType":"credits"}|} );
          (exec, {|{"command":["pwd"]}|});
          ( "fuzzyFileSearch/sessionUpdate",
            {|{"sessionId":"s1","query":"main"}|} );
        ] );
    ( "client_request_object_specs_absent_or_malformed_params_rejected",
      is_error
        (C.client_request_of_json (parse {|{"method":"command/exec","id":1}|}))
      && is_error
           (C.client_request_of_json
              (parse {|{"method":"fs/readFile","id":1,"params":null}|}))
      && is_error
           (C.client_request_of_json
              (parse {|{"method":"environment/add","id":1,"params":[]}|}))
      && is_error
           (C.client_request_of_json
              (parse
                 {|{"method":"thread/archive","id":1,"params":{"threadId":"a"},"params":{"threadId":"b"}}|})) );
    ( "client_request_object_specs_unknown_fields_dropped_on_render",
      let params = params_of exec {|{"command":["pwd"],"future":1}|} in
      J.find "future" params = None
      && J.find "command" params
         = Some (J.Array [ J.String "pwd" ])
      && J.find "processId" params = Some J.Null );
    ( "client_request_object_specs_scopes_survive_strict_params",
      (match request exec {|{"command":["pwd"],"processId":"p1"}|} with
       | Ok req ->
           C.client_request_serialization_scope req
           = Some (C.Command_exec_process "p1")
       | Error _ -> false)
      && (match request "thread/archive" {|{"threadId":"t1"}|} with
          | Ok req ->
              C.client_request_serialization_scope req = Some (C.Thread "t1")
          | Error _ -> false)
      && (match request "fs/watch" {|{"watchId":"w1","path":"/tmp/repo"}|} with
          | Ok req ->
              C.client_request_serialization_scope req = Some (C.Fs_watch "w1")
          | Error _ -> false)
      && (match
            request "environment/add"
              {|{"environmentId":"remote-a","execServerUrl":"ws://127.0.0.1:8765"}|}
          with
          | Ok req ->
              C.client_request_serialization_scope req
              = Some (C.Global "environment")
          | Error _ -> false) );
    ( "client_request_object_specs_experimental_reasons_survive",
      (match
         request exec {|{"command":["pwd"],"permissionProfile":":read-only"}|}
       with
       | Ok req ->
           C.client_request_experimental_reason req
           = Some "command/exec.permissionProfile"
       | Error _ -> false)
      && (match
            request "environment/add"
              {|{"environmentId":"remote-a","execServerUrl":"ws://127.0.0.1:8765"}|}
          with
          | Ok req ->
              C.client_request_experimental_reason req
              = Some "environment/add"
          | Error _ -> false) );
  ]

let checks =
  checks_command_exec @ checks_fs @ checks_environment
  @ checks_initialize @ checks_thread_admin @ checks_config_account
  @ checks_envelope

(* Zero upstream cases for these envelope arms: nothing
   transcribed into the 399 denominator, which stays
   unchanged. *)
let transcribed_case_count = 0
let blocked_case_count = 0
let check_count = List.length checks

(* Wiring: the gate re-exports the strict client-request
   envelope decoder so the cluster is reachable on the sub
   path, not only from the selfcheck. *)
let client_request_object_specs_wire_strict_depth_gate wire =
  C.client_request_of_json wire

let wiring_registry =
  [
    ("client_request_of_json", "main");
    ("make_client_request", "main");
    ("client_request_object_specs_wire_strict_depth_gate", "sub");
  ]
