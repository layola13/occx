(* Completeness round (2026-12-24): Unmapped_name pub fns of
   state runtime/{thread_attachments,thread_read_state,
   thread_section_order,thread_sections,threads}, semantic 1:1
   over row tables; SQL statements are table transforms, error
   strings and limits upstream-verbatim. *)

open Codex_pubfn_residual_values
module J = Codex_json

let max_thread_attachment_payload_bytes = 64 * 1024
let max_thread_attachment_type_bytes = 256
let max_thread_attachment_identity_key_bytes = 256
let max_thread_attachment_list_page_size = 100
let max_thread_attachments_per_thread = 100
let pinned_thread_section_id = "01984de2-8f74-7c91-a3b2-5c5e937cf318"

let validate_attachment_identity attachment_type identity_key =
  if trim attachment_type = "" then
    Error "invalid thread attachment request: attachment type must not be empty"
  else if String.length attachment_type > max_thread_attachment_type_bytes
  then
    Error
      (Printf.sprintf
         "invalid thread attachment request: attachment type exceeds \
          %d bytes"
         max_thread_attachment_type_bytes)
  else if trim identity_key = "" then
    Error
      "invalid thread attachment request: attachment identity key \
       must not be empty"
  else if
    String.length identity_key > max_thread_attachment_identity_key_bytes
  then
    Error
      (Printf.sprintf
         "invalid thread attachment request: attachment identity \
          key exceeds %d bytes"
         max_thread_attachment_identity_key_bytes)
  else ok ()

let attachment_matches row thread_id attachment_type identity_key =
  eq_str_field row "thread_id" thread_id
  && eq_str_field row "attachment_type" attachment_type
  && eq_str_field row "identity_key" identity_key

(* thread_attachments.rs copy_thread_attachments *)
let copy_thread_attachments ~new_id (threads, attachments) source_thread_id
    destination_thread_id now_seconds =
  if not (row_exists threads "id" destination_thread_id) then
    Error (Printf.sprintf "thread not found: %s" destination_thread_id)
  else
    let rows =
      attachments
      |> List.filter (fun r ->
             eq_str_field r "thread_id" source_thread_id)
      |> List.sort (fun a b ->
             compare
               ( int_field_or a "created_at" 0,
                 str_field_or a "id" "" )
               ( int_field_or b "created_at" 0,
                 str_field_or b "id" "" ))
    in
    let copied =
      List.mapi
        (fun i row ->
          row
          |> fun r -> set_field r "id" (vs (new_id i))
          |> fun r -> set_field r "thread_id" (vs destination_thread_id)
          |> fun r -> set_field r "created_at" (vi now_seconds))
        rows
    in
    ok (threads, attachments @ copied)

(* add_thread_attachment *)
let add_thread_attachment ~new_id (threads, attachments) thread_id
    attachment_type identity_key payload now_seconds =
  match validate_attachment_identity attachment_type identity_key with
  | Error e -> Error e
  | Ok () ->
      let serialized = J.to_string payload in
      if String.length serialized > max_thread_attachment_payload_bytes
      then
        Error
          (Printf.sprintf
             "invalid thread attachment request: attachment payload \
              exceeds %d bytes"
             max_thread_attachment_payload_bytes)
      else if not (row_exists threads "id" thread_id) then
        Error (Printf.sprintf "thread not found: %s" thread_id)
      else
        (match
           List.find_opt
             (fun r ->
               attachment_matches r thread_id attachment_type
                 identity_key)
             attachments
         with
         | Some existing ->
             ok
               ( (threads, attachments),
                 vobj
                   [ ("outcome", vs "existing");
                     ("attachment", existing) ] )
         | None ->
             let count =
               List.length
                 (List.filter
                    (fun r -> eq_str_field r "thread_id" thread_id)
                    attachments)
             in
             if count >= max_thread_attachments_per_thread then
               Error
                 (Printf.sprintf
                    "invalid thread attachment request: thread \
                     attachment identity count exceeds %d"
                    max_thread_attachments_per_thread)
             else
               let attachment =
                 vobj
                   [ ("id", vs new_id);
                     ("thread_id", vs thread_id);
                     ("attachment_type", vs attachment_type);
                     ("identity_key", vs identity_key);
                     ("payload", payload);
                     ("created_at", vi now_seconds) ]
               in
               ok
                 ( (threads, attachments @ [ attachment ]),
                   vobj
                     [ ("outcome", vs "created");
                       ("attachment", attachment) ] ))

