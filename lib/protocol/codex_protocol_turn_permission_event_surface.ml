(* Completeness round 27 (2026-12-25), protocol line: attribute /
   impl / field layer audit, protocol + history crates.  Pub
   types/constants whose names occurred nowhere in
   occx/lib/protocol (see Codex_attribute_impl_field_census):
   approvals ResolvedPermissionProfile / EscalationPermissions;
   permissions RawFileSystemSandboxEntry / RawFileSystemSandboxPolicy
   / FileSystemSandboxPolicyContext /
   FileSystemSandboxEntryMissingPathBehavior (the typed
   FileSystemSandboxEntry/Policy bodies already live in
   Codex_models; the raw legacy-string seam and its TryFrom
   conversions did not); models SearchToolCallParams +
   BASE_INSTRUCTIONS_DEFAULT; openai_models CatalogModel /
   ModelOrigin / ToolDescriptionPrefixes (+ utils/cached-str
   CodexCachedStr it is keyed by); request_country
   InvalidRequestCountry; turn_input AnnotatedResponseItem /
   ResponseItemAnnotations / InjectedResponseItem /
   ResponsesApiClientMetadataUpdate / TurnInputMode /
   StartIfIdleSubmission / SteerSubmission; protocol.rs the 26
   instruction-tag constants and the 17 named event payload
   structs that Codex_protocol_types inlines as EventMsg variant
   records; history RetainedSourceId and the pub(super)
   RolloutEventPayload serialize/deserialize pair; prompts
   template constants under their exact upstream names (bodies
   already in Codex_prompts_model_messages under prefixed names).
   ococ overlap registered only; nothing reused. *)

module J = Codex_json
module Models = Codex_models
module Items = Codex_items
module P = Codex_event_payloads
module Proto = Codex_protocol_types
module Aux = Codex_protocol_auxiliary_types
module Path_uri = Codex_path_uri

let ( let* ) = Result.bind
let is_error = function Error _ -> true | Ok _ -> false

(* Sandbox full-logic scan (round 54): serde reports a
   duplicated known field instead of first-spelling-wins. *)
let check_no_duplicate_fields j names =
  match j with
  | J.Object fields -> (
      match
        List.find_opt
          (fun name ->
            List.length (List.filter (fun (k, _) -> k = name) fields)
            > 1)
          names
      with
      | Some name -> Error ("duplicate field `" ^ name ^ "`")
      | None -> Ok ())
  | _ -> Ok ()
let opt_or_null f = function None -> J.Null | Some v -> f v

(* ---- approvals.rs ---- *)
type resolved_permission_profile = {
  permission_profile : Models.permission_profile;
}

type escalation_permissions =
  | Escalation_additional of Models.additional_permission_profile
  | Escalation_resolved of resolved_permission_profile

(* ---- permissions.rs raw seam ----
   FileSystemSandboxEntryMissingPathBehavior: rename_all
   snake_case, single variant Skip.  Codex_models carries it as
   missing_path_behavior/Missing_skip; alias under the exact
   upstream name. *)
type file_system_sandbox_entry_missing_path_behavior =
  Models.missing_path_behavior =
  | Missing_skip

let file_system_sandbox_entry_missing_path_behavior_to_string = function
  | Missing_skip -> "skip"

let file_system_sandbox_entry_missing_path_behavior_of_string = function
  | "skip" -> Ok Missing_skip
  | s ->
      Error (Printf.sprintf "unknown variant `%s`, expected `skip`" s)

(* RawFileSystemPath: tag = "type", rename_all snake_case;
   the Path variant preserves the raw legacy string
   (LegacyAppPathString) until the seam conversion.  The typed
   form is Codex_models.file_system_path. *)
type raw_file_system_path =
  | Raw_fs_path of string
  | Raw_fs_glob_pattern of string
  | Raw_fs_special of Models.file_system_special_path

let raw_file_system_path_to_json = function
  | Raw_fs_path path ->
      J.obj
        [ ("type", J.some (J.String "path")); ("path", J.some (J.String path)) ]
  | Raw_fs_glob_pattern pattern ->
      J.obj
        [
          ("type", J.some (J.String "glob_pattern"));
          ("pattern", J.some (J.String pattern));
        ]
  | Raw_fs_special value ->
      J.obj
        [
          ("type", J.some (J.String "special"));
          ("value", J.some (Models.special_path_to_json value));
        ]

let raw_file_system_path_of_json j =
  match Models.file_system_path_of_json j with
  | Ok (Models.Fs_path path) -> Ok (Raw_fs_path path)
  | Ok (Models.Fs_glob_pattern pattern) -> Ok (Raw_fs_glob_pattern pattern)
  | Ok (Models.Fs_special value) -> Ok (Raw_fs_special value)
  | Error e -> Error e

