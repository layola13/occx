(* Syntax highlighting theme surface and guardrails.
   Upstream: render/highlight.rs lines 1-805 (44 residual
   declarations; the two cfg(test) TEST_THEME statics stay
   registered) at 52baeae.  The syntect/two_face grammar
   and theme bundles are host registries: custom themes,
   model themes, the syntax catalog and the per-line
   highlighter are supplied by the host, while singleton
   lifecycle, name resolution order, alpha decoding,
   wording and guardrail constants follow upstream.
   ococ overlap: tui_theme / tui_message code-block shapes;
   theme names and alpha semantics are codex. *)

type color =
  | Black
  | Red
  | Green
  | Yellow
  | Blue
  | Magenta
  | Cyan
  | Gray
  | Indexed of int
  | Rgb of int * int * int

type syntect_color = { r : int; g : int; b : int; a : int }

type syntect_style = {
  foreground : syntect_color;
  background : syntect_color option;
  bold : bool;
  italic : bool;
  underline : bool;
}

type style = { fg : color option; bold : bool }

let style_default = { fg = None; bold = false }

type span = { text : string; span_style : style }
type line = span list

let span_raw text = { text; span_style = style_default }
let span_styled text span_style = { text; span_style }

(* A theme is its name plus the scope foreground/background
   entries the host bundle provides; scope lookup is exact
   match in declaration order, mirroring style_mod_for_stack
   for the single-scope queries this file makes. *)
type theme = {
  theme_name : string;
  scope_foregrounds : (string * syntect_color) list;
  scope_backgrounds : (string * syntect_color) list;
}

let theme_named theme_name =
  { theme_name; scope_foregrounds = []; scope_backgrounds = [] }

(* -- Global singletons (SYNTAX_SET, THEME, THEME_REVISION,
      THEME_OVERRIDE, CODEX_HOME) -- *)

let syntax_set_loaded = ref false
let active_theme : theme option ref = ref None
let theme_revision = ref 0
let theme_override : string option option ref = ref None
let codex_home_state : string option option ref = ref None

(* Host registries standing in for the two_face bundles and
   the on-disk .tmTheme parser. *)
let custom_theme_registry : (string * theme) list ref = ref []
let model_theme_registry : (string * theme) list ref = ref []

type syntax_entry = {
  syntax_name : string;
  syntax_tokens : string list;
  syntax_extensions : string list;
}

let syntax_catalog : syntax_entry list ref = ref []

let line_highlighter :
    (string -> string -> (syntect_style * string) list option) ref =
  ref (fun _lang _line -> None)

let default_bg_is_light : bool option ref = ref None

(* Syntect/bat encode ANSI palette semantics in alpha:
   a=0 => indexed ANSI palette via RGB payload,
   a=1 => terminal default. *)
let ansi_alpha_index = 0x00
let ansi_alpha_default = 0x01
let opaque_alpha = 0xFF

let syntax_set () =
  syntax_set_loaded := true;
  !syntax_catalog

let custom_theme_path name home = home ^ "/themes/" ^ name ^ ".tmTheme"

let load_custom_theme name home =
  (* ThemeSet::get_theme parses the .tmTheme plist; the host
     registry carries already-parsed themes keyed by path. *)
  List.assoc_opt (custom_theme_path name home) !custom_theme_registry

let parse_theme_name = function
  | "ansi" -> Some "Ansi"
  | "base16" -> Some "Base16"
  | "base16-eighties-dark" -> Some "Base16EightiesDark"
  | "base16-mocha-dark" -> Some "Base16MochaDark"
  | "base16-ocean-dark" -> Some "Base16OceanDark"
  | "base16-ocean-light" -> Some "Base16OceanLight"
  | "base16-256" -> Some "Base16_256"
  | "catppuccin-frappe" -> Some "CatppuccinFrappe"
  | "catppuccin-latte" -> Some "CatppuccinLatte"
  | "catppuccin-macchiato" -> Some "CatppuccinMacchiato"
  | "catppuccin-mocha" -> Some "CatppuccinMocha"
  | "coldark-cold" -> Some "ColdarkCold"
  | "coldark-dark" -> Some "ColdarkDark"
  | "dark-neon" -> Some "DarkNeon"
  | "dracula" -> Some "Dracula"
  | "github" -> Some "Github"
  | "gruvbox-dark" -> Some "GruvboxDark"
  | "gruvbox-light" -> Some "GruvboxLight"
  | "inspired-github" -> Some "InspiredGithub"
  | "1337" -> Some "Leet"
  | "monokai-extended" -> Some "MonokaiExtended"
  | "monokai-extended-bright" -> Some "MonokaiExtendedBright"
  | "monokai-extended-light" -> Some "MonokaiExtendedLight"
  | "monokai-extended-origin" -> Some "MonokaiExtendedOrigin"
  | "nord" -> Some "Nord"
  | "one-half-dark" -> Some "OneHalfDark"
  | "one-half-light" -> Some "OneHalfLight"
  | "solarized-dark" -> Some "SolarizedDark"
  | "solarized-light" -> Some "SolarizedLight"
  | "sublime-snazzy" -> Some "SublimeSnazzy"
  | "two-dark" -> Some "TwoDark"
  | "zenburn" -> Some "Zenburn"
  | _ -> None

