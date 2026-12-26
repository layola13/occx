(* Protocol unit-test surface round 15 (2026-12-27, protocol
   line): app-server v2 permission-approval wire strictness
   cluster.  The depth tail is 0 named cases, so this opens
   the neighbouring fail-open surface: the v2 wire codecs
   (protocol/v2/permissions.rs + item.rs) normalized field
   presence/defaults but did not type-check most present
   fields, so a forged grant/approval payload decoded with
   wrong-typed network.enabled / strictAutoReview /
   read/write roots / sandbox entries, a malformed
   network-approval context, execpolicy or network-policy
   amendments, available decisions, or command actions --
   exactly the payloads that widen what may run without a
   fresh prompt.  No upstream cases are transcribed (these
   types have no upstream unit cases of their own), so the
   399 denominator is unchanged; every pin is the upstream
   production serde semantics, semantic 1:1, no assertion
   weakened to pass.  Relative legacy read/write roots stay
   decodable (serde LegacyAppPathString) and only fail at
   core conversion, as upstream; unknown fields stay
   ignored except on the deny_unknown_fields request
   profile; the serde(skip) inherited_metadata special
   path must never be grantable from the wire.
   Lion four-way: pure semantics 24 checks; mock IO 0;
   blocked 0 in this surface (the single blocked case stays
   the round-2 macOS intersection case); impl detail 0.
   Deviations are fixed in production bodies, never here. *)

module J = Codex_json
module W = Codex_app_server_v2_wire_codecs

let parse s = J.of_string s
let is_error = function Error _ -> true | Ok _ -> false
let is_ok = function Ok _ -> true | Error _ -> false
let field j k = J.find k j

(* ---------- PermissionsRequestApprovalResponse / granted ---------- *)

