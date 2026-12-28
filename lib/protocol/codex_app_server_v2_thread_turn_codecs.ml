(* App-server v2 thread/turn wire codecs (completeness
   round 17, 2026-12-25), semantic 1:1 for the remaining
   protocol/v2/tests.rs thread/turn surface: thread
   start/resume/fork lifecycle responses with older-server
   defaults and instruction-source PathUri projection,
   ThreadSortKey snake_case labels, ModelAccessPrograms /
   CyberAccessProgram across core (snake_case) and
   app-server (camelCase) wire formats, thread/turn start
   and thread settings update params with double-option
   serviceTier, field-level experimental gates and turn
   environments, realtime append/start params and the
   realtime item wire shape, ToolRequestUserInputParams
   legacy isBlocking default, and feedback save
   params/response native path spelling. Modelled deltas,
   as in prior rounds: a typed value is its normalized
   camelCase wire JSON (Option fields render null unless
   skip_serializing_if, double options distinguish
   omitted/null/value, serde defaults fill on decode,
   unknown fields are dropped); core values are their
   snake_case wire JSON; LegacyAppPathString values keep
   their native spelling verbatim.
   ococ overlap (registered only, per standing rule): ococ
   has no codex app-server v2 thread/turn surface; nothing
   reused. *)

module J = Codex_json
module W = Codex_app_server_v2_wire_codecs
module Path_uri = Codex_path_uri
module Policy = Codex_app_server_v2_exec_policy_mcp_codecs
module Proto = Codex_protocol_types
module Models = Codex_models

let ( let* ) = Result.bind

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

let present_non_null json name =
  match J.find name json with
  | Some J.Null | None -> false
  | Some _ -> true

let present_true json name = J.find name json = Some (J.Bool true)

let granular_approval_present json name =
  match J.find name json with
  | Some (J.Object fields) -> List.mem_assoc "granular" fields
  | _ -> false


(* Round 80 negative-probe hardening: normalize_specs is
   type-blind, so scalar/vec/enum field shapes are
   validated here, hand-written inner structs reject
   duplicate known fields as serde derived structs and
   internally tagged variants do, BTreeMaps collapse
   duplicate keys last-wins sorted, and legacy alias
   spellings normalize to their canonical wire form. *)

let is_string = function J.String _ -> true | _ -> false

let validate_all checks =
  List.fold_left
    (fun acc check -> match acc with Ok () -> check | error -> error)
    (Ok ()) checks

let check_no_duplicates json names =
  match json with
  | J.Object fields ->
      let rec go = function
        | [] -> Ok ()
        | name :: rest ->
            if
              List.length (List.filter (fun (k, _) -> k = name) fields)
              > 1
            then Error ("duplicate field `" ^ name ^ "`")
            else go rest
      in
      go names
  | _ -> Error "invalid type, expected struct"

let validate_req_string_field json name =
  match J.find name json with
  | Some (J.String _) -> Ok ()
  | Some _ ->
      Error ("invalid type for " ^ name ^ ", expected a string")
  | None -> Error ("missing field `" ^ name ^ "`")

let validate_opt_string_field json name =
  match J.find name json with
  | None | Some J.Null | Some (J.String _) -> Ok ()
  | Some _ ->
      Error ("invalid type for " ^ name ^ ", expected a string")

let validate_opt_bool_field json name =
  match J.find name json with
  | None | Some J.Null | Some (J.Bool _) -> Ok ()
  | Some _ ->
      Error ("invalid type for " ^ name ^ ", expected a boolean")

let validate_string_list_field json name =
  match J.find name json with
  | None | Some J.Null -> Ok ()
  | Some (J.Array items) when List.for_all is_string items -> Ok ()
  | Some _ ->
      Error
        ("invalid type for " ^ name ^ ", expected a sequence of strings")

let validate_req_string_list_field json name =
  match J.find name json with
  | Some (J.Array items) when List.for_all is_string items -> Ok ()
  | Some _ ->
      Error
        ("invalid type for " ^ name ^ ", expected a sequence of strings")
  | None -> Error ("missing field `" ^ name ^ "`")

let is_digit c = '0' <= c && c <= '9'

let is_unsigned_text_within max_text text =
  text <> ""
  && String.for_all is_digit text
  &&
  let stripped =
    let rec drop i =
      if i < String.length text - 1 && text.[i] = '0' then drop (i + 1)
      else String.sub text i (String.length text - i)
    in
    drop 0
  in
  String.length stripped < String.length max_text
  || (String.length stripped = String.length max_text
      && stripped <= max_text)

let is_i64_text text =
  if String.length text > 0 && text.[0] = '-' then
    is_unsigned_text_within "9223372036854775808"
      (String.sub text 1 (String.length text - 1))
  else is_unsigned_text_within "9223372036854775807" text

let validate_opt_u64_field json name =
  match J.find name json with
  | None | Some J.Null -> Ok ()
  | Some (J.Number text)
    when is_unsigned_text_within "18446744073709551615" text ->
      Ok ()
  | Some _ -> Error ("invalid type for " ^ name ^ ", expected u64")

let validate_opt_i64_field json name =
  match J.find name json with
  | None | Some J.Null -> Ok ()
  | Some (J.Number text) when is_i64_text text -> Ok ()
  | Some _ -> Error ("invalid type for " ^ name ^ ", expected i64")

(* BTreeMap<String, V>: duplicate keys collapse last-wins
   and entries render sorted by key. *)
let normalize_btree_map_field json name value_ok =
  match J.find name json with
  | None | Some J.Null -> Ok json
  | Some (J.Object entries) ->
      if List.for_all (fun (_, value) -> value_ok value) entries then
        let deduped =
          List.fold_left
            (fun acc (key, value) ->
              (key, value) :: List.remove_assoc key acc)
            [] entries
        in
        Ok
          (set_field json name
             (J.Object
                (List.sort
                   (fun (a, _) (b, _) -> String.compare a b)
                   deduped)))
      else Error ("invalid type for " ^ name ^ ", expected a map")
  | Some _ -> Error ("invalid type for " ^ name ^ ", expected a map")

