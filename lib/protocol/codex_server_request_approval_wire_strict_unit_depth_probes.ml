(* Protocol unit-test surface round 16 (2026-12-27, protocol
   line): server-request approval envelope wire strictness
   cluster.  The depth tail is 0 named cases, so this opens
   the neighbouring fail-open surface: upstream
   server_request_definitions! (protocol/common.rs) carries
   ten variants, but the envelope only defined five, so
   file-change / tool-user-input / permissions / dynamic-tool
   / apply-patch approval requests were unknown variants and
   their responses had no decision validation at all; the
   elicitation flatten variants missed the url and openaiForm
   modes; and present-field typing was unchecked, so a forged
   decision string, a wrong-typed identity/timestamp, or a
   malformed amendment decoded as a valid approval payload --
   exactly the payloads that let work run without a prompt.
   No upstream cases are transcribed (these envelope arms
   have no upstream unit cases of their own beyond the
   already-pinned common.rs surface), so the 399 denominator
   is unchanged; every pin is the upstream production serde
   semantics, semantic 1:1, no assertion weakened to pass.
   Unknown fields stay ignored; Option fields absent-or-null
   read None (incl. DynamicToolCall namespace); the legacy
   conversationId is a ThreadId, so a non-UUID identity is an
   error, not a routable approval; the form requestedSchema is the typed
   McpElicitationSchema (null / missing type+properties are
   errors) while openai/form and openaiForm keep it an opaque
   Value (null legitimate); legacy ReviewDecision is
   snake_case externally tagged.
   Lion four-way: pure semantics 32 checks; mock IO 0;
   blocked 0 in this surface (the single blocked case stays
   the round-2 macOS intersection case); impl detail 0.
   Deviations are fixed in production bodies, never here. *)

module J = Codex_json
module C = Codex_app_server_common_envelope_codecs

let parse s = J.of_string s
let is_error = function Error _ -> true | Ok _ -> false
let is_ok = function Ok _ -> true | Error _ -> false

let request method_ params =
  C.server_request_of_json
    (J.Object
       [ ("method", J.String method_); ("id", J.int 1);
         ("params", parse params) ])

let response method_ resp =
  C.server_response_of_json
    (J.Object
       [ ("method", J.String method_); ("id", J.int 1);
         ("response", parse resp) ])

(* ---------- FileChangeRequestApproval ---------- *)

let fc = "item/fileChange/requestApproval"

let checks_file_change =
  [
    ( "file_change_params_roundtrip",
      is_ok
        (request fc
           {|{"threadId":"t1","turnId":"u1","itemId":"i1","startedAtMs":1,"reason":null,"grantRoot":"/repo"}|})
      && is_ok
           (request fc
              {|{"threadId":"t1","turnId":"u1","itemId":"i1","startedAtMs":-5}|}) );
    ( "file_change_params_typed_fields",
      is_error
        (request fc
           {|{"threadId":1,"turnId":"u1","itemId":"i1","startedAtMs":1}|})
      && is_error
           (request fc
              {|{"threadId":"t1","turnId":"u1","itemId":"i1","startedAtMs":"1"}|})
      && is_error
           (request fc
              {|{"threadId":"t1","turnId":"u1","itemId":"i1","startedAtMs":1.5}|})
      && is_error
           (request fc
              {|{"threadId":"t1","turnId":"u1","itemId":"i1","startedAtMs":1,"reason":1}|})
      && is_error
           (request fc
              {|{"threadId":"t1","turnId":"u1","itemId":"i1","startedAtMs":1,"grantRoot":1}|})
      && is_error
           (request fc {|{"threadId":"t1","turnId":"u1","startedAtMs":1}|}) );
    ( "file_change_params_duplicates_rejected",
      is_error
        (request fc
           {|{"threadId":"t1","threadId":"t2","turnId":"u1","itemId":"i1","startedAtMs":1}|})
      && is_error
           (request fc
              {|{"threadId":"t1","turnId":"u1","itemId":"i1","startedAtMs":1,"grantRoot":"/a","grantRoot":"/b"}|}) );
    ( "file_change_decision_closed_enum",
      is_ok (response fc {|{"decision":"accept"}|})
      && is_ok (response fc {|{"decision":"acceptForSession"}|})
      && is_ok (response fc {|{"decision":"decline"}|})
      && is_ok (response fc {|{"decision":"cancel"}|}) );
    ( "file_change_decision_forged_never_accept",
      (* a near-miss approval must never read as accept *)
      is_error (response fc {|{"decision":"approved"}|})
      && is_error (response fc {|{"decision":"accept_for_session"}|})
      && is_error (response fc {|{"decision":true}|})
      && is_error (response fc {|{"decision":{"accept":{}}}|})
      && is_error (response fc {|{}|})
      && is_error
           (response fc {|{"decision":"accept","decision":"decline"}|}) );
  ]

