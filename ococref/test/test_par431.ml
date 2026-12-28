(* par431: dialogs/palette/connect/model rescan vs opencode
   v2.6.6 (cli-rs dialogs/model.rs, dialog-model.tsx,
   core plugin/provider/google-ai-plan.ts, read as text only).

   Gaps fixed:
   - Sign-in preset: SIGN_IN_DEFAULTS / signInDefaults select
     google-ai-plan/gemini-helium at variant high. The replica
     selected gemini-4-hydrogen (a post-2.6.6 reading, par391),
     so a catalog with both picked the wrong model and a
     helium-only catalog opened the picker. The google-ai-plan
     catalog also dropped gemini-helium, the first model in
     google-ai-plan.ts `models`, so the preset could never fire
     on a real catalog.
   - Discovering empty view: dialogs/model.rs empty_view is the
     Loading models… spinner for the whole discovery window
     whenever the catalog rows are empty. The replica only
     showed it for a wholly empty model list, so an integration
     whose models are all deprecated (Catalog drops them, no
     rows) read "No items available" while still discovering.
   - Model identity is a struct (Row.value: Model), not the
     joined "provider/model" string: a provider id holding "/"
     split into the wrong model id in the search keys/tier, and
     "a/b"+"c" shared favorites-at-open/recent/order entries
     with "a"+"b/c". Search and the snapshots now read the
     provider/model pair. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par431: " ^ name)

let session = Session.create_new ~title:"t" ()

let tui =
  Tui.create ~model:"m" ~provider:"p" ~directory:"/tmp" ~color_enabled:false
    session

let model ?(variants = []) ?(favorite = false) ?favorite_rank ?recent_rank
    ?(deprecated = false) provider_id provider_name model_id name :
    Tui_dialog.model_entry =
  {
    provider_id;
    provider_name;
    model_id;
    name;
    favorite;
    free = false;
    detail_text = None;
    recent_rank;
    favorite_rank;
    family = None;
    variants;
    facts_text = "";
    deprecated;
  }

let values dialog =
  List.map
    (fun (item : Tui_dialog.item) -> item.value)
    (Tui_dialog.visible_options dialog)

(* --- sign-in preset: gemini-helium/high --- *)

let () =
  let models =
    [
      model "google-ai-plan" "Google AI" "gemini-4-hydrogen"
        "Gemini 4 Hydrogen";
      model ~variants:[ "low"; "high" ] "google-ai-plan" "Google AI"
        "gemini-helium" "Gemini Helium";
    ]
  in
  let state = Tui_app.create ~width:80 ~height:40 ~models tui in
  let state = Tui_app.open_after_sign_in state "google-ai-plan" in
  check "preset closes the dialog" (state.Tui_app.dialog = None);
  check "preset selects helium, not hydrogen"
    ((Tui_app.tui state).Tui.provider = "google-ai-plan"
    && (Tui_app.tui state).Tui.model = "gemini-helium");
  check "preset sets high" (state.Tui_app.variant_current = Some "high");
  (* hydrogen alone is no preset: the picker lists the integration *)
  let models =
    [
      model "google-ai-plan" "Google AI" "gemini-4-hydrogen"
        "Gemini 4 Hydrogen";
    ]
  in
  let state = Tui_app.create ~width:80 ~height:40 ~models tui in
  let state = Tui_app.open_after_sign_in state "google-ai-plan" in
  match state.Tui_app.dialog with
  | Some (Tui_app.Models, dialog) ->
      check "hydrogen alone opens the picker"
        (values dialog = [ "google-ai-plan/gemini-4-hydrogen" ])
  | _ -> failwith "par431: expected models dialog"

(* --- google-ai-plan catalog: helium first --- *)

let () =
  let google : Models_catalog.snapshot =
    {
      provider = Models_catalog.empty_provider "google";
      models =
        [
          Models_catalog.empty_model "google" "gemini-4-hydrogen";
          Models_catalog.empty_model "google" "gemini-helium";
          Models_catalog.empty_model "google" "other";
        ];
      environment = [];
    }
  in
  let plan = Subscription_models.google_plan_snapshot google in
  check "helium leads the plan catalog"
    (List.map
       (fun (m : Models_catalog.model_info) -> (m.id, m.name))
       plan.models
    = [
        ("gemini-helium", "Gemini Helium");
        ("gemini-4-hydrogen", "Gemini 4 Hydrogen");
      ]);
  check "plan models are free"
    (List.for_all
       (fun (m : Models_catalog.model_info) -> m.cost = [])
       plan.models)

(* --- discovering: deprecated-only list still loads --- *)

let () =
  let models =
    [
      model ~deprecated:true "anthropic" "Anthropic" "claude-old"
        "Claude Old";
    ]
  in
  let state = Tui_app.create ~width:80 ~height:40 ~models tui in
  let state = Tui_app.open_after_sign_in state "anthropic" in
  (match state.Tui_app.dialog with
   | Some (Tui_app.Models, dialog) ->
       check "deprecated-only rows are empty" (values dialog = []);
       check "deprecated-only still discovering" dialog.empty_spinner;
       check "loading text"
         (Tui_dialog.empty_message dialog = "Loading models\xe2\x80\xa6")
   | _ -> failwith "par431: expected models dialog");
  (* a live model ends the loading row: rows show, no spinner *)
  let models =
    [
      model ~deprecated:true "anthropic" "Anthropic" "claude-old"
        "Claude Old";
      model "anthropic" "Anthropic" "claude-new" "Claude New";
    ]
  in
  let state = Tui_app.create ~width:80 ~height:40 ~models tui in
  let state = Tui_app.open_after_sign_in state "anthropic" in
  match state.Tui_app.dialog with
  | Some (Tui_app.Models, dialog) ->
      check "live row shows" (values dialog = [ "anthropic/claude-new" ]);
      check "no spinner with rows" (not dialog.empty_spinner)
  | _ -> failwith "par431: expected models dialog"

(* --- model identity: provider id holding "/" --- *)

let () =
  let zebra = model "a/b" "P" "c" "Zebra" in
  let yak =
    model ~favorite:true ~favorite_rank:0 "a" "P" "b/c" "Yak"
  in
  let dialog = Tui_dialog.model_dialog [ zebra; yak ] in
  check "snapshot keeps the pair"
    (dialog.Tui_dialog.model_favorites_at_open = Some [ ("a", "b/c") ]);
  let favorites =
    Tui_dialog.visible_options dialog
    |> List.filter (fun (item : Tui_dialog.item) ->
           item.category = Some "Favorites")
  in
  check "favorites section is the favorited model, not its namesake"
    (List.map (fun (item : Tui_dialog.item) -> item.title) favorites
    = [ "Yak" ]);
  let identities =
    Tui_dialog.visible_options dialog
    |> List.filter_map (fun (item : Tui_dialog.item) -> item.model_identity)
  in
  check "rows carry both identities"
    (List.mem ("a/b", "c") identities && List.mem ("a", "b/c") identities);
  (* search reads model_id as a field: "c" is Zebra's whole model
     id, only a fuzzy tail of Yak's "b/c" *)
  let dialog = Tui_dialog.with_filter dialog "c" in
  let titles =
    List.map
      (fun (item : Tui_dialog.item) -> item.title)
      (Tui_dialog.visible_options dialog)
  in
  check "search finds both" (List.mem "Zebra" titles && List.mem "Yak" titles)

let () = print_endline "test_par431 ok"
