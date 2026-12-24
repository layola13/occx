(* Resume picker toolbar, session rows, footer parts and
   transcript preview rendering.
   Upstream: resume_picker.rs lines 2747-4124 (42
   residual declarations) at 52baeae.  Lines are
   (text, style) span lists; width is display columns
   supplied by the host measure (byte length default).
   ococ overlap: lib/tui_dialog picker rows, mini
   session list; column geometry is codex. *)

module Surface = Codex_resume_picker_surface
module State = Codex_resume_picker_run_state

type span = { text : string; style : string }
type line = span list

let span text style = { text; style }
let line_width line =
  List.fold_left (fun acc s -> acc + String.length s.text) 0 line

let toolbar_value label active focused =
  span
    (" " ^ label ^ " ")
    (if active then
       if focused then "active_tab" else "user_message_bold"
     else "secondary")

let filter_mode_label = function
  | Surface.Cwd -> "Cwd"
  | Surface.Repo -> "Repo"
  | Surface.All -> "All"

let filter_control_spans state compact =
  let focused = state.State.toolbar_focus = Surface.Filter in
  if compact || state.State.filter_cwd = None then
    [ span "Filter:" "secondary";
      toolbar_value (filter_mode_label state.State.filter_mode) true
        focused ]
  else
    [ span "Filter: " "secondary";
      toolbar_value "Cwd" (state.State.filter_mode = Surface.Cwd)
        focused ]
    @ (if state.State.repo_filter_available then
         [ toolbar_value "Repo"
             (state.State.filter_mode = Surface.Repo) focused ]
       else [])
    @ [ toolbar_value "All" (state.State.filter_mode = Surface.All)
          focused ]

let sort_control_spans state compact =
  let focused = state.State.toolbar_focus = Surface.Sort in
  if compact then
    [ span "Sort:" "secondary";
      toolbar_value (State.sort_key_label state.State.sort_key) true
        focused ]
  else
    [ span "Sort: " "secondary";
      toolbar_value
        (State.sort_key_label State.Updated_at)
        (state.State.sort_key = State.Updated_at) focused;
      toolbar_value
        (State.sort_key_label State.Created_at)
        (state.State.sort_key = State.Created_at) focused ]

let toolbar_line state compact =
  let separator =
    if compact && state.State.action = Surface.Resume_action then " "
    else "   "
  in
  filter_control_spans state compact
  @ [ span separator "secondary" ]
  @ (if state.State.action = Surface.Resume_action then
       let focused = state.State.toolbar_focus = Surface.Status in
       (if compact then
          [ toolbar_value
              (match state.State.status with
               | Surface.Active -> "Active"
               | Surface.Archived -> "Archived")
              true focused ]
        else
          [ span "Status: " "secondary";
            toolbar_value "Active"
              (state.State.status = Surface.Active) focused;
            toolbar_value "Archived"
              (state.State.status = Surface.Archived) focused ])
       @ [ span separator "secondary" ]
     else [])
  @ sort_control_spans state compact

let toolbar_for_width state width =
  let full = toolbar_line state false in
  if line_width full <= width then full
  else
    let compact = toolbar_line state true in
    if line_width compact <= width then compact
    else
      (* Keep the arrow-key control visible. *)
      match state.State.toolbar_focus with
      | Surface.Filter -> filter_control_spans state true
      | Surface.Sort -> sort_control_spans state true
      | Surface.Status ->
          [ span "Status:" "secondary";
            toolbar_value
              (match state.State.status with
               | Surface.Active -> "Active"
               | Surface.Archived -> "Archived")
              true true ]

let more_line label = [ span label "accent" ]

(* ---- row styles ---- *)

let selected_session_style = "selection"
let dense_selected_style () = selected_session_style

let dense_row_background_style selected ~default_bg ~is_light =
  match default_bg with
  | None -> "default"
  | Some _ ->
      let alpha =
        if is_light then if selected then 0.12 else 0.04
        else if selected then 0.12 else 0.055
      in
      Printf.sprintf "blend:%s:%.3f"
        (if is_light then "black" else "white") alpha

let dense_zebra_style ~default_bg ~is_light =
  dense_row_background_style false ~default_bg ~is_light

