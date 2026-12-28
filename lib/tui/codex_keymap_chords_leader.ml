(* Keymap depth transcription (T7 stub-clearing round).
   Upstream: codex-rs/tui/src/keymap/{bindings,chords,
   chords/leader_defaults,leader,navigation,vim_search}.rs
   at 52baeae. Default bindings live in Codex_keymap.
   ococ reuse: lib/tui_input.ml key decoding shape; contexts,
   chord policy and validation wording are codex. *)

(* ---- bindings.rs ---- *)
type context =
  | Global
  | Chat
  | Voice
  | Composer
  | Editor
  | VimNormal
  | VimOperator
  | VimSearch
  | VimTextObject
  | Pager
  | List
  | Agents
  | Approval

let config_name = function
  | Global -> "global"
  | Chat | Voice -> "chat"
  | Composer -> "composer"
  | Editor -> "editor"
  | VimNormal -> "vim_normal"
  | VimOperator -> "vim_operator"
  | VimSearch -> "vim_search"
  | VimTextObject -> "vim_text_object"
  | Pager -> "pager"
  | List -> "list"
  | Agents -> "agents"
  | Approval -> "approval"

let allows_plain_chord_prefix = function
  | VimNormal | VimOperator | VimSearch | VimTextObject -> true
  | _ -> false

let is_shared_main = function
  | Global | Chat | Voice | Composer -> true
  | _ -> false

let is_main_editor = function
  | Editor | VimNormal | VimOperator | VimSearch | VimTextObject ->
      true
  | _ -> false

let context_overlaps a b =
  a = b
  ||
  match (a, b) with
  | VimSearch, (VimNormal | VimOperator)
  | (VimNormal | VimOperator), VimSearch
  | Voice, Pager
  | Pager, Voice
  | List, Approval
  | Approval, List
  | List, Agents
  | Agents, List
  | Chat, List
  | List, Chat -> true
  | _ ->
      (is_shared_main a && is_main_editor b)
      || (is_shared_main b && is_main_editor a)
      || (is_shared_main a && is_shared_main b)

type action_id = { context : context; action : string }

let hide_all_sidebars =
  { context = Global; action = "hide_all_sidebars" }

let side_pane_actions =
  [
    "focus_main_composer"; "focus_sidebar_content";
    "focus_sidebar_tabs"; "hide_pane"; "hide_all_sidebars";
    "close_sidebar_tab"; "sidebar_up"; "sidebar_down";
    "focus_pane_left"; "focus_pane_right"; "minimize_pane_width";
    "maximize_pane_width"; "equalize_pane_widths"; "resize_panes";
    "move_divider_left"; "move_divider_right"; "toggle_pane_zoom";
  ]

let is_side_pane id =
  id.context = Global && List.mem id.action side_pane_actions

let is_chat_scroll id =
  id.context = Chat
  && (id.action = "scroll_up" || id.action = "scroll_down")

let is_main_chat_only id =
  id.context = Chat && id.action = "open_presets"

let config_path id =
  "tui.keymap." ^ config_name id.context ^ "." ^ id.action

(* Action-level overlap with list exceptions (bindings.rs). *)
let action_overlaps a b =
  match (a.context, b.context) with
  | Chat, List -> not (is_main_chat_only a)
  | List, Chat -> not (is_main_chat_only b)
  | Global, List ->
      List.mem a.action
        [ "focus_activity"; "find_transcript"; "select_transcript" ]
  | List, Global ->
      List.mem b.action
        [ "focus_activity"; "find_transcript"; "select_transcript" ]
  | _ -> context_overlaps a.context b.context

(* Full action inventory from the bindings.rs macro table:
   (config context, runtime context, action). *)
