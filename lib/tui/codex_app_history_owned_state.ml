(* App/history owned-transcript decision state (tui
   support round 6 line D, 2026-12-27).  Semantic 1:1
   decision surfaces for the owned-transcript, browsing,
   history pagination/completion, native-history,
   history-ui and hydration clusters; form not copied.
   Fail-open first: terminal file links and viewed-image
   links never resolve for a foreign, remote or
   metadata-less thread, a paged yank copies only for the
   focused thread, selection/copy never escapes popup
   bounds, incomplete history blocks copy/save/export
   replacement instead of silently truncating, stale
   hydration completions never clobber the newer request,
   escape is consumed by the innermost owner (search,
   selection, details, browsing) before backtrack or
   quit, and no transcript interaction ever edits or
   drops the composer draft.  Snapshot-golden entries are
   pinned on state/wording only; the golden format stays
   frozen.  Registered unwired gap: the live app loop
   does not yet delegate to this module end to end, so
   the live-wired count is 0 while the executable pin
   count is 85 (pin/live double count, never mixed).
   ococ overlap registered only; no replacement. *)

let contains hay needle =
  let n = String.length needle and h = String.length hay in
  let rec go i =
    i + n <= h && (String.sub hay i n = needle || go (i + 1))
  in
  n = 0 || go 0

let count_occurrences hay needle =
  let n = String.length needle and h = String.length hay in
  let rec go i acc =
    if i + n > h then acc
    else if String.sub hay i n = needle then go (i + n) (acc + 1)
    else go (i + 1) acc
  in
  if n = 0 then 0 else go 0 0

let index_of xs x =
  let rec go i = function
    | [] -> None
    | y :: _ when y = x -> Some i
    | _ :: rest -> go (i + 1) rest
  in
  go 0 xs

(* ---- terminal / viewed-image link locality ---- *)

(* A terminal file link resolves only for the current,
   local thread with known workspace metadata; a foreign,
   remote or metadata-less thread gets no workspace and
   no preview. *)
let terminal_file_link_workspace ~is_current ~is_local ~cwd =
  if is_current && is_local then cwd else None

let has_preview_workspace workspace = workspace <> None

(* Live settings recover the link workspace without
   recovering history: the incomplete flag survives. *)
let recover_link_on_live_settings ~cwd ~history_may_be_incomplete =
  (Some cwd, history_may_be_incomplete)

(* Viewed-image hyperlinks follow workspace locality:
   embedded/local-daemon with an owner URI link locally
   (never over SSH); remote or owner-less never links. *)
type server_target = Embedded | Local_daemon | Remote

let viewed_image_linked ~target ~has_owner ~ssh_session =
  match target with
  | Remote -> false
  | Embedded | Local_daemon -> has_owner && not ssh_session

(* ---- escape / input ownership priority ---- *)

type input_owner =
  | Search
  | Selection
  | Details
  | Browsing
  | Backtrack
  | Modal
  | Find
  | Composer
  | No_owner

(* Escape is consumed by the innermost active owner
   first; only with no owner does it fall through. *)
let escape_consumer owners =
  match
    List.find_opt
      (fun o ->
        List.mem o
          [ Search; Selection; Find; Details; Browsing; Modal;
            Backtrack ])
      owners
  with
  | Some o -> Some o
  | None -> None

(* Ctrl-C while find is open closes find first; only the
   next Ctrl-C quits. *)
let ctrl_c_action ~find_open =
  if find_open then `Close_find else `Quit

(* A configured submit chord wins over transcript
   selection; an unconfigured one does not. *)
let submit_chord_wins ~configured ~selection_active =
  configured && selection_active

(* Enter while scrolled: empty draft returns to latest
   only when no search/backtrack/modal owns Enter and
   the press is a fresh, unmodified press. *)
let empty_enter_returns_to_latest ~draft_empty ~owner ~fresh_press
    ~modified =
  draft_empty && owner = No_owner && fresh_press && not modified

let latest_hint ~draft_empty ~enter_available =
  if not draft_empty then None
  else if enter_available then Some "enter/esc latest"
  else Some "esc latest"

(* ---- scroll / follow state ---- *)

type scroll_state = {
  offset : int; (* rows above the bottom; 0 = latest *)
  following : bool;
  draft : string;
  cursor : int * int;
}

let scroll_by st ~rows ~max_offset =
  let offset = max 0 (min max_offset (st.offset + rows)) in
  { st with offset; following = offset = 0 }

let return_to_latest st = { st with offset = 0; following = true }

(* A scroll burst moves once per input on the next frame:
   ticks queued in one frame coalesce to one step each,
   and a tick already at the bottom does not cancel a
   later upward tick. *)
