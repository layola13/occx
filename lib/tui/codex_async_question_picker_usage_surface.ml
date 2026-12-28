(* Async questions state + picker usage history.
   Upstream: bottom_pane/async_questions/state.rs (15 residual
   declarations) and bottom_pane/picker_usage.rs (14) non-test
   bodies at 52baeae.  Composer/draft/file effects are explicit
   state plus ordered effect lists; guard order, bounds (32
   options, 512-byte labels), wording and timing constants
   follow upstream.  ococ overlap: tui_dialog picker shape
   registered only. *)

(* ---- bottom_pane/async_questions/state.rs ---- *)

type page_action = Page_next | Page_send | Page_queue

type draft_answer =
  | Answer_empty | Answer_freeform | Answer_choice of string
  | Answer_unread_choice

type pending_question = {
  message_id : string;
  question_id : string;
  title : string;
  options : string list option;
  selected_idx : int option;
  answer : draft_answer;
  queue_answer : bool;
  draft_text : string;
}

let has_answer page =
  match page.answer with
  | Answer_freeform | Answer_choice _ -> true
  | Answer_empty | Answer_unread_choice -> false

type question_state = {
  pending : pending_question list;
  current_idx : int;
  seen_ids : string list;
  answered_ids : string list;
  completed_turn : string option;
  async_turn_id : string option;
  async_turn_started_at : int option;
  expanded_saved : bool;
}

let question_state_empty =
  { pending = []; current_idx = 0; seen_ids = []; answered_ids = [];
    completed_turn = None; async_turn_id = None;
    async_turn_started_at = None; expanded_saved = false }

type async_questions = {
  state : question_state;
  expanded : bool;
  delivery_enabled : bool;
  needs_redraw : bool;
  queue_on_submit : bool;
  option_viewport : bool;
  submission : (string * string list * bool) option;
}

type question_effect =
  | Save_current_draft | Restore_current_draft | Reset_vim_mode
  | Flush_pending_input | Cancel_history_search
  | Footer_flash of string * int (* text, seconds *)
  | Show_submission of string * string list * bool

let json_escape s =
  let buf = Buffer.create (String.length s + 2) in
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string buf "\\\""
      | '\\' -> Buffer.add_string buf "\\\\"
      | '\n' -> Buffer.add_string buf "\\n"
      | '\r' -> Buffer.add_string buf "\\r"
      | '\t' -> Buffer.add_string buf "\\t"
      | c when Char.code c < 0x20 ->
          Buffer.add_string buf (Printf.sprintf "\\u%04x" (Char.code c))
      | c -> Buffer.add_char buf c)
    s;
  Buffer.contents buf

(* append: seen-id dedup, answered skip, option bounds. *)
let append_questions q message_id questions =
  if questions = [] || List.mem message_id q.state.seen_ids then (q, [])
  else begin
    let was_empty = q.state.pending = [] in
    let state =
      { q.state with seen_ids = message_id :: q.state.seen_ids }
    in
    let added =
      List.filter_map
        (fun (index, (title, options)) ->
          let question_id =
            Printf.sprintf "[\"request_user_input_async\",\"%s\",%d]"
              (json_escape message_id) index
          in
          if List.mem question_id state.answered_ids
             || List.mem message_id state.answered_ids then None
          else begin
            let options =
              Option.map
                (fun opts ->
                  opts
                  |> List.filteri (fun i _ -> i < 32)
                  |> List.filter (fun label -> String.length label <= 512))
                options
            in
            let has_options =
              match options with Some (_ :: _) -> true | _ -> false
            in
            Some
              { message_id; question_id; title; options;
                selected_idx = if has_options then Some 0 else None;
                answer = Answer_empty; queue_answer = false;
                draft_text = "" }
          end)
        (List.mapi (fun i x -> (i, x)) questions)
    in
    let state = { state with pending = state.pending @ added } in
    if was_empty then
      ( { q with
          state = { state with async_turn_id = None; current_idx = 0 } },
        [ Restore_current_draft ] )
    else ({ q with state }, [])
  end

