(* Chatwidget turn/session main-path decision surface
   (tui support round 3 line A, 2026-12-27), transcribed
   from upstream chatwidget/tests/status_and_layout.rs
   lines 2829-6096 semantics: a streamed final answer
   never ends the turn by itself, interrupts pause an
   active goal exactly once, thread-usage/headline
   completions only apply to their owning thread/request,
   and session (re)configuration clears goal footer
   state.  Fail-open first: stale completions, other
   threads' goal updates and unsupported/disabled usage
   features never mutate visible state or retry.
   Goal footer wording reuses Codex_footer_surface.
   Registered unwired gap: the live chatwidget loop does
   not yet delegate to this state machine. *)

let contains hay needle =
  let lh = String.length hay and ln = String.length needle in
  let rec go i =
    i + ln <= lh && (String.sub hay i ln = needle || go (i + 1))
  in
  ln = 0 || go 0

(* ---- turn lifecycle / status indicator ---- *)

type turn = {
  running : bool;
  indicator_visible : bool;
  header : string;
  details : string option;
  queued : int;
  pending_steers : int;
  goal_active : bool;
  goal_paused_events : int;
  interrupt_ops : int;
  quit_hint_visible : bool;
  hook_running_visible : bool;
}

let idle_turn =
  { running = false; indicator_visible = false; header = "Working";
    details = None; queued = 0; pending_steers = 0;
    goal_active = false; goal_paused_events = 0; interrupt_ops = 0;
    quit_hint_visible = false; hook_running_visible = false }

let start_turn ?(goal_active = false) () =
  { idle_turn with running = true; indicator_visible = true;
    goal_active }

(* A final-answer phase (streamed or single-line, long or
   after queue drain) keeps the task running until the
   turn-completion event; queued input stays queued and
   no interrupt op is emitted. *)
let stream_final_answer t = { t with running = true;
                                     indicator_visible = true }

let complete_turn t =
  if t.pending_steers > 0 then
    (* Pending steer is submitted as the next user turn and
       the indicator is restored for it. *)
    { t with running = true; indicator_visible = true;
      pending_steers = 0 }
  else
    { t with running = false; indicator_visible = false;
      hook_running_visible = false }

(* Stop-hook retry after a final answer restores Working;
   its eventual completion hides the indicator again. *)
let stop_hook_retry t =
  { t with running = true; indicator_visible = true }

type interrupt_kind = Ctrl_c | Esc | Request_user_input

(* Any interrupt of an active-goal turn emits exactly one
   Interrupt op and pauses the goal once; a second
   interrupt of the already-paused goal emits nothing. *)
let interrupt _kind t =
  if not t.running then t
  else
    { t with running = false; indicator_visible = false;
      hook_running_visible = false;
      interrupt_ops = t.interrupt_ops + 1;
      goal_paused_events =
        t.goal_paused_events + (if t.goal_active then 1 else 0);
      goal_active = false }

(* Input acknowledgement of an active goal (program status)
   stays Working; it is not a completion. *)
let acknowledge_input t =
  if t.goal_active then { t with running = true;
                                 indicator_visible = true }
  else t

let commentary_then_command t =
  { t with running = true; indicator_visible = true;
    header = "Checking" }

let working_frame ~with_tip t =
  if not t.running then ""
  else
    "Working (esc to interrupt)"
    ^ (if with_tip then "\nTip: Try /help." else "")

(* Small heights: the running state is hidden (frame equals
   idle) below the minimum height; idle snapshots still
   render.  Pet draw geometry is independent. *)
let running_visible_at_height ~height t =
  t.running && height >= 6

let pet_draw ~width ~height =
  (* Upstream pin: 80x24-ish frame -> x=51 y=14 columns=9. *)
  (width - 29, height - 10, 9)

(* Added history wraps at the pet-adjusted width while a
   pet is loaded, and at full width otherwise / after the
   pet request resolves to none. *)
let history_wrap_width ~width ~pet_columns =
  if pet_columns > 0 then width - pet_columns - 2 else width

(* Approval modal over the status widget hides the cursor
   and parks it on the modal input row. *)
let approval_modal_cursor ~height = (true, (height - 2, 1))

(* Stream errors update (and if hidden, restore) the status
   indicator header/details; they add no history cell. *)
let stream_error ~msg ~details t =
  { t with indicator_visible = true; header = msg;
    details = Some details }

(* ---- warning history cells ---- *)

type warning_state = {
  cells : string list;
  seen_model_slugs : string list;
  invalid_status_line_warned : bool;
}

let empty_warnings =
  { cells = []; seen_model_slugs = [];
    invalid_status_line_warned = false }

let add_warning ~kind ~text w =
  match kind with
  | `Model_metadata slug ->
      if List.mem slug w.seen_model_slugs then w
      else
        { w with cells = w.cells @ [ text ];
          seen_model_slugs = slug :: w.seen_model_slugs }
  | `Invalid_status_line ->
      if w.invalid_status_line_warned then w
      else
        { w with cells = w.cells @ [ text ];
          invalid_status_line_warned = true }
  | `Generic | `Unsupported_code_mode ->
      { w with cells = w.cells @ [ text ] }

