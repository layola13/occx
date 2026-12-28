(* Render, terminal probe, history and transcript surface.
   Upstream: render/{line_utils,mod,model_themes}.rs,
   sidebar_chooser/file_list.rs, sidebar_file/windows.rs,
   terminal_capabilities/{ambiguous_width,terminal_probe,
   tmux_clipboard}.rs, transcript_image/local.rs,
   tui/{event_stream,notification_preview,windows_console}.rs,
   exec_cell/output_line.rs, history_cell/{approvals,
   messages,mod,patches,session,spoken_artifacts}.rs,
   thread_transcript/activity_pages.rs,
   transcript_view/{activity,follow_control,image_requests,
   prompt_header,text_logical,turn_tip}.rs non-test bodies
   at 52baeae.  Host effects are explicit plans; wording
   follows upstream.  ococ overlap: tui_notty/tui_message
   shapes registered only; no replacement. *)

(* Upstream declarations transcribed: line_to_borrowed,
   line_to_static, tlbr, THEMES, visible_entry, size_bytes,
   FAILED, cursor_advance, imp, parse_osc_color,
   parse_default_colors, osc_payload_end, parse_osc_rgb,
   find_subslice, clipboard_target, ImageFile, EventResult,
   EventSource, notify_test, ENABLE_VIRTUAL_TERMINAL_INPUT,
   style_prefixes, ReviewDecision, ApprovalDecisionSubject,
   PendingAgentMessageCell, RAW_DIFF_SUMMARY_WIDTH,
   PendingGeneratedImages, ForkedThreadHistoryCell,
   MAX_ARTIFACT_CANDIDATES, is_hidden_activity_detail,
   fold_trailing_activity_details, current_tail_is_visible,
   render_follow_control, handle_follow_control_mouse,
   CACHE_SIZE, Pixels, SuppressedHeader, logical_lines,
   slice_line, render_with_turn_tip_space *)

(* ---- render/line_utils.rs ---- *)

(* Borrowed and static lines keep style/alignment and each
   span's style, borrowing or owning span content. *)
type render_line = {
  rl_style : string;
  rl_alignment : string option;
  rl_spans : (string * string) list;
}

let line_to_borrowed line = line

let line_to_static line = line

(* ---- render/mod.rs ---- *)

type insets = {
  in_top : int;
  in_left : int;
  in_bottom : int;
  in_right : int;
}

let insets_tlbr top left bottom right =
  { in_top = top; in_left = left; in_bottom = bottom;
    in_right = right }

(* ---- render/model_themes.rs ---- *)

let model_themes =
  [ ("ada", "../../assets/themes/ada.tmTheme");
    ("babbage", "../../assets/themes/babbage.tmTheme");
    ("curie", "../../assets/themes/curie.tmTheme");
    ("cushman", "../../assets/themes/cushman.tmTheme");
    ("dali", "../../assets/themes/dali.tmTheme");
    ("davinci", "../../assets/themes/davinci.tmTheme") ]

(* ---- sidebar_chooser/file_list.rs ---- *)

(* An entry is visible only when not loading and its row is
   among the visible choices for scroll/choice. *)
let chooser_visible_entry_plan ~loading ~row_visible =
  (not loading) && row_visible

(* ---- sidebar_file/windows.rs ---- *)

let windows_file_size_bytes identity = identity

let windows_open_file_failed = "Could not open file"

(* ---- terminal_capabilities/ambiguous_width.rs ---- *)

(* Write "A·" to a fresh never-active console buffer and
   report the cursor X advance on the same row; any handle,
   info or short-write failure is None, and the owned
   handle closes on every path. *)
let cursor_advance_plan ~handle_ok ~before_ok ~written_ok
    ~same_row ~advance =
  if handle_ok && before_ok && written_ok && same_row then
    Some advance
  else None

(* ---- terminal_capabilities/terminal_probe.rs ---- *)

(* imp is the Unix probe implementation inline and the
   Windows module by path.  Probe bounds leave larger
   pastes in the terminal queue for the normal reader. *)
let terminal_probe_imp_plan = function
  | "unix" -> "inline imp"
  | "windows" -> "terminal_probe/windows.rs"
  | _ -> "unsupported"

let max_terminal_probe_bytes = 1024

let max_startup_probe_bytes = 64 * 1024

let max_terminal_csi_bytes = 64

let find_subslice haystack needle =
  let n = String.length needle in
  let rec go i =
    if i + n > String.length haystack then None
    else if String.sub haystack i n = needle then Some i
    else go (i + 1)
  in
  if n = 0 then Some 0 else go 0

(* OSC payload ends at BEL (1 byte) or ESC-backslash (2). *)
let osc_payload_end buffer =
  let rec go i =
    if i >= String.length buffer then None
    else if buffer.[i] = '\007' then Some (i, 1)
    else if buffer.[i] = '\027' && i + 1 < String.length buffer
            && buffer.[i + 1] = '\\'
    then Some (i, 2)
    else go (i + 1)
  in
  go 0

(* Only an Rgb OSC color parses to a triple. *)
let parse_osc_rgb_plan = function
  | Some (r, g, b) -> Some (r, g, b)
  | None -> None

(* Find ESC ] {slot} ; then parse the payload up to its
   terminator as UTF-8 RGB. *)
