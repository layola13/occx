(* Two-region streaming controllers for agent messages and
   proposed plans.
   Upstream: streaming/controller.rs lines 1-952 (40
   residual declarations) at 52baeae.  Rendered lines are
   plain text lines; markdown rendering, holdback scanning,
   prose preview and reference-definition detection are
   host hooks on the core, while stable/tail partitioning,
   queue bookkeeping, resize/mode recompute and emit
   styling follow upstream guard order.
   ococ overlap: mini_live scrollback queue shapes;
   holdback and tail invariants are codex. *)

type render_mode = Rich | Raw
type list_spacing = Compact | Comfortable

type table_holdback_state =
  | No_table
  | Pending_header of int
  | Confirmed_table of int

type preview_mode = Preview_math | Preview_prose of render_mode

type host_hooks = {
  render_source :
    string -> int option -> render_mode -> list_spacing -> string list;
  scan_holdback : string -> int -> table_holdback_state;
  allows_prose_preview : table_holdback_state -> bool;
  preview_lines : string -> int option -> preview_mode -> string list;
  has_reference_definitions : string -> bool;
}

let default_render_source source _width _mode _spacing =
  if source = "" then []
  else
    let parts = String.split_on_char '\n' source in
    match List.rev parts with
    | "" :: rest -> List.rev rest
    | _ -> parts

let default_hooks =
  { render_source = default_render_source;
    scan_holdback = (fun _source _completed -> No_table);
    allows_prose_preview =
      (function No_table -> true | _ -> false);
    preview_lines =
      (fun pending _width _mode ->
        if pending = "" then [] else [ pending ]);
    has_reference_definitions = (fun _source -> false) }

type collector = {
  mutable buffer : string;
  mutable committed_source_len : int;
  mutable collector_width : int option;
}

type stream_state = {
  collector : collector;
  mutable has_text : bool;
  mutable queued : (string * int) list;
}

type streaming_render = {
  mutable lines : string list;
  mutable completed_source_len : int;
  mutable mutable_fence_start : int option;
  mutable pending_math_start : int option;
  mutable has_reference_link_definition : bool;
  mutable list_spacing : list_spacing;
}

type prose_preview = { mutable preview : string list }

type stable_prefix_len_cache = {
  cache_source_start : int;
  cache_width : int option;
  cache_stable_prefix_len : int;
}

type stream_core = {
  state : stream_state;
  mutable width : int option;
  render : streaming_render;
  mutable preview : prose_preview;
  mutable enqueued_stable_len : int;
  mutable emitted_stable_len : int;
  cwd : string;
  inline_visualization_context : string option;
  mutable render_mode : render_mode;
  mutable stable_prefix_len_cache : stable_prefix_len_cache option;
  mutable holdback_state : table_holdback_state;
  hooks : host_hooks;
  mutable now_ms : int;
}

let collector_new width =
  { buffer = ""; committed_source_len = 0; collector_width = width }

let collector_push_delta collector delta =
  collector.buffer <- collector.buffer ^ delta

let collector_commit_complete_source collector =
  match String.rindex_opt collector.buffer '\n' with
  | None -> None
  | Some idx ->
      let commit_end = idx + 1 in
      let commit_start = collector.committed_source_len in
      if commit_end <= commit_start then None
      else (
        collector.committed_source_len <- commit_end;
        Some (commit_start, commit_end))

let committed_source core =
  String.sub core.state.collector.buffer 0
    core.state.collector.committed_source_len

let pending_source core =
  let collector = core.state.collector in
  String.sub collector.buffer collector.committed_source_len
    (String.length collector.buffer - collector.committed_source_len)

let finalize_and_take_source core =
  let collector = core.state.collector in
  let out = collector.buffer in
  let out =
    if out <> "" && out.[String.length out - 1] <> '\n' then
      out ^ "\n"
    else out
  in
  collector.buffer <- "";
  collector.committed_source_len <- 0;
  out

let queue_enqueue core lines =
  core.state.queued <-
    core.state.queued
    @ List.map (fun line -> (line, core.now_ms)) lines

let queue_clear core = core.state.queued <- []
let queued_len core = List.length core.state.queued

let queue_step core =
  match core.state.queued with
  | [] -> []
  | (line, _) :: rest ->
      core.state.queued <- rest;
      [ line ]