let checks_response =
  [
    ( "response_roundtrip_session_strict",
      match
        W.permissions_request_approval_response_of_json
          (parse
             {|{"permissions":{"network":{"enabled":true},"fileSystem":{"read":["/tmp/r"],"write":null}},"scope":"session","strictAutoReview":true}|})
      with
      | Ok r ->
          field r "scope" = Some (J.String "session")
          && field r "strictAutoReview" = Some (J.Bool true)
      | Error _ -> false );
    ( "response_defaults_turn_and_null_strict_omitted",
      match
        W.permissions_request_approval_response_of_json
          (parse {|{"permissions":{},"strictAutoReview":null}|})
      with
      | Ok r ->
          field r "scope" = Some (J.String "turn")
          && field r "strictAutoReview" = None
      | Error _ -> false );
    ( "response_strict_auto_review_wrong_type_never_dropped",
      (* a forged strictAutoReview must not silently become
         absent (= no strict review) *)
      is_error
        (W.permissions_request_approval_response_of_json
           (parse {|{"permissions":{},"strictAutoReview":"yes"}|}))
      && is_error
           (W.permissions_request_approval_response_of_json
              (parse {|{"permissions":{},"strictAutoReview":1}|})) );
    ( "response_scope_closed_enum",
      is_error
        (W.permissions_request_approval_response_of_json
           (parse {|{"permissions":{},"scope":"forever"}|}))
      && is_error
           (W.permissions_request_approval_response_of_json
              (parse {|{"permissions":{},"scope":1}|}))
      && is_error
           (W.permissions_request_approval_response_of_json
              (parse {|{"scope":"turn"}|})) );
    ( "granted_network_enabled_wrong_type_never_none",
      is_error
        (W.granted_permission_profile_of_json
           (parse {|{"network":{"enabled":"true"}}|}))
      && is_error
           (W.granted_permission_profile_of_json
              (parse {|{"network":{"enabled":1}}|}))
      && is_ok
           (W.granted_permission_profile_of_json
              (parse {|{"network":{"enabled":null}}|}))
      && is_ok (W.granted_permission_profile_of_json (parse {|{}|})) );
    ( "granted_fs_read_write_typed_string_arrays",
      is_error
        (W.granted_permission_profile_of_json
           (parse {|{"fileSystem":{"read":"/tmp","write":null}}|}))
      && is_error
           (W.granted_permission_profile_of_json
              (parse {|{"fileSystem":{"read":null,"write":[1]}}|}))
      && is_error
           (W.granted_permission_profile_of_json
              (parse {|{"fileSystem":{"read":[null],"write":null}}|}))
      && is_ok
           (W.granted_permission_profile_of_json
              (parse {|{"fileSystem":{"read":["relative"],"write":null}}|})) );
    ( "granted_fs_entries_malformed_never_granted",
      is_error
        (W.granted_permission_profile_of_json
           (parse {|{"fileSystem":{"read":null,"write":null,"entries":"x"}}|}))
      && is_error
           (W.granted_permission_profile_of_json
              (parse {|{"fileSystem":{"read":null,"write":null,"entries":[{}]}}|}))
      && is_error
           (W.granted_permission_profile_of_json
              (parse
                 {|{"fileSystem":{"read":null,"write":null,"entries":[{"path":{"type":"special","value":{"kind":"root"}},"access":"execute"}]}}|}))
      && is_error
           (W.granted_permission_profile_of_json
              (parse
                 {|{"fileSystem":{"read":null,"write":null,"entries":[{"path":{"type":"glob_pattern"},"access":"deny"}]}}|})) );
    ( "granted_fs_entries_valid_special_and_glob",
      is_ok
        (W.granted_permission_profile_of_json
           (parse
              {|{"fileSystem":{"read":null,"write":null,"entries":[{"path":{"type":"special","value":{"kind":"root"}},"access":"write"},{"path":{"type":"glob_pattern","pattern":"**/*.env"},"access":"deny"},{"path":{"type":"special","value":{"kind":"project_roots","subpath":"src"}},"access":"read"}]}}|})) );
    ( "special_inherited_metadata_never_grantable",
      (* serde(skip) upstream: internal saved-profile
         restriction, never a client-submitted grant *)
      is_error
        (W.file_system_special_path_of_json
           (parse {|{"kind":"inherited_metadata","source":"/tmp"}|}))
      && is_error
           (W.granted_permission_profile_of_json
              (parse
                 {|{"fileSystem":{"read":null,"write":null,"entries":[{"path":{"type":"special","value":{"kind":"inherited_metadata","source":"/tmp"}},"access":"write"}]}}|})) );
    ( "special_subpath_typed_and_duplicates_rejected",
      is_error
        (W.file_system_special_path_of_json
           (parse {|{"kind":"project_roots","subpath":1}|}))
      && is_error
           (W.file_system_special_path_of_json
              (parse {|{"kind":"root","kind":"minimal"}|}))
      && is_error
           (W.file_system_special_path_of_json
              (parse
                 {|{"kind":"unknown","path":"x","subpath":"a","subpath":"b"}|}))
      && is_error
           (W.file_system_special_path_of_json
              (parse {|{"kind":"unknown","path":1}|}))
      && is_ok
           (W.file_system_special_path_of_json
              (parse {|{"kind":"current_working_directory","subpath":null}|})) );
    ( "profile_duplicate_fields_rejected",
      is_error
        (W.granted_permission_profile_of_json
           (parse {|{"network":{"enabled":true},"network":null}|}))
      && is_error
           (W.granted_permission_profile_of_json
              (parse {|{"network":{"enabled":true,"enabled":false}}|}))
      && is_error
           (W.granted_permission_profile_of_json
              (parse
                 {|{"fileSystem":{"read":[],"read":["/tmp"],"write":null}}|})) );
    ( "request_and_additional_profiles_typed",
      is_error
        (W.request_permission_profile_of_json
           (parse {|{"network":{"enabled":"yes"},"fileSystem":null}|}))
      && is_error
           (W.additional_permission_profile_of_json
              (parse
                 {|{"network":null,"fileSystem":{"read":null,"write":null,"entries":[{"path":{"type":"path","path":1},"access":"read"}]}}|}))
      && is_ok
           (W.request_permission_profile_of_json
              (parse {|{"network":null,"fileSystem":null}|})) );
    ( "glob_scan_max_depth_nonzero_usize",
      is_error
        (W.additional_file_system_permissions_of_json
           (parse {|{"read":null,"write":null,"globScanMaxDepth":-1}|}))
      && is_error
           (W.additional_file_system_permissions_of_json
              (parse {|{"read":null,"write":null,"globScanMaxDepth":1.5}|}))
      && is_error
           (W.additional_file_system_permissions_of_json
              (parse {|{"read":null,"write":null,"globScanMaxDepth":"2"}|}))
      && is_ok
           (W.additional_file_system_permissions_of_json
              (parse {|{"read":null,"write":null,"globScanMaxDepth":2}|})) );
  ]

(* ---------- PermissionsRequestApprovalParams ---------- *)

