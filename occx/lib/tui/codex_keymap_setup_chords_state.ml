(* Keymap setup picker/edit/capture/debug + chord
   resolution/validation/matcher decision layer.
   Upstream: keymap_setup.rs (49 tests) +
   keymap/chords_tests.rs (32 tests) at 52baeae, with
   keymap_setup/{actions,picker,capture,debug}.rs and
   keymap/chords.rs (+ leader_defaults) semantics.
   Fail-open first: Ctrl-C / Esc / Ctrl-Z / copy / quit
   strokes can never be captured into a chord that
   swallows them, plain printable prefixes outside Vim
   never intercept text input, duplicate/shadowing
   chords are rejected with the conflicting action
   named, dispatch tokens never clear a pending chord,
   and a context change or timeout discards the prefix
   before the next stroke is routed.
   Reuses Codex_keymap_setup_capture_surface (action
   menu, edit intents, capture serialization, debug
   lines), Codex_keymap_catalog (default summaries),
   and Codex_keymap_chords_leader (contexts, leader
   defaults, action inventory).  Deviations found
   against the upstream model and fixed here (not in
   the reused modules, whose other consumers pin the
   old shapes): catalog had 165 of 183 actions (the
   18 feature-gated rows were missing), composer
   undo/redo defaults were stale (u/ctrl-r instead of
   alt-z/f7 and alt-shift-z/shift-f7), the chord
   matcher ignored contexts/timeout/persistence and
   swallowed non-matching completions, list reserved
   bindings held only 2 of 4 entries, and action
   overlap missed the composer undo/redo-vs-Vim and
   side-pane-vs-list/pager exceptions.
   ococ overlap: tui_dialog picker + tui_input key
   decoding shapes registered only; keymap policy is
   codex surface. *)

module Capture = Codex_keymap_setup_capture_surface
module Catalog = Codex_keymap_catalog
module K = Codex_keymap_chords_leader

let contains haystack needle =
  let n = String.length needle and h = String.length haystack in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let starts_with s prefix =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

(* ---- action catalog (keymap_setup/actions.rs) ---- *)

type feature = No_feature | Fast_mode | Multi_backend | Workspace

type descriptor = {
  context : string;
  context_label : string;
  action : string;
  feature : feature;
  description : string;
}

let d context context_label action feature description =
  { context; context_label; action; feature; description }

