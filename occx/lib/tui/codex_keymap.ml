(* Transcribed from upstream codex-rs/tui/src/keymap.rs
   RuntimeKeymapData::built_in_defaults() (HEAD 52baeae),
   machine-extracted: every context/action pair in
   declaration order, including empty (unbound-by-default)
   actions. Linux defaults: composer undo = alt-z + F7
   (windows: ctrl-z; macos adds super-z), redo = undo with
   shift added. vim_search defaults live in
   keymap/vim_search.rs and chords/leader in keymap/chords.rs
   not yet transcribed.
   Resolution precedence upstream: context -> global
   fallback -> defaults (keymap.rs module doc). Depth
   pass: spec parser + conflict validation below.
   ococ reuse: lib/tui_keybind.ml structure is the wiring
   target; no dune dependency in this first pass. *)

type binding = { modifiers : string; key : string }
(* modifiers: "plain" | "ctrl" | "alt" | "shift" |
   "control+shift" | "control+alt" | "super" | ... as written
   upstream (plain/ctrl/alt/shift helpers vs raw KeyBinding).
   key: single char, or KeyCode name: Enter Tab Esc Left
   Right Up Down Home End PageUp PageDown Backspace Delete
   Insert F1..F12. *)

type entry = {
  context : string;
  action : string;
  bindings : binding list;
}