let checks_permissions_params =
  [
    ( "permissions_params_roundtrip",
      match
        W.permissions_request_approval_params_of_json
          (parse
             {|{"threadId":"t1","turnId":"u1","itemId":"i1","environmentId":"remote","startedAtMs":1,"cwd":"/repo","reason":null,"permissions":{"network":{"enabled":true},"fileSystem":null}}|})
      with
      | Ok p -> field p "cwd" = Some (J.String "/repo")
      | Error _ -> false );
    ( "permissions_params_typed_fields",
      is_error
        (W.permissions_request_approval_params_of_json
           (parse
              {|{"threadId":1,"turnId":"u1","itemId":"i1","startedAtMs":1,"cwd":"/repo","reason":null,"permissions":{"network":null,"fileSystem":null}}|}))
      && is_error
           (W.permissions_request_approval_params_of_json
              (parse
                 {|{"threadId":"t1","turnId":"u1","itemId":"i1","startedAtMs":"1","cwd":"/repo","reason":null,"permissions":{"network":null,"fileSystem":null}}|}))
      && is_error
           (W.permissions_request_approval_params_of_json
              (parse
                 {|{"threadId":"t1","turnId":"u1","itemId":"i1","startedAtMs":1,"cwd":1,"reason":null,"permissions":{"network":null,"fileSystem":null}}|}))
      && is_error
           (W.permissions_request_approval_params_of_json
              (parse
                 {|{"threadId":"t1","turnId":"u1","itemId":"i1","startedAtMs":1,"cwd":"/repo","reason":1,"permissions":{"network":null,"fileSystem":null}}|}))
      && is_error
           (W.permissions_request_approval_params_of_json
              (parse
                 {|{"threadId":"t1","turnId":"u1","itemId":"i1","environmentId":1,"startedAtMs":1,"cwd":"/repo","reason":null,"permissions":{"network":null,"fileSystem":null}}|})) );
    ( "permissions_params_forged_profile_rejected",
      is_error
        (W.permissions_request_approval_params_of_json
           (parse
              {|{"threadId":"t1","turnId":"u1","itemId":"i1","startedAtMs":1,"cwd":"/repo","reason":null,"permissions":{"network":{"enabled":"yes"},"fileSystem":null}}|}))
      && is_error
           (W.permissions_request_approval_params_of_json
              (parse
                 {|{"threadId":"t1","turnId":"u1","itemId":"i1","startedAtMs":1,"cwd":"/repo","reason":null,"permissions":{"network":null,"fileSystem":{"read":null,"write":null,"entries":[{}]}}}|})) );
  ]

(* ---------- CommandExecutionRequestApprovalParams ---------- *)

