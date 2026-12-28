(* Transcript-view input/selection/copy decision state
   (tui support round six B, 2026-12-27).  Semantic 1:1
   decision surfaces for upstream transcript_view
   input/selection/copy_mode/follow_control/
   copy_on_select/right_click_copy/mutations tests.
   Fail-open first: a link never opens after a drag,
   scroll or release elsewhere; a selection is cleared
   only by confirmed delivery of that same selection;
   empty selections never copy; hidden follow control
   never consumes clicks; regrouping/hydration never
   fabricates unseen activity; executable/document
   links are never painted as terminal file links.
   Registered unwired gap: the live transcript loop
   does not yet delegate here (pin/live dual count:
   pins cover decision surfaces, live delegation 0).
   ococ overlap registered only; no replacement. *)

type unit_kind = Char_unit | Word_unit | Line_unit

type action =
  | No_action
  | Changed
  | Open_link of string
  | Open_document of string
  | Copy of string
  | Copy_and_follow of string
  | Copy_on_select of string
  | Return_to_owner

type copy_status = Pending | Confirmed | Failed

(* --- fractional mouse scroll --- *)

(* One wheel event at [speed] rows/event; returns whole
   rows moved and the carried fractional remainder.
   Decimal speeds preserve whole rows exactly over a
   run because the remainder is never dropped. *)
(* Accumulated in milli-rows so decimal speeds such as
   0.1/0.3 preserve whole rows exactly over a run;
   binary float remainders drift below the row. *)
let scroll_event ~speed ~remainder ~direction =
  let step =
    int_of_float (Float.round (speed *. 1000.0)) * direction
  in
  let total = remainder + step in
  let rows = total / 1000 in
  (rows, total - (rows * 1000))

let scroll_run ~speed ~direction events =
  let rec go remainder moved = function
    | 0 -> (moved, remainder)
    | n ->
        let rows, remainder =
          scroll_event ~speed ~remainder ~direction
        in
        go remainder (moved + rows) (n - 1)
  in
  go 0 0 events

(* Following pauses only once a whole row actually
   moves; a no-op scroll keeps following. *)
let following_after_scroll ~following ~rows_moved =
  if rows_moved = 0 then following else false

(* --- selection text over painted lines --- *)

let is_word_char c =
  (c >= 'a' && c <= 'z')
  || (c >= 'A' && c <= 'Z')
  || (c >= '0' && c <= '9')
  || c = '_'

let expand_word line col =
  let n = String.length line in
  let col = max 0 (min col (max 0 (n - 1))) in
  if n = 0 || not (is_word_char line.[col]) then (col, col)
  else
    let rec left i =
      if i > 0 && is_word_char line.[i - 1] then left (i - 1)
      else i
    in
    let rec right i =
      if i < n && is_word_char line.[i] then right (i + 1)
      else i
    in
    (left col, right col)

(* Selected text between two (row, col) endpoints over
   [lines]; endpoints may be in either order.  Word and
   line units expand both ends and keep that unit when
   the drag direction changes.  Hard breaks join with
   a newline; a selection ending at a line start after
   a break keeps the trailing newline. *)
let selected_text lines (r1, c1) (r2, c2) unit =
  let arr = Array.of_list lines in
  let n = Array.length arr in
  if n = 0 then None
  else
    let clamp_row r = max 0 (min r (n - 1)) in
    let (ra, ca), (rb, cb) =
      if (r1, c1) <= (r2, c2) then
        ((clamp_row r1, c1), (clamp_row r2, c2))
      else ((clamp_row r2, c2), (clamp_row r1, c1))
    in
    let expand row col is_start =
      match unit with
      | Char_unit -> col
      | Line_unit ->
          if is_start then 0 else String.length arr.(row)
      | Word_unit ->
          let lo, hi = expand_word arr.(row) col in
          if is_start then lo else hi
    in
    let ca = expand ra ca true in
    let cb = expand rb cb false in
    let ca = max 0 (min ca (String.length arr.(ra))) in
    let cb = max 0 (min cb (String.length arr.(rb))) in
    if ra = rb then
      if cb <= ca then None
      else Some (String.sub arr.(ra) ca (cb - ca))
    else
      let parts = ref [] in
      for r = rb downto ra do
        let line = arr.(r) in
        let lo = if r = ra then ca else 0 in
        let hi =
          if r = rb then cb else String.length line
        in
        parts :=
          String.sub line lo (max 0 (hi - lo)) :: !parts
      done;
      Some (String.concat "\n" !parts)

(* Shift-click extends the anchored unit selection to
   the clicked word/line in either direction; clicking
   the anchor unit itself clears back to it. *)
