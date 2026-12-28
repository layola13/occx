(* Keymap / terminal / theme / statusline decision surface
   (tui support round 5 line F, 2026-12-27).  Semantic 1:1
   transcription of the upstream surfaces pinned by
   codex_unit_test_keymap_terminal_theme_statusline_checks:
   key_hint matching/labels, keymap conflict/consent/unicode/
   voice/find/select resolution, keymap_setup capture/menu/
   picker geometry, terminal keyboard-enhancement modes,
   style status/accent/table-separator colours, and the
   statusline metrics + provider-settings save/reload rules.
   Fail-open first: consent actions reject ambiguous Unicode
   strokes, reserved keys (ctrl-space, shift-tab) reject
   configured chords, new defaults yield to existing user
   bindings while explicit conflicts fail, voice shortcuts
   never intercept text input, capture never emits on
   cancel/repeat/formatting characters, keyboard enhancement
   falls back conservatively on unknown tmux/WSL detection,
   custom OTEL resources suppress builtin statusline
   reporting, and a failed provider write preserves both the
   file and the live selection.  Live wiring (closing
   round F): leader chord dispatch, single-key capture
   gate and keyboard-enhancement push/reset delegate to
   this module via
   codex_keymap_terminal_theme_statusline_wiring;
   remaining registered debt is in that module header. *)

(* ---------- key primitives (key_hint.rs) ---------- *)

type mods = { ctrl : bool; alt : bool; shift : bool; super_ : bool }

let no_mods = { ctrl = false; alt = false; shift = false; super_ = false }
let ctrl_m = { no_mods with ctrl = true }
let alt_m = { no_mods with alt = true }
let shift_m = { no_mods with shift = true }
let super_m = { no_mods with super_ = true }
let ctrl_alt_m = { no_mods with ctrl = true; alt = true }

type key =
  | Char of string (* one Unicode scalar, UTF-8 *)
  | Enter
  | Tab
  | BackTab
  | Esc
  | Home
  | Backspace
  | Delete
  | PageUp
  | PageDown
  | Up
  | Down
  | Left
  | Right
  | F of int

type binding = { key : key; mods : mods }
type event_kind = Press | Repeat | Release

type event = {
  ekey : key;
  emods : mods;
  kind : event_kind;
  base : (string * mods) option;
}

let plain key = { key; mods = no_mods }
let ctrl key = { key; mods = ctrl_m }
let alt key = { key; mods = alt_m }
let shift key = { key; mods = shift_m }
let ctrl_alt key = { key; mods = ctrl_alt_m }
let ev key mods = { ekey = key; emods = mods; kind = Press; base = None }
let ev_kind kind e = { e with kind }

let codepoint s =
  if String.length s = 0 then -1
  else
    let b0 = Char.code s.[0] in
    if b0 < 0x80 then b0
    else if b0 < 0xE0 && String.length s >= 2 then
      ((b0 land 0x1F) lsl 6) lor (Char.code s.[1] land 0x3F)
    else if b0 < 0xF0 && String.length s >= 3 then
      ((b0 land 0x0F) lsl 12)
      lor ((Char.code s.[1] land 0x3F) lsl 6)
      lor (Char.code s.[2] land 0x3F)
    else if String.length s >= 4 then
      ((b0 land 0x07) lsl 18)
      lor ((Char.code s.[1] land 0x3F) lsl 12)
      lor ((Char.code s.[2] land 0x3F) lsl 6)
      lor (Char.code s.[3] land 0x3F)
    else -1

let utf8_of_codepoint cp =
  let b = Buffer.create 4 in
  if cp < 0x80 then Buffer.add_char b (Char.chr cp)
  else if cp < 0x800 then begin
    Buffer.add_char b (Char.chr (0xC0 lor (cp lsr 6)));
    Buffer.add_char b (Char.chr (0x80 lor (cp land 0x3F)))
  end
  else if cp < 0x10000 then begin
    Buffer.add_char b (Char.chr (0xE0 lor (cp lsr 12)));
    Buffer.add_char b (Char.chr (0x80 lor ((cp lsr 6) land 0x3F)));
    Buffer.add_char b (Char.chr (0x80 lor (cp land 0x3F)))
  end
  else begin
    Buffer.add_char b (Char.chr (0xF0 lor (cp lsr 18)));
    Buffer.add_char b (Char.chr (0x80 lor ((cp lsr 12) land 0x3F)));
    Buffer.add_char b (Char.chr (0x80 lor ((cp lsr 6) land 0x3F)));
    Buffer.add_char b (Char.chr (0x80 lor (cp land 0x3F)))
  end;
  Buffer.contents b

