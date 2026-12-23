(* par507: dialogs/palette/connect/model rescan vs opencode
   v2.6.6 (source read as text only: cli-rs dialogs/{palette,
   model,free_models,settings,usage,file_changes,export}.rs,
   dialogs/integration/{mod,form}.rs, ui/{palette,form}.rs;
   tui component/command-palette.tsx).

   Divergence fixed: dialogs/model.rs tier/unversioned read
   Rust char::is_alphanumeric, but the replica's table missed
   the letter/number ranges that sit inside its excluded
   symbol blocks -- letterlike letters (double-struck C,
   script l, alef), negative circled and dingbat numbers,
   the vertical tilde, CJK iteration/Hangzhou marks, and the
   digit-full-stop forms -- so a version number before one
   dropped and the character itself split title words. The
   vertical presentation forms (punctuation) counted the
   other way, as word characters.

   Pinned, already matching: palette session-id lookup,
   connect form number parsing, settings registry order and
   display, usage format_dollars. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par507: " ^ name)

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

(* --- unversioned: letters/numbers in the symbol blocks --- *)

let () =
  (* letterlike: the double-struck C is a letter, so it is a
     word of its own and the trailing version still drops *)
  check "unversioned letterlike"
    (Tui_dialog.model_unversioned "Model \u{2102} 6" = "model \u{2102}");
  check "unversioned script letter"
    (Tui_dialog.model_unversioned "Model \u{2113} 6" = "model \u{2113}");
  check "unversioned alef"
    (Tui_dialog.model_unversioned "Model \u{2135} 6" = "model \u{2135}");
  (* a number before a negative circled number is kept, the
     way a size suffix is: the two versions do not group *)
  check "unversioned negative circled keeps number"
    (Tui_dialog.model_unversioned "Model 6\u{24EB}"
     = "model 6\u{24EB}");
  check "unversioned negative circled versions differ"
    (Tui_dialog.model_unversioned "Model 6\u{24EB}"
     <> Tui_dialog.model_unversioned "Model 7\u{24EB}");
  check "unversioned dingbat number keeps number"
    (Tui_dialog.model_unversioned "Model 6\u{2776}"
     = "model 6\u{2776}");
  (* CJK symbols block: iteration mark and Hangzhou numerals *)
  check "unversioned iteration mark"
    (Tui_dialog.model_unversioned "Model \u{3005} 6" = "model \u{3005}");
  check "unversioned hangzhou numeral keeps number"
    (Tui_dialog.model_unversioned "Model 6\u{3021}"
     = "model 6\u{3021}");
  check "unversioned hangzhou ten keeps number"
    (Tui_dialog.model_unversioned "Model 6\u{3038}"
     = "model 6\u{3038}");
  (* digit full stop forms, past the emoji block exclusion *)
  check "unversioned digit full stop keeps number"
    (Tui_dialog.model_unversioned "Model 6\u{1F100}"
     = "model 6\u{1F100}");
  (* vertical presentation forms are punctuation: the number
     before one drops and it separates words *)
  check "unversioned vertical colon separates"
    (Tui_dialog.model_unversioned "Model 6\u{FE13}x" = "model x");
  check "unversioned vertical comma groups versions"
    (Tui_dialog.model_unversioned "Model 6\u{FE10}x"
     = Tui_dialog.model_unversioned "Model 7\u{FE10}x");
  (* pinned: plain versions and size suffixes unchanged *)
  check "unversioned plain version"
    (Tui_dialog.model_unversioned "GPT-6.2 Sol" = "gpt sol");
  check "unversioned size kept"
    (Tui_dialog.model_unversioned "gpt-oss-20b" = "gpt oss 20b");
  check "unversioned em dash"
    (Tui_dialog.model_unversioned "Model 6\u{2014}x" = "model x")

(* --- tier: the same table splits search title words --- *)

let () =
  (* "Xbar" only squashes to a "bar" hit (tier 2) and lists
     first; the vertical colon separates, so "Foo︓Bar" has a
     "bar" word (tier 1) and wins *)
  check "tier word after vertical colon"
    (search_titles
       [ model "p1" "xbar" "Xbar"; model "p1" "foobar" "Foo\u{FE13}Bar" ]
       "bar"
     = [ "Foo\u{FE13}Bar"; "Xbar" ]);
  (* pinned: an em dash separates the same way *)
  check "tier word after em dash"
    (search_titles
       [ model "p1" "xbar" "Xbar"; model "p1" "foobar" "Foo\u{2014}Bar" ]
       "bar"
     = [ "Foo\u{2014}Bar"; "Xbar" ])
