(* Semantic state for tui support round 11 line B:
   bottom_pane executable-pin gap (elicitation form,
   composer history) plus adjacent unregistered suite/
   reactive/session-log/wrapping names.  Assertions in
   codex_unit_test_bottom_pane_gap_checks follow
   upstream semantics; live loops do not yet delegate
   here, so pin/live is registered honestly in the
   verdicts (wiring debt, never fake-wired). *)

(* ---- composer large paste numbering ---- *)

type paste_draft = { text : string; pending : string list }

let paste_large base = { text = base; pending = [ base ] }

let paste_clear_ctrl_c d =
  if d.text = "" then (None, d)
  else (Some d.text, { text = ""; pending = [] })

(* numbering derives from pending length, so a cleared
   draft reuses number 1 for the next large paste *)
let paste_placeholder d = Printf.sprintf "[Pasted %d]" (List.length d.pending + 1)

(* ---- composer history ---- *)

type history = {
  local : string list; (* newest first *)
  startup : string list;
  session : string option;
  cursor : int; (* -1 = not navigating *)
  last_text : string option;
  fetched : string list;
  requests : (int * int) list; (* offset, log id *)
}

let history_new ?(startup = []) ?session () =
  { local = []; startup; session; cursor = -1; last_text = None;
    fetched = []; requests = [] }

let history_record h entry =
  if entry = "" || (match h.local with x :: _ -> x = entry | [] -> false)
  then h
  else { h with local = entry :: h.local }

let history_startup h = h.startup

let history_set_session h s =
  match h.session with
  | None -> { h with session = Some s } (* initial metadata keeps startup *)
  | Some _ -> { h with session = Some s; startup = []; cursor = -1 }

let contains_at_mention s =
  let rec go i =
    i + 1 < String.length s
    && ((s.[i] = '@' && s.[i + 1] <> ' ') || go (i + 1))
  in
  go 0

(* persistent restore is gated: entries with @mentions are
   skipped until mentions are enabled for the session *)
let history_navigate_up ?(mentions_enabled = true) h =
  let pool =
    List.filter
      (fun e -> mentions_enabled || not (contains_at_mention e))
      (h.local @ history_startup h @ h.fetched)
  in
  let idx = h.cursor + 1 in
  match List.nth_opt pool idx with
  | None -> (None, h)
  | Some e -> (Some e, { h with cursor = idx; last_text = Some e })

let history_is_navigating h = h.cursor >= 0

let history_reset_navigation h = { h with cursor = -1; last_text = None }

let history_should_handle h text cursor =
  (cursor = 0 || cursor = String.length text)
  && (not (history_is_navigating h)
      || h.last_text = Some text || text = "")

(* async fetch: navigation past local entries issues a
   request and does not replace text until data arrives *)
let history_fetch_request h ~offset ~log_id =
  { h with requests = h.requests @ [ (offset, log_id) ] }

let lower = String.lowercase_ascii

