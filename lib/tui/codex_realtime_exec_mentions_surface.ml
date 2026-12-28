(* Realtime split-flap + exec state + mentions render surface.
   Upstream: chatwidget/realtime_split_flap.rs (11 residual
   declarations), chatwidget/exec_state.rs (11) and
   bottom_pane/mentions_v2/render.rs (11) non-test bodies at
   52baeae.  Paint plans are span lists; timing constants, flap
   math, exec bookkeeping and popup geometry follow upstream.
   ococ overlap: tui_message/tui_dialog picker shapes registered
   only. *)

(* ---- chatwidget/realtime_split_flap.rs ---- *)

let frame_interval_ms = 45
let animation_duration_ms = 675
let tile_settle_duration_ms = 180
let tile_afterglow_duration_ms = 135
let flap_sample_window = 24

type motion_mode = Animated | Reduced

type split_flap_transcript_cell = {
  role : string;
  target : string;
  visible_target : string;
  flap_sample : int list;
  tile_arrivals_ms : int list;
  started_at_ms : int;
  phase_started_at_ms : int;
  motion_mode : motion_mode;
}

let is_animating cell elapsed_ms =
  cell.motion_mode = Animated && elapsed_ms < animation_duration_ms
  && cell.tile_arrivals_ms <> []

let is_flippable grapheme =
  String.length grapheme = 1
  && ((grapheme.[0] >= 'a' && grapheme.[0] <= 'z')
      || (grapheme.[0] >= 'A' && grapheme.[0] <= 'Z')
      || (grapheme.[0] >= '0' && grapheme.[0] <= '9'))

let is_punctuation grapheme =
  String.length grapheme = 1
  && String.contains "!\"#$%&'()*+,-./:;<=>?@[\\]^_`{|}~" grapheme.[0]

let flap_glyph grapheme index elapsed_ms phase_elapsed_ms sample =
  if elapsed_ms < 40 then (" ", true)
  else if elapsed_ms >= tile_settle_duration_ms then (grapheme, false)
  else
    let frame = phase_elapsed_ms / frame_interval_ms in
    let target = Char.code grapheme.[0] in
    let offset = target + index * 7 + frame * 11 in
    let tile = List.nth sample (offset mod List.length sample) in
    (String.make 1 (Char.chr tile), true)

let visible_glyphs lines =
  let buf = Buffer.create 64 in
  List.iter
    (fun line ->
      String.iter
        (fun ch ->
          let grapheme = String.make 1 ch in
          if is_flippable grapheme then Buffer.add_string buf grapheme)
        line)
    lines;
  Buffer.contents buf

type flap_span = { text : string; fg : string }

(* animate_lines: board style black/gray; flipping tiles dark gray,
   settled-within-afterglow tiles cyan (user) or magenta. *)
let animate_lines cell lines width elapsed_ms =
  if cell.motion_mode = Reduced then
    (List.map (fun line -> [ { text = line; fg = "default" } ]) lines, [])
  else
    let now = cell.started_at_ms + elapsed_ms in
    let phase_elapsed = now - cell.phase_started_at_ms in
    let glyph_index = ref 0 in
    let word_unsettled = ref false in
    let final_line =
      let rec go i acc = function
        | [] -> acc
        | line :: rest ->
            go (i + 1)
              (if
                 Codex_markdown_table_render.trim_whitespace
                   line
                 <> ""
               then Some i
               else acc)
              rest
      in
      go 0 None lines
    in
    let rendered =
      List.mapi
        (fun line_index line ->
          if
            Codex_markdown_table_render.trim_whitespace line
            = ""
          then [ { text = line; fg = "gray" } ]
          else
            let spans =
              List.init (String.length line) (fun i ->
                  let grapheme = String.make 1 line.[i] in
                  if is_flippable grapheme then
                    let position = !glyph_index in
                    incr glyph_index;
                    let arrival =
                      Option.value
                        (List.nth_opt cell.tile_arrivals_ms position)
                        ~default:cell.started_at_ms
                    in
                    let tile_elapsed = now - arrival in
                    let text, flipping =
                      flap_glyph grapheme position tile_elapsed
                        phase_elapsed cell.flap_sample
                    in
                    let fg =
                      if flipping then begin
                        word_unsettled := true; "dark_gray"
                      end
                      else if tile_elapsed
                              < tile_settle_duration_ms
                                + tile_afterglow_duration_ms
                      then if cell.role = "user" then "cyan" else "magenta"
                      else "gray"
                    in
                    { text; fg }
                  else
                    let fg =
                      if grapheme = "\xe2\x80\xba" then "cyan"
                      else if grapheme = "\xe2\x80\xa2" then "magenta"
                      else "gray"
                    in
                    if grapheme = " " || grapheme = "\t" then
                      word_unsettled := false;
                    let text =
                      if !word_unsettled && is_punctuation grapheme then " "
                      else grapheme
                    in
                    { text; fg })
            in
            let line_width =
              List.fold_left (fun acc s -> acc + String.length s.text) 0 spans
            in
            let remaining = max 0 (width - line_width) in
            let runway =
              if Some line_index = final_line && remaining > 1
                 && is_animating cell elapsed_ms
                 && (match cell.tile_arrivals_ms with
                     | first :: _ ->
                         now - first >= tile_settle_duration_ms
                     | [] -> false)
              then
                let phase = phase_elapsed / frame_interval_ms in
                let count = min 3 (remaining - 1) in
                let text =
                  " "
                  ^ String.init count (fun index ->
                        Char.chr
                          (List.nth cell.flap_sample
                             ((phase + index)
                              mod List.length cell.flap_sample)))
                in
                [ { text; fg = "dark_gray" } ]
              else []
            in
            let spans = spans @ runway in
            let used =
              List.fold_left (fun acc s -> acc + String.length s.text) 0 spans
            in
            let padding = max 0 (width - used) in
            if padding > 0 then
              spans @ [ { text = String.make padding ' '; fg = "gray" } ]
            else spans)
        lines
    in
    let effects =
      if is_animating cell elapsed_ms then
        [ "schedule_frame_in:" ^ string_of_int frame_interval_ms ]
      else []
    in
    (rendered, effects)