(* remove_thread_attachment *)
let remove_thread_attachment (threads, attachments) thread_id
    attachment_type identity_key =
  match validate_attachment_identity attachment_type identity_key with
  | Error e -> Error e
  | Ok () ->
      if not (row_exists threads "id" thread_id) then
        Error (Printf.sprintf "thread not found: %s" thread_id)
      else
        let removed =
          List.find_opt
            (fun r ->
              attachment_matches r thread_id attachment_type
                identity_key)
            attachments
        in
        let attachments =
          List.filter
            (fun r ->
              not
                (attachment_matches r thread_id attachment_type
                   identity_key))
            attachments
        in
        ok
          ( (threads, attachments),
            match removed with
            | Some row ->
                vobj
                  [ ("outcome", vs "removed"); ("attachment", row) ]
            | None -> vobj [ ("outcome", vs "not_found") ] )

(* list_thread_attachment_threads *)
let list_thread_attachment_threads (threads, attachments) attachment_type
    identity_key archive_filter cursor limit =
  match validate_attachment_identity attachment_type identity_key with
  | Error e -> Error e
  | Ok () ->
      if limit < 1 || limit > max_thread_attachment_list_page_size then
        Error
          (Printf.sprintf
             "invalid thread attachment request: page limit must be \
              between 1 and %d"
             max_thread_attachment_list_page_size)
      else
        let archived =
          match archive_filter with
          | "all" -> None
          | "non_archived" -> Some false
          | "archived" -> Some true
          | _ -> None
        in
        let anchor =
          match cursor with
          | None -> ok None
          | Some text -> (
              try
                let parsed = J.of_string text in
                if
                  str_field parsed "attachment_type"
                  <> Some attachment_type
                  || str_field parsed "identity_key" <> Some identity_key
                  || bool_field parsed "archived" <> archived
                then
                  Error
                    "invalid thread attachment request: invalid \
                     pagination cursor"
                else ok (str_field parsed "thread_id")
              with _ ->
                Error
                  "invalid thread attachment request: invalid \
                   pagination cursor")
        in
        (match anchor with
         | Error e -> Error e
         | Ok anchor ->
             let owners =
               attachments
               |> List.filter (fun r ->
                      eq_str_field r "attachment_type" attachment_type
                      && eq_str_field r "identity_key" identity_key)
               |> List.filter_map (fun r ->
                      let thread_id = str_field_or r "thread_id" "" in
                      match find_row threads "id" thread_id with
                      | None -> None
                      | Some thread ->
                          let thread_archived =
                            int_field_or thread "archived" 0 <> 0
                          in
                          if
                            archived <> None
                            && archived <> Some thread_archived
                          then None
                          else if
                            match anchor with
                            | Some a -> thread_id <= a
                            | None -> false
                          then None
                          else
                            Some
                              (vobj
                                 [ ("thread_id", vs thread_id);
                                   ("archived", vb thread_archived) ]))
               |> sort_by_str "thread_id"
             in
             let page = take (limit + 1) owners in
             if List.length page > limit then
               let page = take limit page in
               let next_cursor =
                 match last_opt page with
                 | Some last ->
                     Some
                       (J.to_string
                          (vobj
                             [ ("attachment_type", vs attachment_type);
                               ("identity_key", vs identity_key);
                               ("archived", vbool_opt archived);
                               ( "thread_id",
                                 vstr_opt (str_field last "thread_id") )
                             ]))
                 | None -> None
               in
               ok (page, next_cursor)
             else ok (page, None))