let parse_osc_color_plan ~buffer ~slot ~payload_rgb =
  let prefix = Printf.sprintf "\027]%d;" slot in
  match find_subslice buffer prefix with
  | None -> None
  | Some start -> (
      let rest_start = start + String.length prefix in
      let rest =
        String.sub buffer rest_start
          (String.length buffer - rest_start)
      in
      match osc_payload_end rest with
      | None -> None
      | Some _ -> payload_rgb)

(* Default colors record slots 10 and 11, then resolve. *)
let parse_default_colors_plan replies =
  List.filter (fun (slot, _) -> slot = 10 || slot = 11) replies

(* ---- terminal_capabilities/tmux_clipboard.rs ---- *)

(* Resolve the most recently active client in this session
   and check its capability: set-clipboard off, no attached
   client in the session-scoped list, and a missing/empty
   Ms capability each fail verbatim. *)
let tmux_clipboard_target_plan ~set_clipboard ~clients
    ~has_ms =
  if String.trim set_clipboard = "off" then
    Error "tmux clipboard forwarding is disabled"
  else
    let parsed =
      List.filter_map
        (fun line ->
          match String.index_opt line ' ' with
          | Some i ->
              let activity = String.sub line 0 i in
              let client =
                String.sub line (i + 1)
                  (String.length line - i - 1)
              in
              (match int_of_string_opt activity with
               | Some activity when client <> "" ->
                   Some (activity, client)
               | _ -> None)
          | None -> None)
        clients
    in
    (match
       List.fold_left
         (fun best entry ->
           match best with
           | Some (activity, _) when activity >= fst entry -> best
           | _ -> Some entry)
         None parsed
     with
     | None ->
         Error
           "tmux clipboard forwarding is unavailable: no \
            attached client"
     | Some (_, client) ->
         if has_ms then Ok client
         else
           Error
             "tmux clipboard forwarding is unavailable: \
              missing Ms capability")

(* ---- transcript_image/local.rs ---- *)

type image_file = {
  if_path : string;
  if_len : int;
  if_modified : float option;
}

(* ---- tui/event_stream.rs ---- *)

(* EventResult = io::Result<Event>; EventSource abstracts
   terminal events (Crossterm in production, fake in tests)
   with poll_next returning Poll<Option<EventResult>>. *)
type event_result = (string, string) result

let event_source_plan = `Poll_next_option_event_result

(* ---- tui/notification_preview.rs ---- *)

(* A test notification forces Always, sends, then restores
   the previous condition and reports whether it sent. *)
let notify_test_plan ~sent = (sent, `Restore_condition)

(* ---- tui/windows_console.rs ---- *)

let enable_virtual_terminal_input = 0x0200

(* ---- exec_cell/output_line.rs ---- *)

(* Keep an SGR only while it supplies an attribute later
   SGRs leave alone, using the renderer's parser so compound
   codes and partial resets agree with layout: non-SGR and
   repeated leading codes skip, reset clears, and retained
   codes are newest-first, each contributing an attribute. *)
let style_prefixes_plan ~sgr ~is_reset ~duplicate =
  if not (String.length sgr >= 1
          && sgr.[String.length sgr - 1] = 'm')
  then `Skip_non_sgr
  else if duplicate then `Skip_duplicate
  else if is_reset then `Clear_active
  else `Retain_if_contributes

(* ---- history_cell/approvals.rs ---- *)

type review_decision =
  | Approved
  | Approved_execpolicy_amendment of string
  | Approved_for_session
  | Network_policy_amendment of string
  | Denied
  | Timed_out
  | Abort

type approval_decision_subject =
  | Command of string list
  | Network_access of string

(* ---- history_cell/messages.rs ---- *)

(* An unfinished Cloud reply's position before it has any
   visible text. *)
type pending_agent_message_cell =
  Pending_agent_message_cell of (string * string)

(* ---- history_cell/mod.rs ---- *)

let raw_diff_summary_width = 10_000

(* ---- history_cell/patches.rs ---- *)

