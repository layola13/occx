(* Resize reflow caps, historical tool replay, bounded
   tool-output preview, composer image tiles, job-control
   resume and analytics amount formatting.  Upstream:
   terminal_capabilities/resize_reflow_cap.rs (6 residual
   declarations), thread_transcript/tools.rs (6),
   tool_output.rs (6), transcript_image/composer.rs (6),
   tui/job_control.rs (6) and analytics/data.rs (5)
   non-test bodies at 52baeae.  Host terminal/image
   effects are explicit plans; constants and wording
   follow upstream.  ococ overlap: tui_message/mini
   shapes registered only; no replacement. *)

(* Upstream declarations transcribed:
   VSCODE_RESIZE_REFLOW_MAX_ROWS,
   WINDOWS_TERMINAL_RESIZE_REFLOW_MAX_ROWS,
   WEZTERM_RESIZE_REFLOW_MAX_ROWS,
   ALACRITTY_RESIZE_REFLOW_MAX_ROWS,
   resize_reflow_max_rows_for, auto_resize_reflow_max_rows,
   historical_tool_fallback, replay_command_args,
   CommandHistory, into_cell, McpHistory,
   MAX_PREVIEW_LINE_BYTES, tool_output_hyperlink_preview,
   ToolOutputPreview, push_hyperlink_line,
   push_rendered_line, finish_hyperlink_lines, WIDTH,
   HEIGHT, TileStyle, Tile, tile_size, make_tile,
   cursor_y, set_resume_action, take_resume_action,
   ResumeAction, PreparedResumeAction, JOB_RESUMED,
   GROUPINGS, GROUP_LABELS, start_with_timeout,
   compact_amount, credit_amount *)

(* ---- resize_reflow_cap.rs ---- *)

let vscode_resize_reflow_max_rows = 1_000
let windows_terminal_resize_reflow_max_rows = 9_001
let wezterm_resize_reflow_max_rows = 3_500
let alacritty_resize_reflow_max_rows = 10_000

(* Auto uses terminal detection plus the VS Code env
   probe, because VS Code can run shells whose terminal
   name points at the host shell.  The fallback cap is
   the config crate's
   DEFAULT_TERMINAL_RESIZE_REFLOW_FALLBACK_MAX_ROWS. *)
let auto_resize_reflow_max_rows ~fallback terminal_name
    ~running_in_vscode_terminal =
  if running_in_vscode_terminal then
    vscode_resize_reflow_max_rows
  else
    match terminal_name with
    | "VsCode" -> vscode_resize_reflow_max_rows
    | "WindowsTerminal" ->
        windows_terminal_resize_reflow_max_rows
    | "WezTerm" -> wezterm_resize_reflow_max_rows
    | "Alacritty" -> alacritty_resize_reflow_max_rows
    | "AppleTerminal" | "Ghostty" | "Rex" | "Orca"
    | "Iterm2" | "WarpTerminal" | "Kitty" | "Konsole"
    | "GnomeTerminal" | "Vte" | "Dumb" | "Unknown" -> fallback
    | _ -> fallback

(* None means the user explicitly disabled row limiting
   with max_rows = 0. *)
