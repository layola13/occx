(* Keymap picker catalog: visible actions with default
   binding summaries, transcribed from upstream
   keymap_setup/actions.rs KEYMAP_ACTIONS (fast-mode
   visible; workspace/multi-backend gated actions
   hidden, matching the default filter) and keymap.rs
   built_in_defaults binding summaries
   (format_action_binding_summary: config key specs,
   deduplicated, "unbound" when empty).
   Oracle 0.164.0-alpha.9 shows 154 actions / 6 unbound;
   source 52baeae catalog is 165 / 8 -- version skew
   registered in DIFFERENTIAL_SCAN_VERDICTS.md fix
   round five, not rolled back (CONTRACT section 7).
   ococ reuse: none (ococ has no keymap catalog);
   new-written codex surface. *)

type action_row = {
  context : string;
  context_label : string;
  action : string;
  label : string;
  description : string;
  bindings : string; (* summary or "unbound" *)
}

let row context context_label action label description bindings =
  { context; context_label; action; label; description; bindings }

let actions =
  [
    row "global" "Global" "open_agents" "Open Agents" "Open and focus Command Center. A matching Agents binding takes priority there." "unbound";
    row "global" "Global" "open_transcript" "Open Transcript" "Open the transcript overlay." "ctrl-t";
    row "global" "Global" "find_transcript" "Find Transcript" "Find text in the full transcript." "f3";
    row "global" "Global" "focus_activity" "Focus Activity" "Focus transcript activity groups to expand or collapse their details." "f4";
    row "global" "Global" "open_external_editor" "Open External Editor" "Open the current draft in an external editor." "ctrl-g";
    row "global" "Global" "copy" "Copy" "Copy the last agent response to the clipboard." "ctrl-o";
    row "global" "Global" "clear_terminal" "Clear Terminal" "Clear the terminal UI." "ctrl-l";
    row "global" "Global" "toggle_vim_mode" "Toggle Vim Mode" "Turn Vim composer mode on or off." "unbound";
    row "global" "Global" "toggle_fast_mode" "Toggle Fast Mode" "Turn Fast mode on or off." "unbound";
    row "global" "Global" "toggle_raw_output" "Toggle Raw Output" "Toggle raw scrollback mode." "alt-r";
    row "global" "Global" "toggle_side_conversation" "Toggle Side Conversation" "Switch between a side conversation and its parent." "ctrl-/";
    row "global" "Global" "leader" "Leader" "Set the prefix used by shared leader shortcuts." "ctrl-x";
    row "chat" "Chat" "interrupt_turn" "Interrupt Turn" "Interrupt the active turn." "esc";
    row "chat" "Chat" "decrease_reasoning_effort" "Decrease Reasoning Effort" "Decrease reasoning effort." "alt-,, shift-down";
    row "chat" "Chat" "increase_reasoning_effort" "Increase Reasoning Effort" "Increase reasoning effort." "alt-., shift-up";
    row "chat" "Chat" "previous_permission_mode" "Previous Permission Mode" "Switch to the previous available permission mode." "unbound";
    row "chat" "Chat" "next_permission_mode" "Next Permission Mode" "Switch to the next available permission mode." "unbound";
    row "chat" "Chat" "edit_queued_message" "Edit Queued Message" "Move forward through questions, then edit the last queued message." "shift-left, alt-up";
    row "chat" "Chat" "prompt_stack_back" "Prompt Stack Back" "Move back through questions toward the composer." "shift-right, alt-down";
    row "chat" "Chat" "skip_question" "Skip Question" "Skip the focused question." "ctrl-]";
    row "chat" "Chat" "toggle_voice" "Toggle Voice" "Start or stop a voice conversation." "f8";
    row "chat" "Chat" "open_presets" "Open Presets" "Run or save reusable inputs." "leader p (ctrl-x p)";
    row "chat" "Chat" "toggle_voice_mute" "Toggle Voice Mute" "Mute or unmute the voice microphone." "f9";
    row "chat" "Chat" "scroll_up" "Scroll Up" "Scroll up by one row." "unbound";
    row "chat" "Chat" "scroll_down" "Scroll Down" "Scroll down by one row." "unbound";
    row "composer" "Composer" "submit" "Submit" "Submit the current composer draft." "enter";
    row "composer" "Composer" "queue" "Queue" "Queue the draft while a task is running." "tab";
    row "composer" "Composer" "toggle_shortcuts" "Toggle Shortcuts" "Show or hide the composer shortcut overlay." "?, shift-?";
    row "composer" "Composer" "history_search_previous" "History Search Previous" "Open history search or move to the previous match." "ctrl-r";
    row "composer" "Composer" "history_search_next" "History Search Next" "Move to the next history search match." "ctrl-s";
    row "composer" "Composer" "undo" "Undo" "Undo the last composer edit." "u";
    row "composer" "Composer" "redo" "Redo" "Redo the last composer edit." "ctrl-r";
    row "editor" "Editor" "insert_newline" "Insert Newline" "Insert a newline in the editor." "ctrl-j, ctrl-m, enter, shift-enter, alt-enter";
    row "editor" "Editor" "move_left" "Move Left" "Move the cursor left." "h, left";
    row "editor" "Editor" "move_right" "Move Right" "Move the cursor right." "l, right";
    row "editor" "Editor" "move_up" "Move Up" "Move the cursor up." "k, up";
    row "editor" "Editor" "move_down" "Move Down" "Move the cursor down." "j, down";
    row "editor" "Editor" "move_word_left" "Move Word Left" "Move to the beginning of the previous word." "alt-b, alt-left, ctrl-left";
    row "editor" "Editor" "move_word_right" "Move Word Right" "Move to the end of the next word." "alt-f, alt-right, ctrl-right";
    row "editor" "Editor" "move_line_start" "Move Line Start" "Move to the beginning of the line." "0";
    row "editor" "Editor" "move_line_end" "Move Line End" "Move to the end of the line." "$, shift-$";
    row "editor" "Editor" "delete_backward" "Delete Backward" "Delete one grapheme to the left." "backspace, shift-backspace, ctrl-h";
    row "editor" "Editor" "delete_forward" "Delete Forward" "Delete one grapheme to the right." "delete, shift-delete, ctrl-d";
    row "editor" "Editor" "delete_backward_word" "Delete Backward Word" "Delete the previous word." "alt-backspace, ctrl-backspace, ctrl-shift-backspace, ctrl-w, ctrl-alt-h";
    row "editor" "Editor" "delete_forward_word" "Delete Forward Word" "Delete the next word." "alt-delete, ctrl-delete, ctrl-shift-delete, alt-d";
    row "editor" "Editor" "kill_line_start" "Kill Line Start" "Delete from cursor to line start." "ctrl-u, super-backspace";
    row "editor" "Editor" "kill_whole_line" "Kill Whole Line" "Delete the current line." "unbound";
    row "editor" "Editor" "kill_line_end" "Kill Line End" "Delete from cursor to line end." "ctrl-k";
    row "editor" "Editor" "yank" "Yank" "Paste the kill buffer." "ctrl-y";
    row "vim_normal" "Vim normal" "enter_insert" "Enter Insert" "Enter insert mode at the cursor." "i, insert";
    row "vim_normal" "Vim normal" "append_after_cursor" "Append After Cursor" "Enter insert mode after the cursor." "a";
    row "vim_normal" "Vim normal" "append_line_end" "Append Line End" "Enter insert mode at end of line." "shift-a";
    row "vim_normal" "Vim normal" "insert_line_start" "Insert Line Start" "Enter insert mode at the first non-blank character." "shift-i";
    row "vim_normal" "Vim normal" "open_line_below" "Open Line Below" "Open a new line below and enter insert mode." "o";
    row "vim_normal" "Vim normal" "open_line_above" "Open Line Above" "Open a new line above and enter insert mode." "shift-o";
    row "vim_normal" "Vim normal" "enter_replace_mode" "Enter Replace Mode" "Enter replace mode and overwrite characters." "shift-r";
    row "vim_normal" "Vim normal" "move_left" "Move Left" "Move left in Vim normal mode." "h, left";
    row "vim_normal" "Vim normal" "move_right" "Move Right" "Move right in Vim normal mode." "l, right";
    row "vim_normal" "Vim normal" "move_up" "Move Up" "Move up or recall older history in Vim normal mode." "k, up";
    row "vim_normal" "Vim normal" "move_down" "Move Down" "Move down or recall newer history in Vim normal mode." "j, down";
    row "vim_normal" "Vim normal" "move_word_forward" "Move Word Forward" "Move to the start of the next word." "w";
    row "vim_normal" "Vim normal" "move_word_backward" "Move Word Backward" "Move to the start of the previous word." "b";
    row "vim_normal" "Vim normal" "move_word_end" "Move Word End" "Move to the end of the current or next word." "e";
    row "vim_normal" "Vim normal" "move_line_start" "Move Line Start" "Move to the start of the line." "0";
    row "vim_normal" "Vim normal" "move_line_end" "Move Line End" "Move to the end of the line." "$, shift-$";
    row "vim_normal" "Vim normal" "find_forward" "Find Forward" "Find the next character on the current line." "f";
    row "vim_normal" "Vim normal" "find_backward" "Find Backward" "Find the previous character on the current line." "shift-f";
    row "vim_normal" "Vim normal" "till_forward" "Till Forward" "Stop before the next character on the current line." "t";
    row "vim_normal" "Vim normal" "till_backward" "Till Backward" "Stop after the previous character on the current line." "shift-t";
    row "vim_normal" "Vim normal" "jump_top" "Jump Top" "Jump to the first buffer line." "g g";
    row "vim_normal" "Vim normal" "jump_bottom" "Jump Bottom" "Jump to the last buffer line." "shift-g";
    row "vim_normal" "Vim normal" "delete_char" "Delete Char" "Delete the character under the cursor." "x";
    row "vim_normal" "Vim normal" "replace_char" "Replace Char" "Replace the character under the cursor." "r";
    row "vim_normal" "Vim normal" "toggle_case" "Toggle Case" "Toggle the case of the character under the cursor and move right." "~";
    row "vim_normal" "Vim normal" "repeat_last_change" "Repeat Last Change" "Repeat the last complete edit." ".";
    row "vim_normal" "Vim normal" "substitute_char" "Substitute Char" "Delete the character under the cursor and enter insert mode." "s";
    row "vim_normal" "Vim normal" "delete_to_line_end" "Delete To Line End" "Delete from cursor to end of line." "shift-d";
    row "vim_normal" "Vim normal" "change_to_line_end" "Change To Line End" "Change from cursor to end of line and enter insert mode." "shift-c";
    row "vim_normal" "Vim normal" "yank_line" "Yank Line" "Yank the entire line." "shift-y";
    row "vim_normal" "Vim normal" "paste_before" "Paste Before" "Paste before the cursor or above the current line." "shift-p";
    row "vim_normal" "Vim normal" "delete_char_backward" "Delete Char Backward" "Delete the character before the cursor." "shift-x";
    row "vim_normal" "Vim normal" "substitute_line" "Substitute Line" "Change the current line and enter insert mode." "shift-s";
    row "vim_normal" "Vim normal" "paste_after" "Paste After" "Paste after the cursor." "p";
    row "vim_normal" "Vim normal" "start_delete_operator" "Start Delete Operator" "Begin a delete operator and wait for a motion." "d";
    row "vim_normal" "Vim normal" "start_yank_operator" "Start Yank Operator" "Begin a yank operator and wait for a motion." "y";
    row "vim_normal" "Vim normal" "start_change_operator" "Start Change Operator" "Begin a change operator and wait for a motion or text object." "c";
    row "vim_normal" "Vim normal" "undo" "Undo" "Undo the last complete edit." "u";
    row "vim_normal" "Vim normal" "redo" "Redo" "Redo the last undone edit." "ctrl-r";
    row "vim_normal" "Vim normal" "cancel_operator" "Cancel Operator" "Cancel a pending Vim operator." "esc";
    row "vim_search" "Vim search" "forward" "Forward" "Search forward in the active buffer." "/";
    row "vim_search" "Vim search" "backward" "Backward" "Search backward in the active buffer." "?";
    row "vim_search" "Vim search" "next" "Next" "Repeat the accepted search." "n";
    row "vim_search" "Vim search" "previous" "Previous" "Repeat the search in the opposite direction." "shift-n";
    row "vim_operator" "Vim operator" "delete_line" "Delete Line" "Repeat delete operator to delete the whole line." "d";
    row "vim_operator" "Vim operator" "yank_line" "Yank Line" "Repeat yank operator to yank the whole line." "y";
    row "vim_operator" "Vim operator" "motion_left" "Motion Left" "Operator motion left." "h";
    row "vim_operator" "Vim operator" "motion_right" "Motion Right" "Operator motion right." "l";
    row "vim_operator" "Vim operator" "motion_up" "Motion Up" "Operator motion up." "k";
    row "vim_operator" "Vim operator" "motion_down" "Motion Down" "Operator motion down." "j";
    row "vim_operator" "Vim operator" "motion_word_forward" "Motion Word Forward" "Operator motion to start of next word." "w";
    row "vim_operator" "Vim operator" "motion_word_backward" "Motion Word Backward" "Operator motion to start of previous word." "b";
    row "vim_operator" "Vim operator" "motion_word_end" "Motion Word End" "Operator motion to end of word." "e";
    row "vim_operator" "Vim operator" "motion_line_start" "Motion Line Start" "Operator motion to line start." "0";
    row "vim_operator" "Vim operator" "motion_line_end" "Motion Line End" "Operator motion to line end." "$, shift-$";
    row "vim_operator" "Vim operator" "motion_find_forward" "Motion Find Forward" "Operator motion to the next character on the current line." "f";
    row "vim_operator" "Vim operator" "motion_find_backward" "Motion Find Backward" "Operator motion to the previous character on the current line." "shift-f";
    row "vim_operator" "Vim operator" "motion_till_forward" "Motion Till Forward" "Stop before the next character on the current line." "t";
    row "vim_operator" "Vim operator" "motion_till_backward" "Motion Till Backward" "Stop after the previous character on the current line." "shift-t";
    row "vim_operator" "Vim operator" "motion_jump_top" "Motion Jump Top" "Operator motion to the first buffer line." "g g";
    row "vim_operator" "Vim operator" "motion_jump_bottom" "Motion Jump Bottom" "Operator motion to the last buffer line." "shift-g";
    row "vim_operator" "Vim operator" "select_inner_text_object" "Select Inner Text Object" "Select an inner text object." "i";
    row "vim_operator" "Vim operator" "select_around_text_object" "Select Around Text Object" "Select an around text object." "a";
    row "vim_operator" "Vim operator" "cancel" "Cancel" "Cancel the pending operator." "esc";
    row "vim_text_object" "Vim text object" "word" "Word" "Target the current word." "w";
    row "vim_text_object" "Vim text object" "big_word" "Big Word" "Target the current WORD." "shift-w";
    row "vim_text_object" "Vim text object" "parentheses" "Parentheses" "Target enclosing parentheses." "(')), shift(KeyCode::Char('(')), plain(KeyCode::Char(')')), shift(KeyCode::Char('), b";
    row "vim_text_object" "Vim text object" "brackets" "Brackets" "Target enclosing brackets." "[')), plain(KeyCode::Char(']";
    row "vim_text_object" "Vim text object" "braces" "Braces" "Target enclosing braces." "{, shift-{, }, shift-}, shift-b";
    row "vim_text_object" "Vim text object" "double_quote" "Double Quote" "Target enclosing double quotes." "\", shift-\"";
    row "vim_text_object" "Vim text object" "single_quote" "Single Quote" "Target enclosing single quotes." "\\'";
    row "vim_text_object" "Vim text object" "backtick" "Backtick" "Target enclosing backticks." "`";
    row "vim_text_object" "Vim text object" "cancel" "Cancel" "Cancel the pending text object." "esc";
    row "pager" "Pager" "scroll_up" "Scroll Up" "Scroll up by one row." "up, k";
    row "pager" "Pager" "scroll_down" "Scroll Down" "Scroll down by one row." "down, j";
    row "pager" "Pager" "page_up" "Page Up" "Scroll up by one page." "page-up, shift-space, ctrl-b";
    row "pager" "Pager" "page_down" "Page Down" "Scroll down by one page." "page-down, space, ctrl-f";
    row "pager" "Pager" "half_page_up" "Half Page Up" "Scroll up by half a page." "ctrl-u";
    row "pager" "Pager" "half_page_down" "Half Page Down" "Scroll down by half a page." "ctrl-d";
    row "pager" "Pager" "jump_top" "Jump Top" "Jump to the beginning." "home";
    row "pager" "Pager" "jump_bottom" "Jump Bottom" "Jump to the end." "end";
    row "pager" "Pager" "close" "Close" "Close the pager overlay." "q, ctrl-c";
    row "pager" "Pager" "close_transcript" "Close Transcript" "Close the transcript overlay." "ctrl-t";
    row "pager" "Pager" "find" "Find" "Find text in a transcript pager." "f3, /";
    row "pager" "Pager" "mark_markdown" "Mark Markdown" "Mark Markdown blocks in transcript selection mode." "m";
    row "list" "List" "move_up" "Move Up" "Move list selection up." "up, ctrl-p, ctrl-k, k";
    row "list" "List" "move_down" "Move Down" "Move list selection down." "down, ctrl-n, ctrl-j, j";
    row "list" "List" "move_left" "Move Left" "Move horizontally left in list pickers." "left, ctrl-h";
    row "list" "List" "move_right" "Move Right" "Move horizontally right in list pickers." "right, ctrl-l";
    row "list" "List" "page_up" "Page Up" "Move list selection up by one page." "page-up, ctrl-b";
    row "list" "List" "page_down" "Page Down" "Move list selection down by one page." "page-down, ctrl-f";
    row "list" "List" "jump_top" "Jump Top" "Jump to the first list item." "home";
    row "list" "List" "jump_bottom" "Jump Bottom" "Jump to the last list item." "end";
    row "list" "List" "accept" "Accept" "Accept the current list selection." "enter";
    row "list" "List" "cancel" "Cancel" "Cancel and close selection views." "esc";
    row "agents" "Agents" "next_group" "Next Group" "Select the first task in the next group." "shift-down, shift-j";
    row "agents" "Agents" "previous_group" "Previous Group" "Select the first task in the previous group." "shift-up, shift-k";
    row "agents" "Agents" "resume" "Resume" "Open the session resume picker." "o";
    row "agents" "Agents" "search" "Search" "Search the available agent tasks." "/, f3";
    row "agents" "Agents" "new_task" "New Task" "Open a new session in the selected checkout." "n";
    row "agents" "Agents" "new_worktree" "New Worktree" "Open a new session in a worktree from the project default branch." "w";
    row "agents" "Agents" "fork" "Fork" "Fork the selected conversation and open the new session." "f";
    row "agents" "Agents" "rename" "Rename" "Rename the selected task." "r";
    row "agents" "Agents" "stop" "Stop" "Stop the selected running task." "x";
    row "agents" "Agents" "archive" "Archive" "Archive the selected task and its child agents." "a";
    row "agents" "Agents" "delete" "Delete" "Permanently delete the selected task and its child agents." "backspace";
    row "agents" "Agents" "hide" "Hide" "Hide the selected task until explicitly resumed." "h";
    row "agents" "Agents" "toggle_grouping" "Toggle Grouping" "Cycle task grouping by project, directory, status, or model." "ctrl-g";
    row "approval" "Approval" "open_fullscreen" "Open Fullscreen" "Open approval details fullscreen." "ctrl-a, ctrl-shift-a";
    row "approval" "Approval" "open_thread" "Open Thread" "Open the approval source thread when available." "o";
    row "approval" "Approval" "approve" "Approve" "Approve the primary option." "y";
    row "approval" "Approval" "approve_for_session" "Approve For Session" "Approve for the session when available." "a";
    row "approval" "Approval" "approve_for_prefix" "Approve For Prefix" "Approve with an exec-policy prefix when available." "p";
    row "approval" "Approval" "deny" "Deny" "Choose the explicit deny option when available." "d";
    row "approval" "Approval" "decline" "Decline" "Decline and provide corrective guidance." "esc, n";
    row "approval" "Approval" "cancel" "Cancel" "Cancel an elicitation request." "c";
  ]