let embedded_theme name =
  match parse_theme_name name with
  | Some _ -> Some (theme_named name)
  | None -> None

let file_may_exist path =
  (* try_exists().unwrap_or(true): only a definite absence
     counts as missing. *)
  try Sys.file_exists path with _ -> true

let resolve_theme_by_name name home =
  match embedded_theme name with
  | Some _ as found -> found
  | None -> (
      match home with
      | Some home when file_may_exist (custom_theme_path name home) -> (
          match load_custom_theme name home with
          | Some _ as found -> found
          | None -> List.assoc_opt name !model_theme_registry)
      | _ -> List.assoc_opt name !model_theme_registry)

let validate_theme_name name home =
  match name with
  | None -> None
  | Some name ->
      let display =
        match home with
        | Some home -> custom_theme_path name home
        | None -> "$CODEX_HOME/themes/" ^ name ^ ".tmTheme"
      in
      if resolve_theme_by_name name home <> None then None
      else
        let custom_exists =
          match home with
          | Some home -> file_may_exist (custom_theme_path name home)
          | None -> false
        in
        if custom_exists then
          Some
            (Printf.sprintf
               "Custom theme \"%s\" at %s could not be loaded \
                (invalid .tmTheme format). Falling back to the \
                default theme."
               name display)
        else
          Some
            (Printf.sprintf
               "Theme \"%s\" not found. Using the default theme. \
                To use a custom theme, place a .tmTheme file at %s."
               name display)

let adaptive_default_theme_selection () =
  match !default_bg_is_light with
  | Some true -> ("CatppuccinLatte", "catppuccin-latte")
  | _ -> ("CatppuccinMocha", "catppuccin-mocha")

let adaptive_default_embedded_theme_name () =
  fst (adaptive_default_theme_selection ())

let adaptive_default_theme_name () =
  snd (adaptive_default_theme_selection ())

let resolve_theme_with_override name home =
  let resolved =
    match name with
    | Some name -> resolve_theme_by_name name home
    | None -> None
  in
  match resolved with
  | Some theme -> theme
  | None -> theme_named (adaptive_default_theme_name ())

let build_default_theme () =
  let name =
    match !theme_override with Some name -> name | None -> None
  in
  let home =
    match !codex_home_state with Some home -> home | None -> None
  in
  resolve_theme_with_override name home

let theme_lock () =
  match !active_theme with
  | Some theme -> theme
  | None ->
      let theme = build_default_theme () in
      active_theme := Some theme;
      theme

let set_syntax_theme theme =
  active_theme := Some theme;
  theme_revision := !theme_revision + 1

let syntax_theme_revision () = !theme_revision

let current_syntax_theme () = theme_lock ()

let with_syntax_theme f = f (theme_lock ())

let set_theme_override name home =
  let warning = validate_theme_name name home in
  let override_set_ok = !theme_override = None in
  if override_set_ok then theme_override := Some name;
  let home_set_ok = !codex_home_state = None in
  if home_set_ok then codex_home_state := Some home;
  let initialized = !active_theme <> None in
  if initialized then
    set_syntax_theme (resolve_theme_with_override name home);
  (* A second call leaves the OnceLock values unchanged and
     only logs a debug breadcrumb upstream. *)
  warning

(* -- Diff scope backgrounds -- *)

type diff_scope_background =
  | Rgb_background of int * int * int
  | Terminal_default

type diff_scope_backgrounds = {
  inserted : diff_scope_background option;
  deleted : diff_scope_background option;
}

let scope_background theme scope_name =
  match List.assoc_opt scope_name theme.scope_backgrounds with
  | None -> None
  | Some bg ->
      Some
        (if bg.a = ansi_alpha_default then Terminal_default
         else Rgb_background (bg.r, bg.g, bg.b))

let diff_scope_backgrounds_for_theme theme =
  let first_some a b = match a with Some _ -> a | None -> b in
  { inserted =
      first_some
        (scope_background theme "markup.inserted")
        (scope_background theme "diff.inserted");
    deleted =
      first_some
        (scope_background theme "markup.deleted")
        (scope_background theme "diff.deleted") }

let diff_scope_backgrounds () =
  diff_scope_backgrounds_for_theme (current_syntax_theme ())

let inline_code_scopes =
  [ "markup.inline.raw.string.markdown"; "markup.raw.inline.markdown" ]

