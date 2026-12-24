(* Streaming depth transcription (T7 stub-clearing round).
   Upstream: codex-rs/tui/src/streaming/{mod,chunking,
   code_fence,commit_tick,controller,prose_preview,render,
   table_holdback}.rs at 52baeae.
   ococ reuse: lib/mini_live.ml streaming footer is the
   engine at wiring; chunking/holdback policy is codex. *)

(* ---- chunking.rs: adaptive smooth/catch-up policy ---- *)
let enter_queue_depth_lines = 8
let enter_oldest_age_ms = 120
let exit_queue_depth_lines = 2
let exit_oldest_age_ms = 40
let exit_hold_ms = 250
let reenter_catch_up_hold_ms = 250
let severe_queue_depth_lines = 64
let severe_oldest_age_ms = 300

type chunking_mode = Smooth | Catch_up

type queue_snapshot = {
  queued_lines : int;
  oldest_age_ms : int option;
}

type drain_plan = Single | Batch of int

type chunking_decision = {
  mode : chunking_mode;
  entered_catch_up : bool;
  drain_plan : drain_plan;
}

type chunking_policy = {
  mode : chunking_mode;
  below_exit_threshold_since_ms : int option;
  last_catch_up_exit_at_ms : int option;
}

let chunking_policy_new =
  {
    mode = Smooth;
    below_exit_threshold_since_ms = None;
    last_catch_up_exit_at_ms = None;
  }

let chunking_reset _ = chunking_policy_new

let should_enter_catch_up s =
  s.queued_lines >= enter_queue_depth_lines
  || (match s.oldest_age_ms with
      | Some age -> age >= enter_oldest_age_ms
      | None -> false)

let should_exit_catch_up s =
  s.queued_lines <= exit_queue_depth_lines
  &&
  match s.oldest_age_ms with
  | Some age -> age <= exit_oldest_age_ms
  | None -> true

let is_severe_backlog s =
  s.queued_lines >= severe_queue_depth_lines
  || (match s.oldest_age_ms with
      | Some age -> age >= severe_oldest_age_ms
      | None -> false)

let reentry_hold_active p now_ms =
  match p.last_catch_up_exit_at_ms with
  | Some exited -> now_ms - exited < reenter_catch_up_hold_ms
  | None -> false