(* ---------- CommandExecutionRequestApproval response ---------- *)

let cmd = "item/commandExecution/requestApproval"

let checks_command_response =
  [
    ( "command_decision_unit_and_amendments",
      is_ok (response cmd {|{"decision":"acceptForSession"}|})
      && is_ok
           (response cmd
              {|{"decision":{"acceptWithExecpolicyAmendment":{"execpolicyAmendment":["ls","-la"]}}}|})
      && is_ok
           (response cmd
              {|{"decision":{"applyNetworkPolicyAmendment":{"networkPolicyAmendment":{"host":"example.com","action":"allow"}}}}|}) );
    ( "command_decision_forged_never_accept",
      is_error (response cmd {|{"decision":"approved"}|})
      && is_error (response cmd {|{"decision":"accept_with_execpolicy_amendment"}|})
      && is_error
           (response cmd
              {|{"decision":{"acceptWithExecpolicyAmendment":{"execpolicyAmendment":"ls"}}}|})
      && is_error
           (response cmd
              {|{"decision":{"acceptWithExecpolicyAmendment":{"execpolicyAmendment":["ls",1]}}}|})
      && is_error
           (response cmd
              {|{"decision":{"applyNetworkPolicyAmendment":{"networkPolicyAmendment":{"host":"example.com","action":"permit"}}}}|})
      && is_error
           (response cmd
              {|{"decision":{"accept":{},"decline":{}}}|}) );
    ( "command_params_typed_identity",
      is_ok
        (request cmd
           {|{"threadId":"t1","turnId":"u1","itemId":"i1","startedAtMs":1}|})
      && is_error
           (request cmd
              {|{"threadId":1,"turnId":"u1","itemId":"i1","startedAtMs":1}|})
      && is_error
           (request cmd
              {|{"threadId":"t1","turnId":"u1","itemId":"i1","startedAtMs":"1"}|})
      && is_error (request cmd {|{"threadId":"t1"}|}) );
  ]

(* ---------- ToolRequestUserInput ---------- *)

let tui = "item/tool/requestUserInput"

let checks_user_input =
  [
    ( "user_input_params_roundtrip_legacy_blocking",
      is_ok
        (request tui
           {|{"threadId":"t1","turnId":"u1","itemId":"i1","questions":[{"id":"q1","header":"h","question":"?","options":[{"label":"a","description":"d"}]}],"autoResolutionMs":null}|})
      && is_ok
           (request tui
              {|{"threadId":"t1","turnId":"u1","itemId":"i1","questions":[],"isBlocking":false}|}) );
    ( "user_input_params_typed_fields",
      is_error
        (request tui
           {|{"threadId":1,"turnId":"u1","itemId":"i1","questions":[]}|})
      && is_error
           (request tui
              {|{"threadId":"t1","turnId":"u1","itemId":"i1","questions":{}}|})
      && is_error
           (request tui
              {|{"threadId":"t1","turnId":"u1","itemId":"i1","questions":[{"id":"q1","header":"h"}]}|})
      && is_error
           (request tui
              {|{"threadId":"t1","turnId":"u1","itemId":"i1","questions":[],"isBlocking":"yes"}|})
      && is_error
           (request tui
              {|{"threadId":"t1","turnId":"u1","itemId":"i1","questions":[],"autoResolutionMs":-1}|})
      && is_error
           (request tui
              {|{"threadId":"t1","turnId":"u1","itemId":"i1","questions":[],"autoResolutionMs":1.5}|}) );
    ( "user_input_question_flags_and_options_typed",
      is_error
        (request tui
           {|{"threadId":"t1","turnId":"u1","itemId":"i1","questions":[{"id":"q1","header":"h","question":"?","isSecret":"yes"}]}|})
      && is_error
           (request tui
              {|{"threadId":"t1","turnId":"u1","itemId":"i1","questions":[{"id":"q1","header":"h","question":"?","options":[{"label":"a"}]}]}|})
      && is_error
           (request tui
              {|{"threadId":"t1","turnId":"u1","itemId":"i1","questions":[{"id":"q1","header":"h","question":"?","options":"a"}]}|}) );
    ( "user_input_response_answers_typed",
      is_ok
        (response tui {|{"answers":{"q1":{"answers":["a","b"]},"q2":{"answers":[]}}}|})
      && is_ok (response tui {|{"answers":{}}|})
      && is_error (response tui {|{}|})
      && is_error (response tui {|{"answers":[]}|})
      && is_error (response tui {|{"answers":{"q1":{"answers":"a"}}}|})
      && is_error (response tui {|{"answers":{"q1":{"answers":[1]}}}|})
      && is_error (response tui {|{"answers":{"q1":{}}}|})
      && is_error
           (response tui
              {|{"answers":{"q1":{"answers":["a"],"answers":["b"]}}}|}) );
  ]

