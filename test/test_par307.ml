(* par307: dialogs/palette/settings/theme/MCP/connect-auth/model
   picker rescan vs opencode v2.6.6. The model picker gaps are
   dialogs/model.rs (parity/deviations/E16-model-picker.md):
   - collapse older versions: each group shows the newest version
     of a model (same family + unversioned title) and one muted
     `+N more` row at the group's end; Enter expands the group in
     place; current/favorite/recent always show; a search lists
     every version; no family never collapses.
   - variants in a search: `astra high` lists the model and Enter
     sets the variant with it, without the variant dialog.
   - facts for the highlighted model under the list (context,
     price or Free, release month, beta/alpha), empty on a
     `+N more` row; the detail area stays while moving.
   - a deprecated favorite/recent keeps its section row (provider
     inline) but leaves the catalog, the free list and search.
   - the search needle trims Rust whitespace (U+0085 trims,
     U+FEFF does not). *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par307: " ^ name)

let entry ~provider_id ~provider_name id name ?(favorite = false)
    ?recent_rank ?favorite_rank ?(free = false) ?family ?(variants = [])
    ?(facts = "") ?(deprecated = false) () : Tui_dialog.model_entry =
  {
    provider_id;
    provider_name;
    model_id = id;
    name;
    favorite;
    free;
    detail_text = None;
    recent_rank;
    favorite_rank;
    family;
    variants;
    facts_text = facts;
    deprecated;
  }

let rows dialog =
  Tui_dialog.visible_options dialog
  |> List.map (fun (item : Tui_dialog.item) ->
         (Option.value item.category ~default:"", item.value, item.title))

let values dialog = List.map (fun (_, value, _) -> value) (rows dialog)

let titles dialog = List.map (fun (_, _, title) -> title) (rows dialog)

let () =
  (* --- unversioned titles (dialogs/model.rs) --- *)
  check "unversioned sol"
    (Tui_dialog.model_unversioned "GPT-6.2 Sol" = "gpt sol"
    && Tui_dialog.model_unversioned "GPT-6.1 Sol" = "gpt sol");
  check "unversioned oss sizes differ"
    (Tui_dialog.model_unversioned "gpt-oss-20b" = "gpt oss 20b"
    && Tui_dialog.model_unversioned "gpt-oss-120b" = "gpt oss 120b");
  check "unversioned healthcare differs"
    (Tui_dialog.model_unversioned "GPT-6.2 Sol Healthcare"
     = "gpt sol healthcare");
  check "unversioned trailing number goes"
    (Tui_dialog.model_unversioned "Claude 4" = "claude");

  (* --- collapsed older versions --- *)
  let sol id name ?favorite ?recent_rank () =
    entry ~provider_id:"openai" ~provider_name:"OpenAI" id name
      ?favorite ?recent_rank ~family:"gpt-sol" ()
  in
  let models =
    [
      sol "gpt-6.2-sol" "GPT-6.2 Sol" ();
      sol "gpt-6.1-sol" "GPT-6.1 Sol" ();
      sol "gpt-6.0-sol" "GPT-6.0 Sol" ();
      entry ~provider_id:"openai" ~provider_name:"OpenAI" "daybreak"
        "Daybreak Blue" ~family:"gpt-sol" ();
      entry ~provider_id:"anthropic" ~provider_name:"Anthropic" "a1"
        "A One" ();
    ]
  in
  let dialog = Tui_dialog.model_dialog ~connected:true models in
  check "collapsed rows"
    (rows dialog
     = [
         ("OpenAI", "openai/gpt-6.2-sol", "GPT-6.2 Sol");
         ("OpenAI", "openai/daybreak", "Daybreak Blue");
         ("OpenAI", "OpenAI/", "+2 more");
         ("Anthropic", "anthropic/a1", "A One");
       ]);
  let more =
    List.find
      (fun (item : Tui_dialog.item) -> item.model_more <> None)
      (Tui_dialog.visible_options dialog)
  in
  check "more row muted, no facts detail"
    (more.title_muted && more.detail = None);
  (* expanding the group lists the older versions in place *)
  let dialog =
    { dialog with Tui_dialog.model_expanded = [ "OpenAI" ] }
  in
  check "expanded rows"
    (values dialog
     = [
         "openai/gpt-6.2-sol";
         "openai/gpt-6.1-sol";
         "openai/gpt-6.0-sol";
         "openai/daybreak";
         "anthropic/a1";
       ]);
  (* a search lists every version, no +N more row *)
  let dialog =
    { (Tui_dialog.model_dialog ~connected:true models) with
      Tui_dialog.filter = "sol"
    }
  in
  check "search lists collapsed versions"
    (values dialog
     = [ "openai/gpt-6.2-sol"; "openai/gpt-6.1-sol"; "openai/gpt-6.0-sol" ]);
  (* current, favorite and recent older versions always show *)
  let models =
    [
      sol "gpt-6.2-sol" "GPT-6.2 Sol" ();
      sol "gpt-6.1-sol" "GPT-6.1 Sol" ~favorite:true ();
      sol "gpt-6.0-sol" "GPT-6.0 Sol" ~recent_rank:0 ();
      sol "gpt-5.9-sol" "GPT-5.9 Sol" ();
    ]
  in
  let dialog =
    Tui_dialog.model_dialog ~connected:true
      ~current:"openai/gpt-5.9-sol" models
  in
  check "kept versions show, no more row"
    (titles dialog
     = [
         "GPT-6.1 Sol";
         "GPT-6.0 Sol";
         "GPT-6.2 Sol";
         "GPT-6.1 Sol";
         "GPT-6.0 Sol";
         "GPT-5.9 Sol";
       ]);
  (* no family never collapses *)
  let models =
    [
      entry ~provider_id:"p" ~provider_name:"P" "m2" "Model 2" ();
      entry ~provider_id:"p" ~provider_name:"P" "m1" "Model 1" ();
    ]
  in
  let dialog = Tui_dialog.model_dialog ~connected:true models in
  check "no family no collapse" (values dialog = [ "p/m2"; "p/m1" ]);
  (* the Free group collapses on its own, after the paid groups *)
  let free id name =
    entry ~provider_id:"opencode" ~provider_name:"OpenCode" id name
      ~free:true ~family:"free-fam" ()
  in
  let models =
    [
      free "f2" "Free 2";
      free "f1" "Free 1";
      entry ~provider_id:"opencode" ~provider_name:"OpenCode" "paid"
        "Paid" ();
    ]
  in
  let dialog = Tui_dialog.model_dialog ~connected:true models in
  check "free group collapsed last"
    (rows dialog
     = [
         ("OpenCode", "opencode/paid", "Paid");
         ("Free", "opencode/f2", "Free 2");
         ("Free", "Free/", "+1 more");
       ]);

  (* --- facts line --- *)
  let models =
    [
      entry ~provider_id:"openai" ~provider_name:"OpenAI" "astra"
        "GPT-6 Astra" ~variants:[ "low"; "high" ]
        ~facts:"1M context · $4/$20 per 1M tokens · Oct 2026" ();
      entry ~provider_id:"openai" ~provider_name:"OpenAI" "mini"
        "GPT Mini" ~facts:"128K context · Free" ();
    ]
  in
  let dialog = Tui_dialog.model_dialog ~connected:true models in
  let lines =
    Tui_dialog.render_lines ~color:false ~width:120 ~height:40 dialog
    |> String.concat "\n"
  in
  let contains needle =
    let rec go i =
      i + String.length needle <= String.length lines
      && (String.sub lines i (String.length needle) = needle || go (i + 1))
    in
    go 0
  in
  check "facts of highlighted model render"
    (contains "1M context · $4/$20 per 1M tokens · Oct 2026");
  let dialog = { dialog with Tui_dialog.selected = 1 } in
  let lines =
    Tui_dialog.render_lines ~color:false ~width:120 ~height:40 dialog
    |> String.concat "\n"
  in
  check "facts follow the highlight"
    (let needle = "128K context · Free" in
     let rec go i =
       i + String.length needle <= String.length lines
       && (String.sub lines i (String.length needle) = needle || go (i + 1))
     in
     go 0);

  (* --- variant search --- *)
  let dialog =
    { (Tui_dialog.model_dialog ~connected:true models) with
      Tui_dialog.filter = "astra high"
    }
  in
  (match Tui_dialog.visible_options dialog with
   | [ item ] ->
       check "variant search picks the variant"
         (item.value = "openai/astra"
         && item.picked_variant = Some "high")
   | _ -> check "variant search picks the variant" false);
  let dialog =
    { (Tui_dialog.model_dialog ~connected:true models) with
      Tui_dialog.filter = "HIGH astra"
    }
  in
  (match Tui_dialog.visible_options dialog with
   | [ item ] ->
       check "variant word first, case aside"
         (item.picked_variant = Some "high")
   | _ -> check "variant word first, case aside" false);
  (* a word that is no variant searches as before *)
  let dialog =
    { (Tui_dialog.model_dialog ~connected:true models) with
      Tui_dialog.filter = "astra max"
    }
  in
  check "non-variant word no pick"
    (List.for_all
       (fun (item : Tui_dialog.item) -> item.picked_variant = None)
       (Tui_dialog.visible_options dialog));
  (* one word naming a variant alone is a plain search *)
  let dialog =
    { (Tui_dialog.model_dialog ~connected:true models) with
      Tui_dialog.filter = "high"
    }
  in
  check "single variant word no pick"
    (List.for_all
       (fun (item : Tui_dialog.item) -> item.picked_variant = None)
       (Tui_dialog.visible_options dialog));

  (* --- deprecated favorite/recent --- *)
  let models =
    [
      entry ~provider_id:"anthropic" ~provider_name:"Anthropic" "old"
        "Old One" ~favorite:true ~favorite_rank:0 ~deprecated:true
        ~facts:"200K context" ();
      entry ~provider_id:"anthropic" ~provider_name:"Anthropic" "new"
        "New One" ();
    ]
  in
  let dialog = Tui_dialog.model_dialog ~connected:true models in
  check "deprecated favorite keeps section row only"
    (rows dialog
     = [
         ("Favorites", "anthropic/old", "Old One");
         ("Anthropic", "anthropic/new", "New One");
       ]);
  let dialog = { dialog with Tui_dialog.filter = "old" } in
  check "deprecated favorite does not search"
    (not (List.mem "anthropic/old" (values dialog)));
  let dialog =
    Tui_dialog.model_dialog ~connected:false
      [
        entry ~provider_id:"opencode" ~provider_name:"OpenCode" "f-old"
          "Free Old" ~free:true ~deprecated:true ();
        entry ~provider_id:"opencode" ~provider_name:"OpenCode" "f-new"
          "Free New" ~free:true ();
      ]
  in
  check "free list drops deprecated" (values dialog = [ "opencode/f-new" ]);

  (* --- Rust whitespace needle --- *)
  let models =
    [ entry ~provider_id:"p" ~provider_name:"P" "m" "Model" () ]
  in
  let dialog =
    { (Tui_dialog.model_dialog ~connected:true models) with
      Tui_dialog.filter = "\u{85}"
    }
  in
  check "NEL-only filter is the unfiltered list"
    (values dialog = [ "p/m" ]);
  let dialog =
    { (Tui_dialog.model_dialog ~connected:true models) with
      Tui_dialog.filter = "\u{3000}model\u{85}"
    }
  in
  check "Rust-space padded search" (values dialog = [ "p/m" ]);
  check "trim_rust keeps FEFF, trims NEL"
    (Fuzzy.trim_rust "\u{85}x\u{feff}" = "x\u{feff}"
    && Fuzzy.split_rust_whitespace "a\u{85}b\u{3000}c" = [ "a"; "b"; "c" ])

(* --- app level: Enter expands, variant search selects --- *)
let () =
  let session = Session.create_new ~title:"Par307" () in
  let tui =
    Tui.create ~agent:"build" ~model:"m0" ~provider:"p0"
      ~directory:"/tmp/proj" ~color_enabled:false session
  in
  let sol id name =
    entry ~provider_id:"openai" ~provider_name:"OpenAI" id name
      ~family:"gpt-sol" ~variants:[ "low"; "high" ] ()
  in
  let models =
    [
      sol "gpt-6.2-sol" "GPT-6.2 Sol";
      sol "gpt-6.1-sol" "GPT-6.1 Sol";
      sol "gpt-6.0-sol" "GPT-6.0 Sol";
    ]
  in
  let state =
    Tui_app.create ~width:120 ~height:36 ~models tui
  in
  let state, _ = Tui_app.dispatch_command state "model.list" in
  let dialog =
    match state.Tui_app.dialog with
    | Some (_, dialog) -> dialog
    | None -> failwith "par307: no model dialog"
  in
  check "app collapsed" (titles dialog = [ "GPT-6.2 Sol"; "+2 more" ]);
  (* Enter on the +N more row expands in place, dialog stays *)
  let state =
    {
      state with
      Tui_app.dialog =
        Some (Tui_app.Models, { dialog with Tui_dialog.selected = 1 });
    }
  in
  let state, action =
    Tui_app.select_dialog state Tui_app.Models "OpenAI/"
  in
  check "expand is not a selection" (action = Tui_app.Continue);
  let dialog =
    match state.Tui_app.dialog with
    | Some (_, dialog) -> dialog
    | None -> failwith "par307: dialog closed on expand"
  in
  check "app expanded"
    (titles dialog = [ "GPT-6.2 Sol"; "GPT-6.1 Sol"; "GPT-6.0 Sol" ]
    && dialog.Tui_dialog.selected = 1);
  (* variant search: Enter sets model + variant, no variant dialog *)
  let dialog = { dialog with Tui_dialog.filter = "6.1 high"; selected = 0 } in
  let state =
    { state with Tui_app.dialog = Some (Tui_app.Models, dialog) }
  in
  let state, action =
    Tui_app.select_dialog state Tui_app.Models "openai/gpt-6.1-sol"
  in
  check "variant search action"
    (action
     = Tui_app.Model_selected_variant ("openai/gpt-6.1-sol", "high"));
  check "variant search closes, variant set"
    (state.Tui_app.dialog = None
    && state.Tui_app.variant_current = Some "high")