let all_actions : (string * context * string) list =
  [
  ("global", Global, "change_host");
  ("global", Global, "choose_cloud_environment");
  ("global", Global, "open_agents");
  ("global", Global, "open_transcript");
  ("global", Global, "find_transcript");
  ("global", Global, "select_transcript");
  ("global", Global, "focus_activity");
  ("global", Global, "focus_main_composer");
  ("global", Global, "focus_sidebar_content");
  ("global", Global, "focus_sidebar_tabs");
  ("global", Global, "hide_pane");
  ("global", Global, "hide_all_sidebars");
  ("global", Global, "close_sidebar_tab");
  ("global", Global, "sidebar_up");
  ("global", Global, "sidebar_down");
  ("global", Global, "focus_pane_left");
  ("global", Global, "focus_pane_right");
  ("global", Global, "minimize_pane_width");
  ("global", Global, "maximize_pane_width");
  ("global", Global, "equalize_pane_widths");
  ("global", Global, "resize_panes");
  ("global", Global, "move_divider_left");
  ("global", Global, "move_divider_right");
  ("global", Global, "toggle_pane_zoom");
  ("global", Global, "open_warnings");
  ("global", Global, "open_external_editor");
  ("global", Global, "copy");
  ("global", Global, "clear_terminal");
  ("global", Global, "toggle_vim_mode");
  ("global", Global, "toggle_fast_mode");
  ("global", Global, "toggle_raw_output");
  ("global", Global, "toggle_side_conversation");
  ("chat", Chat, "scroll_up");
  ("chat", Chat, "scroll_down");
  ("chat", Chat, "open_presets");
  ("chat", Chat, "toggle_voice");
  ("chat", Chat, "interrupt_turn");
  ("chat", Chat, "decrease_reasoning_effort");
  ("chat", Chat, "increase_reasoning_effort");
  ("chat", Chat, "previous_permission_mode");
  ("chat", Chat, "next_permission_mode");
  ("chat", Chat, "edit_queued_message");
  ("chat", Chat, "prompt_stack_back");
  ("chat", Chat, "skip_question");
  ("composer", Composer, "submit");
  ("composer", Composer, "queue");
  ("composer", Composer, "toggle_shortcuts");
  ("composer", Composer, "history_search_previous");
  ("composer", Composer, "history_search_next");
  ("composer", Composer, "undo");
  ("composer", Composer, "redo");
  ("editor", Editor, "insert_newline");
  ("editor", Editor, "move_left");
  ("editor", Editor, "move_right");
  ("editor", Editor, "move_up");
  ("editor", Editor, "move_down");
  ("editor", Editor, "move_word_left");
  ("editor", Editor, "move_word_right");
  ("editor", Editor, "move_line_start");
  ("editor", Editor, "move_line_end");
  ("editor", Editor, "delete_backward");
  ("editor", Editor, "delete_forward");
  ("editor", Editor, "delete_backward_word");
  ("editor", Editor, "delete_forward_word");
  ("editor", Editor, "kill_line_start");
  ("editor", Editor, "kill_whole_line");
  ("editor", Editor, "kill_line_end");
  ("editor", Editor, "yank");
  ("vim_normal", VimNormal, "enter_insert");
  ("vim_normal", VimNormal, "append_after_cursor");
  ("vim_normal", VimNormal, "append_line_end");
  ("vim_normal", VimNormal, "insert_line_start");
  ("vim_normal", VimNormal, "open_line_below");
  ("vim_normal", VimNormal, "open_line_above");
  ("vim_normal", VimNormal, "enter_replace_mode");
  ("vim_normal", VimNormal, "move_left");
  ("vim_normal", VimNormal, "move_right");
  ("vim_normal", VimNormal, "move_up");
  ("vim_normal", VimNormal, "move_down");
  ("vim_normal", VimNormal, "move_word_forward");
  ("vim_normal", VimNormal, "move_word_backward");
  ("vim_normal", VimNormal, "move_word_end");
  ("vim_normal", VimNormal, "move_line_start");
  ("vim_normal", VimNormal, "move_line_end");
  ("vim_normal", VimNormal, "find_forward");
  ("vim_normal", VimNormal, "find_backward");
  ("vim_normal", VimNormal, "till_forward");
  ("vim_normal", VimNormal, "till_backward");
  ("vim_normal", VimNormal, "jump_top");
  ("vim_normal", VimNormal, "jump_bottom");
  ("vim_normal", VimNormal, "delete_char");
  ("vim_normal", VimNormal, "replace_char");
  ("vim_normal", VimNormal, "toggle_case");
  ("vim_normal", VimNormal, "repeat_last_change");
  ("vim_normal", VimNormal, "substitute_char");
  ("vim_normal", VimNormal, "delete_to_line_end");
  ("vim_normal", VimNormal, "change_to_line_end");
  ("vim_normal", VimNormal, "yank_line");
  ("vim_normal", VimNormal, "paste_before");
  ("vim_normal", VimNormal, "delete_char_backward");
  ("vim_normal", VimNormal, "substitute_line");
  ("vim_normal", VimNormal, "paste_after");
  ("vim_normal", VimNormal, "start_delete_operator");
  ("vim_normal", VimNormal, "start_yank_operator");
  ("vim_normal", VimNormal, "start_change_operator");
  ("vim_normal", VimNormal, "undo");
  ("vim_normal", VimNormal, "redo");
  ("vim_normal", VimNormal, "cancel_operator");
  ("vim_search", VimSearch, "forward");
  ("vim_search", VimSearch, "backward");
  ("vim_search", VimSearch, "next");
  ("vim_operator", VimOperator, "delete_line");
  ("vim_operator", VimOperator, "yank_line");
  ("vim_operator", VimOperator, "motion_left");
  ("vim_operator", VimOperator, "motion_right");
  ("vim_operator", VimOperator, "motion_up");
  ("vim_operator", VimOperator, "motion_down");
  ("vim_operator", VimOperator, "motion_word_forward");
  ("vim_operator", VimOperator, "motion_word_backward");
  ("vim_operator", VimOperator, "motion_word_end");
  ("vim_operator", VimOperator, "motion_line_start");
  ("vim_operator", VimOperator, "motion_line_end");
  ("vim_operator", VimOperator, "motion_find_forward");
  ("vim_operator", VimOperator, "motion_find_backward");
  ("vim_operator", VimOperator, "motion_till_forward");
  ("vim_operator", VimOperator, "motion_till_backward");
  ("vim_operator", VimOperator, "motion_jump_top");
  ("vim_operator", VimOperator, "motion_jump_bottom");
  ("vim_operator", VimOperator, "select_inner_text_object");
  ("vim_operator", VimOperator, "select_around_text_object");
  ("vim_operator", VimOperator, "cancel");
  ("vim_text_object", VimTextObject, "word");
  ("vim_text_object", VimTextObject, "big_word");
  ("vim_text_object", VimTextObject, "parentheses");
  ("vim_text_object", VimTextObject, "brackets");
  ("vim_text_object", VimTextObject, "braces");
  ("vim_text_object", VimTextObject, "double_quote");
  ("vim_text_object", VimTextObject, "single_quote");
  ("vim_text_object", VimTextObject, "backtick");
  ("vim_text_object", VimTextObject, "cancel");
  ("pager", Pager, "scroll_up");
  ("pager", Pager, "scroll_down");
  ("pager", Pager, "page_up");
  ("pager", Pager, "page_down");
  ("pager", Pager, "half_page_up");
  ("pager", Pager, "half_page_down");
  ("pager", Pager, "jump_top");
  ("pager", Pager, "jump_bottom");
  ("pager", Pager, "close");
  ("pager", Pager, "close_transcript");
  ("pager", Pager, "find");
  ("pager", Pager, "mark_markdown");
  ("list", List, "move_up");
  ("list", List, "move_down");
  ("list", List, "move_left");
  ("list", List, "move_right");
  ("list", List, "page_up");
  ("list", List, "page_down");
  ("list", List, "jump_top");
  ("list", List, "jump_bottom");
  ("list", List, "accept");
  ("list", List, "cancel");
  ("agents", Agents, "next_group");
  ("agents", Agents, "previous_group");
  ("agents", Agents, "resume");
  ("agents", Agents, "search");
  ("agents", Agents, "new_task");
  ("agents", Agents, "new_worktree");
  ("agents", Agents, "fork");
  ("agents", Agents, "rename");
  ("agents", Agents, "stop");
  ("agents", Agents, "archive");
  ("agents", Agents, "delete");
  ("agents", Agents, "hide");
  ("agents", Agents, "toggle_pin");
  ("agents", Agents, "toggle_grouping");
  ("approval", Approval, "open_fullscreen");
  ("approval", Approval, "open_thread");
  ("approval", Approval, "approve");
  ("approval", Approval, "approve_for_session");
  ("approval", Approval, "approve_for_prefix");
  ("approval", Approval, "deny");
  ("approval", Approval, "decline");
  ("approval", Approval, "cancel");
  ]

