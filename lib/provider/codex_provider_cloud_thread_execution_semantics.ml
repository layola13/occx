(* Completeness deepening round 22 (2026-12-25): cloud thread
   execution本体, semantic 1:1 at baseline 52baeae.  Round 11
   transcribed cloud-client as decision ladders over supplied
   state with injected outcomes; this module executes the
   client operations over the transport本体 in
   Codex_provider_cloud_transport_execution_semantics (included
   below): model catalog REST read (query order, 10s bound,
   1MiB cap), saved environments (both scopes, pagination
   cursor cycle, ready filter, dedupe), environment file
   preview (id gate, bounded bytes, too-large split), resume,
   read_thread / read_thread_name (id filter), set_thread_name,
   upload_feedback_with_history (consent constants, 32-hex
   Sentry id), archive / unarchive, activate (UpdateConfig
   exclude_turns, archived classification from ProtocolError
   details, settings required-field ladder), discover_thread
   (5/7 as absent, archived/discoverable ladder, unread),
   list_threads (sort/section/direction codes, section
   revalidation, read-state revision ladder),
   move_thread_to_section, fork_thread (deferred_executor
   flag, forked-from/ephemeral/listing-scope/id validation),
   prewarm (saved/project/default managed environment,
   deferred flag, empty ThreadTurns prefix at tag 31),
   list_turns / list_items (order/access codes, page decode,
   turn filter), add_user_message (full validation ladder,
   skill-file additional context, attachment size cap,
   admission outcome decode), interrupt_turn, attach (setup
   retry only, transcript vs notification vs server-request
   events, first error terminates) and realtime voice attach
   (account pin, ws/wss scheme, subprotocol, Date clock,
   initialize exchange, exchange/recv ladders).  Credential
   values never appear in results, errors or logs.  Copy
   complete first; literals and error wording verbatim. *)

include Codex_provider_cloud_transport_execution_semantics

(* ---------- REST catalog / environments / file ---------- *)

let query_string pairs =
  String.concat "&"
    (List.map (fun (name, value) -> name ^ "=" ^ value) pairs)

let list_models client ~cursor ~limit ~include_hidden =
  let pairs =
    (match cursor with
     | Some cursor -> [ ("cursor", cursor) ]
     | None -> [])
    @ (match limit with
       | Some limit -> [ ("limit", string_of_int limit) ]
       | None -> [])
    @ (match include_hidden with
       | Some hidden ->
           [ ("includeHidden", if hidden then "true" else "false") ]
       | None -> [])
  in
  let url =
    model_catalog_url client
    ^ (match pairs with [] -> "" | _ -> "?" ^ query_string pairs)
  in
  let send () =
    client.rest_send
      {
        T.meth = "GET";
        url;
        headers = client.credentials.headers;
        body = None;
      }
  in
  match E.with_timeout model_catalog_timeout_seconds send with
  | None -> Error Model_catalog_unavailable
  | Some (Error _) -> Error Model_catalog_unavailable
  | Some (Ok (Error _)) -> Error Model_catalog_unavailable
  | Some (Ok (Ok response)) ->
      if not (E.is_success_status response.T.status) then
        Error Model_catalog_unavailable
      else if String.length response.T.body > max_model_catalog_bytes
      then Error Model_catalog_too_large
      else Ok response.T.body

type saved_environment = {
  environment_id : string;
  environment_name : string;
  workspace_shared : bool;
}

let list_saved_environment_scope client scope =
  let rec page cursor seen_cursors acc =
    let pairs =
      [ ("scope", scope); ("limit", "100"); ("omitDraft", "true") ]
      @ (match cursor with
         | Some cursor -> [ ("cursor", cursor) ]
         | None -> [])
    in
    let url =
      client.endpoint.origin ^ "/v2/environment-configs?"
      ^ query_string pairs
    in
    match
      client.rest_send
        {
          T.meth = "GET";
          url;
          headers =
            client.credentials.headers
            @ [ ("x-openai-product-sku", "codex") ];
          body = None;
        }
    with
    | Error _ -> Error Environment_catalog_unavailable
    | Ok response ->
        if not (E.is_success_status response.T.status) then
          Error Environment_catalog_unavailable
        else if String.length response.T.body > max_page_bytes then
          Error Environment_catalog_unavailable
        else
          (match J.of_string response.T.body with
           | Error _ -> Error Environment_catalog_unavailable
           | Ok value -> (
               match J.get_list "data" value with
               | None -> Error Environment_catalog_unavailable
               | Some entries ->
                   let kept =
                     List.filter_map
                       (fun entry ->
                         let id = J.get_string "id" entry in
                         let name = J.get_string "name" entry in
                         let status = J.get_string "status" entry in
                         let revision =
                           J.get_int64 "versionRevision" entry
                         in
                         let latest =
                           J.get_string "latestReadyVersionId" entry
                         in
                         match (id, name, status, revision, latest) with
                         | Some id, Some name, Some status,
                           Some revision, Some _
                           when revision > 1L
                                && (status = "ready" || status = "pending"
                                   || status = "failed")
                                && id <> ""
                                && id <> default_environment_config_id
                                && E.trim_ascii name <> "" ->
                             Some
                               {
                                 environment_id = id;
                                 environment_name = name;
                                 workspace_shared = scope = "workspace";
                               }
                         | _ -> None)
                       entries
                   in
                   (match J.get_string "nextCursor" value with
                    | None -> Ok (acc @ kept)
                    | Some next_cursor ->
                        if List.mem next_cursor seen_cursors then
                          Error Environment_catalog_unavailable
                        else
                          page (Some next_cursor)
                            (next_cursor :: seen_cursors)
                            (acc @ kept))))
  in
  page None [] []

let list_saved_environments client =
  let run () =
    match list_saved_environment_scope client "user" with
    | Error error -> Error error
    | Ok user -> (
        match list_saved_environment_scope client "workspace" with
        | Error error -> Error error
        | Ok workspace ->
            let seen = ref [] in
            Ok
              (List.filter
                 (fun environment ->
                   if List.mem environment.environment_id !seen then
                     false
                   else begin
                     seen := environment.environment_id :: !seen;
                     true
                   end)
                 (user @ workspace)))
  in
  match E.with_timeout catalog_timeout_seconds run with
  | None -> Error Environment_catalog_unavailable
  | Some (Error _) -> Error Environment_catalog_unavailable
  | Some (Ok result) -> result