(* ---- status-line context / hostname ---- *)

let context_used_label pct =
  Printf.sprintf "Context %d%% used" pct

let context_remaining_label pct =
  Printf.sprintf "Context %d%% remaining" pct

(* Legacy context-usage item renders as context-used. *)
let legacy_context_label pct = context_used_label pct

let hostname_label ~probe = probe ()

(* ---- thread usage (estimated cost / credits) refresh ---- *)

type usage = {
  thread_id : string;
  wants_cost : bool;
  wants_credits : bool;
  supported_plan : bool;
  disabled_by_backend : bool;
  request_in_flight : bool;
  requests_sent : int;
  cost : string option;
  credits : string option;
}

let usage_init ~thread_id ~wants_cost ~wants_credits
    ?(supported_plan = true) () =
  { thread_id; wants_cost; wants_credits; supported_plan;
    disabled_by_backend = false; request_in_flight = false;
    requests_sent = 0; cost = None; credits = None }

(* Cost and credits (footer and/or title) share one backend
   request; unsupported plans and backend-disabled features
   never request, and idle state never polls. *)
let usage_maybe_request u =
  if
    ((u.wants_cost && u.cost = None)
     || (u.wants_credits && u.credits = None))
    && u.supported_plan
    && not u.disabled_by_backend && not u.request_in_flight
  then
    { u with request_in_flight = true;
      requests_sent = u.requests_sent + 1 }
  else u

(* Only the owning thread's completion applies; a stale
   thread completion is rejected and changes nothing.
   A backend "disabled" result stops all retries.  Cached
   amounts survive a settlement refresh that returns no
   new value for that field. *)
let usage_finish u ~thread_id ~cost ~credits ~disabled =
  if thread_id <> u.thread_id then (false, u)
  else if disabled then
    ( true,
      { u with request_in_flight = false;
        disabled_by_backend = true; cost = None; credits = None } )
  else
    ( true,
      { u with request_in_flight = false;
        cost = (match cost with Some _ -> cost | None -> u.cost);
        credits =
          (match credits with Some _ -> credits | None -> u.credits) } )

(* Completed, interrupted and failed turns all refresh
   estimated usage (settlement), title-only included. *)
type turn_outcome = Completed | Interrupted | Failed

let usage_on_turn_end _outcome u =
  if
    (u.wants_cost || u.wants_credits) && u.supported_plan
    && not u.disabled_by_backend
  then
    { u with request_in_flight = true;
      requests_sent = u.requests_sent + 1 }
  else u

let usage_footer u =
  match (u.wants_cost, u.cost, u.wants_credits, u.credits) with
  | true, Some c, true, Some cr -> Some (c ^ " · " ^ cr)
  | true, Some c, _, _ -> Some c
  | _, _, true, Some cr -> Some cr
  | _ -> None

let usage_title u =
  match (u.wants_credits, u.credits, u.wants_cost, u.cost) with
  | true, Some cr, _, _ -> Some cr
  | _, _, true, Some c -> Some c
  | _ -> None

(* ---- workspace headline ---- *)

type headline = {
  request_id : int;
  pending : bool;
  value : string option;
  messages_disabled : bool;
  backend_auth : bool;
  chatgpt_account : bool;
}

let headline_init ~request_id ?(backend_auth = false)
    ?(chatgpt_account = true) () =
  { request_id; pending = true; value = None;
    messages_disabled = false; backend_auth; chatgpt_account }

(* Fetch is allowed with backend auth even without a
   ChatGPT account; with neither it never fetches. *)
let headline_may_fetch h = h.backend_auth || h.chatgpt_account

(* Only the current request's result applies: a replacement
   widget / post-account-update stale id is rejected. *)
let headline_apply h ~request_id ~value ~feature_disabled =
  if request_id <> h.request_id then (false, h)
  else if feature_disabled then
    (true, { h with pending = false; value = None;
                    messages_disabled = true })
  else
    (true, { h with pending = false; value;
                    messages_disabled = false })

(* Account update clears headline state and invalidates
   in-flight results by advancing the request id. *)
let headline_account_update h =
  { h with request_id = h.request_id + 1; pending = true;
    value = None; messages_disabled = false }

let headline_footer h =
  match h.value with Some v -> Some v | None -> Some "Ready"

(* ---- git branch status line ---- *)

type branch = {
  enabled : bool;
  value : string option;
  pending : bool;
  lookup_complete : bool;
}

let branch_init ~enabled =
  { enabled; value = None; pending = false;
    lookup_complete = false }

let branch_disable _b =
  { enabled = false; value = None; pending = false;
    lookup_complete = false }

(* Turn completion and interrupt both refresh the branch
   when enabled; disabled never refreshes. *)
let branch_on_turn_end _outcome b =
  if b.enabled then { b with pending = true } else b

(* ---- processing tier / fast mode / model+reasoning ---- *)

(* Fast only counts for fast-capable catalogued models with
   the feature enabled on a supporting provider; flex is
   shown as-is; everything else is Standard. *)