let set_expanded q expanded =
  ( { q with
      option_viewport = if expanded then q.option_viewport else false;
      expanded = expanded && q.state.pending <> [] },
    [ Save_current_draft ] )

let navigate q forward =
  let next =
    if forward then q.state.current_idx + 1 else q.state.current_idx - 1
  in
  if next < 0 || next >= List.length q.state.pending then (q, false, [])
  else
    ( { q with
        state = { q.state with current_idx = next };
        needs_redraw = next + 1 = List.length q.state.pending },
      true, [ Save_current_draft; Restore_current_draft ] )

let skip_action q =
  if q.state.current_idx + 1 < List.length q.state.pending then
    Some Page_next
  else begin
    let action = ref None in
    let rec go i = function
      | [] -> ()
      | page :: rest ->
          if i < q.state.current_idx && has_answer page then begin
            if page.queue_answer || q.queue_on_submit then
              action := Some Page_queue
            else if !action <> Some Page_queue then
              action := Some Page_send
          end;
          go (i + 1) rest
    in
    go 0 q.state.pending;
    (* Queue short-circuits upstream; Send otherwise. *)
    match !action with
    | Some Page_queue -> Some Page_queue
    | other -> other
  end

let skip_would_submit q =
  match skip_action q with
  | Some (Page_send | Page_queue) -> true
  | _ -> false

let current_page q = List.nth_opt q.state.pending q.state.current_idx

let update_current q f =
  { q with
    state =
      { q.state with
        pending =
          List.mapi
            (fun i p -> if i = q.state.current_idx then f p else p)
            q.state.pending } }

let max_user_input_text_chars = 100_000 (* host constant name kept *)

(* advance_or_submit with host reply render + char count. *)
let advance_or_submit ~render_reply ~char_count q =
  let q, moved, effects = navigate q true in
  if moved then (q, effects @ [ Reset_vim_mode ])
  else begin
    let question_ids = List.map (fun p -> p.question_id) q.state.pending in
    let queued = ref q.queue_on_submit in
    let answers =
      List.filter_map
        (fun page ->
          match page.answer with
          | Answer_empty | Answer_unread_choice -> None
          | Answer_freeform ->
              queued := !queued || page.queue_answer;
              (* Rust str::trim (Unicode White_Space), not
                 OCaml String.trim (ASCII only). *)
              Some
                ( Codex_markdown_table_render.trim_whitespace
                    page.draft_text,
                  page.title, page.question_id )
          | Answer_choice label ->
              queued := !queued || page.queue_answer;
              Some
                ( Codex_markdown_table_render.trim_whitespace
                    label,
                  page.title, page.question_id ))
        q.state.pending
    in
    if answers = [] then
      (* remove_questions filled in by caller composition below *)
      (q, [ Show_submission ("", question_ids, false) ])
    else begin
      let reply = render_reply answers in
      if char_count reply > max_user_input_text_chars then
        (q, [ Footer_flash ("Answer too long; shorten it before sending", 5) ])
      else
        ( { q with submission = Some (reply, question_ids, !queued) },
          [ Show_submission (reply, question_ids, !queued) ] )
    end
  end

let remove_questions q question_ids =
  let answered page =
    List.mem page.question_id question_ids
    || List.mem page.message_id question_ids
  in
  if not (List.exists answered q.state.pending) then (q, false, [])
  else begin
    let current_answered =
      match current_page q with Some p -> answered p | None -> false
    in
    let displayed = q.expanded && current_answered in
    let current_idx =
      q.state.pending
      |> List.filteri (fun i _ -> i < q.state.current_idx)
      |> List.filter (fun p -> not (answered p))
      |> List.length
    in
    let pending = List.filter (fun p -> not (answered p)) q.state.pending in
    let q =
      { q with
        state =
          { q.state with
            pending;
            current_idx =
              if current_idx < List.length pending then current_idx else 0 };
        expanded = q.expanded && pending <> [] }
    in
    let effects =
      (if current_answered then [ Flush_pending_input ] else [])
      @ (if current_answered then [ Restore_current_draft; Reset_vim_mode ]
         else [])
    in
    (q, displayed, effects)
  end

