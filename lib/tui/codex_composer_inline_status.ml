(* Inline (embedded) composer input, status surface,
   warning notice and popup state.
   Upstream: bottom_pane/chat_composer/inline_input.rs
   (11 residual), status_surface.rs (9),
   warning_notice.rs (3), popup_state.rs (3) at 52baeae.
   Lines are plain strings; styling stays in codex_style.
   ococ overlap: lib/tui_dialog embedded editors,
   mini footer; surface rules are codex. *)

type rect = { x : int; y : int; width : int; height : int }

let rect_bottom r = r.y + r.height
let rect_right r = r.x + r.width
let rect_is_empty r = r.width <= 0 || r.height <= 0

let large_paste_char_threshold = 1000

type inline_host = {
  mutable text : string;
  mutable cursor : int;
  mutable is_bash_mode : bool;
  mutable shell_commands_enabled : bool;
  mutable slash_command_draft : bool;
  mutable pending_pastes : (string * string) list;
  mutable flash : string option;
  mutable flash_visible : bool;
  mutable history_search_open : bool;
  mutable vim_query_open : bool;
  mutable vim_normal_mode : bool;
  mutable vim_operator_pending : bool;
  mutable vim_insert_escape : bool;
  mutable wants_vim_search_key : bool;
  mutable history_navigating : bool;
  mutable edit_history_cleared : bool;
  mutable sparkle_dismissed : bool;
  mutable paste_burst_flush : string option;
  mutable placeholder_text : string;
}

let char_count text =
  let rec go i acc =
    if i >= String.length text then acc
    else
      let _, len =
        Codex_textarea_mouse_wrap.decode_cp text i
      in
      go (i + len) (acc + 1)
  in
  go 0 0

let next_large_paste_placeholder host count =
  ignore host;
  Printf.sprintf "[Pasted Content %d chars]" count

(* Recovered answers turn the draft into a prompt: escape
   any command prefix, append after a blank line, keep
   large drafts as atomic paste placeholders. *)
let append_recovered_drafts host drafts =
  host.sparkle_dismissed <- true;
  if host.is_bash_mode then begin
    host.is_bash_mode <- false;
    host.text <- "\\!" ^ host.text
  end
  else if
    (host.shell_commands_enabled && host.is_bash_mode)
    || host.slash_command_draft
  then begin
    let lead =
      Codex_composer_draft_attachments.trim_start_len host.text
    in
    host.text <-
      String.sub host.text 0 lead ^ "\\"
      ^ String.sub host.text lead (String.length host.text - lead)
  end;
  host.cursor <- String.length host.text;
  if host.text <> "" then host.text <- host.text ^ "\n\n";
  let count = char_count drafts in
  if count > large_paste_char_threshold then begin
    let placeholder = next_large_paste_placeholder host count in
    host.text <- host.text ^ placeholder;
    host.pending_pastes <- host.pending_pastes @ [ (placeholder, drafts) ]
  end
  else host.text <- host.text ^ drafts;
  host.cursor <- String.length host.text

let restore_inline_draft host ~reset_navigation draft_text draft_cursor =
  reset_navigation ();
  host.text <- draft_text;
  host.cursor <- draft_cursor;
  host.history_navigating <- false

let inline_flash host =
  if host.flash_visible then host.flash else None

let reset_vim_mode host =
  host.edit_history_cleared <- true;
  host.vim_normal_mode <- false;
  host.vim_operator_pending <- false

(* Refresh history at traversal start without resetting
   recalled entries: only on an empty, non-navigating
   composer, for recall keys or history search. *)
let copy_history_for_key host ~key_is_recall ~key_is_search
    ~handles_as_editing ~copy =
  let recall =
    host.text = "" && not host.history_navigating && key_is_recall
  in
  let search = key_is_search && not handles_as_editing in
  if (not host.history_search_open) && (recall || search) then begin
    copy ();
    host.history_navigating <- false;
    true
  end
  else false

(* Modal editing takes precedence over the containing
   view's submit/navigation keys; Up/Down stay available
   to inline choices, j/k keep vim behaviour. *)
let handles_key_as_editing host ~key_is_up_down ~key_is_submit_or_queue
    ~key_is_vim_up_down =
  host.history_search_open || host.vim_insert_escape
  || host.vim_operator_pending || host.wants_vim_search_key
  || (host.vim_normal_mode && not key_is_up_down
      && not key_is_submit_or_queue && key_is_vim_up_down)

type shell_prefix_handling = Interpret | Literal

let flush_pending_input_with_shell_prefix host handling ~apply_paste =
  (match host.paste_burst_flush with
   | Some text ->
       host.paste_burst_flush <- None;
       apply_paste text handling
   | None -> ())

let flush_pending_input host ~apply_paste =
  flush_pending_input_with_shell_prefix host Interpret ~apply_paste

