(* Key-binding display labels.
   Upstream: codex-rs/tui/src/key_hint.rs (KeyBinding
   display_label, ShortcutHint Single/Chord, MODIFIER_LABELS:
   Linux ctrl="^", shift/alt/super spelled, joined without
   '+' only for ^/symbol labels; Enter="enter", space,
   arrows ↑↓←→, pgup/pgdn, BackTab = shift+tab),
   ui_consts.rs transcript_hint ("^t to view transcript").
   ococ reuse: lib/tui_keybind.ml label rendering is
   opencode surface; codex Linux labels transcribed here. *)

open Codex_key

(* Linux modifier labels in upstream order ctrl, shift, alt,
   super. *)
let modifier_labels =
  [ ("ctrl", "^"); ("shift", "shift"); ("alt", "alt"); ("super", "super") ]

let key_label = function
  | Enter -> "enter"
  | Char ' ' -> "space"
  | Up -> "\xe2\x86\x91" (* ↑ *)
  | Down -> "\xe2\x86\x93" (* ↓ *)
  | Left -> "\xe2\x86\x90" (* ← *)
  | Right -> "\xe2\x86\x92" (* → *)
  | Page_up -> "pgup"
  | Page_down -> "pgdn"
  | Tab -> "tab"
  | Back_tab -> "tab" (* with shift modifier added by caller *)
  | Esc -> "esc"
  | Backspace -> "backspace"
  | Delete -> "del"
  | Home -> "home"
  | End -> "end"
  | Insert -> "insert"
  | F n -> "f" ^ string_of_int n
  | Char c -> String.lowercase_ascii (String.make 1 c)
  | Text s -> String.lowercase_ascii s
  (* display_label fallback arm: key.to_string()
     .to_ascii_lowercase() *)
  | Null -> "null"
  | Modifier name -> String.lowercase_ascii name
  | Caps_lock -> "capslock"
  | Menu -> "menu"
  | Print_screen -> "printscreen"
  | Scroll_lock -> "scrolllock"
  | Pause -> "pause"

let display_label ev =
  let ev =
    if ev.code = Back_tab then
      { code = Tab; modifiers = { ev.modifiers with shift = true } }
    else ev
  in
  let m = ev.modifiers in
  let parts =
    List.filter_map
      (fun (name, label) ->
        let on =
          match name with
          | "ctrl" -> m.ctrl
          | "shift" -> m.shift
          | "alt" -> m.alt
          | _ -> m.super_
        in
        if on then Some label else None)
      modifier_labels
  in
  (* "^" glues directly; spelled modifiers take '+'. *)
  let prefix =
    List.fold_left
      (fun acc label -> acc ^ label ^ if label = "^" then "" else "+")
      "" parts
  in
  prefix ^ key_label ev.code

type shortcut_hint = Single of event | Chord of event * event

let hint_label = function
  | Single ev -> display_label ev
  | Chord (a, b) -> display_label a ^ " " ^ display_label b

let plain code = Single (Codex_key.plain code)
let ctrl code = Single (Codex_key.with_ctrl code)
let alt code = Single (Codex_key.with_alt code)

(* ui_consts.rs *)
let transcript_hint =
  display_label (Codex_key.with_ctrl (Char 't')) ^ " to view transcript"

(* Label for a keymap binding (string form from Codex_keymap). *)
let label_of_binding (b : Codex_keymap.binding) =
  let mods =
    match b.modifiers with
    | "plain" -> ""
    | "ctrl" | "control" -> "^"
    | "alt" -> "alt+"
    | "shift" -> "shift+"
    | "control+shift" -> "^shift+"
    | "control+alt" -> "^alt+"
    | "alt+shift" -> "alt+shift+"
    | "super" -> "super+"
    | other -> other ^ "+"
  in
  let key =
    match b.key with
    | "Enter" -> "enter" | "Tab" -> "tab" | "Esc" -> "esc"
    | "Up" -> "\xe2\x86\x91" | "Down" -> "\xe2\x86\x93"
    | "Left" -> "\xe2\x86\x90" | "Right" -> "\xe2\x86\x92"
    | "PageUp" -> "pgup" | "PageDown" -> "pgdn"
    | "Backspace" -> "backspace" | "Delete" -> "del"
    | " " -> "space"
    | k when String.length k = 1 -> String.lowercase_ascii k
    | k -> String.lowercase_ascii k
  in
  mods ^ key

let primary_hint_label context action =
  match Codex_keymap.bindings_for context action with
  | b :: _ -> Some (label_of_binding b)
  | [] -> None

(* is_plain_text_key_event: literal text input for
   searchable pickers -- a non-control character without
   ctrl/alt/super (shift alone is still text). *)
let is_plain_text_key_event ev =
  match ev.code with
  | Char c ->
      Char.code c >= 0x20 && Char.code c <> 0x7F
      && not ev.modifiers.ctrl && not ev.modifiers.alt
      && not ev.modifiers.super_
  | _ -> false

(* has_ctrl_or_alt (non-Windows: AltGr never applies). *)
let has_ctrl_or_alt (m : Codex_key.modifiers) = m.ctrl || m.alt

(* key_hint.rs KeyBinding::is_press / KeyBindingListExt:
   both sides normalize (shifted letters, raw C0 chords,
   ctrl-5 = ctrl-]); Release never presses, Repeat does. *)
type key_event_kind = Press | Repeat | Release

let is_press binding event kind =
  kind <> Release
  && Codex_key.normalize_event binding = Codex_key.normalize_event event

let bindings_is_pressed bindings event kind =
  List.exists (fun b -> is_press b event kind) bindings

let ctrl_alt code =
  { Codex_key.code;
    modifiers =
      { Codex_key.no_mods with ctrl = true; alt = true } }

let shift code = Codex_key.with_shift code

(* key_hint.rs MODIFIER_LABELS under cfg(test)/macOS:
   compact symbols, glued without '+', order ctrl shift
   alt super.  The Linux labels above stay the runtime
   surface; this is the transcribed test-cfg surface. *)
let display_label_compact ev =
  let ev =
    if ev.code = Back_tab then
      { code = Tab; modifiers = { ev.modifiers with shift = true } }
    else ev
  in
  let m = ev.modifiers in
  (if m.ctrl then "\xe2\x8c\x83" else "")
  ^ (if m.shift then "\xe2\x87\xa7" else "")
  ^ (if m.alt then "\xe2\x8c\xa5" else "")
  ^ (if m.super_ then "\xe2\x8c\x98" else "")
  ^ key_label ev.code

let hint_label_compact = function
  | Single ev -> display_label_compact ev
  | Chord (a, b) ->
      display_label_compact a ^ " " ^ display_label_compact b
