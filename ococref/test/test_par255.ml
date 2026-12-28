open Ocaml_opencode_lib

(* par255: theme system / syntax-highlight colors vs opencode v2.6.6
   (packages/theme/src/tui/{schema,expand,resolve,select,syntax,
   v1-migrate,v1-migrate-new-designs}.ts, packages/tui/src/theme/*,
   context/theme.tsx, assets/v2/opencode.json). *)

let check name condition =
  if not condition then failwith ("test_par255: " ^ name)

let hex color = Tui_theme.to_hex color

let classic =
  match Tui_themes.opencode_classic_document with
  | Some document -> document
  | None -> failwith "classic document"

let set_path json path value =
  let rec go json = function
    | [] -> value
    | key :: rest -> (
        match json with
        | Json.Object fields ->
            let child =
              Option.value (List.assoc_opt key fields)
                ~default:(Json.Object [])
            in
            Json.Object
              ((key, go child rest) :: List.remove_assoc key fields)
        | _ -> Json.Object [ (key, go (Json.Object []) rest) ])
  in
  go json path

let remove_path json path =
  let rec go json = function
    | [] -> json
    | [ key ] -> (
        match json with
        | Json.Object fields -> Json.Object (List.remove_assoc key fields)
        | _ -> json)
    | key :: rest -> (
        match json with
        | Json.Object fields ->
            let child =
              Option.value (List.assoc_opt key fields)
                ~default:(Json.Object [])
            in
            Json.Object
              ((key, go child rest) :: List.remove_assoc key fields)
        | _ -> json)
  in
  go json path

let get_path json path =
  List.fold_left
    (fun acc key -> Option.bind acc (Json.find key))
    (Some json) path

let resolve_ok name document mode =
  match Tui_themes.resolve_v2 ~name document mode with
  | Ok theme -> theme
  | Error message -> failwith (name ^ ": " ^ message)

let resolve_error name document =
  match Tui_themes.resolve_v2 ~name document Tui_theme.Dark with
  | Ok _ -> failwith (name ^ " should fail")
  | Error message -> message

let () =
  (* --- default opencode tokens (assets/v2/opencode.json) --- *)
  let dark = Tui_theme.opencode_dark and light = Tui_theme.opencode_light in
  check "dark selected interactive400"
    (hex dark.text_action_primary.selected = "#7699fe");
  check "dark focused text base"
    (hex dark.text_action_primary.focused = "#ffffff");
  check "dark bg focused interactive600"
    (hex dark.background_action_primary.focused = "#23344b");
  check "dark selection" (hex dark.text_selection = "#ffffff"
                          && hex dark.background_selection = "#23344b");
  check "dark formfield interactive400"
    (hex dark.text_formfield.focused = "#7699fe");
  check "dark find defaults"
    (hex dark.find_text_current = "#ffffff"
    && hex dark.find_background_current = "#23344b"
    && hex dark.find_background_match = "#303030");
  check "light selected interactive400"
    (hex light.text_action_primary.selected = "#6c8ffe");
  check "light bg focused interactive600"
    (hex light.background_action_primary.focused = "#d3ddf8");
  check "light focused text base"
    (hex light.text_action_primary.focused = "#101010");
  check "selection contrast dark"
    (Tui_themes.contrast dark.text_selection dark.background_selection >= 4.5);
  check "selection contrast light"
    (Tui_themes.contrast light.text_selection light.background_selection
    >= 4.5);
  (* classic keeps the orange primary *)
  let classic_dark = resolve_ok "opencode-classic" classic Tui_theme.Dark in
  check "classic bg focused orange"
    (hex classic_dark.background_action_primary.focused = "#fab283");
  check "classic dialog footer muted"
    (hex classic_dark.dialog_footer_text_muted = "#808080");

  (* --- single-mode documents select the available mode --- *)
  let light_only = remove_path classic [ "dark" ] in
  let theme = resolve_ok "light-only" light_only Tui_theme.Dark in
  check "light-only mode" (theme.mode = Tui_theme.Light);
  check "light-only bg" (hex theme.background_base = "#ffffff");
  let dark_only = remove_path classic [ "light" ] in
  let theme = resolve_ok "dark-only" dark_only Tui_theme.Light in
  check "dark-only mode" (theme.mode = Tui_theme.Dark);
  let registry =
    Tui_themes.set_custom_themes Tui_themes.empty_registry
      [ ("light-only", light_only) ]
  in
  check "theme_modes light-only"
    (Tui_themes.theme_modes registry "light-only" = [ Tui_theme.Light ]);
  check "supports_mode"
    (Tui_themes.supports_mode registry "light-only" Tui_theme.Light
    && not (Tui_themes.supports_mode registry "light-only" Tui_theme.Dark));
  check "theme_modes opencode"
    (Tui_themes.theme_modes registry "opencode"
    = [ Tui_theme.Light; Tui_theme.Dark ]);

  (* --- broken v2 documents: Invalid theme wording (oracle U.1) --- *)
  let broken name document expected =
    check name (resolve_error name document = expected)
  in
  broken "v2-bad-color"
    (set_path classic [ "base"; "border"; "base" ] (Json.String "red"))
    "Invalid theme: v2-bad-color \"red\" is an invalid value";
  broken "v2-number-color"
    (set_path classic [ "base"; "border"; "base" ] (Json.Number "5"))
    "Invalid theme: v2-number-color 5 is an invalid value";
  broken "v2-object-color"
    (set_path classic [ "base"; "border"; "base" ]
       (Json.Object [ ("a", Json.Number "1") ]))
    "Invalid theme: v2-object-color {\"a\":1} is an invalid value";
  broken "v2-syntax-reference"
    (set_path classic [ "base"; "syntax"; "comment" ]
       (Json.String "$text.base"))
    "Invalid theme: v2-syntax-reference \"$text.base\" is an invalid value";
  broken "v2-markdown-transparent"
    (set_path classic [ "base"; "markdown"; "text" ]
       (Json.String "transparent"))
    "Invalid theme: v2-markdown-transparent \"transparent\" is an invalid value";
  broken "v2-bad-step"
    (set_path classic [ "dark"; "hue" ]
       (Json.parse_exn
          {|{"accent":"$hue.gray","interactive":"$hue.gray","neutral":{"150":"#000"}}|}))
    "Invalid theme: v2-bad-step value is an invalid value";
  broken "v2-missing-border"
    (remove_path classic [ "base"; "border" ])
    "Invalid theme: v2-missing-border undefined is an invalid value";
  broken "v2-empty-categorical"
    (set_path classic [ "base"; "categorical" ] (Json.Array []))
    "Invalid theme: v2-empty-categorical [] is an invalid value";
  broken "v2-unknown-categorical"
    (set_path classic [ "base"; "categorical" ]
       (Json.Array [ Json.String "nope" ]))
    "Invalid theme: v2-unknown-categorical value is an invalid value";
  broken "v2-circular"
    (classic
    |> fun doc ->
    set_path doc [ "base"; "border"; "base" ] (Json.String "$scrollbar.base")
    |> fun doc ->
    set_path doc [ "base"; "scrollbar"; "base" ] (Json.String "$border.base"))
    "Invalid theme: v2-circular value is an invalid value";
  broken "v2-extra-key"
    (classic
    |> fun doc ->
    set_path doc [ "base"; "border"; "base" ] (Json.String "$text.extra")
    |> fun doc ->
    set_path doc [ "base"; "text"; "extra" ] (Json.String "#ffffff"))
    "Invalid theme: v2-extra-key value is an invalid value";
  broken "v2-missing-reference"
    (set_path classic [ "base"; "border"; "base" ]
       (Json.String "$text.nope"))
    "Invalid theme: v2-missing-reference value is an invalid value";
  broken "v2-no-modes"
    (classic |> fun doc -> remove_path doc [ "light" ]
     |> fun doc -> remove_path doc [ "dark" ])
    "Invalid theme: v2-no-modes value is an invalid value";
  broken "v2-missing-hue"
    (set_path classic [ "dark"; "hue" ]
       (Json.parse_exn
          {|{"accent":"$hue.gray","interactive":"$hue.gray"}|}))
    "Invalid theme: v2-missing-hue value is an invalid value";
  broken "v2-missing-semantic"
    (remove_path classic [ "light"; "hue"; "neutral" ])
    "Invalid theme: v2-missing-semantic value is an invalid value";
  broken "v2-circular-hue"
    (classic
    |> fun doc ->
    set_path doc [ "dark"; "hue"; "red" ] (Json.String "$hue.blue")
    |> fun doc -> set_path doc [ "dark"; "hue"; "blue" ] (Json.String "$hue.red"))
    "Invalid theme: v2-circular-hue value is an invalid value";
  (* a broken unused mode still fails parsing *)
  broken "v2-broken-light"
    (set_path classic [ "light"; "hue"; "accent" ]
       (Json.String "$hue.missing"))
    "Invalid theme: v2-broken-light value is an invalid value";
  (* incomplete base is not merged with defaults *)
  broken "v2-incomplete"
    (Json.parse_exn {|{"base":{},"dark":{"hue":{}}}|})
    "Invalid theme: v2-incomplete undefined is an invalid value";

  (* --- arbitrary / dotted hue names --- *)
  let blue_light = get_path classic [ "light"; "hue"; "blue" ] in
  let dotted =
    classic
    |> fun doc ->
    set_path doc [ "light"; "hue"; "brand.ocean" ]
      (Option.get blue_light)
    |> fun doc ->
    set_path doc [ "light"; "hue"; "accent" ]
      (Json.String "$hue.brand.ocean")
    |> fun doc ->
    set_path doc [ "light"; "categorical" ]
      (Json.Array [ Json.String "brand.ocean" ])
    |> fun doc ->
    set_path doc [ "base"; "syntax"; "keyword" ]
      (Json.String "$hue.brand.ocean.200")
    |> fun doc ->
    (* dark needs the hue too: syntax is in base *)
    set_path doc [ "dark"; "hue"; "brand.ocean" ]
      (Option.get (get_path classic [ "dark"; "hue"; "blue" ]))
  in
  let theme = resolve_ok "dotted" dotted Tui_theme.Light in
  check "dotted syntax keyword" (hex theme.syntax.keyword = "#3b7dd8");
  check "dotted categorical"
    (List.length theme.categorical = 1
    && hex (Tui_theme.hue_get (List.hd theme.categorical) 200) = "#3b7dd8");
  check "dotted accent"
    (hex (Tui_theme.hue_get theme.hue.accent 200) = "#3b7dd8");

  (* --- dialog / footer surfaces --- *)
  let dialog_doc =
    classic
    |> fun doc ->
    set_path doc [ "base"; "@dialog"; "text"; "base" ]
      (Json.String "#333333")
    |> fun doc ->
    set_path doc [ "base"; "@dialog"; "@footer"; "text"; "muted" ]
      (Json.String "#666666")
    |> fun doc ->
    set_path doc
      [ "base"; "@dialog"; "background"; "action"; "primary" ]
      (Json.Object [ ("base", Json.String "#444444") ])
  in
  let theme = resolve_ok "dialog" dialog_doc Tui_theme.Light in
  check "footer muted override" (hex theme.dialog_footer_text_muted = "#666666");
  check "dialog action hovered from surface base"
    (hex theme.dialog_action_hovered = "#444444");
  (* no @dialog: dialog surface is the base surface *)
  let plain = remove_path classic [ "base"; "@dialog" ] in
  let theme = resolve_ok "plain" plain Tui_theme.Dark in
  check "plain dialog bg is background base"
    (theme.dialog_background_base = theme.background_base);
  check "plain footer muted is text muted"
    (theme.dialog_footer_text_muted = theme.text_muted);

  (* --- v1 migration: new-designs default, classic on request --- *)
  let registry = Tui_themes.empty_registry in
  let dracula_new =
    match Tui_themes.resolve registry "dracula" Tui_theme.Dark with
    | Ok theme -> theme
    | Error message -> failwith message
  in
  check "dracula new text" (hex dracula_new.text_base = "#f8f8f2");
  check "dracula new background" (hex dracula_new.background_base = "#282a36");
  check "dracula new selected is primary"
    (hex dracula_new.text_action_primary.selected = "#bd93f9");
  check "dracula new focused is text"
    (dracula_new.text_action_primary.focused = dracula_new.text_base);
  check "dracula new raised generated"
    (hex dracula_new.background_raised_base <> "#21222c");
  check "dracula new syntax keyword"
    (hex dracula_new.syntax.keyword = "#ff79c6");
  check "dracula new diff added" (hex dracula_new.diff.text_added = "#50fa7b");
  let dracula_old =
    match
      Tui_themes.resolve ~new_designs:false registry "dracula" Tui_theme.Dark
    with
    | Ok theme -> theme
    | Error message -> failwith message
  in
  check "dracula old muted" (hex dracula_old.text_muted = "#6272a4");
  check "dracula old raised panel"
    (hex dracula_old.background_raised_base = "#21222c");
  (* every built-in resolves in both modes under both migrations *)
  List.iter
    (fun name ->
      List.iter
        (fun new_designs ->
          List.iter
            (fun mode ->
              match
                Tui_themes.resolve ~new_designs registry name mode
              with
              | Ok _ -> ()
              | Error message ->
                  failwith (name ^ " " ^ string_of_bool new_designs ^ ": " ^ message))
            [ Tui_theme.Dark; Tui_theme.Light ])
        [ true; false ])
    (Tui_themes.all_names registry);

  (* --- discovery failures reject the whole sync --- *)
  let root = Filename.temp_file "par255-themes" "" in
  Sys.remove root;
  Unix.mkdir root 0o755;
  let themes_dir = Filename.concat root "themes" in
  Unix.mkdir themes_dir 0o755;
  Unix.symlink
    (Filename.concat root "does-not-exist.json")
    (Filename.concat themes_dir "broken.json");
  let _, errors = Tui_themes.discover_themes [ root ] in
  check "broken symlink discovery error" (errors <> []);
  Sys.remove (Filename.concat themes_dir "broken.json");
  Unix.mkdir (Filename.concat themes_dir "dir.json") 0o755;
  let _, errors = Tui_themes.discover_themes [ root ] in
  check "directory entry ignored" (errors = []);
  let file_root = Filename.concat root "file-root" in
  Unix.mkdir file_root 0o755;
  let channel = open_out (Filename.concat file_root "themes") in
  output_string channel "not a directory";
  close_out channel;
  let _, errors = Tui_themes.discover_themes [ file_root ] in
  check "themes-as-file discovery error" (errors <> []);
  let _, errors = Tui_themes.discover_themes [ Filename.concat root "missing" ] in
  check "missing themes dir is empty" (errors = []);

  (* --- broken custom theme: toast + opencode fallback --- *)
  let session = Session.create "ses_par255" in
  let tui =
    Tui.create ~agent:"build" ~model:"gpt-5" ~provider:"OpenAI"
      ~directory:"/tmp/proj" session
  in
  let themes =
    Tui_themes.set_custom_themes Tui_themes.empty_registry
      [ ("broken", Json.parse_exn {|{"base":{}}|}) ]
  in
  let state = Tui_app.create ~themes tui in
  let state, action = Tui_app.set_theme state "broken" in
  check "broken theme persists requested name"
    (action = Tui_app.Theme_selected "broken");
  check "broken theme falls back" (state.theme_name = "opencode");
  check "broken theme error recorded" (state.theme_error <> None);
  check "broken theme toast"
    (match state.toast_queue.current with
     | Some toast ->
         toast.toast_title = Some "Failed to load theme: broken"
     | None -> false);
  let state, action = Tui_app.set_theme state "no-such-theme" in
  check "unknown theme rejected" (action = Tui_app.Continue);
  check "unknown theme keeps fallback" (state.theme_name = "opencode");
  print_endline "test_par255 ok"
