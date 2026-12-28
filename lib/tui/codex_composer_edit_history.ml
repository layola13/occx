(* Bounded composer undo/redo history for the complete
   composer-owned draft.  A textarea does not own pending
   paste payloads, image attachments, or mention targets;
   edit transactions here restore those together with
   visible text.  Committed snapshots share a byte budget;
   one pending snapshot has its own matching cap, so
   canceled commands cannot evict committed history.
   Upstream: codex-rs/tui/src/bottom_pane/chat_composer/
   edit_history.rs at 52baeae, whole body (17 residual
   declarations).  Instants are milliseconds.
   ococ overlap: lib/tui_input.ml editor undo shape;
   draft-wide snapshots are codex composer semantics. *)

let max_undo_steps = 64
let max_undo_bytes = 8 * 1024 * 1024

type edit_direction = Undo | Redo

type typing_edit =
  | Start
  | Replace_selection of int
  | Continue
  | Backspace_start
  | Backspace_continue of int

type text_element = {
  byte_range : int * int;
  placeholder : string option;
}

type mention_binding = { mention : string; path : string }

type composer_draft = {
  text : string;
  cursor : int;
  text_elements : text_element list;
  mention_ranges : (int * int) list;
  local_image_paths : string list;
  remote_image_urls : string list;
  mention_bindings : mention_binding list;
  pending_pastes : (string * string) list;
}

(* size_of TextElement (ByteRange + Option<String>) and
   Range<usize> on 64-bit upstream. *)
let text_element_bytes = 40
let range_bytes = 16

let history_bytes draft =
  let bytes =
    String.length draft.text
    + List.length draft.text_elements * text_element_bytes
    + List.length draft.mention_ranges * range_bytes
  in
  let bytes =
    List.fold_left
      (fun acc path -> acc + String.length path)
      bytes draft.local_image_paths
  in
  let bytes =
    List.fold_left
      (fun acc url -> acc + String.length url)
      bytes draft.remote_image_urls
  in
  let bytes =
    List.fold_left
      (fun acc binding ->
        acc + String.length binding.mention
        + String.length binding.path)
      bytes draft.mention_bindings
  in
  List.fold_left
    (fun acc (placeholder, pasted) ->
      acc + String.length placeholder + String.length pasted)
    bytes draft.pending_pastes

type edit_history = {
  mutable undo : composer_draft list; (* front .. back *)
  mutable redo : composer_draft list;
  mutable pending : composer_draft option;
  mutable typing : (int * int * int * int option) option;
  mutable typing_edit : typing_edit option;
  mutable backspace : (int * int) option;
}

let edit_history_default () =
  { undo = []; redo = []; pending = None; typing = None;
    typing_edit = None; backspace = None }

let trim history =
  let total_bytes () =
    List.fold_left
      (fun acc draft -> acc + history_bytes draft)
      0 (history.undo @ history.redo)
  in
  while
    List.length history.undo > max_undo_steps
    || total_bytes () > max_undo_bytes
  do
    match history.undo with
    | _ :: rest -> history.undo <- rest
    | [] -> (
        match history.redo with
        | _ :: rest -> history.redo <- rest
        | [] -> ())
  done

let pop_back = function
  | [] -> None
  | drafts ->
      let rec split acc = function
        | [ last ] -> (List.rev acc, last)
        | draft :: rest -> split (draft :: acc) rest
        | [] -> assert false
      in
      Some (split [] drafts)

let step history direction current =
  history.typing <- None;
  history.backspace <- None;
  let from, push_to =
    match direction with
    | Undo ->
        ( history.undo,
          fun draft -> history.redo <- history.redo @ [ draft ] )
    | Redo ->
        ( history.redo,
          fun draft -> history.undo <- history.undo @ [ draft ] )
  in
  match pop_back from with
  | None -> None
  | Some (rest, snapshot) ->
      (match direction with
       | Undo -> history.undo <- rest
       | Redo -> history.redo <- rest);
      let current = current () in
      if history_bytes current <= max_undo_bytes then
        push_to current
      else
        (match direction with
         | Undo -> history.redo <- []
         | Redo -> history.undo <- []);
      trim history;
      Some snapshot

type key_event = {
  code : [ `Enter | `Tab | `Char of char | `Other ];
  plain_text : bool;
  altgr : bool;
}