let confirm_answer ~focus_is_notes ~save_visible_choice ~render_reply
    ~char_count q queued =
  if not q.delivery_enabled || q.needs_redraw then (q, [])
  else if not focus_is_notes && not save_visible_choice then
    (q, [ Footer_flash ("Scroll to read the entire option", 5) ])
  else
    match current_page q with
    | Some page when has_answer page ->
        let q = update_current q (fun p -> { p with queue_answer = queued }) in
        let q, effects = advance_or_submit ~render_reply ~char_count q in
        (q, (if focus_is_notes then [ Save_current_draft ] else []) @ effects)
    | _ -> (q, [])

let go_next_or_submit = confirm_answer

let skip_questions ~render_reply ~char_count q =
  if q.needs_redraw || (not q.delivery_enabled && skip_would_submit q)
  then (q, [])
  else begin
    let q =
      update_current q (fun p ->
          { p with answer = Answer_empty; queue_answer = false;
                   draft_text = "" })
    in
    let q, effects = advance_or_submit ~render_reply ~char_count q in
    (q, [ Flush_pending_input; Restore_current_draft ] @ effects)
  end

(* is_answered: direct id or JSON [tool, source, index] triple. *)
let parse_question_id id =
  (* Minimal scan for ["request_user_input_async","<source>",N]. *)
  let prefix = "[\"request_user_input_async\",\"" in
  if String.length id > String.length prefix
     && String.sub id 0 (String.length prefix) = prefix then begin
    let rest =
      String.sub id (String.length prefix)
        (String.length id - String.length prefix)
    in
    match String.index_opt rest '"' with
    | Some i -> Some ("request_user_input_async", String.sub rest 0 i)
    | None -> None
  end else None

let is_answered q id =
  id <> ""
  && (List.mem id q.state.answered_ids
      || (match parse_question_id id with
          | Some (tool, source) ->
              tool = "request_user_input_async"
              && List.mem source q.state.answered_ids
          | None -> false))

(* prune_settled_answers with host parse/render. *)
let prune_settled_answers ~parse ~render q text =
  match parse text with
  | None -> (text, false)
  | Some answers ->
      let count = List.length answers in
      let kept =
        List.filter (fun (_, _, id) -> not (is_answered q id)) answers
      in
      let text =
        if kept <> [] && List.length kept <> count then render kept
        else text
      in
      (text, kept = [])

let retire_untouched_requests q =
  if q.state.completed_turn = None then (q, false, [])
  else begin
    (* chunk_by message_id: expire chunks with no answered page. *)
    let rec chunks acc = function
      | [] -> List.rev acc
      | page :: rest ->
          let same, others =
            List.partition (fun p -> p.message_id = page.message_id) rest
          in
          (* chunk_by is consecutive-only; partition approximates when
             pages of a request stay together (append invariant). *)
          chunks ((page :: same) :: acc) others
    in
    let expired =
      chunks [] q.state.pending
      |> List.filter (fun pages -> not (List.exists has_answer pages))
      |> List.concat_map (fun pages -> List.map (fun p -> p.question_id) pages)
    in
    let q, changed, effects = remove_questions q expired in
    let q =
      if q.state.pending = [] then
        { q with state = { q.state with completed_turn = None } }
      else q
    in
    (q, changed, [ Cancel_history_search; Save_current_draft ] @ effects)
  end

