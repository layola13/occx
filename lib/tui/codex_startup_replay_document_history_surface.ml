(* Startup terminal-input replay filtering, transcript
   document rendering, history-page application and native
   scrollback queueing surface.  Upstream:
   terminal_capabilities/terminal_probe/startup_replay.rs
   (8 residual declarations), transcript_view/document.rs
   (8), app/history_page_view.rs (7) and
   app/native_history.rs (7) non-test bodies at 52baeae.
   Host terminal/cell effects are explicit plans; byte
   framing and queue rules follow upstream.  ococ overlap:
   mini scrollback shapes registered only; probe replay
   and document policy are codex surface. *)

(* Upstream declarations transcribed: MAX_REPLAYED_OSC_BYTES, pending_color_replies,
   complete_color_frame_end, StartupInput, parse_startup_input,
   PASTE_START, PASTE_END, KITTY_REPLY, DocumentPosition,
   DocumentTarget, source_highlight, document_position,
   restore_document_position, render_document,
   paint_document_scroll_indicators, document_has_rows_below,
   history_page_target, remove_hidden_review_cells, insert_older_page,
   remove_hidden_prompts, prepend_older_transcript_cells,
   history_prefix_len, hidden_transcript_indices, CELLS_PER_FRAME,
   PendingCell, live_mcp_rows, take_printed_sources,
   defer_command_result, replayable_cells, flush_native_history *)

(* ---- terminal_probe/startup_replay.rs ---- *)

let max_replayed_osc_bytes = 1024
let paste_start = "\x1b[200~"
let paste_end = "\x1b[201~"
let kitty_reply = "\x1b_Gi=31;"

let starts_with_at input cursor prefix =
  let n = String.length prefix in
  cursor + n <= String.length input
  && String.sub input cursor n = prefix

(* complete_color_frame_end: BEL or ST terminates within
   the 1024-byte bound; Ctrl-C/D abort the frame. *)
let complete_color_frame_end input =
  let limit = min (String.length input) max_replayed_osc_bytes in
  let rec go i =
    if i >= limit then None
    else
      match input.[i] with
      | '\x07' -> Some (i + 1)
      | '\x03' | '\x04' -> None
      | '\x1b' ->
          if i + 1 < limit && input.[i + 1] = '\\' then Some (i + 2)
          else None
      | _ -> go (i + 1)
  in
  go 2

type pending_color_replies = {
  pcr_foreground : bool;
  pcr_background : bool;
}

(* pending_color_replies tracks completed OSC 10/11 frames
   separately from RGB values; paste content is never a
   reply. *)
let pending_color_replies input =
  let rec go cursor inside_paste pending =
    if cursor >= String.length input then pending
    else if inside_paste then
      if starts_with_at input cursor paste_end then
        go (cursor + 6) false pending
      else go (cursor + 1) true pending
    else if starts_with_at input cursor paste_start then
      go (cursor + 6) true pending
    else if starts_with_at input cursor "\x1b]" then
      let rest =
        String.sub input cursor (String.length input - cursor)
      in
      (match complete_color_frame_end rest with
       | Some frame_end ->
           let pending =
             if starts_with_at input cursor "\x1b]10;" then
               { pending with pcr_foreground = false }
             else if starts_with_at input cursor "\x1b]11;" then
               { pending with pcr_background = false }
             else pending
           in
           go (cursor + frame_end) false pending
       | None -> go (cursor + 1) false pending)
    else go (cursor + 1) false pending
  in
  go 0 false { pcr_foreground = true; pcr_background = true }

type startup_input = {
  si_replay : string;
  si_kitty_graphics : bool;
  si_implicit_bidi : bool option;
  si_pending_color_replies : pending_color_replies;
}

(* parse_startup_input: typeahead is preserved; alternate-
   scroll reports (11 bytes), DECRPM bidi replies (0
   unrecognized, 1/3 set, 2/4 reset), Kitty graphics
   replies and complete OSC replies are consumed; color
   replies inside paste are consumed too; bounded
   incomplete OSC prefixes stay parser-framed in replay. *)