(* AskForApproval / ApprovalsReviewer validators live in the
   v2 wire codecs (unit-test round 17) so the thread lifecycle
   params and the responses share one strict form. *)
let validate_ask_for_approval_value = W.validate_ask_for_approval_value

let validate_opt_ask_for_approval_field json name =
  match J.find name json with
  | None | Some J.Null -> Ok ()
  | Some value -> validate_ask_for_approval_value value

let validate_sandbox_value value =
  Result.map (fun _ -> ()) (Policy.sandbox_policy_of_json value)

let validate_opt_sandbox_field json name =
  match J.find name json with
  | None | Some J.Null -> Ok ()
  | Some value -> validate_sandbox_value value

let normalize_approvals_reviewer_field =
  W.normalize_approvals_reviewer_field

let normalize_active_permission_profile_field json =
  match J.find "activePermissionProfile" json with
  | None | Some J.Null -> Ok json
  | Some profile ->
      let* normalized =
        W.normalize_specs
          [ W.req "id"; W.def "extends" J.Null ]
          profile
      in
      let* () = validate_req_string_field normalized "id" in
      let* () = validate_opt_string_field normalized "extends" in
      Ok (set_field json "activePermissionProfile" normalized)

(* CollaborationMode (core config_types.rs): mode aliases
   code/pair_programming/execute/custom read as Default;
   Settings Option fields render null when absent. *)
let normalize_collaboration_mode_field json =
  match J.find "collaborationMode" json with
  | None | Some J.Null -> Ok json
  | Some (J.Object _ as collaboration) ->
      let* () =
        check_no_duplicates collaboration [ "mode"; "settings" ]
      in
      let* mode =
        match J.find "mode" collaboration with
        | Some (J.String "plan") -> Ok "plan"
        | Some
            (J.String
               ("default" | "code" | "pair_programming" | "execute"
               | "custom")) ->
            Ok "default"
        | Some (J.String other) ->
            Error ("unknown variant `" ^ other ^ "`")
        | Some _ -> Error "invalid type for mode, expected a string"
        | None -> Error "missing field `mode`"
      in
      let* settings =
        match J.find "settings" collaboration with
        | Some (J.Object _ as settings) -> Ok settings
        | Some _ -> Error "invalid type for settings, expected struct"
        | None -> Error "missing field `settings`"
      in
      let* () =
        check_no_duplicates settings
          [ "model"; "reasoning_effort"; "developer_instructions" ]
      in
      let* () = validate_req_string_field settings "model" in
      let* () = validate_opt_string_field settings "reasoning_effort" in
      let* () =
        validate_opt_string_field settings "developer_instructions"
      in
      let opt_or_null name =
        match J.find name settings with
        | Some value -> value
        | None -> J.Null
      in
      Ok
        (set_field json "collaborationMode"
           (J.Object
              [ ("mode", J.String mode);
                ( "settings",
                  J.Object
                    [ ("model", Option.get (J.find "model" settings));
                      ("reasoning_effort", opt_or_null "reasoning_effort");
                      ( "developer_instructions",
                        opt_or_null "developer_instructions" ) ] ) ]))
  | Some _ -> Error "invalid type for collaborationMode, expected struct"

let multi_agent_mode_variants =
  [ "explicitRequestOnly"; "proactive" ]

let validate_multi_agent_mode json =
  match J.find "multiAgentMode" json with
  | None | Some J.Null -> Ok ()
  | Some (J.String value)
    when List.mem value multi_agent_mode_variants ->
      Ok ()
  | Some (J.Object [ ("custom", J.String _) ]) -> Ok ()
  | Some (J.String "none") -> Ok ()
  | Some _ -> Error "unknown variant for MultiAgentMode"

(* MultiAgentMode deserializes via MultiAgentModeWire, where
   "none" becomes Custom(""); serializing emits {"custom":""},
   never "none" (round 28 private-decl audit). *)
let normalize_multi_agent_mode_field json =
  match J.find "multiAgentMode" json with
  | Some (J.String "none") ->
      set_field json "multiAgentMode"
        (J.obj [ ("custom", J.some (J.String "")) ])
  | _ -> json

(* ---- thread lifecycle responses ---- *)

let thread_lifecycle_response_specs ~isolated ~collaboration ~page =
  (if isolated then [ W.bool_skip "isolatedDynamicTools" ] else [])
  @ [ W.req "thread"; W.req "model"; W.req "modelProvider";
      W.opt "serviceTier"; W.def "disabledPluginIds" (J.Array []);
      W.req "cwd"; W.def "runtimeWorkspaceRoots" (J.Array []);
      W.def "instructionSources" (J.Array []);
      W.req "approvalPolicy"; W.req "approvalsReviewer";
      W.req "sandbox"; W.def "activePermissionProfile" J.Null;
      W.opt "reasoningEffort" ]
  @ (if collaboration then [ W.opt "collaborationMode" ] else [])
  @ [ W.custom "multiAgentMode" (function
        | None -> Ok (Some (J.String "explicitRequestOnly"))
        | Some value -> Ok (Some value)) ]
  @
  if page then
    [ W.nested_opt "initialTurnsPage" W.turns_page_specs;
      W.def "turnsBackwardsCursor" J.Null;
      W.def "itemsBackwardsCursor" J.Null;
      W.def "itemsRevision" J.Null ]
  else []

