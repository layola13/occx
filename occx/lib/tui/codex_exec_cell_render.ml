(* Exec-cell depth transcription (T7 stub-clearing round).
   Upstream: codex-rs/tui/src/exec_cell/{mod,compact,
   live_output,model,output_line,render,transcript}.rs
   at 52baeae.
   ococ reuse: lib/mini.ml tool entry rendering is the
   opencode surface; exec labels/truncation here are codex. *)

(* ---- render.rs constants ---- *)
let tool_call_max_lines = 5
let user_shell_tool_call_max_lines = 50
let max_interaction_preview_chars = 80

(* EXEC_DISPLAY_LAYOUT prefixes *)
let command_prefix = "  │ "
let output_prefix = "  │ "

(* ---- live_output.rs ---- *)
let live_command_output_max_bytes = 1024 * 1024
let live_command_output_max_lines = 50

let live_command_output_max_line_bytes =
  live_command_output_max_bytes
  / ((2 * live_command_output_max_lines) + 2)

let live_command_output_line_head_bytes =
  live_command_output_max_line_bytes / 2

let live_command_output_line_tail_bytes =
  live_command_output_max_line_bytes
  - live_command_output_line_head_bytes

(* One retained line: head+tail with omitted middle bytes. *)
type live_line = {
  head : string;
  tail : string;
  omitted_bytes : int;
}

let live_line_render l =
  if l.omitted_bytes = 0 then l.head ^ l.tail
  else
    Printf.sprintf "%s... %d bytes omitted ...%s" l.head
      l.omitted_bytes l.tail

let live_line_of_string s =
  if String.length s <= live_command_output_max_line_bytes then
    { head = s; tail = ""; omitted_bytes = 0 }
  else
    {
      head = String.sub s 0 live_command_output_line_head_bytes;
      tail =
        String.sub s
          (String.length s - live_command_output_line_tail_bytes)
          live_command_output_line_tail_bytes;
      omitted_bytes =
        String.length s - live_command_output_max_line_bytes;
    }

(* PendingLine: \r overwrite semantics — write replaces
   previous up to its length (live_output.rs). *)
type pending_line = { previous : string; write : string }

let pending_overwrite p text = { p with write = text }

let pending_render p =
  let w = String.length p.write and prev = String.length p.previous in
  if w >= prev then p.write
  else p.write ^ String.sub p.previous w (prev - w)

type live_output = {
  full_output : string;
  truncated : bool;
  head : live_line list;
  tail : live_line list;
  current : pending_line;
  completed_lines : int;
  has_partial_line : bool;
}

let live_output_new =
  {
    full_output = "";
    truncated = false;
    head = [];
    tail = [];
    current = { previous = ""; write = "" };
    completed_lines = 0;
    has_partial_line = false;
  }

(* push_str (live_output.rs): all output retained until
   the byte budget is exceeded; once truncated, the first
   and last LIVE_COMMAND_OUTPUT_MAX_LINES (50) completed
   lines plus any in-progress line are retained and
   full_output is dropped.  Completed lines follow
   str::lines CRLF semantics. *)
let strip_trailing_cr s =
  let n = String.length s in
  if n > 0 && s.[n - 1] = '\r' then String.sub s 0 (n - 1)
  else s

let live_output_push o chunk =
  let truncated =
    o.truncated
    || String.length o.full_output + String.length chunk
       > live_command_output_max_bytes
  in
  let full = if truncated then "" else o.full_output ^ chunk in
  let text = pending_render o.current ^ chunk in
  let parts = String.split_on_char '\n' text in
  let complete, partial =
    match List.rev parts with
    | last :: rest -> (List.map strip_trailing_cr (List.rev rest), last)
    | [] -> ([], "")
  in
  let all =
    List.map live_line_render o.head
    @ List.map live_line_render o.tail
    @ complete
  in
  let cap = live_command_output_max_lines in
  let n = List.length all in
  let head_lines, tail_lines =
    if (not truncated) || n <= cap then (all, [])
    else
      ( List.filteri (fun i _ -> i < cap) all,
        List.filteri (fun i _ -> i >= n - cap) all )
  in
  {
    full_output = full;
    truncated;
    head = List.map live_line_of_string head_lines;
    tail = List.map live_line_of_string tail_lines;
    current = { previous = partial; write = "" };
    completed_lines = o.completed_lines + List.length complete;
    has_partial_line = partial <> "";
  }

