(* Bottom-pane small views depth (T7 stub-clearing round).
   Upstream: codex-rs/tui/src/bottom_pane/{action_required_
   title,apply_patch_header,async_questions/{layout,options,
   render},chat_composer/{agents_navigation,attachment_state,
   history_search_draft,image_paste,inline_input,mouse,
   popup_state,slash_argument/{mcp,named},sparkle_field,
   status_surface,vim_register,vim_search,warning_notice},
   chat_composer_history/search_batch,cloud_feedback_consent,
   composer_gap,config_panel,custom_prompt_view/picker,
   effort_ignition,effort_ignition_styles,empty_state_policy,
   hook_status,hooks_browser_render,mentions_v2/{candidate,
   filter,footer,mod,popup,search_mode},
   pending_thread_approvals,prompt_args,questions,
   request_user_input/paging,startup,textarea/{editing,
   hyperlinks,mouse,paste_anchor,register,single_line,
   vim_counts,vim_search},unified_exec_footer,view_stack,
   voice_strip,warnings,warnings_view,warnings_view_render}
   .rs at 52baeae.
   ococ reuse: lib/tui_dialog.ml picker, lib/tui_input.ml
   editor, lib/mini.ml footer are engines at wiring;
   view semantics/wording below are codex. *)

(* ---- action_required_title.rs ---- *)
let action_required_preview_prefix = "[ ! ] Action Required"

let action_required_title detail =
  action_required_preview_prefix
  ^ if detail = "" then "" else " — " ^ detail

(* ---- apply_patch_header.rs ---- *)
let apply_patch_header_lines ~thread ~description ~destination =
  [
    "Apply proposed file edits";
    "Thread: " ^ Option.value thread ~default:"unavailable";
    "Description: " ^ Option.value description ~default:"";
    "Destination: " ^ Option.value destination ~default:"unavailable";
  ]

(* ---- async_questions/{layout,options,render}.rs ---- *)
type async_layout = {
  progress_height : int;
  question_height : int;
  options_height : int;
  notes_height : int;
  footer_height : int;
  show_option_tip : bool;
}

(* Sections stack: progress, question, options, notes,
   footer; option tip shown when options overflow. *)
let async_layout ~total_height ~question_lines ~option_rows
    ~has_notes =
  let progress_height = 1 in
  let footer_height = 1 in
  let notes_height = if has_notes then 2 else 0 in
  let question_height = max 1 question_lines in
  let options_height =
    max 0
      (total_height - progress_height - footer_height - notes_height
     - question_height)
  in
  {
    progress_height;
    question_height;
    options_height;
    notes_height;
    footer_height;
    show_option_tip = option_rows > options_height;
  }

type option_viewport = {
  offset : int;
  total : int;
  visible_start : int;
  visible_end : int;
  selected : int option;
}

(* Viewport keeps selection visible, minimal scrolling. *)
let option_viewport ~total ~height ~selected ~offset =
  let offset =
    match selected with
    | Some s when s < offset -> s
    | Some s when s >= offset + height -> s - height + 1
    | _ -> offset
  in
  let offset = max 0 (min offset (max 0 (total - height))) in
  {
    offset;
    total;
    visible_start = offset;
    visible_end = min total (offset + height);
    selected;
  }

let async_footer_hints ~is_last ~queued =
  [ "next"; "skip" ]
  @ (if is_last then [ "send" ] else [])
  @ if queued > 0 then [ "queued messages" ] else []

let async_option_position ~index ~total =
  Printf.sprintf "option %d/%d" (index + 1) total

(* ---- chat_composer/agents_navigation.rs ---- *)
(* Agents navigation keys only when the agents view is
   available and composer is empty. *)
let agents_navigation_available ~agents_available ~composer_empty =
  agents_available && composer_empty

(* ---- chat_composer/attachment_state.rs ---- *)
type attachment_state = {
  local_images : string list;
  remote_image_urls : string list;
  selected_remote_image_index : int option;
}