(* ---------- PermissionsRequestApproval envelope ---------- *)

let perm = "item/permissions/requestApproval"

let checks_permissions =
  [
    ( "permissions_params_roundtrip",
      is_ok
        (request perm
           {|{"threadId":"t1","turnId":"u1","itemId":"i1","environmentId":null,"startedAtMs":1,"cwd":"/repo","reason":null,"permissions":{"network":{"enabled":true},"fileSystem":null}}|}) );
    ( "permissions_params_forged_profile_rejected",
      is_error
        (request perm
           {|{"threadId":"t1","turnId":"u1","itemId":"i1","startedAtMs":1,"cwd":"/repo","permissions":{"network":{"enabled":"yes"},"fileSystem":null}}|})
      && is_error
           (request perm
              {|{"threadId":1,"turnId":"u1","itemId":"i1","startedAtMs":1,"cwd":"/repo","permissions":{"network":null,"fileSystem":null}}|})
      && is_error
           (request perm
              {|{"threadId":"t1","turnId":"u1","itemId":"i1","startedAtMs":1,"cwd":"/repo"}|}) );
    ( "permissions_response_grant_strict",
      is_ok
        (response perm
           {|{"permissions":{"network":{"enabled":true},"fileSystem":null},"scope":"session","strictAutoReview":true}|})
      && is_ok (response perm {|{"permissions":{}}|})
      && is_error
           (response perm
              {|{"permissions":{"network":{"enabled":"yes"}}}|})
      && is_error
           (response perm {|{"permissions":{},"scope":"forever"}|})
      && is_error
           (response perm {|{"permissions":{},"strictAutoReview":"yes"}|})
      && is_error (response perm {|{"scope":"turn"}|}) );
  ]

(* ---------- DynamicToolCall ---------- *)

let dyn = "item/tool/call"

