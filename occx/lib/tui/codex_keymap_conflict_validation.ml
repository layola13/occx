(* Keymap conflict semantics, round 5.
   Upstream: tui/src/keymap.rs validate_conflicts
   (pass order and special-case guards),
   validate_unique / validate_no_shadow_with_allowed_
   overlaps / validate_no_reserved, MAIN_RESERVED_
   BINDINGS, START_TRANSCRIPT_SELECTION;
   key_hint.rs normalized_parts (legacy Ctrl+5 =
   Ctrl+]), is_plain_text_key_event, is_altgr
   (Windows-only; false on Linux).
   ococ reuse: lib/tui_keybind.ml is the wiring
   structure; Codex_keymap carries defaults + spec
   parser, Codex_keymap_chords_leader chords/leader. New
   here because conflict *scopes* (which contexts are
   evaluated together, allowed overlaps, reserved
   fixed keys) are codex dispatch policy: the same
   key in different contexts is fine, shadowing
   inside one evaluated scope is a config error with
   verbatim wording. *)

(* Binding: key name ("Char(c)" spelled "c", named
   keys "Enter"/"Esc"/"Tab"/"BackTab"/"Left"/...),
   modifier set as sorted names. *)
type binding = { key : string; mods : string list }

let plain key = { key; mods = [] }
let ctrl key = { key; mods = [ "ctrl" ] }
let alt key = { key; mods = [ "alt" ] }
let shift key = { key; mods = [ "shift" ] }
let ctrl_alt key = { key; mods = [ "alt"; "ctrl" ] }

let has_mod b m = List.mem m b.mods

(* key_hint normalized_parts: legacy Ctrl+] reported
   as Ctrl+5; matching and conflicts normalize 5->].
   validate_no_reserved deliberately uses raw parts,
   unique/shadow use normalized. *)
let normalized_parts b =
  if b.key = "5" && b.mods = [ "ctrl" ] then ctrl "]" else b

let parts b = b

let is_char_key b = String.length b.key = 1

let is_non_ascii_char b =
  String.length b.key > 1
  && (let c = Char.code b.key.[0] in
      c >= 0x80)
  (* multi-byte UTF-8 char key; named keys are ASCII
     words, distinguished by caller spelling "Char(..)"
     when needed -- see consent check note *)

(* is_plain_text_key_event: Char, not ASCII control,
   no ctrl/alt/super (shift allowed). *)
let is_plain_text_key b =
  is_char_key b
  && Char.code b.key.[0] >= 0x20
  && Char.code b.key.[0] <> 0x7F
  && (not (has_mod b "ctrl"))
  && (not (has_mod b "alt"))
  && not (has_mod b "super")

(* is_altgr: ctrl+alt on Windows, always false
   elsewhere (Linux target here). *)
let is_altgr_linux _b = false
let is_altgr_windows b = has_mod b "alt" && has_mod b "ctrl"

let start_transcript_selection = ctrl " "

(* MAIN_RESERVED_BINDINGS, declaration order (the
   first matching reserved action is named). *)
let main_reserved_bindings =
  [ ("fixed.interrupt_or_quit", ctrl "c");
    ("fixed.quit", ctrl "d");
    ("fixed.paste_image", ctrl "v");
    ("fixed.paste_image", ctrl_alt "v");
    ("fixed.cycle_collaboration_mode", shift "Tab");
    ("fixed.backtrack", plain "Esc");
    ("fixed.previous_agent", alt "Left");
    ("fixed.next_agent", alt "Right");
    ("fixed.slash_command", plain "/");
    ("fixed.shell_command", plain "!");
    ("fixed.file_paths", plain "@");
    ("fixed.connector_mentions", plain "$") ]

(* validate_unique: duplicate normalized key inside
   one effective context map. The same action binding
   the same key twice also errors (previous = itself).
   Error names previous then current, in scan order. *)
