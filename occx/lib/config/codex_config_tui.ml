(* TUI configuration schema (OCCX-023/035 config side).

   Upstream correspondence (baseline 52baeae):
   - KeybindingSpec / KeybindingsSpec / TuiKeymap contexts+actions /
     normalize_keybinding_spec (aliases, modifier canonical order,
     chord limit, leader rule, error wording verbatim):
     config/src/tui_keymap.rs.  Action lists per context are read from
     Codex_config_upstream_surface_inventory (extracted from the same file) so they cannot
     drift from the inventory.
   - TuiEffects: config/src/tui_effects.rs (all default true)
   - TuiRendering: config/src/tui_rendering.rs (all default true)
   - mouse_scroll_speed validation: config/src/tui_mouse_scroll.rs
   - WorkspaceAnnouncementToml validation:
     config/src/workspace_announcements.rs (wording verbatim)
   - Tui table field set: config/src/types.rs (via surface inventory)

   Reuse note: ococ tui_keybind carries opencode keybind semantics
   (lion criterion: rewritten); runtime dispatch/conflict resolution is
   the tui track's, per upstream module boundary. *)

module T = Codex_toml

let max_function_key = 24
let max_key_chord_strokes = 2

(* ---------- keybinding normalization ---------- *)

(* char::is_whitespace: the Unicode White_Space property
   (the same 25 codepoints as regex_lite \s in
   Codex_config_mcp.rl_is_space). *)
let is_white_space cp =
  match cp with
  | 0x09 | 0x0a | 0x0b | 0x0c | 0x0d | 0x20 | 0x85 | 0xa0 | 0x1680
  | 0x2000 | 0x2001 | 0x2002 | 0x2003 | 0x2004 | 0x2005 | 0x2006
  | 0x2007 | 0x2008 | 0x2009 | 0x200a | 0x2028 | 0x2029 | 0x202f
  | 0x205f | 0x3000 ->
      true
  | _ -> false

(* KeybindingSpec::is_literal_character (tui_keymap.rs):
   not control (Cc), not White_Space, not '-', and general
   category is not Format (Cf).  The category tables are the
   transcribed Unicode 15.1 ones in Codex_config_unicode;
   upstream's unicode-general-category crate tracks its own
   Unicode version, so codepoints whose category changed
   after 15.1 may differ. *)
let is_literal_character cp =
  cp <> 0x2d
  && (not (Codex_config_unicode.category_matches "cc" cp))
  && (not (is_white_space cp))
  && not (Codex_config_unicode.category_matches "cf" cp)

(* alias.parse::<char>(): exactly one strictly-decoded
   codepoint.  A Rust String is always valid UTF-8, so the
   invalid-byte arm is unreachable upstream; here an invalid
   or truncated sequence is simply not a literal character
   (round 42: the old byte-count approximation accepted
   C1 controls, Unicode whitespace, most Cf, and invalid
   sequences such as a lone 0xFF or an overlong form). *)
let single_codepoint s =
  if s = "" then None
  else
    match T.utf8_decode_at s 0 with
    | Some (width, cp) when width = String.length s -> Some cp
    | _ -> None

(* Rust u8 FromStr: an optional leading '+', then one or
   more ASCII digits, value at most 255.  No sign '-', no
   underscores, no radix prefixes (OCaml int_of_string
   accepted "0x1" and "1_0" as function keys). *)
let parse_u8 s =
  let len = String.length s in
  let start = if len > 0 && s.[0] = '+' then 1 else 0 in
  if start >= len then None
  else
    let rec go i acc =
      if i >= len then Some acc
      else
        let c = s.[i] in
        if c < '0' || c > '9' then None
        else
          let acc = (acc * 10) + (Char.code c - Char.code '0') in
          if acc > 255 then None else go (i + 1) acc
    in
    go start 0

(* str::trim / split_whitespace over White_Space codepoints.
   Invalid bytes (unreachable in a Rust String) count as
   ordinary non-whitespace bytes of width 1. *)
let decode_step s i =
  match T.utf8_decode_at s i with
  | Some (width, cp) -> (width, Some cp)
  | None -> (1, None)

let trim_white_space s =
  let len = String.length s in
  let rec first i =
    if i >= len then len
    else
      let width, cp = decode_step s i in
      match cp with
      | Some cp when is_white_space cp -> first (i + width)
      | _ -> i
  in
  let lo = first 0 in
  let rec last i stop =
    if i >= len then stop
    else
      let width, cp = decode_step s i in
      match cp with
      | Some cp when is_white_space cp -> last (i + width) stop
      | _ -> last (i + width) (i + width)
  in
  let hi = last lo lo in
  String.sub s lo (hi - lo)

let split_white_space s =
  let len = String.length s in
  let rec go i start acc =
    if i >= len then
      List.rev
        (match start with
        | Some lo -> String.sub s lo (len - lo) :: acc
        | None -> acc)
    else
      let width, cp = decode_step s i in
      match cp with
      | Some cp when is_white_space cp ->
          go (i + width) None
            (match start with
            | Some lo -> String.sub s lo (i - lo) :: acc
            | None -> acc)
      | _ -> go (i + width) (match start with Some _ -> start | None -> Some i) acc
  in
  go 0 None []

let normalize_key_name key original =
  let alias =
    match key with
    | "escape" -> "esc"
    | "return" -> "enter"
    | "spacebar" -> "space"
    | "pgup" | "pageup" -> "page-up"
    | "pgdn" | "pagedown" -> "page-down"
    | "del" -> "delete"
    | other -> other
  in
  let named =
    [
      "enter";
      "tab";
      "backspace";
      "esc";
      "delete";
      "up";
      "down";
      "left";
      "right";
      "home";
      "end";
      "page-up";
      "page-down";
      "space";
      "minus";
    ]
  in
  (* upstream order: literal character, then named keys,
     then f1..f24; a formatting/control/whitespace single
     character falls through to the same long unknown-key
     error as any other unknown key (the short form an
     earlier round emitted for Cf was not upstream) *)
  match single_codepoint alias with
  | Some cp when is_literal_character cp -> Ok alias
  | _ ->
      if List.mem alias named then Ok alias
      else if
        String.length alias >= 2
        && alias.[0] = 'f'
        &&
        match parse_u8 (String.sub alias 1 (String.length alias - 1)) with
        | Some n -> n >= 1 && n <= max_function_key
        | None -> false
      then Ok alias
      else
        Error
          (Printf.sprintf
             "unknown key `%s` in keybinding `%s`. Use a printable \
              character (for example `a`), function keys (`f1`-`f24`), or \
              one of: enter, tab, backspace, esc, delete, arrows, \
              home/end, page-up/page-down, space, minus.\n\
              See the Codex keymap documentation for supported actions \
              and examples."
             key original)

let is_modifier_segment = function
  | "ctrl" | "control" | "alt" | "option" | "shift" | "super" | "cmd"
  | "command" ->
      true
  | _ -> false

let canonical_modifier = function
  | "ctrl" | "control" -> Some "ctrl"
  | "alt" | "option" -> Some "alt"
  | "shift" -> Some "shift"
  | "super" | "cmd" | "command" -> Some "super"
  | _ -> None

let normalize_keybinding_stroke raw =
  let trimmed = trim_white_space raw in
  if trimmed = "" then
    Error
      "keybinding cannot be empty. Use values like `ctrl-a` or \
       `shift-enter`.\n\
       See the Codex keymap documentation for supported actions and \
       examples."
  else
    let lower = String.lowercase_ascii trimmed in
    (* a lone literal '-' is the minus key via alias handling upstream;
       segments split on '-' *)
    (* upstream filters empty segments: "ctrl-" is missing-key,
       "-" alone has no segments and is invalid *)
    let segments =
      String.split_on_char '-' lower |> List.filter (fun s -> s <> "")
    in
    if segments = [] then
      Error
        (Printf.sprintf
           "invalid keybinding `%s`. Use values like `ctrl-a`, \
            `shift-enter`, or `page-down`."
           raw)
    else
      let rec take_modifiers mods = function
        | segment :: rest -> (
            match canonical_modifier segment with
            | Some canonical ->
                if List.mem canonical mods then
                  Error
                    (Printf.sprintf
                       "duplicate modifier in keybinding `%s`. Use each \
                        modifier at most once."
                       raw)
                else take_modifiers (canonical :: mods) rest
            | None -> Ok (mods, segment :: rest))
        | [] -> Ok (mods, [])
      in
      match take_modifiers [] segments with
      | Error e -> Error e
      | Ok (_, []) ->
          Error
            (Printf.sprintf
               "missing key in keybinding `%s`. Add a key name like `a`, \
                `enter`, or `page-down`."
               raw)
      | Ok (mods, key_segments) ->
          if List.exists is_modifier_segment key_segments then
            Error
              (Printf.sprintf
                 "invalid keybinding `%s`: modifiers must come before the \
                  key (for example `ctrl-a`)."
                 raw)
          else
            let key_text = String.concat "-" key_segments in
            (match normalize_key_name key_text raw with
            | Error e -> Error e
            | Ok key ->
                let ordered =
                  List.filter
                    (fun m -> List.mem m mods)
                    [ "ctrl"; "alt"; "shift"; "super" ]
                in
                Ok (String.concat "-" (ordered @ [ key ])))

let normalize_keybinding_spec raw =
  (* raw.split_whitespace(): Unicode White_Space runs *)
  let strokes = split_white_space raw in
  if List.length strokes > max_key_chord_strokes then
    Error
      (Printf.sprintf
         "invalid keybinding `%s`: key chords may contain at most %d \
          strokes (for example `ctrl-x ctrl-s`)."
         raw max_key_chord_strokes)
  else
    match strokes with
    | [] -> normalize_keybinding_stroke raw
    | first :: rest
      when String.lowercase_ascii first = "leader" -> (
        match rest with
        | [ completion ] -> (
            match normalize_keybinding_stroke completion with
            | Ok normalized -> Ok ("leader " ^ normalized)
            | Error e -> Error e)
        | _ ->
            Error
              (Printf.sprintf
                 "invalid keybinding `%s`: `leader` must be followed by \
                  one key (for example `leader c`)."
                 raw))
    | _ ->
        let rec go acc = function
          | [] -> Ok (String.concat " " (List.rev acc))
          | stroke :: rest -> (
              match normalize_keybinding_stroke stroke with
              | Ok normalized -> go (normalized :: acc) rest
              | Error e -> Error e)
        in
        go [] strokes

type keybindings_spec = One of string | Many of string list

let keybindings_specs = function One s -> [ s ] | Many xs -> xs

let decode_keybindings value =
  match value with
  | T.String s -> (
      match normalize_keybinding_spec s with
      | Ok normalized -> Ok (One normalized)
      | Error e -> Error e)
  | T.Array xs ->
      let rec go acc = function
        | [] -> Ok (Many (List.rev acc))
        | T.String s :: rest -> (
            match normalize_keybinding_spec s with
            | Ok normalized -> go (normalized :: acc) rest
            | Error e -> Error e)
        | v :: _ ->
            Error
              (Printf.sprintf
                 "invalid type: %s, expected a keybinding string or a list \
                  of keybinding strings"
                 (T.unexpected v))
      in
      go [] xs
  | v ->
      Error
        (Printf.sprintf
           "invalid type: %s, expected a keybinding string or a list of \
            keybinding strings"
           (T.unexpected v))

(* contexts: (config key, upstream struct) *)
let keymap_contexts =
  [
    ("global", "TuiGlobalKeymap");
    ("chat", "TuiChatKeymap");
    ("composer", "TuiComposerKeymap");
    ("editor", "TuiEditorKeymap");
    ("vim_normal", "TuiVimNormalKeymap");
    ("vim_operator", "TuiVimOperatorKeymap");
    ("vim_search", "TuiVimSearchKeymap");
    ("vim_text_object", "TuiVimTextObjectKeymap");
    ("pager", "TuiPagerKeymap");
    ("list", "TuiListKeymap");
    ("agents", "TuiAgentsKeymap");
    ("approval", "TuiApprovalKeymap");
  ]

let keymap_actions context =
  match List.assoc_opt context keymap_contexts with
  | Some struct_name -> Codex_config_upstream_surface_inventory.struct_field_names struct_name
  | None -> []

let total_keymap_actions =
  List.fold_left
    (fun acc (context, _) -> acc + List.length (keymap_actions context))
    0 keymap_contexts

(* decode a [tui.keymap] table: context -> action -> bindings;
   unknown contexts/actions are reported (strict-config surface) *)
let decode_keymap raw =
  match raw with
  | T.Table contexts ->
      let rec go_contexts acc unknown = function
        | [] -> Ok (List.rev acc, List.rev unknown)
        | (context, T.Table actions) :: rest ->
            let known = keymap_actions context in
            if known = [] && not (List.mem_assoc context keymap_contexts)
            then go_contexts acc (context :: unknown) rest
            else
              let rec go_actions acc unknown = function
                | [] -> Ok (List.rev acc, unknown)
                | (action, value) :: rest ->
                    if not (List.mem action known) then
                      go_actions acc
                        ((context ^ "." ^ action) :: unknown)
                        rest
                    else (
                      match decode_keybindings value with
                      | Ok bindings ->
                          go_actions ((action, bindings) :: acc) unknown rest
                      | Error e ->
                          Error
                            (Printf.sprintf "%s.%s: %s" context action e))
              in
              (match go_actions [] unknown actions with
              | Ok (decoded, unknown) ->
                  go_contexts ((context, decoded) :: acc) unknown rest
              | Error e -> Error e)
        | (context, v) :: _ ->
            Error
              (Printf.sprintf
                 "invalid type: %s, expected struct for keymap context \
                  `%s`"
                 (T.unexpected v) context)
      in
      go_contexts [] [] contexts
  | v ->
      Error
        (Printf.sprintf "invalid type: %s, expected struct TuiKeymap"
           (T.unexpected v))

(* ---------- effects / rendering / mouse scroll ---------- *)

type tui_effects = {
  starfield : bool;
  shimmer : bool;
  welcome : bool;
  effort : bool;
  progress : bool;
  title : bool;
}

let default_tui_effects =
  {
    starfield = true;
    shimmer = true;
    welcome = true;
    effort = true;
    progress = true;
    title = true;
  }

let decode_tui_effects raw =
  let get key default =
    match T.get key raw with
    | Some (T.Boolean b) -> b
    | _ -> default
  in
  {
    starfield = get "starfield" true;
    shimmer = get "shimmer" true;
    welcome = get "welcome" true;
    effort = get "effort" true;
    progress = get "progress" true;
    title = get "title" true;
  }

type tui_rendering = {
  mermaid : bool;
  math : bool;
  tables : bool;
  lists : bool;
}

let default_tui_rendering =
  { mermaid = true; math = true; tables = true; lists = true }

let decode_tui_rendering raw =
  let get key =
    match T.get key raw with Some (T.Boolean b) -> b | _ -> true
  in
  {
    mermaid = get "mermaid";
    math = get "math";
    tables = get "tables";
    lists = get "lists";
  }

let validate_mouse_scroll_speed = function
  | None -> Ok None
  | Some speed ->
      if (not (Float.is_finite speed)) || speed <= 0.0 then
        Error "tui.mouse_scroll_speed must be a finite positive number"
      else Ok (Some speed)

(* ---------- workspace announcements ---------- *)

type workspace_announcement = {
  id : string;
  message : string;
  title : string option;
  button_label : string option;
}

let max_announcement_message_chars = 500
let max_announcement_label_chars = 100

let char_count s =
  let rec go i acc =
    if i >= String.length s then acc
    else if Char.code s.[i] land 0xc0 <> 0x80 then go (i + 1) (acc + 1)
    else go (i + 1) acc
  in
  go 0 0

let validate_workspace_announcements announcements =
  let rec go index seen = function
    | [] -> Ok ()
    | announcement :: rest ->
        if trim_white_space announcement.id = "" || List.mem announcement.id seen
        then
          Error
            (Printf.sprintf
               "workspace_announcements[%d].id must be nonblank and unique"
               index)
        else
          let fields =
            [
              ("message", Some announcement.message, 500);
              ("title", announcement.title, 100);
              ("button_label", announcement.button_label, 100);
            ]
          in
          let bad =
            List.find_opt
              (fun (_field, text, max_chars) ->
                match text with
                | Some text ->
                    trim_white_space text = "" || char_count text > max_chars
                | None -> false)
              fields
          in
          (match bad with
          | Some (field, _, max_chars) ->
              Error
                (Printf.sprintf
                   "workspace_announcements[%d].%s must be nonblank and at \
                    most %d characters"
                   index field max_chars)
          | None -> go (index + 1) (announcement.id :: seen) rest)
  in
  go 0 [] announcements

let tui_field_names = Codex_config_upstream_surface_inventory.struct_field_names "Tui"