(* list_thread_attachments: cursor "thread_id|created_at|id" *)
let list_thread_attachments attachments thread_id cursor limit =
  if limit < 1 || limit > max_thread_attachment_list_page_size then
    Error
      (Printf.sprintf
         "invalid thread attachment request: page limit must be \
          between 1 and %d"
         max_thread_attachment_list_page_size)
  else
    let anchor =
      match cursor with
      | None -> ok None
      | Some text -> (
          match split_on_char '|' text with
          | [ cursor_thread_id; created_at; attachment_id ] ->
              if cursor_thread_id <> thread_id then
                Error
                  "invalid thread attachment request: invalid \
                   pagination cursor"
              else
                (match int_of_string_opt created_at with
                 | Some created_at ->
                     ok (Some (created_at, attachment_id))
                 | None ->
                     Error
                       "invalid thread attachment request: invalid \
                        pagination cursor")
          | _ ->
              Error
                "invalid thread attachment request: invalid \
                 pagination cursor")
    in
    match anchor with
    | Error e -> Error e
    | Ok anchor ->
        let rows =
          attachments
          |> List.filter (fun r -> eq_str_field r "thread_id" thread_id)
          |> List.filter (fun r ->
                 match anchor with
                 | None -> true
                 | Some (created_at, attachment_id) ->
                     ( int_field_or r "created_at" 0,
                       str_field_or r "id" "" )
                     > (created_at, attachment_id))
          |> List.sort (fun a b ->
                 compare
                   ( int_field_or a "created_at" 0,
                     str_field_or a "id" "" )
                   ( int_field_or b "created_at" 0,
                     str_field_or b "id" "" ))
        in
        let page = take (limit + 1) rows in
        if List.length page > limit then
          let page = take limit page in
          let next_cursor =
            match last_opt page with
            | Some last ->
                Some
                  (Printf.sprintf "%s|%d|%s"
                     (str_field_or last "thread_id" "")
                     (int_field_or last "created_at" 0)
                     (str_field_or last "id" ""))
            | None -> None
          in
          ok (page, next_cursor)
        else ok (page, None)

(* thread_read_state.rs thread_read_states / publish_thread_attention /
   update_thread_read_state.  Receipts keyed by thread_id; a
   thread with no receipt reads as {first_unread_turn:None,
   revision:<thread revision>} upstream via read_states join --
   modelled by the receipts table plus thread existence. *)
let thread_read_states (threads, receipts) ids =
  List.filter_map
    (fun id ->
      match find_row receipts "thread_id" id with
      | Some receipt ->
          Some
            ( id,
              vobj
                [ ( "first_unread_turn",
                    vstr_opt (str_field receipt "first_unread_turn") );
                  ( "revision",
                    vstr_opt (str_field receipt "revision") ) ] )
      | None ->
          if row_exists threads "id" id then
            Some
              ( id,
                vobj
                  [ ("first_unread_turn", vnull);
                    ("revision", vs "") ] )
          else None)
    ids

let publish_thread_attention ~new_revision (threads, receipts) id turn_id =
  if not (row_exists threads "id" id) then ((threads, receipts), false)
  else
    match find_row receipts "thread_id" id with
    | Some existing
      when str_field existing "last_published_turn" = Some turn_id ->
        ((threads, receipts), false)
    | Some existing ->
        let updated =
          existing
          |> fun r ->
          set_field r "first_unread_turn"
            (match str_field existing "first_unread_turn" with
             | Some _ as v -> vstr_opt v
             | None -> vs turn_id)
          |> fun r -> set_field r "revision" (vs new_revision)
          |> fun r -> set_field r "last_published_turn" (vs turn_id)
        in
        ( ( threads,
            List.map
              (fun r ->
                if eq_str_field r "thread_id" id then updated else r)
              receipts ),
          true )
    | None ->
        let row =
          vobj
            [ ("thread_id", vs id);
              ("first_unread_turn", vs turn_id);
              ("revision", vs new_revision);
              ("last_published_turn", vs turn_id) ]
        in
        ((threads, receipts @ [ row ]), true)