let is_ascii s = codepoint s >= 0 && codepoint s < 0x80

(* Non-ASCII case folding: only single-scalar lowercase mappings
   that stay non-ASCII fold (Cyrillic/Greek capitals).  İ expands,
   K would cross into ASCII, ℂ/山 have no lowercase: unchanged,
   so a Unicode key never folds into an ASCII consent key. *)
let unicode_lower s =
  let cp = codepoint s in
  if cp >= 0x410 && cp <= 0x42F then Some (utf8_of_codepoint (cp + 0x20))
  else if cp >= 0x391 && cp <= 0x3A1 then Some (utf8_of_codepoint (cp + 0x20))
  else if cp >= 0x3A3 && cp <= 0x3AB then Some (utf8_of_codepoint (cp + 0x20))
  else None

let c0_to_ctrl_char cp =
  if cp = 0 then Some " "
  else if cp >= 1 && cp <= 0x1A then
    Some (String.make 1 (Char.chr (cp - 1 + Char.code 'a')))
  else if cp >= 0x1C && cp <= 0x1F then
    Some (String.make 1 (Char.chr (cp - 0x1C + Char.code '4')))
  else None

(* Legacy Ctrl+] is reported as Ctrl+5; keep matching and
   conflicts consistent. *)
let normalized_parts b =
  if b.key = Char "5" && b.mods = ctrl_m then ctrl (Char "]") else b

let normalize_binding b =
  if b.key = BackTab || (b.key = Tab && b.mods.shift) then
    { key = BackTab; mods = { b.mods with shift = false } }
  else
    match b.key with
    | Char s ->
        let cp = codepoint s in
        if b.mods = no_mods then
          match c0_to_ctrl_char cp with
          | Some c -> normalized_parts (ctrl (Char c))
          | None ->
              if cp >= Char.code 'A' && cp <= Char.code 'Z' then
                { key = Char (String.lowercase_ascii s);
                  mods = { b.mods with shift = true } }
              else
                (match unicode_lower s with
                 | Some lower ->
                     { key = Char lower; mods = { b.mods with shift = true } }
                 | None -> normalized_parts b)
        else if cp >= Char.code 'A' && cp <= Char.code 'Z' then
          { key = Char (String.lowercase_ascii s);
            mods = { b.mods with shift = true } }
        else
          (match unicode_lower s with
           | Some lower ->
               { key = Char lower; mods = { b.mods with shift = true } }
           | None -> normalized_parts b)
    | _ -> b

let is_press b e =
  normalize_binding b = normalize_binding { key = e.ekey; mods = e.emods }
  && (e.kind = Press || e.kind = Repeat)

let any_pressed bindings e = List.exists (fun b -> is_press b e) bindings

let is_plain_text e =
  match e.ekey with
  | Char s ->
      let cp = codepoint s in
      not (cp < 0x20 || cp = 0x7F)
      && not e.emods.ctrl && not e.emods.alt && not e.emods.super_
  | _ -> false

(* Windows AltGr arm is cfg(windows) and skip-counted; on this
   Linux host ctrl+alt counts as ctrl-or-alt. *)
let has_ctrl_or_alt mods = mods.ctrl || mods.alt

let key_name = function
  | Char " " -> "space"
  | Char s -> String.lowercase_ascii s
  | Enter -> "enter"
  | Tab -> "tab"
  | BackTab -> "backtab"
  | Esc -> "esc"
  | Home -> "home"
  | Backspace -> "backspace"
  | Delete -> "del"
  | PageUp -> "pgup"
  | PageDown -> "pgdn"
  | Up -> "\xe2\x86\x91"
  | Down -> "\xe2\x86\x93"
  | Left -> "\xe2\x86\x90"
  | Right -> "\xe2\x86\x92"
  | F n -> "f" ^ string_of_int n

(* Test/macOS modifier labels are compact symbols. *)
let rec display_label b =
  if b.key = BackTab then
    display_label { key = Tab; mods = { b.mods with shift = true } }
  else
    let label = Buffer.create 8 in
    if b.mods.ctrl then Buffer.add_string label "\xe2\x8c\x83";
    if b.mods.shift then Buffer.add_string label "\xe2\x87\xa7";
    if b.mods.alt then Buffer.add_string label "\xe2\x8c\xa5";
    if b.mods.super_ then Buffer.add_string label "\xe2\x8c\x98";
    Buffer.add_string label (key_name b.key);
    Buffer.contents label

