(* Protocol round 75: adversarial negative probes over the
   app-server JSON-RPC envelope wire (app-server-protocol
   protocol/common.rs ClientRequest / ServerRequest /
   ServerResponse / ServerNotification internally tagged
   {method,id,params} / {method,id,response} / {method,params}
   envelopes, rpc.rs RequestId untagged String|Integer(i64)).
   Primary occurrence census is complete; the common-envelope
   codecs (round 13) were only exercised by positive surface
   semantics, so a forged envelope was honoured: duplicate
   method / id / params and duplicate known params fields
   first-spelling-won (serde internally tagged enums error on
   duplicate fields), a required field forged to null was kept
   (threadId null still scoped as a thread request), bool and
   vec fields accepted wrong types, and RequestId accepted
   non-JSON number spellings (0x10, +1, 01, 1_0) that no serde
   i64 decode produces. Each probe is a wire that necessarily
   violates an upstream serde constraint (or a control pinning
   an upstream default / degradation) and asserts interception
   on the main path (client_request_of_json), the tagged
   payload layer (account_of_json, login params), the server
   request / response / notification constructors, plus the
   gate sub-path. Controls pin upstream semantics: no
   deny_unknown_fields on the envelope or params structs
   (unknown and duplicate-unknown fields ignored), Option
   fields absent or null are None, a required-nullable field
   (sectionId, deserialize_with Option) must be present but
   may be null, JsonValue fields (guardian event, elicitation
   requestedSchema) may be null, unit / nullable params accept
   absent or null, string and negative integer request ids are
   valid, and wire roundtrip holds. Registered divergences,
   not probed as upstream-accept: required-field inner types
   beyond null / bool / vec shape are not modelled by the
   field specs for the Object_specs variants, and i64 request
   ids above the OCaml int range error (int storage). The
   former scope-only Pass_object params bodies (round 13) are
   strict since unit-test round 17. ococ overlap registered
   only; nothing reused. *)

module J = Codex_json
module C = Codex_app_server_common_envelope_codecs

(* ---- wiring registry: registration point, caller class ---- *)

type wiring_class =
  | Reached_inside_protocol (* client_request_of_json, constructors *)
  | Gate_connected_round75

let wiring_registry =
  [
    ("client_request_of_json", Reached_inside_protocol);
    ("normalize_specs duplicate/null/bool/vec checks", Reached_inside_protocol);
    ("normalize_tagged duplicate tag check", Reached_inside_protocol);
    ("request_id_of_json strict i64 spelling", Reached_inside_protocol);
    ("make_server_request", Reached_inside_protocol);
    ("make_server_response", Reached_inside_protocol);
    ("make_server_notification", Reached_inside_protocol);
    ("server_request_of_json", Gate_connected_round75);
    ("server_response_of_json", Gate_connected_round75);
    ("server_notification_of_json", Gate_connected_round75);
    ("app_server_envelope_gate", Gate_connected_round75);
  ]

(* Gate sub-path: an app-server envelope off the wire is only
   honoured when it parses strictly end to end. *)
let app_server_envelope_gate json = C.client_request_of_json json

(* ---- fixtures: fully valid wires, mutated one field ---- *)

let obj fields = J.Object fields
let str s = J.String s
let num i = J.Number (string_of_int i)

let is_error result =
  match result with Error _ -> true | Ok _ -> false | exception _ -> false

let is_ok result =
  match result with Ok _ -> true | Error _ -> false | exception _ -> false

let set_field fields key value =
  List.map (fun (k, v) -> if k = key then (k, value) else (k, v)) fields

let without fields key = List.filter (fun (k, _) -> k <> key) fields
let dup fields key value = fields @ [ (key, value) ]

let archive_params = [ ("threadId", str "thread-1") ]

let archive_fields =
  [
    ("method", str "thread/archive");
    ("id", num 1);
    ("params", obj archive_params);
  ]

let client_info_fields = [ ("name", str "occx"); ("version", str "1") ]

let initialize_params =
  [
    ("clientInfo", obj client_info_fields);
    ("capabilities", obj [ ("experimentalApi", J.Bool true) ]);
  ]