let validate_unique ~context pairs =
  let seen = ref [] in
  let error = ref None in
  List.iter
    (fun (action, bindings) ->
      List.iter
        (fun b ->
          if !error = None then begin
            let key = normalized_parts b in
            match List.assoc_opt key !seen with
            | Some previous ->
                error :=
                  Some
                    (Printf.sprintf
                       "Ambiguous `tui.keymap.%s` bindings: `%s` and `%s` use the same key. Set unique keys in `~/.codex/config.toml` and retry. See the Codex keymap documentation for supported actions and examples."
                       context previous action)
            | None -> seen := (key, action) :: !seen
          end)
        bindings)
    pairs;
  match !error with Some e -> Error e | None -> Ok ()

(* validate_no_shadow_with_allowed_overlaps: primary
   bindings are inserted (later primary actions
   overwrite earlier ones for the same key -- the
   LAST primary action is named as the shadower);
   a shadowed binding colliding errors unless the
   exact (primary, shadowed, normalized key) triple
   is allow-listed. *)
let validate_no_shadow ~context ~primary ~shadowed ~allowed_overlaps =
  let seen = ref [] in
  List.iter
    (fun (action, bindings) ->
      List.iter
        (fun b ->
          let key = normalized_parts b in
          seen := (key, action) :: List.remove_assoc key !seen)
        bindings)
    primary;
  let error = ref None in
  List.iter
    (fun (action, bindings) ->
      List.iter
        (fun b ->
          if !error = None then begin
            let key = normalized_parts b in
            match List.assoc_opt key !seen with
            | None -> ()
            | Some previous ->
                let allowed =
                  List.exists
                    (fun (ap, as_, ab) ->
                      ap = previous && as_ = action
                      && normalized_parts ab = key)
                    allowed_overlaps
                in
                if not allowed then
                  error :=
                    Some
                      (Printf.sprintf
                         "Ambiguous `tui.keymap.%s` bindings: `%s` shadows `%s` with the same key. Set unique keys in `~/.codex/config.toml` and retry. See the Codex keymap documentation for supported actions and examples."
                         context previous action)
          end)
        bindings)
    shadowed;
  match !error with Some e -> Error e | None -> Ok ()

(* validate_no_reserved: raw parts (no Ctrl+5
   normalization); first reserved entry with equal
   parts is named; exact (action, reserved, key)
   triples may be allow-listed. *)
let validate_no_reserved ~context pairs ~reserved ~allowed_overlaps =
  let error = ref None in
  List.iter
    (fun (action, bindings) ->
      List.iter
        (fun b ->
          if !error = None then begin
            let key = parts b in
            match
              List.find_opt (fun (_, rb) -> parts rb = key) reserved
            with
            | None -> ()
            | Some (reserved_action, _) ->
                let allowed =
                  List.exists
                    (fun (aa, ar, ab) ->
                      aa = action && ar = reserved_action && parts ab = key)
                    allowed_overlaps
                in
                if not allowed then
                  error :=
                    Some
                      (Printf.sprintf
                         "Ambiguous `tui.keymap.%s` bindings: `%s` uses a key reserved by `%s`. Set a different key in `~/.codex/config.toml` and retry. See the Codex keymap documentation for supported actions and examples."
                         context action reserved_action)
          end)
        bindings)
    pairs;
  match !error with Some e -> Error e | None -> Ok ()

(* Approval-overlay uniqueness: list+approval pairs
   scanned together; sole allowance is list.cancel
   and approval.decline both on plain Esc (stable
   cancellation path). Note the allowance only
   fires in that order (cancel seen first). *)
let validate_approval_overlay pairs =
  let seen = ref [] in
  let error = ref None in
  List.iter
    (fun (action, bindings) ->
      List.iter
        (fun b ->
          if !error = None then begin
            let key = normalized_parts b in
            match List.assoc_opt key !seen with
            | Some previous ->
                if
                  previous = "list.cancel" && action = "approval.decline"
                  && key = plain "Esc"
                then ()
                else
                  error :=
                    Some
                      (Printf.sprintf
                         "Ambiguous approval overlay keymap bindings: `%s` and `%s` use the same key. Set unique keys in `~/.codex/config.toml` and retry. See the Codex keymap documentation for supported actions and examples."
                         previous action)
            | None -> seen := (key, action) :: !seen
          end)
        bindings)
    pairs;
  match !error with Some e -> Error e | None -> Ok ()