let read_environment_file client ~environment_id ~root ~path ~max_bytes =
  if environment_id = "" || environment_id = "." || environment_id = ".."
  then Error File_preview_unavailable
  else
    let url =
      client.endpoint.origin ^ "/v1/environments/" ^ environment_id
      ^ "/file?"
      ^ query_string [ ("root", root); ("path", path) ]
    in
    let send () =
      client.rest_send
        {
          T.meth = "GET";
          url;
          headers =
            client.credentials.headers
            @ [ ("x-openai-product-sku", "codex") ];
          body = None;
        }
    in
    match E.with_timeout environment_file_timeout_seconds send with
    | None -> Error File_preview_unavailable
    | Some (Error _) -> Error File_preview_unavailable
    | Some (Ok (Error _)) -> Error File_preview_unavailable
    | Some (Ok (Ok response)) ->
        if response.T.status <> 200 then Error File_preview_unavailable
        else if String.length response.T.body > max_bytes then
          Error File_preview_too_large
        else Ok response.T.body

(* ---------- thread reads / mutations ---------- *)

type resume_request = {
  resume_thread_id : string;
  wait : bool;
  shared_access : bool;
}

let resume client request =
  let payload =
    pb_string_field 1 request.resume_thread_id
    ^ pb_bool_field 2 request.wait
    ^ pb_bool_field 3 request.shared_access
  in
  (* Resume is never retried: admission may already have happened. *)
  match
    channel_unary client ~path:(rpc_path "Resume")
      ~request_payload:payload ~require_trailers:false
  with
  | Ok _ -> Ok ()
  | Error error -> Error error

type thread_snapshot = {
  snapshot_id : string;
  snapshot_session_id : string;
  snapshot_model_provider : string;
  snapshot_name : string option;
  snapshot_forked_from_id : string option;
  snapshot_ephemeral : bool option;
  snapshot_listing_scope : int option;
  snapshot_section_id : string option;
  raw_protobuf : string;
}

let decode_thread_snapshot payload =
  match pb_decode payload with
  | None -> Error Invalid_response
  | Some fields ->
      let section_id =
        match pb_get_len fields 25 with
        | None -> None
        | Some section -> pb_get_string (pb_fields section) 1
      in
      (match pb_get_string fields 14 with
       | None -> Error Invalid_response
       | Some id ->
           Ok
             {
               snapshot_id = id;
               snapshot_session_id =
                 (match pb_get_string fields 27 with
                  | Some value -> value
                  | None -> "");
               snapshot_model_provider =
                 (match pb_get_string fields 16 with
                  | Some value -> value
                  | None -> "");
               snapshot_name = pb_get_string fields 17;
               snapshot_forked_from_id = pb_get_string fields 11;
               snapshot_ephemeral = pb_get_bool fields 9;
               snapshot_listing_scope = pb_get_int fields 33;
               snapshot_section_id = section_id;
               raw_protobuf = payload;
             })

let decode_thread_response payload thread_id =
  match pb_decode payload with
  | None -> Error Invalid_response
  | Some fields -> (
      match pb_get_len fields 1 with
      | None -> Error Invalid_response
      | Some thread -> (
          match decode_thread_snapshot thread with
          | Error error -> Error error
          | Ok snapshot ->
              if snapshot.snapshot_id <> thread_id then
                Error Invalid_response
              else Ok snapshot))

let read_thread_payload client thread_id =
  read_unary client ~path:(rpc_path "ReadThread")
    ~request_payload:(thread_id_request thread_id)

let read_thread client thread_id =
  match read_thread_payload client thread_id with
  | Error error -> Error error
  | Ok payload -> decode_thread_response payload thread_id

let read_thread_name client thread_id =
  match read_thread_payload client thread_id with
  | Error error -> Error error
  | Ok payload -> (
      match pb_decode payload with
      | None -> Error Invalid_response
      | Some fields -> (
          match pb_get_len fields 1 with
          | None -> Error Invalid_response
          | Some thread ->
              let thread_fields = pb_fields thread in
              if pb_get_string thread_fields 14 <> Some thread_id then
                Error Invalid_response
              else Ok (pb_get_string thread_fields 17)))

let set_thread_name client ~thread_id ~name =
  if trim_is_empty thread_id || trim_is_empty name then
    Error Invalid_request
  else
    match
      mutate client ~path:(rpc_path "SetThreadName")
        ~request_payload:
          (pb_string_field 1 thread_id ^ pb_string_field 2 name)
    with
    | Error error -> Error error
    | Ok payload -> (
        match empty_response_ok payload with
        | Ok () -> Ok ()
        | Error error -> Error (Outcome_unknown error))

let upload_feedback_with_history client ~thread_id ~classification
    ~reason =
  if trim_is_empty thread_id then Error Invalid_request
  else
    let payload =
      pb_string_field 1 thread_id
      ^ pb_string_field 2 classification
      ^ pb_opt_string_field 3 reason
      ^ pb_bool_field 4 true
      ^ pb_string_field 5 "v1"
    in
    match
      mutate client ~path:(rpc_path "UploadFeedback")
        ~request_payload:payload
    with
    | Error error -> Error error
    | Ok payload -> (
        match pb_decode payload with
        | None -> Error (Outcome_unknown Invalid_response)
        | Some fields -> (
            match pb_get_string fields 1 with
            | Some id
              when String.length id = 32 && all_hex id ->
                Ok id
            | _ -> Error (Outcome_unknown Invalid_response)))

let archive_thread client thread_id =
  if trim_is_empty thread_id then Error Invalid_request
  else
    match
      mutate client ~path:(rpc_path "ArchiveThread")
        ~request_payload:(thread_id_request thread_id)
    with
    | Error error -> Error error
    | Ok payload -> (
        match empty_response_ok payload with
        | Ok () -> Ok ()
        | Error error -> Error (Outcome_unknown error))

