(* Keyboard event model. Upstream: crossterm KeyEvent/KeyCode/
   KeyModifiers as used by codex-rs/tui/src/key_hint.rs and
   keymap.rs. First pass: the subset the composer/chat/
   approval state machines dispatch on.
   ococ reuse: lib/tui_notty.ml (vendored notty) is the
   terminal-event source at wiring time; lib/tui_input.ml
   already maps terminal keys for opencode surface. *)

type modifiers = {
  ctrl : bool;
  alt : bool;
  shift : bool;
  super_ : bool;
}

let no_mods = { ctrl = false; alt = false; shift = false; super_ = false }
let ctrl = { no_mods with ctrl = true }
let alt = { no_mods with alt = true }
let shift = { no_mods with shift = true }

type code =
  | Char of char (* ASCII fast path; text input uses string *)
  | Text of string (* one grapheme / pasted chunk *)
  | Enter
  | Tab
  | Back_tab (* shift-tab: collaboration-mode cycle *)
  | Esc
  | Backspace
  | Delete
  | Left
  | Right
  | Up
  | Down
  | Home
  | End
  | Page_up
  | Page_down
  | Insert
  | F of int
  (* Remaining crossterm KeyCode variants (key-code census,
     round fifty-eight): Null is the placeholder key
     upstream synthesises for restricted/reconnect input
     (bottom_pane/chat_composer/reconnect.rs), Modifier
     carries the ModifierKeyCode name (app.rs ignores
     modifier-only events; shortcut_overlay lights its
     keyboard caps from them), and CapsLock/Menu/
     PrintScreen/ScrollLock/Pause appear as shortcut
     overlay keyboard caps. *)
  | Null
  | Modifier of string
  | Caps_lock
  | Menu
  | Print_screen
  | Scroll_lock
  | Pause

type event = { code : code; modifiers : modifiers }

let plain code = { code; modifiers = no_mods }
let with_ctrl code = { code; modifiers = ctrl }
let with_alt code = { code; modifiers = alt }
let with_shift code = { code; modifiers = shift }

(* normalize_key_parts (key_hint.rs): BackTab and
   shift+Tab are the same key (shift removed); a bare C0
   control character is the ctrl chord it encodes
   (0x00 -> ctrl-space, 0x01..0x1a -> ctrl-a..z,
   0x1c..0x1f -> ctrl-4..7; ESC 0x1b and DEL 0x7f are
   ambiguous and stay literal); an uppercase letter
   gains shift and lowercases; legacy ctrl-5 is ctrl-]. *)
let c0_control_char_to_ctrl_char c =
  let code = Char.code c in
  if code = 0x00 then Some ' '
  else if code >= 0x01 && code <= 0x1A then
    Some (Char.chr (code - 0x01 + Char.code 'a'))
  else if code >= 0x1C && code <= 0x1F then
    Some (Char.chr (code - 0x1C + Char.code '4'))
  else None

let normalize_event ev =
  let m = ev.modifiers in
  match ev.code with
  | Back_tab -> { code = Back_tab; modifiers = { m with shift = false } }
  | Tab when m.shift ->
      { code = Back_tab; modifiers = { m with shift = false } }
  | Char c when m = no_mods -> (
      match c0_control_char_to_ctrl_char c with
      | Some ctrl_char ->
          if ctrl_char = '5' then
            { code = Char ']'; modifiers = ctrl }
          else { code = Char ctrl_char; modifiers = ctrl }
      | None ->
          if c >= 'A' && c <= 'Z' then
            { code = Char (Char.lowercase_ascii c);
              modifiers = { m with shift = true } }
          else ev)
  | Char c ->
      if c >= 'A' && c <= 'Z' then
        { code = Char (Char.lowercase_ascii c);
          modifiers = { m with shift = true } }
      else if c = '5' && m = ctrl then { code = Char ']'; modifiers = m }
      else ev
  | _ -> ev

(* Modifier string form ("plain", "ctrl", "control+shift",
   "alt+shift", ...) as a modifier set; unknown names
   match nothing. *)
let modifiers_of_string s =
  if s = "plain" then Some no_mods
  else
    List.fold_left
      (fun acc name ->
        match (acc, name) with
        | Some m, ("ctrl" | "control") -> Some { m with ctrl = true }
        | Some m, "alt" -> Some { m with alt = true }
        | Some m, "shift" -> Some { m with shift = true }
        | Some m, "super" -> Some { m with super_ = true }
        | _ -> None)
      (Some no_mods)
      (String.split_on_char '+' s)

(* Match against a codex_keymap binding (string form),
   normalizing both sides as is_press does. *)
let matches_binding (b : Codex_keymap.binding) ev =
  match modifiers_of_string b.modifiers with
  | None -> false
  | Some binding_mods ->
      let binding_code =
        match b.key with
        | "Enter" -> Some Enter
        | "Tab" -> Some Tab
        | "BackTab" -> Some Back_tab
        | "Esc" -> Some Esc
        | "Backspace" -> Some Backspace
        | "Delete" -> Some Delete
        | "Left" -> Some Left
        | "Right" -> Some Right
        | "Up" -> Some Up
        | "Down" -> Some Down
        | "Home" -> Some Home
        | "End" -> Some End
        | "PageUp" -> Some Page_up
        | "PageDown" -> Some Page_down
        | "Insert" -> Some Insert
        | k when String.length k = 1 -> Some (Char k.[0])
        | k
          when String.length k > 1 && k.[0] = 'F'
               && String.for_all
                    (fun c -> c >= '0' && c <= '9')
                    (String.sub k 1 (String.length k - 1)) ->
            Some
              (F
                 (int_of_string
                    (String.sub k 1 (String.length k - 1))))
        | _ -> None
      in
      (match binding_code with
       | None -> false
       | Some code ->
           normalize_event { code; modifiers = binding_mods }
           = normalize_event ev)

let action_pressed context action ev =
  List.exists
    (fun b -> matches_binding b ev)
    (Codex_keymap.bindings_for context action)