let descriptors =
  [
    d "global" "Global" "change_host" Multi_backend "Change where a new conversation runs.";
    d "global" "Global" "focus_main_composer" Workspace "Focus the main conversation composer. A matching Agents binding takes priority in Command Center.";
    d "global" "Global" "focus_sidebar_tabs" Workspace "Open the sidebar tab chooser.";
    d "global" "Global" "focus_sidebar_content" Workspace "Focus the side conversation, or hide it when already focused.";
    d "global" "Global" "hide_pane" Workspace "Hide the focused sidebar pane.";
    d "global" "Global" "hide_all_sidebars" Workspace "Show the main conversation only with a key chord. A matching Agents binding takes priority in Command Center.";
    d "global" "Global" "close_sidebar_tab" Workspace "Close the active sidebar tab.";
    d "global" "Global" "sidebar_up" Workspace "Switch to the previous sidebar tab.";
    d "global" "Global" "sidebar_down" Workspace "Switch to the next sidebar tab.";
    d "global" "Global" "focus_pane_left" Workspace "Focus the parent conversation.";
    d "global" "Global" "focus_pane_right" Workspace "Focus the open side conversation.";
    d "global" "Global" "minimize_pane_width" Workspace "Minimize the focused pane width.";
    d "global" "Global" "maximize_pane_width" Workspace "Maximize the focused pane width.";
    d "global" "Global" "equalize_pane_widths" Workspace "Equalize visible pane widths.";
    d "global" "Global" "resize_panes" Workspace "Enter keyboard resize mode for visible dividers.";
    d "global" "Global" "move_divider_left" Workspace "Move the divider left when the side pane has focus.";
    d "global" "Global" "move_divider_right" Workspace "Move the divider right when the side pane has focus.";
    d "global" "Global" "toggle_pane_zoom" Workspace "Zoom or restore the focused pane.";
    d "global" "Global" "open_agents" No_feature "Open and focus Command Center. A matching Agents binding takes priority there.";
    d "global" "Global" "open_transcript" No_feature "Open the transcript overlay.";
    d "global" "Global" "find_transcript" No_feature "Find text in the full transcript.";
    d "global" "Global" "focus_activity" No_feature "Focus transcript activity groups to expand or collapse their details.";
    d "global" "Global" "open_external_editor" No_feature "Open the current draft in an external editor.";
    d "global" "Global" "copy" No_feature "Copy the last agent response to the clipboard.";
    d "global" "Global" "clear_terminal" No_feature "Clear the terminal UI.";
    d "global" "Global" "toggle_vim_mode" No_feature "Turn Vim composer mode on or off.";
    d "global" "Global" "toggle_fast_mode" Fast_mode "Turn Fast mode on or off.";
    d "global" "Global" "toggle_raw_output" No_feature "Toggle raw scrollback mode.";
    d "global" "Global" "toggle_side_conversation" No_feature "Switch between a side conversation and its parent.";
    d "global" "Global" "leader" No_feature "Set the prefix used by shared leader shortcuts.";
    d "chat" "Chat" "interrupt_turn" No_feature "Interrupt the active turn.";
    d "chat" "Chat" "decrease_reasoning_effort" No_feature "Decrease reasoning effort.";
    d "chat" "Chat" "increase_reasoning_effort" No_feature "Increase reasoning effort.";
    d "chat" "Chat" "previous_permission_mode" No_feature "Switch to the previous available permission mode.";
    d "chat" "Chat" "next_permission_mode" No_feature "Switch to the next available permission mode.";
    d "chat" "Chat" "edit_queued_message" No_feature "Move forward through questions, then edit the last queued message.";
    d "chat" "Chat" "prompt_stack_back" No_feature "Move back through questions toward the composer.";
    d "chat" "Chat" "skip_question" No_feature "Skip the focused question.";
    d "chat" "Chat" "toggle_voice" No_feature "Start or stop a voice conversation.";
    d "chat" "Chat" "open_presets" No_feature "Run or save reusable inputs.";
    d "chat" "Chat" "toggle_voice_mute" No_feature "Mute or unmute the voice microphone.";
    d "chat" "Chat" "scroll_up" No_feature "Scroll up by one row.";
    d "chat" "Chat" "scroll_down" No_feature "Scroll down by one row.";
    d "composer" "Composer" "submit" No_feature "Submit the current composer draft.";
    d "composer" "Composer" "queue" No_feature "Queue the draft while a task is running.";
    d "composer" "Composer" "toggle_shortcuts" No_feature "Show or hide the composer shortcut overlay.";
    d "composer" "Composer" "history_search_previous" No_feature "Open history search or move to the previous match.";
    d "composer" "Composer" "history_search_next" No_feature "Move to the next history search match.";
    d "composer" "Composer" "undo" No_feature "Undo the last composer edit.";
    d "composer" "Composer" "redo" No_feature "Redo the last composer edit.";
    d "editor" "Editor" "insert_newline" No_feature "Insert a newline in the editor.";
    d "editor" "Editor" "move_left" No_feature "Move the cursor left.";
    d "editor" "Editor" "move_right" No_feature "Move the cursor right.";
    d "editor" "Editor" "move_up" No_feature "Move the cursor up.";
    d "editor" "Editor" "move_down" No_feature "Move the cursor down.";
    d "editor" "Editor" "move_word_left" No_feature "Move to the beginning of the previous word.";
    d "editor" "Editor" "move_word_right" No_feature "Move to the end of the next word.";
    d "editor" "Editor" "move_line_start" No_feature "Move to the beginning of the line.";
    d "editor" "Editor" "move_line_end" No_feature "Move to the end of the line.";
    d "editor" "Editor" "delete_backward" No_feature "Delete one grapheme to the left.";
    d "editor" "Editor" "delete_forward" No_feature "Delete one grapheme to the right.";
    d "editor" "Editor" "delete_backward_word" No_feature "Delete the previous word.";
    d "editor" "Editor" "delete_forward_word" No_feature "Delete the next word.";
    d "editor" "Editor" "kill_line_start" No_feature "Delete from cursor to line start.";
    d "editor" "Editor" "kill_whole_line" No_feature "Delete the current line.";
    d "editor" "Editor" "kill_line_end" No_feature "Delete from cursor to line end.";
    d "editor" "Editor" "yank" No_feature "Paste the kill buffer.";
    d "vim_normal" "Vim normal" "enter_insert" No_feature "Enter insert mode at the cursor.";
    d "vim_normal" "Vim normal" "append_after_cursor" No_feature "Enter insert mode after the cursor.";
    d "vim_normal" "Vim normal" "append_line_end" No_feature "Enter insert mode at end of line.";
    d "vim_normal" "Vim normal" "insert_line_start" No_feature "Enter insert mode at the first non-blank character.";
    d "vim_normal" "Vim normal" "open_line_below" No_feature "Open a new line below and enter insert mode.";
    d "vim_normal" "Vim normal" "open_line_above" No_feature "Open a new line above and enter insert mode.";
    d "vim_normal" "Vim normal" "enter_replace_mode" No_feature "Enter replace mode and overwrite characters.";
    d "vim_normal" "Vim normal" "move_left" No_feature "Move left in Vim normal mode.";
    d "vim_normal" "Vim normal" "move_right" No_feature "Move right in Vim normal mode.";
    d "vim_normal" "Vim normal" "move_up" No_feature "Move up or recall older history in Vim normal mode.";
    d "vim_normal" "Vim normal" "move_down" No_feature "Move down or recall newer history in Vim normal mode.";
    d "vim_normal" "Vim normal" "move_word_forward" No_feature "Move to the start of the next word.";
    d "vim_normal" "Vim normal" "move_word_backward" No_feature "Move to the start of the previous word.";
    d "vim_normal" "Vim normal" "move_word_end" No_feature "Move to the end of the current or next word.";
    d "vim_normal" "Vim normal" "move_line_start" No_feature "Move to the start of the line.";
    d "vim_normal" "Vim normal" "move_line_end" No_feature "Move to the end of the line.";
    d "vim_normal" "Vim normal" "find_forward" No_feature "Find the next character on the current line.";
    d "vim_normal" "Vim normal" "find_backward" No_feature "Find the previous character on the current line.";
    d "vim_normal" "Vim normal" "till_forward" No_feature "Stop before the next character on the current line.";
    d "vim_normal" "Vim normal" "till_backward" No_feature "Stop after the previous character on the current line.";
    d "vim_normal" "Vim normal" "jump_top" No_feature "Jump to the first buffer line.";
    d "vim_normal" "Vim normal" "jump_bottom" No_feature "Jump to the last buffer line.";
    d "vim_normal" "Vim normal" "delete_char" No_feature "Delete the character under the cursor.";
    d "vim_normal" "Vim normal" "replace_char" No_feature "Replace the character under the cursor.";
    d "vim_normal" "Vim normal" "toggle_case" No_feature "Toggle the case of the character under the cursor and move right.";
    d "vim_normal" "Vim normal" "repeat_last_change" No_feature "Repeat the last complete edit.";
    d "vim_normal" "Vim normal" "substitute_char" No_feature "Delete the character under the cursor and enter insert mode.";
    d "vim_normal" "Vim normal" "delete_to_line_end" No_feature "Delete from cursor to end of line.";
    d "vim_normal" "Vim normal" "change_to_line_end" No_feature "Change from cursor to end of line and enter insert mode.";
    d "vim_normal" "Vim normal" "yank_line" No_feature "Yank the entire line.";
    d "vim_normal" "Vim normal" "paste_before" No_feature "Paste before the cursor or above the current line.";
    d "vim_normal" "Vim normal" "delete_char_backward" No_feature "Delete the character before the cursor.";
    d "vim_normal" "Vim normal" "substitute_line" No_feature "Change the current line and enter insert mode.";
    d "vim_normal" "Vim normal" "paste_after" No_feature "Paste after the cursor.";
    d "vim_normal" "Vim normal" "start_delete_operator" No_feature "Begin a delete operator and wait for a motion.";
    d "vim_normal" "Vim normal" "start_yank_operator" No_feature "Begin a yank operator and wait for a motion.";
    d "vim_normal" "Vim normal" "start_change_operator" No_feature "Begin a change operator and wait for a motion or text object.";
    d "vim_normal" "Vim normal" "undo" No_feature "Undo the last complete edit.";
    d "vim_normal" "Vim normal" "redo" No_feature "Redo the last undone edit.";
    d "vim_normal" "Vim normal" "cancel_operator" No_feature "Cancel a pending Vim operator.";
    d "vim_search" "Vim search" "forward" No_feature "Search forward in the active buffer.";
    d "vim_search" "Vim search" "backward" No_feature "Search backward in the active buffer.";
    d "vim_search" "Vim search" "next" No_feature "Repeat the accepted search.";
    d "vim_search" "Vim search" "previous" No_feature "Repeat the search in the opposite direction.";
    d "vim_operator" "Vim operator" "delete_line" No_feature "Repeat delete operator to delete the whole line.";
    d "vim_operator" "Vim operator" "yank_line" No_feature "Repeat yank operator to yank the whole line.";
    d "vim_operator" "Vim operator" "motion_left" No_feature "Operator motion left.";
    d "vim_operator" "Vim operator" "motion_right" No_feature "Operator motion right.";
    d "vim_operator" "Vim operator" "motion_up" No_feature "Operator motion up.";
    d "vim_operator" "Vim operator" "motion_down" No_feature "Operator motion down.";
    d "vim_operator" "Vim operator" "motion_word_forward" No_feature "Operator motion to start of next word.";
    d "vim_operator" "Vim operator" "motion_word_backward" No_feature "Operator motion to start of previous word.";
    d "vim_operator" "Vim operator" "motion_word_end" No_feature "Operator motion to end of word.";
    d "vim_operator" "Vim operator" "motion_line_start" No_feature "Operator motion to line start.";
    d "vim_operator" "Vim operator" "motion_line_end" No_feature "Operator motion to line end.";
    d "vim_operator" "Vim operator" "motion_find_forward" No_feature "Operator motion to the next character on the current line.";
    d "vim_operator" "Vim operator" "motion_find_backward" No_feature "Operator motion to the previous character on the current line.";
    d "vim_operator" "Vim operator" "motion_till_forward" No_feature "Stop before the next character on the current line.";
    d "vim_operator" "Vim operator" "motion_till_backward" No_feature "Stop after the previous character on the current line.";
    d "vim_operator" "Vim operator" "motion_jump_top" No_feature "Operator motion to the first buffer line.";
    d "vim_operator" "Vim operator" "motion_jump_bottom" No_feature "Operator motion to the last buffer line.";
    d "vim_operator" "Vim operator" "select_inner_text_object" No_feature "Select an inner text object.";
    d "vim_operator" "Vim operator" "select_around_text_object" No_feature "Select an around text object.";
    d "vim_operator" "Vim operator" "cancel" No_feature "Cancel the pending operator.";
    d "vim_text_object" "Vim text object" "word" No_feature "Target the current word.";
    d "vim_text_object" "Vim text object" "big_word" No_feature "Target the current WORD.";
    d "vim_text_object" "Vim text object" "parentheses" No_feature "Target enclosing parentheses.";
    d "vim_text_object" "Vim text object" "brackets" No_feature "Target enclosing brackets.";
    d "vim_text_object" "Vim text object" "braces" No_feature "Target enclosing braces.";
    d "vim_text_object" "Vim text object" "double_quote" No_feature "Target enclosing double quotes.";
    d "vim_text_object" "Vim text object" "single_quote" No_feature "Target enclosing single quotes.";
    d "vim_text_object" "Vim text object" "backtick" No_feature "Target enclosing backticks.";
    d "vim_text_object" "Vim text object" "cancel" No_feature "Cancel the pending text object.";
    d "pager" "Pager" "scroll_up" No_feature "Scroll up by one row.";
    d "pager" "Pager" "scroll_down" No_feature "Scroll down by one row.";
    d "pager" "Pager" "page_up" No_feature "Scroll up by one page.";
    d "pager" "Pager" "page_down" No_feature "Scroll down by one page.";
    d "pager" "Pager" "half_page_up" No_feature "Scroll up by half a page.";
    d "pager" "Pager" "half_page_down" No_feature "Scroll down by half a page.";
    d "pager" "Pager" "jump_top" No_feature "Jump to the beginning.";
    d "pager" "Pager" "jump_bottom" No_feature "Jump to the end.";
    d "pager" "Pager" "close" No_feature "Close the pager overlay.";
    d "pager" "Pager" "close_transcript" No_feature "Close the transcript overlay.";
    d "pager" "Pager" "find" No_feature "Find text in a transcript pager.";
    d "pager" "Pager" "mark_markdown" No_feature "Mark Markdown blocks in transcript selection mode.";
    d "list" "List" "move_up" No_feature "Move list selection up.";
    d "list" "List" "move_down" No_feature "Move list selection down.";
    d "list" "List" "move_left" No_feature "Move horizontally left in list pickers.";
    d "list" "List" "move_right" No_feature "Move horizontally right in list pickers.";
    d "list" "List" "page_up" No_feature "Move list selection up by one page.";
    d "list" "List" "page_down" No_feature "Move list selection down by one page.";
    d "list" "List" "jump_top" No_feature "Jump to the first list item.";
    d "list" "List" "jump_bottom" No_feature "Jump to the last list item.";
    d "list" "List" "accept" No_feature "Accept the current list selection.";
    d "list" "List" "cancel" No_feature "Cancel and close selection views.";
    d "agents" "Agents" "next_group" No_feature "Select the first task in the next group.";
    d "agents" "Agents" "previous_group" No_feature "Select the first task in the previous group.";
    d "agents" "Agents" "resume" No_feature "Open the session resume picker.";
    d "agents" "Agents" "search" No_feature "Search the available agent tasks.";
    d "agents" "Agents" "new_task" No_feature "Open a new session in the selected checkout.";
    d "agents" "Agents" "new_worktree" No_feature "Open a new session in a worktree from the project default branch.";
    d "agents" "Agents" "fork" No_feature "Fork the selected conversation and open the new session.";
    d "agents" "Agents" "rename" No_feature "Rename the selected task.";
    d "agents" "Agents" "stop" No_feature "Stop the selected running task.";
    d "agents" "Agents" "archive" No_feature "Archive the selected task and its child agents.";
    d "agents" "Agents" "delete" No_feature "Permanently delete the selected task and its child agents.";
    d "agents" "Agents" "hide" No_feature "Hide the selected task until explicitly resumed.";
    d "agents" "Agents" "toggle_grouping" No_feature "Cycle task grouping by project, directory, status, or model.";
    d "approval" "Approval" "open_fullscreen" No_feature "Open approval details fullscreen.";
    d "approval" "Approval" "open_thread" No_feature "Open the approval source thread when available.";
    d "approval" "Approval" "approve" No_feature "Approve the primary option.";
    d "approval" "Approval" "approve_for_session" No_feature "Approve for the session when available.";
    d "approval" "Approval" "approve_for_prefix" No_feature "Approve with an exec-policy prefix when available.";
    d "approval" "Approval" "deny" No_feature "Choose the explicit deny option when available.";
    d "approval" "Approval" "decline" No_feature "Decline and provide corrective guidance.";
    d "approval" "Approval" "cancel" No_feature "Cancel an elicitation request.";
  ]

