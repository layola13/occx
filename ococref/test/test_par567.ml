(* par567: dialogs/palette/connect/model rescan vs opencode
   v2.6.6 (source read as text only, never compiled or run:
   packages/tui/src/component/{dialog-model,dialog-model-free,
   command-palette,dialog-integration,dialog-variant,
   dialog-agent}.tsx, component/model-options.tsx,
   model-preference.ts, context/local.tsx;
   packages/cli-rs/crates/tui/src/dialogs/{model,free_models,
   palette,variant,agent}.rs, dialogs/integration/{mod,form}.rs,
   local.rs; packages/cli-rs/crates/ui/src/{palette,select}.rs).

   One provable gap fixed: the recent-model cycle requires a
   current selection. local.tsx cycle() starts
   `if (!current) return` and local.rs cycle() likewise
   (`let Some(current) = self.selection() else { return }`),
   while cycleFavorite/cycle_favorite pick an end with no
   selection at all. ococ's cycle_model treated "no selection"
   like "current not in the recent list" and selected the
   first/last recent model. Now model.cycle_recent{,_reverse}
   with no model selected is a no-op; a selection that is
   merely absent from the recent list still starts at an end,
   and the favorite cycle is unchanged.

   The rest of the lane rechecked and matched (model dialog
   sections/Free-group-last/collapse/search tiers, free-models
   favorites-then-recent order, palette Suggested duplicates
   and settings-only-while-filtering, connect priority /
   listed-under / Popular-Services rows, variant Default-first,
   agent id+description); a few of those edges are pinned
   below. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par567: " ^ name)

let model_entry ?(favorite = false) ?(free = false) ?recent_rank
    ?favorite_rank provider_id model_id name =
  {
    Tui_dialog.provider_id;
    provider_name = provider_id;
    model_id;
    name;
    favorite;
    free;
    detail_text = None;
    recent_rank;
    favorite_rank;
    family = None;
    variants = [];
    facts_text = "";
    deprecated = false;
  }

let make_state ?(models = []) ?(provider = "p0") ?(model = "m0") () =
  let session = Session.create_new ~title:"Par567" () in
  let tui =
    Tui.create ~agent:"build" ~model ~provider ~directory:"/tmp/proj"
      ~color_enabled:false session
  in
  Tui_app.create ~width:120 ~height:36 ~models tui

let models =
  [
    model_entry ~recent_rank:0 ~favorite:true ~favorite_rank:0 "p1" "m1"
      "One";
    model_entry ~recent_rank:1 ~favorite:true ~favorite_rank:1 "p2" "m2"
      "Two";
  ]

(* --- the fix: recent cycle with no selection is a no-op --- *)
let () =
  let state = make_state ~models ~provider:"" ~model:"" () in
  let _, action = Tui_app.dispatch_command state "model.cycle_recent" in
  check "cycle_recent no selection noop" (action = Tui_app.Continue);
  let _, action =
    Tui_app.dispatch_command state "model.cycle_recent_reverse"
  in
  check "cycle_recent_reverse no selection noop"
    (action = Tui_app.Continue);
  (* the favorite cycle still picks an end with no selection:
     forward the first favorite, reverse the last, and it adds
     a recent entry (Model_selected) *)
  let _, action = Tui_app.dispatch_command state "model.cycle_favorite" in
  check "cycle_favorite no selection picks first"
    (action = Tui_app.Model_selected "p1/m1");
  let _, action =
    Tui_app.dispatch_command state "model.cycle_favorite_reverse"
  in
  check "cycle_favorite_reverse no selection picks last"
    (action = Tui_app.Model_selected "p2/m2");
  (* a selection absent from the recent list still starts at
     an end (index -1), and adds no recent entry *)
  let state = make_state ~models ~provider:"px" ~model:"mx" () in
  let _, action = Tui_app.dispatch_command state "model.cycle_recent" in
  check "cycle_recent unknown current picks first"
    (action = Tui_app.Model_cycled "p1/m1");
  let _, action =
    Tui_app.dispatch_command state "model.cycle_recent_reverse"
  in
  check "cycle_recent_reverse unknown current picks last"
    (action = Tui_app.Model_cycled "p2/m2")

(* --- palette pins: Suggested duplicates only unfiltered,
       settings rows only while filtering --- *)
let () =
  let setting : Tui_dialog.palette_setting =
    {
      setting_id = "theme.name";
      setting_title = "Theme";
      setting_category = "Appearance";
      setting_keywords = [ "color scheme" ];
    }
  in
  let values dialog =
    List.map
      (fun (item : Tui_dialog.item) -> item.value)
      (Tui_dialog.visible_options dialog)
  in
  let dialog =
    Tui_dialog.command_palette ~has_sessions:true ~connected:false
      ~settings:[ setting ] ()
  in
  check "palette suggested duplicated unfiltered"
    (List.mem "suggested:model.list" (values dialog)
    && List.mem "model.list" (values dialog)
    && not (List.mem "setting:theme.name" (values dialog)));
  let filtered =
    Tui_dialog.command_palette ~settings:[ setting ]
      ~filter:"color scheme" ()
  in
  check "palette setting row while filtering"
    (List.mem "setting:theme.name" (values filtered))

(* --- connect pins: listed-under hides its own row, the
       parent row searches by the member's id/name --- *)
let () =
  let integration id name =
    Connect.integration ~id ~name ~methods:[] ~connections:[] ()
  in
  let anthropic = integration "anthropic" "Anthropic" in
  let claude = integration "claude-agent" "Claude Agent" in
  let rows = Connect.rows [ claude; anthropic ] in
  check "connect listed-under single row"
    (List.map (fun (row : Connect.row) -> row.value) rows
    = [ "anthropic" ]);
  check "connect parent searches member"
    (match rows with
     | [ row ] -> row.search_text = "anthropic claude-agent Claude Agent"
     | _ -> false);
  check "connect popular category"
    (match rows with
     | [ row ] -> row.category = "Popular"
     | _ -> false)

(* --- model dialog pin: Favorites/Recent sections lead, the
       opencode Free group goes last --- *)
let () =
  let dialog =
    Tui_dialog.model_dialog
      [
        model_entry ~free:true "opencode" "free-1" "Free One";
        model_entry ~favorite:true ~favorite_rank:0 "p1" "m1" "One";
        model_entry ~recent_rank:0 "p2" "m2" "Two";
      ]
  in
  let categories =
    List.map
      (fun (item : Tui_dialog.item) -> Option.value item.category ~default:"")
      (Tui_dialog.visible_options dialog)
  in
  check "model dialog sections then free last"
    (categories = [ "Favorites"; "Recent"; "p1"; "p2"; "Free" ])