let keymap_action_id ~context_name ~action =
  List.find_map
    (fun (name, ctx, act) ->
      if name = context_name && act = action then
        Some { context = ctx; action }
      else None)
    all_actions

let keymap_action_ids =
  List.map
    (fun (_, ctx, act) -> { context = ctx; action = act })
    all_actions

(* ---- chords.rs ---- *)
let chord_reveal_delay_ms = 350
let key_chord_timeout_ms = 1000
let max_leader_chord_bindings = 1024

(* Context-set bit flags (chords.rs). *)
let flag_activity_focus = 1 lsl 13
let flag_transcript_browsing = 1 lsl 14
let flag_transcript_close = 1 lsl 15
let flag_warnings_focus = 1 lsl 16
let flag_voice_toggle = 1 lsl 17
let flag_raw_key_capture = 1 lsl 18
let flag_voice_toggle_blocked = 1 lsl 19
let flag_transcript_actions = 1 lsl 20
let flag_backend_cycling = 1 lsl 21
let flag_side_pane = 1 lsl 22
let flag_main_composer_focus = 1 lsl 23
let flag_pane_direction = 1 lsl 24
let flag_open_pane = 1 lsl 25
let flag_focused_side_pane = 1 lsl 26
let flag_sidebar_chooser = 1 lsl 27
let flag_sidebar_resize = 1 lsl 28
let flag_focused_sidebar = 1 lsl 29
let flag_transcript_select = 1 lsl 30
let flag_composer_edit_only = 1 lsl 31
let flag_cloud_environment_selection = 1 lsl 32
let flag_composer_submit = 1 lsl 33
let flag_chat_scroll = 1 lsl 34