let parse_startup_input input ~probe_kitty_graphics ~probe_bidi
    ~alternate_scroll_report ~osc_payload_end ~parse_osc_color =
  let pending = ref (pending_color_replies input) in
  let replay = Buffer.create (String.length input) in
  let kitty_graphics = ref false in
  let implicit_bidi = ref None in
  let inside_paste = ref false in
  let cursor = ref 0 in
  let len = String.length input in
  while !cursor < len do
    let at = !cursor in
    if
      at + 11 <= len
      && alternate_scroll_report (String.sub input at 11)
    then cursor := at + 11
    else if
      probe_bidi && at + 7 <= len
      && String.sub input at 4 = "\x1b[8;"
      && input.[at + 4] >= '0' && input.[at + 4] <= '4'
      && input.[at + 5] = '$' && input.[at + 6] = 'y'
    then begin
      let mode = input.[at + 4] in
      implicit_bidi :=
        if mode = '0' then None
        else Some (mode = '1' || mode = '3');
      cursor := at + 7
    end
    else if !inside_paste then begin
      if starts_with_at input at paste_end then begin
        Buffer.add_string replay paste_end;
        cursor := at + 6;
        inside_paste := false
      end
      else
        let slot =
          if starts_with_at input at "\x1b]10;" then Some 10
          else if starts_with_at input at "\x1b]11;" then Some 11
          else None
        in
        let consumed =
          match slot with
          | None -> None
          | Some slot ->
              let window =
                String.sub input (at + 2)
                  (min len (at + max_replayed_osc_bytes) - at - 2)
              in
              (match osc_payload_end window with
               | None -> None
               | Some (payload_end, terminator_len) ->
                   let response_len =
                     2 + payload_end + terminator_len
                   in
                   let response =
                     String.sub input at response_len
                   in
                   let contains_paste_end =
                     let rec find i =
                       i + 6 <= response_len
                       && (String.sub response i 6 = paste_end
                           || find (i + 1))
                     in
                     find 0
                   in
                   if contains_paste_end
                      || not (parse_osc_color response slot)
                   then None
                   else Some (slot, response_len))
        in
        match consumed with
        | Some (slot, response_len) ->
            pending :=
              if slot = 10 then
                { !pending with pcr_foreground = false }
              else { !pending with pcr_background = false };
            cursor := at + response_len
        | None ->
            Buffer.add_char replay input.[at];
            cursor := at + 1
    end
    else if starts_with_at input at paste_start then begin
      Buffer.add_string replay paste_start;
      cursor := at + 6;
      inside_paste := true
    end
    else if probe_kitty_graphics
            && starts_with_at input at kitty_reply
    then begin
      let message_start = at + String.length kitty_reply in
      let rec find_end i =
        if i >= len then None
        else
          let code = Char.code input.[i] in
          if code < 0x20 || code > 0x7e then Some i
          else find_end (i + 1)
      in
      match find_end message_start with
      | Some message_end
        when starts_with_at input message_end "\x1b\\" ->
          kitty_graphics :=
            String.sub input message_start
              (message_end - message_start)
            = "OK";
          cursor := message_end + 2
      | _ ->
          Buffer.add_char replay input.[at];
          cursor := at + 1
    end
    else if starts_with_at input at "\x1b]" then begin
      let window = String.sub input (at + 2) (len - at - 2) in
      match osc_payload_end window with
      | Some (payload_end, terminator_len) ->
          cursor := at + 2 + payload_end + terminator_len
      | None ->
          let stop = min len (at + max_replayed_osc_bytes) in
          Buffer.add_string replay (String.sub input at (stop - at));
          cursor := len
    end
    else begin
      Buffer.add_char replay input.[at];
      cursor := at + 1
    end
  done;
  { si_replay = Buffer.contents replay;
    si_kitty_graphics = !kitty_graphics;
    si_implicit_bidi = !implicit_bidi;
    si_pending_color_replies = !pending }

(* ---- transcript_view/document.rs ---- *)

(* DocumentPosition retains the offset, not old cells: a
   document can be replaced on disk. *)
type document_position = { dp_anchor_index : int option }

type document_target = {
  dt_first_line : int;
  dt_last_line : int;
  dt_offset : int;
  dt_mark_column : bool;
}

(* source_highlight: reported background wins; otherwise
   the syntax theme canvas pairs with its text color; a
   reset background falls back to selection style. *)