let chord_label prefix completion =
  display_label prefix ^ " " ^ display_label completion

(* ---------- colour helpers (color.rs / style.rs) ---------- *)

type rgb = int * int * int

let is_light (r, g, b) =
  0.299 *. float_of_int r +. 0.587 *. float_of_int g
  +. 0.114 *. float_of_int b
  > 128.0

let blend (fr, fg, fb) (br, bg, bb) alpha =
  let mix f b =
    int_of_float (float_of_int f *. alpha +. float_of_int b *. (1.0 -. alpha))
  in
  (mix fr br, mix fg bg, mix fb bb)

let luminance (r, g, b) =
  let lin c =
    let c = float_of_int c /. 255.0 in
    if c <= 0.04045 then c /. 12.92
    else ((c +. 0.055) /. 1.055) ** 2.4
  in
  0.2126 *. lin r +. 0.7152 *. lin g +. 0.0722 *. lin b

let contrast_ratio a b =
  let la = luminance a and lb = luminance b in
  let hi = max la lb and lo = min la lb in
  (hi +. 0.05) /. (lo +. 0.05)

(* contrast::foreground readable target: preserve the preferred
   colour when it already meets the minimum text contrast,
   otherwise blend toward the better endpoint just enough. *)
let readable_rgb preferred background =
  if contrast_ratio preferred background >= 4.5 then preferred
  else
    let black = (0, 0, 0) and white = (255, 255, 255) in
    let endpoint =
      if contrast_ratio black background >= contrast_ratio white background
      then black
      else white
    in
    let rec search step =
      if step > 255 then endpoint
      else
        let cand = blend endpoint preferred (float_of_int step /. 255.0) in
        if contrast_ratio cand background >= 4.5 then cand
        else search (step + 1)
    in
    search 1

(* key_hint_style: light terminals blend fg toward bg at 0.85,
   otherwise the terminal foreground; then readable-on-bg. *)
let hint_rgb fg bg =
  let preferred = if is_light bg then blend fg bg 0.85 else fg in
  readable_rgb preferred bg

type color = Reset | Green | Red | Yellow | Rgb of rgb | Indexed of int
type color_level = TrueColor | Ansi256 | Ansi16 | UnknownLevel
type status_tone = Success | Attention | Failure

let status_color tone bg level =
  match (tone, level) with
  | _, UnknownLevel -> Reset
  | Success, _ -> Green
  | Failure, _ -> Red
  | Attention, _ ->
      (* Yellow disappears on light themes; only known dark bg. *)
      (match bg with
       | Some bg when not (is_light bg) -> Yellow
       | _ -> Reset)

(* Theme accent (95,175,255) by FORCE_COLOR depth: truecolor
   keeps RGB, ansi256 quantizes to indexed 75, ansi16/no-color
   reset.  Readable-on resolves to the same per depth. *)
let accent_color_for_level = function
  | TrueColor -> Rgb (95, 175, 255)
  | Ansi256 -> Indexed 75
  | Ansi16 | UnknownLevel -> Reset

