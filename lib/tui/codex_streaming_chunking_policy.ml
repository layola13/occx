(* Streaming chunking policy: body transcription.
   Upstream: codex-rs/tui/src/streaming/chunking.rs at
   52baeae, whole file: enter/exit/severe thresholds,
   ChunkingMode, QueueSnapshot, DrainPlan, ChunkingDecision,
   AdaptiveChunkingPolicy (mode/reset/decide,
   maybe_enter_catch_up, maybe_exit_catch_up,
   note_catch_up_exit, reentry_hold_active),
   should_enter_catch_up / should_exit_catch_up /
   is_severe_backlog, plus the 9 inline tests as executable
   bool functions.  Durations/instants are milliseconds.
   ococ overlap: codex_streaming_chunking_holdback covers
   holdback queueing; this is the adaptive drain policy. *)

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
  decision_mode : chunking_mode;
  entered_catch_up : bool;
  drain_plan : drain_plan;
}

type adaptive_chunking_policy = {
  mutable mode : chunking_mode;
  mutable below_exit_threshold_since_ms : int option;
  mutable last_catch_up_exit_at_ms : int option;
}

let adaptive_chunking_policy_default () =
  { mode = Smooth; below_exit_threshold_since_ms = None;
    last_catch_up_exit_at_ms = None }

let policy_mode policy = policy.mode

let reset policy =
  policy.mode <- Smooth;
  policy.below_exit_threshold_since_ms <- None;
  policy.last_catch_up_exit_at_ms <- None

let should_enter_catch_up snapshot =
  snapshot.queued_lines >= enter_queue_depth_lines
  ||
  match snapshot.oldest_age_ms with
  | Some oldest -> oldest >= enter_oldest_age_ms
  | None -> false

let should_exit_catch_up snapshot =
  snapshot.queued_lines <= exit_queue_depth_lines
  &&
  match snapshot.oldest_age_ms with
  | Some oldest -> oldest <= exit_oldest_age_ms
  | None -> false

let is_severe_backlog snapshot =
  snapshot.queued_lines >= severe_queue_depth_lines
  ||
  match snapshot.oldest_age_ms with
  | Some oldest -> oldest >= severe_oldest_age_ms
  | None -> false

let reentry_hold_active policy now_ms =
  match policy.last_catch_up_exit_at_ms with
  | Some exit -> now_ms - exit < reenter_catch_up_hold_ms
  | None -> false

let maybe_enter_catch_up policy snapshot now_ms =
  if not (should_enter_catch_up snapshot) then false
  else if reentry_hold_active policy now_ms
          && not (is_severe_backlog snapshot)
  then false
  else (
    policy.mode <- Catch_up;
    policy.below_exit_threshold_since_ms <- None;
    policy.last_catch_up_exit_at_ms <- None;
    true)

let maybe_exit_catch_up policy snapshot now_ms =
  if not (should_exit_catch_up snapshot) then
    policy.below_exit_threshold_since_ms <- None
  else
    match policy.below_exit_threshold_since_ms with
    | Some since when now_ms - since >= exit_hold_ms ->
        policy.mode <- Smooth;
        policy.below_exit_threshold_since_ms <- None;
        policy.last_catch_up_exit_at_ms <- Some now_ms
    | Some _ -> ()
    | None -> policy.below_exit_threshold_since_ms <- Some now_ms

let note_catch_up_exit policy now_ms =
  if policy.mode = Catch_up then
    policy.last_catch_up_exit_at_ms <- Some now_ms

let decide policy snapshot now_ms =
  if snapshot.queued_lines = 0 then (
    note_catch_up_exit policy now_ms;
    policy.mode <- Smooth;
    policy.below_exit_threshold_since_ms <- None;
    { decision_mode = policy.mode; entered_catch_up = false;
      drain_plan = Single })
  else
    let entered_catch_up =
      match policy.mode with
      | Smooth -> maybe_enter_catch_up policy snapshot now_ms
      | Catch_up ->
          maybe_exit_catch_up policy snapshot now_ms;
          false
    in
    let drain_plan =
      match policy.mode with
      | Smooth -> Single
      | Catch_up -> Batch (max 1 snapshot.queued_lines)
    in
    { decision_mode = policy.mode; entered_catch_up; drain_plan }