let queue_drain_n core max_lines =
  let rec take n acc = function
    | rest when n <= 0 -> (List.rev acc, rest)
    | [] -> (List.rev acc, [])
    | (line, _) :: rest -> take (n - 1) (line :: acc) rest
  in
  let drained, rest = take max_lines [] core.state.queued in
  core.state.queued <- rest;
  drained

let render_append core =
  let source = committed_source core in
  core.render.lines <-
    core.hooks.render_source source core.width core.render_mode
      core.render.list_spacing;
  core.render.completed_source_len <- String.length source

let stream_core_new ?(hooks = default_hooks) width cwd render_mode
    inline_visualization_context =
  { state =
      { collector = collector_new width; has_text = false; queued = [] };
    width;
    render =
      { lines = []; completed_source_len = 0;
        mutable_fence_start = None; pending_math_start = None;
        has_reference_link_definition = false;
        list_spacing = Comfortable };
    preview = { preview = [] };
    enqueued_stable_len = 0;
    emitted_stable_len = 0;
    cwd;
    inline_visualization_context;
    render_mode;
    stable_prefix_len_cache = None;
    holdback_state = No_table;
    hooks;
    now_ms = 0 }

let refresh_preview core =
  if not core.state.has_text then false
  else
    let pending = pending_source core in
    let prose_preview =
      core.hooks.allows_prose_preview core.holdback_state
    in
    let starts_with prefix =
      String.length pending >= String.length prefix
      && String.sub pending 0 (String.length prefix) = prefix
    in
    let math =
      core.render_mode = Rich
      && (core.render.pending_math_start <> None
          || (prose_preview
              && (starts_with "$$" || starts_with "\\[")))
    in
    if math || prose_preview then
      let mode =
        if math then Preview_math else Preview_prose core.render_mode
      in
      let updated =
        core.hooks.preview_lines pending core.width mode
      in
      let changed = updated <> core.preview.preview in
      core.preview.preview <- updated;
      changed
    else
      let changed = core.preview.preview <> [] in
      core.preview <- { preview = [] };
      changed

let active_tail_source_start core render_mode =
  if render_mode = Raw then None
  else
    let table_start =
      match core.holdback_state with
      | Confirmed_table start | Pending_header start -> Some start
      | No_table -> None
    in
    let source = committed_source core in
    let source =
      let len = String.length source in
      if len > 0 && source.[len - 1] = '\n' then
        String.sub source 0 (len - 1)
      else source
    in
    let marker_start =
      match String.rindex_opt source '\n' with
      | Some idx -> idx + 1
      | None -> 0
    in
    let marker =
      String.sub source marker_start
        (String.length source - marker_start)
    in
    let trim text =
      let is_space c = c = ' ' || c = '\t' || c = '\r' in
      let start = ref 0 in
      let stop = ref (String.length text) in
      while !start < !stop && is_space text.[!start] do
        incr start
      done;
      while !stop > !start && is_space text.[!stop - 1] do
        decr stop
      done;
      String.sub text !start (!stop - !start)
    in
    let marker = trim marker in
    let marker =
      let start = ref 0 in
      while
        !start < String.length marker
        && (marker.[!start] = '>' || marker.[!start] = ' '
            || marker.[!start] = '\t')
      do
        incr start
      done;
      String.sub marker !start (String.length marker - !start)
    in
    let bare_list_marker =
      marker = "-" || marker = "+" || marker = "*"
      ||
      let len = String.length marker in
      len >= 2
      && (marker.[len - 1] = '.' || marker.[len - 1] = ')')
      &&
      let number = String.sub marker 0 (len - 1) in
      number <> ""
      && String.for_all
           (fun c -> c >= '0' && c <= '9')
           number
    in
    let candidates =
      List.filter_map
        (fun x -> x)
        [ table_start; core.render.mutable_fence_start;
          core.render.pending_math_start;
          (if bare_list_marker then Some marker_start else None) ]
    in
    match candidates with
    | [] -> None
    | first :: rest -> Some (List.fold_left min first rest)

let stable_prefix_len_for_source_start core source_start =
  match core.stable_prefix_len_cache with
  | Some cache
    when cache.cache_source_start = source_start
         && cache.cache_width = core.width ->
      cache.cache_stable_prefix_len
  | _ ->
      let source = committed_source core in
      let prefix =
        String.sub source 0 (min source_start (String.length source))
      in
      let stable_prefix_len =
        List.length
          (core.hooks.render_source prefix core.width Rich
             core.render.list_spacing)
      in
      core.stable_prefix_len_cache <-
        Some
          { cache_source_start = source_start;
            cache_width = core.width;
            cache_stable_prefix_len = stable_prefix_len };
      stable_prefix_len