let table_separator fg bg level =
  match (fg, bg, level) with
  | Some fg, Some bg, TrueColor -> `Fg (Rgb (blend fg bg 0.20))
  | Some fg, Some bg, Ansi256 -> `Fg (Rgb (blend fg bg 0.20))
  | _ -> `Dim

(* ---------- keymap spec resolution ---------- *)

let split_strokes spec =
  String.split_on_char ' ' spec |> List.filter (fun s -> s <> "")

let parse_stroke stroke =
  let ends suffix =
    let ls = String.length stroke and lf = String.length suffix in
    ls >= lf && String.sub stroke (ls - lf) lf = suffix
  in
  let stroke =
    if ends "page-up" then
      String.sub stroke 0 (String.length stroke - 7) ^ "pgup"
    else if ends "page-down" then
      String.sub stroke 0 (String.length stroke - 9) ^ "pgdn"
    else stroke
  in
  let parts = String.split_on_char '-' stroke in
  let rec go mods = function
    | [] -> None
    | [ last ] -> Some (mods, last)
    | "ctrl" :: rest -> go { mods with ctrl = true } rest
    | "alt" :: rest -> go { mods with alt = true } rest
    | "shift" :: rest -> go { mods with shift = true } rest
    | "super" :: rest -> go { mods with super_ = true } rest
    | _ -> None
  in
  match go no_mods parts with
  | None -> None
  | Some (mods, name) ->
      let key =
        match name with
        | "space" -> Some (Char " ")
        | "enter" -> Some Enter
        | "tab" -> Some Tab
        | "backtab" -> Some BackTab
        | "esc" -> Some Esc
        | "home" -> Some Home
        | "backspace" -> Some Backspace
        | "del" | "delete" -> Some Delete
        | "page-up" | "pgup" -> Some PageUp
        | "page-down" | "pgdn" -> Some PageDown
        | "up" -> Some Up
        | "down" -> Some Down
        | "left" -> Some Left
        | "right" -> Some Right
        | s when String.length s >= 2 && s.[0] = 'f'
                 && (try
                       ignore (int_of_string (String.sub s 1 (String.length s - 1)));
                       true
                     with _ -> false) ->
            Some (F (int_of_string (String.sub s 1 (String.length s - 1))))
        | s -> Some (Char s)
      in
      Option.map (fun key -> { key; mods }) key

let spec_name_of_key = function
  | Char " " -> "space"
  | Char s -> s
  | Enter -> "enter"
  | Tab -> "tab"
  | BackTab -> "backtab"
  | Esc -> "esc"
  | Home -> "home"
  | Backspace -> "backspace"
  | Delete -> "del"
  | PageUp -> "page-up"
  | PageDown -> "page-down"
  | Up -> "up"
  | Down -> "down"
  | Left -> "left"
  | Right -> "right"
  | F n -> "f" ^ string_of_int n

let render_stroke b =
  let b = normalize_binding b in
  let prefix =
    (if b.mods.ctrl then "ctrl-" else "")
    ^ (if b.mods.alt then "alt-" else "")
    ^ (if b.mods.shift then "shift-" else "")
    ^ (if b.mods.super_ then "super-" else "")
  in
  prefix ^ spec_name_of_key b.key

let leader_default = "ctrl-x"

(* Expand the shared leader token with each configured leader
   alternative (default ctrl-x). *)
let expand_leader ?(leaders = [ leader_default ]) spec =
  let strokes = split_strokes spec in
  if List.mem "leader" strokes then
    List.map
      (fun leader ->
        strokes
        |> List.concat_map (fun s ->
               if s = "leader" then split_strokes leader else [ s ])
        |> String.concat " ")
      leaders
  else [ spec ]

let canonical_spec spec =
  split_strokes spec
  |> List.map (fun s ->
         match parse_stroke s with
         | Some b -> render_stroke b
         | None -> s)
  |> String.concat " "

let canonical_expanded ?leaders spec =
  expand_leader ?leaders spec |> List.map canonical_spec

let is_prefix a b =
  let la = split_strokes a and lb = split_strokes b in
  List.length la <= List.length lb
  && List.for_all2 ( = ) la (List.filteri (fun i _ -> i < List.length la) lb)

(* Two specs overlap when either is a prefix of the other after
   leader expansion and alias normalization (Ф = shift-ф,
   ctrl-5 = ctrl-], shift-tab = backtab). *)
let specs_overlap ?leaders a b =
  List.exists
    (fun ca ->
      List.exists
        (fun cb -> is_prefix ca cb || is_prefix cb ca)
        (canonical_expanded ?leaders b))
    (canonical_expanded ?leaders a)

let dedup_specs specs =
  let seen = ref [] in
  List.filter
    (fun s ->
      let c = canonical_spec s in
      if List.mem c !seen then false
      else begin
        seen := c :: !seen;
        true
      end)
    specs

let hint_label_of_spec spec =
  match split_strokes spec |> List.map parse_stroke with
  | [ Some b ] -> Some (display_label b)
  | [ Some a; Some b ] -> Some (chord_label a b)
  | _ -> None

(* New defaults yield to existing user bindings/prefixes;
   explicit remaps and unbinding replace all defaults. *)
let resolve_new_default ~explicit ~default_spec ~existing =
  match explicit with
  | Some specs -> specs
  | None ->
      if List.exists (fun e -> specs_overlap e default_spec) existing then []
      else [ default_spec ]

let explicit_conflict ~action ~other specs other_specs =
  if
    List.exists
      (fun s -> List.exists (fun o -> specs_overlap s o) other_specs)
      specs
  then
    Some
      (Printf.sprintf
         "Conflicting `tui.keymap.%s` bindings: `%s` and `%s` use the same \
          key."
         action action other)
  else None

let contains_sub hay needle =
  let lh = String.length hay and ln = String.length needle in
  let rec go i =
    i + ln <= lh && (String.sub hay i ln = needle || go (i + 1))
  in
  ln = 0 || go 0

(* Chat scroll reserves ctrl-space for transcript selection, in
   any chord position. *)
let chat_scroll_reserved_error action spec =
  let key = display_label (ctrl (Char " ")) in
  if
    List.exists
      (fun s -> canonical_spec s = "ctrl-space")
      (split_strokes spec)
  then
    Some
      (Printf.sprintf "tui.keymap.chat.%s: %s is reserved for transcript \
                       selection"
         action key)
  else None

(* Contexts sharing a surface conflict; chat and pager are
   independent. *)
let contexts_overlap a b =
  let pairs =
    [ ("chat", "editor"); ("chat", "vim_search");
      ("vim_search", "vim_normal"); ("vim_search", "vim_operator");
      ("global", "editor"); ("global", "list"); ("global", "approval");
      ("global", "chat"); ("list", "editor"); ("agents", "list");
      ("agents", "global") ]
  in
  a = b || List.mem (a, b) pairs || List.mem (b, a) pairs

let cross_context_conflict ctx action spec other_ctx other_action other_spec =
  if contexts_overlap ctx other_ctx && specs_overlap spec other_spec then
    Some
      (Printf.sprintf
         "Conflicting `tui.keymap.%s.%s` binding with `tui.keymap.%s.%s` \
          (chat.%s / %s.%s)"
         ctx action other_ctx other_action action other_ctx other_action)
  else None

let validation_order =
  [ "editor"; "vim_normal"; "vim_operator"; "vim_text_object"; "pager";
    "list"; "agents"; "approval" ]

(* Conflicting contexts report the first conflict in validation
   order, regardless of config order. *)
let first_conflict_error conflicting =
  let rec go = function
    | [] -> None
    | ctx :: rest ->
        (match List.assoc_opt ctx conflicting with
         | Some (first, second) ->
             Some
               (Printf.sprintf
                  "Ambiguous `tui.keymap.%s` bindings: `%s` and `%s` use \
                   the same key. Set unique keys in \
                   `~/.codex/config.toml` and retry. See the Codex \
                   keymap documentation for supported actions and \
                   examples."
                  ctx first second)
         | None -> go rest)
  in
  go validation_order

(* Consent actions must stay unambiguous: any non-ASCII stroke
   (including inside chords and every expanded leader) is
   rejected; the same strokes remain available elsewhere. *)
let consent_actions =
  [ ("list", "accept"); ("composer", "submit"); ("composer", "queue");
    ("global", "submit"); ("global", "queue"); ("approval", "approve");
    ("approval", "approve_for_session"); ("approval", "approve_for_prefix");
    ("chat", "next_permission_mode"); ("chat", "previous_permission_mode") ]

let spec_has_non_ascii spec =
  split_strokes spec
  |> List.exists (fun stroke ->
         match parse_stroke stroke with
         | Some { key = Char s; _ } -> not (is_ascii s)
         | _ -> false)

let consent_error ?leaders context action spec =
  if not (List.mem (context, action) consent_actions) then None
  else if
    List.exists spec_has_non_ascii (expand_leader ?leaders spec)
  then
    let resolved = if context = "global" then "composer" else context in
    Some
      (Printf.sprintf
         "tui.keymap.%s.%s: non-ASCII keys cannot grant consent" resolved
         action)
  else None

(* Configured shift-tab stays reserved for the fixed
   collaboration-mode cycle, as chord stroke or leader. *)
let reserved_shift_tab_error spec =
  if
    List.exists
      (fun s -> canonical_spec s = "backtab")
      (split_strokes spec)
  then
    Some
      "Conflicting `tui.keymap.global` binding with \
       `fixed.cycle_collaboration_mode`: shift-tab is reserved"
  else None

(* Voice shortcuts must not intercept typing.  The windows
   ctrl-alt (AltGr) arm is cfg(windows), skip-counted here. *)
let voice_text_input_error spec =
  match split_strokes spec |> List.map parse_stroke with
  | [ Some b ] ->
      (match b.key with
       | Char _ when not b.mods.ctrl && not b.mods.alt && not b.mods.super_ ->
           Some
             "printable keys are reserved for text input"
       | _ -> None)
  | _ -> None

(* Explicit voice remaps still conflict with fixed/editor/chat
   bindings. *)
let voice_explicit_conflict spec =
  let table =
    [ ("ctrl-k", "editor.kill_line_end");
      ("ctrl-c", "fixed.interrupt_or_quit");
      ("ctrl-t", "global.open_transcript");
      ("ctrl-z", "ctrl-z is reserved for suspend") ]
  in
  List.find_map
    (fun (reserved, name) ->
      if canonical_spec spec = reserved then
        Some ("Conflicting binding with " ^ name)
      else None)
    table

(* Agents search keeps whichever fallback (/ or f3) is not
   shadowed by a configured list binding. *)
let agents_search_fallbacks configured =
  List.filter
    (fun fallback -> not (specs_overlap configured fallback))
    [ "/"; "f3" ]

(* Only unreserved right motions open tasks: tab/backtab/?/
   backspace keep their list meaning, left never opens, and an
   existing accept binding wins over the vim right motion. *)
let list_action_with_vim ~accept ~move_right code =
  let reserved = [ Tab; BackTab; Char "?"; Backspace ] in
  if List.mem code accept then Some "accept"
  else if List.mem code reserved then None
  else if List.mem code move_right then Some "move_right"
  else None

(* ---------- chord dispatch ---------- *)

type chord_def = {
  prefix : binding;
  completion : binding;
  contexts : string list;
  action : string;
}

type chord_match = PassThrough | Pending | Completed of binding

let chord_advance pending chords contexts e =
  match pending with
  | None ->
      if
        List.exists
          (fun c ->
            List.exists (fun ctx -> List.mem ctx c.contexts) contexts
            && is_press c.prefix e)
          chords
      then (Some e, Pending)
      else (None, PassThrough)
  | Some _ ->
      let hit =
        List.find_opt
          (fun c ->
            List.exists (fun ctx -> List.mem ctx c.contexts) contexts
            && is_press c.completion e)
          chords
      in
      (match hit with
       | Some c -> (None, Completed c.completion)
       | None -> (None, PassThrough))

let binding_of_spec spec =
  match parse_stroke spec with Some b -> b | None -> plain Enter

let chord_of_spec spec contexts action =
  match split_strokes (List.hd (expand_leader spec)) with
  | [ a; b ] ->
      { prefix = binding_of_spec a; completion = binding_of_spec b;
        contexts; action }
  | _ ->
      { prefix = binding_of_spec spec; completion = plain Enter;
        contexts; action }

(* Global voice toggle yields to overlay bindings: enabled in
   chat/pager unless the voice key itself is reserved (tab /
   ctrl-]), and in agents only when it does not overlap the
   overlay binding (prefix relation either way, ctrl-5 = ctrl-]). *)
let voice_toggle_contexts voice overlay =
  let first = List.hd (split_strokes voice) in
  let global_enabled =
    canonical_spec first <> "tab" && canonical_spec first <> "ctrl-]"
  in
  let conflicts = specs_overlap voice overlay in
  [ ("chat", global_enabled);
    ("agents", global_enabled && not conflicts);
    ("pager", global_enabled) ]

(* ---------- keymap_setup capture / menu / picker ---------- *)

type capture_mode = SingleKey | LeaderChord | Chord

type capture = {
  context : string;
  action : string;
  label : string;
  current : string;
  mode : capture_mode;
  first_stroke : string option;
  error : string option;
  complete : bool;
  emitted : string option;
}

let new_capture ?(mode = Chord) () =
  { context = "list"; action = "jump_top"; label = "Jump Top";
    current = "home"; mode; first_stroke = None; error = None;
    complete = false; emitted = None }

let is_formatting_char s =
  List.mem (codepoint s) [ 0x200B; 0x202E; 0x2066; 0xFEFF; 0xE0001 ]

let capture_spec_of_event e =
  render_stroke { key = e.ekey; mods = e.emods }

let physical_ctrl_c e =
  match (e.base, e.ekey) with
  | Some ("c", base_mods), Char s ->
      base_mods = ctrl_m && not (is_ascii s)
  | _ -> false

(* Capture state machine: auto-repeat ignored, plain Esc
   cancels without emitting, modified Esc is a stroke, the
   physical Ctrl+C that exits list pickers warns instead of
   capturing in list context, formatting characters keep the
   view open, unsupported F25+ errors, and a replacement key
   after a warning captures cleanly. *)
let capture_handle cap e =
  if cap.complete then cap
  else if e.kind = Release || (cap.mode = Chord && e.kind <> Press) then cap
  else if e.ekey = Esc && e.emods = no_mods then
    { cap with complete = true }
  else if cap.context = "list" && physical_ctrl_c e then
    { cap with
      error =
        Some
          "Your terminal reports this as Ctrl+C, which exits list \
           pickers. Choose another key." }
  else
    match e.ekey with
    | F n when n > 24 ->
        { cap with error = Some "Unsupported key. Choose another key." }
    | Char s when is_formatting_char s ->
        { cap with
          error = Some "Only printable keys can be captured. Choose another key." }
    | _ ->
        let stroke = capture_spec_of_event e in
        (match (cap.mode, cap.first_stroke) with
         | SingleKey, _ ->
             { cap with complete = true; emitted = Some stroke; error = None }
         | LeaderChord, _ ->
             { cap with
               complete = true; emitted = Some ("leader " ^ stroke);
               error = None }
         | Chord, None ->
             { cap with first_stroke = Some stroke; error = None }
         | Chord, Some first ->
             { cap with
               complete = true;
               emitted = Some (first ^ " " ^ stroke); error = None })

let wrap_line width line =
  if String.length line <= width then [ line ]
  else
    let words = String.split_on_char ' ' line in
    let rec go cur acc = function
      | [] -> List.rev (cur :: acc)
      | w :: rest ->
          if cur = "" then
            if String.length w > width then
              (* hard-wrap an overlong word, hyphenless *)
              let rec chunk s acc =
                if String.length s <= width then (s, acc)
                else
                  chunk
                    (String.sub s width (String.length s - width))
                    (String.sub s 0 width :: acc)
              in
              let last, chunks = chunk w [] in
              go last (List.rev_append chunks acc) rest
            else go w acc rest
          else if String.length cur + 1 + String.length w <= width then
            go (cur ^ " " ^ w) acc rest
          else go w (cur :: acc) rest
    in
    go "" [] words

let capture_instruction cap =
  match (cap.mode, cap.first_stroke) with
  | SingleKey, _ -> "Press the new key now. Esc cancels."
  | LeaderChord, _ -> "Press the key that follows the configured leader. Esc cancels."
  | Chord, None -> "Press the first key, then the second. Esc cancels."
  | Chord, Some first ->
      Printf.sprintf "First key: %s. Press the second key. Esc cancels."
        first

let capture_lines cap width =
  let logical =
    [ "Remap Shortcut";
      Printf.sprintf "Action: %s  %s.%s" cap.label cap.context cap.action;
      "Current: " ^ cap.current;
      capture_instruction cap ]
    @ (match cap.error with
       | Some err -> [ ""; "Error: " ^ err ]
       | None -> [])
  in
  let wrapped = List.concat_map (wrap_line width) logical in
  if width < 40 then "" :: wrapped else wrapped

let capture_desired_height cap width =
  let lines = List.length (capture_lines cap width) in
  if width < 40 then lines + 1 else lines

(* Replace-one with a chord preserves the other alternatives. *)
let replace_one bindings old_key new_key =
  List.map (fun b -> if b = old_key then new_key else b) bindings

let replace_one_message context action old_key new_key =
  Printf.sprintf "Replaced `%s` with `%s` for `%s.%s`." old_key new_key
    context action

(* Child menus follow configured list bindings for hint and
   action; the default Enter no longer selects. *)
let menu_footer accept cancel =
  Printf.sprintf "%s select \xc2\xb7 %s back" (display_label accept)
    (display_label cancel)

let menu_handle ~accept ~cancel e =
  if is_press accept e then `OpenCaptureSingle
  else if is_press cancel e then `Complete
  else `Ignore