(* ---- chatwidget/exec_state.rs ---- *)

type running_command = {
  command : string list;
  parsed_cmd : string list;
  source : string;
  ends_with_turn : bool;
}

type unified_exec_process_summary = {
  key : string;
  call_id : string;
  command_display : string;
  recent_chunks : string list;
  pending : string;
}

let max_recent_chunks = 3

let recent_lines summary =
  let lines = summary.recent_chunks in
  if summary.pending = "" then lines
  else
    let lines =
      if List.length lines = max_recent_chunks then
        match lines with _ :: rest -> rest | [] -> []
      else lines
    in
    lines @ [ summary.pending ]

type unified_exec_wait_state = { wait_command_display : string }

let unified_exec_wait_state_new command_display =
  { wait_command_display = command_display }

let is_duplicate state command_display =
  state.wait_command_display = command_display

type unified_exec_wait_streak = {
  process_id : string;
  streak_command_display : string option;
}

let non_empty = function
  | Some display when display <> "" -> Some display
  | _ -> None

let unified_exec_wait_streak_new process_id command_display =
  { process_id; streak_command_display = non_empty command_display }

let update_command_display streak command_display =
  if streak.streak_command_display <> None then streak
  else { streak with streak_command_display = non_empty command_display }

let is_unified_exec_source source =
  source = "unified_exec_startup" || source = "unified_exec_interaction"

let is_standard_tool_call parsed_cmd =
  parsed_cmd <> [] && List.for_all (fun p -> p <> "unknown") parsed_cmd

let command_execution_command_and_parsed ~split_command command actions =
  (split_command command, actions)

(* ---- bottom_pane/mentions_v2/render.rs ---- *)

let max_popup_rows = 8
let popup_height = max_popup_rows + 9

type mention_type = Mention_file | Mention_directory | Mention_plugin
  | Mention_skill | Mention_task

type search_result = {
  display_name : string;
  description : string option;
  mention_type : mention_type;
  match_indices : int list option;
  is_filesystem_selection : bool;
  label_prefix_width : int;
}

type span = { span_text : string; span_style : string }

let span text style = { span_text = text; span_style = style }

let file_name_start row =
  if row.is_filesystem_selection
     && (row.mention_type = Mention_file
         || row.mention_type = Mention_directory)
  then
    let rec find i acc =
      if i >= String.length row.display_name then acc
      else if row.display_name.[i] = '/' || row.display_name.[i] = '\\'
      then find (i + 1) (i + 1)
      else find (i + 1) acc
    in
    find 0 0
  else max_int

let file_name row =
  let start = file_name_start row in
  if start = max_int then None
  else if start = 0 then Some row.display_name
  else
    Some
      (String.sub row.display_name start
         (String.length row.display_name - start))

let primary_text_width row =
  let width =
    match file_name row with
    | Some name -> String.length name
    | None -> String.length row.display_name
  in
  width + row.label_prefix_width

let highlighted_spans text indices style =
  List.init (String.length text) (fun i ->
      span (String.make 1 text.[i])
        (if List.mem i indices then style ^ "+bold" else style))