(* -- Style conversion (syntect -> ratatui) -- *)

let ansi_palette_color = function
  | 0x00 -> Black
  | 0x01 -> Red
  | 0x02 -> Green
  | 0x03 -> Yellow
  | 0x04 -> Blue
  | 0x05 -> Magenta
  | 0x06 -> Cyan
  | 0x07 -> Gray
  | n -> Indexed n

let convert_syntect_color color =
  if color.a = ansi_alpha_index then Some (ansi_palette_color color.r)
  else if color.a = ansi_alpha_default then None
  else Some (Rgb (color.r, color.g, color.b))

let convert_style syn_style =
  (* Background intentionally skipped; italic and underline
     intentionally skipped. *)
  { fg = convert_syntect_color syn_style.foreground;
    bold = syn_style.bold }

let foreground_color_for_scopes theme scope_names =
  let rec go = function
    | [] -> None
    | scope_name :: rest -> (
        match List.assoc_opt scope_name theme.scope_foregrounds with
        | Some fg -> (
            match convert_syntect_color fg with
            | Some _ as found -> found
            | None -> go rest)
        | None -> go rest)
  in
  go scope_names

let foreground_style_for_scopes_with_theme theme scope_names =
  match foreground_color_for_scopes theme scope_names with
  | Some fg -> Some { fg = Some fg; bold = false }
  | None -> None

let foreground_style_for_scopes scope_names =
  foreground_style_for_scopes_with_theme
    (current_syntax_theme ()) scope_names

let configured_theme_name () =
  let persisted =
    match !theme_override with
    | Some (Some name) ->
        let home =
          match !codex_home_state with
          | Some home -> home
          | None -> None
        in
        if resolve_theme_by_name name home <> None then Some name
        else None
    | _ -> None
  in
  match persisted with
  | Some name -> name
  | None -> adaptive_default_theme_name ()

(* -- Theme listing -- *)

type theme_entry = { entry_name : string; is_custom : bool }

let builtin_theme_names =
  [ "1337"; "ansi"; "base16"; "base16-256";
    "base16-eighties-dark"; "base16-mocha-dark";
    "base16-ocean-dark"; "base16-ocean-light";
    "catppuccin-frappe"; "catppuccin-latte";
    "catppuccin-macchiato"; "catppuccin-mocha";
    "coldark-cold"; "coldark-dark"; "dark-neon"; "dracula";
    "github"; "gruvbox-dark"; "gruvbox-light";
    "inspired-github"; "monokai-extended";
    "monokai-extended-bright"; "monokai-extended-light";
    "monokai-extended-origin"; "nord"; "one-half-dark";
    "one-half-light"; "solarized-dark"; "solarized-light";
    "sublime-snazzy"; "two-dark"; "zenburn" ]

let list_available_themes home =
  let entries =
    ref
      (List.map
         (fun name -> { entry_name = name; is_custom = false })
         builtin_theme_names)
  in
  let known name =
    List.exists (fun e -> e.entry_name = name) !entries
  in
  (match home with
   | Some home ->
       let themes_dir = home ^ "/themes" in
       (match Sys.readdir themes_dir with
        | files ->
            Array.iter
              (fun file ->
                if Filename.check_suffix file ".tmTheme" then
                  let stem = Filename.chop_suffix file ".tmTheme" in
                  let path = themes_dir ^ "/" ^ file in
                  let is_valid =
                    List.mem_assoc path !custom_theme_registry
                  in
                  if is_valid && not (known stem) then
                    entries :=
                      !entries
                      @ [ { entry_name = stem; is_custom = true } ])
              files
        | exception _ -> ())
   | None -> ());
  List.iter
    (fun (name, _) ->
      if
        (not (known name))
        && resolve_theme_by_name name home <> None
      then
        let is_custom =
          match home with
          | Some home ->
              Sys.file_exists (custom_theme_path name home)
          | None -> false
        in
        entries :=
          !entries @ [ { entry_name = name; is_custom } ])
    !model_theme_registry;
  List.sort
    (fun a b ->
      compare
        (String.lowercase_ascii a.entry_name, a.entry_name)
        (String.lowercase_ascii b.entry_name, b.entry_name))
    !entries

(* -- Syntax lookup -- *)

