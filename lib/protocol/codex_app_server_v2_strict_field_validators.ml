(* App-server v2 strict field validators (unit-test rounds 17-18,
   2026-12-27), semantic 1:1.  normalize_specs in the v2 wire
   codecs checks presence/defaults/duplicates but not the type
   of a present field; upstream serde does, and on the
   client-request thread lifecycle surface a wrong-typed
   approvalPolicy / sandbox / identity field must error
   instead of being kept as typed wire (fail-open).  Split out
   of codex_app_server_v2_wire_codecs when that file crossed
   the 2000-line cap; the wire codecs alias these names so
   they stay reachable as W.* for the thread / turn and
   envelope layers.
   ococ overlap (registered only, per standing rule): ococ has
   no codex app-server v2 wire surface; nothing reused. *)

module J = Codex_json

let ( let* ) = Result.bind

let validate_no_duplicate_fields json names =
  match json with
  | J.Object fields -> (
      match
        List.find_opt
          (fun name ->
            List.length (List.filter (fun (k, _) -> k = name) fields) > 1)
          names
      with
      | Some name -> Error ("duplicate field `" ^ name ^ "`")
      | None -> Ok ())
  | _ -> Ok ()

let validate_all checks =
  List.fold_left
    (fun acc check -> match acc with Ok () -> check | error -> error)
    (Ok ()) checks

let set_field json key value =
  match json with
  | J.Object fields ->
      if List.mem_assoc key fields then
        J.Object
          (List.map
             (fun (k, v) -> if k = key then (k, value) else (k, v))
             fields)
      else J.Object (fields @ [ (key, value) ])
  | other -> other

let check_req_string_field json name =
  match J.find name json with
  | Some (J.String _) -> Ok ()
  | None -> Error ("missing field `" ^ name ^ "`")
  | Some _ -> Error ("invalid type for " ^ name ^ ", expected a string")

let check_opt_string_field json name =
  match J.find name json with
  | None | Some J.Null | Some (J.String _) -> Ok ()
  | Some _ -> Error ("invalid type for " ^ name ^ ", expected a string")

let check_opt_bool_field json name =
  match J.find name json with
  | None | Some J.Null | Some (J.Bool _) -> Ok ()
  | Some _ -> Error ("invalid type for " ^ name ^ ", expected a boolean")

let check_opt_string_array_field json name =
  match J.find name json with
  | None | Some J.Null -> Ok ()
  | Some (J.Array items)
    when List.for_all (fun item -> J.as_string item <> None) items ->
      Ok ()
  | Some _ ->
      Error ("invalid type for " ^ name ^ ", expected a sequence of strings")

let check_opt_map_field json name =
  match J.find name json with
  | None | Some J.Null | Some (J.Object _) -> Ok ()
  | Some _ -> Error ("invalid type for " ^ name ^ ", expected a map")

let check_opt_array_field json name =
  match J.find name json with
  | None | Some J.Null | Some (J.Array _) -> Ok ()
  | Some _ -> Error ("invalid type for " ^ name ^ ", expected a sequence")

(* Option<u32>: serde_json numbers only in integer spelling
   within range; 1.5 / -1 / 4294967296 are errors, not pages. *)
let check_opt_u32_field json name =
  match J.find name json with
  | None | Some J.Null -> Ok ()
  | Some (J.Number text) -> (
      match Int64.of_string_opt text with
      | Some value
        when value >= 0L && value <= 4294967295L && text <> ""
             && String.for_all (fun c -> c >= '0' && c <= '9') text ->
          Ok ()
      | _ -> Error ("invalid type for " ^ name ^ ", expected u32"))
  | Some _ -> Error ("invalid type for " ^ name ^ ", expected u32")

(* AskForApproval (v2/shared.rs, kebab-case): the granular
   struct variant keeps snake_case field names; the core
   on-failure alias is not part of the app-server wire. *)
let validate_ask_for_approval_value = function
  | J.String ("untrusted" | "on-request" | "never") -> Ok ()
  | J.Object [ ("granular", granular) ] ->
      let* () =
        validate_no_duplicate_fields granular
          [ "sandbox_approval"; "rules"; "skill_approval";
            "request_permissions"; "mcp_elicitations" ]
      in
      let req_bool name =
        match J.find name granular with
        | Some (J.Bool _) -> Ok ()
        | Some _ ->
            Error ("invalid type for " ^ name ^ ", expected a boolean")
        | None -> Error ("missing field `" ^ name ^ "`")
      in
      let def_bool name =
        match J.find name granular with
        | None | Some (J.Bool _) -> Ok ()
        | Some _ ->
            Error ("invalid type for " ^ name ^ ", expected a boolean")
      in
      validate_all
        [ req_bool "sandbox_approval"; req_bool "rules";
          def_bool "skill_approval"; def_bool "request_permissions";
          req_bool "mcp_elicitations" ]
  | J.String other -> Error ("unknown variant `" ^ other ^ "`")
  | _ -> Error "invalid type for approvalPolicy"