let live_output_total_lines o =
  o.completed_lines + if o.has_partial_line then 1 else 0

let live_output_retained_lines o =
  if o.truncated then
    List.length o.head + List.length o.tail
    + if o.has_partial_line then 1 else 0
  else live_output_total_lines o

let live_output_omitted o =
  max 0 (live_output_total_lines o - live_output_retained_lines o)

let ellipsis_text omitted =
  let noun = if omitted = 1 then "line" else "lines" in
  Printf.sprintf "… +%d %s" omitted noun

(* lines(): preview rows, no omission marker. *)
let live_output_lines o =
  List.map live_line_render o.head
  @ List.map live_line_render o.tail
  @ if o.has_partial_line then
      [ strip_trailing_cr (pending_render o.current) ]
    else []

(* transcript_lines(): omission marker between head/tail. *)
let live_output_transcript_lines o =
  if not o.truncated then
    let parts =
      List.map strip_trailing_cr
        (String.split_on_char '\n' o.full_output)
    in
    match List.rev parts with
    | "" :: rest when o.full_output <> "" -> List.rev rest
    | _ -> if o.full_output = "" then [] else parts
  else
  List.map live_line_render o.head
  @ (let omitted = live_output_omitted o in
     if omitted > 0 then [ ellipsis_text omitted ] else [])
  @ List.map live_line_render o.tail
  @ if o.has_partial_line then
      [ strip_trailing_cr (pending_render o.current) ]
    else []

(* ---- output_line.rs: ANSI stripping ---- *)
(* plain_output_text removes OSC and CSI sequences. *)
let strip_ansi s =
  let n = String.length s in
  let buf = Buffer.create n in
  let rec go i =
    if i >= n then ()
    else if s.[i] = '\x1b' && i + 1 < n && s.[i + 1] = ']' then
      (* OSC: until BEL or ST (ESC \) *)
      let rec osc j =
        if j >= n then n
        else if s.[j] = '\x07' then j + 1
        else if s.[j] = '\x1b' && j + 1 < n && s.[j + 1] = '\\' then
          j + 2
        else osc (j + 1)
      in
      go (osc (i + 2))
    else if s.[i] = '\x1b' && i + 1 < n && s.[i + 1] = '[' then
      (* CSI: params/intermediates then final @-~ *)
      let rec csi j =
        if j >= n then n
        else if s.[j] >= '@' && s.[j] <= '~' then j + 1
        else csi (j + 1)
      in
      go (csi (i + 2))
    else if s.[i] = '\x1b' then go (i + 1)
    else (
      Buffer.add_char buf s.[i];
      go (i + 1))
  in
  go 0;
  Buffer.contents buf

let plain_output_text line = strip_ansi line
let command_output_line raw = strip_ansi raw

(* ---- model.rs ---- *)
type command_output = {
  exit_code : int;
  aggregated_output : string;
  live : live_output option;
}

let command_output_new exit_code aggregated_output =
  { exit_code; aggregated_output; live = None }

let output_line_counts o =
  let lines = String.split_on_char '\n' o.aggregated_output in
  (List.length lines, String.length o.aggregated_output)

type parsed_command_kind =
  | Parsed_read
  | Parsed_search
  | Parsed_list_files
  | Parsed_unknown

type parsed_command = {
  kind : parsed_command_kind;
  cmd : string;
  path : string option;
  query : string option;
}

type exec_source = Source_agent | Source_user_shell | Source_unified_exec

type exec_call = {
  call_id : string;
  command : string list;
  parsed : parsed_command list;
  output : command_output option;
  source : exec_source;
  duration_ms : int option;
  interaction_input : string option;
}

let call_is_exploring c =
  c.parsed <> []
  && List.for_all (fun p -> p.kind <> Parsed_unknown) c.parsed

let call_is_user_shell c = c.source = Source_user_shell
let call_is_unified_interaction c = c.interaction_input <> None
let call_completed c = c.output <> None

type exec_cell = {
  group : exec_call Codex_history_cell_variants.activity_group;
  animations_enabled : bool;
}

let exec_cell_new call animations_enabled =
  {
    group = Codex_history_cell_variants.group_new [ call ];
    animations_enabled;
  }

