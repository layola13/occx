(* Theme/status-line style + theme picker surface.
   Upstream: bottom_pane/status_line_style.rs (12 residual
   declarations), ui_tree/theme.rs (12) and theme_picker.rs (11)
   non-test bodies at 52baeae.  Colors are explicit variants;
   theme-scope resolution is a host resolver.  ococ overlap:
   tui_message style/theme shapes registered only; accent scopes,
   softening math, badge tint and preview rows are codex surface. *)

type color =
  | Reset | Black | Red | Green | Yellow | Blue | Magenta | Cyan | Gray
  | Dark_gray | Light_red | Light_green | Light_yellow | Light_blue
  | Light_magenta | Light_cyan | White | Indexed of int
  | Rgb of int * int * int

type style = {
  fg : color option;
  bg : color option;
  bold : bool;
  underlined : bool;
  dim : bool;
}

let style_default =
  { fg = None; bg = None; bold = false; underlined = false; dim = false }

let secondary_text_style = { style_default with dim = true }

(* ---- bottom_pane/status_line_style.rs ---- *)

let status_line_separator = " \xc2\xb7 "
let status_line_color_saturation_percent = 85
let status_line_color_brightness_percent = 100

type status_line_accent =
  | Accent_model | Accent_path | Accent_branch | Accent_state
  | Accent_usage | Accent_limit | Accent_metadata | Accent_mode
  | Accent_thread | Accent_progress

let status_line_accent_serde_name = function
  | Accent_model -> "status-model" | Accent_path -> "status-path"
  | Accent_branch -> "status-branch" | Accent_state -> "status-state"
  | Accent_usage -> "status-usage" | Accent_limit -> "status-limit"
  | Accent_metadata -> "status-metadata" | Accent_mode -> "status-mode"
  | Accent_thread -> "status-thread" | Accent_progress -> "status-progress"

type status_line_item =
  | Model_name | Model_with_reasoning | Provider | Reasoning | Current_dir
  | Project_root | Git_branch | Pull_request_number | Branch_changes | Status
  | Context_remaining | Context_used | Context_window_size | Used_tokens
  | Total_input_tokens | Total_output_tokens | Thread_credits
  | Estimated_thread_cost | Five_hour_limit | Weekly_limit | Codex_version
  | Hostname | Session_id | Profile | Fast_mode | Daybreak | Raw_output
  | Permissions | Approval_mode | Thread_name | Thread_title
  | Workspace_headline | Task_progress

let for_item = function
  | Model_name | Model_with_reasoning | Provider | Reasoning -> Accent_model
  | Current_dir | Project_root -> Accent_path
  | Git_branch | Pull_request_number | Branch_changes -> Accent_branch
  | Status -> Accent_state
  | Context_remaining | Context_used | Context_window_size | Used_tokens
  | Total_input_tokens | Total_output_tokens | Thread_credits
  | Estimated_thread_cost -> Accent_usage
  | Five_hour_limit | Weekly_limit -> Accent_limit
  | Codex_version | Hostname | Session_id | Profile -> Accent_metadata
  | Fast_mode | Daybreak | Raw_output | Permissions | Approval_mode ->
      Accent_mode
  | Thread_name | Thread_title | Workspace_headline -> Accent_thread
  | Task_progress -> Accent_progress

let accent_scopes = function
  | Accent_model -> [ "entity.name.type"; "support.type"; "variable" ]
  | Accent_path -> [ "string"; "markup.underline.link" ]
  | Accent_branch -> [ "entity.name.function"; "entity.name.tag" ]
  | Accent_state -> [ "keyword.control"; "keyword" ]
  | Accent_usage -> [ "constant.numeric"; "constant" ]
  | Accent_limit -> [ "constant.language"; "storage.type" ]
  | Accent_metadata -> [ "comment"; "constant.other" ]
  | Accent_mode -> [ "storage.modifier"; "keyword.operator" ]
  | Accent_thread -> [ "markup.heading"; "entity.name.section" ]
  | Accent_progress -> [ "markup.inserted"; "constant.numeric" ]

let fallback_color = function
  | Accent_model | Accent_state | Accent_metadata | Accent_mode -> Cyan
  | Accent_path | Accent_usage | Accent_progress -> Green
  | Accent_branch | Accent_limit | Accent_thread -> Magenta

let weighted_luma r g b = (77 * r + 150 * g + 29 * b) / 256