let selection_marker is_selected is_expanded =
  match (is_selected, is_expanded) with
  | true, true -> span "⌄ " "selection_bold"
  | true, false -> span "› " "selection"
  | false, _ -> span "  " "default"

let session_title_span title thread_id use_theme_colors is_selected =
  let style =
    if use_theme_colors && thread_id <> None then "thread_color"
    else "default"
  in
  span title (if is_selected then style ^ "_bold" else style)

let apply_line_background line style width =
  let padding = max 0 (width - line_width line) in
  let line =
    if padding > 0 then
      line @ [ span (String.make padding ' ') style ]
    else line
  in
  List.map
    (fun s ->
      { s with
        style =
          (if style = "reversed" then "reversed"
           else s.style ^ "|on:" ^ style) })
    line

let apply_session_row_background lines style width =
  List.map (fun line -> apply_line_background line style width) lines

let pad_dense_column text width =
  text ^ String.make (max 0 (width - String.length text)) ' '

let dense_column_text text width =
  pad_dense_column (Surface.truncate_text text (max 0 (width - 1))) width

type dense_columns = { date_width : int; title_width : int }

let dense_columns width =
  { date_width = Surface.session_meta_date_width;
    title_width = max 0 (width - Surface.session_meta_date_width) }

type dense_summary_input = {
  unread : bool;
  thread_id : string option;
  use_theme_colors : bool;
  marker : span;
  date : string;
  title : string;
  label_render : string -> int -> string;
  is_selected : bool;
  is_zebra : bool;
  width : int;
}

(* Unread dot spliced before the title after background
   painting, so contrast adjustment preserves it. *)
let session_summary_line prefix title unread row_style width =
  let title_index = List.length prefix in
  let line =
    apply_line_background (prefix @ [ title ]) row_style
      (width - if unread then 2 else 0)
  in
  if not unread then line
  else
    let rec insert i = function
      | [] -> [ span "●" "task_marker"; span " " "default" ]
      | s :: rest ->
          if i = title_index then
            span "●" "task_marker" :: span " " "default" :: s :: rest
          else s :: insert (i + 1) rest
    in
    insert 0 line

let dense_summary_line input ~default_bg ~is_light =
  let row_style =
    if input.is_selected then dense_selected_style ()
    else if input.is_zebra then dense_zebra_style ~default_bg ~is_light
    else "default"
  in
  let available =
    max 0 (input.width - String.length input.marker.text)
  in
  let columns = dense_columns available in
  let title_width =
    max 0 (columns.title_width - if input.unread then 2 else 0)
  in
  let title =
    input.label_render input.title (max 0 (title_width - 1))
  in
  let title = pad_dense_column title title_width in
  let title =
    session_title_span title input.thread_id input.use_theme_colors
      input.is_selected
  in
  session_summary_line
    [ input.marker;
      span (dense_column_text input.date columns.date_width) "secondary" ]
    title input.unread row_style input.width

(* ---- footer parts ---- *)

type footer_part =
  | Date_part of string
  | Branch_part of string option
  | Cwd_part of string option

let footer_part_text = function
  | Date_part text -> text
  | Branch_part (Some text) | Cwd_part (Some text) -> text
  | Branch_part None -> "no branch"
  | Cwd_part None -> "no cwd"

let footer_part_prefix = function
  | Date_part _ -> None
  | Branch_part _ -> Some Surface.session_meta_branch_icon
  | Cwd_part _ -> Some Surface.session_meta_cwd_icon

let cwd_column_width width =
  let available =
    max 0
      (width
       - (Surface.session_meta_indent_width
          + Surface.session_meta_date_width
          + 2 * Surface.session_meta_field_gap_width))
  in
  max Surface.session_meta_min_cwd_width
    (min Surface.session_meta_max_cwd_width (available / 2))

let footer_part_width part padded cwd_width =
  let prefix_width =
    match footer_part_prefix part with
    | Some prefix -> String.length prefix
    | None -> 0
  in
  let prefix_gap =
    if footer_part_prefix part <> None && footer_part_text part <> ""
    then 1
    else 0
  in
  let actual =
    prefix_width + prefix_gap + String.length (footer_part_text part)
  in
  match part with
  | Date_part _ when padded ->
      max Surface.session_meta_date_width actual
  | Cwd_part _ when padded -> cwd_width
  | _ -> actual

