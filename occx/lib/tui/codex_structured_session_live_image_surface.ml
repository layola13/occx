(* Temporary structured requests, session-log files, live
   exec output bounds and transcript image fitting surface.
   Upstream: temporary_structured_request.rs (9 residual
   declarations), session_logs/files.rs (9),
   exec_cell/live_output.rs (9) and transcript_image.rs (9)
   non-test bodies at 52baeae.  Host app-server, filesystem
   and image-codec effects are explicit plans; guard order,
   wording, constants and bounds follow upstream.
   ococ overlap: tui_message exec-cell and mini scrollback
   shapes registered only; structured-request isolation,
   log retention and image budgets are codex surface. *)

(* Upstream declarations transcribed: STRUCTURED_TURN_TIMEOUT, STRUCTURED_RESPONSE_MAX_BYTES,
   TemporaryThreadKind, TemporaryStructuredThreadOptions,
   start_temporary_thread, turn_params, collect_structured_response,
   unsubscribe_temporary_thread, run_temporary_structured_turn,
   SEGMENT_BYTES, HEARTBEAT, RETENTION, create_log_root, open_dir,
   FEEDBACK_BYTES, LogSource, recent_logs, read_segment,
   LIVE_COMMAND_OUTPUT_MAX_LINES, LIVE_COMMAND_OUTPUT_MAX_LINE_BYTES,
   LIVE_COMMAND_OUTPUT_LINE_HEAD_BYTES,
   LIVE_COMMAND_OUTPUT_LINE_TAIL_BYTES, LiveCommandOutput,
   push_truncated_str, retained_lines, push_lines,
   LiveCommandOutputLine, TranscriptImage, PreviewKind, PreparedImage,
   load_for_cells, fit_for_cells, PIXELS, BAND_COLUMNS, for_columns,
   pad_to_cells *)

(* ---- temporary_structured_request.rs ---- *)

let structured_turn_timeout_secs = 30
let structured_response_max_bytes = 8 * 1024
let built_in_permission_profile_read_only = ":read-only"

type temporary_thread_kind = Title | Recap

type temporary_structured_thread_options = {
  tso_kind : temporary_thread_kind;
  tso_model : string;
  tso_model_provider : string;
  tso_cwd : string;
  tso_active_permission_profile : string option;
}

(* start_temporary_thread: Title threads are read-only and
   prefer never-approval; Recap keeps a non-built-in active
   profile (colon-prefixed built-ins are dropped) and no
   approval preference. *)
let temporary_thread_identity kind active_profile =
  match kind with
  | Title ->
      ("thread_title", Some built_in_permission_profile_read_only,
       Some "never")
  | Recap ->
      let kept =
        match active_profile with
        | Some profile
          when String.length profile = 0 || profile.[0] <> ':' ->
            Some profile
        | _ -> None
      in
      ("system", kept, None)

(* Every feature/tool surface that could widen the isolated
   thread is explicitly disabled; untrusted transcript text
   in the prompt must not reach tools or the environment. *)
let structured_disabled_config =
  [ ("features.apps", "false"); ("features.code_mode", "false");
    ("features.code_mode_only", "false");
    ("features.context_management", "false");
    ("features.current_time_reminder", "false");
    ("features.deferred_executor", "false");
    ("features.enable_fanout", "false"); ("features.goals", "false");
    ("features.hooks", "false");
    ("features.image_generation", "false");
    ("features.memories", "false"); ("features.multi_agent", "false");
    ("features.multi_agent_v2", "false"); ("features.plugins", "false");
    ("features.request_permissions_tool", "false");
    ("features.shell_snapshot", "false");
    ("features.shell_tool", "false");
    ("features.standalone_web_search", "false");
    ("features.token_budget", "false");
    ("features.tool_suggest", "false");
    ("features.unified_exec", "false"); ("features.view_image", "false");
    ("cloud.skills.enabled", "false");
    ("skills.include_instructions", "false");
    ("tools.experimental_request_user_input.enabled", "false");
    ("tools.history", "false"); ("tools.notes.enabled", "false");
    ("tools.notes.recent", "none");
    ("tools.update_plan.enabled", "false");
    ("web_search", "disabled") ]

