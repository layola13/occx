(* Thread transcript projection, semantic copy mode, tab
   projection, palette source phases and selection
   clipboard surface.  Upstream: thread_transcript.rs (7
   residual declarations), transcript_view/copy_mode.rs
   (7), transcript_view/text_tabs.rs (7), tui/
   palette_source.rs (7) and tui/selection_clipboard.rs
   (7) non-test bodies at 52baeae.  Host cell/terminal
   effects are explicit plans; grouping, constants and
   guard order follow upstream.  ococ overlap: mini/
   tui_message shapes registered only; no replacement. *)

(* Upstream declarations transcribed: TranscriptCells,
   PendingActivity, RawReasoningVisibility,
   load_session_transcript, thread_to_transcript_cells,
   thread_items_to_transcript_cells, item_to_cells, CopyMode,
   handle_copy_mode_key, move_copy_target,
   select_copy_response, take_matching_code, is_response,
   literal_block_ranges, TabStop, project_link,
   project_column, append_run, append_tab, styled_slice,
   run_ranges, STATUS, ENABLE, DISABLE, Phase,
   before_input_drain, needs_handoff, request_refresh,
   SelectionCopy, EXPLICIT, on_select, copies_clipboard,
   publishes_primary, copy_selection,
   copy_transcript_selection *)

(* ---- thread_transcript.rs ---- *)

type transcript_cells = string list

(* Only one computer or exploration group can be pending. *)
type pending_activity = Computer_group | Exploration_group

type raw_reasoning_visibility = Reasoning_hidden | Reasoning_visible

(* load_session_transcript: read without turns, hydrate the
   full transcript, then project. *)
let load_session_transcript_plan =
  [ "thread_read(include_turns=false)";
    "hydrate_initial_thread_history(FullTranscript)";
    "thread_to_transcript_cells" ]

(* thread_to_transcript_cells: per-turn projection, turn
   errors append as error cells, an empty transcript gets
   the italic dim placeholder. *)
let thread_to_transcript_cells turns =
  let cells =
    List.concat_map
      (fun (items, error) ->
        items
        @ (match error with
           | Some message -> [ "ErrorEvent:" ^ message ]
           | None -> []))
      turns
  in
  if cells = [] then [ "No transcript content available" ]
  else cells

(* Grouping spans hidden reasoning but stops at visible
   content and turn boundaries: reasoning details fold into
   the pending group; fallbacks and non-computer MCP flush;
   computer calls join/start a computer group (flushing
   exploration); commands flush computer, append to
   exploration (replacing on append error) and flush when
   the group says so; other items flush only when they
   project to something. *)
type transcript_item =
  | Item_reasoning
  | Item_fallback
  | Item_mcp_computer
  | Item_mcp_other
  | Item_mcp_unparseable
  | Item_command of bool (* appends to exploration *)
  | Item_visible of bool (* projects non-empty *)

let thread_items_grouping items =
  let flush pending cells =
    match pending with
    | Some Computer_group -> cells @ [ "ComputerActivityCell" ]
    | Some Exploration_group -> cells @ [ "ExecCell" ]
    | None -> cells
  in
  let rec go pending cells = function
    | [] -> flush pending cells
    | Item_reasoning :: rest ->
        if pending <> None then
          go pending (cells @ [ "group_detail" ]) rest
        else go pending (cells @ [ "ReasoningSummaryCell" ]) rest
    | Item_fallback :: rest ->
        go None (flush pending cells @ [ "FallbackCell" ]) rest
    | Item_mcp_unparseable :: rest ->
        go None (flush pending cells) rest
    | Item_mcp_computer :: rest -> (
        match pending with
        | Some Computer_group ->
            go pending (cells @ [ "computer_append" ]) rest
        | Some Exploration_group | None ->
            go (Some Computer_group)
              (flush pending cells @ [ "computer_append" ])
              rest)
    | Item_mcp_other :: rest ->
        go None (flush pending cells @ [ "McpCell" ]) rest
    | Item_command appends :: rest ->
        let pending, cells =
          match pending with
          | Some Computer_group -> (None, flush pending cells)
          | other -> (other, cells)
        in
        if appends then
          go (Some Exploration_group)
            (cells @ [ "exploration_append" ]) rest
        else
          go (Some Exploration_group)
            (flush pending cells) rest
    | Item_visible projects :: rest ->
        if projects then
          go None (flush pending cells @ [ "VisibleCell" ]) rest
        else go pending cells rest
  in
  go None [] items

(* item_to_cells projections: audio inputs warn and omit;
   async replies replace mention decoding; blank agent/plan
   text drops; raw reasoning appends only when visible and
   non-empty, joined by blank lines. *)
