(* Completeness deepening round 70 (appserver line, dispatch
   round 69): blocked-arm re-audit plus the project/*
   production-arm wiring layer.

   Blocked-arm audit (upstream 52baeae, cfg provenance
   re-checked per entry against the source tree):
   - app-server-daemon backend windows_tests (4):
     backend/mod.rs gates [cfg(windows)] pub(crate) mod
     windows; the tests live under it transitively
     (windows.rs #[path = "windows_tests.rs"]).
   - app-server-daemon prepare_install_windows_tests (2):
     prepare_install.rs gates [cfg(windows)] mod windows
     (prepare_install_windows.rs, whose test module is
     prepare_install_windows_tests.rs); the junction test
     also carries its own cfg(windows), the publish-retry
     test none.
   - process_exec_processor_tests
     windows_terminal_reports_exit_before_closing_the_console
     (1): [cfg(windows)] on the test fn.
   - config_manager_service_tests managed-preferences (1):
     [cfg(target_os = "macos")] on the test fn and loader.
   - feedback_processor windows_sandbox_log_attachment (1):
     [cfg(target_os = "windows")] on test and helper.
   - suite/v2/windows_sandbox_setup
     setup_validates_permissions_before_provisioning (5 with
     test cases): [cfg(target_os = "windows")] on the test fn.
   All 14 are genuine native windows/macOS arms; none is
   convertible on this host and none is fake-converted.
   Rescan criteria stay registered per arm in the verdict
   registry (basis deepening66+67+68+69+70).

   Wiring layer: the project/{list,read,create,import,
   update,move,delete} production arms
   (request_processors/projects.rs over
   thread-store/src/local/projects.rs and
   state/src/runtime/projects.rs) answered fail-open while
   their decision core sat unwired:
   - list ignored cursor/limit entirely, always answered
     nextCursor null, sorted only position asc/desc and
     never computed recencyAt; upstream defaults sortKey
     position (asc) / recencyAt (desc, empty projects
     last in both directions), clamps limit 1..=100
     (default 25), pages with the bound cursor formats
     (legacy "position|uuid" for position/asc, otherwise
     "v1|key|direction|value|uuid", at most 128 bytes,
     canonical integer anchor, canonical UUID id) and
     rejects a malformed or sort-mismatched cursor
     -32602 ("invalid project cursor: malformed or
     mismatched sort anchor").  recencyAt is the newest
     non-archived member thread's recency, null when none.
   - create/import validated name before the idempotency
     key (upstream: key, duplicate thread ids, name,
     roots), reported duplicate roots without the path,
     never rejected duplicate resolved (symlink) roots,
     and import silently dropped its threads: no duplicate
     check, no "thread not found: {id}" rejection, no
     assignment, no thread/project/updated notifications.
     A replayed idempotency key whose project was deleted
     recreated the project instead of rejecting
     "idempotency key refers to deleted project: {key}".
   - update looked the project up before validating, so an
     empty name or relative/duplicate roots were accepted
     (an empty name even overwrote the stored name);
     upstream validates name then roots before the store
     lookup, absent/null fields preserve, and only an
     actual change notifies project/changed updated.
   - move was an unconditional empty success: no reorder,
     no self-move rejection ("project {id} cannot be
     moved before itself"), no unknown-anchor rejection
     ("before project not found: {id}"), no updated
     notification on an actual move, and a no-op move
     must stay silent.
   - delete never unassigned member threads and never
     broadcast thread/project/updated (null) for the
     affected active threads (archived members are
     unassigned silently).
   - thread/metadata/update projectId validated existence
     but never assigned: upstream "" clears, a non-empty
     id assigns, absent/null preserves, and a change
     broadcasts thread/project/updated after the response;
     thread_json always reported projectId null.
   The fail-closed decisions are transcribed here and wired
   in codex_processors.ml / codex_thread_store.ml; negative
   probes are resident in codex_selftest.ml.  Live SQLite
   persistence (projects and assignments surviving restart,
   fork-time project inheritance) stays behind these
   decisions.
   ococ overlap: none (no app-server project surface in
   ococ); registered only. *)

let transcribed_modules =
  [
    "app-server/src/request_processors/projects.rs";
    "app-server/src/request_processors/thread_processor.rs";
    "app-server-protocol/src/protocol/v2/project.rs";
    "thread-store/src/local/projects.rs";
    "state/src/runtime/projects.rs";
  ]

(* ---- blocked-arm re-audit (unchanged, native hosts only) ---- *)

let blocked_count = 14
let blocked_windows_count = 13
let blocked_macos_count = 1
let blocked_converted_this_round = 0

(* ---- constants (projects.rs / thread_processor.rs) ---- *)

(* THREAD_LIST_DEFAULT_LIMIT / THREAD_LIST_MAX_LIMIT *)
let default_list_limit = 25
let max_list_limit = 100

(* validate_idempotency_key byte cap *)
let max_idempotency_key_bytes = 512

(* parse_project_cursor byte cap *)
let max_cursor_bytes = 128

let clamp_limit = function
  | None -> default_list_limit
  | Some limit -> max 1 (min max_list_limit limit)

(* ---- validation (projects.rs validators, all -32602) ---- *)

let validate_name name =
  (* unit round 27: Rust str::trim is Unicode White_Space,
     not ASCII String.trim *)
  let trimmed =
    Codex_appserver_unit_name_trim_value_semantics.trim name
  in
  if trimmed = "" then Error "project name must not be empty"
  else Ok trimmed

let validate_idempotency_key key =
  if Codex_appserver_unit_name_trim_value_semantics.is_blank key
  then
    Error "idempotencyKey must not be empty"
  else if String.length key > max_idempotency_key_bytes then
    Error "idempotencyKey must be at most 512 bytes"
  else Ok key

(* validate_thread_ids: first duplicate wins. *)
let validate_thread_ids thread_ids =
  let rec go seen = function
    | [] -> Ok thread_ids
    | thread_id :: rest ->
        if List.mem thread_id seen then
          Error (Printf.sprintf "duplicate thread id: %s" thread_id)
        else go (thread_id :: seen) rest
  in
  go [] thread_ids

(* validate_roots: AbsolutePathBuf checked form (relative
   and tilde roots reject; the deserializer has no base
   path on this surface), then logical duplicates, then
   resolved duplicates for roots that exist on disk.
   [resolve] maps a root to its canonical path when it
   exists. *)
let validate_roots ~resolve roots =
  let rec go logical canonical = function
    | [] -> Ok roots
    | root :: rest ->
        if root = "" || root.[0] <> '/' then
          Error
            (Printf.sprintf
               "invalid project root: path is not absolute: %s"
               root)
        else if List.mem root logical then
          Error (Printf.sprintf "duplicate project root: %s" root)
        else
          match resolve root with
          | Some resolved when List.mem resolved canonical ->
              Error
                (Printf.sprintf
                   "duplicate resolved project root: %s" root)
          | Some resolved ->
              go (root :: logical) (resolved :: canonical) rest
          | None -> go (root :: logical) canonical rest
  in
  go [] [] roots

(* create_project validation order: idempotency key,
   duplicate thread ids, name, roots.  Existence of the
   import threads is checked by the store afterwards
   ("thread not found: {id}"), and only for a fresh key:
   an idempotency replay returns before that check. *)
let validate_create ~resolve ~name ~roots ~thread_ids
    ~idempotency_key =
  match validate_idempotency_key idempotency_key with
  | Error _ as error -> error
  | Ok key -> (
      match validate_thread_ids thread_ids with
      | Error _ as error -> error
      | Ok thread_ids -> (
          match validate_name name with
          | Error _ as error -> error
          | Ok trimmed -> (
              match validate_roots ~resolve roots with
              | Error _ as error -> error
              | Ok roots -> Ok (trimmed, roots, thread_ids, key))))

(* project_update validation order: name, then roots, both
   before the store lookup (project not found). *)
let validate_update ~resolve ~name ~roots =
  let name_result =
    match name with
    | None -> Ok None
    | Some name -> (
        match validate_name name with
        | Ok trimmed -> Ok (Some trimmed)
        | Error _ as error -> error)
  in
  match name_result with
  | Error _ as error -> error
  | Ok name -> (
      match roots with
      | None -> Ok (name, None)
      | Some roots -> (
          match validate_roots ~resolve roots with
          | Ok roots -> Ok (name, Some roots)
          | Error _ as error -> error))

(* ---- list sort / cursor (state list_projects) ---- *)

type sort_key = Position | Recency_at
type sort_direction = Asc | Desc

(* sortDirection requires sortKey; defaults: position asc,
   recencyAt desc. *)
let resolve_sort ~sort_key ~sort_direction =
  match (sort_key, sort_direction) with
  | None, Some _ -> Error "sortDirection requires sortKey"
  | _ ->
      let key = Option.value sort_key ~default:Position in
      let direction =
        match sort_direction with
        | Some direction -> direction
        | None -> (
            match key with Position -> Asc | Recency_at -> Desc)
      in
      Ok (key, direction)

let invalid_cursor_message =
  "invalid project cursor: malformed or mismatched sort anchor"

let is_canonical_uuid text =
  let hex c =
    (c >= '0' && c <= '9')
    || (c >= 'a' && c <= 'f')
    || (c >= 'A' && c <= 'F')
  in
  String.length text = 36
  && text.[8] = '-' && text.[13] = '-' && text.[18] = '-'
  && text.[23] = '-'
  && String.for_all
       (fun c -> hex c || c = '-')
       text
  (* Uuid::to_string is lowercase; an uppercase anchor is
     not the canonical form and rejects. *)
  && String.lowercase_ascii text = text

(* parse_project_cursor: legacy "value|id" only for
   position/asc; otherwise "v1|key|direction|value|id"
   bound to the requested sort.  The value is a canonical
   i64 (position anchors are non-negative), "null" only
   for recencyAt, and the id a canonical UUID. *)
let parse_cursor ~sort_key ~sort_direction cursor =
  if String.length cursor > max_cursor_bytes then
    Error invalid_cursor_message
  else
    let key_name =
      match sort_key with
      | Position -> "position"
      | Recency_at -> "recencyAt"
    in
    let direction_name =
      match sort_direction with Asc -> "asc" | Desc -> "desc"
    in
    let parts = String.split_on_char '|' cursor in
    let anchor =
      match parts with
      | [ value; id ]
        when sort_key = Position && sort_direction = Asc ->
          Some (value, id)
      | [ "v1"; key; direction; value; id ]
        when key = key_name && direction = direction_name ->
          Some (value, id)
      | _ -> None
    in
    match anchor with
    | None -> Error invalid_cursor_message
    | Some (value, id) ->
        if not (is_canonical_uuid id) then
          Error invalid_cursor_message
        else if value = "null" && sort_key = Recency_at then
          Ok (None, id)
        else
          match int_of_string_opt value with
          | Some parsed
            when string_of_int parsed = value
                 && (sort_key <> Position || parsed >= 0) ->
              Ok (Some parsed, id)
          | _ -> Error invalid_cursor_message

(* project_cursor: position/asc keeps the legacy format. *)
let mint_cursor ~sort_key ~sort_direction ~position
    ~recency_at_ms ~id =
  match (sort_key, sort_direction) with
  | Position, Asc -> Printf.sprintf "%d|%s" position id
  | _ ->
      let key_name =
        match sort_key with
        | Position -> "position"
        | Recency_at -> "recencyAt"
      in
      let direction_name =
        match sort_direction with Asc -> "asc" | Desc -> "desc"
      in
      let value =
        match sort_key with
        | Position -> string_of_int position
        | Recency_at -> (
            match recency_at_ms with
            | Some value -> string_of_int value
            | None -> "null")
      in
      Printf.sprintf "v1|%s|%s|%s|%s" key_name direction_name
        value id

(* One list row: (id, position, recency_at_ms).  Ordering:
   position then id, both in the sort direction; recency
   places nulls last in both directions, then recency and
   id in the sort direction. *)
type row = {
  row_id : string;
  row_position : int;
  row_recency_at_ms : int option;
}

let compare_rows ~sort_key ~sort_direction a b =
  let directed comparison =
    match sort_direction with Asc -> comparison | Desc -> -comparison
  in
  match sort_key with
  | Position ->
      let by_position =
        directed (compare a.row_position b.row_position)
      in
      if by_position <> 0 then by_position
      else directed (String.compare a.row_id b.row_id)
  | Recency_at -> (
      match (a.row_recency_at_ms, b.row_recency_at_ms) with
      | None, None -> directed (String.compare a.row_id b.row_id)
      | None, Some _ -> 1
      | Some _, None -> -1
      | Some x, Some y ->
          let by_recency = directed (compare x y) in
          if by_recency <> 0 then by_recency
          else directed (String.compare a.row_id b.row_id))

(* Cursor filter, mirroring the SQL anchor predicate:
   rows strictly after (value, id) in the sort order; a
   non-null recency anchor also admits every null-recency
   row (they sort last), a null anchor only null rows
   after the id. *)
let row_after_cursor ~sort_key ~sort_direction ~anchor row =
  let value, anchor_id = anchor in
  let after_id =
    match sort_direction with
    | Asc -> row.row_id > anchor_id
    | Desc -> row.row_id < anchor_id
  in
  let beyond anchor_value current =
    match sort_direction with
    | Asc -> current > anchor_value
    | Desc -> current < anchor_value
  in
  match sort_key with
  | Position -> (
      match value with
      | Some anchor_value ->
          beyond anchor_value row.row_position
          || row.row_position = anchor_value && after_id
      | None -> false)
  | Recency_at -> (
      match (value, row.row_recency_at_ms) with
      | None, None -> after_id
      | None, Some _ -> false
      | Some _, None -> true
      | Some anchor_value, Some current ->
          beyond anchor_value current
          || current = anchor_value && after_id)

(* Full list page: validate the cursor, order, filter,
   take limit, mint nextCursor from the last returned row
   exactly when a further row remains. *)
let list_page ~sort_key ~sort_direction ~cursor ~limit rows =
  let anchor_result =
    match cursor with
    | None -> Ok None
    | Some cursor -> (
        match parse_cursor ~sort_key ~sort_direction cursor with
        | Ok anchor -> Ok (Some anchor)
        | Error _ as error -> error)
  in
  match anchor_result with
  | Error _ as error -> error
  | Ok anchor ->
      let ordered =
        List.sort (compare_rows ~sort_key ~sort_direction) rows
      in
      let filtered =
        match anchor with
        | None -> ordered
        | Some anchor ->
            List.filter
              (row_after_cursor ~sort_key ~sort_direction ~anchor)
              ordered
      in
      let rec take n = function
        | [] -> []
        | _ :: _ when n <= 0 -> []
        | row :: rest -> row :: take (n - 1) rest
      in
      let page = take limit filtered in
      let next_cursor =
        if List.length filtered > limit then
          match List.rev page with
          | last :: _ ->
              Some
                (mint_cursor ~sort_key ~sort_direction
                   ~position:last.row_position
                   ~recency_at_ms:last.row_recency_at_ms
                   ~id:last.row_id)
          | [] -> None
        else None
      in
      Ok (page, next_cursor)

(* ---- move (state move_project) ---- *)

type move_outcome = Moved | Unchanged

(* [ids] is the current position order.  Unknown project
   is the caller's not-found; here: self-move and unknown
   anchor reject, an order-preserving move is Unchanged
   (silent), otherwise Moved with the new order. *)
let move_decision ~ids ~project_id ~before_project_id =
  if before_project_id = Some project_id then
    Error
      (Printf.sprintf "project %s cannot be moved before itself"
         project_id)
  else
    let without = List.filter (fun id -> id <> project_id) ids in
    let rec insert_before anchor = function
      | [] -> None
      | id :: rest when id = anchor ->
          Some (project_id :: id :: rest)
      | id :: rest -> (
          match insert_before anchor rest with
          | Some tail -> Some (id :: tail)
          | None -> None)
    in
    let next =
      match before_project_id with
      | None -> Some (without @ [ project_id ])
      | Some anchor -> insert_before anchor without
    in
    match next with
    | None ->
        let anchor = Option.value before_project_id ~default:"" in
        Error (Printf.sprintf "before project not found: %s" anchor)
    | Some next_ids ->
        if next_ids = ids then Ok (Unchanged, ids)
        else Ok (Moved, next_ids)

(* ---- metadata/update projectId tri-state ---- *)

(* Absent/null preserves, "" clears, a non-empty id
   assigns (existence validated by the caller first). *)
type project_assignment =
  | Preserve_project
  | Clear_project
  | Assign_project of string

let assignment_of_param = function
  | None -> Preserve_project
  | Some "" -> Clear_project
  | Some project_id -> Assign_project project_id

let apply_assignment current = function
  | Preserve_project -> current
  | Clear_project -> None
  | Assign_project project_id -> Some project_id