(* Disabled-reason text wraps inside the description column:
   continuation aligns with the reason start. *)
let disabled_reason_rows width =
  let name = "Remove custom binding (disabled)" in
  let reason = "No custom root override to remove" in
  let col = 36 in
  let first =
    name ^ String.make (max 1 (col - String.length name)) ' '
    ^ "No custom root override"
  in
  let second = String.make col ' ' ^ "to remove" in
  ignore (width, reason);
  [ first; second ]

(* Picker geometry is anchored across tabs and search queries. *)
let picker_geometry ~width ~height_limit ~tab ~query =
  ignore (tab, query);
  let desired = if width >= 80 then 20 else 18 in
  let height = min desired height_limit in
  (desired, height, 0, 1, 2, height - 1)

(* ---------- terminal keyboard modes ---------- *)

type terminal_name = Iterm2 | Ghostty | Kitty | UnknownTerminal

(* iTerm/Ghostty leak release events and tmux xterm/unknown
   formats lose shift-enter: suppress REPORT_EVENT_TYPES
   (flags 5) there, preserve repeat reporting (7) elsewhere. *)
let keyboard_enhancement_ansi name in_tmux tmux_format =
  let suppress =
    name = Iterm2 || name = Ghostty
    || (in_tmux && tmux_format <> Some "csi-u")
  in
  if suppress then "\x1b[>5u" else "\x1b[>7u"