let source_highlight ~reported_bg ~theme_bg ~theme_fg
    ~style_bg_is_reset =
  let background, foreground =
    match reported_bg with
    | Some _ -> (reported_bg, None)
    | None -> (theme_bg, theme_fg)
  in
  if style_bg_is_reset then (`Selection_style, None)
  else (`User_message_style background, foreground)

(* document_position / restore_document_position: a
   reading anchor rekeys to the replacement cell; anything
   else jumps to latest. *)
let document_position anchor_index =
  { dp_anchor_index = anchor_index }

let restore_document_position position ~cell_count =
  match position.dp_anchor_index with
  | Some index when index < cell_count -> `Reading index
  | _ -> `Jump_to_latest

(* render_document gutter: line numbers only when digits
   exist and width exceeds 40+digits; numbers paint only
   on rows starting a logical line. *)
let document_gutter ~line_count ~area_width =
  let digits =
    if line_count <= 0 then 0
    else String.length (string_of_int line_count)
  in
  if digits > 0 && area_width > 40 + digits then digits + 1 else 0

let document_line_at ~line_starts ~offset =
  List.fold_left
    (fun count start -> if start <= offset then count + 1 else count)
    0 line_starts

(* Highlight covers first..=last lines; the column mark
   reverses one cell on the target row. *)
let document_highlight_decision target ~line ~row_matches
    ~column_in_bounds =
  let in_range =
    line >= target.dt_first_line && line <= target.dt_last_line
  in
  ( in_range,
    in_range && target.dt_mark_column
    && line = target.dt_first_line && row_matches
    && column_in_bounds )

(* paint_document_scroll_indicators needs 2 rows and 3
   columns; rendered rows decide, never remeasuring the
   final chunk. *)
let paint_document_scroll_indicators_plan ~height ~width ~above
    ~below =
  if height < 2 || width < 3 then []
  else
    (if above then [ ("\xe2\x86\x91", `Top) ] else [])
    @ if below then [ ("\xe2\x86\x93", `Bottom) ] else []

(* document_has_rows_below *)
let document_has_rows_below ~last_row ~last_row_count ~last_index
    ~cell_count =
  match (last_row, last_index) with
  | Some row, Some index ->
      row + 1 < last_row_count || index + 1 < cell_count
  | _ -> false

(* ---- app/history_page_view.rs ---- *)

(* history_page_target: a page can outlive its owner; only
   the displayed owner shares the terminal overlay. *)
let history_page_target ~view_exists ~shown =
  if not view_exists then None
  else Some (if shown then `View_and_overlay else `View_only)

(* remove_hidden_review_cells: empty hidden set is a no-op;
   removal that cancels browsing on the displayed thread
   closes the transcript overlay. *)
let remove_hidden_review_cells_plan ~hidden_empty ~removed
    ~displayed =
  if hidden_empty then `No_op
  else if removed && displayed then `Close_transcript_overlay
  else `Removed_quietly

(* insert_older_page: split images splice first, then the
   page prepends, activity groups join, has_older records;
   backtrack at the oldest prompt with no older page
   cancels with guidance. *)
let insert_older_page_plan ~split_images ~has_older
    ~backtrack_active ~at_oldest ~select_mode =
  [ (if split_images then `Splice_split_images else `No_split);
    `Prepend_page; `History_page_loaded; `Join_activity_group;
    `Record_has_older ]
  @ if backtrack_active && at_oldest && not has_older then
      [ `Cancel_browsing_info ]
    else if backtrack_active then
      [ `Update_backtrack_selection ]
      @ if (not has_older) && not select_mode then
          [ `Cancel_beginning ]
        else []
    else []

let no_previous_message_info = "No previous message to edit."

(* remove_hidden_prompts backtrack adjustment: removing
   the selected prompt cancels browsing; otherwise the
   selection index shifts by removed visible users above
   it. *)