let checks_dynamic =
  [
    ( "dynamic_params_roundtrip",
      is_ok
        (request dyn
           {|{"threadId":"t1","turnId":"u1","callId":"c1","namespace":null,"tool":"lookup","arguments":{"q":1}}|})
      && is_ok
           (request dyn
              {|{"supportedResultFormat":"structuredContent","threadId":"t1","turnId":"u1","callId":"c1","namespace":"ns","tool":"lookup","arguments":null}|}) );
    ( "dynamic_params_typed_fields",
      is_error
        (request dyn
           {|{"threadId":1,"turnId":"u1","callId":"c1","namespace":null,"tool":"lookup","arguments":{}}|})
      && is_ok
           (request dyn
              {|{"threadId":"t1","turnId":"u1","callId":"c1","tool":"lookup","arguments":{}}|})
      && is_error
           (request dyn
              {|{"threadId":"t1","turnId":"u1","callId":"c1","namespace":null,"tool":1,"arguments":{}}|})
      && is_error
           (request dyn
              {|{"supportedResultFormat":"contentItems","threadId":"t1","turnId":"u1","callId":"c1","namespace":null,"tool":"lookup","arguments":{}}|})
      && is_error
           (request dyn
              {|{"threadId":"t1","turnId":"u1","callId":"c1","namespace":1,"tool":"lookup","arguments":{}}|})
      && is_error
           (request dyn
              {|{"threadId":"t1","turnId":"u1","callId":"c1","namespace":null,"arguments":{}}|}) );
    ( "dynamic_result_exactly_one_field",
      is_ok
        (response dyn
           {|{"contentItems":[{"type":"inputText","text":"hi"}],"success":true}|})
      && is_ok
           (response dyn {|{"structuredContent":{"a":1},"success":true}|})
      && is_ok
           (response dyn {|{"errorMessage":"boom","success":false}|})
      && is_error (response dyn {|{"success":true}|})
      && is_error
           (response dyn
              {|{"contentItems":[],"structuredContent":null,"success":true}|})
      && is_error
           (response dyn {|{"errorMessage":"boom","success":true}|}) );
    ( "dynamic_result_forged_never_success",
      is_error (response dyn {|{"contentItems":[],"success":"true"}|})
      && is_error
           (response dyn
              {|{"contentItems":[{"type":"inputText"}],"success":true}|})
      && is_error
           (response dyn
              {|{"contentItems":[{"type":"inputFile","text":"x"}],"success":true}|})
      && is_error (response dyn {|{"errorMessage":1,"success":false}|}) );
  ]

(* ---------- McpServerElicitationRequest envelope ---------- *)

let eli = "mcpServer/elicitation/request"

let checks_elicitation =
  [
    ( "elicitation_form_typed_schema",
      is_ok
        (request eli
           {|{"threadId":"t1","turnId":null,"serverName":"srv","environmentId":null,"mode":"form","_meta":null,"message":"fill","requestedSchema":{"type":"object","properties":{"confirmed":{"type":"boolean"}},"required":["confirmed"]}}|})
      && is_error
           (request eli
              {|{"threadId":"t1","serverName":"srv","mode":"form","message":"fill","requestedSchema":null}|})
      && is_error
           (request eli
              {|{"threadId":"t1","serverName":"srv","mode":"form","message":"fill","requestedSchema":{}}|})
      && is_error
           (request eli
              {|{"threadId":"t1","serverName":"srv","mode":"form","message":"fill","requestedSchema":{"type":"object","properties":{"x":{"type":"funky"}}}}|}) );
    ( "elicitation_openai_forms_opaque_schema",
      is_ok
        (request eli
           {|{"threadId":"t1","serverName":"srv","mode":"openai/form","message":"fill","requestedSchema":null}|})
      && is_ok
           (request eli
              {|{"threadId":"t1","serverName":"srv","mode":"openaiForm","message":"fill","requestedSchema":{"anything":1}}|})
      && is_error
           (request eli
              {|{"threadId":"t1","serverName":"srv","mode":"openaiForm","message":"fill"}|}) );
    ( "elicitation_url_mode",
      is_ok
        (request eli
           {|{"threadId":"t1","serverName":"srv","mode":"url","message":"open","url":"https://example.com","elicitationId":"e1"}|})
      && is_error
           (request eli
              {|{"threadId":"t1","serverName":"srv","mode":"url","message":"open","url":"https://example.com"}|})
      && is_error
           (request eli
              {|{"threadId":"t1","serverName":"srv","mode":"url","message":"open","url":1,"elicitationId":"e1"}|}) );
    ( "elicitation_user_verification_and_base_typed",
      is_ok
        (request eli
           {|{"threadId":"t1","serverName":"srv","mode":"openai/userVerification","title":"t","description":"d","challenge":"c"}|})
      && is_error
           (request eli
              {|{"threadId":1,"serverName":"srv","mode":"form","message":"fill","requestedSchema":{"type":"object","properties":{}}}|})
      && is_error
           (request eli
              {|{"threadId":"t1","turnId":1,"serverName":"srv","mode":"form","message":"fill","requestedSchema":{"type":"object","properties":{}}}|})
      && is_error
           (request eli
              {|{"threadId":"t1","serverName":"srv","mode":"openai/userVerification","title":"t","description":"d"}|})
      && is_error
           (request eli
              {|{"threadId":"t1","serverName":"srv","mode":"Form","message":"fill","requestedSchema":{"type":"object","properties":{}}}|}) );
    ( "elicitation_response_action_closed",
      is_ok
        (response eli {|{"action":"accept","content":{"confirmed":true},"_meta":null}|})
      && is_ok (response eli {|{"action":"decline","content":null,"_meta":null}|})
      && is_ok (response eli {|{"action":"cancel"}|})
      && is_error (response eli {|{"action":"approved","content":null}|})
      && is_error (response eli {|{"action":true}|})
      && is_error (response eli {|{"content":null}|})
      && is_error
           (response eli {|{"action":"accept","action":"decline"}|}) );
  ]