(* --- validate_conflicts special guards, in order --- *)

(* 1. VimNormal/VimOperator/VimSearch: plain digits
   1-9 reserved for counts (0 is not). *)
let vim_digit_guard ~path bindings =
  if
    List.exists
      (fun b ->
        b.mods = [] && String.length b.key = 1 && b.key.[0] >= '1'
        && b.key.[0] <= '9')
      bindings
  then
    Error
      (Printf.sprintf
         "Invalid `%s`: plain digits 1-9 are reserved for Vim counts. Choose a different binding."
         path)
  else Ok ()

(* 2. Consent actions must be ASCII: list.accept,
   composer.submit/queue, chat permission-mode pair,
   approval approve trio. Checked over resolved
   strokes (direct bindings + chord prefix/completion
   strokes), so a non-ASCII chord stroke also fails.
   Char keys here are spelled as the literal char;
   named keys never trigger. *)
let consent_actions =
  [ ("list", "accept"); ("composer", "submit"); ("composer", "queue");
    ("chat", "next_permission_mode"); ("chat", "previous_permission_mode");
    ("approval", "approve"); ("approval", "approve_for_session");
    ("approval", "approve_for_prefix") ]

let consent_ascii_guard ~path strokes =
  if List.exists is_non_ascii_char strokes then
    Error
      (Printf.sprintf
         "Invalid `%s`: non-ASCII bindings can alias denial or cancellation keys on another keyboard layout. Choose an ASCII key for consent actions."
         path)
  else Ok ()

(* 3. Chat scroll actions may not take Ctrl+Space
   (transcript selection), over resolved strokes. *)
let chat_scroll_guard ~path strokes =
  if List.exists (fun b -> parts b = start_transcript_selection) strokes then
    Error
      (Printf.sprintf "%s: %s is reserved for transcript selection" path
         "ctrl-space")
  else Ok ()

(* 4. Printable keys reserved for text input on these
   actions (plain-text event, or AltGr char on
   Windows). Action list in upstream scan order. *)
let printable_reserved_actions =
  [ "global.change_host"; "chat.scroll_up"; "chat.scroll_down";
    "global.choose_cloud_environment"; "chat.open_presets";
    "chat.toggle_voice"; "composer.undo"; "composer.redo";
    "chat.previous_permission_mode"; "chat.next_permission_mode";
    "chat.prompt_stack_back"; "chat.skip_question" ]

let printable_guard ~action bindings =
  if
    List.exists
      (fun b -> is_plain_text_key b || (is_char_key b && is_altgr_linux b))
      bindings
  then
    Error
      (Printf.sprintf "tui.keymap.%s: printable keys are reserved for text input"
         action)
  else Ok ()

(* 5. Ctrl-Z reserved for suspend (Unix) on the
   app/chat/composer action list below, plus every
   agents action (checked in the agents pass). *)
let ctrl_z_reserved_actions =
  [ "global.change_host"; "global.choose_cloud_environment";
    "global.open_agents"; "chat.scroll_up"; "chat.scroll_down";
    "global.focus_main_composer"; "global.focus_sidebar_content";
    "global.focus_sidebar_tabs"; "global.focus_pane_left";
    "global.focus_pane_right"; "global.minimize_pane_width";
    "global.maximize_pane_width"; "global.equalize_pane_widths";
    "global.resize_panes"; "global.move_divider_left";
    "global.move_divider_right"; "global.toggle_pane_zoom";
    "global.hide_pane"; "global.close_sidebar_tab"; "global.sidebar_up";
    "global.sidebar_down"; "chat.open_presets"; "chat.toggle_voice";
    "composer.undo"; "composer.redo" ]