let draft_preview host =
  ((if host.is_bash_mode then "!" else "›"), host.text)

let inline_input_height host ~desired_height width =
  desired_height (max 1 width)
  + (if host.history_search_open || host.vim_query_open then 1 else 0)
  + if host.flash_visible then 1 else 0

(* Cursor placement: flash row reserved at the bottom,
   then vim query / history search query row, else the
   textarea cursor. *)
let inline_cursor_pos host area ~query_cursor ~textarea_cursor =
  let area =
    { area with
      height =
        max 0 (area.height - if host.flash_visible then 1 else 0) }
  in
  let query_area =
    { x = area.x; y = max area.y (rect_bottom area - 1);
      width = area.width; height = min 1 area.height }
  in
  if host.vim_query_open || host.history_search_open then
    query_cursor query_area
  else textarea_cursor area

(* Rendered rows top-to-bottom: draft (or placeholder),
   query/footer row, flash row. *)
let render_inline_input host area ~draft_lines ~query_line =
  if rect_is_empty area then []
  else
    let rows = ref [] in
    let height = ref area.height in
    if host.flash_visible then begin
      height := max 0 (!height - 1);
      (match host.flash with
       | Some flash -> rows := flash :: !rows
       | None -> ())
    end;
    if host.vim_query_open || host.history_search_open then begin
      height := max 0 (!height - 1);
      (match query_line with
       | Some line -> rows := line :: !rows
       | None -> ())
    end;
    let draft =
      if host.text = "" && draft_lines = [] then [ host.placeholder_text ]
      else draft_lines
    in
    let draft = List.filteri (fun i _ -> i < !height) draft in
    draft @ List.rev !rows

(* ---- status_surface.rs ---- *)

type status_host = {
  mutable status_line_enabled : bool;
  mutable status_line_value : string option;
  mutable status_line_is_native : bool;
  mutable labeled_status_line : string option;
  mutable side_conversation_context_label : string option;
  mutable active_agent_label : string option;
  mutable vim_indicator : string option;
  mutable right_indicators : string option;
  mutable transition_active : bool;
  mutable popup_active : bool;
  mutable hint_override : bool;
  mutable restricted_disconnected_or_handoff : bool;
  mutable composer_empty : bool;
  mutable in_paste_burst : bool;
  mutable status_line_area : rect;
}

let mode_indicator_line host show_cycle_hint =
  ignore show_cycle_hint;
  let parts =
    List.filter_map Fun.id [ host.vim_indicator; host.right_indicators ]
  in
  match parts with
  | [] -> None
  | _ -> Some (String.concat " | " parts)

let set_status_line_enabled host enabled =
  if host.status_line_enabled = enabled then false
  else begin
    host.status_line_enabled <- enabled;
    true
  end

let set_side_conversation_context_label host label =
  if host.side_conversation_context_label = label then false
  else begin
    host.side_conversation_context_label <- label;
    true
  end

let rsplit_once text sep =
  let n = String.length text and m = String.length sep in
  let rec go i =
    if i < 0 then None
    else if i + m <= n && String.sub text i m = sep then
      Some (String.sub text 0 i, String.sub text (i + m) (n - i - m))
    else go (i - 1)
  in
  go (n - m)

let ends_with text suffix =
  let n = String.length text and m = String.length suffix in
  n >= m && String.sub text (n - m) m = suffix

(* The "to stop & leave" tail hides when reconnect/handoff
   owns the keys or the composer has a draft. *)
let visible_side_conversation_context_label host =
  match host.side_conversation_context_label with
  | None -> None
  | Some label ->
      if not (ends_with label " to stop & leave") then Some label
      else
        match rsplit_once label " · " with
        | None -> None
        | Some (without_stop, _) ->
            if
              host.popup_active || host.hint_override
              || host.restricted_disconnected_or_handoff
            then
              match rsplit_once without_stop " · " with
              | Some (context, cycle) when ends_with cycle " to cycle" ->
                  Some context
              | _ -> Some without_stop
            else if (not host.composer_empty) || host.in_paste_burst then
              Some without_stop
            else Some label

type status_line_focus = Focused | Unfocused

(* Native status carries the viewed-agent label even
   during a transient hint; non-native / unfocused /
   unlabeled surfaces use the raw value. *)
let with_status_surface_content host focus ~passive_labeled use_status =
  if not host.status_line_enabled then use_status None
  else
    let status = host.status_line_value in
    if
      (status <> None && not host.status_line_is_native)
      || host.active_agent_label = None || focus = Unfocused
    then use_status status
    else begin
      let next = passive_labeled () in
      if host.labeled_status_line <> next then
        host.labeled_status_line <- next;
      use_status host.labeled_status_line
    end

let active_status_transition host =
  if host.transition_active then Some () else None

