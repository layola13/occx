(* Resume picker archive/restore state machine and
   transcript preview loading bounds.
   Upstream: resume_picker/archive.rs (6 residual) and
   resume_picker_transcript_preview.rs (9) at 52baeae.
   Host effects (loader requests, frame requests) are
   returned as data.  ococ overlap: lib/mini.ml session
   scan; archive/preview rules are codex. *)

type archive_state =
  | Idle
  | Pending of { backend_id : string; thread_id : string }
  | Restoring of { thread_id : string }

type picker_row = {
  backend_id : string option;
  thread_id : string option;
  seen_key : string;
}

type archive_host = {
  mutable action : string; (* resume | fork *)
  mutable status : string; (* active | archived *)
  mutable archive_state : archive_state;
  mutable rows : picker_row list;
  mutable selected : int;
  mutable inline_error : string option;
  mutable backend_id : string;
  mutable launch_current : (string * string) option;
  mutable query : string;
  mutable has_next_cursor : bool;
  mutable reached_scan_cap : bool;
  mutable search_active : bool;
  mutable expanded : (string * string) option;
  mutable previews : (string * string) list;
  mutable transcript_cells : (string * string) list;
  mutable pending_transcript_open : (string * string) option;
  mutable chord_cancelled : bool;
}

type archive_effect =
  | Request_frame
  | Send_archive of string * string
  | Send_unarchive of string * string
  | Cancel_transcript_load
  | Start_search_load

(* Ctrl-A archive only in resume/active, when the key is
   not remapped in the list keymap or a chord prefix. *)
let archive_shortcut_available host ~ctrl_a_bound ~ctrl_a_chord_prefix =
  host.action = "resume" && host.status <> "archived"
  && not ctrl_a_bound && not ctrl_a_chord_prefix

let request_archive_for_selected_session host =
  if host.archive_state <> Idle then []
  else
    match List.nth_opt host.rows host.selected with
    | None -> []
    | Some row -> (
        match row.thread_id with
        | None ->
            host.inline_error <-
              Some "Selected session does not have a thread ID.";
            [ Request_frame ]
        | Some thread_id ->
            let backend_id =
              Option.value row.backend_id ~default:host.backend_id
            in
            if host.launch_current = Some (backend_id, thread_id) then begin
              host.inline_error <-
                Some
                  "Use /archive to archive the current session and exit.";
              [ Request_frame ]
            end
            else begin
              host.archive_state <-
                Pending { backend_id; thread_id };
              [ Request_frame; Send_archive (backend_id, thread_id) ]
            end)

(* Archive completion: stale results ignored; the row is
   removed (seen-key tombstone stays with the caller),
   preview/expanded/transcript state for it cleared,
   selection follows the previously selected row, and an
   emptied search with more pages resumes loading. *)
let handle_archive_result host backend_id thread_id result =
  if
    host.archive_state
    <> Pending { backend_id; thread_id }
  then []
  else begin
    host.chord_cancelled <- true;
    host.archive_state <- Idle;
    match result with
    | Error error ->
        host.inline_error <-
          Some (Printf.sprintf "Failed to archive session: %s" error);
        [ Request_frame ]
    | Ok () ->
        let is_archived (row : picker_row) =
          ( Option.value row.backend_id ~default:host.backend_id,
            row.thread_id )
          = (backend_id, Some thread_id)
        in
        let selected_key =
          match List.nth_opt host.rows host.selected with
          | Some row when not (is_archived row) ->
              Some
                ( Option.value row.backend_id ~default:host.backend_id,
                  row.seen_key )
          | _ -> None
        in
        host.rows <- List.filter (fun (row : picker_row) -> not (is_archived row)) host.rows;
        let key = (backend_id, thread_id) in
        host.previews <- List.filter (fun k -> k <> key) host.previews;
        if host.expanded = Some key then host.expanded <- None;
        host.transcript_cells <-
          List.filter (fun k -> k <> key) host.transcript_cells;
        let effects = ref [] in
        if host.pending_transcript_open = Some key then begin
          host.pending_transcript_open <- None;
          effects := Cancel_transcript_load :: !effects
        end;
        host.inline_error <- None;
        (match selected_key with
         | Some selected_key ->
             let rec find i = function
               | [] -> ()
               | (row : picker_row) :: rest ->
                   if
                     ( Option.value row.backend_id
                         ~default:host.backend_id,
                       row.seen_key )
                     = selected_key
                   then host.selected <- i
                   else find (i + 1) rest
             in
             find 0 host.rows
         | None -> ());
        if host.selected >= List.length host.rows then
          host.selected <- max 0 (List.length host.rows - 1);
        if
          host.rows = [] && host.query <> "" && host.has_next_cursor
          && not host.reached_scan_cap && not host.search_active
        then begin
          host.search_active <- true;
          effects := Start_search_load :: !effects
        end;
        List.rev !effects
  end

let request_unarchive host thread_id backend_id =
  if host.archive_state <> Idle then []
  else begin
    host.archive_state <- Restoring { thread_id };
    [ Request_frame; Send_unarchive (backend_id, thread_id) ]
  end

let handle_unarchive_result host thread_id result =
  if host.archive_state <> Restoring { thread_id } then (None, [])
  else begin
    host.chord_cancelled <- true;
    host.archive_state <- Idle;
    match result with
    | Ok target -> (Some target, [])
    | Error error ->
        host.inline_error <-
          Some
            (Printf.sprintf "Failed to restore archived session: %s"
               error);
        (None, [ Request_frame ])
  end

