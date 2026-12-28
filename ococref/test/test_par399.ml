(* par399: dialogs/palette/connect/model rescan vs opencode
   v2.6.6 (cli-rs dialogs/model.rs, dialogs/free_models.rs,
   dialogs/palette.rs, dialogs/integration/mod.rs, ui/select.rs,
   read as text only; par395 and earlier lines not repeated).

   Gaps fixed:
   - Favorites-at-open snapshot: dialogs/model.rs build keeps
     favorites_at_open across rebuilds of one open dialog
     (cx.keep; "favoriting does not reorder the list until the
     dialog is reopened") and dialogs/free_models.rs captures
     favorites and recents at open. The replica rebuilt the
     open model dialog from the current favorites/recents on a
     catalog refresh, so toggling a favorite and then refreshing
     reordered the Favorites section, changed the Recent
     exclusion and the search priority, and reordered the free
     picker. The marker and footer title still read the current
     favorites; a connected-state flip still reopens fresh.
   - No-match rebuild selection: ui/select.rs options_changed
     leaves the selected index standing when the list shows no
     rows, so clearing a no-match filter reconciles back to it.
     The palette and connect rebuilds clamped it to 0, so the
     clear landed on the top row instead. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par399: " ^ name)

let session = Session.create_new ~title:"t" ()

let tui =
  Tui.create ~model:"m" ~provider:"p" ~directory:"/tmp" ~color_enabled:false
    session

let model ?(favorite = false) ?favorite_rank ?recent_rank ?(free = false)
    provider_id provider_name model_id name : Tui_dialog.model_entry =
  {
    provider_id;
    provider_name;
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

let values dialog =
  List.map
    (fun (item : Tui_dialog.item) -> item.value)
    (Tui_dialog.visible_options dialog)

let section_values dialog category =
  Tui_dialog.visible_options dialog
  |> List.filter (fun (item : Tui_dialog.item) -> item.category = Some category)
  |> List.map (fun (item : Tui_dialog.item) -> item.value)

let marker dialog value =
  Tui_dialog.visible_options dialog
  |> List.find_opt (fun (item : Tui_dialog.item) -> item.value = value)
  |> Option.map (fun (item : Tui_dialog.item) -> item.footer)

(* --- connected snapshot survives a refresh rebuild --- *)

let () =
  let models =
    [
      model ~favorite:true ~favorite_rank:0 ~recent_rank:0 "p" "P" "alpha"
        "Alpha";
      model ~recent_rank:1 "p" "P" "beta" "Beta";
      model "p" "P" "gamma" "Gamma";
    ]
  in
  let state = Tui_app.create ~width:80 ~height:40 ~models tui in
  let state = Tui_app.open_dialog state Tui_app.Models in
  (match state.Tui_app.dialog with
   | Some (Tui_app.Models, dialog) ->
       check "open favorites section"
         (section_values dialog "Favorites" = [ "p/alpha" ]);
       check "open recent excludes the favorite"
         (section_values dialog "Recent" = [ "p/beta" ])
   | _ -> failwith "par399: expected models dialog");
  (* toggle both ways in place, then a catalog refresh rebuilds *)
  let state = Tui_app.model_favorite_toggled state "p/gamma" true in
  let state = Tui_app.model_favorite_toggled state "p/alpha" false in
  let state = Tui_app.refresh_model_connect_dialog state in
  match state.Tui_app.dialog with
  | Some (Tui_app.Models, dialog) ->
      check "refresh keeps the favorites-at-open section"
        (section_values dialog "Favorites" = [ "p/alpha" ]);
      check "refresh keeps the recent exclusion at open"
        (section_values dialog "Recent" = [ "p/beta" ]);
      check "marker follows the current favorite"
        (marker dialog "p/gamma" = Some (Some "*")
        && marker dialog "p/alpha" = Some None)
  | _ -> failwith "par399: expected models dialog"

(* --- search priority is the snapshot, marker is current --- *)

let () =
  let models =
    [
      model "aaa" "Aaa" "m" "Model";
      model ~favorite:true ~favorite_rank:0 "zzz" "Zzz" "m" "Model";
    ]
  in
  let dialog = Tui_dialog.model_dialog models in
  let snapshot = dialog.Tui_dialog.model_favorites_at_open in
  check "snapshot captured at open" (snapshot = Some [ ("zzz", "m") ]);
  let models =
    [
      model ~favorite:true ~favorite_rank:0 "aaa" "Aaa" "m" "Model";
      model "zzz" "Zzz" "m" "Model";
    ]
  in
  let dialog =
    Tui_dialog.model_dialog ?favorites_at_open:snapshot models
  in
  let dialog = Tui_dialog.with_filter dialog "Model" in
  check "search priority stays with the open-time favorite"
    (values dialog = [ "zzz/m"; "aaa/m" ]);
  check "search marker follows the current favorite"
    (marker dialog "aaa/m" = Some (Some "*")
    && marker dialog "zzz/m" = Some None)

(* --- an empty snapshot stands --- *)

let () =
  let models =
    [ model ~favorite:true ~favorite_rank:0 "p" "P" "alpha" "Alpha" ]
  in
  let dialog =
    Tui_dialog.model_dialog ~favorites_at_open:[] ~recent_at_open:[] models
  in
  check "empty snapshot shows no Favorites section"
    (section_values dialog "Favorites" = [])

(* --- free picker: favorites and recents at open --- *)

let () =
  let free_model id name = model ~free:true "opencode" "OpenCode" id name in
  let models =
    [
      {
        (free_model "x" "Xray") with
        favorite = true;
        favorite_rank = Some 0;
      };
      { (free_model "y" "Yankee") with recent_rank = Some 0 };
      free_model "z" "Zulu";
    ]
  in
  let state = Tui_app.create ~width:80 ~height:40 ~models tui in
  let state = Tui_app.open_dialog state Tui_app.Models in
  (match state.Tui_app.dialog with
   | Some (Tui_app.Models, dialog) ->
       check "free picker opens favorites first"
         (dialog.Tui_dialog.free_models
         && values dialog = [ "opencode/x"; "opencode/y"; "opencode/z" ])
   | _ -> failwith "par399: expected free models dialog");
  (* unfavorite x, favorite z, and z becomes most recent; the
     refresh rebuild must keep the open-time order *)
  let state = Tui_app.model_favorite_toggled state "opencode/x" false in
  let state = Tui_app.model_favorite_toggled state "opencode/z" true in
  let models =
    List.map
      (fun (m : Tui_dialog.model_entry) ->
        if m.model_id = "z" then { m with recent_rank = Some 0 }
        else if m.model_id = "y" then { m with recent_rank = Some 1 }
        else m)
      state.Tui_app.models
  in
  let state = Tui_app.set_models state models in
  let state = Tui_app.refresh_model_connect_dialog state in
  match state.Tui_app.dialog with
  | Some (Tui_app.Models, dialog) ->
      check "free refresh keeps the open-time order"
        (values dialog = [ "opencode/x"; "opencode/y"; "opencode/z" ]);
      check "free marker follows the current favorite"
        (marker dialog "opencode/z" = Some (Some "*")
        && marker dialog "opencode/x" = Some None)
  | _ -> failwith "par399: expected free models dialog"

(* --- no-match rebuild: the selected index stands --- *)

let () =
  let integration id name =
    Connect.integration ~id ~name
      ~methods:
        [
          Auth_login.OAuth_method
            { id = "browser"; label = "Sign in"; form = None };
        ]
      ~connections:[] ()
  in
  let integrations =
    [
      integration "alpha" "Alpha";
      integration "beta" "Beta";
      integration "gamma" "Gamma";
      integration "delta" "Delta";
    ]
  in
  let state = Tui_app.create ~width:80 ~height:40 ~integrations tui in
  let state = Tui_app.open_dialog state Tui_app.Connect in
  let state =
    match state.Tui_app.dialog with
    | Some (Tui_app.Connect, dialog) ->
        let dialog = { dialog with Tui_dialog.selected = 3 } in
        let dialog = Tui_dialog.with_filter dialog "zzzzzzzz" in
        check "connect no-match filter shows nothing"
          (values dialog = [] && dialog.Tui_dialog.selected = 3);
        { state with Tui_app.dialog = Some (Tui_app.Connect, dialog) }
    | _ -> failwith "par399: expected connect dialog"
  in
  let state = Tui_app.refresh_model_connect_dialog state in
  match state.Tui_app.dialog with
  | Some (Tui_app.Connect, dialog) ->
      check "connect refresh keeps the standing index"
        (dialog.Tui_dialog.selected = 3);
      let dialog = Tui_dialog.with_filter dialog "" in
      check "clearing the filter reconciles to the standing index"
        (dialog.Tui_dialog.selected = 3)
  | _ -> failwith "par399: expected connect dialog"

let () =
  let state = Tui_app.create ~width:80 ~height:40 tui in
  let state = Tui_app.open_dialog state Tui_app.Palette in
  let state =
    match state.Tui_app.dialog with
    | Some (Tui_app.Palette, dialog) ->
        let dialog = { dialog with Tui_dialog.selected = 5 } in
        let dialog = Tui_dialog.with_filter dialog "zzzzzzzz" in
        check "palette no-match filter shows nothing"
          (values dialog = [] && dialog.Tui_dialog.selected = 5);
        { state with Tui_app.dialog = Some (Tui_app.Palette, dialog) }
    | _ -> failwith "par399: expected palette dialog"
  in
  let state = Tui_app.rebuild_palette_dialog state in
  match state.Tui_app.dialog with
  | Some (Tui_app.Palette, dialog) ->
      check "palette rebuild keeps the standing index"
        (dialog.Tui_dialog.selected = 5);
      let dialog = Tui_dialog.with_filter dialog "" in
      check "palette clear reconciles to the standing index"
        (dialog.Tui_dialog.selected = 5)
  | _ -> failwith "par399: expected palette dialog"

let () = print_endline "par399 ok"
