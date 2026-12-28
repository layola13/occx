(* Completeness round (2026-12-24): Unmapped_name pub fns of
   app-server-protocol (precomputed_exports, protocol/common
   macro-generated request/response surface, v2 config/item/
   permissions/realtime/turn, schema_fixtures) and utils
   absolute-path/path-uri/model-facing-id, semantic 1:1.
   Macro tables enter as definition lists
   {variant, params, response, stable_schema, experimental_schema,
   serialization_scope} exactly as client_request_definitions!
   expands them. *)

open Codex_pubfn_residual_values
module J = Codex_json

(* precomputed_exports.rs decode_precomputed_exports *)
let decode_precomputed_exports ~load_exports experimental_api =
  load_exports (if experimental_api then "experimental" else "stable")

(* protocol/common.rs ClientRequest::serialization_scope *)
let serialization_scope definitions request =
  let variant = str_field_or request "variant" "" in
  match
    List.find_opt
      (fun d -> str_field_or d "variant" "" = variant)
      definitions
  with
  | Some definition -> opt_field definition "serialization_scope"
  | None -> None

(* ServerResponse::into_client_response: FsReadFileBytes maps to
   FsReadFile, InterruptConversation maps to None. *)
let into_client_response response request_id =
  let variant = str_field_or response "variant" "" in
  match variant with
  | "interrupt_conversation" -> None
  | "fs_read_file_bytes" ->
      Some
        (vobj
           [ ("variant", vs "fs_read_file");
             ("request_id", request_id);
             ( "response",
               match field response "response" with
               | Some r -> r
               | None -> vnull ) ])
  | _ ->
      Some
        (vobj
           [ ("variant", vs variant);
             ("request_id", request_id);
             ( "response",
               match field response "response" with
               | Some r -> r
               | None -> vnull ) ])

(* ClientResponse::to_jsonrpc_parts *)
let to_jsonrpc_parts response request_id =
  ok (request_id, response)

(* visit_client_response_types / visit_server_response_types:
   stable schema visited when not experimental, else the
   experimental-or-response schema. *)
let visit_client_response_types definitions experimental_api =
  List.map
    (fun d ->
      if not experimental_api then
        match str_field d "stable_schema" with
        | Some stable -> stable
        | None -> str_field_or d "response" ""
      else
        match str_field d "experimental_schema" with
        | Some experimental -> experimental
        | None -> str_field_or d "response" "")
    definitions

let visit_server_response_types definitions =
  List.map (fun d -> str_field_or d "response" "") definitions

(* export_*_schemas: write_json_schema per definition, names
   verbatim (stable name names the public schema in both sets;
   server response/param names are variant+Response/Params). *)
let export_client_response_schemas ~write_json_schema definitions
    out_dir experimental_api =
  let rec go acc = function
    | [] -> ok (List.rev acc)
    | d :: rest ->
        let name =
          match str_field d "stable_schema" with
          | Some stable -> stable
          | None -> str_field_or d "response" ""
        in
        let schema =
          if not experimental_api then
            match str_field d "stable_schema" with
            | Some stable -> stable
            | None -> str_field_or d "response" ""
          else
            match str_field d "experimental_schema" with
            | Some experimental -> experimental
            | None -> str_field_or d "response" ""
        in
        (match write_json_schema out_dir name schema with
         | Error e -> Error e
         | Ok generated -> go (generated :: acc) rest)
  in
  go [] definitions

let export_client_param_schemas ~write_json_schema definitions out_dir =
  let rec go acc = function
    | [] -> ok (List.rev acc)
    | d :: rest ->
        let params = str_field_or d "params" "" in
        (match write_json_schema out_dir params params with
         | Error e -> Error e
         | Ok generated -> go (generated :: acc) rest)
  in
  go [] definitions

let export_server_response_schemas ~write_json_schema definitions
    out_dir =
  let rec go acc = function
    | [] -> ok (List.rev acc)
    | d :: rest ->
        let name = str_field_or d "variant" "" ^ "Response" in
        (match
           write_json_schema out_dir name
             (str_field_or d "response" "")
         with
         | Error e -> Error e
         | Ok generated -> go (generated :: acc) rest)
  in
  go [] definitions