let defaults : entry list =
  [
  { context = "app"; action = "change_host"; bindings = [] };
  { context = "app"; action = "choose_cloud_environment"; bindings = [] };
  { context = "app"; action = "focus_main_composer"; bindings = [] };
  { context = "app"; action = "focus_sidebar_content"; bindings = [] };
  { context = "app"; action = "focus_sidebar_tabs"; bindings = [] };
  { context = "app"; action = "hide_pane"; bindings = [] };
  { context = "app"; action = "hide_all_sidebars"; bindings = [] };
  { context = "app"; action = "close_sidebar_tab"; bindings = [] };
  { context = "app"; action = "sidebar_up"; bindings = [] };
  { context = "app"; action = "sidebar_down"; bindings = [] };
  { context = "app"; action = "focus_pane_left"; bindings = [] };
  { context = "app"; action = "focus_pane_right"; bindings = [] };
  { context = "app"; action = "minimize_pane_width"; bindings = [] };
  { context = "app"; action = "maximize_pane_width"; bindings = [] };
  { context = "app"; action = "equalize_pane_widths"; bindings = [] };
  { context = "app"; action = "resize_panes"; bindings = [] };
  { context = "app"; action = "move_divider_left"; bindings = [] };
  { context = "app"; action = "move_divider_right"; bindings = [] };
  { context = "app"; action = "toggle_pane_zoom"; bindings = [] };
  { context = "app"; action = "open_agents"; bindings = [] };
  { context = "app"; action = "open_transcript"; bindings = [{ modifiers = "ctrl"; key = "t" }] };
  { context = "app"; action = "find_transcript"; bindings = [{ modifiers = "plain"; key = "F3" }] };
  { context = "app"; action = "select_transcript"; bindings = [] };
  { context = "app"; action = "focus_activity"; bindings = [{ modifiers = "plain"; key = "F4" }] };
  { context = "app"; action = "open_warnings"; bindings = [{ modifiers = "plain"; key = "F2" }] };
  { context = "app"; action = "open_external_editor"; bindings = [{ modifiers = "ctrl"; key = "g" }] };
  { context = "app"; action = "copy"; bindings = [{ modifiers = "ctrl"; key = "o" }] };
  { context = "app"; action = "clear_terminal"; bindings = [{ modifiers = "ctrl"; key = "l" }] };
  { context = "app"; action = "toggle_vim_mode"; bindings = [] };
  { context = "app"; action = "toggle_fast_mode"; bindings = [] };
  { context = "app"; action = "toggle_raw_output"; bindings = [{ modifiers = "alt"; key = "r" }] };
  { context = "app"; action = "toggle_side_conversation"; bindings = [{ modifiers = "ctrl"; key = "/" }] };
  { context = "chat"; action = "scroll_up"; bindings = [] };
  { context = "chat"; action = "scroll_down"; bindings = [] };
  { context = "chat"; action = "open_presets"; bindings = [] };
  { context = "chat"; action = "toggle_voice"; bindings = [{ modifiers = "plain"; key = "F8" }] };
  { context = "chat"; action = "toggle_voice_mute"; bindings = [{ modifiers = "plain"; key = "F9" }] };
  { context = "chat"; action = "chord_hints"; bindings = [] };
  { context = "chat"; action = "interrupt_turn"; bindings = [{ modifiers = "plain"; key = "Esc" }] };
  { context = "chat"; action = "decrease_reasoning_effort"; bindings = [{ modifiers = "alt"; key = "," }; { modifiers = "shift"; key = "Down" }] };
  { context = "chat"; action = "increase_reasoning_effort"; bindings = [{ modifiers = "alt"; key = "." }; { modifiers = "shift"; key = "Up" }] };
  { context = "chat"; action = "previous_permission_mode"; bindings = [] };
  { context = "chat"; action = "next_permission_mode"; bindings = [] };
  { context = "chat"; action = "edit_queued_message"; bindings = [{ modifiers = "shift"; key = "Left" }; { modifiers = "alt"; key = "Up" }] };
  { context = "chat"; action = "prompt_stack_back"; bindings = [{ modifiers = "shift"; key = "Right" }; { modifiers = "alt"; key = "Down" }] };
  { context = "chat"; action = "skip_question"; bindings = [{ modifiers = "ctrl"; key = "]" }] };
  { context = "composer"; action = "submit"; bindings = [{ modifiers = "plain"; key = "Enter" }] };
  { context = "composer"; action = "queue"; bindings = [{ modifiers = "plain"; key = "Tab" }] };
  { context = "composer"; action = "toggle_shortcuts"; bindings = [{ modifiers = "plain"; key = "?" }; { modifiers = "shift"; key = "?" }] };
  { context = "composer"; action = "history_search_previous"; bindings = [{ modifiers = "ctrl"; key = "r" }] };
  { context = "composer"; action = "history_search_next"; bindings = [{ modifiers = "ctrl"; key = "s" }] };
  { context = "composer"; action = "undo"; bindings = [{ modifiers = "alt"; key = "z" }; { modifiers = "plain"; key = "F7" }] };
  { context = "composer"; action = "redo"; bindings = [{ modifiers = "alt+shift"; key = "z" }; { modifiers = "shift"; key = "F7" }] };
  { context = "editor"; action = "insert_newline"; bindings = [{ modifiers = "ctrl"; key = "j" }; { modifiers = "ctrl"; key = "m" }; { modifiers = "plain"; key = "Enter" }; { modifiers = "shift"; key = "Enter" }; { modifiers = "alt"; key = "Enter" }] };
  { context = "editor"; action = "move_left"; bindings = [{ modifiers = "plain"; key = "Left" }; { modifiers = "ctrl"; key = "b" }] };
  { context = "editor"; action = "move_right"; bindings = [{ modifiers = "plain"; key = "Right" }; { modifiers = "ctrl"; key = "f" }] };
  { context = "editor"; action = "move_up"; bindings = [{ modifiers = "plain"; key = "Up" }; { modifiers = "ctrl"; key = "p" }] };
  { context = "editor"; action = "move_down"; bindings = [{ modifiers = "plain"; key = "Down" }; { modifiers = "ctrl"; key = "n" }] };
  { context = "editor"; action = "move_word_left"; bindings = [{ modifiers = "alt"; key = "b" }; { modifiers = "alt"; key = "Left" }; { modifiers = "control"; key = "Left" }] };
  { context = "editor"; action = "move_word_right"; bindings = [{ modifiers = "alt"; key = "f" }; { modifiers = "alt"; key = "Right" }; { modifiers = "control"; key = "Right" }] };
  { context = "editor"; action = "move_line_start"; bindings = [{ modifiers = "plain"; key = "Home" }; { modifiers = "ctrl"; key = "a" }; { modifiers = "super"; key = "Left" }] };
  { context = "editor"; action = "move_line_end"; bindings = [{ modifiers = "plain"; key = "End" }; { modifiers = "ctrl"; key = "e" }; { modifiers = "super"; key = "Right" }] };
  { context = "editor"; action = "delete_backward"; bindings = [{ modifiers = "plain"; key = "Backspace" }; { modifiers = "shift"; key = "Backspace" }; { modifiers = "ctrl"; key = "h" }] };
  { context = "editor"; action = "delete_forward"; bindings = [{ modifiers = "plain"; key = "Delete" }; { modifiers = "shift"; key = "Delete" }; { modifiers = "ctrl"; key = "d" }] };
  { context = "editor"; action = "delete_backward_word"; bindings = [{ modifiers = "alt"; key = "Backspace" }; { modifiers = "ctrl"; key = "Backspace" }; { modifiers = "control+shift"; key = "Backspace" }; { modifiers = "ctrl"; key = "w" }; { modifiers = "control+alt"; key = "h" }] };
  { context = "editor"; action = "delete_forward_word"; bindings = [{ modifiers = "alt"; key = "Delete" }; { modifiers = "ctrl"; key = "Delete" }; { modifiers = "control+shift"; key = "Delete" }; { modifiers = "alt"; key = "d" }] };
  { context = "editor"; action = "kill_line_start"; bindings = [{ modifiers = "ctrl"; key = "u" }; { modifiers = "super"; key = "Backspace" }] };
  { context = "editor"; action = "kill_whole_line"; bindings = [] };
  { context = "editor"; action = "kill_line_end"; bindings = [{ modifiers = "ctrl"; key = "k" }] };
  { context = "editor"; action = "yank"; bindings = [{ modifiers = "ctrl"; key = "y" }] };
  { context = "vim_normal"; action = "enter_insert"; bindings = [{ modifiers = "plain"; key = "i" }; { modifiers = "plain"; key = "Insert" }] };
  { context = "vim_normal"; action = "append_after_cursor"; bindings = [{ modifiers = "plain"; key = "a" }] };
  { context = "vim_normal"; action = "append_line_end"; bindings = [{ modifiers = "shift"; key = "a" }; { modifiers = "plain"; key = "A" }] };
  { context = "vim_normal"; action = "insert_line_start"; bindings = [{ modifiers = "shift"; key = "i" }; { modifiers = "plain"; key = "I" }] };
  { context = "vim_normal"; action = "open_line_below"; bindings = [{ modifiers = "plain"; key = "o" }] };
  { context = "vim_normal"; action = "open_line_above"; bindings = [{ modifiers = "shift"; key = "o" }; { modifiers = "plain"; key = "O" }] };
  { context = "vim_normal"; action = "enter_replace_mode"; bindings = [{ modifiers = "shift"; key = "r" }; { modifiers = "plain"; key = "R" }] };
  { context = "vim_normal"; action = "move_left"; bindings = [{ modifiers = "plain"; key = "h" }; { modifiers = "plain"; key = "Left" }] };
  { context = "vim_normal"; action = "move_right"; bindings = [{ modifiers = "plain"; key = "l" }; { modifiers = "plain"; key = "Right" }] };
  { context = "vim_normal"; action = "move_up"; bindings = [{ modifiers = "plain"; key = "k" }; { modifiers = "plain"; key = "Up" }] };
  { context = "vim_normal"; action = "move_down"; bindings = [{ modifiers = "plain"; key = "j" }; { modifiers = "plain"; key = "Down" }] };
  { context = "vim_normal"; action = "move_word_forward"; bindings = [{ modifiers = "plain"; key = "w" }] };
  { context = "vim_normal"; action = "move_word_backward"; bindings = [{ modifiers = "plain"; key = "b" }] };
  { context = "vim_normal"; action = "move_word_end"; bindings = [{ modifiers = "plain"; key = "e" }] };
  { context = "vim_normal"; action = "move_line_start"; bindings = [{ modifiers = "plain"; key = "0" }] };
  { context = "vim_normal"; action = "move_line_end"; bindings = [{ modifiers = "plain"; key = "$" }; { modifiers = "shift"; key = "$" }] };
  { context = "vim_normal"; action = "find_forward"; bindings = [{ modifiers = "plain"; key = "f" }] };
  { context = "vim_normal"; action = "find_backward"; bindings = [{ modifiers = "shift"; key = "f" }] };
  { context = "vim_normal"; action = "till_forward"; bindings = [{ modifiers = "plain"; key = "t" }] };
  { context = "vim_normal"; action = "till_backward"; bindings = [{ modifiers = "shift"; key = "t" }] };
  { context = "vim_normal"; action = "jump_top"; bindings = [] };
  { context = "vim_normal"; action = "jump_bottom"; bindings = [{ modifiers = "shift"; key = "g" }; { modifiers = "plain"; key = "G" }] };
  { context = "vim_normal"; action = "delete_char"; bindings = [{ modifiers = "plain"; key = "x" }] };
  { context = "vim_normal"; action = "replace_char"; bindings = [{ modifiers = "plain"; key = "r" }] };
  { context = "vim_normal"; action = "toggle_case"; bindings = [{ modifiers = "plain"; key = "~" }; { modifiers = "shift"; key = "~" }] };
  { context = "vim_normal"; action = "repeat_last_change"; bindings = [{ modifiers = "plain"; key = "." }] };
  { context = "vim_normal"; action = "substitute_char"; bindings = [{ modifiers = "plain"; key = "s" }] };
  { context = "vim_normal"; action = "delete_to_line_end"; bindings = [{ modifiers = "shift"; key = "d" }; { modifiers = "plain"; key = "D" }] };
  { context = "vim_normal"; action = "change_to_line_end"; bindings = [{ modifiers = "shift"; key = "c" }; { modifiers = "plain"; key = "C" }] };
  { context = "vim_normal"; action = "yank_line"; bindings = [{ modifiers = "shift"; key = "y" }; { modifiers = "plain"; key = "Y" }] };
  { context = "vim_normal"; action = "paste_before"; bindings = [{ modifiers = "shift"; key = "p" }; { modifiers = "plain"; key = "P" }] };
  { context = "vim_normal"; action = "delete_char_backward"; bindings = [{ modifiers = "shift"; key = "x" }; { modifiers = "plain"; key = "X" }] };
  { context = "vim_normal"; action = "substitute_line"; bindings = [{ modifiers = "shift"; key = "s" }; { modifiers = "plain"; key = "S" }] };
  { context = "vim_normal"; action = "paste_after"; bindings = [{ modifiers = "plain"; key = "p" }] };
  { context = "vim_normal"; action = "start_delete_operator"; bindings = [{ modifiers = "plain"; key = "d" }] };
  { context = "vim_normal"; action = "start_yank_operator"; bindings = [{ modifiers = "plain"; key = "y" }] };
  { context = "vim_normal"; action = "start_change_operator"; bindings = [{ modifiers = "plain"; key = "c" }] };
  { context = "vim_normal"; action = "undo"; bindings = [{ modifiers = "plain"; key = "u" }] };
  { context = "vim_normal"; action = "redo"; bindings = [{ modifiers = "ctrl"; key = "r" }] };
  { context = "vim_normal"; action = "cancel_operator"; bindings = [{ modifiers = "plain"; key = "Esc" }] };
  { context = "vim_operator"; action = "delete_line"; bindings = [{ modifiers = "plain"; key = "d" }] };
  { context = "vim_operator"; action = "yank_line"; bindings = [{ modifiers = "plain"; key = "y" }] };
  { context = "vim_operator"; action = "motion_left"; bindings = [{ modifiers = "plain"; key = "h" }] };
  { context = "vim_operator"; action = "motion_right"; bindings = [{ modifiers = "plain"; key = "l" }] };
  { context = "vim_operator"; action = "motion_up"; bindings = [{ modifiers = "plain"; key = "k" }] };
  { context = "vim_operator"; action = "motion_down"; bindings = [{ modifiers = "plain"; key = "j" }] };
  { context = "vim_operator"; action = "motion_word_forward"; bindings = [{ modifiers = "plain"; key = "w" }] };
  { context = "vim_operator"; action = "motion_word_backward"; bindings = [{ modifiers = "plain"; key = "b" }] };
  { context = "vim_operator"; action = "motion_word_end"; bindings = [{ modifiers = "plain"; key = "e" }] };
  { context = "vim_operator"; action = "motion_line_start"; bindings = [{ modifiers = "plain"; key = "0" }] };
  { context = "vim_operator"; action = "motion_line_end"; bindings = [{ modifiers = "plain"; key = "$" }; { modifiers = "shift"; key = "$" }] };
  { context = "vim_operator"; action = "motion_find_forward"; bindings = [{ modifiers = "plain"; key = "f" }] };
  { context = "vim_operator"; action = "motion_find_backward"; bindings = [{ modifiers = "shift"; key = "f" }] };
  { context = "vim_operator"; action = "motion_till_forward"; bindings = [{ modifiers = "plain"; key = "t" }] };
  { context = "vim_operator"; action = "motion_till_backward"; bindings = [{ modifiers = "shift"; key = "t" }] };
  { context = "vim_operator"; action = "motion_jump_top"; bindings = [] };
  { context = "vim_operator"; action = "motion_jump_bottom"; bindings = [{ modifiers = "shift"; key = "g" }; { modifiers = "plain"; key = "G" }] };
  { context = "vim_operator"; action = "select_inner_text_object"; bindings = [{ modifiers = "plain"; key = "i" }] };
  { context = "vim_operator"; action = "select_around_text_object"; bindings = [{ modifiers = "plain"; key = "a" }] };
  { context = "vim_operator"; action = "cancel"; bindings = [{ modifiers = "plain"; key = "Esc" }] };
  { context = "vim_text_object"; action = "word"; bindings = [{ modifiers = "plain"; key = "w" }] };
  { context = "vim_text_object"; action = "big_word"; bindings = [{ modifiers = "shift"; key = "w" }; { modifiers = "plain"; key = "W" }] };
  { context = "vim_text_object"; action = "parentheses"; bindings = [{ modifiers = "plain"; key = "(" }; { modifiers = "shift"; key = "(" }; { modifiers = "plain"; key = "b" }] };
  { context = "vim_text_object"; action = "brackets"; bindings = [{ modifiers = "plain"; key = "[" }] };
  { context = "vim_text_object"; action = "braces"; bindings = [{ modifiers = "plain"; key = "{" }; { modifiers = "shift"; key = "{" }; { modifiers = "plain"; key = "}" }; { modifiers = "shift"; key = "}" }; { modifiers = "shift"; key = "b" }; { modifiers = "plain"; key = "B" }] };
  { context = "vim_text_object"; action = "double_quote"; bindings = [{ modifiers = "plain"; key = "\"" }; { modifiers = "shift"; key = "\"" }] };
  { context = "vim_text_object"; action = "single_quote"; bindings = [{ modifiers = "plain"; key = "\\" }] };
  { context = "vim_text_object"; action = "backtick"; bindings = [{ modifiers = "plain"; key = "`" }] };
  { context = "vim_text_object"; action = "cancel"; bindings = [{ modifiers = "plain"; key = "Esc" }] };
  { context = "pager"; action = "scroll_up"; bindings = [{ modifiers = "plain"; key = "Up" }; { modifiers = "plain"; key = "k" }] };
  { context = "pager"; action = "scroll_down"; bindings = [{ modifiers = "plain"; key = "Down" }; { modifiers = "plain"; key = "j" }] };
  { context = "pager"; action = "page_up"; bindings = [{ modifiers = "plain"; key = "PageUp" }; { modifiers = "shift"; key = " " }; { modifiers = "ctrl"; key = "b" }] };
  { context = "pager"; action = "page_down"; bindings = [{ modifiers = "plain"; key = "PageDown" }; { modifiers = "plain"; key = " " }; { modifiers = "ctrl"; key = "f" }] };
  { context = "pager"; action = "half_page_up"; bindings = [{ modifiers = "ctrl"; key = "u" }] };
  { context = "pager"; action = "half_page_down"; bindings = [{ modifiers = "ctrl"; key = "d" }] };
  { context = "pager"; action = "jump_top"; bindings = [{ modifiers = "plain"; key = "Home" }] };
  { context = "pager"; action = "jump_bottom"; bindings = [{ modifiers = "plain"; key = "End" }] };
  { context = "pager"; action = "close"; bindings = [{ modifiers = "plain"; key = "q" }; { modifiers = "ctrl"; key = "c" }] };
  { context = "pager"; action = "close_transcript"; bindings = [{ modifiers = "ctrl"; key = "t" }] };
  { context = "pager"; action = "find"; bindings = [{ modifiers = "plain"; key = "F3" }; { modifiers = "plain"; key = "/" }] };
  { context = "pager"; action = "mark_markdown"; bindings = [{ modifiers = "plain"; key = "m" }] };
  { context = "pager"; action = "chord_hints"; bindings = [] };
  { context = "list"; action = "move_up"; bindings = [{ modifiers = "plain"; key = "Up" }; { modifiers = "ctrl"; key = "p" }; { modifiers = "ctrl"; key = "k" }; { modifiers = "plain"; key = "k" }] };
  { context = "list"; action = "move_down"; bindings = [{ modifiers = "plain"; key = "Down" }; { modifiers = "ctrl"; key = "n" }; { modifiers = "ctrl"; key = "j" }; { modifiers = "plain"; key = "j" }] };
  { context = "list"; action = "move_left"; bindings = [{ modifiers = "plain"; key = "Left" }; { modifiers = "ctrl"; key = "h" }] };
  { context = "list"; action = "move_right"; bindings = [{ modifiers = "plain"; key = "Right" }; { modifiers = "ctrl"; key = "l" }] };
  { context = "list"; action = "page_up"; bindings = [{ modifiers = "plain"; key = "PageUp" }; { modifiers = "ctrl"; key = "b" }] };
  { context = "list"; action = "page_down"; bindings = [{ modifiers = "plain"; key = "PageDown" }; { modifiers = "ctrl"; key = "f" }] };
  { context = "list"; action = "jump_top"; bindings = [{ modifiers = "plain"; key = "Home" }] };
  { context = "list"; action = "jump_bottom"; bindings = [{ modifiers = "plain"; key = "End" }] };
  { context = "list"; action = "accept"; bindings = [{ modifiers = "plain"; key = "Enter" }] };
  { context = "list"; action = "cancel"; bindings = [{ modifiers = "plain"; key = "Esc" }] };
  { context = "list"; action = "chord_hints"; bindings = [] };
  { context = "agents"; action = "next_group"; bindings = [{ modifiers = "shift"; key = "Down" }; { modifiers = "shift"; key = "j" }] };
  { context = "agents"; action = "previous_group"; bindings = [{ modifiers = "shift"; key = "Up" }; { modifiers = "shift"; key = "k" }] };
  { context = "agents"; action = "resume"; bindings = [{ modifiers = "plain"; key = "o" }] };
  { context = "agents"; action = "search"; bindings = [{ modifiers = "plain"; key = "/" }; { modifiers = "plain"; key = "F3" }] };
  { context = "agents"; action = "new_task"; bindings = [{ modifiers = "plain"; key = "n" }] };
  { context = "agents"; action = "new_worktree"; bindings = [{ modifiers = "plain"; key = "w" }] };
  { context = "agents"; action = "fork"; bindings = [{ modifiers = "plain"; key = "f" }] };
  { context = "agents"; action = "rename"; bindings = [{ modifiers = "plain"; key = "r" }] };
  { context = "agents"; action = "stop"; bindings = [{ modifiers = "plain"; key = "x" }] };
  { context = "agents"; action = "archive"; bindings = [{ modifiers = "plain"; key = "a" }] };
  { context = "agents"; action = "delete"; bindings = [{ modifiers = "plain"; key = "Backspace" }] };
  { context = "agents"; action = "hide"; bindings = [{ modifiers = "plain"; key = "h" }] };
  { context = "agents"; action = "toggle_pin"; bindings = [{ modifiers = "plain"; key = "p" }] };
  { context = "agents"; action = "toggle_grouping"; bindings = [{ modifiers = "ctrl"; key = "g" }] };
  { context = "agents"; action = "chord_hints"; bindings = [] };
  { context = "approval"; action = "open_fullscreen"; bindings = [{ modifiers = "ctrl"; key = "a" }; { modifiers = "control+shift"; key = "a" }] };
  { context = "approval"; action = "open_thread"; bindings = [{ modifiers = "plain"; key = "o" }] };
  { context = "approval"; action = "approve"; bindings = [{ modifiers = "plain"; key = "y" }] };
  { context = "approval"; action = "approve_for_session"; bindings = [{ modifiers = "plain"; key = "a" }] };
  { context = "approval"; action = "approve_for_prefix"; bindings = [{ modifiers = "plain"; key = "p" }] };
  { context = "approval"; action = "deny"; bindings = [{ modifiers = "plain"; key = "d" }] };
  { context = "approval"; action = "decline"; bindings = [{ modifiers = "plain"; key = "Esc" }; { modifiers = "plain"; key = "n" }] };
  { context = "approval"; action = "cancel"; bindings = [{ modifiers = "plain"; key = "c" }] };
  { context = "approval"; action = "chord_hints"; bindings = [] };
  { context = "vim_search"; action = "forward"; bindings = [{ modifiers = "plain"; key = "/" }] };
  { context = "vim_search"; action = "backward"; bindings = [{ modifiers = "plain"; key = "?" }; { modifiers = "shift"; key = "?" }] };
  { context = "vim_search"; action = "next"; bindings = [{ modifiers = "plain"; key = "n" }] };
  { context = "vim_search"; action = "previous"; bindings = [{ modifiers = "plain"; key = "N" }; { modifiers = "shift"; key = "n" }] };
  ]

