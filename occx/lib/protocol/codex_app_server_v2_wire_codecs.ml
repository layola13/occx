(* App-server v2 wire codecs (completeness round 15, 2026-12-25),
   semantic 1:1 for the protocol/v2 surface its unit tests
   exercise (first 50 cases of protocol/v2/tests.rs, upstream
   52baeae): managed-hooks requirements, MCP oauth login and
   external-agent-config detect responses, background-terminal
   list, ThreadSource / ApprovalsReviewer scalar labels, Turn
   items-view default, turns/items list params+pages, thread
   resume params/response, thread list filters, thread sections,
   collab agent state, external-agent-config migration items,
   command/permissions approval params and responses with the
   AdditionalFileSystemPermissions <-> core FileSystemPermissions
   conversions, permission-profile id selection on
   thread/start|resume|fork, turn/start and command/exec,
   empty-path-as-none, fs params/responses/notification,
   thread shell command, and command/exec + process/spawn
   params (double-option limits distinguish omitted/null/value).
   Modelled deltas, as in prior rounds: a typed value is its
   normalized camelCase wire JSON (Option fields render null
   unless skip_serializing_if, bool defaults skip when false,
   serde defaults fill on decode, unknown fields are dropped
   as serde ignores them except on deny_unknown_fields types);
   core permission values are the typed records below over
   Codex_path_uri.path_uri, mirroring core FileSystemPath.
   ococ overlap (registered only, per standing rule): ococ has
   no codex app-server v2 wire surface; nothing reused. *)

module J = Codex_json
module Path_uri = Codex_path_uri

let ( let* ) = Result.bind

(* ---- field specs: serde field rules ---- *)

type field_kind =
  | Required
  | Optional_null (* Option<T>: missing -> None -> null *)
  | Optional_skip (* skip_serializing_if Option::is_none *)
  | Bool_default_skip_false
  | Bool_default
  | Default_value of J.t
  | Double_option_skip (* Option<Option<T>>: absent omitted *)
  | Vec_skip_empty (* default + skip_serializing_if Vec::is_empty *)
  | Nested_required of field_spec list
  | Nested_optional of field_spec list (* Option<struct> -> null *)
  | Nested_skip of field_spec list
  | Array_required of field_spec list
  | Array_default of field_spec list
  | Custom of (J.t option -> (J.t option, string) result)

and field_spec = { fs_name : string; fs_kind : field_kind }

let req name = { fs_name = name; fs_kind = Required }
let opt name = { fs_name = name; fs_kind = Optional_null }
let opt_skip name = { fs_name = name; fs_kind = Optional_skip }
let bool_skip name = { fs_name = name; fs_kind = Bool_default_skip_false }
let bool_def name = { fs_name = name; fs_kind = Bool_default }
let def name value = { fs_name = name; fs_kind = Default_value value }
let double_opt name = { fs_name = name; fs_kind = Double_option_skip }
let vec_skip_empty name = { fs_name = name; fs_kind = Vec_skip_empty }
let nested_req name specs = { fs_name = name; fs_kind = Nested_required specs }
let nested_opt name specs = { fs_name = name; fs_kind = Nested_optional specs }
let nested_skip name specs = { fs_name = name; fs_kind = Nested_skip specs }
let array_req name specs = { fs_name = name; fs_kind = Array_required specs }
let array_def name specs = { fs_name = name; fs_kind = Array_default specs }
let custom name f = { fs_name = name; fs_kind = Custom f }

let fields_of = function J.Object fields -> fields | _ -> []

let rec normalize_specs specs json =
  match json with
  | J.Object fields ->
      let rec go acc = function
        | [] -> Ok (J.Object (List.rev acc))
        | spec :: rest -> (
            (* serde derived structs error on duplicate known
               fields; unknown fields stay ignored. *)
            let occurrences =
              List.length
                (List.filter (fun (k, _) -> k = spec.fs_name) fields)
            in
            if occurrences > 1 then
              Error ("duplicate field `" ^ spec.fs_name ^ "`")
            else
            let present = List.assoc_opt spec.fs_name fields in
            let emit value = go ((spec.fs_name, value) :: acc) rest in
            let omit () = go acc rest in
            let missing () =
              Error ("missing field `" ^ spec.fs_name ^ "`")
            in
            let map_array inner items =
              let rec map_items acc = function
                | [] -> Ok (List.rev acc)
                | item :: tl ->
                    let* normalized = normalize_specs inner item in
                    map_items (normalized :: acc) tl
              in
              map_items [] items
            in
            match (spec.fs_kind, present) with
            | Required, None -> missing ()
            | Required, Some J.Null ->
                Error ("invalid type: null for " ^ spec.fs_name)
            | Required, Some value -> emit value
            | Optional_null, None -> emit J.Null
            | Optional_null, Some value -> emit value
            | Optional_skip, (None | Some J.Null) -> omit ()
            | Optional_skip, Some value -> emit value
            | Bool_default_skip_false, (None | Some (J.Bool false)) -> omit ()
            | Bool_default_skip_false, Some (J.Bool true as value) ->
                emit value
            | Bool_default_skip_false, Some _ ->
                Error ("invalid type: expected bool for " ^ spec.fs_name)
            | Bool_default, None -> emit (J.Bool false)
            | Bool_default, Some (J.Bool _ as value) -> emit value
            | Bool_default, Some _ ->
                Error ("invalid type: expected bool for " ^ spec.fs_name)
            | Default_value value, None -> emit value
            (* A Null default marks a default-Option field, which
               may be null; a vec / string / enum default is a
               non-Option serde-default field, so a present
               spelling must keep that shape (null included). *)
            | Default_value J.Null, Some value -> emit value
            | Default_value (J.Array _), Some (J.Array _ as value) ->
                emit value
            | Default_value (J.Array _), Some _ ->
                Error ("invalid type: expected array for " ^ spec.fs_name)
            | Default_value (J.String _), Some (J.String _ as value) ->
                emit value
            | Default_value (J.String _), Some _ ->
                Error ("invalid type: expected string for " ^ spec.fs_name)
            | Default_value _, Some value -> emit value
            | Double_option_skip, None -> omit ()
            | Double_option_skip, Some value -> emit value
            | Vec_skip_empty, (None | Some (J.Array [])) -> omit ()
            | Vec_skip_empty, Some (J.Array _ as value) -> emit value
            | Vec_skip_empty, Some _ ->
                Error ("invalid type: expected array for " ^ spec.fs_name)
            | Nested_required _, None -> missing ()
            | Nested_required inner, Some value ->
                let* normalized = normalize_specs inner value in
                emit normalized
            | Nested_optional _, (None | Some J.Null) -> emit J.Null
            | Nested_optional inner, Some value ->
                let* normalized = normalize_specs inner value in
                emit normalized
            | Nested_skip _, (None | Some J.Null) -> omit ()
            | Nested_skip inner, Some value ->
                let* normalized = normalize_specs inner value in
                emit normalized
            | Array_required _, None -> missing ()
            | Array_required inner, Some (J.Array items) ->
                let* normalized = map_array inner items in
                emit (J.Array normalized)
            | Array_required _, Some _ ->
                Error ("invalid type for " ^ spec.fs_name)
            | Array_default _, None -> emit (J.Array [])
            | Array_default inner, Some (J.Array items) ->
                let* normalized = map_array inner items in
                emit (J.Array normalized)
            | Array_default _, Some _ ->
                Error ("invalid type for " ^ spec.fs_name)
            | Custom f, present -> (
                match f present with
                | Ok None -> omit ()
                | Ok (Some value) -> emit value
                | Error e -> Error e))
      in
      go [] specs
  | J.Null -> Error "invalid type: null, expected struct"
  | _ -> Error "invalid type, expected struct"

let deny_unknown json allowed =
  match json with
  | J.Object fields -> (
      match
        List.find_opt (fun (key, _) -> not (List.mem key allowed)) fields
      with
      | Some (key, _) ->
          Error
            ("unknown field `" ^ key ^ "`, expected "
            ^ String.concat " or "
                (List.map (fun name -> "`" ^ name ^ "`") allowed))
      | None -> Ok ())
  | _ -> Error "invalid type, expected struct"

let validate_enum_field json name variants =
  match J.find name json with
  | None | Some J.Null -> Ok ()
  | Some (J.String value) ->
      if List.mem value variants then Ok ()
      else Error ("unknown variant `" ^ value ^ "`, expected one of "
                  ^ String.concat ", " variants)
  | Some _ -> Error ("invalid type for " ^ name ^ ", expected a string")

let is_absolute_native_path path =
  String.length path > 0 && path.[0] = '/'

let validate_absolute_path_field json name =
  match J.find name json with
  | None | Some J.Null -> Ok ()
  | Some (J.String path) ->
      if is_absolute_native_path path then Ok ()
      else Error ("path is not absolute: " ^ path)
  | Some _ -> Error ("invalid type for " ^ name ^ ", expected a string")