let export_server_param_schemas ~write_json_schema definitions out_dir =
  let rec go acc = function
    | [] -> ok (List.rev acc)
    | d :: rest ->
        let name = str_field_or d "variant" "" ^ "Params" in
        (match
           write_json_schema out_dir name (str_field_or d "params" "")
         with
         | Error e -> Error e
         | Ok generated -> go (generated :: acc) rest)
  in
  go [] definitions

let export_server_notification_schemas ~write_json_schema payloads
    out_dir =
  let rec go acc = function
    | [] -> ok (List.rev acc)
    | payload :: rest -> (
        match write_json_schema out_dir payload payload with
        | Error e -> Error e
        | Ok generated -> go (generated :: acc) rest)
  in
  go [] payloads

(* ClientNotification export: only payloads with a schema are
   pushed (the macro's optional arm). *)
let export_client_notification_schemas ~write_json_schema definitions
    out_dir =
  let rec go acc = function
    | [] -> ok (List.rev acc)
    | d :: rest -> (
        match str_field d "payload" with
        | None -> go acc rest
        | Some payload -> (
            match write_json_schema out_dir payload payload with
            | Error e -> Error e
            | Ok generated -> go (generated :: acc) rest))
  in
  go [] definitions

(* ClientRequest::response_from_result: deserialize result as the
   variant's response type. *)
let response_from_result ~deserialize request result =
  let variant = str_field_or request "variant" "" in
  match deserialize variant result with
  | Error e -> Error e
  | Ok response ->
      ok
        (vobj
           [ ("variant", vs variant);
             ( "request_id",
               match field request "request_id" with
               | Some id -> id
               | None -> vnull );
             ("response", response) ])

(* ServerRequestPayload::request_with_id / to_params *)
let request_with_id payload request_id =
  vobj
    [ ("variant", vs (str_field_or payload "variant" ""));
      ("request_id", request_id);
      ( "params",
        match field payload "params" with
        | Some p -> p
        | None -> vnull ) ]

let to_params payload =
  ok
    (match field payload "params" with
     | Some p -> p
     | None -> vnull)

(* v2/config.rs ForcedChatgptWorkspaceIds::into_vec *)
let into_vec value =
  match str_field_or value "type" "" with
  | "single" -> [ str_field_or value "value" "" ]
  | "multiple" -> str_list_field value "values"
  | _ -> (
      match value with
      | J.String s -> [ s ]
      | J.Array xs ->
          List.filter_map
            (function J.String s -> Some s | _ -> None)
            xs
      | _ -> [])

(* v2/item.rs web_search_action_from_core: variant-for-variant. *)
let web_search_action_from_core value =
  match str_field_or value "type" "" with
  | "search" ->
      vobj
        [ ("type", vs "search");
          ("query", vstr_opt (str_field value "query"));
          ("queries", vl (list_field value "queries")) ]
  | "open_page" ->
      vobj
        [ ("type", vs "open_page");
          ("url", vstr_opt (str_field value "url")) ]
  | "find_in_page" ->
      vobj
        [ ("type", vs "find_in_page");
          ("url", vstr_opt (str_field value "url"));
          ("pattern", vstr_opt (str_field value "pattern")) ]
  | _ -> vobj [ ("type", vs "other") ]

(* v2/item.rs CommandExecutionRequestApprovalParams::
   strip_experimental_fields *)
let strip_experimental_fields params =
  set_field params "additional_permissions" vnull

(* v2/permissions.rs permission_profile_template /
   permission_profile_for_cwd / SandboxPolicy::try_to_core *)
let permission_profile_template ~permission_profile policy =
  permission_profile policy None

let permission_profile_for_cwd ~permission_profile policy cwd =
  permission_profile policy (Some cwd)

let try_to_core policy =
  match str_field_or policy "type" "" with
  | "danger_full_access" ->
      ok (vobj [ ("type", vs "danger_full_access") ])
  | "read_only" ->
      ok
        (vobj
           [ ("type", vs "read_only");
             ( "network_access",
               vb (bool_field_or policy "network_access" false) ) ])
  | "external_sandbox" ->
      ok
        (vobj
           [ ("type", vs "external_sandbox");
             ( "network_access",
               vs
                 (match str_field_or policy "network_access" "" with
                  | "enabled" -> "enabled"
                  | _ -> "restricted") ) ])
  | "workspace_write" ->
      let roots = str_list_field policy "writable_roots" in
      (match
         List.find_opt (fun root -> not (is_absolute_path root)) roots
       with
       | Some root ->
           Error
             (Printf.sprintf "writable root is not absolute: %s" root)
       | None ->
           ok
             (vobj
                [ ("type", vs "workspace_write");
                  ("writable_roots", vl (List.map vs roots));
                  ( "network_access",
                    vb (bool_field_or policy "network_access" false) );
                  ( "exclude_tmpdir_env_var",
                    vb
                      (bool_field_or policy "exclude_tmpdir_env_var"
                         false) );
                  ( "exclude_slash_tmp",
                    vb (bool_field_or policy "exclude_slash_tmp" false) )
                ]))
  | other -> Error (Printf.sprintf "unknown sandbox policy: %s" other)

(* v2/realtime.rs ThreadRealtimeItem::from_persisted:
   content variant-for-variant; RealtimeSessionClosed drops the
   extra persisted fields (..). *)
let from_persisted item =
  let content =
    match opt_field item "content" with Some c -> c | None -> vobj []
  in
  let copy_fields keys =
    List.map
      (fun key ->
        ( key,
          match field content key with
          | Some v -> v
          | None -> vnull ))
      keys
  in
  let content' =
    match str_field_or content "type" "" with
    | "realtime_session_started" ->
        vobj [ ("type", vs "realtime_session_started") ]
    | "transcript_segment" ->
        vobj
          ([ ("type", vs "transcript_segment") ]
          @ copy_fields [ "role"; "text" ])
    | "frame" ->
        let channels =
          match opt_field content "channels" with
          | Some c -> c
          | None -> vobj []
        in
        let transcript =
          match opt_field channels "voice_transcript" with
          | Some t -> t
          | None -> vobj []
        in
        vobj
          [ ("type", vs "frame");
            ( "channels",
              vobj
                [ ( "voice_transcript",
                    vobj
                      [ ("role", vstr_opt (str_field transcript "role"));
                        ("text", vstr_opt (str_field transcript "text"))
                      ] ) ] ) ]
    | "bem_item_promoted" ->
        vobj
          ([ ("type", vs "bem_item_promoted") ]
          @ copy_fields [ "turn_id"; "item_id"; "presentation" ])
    | "realtime_session_closed" ->
        vobj
          ([ ("type", vs "realtime_session_closed") ]
          @ copy_fields [ "outcome" ])
    | "turn_input_accepted" ->
        vobj
          ([ ("type", vs "turn_input_accepted") ]
          @ copy_fields
              [ "handoff_id";
                "turn_id";
                "mode";
                "source_event_ids";
                "input_item_id";
                "input" ])
    | "session_input_saved" ->
        vobj
          ([ ("type", vs "session_input_saved") ]
          @ copy_fields
              [ "reason"; "source_event_ids"; "input_item_id"; "input" ])
    | other -> vobj [ ("type", vs other) ]
  in
  vobj
    [ ("id", vstr_opt (str_field item "id"));
      ("realtime_session_id", vstr_opt (str_field item "realtime_session_id"));
      ("observed_at_ms", vint_opt (int_field item "observed_at_ms"));
      ("content", content') ]

(* v2/turn.rs UserInput::text_char_count *)
let text_char_count input =
  match str_field_or input "type" "" with
  | "text" -> char_count (str_field_or input "text" "")
  | _ -> 0

(* schema_fixtures.rs generate_typescript_schema_fixture_subtree_
   for_tests: collect the fixed root set in upstream order,
   filter experimental, generate index, trim trailing line
   whitespace.  Collection is the caller's visitor. *)
let generate_typescript_schema_fixture_subtree_for_tests
    ~collect_file ~visit_client_responses ~visit_server_responses
    ~filter_experimental ~generate_index ~trim_trailing =
  let files = ref [] in
  let seen = ref [] in
  let collect name =
    match collect_file name !seen with
    | Error e -> Error e
    | Ok (new_files, new_seen) ->
        files := !files @ new_files;
        seen := new_seen;
        ok ()
  in
  let steps =
    [ (fun () -> collect "StartupGatewayOAuthChangedNotification");
      (fun () -> collect "ClientRequest");
      (fun () -> visit_client_responses files seen);
      (fun () -> collect "ClientNotification");
      (fun () -> collect "ModelProviderError");
      (fun () -> collect "ServerRequest");
      (fun () -> visit_server_responses files seen);
      (fun () -> collect "ServerNotification");
      (fun () -> collect "ServerNotificationEnvelope") ]
  in
  let rec go = function
    | [] -> ok ()
    | step :: rest -> (
        match step () with Error e -> Error e | Ok () -> go rest)
  in
  match go steps with
  | Error e -> Error e
  | Ok () -> (
      match filter_experimental !files with
      | Error e -> Error e
      | Ok filtered ->
          let with_index = generate_index filtered in
          ok
            (List.map
               (fun (path, content) -> (path, trim_trailing content))
               with_index))

(* schema_fixtures.rs write_schema_fixtures =
   write_schema_fixtures_with_options(default options) *)
let write_schema_fixtures ~write_with_options schema_root prettier =
  write_with_options schema_root prettier "default"

(* utils/absolute-path AbsolutePathBuf::into_path_buf /
   to_string_lossy / test_support::test_path_buf *)
let into_path_buf path = path
let to_string_lossy path = J.utf8_lossy path

let test_path_buf ~is_windows unix_path =
  if is_windows then
    let segments =
      split_on_char '/' unix_path
      |> List.filter (fun segment -> segment <> "")
    in
    "C:\\" ^ String.concat "\\" segments
  else unix_path

(* utils/path-uri LegacyAppPathString::from_abs_paths /
   to_inferred_abs_path; PathUri::to_url; Platform::from_platform_os *)
let from_abs_paths ~from_abs_path paths = List.map from_abs_path paths

let to_inferred_abs_path ~try_from_abs_path value =
  match try_from_abs_path value with Ok path -> Some path | Error _ -> None

let to_url uri = uri

let from_platform_os = function
  | Some "linux" -> "linux"
  | Some "macos" -> "macos"
  | Some "windows" -> "windows"
  | Some _ | None -> "unknown"

(* utils/model-facing-id ModelFacingIdGenerator::starting_at /
   fetch_next.  Seed derivation is blake3(seed_le || salt) first
   8 bytes LE upstream; the hash enters as a callback so the
   exact digest is the caller's (ococ blake3 shape).  Pool
   growth: GROUP_SIZE pools, final pool ends at u64::MAX. *)
let group_size = 1000

let starting_at ~derive_seed seed salt next_ordinal =
  if salt = "" then
    invalid_arg "a model ID salt must be nonempty";
  vobj
    [ ("version", vi 1);
      ("seed", vi (derive_seed seed salt));
      ("salt", vs salt);
      ("next_ordinal", vi next_ordinal) ]

let fetch_next ~permute generator =
  let ordinal = int_field_or generator "next_ordinal" 0 in
  let rec pool start last =
    if ordinal > last then
      let start = last + 1 in
      let last =
        if start > max_int / group_size then max_int
        else (start * group_size) - 1
      in
      pool start last
    else (start, last)
  in
  let pool_range = pool 0 (group_size - 1) in
  let id =
    permute (int_field_or generator "seed" 0) pool_range ordinal
  in
  let next = ordinal + 1 in
  let generator = set_field generator "next_ordinal" (vi next) in
  ( generator,
    vobj
      [ ("salt", vstr_opt (str_field generator "salt"));
        ("ordinal", vi ordinal);
        ("value", vi id) ] )