let remove_hidden_prompts_plan ~indices_empty ~backtrack_active
    ~selected_removed =
  if indices_empty then `No_op
  else if backtrack_active && selected_removed then
    `Cancel_browsing_then_remove
  else `Shift_selection_then_remove

(* prepend_older_transcript_cells keeps session headers
   and backtrack selection: MAX (oldest) becomes the last
   added prompt, otherwise the index grows by added
   prompts. *)
let prepend_backtrack_index ~active ~nth ~added_prompts =
  if not active then nth
  else if nth = max_int then
    if added_prompts = 0 then max_int else added_prompts - 1
  else nth + added_prompts

(* history_prefix_len: after the last session prefix cell *)
let history_prefix_len is_prefix cells =
  let rec go index best = function
    | [] -> best
    | cell :: rest ->
        go (index + 1)
          (if is_prefix cell then index + 1 else best)
          rest
  in
  go 0 0 cells

(* hidden_transcript_indices matches repeated user
   messages newest-to-oldest so identical visible prompts
   stay distinct; each match truncates the persisted list. *)
let hidden_transcript_indices ~cells ~persisted =
  let persisted = ref persisted in
  let indices = ref [] in
  let indexed =
    List.mapi (fun i cell -> (i, cell)) cells |> List.rev
  in
  List.iter
    (fun (index, cell) ->
      let rec rposition i = function
        | [] -> None
        | (_, projected) :: rest ->
            if projected = cell then Some i
            else rposition (i + 1) rest
      in
      let reversed = List.rev !persisted in
      match rposition 0 reversed with
      | None -> ()
      | Some from_end ->
          let position =
            List.length !persisted - 1 - from_end
          in
          let hidden, _ = List.nth !persisted position in
          if hidden then indices := index :: !indices;
          persisted :=
            List.filteri (fun i _ -> i < position) !persisted)
    indexed;
  !indices

(* ---- app/native_history.rs ---- *)

let cells_per_frame = 32

type pending_cell = {
  pc_appended_result : bool;
  pc_source : string;
  pc_owner : string;
  pc_owner_alive : bool;
  pc_pending_tool : bool;
  pc_interrupted_sources : string list option;
}

(* live_mcp_rows keeps displaced MCP rows in the editable
   viewport until final output prints in order *)
let live_mcp_rows pending =
  List.filter
    (fun entry ->
      entry.pc_source = "ActiveMcpCalls"
      || entry.pc_source = "McpToolCallCell")
    pending

(* take_printed_sources retires a corrected fragment's
   queued output and returns its printed prefix; an
   unknown owner returns the cell itself. *)
let take_printed_sources pending ~owner ~cell =
  match
    List.find_opt (fun entry -> entry.pc_owner = owner) pending
  with
  | None -> (pending, [ cell ])
  | Some next ->
      let sources =
        Option.value next.pc_interrupted_sources ~default:[]
      in
      let rec take = function
        | [] -> []
        | source :: rest ->
            if source = next.pc_source then []
            else source :: take rest
      in
      ( List.filter (fun entry -> entry.pc_owner <> owner) pending,
        take sources )

(* defer_command_result: a printed launch owns the result
   even when later entries delay emission; empty queue
   prints immediately. *)
let defer_command_result_decision ~queue_empty =
  not queue_empty

(* replayable_cells: historical in-progress records are
   not live blockers; only queued pending-tool owners hold
   replay. *)
let replayable_end ~cells ~pending =
  let blocker =
    List.find_opt
      (fun entry -> entry.pc_owner_alive && entry.pc_pending_tool)
      pending
  in
  match blocker with
  | None -> List.length cells
  | Some entry ->
      let rec find i = function
        | [] -> List.length cells
        | cell :: rest ->
            if cell = entry.pc_owner then i else find (i + 1) rest
      in
      find 0 cells

(* flush_native_history: owned screen or overlay never
   queues terminal output; dead owners drop, pending tools
   block, at most 32 cells per frame, a non-blocking front
   schedules another frame. *)
let flush_native_history_plan ~owned_screen ~overlay ~pending =
  if owned_screen || overlay then `Skip
  else
    let rec take ready = function
      | [] -> (List.rev ready, [])
      | entry :: rest ->
          if not entry.pc_owner_alive then take ready rest
          else if List.length ready = cells_per_frame
                  || entry.pc_pending_tool
          then (List.rev ready, entry :: rest)
          else take (entry :: ready) rest
    in
    let ready, remaining = take [] pending in
    let schedule =
      match remaining with
      | entry :: _ -> not entry.pc_pending_tool
      | [] -> false
    in
    `Flush (List.length ready, schedule)