let primary_spans row =
  match file_name row with
  | Some name ->
      [ span name
          (if row.mention_type = Mention_file then "cyan" else "base") ]
  | None ->
      let name_style =
        match row.mention_type with
        | Mention_plugin -> "accent"
        | Mention_skill -> "dim"
        | Mention_task -> "cyan"
        | Mention_file | Mention_directory -> "base"
      in
      (match row.match_indices with
       | Some indices -> highlighted_spans row.display_name indices name_style
       | None -> [ span row.display_name name_style ])

let path_spans row =
  let start = file_name_start row in
  if start = 0 then [ span "./" "dim" ]
  else if start <> max_int then
    let path = String.sub row.display_name 0 start in
    match row.match_indices with
    | Some indices -> highlighted_spans path indices "dim"
    | None -> [ span path "dim" ]
  else [ span row.display_name "base" ]

let secondary_line row =
  if file_name row <> None then
    let spans = path_spans row in
    match row.description with
    | Some description when description <> "" ->
        Some (spans @ [ span "  " "dim"; span description "dim" ])
    | _ -> Some spans
  else
    match row.description with
    | Some description when description <> "" ->
        Some [ span description "dim" ]
    | _ -> None

let spans_width spans =
  List.fold_left (fun acc s -> acc + String.length s.span_text) 0 spans

let content_line row primary_column_width content_width =
  let primary = primary_spans row in
  match secondary_line row with
  | Some secondary ->
      let padding =
        max 0 (primary_column_width - spans_width primary) + 2
      in
      primary @ [ span (String.make padding ' ') "dim" ] @ secondary
  | None ->
      let _ = content_width in
      primary

let mention_tag = function
  | Mention_file -> "file" | Mention_directory -> "dir"
  | Mention_plugin -> "plugin" | Mention_skill -> "skill"
  | Mention_task -> "task"

let build_line row selected width primary_column_width =
  let tag = mention_tag row.mention_type in
  let gutter = if selected then "\xe2\x80\xba " else "  " in
  let gutter_width = 2 in
  let content_width =
    max 0 (width - (gutter_width + String.length tag + 2))
  in
  let primary_column_width =
    min primary_column_width (max 0 (content_width - 2) / 2)
  in
  let content =
    content_line row primary_column_width content_width
  in
  let rendered_width = spans_width content in
  let padding =
    max 0 (width - (gutter_width + rendered_width + String.length tag))
  in
  let spans =
    span gutter "base" :: content
    @ (if padding > 0 then [ span (String.make padding ' ') "dim" ] else [])
    @ [ span tag "base" ]
  in
  if selected then
    List.map (fun s -> { s with span_style = "selection" }) spans
  else spans

type rendered_rows = {
  lines : int;
  items : int;
  has_above : bool;
  has_below : bool;
}

let render_rows ~area_height ~width rows ~scroll_top ~selected_idx
    ~empty_message =
  if area_height = 0 || width = 0 then
    ([], { lines = 0; items = 0; has_above = false; has_below = false })
  else if rows = [] then
    ( [ [ span "  " "base"; span empty_message "italic" ] ],
      { lines = 1; items = 0; has_above = false; has_below = false } )
  else
    let visible =
      min max_popup_rows (min (List.length rows) area_height)
    in
    let start =
      min scroll_top (max 0 (List.length rows - visible))
    in
    let start =
      match selected_idx with
      | Some sel when sel < start -> sel
      | Some sel when visible > 0 && sel > start + visible - 1 ->
          sel + 1 - visible
      | _ -> start
    in
    let primary_column_width =
      List.fold_left
        (fun acc row -> max acc (primary_text_width row))
        0 rows
    in
    let lines =
      List.filteri (fun i _ -> i >= start && i < start + visible) rows
      |> List.mapi (fun offset row ->
             build_line row (selected_idx = Some (start + offset)) width
               primary_column_width)
    in
    ( lines,
      { lines = visible; items = visible; has_above = start > 0;
        has_below = start + visible < List.length rows } )

(* render_popup plan: header, tabs, query, rows, footer; short areas
   keep only rows. *)
let render_popup ~area_height ~width rows ~scroll_top ~selected_idx
    ~empty_message ~search_mode_label ~query =
  if area_height = 0 || width = 0 then []
  else if area_height < 4 then
    let lines, _ =
      render_rows ~area_height ~width rows ~scroll_top ~selected_idx
        ~empty_message
    in
    [ ("rows", lines) ]
  else
    let query = if query = "" then "Type to search mentions" else query in
    let lines, _ =
      render_rows ~area_height:max_popup_rows ~width rows ~scroll_top
        ~selected_idx ~empty_message
    in
    [ ("header", [ [ span "Mentions" "bold" ];
                   [ span "Files, directories, plugins, skills and tasks"
                       "dim" ] ]);
      ("tabs", [ [ span search_mode_label "tab" ] ]);
      ("search", [ [ span query "dim" ] ]);
      ("rows", lines);
      ("footer", []) ]