let unarchive_thread client thread_id =
  if trim_is_empty thread_id then Error Invalid_request
  else
    match
      mutate client ~path:(rpc_path "UnarchiveThread")
        ~request_payload:(thread_id_request thread_id)
    with
    | Error error -> Error error
    | Ok payload -> (
        match decode_thread_response payload thread_id with
        | Ok snapshot -> Ok snapshot
        | Error error -> Error (Outcome_unknown error))

(* ProtocolError details: prost_types::Value struct with
   errorType / threadId string fields. *)
let classify_archive_error error thread_id =
  match error with
  | Outcome_unknown (Rpc status) -> (
      match pb_decode status.details with
      | None -> error
      | Some fields -> (
          match pb_get_len fields 2 with
          | None -> error
          | Some value -> (
              (* Value { struct_value: 5 { fields: 1 { key, value } } } *)
              match pb_get_len (pb_fields value) 5 with
              | None -> error
              | Some struct_value ->
                  let entries =
                    pb_get_all_len (pb_fields struct_value) 1
                  in
                  let string_field key =
                    List.find_map
                      (fun entry ->
                        let entry_fields = pb_fields entry in
                        if pb_get_string entry_fields 1 = Some key then
                          match pb_get_len entry_fields 2 with
                          | Some value ->
                              pb_get_string (pb_fields value) 3
                          | None -> None
                        else None)
                      entries
                  in
                  if
                    string_field "errorType" = Some "thread_archived"
                    && string_field "threadId" = Some thread_id
                  then Thread_archived thread_id
                  else error)))
  | _ -> error

type thread_activation = {
  activation_thread : thread_snapshot;
  activation_model : string;
  activation_model_provider : string;
  activation_cwd : string;
  activation_service_tier : string option;
  activation_instruction_sources : string list;
  activation_runtime_workspace_roots : string list;
  activation_approval_policy : string;
  activation_approvals_reviewer : int;
  activation_sandbox : string;
  activation_collaboration_mode : int option;
  activation_reasoning_effort : string option;
}

let required_nonempty fields field =
  match pb_get_string fields field with
  | Some value when value <> "" -> Ok value
  | _ -> Error Invalid_response

let activation_from_settings payload =
  match pb_decode payload with
  | None -> Error Invalid_response
  | Some fields -> (
      match pb_get_len fields 17 with
      | None -> Error Invalid_response
      | Some thread -> (
          match decode_thread_snapshot thread with
          | Error error -> Error error
          | Ok snapshot ->
              if
                snapshot.snapshot_session_id = ""
                || snapshot.snapshot_model_provider = ""
              then Error Invalid_response
              else
                (match
                   ( required_nonempty fields 10,
                     required_nonempty fields 11,
                     required_nonempty fields 5,
                     pb_get_len fields 2,
                     pb_get_int fields 3,
                     pb_get_len fields 15 )
                 with
                 | Ok model, Ok model_provider, Ok cwd,
                   Some approval, Some reviewer, Some sandbox ->
                     let approval_policy =
                       let approval_fields = pb_fields approval in
                       match pb_get_int approval_fields 1 with
                       | Some simple -> string_of_int simple
                       | None -> "granular"
                     in
                     let sandbox_kind =
                       let sandbox_fields = pb_fields sandbox in
                       match
                         List.find_opt
                           (fun field ->
                             pb_field_number field >= 1
                             && pb_field_number field <= 4)
                           sandbox_fields
                       with
                       | Some field ->
                           string_of_int (pb_field_number field)
                       | None -> ""
                     in
                     let service_tier =
                       match pb_get_len fields 16 with
                       | None -> None
                       | Some nullable ->
                           pb_get_string (pb_fields nullable) 1
                     in
                     let string_list field =
                       match pb_get_len fields field with
                       | None -> []
                       | Some list -> pb_parse_string_list list
                     in
                     let collaboration_mode =
                       match pb_get_len fields 4 with
                       | None -> None
                       | Some mode ->
                           pb_get_int (pb_fields mode) 1
                     in
                     Ok
                       {
                         activation_thread = snapshot;
                         activation_model = model;
                         activation_model_provider = model_provider;
                         activation_cwd = cwd;
                         activation_service_tier = service_tier;
                         activation_instruction_sources =
                           string_list 8;
                         activation_runtime_workspace_roots =
                           string_list 14;
                         activation_approval_policy = approval_policy;
                         activation_approvals_reviewer = reviewer;
                         activation_sandbox = sandbox_kind;
                         activation_collaboration_mode =
                           collaboration_mode;
                         activation_reasoning_effort =
                           pb_get_string fields 13;
                       }
                 | _ -> Error Invalid_response)))

let activate client thread_id =
  if trim_is_empty thread_id then Error Invalid_request
  else
    let payload =
      pb_opt_bool_field 7 (Some true)
      ^ pb_opt_string_field 18 (Some thread_id)
    in
    match
      mutate client ~path:(rpc_path "UpdateConfig")
        ~request_payload:payload
    with
    | Error error -> Error (classify_archive_error error thread_id)
    | Ok payload -> (
        match activation_from_settings payload with
        | Error error -> Error (Outcome_unknown error)
        | Ok activation ->
            if activation.activation_thread.snapshot_id <> thread_id
            then Error (Outcome_unknown Invalid_response)
            else Ok activation)

let discover_thread client thread_id =
  match read_thread_payload client thread_id with
  | Error (Rpc status) when status.code = 5 || status.code = 7 ->
      Ok None
  | Error error -> Error error
  | Ok payload -> (
      match pb_decode payload with
      | None -> Error Invalid_response
      | Some fields ->
          let archived = pb_get_bool fields 3 in
          let discoverable = pb_get_bool fields 4 in
          (match (archived, discoverable) with
           | Some false, Some true -> (
               let unread =
                 match pb_get_len fields 2 with
                 | None -> false
                 | Some read_state ->
                     pb_get_len (pb_fields read_state) 1 <> None
               in
               match decode_thread_response payload thread_id with
               | Ok snapshot -> Ok (Some (snapshot, unread))
               | Error error -> Error error)
           | Some true, _ | _, Some false -> Ok None
           | _ -> Error Invalid_response))