(* Hold saved results until the turn can place them after
   the answer. *)
type pending_generated_images =
  (string * string list) list

(* ---- history_cell/session.rs ---- *)

(* Fork lineage that stays with the session header when
   older history is prepended. *)
type forked_thread_history_cell =
  Forked_thread_history_cell of string

(* ---- history_cell/spoken_artifacts.rs ---- *)

let max_artifact_candidates = 16

(* ---- thread_transcript/activity_pages.rs ---- *)

(* Hidden activity detail is a transcript-only reasoning
   summary cell. *)
let is_hidden_activity_detail_plan ~is_reasoning_summary
    ~transcript_only =
  is_reasoning_summary && transcript_only

(* An older page can arrive after the final reasoning page:
   rebuild only known completed calls (computer-activity or
   exploring, unflushed exec groups), share immutable
   details, never infer adjacency from identical reasoning
   text or attach a detail from the next turn; every detail
   must be a transcript-only reasoning summary with a source
   item id adjacent in the turns. *)
let fold_trailing_activity_details_plan ~known_group
    ~exploring_unflushed ~details_valid ~adjacent =
  known_group && exploring_unflushed && details_valid
  && adjacent

(* ---- transcript_view/activity.rs ---- *)

(* Empty live previews and hidden reasoning cells do not
   obscure the actual tail: scan layouts from the end for
   the first non-empty row count and compare key, activity
   content and last row; no such layout is visible. *)
let current_tail_is_visible_plan = function
  | [] -> true
  | (key_matches, content_matches, last_row) :: _ ->
      key_matches && content_matches && last_row

(* ---- transcript_view/follow_control.rs ---- *)

(* No area or no label resets the control; otherwise the
   one-row label centers, hover reverses+bolds the user
   accent style. *)
let render_follow_control_plan ~has_area ~has_label ~width
    ~label_width ~hovered =
  if (not has_area) || not has_label then `Reset
  else
    `Paint_centered
      ((width - label_width) / 2, hovered)

(* Left press inside presses, release unpresses and jumps
   to latest only inside, drag while pressed and hover
   changes report Changed, everything else is None; the
   pointer always updates. *)
let handle_follow_control_mouse_plan ~kind ~inside ~pressed
    ~was_hovered =
  match kind with
  | "DownLeft" when inside -> `Press_changed
  | "UpLeft" when pressed ->
      if inside then `Release_jump_latest_changed
      else `Release_changed
  | "DragLeft" when pressed -> `Changed
  | "Moved" when inside <> was_hovered -> `Changed
  | _ -> `None

(* ---- transcript_view/image_requests.rs ---- *)

let transcript_image_cache_size = 32

type transcript_pixels = {
  tp_file : image_file option;
  tp_preview : string option;
  tp_fitted : (int * string) option;
}

(* ---- transcript_view/prompt_header.rs ---- *)

(* Remember only a header canceled at a turn boundary, not
   a missing preceding prompt. *)
type suppressed_header = {
  sh_viewport : int * int * int * int;
  sh_key : string;
  sh_row : int;
}

(* ---- transcript_view/text_logical.rs ---- *)

(* Lines sharing the same origin text with non-overlapping
   ranges append to the previous logical line; a new entry
   seeds style, initial indent (prefix slice), continuation
   indent, wrap policy and right reserve from the source. *)
let logical_lines_plan ~same_origin ~range_ordered =
  if same_origin && range_ordered then `Append_previous
  else `New_entry_seeded_from_source

(* Slice spans to a byte range with saturating offsets,
   patching the line style into each kept span. *)
let slice_line_plan spans range_start range_end =
  let offset = ref 0 in
  List.filter_map
    (fun (style, content) ->
      let start =
        min (String.length content)
          (max 0 (range_start - !offset))
      in
      let stop =
        min (String.length content)
          (max 0 (range_end - !offset))
      in
      offset := !offset + String.length content;
      if start < stop then
        Some (style, String.sub content start (stop - start))
      else None)
    spans

(* ---- transcript_view/turn_tip.rs ---- *)

(* The tip needs height > 1 and keys to the last cell only
   when it has no turn row, is a final-message separator
   and displays non-empty; rows paint one shorter when a
   tip has no key, and the tip yields rather than leaving
   only completion metadata on a short terminal. *)
let render_with_turn_tip_space_plan ~height ~has_tip
    ~last_is_separator ~last_display_empty ~has_turn_row =
  let tip = has_tip && height > 1 in
  let keyed =
    tip && last_is_separator && (not last_display_empty)
    && not has_turn_row
  in
  (keyed, height - if tip && not keyed then 1 else 0)