let soften_rgb_channel channel luma =
  let softened =
    (channel * status_line_color_saturation_percent
     + luma * (100 - status_line_color_saturation_percent) + 50) / 100
  in
  (softened * status_line_color_brightness_percent + 50) / 100

let soften_status_line_color = function
  | Rgb (r, g, b) ->
      let luma = weighted_luma r g b in
      Rgb (soften_rgb_channel r luma, soften_rgb_channel g luma,
           soften_rgb_channel b luma)
  | Light_red -> Red | Light_green -> Green | Light_yellow -> Yellow
  | Light_blue -> Blue | Light_magenta -> Magenta | Light_cyan -> Cyan
  | White -> Gray
  | (Reset | Black | Red | Green | Yellow | Blue | Magenta | Cyan | Gray
    | Dark_gray | Indexed _) as color -> color

let soften_status_line_style style =
  match style.fg with
  | Some fg -> { style with fg = Some (soften_status_line_color fg) }
  | None -> style

type status_span = {
  text : string;
  span_style : style;
  link : string option;
}

let strip_control text =
  let buf = Buffer.create (String.length text) in
  String.iter
    (fun ch -> if Char.code ch >= 0x20 && Char.code ch <> 0x7f then
        Buffer.add_char buf ch)
    text;
  Buffer.contents buf

type color_level = Level_unknown | Level_ansi16 | Level_full

(* status_line_from_segments_with_resolver *)
let status_line_from_segments_with_resolver segments ~use_theme_colors
    ~thread_id ~thread_color ~pull_request_url ~theme_style_for_accent
    ~color_level ~readable_color_on =
  let spans =
    List.fold_left
      (fun acc (item, raw_text) ->
        let text = strip_control raw_text in
        let acc =
          if acc = [] then acc
          else
            acc
            @ [ { text = status_line_separator;
                  span_style = secondary_text_style; link = None } ]
        in
        let style =
          if use_theme_colors
             && (item = Thread_name || item = Thread_title)
             && thread_id <> None
          then
            { style_default with
              fg = Some (thread_color (Option.get thread_id)) }
          else if use_theme_colors then
            let accent = for_item item in
            soften_status_line_style
              (match theme_style_for_accent accent with
               | Some style -> style
               | None ->
                   { style_default with fg = Some (fallback_color accent) })
          else secondary_text_style
        in
        let style =
          if use_theme_colors then
            let foreground = Option.value style.fg ~default:Reset in
            let limited =
              match foreground with
              | Rgb _ -> true
              | Indexed n -> n >= 16
              | _ -> false
            in
            if color_level = Level_ansi16 && limited then
              { style with fg = Some (fallback_color (for_item item)) }
            else { style with fg = Some (readable_color_on foreground) }
          else style
        in
        let span =
          if item = Pull_request_number then
            { text; span_style = { style with underlined = true };
              link = pull_request_url }
          else { text; span_style = style; link = None }
        in
        acc @ [ span ])
      [] segments
  in
  if spans = [] then None else Some spans

let status_line_from_segments segments ~use_theme_colors ~thread_id
    ~thread_color ~pull_request_url ~foreground_style_for_scopes
    ~color_level ~readable_color_on =
  status_line_from_segments_with_resolver segments ~use_theme_colors
    ~thread_id ~thread_color ~pull_request_url
    ~theme_style_for_accent:(fun accent ->
      foreground_style_for_scopes (accent_scopes accent))
    ~color_level ~readable_color_on

(* ---- ui_tree/theme.rs ---- *)

type badge_color = Badge_secondary | Badge_info | Badge_success
  | Badge_warning | Badge_danger

type render_theme = {
  theme_name : string;
  highlighter_ready : bool;
  inline_code : (color * color) option;
  resolved : (string * color) list;
  badges : ((badge_color * color option) * style) list;
}

let render_theme_new theme_name =
  { theme_name; highlighter_ready = false; inline_code = None;
    resolved = []; badges = [] }

let highlighter theme = { theme with highlighter_ready = true }

let terminal_color ~color_level color fallback =
  match color with
  | None -> fallback
  | Some (Rgb _ | Indexed _) as some
    when color_level = Level_ansi16 || color_level = Level_unknown ->
      (match some with
       | Some (Indexed n) when n < 16 -> Option.get some
       | _ -> fallback)
  | Some color -> color