let command_params extra =
  W.command_execution_request_approval_params_of_json
    (parse
       ({|{"threadId":"t1","turnId":"u1","itemId":"i1","startedAtMs":1|}
        ^ extra ^ "}"))

let checks_command_params =
  [
    ( "command_params_kind_camel_and_default",
      (match command_params {|,"kind":"humanCommand"|} with
       | Ok p -> field p "kind" = Some (J.String "humanCommand")
       | Error _ -> false)
      && (match command_params "" with
          | Ok p -> field p "kind" = Some (J.String "command")
          | Error _ -> false)
      && is_ok (command_params {|,"kind":"writeStdin"|}) );
    ( "command_params_kind_unknown_never_command",
      (* a near-miss human kind must not degrade to a plain
         command prompt *)
      is_error (command_params {|,"kind":"human_command"|})
      && is_error (command_params {|,"kind":"human"|})
      && is_error (command_params {|,"kind":null|}) );
    ( "command_params_typed_fields",
      is_error
        (W.command_execution_request_approval_params_of_json
           (parse
              {|{"threadId":1,"turnId":"u1","itemId":"i1","startedAtMs":1}|}))
      && is_error
           (W.command_execution_request_approval_params_of_json
              (parse
                 {|{"threadId":"t1","turnId":"u1","itemId":"i1","startedAtMs":1.5}|}))
      && is_error (command_params {|,"approvalId":1|})
      && is_error (command_params {|,"environmentId":1|})
      && is_error (command_params {|,"reason":1|})
      && is_error (command_params {|,"command":["ls"]|})
      && is_error (command_params {|,"cwd":1|})
      && is_ok (command_params {|,"command":"ls","cwd":"/tmp"|}) );
    ( "command_params_network_context_strict",
      is_ok
        (command_params
           {|,"networkApprovalContext":{"host":"example.com","protocol":"socks5Tcp"}|})
      && is_error
           (command_params
              {|,"networkApprovalContext":{"host":1,"protocol":"https"}|})
      && is_error
           (command_params
              {|,"networkApprovalContext":{"host":"example.com","protocol":"socks5_tcp"}|})
      && is_error
           (command_params
              {|,"networkApprovalContext":{"protocol":"https"}|})
      && is_error
           (command_params
              {|,"networkApprovalContext":{"host":"a","host":"b","protocol":"https"}|}) );
    ( "command_params_amendments_strict",
      is_ok (command_params {|,"proposedExecpolicyAmendment":["ls","-la"]|})
      && is_error (command_params {|,"proposedExecpolicyAmendment":"ls"|})
      && is_error (command_params {|,"proposedExecpolicyAmendment":["ls",1]|})
      && is_ok
           (command_params
              {|,"proposedNetworkPolicyAmendments":[{"host":"example.com","action":"allow"}]|})
      && is_error
           (command_params
              {|,"proposedNetworkPolicyAmendments":[{"host":"example.com","action":"permit"}]|})
      && is_error
           (command_params
              {|,"proposedNetworkPolicyAmendments":[{"action":"allow"}]|})
      && is_error
           (command_params
              {|,"proposedNetworkPolicyAmendments":[{"host":1,"action":"deny"}]|}) );
    ( "command_params_available_decisions_strict",
      is_ok
        (command_params
           {|,"availableDecisions":["accept","acceptForSession","decline","cancel",{"acceptWithExecpolicyAmendment":{"execpolicyAmendment":["ls"]}},{"applyNetworkPolicyAmendment":{"networkPolicyAmendment":{"host":"example.com","action":"deny"}}}]|})
      && is_error (command_params {|,"availableDecisions":["approved"]|})
      && is_error
           (command_params
              {|,"availableDecisions":[{"acceptWithExecpolicyAmendment":{"execpolicyAmendment":"ls"}}]|})
      && is_error
           (command_params
              {|,"availableDecisions":[{"accept":{},"decline":{}}]|})
      && is_error (command_params {|,"availableDecisions":"accept"|}) );
    ( "command_params_command_actions_strict",
      is_ok
        (command_params
           {|,"commandActions":[{"type":"read","command":"cat f","name":"f","path":"/tmp/f"},{"type":"listFiles","command":"ls","path":null},{"type":"search","command":"rg x","query":"x","path":null},{"type":"unknown","command":"make"}]|})
      && is_error (command_params {|,"commandActions":"ls"|})
      && is_error
           (command_params
              {|,"commandActions":[{"type":"read","command":"cat f","name":"f"}]|})
      && is_error
           (command_params
              {|,"commandActions":[{"type":"execute","command":"make"}]|})
      && is_error
           (command_params
              {|,"commandActions":[{"type":"search","command":"rg","query":1,"path":null}]|}) );
    ( "command_params_additional_permissions_forged",
      is_error
        (command_params
           {|,"additionalPermissions":{"network":{"enabled":"yes"},"fileSystem":null}|})
      && is_error
           (command_params
              {|,"additionalPermissions":{"network":null,"fileSystem":{"read":"/tmp","write":null}}|})
      && is_error
           (command_params
              {|,"additionalPermissions":{"network":null,"fileSystem":{"read":null,"write":null,"entries":[{"path":{"type":"special","value":{"kind":"inherited_metadata","source":"/tmp"}},"access":"write"}]}}|})
      && is_ok
           (command_params
              {|,"additionalPermissions":{"network":null,"fileSystem":{"read":["relative/path"],"write":null}}|}) );
  ]

let checks =
  checks_response @ checks_permissions_params @ checks_command_params

(* Zero upstream cases for these types: nothing transcribed
   into the 399 denominator, which stays unchanged. *)
let transcribed_case_count = 0
let blocked_case_count = 0
let check_count = List.length checks

(* Wiring: the gate re-exports the strict granted-profile
   decoder so the cluster is reachable on the sub path, not
   only from the selfcheck. *)
let permission_approval_wire_strict_depth_gate wire =
  W.granted_permission_profile_of_json wire

let wiring_registry =
  [
    ("permissions_request_approval_response_of_json", "main");
    ("granted_permission_profile_of_json", "main");
    ("request_permission_profile_of_json", "main");
    ("additional_permission_profile_of_json", "main");
    ("permissions_request_approval_params_of_json", "main");
    ("command_execution_request_approval_params_of_json", "main");
    ("permission_approval_wire_strict_depth_gate", "sub");
  ]