type filter = {
  fast_mode_enabled : bool;
  multi_backend_enabled : bool;
  workspace_enabled : bool;
}

let default_filter =
  { fast_mode_enabled = false; multi_backend_enabled = false;
    workspace_enabled = false }

let all_features_filter =
  { fast_mode_enabled = true; multi_backend_enabled = true;
    workspace_enabled = true }

let is_visible filter descriptor =
  match descriptor.feature with
  | No_feature -> true
  | Fast_mode -> filter.fast_mode_enabled
  | Multi_backend -> filter.multi_backend_enabled
  | Workspace -> filter.workspace_enabled

(* action_label: presentation only, never parsed back. *)
let action_label action =
  if action = "change_host" then "Change Where to Run"
  else
    String.split_on_char '_' action
    |> List.map (fun word ->
           if word = "" then ""
           else
             String.make 1 (Char.uppercase_ascii word.[0])
             ^ String.sub word 1 (String.length word - 1))
    |> String.concat " "

let descriptor_of context action =
  List.find_opt
    (fun x -> x.context = context && x.action = action)
    descriptors

(* Config slots: absent = fallback/default, Some [] =
   explicit unbind, Some specs = custom override. *)
type config = ((string * string) * string list option) list

let empty_config : config =
  List.map (fun x -> ((x.context, x.action), None)) descriptors
  @ [ (("global", "submit"), None); (("global", "queue"), None);
      (("global", "toggle_shortcuts"), None);
      (("global", "choose_cloud_environment"), None);
      (("global", "select_transcript"), None);
      (("global", "open_warnings"), None) ]

let config_get config context action =
  match List.assoc_opt (context, action) config with
  | Some value -> value
  | None -> None

let config_set config context action value =
  if List.mem_assoc (context, action) config then
    List.map
      (fun (key, old) ->
        if key = (context, action) then (key, value) else (key, old))
      config
  else config @ [ ((context, action), value) ]

let has_custom config context action =
  config_get config context action <> None

(* Default binding summaries: catalog rows, plus the
   feature-gated rows the catalog was missing (leader
   defaults from chords/leader_defaults.rs). *)
let gated_summary = function
  | "change_host" -> "leader b (ctrl-x b)"
  | "focus_main_composer" -> "leader c (ctrl-x c)"
  | "focus_sidebar_tabs" -> "leader t (ctrl-x t)"
  | "focus_sidebar_content" -> "leader s (ctrl-x s)"
  | "hide_pane" -> "leader - (ctrl-x -)"
  | "hide_all_sidebars" -> "leader o (ctrl-x o)"
  | "close_sidebar_tab" -> "leader w (ctrl-x w)"
  | "sidebar_up" ->
      "leader shift-tab (ctrl-x shift-tab), leader up (ctrl-x up), \
       leader k (ctrl-x k)"
  | "sidebar_down" ->
      "leader tab (ctrl-x tab), leader down (ctrl-x down), \
       leader j (ctrl-x j)"
  | "focus_pane_left" -> "leader left (ctrl-x left), leader h (ctrl-x h)"
  | "focus_pane_right" ->
      "leader right (ctrl-x right), leader l (ctrl-x l)"
  | "minimize_pane_width" -> "leader , (ctrl-x ,)"
  | "maximize_pane_width" -> "leader . (ctrl-x .)"
  | "equalize_pane_widths" -> "leader = (ctrl-x =)"
  | "resize_panes" -> "leader r (ctrl-x r)"
  | "move_divider_left" -> "leader shift-h (ctrl-x shift-h)"
  | "move_divider_right" -> "leader shift-l (ctrl-x shift-l)"
  | "toggle_pane_zoom" -> "leader z (ctrl-x z)"
  | _ -> "unbound"

let default_summary descriptor =
  match
    List.find_opt
      (fun (r : Catalog.action_row) ->
        r.context = descriptor.context && r.action = descriptor.action)
      Catalog.actions
  with
  | Some row ->
      (* Catalog summaries predate the composer undo/redo
         and editor movement defaults. *)
      (match (descriptor.context, descriptor.action) with
       | "composer", "undo" -> "alt-z, f7"
       | "composer", "redo" -> "alt-shift-z, shift-f7"
       | "editor", "move_left" -> "left, ctrl-b"
       | "editor", "move_right" -> "right, ctrl-f"
       | "editor", "move_line_start" -> "home, ctrl-a, super-left"
       | _ -> row.bindings)
  | None -> gated_summary descriptor.action

(* format_action_binding_summary: leader specs expand
   against the resolved leader prefixes, or are marked
   inactive when the leader is unbound. *)
let format_summary ~leader specs =
  let expanded =
    List.map
      (fun spec ->
        if starts_with spec "leader " then
          let completion =
            String.sub spec 7 (String.length spec - 7)
          in
          if leader = [] then spec ^ " (inactive)"
          else
            Printf.sprintf "%s (%s)" spec
              (String.concat ", "
                 (List.map (fun p -> p ^ " " ^ completion) leader))
        else spec)
      specs
  in
  if expanded = [] then "unbound" else String.concat ", " expanded

let summary_of ?(leader = [ "ctrl-x" ]) config descriptor =
  match config_get config descriptor.context descriptor.action with
  | Some specs -> format_summary ~leader specs
  | None -> default_summary descriptor

(* ---- picker (keymap_setup/picker.rs) ---- *)

let picker_view_id = "keymap-picker"
let all_tab_id = "all-shortcuts"
let common_tab_id = "common-shortcuts"
let custom_tab_id = "custom-shortcuts"
let unbound_tab_id = "unbound-shortcuts"
let debug_tab_id = "debug-shortcuts"

let common_actions =
  [ ("composer", "submit"); ("chat", "interrupt_turn");
    ("editor", "insert_newline"); ("composer", "queue");
    ("global", "toggle_fast_mode");
    ("global", "open_external_editor"); ("global", "copy");
    ("global", "toggle_vim_mode");
    ("editor", "delete_backward_word");
    ("editor", "delete_forward_word");
    ("editor", "move_word_left"); ("editor", "move_word_right");
    ("global", "open_transcript"); ("pager", "close");
    ("pager", "page_up"); ("pager", "page_down");
    ("approval", "open_fullscreen"); ("approval", "approve");
    ("approval", "approve_for_session"); ("approval", "decline");
    ("approval", "cancel") ]

let context_tabs =
  [ ("app-shortcuts", "App", "Global and chat-level shortcuts.",
     [ "global"; "chat" ]);
    ("composer-shortcuts", "Composer",
     "Composer submission and queue shortcuts.", [ "composer" ]);
    ("editor-shortcuts", "Editor",
     "Inline editor movement and editing shortcuts.", [ "editor" ]);
    ("vim-shortcuts", "Vim",
     "Vim normal-mode and operator shortcuts.",
     [ "vim_normal"; "vim_operator"; "vim_search";
       "vim_text_object" ]);
    ("navigation-shortcuts", "Navigation",
     "Pager and selection-list navigation shortcuts.",
     [ "pager"; "list" ]);
    ("agents-shortcuts", "Agents",
     "Shared agents dashboard shortcuts.", [ "agents" ]);
    ("approval-shortcuts", "Approval", "Approval prompt shortcuts.",
     [ "approval" ]) ]

type picker_item = {
  name : string;
  description : string;
  search_value : string;
  context : string;
  action : string;
  is_disabled : bool;
  dismiss_on_select : bool;
}

type picker_tab = {
  tab_id : string;
  tab_label : string;
  header : string list;
  items : picker_item list;
}

type picker = {
  tabs : picker_tab list;
  initial_tab_id : string;
  initial_selected_idx : int option;
  top_level_items : picker_item list;
  searchable : bool;
  search_placeholder : string;
  max_visible_rows : int;
}

type row = {
  row_descriptor : descriptor;
  row_label : string;
  row_summary : string;
  row_custom : bool;
}

let build_rows ?leader config filter =
  descriptors
  |> List.filter (is_visible filter)
  |> List.map (fun descriptor ->
         { row_descriptor = descriptor;
           row_label = action_label descriptor.action;
           row_summary = summary_of ?leader config descriptor;
           row_custom =
             has_custom config descriptor.context descriptor.action })