let reconcile_pages q question_ids =
  let before = skip_action q in
  let q, changed, eff1 = remove_questions q question_ids in
  let q, retired, eff2 = retire_untouched_requests q in
  let changed = retired || changed in
  let q =
    if q.expanded && (changed || before <> skip_action q) then
      { q with needs_redraw = true }
    else q
  in
  (q, changed, eff1 @ eff2)

let resolve_answers q question_ids =
  let q =
    { q with
      state =
        { q.state with
          answered_ids =
            q.state.answered_ids
            @ List.filter
                (fun id -> not (List.mem id q.state.answered_ids))
                question_ids } }
  in
  reconcile_pages q question_ids

let turn_completed q turn_id =
  reconcile_pages
    { q with state = { q.state with completed_turn = Some turn_id } } []

let question_turn_id q =
  match q.state.completed_turn with
  | Some _ as t -> t
  | None -> q.state.async_turn_id

let clear_pending_state state =
  { state with completed_turn = None; async_turn_id = None;
               async_turn_started_at = None; pending = [];
               current_idx = 0; expanded_saved = false }

let clear_pending q =
  ( { q with state = clear_pending_state q.state; expanded = false;
             submission = None },
    [ Restore_current_draft; Reset_vim_mode ] )

let expire_before_turn q turn_id =
  match question_turn_id q with
  | Some id when id <> turn_id -> clear_pending q
  | _ -> (q, [])

let capture q =
  ( { q.state with expanded_saved = q.expanded },
    [ Cancel_history_search; Save_current_draft ] )

let restore q saved =
  let incoming = q.state in
  let answered_ids =
    incoming.answered_ids
    @ List.filter
        (fun id -> not (List.mem id incoming.answered_ids))
        saved.answered_ids
  in
  let pending =
    saved.pending
    @ List.filter
        (fun p -> not (List.mem p.message_id saved.seen_ids))
        incoming.pending
  in
  let seen_ids =
    saved.seen_ids
    @ List.filter (fun id -> not (List.mem id saved.seen_ids))
        incoming.seen_ids
  in
  let q =
    { q with
      state = { saved with pending; seen_ids };
      expanded = saved.expanded_saved && pending <> [] }
  in
  let q, _, effects = resolve_answers q answered_ids in
  (q, [ Restore_current_draft ] @ effects)

let with_turn state turn =
  let async_turn_id =
    let candidate =
      match state.completed_turn with
      | Some _ as t -> t
      | None ->
          (match state.async_turn_id with
           | Some _ as t -> t
           | None -> turn)
    in
    if state.pending = [] then None else candidate
  in
  { state with async_turn_id }

(* ---- bottom_pane/picker_usage.rs ---- *)

let history_limit = 50
let max_file_bytes = 1024 * 1024
let mention_file = "mention_usage.json"
let slash_command_file = "slash_command_usage.json"
let lock_timeout_ms = 100
let lock_retry_interval_ms = 10
let flush_timeout_ms = 1000

type history_persistence = Persist_save_all | Persist_none

(* Storage *)
type storage = { path : string; persistence : history_persistence }

type selection_history = {
  recent : string list; (* front = oldest *)
  storage : storage option;
  writer_open : bool;
  workers : int list; (* worker ids, finished flag via hook *)
}

let selection_history_default =
  { recent = []; storage = None; writer_open = false; workers = [] }

(* PickerUsage *)
type picker_usage = {
  mentions : selection_history;
  commands : selection_history;
}

let append_recent recent identity =
  let recent =
    if List.length recent = history_limit then
      match recent with _ :: t -> t | [] -> []
    else recent
  in
  recent @ [ identity ]

(* read_recent plan: NotFound -> empty; oversize -> error;
   malformed JSON -> empty; io error -> error; trim to limit. *)
type read_recent_input =
  | Read_not_found
  | Read_io_error of string
  | Read_file of { len : int; parsed : (string list, [ `Io of string | `Malformed ]) result }