let resize_reflow_max_rows_for ~fallback config terminal_name
    ~running_in_vscode_terminal =
  match config with
  | `Auto ->
      Some
        (auto_resize_reflow_max_rows ~fallback terminal_name
           ~running_in_vscode_terminal)
  | `Disabled -> None
  | `Limit max_rows -> Some max_rows

(* ---- thread_transcript/tools.rs ---- *)

(* The protocol joins argv with shlex; noncanonical
   legacy commands stay verbatim (None here).  [split]
   and [join] are the host shlex pair. *)
let replay_command_args ~split ~join command =
  match split command with
  | None -> None
  | Some args -> if join args = Some command then Some args else None

(* Declined commands never ran, and historical terminal
   interactions carry no stdin details.  Pending items
   retain their last known state without a running clock. *)
let historical_command_fallback_needed ~status ~source
    ~replayable =
  status = "InProgress" || status = "Declined"
  || source = "UnifiedExecInteraction" || not replayable

let historical_command_status_label = function
  | "InProgress" -> "In progress at last update"
  | "Completed" -> "Completed"
  | "Failed" -> "Failed"
  | "Declined" -> "Declined"
  | other -> other

let historical_command_status_line ~status ~source ~exit_code =
  let label = historical_command_status_label status in
  let line =
    if source = "UnifiedExecInteraction" then
      "Terminal interaction \xc2\xb7 " ^ label
    else label
  in
  match (status, exit_code) with
  | ("Completed" | "Failed"), Some code ->
      Printf.sprintf "%s \xc2\xb7 exit %d" line code
  | _ -> line

let historical_mcp_status_label = function
  | "InProgress" -> "In progress at last update"
  | "Completed" -> "Completed \xc2\xb7 result unavailable"
  | "Failed" -> "Failed \xc2\xb7 result unavailable"
  | other -> other

let historical_mcp_fallback_needed ~status ~has_result
    ~has_error =
  status = "InProgress" || ((not has_result) && not has_error)

let historical_collab_status_label = function
  | "InProgress" -> "In progress at last update"
  | "Failed" -> "Failed"
  | "Interrupted" -> "Interrupted"
  | "Completed" -> "Completed"
  | other -> other

(* Tool label: declined commands name the command; other
   commands take a 2-line tool header, the rest 1. *)
let historical_tool_label ~kind ~status ~command =
  match (kind, status) with
  | "CommandExecution", "Declined" ->
      `Label ("Declined \xc2\xb7 " ^ command)
  | "CommandExecution", _ -> `Header 2
  | _ -> `Header 1

type command_history = {
  ch_id : string;
  ch_command : string list;
  ch_parsed : string list;
  ch_source : string;
  ch_aggregated_output : string;
  ch_exit_code : int;
  ch_duration_ms : int;
}

(* into_cell: a fresh inactive exec cell (no interaction
   input, animations off) completed with the recorded
   output and duration; completion must find the call. *)
let command_history_into_cell h =
  ( "ExecCell", h.ch_id, h.ch_command, h.ch_parsed, h.ch_source,
    None, false, h.ch_exit_code, h.ch_aggregated_output,
    h.ch_duration_ms )

type mcp_history = {
  mh_id : string;
  mh_invocation : string;
  mh_duration_ms : int;
  mh_result : (string, string) result;
}

let mcp_history_into_cell h =
  ( "McpToolCallCell", h.mh_id, h.mh_invocation, false,
    h.mh_duration_ms, h.mh_result )

(* ---- tool_output.rs ---- *)

let preview_lines = 3
let max_preview_line_bytes = 16 * 1024

type tool_output_preview = {
  top_lines : string list;
  top_width : int;
  top_omitted : int;
  top_full : bool;
}

let tool_output_preview_new ~width ~omitted =
  { top_lines = []; top_width = max 1 width;
    top_omitted = omitted; top_full = false }

(* Bound input before wrapping: one tool-result line can
   be megabytes.  Keep one extra row so cutting a word
   cannot change the last visible row's wrapping;
   zero-width chars still cost bytes and work. *)
let push_rendered_line_bounds preview =
  let remaining = preview_lines - List.length preview.top_lines in
  if preview.top_full || remaining = 0 then `Omit_one
  else
    `Bound
      ( preview.top_width * (remaining + 1),
        max_preview_line_bytes )

let push_rendered_line preview line =
  match push_rendered_line_bounds preview with
  | `Omit_one ->
      { preview with top_omitted = preview.top_omitted + 1 }
  | `Bound _ ->
      { preview with top_lines = preview.top_lines @ [ line ] }

