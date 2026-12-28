(* Runtime keymap tables and resolution surface: per-context
   binding tables (field order upstream), hint lookup, list
   action dispatch, base-layout fallback, image-paste gating,
   defaults/config entry points, reserved transcript
   bindings and binding-spec resolution helpers.
   Upstream: keymap.rs non-test residual body (40
   declarations) at 52baeae.  Tables are ordered
   action-name -> bindings associations whose field lists
   below are the upstream struct fields verbatim; chord
   hints, layout fallback, matcher advance and full config
   resolution are host hooks, guard order and wording follow
   upstream.
   ococ overlap: tui_input key decoding shape; keymap tables
   and policy are codex. *)

module K = Codex_keymap_chords_leader
module C = Codex_keymap_chord_context_surface

type key_binding = C.key_binding
type key_event = C.key_event
type binding_table = (string * key_binding list) list

let table_get table field =
  match List.assoc_opt field table with
  | Some bindings -> bindings
  | None -> []

let table_of_fields fields bindings =
  List.map (fun field -> (field, table_get bindings field)) fields

(* ---- AppKeymap ---- *)
let app_keymap_fields =
  [ "change_host"; "choose_cloud_environment";
    "focus_main_composer"; "focus_sidebar_content";
    "focus_sidebar_tabs"; "hide_pane"; "hide_all_sidebars";
    "close_sidebar_tab"; "sidebar_up"; "sidebar_down";
    "focus_pane_left"; "focus_pane_right";
    "minimize_pane_width"; "maximize_pane_width";
    "equalize_pane_widths"; "resize_panes";
    "move_divider_left"; "move_divider_right";
    "toggle_pane_zoom"; "open_agents"; "open_transcript";
    "find_transcript"; "select_transcript"; "focus_activity";
    "open_warnings"; "open_external_editor"; "copy";
    "clear_terminal"; "toggle_vim_mode"; "toggle_fast_mode";
    "toggle_raw_output"; "toggle_side_conversation" ]

type app_keymap = binding_table

(* ---- ChatKeymap ---- *)
let chat_keymap_fields =
  [ "scroll_up"; "scroll_down"; "open_presets"; "toggle_voice";
    "toggle_voice_mute"; "interrupt_turn";
    "decrease_reasoning_effort"; "increase_reasoning_effort";
    "previous_permission_mode"; "next_permission_mode";
    "edit_queued_message"; "prompt_stack_back";
    "skip_question" ]

type chat_keymap = {
  chat_table : binding_table;
  chat_chord_hints : C.chord_keymap;
}

(* ---- ComposerKeymap ---- *)
let composer_keymap_fields =
  [ "submit"; "queue"; "toggle_shortcuts";
    "history_search_previous"; "history_search_next"; "undo";
    "redo" ]

type composer_keymap = binding_table

(* ---- EditorKeymap ---- *)
let editor_keymap_fields =
  [ "insert_newline"; "move_left"; "move_right"; "move_up";
    "move_down"; "move_word_left"; "move_word_right";
    "move_line_start"; "move_line_end"; "delete_backward";
    "delete_forward"; "delete_backward_word";
    "delete_forward_word"; "kill_line_start";
    "kill_whole_line"; "kill_line_end"; "yank" ]

type editor_keymap = binding_table

(* ---- VimNormalKeymap ---- *)
let vim_normal_keymap_fields =
  [ "enter_insert"; "append_after_cursor"; "append_line_end";
    "insert_line_start"; "open_line_below"; "open_line_above";
    "enter_replace_mode"; "move_left"; "move_right"; "move_up";
    "move_down"; "move_word_forward"; "move_word_backward";
    "move_word_end"; "move_line_start"; "move_line_end";
    "find_forward"; "find_backward"; "till_forward";
    "till_backward"; "jump_top"; "jump_bottom"; "delete_char";
    "replace_char"; "toggle_case"; "repeat_last_change";
    "substitute_char"; "delete_to_line_end";
    "change_to_line_end"; "yank_line"; "paste_before";
    "delete_char_backward"; "substitute_line"; "paste_after";
    "start_delete_operator"; "start_yank_operator";
    "start_change_operator"; "undo"; "redo";
    "cancel_operator" ]

type vim_normal_keymap = binding_table

(* ---- VimOperatorKeymap ---- *)
let vim_operator_keymap_fields =
  [ "delete_line"; "yank_line"; "motion_left"; "motion_right";
    "motion_up"; "motion_down"; "motion_word_forward";
    "motion_word_backward"; "motion_word_end";
    "motion_line_start"; "motion_line_end"; "motion_find_forward";
    "motion_find_backward"; "motion_till_forward";
    "motion_till_backward"; "motion_jump_top";
    "motion_jump_bottom"; "select_inner_text_object";
    "select_around_text_object"; "cancel" ]