(* deserialize_empty_path_as_none: "" and missing both read None,
   and None renders null (plain Option<PathBuf> serialization). *)
let empty_path_as_none = function
  | None | Some J.Null | Some (J.String "") -> Ok (Some J.Null)
  | Some (J.String _ as value) -> Ok (Some value)
  | Some _ -> Error "invalid type, expected a path string"

(* Strict field validators live in their own module (split
   out at the 2000-line cap, unit-test round 17); aliased here
   so W.* stays the reachable surface. *)
module Strict = Codex_app_server_v2_strict_field_validators

let validate_no_duplicate_fields = Strict.validate_no_duplicate_fields
let validate_all = Strict.validate_all
let set_field = Strict.set_field
let check_req_string_field = Strict.check_req_string_field
let check_opt_string_field = Strict.check_opt_string_field
let check_opt_bool_field = Strict.check_opt_bool_field
let check_opt_string_array_field = Strict.check_opt_string_array_field
let check_opt_map_field = Strict.check_opt_map_field
let check_opt_array_field = Strict.check_opt_array_field
let check_opt_u32_field = Strict.check_opt_u32_field
let validate_ask_for_approval_value = Strict.validate_ask_for_approval_value
let check_opt_ask_for_approval_field = Strict.check_opt_ask_for_approval_field
let sandbox_mode_variants = Strict.sandbox_mode_variants
let normalize_approvals_reviewer_field = Strict.normalize_approvals_reviewer_field
let check_opt_u64_field = Strict.check_opt_u64_field
let check_opt_i64_field = Strict.check_opt_i64_field
let check_req_string_array_field = Strict.check_req_string_array_field
let check_opt_enum_field = Strict.check_opt_enum_field
let check_req_enum_field = Strict.check_req_enum_field
let check_opt_env_map_field = Strict.check_opt_env_map_field
let check_opt_terminal_size_field = Strict.check_opt_terminal_size_field

(* ---- scalar label enums ---- *)

type thread_source =
  | Thread_source_user
  | Thread_source_subagent
  | Thread_source_guardian_review
  | Thread_source_feature of string
  | Thread_source_memory_consolidation

(* Core ThreadSource (protocol.rs) has the same shape; the v2
   type converts through its scalar label. *)
type core_thread_source = thread_source

let thread_source_to_string = function
  | Thread_source_user -> "user"
  | Thread_source_subagent -> "subagent"
  | Thread_source_guardian_review -> "guardian_review"
  | Thread_source_feature feature -> feature
  | Thread_source_memory_consolidation -> "memory_consolidation"

let thread_source_of_string = function
  | "user" -> Thread_source_user
  | "subagent" -> Thread_source_subagent
  | "guardian_review" -> Thread_source_guardian_review
  | "memory_consolidation" -> Thread_source_memory_consolidation
  | other -> Thread_source_feature other

let thread_source_to_json source = J.String (thread_source_to_string source)

let thread_source_of_json = function
  | J.String label -> Ok (thread_source_of_string label)
  | _ -> Error "invalid type, expected a string"

let core_thread_source_of_thread_source (source : thread_source) :
    core_thread_source =
  source

let thread_source_of_core_thread_source (source : core_thread_source) :
    thread_source =
  source

type approvals_reviewer = Approvals_reviewer_user | Approvals_reviewer_auto_review

let approvals_reviewer_to_string = function
  | Approvals_reviewer_user -> "user"
  | Approvals_reviewer_auto_review -> "auto_review"

let approvals_reviewer_of_string = function
  | "user" -> Ok Approvals_reviewer_user
  | "auto_review" | "guardian_subagent" -> Ok Approvals_reviewer_auto_review
  | other -> Error ("unknown variant `" ^ other ^ "`")

let approvals_reviewer_to_json reviewer =
  J.String (approvals_reviewer_to_string reviewer)

let approvals_reviewer_of_json = function
  | J.String label -> approvals_reviewer_of_string label
  | _ -> Error "invalid type, expected a string"

let turn_items_view_variants = [ "notLoaded"; "summary"; "full" ]
let sort_direction_variants = [ "asc"; "desc" ]

(* ---- config / mcp small responses ---- *)

let managed_hooks_requirements_specs =
  [ def "PreModelRequest" (J.Array []);
    def "PostModelRequest" (J.Array []);
    opt "managedDir";
    opt "windowsManagedDir";
    req "PreToolUse";
    req "PermissionRequest";
    req "PostToolUse";
    req "PreCompact";
    req "PostCompact";
    req "SessionStart";
    def "SessionEnd" (J.Array []);
    req "UserPromptSubmit";
    req "SubagentStart";
    req "SubagentStop";
    req "Stop";
    def "Interrupt" (J.Array []) ]

let managed_hooks_requirements_of_json json =
  normalize_specs managed_hooks_requirements_specs json

let managed_hooks_requirements_to_json json =
  normalize_specs managed_hooks_requirements_specs json

let mcp_server_oauth_login_response_specs =
  [ req "authorizationUrl"; def "loginId" J.Null ]

let mcp_server_oauth_login_response_of_json json =
  normalize_specs mcp_server_oauth_login_response_specs json

let mcp_server_oauth_login_response_to_json json =
  normalize_specs mcp_server_oauth_login_response_specs json

let external_agent_config_detect_response_specs =
  [ req "items"; def "connectors" (J.Array []) ]

let external_agent_config_detect_response_of_json json =
  normalize_specs external_agent_config_detect_response_specs json

let external_agent_config_detect_response_to_json json =
  normalize_specs external_agent_config_detect_response_specs json

(* ---- background terminals ---- *)

let thread_background_terminal_specs =
  [ req "itemId";
    req "processId";
    req "command";
    req "cwd";
    opt "osPid";
    opt "cpuPercent";
    opt "rssKb" ]

let thread_background_terminals_list_response_specs =
  [ array_req "data" thread_background_terminal_specs; opt "nextCursor" ]

let thread_background_terminals_list_response_of_json json =
  normalize_specs thread_background_terminals_list_response_specs json

let thread_background_terminals_list_response_to_json json =
  normalize_specs thread_background_terminals_list_response_specs json

(* LegacyAppPathString::from(PathUri): inferred-convention native
   rendering (foreign drive/UNC spellings included). *)
let legacy_path_string_of_path_uri uri =
  Path_uri.legacy_app_path_string_of_path_uri uri
  |> Path_uri.legacy_app_path_string_into_string

let legacy_path_string_of_path_uri_string uri =
  match Path_uri.path_uri_parse uri with
  | Ok parsed -> Ok (legacy_path_string_of_path_uri parsed)
  | Error _ -> Error ("invalid path uri: " ^ uri)

(* ---- Turn / turns+items pages ---- *)

let turn_specs =
  [ req "id";
    opt "clientTurnId";
    opt "rootTurnId";
    req "items";
    def "itemsView" (J.String "full");
    req "status";
    opt "error";
    opt "startedAt";
    opt "completedAt";
    opt "durationMs" ]

let turn_of_json json =
  let* normalized = normalize_specs turn_specs json in
  let* () = validate_enum_field normalized "itemsView" turn_items_view_variants in
  Ok normalized

let turn_to_json = turn_of_json

let thread_turns_list_params_specs =
  [ req "threadId";
    bool_skip "deferImages";
    opt "cursor";
    opt "limit";
    opt "sortDirection";
    opt "itemsView" ]

let thread_turns_list_params_of_json json =
  let* normalized = normalize_specs thread_turns_list_params_specs json in
  let* () =
    validate_all
      [ check_req_string_field normalized "threadId";
        check_opt_string_field normalized "cursor";
        check_opt_u32_field normalized "limit";
        validate_enum_field normalized "sortDirection"
          sort_direction_variants;
        validate_enum_field normalized "itemsView" turn_items_view_variants ]
  in
  Ok normalized

let thread_turns_list_params_to_json = thread_turns_list_params_of_json

let thread_resume_initial_turns_page_params_specs =
  [ opt "limit"; opt "sortDirection"; opt "itemsView" ]

let turns_page_specs =
  [ req "data"; opt "nextCursor"; opt "backwardsCursor" ]

let thread_turns_list_response_specs =
  [ req "data";
    def "itemsRevision" J.Null;
    opt "nextCursor";
    opt "backwardsCursor" ]

let thread_turns_list_response_of_json json =
  normalize_specs thread_turns_list_response_specs json

let thread_turns_list_response_to_json =
  thread_turns_list_response_of_json

(* ThreadItemsListCursor is untagged: a bare string (Opaque) or
   the internally tagged anchor {"type":"item","itemId":...};
   anything else fails both arms. *)