let contexts =
  [ "app"; "chat"; "composer"; "editor"; "vim_normal";
    "vim_operator"; "vim_text_object"; "vim_search"; "pager";
    "list"; "agents"; "approval" ]

let bindings_for context action =
  match
    List.find_opt
      (fun e -> e.context = context && e.action = action)
      defaults
  with
  | Some e -> e.bindings
  | None -> []

let is_bound context action modifiers key =
  List.exists
    (fun b -> b.modifiers = modifiers && b.key = key)
    (bindings_for context action)

(* Canonical spec string, e.g. "ctrl-t", "shift-enter", "esc",
   "?" — shape used by config tui.keymap.<context>.<action>
   and key_hint display. Parser + conflict validation
   at the end of this module. *)
let spec_of_binding b =
  let k =
    if String.length b.key = 1 then b.key
    else String.lowercase_ascii b.key
  in
  match b.modifiers with
  | "plain" -> k
  | m -> m ^ "-" ^ k

let reserved_ctrl_z = "ctrl-z is reserved for suspend"

(* --- spec parser + conflict validation (keymap.rs
   parse_keybinding / validate_conflicts) --- *)
(* parse_keybinding: consume exact lowercase modifier
   prefixes ctrl/alt/shift/super (duplicates collapse, as
   a modifier set), the remainder rejoined with '-' is
   the key name, so "page-up", "alt-minus", "alt--" and
   "-" all parse.  A single character (one Unicode
   scalar) is a literal key; named keys are exactly
   enter/tab/backspace/esc/delete/up/down/left/right/
   home/end/page-up/page-down/space/minus; fN parses as
   a u8 and must lie in 1..=24.  No trimming and no
   aliases: "Ctrl-a", "return", "pgup" do not parse.
   Errors carry upstream-style wording; ctrl-z is
   reserved for suspend. *)