let context_bit ctx =
  let idx =
    match ctx with
    | Global -> 0
    | Chat -> 1
    | Voice -> 2
    | Composer -> 3
    | Editor -> 4
    | VimNormal -> 5
    | VimOperator -> 6
    | VimSearch -> 7
    | VimTextObject -> 8
    | Pager -> 9
    | List -> 10
    | Agents -> 11
    | Approval -> 12
  in
  1 lsl idx

type context_set = int

let set_of_context ctx = context_bit ctx
let set_with set ctx = set lor context_bit ctx
let set_contains set ctx = set land context_bit ctx <> 0
let set_union a b = a lor b
let set_without_composer_edits set =
  set land lnot flag_composer_edit_only

let set_transcript =
  set_of_context Pager lor flag_transcript_browsing

let set_activity = flag_activity_focus
let set_warnings = flag_warnings_focus
let set_raw_key_capture = flag_raw_key_capture

let set_contains_action set id = set_contains set id.context

(* Key representation: spec string normalized, e.g. "ctrl-x",
   "shift-tab", "left", "a". *)
type key_binding = string

type key_chord = { prefix : key_binding; completion : key_binding }

type chord_binding = {
  chord_action : action_id;
  chord : key_chord;
  spec : string;
}

type chord_keymap = {
  leader : key_binding list;
  chord_bindings : chord_binding list;
}

let chord_is_leader keymap binding =
  List.mem binding.chord.prefix keymap.leader

let binding_for_completion keymap ~prefix ~completion =
  List.find_opt
    (fun b ->
      b.chord.prefix = prefix && b.chord.completion = completion)
    keymap.chord_bindings

type chord_match =
  | Pass_through
  | Pending of key_binding
  | Completed of chord_binding
  | Cancelled
  | Ignored

type pending_chord = {
  started_at_ms : int;
  persistent : bool;
  pending_prefix : key_binding;
  contexts : context_set;
}

type chord_matcher = { pending : pending_chord option }

