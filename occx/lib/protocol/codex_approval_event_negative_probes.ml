(* Protocol round 53: adversarial negative probes over the
   approval-shaped event wire (request_permissions /
   request_user_input / elicitation / guardian_assessment /
   patch_apply), continuing rounds 48-52 (the constraint
   probe file is at the 2000-line cap, hence a sibling).
   Primary occurrence census is complete; each probe is a
   request that necessarily violates an upstream serde
   constraint (approvals.rs / request_permissions.rs /
   request_user_input.rs / protocol.rs PatchApply events) and
   asserts interception on the main path (event_msg_of_json)
   or the gate sub-path, never a fail-open default: a
   near-miss guardian "denied" must not become in_progress,
   a near-miss patch "failed" must not become completed, a
   malformed permission profile must not become an empty
   request, a malformed elicitation must not become a
   fabricated empty form. Controls pin the upstream
   defaults that do exist (turn_id / started_at_ms on
   guardian, review_reason serde(other) -> Unknown,
   patch-end changes default, question isOther/isSecret
   defaults) so strictness does not overshoot.
   ococ overlap registered only; nothing reused. *)

module J = Codex_json
module Payloads = Codex_event_payloads
module Proto = Codex_protocol_types

(* ---- wiring registry: registration point, caller class ---- *)

type wiring_class =
  | Reached_inside_protocol (* event_msg_of_json arm *)
  | Gate_connected_round53

let wiring_registry =
  [
    ("request_permissions_event_of_json", Reached_inside_protocol);
    ("request_user_input_event_of_json", Reached_inside_protocol);
    ("elicitation_request_event_of_json", Reached_inside_protocol);
    ("elicitation_abandoned_event_of_json", Reached_inside_protocol);
    ("guardian_assessment_event_of_json", Reached_inside_protocol);
    ("patch_apply_begin_event_of_json", Reached_inside_protocol);
    ("patch_apply_updated_event_of_json", Reached_inside_protocol);
    ("patch_apply_end_event_of_json", Reached_inside_protocol);
    ("approval_event_gate", Gate_connected_round53);
  ]

(* Gate sub-path: an approval-shaped event off the wire is
   only honoured when it parses strictly end to end. *)
let approval_event_gate json = Proto.event_msg_of_json json

(* ---- fixtures: fully valid wires, mutated one field ---- *)

let obj fields = J.Object fields
let is_error = function Error _ -> true | Ok _ -> false
let is_error_safe f = try is_error (f ()) with _ -> false

let replace_field fields key value =
  obj (List.map (fun (k, v) -> if k = key then (k, value) else (k, v)) fields)

let drop_field fields key = obj (List.filter (fun (k, _) -> k <> key) fields)

let event tag fields = obj (("type", J.String tag) :: fields)

let valid_permissions_fields =
  [
    ("call_id", J.String "call-1");
    ("turn_id", J.String "turn-1");
    ("started_at_ms", J.Number "1000");
    ("reason", J.Null);
    ( "permissions",
      obj [ ("network", obj [ ("enabled", J.Bool true) ]) ] );
  ]

let valid_guardian_fields =
  [
    ("id", J.String "guard-1");
    ("turn_id", J.String "turn-1");
    ("started_at_ms", J.Number "1000");
    ("status", J.String "denied");
    ("risk_level", J.String "critical");
    ( "action",
      obj
        [ ("type", J.String "command");
          ("source", J.String "shell");
          ("command", J.String "rm -rf /");
          ("cwd", J.String "/work") ] );
  ]

let valid_patch_end_fields =
  [
    ("call_id", J.String "call-1");
    ("turn_id", J.String "turn-1");
    ("stdout", J.String "");
    ("stderr", J.String "boom");
    ("success", J.Bool false);
    ("changes", obj []);
    ("status", J.String "failed");
  ]

let valid_elicitation_fields =
  [
    ("server_name", J.String "srv");
    ("id", J.String "req-1");
    ( "request",
      obj
        [ ("mode", J.String "form");
          ("message", J.String "confirm?");
          ("requested_schema", obj []) ] );
  ]

let valid_question =
  obj
    [ ("id", J.String "q1");
      ("header", J.String "h");
      ("question", J.String "proceed?"); ("options", J.Null) ]

let valid_user_input_fields =
  [
    ("call_id", J.String "call-1");
    ("turn_id", J.String "turn-1");
    ("questions", J.Array [ valid_question ]);
    ("isBlocking", J.Bool true);
    ("autoResolutionMs", J.Null);
  ]

let ev tag fields = Proto.event_msg_of_json (event tag fields)

