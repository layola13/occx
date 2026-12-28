open Ocaml_opencode_lib

(* /model highlight: the v2.6.6 default "opencode" theme
   (assets/v2/opencode.json) selection is $hue.interactive.600
   behind $text.base; classic keeps the orange primary. *)
let rgb (c : Tui_theme.color) = (c.r, c.g, c.b)

let contains haystack needle =
  let rec go i =
    i + String.length needle <= String.length haystack
    && (String.sub haystack i (String.length needle) = needle || go (i + 1))
  in
  go 0

let entry id name : Tui_dialog.model_entry =
  {
    provider_id = "opencode";
    provider_name = "OpenCode";
    model_id = id;
    name;
    favorite = false;
    free = true;
    detail_text = None;
    recent_rank = None;
    favorite_rank = None; family = None; variants = []; facts_text = ""; deprecated = false;
  }

let () =
  let dark = Tui_theme.default in
  assert (rgb dark.background_action_primary.focused = (0x23, 0x34, 0x4b));
  assert (rgb dark.text_action_primary.focused = (0xff, 0xff, 0xff));
  assert (rgb dark.text_action_primary.selected = (0x76, 0x99, 0xfe));
  assert (rgb dark.text_formfield.focused = (0x76, 0x99, 0xfe));
  assert (rgb dark.background_selection = (0x23, 0x34, 0x4b));
  let light = Tui_theme.opencode_light in
  assert (rgb light.background_action_primary.focused = (0xd3, 0xdd, 0xf8));
  assert (rgb light.text_action_primary.focused = (0x10, 0x10, 0x10));
  (* registry default name resolves to the same selection *)
  (match
     Tui_themes.resolve Tui_themes.empty_registry "opencode" Tui_theme.Dark
   with
  | Ok theme ->
      assert (rgb theme.background_action_primary.focused = (0x23, 0x34, 0x4b))
  | Error message -> failwith message);
  (match
     Tui_themes.resolve Tui_themes.empty_registry "opencode-classic"
       Tui_theme.Dark
   with
  | Ok theme ->
      assert (rgb theme.background_action_primary.focused = (0xfa, 0xb2, 0x83))
  | Error message -> failwith message);
  (* rendered /model dialog: active row interactive.600 bg, text fg *)
  let dialog =
    Tui_dialog.model_dialog ~theme:dark ~connected:true
      [ entry "a" "A"; entry "b" "B" ]
  in
  let rendered =
    String.concat "\n" (Tui_dialog.render_lines ~width:80 ~height:24 dialog)
  in
  assert (contains rendered "48;2;35;52;75");
  assert (contains rendered "38;2;255;255;255");
  print_endline "test_color2 ok"