(* push_hyperlink_line forwards line, source and
   hyperlinks unchanged into push_rendered_line. *)
let push_hyperlink_line preview (line, _source, _links) =
  push_rendered_line preview line

(* finish appends the dimmed, ellipsis-truncated omitted
   summary with the transcript hint. *)
let finish_hyperlink_lines ~transcript_hint preview =
  if preview.top_omitted > 0 then
    let unit =
      if preview.top_omitted = 1 then "line" else "lines"
    in
    preview.top_lines
    @ [ Printf.sprintf "+%d %s (%s)" preview.top_omitted unit
          transcript_hint ]
  else preview.top_lines

(* Preview takes at most PREVIEW_LINES lines; the rest of
   total_lines counts as omitted. *)
let tool_output_hyperlink_preview ~transcript_hint ~width
    ~total_lines lines =
  let taken =
    List.filteri (fun i _ -> i < preview_lines) lines
  in
  let preview =
    List.fold_left push_rendered_line
      (tool_output_preview_new ~width ~omitted:0)
      taken
  in
  let preview =
    { preview with
      top_omitted =
        preview.top_omitted
        + max 0 (total_lines - List.length taken) }
  in
  finish_hyperlink_lines ~transcript_hint preview

(* ---- transcript_image/composer.rs ---- *)

(* Six columns by three rows is square with typical
   8x16 pixel cells. *)
let tile_width_cells = 6
let tile_height_cells = 3

type tile_style = {
  ts_protocol : string;
  ts_cell_size : int * int;
  ts_background : int * int * int;
}

type tile = string option

(* Kitty scales the raster to the tile; Sixel must paint
   at physical cell size, so an over-scale Sixel tile is
   refused.  Raster caps are 384x160 before scaling. *)
let tile_size style =
  let cell_width, cell_height = style.ts_cell_size in
  let width = tile_width_cells * cell_width in
  let height = tile_height_cells * cell_height in
  let div_ceil a b = (a + b - 1) / b in
  let scale = max (div_ceil width 384) (div_ceil height 160) in
  if scale > 1 && style.ts_protocol = "Sixel" then None
  else Some (max 3 (width / scale), max 3 (height / scale))

(* make_tile thumbnails inside a 1px edge blended 0.45
   toward black on light backgrounds, white on dark. *)
let make_tile_plan style (width, height) =
  let r, g, b = style.ts_background in
  let is_light =
    (299 * r + 587 * g + 114 * b) / 1000 > 127
  in
  let contrast = if is_light then 0 else 255 in
  ( width - 2, height - 2, contrast, 0.45, 255 )

let tile_edge_pixel ~width ~height ~x ~y =
  x = 0 || y = 0 || x = width - 1 || y = height - 1

(* ---- tui/job_control.rs ---- *)

type resume_action =
  | RealignInline
  | RestoreAlt

type prepared_resume_action =
  | RestoreAltScreen
  | RealignViewport of (int * int * int * int)

type job_control_state = {
  jc_suspend_cursor_y : int;
  jc_resume_pending : resume_action option;
}

let cursor_y state = state.jc_suspend_cursor_y

(* Poisoned locks recover their inner value either way. *)
let set_resume_action state value =
  { state with jc_resume_pending = Some value }

let take_resume_action state =
  (state.jc_resume_pending, { state with jc_resume_pending = None })

(* Applying a prepared action invalidates terminal resume
   and cursor state first, then restores modifier-key
   reporting captured before the match. *)
let prepared_resume_apply_plan = function
  | RestoreAltScreen ->
      [ "invalidate_terminal_resume"; "invalidate_cursor_state";
        "restore_alt_screen"; "reset_viewport_to_terminal" ]
  | RealignViewport _ ->
      [ "invalidate_terminal_resume"; "invalidate_cursor_state";
        "realign_viewport" ]

(* JOB_RESUMED is set (Release) by the SIGCONT handler;
   suspend restores the terminal and pauses stderr
   before installing it with SA_RESTART. *)
