(* par311: dialogs/palette/settings/theme/MCP/status/connect
   rescan vs opencode v2.6.6 (packages/tui dialog-select /
   command-palette / dialog-config / dialog-theme-list /
   dialog-mcp / dialog-status / dialog-integration.tsx and
   cli-rs ui/{select,palette}.rs, dialogs/{settings,mcp,
   integration}.rs, read as text only).

   Gaps fixed:
   - connect rename action: hidden when the selected account
     has an identity at all (identity !== undefined / is_some),
     even an empty one; adding/confirm/toast keep the
     truthiness read (par304 had rename shown).
   - DialogSelect optionDescription: grouped, only a
     description equal to its category is suppressed, so an
     empty description under a named category still shows.
   - optionClippedDetail reads optionDescription/optionFooter:
     a category-equal description never clips into the detail
     area, a flattened row's search description/footer count,
     and an empty description never clips.
   - hasDetail: the detail area reserves in either design
     (skill clippedDescriptionDetail is unconditional); the
     settings/model callers gate their detail themselves.
   - focusTarget opens centered (scrollAfterLayout /
     focus_initial), like current: Settings and MCP initial
     rows center instead of revealing at the near edge, and
     clearing the filter reselects them centered.
   - Settings current index is max(0, findIndex) /
     position().unwrap_or(0): an absent or unknown current id
     opens focused on the first setting (legacy current
     marker too) instead of no focus target.
   - palette searchText drops an empty description
     ([id, description].filter(Boolean)).
   - settings Volume format is the f64 Display of
     floor(value * 100 + 0.5): every digit past int range,
     inf spelled out, instead of int_of_float wrapping.
   - toLowerCase is the full Unicode default conversion
     (fuzzy prepare / theme sort): a lowercase filter finds
     Armenian/Cherokee/Coptic/Georgian/Greek-Extended titles,
     not only Latin/Greek/Cyrillic. Final sigma stays the
     documented exception (folds to U+03C3 on both sides). *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par311: " ^ name)

let item value title = Tui_dialog.make_item ~value ~title ()

let () =
  (* --- connect rename hidden: empty identity still hides --- *)
  check "rename hidden empty identity"
    (Connect.rename_hidden ~selected:"cred_1" ~identity:(Some ""));
  check "rename hidden identity"
    (Connect.rename_hidden ~selected:"cred_1" ~identity:(Some "me@x"));
  check "rename shown no identity"
    (not (Connect.rename_hidden ~selected:"cred_1" ~identity:None));
  check "rename hidden on add"
    (Connect.rename_hidden ~selected:"add" ~identity:None);

  (* --- optionDescription grouped/flattened --- *)
  let grouped =
    Tui_dialog.create ~kind:Tui_dialog.Commands ~title:"T"
      ~title_placeholder:"Search"
      [
        Tui_dialog.make_item ~value:"a" ~title:"Alpha" ~category:"Group"
          ~description:"" ();
        Tui_dialog.make_item ~value:"b" ~title:"Beta" ~category:"Group"
          ~description:"Group" ();
        Tui_dialog.make_item ~value:"c" ~title:"Gamma" ~description:"" ();
      ]
  in
  let options = Tui_dialog.visible_options grouped in
  check "empty description under category shows"
    (Tui_dialog.option_description grouped (List.nth options 0) = Some "");
  check "category-equal description suppressed"
    (Tui_dialog.option_description grouped (List.nth options 1) = None);
  check "empty description uncategorized suppressed"
    (Tui_dialog.option_description grouped (List.nth options 2) = None);
  let flat =
    {
      (Tui_dialog.create ~kind:Tui_dialog.Commands ~title:"T"
         ~title_placeholder:"Search" ~flat:true
         [
           Tui_dialog.make_item ~value:"a" ~title:"Alpha"
             ~category:"Group" ~description:"" ();
         ])
      with
      Tui_dialog.filter = "alp";
    }
  in
  check "flattened empty description falls back to none"
    (Tui_dialog.option_description flat
       (List.hd (Tui_dialog.visible_options flat))
     = None);

  (* --- clipped detail reads optionDescription/optionFooter --- *)
  let long_category = String.make 80 'c' in
  let clipped =
    Tui_dialog.create ~kind:Tui_dialog.Commands ~title:"T"
      ~title_placeholder:"Search" ~clipped_description_detail:true
      [
        Tui_dialog.make_item ~value:"a" ~title:"Alpha"
          ~category:long_category ~description:long_category ();
      ]
  in
  check "category-equal description does not clip"
    (Tui_dialog.detail_text ~width:80 ~height:40 ~list_height:5 clipped
     = None);
  let clipped_empty =
    Tui_dialog.create ~kind:Tui_dialog.Commands ~title:"T"
      ~title_placeholder:"Search" ~clipped_description_detail:true
      [
        Tui_dialog.make_item ~value:"a"
          ~title:(String.make 61 't')
          ~category:"Group" ~description:"" ();
      ]
  in
  check "empty description does not clip"
    (Tui_dialog.detail_text ~width:80 ~height:40 ~list_height:5
       clipped_empty
     = None);

  (* --- hasDetail in the legacy design --- *)
  let legacy_detail =
    Tui_dialog.create ~kind:Tui_dialog.Commands ~title:"T"
      ~title_placeholder:"Search" ~new_designs:false
      [ Tui_dialog.make_item ~value:"a" ~title:"Alpha" ~detail:"facts" () ]
  in
  check "detail reserves under legacy designs"
    (Tui_dialog.has_detail ~width:80 ~height:40 ~list_height:5
       legacy_detail);

  (* --- focusTarget opens centered --- *)
  let many =
    List.init 40 (fun i ->
        item (Printf.sprintf "v%02d" i) (Printf.sprintf "Row %02d" i))
  in
  let focused =
    Tui_dialog.create ~kind:Tui_dialog.Commands ~title:"T"
      ~title_placeholder:"Search" ~focus_target:"v20" many
  in
  let layout = Tui_dialog.layout ~width:80 ~height:40 focused in
  check "focus target selected" (focused.selected = 20);
  check "focus target centered on open" (layout.scroll_offset = 13);
  let cleared =
    focused |> fun d -> Tui_dialog.with_filter d "row 2"
    |> fun d -> Tui_dialog.with_filter d ""
  in
  check "clearing filter reselects focus target" (cleared.selected = 20);
  check "clearing filter centers focus target"
    ((Tui_dialog.layout ~width:80 ~height:40 cleared).scroll_offset = 13);

  (* --- Settings: absent/unknown current opens on the first --- *)
  let stored _ = None in
  let settings = Tui_dialogs.config_dialog ~stored () in
  check "settings no current focuses first"
    (settings.focus_target = Some "0" && settings.selected = 0);
  let settings_unknown =
    Tui_dialogs.config_dialog ~current:"no.such" ~stored ()
  in
  check "settings unknown current focuses first"
    (settings_unknown.focus_target = Some "0"
    && settings_unknown.selected = 0);
  let settings_legacy =
    Tui_dialogs.config_dialog ~new_designs:false ~stored ()
  in
  check "settings legacy current marker on first"
    (settings_legacy.current = Some "0");
  let settings_last =
    Tui_dialogs.config_dialog ~current:"debug.devtools" ~stored ()
  in
  let last_index = List.length Tui_dialogs.settings - 1 in
  check "settings deep current selected, not navigated"
    (settings_last.selected = last_index && not settings_last.navigated);
  let settings_cleared =
    settings_unknown |> fun d -> Tui_dialog.with_filter d "mouse"
    |> fun d -> Tui_dialog.with_filter d ""
  in
  check "settings clearing filter reselects first"
    (settings_cleared.selected = 0);

  (* --- MCP initial server focused and centered --- *)
  let servers =
    List.init 40 (fun i ->
        {
          Tui_dialogs.name = Printf.sprintf "s%02d" i;
          status = "connected";
          error = None;
          integration_id = None;
        })
  in
  let mcp = Tui_dialogs.mcp_dialog ~initial:"s20" servers in
  check "mcp initial focus target" (mcp.focus_target = Some "s20");
  check "mcp initial selected" (mcp.selected = 20);
  check "mcp initial centered"
    ((Tui_dialog.layout ~width:80 ~height:40 mcp).scroll_offset = 13);

  (* --- palette searchText drops an empty description --- *)
  let palette =
    Tui_dialog.command_palette
      ~commands:
        [
          Tui_dialog.make_command ~id:"x.y" ~title:"Do thing" ~group:"G"
            ~description:"" ();
        ]
      ()
  in
  check "palette empty description not in search text"
    ((List.hd palette.options).search_text = "x.y");

  (* --- Volume format past int range --- *)
  let volume =
    List.find
      (fun (s : Tui_dialogs.setting) ->
        Tui_dialogs.setting_id s = "attention.volume")
      Tui_dialogs.settings
  in
  check "volume display ordinary"
    (Tui_dialogs.setting_display (Some (Tui_dialogs.SNumber 0.4)) volume
     = "40%");
  check "volume display huge keeps digits"
    (Tui_dialogs.setting_display (Some (Tui_dialogs.SNumber 1e20)) volume
     = "10000000000000000000000%");
  check "volume display infinity"
    (Tui_dialogs.setting_display
       (Some (Tui_dialogs.SNumber Float.infinity))
       volume
     = "inf%");

  (* --- full Unicode lowercase --- *)
  check "lowercase Armenian"
    (Fuzzy.lowercase_string "ԱԲԳ" = "աբգ");
  check "lowercase Cherokee"
    (Fuzzy.lowercase_string "ᎠᎡᎢ" = "ꭰꭱꭲ");
  check "lowercase Greek extended"
    (Fuzzy.lowercase_string "ᾈᾉ" = "ᾀᾁ");
  check "lowercase Coptic" (Fuzzy.lowercase_string "ⲀⲂ" = "ⲁⲃ");
  check "lowercase Georgian Mtavruli"
    (Fuzzy.lowercase_string "ᲐᲑ" = "აბ");
  check "lowercase Deseret"
    (Fuzzy.lowercase_string "𐐀𐐁" = "𐐨𐐩");
  check "lowercase Kelvin/Angstrom/dotted I"
    (Fuzzy.lowercase_string "KÅİ" = "kåi̇");
  check "theme sort folds Armenian"
    (Fuzzy.sort_lowercase [ "Բeta"; "ալpha" ] = [ "ալpha"; "Բeta" ]);
  let armenian =
    {
      (Tui_dialog.create ~kind:Tui_dialog.Commands ~title:"T"
         ~title_placeholder:"Search"
         [ item "a" "Ալֆա"; item "b" "Beta" ])
      with
      Tui_dialog.filter = "ալ";
    }
  in
  check "lowercase filter finds Armenian title"
    (List.map
       (fun (o : Tui_dialog.item) -> o.value)
       (Tui_dialog.visible_options armenian)
     = [ "a" ]);

  print_endline "par311 ok"