let find_syntax lang =
  let _ = syntax_set () in
  let normalized = String.lowercase_ascii lang in
  let patched =
    match normalized with
    | "csharp" | "c-sharp" -> "c#"
    | "cu" | "cuh" -> "cpp"
    | "cppm" | "cxxm" | "ixx" -> "cpp"
    | "golang" -> "go"
    | "python3" -> "python"
    | "shell" -> "bash"
    | _ -> lang
  in
  let catalog = !syntax_catalog in
  let by_token =
    List.find_opt
      (fun e ->
        List.exists
          (fun token ->
            String.lowercase_ascii token
            = String.lowercase_ascii patched)
          e.syntax_tokens)
      catalog
  in
  let by_name =
    List.find_opt (fun e -> e.syntax_name = patched) catalog
  in
  let by_name_ci =
    let lower = String.lowercase_ascii patched in
    List.find_opt
      (fun e -> String.lowercase_ascii e.syntax_name = lower)
      catalog
  in
  let by_extension =
    List.find_opt
      (fun e -> List.mem lang e.syntax_extensions)
      catalog
  in
  match by_token with
  | Some _ as found -> found
  | None -> (
      match by_name with
      | Some _ as found -> found
      | None -> (
          match by_name_ci with
          | Some _ as found -> found
          | None -> by_extension))

(* -- Guardrails -- *)

let max_highlight_bytes = 512 * 1024
let max_highlight_lines = 10_000
let max_highlight_line_bytes = 4 * 1024
let max_shell_token_bytes = 256

let exceeds_highlight_limits total_bytes total_lines =
  total_bytes > max_highlight_bytes
  || total_lines > max_highlight_lines

let split_lines code =
  (* Rust str::lines: no phantom trailing empty element. *)
  if code = "" then []
  else
    let parts = String.split_on_char '\n' code in
    let parts =
      match List.rev parts with
      | "" :: rest when code.[String.length code - 1] = '\n' ->
          List.rev rest
      | _ -> parts
    in
    List.map
      (fun part ->
        let len = String.length part in
        if len > 0 && part.[len - 1] = '\r' then
          String.sub part 0 (len - 1)
        else part)
      parts

let lines_with_endings code =
  let rec go start acc =
    if start >= String.length code then List.rev acc
    else
      match String.index_from_opt code start '\n' with
      | Some idx ->
          go (idx + 1)
            (String.sub code start (idx + 1 - start) :: acc)
      | None ->
          List.rev
            (String.sub code start (String.length code - start)
             :: acc)
  in
  go 0 []

let trim_line_ending text =
  let len = ref (String.length text) in
  while
    !len > 0 && (text.[!len - 1] = '\n' || text.[!len - 1] = '\r')
  do
    decr len
  done;
  String.sub text 0 !len

let highlighted_line_spans ranges =
  let spans =
    List.filter_map
      (fun (style, text) ->
        let text = trim_line_ending text in
        if text = "" then None
        else Some (span_styled text (convert_style style)))
      ranges
  in
  if spans = [] then [ span_raw "" ] else spans

let highlight_to_line_spans_with_theme code lang _theme max_lines =
  if code = "" then None
  else
    let lines = split_lines code in
    if
      String.length code > max_highlight_bytes
      || List.length lines > max_highlight_lines
      || List.exists
           (fun line -> String.length line > max_highlight_line_bytes)
           lines
    then None
    else
      match find_syntax lang with
      | None -> None
      | Some _syntax ->
          let rec take n = function
            | [] -> []
            | _ when n <= 0 -> []
            | x :: rest -> x :: take (n - 1) rest
          in
          let rec go = function
            | [] -> Some []
            | line :: rest -> (
                match !line_highlighter lang line with
                | None -> None
                | Some ranges -> (
                    match go rest with
                    | None -> None
                    | Some tail ->
                        Some (highlighted_line_spans ranges :: tail)))
          in
          go (take max_lines (lines_with_endings code))

let highlight_code_prefix code lang max_lines =
  with_syntax_theme (fun theme ->
      highlight_to_line_spans_with_theme code lang theme max_lines)

let highlight_code_to_styled_spans code lang =
  highlight_code_prefix code lang max_highlight_lines

let highlight_code_to_lines code lang =
  match highlight_code_to_styled_spans code lang with
  | Some line_spans -> line_spans
  | None ->
      let result =
        List.map (fun l -> [ span_raw l ]) (split_lines code)
      in
      if result = [] then [ [ span_raw "" ] ] else result

let split_ascii_whitespace text =
  let is_space c =
    c = ' ' || c = '\t' || c = '\n' || c = '\r' || c = '\x0c'
  in
  let len = String.length text in
  let rec skip i =
    if i < len && is_space text.[i] then skip (i + 1) else i
  in
  let rec take i =
    if i < len && not (is_space text.[i]) then take (i + 1) else i
  in
  let rec go i acc =
    let start = skip i in
    if start >= len then List.rev acc
    else
      let stop = take start in
      go stop (String.sub text start (stop - start) :: acc)
  in
  go 0 []

let highlight_bash_to_lines script =
  if
    List.exists
      (fun token -> String.length token > max_shell_token_bytes)
      (split_ascii_whitespace script)
  then List.map (fun l -> [ span_raw l ]) (split_lines script)
  else highlight_code_to_lines script "bash"