type vim_operator_keymap = binding_table

(* ---- VimTextObjectKeymap ---- *)
let vim_text_object_keymap_fields =
  [ "word"; "big_word"; "parentheses"; "brackets"; "braces";
    "double_quote"; "single_quote"; "backtick"; "cancel" ]

type vim_text_object_keymap = binding_table

(* ---- PagerKeymap ---- *)
let pager_keymap_fields =
  [ "scroll_up"; "scroll_down"; "page_up"; "page_down";
    "half_page_up"; "half_page_down"; "jump_top"; "jump_bottom";
    "close"; "close_transcript"; "find"; "mark_markdown" ]

type pager_keymap = {
  pager_table : binding_table;
  pager_chord_hints : C.chord_keymap;
}

(* ---- ListAction / ListKeymap ---- *)
type list_action =
  | Move_up
  | Move_down
  | Move_left
  | Move_right
  | Page_up
  | Page_down
  | Jump_top
  | Jump_bottom
  | Accept
  | Cancel

let list_action_config_name = function
  | Move_up -> "move_up"
  | Move_down -> "move_down"
  | Move_left -> "move_left"
  | Move_right -> "move_right"
  | Page_up -> "page_up"
  | Page_down -> "page_down"
  | Jump_top -> "jump_top"
  | Jump_bottom -> "jump_bottom"
  | Accept -> "accept"
  | Cancel -> "cancel"

let list_keymap_fields =
  List.map list_action_config_name
    [ Move_up; Move_down; Move_left; Move_right; Page_up;
      Page_down; Jump_top; Jump_bottom; Accept; Cancel ]

type list_keymap = {
  list_table : binding_table;
  list_chord_hints : C.chord_keymap;
}

let list_bindings_for keymap action =
  table_get keymap.list_table (list_action_config_name action)

let bindings_is_pressed bindings event =
  List.exists (fun b -> C.is_press b event) bindings

let list_action_for keymap event =
  List.find_opt
    (fun action ->
      bindings_is_pressed (list_bindings_for keymap action) event)
    [ Move_up; Move_down; Move_left; Move_right; Page_up;
      Page_down; Jump_top; Jump_bottom; Accept; Cancel ]

(* Resolve only vertical navigation, preserving its
   historical priority. *)
let list_vertical_action_for keymap event =
  List.find_opt
    (fun action ->
      bindings_is_pressed (list_bindings_for keymap action) event)
    [ Move_up; Move_down; Page_up; Page_down; Jump_top;
      Jump_bottom ]

let list_has_chord_prefix keymap event =
  List.exists
    (fun b ->
      K.context_overlaps b.C.chord_action.K.context K.List
      && C.is_press b.C.chord.C.prefix event)
    keymap.list_chord_hints.C.bindings

(* ---- AgentsKeymap ---- *)
let agents_keymap_fields =
  [ "next_group"; "previous_group"; "resume"; "search";
    "new_task"; "new_worktree"; "fork"; "rename"; "stop";
    "archive"; "delete"; "hide"; "toggle_pin";
    "toggle_grouping" ]

type agents_keymap = {
  agents_table : binding_table;
  agents_chord_hints : C.chord_keymap;
}

(* ---- ApprovalKeymap ---- *)
let approval_keymap_fields =
  [ "open_fullscreen"; "open_thread"; "approve";
    "approve_for_session"; "approve_for_prefix"; "deny";
    "decline"; "cancel" ]

type approval_keymap = {
  approval_table : binding_table;
  approval_chord_hints : C.chord_keymap;
}

(* ---- primary binding / user bindings ---- *)

(* user_bindings drops a trailing internal dispatch token. *)
let user_bindings bindings =
  match List.rev bindings with
  | last :: rest when C.is_dispatch_token last -> List.rev rest
  | _ -> bindings

let primary_binding bindings =
  match user_bindings bindings with
  | first :: _ -> Some first
  | [] -> None

(* Hint lookup shared by the per-context primary_hint
   methods: resolve the action id in the context, then ask
   the chord keymap. *)
let context_primary_hint chord_hints ~parse_keybinding context
    action bindings =
  match
    K.keymap_action_id
      ~context_name:(K.config_name context) ~action
  with
  | None -> None
  | Some action_id ->
      C.primary_hint chord_hints ~parse_keybinding
        ~primary_binding action_id bindings

