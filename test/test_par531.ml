(* par531: dialogs/palette/connect/model rescan vs opencode
   v2.6.6 (source read as text only, never compiled or run:
   tui component/{command-palette,dialog-model,dialog-model-free,
   dialog-integration,model-options}.tsx, util/{model,
   connected-provider}.ts, model-preference.ts, ui/dialog-select.tsx;
   cli-rs dialogs/{palette,model,free_models,agent,variant,skill,
   mcp,stash,usage}.rs, dialogs/integration/{mod,form}.rs,
   ui/{palette,select}.rs).

   No provable semantic difference found in this pass: palette
   Suggested/settings/session rows, model catalog and free-model
   search, connect list/manage/method/form decisions, and the
   select movement/filter rules were rechecked against the Rust
   dialogs (the replica's reference where TS and Rust differ)
   and matched. Zero library changes; the probes below pin edge
   semantics verified during the rescan that earlier lines
   (par475/499/503/515/519/523/527) did not pin. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par531: " ^ name)

let values dialog =
  List.map
    (fun (item : Tui_dialog.item) -> item.value)
    (Tui_dialog.visible_options dialog)

(* --- command-palette.tsx / ui/palette.rs: Suggested duplicates
   lead in registry order, settings join only while filtering --- *)

let () =
  let setting : Tui_dialog.palette_setting =
    {
      setting_id = "theme.name";
      setting_title = "Theme";
      setting_category = "Appearance";
      setting_keywords = [ "color scheme" ];
    }
  in
  let dialog =
    Tui_dialog.command_palette ~has_sessions:true ~connected:false
      ~settings:[ setting ] ()
  in
  let suggested =
    values dialog
    |> List.filter (fun value ->
           String.length value > 10
           && String.sub value 0 10 = "suggested:")
  in
  check "palette suggested order"
    (suggested
    = [
        "suggested:session.list";
        "suggested:session.new";
        "suggested:model.list";
        "suggested:provider.connect";
        "suggested:opencode.settings";
      ]);
  check "palette settings hidden unfiltered"
    (not (List.mem "setting:theme.name" (values dialog)));
  (* a connected user loses the connect suggestion, and the
     home palette loses session.new's (route is not a session) *)
  let connected =
    Tui_dialog.command_palette ~home:true ~has_sessions:true
      ~connected:true ()
  in
  check "palette suggested gates"
    (not (List.mem "suggested:provider.connect" (values connected))
    && not (List.mem "suggested:session.new" (values connected))
    && List.mem "suggested:session.list" (values connected));
  (* filtering by a setting keyword surfaces the setting row,
     with its Settings footer, and no Suggested duplicates *)
  let filtered =
    Tui_dialog.command_palette ~settings:[ setting ]
      ~filter:"color scheme" ()
  in
  let rows = Tui_dialog.visible_options filtered in
  check "palette setting row while filtering"
    (List.exists
       (fun (item : Tui_dialog.item) ->
         item.value = "setting:theme.name"
         && item.search_footer = Some "Settings \xc2\xb7 Appearance")
       rows);
  check "palette no suggested while filtering"
    (List.for_all
       (fun (item : Tui_dialog.item) ->
         not
           (String.length item.value > 10
           && String.sub item.value 0 10 = "suggested:"))
       rows)

(* --- util/model.ts parse / formatRef / switchLabel --- *)

let () =
  let parsed = Tui_util.parse_model "openrouter/x-ai/grok-4.7" in
  check "model parse keeps slashes in the id"
    (parsed.provider_id = "openrouter"
    && parsed.model_id = "x-ai/grok-4.7" && parsed.variant = None);
  let bare = Tui_util.parse_model "noslash" in
  check "model parse without slash"
    (bare.provider_id = "noslash" && bare.model_id = "");
  let empty = Tui_util.parse_model "" in
  check "model parse empty"
    (empty.provider_id = "" && empty.model_id = "");
  check "model formatRef drops only an absent variant"
    (Tui_util.format_model_ref
       { provider_id = "p"; model_id = "m"; variant = None }
     = "p/m"
    && Tui_util.format_model_ref
         { provider_id = "p"; model_id = "m"; variant = Some "" }
       = "p/m/"
    && Tui_util.format_model_ref
         { provider_id = "p"; model_id = "m"; variant = Some "high" }
       = "p/m/high");
  let model variant : Tui_util.model_ref =
    { provider_id = "p"; model_id = "m"; variant }
  in
  (* same model, new variant: the variant line, default spelled *)
  check "switchLabel variant only"
    (Tui_util.switch_label ~previous:(model (Some "low"))
       (model (Some "high"))
     = "Switched variant to high"
    && Tui_util.switch_label ~previous:(model (Some "low")) (model None)
       = "Switched variant to default");
  (* a different model with a known name: variant in parens,
     except default and the empty string, which stay silent *)
  let models = [ ("p", "m", "Model One") ] in
  check "switchLabel named model"
    (Tui_util.switch_label ~models (model (Some "high"))
     = "Switched model to Model One (high)"
    && Tui_util.switch_label ~models (model (Some "default"))
       = "Switched model to Model One"
    && Tui_util.switch_label ~models (model (Some ""))
       = "Switched model to Model One");
  check "switchLabel unknown model falls back to the ref"
    (Tui_util.switch_label ~models:[ ("q", "m", "Other") ]
       (model (Some "high"))
     = "Switched model to p/m/high")

(* --- dialogs/model.rs + free_models.rs search --- *)

let entry ?(favorite = false) ?(free = false) ?favorite_rank
    ?recent_rank ?(family = None) ?(variants = []) ?(deprecated = false)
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
    family;
    variants;
    facts_text = "";
    deprecated;
  }

let () =
  (* the free picker searches titles only: a provider name that
     no title carries finds nothing, where the connected
     catalog search would name the provider *)
  let models =
    [
      entry ~free:true "opencode" "OpenCode" "ember" "Ember Free";
      entry ~free:true "opencode" "OpenCode" "iceman" "Iceman Free";
      entry "anthropic" "Anthropic" "claude" "Claude Paid";
    ]
  in
  let free_dialog =
    Tui_dialog.model_dialog ~connected:false ~color_enabled:false models
  in
  check "free dialog lists free models only"
    (values free_dialog = [ "opencode/ember"; "opencode/iceman" ]);
  let by_provider =
    Tui_dialog.with_filter free_dialog "opencode"
  in
  check "free search reads titles only"
    (values by_provider = []);
  let by_title = Tui_dialog.with_filter free_dialog "iceman" in
  check "free search finds a title"
    (values by_title = [ "opencode/iceman" ]);
  (* connected: a slash search with an empty provider side
     matches every provider, the model side still filters *)
  let connected =
    Tui_dialog.model_dialog ~connected:true ~color_enabled:false models
  in
  let slash = Tui_dialog.with_filter connected "/claude" in
  check "model slash empty provider side"
    (values slash = [ "anthropic/claude" ]);
  let slash_provider =
    Tui_dialog.with_filter connected "anthropic/"
  in
  check "model slash empty model side lists the provider"
    (values slash_provider = [ "anthropic/claude" ])

(* --- dialogs/integration/mod.rs connected toast --- *)

let credential id label : Auth_models.connection =
  Auth_models.Credential_connection
    { id; label; method_name = "oauth"; status = None; identity = None }

let integration ~id ~name ?(connections = []) () =
  Connect.integration ~id ~name ~methods:[] ~connections ()

let () =
  (* the first credential that was not there before names the
     toast, unless its label already starts with the
     integration name; env connections never count as added *)
  let updated =
    integration ~id:"opencode" ~name:"OpenCode"
      ~connections:
        [
          Auth_models.Env_connection { name = "OPENCODE_API_KEY"; status = None };
          credential "old" "Old Org";
          credential "new" "Acme Org";
        ]
      ()
  in
  check "connected toast names the added credential"
    (Connect.connected_toast ~integration_name:"OpenCode"
       ~before_ids:[ "old" ] ~updated:(Some updated)
     = "Connected OpenCode as Acme Org");
  check "connected toast silent when nothing was added"
    (Connect.connected_toast ~integration_name:"OpenCode"
       ~before_ids:[ "old"; "new" ] ~updated:(Some updated)
     = "Connected OpenCode");
  let prefixed =
    integration ~id:"opencode" ~name:"OpenCode"
      ~connections:[ credential "new" "OpenCode Workspace" ] ()
  in
  check "connected toast label prefixed by the integration"
    (Connect.connected_toast ~integration_name:"OpenCode" ~before_ids:[]
       ~updated:(Some prefixed)
     = "Connected OpenCode");
  let empty_label =
    integration ~id:"opencode" ~name:"OpenCode"
      ~connections:[ credential "new" "" ] ()
  in
  check "connected toast empty label still reads as"
    (Connect.connected_toast ~integration_name:"OpenCode" ~before_ids:[]
       ~updated:(Some empty_label)
     = "Connected OpenCode as ");
  check "connected toast without an updated list"
    (Connect.connected_toast ~integration_name:"OpenCode" ~before_ids:[]
       ~updated:None
     = "Connected OpenCode")

(* --- ui/select.rs movement and filter selection --- *)

let () =
  let items =
    List.init 8 (fun i ->
        Tui_dialog.make_item
          ~value:(string_of_int i)
          ~title:("Item " ^ string_of_int i)
          ())
  in
  let dialog =
    Tui_dialog.create ~kind:Tui_dialog.Commands ~title:"T"
      ~title_placeholder:"Search" ~color_enabled:false items
  in
  (* page keys wrap to the opposite end, not modulo: from row
     5 a page down lands on row 0, not row 7 *)
  let at5 = { dialog with selected = 5 } in
  check "select page down wraps to the top"
    ((Tui_dialog.move at5 10).selected = 0);
  check "select page up wraps to the bottom"
    ((Tui_dialog.move at5 (-10)).selected = 7);
  check "select step wraps both ways"
    ((Tui_dialog.move { dialog with selected = 7 } 1).selected = 0
    && (Tui_dialog.move dialog (-1)).selected = 7);
  (* a filter with no match leaves the selected index standing;
     clearing it reconciles back to that row, not the top *)
  let filtered = Tui_dialog.with_filter at5 "zzzz" in
  check "select no-match filter keeps the index"
    (filtered.selected = 5 && values filtered = []);
  let cleared = Tui_dialog.with_filter filtered "" in
  check "select clearing a no-match filter keeps the row"
    (cleared.selected = 5);
  (* home/end on an empty list move nothing *)
  let empty =
    Tui_dialog.create ~kind:Tui_dialog.Commands ~title:"T"
      ~title_placeholder:"Search" ~color_enabled:false []
  in
  let end_dialog, _ =
    Tui_dialog.step_bound [] (Some "end") empty Tui_dialog.Other
  in
  check "select end on empty stands" (end_dialog.selected = 0)

(* --- dialogs/integration/form.rs text answers --- *)

let field ?(required = false) field_type : Auth_login.form_field =
  Auth_login.form_field ~required ~key:"k" field_type

let () =
  (* a number answer parses as Rust f64: hex does not parse,
     inf/nan spellings do and then fail validation as
     non-finite, an empty required answer is 0 *)
  let number = field ~required:true "number" in
  check "form number hex does not parse"
    (Connect.form_text_value number "0x10" = Some (Json.String "0x10"));
  check "form number empty required is zero"
    (Connect.form_text_value number "  " = Some (Json.Number "0"));
  check "form number dotted forms parse"
    (Connect.form_text_value number ".5" = Some (Json.Number "0.5")
    && Connect.form_text_value number "5." = Some (Json.Number "5")
    && Connect.form_text_value number "+1e2" = Some (Json.Number "100"));
  let optional = field "number" in
  check "form number empty optional is skipped"
    (Connect.form_text_value optional " " = None);
  check "form validate rejects a non-finite number"
    (Connect.form_validate_value number
       (Connect.form_text_value number "inf")
     = Some "Expected a number");
  (* a string answer trims (Rust whitespace) before validation *)
  let text = field ~required:true "string" in
  check "form string trims"
    (Connect.form_text_value text "  hello \xc2\x85"
     = Some (Json.String "hello"))