let shift_extend lines anchor_row anchor_col click_row
    click_col unit =
  selected_text lines (anchor_row, anchor_col)
    (click_row, click_col) unit

(* Keyboard selection moves by grapheme, never splitting
   a cluster, and keeps its desired column across short
   lines. *)
let grapheme_step text offset direction =
  if direction >= 0 then
    Codex_textarea.grapheme_next text offset
  else Codex_textarea.grapheme_prev text offset

let column_after_vertical ~desired_column ~line_length =
  min desired_column line_length

type arrow_kind = Plain | Shift | Modified
type key_phase = Press | Repeat | Release

(* Plain/shift arrows move on press and repeat;
   modified arrows end the selection and return input
   to the owner; released arrows preserve everything. *)
let arrow_decision ~kind ~phase =
  match phase with
  | Release -> `Preserve
  | Press | Repeat -> (
      match kind with
      | Plain | Shift -> `Move
      | Modified -> `End_and_return)

(* --- link activation --- *)

(* Ordinary click opens on release only if the press
   stayed a click: no drag (that selects text), no
   scroll, release on the same link, and the mouse is
   not in selection mode.  Modified clicks open
   immediately on press. *)
let link_click ~modified ~dragged ~scrolled
    ~released_on_link ~selection_mouse url =
  if selection_mouse then No_action
  else if modified then Open_link url
  else if dragged || scrolled || not released_on_link then
    No_action
  else Open_link url

(* Hover highlights exactly the hovered occurrence of a
   wrapped link, never a twin occurrence. *)
let hover_occurrence occurrences hovered_index =
  List.nth_opt occurrences hovered_index

(* Select-mode Enter opens the keyboard-cursor link
   unless text is marked, in which case it copies;
   Enter on an empty selection is swallowed, never
   reaching the composer. *)
let select_enter ~marked_text ~cursor_link =
  match marked_text with
  | Some text when text <> "" -> Copy_and_follow text
  | _ -> (
      match cursor_link with
      | Some url -> Open_link url
      | None -> No_action)

(* --- document / file links --- *)

let extension_of path =
  let base =
    match String.rindex_opt path '/' with
    | Some i ->
        String.sub path (i + 1) (String.length path - i - 1)
    | None -> path
  in
  match String.rindex_opt base '.' with
  | Some i when i > 0 ->
      Some
        (String.lowercase_ascii
           (String.sub base (i + 1)
              (String.length base - i - 1)))
  | _ -> None

(* Terminal OSC8 file links resolve only visible
   document labels: html, source, extensionless data
   and pdf; installers/archives never become terminal
   links and no file is read to decide. *)
let terminal_file_link path =
  match extension_of path with
  | None -> true
  | Some ext ->
      List.mem ext
        [ "html"; "htm"; "rs"; "md"; "txt"; "csv"; "pdf";
          "json"; "toml"; "ml" ]

type document_destination =
  | Sidebar
  | Open_browser
  | Open_default
  | Reveal

(* Transcript file clicks use the target extension:
   html opens the browser (unless it carries a source
   location, which stays in the reader), media and
   packages open by default, archives/installers are
   revealed, everything else stays in the sidebar.
   Images fall back to the default opener without
   graphics. *)
let document_destination ~path ~has_location ~graphics =
  match extension_of path with
  | Some ("html" | "htm") ->
      if has_location then Sidebar else Open_browser
  | Some ("png" | "jpg" | "jpeg") ->
      if graphics then Sidebar else Open_default
  | Some
      ("gif" | "mp4" | "mov" | "pptx" | "pdf" | "docx"
      | "xlsx") ->
      Open_default
  | Some
      ("tar.gz" | "gz" | "tgz" | "xz" | "zip" | "exe"
      | "pkg" | "msix" | "dmg" | "command") ->
      Reveal
  | _ -> Sidebar

(* A double extension such as .tar.gz / .TAR.xz is an
   archive even though the final component alone is
   only the compression suffix. *)
let document_destination_of ~path ~has_location ~graphics =
  let lower = String.lowercase_ascii path in
  let ends suffix =
    let n = String.length lower and m = String.length suffix in
    n >= m && String.sub lower (n - m) m = suffix
  in
  if ends ".tar.gz" || ends ".tar.xz" then Reveal
  else document_destination ~path ~has_location ~graphics

(* Workspace link label: the title when present, else
   path:line:col; both open the same location. *)
let workspace_link_label ~title ~path ~line ~column =
  match title with
  | Some t when t <> "" -> t
  | _ -> Printf.sprintf "%s:%d:%d" path line column

(* --- copy delivery --- *)

(* A selection clears only after confirmed delivery,
   and a pending copy finishes only the original
   selection: replace/move/navigate/hide/presentation
   changes keep the current selection untouched. *)
let copy_clears_selection ~status ~same_selection =
  status = Confirmed && same_selection

let finish_pending_copy ~changed =
  if changed then None else Some true

(* Command-C ignores key release and copies only an
   active selection. *)
let command_c ~phase ~has_selection =
  phase <> Release && has_selection

(* Copy-on-select waits for release, ignores empty
   drags, preserves link activation, and its policy
   copies the clipboard without publishing primary;
   with auto-copy disabled an X11 release preserves
   the primary selection. *)
let copy_on_select ~enabled ~released ~selected ~on_link =
  if on_link then `Link
  else if not enabled then `Preserve_primary
  else if not released then `Wait
  else
    match selected with
    | Some text when text <> "" -> `Copy text
    | _ -> `Nothing