let exec_add_call cell call =
  if List.exists (fun c -> c.call_id = call.call_id) cell.group.calls
  then (cell, false)
  else
    ( {
        cell with
        group =
          {
            cell.group with
            calls = cell.group.calls @ [ call ];
          };
      },
      true )

let exec_complete_call cell call_id output =
  if List.exists (fun c -> c.call_id = call_id) cell.group.calls then
    ( {
        cell with
        group =
          {
            cell.group with
            calls =
              List.map
                (fun c ->
                  if c.call_id = call_id then
                    { c with output = Some output }
                  else c)
                cell.group.calls;
          };
      },
      true )
  else (cell, false)

let exec_append_output cell call_id chunk =
  if List.exists (fun c -> c.call_id = call_id) cell.group.calls then
    ( {
        cell with
        group =
          {
            cell.group with
            calls =
              List.map
                (fun c ->
                  if c.call_id <> call_id then c
                  else
                    let out =
                      Option.value c.output
                        ~default:(command_output_new 0 "")
                    in
                    {
                      c with
                      output =
                        Some
                          {
                            out with
                            aggregated_output =
                              out.aggregated_output ^ chunk;
                          };
                    })
                cell.group.calls;
          };
      },
      true )
  else (cell, false)

let exec_is_active cell =
  List.exists (fun c -> not (call_completed c)) cell.group.calls

let exec_is_exploring cell =
  cell.group.calls <> []
  && List.for_all call_is_exploring cell.group.calls

let exec_should_flush cell = not (exec_is_active cell)

let exec_mark_failed cell =
  {
    cell with
    group =
      {
        cell.group with
        calls =
          List.map
            (fun c ->
              if call_completed c then c
              else { c with output = Some (command_output_new 1 "") })
            cell.group.calls;
      };
  }

let exec_prepend cell older =
  {
    cell with
    group = Codex_history_cell_variants.group_prepend cell.group older.group;
  }

(* append_completed merges only when newer is fully done. *)
let exec_append_completed cell newer =
  if exec_is_active newer then Error newer
  else
    Ok
      {
        cell with
        group =
          {
            cell.group with
            calls = cell.group.calls @ newer.group.calls;
          };
      }

(* ---- render.rs labels ---- *)
(* Exploring verbs: running vs completed tense. *)
let exploring_verb ~running = function
  | Parsed_read -> if running then "Reading" else "Read"
  | Parsed_search ->
      if running then "Searching for" else "Searched for"
  | Parsed_list_files ->
      if running then "Listing files in" else "Listed files in"
  | Parsed_unknown -> if running then "Running" else "Ran"

let exploring_title call =
  let running = not (call_completed call) in
  match call.parsed with
  | [ p ] ->
      let target =
        match (p.kind, p.query, p.path) with
        | Parsed_search, Some q, _ -> q
        | _, _, Some path -> path
        | _ -> p.cmd
      in
      exploring_verb ~running p.kind ^ " " ^ target
  | _ ->
      (if running then "Running" else "Ran")
      ^ " " ^ String.concat " " call.command

let exec_title call =
  if call_is_exploring call then exploring_title call
  else
    let verb =
      if call_completed call then "Ran" else "Running"
    in
    verb ^ " " ^ String.concat " " call.command

let nonzero_exit_label cell =
  let nonzero =
    List.length
      (List.filter
         (fun c ->
           match c.output with
           | Some o -> o.exit_code <> 0
           | None -> false)
         cell.group.calls)
  in
  if nonzero = 0 then ""
  else
    Printf.sprintf " · %d nonzero exit%s" nonzero
      (if nonzero = 1 then "" else "s")

let exec_header cell =
  match cell.group.calls with
  | [] -> "• Ran"
  | [ call ] -> "• " ^ exec_title call ^ nonzero_exit_label cell
  | calls ->
      let running = exec_is_active cell in
      Printf.sprintf "• %s %d commands%s"
        (if running then "Running" else "Ran")
        (List.length calls) (nonzero_exit_label cell)

type output_lines_params = {
  line_limit : int;
  only_err : bool;
  include_angle_pipe : bool;
  include_prefix : bool;
}

let default_output_params =
  {
    line_limit = tool_call_max_lines;
    only_err = false;
    include_angle_pipe = false;
    include_prefix = true;
  }

