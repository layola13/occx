(* Resume picker pagination, multi-source catalog,
   layout geometry and source fan-out bookkeeping.
   Upstream: resume_picker/page_loading.rs (9 residual),
   catalog.rs (4), layout.rs (2), sources.rs (2) at
   52baeae.  Rows are (backend, thread) keys; page
   payloads stay with the caller.
   ococ overlap: lib/tui_dialog list paging; cursor and
   fallback rules are codex. *)

type page_cursor =
  | App_server of string
  | Catalog
  | Sources_pending

type session_filter_mode = Cwd | Repo | All

type cwd_filter = One of string | Many of string list

(* Holds the expanded checkout set for the cursor's
   entire listing cycle: computed on the first page only. *)
type page_cwd_filter = { mutable current : cwd_filter option }

let page_cwd_filter_default () = { current = None }

let for_request filter cursor cwd mode ~repository_filter =
  if cursor = None then
    filter.current <-
      (match mode with
       | Cwd -> Option.map (fun cwd -> One cwd) cwd
       | Repo -> Option.map repository_filter cwd
       | All -> None);
  filter.current

type page_load_mode = State_db_only | Store_default

type pending_load = {
  request_token : int;
  search_token : int;
  mode : page_load_mode;
}

type loading_state = Idle | Pending of pending_load

type pagination_state = {
  mutable next_cursor : page_cursor option;
  mutable next_page_mode : page_load_mode;
  mutable num_scanned_files : int;
  mutable reached_scan_cap : bool;
  mutable loading : loading_state;
}

let pagination_new () =
  { next_cursor = None; next_page_mode = Store_default;
    num_scanned_files = 0; reached_scan_cap = false; loading = Idle }

let pagination_reset state =
  let fresh = pagination_new () in
  state.next_cursor <- fresh.next_cursor;
  state.next_page_mode <- fresh.next_page_mode;
  state.num_scanned_files <- 0;
  state.reached_scan_cap <- false;
  state.loading <- Idle

let start_load state request_token search_token mode =
  state.loading <- Pending { request_token; search_token; mode }

(* Completes only the matching in-flight request. *)
let finish_load state request_token =
  match state.loading with
  | Idle -> None
  | Pending pending ->
      if pending.request_token <> request_token then None
      else begin
        state.loading <- Idle;
        state.next_page_mode <- pending.mode;
        Some pending
      end

let complete_page state next_cursor num_scanned reached_cap =
  state.next_cursor <- next_cursor;
  state.num_scanned_files <- state.num_scanned_files + num_scanned;
  state.reached_scan_cap <- state.reached_scan_cap || reached_cap

let is_loading state = state.loading <> Idle

let next_page state =
  if is_loading state then None
  else
    match state.next_cursor with
    | Some Sources_pending -> None
    | Some cursor -> Some (cursor, state.next_page_mode)
    | None -> None

(* ---- catalog.rs ---- *)

type catalog_source = {
  mutable cursor : page_cursor option;
  mutable mode : page_load_mode option;
  mutable pending : int option;
  mutable exhausted : bool;
}

type thread_catalog = {
  mutable sources : (string * catalog_source) list;
  mutable next_request : int;
}

let thread_catalog_default () = { sources = []; next_request = 0 }

type page_request = {
  backend : string;
  token : int;
  cursor : page_cursor option;
  mode : page_load_mode;
}

let catalog_source catalog backend =
  match List.assoc_opt backend catalog.sources with
  | Some source -> source
  | None ->
      let source =
        { cursor = None; mode = None; pending = None;
          exhausted = false }
      in
      catalog.sources <- catalog.sources @ [ (backend, source) ];
      source

let catalog_next_cursor catalog excluded =
  if
    List.exists
      (fun (id, source) ->
        (not source.exhausted) && source.pending = None
        && not (List.mem id excluded))
      catalog.sources
  then Some Catalog
  else if
    List.exists (fun (_, source) -> source.pending <> None)
      catalog.sources
  then Some Sources_pending
  else None

let catalog_reset catalog = catalog.sources <- []

(* A slow or exhausted source does not block another. *)
let begin_page catalog backend initial_mode =
  let source = catalog_source catalog backend in
  if source.pending <> None || source.exhausted then None
  else
    let mode =
      match source.mode with
      | Some mode -> mode
      | None ->
          source.mode <- Some initial_mode;
          initial_mode
    in
    let token = catalog.next_request in
    catalog.next_request <- token + 1;
    source.pending <- Some token;
    Some { backend; token; cursor = source.cursor; mode }

type picker_page = {
  rows : (string option * string) list; (* backend, thread *)
  next_cursor : page_cursor option;
  num_scanned_files : int;
  reached_scan_cap : bool;
}