let matcher_new = { pending = None }
let matcher_is_pending m = m.pending <> None
let matcher_cancel m = ({ pending = None }, m.pending <> None)

(* Guide (shortcut HUD) shows after CHORD_REVEAL_DELAY. *)
let pending_visible p now_ms =
  p.persistent || now_ms - p.started_at_ms >= chord_reveal_delay_ms

(* expire: pending chord times out after KEY_CHORD_TIMEOUT
   unless persistent. *)
let matcher_expire m now_ms =
  match m.pending with
  | Some p
    when (not p.persistent)
         && now_ms - p.started_at_ms >= key_chord_timeout_ms ->
      ({ pending = None }, Some p.contexts)
  | _ -> (m, None)

(* advance: prefix key starts pending; completion key
   completes; Esc cancels; other keys ignored while pending
   (consumed), pass through otherwise. *)
let matcher_advance m keymap ~key ~now_ms ~contexts =
  match m.pending with
  | None ->
      let is_prefix =
        List.exists
          (fun b -> b.chord.prefix = key)
          keymap.chord_bindings
        || List.mem key keymap.leader
      in
      if is_prefix then
        ( {
            pending =
              Some
                {
                  started_at_ms = now_ms;
                  persistent = false;
                  pending_prefix = key;
                  contexts;
                };
          },
          Pending key )
      else (m, Pass_through)
  | Some p ->
      if key = "esc" then ({ pending = None }, Cancelled)
      else
        match
          binding_for_completion keymap ~prefix:p.pending_prefix
            ~completion:key
        with
        | Some binding -> ({ pending = None }, Completed binding)
        | None -> (m, Ignored)

let chord_completions keymap prefix =
  List.filter (fun b -> b.chord.prefix = prefix) keymap.chord_bindings

(* Reserved list bindings (chords.rs LIST_RESERVED_BINDINGS
   head): cancel ctrl-c etc. *)
let list_reserved_bindings =
  [
    ("cancel", "ctrl-c");
    ("resume_picker.toggle_transcript", "ctrl-t");
  ]

(* ---- leader.rs ---- *)
let default_leader = "ctrl-x"

(* Validation errors verbatim (leader.rs). *)
let validate_leader specs ~reserved =
  let rec go = function
    | [] -> Ok specs
    | spec :: rest ->
        if String.contains spec ' ' then
          Error
            "Invalid `tui.keymap.global.leader`: use a single prefix key."
        else if spec = "ctrl-z" then
          Error
            (Printf.sprintf
               "Invalid `tui.keymap.global.leader` = `%s`: ctrl-z is reserved for suspending the terminal on Unix."
               spec)
        else
          match
            List.find_opt (fun (_, key) -> key = spec) reserved
          with
          | Some (reserved_action, _) ->
              Error
                (Printf.sprintf
                   "Invalid `tui.keymap.global.leader` = `%s`: this key is reserved by `%s`."
                   spec reserved_action)
          | None ->
              (* plain character leader would intercept text *)
              if
                String.length spec = 1
                && spec.[0] >= 'a' && spec.[0] <= 'z'
              then
                Error
                  (Printf.sprintf
                     "Invalid `tui.keymap.global.leader` = `%s`: use ctrl, alt, super, or a non-character key so ordinary text input is not intercepted. Ctrl-alt characters may be AltGr input on Windows."
                     spec)
              else go rest
  in
  go specs

(* Default leader yields when shadowed by explicit ctrl-x
   use or a non-hide-all-sidebars chord on ctrl-x. *)
let resolve_leader ~configured ~shadowed =
  match configured with
  | Some specs -> specs
  | None -> if shadowed then [] else [ default_leader ]

(* ---- chords/leader_defaults.rs ---- *)
(* Implicit leader chords, in registration order:
   (context, action, completion spec). *)
