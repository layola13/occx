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

type event = { code : code; modifiers : modifiers }

let plain code = { code; modifiers = no_mods }
let with_ctrl code = { code; modifiers = ctrl }
let with_alt code = { code; modifiers = alt }
let with_shift code = { code; modifiers = shift }

(* Match against a codex_keymap binding (string form). *)
let matches_binding (b : Codex_keymap.binding) ev =
  let key_ok =
    match (b.key, ev.code) with
    | k, Char c -> String.length k = 1 && k.[0] = c
    | "Enter", Enter -> true
    | "Tab", Tab -> true
    | "Esc", Esc -> true
    | "Backspace", Backspace -> true
    | "Delete", Delete -> true
    | "Left", Left -> true
    | "Right", Right -> true
    | "Up", Up -> true
    | "Down", Down -> true
    | "Home", Home -> true
    | "End", End -> true
    | "PageUp", Page_up -> true
    | "PageDown", Page_down -> true
    | "Insert", Insert -> true
    | k, F n -> k = "F" ^ string_of_int n
    | _ -> false
  in
  if not key_ok then false
  else
    let m = ev.modifiers in
    match b.modifiers with
    | "plain" -> m = no_mods
    | "ctrl" | "control" -> m = ctrl
    | "alt" -> m = alt
    | "shift" -> m = shift
    | "control+shift" -> m = { ctrl with shift = true }
    | "control+alt" -> m = { ctrl with alt = true }
    | "alt+shift" -> m = { alt with shift = true }
    | "super" -> m = { no_mods with super_ = true }
    | _ -> false

let action_pressed context action ev =
  List.exists
    (fun b -> matches_binding b ev)
    (Codex_keymap.bindings_for context action)