let item_of_row row =
  let source = if row.row_custom then "Custom" else "Default" in
  { name = row.row_label; description = row.row_summary;
    search_value =
      Printf.sprintf "%s %s %s %s %s %s"
        row.row_descriptor.context_label row.row_descriptor.action
        row.row_label row.row_descriptor.description row.row_summary
        source;
    context = row.row_descriptor.context;
    action = row.row_descriptor.action; is_disabled = false;
    dismiss_on_select = false }

let items_of_rows rows ~empty_name ~empty_description =
  match List.map item_of_row rows with
  | [] ->
      [ { name = empty_name; description = empty_description;
          search_value = ""; context = ""; action = "";
          is_disabled = true; dismiss_on_select = false } ]
  | items -> items

let action_count_line count =
  if count = 1 then "1 action."
  else Printf.sprintf "%d actions." count

let header description summary =
  [ "Keymap"; description; summary ]

let build_picker ?leader ?selected config filter =
  let rows = build_rows ?leader config filter in
  let total = List.length rows in
  let custom_count =
    List.length (List.filter (fun r -> r.row_custom) rows)
  in
  let unbound_count =
    List.length
      (List.filter (fun r -> r.row_summary = "unbound") rows)
  in
  let initial_selected_idx =
    match selected with
    | None -> None
    | Some (context, action) ->
        let rec find i = function
          | [] -> None
          | r :: rest ->
              if r.row_descriptor.context = context
                 && r.row_descriptor.action = action
              then Some i
              else find (i + 1) rest
        in
        find 0 rows
  in
  let common_rows =
    List.filter_map
      (fun (context, action) ->
        List.find_opt
          (fun r ->
            r.row_descriptor.context = context
            && r.row_descriptor.action = action)
          rows)
      common_actions
  in
  let debug_tab =
    { tab_id = debug_tab_id; tab_label = "Debug";
      header =
        header "Inspect keypresses from your terminal."
          "See the key Codex detects and any shortcuts assigned \
           to it.";
      items =
        [ { name = "Inspect keypresses";
            description =
              "Press Enter, then any key to inspect it (Ctrl+C \
               exits)";
            search_value =
              "debug inspect keypress key terminal detected actions";
            context = ""; action = ""; is_disabled = false;
            dismiss_on_select = false } ] }
  in
  let tabs =
    [ { tab_id = all_tab_id; tab_label = "All";
        header =
          header "All configurable shortcuts."
            (Printf.sprintf "%d actions, %d customized, %d unbound."
               total custom_count unbound_count);
        items =
          items_of_rows rows ~empty_name:"No shortcuts available"
            ~empty_description:"No configurable shortcuts are available" };
      { tab_id = common_tab_id; tab_label = "Common";
        header =
          header "Frequently customized shortcuts."
            (action_count_line (List.length common_rows));
        items =
          items_of_rows common_rows ~empty_name:"No common shortcuts"
            ~empty_description:
              "No common shortcut actions are available" };
      { tab_id = custom_tab_id;
        tab_label = Printf.sprintf "Customized (%d)" custom_count;
        header =
          header "Root-level shortcut overrides."
            (action_count_line custom_count);
        items =
          items_of_rows
            (List.filter (fun r -> r.row_custom) rows)
            ~empty_name:"No customized shortcuts"
            ~empty_description:
              "No root-level keymap overrides have been configured" };
      { tab_id = unbound_tab_id;
        tab_label = Printf.sprintf "Unbound (%d)" unbound_count;
        header =
          header "Actions without an active shortcut."
            (action_count_line unbound_count);
        items =
          items_of_rows
            (List.filter (fun r -> r.row_summary = "unbound") rows)
            ~empty_name:"No unbound shortcuts"
            ~empty_description:
              "Every configurable action currently has a shortcut" } ]
    @ List.map
        (fun (id, label, description, contexts) ->
          let tab_rows =
            List.filter
              (fun r -> List.mem r.row_descriptor.context contexts)
              rows
          in
          { tab_id = id; tab_label = label;
            header =
              header description
                (action_count_line (List.length tab_rows));
            items =
              items_of_rows tab_rows
                ~empty_name:"No shortcuts in this group"
                ~empty_description:
                  "No configurable actions are available in this group" })
        context_tabs
    @ [ debug_tab ]
  in
  { tabs; initial_tab_id = all_tab_id; initial_selected_idx;
    top_level_items = []; searchable = true;
    search_placeholder = "Type to search shortcuts";
    max_visible_rows = 24 }

let tab_of picker id =
  List.find_opt (fun t -> t.tab_id = id) picker.tabs

(* Rendered picker lines (state/wording level; the
   ratatui frame format itself stays frozen, lion D). *)
let render_picker_lines picker ~width:_ =
  let all = tab_of picker all_tab_id in
  let header_lines =
    match all with Some t -> t.header | None -> []
  in
  let tab_line =
    String.concat " | "
      (List.map (fun t -> t.tab_label) picker.tabs)
  in
  let rows =
    match all with
    | None -> []
    | Some t ->
        List.map
          (fun item ->
            Printf.sprintf "%s %s" item.name item.description)
          t.items
  in
  header_lines @ [ tab_line ] @ rows
  @ [ "left/right group \194\183 enter edit shortcut \194\183 * \
       custom \194\183 - unbound \194\183 esc close" ]

(* ---- edit / capture / debug ---- *)

(* Runtime default specs for actions whose edit tests
   materialize defaults into root config. *)
let default_specs context action =
  match (context, action) with
  | "composer", "submit" -> [ "enter" ]
  | "composer", "queue" -> [ "tab" ]
  | "composer", "undo" -> [ "alt-z"; "f7" ]
  | "composer", "redo" -> [ "alt-shift-z"; "shift-f7" ]
  | "editor", "move_left" -> [ "left"; "ctrl-b" ]
  | "editor", "move_right" -> [ "right"; "ctrl-f" ]
  | "editor", "move_line_start" -> [ "home"; "ctrl-a"; "super-left" ]
  | "editor", "kill_line_end" -> [ "ctrl-k" ]
  | "global", "open_transcript" -> [ "ctrl-t" ]
  | "global", "copy" -> [ "ctrl-o" ]
  | "global", "toggle_side_conversation" -> [ "ctrl-/" ]
  | "global", "leader" -> [ "ctrl-x" ]
  | "chat", "toggle_voice" -> [ "f8" ]
  | "chat", "toggle_voice_mute" -> [ "f9" ]
  | "vim_normal", "jump_top" -> [ "g g" ]
  | "vim_operator", "motion_jump_top" -> [ "g g" ]
  | "vim_normal", "redo" -> [ "ctrl-r" ]
  | "vim_normal", "undo" -> [ "u" ]
  | _ ->
      (match descriptor_of context action with
       | None -> []
       | Some descriptor ->
           let summary = default_summary descriptor in
           if summary = "unbound" then []
           else
             String.split_on_char ',' summary
             |> List.map String.trim
             |> List.map (fun spec ->
                    (* strip the expanded leader parenthetical *)
                    match String.index_opt spec '(' with
                    | Some i when starts_with spec "leader " ->
                        String.trim (String.sub spec 0 i)
                    | _ -> spec))

let active_specs config context action =
  match descriptor_of context action with
  | None ->
      Error (Capture.unknown_action_error context action)
  | Some _ ->
      (match config_get config context action with
       | Some specs -> Ok specs
       | None ->
           (* Composer actions inherit the global fallback. *)
           if context = "composer"
              && List.mem action
                   [ "submit"; "queue"; "toggle_shortcuts" ]
           then
             match config_get config "global" action with
             | Some specs -> Ok specs
             | None -> Ok (default_specs context action)
           else Ok (default_specs context action))

let capture_config config =
  List.map
    (fun ((context, action), value) -> ((context, action), value))
    config

let edit config ~context ~action ~key ~intent =
  match active_specs config context action with
  | Error e -> Error e
  | Ok current_bindings ->
      (match
         Capture.keymap_with_edit (capture_config config)
           ~current_bindings ~context ~action ~key ~intent
       with
       | Ok (Capture.Updated (new_config, bindings, message)) ->
           Ok (`Updated (new_config, bindings, message))
       | Ok (Capture.Unchanged message) -> Ok (`Unchanged message)
       | Error e -> Error e)

let replace config context action key =
  match descriptor_of context action with
  | None -> Error (Capture.unknown_action_error context action)
  | Some _ -> Ok (config_set config context action (Some [ key ]))

let with_bindings config context action keys =
  match descriptor_of context action with
  | None -> Error (Capture.unknown_action_error context action)
  | Some _ -> Ok (config_set config context action (Some keys))

let clear_custom config context action =
  match descriptor_of context action with
  | None -> Error (Capture.unknown_action_error context action)
  | Some _ -> Ok (config_set config context action None)

let action_menu config ~context ~action ~leader_available =
  let current_bindings =
    match active_specs config context action with
    | Ok specs -> specs
    | Error _ -> []
  in
  let descriptor =
    Option.map
      (fun (x : descriptor) ->
        { Capture.context_label = x.context_label;
          description = x.description })
      (descriptor_of context action)
  in
  Capture.build_keymap_action_menu_params ~context ~action
    ~current_bindings
    ~custom_binding:(has_custom config context action)
    ~descriptor ~label:(action_label action)
    ~chord_only:(context = "global" && action = "hide_all_sidebars")
    ~leader_available

let replace_menu config ~context ~action =
  let bindings =
    match active_specs config context action with
    | Ok specs -> specs
    | Error _ -> []
  in
  Capture.build_keymap_replace_binding_menu_params ~context ~action
    ~bindings ~label:(action_label action)
    ~chord_only:(context = "global" && action = "hide_all_sidebars")

