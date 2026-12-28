(* Status indicator widget surface: header sample/shimmer
   timing, details/inline/hook messages, interrupt hint and
   wrapped details lines.
   Upstream: status_indicator_widget.rs non-test residual
   body (19 declarations) at 52baeae.  Times are ms instants;
   header identity/reasoning and shimmer palette are explicit
   facts, lines are styled span lists.
   ococ overlap: mini status row shape; policy is codex. *)

let status_details_default_max_lines = 3
let details_prefix = "  └ "
let heading_interval_ms = 3_500

type status_header = {
  header_text : string;
  header_is_reasoning : bool;
  header_id : string; (* identity beyond text *)
}

type header_sample = {
  sample_header : status_header;
  sample_outgoing : string option;
  sample_next_sample : int option; (* ms instant *)
}

type details_capitalization = Capitalize_first | Preserve

type tui_effects = { effects_shimmer : bool; effects_progress : bool }

type status_indicator_widget = {
  header : status_header;
  header_started_at : int;
  prepared_at : int option;
  sample : header_sample option;
  details : string option;
  details_max_lines : int;
  inline_message : string option;
  hook_status_message : string option;
  show_interrupt_hint : bool;
  interrupt_binding : string option;
  animations_enabled : bool;
  effects : tui_effects;
}

let widget_new now animations_enabled effects =
  { header =
      { header_text = "Working"; header_is_reasoning = false;
        header_id = "Working" };
    header_started_at = now; prepared_at = None; sample = None;
    details = None;
    details_max_lines = status_details_default_max_lines;
    inline_message = None; hook_status_message = None;
    show_interrupt_hint = true; interrupt_binding = Some "esc";
    animations_enabled; effects }

let fmt_elapsed_compact elapsed_secs =
  if elapsed_secs < 60 then Printf.sprintf "%ds" elapsed_secs
  else if elapsed_secs < 3600 then
    Printf.sprintf "%dm %02ds" (elapsed_secs / 60) (elapsed_secs mod 60)
  else
    Printf.sprintf "%dh %02dm %02ds" (elapsed_secs / 3600)
      (elapsed_secs mod 3600 / 60) (elapsed_secs mod 60)

let set_motion_preferences widget ~animations ~effects =
  { widget with animations_enabled = animations; effects }

type motion_mode = Motion_full | Motion_reduced

let motion_of_animations_enabled enabled =
  if enabled then Motion_full else Motion_reduced

let shimmer_motion widget =
  motion_of_animations_enabled
    (widget.animations_enabled && widget.effects.effects_shimmer)

