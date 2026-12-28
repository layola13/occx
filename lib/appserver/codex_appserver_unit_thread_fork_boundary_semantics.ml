(* Unit-test transcription round 12 (appserver line):
   thread/fork prediction cutoff + turn-boundary value arms,
   semantic 1:1 from upstream app-server/src/
   request_processors/thread_processor.rs (thread_fork_inner
   guard order: disablePredictionMcp, prediction overrides,
   prediction ephemeral, attachToSource conflicts, sandbox/
   permissions conflict, prediction cutoff, source load,
   attach paginated parent, boundary exclusivity,
   deferGoalContinuation vs ephemeral, ephemeral paginated
   excludeTurns, then history truncation),
   app-server-protocol/src/protocol/v2/thread.rs
   (ThreadForkParams: path empty string deserializes as
   absent, lastTurnId/beforeTurnId optional-nullable) and
   core/src/thread_rollout_truncation.rs
   (truncate_rollout_after_turn_id keeps through the named
   terminal turn and rejects unknown / in-progress ids;
   truncate_rollout_before_turn_id keeps strictly before
   the named turn and rejects unknown ids), with
   core/src/thread_rollout_truncation_tests.rs pins.

   Lion four-class: pure semantic = cutoff presence (empty
   path absent, null boundary absent), boundary resolution
   and verbatim wording below; mock IO = direct processor
   dispatch probes in codex_selftest.ml (prediction cutoff
   rejects before load with no fork landing, unknown /
   in-progress boundary rejects with no fork landing, valid
   last/before boundaries truncate the fork turns);
   blocked = live prediction inheritance behind a valid
   prediction fork, paginated prepare_fork boundary
   machinery, synthetic legacy turn ids with no persisted
   TurnStarted boundary (not represented in the occx turn
   store) and the 14 native census arms (13 windows /
   1 macOS, cfg re-audited this round, none
   fake-converted); implementation detail = rollout-item
   cut indices (occx truncates its turn list at the same
   turn boundary) and rollback-marker interplay.
   ococ overlap: none (no thread/fork surface);
   registered only. *)

let blocked_count = 14
let blocked_windows_count = 13
let blocked_macos_count = 1
let blocked_converted_this_round = 0

let transcribed_modules =
  [
    ("app-server/src/request_processors/thread_processor.rs", 0);
    ("app-server-protocol/src/protocol/v2/thread.rs", 0);
    ("core/src/thread_rollout_truncation.rs", 0);
    ("core/src/thread_rollout_truncation_tests.rs", 0);
  ]

let invalid_request_error_code = -32600

let prediction_cutoff_error =
  "`experimentalPredictionMode` requires a thread id without a \
   path or turn cutoff"

let boundary_conflict_error =
  "`beforeTurnId` cannot be combined with `lastTurnId`"

let last_turn_not_found_error turn_id =
  Printf.sprintf
    "lastTurnId '%s' was not found in the source thread" turn_id

let last_turn_in_progress_error turn_id =
  Printf.sprintf
    "lastTurnId '%s' identifies an in-progress turn" turn_id

let before_turn_not_found_error turn_id =
  Printf.sprintf
    "beforeTurnId '%s' was not found in the source thread" turn_id

let guard_order =
  [
    "decode";
    "disable_prediction_mcp";
    "prediction_overrides";
    "prediction_ephemeral";
    "attach_conflicts";
    "sandbox_permissions_conflict";
    "prediction_cutoff";
    "source_load";
    "attach_paginated_parent";
    "boundary_exclusivity";
    "defer_goal_ephemeral";
    "ephemeral_paginated_exclude_turns";
    "boundary_truncation";
    "fork_create";
  ]

(* deserialize_empty_path_as_none: an empty-string path is
   absent, so it neither redirects the fork nor trips the
   prediction cutoff. *)
let path_present = function Some path -> path <> "" | None -> false

(* thread_fork_inner prediction cutoff, before the source
   load: prediction mode forks by thread id only. *)
let prediction_cutoff_rejection ~prediction ~path ~last_turn_id
    ~before_turn_id =
  if
    prediction
    && (path_present path || last_turn_id <> None
       || before_turn_id <> None)
  then Some prediction_cutoff_error
  else None

(* Boundary resolution over (turn_id, status) pairs in
   source order.  Returns the kept turn ids.  Exclusivity
   is the caller's earlier guard; both set here resolves as
   the conflict error so no caller can fork full history
   by skipping it. *)
let resolve_boundary ~last_turn_id ~before_turn_id turns =
  match (last_turn_id, before_turn_id) with
  | Some _, Some _ -> Error boundary_conflict_error
  | None, None -> Ok (List.map fst turns)
  | Some last, None -> (
      match List.find_opt (fun (id, _) -> id = last) turns with
      | None -> Error (last_turn_not_found_error last)
      | Some (_, "inProgress") ->
          Error (last_turn_in_progress_error last)
      | Some _ ->
          let rec keep acc = function
            | [] -> List.rev acc
            | (id, _) :: rest ->
                if id = last then List.rev (id :: acc)
                else keep (id :: acc) rest
          in
          Ok (keep [] turns))
  | None, Some before -> (
      match List.find_opt (fun (id, _) -> id = before) turns with
      | None -> Error (before_turn_not_found_error before)
      | Some _ ->
          let rec keep acc = function
            | [] -> List.rev acc
            | (id, _) :: rest ->
                if id = before then List.rev acc
                else keep (id :: acc) rest
          in
          Ok (keep [] turns))