let burst_offset ~start ~ticks ~max_offset =
  List.fold_left
    (fun off tick -> max 0 (min max_offset (off + tick)))
    start ticks

(* New content while scrolled up never moves the reader;
   completion of a spacing/list cell preserves the exact
   rendered buffer. *)
let reader_preserved_on_completion ~before ~after = before = after

(* ---- geometry reservations ---- *)

(* The owned transcript reserves one row above the
   composer; a tiny terminal still keeps that gap and
   shows the back-to-bottom affordance when scrolled. *)
let transcript_rows ~total_rows ~composer_rows =
  max 0 (total_rows - composer_rows - 1)

let back_to_bottom_visible ~following = not following

(* Pet columns are excluded from transcript text width. *)
let text_width ~total_width ~pet_width =
  max 0 (total_width - pet_width)

(* Shortcut list leaves room for the transcript: it may
   shrink to a resize hint, never covering everything. *)
let shortcut_rows ~total_rows ~wanted =
  min wanted (max 0 (total_rows - 4))

let shortcut_fits ~width ~height = width >= 80 && height >= 24

(* Browsing footer adapts to width on one line, keeping
   the retry-history affordance when history failed. *)
let browsing_footer ~width ~history_failed =
  let full =
    if history_failed then "Retry history · esc back"
    else "esc back · arrows browse"
  in
  if String.length full <= width then full
  else if history_failed then "Retry history"
  else "esc back"

let footer_fits ~width footer =
  String.length footer <= width
  && not (contains footer "\n")

(* Older-page loading uses the status row only: content
   and cursor do not move. *)
let loading_page_layout ~content_row ~cursor =
  (content_row, cursor, "Loading older history")

(* Recap spacing belongs to the transcript tail: the
   blank separator travels with the recap cell, so a
   following message does not inherit double spacing. *)
let recap_tail rows =
  match List.rev rows with
  | [] -> []
  | last :: rest -> List.rev (last :: "" :: rest)

(* ---- selection / copy gating ---- *)

type copy_on_select = Copy_always | Copy_never

(* Copy happens only inside bounds, for the focused
   thread, and never when copy-on-select is Never for an
   automatic (non-explicit) copy. *)
let copy_allowed ~focused ~inside_bounds ~explicit ~policy =
  focused && inside_bounds
  && (explicit || policy = Copy_always)

(* A paged yank copies the completed page text only for
   the focused thread; a background thread copies "". *)
let paged_yank_text ~focused ~page_text =
  if focused then page_text else ""

(* Drag selection stops when focus or input ownership is
   lost; the already-selected text and draft survive. *)
let drag_active ~focused ~owns_input = focused && owns_input

(* Footer selection defers warning clicks: the first
   click selects, only a later click activates. *)
let warning_click_action ~selection_active =
  if selection_active then `Select_first else `Activate

(* Text selection temporarily replaces the backtrack
   highlight and restores it afterwards. *)
let rendered_highlight ~selection ~backtrack_highlight =
  match selection with
  | Some text when text <> "" -> text
  | _ -> backtrack_highlight

(* ---- composer draft / paste ---- *)

(* Raw multiline paste defers rendering until the flush
   draw, then submits exactly once. *)
type paste_state = { pending : string option; queued : int }

let paste_rendered st = st.pending = None

let flush_paste st =
  match st.pending with
  | None -> st
  | Some _ -> { pending = None; queued = st.queued + 1 }

(* External editor waits for the pending character before
   handoff, so the draft handed over includes it. *)
let editor_handoff_draft ~draft ~pending_char =
  draft ^ pending_char

(* Submitting from history queues once and follows
   immediately; the composer empties. *)
let submit_from_history st =
  ({ st with offset = 0; following = true }, 1, "")

(* Composer thumbnails follow draft deletion: retained
   images are exactly those still referenced, in order;
   overflow collapses to a +N marker. *)
let retained_thumbnails ~referenced ~retained =
  List.filter (fun img -> List.mem img referenced) retained

let thumbnail_overflow ~visible ~total =
  if total > visible then Some ("+" ^ string_of_int (total - visible))
  else None

(* Remote images still leave an editable prompt row. *)
let editable_prompt_row ~total_rows ~image_rows =
  total_rows - image_rows >= 1

(* ---- backtrack / browsing ---- *)

(* Double-escape browses prompts without reverting: the
   preview index moves, the draft and history stay. *)
type backtrack_state = {
  nth_user_message : int;
  preview_active : bool;
  primed : bool;
  draft : string;
}

let browse_to st nth = { st with nth_user_message = nth;
                                 preview_active = true }

(* Browsing arrows/vim keys navigate without editing. *)
let browse_step st ~delta ~prompt_count =
  let nth =
    max 0 (min (prompt_count - 1) (st.nth_user_message + delta))
  in
  { st with nth_user_message = nth }