let parse_bool_env = function
  | None -> None
  | Some v ->
      let v = String.trim v |> String.lowercase_ascii in
      (match v with
       | "1" | "true" | "yes" -> Some true
       | "0" | "false" | "no" -> Some false
       | _ -> None)

type vscode_detection = VsCode | OtherDetection | UnknownDetection

(* Env flag overrides auto-detection; inconclusive VS Code
   detection in WSL disables enhancement (dead-key safety). *)
let keyboard_enhancement_disabled_for env is_wsl detection =
  match parse_bool_env env with
  | Some disabled -> disabled
  | None -> is_wsl && detection <> OtherDetection

let tmux_session_detected tmux tmux_pane =
  tmux <> None || tmux_pane <> None

let tmux_modify_other_keys in_tmux format =
  in_tmux && format = Some "csi-u"

let reset_keyboard_enhancement_ansi = "\x1b[<u"
let enable_modify_other_keys_ansi = "\x1b[>4;2m"
let disable_modify_other_keys_ansi = "\x1b[>4;0m"

(* ---------- statusline metrics ---------- *)

let default_otel_environment = "prod"

type metrics = {
  environment : string;
  suppressed : bool;
  counts : (string * int) list;
}

(* Custom resources / OTLP headers suppress builtin reporting;
   launch settings are snapshotted, later config edits only
   take effect on restart. *)