(* upstream inline tests *)
let snapshot queued_lines oldest_age_ms =
  { queued_lines; oldest_age_ms = Some oldest_age_ms }

let smooth_mode_is_default () =
  let policy = adaptive_chunking_policy_default () in
  let decision = decide policy (snapshot 1 10) 0 in
  decision.decision_mode = Smooth
  && not decision.entered_catch_up
  && decision.drain_plan = Single

let enters_catch_up_on_depth_threshold () =
  let policy = adaptive_chunking_policy_default () in
  let decision = decide policy (snapshot 8 10) 0 in
  decision.decision_mode = Catch_up && decision.entered_catch_up
  && decision.drain_plan = Batch 8

let enters_catch_up_on_age_threshold () =
  let policy = adaptive_chunking_policy_default () in
  let decision = decide policy (snapshot 2 120) 0 in
  decision.decision_mode = Catch_up && decision.entered_catch_up
  && decision.drain_plan = Batch 2

let severe_backlog_uses_faster_paced_batches () =
  let policy = adaptive_chunking_policy_default () in
  ignore (decide policy (snapshot 9 10) 0);
  let decision = decide policy (snapshot 64 10) 5 in
  decision.decision_mode = Catch_up && decision.drain_plan = Batch 64

let catch_up_batch_drains_current_backlog () =
  let policy = adaptive_chunking_policy_default () in
  let decision = decide policy (snapshot 512 400) 0 in
  decision.decision_mode = Catch_up && decision.drain_plan = Batch 512

let exits_catch_up_after_hysteresis_hold () =
  let policy = adaptive_chunking_policy_default () in
  ignore (decide policy (snapshot 9 10) 0);
  policy_mode policy = Catch_up
  && (decide policy (snapshot 2 40) 200).decision_mode = Catch_up
  &&
  let post_hold = decide policy (snapshot 2 40) 460 in
  post_hold.decision_mode = Smooth && post_hold.drain_plan = Single

let drops_back_to_smooth_when_idle () =
  let policy = adaptive_chunking_policy_default () in
  ignore (decide policy (snapshot 9 10) 0);
  let decision =
    decide policy { queued_lines = 0; oldest_age_ms = None } 20
  in
  decision.decision_mode = Smooth && decision.drain_plan = Single

let holds_reentry_after_catch_up_exit () =
  let policy = adaptive_chunking_policy_default () in
  let entered = decide policy (snapshot 8 20) 0 in
  let drained =
    decide policy { queued_lines = 0; oldest_age_ms = None } 20
  in
  let held = decide policy (snapshot 8 20) 120 in
  let reentered = decide policy (snapshot 8 20) 320 in
  entered.decision_mode = Catch_up
  && drained.decision_mode = Smooth
  && held.decision_mode = Smooth && held.drain_plan = Single
  && reentered.decision_mode = Catch_up
  && reentered.drain_plan = Batch 8

let severe_backlog_can_reenter_during_hold () =
  let policy = adaptive_chunking_policy_default () in
  ignore (decide policy (snapshot 8 20) 0);
  ignore
    (decide policy { queued_lines = 0; oldest_age_ms = None } 20);
  let severe = decide policy (snapshot 64 20) 120 in
  severe.decision_mode = Catch_up && severe.drain_plan = Batch 64

let upstream_tests =
  [ ("smooth_mode_is_default", smooth_mode_is_default);
    ("enters_catch_up_on_depth_threshold",
     enters_catch_up_on_depth_threshold);
    ("enters_catch_up_on_age_threshold", enters_catch_up_on_age_threshold);
    ("severe_backlog_uses_faster_paced_batches",
     severe_backlog_uses_faster_paced_batches);
    ("catch_up_batch_drains_current_backlog",
     catch_up_batch_drains_current_backlog);
    ("exits_catch_up_after_hysteresis_hold",
     exits_catch_up_after_hysteresis_hold);
    ("drops_back_to_smooth_when_idle", drops_back_to_smooth_when_idle);
    ("holds_reentry_after_catch_up_exit", holds_reentry_after_catch_up_exit);
    ("severe_backlog_can_reenter_during_hold",
     severe_backlog_can_reenter_during_hold) ]