type thread_sort_key =
  | Sort_created_at
  | Sort_updated_at
  | Sort_recency_at
  | Sort_section_position of string

type thread_list_query = {
  list_cursor : string option;
  list_limit : int option;
  sort_key : thread_sort_key;
  sort_ascending : bool;
  list_archived : bool;
  originators : string list;
}

type thread_read_state = {
  first_unread : [ `Thread_start | `Turn of string ] option;
  revision : string;
}

type thread_page = {
  page_data : thread_snapshot list;
  page_read_states : (string * thread_read_state) list option;
  next_cursor : string option;
  backwards_cursor : string option;
}

let list_threads client query =
  let sort_key, section_id =
    match query.sort_key with
    | Sort_created_at -> (1, None)
    | Sort_updated_at -> (2, None)
    | Sort_recency_at -> (3, None)
    | Sort_section_position id -> (4, Some id)
  in
  let payload =
    pb_opt_string_field 1 query.list_cursor
    ^ pb_opt_varint_field 2
        (Option.map Int64.of_int query.list_limit)
    ^ pb_opt_varint_field 3 (Some (Int64.of_int sort_key))
    ^ pb_opt_varint_field 4
        (Some (if query.sort_ascending then 1L else 2L))
    ^ pb_opt_bool_field 5 (Some query.list_archived)
    ^ pb_len_field 6 (pb_string_list query.originators)
    ^ (match section_id with
       | None -> ""
       | Some id -> pb_len_field 9 (pb_string_field 1 id))
  in
  match
    read_unary client ~path:(rpc_path "ListThreads")
      ~request_payload:payload
  with
  | Error error -> Error error
  | Ok payload -> (
      match pb_decode payload with
      | None -> Error Invalid_response
      | Some fields -> (
          match pb_get_len fields 1 with
          | None -> Error Invalid_response
          | Some data ->
              let rows = pb_get_all_len (pb_fields data) 1 in
              let snapshots =
                List.fold_left
                  (fun acc row ->
                    match acc with
                    | Error error -> Error error
                    | Ok snapshots -> (
                        match decode_thread_snapshot row with
                        | Error error -> Error error
                        | Ok snapshot ->
                            if
                              section_id <> None
                              && snapshot.snapshot_section_id
                                 <> section_id
                            then Error Invalid_response
                            else Ok (snapshots @ [ snapshot ])))
                  (Ok []) rows
              in
              (match snapshots with
               | Error error -> Error error
               | Ok snapshots ->
                   let read_states =
                     match pb_get_len fields 4 with
                     | None -> Ok None
                     | Some map ->
                         let entries =
                           pb_get_all_len (pb_fields map) 1
                         in
                         (match
                            List.fold_left
                              (fun acc entry ->
                             match acc with
                             | Error error -> Error error
                             | Ok states -> (
                                 let entry_fields = pb_fields entry in
                                 match
                                   ( pb_get_string entry_fields 1,
                                     pb_get_len entry_fields 2 )
                                 with
                                 | Some thread_id, Some state -> (
                                     let state_fields =
                                       pb_fields state
                                     in
                                     match
                                       pb_get_string state_fields 2
                                     with
                                     | Some revision
                                       when revision <> "" ->
                                         let first_unread =
                                           match
                                             pb_get_len state_fields 1
                                           with
                                           | None -> Ok None
                                           | Some position -> (
                                               let position_fields =
                                                 pb_fields position
                                               in
                                               if
                                                 pb_get_len
                                                   position_fields 1
                                                 <> None
                                               then Ok (Some `Thread_start)
                                               else
                                                 match
                                                   pb_get_len
                                                     position_fields 2
                                                 with
                                                 | Some turn -> (
                                                     match
                                                       pb_get_string
                                                         (pb_fields turn)
                                                         1
                                                     with
                                                     | Some turn_id
                                                       when turn_id
                                                            <> "" ->
                                                         Ok
                                                           (Some
                                                              (`Turn
                                                                 turn_id))
                                                     | _ ->
                                                         Error
                                                           Invalid_response)
                                                 | None ->
                                                     Error
                                                       Invalid_response)
                                         in
                                         (match first_unread with
                                          | Error error -> Error error
                                          | Ok first_unread ->
                                              Ok
                                                (states
                                                @ [
                                                    ( thread_id,
                                                      {
                                                        first_unread;
                                                        revision;
                                                      } );
                                                  ]))
                                     | _ -> Error Invalid_response)
                                 | _ -> Error Invalid_response))
                              (Ok []) entries
                          with
                          | Ok states -> Ok (Some states)
                          | Error error -> Error error)
                   in
                   (match read_states with
                    | Error error -> Error error
                    | Ok read_states ->
                        Ok
                          {
                            page_data = snapshots;
                            page_read_states = read_states;
                            next_cursor = pb_get_string fields 2;
                            backwards_cursor =
                              pb_get_string fields 3;
                          }))))

let move_thread_to_section client ~thread_id ~section_id
    ~before_thread_id =
  if trim_is_empty thread_id then Error Invalid_request
  else
    let payload =
      pb_string_field 1 thread_id
      ^ pb_opt_string_field 2 section_id
      ^ pb_opt_string_field 3 before_thread_id
    in
    match
      mutate client ~path:(rpc_path "MoveThreadToSection")
        ~request_payload:payload
    with
    | Error error -> Error error
    | Ok payload -> (
        match empty_response_ok payload with
        | Ok () -> Ok ()
        | Error error -> Error (Outcome_unknown error))