let footer_parts_width parts cwd_width =
  Surface.session_meta_indent_width
  + snd
      (List.fold_left
         (fun (idx, acc) part ->
           ( idx + 1,
             acc
             + footer_part_width part (idx + 1 < List.length parts)
                 cwd_width ))
         (0, 0) parts)

let push_footer_part spans part target_width available_width =
  let text = footer_part_text part in
  match footer_part_prefix part with
  | None ->
      let text = Surface.truncate_text text available_width in
      spans := !spans @ [ span text "secondary" ];
      String.length text
  | Some prefix ->
      let prefix_width = String.length prefix in
      if available_width <= prefix_width then begin
        let prefix = Surface.truncate_text prefix available_width in
        spans := !spans @ [ span prefix "secondary" ];
        String.length prefix
      end
      else begin
        spans := !spans @ [ span prefix "secondary" ];
        let used = ref prefix_width in
        if text <> "" && !used < available_width then begin
          spans := !spans @ [ span " " "secondary" ];
          incr used
        end;
        let text_width =
          min
            (max 0
               (Option.value target_width ~default:available_width
                - !used))
            (max 0 (available_width - !used))
        in
        let text = Surface.truncate_text text text_width in
        let style =
          match part with
          | Branch_part None | Cwd_part None -> "secondary_italic"
          | _ -> "secondary"
        in
        spans := !spans @ [ span text style ];
        !used + String.length text
      end

let footer_line parts width cwd_width =
  let spans = ref [ span "  " "default" ] in
  let remaining =
    ref (max 0 (width - Surface.session_meta_indent_width))
  in
  let count = List.length parts in
  List.iteri
    (fun idx part ->
      if idx > 0 then begin
        let gap =
          min Surface.session_meta_field_gap_width !remaining
        in
        if gap > 0 then begin
          spans := !spans @ [ span (String.make gap ' ') "secondary" ];
          remaining := !remaining - gap
        end
      end;
      let padded = idx + 1 < count in
      let target_width =
        match part with
        | Date_part _ when padded ->
            Some Surface.session_meta_date_width
        | Cwd_part _ when padded -> Some cwd_width
        | _ -> None
      in
      let used =
        push_footer_part spans part target_width !remaining
      in
      remaining := max 0 (!remaining - used);
      match target_width with
      | Some target ->
          let padding = max 0 (target - used) in
          if padding > 0 then begin
            spans :=
              !spans @ [ span (String.make padding ' ') "secondary" ];
            remaining := max 0 (!remaining - padding)
          end
      | None -> ())
    parts;
  !spans

let pack_footer_parts parts width =
  if width <= Surface.session_meta_indent_width then []
  else
    let cwd_width = cwd_column_width width in
    if footer_parts_width parts cwd_width <= width then
      [ footer_line parts width cwd_width ]
    else
      let lines = ref [] in
      let current = ref [] in
      List.iter
        (fun part ->
          let candidate = !current @ [ part ] in
          if
            List.length candidate > 1
            && footer_parts_width candidate cwd_width > width
          then begin
            let previous =
              List.filteri
                (fun i _ -> i < List.length candidate - 1)
                candidate
            in
            lines := !lines @ [ footer_line previous width cwd_width ];
            current := [ part ]
          end
          else current := candidate)
        parts;
      if !current <> [] then
        lines := !lines @ [ footer_line !current width cwd_width ];
      !lines

let render_footer_lines sort_key created updated branch cwd show_cwd
    width =
  let date =
    match sort_key with
    | State.Created_at -> created
    | State.Updated_at | State.Recency_at | State.Section_position ->
        updated
  in
  let parts =
    [ Date_part date ]
    @ (if show_cwd then [ Cwd_part cwd ] else [])
    @ [ Branch_part branch ]
  in
  pack_footer_parts parts width

(* ---- expanded / preview lines ---- *)

let label_width = 10

let expanded_detail_line_with label width render_value =
  let value_width =
    max 1 (width - (String.length "  │ " + label_width + 2))
  in
  [ span "  │ " "secondary";
    span (pad_dense_column label label_width) "secondary";
    span "  " "secondary";
    span (render_value value_width) "default" ]

let expanded_detail_line label value width =
  expanded_detail_line_with label width (fun value_width ->
      Surface.truncate_text value value_width)