let tail_budget_from_source_start core source_start =
  if source_start = 0 then List.length core.render.lines
  else
    let source_start =
      min source_start (String.length (committed_source core))
    in
    let stable_prefix_len =
      stable_prefix_len_for_source_start core source_start
    in
    max 0 (List.length core.render.lines - stable_prefix_len)

let active_tail_budget_lines core =
  if core.render_mode = Raw then 0
  else
    match active_tail_source_start core core.render_mode with
    | None -> 0
    | Some start -> tail_budget_from_source_start core start

let compute_target_stable_len core =
  let tail_budget = active_tail_budget_lines core in
  max core.emitted_stable_len
    (max 0 (List.length core.render.lines - tail_budget))

let slice_lines lines start stop =
  List.filteri (fun idx _ -> idx >= start && idx < stop) lines

let sync_stable_queue core =
  let target = compute_target_stable_len core in
  if target < core.enqueued_stable_len then (
    queue_clear core;
    if core.emitted_stable_len < target then
      queue_enqueue core
        (slice_lines core.render.lines core.emitted_stable_len target);
    core.enqueued_stable_len <- target;
    queued_len core > 0)
  else if target = core.enqueued_stable_len then false
  else (
    queue_enqueue core
      (slice_lines core.render.lines core.enqueued_stable_len target);
    core.enqueued_stable_len <- target;
    true)

let rebuild_stable_queue_from_render core =
  let target = compute_target_stable_len core in
  queue_clear core;
  if core.emitted_stable_len < target then
    queue_enqueue core
      (slice_lines core.render.lines core.emitted_stable_len target);
  core.enqueued_stable_len <- target

let push_delta core delta =
  collector_push_delta core.state.collector delta;
  let first_text = not core.state.has_text in
  (* Upstream delta.trim() is Unicode White_Space, not
     OCaml String.trim (ASCII only). *)
  if
    first_text
    && Codex_markdown_table_render.trim_whitespace delta = ""
  then false
  else (
    core.state.has_text <- true;
    if String.contains delta '\n' then
      core.preview <- { preview = [] };
    let enqueued = ref false in
    if first_text || String.contains delta '\n' then
      (match
         collector_commit_complete_source core.state.collector
       with
       | Some _range ->
           render_append core;
           core.holdback_state <-
             core.hooks.scan_holdback (committed_source core)
               core.render.completed_source_len;
           enqueued := sync_stable_queue core
       | None -> ());
    let preview_changed = refresh_preview core in
    !enqueued || preview_changed)

let finalize_remaining core =
  let source = finalize_and_take_source core in
  let rendered =
    core.hooks.render_source source core.width core.render_mode
      core.render.list_spacing
  in
  let start = min core.emitted_stable_len (List.length rendered) in
  (slice_lines rendered start (List.length rendered), source)

let tick core =
  let step = queue_step core in
  core.emitted_stable_len <-
    core.emitted_stable_len + List.length step;
  step

let tick_batch core max_lines =
  if max_lines = 0 then []
  else
    let step = queue_drain_n core max_lines in
    if step = [] then step
    else (
      core.emitted_stable_len <-
        core.emitted_stable_len + List.length step;
      step)

let is_idle core = core.state.queued = []
let core_queued_lines core = queued_len core

let core_oldest_queued_age core now =
  match core.state.queued with
  | [] -> None
  | (_, enqueued_at) :: _ -> Some (max 0 (now - enqueued_at))

let core_current_tail_lines core =
  let start =
    min core.enqueued_stable_len (List.length core.render.lines)
  in
  slice_lines core.render.lines start (List.length core.render.lines)
  @ core.preview.preview

let has_tail core =
  core.enqueued_stable_len < List.length core.render.lines