let thread_lifecycle_response_of_json specs json =
  let* normalized = W.normalize_specs specs json in
  let* () =
    validate_all
      [ validate_req_string_field normalized "model";
        validate_req_string_field normalized "modelProvider";
        validate_req_string_field normalized "cwd";
        validate_opt_string_field normalized "serviceTier";
        validate_opt_string_field normalized "reasoningEffort";
        validate_req_string_list_field normalized "disabledPluginIds";
        validate_req_string_list_field normalized
          "runtimeWorkspaceRoots";
        validate_req_string_list_field normalized "instructionSources";
        (match J.find "approvalPolicy" normalized with
         | Some value -> validate_ask_for_approval_value value
         | None -> Error "missing field `approvalPolicy`");
        (match J.find "sandbox" normalized with
         | Some value -> validate_sandbox_value value
         | None -> Error "missing field `sandbox`");
        (match J.find "multiAgentMode" normalized with
         | Some J.Null -> Error "invalid type: null for multiAgentMode"
         | Some _ -> validate_multi_agent_mode normalized
         | None -> Ok ());
        validate_opt_string_field normalized "turnsBackwardsCursor";
        validate_opt_string_field normalized "itemsBackwardsCursor";
        validate_opt_string_field normalized "itemsRevision";
        (match J.find "initialTurnsPage" normalized with
         | None | Some J.Null -> Ok ()
         | Some page ->
             validate_all
               [ (match J.find "data" page with
                  | Some (J.Array _) -> Ok ()
                  | Some _ ->
                      Error "invalid type for data, expected a sequence"
                  | None -> Error "missing field `data`");
                 validate_opt_string_field page "nextCursor";
                 validate_opt_string_field page "backwardsCursor" ]) ]
  in
  let* normalized =
    normalize_approvals_reviewer_field normalized "approvalsReviewer"
  in
  let* normalized = normalize_active_permission_profile_field normalized in
  let* normalized = normalize_collaboration_mode_field normalized in
  let normalized = normalize_multi_agent_mode_field normalized in
  match J.find "thread" normalized with
  | Some thread ->
      let* thread = W.thread_of_json thread in
      Ok (set_field normalized "thread" thread)
  | None -> Error "missing field `thread`"

let thread_start_response_specs =
  thread_lifecycle_response_specs ~isolated:true ~collaboration:false
    ~page:false

let thread_start_response_of_json json =
  thread_lifecycle_response_of_json thread_start_response_specs json

let thread_start_response_to_json = thread_start_response_of_json

let thread_fork_response_specs =
  thread_lifecycle_response_specs ~isolated:false ~collaboration:false
    ~page:false

let thread_fork_response_of_json json =
  thread_lifecycle_response_of_json thread_fork_response_specs json

let thread_fork_response_to_json = thread_fork_response_of_json

(* instruction_source_path_uris: parse valid absolute
   instruction source paths, omit malformed legacy values
   (fail open). *)
let instruction_source_path_uris sources =
  List.filter_map
    (fun source ->
      match
        Path_uri.legacy_app_path_string_to_inferred_path_uri
          (Path_uri.legacy_app_path_string_from_string source)
      with
      | Some uri -> Some (Path_uri.path_uri_to_string uri)
      | None -> None)
    sources

let response_instruction_source_path_uris response =
  match J.find "instructionSources" response with
  | Some (J.Array items) ->
      instruction_source_path_uris
        (List.filter_map J.as_string items)
  | _ -> []

(* ---- ThreadSortKey ---- *)

let thread_sort_key_variants =
  [ "created_at"; "updated_at"; "recency_at"; "section_position" ]

let thread_sort_key_to_json = function
  | "createdAt" -> Ok (J.String "created_at")
  | "updatedAt" -> Ok (J.String "updated_at")
  | "recencyAt" -> Ok (J.String "recency_at")
  | "sectionPosition" -> Ok (J.String "section_position")
  | other -> Error ("unknown variant `" ^ other ^ "`")

let thread_sort_key_of_json = function
  | J.String value when List.mem value thread_sort_key_variants ->
      Ok (J.String value)
  | J.String other -> Error ("unknown variant `" ^ other ^ "`")
  | _ -> Error "invalid type, expected a string"

(* ---- CyberAccessProgram / ModelAccessPrograms ---- *)

let cyber_access_program_map =
  [ ("standard", "standard"); ("daybreakBlue", "daybreak_blue");
    ("daybreakRed", "daybreak_red") ]

let cyber_access_program_of_json = function
  | J.String value when List.mem_assoc value cyber_access_program_map ->
      Ok (J.String value)
  | J.String other -> Error ("unknown variant `" ^ other ^ "`")
  | _ -> Error "invalid type, expected a string"

let cyber_access_program_to_json = cyber_access_program_of_json

let cyber_access_program_to_core value =
  match List.assoc_opt value cyber_access_program_map with
  | Some core -> Ok (J.String core)
  | None -> Error ("unknown variant `" ^ value ^ "`")

let cyber_access_program_of_core value =
  let rec find = function
    | [] -> Error ("unknown variant `" ^ value ^ "`")
    | (app, core) :: _ when core = value -> Ok (J.String app)
    | _ :: rest -> find rest
  in
  find cyber_access_program_map

(* DaybreakAvailability: #[serde(other)] Default on both
   sides; core snake_case, app-server camelCase. *)
let daybreak_availability_map =
  [ ("available", "available");
    ("enrollmentRequired", "enrollment_required");
    ("unavailableForModel", "unavailable_for_model");
    ("default", "default") ]

let daybreak_availability_of_app = function
  | J.String value -> (
      match List.assoc_opt value daybreak_availability_map with
      | Some _ -> J.String value
      | None -> J.String "default")
  | _ -> J.String "default"

let daybreak_availability_of_core = function
  | J.String value ->
      let rec find = function
        | [] -> J.String "default"
        | (app, core) :: _ when core = value -> J.String app
        | _ :: rest -> find rest
      in
      find daybreak_availability_map
  | _ -> J.String "default"

let model_access_programs_specs =
  [ W.req "cyber"; W.def "daybreakAvailability" (J.String "default") ]