type output_lines_result = {
  out_lines : string list;
  omitted : int option;
}

(* output_lines: head/tail truncation with ellipsis row;
   only_err suppresses output for exit 0. *)
let output_lines output params =
  match output with
  | None -> { out_lines = []; omitted = None }
  | Some o when params.only_err && o.exit_code = 0 ->
      { out_lines = []; omitted = None }
  | Some o ->
      let raw =
        match o.live with
        | Some live when live.truncated -> live_output_lines live
        | _ ->
            String.split_on_char '\n' o.aggregated_output
            |> List.map plain_output_text
      in
      let raw =
        match List.rev raw with
        | "" :: rest -> List.rev rest
        | _ -> raw
      in
      let n = List.length raw in
      let kept, omitted =
        if n <= params.line_limit then (raw, None)
        else
          let head = params.line_limit / 2 in
          let tail = params.line_limit - head in
          ( List.filteri (fun i _ -> i < head) raw
            @ [ ellipsis_text (n - params.line_limit) ]
            @ List.filteri (fun i _ -> i >= n - tail) raw,
            Some (n - params.line_limit) )
      in
      let prefixed =
        List.mapi
          (fun i l ->
            if not params.include_prefix then l
            else if i = 0 && params.include_angle_pipe then
              "  └ " ^ l
            else output_prefix ^ l)
          kept
      in
      { out_lines = prefixed; omitted }

let output_ellipsis_line omitted =
  output_prefix ^ ellipsis_text omitted

(* summarize_interaction_input: first line, capped at
   MAX_INTERACTION_PREVIEW_CHARS, escaped newlines. *)
let summarize_interaction_input input =
  let first =
    match String.split_on_char '\n' input with
    | l :: _ -> l
    | [] -> ""
  in
  let s =
    if String.length first > max_interaction_preview_chars then
      String.sub first 0 max_interaction_preview_chars ^ "..."
    else first
  in
  s

let format_unified_exec_interaction command input =
  let display = String.concat " " command in
  match input with
  | None -> Printf.sprintf "Waited for `%s`" display
  | Some text ->
      Printf.sprintf "Interacted with `%s`, sent `%s`" display
        (summarize_interaction_input text)

(* truncate_lines_middle keeps omitted count in line units. *)
let truncate_lines_middle lines max_rows =
  let n = List.length lines in
  if n <= max_rows then lines
  else if max_rows <= 0 then []
  else
    let head = max_rows / 2 in
    let tail = max_rows - head - 1 in
    List.filteri (fun i _ -> i < head) lines
    @ [ ellipsis_text (n - head - tail) ]
    @ List.filteri (fun i _ -> i >= n - tail) lines

let limit_lines_from_start lines keep =
  List.filteri (fun i _ -> i < keep) lines

(* ---- compact.rs ---- *)
let compact_command_lines cell _width =
  let header =
    match cell.group.calls with
    | [ call ] when call_completed call ->
        let code = (Option.get call.output).exit_code in
        if code = 0 then "• " ^ exec_title call
        else
          Printf.sprintf "• %s (exit %d)" (exec_title call) code
    | _ -> exec_header cell
  in
  let body =
    List.concat_map
      (fun call ->
        (output_lines call.output default_output_params).out_lines)
      cell.group.calls
  in
  header
  :: (match body with
      | [] -> [ "  └ (no output)" ]
      | lines -> lines)

let command_disclosure cell _width =
  let total =
    List.fold_left
      (fun acc call ->
        acc
        + match call.output with
          | Some o -> fst (output_line_counts o)
          | None -> 0)
      0 cell.group.calls
  in
  if total > tool_call_max_lines then
    Some
      (Codex_history_cell_variants.Output_lines (total - tool_call_max_lines))
  else None

(* ---- transcript.rs ---- *)
let transcript_lines cell =
  List.concat_map
    (fun call ->
      ("$ " ^ String.concat " " call.command)
      :: (match call.output with
          | Some o ->
              String.split_on_char '\n' o.aggregated_output
              @ (match call.duration_ms with
                 | Some ms ->
                     [
                       Printf.sprintf "  • %s"
                         (Codex_text.format_elapsed (ms / 1000));
                     ]
                 | None -> [])
          | None -> []))
    cell.group.calls
