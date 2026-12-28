(* par319: TUI dialogs/palette/connect/model-picker/settings
   rescan vs opencode v2.6.6 (packages/cli-rs/crates/tui/src/
   dialogs/{palette,model,free_models,settings}.rs,
   dialogs/integration/{mod,form}.rs, ui/{palette,select}.rs;
   read as text only). Avoids the par311/par315 items.

   Gaps fixed:
   - free-models search: equal fuzzysort scores keep server
     order (not heap order, not recent order), favorites at
     open first (free_models.rs options).
   - model picker not connected with a named integration: no
     categories, no version collapsing, no Favorites/Recent
     sections; free-first catalog with favorites at open first
     (model.rs Catalog::options).
   - select filter clear: a gone focusTarget/current leaves
     the preserved selection, and a gone remembered row
     reconciles to the clamped index (ui/select.rs
     filter_changed/options_changed).
   - connect link rows count characters, not display width or
     UTF-16 units, width saturates at 0, second row is
     select::truncate (integration link_text).
   - connect form numbers read as Rust when_string / text
     initial (whole numbers bare, no exponent), so a `when`
     on 1e2 matches the multiselect string "100" and a number
     default 1.0 prefills "1" (integration/form.rs). *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par319: " ^ name)

let entry ?(provider_id = "openai") ?(provider_name = "OpenAI")
    ?(favorite = false) ?(free = false) ?recent_rank ?family id name :
    Tui_dialog.model_entry =
  {
    provider_id;
    provider_name;
    model_id = id;
    name;
    favorite;
    free;
    detail_text = None;
    recent_rank;
    favorite_rank = (if favorite then Some 0 else None);
    family;
    variants = [];
    facts_text = "";
    deprecated = false;
  }

let values dialog =
  Tui_dialog.visible_options dialog
  |> List.map (fun (item : Tui_dialog.item) -> item.value)

let () =
  (* --- free-models search order --- *)
  let dialog =
    Tui_dialog.model_dialog ~connected:false
      [
        entry ~free:true ~recent_rank:1 "a" "Alpha One";
        entry ~free:true ~recent_rank:0 "b" "Alpha Two";
        entry ~free:true ~favorite:true "c" "Alpha Six";
      ]
  in
  check "free unfiltered favorite then recent"
    (values dialog = [ "openai/c"; "openai/b"; "openai/a" ]);
  let dialog = Tui_dialog.with_filter dialog "alpha" in
  check "free search favorite, then server order on equal scores"
    (values dialog = [ "openai/c"; "openai/a"; "openai/b" ]);

  (* --- model picker, not connected, integration named --- *)
  let dialog =
    Tui_dialog.model_dialog ~connected:false
      ~integration_id:"openai" ~integration_name:"OpenAI"
      [
        entry ~family:"gpt" "gpt-6" "GPT-6 Sol";
        entry ~family:"gpt" "gpt-5" "GPT-5 Sol";
        entry ~free:true "free-1" "Free One";
        entry ~favorite:true "fav-1" "Favorite One";
      ]
  in
  check "not-connected integration list order"
    (values dialog
     = [ "openai/fav-1"; "openai/free-1"; "openai/gpt-6"; "openai/gpt-5" ]);
  check "not-connected integration rows uncategorized, uncollapsed"
    (Tui_dialog.visible_options dialog
     |> List.for_all (fun (item : Tui_dialog.item) ->
            item.category = Some "" && item.model_more = None
            && item.model_hidden = None));

  (* --- filter clear selection --- *)
  let commands =
    Tui_dialog.create ~kind:Tui_dialog.Commands ~title:"Commands"
      ~title_placeholder:"Search commands" ~flat:true
      ~current:"gone" ~preserve_selection:true
      [
        Tui_dialog.make_item ~value:"a" ~title:"Alpha" ();
        Tui_dialog.make_item ~value:"b" ~title:"Beta" ();
        Tui_dialog.make_item ~value:"c" ~title:"Gamma" ();
      ]
  in
  let filtered = Tui_dialog.with_filter commands "beta" in
  check "filter selects first match" (filtered.selected = 0);
  let cleared = Tui_dialog.with_filter filtered "" in
  check "clear with gone current keeps preserved row"
    (cleared.selected = 1);
  let stale =
    { commands with filter = "beta"; selected = 10; preserve_selection = false }
  in
  let cleared = Tui_dialog.with_filter stale "" in
  (* par323: options_changed keeps the remembered row whenever
     a current exists to reselect, preserveSelection or not;
     the gone current leaves Beta standing at its cleared
     index instead of the clamped stale index *)
  check "clear keeps remembered row over stale index"
    (cleared.selected = 1);

  (* --- connect link rows --- *)
  let wide =
    "https://example.com/"
    ^ String.concat "" (List.init 30 (fun _ -> "\u{4e2d}"))
  in
  check "link rows count chars not cells"
    (Connect.link_rows ~terminal_width:80 wide = [ wide ]);
  check "link rows width saturates at zero"
    (Connect.link_rows ~terminal_width:2 "abc" = [ ""; "\u{2026}" ]);
  (match
     Connect.link_rows ~terminal_width:40 (String.make 100 'x')
   with
   | [ first; second ] ->
       check "link second row truncate chars"
         (first = String.make 32 'x'
         && second = String.make 31 'x' ^ "\u{2026}")
   | _ -> check "link second row truncate chars" false);
  let cjk = String.concat "" (List.init 30 (fun _ -> "\u{4e2d}")) in
  (match
     Connect.link_rows ~terminal_width:40
       (cjk ^ "/" ^ String.make 40 'a')
   with
   | [ first; _ ] ->
       check "link break after separator by chars" (first = cjk ^ "/")
   | _ -> check "link break after separator by chars" false);

  (* --- connect form numbers --- *)
  let field ?when_ ?default key field_type =
    Auth_login.form_field ?when_ ?default ~key field_type
  in
  check "form number whole bare"
    (Connect.form_number_text 1.0 = "1"
    && Connect.form_number_text 100.0 = "100"
    && Connect.form_number_text (-0.0) = "-0");
  check "form number no exponent"
    (Connect.form_number_text 0.0000001 = "0.0000001"
    && Connect.form_number_text 1.5 = "1.5");
  check "form number inf/nan"
    (Connect.form_number_text Float.infinity = "inf"
    && Connect.form_number_text Float.nan = "NaN");
  check "form text initial number spelling"
    (Connect.form_text_initial
       (field ~default:(Json.Number "1.0") "n" "number")
     = "1"
    && Connect.form_text_initial
         (field ~default:(Json.Number "1e2") "n" "number")
       = "100"
    && Connect.form_text_initial
         (field ~default:(Json.Number "0.0000001") "n" "number")
       = "0.0000001");
  let gated =
    field
      ~when_:[ ("mode", "eq", Json.Number "1e2") ]
      "extra" "string"
  in
  check "when array matches when_string number"
    (Connect.form_field_active gated
       [ ("mode", Json.Array [ Json.String "100" ]) ]
    && not
         (Connect.form_field_active gated
            [ ("mode", Json.Array [ Json.String "1e2" ]) ]));
  print_endline "par319 ok"
