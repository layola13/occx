(* Session.view watermark semantics from core/test/session-view.test.ts
   (read as plain text): viewing copies the observed idle time into
   viewed without touching updated/recency; a stale watermark never
   regresses viewed; a watermark newer than idle is ignored;
   execution succeeded/failed/interrupted(user) set idle+outcome,
   interrupted(shutdown) leaves both unchanged. *)

type attention = {
  idle : int64 option;
  viewed : int64 option;
  outcome : string option;
  updated : int64;
}

let empty ~updated = { idle = None; viewed = None; outcome = None; updated }

let view attention ~idle =
  match attention.idle with
  | None -> attention
  | Some current ->
      if idle > current then attention
      else
        let viewed =
          match attention.viewed with
          | Some v when v >= idle -> Some v
          | _ -> Some idle
        in
        { attention with viewed }

let execution_succeeded attention ~now =
  { attention with idle = Some now; outcome = Some "succeeded" }

let execution_failed attention ~now =
  { attention with idle = Some now; outcome = Some "failed" }

let execution_interrupted attention ~now ~reason =
  if reason = "shutdown" then attention
  else { attention with idle = Some now; outcome = Some "interrupted" }

let unread attention =
  match (attention.idle, attention.viewed) with
  | Some idle, Some viewed -> idle > viewed
  | Some _, None -> true
  | _ -> false

(* Reactive other-tab unread (context/session-tabs.tsx status()
   reads data.session.get, a store fed by session events): the
   local snapshot and a fresh row read merge monotonically --
   idle/viewed never regress, and the outcome follows whichever
   idle watermark is newer, so a foreign completion (fresh idle)
   lights the badge and a foreign acknowledgement (fresh viewed)
   clears it, while a locally-driven session whose row write lags
   keeps its in-memory terminal state. *)
let merge_attention local remote =
  let idle, outcome =
    match (local.idle, remote.idle) with
    | Some l, Some r when r > l -> (Some r, remote.outcome)
    | Some _ as idle, _ -> (idle, local.outcome)
    | None, idle -> (idle, remote.outcome)
  in
  let viewed =
    match (local.viewed, remote.viewed) with
    | Some l, Some r -> Some (max l r)
    | (Some _ as v), None -> v
    | None, v -> v
  in
  { idle; viewed; outcome; updated = max local.updated remote.updated }

let attention_of_session (session : Session.t) =
  {
    idle = session.Session.time_idle;
    viewed = session.Session.time_viewed;
    outcome = session.Session.outcome;
    updated = session.Session.time_updated;
  }

(* session-tabs.tsx status.unread: root only, failed outcome is
   the error badge, anything else activity. *)
let unread_kind ~idle ~viewed ~outcome =
  if not (unread { idle; viewed; outcome; updated = 0L }) then None
  else if outcome = Some "failed" then Some `Error
  else Some `Activity

(* The session.view acknowledgement effect (session-tabs.tsx):
   viewed state is server-global, so it runs even with tabs
   disabled. Only while the terminal is focused (the focused
   signal starts undefined and the effect requires === true, so
   the caller passes [focused = Some true], never a default) and
   a session route is shown; the watermark is recorded before the request
   so event-driven re-runs don't re-post it. A failure forgets
   the watermark and retries with backoff (250ms doubling,
   capped at 5s); a success resets the attempt count. *)
type ack_state = {
  acknowledged : (string * int64) list;
  attempt : int;
  retry_at : float; (* epoch seconds; 0 = no retry pending *)
}

let ack_empty = { acknowledged = []; attempt = 0; retry_at = 0. }

let view_retry_delay attempt =
  min (0.25 *. (2. ** float_of_int attempt)) 5.

(* Decide whether to post session.view now. Returns the next
   state (watermark recorded when posting) and the idle
   watermark to post, if any. *)
let ack_due state ~now ~focused ~session_id ~idle ~viewed =
  match idle with
  | None -> (state, None)
  | Some idle ->
      if not focused then (state, None)
      else if now < state.retry_at then (state, None)
      else if List.assoc_opt session_id state.acknowledged = Some idle
      then (state, None)
      else if
        not
          (unread
             { idle = Some idle; viewed; outcome = None; updated = 0L })
      then (state, None)
      else
        ( {
            state with
            acknowledged =
              (session_id, idle)
              :: List.filter
                   (fun (id, _) -> id <> session_id)
                   state.acknowledged;
          },
          Some idle )

let ack_succeeded state = { state with attempt = 0; retry_at = 0. }

let ack_failed state ~now ~session_id ~idle =
  if List.assoc_opt session_id state.acknowledged <> Some idle then state
  else
    {
      acknowledged =
        List.filter (fun (id, _) -> id <> session_id) state.acknowledged;
      attempt = state.attempt + 1;
      retry_at = now +. view_retry_delay state.attempt;
    }

(* Apply to a live Session.t (server session.view + execution
   terminal transitions share this path). *)
let apply_view (session : Session.t) ~idle =
  let attention =
    view
      {
        idle = session.Session.time_idle;
        viewed = session.Session.time_viewed;
        outcome = session.Session.outcome;
        updated = session.Session.time_updated;
      }
      ~idle
  in
  session.Session.time_viewed <- attention.viewed

(* projector.ts terminalSummary(advance): a new terminal must
   advance time_idle even within one millisecond (unread is a
   strict comparison): max(now, time_idle + 1). Interrupted
   (shutdown) leaves idle/outcome unchanged (projectIdle). *)
let apply_execution (session : Session.t) ~now ~outcome ~reason =
  let attention =
    {
      idle = session.Session.time_idle;
      viewed = session.Session.time_viewed;
      outcome = session.Session.outcome;
      updated = session.Session.time_updated;
    }
  in
  let next =
    match outcome with
    | "succeeded" -> execution_succeeded attention ~now
    | "failed" -> execution_failed attention ~now
    | _ -> execution_interrupted attention ~now ~reason
  in
  (match (next.idle, session.Session.time_idle) with
   | Some idle, Some previous when idle <= previous
       && not (outcome = "interrupted" && reason = "shutdown") ->
       session.Session.time_idle <- Some (Int64.add previous 1L)
   | _ -> session.Session.time_idle <- next.idle);
  session.Session.outcome <- next.outcome