let thread_items_list_cursor_of_json = function
  | J.String _ as value -> Ok value
  | J.Object fields
    when List.length (List.filter (fun (k, _) -> k = "type") fields) > 1
         || List.length (List.filter (fun (k, _) -> k = "itemId") fields)
            > 1 ->
      Error "data did not match any variant of untagged enum"
  | J.Object _ as value -> (
      match (J.find "type" value, J.find "itemId" value) with
      | Some (J.String "item"), Some (J.String _) ->
          Ok
            (J.Object
               [ ("type", J.String "item");
                 ("itemId", Option.get (J.find "itemId" value)) ])
      | _ -> Error "data did not match any variant of untagged enum")
  | _ -> Error "data did not match any variant of untagged enum"

let thread_items_list_params_specs =
  [ req "threadId";
    bool_skip "deferImages";
    opt "turnId";
    custom "cursor" (function
      | None | Some J.Null -> Ok (Some J.Null)
      | Some value ->
          Result.map (fun v -> Some v) (thread_items_list_cursor_of_json value));
    opt "limit";
    opt "sortDirection";
    opt_skip "deferOutput" ]

(* ThreadItemOutputDeferral: bool-default fields, duplicate
   known fields error as in any serde derived struct. *)
let normalize_defer_output_field json =
  match J.find "deferOutput" json with
  | None | Some J.Null -> Ok json
  | Some (J.Object _ as defer) ->
      let* () =
        validate_no_duplicate_fields defer
          [ "commandExecution"; "mcpToolCall" ]
      in
      let bool_skip_field name =
        match J.find name defer with
        | None | Some (J.Bool false) -> Ok []
        | Some (J.Bool true) -> Ok [ (name, J.Bool true) ]
        | Some _ ->
            Error ("invalid type for " ^ name ^ ", expected a boolean")
      in
      let* command_execution = bool_skip_field "commandExecution" in
      let* mcp_tool_call = bool_skip_field "mcpToolCall" in
      Ok
        (set_field json "deferOutput"
           (J.Object (command_execution @ mcp_tool_call)))
  | Some _ -> Error "invalid type for deferOutput, expected struct"

let thread_items_list_params_of_json json =
  let* normalized = normalize_specs thread_items_list_params_specs json in
  let* () =
    validate_all
      [ check_req_string_field normalized "threadId";
        check_opt_string_field normalized "turnId";
        check_opt_u32_field normalized "limit";
        validate_enum_field normalized "sortDirection"
          sort_direction_variants ]
  in
  normalize_defer_output_field normalized

let thread_items_list_params_to_json = thread_items_list_params_of_json

(* ThreadItemEntry: the flattened ThreadItem payload carries its
   own startedAtMs/completedAtMs; the entry repeats them. *)
let thread_item_entry_specs =
  [ req "turnId";
    req "item";
    bool_skip "outputDeferred";
    opt "startedAtMs";
    opt "completedAtMs" ]

let thread_items_list_response_specs =
  [ array_req "data" thread_item_entry_specs;
    opt "nextCursor";
    opt "backwardsCursor" ]

let thread_items_list_response_of_json json =
  normalize_specs thread_items_list_response_specs json

let thread_items_list_response_to_json = thread_items_list_response_of_json

(* ---- Thread / resume ---- *)

let thread_section_appearance_specs = [ opt "icon"; opt "color" ]

let thread_section_specs =
  [ req "id";
    req "name";
    nested_opt "appearance" thread_section_appearance_specs ]

let thread_environment_specs =
  [ req "environmentId"; req "cwd"; req "runtimeWorkspaceRoots" ]

let thread_specs =
  [ req "id";
    nested_opt "environments" [] (* array of ThreadEnvironment, below *);
    opt "extra";
    req "sessionId";
    opt "forkedFromId";
    opt "attachedToThreadId";
    opt "parentThreadId";
    req "preview";
    req "ephemeral";
    nested_opt "section" thread_section_specs;
    def "sectionEnteredAt" J.Null;
    opt "projectId";
    def "historyMode" (J.String "legacy");
    req "modelProvider";
    opt "model";
    opt "reasoningEffort";
    req "createdAt";
    req "updatedAt";
    opt "recencyAt";
    req "status";
    opt "path";
    req "cwd";
    req "cliVersion";
    opt "originator";
    req "source";
    opt "canAcceptDirectInput";
    opt "threadSource";
    opt "agentNickname";
    opt "agentRole";
    opt "gitInfo";
    opt "name";
    opt "daybreakEnabled";
    opt "daybreakProgramPropagationEnrolled";
    req "turns" ]

(* environments is Option<Vec<ThreadEnvironment>>: null stays
   null, an array normalizes each element. *)
let normalize_environments json =
  match J.find "environments" json with
  | None | Some J.Null -> Ok json
  | Some (J.Array items) ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | item :: rest ->
            let* normalized =
              normalize_specs thread_environment_specs item
            in
            go (normalized :: acc) rest
      in
      let* normalized = go [] items in
      Ok
        (J.Object
           (List.map
              (fun (key, value) ->
                if key = "environments" then (key, J.Array normalized)
                else (key, value))
              (fields_of json)))
  | Some _ -> Error "invalid type for environments"

let thread_of_json json =
  if
    List.length
      (List.filter (fun (k, _) -> k = "environments") (fields_of json))
    > 1
  then Error "duplicate field `environments`"
  else
  (* environments handled separately; drop it from spec pass by
     pre-normalizing through a placeholder-free route: specs see
     it as nested_opt [] which would empty objects, so strip and
     reinsert. *)
  let stripped =
    J.Object
      (List.filter (fun (key, _) -> key <> "environments") (fields_of json))
  in
  let* normalized = normalize_specs thread_specs stripped in
  let with_env =
    J.Object
      (List.map
         (fun (key, value) ->
           if key = "environments" then
             ( key,
               match J.find "environments" json with
               | Some value -> value
               | None -> J.Null )
           else (key, value))
         (fields_of normalized))
  in
  normalize_environments with_env

let thread_to_json = thread_of_json

let thread_resume_response_specs =
  [ req "thread";
    req "model";
    req "modelProvider";
    opt "serviceTier";
    def "disabledPluginIds" (J.Array []);
    req "cwd";
    def "runtimeWorkspaceRoots" (J.Array []);
    def "instructionSources" (J.Array []);
    req "approvalPolicy";
    req "approvalsReviewer";
    req "sandbox";
    def "activePermissionProfile" J.Null;
    opt "reasoningEffort";
    opt "collaborationMode";
    def "multiAgentMode" (J.String "explicitRequestOnly");
    nested_opt "initialTurnsPage" turns_page_specs;
    def "turnsBackwardsCursor" J.Null;
    def "itemsBackwardsCursor" J.Null;
    def "itemsRevision" J.Null ]

let thread_resume_response_of_json json =
  let* normalized = normalize_specs thread_resume_response_specs json in
  match J.find "thread" normalized with
  | Some thread ->
      let* thread = thread_of_json thread in
      Ok
        (J.Object
           (List.map
              (fun (key, value) ->
                if key = "thread" then (key, thread) else (key, value))
              (fields_of normalized)))
  | None -> Error "missing field `thread`"

let thread_resume_response_to_json = thread_resume_response_of_json

(* ---- thread start/resume/fork + turn start params ---- *)

let service_tier_double_option name = double_opt name

(* Unit-test round 17: present-field typing shared by the
   thread start/resume/fork params (v2/thread.rs).  The specs
   above only check presence/defaults/duplicates; a forged
   approvalPolicy, sandbox mode, reviewer, personality or
   scalar identity must error here, on the main decode path,
   instead of being kept as typed wire.  Nested dynamicTools /
   environments / selectedCapabilityRoots / history items are
   validated one layer up (thread/turn codecs), where their
   typed codecs live. *)
let personality_variants = [ "none"; "friendly"; "pragmatic" ]

let validate_thread_lifecycle_common normalized =
  validate_all
    [ check_opt_bool_field normalized "useSearchMcp";
      check_opt_string_field normalized "model";
      check_opt_string_field normalized "modelProvider";
      check_opt_string_field normalized "serviceTier";
      check_opt_string_field normalized "cwd";
      check_opt_string_array_field normalized "runtimeWorkspaceRoots";
      check_opt_ask_for_approval_field normalized "approvalPolicy";
      validate_enum_field normalized "sandbox" sandbox_mode_variants;
      check_opt_string_field normalized "permissions";
      check_opt_map_field normalized "config";
      check_opt_string_field normalized "baseInstructions";
      check_opt_string_field normalized "developerInstructions";
      validate_enum_field normalized "personality" personality_variants ]

let thread_resume_params_specs =
  [ opt "useSearchMcp";
    req "threadId";
    opt "history";
    custom "path" empty_path_as_none;
    opt "model";
    opt "modelProvider";
    service_tier_double_option "serviceTier";
    opt "cwd";
    opt "runtimeWorkspaceRoots";
    opt "approvalPolicy";
    opt "approvalsReviewer";
    opt "sandbox";
    opt "permissions";
    opt "config";
    opt "baseInstructions";
    opt "developerInstructions";
    opt "personality";
    bool_skip "excludeTurns";
    nested_opt "initialTurnsPage"
      thread_resume_initial_turns_page_params_specs ]