let status_surface_height host ~width ~height ~focus ~status_height
    ~passive_labeled =
  ignore width;
  let height =
    if focus = Focused && active_status_transition host <> None then
      min height 1
    else height
  in
  with_status_surface_content host focus ~passive_labeled (fun status ->
      match status with
      | None -> 0
      | Some line -> status_height line height)

type footer_props = {
  mutable props_status_line_enabled : bool;
  mutable props_status_line_value : string option;
  mutable props_active_agent_label : string option;
}

let hint_footer_props host props =
  if props.props_status_line_enabled then begin
    props.props_status_line_enabled <- false;
    props.props_status_line_value <- None;
    props.props_active_agent_label <- None
  end;
  ignore host;
  props

(* Render: record the reserved area; a focused active
   transition paints its frame and schedules the next. *)
let render_status_surface host area ~focus ~transition_frame
    ~passive_labeled =
  host.status_line_area <- area;
  if rect_is_empty area then (None, false)
  else
    with_status_surface_content host focus ~passive_labeled (fun status ->
        if focus = Focused && active_status_transition host <> None then
          (transition_frame status area.width, true)
        else (status, false))

(* ---- warning_notice.rs ---- *)

let before_warning area warning =
  match warning with
  | None -> area
  | Some warning ->
      { area with width = max 0 (warning.x - area.x - 2) }

type warning_options = {
  warning_count : int;
  footer_interactive : bool;
  footer_text_width : int option;
}

type warning_host = {
  popup_none : bool;
  passive_line_shown : bool;
  hint_override : bool;
  flash_visible : bool;
  history_search_open : bool;
  vim_query_open : bool;
  quit_hint_visible : bool;
  shortcut_label : string;
}

let show_warning_notice host options =
  options.warning_count > 0
  && not options.footer_interactive
  && host.popup_none && host.passive_line_shown
  && not host.hint_override && not host.flash_visible
  && not host.history_search_open && not host.vim_query_open
  && not host.quit_hint_visible

let warning_labels host count =
  let plural = if count = 1 then "" else "s" in
  [ Printf.sprintf "⚠ %d warning%s · %s to view" count plural
      host.shortcut_label;
    Printf.sprintf "⚠ %d · %s" count host.shortcut_label;
    Printf.sprintf "⚠ %d" count ]

let display_width text = char_count text + 1 (* ⚠ is wide-ish *)

let warning_notice host count width =
  match warning_labels host count with
  | [ full; compact; count_line ] ->
      if display_width full <= width then full
      else if display_width compact <= width then compact
      else if display_width count_line <= width then count_line
      else String.sub count_line 0 (min width (String.length count_line))
  | _ -> ""

(* Warnings occupy the trailing edge of the hint row,
   budgeted to half the row (min 14) and yielding to
   footer navigation hints. *)
let warning_notice_layout host hint_area options =
  if (not (show_warning_notice host options)) || rect_is_empty hint_area
  then None
  else
    let available = max 0 (hint_area.width - 1) in
    let budget = min available (max 14 (available / 2)) in
    let budget =
      match options.footer_text_width with
      | None -> budget
      | Some hint_width ->
          min budget (max 0 (available - (min hint_width available + 2)))
    in
    let count_line = Printf.sprintf "⚠ %d" options.warning_count in
    if budget < display_width count_line then None
    else
      let line = warning_notice host options.warning_count budget in
      let width = display_width line in
      Some
        ( { x = max hint_area.x (rect_right hint_area - (width + 1));
            y = rect_bottom hint_area - 1; width; height = 1 },
          line )

(* ---- popup_state.rs ---- *)

type active_popup =
  | Popup_none
  | Popup_command of int (* required height at width *)
  | Popup_argument of int
  | Popup_file of int
  | Popup_skill of int
  | Popup_mention_v2 of int

type popup_state = {
  mutable refresh_cloud_plugins : bool;
  mutable active_plugin_query : char option;
  mutable active : active_popup;
  mutable model_command_description : string option;
  mutable daybreak_command_description : string option;
  mutable dismissed_command_token : string option;
  mutable dismissed_argument_token : string option;
  mutable restricted_input_mode : string option;
  mutable dismissed_file_token : string option;
  mutable current_file_query : string option;
  mutable dismissed_mention_token : string option;
}

let popup_state_default () =
  { refresh_cloud_plugins = false; active_plugin_query = None;
    active = Popup_none; model_command_description = None;
    daybreak_command_description = None;
    dismissed_command_token = None; dismissed_argument_token = None;
    restricted_input_mode = None; dismissed_file_token = None;
    current_file_query = None; dismissed_mention_token = None }

let popup_active state = state.active <> Popup_none

let is_above_composer popup = popup <> Popup_none

let required_height popup _width footer_total_height =
  let own =
    match popup with
    | Popup_none -> 0
    | Popup_command h | Popup_argument h | Popup_file h
    | Popup_skill h | Popup_mention_v2 h -> h
  in
  own + footer_total_height