let history_search h query =
  let pool = h.local @ h.fetched in
  let seen = ref [] in
  let matches =
    List.filter
      (fun e ->
        let dup = List.mem e !seen in
        seen := e :: !seen;
        (not dup)
        && (query = ""
            || let q = lower query and e' = lower e in
               let rec sub i =
                 i + String.length q <= String.length e'
                 && (String.sub e' i (String.length q) = q || sub (i + 1))
               in
               sub 0))
      pool
  in
  matches

(* search batching: one single fetch then batches of 128;
   absent after 1024 scanned means 1 + 8 requests *)
let search_batch_plan scanned =
  if scanned <= 1 then (1, 0)
  else
    let batches = min 8 ((scanned - 1 + 127) / 128) in
    (1 + batches, batches)

type batch_state = {
  thread : int;
  log_id : int;
  cursor : int;
  retries : int;
  active : bool;
  cache : string list;
}

let batch_accept b ~thread ~log_id entries =
  if thread <> b.thread || log_id <> b.log_id then (b, false)
  else ({ b with cache = b.cache @ entries }, true)

(* late data after cancel/query edit is cache-only: it
   never surfaces as a search result *)
let batch_late b entries = { b with cache = b.cache @ entries; active = false }

let batch_retry b =
  if b.retries >= 3 then ({ b with active = false }, false)
  else ({ b with retries = b.retries + 1 }, true)

(* ---- MCP elicitation form ---- *)

type field_kind = Bool_field | Text_field | Select_field | Number_field

type form = {
  message : string;
  fields : (string * field_kind) list;
  approval_actions : bool;
  persist_options : bool;
  param_summary : string list;
}

let form_of_schema ~message properties =
  { message; fields = properties;
    approval_actions = (properties = []);
    persist_options = false; param_summary = [] }

let form_tool_approval ~message ~persist ~params =
  { message; fields = []; approval_actions = true;
    persist_options = persist; param_summary = params }

type tool_suggestion = {
  suggest_type : string;
  tool_id : string;
  install_url : string option;
}

let suggestion_payload s =
  [ ("suggest_type", s.suggest_type); ("tool_id", s.tool_id) ]
  @ (match s.install_url with
     | Some u -> [ ("install_url", u) ]
     | None -> [])

(* explicit display order wins over schema order *)
let display_params ~order params =
  let ranked =
    List.filter_map
      (fun k -> Option.map (fun v -> (k, v)) (List.assoc_opt k params))
      order
  in
  let rest = List.filter (fun (k, _) -> not (List.mem k order)) params in
  ranked @ rest

let numeric_answer ~minimum ~maximum text =
  match int_of_string_opt (String.trim text) with
  | None -> Error "not a number"
  | Some n when n < minimum || n > maximum -> Error "out of bounds"
  | Some n -> Ok n

type overlay = {
  queue : form list;
  current_idx : int;
  validation_error : string option;
  flash : bool;
  done_ : bool;
  events : string list;
  composer_text : string;
  chord_context : string;
}

let overlay_new form =
  { queue = [ form ]; current_idx = 0; validation_error = None;
    flash = false; done_ = false; events = []; composer_text = "";
    chord_context = "composer" }

let overlay_enqueue o form = { o with queue = o.queue @ [ form ] }

let overlay_current o = List.nth_opt o.queue 0

let overlay_move_field o delta n_fields =
  let idx = max 0 (min (n_fields - 1) (o.current_idx + delta)) in
  { o with current_idx = idx; flash = false; validation_error = None }

let overlay_submit o ~typed =
  match o.validation_error with
  | Some _ -> (o, None)
  | None -> ({ o with done_ = true }, Some ("accept", typed))

let overlay_persist_choice choice =
  match choice with
  | "accept_session" -> Some ("persist", "session")
  | "accept_always" -> Some ("persist", "always")
  | _ -> None

let overlay_ctrl_c o =
  ({ o with done_ = true; events = o.events @ [ "cancel" ] }, "handled")

(* externally resolved request dismisses without emitting
   events; the next queued form becomes current *)
let overlay_resolved o =
  match o.queue with
  | _ :: rest ->
      { o with queue = rest; done_ = (rest = []); current_idx = 0 }
  | [] -> { o with done_ = true }

let overlay_is_complete o = o.done_ && o.queue = []

(* wrapped URL keeps the complete OSC 8 destination *)
let wrap_url_link url width =
  let rec chunks i acc =
    if i >= String.length url then List.rev acc
    else
      let n = min width (String.length url - i) in
      chunks (i + n) (String.sub url i n :: acc)
  in
  (Printf.sprintf "\027]8;;%s\007" url, chunks 0 [])

let form_snapshot_lines f =
  [ f.message ]
  @ List.map (fun (name, _) -> name) f.fields
  @ (if f.approval_actions then [ "Accept"; "Decline"; "Cancel" ] else [])
  @ (if f.persist_options then [ "Accept for session"; "Always allow" ] else [])
  @ f.param_summary

(* ---- request user input resolved ---- *)

type request_overlay = { done_ : bool; turn : int; text : string }

let request_resolved o ~resolved_turn =
  if resolved_turn = o.turn then { o with done_ = true } else o

(* ---- reactive edits ---- *)

type edits = {
  confirmed : string;
  pending : (int * string) list; (* generation, value *)
  errors : (int * string) list;
  redraws : int;
}

let edits_new v = { confirmed = v; pending = []; errors = []; redraws = 0 }

let edits_submit e gen v =
  { e with pending = e.pending @ [ (gen, v) ]; redraws = e.redraws + 1 }

let edits_value e =
  match List.rev e.pending with (_, v) :: _ -> v | [] -> e.confirmed

(* superseded errors stay hidden; latest error restores
   confirmed state; server updates win over rollback *)
let edits_finish e gen result =
  let pending = List.filter (fun (g, _) -> g <> gen) e.pending in
  let is_latest =
    match List.rev e.pending with (g, _) :: _ -> g = gen | [] -> false
  in
  match result with
  | Ok () ->
      let v =
        match List.assoc_opt gen e.pending with
        | Some v -> v
        | None -> e.confirmed
      in
      ({ e with confirmed = v; pending }, Some (Ok ()))
  | Error msg ->
      if is_latest then
        ({ e with pending; errors = e.errors @ [ (gen, msg) ] },
         Some (Error msg))
      else ({ e with pending }, None)

let edits_server_update e v =
  { e with confirmed = v; redraws = e.redraws + 1 }

(* ---- theme files ---- *)

type theme_entry = { name : string; is_custom : bool }

let resolve_theme ~custom ~builtin name =
  if List.mem name custom then Some { name; is_custom = true }
  else if List.mem name builtin then Some { name; is_custom = false }
  else None

(* ---- session logs ---- *)

type log_run = { id : string; segments : int list; last_activity : int }

let log_cleanup runs ~now ~max_age =
  List.filter (fun r -> now - r.last_activity <= max_age) runs

let log_rotate r ~fails =
  if fails then Error "rotation failed" else Ok { r with segments = r.segments @ [ List.length r.segments + 1 ] }

let log_root_mode ~exists ~existing_mode =
  if exists then existing_mode else 0o700

(* feedback shares a byte budget across recent runs,
   never follows links, drops expired and private runs *)
let feedback_collect runs ~budget =
  let rec go acc used = function
    | [] -> List.rev acc
    | (name, size, is_link, expired) :: rest ->
        if is_link || expired || used + size > budget then go acc used rest
        else go (name :: acc) (used + size) rest
  in
  go [] 0 runs

(* ---- wrapping reuse ---- *)

let wrap_separator_reprocess ~separator text width =
  let words = String.split_on_char separator text in
  let rec pack lines cur = function
    | [] -> List.rev (if cur = "" then lines else cur :: lines)
    | w :: rest ->
        let cand = if cur = "" then w else cur ^ String.make 1 separator ^ w in
        if String.length cand <= width then pack lines cand rest
        else pack (cur :: lines) w rest
  in
  pack [] "" words

(* ---- adjacent suite / startup state ---- *)

type daemon = { compatible : bool; feature_enabled : bool; handshake_ok : bool }

let daemon_mode d =
  if d.compatible && d.handshake_ok then "daemon" else "embedded"

let approval_preset_scope ~initial_thread ~thread =
  thread = initial_thread

type trust = Undecided | Accepted | Cancelled

let trust_task_created = function Accepted -> true | _ -> false

let external_editor_roundtrip ~screen ~draft ~edited =
  (screen, edited, draft <> edited)

let govcloud_persist ~acknowledged config =
  if acknowledged then ("acknowledged", config) else ("pending", config)

type job = { stopped : bool; detached : bool; terminal_touched : bool }

let job_background_continue j =
  if j.detached then { j with stopped = false }
  else { j with stopped = false; terminal_touched = false }

let provider_resume_list providers = providers

let provider_first_turn ~saved ~gateway =
  match gateway with Some g -> g | None -> saved

let gateway_auth_before_chat ~authenticated = authenticated

let reconnect_restore ~draft ~notifications =
  (draft, List.map (fun n -> ("new", n)) notifications)

let screen_reader_record detected = ("screen_reader", detected)

let sixel_repaint ~cell_size ~draft = (cell_size, draft, true)

let strip_ansi s =
  let buf = Buffer.create (String.length s) in
  let rec go i =
    if i < String.length s then
      if s.[i] = '\027' && i + 1 < String.length s && s.[i + 1] = '[' then (
        let rec skip j =
          if j < String.length s
             && not (s.[j] >= '@' && s.[j] <= '~')
          then skip (j + 1)
          else j + 1
        in
        go (skip (i + 2)))
      else (
        Buffer.add_char buf s.[i];
        go (i + 1))
  in
  go 0;
  Buffer.contents buf

let title_after_continue ~continued title =
  if continued then Some title else None

let vt100_commit ~overflow = overflow

let png_frames ~width ~frame_width =
  if frame_width <= 0 then 0 else width / frame_width

let manager_escape_hatches = [ "manager"; "escape_hatch" ]

let runtime_depends_on_manager source =
  List.exists
    (fun h ->
      let rec sub i =
        i + String.length h <= String.length source
        && (String.sub source i (String.length h) = h || sub (i + 1))
      in
      sub 0)
    manager_escape_hatches