let thread_resume_params_of_json json =
  let* normalized = normalize_specs thread_resume_params_specs json in
  let* () =
    validate_all
      [ check_req_string_field normalized "threadId";
        check_opt_array_field normalized "history";
        validate_thread_lifecycle_common normalized ]
  in
  let* normalized =
    normalize_approvals_reviewer_field normalized "approvalsReviewer"
  in
  match J.find "initialTurnsPage" normalized with
  | Some (J.Object _ as page) ->
      let* () =
        validate_all
          [ check_opt_u32_field page "limit";
            validate_enum_field page "sortDirection"
              sort_direction_variants;
            validate_enum_field page "itemsView" turn_items_view_variants ]
      in
      Ok normalized
  | _ -> Ok normalized

let thread_resume_params_to_json = thread_resume_params_of_json

let thread_start_params_specs =
  [ opt "useSearchMcp";
    opt "model";
    opt "modelProvider";
    bool_skip "allowProviderModelFallback";
    service_tier_double_option "serviceTier";
    opt "cwd";
    bool_skip "disableImplicitProjectTrust";
    opt "runtimeWorkspaceRoots";
    opt "approvalPolicy";
    opt "approvalsReviewer";
    opt "sandbox";
    opt "permissions";
    opt "config";
    opt "serviceName";
    opt "baseInstructions";
    opt "developerInstructions";
    opt "personality";
    opt "multiAgentMode";
    opt "ephemeral";
    opt "historyMode";
    opt "sessionStartSource";
    opt "threadSource";
    opt "projectId";
    opt "daybreakEnabled";
    opt "daybreakProgramPropagationEnrolled";
    opt "environments";
    bool_skip "isolatedDynamicTools";
    def "dynamicTools" J.Null;
    opt "selectedCapabilityRoots";
    opt "mockExperimentalField";
    bool_skip "experimentalRawEvents" ]

let thread_start_params_of_json json =
  let* normalized = normalize_specs thread_start_params_specs json in
  let* () =
    validate_all
      [ validate_thread_lifecycle_common normalized;
        check_opt_string_field normalized "serviceName";
        check_opt_bool_field normalized "ephemeral";
        validate_enum_field normalized "historyMode"
          [ "legacy"; "paginated" ];
        validate_enum_field normalized "sessionStartSource"
          [ "startup"; "clear" ];
        check_opt_string_field normalized "threadSource";
        check_opt_string_field normalized "projectId";
        check_opt_bool_field normalized "daybreakEnabled";
        check_opt_bool_field normalized
          "daybreakProgramPropagationEnrolled";
        check_opt_string_field normalized "mockExperimentalField" ]
  in
  normalize_approvals_reviewer_field normalized "approvalsReviewer"

let thread_start_params_to_json = thread_start_params_of_json

let thread_fork_params_specs =
  [ opt "useSearchMcp";
    req "threadId";
    bool_skip "experimentalPredictionMode";
    bool_skip "experimentalDisablePredictionMcp";
    opt "lastTurnId";
    opt "beforeTurnId";
    custom "path" empty_path_as_none;
    opt "model";
    opt "modelProvider";
    service_tier_double_option "serviceTier";
    opt "cwd";
    opt "runtimeWorkspaceRoots";
    opt "approvalPolicy";
    opt "approvalsReviewer";
    opt "sandbox";
    opt "permissions";
    opt "config";
    opt "baseInstructions";
    opt "developerInstructions";
    bool_skip "ephemeral";
    bool_skip "attachToSource";
    opt "threadSource";
    bool_skip "excludeTurns";
    bool_skip "deferGoalContinuation" ]

let thread_fork_params_of_json json =
  let* normalized = normalize_specs thread_fork_params_specs json in
  let* () =
    validate_all
      [ check_req_string_field normalized "threadId";
        check_opt_string_field normalized "lastTurnId";
        check_opt_string_field normalized "beforeTurnId";
        check_opt_string_field normalized "threadSource";
        validate_thread_lifecycle_common normalized ]
  in
  normalize_approvals_reviewer_field normalized "approvalsReviewer"

let thread_fork_params_to_json = thread_fork_params_of_json

let turn_start_params_specs =
  [ req "threadId";
    opt "disabledPluginIds";
    opt "clientUserMessageId";
    req "input";
    opt "turnTrigger";
    opt "parentTurnId";
    opt "rootTurnId";
    opt "toolOutput";
    opt "responsesapiClientMetadata";
    opt "responsesapiClientMetadataPatch";
    opt "additionalContext";
    opt "environments";
    opt "cwd";
    opt "runtimeWorkspaceRoots";
    opt "approvalPolicy";
    opt "approvalsReviewer";
    opt "sandboxPolicy";
    opt "permissions";
    opt "model";
    service_tier_double_option "serviceTier";
    opt "serviceTierForTurn";
    opt "effort";
    opt "summary";
    opt "personality";
    opt "outputSchema";
    opt "collaborationMode";
    opt "multiAgentMode";
    opt "cyberAccessProgram" ]

let turn_start_params_of_json json =
  normalize_specs turn_start_params_specs json

let turn_start_params_to_json = turn_start_params_of_json

(* BUILT_IN_PERMISSION_PROFILE_WORKSPACE (core models.rs) *)
let built_in_permission_profile_workspace = ":workspace"

(* ---- thread list / sections ---- *)

(* ThreadListCwdFilter is untagged: One(String) | Many(Vec<String>). *)
let thread_list_cwd_filter_of_json = function
  | J.String _ as value -> Ok value
  | J.Array items
    when List.for_all (function J.String _ -> true | _ -> false) items ->
      Ok (J.Array items)
  | _ -> Error "data did not match any variant of untagged enum"

let thread_list_params_specs =
  [ bool_skip "includeAttachedThreads";
    bool_skip "currentAccountOnly";
    opt "cursor";
    opt "limit";
    opt "includedThreadIds";
    opt "excludedThreadIds";
    opt "sortKey";
    opt "sortDirection";
    opt "modelProviders";
    opt "sourceKinds";
    opt "originators";
    opt "archived";
    double_opt "sectionId";
    double_opt "projectId";
    custom "cwd" (function
      | None | Some J.Null -> Ok (Some J.Null)
      | Some value ->
          Result.map (fun v -> Some v) (thread_list_cwd_filter_of_json value));
    bool_skip "useStateDbOnly";
    opt "searchTerm";
    opt "parentThreadId";
    opt "ancestorThreadId";
    opt "attachedToThreadId" ]

let thread_list_params_of_json json =
  normalize_specs thread_list_params_specs json

let thread_list_params_to_json = thread_list_params_of_json

let thread_section_of_json json = normalize_specs thread_section_specs json
let thread_section_to_json = thread_section_of_json

let thread_section_list_params_specs = [ opt "cursor"; opt "limit" ]

let thread_section_list_params_of_json json =
  normalize_specs thread_section_list_params_specs json

let thread_section_list_params_to_json = thread_section_list_params_of_json

let thread_section_list_response_specs =
  [ array_req "data" thread_section_specs; opt "nextCursor" ]

let thread_section_list_response_of_json json =
  normalize_specs thread_section_list_response_specs json

let thread_section_list_response_to_json =
  thread_section_list_response_of_json

(* appearance is Option<Option<ThreadSectionAppearance>>:
   omitted (None) vs explicit null (Some None) vs object. *)
let thread_section_update_params_specs =
  [ req "sectionId";
    req "name";
    custom "appearance" (function
      | None -> Ok None
      | Some J.Null -> Ok (Some J.Null)
      | Some value ->
          Result.map
            (fun v -> Some v)
            (normalize_specs thread_section_appearance_specs value)) ]

let thread_section_update_params_of_json json =
  normalize_specs thread_section_update_params_specs json

let thread_section_update_params_to_json = thread_section_update_params_of_json

(* ---- collab agent state ---- *)

type core_agent_status =
  | Core_agent_pending_init
  | Core_agent_running
  | Core_agent_interrupted
  | Core_agent_completed of string option
  | Core_agent_errored of string
  | Core_agent_shutdown
  | Core_agent_not_found

let collab_agent_state_of_core_agent_status = function
  | Core_agent_pending_init ->
      J.Object
        [ ("status", J.String "pendingInit"); ("message", J.Null) ]
  | Core_agent_running ->
      J.Object [ ("status", J.String "running"); ("message", J.Null) ]
  | Core_agent_interrupted ->
      J.Object [ ("status", J.String "interrupted"); ("message", J.Null) ]
  | Core_agent_completed message ->
      J.Object
        [ ("status", J.String "completed");
          ("message", match message with Some m -> J.String m | None -> J.Null)
        ]
  | Core_agent_errored message ->
      J.Object
        [ ("status", J.String "errored"); ("message", J.String message) ]
  | Core_agent_shutdown ->
      J.Object [ ("status", J.String "shutdown"); ("message", J.Null) ]
  | Core_agent_not_found ->
      J.Object [ ("status", J.String "notFound"); ("message", J.Null) ]