let fork_thread client ~thread_id ~last_turn_id =
  if
    trim_is_empty thread_id
    || (match last_turn_id with
        | Some id -> trim_is_empty id
        | None -> false)
  then Error Invalid_request
  else
    let features =
      pb_len_field 1
        (pb_string_field 1 "deferred_executor" ^ pb_bool_field 2 true)
    in
    let config = pb_len_field 21 features in
    let payload =
      pb_string_field 1 thread_id
      ^ pb_opt_string_field 2 last_turn_id
      ^ pb_len_field 6 config
    in
    match
      mutate client ~path:(rpc_path "Fork") ~request_payload:payload
    with
    | Error error -> Error (classify_archive_error error thread_id)
    | Ok payload -> (
        match pb_decode payload with
        | None -> Error (Outcome_unknown Invalid_response)
        | Some fields -> (
            match pb_get_len fields 2 with
            | None -> Error (Outcome_unknown Invalid_response)
            | Some thread -> (
                match decode_thread_snapshot thread with
                | Error error -> Error (Outcome_unknown error)
                | Ok snapshot ->
                    if
                      snapshot.snapshot_forked_from_id
                      = Some thread_id
                      && snapshot.snapshot_ephemeral <> Some true
                      && (snapshot.snapshot_listing_scope = None
                         || snapshot.snapshot_listing_scope = Some 1)
                      && not (trim_is_empty snapshot.snapshot_id)
                      && snapshot.snapshot_id <> thread_id
                    then Ok snapshot.snapshot_id
                    else Error (Outcome_unknown Invalid_response))))

(* ---------- prewarm ---------- *)

type project_environment = {
  project_name : string;
  origin_urls : string list;
  project_cwd : string option;
}

type environment_selection =
  | Saved_environment of string
  | Project_environment of project_environment

let prewarm_thread_with_service_name client ~model ~model_provider
    ~environment ~service_name ~effort =
  let deferred_environment =
    match environment with Some _ -> Some true | None -> None
  in
  let managed =
    match environment with
    | Some (Saved_environment id) -> pb_opt_string_field 1 (Some id)
    | Some (Project_environment project) ->
        let repositories =
          pb_len_field 1
            (String.concat ""
               (List.map
                  (fun origin_url ->
                    pb_len_field 1
                      (pb_opt_string_field 1 (Some origin_url)))
                  project.origin_urls))
        in
        let overrides =
          pb_len_field 1 repositories
          ^ pb_opt_string_field 2 (Some project.project_name)
        in
        pb_opt_string_field 1 (Some default_environment_config_id)
        ^ pb_opt_string_field 2 project.project_cwd
        ^ pb_len_field 3 overrides
    | None -> ""
  in
  let environments =
    pb_len_field 1 (pb_len_field 1 managed)
  in
  let payload =
    (match effort with
     | None -> ""
     | Some effort ->
         pb_len_field 5 (pb_opt_string_field 10 (Some effort)))
    ^ pb_len_field 10 environments
    ^ pb_opt_string_field 15 model
    ^ pb_opt_string_field 16 model_provider
    ^ pb_opt_string_field 24 service_name
    ^ pb_len_field 28 (pb_opt_string_field 1 (Some "codex"))
    ^ pb_opt_bool_field 29 deferred_environment
  in
  match
    mutation_response client ~path:(rpc_path "Prewarm")
      ~request_payload:payload
  with
  | Error error -> Error error
  | Ok payload -> (
      match pb_decode payload with
      | None -> Error Invalid_response
      | Some fields -> (
          match pb_get_len fields 17 with
          | None -> Error Invalid_response
          | Some thread ->
              (* Prefix the empty ThreadTurns message at tag 31,
                 preserving the original wire bytes. *)
              let thread = pb_len_field 31 "" ^ thread in
              let settings =
                String.concat ""
                  (List.filter_map
                     (fun field ->
                       match
                         List.find_opt
                           (fun candidate ->
                             pb_field_number candidate = field)
                           fields
                       with
                       | Some (Pb_len (_, value)) ->
                           Some (pb_len_field field value)
                       | Some (Pb_varint (_, value)) ->
                           Some (pb_varint_field field value)
                       | _ -> None)
                     [ 1; 2; 3; 5; 10; 11; 13; 14; 15; 16 ])
                ^ pb_len_field 17 thread
              in
              activation_from_settings settings))

let prewarm_thread client ~model ~model_provider ~environment =
  prewarm_thread_with_service_name client ~model ~model_provider
    ~environment ~service_name:None ~effort:None

let prewarm_default_thread client ~model ~model_provider =
  prewarm_thread client ~model ~model_provider ~environment:None

(* ---------- history ---------- *)

type history_query = {
  history_cursor : string option;
  history_limit : int option;
  history_ascending : bool;
  history_shared_access : bool;
}

let default_history_query =
  {
    history_cursor = None;
    history_limit = None;
    history_ascending = false;
    history_shared_access = false;
  }

type history_page = {
  page_thread_id : string;
  page_rows : string list;
  page_next_cursor : string option;
  page_backwards_cursor : string option;
  page_payload : string;
}

let decode_history_page thread_id payload =
  match pb_decode payload with
  | None -> Error Invalid_response
  | Some fields -> (
      match pb_get_len fields 1 with
      | None -> Error Invalid_response
      | Some data ->
          Ok
            {
              page_thread_id = thread_id;
              page_rows = pb_get_all_len (pb_fields data) 1;
              page_next_cursor = pb_get_string fields 2;
              page_backwards_cursor = pb_get_string fields 3;
              page_payload = payload;
            })

let history_order_code query =
  Some (if query.history_ascending then 1L else 2L)

let history_access_code query =
  if query.history_shared_access then Some 1L else None

let list_turns client ~thread_id ~page =
  let payload =
    pb_string_field 1 thread_id
    ^ pb_opt_string_field 2 page.history_cursor
    ^ pb_opt_varint_field 3 (Option.map Int64.of_int page.history_limit)
    ^ pb_opt_varint_field 4 (history_order_code page)
    ^ pb_opt_varint_field 6 (history_access_code page)
  in
  match
    read_unary client ~path:(rpc_path "ListTurns")
      ~request_payload:payload
  with
  | Error error -> Error error
  | Ok payload -> decode_history_page thread_id payload

type history_item = {
  item_turn_id : string;
  item_started_at_ms : int64 option;
  item_completed_at_ms : int64 option;
  item_payload : string;
}