let attachment_empty =
  {
    local_images = [];
    remote_image_urls = [];
    selected_remote_image_index = None;
  }

let attach_local_images s paths =
  { s with local_images = s.local_images @ paths }

let attach_remote_images s urls =
  { s with remote_image_urls = s.remote_image_urls @ urls }

(* Prune local images whose [Image #N] placeholder no longer
   appears in the submission text. *)
let prune_local_images s text =
  {
    s with
    local_images =
      List.filteri
        (fun i _ ->
          let label = Printf.sprintf "[Image #%d]" (i + 1) in
          let nl = String.length label and hl = String.length text in
          let rec find j =
            j + nl <= hl
            && (String.sub text j nl = label || find (j + 1))
          in
          find 0)
        s.local_images;
  }

let remote_image_lines s =
  List.mapi
    (fun i url ->
      Printf.sprintf "%s[Image #%d] %s"
        (if s.selected_remote_image_index = Some i then "> "
         else "  ")
        (i + 1) url)
    s.remote_image_urls

let remove_selected_remote_image s =
  match s.selected_remote_image_index with
  | None -> s
  | Some idx ->
      {
        s with
        remote_image_urls =
          List.filteri (fun i _ -> i <> idx) s.remote_image_urls;
        selected_remote_image_index = None;
      }

(* ---- chat_composer/history_search_draft.rs ---- *)
(* Draft saved on entering Ctrl+R search, restored on Esc. *)
type history_search_draft = { saved : string option }

let draft_save text = { saved = Some text }
let draft_restore d = Option.value d.saved ~default:""
let draft_clear = { saved = None }

(* ---- chat_composer/image_paste.rs ---- *)
let image_paste_label index = Printf.sprintf "[Image #%d]" index

let is_image_paste_mime mime =
  String.length mime > 6 && String.sub mime 0 6 = "image/"

(* ---- chat_composer/inline_input.rs ---- *)
(* Shell mode: leading '!' (escaped \! is literal). *)
type shell_prefix = Shell_mode | No_shell | Escaped_bang

let shell_prefix_of text =
  if String.length text >= 2 && String.sub text 0 2 = "\\!" then
    Escaped_bang
  else if String.length text >= 1 && text.[0] = '!' then Shell_mode
  else No_shell

let inline_input_height ~width text =
  let lines = String.split_on_char '\n' text in
  List.fold_left
    (fun acc l ->
      acc
      + max 1
          ((Codex_text.display_width l + max 1 width - 1)
          / max 1 width))
    0 lines

(* ---- chat_composer/mouse.rs ---- *)
type clipboard_paste_target =
  | Paste_draft of string
  | Paste_history_search of string
  | Paste_vim_search of string

type copy_status = Copy_ok | Copy_empty | Copy_failed of string

let copy_status_label = function
  | Copy_ok -> "Copied"
  | Copy_empty -> "Nothing to copy"
  | Copy_failed msg -> "Copy failed: " ^ msg

(* ---- chat_composer/popup_state.rs ---- *)
type dismissed_token = {
  query : string;
  token : string;
  occurrence : int;
}

type active_popup =
  | Popup_none
  | Popup_command
  | Popup_argument
  | Popup_file
  | Popup_skill
  | Popup_mention_v2

type popup_state = {
  refresh_cloud_plugins : bool;
  active_plugin_query : char option;
  active : active_popup;
  dismissed : dismissed_token option;
}

let popup_state_new =
  {
    refresh_cloud_plugins = false;
    active_plugin_query = None;
    active = Popup_none;
    dismissed = None;
  }

(* Dismissed token suppresses reopening for the same token
   occurrence only. *)
let popup_suppressed state ~query ~token ~occurrence =
  match state.dismissed with
  | Some d ->
      d.query = query && d.token = token && d.occurrence = occurrence
  | None -> false

(* ---- chat_composer/slash_argument/{mcp,named}.rs ---- *)
let collapsed_completion_blocked = "Cannot complete collapsed text"
let completion_probe = "__codex_completion_probe__"

(* MCP slash argument: --environment[=value] flag detection. *)
let mcp_environment_flag args =
  List.find_map
    (fun arg ->
      if arg = "--environment" then Some None
      else if
        String.length arg > 14
        && String.sub arg 0 14 = "--environment="
      then
        Some
          (Some
             (String.sub arg 14 (String.length arg - 14)))
      else None)
    args

(* Named options: boolean settings offer --{name} and
   --no-{name}; used options are filtered out. *)
let named_option_candidates ~booleans ~used =
  List.concat_map
    (fun name ->
      if List.mem name used then []
      else [ "--" ^ name; "--no-" ^ name ])
    booleans

(* ---- chat_composer/sparkle_field.rs ---- *)
let sparkle_dots = [ "·"; "✦"; "✧"; "✦" ]

let sparkle_at frame =
  List.nth sparkle_dots (frame mod List.length sparkle_dots)

(* ---- chat_composer/status_surface.rs ---- *)
let status_surface_hints =
  [ "to stop & leave"; "to cycle" ]

type status_line_focus = Focus_composer | Focus_status_line

(* ---- chat_composer/vim_register.rs + textarea/register.rs ---- *)
type register_payload =
  | Payload_mention of string
  | Payload_image of string
  | Payload_paste of string

type register_snapshot = {
  reg_text : string;
  reg_payloads : register_payload list;
}

type register_event = Register_copied of register_snapshot

(* ---- chat_composer/vim_search.rs (composer glue) ---- *)
type composer_vim_search = { active : bool; query : string }

(* ---- chat_composer/warning_notice.rs ---- *)
let warning_notice_line count =
  if count <= 0 then ""
  else
    Printf.sprintf "⚠ %d · /warnings to view" count

let warning_labels count =
  [ Printf.sprintf "⚠ %d" count; "/warnings" ]

(* ---- chat_composer_history/search_batch.rs ---- *)
type history_batch_cursor = { log_id : int; offset : int }

type history_search_result =
  | Search_found of string * history_batch_cursor
  | Search_exhausted
  | Search_pending of history_batch_cursor

(* Batch search walks older entries; a miss advances the
   cursor by the batch size until the boundary. *)
let advance_older_search ~cursor ~batch_size ~boundary =
  let next = cursor.offset + batch_size in
  if next >= boundary then Search_exhausted
  else Search_pending { cursor with offset = next }

(* ---- cloud_feedback_consent.rs ---- *)
let cloud_feedback_title = "Share Cloud history with OpenAI?"
let cloud_feedback_choices = [ "Share this and related threads"; "Cancel" ]
let cloud_feedback_resize_note =
  "Resize to review Cloud history sharing"

let cloud_feedback_footer = "continue · cancel"

(* ---- composer_gap.rs ---- *)
type composer_gap = { needs_separator : bool }

let composer_gap_height gap = if gap.needs_separator then 1 else 0

(* ---- config_panel.rs (bottom pane glue) ---- *)
type config_panel_state = { open_ : bool; selected : int }

(* ---- custom_prompt_view/picker.rs ---- *)
type prompt_areas = {
  panel_height : int;
  header_height : int;
  input_height : int;
  footer_height : int;
}

let prompt_areas total =
  {
    panel_height = total;
    header_height = 1;
    input_height = max 1 (total - 2);
    footer_height = 1;
  }

let custom_prompt_footer ~normal_mode =
  if normal_mode then "normal mode · back" else "back"

(* ---- effort_ignition.rs / effort_ignition_styles.rs ---- *)
let prompt_accent_alpha = 0.86
let ignition_charge_ms = 150
let ignition_frame_tick_ms = 33
let wave_half_width = 9.0
let pulse_half_width = 4.5
let spark_start_ms = 900
let spark_frame_ms = 100
let spark_glyphs = [ "·"; "✦"; "✧" ]

type effort_tier = Tier_max | Tier_ultra
type ignition_style = Ignition_wave | Ignition_ribbon | Ignition_pulse

let ignition_styles_all =
  [ Ignition_wave; Ignition_ribbon; Ignition_pulse ]

let effort_tier_of = function
  | Some "max" -> Some Tier_max
  | Some "ultra" -> Some Tier_ultra
  | _ -> None

let ignition_total_duration_ms = function
  | Tier_max -> 1200
  | Tier_ultra -> 1600

let spark_frame ~elapsed_ms =
  if elapsed_ms < spark_start_ms then None
  else
    let idx =
      (elapsed_ms - spark_start_ms) / spark_frame_ms
      mod List.length spark_glyphs
    in
    Some (List.nth spark_glyphs idx)

(* Band intensity falls off with distance from wavefront. *)
let band_intensity ~distance ~half_width =
  max 0. (1. -. (abs_float distance /. half_width))

(* ---- empty_state_policy.rs ---- *)
(* Empty state shows only with no history and no active
   turn/popup. *)
let empty_state_visible ~has_history ~turn_active ~popup_open =
  (not has_history) && (not turn_active) && not popup_open

(* ---- hook_status.rs ---- *)
type hook_status = { message : string; animations_enabled : bool }

let hook_status_line s = "• " ^ s.message

(* ---- hooks_browser_render.rs ---- *)
let hooks_browser_header = "Event               Active/Installed"

let hooks_browser_empty = "   No hooks installed for this event."

let hook_detail_line ~label ~value = label ^ ": " ^ value

(* ---- mentions_v2/{mod,candidate,filter,footer,popup,search_mode}.rs ---- *)
let mention_tag_width = String.length "Plugin"

type mention_selection = Select_file | Select_tool

type mention_type =
  | Mention_plugin
  | Mention_skill
  | Mention_task
  | Mention_file
  | Mention_directory

let mention_type_tag = function
  | Mention_plugin -> "Plugin"
  | Mention_skill -> "Skill"
  | Mention_task -> "Task"
  | Mention_file -> "File"
  | Mention_directory -> "Dir"

type mention_candidate = {
  display_name : string;
  description : string option;
  search_terms : string list;
  mention_type : mention_type;
  selection : mention_selection;
}

type mention_result = {
  result_name : string;
  result_type : mention_type;
  match_indices : int list option;
  score : int;
}

(* Rank: exact prefix > substring > fuzzy score; ties by
   name (filter.rs sort_rows). *)
let mention_rank ~filter name =
  let lower = String.lowercase_ascii in
  let f = lower filter and n = lower name in
  if f = "" then 0
  else if String.length n >= String.length f
          && String.sub n 0 (String.length f) = f
  then 3
  else
    let rec find i =
      i + String.length f <= String.length n
      && (String.sub n i (String.length f) = f || find (i + 1))
    in
    if find 0 then 2 else 1

let sort_mention_rows ~filter rows =
  List.sort
    (fun a b ->
      let ra = mention_rank ~filter a.result_name in
      let rb = mention_rank ~filter b.result_name in
      if ra <> rb then compare rb ra
      else if a.score <> b.score then compare b.score a.score
      else compare a.result_name b.result_name)
    rows

type mention_search_mode = Mode_results | Mode_filesystem_only
  | Mode_tools

let mention_search_mode_label = function
  | Mode_results -> "All Results"
  | Mode_filesystem_only -> "Filesystem Only"
  | Mode_tools -> "Plugins"

let mention_search_mode_next = function
  | Mode_results -> Mode_filesystem_only
  | Mode_filesystem_only -> Mode_tools
  | Mode_tools -> Mode_results

type mention_popup = {
  query : string;
  candidates : mention_candidate list;
  rows : mention_result list;
  search_mode : mention_search_mode;
  waiting : bool;
}

let mention_popup_status p =
  if p.waiting then Some "loading..."
  else if p.rows = [] && p.query <> "" then Some "no matches"
  else None

let mentions_footer = "insert · close · select · filter"

(* ---- pending_thread_approvals.rs ---- *)
type pending_thread_approvals = { threads : string list }

let pending_approvals_lines p =
  match p.threads with
  | [] -> []
  | threads ->
      List.map
        (fun t -> "Approval needed in " ^ t)
        threads
      @ [ "    /subagents to review requests" ]

(* ---- prompt_args.rs ---- *)
(* Text elements shift by rest_offset when args are split
   from the prompt head. *)
let shift_text_elements ~rest_offset elements =
  List.map
    (fun (start, stop) -> (start + rest_offset, stop + rest_offset))
    elements

(* ---- questions.rs ---- *)
let question_summary_lines ~number ~question ~options ~remaining =
  Printf.sprintf "  %d. %s" number question
  :: List.map (fun o -> "      " ^ o) options
  @ if remaining > 0 then
      [ Printf.sprintf "      … %d more options" remaining ]
    else []

let questions_footer = "to answer"

(* ---- request_user_input/paging.rs ---- *)
type paging_viewport = {
  start : int;
  anchor : int;
  height : int;
  starts : int list;
}

(* Page up/down moves by viewport height, anchor follows. *)
let paging_move vp ~delta ~total =
  let start =
    max 0 (min (vp.start + (delta * vp.height)) (max 0 (total - 1)))
  in
  { vp with start; anchor = start }

(* ---- startup.rs (composer startup paste window) ---- *)
type composer_startup = {
  last_activity_ms : int option;
  delayed_prompt : string option;
  paste_deadline_ms : int option;
}

let has_delayed_prompt s = s.delayed_prompt <> None

let has_startup_paste_window s now_ms =
  match s.paste_deadline_ms with
  | Some deadline -> now_ms <= deadline
  | None -> false

let flush_handoff_paste_if_due s now_ms =
  match (s.delayed_prompt, s.paste_deadline_ms) with
  | Some prompt, Some deadline when now_ms >= deadline ->
      ({ s with delayed_prompt = None }, Some prompt)
  | _ -> (s, None)

(* ---- textarea/editing.rs ---- *)
type edit_target = { range_start : int; range_end : int }

let edit_target_contains t pos =
  pos >= t.range_start && pos < t.range_end

(* ---- textarea/hyperlinks.rs ---- *)
type hyperlink_cache = {
  hyperlinks : (int * int * string) list; (* row, col, url *)
  source_columns : int list;
}

let hyperlink_at cache ~row ~col =
  List.find_map
    (fun (r, c, url) -> if r = row && c = col then Some url else None)
    cache.hyperlinks

(* ---- textarea/mouse.rs ---- *)
type selection_unit = Unit_char | Unit_word | Unit_line

type mouse_selection = {
  origin_start : int;
  origin_end : int;
  unit : selection_unit;
  dragging : bool;
  moved : bool;
}

let mouse_selection_range s ~current =
  (min s.origin_start current, max s.origin_end current)

(* ---- textarea/paste_anchor.rs ---- *)
type paste_anchor = { anchor_start : int; anchor_end : int;
                      cancelled : bool }

let paste_anchor_cancel a = { a with cancelled = true }

(* ---- textarea/single_line.rs ---- *)
let single_line_of text =
  String.map (fun c -> if c = '\n' then ' ' else c) text

(* ---- textarea/vim_counts.rs ---- *)
let vim_max_count = 999

type vim_counts = { digits : int; operator : int }

let vim_counts_new = { digits = 0; operator = 0 }

(* Count accumulates digits, capped at MAX_COUNT; leading
   zero is a motion, not a count digit. *)
let vim_count_push c digit =
  if digit < 0 || digit > 9 then c
  else if c.digits = 0 && digit = 0 then c
  else
    {
      c with
      digits = min vim_max_count ((c.digits * 10) + digit);
    }

let vim_count_value c = if c.digits = 0 then 1 else c.digits

(* ---- textarea/vim_search.rs ---- *)
type search_direction = Search_forward | Search_backward

type vim_search_command =
  | Vim_search_start of search_direction
  | Vim_search_next
  | Vim_search_previous

type vim_search_state = {
  input : (string * search_direction) option;
  last_query : (string * search_direction) option;
}

let vim_search_new = { input = None; last_query = None }

let vim_search_start s direction =
  { s with input = Some ("", direction) }

let vim_search_commit s =
  match s.input with
  | Some (query, direction) ->
      {
        input = None;
        last_query = Some (query, direction);
      }
  | None -> s

let vim_search_cancel s = { s with input = None }

(* Highlights: all non-overlapping occurrences. *)
let vim_search_highlights ~text ~query =
  if query = "" then []
  else
    let ql = String.length query and tl = String.length text in
    let rec go i acc =
      if i + ql > tl then List.rev acc
      else if String.sub text i ql = query then
        go (i + ql) ((i, i + ql) :: acc)
      else go (i + 1) acc
    in
    go 0 []

(* ---- unified_exec_footer.rs ---- *)
type unified_exec_footer = { processes : string list }

let unified_exec_footer_line f =
  match f.processes with
  | [] -> None
  | [ one ] -> Some ("  " ^ one)
  | many ->
      Some
        (Printf.sprintf "  %s · +%d more sessions" (List.hd many)
           (List.length many - 1))

(* ---- view_stack.rs ---- *)
type view_stack = { views : string list }

let view_stack_top s =
  match List.rev s.views with top :: _ -> Some top | [] -> None

let view_stack_push s view = { views = s.views @ [ view ] }

let view_stack_pop s =
  match List.rev s.views with
  | [] -> (s, None)
  | top :: rest -> ({ views = List.rev rest }, Some top)

(* Centered dialog rect within area (view_stack.rs). *)
let centered_rect ~area_width ~area_height ~width ~height =
  let width = min width area_width in
  let height = min height area_height in
  ( (area_width - width) / 2,
    (area_height - height) / 2,
    width,
    height )

(* ---- voice_strip.rs ---- *)
type voice_strip_phase = Voice_connecting | Voice_active

type voice_strip_state = {
  phase : voice_strip_phase;
  microphone_live : bool;
  microphone_muted : bool;
  microphone_history : int list;
  speaker_history : int list;
  activity : string;
  animations : bool;
  progress : bool;
}

let voice_strip_line s =
  let mic =
    if s.microphone_muted then "mic muted"
    else if s.microphone_live then "mic live"
    else "mic"
  in
  Printf.sprintf "voice · %s · %s · %s /voice stop" mic s.activity
    (if s.microphone_muted then "unmute" else "mute")

(* Level history capped, newest last. *)
let voice_history_push history level =
  let history = history @ [ max 0 (min 255 level) ] in
  let n = List.length history in
  if n <= 32 then history
  else List.filteri (fun i _ -> i >= n - 32) history

(* ---- warnings.rs / warnings_view.rs / warnings_view_render.rs ---- *)
let warning_panel_content_rows = 10

type warnings_view = {
  entries : Codex_history_cell_variants.warning_entry list;
  current : int;
  visited : bool list;
  kept : int list;
  offset : int;
}

let warnings_view_title v =
  match v.entries with
  | [] -> "Warnings"
  | entries ->
      Printf.sprintf "Warnings · %d of %d" (v.current + 1)
        (List.length entries)

let warnings_view_empty_line = "No warnings"

let warnings_view_move v delta =
  let n = List.length v.entries in
  if n = 0 then v
  else
    {
      v with
      current = max 0 (min (n - 1) (v.current + delta));
    }

let warnings_view_hints =
  [ "dismiss & close"; "copy"; "warning"; "scroll" ]

(* Dismiss removes current entry unless kept. *)
let warnings_view_dismiss v =
  if List.mem v.current v.kept then v
  else
    let entries =
      List.filteri (fun i _ -> i <> v.current) v.entries
    in
    {
      v with
      entries;
      current =
        max 0 (min v.current (List.length entries - 1));
    }