let collab_agent_state_specs = [ req "status"; opt "message" ]

let collab_agent_state_of_json json =
  let* normalized = normalize_specs collab_agent_state_specs json in
  let* () =
    validate_enum_field normalized "status"
      [ "pendingInit"; "running"; "interrupted"; "completed"; "errored";
        "shutdown"; "notFound" ]
  in
  Ok normalized

(* ---- external agent config migration ---- *)

let plugins_migration_specs = [ req "marketplaceName"; req "pluginNames" ]

let migration_details_specs =
  [ array_def "plugins" plugins_migration_specs;
    def "skills" (J.Array []);
    def "sessions" (J.Array []);
    def "mcpServers" (J.Array []);
    def "hooks" (J.Array []);
    def "subagents" (J.Array []);
    def "commands" (J.Array []);
    vec_skip_empty "memory" ]

let external_agent_config_migration_item_type_variants =
  [ "AGENTS_MD"; "CONFIG"; "SKILLS"; "PLUGINS"; "MCP_SERVER_CONFIG";
    "SUBAGENTS"; "HOOKS"; "COMMANDS"; "MEMORY"; "SESSIONS" ]

let external_agent_config_migration_item_specs =
  [ req "itemType";
    req "description";
    opt "cwd";
    nested_opt "details" migration_details_specs ]

let external_agent_config_migration_item_of_json json =
  let* normalized =
    normalize_specs external_agent_config_migration_item_specs json
  in
  let* () =
    validate_enum_field normalized "itemType"
      external_agent_config_migration_item_type_variants
  in
  Ok normalized

let external_agent_config_migration_item_to_json =
  external_agent_config_migration_item_of_json

let external_agent_config_import_params_specs =
  [ req "migrationItems"; opt "source"; opt "providerId"; opt "migrationSource" ]

let external_agent_config_import_params_of_json json =
  let* normalized =
    normalize_specs external_agent_config_import_params_specs json
  in
  match J.find "migrationItems" normalized with
  | Some (J.Array items) ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | item :: rest ->
            let* item = external_agent_config_migration_item_of_json item in
            go (item :: acc) rest
      in
      let* items = go [] items in
      Ok
        (J.Object
           (List.map
              (fun (key, value) ->
                if key = "migrationItems" then (key, J.Array items)
                else (key, value))
              (fields_of normalized)))
  | _ -> Error "invalid type for migrationItems"

(* ---- permissions: core values + API wire ---- *)

type file_system_access_mode = Access_read | Access_write | Access_deny

let file_system_access_mode_to_string = function
  | Access_read -> "read"
  | Access_write -> "write"
  | Access_deny -> "deny"

let file_system_access_mode_of_string = function
  | "read" -> Ok Access_read
  | "write" -> Ok Access_write
  | "deny" -> Ok Access_deny
  | other -> Error ("unknown variant `" ^ other ^ "`")

type core_file_system_special_path =
  | Core_special_root
  | Core_special_minimal
  | Core_special_project_roots of string option
  | Core_special_tmpdir
  | Core_special_slash_tmp
  | Core_special_unknown of string * string option
  | Core_special_inherited_metadata of string

type core_file_system_path =
  | Core_path of Path_uri.path_uri
  | Core_glob_pattern of string
  | Core_special of core_file_system_special_path

type core_file_system_sandbox_entry = {
  core_entry_path : core_file_system_path;
  core_entry_access : file_system_access_mode;
}

type core_file_system_permissions = {
  core_entries : core_file_system_sandbox_entry list;
  core_glob_scan_max_depth : int option;
}

type conversion_error = { error_kind : string; error_message : string }

let invalid_input message =
  Error { error_kind = "InvalidInput"; error_message = message }

let core_entry path access =
  { core_entry_path = path; core_entry_access = access }

let core_file_system_permissions_from_read_write_path_uris read write =
  let entries =
    (match read with
     | None -> []
     | Some paths ->
         List.map (fun path -> core_entry (Core_path path) Access_read) paths)
    @ (match write with
       | None -> []
       | Some paths ->
           List.map (fun path -> core_entry (Core_path path) Access_write) paths)
  in
  { core_entries = entries; core_glob_scan_max_depth = None }

let core_file_system_permissions_from_read_write_roots read write =
  let to_uri path = Path_uri.from_abs_path path in
  core_file_system_permissions_from_read_write_path_uris
    (Option.map (List.map to_uri) read)
    (Option.map (List.map to_uri) write)

(* as_legacy_permissions: Some only when depth is unset, every
   entry is a native-absolute Path, and none denies. *)
let core_legacy_read_write_roots permissions =
  if permissions.core_glob_scan_max_depth <> None then None
  else
    let rec go read write = function
      | [] ->
          Some
            ( (if read = [] then None else Some (List.rev read)),
              if write = [] then None else Some (List.rev write) )
      | entry :: rest -> (
          match entry.core_entry_path with
          | Core_path uri -> (
              match Path_uri.to_abs_path uri with
              | Error _ -> None
              | Ok path -> (
                  match entry.core_entry_access with
                  | Access_read -> go (path :: read) write rest
                  | Access_write -> go read (path :: write) rest
                  | Access_deny -> None))
          | _ -> None)
    in
    go [] [] permissions.core_entries

(* Unit-test round 15 strict field validators: normalize_specs
   checks presence/defaults/duplicates but not the type of a
   present field; upstream serde does, and on the permission
   approval surface a wrong-typed field must error instead of
   being dropped to None/absent (fail-open). *)
let validate_req_string_field json name =
  match J.find name json with
  | Some (J.String _) -> Ok ()
  | None -> Error ("missing field `" ^ name ^ "`")
  | Some _ -> Error ("invalid type for " ^ name ^ ", expected a string")

let validate_opt_string_field json name =
  match J.find name json with
  | None | Some J.Null | Some (J.String _) -> Ok ()
  | Some _ -> Error ("invalid type for " ^ name ^ ", expected a string")

let validate_opt_bool_field json name =
  match J.find name json with
  | None | Some J.Null | Some (J.Bool _) -> Ok ()
  | Some _ -> Error ("invalid type for " ^ name ^ ", expected a boolean")

let validate_req_int64_field json name =
  match J.find name json with
  | Some value -> (
      match J.as_int64 value with
      | Some _ -> Ok ()
      | None -> Error ("invalid type for " ^ name ^ ", expected i64"))
  | None -> Error ("missing field `" ^ name ^ "`")

let validate_opt_string_array_field json name =
  match J.find name json with
  | None | Some J.Null -> Ok ()
  | Some (J.Array items)
    when List.for_all (fun item -> J.as_string item <> None) items ->
      Ok ()
  | Some _ ->
      Error ("invalid type for " ^ name ^ ", expected a sequence of strings")

let special_path_to_json = function
  | Core_special_root -> J.Object [ ("kind", J.String "root") ]
  | Core_special_minimal -> J.Object [ ("kind", J.String "minimal") ]
  | Core_special_project_roots subpath ->
      J.Object
        [ ("kind", J.String "project_roots");
          ("subpath", match subpath with Some s -> J.String s | None -> J.Null)
        ]
  | Core_special_tmpdir -> J.Object [ ("kind", J.String "tmpdir") ]
  | Core_special_slash_tmp -> J.Object [ ("kind", J.String "slash_tmp") ]
  | Core_special_unknown (path, subpath) ->
      J.Object
        [ ("kind", J.String "unknown");
          ("path", J.String path);
          ("subpath", match subpath with Some s -> J.String s | None -> J.Null)
        ]
  | Core_special_inherited_metadata _ ->
      (* serde(skip): never exposed on the API wire *)
      J.Object [ ("kind", J.String "inherited_metadata") ]

let special_path_of_json json =
  let subpath () =
    match J.find "subpath" json with
    | None | Some J.Null -> Ok None
    | Some (J.String value) -> Ok (Some value)
    | Some _ -> Error "invalid type for subpath, expected a string"
  in
  let* () = validate_no_duplicate_fields json [ "kind"; "path"; "subpath" ] in
  match J.find "kind" json with
  | Some (J.String "root") -> Ok Core_special_root
  | Some (J.String "minimal") -> Ok Core_special_minimal
  | Some (J.String ("project_roots" | "current_working_directory")) ->
      let* subpath = subpath () in
      Ok (Core_special_project_roots subpath)
  | Some (J.String "tmpdir") -> Ok Core_special_tmpdir
  | Some (J.String "slash_tmp") -> Ok Core_special_slash_tmp
  | Some (J.String "unknown") -> (
      match J.find "path" json with
      | Some (J.String path) ->
          let* subpath = subpath () in
          Ok (Core_special_unknown (path, subpath))
      | None -> Error "missing field `path`"
      | Some _ -> Error "invalid type for path, expected a string")
  | Some (J.String other) -> Error ("unknown variant `" ^ other ^ "`")
  | Some _ -> Error "invalid type for kind, expected a string"
  | None -> Error "missing field `kind`"