let update_thread_read_state ~new_revision (threads, receipts) id
    expected_revision operation =
  match thread_read_states (threads, receipts) [ id ] with
  | [] -> ((threads, receipts), vobj [ ("outcome", vs "unavailable") ])
  | (_, before) :: _ ->
      if str_field_or before "revision" "" <> expected_revision then
        ( (threads, receipts),
          vobj [ ("outcome", vs "conflict"); ("state", before) ] )
      else
        let first_unread =
          match operation with "read" -> None | _ -> Some ""
        in
        let row =
          vobj
            [ ("thread_id", vs id);
              ("first_unread_turn", vstr_opt first_unread);
              ("revision", vs new_revision) ]
        in
        let receipts =
          if row_exists receipts "thread_id" id then
            List.map
              (fun r ->
                if eq_str_field r "thread_id" id then
                  r
                  |> fun r ->
                  set_field r "first_unread_turn"
                    (vstr_opt first_unread)
                  |> fun r -> set_field r "revision" (vs new_revision)
                else r)
              receipts
          else receipts @ [ row ]
        in
        ( (threads, receipts),
          vobj
            [ ("outcome", vs "applied");
              ( "state",
                vobj
                  [ ("first_unread_turn", vstr_opt first_unread);
                    ("revision", vs new_revision) ] ) ] )

(* thread_section_order.rs get_thread_section_ordering /
   get_thread_section / list_thread_sections / move_thread_to_section *)
let get_thread_section_ordering threads thread_ids =
  if thread_ids = [] then ok []
  else
    let rec go acc = function
      | [] -> ok (List.rev acc)
      | id :: rest -> (
          match find_row threads "id" id with
          | None -> go acc rest
          | Some thread -> (
              match int_field thread "section_entered_at_ms" with
              | Some millis
                when millis < -62_167_219_200_000
                     || millis > 253_402_300_799_999 ->
                  Error
                    (Printf.sprintf
                       "invalid unix timestamp millis: %d" millis)
              | entered ->
                  go
                    ( ( id,
                        ( int_field thread "section_position",
                          entered ) )
                      :: acc )
                    rest))
    in
    go [] thread_ids

let section_of_row row =
  let appearance =
    match str_field row "appearance" with
    | None -> ok vnull
    | Some text -> (
        try ok (J.of_string text)
        with J.Parse_error msg -> Error msg)
  in
  match appearance with
  | Error e -> Error e
  | Ok appearance ->
      ok
        (vobj
           [ ("id", vstr_opt (str_field row "id"));
             ("name", vstr_opt (str_field row "name"));
             ("appearance", appearance) ])

let get_thread_section sections id =
  match find_row sections "id" id with
  | None -> ok None
  | Some row -> (
      match section_of_row row with
      | Ok section -> ok (Some section)
      | Error e -> Error e)

let list_thread_sections sections cursor limit =
  let page_size = max 1 limit in
  let rows =
    sections
    |> List.filter (fun r ->
           match cursor with
           | None -> true
           | Some c -> str_field_or r "id" "" > c)
    |> sort_by_str "id"
    |> take (page_size + 1)
  in
  let rec convert acc = function
    | [] -> ok (List.rev acc)
    | row :: rest -> (
        match section_of_row row with
        | Ok section -> convert (section :: acc) rest
        | Error e -> Error e)
  in
  match convert [] rows with
  | Error e -> Error e
  | Ok sections ->
      if List.length sections > page_size then
        let page = take page_size sections in
        ok
          ( page,
            match last_opt page with
            | Some last -> str_field last "id"
            | None -> None )
      else ok (sections, None)