let selection_copy_policy =
  (`Copies_clipboard, `Does_not_publish_primary)

(* Right-click copy requires a nonempty selection and
   a press inside the transcript; the selection is
   retained until delivery is confirmed and the
   reading position is preserved. *)
let right_click_copy ~selected ~inside =
  match selected with
  | Some text when text <> "" && inside -> Some text
  | _ -> None

(* Copy-mode payload is always the original source,
   never the rendered/normalized text: mermaid source,
   raw markdown, original line endings and disabled
   fenced-table bodies survive verbatim. *)
let copy_payload ~source ~rendered:_ = source

let copy_feedback_label characters =
  Printf.sprintf "Copied %d chars to host clipboard"
    characters

(* The copy input guard is released on every selector
   exit, and an empty copy releases it immediately. *)
type selector_exit =
  | Exit_copy
  | Exit_cancel
  | Exit_navigate
  | Exit_resize
  | Exit_empty

let guard_released_on_exit _exit = true

let begin_copy_mode ~targets =
  if targets = 0 then `Refused_guard_released
  else `Started

(* Copy navigation keeps context: the revealed block
   sits inside the center band with bottom context
   preserved when a prompt header appears. *)
let copy_reveal_row ~viewport_height ~block_row =
  let band_top = viewport_height / 3 in
  let band_bottom = max band_top (2 * viewport_height / 3) in
  max band_top (min band_bottom block_row)

(* --- follow control --- *)

(* Back-to-bottom shows only when paused with the tail
   off-screen in a nonempty viewport; copying or
   closing find at the bottom never shows it, and
   enlarging until the tail fits hides it. *)
let follow_control_visible ~following ~tail_visible ~empty
    =
  (not following) && (not tail_visible) && not empty

(* An empty click restores following unless the pause
   was deliberate; height changes backfill after an
   empty click but preserve a deliberate pause. *)
let following_after_empty_click ~deliberate_pause =
  not deliberate_pause

let hidden_control_consumes_click ~visible = visible

(* --- history mutations / page joins --- *)

(* A page join holds the reading revision only for a
   reader inside the replaced group; latest/following
   and outside readers are never held.  The hold ends
   when navigation reaches a surviving cell. *)
let page_join_holds ~following ~inside_replaced_group =
  (not following) && inside_replaced_group

let hold_released_by_navigation ~reached_surviving_cell =
  reached_surviving_cell

(* Regrouping the tail for older pages and absorbing
   hydration revisions never report new activity;
   activity that arrived but has not been drawn is
   preserved. *)
let unseen_after_regroup ~undrawn_activity = undrawn_activity

let unseen_after_absorb ~hydration_only ~undrawn_activity =
  if hydration_only then undrawn_activity
  else undrawn_activity

(* Loading older history extends the snapshot without
   adopting new commits: the held selection text is
   unchanged and newer cells stay out. *)
let extend_snapshot ~older ~held = older @ held

(* Partial-history selection includes pages loaded
   both before and after the press, in order. *)
let partial_history_selection pages =
  String.concat "\n" pages

(* Live/tool selections copy their displayed revision,
   not a later committed revision. *)
let displayed_revision_copy ~displayed ~latest:_ = displayed

(* RTL: keyboard selection is logical-order, mouse
   selection is visual-order; crossing the original
   mouse anchor yields the logical substring. *)
let logical_substring text lo hi =
  let lo = max 0 lo and hi = min (String.length text) hi in
  if hi <= lo then None
  else Some (String.sub text lo (hi - lo))

(* Needs-history prefetch: a short older page still
   needs more history, a full page does not. *)
let needs_history ~page_rows ~viewport_rows =
  page_rows < viewport_rows