let file_system_special_path_of_json json =
  Result.map special_path_to_json (special_path_of_json json)

let file_system_special_path_to_json = file_system_special_path_of_json

(* permission_path_uri: native absolute first, else the inferred
   (foreign drive/UNC) convention; relative paths are
   InvalidInput. *)
let permission_path_uri path =
  let legacy = Path_uri.legacy_app_path_string_from_string path in
  if is_absolute_native_path path && not (String.length path >= 2 && path.[1] = '/')
  then Ok (Path_uri.from_abs_path path)
  else
    match Path_uri.legacy_app_path_string_to_inferred_path_uri legacy with
    | Some uri -> Ok uri
    | None -> invalid_input ("invalid permission path: " ^ path)

let api_entry_to_json entry =
  let path_json =
    match entry.core_entry_path with
    | Core_path uri ->
        J.Object
          [ ("type", J.String "path");
            ("path", J.String (legacy_path_string_of_path_uri uri)) ]
    | Core_glob_pattern pattern ->
        J.Object
          [ ("type", J.String "glob_pattern"); ("pattern", J.String pattern) ]
    | Core_special value ->
        J.Object
          [ ("type", J.String "special"); ("value", special_path_to_json value) ]
  in
  J.Object
    [ ("path", path_json);
      ("access", J.String (file_system_access_mode_to_string entry.core_entry_access))
    ]

(* Serde shape of FileSystemSandboxEntry without the core
   path conversion: a relative legacy path string decodes
   upstream and only fails TryFrom into core, so profile
   decoding validates shape/type/enum here and leaves path
   absoluteness to core_file_system_permissions_of_additional. *)
let validate_api_entry_shape json =
  let* () = validate_no_duplicate_fields json [ "path"; "access" ] in
  match (J.find "path" json, J.find "access" json) with
  | Some path_json, Some (J.String access) -> (
      let* _ = file_system_access_mode_of_string access in
      let* () =
        validate_no_duplicate_fields path_json
          [ "type"; "path"; "pattern"; "value" ]
      in
      match J.find "type" path_json with
      | Some (J.String "path") -> validate_req_string_field path_json "path"
      | Some (J.String "glob_pattern") ->
          validate_req_string_field path_json "pattern"
      | Some (J.String "special") -> (
          match J.find "value" path_json with
          | Some value ->
              Result.map (fun _ -> ()) (special_path_of_json value)
          | None -> Error "missing field `value`")
      | Some (J.String other) -> Error ("unknown variant `" ^ other ^ "`")
      | Some _ -> Error "invalid type for type, expected a string"
      | None -> Error "missing field `type`")
  | Some _, Some _ -> Error "invalid type for access, expected a string"
  | _ -> Error "missing field `path` or `access`"

let api_entry_of_json json =
  let* () = validate_api_entry_shape json in
  match (J.find "path" json, J.find "access" json) with
  | Some path_json, Some (J.String access) -> (
      let* access = file_system_access_mode_of_string access in
      match J.find "type" path_json with
      | Some (J.String "path") -> (
          match J.find "path" path_json with
          | Some (J.String path) ->
              Result.map_error
                (fun e -> e.error_message)
                (permission_path_uri path)
              |> Result.map (fun uri -> core_entry (Core_path uri) access)
          | _ -> Error "missing field `path`")
      | Some (J.String "glob_pattern") -> (
          match J.find "pattern" path_json with
          | Some (J.String pattern) ->
              Ok (core_entry (Core_glob_pattern pattern) access)
          | _ -> Error "missing field `pattern`")
      | Some (J.String "special") -> (
          match J.find "value" path_json with
          | Some value ->
              Result.map
                (fun special -> core_entry (Core_special special) access)
                (special_path_of_json value)
          | None -> Error "missing field `value`")
      | Some (J.String other) -> Error ("unknown variant `" ^ other ^ "`")
      | _ -> Error "missing field `type`")
  | _ -> Error "missing field `path` or `access`"

let string_array_or_null = function
  | None -> J.Null
  | Some paths -> J.Array (List.map (fun p -> J.String p) paths)

(* AdditionalFileSystemPermissions::from(core) *)
let additional_file_system_permissions_of_core permissions =
  match core_legacy_read_write_roots permissions with
  | Some (read, write) ->
      let entries =
        (match read with
         | None -> []
         | Some paths ->
             List.map
               (fun path ->
                 api_entry_to_json
                   (core_entry (Core_path (Path_uri.from_abs_path path))
                      Access_read))
               paths)
        @ (match write with
           | None -> []
           | Some paths ->
               List.map
                 (fun path ->
                   api_entry_to_json
                     (core_entry (Core_path (Path_uri.from_abs_path path))
                        Access_write))
                 paths)
      in
      J.Object
        [ ("read", string_array_or_null read);
          ("write", string_array_or_null write);
          ("entries", J.Array entries) ]
  | None ->
      let read = ref [] and write = ref [] in
      let legacy_compatible =
        permissions.core_glob_scan_max_depth = None
        && List.for_all
             (fun entry ->
               match entry.core_entry_path with
               | Core_path uri ->
                   let legacy = legacy_path_string_of_path_uri uri in
                   let inferred =
                     Path_uri.legacy_app_path_string_to_inferred_path_uri
                       (Path_uri.legacy_app_path_string_from_string legacy)
                   in
                   if inferred <> Some uri then false
                   else (
                     match entry.core_entry_access with
                     | Access_read ->
                         read := legacy :: !read;
                         true
                     | Access_write ->
                         write := legacy :: !write;
                         true
                     | Access_deny -> false)
               | _ -> false)
             permissions.core_entries
      in
      let read = List.rev !read and write = List.rev !write in
      J.Object
        ([ ("read",
            if legacy_compatible && read <> [] then string_array_or_null (Some read)
            else J.Null);
           ("write",
            if legacy_compatible && write <> [] then
              string_array_or_null (Some write)
            else J.Null) ]
        @ (match permissions.core_glob_scan_max_depth with
           | Some depth -> [ ("globScanMaxDepth", J.int depth) ]
           | None -> [])
        @ [ ( "entries",
              J.Array (List.map api_entry_to_json permissions.core_entries) )
          ])

let additional_file_system_permissions_specs =
  [ opt "read";
    opt "write";
    opt_skip "globScanMaxDepth";
    opt_skip "entries" ]

let additional_file_system_permissions_of_json json =
  let* normalized =
    normalize_specs additional_file_system_permissions_specs json
  in
  let* () = validate_opt_string_array_field normalized "read" in
  let* () = validate_opt_string_array_field normalized "write" in
  let* () =
    match J.find "entries" normalized with
    | None -> Ok ()
    | Some (J.Array items) ->
        let rec go = function
          | [] -> Ok ()
          | item :: rest ->
              let* () = validate_api_entry_shape item in
              go rest
        in
        go items
    | Some _ -> Error "invalid type for entries, expected a sequence"
  in
  match J.find "globScanMaxDepth" normalized with
  | Some (J.Number text) -> (
      match int_of_string_opt text with
      | Some depth when depth > 0 -> Ok normalized
      | _ ->
          Error
            ("invalid value: integer `" ^ text
           ^ "`, expected a nonzero usize"))
  | Some _ -> Error "invalid type for globScanMaxDepth"
  | None -> Ok normalized

let additional_file_system_permissions_to_json =
  additional_file_system_permissions_of_json

let paths_of_json_field json name =
  match J.find name json with
  | None | Some J.Null -> Ok None
  | Some (J.Array items) ->
      let rec go acc = function
        | [] -> Ok (Some (List.rev acc))
        | J.String path :: rest -> (
            match permission_path_uri path with
            | Ok uri -> go (uri :: acc) rest
            | Error e -> Error e)
        | _ :: _ -> invalid_input ("invalid path in " ^ name)
      in
      go [] items
  | Some _ -> invalid_input ("invalid type for " ^ name)

(* CoreFileSystemPermissions::try_from(api) *)
let core_file_system_permissions_of_additional json =
  let* normalized =
    Result.map_error
      (fun message -> { error_kind = "InvalidData"; error_message = message })
      (additional_file_system_permissions_of_json json)
  in
  let depth =
    match J.find "globScanMaxDepth" normalized with
    | Some (J.Number text) -> int_of_string_opt text
    | _ -> None
  in
  let* permissions =
    match J.find "entries" normalized with
    | Some (J.Array items) ->
        let rec go acc = function
          | [] -> Ok (List.rev acc)
          | item :: rest -> (
              match api_entry_of_json item with
              | Ok entry -> go (entry :: acc) rest
              | Error message ->
                  Error
                    { error_kind = "InvalidInput"; error_message = message })
        in
        Result.map
          (fun entries ->
            { core_entries = entries; core_glob_scan_max_depth = None })
          (go [] items)
    | _ ->
        let* read = paths_of_json_field normalized "read" in
        let* write = paths_of_json_field normalized "write" in
        Ok (core_file_system_permissions_from_read_write_path_uris read write)
  in
  Ok { permissions with core_glob_scan_max_depth = depth }