let move_thread_to_section ~section_move_position (threads, sections)
    thread_id section before_thread_id now_ms =
  if section = None && before_thread_id <> None then
    Error "before thread cannot be specified without a section"
  else
    match find_row threads "id" thread_id with
    | None -> ok ((threads, sections), false)
    | Some thread -> (
        let current_section = str_field thread "thread_section_id" in
        match section with
        | None ->
            let threads, _ =
              update_rows threads
                (fun t -> eq_str_field t "id" thread_id)
                (fun t ->
                  t
                  |> fun t -> set_field t "thread_section_id" vnull
                  |> fun t -> set_field t "section_position" vnull
                  |> fun t -> set_field t "section_entered_at_ms" vnull)
            in
            ok ((threads, sections), true)
        | Some section ->
            if not (row_exists sections "id" section) then
              Error (Printf.sprintf "section %s does not exist" section)
            else if before_thread_id = Some thread_id then
              Error
                (Printf.sprintf
                   "thread %s cannot be moved before itself" thread_id)
            else
              let before_ok =
                match before_thread_id with
                | None -> true
                | Some before_id -> (
                    match find_row threads "id" before_id with
                    | Some before ->
                        str_field before "thread_section_id"
                        = Some section
                    | None -> false)
              in
              if not before_ok then
                Error
                  (Printf.sprintf
                     "before thread %s is not in section %s"
                     (match before_thread_id with
                      | Some b -> b
                      | None -> "")
                     section)
              else
                let position =
                  section_move_position threads section thread_id
                    before_thread_id
                in
                let threads, _ =
                  update_rows threads
                    (fun t -> eq_str_field t "id" thread_id)
                    (fun t ->
                      if current_section = Some section then
                        set_field t "section_position" (vi position)
                      else
                        t
                        |> fun t ->
                        set_field t "thread_section_id" (vs section)
                        |> fun t ->
                        set_field t "section_position" (vi position)
                        |> fun t ->
                        set_field t "section_entered_at_ms"
                          (vi now_ms))
                in
                ok ((threads, sections), true))

(* thread_sections.rs create/rename/delete *)
let create_thread_section ~new_id sections name appearance =
  let section =
    vobj
      [ ("id", vs new_id);
        ("name", vs name);
        ( "appearance",
          match appearance with Some a -> a | None -> vnull ) ]
  in
  let row =
    vobj
      [ ("id", vs new_id);
        ("name", vs name);
        ( "appearance",
          match appearance with
          | Some a -> vs (J.to_string a)
          | None -> vnull ) ]
  in
  (sections @ [ row ], section)

let rename_thread_section sections id name appearance =
  if id = pinned_thread_section_id then
    Error "built-in pinned thread section cannot be renamed"
  else
    let replace_appearance = appearance <> None in
    let new_appearance =
      match appearance with
      | Some (Some a) -> Some (J.to_string a)
      | _ -> None
    in
    let updated = ref None in
    let sections =
      List.map
        (fun row ->
          if eq_str_field row "id" id then
            let row = set_field row "name" (vs name) in
            let row =
              if replace_appearance then
                set_field row "appearance" (vstr_opt new_appearance)
              else row
            in
            updated := Some row;
            row
          else row)
        sections
    in
    match !updated with
    | None -> ok (sections, None)
    | Some row -> (
        match section_of_row row with
        | Ok section -> ok (sections, Some section)
        | Error e -> Error e)

let delete_thread_section (threads, sections) id =
  if id = pinned_thread_section_id then
    Error "built-in pinned thread section cannot be deleted"
  else
    let threads, _ =
      update_rows threads
        (fun t -> eq_str_field t "thread_section_id" id)
        (fun t ->
          t
          |> fun t -> set_field t "section_position" vnull
          |> fun t -> set_field t "section_entered_at_ms" vnull)
    in
    let sections, affected =
      delete_rows sections (fun s -> eq_str_field s "id" id)
    in
    ok ((threads, sections), affected > 0)

