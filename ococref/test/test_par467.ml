(* par467: dialogs/palette/connect/model rescan vs opencode
   v2.6.6 (cli-rs dialogs/free_models.rs + dialogs/model.rs,
   local model_pref.rs Model::key, read as text only).

   Gap fixed: the free-models picker captures its favorites and
   recents at open as Model::key strings
   ("<providerID>/<modelID>"), so "a/b"+"c" and "a"+"b/c" share
   one snapshot entry and both sort as favored / share a recent
   rank. The replica read the snapshots by provider/model pair
   (right for the connected catalog, whose snapshots are Model
   structs), so only the truly favorited twin led the free list.
   The favorite marker still reads favorite_now by pair. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par467: " ^ name)

let model ?(favorite = false) ?favorite_rank ?recent_rank provider_id
    provider_name model_id name : Tui_dialog.model_entry =
  {
    provider_id;
    provider_name;
    model_id;
    name;
    favorite;
    free = true;
    detail_text = None;
    recent_rank;
    favorite_rank;
    family = None;
    variants = [];
    facts_text = "";
    deprecated = false;
  }

let titles dialog =
  List.map
    (fun (item : Tui_dialog.item) -> item.title)
    (Tui_dialog.visible_options dialog)

(* the twins: one joined key "a/b/c", two models *)
let plain = model "p" "P" "m" "Plain"
let zebra = model "a/b" "AB" "c" "Zebra"

(* --- favorite snapshot is a key: both twins favored --- *)

let () =
  let yak =
    model ~favorite:true ~favorite_rank:0 "a" "A" "b/c" "Yak"
  in
  let dialog =
    Tui_dialog.model_dialog ~connected:false [ plain; zebra; yak ]
  in
  check "free list: key twin shares the favorite entry"
    (titles dialog = [ "Zebra"; "Yak"; "Plain" ]);
  (* the marker is favorite_now by pair: Zebra carries none *)
  let zebra_row =
    List.find
      (fun (item : Tui_dialog.item) -> item.title = "Zebra")
      (Tui_dialog.visible_options dialog)
  in
  check "marker stays pair-exact" (zebra_row.footer = None);
  let yak_row =
    List.find
      (fun (item : Tui_dialog.item) -> item.title = "Yak")
      (Tui_dialog.visible_options dialog)
  in
  check "favorited twin marked" (yak_row.footer = Some "*");
  (* search priority reads the same key snapshot *)
  let plain = model "p" "P" "m" "Twin" in
  let zebra = model "a/b" "AB" "c" "Twin" in
  let yak =
    model ~favorite:true ~favorite_rank:0 "a" "A" "b/c" "Twin"
  in
  let dialog =
    Tui_dialog.model_dialog ~connected:false [ plain; zebra; yak ]
  in
  let dialog = Tui_dialog.with_filter dialog "twin" in
  check "free search: key twin shares favorite priority"
    (List.map
       (fun (item : Tui_dialog.item) -> item.model_identity)
       (Tui_dialog.visible_options dialog)
    = [ Some ("a/b", "c"); Some ("a", "b/c"); Some ("p", "m") ])

(* --- recent snapshot is a key: both twins share the rank --- *)

let () =
  let yak = model ~recent_rank:0 "a" "A" "b/c" "Yak" in
  let dialog =
    Tui_dialog.model_dialog ~connected:false [ plain; zebra; yak ]
  in
  check "free list: key twin shares the recent rank"
    (titles dialog = [ "Zebra"; "Yak"; "Plain" ])

(* --- connected catalog snapshots stay pairs (model.rs) --- *)

let () =
  let yak =
    model ~favorite:true ~favorite_rank:0 "a" "A" "b/c" "Yak"
  in
  let dialog = Tui_dialog.model_dialog [ plain; zebra; yak ] in
  let favorites =
    Tui_dialog.visible_options dialog
    |> List.filter (fun (item : Tui_dialog.item) ->
           item.category = Some "Favorites")
  in
  check "connected favorites section is the favorited pair only"
    (List.map (fun (item : Tui_dialog.item) -> item.title) favorites
    = [ "Yak" ])

let () = print_endline "test_par467 ok"