let item_to_cells_plan kind =
  match kind with
  | "UserMessage" ->
      [ "warn_audio_omitted"; "async_replies_or_mentions";
        "UserPromptCell+cloud_prompt_id" ]
  | "AgentMessage" ->
      [ "parse_assistant_markdown"; "drop_blank_visible";
        "AgentMarkdownCell+phase+questions" ]
  | "FunctionCallOutput" -> [ "DeliveredPromptCell?" ]
  | "Plan" -> [ "drop_blank"; "ProposedPlanCell" ]
  | "Reasoning" ->
      [ "split_summary"; "append_raw_if_visible";
        "ReasoningSummaryCell(transcript_only)" ]
  | "CommandExecution" -> [ "CommandHistoryCell?" ]
  | _ -> [ "other_items::cells" ]

let reasoning_text ~summary_text ~visibility ~content =
  let text =
    if visibility = Reasoning_visible && content <> [] then
      (if summary_text = "" then ""
       else summary_text ^ "\n\n")
      ^ String.concat "\n\n" content
    else summary_text
  in
  if String.trim text = "" then None else Some text

(* ---- transcript_view/copy_mode.rs ---- *)

type copy_mode = {
  cm_response : (string * string) option;
  cm_whole : bool;
  cm_source : string option;
  cm_label : string;
}

let copy_mode_begin response =
  { cm_response = response; cm_whole = true; cm_source = None;
    cm_label = "Whole response" }

let is_response kind =
  kind = "AgentMarkdownCell" || kind = "ProposedPlanCell"

(* handle_copy_mode_key: k/j/g/G normalize to arrows/Home/
   End; Esc returns to latest; Enter or the copy key copies
   and follows; paging scrolls; anything else just marks
   changed.  No copy mode, no action. *)
let handle_copy_mode_key ~has_mode ~code ~modifiers
    ~is_copy_key =
  if not has_mode then None
  else
    let code =
      match (code, modifiers) with
      | "k", [] -> "Up"
      | "j", [] -> "Down"
      | "g", [] -> "Home"
      | "g", [ "SHIFT" ] -> "End"
      | other, _ -> other
    in
    Some
      (match code with
       | "Up" | "Down" | "Home" | "End" -> "move_copy_target"
       | "Esc" -> "jump_to_latest"
       | "Enter" -> "CopyAndFollow(selected_text)"
       | "PageUp" | "PageDown" -> "handle_scroll_key"
       | _ when is_copy_key -> "CopyAndFollow(selected_text)"
       | _ -> "Changed")

(* move_copy_target direction facts: End first tries the
   whole response; whole mode ignores Down; Home/End are
   edges ignoring the current selection; older scans
   backwards from the current cell inclusive. *)
let copy_move_facts direction =
  let edge = direction = "Home" || direction = "End" in
  let older = direction = "Up" || direction = "End" in
  (edge, older)

let copy_move_blocked ~whole direction =
  let edge, older = copy_move_facts direction in
  whole && not older && not edge

(* Ranges sort by start, wider first at equal starts; the
   target is the last range before the boundary (older) or
   the first after it (newer). *)
let copy_target_index ~ranges ~boundary ~older =
  if older then
    let limit =
      match boundary with Some at -> at | None -> List.length ranges
    in
    if limit = 0 then None else Some (limit - 1)
  else
    let at = match boundary with Some at -> at + 1 | None -> 0 in
    if at < List.length ranges then Some at else None

(* Exhaustion: newer falls back to the whole response;
   older with unloaded history jumps to the first entry. *)