(* Same heading/transition time for layout and painting. *)
let prepare_frame widget now ~palette_present =
  let widget = { widget with prepared_at = Some now } in
  if shimmer_motion widget = Motion_reduced || not palette_present then
    { widget with sample = None }
  else
    let sample =
      match widget.sample with
      | Some sample -> sample
      | None ->
          { sample_header = widget.header; sample_outgoing = None;
            sample_next_sample = None }
    in
    let due = Option.value sample.sample_next_sample ~default:now in
    if (not widget.header.header_is_reasoning) || now < due then
      { widget with sample = Some sample }
    else
      (* Keep the first heading's clock even when drawn late. *)
      let late = (now - due) mod heading_interval_ms in
      let sample =
        { sample with
          sample_next_sample = Some (now + heading_interval_ms - late) }
      in
      if sample.sample_header <> widget.header then
        let previous = sample.sample_header in
        let sample = { sample with sample_header = widget.header } in
        if previous.header_text <> widget.header.header_text then
          { widget with
            sample =
              Some { sample with sample_outgoing = Some previous.header_text };
            header_started_at = now }
        else { widget with sample = Some sample }
      else { widget with sample = Some sample }

let update_header widget header now =
  let sample =
    if (not header.header_is_reasoning) && widget.header <> header then
      None
    else widget.sample
  in
  let header_started_at =
    if sample = None && widget.header.header_text <> header.header_text
    then now
    else widget.header_started_at
  in
  { widget with header; sample; header_started_at }

let extend_reasoning widget ~item_id ~part ~summary ~extend =
  match widget.sample with
  | None -> widget
  | Some sample ->
      { widget with
        sample =
          Some
            { sample with
              sample_header =
                extend sample.sample_header item_id part summary } }

let trim_start s =
  let n = String.length s in
  let i = ref 0 in
  while !i < n && (s.[!i] = ' ' || s.[!i] = '\t' || s.[!i] = '\n') do
    incr i
  done;
  String.sub s !i (n - !i)

let trim s =
  let s = trim_start s in
  let n = ref (String.length s) in
  while !n > 0
        && (s.[!n - 1] = ' ' || s.[!n - 1] = '\t' || s.[!n - 1] = '\n')
  do
    decr n
  done;
  String.sub s 0 !n

let capitalize_first s =
  if s = "" then s
  else
    String.make 1 (Char.uppercase_ascii s.[0])
    ^ String.sub s 1 (String.length s - 1)

let update_details widget details capitalization max_lines =
  let details =
    match details with
    | Some details when details <> "" ->
        let trimmed = trim_start details in
        Some
          (match capitalization with
           | Capitalize_first -> capitalize_first trimmed
           | Preserve -> trimmed)
    | _ -> None
  in
  { widget with details_max_lines = max 1 max_lines; details }

let update_inline_message widget message =
  let inline_message =
    match message with
    | Some message ->
        let trimmed = trim message in
        if trimmed = "" then None else Some trimmed
    | None -> None
  in
  { widget with inline_message }

let update_hook_status_message widget message =
  { widget with hook_status_message = message }

let set_interrupt_hint_visible widget visible =
  { widget with show_interrupt_hint = visible }

type status_timer = {
  timer_last_resume_at : int;
  timer_elapsed_secs : int;
}

type status_indicator = {
  indicator_row : status_indicator_widget;
  indicator_timer : status_timer;
  indicator_interrupt_binding : string option;
  escape_leaves_insert_mode : bool;
}

let with_timer widget timer =
  { indicator_row = widget; indicator_timer = timer;
    indicator_interrupt_binding =
      (if widget.show_interrupt_hint then widget.interrupt_binding
       else None);
    escape_leaves_insert_mode = false }

let with_insert_escape indicator escape_leaves_insert_mode =
  { indicator with escape_leaves_insert_mode }

let without_interrupt_hint indicator =
  { indicator with indicator_interrupt_binding = None }

type span = { span_text : string; span_style : string }
let span text style = { span_text = text; span_style = style }
let dim text = span text "dim"

let wrap_words_break ~width text =
  (* word_wrap_lines with break_words(true), prefix indents. *)
  let prefix_width = 4 in
  let avail = max 1 (width - prefix_width) in
  let words =
    List.filter (fun w -> w <> "") (String.split_on_char ' ' text)
  in
  let rec chunk_word w acc =
    if String.length w <= avail then acc @ [ w ]
    else
      chunk_word
        (String.sub w avail (String.length w - avail))
        (acc @ [ String.sub w 0 avail ])
  in
  let words = List.concat_map (fun w -> chunk_word w []) words in
  let rec go cur cur_len = function
    | [] -> if cur = [] then [] else [ String.concat " " (List.rev cur) ]
    | w :: rest ->
        let wl = String.length w in
        if cur = [] then go [ w ] wl rest
        else if cur_len + 1 + wl <= avail then
          go (w :: cur) (cur_len + 1 + wl) rest
        else String.concat " " (List.rev cur) :: go [ w ] wl rest
  in
  go [] 0 words

let truncate_ellipsis text width =
  if String.length text <= width then text
  else if width <= 1 then String.sub text 0 (max 0 width)
  else String.sub text 0 (width - 1) ^ "…"

let wrapped_details_lines widget width =
  match widget.details with
  | None -> []
  | Some _ when width = 0 -> []
  | Some details ->
      let source_lines = String.split_on_char '\n' details in
      let wrapped =
        List.concat_map (wrap_words_break ~width) source_lines
      in
      let lines =
        List.mapi
          (fun i text ->
            [ dim (if i = 0 then details_prefix else "    ");
              dim text ])
          wrapped
      in
      if List.length lines > widget.details_max_lines then
        let kept =
          List.filteri (fun i _ -> i < widget.details_max_lines) lines
        in
        match List.rev kept with
        | [] -> []
        | last :: rest ->
            let text =
              String.concat "" (List.map (fun s -> s.span_text) last)
            in
            List.rev ([ dim (truncate_ellipsis text width) ] :: rest)
      else lines

(* chatwidget/status_state.rs: pending guardian reviews
   aggregate into one status snapshot (single review keeps
   its detail verbatim at max 1 line; parallel reviews list
   up to three bullet details plus a "+N more" tail at max
   4 lines); start_or_update replaces an existing id in
   place, finish reports whether an entry was removed.
   The retry header is remembered once (first wins) and
   taken once. *)
type guardian_status = {
  guardian_header : string;
  guardian_details : string option;
  guardian_details_max_lines : int;
}

type pending_guardian_reviews = (string * string) list

let guardian_start_or_update entries id detail =
  if List.exists (fun (existing, _) -> existing = id) entries then
    List.map
      (fun (existing, old) ->
        if existing = id then (existing, detail) else (existing, old))
      entries
  else entries @ [ (id, detail) ]

let guardian_finish entries id =
  let kept = List.filter (fun (existing, _) -> existing <> id) entries in
  (kept, List.length kept <> List.length entries)

let guardian_status_indicator_state entries =
  match entries with
  | [] -> None
  | [ (_, detail) ] ->
      Some
        { guardian_header = "Reviewing approval request";
          guardian_details = Some detail;
          guardian_details_max_lines = 1 }
  | _ ->
      let shown =
        List.filteri (fun i _ -> i < 3) entries
        |> List.map (fun (_, detail) -> "\xe2\x80\xa2 " ^ detail)
      in
      let remaining = List.length entries - 3 in
      let lines =
        if remaining > 0 then
          shown @ [ Printf.sprintf "+%d more" remaining ]
        else shown
      in
      Some
        { guardian_header =
            Printf.sprintf "Reviewing %d approval requests"
              (List.length entries);
          guardian_details = Some (String.concat "\n" lines);
          guardian_details_max_lines = 4 }

let remember_retry_status_header remembered current_header =
  match remembered with Some _ -> remembered | None -> Some current_header

let take_retry_status_header remembered = (remembered, None)