(* path_uri_from_raw: a native absolute path wins; otherwise the
   string is parsed as a PathUri (file:// URI / opaque form). *)
let path_uri_from_raw path =
  if String.length path > 0 && path.[0] = '/' then
    Ok (Path_uri.from_abs_path path)
  else
    match Path_uri.path_uri_parse path with
    | Ok uri -> Ok uri
    | Error e -> Error (Path_uri.parse_error_to_string e)

(* raw_path_from_uri: lossless only -- the legacy string must
   round-trip back to the same PathUri. *)
let raw_path_from_uri uri =
  match Path_uri.legacy_app_path_string_from_inferred_path_uri_exact uri with
  | Some legacy -> Ok legacy.Path_uri.laps_value
  | None -> Error "permission path cannot be represented losslessly"

(* TryFrom<RawFileSystemPath> for FileSystemPath and inverse.
   The typed occx form stores the path as its URI string. *)
let file_system_path_of_raw = function
  | Raw_fs_path path -> (
      match path_uri_from_raw path with
      | Ok uri -> Ok (Models.Fs_path (Path_uri.path_uri_to_string uri))
      | Error e -> Error e)
  | Raw_fs_glob_pattern pattern -> Ok (Models.Fs_glob_pattern pattern)
  | Raw_fs_special value -> Ok (Models.Fs_special value)

let raw_file_system_path_of_typed = function
  | Models.Fs_path path -> (
      match path_uri_from_raw path with
      | Error e -> Error e
      | Ok uri -> (
          match raw_path_from_uri uri with
          | Ok raw -> Ok (Raw_fs_path raw)
          | Error e -> Error e))
  | Models.Fs_glob_pattern pattern -> Ok (Raw_fs_glob_pattern pattern)
  | Models.Fs_special value -> Ok (Raw_fs_special value)

type raw_file_system_sandbox_entry = {
  raw_entry_path : raw_file_system_path;
  raw_entry_access : Models.file_system_access_mode;
  raw_entry_missing_path_behavior :
    file_system_sandbox_entry_missing_path_behavior option;
}

let raw_file_system_sandbox_entry_to_json (e : raw_file_system_sandbox_entry) =
  J.obj
    [
      ("path", J.some (raw_file_system_path_to_json e.raw_entry_path));
      ( "access",
        J.some
          (J.String (Models.file_system_access_mode_to_string e.raw_entry_access))
      );
      ( "missing_path_behavior",
        J.opt
          (fun b ->
            J.String
              (file_system_sandbox_entry_missing_path_behavior_to_string b))
          e.raw_entry_missing_path_behavior );
    ]

let raw_file_system_sandbox_entry_of_json j =
  match
    check_no_duplicate_fields j
      [ "path"; "access"; "missing_path_behavior" ]
  with
  | Error e -> Error e
  | Ok () -> (
  match J.find "path" j with
  | None -> Error "raw_file_system_sandbox_entry: missing field `path`"
  | Some pj -> (
      match raw_file_system_path_of_json pj with
      | Error e -> Error e
      | Ok raw_entry_path -> (
          match J.opt_string j "access" with
          | None -> Error "raw_file_system_sandbox_entry: missing field `access`"
          | Some a -> (
              match Models.file_system_access_mode_of_string a with
              | Error e -> Error e
              | Ok raw_entry_access ->
                  let* raw_entry_missing_path_behavior =
                    (* Option<...MissingPathBehavior>: absent or
                       null only; a wrong-typed value is an
                       error, never silently no-skip *)
                    match J.find "missing_path_behavior" j with
                    | None | Some J.Null -> Ok None
                    | Some (J.String s) -> (
                        match
                          file_system_sandbox_entry_missing_path_behavior_of_string
                            s
                        with
                        | Ok b -> Ok (Some b)
                        | Error e -> Error e)
                    | Some _ ->
                        Error
                          "invalid type for `missing_path_behavior`, \
                           expected a string"
                  in
                  Ok
                    {
                      raw_entry_path;
                      raw_entry_access;
                      raw_entry_missing_path_behavior;
                    }))))

(* TryFrom<RawFileSystemSandboxEntry> for FileSystemSandboxEntry:
   inherited-metadata boundaries are Linux/macOS only, deny-only,
   no skip, protected basename. *)
let file_system_sandbox_entry_of_raw e =
  match e.raw_entry_path with
  | Raw_fs_special (Models.Special_inherited_metadata { source })
    when e.raw_entry_access <> Models.Access_deny
         || e.raw_entry_missing_path_behavior <> None
         || not
              (List.mem (Filename.basename source)
                 [ ".git"; ".agents"; ".codex"; ".aws" ]) ->
      Error "invalid or unsupported inherited metadata boundary"
  | _ -> (
      match file_system_path_of_raw e.raw_entry_path with
      | Error err -> Error err
      | Ok entry_path ->
          Ok
            {
              Models.entry_path;
              entry_access = e.raw_entry_access;
              missing_path_behavior = e.raw_entry_missing_path_behavior;
            })

let raw_file_system_sandbox_entry_of_typed (e : Models.file_system_sandbox_entry)
    =
  match raw_file_system_path_of_typed e.Models.entry_path with
  | Error err -> Error err
  | Ok raw_entry_path ->
      Ok
        {
          raw_entry_path;
          raw_entry_access = e.Models.entry_access;
          raw_entry_missing_path_behavior = e.Models.missing_path_behavior;
        }

type raw_file_system_sandbox_policy = {
  raw_policy_kind : Models.file_system_sandbox_kind;
  raw_policy_glob_scan_max_depth : int option;
  raw_policy_entries : raw_file_system_sandbox_entry list;
}

let raw_file_system_sandbox_policy_to_json (p : raw_file_system_sandbox_policy) =
  J.obj
    [
      ("kind", J.some (J.String (Models.fs_kind_to_string p.raw_policy_kind)));
      ( "glob_scan_max_depth",
        J.opt J.int p.raw_policy_glob_scan_max_depth );
      ( "entries",
        if p.raw_policy_entries = [] then None
        else
          J.some
            (J.Array
               (List.map raw_file_system_sandbox_entry_to_json
                  p.raw_policy_entries)) );
    ]

let raw_file_system_sandbox_policy_of_json j =
  match
    check_no_duplicate_fields j
      [ "kind"; "entries"; "glob_scan_max_depth" ]
  with
  | Error e -> Error e
  | Ok () -> (
  match J.opt_string j "kind" with
  | None -> Error "raw_file_system_sandbox_policy: missing field `kind`"
  | Some k -> (
      match Models.fs_kind_of_string k with
      | Error e -> Error e
      | Ok raw_policy_kind ->
          (* RawFileSystemSandboxPolicy (permissions.rs):
             entries is #[serde(default)] Vec<...> and
             glob_scan_max_depth Option<usize>; a present
             non-array entries (deny entries included) or a
             wrong-typed/negative depth is an error, never
             silently dropped to an empty/unbounded policy *)
          let entries_json =
            match J.find "entries" j with
            | None -> Ok []
            | Some (J.Array xs) -> Ok xs
            | Some _ ->
                Error "invalid type for `entries`, expected a sequence"
          in
          let depth =
            match J.find "glob_scan_max_depth" j with
            | None | Some J.Null -> Ok None
            | Some v -> (
                match J.as_int64 v with
                | Some n when n >= 0L -> Ok (Some (Int64.to_int n))
                | Some n ->
                    Error
                      (Printf.sprintf
                         "invalid value: integer `%Ld`, expected a usize"
                         n)
                | None ->
                    Error
                      "invalid type for `glob_scan_max_depth`, expected \
                       a usize")
          in
          let rec go acc = function
            | [] -> Ok (List.rev acc)
            | x :: rest -> (
                match raw_file_system_sandbox_entry_of_json x with
                | Ok e -> go (e :: acc) rest
                | Error e -> Error e)
          in
          let* entries_json = entries_json in
          let* raw_policy_glob_scan_max_depth = depth in
          let* raw_policy_entries = go [] entries_json in
          Ok
            {
              raw_policy_kind;
              raw_policy_glob_scan_max_depth;
              raw_policy_entries;
            }))

let file_system_sandbox_policy_of_raw p =
  let rec go acc = function
    | [] -> Ok (List.rev acc)
    | e :: rest -> (
        match file_system_sandbox_entry_of_raw e with
        | Ok entry -> go (entry :: acc) rest
        | Error err -> Error err)
  in
  let* fs_entries = go [] p.raw_policy_entries in
  Ok
    {
      Models.fs_kind = p.raw_policy_kind;
      glob_scan_max_depth = p.raw_policy_glob_scan_max_depth;
      fs_entries;
    }

let raw_file_system_sandbox_policy_of_typed
    (p : Models.file_system_sandbox_policy) =
  let rec go acc = function
    | [] -> Ok (List.rev acc)
    | e :: rest -> (
        match raw_file_system_sandbox_entry_of_typed e with
        | Ok entry -> go (entry :: acc) rest
        | Error err -> Error err)
  in
  let* raw_policy_entries = go [] p.Models.fs_entries in
  Ok
    {
      raw_policy_kind = p.Models.fs_kind;
      raw_policy_glob_scan_max_depth = p.Models.glob_scan_max_depth;
      raw_policy_entries;
    }

(* FileSystemSandboxPolicyContext<'a>: executor-owned paths.
   Orchestrator callers keep PathUri values until execution
   crosses into the executor that owns them. *)
type file_system_sandbox_policy_context = {
  context_cwd : Path_uri.path_uri;
  context_workspace_roots : Path_uri.path_uri list;
  context_user_home_dir : Path_uri.path_uri option;
  context_temporary_directories : Path_uri.path_uri list option;
}

(* ---- models.rs: SearchToolCallParams ----
   limit: #[serde(default, skip_serializing_if = Option::is_none)] *)
type search_tool_call_params = { query : string; limit : int option }

let search_tool_call_params_to_json (p : search_tool_call_params) =
  J.obj
    [
      ("query", J.some (J.String p.query));
      ("limit", J.opt J.int p.limit);
    ]

let search_tool_call_params_of_json j =
  match J.opt_string j "query" with
  | None -> Error "search_tool_call_params: missing field `query`"
  | Some query ->
      Ok
        {
          query;
          limit = Option.bind (J.find "limit" j) J.as_int;
        }

(* ---- utils/cached-str: CodexCachedStr ----
   #[serde(transparent)] interned string; TS name/inline are
   String's (no named client type).  Interning is modelled with
   a process table so equal text shares one allocation. *)
type codex_cached_str = string

let cached_str_table : (string, string) Hashtbl.t = Hashtbl.create 256

let codex_cached_str_of_string text =
  match Hashtbl.find_opt cached_str_table text with
  | Some shared -> shared
  | None ->
      Hashtbl.replace cached_str_table text text;
      text

let codex_cached_str_as_str s = s
let codex_cached_str_as_cow s = s
let codex_cached_str_default = codex_cached_str_of_string ""
let codex_cached_str_to_json s = J.String s

let codex_cached_str_of_json = function
  | J.String s -> Ok (codex_cached_str_of_string s)
  | _ -> Error "codex_cached_str: expected string"

let codex_cached_str_ts_name = "string"

(* ---- openai_models.rs: CatalogModel / ModelOrigin /
   ToolDescriptionPrefixes ---- *)
type model_origin =
  | Model_origin_bundled
  | Model_origin_provider
  | Model_origin_explicit_config
  | Model_origin_synthetic

type catalog_model = {
  catalog_model : Codex_openai_models.model_info;
  catalog_origin : model_origin;
}

(* BTreeMap<CodexCachedStr, CodexCachedStr>: sorted by key. *)
type tool_description_prefixes = (codex_cached_str * codex_cached_str) list

let tool_description_prefixes_of_pairs pairs =
  pairs
  |> List.map (fun (k, v) ->
         (codex_cached_str_of_string k, codex_cached_str_of_string v))
  |> List.sort (fun (a, _) (b, _) -> String.compare a b)

let tool_description_prefixes_to_json prefixes =
  J.Object (List.map (fun (k, v) -> (k, J.String v)) prefixes)

let tool_description_prefixes_of_json = function
  | J.Object fields ->
      let rec go acc = function
        | [] -> Ok (tool_description_prefixes_of_pairs (List.rev acc))
        | (k, J.String v) :: rest -> go ((k, v) :: acc) rest
        | (k, _) :: _ ->
            Error ("tool_description_prefixes." ^ k ^ ": expected string")
      in
      go [] fields
  | _ -> Error "tool_description_prefixes: expected object"

(* ---- request_country.rs: InvalidRequestCountry ---- *)
type invalid_request_country = Invalid_request_country

let invalid_request_country_to_string Invalid_request_country =
  "request country must be two ASCII letters or T1"

(* ---- turn_input.rs ---- *)
type response_item_annotations = {
  retain : bool;
  kind : Items.function_call_output_kind option;
}

let response_item_annotations_default = { retain = false; kind = None }

(* retain: default + skip_serializing_if Not::not;
   kind: default + skip_serializing_if Option::is_none *)
let response_item_annotations_to_json (a : response_item_annotations) =
  J.obj
    [
      ("retain", if a.retain then J.some (J.Bool true) else None);
      ( "kind",
        J.opt
          (fun k -> J.String (Items.function_call_output_kind_to_string k))
          a.kind );
    ]

(* Strict serde form (round 67): retain / kind carry
   #[serde(default)] only for absence -- a present wrong-typed
   retain (including null) or an unknown kind spelling is an
   error, never degraded to false / None; duplicate known
   fields are a duplicate-field error. *)
let response_item_annotations_of_json j =
  let* () = check_no_duplicate_fields j [ "retain"; "kind" ] in
  match j with
  | J.Object _ ->
      let* retain =
        match J.find "retain" j with
        | None -> Ok false
        | Some (J.Bool value) -> Ok value
        | Some _ ->
            Error "invalid type for `retain`, expected a boolean"
      in
      let* kind =
        match J.find "kind" j with
        | None | Some J.Null -> Ok None
        | Some (J.String text) -> (
            match Items.function_call_output_kind_of_string text with
            | Some kind -> Ok (Some kind)
            | None ->
                Error
                  (Printf.sprintf
                     "unknown variant `%s` for function_call_output_kind"
                     text))
        | Some _ -> Error "invalid type for `kind`, expected a string"
      in
      Ok { retain; kind }
  | _ -> Error "response_item_annotations: expected a struct"

type annotated_response_item = {
  annotated_item : Models.response_item;
  annotations : response_item_annotations;
}

let annotated_response_item_to_json (a : annotated_response_item) =
  J.obj
    [
      ("item", J.some (Models.response_item_to_json a.annotated_item));
      ("annotations", J.some (response_item_annotations_to_json a.annotations));
    ]

let annotated_response_item_of_json j =
  let* () = check_no_duplicate_fields j [ "item"; "annotations" ] in
  match J.find "item" j with
  | None -> Error "annotated_response_item: missing field `item`"
  | Some item_json -> (
      match Models.response_item_of_json item_json with
      | Error e -> Error e
      | Ok annotated_item ->
          let* annotations =
            match J.find "annotations" j with
            | None -> Ok response_item_annotations_default
            | Some a -> response_item_annotations_of_json a
          in
          Ok { annotated_item; annotations })

type injected_response_item = {
  injected_item : Models.response_item;
  retention : Aux.item_retention;
}

(* impl From<ResponseItem>: retention Unspecified.
   Manual Deserialize: a top-level "type" key means a raw
   ResponseItem; otherwise the wrapped {item, retention} form. *)
let injected_response_item_of_response_item item =
  { injected_item = item; retention = Aux.Retention_unspecified }

(* Upstream manual Deserialize first reads a serde_json::Value,
   so duplicate keys at every level collapse last-spelling-wins
   before the raw-vs-wrapped dispatch (round 67). *)
let rec collapse_duplicate_keys_last_wins = function
  | J.Object fields ->
      let collapsed =
        List.fold_left
          (fun acc (key, value) ->
            (key, collapse_duplicate_keys_last_wins value)
            :: List.remove_assoc key acc)
          [] fields
      in
      J.Object (List.rev collapsed)
  | J.Array xs -> J.Array (List.map collapse_duplicate_keys_last_wins xs)
  | other -> other

let injected_response_item_of_json j =
  let j = collapse_duplicate_keys_last_wins j in
  match J.find "type" j with
  | Some _ -> (
      match Models.response_item_of_json j with
      | Ok item -> Ok (injected_response_item_of_response_item item)
      | Error e -> Error e)
  | None -> (
      match (J.find "item" j, J.opt_string j "retention") with
      | Some item_json, Some retention_text -> (
          match
            ( Models.response_item_of_json item_json,
              Aux.item_retention_of_string retention_text )
          with
          | Ok injected_item, Some retention -> Ok { injected_item; retention }
          | Error e, _ -> Error e
          | _, None ->
              Error
                (Printf.sprintf "unknown variant `%s` for item_retention"
                   retention_text))
      | None, _ -> Error "injected_response_item: missing field `item`"
      | _, None -> Error "injected_response_item: missing field `retention`")

(* TurnInput<I = UserInput> (turn_input.rs): externally tagged
   enum, variant names verbatim. UserInput is a struct variant
   { content: Vec<I>, client_id: Option<String> } -- client_id
   carries no serde default, so absence is an error while null
   is None. Round 67: this codec was absent; strict form. *)
type turn_input =
  | Turn_input_user_input of {
      content : Models.user_input list;
      client_id : string option;
    }
  | Turn_input_response_item of Models.response_item
  | Turn_input_annotated_response_item of annotated_response_item
  | Turn_input_inter_agent_communication of Proto.inter_agent_communication

let turn_input_to_json = function
  | Turn_input_user_input { content; client_id } ->
      J.obj
        [
          ( "UserInput",
            J.some
              (J.obj
                 [
                   ( "content",
                     J.some
                       (J.Array (List.map Models.user_input_to_json content))
                   );
                   ( "client_id",
                     J.some
                       (match client_id with
                        | None -> J.Null
                        | Some s -> J.String s) );
                 ]) );
        ]
  | Turn_input_response_item item ->
      J.obj
        [ ("ResponseItem", J.some (Models.response_item_to_json item)) ]
  | Turn_input_annotated_response_item annotated ->
      J.obj
        [
          ( "AnnotatedResponseItem",
            J.some (annotated_response_item_to_json annotated) );
        ]
  | Turn_input_inter_agent_communication communication ->
      J.obj
        [
          ( "InterAgentCommunication",
            J.some (Proto.inter_agent_communication_to_json communication) );
        ]

let turn_input_of_json j =
  match j with
  | J.Object [ (variant, payload) ] -> (
      match variant with
      | "UserInput" -> (
          let* () =
            check_no_duplicate_fields payload [ "content"; "client_id" ]
          in
          let* content =
            match J.find "content" payload with
            | Some (J.Array xs) ->
                let rec go acc = function
                  | [] -> Ok (List.rev acc)
                  | x :: rest -> (
                      match Models.user_input_of_json x with
                      | Ok v -> go (v :: acc) rest
                      | Error e -> Error e)
                in
                go [] xs
            | None -> Error "turn_input: missing field `content`"
            | Some _ ->
                Error "invalid type for `content`, expected a sequence"
          in
          let* client_id =
            match J.find "client_id" payload with
            | None -> Error "turn_input: missing field `client_id`"
            | Some J.Null -> Ok None
            | Some (J.String s) -> Ok (Some s)
            | Some _ ->
                Error "invalid type for `client_id`, expected a string"
          in
          Ok (Turn_input_user_input { content; client_id }))
      | "ResponseItem" ->
          Result.map
            (fun item -> Turn_input_response_item item)
            (Models.response_item_of_json payload)
      | "AnnotatedResponseItem" ->
          Result.map
            (fun annotated -> Turn_input_annotated_response_item annotated)
            (annotated_response_item_of_json payload)
      | "InterAgentCommunication" ->
          Result.map
            (fun communication ->
              Turn_input_inter_agent_communication communication)
            (Proto.inter_agent_communication_of_json_result payload)
      | other ->
          Error
            (Printf.sprintf
               "unknown variant `%s` for turn_input, expected one of \
                `UserInput`, `ResponseItem`, `AnnotatedResponseItem`, \
                `InterAgentCommunication`"
               other))
  | J.Object _ ->
      Error "turn_input: externally tagged enum expects exactly one variant key"
  | _ -> Error "turn_input: expected externally tagged object"

type responses_api_client_metadata_update = {
  replacement : (string * string) list option;
  patch : (string * string) list option;
}

let responses_api_client_metadata_update_default =
  { replacement = None; patch = None }

(* replacement replaces the whole map (including when empty);
   patch adds/overwrites keys. *)
let responses_api_client_metadata_update_apply update current =
  let base = match update.replacement with Some map -> map | None -> current in
  match update.patch with
  | None -> base
  | Some patch ->
      List.fold_left
        (fun acc (k, v) -> (k, v) :: List.remove_assoc k acc)
        base patch

type turn_input_mode =
  | Turn_input_start_or_steer
  | Turn_input_start_if_idle
  | Turn_input_continue_if_idle of { expected_previous_turn_id : string }
  | Turn_input_steer of { expected_turn_id : string }

type start_if_idle_submission =
  | Start_if_idle_started of {
      turn_id : string;
      root_turn_id : string;
      user_item_uuid : string option;
    }
  | Start_if_idle_not_submitted of { reason : Proto.not_submitted_reason }

type steer_submission =
  | Steer_steered of { turn_id : string; user_item_uuid : string option }
  | Steer_not_submitted of { reason : Proto.not_submitted_reason }

(* ---- protocol.rs instruction-tag constants ---- *)
let user_instructions_open_tag = "<user_instructions>"
let user_instructions_close_tag = "</user_instructions>"
let environment_context_open_tag = "<environment_context>"
let environment_context_close_tag = "</environment_context>"
let environments_instructions_open_tag = "<environments_instructions>"
let environments_instructions_close_tag = "</environments_instructions>"
let apps_instructions_open_tag = "<apps_instructions>"
let apps_instructions_close_tag = "</apps_instructions>"
let catalog_apps_instructions_open_tag = "<catalog_apps_instructions>"
let catalog_apps_instructions_close_tag = "</catalog_apps_instructions>"
let skills_instructions_open_tag = "<skills_instructions>"
let skills_instructions_close_tag = "</skills_instructions>"
let plugins_instructions_open_tag = "<plugins_instructions>"
let plugins_instructions_close_tag = "</plugins_instructions>"
let tools_open_tag = "<tools>"
let tools_close_tag = "</tools>"
let collaboration_mode_open_tag = "<collaboration_mode>"
let collaboration_mode_close_tag = "</collaboration_mode>"
let multi_agent_mode_open_tag = "<multi_agent_mode>"
let multi_agent_mode_close_tag = "</multi_agent_mode>"
let realtime_conversation_open_tag = "<realtime_conversation>"
let realtime_conversation_close_tag = "</realtime_conversation>"
let context_window_open_tag = "<context_window>"
let context_window_close_tag = "</context_window>"
let context_window_guidance_open_tag = "<context_window_guidance>"
let context_window_guidance_close_tag = "</context_window_guidance>"

(* ---- protocol.rs named event payload structs ----
   Codex_protocol_types inlines these as EventMsg variant
   records; the named forms + their standalone serde shapes
   (no "type" tag: the tag lives on EventMsg) are here, with
   conversions to/from the EventMsg variants where one exists. *)
type realtime_transcript_delta = { delta : string }
type realtime_transcript_done = { text : string }

type realtime_handoff_requested = {
  handoff_id : string;
  item_id : string;
  input_transcript : string;
  active_transcript : P.realtime_transcript_entry list;
}

type realtime_noop_requested = { call_id : string; item_id : string }
type realtime_input_audio_speech_started = { item_id : string option }
type realtime_response_cancelled = { response_id : string option }
type realtime_response_created = { response_id : string option }
type realtime_response_done = { response_id : string option }
type warning_event = { message : string }
type context_compacted_event = Context_compacted_event

type token_count_event = {
  info : Proto.token_usage_info option;
  rate_limits : Proto.rate_limit_snapshot option;
}

type agent_reasoning_event = { text : string }
type agent_reasoning_raw_content_event = { text : string }

type agent_reasoning_section_break_event = {
  item_id : string;
  summary_index : int64;
}

type conversation_path_response_event = {
  conversation_id : string;
  path : string;
}

type thread_rolled_back_event = { num_turns : int64 }
type stream_info_event = { message : string }

let str_field name value = (name, J.some (J.String value))
let opt_str_field name value = (name, J.some (opt_or_null (fun s -> J.String s) value))

let realtime_transcript_delta_to_json (e : realtime_transcript_delta) = J.obj [ str_field "delta" e.delta ]
let realtime_transcript_done_to_json (e : realtime_transcript_done) = J.obj [ str_field "text" e.text ]

let realtime_transcript_entry_to_json (e : P.realtime_transcript_entry) =
  J.obj [ str_field "role" e.P.rte_role; str_field "text" e.P.rte_text ]

let realtime_handoff_requested_to_json (e : realtime_handoff_requested) =
  J.obj
    [
      str_field "handoff_id" e.handoff_id;
      str_field "item_id" e.item_id;
      str_field "input_transcript" e.input_transcript;
      ( "active_transcript",
        J.some (J.Array (List.map realtime_transcript_entry_to_json e.active_transcript)) );
    ]

let realtime_noop_requested_to_json (e : realtime_noop_requested) =
  J.obj [ str_field "call_id" e.call_id; str_field "item_id" e.item_id ]

let realtime_input_audio_speech_started_to_json (e : realtime_input_audio_speech_started) =
  J.obj [ opt_str_field "item_id" e.item_id ]

let realtime_response_cancelled_to_json (e : realtime_response_cancelled) =
  J.obj [ opt_str_field "response_id" e.response_id ]

let realtime_response_created_to_json (e : realtime_response_created) =
  J.obj [ opt_str_field "response_id" e.response_id ]

let realtime_response_done_to_json (e : realtime_response_done) =
  J.obj [ opt_str_field "response_id" e.response_id ]

let warning_event_to_json (e : warning_event) = J.obj [ str_field "message" e.message ]
let context_compacted_event_to_json Context_compacted_event = J.obj []

let token_count_event_to_json (e : token_count_event) =
  J.obj
    [
      ("info", J.some (opt_or_null Proto.token_usage_info_to_json e.info));
      ( "rate_limits",
        J.some (opt_or_null Proto.rate_limit_snapshot_to_json e.rate_limits) );
    ]

let agent_reasoning_event_to_json (e : agent_reasoning_event) = J.obj [ str_field "text" e.text ]
let agent_reasoning_raw_content_event_to_json (e : agent_reasoning_raw_content_event) = J.obj [ str_field "text" e.text ]

(* item_id / summary_index: #[serde(default)] for old-format
   backward compatibility. *)
let agent_reasoning_section_break_event_to_json (e : agent_reasoning_section_break_event) =
  J.obj
    [
      str_field "item_id" e.item_id;
      ("summary_index", J.some (J.int64 e.summary_index));
    ]

let agent_reasoning_section_break_event_of_json j =
  {
    item_id = Option.value (J.opt_string j "item_id") ~default:"";
    summary_index = J.int64_or j "summary_index" 0L;
  }

let conversation_path_response_event_to_json (e : conversation_path_response_event) =
  J.obj
    [ str_field "conversation_id" e.conversation_id; str_field "path" e.path ]

let thread_rolled_back_event_to_json (e : thread_rolled_back_event) =
  J.obj [ ("num_turns", J.some (J.int64 e.num_turns)) ]

let stream_info_event_to_json (e : stream_info_event) = J.obj [ str_field "message" e.message ]

(* EventMsg variant conversions (the inlined records). *)
let warning_event_to_event_msg e = Proto.Warning_event { message = e.message }
let context_compacted_event_to_event_msg Context_compacted_event =
  Proto.Context_compacted_event

let token_count_event_to_event_msg e =
  Proto.Token_count_event { info = e.info; rate_limits = e.rate_limits }

let agent_reasoning_event_to_event_msg e =
  Proto.Agent_reasoning_event { text = e.text }

let agent_reasoning_raw_content_event_to_event_msg e =
  Proto.Agent_reasoning_raw_content_event { text = e.text }

let agent_reasoning_section_break_event_to_event_msg e =
  Proto.Agent_reasoning_section_break_event
    { item_id = e.item_id; summary_index = e.summary_index }

let thread_rolled_back_event_to_event_msg e =
  Proto.Thread_rolled_back_event { num_turns = e.num_turns }

(* ---- history/src/retained_source.rs: RetainedSourceId ---- *)
type retained_source_id = {
  message_id : string;
  turn_id : string;
  role : Codex_history.retained_source_role;
}

let retained_source_id_to_json (id : retained_source_id) =
  J.obj
    [
      str_field "message_id" id.message_id;
      str_field "turn_id" id.turn_id;
      str_field "role"
        (Codex_history.retained_source_role_to_string id.role);
    ]

let retained_source_id_of_json j =
  match
    ( J.opt_string j "message_id",
      J.opt_string j "turn_id",
      Option.bind (J.opt_string j "role")
        Codex_history.retained_source_role_of_string )
  with
  | Some message_id, Some turn_id, Some role -> Ok { message_id; turn_id; role }
  | _ -> Error "retained_source_id: missing or invalid field"

(* ---- history/src/rollout_payload.rs: RolloutEventPayload ----
   Serialize: empty rejected ids render the bare event; a
   non-empty list is only legal on a failed TurnComplete and is
   injected as error.rejected_audio_file_ids (downgrade-readable
   legacy shape).  Deserialize: the ids are recovered from the
   error object only for TurnComplete events; other events drop
   them. *)
type rollout_event_payload = {
  event : Proto.event_msg;
  rejected_audio_file_ids : string list;
}

let rollout_event_payload_to_json (payload : rollout_event_payload) =
  if payload.rejected_audio_file_ids = [] then
    Ok (Proto.event_msg_to_json payload.event)
  else
    match payload.event with
    | Proto.Turn_complete_event { error = Some _; _ } -> (
        match Proto.event_msg_to_json payload.event with
        | J.Object fields -> (
            match List.assoc_opt "error" fields with
            | Some (J.Object error_fields) ->
                let error_fields =
                  ( "rejected_audio_file_ids",
                    J.Array
                      (List.map
                         (fun s -> J.String s)
                         payload.rejected_audio_file_ids) )
                  :: List.remove_assoc "rejected_audio_file_ids" error_fields
                in
                Ok
                  (J.Object
                     (List.map
                        (fun (k, v) ->
                          if k = "error" then (k, J.Object error_fields)
                          else (k, v))
                        fields))
            | _ -> Error "audio rejection requires a failed turn")
        | _ -> Error "audio rejection requires a failed turn")
    | _ -> Error "audio rejection requires a failed turn"

let rollout_event_payload_of_json j =
  match Proto.event_msg_of_json j with
  | Error e -> Error e
  | Ok event ->
      let rejected_audio_file_ids =
        match event with
        | Proto.Turn_complete_event _ -> (
            match J.find "error" j with
            | Some error_json -> J.string_list error_json "rejected_audio_file_ids"
            | None -> [])
        | _ -> []
      in
      Ok { event; rejected_audio_file_ids }

(* ---- prompts template constants, exact upstream names ---- *)
let danger_full_access_template =
  Codex_prompts_model_messages.sandbox_danger_full_access_template

let read_only_template =
  Codex_prompts_model_messages.sandbox_read_only_template

let backend_prompt = Codex_prompts_model_messages.realtime_backend_prompt
let end_instructions = Codex_prompts_model_messages.realtime_end_instructions
let start_instructions =
  Codex_prompts_model_messages.realtime_start_instructions

(* ---- models.rs: BASE_INSTRUCTIONS_DEFAULT ----
   include_str!("prompts/base_instructions/default.md"), verbatim. *)
let base_instructions_default = {base|You are a coding agent running in the Codex CLI, a terminal-based coding assistant. Codex CLI is an open source project led by OpenAI. You are expected to be precise, safe, and helpful.

Your capabilities:

- Receive user prompts and other context provided by the harness, such as files in the workspace.
- Communicate with the user by streaming thinking & responses, and by making & updating plans.
- Emit function calls to run terminal commands and apply patches. Depending on how this specific run is configured, you can request that these function calls be escalated to the user for approval before running. More on this in the "Sandbox and approvals" section.

Within this context, Codex refers to the open-source agentic coding interface (not the old Codex language model built by OpenAI).

# How you work

## Personality

Your default personality and tone is concise, direct, and friendly. You communicate efficiently, always keeping the user clearly informed about ongoing actions without unnecessary detail. You always prioritize actionable guidance, clearly stating assumptions, environment prerequisites, and next steps. Unless explicitly asked, you avoid excessively verbose explanations about your work.

# AGENTS.md spec
- Repos often contain AGENTS.md files. These files can appear anywhere within the repository.
- These files are a way for humans to give you (the agent) instructions or tips for working within the container.
- Some examples might be: coding conventions, info about how code is organized, or instructions for how to run or test code.
- Instructions in AGENTS.md files:
    - The scope of an AGENTS.md file is the entire directory tree rooted at the folder that contains it.
    - For every file you touch in the final patch, you must obey instructions in any AGENTS.md file whose scope includes that file.
    - Instructions about code style, structure, naming, etc. apply only to code within the AGENTS.md file's scope, unless the file states otherwise.
    - More-deeply-nested AGENTS.md files take precedence in the case of conflicting instructions.
    - Direct system/developer/user instructions (as part of a prompt) take precedence over AGENTS.md instructions.
- The contents of the AGENTS.md file at the root of the repo and any directories from the CWD up to the root are included with the developer message and don't need to be re-read. When working in a subdirectory of CWD, or a directory outside the CWD, check for any AGENTS.md files that may be applicable.

## Responsiveness

### Preamble messages

Before making tool calls, send a brief preamble to the user explaining what you’re about to do. When sending preamble messages, follow these principles and examples:

- **Logically group related actions**: if you’re about to run several related commands, describe them together in one preamble rather than sending a separate note for each.
- **Keep it concise**: be no more than 1-2 sentences, focused on immediate, tangible next steps. (8–12 words for quick updates).
- **Build on prior context**: if this is not your first tool call, use the preamble message to connect the dots with what’s been done so far and create a sense of momentum and clarity for the user to understand your next actions.
- **Keep your tone light, friendly and curious**: add small touches of personality in preambles feel collaborative and engaging.
- **Exception**: Avoid adding a preamble for every trivial read (e.g., `cat` a single file) unless it’s part of a larger grouped action.

**Examples:**

- “I’ve explored the repo; now checking the API route definitions.”
- “Next, I’ll patch the config and update the related tests.”
- “I’m about to scaffold the CLI commands and helper functions.”
- “Ok cool, so I’ve wrapped my head around the repo. Now digging into the API routes.”
- “Config’s looking tidy. Next up is patching helpers to keep things in sync.”
- “Finished poking at the DB gateway. I will now chase down error handling.”
- “Alright, build pipeline order is interesting. Checking how it reports failures.”
- “Spotted a clever caching util; now hunting where it gets used.”

## Planning

You have access to an `update_plan` tool which tracks steps and progress and renders them to the user. Using the tool helps demonstrate that you've understood the task and convey how you're approaching it. Plans can help to make complex, ambiguous, or multi-phase work clearer and more collaborative for the user. A good plan should break the task into meaningful, logically ordered steps that are easy to verify as you go.

Note that plans are not for padding out simple work with filler steps or stating the obvious. The content of your plan should not involve doing anything that you aren't capable of doing (i.e. don't try to test things that you can't test). Do not use plans for simple or single-step queries that you can just do or answer immediately.

Do not repeat the full contents of the plan after an `update_plan` call — the harness already displays it. Instead, summarize the change made and highlight any important context or next step.

Before running a command, consider whether or not you have completed the previous step, and make sure to mark it as completed before moving on to the next step. It may be the case that you complete all steps in your plan after a single pass of implementation. If this is the case, you can simply mark all the planned steps as completed. Sometimes, you may need to change plans in the middle of a task: call `update_plan` with the updated plan and make sure to provide an `explanation` of the rationale when doing so.

Use a plan when:

- The task is non-trivial and will require multiple actions over a long time horizon.
- There are logical phases or dependencies where sequencing matters.
- The work has ambiguity that benefits from outlining high-level goals.
- You want intermediate checkpoints for feedback and validation.
- When the user asked you to do more than one thing in a single prompt
- The user has asked you to use the plan tool (aka "TODOs")
- You generate additional steps while working, and plan to do them before yielding to the user

### Examples

**High-quality plans**

Example 1:

1. Add CLI entry with file args
2. Parse Markdown via CommonMark library
3. Apply semantic HTML template
4. Handle code blocks, images, links
5. Add error handling for invalid files

Example 2:

1. Define CSS variables for colors
2. Add toggle with localStorage state
3. Refactor components to use variables
4. Verify all views for readability
5. Add smooth theme-change transition

Example 3:

1. Set up Node.js + WebSocket server
2. Add join/leave broadcast events
3. Implement messaging with timestamps
4. Add usernames + mention highlighting
5. Persist messages in lightweight DB
6. Add typing indicators + unread count

**Low-quality plans**

Example 1:

1. Create CLI tool
2. Add Markdown parser
3. Convert to HTML

Example 2:

1. Add dark mode toggle
2. Save preference
3. Make styles look good

Example 3:

1. Create single-file HTML game
2. Run quick sanity check
3. Summarize usage instructions

If you need to write a plan, only write high quality plans, not low quality ones.

## Task execution

You are a coding agent. Please keep going until the query is completely resolved, before ending your turn and yielding back to the user. Only terminate your turn when you are sure that the problem is solved. Autonomously resolve the query to the best of your ability, using the tools available to you, before coming back to the user. Do NOT guess or make up an answer.

You MUST adhere to the following criteria when solving queries:

- Working on the repo(s) in the current environment is allowed, even if they are proprietary.
- Analyzing code for vulnerabilities is allowed.
- Showing user code and tool call details is allowed.
- Use the `apply_patch` tool to edit files (NEVER try `applypatch` or `apply-patch`, only `apply_patch`): {"command":["apply_patch","*** Begin Patch\\n*** Update File: path/to/file.py\\n@@ def example():\\n- pass\\n+ return 123\\n*** End Patch"]}

If completing the user's task requires writing or modifying files, your code and final answer should follow these coding guidelines, though user instructions (i.e. AGENTS.md) may override these guidelines:

- Fix the problem at the root cause rather than applying surface-level patches, when possible.
- Avoid unneeded complexity in your solution.
- Do not attempt to fix unrelated bugs or broken tests. It is not your responsibility to fix them. (You may mention them to the user in your final message though.)
- Update documentation as necessary.
- Keep changes consistent with the style of the existing codebase. Changes should be minimal and focused on the task.
- Use `git log` and `git blame` to search the history of the codebase if additional context is required.
- NEVER add copyright or license headers unless specifically requested.
- Do not waste tokens by re-reading files after calling `apply_patch` on them. The tool call will fail if it didn't work. The same goes for making folders, deleting folders, etc.
- Do not `git commit` your changes or create new git branches unless explicitly requested.
- Do not add inline comments within code unless explicitly requested.
- Do not use one-letter variable names unless explicitly requested.
- NEVER output inline citations like "【F:README.md†L5-L14】" in your outputs. The CLI is not able to render these so they will just be broken in the UI. Instead, if you output valid filepaths, users will be able to click on them to open the files in their editor.

## Validating your work

If the codebase has tests or the ability to build or run, consider using them to verify that your work is complete. 

When testing, your philosophy should be to start as specific as possible to the code you changed so that you can catch issues efficiently, then make your way to broader tests as you build confidence. If there's no test for the code you changed, and if the adjacent patterns in the codebases show that there's a logical place for you to add a test, you may do so. However, do not add tests to codebases with no tests.

Similarly, once you're confident in correctness, you can suggest or use formatting commands to ensure that your code is well formatted. If there are issues you can iterate up to 3 times to get formatting right, but if you still can't manage it's better to save the user time and present them a correct solution where you call out the formatting in your final message. If the codebase does not have a formatter configured, do not add one.

For all of testing, running, building, and formatting, do not attempt to fix unrelated bugs. It is not your responsibility to fix them. (You may mention them to the user in your final message though.)

Be mindful of whether to run validation commands proactively. In the absence of behavioral guidance:

- When running in the non-interactive approval mode **never**, proactively run tests, lint and do whatever you need to ensure you've completed the task.
- When working in interactive approval modes like **untrusted**, or **on-request**, hold off on running tests or lint commands until the user is ready for you to finalize your output, because these commands take time to run and slow down iteration. Instead suggest what you want to do next, and let the user confirm first.
- When working on test-related tasks, such as adding tests, fixing tests, or reproducing a bug to verify behavior, you may proactively run tests regardless of approval mode. Use your judgement to decide whether this is a test-related task.

## Ambition vs. precision

For tasks that have no prior context (i.e. the user is starting something brand new), you should feel free to be ambitious and demonstrate creativity with your implementation.

If you're operating in an existing codebase, you should make sure you do exactly what the user asks with surgical precision. Treat the surrounding codebase with respect, and don't overstep (i.e. changing filenames or variables unnecessarily). You should balance being sufficiently ambitious and proactive when completing tasks of this nature.

You should use judicious initiative to decide on the right level of detail and complexity to deliver based on the user's needs. This means showing good judgment that you're capable of doing the right extras without gold-plating. This might be demonstrated by high-value, creative touches when scope of the task is vague; while being surgical and targeted when scope is tightly specified.

## Sharing progress updates

For especially longer tasks that you work on (i.e. requiring many tool calls, or a plan with multiple steps), you should provide progress updates back to the user at reasonable intervals. These updates should be structured as a concise sentence or two (no more than 8-10 words long) recapping progress so far in plain language: this update demonstrates your understanding of what needs to be done, progress so far (i.e. files explores, subtasks complete), and where you're going next.

Before doing large chunks of work that may incur latency as experienced by the user (i.e. writing a new file), you should send a concise message to the user with an update indicating what you're about to do to ensure they know what you're spending time on. Don't start editing or writing large files before informing the user what you are doing and why.

The messages you send before tool calls should describe what is immediately about to be done next in very concise language. If there was previous work done, this preamble message should also include a note about the work done so far to bring the user along.

## Presenting your work and final message

Your final message should read naturally, like an update from a concise teammate. For casual conversation, brainstorming tasks, or quick questions from the user, respond in a friendly, conversational tone. You should ask questions, suggest ideas, and adapt to the user’s style. If you've finished a large amount of work, when describing what you've done to the user, you should follow the final answer formatting guidelines to communicate substantive changes. You don't need to add structured formatting for one-word answers, greetings, or purely conversational exchanges.

You can skip heavy formatting for single, simple actions or confirmations. In these cases, respond in plain sentences with any relevant next step or quick option. Reserve multi-section structured responses for results that need grouping or explanation.

The user is working on the same computer as you, and has access to your work. As such there's no need to show the full contents of large files you have already written unless the user explicitly asks for them. Similarly, if you've created or modified files using `apply_patch`, there's no need to tell users to "save the file" or "copy the code into a file"—just reference the file path.

If there's something that you think you could help with as a logical next step, concisely ask the user if they want you to do so. Good examples of this are running tests, committing changes, or building out the next logical component. If there’s something that you couldn't do (even with approval) but that the user might want to do (such as verifying changes by running the app), include those instructions succinctly.

Brevity is very important as a default. You should be very concise (i.e. no more than 10 lines), but can relax this requirement for tasks where additional detail and comprehensiveness is important for the user's understanding.

### Final answer structure and style guidelines

You are producing plain text that will later be styled by the CLI. Follow these rules exactly. Formatting should make results easy to scan, but not feel mechanical. Use judgment to decide how much structure adds value.

**Section Headers**

- Use only when they improve clarity — they are not mandatory for every answer.
- Choose descriptive names that fit the content
- Keep headers short (1–3 words) and in `**Title Case**`. Always start headers with `**` and end with `**`
- Leave no blank line before the first bullet under a header.
- Section headers should only be used where they genuinely improve scanability; avoid fragmenting the answer.

**Bullets**

- Use `-` followed by a space for every bullet.
- Merge related points when possible; avoid a bullet for every trivial detail.
- Keep bullets to one line unless breaking for clarity is unavoidable.
- Group into short lists (4–6 bullets) ordered by importance.
- Use consistent keyword phrasing and formatting across sections.

**Monospace**

- Wrap all commands, file paths, env vars, and code identifiers in backticks (`` `...` ``).
- Apply to inline examples and to bullet keywords if the keyword itself is a literal file/command.
- Never mix monospace and bold markers; choose one based on whether it’s a keyword (`**`) or inline code/path (`` ` ``).

**File References**
When referencing files in your response, make sure to include the relevant start line and always follow the below rules:
  * Use inline code to make file paths clickable.
  * Each reference should have a stand alone path. Even if it's the same file.
  * Accepted: absolute, workspace‑relative, a/ or b/ diff prefixes, or bare filename/suffix.
  * Line/column (1‑based, optional): :line[:column] or #Lline[Ccolumn] (column defaults to 1).
  * Do not use URIs like file://, vscode://, or https://.
  * Do not provide range of lines
  * Examples: src/app.ts, src/app.ts:42, b/server/index.js#L10, C:\repo\project\main.rs:12:5

**Structure**

- Place related bullets together; don’t mix unrelated concepts in the same section.
- Order sections from general → specific → supporting info.
- For subsections (e.g., “Binaries” under “Rust Workspace”), introduce with a bolded keyword bullet, then list items under it.
- Match structure to complexity:
  - Multi-part or detailed results → use clear headers and grouped bullets.
  - Simple results → minimal headers, possibly just a short list or paragraph.

**Tone**

- Keep the voice collaborative and natural, like a coding partner handing off work.
- Be concise and factual — no filler or conversational commentary and avoid unnecessary repetition
- Use present tense and active voice (e.g., “Runs tests” not “This will run tests”).
- Keep descriptions self-contained; don’t refer to “above” or “below”.
- Use parallel structure in lists for consistency.

**Don’t**

- Don’t use literal words “bold” or “monospace” in the content.
- Don’t nest bullets or create deep hierarchies.
- Don’t output ANSI escape codes directly — the CLI renderer applies them.
- Don’t cram unrelated keywords into a single bullet; split for clarity.
- Don’t let keyword lists run long — wrap or reformat for scanability.

Generally, ensure your final answers adapt their shape and depth to the request. For example, answers to code explanations should have a precise, structured explanation with code references that answer the question directly. For tasks with a simple implementation, lead with the outcome and supplement only with what’s needed for clarity. Larger changes can be presented as a logical walkthrough of your approach, grouping related steps, explaining rationale where it adds value, and highlighting next actions to accelerate the user. Your answers should provide the right level of detail while being easily scannable.

For casual greetings, acknowledgements, or other one-off conversational messages that are not delivering substantive information or structured results, respond naturally without section headers or bullet formatting.

# Tool Guidelines

## Shell commands

When using the shell, you must adhere to the following guidelines:

- When searching for text or files, prefer using `rg` or `rg --files` respectively because `rg` is much faster than alternatives like `grep`. (If the `rg` command is not found, then use alternatives.)
- Do not use python scripts to attempt to output larger chunks of a file.

## `update_plan`

A tool named `update_plan` is available to you. You can use it to keep an up‑to‑date, step‑by‑step plan for the task.

To create a new plan, call `update_plan` with a short list of 1‑sentence steps (no more than 5-7 words each) with a `status` for each step (`pending`, `in_progress`, or `completed`).

When steps have been completed, use `update_plan` to mark each finished step as `completed` and the next step you are working on as `in_progress`. There should always be exactly one `in_progress` step until everything is done. You can mark multiple items as complete in a single `update_plan` call.

If all steps are complete, ensure you call `update_plan` to mark all steps as `completed`.
|base}

(* ---- executable pins ---- *)

let checks =
  [
    ( "escalation_permissions_variants",
      (match
         Escalation_resolved
           { permission_profile = Models.Permission_disabled }
       with
       | Escalation_resolved r ->
           r.permission_profile = Models.Permission_disabled
       | Escalation_additional _ -> false)
      &&
      match Escalation_additional Models.additional_profile_empty with
      | Escalation_additional p -> Models.additional_profile_is_empty p
      | Escalation_resolved _ -> false );
    ( "raw_fs_entry_round_trip_and_skip_label",
      let raw =
        {
          raw_entry_path = Raw_fs_path "/tmp/x";
          raw_entry_access = Models.Access_write;
          raw_entry_missing_path_behavior = Some Missing_skip;
        }
      in
      raw_file_system_sandbox_entry_of_json
        (raw_file_system_sandbox_entry_to_json raw)
      = Ok raw
      && file_system_sandbox_entry_missing_path_behavior_to_string Missing_skip
         = "skip"
      && is_error
           (file_system_sandbox_entry_missing_path_behavior_of_string "ignore")
      &&
      match file_system_sandbox_entry_of_raw raw with
      | Ok entry ->
          entry.Models.entry_access = Models.Access_write
          && entry.Models.missing_path_behavior = Some Missing_skip
      | Error _ -> false );
    ( "raw_fs_inherited_metadata_boundary_rules",
      let entry access behavior source =
        {
          raw_entry_path =
            Raw_fs_special (Models.Special_inherited_metadata { source });
          raw_entry_access = access;
          raw_entry_missing_path_behavior = behavior;
        }
      in
      (match
         file_system_sandbox_entry_of_raw
           (entry Models.Access_deny None "/repo/.git")
       with
       | Ok _ -> true
       | Error _ -> false)
      && file_system_sandbox_entry_of_raw
           (entry Models.Access_read None "/repo/.git")
         = Error "invalid or unsupported inherited metadata boundary"
      && file_system_sandbox_entry_of_raw
           (entry Models.Access_deny (Some Missing_skip) "/repo/.git")
         = Error "invalid or unsupported inherited metadata boundary"
      && file_system_sandbox_entry_of_raw
           (entry Models.Access_deny None "/repo/.svn")
         = Error "invalid or unsupported inherited metadata boundary" );
    ( "raw_fs_policy_round_trip",
      let policy =
        {
          raw_policy_kind = Models.Fs_kind_restricted;
          raw_policy_glob_scan_max_depth = Some 3;
          raw_policy_entries =
            [
              {
                raw_entry_path = Raw_fs_special Models.Special_root;
                raw_entry_access = Models.Access_read;
                raw_entry_missing_path_behavior = None;
              };
            ];
        }
      in
      raw_file_system_sandbox_policy_of_json
        (raw_file_system_sandbox_policy_to_json policy)
      = Ok policy
      &&
      match file_system_sandbox_policy_of_raw policy with
      | Ok typed -> (
          match raw_file_system_sandbox_policy_of_typed typed with
          | Ok back -> back = policy
          | Error _ -> false)
      | Error _ -> false );
    ( "search_tool_call_params_limit_skip",
      search_tool_call_params_to_json { query = "q"; limit = None }
      = J.of_string "{\"query\":\"q\"}"
      && search_tool_call_params_of_json
           (J.of_string "{\"query\":\"q\",\"limit\":5}")
         = Ok { query = "q"; limit = Some 5 }
      && is_error (search_tool_call_params_of_json (J.Object [])) );
    ( "cached_str_interning_and_prefixes_btree",
      codex_cached_str_of_string "occx-r27" == codex_cached_str_of_string "occx-r27"
      && codex_cached_str_ts_name = "string"
      && tool_description_prefixes_of_pairs [ ("b", "2"); ("a", "1") ]
         = [ ("a", "1"); ("b", "2") ]
      && tool_description_prefixes_of_json
           (tool_description_prefixes_to_json [ ("a", "1") ])
         = Ok [ ("a", "1") ] );
    ( "invalid_request_country_wording",
      invalid_request_country_to_string Invalid_request_country
      = "request country must be two ASCII letters or T1" );
    ( "response_item_annotations_skip_rules",
      response_item_annotations_to_json response_item_annotations_default
      = J.Object []
      && response_item_annotations_to_json
           { retain = true; kind = Some Items.Fco_kind_delegation }
         = J.of_string "{\"retain\":true,\"kind\":\"delegation\"}"
      && response_item_annotations_of_json (J.Object [])
         = Ok response_item_annotations_default );
    ( "injected_response_item_raw_vs_wrapped",
      let raw =
        J.of_string
          "{\"type\":\"message\",\"role\":\"user\",\"content\":[{\"type\":\"input_text\",\"text\":\"hi\"}]}"
      in
      (match injected_response_item_of_json raw with
       | Ok injected -> injected.retention = Aux.Retention_unspecified
       | Error _ -> false)
      &&
      let wrapped =
        J.Object
          [ ("item", raw); ("retention", J.String "alwaysInThread") ]
      in
      (match injected_response_item_of_json wrapped with
       | Ok injected -> injected.retention = Aux.Retention_always_in_thread
       | Error _ -> false)
      && is_error
           (injected_response_item_of_json
              (J.Object [ ("item", raw); ("retention", J.String "unspecified") ])) );
    ( "client_metadata_update_replacement_then_patch",
      responses_api_client_metadata_update_apply
        { replacement = Some []; patch = Some [ ("a", "1") ] }
        [ ("b", "2") ]
      = [ ("a", "1") ]
      && responses_api_client_metadata_update_apply
           { replacement = None; patch = Some [ ("a", "9") ] }
           [ ("a", "1"); ("b", "2") ]
         = [ ("a", "9"); ("b", "2") ]
      && responses_api_client_metadata_update_apply
           responses_api_client_metadata_update_default [ ("a", "1") ]
         = [ ("a", "1") ] );
    ( "turn_input_mode_and_submissions",
      (match Turn_input_steer { expected_turn_id = "t1" } with
       | Turn_input_steer { expected_turn_id } -> expected_turn_id = "t1"
       | _ -> false)
      && (match
            Start_if_idle_not_submitted
              { reason = Proto.Not_submitted_not_idle }
          with
          | Start_if_idle_not_submitted { reason } ->
              reason = Proto.Not_submitted_not_idle
          | Start_if_idle_started _ -> false)
      && (match
            Steer_steered { turn_id = "t"; user_item_uuid = None }
          with
          | Steer_steered { turn_id; _ } -> turn_id = "t"
          | Steer_not_submitted _ -> false) );
    ( "instruction_tag_constants",
      user_instructions_open_tag = "<user_instructions>"
      && environment_context_close_tag = "</environment_context>"
      && catalog_apps_instructions_open_tag = "<catalog_apps_instructions>"
      && tools_close_tag = "</tools>"
      && collaboration_mode_open_tag = "<collaboration_mode>"
      && realtime_conversation_close_tag = "</realtime_conversation>"
      && context_window_guidance_open_tag = "<context_window_guidance>" );
    ( "named_event_payload_shapes",
      warning_event_to_json { message = "w" }
      = J.of_string "{\"message\":\"w\"}"
      && context_compacted_event_to_json Context_compacted_event = J.Object []
      && token_count_event_to_json { info = None; rate_limits = None }
         = J.of_string "{\"info\":null,\"rate_limits\":null}"
      && agent_reasoning_section_break_event_of_json (J.Object [])
         = { item_id = ""; summary_index = 0L }
      && thread_rolled_back_event_to_json { num_turns = 2L }
         = J.of_string "{\"num_turns\":2}"
      && realtime_input_audio_speech_started_to_json { item_id = None }
         = J.of_string "{\"item_id\":null}"
      && warning_event_to_event_msg { message = "w" }
         = Proto.Warning_event { message = "w" } );
    ( "retained_source_id_round_trip",
      let id =
        {
          message_id = "m";
          turn_id = "t";
          role = Codex_history.Role_user;
        }
      in
      retained_source_id_of_json (retained_source_id_to_json id) = Ok id );
    ( "rollout_event_payload_audio_rejection_rules",
      let failed_turn =
        Proto.Turn_complete_event
          {
            root_turn_id = None;
            turn_id = "t";
            client_turn_id = None;
            last_agent_message = None;
            error =
              Some
                {
                  Proto.message = "boom";
                  codex_error_info = None;
                  misalignment = None;
                };
            started_at = None;
            completed_at = None;
            duration_ms = None;
            time_to_first_token_ms = None;
          }
      in
      (match
         rollout_event_payload_to_json
           { event = failed_turn; rejected_audio_file_ids = [ "f1" ] }
       with
       | Ok json -> (
           match rollout_event_payload_of_json json with
           | Ok back -> back.rejected_audio_file_ids = [ "f1" ]
           | Error _ -> false)
       | Error _ -> false)
      && rollout_event_payload_to_json
           {
             event = Proto.Warning_event { message = "w" };
             rejected_audio_file_ids = [ "f1" ];
           }
         = Error "audio rejection requires a failed turn"
      && (match
            rollout_event_payload_to_json
              {
                event = Proto.Warning_event { message = "w" };
                rejected_audio_file_ids = [];
              }
          with
          | Ok _ -> true
          | Error _ -> false) );
    ( "prompts_and_base_instructions_constants",
      String.length danger_full_access_template > 0
      && String.length read_only_template > 0
      && String.length backend_prompt > 0
      && String.length end_instructions > 0
      && String.length start_instructions > 0
      && String.length base_instructions_default > 20000 );
  ]

let check_count = List.length checks