let list_items client ~thread_id ~turn_id ~page =
  let payload =
    pb_string_field 1 thread_id
    ^ pb_opt_string_field 2 turn_id
    ^ pb_opt_string_field 3 page.history_cursor
    ^ pb_opt_varint_field 4 (Option.map Int64.of_int page.history_limit)
    ^ pb_opt_varint_field 5 (history_order_code page)
    ^ pb_opt_varint_field 6 (history_access_code page)
  in
  match
    read_unary client ~path:(rpc_path "ListItems")
      ~request_payload:payload
  with
  | Error error -> Error error
  | Ok payload -> (
      match decode_history_page thread_id payload with
      | Error error -> Error error
      | Ok history_page ->
          let items =
            List.fold_left
              (fun acc row ->
                match acc with
                | Error error -> Error error
                | Ok items -> (
                    match pb_decode row with
                    | None -> Error Invalid_response
                    | Some fields -> (
                        match
                          ( pb_get_string fields 1,
                            pb_get_len fields 2 )
                        with
                        | Some item_turn_id, Some _ ->
                            if
                              turn_id <> None
                              && turn_id <> Some item_turn_id
                            then Error Invalid_response
                            else
                              Ok
                                (items
                                @ [
                                    {
                                      item_turn_id;
                                      item_started_at_ms =
                                        pb_get_varint fields 3;
                                      item_completed_at_ms =
                                        pb_get_varint fields 4;
                                      item_payload = row;
                                    };
                                  ])
                        | _ -> Error Invalid_response)))
              (Ok []) history_page.page_rows
          in
          (match items with
           | Error error -> Error error
           | Ok items -> Ok (history_page, items)))

(* ---------- turns ---------- *)

type submission_mode = Steer | Queue | Start_if_idle

type user_message_input =
  | Input_text of {
      text : string;
      text_elements : (int * int * string option) list;
    }
  | Input_image of { image_url : string option; image_file_id : string option; detail : int option }
  | Input_mention of { mention_name : string; mention_path : string }

type add_user_message_request = {
  add_thread_id : string;
  client_user_message_id : string;
  input : user_message_input list;
  add_model : string option;
  add_effort : string option;
  add_service_tier : string option option;
  turn_trigger : string option;
  add_shared_access : bool;
  mode : submission_mode;
  skill_files : string list;
}

let add_user_message_valid request =
  let has_content =
    List.exists
      (function
        | Input_text { text; _ } -> not (trim_is_empty text)
        | Input_image _ -> true
        | Input_mention _ -> false)
      request.input
  in
  let inputs_valid =
    List.for_all
      (function
        | Input_text { text; text_elements } ->
            List.for_all
              (fun (start, finish, _) ->
                start >= 0 && finish >= start
                && finish <= String.length text)
              text_elements
        | Input_image { image_url; image_file_id; _ } -> (
            match (image_url, image_file_id) with
            | Some url, _ -> (
                match String.index_opt url ',' with
                | None -> false
                | Some comma ->
                    let prefix = String.sub url 0 comma in
                    let payload =
                      String.sub url (comma + 1)
                        (String.length url - comma - 1)
                    in
                    String.length prefix >= 5
                    && String.lowercase_ascii (String.sub prefix 0 5)
                       = "data:"
                    && not (trim_is_empty payload))
            | None, Some file_id -> not (trim_is_empty file_id)
            | None, None -> false)
        | Input_mention _ -> false)
      request.input
  in
  (not (trim_is_empty request.add_thread_id))
  && (not (trim_is_empty request.client_user_message_id))
  && (not
        ((request.add_model <> None || request.add_effort <> None
         || request.add_service_tier <> None)
        && request.mode = Queue))
  && has_content && inputs_valid

type admission_outcome =
  | Admission_started of string
  | Admission_steered of string
  | Admission_duplicate of string option
  | Admission_queued of string

type admission = {
  admission_thread_id : string;
  admission_client_user_message_id : string;
  admission_outcome : admission_outcome;
  admission_payload : string;
}

let decode_admission message_id payload =
  match pb_decode payload with
  | None -> Error Invalid_response
  | Some fields ->
      if pb_get_string fields 2 <> Some message_id then
        Error Invalid_response
      else
        let outcome = pb_get_int fields 1 in
        let turn_id =
          match pb_get_len fields 3 with
          | None -> None
          | Some turn -> pb_get_string (pb_fields turn) 1
        in
        (match outcome with
         | Some 3 ->
             if
               match turn_id with
               | Some id -> trim_is_empty id
               | None -> false
             then Error Invalid_response
             else Ok (Admission_duplicate turn_id)
         | Some 1 | Some 2 -> (
             match turn_id with
             | Some id when not (trim_is_empty id) ->
                 Ok
                   (if outcome = Some 1 then Admission_started id
                    else Admission_steered id)
             | _ -> Error Invalid_response)
         | Some 4 -> (
             match pb_get_len fields 4 with
             | None -> Error Invalid_response
             | Some queued -> (
                 let queued_fields = pb_fields queued in
                 match
                   ( pb_get_string queued_fields 1,
                     pb_get_string queued_fields 2 )
                 with
                 | Some submission_id, Some queued_message_id
                   when (not (trim_is_empty submission_id))
                        && queued_message_id = message_id ->
                     Ok (Admission_queued submission_id)
                 | _ -> Error Invalid_response))
         | _ -> Error Invalid_response)

