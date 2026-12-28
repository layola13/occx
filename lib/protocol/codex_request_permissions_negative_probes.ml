(* Protocol round 69: adversarial negative probes over the
   request-permissions args / response / profile wire
   (protocol/src/request_permissions.rs PermissionGrantScope /
   RequestPermissionProfile / RequestPermissionsArgs /
   RequestPermissionsResponse, over models.rs NetworkPermissions /
   FileSystemPermissions). Primary occurrence census is
   complete; round 53 already closed the request_permissions
   event envelope, round 49 the additional-profile interior.
   This round covers what those left: the tool-args a model
   emits and the grant response a client replies with, whose
   decoders were fail-open (a bogus or wrong-typed scope
   silently degraded to a turn grant, a wrong-typed
   strict_auto_review cleared to false, wrong-typed
   environment_id / reason were cleared to None, duplicate
   known fields let the first spelling win) and the
   RequestPermissionProfile deny_unknown_fields boundary,
   which delegated to the non-denying AdditionalPermissionProfile
   decoder so a forged extra field (or the app-server camelCase
   fileSystem spelling) was silently ignored. Each probe is a
   wire that necessarily violates an upstream serde constraint
   and asserts interception on the main path
   (Payloads.request_permissions_args_of_json,
   Payloads.request_permissions_response_of_json,
   Payloads.request_permission_profile_of_json,
   Proto.event_msg_of_json) or the gate sub-path, never a
   fail-open default. Controls pin upstream semantics:
   Args / Response / NetworkPermissions carry no
   deny_unknown_fields (unknown extra and duplicate unknown
   fields are ignored) while the profile does; Option fields
   (environment_id, reason, network, file_system, enabled)
   accept absent or null -- reason is skip_serializing_if
   none with no default upstream, so a missing reason must
   parse for the wire to round-trip, which also corrects the
   round-53 event layer that required reason present; scope
   defaults to turn and strict_auto_review to false only when
   absent; the environment_id / environmentId alias pair is a
   duplicate-field error in either combination; the
   file_system untagged canonical / legacy arms reject mixed
   spellings. ococ overlap registered only; nothing reused. *)

module J = Codex_json
module Proto = Codex_protocol_types
module Payloads = Codex_event_payloads
module Models = Codex_models

(* ---- wiring registry: registration point, caller class ---- *)

type wiring_class =
  | Reached_inside_protocol (* event profile, serde-attr / field-name surfaces *)
  | Gate_connected_round69

let wiring_registry =
  [
    ("request_permissions_args_of_json", Reached_inside_protocol);
    ("request_permissions_response_of_json", Reached_inside_protocol);
    ("request_permission_profile_of_json", Reached_inside_protocol);
    ("request_permissions event profile", Reached_inside_protocol);
    ("request_permissions_gate", Gate_connected_round69);
  ]

(* Gate sub-path: a permission grant off the wire is only
   honoured when it parses strictly. *)
let request_permissions_gate json =
  Payloads.request_permissions_response_of_json json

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

let network_on = obj [ ("enabled", J.Bool true) ]
let profile_fields = [ ("network", network_on) ]
let profile fields = Payloads.request_permission_profile_of_json (obj fields)

let args_fields =
  [
    ("environment_id", str "env-1");
    ("reason", str "need network");
    ("permissions", obj profile_fields);
  ]

let args fields = Payloads.request_permissions_args_of_json (obj fields)

let response_fields =
  [
    ("permissions", obj profile_fields);
    ("scope", str "session");
    ("strict_auto_review", J.Bool true);
  ]

let response fields =
  Payloads.request_permissions_response_of_json (obj fields)

let fs_entry_fields =
  [
    ( "path",
      obj [ ("type", str "path"); ("path", str "/work") ] );
    ("access", str "write");
  ]

let event_fields permissions =
  [
    ("type", str "request_permissions");
    ("call_id", str "call-1");
    ("turn_id", str "turn-1");
    ("started_at_ms", num 1000);
    ("reason", J.Null);
    ("permissions", permissions);
  ]

