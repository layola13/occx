open Ocaml_opencode_lib

(* par240 model/agent/variant picker + /connect TUI scan vs
   original (packages/tui dialog-model/agent/variant/integration,
   ui/dialog-select, context/local, model-preference,
   util/connected-provider):
   - hasConnectedProvider: a connection with no models counts,
     paid OpenCode models alone do not (Free models dialog).
   - ctrl+f favorite toggles in place: marker/footer update, no
     reorder of sections or search priority until reopened;
     footer title follows the selected row.
   - model select / cycleFavorite add a recent entry
     (Model_selected), cycle_recent does not (Model_cycled);
     in-memory recent ranks shift and cap at 10.
   - reselecting the current model keeps its variant;
     cycleModelVariant normalizes an explicit "default".
   Already matched (checked, unchanged): search keys/weights and
   grouping/sort for model (Favorites/Recent/provider/Free last,
   opencode-go/opencode first), agent (id+description, title
   search), variant (Default first, legacy filter only), connect
   list (priority, Popular/Services, searchText id+members,
   env-only disabled, check gutter), accounts/method dialogs,
   dialog-select wrap/page/home/end/section keys. *)

let assert_ cond msg = if not cond then failwith msg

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
    favorite_rank; family = None; variants = []; facts_text = ""; deprecated = false;
  }

let make_state ?(models = []) ?(integrations = []) ?(variants = [])
    ?variant_current ?(model_variants = []) ?(provider = "p0")
    ?(model = "m0") () =
  let session = Session.create_new ~title:"Par240" () in
  Session.add_user session "first question";
  let tui =
    Tui.create ~agent:"build" ~model ~provider ~directory:"/tmp/proj"
      ~color_enabled:false session
  in
  Tui_app.create ~width:120 ~height:36 ~models ~integrations ~variants
    ?variant_current ~model_variants tui

let dialog_title state =
  match state.Tui_app.dialog with
  | Some (_, dialog) -> dialog.Tui_dialog.title
  | None -> failwith "no dialog"

let values dialog =
  List.map
    (fun (item : Tui_dialog.item) -> item.value)
    (Tui_dialog.visible_options dialog)