let job_resumed : bool ref = ref false
let record_job_resumed () = job_resumed := true

let suspend_process_plan =
  [ "restore_terminal"; "pause_terminal_stderr";
    "install_sigcont_handler_sa_restart"; "raise_sigtstp" ]

(* ---- analytics/data.rs ---- *)

let groupings =
  [ "Surface"; "Feature"; "Model"; "TaskStart"; "Speed";
    "Reasoning"; "TokenType" ]

let group_labels =
  [ "Surface"; "Feature"; "Model"; "Turn start"; "Speed";
    "Reasoning"; "Token type" ]

(* start_with_timeout: panic and timeout both surface as
   retryable fixed wording over the oneshot channel. *)
let start_with_timeout_outcome = function
  | `Ok result -> result
  | `Panicked -> Error "Request interrupted. Press R to retry."
  | `Timed_out -> Error "Request timed out. Press R to retry."

(* amount: tiny magnitudes use exponent form, sub-cent
   keeps six decimals, otherwise two; thousands group
   with commas and trailing fraction zeros trim. *)
let amount value =
  if value = 0.0 then "0"
  else if abs_float value < 0.000001 then
    Printf.sprintf "%.2e" value
  else
    let rounded =
      if abs_float value < 0.01 then
        Printf.sprintf "%.6f" value
      else Printf.sprintf "%.2f" value
    in
    match String.split_on_char '.' rounded with
    | [ whole ] -> whole
    | whole :: fraction :: _ ->
        let grouped = Buffer.create (String.length whole + 4) in
        String.iteri
          (fun index ch ->
            if
              index > 0 && ch >= '0' && ch <= '9'
              && (String.length whole - index) mod 3 = 0
              && not (Buffer.length grouped > 0
                      && Buffer.nth grouped
                           (Buffer.length grouped - 1)
                         = '-')
            then Buffer.add_char grouped ',';
            Buffer.add_char grouped ch)
          whole;
        let fraction =
          let rec trim s =
            if s <> "" && s.[String.length s - 1] = '0' then
              trim (String.sub s 0 (String.length s - 1))
            else s
          in
          trim fraction
        in
        if fraction = "" then Buffer.contents grouped
        else Buffer.contents grouped ^ "." ^ fraction
    | [] -> rounded

(* Compact headline/axis labels to one decimal,
   preserving small signed adjustments; promote before
   rounding would produce a label such as 1000K. *)
let compact_amount value =
  if abs_float value < 1_000.0 || not (Float.is_finite value)
  then amount value
  else
    let units = [| "K"; "M"; "B"; "T" |] in
    let rec promote scaled unit =
      if abs_float scaled >= 999.95 && unit + 1 < 4 then
        promote (scaled /. 1_000.0) (unit + 1)
      else (scaled, unit)
    in
    let scaled, unit = promote (value /. 1_000.0) 0 in
    let rounded =
      Printf.sprintf "%.1f"
        (Float.round (scaled *. 10.0) /. 10.0)
    in
    let trimmed =
      let rec trim0 s =
        if s <> "" && s.[String.length s - 1] = '0' then
          trim0 (String.sub s 0 (String.length s - 1))
        else s
      in
      let s = trim0 rounded in
      if s <> "" && s.[String.length s - 1] = '.' then
        String.sub s 0 (String.length s - 1)
      else s
    in
    trimmed ^ units.(unit)

(* Align ordinary credit amounts to two decimals without
   hiding tiny adjustments. *)
let credit_amount value =
  let formatted = amount value in
  if value <> 0.0 && abs_float value < 0.01 then formatted
  else
    match String.split_on_char '.' formatted with
    | [ _ ] -> formatted ^ ".00"
    | [ _; fraction ] when String.length fraction = 1 ->
        formatted ^ "0"
    | _ -> formatted
