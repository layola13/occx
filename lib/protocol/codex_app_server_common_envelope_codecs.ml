(* App-server common envelope codecs (round 13, 2026-12-24),
   semantic 1:1 for the protocol/common.rs surface its unit tests
   exercise. Upstream (52baeae):
   - client_request_definitions! / server_request_definitions! /
     server_notification_definitions! /
     client_notification_definitions! macro arms: internally
     tagged {method, id, params} request envelopes, {method, id,
     response} response envelopes, {method, params} notifications
     (unit client notification has no params field),
     ClientRequest::id/method_name/serialization_scope (the
     serialization_scope_expr! arms), TryFrom<JSONRPCRequest>
     (trace dropped, params inserted only when present), and the
     ExperimentalApi fold (variant reason wins, inspect_params
     delegates to params field reasons).
   - The params/response/notification payload serde shapes the
     common.rs tests construct: v1 InitializeParams/
     InitializeCapabilities/GetConversationSummaryParams
     (untagged)/ExecCommandApprovalParams, v2 ThreadSectionMove,
     LoginAccountParams/Account (tag = "type"), GetAccount,
     ModelList, Apps*, EnvironmentAdd (redacted bearer token in
     Debug), Fs*, ExperimentalFeatureList, background terminals,
     ThreadRealtimeStart (double-option prompt, legacy
     codexResponseHandoffPrefix ignored as an unknown field),
     ThreadRealtimeAppendSpeech, ThreadStartResponse + Thread,
     GetAccountTokenUsageResponse (legacy threadUsage default),
     McpServerElicitationRequestParams (flattened mode-tagged
     request), ChatgptAuthTokensRefresh, AttestationGenerate,
     CommandExecutionRequestApproval response/params experimental
     field, ThreadSortKey (snake_case), and ThreadId plain-string
     wire form.
   Modelled deltas, as in prior rounds: payloads are the camelCase
   wire JSON upstream serde produces/consumes; a typed value is
   its normalized wire rendering (Option fields render null
   unless skip_serializing_if, bool defaults skip when false,
   serde defaults fill on decode, unknown fields are dropped as
   serde ignores them). The eleven client variants that used to
   keep their params object as unvalidated typed wire
   (Pass_object) delegate to the strict v2 params codecs since
   unit-test round 17, so a forged approvalPolicy / sandbox /
   identity field errors on the main decode path; their
   method/scope/experimental arms are transcribed exactly.
   Unit-test rounds 18-19: the mutating / exec / fs /
   environment / initialize and read/list Object_specs client
   variants validate present fields instead of keeping forged
   values as typed wire.  Unit-test round 20: the Nullable
   account read arms, the tagged account/login/start variants
   and the untagged getConversationSummary arms delegate to
   Codex_app_server_account_params_codecs for the same
   present-field typing (closed appBrand/providerId enums,
   ThreadId UUID shape, untagged variant order).
   Unit-test round 21: the eight server-notification arms
   delegate to Codex_app_server_notification_params_codecs
   for the same present-field typing (ThreadStatus tag,
   goal status/counters, ThreadSettings approval/sandbox/
   reviewer/collaboration surfaces, safety-buffering flag,
   realtime version, audio chunk ranges).
   Unit-test round 22: the tagged Account /
   LoginAccountResponse shapes and the GetAccountResponse
   wrapper delegate to
   Codex_app_server_account_response_codecs for the same
   present-field typing (planType serde(other) fold,
   bedrock managed-credentials bool, login id / auth URL /
   user code strings, workspace routing override), and
   make_client_response validates the LoginAccount /
   GetAccount responses instead of dropping them to an
   empty object.
   Serialization scope reads the key field from normalized
   params, matching the macro field paths.
   ococ overlap (registered only, per standing rule): ococ has no
   codex app-server common envelope surface; nothing reused. *)

module J = Codex_json
module W = Codex_app_server_v2_wire_codecs
module Mcp_wire = Codex_app_server_v2_exec_policy_mcp_codecs
module Thread_turn = Codex_app_server_v2_thread_turn_codecs
module Plugin = Codex_app_server_v2_item_plugin_codecs
module Account_params = Codex_app_server_account_params_codecs
module Notification_params =
  Codex_app_server_notification_params_codecs
module Account_response = Codex_app_server_account_response_codecs

let ( let* ) = Result.bind

(* ---- field specs: serde field rules ---- *)

type field_kind =
  | Required
  | Required_value (* required serde_json::Value: null is legitimate *)
  | Required_nullable (* deserialize_with Option::deserialize *)
  | Optional_null (* Option<T>: missing -> None -> null *)
  | Optional_skip (* skip_serializing_if Option::is_none *)
  | Bool_default_skip_false
  | Bool_default
  | Default_value of J.t
  | Double_option_skip (* Option<Option<T>> double-option helpers *)
  | Vec_skip_empty
  | Nested_required of field_spec list
  | Nested_skip of field_spec list
  | Nested_array_required of field_spec list

and field_spec = { fs_name : string; fs_kind : field_kind }

let req name = { fs_name = name; fs_kind = Required }
let req_value name = { fs_name = name; fs_kind = Required_value }
let req_null name = { fs_name = name; fs_kind = Required_nullable }
let opt name = { fs_name = name; fs_kind = Optional_null }
let opt_skip name = { fs_name = name; fs_kind = Optional_skip }
let bool_skip name = { fs_name = name; fs_kind = Bool_default_skip_false }
let bool_def name = { fs_name = name; fs_kind = Bool_default }
let def name value = { fs_name = name; fs_kind = Default_value value }
let double_opt name = { fs_name = name; fs_kind = Double_option_skip }
let nested_req name specs =
  { fs_name = name; fs_kind = Nested_required specs }

let nested_skip name specs = { fs_name = name; fs_kind = Nested_skip specs }

let fields_of = function J.Object fields -> fields | _ -> []

let rec normalize_specs specs json =
  match json with
  | J.Object fields ->
      let rec go acc = function
        | [] -> Ok (J.Object (List.rev acc))
        | spec :: rest -> (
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
            match (spec.fs_kind, present) with
            | Required, None ->
                Error ("missing field `" ^ spec.fs_name ^ "`")
            | Required, Some J.Null ->
                Error ("invalid type: null for " ^ spec.fs_name)
            | Required, Some value -> emit value
            | Required_value, None ->
                Error ("missing field `" ^ spec.fs_name ^ "`")
            | Required_value, Some value -> emit value
            | Required_nullable, None ->
                Error ("missing field `" ^ spec.fs_name ^ "`")
            | Required_nullable, Some value -> emit value
            | Optional_null, None -> emit J.Null
            | Optional_null, Some value -> emit value
            | Optional_skip, (None | Some J.Null) -> omit ()
            | Optional_skip, Some value -> emit value
            | Bool_default_skip_false, (None | Some (J.Bool false)) -> omit ()
            | Bool_default_skip_false, Some (J.Bool true as value) -> emit value
            | Bool_default_skip_false, Some _ ->
                Error ("invalid type: expected bool for " ^ spec.fs_name)
            | Bool_default, None -> emit (J.Bool false)
            | Bool_default, Some (J.Bool _ as value) -> emit value
            | Bool_default, Some _ ->
                Error ("invalid type: expected bool for " ^ spec.fs_name)
            | Default_value value, None -> emit value
            | Default_value _, Some value -> emit value
            | Double_option_skip, None -> omit ()
            | Double_option_skip, Some value -> emit value
            | Vec_skip_empty, (None | Some (J.Array [])) -> omit ()
            | Vec_skip_empty, Some (J.Array _ as value) -> emit value
            | Vec_skip_empty, Some _ ->
                Error ("invalid type: expected array for " ^ spec.fs_name)
            | Nested_required _, None ->
                Error ("missing field `" ^ spec.fs_name ^ "`")
            | Nested_required inner, Some value ->
                let* normalized = normalize_specs inner value in
                emit normalized
            | Nested_skip _, (None | Some J.Null) -> omit ()
            | Nested_skip inner, Some value ->
                let* normalized = normalize_specs inner value in
                emit normalized
            | Nested_array_required _, None ->
                Error ("missing field `" ^ spec.fs_name ^ "`")
            | Nested_array_required inner, Some (J.Array items) ->
                let rec map_items acc = function
                  | [] -> Ok (List.rev acc)
                  | item :: tl ->
                      let* normalized = normalize_specs inner item in
                      map_items (normalized :: acc) tl
                in
                let* normalized = map_items [] items in
                emit (J.Array normalized)
            | Nested_array_required _, Some _ ->
                Error ("invalid type for " ^ spec.fs_name))
      in
      go [] specs
  | J.Null -> Error "invalid type: null, expected struct"
  | _ -> Error "invalid type, expected struct"

(* Internally tagged enum payload: {tag, ...fields}. *)
let count_field name = function
  | J.Object fields ->
      List.length (List.filter (fun (k, _) -> k = name) fields)
  | _ -> 0

let normalize_tagged tag_field variants json =
  if count_field tag_field json > 1 then
    Error ("duplicate field `" ^ tag_field ^ "`")
  else
  match J.find tag_field json with
  | Some (J.String tag) -> (
      match List.assoc_opt tag variants with
      | None -> Error ("unknown variant `" ^ tag ^ "`")
      | Some specs ->
          let* normalized = normalize_specs specs json in
          Ok
            (J.Object
               ((tag_field, J.String tag) :: fields_of normalized)))
  | _ -> Error ("missing field `" ^ tag_field ^ "`")