let canonical_key k =
  match k with
  | "enter" -> Some "Enter"
  | "tab" -> Some "Tab"
  | "backspace" -> Some "Backspace"
  | "esc" -> Some "Esc"
  | "delete" -> Some "Delete"
  | "up" -> Some "Up"
  | "down" -> Some "Down"
  | "left" -> Some "Left"
  | "right" -> Some "Right"
  | "home" -> Some "Home"
  | "end" -> Some "End"
  | "page-up" -> Some "PageUp"
  | "page-down" -> Some "PageDown"
  | "space" -> Some " "
  | "minus" -> Some "-"
  | _ when String.length k > 1 && k.[0] = 'f' ->
      let digits = String.sub k 1 (String.length k - 1) in
      let digits =
        if String.length digits > 0 && digits.[0] = '+' then
          String.sub digits 1 (String.length digits - 1)
        else digits
      in
      if
        digits <> ""
        && String.for_all (fun c -> c >= '0' && c <= '9') digits
      then
        match int_of_string_opt digits with
        | Some n when n >= 1 && n <= 24 -> Some ("F" ^ string_of_int n)
        | _ -> None
      else None
  | _ ->
      (* One Unicode scalar: lead byte length covers all. *)
      let n = String.length k in
      if n = 0 then None
      else
        let lead = Char.code k.[0] in
        let len =
          if lead < 0x80 then 1
          else if lead < 0xE0 then 2
          else if lead < 0xF0 then 3
          else 4
        in
        if len = n then Some k else None