let recompute_render core previous_width previous_render_mode =
  let previous_tail_start =
    active_tail_source_start core previous_render_mode
  in
  let source = committed_source core in
  core.render.lines <-
    core.hooks.render_source source core.width core.render_mode
      core.render.list_spacing;
  core.render.completed_source_len <- String.length source;
  core.holdback_state <-
    core.hooks.scan_holdback source
      core.render.completed_source_len;
  let tail_start =
    match previous_tail_start with
    | Some _ as found -> found
    | None -> active_tail_source_start core core.render_mode
  in
  (match tail_start with
   | Some start ->
       let prefix_len width mode =
         List.length
           (core.hooks.render_source
              (String.sub source 0 (min start (String.length source)))
              width mode core.render.list_spacing)
       in
       let previous_prefix_len =
         prefix_len previous_width previous_render_mode
       in
       let prefix_len = prefix_len core.width core.render_mode in
       if core.emitted_stable_len >= previous_prefix_len then
         core.emitted_stable_len <-
           prefix_len
           + (core.emitted_stable_len - previous_prefix_len)
       else
         core.emitted_stable_len <-
           min core.emitted_stable_len prefix_len
   | None -> ());
  core.emitted_stable_len <-
    min core.emitted_stable_len (List.length core.render.lines)

let after_recompute core had_pending_queue had_live_tail =
  if
    had_pending_queue
    && core.emitted_stable_len = List.length core.render.lines
    && core.emitted_stable_len > 0
  then core.emitted_stable_len <- core.emitted_stable_len - 1;
  queue_clear core;
  if
    core.emitted_stable_len > 0
    && (not had_pending_queue) && not had_live_tail
  then (
    core.emitted_stable_len <- List.length core.render.lines;
    core.enqueued_stable_len <- List.length core.render.lines)
  else rebuild_stable_queue_from_render core

let set_width core width =
  if core.width <> width then
    let had_pending_queue = queued_len core > 0 in
    let had_live_tail = has_tail core in
    let previous_width = core.width in
    core.width <- width;
    core.state.collector.collector_width <- width;
    if committed_source core = "" then ignore (refresh_preview core)
    else (
      recompute_render core previous_width core.render_mode;
      ignore (refresh_preview core);
      after_recompute core had_pending_queue had_live_tail)

let core_reset core =
  core.state.collector.buffer <- "";
  core.state.collector.committed_source_len <- 0;
  core.state.has_text <- false;
  queue_clear core;
  core.render.lines <- [];
  core.render.completed_source_len <- 0;
  core.preview <- { preview = [] };
  core.enqueued_stable_len <- 0;
  core.emitted_stable_len <- 0;
  core.stable_prefix_len_cache <- None;
  core.holdback_state <- No_table

let core_set_render_mode core render_mode =
  if core.render_mode <> render_mode then
    let had_pending_queue = queued_len core > 0 in
    let had_live_tail = has_tail core in
    let previous_render_mode = core.render_mode in
    core.render_mode <- render_mode;
    if committed_source core = "" then ignore (refresh_preview core)
    else (
      recompute_render core core.width previous_render_mode;
      ignore (refresh_preview core);
      after_recompute core had_pending_queue had_live_tail)

(* -- StreamController (agent messages) -- *)

type stream_controller = {
  core : stream_core;
  mutable emitted_cells : int;
  mutable file_environment : string option;
}

type emitted_cell = {
  cell_lines : string list;
  cell_first : bool;
  cell_continuation : bool;
}

let stream_controller_new ?hooks width cwd render_mode
    inline_visualization_context =
  { core =
      stream_core_new ?hooks width cwd render_mode
        inline_visualization_context;
    emitted_cells = 0;
    file_environment = None }

let with_list_spacing controller list_spacing =
  controller.core.render.list_spacing <- list_spacing;
  controller

let has_text controller = controller.core.state.has_text
let push controller delta = push_delta controller.core delta

let emit controller lines =
  if lines = [] then None
  else (
    controller.emitted_cells <- controller.emitted_cells + 1;
    Some
      { cell_lines = lines;
        cell_first = controller.emitted_cells = 1;
        cell_continuation = false })

let finalize controller =
  let remaining, source = finalize_remaining controller.core in
  if not (has_text controller) then (
    core_reset controller.core;
    (None, None))
  else
    let out = emit controller remaining in
    core_reset controller.core;
    (out, Some source)

let on_commit_tick controller =
  let step = tick controller.core in
  (emit controller step, is_idle controller.core)

let on_commit_tick_batch controller max_lines =
  let step = tick_batch controller.core max_lines in
  (emit controller step, is_idle controller.core)

let queued_lines controller = core_queued_lines controller.core