let add_user_message client request =
  if not (add_user_message_valid request) then Error Invalid_request
  else
    let additional_context =
      if request.skill_files = [] then ""
      else
        let entries =
          List.mapi
            (fun index contents ->
              pb_len_field 1
                (pb_string_field 1
                   (Printf.sprintf "skill_file_%03d" index)
                ^ pb_len_field 2
                    (pb_opt_varint_field 1 (Some 1L)
                    ^ pb_opt_string_field 2 (Some contents))))
            request.skill_files
        in
        pb_len_field 1 (String.concat "" entries)
    in
    let input_values =
      List.map
        (fun input ->
          let value =
            match input with
            | Input_text { text; text_elements } ->
                let elements =
                  if text_elements = [] then ""
                  else
                    pb_len_field 2
                      (String.concat ""
                         (List.map
                            (fun (start, finish, placeholder) ->
                              pb_len_field 1
                                (pb_len_field 1
                                   (pb_opt_varint_field 1
                                      (Some (Int64.of_int finish))
                                   ^ pb_opt_varint_field 2
                                       (Some (Int64.of_int start)))
                                ^ pb_opt_string_field 2 placeholder))
                            text_elements))
                in
                pb_len_field 1
                  (pb_opt_string_field 1 (Some text) ^ elements)
            | Input_image { image_url; image_file_id; detail } ->
                let reference value =
                  pb_opt_varint_field 1
                    (Option.map Int64.of_int detail)
                  ^ pb_opt_string_field 2 (Some value)
                in
                let image =
                  match (image_url, image_file_id) with
                  | Some url, _ -> pb_len_field 1 (reference url)
                  | None, Some file_id ->
                      pb_len_field 2 (reference file_id)
                  | None, None -> ""
                in
                pb_len_field 2 image
            | Input_mention _ -> ""
          in
          pb_len_field 1 value)
        request.input
    in
    let service_tier =
      match request.add_service_tier with
      | None -> ""
      | Some (Some tier) ->
          pb_len_field 20 (pb_string_field 1 tier)
      | Some None -> pb_len_field 20 (pb_len_field 2 "")
    in
    let payload =
      additional_context
      ^ pb_string_field 4 request.client_user_message_id
      ^ pb_opt_string_field 9 request.add_effort
      ^ pb_len_field 11 (String.concat "" input_values)
      ^ pb_opt_string_field 12 request.add_model
      ^ service_tier
      ^ pb_string_field 23 request.add_thread_id
      ^ pb_opt_string_field 25 request.turn_trigger
      ^ pb_opt_varint_field 26
          (if request.add_shared_access then Some 1L else None)
      ^ pb_opt_varint_field 30
          (Some
             (match request.mode with
              | Steer -> 1L
              | Queue -> 2L
              | Start_if_idle -> 3L))
    in
    let has_attachment =
      request.skill_files <> []
      || List.exists
           (function Input_image _ -> true | _ -> false)
           request.input
    in
    if has_attachment && String.length payload > max_attachment_message_bytes
    then Error Invalid_request
    else
      match
        mutate client ~path:(rpc_path "AddUserMessage")
          ~request_payload:payload
      with
      | Error error -> Error error
      | Ok payload -> (
          match
            decode_admission request.client_user_message_id payload
          with
          | Error error -> Error (Outcome_unknown error)
          | Ok outcome ->
              Ok
                {
                  admission_thread_id = request.add_thread_id;
                  admission_client_user_message_id =
                    request.client_user_message_id;
                  admission_outcome = outcome;
                  admission_payload = payload;
                })

let interrupt_turn client ~thread_id ~turn_id ~shared_access =
  if trim_is_empty thread_id || trim_is_empty turn_id then
    Error Invalid_request
  else
    let payload =
      pb_string_field 1 thread_id ^ pb_string_field 2 turn_id
      ^ pb_opt_varint_field 3 (if shared_access then Some 1L else None)
    in
    match
      mutate client ~path:(rpc_path "InterruptTurn")
        ~request_payload:payload
    with
    | Error error -> Error error
    | Ok payload -> (
        match empty_response_ok payload with
        | Ok () -> Ok ()
        | Error error -> Error (Outcome_unknown error))

(* ---------- attach ---------- *)

type attach_event =
  | Event_notification of string
  | Event_transcript of string
  | Event_server_request of string

let event_debug = function
  | Event_notification _ -> "Notification([redacted])"
  | Event_transcript _ -> "Transcript([redacted])"
  | Event_server_request _ -> "ServerRequest([redacted])"

(* Transcript tags the typed decoder recognizes; other
   notifications stay opaque. *)
let transcript_tags = [ 2; 3; 4; 6; 10; 19; 21; 23; 27; 31; 32; 37; 39; 40 ]

let attach client ~thread_id on_event =
  let request_payload = thread_id_request thread_id in
  let run () =
    match
      client.channel ~path:(rpc_path "Attach")
        ~headers:(grpc_headers client)
        ~body:(grpc_frame request_payload)
    with
    | Error (Channel_rpc status) -> Error (Rpc status)
    | Error (Channel_transport _) ->
        Error
          (Rpc { code = 14; message = "gRPC transport failed"; details = "" })
    | Ok response ->
        let headers, header_malformed =
          check_status client.pool ~source:response.source
            ~initial:None response.response_headers
        in
        let initial = E.header_get headers "grpc-status" in
        let trailers, trailer_malformed =
          check_status client.pool ~source:response.source ~initial
            response.response_trailers
        in
        let malformed =
          header_malformed <> None || trailer_malformed <> None
        in
        (match E.header_get trailers "grpc-status" with
         | Some status when status <> "0" ->
             let code =
               match int_of_string_opt status with
               | Some code -> code
               | None -> 2
             in
             Error (Rpc { code; message = ""; details = "" })
         | _ -> (
             match grpc_unframe response.response_body with
             | None -> Error Invalid_response
             | Some messages ->
                 let rec deliver = function
                   | [] -> Ok malformed
                   | message :: rest -> (
                       match pb_decode message with
                       | None -> Error Invalid_response
                       | Some fields -> (
                           match
                             ( pb_get_len fields 1,
                               pb_get_len fields 2 )
                           with
                           | Some notification, _ ->
                               let event =
                                 let notification_fields =
                                   pb_fields notification
                                 in
                                 let tag =
                                   match notification_fields with
                                   | first :: _ ->
                                       pb_field_number first
                                   | [] -> 0
                                 in
                                 if List.mem tag transcript_tags then
                                   Event_transcript notification
                                 else
                                   Event_notification notification
                               in
                               on_event event;
                               deliver rest
                           | None, Some server_request ->
                               on_event
                                 (Event_server_request server_request);
                               deliver rest
                           | None, None -> Error Invalid_response))
                 in
                 deliver messages))
  in
  match run () with
  | Ok true ->
      (* Setup observed corruption before handoff: retry once.
         Events already delivered are not replayed upstream;
         the retry re-runs setup only when no event arrived is
         not distinguishable here, so the second run's events
         are delivered as the live stream. *)
      (match run () with
       | Ok _ -> Ok ()
       | Error error -> Error error)
  | Ok false -> Ok ()
  | Error error -> Error error