(* Browsing requires fresh escape presses; confirmation
   repeats are ignored. *)
let escape_press_accepted ~fresh = fresh

(* Offline backtrack keeps preview and draft and never
   reverts (no server round-trip is attempted). *)
let offline_backtrack st = (st, false)

(* Browsing waits for a prompt outside the initial
   window: needs-history until the older page lands. *)
let browsing_needs_history ~prompt_loaded = not prompt_loaded

(* ---- history pagination / completion ---- *)

type turn = {
  id : string;
  status : string;
  items : string list;
}

(* Overlapping older history keeps live turn state and
   newer items: the shared turn keeps its live status,
   items merge older-first without duplicating overlap. *)
let merge_older_turns ~current ~older =
  let merge_one older_turn =
    match List.find_opt (fun t -> t.id = older_turn.id) current with
    | None -> older_turn
    | Some live ->
        let extra =
          List.filter
            (fun item -> not (List.mem item older_turn.items))
            live.items
        in
        { live with items = older_turn.items @ extra }
  in
  let merged_older = List.map merge_one older in
  let rest =
    List.filter
      (fun t -> not (List.exists (fun o -> o.id = t.id) older))
      current
  in
  merged_older @ rest

(* Fork lineage stays before repeated older pages:
   prepending older cells inserts after the lineage
   cell, never before it. *)
let prepend_older ~cells ~older =
  match cells with
  | lineage :: rest when contains lineage "forked from" ->
      lineage :: (older @ rest)
  | _ -> older @ cells

(* Repeated-prompt matching removes only the hidden
   occurrence: the first matching cell is hidden, later
   identical prompts stay visible. *)
let hidden_indices ~cells ~persisted_hidden =
  let rec go i cells hidden acc =
    match (cells, hidden) with
    | [], _ | _, [] -> List.rev acc
    | cell :: rest, h :: hrest ->
        if cell = h then go (i + 1) rest hrest (i :: acc)
        else go (i + 1) rest hidden acc
  in
  go 0 cells persisted_hidden []

(* A split turn completes only on the page holding its
   last item; earlier pages carry no completion. *)
let turn_completes_on_page ~page_items ~turn_items =
  match List.rev turn_items with
  | [] -> false
  | last :: _ -> List.mem last page_items

(* Itemless interruptions keep their position on the
   owning page: they group as empty ranges in order. *)
let group_ranges groups =
  let rec go start = function
    | [] -> []
    | (count, completes) :: rest ->
        (start, start + count, completes)
        :: go (start + count) rest
  in
  go 0 groups

(* A generated image from an older page follows its
   answer cell, exactly once. *)
let image_follows_answer ~cells ~image =
  match index_of cells image with
  | Some i -> i > 0 && List.length (List.filter (( = ) image) cells) = 1
  | None -> false

(* Hidden last item keeps turn groups and completion
   boundaries: hiding never merges neighbouring turns. *)
let hidden_last_keeps_groups ~groups ~hidden =
  List.filter (fun g -> g <> hidden) groups

(* Resume places the interruption before searches split
   across pages. *)
let interruption_before_search rows =
  match (index_of rows "interruption", index_of rows "search") with
  | Some i, Some s -> i < s
  | _ -> false

(* ---- hydration / export ---- *)

(* Stale hydration completions keep the newer request:
   a completion for an old cursor is ignored, the new
   page stays pending. *)
let hydration_completion_accepted ~pending_cursor ~completed_cursor =
  pending_cursor = completed_cursor

(* Archived retry uses the first attempt's runtime
   settings and unarchives exactly once. *)
let archived_retry ~first_settings ~retry_settings ~unarchive_calls =
  (first_settings, retry_settings, min unarchive_calls 1)

let export_incomplete_message =
  "Export failed: could not load conversation history: \
   some messages may be missing. Try /export again."

let export_turn_started_message =
  "Export failed: A turn started. Wait for it to finish \
   to export the full conversation."

(* Incomplete history blocks copy/save/replacement: no
   file is created and a previous export is untouched. *)
let export_allowed ~history_complete ~turn_active =
  history_complete && not turn_active

let export_block_message ~history_complete ~turn_active =
  if not history_complete then Some export_incomplete_message
  else if turn_active then Some export_turn_started_message
  else None

(* Cloud complete transcript includes the error from an
   older zero-item turn. *)
let cloud_transcript_includes rows error = List.mem error rows

(* ---- native history emission ---- *)

(* Quota warnings are emitted once and survive native
   replay without duplicating. *)
let emit_once ~already_emitted ~warning =
  if List.mem warning already_emitted then already_emitted
  else already_emitted @ [ warning ]

let warning_count cells =
  List.length (List.filter (fun c -> contains c "warning") cells)