(* Untagged enum: first variant whose required fields are present. *)
let normalize_untagged variants json =
  let rec go = function
    | [] -> Error "data did not match any variant of untagged enum"
    | specs :: rest -> (
        match normalize_specs specs json with
        | Ok _ as ok -> ok
        | Error _ -> go rest)
  in
  go variants

(* Flattened internally tagged enum inside a struct. *)
let normalize_flatten_tagged base_specs tag_field variants json =
  let* base = normalize_specs base_specs json in
  let* tagged = normalize_tagged tag_field variants json in
  Ok (J.Object (fields_of base @ fields_of tagged))

(* ---- payload specs transcribed from the v1/v2 types ---- *)

let initialize_capabilities_specs =
  [ bool_skip "requiredHumanApproval";
    bool_skip "explicitGatewayOauth";
    bool_def "experimentalApi";
    bool_def "requestAttestation";
    bool_skip "mcpServerOpenaiFormElicitation";
    opt "optOutNotificationMethods";
    opt_skip "extensions" ]

let initialize_specs =
  [ nested_req "clientInfo"
      [ req "name"; opt "title"; req "version" ];
    nested_skip "capabilities" initialize_capabilities_specs ]

let login_account_experimental_reasons =
  [ ("chatgptAuthTokens", "account/login/start.chatgptAuthTokens");
    ("amazonBedrock", "account/login/start.amazonBedrock");
    ( "amazonBedrockAccessKeys",
      "account/login/start.amazonBedrockAccessKeys" ) ]

let account_to_json = Account_response.account_to_json
let account_of_json = Account_response.account_of_json

let login_account_response_of_json =
  Account_response.login_account_response_of_json

let login_account_response_to_json =
  Account_response.login_account_response_to_json

let get_account_response_of_json =
  Account_response.get_account_response_of_json

let get_account_response_to_json =
  Account_response.get_account_response_to_json