(* inline_code_style: host supplies the cached (fg, bg) pair and the
   readable-color adjustment. *)
let inline_code_style ~cached_fg ~cached_bg ~readable_color_on style =
  let bg = Option.value style.bg ~default:cached_bg in
  if style.fg <> None then { style with bg = Some bg }
  else
    let fg = readable_color_on cached_fg bg in
    if fg = bg then
      { style with fg = Some Reset; bg = Some Reset }
    else { style with fg = Some fg; bg = Some bg }

let badge_scopes = function
  | Badge_secondary -> [ "codex.secondary" ]
  | Badge_info -> [ "codex.info"; "token.info-token" ]
  | Badge_success -> [ "codex.success"; "markup.inserted.diff" ]
  | Badge_warning ->
      [ "codex.warning"; "token.warn-token"; "markup.changed.diff" ]
  | Badge_danger ->
      [ "codex.danger"; "token.error-token"; "markup.deleted.diff" ]

(* semantic_foreground: [scoped] is the theme-scope result (Reset when
   unmatched); fallbacks resolve Primary/Accent or status tones. *)
let semantic_foreground role ~scoped ~primary ~accent ~secondary_fg
    ~accent_color ~success_fg ~warning_fg ~danger_fg =
  if scoped <> Reset then scoped
  else
    match role with
    | Badge_secondary -> if primary = Reset then secondary_fg else primary
    | Badge_info -> if accent = Reset then accent_color else accent
    | Badge_success -> success_fg
    | Badge_warning -> warning_fg
    | Badge_danger -> danger_fg

let badge_tint_alpha = 0.15

let blend (r1, g1, b1) (r2, g2, b2) alpha =
  let mix a b =
    int_of_float
      (float_of_int a *. alpha +. float_of_int b *. (1.0 -. alpha) +. 0.5)
  in
  (mix r1 r2, mix g1 g2, mix b1 b2)

(* resolve_badge_style *)
let resolve_badge_style ~color_level ~fg ~tint ~surface ~readable_color_on =
  let base =
    { style_default with fg = Some Reset; bg = Some Reset }
  in
  if color_level = Level_unknown then base
  else
    match tint with
    | None -> { base with fg = Some fg }
    | Some tint_rgb ->
        (match surface with
         | None -> base
         | Some surface_rgb ->
             let bg_rgb = blend tint_rgb surface_rgb badge_tint_alpha in
             let br, bgc, bb = bg_rgb in
             let bg = Rgb (br, bgc, bb) in
             { base with fg = Some (readable_color_on fg bg); bg = Some bg })

let badge_style theme role parent ~compute =
  match List.assoc_opt (role, parent) theme.badges with
  | Some style -> (theme, style)
  | None ->
      let style = compute role parent in
      ({ theme with badges = ((role, parent), style) :: theme.badges }, style)

type hex_rgb = int * int * int

let invalid_hex_rgb = "expected #RRGGBB"

let hex_rgb_try_from source =
  let hex_value ch =
    if ch >= '0' && ch <= '9' then Some (Char.code ch - Char.code '0')
    else if ch >= 'a' && ch <= 'f' then Some (Char.code ch - Char.code 'a' + 10)
    else if ch >= 'A' && ch <= 'F' then Some (Char.code ch - Char.code 'A' + 10)
    else None
  in
  if String.length source <> 7 || source.[0] <> '#' then
    Error invalid_hex_rgb
  else
    let pair i =
      match (hex_value source.[i], hex_value source.[i + 1]) with
      | Some hi, Some lo -> Some (hi * 16 + lo)
      | _ -> None
    in
    match (pair 1, pair 3, pair 5) with
    | Some r, Some g, Some b -> Ok (r, g, b)
    | _ -> Error invalid_hex_rgb

let try_from = hex_rgb_try_from

let hex_rgb_to_string (r, g, b) = Printf.sprintf "#%02x%02x%02x" r g b

type text_weight = Weight_normal | Weight_bold

let text_weight_name = function
  | Weight_normal -> "normal" | Weight_bold -> "bold"

(* ---- theme_picker.rs ---- *)

type preview_diff_kind = Preview_context | Preview_added | Preview_removed

type preview_row = {
  line_no : int;
  kind : preview_diff_kind;
  code : string;
}

