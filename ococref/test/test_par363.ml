(* par363: dialogs/palette/connect/model rescan vs opencode
   v2.6.6 (ui/select.rs filter_changed/register_layer,
   dialogs/free_models.rs, ui/dialog.rs header,
   dialogs/model.rs empty view, read as text only).

   Gaps fixed:
   - A filter with no match kept no selection: the replica
     reset the selected index to 0, so clearing the filter
     landed on the top row. select.rs filter_changed moves to
     the first row only when a row matches; with no match the
     index stands and options_changed reconciles back to it
     when the filter clears. dialog.select.end on an empty
     list likewise does nothing instead of resetting to 0.
   - The free-models picker was recognized by its English
     title, so under a translated locale its search read the
     connected catalog keys (provider name/id) instead of
     free_models.rs's title-only search.
   - An empty header description drew a blank row under the
     title; ui/dialog.rs header filters it out.
   - The discovering model list's empty view is a Spinner
     (glyph, gap, "Loading models…"); the replica drew the
     label alone. The no-match text keeps no spinner. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par363: " ^ name)

let contains text needle =
  let n = String.length needle and len = String.length text in
  let rec go i = i + n <= len && (String.sub text i n = needle || go (i + 1)) in
  n = 0 || go 0

let model provider_id model_id name free : Tui_dialog.model_entry =
  {
    provider_id;
    provider_name = provider_id;
    model_id;
    name;
    favorite = false;
    free;
    detail_text = None;
    recent_rank = None;
    favorite_rank = None;
    family = None;
    variants = [];
    facts_text = "";
    deprecated = false;
  }

(* --- no-match filter keeps the selected index --- *)

let () =
  let dialog =
    Tui_dialog.create ~kind:Tui_dialog.Commands ~title:"Pick"
      ~title_placeholder:"Search"
      (List.map
         (fun title ->
           Tui_dialog.make_item ~value:title ~title ())
         [ "Alpha"; "Beta"; "Gamma"; "Delta"; "Epsilon" ])
  in
  let dialog = { dialog with selected = 3 } in
  let no_match = Tui_dialog.with_filter dialog "zzz" in
  check "no match keeps index" (no_match.selected = 3);
  check "no match is empty" (Tui_dialog.visible_options no_match = []);
  let cleared = Tui_dialog.with_filter no_match "" in
  check "clear reconciles to kept index" (cleared.selected = 3);
  let matched = Tui_dialog.with_filter dialog "beta" in
  check "match moves to first" (matched.selected = 0);
  (* End on the empty list does nothing; Home still goes to 0 *)
  let ended, _ = Tui_dialog.step no_match Tui_dialog.End in
  check "end on empty stands" (ended.selected = 3);
  let homed, _ = Tui_dialog.step no_match Tui_dialog.Home in
  check "home on empty is 0" (homed.selected = 0)

(* --- free models search stays title-only under i18n --- *)

let () =
  check "set zh" (I18n.set_locale "zh");
  let dialog =
    Tui_dialog.model_dialog ~connected:false
      [
        model "acme" "zebra-one" "Zebra One" true;
        model "acme" "plain" "Plain" true;
      ]
  in
  check "free title translated" (dialog.title <> "Free models");
  let titles filter =
    Tui_dialog.visible_options { dialog with filter }
    |> List.map (fun (item : Tui_dialog.item) -> item.title)
  in
  check "free search ignores provider" (titles "acme" = []);
  check "free search reads title" (titles "zebra" = [ "Zebra One" ]);
  check "restore en" (I18n.set_locale "en")

(* --- empty header description draws no row --- *)

let () =
  let dialog description =
    Tui_dialog.create ~kind:Tui_dialog.Commands ~title:"Pick"
      ~title_placeholder:"Search" ?description
      [ Tui_dialog.make_item ~value:"a" ~title:"Alpha" () ]
  in
  let header_height dialog =
    (Tui_dialog.layout ~width:80 ~height:40 dialog).header_height
  in
  check "no description header"
    (header_height (dialog None) = 3);
  check "empty description header"
    (header_height (dialog (Some "")) = 3);
  check "description header"
    (header_height (dialog (Some "hello")) = 4)

(* --- discovering empty view spinner --- *)

let () =
  let dialog =
    Tui_dialog.model_dialog ~connected:true
      ~integration_id:"acme" ~discovering:true []
  in
  let lines =
    Tui_dialog.render_lines ~width:80 ~height:40 dialog
    |> String.concat "\n"
  in
  check "spinner glyph and label"
    (contains lines "\u{280b} Loading models\u{2026}");
  let still =
    Tui_dialog.render_lines ~animations:false ~width:80 ~height:40
      dialog
    |> String.concat "\n"
  in
  check "spinner still glyph"
    (contains still "\u{22ef} Loading models\u{2026}");
  let no_match =
    Tui_dialog.render_lines ~width:80 ~height:40
      { dialog with filter = "zzz" }
    |> String.concat "\n"
  in
  check "no match text" (contains no_match "No results found");
  check "no match no spinner" (not (contains no_match "\u{280b}"));
  let pixel =
    Tui_pixel.select_image ~theme:Tui_theme.default ~width:80
      ~height:40 ~frame:1 dialog
    |> Tui_notty.render_to_string ~width:80 ~height:40
  in
  check "pixel spinner glyph and label"
    (contains pixel "\u{2819} Loading models\u{2026}")