let thread_specs =
  [ req "id";
    def "environments" J.Null;
    opt "extra";
    req "sessionId";
    opt "forkedFromId";
    opt "attachedToThreadId";
    opt "parentThreadId";
    req "preview";
    req "ephemeral";
    def "section" J.Null;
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

let thread_start_response_specs =
  [ bool_skip "isolatedDynamicTools";
    nested_req "thread" thread_specs;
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
    def "multiAgentMode" (J.String "explicitRequestOnly") ]

let token_usage_summary_specs =
  [ opt "lifetimeTokens";
    opt "peakDailyTokens";
    opt "longestRunningTurnSec";
    opt "currentStreakDays";
    opt "longestStreakDays" ]

let token_usage_response_specs =
  [ nested_req "summary" token_usage_summary_specs;
    opt "dailyUsageBuckets";
    def "threadUsage" J.Null ]

let get_account_token_usage_response_of_json json =
  normalize_specs token_usage_response_specs json

let get_account_token_usage_response_to_json json =
  normalize_specs token_usage_response_specs json

let installed_app_specs =
  [ req "id"; opt "runtimeName"; req "enabled"; req "callable" ]

let apps_installed_response_to_json json =
  normalize_specs
    [ { fs_name = "apps";
        fs_kind = Nested_array_required installed_app_specs } ]
    json

let realtime_start_specs =
  [ req "threadId";
    opt "clientManagedHandoffs";
    opt "delegationAckFiller";
    opt "flushTranscriptTailOnSessionEnd";
    opt "codexResponsesAsItems";
    opt "codexResponseItemPrefix";
    opt "codexResponseHandoffMode";
    bool_skip "backendReasoningStatus";
    opt "codexResponseHandoffChannelPrefixes";
    opt "model";
    req "outputModality";
    opt "includeStartupContext";
    opt "initialItems";
    opt "realtimeStartInstructions";
    opt "realtimeEndInstructions";
    double_opt "prompt";
    opt "realtimeSessionId";
    opt "voiceSessionId";
    opt "transport";
    opt "version" ]

let elicitation_base_specs =
  [ req "threadId"; opt "turnId"; req "serverName"; opt "environmentId" ]

(* ---- ThreadId / ThreadSortKey ---- *)

let thread_id_of_string text =
  let hex c =
    (c >= '0' && c <= '9')
    || (c >= 'a' && c <= 'f')
    || (c >= 'A' && c <= 'F')
  in
  let shape =
    String.length text = 36
    && List.for_all
         (fun i -> text.[i] = '-')
         [ 8; 13; 18; 23 ]
    && List.for_all
         (fun i -> List.mem i [ 8; 13; 18; 23 ] || hex text.[i])
         (List.init 36 Fun.id)
  in
  if shape then Ok text else Error ("invalid thread id: " ^ text)

let thread_id_to_json id = J.String id

let thread_id_of_json = function
  | J.String text -> thread_id_of_string text
  | _ -> Error "invalid type, expected a string"

let thread_sort_key_to_json = function
  | "CreatedAt" -> J.String "created_at"
  | "UpdatedAt" -> J.String "updated_at"
  | "RecencyAt" -> J.String "recency_at"
  | "SectionPosition" -> J.String "section_position"
  | other -> J.String other

(* ---- envelope definitions ---- *)

type request_id = Integer_id of int | String_id of string

let request_id_to_json = function
  | Integer_id value -> J.int value
  | String_id value -> J.String value

let request_id_of_json = function
  | J.Number text -> (
      (* serde i64 accepts only the JSON number spelling
         minus-then-digits JSON spelling; int_of_string also accepts
         0x.., +1, 01 and 1_0, which no wire decode produces. *)
      let digits =
        if String.length text > 0 && text.[0] = '-' then
          String.sub text 1 (String.length text - 1)
        else text
      in
      let spelling_ok =
        String.length digits > 0
        && (digits = "0" || digits.[0] <> '0')
        && String.for_all (fun c -> c >= '0' && c <= '9') digits
      in
      match if spelling_ok then int_of_string_opt text else None with
      | Some value -> Ok (Integer_id value)
      | None -> Error "invalid request id")
  | J.String text -> Ok (String_id text)
  | _ -> Error "invalid request id"

type serialization_scope =
  | Global of string
  | Global_shared_read of string
  | Thread of string
  | Thread_path of string
  | Command_exec_process of string
  | Process of string
  | Fuzzy_file_search_session of string
  | Fs_watch of string
  | Mcp_oauth of string

type scope_spec =
  | Scope_none
  | Scope_global of string
  | Scope_global_shared_read of string
  | Scope_thread of string
  | Scope_optional_thread of string
  | Scope_thread_or_path of string * string
  | Scope_optional_command_process of string
  | Scope_command_process of string
  | Scope_process_handle of string
  | Scope_fuzzy_session of string
  | Scope_fs_watch of string
  | Scope_mcp_oauth of string

type experimental_spec =
  | Exp_none
  | Exp_reason of string
  | Exp_inspect_fields of (string * string) list
  | Exp_inspect_login_tag
  | Exp_inspect_granular_approval

type params_kind =
  | Unit_optional
  | Nullable_object of field_spec list
  | Object_specs of field_spec list
  | Tagged_params of string * (string * field_spec list) list
  | Untagged_params of field_spec list list
  | Flatten_tagged_params of
      field_spec list * string * (string * field_spec list) list
  | Custom_params of (J.t -> (J.t, string) result)
  | Nullable_custom_params of (J.t -> (J.t, string) result)

type definition = {
  def_variant : string;
  def_method : string;
  def_params : params_kind;
  def_scope : scope_spec;
  def_experimental : experimental_spec;
}

let define variant method_ params scope experimental =
  { def_variant = variant;
    def_method = method_;
    def_params = params;
    def_scope = scope;
    def_experimental = experimental }

(* ---- round 18 strict Object_specs params decoders ----
   normalize_specs checks presence/defaults/duplicates; these
   decoders additionally type-check present fields, matching
   upstream serde on the mutating / exec / fs / environment /
   initialize arms.  Unknown fields stay ignored and Option
   fields absent-or-null read None, as upstream. *)

let strict_specs_params specs validate json =
  let* normalized = normalize_specs specs json in
  let* () = validate normalized in
  Ok normalized

let req_string_fields names json =
  W.validate_all (List.map (W.check_req_string_field json) names)

let initialize_params_of_json json =
  strict_specs_params initialize_specs
    (fun normalized ->
      let client_info =
        Option.value (J.find "clientInfo" normalized) ~default:J.Null
      in
      let capabilities =
        Option.value (J.find "capabilities" normalized) ~default:J.Null
      in
      W.validate_all
        [ req_string_fields [ "name"; "version" ] client_info;
          W.check_opt_string_field client_info "title";
          W.check_opt_string_array_field capabilities
            "optOutNotificationMethods";
          W.check_opt_map_field capabilities "extensions" ])
    json

let thread_goal_origin_variants = [ "user"; "automatic" ]

let thread_goal_status_variants =
  [ "active"; "paused"; "blocked"; "usageLimited"; "budgetLimited";
    "complete" ]

let thread_goal_set_params_of_json json =
  strict_specs_params
    [ req "threadId"; opt "origin"; opt "objective"; opt "status";
      double_opt "tokenBudget" ]
    (fun normalized ->
      W.validate_all
        [ W.check_req_string_field normalized "threadId";
          W.check_opt_enum_field normalized "origin"
            thread_goal_origin_variants;
          W.check_opt_string_field normalized "objective";
          W.check_opt_enum_field normalized "status"
            thread_goal_status_variants;
          W.check_opt_i64_field normalized "tokenBudget" ])
    json

let thread_goal_clear_params_of_json json =
  strict_specs_params
    [ req "threadId"; opt "origin" ]
    (fun normalized ->
      W.validate_all
        [ W.check_req_string_field normalized "threadId";
          W.check_opt_enum_field normalized "origin"
            thread_goal_origin_variants ])
    json

let thread_section_move_params_of_json json =
  strict_specs_params
    [ req "threadId"; req_null "sectionId"; opt "beforeThreadId" ]
    (fun normalized ->
      W.validate_all
        [ W.check_req_string_field normalized "threadId";
          W.check_opt_string_field normalized "sectionId";
          W.check_opt_string_field normalized "beforeThreadId" ])
    json

let thread_background_terminals_list_params_of_json json =
  strict_specs_params
    [ req "threadId"; opt "cursor"; opt "limit" ]
    (fun normalized ->
      W.validate_all
        [ W.check_req_string_field normalized "threadId";
          W.check_opt_string_field normalized "cursor";
          W.check_opt_u32_field normalized "limit" ])
    json

let fs_get_metadata_params_of_json json =
  strict_specs_params [ req "path" ]
    (fun normalized -> W.validate_absolute_path_field normalized "path")
    json

let fs_watch_params_of_json json =
  strict_specs_params [ req "watchId"; req "path" ]
    (fun normalized ->
      W.validate_all
        [ W.check_req_string_field normalized "watchId";
          W.validate_absolute_path_field normalized "path" ])
    json

let environment_add_params_of_json json =
  strict_specs_params
    [ req "environmentId"; req "execServerUrl"; opt "authBearerToken";
      opt "websocketRequestId"; opt "connectTimeoutMs"; opt "skills" ]
    (fun normalized ->
      let skills =
        match J.find "skills" normalized with
        | None | Some J.Null -> Ok ()
        | Some ((J.Object _) as skills) ->
            let* () =
              W.validate_no_duplicate_fields skills [ "required" ]
            in
            W.check_opt_string_array_field skills "required"
        | Some _ -> Error "invalid type for skills, expected a struct"
      in
      W.validate_all
        [ req_string_fields [ "environmentId"; "execServerUrl" ]
            normalized;
          W.check_opt_string_field normalized "authBearerToken";
          W.check_opt_string_field normalized "websocketRequestId";
          W.check_opt_u64_field normalized "connectTimeoutMs";
          skills ])
    json

let command_exec_params_of_json json =
  let* normalized = W.command_exec_params_of_json json in
  let* () =
    match J.find "sandboxPolicy" normalized with
    | None | Some J.Null -> Ok ()
    | Some policy ->
        Result.map (fun _ -> ()) (Mcp_wire.sandbox_policy_of_json policy)
  in
  Ok normalized

let req_string_params names json =
  strict_specs_params (List.map req names) (req_string_fields names) json

(* ---- round 19 strict read/list params decoders ----
   Same contract as round 18 for the read/list arms:
   present fields are type-checked, closed enums stay
   closed, duplicate known fields error, unknown fields are
   ignored, Option fields read missing-or-null as None. *)

let opt_string_fields names json =
  W.validate_all (List.map (W.check_opt_string_field json) names)

let opt_bool_fields names json =
  W.validate_all (List.map (W.check_opt_bool_field json) names)

let pagination_fields json =
  W.validate_all
    [ W.check_opt_string_field json "cursor";
      W.check_opt_u32_field json "limit" ]

let skills_list_params_of_json json =
  strict_specs_params
    [ { fs_name = "cwds"; fs_kind = Vec_skip_empty };
      bool_skip "forceReload" ]
    (fun n -> W.check_opt_string_array_field n "cwds") json

let hooks_list_params_of_json json =
  strict_specs_params
    [ { fs_name = "cwds"; fs_kind = Vec_skip_empty }; opt "threadId" ]
    (fun normalized ->
      W.validate_all
        [ W.check_opt_string_array_field normalized "cwds";
          W.check_opt_string_field normalized "threadId" ])
    json

let apps_read_params_of_json json =
  strict_specs_params
    [ req "appIds"; opt "threadId"; bool_skip "includeTools" ]
    (fun normalized ->
      W.validate_all
        [ W.check_req_string_array_field normalized "appIds";
          W.check_opt_string_field normalized "threadId" ])
    json

let apps_list_params_of_json json =
  strict_specs_params
    [ opt "cursor"; opt "limit"; opt "threadId";
      bool_skip "forceRefetch" ]
    (fun n ->
      W.validate_all
        [ pagination_fields n; W.check_opt_string_field n "threadId" ])
    json

let apps_installed_params_of_json json =
  strict_specs_params [ opt "threadId"; bool_skip "forceRefresh" ]
    (fun n -> W.check_opt_string_field n "threadId") json

let model_list_params_of_json json =
  strict_specs_params
    [ opt "limit"; opt "cursor"; opt "includeHidden";
      opt "modelProvider" ]
    (fun normalized ->
      W.validate_all
        [ pagination_fields normalized;
          W.check_opt_bool_field normalized "includeHidden";
          W.check_opt_string_field normalized "modelProvider" ])
    json

let experimental_feature_list_params_of_json json =
  strict_specs_params
    [ opt "cursor"; opt "limit"; opt "threadId"; opt "names";
      opt "compact" ]
    (fun normalized ->
      W.validate_all
        [ pagination_fields normalized;
          W.check_opt_string_field normalized "threadId";
          W.check_opt_string_array_field normalized "names";
          W.check_opt_bool_field normalized "compact" ])
    json

let remote_control_pairing_status_params_of_json json =
  strict_specs_params [ opt "pairingCode"; opt "manualPairingCode" ]
    (opt_string_fields [ "pairingCode"; "manualPairingCode" ])
    json

let remote_control_clients_list_params_of_json json =
  strict_specs_params
    [ req "environmentId"; opt "cursor"; opt "limit"; opt "order" ]
    (fun normalized ->
      W.validate_all
        [ W.check_req_string_field normalized "environmentId";
          pagination_fields normalized;
          W.check_opt_enum_field normalized "order" [ "asc"; "desc" ] ])
    json

let config_read_params_of_json json =
  strict_specs_params
    [ bool_skip "includeLayers"; opt "excludeOrigins"; opt "cwd" ]
    (fun normalized ->
      W.validate_all
        [ W.check_opt_bool_field normalized "excludeOrigins";
          W.check_opt_string_field normalized "cwd" ])
    json

let replace_normalized_field json name value =
  J.Object
    (List.map
       (fun (key, old) -> if key = name then (key, value) else (key, old))
       (fields_of json))

let realtime_channel_prefixes_check json =
  match J.find "codexResponseHandoffChannelPrefixes" json with
  | None | Some J.Null -> Ok ()
  | Some (J.Object fields)
    when List.for_all
           (fun (_, value) ->
             match value with
             | J.Array items ->
                 List.for_all
                   (fun item -> J.as_string item <> None)
                   items
             | _ -> false)
           fields ->
      Ok ()
  | Some _ ->
      Error
        "invalid type for codexResponseHandoffChannelPrefixes, \
         expected a map of string to sequence of strings"

let realtime_initial_items_normalize json =
  match J.find "initialItems" json with
  | None | Some J.Null -> Ok json
  | Some (J.Array items) ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | item :: rest ->
            let* normalized =
              normalize_specs [ req "role"; req "text" ] item
            in
            let* () =
              W.validate_all
                [ W.check_req_enum_field normalized "role"
                    [ "user"; "developer"; "assistant" ];
                  W.check_req_string_field normalized "text" ]
            in
            go (normalized :: acc) rest
      in
      let* normalized = go [] items in
      Ok (replace_normalized_field json "initialItems" (J.Array normalized))
  | Some _ ->
      Error "invalid type for initialItems, expected a sequence"

let realtime_transport_normalize json =
  match J.find "transport" json with
  | None | Some J.Null -> Ok json
  | Some transport ->
      let* normalized =
        normalize_tagged "type"
          [ ("websocket", []);
            ("webrtc", [ req "sdp" ]);
            ( "existingCall",
              [ req "callId"; bool_skip "useVoiceBackendObserver" ] ) ]
          transport
      in
      let* () =
        match J.find "type" normalized with
        | Some (J.String "webrtc") ->
            W.check_req_string_field normalized "sdp"
        | Some (J.String "existingCall") ->
            W.check_req_string_field normalized "callId"
        | _ -> Ok ()
      in
      Ok (replace_normalized_field json "transport" normalized)

let thread_realtime_start_params_of_json json =
  let* normalized = normalize_specs realtime_start_specs json in
  let* () =
    W.validate_all
      [ W.check_req_string_field normalized "threadId";
        opt_bool_fields
          [ "clientManagedHandoffs"; "delegationAckFiller";
            "flushTranscriptTailOnSessionEnd";
            "codexResponsesAsItems"; "includeStartupContext" ]
          normalized;
        opt_string_fields
          [ "codexResponseItemPrefix"; "model";
            "realtimeStartInstructions"; "realtimeEndInstructions";
            "prompt"; "realtimeSessionId"; "voiceSessionId" ]
          normalized;
        W.check_opt_enum_field normalized "codexResponseHandoffMode"
          [ "thinking"; "commentary"; "bemTags" ];
        W.check_req_enum_field normalized "outputModality"
          [ "text"; "audio" ];
        W.check_opt_enum_field normalized "version"
          [ "v1"; "v2"; "v3" ];
        realtime_channel_prefixes_check normalized ]
  in
  let* normalized = realtime_initial_items_normalize normalized in
  realtime_transport_normalize normalized


let client_definitions =
  [ define "Initialize" "initialize"
      (Custom_params initialize_params_of_json) Scope_none Exp_none;
    define "ThreadStart" "thread/start"
      (Custom_params Thread_turn.thread_start_params_of_json) Scope_none
      Exp_inspect_granular_approval;
    define "ThreadResume" "thread/resume"
      (Custom_params Thread_turn.thread_resume_params_of_json)
      (Scope_thread_or_path ("threadId", "path"))
      Exp_inspect_granular_approval;
    define "ThreadFork" "thread/fork"
      (Custom_params W.thread_fork_params_of_json)
      (Scope_thread_or_path ("threadId", "path"))
      Exp_inspect_granular_approval;
    define "ThreadArchive" "thread/archive"
      (Custom_params (req_string_params [ "threadId" ]))
      (Scope_thread "threadId") Exp_none;
    define "ThreadGoalSet" "thread/goal/set"
      (Custom_params thread_goal_set_params_of_json)
      (Scope_thread "threadId") Exp_none;
    define "ThreadGoalGet" "thread/goal/get"
      (Custom_params (req_string_params [ "threadId" ]))
      (Scope_thread "threadId") Exp_none;
    define "ThreadGoalClear" "thread/goal/clear"
      (Custom_params thread_goal_clear_params_of_json)
      (Scope_thread "threadId") Exp_none;
    define "ThreadSectionMove" "thread/section/move"
      (Custom_params thread_section_move_params_of_json)
      (Scope_thread "threadId") Exp_none;
    define "MemoryReset" "memory/reset" Unit_optional
      (Scope_global "memory") (Exp_reason "memory/reset");
    define "ThreadApproveGuardianDeniedAction"
      "thread/approveGuardianDeniedAction"
      (Custom_params
         (strict_specs_params [ req "threadId"; req_value "event" ]
            (req_string_fields [ "threadId" ])))
      (Scope_thread "threadId") Exp_none;
    define "ThreadBackgroundTerminalsClean"
      "thread/backgroundTerminals/clean"
      (Custom_params (req_string_params [ "threadId" ]))
      (Scope_thread "threadId")
      (Exp_reason "thread/backgroundTerminals/clean");
    define "ThreadBackgroundTerminalsList"
      "thread/backgroundTerminals/list"
      (Custom_params thread_background_terminals_list_params_of_json)
      (Scope_thread "threadId")
      (Exp_reason "thread/backgroundTerminals/list");
    define "ThreadBackgroundTerminalsTerminate"
      "thread/backgroundTerminals/terminate"
      (Custom_params (req_string_params [ "threadId"; "processId" ]))
      (Scope_thread "threadId")
      (Exp_reason "thread/backgroundTerminals/terminate");
    define "ThreadTurnsList" "thread/turns/list"
      (Custom_params W.thread_turns_list_params_of_json) Scope_none
      Exp_none;
    define "ThreadItemsList" "thread/items/list"
      (Custom_params W.thread_items_list_params_of_json) Scope_none
      Exp_none;
    define "SkillsList" "skills/list"
      (Custom_params skills_list_params_of_json)
      (Scope_global_shared_read "config") Exp_none;
    define "SkillsExtraRootsSet" "skills/extraRoots/set"
      (Custom_params Plugin.skills_extra_roots_set_params_of_json)
      (Scope_global "config") Exp_none;
    define "HooksList" "hooks/list"
      (Custom_params hooks_list_params_of_json)
      (Scope_global_shared_read "config") Exp_none;
    define "MarketplaceRemove" "marketplace/remove"
      (Custom_params (req_string_params [ "marketplaceName" ]))
      (Scope_global "config") Exp_none;
    define "PluginList" "plugin/list"
      (Custom_params Plugin.plugin_list_params_of_json) Scope_none Exp_none;
    define "PluginInstalled" "plugin/installed"
      (Custom_params Plugin.plugin_installed_params_of_json) Scope_none
      Exp_none;
    define "PluginRead" "plugin/read"
      (Custom_params Plugin.plugin_read_params_of_json) Scope_none Exp_none;
    define "AppsRead" "app/read"
      (Custom_params apps_read_params_of_json)
      Scope_none Exp_none;
    define "AppsList" "app/list"
      (Custom_params apps_list_params_of_json)
      Scope_none Exp_none;
    define "AppsInstalled" "app/installed"
      (Custom_params apps_installed_params_of_json) Scope_none
      Exp_none;
    define "FsReadFile" "fs/readFile"
      (Custom_params W.fs_read_file_params_of_json) Scope_none Exp_none;
    define "FsGetMetadata" "fs/getMetadata"
      (Custom_params fs_get_metadata_params_of_json) Scope_none Exp_none;
    define "FsWatch" "fs/watch" (Custom_params fs_watch_params_of_json)
      (Scope_fs_watch "watchId") Exp_none;
    define "PluginInstall" "plugin/install"
      (Custom_params Plugin.plugin_install_params_of_json)
      (Scope_global "config") Exp_none;
    define "PluginUninstall" "plugin/uninstall"
      (Custom_params Plugin.plugin_uninstall_params_of_json)
      (Scope_global "config") Exp_none;
    define "ThreadRealtimeStart" "thread/realtime/start"
      (Custom_params thread_realtime_start_params_of_json)
      (Scope_thread "threadId")
      (Exp_reason "thread/realtime/start");
    define "ThreadRealtimeAppendSpeech" "thread/realtime/appendSpeech"
      (Custom_params (req_string_params [ "threadId"; "text" ]))
      (Scope_thread "threadId")
      (Exp_reason "thread/realtime/appendSpeech");
    define "ModelList" "model/list"
      (Custom_params model_list_params_of_json)
      Scope_none Exp_none;
    define "ModelProviderCapabilitiesRead"
      "modelProvider/capabilities/read" (Object_specs []) Scope_none Exp_none;
    define "ExperimentalFeatureList" "experimentalFeature/list"
      (Custom_params experimental_feature_list_params_of_json)
      (Scope_global "config") Exp_none;
    define "RemoteControlPairingStart" "remoteControl/pairing/start"
      (Object_specs [ bool_skip "manualCode" ])
      (Scope_global "remote-control-pairing")
      (Exp_reason "remoteControl/pairing/start");
    define "RemoteControlPairingStatus" "remoteControl/pairing/status"
      (Custom_params remote_control_pairing_status_params_of_json)
      (Scope_global_shared_read "remote-control-pairing")
      (Exp_reason "remoteControl/pairing/status");
    define "RemoteControlClientsList" "remoteControl/client/list"
      (Custom_params remote_control_clients_list_params_of_json)
      (Scope_global_shared_read "remote-control-clients")
      (Exp_reason "remoteControl/client/list");
    define "RemoteControlClientsRevoke" "remoteControl/client/revoke"
      (Custom_params (req_string_params [ "environmentId"; "clientId" ]))
      (Scope_global "remote-control-clients")
      (Exp_reason "remoteControl/client/revoke");
    define "CollaborationModeList" "collaborationMode/list"
      (Object_specs []) Scope_none Exp_none;
    define "EnvironmentAdd" "environment/add"
      (Custom_params environment_add_params_of_json)
      (Scope_global "environment") (Exp_reason "environment/add");
    define "McpServerOauthLogin" "mcpServer/oauth/login"
      (Custom_params Mcp_wire.mcp_server_oauth_login_params_of_json)
      (Scope_mcp_oauth "name") Exp_none;
    define "McpResourceRead" "mcpServer/resource/read"
      (Custom_params Mcp_wire.mcp_resource_read_params_of_json)
      (Scope_optional_thread "threadId") Exp_none;
    define "LoginAccount" "account/login/start"
      (Custom_params Account_params.login_account_params_of_json)
      (Scope_global "account-auth") Exp_inspect_login_tag;
    define "LogoutAccount" "account/logout" Unit_optional
      (Scope_global "account-auth") Exp_none;
    define "GetAccountRateLimits" "account/rateLimits/read"
      (Nullable_custom_params
         Account_params.get_account_rate_limits_params_of_json)
      Scope_none Exp_none;
    define "GetAccountTokenUsage" "account/usage/read"
      (Nullable_custom_params
         Account_params.get_account_token_usage_params_of_json)
      Scope_none Exp_none;
    define "GetWorkspaceMessages" "account/workspaceMessages/read"
      Unit_optional Scope_none Exp_none;
    define "SendAddCreditsNudgeEmail" "account/sendAddCreditsNudgeEmail"
      (Custom_params
         (strict_specs_params [ req "creditType" ] (fun normalized ->
              W.check_req_enum_field normalized "creditType"
                [ "credits"; "usage_limit" ])))
      (Scope_global "account-auth") Exp_none;
    define "OneOffCommandExec" "command/exec"
      (Custom_params command_exec_params_of_json)
      (Scope_optional_command_process "processId")
      (Exp_inspect_fields
         [ ("permissionProfile", "command/exec.permissionProfile") ]);
    define "ConfigRead" "config/read"
      (Custom_params config_read_params_of_json)
      (Scope_global_shared_read "config") Exp_none;
    define "ConfigRequirementsRead" "configRequirements/read" Unit_optional
      (Scope_global_shared_read "config") Exp_none;
    define "GetAccount" "account/read"
      (Object_specs [ bool_skip "refreshToken" ])
      (Scope_global "account-auth") Exp_none;
    define "GetConversationSummary" "getConversationSummary"
      (Custom_params
         Account_params.get_conversation_summary_params_of_json)
      Scope_none Exp_none;
    define "FuzzyFileSearchSessionUpdate" "fuzzyFileSearch/sessionUpdate"
      (Custom_params (req_string_params [ "sessionId"; "query" ]))
      (Scope_fuzzy_session "sessionId")
      (Exp_reason "fuzzyFileSearch/sessionUpdate") ]

(* ---- server-request payload codecs (unit-test round 16) ----
   Upstream server_request_definitions! has ten variants; the
   envelope previously defined five and left the approval
   payloads untyped, so a forged decision / identity /
   amendment decoded as a valid approval.  Every variant now
   carries its upstream params/response serde shape: present
   fields are type-checked, closed enums stay closed,
   duplicate known fields error, unknown fields are ignored,
   Option fields read missing-or-null as None.  Command and
   permissions payloads delegate to the round-15 strict v2
   wire codecs; elicitation delegates to the typed MCP wire
   codecs (form requestedSchema is McpElicitationSchema,
   openai/form and openaiForm keep it an opaque Value). *)

let v_req_string json name =
  match J.find name json with
  | Some (J.String _) -> Ok ()
  | None -> Error ("missing field `" ^ name ^ "`")
  | Some _ -> Error ("invalid type for " ^ name ^ ", expected a string")

let v_opt_string json name =
  match J.find name json with
  | None | Some J.Null | Some (J.String _) -> Ok ()
  | Some _ -> Error ("invalid type for " ^ name ^ ", expected a string")

let v_req_i64 json name =
  match J.find name json with
  | Some value -> (
      match J.as_int64 value with
      | Some _ -> Ok ()
      | None -> Error ("invalid type for " ^ name ^ ", expected i64"))
  | None -> Error ("missing field `" ^ name ^ "`")

let v_opt_u64 json name =
  match J.find name json with
  | None | Some J.Null -> Ok ()
  | Some (J.Number text)
    when String.length text > 0
         && String.for_all (fun c -> c >= '0' && c <= '9') text
         && (String.length text < 20
             || (String.length text = 20
                 && text <= "18446744073709551615")) ->
      Ok ()
  | Some _ -> Error ("invalid type for " ^ name ^ ", expected u64")

let v_string_array value name =
  match value with
  | J.Array items
    when List.for_all (fun item -> J.as_string item <> None) items ->
      Ok ()
  | _ ->
      Error
        ("invalid type for " ^ name ^ ", expected a sequence of strings")

let v_enum json name variants =
  match J.find name json with
  | Some (J.String tag) when List.mem tag variants -> Ok ()
  | Some (J.String other) -> Error ("unknown variant `" ^ other ^ "`")
  | None -> Error ("missing field `" ^ name ^ "`")
  | Some _ -> Error ("invalid type for " ^ name ^ ", expected a string")

let replace_field json name value =
  J.Object
    (List.map
       (fun (key, old) -> if key = name then (key, value) else (key, old))
       (fields_of json))

let map_result f items =
  let rec go acc = function
    | [] -> Ok (List.rev acc)
    | item :: rest ->
        let* mapped = f item in
        go (mapped :: acc) rest
  in
  go [] items

(* FileChangeRequestApproval (v2/item.rs). *)
let file_change_params_of_json json =
  let* normalized =
    normalize_specs
      [ req "threadId"; req "turnId"; req "itemId"; req "startedAtMs";
        opt "reason"; opt "grantRoot" ]
      json
  in
  let* () = v_req_string normalized "threadId" in
  let* () = v_req_string normalized "turnId" in
  let* () = v_req_string normalized "itemId" in
  let* () = v_req_i64 normalized "startedAtMs" in
  let* () = v_opt_string normalized "reason" in
  let* () = v_opt_string normalized "grantRoot" in
  Ok normalized

let decision_response_of_json variants json =
  let* normalized = normalize_specs [ req "decision" ] json in
  let* () = v_enum normalized "decision" variants in
  Ok normalized

(* ToolRequestUserInput (v2/item.rs): the wire form reads
   isBlocking as Option<bool> defaulting true and
   autoResolutionMs as Option<u64>. *)
let user_input_question_of_json json =
  let* normalized =
    normalize_specs
      [ req "id"; req "header"; req "question"; bool_def "isOther";
        bool_def "isSecret"; opt "options" ]
      json
  in
  let* () = v_req_string normalized "id" in
  let* () = v_req_string normalized "header" in
  let* () = v_req_string normalized "question" in
  match J.find "options" normalized with
  | None | Some J.Null -> Ok normalized
  | Some (J.Array options) ->
      let* options =
        map_result
          (fun option ->
            let* option =
              normalize_specs [ req "label"; req "description" ] option
            in
            let* () = v_req_string option "label" in
            let* () = v_req_string option "description" in
            Ok option)
          options
      in
      Ok (replace_field normalized "options" (J.Array options))
  | Some _ -> Error "invalid type for options, expected a sequence"

let tool_request_user_input_params_of_json json =
  let* normalized =
    normalize_specs
      [ req "threadId"; req "turnId"; req "itemId"; req "questions";
        opt "isBlocking"; opt "autoResolutionMs" ]
      json
  in
  let* () = v_req_string normalized "threadId" in
  let* () = v_req_string normalized "turnId" in
  let* () = v_req_string normalized "itemId" in
  let* () = v_opt_u64 normalized "autoResolutionMs" in
  let* is_blocking =
    match J.find "isBlocking" normalized with
    | None | Some J.Null -> Ok true
    | Some (J.Bool value) -> Ok value
    | Some _ -> Error "invalid type for isBlocking, expected a boolean"
  in
  match J.find "questions" normalized with
  | Some (J.Array questions) ->
      let* questions = map_result user_input_question_of_json questions in
      Ok
        (replace_field
           (replace_field normalized "questions" (J.Array questions))
           "isBlocking" (J.Bool is_blocking))
  | _ -> Error "invalid type for questions, expected a sequence"

let tool_request_user_input_response_of_json json =
  let* normalized = normalize_specs [ req "answers" ] json in
  match J.find "answers" normalized with
  | Some (J.Object answers) ->
      let* answers =
        map_result
          (fun (question_id, answer) ->
            let* answer = normalize_specs [ req "answers" ] answer in
            match J.find "answers" answer with
            | Some values ->
                let* () = v_string_array values "answers" in
                Ok (question_id, answer)
            | None -> Error "missing field `answers`")
          answers
      in
      Ok (replace_field normalized "answers" (J.Object answers))
  | _ -> Error "invalid type for answers, expected a map"

(* McpServerElicitationRequest: typed base fields plus the
   flattened mode-tagged request. *)
let elicitation_params_of_json json =
  let* base = normalize_specs elicitation_base_specs json in
  let* () = v_req_string base "threadId" in
  let* () = v_opt_string base "turnId" in
  let* () = v_req_string base "serverName" in
  let* () = v_opt_string base "environmentId" in
  let* request = Mcp_wire.elicitation_request_of_json json in
  Ok (J.Object (fields_of base @ fields_of request))

(* DynamicToolCall (v2/item.rs).  namespace is Option<String>:
   missing-or-null reads None, as serde Option fields do. *)
let dynamic_tool_call_params_of_json json =
  let* normalized =
    normalize_specs
      [ opt_skip "supportedResultFormat"; req "threadId"; req "turnId";
        req "callId"; opt "namespace"; req "tool"; req_value "arguments" ]
      json
  in
  let* () =
    match J.find "supportedResultFormat" normalized with
    | None -> Ok ()
    | Some _ -> v_enum normalized "supportedResultFormat" [ "structuredContent" ]
  in
  let* () = v_req_string normalized "threadId" in
  let* () = v_req_string normalized "turnId" in
  let* () = v_req_string normalized "callId" in
  let* () = v_opt_string normalized "namespace" in
  let* () = v_req_string normalized "tool" in
  Ok normalized

(* DynamicToolCallResult custom Deserialize: exactly one of
   contentItems / structuredContent / errorMessage is present
   (null counts as present), success is a required bool, and
   an error result requires success:false. *)
let dynamic_content_item_of_json json =
  let* normalized =
    normalize_tagged "type"
      [ ("inputText", [ req "text" ]);
        ("inputImage", [ req "imageUrl" ]);
        ("inputAudio", [ req "audioUrl" ]) ]
      json
  in
  let field =
    match J.find "type" normalized with
    | Some (J.String "inputText") -> "text"
    | Some (J.String "inputImage") -> "imageUrl"
    | _ -> "audioUrl"
  in
  let* () = v_req_string normalized field in
  Ok normalized

let dynamic_tool_call_result_of_json json =
  match json with
  | J.Object _ ->
      let* () =
        match
          List.find_opt
            (fun name -> count_field name json > 1)
            [ "success"; "contentItems"; "structuredContent";
              "errorMessage" ]
        with
        | Some name -> Error ("duplicate field `" ^ name ^ "`")
        | None -> Ok ()
      in
      let* success =
        match J.find "success" json with
        | Some (J.Bool value) -> Ok value
        | None -> Error "missing field `success`"
        | Some _ -> Error "invalid type for success, expected a boolean"
      in
      let present =
        List.filter_map
          (fun name ->
            Option.map (fun value -> (name, value)) (J.find name json))
          [ "contentItems"; "structuredContent"; "errorMessage" ]
      in
      (match present with
       | [ ("contentItems", J.Array items) ] ->
           let* items = map_result dynamic_content_item_of_json items in
           Ok
             (J.Object
                [ ("contentItems", J.Array items);
                  ("success", J.Bool success) ])
       | [ ("contentItems", _) ] ->
           Error "invalid type for contentItems, expected a sequence"
       | [ ("structuredContent", value) ] ->
           Ok
             (J.Object
                [ ("structuredContent", value);
                  ("success", J.Bool success) ])
       | [ ("errorMessage", J.String message) ] ->
           if success then
             Error "a dynamic tool error requires success: false"
           else
             Ok
               (J.Object
                  [ ("errorMessage", J.String message);
                    ("success", J.Bool false) ])
       | [ ("errorMessage", _) ] ->
           Error "invalid type for errorMessage, expected a string"
       | _ ->
           Error
             "expected exactly one of contentItems, structuredContent \
              or errorMessage")
  | _ -> Error "invalid type, expected struct"

(* ChatgptAuthTokensRefresh / AttestationGenerate. *)
let chatgpt_auth_tokens_refresh_params_of_json json =
  let* normalized =
    normalize_specs [ req "reason"; opt "previousAccountId" ] json
  in
  let* () = v_enum normalized "reason" [ "unauthorized" ] in
  let* () = v_opt_string normalized "previousAccountId" in
  Ok normalized

let chatgpt_auth_tokens_refresh_response_of_json json =
  let* normalized =
    normalize_specs
      [ req "accessToken"; req "chatgptAccountId"; opt "chatgptPlanType" ]
      json
  in
  let* () = v_req_string normalized "accessToken" in
  let* () = v_req_string normalized "chatgptAccountId" in
  let* () = v_opt_string normalized "chatgptPlanType" in
  Ok normalized

let attestation_generate_response_of_json json =
  let* normalized = normalize_specs [ req "token" ] json in
  let* () = v_req_string normalized "token" in
  Ok normalized

(* Legacy v1 ApplyPatchApproval / ExecCommandApproval.
   conversationId is a ThreadId (UUID), fileChanges values are
   the tag="type" snake_case FileChange, parsedCmd items are
   the tag="type" snake_case ParsedCommand. *)
let v_thread_id json name =
  match J.find name json with
  | Some (J.String text) -> (
      match thread_id_of_string text with
      | Ok _ -> Ok ()
      | Error _ as error -> error)
  | None -> Error ("missing field `" ^ name ^ "`")
  | Some _ -> Error ("invalid type for " ^ name ^ ", expected a string")

let file_change_of_json json =
  let* normalized =
    normalize_tagged "type"
      [ ("add", [ req "content" ]);
        ("delete", [ req "content" ]);
        ("update", [ req "unified_diff"; opt "move_path" ]) ]
      json
  in
  match J.find "type" normalized with
  | Some (J.String "update") ->
      let* () = v_req_string normalized "unified_diff" in
      let* () = v_opt_string normalized "move_path" in
      Ok normalized
  | _ ->
      let* () = v_req_string normalized "content" in
      Ok normalized

let apply_patch_approval_params_of_json json =
  let* normalized =
    normalize_specs
      [ req "conversationId"; req "callId"; req "fileChanges";
        opt "reason"; opt "grantRoot" ]
      json
  in
  let* () = v_thread_id normalized "conversationId" in
  let* () = v_req_string normalized "callId" in
  let* () = v_opt_string normalized "reason" in
  let* () = v_opt_string normalized "grantRoot" in
  match J.find "fileChanges" normalized with
  | Some (J.Object changes) ->
      let* changes =
        map_result
          (fun (path, change) ->
            let* change = file_change_of_json change in
            Ok (path, change))
          changes
      in
      Ok (replace_field normalized "fileChanges" (J.Object changes))
  | _ -> Error "invalid type for fileChanges, expected a map"

let parsed_command_of_json json =
  let* normalized =
    normalize_tagged "type"
      [ ("read", [ req "cmd"; req "name"; req "path" ]);
        ("list_files", [ req "cmd"; opt "path" ]);
        ("search", [ req "cmd"; opt "query"; opt "path" ]);
        ("unknown", [ req "cmd" ]) ]
      json
  in
  let* () = v_req_string normalized "cmd" in
  match J.find "type" normalized with
  | Some (J.String "read") ->
      let* () = v_req_string normalized "name" in
      let* () = v_req_string normalized "path" in
      Ok normalized
  | Some (J.String "list_files") ->
      let* () = v_opt_string normalized "path" in
      Ok normalized
  | Some (J.String "search") ->
      let* () = v_opt_string normalized "query" in
      let* () = v_opt_string normalized "path" in
      Ok normalized
  | _ -> Ok normalized

let exec_command_approval_params_of_json json =
  let* normalized =
    normalize_specs
      [ req "conversationId"; req "callId"; opt "approvalId";
        req "command"; req "cwd"; opt "reason"; req "parsedCmd" ]
      json
  in
  let* () = v_thread_id normalized "conversationId" in
  let* () = v_req_string normalized "callId" in
  let* () = v_opt_string normalized "approvalId" in
  let* () =
    match J.find "command" normalized with
    | Some command -> v_string_array command "command"
    | None -> Error "missing field `command`"
  in
  let* () = v_req_string normalized "cwd" in
  let* () = v_opt_string normalized "reason" in
  match J.find "parsedCmd" normalized with
  | Some (J.Array items) ->
      let* items = map_result parsed_command_of_json items in
      Ok (replace_field normalized "parsedCmd" (J.Array items))
  | _ -> Error "invalid type for parsedCmd, expected a sequence"

(* ReviewDecision (protocol.rs): snake_case externally tagged;
   a near-miss approval string is an unknown variant, never
   an approval. *)
let review_decision_of_json json =
  match json with
  | J.String
      ("approved" | "approved_for_session"
      | "approved_mcp_policy_amendment" | "timed_out" | "abort") ->
      Ok json
  | J.String other -> Error ("unknown variant `" ^ other ^ "`")
  | J.Object [ ("denied", inner) ] ->
      let* inner = normalize_specs [ req "rejection" ] inner in
      let* () = v_req_string inner "rejection" in
      Ok (J.Object [ ("denied", inner) ])
  | J.Object [ ("approved_execpolicy_amendment", inner) ] ->
      let* inner =
        normalize_specs [ req "proposed_execpolicy_amendment" ] inner
      in
      let* () =
        match J.find "proposed_execpolicy_amendment" inner with
        | Some amendment ->
            v_string_array amendment "proposed_execpolicy_amendment"
        | None -> Error "missing field `proposed_execpolicy_amendment`"
      in
      Ok (J.Object [ ("approved_execpolicy_amendment", inner) ])
  | J.Object [ ("network_policy_amendment", inner) ] ->
      let* inner = normalize_specs [ req "network_policy_amendment" ] inner in
      let* () =
        match J.find "network_policy_amendment" inner with
        | Some amendment -> W.validate_network_policy_amendment amendment
        | None -> Error "missing field `network_policy_amendment`"
      in
      Ok (J.Object [ ("network_policy_amendment", inner) ])
  | J.Object _ -> Error "unknown variant for review decision"
  | _ -> Error "invalid type for review decision"

let review_decision_response_of_json json =
  let* normalized = normalize_specs [ req "decision" ] json in
  match J.find "decision" normalized with
  | Some decision ->
      let* decision = review_decision_of_json decision in
      Ok (replace_field normalized "decision" decision)
  | None -> Error "missing field `decision`"

let command_execution_approval_response_of_json json =
  let* normalized = normalize_specs [ req "decision" ] json in
  match J.find "decision" normalized with
  | Some decision ->
      let* () = W.validate_approval_decision decision in
      Ok normalized
  | None -> Error "missing field `decision`"

let server_definitions =
  [ define "CommandExecutionRequestApproval"
      "item/commandExecution/requestApproval"
      (Custom_params W.command_execution_request_approval_params_of_json)
      Scope_none Exp_none;
    define "FileChangeRequestApproval" "item/fileChange/requestApproval"
      (Custom_params file_change_params_of_json) Scope_none Exp_none;
    define "ToolRequestUserInput" "item/tool/requestUserInput"
      (Custom_params tool_request_user_input_params_of_json) Scope_none
      Exp_none;
    define "McpServerElicitationRequest" "mcpServer/elicitation/request"
      (Custom_params elicitation_params_of_json) Scope_none Exp_none;
    define "PermissionsRequestApproval"
      "item/permissions/requestApproval"
      (Custom_params W.permissions_request_approval_params_of_json)
      Scope_none Exp_none;
    define "DynamicToolCall" "item/tool/call"
      (Custom_params dynamic_tool_call_params_of_json) Scope_none Exp_none;
    define "ChatgptAuthTokensRefresh" "account/chatgptAuthTokens/refresh"
      (Custom_params chatgpt_auth_tokens_refresh_params_of_json)
      Scope_none Exp_none;
    define "AttestationGenerate" "attestation/generate" (Object_specs [])
      Scope_none Exp_none;
    define "ApplyPatchApproval" "applyPatchApproval"
      (Custom_params apply_patch_approval_params_of_json) Scope_none
      Exp_none;
    define "ExecCommandApproval" "execCommandApproval"
      (Custom_params exec_command_approval_params_of_json) Scope_none
      Exp_none ]

let notification_definitions =
  [ define "ThreadStatusChanged" "thread/status/changed"
      (Custom_params
         Notification_params.thread_status_changed_params_of_json)
      Scope_none Exp_none;
    define "ThreadGoalUpdated" "thread/goal/updated"
      (Custom_params
         Notification_params.thread_goal_updated_params_of_json)
      Scope_none Exp_none;
    define "ThreadGoalCleared" "thread/goal/cleared"
      (Custom_params
         Notification_params.thread_goal_cleared_params_of_json)
      Scope_none Exp_none;
    define "ThreadSettingsUpdated" "thread/settings/updated"
      (Custom_params
         Notification_params.thread_settings_updated_params_of_json)
      Scope_none (Exp_reason "thread/settings/updated");
    define "TurnModerationMetadata" "turn/moderationMetadata"
      (Custom_params
         Notification_params.turn_moderation_metadata_params_of_json)
      Scope_none (Exp_reason "turn/moderationMetadata");
    define "ModelSafetyBufferingUpdated" "model/safetyBuffering/updated"
      (Custom_params
         Notification_params
         .model_safety_buffering_updated_params_of_json)
      Scope_none Exp_none;
    define "ThreadRealtimeStarted" "thread/realtime/started"
      (Custom_params
         Notification_params.thread_realtime_started_params_of_json)
      Scope_none (Exp_reason "thread/realtime/started");
    define "ThreadRealtimeOutputAudioDelta"
      "thread/realtime/outputAudio/delta"
      (Custom_params
         Notification_params
         .thread_realtime_output_audio_delta_params_of_json)
      Scope_none (Exp_reason "thread/realtime/outputAudio/delta") ]

let find_definition definitions variant =
  List.find_opt (fun def -> def.def_variant = variant) definitions

let find_definition_by_method definitions method_ =
  List.find_opt (fun def -> def.def_method = method_) definitions

(* Normalize the params slot of an envelope. [params] is the raw
   presence: None = field omitted, Some json = present (possibly
   null). Returns the normalized presence to render. *)
let normalize_params kind params =
  match (kind, params) with
  | Unit_optional, None -> Ok None
  | Unit_optional, Some J.Null -> Ok None
  | Unit_optional, Some _ ->
      Error "invalid type: map, expected unit"
  | Nullable_object _, None -> Ok None
  | Nullable_object _, Some J.Null -> Ok None
  | Nullable_object specs, Some json ->
      let* normalized = normalize_specs specs json in
      Ok (Some normalized)
  | Object_specs _, None -> Error "missing field `params`"
  | Object_specs specs, Some json ->
      let* normalized = normalize_specs specs json in
      Ok (Some normalized)
  | Tagged_params _, None -> Error "missing field `params`"
  | Tagged_params (tag, variants), Some json ->
      let* normalized = normalize_tagged tag variants json in
      Ok (Some normalized)
  | Untagged_params _, None -> Error "missing field `params`"
  | Untagged_params variants, Some json ->
      let* normalized = normalize_untagged variants json in
      Ok (Some normalized)
  | Flatten_tagged_params _, None -> Error "missing field `params`"
  | Flatten_tagged_params (base, tag, variants), Some json ->
      let* normalized = normalize_flatten_tagged base tag variants json in
      Ok (Some normalized)
  | Custom_params _, None -> Error "missing field `params`"
  | Custom_params decode, Some json ->
      let* normalized = decode json in
      Ok (Some normalized)
  | Nullable_custom_params _, None -> Ok None
  | Nullable_custom_params _, Some J.Null -> Ok None
  | Nullable_custom_params decode, Some json ->
      let* normalized = decode json in
      Ok (Some normalized)


(* ---- client request ---- *)

type client_request = {
  cr_variant : string;
  cr_id : request_id;
  cr_params : J.t option;
}

let make_client_request variant id params =
  match find_definition client_definitions variant with
  | None -> Error ("unknown variant `" ^ variant ^ "`")
  | Some def ->
      let* normalized = normalize_params def.def_params params in
      Ok { cr_variant = variant; cr_id = id; cr_params = normalized }

let client_request_definition request =
  find_definition client_definitions request.cr_variant

let client_request_id request = request.cr_id

let client_request_method_name request =
  match client_request_definition request with
  | Some def -> def.def_method
  | None -> ""

let envelope_to_json method_ id params =
  J.obj
    [ ("method", J.some (J.String method_));
      ("id", J.some (request_id_to_json id));
      ("params", params) ]

let client_request_to_json request =
  envelope_to_json (client_request_method_name request) request.cr_id
    request.cr_params

let string_param params name =
  match params with
  | Some json -> (
      match J.find name json with Some (J.String s) -> Some s | _ -> None)
  | None -> None

let client_request_serialization_scope request =
  match client_request_definition request with
  | None -> None
  | Some def -> (
      let params = request.cr_params in
      match def.def_scope with
      | Scope_none -> None
      | Scope_global key -> Some (Global key)
      | Scope_global_shared_read key -> Some (Global_shared_read key)
      | Scope_thread field -> (
          match string_param params field with
          | Some thread_id -> Some (Thread thread_id)
          | None -> None)
      | Scope_optional_thread field -> (
          match string_param params field with
          | Some thread_id -> Some (Thread thread_id)
          | None -> None)
      | Scope_thread_or_path (thread_field, path_field) -> (
          match string_param params thread_field with
          | Some thread_id when thread_id <> "" -> Some (Thread thread_id)
          | _ -> (
              match string_param params path_field with
              | Some path -> Some (Thread_path path)
              | None ->
                  Some
                    (Thread
                       (Option.value (string_param params thread_field)
                          ~default:""))))
      | Scope_optional_command_process field -> (
          match string_param params field with
          | Some process_id -> Some (Command_exec_process process_id)
          | None -> None)
      | Scope_command_process field -> (
          match string_param params field with
          | Some process_id -> Some (Command_exec_process process_id)
          | None -> None)
      | Scope_process_handle field -> (
          match string_param params field with
          | Some handle -> Some (Process handle)
          | None -> None)
      | Scope_fuzzy_session field -> (
          match string_param params field with
          | Some session_id -> Some (Fuzzy_file_search_session session_id)
          | None -> None)
      | Scope_fs_watch field -> (
          match string_param params field with
          | Some watch_id -> Some (Fs_watch watch_id)
          | None -> None)
      | Scope_mcp_oauth field -> (
          match string_param params field with
          | Some server_name -> Some (Mcp_oauth server_name)
          | None -> None))

let experimental_reason_of definition params =
  match definition.def_experimental with
  | Exp_none -> None
  | Exp_reason reason -> Some reason
  | Exp_inspect_fields fields ->
      List.find_map
        (fun (field, reason) ->
          match params with
          | Some json -> (
              match J.find field json with
              | Some J.Null | None -> None
              | Some _ -> Some reason)
          | None -> None)
        fields
  | Exp_inspect_login_tag -> (
      match string_param params "type" with
      | Some tag -> List.assoc_opt tag login_account_experimental_reasons
      | None -> None)
  | Exp_inspect_granular_approval -> (
      (* AskForApproval::Granular carries
         #[experimental("askForApproval.granular")]; the params
         approvalPolicy field is #[experimental(nested)]. *)
      match params with
      | Some json -> (
          match J.find "approvalPolicy" json with
          | Some (J.Object fields) when List.mem_assoc "granular" fields ->
              Some "askForApproval.granular"
          | _ -> None)
      | None -> None)

let client_request_experimental_reason request =
  match client_request_definition request with
  | None -> None
  | Some def -> experimental_reason_of def request.cr_params

let envelope_duplicate json names =
  List.find_opt (fun name -> count_field name json > 1) names

let client_request_of_json json =
  match envelope_duplicate json [ "method"; "id"; "params" ] with
  | Some name -> Error ("duplicate field `" ^ name ^ "`")
  | None -> (
  match (J.find "method" json, J.find "id" json) with
  | Some (J.String method_), Some id_json -> (
      match find_definition_by_method client_definitions method_ with
      | None ->
          Error
            ("unknown variant `" ^ method_
           ^ "`, expected one of the client request methods")
      | Some def ->
          let* id = request_id_of_json id_json in
          make_client_request def.def_variant id (J.find "params" json))
  | _ -> Error "missing field `method` or `id`")

(* TryFrom<JSONRPCRequest>: trace dropped, params inserted only
   when present, then the serde enum decode runs. *)
type jsonrpc_request = {
  jr_id : request_id;
  jr_method : string;
  jr_params : J.t option;
  jr_trace : J.t option;
}

let jsonrpc_request_to_json request =
  J.obj
    [ ("id", J.some (request_id_to_json request.jr_id));
      ("method", J.some (J.String request.jr_method));
      ("params", request.jr_params);
      ("trace", request.jr_trace) ]

let client_request_try_from_jsonrpc request =
  let map =
    J.obj
      [ ("id", J.some (request_id_to_json request.jr_id));
        ("method", J.some (J.String request.jr_method));
        ("params", request.jr_params) ]
  in
  client_request_of_json map

(* The through-JSON path: serialize the JSONRPCRequest (trace
   included) and decode the ClientRequest enum from it. *)
let client_request_decode_through_json request =
  client_request_of_json (jsonrpc_request_to_json request)

(* Debug rendering redacts credential fields (RedactedString). *)
let sensitive_keys =
  [ "authBearerToken"; "apiKey"; "accessToken"; "secretAccessKey";
    "sessionToken" ]

let rec redact_json = function
  | J.Object fields ->
      J.Object
        (List.map
           (fun (key, value) ->
             if List.mem key sensitive_keys then
               (key, J.String "<redacted>")
             else (key, redact_json value))
           fields)
  | J.Array items -> J.Array (List.map redact_json items)
  | other -> other

let client_request_debug request =
  request.cr_variant ^ " "
  ^ J.to_string (redact_json (client_request_to_json request))

(* ---- server request / response ---- *)

type server_request = {
  sr_variant : string;
  sr_id : request_id;
  sr_params : J.t option;
}

type server_request_payload = {
  srp_variant : string;
  srp_params : J.t option;
}

let make_server_request variant id params =
  match find_definition server_definitions variant with
  | None -> Error ("unknown variant `" ^ variant ^ "`")
  | Some def ->
      let* normalized = normalize_params def.def_params params in
      Ok { sr_variant = variant; sr_id = id; sr_params = normalized }

let make_server_request_payload variant params =
  match find_definition server_definitions variant with
  | None -> Error ("unknown variant `" ^ variant ^ "`")
  | Some def ->
      let* normalized = normalize_params def.def_params params in
      Ok { srp_variant = variant; srp_params = normalized }

let server_request_payload_request_with_id payload id =
  { sr_variant = payload.srp_variant;
    sr_id = id;
    sr_params = payload.srp_params }

let server_request_id request = request.sr_id

let server_request_method request =
  match find_definition server_definitions request.sr_variant with
  | Some def -> def.def_method
  | None -> ""

let server_request_to_json request =
  envelope_to_json (server_request_method request) request.sr_id
    request.sr_params

type server_response = {
  srv_variant : string;
  srv_id : request_id;
  srv_response : J.t;
}

let server_response_of_variant variant response =
  match variant with
  | "CommandExecutionRequestApproval" ->
      command_execution_approval_response_of_json response
  | "FileChangeRequestApproval" ->
      decision_response_of_json
        [ "accept"; "acceptForSession"; "decline"; "cancel" ]
        response
  | "ToolRequestUserInput" -> tool_request_user_input_response_of_json response
  | "McpServerElicitationRequest" ->
      Mcp_wire.elicitation_response_of_json response
  | "PermissionsRequestApproval" ->
      W.permissions_request_approval_response_of_json response
  | "DynamicToolCall" -> dynamic_tool_call_result_of_json response
  | "ChatgptAuthTokensRefresh" ->
      chatgpt_auth_tokens_refresh_response_of_json response
  | "AttestationGenerate" -> attestation_generate_response_of_json response
  | "ApplyPatchApproval" | "ExecCommandApproval" ->
      review_decision_response_of_json response
  | _ -> Error ("unknown variant `" ^ variant ^ "`")

let make_server_response variant id response =
  match find_definition server_definitions variant with
  | None -> Error ("unknown variant `" ^ variant ^ "`")
  | Some _ ->
      let* normalized = server_response_of_variant variant response in
      Ok { srv_variant = variant; srv_id = id; srv_response = normalized }

let server_response_id response = response.srv_id

let server_response_method response =
  match find_definition server_definitions response.srv_variant with
  | Some def -> def.def_method
  | None -> ""

let server_response_to_json response =
  J.obj
    [ ("method", J.some (J.String (server_response_method response)));
      ("id", J.some (request_id_to_json response.srv_id));
      ("response", J.some response.srv_response) ]

(* CommandExecutionRequestApprovalParams experimental field. *)
let command_execution_request_approval_params_experimental_reason params =
  match J.find "additionalPermissions" params with
  | Some J.Null | None -> None
  | Some _ ->
      Some "item/commandExecution/requestApproval.additionalPermissions"

(* ---- client response ---- *)

type client_response = {
  cres_variant : string;
  cres_id : request_id;
  cres_response : J.t;
}

let client_response_specs = function
  | "ThreadStart" -> thread_start_response_specs
  | _ -> []

let make_client_response variant id response =
  match find_definition client_definitions variant with
  | None -> Error ("unknown variant `" ^ variant ^ "`")
  | Some _ ->
      let* normalized =
        match variant with
        | "LoginAccount" -> login_account_response_of_json response
        | "GetAccount" -> get_account_response_of_json response
        | _ -> normalize_specs (client_response_specs variant) response
      in
      Ok { cres_variant = variant; cres_id = id; cres_response = normalized }

let client_response_id response = response.cres_id

let client_response_method response =
  match find_definition client_definitions response.cres_variant with
  | Some def -> def.def_method
  | None -> ""

let client_response_to_json response =
  J.obj
    [ ("method", J.some (J.String (client_response_method response)));
      ("id", J.some (request_id_to_json response.cres_id));
      ("response", J.some response.cres_response) ]

(* ---- notifications ---- *)

type server_notification = {
  sn_variant : string;
  sn_params : J.t option;
}

let make_server_notification variant params =
  match find_definition notification_definitions variant with
  | None -> Error ("unknown variant `" ^ variant ^ "`")
  | Some def ->
      let* normalized = normalize_params def.def_params (Some params) in
      Ok { sn_variant = variant; sn_params = normalized }

let server_notification_method notification =
  match find_definition notification_definitions notification.sn_variant with
  | Some def -> def.def_method
  | None -> ""

let server_notification_to_json notification =
  J.obj
    [ ("method", J.some (J.String (server_notification_method notification)));
      ("params", notification.sn_params) ]

let server_notification_to_params notification =
  Option.value notification.sn_params ~default:J.Null

let server_notification_experimental_reason notification =
  match find_definition notification_definitions notification.sn_variant with
  | None -> None
  | Some def -> experimental_reason_of def notification.sn_params

(* ClientNotification::Initialized is a unit variant: method only,
   no params field. *)
let client_notification_initialized_to_json =
  J.obj [ ("method", J.some (J.String "initialized")) ]

(* ---- wire decoders for server envelopes (round 75) ----
   Upstream ServerRequest / ServerResponse are internally
   tagged {method,id,params} / {method,id,response} and
   ServerNotification is adjacently tagged {method,params};
   duplicate known envelope fields error, unknown fields are
   ignored, unknown methods are unknown variants. *)

let server_request_of_json json =
  match envelope_duplicate json [ "method"; "id"; "params" ] with
  | Some name -> Error ("duplicate field `" ^ name ^ "`")
  | None -> (
      match (J.find "method" json, J.find "id" json) with
      | Some (J.String method_), Some id_json -> (
          match find_definition_by_method server_definitions method_ with
          | None -> Error ("unknown variant `" ^ method_ ^ "`")
          | Some def ->
              let* id = request_id_of_json id_json in
              make_server_request def.def_variant id (J.find "params" json))
      | _ -> Error "missing field `method` or `id`")

let server_response_of_json json =
  match envelope_duplicate json [ "method"; "id"; "response" ] with
  | Some name -> Error ("duplicate field `" ^ name ^ "`")
  | None -> (
      match (J.find "method" json, J.find "id" json, J.find "response" json) with
      | Some (J.String method_), Some id_json, Some response -> (
          match find_definition_by_method server_definitions method_ with
          | None -> Error ("unknown variant `" ^ method_ ^ "`")
          | Some def ->
              let* id = request_id_of_json id_json in
              make_server_response def.def_variant id response)
      | _ -> Error "missing field `method`, `id` or `response`")

let server_notification_of_json json =
  match envelope_duplicate json [ "method"; "params" ] with
  | Some name -> Error ("duplicate field `" ^ name ^ "`")
  | None -> (
      match (J.find "method" json, J.find "params" json) with
      | Some (J.String method_), Some params -> (
          match find_definition_by_method notification_definitions method_ with
          | None -> Error ("unknown variant `" ^ method_ ^ "`")
          | Some def -> make_server_notification def.def_variant params)
      | _ -> Error "missing field `method` or `params`")