let narrow_preview_rows =
  [ { line_no = 12; kind = Preview_context;
      code = "fn greet(name: &str) -> String {" };
    { line_no = 13; kind = Preview_removed;
      code = "    format!(\"Hello, {}!\", name)" };
    { line_no = 13; kind = Preview_added;
      code = "    format!(\"Hello, {name}!\")" };
    { line_no = 14; kind = Preview_context; code = "}" } ]

let wide_preview_rows =
  [ { line_no = 31; kind = Preview_context;
      code = "fn summarize(users: &[User]) -> String {" };
    { line_no = 32; kind = Preview_removed;
      code = "    let active = users.iter().filter(|u| u.is_active).count();" };
    { line_no = 32; kind = Preview_added;
      code = "    let active = users.iter().filter(|u| u.is_active()).count();" };
    { line_no = 33; kind = Preview_context;
      code = "    let names: Vec<&str> = users.iter().map(User::name).take(3).collect();" };
    { line_no = 34; kind = Preview_removed;
      code = "    format!(\"{} active: {}\", active, names.join(\", \"))" };
    { line_no = 34; kind = Preview_added;
      code = "    format!(\"{active} active users: {}\", names.join(\", \"))" };
    { line_no = 35; kind = Preview_added; code = "        .trim()" };
    { line_no = 36; kind = Preview_context; code = "}" } ]

let wide_preview_min_width = 44
let wide_preview_left_inset = 2
let preview_frame_padding = 1
let preview_fallback_subtitle = "Move up/down to live preview themes"

type theme_preview_wide_renderable = Theme_preview_wide_renderable
type theme_preview_narrow_renderable = Theme_preview_narrow_renderable

let wide_preview_desired_height Theme_preview_wide_renderable = max_int
let narrow_preview_desired_height Theme_preview_narrow_renderable =
  List.length narrow_preview_rows

type diff_line_type = Diff_context | Diff_insert | Diff_delete

let preview_diff_line_type = function
  | Preview_context -> Diff_context
  | Preview_added -> Diff_insert
  | Preview_removed -> Diff_delete

let centered_offset available content min_frame =
  let free = max 0 (available - content) in
  let frame = if free >= min_frame * 2 then min_frame else 0 in
  frame + max 0 (free - frame * 2) / 2

(* subtitle_available_width: host layout widths supplied. *)
let subtitle_available_width ~terminal_width ~popup_content_width
    ~side_by_side_list_width =
  let width = Option.value terminal_width ~default:80 in
  let content_width = popup_content_width width in
  match side_by_side_list_width content_width with
  | Some list_width -> list_width
  | None -> content_width

let theme_picker_subtitle ~themes_dir_display ~available_width =
  match themes_dir_display with
  | Some path when String.length path > 0 && path.[0] = '~' ->
      let subtitle =
        Printf.sprintf
          "Custom .tmTheme files can be added to the %s directory." path
      in
      if String.length subtitle <= available_width then subtitle
      else preview_fallback_subtitle
  | _ -> preview_fallback_subtitle

type theme_entry = { entry_name : string; is_custom : bool }

type theme_picker_item = {
  display_name : string;
  is_current : bool;
  dismiss_on_select : bool;
  search_value : string option;
  selected_event : string;
}

type theme_picker_params = {
  title : string;
  subtitle : string;
  items : theme_picker_item list;
  is_searchable : bool;
  search_placeholder : string;
  initial_selected_idx : int option;
  side_content_min_width : int;
  preserve_side_content_bg : bool;
  allow_input_when_disconnected : bool;
}

let build_theme_picker_params ~current_name ~entries ~configured_name
    ~subtitle =
  let effective_name =
    match current_name with
    | Some name
      when List.exists (fun e -> e.entry_name = name) entries -> name
    | _ -> configured_name
  in
  let initial = ref None in
  let items =
    List.mapi
      (fun idx entry ->
        let is_current = entry.entry_name = effective_name in
        if is_current then initial := Some idx;
        { display_name =
            (if entry.is_custom then entry.entry_name ^ " (custom)"
             else entry.entry_name);
          is_current; dismiss_on_select = true;
          search_value = Some entry.entry_name;
          selected_event = "SyntaxThemeSelected:" ^ entry.entry_name })
      entries
  in
  { title = "Select Syntax Theme"; subtitle; items; is_searchable = true;
    search_placeholder = "Type to filter themes...";
    initial_selected_idx = !initial;
    side_content_min_width = wide_preview_min_width;
    preserve_side_content_bg = true; allow_input_when_disconnected = true }