let conversation_assistant_style () = "secondary"
let conversation_user_style () = "readable_italic"

let connector_style_from_content style =
  (* fg/bg only, modifiers dropped *)
  match String.index_opt style '|' with
  | Some i -> String.sub style 0 i
  | None -> style

let transcript_prefix_style line =
  let style =
    match
      List.find_opt
        (fun s -> Surface.trim s.text <> "")
        line
    with
    | Some s -> s.style
    | None -> "default"
  in
  connector_style_from_content style

let prefix_transcript_line prefix line =
  span prefix (transcript_prefix_style line) :: line

let conversation_content_line line style =
  List.map (fun s -> { s with style = s.style ^ "|" ^ style }) line

let render_transcript_content_lines (preview : State.transcript_preview_line)
    width ~render_assistant ~wrap_lines =
  let content_width = max 1 (width - 4) in
  let lines =
    match preview.State.speaker with
    | State.User ->
        [ conversation_content_line
            [ span preview.State.text "default" ]
            (conversation_user_style ()) ]
    | State.Assistant ->
        List.map
          (fun line ->
            conversation_content_line line
              (conversation_assistant_style ()))
          (render_assistant preview.State.text)
  in
  wrap_lines lines content_width

let render_conversation_preview_lines lines width ~render_assistant
    ~wrap_lines =
  if lines = [] then
    [ [ span "  └ " "secondary";
        span "No transcript preview available" "secondary_italic" ] ]
  else
    let rendered =
      List.concat_map
        (fun line ->
          render_transcript_content_lines line width ~render_assistant
            ~wrap_lines)
        lines
    in
    let total = List.length rendered in
    List.mapi
      (fun idx line ->
        prefix_transcript_line
          (if idx + 1 = total then "  └ " else "  │ ")
          line)
      rendered

let render_expanded_session_details state (row : Surface.thread_row)
    width ~now ~clock_format ~label_render ~format_directory =
  let reference =
    Option.value state.State.relative_time_reference ~default:now
  in
  let session =
    match (row.Surface.thread_name, row.Surface.thread_id) with
    | Some name, Some id -> name ^ " (" ^ id ^ ")"
    | Some name, None -> name
    | None, Some id -> id
    | None, None -> "-"
  in
  let directory =
    match row.Surface.cwd with
    | Some cwd -> format_directory cwd
    | None -> "-"
  in
  let branch =
    Surface.session_meta_branch_icon ^ " "
    ^ Option.value row.Surface.git_branch ~default:"no branch"
  in
  let time_line label ts =
    match ts with
    | None -> expanded_detail_line label "-" width
    | Some ts ->
        expanded_detail_line label
          (Surface.format_relative_time_long reference ts ^ " · "
           ^ Surface.format_timestamp ts clock_format)
          width
  in
  [ expanded_detail_line_with "Session:" width (fun value_width ->
        label_render session value_width);
    time_line "Created:" row.Surface.created_at;
    time_line "Updated:"
      (match row.Surface.updated_at with
       | Some _ as updated -> updated
       | None -> row.Surface.created_at);
    expanded_detail_line "Directory:" directory width;
    expanded_detail_line "Branch:" branch width;
    [ span "  │" "secondary" ];
    [ span "  │ " "secondary"; span "Conversation:" "secondary" ] ]

let render_transcript_preview_lines state (row : Surface.thread_row)
    width ~now ~clock_format ~label_render ~format_directory
    ~render_assistant ~wrap_lines =
  let details =
    render_expanded_session_details state row width ~now ~clock_format
      ~label_render ~format_directory
  in
  match row.Surface.thread_id with
  | None -> details
  | Some thread_id ->
      let key =
        ( Option.value row.Surface.backend_id
            ~default:state.State.backend_id,
          thread_id )
      in
      let preview_lines =
        match List.assoc_opt key state.State.transcript_previews with
        | Some State.Preview_loading ->
            [ [ span "  │ " "secondary";
                span "Loading recent transcript..." "secondary_italic" ] ]
        | Some State.Preview_failed ->
            [ [ span "  │ " "secondary";
                span "Could not load transcript preview"
                  "failure_italic" ] ]
        | Some (State.Preview_loaded lines) ->
            render_conversation_preview_lines lines width
              ~render_assistant ~wrap_lines
        | None -> []
      in
      details @ preview_lines