type core_network_permissions = { core_net_enabled : bool option }

type core_additional_permission_profile = {
  core_add_network : core_network_permissions option;
  core_add_file_system : core_file_system_permissions option;
}

let additional_network_permissions_specs = [ opt "enabled" ]

let profile_of_json ~deny_unknown_fields json =
  let* () =
    if deny_unknown_fields then deny_unknown json [ "network"; "fileSystem" ]
    else Ok ()
  in
  let* normalized =
    normalize_specs
      [ nested_opt "network" additional_network_permissions_specs;
        nested_opt "fileSystem" additional_file_system_permissions_specs ]
      json
  in
  let* () =
    match J.find "network" normalized with
    | Some (J.Object _ as network) ->
        validate_opt_bool_field network "enabled"
    | _ -> Ok ()
  in
  (* globScanMaxDepth zero check inside fileSystem *)
  match J.find "fileSystem" normalized with
  | Some (J.Object _ as fs) ->
      let* _ = additional_file_system_permissions_of_json fs in
      Ok normalized
  | _ -> Ok normalized

(* AdditionalPermissionProfile: no deny_unknown_fields *)
let additional_permission_profile_of_json json =
  profile_of_json ~deny_unknown_fields:false json

let additional_permission_profile_to_json = additional_permission_profile_of_json

(* RequestPermissionProfile: deny_unknown_fields (macos rejected) *)
let request_permission_profile_of_json json =
  profile_of_json ~deny_unknown_fields:true json

let request_permission_profile_to_json = request_permission_profile_of_json

(* GrantedPermissionProfile: both fields skip when None *)
let granted_permission_profile_of_json json =
  let* normalized =
    normalize_specs
      [ nested_skip "network" additional_network_permissions_specs;
        nested_skip "fileSystem" additional_file_system_permissions_specs ]
      json
  in
  let* () =
    match J.find "network" normalized with
    | Some (J.Object _ as network) ->
        validate_opt_bool_field network "enabled"
    | _ -> Ok ()
  in
  match J.find "fileSystem" normalized with
  | Some (J.Object _ as fs) ->
      let* _ = additional_file_system_permissions_of_json fs in
      Ok normalized
  | _ -> Ok normalized

let granted_permission_profile_to_json = granted_permission_profile_of_json

let core_profile_of_api_profile json =
  let network =
    match J.find "network" json with
    | Some (J.Object _ as net) ->
        Some
          { core_net_enabled =
              (match J.find "enabled" net with
               | Some (J.Bool b) -> Some b
               | _ -> None) }
    | _ -> None
  in
  match J.find "fileSystem" json with
  | Some (J.Object _ as fs) ->
      Result.map
        (fun file_system ->
          { core_add_network = network;
            core_add_file_system = Some file_system })
        (core_file_system_permissions_of_additional fs)
  | _ -> Ok { core_add_network = network; core_add_file_system = None }

let core_additional_permission_profile_of_additional json =
  core_profile_of_api_profile json

let core_request_permission_profile_of_request json =
  core_profile_of_api_profile json

let core_additional_permission_profile_of_granted json =
  core_profile_of_api_profile json

(* ---- approval params / responses ---- *)

let command_execution_request_approval_params_specs =
  [ def "kind" (J.String "command");
    req "threadId";
    req "turnId";
    req "itemId";
    req "startedAtMs";
    opt_skip "approvalId";
    def "environmentId" J.Null;
    opt_skip "reason";
    opt_skip "networkApprovalContext";
    opt_skip "command";
    opt_skip "cwd";
    opt_skip "commandActions";
    nested_skip "additionalPermissions"
      [ nested_opt "network" additional_network_permissions_specs;
        nested_opt "fileSystem" additional_file_system_permissions_specs ];
    opt_skip "proposedExecpolicyAmendment";
    opt_skip "proposedNetworkPolicyAmendments";
    opt_skip "availableDecisions" ]

(* NetworkApprovalContext (v2, camelCase): host required
   string, protocol closed camelCase enum. *)
let validate_network_approval_context json =
  let* () = validate_no_duplicate_fields json [ "host"; "protocol" ] in
  let* () = validate_req_string_field json "host" in
  match J.find "protocol" json with
  | Some (J.String ("http" | "https" | "socks5Tcp" | "socks5Udp")) -> Ok ()
  | Some (J.String other) -> Error ("unknown variant `" ^ other ^ "`")
  | None -> Error "missing field `protocol`"
  | Some _ -> Error "invalid type for protocol, expected a string"

(* NetworkPolicyAmendment (v2): host required, action allow|deny;
   an unknown action must never degrade to allow. *)
let validate_network_policy_amendment json =
  let* () = validate_no_duplicate_fields json [ "host"; "action" ] in
  let* () = validate_req_string_field json "host" in
  match J.find "action" json with
  | Some (J.String ("allow" | "deny")) -> Ok ()
  | Some (J.String other) -> Error ("unknown variant `" ^ other ^ "`")
  | None -> Error "missing field `action`"
  | Some _ -> Error "invalid type for action, expected a string"

(* CommandExecutionApprovalDecision (v2, camelCase externally
   tagged): unit variants are strings, amendment variants are
   single-key objects carrying the strict amendment shape. *)
let validate_approval_decision json =
  match json with
  | J.String ("accept" | "acceptForSession" | "decline" | "cancel") -> Ok ()
  | J.String other -> Error ("unknown variant `" ^ other ^ "`")
  | J.Object [ ("acceptWithExecpolicyAmendment", inner) ] ->
      let* () =
        validate_no_duplicate_fields inner [ "execpolicyAmendment" ]
      in
      (match J.find "execpolicyAmendment" inner with
       | Some (J.Array items)
         when List.for_all (fun item -> J.as_string item <> None) items ->
           Ok ()
       | None -> Error "missing field `execpolicyAmendment`"
       | Some _ ->
           Error
             "invalid type for execpolicyAmendment, expected a sequence of \
              strings")
  | J.Object [ ("applyNetworkPolicyAmendment", inner) ] ->
      let* () =
        validate_no_duplicate_fields inner [ "networkPolicyAmendment" ]
      in
      (match J.find "networkPolicyAmendment" inner with
       | Some amendment -> validate_network_policy_amendment amendment
       | None -> Error "missing field `networkPolicyAmendment`")
  | J.Object _ -> Error "unknown variant for approval decision"
  | _ -> Error "invalid type for approval decision"

(* CommandAction (v2, tag="type", camelCase). *)
let validate_command_action json =
  let* () =
    validate_no_duplicate_fields json
      [ "type"; "command"; "name"; "path"; "query" ]
  in
  match J.find "type" json with
  | Some (J.String "read") ->
      let* () = validate_req_string_field json "command" in
      let* () = validate_req_string_field json "name" in
      validate_req_string_field json "path"
  | Some (J.String "listFiles") ->
      let* () = validate_req_string_field json "command" in
      validate_opt_string_field json "path"
  | Some (J.String "search") ->
      let* () = validate_req_string_field json "command" in
      let* () = validate_opt_string_field json "query" in
      validate_opt_string_field json "path"
  | Some (J.String "unknown") -> validate_req_string_field json "command"
  | Some (J.String other) -> Error ("unknown variant `" ^ other ^ "`")
  | Some _ -> Error "invalid type for type, expected a string"
  | None -> Error "missing field `type`"

let validate_opt_array_items json name validate =
  match J.find name json with
  | None -> Ok ()
  | Some (J.Array items) ->
      let rec go = function
        | [] -> Ok ()
        | item :: rest ->
            let* () = validate item in
            go rest
      in
      go items
  | Some _ -> Error ("invalid type for " ^ name ^ ", expected a sequence")