(* ---------- legacy ApplyPatch / ExecCommand approval ---------- *)

let checks_legacy =
  [
    ( "apply_patch_params_roundtrip",
      is_ok
        (request "applyPatchApproval"
           {|{"conversationId":"67e55044-10b1-426f-9247-bb680e5fe0c8","callId":"call-1","fileChanges":{},"reason":null,"grantRoot":null}|}) );
    ( "apply_patch_params_typed_fields",
      is_error
        (request "applyPatchApproval"
           {|{"conversationId":1,"callId":"call-1","fileChanges":{}}|})
      && is_error
           (request "applyPatchApproval"
              {|{"conversationId":"67e55044-10b1-426f-9247-bb680e5fe0c8","callId":"call-1","fileChanges":[]}|})
      && is_error
           (request "applyPatchApproval"
              {|{"conversationId":"67e55044-10b1-426f-9247-bb680e5fe0c8","callId":"call-1"}|})
      && is_error
           (request "applyPatchApproval"
              {|{"conversationId":"67e55044-10b1-426f-9247-bb680e5fe0c8","callId":"call-1","fileChanges":{},"grantRoot":1}|}) );
    ( "legacy_review_decision_snake_case",
      is_ok (response "applyPatchApproval" {|{"decision":"approved"}|})
      && is_ok
           (response "applyPatchApproval"
              {|{"decision":"approved_for_session"}|})
      && is_ok
           (response "execCommandApproval"
              {|{"decision":{"denied":{"rejection":"no"}}}|})
      && is_ok (response "execCommandApproval" {|{"decision":"abort"}|})
      && is_ok (response "execCommandApproval" {|{"decision":"timed_out"}|}) );
    ( "legacy_review_decision_forged_never_approved",
      is_error (response "applyPatchApproval" {|{"decision":"accept"}|})
      && is_error
           (response "applyPatchApproval" {|{"decision":"approvedForSession"}|})
      && is_error
           (response "execCommandApproval" {|{"decision":{"denied":{}}}|})
      && is_error
           (response "execCommandApproval"
              {|{"decision":{"denied":{"rejection":1}}}|})
      && is_error
           (response "execCommandApproval"
              {|{"decision":{"approved_execpolicy_amendment":{"proposed_execpolicy_amendment":"ls"}}}|})
      && is_ok
           (response "execCommandApproval"
              {|{"decision":{"approved_execpolicy_amendment":{"proposed_execpolicy_amendment":["ls"]}}}|})
      && is_ok
           (response "execCommandApproval"
              {|{"decision":{"network_policy_amendment":{"network_policy_amendment":{"host":"example.com","action":"deny"}}}}|})
      && is_error
           (response "execCommandApproval"
              {|{"decision":{"network_policy_amendment":{"network_policy_amendment":{"host":"example.com","action":"permit"}}}}|}) );
    ( "exec_command_params_typed_fields",
      is_ok
        (request "execCommandApproval"
           {|{"conversationId":"67e55044-10b1-426f-9247-bb680e5fe0c8","callId":"call-1","approvalId":null,"command":["ls"],"cwd":"/tmp","reason":null,"parsedCmd":[]}|})
      && is_error
           (request "execCommandApproval"
              {|{"conversationId":"67e55044-10b1-426f-9247-bb680e5fe0c8","callId":"call-1","command":"ls","cwd":"/tmp","parsedCmd":[]}|})
      && is_error
           (request "execCommandApproval"
              {|{"conversationId":"67e55044-10b1-426f-9247-bb680e5fe0c8","callId":"call-1","command":["ls",1],"cwd":"/tmp","parsedCmd":[]}|})
      && is_error
           (request "execCommandApproval"
              {|{"conversationId":"67e55044-10b1-426f-9247-bb680e5fe0c8","callId":1,"command":["ls"],"cwd":"/tmp","parsedCmd":[]}|}) );
  ]