(* Composer facts and keymap predicates the methods read. *)
type host = {
  undo_enabled : bool;
  vim_enabled : bool;
  vim_normal_mode : bool;
  vim_operator_pending : bool;
  vim_query_present : bool;
  history_search_present : bool;
  popups_active : bool;
  paste_burst_active : bool;
  selection_range : (int * int) option;
  selected_remote_image_index : int option;
  current_cursor : int;
  current_text : string;
  snapshot_draft : unit -> composer_draft;
  composer_redo_pressed : key_event -> bool;
  composer_undo_pressed : key_event -> bool;
  vim_normal_redo_pressed : key_event -> bool;
  vim_normal_undo_pressed : key_event -> bool;
  insert_newline_pressed : key_event -> bool;
  delete_backward_pressed : key_event -> bool;
  delete_backward_word_pressed : key_event -> bool;
  movement_pressed : key_event -> bool;
  vim_normal_movement_pressed : key_event -> bool;
  wants_vim_search_key : key_event -> bool;
  keep_vim_undo_step : bool;
}

type effect =
  | Flush_pending_paste_burst
  | Close_popups
  | Restore_draft of composer_draft
  | Enter_vim_normal_mode
  | Clear_vim_last_change

let begin_edit_transaction host history =
  let visible_bytes = String.length host.current_text in
  let paste_bytes =
    List.fold_left
      (fun acc (placeholder, pasted) ->
        acc + String.length placeholder + String.length pasted)
      0
      (host.snapshot_draft ()).pending_pastes
  in
  if visible_bytes + paste_bytes > max_undo_bytes then
    (* EditHistory::default() *)
    { undo = []; redo = []; pending = None; typing = None;
      typing_edit = None; backspace = None }
  else
    let snapshot = host.snapshot_draft () in
    if history_bytes snapshot <= max_undo_bytes then (
      history.pending <- Some snapshot;
      trim history;
      history)
    else edit_history_default ()

let capture_startup_undo host history =
  let history = begin_edit_transaction host history in
  let pending = history.pending in
  history.pending <- None;
  (history, pending)

(* Make a draft transferred from the provisional startup
   composer undoable. *)
let record_startup_undo host history destination =
  if host.undo_enabled && not host.vim_enabled then (
    history.undo <- history.undo @ [ destination ];
    history.redo <- [];
    trim history)

let wants_edit_history_key host event =
  if host.history_search_present || host.vim_query_present then
    false
  else
    (host.undo_enabled && not host.vim_enabled
     && (host.composer_redo_pressed event
         || host.composer_undo_pressed event))
    || (host.vim_normal_mode && not host.vim_operator_pending
        && not host.popups_active
        && (host.vim_normal_redo_pressed event
            || host.vim_normal_undo_pressed event))

(* Commit an ordinary edit or a complete Vim command or
   insert session. *)
let finish_edit host history now_ms =
  if
    host.vim_enabled
    && ((not host.vim_normal_mode) || host.vim_operator_pending)
  then ()
  else if (not host.vim_enabled) && host.paste_burst_active then ()
  else
    let typing_edit = history.typing_edit in
    history.typing_edit <- None;
    match typing_edit with
    | Some (Backspace_continue previous) ->
        let cursor = host.current_cursor in
        history.backspace <-
          (if cursor < previous then Some (now_ms, cursor)
           else None)
    | Some Continue ->
        let cursor = host.current_cursor in
        history.typing <-
          (match history.typing with
           | Some (start, _, previous, selection)
             when cursor > previous ->
               Some (start, now_ms, cursor, selection)
           | _ -> None)
    | _ -> (
        match history.pending with
        | None -> ()
        | Some snapshot ->
            history.pending <- None;
            let unchanged =
              (not host.keep_vim_undo_step)
              && snapshot.text = host.current_text
              &&
              let current =
                { (host.snapshot_draft ()) with
                  cursor = snapshot.cursor }
              in
              snapshot = current
            in
            if unchanged then history.typing <- None
            else (
              history.redo <- [];
              history.undo <- history.undo @ [ snapshot ];
              history.backspace <-
                (match typing_edit with
                 | Some Backspace_start ->
                     Some (now_ms, host.current_cursor)
                 | _ -> None);
              history.typing <-
                (match typing_edit with
                 | Some Start ->
                     Some
                       (now_ms, now_ms, host.current_cursor, None)
                 | Some (Replace_selection start) ->
                     Some
                       ( now_ms, now_ms, host.current_cursor,
                         Some start )
                 | Some
                     ( Continue | Backspace_start
                     | Backspace_continue _ )
                 | None -> None);
              trim history))