let menu_rows (params : Capture.selection_params) =
  params.items
  |> List.map (fun (item : Capture.selection_item) ->
         Printf.sprintf "%s | %s | %s" item.name
           (Option.value item.description ~default:"")
           (Option.value item.disabled_reason ~default:"enabled"))
  |> String.concat "\n"

(* Capture view state machine (capture.rs): Esc and
   Ctrl-C cancel, release events are ignored, chord
   mode needs two presses, leader mode prefixes the
   symbolic leader, and a physical Ctrl-C reported
   through a non-Latin layout is rejected for list
   actions instead of being stored. *)
type capture_state = {
  cap_context : string;
  cap_action : string;
  cap_intent : Capture.edit_intent;
  cap_mode : Capture.capture_mode;
  cap_label : string;
  cap_current : string;
  first_stroke : string option;
  complete : bool;
  error_message : string option;
  captured : (string * string * string * Capture.edit_intent) option;
}

let capture_new ~context ~action ~intent ~mode ~label ~current =
  { cap_context = context; cap_action = action; cap_intent = intent;
    cap_mode = mode; cap_label = label; cap_current = current;
    first_stroke = None; complete = false; error_message = None;
    captured = None }

let capture_lines state =
  let instruction =
    match (state.cap_mode, state.first_stroke) with
    | Capture.Single_key, _ -> "Press the new key now. Esc cancels."
    | Capture.Chord, None ->
        "Press the first key, then the second. Esc cancels."
    | Capture.Chord, Some first ->
        Printf.sprintf "First key: %s. Press the second key. Esc cancels."
          first
    | Capture.Leader_chord, _ ->
        "Press the key that follows the configured leader. Esc cancels."
  in
  [ "Remap Shortcut";
    Printf.sprintf "Action: %s  %s.%s" state.cap_label
      state.cap_context state.cap_action;
    "Current: " ^ state.cap_current; instruction ]
  @ (match state.error_message with
     | None -> []
     | Some error -> [ ""; "Error: " ^ error ])

let capture_key state ~spec ~is_esc ~is_release ~is_press
    ~base_layout_ctrl_c =
  if is_release
     || (state.cap_mode = Capture.Chord && not is_press)
  then state
  else if is_esc then { state with complete = true }
  else if state.cap_context = "list" && base_layout_ctrl_c then
    { state with
      error_message =
        Some
          "Your terminal reports this as Ctrl+C, which exits list \
           pickers. Choose another key." }
  else
    match spec with
    | Error error -> { state with error_message = Some error }
    | Ok key ->
        (match state.cap_mode with
         | Capture.Chord when state.first_stroke = None ->
             { state with first_stroke = Some key;
               error_message = None }
         | _ ->
             let key =
               match (state.cap_mode, state.first_stroke) with
               | Capture.Leader_chord, _ -> "leader " ^ key
               | Capture.Chord, Some first -> first ^ " " ^ key
               | _ -> key
             in
             { state with complete = true; error_message = None;
               captured =
                 Some
                   ( state.cap_context, state.cap_action, key,
                     state.cap_intent ) })

let capture_ctrl_c state = { state with complete = true }

(* Bottom-pane view stack for the completion flows:
   replacing the keymap views drops every focused
   submenu so Esc cannot reveal a stale parent. *)
type pane = {
  stack : (string * int option) list;
  events : string list;
}

let pane_new = { stack = []; events = [] }
let pane_show pane view_id = { pane with stack = pane.stack @ [ (view_id, None) ] }

let pane_active pane =
  match List.rev pane.stack with
  | (view_id, _) :: _ -> Some view_id
  | [] -> None

let pane_replace_views pane ~view_ids ~selected_idx =
  let kept =
    List.filter (fun (id, _) -> not (List.mem id view_ids)) pane.stack
  in
  if List.length kept = List.length pane.stack then (pane, false)
  else
    ( { pane with stack = kept @ [ (picker_view_id, selected_idx) ] },
      true )

let pane_selected_idx pane view_id =
  match List.assoc_opt view_id pane.stack with
  | Some idx -> idx
  | None -> None

let pane_escape pane =
  match List.rev pane.stack with
  | [] -> pane
  | _ :: rest -> { pane with stack = List.rev rest }

let pane_no_modal pane = pane.stack = []

(* Debug inspector: matching actions for one detected
   key, with Custom / Custom global / Default source.
   The global fallback only feeds composer submit,
   queue and toggle_shortcuts. *)
let debug_source config (descriptor : descriptor) =
  if has_custom config descriptor.context descriptor.action then
    "Custom"
  else if descriptor.context = "composer"
          && List.mem descriptor.action
               [ "submit"; "queue"; "toggle_shortcuts" ]
          && has_custom config "global" descriptor.action
  then "Custom global"
  else "Default"

let debug_matches config ~spec ~base_layout_spec =
  descriptors
  |> List.filter (fun (descriptor : descriptor) ->
         match active_specs config descriptor.context descriptor.action with
         | Error _ -> false
         | Ok specs ->
             List.mem spec specs
             || (match base_layout_spec with
                 | Some base -> List.mem base specs
                 | None -> false))
  |> List.map (fun (descriptor : descriptor) ->
         { Capture.context = descriptor.context;
           action = descriptor.action;
           label = action_label descriptor.action;
           description = descriptor.description;
           source_label = debug_source config descriptor })

let debug_lines ~opened_at_ms ~now_ms ~report =
  let view =
    { Capture.opened_at_ms; last_report = report; complete = false }
  in
  Capture.lines_at view 100 now_ms

(* ---- chords (keymap/chords.rs) ---- *)

let chord_reveal_delay_ms = 350
let key_chord_timeout_ms = 1000
let max_leader_chord_bindings = 1024
let max_function_key = 24
let first_dispatch_function_key = max_function_key + 1
let last_dispatch_function_key = 255

type context = K.context

let context_of_name = function
  | "global" -> Some K.Global
  | "chat" -> Some K.Chat
  | "composer" -> Some K.Composer
  | "editor" -> Some K.Editor
  | "vim_normal" -> Some K.VimNormal
  | "vim_operator" -> Some K.VimOperator
  | "vim_search" -> Some K.VimSearch
  | "vim_text_object" -> Some K.VimTextObject
  | "pager" -> Some K.Pager
  | "list" -> Some K.List
  | "agents" -> Some K.Agents
  | "approval" -> Some K.Approval
  | _ -> None

type action_id = { ctx : context; act : string }

let config_path id =
  "tui.keymap." ^ K.config_name id.ctx ^ "." ^ id.act

let is_side_pane id =
  K.is_side_pane { K.context = id.ctx; action = id.act }

(* Action overlap (bindings.rs): side-pane actions
   overlap list/pager, composer undo/redo never
   overlap Vim contexts, chat/list and global/list
   have named exceptions. *)
let action_overlaps a b =
  if
    (is_side_pane a && (b.ctx = K.List || b.ctx = K.Pager))
    || (is_side_pane b && (a.ctx = K.List || a.ctx = K.Pager))
  then true
  else
    let edit id =
      id.ctx = K.Composer && (id.act = "undo" || id.act = "redo")
    in
    if
      (edit a && K.allows_plain_chord_prefix b.ctx)
      || (edit b && K.allows_plain_chord_prefix a.ctx)
    then false
    else
      match (a.ctx, b.ctx) with
      | K.Chat, K.List -> not (K.is_main_chat_only { K.context = a.ctx; action = a.act })
      | K.List, K.Chat -> not (K.is_main_chat_only { K.context = b.ctx; action = b.act })
      | K.Global, K.List ->
          List.mem a.act
            [ "focus_activity"; "find_transcript"; "select_transcript" ]
      | K.List, K.Global ->
          List.mem b.act
            [ "focus_activity"; "find_transcript"; "select_transcript" ]
      | _ -> K.context_overlaps a.ctx b.ctx

(* Stroke normalization: ctrl-7 is the ctrl-/ alias,
   shift-<letter> folds to the uppercase letter form
   used by completions such as shift-h. *)
let normalize_stroke spec =
  if spec = "ctrl-7" then "ctrl-/"
  else if starts_with spec "shift-" then
    let rest = String.sub spec 6 (String.length spec - 6) in
    if String.length rest = 1 && rest.[0] >= 'a' && rest.[0] <= 'z'
    then String.make 1 (Char.uppercase_ascii rest.[0])
    else spec
  else spec

let stroke_parts spec =
  (* (modifiers, key) with key as the final segment,
     keeping non-ASCII keys intact as bytes. *)
  let rec split acc s =
    match String.index_opt s '-' with
    | Some i when i > 0 ->
        let head = String.sub s 0 i in
        if List.mem head [ "ctrl"; "alt"; "shift"; "super" ] then
          split (head :: acc)
            (String.sub s (i + 1) (String.length s - i - 1))
        else (List.rev acc, s)
    | _ -> (List.rev acc, s)
  in
  split [] spec

let is_ascii_key key =
  String.length key = 1 && Char.code key.[0] < 128