let read_recent = function
  | Read_not_found -> Ok []
  | Read_io_error e -> Error e
  | Read_file { len; _ } when len > max_file_bytes ->
      Error "picker preferences exceed size limit"
  | Read_file { parsed = Error (`Io e); _ } -> Error e
  | Read_file { parsed = Error `Malformed; _ } -> Ok []
  | Read_file { parsed = Ok recent; _ } ->
      let excess = max 0 (List.length recent - history_limit) in
      Ok (List.filteri (fun i _ -> i >= excess) recent)

let selection_load path persistence read_input =
  let recent =
    match persistence with
    | Persist_save_all ->
        (match read_recent read_input with Ok r -> r | Error _ -> [])
    | Persist_none -> []
  in
  { selection_history_default with
    recent; storage = Some { path; persistence } }

let picker_load codex_home persistence ~read_mentions ~read_commands =
  { mentions =
      selection_load (codex_home ^ "/" ^ mention_file) persistence
        read_mentions;
    commands =
      selection_load (codex_home ^ "/" ^ slash_command_file) persistence
        read_commands }

let frequencies history =
  List.fold_left
    (fun acc identity ->
      let n = Option.value (List.assoc_opt identity acc) ~default:0 in
      (identity, n + 1) :: List.remove_assoc identity acc)
    [] history.recent

let codex_home_of history =
  match history.storage with
  | None -> None
  | Some s ->
      (match String.rindex_opt s.path '/' with
       | Some i -> Some (String.sub s.path 0 i)
       | None -> None)

(* record: append immediately; queue persist only when SaveAll
   and a runtime exists; channel capacity = HISTORY_LIMIT. *)
let record history identity ~runtime_present =
  let history = { history with recent = append_recent history.recent identity } in
  match history.storage with
  | Some { persistence = Persist_save_all; path } when runtime_present ->
      ({ history with writer_open = true }, Some (path, identity))
  | _ -> (history, None)

let record_command usage name ~runtime_present =
  let commands, queued = record usage.commands name ~runtime_present in
  ({ usage with commands }, queued)

(* inherit: swap when storage equal, close retired writer, keep
   unfinished workers. *)
let inherit_history ~worker_finished current previous =
  let swapped = current.storage = previous.storage in
  let kept, retired = if swapped then (previous, current) else (current, previous) in
  let workers =
    List.filter (fun w -> not (worker_finished w))
      (kept.workers @ retired.workers)
  in
  ({ kept with workers }, { retired with writer_open = false; workers = [] })

let inherit_usage ~worker_finished usage previous =
  let mentions, _ = inherit_history ~worker_finished usage.mentions previous.mentions in
  let commands, _ = inherit_history ~worker_finished usage.commands previous.commands in
  { mentions; commands }

(* flush: close writer, drain workers up to FLUSH_TIMEOUT, abort rest. *)
let flush_history history ~drain_within_timeout =
  ( { history with writer_open = false; workers = [] },
    if drain_within_timeout then `Drained else `Abort_workers )

let flush_usage usage ~drain_within_timeout =
  let mentions, a = flush_history usage.mentions ~drain_within_timeout in
  let commands, b = flush_history usage.commands ~drain_within_timeout in
  ({ mentions; commands }, (a, b))

(* persist_selection plan: lock file (.lock), bounded try-lock,
   merge read+append, size check, atomic write. *)
type persist_plan =
  | Persist_write of string list
  | Persist_error of string

let persist_selection ~lock_acquired ~read_input ~identity
    ~serialized_len =
  if not lock_acquired then Persist_error "lock would block"
  else
    match read_recent read_input with
    | Error e -> Persist_error e
    | Ok recent ->
        let recent = append_recent recent identity in
        if serialized_len recent > max_file_bytes then
          Persist_error "picker preferences exceed size limit"
        else Persist_write recent

let lock_path path =
  match String.rindex_opt path '.' with
  | Some i -> String.sub path 0 i ^ ".lock"
  | None -> path ^ ".lock"