let command_execution_request_approval_params_of_json json =
  let* normalized =
    normalize_specs command_execution_request_approval_params_specs json
  in
  let* () =
    validate_enum_field normalized "kind"
      [ "command"; "humanCommand"; "writeStdin" ]
  in
  let* () = validate_req_string_field normalized "threadId" in
  let* () = validate_req_string_field normalized "turnId" in
  let* () = validate_req_string_field normalized "itemId" in
  let* () = validate_req_int64_field normalized "startedAtMs" in
  let* () = validate_opt_string_field normalized "approvalId" in
  let* () = validate_opt_string_field normalized "environmentId" in
  let* () = validate_opt_string_field normalized "reason" in
  let* () =
    match J.find "networkApprovalContext" normalized with
    | None -> Ok ()
    | Some context -> validate_network_approval_context context
  in
  let* () = validate_opt_string_field normalized "command" in
  let* () = validate_opt_string_field normalized "cwd" in
  let* () =
    validate_opt_array_items normalized "commandActions"
      validate_command_action
  in
  let* () =
    match J.find "additionalPermissions" normalized with
    | None -> Ok ()
    | Some permissions ->
        Result.map (fun _ -> ())
          (additional_permission_profile_of_json permissions)
  in
  let* () =
    match J.find "proposedExecpolicyAmendment" normalized with
    | None -> Ok ()
    | Some (J.Array items)
      when List.for_all (fun item -> J.as_string item <> None) items ->
        Ok ()
    | Some _ ->
        Error
          "invalid type for proposedExecpolicyAmendment, expected a \
           sequence of strings"
  in
  let* () =
    validate_opt_array_items normalized "proposedNetworkPolicyAmendments"
      validate_network_policy_amendment
  in
  let* () =
    validate_opt_array_items normalized "availableDecisions"
      validate_approval_decision
  in
  Ok normalized

let permissions_request_approval_params_specs =
  [ req "threadId";
    req "turnId";
    req "itemId";
    def "environmentId" J.Null;
    req "startedAtMs";
    req "cwd";
    opt "reason";
    req "permissions" ]

let permissions_request_approval_params_of_json json =
  let* normalized =
    normalize_specs permissions_request_approval_params_specs json
  in
  let* () = validate_req_string_field normalized "threadId" in
  let* () = validate_req_string_field normalized "turnId" in
  let* () = validate_req_string_field normalized "itemId" in
  let* () = validate_opt_string_field normalized "environmentId" in
  let* () = validate_req_int64_field normalized "startedAtMs" in
  let* () = validate_req_string_field normalized "cwd" in
  let* () = validate_opt_string_field normalized "reason" in
  match J.find "permissions" normalized with
  | Some permissions ->
      let* permissions = request_permission_profile_of_json permissions in
      Ok
        (J.Object
           (List.map
              (fun (key, value) ->
                if key = "permissions" then (key, permissions)
                else (key, value))
              (fields_of normalized)))
  | None -> Error "missing field `permissions`"

let permissions_request_approval_params_to_json =
  permissions_request_approval_params_of_json

let permission_grant_scope_variants = [ "turn"; "session" ]

let permissions_request_approval_response_specs =
  [ req "permissions";
    def "scope" (J.String "turn");
    opt_skip "strictAutoReview" ]

let permissions_request_approval_response_of_json json =
  let* normalized =
    normalize_specs permissions_request_approval_response_specs json
  in
  let* () =
    validate_enum_field normalized "scope" permission_grant_scope_variants
  in
  let* () = validate_opt_bool_field normalized "strictAutoReview" in
  match J.find "permissions" normalized with
  | Some permissions ->
      let* permissions = granted_permission_profile_of_json permissions in
      Ok
        (J.Object
           (List.map
              (fun (key, value) ->
                if key = "permissions" then (key, permissions)
                else (key, value))
              (fields_of normalized)))
  | None -> Error "missing field `permissions`"

let permissions_request_approval_response_to_json =
  permissions_request_approval_response_of_json

(* ---- fs / shell command ---- *)

let fs_get_metadata_response_specs =
  [ req "isDirectory";
    req "isFile";
    req "isSymlink";
    req "createdAtMs";
    req "modifiedAtMs";
    opt "sizeBytes" ]

let fs_get_metadata_response_of_json json =
  normalize_specs fs_get_metadata_response_specs json

let fs_get_metadata_response_to_json = fs_get_metadata_response_of_json

let fs_read_file_response_specs = [ req "dataBase64" ]

let fs_read_file_response_of_json json =
  normalize_specs fs_read_file_response_specs json

let fs_read_file_response_to_json = fs_read_file_response_of_json

let absolute_path_specs names =
  List.map req names

let validate_absolute_paths json names =
  List.fold_left
    (fun acc name ->
      let* () = acc in
      validate_absolute_path_field json name)
    (Ok ()) names

let fs_read_file_params_of_json json =
  let* normalized = normalize_specs (absolute_path_specs [ "path" ]) json in
  let* () = validate_absolute_paths normalized [ "path" ] in
  Ok normalized

let fs_read_file_params_to_json = fs_read_file_params_of_json

let fs_create_directory_params_specs = [ req "path"; opt "recursive" ]

let fs_create_directory_params_of_json json =
  let* normalized = normalize_specs fs_create_directory_params_specs json in
  let* () = validate_absolute_paths normalized [ "path" ] in
  Ok normalized

let fs_create_directory_params_to_json = fs_create_directory_params_of_json

let fs_write_file_params_specs = [ req "path"; req "dataBase64" ]

let fs_write_file_params_of_json json =
  let* normalized = normalize_specs fs_write_file_params_specs json in
  let* () = validate_absolute_paths normalized [ "path" ] in
  Ok normalized

let fs_write_file_params_to_json = fs_write_file_params_of_json

let fs_copy_params_specs =
  [ req "sourcePath"; req "destinationPath"; bool_skip "recursive" ]

let fs_copy_params_of_json json =
  let* normalized = normalize_specs fs_copy_params_specs json in
  let* () =
    validate_absolute_paths normalized [ "sourcePath"; "destinationPath" ]
  in
  Ok normalized

let fs_copy_params_to_json = fs_copy_params_of_json

let thread_shell_command_params_specs =
  [ req "threadId"; req "command"; opt "timeoutMs" ]

let thread_shell_command_params_of_json json =
  normalize_specs thread_shell_command_params_specs json

let thread_shell_command_params_to_json = thread_shell_command_params_of_json

let thread_shell_command_response_of_json json =
  normalize_specs [] json

let thread_shell_command_response_to_json =
  thread_shell_command_response_of_json

let fs_changed_notification_specs = [ req "watchId"; req "changedPaths" ]

let fs_changed_notification_of_json json =
  let* normalized = normalize_specs fs_changed_notification_specs json in
  match J.find "changedPaths" normalized with
  | Some (J.Array paths)
    when List.for_all
           (function
             | J.String path -> is_absolute_native_path path | _ -> false)
           paths ->
      Ok normalized
  | _ -> Error "invalid type for changedPaths"

let fs_changed_notification_to_json = fs_changed_notification_of_json

(* ---- command/exec + process/spawn ---- *)

let command_exec_params_specs =
  [ req "command";
    opt "processId";
    bool_skip "tty";
    bool_skip "streamStdin";
    bool_skip "streamStdoutStderr";
    opt "outputBytesCap";
    bool_skip "disableOutputCap";
    bool_skip "disableTimeout";
    opt "timeoutMs";
    opt "cwd";
    opt "env";
    nested_opt "size" [ req "rows"; req "cols" ];
    opt "sandboxPolicy";
    opt "permissionProfile" ]

(* Present-field typing (unit-test round 18): command is a
   Vec<String> argv, outputBytesCap Option<usize>, timeoutMs
   Option<i64>, env HashMap<String, Option<String>>, size
   CommandExecTerminalSize (u16 rows/cols).  sandboxPolicy is
   validated by the envelope layer, which can reach the
   SandboxPolicy codec in the exec-policy module. *)
let validate_command_exec_fields normalized =
  validate_all
    [ check_req_string_array_field normalized "command";
      check_opt_string_field normalized "processId";
      check_opt_u64_field normalized "outputBytesCap";
      check_opt_i64_field normalized "timeoutMs";
      check_opt_string_field normalized "cwd";
      check_opt_env_map_field normalized "env";
      check_opt_terminal_size_field normalized "size";
      check_opt_string_field normalized "permissionProfile" ]

let command_exec_params_of_json json =
  let* normalized = normalize_specs command_exec_params_specs json in
  let* () = validate_command_exec_fields normalized in
  Ok normalized

let command_exec_params_to_json = command_exec_params_of_json

(* outputBytesCap/timeoutMs are Option<Option<_>> with
   skip_serializing_if None: omitted (server default) vs null
   (disabled) vs value stay distinct on the wire. *)
let process_spawn_params_specs =
  [ req "command";
    req "processHandle";
    req "cwd";
    bool_skip "tty";
    bool_skip "streamStdin";
    bool_skip "streamStdoutStderr";
    double_opt "outputBytesCap";
    double_opt "timeoutMs";
    opt "env";
    nested_opt "size" [ req "rows"; req "cols" ] ]

let process_spawn_params_of_json json =
  let* normalized = normalize_specs process_spawn_params_specs json in
  let* () =
    validate_all
      [ check_req_string_array_field normalized "command";
        check_req_string_field normalized "processHandle";
        check_opt_u64_field normalized "outputBytesCap";
        check_opt_i64_field normalized "timeoutMs";
        check_opt_env_map_field normalized "env";
        check_opt_terminal_size_field normalized "size";
        validate_absolute_paths normalized [ "cwd" ] ]
  in
  Ok normalized

let process_spawn_params_to_json = process_spawn_params_of_json
