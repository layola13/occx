(* Bounded, context-aware two-stroke shortcuts: context-set
   flags and gating, chord construction from config, hints,
   pending-chord visibility, dispatch tokens and reserved
   stroke validation.
   Upstream: keymap/chords.rs non-test body (67 residual
   declarations) at 52baeae.  Key bindings are explicit
   code+modifier records; config lookup, keybinding parsing,
   leader resolution, runtime action bindings and reserved
   binding tables are host hooks/records, while flag values,
   guard order, wording and caps follow upstream.
   ococ overlap: tui_input key decoding shape; contexts and
   chord policy are codex. *)

module K = Codex_keymap_chords_leader

type context = K.context
type action_id = K.action_id

(* Modifier bits, crossterm order. *)
let modifier_shift = 1
let modifier_control = 2
let modifier_alt = 4
let modifier_super = 8
let modifier_hyper = 16
let modifier_meta = 32
let modifiers_none = 0

type key_code =
  | Char of char
  | F of int
  | Esc
  | Backspace
  | Tab
  | Back_tab
  | Enter
  | Other_key of string

type key_binding = { code : key_code; modifiers : int }
type key_event = { event_code : key_code; event_modifiers : int;
                   event_kind : [ `Press | `Repeat | `Release ] }

let binding code modifiers = { code; modifiers }
let plain code = binding code modifiers_none
let ctrl code = binding code modifier_control
let parts b = (b.code, b.modifiers)

(* key_hint normalized_parts: ctrl-5 reports as ctrl-]. *)
let normalized_parts b =
  match parts b with
  | Char '5', m when m = modifier_control ->
      (Char ']', modifier_control)
  | p -> p

let is_press b event =
  event.event_kind <> `Release
  && normalized_parts b
     = normalized_parts
         { code = event.event_code;
           modifiers = event.event_modifiers }

let chord_reveal_delay_ms = 350
let key_chord_timeout_ms = 1000

(* FIRST_DISPATCH_FUNCTION_KEY = MAX_FUNCTION_KEY (24) + 1;
   LAST_DISPATCH_FUNCTION_KEY = u8::MAX. *)
let max_function_key = 24
let first_dispatch_function_key = max_function_key + 1
let last_dispatch_function_key = 255
let max_leader_chord_bindings = 1024

let list_reserved_bindings =
  [ ("cancel", ctrl (Char 'c'));
    ("resume_picker.toggle_transcript", ctrl (Char 't'));
    ("resume_picker.toggle_expansion", ctrl (Char 'e'));
    ("resume_picker.toggle_density", ctrl (Char 'o')) ]

(* ---- KeymapContextSet ---- *)

type keymap_context_set = int

let activity_focus = 1 lsl 13
let transcript_browsing = 1 lsl 14
let transcript_close = 1 lsl 15
let warnings_focus = 1 lsl 16
let voice_toggle = 1 lsl 17
let raw_key_capture_flag = 1 lsl 18
let voice_toggle_blocked = 1 lsl 19
let transcript_actions = 1 lsl 20
let backend_cycling = 1 lsl 21
let side_pane = 1 lsl 22
let main_composer_focus = 1 lsl 23
let pane_direction = 1 lsl 24
let open_pane = 1 lsl 25
let focused_side_pane = 1 lsl 26
let sidebar_chooser = 1 lsl 27
let sidebar_resize = 1 lsl 28
let focused_sidebar = 1 lsl 29
let transcript_select = 1 lsl 30
let composer_edit_only_flag = 1 lsl 31
let cloud_environment_selection = 1 lsl 32
let composer_submit = 1 lsl 33
let chat_scroll = 1 lsl 34

let context_set_empty = 0
let context_set_of ctx = K.context_bit ctx
let context_set_contains set ctx = set land K.context_bit ctx <> 0
let with_context set ctx = set lor K.context_bit ctx

let with_composer_submit set = set lor composer_submit
let composer_edit_only () = composer_edit_only_flag
let without_composer_edits set = set lor composer_edit_only_flag
let with_backend_cycling set = set lor backend_cycling

let with_cloud_environment_selection set =
  set lor cloud_environment_selection

let with_transcript_close set =
  set lor K.context_bit K.Pager lor transcript_close

let with_chat_scroll set = set lor chat_scroll
let allows_chat_scroll set = set land chat_scroll <> 0
let with_transcript_select set = set lor transcript_select
let is_warnings set = set land warnings_focus <> 0
let raw_key_capture () = raw_key_capture_flag
let captures_raw_keys set = set land raw_key_capture_flag <> 0
let with_pane_directions set = set lor pane_direction
let with_main_composer_focus set = set lor main_composer_focus

let with_command_center_navigation set =
  with_main_composer_focus (with_pane_directions set)

let with_open_pane set = set lor open_pane
let with_sidebar_resize set = set lor sidebar_resize
let with_focused_side_pane set = set lor focused_side_pane
let with_focused_sidebar set = set lor focused_sidebar
let with_sidebar_chooser set = set lor sidebar_chooser
let with_side_pane set = set lor side_pane

(* ---- chord bindings ---- *)

type key_chord = { prefix : key_binding; completion : key_binding }

type runtime_chord_binding = {
  chord_action : action_id;
  chord : key_chord;
  spec : string;
}

let is_leader binding =
  let n = String.length binding.spec in
  n >= 7 && String.sub binding.spec 0 7 = "leader "

let normalize_chord_binding b =
  let code, modifiers = normalized_parts b in
  let b = binding code modifiers in
  if parts b = parts (ctrl (Char '7')) then ctrl (Char '/')
  else b

let chord_stroke_matches b event =
  let ctrl_slash = ctrl (Char '/') in
  let ctrl_seven = ctrl (Char '7') in
  is_press b event
  || (parts b = parts ctrl_slash && is_press ctrl_seven event)
  || (parts b = parts ctrl_seven && is_press ctrl_slash event)

(* contains_action: full gating table. *)
let contains_action set (action : action_id) =
  let has flag = set land flag <> 0 in
  if has composer_submit && action.K.context = K.Composer
     && action.K.action = "submit"
  then true
  else if has composer_edit_only_flag
          && action.K.context = K.Composer
  then
    let edit =
      action.K.action = "undo" || action.K.action = "redo"
    in
    edit <> context_set_contains set K.Composer
  else if action.K.context = K.Composer
          && (action.K.action = "undo"
              || action.K.action = "redo")
  then
    context_set_contains set K.Composer
    && context_set_contains set K.Editor
  else if action.K.context = K.Pager
          && action.K.action = "mark_markdown"
  then has transcript_select
  else if action.K.context = K.Global
          && action.K.action = "open_agents"
          && has main_composer_focus
  then true
  else if action.K.context = K.Global
          && action.K.action = "change_host"
  then has backend_cycling
  else if action.K.context = K.Global
          && action.K.action = "choose_cloud_environment"
  then has cloud_environment_selection
  else if K.is_side_pane action then
    let required =
      match action.K.action with
      | "focus_pane_left" | "focus_pane_right" -> pane_direction
      | "move_divider_left" | "move_divider_right" ->
          focused_side_pane
      | "toggle_pane_zoom" -> open_pane
      | "close_sidebar_tab" -> side_pane lor focused_sidebar
      | "sidebar_up" | "sidebar_down" -> focused_sidebar
      | "equalize_pane_widths" | "minimize_pane_width"
      | "maximize_pane_width" | "resize_panes" ->
          sidebar_resize
      | "focus_main_composer" | "hide_all_sidebars" ->
          main_composer_focus
      | "focus_sidebar_content" | "focus_sidebar_tabs" ->
          side_pane lor sidebar_chooser
      | _ -> side_pane
    in
    set land required <> 0
  else if K.is_chat_scroll action then allows_chat_scroll set
  else if K.is_main_chat_only action then
    context_set_contains set K.Chat
    && context_set_contains set K.Global
    && not (context_set_contains set K.List)
  else if action.K.context = K.Chat
          && action.K.action = "toggle_voice"
  then
    not (has voice_toggle_blocked)
    && (has voice_toggle || context_set_contains set K.Chat)
  else
    context_set_contains set action.K.context
    && (not (has activity_focus)
        || action.K.context <> K.Global
        || List.mem action.K.action
             [ "focus_activity"; "find_transcript";
               "select_transcript" ])
    && (not (has transcript_close)
        || action.K.context <> K.Pager
        || action.K.action = "close_transcript")
    && (not (has transcript_browsing)
        || action.K.context <> K.Global
        || List.mem action.K.action
             [ "open_transcript"; "select_transcript" ])
    && (not (has transcript_actions)
        || action.K.context <> K.Global
        || List.mem action.K.action
             [ "find_transcript"; "select_transcript" ])
    && ((not (is_warnings set))
        || action.K.context <> K.List
        || action.K.action <> "accept")
    && ((not (is_warnings set))
        || action.K.context <> K.Global
        || List.mem action.K.action [ "open_warnings"; "copy" ])

(* with_voice_toggle: blocked when raw capture is active or
   any voice prefix conflicts with another contained action. *)
type runtime_action_binding = {
  binding_id : action_id;
  bindings : key_binding list;
}

let with_voice_toggle set ~toggle_voice_bindings ~chord_bindings
    ~runtime_bindings =
  let voice = { K.context = K.Chat; action = "toggle_voice" } in
  let prefixes =
    List.map (fun key -> (key, None)) toggle_voice_bindings
    @ List.filter_map
        (fun b ->
          if b.chord_action = voice then
            Some (b.chord.prefix, Some b.chord.completion)
          else None)
        chord_bindings
  in
  (* Only the native chat path combines Chat and Global;
     dialogs can include Chat alone. *)
  let native_chat =
    context_set_contains set K.Chat
    && context_set_contains set K.Global
  in
  let conflicts =
    List.exists
      (fun (prefix, completion) ->
        ((not native_chat)
         && (match prefix.code with F _ -> false | _ -> true))
        || List.exists
             (fun rb ->
               rb.binding_id <> voice
               && contains_action set rb.binding_id
               && List.exists
                    (fun key ->
                      normalize_chord_binding key
                      = normalize_chord_binding prefix)
                    rb.bindings)
             runtime_bindings
        || List.exists
             (fun b ->
               b.chord_action <> voice
               && contains_action set b.chord_action
               && b.chord.prefix = normalize_chord_binding prefix
               && (match completion with
                   | None -> true
                   | Some key -> key = b.chord.completion))
             chord_bindings)
      prefixes
  in
  if captures_raw_keys set || conflicts then
    set lor voice_toggle_blocked
  else set lor voice_toggle

(* conflicts_with_workspace_shortcut: hide_all_sidebars may
   not reuse copy/quit strokes.  is_copy_key is a host hook. *)
let conflicts_with_workspace_shortcut ~is_copy_key b =
  let reserved key =
    let code, mods = parts key in
    is_copy_key key
    || (mods land modifier_control <> 0
        && (match code with
            | Char ('c' | 'C' | 'd' | 'D') -> true
            | _ -> false))
    (* Only Ctrl alone can fall back to the base-layout quit
       keys. *)
    || (mods = modifier_control
        && (match code with
            | Char ch -> Char.code ch >= 128
            | _ -> false))
  in
  b.chord_action = K.hide_all_sidebars
  && (reserved b.chord.prefix || reserved b.chord.completion)

(* ---- construction from config ---- *)

type chord_keymap = {
  mutable leader : key_binding list;
  mutable bindings : runtime_chord_binding list;
  mutable configured_specs : (action_id * string list) list;
}

let chord_keymap_default () =
  { leader = []; bindings = []; configured_specs = [] }

let configured_specs keymap action =
  List.find_map
    (fun (configured_action, specs) ->
      if configured_action = action then Some specs else None)
    keymap.configured_specs

(* effective_configured_binding: composer submit/queue/
   toggle_shortcuts fall back to the global entries. *)
let effective_configured_binding ~configured ~global_submit
    ~global_queue ~global_toggle_shortcuts action =
  match configured action with
  | Some specs -> Some specs
  | None ->
      if action.K.context <> K.Composer then None
      else
        match action.K.action with
        | "submit" -> global_submit
        | "queue" -> global_queue
        | "toggle_shortcuts" -> global_toggle_shortcuts
        | _ -> None

let strip_prefix prefix s =
  let n = String.length prefix in
  if String.length s >= n && String.sub s 0 n = prefix then
    Some (String.sub s n (String.length s - n))
  else None

let split_once_space s =
  match String.index_opt s ' ' with
  | None -> None
  | Some i ->
      Some
        ( String.sub s 0 i,
          String.sub s (i + 1) (String.length s - i - 1) )

(* from_config.  Hooks: [configured] returns the effective
   spec list for an action, [parse_keybinding] parses one
   stroke, [resolve_leader] fills keymap.leader (leader.rs)
   or errors. *)
let from_config ~configured ~parse_keybinding ~resolve_leader =
  let keymap = chord_keymap_default () in
  let leader_bindings = ref [] in
  let error = ref None in
  let fail msg = if !error = None then error := Some msg in
  List.iter
    (fun action ->
      if !error = None then
        match configured action with
        | None -> ()
        | Some specs ->
            let configured_specs = ref [] in
            List.iter
              (fun raw ->
                if !error = None
                   && not (List.mem raw !configured_specs)
                then begin
                  (match strip_prefix "leader " raw with
                   | Some completion -> (
                       match parse_keybinding completion with
                       | Some parsed ->
                           leader_bindings :=
                             ( action,
                               normalize_chord_binding parsed,
                               raw )
                             :: !leader_bindings
                       | None ->
                           fail
                             (Printf.sprintf
                                "Invalid `%s` = `%s`. Use \
                                 `leader` followed by one key, \
                                 such as `leader c`."
                                (K.config_path action) raw))
                   | None -> (
                       match split_once_space raw with
                       | Some (prefix, completion) -> (
                           match
                             ( parse_keybinding prefix,
                               parse_keybinding completion )
                           with
                           | Some p, Some c ->
                               keymap.bindings <-
                                 keymap.bindings
                                 @ [ { chord_action = action;
                                       chord =
                                         { prefix =
                                             normalize_chord_binding
                                               p;
                                           completion =
                                             normalize_chord_binding
                                               c };
                                       spec = raw } ]
                           | _ ->
                               fail
                                 (Printf.sprintf
                                    "Invalid `%s` = `%s`. Use a \
                                     single key such as \
                                     `ctrl-a` or a two-stroke \
                                     chord such as `ctrl-x \
                                     ctrl-t`."
                                    (K.config_path action) raw))
                       | None ->
                           if action = K.hide_all_sidebars then
                             fail
                               (Printf.sprintf
                                  "Invalid `%s` = `%s`. Use a \
                                   key chord such as `leader \
                                   o`."
                                  (K.config_path action) raw)));
                  configured_specs := !configured_specs @ [ raw ]
                end)
              specs;
            keymap.configured_specs <-
              keymap.configured_specs
              @ [ (action, !configured_specs) ])
    K.keymap_action_ids;
  (match !error with
   | Some _ -> ()
   | None ->
       (* Default g g jump-top chords for Vim, unless the
          action or an overlapping g binding is configured. *)
       let g = plain (Char 'g') in
       let jump_top = { prefix = g; completion = g } in
       List.iter
         (fun action ->
           let wanted =
             (action.K.context = K.VimNormal
              && action.K.action = "jump_top")
             || (action.K.context = K.VimOperator
                 && action.K.action = "motion_jump_top")
           in
           if wanted then begin
             let blocked =
               configured action <> None
               || List.exists
                    (fun b ->
                      K.context_overlaps action.K.context
                        b.chord_action.K.context
                      && b.chord = jump_top)
                    keymap.bindings
               || List.exists
                    (fun other ->
                      K.context_overlaps action.K.context
                        other.K.context
                      &&
                      match configured other with
                      | None -> false
                      | Some specs ->
                          List.exists
                            (fun spec ->
                              match parse_keybinding spec with
                              | Some parsed ->
                                  parts parsed = parts g
                              | None -> false)
                            specs)
                    K.keymap_action_ids
             in
             if not blocked then
               keymap.bindings <-
                 keymap.bindings
                 @ [ { chord_action = action; chord = jump_top;
                       spec = "g g" } ]
           end)
         K.keymap_action_ids;
       (match resolve_leader keymap with
        | Error msg -> fail msg
        | Ok () ->
            let explicit_count =
              List.length !leader_bindings
              * List.length keymap.leader
            in
            if explicit_count > max_leader_chord_bindings then
              fail
                (Printf.sprintf
                   "Too many leader shortcut combinations \
                    (maximum %d). Reduce \
                    `tui.keymap.global.leader` alternatives or \
                    `leader ...` bindings."
                   max_leader_chord_bindings)
            else
              List.iter
                (fun (action, completion, spec) ->
                  List.iter
                    (fun prefix ->
                      let chord = { prefix; completion } in
                      match
                        List.find_opt
                          (fun b ->
                            b.chord_action = action
                            && b.chord = chord)
                          keymap.bindings
                      with
                      | Some _ ->
                          keymap.bindings <-
                            List.map
                              (fun b ->
                                if b.chord_action = action
                                   && b.chord = chord
                                then { b with spec }
                                else b)
                              keymap.bindings
                      | None ->
                          keymap.bindings <-
                            keymap.bindings
                            @ [ { chord_action = action; chord;
                                  spec } ])
                    keymap.leader)
                (List.rev !leader_bindings)));
  match !error with
  | Some msg -> Error msg
  | None -> Ok keymap

(* primary_hint: configured spec first, then the primary
   single binding, then the first chord for the action. *)
type shortcut_hint =
  | Hint_single of key_binding
  | Hint_chord of key_binding * key_binding

let primary_hint keymap ~parse_keybinding ~primary_binding action
    bindings =
  let from_specs =
    match configured_specs keymap action with
    | None -> None
    | Some specs ->
        List.find_map
          (fun spec ->
            match split_once_space spec with
            | Some (prefix, completion) -> (
                let prefix_binding =
                  if prefix = "leader" then
                    match keymap.leader with
                    | first :: _ -> Some first
                    | [] -> None
                  else parse_keybinding prefix
                in
                match
                  (prefix_binding, parse_keybinding completion)
                with
                | Some p, Some c -> Some (Hint_chord (p, c))
                | _ -> None)
            | None -> (
                match parse_keybinding spec with
                | Some configured
                  when List.exists
                         (fun b ->
                           normalized_parts b
                           = normalized_parts configured)
                         bindings ->
                    Some (Hint_single configured)
                | _ -> None))
          specs
  in
  match from_specs with
  | Some hint -> Some hint
  | None -> (
      match primary_binding bindings with
      | Some b -> Some (Hint_single b)
      | None ->
          List.find_map
            (fun b ->
              if b.chord_action = action then
                Some (Hint_chord (b.chord.prefix, b.chord.completion))
              else None)
            keymap.bindings)

(* ---- pending chords ---- *)

type pending_chord = {
  started_at_ms : int;
  persistent : bool;
  pending_prefix : key_binding;
  contexts : keymap_context_set;
}

type chord_matcher = { mutable pending : pending_chord option }

let workspace_leader matcher =
  match matcher.pending with
  | Some p when p.persistent && p.contexts land pane_direction <> 0
    ->
      Some p
  | _ -> None

(* visible_pending: reveal after 350ms; non-persistent chords
   hide again at the 1s timeout.  [schedule_frame_in] is the
   frame-requester hook; returns scheduled delays. *)
let visible_pending matcher ~now_ms ~schedule_frame_in =
  match matcher.pending with
  | None -> None
  | Some pending ->
      let elapsed = now_ms - pending.started_at_ms in
      if elapsed < chord_reveal_delay_ms then begin
        schedule_frame_in (chord_reveal_delay_ms - elapsed);
        None
      end
      else if not pending.persistent then begin
        let remaining = key_chord_timeout_ms - elapsed in
        if remaining <= 0 then None
        else begin
          schedule_frame_in remaining;
          Some pending
        end
      end
      else Some pending

(* ---- dispatch tokens ---- *)

let dispatch_binding action =
  let rec index i = function
    | [] -> None
    | candidate :: rest ->
        if candidate = action then Some i else index (i + 1) rest
  in
  match index 0 K.keymap_action_ids with
  | None -> None
  | Some i ->
      let function_key = first_dispatch_function_key + i in
      if function_key > last_dispatch_function_key then None
      else Some (plain (F function_key))

let is_dispatch_token b =
  match b.code with
  | F n ->
      n >= first_dispatch_function_key
      && n <= last_dispatch_function_key
  | _ -> false

let is_dispatch_token_event event =
  match event.event_code with
  | F n ->
      n >= first_dispatch_function_key
      && n <= last_dispatch_function_key
  | _ -> false

(* install_dispatch_bindings: one internal token per chorded
   action, pushed through the host binding table. *)
let install_dispatch_bindings keymap ~push_binding_for_action =
  let actions =
    List.fold_left
      (fun acc b ->
        if List.mem b.chord_action acc then acc
        else acc @ [ b.chord_action ])
      [] keymap.bindings
  in
  let rec go = function
    | [] -> Ok ()
    | action :: rest -> (
        match dispatch_binding action with
        | None ->
            Error
              (Printf.sprintf
                 "Cannot dispatch `%s`: the keymap action \
                  inventory exceeds %d internal tokens."
                 (K.config_path action)
                 (last_dispatch_function_key
                  - first_dispatch_function_key + 1))
        | Some token ->
            if push_binding_for_action action token then go rest
            else
              Error
                (Printf.sprintf
                   "Cannot dispatch unknown keymap action `%s`."
                   (K.config_path action)))
  in
  go actions

(* ---- validation ---- *)

let is_altgr modifiers =
  modifiers land modifier_control <> 0
  && modifiers land modifier_alt <> 0

let is_plain_text_key_event event =
  match event.event_code with
  | Char _ ->
      event.event_modifiers land
        (modifier_control lor modifier_alt lor modifier_super)
      = 0
  | _ -> false

let validate_binding_shape b =
  let path = K.config_path b.chord_action in
  let prefix_key, prefix_modifiers = parts b.chord.prefix in
  let is_char =
    match prefix_key with Char _ -> true | _ -> false
  in
  if is_char && is_altgr prefix_modifiers
     && not (K.allows_plain_chord_prefix b.chord_action.K.context)
  then
    Error
      (Printf.sprintf
         "Invalid `%s` = `%s`: a ctrl-alt character prefix may \
          be AltGr text input on Windows. Choose a different \
          chord and retry."
         path b.spec)
  else if is_char
          && is_plain_text_key_event
               { event_code = prefix_key;
                 event_modifiers = prefix_modifiers;
                 event_kind = `Press }
          && not
               (K.allows_plain_chord_prefix
                  b.chord_action.K.context)
          && b.chord_action.K.context <> K.Agents
  then
    Error
      (Printf.sprintf
         "Invalid `%s` = `%s`: a chord prefix outside Vim or \
          the command center must use ctrl, alt, super, or a \
          non-character key so ordinary text input is not \
          intercepted."
         path b.spec)
  else Ok ()

let validate_reserved_strokes ~is_copy_key ~main_reserved
    ~transcript_backtrack_reserved b =
  let path = K.config_path b.chord_action in
  let ctx = b.chord_action.K.context in
  let prefix_parts = parts b.chord.prefix in
  let digit_prefix =
    match prefix_parts with
    | Char c, m -> m = modifiers_none && c >= '0' && c <= '9'
    | _ -> false
  in
  if (ctx = K.VimNormal || ctx = K.VimOperator
      || ctx = K.VimSearch
      || (ctx = K.VimTextObject
          && prefix_parts = (Char '0', modifiers_none)))
     && digit_prefix
  then
    Error
      (Printf.sprintf
         "Invalid `%s` = `%s`: plain digit prefixes 0-9 are \
          reserved for Vim counts. Choose a different chord \
          prefix."
         path b.spec)
  else if conflicts_with_workspace_shortcut ~is_copy_key b then
    Error
      (Printf.sprintf
         "Invalid `%s` = `%s`: this combination can copy a \
          selection or quit Codex. Choose a different chord or \
          leader."
         path b.spec)
  else if List.mem (Esc, modifiers_none)
            [ prefix_parts; parts b.chord.completion ]
  then
    Error
      (Printf.sprintf
         "Ambiguous `%s` = `%s`: plain `esc` is reserved for \
          cancelling a pending chord."
         path b.spec)
  else if ctx = K.Agents
          && prefix_parts = (Backspace, modifiers_none)
  then
    Error
      (Printf.sprintf
         "Invalid `%s` = `%s`: `backspace` is reserved for \
          editing task input."
         path b.spec)
  else if List.mem (parts (ctrl (Char 'z')))
            [ prefix_parts; parts b.chord.completion ]
  then
    (* cfg(unix): ctrl-z suspends the terminal. *)
    Error
      (Printf.sprintf
         "Ambiguous `%s` = `%s`: `ctrl-z` is reserved for \
          suspending the terminal on Unix. Choose a different \
          chord and retry."
         path b.spec)
  else
    let reserved =
      match ctx with
      | K.Pager -> transcript_backtrack_reserved
      | K.Global | K.Chat | K.Voice | K.Composer | K.Editor
      | K.VimNormal | K.VimOperator | K.VimSearch
      | K.VimTextObject ->
          main_reserved
      | K.List -> list_reserved_bindings
      | K.Agents | K.Approval -> (
          match list_reserved_bindings with
          | first :: _ -> [ first ]
          | [] -> [])
    in
    match
      List.find_opt
        (fun (_, reserved_binding) ->
          prefix_parts = parts reserved_binding
          || (parts b.chord.completion = parts reserved_binding
              && (ctx <> K.List
                  || parts reserved_binding
                     = parts (ctrl (Char 'c')))))
        reserved
    with
    | Some (reserved_action, _) ->
        Error
          (Printf.sprintf
             "Ambiguous `%s` = `%s`: the chord uses the key \
              reserved by `%s`. Choose a different chord and \
              retry."
             path b.spec reserved_action)
    | None -> Ok ()