let initialize_fields =
  [
    ("method", str "initialize");
    ("id", num 2);
    ("params", obj initialize_params);
  ]

let login_params = [ ("type", str "apiKey"); ("apiKey", str "k") ]

let login_fields =
  [
    ("method", str "account/login/start");
    ("id", num 3);
    ("params", obj login_params);
  ]

let envelope method_ id params =
  obj [ ("method", str method_); ("id", id); ("params", params) ]

let client fields = C.client_request_of_json (obj fields)

let checks =
  [
    ( "duplicate_method_rejected",
      is_ok (client archive_fields)
      && is_error (client (dup archive_fields "method" (str "thread/archive")))
      && is_error (client (dup archive_fields "method" (str "initialize"))) );
    ( "duplicate_id_rejected",
      is_error (client (dup archive_fields "id" (num 1)))
      && is_error (client (dup archive_fields "id" (str "other"))) );
    ( "duplicate_params_rejected",
      is_error (client (dup archive_fields "params" (obj archive_params)))
      && is_error
           (client (dup archive_fields "params" (obj [ ("threadId", str "t2") ]))) );
    ( "duplicate_params_field_rejected",
      is_error
        (client
           (set_field archive_fields "params"
              (obj (dup archive_params "threadId" (str "thread-2")))))
      && is_error
           (client
              (set_field initialize_fields "params"
                 (obj (dup initialize_params "clientInfo" (obj client_info_fields))))) );
    ( "duplicate_nested_field_rejected",
      is_error
        (client
           (set_field initialize_fields "params"
              (obj
                 (set_field initialize_params "clientInfo"
                    (obj (dup client_info_fields "name" (str "forged")))))))
      && is_error
           (client
              (set_field initialize_fields "params"
                 (obj
                    (set_field initialize_params "capabilities"
                       (obj
                          [
                            ("experimentalApi", J.Bool true);
                            ("experimentalApi", J.Bool false);
                          ]))))) );
    ( "duplicate_tagged_field_rejected",
      is_ok (client login_fields)
      && is_error
           (client
              (set_field login_fields "params"
                 (obj (dup login_params "type" (str "chatgpt")))))
      && is_error
           (client
              (set_field login_fields "params"
                 (obj (dup login_params "apiKey" (str "forged")))))
      && is_error
           (C.account_of_json
              (obj
                 [
                   ("type", str "chatgpt");
                   ("type", str "apiKey");
                   ("planType", str "plus");
                 ])) );
    ( "required_null_rejected_value_control",
      is_error
        (client
           (set_field archive_fields "params"
              (obj (set_field archive_params "threadId" J.Null))))
      && is_error
           (client
              (envelope "getConversationSummary" (num 4)
                 (obj [ ("rolloutPath", J.Null) ]) |> fun j ->
               match j with J.Object f -> f | _ -> []))
      (* JsonValue required fields may legitimately be null. *)
      && is_ok
           (C.client_request_of_json
              (envelope "thread/approveGuardianDeniedAction" (num 5)
                 (obj [ ("threadId", str "thread-1"); ("event", J.Null) ]))) );
    ( "required_null_nested_and_tagged_rejected",
      is_error
        (client
           (set_field initialize_fields "params"
              (obj
                 (set_field initialize_params "clientInfo"
                    (obj (set_field client_info_fields "name" J.Null))))))
      && is_error
           (client
              (set_field login_fields "params"
                 (obj (set_field login_params "apiKey" J.Null))))
      && is_error
           (C.account_of_json
              (obj [ ("type", str "chatgpt"); ("planType", J.Null) ])) );
    ( "bool_wrong_type_rejected",
      is_error
        (client
           (set_field initialize_fields "params"
              (obj
                 (set_field initialize_params "capabilities"
                    (obj [ ("experimentalApi", str "yes") ])))))
      && is_error
           (C.client_request_of_json
              (envelope "account/read" (num 6)
                 (obj [ ("refreshToken", num 1) ])))
      && is_error
           (C.client_request_of_json
              (envelope "config/read" (num 7)
                 (obj [ ("includeLayers", J.Null) ])))
      && is_ok
           (C.client_request_of_json
              (envelope "account/read" (num 6)
                 (obj [ ("refreshToken", J.Bool true) ]))) );
    ( "vec_wrong_type_rejected",
      is_error
        (C.client_request_of_json
           (envelope "skills/list" (num 8) (obj [ ("cwds", str "/tmp") ])))
      && is_error
           (C.client_request_of_json
              (envelope "skills/list" (num 8) (obj [ ("cwds", J.Null) ])))
      && is_ok
           (C.client_request_of_json
              (envelope "skills/list" (num 8)
                 (obj [ ("cwds", J.Array [ str "/tmp" ]) ])))
      && is_ok
           (C.client_request_of_json
              (envelope "skills/list" (num 8) (obj [ ("cwds", J.Array []) ]))) );
    ( "request_id_forged_number_spelling_rejected",
      List.for_all
        (fun spelling ->
          is_error
            (client (set_field archive_fields "id" (J.Number spelling))))
        [ "0x10"; "+1"; "01"; "1_0"; " 1"; "1 " ] );
    ( "request_id_wrong_type_rejected",
      List.for_all
        (fun id -> is_error (client (set_field archive_fields "id" id)))
        [
          J.Null;
          J.Bool true;
          J.Array [ num 1 ];
          obj [ ("id", num 1) ];
          J.Number "1.5";
          J.Number "1e3";
        ] );
    ( "method_forged_rejected",
      is_error (client (without archive_fields "method"))
      && is_error (client (set_field archive_fields "method" (num 1)))
      && is_error (client (set_field archive_fields "method" (str "")))
      && is_error
           (client (set_field archive_fields "method" (str "Thread/Archive")))
      && is_error
           (client (set_field archive_fields "method" (str "thread/archive ")))
      && is_error (C.client_request_of_json (J.Array []))
      && is_error (C.client_request_of_json J.Null) );
    ( "missing_id_or_params_rejected",
      is_error (client (without archive_fields "id"))
      && is_error (client (without archive_fields "params"))
      && is_error (client (set_field archive_fields "params" J.Null))
      && is_error
           (client (set_field archive_fields "params" (J.Array [])))
      && is_error (client (set_field archive_fields "params" (str "x")))
      && is_error
           (client
              (set_field archive_fields "params" (obj (without archive_params "threadId")))) );
    ( "unit_params_forged_rejected_control",
      is_ok
        (C.client_request_of_json
           (obj [ ("method", str "memory/reset"); ("id", num 9) ]))
      && is_ok
           (C.client_request_of_json
              (envelope "memory/reset" (num 9) J.Null))
      && is_error
           (C.client_request_of_json
              (envelope "memory/reset" (num 9) (obj [])))
      && is_error
           (C.client_request_of_json
              (envelope "memory/reset" (num 9) (str "x"))) );
    ( "nullable_params_control_and_forged",
      is_ok
        (C.client_request_of_json
           (obj [ ("method", str "account/rateLimits/read"); ("id", num 10) ]))
      && is_ok
           (C.client_request_of_json
              (envelope "account/rateLimits/read" (num 10) J.Null))
      && is_ok
           (C.client_request_of_json
              (envelope "account/rateLimits/read" (num 10)
                 (obj [ ("threadId", J.Null) ])))
      && is_error
           (C.client_request_of_json
              (envelope "account/rateLimits/read" (num 10) (J.Array [])))
      && is_error
           (C.client_request_of_json
              (envelope "account/rateLimits/read" (num 10)
                 (obj [ ("supportsLunaReserve", str "yes") ]))) );
    ( "tagged_login_forged_rejected",
      is_error
        (client
           (set_field login_fields "params"
              (obj (set_field login_params "type" (str "api_key")))))
      && is_error
           (client
              (set_field login_fields "params"
                 (obj (without login_params "type"))))
      && is_error
           (client
              (set_field login_fields "params"
                 (obj (set_field login_params "type" (num 1)))))
      && is_error
           (client
              (set_field login_fields "params"
                 (obj (without login_params "apiKey"))))
      && is_error
           (client
              (set_field login_fields "params"
                 (obj
                    [
                      ("type", str "chatgptAuthTokens");
                      ("accessToken", str "t");
                    ]))) );
    ( "account_tagged_forged_rejected",
      is_ok
        (C.account_of_json
           (obj [ ("type", str "chatgpt"); ("planType", str "plus") ]))
      && is_error (C.account_of_json (obj [ ("type", str "chat_gpt") ]))
      && is_error (C.account_of_json (obj [ ("planType", str "plus") ]))
      && is_error (C.account_of_json (obj [ ("type", str "chatgpt") ]))
      && is_error (C.account_of_json J.Null) );
    ( "server_request_params_forged_rejected",
      let params =
        [
          ("conversationId", str "67e55044-10b1-426f-9247-bb680e5fe0c8");
          ("callId", str "call-1");
          ("command", J.Array [ str "ls" ]);
          ("cwd", str "/tmp");
          ("parsedCmd", J.Array []);
        ]
      in
      is_ok
        (C.make_server_request "ExecCommandApproval" (C.Integer_id 1)
           (Some (obj params)))
      && is_error
           (C.make_server_request "ExecCommandApproval" (C.Integer_id 1)
              (Some (obj (without params "callId"))))
      && is_error
           (C.make_server_request "ExecCommandApproval" (C.Integer_id 1)
              (Some (obj (set_field params "callId" J.Null))))
      && is_error
           (C.make_server_request "ExecCommandApproval" (C.Integer_id 1)
              (Some (obj (dup params "callId" (str "call-2")))))
      && is_error
           (C.make_server_request "ExecCommandApproval" (C.Integer_id 1) None) );
    ( "server_response_decision_forged_rejected",
      is_ok
        (C.make_server_response "CommandExecutionRequestApproval"
           (C.Integer_id 1) (obj [ ("decision", str "accept") ]))
      && is_error
           (C.make_server_response "CommandExecutionRequestApproval"
              (C.Integer_id 1) (obj []))
      && is_error
           (C.make_server_response "CommandExecutionRequestApproval"
              (C.Integer_id 1) (obj [ ("decision", J.Null) ]))
      && is_error
           (C.make_server_response "CommandExecutionRequestApproval"
              (C.Integer_id 1)
              (obj [ ("decision", str "accept"); ("decision", str "decline") ])) );
    ( "notification_params_forged_rejected",
      let params =
        [ ("threadId", str "thread-1"); ("status", obj [ ("type", str "idle") ]) ]
      in
      is_ok (C.make_server_notification "ThreadStatusChanged" (obj params))
      && is_error
           (C.make_server_notification "ThreadStatusChanged"
              (obj (without params "status")))
      && is_error
           (C.make_server_notification "ThreadStatusChanged"
              (obj (set_field params "status" J.Null)))
      && is_error
           (C.make_server_notification "ThreadStatusChanged"
              (obj (dup params "threadId" (str "thread-2")))) );
    ( "elicitation_flatten_forged_rejected",
      let params =
        [
          ("threadId", str "thread-1");
          ("serverName", str "srv");
          ("mode", str "form");
          ("message", str "fill");
          ( "requestedSchema",
            obj
              [ ("type", str "object"); ("properties", obj []) ] );
        ]
      in
      is_ok
        (C.make_server_request "McpServerElicitationRequest" (C.Integer_id 1)
           (Some (obj params)))
      (* Form requestedSchema is the typed McpElicitationSchema:
         null is an error (round 16 corrected this pin, which
         encoded the old opaque-Value deviation; openai/form
         keeps it an opaque Value). *)
      && is_error
           (C.make_server_request "McpServerElicitationRequest" (C.Integer_id 1)
              (Some (obj (set_field params "requestedSchema" J.Null))))
      && is_error
           (C.make_server_request "McpServerElicitationRequest" (C.Integer_id 1)
              (Some (obj (set_field params "mode" (str "Form")))))
      && is_error
           (C.make_server_request "McpServerElicitationRequest" (C.Integer_id 1)
              (Some (obj (without params "message"))))
      && is_error
           (C.make_server_request "McpServerElicitationRequest" (C.Integer_id 1)
              (Some (obj (dup params "mode" (str "form")))))
      && is_error
           (C.make_server_request "McpServerElicitationRequest" (C.Integer_id 1)
              (Some (obj (set_field params "message" J.Null)))) );
    ( "unknown_fields_ignored_control",
      is_ok (client (archive_fields @ [ ("future", num 1); ("future", num 2) ]))
      && is_ok
           (client
              (set_field archive_fields "params"
                 (obj (archive_params @ [ ("future", num 1); ("future", num 2) ]))))
      && is_ok
           (C.account_of_json
              (obj
                 [
                   ("type", str "chatgpt");
                   ("planType", str "plus");
                   ("future", num 1);
                 ])) );
    ( "option_absent_null_control",
      is_ok
        (client
           (set_field initialize_fields "params"
              (obj [ ("clientInfo", obj client_info_fields) ])))
      && is_ok
           (client
              (set_field initialize_fields "params"
                 (obj
                    [
                      ( "clientInfo",
                        obj (client_info_fields @ [ ("title", J.Null) ]) );
                    ])))
      (* sectionId is required-nullable: present-null ok, absent not. *)
      && is_ok
           (C.client_request_of_json
              (envelope "thread/section/move" (num 11)
                 (obj [ ("threadId", str "thread-1"); ("sectionId", J.Null) ])))
      && is_error
           (C.client_request_of_json
              (envelope "thread/section/move" (num 11)
                 (obj [ ("threadId", str "thread-1") ]))) );
    ( "id_forms_and_wire_roundtrip_control",
      is_ok (client (set_field archive_fields "id" (str "req-1")))
      && is_ok (client (set_field archive_fields "id" (num (-5))))
      && is_ok (client (set_field archive_fields "id" (num 0)))
      && (match client (set_field archive_fields "id" (str "req-1")) with
          | Ok request -> (
              match
                C.client_request_of_json (C.client_request_to_json request)
              with
              | Ok again ->
                  C.client_request_id again = C.String_id "req-1"
                  && C.client_request_method_name again = "thread/archive"
              | Error _ -> false)
          | Error _ -> false) );
    ( "wiring_registry_and_gate",
      List.length wiring_registry = 11
      && is_error
           (app_server_envelope_gate
              (obj (dup archive_fields "method" (str "initialize"))))
      && is_ok (app_server_envelope_gate (obj archive_fields))
      && is_error
           (app_server_envelope_gate
              (obj
                 (set_field archive_fields "params"
                    (obj (set_field archive_params "threadId" J.Null)))))
      (* Server envelope decoders added this round: forged
         duplicate method / missing decision / unknown
         notification method are intercepted, valid wires pass. *)
      && is_ok
           (C.server_request_of_json
              (envelope "execCommandApproval" (num 1)
                 (obj
                    [
                      ("conversationId", str "67e55044-10b1-426f-9247-bb680e5fe0c8");
                      ("callId", str "call-1");
                      ("command", J.Array [ str "ls" ]);
                      ("cwd", str "/tmp");
                      ("parsedCmd", J.Array []);
                    ])))
      && is_error
           (C.server_request_of_json
              (obj
                 (dup
                    [
                      ("method", str "execCommandApproval");
                      ("id", num 1);
                      ("params", obj []);
                    ]
                    "method" (str "execCommandApproval"))))
      && is_ok
           (C.server_response_of_json
              (obj
                 [
                   ("method", str "item/commandExecution/requestApproval");
                   ("id", num 1);
                   ("response", obj [ ("decision", str "accept") ]);
                 ]))
      && is_error
           (C.server_response_of_json
              (obj
                 [
                   ("method", str "item/commandExecution/requestApproval");
                   ("id", num 1);
                   ("response", obj []);
                 ]))
      && is_ok
           (C.server_notification_of_json
              (obj
                [
                  ("method", str "thread/status/changed");
                  ( "params",
                    obj
                      [
                        ("threadId", str "thread-1");
                        ("status", obj [ ("type", str "idle") ]);
                      ] );
                ]))
      && is_error
           (C.server_notification_of_json
              (obj [ ("method", str "thread/status/changed") ]))
      && is_error
           (C.server_notification_of_json
              (obj
                 [
                   ("method", str "thread/status/Changed");
                   ("params", obj []);
                 ])) );
  ]

let check_count = List.length checks