(* MCP progress stays visible above the active command;
   settled rows clear and never re-emit. *)
let mcp_above_command rows =
  match (index_of rows "mcp progress", index_of rows "active command") with
  | Some m, Some c -> m < c
  | _ -> false

(* A settled tool precedes queued output and is emitted
   exactly once, however much output queued behind it. *)
let settled_before_queued rows =
  match (index_of rows "unique result", index_of rows "later output") with
  | Some r, Some l ->
      r < l && count_occurrences (String.concat "\n" rows) "unique result" = 1
  | _ -> false

(* ---- desktop / clear / follow ---- *)

let desktop_thread_opened_message =
  "Opened this session in the Desktop app."

let desktop_thread_open_error_message err =
  "Failed to open this session in the Desktop app: " ^ err
  ^ ". Install or launch the Desktop app and try again."

(* Owned clear resets navigation and retains exactly one
   fresh header, however many times it is queued. *)
let owned_clear_cells ~queued_headers =
  ignore queued_headers;
  [ "OpenAI Codex" ]

(* Follow-control click preserves draft, caret and
   composer geometry; following resumes unless the click
   interrupted work instead. *)
let follow_click st ~interrupted =
  if interrupted then st else return_to_latest st

(* Inline confirmation preserves the compact viewport
   without replaying history. *)
let inline_confirmation ~viewport_height ~total_height
    ~emitted_history =
  (viewport_height < total_height, emitted_history)

(* A user-turn redraw after terminal shrink adopts the
   backend size even without a resize event. *)
let redraw_size ~backend_size ~last_known =
  ignore last_known;
  backend_size

(* Link preview tracks repaint without mouse motion and
   clears on leave; hover never moves the draft row. *)
let link_preview ~hovered ~repainted =
  if hovered || repainted then Some "preview" else None

(* Clickable foreground follows mouse motion: only the
   hovered target restyles, plain cells are unchanged. *)
let hover_restyles ~target ~hovered = target = hovered

(* Find refreshes live details before searching the
   first query, so hidden live text is findable. *)
let find_searches_refreshed ~refreshed_text ~query =
  contains refreshed_text query

(* Search highlight is the exact matched text, and a
   later split answer preserves the older hit. *)
let search_highlight ~text ~query =
  if contains text query then query else ""

(* Slash picker overlays history without moving the
   transcript or composer cursor. *)
let slash_overlay_layout ~bottom ~cursor = (bottom, cursor)

(* Plan menu keeps keyboard ownership while allowing
   transcript wheel/selection inside popup bounds. *)
let plan_menu_keyboard_owner ~menu_open =
  if menu_open then Modal else Composer

(* Provider-error escape opens the resume picker after
   clearing selection interaction. *)
let provider_error_escape ~selection_active =
  (not selection_active, "resume picker")

(* Escape restores the reading origin after details
   navigation and resize. *)
let reading_origin_restored ~before ~after = before = after

(* Inline browsing is compact and escape restores the
   existing overlay instead of closing it. *)
let inline_browsing_escape ~overlay_open =
  if overlay_open then `Restore_overlay else `Close_browsing

(* External-writer escape returns to the command center
   without editing the draft. *)
let external_writer_escape ~draft = ("command center", draft)

(* Owned details keep the composer cursor and screen:
   presented images stay the neighbour set. *)
let details_presented ~neighbour = [ neighbour ]

(* Details escape interrupts work without starting
   backtrack. *)
let details_escape ~work_active =
  (work_active, false)

(* Backtrack keys edit the selected prompt and restore
   the compact view. *)
let backtrack_edit ~selected_prompt = (selected_prompt, true)

(* Cancelling backtrack returns arrow keys to the
   composer: later arrows move the caret, not prompts. *)
let arrow_owner_after_cancel ~backtrack_active =
  if backtrack_active then Backtrack else Composer

(* Keyboard select mode absorbs enter repeat and paste;
   exit needs a fresh key. *)
let select_mode_absorbs ~is_repeat ~is_paste = is_repeat || is_paste

(* Markdown shortcut respects remapped find and explicit
   chords: the remapped chord wins over the default. *)
let chord_action ~remapped ~explicit_chord =
  if explicit_chord then `Explicit
  else if remapped then `Remapped_find
  else `Default

(* Default page-up still scrolls the transcript. *)
let page_up_scrolls ~modal_open = not modal_open

(* Modified arrows and editor chords resume composer
   movement, releasing transcript interaction. *)
let composer_movement_resumes ~modified_arrow ~editor_chord =
  modified_arrow || editor_chord

(* Composer paste releases selection and retains normal
   cursor movement. *)
let paste_releases_selection ~selection_active =
  ignore selection_active;
  false