type temporary_thread_start_plan = {
  tsp_source : string;
  tsp_permissions : string option;
  tsp_preferred_approval : string option;
  tsp_sandbox_read_only : bool;
  tsp_default_permissions_read_only : bool;
  tsp_ephemeral : bool;
  tsp_empty_roots_environments_tools : bool;
  tsp_request_id_prefix : string;
  tsp_timeout_secs : int;
  tsp_config : (string * string) list;
}

(* Fail closed if the remote-effective MCP configuration
   cannot be read; every server is replaced by
   {"enabled": false}.  Managed profiles take precedence
   over the legacy sandbox override: sandbox/default
   permissions are only set when no profile survived. *)
let start_temporary_thread options =
  let source, permissions, preferred =
    temporary_thread_identity options.tso_kind
      options.tso_active_permission_profile
  in
  { tsp_source = source; tsp_permissions = permissions;
    tsp_preferred_approval = preferred;
    tsp_sandbox_read_only = permissions = None;
    tsp_default_permissions_read_only = permissions = None;
    tsp_ephemeral = true; tsp_empty_roots_environments_tools = true;
    tsp_request_id_prefix = "temporary-structured-";
    tsp_timeout_secs = structured_turn_timeout_secs;
    tsp_config = structured_disabled_config }

let structured_start_timeout_error =
  "temporary structured thread start timed out"

let structured_profile_error expected =
  "temporary structured thread did not preserve permission profile "
  ^ expected

let structured_read_only_error =
  "temporary structured thread did not start with read-only permissions"

(* Recap with an expected profile must report that exact
   profile; every other start must prove a read-only
   sandbox, and the thread is unsubscribed before erroring. *)
let temporary_thread_start_verdict ~kind ~permissions
    ~response_profile ~read_only_sandbox =
  match (kind, permissions) with
  | Recap, Some expected ->
      if response_profile = Some expected then `Accept
      else `Reject (structured_profile_error expected)
  | _ ->
      if read_only_sandbox then `Accept
      else `Unsubscribe_then_reject structured_read_only_error

type temporary_turn_params = {
  ttp_thread_id : string;
  ttp_prompt : string;
  ttp_permissions : string option;
  ttp_empty_roots : bool;
  ttp_has_output_schema : bool;
  ttp_effort : string option;
}

(* turn_params: only Title pins read-only permissions and
   empty runtime workspace roots on the turn itself. *)
let turn_params kind ~thread_id ~prompt ~effort =
  let is_title = kind = Title in
  { ttp_thread_id = thread_id; ttp_prompt = prompt;
    ttp_permissions =
      (if is_title then Some built_in_permission_profile_read_only
       else None);
    ttp_empty_roots = is_title; ttp_has_output_schema = true;
    ttp_effort = effort }

type structured_notification =
  | Item_completed_agent of string * string (* turn_id, text *)
  | Item_completed_other of string
  | Turn_completed of string * string (* turn_id, status *)
  | Other_notification

(* collect_structured_response: latest agent message for the
   turn wins, bounded by STRUCTURED_RESPONSE_MAX_BYTES; a
   non-completed terminal status, a missing response and a
   closed channel are distinct errors. *)
let collect_structured_response ~turn_id notifications =
  let rec go response = function
    | [] ->
        Error "temporary structured turn notification channel closed"
    | Item_completed_agent (tid, text) :: rest when tid = turn_id ->
        if String.length text > structured_response_max_bytes then
          Error
            (Printf.sprintf
               "temporary structured response exceeds %d bytes"
               structured_response_max_bytes)
        else go (Some text) rest
    | Turn_completed (tid, status) :: _ when tid = turn_id ->
        if status <> "Completed" then
          Error
            ("temporary structured turn ended with status " ^ status)
        else
          (match response with
           | Some text -> Ok text
           | None ->
               Error
                 "temporary structured turn completed without a response")
    | _ :: rest -> go response rest
  in
  go None notifications

(* unsubscribe_temporary_thread: bounded best-effort detach;
   failures are debug-logged, never propagated. *)
let unsubscribe_temporary_thread_plan =
  (`Request_prefix "temporary-structured-unsubscribe-",
   structured_turn_timeout_secs, `Debug_log_only)

let unsubscribe_failure_log =
  "failed to unsubscribe from temporary structured thread"

let unsubscribe_timeout_log =
  "temporary structured thread unsubscribe timed out"