let total = List.length actions

let unbound_count =
  List.length (List.filter (fun r -> r.bindings = "unbound") actions)

(* keymap_setup/picker.rs KEYMAP_COMMON_ACTIONS order *)
let common_keys =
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
    ("approval", "approve_for_session");
    ("approval", "decline"); ("approval", "cancel") ]

let common_actions =
  List.filter_map
    (fun (context, action) ->
      List.find_opt
        (fun r -> r.context = context && r.action = action)
        actions)
    common_keys

(* KEYMAP_CONTEXT_TABS: label, description, contexts *)
let context_tabs =
  [ ("App", "Global and chat-level shortcuts.", [ "global"; "chat" ]);
    ("Composer", "Composer submission and queue shortcuts.",
     [ "composer" ]);
    ("Editor", "Inline editor movement and editing shortcuts.",
     [ "editor" ]);
    ("Vim", "Vim normal-mode and operator shortcuts.",
     [ "vim_normal"; "vim_operator"; "vim_search";
       "vim_text_object" ]);
    ("Navigation", "Pager and selection-list navigation shortcuts.",
     [ "pager"; "list" ]);
    ("Agents", "Shared agents dashboard shortcuts.", [ "agents" ]);
    ("Approval", "Approval prompt shortcuts.", [ "approval" ]) ]