let chat_voice_mute_hint keymap ~parse_keybinding =
  match
    K.keymap_action_id ~context_name:"chat"
      ~action:"toggle_voice_mute"
  with
  | None -> None
  | Some action ->
      C.primary_hint keymap.chat_chord_hints ~parse_keybinding
        ~primary_binding action
        (table_get keymap.chat_table "toggle_voice_mute")

let pager_primary_hint keymap ~parse_keybinding action bindings =
  context_primary_hint keymap.pager_chord_hints ~parse_keybinding
    K.Pager action bindings

let list_primary_hint keymap ~parse_keybinding action =
  context_primary_hint keymap.list_chord_hints ~parse_keybinding
    K.List (list_action_config_name action)
    (list_bindings_for keymap action)

let agents_primary_hint keymap ~parse_keybinding action bindings =
  context_primary_hint keymap.agents_chord_hints ~parse_keybinding
    K.Agents action bindings

let approval_primary_hint keymap ~parse_keybinding action
    bindings =
  context_primary_hint keymap.approval_chord_hints
    ~parse_keybinding K.Approval action bindings

let approval_hint_for_bindings keymap ~parse_keybinding bindings =
  let configured =
    List.map
      (fun field -> (field, table_get keymap.approval_table field))
      approval_keymap_fields
  in
  match
    List.find_map
      (fun (action, action_bindings) ->
        if bindings <> []
           && List.for_all
                (fun b -> List.mem b action_bindings)
                bindings
        then
          approval_primary_hint keymap ~parse_keybinding action
            action_bindings
        else None)
      configured
  with
  | Some hint -> Some hint
  | None -> (
      match primary_binding bindings with
      | Some b -> Some (C.Hint_single b)
      | None -> None)

(* ---- RuntimeKeymap ---- *)

type runtime_keymap = {
  app : app_keymap;
  chat : chat_keymap;
  composer : composer_keymap;
  editor : editor_keymap;
  vim_normal : vim_normal_keymap;
  vim_operator : vim_operator_keymap;
  vim_text_object : vim_text_object_keymap;
  pager : pager_keymap;
  list : list_keymap;
  agents : agents_keymap;
  approval : approval_keymap;
  chords : C.chord_keymap;
}

let runtime_table_for_context keymap = function
  | K.Global -> keymap.app
  | K.Chat | K.Voice -> keymap.chat.chat_table
  | K.Composer -> keymap.composer
  | K.Editor -> keymap.editor
  | K.VimNormal -> keymap.vim_normal
  | K.VimOperator -> keymap.vim_operator
  | K.VimSearch -> []
  | K.VimTextObject -> keymap.vim_text_object
  | K.Pager -> keymap.pager.pager_table
  | K.List -> keymap.list.list_table
  | K.Agents -> keymap.agents.agents_table
  | K.Approval -> keymap.approval.approval_table

let runtime_action_bindings keymap =
  List.map
    (fun (id : K.action_id) ->
      { C.binding_id = id;
        bindings =
          table_get
            (runtime_table_for_context keymap id.K.context)
            id.K.action })
    K.keymap_action_ids

let has_single_binding keymap event contexts =
  List.exists
    (fun rb ->
      C.contains_action contexts rb.C.binding_id
      && bindings_is_pressed rb.C.bindings event)
    (runtime_action_bindings keymap)

let has_binding_or_prefix keymap event contexts =
  has_single_binding keymap event contexts
  || List.exists
       (fun b ->
         C.contains_action contexts b.C.chord_action
         && C.chord_stroke_matches b.C.chord.C.prefix event)
       keymap.chords.C.bindings

let allows_image_paste keymap event contexts =
  if event.C.event_modifiers land C.modifier_control <> 0 then
    true
  else
    let contexts =
      C.with_context (C.with_context contexts K.Global) K.Chat
    in
    not (has_binding_or_prefix keymap event contexts)

type chord_match =
  | Match_pending
  | Match_completed
  | Match_cancelled
  | Match_ignored
  | Match_pass_through

(* resolve_layout: base-layout fallback unless the original
   event is bound (single or chord) in the active contexts.
   Hooks: [base_layout_shortcut], [advance_matcher]. *)