let is_plain_text_stroke spec =
  let mods, key = stroke_parts spec in
  is_ascii_key key
  && not (List.mem "ctrl" mods)
  && not (List.mem "alt" mods)
  && not (List.mem "super" mods)
  || (mods = [] && String.length key > 1
      && not (is_ascii_key key)
      && not
           (List.mem key
              [ "enter"; "tab"; "esc"; "space"; "backspace";
                "delete"; "up"; "down"; "left"; "right"; "home";
                "end"; "page-up"; "page-down"; "minus" ])
      && not (starts_with key "f"))

(* Copy/quit reservation for the conversation-only
   chord: super-c / ctrl-shift-c / ctrl-c / ctrl-d /
   ctrl-insert copy or quit, and ctrl alone on a
   non-ASCII key can fall back to a base-layout quit
   key. *)
let is_copy_or_quit_stroke spec =
  let mods, key = stroke_parts spec in
  let ctrl_only = mods = [ "ctrl" ] in
  (key = "c" && (mods = [ "super" ] || List.mem "ctrl" mods))
  || (key = "d" && List.mem "ctrl" mods)
  || (key = "insert" && ctrl_only)
  || (ctrl_only && not (is_ascii_key key) && String.length key > 1)

type chord_binding = {
  binding_action : action_id;
  prefix : string;
  completion : string;
  spec : string;
  implicit : bool;
}

let is_leader_spec binding = starts_with binding.spec "leader "

type resolved = {
  leader : string list;
  bindings : chord_binding list;
  configured : (action_id * string list) list;
  singles : (action_id * string list) list;
}

let configured_specs resolved id =
  List.assoc_opt id resolved.configured

let singles_of resolved id =
  match List.assoc_opt id resolved.singles with
  | Some specs -> specs
  | None -> []

(* Default single bindings that chord prefixes can
   shadow or yield to. *)
let default_singles =
  [ ({ ctx = K.Editor; act = "kill_line_end" }, [ "ctrl-k" ]);
    ({ ctx = K.Composer; act = "undo" }, [ "alt-z"; "f7" ]);
    ({ ctx = K.Composer; act = "redo" },
     [ "alt-shift-z"; "shift-f7" ]);
    ({ ctx = K.Chat; act = "toggle_voice" }, [ "f8" ]);
    ({ ctx = K.Chat; act = "toggle_voice_mute" }, [ "f9" ]);
    ({ ctx = K.Global; act = "toggle_side_conversation" },
     [ "ctrl-/" ]);
    ({ ctx = K.Global; act = "copy" }, [ "ctrl-o" ]);
    ({ ctx = K.Global; act = "open_transcript" }, [ "ctrl-t" ]);
    ({ ctx = K.Global; act = "focus_activity" }, [ "f4" ]);
    ({ ctx = K.VimNormal; act = "redo" }, [ "ctrl-r" ]);
    ({ ctx = K.VimNormal; act = "undo" }, [ "u" ]);
    ({ ctx = K.Composer; act = "submit" }, [ "enter" ]);
    ({ ctx = K.Editor; act = "move_line_start" },
     [ "home"; "ctrl-a"; "super-left" ]);
    ({ ctx = K.List; act = "jump_top" }, [ "home" ]) ]

let main_reserved =
  [ ("fixed.interrupt_or_quit", "ctrl-c");
    ("fixed.quit", "ctrl-d"); ("fixed.paste_image", "ctrl-v");
    ("fixed.paste_image", "ctrl-alt-v");
    ("fixed.cycle_collaboration_mode", "shift-tab");
    ("fixed.backtrack", "esc");
    ("fixed.previous_agent", "alt-left");
    ("fixed.next_agent", "alt-right");
    ("fixed.slash_command", "/"); ("fixed.shell_command", "!");
    ("fixed.file_paths", "@"); ("fixed.connector_mentions", "$") ]

let list_reserved =
  [ ("cancel", "ctrl-c");
    ("resume_picker.toggle_transcript", "ctrl-t");
    ("resume_picker.toggle_expansion", "ctrl-e");
    ("resume_picker.toggle_density", "ctrl-o") ]

let pager_reserved =
  [ ("fixed.transcript_edit_previous", "esc") ]

let reserved_for ctx =
  match ctx with
  | K.Pager -> pager_reserved
  | K.List -> list_reserved
  | K.Agents | K.Approval -> [ ("cancel", "ctrl-c") ]
  | _ -> main_reserved

let validate_binding_shape ~windows binding =
  let path = config_path binding.binding_action in
  let mods, key = stroke_parts binding.prefix in
  if
    windows && is_ascii_key key && List.mem "ctrl" mods
    && List.mem "alt" mods
    && not (K.allows_plain_chord_prefix binding.binding_action.ctx)
  then
    Error
      (Printf.sprintf
         "Invalid `%s` = `%s`: a ctrl-alt character prefix may be \
          AltGr text input on Windows. Choose a different chord \
          and retry."
         path binding.spec)
  else if
    is_plain_text_stroke binding.prefix
    && not (K.allows_plain_chord_prefix binding.binding_action.ctx)
    && binding.binding_action.ctx <> K.Agents
  then
    Error
      (Printf.sprintf
         "Invalid `%s` = `%s`: a chord prefix outside Vim or the \
          command center must use ctrl, alt, super, or a \
          non-character key so ordinary text input is not \
          intercepted."
         path binding.spec)
  else Ok ()

let validate_reserved_strokes binding =
  let path = config_path binding.binding_action in
  let ctx = binding.binding_action.ctx in
  let digit_prefix =
    String.length binding.prefix = 1
    && binding.prefix.[0] >= '0' && binding.prefix.[0] <= '9'
  in
  if
    digit_prefix
    && (ctx = K.VimNormal || ctx = K.VimOperator || ctx = K.VimSearch
        || (ctx = K.VimTextObject && binding.prefix = "0"))
  then
    Error
      (Printf.sprintf
         "Invalid `%s` = `%s`: plain digit prefixes 0-9 are \
          reserved for Vim counts. Choose a different chord prefix."
         path binding.spec)
  else if
    binding.binding_action
    = { ctx = K.Global; act = "hide_all_sidebars" }
    && (is_copy_or_quit_stroke binding.prefix
        || is_copy_or_quit_stroke binding.completion)
  then
    Error
      (Printf.sprintf
         "Invalid `%s` = `%s`: this combination can copy a \
          selection or quit Codex. Choose a different chord or \
          leader."
         path binding.spec)
  else if binding.prefix = "esc" || binding.completion = "esc" then
    Error
      (Printf.sprintf
         "Ambiguous `%s` = `%s`: plain `esc` is reserved for \
          cancelling a pending chord."
         path binding.spec)
  else if ctx = K.Agents && binding.prefix = "backspace" then
    Error
      (Printf.sprintf
         "Invalid `%s` = `%s`: `backspace` is reserved for \
          editing task input."
         path binding.spec)
  else if binding.prefix = "ctrl-z" || binding.completion = "ctrl-z"
  then
    (* Unix arm; the windows AltGr arm is the blocked
       counterpart in this cluster. *)
    Error
      (Printf.sprintf
         "Ambiguous `%s` = `%s`: `ctrl-z` is reserved for \
          suspending the terminal on Unix. Choose a different \
          chord and retry."
         path binding.spec)
  else
    match
      List.find_opt
        (fun (_, reserved) ->
          binding.prefix = reserved
          || (binding.completion = reserved
              && (ctx <> K.List || reserved = "ctrl-c")))
        (reserved_for ctx)
    with
    | Some (reserved_action, _) ->
        Error
          (Printf.sprintf
             "Ambiguous `%s` = `%s`: the chord uses the key \
              reserved by `%s`. Choose a different chord and retry."
             path binding.spec reserved_action)
    | None -> Ok ()

(* Resolve a config into chord bindings + singles.
   Explicit hide_all_sidebars chords are pane chords:
   they are checked against defaults as-is and never
   make undo/voice yield silently.  Implicit leader
   defaults yield instead of invalidating an existing
   keymap. *)