let checks =
  [
    ( "profile_deny_unknown_fields",
      is_error (profile (profile_fields @ [ ("danger", J.Bool true) ]))
      && is_error (profile [ ("fileSystem", obj []) ])
      && is_error (profile [ ("networkk", network_on) ])
      && is_error (profile (dup profile_fields "future" (str "x")))
      (* AdditionalPermissionProfile has no deny_unknown_fields
         upstream: the same wire is accepted there. *)
      && is_ok
           (Models.additional_profile_of_json
              (obj (profile_fields @ [ ("future", str "x") ])))
      && is_ok (profile profile_fields) );
    ( "profile_duplicate_known_fields",
      is_error
        (profile
           (dup
              [ ("network", obj [ ("enabled", J.Bool false) ]) ]
              "network" network_on))
      && is_error (profile (dup [ ("file_system", obj []) ] "file_system" (obj [])))
      && is_error
           (profile
              [
                ( "network",
                  obj [ ("enabled", J.Bool false); ("enabled", J.Bool true) ] );
              ]) );
    ( "profile_option_fields_absent_null_empty",
      (match profile [] with
       | Ok p -> Payloads.request_permission_profile_is_empty p
       | Error _ -> false)
      && (match profile [ ("network", J.Null); ("file_system", J.Null) ] with
          | Ok p -> Payloads.request_permission_profile_is_empty p
          | Error _ -> false)
      (* A present-but-empty arm is still a request: not empty. *)
      && (match profile [ ("network", obj []) ] with
          | Ok p ->
              (not (Payloads.request_permission_profile_is_empty p))
              && (match p.Payloads.rpp_network with
                  | Some n -> n.Models.net_enabled = None
                  | None -> false)
          | Error _ -> false)
      && (match profile [ ("file_system", obj []) ] with
          | Ok p -> not (Payloads.request_permission_profile_is_empty p)
          | Error _ -> false) );
    ( "profile_network_enabled_strict",
      is_error (profile [ ("network", obj [ ("enabled", str "true") ]) ])
      && is_error (profile [ ("network", obj [ ("enabled", num 1) ]) ])
      && is_error (profile [ ("network", obj [ ("enabled", J.Array []) ]) ])
      && is_error (profile [ ("network", str "yes") ])
      && is_error (profile [ ("network", J.Bool true) ])
      && is_error (profile [ ("network", J.Array []) ])
      (* NetworkPermissions: no deny_unknown_fields, enabled is
         Option<bool> so null / absent parse as None. *)
      && is_ok
           (profile
              [
                ( "network",
                  obj
                    [
                      ("enabled", J.Null); ("future", str "x");
                      ("future", str "y");
                    ] );
              ]) );
    ( "profile_file_system_untagged_mixed_arms",
      is_error
        (profile
           [
             ( "file_system",
               obj [ ("entries", J.Array []); ("read", J.Array []) ] );
           ])
      && is_error
           (profile
              [
                ( "file_system",
                  obj
                    [
                      ("glob_scan_max_depth", num 1);
                      ("write", J.Array []);
                    ] );
              ])
      && is_error (profile [ ("file_system", obj [ ("future", str "x") ]) ])
      && is_error
           (profile
              [
                ( "file_system",
                  obj [ ("read", J.Array []); ("future", str "x") ] );
              ])
      && is_ok
           (profile [ ("file_system", obj [ ("entries", J.Array []) ]) ])
      && is_ok (profile [ ("file_system", obj [ ("read", J.Array []) ]) ]) );
    ( "profile_file_system_depth_strict",
      let fs depth =
        profile [ ("file_system", obj [ ("glob_scan_max_depth", depth) ]) ]
      in
      is_error (fs (num 0))
      && is_error (fs (num (-1)))
      && is_error (fs (J.Number "1.5"))
      && is_error (fs (str "2"))
      && is_error (fs (J.Bool true))
      && is_ok (fs J.Null)
      && is_ok (fs (num 2)) );
    ( "profile_file_system_legacy_roots_strict",
      let fs fields = profile [ ("file_system", obj fields) ] in
      is_error (fs [ ("read", J.Array [ str "etc" ]) ])
      && is_error (fs [ ("read", J.Array [ num 1 ]) ])
      && is_error (fs [ ("read", str "/tmp") ])
      && is_error (fs [ ("write", J.Array [ str "relative/path" ]) ])
      && is_ok (fs [ ("write", J.Null) ])
      && (match fs [ ("read", J.Array [ str "/tmp" ]) ] with
          | Ok p -> (
              match p.Payloads.rpp_file_system with
              | Some f -> List.length f.Models.fsp_entries = 1
              | None -> false)
          | Error _ -> false) );
    ( "profile_file_system_entries_malformed_not_dropped",
      let fs entries =
        profile [ ("file_system", obj [ ("entries", entries) ]) ]
      in
      is_error (fs (J.Array [ obj fs_entry_fields; obj [] ]))
      && is_error
           (fs
              (J.Array
                 [ obj (set_field fs_entry_fields "access" (str "execute")) ]))
      && is_error (fs (J.Array [ obj (without fs_entry_fields "access") ]))
      && is_error
           (fs (J.Array [ obj (dup fs_entry_fields "access" (str "read")) ]))
      && is_error (fs (str "/work"))
      && is_error
           (fs
              (J.Array
                 [
                   obj
                     (set_field fs_entry_fields "path"
                        (obj [ ("type", str "path"); ("path", str "work") ]));
                 ]))
      && is_ok (fs (J.Array [ obj fs_entry_fields ])) );
    ( "args_permissions_required_strict",
      is_error (args (without args_fields "permissions"))
      && is_error (args (set_field args_fields "permissions" J.Null))
      && is_error (args (set_field args_fields "permissions" (str "all")))
      && is_error (args (set_field args_fields "permissions" (J.Array [])))
      && is_error (args (set_field args_fields "permissions" (num 1)))
      && is_error
           (args
              (set_field args_fields "permissions"
                 (obj [ ("future", J.Bool true) ])))
      && is_ok (args (set_field args_fields "permissions" (obj []))) );
    ( "args_environment_alias_collision",
      is_error (args (args_fields @ [ ("environmentId", str "env-1") ]))
      && is_error (args (args_fields @ [ ("environmentId", str "env-2") ]))
      && is_error (args (dup args_fields "environment_id" (str "env-2")))
      && is_error
           (args
              (without args_fields "environment_id"
              |> fun f -> f @ [ ("environmentId", str "a"); ("environmentId", str "b") ]))
      && (match
            args
              (set_field (without args_fields "environment_id") "reason"
                 (str "r")
              @ [ ("environmentId", str "env-9") ])
          with
          | Ok a -> a.Payloads.rpa_environment_id = Some "env-9"
          | Error _ -> false) );
    ( "args_environment_wrong_type_not_cleared",
      is_error (args (set_field args_fields "environment_id" (num 7)))
      && is_error (args (set_field args_fields "environment_id" (J.Bool true)))
      && is_error (args (set_field args_fields "environment_id" (J.Array [])))
      && is_error
           (args
              (without args_fields "environment_id"
              @ [ ("environmentId", num 7) ]))
      && (match args (set_field args_fields "environment_id" J.Null) with
          | Ok a -> a.Payloads.rpa_environment_id = None
          | Error _ -> false)
      && (match args (without args_fields "environment_id") with
          | Ok a -> a.Payloads.rpa_environment_id = None
          | Error _ -> false) );
    ( "args_reason_wrong_type_not_cleared",
      is_error (args (set_field args_fields "reason" (num 7)))
      && is_error (args (set_field args_fields "reason" (J.Bool true)))
      && is_error (args (set_field args_fields "reason" (J.Array [])))
      && is_error (args (dup args_fields "reason" (str "forged")))
      (* reason is Option + skip_serializing_if none upstream:
         absent and null both parse as None. *)
      && (match args (without args_fields "reason") with
          | Ok a -> a.Payloads.rpa_reason = None
          | Error _ -> false)
      && (match args (set_field args_fields "reason" J.Null) with
          | Ok a -> a.Payloads.rpa_reason = None
          | Error _ -> false) );
    ( "args_duplicate_permissions_first_not_win",
      is_error
        (args
           (set_field args_fields "permissions" (obj [])
           |> fun f -> dup f "permissions" (obj profile_fields)))
      (* Args has no deny_unknown_fields: unknown extra and
         duplicate unknown fields are ignored, including a
         forged reply_id sibling, which addresses no waiter. *)
      && is_ok (args (args_fields @ [ ("reply_id", str "forged") ]))
      && is_ok
           (args
              (args_fields @ [ ("future", str "x"); ("future", str "y") ])) );
    ( "args_non_object_top_level",
      is_error (Payloads.request_permissions_args_of_json (J.Array []))
      && is_error (Payloads.request_permissions_args_of_json (str "all"))
      && is_error (Payloads.request_permissions_args_of_json J.Null)
      && is_error (Payloads.request_permissions_args_of_json (num 1))
      && is_error (Payloads.request_permissions_args_of_json (J.Bool true))
      && is_ok (args args_fields) );
    ( "args_serialization_canonical",
      (match
         args
           (without args_fields "environment_id"
           @ [ ("environmentId", str "env-9") ])
       with
       | Ok a ->
           let json = Payloads.request_permissions_args_to_json a in
           J.find "environment_id" json = Some (str "env-9")
           && J.find "environmentId" json = None
           && Payloads.request_permissions_args_of_json json = Ok a
       | Error _ -> false)
      && (match args [ ("permissions", obj []) ] with
          | Ok a ->
              let json = Payloads.request_permissions_args_to_json a in
              J.find "environment_id" json = None
              && J.find "reason" json = None
              && Payloads.request_permissions_args_of_json json = Ok a
          | Error _ -> false) );
    ( "response_permissions_required_strict",
      is_error (response (without response_fields "permissions"))
      && is_error (response (set_field response_fields "permissions" J.Null))
      && is_error
           (response (set_field response_fields "permissions" (J.Array [])))
      && is_error
           (response (set_field response_fields "permissions" (str "all")))
      && is_ok (response response_fields) );
    ( "response_scope_not_defaulted_on_forgery",
      is_error (response (set_field response_fields "scope" (str "bogus")))
      && is_error (response (set_field response_fields "scope" (str "Session")))
      && is_error (response (set_field response_fields "scope" (str "")))
      && is_error (response (set_field response_fields "scope" J.Null))
      && is_error (response (set_field response_fields "scope" (num 1)))
      && is_error (response (set_field response_fields "scope" (J.Bool true)))
      (* Absent scope is the only default: turn. *)
      && (match response (without response_fields "scope") with
          | Ok r -> r.Payloads.rpr_scope = Payloads.Grant_turn
          | Error _ -> false)
      && (match response response_fields with
          | Ok r -> r.Payloads.rpr_scope = Payloads.Grant_session
          | Error _ -> false) );
    ( "response_strict_auto_review_not_defaulted",
      is_error
        (response
           (set_field response_fields "strict_auto_review" (str "true")))
      && is_error
           (response (set_field response_fields "strict_auto_review" (num 1)))
      && is_error
           (response (set_field response_fields "strict_auto_review" J.Null))
      && is_error
           (response
              (set_field response_fields "strict_auto_review" (J.Array [])))
      && (match response (without response_fields "strict_auto_review") with
          | Ok r -> not r.Payloads.rpr_strict_auto_review
          | Error _ -> false)
      && (match
            response
              (set_field response_fields "strict_auto_review" (J.Bool false))
          with
          | Ok r -> not r.Payloads.rpr_strict_auto_review
          | Error _ -> false) );
    ( "response_duplicate_fields_first_not_win",
      is_error
        (response
           (set_field response_fields "scope" (str "turn")
           |> fun f -> dup f "scope" (str "session")))
      && is_error
           (response
              (set_field response_fields "strict_auto_review" (J.Bool false)
              |> fun f -> dup f "strict_auto_review" (J.Bool true)))
      && is_error
           (response
              (set_field response_fields "permissions" (obj [])
              |> fun f -> dup f "permissions" (obj profile_fields)))
      && is_ok
           (response
              (response_fields @ [ ("future", str "x"); ("future", str "y") ])) );
    ( "response_unknown_ignored_but_profile_denies",
      is_ok (response (response_fields @ [ ("future", J.Bool true) ]))
      && is_error
           (response
              (set_field response_fields "permissions"
                 (obj (profile_fields @ [ ("future", J.Bool true) ]))))
      && is_error
           (response
              (set_field response_fields "permissions"
                 (obj [ ("fileSystem", obj []) ]))) );
    ( "response_non_object_and_serialization",
      is_error (Payloads.request_permissions_response_of_json (J.Array []))
      && is_error (Payloads.request_permissions_response_of_json J.Null)
      && is_error (Payloads.request_permissions_response_of_json (str "grant"))
      && (match response response_fields with
          | Ok r ->
              let json = Payloads.request_permissions_response_to_json r in
              J.find "scope" json = Some (str "session")
              && J.find "strict_auto_review" json = Some (J.Bool true)
              && Payloads.request_permissions_response_of_json json = Ok r
          | Error _ -> false)
      && (match response [ ("permissions", obj []) ] with
          | Ok r ->
              let json = Payloads.request_permissions_response_to_json r in
              J.find "scope" json = Some (str "turn")
              && J.find "strict_auto_review" json = None
              && Payloads.request_permissions_response_of_json json = Ok r
          | Error _ -> false) );
    ( "profile_conversion_and_emptiness_provenance",
      (match profile profile_fields with
       | Ok p ->
           Payloads.request_permission_profile_of_additional
             (Payloads.request_permission_profile_to_additional p)
           = p
           && not (Payloads.request_permission_profile_is_empty p)
       | Error _ -> false)
      && (match profile [] with
          | Ok p ->
              Models.additional_profile_is_empty
                (Payloads.request_permission_profile_to_additional p)
          | Error _ -> false) );
    ( "profile_serialization_omits_none_arms",
      (match profile [] with
       | Ok p -> Payloads.request_permission_profile_to_json p = obj []
       | Error _ -> false)
      && (match profile [ ("network", obj []) ] with
          | Ok p -> (
              let json = Payloads.request_permission_profile_to_json p in
              J.find "network" json = Some (obj [])
              && J.find "file_system" json = None
              && match Payloads.request_permission_profile_of_json json with
                 | Ok q ->
                     not (Payloads.request_permission_profile_is_empty q)
                 | Error _ -> false)
          | Error _ -> false) );
    ( "event_profile_deny_unknown_via_main_path",
      is_error
        (Proto.event_msg_of_json
           (obj
              (event_fields
                 (obj (profile_fields @ [ ("future", J.Bool true) ])))))
      && is_error
           (Proto.event_msg_of_json
              (obj (event_fields (obj [ ("fileSystem", obj []) ]))))
      && is_ok (Proto.event_msg_of_json (obj (event_fields (obj profile_fields))))
      (* reason absent parses as None upstream (Option +
         skip_serializing_if none); round 53 required it. *)
      && is_ok
           (Proto.event_msg_of_json
              (obj (without (event_fields (obj profile_fields)) "reason"))) );
    ( "request_permissions_gate_intercepts_forged_grant",
      is_error
        (request_permissions_gate
           (obj (set_field response_fields "scope" (str "forever"))))
      && is_error
           (request_permissions_gate
              (obj
                 (set_field response_fields "strict_auto_review" (str "yes"))))
      && is_ok (request_permissions_gate (obj response_fields)) );
    ( "controls_valid_wire_roundtrip",
      (match args args_fields with
       | Ok a ->
           Payloads.request_permissions_args_of_json
             (Payloads.request_permissions_args_to_json a)
           = Ok a
       | Error _ -> false)
      && (match response response_fields with
          | Ok r ->
              Payloads.request_permissions_response_of_json
                (Payloads.request_permissions_response_to_json r)
              = Ok r
          | Error _ -> false)
      && (match profile profile_fields with
          | Ok p ->
              Payloads.request_permission_profile_of_json
                (Payloads.request_permission_profile_to_json p)
              = Ok p
          | Error _ -> false) );
  ]

let check_count = List.length checks