(* Errors retain the cursor for retry and never become
   empty pages; success tags rows with their backend. *)
let finish_page catalog request page =
  match List.assoc_opt request.backend catalog.sources with
  | None -> None
  | Some source ->
      if source.pending <> Some request.token then None
      else begin
        source.pending <- None;
        source.mode <- Some request.mode;
        Some
          (match page with
           | Error _ as err -> err
           | Ok page ->
               source.cursor <- page.next_cursor;
               source.exhausted <- page.next_cursor = None;
               Ok
                 { page with
                   rows =
                     List.map
                       (fun (_, thread) ->
                         (Some request.backend, thread))
                       page.rows })
      end

(* ---- layout.rs ---- *)

type rect = { x : int; y : int; width : int; height : int }

type picker_areas = {
  header : rect;
  toolbar : rect;
  search : rect;
  list : rect;
  footer : rect;
}

let min_list_rows = 6

(* Decorative gaps collapse before the list loses room
   for two comfortable rows: fixed chrome is 7 rows
   (header/toolbar/search + 4 footer), gaps up to 3. *)
let areas area =
  let fixed_chrome_rows = 7 in
  let gaps =
    min 3 (max 0 (area.height - (fixed_chrome_rows + min_list_rows)))
  in
  let gap_after_header = if gaps >= 3 then 1 else 0 in
  let gap_after_toolbar = if gaps >= 2 then 1 else 0 in
  let gap_after_search = if gaps >= 1 then 1 else 0 in
  let header = { area with height = 1 } in
  let toolbar_y = area.y + 1 + gap_after_header in
  let toolbar = { area with y = toolbar_y; height = 1 } in
  let search_y = toolbar_y + 1 + gap_after_toolbar in
  let search = { area with y = search_y; height = 1 } in
  let list_y = search_y + 1 + gap_after_search in
  let list_height =
    max 0 (area.height - (fixed_chrome_rows + gaps))
  in
  let list = { area with y = list_y; height = list_height } in
  let footer =
    { area with y = list_y + list_height; height = 4 }
  in
  { header; toolbar; search; list; footer }

let chrome_rect area =
  { x = area.x + 1; y = area.y;
    width = max 0 (area.width - 2); height = area.height }

(* ---- sources.rs ---- *)

type pending_page = {
  request_token : int;
  listing_token : int;
  search_token : int;
  mode : page_load_mode;
  filter_mode : session_filter_mode;
  page : page_request;
}

let completion_page catalog failed =
  { rows = []; next_cursor = catalog_next_cursor catalog failed;
    num_scanned_files = 0; reached_scan_cap = false }

(* Fan-out decisions for one listing request: which
   backends start, whether the initial StateDbOnly page
   falls back to StoreDefault, and completion routing.
   The async workers themselves stay with the host. *)
type fanout = {
  mutable pending : (string * pending_page) list;
  mutable failed : string list;
  mutable awaiting : (int * int * page_load_mode) option;
}

let fanout_new () = { pending = []; failed = []; awaiting = None }

let fanout_reset_listing fanout catalog worker_ids =
  catalog_reset catalog;
  fanout.pending <- [];
  fanout.awaiting <- None;
  fanout.failed <-
    List.filter (fun id -> not (List.mem id worker_ids)) fanout.failed

(* Only the backend that owns the directory can filter by
   it; failed sources are skipped.  Returns started ids. *)
let fanout_start fanout catalog ~workers ~filter_mode ~filter_owner
    ~request_token ~listing_token ~search_token ~mode ~is_initial
    ~initial_modes =
  let started = ref [] in
  List.iter
    (fun backend ->
      if filter_mode <> All && backend <> filter_owner then ()
      else if List.mem backend fanout.failed then ()
      else
        let initial_mode =
          if is_initial && mode = Store_default then
            Option.value
              (List.assoc_opt backend initial_modes)
              ~default:mode
          else mode
        in
        match begin_page catalog backend initial_mode with
        | None -> ()
        | Some page ->
            fanout.pending <-
              ( backend,
                { request_token; listing_token; search_token;
                  mode = page.mode; filter_mode; page } )
              :: fanout.pending;
            started := backend :: !started)
    workers;
  if !started <> [] then
    fanout.awaiting <- Some (request_token, search_token, mode);
  List.rev !started

(* Initial StateDbOnly page that errors or is empty falls
   back once to StoreDefault while the worker lives. *)
let should_fallback pending ~page_is_error ~page_is_empty
    ~worker_alive =
  pending.page.mode = State_db_only
  && pending.page.cursor = None && worker_alive
  && (page_is_error || page_is_empty)