(* ---- session rows ---- *)

let unread_of state (row : Surface.thread_row) =
  match row.Surface.thread_id with
  | None -> false
  | Some thread_id ->
      List.mem_assoc
        ( Option.value row.Surface.backend_id
            ~default:state.State.backend_id,
          thread_id )
        state.State.unread

let render_comfortable_session_lines state (row : Surface.thread_row)
    is_selected is_expanded is_zebra width ~now ~clock_format
    ~label_render ~format_directory ~render_assistant ~wrap_lines
    ~default_bg ~is_light =
  let row_style =
    if is_selected then dense_selected_style ()
    else if is_zebra then dense_zebra_style ~default_bg ~is_light
    else "default"
  in
  let marker = selection_marker is_selected is_expanded in
  let unread = unread_of state row in
  let title =
    label_render (State.display_preview row)
      (max 0
         (width - String.length marker.text
          - if unread then 2 else 0))
  in
  let title =
    session_title_span title row.Surface.thread_id
      state.State.use_theme_colors is_selected
  in
  let lines =
    [ session_summary_line [ marker ] title unread row_style width ]
  in
  if is_expanded then
    lines
    @ render_transcript_preview_lines state row width ~now
        ~clock_format ~label_render ~format_directory
        ~render_assistant ~wrap_lines
  else
    let reference =
      Option.value state.State.relative_time_reference ~default:now
    in
    let created =
      Surface.format_relative_time reference row.Surface.created_at
    in
    let updated =
      Surface.format_relative_time reference
        (match row.Surface.updated_at with
         | Some _ as updated -> updated
         | None -> row.Surface.created_at)
    in
    let cwd = Option.map format_directory row.Surface.cwd in
    let show_cwd =
      state.State.filter_mode = Surface.All
      || (match (row.Surface.cwd, state.State.local_filter_cwd) with
          | Some row_cwd, Some filter_cwd ->
              not (Surface.paths_match row_cwd filter_cwd)
          | _ -> false)
    in
    let footer =
      render_footer_lines state.State.sort_key created updated
        row.Surface.git_branch cwd show_cwd width
    in
    lines @ apply_session_row_background footer row_style width

let render_dense_session_lines state (row : Surface.thread_row)
    is_selected is_expanded is_zebra width ~now ~clock_format
    ~label_render ~format_directory ~render_assistant ~wrap_lines
    ~default_bg ~is_light =
  let marker = selection_marker is_selected is_expanded in
  let reference =
    Option.value state.State.relative_time_reference ~default:now
  in
  let created =
    Surface.format_relative_time reference row.Surface.created_at
  in
  let updated =
    Surface.format_relative_time reference
      (match row.Surface.updated_at with
       | Some _ as updated -> updated
       | None -> row.Surface.created_at)
  in
  let date =
    match state.State.sort_key with
    | State.Created_at -> created
    | State.Updated_at | State.Recency_at | State.Section_position ->
        updated
  in
  let lines =
    [ dense_summary_line
        { unread = unread_of state row;
          thread_id = row.Surface.thread_id;
          use_theme_colors = state.State.use_theme_colors; marker; date;
          title = State.display_preview row; label_render; is_selected;
          is_zebra; width }
        ~default_bg ~is_light ]
  in
  if is_expanded then
    lines
    @ render_transcript_preview_lines state row width ~now
        ~clock_format ~label_render ~format_directory
        ~render_assistant ~wrap_lines
  else lines

let render_session_lines state row is_selected is_expanded is_zebra
    width ~now ~clock_format ~label_render ~format_directory
    ~render_assistant ~wrap_lines ~default_bg ~is_light =
  match state.State.density with
  | Surface.Comfortable ->
      render_comfortable_session_lines state row is_selected is_expanded
        is_zebra width ~now ~clock_format ~label_render
        ~format_directory ~render_assistant ~wrap_lines ~default_bg
        ~is_light
  | Surface.Dense ->
      render_dense_session_lines state row is_selected is_expanded
        is_zebra width ~now ~clock_format ~label_render
        ~format_directory ~render_assistant ~wrap_lines ~default_bg
        ~is_light