(* Consume undo and redo even when their history is empty. *)
let handle_edit_history_key host history event now_ms =
  if not (wants_edit_history_key host event) then (false, [])
  else
    let normal = host.vim_normal_mode in
    let effects =
      if not normal then [ Flush_pending_paste_burst; Close_popups ]
      else []
    in
    finish_edit host history now_ms;
    let direction =
      if
        (normal && host.vim_normal_redo_pressed event)
        || ((not normal) && host.composer_redo_pressed event)
      then Redo
      else Undo
    in
    let snapshot = step history direction host.snapshot_draft in
    let effects =
      effects
      @ (match snapshot with
         | Some snapshot -> [ Restore_draft snapshot ]
         | None -> [])
      @ if normal then [ Enter_vim_normal_mode ] else []
    in
    (true, effects)

(* Group contiguous ordinary typing and backward-character
   deletions separately. *)
let begin_composer_key_edit host history event now_ms =
  if
    (not host.undo_enabled) || host.vim_enabled
    || host.history_search_present
    || wants_edit_history_key host event
  then (history, [])
  else
    let selection = host.selection_range in
    let typing =
      (event.plain_text
       || (match event.code with `Char _ -> event.altgr | _ -> false))
      && not (host.insert_newline_pressed event)
      && not (host.delete_backward_word_pressed event)
    in
    let effects, history =
      if
        (not typing)
        && event.code <> `Enter && event.code <> `Tab
        && host.paste_burst_active
      then (
        finish_edit host history now_ms;
        ([ Flush_pending_paste_burst ], history))
      else ([], history)
    in
    if history.pending <> None || history.typing_edit <> None then
      (history, effects)
    else
      let previous_backspace = history.backspace in
      history.backspace <- None;
      if
        host.delete_backward_pressed event
        && not (host.delete_backward_word_pressed event)
        && selection = None && not host.popups_active
        && host.selected_remote_image_index = None
      then (
        history.typing <- None;
        match previous_backspace with
        | Some (last, cursor)
          when now_ms - last < 500 && cursor = host.current_cursor ->
            history.typing_edit <-
              Some (Backspace_continue host.current_cursor);
            (history, effects)
        | _ ->
            history.typing_edit <- Some Backspace_start;
            (begin_edit_transaction host history, effects))
      else if host.movement_pressed event then (
        history.typing <- None;
        (history, effects))
      else if
        typing && selection = None && not host.popups_active
        &&
        match history.typing with
        | Some (start, last, cursor, _) ->
            now_ms - start < 1000 && now_ms - last < 500
            && cursor = host.current_cursor
        | None -> false
      then (
        history.typing_edit <- Some Continue;
        (history, effects))
      else (
        history.typing_edit <-
          (if typing then
             Some
               (match selection with
                | None -> Start
                | Some (range_start, _) ->
                    Replace_selection range_start)
           else None);
        (begin_edit_transaction host history, effects))

(* Once buffered keys are classified as a paste, separate
   them from preceding typing. *)
let begin_detected_paste_edit host history =
  if host.undo_enabled && not host.vim_enabled then (
    history.typing_edit <- None;
    history.typing <- None;
    begin_edit_transaction host history)
  else history

(* Reuse the pre-selection draft if the retroactive prefix
   began with a replacement. *)
let begin_retroactive_paste_edit host history start =
  let replacement =
    host.undo_enabled && not host.vim_enabled
    &&
    match history.typing with
    | Some (_, _, _, selection) -> selection = Some start
    | None -> false
  in
  if replacement then
    match pop_back history.undo with
    | Some (rest, snapshot) ->
        history.undo <- rest;
        history.pending <- Some snapshot;
        history.typing_edit <- None;
        history.typing <- None;
        history
    | None -> begin_detected_paste_edit host history
  else begin_detected_paste_edit host history

(* A separator can promote a held character or extend an
   already detected paste. *)
let begin_promoted_paste_edit host history =
  if host.undo_enabled && not host.vim_enabled then (
    history.typing_edit <- None;
    history.typing <- None;
    if history.pending = None then
      begin_edit_transaction host history
    else history)
  else history

(* Snapshot only keys that can begin or complete a Vim edit
   transaction. *)
let begin_vim_edit host history event =
  if
    (not host.vim_enabled) || history.pending <> None
    || host.vim_operator_pending
  then history
  else if
    host.vim_normal_mode
    && (host.vim_normal_movement_pressed event
        || host.wants_vim_search_key event)
  then history
  else begin_edit_transaction host history

(* Start one standalone draft edit without splitting an
   active Vim command. *)
let begin_direct_edit host history =
  if
    ((not host.undo_enabled) && not host.vim_enabled)
    || host.vim_operator_pending || history.pending <> None
    || history.typing_edit <> None || host.history_search_present
  then (history, false, [])
  else (
    history.typing <- None;
    history.backspace <- None;
    let history = begin_edit_transaction host history in
    if history.pending = None then (history, false, [])
    else
      ( history, true,
        if host.vim_enabled then [ Clear_vim_last_change ] else [] ))