(* run_temporary_structured_turn: cancellation before start
   errors without a turn; cancellation during startup still
   waits for the turn id (dropping it could orphan the
   turn); timeout/cancellation interrupt with their own
   deadline; the thread is always unsubscribed. *)
let run_temporary_structured_turn_plan ~cancelled_before_start
    ~timed_out ~cancelled ~turn_id_known =
  if cancelled_before_start then
    Error "temporary structured turn cancelled"
  else
    Ok
      [ `Start_turn "temporary-structured-turn-";
        `Collect_or_cancel;
        (if (timed_out || cancelled) && turn_id_known then
           `Interrupt "temporary-structured-interrupt-"
         else `No_interrupt);
        `Unsubscribe ]

let structured_turn_timeout_error =
  "temporary structured turn timed out"

let structured_turn_cancelled_error =
  "temporary structured turn cancelled"

(* ---- session_logs/files.rs ---- *)

let segment_bytes = 1024 * 1024
let heartbeat_secs = 3600
let retention_secs = 72 * 3600
let feedback_bytes = 8 * 1024 * 1024
let log_root_mode = 0o700
let log_file_mode = 0o600
let recent_logs_deadline_secs = 15
let recent_logs_thread_name = "tui-feedback"

(* create_log_root: recursive creation, mode 0o700 on unix,
   matching LocalLogsDir without taking its cleanup lock
   (the root may also hold the server diagnostics db). *)
let create_log_root_plan root =
  (`Recursive_create root, log_root_mode, `No_cleanup_lock)

(* open_dir: root, then a nofollow "tui" child; an existing
   child is fine, any other creation error propagates. *)
let open_dir_verdict ~create_error_kind =
  match create_error_kind with
  | None | Some "AlreadyExists" -> `Open_nofollow "tui"
  | Some kind -> `Propagate kind

(* Segment names are exactly "{uuid}.{index}.log" with a
   positive index; anything else in the directory is not a
   run segment. *)
let parse_segment_name name =
  let suffix = ".log" in
  let n = String.length name and s = String.length suffix in
  if n <= s || String.sub name (n - s) s <> suffix then None
  else
    let stem = String.sub name 0 (n - s) in
    match String.index_opt stem '.' with
    | None -> None
    | Some dot ->
        let run = String.sub stem 0 dot in
        let num =
          String.sub stem (dot + 1) (String.length stem - dot - 1)
        in
        (match int_of_string_opt num with
         | Some index
           when index > 0 && String.length run = 36
                && Printf.sprintf "%s.%d.log" run index = name ->
             Some (run, index)
         | _ -> None)

(* Cleanup ages a whole run by its newest segment's mtime,
   so a long-idle run keeps pre-rotation history; a missing
   or fresh newest segment stops expiry for that run. *)
let cleanup_expires_run ~newest_age_secs =
  match newest_age_secs with
  | None -> false
  | Some age -> age >= retention_secs

(* Run.write: append while the segment fits and the run is
   inside retention; otherwise rotate to index+1 with
   create-new, prune index-2 (deferring a busy Windows
   delete as pending_prune), and never discard the previous
   pair until the new segment accepted its first record. *)
let log_write_decision ~has_file ~size ~line_len ~idle_secs =
  if has_file && size + line_len <= segment_bytes
     && idle_secs < retention_secs
  then `Append
  else `Rotate

let log_prune_index next = if next > 2 then Some (next - 2) else None

(* heartbeat: touch mtime hourly; a run idle past retention
   or whose file vanished drops its handle. *)
let heartbeat_decision ~has_file ~gap_secs ~exists =
  if not has_file then `Idle
  else if gap_secs >= retention_secs || not exists then `Drop_handle
  else `Touch

(* LogSource: at most one collector per TUI; a contended
   lock yields no logs rather than waiting. *)
type log_source = { ls_root : string; ls_locked : bool }

let recent_logs_plan source =
  if source.ls_locked then `Empty
  else
    `Collect_on_thread
      (recent_logs_thread_name, recent_logs_deadline_secs)

let collect_failure_warning err =
  "Failed to collect TUI diagnostics: " ^ err

(* collect: eligible segments only (regular file, 1..=1MiB,
   single link), runs fresh within retention, newest first,
   budget shared evenly across runs, at most two segments
   per run, newest segment first, header counted. *)
let segment_eligible ~is_file ~len ~nlink =
  is_file && len >= 1 && len <= segment_bytes && nlink = 1

let feedback_per_run_budget run_count =
  feedback_bytes / max 1 run_count

let feedback_chunk_header name = "\n--- " ^ name ^ " ---\n"

let feedback_include_decision ~remaining ~header_len ~included =
  remaining > header_len && included < 2

(* read_segment: nofollow, nonblocking, eligibility
   rechecked on the opened file, tail-read within the
   limit, lossy UTF-8 so a torn final character from a
   crash preserves earlier records. *)
let read_segment_plan ~is_file ~eligible ~size ~limit =
  if not is_file || not eligible then Error "InvalidData"
  else Ok (max 0 (size - limit))

(* ---- exec_cell/live_output.rs ---- *)

let live_command_output_max_bytes = 1024 * 1024
let live_command_output_max_lines = 50

let live_command_output_max_line_bytes =
  live_command_output_max_bytes
  / (2 * live_command_output_max_lines + 2)

let live_command_output_line_head_bytes =
  live_command_output_max_line_bytes / 2

let live_command_output_line_tail_bytes =
  live_command_output_max_line_bytes
  - live_command_output_line_head_bytes

type live_command_output_line = {
  lcol_head : string;
  lcol_tail : string;
  lcol_omitted_bytes : int;
  lcol_variable_width : bool;
}

let empty_live_line =
  { lcol_head = ""; lcol_tail = ""; lcol_omitted_bytes = 0;
    lcol_variable_width = false }

let line_is_variable_width chunk =
  let rec go i =
    i < String.length chunk
    && (Char.code chunk.[i] >= 128
        || chunk.[i] = '\x1b' || chunk.[i] = '\t'
        || chunk.[i] = '\r' || go (i + 1))
  in
  go 0

(* LiveCommandOutputLine.push_str: fill the head budget
   first, then keep only the tail budget, counting every
   omitted middle byte.  (Byte offsets; upstream also
   backs off to char boundaries.) *)
let live_line_push line chunk =
  let variable =
    line.lcol_variable_width || line_is_variable_width chunk
  in
  let head_room =
    if line.lcol_tail = "" && line.lcol_omitted_bytes = 0 then
      max 0
        (live_command_output_line_head_bytes
         - String.length line.lcol_head)
    else 0
  in
  let head_take = min head_room (String.length chunk) in
  let head = line.lcol_head ^ String.sub chunk 0 head_take in
  let rest =
    String.sub chunk head_take (String.length chunk - head_take)
  in
  if rest = "" then
    { line with lcol_head = head; lcol_variable_width = variable }
  else if String.length rest >= live_command_output_line_tail_bytes
  then
    let tail_start =
      String.length rest - live_command_output_line_tail_bytes
    in
    { lcol_head = head;
      lcol_tail =
        String.sub rest tail_start
          live_command_output_line_tail_bytes;
      lcol_omitted_bytes =
        line.lcol_omitted_bytes + String.length line.lcol_tail
        + tail_start;
      lcol_variable_width = variable }
  else
    let tail = line.lcol_tail ^ rest in
    let drop =
      max 0
        (String.length tail - live_command_output_line_tail_bytes)
    in
    { lcol_head = head;
      lcol_tail = String.sub tail drop (String.length tail - drop);
      lcol_omitted_bytes = line.lcol_omitted_bytes + drop;
      lcol_variable_width = variable }

(* render: omission marker between head and tail, closing a
   truncated OSC/CSI escape in the head first, then reset. *)
let live_line_render line =
  if line.lcol_omitted_bytes = 0 then line.lcol_head ^ line.lcol_tail
  else
    let terminator =
      match String.rindex_opt line.lcol_head '\x1b' with
      | Some i when i + 1 < String.length line.lcol_head ->
          let esc =
            String.sub line.lcol_head (i + 1)
              (String.length line.lcol_head - i - 1)
          in
          if esc.[0] = ']' && not (String.contains esc '\x07') then
            "\x07"
          else if esc.[0] = '['
                  && not
                       (String.exists
                          (fun c ->
                            (c >= 'a' && c <= 'z')
                            || (c >= 'A' && c <= 'Z'))
                          (String.sub esc 1 (String.length esc - 1)))
          then "m"
          else ""
      | _ -> ""
    in
    line.lcol_head ^ terminator ^ "\x1b[0m"
    ^ Printf.sprintf "... %d bytes omitted ..."
        line.lcol_omitted_bytes
    ^ line.lcol_tail

type live_command_output = {
  lco_full_output : string;
  lco_truncated : bool;
  lco_head : string list;
  lco_tail : string list;
  lco_current : live_command_output_line;
  lco_completed_lines : int;
  lco_has_partial_line : bool;
}

let empty_live_output =
  { lco_full_output = ""; lco_truncated = false; lco_head = [];
    lco_tail = []; lco_current = empty_live_line;
    lco_completed_lines = 0; lco_has_partial_line = false }

let count_newlines s =
  let n = ref 0 in
  String.iter (fun c -> if c = '\n' then incr n) s;
  !n

(* push_lines (PendingLine): completed rows are yielded and
   the unfinished row is kept for the next delta; CR
   redraws fold into the previous write.  Here the pending
   row is a single bounded line: text after the last CR
   overwrites, earlier writes are discarded. *)
let pending_push_lines current chunk =
  let parts = String.split_on_char '\n' chunk in
  let rec split_last = function
    | [] -> ([], "")
    | [ x ] -> ([], x)
    | x :: rest ->
        let done_, last = split_last rest in
        (x :: done_, last)
  in
  let completed, partial = split_last parts in
  let render_row row text =
    let text =
      match String.rindex_opt text '\r' with
      | Some i ->
          String.sub text (i + 1) (String.length text - i - 1)
      | None -> text
    in
    live_line_render (live_line_push row text)
  in
  let rows =
    match completed with
    | [] -> []
    | first :: rest ->
        render_row current first
        :: List.map (render_row empty_live_line) rest
  in
  let partial_text =
    match String.rindex_opt partial '\r' with
    | Some i ->
        String.sub partial (i + 1) (String.length partial - i - 1)
    | None -> partial
  in
  let current' =
    if completed = [] then live_line_push current partial_text
    else live_line_push empty_live_line partial_text
  in
  (rows, current')

(* push_truncated_str: first 50 completed lines form the
   head, the last 50 the tail ring. *)
let push_truncated_str output chunk =
  let rows, current = pending_push_lines output.lco_current chunk in
  let head, tail =
    List.fold_left
      (fun (head, tail) row ->
        if List.length head < live_command_output_max_lines then
          (head @ [ row ], tail)
        else
          let tail =
            if List.length tail = live_command_output_max_lines then
              match tail with _ :: rest -> rest | [] -> []
            else tail
          in
          (head, tail @ [ row ]))
      (output.lco_head, output.lco_tail) rows
  in
  { output with
    lco_head = head; lco_tail = tail; lco_current = current;
    lco_completed_lines =
      output.lco_completed_lines + List.length rows;
    lco_has_partial_line =
      (if chunk = "" then output.lco_has_partial_line
       else chunk.[String.length chunk - 1] <> '\n') }

(* push_str: retain everything until the 1MiB budget is
   exceeded, then replay through the truncated path. *)
let live_output_push_str output chunk =
  if not output.lco_truncated then
    if String.length output.lco_full_output + String.length chunk
       <= live_command_output_max_bytes
    then
      { output with
        lco_full_output = output.lco_full_output ^ chunk;
        lco_completed_lines =
          output.lco_completed_lines + count_newlines chunk;
        lco_has_partial_line =
          (if chunk = "" then output.lco_has_partial_line
           else chunk.[String.length chunk - 1] <> '\n') }
    else
      let replay =
        { empty_live_output with lco_truncated = true }
      in
      push_truncated_str
        (push_truncated_str replay output.lco_full_output)
        chunk
  else push_truncated_str output chunk

let live_output_total_lines output =
  output.lco_completed_lines
  + if output.lco_has_partial_line then 1 else 0

(* retained_lines *)
let retained_lines output =
  if output.lco_truncated then
    List.length output.lco_head + List.length output.lco_tail
    + if output.lco_has_partial_line then 1 else 0
  else live_output_total_lines output

(* transcript marker for omitted middle lines *)
let live_omitted_marker omitted =
  if omitted <= 0 then None
  else
    Some
      (Printf.sprintf "\xe2\x80\xa6 +%d %s" omitted
         (if omitted = 1 then "line" else "lines"))

(* ---- transcript_image.rs ---- *)

let first_image_id = 0xC100

type image_protocol = Kitty | Kitty_local_file | Sixel

type preview_kind = Inspected | Generated | Inline

type transcript_image = {
  ti_protocol : image_protocol;
  ti_survives_history_insertion : bool;
  ti_columns : int;
  ti_rows : int;
  ti_pixel_width : int;
  ti_pixel_height : int;
  ti_cell_width : int;
  ti_cell_height : int;
}

type prepared_image = {
  pi_image : transcript_image;
  pi_source_size : int * int;
  pi_content_size : int * int;
}

let transcript_image_fits image ~available_columns ~cell_size =
  image.ti_columns <= available_columns
  && (image.ti_protocol <> Sixel
      || cell_size = Some (image.ti_cell_width, image.ti_cell_height))

(* load_for_cells: zero columns, or Sixel without a known
   cell size, never loads; a failed read yields None. *)
let load_for_cells_gate ~columns ~protocol ~cell_size ~read_ok =
  columns > 0
  && not (protocol = Sixel && cell_size = None)
  && read_ok

let sixel_pixels = 160 * 80
let sixel_band_columns = 160 * (80 / 6 + if 80 mod 6 = 0 then 0 else 1)

let isqrt n =
  let rec go r = if (r + 1) * (r + 1) <= n then go (r + 1) else r in
  if n <= 0 then 0 else go 0

(* fit_for_cells geometry: cell size defaults (8,16) except
   Sixel, which must know physical pixels; per-kind column
   and pixel budgets; final width also bounded by
   columns*cell_width and height by MAX_PREVIEW_EDGE
   (host-supplied). *)
let fit_for_cells ~protocol ~kind ~columns ~cell_size ~width ~height
    ~fullscreen_virtual ~max_preview_edge =
  if columns = 0 || width <= 0 || height <= 0 then None
  else
    let cell =
      match protocol with
      | Sixel -> cell_size
      | Kitty | Kitty_local_file ->
          (match kind with
           | Inspected -> Some (8, 16)
           | Generated | Inline ->
               Some (Option.value cell_size ~default:(8, 16)))
    in
    match cell with
    | None -> None
    | Some (cell_width, cell_height) ->
        let columns, max_width, max_height =
          match (protocol, kind) with
          | Sixel, (Generated | Inline) ->
              let height_at_budget =
                isqrt (sixel_pixels * height / width)
              in
              let h =
                min (min (max 1 (min 80 height_at_budget)) height)
                  (6 * cell_height)
              in
              let w =
                min (sixel_pixels / h)
                  (sixel_band_columns / ((h + 5) / 6))
              in
              (min columns 48, w, h)
          | Sixel, Inspected ->
              (min columns 48, 160, min 80 (6 * cell_height))
          | _, Inspected -> (min columns 48, 384, 6 * cell_height)
          | _, (Generated | Inline) ->
              let ratio = float_of_int width /. float_of_int height in
              let max_width =
                if ratio >= 2.0 then 768
                else if ratio >= 1.01 then 480
                else 400
              in
              let max_height =
                if fullscreen_virtual then 6 * cell_height else 400
              in
              (columns, max_width, max_height)
        in
        let max_width = min (columns * cell_width) max_width in
        let max_height = min max_height max_preview_edge in
        Some
          (cell_width, cell_height, columns, max_width, max_height)

(* pad_to_cells: round up to whole cells with transparency,
   unless already aligned or the canvas would exceed
   1024*1024 pixels. *)
let pad_to_cells ~width ~height ~cell_width ~cell_height =
  let round_up n m = (n + m - 1) / m * m in
  let w = round_up width cell_width in
  let h = round_up height cell_height in
  if (w, h) = (width, height) || w * h > 1024 * 1024 then
    (width, height)
  else (w, h)

(* for_columns: a wide-enough request reuses the cached
   image; narrower refits from unpadded content without
   another file read. *)
let for_columns_decision prepared ~columns =
  if columns >= prepared.pi_image.ti_columns then `Reuse_cached
  else `Refit_from_content prepared.pi_content_size