let copy_move_exhausted ~older ~has_unloaded_history =
  if not older then `Select_copy_response
  else if has_unloaded_history then `Jump_to_entry_0
  else `Stay

(* select_copy_response resets to the whole latest response
   when its entry still exists. *)
let select_copy_response mode ~entry_exists ~text_len =
  match mode.cm_response with
  | Some _ when entry_exists ->
      ( { mode with
          cm_whole = true; cm_source = None;
          cm_label = "Whole response" },
        Some (0, text_len) )
  | _ -> (mode, None)

(* take_matching_code matches rendered text, not ordinal
   position, under markdown normalization. *)
let normalize_copy_text text =
  text
  |> String.split_on_char '\n'
  |> List.map (fun line ->
         let rec trim_end i =
           if i > 0
              && (line.[i - 1] = ' ' || line.[i - 1] = '\t'
                  || line.[i - 1] = '\r')
           then trim_end (i - 1)
           else i
         in
         String.sub line 0 (trim_end (String.length line)))
  |> String.concat "\n" |> String.trim

let take_matching_code codes ~displayed =
  let displayed = normalize_copy_text displayed in
  let rec go before = function
    | [] -> None
    | code :: rest ->
        if normalize_copy_text code = displayed then
          Some (code, List.rev before @ rest)
        else go (code :: before) rest
  in
  go [] codes

(* literal_block_ranges: outermost blockquotes and code
   blocks with content; fenced starts are recorded; a user
   message with its own source keeps the raw quote. *)
type literal_event =
  | Quote_start
  | Quote_end
  | Code_start of bool (* fenced *)
  | Code_text of int * int * string
  | Code_end

let literal_block_ranges events =
  let rec go depth code ranges fenced = function
    | [] -> (List.rev ranges, List.rev fenced)
    | Quote_start :: rest ->
        let ranges =
          if depth = 0 then
            ("Blockquote", None) :: ranges
          else ranges
        in
        go (depth + 1) code ranges fenced rest
    | Quote_end :: rest -> go (depth - 1) code ranges fenced rest
    | Code_start fenced_kind :: rest ->
        go depth (Some (None, "", fenced_kind)) ranges fenced rest
    | Code_text (start, end_, text) :: rest ->
        let code =
          match code with
          | Some (range, content, kind) ->
              let range =
                match range with
                | None -> Some (start, end_)
                | Some (first, _) -> Some (first, end_)
              in
              Some (range, content ^ text, kind)
          | None -> None
        in
        go depth code ranges fenced rest
    | Code_end :: rest -> (
        match code with
        | Some (Some (start, _), content, kind)
          when content <> "" ->
            go depth None
              (("Code block", Some content) :: ranges)
              (if kind then start :: fenced else fenced)
              rest
        | _ -> go depth None ranges fenced rest)
  in
  go 0 None [] [] events

(* Reveal band: margin is a quarter viewport, reduced for
   taller targets; oversized targets show their beginning
   with context above. *)
let copy_reveal_margin ~height ~target_height =
  min (max 1 (height / 4))
    (max 0 (height - target_height) / 2)

(* ---- transcript_view/text_tabs.rs ---- *)

type tab_stop = {
  ts_offset : int;
  ts_raw_column : int;
  ts_width : int;
  ts_total_width : int;
}

(* Each tab advances to the next eight-column stop in its
   display row, gutter included, capped by row width. *)
let tab_width ~column ~width =
  min (8 - (column mod 8)) (max 0 (width - column))

(* project_column: raw columns count each tab as one;
   expansion replaces them with the last stop's total. *)
let project_column stops ~column ~tab_count =
  let expanded =
    if tab_count = 0 then 0
    else (List.nth stops (tab_count - 1)).ts_total_width
  in
  max 0 (column - tab_count) + expanded

(* project_link: starts include tabs immediately before
   them; ends exclude tabs immediately after. *)
let project_link stops (start, end_) =
  let start_count =
    List.length
      (List.filter
         (fun tab -> tab.ts_raw_column + 1 <= start)
         stops)
  in
  let end_count =
    List.length
      (List.filter (fun tab -> tab.ts_raw_column < end_) stops)
  in
  ( project_column stops ~column:start ~tab_count:start_count,
    project_column stops ~column:end_ ~tab_count:end_count )

(* append_tab records the sparse stop: row-relative offset,
   raw column reconstructed from expanded width, cumulative
   total; the row gains that many styled spaces. *)
let append_tab stops ~offset ~row_start ~column ~width =
  let previous_width =
    match List.rev stops with
    | last :: _ -> last.ts_total_width
    | [] -> 0
  in
  let width = tab_width ~column ~width in
  { ts_offset = offset - row_start;
    ts_raw_column =
      column - previous_width + List.length stops;
    ts_width = width;
    ts_total_width = previous_width + width }

(* append_run: a full row wraps first; first width is the
   remaining row (at least 1), following rows the
   continuation width; URL-aware runs that fit the next row
   move whole; word policies skip spaces after the first
   range, hard does not. *)
let append_run_widths ~column ~width ~continuation_width =
  (max 1 (max 0 (width - column)), continuation_width)

let append_run_url_moves ~policy_url_aware ~first_width
    ~following_width ~first_row_width =
  policy_url_aware && first_width < following_width
  && first_row_width > first_width
  && first_row_width <= following_width

(* styled_slice binary-searches span boundaries and clips
   each overlapping style range to the slice. *)
let styled_slice styles (start, end_) =
  List.filter_map
    (fun ((range_start, range_end), style) ->
      if range_end <= start || range_start >= end_ then None
      else
        Some
          ( (max range_start start, min range_end end_),
            style ))
    styles

(* run_ranges dispatches by wrap policy. *)
let run_ranges_plan = function
  | "Word" -> "wrap_ranges_trim"
  | "UrlAware" -> "adaptive_wrap_line_to_width"
  | _ -> "wrap_styled_spans(hard)"

(* Gutter tabs expand display-only; source offsets never
   change.  Trailing spaces before a tab still affect its
   stop, so they re-append hard. *)
let gutter_tab_spaces ~column ~width = tab_width ~column ~width

(* ---- tui/palette_source.rs ---- *)

let palette_status_query = "\x1b[?2031$p"
let palette_enable = "\x1b[?2031h"
let palette_disable = "\x1b[?2031l"

(* Each outstanding focus-only query has its own end
   marker; a delayed marker must not close a newer batch. *)
type palette_phase =
  | Probe
  | Await_reset
  | Enable
  | Listening
  | Refresh
  | Focus_only of { pending : int; refresh : bool }
  | Idle

(* request_refresh: AwaitReset reprobes, Listening
   refreshes, focus-only arms a refresh keeping pending,
   other phases are unchanged. *)
let request_refresh = function
  | Await_reset -> Probe
  | Listening -> Refresh
  | Focus_only { pending; _ } ->
      Focus_only { pending; refresh = true }
  | phase -> phase

(* before_input_drain establishes an ordered boundary only
   for focus-only with pending queries and no handoff yet;
   a failed drain keeps the marker for retry. *)
let before_input_drain phase ~has_handoff =
  match phase with
  | Focus_only { pending; _ } -> pending >= 1 && not has_handoff
  | _ -> false

(* needs_handoff: a quiet focus-only reader has nothing to
   drain; a timed-out marker always retries. *)
let needs_handoff phase ~has_handoff =
  has_handoff
  || (match phase with
      | Focus_only { pending = 0; _ } -> false
      | _ -> true)

(* Query batches: probe is status only; enable adds the
   color query between enable and status; refresh and
   focus-only query colors then status, focus-only
   incrementing pending. *)
let palette_query phase =
  match phase with
  | Probe -> Some ([ palette_status_query ], Await_reset)
  | Enable ->
      Some
        ( [ palette_enable; "DEFAULT_COLOR_QUERY";
            palette_status_query ],
          Listening )
  | Refresh ->
      Some
        ( [ "DEFAULT_COLOR_QUERY"; palette_status_query ],
          Listening )
  | Focus_only { pending; refresh = true } ->
      Some
        ( [ "DEFAULT_COLOR_QUERY"; palette_status_query ],
          Focus_only { pending = pending + 1; refresh = false } )
  | _ -> None

(* Report handling: a stale "set" after disable moves
   AwaitReset to Enable; scheme change refreshes; colors
   record while listening or pending; the reporting reply
   closes the batch and schedules a frame on change. *)
let palette_report phase event =
  match (phase, event) with
  | Await_reset, "ColorSchemeReporting(2)" -> (Enable, [])
  | Listening, "ColorSchemeChanged" ->
      (request_refresh phase, [])
  | (Listening | Focus_only { pending = _; _ }), "Color" ->
      (phase, [ "record_color" ])
  | Listening, "ColorSchemeReporting(1)" ->
      (phase, [ "close_batch"; "schedule_frame_if_changed" ])
  | Focus_only { pending; refresh }, "ColorSchemeReporting" ->
      ( Focus_only { pending = max 0 (pending - 1); refresh },
        [ "close_batch"; "schedule_frame_if_changed" ] )
  | _ -> (phase, [])

(* Disable sends DISABLE only from Refresh/Listening and
   idles; focus-only never owned reporting. *)
let palette_disable_plan = function
  | Focus_only _ -> []
  | Refresh | Listening -> [ palette_disable; "Idle" ]
  | _ -> [ "Idle" ]

(* ---- tui/selection_clipboard.rs ---- *)

type selection_copy = {
  sc_clipboard : bool;
  sc_primary : bool;
  sc_clear_selection : bool;
}

(* EXPLICIT copies to CLIPBOARD and clears, no PRIMARY. *)
let selection_copy_explicit =
  { sc_clipboard = true; sc_primary = false;
    sc_clear_selection = true }

let on_select ~clipboard ~primary ~clear_selection =
  { sc_clipboard = clipboard; sc_primary = primary;
    sc_clear_selection = clear_selection }

let copies_clipboard copy = copy.sc_clipboard
let publishes_primary copy = copy.sc_primary

(* copy_selection submits without waiting for clipboard or
   helper I/O; PRIMARY destinations return an owner handle;
   no destination is an error. *)
let copy_selection_plan copy =
  match (copy.sc_clipboard, copy.sc_primary) with
  | true, true -> Ok ("ClipboardAndPrimary", true)
  | true, false -> Ok ("Clipboard", false)
  | false, true -> Ok ("Primary", true)
  | false, false -> Error "selection copy has no destination"

(* copy_transcript_selection is the explicit policy with
   the same text for both destinations. *)
let copy_transcript_selection_plan =
  copy_selection_plan selection_copy_explicit