let model_access_programs_of_json json =
  let* normalized = W.normalize_specs model_access_programs_specs json in
  match J.find "cyber" normalized with
  | Some (J.Array items) ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | item :: rest ->
            let* program = cyber_access_program_of_json item in
            go (program :: acc) rest
      in
      let* cyber = go [] items in
      Ok
        (set_field
           (set_field normalized "cyber" (J.Array cyber))
           "daybreakAvailability"
           (daybreak_availability_of_app
              (match J.find "daybreakAvailability" normalized with
               | Some value -> value
               | None -> J.String "default")))
  | _ -> Error "invalid type for cyber, expected a sequence"

let model_access_programs_to_json = model_access_programs_of_json

(* Core ModelAccessPrograms deserialize keeps known cyber
   programs and drops unknown ones (recording
   has_unknown_cyber_programs, serde-skipped); availability
   defaults and unknown values read as Default. *)
let core_model_access_programs_of_json json =
  (* AdvertisedPrograms derived struct: duplicate known
     fields error, cyber elements are Vec<String> (a
     non-string element errors, an unknown program string
     is dropped), and serde other absorbs only unknown
     daybreak strings, never a wrong type. *)
  let* () =
    check_no_duplicates json [ "cyber"; "daybreak_availability" ]
  in
  match J.find "cyber" json with
  | Some (J.Array items) ->
      if not (List.for_all is_string items) then
        Error "invalid type for cyber, expected a sequence of strings"
      else
        let cyber =
          List.filter_map
            (fun item ->
              match item with
              | J.String value -> (
                  match cyber_access_program_of_core value with
                  | Ok _ -> Some (J.String value)
                  | Error _ -> None)
              | _ -> None)
            items
        in
        let* availability =
          match J.find "daybreak_availability" json with
          | None -> Ok "default"
          | Some (J.String _ as value) ->
              Ok
                (match daybreak_availability_of_core value with
                 | J.String app -> (
                     match
                       List.assoc_opt app daybreak_availability_map
                     with
                     | Some core -> core
                     | None -> "default")
                 | _ -> "default")
          | Some _ ->
              Error
                "invalid type for daybreak_availability, expected a \
                 string"
        in
        Ok
          (J.Object
             [ ("cyber", J.Array cyber);
               ("daybreak_availability", J.String availability) ])
  | Some _ -> Error "invalid type for cyber, expected a sequence"
  | None -> Error "missing field `cyber`"

let core_model_access_programs_to_json =
  core_model_access_programs_of_json

let model_access_programs_of_core core =
  let* core = core_model_access_programs_of_json core in
  let cyber =
    match J.find "cyber" core with
    | Some (J.Array items) ->
        List.filter_map
          (fun item ->
            match item with
            | J.String value -> (
                match cyber_access_program_of_core value with
                | Ok program -> Some program
                | Error _ -> None)
            | _ -> None)
          items
    | _ -> []
  in
  Ok
    (J.Object
       [ ("cyber", J.Array cyber);
         ( "daybreakAvailability",
           daybreak_availability_of_core
             (match J.find "daybreak_availability" core with
              | Some value -> value
              | None -> J.String "default") ) ])

let core_model_access_programs_of_model_access_programs app =
  let* app = model_access_programs_of_json app in
  let cyber =
    match J.find "cyber" app with
    | Some (J.Array items) ->
        List.filter_map
          (fun item ->
            match item with
            | J.String value -> (
                match cyber_access_program_to_core value with
                | Ok program -> Some program
                | Error _ -> None)
            | _ -> None)
          items
    | _ -> []
  in
  let availability =
    match J.find "daybreakAvailability" app with
    | Some (J.String value) -> (
        match List.assoc_opt value daybreak_availability_map with
        | Some core -> core
        | None -> "default")
    | _ -> "default"
  in
  Ok
    (J.Object
       [ ("cyber", J.Array cyber);
         ("daybreak_availability", J.String availability) ])

(* ---- turn environments ---- *)

let turn_environment_params_specs =
  [ W.req "environmentId"; W.req "cwd"; W.opt "runtimeWorkspaceRoots" ]

let turn_environment_params_of_json json =
  let* normalized = W.normalize_specs turn_environment_params_specs json in
  let* () =
    validate_all
      [ validate_req_string_field normalized "environmentId";
        validate_req_string_field normalized "cwd";
        validate_string_list_field normalized "runtimeWorkspaceRoots" ]
  in
  Ok normalized

let normalize_environments_field json =
  match J.find "environments" json with
  | None | Some J.Null -> Ok json
  | Some (J.Array items) ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | item :: rest ->
            let* normalized = turn_environment_params_of_json item in
            go (normalized :: acc) rest
      in
      let* normalized = go [] items in
      Ok (set_field json "environments" (J.Array normalized))
  | Some _ -> Error "invalid type for environments, expected a sequence"

(* ---- thread/turn start + settings update params ---- *)

(* Unit-test round 17: dynamicTools deserialize through
   normalize_dynamic_tool_specs upstream (canonical and legacy
   flat formats, never mixed), so a forged tool spec must
   error instead of being kept as typed wire; the normalized
   canonical form is what renders. *)
let normalize_dynamic_tools_field json =
  match J.find "dynamicTools" json with
  | None | Some J.Null -> Ok json
  | Some (J.Array values) -> (
      match Proto.normalize_dynamic_tool_specs values with
      | Ok specs ->
          Ok
            (set_field json "dynamicTools"
               (J.Array (List.map Proto.dynamic_tool_spec_to_json specs)))
      | Error e -> Error e)
  | Some _ -> Error "invalid type for dynamicTools, expected a sequence"

(* SelectedCapabilityRoot (capabilities.rs): id plus the
   internally tagged environment location; a forged root must
   not select capabilities from a fabricated environment. *)
