(* par359: dialogs/palette/connect/model rescan vs opencode
   v2.6.6 (cli-rs dialogs/model.rs tier/unversioned, ui/select.rs
   option_row gutter, dialogs/session_list.rs status_gutter,
   feature-plugins/system/plugins.tsx gutter/footerColor, read
   as text only).

   Gaps fixed:
   - Model search tier/unversioned read Rust
     char::is_alphanumeric: a multibyte punctuation mark (em
     dash, middle dot) separates title words and drops out of
     the squashed title, and a version number before it is
     dropped. The replica counted every non-ASCII byte as a
     word character, so "Foo—Bar" had no "bar" word, "GPT—5"
     did not squash to "gpt5", and "Model 6—x" kept its 6.
   - The pixel select renderer drew the running-spinner
     sentinel ◐ literally (in feedback success off the
     highlight); it now draws the spinner frame in the row
     color, like the line renderer, and the main dialog render
     passes the live frame/animations.
   - A failed plugin's gutter x is feedback error in both
     renderers (plugins.tsx); the replica drew it
     formfield.selected / the row color. A generic gutter now
     takes the row color select.rs hands it.
   - The plugins dialog shows the spinner gutter while a
     plugin updates (ahead of the failed x) and the
     feedback-info footer color for an outdated plugin
     (plugins.tsx footerColor); the replica had neither. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par359: " ^ name)

let contains text needle =
  let n = String.length needle and len = String.length text in
  let rec go i = i + n <= len && (String.sub text i n = needle || go (i + 1)) in
  n = 0 || go 0

let fg_seq (c : Tui_theme.color) =
  Printf.sprintf "38;2;%d;%d;%d" c.r c.g c.b

let model provider_id model_id name : Tui_dialog.model_entry =
  {
    provider_id;
    provider_name = provider_id;
    model_id;
    name;
    favorite = false;
    free = false;
    detail_text = None;
    recent_rank = None;
    favorite_rank = None;
    family = None;
    variants = [];
    facts_text = "";
    deprecated = false;
  }

let search_titles models filter =
  let dialog = Tui_dialog.model_dialog models in
  let dialog = { dialog with filter } in
  Tui_dialog.visible_options dialog
  |> List.map (fun (item : Tui_dialog.item) -> item.title)

(* --- tier: em dash separates title words --- *)

let () =
  (* "Xbar" only squashes to a "bar" hit (tier 2) and lists
     first; "Foo—Bar" has a "bar" word (tier 1) and wins *)
  check "tier word after em dash"
    (search_titles
       [ model "p1" "xbar" "Xbar"; model "p1" "foobar" "Foo\u{2014}Bar" ]
       "bar"
     = [ "Foo\u{2014}Bar"; "Xbar" ]);
  (* "GPT—5" squashes to "gpt5" (tier 2); "Gptx5" is a plain
     fuzzy hit (tier 3) and lists first *)
  check "tier squash drops em dash"
    (search_titles
       [ model "p1" "gptx5" "Gptx5"; model "p1" "gpt5" "GPT\u{2014}5" ]
       "gpt5"
     = [ "GPT\u{2014}5"; "Gptx5" ]);
  (* a middle dot separates too *)
  check "tier word after middle dot"
    (search_titles
       [ model "p1" "xbar" "Xbar"; model "p1" "foobar" "Foo \u{00b7} Bar" ]
       "bar"
     = [ "Foo \u{00b7} Bar"; "Xbar" ])

(* --- unversioned: number before punctuation drops --- *)

let () =
  check "unversioned em dash"
    (Tui_dialog.model_unversioned "Model 6\u{2014}x" = "model x");
  check "unversioned em dash groups versions"
    (Tui_dialog.model_unversioned "Model 6\u{2014}x"
     = Tui_dialog.model_unversioned "Model 7\u{2014}x");
  check "unversioned plain version"
    (Tui_dialog.model_unversioned "GPT-6.2 Sol" = "gpt sol");
  check "unversioned size kept"
    (Tui_dialog.model_unversioned "gpt-oss-20b" = "gpt oss 20b")

(* --- gutter rendering: spinner sentinel, failed x, row color --- *)

let dialog_of items =
  Tui_dialog.create ~kind:Tui_dialog.Commands ~title:"Pick"
    ~title_placeholder:"Search" items

let () =
  let theme = Tui_theme.default in
  let dialog =
    dialog_of
      [
        Tui_dialog.make_item ~value:"a" ~title:"Alpha" ();
        Tui_dialog.make_item ~value:"b" ~title:"Beta"
          ~gutter:"\u{25d0}" ();
        Tui_dialog.make_item ~value:"c" ~title:"Gamma" ~gutter:"x" ();
      ]
  in
  (* pixel renderer: spinner frame, never the sentinel *)
  let pixel =
    Tui_pixel.select_image ~theme ~width:80 ~height:40 ~frame:1 dialog
    |> Tui_notty.render_to_string ~cap:Notty.Cap.ansi ~width:80
         ~height:40
  in
  check "pixel spinner glyph" (contains pixel "\u{2819}");
  check "pixel no sentinel" (not (contains pixel "\u{25d0}"));
  let pixel_off =
    Tui_pixel.select_image ~theme ~width:80 ~height:40 ~frame:1
      ~animations:false dialog
    |> Tui_notty.render_to_string ~width:80 ~height:40
  in
  check "pixel spinner animations off" (contains pixel_off "\u{22ef}");
  (* the failed x is feedback error in both renderers, and the
     spinner does not take the success color *)
  let error = fg_seq theme.text_feedback_error.base in
  let success = fg_seq theme.text_feedback_success.base in
  check "pixel x error color" (contains pixel error);
  check "pixel spinner not success" (not (contains pixel success));
  let lines =
    Tui_dialog.render ~color:true ~width:80 ~height:40 dialog
  in
  check "lines x error color" (contains lines error);
  check "lines spinner not success" (not (contains lines success))

(* --- footer_info: outdated plugin footer color --- *)

let () =
  let theme = Tui_theme.default in
  let dialog =
    dialog_of
      [
        Tui_dialog.make_item ~value:"a" ~title:"Alpha" ();
        Tui_dialog.make_item ~value:"b" ~title:"Beta"
          ~footer:"update available" ~footer_info:true ();
      ]
  in
  let info = fg_seq theme.text_feedback_info.base in
  let lines =
    Tui_dialog.render ~color:true ~width:80 ~height:40 dialog
  in
  check "lines footer info color" (contains lines info);
  let pixel =
    Tui_pixel.select_image ~theme ~width:80 ~height:40 dialog
    |> Tui_notty.render_to_string ~cap:Notty.Cap.ansi ~width:80
         ~height:40
  in
  check "pixel footer info color" (contains pixel info);
