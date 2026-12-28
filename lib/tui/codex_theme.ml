(* Syntax-highlighting themes + theme picker surface.
   Upstream: codex-rs/tui/src/render/highlight.rs
   (EmbeddedThemeName parse_theme_name table, 32 names;
   adaptive default catppuccin-latte on light bg /
   catppuccin-mocha otherwise; custom themes at
   $CODEX_HOME/themes/<name>.tmTheme, validate_theme_name
   warning wording), render/model_themes.rs (ada/babbage/
   curie/cushman/dali/davinci assets), theme_picker.rs
   (WIDE_PREVIEW_MIN_WIDTH=44, PREVIEW_FALLBACK_SUBTITLE).
   ococ reuse: lib/tui_themes.ml holds opencode themes
   (surface, not carried); theme names/defaults are codex.
   Depth pass: .tmTheme plist parsing below;
   highlighting scanner in Codex_markdown. *)

let embedded_theme_names =
  [ "ansi"; "base16"; "base16-eighties-dark"; "base16-mocha-dark";
    "base16-ocean-dark"; "base16-ocean-light"; "base16-256";
    "catppuccin-frappe"; "catppuccin-latte"; "catppuccin-macchiato";
    "catppuccin-mocha"; "coldark-cold"; "coldark-dark"; "dark-neon";
    "dracula"; "github"; "gruvbox-dark"; "gruvbox-light";
    "inspired-github"; "1337"; "monokai-extended";
    "monokai-extended-bright"; "monokai-extended-light";
    "monokai-extended-origin"; "nord"; "one-half-dark"; "one-half-light";
    "solarized-dark"; "solarized-light"; "sublime-snazzy"; "two-dark";
    "zenburn" ]

let model_theme_names =
  [ "ada"; "babbage"; "curie"; "cushman"; "dali"; "davinci" ]

let is_embedded_theme name = List.mem name embedded_theme_names
let is_model_theme name = List.mem name model_theme_names

(* adaptive_default_theme_selection *)
let adaptive_default_theme_name ~terminal_bg =
  match terminal_bg with
  | Some bg when Codex_style.is_light bg -> "catppuccin-latte"
  | _ -> "catppuccin-mocha"

let custom_theme_path ~codex_home name =
  codex_home ^ "/themes/" ^ name ^ ".tmTheme"

(* validate_theme_name warning (custom theme unloadable). *)
let invalid_custom_theme_warning ~name ~path_display =
  Printf.sprintf
    "Custom theme \"%s\" at %s could not be loaded (invalid .tmTheme format). Falling back to the default theme."
    name path_display

(* theme_picker.rs constants *)
let wide_preview_min_width = 44
let wide_preview_left_inset = 2
let preview_frame_padding = 1
let preview_fallback_subtitle = "Move up/down to live preview themes"

let theme_picker ~current =
  Codex_picker.create ~title:"Select a theme"
    ~subtitle:preview_fallback_subtitle
    (List.map
       (fun name ->
         Codex_picker.item ~is_current:(name = current) name)
       embedded_theme_names)

(* --- .tmTheme parsing (render/highlight.rs custom
   themes): plist XML, extract global settings
   (background/foreground/caret/selection) and scope
   rules (scope -> foreground/fontStyle). --- *)
type tm_rule = {
  tm_scope : string;
  tm_foreground : string option;
  tm_font_style : string option;
}

type tm_theme = {
  tm_name : string option;
  tm_background : string option;
  tm_foreground : string option;
  tm_caret : string option;
  tm_selection : string option;
  tm_rules : tm_rule list;
}

let tm_extract_after text marker =
  let n = String.length text and m = String.length marker in
  let rec find i =
    if i + m > n then None
    else if String.sub text i m = marker then Some (i + m)
    else find (i + 1)
  in
  find 0

let tm_string_value text key =
  (* <key>KEY</key> ... <string>VALUE</string> *)
  match tm_extract_after text ("<key>" ^ key ^ "</key>") with
  | None -> None
  | Some pos -> (
      let rest = String.sub text pos (String.length text - pos) in
      match tm_extract_after rest "<string>" with
      | None -> None
      | Some start -> (
          match tm_extract_after rest "</string>" with
          | Some stop when stop >= start ->
              Some (String.sub rest start (stop - start))
          | _ -> None))

let parse_tm_theme text =
  if tm_extract_after text "<plist" = None then None
  else
    let rules =
      (* split on <dict> blocks that carry a scope *)
      let rec split acc s =
        match tm_extract_after s "<key>scope</key>" with
        | None -> List.rev acc
        | Some pos ->
            let rest = String.sub s pos (String.length s - pos) in
            let scope = tm_string_value s "scope" in
            let rule =
              { tm_scope = Option.value scope ~default:"";
                tm_foreground = tm_string_value rest "foreground";
                tm_font_style = tm_string_value rest "fontStyle" }
            in
            split (rule :: acc) rest
      in
      split [] text
    in
    Some
      { tm_name = tm_string_value text "name";
        tm_background = tm_string_value text "background";
        tm_foreground = tm_string_value text "foreground";
        tm_caret = tm_string_value text "caret";
        tm_selection = tm_string_value text "selection";
        tm_rules = rules }

let load_tm_theme ~codex_home name =
  let path = custom_theme_path ~codex_home name in
  try
    let ic = open_in path in
    let text = really_input_string ic (in_channel_length ic) in
    close_in ic;
    parse_tm_theme text
  with _ -> None