let resolve_layout keymap ~base_layout_shortcut ~advance_matcher
    event contexts_of =
  match base_layout_shortcut event with
  | None -> event
  | Some fallback ->
      let contexts = contexts_of () in
      if C.captures_raw_keys contexts then event
      else if
        (* List and approval surfaces reserve Ctrl+C for
           cancellation even when the active layout character
           is configured as an approval shortcut. *)
        (C.context_set_contains contexts K.Approval
         || C.context_set_contains contexts K.List)
        && fallback.C.event_code = C.Char 'c'
      then fallback
      else
        (* Use the press identity for matching even when the
           terminal reports a repeat or release.  The
           dispatched event keeps its original kind. *)
        let press = { event with C.event_kind = `Press } in
        if has_single_binding keymap press contexts then event
        else
          match advance_matcher press keymap.chords contexts with
          | Match_pending | Match_completed | Match_cancelled ->
              event
          | Match_ignored | Match_pass_through -> fallback

(* defaults: OnceLock-cached default runtime keymap. *)
let defaults_cache : runtime_keymap option ref = ref None

let defaults ~build_defaults =
  match !defaults_cache with
  | Some keymap -> keymap
  | None ->
      let keymap = build_defaults () in
      defaults_cache := Some keymap;
      keymap

let default_list ~build_defaults =
  (defaults ~build_defaults).list

(* from_config / for_session: default config short-circuits
   to the cached defaults; workspace sessions always
   resolve.  [is_default_config] and [resolve] are hooks. *)
let from_config ~is_default_config ~build_defaults ~resolve
    config =
  if is_default_config config then
    Ok (defaults ~build_defaults)
  else resolve config false

let for_session ~is_default_config ~build_defaults ~resolve config
    workspace =
  if workspace then resolve config workspace
  else
    from_config ~is_default_config ~build_defaults ~resolve config

let agents_binding_matches keymap key =
  List.exists
    (fun (id : K.action_id) ->
      id.K.context = K.Agents
      && bindings_is_pressed
           (table_get keymap.agents.agents_table id.K.action)
           key)
    K.keymap_action_ids

let runtime_primary_hint keymap ~parse_keybinding context action =
  match
    K.keymap_action_id
      ~context_name:(K.config_name context) ~action
  with
  | None -> None
  | Some action_id ->
      let bindings =
        table_get (runtime_table_for_context keymap context) action
      in
      C.primary_hint keymap.chords ~parse_keybinding
        ~primary_binding action_id bindings

(* action_strokes: single bindings plus both strokes of
   every chord for the action. *)
let action_strokes keymap (action : C.runtime_action_binding) =
  action.C.bindings
  @ List.concat_map
      (fun b ->
        if b.C.chord_action = action.C.binding_id then
          [ b.C.chord.C.prefix; b.C.chord.C.completion ]
        else [])
      keymap.chords.C.bindings

(* Consent actions (list accept, composer submit/queue,
   chat permission-mode switch, approval approve actions) must
   stay ASCII: a non-ASCII stroke can alias a denial or
   cancellation key on another layout, including plain
   UTF-8 input without physical-key metadata.  Resolved
   strokes are validated, so chord completions and every
   expanded leader prefix obey the same rule; composer
   submit/queue also accept MCP elicitation text forms.
   Non-ASCII is a Char byte >= 128 in this surface's
   binding representation.  Returns the upstream error
   wording for the first offending action. *)
let validate_consent_bindings keymap =
  let is_consent (id : K.action_id) =
    match (id.K.context, id.K.action) with
    | K.List, "accept" -> true
    | K.Composer, ("submit" | "queue") -> true
    | K.Chat, ("next_permission_mode" | "previous_permission_mode") ->
        true
    | K.Approval,
      ("approve" | "approve_for_session" | "approve_for_prefix") ->
        true
    | _ -> false
  in
  let non_ascii_stroke (binding : key_binding) =
    match binding.C.code with
    | C.Char ch -> Char.code ch >= 128
    | _ -> false
  in
  match
    List.find_opt
      (fun action ->
        is_consent action.C.binding_id
        && List.exists non_ascii_stroke
             (action_strokes keymap action))
      (runtime_action_bindings keymap)
  with
  | None -> Ok ()
  | Some action ->
      Error
        (Printf.sprintf
           "Invalid `%s`: non-ASCII bindings can alias denial or \
            cancellation keys on another keyboard layout. Choose \
            an ASCII key for consent actions."
           (K.config_path action.C.binding_id))

let transcript_backtrack_reserved_bindings =
  [ ("fixed.transcript_edit_previous", C.plain C.Esc);
    ("fixed.transcript_edit_previous",
     C.plain (C.Other_key "left"));
    ("fixed.transcript_edit_next", C.plain (C.Other_key "right"));
    ("fixed.transcript_confirm_edit", C.plain C.Enter) ]

(* ---- binding-spec resolution helpers ---- *)

(* parse_bindings: chord specs (containing a space) are
   skipped here; duplicates by normalized parts dropped. *)
let parse_bindings ~parse_keybinding specs path =
  let rec go parsed = function
    | [] -> Ok (List.rev parsed)
    | raw :: rest ->
        if String.contains raw ' ' then go parsed rest
        else
          match parse_keybinding raw with
          | None ->
              Error
                (Printf.sprintf
                   "Invalid `%s` = `%s`. Use values like \
                    `ctrl-a`, `shift-enter`, or `page-down`. See \
                    the Codex keymap documentation for supported \
                    actions and examples."
                   path raw)
          | Some binding ->
              if
                List.exists
                  (fun previous ->
                    C.normalized_parts previous
                    = C.normalized_parts binding)
                  parsed
              then go parsed rest
              else go (binding :: parsed) rest
  in
  go [] specs

let resolve_bindings ~parse_keybinding configured fallback path =
  match configured with
  | None -> Ok fallback
  | Some specs -> parse_bindings ~parse_keybinding specs path

let resolve_bindings_with_global_fallback ~parse_keybinding
    configured global fallback path =
  match configured with
  | Some specs -> parse_bindings ~parse_keybinding specs path
  | None -> (
      match global with
      | Some specs -> parse_bindings ~parse_keybinding specs path
      | None -> Ok fallback)

let configured_bindings_to_preserve pairs =
  List.fold_left
    (fun acc (configured, resolved) ->
      match configured with
      | None -> acc
      | Some _ ->
          List.fold_left
            (fun acc binding ->
              if List.mem binding acc then acc
              else acc @ [ binding ])
            acc resolved)
    [] pairs

let resolve_new_default_bindings ~parse_keybinding configured
    fallback preserve path =
  match configured with
  | Some specs -> parse_bindings ~parse_keybinding specs path
  | None ->
      Ok
        (List.filter
           (fun binding -> not (List.mem binding preserve))
           fallback)

(* Config-value alias scan: a serialized context value tree
   contains a binding when any string leaf parses to it. *)
type config_value =
  | Config_string of string
  | Config_array of config_value list
  | Config_object of (string * config_value) list
  | Config_bool of bool
  | Config_number of float
  | Config_null

let rec keymap_value_contains_binding ~parse_keybinding value
    binding =
  match value with
  | Config_string s -> (
      match parse_keybinding s with
      | Some configured ->
          C.normalized_parts configured
          = C.normalized_parts binding
      | None -> false)
  | Config_array values ->
      List.exists
        (fun v ->
          keymap_value_contains_binding ~parse_keybinding v
            binding)
        values
  | Config_object values ->
      List.exists
        (fun (_, v) ->
          keymap_value_contains_binding ~parse_keybinding v
            binding)
        values
  | Config_bool _ | Config_number _ | Config_null -> false

let configured_context_binding_is_used ~parse_keybinding
    ~serialize context binding =
  match serialize context with
  | None -> false
  | Some value ->
      keymap_value_contains_binding ~parse_keybinding value binding

let configured_context_alias_is_used ~parse_keybinding ~serialize
    context alias =
  match parse_keybinding alias with
  | None -> false
  | Some binding ->
      configured_context_binding_is_used ~parse_keybinding
        ~serialize context binding

(* configured_main_surface_alias_is_used: global submit/queue/
   toggle_shortcuts fallbacks are cleared when the composer
   entry is set, then every main-surface context is scanned.
   Contexts are serialized values; [composer_*_is_some]
   reports the composer overrides. *)
let configured_main_surface_alias_is_used ~parse_keybinding ~global
    ~chat ~composer ~editor ~vim_normal ~vim_operator
    ~vim_text_object ~composer_submit_is_some
    ~composer_queue_is_some ~composer_toggle_shortcuts_is_some
    ~clear_global_field alias =
  let global = ref global in
  if composer_submit_is_some then
    global := clear_global_field !global "submit";
  if composer_queue_is_some then
    global := clear_global_field !global "queue";
  if composer_toggle_shortcuts_is_some then
    global := clear_global_field !global "toggle_shortcuts";
  (* Reasoning shortcuts run before composer/editor key
     handling, so fallback aliases must yield to any explicit
     binding on the same main-surface input path. *)
  let serialize value = Some value in
  List.exists
    (fun context ->
      configured_context_alias_is_used ~parse_keybinding ~serialize
        context alias)
    [ !global; chat; composer; editor; vim_normal; vim_operator;
      vim_text_object ]