let tier_label ~tier ~fast_capable ~feature_enabled
    ~provider_supports =
  match tier with
  | Some "fast" when fast_capable && feature_enabled
                     && provider_supports -> "fast"
  | Some "flex" when provider_supports -> "Flex"
  | _ -> "Standard"

let model_reasoning_label ~model ~effort ~tier_label =
  model ^ " " ^ effort
  ^ (if tier_label = "fast" then " fast"
     else if tier_label = "Flex" then " flex"
     else if tier_label = "low latency" then " low latency"
     else "")

(* Reasoning-only item renders just the effort, in both
   footer and title; mode switch re-renders without a
   manual refresh (effort follows the active mode). *)
let effort_for_mode ~default_effort ~plan_effort ~plan_active =
  if plan_active then plan_effort else default_effort

(* ---- goal status indicator / session ---- *)

type goal_status =
  | G_active | G_paused | G_blocked | G_usage_limited
  | G_budget_limited | G_complete

let fmt_k n =
  if n >= 1000 then Printf.sprintf "%dK" (n / 1000)
  else string_of_int n

let goal_indicator ~status ~token_budget ~tokens_used
    ~time_used_seconds =
  let open Codex_footer_surface in
  match status with
  | G_active ->
      Some
        (Goal_active
           (Some
              (match token_budget with
               | Some b ->
                   fmt_k tokens_used ^ " / " ^ fmt_k b
               | None ->
                   Printf.sprintf "%dm" (time_used_seconds / 60))))
  | G_paused -> Some Goal_paused
  | G_blocked -> Some Goal_blocked
  | G_usage_limited -> Some Goal_usage_limited
  | G_budget_limited ->
      Some
        (Goal_budget_limited
           (match token_budget with
            | Some b ->
                Some (fmt_k tokens_used ^ " / " ^ fmt_k b ^ " tokens")
            | None -> None))
  | G_complete ->
      Some
        (Goal_complete
           (match token_budget with
            | Some _ -> Some (fmt_k tokens_used ^ " tokens")
            | None -> None))

let goal_line ind =
  match Codex_footer_surface.goal_status_indicator_line ind with
  | None -> None
  | Some spans ->
      Some
        (String.concat ""
           (List.map (fun s -> s.Codex_footer_surface.span_text) spans))

type session_goal = {
  thread_id : string;
  indicator : Codex_footer_surface.goal_status_indicator option;
  budget_limited_turn_ids : string list;
}

(* A goal update for another thread is ignored entirely. *)
let apply_goal_update s ~thread_id ~indicator ~turn_id =
  if thread_id <> s.thread_id then s
  else
    { s with indicator;
      budget_limited_turn_ids =
        (match turn_id with
         | Some id -> id :: s.budget_limited_turn_ids
         | None -> s.budget_limited_turn_ids) }

(* Session (re)configuration clears the goal footer and
   budget-limited turn set. *)
let session_configured s =
  { s with indicator = None; budget_limited_turn_ids = [] }

(* ---- runtime metrics / agent messages / deltas ---- *)

type metrics = { ttft_ms : int; tbt_ms : int }

(* Final separator sums totals across websocket timings;
   each log line keeps its own TTFT/TBT wording. *)
let metrics_log m =
  Printf.sprintf "TTFT: %dms (iapi) TBT: %dms (service)"
    m.ttft_ms m.tbt_ms

let metrics_total a b =
  { ttft_ms = a.ttft_ms + b.ttft_ms;
    tbt_ms = a.tbt_ms + b.tbt_ms }

(* Multiple agent messages in one turn each emit a header,
   in order; final reasoning then message without deltas
   both render; deltas then the same final message render
   once (no duplicate). *)
let render_messages msgs =
  List.concat_map (fun m -> [ "• " ^ m ]) msgs

let dedupe_final ~streamed ~final =
  if streamed = final then [ final ] else [ streamed; final ]

(* Unterminated prose is visible before completion with no
   queued lines left behind. *)
let unterminated_visible ~text ~completed =
  (text <> "", if completed then 0 else 0)

type delta_kind = Agent_delta | Plan_delta | Reasoning_delta

(* Redraw scheduling: an unchanged unterminated tail does
   not redraw; a newline delta after a no-op catch-up does
   (agent and plan alike, plan hides the status indicator);
   reasoning redraws only when the latest usable line
   changes and never double-schedules a visible status
   redraw. *)
let delta_redraw ~kind ~changed ~newline ~status_visible =
  match kind with
  | Agent_delta | Plan_delta -> changed || newline
  | Reasoning_delta -> changed && not status_visible

let plan_delta_status_visible = false

(* Regular commit tick clears an orphaned plan stream tail;
   a live (non-orphaned) tail survives. *)
let commit_tick ~orphaned ~active_tail =
  if orphaned then false else active_tail

(* Reasoning delta recreates a missing status indicator and
   restores its header, extended once preparing a response. *)
let reasoning_header ~preparing =
  if preparing then "Checking files and preparing a response"
  else "Checking files"