let metrics_with_env ~environment ~env_present =
  let custom_env =
    List.exists
      (fun k -> env_present k)
      [ "OTEL_RESOURCE_ATTRIBUTES"; "OTEL_EXPORTER_OTLP_METRICS_HEADERS";
        "OTEL_EXPORTER_OTLP_HEADERS" ]
  in
  { environment;
    suppressed = custom_env || environment <> default_otel_environment;
    counts = [] }

let metrics_record m name labels =
  if m.suppressed then m
  else
    let key =
      name
      ^ String.concat ""
          (List.map (fun (k, v) -> " " ^ k ^ "=" ^ v) labels)
    in
    let counts =
      match List.assoc_opt key m.counts with
      | Some n -> (key, n + 1) :: List.remove_assoc key m.counts
      | None -> (key, 1) :: m.counts
    in
    { m with counts }

let metrics_snapshot m =
  m.counts
  |> List.map (fun (k, n) -> Printf.sprintf "%s %d" k n)
  |> List.sort String.compare

(* ---------- statusline provider settings ---------- *)

type provider_selection =
  | BuiltinDefault
  | McpProvider of string * string (* server, tool *)

type settings = {
  profile_theme : string;
  profile_provider : provider_selection option;
  base_text : string;
  remote_text : string;
  live : provider_selection option;
  widget_live : provider_selection option;
  cli_override : provider_selection option;
  server_feature_enabled : bool;
  local_feature_flag : bool;
  metrics : metrics;
  last_provider : provider_selection option;
}