(* ---- transcript preview ---- *)

let max_transcript_preview_lines = 6
let transcript_preview_items_page_size = 6
let max_legacy_transcript_preview_scan_bytes = 1024 * 1024

type preview_speaker = User | Assistant

type transcript_preview_line = {
  speaker : preview_speaker;
  text : string;
}

let trim text =
  let n = String.length text in
  let rec start i =
    if i < n && List.mem text.[i] [ ' '; '\t'; '\r' ] then start (i + 1)
    else i
  in
  let rec stop i =
    if i > 0 && List.mem text.[i - 1] [ ' '; '\t'; '\r' ] then
      stop (i - 1)
    else i
  in
  let s = start 0 and e = stop n in
  if s >= e then "" else String.sub text s (e - s)

(* Append a message's newest nonblank lines (newest
   first) up to the preview cap; assistant text passes
   through the caller's markdown/visualization rewrite. *)
let append_transcript_preview_text lines speaker text ~rewrite_assistant =
  let text =
    match speaker with
    | User -> text
    | Assistant -> rewrite_assistant text
  in
  let remaining = max_transcript_preview_lines - List.length lines in
  if remaining <= 0 then lines
  else
    let fresh =
      String.split_on_char '\n' text
      |> List.rev
      |> List.map trim
      |> List.filter (fun line -> line <> "")
      |> List.filteri (fun i _ -> i < remaining)
      |> List.map (fun text -> { speaker; text })
    in
    lines @ fresh

type preview_item =
  | User_message of string
  | Agent_message of string
  | Other_item

(* Items arrive newest-first; stop at the cap. *)
let append_transcript_preview_lines lines items ~rewrite_assistant =
  List.fold_left
    (fun lines item ->
      if List.length lines >= max_transcript_preview_lines then lines
      else
        match item with
        | User_message text ->
            append_transcript_preview_text lines User text
              ~rewrite_assistant
        | Agent_message text ->
            append_transcript_preview_text lines Assistant text
              ~rewrite_assistant
        | Other_item -> lines)
    lines items

(* Bounded rollout tail reader: seeks before the minimum
   offset fail with UnexpectedEof so the caller falls
   back instead of trusting a partial scan. *)
type bounded_rollout_tail_reader = {
  file_len : int;
  minimum_offset : int;
  mutable position : int;
}

let bounded_reader_new file_len =
  { file_len;
    minimum_offset =
      max 0 (file_len - max_legacy_transcript_preview_scan_bytes);
    position = file_len }

type seek_from = Start of int | End of int | Current of int

let seek reader position =
  let offset =
    match position with
    | Start n -> n
    | End n -> reader.file_len + n
    | Current n -> reader.position + n
  in
  if offset < reader.minimum_offset then
    Error "legacy transcript preview exceeded its scan budget"
  else begin
    reader.position <- offset;
    Ok offset
  end

type legacy_event =
  | Rolled_back
  | User_event of string
  | Agent_event of string
  | Other_event
  | Unparsed

(* Scan newest-first legacy events; a rollback anywhere
   in the scanned tail makes completeness unprovable
   (None), as does exceeding the byte budget. *)
let scan_legacy_transcript_preview ~file_len events
    ~rewrite_assistant =
  let reader = bounded_reader_new file_len in
  ignore reader;
  let rec go lines = function
    | [] -> Some lines
    | _ when List.length lines >= max_transcript_preview_lines ->
        Some lines
    | Rolled_back :: _ -> None
    | Unparsed :: rest -> go lines rest
    | Other_event :: rest -> go lines rest
    | User_event text :: rest ->
        go
          (append_transcript_preview_text lines User text
             ~rewrite_assistant)
          rest
    | Agent_event text :: rest ->
        go
          (append_transcript_preview_text lines Assistant text
             ~rewrite_assistant)
          rest
  in
  go [] events

(* Paginated loading plan: first page is preview-sized,
   later pages use the history page limit, total scanned
   items bounded, repeated cursors stop the loop. *)
let preview_page_size ~is_first ~remaining ~history_page_limit =
  let size =
    if is_first then transcript_preview_items_page_size
    else history_page_limit
  in
  min size remaining

type preview_load_plan = {
  mutable cursor : string option;
  mutable seen_cursors : string list;
  mutable scanned_items : int;
  mutable lines : transcript_preview_line list;
}

(* One page step; returns whether to continue. *)
let load_transcript_preview_step plan ~page_items ~next_cursor
    ~scan_limit ~rewrite_assistant =
  let remaining = max 0 (scan_limit - plan.scanned_items) in
  let items = List.filteri (fun i _ -> i < remaining) page_items in
  plan.scanned_items <- plan.scanned_items + List.length page_items;
  plan.lines <-
    append_transcript_preview_lines plan.lines items ~rewrite_assistant;
  if
    List.length plan.lines >= max_transcript_preview_lines
    || plan.scanned_items >= scan_limit
  then false
  else
    match next_cursor with
    | Some cursor when not (List.mem cursor plan.seen_cursors) ->
        plan.seen_cursors <- cursor :: plan.seen_cursors;
        plan.cursor <- Some cursor;
        true
    | _ -> false

let finish_preview lines = List.rev lines