let leader_defaults =
  [
    (Global, "change_host", "b");
    (Global, "select_transcript", "[");
    (Chat, "open_presets", "p");
    (Global, "focus_main_composer", "c");
    (Global, "focus_sidebar_content", "s");
    (Global, "hide_pane", "-");
    (Global, "focus_pane_left", "left");
    (Global, "focus_pane_left", "h");
    (Global, "focus_pane_right", "right");
    (Global, "focus_pane_right", "l");
    (Global, "toggle_pane_zoom", "z");
    (Global, "move_divider_left", "shift-h");
    (Global, "move_divider_right", "shift-l");
    (Global, "equalize_pane_widths", "=");
    (Global, "resize_panes", "r");
    (Global, "minimize_pane_width", ",");
    (Global, "maximize_pane_width", ".");
    (Global, "close_sidebar_tab", "w");
    (Global, "focus_sidebar_tabs", "t");
    (Global, "sidebar_up", "shift-tab");
    (Global, "sidebar_down", "tab");
    (Global, "sidebar_up", "up");
    (Global, "sidebar_up", "k");
    (Global, "sidebar_down", "down");
    (Global, "sidebar_down", "j");
    (Pager, "mark_markdown", "v");
    (Global, "choose_cloud_environment", "e");
    (Global, "open_agents", "a");
    (Global, "hide_all_sidebars", "o");
  ]

(* Register implicit chords for free leader slots: explicit
   binding/unbind wins; side-pane + open_agents need
   workspace; cap at MAX_LEADER_CHORD_BINDINGS. *)
let register_leader_defaults keymap ~workspace ~explicitly_configured =
  let existing_leader_count =
    List.length
      (List.filter (chord_is_leader keymap) keymap.chord_bindings)
  in
  let remaining =
    ref (max 0 (max_leader_chord_bindings - existing_leader_count))
  in
  let bindings = ref keymap.chord_bindings in
  List.iter
    (fun (ctx, name, completion) ->
      if !remaining > 0 then
        let action = { context = ctx; action = name } in
        let skip =
          ((not workspace)
           && (is_side_pane action || name = "open_agents"))
          || explicitly_configured action
        in
        if not skip then
          List.iter
            (fun prefix ->
              if !remaining > 0 then
                let binding =
                  {
                    chord_action = action;
                    chord = { prefix; completion };
                    spec = "leader " ^ completion;
                  }
                in
                let conflict =
                  List.exists
                    (fun existing ->
                      action_overlaps binding.chord_action
                        existing.chord_action
                      && existing.chord = binding.chord)
                    !bindings
                in
                if not conflict then (
                  bindings := !bindings @ [ binding ];
                  decr remaining))
            keymap.leader)
    leader_defaults;
  { keymap with chord_bindings = !bindings }

(* ---- navigation.rs ---- *)
(* Import vim move-right bindings into list navigation,
   excluding arrows/tab/backtab/?/backspace plain,
   dispatch tokens, reserved and already-bound keys. *)
let vim_navigation_import ~vim_move_right ~reserved ~already_bound =
  List.filter
    (fun key ->
      key <> "left" && key <> "right"
      && not
           (List.mem key [ "tab"; "shift-tab"; "?"; "backspace" ])
      && not (List.mem key reserved)
      && not (already_bound key))
    vim_move_right

(* ---- vim_search.rs ---- *)
type vim_search_keymap = {
  forward : key_binding list;
  backward : key_binding list;
  next : key_binding list;
  previous : key_binding list;
}

let vim_search_default =
  {
    forward = [ "/" ];
    backward = [ "?"; "shift-?" ];
    next = [ "n" ];
    previous = [ "N"; "shift-n" ];
  }

let vim_search_actions km =
  [
    ("forward", km.forward);
    ("backward", km.backward);
    ("next", km.next);
    ("previous", km.previous);
  ]

(* Conflict error wording (vim_search.rs). *)
let vim_search_conflict ~action ~other_path =
  Printf.sprintf "Conflicting `tui.keymap.vim_search.%s` and `%s` bindings"
    action other_path

let validate_vim_search_unique km =
  let seen = ref [] in
  let rec go = function
    | [] -> Ok km
    | (action, keys) :: rest ->
        if List.exists (fun k -> List.mem k !seen) keys then
          Error
            (Printf.sprintf
               "Conflicting `tui.keymap.vim_search.%s` bindings" action)
        else (
          seen := !seen @ keys;
          go rest)
  in
  go (vim_search_actions km)