let parse_spec spec =
  let parts = String.split_on_char '-' spec in
  let rec mods acc = function
    | [] -> Error ("empty keybinding: " ^ spec)
    | m :: rest -> (
        match m with
        | ("ctrl" | "alt" | "shift" | "super") when rest <> [] ->
            mods (if List.mem m acc then acc else m :: acc) rest
        | _ ->
            let key = String.concat "-" (m :: rest) in
            match canonical_key key with
            | None -> Error ("unknown key: " ^ key)
            | Some k ->
                let modifiers =
                  match List.rev acc with
                  | [] -> "plain"
                  | ms -> String.concat "+" ms
                in
                Ok { modifiers; key = k })
  in
  match mods [] parts with
  | Ok b when b.modifiers = "ctrl" && b.key = "z" ->
      Error reserved_ctrl_z
  | r -> r

(* Same (modifiers,key) bound to two actions in one
   context is a conflict; returns (context, spec, actions). *)
let validate_conflicts entries =
  let seen = Hashtbl.create 64 in
  let conflicts = ref [] in
  List.iter
    (fun (context, action, bindings) ->
      List.iter
        (fun b ->
          let id = (context, b.modifiers, b.key) in
          match Hashtbl.find_opt seen id with
          | Some other when other <> action ->
              conflicts :=
                (context, spec_of_binding b, [ other; action ])
                :: !conflicts
          | _ -> Hashtbl.replace seen id action)
        bindings)
    entries;
  List.rev !conflicts

let default_conflicts () =
  validate_conflicts
    (List.map (fun e -> (e.context, e.action, e.bindings)) defaults)