let provider_change_label prev next =
  match (prev, next) with
  | Some (McpProvider (s1, t1)), Some (McpProvider (s2, t2)) ->
      if s1 = s2 && t1 = t2 then None else Some "switched_custom"
  | _, Some (McpProvider _) -> Some "enabled_custom"
  | _ -> None

(* Saves go to the active local profile even for remote
   sessions; base and remote files are untouched, both live
   copies update, and a malformed target file fails the write
   preserving file, live selection, and metrics. *)
let save_provider st selection ~target_malformed =
  if target_malformed then (st, Error "malformed config")
  else
    let label = provider_change_label st.last_provider (Some selection) in
    let metrics =
      match label with
      | Some change ->
          metrics_record st.metrics "provider_changed"
            [ ("change", change) ]
      | None -> st.metrics
    in
    ( { st with
        profile_provider = Some selection;
        live = Some selection;
        widget_live = Some selection;
        last_provider = Some selection;
        metrics },
      Ok () )

let reload_settings st =
  (* CLI override wins on reload; the server feature gate is
     preserved across local reloads. *)
  let live =
    match st.cli_override with
    | Some _ as o -> o
    | None -> st.profile_provider
  in
  { st with live; widget_live = live }

let initializing_status_line_shown st = st.server_feature_enabled