(* threads.rs get_thread_memory_mode / list_attached_thread_ids /
   spawn edges / single-column updates *)
let get_thread_memory_mode threads id =
  match find_row threads "id" id with
  | Some thread -> str_field thread "memory_mode"
  | None -> None

let list_attached_thread_ids threads parent =
  threads
  |> List.filter (fun t ->
         eq_str_field t "attached_thread_parent_id" parent)
  |> List.map (fun t -> str_field_or t "id" "")

let set_thread_spawn_edge_status edges child_thread_id status =
  fst
    (update_rows edges
       (fun e -> eq_str_field e "child_thread_id" child_thread_id)
       (fun e -> set_field e "status" (vs status)))

let spawn_children_matching edges parent_thread_id status =
  edges
  |> List.filter (fun e ->
         eq_str_field e "parent_thread_id" parent_thread_id
         && (status = None
             || str_field e "status" = status))
  |> List.map (fun e -> str_field_or e "child_thread_id" "")

let list_thread_spawn_children_with_status edges parent_thread_id status =
  spawn_children_matching edges parent_thread_id (Some status)

let spawn_descendants_matching edges root_thread_id status =
  let rec bfs visited frontier acc =
    match frontier with
    | [] -> List.rev acc
    | parent :: rest ->
        let children =
          List.filter
            (fun child -> not (List.mem child visited))
            (spawn_children_matching edges parent status)
        in
        bfs (visited @ children) (rest @ children) (children @ acc)
  in
  bfs [ root_thread_id ] [ root_thread_id ] []

let list_thread_spawn_descendants_with_status edges root_thread_id status =
  spawn_descendants_matching edges root_thread_id (Some status)

let list_thread_spawn_descendants edges root_thread_id =
  spawn_descendants_matching edges root_thread_id None

let update_thread_column threads id key value =
  let threads, affected =
    update_rows threads
      (fun t -> eq_str_field t "id" id)
      (fun t -> set_field t key value)
  in
  (threads, affected > 0)

let replace_rollout_path_if_current threads id expected replacement =
  let threads, affected =
    update_rows threads
      (fun t ->
        eq_str_field t "id" id
        && eq_str_field t "rollout_path" expected)
      (fun t -> set_field t "rollout_path" (vs replacement))
  in
  (threads, affected = 1)

let set_thread_daybreak_enabled threads thread_id enabled =
  update_thread_column threads thread_id "daybreak_enabled" (vb enabled)

let update_thread_title threads thread_id title =
  update_thread_column threads thread_id "title" (vs title)

let update_thread_name threads thread_id name =
  update_thread_column threads thread_id "name" (vstr_opt name)

(* update_thread_token_usage: source must match, and either the
   source has no spawn parent or a spawn edge exists. *)
let update_thread_token_usage ~allocate_updated_at
    ~spawn_parent_of_source (threads, edges) metadata updated_at_ms
    total_tokens =
  let updated_at_ms = allocate_updated_at updated_at_ms in
  let id = str_field_or metadata "id" "" in
  let source = str_field_or metadata "source" "" in
  let no_spawn_parent = spawn_parent_of_source source = None in
  let threads, affected =
    update_rows threads
      (fun t ->
        eq_str_field t "id" id
        && eq_str_field t "source" source
        && (no_spawn_parent
            || row_exists edges "child_thread_id" id))
      (fun t ->
        t
        |> fun t ->
        set_field t "updated_at" (vi (updated_at_ms / 1000))
        |> fun t -> set_field t "updated_at_ms" (vi updated_at_ms)
        |> fun t ->
        set_field t "tokens_used" (vi (max 0 total_tokens)))
  in
  (threads, affected > 0)