let resolve ?(windows = false) ?(workspace = false) config =
  let leader_configured = config_get config "global" "leader" in
  let leader =
    match leader_configured with
    | Some specs -> List.map normalize_stroke specs
    | None -> [ "ctrl-x" ]
  in
  (* Collect configured specs per action, with the
     composer global-fallback inheritance. *)
  let configured = ref [] in
  let explicit = ref [] in
  let leader_bindings = ref [] in
  let error = ref None in
  let note_error e = if !error = None then error := Some e in
  List.iter
    (fun (context_name, ctx, act) ->
      let id = { ctx; act } in
      let specs_opt =
        match config_get config context_name act with
        | Some _ as value -> value
        | None ->
            if ctx = K.Composer
               && List.mem act [ "submit"; "queue"; "toggle_shortcuts" ]
            then config_get config "global" act
            else None
      in
      match specs_opt with
      | None -> ()
      | Some specs ->
          let deduped = Capture.dedup_bindings specs in
          configured := (id, deduped) :: !configured;
          List.iter
            (fun spec ->
              if starts_with spec "leader " then
                let completion =
                  normalize_stroke
                    (String.sub spec 7 (String.length spec - 7))
                in
                if String.contains completion ' ' then
                  note_error
                    (Printf.sprintf
                       "Invalid `%s` = `%s`. Use `leader` followed \
                        by one key, such as `leader c`."
                       (config_path id) spec)
                else
                  leader_bindings :=
                    (id, completion, spec) :: !leader_bindings
              else
                match String.split_on_char ' ' spec with
                | [ prefix; completion ] ->
                    explicit :=
                      { binding_action = id;
                        prefix = normalize_stroke prefix;
                        completion = normalize_stroke completion;
                        spec; implicit = false }
                      :: !explicit
                | [ _ ] ->
                    if id = { ctx = K.Global; act = "hide_all_sidebars" }
                    then
                      note_error
                        (Printf.sprintf
                           "Invalid `%s` = `%s`. Use a key chord \
                            such as `leader o`."
                           (config_path id) spec)
                | _ ->
                    note_error
                      (Printf.sprintf
                         "Invalid `%s` = `%s`. Use a single key such \
                          as `ctrl-a` or a two-stroke chord such as \
                          `ctrl-x ctrl-t`."
                         (config_path id) spec))
            deduped)
    K.all_actions;
  match !error with
  | Some e -> Error e
  | None ->
      let explicit = List.rev !explicit in
      let leader_bindings = List.rev !leader_bindings in
      let explicit_count =
        List.length leader_bindings * List.length leader
      in
      if explicit_count > max_leader_chord_bindings then
        Error
          (Printf.sprintf
             "Too many leader shortcut combinations (maximum %d). \
              Reduce `tui.keymap.global.leader` alternatives or \
              `leader ...` bindings."
             max_leader_chord_bindings)
      else
        let expanded =
          List.concat_map
            (fun (id, completion, spec) ->
              List.map
                (fun prefix ->
                  { binding_action = id; prefix; completion; spec;
                    implicit = false })
                leader)
            leader_bindings
        in
        (* Deduplicate identical action+chord, keeping
           the leader spec form. *)
        let bindings =
          List.fold_left
            (fun acc binding ->
              if
                List.exists
                  (fun b ->
                    b.binding_action = binding.binding_action
                    && b.prefix = binding.prefix
                    && b.completion = binding.completion)
                  acc
              then
                List.map
                  (fun b ->
                    if
                      b.binding_action = binding.binding_action
                      && b.prefix = binding.prefix
                      && b.completion = binding.completion
                      && is_leader_spec binding
                    then { b with spec = binding.spec }
                    else b)
                  acc
              else acc @ [ binding ])
            explicit expanded
        in
        (* Implicit Vim gg jump-top chords yield to any
           configured single/chord in overlapping
           contexts. *)
        let bindings =
          List.fold_left
            (fun acc (ctx, act) ->
              let id = { ctx; act } in
              let configured_here =
                List.mem_assoc id !configured
              in
              let chord_taken =
                List.exists
                  (fun b ->
                    K.context_overlaps ctx b.binding_action.ctx
                    && b.prefix = "g" && b.completion = "g")
                  acc
              in
              let single_taken =
                List.exists
                  (fun (other_id, specs) ->
                    K.context_overlaps ctx other_id.ctx
                    && List.mem "g" specs)
                  (List.filter_map
                     (fun (id, specs) ->
                       let singles =
                         List.filter
                           (fun s -> not (String.contains s ' '))
                           specs
                       in
                       if singles = [] then None
                       else Some (id, singles))
                     !configured)
              in
              if configured_here || chord_taken || single_taken then
                acc
              else
                acc
                @ [ { binding_action = id; prefix = "g";
                      completion = "g"; spec = "g g";
                      implicit = true } ])
            bindings
            [ (K.VimNormal, "jump_top");
              (K.VimOperator, "motion_jump_top") ]
        in
        (* Singles: configured singles replace defaults;
           new defaults (undo/redo/voice/activity/side
           toggle) yield to configured keys, configured
           leader prefixes and non-pane chord prefixes. *)
        let pane_prefixes =
          List.filter
            (fun b ->
              b.binding_action
              = { ctx = K.Global; act = "hide_all_sidebars" }
              && not b.implicit)
            bindings
        in
        let yield_prefixes =
          List.filter
            (fun b -> not (List.mem b pane_prefixes))
            bindings
        in
        let singles =
          List.map
            (fun (id, defaults) ->
              match List.assoc_opt id !configured with
              | Some specs ->
                  ( id,
                    List.filter
                      (fun s -> not (String.contains s ' '))
                      specs
                    |> List.map normalize_stroke )
              | None ->
                  let yielding =
                    List.mem id.act
                      [ "undo"; "redo"; "toggle_voice";
                        "toggle_voice_mute"; "focus_activity" ]
                  in
                  let kept =
                    if not yielding then defaults
                    else
                      List.filter
                        (fun single ->
                          not
                            (leader_configured <> None
                             && List.mem single leader)
                          && not
                               (List.exists
                                  (fun b ->
                                    action_overlaps b.binding_action
                                      id
                                    && b.prefix = single)
                                  yield_prefixes))
                        defaults
                  in
                  (id, kept))
            default_singles
        in
        (* Implicit leader defaults fill the remaining
           expansion budget in registration order and
           skip conflicts instead of erroring. *)
        let leader_count =
          List.length (List.filter is_leader_spec bindings)
        in
        let remaining =
          ref (max 0 (max_leader_chord_bindings - leader_count))
        in
        let bindings = ref bindings in
        List.iter
          (fun (ctx, act, completion) ->
            if !remaining > 0 then
              let id = { ctx; act } in
              let explicitly_configured =
                List.mem_assoc id !configured
              in
              let skip =
                ((not workspace)
                 && (is_side_pane id || act = "open_agents"))
                || explicitly_configured
              in
              if not skip then
                List.iter
                  (fun prefix ->
                    if !remaining > 0 then
                      let binding =
                        { binding_action = id; prefix;
                          completion = normalize_stroke completion;
                          spec = "leader " ^ completion;
                          implicit = true }
                      in
                      let workspace_conflict =
                        id = { ctx = K.Global; act = "hide_all_sidebars" }
                        && (is_copy_or_quit_stroke prefix
                            || is_copy_or_quit_stroke
                                 binding.completion)
                      in
                      let chord_conflict =
                        List.exists
                          (fun existing ->
                            action_overlaps id existing.binding_action
                            && existing.prefix = prefix
                            && existing.completion
                               = binding.completion)
                          !bindings
                      in
                      let single_conflict =
                        List.exists
                          (fun (other_id, specs) ->
                            (action_overlaps id other_id
                             || other_id.ctx = K.Pager)
                            && List.mem prefix specs)
                          singles
                      in
                      if
                        not
                          (workspace_conflict || chord_conflict
                           || single_conflict)
                      then (
                        bindings := !bindings @ [ binding ];
                        decr remaining))
                  leader)
          K.leader_defaults;
        let resolved =
          { leader; bindings = !bindings;
            configured = List.rev !configured; singles }
        in
        (* Validation, in upstream order per binding:
           shape, reserved strokes, leader-repeat,
           prefix shadowing, duplicate chords.  Implicit
           bindings were admitted conflict-free. *)
        let rec validate index = function
          | [] -> Ok resolved
          | binding :: rest ->
              if binding.implicit then validate (index + 1) rest
              else
                (match validate_binding_shape ~windows binding with
                 | Error e -> Error e
                 | Ok () ->
                     (match validate_reserved_strokes binding with
                      | Error e -> Error e
                      | Ok () ->
                          let leader_repeat =
                            binding.completion = binding.prefix
                            && ((List.mem binding.prefix leader
                                 && K.context_overlaps
                                      binding.binding_action.ctx
                                      K.Global)
                                || List.exists
                                     (fun other ->
                                       is_leader_spec other
                                       && other.prefix = binding.prefix
                                       && action_overlaps other.binding_action
                                            binding.binding_action)
                                     resolved.bindings)
                          in
                          if leader_repeat then
                            Error
                              (Printf.sprintf
                                 "Ambiguous `%s` = `%s`: repeating \
                                  the leader is reserved for \
                                  cancellation."
                                 (config_path binding.binding_action)
                                 binding.spec)
                          else
                            let shadow =
                              List.find_opt
                                (fun (other_id, specs) ->
                                  action_overlaps binding.binding_action
                                    other_id
                                  && List.mem binding.prefix specs)
                                singles
                            in
                            (match shadow with
                             | Some (other_id, _) ->
                                 Error
                                   (Printf.sprintf
                                      "Ambiguous `%s` = `%s`: its \
                                       prefix shadows `%s`. Unbind \
                                       or remap the existing \
                                       shortcut before using it as a \
                                       chord prefix."
                                      (config_path
                                         binding.binding_action)
                                      binding.spec
                                      (K.config_name other_id.ctx
                                       ^ "." ^ other_id.act))
                             | None ->
                                 let previous =
                                   List.filteri
                                     (fun i _ -> i < index)
                                     resolved.bindings
                                 in
                                 (match
                                    List.find_opt
                                      (fun other ->
                                        other.binding_action
                                        <> binding.binding_action
                                        && (action_overlaps
                                              other.binding_action
                                              binding.binding_action
                                            || action_overlaps
                                                 binding.binding_action
                                                 other.binding_action)
                                        && other.prefix = binding.prefix
                                        && other.completion
                                           = binding.completion
                                        && not
                                             ((other.binding_action
                                               = { ctx = K.Global;
                                                   act = "find_transcript" }
                                               && binding.binding_action
                                                  = { ctx = K.Pager;
                                                      act = "find" })
                                              || (other.binding_action
                                                  = { ctx = K.Pager;
                                                      act = "find" }
                                                  && binding.binding_action
                                                     = { ctx = K.Global;
                                                         act =
                                                           "find_transcript" })))
                                      previous
                                  with
                                  | Some other ->
                                      Error
                                        (Printf.sprintf
                                           "Ambiguous `%s` = `%s`: \
                                            the same chord is already \
                                            assigned to `%s`. Choose \
                                            a unique chord and retry."
                                           (config_path
                                              binding.binding_action)
                                           binding.spec
                                           (K.config_name
                                              other.binding_action.ctx
                                            ^ "."
                                            ^ other.binding_action.act))
                                  | None ->
                                      validate (index + 1) rest))))
        in
        validate 0 resolved.bindings