let () =
  (* --- connected-provider --- *)
  let free_model =
    model_entry ~free:true "opencode" "free-1" "Free One"
  in
  let paid_opencode = model_entry "opencode" "paid-1" "Paid One" in
  let web_search =
    Connect.integration ~id:"websearch" ~name:"Web Search" ~methods:[]
      ~connections:
        [
          Auth_models.Credential_connection
            {
              id = "cred-1";
              label = "key";
              method_name = "key";
              status = None;
              identity = None;
            };
        ]
      ()
  in
  (* only free models, no connection: Free models dialog *)
  let state, _ =
    Tui_app.dispatch_command
      (make_state ~models:[ free_model ] ())
      "model.list"
  in
  assert_ (dialog_title state = "Free models") "free-only picker";
  (* paid OpenCode model alone is still not connected *)
  let state, _ =
    Tui_app.dispatch_command
      (make_state ~models:[ free_model; paid_opencode ] ())
      "model.list"
  in
  assert_ (dialog_title state = "Free models")
    "paid opencode alone not connected";
  (* a connection with no models counts as connected *)
  let state, _ =
    Tui_app.dispatch_command
      (make_state ~models:[ free_model ] ~integrations:[ web_search ] ())
      "model.list"
  in
  assert_ (dialog_title state = "Select model")
    "model-less connection counts";
  (* another provider's model counts *)
  let state, _ =
    Tui_app.dispatch_command
      (make_state
         ~models:[ free_model; model_entry "anthropic" "claude-x" "Claude X" ]
         ())
      "model.list"
  in
  assert_ (dialog_title state = "Select model") "other provider counts";

  (* --- favorite toggle in place --- *)
  let models =
    [
      model_entry ~favorite:true ~favorite_rank:0 "p1" "alpha" "Alpha";
      model_entry "p1" "beta" "Beta";
      model_entry "p2" "gamma" "Gamma";
    ]
  in
  let state, _ =
    Tui_app.dispatch_command (make_state ~models ()) "model.list"
  in
  let dialog =
    match state.Tui_app.dialog with
    | Some (_, dialog) -> dialog
    | None -> failwith "no model dialog"
  in
  let before = values dialog in
  (* dialogs/model.rs: a Favorites model stays in its provider
     group too (par276), so alpha lists twice *)
  assert_ (before = [ "p1/alpha"; "p1/alpha"; "p1/beta"; "p2/gamma" ])
    "favorites section first";
  (* footer title follows selection: alpha is favorite *)
  let dialog = { dialog with Tui_dialog.selected = 0 } in
  assert_
    (List.mem ("unfavorite", "ctrl+f")
       (Tui_dialog.effective_footer_actions dialog))
    "footer unfavorite on favorite row";
  let dialog = { dialog with Tui_dialog.selected = 2 } in
  assert_
    (List.mem ("favorite", "ctrl+f")
       (Tui_dialog.effective_footer_actions dialog))
    "footer favorite on plain row";
  (* toggle beta on: marker appears, order unchanged *)
  let state = Tui_app.model_favorite_toggled state "p1/beta" true in
  let dialog =
    match state.Tui_app.dialog with
    | Some (_, dialog) -> dialog
    | None -> failwith "dialog closed on favorite toggle"
  in
  assert_ (values dialog = before) "favorite toggle does not reorder";
  let beta =
    List.find
      (fun (item : Tui_dialog.item) -> item.value = "p1/beta")
      dialog.Tui_dialog.options
  in
  assert_ (beta.footer = Some "*") "favorite marker updates in place";
  assert_ (not beta.favorite_priority)
    "search priority stays the at-open snapshot";
  (* search priority: alpha (favorite at open) still beats beta *)
  let dialog = { dialog with Tui_dialog.filter = "a" } in
  let searched = values dialog in
  assert_
    (match searched with "p1/alpha" :: _ -> true | _ -> false)
    "search favorite priority is at-open snapshot";
  (* reopening rebuilds sections with the new favorite *)
  let state, _ = Tui_app.dispatch_command state "model.list" in
  let dialog =
    match state.Tui_app.dialog with
    | Some (_, dialog) -> dialog
    | None -> failwith "no reopened dialog"
  in
  (* most recently favorited first, as favoriteModels prepends *)
  assert_
    (values dialog
     = [ "p1/beta"; "p1/alpha"; "p1/alpha"; "p1/beta"; "p2/gamma" ])
    "reopen reorders favorites";

  (* --- recent entry semantics --- *)
  let models =
    [
      model_entry ~recent_rank:0 "p0" "m0" "M0";
      model_entry ~recent_rank:1 ~favorite:true ~favorite_rank:0 "p1" "m1"
        "M1";
      model_entry ~recent_rank:9 "p2" "m2" "M2";
    ]
  in
  let state = make_state ~models () in
  let state, action =
    Tui_app.dispatch_command state "model.cycle_recent"
  in
  assert_ (action = Tui_app.Model_cycled "p1/m1")
    "cycle_recent adds no recent entry";
  let state, action =
    Tui_app.dispatch_command state "model.cycle_favorite"
  in
  assert_ (action = Tui_app.Model_selected "p1/m1")
    "cycle_favorite adds a recent entry";
  let _state, action =
    Tui_app.select_dialog state Tui_app.Models "p2/m2"
  in
  assert_ (action = Tui_app.Model_selected "p2/m2")
    "dialog select adds a recent entry";
  (* in-memory ranks: selected 0, others shift, rank 9 falls off *)
  let state = Tui_app.with_recent_model state "p1/m1" in
  let rank_of value =
    (List.find
       (fun (m : Tui_dialog.model_entry) ->
         m.provider_id ^ "/" ^ m.model_id = value)
       state.Tui_app.models)
      .recent_rank
  in
  assert_ (rank_of "p1/m1" = Some 0) "recent rank 0";
  assert_ (rank_of "p0/m0" = Some 1) "recent rank shifts";
  assert_ (rank_of "p2/m2" = None) "recent rank capped at 10";

  (* --- variant keep + cycle normalize --- *)
  let state =
    make_state ~models:[ model_entry "p0" "m0" "M0" ]
      ~variants:[ "low"; "high" ] ~variant_current:"high"
      ~model_variants:[ ("p0/m0", [ "low"; "high" ]) ]
      ()
  in
  let state, _ =
    Tui_app.select_dialog state Tui_app.Models "p0/m0"
  in
  assert_ (state.Tui_app.variant_current = Some "high")
    "reselecting current model keeps variant";
  assert_ (state.Tui_app.dialog = None)
    "kept variant skips variant dialog";
  (* explicit default cycles to the first named variant *)
  let state =
    make_state ~variants:[ "low"; "high" ] ~variant_current:"default" ()
  in
  let state, action =
    Tui_app.dispatch_command state "variant.cycle"
  in
  assert_ (action = Tui_app.Variant_selected (Some "low"))
    "cycle from explicit default";
  assert_ (state.Tui_app.variant_current = Some "low") "variant set";
  print_endline "par240 ok"