(* touch_thread_recency_at / apply_allocated_thread_recency_at *)
let touch_thread_recency_at ~allocate_recency_at threads thread_id
    recency_at_ms =
  let recency_at_ms = allocate_recency_at recency_at_ms in
  let threads, affected =
    update_rows threads
      (fun t -> eq_str_field t "id" thread_id)
      (fun t ->
        let current_ms = int_field_or t "recency_at_ms" 0 in
        let new_ms = max recency_at_ms (current_ms + 1) in
        t
        |> fun t ->
        set_field t "recency_at"
          (vi
             (max (recency_at_ms / 1000)
                (max recency_at_ms (current_ms + 1) / 1000)))
        |> fun t -> set_field t "recency_at_ms" (vi new_ms))
  in
  (threads, affected > 0)

let apply_allocated_thread_recency_at threads thread_id recency_at_ms =
  let threads, affected =
    update_rows threads
      (fun t -> eq_str_field t "id" thread_id)
      (fun t ->
        t
        |> fun t ->
        set_field t "recency_at"
          (vi
             (max (int_field_or t "recency_at" 0)
                (recency_at_ms / 1000)))
        |> fun t ->
        set_field t "recency_at_ms"
          (vi (max (int_field_or t "recency_at_ms" 0) recency_at_ms)))
  in
  (threads, affected > 0)

(* update_thread_git_info: CASE WHEN ? THEN ? ELSE col END per
   column (outer option = replace flag). *)
let update_thread_git_info threads thread_id git_sha git_branch
    git_origin_url =
  let apply t key = function
    | None -> t
    | Some value -> set_field t key (vstr_opt value)
  in
  let threads, affected =
    update_rows threads
      (fun t -> eq_str_field t "id" thread_id)
      (fun t ->
        t
        |> fun t -> apply t "git_sha" git_sha
        |> fun t -> apply t "git_branch" git_branch
        |> fun t -> apply t "git_origin_url" git_origin_url)
  in
  (threads, affected > 0)

(* threads.rs push_thread_select_columns: the SELECT column list
   verbatim (appended to the query builder string). *)
let thread_select_columns =
  "\nSELECT\n    threads.id,\n    threads.attached_thread_parent_id,\n    \
   threads.rollout_path,\n    threads.created_at_ms AS created_at,\n    \
   threads.updated_at_ms AS updated_at,\n    threads.recency_at_ms AS \
   recency_at,\n    threads.source,\n    threads.originator,\n    \
   threads.creator_user_id,\n    threads.creator_account_id,\n    \
   threads.history_mode,\n    threads.thread_source,\n    \
   threads.agent_nickname,\n    threads.agent_role,\n    \
   threads.agent_path,\n    threads.model_provider,\n    \
   threads.model,\n    threads.reasoning_effort,\n    threads.cwd,\n    \
   threads.cli_version,\n    threads.title,\n    threads.name,\n    \
   threads.preview,\n    threads.sandbox_policy,\n    \
   threads.approval_mode,\n    threads.tokens_used,\n    \
   threads.first_user_message,\n    threads.archived_at,\n    \
   threads.thread_section_id AS section,\n    (\n        SELECT \
   thread_sections.name\n        FROM thread_sections\n        WHERE \
   thread_sections.id = threads.thread_section_id\n    ) AS \
   section_name,\n    (\n        SELECT thread_sections.appearance\n        \
   FROM thread_sections\n        WHERE thread_sections.id = \
   threads.thread_section_id\n    ) AS section_appearance,\n    \
   threads.section_position,\n    threads.section_entered_at_ms,\n    \
   threads.project_id,\n    threads.daybreak_enabled,\n    \
   threads.git_sha,\n    threads.git_branch,\n    \
   threads.git_origin_url\n"

let push_thread_select_columns builder = builder ^ thread_select_columns

(* threads.rs extract_memory_mode: latest SessionMeta wins;
   every other variant is skipped. *)
let extract_memory_mode items =
  List.find_map
    (fun item ->
      if str_field_or item "type" "" = "session_meta" then
        match opt_field item "meta" with
        | Some meta -> str_field meta "memory_mode"
        | None -> None
      else None)
    (List.rev items)