let normalize_selected_capability_roots_field json =
  let root_of_json = function
    | J.Object _ as root ->
        let* () = check_no_duplicates root [ "id"; "location" ] in
        let* () = validate_req_string_field root "id" in
        (match J.find "location" root with
         | Some (J.Object _ as location) ->
             let* () =
               check_no_duplicates location
                 [ "type"; "environmentId"; "path" ]
             in
             let* () =
               match J.find "type" location with
               | Some (J.String "environment") -> Ok ()
               | Some (J.String other) ->
                   Error ("unknown variant `" ^ other ^ "`")
               | Some _ -> Error "invalid type for type, expected a string"
               | None -> Error "missing field `type`"
             in
             let* () =
               validate_req_string_field location "environmentId"
             in
             let* () = validate_req_string_field location "path" in
             Ok
               (J.Object
                  [ ("id", Option.get (J.find "id" root));
                    ( "location",
                      J.Object
                        [ ("type", J.String "environment");
                          ( "environmentId",
                            Option.get
                              (J.find "environmentId" location) );
                          ("path", Option.get (J.find "path" location)) ]
                    ) ])
         | Some _ -> Error "invalid type for location, expected struct"
         | None -> Error "missing field `location`")
    | _ -> Error "invalid type for selectedCapabilityRoots, expected struct"
  in
  match J.find "selectedCapabilityRoots" json with
  | None | Some J.Null -> Ok json
  | Some (J.Array roots) ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | root :: rest ->
            let* normalized = root_of_json root in
            go (normalized :: acc) rest
      in
      let* normalized = go [] roots in
      Ok (set_field json "selectedCapabilityRoots" (J.Array normalized))
  | Some _ ->
      Error "invalid type for selectedCapabilityRoots, expected a sequence"

let thread_start_params_of_json json =
  let* normalized = W.thread_start_params_of_json json in
  let* () = validate_multi_agent_mode normalized in
  let* normalized =
    normalize_environments_field
      (normalize_multi_agent_mode_field normalized)
  in
  let* normalized = normalize_dynamic_tools_field normalized in
  normalize_selected_capability_roots_field normalized

let thread_start_params_to_json = thread_start_params_of_json

(* ThreadResumeParams history is Vec<ResponseItem>: every item
   must decode through the strict ResponseItem form, so a
   forged history cannot fabricate a resumed conversation. *)
let thread_resume_params_of_json json =
  let* normalized = W.thread_resume_params_of_json json in
  match J.find "history" normalized with
  | None | Some J.Null -> Ok normalized
  | Some (J.Array items) ->
      let rec go = function
        | [] -> Ok normalized
        | item :: rest -> (
            match Models.response_item_of_json item with
            | Ok _ -> go rest
            | Error e -> Error e)
      in
      go items
  | Some _ -> Error "invalid type for history, expected a sequence"

let thread_resume_params_to_json = thread_resume_params_of_json

let turn_start_params_of_json json =
  let* normalized = W.turn_start_params_of_json json in
  let* () = validate_multi_agent_mode normalized in
  let* () =
    W.validate_enum_field normalized "cyberAccessProgram"
      (List.map fst cyber_access_program_map)
  in
  normalize_environments_field (normalize_multi_agent_mode_field normalized)

let turn_start_params_to_json = turn_start_params_of_json

let thread_settings_update_params_specs =
  [ W.req "threadId"; W.opt "disabledPluginIds"; W.opt "cwd";
    W.opt "environments"; W.opt "approvalPolicy";
    W.opt "approvalsReviewer"; W.opt "sandboxPolicy";
    W.opt "permissions"; W.opt "model";
    W.double_opt "serviceTier"; W.opt "effort"; W.opt "summary";
    W.opt "collaborationMode"; W.opt "multiAgentMode";
    W.opt "personality" ]

let thread_settings_update_params_of_json json =
  let* normalized =
    W.normalize_specs thread_settings_update_params_specs json
  in
  let* () =
    validate_all
      [ validate_req_string_field normalized "threadId";
        validate_string_list_field normalized "disabledPluginIds";
        validate_opt_string_field normalized "cwd";
        validate_opt_ask_for_approval_field normalized "approvalPolicy";
        validate_opt_sandbox_field normalized "sandboxPolicy";
        validate_opt_string_field normalized "permissions";
        validate_opt_string_field normalized "model";
        validate_opt_string_field normalized "serviceTier";
        validate_opt_string_field normalized "effort";
        W.validate_enum_field normalized "summary"
          [ "auto"; "concise"; "detailed"; "none" ];
        W.validate_enum_field normalized "personality"
          [ "none"; "friendly"; "pragmatic" ];
        validate_multi_agent_mode normalized ]
  in
  let* normalized =
    normalize_approvals_reviewer_field normalized "approvalsReviewer"
  in
  let* normalized = normalize_collaboration_mode_field normalized in
  normalize_environments_field (normalize_multi_agent_mode_field normalized)

let thread_settings_update_params_to_json =
  thread_settings_update_params_of_json

(* Field-level experimental gates, in declaration order.
   A bool gate fires only when true; an Option gate fires
   when present non-null; approvalPolicy is nested (only
   the granular variant is experimental). *)