let check_opt_ask_for_approval_field json name =
  match J.find name json with
  | None | Some J.Null -> Ok ()
  | Some value -> validate_ask_for_approval_value value

(* SandboxMode (v2/shared.rs) is kebab-case; the camelCase
   dangerFullAccess spelling is the SandboxPolicy tag. *)
let sandbox_mode_variants =
  [ "read-only"; "workspace-write"; "danger-full-access" ]

(* ApprovalsReviewer: guardian_subagent is a deserialize
   alias; serialization always emits auto_review. *)
let normalize_approvals_reviewer_field json name =
  match J.find name json with
  | None | Some J.Null -> Ok json
  | Some (J.String "guardian_subagent") ->
      Ok (set_field json name (J.String "auto_review"))
  | Some (J.String ("user" | "auto_review")) -> Ok json
  | Some (J.String other) -> Error ("unknown variant `" ^ other ^ "`")
  | Some _ ->
      Error ("invalid type for " ^ name ^ ", expected a string")


(* ---- round 18: Object_specs present-field typing ---- *)

let integer_spelling text =
  let digits =
    if String.length text > 0 && text.[0] = '-' then
      String.sub text 1 (String.length text - 1)
    else text
  in
  String.length digits > 0
  && (digits = "0" || digits.[0] <> '0')
  && String.for_all (fun c -> c >= '0' && c <= '9') digits

(* Option<u64> / Option<usize>: integer spelling, no sign. *)
let check_opt_u64_field json name =
  match J.find name json with
  | None | Some J.Null -> Ok ()
  | Some (J.Number text)
    when integer_spelling text && text.[0] <> '-'
         && (String.length text < 20
             || (String.length text = 20
                 && text <= "18446744073709551615")) ->
      Ok ()
  | Some _ -> Error ("invalid type for " ^ name ^ ", expected u64")

(* Option<i64>: integer spelling within i64 range. *)
let check_opt_i64_field json name =
  match J.find name json with
  | None | Some J.Null -> Ok ()
  | Some value -> (
      match J.as_int64 value with
      | Some _ -> Ok ()
      | None -> Error ("invalid type for " ^ name ^ ", expected i64"))

let check_req_string_array_field json name =
  match J.find name json with
  | Some (J.Array items)
    when List.for_all (fun item -> J.as_string item <> None) items ->
      Ok ()
  | None -> Error ("missing field `" ^ name ^ "`")
  | Some _ ->
      Error ("invalid type for " ^ name ^ ", expected a sequence of strings")

let check_opt_enum_field json name variants =
  match J.find name json with
  | None | Some J.Null -> Ok ()
  | Some (J.String value) when List.mem value variants -> Ok ()
  | Some (J.String value) -> Error ("unknown variant `" ^ value ^ "`")
  | Some _ ->
      Error ("invalid type for " ^ name ^ ", expected a string")

let check_req_enum_field json name variants =
  match J.find name json with
  | Some (J.String value) when List.mem value variants -> Ok ()
  | Some (J.String value) -> Error ("unknown variant `" ^ value ^ "`")
  | None -> Error ("missing field `" ^ name ^ "`")
  | Some _ ->
      Error ("invalid type for " ^ name ^ ", expected a string")

(* Option<HashMap<String, Option<String>>> env overrides:
   null unsets, a string sets, anything else errors. *)
let check_opt_env_map_field json name =
  match J.find name json with
  | None | Some J.Null -> Ok ()
  | Some (J.Object fields)
    when List.for_all
           (fun (_, value) ->
             match value with J.Null | J.String _ -> true | _ -> false)
           fields ->
      Ok ()
  | Some _ ->
      Error
        ("invalid type for " ^ name
       ^ ", expected a map of string to optional string")

(* Option<CommandExecTerminalSize>: rows/cols are required
   u16, duplicate known fields error. *)
let check_opt_terminal_size_field json name =
  match J.find name json with
  | None | Some J.Null -> Ok ()
  | Some ((J.Object _) as size) ->
      let* () = validate_no_duplicate_fields size [ "rows"; "cols" ] in
      let u16 field =
        match J.find field size with
        | Some (J.Number text) -> (
            match Int64.of_string_opt text with
            | Some value
              when integer_spelling text && value >= 0L
                   && value <= 65535L ->
                Ok ()
            | _ ->
                Error ("invalid type for " ^ field ^ ", expected u16"))
        | None -> Error ("missing field `" ^ field ^ "`")
        | Some _ ->
            Error ("invalid type for " ^ field ^ ", expected u16")
      in
      validate_all [ u16 "rows"; u16 "cols" ]
  | Some _ ->
      Error ("invalid type for " ^ name ^ ", expected a struct")