(* ---------- realtime voice ---------- *)

type realtime_connection = {
  socket : ws_channel;
  server_time : float;
  received_at : float;
}

let parse_http_date date =
  (* IMF-fixdate: "Sun, 06 Nov 1994 08:49:37 GMT" *)
  let months =
    [
      ("Jan", 0); ("Feb", 1); ("Mar", 2); ("Apr", 3); ("May", 4);
      ("Jun", 5); ("Jul", 6); ("Aug", 7); ("Sep", 8); ("Oct", 9);
      ("Nov", 10); ("Dec", 11);
    ]
  in
  try
    let parts = String.split_on_char ' ' date in
    match parts with
    | [ _weekday; day; month; year; time; _zone ] -> (
        match
          ( int_of_string_opt day,
            List.assoc_opt month months,
            int_of_string_opt year,
            String.split_on_char ':' time )
        with
        | Some day, Some month, Some year, [ hour; minute; second ] -> (
            match
              ( int_of_string_opt hour,
                int_of_string_opt minute,
                int_of_string_opt second )
            with
            | Some hour, Some minute, Some second ->
                let tm =
                  {
                    Unix.tm_sec = second;
                    tm_min = minute;
                    tm_hour = hour;
                    tm_mday = day;
                    tm_mon = month;
                    tm_year = year - 1900;
                    tm_wday = 0;
                    tm_yday = 0;
                    tm_isdst = false;
                  }
                in
                (* mktime is local; correct by the local offset. *)
                let local, _ = Unix.mktime tm in
                let utc_tm = Unix.gmtime local in
                let offset =
                  local
                  -. (let as_if_utc, _ =
                        Unix.mktime
                          { utc_tm with Unix.tm_isdst = false }
                      in
                      as_if_utc)
                in
                Some (local -. offset)
            | _ -> None)
        | _ -> None)
    | _ -> None
  with _ -> None

let realtime_recv connection =
  let rec go () =
    match connection.socket.ws_recv () with
    | Error error -> Error error
    | Ok (Ws_text text) -> Ok text
    | Ok (Ws_ping | Ws_pong) -> go ()
    | Ok (Ws_close | Ws_binary) -> Error Realtime_disconnected
  in
  go ()

let realtime_exchange connection request =
  match J.get "id" request with
  | None -> Error Realtime_disconnected
  | Some id -> (
      match connection.socket.ws_send (J.to_string request) with
      | Error error -> Error error
      | Ok () ->
          let rec wait () =
            match realtime_recv connection with
            | Error error -> Error error
            | Ok text -> (
                match J.of_string text with
                | Error _ -> Error Realtime_disconnected
                | Ok response ->
                    if
                      J.get "id" response = Some id
                      && J.get "method" response = None
                    then Ok response
                    else wait ())
          in
          wait ())

let attach_realtime client ~refreshed ~client_version =
  let credentials =
    match refreshed with
    | Some credentials -> credentials
    | None -> client.credentials
  in
  if
    credentials_account_id credentials
    <> credentials_account_id client.credentials
  then Error Invalid_credentials
  else
    let loopback_http = client.endpoint.scheme = "http" in
    let url =
      (if loopback_http then "ws://" else "wss://")
      ^ client.endpoint.authority ^ "/"
    in
    let headers =
      credentials.headers
      @ [ ("sec-websocket-protocol", "codex-app-server") ]
    in
    match client.ws_connect ~url ~headers with
    | Error error -> Error error
    | Ok socket -> (
        match socket.ws_date with
        | None -> Error Realtime_clock_unavailable
        | Some date -> (
            match parse_http_date date with
            | None -> Error Realtime_clock_unavailable
            | Some server_time ->
                let connection =
                  {
                    socket;
                    server_time;
                    received_at = Unix.gettimeofday ();
                  }
                in
                let initialize =
                  J.obj
                    [
                      ("id", J.str "cloud-voice-initialize");
                      ("method", J.str "initialize");
                      ( "params",
                        J.obj
                          [
                            ( "clientInfo",
                              J.obj
                                [
                                  ("name", J.str "codex-tui");
                                  ("version", J.str client_version);
                                ] );
                            ( "capabilities",
                              J.obj
                                [ ("experimentalApi", J.bool true) ] );
                          ] );
                    ]
                in
                (match realtime_exchange connection initialize with
                 | Error error -> Error error
                 | Ok response ->
                     if J.get "result" response = None then
                       Error Realtime_connect
                     else
                       (match
                          socket.ws_send
                            (J.to_string
                               (J.obj
                                  [ ("method", J.str "initialized") ]))
                        with
                        | Error error -> Error error
                        | Ok () -> Ok connection))))

let estimated_server_time connection =
  connection.server_time
  +. (Unix.gettimeofday () -. connection.received_at)

(* ---------- registry ---------- *)

let registry =
  [
    "Credentials::new"; "Client::new"; "Client::model_catalog_is_current";
    "Client::matches_account"; "Client::list_models";
    "Client::resume"; "Client::read_thread"; "Client::read_thread_name";
    "Client::set_thread_name"; "Client::upload_feedback_with_history";
    "Client::archive_thread"; "Client::unarchive_thread";
    "Client::activate"; "Client::discover_thread";
    "Client::list_threads"; "Client::move_thread_to_section";
    "Client::fork_thread"; "Client::prewarm_default_thread";
    "Client::prewarm_thread";
    "Client::prewarm_thread_with_service_name";
    "Client::list_turns"; "Client::list_items";
    "Client::add_user_message"; "Client::interrupt_turn";
    "Client::attach"; "Client::list_saved_environments";
    "Client::read_environment_file"; "Client::attach_realtime";
    "RealtimeConnection::estimated_server_time";
    "RealtimeConnection::exchange"; "RealtimeConnection::recv";
    "transport::read_with_retry"; "transport::HttpPool::retire";
    "transport::check_status"; "transport::correlation_ids";
  ]

let registry_count = List.length registry