let experimental_reason_of_fields json fields =
  let rec go = function
    | [] -> None
    | (name, reason, kind) :: rest ->
        let fires =
          match kind with
          | `Bool_true -> present_true json name
          | `Present -> present_non_null json name
          | `Granular -> granular_approval_present json name
        in
        if fires then Some reason else go rest
  in
  go fields

let thread_start_params_experimental_reason json =
  experimental_reason_of_fields json
    [ ("useSearchMcp", "thread/start.useSearchMcp", `Present);
      ( "allowProviderModelFallback",
        "thread/start.allowProviderModelFallback", `Bool_true );
      ( "disableImplicitProjectTrust",
        "thread/start.disableImplicitProjectTrust", `Bool_true );
      ( "runtimeWorkspaceRoots", "thread/start.runtimeWorkspaceRoots",
        `Present );
      ("approvalPolicy", "askForApproval.granular", `Granular);
      ("permissions", "thread/start.permissions", `Present);
      ("multiAgentMode", "thread/start.multiAgentMode", `Present);
      ("historyMode", "thread/start.historyMode", `Present);
      ("projectId", "thread/start.projectId", `Present);
      ("daybreakEnabled", "thread/start.daybreakEnabled", `Present);
      ( "daybreakProgramPropagationEnrolled",
        "thread/start.daybreakProgramPropagationEnrolled", `Present );
      ("environments", "thread/start.environments", `Present);
      ( "isolatedDynamicTools", "thread/start.isolatedDynamicTools",
        `Bool_true );
      ("dynamicTools", "thread/start.dynamicTools", `Present);
      ( "selectedCapabilityRoots",
        "thread/start.selectedCapabilityRoots", `Present );
      ( "mockExperimentalField", "thread/start.mockExperimentalField",
        `Present );
      ( "experimentalRawEvents", "thread/start.experimentalRawEvents",
        `Bool_true ) ]

let turn_start_params_experimental_reason json =
  experimental_reason_of_fields json
    [ ( "responsesapiClientMetadata",
        "turn/start.responsesapiClientMetadata", `Present );
      ( "responsesapiClientMetadataPatch",
        "turn/start.responsesapiClientMetadataPatch", `Present );
      ("additionalContext", "turn/start.additionalContext", `Present);
      ("environments", "turn/start.environments", `Present);
      ( "runtimeWorkspaceRoots", "turn/start.runtimeWorkspaceRoots",
        `Present );
      ("approvalPolicy", "askForApproval.granular", `Granular);
      ("permissions", "turn/start.permissions", `Present);
      ("collaborationMode", "turn/start.collaborationMode", `Present);
      ("multiAgentMode", "turn/start.multiAgentMode", `Present);
      ("cyberAccessProgram", "turn/start.cyberAccessProgram", `Present) ]