let active_chord_specs resolved id =
  match configured_specs resolved id with
  | Some specs -> specs
  | None ->
      let plain = singles_of resolved id in
      let chord_specs =
        resolved.bindings
        |> List.filter (fun b -> b.binding_action = id)
        |> List.map (fun b ->
               if starts_with b.spec "leader " then
                 let available =
                   List.for_all
                     (fun prefix ->
                       List.exists
                         (fun other ->
                           other.binding_action = id
                           && other.prefix = prefix
                           && other.completion = b.completion)
                         resolved.bindings)
                     resolved.leader
                 in
                 if available then b.spec
                 else b.prefix ^ " " ^ b.completion
               else b.spec)
      in
      Capture.dedup_bindings (plain @ chord_specs)

let primary_hint resolved id =
  match active_chord_specs resolved id with
  | [] -> None
  | spec :: _ -> Some spec

(* Dispatch tokens: one internal function key per
   action in inventory order, F25..F255. *)
let dispatch_token id =
  let rec find index = function
    | [] -> None
    | (_, ctx, act) :: rest ->
        if ctx = id.ctx && act = id.act then
          let f = first_dispatch_function_key + index in
          if f <= last_dispatch_function_key then
            Some (Printf.sprintf "f%d" f)
          else None
        else find (index + 1) rest
  in
  find 0 K.all_actions

let is_dispatch_token spec =
  match stroke_parts spec with
  | [], key when starts_with key "f" ->
      (match
         int_of_string_opt
           (String.sub key 1 (String.length key - 1))
       with
       | Some n ->
           n >= first_dispatch_function_key
           && n <= last_dispatch_function_key
       | None -> false)
  | _ -> false

(* ---- context sets + matcher ---- *)

type context_set = {
  contexts : context list;
  activity_focus : bool;
  warnings_focus : bool;
  composer_edit_only : bool;
  cloud_environment : bool;
  main_composer_focus : bool;
  pane_direction : bool;
  side_pane : bool;
  focused_sidebar : bool;
  sidebar_chooser : bool;
  sidebar_resize : bool;
  open_pane : bool;
  transcript_select : bool;
  chat_scroll : bool;
}

let empty_set =
  { contexts = []; activity_focus = false; warnings_focus = false;
    composer_edit_only = false; cloud_environment = false;
    main_composer_focus = false; pane_direction = false;
    side_pane = false; focused_sidebar = false;
    sidebar_chooser = false; sidebar_resize = false;
    open_pane = false; transcript_select = false;
    chat_scroll = false }

let set_of ctx = { empty_set with contexts = [ ctx ] }
let set_with set ctx = { set with contexts = ctx :: set.contexts }
let set_contains set ctx = List.mem ctx set.contexts

let activity_set =
  { empty_set with contexts = [ K.List; K.Global ];
    activity_focus = true }

let warnings_set =
  { empty_set with contexts = [ K.List; K.Global ];
    warnings_focus = true }

let composer_edit_only_set =
  { empty_set with composer_edit_only = true }

let with_cloud_environment set = { set with cloud_environment = true }

let contains_action set id =
  if set.composer_edit_only && id.ctx = K.Composer then
    let edit = id.act = "undo" || id.act = "redo" in
    edit <> set_contains set K.Composer
  else if
    id.ctx = K.Composer && (id.act = "undo" || id.act = "redo")
  then set_contains set K.Composer && set_contains set K.Editor
  else if id.ctx = K.Pager && id.act = "mark_markdown" then
    set.transcript_select
  else if id.ctx = K.Global && id.act = "open_agents"
          && set.main_composer_focus
  then true
  else if id.ctx = K.Global && id.act = "change_host" then false
  else if id.ctx = K.Global && id.act = "choose_cloud_environment"
  then set.cloud_environment
  else if is_side_pane id then
    (match id.act with
     | "focus_pane_left" | "focus_pane_right" -> set.pane_direction
     | "move_divider_left" | "move_divider_right" ->
         set.focused_sidebar
     | "toggle_pane_zoom" -> set.open_pane
     | "close_sidebar_tab" -> set.side_pane || set.focused_sidebar
     | "sidebar_up" | "sidebar_down" -> set.focused_sidebar
     | "equalize_pane_widths" | "minimize_pane_width"
     | "maximize_pane_width" | "resize_panes" -> set.sidebar_resize
     | "focus_main_composer" | "hide_all_sidebars" ->
         set.main_composer_focus
     | "focus_sidebar_content" | "focus_sidebar_tabs" ->
         set.side_pane || set.sidebar_chooser
     | _ -> set.side_pane)
  else if K.is_chat_scroll { K.context = id.ctx; action = id.act }
  then set.chat_scroll
  else if K.is_main_chat_only { K.context = id.ctx; action = id.act }
  then
    set_contains set K.Chat && set_contains set K.Global
    && not (set_contains set K.List)
  else
    set_contains set id.ctx
    && ((not set.activity_focus) || id.ctx <> K.Global
        || List.mem id.act
             [ "focus_activity"; "find_transcript";
               "select_transcript" ])
    && ((not set.warnings_focus) || id.ctx <> K.List
        || id.act <> "accept")
    && ((not set.warnings_focus) || id.ctx <> K.Global
        || List.mem id.act [ "open_warnings"; "copy" ])

type pending = {
  pending_prefix : string;
  pending_contexts : context_set;
  started_at_ms : int;
  persistent : bool;
}

type matcher = { pending : pending option }

let matcher_new = { pending = None }
let matcher_is_pending matcher = matcher.pending <> None
let matcher_cancel matcher = ({ pending = None }, matcher.pending <> None)

let matcher_expire matcher ~now_ms ~contexts =
  match matcher.pending with
  | Some p
    when p.pending_contexts <> contexts
         || ((not p.persistent)
             && now_ms - p.started_at_ms >= key_chord_timeout_ms) ->
      ({ pending = None }, Some p.pending_contexts)
  | _ -> (matcher, None)

type chord_match =
  | Pass_through
  | Pending of string
  | Completed of action_id
  | Cancelled
  | Ignored

let stroke_matches binding_stroke key =
  normalize_stroke binding_stroke = normalize_stroke key

let binding_for_completion resolved ~prefix ~key ~contexts =
  let candidates =
    List.filter
      (fun b ->
        contains_action contexts b.binding_action
        && b.prefix = prefix
        && stroke_matches b.completion key)
      resolved.bindings
  in
  (* Warnings/activity: the local list chord wins over
     a global chord on the same strokes. *)
  match
    List.find_opt (fun b -> b.binding_action.ctx = K.List) candidates
  with
  | Some _ as found
    when contexts.warnings_focus || contexts.activity_focus ->
      found
  | _ -> (match candidates with [] -> None | b :: _ -> Some b)

let pending_actions resolved pending =
  resolved.bindings
  |> List.filter (fun b ->
         b.prefix = pending.pending_prefix
         && contains_action pending.pending_contexts b.binding_action
         && binding_for_completion resolved
              ~prefix:pending.pending_prefix ~key:b.completion
              ~contexts:pending.pending_contexts
            = Some b)
  |> List.map (fun b -> b.binding_action)

let matcher_advance matcher resolved ~key ~now_ms ~contexts
    ~is_press =
  if is_dispatch_token key then (matcher, Ignored)
  else
    let matcher, _expired =
      matcher_expire matcher ~now_ms ~contexts
    in
    if matcher.pending <> None && not is_press then (matcher, Ignored)
    else if not is_press then (matcher, Pass_through)
    else
      let after_pending =
        match matcher.pending with
        | None -> None
        | Some pending ->
            if key = "esc"
               || (pending.persistent
                   && stroke_matches pending.pending_prefix key)
            then Some ({ pending = None }, Cancelled)
            else
              (match
                 binding_for_completion resolved
                   ~prefix:pending.pending_prefix ~key ~contexts
               with
               | Some binding ->
                   Some
                     ( { pending = None },
                       Completed binding.binding_action )
               | None -> None)
      in
      match after_pending with
      | Some result -> result
      | None ->
          (match
             List.find_opt
               (fun b ->
                 contains_action contexts b.binding_action
                 && stroke_matches b.prefix key)
               resolved.bindings
           with
           | Some binding ->
               let prefix = binding.prefix in
               let persistent =
                 List.exists
                   (fun b ->
                     b.prefix = prefix
                     && contains_action contexts b.binding_action
                     && (is_leader_spec b
                         || (List.mem prefix resolved.leader
                             && set_contains contexts K.Global
                             && not (set_contains contexts K.List)
                             && K.context_overlaps b.binding_action.ctx
                                  K.Global)))
                   resolved.bindings
               in
               ( { pending =
                     Some
                       { pending_prefix = prefix;
                         pending_contexts = contexts;
                         started_at_ms = now_ms; persistent } },
                 Pending prefix )
           | None -> ({ pending = None }, Pass_through))