let ctrl_z_guard ~action bindings =
  if List.mem (ctrl "z") bindings then
    Error (Printf.sprintf "tui.keymap.%s: ctrl-z is reserved for suspend" action)
  else Ok ()

(* 6. open_agents AltGr guard (Windows only in
   effect; is_altgr is false on Linux). *)
let open_agents_altgr_guard bindings =
  if List.exists (fun b -> is_char_key b && is_altgr_linux b) bindings then
    Error "tui.keymap.global.open_agents: AltGr characters are reserved for text input"
  else Ok ()

(* Side-conversation toggle: Ctrl+/ gains legacy
   Ctrl+7 as an extra binding for conflict checks
   (only when Ctrl+7 not already present). *)
let side_toggle_bindings bindings =
  if List.mem (ctrl "/") bindings && not (List.mem (ctrl "7") bindings) then
    bindings @ [ ctrl "7" ]
  else bindings

(* Agents pass extra guard: plain Backspace reserved
   for editing except on the delete action itself;
   AltGr chars likewise. *)
let agents_editing_guard ~action bindings =
  if
    List.exists
      (fun b ->
        let nb = normalized_parts b in
        (action <> "delete" && nb.key = "Backspace" && nb.mods = [])
        || (is_char_key nb && is_altgr_linux nb))
      bindings
  then
    Error
      (Printf.sprintf
         "tui.keymap.agents.%s: AltGr and backspace are reserved for editing"
         action)
  else Ok ()

(* --- pass order inventory (validate_conflicts) ---
   After the special guards above:
   unique "app" over main_bindings (app+chat+composer
   actions, toggle_side_conversation with legacy
   Ctrl+7); reserved "main" vs MAIN_RESERVED with
   allowance (chat.interrupt_turn, fixed.backtrack,
   Esc); shadow "app": app actions over
   list+approval overlay, allowance (clear_terminal,
   list.move_right, Ctrl+L); shadow
   "request_user_input": interrupt over list
   left/right; shadow "async_questions": prompt-stack
   back/skip over list up/down/accept; shadow "main":
   main-surface handlers over editor actions,
   allowance (composer.submit, editor.insert_newline,
   Enter); unique per editor/vim context each chained
   with chat scroll up/down; unique "pager"; unique
   "transcript" (global pane actions + pager);
   reserved "pager" vs transcript-backtrack reserved;
   unique "list"; unique "activity" (list + global
   pane/focus actions); unique "agents"; reserved
   "agents" vs MAIN_RESERVED with allowance (search,
   fixed.slash_command, '/'); agents ctrl-z/editing
   guards; unique "approval"; approval-overlay scan.
   Chord conflicts validate separately after
   (chords::validate_chord_conflicts). *)
let conflict_pass_order =
  [ "vim_digit_guard"; "consent_ascii_guard"; "chat_scroll_guard";
    "printable_guard"; "ctrl_z_guard"; "open_agents_altgr_guard";
    "unique:app"; "reserved:main"; "shadow:app";
    "shadow:request_user_input"; "shadow:async_questions"; "shadow:main";
    "unique:editor+scroll"; "unique:vim_normal+scroll";
    "unique:vim_operator+scroll"; "unique:vim_search+scroll";
    "unique:vim_text_object+scroll"; "unique:pager"; "unique:transcript";
    "reserved:pager"; "unique:list"; "unique:activity"; "unique:agents";
    "reserved:agents"; "agents_guards"; "unique:approval";
    "approval_overlay"; "chord_conflicts" ]

let allowed_overlaps_inventory =
  [ ("main", "chat.interrupt_turn", "fixed.backtrack", plain "Esc");
    ("app", "clear_terminal", "list.move_right", ctrl "l");
    ("main", "composer.submit", "editor.insert_newline", plain "Enter");
    ("agents", "search", "fixed.slash_command", plain "/");
    ("approval_overlay", "list.cancel", "approval.decline", plain "Esc") ]