let thread_settings_update_params_experimental_reason json =
  experimental_reason_of_fields json
    [ ( "environments", "thread/settings/update.environments",
        `Present );
      ("approvalPolicy", "askForApproval.granular", `Granular);
      ("permissions", "thread/settings/update.permissions", `Present);
      ( "collaborationMode",
        "thread/settings/update.collaborationMode", `Present );
      ( "multiAgentMode", "thread/settings/update.multiAgentMode",
        `Present ) ]

(* ---- realtime params / item ---- *)

let conversation_text_role_variants = [ "user"; "developer"; "assistant" ]

let thread_realtime_append_text_params_specs =
  [ W.req "threadId"; W.req "text";
    W.def "role" (J.String "user") ]

let thread_realtime_append_text_params_of_json json =
  let* normalized =
    W.normalize_specs thread_realtime_append_text_params_specs json
  in
  let* () =
    validate_all
      [ validate_req_string_field normalized "threadId";
        validate_req_string_field normalized "text";
        W.validate_enum_field normalized "role"
          conversation_text_role_variants ]
  in
  Ok normalized

let thread_realtime_append_text_params_to_json =
  thread_realtime_append_text_params_of_json

let thread_realtime_initial_item_specs =
  [ W.req "role"; W.req "text" ]

let thread_realtime_start_params_specs =
  [ W.req "threadId"; W.opt "clientManagedHandoffs";
    W.opt "delegationAckFiller";
    W.opt "flushTranscriptTailOnSessionEnd";
    W.opt "codexResponsesAsItems"; W.opt "codexResponseItemPrefix";
    W.opt "codexResponseHandoffMode";
    W.bool_skip "backendReasoningStatus";
    W.opt "codexResponseHandoffChannelPrefixes"; W.opt "model";
    W.req "outputModality"; W.opt "includeStartupContext";
    W.opt "initialItems"; W.opt "realtimeStartInstructions";
    W.opt "realtimeEndInstructions"; W.double_opt "prompt";
    W.opt "realtimeSessionId"; W.opt "voiceSessionId";
    W.opt "transport"; W.opt "version" ]


(* ThreadRealtimeStartTransport: internally tagged;
   variant-foreign fields are dropped. *)
let normalize_realtime_transport_field json =
  match J.find "transport" json with
  | None | Some J.Null -> Ok json
  | Some (J.Object _ as transport) ->
      let* () =
        check_no_duplicates transport
          [ "type"; "sdp"; "callId"; "useVoiceBackendObserver" ]
      in
      let* normalized =
        match J.find "type" transport with
        | Some (J.String "websocket") ->
            Ok (J.Object [ ("type", J.String "websocket") ])
        | Some (J.String "webrtc") ->
            let* () = validate_req_string_field transport "sdp" in
            Ok
              (J.Object
                 [ ("type", J.String "webrtc");
                   ("sdp", Option.get (J.find "sdp" transport)) ])
        | Some (J.String "existingCall") ->
            let* () = validate_req_string_field transport "callId" in
            let* observer =
              match J.find "useVoiceBackendObserver" transport with
              | None | Some (J.Bool false) -> Ok []
              | Some (J.Bool true) ->
                  Ok [ ("useVoiceBackendObserver", J.Bool true) ]
              | Some _ ->
                  Error
                    "invalid type for useVoiceBackendObserver, \
                     expected a boolean"
            in
            Ok
              (J.Object
                 ([ ("type", J.String "existingCall");
                    ("callId", Option.get (J.find "callId" transport)) ]
                 @ observer))
        | Some (J.String other) ->
            Error ("unknown variant `" ^ other ^ "`")
        | Some _ -> Error "invalid type for type, expected a string"
        | None -> Error "missing field `type`"
      in
      Ok (set_field json "transport" normalized)
  | Some _ -> Error "invalid type for transport, expected struct"

let thread_realtime_start_params_of_json json =
  let* normalized =
    W.normalize_specs thread_realtime_start_params_specs json
  in
  let* () =
    validate_all
      ([ validate_req_string_field normalized "threadId";
         W.validate_enum_field normalized "outputModality"
           [ "text"; "audio" ];
         W.validate_enum_field normalized "codexResponseHandoffMode"
           [ "thinking"; "commentary"; "bemTags" ];
         W.validate_enum_field normalized "version"
           [ "v1"; "v2"; "v3" ];
         validate_opt_string_field normalized "prompt" ]
      @ List.map (validate_opt_bool_field normalized)
          [ "clientManagedHandoffs"; "delegationAckFiller";
            "flushTranscriptTailOnSessionEnd"; "codexResponsesAsItems";
            "includeStartupContext" ]
      @ List.map (validate_opt_string_field normalized)
          [ "codexResponseItemPrefix"; "model";
            "realtimeStartInstructions"; "realtimeEndInstructions";
            "realtimeSessionId"; "voiceSessionId" ])
  in
  let* normalized =
    normalize_btree_map_field normalized
      "codexResponseHandoffChannelPrefixes"
      (function
        | J.Array items -> List.for_all is_string items | _ -> false)
  in
  let* normalized = normalize_realtime_transport_field normalized in
  match J.find "initialItems" normalized with
  | None | Some J.Null -> Ok normalized
  | Some (J.Array items) ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | item :: rest ->
            let* item =
              W.normalize_specs thread_realtime_initial_item_specs item
            in
            let* () =
              validate_all
                [ validate_req_string_field item "text";
                  W.validate_enum_field item "role"
                    conversation_text_role_variants ]
            in
            go (item :: acc) rest
      in
      let* items = go [] items in
      Ok (set_field normalized "initialItems" (J.Array items))
  | Some _ -> Error "invalid type for initialItems, expected a sequence"

let thread_realtime_start_params_to_json =
  thread_realtime_start_params_of_json

(* ThreadRealtimeItem: id + realtimeSessionId +
   observedAtMs (skip-none) flattened over the tagged
   content variants. *)
let thread_realtime_item_content_specs = function
  | "realtimeSessionStarted" -> Some []
  | "frame" -> Some [ W.req "channels" ]
  | "transcriptSegment" -> Some [ W.req "role"; W.req "text" ]
  | "bemItemPromoted" ->
      Some [ W.req "turnId"; W.req "itemId"; W.req "presentation" ]
  | "realtimeSessionClosed" -> Some [ W.req "outcome" ]
  | "turnInputAccepted" ->
      Some
        [ W.req "handoffId"; W.req "turnId"; W.req "mode";
          W.req "sourceEventIds"; W.req "inputItemId"; W.req "input" ]
  | "sessionInputSaved" ->
      Some
        [ W.req "reason"; W.req "sourceEventIds";
          W.req "inputItemId"; W.req "input" ]
  | _ -> None

let validate_bem_presentation value =
  match value with
  | J.Object _ ->
      let* () = check_no_duplicates value [ "type"; "index" ] in
      (match J.find "type" value with
       | Some (J.String ("wholeItem" | "inlineMarkdown" as kind)) ->
           Ok (J.Object [ ("type", J.String kind) ])
       | Some (J.String "inlineVisualization") -> (
           match J.find "index" value with
           | Some (J.Number text)
             when is_unsigned_text_within "4294967295" text ->
               Ok
                 (J.Object
                    [ ("type", J.String "inlineVisualization");
                      ("index", J.Number text) ])
           | Some _ -> Error "invalid type for index, expected u32"
           | None -> Error "missing field `index`")
       | Some (J.String other) ->
           Error ("unknown variant `" ^ other ^ "`")
       | Some _ -> Error "invalid type for type, expected a string"
       | None -> Error "missing field `type`")
  | _ -> Error "invalid type for presentation, expected struct"

let validate_frame_channels value =
  match value with
  | J.Object _ ->
      let* () = check_no_duplicates value [ "voice_transcript" ] in
      (match J.find "voice_transcript" value with
       | Some (J.Object _ as transcript) ->
           let* () =
             check_no_duplicates transcript [ "role"; "text" ]
           in
           let* () =
             validate_all
               [ W.validate_enum_field transcript "role"
                   [ "user"; "assistant" ];
                 (match J.find "role" transcript with
                  | Some _ -> Ok ()
                  | None -> Error "missing field `role`");
                 validate_req_string_field transcript "text" ]
           in
           Ok
             (J.Object
                [ ( "voice_transcript",
                    J.Object
                      [ ("role", Option.get (J.find "role" transcript));
                        ("text", Option.get (J.find "text" transcript))
                      ] ) ])
       | Some _ ->
           Error "invalid type for voice_transcript, expected struct"
       | None -> Error "missing field `voice_transcript`")
  | _ -> Error "invalid type for channels, expected struct"

let thread_realtime_item_of_json json =
  match J.opt_string json "type" with
  | Some kind -> (
      match thread_realtime_item_content_specs kind with
      | Some content_specs ->
          let specs =
            [ W.req "id"; W.req "realtimeSessionId";
              W.opt_skip "observedAtMs"; W.req "type" ]
            @ content_specs
          in
          let* normalized = W.normalize_specs specs json in
          let* () =
            validate_all
              [ validate_req_string_field normalized "id";
                validate_req_string_field normalized "realtimeSessionId";
                validate_opt_i64_field normalized "observedAtMs" ]
          in
          (match kind with
           | "transcriptSegment" ->
               let* () =
                 validate_all
                   [ W.validate_enum_field normalized "role"
                       [ "user"; "assistant" ];
                     validate_req_string_field normalized "text" ]
               in
               Ok normalized
           | "frame" ->
               let* channels =
                 validate_frame_channels
                   (Option.get (J.find "channels" normalized))
               in
               Ok (set_field normalized "channels" channels)
           | "bemItemPromoted" ->
               let* () =
                 validate_all
                   [ validate_req_string_field normalized "turnId";
                     validate_req_string_field normalized "itemId" ]
               in
               let* presentation =
                 validate_bem_presentation
                   (Option.get (J.find "presentation" normalized))
               in
               Ok (set_field normalized "presentation" presentation)
           | "realtimeSessionClosed" ->
               let* () =
                 W.validate_enum_field normalized "outcome"
                   [ "ended"; "failed" ]
               in
               Ok normalized
           | "turnInputAccepted" ->
               let* () =
                 validate_all
                   [ validate_req_string_field normalized "handoffId";
                     validate_req_string_field normalized "turnId";
                     W.validate_enum_field normalized "mode"
                       [ "start"; "steer" ];
                     validate_req_string_list_field normalized
                       "sourceEventIds";
                     validate_req_string_field normalized "inputItemId";
                     validate_req_string_field normalized "input" ]
               in
               Ok normalized
           | "sessionInputSaved" ->
               let* () =
                 validate_all
                   [ W.validate_enum_field normalized "reason"
                       [ "chunk"; "sessionEnd" ];
                     validate_req_string_list_field normalized
                       "sourceEventIds";
                     validate_req_string_field normalized "inputItemId";
                     validate_req_string_field normalized "input" ]
               in
               Ok normalized
           | _ -> Ok normalized)
      | None -> Error ("unknown variant `" ^ kind ^ "`"))
  | None -> Error "missing field `type`"

let thread_realtime_item_to_json = thread_realtime_item_of_json

(* ---- ToolRequestUserInputParams ---- *)

let tool_request_user_input_option_specs =
  [ W.req "label"; W.req "description" ]

let tool_request_user_input_question_specs =
  [ W.req "id"; W.req "header"; W.req "question";
    W.bool_def "isOther"; W.bool_def "isSecret"; W.opt "options" ]

let tool_request_user_input_question_of_json json =
  let* normalized =
    W.normalize_specs tool_request_user_input_question_specs json
  in
  let* () =
    validate_all
      [ validate_req_string_field normalized "id";
        validate_req_string_field normalized "header";
        validate_req_string_field normalized "question" ]
  in
  match J.find "options" normalized with
  | None | Some J.Null -> Ok normalized
  | Some (J.Array items) ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | item :: rest ->
            let* option =
              W.normalize_specs tool_request_user_input_option_specs item
            in
            let* () =
              validate_all
                [ validate_req_string_field option "label";
                  validate_req_string_field option "description" ]
            in
            go (option :: acc) rest
      in
      let* options = go [] items in
      Ok (set_field normalized "options" (J.Array options))
  | Some _ -> Error "invalid type for options, expected a sequence"

(* Legacy payloads without isBlocking read as blocking. *)
let tool_request_user_input_params_specs =
  [ W.req "threadId"; W.req "turnId"; W.req "itemId";
    W.req "questions"; W.def "isBlocking" (J.Bool true);
    W.opt "autoResolutionMs" ]

let tool_request_user_input_params_of_json json =
  let* normalized =
    W.normalize_specs tool_request_user_input_params_specs json
  in
  (* Wire isBlocking is Option<bool>: absent or null both
     read as blocking true. *)
  let* normalized =
    match J.find "isBlocking" normalized with
    | Some (J.Bool _) -> Ok normalized
    | Some J.Null ->
        Ok (set_field normalized "isBlocking" (J.Bool true))
    | Some _ ->
        Error "invalid type for isBlocking, expected a boolean"
    | None -> Ok normalized
  in
  let* () =
    validate_all
      [ validate_req_string_field normalized "threadId";
        validate_req_string_field normalized "turnId";
        validate_req_string_field normalized "itemId";
        validate_opt_u64_field normalized "autoResolutionMs" ]
  in
  match J.find "questions" normalized with
  | Some (J.Array items) ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | item :: rest ->
            let* question =
              tool_request_user_input_question_of_json item
            in
            go (question :: acc) rest
      in
      let* questions = go [] items in
      Ok (set_field normalized "questions" (J.Array questions))
  | _ -> Error "invalid type for questions, expected a sequence"

let tool_request_user_input_params_to_json =
  tool_request_user_input_params_of_json

(* ---- feedback save ---- *)

let feedback_params_specs =
  [ W.req "classification"; W.opt "reason"; W.opt "threadId";
    W.bool_skip "includeLogs"; W.opt "extraLogFiles"; W.opt "tags" ]

(* savePath is a LegacyAppPathString: native spelling is
   preserved verbatim, host validation happens later. *)
let feedback_save_params_specs =
  feedback_params_specs @ [ W.req "savePath" ]

let feedback_save_params_of_json json =
  let* normalized = W.normalize_specs feedback_save_params_specs json in
  let* () =
    validate_all
      [ validate_req_string_field normalized "classification";
        validate_opt_string_field normalized "reason";
        validate_opt_string_field normalized "threadId";
        validate_string_list_field normalized "extraLogFiles" ]
  in
  let* normalized =
    normalize_btree_map_field normalized "tags" is_string
  in
  match J.find "savePath" normalized with
  | Some (J.String _) -> Ok normalized
  | _ -> Error "invalid type for savePath, expected a string"

let feedback_save_params_to_json = feedback_save_params_of_json

let feedback_save_response_specs =
  [ W.req "savedPath"; W.req "threadId"; W.opt "promptHash" ]

let feedback_save_response_of_json json =
  let* normalized =
    W.normalize_specs feedback_save_response_specs json
  in
  let* () =
    validate_all
      [ validate_req_string_field normalized "threadId";
        validate_opt_string_field normalized "promptHash" ]
  in
  match J.find "savedPath" normalized with
  | Some (J.String _) -> Ok normalized
  | _ -> Error "invalid type for savedPath, expected a string"

let feedback_save_response_to_json = feedback_save_response_of_json
