(* par391: dialogs/palette/connect/model rescan vs opencode
   v2.6.6 (cli-rs dialogs/model.rs, dialogs/integration/mod.rs,
   ui/select.rs, ui/palette.rs, read as text only; par387's
   wheel/remembered-selection/serves/options=[] not repeated).

   Gaps fixed:
   - Sign-in preset: dialogs/model.rs SIGN_IN_DEFAULTS selects
     google-ai-plan/gemini-4-hydrogen at variant high (the TS
     signInDefaults agree); the replica still selected the
     retired gemini-helium, so a hydrogen-only catalog opened
     the picker and a catalog with both picked the wrong model.
     The preset's variant check also read only the assoc table,
     not the catalog entry Local::variants reads.
   - Variants have one source (the catalog entry): the palette's
     variant.list row and model cycling read only the assoc
     table, so a model whose entry carries variants but whose
     assoc row is missing hid the row and cycled variant-less.
   - Refresh rebuild: a catalog/connections refresh rebuilt the
     open model/connect dialog keeping only the filter text and
     the selected index clamped against the *unfiltered* count.
     ui/select.rs options_changed keeps the model row by value
     and category (current is set), the expanded +N more groups
     live as long as the dialog, and the connect index clamps
     within the filtered rows; a connected-state flip reopens
     the model dialog fresh with the filter re-applied. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par391: " ^ name)

let session = Session.create_new ~title:"t" ()

let tui =
  Tui.create ~model:"m" ~provider:"p" ~directory:"/tmp" ~color_enabled:false
    session

let model ?(variants = []) ?family ?recent_rank provider_id provider_name
    model_id name : Tui_dialog.model_entry =
  {
    provider_id;
    provider_name;
    model_id;
    name;
    favorite = false;
    free = false;
    detail_text = None;
    recent_rank;
    favorite_rank = None;
    family;
    variants;
    facts_text = "";
    deprecated = false;
  }

let selected_value dialog =
  match Tui_dialog.selected_option dialog with
  | Some item -> item.Tui_dialog.value
  | None -> ""

let values dialog =
  List.map
    (fun (item : Tui_dialog.item) -> item.value)
    (Tui_dialog.visible_options dialog)

(* --- sign-in preset: gemini-4-hydrogen/high --- *)

let () =
  let models =
    [
      model ~variants:[ "low"; "high" ] "google-ai-plan" "Google AI"
        "gemini-4-hydrogen" "Gemini 4 Hydrogen";
      model "google-ai-plan" "Google AI" "gemini-helium" "Gemini Helium";
    ]
  in
  let state = Tui_app.create ~width:80 ~height:40 ~models tui in
  let state = Tui_app.open_after_sign_in state "google-ai-plan" in
  check "preset closes the dialog" (state.Tui_app.dialog = None);
  check "preset selects hydrogen"
    ((Tui_app.tui state).Tui.provider = "google-ai-plan"
    && (Tui_app.tui state).Tui.model = "gemini-4-hydrogen");
  check "preset sets high from the entry variants"
    (state.Tui_app.variant_current = Some "high");
  (* helium alone is no preset: the picker lists the integration *)
  let models =
    [ model "google-ai-plan" "Google AI" "gemini-helium" "Gemini Helium" ]
  in
  let state = Tui_app.create ~width:80 ~height:40 ~models tui in
  let state = Tui_app.open_after_sign_in state "google-ai-plan" in
  match state.Tui_app.dialog with
  | Some (Tui_app.Models, dialog) ->
      check "helium alone opens the picker"
        (values dialog = [ "google-ai-plan/gemini-helium" ])
  | _ -> failwith "par391: expected models dialog"

(* --- variants from the catalog entry: palette row + cycling --- *)

let () =
  let models =
    [ model ~variants:[ "high" ] "p" "P" "m" "Model M" ]
  in
  let state = Tui_app.create ~width:80 ~height:40 ~models tui in
  let state = Tui_app.open_dialog state Tui_app.Palette in
  (match state.Tui_app.dialog with
   | Some (Tui_app.Palette, dialog) ->
       let dialog = Tui_dialog.with_filter dialog "Switch model variant" in
       check "palette lists variant.list from entry variants"
         (List.mem "variant.list" (values dialog))
   | _ -> failwith "par391: expected palette");
  let models =
    [
      model ~recent_rank:0 "p" "P" "m" "Model M";
      model ~recent_rank:1 ~variants:[ "low"; "high" ] "q" "Q" "n" "Model N";
    ]
  in
  let state = Tui_app.create ~width:80 ~height:40 ~models tui in
  let state, _ = Tui_app.cycle_model state ~favorite:false 1 in
  check "cycle lands on the next recent"
    ((Tui_app.tui state).Tui.model = "n");
  check "cycle carries the entry variants"
    (state.Tui_app.variants = [ "low"; "high" ])

(* --- refresh rebuild: model row by value, groups stay expanded --- *)

let () =
  let models =
    [
      model ~family:"fam" "p" "P" "m2" "Model 2";
      model ~family:"fam" "p" "P" "m1" "Model 1";
      model "p" "P" "m" "Model M";
    ]
  in
  let state = Tui_app.create ~width:80 ~height:40 ~models tui in
  let state = Tui_app.open_dialog state Tui_app.Models in
  let state =
    match state.Tui_app.dialog with
    | Some (Tui_app.Models, dialog) ->
        check "older version starts collapsed"
          (not (List.mem "p/m1" (values dialog)));
        {
          state with
          Tui_app.dialog =
            Some
              ( Tui_app.Models,
                {
                  dialog with
                  Tui_dialog.model_expanded = [ "P" ];
                  filter = "Model";
                  selected = 1;
                } );
        }
    | _ -> failwith "par391: expected models dialog"
  in
  (* the catalog refresh inserts a newer model ahead of the row *)
  let models =
    model ~family:"fam" "p" "P" "m3" "Model 3" :: models
  in
  let state = Tui_app.set_models state models in
  let state = Tui_app.refresh_model_connect_dialog state in
  match state.Tui_app.dialog with
  | Some (Tui_app.Models, dialog) ->
      check "refresh keeps the filter" (dialog.Tui_dialog.filter = "Model");
      check "refresh keeps the group expanded"
        (dialog.Tui_dialog.model_expanded = [ "P" ]
        && List.mem "p/m1" (values dialog));
      check "refresh keeps the row by value"
        (selected_value dialog = "p/m1")
  | _ -> failwith "par391: expected models dialog"

(* --- refresh rebuild: connect index clamps within the filter --- *)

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
        {
          state with
          Tui_app.dialog =
            Some
              ( Tui_app.Connect,
                { dialog with Tui_dialog.filter = "alpha"; selected = 3 } );
        }
    | _ -> failwith "par391: expected connect dialog"
  in
  let state = Tui_app.refresh_model_connect_dialog state in
  match state.Tui_app.dialog with
  | Some (Tui_app.Connect, dialog) ->
      check "connect refresh keeps the filter"
        (dialog.Tui_dialog.filter = "alpha");
      check "connect refresh clamps within the filtered rows"
        (dialog.Tui_dialog.selected = 0
        && selected_value dialog = "alpha")
  | _ -> failwith "par391: expected connect dialog"

(* --- refresh rebuild: connected flip reopens fresh --- *)

let () =
  let free_model =
    { (model "opencode" "OpenCode" "free1" "Free One") with free = true }
  in
  let state =
    Tui_app.create ~width:80 ~height:40 ~models:[ free_model ] tui
  in
  let state = Tui_app.open_dialog state Tui_app.Models in
  (match state.Tui_app.dialog with
   | Some (Tui_app.Models, dialog) ->
       check "signed out shows the free picker"
         dialog.Tui_dialog.free_models
   | _ -> failwith "par391: expected models dialog");
  let state =
    match state.Tui_app.dialog with
    | Some (Tui_app.Models, dialog) ->
        {
          state with
          Tui_app.dialog =
            Some
              ( Tui_app.Models,
                { dialog with Tui_dialog.filter = "zeta"; selected = 0 } );
        }
    | _ -> failwith "par391: expected models dialog"
  in
  (* a provider connects: the reopened dialog lists every model
     with the filter re-applied, selecting its first match *)
  let models =
    [
      free_model;
      model "aaa" "Aaa" "alpha" "Alpha";
      model "zzz" "Zzz" "zeta" "Zeta";
    ]
  in
  let state = Tui_app.set_models state models in
  let state = Tui_app.refresh_model_connect_dialog state in
  match state.Tui_app.dialog with
  | Some (Tui_app.Models, dialog) ->
      check "connected flip leaves the free picker"
        (not dialog.Tui_dialog.free_models);
      check "connected flip keeps the filter"
        (dialog.Tui_dialog.filter = "zeta");
      check "connected flip selects the first match"
        (selected_value dialog = "zzz/zeta")
  | _ -> failwith "par391: expected models dialog"

let () = print_endline "par391 ok"
