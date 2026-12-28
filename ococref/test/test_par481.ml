(* par481: sidebar/diff/mini/form rescan vs opencode v2.6.6
   (read as text only: feature-plugins/sidebar/{context,limit,
   mcp,todo,footer}.tsx, routes/session/{sidebar,form}.tsx,
   util/{diff,form,todo,session,usage-limits,
   connected-provider}.ts, feature-plugins/system/
   diff-viewer{,-file-tree-utils,-file-menu,-image}.tsx,
   mini/{form.shared,footer.form,footer.menu,footer.width,
   footer.command,footer.view,footer.subagent,verbosity}.ts*
   rescanned).

   Gaps fixed (both mini model panel, footer.command.tsx
   RunModelSelectBody):
   - the entry sort is providerName.localeCompare then
     display.localeCompare; ococ sorted both bytewise, so a
     "Zebra" provider/model preceded an "apple" one.
   - the row footer becomes the provider name (tone cleared)
     while searching OR in a compact panel whose filtered
     items span more than one provider; ococ only overrode
     while searching, so a short terminal showed bare model
     names with the provider headers suppressed. The search
     test is JS query.trim(), so a lone U+FEFF is no search. *)

open Ocaml_opencode_lib
module S = Mini_service

let check name cond = if not cond then failwith ("par481: " ^ name)

let model id name =
  {
    S.id;
    name;
    cost_input = None;
    status = "active";
    variants = [];
  }

let provider id name models = { S.id; name; models }

(* model menu sort: locale order at provider and model level,
   opencode provider still first *)
let () =
  let items =
    S.model_menu ~current:None
      [
        provider "zebra" "Zebra" [ model "z1" "Zulu"; model "a1" "apple" ];
        provider "apple" "apple" [ model "m1" "Model" ];
        provider "opencode" "OpenCode" [ model "free" "Free Model" ];
      ]
  in
  let displays = List.map (fun (item : S.menu_item) -> item.display) items in
  check "opencode first, then locale provider/model order"
    (displays = [ "Free Model"; "Model"; "apple"; "Zulu" ]);
  let categories =
    List.map (fun (item : S.menu_item) -> item.category) items
  in
  check "categories follow the same order"
    (categories = [ "OpenCode"; "apple"; "Zebra"; "Zebra" ])

(* provider-name footer override *)
let entry provider_id provider_name model_id footer =
  S.panel_entry ~category:provider_name ~display:model_id
    ~value:(provider_id ^ "/" ^ model_id) ~footer
    ~footer_tone:S.Tone_selection ~action:"model.select" ()

let footers entries =
  List.map
    (fun (e : S.panel_entry) -> (e.item.footer, e.item.footer_tone))
    entries

let () =
  let two =
    [
      entry "prov-a" "Provider A" "m1" "current";
      entry "prov-b" "Provider B" "m2" "Free";
    ]
  in
  check "compact multi-provider overrides footers"
    (footers (S.model_panel_footer_entries ~query:"" ~compact:true two)
    = [ (Some "Provider A", None); (Some "Provider B", None) ]);
  check "roomy panel keeps footers"
    (footers (S.model_panel_footer_entries ~query:"" ~compact:false two)
    = [ (Some "current", Some S.Tone_selection);
        (Some "Free", Some S.Tone_selection) ]);
  check "searching overrides even when roomy"
    (footers (S.model_panel_footer_entries ~query:"m" ~compact:false two)
    = [ (Some "Provider A", None); (Some "Provider B", None) ]);
  (* JS trim: a lone U+FEFF query is no search *)
  check "FEFF-only query is no search"
    (footers
       (S.model_panel_footer_entries ~query:"\u{feff}" ~compact:false two)
    = [ (Some "current", Some S.Tone_selection);
        (Some "Free", Some S.Tone_selection) ]);
  let one =
    [
      entry "prov-a" "Provider A" "m1" "current";
      entry "prov-a" "Provider A" "m2" "m2-id";
    ]
  in
  check "compact single-provider keeps footers"
    (footers (S.model_panel_footer_entries ~query:"" ~compact:true one)
    = [ (Some "current", Some S.Tone_selection);
        (Some "m2-id", Some S.Tone_selection) ]);
  (* distinctness is by providerID, not display name: two
     providers sharing a name still count as two *)
  let same_name =
    [
      entry "prov-a" "Same" "m1" "current";
      entry "prov-b" "Same" "m2" "Free";
    ]
  in
  check "compact same-name providers still override"
    (footers
       (S.model_panel_footer_entries ~query:"" ~compact:true same_name)
    = [ (Some "Same", None); (Some "Same", None) ])
