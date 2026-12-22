(* Built-in themes beyond "opencode", custom theme discovery, system
   theme generation and the theme list, mirroring opencode.
   Evidence (original source, read as plain text):
   - packages/tui/src/theme/v1.ts DEFAULT_THEMES (32 v1 assets) and
     assets/*.json data transcribed verbatim below;
   - packages/tui/src/theme/index.ts listThemes priority
     (defaults < opencode/opencode-classic < custom < system),
     isThemeSource, hasTheme;
   - packages/tui/src/theme/discovery.ts (themes/*.json per config
     directory, sorted, later directories override);
   - packages/tui/src/theme/system.ts generateSystem/terminalMode;
   - packages/tui/src/theme/resolve.ts + packages/theme/src/tui/
     v1-migrate.ts (v1 color resolution and migration to v2 tokens,
     oklch hue inference/scales, neutral anchors) and color.ts;
   - packages/tui/src/component/dialog-theme-list.tsx (title "Themes",
     placeholder "Search themes", names sorted locale base);
   - packages/tui/src/context/theme.tsx (config theme name/mode,
     default "opencode", mode lock dark/light else terminal). *)

module T = Tui_theme

type mode = T.mode

(* --- oklch (packages/theme/src/tui/color.ts) --- *)

type oklch = { l : float; c : float; h : float }

let clamp v lo hi = max lo (min hi v)

let srgb_to_linear v =
  if v <= 0.04045 then v /. 12.92 else Float.pow ((v +. 0.055) /. 1.055) 2.4

let linear_to_srgb v =
  if v <= 0.0031308 then v *. 12.92
  else (1.055 *. Float.pow v (1. /. 2.4)) -. 0.055

let cbrt v = Float.pow v (1. /. 3.)

let rgb_to_oklch (color : T.color) =
  let r = srgb_to_linear (float_of_int color.r /. 255.)
  and g = srgb_to_linear (float_of_int color.g /. 255.)
  and b = srgb_to_linear (float_of_int color.b /. 255.) in
  let l_root = cbrt ((0.4122214708 *. r) +. (0.5363325363 *. g) +. (0.0514459929 *. b))
  and m_root = cbrt ((0.2119034982 *. r) +. (0.6806995451 *. g) +. (0.1073969566 *. b))
  and s_root = cbrt ((0.0883024619 *. r) +. (0.2817188376 *. g) +. (0.6299787005 *. b)) in
  let lightness = (0.2104542553 *. l_root) +. (0.793617785 *. m_root) -. (0.0040720468 *. s_root)
  and a = (1.9779984951 *. l_root) -. (2.428592205 *. m_root) +. (0.4505937099 *. s_root)
  and bb = (0.0259040371 *. l_root) +. (0.7827717662 *. m_root) -. (0.808675766 *. s_root) in
  let angle = atan2 bb a *. 180. /. Float.pi in
  {
    l = lightness;
    c = sqrt ((a *. a) +. (bb *. bb));
    h = (if angle < 0. then angle +. 360. else angle);
  }

let oklch_to_rgb_float v =
  let a = v.c *. cos (v.h *. Float.pi /. 180.)
  and b = v.c *. sin (v.h *. Float.pi /. 180.) in
  let l_root = v.l +. (0.3963377774 *. a) +. (0.2158037573 *. b)
  and m_root = v.l -. (0.1055613458 *. a) -. (0.0638541728 *. b)
  and s_root = v.l -. (0.0894841775 *. a) -. (1.291485548 *. b) in
  let l = l_root *. l_root *. l_root
  and m = m_root *. m_root *. m_root
  and s = s_root *. s_root *. s_root in
  ( linear_to_srgb ((4.0767416621 *. l) -. (3.3077115913 *. m) +. (0.2309699292 *. s)),
    linear_to_srgb ((-.1.2684380046 *. l) +. (2.6097574011 *. m) -. (0.3413193965 *. s)),
    linear_to_srgb ((-.0.0041960863 *. l) -. (0.7034186147 *. m) +. (1.707614701 *. s)) )

let fit_oklch v =
  let base =
    {
      l = clamp v.l 0. 1.;
      c = max 0. v.c;
      h = Float.rem (Float.rem v.h 360. +. 360.) 360.;
    }
  in
  let inside (r, g, b) =
    r >= 0. && r <= 1. && g >= 0. && g <= 1. && b >= 0. && b <= 1.
  in
  if inside (oklch_to_rgb_float base) then base
  else
    let rec try_index i =
      if i >= 24 then { base with c = 0. }
      else
        let next = { base with c = base.c *. Float.pow 0.9 (float_of_int (i + 1)) } in
        if inside (oklch_to_rgb_float next) then next else try_index (i + 1)
    in
    try_index 0

let oklch_to_color ?(a = 255) v =
  let r, g, b = oklch_to_rgb_float (fit_oklch v) in
  let byte x = int_of_float (Float.round (clamp x 0. 1. *. 255.)) in
  { T.r = byte r; g = byte g; b = byte b; a }

(* --- ansi colors (theme/color.ts ansiToRgba) --- *)

let ansi_to_rgba code =
  if code < 16 then
    T.of_hex
      (List.nth
         [
           "#000000"; "#800000"; "#008000"; "#808000"; "#000080"; "#800080";
           "#008080"; "#c0c0c0"; "#808080"; "#ff0000"; "#00ff00"; "#ffff00";
           "#0000ff"; "#ff00ff"; "#00ffff"; "#ffffff";
         ]
         (max 0 code))
  else if code < 232 then
    let index = code - 16 in
    let value part = if part = 0 then 0 else (part * 40) + 55 in
    T.rgb (value (index / 36)) (value (index / 6 mod 6)) (value (index mod 6))
  else if code < 256 then
    let gray = ((code - 232) * 10) + 8 in
    T.rgb gray gray gray
  else T.rgb 0 0 0

(* --- v1 theme resolution (resolve.ts / v1-migrate resolveV1) --- *)

type v1_resolved = {
  colors : (string * T.color) list;
  thinking_opacity : float;
  has_selected_list_item_text : bool;
}

let v1_get resolved key = List.assoc key resolved.colors

let resolve_v1_colors (document : Json.t) (mode : mode) :
    (v1_resolved, string) result =
  let defs =
    match Json.find "defs" document with
    | Some (Json.Object fields) -> fields
    | _ -> []
  in
  match Json.find "theme" document with
  | Some (Json.Object theme) ->
      let mode_name = T.mode_to_string mode in
      let rec resolve value chain =
        match value with
        | Json.String ("transparent" | "none") -> Ok T.transparent
        | Json.String s when String.length s > 0 && s.[0] = '#' -> (
            try Ok (T.of_hex s) with Invalid_argument _ -> Error ("Invalid hex color: " ^ s))
        | Json.String name ->
            if List.mem name chain then
              Error
                ("Circular color reference: "
                ^ String.concat " -> " (chain @ [ name ]))
            else
              let next =
                match List.assoc_opt name defs with
                | Some _ as found -> found
                | None -> List.assoc_opt name theme
              in
              (match next with
               | None ->
                   Error
                     (Printf.sprintf
                        "Color reference %S not found in defs or theme" name)
               | Some next -> resolve next (chain @ [ name ]))
        | Json.Number raw -> (
            match float_of_string_opt raw with
            | Some code -> Ok (ansi_to_rgba (int_of_float code))
            | None -> Error "Invalid V1 theme color")
        | Json.Object fields -> (
            match List.assoc_opt mode_name fields with
            | Some variant -> resolve variant chain
            | None -> Error "Invalid V1 theme color")
        | _ -> Error "Invalid V1 theme color"
      in
      let rec collect acc = function
        | [] -> Ok (List.rev acc)
        | (key, _) :: rest
          when key = "selectedListItemText" || key = "backgroundMenu"
               || key = "thinkingOpacity" ->
            collect acc rest
        | (key, value) :: rest -> (
            match resolve value [] with
            | Ok color -> collect ((key, color) :: acc) rest
            | Error _ as error -> error)
      in
      (match collect [] theme with
       | Error _ as error -> error
       | Ok colors ->
           let has_selected = List.mem_assoc "selectedListItemText" theme in
           let selected =
             if has_selected then
               resolve (List.assoc "selectedListItemText" theme) []
             else Ok (List.assoc "background" colors)
           in
           let menu =
             match List.assoc_opt "backgroundMenu" theme with
             | Some value -> resolve value []
             | None -> Ok (List.assoc "backgroundElement" colors)
           in
           (match (selected, menu) with
            | Ok selected, Ok menu ->
                Ok
                  {
                    colors =
                      colors
                      @ [
                          ("selectedListItemText", selected);
                          ("backgroundMenu", menu);
                        ];
                    thinking_opacity =
                      (match List.assoc_opt "thinkingOpacity" theme with
                       | Some (Json.Number raw) ->
                           Option.value (float_of_string_opt raw) ~default:0.6
                       | _ -> 0.6);
                    has_selected_list_item_text = has_selected;
                  }
            | Error _ as error, _ -> error
            | _, (Error _ as error) -> error))
  | _ -> Error "Invalid V1 theme document"

(* --- v1 -> v2 migration (v1-migrate.ts migrateMode) --- *)

let luminance (color : T.color) =
  (0.299 *. float_of_int color.r /. 255.)
  +. (0.587 *. float_of_int color.g /. 255.)
  +. (0.114 *. float_of_int color.b /. 255.)

let detect_mode resolved =
  if luminance (v1_get resolved "text") > luminance (v1_get resolved "background")
  then T.Dark
  else T.Light

let selected_foreground resolved background =
  if resolved.has_selected_list_item_text then
    v1_get resolved "selectedListItemText"
  else if (v1_get resolved "background").a <> 0 then v1_get resolved "background"
  else if luminance background > 0.5 then T.rgb 0 0 0
  else T.rgb 255 255 255

let steps = [ 100; 200; 300; 400; 500; 600; 700; 800; 900 ]

let hue_scale color mode =
  let value = rgb_to_oklch color in
  let endpoint =
    match mode with
    | T.Light -> max 0.97 value.l
    | T.Dark -> min 0.18 value.l
  in
  List.map
    (fun step ->
      if step = 200 then (step, color)
      else
        let progress = float_of_int (step - 200) /. 700. in
        ( step,
          oklch_to_color ~a:color.a
            {
              l = value.l +. ((endpoint -. value.l) *. progress);
              c = value.c *. (1. -. (progress *. 0.5));
              h = value.h;
            } ))
    steps

let interpolate first second amount =
  let start = rgb_to_oklch first and finish = rgb_to_oklch second in
  let hue_delta =
    Float.rem (Float.rem (finish.h -. start.h) 360. +. 540.) 360. -. 180.
  in
  let alpha =
    int_of_float
      (Float.round
         (float_of_int first.a
         +. ((float_of_int second.a -. float_of_int first.a) *. amount)))
  in
  oklch_to_color ~a:(max 0 (min 255 alpha))
    {
      l = start.l +. ((finish.l -. start.l) *. amount);
      c = start.c +. ((finish.c -. start.c) *. amount);
      h = start.h +. (hue_delta *. amount);
    }

(* neutralAnchors reversed: 200 text, 400 textMuted, 600 element/menu,
   700 panel, 800 background; other steps interpolate/extrapolate. *)
let neutral_scale resolved =
  let anchors =
    [
      (200, v1_get resolved "text");
      (400, v1_get resolved "textMuted");
      (600, v1_get resolved "backgroundElement");
      (700, v1_get resolved "backgroundPanel");
      (800, v1_get resolved "background");
    ]
  in
  List.map
    (fun step ->
      match List.assoc_opt step anchors with
      | Some color -> (step, color)
      | None ->
          let lower, upper =
            if step < 200 then (List.nth anchors 0, List.nth anchors 1)
            else if step > 800 then (List.nth anchors 3, List.nth anchors 4)
            else
              let lower =
                List.fold_left
                  (fun acc anchor -> if fst anchor < step then anchor else acc)
                  (List.hd anchors) anchors
              in
              let upper =
                List.find (fun anchor -> fst anchor > step) anchors
              in
              (lower, upper)
          in
          ( step,
            interpolate (snd lower) (snd upper)
              (float_of_int (step - fst lower)
              /. float_of_int (fst upper - fst lower)) ))
    steps

let chromatic_hues = [ "red"; "orange"; "yellow"; "green"; "cyan"; "blue"; "purple" ]

let categorical_tokens =
  [ "secondary"; "accent"; "success"; "warning"; "primary"; "error"; "info" ]

let hue_reference_angles mode =
  let references =
    match mode with
    | T.Light ->
        [
          ("red", "#fca5a5"); ("orange", "#fdba74"); ("yellow", "#fde047");
          ("green", "#86efac"); ("cyan", "#67e8f9"); ("blue", "#93c5fd");
          ("purple", "#d8b4fe");
        ]
    | T.Dark ->
        [
          ("red", "#b91c1c"); ("orange", "#c2410c"); ("yellow", "#a16207");
          ("green", "#15803d"); ("cyan", "#0e7490"); ("blue", "#1d4ed8");
          ("purple", "#7e22ce");
        ]
  in
  List.map (fun (name, hex) -> (name, (rgb_to_oklch (T.of_hex hex)).h)) references

(* inferHues (v1-migrate.ts): nearest chromatic hue by oklch angle;
   ambiguous (alpha 0 or chroma < 0.03) tokens map to no hue. Tokens
   are scanned accent, success, warning, primary, error, info,
   secondary; per hue the closest color wins, then accent and
   primary unconditionally take ownership of their inferred hues. *)
let infer_hues resolved =
  let angles_light = hue_reference_angles T.Light
  and angles_dark = hue_reference_angles T.Dark in
  let infer color =
    let value = rgb_to_oklch color in
    if color.a = 0 || value.c < 0.03 then None
    else
      let references = if value.l >= 0.6 then angles_light else angles_dark in
      let distance angle =
        let diff = abs_float (value.h -. angle) in
        min diff (360. -. diff)
      in
      let sorted =
        List.sort
          (fun (_, a) (_, b) -> compare (distance a) (distance b))
          references
      in
      let name, angle = List.hd sorted in
      Some (name, distance angle)
  in
  let scan_order =
    [ "accent"; "success"; "warning"; "primary"; "error"; "info"; "secondary" ]
  in
  let by_token, by_hue =
    List.fold_left
      (fun (by_token, by_hue) token ->
        let color = v1_get resolved token in
        match infer color with
        | None -> (by_token, by_hue)
        | Some (hue, distance) ->
            let by_hue =
              match List.assoc_opt hue by_hue with
              | Some (_, current) when current <= distance -> by_hue
              | _ -> (hue, (color, distance)) :: List.remove_assoc hue by_hue
            in
            ((token, hue) :: by_token, by_hue))
      ([], []) scan_order
  in
  let by_token, by_hue =
    List.fold_left
      (fun (by_token, by_hue) token ->
        let color = v1_get resolved token in
        match infer color with
        | None -> (by_token, by_hue)
        | Some (hue, distance) ->
            ( (token, hue) :: List.remove_assoc token by_token,
              (hue, (color, distance)) :: List.remove_assoc hue by_hue ))
      (by_token, by_hue) [ "accent"; "primary" ]
  in
  (by_token, List.map (fun (hue, (color, _)) -> (hue, color)) by_hue)

let dialog_background resolved =
  let panel = v1_get resolved "backgroundPanel" in
  if panel.a = 255 then panel
  else
    let visible =
      List.find_opt
        (fun key -> (v1_get resolved key).a > 0)
        [ "backgroundPanel"; "backgroundMenu"; "backgroundElement"; "background" ]
    in
    match visible with
    | None ->
        if luminance (v1_get resolved "text") > 0.5 then T.rgb 0 0 0
        else T.rgb 255 255 255
    | Some key ->
        let color = v1_get resolved key in
        { color with a = 255 }

let migrate_v1 ~name resolved mode : T.t =
  let get = v1_get resolved in
  let neutral = neutral_scale resolved in
  let by_token, by_hue = infer_hues resolved in
  let hue_scale_of hue_name =
    match List.assoc_opt hue_name by_hue with
    | Some color -> hue_scale color mode
    | None -> neutral
  in
  let token_scale token =
    match List.assoc_opt token by_token with
    | Some hue -> hue_scale_of hue
    | None -> neutral
  in
  let categorical =
    let hues =
      List.filter_map (fun token -> List.assoc_opt token by_token) categorical_tokens
    in
    let unique =
      List.fold_left
        (fun acc hue -> if List.mem hue acc then acc else acc @ [ hue ])
        [] hues
    in
    match unique with [] -> [ neutral ] | _ -> List.map hue_scale_of unique
  in
  let text_base = T.hue_get neutral 200
  and text_muted = T.hue_get neutral 400
  and primary = T.hue_get (token_scale "primary") 200
  and background_base = T.hue_get neutral 800
  and raised_base = T.hue_get neutral 700
  and raised_high = T.hue_get neutral 600
  and raised_max = T.hue_get neutral 500 in
  let selected = selected_foreground resolved (get "primary")
  and destructive = selected_foreground resolved (get "error") in
  let feedback color = { T.base = color; muted = color } in
  {
    T.name;
    mode;
    hue =
      {
        gray = neutral;
        blue = hue_scale_of "blue";
        orange = hue_scale_of "orange";
        purple = hue_scale_of "purple";
        red = hue_scale_of "red";
        green = hue_scale_of "green";
        accent = token_scale "accent";
        interactive = token_scale "primary";
        neutral;
      };
    categorical;
    text_base;
    text_muted;
    text_faint = text_muted;
    text_selection = selected;
    text_action_primary =
      T.stateful ~focused:selected ~selected:primary ~disabled:text_muted text_base;
    text_action_secondary = T.stateful ~hovered:text_base text_muted;
    text_action_destructive = T.stateful ~disabled:text_muted destructive;
    text_formfield =
      T.stateful ~hovered:primary ~focused:primary ~pressed:primary
        ~selected:primary ~disabled:text_muted text_base;
    text_feedback_error = feedback (get "error");
    text_feedback_warning = feedback (get "warning");
    text_feedback_success = feedback (get "success");
    text_feedback_info = feedback (get "info");
    background_base;
    background_selection = primary;
    background_raised_base = raised_base;
    background_raised_high = raised_high;
    background_raised_max = raised_max;
    background_action_primary =
      T.stateful ~hovered:raised_base ~focused:primary ~selected:T.transparent
        T.transparent;
    background_action_secondary = T.stateful T.transparent;
    background_action_destructive = T.stateful (get "error");
    background_formfield = T.stateful background_base;
    background_feedback_error = background_base;
    background_feedback_warning = background_base;
    background_feedback_success = background_base;
    background_feedback_info = background_base;
    border_base = get "border";
    scrollbar_base = get "borderActive";
    diff =
      {
        text_added = get "diffAdded";
        text_removed = get "diffRemoved";
        text_context = get "diffContext";
        text_hunk_header = get "diffHunkHeader";
        background_added = get "diffAddedBg";
        background_removed = get "diffRemovedBg";
        background_context = get "diffContextBg";
        highlight_added = get "diffHighlightAdded";
        highlight_removed = get "diffHighlightRemoved";
        line_number_text = get "diffLineNumber";
        line_number_background_added = get "diffAddedLineNumberBg";
        line_number_background_removed = get "diffRemovedLineNumberBg";
      };
    find_text_current = selected;
    find_background_match = raised_max;
    find_background_current = primary;
    syntax =
      {
        comment = get "syntaxComment";
        keyword = get "syntaxKeyword";
        function_ = get "syntaxFunction";
        variable = get "syntaxVariable";
        string_ = get "syntaxString";
        number = get "syntaxNumber";
        type_ = get "syntaxType";
        operator = get "syntaxOperator";
        punctuation = get "syntaxPunctuation";
      };
    markdown =
      {
        text = get "markdownText";
        heading = get "markdownHeading";
        link = get "markdownLink";
        link_text = get "markdownLinkText";
        code = get "markdownCode";
        block_quote = get "markdownBlockQuote";
        emphasis = get "markdownEmph";
        strong = get "markdownStrong";
        horizontal_rule = get "markdownHorizontalRule";
        list_item = get "markdownListItem";
        list_enumeration = get "markdownListEnumeration";
        image = get "markdownImage";
        image_text = get "markdownImageText";
        code_block = get "markdownCodeBlock";
      };
    dialog_background_base = dialog_background resolved;
    dialog_background_raised_high = raised_high;
    dialog_action_hovered = raised_high;
    dialog_footer_text_muted = text_muted;
  }

(* --- v1 -> v2 migration, new-designs experiment
   (v1-migrate-new-designs.ts migrateV1NewDesigns; on unless the
   config turns experimental.new-designs off). V1 colors are laid
   out on the opencode theme's steps: text 100/200/300, page 900,
   raised 700/600/500, chromatic anchor 400. --- *)

(* color.ts contrast: WCAG ratio, alpha ignored. *)
let contrast (first : T.color) (second : T.color) =
  let luminance (color : T.color) =
    (0.2126 *. srgb_to_linear (float_of_int color.r /. 255.))
    +. (0.7152 *. srgb_to_linear (float_of_int color.g /. 255.))
    +. (0.0722 *. srgb_to_linear (float_of_int color.b /. 255.))
  in
  let a = luminance first and b = luminance second in
  let lighter = max a b and darker = min a b in
  (lighter +. 0.05) /. (darker +. 0.05)

type new_profile = {
  surface : (int * float) list;
  text_steps : (int * float) list;
  hue_lightness : (int * float) list;
  hue_chroma : (int * float) list;
  hue_mid : float;
  readable : (int * float) list;
  readable_hue : (int * float) list;
}

let new_profile = function
  | T.Dark ->
      {
        surface =
          [ (900, 0.); (800, 0.039); (700, 0.057); (600, 0.11); (500, 0.175); (400, 0.253) ];
        text_steps = [ (200, 0.719); (300, 0.538) ];
        hue_lightness =
          [ (100, -0.035); (200, -0.023); (300, -0.003); (600, 0.095); (700, 0.071); (800, 0.024); (900, 0.012) ];
        hue_chroma =
          [ (100, 0.1); (200, 0.24); (300, 0.22); (500, 0.64); (600, 0.2); (700, 0.14); (800, 0.09); (900, 0.07) ];
        hue_mid = 0.55;
        readable = [ (800, 0.95); (700, 0.92); (600, 0.81); (500, 0.66); (900, 0.99) ];
        readable_hue = [ (600, 0.7); (700, 0.82); (800, 0.92); (900, 0.99) ];
      }
  | T.Light ->
      {
        surface =
          [ (900, 0.); (800, -0.015); (700, -0.039); (600, -0.102); (500, -0.145); (400, -0.227) ];
        text_steps = [ (200, 0.688); (300, 0.484) ];
        hue_lightness =
          [ (100, 0.083); (200, 0.13); (300, 0.116); (600, 0.021); (700, -0.002); (800, -0.004); (900, -0.008) ];
        hue_chroma =
          [ (100, 0.19); (200, 0.12); (300, 0.16); (500, 0.38); (600, 0.17); (700, 0.1); (800, 0.05); (900, 0.02) ];
        hue_mid = 0.65;
        readable = [ (800, 0.96); (700, 0.89); (600, 0.74); (500, 0.64); (900, 0.97) ];
        readable_hue = [ (600, 0.78); (700, 0.88); (800, 0.93); (900, 0.97) ];
      }

let mix_oklch start finish amount =
  let start_hue = if start.c > 0.002 then start.h else finish.h in
  let end_hue = if finish.c > 0.002 then finish.h else start_hue in
  let delta =
    Float.rem (Float.rem (end_hue -. start_hue) 360. +. 540.) 360. -. 180.
  in
  {
    l = start.l +. ((finish.l -. start.l) *. amount);
    c = start.c +. ((finish.c -. start.c) *. amount);
    h = start_hue +. (delta *. amount);
  }

type new_neutral = {
  scale : T.hue_scale;
  lightness : (int * float) list;
  readable : oklch -> float -> oklch;
}

let neutral_scale_new resolved mode =
  let get = v1_get resolved in
  let profile = new_profile mode in
  let opaque (color : T.color) = color.a > 0 in
  let element =
    List.find_opt opaque [ get "backgroundElement"; get "backgroundMenu" ]
  in
  let sources =
    [ (900, Some (get "background")); (700, Some (get "backgroundPanel")); (600, element) ]
  in
  let reference =
    List.find_opt
      (fun (_, color) -> match color with Some c -> opaque c | None -> false)
      sources
  in
  let page =
    match reference with
    | Some (step, Some color) ->
        let value = rgb_to_oklch color in
        { value with l = value.l -. List.assoc step profile.surface }
    | _ -> rgb_to_oklch (match mode with T.Dark -> T.rgb 0 0 0 | T.Light -> T.rgb 255 255 255)
  in
  let page_lightness = page.l in
  let tint colors =
    match List.find_opt opaque colors with
    | Some color -> rgb_to_oklch color
    | None -> page
  in
  let surface_tint = function
    | 900 -> tint [ get "background"; get "backgroundPanel"; Option.value element ~default:T.transparent ]
    | 800 | 700 -> tint [ get "backgroundPanel"; get "background"; Option.value element ~default:T.transparent ]
    | _ -> tint [ Option.value element ~default:T.transparent; get "backgroundPanel"; get "background" ]
  in
  let lightness = ref [] and planned = ref [] and scale = ref [] in
  let set table step value = table := (step, value) :: List.remove_assoc step !table in
  let text = rgb_to_oklch (get "text") in
  let page_color = { (surface_tint 900) with l = page_lightness } in
  let page_contrast = contrast (get "text") (oklch_to_color page_color) in
  let readable color share =
    let target =
      max (page_contrast *. share) (min 4.5 (page_contrast *. 0.95))
    in
    let passes amount =
      contrast (get "text") (oklch_to_color (mix_oklch color page_color amount))
      >= target
    in
    if passes 0. then color
    else if not (passes 0.6) then mix_oklch color page_color 0.6
    else
      let low = ref 0. and high = ref 0.6 in
      for _ = 1 to 12 do
        let amount = (!low +. !high) /. 2. in
        if passes amount then high := amount else low := amount
      done;
      mix_oklch color page_color !high
  in
  List.iter
    (fun step ->
      let generated =
        { (surface_tint step) with l = page_lightness +. List.assoc step profile.surface }
      in
      let color =
        if step = 400 then generated
        else readable generated (List.assoc step profile.readable)
      in
      set planned step generated.l;
      set lightness step color.l;
      set scale step (oklch_to_color color))
    [ 800; 700; 600; 500; 400 ];
  set lightness 900 page_lightness;
  set scale 900 (get "background");
  (* Transparent V1 surfaces stay transparent. *)
  List.iter
    (fun (step, color) -> if not (opaque color) then set scale step color)
    [
      (800, get "backgroundPanel");
      (700, get "backgroundPanel");
      (600, get "backgroundElement");
    ];
  set lightness 100 text.l;
  set scale 100 (get "text");
  List.iter
    (fun step ->
      let generated =
        mix_oklch page_color text (List.assoc step profile.text_steps)
      in
      set lightness step generated.l;
      set scale step (oklch_to_color generated))
    [ 200; 300 ];
  let muted = rgb_to_oklch (get "textMuted") in
  let muted_step =
    if abs_float (muted.l -. List.assoc 200 !lightness)
       <= abs_float (muted.l -. List.assoc 300 !lightness)
    then 200
    else 300
  in
  set lightness muted_step muted.l;
  set scale muted_step (get "textMuted");
  {
    scale = List.map (fun step -> (step, List.assoc step !scale)) steps;
    (* lightness: {...lightness, ...planned} *)
    lightness =
      List.map
        (fun step ->
          ( step,
            match List.assoc_opt step !planned with
            | Some value -> value
            | None -> List.assoc step !lightness ))
        steps;
    readable;
  }

let hue_scale_new color mode neutral =
  let profile = new_profile mode in
  let anchor = rgb_to_oklch color in
  let lightness step =
    List.assoc step neutral.lightness +. List.assoc step profile.hue_lightness
  in
  List.map
    (fun step ->
      if step = 400 then (step, color)
      else
        let generated =
          {
            l =
              (if step = 500 then
                 anchor.l +. ((lightness 600 -. anchor.l) *. profile.hue_mid)
               else lightness step);
            c = anchor.c *. List.assoc step profile.hue_chroma;
            h = anchor.h;
          }
        in
        let generated =
          if step >= 600 then
            neutral.readable generated (List.assoc step profile.readable_hue)
          else generated
        in
        (step, oklch_to_color ~a:color.a generated))
    steps

let migrate_v1_new_designs ~name resolved mode : T.t =
  let get = v1_get resolved in
  let neutral = neutral_scale_new resolved mode in
  let by_token, by_hue = infer_hues resolved in
  let hue_scale_of hue_name =
    match List.assoc_opt hue_name by_hue with
    | Some color -> hue_scale_new color mode neutral
    | None -> neutral.scale
  in
  let token_scale token =
    match List.assoc_opt token by_token with
    | Some hue -> hue_scale_of hue
    | None -> neutral.scale
  in
  let categorical =
    let hues =
      List.filter_map (fun token -> List.assoc_opt token by_token) categorical_tokens
    in
    let unique =
      List.fold_left
        (fun acc hue -> if List.mem hue acc then acc else acc @ [ hue ])
        [] hues
    in
    match unique with [] -> [ neutral.scale ] | _ -> List.map hue_scale_of unique
  in
  let neutral_step step = T.hue_get neutral.scale step in
  let interactive = token_scale "primary" in
  let text_base = neutral_step 100
  and text_muted = neutral_step 200
  and text_faint = neutral_step 300
  and primary = T.hue_get interactive 400
  and background_base = neutral_step 900
  and raised_base = neutral_step 700
  and raised_high = neutral_step 600
  and raised_max = neutral_step 500 in
  let destructive = selected_foreground resolved (get "error") in
  let feedback color = { T.base = color; muted = color } in
  let old = migrate_v1 ~name resolved mode in
  {
    old with
    T.hue =
      {
        gray = neutral.scale;
        blue = hue_scale_of "blue";
        orange = hue_scale_of "orange";
        purple = hue_scale_of "purple";
        red = hue_scale_of "red";
        green = hue_scale_of "green";
        accent = token_scale "accent";
        interactive;
        neutral = neutral.scale;
      };
    categorical;
    text_base;
    text_muted;
    text_faint;
    (* expand.ts selection default: $text.action.primary.$focused *)
    text_selection = text_base;
    text_action_primary =
      T.stateful ~focused:text_base ~selected:primary ~disabled:text_faint
        text_base;
    text_action_secondary =
      T.stateful ~hovered:text_base ~focused:(T.hue_get interactive 200)
        text_muted;
    text_action_destructive =
      T.stateful ~disabled:text_faint destructive;
    text_formfield =
      T.stateful ~hovered:primary ~focused:primary ~pressed:primary
        ~selected:primary ~disabled:text_faint text_base;
    text_feedback_error = feedback (get "error");
    text_feedback_warning = feedback (get "warning");
    text_feedback_success = feedback (get "success");
    text_feedback_info = feedback (get "info");
    background_base;
    background_selection = T.hue_get interactive 600;
    background_raised_base = raised_base;
    background_raised_high = raised_high;
    background_raised_max = raised_max;
    background_action_primary =
      T.stateful ~hovered:raised_base ~focused:(T.hue_get interactive 600)
        ~selected:T.transparent T.transparent;
    background_action_secondary = T.stateful T.transparent;
    background_action_destructive = T.stateful (get "error");
    background_formfield = T.stateful background_base;
    background_feedback_error = background_base;
    background_feedback_warning = background_base;
    background_feedback_success = background_base;
    background_feedback_info = background_base;
    find_text_current = text_base;
    find_background_match = raised_max;
    find_background_current = T.hue_get interactive 600;
    (* @dialog from migrateMode, with lightOverrides on light:
       dialogs sit a step below the page (neutral.800), raised
       high neutral.700, hovered neutral.600. *)
    dialog_background_base =
      (match mode with
       | T.Dark -> dialog_background resolved
       | T.Light ->
           if (get "backgroundPanel").a = 255 then neutral_step 800
           else dialog_background resolved);
    dialog_background_raised_high =
      (match mode with T.Dark -> raised_high | T.Light -> neutral_step 700);
    dialog_action_hovered =
      (match mode with T.Dark -> raised_max | T.Light -> neutral_step 600);
    dialog_footer_text_muted = text_muted;
  }

(* migrateV1 / migrateV1NewDesigns: identical opaque backgrounds in
   both modes collapse to the detected single mode. *)
let resolve_v1 ?(new_designs = true) ~name document mode =
  let migrate =
    if new_designs then migrate_v1_new_designs else migrate_v1
  in
  match (resolve_v1_colors document T.Light, resolve_v1_colors document T.Dark) with
  | Ok light, Ok dark ->
      let light_bg = v1_get light "background"
      and dark_bg = v1_get dark "background" in
      if
        light_bg.a > 0 && dark_bg.a > 0 && light_bg = dark_bg
        && detect_mode light = detect_mode dark
      then
        let detected = detect_mode light in
        Ok (migrate ~name (if detected = T.Light then light else dark) detected)
      else
        Ok
          (migrate ~name
             (match mode with T.Light -> light | T.Dark -> dark)
             mode)
  | Error _ as error, _ -> error
  | _, (Error _ as error) -> error

(* --- v2 theme documents (assets/v2/*.json, custom base documents) --- *)

let rec deep_merge base overlay =
  match (base, overlay) with
  | Json.Object base_fields, Json.Object overlay_fields ->
      Json.Object
        (List.fold_left
           (fun acc (key, value) ->
             match List.assoc_opt key acc with
             | Some existing ->
                 (key, deep_merge existing value)
                 :: List.remove_assoc key acc
             | None -> (key, value) :: acc)
           base_fields overlay_fields)
  | _, overlay -> overlay

(* v2 documents (schema.ts ThemeDocument, resolve.ts
   parseThemeDocument): base carries complete tokens, each provided
   mode carries hues plus partial overrides, and every provided mode
   must resolve while parsing. A broken document is
   [Invalid theme: <name> <value> is an invalid value]
   (themeDecodeError), never a silently transparent token. The
   requested mode falls back to the available one (select.ts). *)
exception Invalid_theme of string

let invalid_theme_value = function
  | Json.String s -> Printf.sprintf "%S" s
  | Json.Number raw -> raw
  | Json.Bool b -> string_of_bool b
  | Json.Null -> "null"
  | Json.Array [] -> "[]"
  | json -> Json.to_string json

let invalid json = raise (Invalid_theme (invalid_theme_value json))
let invalid_word () = raise (Invalid_theme "value")

let is_hex_color s =
  let digits =
    if String.length s > 0 && s.[0] = '#' then
      String.sub s 1 (String.length s - 1)
    else ""
  in
  List.mem (String.length digits) [ 3; 4; 6; 8 ]
  && String.for_all
       (fun c ->
         (c >= '0' && c <= '9') || (c >= 'a' && c <= 'f')
         || (c >= 'A' && c <= 'F'))
       digits

let check_color_value json =
  match json with
  | Json.String "transparent" -> ()
  | Json.String s when is_hex_color s -> ()
  | Json.String s when String.length s > 1 && s.[0] = '$' -> ()
  | _ -> invalid json

let hue_step_names = List.map string_of_int steps

let check_hue_color_value json =
  match json with
  | Json.String s when is_hex_color s -> ()
  | Json.String s ->
      let prefix = "$hue." in
      let ok =
        String.length s > String.length prefix
        && String.sub s 0 (String.length prefix) = prefix
        &&
        match String.rindex_opt s '.' with
        | Some dot ->
            dot > String.length prefix
            && List.mem
                 (String.sub s (dot + 1) (String.length s - dot - 1))
                 hue_step_names
        | None -> false
      in
      if not ok then invalid json
  | _ -> invalid json

let fields_of json =
  match json with Json.Object fields -> fields | _ -> invalid json

let field fields key = List.assoc_opt key fields

let require fields key =
  match field fields key with
  | Some value -> value
  | None -> raise (Invalid_theme "undefined")

let check_stateful ~complete json =
  let fields = fields_of json in
  (match field fields "base" with
   | Some value -> check_color_value value
   | None -> if complete then raise (Invalid_theme "undefined"));
  List.iter
    (fun state ->
      match field fields ("$" ^ state) with
      | Some value -> check_color_value value
      | None -> ())
    [ "hovered"; "focused"; "pressed"; "selected"; "disabled" ]

let check_action ~complete json =
  let fields = fields_of json in
  List.iter
    (fun variant ->
      match field fields variant with
      | Some value -> check_stateful ~complete value
      | None -> if complete then raise (Invalid_theme "undefined"))
    [ "primary"; "secondary"; "destructive" ]

let check_feedback ~complete ~muted json =
  let fields = fields_of json in
  List.iter
    (fun kind ->
      match field fields kind with
      | Some value ->
          let kind_fields = fields_of value in
          (match field kind_fields "base" with
           | Some base -> check_color_value base
           | None -> if complete then raise (Invalid_theme "undefined"));
          if muted then
            (match field kind_fields "muted" with
             | Some value -> check_color_value value
             | None -> ())
      | None -> if complete then raise (Invalid_theme "undefined"))
    [ "error"; "warning"; "success"; "info" ]

let syntax_tokens =
  [ "comment"; "keyword"; "function"; "variable"; "string"; "number"; "type";
    "operator"; "punctuation" ]

let markdown_tokens =
  [ "text"; "heading"; "link"; "linkText"; "code"; "blockQuote"; "emphasis";
    "strong"; "horizontalRule"; "listItem"; "listEnumeration"; "image";
    "imageText"; "codeBlock" ]

let check_tokens ~complete json =
  let fields = fields_of json in
  let section key check =
    match field fields key with
    | Some value -> check value
    | None -> if complete then raise (Invalid_theme "undefined")
  in
  section "text" (fun value ->
      let text = fields_of value in
      let color key required =
        match field text key with
        | Some value -> check_color_value value
        | None -> if required then raise (Invalid_theme "undefined")
      in
      color "base" complete;
      color "muted" complete;
      color "faint" false;
      color "selection" false;
      (match field text "action" with
       | Some value -> check_action ~complete value
       | None -> if complete then raise (Invalid_theme "undefined"));
      (match field text "formfield" with
       | Some value -> check_stateful ~complete value
       | None -> if complete then raise (Invalid_theme "undefined"));
      match field text "feedback" with
      | Some value -> check_feedback ~complete ~muted:true value
      | None -> if complete then raise (Invalid_theme "undefined"));
  section "background" (fun value ->
      let background = fields_of value in
      (match field background "base" with
       | Some value -> check_color_value value
       | None -> if complete then raise (Invalid_theme "undefined"));
      (match field background "selection" with
       | Some value -> check_color_value value
       | None -> ());
      (match field background "raised" with
       | Some value ->
           let raised = fields_of value in
           List.iter
             (fun key ->
               match field raised key with
               | Some value -> check_color_value value
               | None -> if complete then raise (Invalid_theme "undefined"))
             [ "base"; "high"; "max" ]
       | None -> if complete then raise (Invalid_theme "undefined"));
      (match field background "action" with
       | Some value -> check_action ~complete value
       | None -> if complete then raise (Invalid_theme "undefined"));
      (match field background "formfield" with
       | Some value -> check_stateful ~complete value
       | None -> if complete then raise (Invalid_theme "undefined"));
      match field background "feedback" with
      | Some value -> check_feedback ~complete ~muted:false value
      | None -> if complete then raise (Invalid_theme "undefined"));
  List.iter
    (fun key ->
      section key (fun value ->
          let fields = fields_of value in
          match field fields "base" with
          | Some value -> check_color_value value
          | None -> if complete then raise (Invalid_theme "undefined")))
    [ "border"; "scrollbar" ];
  section "diff" (fun value ->
      let diff = fields_of value in
      let group key keys =
        match field diff key with
        | Some value ->
            let fields = fields_of value in
            List.iter
              (fun key ->
                match field fields key with
                | Some value -> check_color_value value
                | None -> if complete then raise (Invalid_theme "undefined"))
              keys
        | None -> if complete then raise (Invalid_theme "undefined")
      in
      group "text" [ "added"; "removed"; "context"; "hunkHeader" ];
      group "background" [ "added"; "removed"; "context" ];
      group "highlight" [ "added"; "removed" ];
      match field diff "lineNumber" with
      | Some value ->
          let fields = fields_of value in
          (match field fields "text" with
           | Some value -> check_color_value value
           | None -> if complete then raise (Invalid_theme "undefined"));
          (match field fields "background" with
           | Some value ->
               let fields = fields_of value in
               List.iter
                 (fun key ->
                   match field fields key with
                   | Some value -> check_color_value value
                   | None ->
                       if complete then raise (Invalid_theme "undefined"))
                 [ "added"; "removed" ]
           | None -> if complete then raise (Invalid_theme "undefined"))
      | None -> if complete then raise (Invalid_theme "undefined"));
  (match field fields "find" with
   | Some value ->
       let find = fields_of value in
       (match field find "text" with
        | Some value ->
            (match field (fields_of value) "current" with
             | Some value -> check_color_value value
             | None -> ())
        | None -> ());
       (match field find "background" with
        | Some value ->
            let fields = fields_of value in
            List.iter
              (fun key ->
                match field fields key with
                | Some value -> check_color_value value
                | None -> ())
              [ "match"; "current" ]
        | None -> ())
   | None -> ());
  let hue_section key tokens =
    section key (fun value ->
        let fields = fields_of value in
        List.iter
          (fun token ->
            match field fields token with
            | Some value -> check_hue_color_value value
            | None -> if complete then raise (Invalid_theme "undefined"))
          tokens)
  in
  hue_section "syntax" syntax_tokens;
  hue_section "markdown" markdown_tokens

let check_dialog json =
  let fields = fields_of json in
  check_tokens ~complete:false json;
  match field fields "@footer" with
  | Some footer -> check_tokens ~complete:false footer
  | None -> ()

let check_categorical json =
  match json with
  | Json.Array [] -> invalid json
  | Json.Array items ->
      List.iter
        (function
          | Json.String name when name <> "" -> ()
          | item -> invalid item)
        items
  | _ -> invalid json

let check_hues json =
  let fields = fields_of json in
  List.iter
    (fun name ->
      if not (List.mem_assoc name fields) then invalid_word ())
    [ "accent"; "interactive"; "neutral" ];
  List.iter
    (fun (name, value) ->
      if name = "" then invalid_word ();
      match value with
      | Json.String s ->
          let prefix = "$hue." in
          if
            not
              (String.length s > String.length prefix
              && String.sub s 0 (String.length prefix) = prefix)
          then invalid value
      | Json.Object scale ->
          List.iter
            (fun (step, color) ->
              if not (List.mem step hue_step_names) then invalid_word ();
              match color with
              | Json.String s when is_hex_color s -> ()
              | _ -> invalid_word ())
            scale;
          List.iter
            (fun step ->
              if not (List.mem_assoc step scale) then invalid_word ())
            hue_step_names
      | _ -> invalid value)
    fields

(* expand.ts defaults injected into a token tree before merging /
   resolving, so references to defaulted tokens resolve too. *)
let expand_tokens json =
  let set_missing fields key value =
    if List.mem_assoc key fields then fields else (key, value) :: fields
  in
  let expand_stateful path json =
    match json with
    | Json.Object fields when List.mem_assoc "base" fields ->
        Json.Object
          (List.fold_left
             (fun fields state ->
               set_missing fields ("$" ^ state)
                 (Json.String ("$" ^ path ^ ".base")))
             fields
             [ "disabled"; "pressed"; "focused"; "selected"; "hovered" ])
    | _ -> json
  in
  let expand_action path json =
    match json with
    | Json.Object fields ->
        Json.Object
          (List.map
             (fun (variant, value) ->
               (variant, expand_stateful (path ^ "." ^ variant) value))
             fields)
    | _ -> json
  in
  match json with
  | Json.Object fields ->
      let fields =
        List.map
          (fun (key, value) ->
            match (key, value) with
            | "text", Json.Object text ->
                let text =
                  if List.mem_assoc "base" text then
                    set_missing text "muted" (Json.String "$text.base")
                  else text
                in
                let text =
                  if List.mem_assoc "muted" text || List.mem_assoc "base" text
                  then set_missing text "faint" (Json.String "$text.muted")
                  else text
                in
                let text =
                  if List.mem_assoc "base" text then
                    set_missing text "selection"
                      (Json.String "$text.action.primary.$focused")
                  else text
                in
                let text =
                  List.map
                    (fun (key, value) ->
                      match key with
                      | "action" -> (key, expand_action "text.action" value)
                      | "formfield" ->
                          (key, expand_stateful "text.formfield" value)
                      | "feedback" -> (
                          match value with
                          | Json.Object kinds ->
                              ( key,
                                Json.Object
                                  (List.map
                                     (fun (kind, feedback) ->
                                       match feedback with
                                       | Json.Object feedback
                                         when List.mem_assoc "base" feedback ->
                                           ( kind,
                                             Json.Object
                                               (set_missing feedback "muted"
                                                  (Json.String
                                                     ("$text.feedback." ^ kind
                                                    ^ ".base"))) )
                                       | _ -> (kind, feedback))
                                     kinds) )
                          | _ -> (key, value))
                      | _ -> (key, value))
                    text
                in
                (key, Json.Object text)
            | "background", Json.Object background ->
                let background =
                  if List.mem_assoc "base" background then
                    set_missing background "selection"
                      (Json.String "$background.action.primary.$focused")
                  else background
                in
                let background =
                  List.map
                    (fun (key, value) ->
                      match key with
                      | "action" ->
                          (key, expand_action "background.action" value)
                      | "formfield" ->
                          (key, expand_stateful "background.formfield" value)
                      | _ -> (key, value))
                    background
                in
                (key, Json.Object background)
            | _ -> (key, value))
          fields
      in
      Json.Object fields
  | _ -> json

let resolve_v2 ~name (document : Json.t) (mode : mode) : (T.t, string) result =
  try
    let document_fields = fields_of document in
    (match field document_fields "$schema" with
     | Some (Json.String _) | None -> ()
     | Some value -> invalid value);
    let base =
      match field document_fields "base" with
      | Some base -> base
      | None -> invalid_word ()
    in
    let base_fields = fields_of base in
    check_tokens ~complete:true base;
    check_categorical (require base_fields "categorical");
    (match field base_fields "@dialog" with
     | Some dialog -> check_dialog dialog
     | None -> ());
    let provided =
      List.filter_map
        (fun candidate ->
          match field document_fields (T.mode_to_string candidate) with
          | Some mode_doc -> Some (candidate, mode_doc)
          | None -> None)
        [ T.Light; T.Dark ]
    in
    if provided = [] then invalid_word ();
    List.iter
      (fun (_, mode_doc) ->
        let fields = fields_of mode_doc in
        (match field fields "hue" with
         | Some hue -> check_hues hue
         | None -> invalid_word ());
        (match field fields "categorical" with
         | Some categorical -> check_categorical categorical
         | None -> ());
        check_tokens ~complete:false mode_doc;
        match field fields "@dialog" with
        | Some dialog -> check_dialog dialog
        | None -> ())
      provided;
    let selected_mode =
      if List.mem_assoc mode provided then mode else fst (List.hd provided)
    in
    (* Resolve one provided mode; called for every provided mode so a
       broken unused mode still fails parsing. *)
    let resolve_mode candidate mode_doc =
      let merged = deep_merge base mode_doc in
      let merged_fields = fields_of merged in
      let hue_fields =
        match field merged_fields "hue" with
        | Some hue -> fields_of hue
        | None -> invalid_word ()
      in
      let rec scale_of hue_name seen =
        if List.mem hue_name seen then invalid_word ();
        match List.assoc_opt hue_name hue_fields with
        | None -> invalid_word ()
        | Some (Json.String alias) ->
            let target =
              String.sub alias 5 (String.length alias - 5)
            in
            scale_of target (hue_name :: seen)
        | Some (Json.Object scale) ->
            List.map
              (fun step ->
                match List.assoc_opt (string_of_int step) scale with
                | Some (Json.String hex) -> (step, T.of_hex hex)
                | _ -> invalid_word ())
              steps
        | Some _ -> invalid_word ()
      in
      let scale_of hue_name = scale_of hue_name [] in
      (* Every hue resolves, categorical hues exist. *)
      List.iter (fun (hue_name, _) -> ignore (scale_of hue_name)) hue_fields;
      let categorical_names =
        match field merged_fields "categorical" with
        | Some (Json.Array items) ->
            List.map
              (function Json.String name -> name | item -> invalid item)
              items
        | _ -> invalid_word ()
      in
      let categorical = List.map scale_of categorical_names in
      let main = expand_tokens merged in
      (* Dialog/footer views: override expanded, then layered on the
         main (or dialog) tokens, contextualize() in resolve.ts. *)
      let dialog_override = field merged_fields "@dialog" in
      let dialog =
        match dialog_override with
        | None -> main
        | Some override ->
            let override_fields = fields_of override in
            let footer = field override_fields "@footer" in
            let override =
              Json.Object (List.remove_assoc "@footer" override_fields)
            in
            let dialog = deep_merge main (expand_tokens override) in
            (match footer with
             | None -> dialog
             | Some _ -> dialog)
      in
      let footer =
        match dialog_override with
        | Some override -> (
            match field (fields_of override) "@footer" with
            | Some footer -> deep_merge dialog (expand_tokens footer)
            | None -> dialog)
        | None -> dialog
      in
      let known_path path =
        let stateful prefix = function
          | [ "base" ] -> true
          | [ state ] ->
              List.mem state
                [ "$hovered"; "$focused"; "$pressed"; "$selected"; "$disabled" ]
          | _ -> false
          |> fun ok -> prefix && ok
        in
        match path with
        | "hue" :: rest -> (
            match List.rev rest with
            | step :: name_parts ->
                name_parts <> [] && List.mem step hue_step_names
            | [] -> false)
        | [ "text"; ("base" | "muted" | "faint" | "selection") ] -> true
        | "text" :: "action" :: variant :: rest ->
            List.mem variant [ "primary"; "secondary"; "destructive" ]
            && stateful true rest
        | "text" :: "formfield" :: rest -> stateful true rest
        | [ "text"; "feedback"; kind; ("base" | "muted") ] ->
            List.mem kind [ "error"; "warning"; "success"; "info" ]
        | [ "background"; ("base" | "selection") ] -> true
        | [ "background"; "raised"; ("base" | "high" | "max") ] -> true
        | "background" :: "action" :: variant :: rest ->
            List.mem variant [ "primary"; "secondary"; "destructive" ]
            && stateful true rest
        | "background" :: "formfield" :: rest -> stateful true rest
        | [ "background"; "feedback"; kind; "base" ] ->
            List.mem kind [ "error"; "warning"; "success"; "info" ]
        | [ ("border" | "scrollbar"); "base" ] -> true
        | [ "diff"; "text"; ("added" | "removed" | "context" | "hunkHeader") ]
          -> true
        | [ "diff"; "background"; ("added" | "removed" | "context") ] -> true
        | [ "diff"; "highlight"; ("added" | "removed") ] -> true
        | [ "diff"; "lineNumber"; "text" ] -> true
        | [ "diff"; "lineNumber"; "background"; ("added" | "removed") ] -> true
        | [ "find"; "text"; "current" ] -> true
        | [ "find"; "background"; ("match" | "current") ] -> true
        | [ "syntax"; token ] -> List.mem token syntax_tokens
        | [ "markdown"; token ] -> List.mem token markdown_tokens
        | _ -> false
      in
      let lookup context path =
        match path with
        | "hue" :: rest -> (
            match List.rev rest with
            | step :: name_parts ->
                let hue_name =
                  String.concat "." (List.rev name_parts)
                in
                (match List.assoc_opt (int_of_string step) (scale_of hue_name) with
                 | Some color -> `Color color
                 | None -> invalid_word ())
            | [] -> invalid_word ())
        | _ ->
            let rec go json = function
              | [] -> json
              | key :: rest -> (
                  match Json.find key json with
                  | Some next -> go next rest
                  | None -> invalid_word ())
            in
            `Json (go context path)
      in
      let rec resolve_color context value chain =
        match value with
        | Json.String "transparent" -> T.transparent
        | Json.String s when is_hex_color s -> T.of_hex s
        | Json.String s when String.length s > 1 && s.[0] = '$' ->
            let target = String.sub s 1 (String.length s - 1) in
            if List.mem target chain then invalid_word ();
            let path = String.split_on_char '.' target in
            if not (known_path path) then invalid_word ();
            (match lookup context path with
             | `Color color -> color
             | `Json target_value ->
                 resolve_color context target_value (target :: chain))
        | _ -> invalid value
      in
      let color_at context path =
        match lookup context path with
        | `Color color -> color
        | `Json value -> resolve_color context value []
      in
      (* Present-but-broken optional colors still fail; only absent
         find colors take the resolve.ts defaults. *)
      let color_opt context path =
        let rec present json = function
          | [] -> Some json
          | key :: rest -> (
              match Json.find key json with
              | Some next -> present next rest
              | None -> None)
        in
        match present context path with
        | Some _ -> Some (color_at context path)
        | None -> None
      in
      let stateful_at context path =
        let base = color_at context (path @ [ "base" ]) in
        let state name =
          match color_opt context (path @ [ "$" ^ name ]) with
          | Some color -> color
          | None -> base
        in
        {
          T.base;
          hovered = state "hovered";
          focused = state "focused";
          pressed = state "pressed";
          selected = state "selected";
          disabled = state "disabled";
        }
      in
      let feedback_at context path =
        let base = color_at context (path @ [ "base" ]) in
        {
          T.base;
          muted =
            (match color_opt context (path @ [ "muted" ]) with
             | Some color -> color
             | None -> base);
        }
      in
      let text_base = color_at main [ "text"; "base" ] in
      let text_muted = color_at main [ "text"; "muted" ] in
      let background_base = color_at main [ "background"; "base" ] in
      let raised_base = color_at main [ "background"; "raised"; "base" ] in
      let raised_high = color_at main [ "background"; "raised"; "high" ] in
      let raised_max = color_at main [ "background"; "raised"; "max" ] in
      let text_action_primary =
        stateful_at main [ "text"; "action"; "primary" ]
      in
      let background_action_primary =
        stateful_at main [ "background"; "action"; "primary" ]
      in
      let hue_or_neutral hue_name =
        if List.mem_assoc hue_name hue_fields then scale_of hue_name
        else scale_of "neutral"
      in
      (* Dialog action hovered, contextualActions(): surface
         $hovered, else surface base, else base $hovered/base. *)
      let dialog_action_hovered =
        let surface =
          match dialog_override with
          | Some override -> (
              match
                Json.find "background" override
                |> Option.map (Json.find "action")
                |> Option.join
                |> Option.map (Json.find "primary")
                |> Option.join
              with
              | Some primary -> Some primary
              | None -> None)
          | None -> None
        in
        let from_surface key =
          match surface with
          | Some primary -> (
              match Json.find key primary with
              | Some value -> Some (resolve_color dialog value [])
              | None -> None)
          | None -> None
        in
        match from_surface "$hovered" with
        | Some color -> color
        | None -> (
            match from_surface "base" with
            | Some color -> color
            | None -> background_action_primary.hovered)
      in
      let theme =
        {
          T.name;
          mode = candidate;
          hue =
            {
              gray = hue_or_neutral "gray";
              blue = hue_or_neutral "blue";
              orange = hue_or_neutral "orange";
              purple = hue_or_neutral "purple";
              red = hue_or_neutral "red";
              green = hue_or_neutral "green";
              accent = scale_of "accent";
              interactive = scale_of "interactive";
              neutral = scale_of "neutral";
            };
          categorical;
          text_base;
          text_muted;
          text_faint = color_at main [ "text"; "faint" ];
          text_selection = color_at main [ "text"; "selection" ];
          text_action_primary;
          text_action_secondary =
            stateful_at main [ "text"; "action"; "secondary" ];
          text_action_destructive =
            stateful_at main [ "text"; "action"; "destructive" ];
          text_formfield = stateful_at main [ "text"; "formfield" ];
          text_feedback_error =
            feedback_at main [ "text"; "feedback"; "error" ];
          text_feedback_warning =
            feedback_at main [ "text"; "feedback"; "warning" ];
          text_feedback_success =
            feedback_at main [ "text"; "feedback"; "success" ];
          text_feedback_info = feedback_at main [ "text"; "feedback"; "info" ];
          background_base;
          background_selection = color_at main [ "background"; "selection" ];
          background_raised_base = raised_base;
          background_raised_high = raised_high;
          background_raised_max = raised_max;
          background_action_primary;
          background_action_secondary =
            stateful_at main [ "background"; "action"; "secondary" ];
          background_action_destructive =
            stateful_at main [ "background"; "action"; "destructive" ];
          background_formfield = stateful_at main [ "background"; "formfield" ];
          background_feedback_error =
            color_at main [ "background"; "feedback"; "error"; "base" ];
          background_feedback_warning =
            color_at main [ "background"; "feedback"; "warning"; "base" ];
          background_feedback_success =
            color_at main [ "background"; "feedback"; "success"; "base" ];
          background_feedback_info =
            color_at main [ "background"; "feedback"; "info"; "base" ];
          border_base = color_at main [ "border"; "base" ];
          scrollbar_base = color_at main [ "scrollbar"; "base" ];
          diff =
            {
              text_added = color_at main [ "diff"; "text"; "added" ];
              text_removed = color_at main [ "diff"; "text"; "removed" ];
              text_context = color_at main [ "diff"; "text"; "context" ];
              text_hunk_header =
                color_at main [ "diff"; "text"; "hunkHeader" ];
              background_added =
                color_at main [ "diff"; "background"; "added" ];
              background_removed =
                color_at main [ "diff"; "background"; "removed" ];
              background_context =
                color_at main [ "diff"; "background"; "context" ];
              highlight_added =
                color_at main [ "diff"; "highlight"; "added" ];
              highlight_removed =
                color_at main [ "diff"; "highlight"; "removed" ];
              line_number_text =
                color_at main [ "diff"; "lineNumber"; "text" ];
              line_number_background_added =
                color_at main
                  [ "diff"; "lineNumber"; "background"; "added" ];
              line_number_background_removed =
                color_at main
                  [ "diff"; "lineNumber"; "background"; "removed" ];
            };
          find_text_current =
            (match color_opt main [ "find"; "text"; "current" ] with
             | Some color -> color
             | None -> text_action_primary.focused);
          find_background_match =
            (match color_opt main [ "find"; "background"; "match" ] with
             | Some color -> color
             | None -> raised_max);
          find_background_current =
            (match color_opt main [ "find"; "background"; "current" ] with
             | Some color -> color
             | None -> background_action_primary.focused);
          syntax =
            {
              comment = color_at main [ "syntax"; "comment" ];
              keyword = color_at main [ "syntax"; "keyword" ];
              function_ = color_at main [ "syntax"; "function" ];
              variable = color_at main [ "syntax"; "variable" ];
              string_ = color_at main [ "syntax"; "string" ];
              number = color_at main [ "syntax"; "number" ];
              type_ = color_at main [ "syntax"; "type" ];
              operator = color_at main [ "syntax"; "operator" ];
              punctuation = color_at main [ "syntax"; "punctuation" ];
            };
          markdown =
            {
              text = color_at main [ "markdown"; "text" ];
              heading = color_at main [ "markdown"; "heading" ];
              link = color_at main [ "markdown"; "link" ];
              link_text = color_at main [ "markdown"; "linkText" ];
              code = color_at main [ "markdown"; "code" ];
              block_quote = color_at main [ "markdown"; "blockQuote" ];
              emphasis = color_at main [ "markdown"; "emphasis" ];
              strong = color_at main [ "markdown"; "strong" ];
              horizontal_rule =
                color_at main [ "markdown"; "horizontalRule" ];
              list_item = color_at main [ "markdown"; "listItem" ];
              list_enumeration =
                color_at main [ "markdown"; "listEnumeration" ];
              image = color_at main [ "markdown"; "image" ];
              image_text = color_at main [ "markdown"; "imageText" ];
              code_block = color_at main [ "markdown"; "codeBlock" ];
            };
          dialog_background_base = color_at dialog [ "background"; "base" ];
          dialog_background_raised_high =
            color_at dialog [ "background"; "raised"; "high" ];
          dialog_action_hovered;
          dialog_footer_text_muted = color_at footer [ "text"; "muted" ];
        }
      in
      (* Resolve the dialog/footer surfaces fully, as resolveView
         does for every view while parsing. *)
      let all_paths =
        let stateful prefix =
          List.map
            (fun key -> prefix @ [ key ])
            [ "base"; "$hovered"; "$focused"; "$pressed"; "$selected";
              "$disabled" ]
        in
        [ [ "text"; "base" ]; [ "text"; "muted" ]; [ "text"; "faint" ];
          [ "text"; "selection" ]; [ "background"; "base" ];
          [ "background"; "selection" ];
          [ "background"; "raised"; "base" ];
          [ "background"; "raised"; "high" ];
          [ "background"; "raised"; "max" ]; [ "border"; "base" ];
          [ "scrollbar"; "base" ] ]
        @ List.concat_map
            (fun variant ->
              stateful [ "text"; "action"; variant ]
              @ stateful [ "background"; "action"; variant ])
            [ "primary"; "secondary"; "destructive" ]
        @ stateful [ "text"; "formfield" ]
        @ stateful [ "background"; "formfield" ]
        @ List.concat_map
            (fun kind ->
              [ [ "text"; "feedback"; kind; "base" ];
                [ "text"; "feedback"; kind; "muted" ];
                [ "background"; "feedback"; kind; "base" ] ])
            [ "error"; "warning"; "success"; "info" ]
        @ List.map (fun token -> [ "syntax"; token ]) syntax_tokens
        @ List.map (fun token -> [ "markdown"; token ]) markdown_tokens
        @ [ [ "diff"; "text"; "added" ]; [ "diff"; "text"; "removed" ];
            [ "diff"; "text"; "context" ]; [ "diff"; "text"; "hunkHeader" ];
            [ "diff"; "background"; "added" ];
            [ "diff"; "background"; "removed" ];
            [ "diff"; "background"; "context" ];
            [ "diff"; "highlight"; "added" ];
            [ "diff"; "highlight"; "removed" ];
            [ "diff"; "lineNumber"; "text" ];
            [ "diff"; "lineNumber"; "background"; "added" ];
            [ "diff"; "lineNumber"; "background"; "removed" ] ]
      in
      List.iter
        (fun context ->
          List.iter (fun path -> ignore (color_at context path)) all_paths;
          List.iter
            (fun path -> ignore (color_opt context path))
            [ [ "find"; "text"; "current" ];
              [ "find"; "background"; "match" ];
              [ "find"; "background"; "current" ] ])
        [ dialog; footer ];
      theme
    in
    let resolved =
      List.map (fun (candidate, doc) -> (candidate, resolve_mode candidate doc)) provided
    in
    Ok (List.assoc selected_mode resolved)
  with Invalid_theme value ->
    Error
      (Printf.sprintf "Invalid theme: %s %s is an invalid value" name value)


(* --- built-in theme data (assets transcribed verbatim) --- *)

let builtin_v1_documents =
  [
    ("aura", {|{"$schema":"https://opencode.ai/theme.json","defs":{"darkBg":"#0f0f0f","darkBgPanel":"#15141b","darkBorder":"#2d2d2d","darkFgMuted":"#6d6d6d","darkFg":"#edecee","purple":"#a277ff","pink":"#f694ff","blue":"#82e2ff","red":"#ff6767","orange":"#ffca85","cyan":"#61ffca","green":"#9dff65"},"theme":{"primary":"purple","secondary":"pink","accent":"purple","error":"red","warning":"orange","success":"cyan","info":"purple","text":"darkFg","textMuted":"darkFgMuted","background":"darkBg","backgroundPanel":"darkBgPanel","backgroundElement":"darkBgPanel","border":"darkBorder","borderActive":"darkFgMuted","borderSubtle":"darkBorder","diffAdded":"cyan","diffRemoved":"red","diffContext":"darkFgMuted","diffHunkHeader":"darkFgMuted","diffHighlightAdded":"cyan","diffHighlightRemoved":"red","diffAddedBg":"#354933","diffRemovedBg":"#3f191a","diffContextBg":"darkBgPanel","diffLineNumber":"#898989","diffAddedLineNumberBg":"#162620","diffRemovedLineNumberBg":"#26161a","markdownText":"darkFg","markdownHeading":"purple","markdownLink":"pink","markdownLinkText":"purple","markdownCode":"cyan","markdownBlockQuote":"darkFgMuted","markdownEmph":"orange","markdownStrong":"purple","markdownHorizontalRule":"darkFgMuted","markdownListItem":"purple","markdownListEnumeration":"purple","markdownImage":"pink","markdownImageText":"purple","markdownCodeBlock":"darkFg","syntaxComment":"darkFgMuted","syntaxKeyword":"pink","syntaxFunction":"purple","syntaxVariable":"purple","syntaxString":"cyan","syntaxNumber":"green","syntaxType":"purple","syntaxOperator":"pink","syntaxPunctuation":"darkFg"}}|});
    ("ayu", {|{"$schema":"https://opencode.ai/theme.json","defs":{"darkBg":"#0B0E14","darkBgAlt":"#0D1017","darkLine":"#11151C","darkPanel":"#0F131A","darkFg":"#BFBDB6","darkFgMuted":"#565B66","darkGutter":"#6C7380","darkTag":"#39BAE6","darkFunc":"#FFB454","darkEntity":"#59C2FF","darkString":"#AAD94C","darkRegexp":"#95E6CB","darkMarkup":"#F07178","darkKeyword":"#FF8F40","darkSpecial":"#E6B673","darkComment":"#ACB6BF","darkConstant":"#D2A6FF","darkOperator":"#F29668","darkAdded":"#7FD962","darkRemoved":"#F26D78","darkAccent":"#E6B450","darkError":"#D95757","darkIndentActive":"#6C7380"},"theme":{"primary":"darkEntity","secondary":"darkConstant","accent":"darkAccent","error":"darkError","warning":"darkSpecial","success":"darkAdded","info":"darkTag","text":"darkFg","textMuted":"darkFgMuted","background":"darkBg","backgroundPanel":"darkPanel","backgroundElement":"darkBgAlt","border":"darkGutter","borderActive":"darkIndentActive","borderSubtle":"darkLine","diffAdded":"darkAdded","diffRemoved":"darkRemoved","diffContext":"darkComment","diffHunkHeader":"darkComment","diffHighlightAdded":"darkString","diffHighlightRemoved":"darkMarkup","diffAddedBg":"#20303b","diffRemovedBg":"#37222c","diffContextBg":"darkPanel","diffLineNumber":"diffContext","diffAddedLineNumberBg":"#1b2b34","diffRemovedLineNumberBg":"#2d1f26","markdownText":"darkFg","markdownHeading":"darkConstant","markdownLink":"darkEntity","markdownLinkText":"darkTag","markdownCode":"darkString","markdownBlockQuote":"darkSpecial","markdownEmph":"darkSpecial","markdownStrong":"darkFunc","markdownHorizontalRule":"darkFgMuted","markdownListItem":"darkEntity","markdownListEnumeration":"darkTag","markdownImage":"darkEntity","markdownImageText":"darkTag","markdownCodeBlock":"darkFg","syntaxComment":"darkComment","syntaxKeyword":"darkKeyword","syntaxFunction":"darkFunc","syntaxVariable":"darkEntity","syntaxString":"darkString","syntaxNumber":"darkConstant","syntaxType":"darkSpecial","syntaxOperator":"darkOperator","syntaxPunctuation":"darkFg"}}|});
    ("catppuccin", {|{"$schema":"https://opencode.ai/theme.json","defs":{"lightRosewater":"#dc8a78","lightFlamingo":"#dd7878","lightPink":"#ea76cb","lightMauve":"#8839ef","lightRed":"#d20f39","lightMaroon":"#e64553","lightPeach":"#fe640b","lightYellow":"#df8e1d","lightGreen":"#40a02b","lightTeal":"#179299","lightSky":"#04a5e5","lightSapphire":"#209fb5","lightBlue":"#1e66f5","lightLavender":"#7287fd","lightText":"#4c4f69","lightSubtext1":"#5c5f77","lightSubtext0":"#6c6f85","lightOverlay2":"#7c7f93","lightOverlay1":"#8c8fa1","lightOverlay0":"#9ca0b0","lightSurface2":"#acb0be","lightSurface1":"#bcc0cc","lightSurface0":"#ccd0da","lightBase":"#eff1f5","lightMantle":"#e6e9ef","lightCrust":"#dce0e8","darkRosewater":"#f5e0dc","darkFlamingo":"#f2cdcd","darkPink":"#f5c2e7","darkMauve":"#cba6f7","darkRed":"#f38ba8","darkMaroon":"#eba0ac","darkPeach":"#fab387","darkYellow":"#f9e2af","darkGreen":"#a6e3a1","darkTeal":"#94e2d5","darkSky":"#89dceb","darkSapphire":"#74c7ec","darkBlue":"#89b4fa","darkLavender":"#b4befe","darkText":"#cdd6f4","darkSubtext1":"#bac2de","darkSubtext0":"#a6adc8","darkOverlay2":"#9399b2","darkOverlay1":"#7f849c","darkOverlay0":"#6c7086","darkSurface2":"#585b70","darkSurface1":"#45475a","darkSurface0":"#313244","darkBase":"#1e1e2e","darkMantle":"#181825","darkCrust":"#11111b"},"theme":{"primary":{"dark":"darkBlue","light":"lightBlue"},"secondary":{"dark":"darkMauve","light":"lightMauve"},"accent":{"dark":"darkPink","light":"lightPink"},"error":{"dark":"darkRed","light":"lightRed"},"warning":{"dark":"darkYellow","light":"lightYellow"},"success":{"dark":"darkGreen","light":"lightGreen"},"info":{"dark":"darkTeal","light":"lightTeal"},"text":{"dark":"darkText","light":"lightText"},"textMuted":{"dark":"darkOverlay2","light":"lightOverlay2"},"background":{"dark":"darkBase","light":"lightBase"},"backgroundPanel":{"dark":"darkMantle","light":"lightMantle"},"backgroundElement":{"dark":"darkCrust","light":"lightCrust"},"border":{"dark":"darkSurface0","light":"lightSurface0"},"borderActive":{"dark":"darkSurface1","light":"lightSurface1"},"borderSubtle":{"dark":"darkSurface2","light":"lightSurface2"},"diffAdded":{"dark":"darkGreen","light":"lightGreen"},"diffRemoved":{"dark":"darkRed","light":"lightRed"},"diffContext":{"dark":"darkOverlay2","light":"lightOverlay2"},"diffHunkHeader":{"dark":"darkPeach","light":"lightPeach"},"diffHighlightAdded":{"dark":"darkGreen","light":"lightGreen"},"diffHighlightRemoved":{"dark":"darkRed","light":"lightRed"},"diffAddedBg":{"dark":"#24312b","light":"#d6f0d9"},"diffRemovedBg":{"dark":"#3c2a32","light":"#f6dfe2"},"diffContextBg":{"dark":"darkMantle","light":"lightMantle"},"diffLineNumber":{"dark":"textMuted","light":"#5b5d63"},"diffAddedLineNumberBg":{"dark":"#1e2a25","light":"#c9e3cb"},"diffRemovedLineNumberBg":{"dark":"#32232a","light":"#e9d3d6"},"markdownText":{"dark":"darkText","light":"lightText"},"markdownHeading":{"dark":"darkMauve","light":"lightMauve"},"markdownLink":{"dark":"darkBlue","light":"lightBlue"},"markdownLinkText":{"dark":"darkSky","light":"lightSky"},"markdownCode":{"dark":"darkGreen","light":"lightGreen"},"markdownBlockQuote":{"dark":"darkYellow","light":"lightYellow"},"markdownEmph":{"dark":"darkYellow","light":"lightYellow"},"markdownStrong":{"dark":"darkPeach","light":"lightPeach"},"markdownHorizontalRule":{"dark":"darkSubtext0","light":"lightSubtext0"},"markdownListItem":{"dark":"darkBlue","light":"lightBlue"},"markdownListEnumeration":{"dark":"darkSky","light":"lightSky"},"markdownImage":{"dark":"darkBlue","light":"lightBlue"},"markdownImageText":{"dark":"darkSky","light":"lightSky"},"markdownCodeBlock":{"dark":"darkText","light":"lightText"},"syntaxComment":{"dark":"darkOverlay2","light":"lightOverlay2"},"syntaxKeyword":{"dark":"darkMauve","light":"lightMauve"},"syntaxFunction":{"dark":"darkBlue","light":"lightBlue"},"syntaxVariable":{"dark":"darkRed","light":"lightRed"},"syntaxString":{"dark":"darkGreen","light":"lightGreen"},"syntaxNumber":{"dark":"darkPeach","light":"lightPeach"},"syntaxType":{"dark":"darkYellow","light":"lightYellow"},"syntaxOperator":{"dark":"darkSky","light":"lightSky"},"syntaxPunctuation":{"dark":"darkText","light":"lightText"}}}|});
    ("catppuccin-frappe", {|{"$schema":"https://opencode.ai/theme.json","defs":{"frappeRosewater":"#f2d5cf","frappeFlamingo":"#eebebe","frappePink":"#f4b8e4","frappeMauve":"#ca9ee6","frappeRed":"#e78284","frappeMaroon":"#ea999c","frappePeach":"#ef9f76","frappeYellow":"#e5c890","frappeGreen":"#a6d189","frappeTeal":"#81c8be","frappeSky":"#99d1db","frappeSapphire":"#85c1dc","frappeBlue":"#8da4e2","frappeLavender":"#babbf1","frappeText":"#c6d0f5","frappeSubtext1":"#b5bfe2","frappeSubtext0":"#a5adce","frappeOverlay2":"#949cb8","frappeOverlay1":"#838ba7","frappeOverlay0":"#737994","frappeSurface2":"#626880","frappeSurface1":"#51576d","frappeSurface0":"#414559","frappeBase":"#303446","frappeMantle":"#292c3c","frappeCrust":"#232634"},"theme":{"primary":{"dark":"frappeBlue","light":"frappeBlue"},"secondary":{"dark":"frappeMauve","light":"frappeMauve"},"accent":{"dark":"frappePink","light":"frappePink"},"error":{"dark":"frappeRed","light":"frappeRed"},"warning":{"dark":"frappeYellow","light":"frappeYellow"},"success":{"dark":"frappeGreen","light":"frappeGreen"},"info":{"dark":"frappeTeal","light":"frappeTeal"},"text":{"dark":"frappeText","light":"frappeText"},"textMuted":{"dark":"frappeOverlay2","light":"frappeOverlay2"},"background":{"dark":"frappeBase","light":"frappeBase"},"backgroundPanel":{"dark":"frappeMantle","light":"frappeMantle"},"backgroundElement":{"dark":"frappeCrust","light":"frappeCrust"},"border":{"dark":"frappeSurface0","light":"frappeSurface0"},"borderActive":{"dark":"frappeSurface1","light":"frappeSurface1"},"borderSubtle":{"dark":"frappeSurface2","light":"frappeSurface2"},"diffAdded":{"dark":"frappeGreen","light":"frappeGreen"},"diffRemoved":{"dark":"frappeRed","light":"frappeRed"},"diffContext":{"dark":"frappeOverlay2","light":"frappeOverlay2"},"diffHunkHeader":{"dark":"frappePeach","light":"frappePeach"},"diffHighlightAdded":{"dark":"frappeGreen","light":"frappeGreen"},"diffHighlightRemoved":{"dark":"frappeRed","light":"frappeRed"},"diffAddedBg":{"dark":"#29342b","light":"#29342b"},"diffRemovedBg":{"dark":"#3a2a31","light":"#3a2a31"},"diffContextBg":{"dark":"frappeMantle","light":"frappeMantle"},"diffLineNumber":"textMuted","diffAddedLineNumberBg":{"dark":"#223025","light":"#223025"},"diffRemovedLineNumberBg":{"dark":"#2f242b","light":"#2f242b"},"markdownText":{"dark":"frappeText","light":"frappeText"},"markdownHeading":{"dark":"frappeMauve","light":"frappeMauve"},"markdownLink":{"dark":"frappeBlue","light":"frappeBlue"},"markdownLinkText":{"dark":"frappeSky","light":"frappeSky"},"markdownCode":{"dark":"frappeGreen","light":"frappeGreen"},"markdownBlockQuote":{"dark":"frappeYellow","light":"frappeYellow"},"markdownEmph":{"dark":"frappeYellow","light":"frappeYellow"},"markdownStrong":{"dark":"frappePeach","light":"frappePeach"},"markdownHorizontalRule":{"dark":"frappeSubtext0","light":"frappeSubtext0"},"markdownListItem":{"dark":"frappeBlue","light":"frappeBlue"},"markdownListEnumeration":{"dark":"frappeSky","light":"frappeSky"},"markdownImage":{"dark":"frappeBlue","light":"frappeBlue"},"markdownImageText":{"dark":"frappeSky","light":"frappeSky"},"markdownCodeBlock":{"dark":"frappeText","light":"frappeText"},"syntaxComment":{"dark":"frappeOverlay2","light":"frappeOverlay2"},"syntaxKeyword":{"dark":"frappeMauve","light":"frappeMauve"},"syntaxFunction":{"dark":"frappeBlue","light":"frappeBlue"},"syntaxVariable":{"dark":"frappeRed","light":"frappeRed"},"syntaxString":{"dark":"frappeGreen","light":"frappeGreen"},"syntaxNumber":{"dark":"frappePeach","light":"frappePeach"},"syntaxType":{"dark":"frappeYellow","light":"frappeYellow"},"syntaxOperator":{"dark":"frappeSky","light":"frappeSky"},"syntaxPunctuation":{"dark":"frappeText","light":"frappeText"}}}|});
    ("catppuccin-macchiato", {|{"$schema":"https://opencode.ai/theme.json","defs":{"macRosewater":"#f4dbd6","macFlamingo":"#f0c6c6","macPink":"#f5bde6","macMauve":"#c6a0f6","macRed":"#ed8796","macMaroon":"#ee99a0","macPeach":"#f5a97f","macYellow":"#eed49f","macGreen":"#a6da95","macTeal":"#8bd5ca","macSky":"#91d7e3","macSapphire":"#7dc4e4","macBlue":"#8aadf4","macLavender":"#b7bdf8","macText":"#cad3f5","macSubtext1":"#b8c0e0","macSubtext0":"#a5adcb","macOverlay2":"#939ab7","macOverlay1":"#8087a2","macOverlay0":"#6e738d","macSurface2":"#5b6078","macSurface1":"#494d64","macSurface0":"#363a4f","macBase":"#24273a","macMantle":"#1e2030","macCrust":"#181926"},"theme":{"primary":{"dark":"macBlue","light":"macBlue"},"secondary":{"dark":"macMauve","light":"macMauve"},"accent":{"dark":"macPink","light":"macPink"},"error":{"dark":"macRed","light":"macRed"},"warning":{"dark":"macYellow","light":"macYellow"},"success":{"dark":"macGreen","light":"macGreen"},"info":{"dark":"macTeal","light":"macTeal"},"text":{"dark":"macText","light":"macText"},"textMuted":{"dark":"macOverlay2","light":"macOverlay2"},"background":{"dark":"macBase","light":"macBase"},"backgroundPanel":{"dark":"macMantle","light":"macMantle"},"backgroundElement":{"dark":"macCrust","light":"macCrust"},"border":{"dark":"macSurface0","light":"macSurface0"},"borderActive":{"dark":"macSurface1","light":"macSurface1"},"borderSubtle":{"dark":"macSurface2","light":"macSurface2"},"diffAdded":{"dark":"macGreen","light":"macGreen"},"diffRemoved":{"dark":"macRed","light":"macRed"},"diffContext":{"dark":"macOverlay2","light":"macOverlay2"},"diffHunkHeader":{"dark":"macPeach","light":"macPeach"},"diffHighlightAdded":{"dark":"macGreen","light":"macGreen"},"diffHighlightRemoved":{"dark":"macRed","light":"macRed"},"diffAddedBg":{"dark":"#29342b","light":"#29342b"},"diffRemovedBg":{"dark":"#3a2a31","light":"#3a2a31"},"diffContextBg":{"dark":"macMantle","light":"macMantle"},"diffLineNumber":"textMuted","diffAddedLineNumberBg":{"dark":"#223025","light":"#223025"},"diffRemovedLineNumberBg":{"dark":"#2f242b","light":"#2f242b"},"markdownText":{"dark":"macText","light":"macText"},"markdownHeading":{"dark":"macMauve","light":"macMauve"},"markdownLink":{"dark":"macBlue","light":"macBlue"},"markdownLinkText":{"dark":"macSky","light":"macSky"},"markdownCode":{"dark":"macGreen","light":"macGreen"},"markdownBlockQuote":{"dark":"macYellow","light":"macYellow"},"markdownEmph":{"dark":"macYellow","light":"macYellow"},"markdownStrong":{"dark":"macPeach","light":"macPeach"},"markdownHorizontalRule":{"dark":"macSubtext0","light":"macSubtext0"},"markdownListItem":{"dark":"macBlue","light":"macBlue"},"markdownListEnumeration":{"dark":"macSky","light":"macSky"},"markdownImage":{"dark":"macBlue","light":"macBlue"},"markdownImageText":{"dark":"macSky","light":"macSky"},"markdownCodeBlock":{"dark":"macText","light":"macText"},"syntaxComment":{"dark":"macOverlay2","light":"macOverlay2"},"syntaxKeyword":{"dark":"macMauve","light":"macMauve"},"syntaxFunction":{"dark":"macBlue","light":"macBlue"},"syntaxVariable":{"dark":"macRed","light":"macRed"},"syntaxString":{"dark":"macGreen","light":"macGreen"},"syntaxNumber":{"dark":"macPeach","light":"macPeach"},"syntaxType":{"dark":"macYellow","light":"macYellow"},"syntaxOperator":{"dark":"macSky","light":"macSky"},"syntaxPunctuation":{"dark":"macText","light":"macText"}}}|});
    ("cobalt2", {|{"$schema":"https://opencode.ai/theme.json","defs":{"background":"#193549","backgroundAlt":"#122738","backgroundPanel":"#1f4662","foreground":"#ffffff","foregroundMuted":"#adb7c9","yellow":"#ffc600","yellowBright":"#ffe14c","orange":"#ff9d00","orangeBright":"#ffb454","mint":"#2affdf","mintBright":"#7efff5","blue":"#0088ff","blueBright":"#5cb7ff","pink":"#ff628c","pinkBright":"#ff86a5","green":"#9eff80","greenBright":"#b9ff9f","purple":"#9a5feb","purpleBright":"#b88cfd","red":"#ff0088","redBright":"#ff5fb3"},"theme":{"primary":{"dark":"blue","light":"#0066cc"},"secondary":{"dark":"purple","light":"#7c4dff"},"accent":{"dark":"mint","light":"#00acc1"},"error":{"dark":"red","light":"#e91e63"},"warning":{"dark":"yellow","light":"#ff9800"},"success":{"dark":"green","light":"#4caf50"},"info":{"dark":"orange","light":"#ff5722"},"text":{"dark":"foreground","light":"#193549"},"textMuted":{"dark":"foregroundMuted","light":"#5c6b7d"},"background":{"dark":"#193549","light":"#ffffff"},"backgroundPanel":{"dark":"#122738","light":"#f5f7fa"},"backgroundElement":{"dark":"#1f4662","light":"#e8ecf1"},"border":{"dark":"#1f4662","light":"#d3dae3"},"borderActive":{"dark":"blue","light":"#0066cc"},"borderSubtle":{"dark":"#0e1e2e","light":"#e8ecf1"},"diffAdded":{"dark":"green","light":"#4caf50"},"diffRemoved":{"dark":"red","light":"#e91e63"},"diffContext":{"dark":"foregroundMuted","light":"#5c6b7d"},"diffHunkHeader":{"dark":"mint","light":"#00acc1"},"diffHighlightAdded":{"dark":"greenBright","light":"#4caf50"},"diffHighlightRemoved":{"dark":"redBright","light":"#e91e63"},"diffAddedBg":{"dark":"#1a3a2a","light":"#e8f5e9"},"diffRemovedBg":{"dark":"#3a1a2a","light":"#ffebee"},"diffContextBg":{"dark":"#122738","light":"#f5f7fa"},"diffLineNumber":"textMuted","diffAddedLineNumberBg":{"dark":"#1a3a2a","light":"#e8f5e9"},"diffRemovedLineNumberBg":{"dark":"#3a1a2a","light":"#ffebee"},"markdownText":{"dark":"foreground","light":"#193549"},"markdownHeading":{"dark":"yellow","light":"#ff9800"},"markdownLink":{"dark":"blue","light":"#0066cc"},"markdownLinkText":{"dark":"mint","light":"#00acc1"},"markdownCode":{"dark":"green","light":"#4caf50"},"markdownBlockQuote":{"dark":"foregroundMuted","light":"#5c6b7d"},"markdownEmph":{"dark":"orange","light":"#ff5722"},"markdownStrong":{"dark":"pink","light":"#e91e63"},"markdownHorizontalRule":{"dark":"#2d5a7b","light":"#d3dae3"},"markdownListItem":{"dark":"blue","light":"#0066cc"},"markdownListEnumeration":{"dark":"mint","light":"#00acc1"},"markdownImage":{"dark":"blue","light":"#0066cc"},"markdownImageText":{"dark":"mint","light":"#00acc1"},"markdownCodeBlock":{"dark":"foreground","light":"#193549"},"syntaxComment":{"dark":"#0088ff","light":"#5c6b7d"},"syntaxKeyword":{"dark":"orange","light":"#ff5722"},"syntaxFunction":{"dark":"yellow","light":"#ff9800"},"syntaxVariable":{"dark":"foreground","light":"#193549"},"syntaxString":{"dark":"green","light":"#4caf50"},"syntaxNumber":{"dark":"pink","light":"#e91e63"},"syntaxType":{"dark":"mint","light":"#00acc1"},"syntaxOperator":{"dark":"orange","light":"#ff5722"},"syntaxPunctuation":{"dark":"foreground","light":"#193549"}}}|});
    ("cursor", {|{"$schema":"https://opencode.ai/theme.json","defs":{"darkBg":"#181818","darkPanel":"#141414","darkElement":"#262626","darkFg":"#e4e4e4","darkMuted":"#e4e4e45e","darkBorder":"#e4e4e413","darkBorderActive":"#e4e4e426","darkCyan":"#88c0d0","darkBlue":"#81a1c1","darkGreen":"#3fa266","darkGreenBright":"#70b489","darkRed":"#e34671","darkRedBright":"#fc6b83","darkYellow":"#f1b467","darkOrange":"#d2943e","darkPink":"#E394DC","darkPurple":"#AAA0FA","darkTeal":"#82D2CE","darkSyntaxYellow":"#F8C762","darkSyntaxOrange":"#EFB080","darkSyntaxGreen":"#A8CC7C","darkSyntaxBlue":"#87C3FF","lightBg":"#fcfcfc","lightPanel":"#f3f3f3","lightElement":"#ededed","lightFg":"#141414","lightMuted":"#141414ad","lightBorder":"#14141413","lightBorderActive":"#14141426","lightTeal":"#6f9ba6","lightBlue":"#3c7cab","lightBlueDark":"#206595","lightGreen":"#1f8a65","lightGreenBright":"#55a583","lightRed":"#cf2d56","lightRedBright":"#e75e78","lightOrange":"#db704b","lightYellow":"#c08532","lightPurple":"#9e94d5","lightPurpleDark":"#6049b3","lightPink":"#b8448b","lightMagenta":"#b3003f"},"theme":{"primary":{"dark":"darkCyan","light":"lightTeal"},"secondary":{"dark":"darkBlue","light":"lightBlue"},"accent":{"dark":"darkCyan","light":"lightTeal"},"error":{"dark":"darkRed","light":"lightRed"},"warning":{"dark":"darkYellow","light":"lightOrange"},"success":{"dark":"darkGreen","light":"lightGreen"},"info":{"dark":"darkBlue","light":"lightBlue"},"text":{"dark":"darkFg","light":"lightFg"},"textMuted":{"dark":"darkMuted","light":"lightMuted"},"background":{"dark":"darkBg","light":"lightBg"},"backgroundPanel":{"dark":"darkPanel","light":"lightPanel"},"backgroundElement":{"dark":"darkElement","light":"lightElement"},"border":{"dark":"darkBorder","light":"lightBorder"},"borderActive":{"dark":"darkCyan","light":"lightTeal"},"borderSubtle":{"dark":"#0f0f0f","light":"#e0e0e0"},"diffAdded":{"dark":"darkGreen","light":"lightGreen"},"diffRemoved":{"dark":"darkRed","light":"lightRed"},"diffContext":{"dark":"darkMuted","light":"lightMuted"},"diffHunkHeader":{"dark":"darkMuted","light":"lightMuted"},"diffHighlightAdded":{"dark":"darkGreenBright","light":"lightGreenBright"},"diffHighlightRemoved":{"dark":"darkRedBright","light":"lightRedBright"},"diffAddedBg":{"dark":"#3fa26633","light":"#1f8a651f"},"diffRemovedBg":{"dark":"#b8004933","light":"#cf2d5614"},"diffContextBg":{"dark":"darkPanel","light":"lightPanel"},"diffLineNumber":{"dark":"#eeeeee87","light":"textMuted"},"diffAddedLineNumberBg":{"dark":"#3fa26633","light":"#1f8a651f"},"diffRemovedLineNumberBg":{"dark":"#b8004933","light":"#cf2d5614"},"markdownText":{"dark":"darkFg","light":"lightFg"},"markdownHeading":{"dark":"darkPurple","light":"lightBlueDark"},"markdownLink":{"dark":"darkTeal","light":"lightBlueDark"},"markdownLinkText":{"dark":"darkBlue","light":"lightMuted"},"markdownCode":{"dark":"darkPink","light":"lightGreen"},"markdownBlockQuote":{"dark":"darkMuted","light":"lightMuted"},"markdownEmph":{"dark":"darkTeal","light":"lightFg"},"markdownStrong":{"dark":"darkSyntaxYellow","light":"lightFg"},"markdownHorizontalRule":{"dark":"darkMuted","light":"lightMuted"},"markdownListItem":{"dark":"darkFg","light":"lightFg"},"markdownListEnumeration":{"dark":"darkCyan","light":"lightMuted"},"markdownImage":{"dark":"darkCyan","light":"lightBlueDark"},"markdownImageText":{"dark":"darkBlue","light":"lightMuted"},"markdownCodeBlock":{"dark":"darkFg","light":"lightFg"},"syntaxComment":{"dark":"darkMuted","light":"lightMuted"},"syntaxKeyword":{"dark":"darkTeal","light":"lightMagenta"},"syntaxFunction":{"dark":"darkSyntaxOrange","light":"lightOrange"},"syntaxVariable":{"dark":"darkFg","light":"lightFg"},"syntaxString":{"dark":"darkPink","light":"lightPurple"},"syntaxNumber":{"dark":"darkSyntaxYellow","light":"lightPink"},"syntaxType":{"dark":"darkSyntaxOrange","light":"lightBlueDark"},"syntaxOperator":{"dark":"darkFg","light":"lightFg"},"syntaxPunctuation":{"dark":"darkFg","light":"lightFg"}}}|});
    ("dracula", {|{"$schema":"https://opencode.ai/theme.json","defs":{"background":"#282a36","currentLine":"#44475a","selection":"#44475a","foreground":"#f8f8f2","comment":"#6272a4","cyan":"#8be9fd","green":"#50fa7b","orange":"#ffb86c","pink":"#ff79c6","purple":"#bd93f9","red":"#ff5555","yellow":"#f1fa8c"},"theme":{"primary":{"dark":"purple","light":"purple"},"secondary":{"dark":"pink","light":"pink"},"accent":{"dark":"cyan","light":"cyan"},"error":{"dark":"red","light":"red"},"warning":{"dark":"yellow","light":"yellow"},"success":{"dark":"green","light":"green"},"info":{"dark":"orange","light":"orange"},"text":{"dark":"foreground","light":"#282a36"},"textMuted":{"dark":"comment","light":"#6272a4"},"background":{"dark":"#282a36","light":"#f8f8f2"},"backgroundPanel":{"dark":"#21222c","light":"#e8e8e2"},"backgroundElement":{"dark":"currentLine","light":"#d8d8d2"},"border":{"dark":"currentLine","light":"#c8c8c2"},"borderActive":{"dark":"purple","light":"purple"},"borderSubtle":{"dark":"#191a21","light":"#e0e0e0"},"diffAdded":{"dark":"green","light":"green"},"diffRemoved":{"dark":"red","light":"red"},"diffContext":{"dark":"comment","light":"#6272a4"},"diffHunkHeader":{"dark":"comment","light":"#6272a4"},"diffHighlightAdded":{"dark":"green","light":"green"},"diffHighlightRemoved":{"dark":"red","light":"red"},"diffAddedBg":{"dark":"#1a3a1a","light":"#e0ffe0"},"diffRemovedBg":{"dark":"#3a1a1a","light":"#ffe0e0"},"diffContextBg":{"dark":"#21222c","light":"#e8e8e2"},"diffLineNumber":{"dark":"#989aa4","light":"#686865"},"diffAddedLineNumberBg":{"dark":"#1a3a1a","light":"#e0ffe0"},"diffRemovedLineNumberBg":{"dark":"#3a1a1a","light":"#ffe0e0"},"markdownText":{"dark":"foreground","light":"#282a36"},"markdownHeading":{"dark":"purple","light":"purple"},"markdownLink":{"dark":"cyan","light":"cyan"},"markdownLinkText":{"dark":"pink","light":"pink"},"markdownCode":{"dark":"green","light":"green"},"markdownBlockQuote":{"dark":"comment","light":"#6272a4"},"markdownEmph":{"dark":"yellow","light":"yellow"},"markdownStrong":{"dark":"orange","light":"orange"},"markdownHorizontalRule":{"dark":"comment","light":"#6272a4"},"markdownListItem":{"dark":"purple","light":"purple"},"markdownListEnumeration":{"dark":"cyan","light":"cyan"},"markdownImage":{"dark":"cyan","light":"cyan"},"markdownImageText":{"dark":"pink","light":"pink"},"markdownCodeBlock":{"dark":"foreground","light":"#282a36"},"syntaxComment":{"dark":"comment","light":"#6272a4"},"syntaxKeyword":{"dark":"pink","light":"pink"},"syntaxFunction":{"dark":"green","light":"green"},"syntaxVariable":{"dark":"foreground","light":"#282a36"},"syntaxString":{"dark":"yellow","light":"yellow"},"syntaxNumber":{"dark":"purple","light":"purple"},"syntaxType":{"dark":"cyan","light":"cyan"},"syntaxOperator":{"dark":"pink","light":"pink"},"syntaxPunctuation":{"dark":"foreground","light":"#282a36"}}}|});
    ("everforest", {|{"$schema":"https://opencode.ai/theme.json","defs":{"darkStep1":"#2d353b","darkStep2":"#333c43","darkStep3":"#343f44","darkStep4":"#3d484d","darkStep5":"#475258","darkStep6":"#7a8478","darkStep7":"#859289","darkStep8":"#9da9a0","darkStep9":"#a7c080","darkStep10":"#83c092","darkStep11":"#7a8478","darkStep12":"#d3c6aa","darkRed":"#e67e80","darkOrange":"#e69875","darkGreen":"#a7c080","darkCyan":"#83c092","darkYellow":"#dbbc7f","lightStep1":"#fdf6e3","lightStep2":"#efebd4","lightStep3":"#f4f0d9","lightStep4":"#efebd4","lightStep5":"#e6e2cc","lightStep6":"#a6b0a0","lightStep7":"#939f91","lightStep8":"#829181","lightStep9":"#8da101","lightStep10":"#35a77c","lightStep11":"#a6b0a0","lightStep12":"#5c6a72","lightRed":"#f85552","lightOrange":"#f57d26","lightGreen":"#8da101","lightCyan":"#35a77c","lightYellow":"#dfa000"},"theme":{"primary":{"dark":"darkStep9","light":"lightStep9"},"secondary":{"dark":"#7fbbb3","light":"#3a94c5"},"accent":{"dark":"#d699b6","light":"#df69ba"},"error":{"dark":"darkRed","light":"lightRed"},"warning":{"dark":"darkOrange","light":"lightOrange"},"success":{"dark":"darkGreen","light":"lightGreen"},"info":{"dark":"darkCyan","light":"lightCyan"},"text":{"dark":"darkStep12","light":"lightStep12"},"textMuted":{"dark":"darkStep11","light":"lightStep11"},"background":{"dark":"darkStep1","light":"lightStep1"},"backgroundPanel":{"dark":"darkStep2","light":"lightStep2"},"backgroundElement":{"dark":"darkStep3","light":"lightStep3"},"border":{"dark":"darkStep7","light":"lightStep7"},"borderActive":{"dark":"darkStep8","light":"lightStep8"},"borderSubtle":{"dark":"darkStep6","light":"lightStep6"},"diffAdded":{"dark":"#4fd6be","light":"#1e725c"},"diffRemoved":{"dark":"#c53b53","light":"#c53b53"},"diffContext":{"dark":"#828bb8","light":"#7086b5"},"diffHunkHeader":{"dark":"#828bb8","light":"#7086b5"},"diffHighlightAdded":{"dark":"#b8db87","light":"#4db380"},"diffHighlightRemoved":{"dark":"#e26a75","light":"#f52a65"},"diffAddedBg":{"dark":"#20303b","light":"#d5e5d5"},"diffRemovedBg":{"dark":"#37222c","light":"#f7d8db"},"diffContextBg":{"dark":"darkStep2","light":"lightStep2"},"diffLineNumber":{"dark":"#a0a5a7","light":"#5b5951"},"diffAddedLineNumberBg":{"dark":"#1b2b34","light":"#c5d5c5"},"diffRemovedLineNumberBg":{"dark":"#2d1f26","light":"#e7c8cb"},"markdownText":{"dark":"darkStep12","light":"lightStep12"},"markdownHeading":{"dark":"#d699b6","light":"#df69ba"},"markdownLink":{"dark":"darkStep9","light":"lightStep9"},"markdownLinkText":{"dark":"darkCyan","light":"lightCyan"},"markdownCode":{"dark":"darkGreen","light":"lightGreen"},"markdownBlockQuote":{"dark":"darkYellow","light":"lightYellow"},"markdownEmph":{"dark":"darkYellow","light":"lightYellow"},"markdownStrong":{"dark":"darkOrange","light":"lightOrange"},"markdownHorizontalRule":{"dark":"darkStep11","light":"lightStep11"},"markdownListItem":{"dark":"darkStep9","light":"lightStep9"},"markdownListEnumeration":{"dark":"darkCyan","light":"lightCyan"},"markdownImage":{"dark":"darkStep9","light":"lightStep9"},"markdownImageText":{"dark":"darkCyan","light":"lightCyan"},"markdownCodeBlock":{"dark":"darkStep12","light":"lightStep12"},"syntaxComment":{"dark":"darkStep11","light":"lightStep11"},"syntaxKeyword":{"dark":"#d699b6","light":"#df69ba"},"syntaxFunction":{"dark":"darkStep9","light":"lightStep9"},"syntaxVariable":{"dark":"darkRed","light":"lightRed"},"syntaxString":{"dark":"darkGreen","light":"lightGreen"},"syntaxNumber":{"dark":"darkOrange","light":"lightOrange"},"syntaxType":{"dark":"darkYellow","light":"lightYellow"},"syntaxOperator":{"dark":"darkCyan","light":"lightCyan"},"syntaxPunctuation":{"dark":"darkStep12","light":"lightStep12"}}}|});
    ("flexoki", {|{"$schema":"https://opencode.ai/theme.json","defs":{"black":"#100F0F","base950":"#1C1B1A","base900":"#282726","base850":"#343331","base800":"#403E3C","base700":"#575653","base600":"#6F6E69","base500":"#878580","base300":"#B7B5AC","base200":"#CECDC3","base150":"#DAD8CE","base100":"#E6E4D9","base50":"#F2F0E5","paper":"#FFFCF0","red400":"#D14D41","red600":"#AF3029","orange400":"#DA702C","orange600":"#BC5215","yellow400":"#D0A215","yellow600":"#AD8301","green400":"#879A39","green600":"#66800B","cyan400":"#3AA99F","cyan600":"#24837B","blue400":"#4385BE","blue600":"#205EA6","purple400":"#8B7EC8","purple600":"#5E409D","magenta400":"#CE5D97","magenta600":"#A02F6F"},"theme":{"primary":{"dark":"orange400","light":"blue600"},"secondary":{"dark":"blue400","light":"purple600"},"accent":{"dark":"purple400","light":"orange600"},"error":{"dark":"red400","light":"red600"},"warning":{"dark":"orange400","light":"orange600"},"success":{"dark":"green400","light":"green600"},"info":{"dark":"cyan400","light":"cyan600"},"text":{"dark":"base200","light":"black"},"textMuted":{"dark":"base600","light":"base600"},"background":{"dark":"black","light":"paper"},"backgroundPanel":{"dark":"base950","light":"base50"},"backgroundElement":{"dark":"base900","light":"base100"},"border":{"dark":"base700","light":"base300"},"borderActive":{"dark":"base600","light":"base500"},"borderSubtle":{"dark":"base800","light":"base200"},"diffAdded":{"dark":"green400","light":"green600"},"diffRemoved":{"dark":"red400","light":"red600"},"diffContext":{"dark":"base600","light":"base600"},"diffHunkHeader":{"dark":"blue400","light":"blue600"},"diffHighlightAdded":{"dark":"green400","light":"green600"},"diffHighlightRemoved":{"dark":"red400","light":"red600"},"diffAddedBg":{"dark":"#1A2D1A","light":"#D5E5D5"},"diffRemovedBg":{"dark":"#2D1A1A","light":"#F7D8DB"},"diffContextBg":{"dark":"base950","light":"base50"},"diffLineNumber":{"dark":"#888883","light":"#5a5955"},"diffAddedLineNumberBg":{"dark":"#152515","light":"#C5D5C5"},"diffRemovedLineNumberBg":{"dark":"#251515","light":"#E7C8CB"},"markdownText":{"dark":"base200","light":"black"},"markdownHeading":{"dark":"purple400","light":"purple600"},"markdownLink":{"dark":"blue400","light":"blue600"},"markdownLinkText":{"dark":"cyan400","light":"cyan600"},"markdownCode":{"dark":"cyan400","light":"cyan600"},"markdownBlockQuote":{"dark":"yellow400","light":"yellow600"},"markdownEmph":{"dark":"yellow400","light":"yellow600"},"markdownStrong":{"dark":"orange400","light":"orange600"},"markdownHorizontalRule":{"dark":"base600","light":"base600"},"markdownListItem":{"dark":"orange400","light":"orange600"},"markdownListEnumeration":{"dark":"cyan400","light":"cyan600"},"markdownImage":{"dark":"magenta400","light":"magenta600"},"markdownImageText":{"dark":"cyan400","light":"cyan600"},"markdownCodeBlock":{"dark":"base200","light":"black"},"syntaxComment":{"dark":"base600","light":"base600"},"syntaxKeyword":{"dark":"green400","light":"green600"},"syntaxFunction":{"dark":"orange400","light":"orange600"},"syntaxVariable":{"dark":"blue400","light":"blue600"},"syntaxString":{"dark":"cyan400","light":"cyan600"},"syntaxNumber":{"dark":"purple400","light":"purple600"},"syntaxType":{"dark":"yellow400","light":"yellow600"},"syntaxOperator":{"dark":"base300","light":"base600"},"syntaxPunctuation":{"dark":"base300","light":"base600"}}}|});
    ("github", {|{"$schema":"https://opencode.ai/theme.json","defs":{"darkBg":"#0d1117","darkBgAlt":"#010409","darkBgPanel":"#161b22","darkFg":"#c9d1d9","darkFgMuted":"#8b949e","darkBlue":"#58a6ff","darkGreen":"#3fb950","darkRed":"#f85149","darkOrange":"#d29922","darkPurple":"#bc8cff","darkPink":"#ff7b72","darkYellow":"#e3b341","darkCyan":"#39c5cf","lightBg":"#ffffff","lightBgAlt":"#f6f8fa","lightBgPanel":"#f0f3f6","lightFg":"#24292f","lightFgMuted":"#57606a","lightBlue":"#0969da","lightGreen":"#1a7f37","lightRed":"#cf222e","lightOrange":"#bc4c00","lightPurple":"#8250df","lightPink":"#bf3989","lightYellow":"#9a6700","lightCyan":"#1b7c83"},"theme":{"primary":{"dark":"darkBlue","light":"lightBlue"},"secondary":{"dark":"darkPurple","light":"lightPurple"},"accent":{"dark":"darkCyan","light":"lightCyan"},"error":{"dark":"darkRed","light":"lightRed"},"warning":{"dark":"darkYellow","light":"lightYellow"},"success":{"dark":"darkGreen","light":"lightGreen"},"info":{"dark":"darkOrange","light":"lightOrange"},"text":{"dark":"darkFg","light":"lightFg"},"textMuted":{"dark":"darkFgMuted","light":"lightFgMuted"},"background":{"dark":"darkBg","light":"lightBg"},"backgroundPanel":{"dark":"darkBgAlt","light":"lightBgAlt"},"backgroundElement":{"dark":"darkBgPanel","light":"lightBgPanel"},"border":{"dark":"#30363d","light":"#d0d7de"},"borderActive":{"dark":"darkBlue","light":"lightBlue"},"borderSubtle":{"dark":"#21262d","light":"#d8dee4"},"diffAdded":{"dark":"darkGreen","light":"lightGreen"},"diffRemoved":{"dark":"darkRed","light":"lightRed"},"diffContext":{"dark":"darkFgMuted","light":"lightFgMuted"},"diffHunkHeader":{"dark":"darkBlue","light":"lightBlue"},"diffHighlightAdded":{"dark":"#3fb950","light":"#1a7f37"},"diffHighlightRemoved":{"dark":"#f85149","light":"#cf222e"},"diffAddedBg":{"dark":"#033a16","light":"#dafbe1"},"diffRemovedBg":{"dark":"#67060c","light":"#ffebe9"},"diffContextBg":{"dark":"darkBgAlt","light":"lightBgAlt"},"diffLineNumber":{"dark":"#95999e","light":"textMuted"},"diffAddedLineNumberBg":{"dark":"#033a16","light":"#dafbe1"},"diffRemovedLineNumberBg":{"dark":"#67060c","light":"#ffebe9"},"markdownText":{"dark":"darkFg","light":"lightFg"},"markdownHeading":{"dark":"darkBlue","light":"lightBlue"},"markdownLink":{"dark":"darkBlue","light":"lightBlue"},"markdownLinkText":{"dark":"darkCyan","light":"lightCyan"},"markdownCode":{"dark":"darkPink","light":"lightPink"},"markdownBlockQuote":{"dark":"darkFgMuted","light":"lightFgMuted"},"markdownEmph":{"dark":"darkYellow","light":"lightYellow"},"markdownStrong":{"dark":"darkOrange","light":"lightOrange"},"markdownHorizontalRule":{"dark":"#30363d","light":"#d0d7de"},"markdownListItem":{"dark":"darkBlue","light":"lightBlue"},"markdownListEnumeration":{"dark":"darkCyan","light":"lightCyan"},"markdownImage":{"dark":"darkBlue","light":"lightBlue"},"markdownImageText":{"dark":"darkCyan","light":"lightCyan"},"markdownCodeBlock":{"dark":"darkFg","light":"lightFg"},"syntaxComment":{"dark":"darkFgMuted","light":"lightFgMuted"},"syntaxKeyword":{"dark":"darkPink","light":"lightRed"},"syntaxFunction":{"dark":"darkPurple","light":"lightPurple"},"syntaxVariable":{"dark":"darkOrange","light":"lightOrange"},"syntaxString":{"dark":"darkCyan","light":"lightBlue"},"syntaxNumber":{"dark":"darkBlue","light":"lightCyan"},"syntaxType":{"dark":"darkOrange","light":"lightOrange"},"syntaxOperator":{"dark":"darkPink","light":"lightRed"},"syntaxPunctuation":{"dark":"darkFg","light":"lightFg"}}}|});
    ("gruvbox", {|{"$schema":"https://opencode.ai/theme.json","defs":{"darkBg0":"#282828","darkBg1":"#3c3836","darkBg2":"#504945","darkBg3":"#665c54","darkFg0":"#fbf1c7","darkFg1":"#ebdbb2","darkGray":"#928374","darkRed":"#cc241d","darkGreen":"#98971a","darkYellow":"#d79921","darkBlue":"#458588","darkPurple":"#b16286","darkAqua":"#689d6a","darkOrange":"#d65d0e","darkRedBright":"#fb4934","darkGreenBright":"#b8bb26","darkYellowBright":"#fabd2f","darkBlueBright":"#83a598","darkPurpleBright":"#d3869b","darkAquaBright":"#8ec07c","darkOrangeBright":"#fe8019","lightBg0":"#fbf1c7","lightBg1":"#ebdbb2","lightBg2":"#d5c4a1","lightBg3":"#bdae93","lightFg0":"#282828","lightFg1":"#3c3836","lightGray":"#7c6f64","lightRed":"#9d0006","lightGreen":"#79740e","lightYellow":"#b57614","lightBlue":"#076678","lightPurple":"#8f3f71","lightAqua":"#427b58","lightOrange":"#af3a03"},"theme":{"primary":{"dark":"darkBlueBright","light":"lightBlue"},"secondary":{"dark":"darkPurpleBright","light":"lightPurple"},"accent":{"dark":"darkAquaBright","light":"lightAqua"},"error":{"dark":"darkRedBright","light":"lightRed"},"warning":{"dark":"darkOrangeBright","light":"lightOrange"},"success":{"dark":"darkGreenBright","light":"lightGreen"},"info":{"dark":"darkYellowBright","light":"lightYellow"},"text":{"dark":"darkFg1","light":"lightFg1"},"textMuted":{"dark":"darkGray","light":"lightGray"},"background":{"dark":"darkBg0","light":"lightBg0"},"backgroundPanel":{"dark":"darkBg1","light":"lightBg1"},"backgroundElement":{"dark":"darkBg2","light":"lightBg2"},"border":{"dark":"darkBg3","light":"lightBg3"},"borderActive":{"dark":"darkFg1","light":"lightFg1"},"borderSubtle":{"dark":"darkBg2","light":"lightBg2"},"diffAdded":{"dark":"darkGreen","light":"lightGreen"},"diffRemoved":{"dark":"darkRed","light":"lightRed"},"diffContext":{"dark":"darkGray","light":"lightGray"},"diffHunkHeader":{"dark":"darkAqua","light":"lightAqua"},"diffHighlightAdded":{"dark":"darkGreenBright","light":"lightGreen"},"diffHighlightRemoved":{"dark":"darkRedBright","light":"lightRed"},"diffAddedBg":{"dark":"#32302f","light":"#dcd8a4"},"diffRemovedBg":{"dark":"#322929","light":"#e2c7c3"},"diffContextBg":{"dark":"darkBg1","light":"lightBg1"},"diffLineNumber":{"dark":"#a8a29e","light":"#564f43"},"diffAddedLineNumberBg":{"dark":"#2a2827","light":"#cec99e"},"diffRemovedLineNumberBg":{"dark":"#2a2222","light":"#d3bdb9"},"markdownText":{"dark":"darkFg1","light":"lightFg1"},"markdownHeading":{"dark":"darkBlueBright","light":"lightBlue"},"markdownLink":{"dark":"darkAquaBright","light":"lightAqua"},"markdownLinkText":{"dark":"darkGreenBright","light":"lightGreen"},"markdownCode":{"dark":"darkYellowBright","light":"lightYellow"},"markdownBlockQuote":{"dark":"darkGray","light":"lightGray"},"markdownEmph":{"dark":"darkPurpleBright","light":"lightPurple"},"markdownStrong":{"dark":"darkOrangeBright","light":"lightOrange"},"markdownHorizontalRule":{"dark":"darkGray","light":"lightGray"},"markdownListItem":{"dark":"darkBlueBright","light":"lightBlue"},"markdownListEnumeration":{"dark":"darkAquaBright","light":"lightAqua"},"markdownImage":{"dark":"darkAquaBright","light":"lightAqua"},"markdownImageText":{"dark":"darkGreenBright","light":"lightGreen"},"markdownCodeBlock":{"dark":"darkFg1","light":"lightFg1"},"syntaxComment":{"dark":"darkGray","light":"lightGray"},"syntaxKeyword":{"dark":"darkRedBright","light":"lightRed"},"syntaxFunction":{"dark":"darkGreenBright","light":"lightGreen"},"syntaxVariable":{"dark":"darkBlueBright","light":"lightBlue"},"syntaxString":{"dark":"darkYellowBright","light":"lightYellow"},"syntaxNumber":{"dark":"darkPurpleBright","light":"lightPurple"},"syntaxType":{"dark":"darkAquaBright","light":"lightAqua"},"syntaxOperator":{"dark":"darkOrangeBright","light":"lightOrange"},"syntaxPunctuation":{"dark":"darkFg1","light":"lightFg1"}}}|});
    ("kanagawa", {|{"$schema":"https://opencode.ai/theme.json","defs":{"sumiInk0":"#1F1F28","sumiInk1":"#2A2A37","sumiInk2":"#363646","sumiInk3":"#54546D","fujiWhite":"#DCD7BA","oldWhite":"#C8C093","fujiGray":"#727169","oniViolet":"#957FB8","crystalBlue":"#7E9CD8","carpYellow":"#C38D9D","sakuraPink":"#D27E99","waveAqua":"#76946A","roninYellow":"#D7A657","dragonRed":"#E82424","lotusGreen":"#98BB6C","waveBlue":"#2D4F67","lightBg":"#F2E9DE","lightPaper":"#EAE4D7","lightText":"#54433A","lightGray":"#9E9389"},"theme":{"primary":{"dark":"crystalBlue","light":"waveBlue"},"secondary":{"dark":"oniViolet","light":"oniViolet"},"accent":{"dark":"sakuraPink","light":"sakuraPink"},"error":{"dark":"dragonRed","light":"dragonRed"},"warning":{"dark":"roninYellow","light":"roninYellow"},"success":{"dark":"lotusGreen","light":"lotusGreen"},"info":{"dark":"waveAqua","light":"waveAqua"},"text":{"dark":"fujiWhite","light":"lightText"},"textMuted":{"dark":"fujiGray","light":"lightGray"},"background":{"dark":"sumiInk0","light":"lightBg"},"backgroundPanel":{"dark":"sumiInk1","light":"lightPaper"},"backgroundElement":{"dark":"sumiInk2","light":"#E3DCD2"},"border":{"dark":"sumiInk3","light":"#D4CBBF"},"borderActive":{"dark":"carpYellow","light":"carpYellow"},"borderSubtle":{"dark":"sumiInk2","light":"#DCD4C9"},"diffAdded":{"dark":"lotusGreen","light":"lotusGreen"},"diffRemoved":{"dark":"dragonRed","light":"dragonRed"},"diffContext":{"dark":"fujiGray","light":"lightGray"},"diffHunkHeader":{"dark":"waveBlue","light":"waveBlue"},"diffHighlightAdded":{"dark":"#A9D977","light":"#89AF5B"},"diffHighlightRemoved":{"dark":"#F24A4A","light":"#D61F1F"},"diffAddedBg":{"dark":"#252E25","light":"#EAF3E4"},"diffRemovedBg":{"dark":"#362020","light":"#FBE6E6"},"diffContextBg":{"dark":"sumiInk1","light":"lightPaper"},"diffLineNumber":{"dark":"#9090a0","light":"#65615c"},"diffAddedLineNumberBg":{"dark":"#202820","light":"#DDE8D6"},"diffRemovedLineNumberBg":{"dark":"#2D1C1C","light":"#F2DADA"},"markdownText":{"dark":"fujiWhite","light":"lightText"},"markdownHeading":{"dark":"oniViolet","light":"oniViolet"},"markdownLink":{"dark":"crystalBlue","light":"waveBlue"},"markdownLinkText":{"dark":"waveAqua","light":"waveAqua"},"markdownCode":{"dark":"lotusGreen","light":"lotusGreen"},"markdownBlockQuote":{"dark":"fujiGray","light":"lightGray"},"markdownEmph":{"dark":"carpYellow","light":"carpYellow"},"markdownStrong":{"dark":"roninYellow","light":"roninYellow"},"markdownHorizontalRule":{"dark":"fujiGray","light":"lightGray"},"markdownListItem":{"dark":"crystalBlue","light":"waveBlue"},"markdownListEnumeration":{"dark":"waveAqua","light":"waveAqua"},"markdownImage":{"dark":"crystalBlue","light":"waveBlue"},"markdownImageText":{"dark":"waveAqua","light":"waveAqua"},"markdownCodeBlock":{"dark":"fujiWhite","light":"lightText"},"syntaxComment":{"dark":"fujiGray","light":"lightGray"},"syntaxKeyword":{"dark":"oniViolet","light":"oniViolet"},"syntaxFunction":{"dark":"crystalBlue","light":"waveBlue"},"syntaxVariable":{"dark":"fujiWhite","light":"lightText"},"syntaxString":{"dark":"lotusGreen","light":"lotusGreen"},"syntaxNumber":{"dark":"roninYellow","light":"roninYellow"},"syntaxType":{"dark":"carpYellow","light":"carpYellow"},"syntaxOperator":{"dark":"sakuraPink","light":"sakuraPink"},"syntaxPunctuation":{"dark":"fujiWhite","light":"lightText"}}}|});
    ("material", {|{"$schema":"https://opencode.ai/theme.json","defs":{"darkBg":"#263238","darkBgAlt":"#1e272c","darkBgPanel":"#37474f","darkFg":"#eeffff","darkFgMuted":"#546e7a","darkRed":"#f07178","darkPink":"#f78c6c","darkOrange":"#ffcb6b","darkYellow":"#ffcb6b","darkGreen":"#c3e88d","darkCyan":"#89ddff","darkBlue":"#82aaff","darkPurple":"#c792ea","darkViolet":"#bb80b3","lightBg":"#fafafa","lightBgAlt":"#f5f5f5","lightBgPanel":"#e7e7e8","lightFg":"#263238","lightFgMuted":"#90a4ae","lightRed":"#e53935","lightPink":"#ec407a","lightOrange":"#f4511e","lightYellow":"#ffb300","lightGreen":"#91b859","lightCyan":"#39adb5","lightBlue":"#6182b8","lightPurple":"#7c4dff","lightViolet":"#945eb8"},"theme":{"primary":{"dark":"darkBlue","light":"lightBlue"},"secondary":{"dark":"darkPurple","light":"lightPurple"},"accent":{"dark":"darkCyan","light":"lightCyan"},"error":{"dark":"darkRed","light":"lightRed"},"warning":{"dark":"darkYellow","light":"lightYellow"},"success":{"dark":"darkGreen","light":"lightGreen"},"info":{"dark":"darkOrange","light":"lightOrange"},"text":{"dark":"darkFg","light":"lightFg"},"textMuted":{"dark":"darkFgMuted","light":"lightFgMuted"},"background":{"dark":"darkBg","light":"lightBg"},"backgroundPanel":{"dark":"darkBgAlt","light":"lightBgAlt"},"backgroundElement":{"dark":"darkBgPanel","light":"lightBgPanel"},"border":{"dark":"#37474f","light":"#e0e0e0"},"borderActive":{"dark":"darkBlue","light":"lightBlue"},"borderSubtle":{"dark":"#1e272c","light":"#eeeeee"},"diffAdded":{"dark":"darkGreen","light":"lightGreen"},"diffRemoved":{"dark":"darkRed","light":"lightRed"},"diffContext":{"dark":"darkFgMuted","light":"lightFgMuted"},"diffHunkHeader":{"dark":"darkCyan","light":"lightCyan"},"diffHighlightAdded":{"dark":"darkGreen","light":"lightGreen"},"diffHighlightRemoved":{"dark":"darkRed","light":"lightRed"},"diffAddedBg":{"dark":"#2e3c2b","light":"#e8f5e9"},"diffRemovedBg":{"dark":"#3c2b2b","light":"#ffebee"},"diffContextBg":{"dark":"darkBgAlt","light":"lightBgAlt"},"diffLineNumber":{"dark":"#9aa2a6","light":"#6a6e70"},"diffAddedLineNumberBg":{"dark":"#2e3c2b","light":"#e8f5e9"},"diffRemovedLineNumberBg":{"dark":"#3c2b2b","light":"#ffebee"},"markdownText":{"dark":"darkFg","light":"lightFg"},"markdownHeading":{"dark":"darkBlue","light":"lightBlue"},"markdownLink":{"dark":"darkCyan","light":"lightCyan"},"markdownLinkText":{"dark":"darkPurple","light":"lightPurple"},"markdownCode":{"dark":"darkGreen","light":"lightGreen"},"markdownBlockQuote":{"dark":"darkFgMuted","light":"lightFgMuted"},"markdownEmph":{"dark":"darkYellow","light":"lightYellow"},"markdownStrong":{"dark":"darkOrange","light":"lightOrange"},"markdownHorizontalRule":{"dark":"#37474f","light":"#e0e0e0"},"markdownListItem":{"dark":"darkBlue","light":"lightBlue"},"markdownListEnumeration":{"dark":"darkCyan","light":"lightCyan"},"markdownImage":{"dark":"darkCyan","light":"lightCyan"},"markdownImageText":{"dark":"darkPurple","light":"lightPurple"},"markdownCodeBlock":{"dark":"darkFg","light":"lightFg"},"syntaxComment":{"dark":"darkFgMuted","light":"lightFgMuted"},"syntaxKeyword":{"dark":"darkPurple","light":"lightPurple"},"syntaxFunction":{"dark":"darkBlue","light":"lightBlue"},"syntaxVariable":{"dark":"darkFg","light":"lightFg"},"syntaxString":{"dark":"darkGreen","light":"lightGreen"},"syntaxNumber":{"dark":"darkOrange","light":"lightOrange"},"syntaxType":{"dark":"darkYellow","light":"lightYellow"},"syntaxOperator":{"dark":"darkCyan","light":"lightCyan"},"syntaxPunctuation":{"dark":"darkFg","light":"lightFg"}}}|});
    ("matrix", {|{"$schema":"https://opencode.ai/theme.json","defs":{"matrixInk0":"#0a0e0a","matrixInk1":"#0e130d","matrixInk2":"#141c12","matrixInk3":"#1e2a1b","rainGreen":"#2eff6a","rainGreenDim":"#1cc24b","rainGreenHi":"#62ff94","rainCyan":"#00efff","rainTeal":"#24f6d9","rainPurple":"#c770ff","rainOrange":"#ffa83d","alertRed":"#ff4b4b","alertYellow":"#e6ff57","alertBlue":"#30b3ff","rainGray":"#8ca391","lightBg":"#eef3ea","lightPaper":"#e4ebe1","lightInk1":"#dae1d7","lightText":"#203022","lightGray":"#748476"},"theme":{"primary":{"dark":"rainGreen","light":"rainGreenDim"},"secondary":{"dark":"rainCyan","light":"rainTeal"},"accent":{"dark":"rainPurple","light":"rainPurple"},"error":{"dark":"alertRed","light":"alertRed"},"warning":{"dark":"alertYellow","light":"alertYellow"},"success":{"dark":"rainGreenHi","light":"rainGreenDim"},"info":{"dark":"alertBlue","light":"alertBlue"},"text":{"dark":"rainGreenHi","light":"lightText"},"textMuted":{"dark":"rainGray","light":"lightGray"},"background":{"dark":"matrixInk0","light":"lightBg"},"backgroundPanel":{"dark":"matrixInk1","light":"lightPaper"},"backgroundElement":{"dark":"matrixInk2","light":"lightInk1"},"border":{"dark":"matrixInk3","light":"lightGray"},"borderActive":{"dark":"rainGreen","light":"rainGreenDim"},"borderSubtle":{"dark":"matrixInk2","light":"lightInk1"},"diffAdded":{"dark":"rainGreenDim","light":"rainGreenDim"},"diffRemoved":{"dark":"alertRed","light":"alertRed"},"diffContext":{"dark":"rainGray","light":"lightGray"},"diffHunkHeader":{"dark":"alertBlue","light":"alertBlue"},"diffHighlightAdded":{"dark":"#77ffaf","light":"#5dac7e"},"diffHighlightRemoved":{"dark":"#ff7171","light":"#d53a3a"},"diffAddedBg":{"dark":"#132616","light":"#e0efde"},"diffRemovedBg":{"dark":"#261212","light":"#f9e5e5"},"diffContextBg":{"dark":"matrixInk1","light":"lightPaper"},"diffLineNumber":{"dark":"textMuted","light":"#556156"},"diffAddedLineNumberBg":{"dark":"#0f1b11","light":"#d6e7d2"},"diffRemovedLineNumberBg":{"dark":"#1b1414","light":"#f2d2d2"},"markdownText":{"dark":"rainGreenHi","light":"lightText"},"markdownHeading":{"dark":"rainCyan","light":"rainTeal"},"markdownLink":{"dark":"alertBlue","light":"alertBlue"},"markdownLinkText":{"dark":"rainTeal","light":"rainTeal"},"markdownCode":{"dark":"rainGreenDim","light":"rainGreenDim"},"markdownBlockQuote":{"dark":"rainGray","light":"lightGray"},"markdownEmph":{"dark":"rainOrange","light":"rainOrange"},"markdownStrong":{"dark":"alertYellow","light":"alertYellow"},"markdownHorizontalRule":{"dark":"rainGray","light":"lightGray"},"markdownListItem":{"dark":"alertBlue","light":"alertBlue"},"markdownListEnumeration":{"dark":"rainTeal","light":"rainTeal"},"markdownImage":{"dark":"alertBlue","light":"alertBlue"},"markdownImageText":{"dark":"rainTeal","light":"rainTeal"},"markdownCodeBlock":{"dark":"rainGreenHi","light":"lightText"},"syntaxComment":{"dark":"rainGray","light":"lightGray"},"syntaxKeyword":{"dark":"rainPurple","light":"rainPurple"},"syntaxFunction":{"dark":"alertBlue","light":"alertBlue"},"syntaxVariable":{"dark":"rainGreenHi","light":"lightText"},"syntaxString":{"dark":"rainGreenDim","light":"rainGreenDim"},"syntaxNumber":{"dark":"rainOrange","light":"rainOrange"},"syntaxType":{"dark":"alertYellow","light":"alertYellow"},"syntaxOperator":{"dark":"rainTeal","light":"rainTeal"},"syntaxPunctuation":{"dark":"rainGreenHi","light":"lightText"}}}|});
    ("mercury", {|{"$schema":"https://opencode.ai/theme.json","defs":{"purple-800":"#3442a6","purple-700":"#465bd1","purple-600":"#5266eb","purple-400":"#8da4f5","purple-300":"#a7b6f8","red-700":"#b0175f","red-600":"#d03275","red-400":"#fc92b4","green-700":"#036e43","green-600":"#188554","green-400":"#77c599","orange-700":"#a44200","orange-600":"#c45000","orange-400":"#fc9b6f","blue-600":"#007f95","blue-400":"#77becf","neutral-1000":"#10101a","neutral-950":"#171721","neutral-900":"#1e1e2a","neutral-800":"#272735","neutral-700":"#363644","neutral-600":"#535461","neutral-500":"#70707d","neutral-400":"#9d9da8","neutral-300":"#c3c3cc","neutral-200":"#dddde5","neutral-100":"#f4f5f9","neutral-050":"#fbfcfd","neutral-000":"#ffffff","neutral-150":"#ededf3","border-light":"#7073931a","border-light-subtle":"#7073930f","border-dark":"#b4b7c81f","border-dark-subtle":"#b4b7c814","diff-added-light":"#1885541a","diff-removed-light":"#d032751a","diff-added-dark":"#77c59933","diff-removed-dark":"#fc92b433"},"theme":{"primary":{"light":"purple-600","dark":"purple-400"},"secondary":{"light":"purple-700","dark":"purple-300"},"accent":{"light":"purple-400","dark":"purple-400"},"error":{"light":"red-700","dark":"red-400"},"warning":{"light":"orange-700","dark":"orange-400"},"success":{"light":"green-700","dark":"green-400"},"info":{"light":"blue-600","dark":"blue-400"},"text":{"light":"neutral-700","dark":"neutral-200"},"textMuted":{"light":"neutral-500","dark":"neutral-400"},"background":{"light":"neutral-000","dark":"neutral-950"},"backgroundPanel":{"light":"neutral-050","dark":"neutral-1000"},"backgroundElement":{"light":"neutral-100","dark":"neutral-800"},"border":{"light":"border-light","dark":"border-dark"},"borderActive":{"light":"purple-600","dark":"purple-400"},"borderSubtle":{"light":"border-light-subtle","dark":"border-dark-subtle"},"diffAdded":{"light":"green-700","dark":"green-400"},"diffRemoved":{"light":"red-700","dark":"red-400"},"diffContext":{"light":"neutral-500","dark":"neutral-400"},"diffHunkHeader":{"light":"neutral-500","dark":"neutral-400"},"diffHighlightAdded":{"light":"green-700","dark":"green-400"},"diffHighlightRemoved":{"light":"red-700","dark":"red-400"},"diffAddedBg":{"light":"diff-added-light","dark":"diff-added-dark"},"diffRemovedBg":{"light":"diff-removed-light","dark":"diff-removed-dark"},"diffContextBg":{"light":"neutral-050","dark":"neutral-900"},"diffLineNumber":{"light":"neutral-600","dark":"neutral-300"},"diffAddedLineNumberBg":{"light":"diff-added-light","dark":"diff-added-dark"},"diffRemovedLineNumberBg":{"light":"diff-removed-light","dark":"diff-removed-dark"},"markdownText":{"light":"neutral-700","dark":"neutral-200"},"markdownHeading":{"light":"neutral-900","dark":"neutral-000"},"markdownLink":{"light":"purple-700","dark":"purple-400"},"markdownLinkText":{"light":"purple-600","dark":"purple-300"},"markdownCode":{"light":"green-700","dark":"green-400"},"markdownBlockQuote":{"light":"neutral-500","dark":"neutral-400"},"markdownEmph":{"light":"orange-700","dark":"orange-400"},"markdownStrong":{"light":"neutral-900","dark":"neutral-100"},"markdownHorizontalRule":{"light":"border-light","dark":"border-dark"},"markdownListItem":{"light":"neutral-900","dark":"neutral-000"},"markdownListEnumeration":{"light":"purple-600","dark":"purple-400"},"markdownImage":{"light":"purple-700","dark":"purple-400"},"markdownImageText":{"light":"purple-600","dark":"purple-300"},"markdownCodeBlock":{"light":"neutral-700","dark":"neutral-200"},"syntaxComment":{"light":"neutral-500","dark":"neutral-400"},"syntaxKeyword":{"light":"purple-700","dark":"purple-400"},"syntaxFunction":{"light":"purple-600","dark":"purple-400"},"syntaxVariable":{"light":"blue-600","dark":"blue-400"},"syntaxString":{"light":"green-700","dark":"green-400"},"syntaxNumber":{"light":"orange-700","dark":"orange-400"},"syntaxType":{"light":"blue-600","dark":"blue-400"},"syntaxOperator":{"light":"purple-700","dark":"purple-400"},"syntaxPunctuation":{"light":"neutral-700","dark":"neutral-200"}}}|});
    ("monokai", {|{"$schema":"https://opencode.ai/theme.json","defs":{"background":"#272822","backgroundAlt":"#1e1f1c","backgroundPanel":"#3e3d32","foreground":"#f8f8f2","comment":"#75715e","red":"#f92672","orange":"#fd971f","lightOrange":"#e69f66","yellow":"#e6db74","green":"#a6e22e","cyan":"#66d9ef","blue":"#66d9ef","purple":"#ae81ff","pink":"#f92672"},"theme":{"primary":{"dark":"cyan","light":"blue"},"secondary":{"dark":"purple","light":"purple"},"accent":{"dark":"green","light":"green"},"error":{"dark":"red","light":"red"},"warning":{"dark":"yellow","light":"orange"},"success":{"dark":"green","light":"green"},"info":{"dark":"orange","light":"orange"},"text":{"dark":"foreground","light":"#272822"},"textMuted":{"dark":"comment","light":"#75715e"},"background":{"dark":"#272822","light":"#fafafa"},"backgroundPanel":{"dark":"#1e1f1c","light":"#f0f0f0"},"backgroundElement":{"dark":"#3e3d32","light":"#e0e0e0"},"border":{"dark":"#3e3d32","light":"#d0d0d0"},"borderActive":{"dark":"cyan","light":"blue"},"borderSubtle":{"dark":"#1e1f1c","light":"#e8e8e8"},"diffAdded":{"dark":"green","light":"green"},"diffRemoved":{"dark":"red","light":"red"},"diffContext":{"dark":"comment","light":"#75715e"},"diffHunkHeader":{"dark":"comment","light":"#75715e"},"diffHighlightAdded":{"dark":"green","light":"green"},"diffHighlightRemoved":{"dark":"red","light":"red"},"diffAddedBg":{"dark":"#1a3a1a","light":"#e0ffe0"},"diffRemovedBg":{"dark":"#3a1a1a","light":"#ffe0e0"},"diffContextBg":{"dark":"#1e1f1c","light":"#f0f0f0"},"diffLineNumber":{"dark":"#9b9b95","light":"#686868"},"diffAddedLineNumberBg":{"dark":"#1a3a1a","light":"#e0ffe0"},"diffRemovedLineNumberBg":{"dark":"#3a1a1a","light":"#ffe0e0"},"markdownText":{"dark":"foreground","light":"#272822"},"markdownHeading":{"dark":"pink","light":"pink"},"markdownLink":{"dark":"cyan","light":"blue"},"markdownLinkText":{"dark":"purple","light":"purple"},"markdownCode":{"dark":"green","light":"green"},"markdownBlockQuote":{"dark":"comment","light":"#75715e"},"markdownEmph":{"dark":"yellow","light":"orange"},"markdownStrong":{"dark":"orange","light":"orange"},"markdownHorizontalRule":{"dark":"comment","light":"#75715e"},"markdownListItem":{"dark":"cyan","light":"blue"},"markdownListEnumeration":{"dark":"purple","light":"purple"},"markdownImage":{"dark":"cyan","light":"blue"},"markdownImageText":{"dark":"purple","light":"purple"},"markdownCodeBlock":{"dark":"foreground","light":"#272822"},"syntaxComment":{"dark":"comment","light":"#75715e"},"syntaxKeyword":{"dark":"pink","light":"pink"},"syntaxFunction":{"dark":"green","light":"green"},"syntaxVariable":{"dark":"foreground","light":"#272822"},"syntaxString":{"dark":"yellow","light":"orange"},"syntaxNumber":{"dark":"purple","light":"purple"},"syntaxType":{"dark":"cyan","light":"blue"},"syntaxOperator":{"dark":"pink","light":"pink"},"syntaxPunctuation":{"dark":"foreground","light":"#272822"}}}|});
    ("nightowl", {|{"$schema":"https://opencode.ai/theme.json","defs":{"nightOwlBg":"#011627","nightOwlFg":"#d6deeb","nightOwlBlue":"#82AAFF","nightOwlCyan":"#7fdbca","nightOwlGreen":"#c5e478","nightOwlYellow":"#ecc48d","nightOwlOrange":"#F78C6C","nightOwlRed":"#EF5350","nightOwlPink":"#ff5874","nightOwlPurple":"#c792ea","nightOwlMuted":"#5f7e97","nightOwlGray":"#637777","nightOwlLightGray":"#89a4bb","nightOwlPanel":"#0b253a"},"theme":{"primary":{"dark":"nightOwlBlue","light":"nightOwlBlue"},"secondary":{"dark":"nightOwlCyan","light":"nightOwlCyan"},"accent":{"dark":"nightOwlPurple","light":"nightOwlPurple"},"error":{"dark":"nightOwlRed","light":"nightOwlRed"},"warning":{"dark":"nightOwlYellow","light":"nightOwlYellow"},"success":{"dark":"nightOwlGreen","light":"nightOwlGreen"},"info":{"dark":"nightOwlBlue","light":"nightOwlBlue"},"text":{"dark":"nightOwlFg","light":"nightOwlFg"},"textMuted":{"dark":"nightOwlMuted","light":"nightOwlMuted"},"background":{"dark":"nightOwlBg","light":"nightOwlBg"},"backgroundPanel":{"dark":"nightOwlPanel","light":"nightOwlPanel"},"backgroundElement":{"dark":"nightOwlPanel","light":"nightOwlPanel"},"border":{"dark":"nightOwlMuted","light":"nightOwlMuted"},"borderActive":{"dark":"nightOwlBlue","light":"nightOwlBlue"},"borderSubtle":{"dark":"nightOwlMuted","light":"nightOwlMuted"},"diffAdded":{"dark":"nightOwlGreen","light":"nightOwlGreen"},"diffRemoved":{"dark":"nightOwlRed","light":"nightOwlRed"},"diffContext":{"dark":"nightOwlMuted","light":"nightOwlMuted"},"diffHunkHeader":{"dark":"nightOwlMuted","light":"nightOwlMuted"},"diffHighlightAdded":{"dark":"nightOwlGreen","light":"nightOwlGreen"},"diffHighlightRemoved":{"dark":"nightOwlRed","light":"nightOwlRed"},"diffAddedBg":{"dark":"#0a2e1a","light":"#0a2e1a"},"diffRemovedBg":{"dark":"#2d1b1b","light":"#2d1b1b"},"diffContextBg":{"dark":"nightOwlPanel","light":"nightOwlPanel"},"diffLineNumber":{"dark":"#7791a6","light":"#7791a6"},"diffAddedLineNumberBg":{"dark":"#0a2e1a","light":"#0a2e1a"},"diffRemovedLineNumberBg":{"dark":"#2d1b1b","light":"#2d1b1b"},"markdownText":{"dark":"nightOwlFg","light":"nightOwlFg"},"markdownHeading":{"dark":"nightOwlBlue","light":"nightOwlBlue"},"markdownLink":{"dark":"nightOwlCyan","light":"nightOwlCyan"},"markdownLinkText":{"dark":"nightOwlBlue","light":"nightOwlBlue"},"markdownCode":{"dark":"nightOwlGreen","light":"nightOwlGreen"},"markdownBlockQuote":{"dark":"nightOwlMuted","light":"nightOwlMuted"},"markdownEmph":{"dark":"nightOwlPurple","light":"nightOwlPurple"},"markdownStrong":{"dark":"nightOwlYellow","light":"nightOwlYellow"},"markdownHorizontalRule":{"dark":"nightOwlMuted","light":"nightOwlMuted"},"markdownListItem":{"dark":"nightOwlBlue","light":"nightOwlBlue"},"markdownListEnumeration":{"dark":"nightOwlCyan","light":"nightOwlCyan"},"markdownImage":{"dark":"nightOwlCyan","light":"nightOwlCyan"},"markdownImageText":{"dark":"nightOwlBlue","light":"nightOwlBlue"},"markdownCodeBlock":{"dark":"nightOwlFg","light":"nightOwlFg"},"syntaxComment":{"dark":"nightOwlGray","light":"nightOwlGray"},"syntaxKeyword":{"dark":"nightOwlPurple","light":"nightOwlPurple"},"syntaxFunction":{"dark":"nightOwlBlue","light":"nightOwlBlue"},"syntaxVariable":{"dark":"nightOwlFg","light":"nightOwlFg"},"syntaxString":{"dark":"nightOwlYellow","light":"nightOwlYellow"},"syntaxNumber":{"dark":"nightOwlOrange","light":"nightOwlOrange"},"syntaxType":{"dark":"nightOwlGreen","light":"nightOwlGreen"},"syntaxOperator":{"dark":"nightOwlCyan","light":"nightOwlCyan"},"syntaxPunctuation":{"dark":"nightOwlFg","light":"nightOwlFg"}}}|});
    ("nord", {|{"$schema":"https://opencode.ai/theme.json","defs":{"nord0":"#2E3440","nord1":"#3B4252","nord2":"#434C5E","nord3":"#4C566A","nord4":"#D8DEE9","nord5":"#E5E9F0","nord6":"#ECEFF4","nord7":"#8FBCBB","nord8":"#88C0D0","nord9":"#81A1C1","nord10":"#5E81AC","nord11":"#BF616A","nord12":"#D08770","nord13":"#EBCB8B","nord14":"#A3BE8C","nord15":"#B48EAD"},"theme":{"primary":{"dark":"nord8","light":"nord10"},"secondary":{"dark":"nord9","light":"nord9"},"accent":{"dark":"nord7","light":"nord7"},"error":{"dark":"nord11","light":"nord11"},"warning":{"dark":"nord12","light":"nord12"},"success":{"dark":"nord14","light":"nord14"},"info":{"dark":"nord8","light":"nord10"},"text":{"dark":"nord6","light":"nord0"},"textMuted":{"dark":"#8B95A7","light":"nord1"},"background":{"dark":"nord0","light":"nord6"},"backgroundPanel":{"dark":"nord1","light":"nord5"},"backgroundElement":{"dark":"nord2","light":"nord4"},"border":{"dark":"nord2","light":"nord3"},"borderActive":{"dark":"nord3","light":"nord2"},"borderSubtle":{"dark":"nord2","light":"nord3"},"diffAdded":{"dark":"nord14","light":"nord14"},"diffRemoved":{"dark":"nord11","light":"nord11"},"diffContext":{"dark":"#8B95A7","light":"nord3"},"diffHunkHeader":{"dark":"#8B95A7","light":"nord3"},"diffHighlightAdded":{"dark":"nord14","light":"nord14"},"diffHighlightRemoved":{"dark":"nord11","light":"nord11"},"diffAddedBg":{"dark":"#3B4252","light":"#E5E9F0"},"diffRemovedBg":{"dark":"#3B4252","light":"#E5E9F0"},"diffContextBg":{"dark":"nord1","light":"nord5"},"diffLineNumber":{"dark":"#a9aeb6","light":"textMuted"},"diffAddedLineNumberBg":{"dark":"#3B4252","light":"#E5E9F0"},"diffRemovedLineNumberBg":{"dark":"#3B4252","light":"#E5E9F0"},"markdownText":{"dark":"nord4","light":"nord0"},"markdownHeading":{"dark":"nord8","light":"nord10"},"markdownLink":{"dark":"nord9","light":"nord9"},"markdownLinkText":{"dark":"nord7","light":"nord7"},"markdownCode":{"dark":"nord14","light":"nord14"},"markdownBlockQuote":{"dark":"#8B95A7","light":"nord3"},"markdownEmph":{"dark":"nord12","light":"nord12"},"markdownStrong":{"dark":"nord13","light":"nord13"},"markdownHorizontalRule":{"dark":"#8B95A7","light":"nord3"},"markdownListItem":{"dark":"nord8","light":"nord10"},"markdownListEnumeration":{"dark":"nord7","light":"nord7"},"markdownImage":{"dark":"nord9","light":"nord9"},"markdownImageText":{"dark":"nord7","light":"nord7"},"markdownCodeBlock":{"dark":"nord4","light":"nord0"},"syntaxComment":{"dark":"#8B95A7","light":"nord3"},"syntaxKeyword":{"dark":"nord9","light":"nord9"},"syntaxFunction":{"dark":"nord8","light":"nord8"},"syntaxVariable":{"dark":"nord7","light":"nord7"},"syntaxString":{"dark":"nord14","light":"nord14"},"syntaxNumber":{"dark":"nord15","light":"nord15"},"syntaxType":{"dark":"nord7","light":"nord7"},"syntaxOperator":{"dark":"nord9","light":"nord9"},"syntaxPunctuation":{"dark":"nord4","light":"nord0"}}}|});
    ("one-dark", {|{"$schema":"https://opencode.ai/theme.json","defs":{"darkBg":"#282c34","darkBgAlt":"#21252b","darkBgPanel":"#353b45","darkFg":"#abb2bf","darkFgMuted":"#5c6370","darkPurple":"#c678dd","darkBlue":"#61afef","darkRed":"#e06c75","darkGreen":"#98c379","darkYellow":"#e5c07b","darkOrange":"#d19a66","darkCyan":"#56b6c2","lightBg":"#fafafa","lightBgAlt":"#f0f0f1","lightBgPanel":"#eaeaeb","lightFg":"#383a42","lightFgMuted":"#a0a1a7","lightPurple":"#a626a4","lightBlue":"#4078f2","lightRed":"#e45649","lightGreen":"#50a14f","lightYellow":"#c18401","lightOrange":"#986801","lightCyan":"#0184bc"},"theme":{"primary":{"dark":"darkBlue","light":"lightBlue"},"secondary":{"dark":"darkPurple","light":"lightPurple"},"accent":{"dark":"darkCyan","light":"lightCyan"},"error":{"dark":"darkRed","light":"lightRed"},"warning":{"dark":"darkYellow","light":"lightYellow"},"success":{"dark":"darkGreen","light":"lightGreen"},"info":{"dark":"darkOrange","light":"lightOrange"},"text":{"dark":"darkFg","light":"lightFg"},"textMuted":{"dark":"darkFgMuted","light":"lightFgMuted"},"background":{"dark":"darkBg","light":"lightBg"},"backgroundPanel":{"dark":"darkBgAlt","light":"lightBgAlt"},"backgroundElement":{"dark":"darkBgPanel","light":"lightBgPanel"},"border":{"dark":"#393f4a","light":"#d1d1d2"},"borderActive":{"dark":"darkBlue","light":"lightBlue"},"borderSubtle":{"dark":"#2c313a","light":"#e0e0e1"},"diffAdded":{"dark":"darkGreen","light":"lightGreen"},"diffRemoved":{"dark":"darkRed","light":"lightRed"},"diffContext":{"dark":"darkFgMuted","light":"lightFgMuted"},"diffHunkHeader":{"dark":"darkCyan","light":"lightCyan"},"diffHighlightAdded":{"dark":"#aad482","light":"#489447"},"diffHighlightRemoved":{"dark":"#e8828b","light":"#d65145"},"diffAddedBg":{"dark":"#2c382b","light":"#eafbe9"},"diffRemovedBg":{"dark":"#3a2d2f","light":"#fce9e8"},"diffContextBg":{"dark":"darkBgAlt","light":"lightBgAlt"},"diffLineNumber":{"dark":"#9398a2","light":"#666666"},"diffAddedLineNumberBg":{"dark":"#283427","light":"#e1f3df"},"diffRemovedLineNumberBg":{"dark":"#36292b","light":"#f5e2e1"},"markdownText":{"dark":"darkFg","light":"lightFg"},"markdownHeading":{"dark":"darkPurple","light":"lightPurple"},"markdownLink":{"dark":"darkBlue","light":"lightBlue"},"markdownLinkText":{"dark":"darkCyan","light":"lightCyan"},"markdownCode":{"dark":"darkGreen","light":"lightGreen"},"markdownBlockQuote":{"dark":"darkFgMuted","light":"lightFgMuted"},"markdownEmph":{"dark":"darkYellow","light":"lightYellow"},"markdownStrong":{"dark":"darkOrange","light":"lightOrange"},"markdownHorizontalRule":{"dark":"darkFgMuted","light":"lightFgMuted"},"markdownListItem":{"dark":"darkBlue","light":"lightBlue"},"markdownListEnumeration":{"dark":"darkCyan","light":"lightCyan"},"markdownImage":{"dark":"darkBlue","light":"lightBlue"},"markdownImageText":{"dark":"darkCyan","light":"lightCyan"},"markdownCodeBlock":{"dark":"darkFg","light":"lightFg"},"syntaxComment":{"dark":"darkFgMuted","light":"lightFgMuted"},"syntaxKeyword":{"dark":"darkPurple","light":"lightPurple"},"syntaxFunction":{"dark":"darkBlue","light":"lightBlue"},"syntaxVariable":{"dark":"darkRed","light":"lightRed"},"syntaxString":{"dark":"darkGreen","light":"lightGreen"},"syntaxNumber":{"dark":"darkOrange","light":"lightOrange"},"syntaxType":{"dark":"darkYellow","light":"lightYellow"},"syntaxOperator":{"dark":"darkCyan","light":"lightCyan"},"syntaxPunctuation":{"dark":"darkFg","light":"lightFg"}}}|});
    ("osaka-jade", {|{"$schema":"https://opencode.ai/theme.json","defs":{"darkBg0":"#111c18","darkBg1":"#1a2520","darkBg2":"#23372B","darkBg3":"#3d4a44","darkFg0":"#C1C497","darkFg1":"#9aa88a","darkGray":"#53685B","darkRed":"#FF5345","darkGreen":"#549e6a","darkYellow":"#459451","darkBlue":"#509475","darkMagenta":"#D2689C","darkCyan":"#2DD5B7","darkWhite":"#F6F5DD","darkRedBright":"#db9f9c","darkGreenBright":"#63b07a","darkYellowBright":"#E5C736","darkBlueBright":"#ACD4CF","darkMagentaBright":"#75bbb3","darkCyanBright":"#8CD3CB","lightBg0":"#F6F5DD","lightBg1":"#E8E7CC","lightBg2":"#D5D4B8","lightBg3":"#A8A78C","lightFg0":"#111c18","lightFg1":"#1a2520","lightGray":"#53685B","lightRed":"#c7392d","lightGreen":"#3d7a52","lightYellow":"#b5a020","lightBlue":"#3d7560","lightMagenta":"#a8527a","lightCyan":"#1faa90"},"theme":{"primary":{"dark":"darkCyan","light":"lightCyan"},"secondary":{"dark":"darkMagenta","light":"lightMagenta"},"accent":{"dark":"darkGreen","light":"lightGreen"},"error":{"dark":"darkRed","light":"lightRed"},"warning":{"dark":"darkYellowBright","light":"lightYellow"},"success":{"dark":"darkGreen","light":"lightGreen"},"info":{"dark":"darkCyan","light":"lightCyan"},"text":{"dark":"darkFg0","light":"lightFg0"},"textMuted":{"dark":"darkGray","light":"lightGray"},"background":{"dark":"darkBg0","light":"lightBg0"},"backgroundPanel":{"dark":"darkBg1","light":"lightBg1"},"backgroundElement":{"dark":"darkBg2","light":"lightBg2"},"border":{"dark":"darkBg3","light":"lightBg3"},"borderActive":{"dark":"darkCyan","light":"lightCyan"},"borderSubtle":{"dark":"darkBg2","light":"lightBg2"},"diffAdded":{"dark":"darkGreen","light":"lightGreen"},"diffRemoved":{"dark":"darkRed","light":"lightRed"},"diffContext":{"dark":"darkGray","light":"lightGray"},"diffHunkHeader":{"dark":"darkCyan","light":"lightCyan"},"diffHighlightAdded":{"dark":"darkGreenBright","light":"lightGreen"},"diffHighlightRemoved":{"dark":"darkRedBright","light":"lightRed"},"diffAddedBg":{"dark":"#15241c","light":"#e0eee5"},"diffRemovedBg":{"dark":"#241515","light":"#eee0e0"},"diffContextBg":{"dark":"darkBg1","light":"lightBg1"},"diffLineNumber":{"dark":"#828b87","light":"#5f5e4f"},"diffAddedLineNumberBg":{"dark":"#121f18","light":"#d5e5da"},"diffRemovedLineNumberBg":{"dark":"#1f1212","light":"#e5d5d5"},"markdownText":{"dark":"darkFg0","light":"lightFg0"},"markdownHeading":{"dark":"darkCyan","light":"lightCyan"},"markdownLink":{"dark":"darkCyanBright","light":"lightCyan"},"markdownLinkText":{"dark":"darkGreen","light":"lightGreen"},"markdownCode":{"dark":"darkGreenBright","light":"lightGreen"},"markdownBlockQuote":{"dark":"darkGray","light":"lightGray"},"markdownEmph":{"dark":"darkMagenta","light":"lightMagenta"},"markdownStrong":{"dark":"darkFg0","light":"lightFg0"},"markdownHorizontalRule":{"dark":"darkGray","light":"lightGray"},"markdownListItem":{"dark":"darkCyan","light":"lightCyan"},"markdownListEnumeration":{"dark":"darkCyanBright","light":"lightCyan"},"markdownImage":{"dark":"darkCyanBright","light":"lightCyan"},"markdownImageText":{"dark":"darkGreen","light":"lightGreen"},"markdownCodeBlock":{"dark":"darkFg0","light":"lightFg0"},"syntaxComment":{"dark":"darkGray","light":"lightGray"},"syntaxKeyword":{"dark":"darkCyan","light":"lightCyan"},"syntaxFunction":{"dark":"darkBlue","light":"lightBlue"},"syntaxVariable":{"dark":"darkFg0","light":"lightFg0"},"syntaxString":{"dark":"darkGreenBright","light":"lightGreen"},"syntaxNumber":{"dark":"darkMagenta","light":"lightMagenta"},"syntaxType":{"dark":"darkGreen","light":"lightGreen"},"syntaxOperator":{"dark":"darkYellow","light":"lightYellow"},"syntaxPunctuation":{"dark":"darkFg0","light":"lightFg0"}}}|});
    ("orng", {|{"$schema":"https://opencode.ai/theme.json","defs":{"darkStep1":"#0a0a0a","darkStep2":"#141414","darkStep3":"#1e1e1e","darkStep4":"#282828","darkStep5":"#323232","darkStep6":"#3c3c3c","darkStep7":"#484848","darkStep8":"#606060","darkStep9":"#EC5B2B","darkStep10":"#EE7948","darkStep11":"#808080","darkStep12":"#eeeeee","darkSecondary":"#EE7948","darkAccent":"#FFF7F1","darkRed":"#e06c75","darkOrange":"#EC5B2B","darkBlue":"#6ba1e6","darkCyan":"#56b6c2","darkYellow":"#e5c07b","lightStep1":"#ffffff","lightStep2":"#FFF7F1","lightStep3":"#f5f0eb","lightStep4":"#ebebeb","lightStep5":"#e1e1e1","lightStep6":"#d4d4d4","lightStep7":"#b8b8b8","lightStep8":"#a0a0a0","lightStep9":"#EC5B2B","lightStep10":"#c94d24","lightStep11":"#8a8a8a","lightStep12":"#1a1a1a","lightSecondary":"#EE7948","lightAccent":"#c94d24","lightRed":"#d1383d","lightOrange":"#EC5B2B","lightBlue":"#0062d1","lightCyan":"#318795","lightYellow":"#b0851f"},"theme":{"primary":{"dark":"darkStep9","light":"lightStep9"},"secondary":{"dark":"darkSecondary","light":"lightSecondary"},"accent":{"dark":"darkAccent","light":"lightAccent"},"error":{"dark":"darkRed","light":"lightRed"},"warning":{"dark":"darkOrange","light":"lightOrange"},"success":{"dark":"darkBlue","light":"lightBlue"},"info":{"dark":"darkCyan","light":"lightCyan"},"text":{"dark":"darkStep12","light":"lightStep12"},"textMuted":{"dark":"darkStep11","light":"lightStep11"},"selectedListItemText":{"dark":"#0a0a0a","light":"#ffffff"},"background":{"dark":"darkStep1","light":"lightStep1"},"backgroundPanel":{"dark":"darkStep2","light":"lightStep2"},"backgroundElement":{"dark":"darkStep3","light":"lightStep3"},"border":{"dark":"#EC5B2B","light":"#EC5B2B"},"borderActive":{"dark":"#EE7948","light":"#c94d24"},"borderSubtle":{"dark":"darkStep6","light":"lightStep6"},"diffAdded":{"dark":"#6ba1e6","light":"#0062d1"},"diffRemoved":{"dark":"#c53b53","light":"#c53b53"},"diffContext":{"dark":"#828bb8","light":"#7086b5"},"diffHunkHeader":{"dark":"#828bb8","light":"#7086b5"},"diffHighlightAdded":{"dark":"#6ba1e6","light":"#0062d1"},"diffHighlightRemoved":{"dark":"#e26a75","light":"#f52a65"},"diffAddedBg":{"dark":"#1a2a3d","light":"#e0edfa"},"diffRemovedBg":{"dark":"#37222c","light":"#f7d8db"},"diffContextBg":{"dark":"darkStep2","light":"lightStep2"},"diffLineNumber":{"dark":"diffContext","light":"#595755"},"diffAddedLineNumberBg":{"dark":"#162535","light":"#d0e5f5"},"diffRemovedLineNumberBg":{"dark":"#2d1f26","light":"#e7c8cb"},"markdownText":{"dark":"darkStep12","light":"lightStep12"},"markdownHeading":{"dark":"#EC5B2B","light":"#EC5B2B"},"markdownLink":{"dark":"darkStep9","light":"lightStep9"},"markdownLinkText":{"dark":"darkCyan","light":"lightCyan"},"markdownCode":{"dark":"darkBlue","light":"lightBlue"},"markdownBlockQuote":{"dark":"#FFF7F1","light":"lightYellow"},"markdownEmph":{"dark":"darkYellow","light":"lightYellow"},"markdownStrong":{"dark":"#EE7948","light":"#EC5B2B"},"markdownHorizontalRule":{"dark":"darkStep11","light":"lightStep11"},"markdownListItem":{"dark":"darkStep9","light":"lightStep9"},"markdownListEnumeration":{"dark":"darkCyan","light":"lightCyan"},"markdownImage":{"dark":"darkStep9","light":"lightStep9"},"markdownImageText":{"dark":"darkCyan","light":"lightCyan"},"markdownCodeBlock":{"dark":"darkStep12","light":"lightStep12"},"syntaxComment":{"dark":"darkStep11","light":"lightStep11"},"syntaxKeyword":{"dark":"#EC5B2B","light":"#EC5B2B"},"syntaxFunction":{"dark":"#EE7948","light":"#c94d24"},"syntaxVariable":{"dark":"darkRed","light":"lightRed"},"syntaxString":{"dark":"darkBlue","light":"lightBlue"},"syntaxNumber":{"dark":"#FFF7F1","light":"#EC5B2B"},"syntaxType":{"dark":"darkYellow","light":"lightYellow"},"syntaxOperator":{"dark":"darkCyan","light":"lightCyan"},"syntaxPunctuation":{"dark":"darkStep12","light":"lightStep12"}}}|});
    ("lucent-orng", {|{"$schema":"https://opencode.ai/theme.json","defs":{"darkStep6":"#3c3c3c","darkStep11":"#808080","darkStep12":"#eeeeee","darkSecondary":"#EE7948","darkAccent":"#FFF7F1","darkRed":"#e06c75","darkOrange":"#EC5B2B","darkBlue":"#6ba1e6","darkCyan":"#56b6c2","darkYellow":"#e5c07b","darkPanelBg":"#2a1a1599","lightStep6":"#d4d4d4","lightStep11":"#8a8a8a","lightStep12":"#1a1a1a","lightSecondary":"#EE7948","lightAccent":"#c94d24","lightRed":"#d1383d","lightOrange":"#EC5B2B","lightBlue":"#0062d1","lightCyan":"#318795","lightYellow":"#b0851f","lightPanelBg":"#fff5f099"},"theme":{"primary":{"dark":"darkOrange","light":"lightOrange"},"secondary":{"dark":"darkSecondary","light":"lightSecondary"},"accent":{"dark":"darkAccent","light":"lightAccent"},"error":{"dark":"darkRed","light":"lightRed"},"warning":{"dark":"darkOrange","light":"lightOrange"},"success":{"dark":"darkBlue","light":"lightBlue"},"info":{"dark":"darkCyan","light":"lightCyan"},"text":{"dark":"darkStep12","light":"lightStep12"},"textMuted":{"dark":"darkStep11","light":"lightStep11"},"selectedListItemText":{"dark":"#0a0a0a","light":"#ffffff"},"background":{"dark":"transparent","light":"transparent"},"backgroundPanel":{"dark":"transparent","light":"transparent"},"backgroundElement":{"dark":"transparent","light":"transparent"},"backgroundMenu":{"dark":"darkPanelBg","light":"lightPanelBg"},"border":{"dark":"darkOrange","light":"lightOrange"},"borderActive":{"dark":"darkSecondary","light":"lightAccent"},"borderSubtle":{"dark":"darkStep6","light":"lightStep6"},"diffAdded":{"dark":"darkBlue","light":"lightBlue"},"diffRemoved":{"dark":"#c53b53","light":"#c53b53"},"diffContext":{"dark":"#828bb8","light":"#7086b5"},"diffHunkHeader":{"dark":"#828bb8","light":"#7086b5"},"diffHighlightAdded":{"dark":"darkBlue","light":"lightBlue"},"diffHighlightRemoved":{"dark":"#e26a75","light":"#f52a65"},"diffAddedBg":{"dark":"transparent","light":"transparent"},"diffRemovedBg":{"dark":"transparent","light":"transparent"},"diffContextBg":{"dark":"transparent","light":"transparent"},"diffLineNumber":"textMuted","diffAddedLineNumberBg":{"dark":"transparent","light":"transparent"},"diffRemovedLineNumberBg":{"dark":"transparent","light":"transparent"},"markdownText":{"dark":"darkStep12","light":"lightStep12"},"markdownHeading":{"dark":"darkOrange","light":"lightOrange"},"markdownLink":{"dark":"darkOrange","light":"lightOrange"},"markdownLinkText":{"dark":"darkCyan","light":"lightCyan"},"markdownCode":{"dark":"darkBlue","light":"lightBlue"},"markdownBlockQuote":{"dark":"darkAccent","light":"lightYellow"},"markdownEmph":{"dark":"darkYellow","light":"lightYellow"},"markdownStrong":{"dark":"darkSecondary","light":"lightOrange"},"markdownHorizontalRule":{"dark":"darkStep11","light":"lightStep11"},"markdownListItem":{"dark":"darkOrange","light":"lightOrange"},"markdownListEnumeration":{"dark":"darkCyan","light":"lightCyan"},"markdownImage":{"dark":"darkOrange","light":"lightOrange"},"markdownImageText":{"dark":"darkCyan","light":"lightCyan"},"markdownCodeBlock":{"dark":"darkStep12","light":"lightStep12"},"syntaxComment":{"dark":"darkStep11","light":"lightStep11"},"syntaxKeyword":{"dark":"darkOrange","light":"lightOrange"},"syntaxFunction":{"dark":"darkSecondary","light":"lightAccent"},"syntaxVariable":{"dark":"darkRed","light":"lightRed"},"syntaxString":{"dark":"darkBlue","light":"lightBlue"},"syntaxNumber":{"dark":"darkAccent","light":"lightOrange"},"syntaxType":{"dark":"darkYellow","light":"lightYellow"},"syntaxOperator":{"dark":"darkCyan","light":"lightCyan"},"syntaxPunctuation":{"dark":"darkStep12","light":"lightStep12"}}}|});
    ("palenight", {|{"$schema":"https://opencode.ai/theme.json","defs":{"background":"#292d3e","backgroundAlt":"#1e2132","backgroundPanel":"#32364a","foreground":"#a6accd","foregroundBright":"#bfc7d5","comment":"#676e95","red":"#f07178","orange":"#f78c6c","yellow":"#ffcb6b","green":"#c3e88d","cyan":"#89ddff","blue":"#82aaff","purple":"#c792ea","magenta":"#ff5370","pink":"#f07178"},"theme":{"primary":{"dark":"blue","light":"#4976eb"},"secondary":{"dark":"purple","light":"#a854f2"},"accent":{"dark":"cyan","light":"#00acc1"},"error":{"dark":"red","light":"#e53935"},"warning":{"dark":"yellow","light":"#ffb300"},"success":{"dark":"green","light":"#91b859"},"info":{"dark":"orange","light":"#f4511e"},"text":{"dark":"foreground","light":"#292d3e"},"textMuted":{"dark":"comment","light":"#8796b0"},"background":{"dark":"#292d3e","light":"#fafafa"},"backgroundPanel":{"dark":"#1e2132","light":"#f5f5f5"},"backgroundElement":{"dark":"#32364a","light":"#e7e7e8"},"border":{"dark":"#32364a","light":"#e0e0e0"},"borderActive":{"dark":"blue","light":"#4976eb"},"borderSubtle":{"dark":"#1e2132","light":"#eeeeee"},"diffAdded":{"dark":"green","light":"#91b859"},"diffRemoved":{"dark":"red","light":"#e53935"},"diffContext":{"dark":"comment","light":"#8796b0"},"diffHunkHeader":{"dark":"cyan","light":"#00acc1"},"diffHighlightAdded":{"dark":"green","light":"#91b859"},"diffHighlightRemoved":{"dark":"red","light":"#e53935"},"diffAddedBg":{"dark":"#2e3c2b","light":"#e8f5e9"},"diffRemovedBg":{"dark":"#3c2b2b","light":"#ffebee"},"diffContextBg":{"dark":"#1e2132","light":"#f5f5f5"},"diffLineNumber":{"dark":"#a0a2af","light":"#6a6e70"},"diffAddedLineNumberBg":{"dark":"#2e3c2b","light":"#e8f5e9"},"diffRemovedLineNumberBg":{"dark":"#3c2b2b","light":"#ffebee"},"markdownText":{"dark":"foreground","light":"#292d3e"},"markdownHeading":{"dark":"purple","light":"#a854f2"},"markdownLink":{"dark":"blue","light":"#4976eb"},"markdownLinkText":{"dark":"cyan","light":"#00acc1"},"markdownCode":{"dark":"green","light":"#91b859"},"markdownBlockQuote":{"dark":"comment","light":"#8796b0"},"markdownEmph":{"dark":"yellow","light":"#ffb300"},"markdownStrong":{"dark":"orange","light":"#f4511e"},"markdownHorizontalRule":{"dark":"comment","light":"#8796b0"},"markdownListItem":{"dark":"blue","light":"#4976eb"},"markdownListEnumeration":{"dark":"cyan","light":"#00acc1"},"markdownImage":{"dark":"blue","light":"#4976eb"},"markdownImageText":{"dark":"cyan","light":"#00acc1"},"markdownCodeBlock":{"dark":"foreground","light":"#292d3e"},"syntaxComment":{"dark":"comment","light":"#8796b0"},"syntaxKeyword":{"dark":"purple","light":"#a854f2"},"syntaxFunction":{"dark":"blue","light":"#4976eb"},"syntaxVariable":{"dark":"foreground","light":"#292d3e"},"syntaxString":{"dark":"green","light":"#91b859"},"syntaxNumber":{"dark":"orange","light":"#f4511e"},"syntaxType":{"dark":"yellow","light":"#ffb300"},"syntaxOperator":{"dark":"cyan","light":"#00acc1"},"syntaxPunctuation":{"dark":"foreground","light":"#292d3e"}}}|});
    ("rosepine", {|{"$schema":"https://opencode.ai/theme.json","defs":{"base":"#191724","surface":"#1f1d2e","overlay":"#26233a","muted":"#6e6a86","subtle":"#908caa","text":"#e0def4","love":"#eb6f92","gold":"#f6c177","rose":"#ebbcba","pine":"#31748f","foam":"#9ccfd8","iris":"#c4a7e7","highlightLow":"#21202e","highlightMed":"#403d52","highlightHigh":"#524f67","moonBase":"#232136","moonSurface":"#2a273f","moonOverlay":"#393552","moonMuted":"#6e6a86","moonSubtle":"#908caa","moonText":"#e0def4","dawnBase":"#faf4ed","dawnSurface":"#fffaf3","dawnOverlay":"#f2e9e1","dawnMuted":"#9893a5","dawnSubtle":"#797593","dawnText":"#575279"},"theme":{"primary":{"dark":"foam","light":"pine"},"secondary":{"dark":"iris","light":"#907aa9"},"accent":{"dark":"rose","light":"#d7827e"},"error":{"dark":"love","light":"#b4637a"},"warning":{"dark":"gold","light":"#ea9d34"},"success":{"dark":"pine","light":"#286983"},"info":{"dark":"foam","light":"#56949f"},"text":{"dark":"#e0def4","light":"#575279"},"textMuted":{"dark":"muted","light":"dawnMuted"},"background":{"dark":"base","light":"dawnBase"},"backgroundPanel":{"dark":"surface","light":"dawnSurface"},"backgroundElement":{"dark":"overlay","light":"dawnOverlay"},"border":{"dark":"highlightMed","light":"#dfdad9"},"borderActive":{"dark":"foam","light":"pine"},"borderSubtle":{"dark":"highlightLow","light":"#f4ede8"},"diffAdded":{"dark":"pine","light":"#286983"},"diffRemoved":{"dark":"love","light":"#b4637a"},"diffContext":{"dark":"muted","light":"dawnMuted"},"diffHunkHeader":{"dark":"iris","light":"#907aa9"},"diffHighlightAdded":{"dark":"pine","light":"#286983"},"diffHighlightRemoved":{"dark":"love","light":"#b4637a"},"diffAddedBg":{"dark":"#1f2d3a","light":"#e5f2f3"},"diffRemovedBg":{"dark":"#3a1f2d","light":"#fce5e8"},"diffContextBg":{"dark":"surface","light":"dawnSurface"},"diffLineNumber":{"dark":"#9491a6","light":"#6c6875"},"diffAddedLineNumberBg":{"dark":"#1f2d3a","light":"#e5f2f3"},"diffRemovedLineNumberBg":{"dark":"#3a1f2d","light":"#fce5e8"},"markdownText":{"dark":"#e0def4","light":"#575279"},"markdownHeading":{"dark":"iris","light":"#907aa9"},"markdownLink":{"dark":"foam","light":"pine"},"markdownLinkText":{"dark":"rose","light":"#d7827e"},"markdownCode":{"dark":"pine","light":"#286983"},"markdownBlockQuote":{"dark":"muted","light":"dawnMuted"},"markdownEmph":{"dark":"gold","light":"#ea9d34"},"markdownStrong":{"dark":"love","light":"#b4637a"},"markdownHorizontalRule":{"dark":"highlightMed","light":"#dfdad9"},"markdownListItem":{"dark":"foam","light":"pine"},"markdownListEnumeration":{"dark":"rose","light":"#d7827e"},"markdownImage":{"dark":"foam","light":"pine"},"markdownImageText":{"dark":"rose","light":"#d7827e"},"markdownCodeBlock":{"dark":"#e0def4","light":"#575279"},"syntaxComment":{"dark":"muted","light":"dawnMuted"},"syntaxKeyword":{"dark":"pine","light":"#286983"},"syntaxFunction":{"dark":"rose","light":"#d7827e"},"syntaxVariable":{"dark":"#e0def4","light":"#575279"},"syntaxString":{"dark":"gold","light":"#ea9d34"},"syntaxNumber":{"dark":"iris","light":"#907aa9"},"syntaxType":{"dark":"foam","light":"#56949f"},"syntaxOperator":{"dark":"subtle","light":"dawnSubtle"},"syntaxPunctuation":{"dark":"subtle","light":"dawnSubtle"}}}|});
    ("solarized", {|{"$schema":"https://opencode.ai/theme.json","defs":{"base03":"#002b36","base02":"#073642","base01":"#586e75","base00":"#657b83","base0":"#839496","base1":"#93a1a1","base2":"#eee8d5","base3":"#fdf6e3","yellow":"#b58900","orange":"#cb4b16","red":"#dc322f","magenta":"#d33682","violet":"#6c71c4","blue":"#268bd2","cyan":"#2aa198","green":"#859900"},"theme":{"primary":{"dark":"blue","light":"blue"},"secondary":{"dark":"violet","light":"violet"},"accent":{"dark":"cyan","light":"cyan"},"error":{"dark":"red","light":"red"},"warning":{"dark":"yellow","light":"yellow"},"success":{"dark":"green","light":"green"},"info":{"dark":"orange","light":"orange"},"text":{"dark":"base0","light":"base00"},"textMuted":{"dark":"base01","light":"base1"},"background":{"dark":"base03","light":"base3"},"backgroundPanel":{"dark":"base02","light":"base2"},"backgroundElement":{"dark":"#073642","light":"#eee8d5"},"border":{"dark":"base02","light":"base2"},"borderActive":{"dark":"base01","light":"base1"},"borderSubtle":{"dark":"#073642","light":"#eee8d5"},"diffAdded":{"dark":"green","light":"green"},"diffRemoved":{"dark":"red","light":"red"},"diffContext":{"dark":"base01","light":"base1"},"diffHunkHeader":{"dark":"base01","light":"base1"},"diffHighlightAdded":{"dark":"green","light":"green"},"diffHighlightRemoved":{"dark":"red","light":"red"},"diffAddedBg":{"dark":"#073642","light":"#eee8d5"},"diffRemovedBg":{"dark":"#073642","light":"#eee8d5"},"diffContextBg":{"dark":"base02","light":"base2"},"diffLineNumber":{"dark":"#8b9b9f","light":"#5f6969"},"diffAddedLineNumberBg":{"dark":"#073642","light":"#eee8d5"},"diffRemovedLineNumberBg":{"dark":"#073642","light":"#eee8d5"},"markdownText":{"dark":"base0","light":"base00"},"markdownHeading":{"dark":"blue","light":"blue"},"markdownLink":{"dark":"cyan","light":"cyan"},"markdownLinkText":{"dark":"violet","light":"violet"},"markdownCode":{"dark":"green","light":"green"},"markdownBlockQuote":{"dark":"base01","light":"base1"},"markdownEmph":{"dark":"yellow","light":"yellow"},"markdownStrong":{"dark":"orange","light":"orange"},"markdownHorizontalRule":{"dark":"base01","light":"base1"},"markdownListItem":{"dark":"blue","light":"blue"},"markdownListEnumeration":{"dark":"cyan","light":"cyan"},"markdownImage":{"dark":"cyan","light":"cyan"},"markdownImageText":{"dark":"violet","light":"violet"},"markdownCodeBlock":{"dark":"base0","light":"base00"},"syntaxComment":{"dark":"base01","light":"base1"},"syntaxKeyword":{"dark":"green","light":"green"},"syntaxFunction":{"dark":"blue","light":"blue"},"syntaxVariable":{"dark":"cyan","light":"cyan"},"syntaxString":{"dark":"cyan","light":"cyan"},"syntaxNumber":{"dark":"magenta","light":"magenta"},"syntaxType":{"dark":"yellow","light":"yellow"},"syntaxOperator":{"dark":"green","light":"green"},"syntaxPunctuation":{"dark":"base0","light":"base00"}}}|});
    ("synthwave84", {|{"$schema":"https://opencode.ai/theme.json","defs":{"background":"#262335","backgroundAlt":"#1e1a29","backgroundPanel":"#2a2139","foreground":"#ffffff","foregroundMuted":"#848bbd","pink":"#ff7edb","pinkBright":"#ff92df","cyan":"#36f9f6","cyanBright":"#72f1f8","yellow":"#fede5d","yellowBright":"#fff95d","orange":"#ff8b39","orangeBright":"#ff9f43","purple":"#b084eb","purpleBright":"#c792ea","red":"#fe4450","redBright":"#ff5e5b","green":"#72f1b8","greenBright":"#97f1d8"},"theme":{"primary":{"dark":"cyan","light":"#00bcd4"},"secondary":{"dark":"pink","light":"#e91e63"},"accent":{"dark":"purple","light":"#9c27b0"},"error":{"dark":"red","light":"#f44336"},"warning":{"dark":"yellow","light":"#ff9800"},"success":{"dark":"green","light":"#4caf50"},"info":{"dark":"orange","light":"#ff5722"},"text":{"dark":"foreground","light":"#262335"},"textMuted":{"dark":"foregroundMuted","light":"#5c5c8a"},"background":{"dark":"#262335","light":"#fafafa"},"backgroundPanel":{"dark":"#1e1a29","light":"#f5f5f5"},"backgroundElement":{"dark":"#2a2139","light":"#eeeeee"},"border":{"dark":"#495495","light":"#e0e0e0"},"borderActive":{"dark":"cyan","light":"#00bcd4"},"borderSubtle":{"dark":"#241b2f","light":"#f0f0f0"},"diffAdded":{"dark":"green","light":"#4caf50"},"diffRemoved":{"dark":"red","light":"#f44336"},"diffContext":{"dark":"foregroundMuted","light":"#5c5c8a"},"diffHunkHeader":{"dark":"purple","light":"#9c27b0"},"diffHighlightAdded":{"dark":"greenBright","light":"#4caf50"},"diffHighlightRemoved":{"dark":"redBright","light":"#f44336"},"diffAddedBg":{"dark":"#1a3a2a","light":"#e8f5e9"},"diffRemovedBg":{"dark":"#3a1a2a","light":"#ffebee"},"diffContextBg":{"dark":"#1e1a29","light":"#f5f5f5"},"diffLineNumber":{"dark":"#959bc1","light":"textMuted"},"diffAddedLineNumberBg":{"dark":"#1a3a2a","light":"#e8f5e9"},"diffRemovedLineNumberBg":{"dark":"#3a1a2a","light":"#ffebee"},"markdownText":{"dark":"foreground","light":"#262335"},"markdownHeading":{"dark":"pink","light":"#e91e63"},"markdownLink":{"dark":"cyan","light":"#00bcd4"},"markdownLinkText":{"dark":"purple","light":"#9c27b0"},"markdownCode":{"dark":"green","light":"#4caf50"},"markdownBlockQuote":{"dark":"foregroundMuted","light":"#5c5c8a"},"markdownEmph":{"dark":"yellow","light":"#ff9800"},"markdownStrong":{"dark":"orange","light":"#ff5722"},"markdownHorizontalRule":{"dark":"#495495","light":"#e0e0e0"},"markdownListItem":{"dark":"cyan","light":"#00bcd4"},"markdownListEnumeration":{"dark":"purple","light":"#9c27b0"},"markdownImage":{"dark":"cyan","light":"#00bcd4"},"markdownImageText":{"dark":"purple","light":"#9c27b0"},"markdownCodeBlock":{"dark":"foreground","light":"#262335"},"syntaxComment":{"dark":"foregroundMuted","light":"#5c5c8a"},"syntaxKeyword":{"dark":"pink","light":"#e91e63"},"syntaxFunction":{"dark":"orange","light":"#ff5722"},"syntaxVariable":{"dark":"foreground","light":"#262335"},"syntaxString":{"dark":"yellow","light":"#ff9800"},"syntaxNumber":{"dark":"purple","light":"#9c27b0"},"syntaxType":{"dark":"cyan","light":"#00bcd4"},"syntaxOperator":{"dark":"pink","light":"#e91e63"},"syntaxPunctuation":{"dark":"foreground","light":"#262335"}}}|});
    ("tokyonight", {|{"$schema":"https://opencode.ai/theme.json","defs":{"darkStep1":"#1a1b26","darkStep2":"#1e2030","darkStep3":"#222436","darkStep4":"#292e42","darkStep5":"#3b4261","darkStep6":"#545c7e","darkStep7":"#737aa2","darkStep8":"#9099b2","darkStep9":"#82aaff","darkStep10":"#89b4fa","darkStep11":"#828bb8","darkStep12":"#c8d3f5","darkRed":"#ff757f","darkOrange":"#ff966c","darkYellow":"#ffc777","darkGreen":"#c3e88d","darkCyan":"#86e1fc","darkPurple":"#c099ff","lightStep1":"#e1e2e7","lightStep2":"#d5d6db","lightStep3":"#c8c9ce","lightStep4":"#b9bac1","lightStep5":"#a8aecb","lightStep6":"#9699a8","lightStep7":"#737a8c","lightStep8":"#5a607d","lightStep9":"#2e7de9","lightStep10":"#1a6ce7","lightStep11":"#8990a3","lightStep12":"#3760bf","lightRed":"#f52a65","lightOrange":"#b15c00","lightYellow":"#8c6c3e","lightGreen":"#587539","lightCyan":"#007197","lightPurple":"#9854f1"},"theme":{"primary":{"dark":"darkStep9","light":"lightStep9"},"secondary":{"dark":"darkPurple","light":"lightPurple"},"accent":{"dark":"darkOrange","light":"lightOrange"},"error":{"dark":"darkRed","light":"lightRed"},"warning":{"dark":"darkOrange","light":"lightOrange"},"success":{"dark":"darkGreen","light":"lightGreen"},"info":{"dark":"darkStep9","light":"lightStep9"},"text":{"dark":"darkStep12","light":"lightStep12"},"textMuted":{"dark":"darkStep11","light":"lightStep11"},"background":{"dark":"darkStep1","light":"lightStep1"},"backgroundPanel":{"dark":"darkStep2","light":"lightStep2"},"backgroundElement":{"dark":"darkStep3","light":"lightStep3"},"border":{"dark":"darkStep7","light":"lightStep7"},"borderActive":{"dark":"darkStep8","light":"lightStep8"},"borderSubtle":{"dark":"darkStep6","light":"lightStep6"},"diffAdded":{"dark":"#4fd6be","light":"#1e725c"},"diffRemoved":{"dark":"#c53b53","light":"#c53b53"},"diffContext":{"dark":"#828bb8","light":"#7086b5"},"diffHunkHeader":{"dark":"#828bb8","light":"#7086b5"},"diffHighlightAdded":{"dark":"#b8db87","light":"#4db380"},"diffHighlightRemoved":{"dark":"#e26a75","light":"#f52a65"},"diffAddedBg":{"dark":"#20303b","light":"#d5e5d5"},"diffRemovedBg":{"dark":"#37222c","light":"#f7d8db"},"diffContextBg":{"dark":"darkStep2","light":"lightStep2"},"diffLineNumber":{"dark":"#8f909a","light":"#59595b"},"diffAddedLineNumberBg":{"dark":"#1b2b34","light":"#c5d5c5"},"diffRemovedLineNumberBg":{"dark":"#2d1f26","light":"#e7c8cb"},"markdownText":{"dark":"darkStep12","light":"lightStep12"},"markdownHeading":{"dark":"darkPurple","light":"lightPurple"},"markdownLink":{"dark":"darkStep9","light":"lightStep9"},"markdownLinkText":{"dark":"darkCyan","light":"lightCyan"},"markdownCode":{"dark":"darkGreen","light":"lightGreen"},"markdownBlockQuote":{"dark":"darkYellow","light":"lightYellow"},"markdownEmph":{"dark":"darkYellow","light":"lightYellow"},"markdownStrong":{"dark":"darkOrange","light":"lightOrange"},"markdownHorizontalRule":{"dark":"darkStep11","light":"lightStep11"},"markdownListItem":{"dark":"darkStep9","light":"lightStep9"},"markdownListEnumeration":{"dark":"darkCyan","light":"lightCyan"},"markdownImage":{"dark":"darkStep9","light":"lightStep9"},"markdownImageText":{"dark":"darkCyan","light":"lightCyan"},"markdownCodeBlock":{"dark":"darkStep12","light":"lightStep12"},"syntaxComment":{"dark":"darkStep11","light":"lightStep11"},"syntaxKeyword":{"dark":"darkPurple","light":"lightPurple"},"syntaxFunction":{"dark":"darkStep9","light":"lightStep9"},"syntaxVariable":{"dark":"darkRed","light":"lightRed"},"syntaxString":{"dark":"darkGreen","light":"lightGreen"},"syntaxNumber":{"dark":"darkOrange","light":"lightOrange"},"syntaxType":{"dark":"darkYellow","light":"lightYellow"},"syntaxOperator":{"dark":"darkCyan","light":"lightCyan"},"syntaxPunctuation":{"dark":"darkStep12","light":"lightStep12"}}}|});
    ("vesper", {|{"$schema":"https://opencode.ai/theme.json","defs":{"vesperBg":"#101010","vesperFg":"#FFF","vesperComment":"#8b8b8b","vesperKeyword":"#A0A0A0","vesperFunction":"#FFC799","vesperString":"#99FFE4","vesperNumber":"#FFC799","vesperError":"#FF8080","vesperWarning":"#FFC799","vesperSuccess":"#99FFE4","vesperMuted":"#A0A0A0"},"theme":{"primary":{"dark":"#FFC799","light":"#FFC799"},"secondary":{"dark":"#99FFE4","light":"#99FFE4"},"accent":{"dark":"#FFC799","light":"#FFC799"},"error":{"dark":"vesperError","light":"vesperError"},"warning":{"dark":"vesperWarning","light":"vesperWarning"},"success":{"dark":"vesperSuccess","light":"vesperSuccess"},"info":{"dark":"#FFC799","light":"#FFC799"},"text":{"dark":"vesperFg","light":"vesperBg"},"textMuted":{"dark":"vesperMuted","light":"vesperMuted"},"background":{"dark":"vesperBg","light":"#FFF"},"backgroundPanel":{"dark":"vesperBg","light":"#F0F0F0"},"backgroundElement":{"dark":"vesperBg","light":"#E0E0E0"},"border":{"dark":"#282828","light":"#D0D0D0"},"borderActive":{"dark":"#FFC799","light":"#FFC799"},"borderSubtle":{"dark":"#1C1C1C","light":"#E8E8E8"},"diffAdded":{"dark":"vesperSuccess","light":"vesperSuccess"},"diffRemoved":{"dark":"vesperError","light":"vesperError"},"diffContext":{"dark":"vesperMuted","light":"vesperMuted"},"diffHunkHeader":{"dark":"vesperMuted","light":"vesperMuted"},"diffHighlightAdded":{"dark":"vesperSuccess","light":"vesperSuccess"},"diffHighlightRemoved":{"dark":"vesperError","light":"vesperError"},"diffAddedBg":{"dark":"#0d2818","light":"#e8f5e8"},"diffRemovedBg":{"dark":"#281a1a","light":"#f5e8e8"},"diffContextBg":{"dark":"vesperBg","light":"#F8F8F8"},"diffLineNumber":{"dark":"textMuted","light":"#6a6a6a"},"diffAddedLineNumberBg":{"dark":"#0d2818","light":"#e8f5e8"},"diffRemovedLineNumberBg":{"dark":"#281a1a","light":"#f5e8e8"},"markdownText":{"dark":"vesperFg","light":"vesperBg"},"markdownHeading":{"dark":"#FFC799","light":"#FFC799"},"markdownLink":{"dark":"#FFC799","light":"#FFC799"},"markdownLinkText":{"dark":"vesperMuted","light":"vesperMuted"},"markdownCode":{"dark":"vesperMuted","light":"vesperMuted"},"markdownBlockQuote":{"dark":"vesperFg","light":"vesperBg"},"markdownEmph":{"dark":"vesperFg","light":"vesperBg"},"markdownStrong":{"dark":"vesperFg","light":"vesperBg"},"markdownHorizontalRule":{"dark":"#65737E","light":"#65737E"},"markdownListItem":{"dark":"vesperFg","light":"vesperBg"},"markdownListEnumeration":{"dark":"vesperFg","light":"vesperBg"},"markdownImage":{"dark":"#FFC799","light":"#FFC799"},"markdownImageText":{"dark":"vesperMuted","light":"vesperMuted"},"markdownCodeBlock":{"dark":"vesperFg","light":"vesperBg"},"syntaxComment":{"dark":"vesperComment","light":"vesperComment"},"syntaxKeyword":{"dark":"vesperKeyword","light":"vesperKeyword"},"syntaxFunction":{"dark":"vesperFunction","light":"vesperFunction"},"syntaxVariable":{"dark":"vesperFg","light":"vesperBg"},"syntaxString":{"dark":"vesperString","light":"vesperString"},"syntaxNumber":{"dark":"vesperNumber","light":"vesperNumber"},"syntaxType":{"dark":"vesperFunction","light":"vesperFunction"},"syntaxOperator":{"dark":"vesperKeyword","light":"vesperKeyword"},"syntaxPunctuation":{"dark":"vesperFg","light":"vesperBg"}}}|});
    ("vercel", {|{"$schema":"https://opencode.ai/theme.json","defs":{"background100":"#0A0A0A","background200":"#000000","gray100":"#1A1A1A","gray200":"#1F1F1F","gray300":"#292929","gray400":"#2E2E2E","gray500":"#454545","gray600":"#878787","gray700":"#8F8F8F","gray900":"#A1A1A1","gray1000":"#EDEDED","blue600":"#0099FF","blue700":"#0070F3","blue900":"#52A8FF","blue1000":"#EBF8FF","red700":"#E5484D","red900":"#FF6166","red1000":"#FDECED","amber700":"#FFB224","amber900":"#F2A700","amber1000":"#FDF4DC","green700":"#46A758","green900":"#63C46D","green1000":"#E6F9E9","teal700":"#12A594","teal900":"#0AC7AC","purple700":"#8E4EC6","purple900":"#BF7AF0","pink700":"#E93D82","pink900":"#F75590","highlightPink":"#FF0080","highlightPurple":"#F81CE5","cyan":"#50E3C2","lightBackground":"#FFFFFF","lightGray100":"#FAFAFA","lightGray200":"#EAEAEA","lightGray600":"#666666","lightGray1000":"#171717"},"theme":{"primary":{"dark":"blue700","light":"blue700"},"secondary":{"dark":"blue900","light":"#0062D1"},"accent":{"dark":"purple700","light":"purple700"},"error":{"dark":"red700","light":"#DC3545"},"warning":{"dark":"amber700","light":"#FF9500"},"success":{"dark":"green700","light":"#388E3C"},"info":{"dark":"blue900","light":"blue700"},"text":{"dark":"gray1000","light":"lightGray1000"},"textMuted":{"dark":"gray600","light":"lightGray600"},"background":{"dark":"background200","light":"lightBackground"},"backgroundPanel":{"dark":"gray100","light":"lightGray100"},"backgroundElement":{"dark":"gray300","light":"lightGray200"},"border":{"dark":"gray200","light":"lightGray200"},"borderActive":{"dark":"gray500","light":"#999999"},"borderSubtle":{"dark":"gray100","light":"#EAEAEA"},"diffAdded":{"dark":"green900","light":"green700"},"diffRemoved":{"dark":"red900","light":"red700"},"diffContext":{"dark":"gray600","light":"lightGray600"},"diffHunkHeader":{"dark":"gray600","light":"lightGray600"},"diffHighlightAdded":{"dark":"green900","light":"green700"},"diffHighlightRemoved":{"dark":"red900","light":"red700"},"diffAddedBg":{"dark":"#0B1D0F","light":"#E6F9E9"},"diffRemovedBg":{"dark":"#2A1314","light":"#FDECED"},"diffContextBg":{"dark":"background200","light":"lightBackground"},"diffLineNumber":{"dark":"#8a8a8a","light":"textMuted"},"diffAddedLineNumberBg":{"dark":"#0F2613","light":"#D6F5D6"},"diffRemovedLineNumberBg":{"dark":"#3C1618","light":"#FFE5E5"},"markdownText":{"dark":"gray1000","light":"lightGray1000"},"markdownHeading":{"dark":"purple900","light":"purple700"},"markdownLink":{"dark":"blue900","light":"blue700"},"markdownLinkText":{"dark":"teal900","light":"teal700"},"markdownCode":{"dark":"green900","light":"green700"},"markdownBlockQuote":{"dark":"gray600","light":"lightGray600"},"markdownEmph":{"dark":"amber900","light":"amber700"},"markdownStrong":{"dark":"pink900","light":"pink700"},"markdownHorizontalRule":{"dark":"gray500","light":"#999999"},"markdownListItem":{"dark":"gray1000","light":"lightGray1000"},"markdownListEnumeration":{"dark":"blue900","light":"blue700"},"markdownImage":{"dark":"teal900","light":"teal700"},"markdownImageText":{"dark":"cyan","light":"teal700"},"markdownCodeBlock":{"dark":"gray1000","light":"lightGray1000"},"syntaxComment":{"dark":"gray600","light":"#888888"},"syntaxKeyword":{"dark":"pink900","light":"pink700"},"syntaxFunction":{"dark":"purple900","light":"purple700"},"syntaxVariable":{"dark":"blue900","light":"blue700"},"syntaxString":{"dark":"green900","light":"green700"},"syntaxNumber":{"dark":"amber900","light":"amber700"},"syntaxType":{"dark":"teal900","light":"teal700"},"syntaxOperator":{"dark":"pink900","light":"pink700"},"syntaxPunctuation":{"dark":"gray1000","light":"lightGray1000"}}}|});
    ("zenburn", {|{"$schema":"https://opencode.ai/theme.json","defs":{"bg":"#3f3f3f","bgAlt":"#4f4f4f","bgPanel":"#5f5f5f","fg":"#dcdccc","fgMuted":"#9f9f9f","red":"#cc9393","redBright":"#dca3a3","green":"#7f9f7f","greenBright":"#8fb28f","yellow":"#f0dfaf","yellowDim":"#e0cf9f","blue":"#8cd0d3","blueDim":"#7cb8bb","magenta":"#dc8cc3","cyan":"#93e0e3","orange":"#dfaf8f"},"theme":{"primary":{"dark":"blue","light":"#5f7f8f"},"secondary":{"dark":"magenta","light":"#8f5f8f"},"accent":{"dark":"cyan","light":"#5f8f8f"},"error":{"dark":"red","light":"#8f5f5f"},"warning":{"dark":"yellow","light":"#8f8f5f"},"success":{"dark":"green","light":"#5f8f5f"},"info":{"dark":"orange","light":"#8f7f5f"},"text":{"dark":"fg","light":"#3f3f3f"},"textMuted":{"dark":"fgMuted","light":"#6f6f6f"},"background":{"dark":"bg","light":"#ffffef"},"backgroundPanel":{"dark":"bgAlt","light":"#f5f5e5"},"backgroundElement":{"dark":"bgPanel","light":"#ebebdb"},"border":{"dark":"#5f5f5f","light":"#d0d0c0"},"borderActive":{"dark":"blue","light":"#5f7f8f"},"borderSubtle":{"dark":"#4f4f4f","light":"#e0e0d0"},"diffAdded":{"dark":"green","light":"#5f8f5f"},"diffRemoved":{"dark":"red","light":"#8f5f5f"},"diffContext":{"dark":"fgMuted","light":"#6f6f6f"},"diffHunkHeader":{"dark":"cyan","light":"#5f8f8f"},"diffHighlightAdded":{"dark":"greenBright","light":"#5f8f5f"},"diffHighlightRemoved":{"dark":"redBright","light":"#8f5f5f"},"diffAddedBg":{"dark":"#4f5f4f","light":"#efffef"},"diffRemovedBg":{"dark":"#5f4f4f","light":"#ffefef"},"diffContextBg":{"dark":"bgAlt","light":"#f5f5e5"},"diffLineNumber":{"dark":"#d2d2d2","light":"textMuted"},"diffAddedLineNumberBg":{"dark":"#4f5f4f","light":"#efffef"},"diffRemovedLineNumberBg":{"dark":"#5f4f4f","light":"#ffefef"},"markdownText":{"dark":"fg","light":"#3f3f3f"},"markdownHeading":{"dark":"yellow","light":"#8f8f5f"},"markdownLink":{"dark":"blue","light":"#5f7f8f"},"markdownLinkText":{"dark":"cyan","light":"#5f8f8f"},"markdownCode":{"dark":"green","light":"#5f8f5f"},"markdownBlockQuote":{"dark":"fgMuted","light":"#6f6f6f"},"markdownEmph":{"dark":"yellowDim","light":"#8f8f5f"},"markdownStrong":{"dark":"orange","light":"#8f7f5f"},"markdownHorizontalRule":{"dark":"fgMuted","light":"#6f6f6f"},"markdownListItem":{"dark":"blue","light":"#5f7f8f"},"markdownListEnumeration":{"dark":"cyan","light":"#5f8f8f"},"markdownImage":{"dark":"blue","light":"#5f7f8f"},"markdownImageText":{"dark":"cyan","light":"#5f8f8f"},"markdownCodeBlock":{"dark":"fg","light":"#3f3f3f"},"syntaxComment":{"dark":"#7f9f7f","light":"#5f7f5f"},"syntaxKeyword":{"dark":"yellow","light":"#8f8f5f"},"syntaxFunction":{"dark":"blue","light":"#5f7f8f"},"syntaxVariable":{"dark":"fg","light":"#3f3f3f"},"syntaxString":{"dark":"red","light":"#8f5f5f"},"syntaxNumber":{"dark":"greenBright","light":"#5f8f5f"},"syntaxType":{"dark":"cyan","light":"#5f8f8f"},"syntaxOperator":{"dark":"yellow","light":"#8f8f5f"},"syntaxPunctuation":{"dark":"fg","light":"#3f3f3f"}}}|});
    ("carbonfox", {|{"$schema":"https://opencode.ai/theme.json","defs":{"bg0":"#0d0d0d","bg1":"#161616","bg1a":"#1a1a1a","bg2":"#1e1e1e","bg3":"#262626","bg4":"#303030","fg0":"#ffffff","fg1":"#f2f4f8","fg2":"#a9afbc","fg3":"#7d848f","lbg0":"#ffffff","lbg1":"#f4f4f4","lbg2":"#e8e8e8","lbg3":"#dcdcdc","lfg0":"#000000","lfg1":"#161616","lfg2":"#525252","lfg3":"#6f6f6f","red":"#ee5396","green":"#25be6a","yellow":"#08bdba","blue":"#78a9ff","magenta":"#be95ff","cyan":"#33b1ff","white":"#dfdfe0","orange":"#3ddbd9","pink":"#ff7eb6","blueBright":"#8cb6ff","cyanBright":"#52c7ff","greenBright":"#46c880","redLight":"#9f1853","greenLight":"#198038","yellowLight":"#007d79","blueLight":"#0043ce","magentaLight":"#6929c4","cyanLight":"#0072c3","warning":"#f1c21b","diffGreen":"#50fa7b","diffRed":"#ff6b6b","diffGreenBg":"#0f2418","diffRedBg":"#2a1216"},"theme":{"primary":{"dark":"cyan","light":"blueLight"},"secondary":{"dark":"blue","light":"blueLight"},"accent":{"dark":"pink","light":"redLight"},"error":{"dark":"red","light":"redLight"},"warning":{"dark":"warning","light":"yellowLight"},"success":{"dark":"green","light":"greenLight"},"info":{"dark":"blue","light":"blueLight"},"text":{"dark":"fg1","light":"lfg1"},"textMuted":{"dark":"fg3","light":"lfg3"},"background":{"dark":"bg1","light":"lbg0"},"backgroundPanel":{"dark":"bg1a","light":"lbg1"},"backgroundElement":{"dark":"bg2","light":"lbg1"},"border":{"dark":"bg4","light":"lbg3"},"borderActive":{"dark":"cyan","light":"blueLight"},"borderSubtle":{"dark":"bg3","light":"lbg2"},"diffAdded":{"dark":"diffGreen","light":"greenLight"},"diffRemoved":{"dark":"diffRed","light":"redLight"},"diffContext":{"dark":"fg3","light":"lfg3"},"diffHunkHeader":{"dark":"blue","light":"blueLight"},"diffHighlightAdded":{"dark":"#7dffaa","light":"greenLight"},"diffHighlightRemoved":{"dark":"#ff9999","light":"redLight"},"diffAddedBg":{"dark":"diffGreenBg","light":"#defbe6"},"diffRemovedBg":{"dark":"diffRedBg","light":"#fff1f1"},"diffContextBg":{"dark":"bg1","light":"lbg1"},"diffLineNumber":{"dark":"#808792","light":"textMuted"},"diffAddedLineNumberBg":{"dark":"diffGreenBg","light":"#defbe6"},"diffRemovedLineNumberBg":{"dark":"diffRedBg","light":"#fff1f1"},"markdownText":{"dark":"fg1","light":"lfg1"},"markdownHeading":{"dark":"blueBright","light":"blueLight"},"markdownLink":{"dark":"blue","light":"blueLight"},"markdownLinkText":{"dark":"cyan","light":"cyanLight"},"markdownCode":{"dark":"green","light":"greenLight"},"markdownBlockQuote":{"dark":"fg3","light":"lfg3"},"markdownEmph":{"dark":"magenta","light":"magentaLight"},"markdownStrong":{"dark":"fg0","light":"lfg0"},"markdownHorizontalRule":{"dark":"bg4","light":"lbg3"},"markdownListItem":{"dark":"cyan","light":"cyanLight"},"markdownListEnumeration":{"dark":"cyan","light":"cyanLight"},"markdownImage":{"dark":"blue","light":"blueLight"},"markdownImageText":{"dark":"cyan","light":"cyanLight"},"markdownCodeBlock":{"dark":"fg2","light":"lfg2"},"syntaxComment":{"dark":"fg3","light":"lfg3"},"syntaxKeyword":{"dark":"magenta","light":"magentaLight"},"syntaxFunction":{"dark":"blueBright","light":"blueLight"},"syntaxVariable":{"dark":"white","light":"lfg1"},"syntaxString":{"dark":"green","light":"greenLight"},"syntaxNumber":{"dark":"orange","light":"yellowLight"},"syntaxType":{"dark":"yellow","light":"yellowLight"},"syntaxOperator":{"dark":"fg2","light":"lfg2"},"syntaxPunctuation":{"dark":"fg2","light":"lfg1"}}}|});
  ]

let opencode_classic_json = {|{"$schema":"https://opencode.ai/theme.json","base":{"categorical":["blue","purple","green","orange","red"],"text":{"base":"$hue.neutral.200","muted":"$hue.neutral.400","action":{"primary":{"base":"$text.base","$disabled":"$hue.neutral.400","$focused":"$hue.neutral.800","$selected":"$hue.interactive.200"},"secondary":{"base":"$text.muted","$hovered":"$text.base"},"destructive":{"base":"$hue.neutral.800","$disabled":"$hue.neutral.400"}},"formfield":{"base":"$hue.neutral.200","$hovered":"$hue.interactive.200","$focused":"$hue.interactive.200","$pressed":"$hue.interactive.200","$disabled":"$hue.neutral.400","$selected":"$hue.interactive.200"},"feedback":{"error":{"base":"$hue.red.200"},"warning":{"base":"#f5a742"},"success":{"base":"$hue.green.200"},"info":{"base":"$hue.cyan.200"}}},"background":{"base":"$hue.neutral.800","raised":{"base":"$hue.neutral.700","high":"$hue.neutral.600","max":"$hue.neutral.500"},"action":{"primary":{"base":"transparent","$hovered":"$hue.neutral.700","$focused":"$hue.interactive.200","$selected":"transparent"},"secondary":{"base":"transparent"},"destructive":{"base":"$hue.red.200"}},"formfield":{"base":"$background.base"},"feedback":{"error":{"base":"$background.base"},"warning":{"base":"$background.base"},"success":{"base":"$background.base"},"info":{"base":"$background.base"}}},"border":{"base":"#484848"},"scrollbar":{"base":"#606060"},"diff":{"text":{"added":"#4fd6be","removed":"#c53b53","context":"#828bb8","hunkHeader":"#828bb8"},"background":{"added":"#20303b","removed":"#37222c","context":"$hue.neutral.700"},"highlight":{"added":"#b8db87","removed":"#e26a75"},"lineNumber":{"text":"#8f8f8f","background":{"added":"#1b2b34","removed":"#2d1f26"}}},"syntax":{"comment":"$hue.neutral.400","keyword":"$hue.accent.200","function":"$hue.interactive.200","variable":"$hue.red.200","string":"$hue.green.200","number":"#f5a742","type":"#e5c07b","operator":"$hue.cyan.200","punctuation":"$hue.neutral.200"},"markdown":{"text":"$hue.neutral.200","heading":"$hue.accent.200","link":"$hue.interactive.200","linkText":"$hue.cyan.200","code":"$hue.green.200","blockQuote":"#e5c07b","emphasis":"#e5c07b","strong":"#f5a742","horizontalRule":"$hue.neutral.400","listItem":"$hue.interactive.200","listEnumeration":"$hue.cyan.200","image":"$hue.interactive.200","imageText":"$hue.cyan.200","codeBlock":"$hue.neutral.200"},"@dialog":{"background":{"base":"$background.raised.base","action":{"primary":{"$hovered":"$background.raised.high"}}}}},"light":{"hue":{"gray":{"100":"#000000","200":"#1a1a1a","300":"#4e4e4e","400":"#8a8a8a","500":"#bebebe","600":"#f5f5f5","700":"#fafafa","800":"#ffffff","900":"#ffffff"},"red":{"100":"#c20f26","200":"#d1383d","300":"#e05352","400":"#ee6b68","500":"#fc837d","600":"#fda19b","700":"#fcbeb9","800":"#fed8d5","900":"#fff2f0"},"orange":{"100":"#c7811e","200":"#d68c27","300":"#df9a44","400":"#e8a85c","500":"#f1b671","600":"#fac386","700":"#fcd4a8","800":"#fee3c7","900":"#fef3e7"},"green":{"100":"#1f8c44","200":"#3d9a57","300":"#55a96a","400":"#6cb77c","500":"#81c68f","600":"#96d5a3","700":"#ace4b6","800":"#c1f3ca","900":"#e1fee6"},"cyan":{"100":"#077786","200":"#318795","300":"#4c97a4","400":"#64a8b4","500":"#7bb8c4","600":"#92c9d4","700":"#a8dbe4","800":"#bfecf4","900":"#e3fafe"},"blue":{"100":"#226bcc","200":"#3b7dd8","300":"#518ee4","400":"#67a0f0","500":"#7db1fc","600":"#9cc3fa","700":"#b7d4fd","800":"#d4e5fd","900":"#f0f6fe"},"purple":{"100":"#6b47a7","200":"#7b5bb6","300":"#8c6fc5","400":"#9d83d4","500":"#af98e3","600":"#c1acf2","700":"#d3c3fc","800":"#e4dbfd","900":"#f6f3ff"},"accent":"$hue.orange","interactive":"$hue.blue","neutral":"$hue.gray"},"categorical":["purple","orange","green","blue","red"],"text":{"action":{"primary":{"$focused":"$hue.neutral.900"},"destructive":{"base":"$hue.neutral.900"}},"feedback":{"warning":{"base":"$hue.accent.200"}}},"border":{"base":"#b8b8b8"},"scrollbar":{"base":"#a0a0a0"},"diff":{"text":{"added":"#1e725c","context":"#7086b5","hunkHeader":"#7086b5"},"background":{"added":"#d5e5d5","removed":"#f7d8db"},"highlight":{"added":"#4db380","removed":"#f52a65"},"lineNumber":{"text":"#595959","background":{"added":"#c5d5c5","removed":"#e7c8cb"}}},"syntax":{"number":"$hue.accent.200","type":"#b0851f"},"markdown":{"blockQuote":"#b0851f","emphasis":"#b0851f","strong":"$hue.accent.200"}},"dark":{"hue":{"gray":{"100":"#ffffff","200":"#eeeeee","300":"#b5b5b5","400":"#808080","500":"#4c4c4c","600":"#1e1e1e","700":"#141414","800":"#0a0a0a","900":"#030303"},"red":{"100":"#fd7e87","200":"#e06c75","300":"#c35a63","400":"#a74952","500":"#8c3941","600":"#722931","700":"#591921","800":"#410a13","900":"#280207"},"orange":{"100":"#fddac5","200":"#fab283","300":"#d8976c","400":"#b67c56","500":"#966341","600":"#774a2c","700":"#593319","800":"#3d1d06","900":"#1f0b01"},"green":{"100":"#96f7a7","200":"#7fd88f","300":"#68b977","400":"#539c61","500":"#3d7f4b","600":"#296336","700":"#144922","800":"#00300f","900":"#011705"},"cyan":{"100":"#68d0dd","200":"#56b6c2","300":"#449da7","400":"#33848e","500":"#226c75","600":"#0f555d","700":"#093e44","800":"#02292e","900":"#001518"},"blue":{"100":"#82b4fb","200":"#5c9cf5","300":"#4c86d6","400":"#3c70b8","500":"#2c5b9b","600":"#1d477f","700":"#0f3364","800":"#02214a","900":"#01112b"},"purple":{"100":"#b38ff4","200":"#9d7cd8","300":"#8869bd","400":"#7357a2","500":"#5f4688","600":"#4b356f","700":"#392557","800":"#271640","900":"#17072b"},"accent":"$hue.purple","interactive":"$hue.orange","neutral":"$hue.gray"}}}|}


let builtin_v1_names = List.map fst builtin_v1_documents

let parse_document json =
  match Json.parse json with Ok document -> Some document | Error _ -> None

let builtin_v1 name =
  match List.assoc_opt name builtin_v1_documents with
  | Some json -> parse_document json
  | None -> None

let opencode_classic_document = parse_document opencode_classic_json

(* --- registry: defaults < opencode/classic < custom < system --- *)

type registry = {
  custom : (string * Json.t) list;
  system : Json.t option;
}

let empty_registry = { custom = []; system = None }

let is_theme_source = function
  | Json.Object fields ->
      List.mem_assoc "theme" fields || List.mem_assoc "base" fields
  | _ -> false

let set_custom_themes registry themes =
  {
    registry with
    custom = List.filter (fun (_, source) -> is_theme_source source) themes;
  }

let set_system_theme registry system = { registry with system }

(* Plugin theme request: add/replace one custom theme without
   dropping the discovered customs. *)
let register_custom_theme registry name document =
  if is_theme_source document then
    {
      registry with
      custom =
        (name, document) :: List.remove_assoc name registry.custom;
    }
  else registry

let all_names registry =
  let names =
    builtin_v1_names @ [ "opencode"; "opencode-classic" ]
    @ List.map fst registry.custom
  in
  let unique =
    List.fold_left
      (fun acc name -> if List.mem name acc then acc else acc @ [ name ])
      [] names
  in
  (* system always present: generated, else custom system, else opencode *)
  if List.mem "system" unique then unique else unique @ [ "system" ]

(* context/theme.tsx alias: "opencode2" was the new theme's name
   before it became "opencode" (unless a custom opencode2 exists) *)
let alias_name registry name =
  if name = "opencode2" && not (List.mem_assoc "opencode2" registry.custom)
  then "opencode"
  else name

let has_theme registry name =
  name <> "" && List.mem (alias_name registry name) (all_names registry)

(* dialog-theme-list: sorted localeCompare sensitivity base *)
let theme_list registry =
  List.sort Fuzzy.locale_compare_base (all_names registry)

let theme_list_title = "Themes"

let theme_list_placeholder = "Search themes"

(* parseTheme(source, name, {newDesigns}): v1 documents migrate
   through migrateV1NewDesigns while the experiment is on. *)
let resolve_source ?(new_designs = true) ~name source mode =
  if Json.find "theme" source <> None then
    resolve_v1 ~new_designs ~name source mode
  else resolve_v2 ~name source mode

let source_of registry name =
  let name = alias_name registry name in
  match name with
  | "system" -> (
      match registry.system with
      | Some _ as source -> source
      | None -> List.assoc_opt "system" registry.custom)
  | _ -> (
      match List.assoc_opt name registry.custom with
      | Some _ as source -> source
      | None -> (
          match name with
          | "opencode" -> None
          | "opencode-classic" -> opencode_classic_document
          | _ -> builtin_v1 name))

(* select.ts themeModes / context/theme.tsx modes(): v2 documents
   provide the modes they carry; v1 documents provide both unless
   identical opaque backgrounds collapse to the detected mode. *)
let theme_modes registry name =
  let name = alias_name registry name in
  match source_of registry name with
  | None ->
      if name = "opencode" || name = "system" then [ T.Light; T.Dark ]
      else []
  | Some source ->
      if Json.find "theme" source <> None then
        match
          (resolve_v1_colors source T.Light, resolve_v1_colors source T.Dark)
        with
        | Ok light, Ok dark ->
            let light_bg = v1_get light "background"
            and dark_bg = v1_get dark "background" in
            if
              light_bg.a > 0 && dark_bg.a > 0 && light_bg = dark_bg
              && detect_mode light = detect_mode dark
            then [ detect_mode light ]
            else [ T.Light; T.Dark ]
        | _ -> [ T.Light; T.Dark ]
      else
        List.filter
          (fun candidate ->
            Json.find (T.mode_to_string candidate) source <> None)
          [ T.Light; T.Dark ]

let supports_mode registry name mode =
  List.mem mode (theme_modes registry name)

let rec resolve ?(new_designs = true) registry name mode =
  (* theme.tsx onError: a malformed/partial custom document is a
     theme error with fallback, never a crash *)
  try resolve_inner ~new_designs registry name mode
  with Not_found -> Error ("Theme not found: " ^ name)

and resolve_inner ~new_designs registry name mode =
  let name = alias_name registry name in
  let custom name = List.assoc_opt name registry.custom in
  match name with
  | "system" -> (
      match registry.system with
      | Some source -> resolve_source ~new_designs ~name source mode
      | None -> (
          match custom "system" with
          | Some source -> resolve_source ~new_designs ~name source mode
          | None -> Ok { (T.opencode mode) with T.name = "system" }))
  | _ -> (
      match custom name with
      | Some source -> resolve_source ~new_designs ~name source mode
      | None -> (
          match name with
          | "opencode" -> Ok (T.opencode mode)
          | "opencode-classic" -> (
              match opencode_classic_document with
              | Some document -> resolve_v2 ~name document mode
              | None -> Error "opencode-classic theme document unavailable")
          | _ -> (
              match builtin_v1 name with
              | Some document -> resolve_v1 ~new_designs ~name document mode
              | None -> Error ("Theme not found: " ^ name))))

(* --- custom theme discovery (discovery.ts) --- *)

let discover_themes directories =
  let read_file path =
    let channel = open_in_bin path in
    let length = in_channel_length channel in
    let content = really_input_string channel length in
    close_in channel;
    content
  in
  (* discovery.ts: only ENOENT (no themes directory) is empty; any
     other readdir/read/parse failure rejects the whole discovery.
     Entries are files or symlinks named *.json, sorted by path. *)
  List.fold_left
    (fun (themes, errors) directory ->
      let theme_directory = Filename.concat directory "themes" in
      let entries, errors =
        try (Array.to_list (Sys.readdir theme_directory), errors)
        with Sys_error message ->
          if Sys.file_exists theme_directory then
            ([], (theme_directory, message) :: errors)
          else ([], errors)
      in
      let files =
        entries
        |> List.filter (fun entry -> Filename.check_suffix entry ".json")
        |> List.map (Filename.concat theme_directory)
        |> List.filter (fun path ->
               try
                 let stats = Unix.lstat path in
                 stats.Unix.st_kind = Unix.S_REG
                 || stats.Unix.st_kind = Unix.S_LNK
               with Unix.Unix_error _ -> false)
        |> List.sort String.compare
      in
      List.fold_left
        (fun (themes, errors) file ->
          let name = Filename.chop_suffix (Filename.basename file) ".json" in
          match
            (try Ok (read_file file)
             with Sys_error message -> Error message)
          with
          | Error message -> (themes, (file, message) :: errors)
          | Ok content -> (
              match Json.parse content with
              | Ok document ->
                  ((name, document) :: List.remove_assoc name themes, errors)
              | Error error ->
                  (themes, (file, Json.error_to_string error) :: errors)))
        (themes, errors) files)
    ([], []) directories
  |> fun (themes, errors) -> (List.rev themes, List.rev errors)

(* util/config-directories.ts configDirectories: the config
   directory, then every ancestor .opencode from the filesystem
   root down to cwd (later directories win in discoverThemes),
   deduplicated. *)
let config_directories ~config ~cwd =
  let cwd =
    if Filename.is_relative cwd then Filename.concat (Sys.getcwd ()) cwd
    else cwd
  in
  let rec ancestors dir acc =
    let parent = Filename.dirname dir in
    if parent = dir then dir :: acc else ancestors parent (dir :: acc)
  in
  let directories =
    config
    :: List.map
         (fun dir -> Filename.concat dir ".opencode")
         (ancestors cwd [])
  in
  List.fold_left
    (fun acc dir -> if List.mem dir acc then acc else acc @ [ dir ])
    [] directories

(* context/theme.tsx syncCustomThemes: discover, then
   setCustomThemes (non-theme documents filtered); a discovery
   failure (unparseable theme file) rejects the whole sync and
   the active theme falls back to opencode with no customs. *)
let discover_registry ~config ~cwd =
  let themes, errors =
    discover_themes (config_directories ~config ~cwd)
  in
  if errors <> [] then (empty_registry, false)
  else (set_custom_themes empty_registry themes, true)

(* --- system theme (system.ts) --- *)

type terminal_colors = {
  default_background : string option;
  default_foreground : string option;
  palette : string option list;
}

let terminal_mode colors =
  match colors.default_background with
  | None -> None
  | Some bg ->
      let color = T.of_hex bg in
      Some (if luminance color > 0.5 then T.Light else T.Dark)

let generate_gray_scale bg is_dark =
  let luminance255 =
    (0.299 *. float_of_int bg.T.r)
    +. (0.587 *. float_of_int bg.g)
    +. (0.114 *. float_of_int bg.b)
  in
  List.init 12 (fun index ->
      let i = index + 1 in
      let factor = float_of_int i /. 12. in
      if is_dark && luminance255 < 10. then
        let gray = int_of_float (Float.floor (factor *. 0.4 *. 255.)) in
        (i, T.rgb gray gray gray)
      else if (not is_dark) && luminance255 > 245. then
        let gray = int_of_float (Float.floor (255. -. (factor *. 0.4 *. 255.))) in
        (i, T.rgb gray gray gray)
      else
        let next =
          if is_dark then luminance255 +. ((255. -. luminance255) *. factor *. 0.4)
          else luminance255 *. (1. -. (factor *. 0.4))
        in
        let ratio = next /. luminance255 in
        let channel value =
          int_of_float
            (Float.floor (clamp (float_of_int value *. ratio) 0. 255.))
        in
        (i, T.rgb (channel bg.r) (channel bg.g) (channel bg.b)))

let generate_muted_text bg is_dark =
  let luminance255 =
    (0.299 *. float_of_int bg.T.r)
    +. (0.587 *. float_of_int bg.g)
    +. (0.114 *. float_of_int bg.b)
  in
  let gray =
    if is_dark then
      if luminance255 < 10. then 180
      else min (int_of_float (Float.floor (160. +. (luminance255 *. 0.3)))) 200
    else if luminance255 > 245. then 75
    else max (int_of_float (Float.floor (100. -. ((255. -. luminance255) *. 0.2)))) 60
  in
  T.rgb gray gray gray

let generate_system colors mode =
  let palette index =
    match List.nth_opt colors.palette index with
    | Some (Some hex) -> T.of_hex hex
    | _ -> ansi_to_rgba index
  in
  let bg =
    match colors.default_background with
    | Some hex -> T.of_hex hex
    | None -> palette 0
  in
  let fg =
    match colors.default_foreground with
    | Some hex -> T.of_hex hex
    | None -> palette 7
  in
  let is_dark = mode = T.Dark in
  let grays = generate_gray_scale bg is_dark in
  let gray i = List.assoc i grays in
  let text_muted = generate_muted_text bg is_dark in
  let red = palette 1 and green = palette 2 and yellow = palette 3
  and blue = palette 4 and magenta = palette 5 and cyan = palette 6
  and red_bright = palette 9 and green_bright = palette 10 in
  let diff_alpha = if is_dark then 0.22 else 0.14 in
  let diff_context_bg = gray 2 in
  let hex color = Json.String (T.to_hex color) in
  let theme =
    [
      ("primary", hex cyan); ("secondary", hex magenta); ("accent", hex cyan);
      ("error", hex red); ("warning", hex yellow); ("success", hex green);
      ("info", hex cyan); ("text", hex fg); ("textMuted", hex text_muted);
      ("selectedListItemText", hex bg);
      ("background", Json.String "transparent");
      ("backgroundPanel", hex (gray 2)); ("backgroundElement", hex (gray 3));
      ("backgroundMenu", hex (gray 3)); ("borderSubtle", hex (gray 6));
      ("border", hex (gray 7)); ("borderActive", hex (gray 8));
      ("diffAdded", hex green); ("diffRemoved", hex red);
      ("diffContext", hex (gray 7)); ("diffHunkHeader", hex (gray 7));
      ("diffHighlightAdded", hex green_bright);
      ("diffHighlightRemoved", hex red_bright);
      ("diffAddedBg", hex (T.tint bg green diff_alpha));
      ("diffRemovedBg", hex (T.tint bg red diff_alpha));
      ("diffContextBg", hex diff_context_bg);
      ("diffLineNumber", hex text_muted);
      ("diffAddedLineNumberBg", hex (T.tint diff_context_bg green diff_alpha));
      ("diffRemovedLineNumberBg", hex (T.tint diff_context_bg red diff_alpha));
      ("markdownText", hex fg); ("markdownHeading", hex fg);
      ("markdownLink", hex blue); ("markdownLinkText", hex cyan);
      ("markdownCode", hex green); ("markdownBlockQuote", hex yellow);
      ("markdownEmph", hex yellow); ("markdownStrong", hex fg);
      ("markdownHorizontalRule", hex (gray 7)); ("markdownListItem", hex blue);
      ("markdownListEnumeration", hex cyan); ("markdownImage", hex blue);
      ("markdownImageText", hex cyan); ("markdownCodeBlock", hex fg);
      ("syntaxComment", hex text_muted); ("syntaxKeyword", hex magenta);
      ("syntaxFunction", hex blue); ("syntaxVariable", hex fg);
      ("syntaxString", hex green); ("syntaxNumber", hex yellow);
      ("syntaxType", hex cyan); ("syntaxOperator", hex cyan);
      ("syntaxPunctuation", hex fg);
    ]
  in
  Json.Object [ ("theme", Json.Object theme) ]

(* --- config selection (context/theme.tsx) --- *)

type config = { name : string option; mode : string option }

(* mode lock dark/light wins; else renderer/terminal mode; else dark *)
let select_mode config ~terminal =
  match config.mode with
  | Some "dark" -> T.Dark
  | Some "light" -> T.Light
  | _ -> Option.value terminal ~default:T.Dark

let select_name config =
  match config.name with Some name when name <> "" -> name | _ -> "opencode"

let resolve_configured ?(new_designs = true) registry config ~terminal =
  resolve ~new_designs registry (select_name config)
    (select_mode config ~terminal)