(* decide: smooth drains one line per tick; catch-up drains
   the whole backlog in a batch (faster pacing when severe
   is the tick scheduler's concern, plan is Batch). Exit
   needs the below-threshold condition held for exit_hold;
   re-entry is held after an exit unless severe. *)
let chunking_decide p snapshot now_ms =
  if snapshot.queued_lines = 0 then
    (* upstream decide: empty queue resets to Smooth at
       once, noting the exit time only from CatchUp so the
       re-entry hold still applies *)
    ( { mode = Smooth;
        below_exit_threshold_since_ms = None;
        last_catch_up_exit_at_ms =
          (if p.mode = Catch_up then Some now_ms
           else p.last_catch_up_exit_at_ms) },
      { mode = Smooth; entered_catch_up = false;
        drain_plan = Single } )
  else
  match p.mode with
  | Smooth ->
      if
        should_enter_catch_up snapshot
        && (is_severe_backlog snapshot
           || not (reentry_hold_active p now_ms))
      then
        ( { p with mode = Catch_up; below_exit_threshold_since_ms = None },
          {
            mode = Catch_up;
            entered_catch_up = true;
            drain_plan = Batch snapshot.queued_lines;
          } )
      else
        ( p,
          { mode = Smooth; entered_catch_up = false; drain_plan = Single }
        )
  | Catch_up ->
      if should_exit_catch_up snapshot then
        let since =
          Option.value p.below_exit_threshold_since_ms ~default:now_ms
        in
        if now_ms - since >= exit_hold_ms then
          ( {
              mode = Smooth;
              below_exit_threshold_since_ms = None;
              last_catch_up_exit_at_ms = Some now_ms;
            },
            {
              mode = Smooth;
              entered_catch_up = false;
              drain_plan = Single;
            } )
        else
          ( { p with below_exit_threshold_since_ms = Some since },
            {
              mode = Catch_up;
              entered_catch_up = false;
              drain_plan = Batch snapshot.queued_lines;
            } )
      else
        ( { p with below_exit_threshold_since_ms = None },
          {
            mode = Catch_up;
            entered_catch_up = false;
            drain_plan = Batch snapshot.queued_lines;
          } )

(* ---- mod.rs: StreamState queue ---- *)
type queued_line = { line : string; enqueued_at_ms : int }

type stream_state = {
  queued : queued_line list;
  has_text : bool;
}

let stream_state_new = { queued = []; has_text = false }
let stream_clear s = { s with queued = [] }
let stream_is_idle s = s.queued = []
let stream_queued_len s = List.length s.queued

let stream_oldest_age s now_ms =
  match s.queued with
  | [] -> None
  | first :: _ -> Some (now_ms - first.enqueued_at_ms)

let stream_enqueue s now_ms lines =
  {
    queued =
      s.queued
      @ List.map (fun line -> { line; enqueued_at_ms = now_ms }) lines;
    has_text = s.has_text || lines <> [];
  }

(* step drains one line; drain_n clamps to available. *)
let stream_step s =
  match s.queued with
  | [] -> (s, [])
  | first :: rest -> ({ s with queued = rest }, [ first.line ])

let stream_drain_n s n =
  let rec take k = function
    | [] -> ([], [])
    | x :: xs ->
        if k <= 0 then ([], x :: xs)
        else
          let a, b = take (k - 1) xs in
          (x :: a, b)
  in
  let taken, rest = take n s.queued in
  ({ s with queued = rest }, List.map (fun q -> q.line) taken)

(* ---- commit_tick.rs ---- *)
type commit_tick_scope = Any_mode | Catch_up_only | Replay

type commit_tick_output = {
  cells : string list list;
  has_controller : bool;
  all_idle : bool;
}

let commit_tick_empty =
  { cells = []; has_controller = false; all_idle = true }

let max_duration a b =
  match (a, b) with
  | Some x, Some y -> Some (max x y)
  | Some _ as x, None -> x
  | None, y -> y

(* Resolve plan then drain: Single = one line, Batch n =
   up to n; scope Catch_up_only skips smooth ticks. *)
let run_commit_tick ~policy ~snapshot ~now_ms ~scope state =
  let policy', decision = chunking_decide policy snapshot now_ms in
  if scope = Catch_up_only && decision.mode = Smooth then
    (policy', state, commit_tick_empty)
  else
    let state', lines =
      match decision.drain_plan with
      | Single -> stream_step state
      | Batch n -> stream_drain_n state n
    in
    ( policy',
      state',
      {
        cells = (if lines = [] then [] else [ lines ]);
        has_controller = true;
        all_idle = stream_is_idle state';
      } )

(* ---- table_holdback.rs ---- *)
type table_holdback_state = No_table | Pending_header | Confirmed_table

type fence_kind = No_fence | Backtick_fence | Tilde_fence

let fence_kind_of_line line =
  let t = String.trim line in
  if String.length t >= 3 && String.sub t 0 3 = "```" then
    Backtick_fence
  else if String.length t >= 3 && String.sub t 0 3 = "~~~" then
    Tilde_fence
  else No_fence

(* A table candidate row contains '|' and is not blank;
   separator row cells are dashes/colons/spaces/pipes. *)
let table_candidate_text line =
  if String.contains line '|' && String.trim line <> "" then
    Some (String.trim line)
  else None

(* table_detect.rs is_table_delimiter_line via the
   markdown module's segment rule (>= 3 dashes). *)
let is_table_separator line =
  Codex_markdown.is_table_separator line

(* Scan completed lines outside fences: candidate followed
   by separator confirms a table; trailing candidate alone
   is Pending_header (held back from commit). *)
let table_holdback_state source =
  let lines = String.split_on_char '\n' source in
  let rec go fence prev_candidate = function
    | [] -> if prev_candidate then Pending_header else No_table
    | line :: rest -> (
        let fk = fence_kind_of_line line in
        match (fence, fk) with
        | No_fence, (Backtick_fence | Tilde_fence) ->
            go fk false rest
        | (Backtick_fence | Tilde_fence), fk' when fk' = fence ->
            go No_fence false rest
        | (Backtick_fence | Tilde_fence), _ -> go fence false rest
        | No_fence, No_fence ->
            if prev_candidate && is_table_separator line then
              Confirmed_table
            else
              go No_fence (table_candidate_text line <> None) rest)
  in
  go No_fence false lines

let allows_prose_preview = function
  | No_table -> true
  | Pending_header | Confirmed_table -> false

type table_scanner = {
  source_offset : int;
  fence : fence_kind;
  pending_header_start : int option;
  confirmed_table_start : int option;
  in_table : bool;
}

let table_scanner_new =
  {
    source_offset = 0;
    fence = No_fence;
    pending_header_start = None;
    confirmed_table_start = None;
    in_table = false;
  }

let table_scanner_state s =
  if s.in_table then Confirmed_table
  else if s.pending_header_start <> None then Pending_header
  else No_table

let table_scanner_push_line s line =
  let offset = s.source_offset + String.length line + 1 in
  let fk = fence_kind_of_line line in
  match (s.fence, fk) with
  | No_fence, (Backtick_fence | Tilde_fence) ->
      { s with source_offset = offset; fence = fk;
               pending_header_start = None }
  | (Backtick_fence | Tilde_fence), fk' when fk' = s.fence ->
      { s with source_offset = offset; fence = No_fence }
  | (Backtick_fence | Tilde_fence), _ ->
      { s with source_offset = offset }
  | No_fence, No_fence ->
      if s.pending_header_start <> None && is_table_separator line then
        {
          s with
          source_offset = offset;
          confirmed_table_start = s.pending_header_start;
          pending_header_start = None;
          in_table = true;
        }
      else if s.in_table && table_candidate_text line = None then
        {
          s with
          source_offset = offset;
          in_table = false;
          confirmed_table_start = None;
        }
      else if table_candidate_text line <> None && not s.in_table then
        {
          s with
          source_offset = offset;
          pending_header_start = Some s.source_offset;
        }
      else
        { s with source_offset = offset; pending_header_start = None }

(* ---- code_fence.rs ---- *)
type open_code_fence = {
  marker : char;
  marker_len : int;
  language : string;
  content_start : int;
  source_len : int;
  theme_revision : int;
}

(* Detect an unclosed fence in source: last fence opener
   without a closing line of >= marker_len same marker. *)
let detect_open_fence source theme_revision =
  let lines = String.split_on_char '\n' source in
  let rec go offset open_ = function
    | [] -> open_
    | line :: rest ->
        let t = String.trim line in
        let marker_len c =
          let rec count i =
            if i < String.length t && t.[i] = c then count (i + 1)
            else i
          in
          count 0
        in
        let next =
          if String.length t >= 3 && (t.[0] = '`' || t.[0] = '~') then
            let c = t.[0] in
            let n = marker_len c in
            if n < 3 then open_
            else
              match open_ with
              | Some f when f.marker = c && n >= f.marker_len -> None
              | Some _ -> open_
              | None ->
                  let language =
                    String.trim
                      (String.sub t n (String.length t - n))
                  in
                  Some
                    {
                      marker = c;
                      marker_len = n;
                      language;
                      content_start = offset + String.length line + 1;
                      source_len = String.length source;
                      theme_revision;
                    }
          else open_
        in
        go (offset + String.length line + 1) next rest
  in
  go 0 None lines

let has_possible_closing_line source marker marker_len =
  String.split_on_char '\n' source
  |> List.exists (fun line ->
         let t = String.trim line in
         String.length t >= marker_len
         && String.for_all (fun c -> c = marker)
              (String.sub t 0 marker_len))

(* ---- prose_preview.rs ---- *)
let max_preview_bytes = 8192

type preview_mode = Preview_prose of string | Preview_math

type attribute_state = Attr_key | Attr_value_start | Attr_unquoted
  | Attr_quoted of char

type prose_preview = {
  preview_lines : string list;
  scanned_len : int;
  safe_len : int;
  rich_safe_len : int;
  has_pipe : bool;
}

let prose_preview_new =
  {
    preview_lines = [];
    scanned_len = 0;
    safe_len = 0;
    rich_safe_len = 0;
    has_pipe = false;
  }

(* Safe length = up to last complete line, capped at
   MAX_PREVIEW_BYTES; pipe presence flags possible tables. *)
let prose_preview_update _p source =
  let capped =
    if String.length source > max_preview_bytes then
      String.sub source 0 max_preview_bytes
    else source
  in
  let safe =
    match String.rindex_opt capped '\n' with
    | Some i -> i + 1
    | None -> 0
  in
  {
    preview_lines =
      (if safe = 0 then []
       else
         String.split_on_char '\n' (String.sub capped 0 safe)
         |> List.filter (fun l -> l <> ""));
    scanned_len = String.length capped;
    safe_len = safe;
    rich_safe_len = safe;
    has_pipe = String.contains capped '|';
  }

let is_math_delimiter line =
  let t = String.trim line in
  t = "$$" || t = "\\[" || t = "\\]"

(* ---- render.rs ---- *)
type streaming_render = {
  list_spacing : string;
  rendered_lines : string list;
  pending_math_start : int option;
  mutable_fence_start : int option;
  completed_source_len : int;
  stable_source_len : int;
  normalized_prefix_len : int;
  stable_rendered_len : int;
  has_reference_link_definition : bool;
  has_inline_visualization_directive : bool;
  open_fence : open_code_fence option;
}

let streaming_render_new =
  {
    list_spacing = "tight";
    rendered_lines = [];
    pending_math_start = None;
    mutable_fence_start = None;
    completed_source_len = 0;
    stable_source_len = 0;
    normalized_prefix_len = 0;
    stable_rendered_len = 0;
    has_reference_link_definition = false;
    has_inline_visualization_directive = false;
    open_fence = None;
  }

let streaming_render_clear r =
  { streaming_render_new with list_spacing = r.list_spacing }

(* ---- controller.rs ---- *)
type stream_core = {
  state : stream_state;
  width : int option;
  render : streaming_render;
  preview : prose_preview;
  enqueued_stable_len : int;
  emitted_stable_len : int;
  cwd : string;
  render_mode : string;
  holdback : table_scanner;
  source : string;
}

type stream_controller = {
  core : stream_core;
  emitted_cells : int;
}

type plan_controller = {
  plan_core : stream_core;
  plan_emitted_cells : int;
}

type finalized_plan = { plan_source : string; plan_cells : int }

let core_new ~width ~cwd =
  {
    state = stream_state_new;
    width;
    render = streaming_render_new;
    preview = prose_preview_new;
    enqueued_stable_len = 0;
    emitted_stable_len = 0;
    cwd;
    render_mode = "rich";
    holdback = table_scanner_new;
    source = "";
  }

let controller_new ~width ~cwd =
  { core = core_new ~width ~cwd; emitted_cells = 0 }

let plan_controller_new ~width ~cwd =
  { plan_core = core_new ~width ~cwd; plan_emitted_cells = 0 }

(* push_delta: append source, enqueue newly stable complete
   lines (not in open fence, not a pending table header).
   Returns whether anything changed. *)
let core_push_delta core delta =
  if delta = "" then (core, false)
  else
    let source = core.source ^ delta in
    let fence = detect_open_fence source 0 in
    let holdback_state = table_holdback_state source in
    let lines = String.split_on_char '\n' source in
    let complete =
      match List.rev lines with
      | _tail :: rest -> List.rev rest
      | [] -> []
    in
    let stable_count =
      let n = List.length complete in
      let n =
        if fence <> None then
          (* hold everything from the fence opener on *)
          let rec find i = function
            | [] -> n
            | l :: rest ->
                if fence_kind_of_line l <> No_fence then i
                else find (i + 1) rest
          in
          find 0 complete
        else n
      in
      if holdback_state = Pending_header && n > 0 then n - 1 else n
    in
    let already = core.enqueued_stable_len in
    let newly =
      List.filteri (fun i _ -> i >= already && i < stable_count) complete
    in
    ( {
        core with
        source;
        state = stream_enqueue core.state 0 newly;
        enqueued_stable_len = max already stable_count;
        preview = prose_preview_update core.preview source;
        render =
          {
            core.render with
            open_fence = fence;
            completed_source_len = String.length source;
          };
      },
      true )

let controller_push c delta =
  let core, changed = core_push_delta c.core delta in
  ({ c with core }, changed)

let controller_has_text c = c.core.source <> ""
let controller_queued_lines c = stream_queued_len c.core.state
let controller_is_idle c = stream_is_idle c.core.state

let controller_on_commit_tick c =
  let state, lines = stream_step c.core.state in
  let emitted =
    if lines = [] then c.emitted_cells else c.emitted_cells + 1
  in
  ( { core = { c.core with state }; emitted_cells = emitted },
    (if lines = [] then None else Some lines),
    lines <> [] )

let controller_on_commit_tick_batch c max_lines =
  if max_lines <= 0 then (c, None, false)
  else
    let state, lines = stream_drain_n c.core.state max_lines in
    let emitted =
      if lines = [] then c.emitted_cells else c.emitted_cells + 1
    in
    ( { core = { c.core with state }; emitted_cells = emitted },
      (if lines = [] then None else Some lines),
      lines <> [] )

(* finalize: flush queued + remaining tail as final cell and
   return full source. *)
let controller_finalize c =
  let queued = List.map (fun q -> q.line) c.core.state.queued in
  let tail_lines =
    let lines = String.split_on_char '\n' c.core.source in
    List.filteri (fun i _ -> i >= c.core.enqueued_stable_len) lines
    |> List.filter (fun l -> l <> "")
  in
  let cell_lines = queued @ tail_lines in
  ( { c with core = { c.core with state = stream_clear c.core.state } },
    (if cell_lines = [] then None else Some cell_lines),
    if c.core.source = "" then None else Some c.core.source )

let controller_tail_lines c =
  let lines = String.split_on_char '\n' c.core.source in
  List.filteri (fun i _ -> i >= c.core.enqueued_stable_len) lines

let controller_has_live_tail c =
  List.exists (fun l -> l <> "") (controller_tail_lines c)

let controller_set_width c width =
  { c with core = { c.core with width } }

let controller_clear_queue c =
  { c with core = { c.core with state = stream_clear c.core.state } }

let plan_finalize p =
  ( p,
    {
      plan_source = p.plan_core.source;
      plan_cells = p.plan_emitted_cells;
    } )