(* ---------- envelope-level absent-wire / unknown fields ---------- *)

let checks_envelope =
  [
    ( "server_request_all_methods_known",
      List.for_all
        (fun (method_, params) -> is_ok (request method_ params))
        [
          ( cmd,
            {|{"threadId":"t1","turnId":"u1","itemId":"i1","startedAtMs":1}|} );
          ( fc,
            {|{"threadId":"t1","turnId":"u1","itemId":"i1","startedAtMs":1}|} );
          ( tui,
            {|{"threadId":"t1","turnId":"u1","itemId":"i1","questions":[]}|} );
          ( eli,
            {|{"threadId":"t1","serverName":"srv","mode":"url","message":"m","url":"https://example.com","elicitationId":"e1"}|} );
          ( perm,
            {|{"threadId":"t1","turnId":"u1","itemId":"i1","startedAtMs":1,"cwd":"/repo","permissions":{"network":null,"fileSystem":null}}|} );
          ( dyn,
            {|{"threadId":"t1","turnId":"u1","callId":"c1","namespace":null,"tool":"lookup","arguments":{}}|} );
          ( "account/chatgptAuthTokens/refresh",
            {|{"reason":"unauthorized"}|} );
          ("attestation/generate", {|{}|});
          ( "applyPatchApproval",
            {|{"conversationId":"67e55044-10b1-426f-9247-bb680e5fe0c8","callId":"call-1","fileChanges":{}}|} );
          ( "execCommandApproval",
            {|{"conversationId":"67e55044-10b1-426f-9247-bb680e5fe0c8","callId":"call-1","command":["ls"],"cwd":"/tmp","parsedCmd":[]}|} );
        ] );
    ( "server_request_unknown_method_and_absent_params",
      is_error (request "item/fileChange/approve" {|{}|})
      && is_error
           (C.server_request_of_json
              (parse
                 {|{"method":"item/fileChange/requestApproval","id":1}|}))
      && is_error
           (C.server_request_of_json
              (parse
                 {|{"method":"item/fileChange/requestApproval","id":1,"params":null}|}))
      && is_error
           (C.server_response_of_json
              (parse
                 {|{"method":"item/fileChange/requestApproval","id":1}|})) );
    ( "unknown_fields_ignored_and_duplicates_of_known_rejected",
      is_ok
        (request fc
           {|{"threadId":"t1","turnId":"u1","itemId":"i1","startedAtMs":1,"future":1,"future":2}|})
      && is_ok
           (response fc {|{"decision":"accept","future":1}|})
      && is_error
           (C.server_request_of_json
              (parse
                 {|{"method":"item/fileChange/requestApproval","method":"item/fileChange/requestApproval","id":1,"params":{"threadId":"t1","turnId":"u1","itemId":"i1","startedAtMs":1}}|})) );
  ]

let checks =
  checks_file_change @ checks_command_response @ checks_user_input
  @ checks_permissions @ checks_dynamic @ checks_elicitation
  @ checks_legacy @ checks_envelope

(* Zero upstream cases for these envelope arms: nothing
   transcribed into the 399 denominator, which stays
   unchanged. *)
let transcribed_case_count = 0
let blocked_case_count = 0
let check_count = List.length checks

(* Wiring: the gate re-exports the strict server-request
   envelope decoder so the cluster is reachable on the sub
   path, not only from the selfcheck. *)
let server_request_approval_wire_strict_depth_gate wire =
  C.server_request_of_json wire

let wiring_registry =
  [
    ("server_request_of_json", "main");
    ("server_response_of_json", "main");
    ("make_server_request", "main");
    ("make_server_response", "main");
    ("server_request_approval_wire_strict_depth_gate", "sub");
  ]