let oldest_queued_age controller now =
  core_oldest_queued_age controller.core now

let current_tail_lines controller =
  core_current_tail_lines controller.core

let tail_starts_stream controller =
  controller.emitted_cells = 0
  && controller.core.enqueued_stable_len = 0

let has_live_tail controller = has_tail controller.core
let emitted_cells controller = controller.emitted_cells

let source_snapshot controller =
  committed_source controller.core ^ pending_source controller.core

let needs_scrollback_reflow controller =
  let held_table =
    match controller.core.holdback_state with
    | Confirmed_table _ -> true
    | _ -> false
  in
  if
    (has_live_tail controller && not held_table)
    || controller.core.render.has_reference_link_definition
  then true
  else if
    controller.core.render_mode = Raw
    || pending_source controller.core = ""
  then false
  else
    controller.core.hooks.has_reference_definitions
      (source_snapshot controller)

let clear_queue controller =
  queue_clear controller.core;
  controller.core.enqueued_stable_len <-
    controller.core.emitted_stable_len

let controller_set_width controller width =
  set_width controller.core width

let set_render_mode controller render_mode =
  core_set_render_mode controller.core render_mode

(* -- PlanStreamController (proposed plans) -- *)

type finalized_plan = {
  plan_source : string;
  plan_emitted_cells : int;
}

type plan_stream_controller = {
  plan_core : stream_core;
  mutable plan_emitted_cells : int;
}

let plan_stream_controller_new ?hooks width cwd render_mode =
  { plan_core = stream_core_new ?hooks width cwd render_mode None;
    plan_emitted_cells = 0 }

let plan_emitted_cells controller = controller.plan_emitted_cells

let plan_with_list_spacing controller list_spacing =
  controller.plan_core.render.list_spacing <- list_spacing;
  controller

let plan_push controller delta = push_delta controller.plan_core delta

let render_display_lines controller lines include_bottom_padding =
  let first = controller.plan_emitted_cells = 0 in
  let header =
    if first then [ "\xe2\x80\xa2 Proposed Plan"; " " ] else []
  in
  let plan_lines =
    (if first then [ " " ] else [])
    @ lines
    @ (if include_bottom_padding then [ " " ] else [])
  in
  let plan_lines =
    List.map (fun line -> "  " ^ line) plan_lines
  in
  header @ plan_lines

let plan_emit controller lines include_bottom_padding =
  if lines = [] && not include_bottom_padding then None
  else
    let out_lines =
      render_display_lines controller lines include_bottom_padding
    in
    controller.plan_emitted_cells <-
      controller.plan_emitted_cells + 1;
    Some
      { cell_lines = out_lines;
        cell_first = controller.plan_emitted_cells = 1;
        cell_continuation = controller.plan_emitted_cells > 1 }

let plan_finalize controller =
  let remaining, source = finalize_remaining controller.plan_core in
  if source = "" then (
    core_reset controller.plan_core;
    (None, None))
  else
    let out = plan_emit controller remaining true in
    core_reset controller.plan_core;
    ( out,
      Some
        { plan_source = source;
          plan_emitted_cells = controller.plan_emitted_cells } )

let plan_on_commit_tick controller =
  let step = tick controller.plan_core in
  (plan_emit controller step false, is_idle controller.plan_core)

let plan_on_commit_tick_batch controller max_lines =
  let step = tick_batch controller.plan_core max_lines in
  (plan_emit controller step false, is_idle controller.plan_core)

let plan_queued_lines controller =
  core_queued_lines controller.plan_core

let plan_has_live_tail controller = has_tail controller.plan_core

let plan_current_tail_lines controller =
  core_current_tail_lines controller.plan_core

let plan_tail_starts_stream controller =
  controller.plan_emitted_cells = 0
  && controller.plan_core.enqueued_stable_len = 0

let current_tail_display_lines controller =
  let lines = plan_current_tail_lines controller in
  if lines = [] then []
  else render_display_lines controller lines false

let plan_oldest_queued_age controller now =
  core_oldest_queued_age controller.plan_core now

let plan_clear_queue controller =
  queue_clear controller.plan_core;
  controller.plan_core.enqueued_stable_len <-
    controller.plan_core.emitted_stable_len

let plan_set_width controller width =
  set_width controller.plan_core width

let plan_set_render_mode controller render_mode =
  core_set_render_mode controller.plan_core render_mode