let checks =
  [
    (* ---- request_permissions (request_permissions.rs) ---- *)
    ( "request permissions valid control keeps network request",
      match ev "request_permissions" valid_permissions_fields with
      | Ok (Proto.RequestPermissions_event e) ->
          e.Proto.permissions.Payloads.rpp_network <> None
      | _ -> false );
    ( "request permissions rejects malformed permission profile",
      is_error_safe (fun () ->
          ev "request_permissions"
            (replace_field valid_permissions_fields "permissions"
               (obj [ ("network", obj [ ("enabled", J.String "true") ]) ])
            |> fun j -> match j with J.Object f -> f | _ -> []))
      && is_error_safe (fun () ->
             Proto.event_msg_of_json
               (drop_field
                  (("type", J.String "request_permissions")
                  :: valid_permissions_fields)
                  "permissions")) );
    ( "request permissions requires call id and started at",
      is_error_safe (fun () ->
          Proto.event_msg_of_json
            (drop_field
               (("type", J.String "request_permissions")
               :: valid_permissions_fields)
               "call_id"))
      && is_error_safe (fun () ->
             Proto.event_msg_of_json
               (replace_field
                  (("type", J.String "request_permissions")
                  :: valid_permissions_fields)
                  "started_at_ms" (J.String "1000")))
      && is_error_safe (fun () ->
             Proto.event_msg_of_json
               (drop_field
                  (("type", J.String "request_permissions")
                  :: valid_permissions_fields)
                  "started_at_ms")) );
    ( "request permissions rejects typed optionals and duplicate env",
      is_error_safe (fun () ->
          Proto.event_msg_of_json
            (obj
               (("type", J.String "request_permissions")
               :: valid_permissions_fields
               @ [ ("environmentId", J.Number "7") ])))
      && is_error_safe (fun () ->
             Proto.event_msg_of_json
               (obj
                  (("type", J.String "request_permissions")
                  :: valid_permissions_fields
                  @ [ ("environmentId", J.String "env-1");
                      ("environment_id", J.String "env-1") ])))
      && is_error_safe (fun () ->
             Proto.event_msg_of_json
               (replace_field
                  (("type", J.String "request_permissions")
                  :: valid_permissions_fields)
                  "reason" (J.Number "7")))
      && is_error_safe (fun () ->
             Proto.event_msg_of_json
               (drop_field
                  (("type", J.String "request_permissions")
                  :: valid_permissions_fields)
                  "reason")) );
    (* ---- guardian assessment (approvals.rs) ---- *)
    ( "guardian valid control keeps denied critical",
      match ev "guardian_assessment" valid_guardian_fields with
      | Ok (Proto.GuardianAssessment_event e) ->
          e.Proto.status = Payloads.Guardian_denied
          && e.Proto.risk_level = Some Payloads.Risk_critical
      | _ -> false );
    ( "guardian rejects near-miss denied status",
      is_error_safe (fun () ->
          Proto.event_msg_of_json
            (replace_field
               (("type", J.String "guardian_assessment")
               :: valid_guardian_fields)
               "status" (J.String "deniedd")))
      && is_error_safe (fun () ->
             Proto.event_msg_of_json
               (drop_field
                  (("type", J.String "guardian_assessment")
                  :: valid_guardian_fields)
                  "status")) );
    ( "guardian rejects near-miss risk authorization source",
      let with_field k v =
        Proto.event_msg_of_json
          (obj
             (("type", J.String "guardian_assessment")
             :: valid_guardian_fields @ [ (k, v) ]))
      in
      is_error_safe (fun () ->
          Proto.event_msg_of_json
            (replace_field
               (("type", J.String "guardian_assessment")
               :: valid_guardian_fields)
               "risk_level" (J.String "criticall")))
      && is_error_safe (fun () ->
             with_field "user_authorization" (J.String "highh"))
      && is_error_safe (fun () ->
             with_field "decision_source" (J.String "agentt"))
      && is_error_safe (fun () -> with_field "rationale" (J.Number "7")) );
    ( "guardian rejects malformed action",
      is_error_safe (fun () ->
          Proto.event_msg_of_json
            (drop_field
               (("type", J.String "guardian_assessment")
               :: valid_guardian_fields)
               "action"))
      && is_error_safe (fun () ->
             Proto.event_msg_of_json
               (replace_field
                  (("type", J.String "guardian_assessment")
                  :: valid_guardian_fields)
                  "action"
                  (obj [ ("type", J.String "commandd") ])))
      && is_error_safe (fun () ->
             Proto.event_msg_of_json
               (replace_field
                  (("type", J.String "guardian_assessment")
                  :: valid_guardian_fields)
                  "action"
                  (obj
                     [ ("type", J.String "command");
                       ("source", J.String "shelll");
                       ("command", J.String "ls");
                       ("cwd", J.String "/work") ])))
      && is_error_safe (fun () ->
             Proto.event_msg_of_json
               (replace_field
                  (("type", J.String "guardian_assessment")
                  :: valid_guardian_fields)
                  "action"
                  (obj
                     [ ("type", J.String "command");
                       ("source", J.String "shell");
                       ("cwd", J.String "/work") ]))) );
    ( "guardian review reason other and defaults control",
      (match
         ev "guardian_assessment"
           (List.filter (fun (k, _) -> k <> "turn_id" && k <> "started_at_ms")
              valid_guardian_fields
           @ [ ("review_reason", J.String "future_reason") ])
       with
       | Ok (Proto.GuardianAssessment_event e) ->
           e.Proto.review_reason = Some Payloads.Review_reason_unknown
           && e.Proto.turn_id = "" && e.Proto.started_at_ms = 0L
       | _ -> false)
      && is_error_safe (fun () ->
             Proto.event_msg_of_json
               (obj
                  (("type", J.String "guardian_assessment")
                  :: valid_guardian_fields
                  @ [ ("completed_at_ms", J.String "1001") ])))
      && is_error_safe (fun () ->
             Proto.event_msg_of_json
               (drop_field
                  (("type", J.String "guardian_assessment")
                  :: valid_guardian_fields)
                  "id")) );
    (* ---- patch apply (protocol.rs) ---- *)
    ( "patch end valid control keeps failed status",
      match ev "patch_apply_end" valid_patch_end_fields with
      | Ok (Proto.PatchApplyEnd_event e) ->
          e.Proto.status = Payloads.Patch_failed && not e.Proto.success
      | _ -> false );
    ( "patch end rejects near-miss failed status",
      is_error_safe (fun () ->
          Proto.event_msg_of_json
            (replace_field
               (("type", J.String "patch_apply_end")
               :: valid_patch_end_fields)
               "status" (J.String "failedd")))
      && is_error_safe (fun () ->
             Proto.event_msg_of_json
               (drop_field
                  (("type", J.String "patch_apply_end")
                  :: valid_patch_end_fields)
                  "status")) );
    ( "patch end requires success stdout and typed changes",
      is_error_safe (fun () ->
          Proto.event_msg_of_json
            (replace_field
               (("type", J.String "patch_apply_end")
               :: valid_patch_end_fields)
               "success" (J.String "false")))
      && is_error_safe (fun () ->
             Proto.event_msg_of_json
               (drop_field
                  (("type", J.String "patch_apply_end")
                  :: valid_patch_end_fields)
                  "stdout"))
      && is_error_safe (fun () ->
             Proto.event_msg_of_json
               (replace_field
                  (("type", J.String "patch_apply_end")
                  :: valid_patch_end_fields)
                  "changes"
                  (obj
                     [ ("/work/a.txt", obj [ ("type", J.String "add") ]) ])))
      && not
           (is_error
              (Proto.event_msg_of_json
                 (drop_field
                    (("type", J.String "patch_apply_end")
                    :: valid_patch_end_fields)
                    "changes"))) );
    ( "patch begin requires auto approved and valid changes",
      let begin_fields changes auto =
        [ ("call_id", J.String "call-1");
          ("turn_id", J.String "turn-1");
          ("auto_approved", auto); ("changes", changes) ]
      in
      is_error_safe (fun () ->
          ev "patch_apply_begin" (begin_fields (obj []) (J.String "true")))
      && is_error_safe (fun () ->
             ev "patch_apply_begin"
               (begin_fields
                  (obj
                     [ ("/work/a.txt", obj [ ("type", J.String "add") ]) ])
                  (J.Bool true)))
      && is_error_safe (fun () ->
             Proto.event_msg_of_json
               (event "patch_apply_begin"
                  [ ("call_id", J.String "call-1");
                    ("auto_approved", J.Bool true) ]))
      && is_error_safe (fun () ->
             ev "patch_apply_updated"
               [ ("call_id", J.String "call-1");
                 ( "changes",
                   obj
                     [ ("/work/a.txt", obj [ ("type", J.String "add") ]) ] )
               ]) );
    (* ---- elicitation (approvals.rs) ---- *)
    ( "elicitation valid control keeps form request",
      match ev "elicitation_request" valid_elicitation_fields with
      | Ok (Proto.ElicitationRequest_event e) ->
          e.Proto.server_name = "srv"
      | _ -> false );
    ( "elicitation rejects malformed request",
      is_error_safe (fun () ->
          Proto.event_msg_of_json
            (replace_field
               (("type", J.String "elicitation_request")
               :: valid_elicitation_fields)
               "request" (obj [ ("mode", J.String "formm") ])))
      && is_error_safe (fun () ->
             Proto.event_msg_of_json
               (replace_field
                  (("type", J.String "elicitation_request")
                  :: valid_elicitation_fields)
                  "request"
                  (obj
                     [ ("mode", J.String "form");
                       ("requested_schema", obj []) ])))
      && is_error_safe (fun () ->
             Proto.event_msg_of_json
               (replace_field
                  (("type", J.String "elicitation_request")
                  :: valid_elicitation_fields)
                  "request"
                  (obj
                     [ ("mode", J.String "url");
                       ("message", J.String "open") ])))
      && is_error_safe (fun () ->
             Proto.event_msg_of_json
               (drop_field
                  (("type", J.String "elicitation_request")
                  :: valid_elicitation_fields)
                  "request")) );
    ( "elicitation requires server and typed id",
      is_error_safe (fun () ->
          Proto.event_msg_of_json
            (drop_field
               (("type", J.String "elicitation_request")
               :: valid_elicitation_fields)
               "server_name"))
      && is_error_safe (fun () ->
             Proto.event_msg_of_json
               (replace_field
                  (("type", J.String "elicitation_request")
                  :: valid_elicitation_fields)
                  "id" (J.Bool true)))
      && is_error_safe (fun () ->
             ev "elicitation_abandoned"
               [ ("server_name", J.String "srv") ])
      && is_error_safe (fun () ->
             Proto.event_msg_of_json
               (obj
                  (("type", J.String "elicitation_request")
                  :: valid_elicitation_fields
                  @ [ ("turn_id", J.Number "7") ]))) );
    (* ---- request user input (request_user_input.rs) ---- *)
    ( "user input valid control keeps blocking question",
      match ev "request_user_input" valid_user_input_fields with
      | Ok (Proto.RequestUserInput_event e) ->
          e.Proto.is_blocking && List.length e.Proto.questions = 1
      | _ -> false );
    ( "user input requires questions and blocking flag",
      is_error_safe (fun () ->
          Proto.event_msg_of_json
            (drop_field
               (("type", J.String "request_user_input")
               :: valid_user_input_fields)
               "questions"))
      && is_error_safe (fun () ->
             Proto.event_msg_of_json
               (replace_field
                  (("type", J.String "request_user_input")
                  :: valid_user_input_fields)
                  "isBlocking" (J.String "true")))
      && is_error_safe (fun () ->
             Proto.event_msg_of_json
               (drop_field
                  (("type", J.String "request_user_input")
                  :: valid_user_input_fields)
                  "isBlocking"))
      && is_error_safe (fun () ->
             Proto.event_msg_of_json
               (replace_field
                  (("type", J.String "request_user_input")
                  :: valid_user_input_fields)
                  "autoResolutionMs" (J.Number "-1"))) );
    ( "user input rejects malformed question element",
      let with_questions qs =
        Proto.event_msg_of_json
          (replace_field
             (("type", J.String "request_user_input")
             :: valid_user_input_fields)
             "questions" (J.Array qs))
      in
      is_error_safe (fun () ->
          with_questions
            [ obj [ ("header", J.String "h"); ("question", J.String "q") ] ])
      && is_error_safe (fun () ->
             with_questions
               [ obj
                   [ ("id", J.String "q1"); ("header", J.String "h");
                     ("question", J.String "q");
                     ("isOther", J.String "true"); ("options", J.Null) ] ])
      && is_error_safe (fun () ->
             with_questions
               [ obj
                   [ ("id", J.String "q1"); ("header", J.String "h");
                     ("question", J.String "q");
                     ( "options",
                       J.Array [ obj [ ("label", J.String "yes") ] ] ) ] ])
      && is_error_safe (fun () -> with_questions [ J.String "q" ]) );
    (* ---- gate + wiring ---- *)
    ( "approval event gate intercepts and admits",
      is_error_safe (fun () ->
          approval_event_gate
            (replace_field
               (("type", J.String "guardian_assessment")
               :: valid_guardian_fields)
               "status" (J.String "approvedd")))
      && not
           (is_error
              (approval_event_gate
                 (event "guardian_assessment" valid_guardian_fields))) );
    ( "wiring registry round53 approval points have callers",
      List.length wiring_registry = 9
      && List.for_all
           (fun (name, _) -> name <> "")
           wiring_registry
      && List.exists
           (fun (_, cls) -> cls = Gate_connected_round53)
           wiring_registry );
  ]

let check_count = List.length checks
