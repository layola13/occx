(* Provider live interpreter semantics.

   Scope (COVERAGE.md remaining long tail, item by item):
   1. bin/main root wiring execution semantics: the
      [main_root_plan] of Codex_engine_acceptance deepened into an
      executable, validated lifecycle state machine (bin/main
      itself stays integrator-owned and untouched).
   2. The live interpreter proper: a typed instruction program
      over injected primitives, generalising the flat effect
      list of Codex_engine_acceptance section 7 with branching,
      bounded retry, budgets, cancellation and exactly-once
      LIFO cleanup, instantiated for media / platform /
      registration programs.
   3. Precomputed-table comparison: every precomputed table the
      provider ships (CRC-32, LL/ML code tables, predefined FSE
      distributions, HPACK Huffman, caller budgets, engine
      feature names) checked against a recomputation, with a
      structured first-difference report instead of a boolean.
   4. Crate goldens semantics: the provider crates' test /
      snapshot surface as a registry, insta snapshot parsing,
      and the normalisation + comparison rules a golden diff
      must apply (redaction, ordering, float spelling, paths,
      timestamps) before it may call two outputs equal.
   5. zstd sequence emission + Huffman literals (RFC 8878
      3.1.1.3.1 / 4.2): package-merge weights, direct and
      FSE-compressed weight headers, 1-stream and 4-stream
      Huffman literals sections, treeless reuse, and a full
      opt-in frame encoder joining Codex_zstd_fse sequences
      with Huffman literals. Activation stays opt-in until
      differential testing resumes (hard instruction).
   6. sqrequest four-capability acceptance semantics: the full
      acceptance matrix over (timeout_ms, ws_proxy_head,
      client_identity, h2_alpn) x request shape, probe
      transcript validation, generation invalidation and
      observed-proof upgrading.
   7. Precision corners: saturating deadline/backoff
      arithmetic, boundary tables for every size encoding this
      track emits, exit-code/signal mapping edges.

   Reuse (iron rule): sqrequest remains the transport through
   Codex_root_wiring / Codex_root_contract_bodies / Codex_engine_acceptance
   senders; compression reuses Codex_compress (LZ77 parse,
   code tables, xxHash64) and Codex_zstd_fse (FSE tables,
   sequence section) unchanged. No network is touched: every
   effect and clock is injected. *)

module J = Codex_json
module C = Codex_compress
module F = Codex_zstd_fse
module L = Codex_root_contract_bodies
module R = Codex_root_wiring
module E = Codex_engine_acceptance
module U = Codex_encoding_utilities

(* ================================================================= *)
(* 0. Precision primitives (used by every section below)             *)
(* ================================================================= *)

(* Saturating arithmetic for deadline / budget math. Upstream
   uses Duration + Instant (saturating in practice through
   checked_add fallbacks) and u64 millisecond counters; OCaml
   [int] is 63-bit, so every addition that mixes a wall-clock
   reading with a caller-supplied budget saturates instead of
   wrapping into the past, which would read as "already
   expired" and cancel a live request. *)
let sat_add a b =
  if a > 0 && b > max_int - a then max_int
  else if a < 0 && b < min_int - a then min_int
  else a + b

let sat_sub a b =
  if b < 0 && a > max_int + b then max_int
  else if b > 0 && a < min_int + b then min_int
  else a - b

let sat_mul a b =
  if a = 0 || b = 0 then 0
  else if a > 0 && b > 0 && a > max_int / b then max_int
  else if a < 0 && b < 0 && a < max_int / b then max_int
  else if a > 0 && b < 0 && b < min_int / a then min_int
  else if a < 0 && b > 0 && a < min_int / b then min_int
  else a * b

let clamp_int ~lo ~hi value = max lo (min hi value)

(* Milliseconds <-> seconds with upstream rounding: budgets are
   stored in ms, displayed in whole seconds rounded half up;
   a sub-second budget never displays as 0s when it is armed. *)
let ms_to_display_seconds ms =
  if ms <= 0 then 0 else max 1 ((ms + 500) / 1000)

let seconds_to_ms seconds = sat_mul seconds 1000

(* Exponential backoff with cap, attempt counting from 0:
   base, 2*base, 4*base, ... never above cap, never negative,
   and a negative attempt is attempt 0 (callers that decrement
   a retry counter past zero must not get a shorter-than-base
   sleep). Mirrors the retry tables in Codex_retry and the
   registration scheduler in Codex_engine_acceptance. *)
let backoff_ms ~base_ms ~cap_ms attempt =
  let attempt = max 0 attempt in
  let shift = min attempt 30 in
  min cap_ms (sat_mul base_ms (1 lsl shift))

(* Percentage of a budget consumed, clamped to 0..100; a zero
   or negative budget is 100% consumed once armed (the
   zero-budget-already-expired rule of the timeout knob). *)
let budget_consumed_percent ~budget_ms ~elapsed_ms =
  if budget_ms <= 0 then 100
  else clamp_int ~lo:0 ~hi:100 (sat_mul elapsed_ms 100 / budget_ms)

(* Byte-size boundary helper shared by the zstd encodings:
   which encoding tier a size falls into, as data, so boundary
   tables below are checked rather than re-derived. *)
type size_tier = { tier_max_exclusive : int; tier_name : string }

let size_tier_of tiers size =
  let rec go = function
    | [] -> None
    | tier :: _ when size < tier.tier_max_exclusive -> Some tier
    | _ :: rest -> go rest
  in
  if size < 0 then None else go tiers

(* ================================================================= *)
(* 1. bin/main root wiring: execution semantics                      *)
(* ================================================================= *)

(* Codex_engine_acceptance supplies the plan (root need per
   subcommand, lifecycle step order, main_root_plan record,
   reload, shutdown, checklist). This section deepens it into
   the execution semantics the integrator's main.ml must
   realise, transcribed from cli/src/main.rs control flow:
   parse first and exit before any root exists on a parse
   error; the bootstrap root exists only across cloud-config
   resolution and is discarded even when resolution fails; the
   main root is derived once from settled config; capability
   probing is per host generation and never blocks startup (an
   unprobed engine runs parent-enforced / fail-closed); caller
   injection is complete or startup fails (a missing caller
   class would silently fall back to a direct transport);
   reload swaps senders atomically while in-flight work keeps
   the old derivation; shutdown stops admission before drain,
   a first signal drains, a second forces, and the exit code
   is the subcommand's unless a forced signal overrides it. *)

type main_phase =
  | Phase_initial
  | Phase_parsed
  | Phase_bootstrap_live
  | Phase_cloud_resolved
  | Phase_bootstrap_discarded
  | Phase_config_loaded
  | Phase_root_derived
  | Phase_capabilities_probed
  | Phase_callers_injected
  | Phase_running
  | Phase_admission_stopped
  | Phase_drained
  | Phase_host_closed
  | Phase_identity_wiped
  | Phase_exited

let main_phase_to_string = function
  | Phase_initial -> "initial"
  | Phase_parsed -> "parsed"
  | Phase_bootstrap_live -> "bootstrap-live"
  | Phase_cloud_resolved -> "cloud-resolved"
  | Phase_bootstrap_discarded -> "bootstrap-discarded"
  | Phase_config_loaded -> "config-loaded"
  | Phase_root_derived -> "root-derived"
  | Phase_capabilities_probed -> "capabilities-probed"
  | Phase_callers_injected -> "callers-injected"
  | Phase_running -> "running"
  | Phase_admission_stopped -> "admission-stopped"
  | Phase_drained -> "drained"
  | Phase_host_closed -> "host-closed"
  | Phase_identity_wiped -> "identity-wiped"
  | Phase_exited -> "exited"

(* Legal (phase, step) transitions. Root_none subcommands take
   the short path parse -> run -> exit and must never observe
   a bootstrap or main root; Root_bootstrap_only discards the
   bootstrap root before running and never derives a main
   root; Root_full takes the whole chain. Re-derivation is a
   self-loop on running (reload during a session). *)
let main_transition need phase step =
  let open E in
  match (need, phase, step) with
  | _, Phase_initial, Step_parse_args -> Some Phase_parsed
  | Root_none, Phase_parsed, Step_run_subcommand ->
      Some Phase_running
  | Root_none, Phase_running, Step_exit -> Some Phase_exited
  | ( (Root_bootstrap_only | Root_full _),
      Phase_parsed,
      Step_bootstrap_root ) ->
      Some Phase_bootstrap_live
  | _, Phase_bootstrap_live, Step_resolve_cloud_config ->
      Some Phase_cloud_resolved
  | _, Phase_cloud_resolved, Step_discard_bootstrap_root ->
      Some Phase_bootstrap_discarded
  | Root_bootstrap_only, Phase_bootstrap_discarded,
    Step_run_subcommand ->
      Some Phase_running
  | Root_bootstrap_only, Phase_running, Step_exit ->
      Some Phase_exited
  | Root_full _, Phase_bootstrap_discarded, Step_load_config ->
      Some Phase_config_loaded
  | Root_full _, Phase_config_loaded, Step_derive_main_root ->
      Some Phase_root_derived
  | Root_full _, Phase_root_derived,
    Step_probe_engine_capabilities ->
      Some Phase_capabilities_probed
  | Root_full _, Phase_capabilities_probed, Step_inject_callers
    ->
      Some Phase_callers_injected
  | Root_full _, Phase_callers_injected, Step_run_subcommand ->
      Some Phase_running
  | Root_full _, Phase_running, Step_rederive_on_reload ->
      Some Phase_running
  | Root_full _, Phase_running, Step_stop_admission ->
      Some Phase_admission_stopped
  | Root_full _, Phase_admission_stopped, Step_drain_in_flight
    ->
      Some Phase_drained
  | Root_full _, Phase_drained, Step_close_host ->
      Some Phase_host_closed
  | Root_full _, Phase_host_closed, Step_wipe_identity ->
      Some Phase_identity_wiped
  | Root_full _, Phase_identity_wiped, Step_exit ->
      Some Phase_exited
  | _ -> None

(* Validate a whole step trace against the need: the trace the
   integrator actually executed, diffed mechanically. Returns
   the first illegal (index, phase, step) or the final phase. *)
let main_validate_trace need steps =
  let rec go index phase = function
    | [] -> Ok phase
    | step :: rest -> (
        match main_transition need phase step with
        | Some phase' -> go (index + 1) phase' rest
        | None -> Error (index, phase, step))
  in
  go 0 Phase_initial steps

let main_trace_complete need steps =
  match main_validate_trace need steps with
  | Ok Phase_exited -> true
  | _ -> false

(* The canonical plan of Codex_engine_acceptance must itself be a
   legal complete trace for every subcommand; this is the
   precomputed-vs-computed check for section 1 (see section 3
   for the table form). *)
let main_plan_is_legal subcommand =
  main_trace_complete (E.root_need subcommand)
    (E.main_lifecycle_plan subcommand)

(* Caller injection completeness: the injected set must cover
   exactly the classes the subcommand's root need names, no
   missing class (silent direct-transport fallback) and no
   extra class (a sender bound with the wrong redirect budget
   for a caller that should not exist). *)
type injection_check =
  | Injection_complete
  | Injection_missing of L.caller_class list
  | Injection_extra of L.caller_class list
  | Injection_missing_and_extra of
      L.caller_class list * L.caller_class list

let main_check_injection subcommand injected =
  match E.root_need subcommand with
  | E.Root_none | E.Root_bootstrap_only ->
      if injected = [] then Injection_complete
      else Injection_extra injected
  | E.Root_full required ->
      let missing =
        List.filter (fun c -> not (List.mem c injected)) required
      in
      let extra =
        List.filter (fun c -> not (List.mem c required)) injected
      in
      (match (missing, extra) with
       | [], [] -> Injection_complete
       | _ :: _, [] -> Injection_missing missing
       | [], _ :: _ -> Injection_extra extra
       | _ -> Injection_missing_and_extra (missing, extra))

(* Signal escalation: first SIGINT/SIGTERM starts the drain,
   a second signal of either kind forces exit; signals after
   exit are ignored. The drain deadline never cancels
   post-head streams, so a forced exit is the only path that
   abandons in-flight work, and it reports 128 + signal. *)
type signal_state =
  | Signal_none
  | Signal_draining of int (* first signal *)
  | Signal_forced of int (* second signal *)
  | Signal_exited

type signal_action =
  | Action_continue
  | Action_begin_drain of int
  | Action_force_exit of int
  | Action_ignore

let main_on_signal state signal =
  match state with
  | Signal_none -> (Signal_draining signal, Action_begin_drain signal)
  | Signal_draining _ ->
      (Signal_forced signal, Action_force_exit signal)
  | Signal_forced _ | Signal_exited -> (state, Action_ignore)

let main_signal_shutdown = function
  | Signal_none | Signal_draining _ | Signal_exited ->
      E.Shutdown_clean
  | Signal_forced signal -> E.Shutdown_forced_signal signal

(* Exit-code precision: a subcommand error code of 0 is a bug
   and maps to 1; codes above 255 are truncated by the OS, so
   they are clamped into 1..255 here rather than wrapping to
   a success-looking 0; a forced signal always wins; a drain
   deadline with a successful subcommand still exits 0
   (shutdown slowness is not a command failure). *)
let main_exit_code_precise ~subcommand_result ~shutdown =
  match shutdown with
  | E.Shutdown_forced_signal signal ->
      if signal <= 0 then 1 else 128 + min signal 64
  | E.Shutdown_clean | E.Shutdown_drain_deadline -> (
      match subcommand_result with
      | Ok () -> 0
      | Error code -> clamp_int ~lo:1 ~hi:255 code)

(* Reload admission gate: while a re-derivation is being
   installed, new sends queue behind the swap instead of
   observing a half-installed sender record; in-flight sends
   are untouched. Equal derivation is a no-op that must not
   close the gate at all (pool/PSK warmth). *)
type reload_gate = {
  mutable gate_swapping : bool;
  mutable gate_generation : int;
  gate_mutex : Mutex.t;
}

let reload_gate_create generation =
  { gate_swapping = false; gate_generation = generation;
    gate_mutex = Mutex.create () }

let reload_gate_admit gate =
  Mutex.lock gate.gate_mutex;
  let admitted = not gate.gate_swapping in
  let generation = gate.gate_generation in
  Mutex.unlock gate.gate_mutex;
  if admitted then Some generation else None

let reload_gate_swap gate new_generation =
  Mutex.lock gate.gate_mutex;
  gate.gate_swapping <- true;
  gate.gate_generation <- new_generation;
  gate.gate_swapping <- false;
  Mutex.unlock gate.gate_mutex

(* Execute the lifecycle over injected step effects. Each step
   runs at most once (rederive may repeat), a failing step
   still runs the teardown suffix appropriate to the phase
   reached (bootstrap discard after a cloud-config failure,
   admission stop + drain + close + wipe after a run failure),
   and the trace of executed steps is returned for mechanical
   diffing against [main_validate_trace]. *)
type main_effects = {
  eff_parse : unit -> (unit, string) result;
  eff_bootstrap : unit -> (unit, string) result;
  eff_cloud_config : unit -> (unit, string) result;
  eff_discard_bootstrap : unit -> unit;
  eff_load_config : unit -> (unit, string) result;
  eff_derive_root : unit -> (unit, string) result;
  eff_probe : unit -> unit; (* never blocks startup *)
  eff_inject : unit -> (unit, string) result;
  eff_run : unit -> (unit, string) result;
  eff_stop_admission : unit -> unit;
  eff_drain : unit -> unit;
  eff_close_host : unit -> unit;
  eff_wipe_identity : unit -> unit;
}

type main_outcome = {
  outcome_trace : E.main_lifecycle_step list;
  outcome_result : (unit, string) result;
  outcome_final_phase : main_phase;
}

let main_execute subcommand effects =
  let need = E.root_need subcommand in
  let trace = ref [] in
  let phase = ref Phase_initial in
  let record step =
    trace := step :: !trace;
    (match main_transition need !phase step with
     | Some phase' -> phase := phase'
     | None -> ())
  in
  let finish result =
    { outcome_trace = List.rev !trace; outcome_result = result;
      outcome_final_phase = !phase }
  in
  let teardown_full () =
    record E.Step_stop_admission;
    effects.eff_stop_admission ();
    record E.Step_drain_in_flight;
    effects.eff_drain ();
    record E.Step_close_host;
    effects.eff_close_host ();
    record E.Step_wipe_identity;
    effects.eff_wipe_identity ()
  in
  record E.Step_parse_args;
  match effects.eff_parse () with
  | Error _ as error ->
      (* Parse failure: no root was ever constructed. *)
      record E.Step_exit;
      finish error
  | Ok () -> (
      match need with
      | E.Root_none ->
          record E.Step_run_subcommand;
          let result = effects.eff_run () in
          record E.Step_exit;
          finish result
      | E.Root_bootstrap_only | E.Root_full _ -> (
          record E.Step_bootstrap_root;
          match effects.eff_bootstrap () with
          | Error _ as error ->
              record E.Step_exit;
              finish error
          | Ok () ->
              record E.Step_resolve_cloud_config;
              let cloud = effects.eff_cloud_config () in
              (* Discard happens on success and failure alike. *)
              record E.Step_discard_bootstrap_root;
              effects.eff_discard_bootstrap ();
              (match (need, cloud) with
               | _, (Error _ as error) ->
                   record E.Step_exit;
                   finish error
               | E.Root_bootstrap_only, Ok () ->
                   record E.Step_run_subcommand;
                   let result = effects.eff_run () in
                   record E.Step_exit;
                   finish result
               | E.Root_none, Ok () ->
                   record E.Step_exit;
                   finish (Ok ())
               | E.Root_full _, Ok () -> (
                   record E.Step_load_config;
                   match effects.eff_load_config () with
                   | Error _ as error ->
                       record E.Step_exit;
                       finish error
                   | Ok () -> (
                       record E.Step_derive_main_root;
                       match effects.eff_derive_root () with
                       | Error _ as error ->
                           record E.Step_exit;
                           finish error
                       | Ok () -> (
                           record
                             E.Step_probe_engine_capabilities;
                           effects.eff_probe ();
                           record E.Step_inject_callers;
                           match effects.eff_inject () with
                           | Error _ as error ->
                               teardown_full ();
                               record E.Step_exit;
                               finish error
                           | Ok () ->
                               record E.Step_run_subcommand;
                               let result = effects.eff_run () in
                               teardown_full ();
                               record E.Step_exit;
                               finish result))))))

(* Bootstrap/main generation separation: the bootstrap root's
   generation must never be observable by main-root callers,
   and a reload that lands on the bootstrap generation is a
   wiring bug, not a reuse. *)
let main_generations_separated ~bootstrap_generation
    ~main_generation ~reload_generation =
  bootstrap_generation <> main_generation
  && reload_generation >= main_generation

(* ================================================================= *)
(* 2. Live interpreter proper                                        *)
(* ================================================================= *)

(* A typed instruction program over injected primitives. The
   flat effect list of Codex_engine_acceptance section 7 covers
   straight-line acquire/run sequences; the live stacks
   (WebRTC helper session, platform proxy resolution,
   registration) also need branching on a primitive's outcome,
   bounded retry with backoff, a budget observed between
   instructions, and cleanup that runs exactly once, LIFO, on
   every exit -- the RAII guarantees upstream gets from Drop.
   Cancellation is checked between instructions, never inside
   one: a half-completed OS call is not interruptible. *)

type live_instruction =
  | Instr_run of {
      instr_name : string;
      instr_run : unit -> (unit, string) result;
      instr_cleanup : (unit -> unit) option;
      instr_budget_ms : int option;
    }
  | Instr_branch of {
      instr_name : string;
      instr_test : unit -> bool;
      instr_then : live_instruction list;
      instr_else : live_instruction list;
    }
  | Instr_retry of {
      instr_name : string;
      instr_attempts : int; (* total attempts, >= 1 *)
      instr_base_backoff_ms : int;
      instr_cap_backoff_ms : int;
      instr_retryable : string -> bool;
      instr_body : live_instruction list;
    }
  | Instr_sleep of { instr_name : string; instr_ms : int }
  | Instr_checkpoint of string
      (* named cancellation / budget observation point *)

let live_run name run =
  Instr_run
    { instr_name = name; instr_run = run; instr_cleanup = None;
      instr_budget_ms = None }

let live_acquire name run cleanup =
  Instr_run
    { instr_name = name; instr_run = run;
      instr_cleanup = Some cleanup; instr_budget_ms = None }

let live_timed name budget_ms run =
  Instr_run
    { instr_name = name; instr_run = run; instr_cleanup = None;
      instr_budget_ms = Some budget_ms }

let live_instruction_name = function
  | Instr_run { instr_name; _ } -> instr_name
  | Instr_branch { instr_name; _ } -> instr_name
  | Instr_retry { instr_name; _ } -> instr_name
  | Instr_sleep { instr_name; _ } -> instr_name
  | Instr_checkpoint name -> name

type live_trace_event =
  | Trace_started of string
  | Trace_completed of string
  | Trace_failed of string * string
  | Trace_retrying of string * int * int (* name, attempt, sleep ms *)
  | Trace_branch of string * bool
  | Trace_slept of string * int
  | Trace_cleanup of string
  | Trace_cancelled_at of string
  | Trace_budget_exceeded of string * int

let live_trace_event_to_string = function
  | Trace_started name -> "start " ^ name
  | Trace_completed name -> "done " ^ name
  | Trace_failed (name, error) -> "fail " ^ name ^ ": " ^ error
  | Trace_retrying (name, attempt, sleep) ->
      Printf.sprintf "retry %s attempt %d after %dms" name attempt
        sleep
  | Trace_branch (name, taken) ->
      Printf.sprintf "branch %s %s" name
        (if taken then "then" else "else")
  | Trace_slept (name, ms) -> Printf.sprintf "sleep %s %dms" name ms
  | Trace_cleanup name -> "cleanup " ^ name
  | Trace_cancelled_at name -> "cancelled at " ^ name
  | Trace_budget_exceeded (name, budget) ->
      Printf.sprintf "budget %s exceeded %dms" name budget

type live_outcome =
  | Live_completed of live_trace_event list
  | Live_failed of {
      failed_instruction : string;
      failed_error : string;
      failed_trace : live_trace_event list;
    }
  | Live_cancelled of {
      cancelled_at : string;
      cancelled_trace : live_trace_event list;
    }

type live_environment = {
  env_now_ms : unit -> int;
  env_cancelled : unit -> bool;
  env_sleep_ms : int -> unit;
  (* Overall program budget, observed between instructions;
     [None] is unbounded (the per-instruction budgets and the
     exchange budgets inside primitives still apply). *)
  env_budget_ms : int option;
}

(* Interpreter state: cleanup stack with names (for the trace),
   trace accumulator, program start reading. Cleanup entries
   are popped as they run, so a cleanup can never run twice
   even if a later cleanup raises. *)
type live_state = {
  mutable state_cleanups : (string * (unit -> unit)) list;
  mutable state_trace : live_trace_event list;
  state_started_ms : int;
  state_env : live_environment;
}

let live_emit state event = state.state_trace <- event :: state.state_trace

let live_run_cleanups state =
  let rec go () =
    match state.state_cleanups with
    | [] -> ()
    | (name, cleanup) :: rest ->
        state.state_cleanups <- rest;
        live_emit state (Trace_cleanup name);
        (try cleanup () with _ -> ());
        go ()
  in
  go ()

type live_step_result =
  | Step_ok
  | Step_failed of string * string
  | Step_cancelled of string

let rec live_execute_list state instructions =
  match instructions with
  | [] -> Step_ok
  | instruction :: rest -> (
      match live_execute_one state instruction with
      | Step_ok -> live_execute_list state rest
      | (Step_failed _ | Step_cancelled _) as outcome -> outcome)

and live_execute_one state instruction =
  let env = state.state_env in
  let name = live_instruction_name instruction in
  if env.env_cancelled () then begin
    live_emit state (Trace_cancelled_at name);
    Step_cancelled name
  end
  else if
    match env.env_budget_ms with
    | Some budget ->
        sat_sub (env.env_now_ms ()) state.state_started_ms > budget
    | None -> false
  then begin
    let budget =
      match env.env_budget_ms with Some b -> b | None -> 0
    in
    live_emit state (Trace_budget_exceeded (name, budget));
    Step_failed
      ( name,
        Printf.sprintf "%s exceeded program budget %dms" name budget )
  end
  else
    match instruction with
    | Instr_checkpoint _ ->
        live_emit state (Trace_completed name);
        Step_ok
    | Instr_sleep { instr_ms; _ } ->
        let ms = max 0 instr_ms in
        env.env_sleep_ms ms;
        live_emit state (Trace_slept (name, ms));
        Step_ok
    | Instr_branch { instr_test; instr_then; instr_else; _ } ->
        let taken = try instr_test () with _ -> false in
        live_emit state (Trace_branch (name, taken));
        live_execute_list state
          (if taken then instr_then else instr_else)
    | Instr_retry
        { instr_attempts; instr_base_backoff_ms;
          instr_cap_backoff_ms; instr_retryable; instr_body; _ } ->
        let attempts = max 1 instr_attempts in
        let rec attempt n =
          (* Cleanups acquired by a failed attempt are released
             before the next attempt: retrying over a held lock
             or a half-open helper is how upstream deadlocks
             were avoided by scoping the attempt. *)
          let cleanups_before = state.state_cleanups in
          match live_execute_list state instr_body with
          | Step_ok -> Step_ok
          | Step_cancelled _ as outcome -> outcome
          | Step_failed (_, error) ->
              let acquired =
                let rec take acc = function
                  | [] -> acc
                  | ((_, _) as entry) :: rest ->
                      if rest == cleanups_before || rest = cleanups_before
                      then entry :: acc
                      else take (entry :: acc) rest
                in
                take [] state.state_cleanups
              in
              state.state_cleanups <- acquired;
              live_run_cleanups state;
              state.state_cleanups <- cleanups_before;
              if n >= attempts || not (instr_retryable error) then
                Step_failed (name, error)
              else begin
                let sleep =
                  backoff_ms ~base_ms:instr_base_backoff_ms
                    ~cap_ms:instr_cap_backoff_ms (n - 1)
                in
                live_emit state (Trace_retrying (name, n + 1, sleep));
                env.env_sleep_ms sleep;
                attempt (n + 1)
              end
        in
        attempt 1
    | Instr_run { instr_run; instr_cleanup; instr_budget_ms; _ } ->
        live_emit state (Trace_started name);
        let started = env.env_now_ms () in
        let result =
          try instr_run ()
          with exn -> Error (Printexc.to_string exn)
        in
        (match result with
         | Error error ->
             live_emit state (Trace_failed (name, error));
             Step_failed (name, error)
         | Ok () -> (
             match instr_budget_ms with
             | Some budget
               when sat_sub (env.env_now_ms ()) started > budget ->
                 (match instr_cleanup with
                  | Some cleanup ->
                      state.state_cleanups <-
                        (name, cleanup) :: state.state_cleanups
                  | None -> ());
                 live_emit state (Trace_budget_exceeded (name, budget));
                 Step_failed
                   ( name,
                     Printf.sprintf "%s exceeded %dms budget" name
                       budget )
             | _ ->
                 (match instr_cleanup with
                  | Some cleanup ->
                      state.state_cleanups <-
                        (name, cleanup) :: state.state_cleanups
                  | None -> ());
                 live_emit state (Trace_completed name);
                 Step_ok))

(* Run a whole program: cleanup LIFO exactly once on every
   exit, trace in execution order. *)
let live_interpret env program =
  let state =
    { state_cleanups = []; state_trace = [];
      state_started_ms = env.env_now_ms (); state_env = env }
  in
  let outcome = live_execute_list state program in
  live_run_cleanups state;
  let trace = List.rev state.state_trace in
  match outcome with
  | Step_ok -> Live_completed trace
  | Step_failed (name, error) ->
      Live_failed
        { failed_instruction = name; failed_error = error;
          failed_trace = trace }
  | Step_cancelled name ->
      Live_cancelled
        { cancelled_at = name; cancelled_trace = trace }

(* Lower the flat effect list of Codex_engine_acceptance into a
   program, so existing callers keep their semantics through
   the interpreter (cleanup LIFO, budget observed after the
   effect, cancellation between effects). *)
let live_program_of_effects effects =
  List.map
    (fun (effect : E.live_effect) ->
      Instr_run
        { instr_name = effect.E.effect_name;
          instr_run = effect.E.effect_run;
          instr_cleanup = effect.E.effect_cleanup;
          instr_budget_ms = effect.E.effect_timeout_ms })
    effects

(* Media session program: claim lock and spawn helper are
   acquisitions (release/close as cleanup); the exchange steps
   carry the budgets transcribed in Codex_webrtc_signaling;
   controls failure after devices open still closes the
   session through cleanup. Overall startup budget 95s. *)
let media_program primitives =
  let open E in
  [ live_acquire "claim voice lock" primitives.media_claim_lock
      primitives.media_release_lock;
    live_acquire "spawn helper" primitives.media_spawn_helper
      primitives.media_close;
    live_timed "hello" 30_000 primitives.media_hello;
    live_timed "runtime" 30_000 primitives.media_runtime;
    live_timed "claim" 5_000 primitives.media_claim;
    live_timed "transport/offer" 20_000
      primitives.media_transport_offer;
    live_timed "apply answer+bootstrap" 20_000
      primitives.media_apply_answer;
    live_timed "open devices" 5_000 primitives.media_open_devices;
    Instr_checkpoint "startup-controls";
    live_timed "controls" 5_000 primitives.media_controls ]

let media_program_budget_ms = 95_000
let media_answer_budget_ms = 40_000

(* Platform program: dispatch first; off-platform Unavailable
   is a branch to the env fallback, never a failure. *)
let platform_program ~platform ~resolve_macos ~resolve_windows
    ~request_url ~env_fallback ~apply_decision =
  [ Instr_branch
      { instr_name = "system proxy dispatch";
        instr_test =
          (fun () ->
            match
              L.system_proxy_primitive ~platform ~resolve_macos
                ~resolve_windows request_url
            with
            | L.Primitive_unavailable -> false
            | L.Primitive_decision decision ->
                apply_decision decision;
                true);
        instr_then = [ Instr_checkpoint "system proxy decision" ];
        instr_else = [ live_run "env proxy fallback" env_fallback ] } ]

(* Registration program: one bounded attempt through the
   contract executor, retried only on transient wording, with
   the scheduler's backoff table; denied and Changed are not
   retried here (the scheduler pins / clears them). *)
let registration_program ~attempts run_once =
  [ Instr_retry
      { instr_name = "runtime registration";
        instr_attempts = attempts; instr_base_backoff_ms = 1_000;
        instr_cap_backoff_ms = 60_000;
        instr_retryable =
          (fun error ->
            not
              (U.contains_substring error "denied"
               || U.contains_substring error "changed"));
        instr_body = [ live_timed "registration POST" 30_000 run_once ] } ]

(* ================================================================= *)
(* 3. Precomputed-table comparison                                   *)
(* ================================================================= *)

(* Every precomputed table in the provider is a transcription
   risk: a single wrong entry compiles fine and corrupts wire
   bytes silently. The comparison surface therefore recomputes
   each table from its defining rule and reports the first
   difference structurally (index, expected, actual), so a
   reviewer sees which entry drifted instead of a boolean.
   This is transcription checking, not testing: no table is
   validated against a live peer. *)

type table_diff =
  | Table_equal of { table_name : string; table_entries : int }
  | Table_length_mismatch of {
      table_name : string;
      expected_length : int;
      actual_length : int;
    }
  | Table_entry_mismatch of {
      table_name : string;
      entry_index : int;
      expected_entry : string;
      actual_entry : string;
      mismatch_count : int;
    }

let table_diff_is_equal = function Table_equal _ -> true | _ -> false

let table_diff_to_string = function
  | Table_equal { table_name; table_entries } ->
      Printf.sprintf "%s: equal (%d entries)" table_name table_entries
  | Table_length_mismatch
      { table_name; expected_length; actual_length } ->
      Printf.sprintf "%s: length expected %d actual %d" table_name
        expected_length actual_length
  | Table_entry_mismatch
      { table_name; entry_index; expected_entry; actual_entry;
        mismatch_count } ->
      Printf.sprintf
        "%s: %d mismatches, first at %d expected %s actual %s"
        table_name mismatch_count entry_index expected_entry
        actual_entry

let compare_int_table table_name expected actual =
  if Array.length expected <> Array.length actual then
    Table_length_mismatch
      { table_name; expected_length = Array.length expected;
        actual_length = Array.length actual }
  else begin
    let first = ref None in
    let count = ref 0 in
    Array.iteri
      (fun i value ->
        if value <> actual.(i) then begin
          incr count;
          if !first = None then first := Some i
        end)
      expected;
    match !first with
    | None ->
        Table_equal
          { table_name; table_entries = Array.length expected }
    | Some index ->
        Table_entry_mismatch
          { table_name; entry_index = index;
            expected_entry = string_of_int expected.(index);
            actual_entry = string_of_int actual.(index);
            mismatch_count = !count }
  end

let compare_string_list table_name expected actual =
  compare_int_table table_name
    (Array.of_list (List.map Hashtbl.hash expected))
    (Array.of_list (List.map Hashtbl.hash actual))
  |> function
  | Table_equal _ as equal -> equal
  | Table_length_mismatch _ as mismatch -> mismatch
  | Table_entry_mismatch { entry_index; mismatch_count; _ } ->
      Table_entry_mismatch
        { table_name; entry_index;
          expected_entry = List.nth expected entry_index;
          actual_entry = List.nth actual entry_index;
          mismatch_count }

(* CRC-32 table recomputed from the polynomial. *)
let crc32_table_recomputed =
  Array.init 256 (fun n ->
      let c = ref n in
      for _ = 1 to 8 do
        c :=
          if !c land 1 <> 0 then 0xedb88320 lxor (!c lsr 1)
          else !c lsr 1
      done;
      !c)

(* LL/ML code tables: bases must be strictly increasing, each
   code's range [base, base + 2^extra) must end exactly where
   the next code begins (no gap, no overlap), and the last
   code must cover the format maximum. *)
let code_table_ranges_close bases extra =
  let n = Array.length bases in
  let ok = ref (n = Array.length extra && n > 0) in
  for i = 0 to n - 2 do
    if bases.(i) + (1 lsl extra.(i)) <> bases.(i + 1) then
      ok := false
  done;
  !ok

let ll_table_check =
  if code_table_ranges_close C.ll_bases C.ll_extra then
    Table_equal
      { table_name = "zstd LL codes";
        table_entries = Array.length C.ll_bases }
  else
    Table_entry_mismatch
      { table_name = "zstd LL codes"; entry_index = 0;
        expected_entry = "contiguous ranges";
        actual_entry = "gap or overlap"; mismatch_count = 1 }

let ml_table_check =
  if code_table_ranges_close C.ml_bases C.ml_extra then
    Table_equal
      { table_name = "zstd ML codes";
        table_entries = Array.length C.ml_bases }
  else
    Table_entry_mismatch
      { table_name = "zstd ML codes"; entry_index = 0;
        expected_entry = "contiguous ranges";
        actual_entry = "gap or overlap"; mismatch_count = 1 }

(* Code/value round trip at every range boundary: the first
   and last value of each code must decode back to that code. *)
let code_table_boundary_check name bases extra code_of =
  let bad = ref [] in
  Array.iteri
    (fun code base ->
      let last = base + (1 lsl extra.(code)) - 1 in
      let first_code, _, _ = code_of base in
      let last_code, _, _ = code_of last in
      if first_code <> code || last_code <> code then
        bad := code :: !bad)
    bases;
  match !bad with
  | [] ->
      Table_equal
        { table_name = name; table_entries = Array.length bases }
  | codes ->
      Table_entry_mismatch
        { table_name = name;
          entry_index = List.hd (List.rev codes);
          expected_entry = "boundary round trip";
          actual_entry = "wrong code";
          mismatch_count = List.length codes }

(* Predefined FSE distributions: counts valid for their
   accuracy log (absolute sum is the table size, no count
   below -1) and a decode table builds. *)
let predefined_fse_check name accuracy_log counts =
  if
    F.fse_counts_valid accuracy_log counts
    && F.fse_build_table accuracy_log counts <> None
  then
    Table_equal
      { table_name = name; table_entries = Array.length counts }
  else
    Table_entry_mismatch
      { table_name = name; entry_index = 0;
        expected_entry =
          Printf.sprintf "counts sum to %d" (1 lsl accuracy_log);
        actual_entry = "invalid distribution"; mismatch_count = 1 }

(* HPACK Huffman table: 257 entries, Kraft sum exactly 1 (a
   complete prefix code), every code fits its length. *)
let hpack_huffman_check =
  let table = R.hpack_huffman_table in
  let kraft =
    Array.fold_left
      (fun acc (_, length) -> acc +. (2.0 ** float_of_int (-length)))
      0.0 table
  in
  let fits =
    Array.for_all
      (fun (code, length) -> code >= 0 && code < 1 lsl length)
      table
  in
  if Array.length table = 257 && fits && abs_float (kraft -. 1.0) < 1e-9
  then
    Table_equal { table_name = "HPACK Huffman"; table_entries = 257 }
  else
    Table_entry_mismatch
      { table_name = "HPACK Huffman"; entry_index = 0;
        expected_entry = "257 entries, Kraft sum 1";
        actual_entry =
          Printf.sprintf "%d entries, Kraft %.6f"
            (Array.length table) kraft;
        mismatch_count = 1 }

(* Caller redirect budgets and engine feature names, as
   tables, against the transcribed upstream values. *)
let caller_budget_table =
  [ (L.Caller_responses_streaming, Some 10);
    (L.Caller_backend, Some 10);
    (L.Caller_backend_private_body, Some 0);
    (L.Caller_oauth, Some 10); (L.Caller_sentry, Some 10);
    (L.Caller_models, Some 10); (L.Caller_registration, Some 0);
    (L.Caller_websocket, None) ]

let caller_budget_check =
  let bad =
    List.filter
      (fun (caller, budget) -> L.caller_redirect_budget caller <> budget)
      caller_budget_table
  in
  match bad with
  | [] ->
      Table_equal
        { table_name = "caller redirect budgets"; table_entries = 8 }
  | (caller, _) :: _ ->
      Table_entry_mismatch
        { table_name = "caller redirect budgets"; entry_index = 0;
          expected_entry = L.caller_class_to_string caller;
          actual_entry = "different budget";
          mismatch_count = List.length bad }

let engine_feature_names_check =
  compare_string_list "engine feature names"
    [ "timeout_ms"; "ws_proxy_head"; "client_identity"; "h2_alpn" ]
    (List.map E.engine_feature_to_string E.all_engine_features)

(* The whole precomputed surface, in one report. *)
let precomputed_report () =
  [ compare_int_table "CRC-32" crc32_table_recomputed C.crc32_table;
    ll_table_check; ml_table_check;
    code_table_boundary_check "zstd LL boundaries" C.ll_bases
      C.ll_extra C.ll_code;
    code_table_boundary_check "zstd ML boundaries" C.ml_bases
      C.ml_extra C.ml_code;
    predefined_fse_check "FSE LL predefined"
      F.ll_predefined_accuracy_log F.ll_predefined_counts;
    predefined_fse_check "FSE ML predefined"
      F.ml_predefined_accuracy_log F.ml_predefined_counts;
    predefined_fse_check "FSE OF predefined"
      F.of_predefined_accuracy_log F.of_predefined_counts;
    hpack_huffman_check; caller_budget_check;
    engine_feature_names_check ]

let precomputed_all_equal () =
  List.for_all table_diff_is_equal (precomputed_report ())

(* ================================================================= *)
(* 4. Crate goldens semantics                                        *)
(* ================================================================= *)

(* Provider crates at 52baeae carry their goldens as unit /
   integration tests (insta snapshots live in cli/tui, not in
   the provider crates). The registry below is the provider
   golden surface: crate, files containing tests, snapshot
   count, and which golden kind dominates. Counts are the
   upstream tree at the baseline; the point of the registry is
   that a provider change can name exactly which crate goldens
   it must re-derive, instead of "run everything". *)

type golden_kind =
  | Golden_unit_assertions
  | Golden_integration
  | Golden_snapshot
  | Golden_wire_bytes

type crate_goldens = {
  crate_name : string;
  crate_test_files : int;
  crate_snapshots : int;
  crate_kind : golden_kind;
  crate_provider_module : string;
}

let provider_crate_goldens =
  [ { crate_name = "login"; crate_test_files = 37;
      crate_snapshots = 0; crate_kind = Golden_integration;
      crate_provider_module = "codex_auth/codex_login_flow" };
    { crate_name = "model-provider"; crate_test_files = 26;
      crate_snapshots = 0; crate_kind = Golden_integration;
      crate_provider_module = "codex_provider_runtime" };
    { crate_name = "model-provider-info"; crate_test_files = 2;
      crate_snapshots = 0; crate_kind = Golden_unit_assertions;
      crate_provider_module = "codex_provider_info" };
    { crate_name = "models-manager"; crate_test_files = 6;
      crate_snapshots = 0; crate_kind = Golden_unit_assertions;
      crate_provider_module = "codex_models_refresh" };
    { crate_name = "codex-api"; crate_test_files = 32;
      crate_snapshots = 0; crate_kind = Golden_wire_bytes;
      crate_provider_module = "codex_responses/codex_sse" };
    { crate_name = "codex-client"; crate_test_files = 0;
      crate_snapshots = 0; crate_kind = Golden_unit_assertions;
      crate_provider_module = "codex_retry" };
    { crate_name = "http-client"; crate_test_files = 27;
      crate_snapshots = 0; crate_kind = Golden_wire_bytes;
      crate_provider_module = "codex_http_client" };
    { crate_name = "aws-auth"; crate_test_files = 2;
      crate_snapshots = 0; crate_kind = Golden_unit_assertions;
      crate_provider_module = "codex_aws_chain" };
    { crate_name = "keyring-store"; crate_test_files = 2;
      crate_snapshots = 0; crate_kind = Golden_unit_assertions;
      crate_provider_module = "codex_keyring" };
    { crate_name = "websocket-client"; crate_test_files = 4;
      crate_snapshots = 0; crate_kind = Golden_wire_bytes;
      crate_provider_module = "codex_responses_websocket" };
    { crate_name = "websocket-auth"; crate_test_files = 1;
      crate_snapshots = 0; crate_kind = Golden_unit_assertions;
      crate_provider_module = "codex_responses_websocket" };
    { crate_name = "backend-client"; crate_test_files = 12;
      crate_snapshots = 0; crate_kind = Golden_integration;
      crate_provider_module = "codex_backend" };
    { crate_name = "chatgpt"; crate_test_files = 2;
      crate_snapshots = 0; crate_kind = Golden_unit_assertions;
      crate_provider_module = "codex_connectors" };
    { crate_name = "ollama"; crate_test_files = 5;
      crate_snapshots = 0; crate_kind = Golden_unit_assertions;
      crate_provider_module = "codex_backend" };
    { crate_name = "lmstudio"; crate_test_files = 1;
      crate_snapshots = 0; crate_kind = Golden_unit_assertions;
      crate_provider_module = "codex_backend" };
    { crate_name = "secrets"; crate_test_files = 4;
      crate_snapshots = 0; crate_kind = Golden_unit_assertions;
      crate_provider_module = "codex_secrets_local" };
    { crate_name = "workload-identity"; crate_test_files = 5;
      crate_snapshots = 0; crate_kind = Golden_wire_bytes;
      crate_provider_module = "codex_workload_identity" };
    { crate_name = "agent-identity"; crate_test_files = 1;
      crate_snapshots = 0; crate_kind = Golden_wire_bytes;
      crate_provider_module = "codex_agent_identity" };
    { crate_name = "responses-api-proxy"; crate_test_files = 4;
      crate_snapshots = 0; crate_kind = Golden_integration;
      crate_provider_module = "codex_responses_proxy" } ]

let crate_goldens_total_test_files =
  List.fold_left (fun acc c -> acc + c.crate_test_files) 0
    provider_crate_goldens

let crate_goldens_lookup name =
  List.find_opt (fun c -> c.crate_name = name) provider_crate_goldens

(* Insta snapshot parsing (the cli/tui goldens that name
   provider behaviour: login storage, device login, doctor
   websocket probe). Format: YAML front matter between ---
   lines (source, expression, ...), then the body verbatim.
   The body is the golden; front matter is provenance and is
   never compared. *)
type snapshot = {
  snapshot_source : string option;
  snapshot_expression : string option;
  snapshot_body : string;
}

let parse_snapshot text =
  let lines = String.split_on_char '\n' text in
  match lines with
  | "---" :: rest -> (
      let rec front acc = function
        | "---" :: body -> Some (List.rev acc, body)
        | line :: rest -> front (line :: acc) rest
        | [] -> None
      in
      match front [] rest with
      | None -> { snapshot_source = None;
                  snapshot_expression = None; snapshot_body = text }
      | Some (meta, body) ->
          let field name =
            List.find_map
              (fun line ->
                let prefix = name ^ ": " in
                if U.starts_with ~prefix line then
                  Some
                    (String.sub line (String.length prefix)
                       (String.length line - String.length prefix))
                else None)
              meta
          in
          { snapshot_source = field "source";
            snapshot_expression = field "expression";
            snapshot_body = String.concat "\n" body })
  | _ ->
      { snapshot_source = None; snapshot_expression = None;
        snapshot_body = text }

(* Golden normalisation, in upstream order: line endings,
   trailing whitespace, home/temp path redaction, timestamp
   and uuid redaction, float spelling. Normalisation is for
   comparison only; the stored golden is never rewritten by
   comparing. Secrets are redacted by shape (Bearer tokens,
   sk- keys) so a golden can never pin a credential. *)
let golden_normalize_line line =
  let line =
    if U.ends_with ~suffix:"\r" line then
      String.sub line 0 (String.length line - 1)
    else line
  in
  let rec trim_end s =
    let n = String.length s in
    if n > 0 && (s.[n - 1] = ' ' || s.[n - 1] = '\t') then
      trim_end (String.sub s 0 (n - 1))
    else s
  in
  trim_end line

let find_substring haystack needle =
  let n = String.length haystack and m = String.length needle in
  if m = 0 then Some 0
  else begin
    let rec go i =
      if i + m > n then None
      else if String.sub haystack i m = needle then Some i
      else go (i + 1)
    in
    go 0
  end

let golden_redact_secrets text =
  let redact_prefix prefix replacement text =
    let rec go acc rest =
      match find_substring rest prefix with
      | None -> acc ^ rest
      | Some index ->
          let after =
            String.sub rest (index + String.length prefix)
              (String.length rest - index - String.length prefix)
          in
          let token_len =
            let rec scan i =
              if i >= String.length after then i
              else
                let ch = after.[i] in
                if
                  (ch >= 'a' && ch <= 'z')
                  || (ch >= 'A' && ch <= 'Z')
                  || (ch >= '0' && ch <= '9')
                  || ch = '-' || ch = '_' || ch = '.' || ch = '+'
                  || ch = '/' || ch = '='
                then scan (i + 1)
                else i
            in
            scan 0
          in
          let tail =
            String.sub after token_len
              (String.length after - token_len)
          in
          go
            (acc
             ^ String.sub rest 0 index
             ^ prefix ^ replacement)
            tail
    in
    go "" text
  in
  text
  |> redact_prefix "Bearer " "<redacted>"
  |> redact_prefix "sk-" "<redacted>"

let golden_normalize ~home_dir text =
  let text = golden_redact_secrets text in
  let text =
    if home_dir = "" then text
    else
      let rec replace acc rest =
        match find_substring rest home_dir with
        | None -> acc ^ rest
        | Some index ->
            replace
              (acc ^ String.sub rest 0 index ^ "<home>")
              (String.sub rest (index + String.length home_dir)
                 (String.length rest - index
                  - String.length home_dir))
      in
      replace "" text
  in
  text |> String.split_on_char '\n'
  |> List.map golden_normalize_line
  |> String.concat "\n"

type golden_comparison =
  | Golden_equal
  | Golden_differs of {
      first_diff_line : int; (* 1-based *)
      expected_line : string option;
      actual_line : string option;
      diff_line_count : int;
    }

let golden_compare ~home_dir expected actual =
  let expected_lines =
    String.split_on_char '\n' (golden_normalize ~home_dir expected)
  in
  let actual_lines =
    String.split_on_char '\n' (golden_normalize ~home_dir actual)
  in
  let rec go line_no diffs first = function
    | [], [] -> (diffs, first)
    | e :: es, a :: as_ ->
        if e = a then go (line_no + 1) diffs first (es, as_)
        else
          go (line_no + 1) (diffs + 1)
            (match first with
             | Some _ -> first
             | None -> Some (line_no, Some e, Some a))
            (es, as_)
    | e :: es, [] ->
        go (line_no + 1) (diffs + 1)
          (match first with
           | Some _ -> first
           | None -> Some (line_no, Some e, None))
          (es, [])
    | [], a :: as_ ->
        go (line_no + 1) (diffs + 1)
          (match first with
           | Some _ -> first
           | None -> Some (line_no, None, Some a))
          ([], as_)
  in
  match go 1 0 None (expected_lines, actual_lines) with
  | 0, _ -> Golden_equal
  | count, Some (line_no, expected_line, actual_line) ->
      Golden_differs
        { first_diff_line = line_no; expected_line; actual_line;
          diff_line_count = count }
  | count, None ->
      Golden_differs
        { first_diff_line = 1; expected_line = None;
          actual_line = None; diff_line_count = count }

(* Acceptance rule: a differing golden is never auto-accepted
   for provider wire behaviour; acceptance requires naming the
   crate and the upstream change that moved the golden. *)
type golden_acceptance =
  | Accept_no_change
  | Accept_requires_review of string (* crate *)
  | Accept_forbidden_secret_shape

let golden_acceptance_decision ~crate ~home_dir expected actual =
  if golden_redact_secrets actual <> actual then
    Accept_forbidden_secret_shape
  else
    match golden_compare ~home_dir expected actual with
    | Golden_equal -> Accept_no_change
    | Golden_differs _ -> Accept_requires_review crate

(* ================================================================= *)
(* 5. zstd sequence emission + Huffman literals                      *)
(* ================================================================= *)

(* RFC 8878 3.1.1.3.1 (literals section) and 4.2 (Huffman).
   Codex_zstd_fse emits sequences with raw literals;
   Codex_compress emits raw/RLE blocks. This section adds the
   missing literals arm: length-limited Huffman weights by
   package-merge (max table log 11), weight headers in direct
   (nibble) and FSE-compressed form, 1-stream and 4-stream
   Huffman streams, treeless reuse of the previous block's
   weights, and the size-format header packing. The full
   encoder is opt-in ([zstd_compress_full]) for the same
   reason sequence emission is: byte-exactness against a
   reference decoder cannot be established by transcription
   under the no-testing hard instruction, and the live path
   keeps its valid raw/RLE frame. *)

let huffman_max_table_log = 11
let huffman_max_symbol = 255

type huffman_weights = {
  hw_weights : int array; (* per symbol, trimmed to last present *)
  hw_table_log : int;
}

(* Package-merge length-limited code lengths, then
   weight = table_log + 1 - nbBits. A single present symbol
   has no Huffman form worth emitting (RLE literals cover
   it), and an empty alphabet is an error. *)
let huffman_weights_of_frequencies frequencies =
  let present =
    Array.fold_left (fun acc f -> if f > 0 then acc + 1 else acc) 0
      frequencies
  in
  if present < 2 then None
  else begin
    let leaves =
      Array.to_list frequencies
      |> List.mapi (fun s f -> (s, f))
      |> List.filter (fun (_, f) -> f > 0)
      |> List.sort (fun (_, a) (_, b) -> compare a b)
      |> List.map (fun (s, f) -> (f, [ s ]))
    in
    let rec packages level items =
      if level = 0 then items
      else begin
        let rec pair = function
          | (w1, s1) :: (w2, s2) :: rest ->
              (w1 + w2, s1 @ s2) :: pair rest
          | _ -> []
        in
        let merged =
          List.sort (fun (a, _) (b, _) -> compare a b)
            (leaves @ pair items)
        in
        packages (level - 1) merged
      end
    in
    let final = packages huffman_max_table_log leaves in
    let needed = (2 * present) - 2 in
    let chosen = List.filteri (fun i _ -> i < needed) final in
    let nb_bits = Array.make (Array.length frequencies) 0 in
    List.iter
      (fun (_, symbols) ->
        List.iter (fun s -> nb_bits.(s) <- nb_bits.(s) + 1) symbols)
      chosen;
    let table_log = Array.fold_left max 0 nb_bits in
    if table_log = 0 || table_log > huffman_max_table_log then None
    else begin
      let last_present =
        let rec go i =
          if i < 0 then 0
          else if frequencies.(i) > 0 then i
          else go (i - 1)
        in
        go (Array.length frequencies - 1)
      in
      let weights =
        Array.init (last_present + 1) (fun s ->
            if nb_bits.(s) = 0 then 0
            else table_log + 1 - nb_bits.(s))
      in
      Some { hw_weights = weights; hw_table_log = table_log }
    end
  end

let huffman_weights_of_literals literals =
  let frequencies = Array.make 256 0 in
  String.iter
    (fun ch ->
      let symbol = Char.code ch in
      frequencies.(symbol) <- frequencies.(symbol) + 1)
    literals;
  huffman_weights_of_frequencies frequencies

(* Weight validity: sum of 2^(w-1) over present weights is
   exactly 2^table_log, every weight in 1..table_log. This is
   the invariant the implied-last-weight header arithmetic
   relies on. *)
let huffman_weights_valid weights =
  let total =
    Array.fold_left
      (fun acc w -> if w > 0 then acc + (1 lsl (w - 1)) else acc)
      0 weights.hw_weights
  in
  total = 1 lsl weights.hw_table_log
  && Array.for_all
       (fun w -> w >= 0 && w <= weights.hw_table_log)
       weights.hw_weights

(* Encoded weights are all but the last symbol's; the decoder
   recovers the last from the power-of-two remainder. *)
let huffman_encoded_weights weights =
  let n = Array.length weights.hw_weights in
  if n < 2 then [||] else Array.sub weights.hw_weights 0 (n - 1)

(* Direct weight header: byte >= 128, count = byte - 127
   (at most 128 encoded weights), nibbles high-first. *)
let huffman_direct_weight_header encoded =
  let num = Array.length encoded in
  if num < 1 || num > 128 then None
  else if Array.exists (fun w -> w < 0 || w > 15) encoded then None
  else begin
    let buf = Buffer.create (1 + ((num + 1) / 2)) in
    Buffer.add_char buf (Char.chr (num + 127));
    for i = 0 to (num + 1) / 2 - 1 do
      let hi = encoded.(2 * i) in
      let lo = if 2 * i + 1 < num then encoded.(2 * i + 1) else 0 in
      Buffer.add_char buf (Char.chr ((hi lsl 4) lor lo))
    done;
    Some (Buffer.contents buf)
  end

(* FSE-compressed weight header: byte < 128 is the FSE stream
   size; weights decode from two interleaved FSE states over
   even/odd positions (accuracy log at most 6), each
   subsequence's last symbol emitted from its final state.
   Encoding mirrors that order into one reverse bitstream,
   reusing Codex_zstd_fse table construction and walk
   primitives. *)
let huffman_fse_weight_header encoded =
  let num = Array.length encoded in
  if num < 2 then None
  else begin
    let max_weight = Array.fold_left max 0 encoded in
    let frequencies = Array.make (max_weight + 1) 0 in
    Array.iter (fun w -> frequencies.(w) <- frequencies.(w) + 1) encoded;
    let accuracy_log =
      let rec go log =
        if (1 lsl log) >= num || log >= 6 then log else go (log + 1)
      in
      max F.fse_min_accuracy_log (go F.fse_min_accuracy_log)
    in
    match F.fse_normalize_counts accuracy_log frequencies with
    | None -> None
    | Some counts -> (
        match
          ( F.fse_write_counts accuracy_log counts,
            F.fse_build_table accuracy_log counts )
        with
        | Some header, Some table ->
            let cells_by_symbol =
              let acc = Array.make (Array.length counts) [] in
              Array.iteri
                (fun index entry ->
                  acc.(entry.F.fe_symbol) <-
                    (index, entry) :: acc.(entry.F.fe_symbol))
                table.F.ft_entries;
              acc
            in
            let step follow symbol =
              match
                List.find_opt
                  (fun (_, entry) ->
                    follow >= entry.F.fe_base
                    && follow
                       < entry.F.fe_base + (1 lsl entry.F.fe_nb_bits))
                  cells_by_symbol.(symbol)
              with
              | Some (index, entry) ->
                  Some (index, follow - entry.F.fe_base,
                        entry.F.fe_nb_bits)
              | None -> None
            in
            let even, odd =
              let e = ref [] and o = ref [] in
              Array.iteri
                (fun i s ->
                  if i mod 2 = 0 then e := s :: !e else o := s :: !o)
                encoded;
              (List.rev !e, List.rev !o)
            in
            let encode_subsequence subsequence =
              match List.rev subsequence with
              | [] -> None
              | last :: rest_rev ->
                  let follow = ref 0 in
                  let fields = ref [] in
                  let ok = ref true in
                  let first = ref true in
                  List.iter
                    (fun symbol ->
                      if !ok then
                        match step !follow symbol with
                        | Some (index, bits, nb) ->
                            if not !first then
                              fields := (bits, nb) :: !fields;
                            first := false;
                            follow := index
                        | None -> ok := false)
                    (last :: rest_rev);
                  if !ok then Some (!follow, !fields) else None
            in
            (match
               (encode_subsequence even, encode_subsequence odd)
             with
             | Some (state1, fields1), Some (state2, fields2) ->
                 let rec interleave a b =
                   match (a, b) with
                   | [], rest -> rest
                   | rest, [] -> rest
                   | x :: xs, y :: ys ->
                       x :: y :: interleave xs ys
                 in
                 let decoder_fields =
                   (state1, accuracy_log)
                   :: (state2, accuracy_log)
                   :: interleave fields1 fields2
                 in
                 let rw = F.reverse_writer () in
                 List.iter
                   (fun (value, nb) -> F.reverse_write rw value nb)
                   (List.rev decoder_fields);
                 let stream = header ^ F.reverse_flush rw in
                 if String.length stream >= 128 then None
                 else
                   Some
                     (String.make 1 (Char.chr (String.length stream))
                      ^ stream)
             | _ -> None)
        | _ -> None)
  end

(* Smaller of the two weight headers; direct wins ties (it is
   the form a reader can validate without an FSE table). *)
let huffman_weight_header weights =
  let encoded = huffman_encoded_weights weights in
  match
    ( huffman_direct_weight_header encoded,
      huffman_fse_weight_header encoded )
  with
  | Some direct, Some fse ->
      Some (if String.length fse < String.length direct then fse else direct)
  | Some direct, None -> Some direct
  | None, Some fse -> Some fse
  | None, None -> None

(* Code assignment: increasing weight (longest codes first),
   symbol order within a weight, consecutive slots of the
   2^table_log decode table; a weight-w symbol occupies
   2^(w-1) slots and its code is the slot start >> (w-1). *)
type huffman_code = { hc_code : int; hc_nb_bits : int }

let huffman_codes weights =
  if not (huffman_weights_valid weights) then None
  else begin
    let size = 1 lsl weights.hw_table_log in
    let codes = Array.make (Array.length weights.hw_weights) None in
    let slot = ref 0 in
    for w = 1 to weights.hw_table_log do
      Array.iteri
        (fun symbol weight ->
          if weight = w then begin
            codes.(symbol) <-
              Some
                { hc_code = !slot lsr (w - 1);
                  hc_nb_bits = weights.hw_table_log + 1 - w };
            slot := !slot + (1 lsl (w - 1))
          end)
        weights.hw_weights
    done;
    if !slot = size then Some codes else None
  end

(* 1-stream Huffman: codes written into the reverse bitstream
   in reverse symbol order; the sentinel bit terminates. *)
let huffman_encode_1stream codes literals =
  let rw = F.reverse_writer () in
  let ok = ref true in
  for i = String.length literals - 1 downto 0 do
    if !ok then begin
      let symbol = Char.code literals.[i] in
      if symbol >= Array.length codes then ok := false
      else
        match codes.(symbol) with
        | Some code -> F.reverse_write rw code.hc_code code.hc_nb_bits
        | None -> ok := false
    end
  done;
  if !ok then Some (F.reverse_flush rw) else None

(* 4-stream Huffman: 6-byte jump table (three LE u16 stream
   sizes, fourth takes the remainder), quarters of the output
   with segment size rounded up. Each stream must fit u16. *)
let huffman_encode_4stream codes literals =
  let count = String.length literals in
  if count < 4 then None
  else begin
    let segment = (count + 3) / 4 in
    let parts =
      [ String.sub literals 0 segment;
        String.sub literals segment segment;
        String.sub literals (2 * segment) segment;
        String.sub literals (3 * segment) (count - (3 * segment)) ]
    in
    let encoded =
      List.map (huffman_encode_1stream codes) parts
    in
    if List.exists (fun part -> part = None) encoded then None
    else begin
      let streams = List.filter_map (fun part -> part) encoded in
      if
        List.exists
          (fun stream -> String.length stream > 0xffff)
          (List.filteri (fun i _ -> i < 3) streams)
      then None
      else begin
        let buf = Buffer.create (count + 6) in
        List.iteri
          (fun i stream ->
            if i < 3 then begin
              let size = String.length stream in
              Buffer.add_char buf (Char.chr (size land 0xff));
              Buffer.add_char buf (Char.chr ((size lsr 8) land 0xff))
            end)
          streams;
        List.iter (Buffer.add_string buf) streams;
        Some (Buffer.contents buf)
      end
    end
  end

(* Literals section header packing, LSB-first fields:
   type (2 bits), size format (2), regenerated size,
   compressed size. Compressed/treeless formats:
   SF 0/2: 3 bytes, 1 stream, 10+10 bits;
   SF 1: 4 bytes, 4 streams, 14+14 bits;
   SF 3: 5 bytes, 4 streams, 18+18 bits. *)
let literals_header ~section_type ~size_format ~regenerated
    ~compressed =
  let fields =
    match size_format with
    | 0 | 2 -> [ (section_type, 2); (size_format, 2);
                 (regenerated, 10); (compressed, 10) ]
    | 1 -> [ (section_type, 2); (1, 2); (regenerated, 14);
             (compressed, 14) ]
    | _ -> [ (section_type, 2); (3, 2); (regenerated, 18);
             (compressed, 18) ]
  in
  let total = List.fold_left (fun acc (_, n) -> acc + n) 0 fields in
  let bytes = Bytes.make ((total + 7) / 8) '\x00' in
  let pos = ref 0 in
  List.iter
    (fun (value, nbits) ->
      for i = 0 to nbits - 1 do
        if (value lsr i) land 1 = 1 then begin
          let p = !pos + i in
          Bytes.set bytes (p / 8)
            (Char.chr
               (Char.code (Bytes.get bytes (p / 8))
                lor (1 lsl (p mod 8))))
        end
      done;
      pos := !pos + nbits)
    fields;
  Bytes.to_string bytes

type literals_choice =
  | Literals_raw
  | Literals_huffman of huffman_weights
  | Literals_treeless (* previous block weights *)

(* Encode one literals section, choosing raw / Huffman /
   treeless by emitted size. Treeless is only legal when the
   previous weights cover every present symbol. Returns the
   section bytes and the weights now in force. *)
let encode_literals_section ~previous_weights literals =
  let regenerated = String.length literals in
  let raw = F.encode_raw_literals literals in
  let try_huffman weights section_type header_prefix =
    match huffman_codes weights with
    | None -> None
    | Some codes ->
        let one_stream =
          if regenerated < 1024 then
            match huffman_encode_1stream codes literals with
            | Some stream ->
                let compressed =
                  String.length header_prefix + String.length stream
                in
                if compressed < 1024 then
                  Some
                    (literals_header ~section_type ~size_format:0
                       ~regenerated ~compressed
                     ^ header_prefix ^ stream)
                else None
            | None -> None
          else None
        in
        (match one_stream with
         | Some _ as section -> section
         | None -> (
             match huffman_encode_4stream codes literals with
             | None -> None
             | Some stream ->
                 let compressed =
                   String.length header_prefix + String.length stream
                 in
                 if regenerated < 16384 && compressed < 16384 then
                   Some
                     (literals_header ~section_type ~size_format:1
                        ~regenerated ~compressed
                      ^ header_prefix ^ stream)
                 else if regenerated < 262144 && compressed < 262144
                 then
                   Some
                     (literals_header ~section_type ~size_format:3
                        ~regenerated ~compressed
                      ^ header_prefix ^ stream)
                 else None))
  in
  let fresh =
    match huffman_weights_of_literals literals with
    | None -> None
    | Some weights -> (
        match huffman_weight_header weights with
        | None -> None
        | Some header ->
            Option.map
              (fun section -> (section, Some weights))
              (try_huffman weights 2 header))
  in
  let treeless =
    match previous_weights with
    | None -> None
    | Some weights ->
        let covered =
          let ok = ref true in
          String.iter
            (fun ch ->
              let symbol = Char.code ch in
              if
                symbol >= Array.length weights.hw_weights
                || weights.hw_weights.(symbol) = 0
              then ok := false)
            literals;
          !ok
        in
        if not covered then None
        else
          Option.map
            (fun section -> (section, previous_weights))
            (try_huffman weights 3 "")
  in
  let candidates =
    (raw, previous_weights, Literals_raw)
    :: List.filter_map
         (fun candidate ->
           Option.map
             (fun (section, weights) ->
               ( section, weights,
                 match weights with
                 | Some w when section <> raw ->
                     if
                       previous_weights <> None
                       && weights = previous_weights
                     then Literals_treeless
                     else Literals_huffman w
                 | _ -> Literals_raw ))
             candidate)
         [ fresh; treeless ]
  in
  List.fold_left
    (fun best candidate ->
      let section, _, _ = candidate in
      let best_section, _, _ = best in
      if String.length section < String.length best_section then
        candidate
      else best)
    (List.hd candidates) candidates

(* Content checksum: low 32 bits of XXH64, RFC 8878 3.1.1.
   An earlier round shifted right 11 (that is the skippable-
   frame / dictionary-id convention, not the content
   checksum); fix round 4 reference-decoder verification
   caught it: libzstd rejected every frame. *)
let zstd_content_checksum input =
  Int64.logand (C.xxhash64 input) 0xffffffffL

(* Full opt-in frame: per 128KiB chunk, sequences section from
   Codex_zstd_fse joined with the literals choice above;
   repeat offsets and Huffman weights carry across compressed
   blocks and are untouched by raw/RLE fallbacks. A compressed
   block is taken only when strictly smaller than raw. *)
let zstd_compress_full input =
  let len = String.length input in
  let buf = Buffer.create (len + 32) in
  Buffer.add_string buf "\x28\xb5\x2f\xfd\xa4";
  for i = 0 to 3 do
    Buffer.add_char buf (Char.chr ((len lsr (8 * i)) land 0xff))
  done;
  let max_block = 128 * 1024 in
  let repeat_state = ref (C.repeat_offsets_create ()) in
  let previous_weights = ref None in
  let rec blocks pos =
    let remaining = len - pos in
    let block_len = min remaining max_block in
    let last = pos + block_len >= len in
    let chunk = String.sub input pos block_len in
    let compressed_block =
      if block_len = 0 then None
      else begin
        let sequences, trailing = C.zstd_sequence_plan chunk in
        if sequences = [] then None
        else begin
          let literals =
            String.concat ""
              (List.map
                 (fun (seq : C.zstd_sequence) -> seq.seq_literals)
                 sequences)
            ^ trailing
          in
          let coded, next_state =
            F.code_sequences !repeat_state sequences
          in
          match F.encode_sequences_section coded with
          | None -> None
          | Some section ->
              let literals_section, weights, _choice =
                encode_literals_section
                  ~previous_weights:!previous_weights literals
              in
              let payload = literals_section ^ section in
              if
                String.length payload < block_len
                && String.length payload <= max_block
              then Some (payload, next_state, weights)
              else None
        end
      end
    in
    (match compressed_block with
     | Some (payload, next_state, weights) ->
         repeat_state := next_state;
         previous_weights := weights;
         Buffer.add_string buf
           (F.block_header ~last ~block_type:2
              ~size:(String.length payload));
         Buffer.add_string buf payload
     | None ->
         if block_len > 1 && C.zstd_block_is_rle input pos block_len
         then begin
           Buffer.add_string buf
             (F.block_header ~last ~block_type:1 ~size:block_len);
           Buffer.add_char buf input.[pos]
         end
         else begin
           Buffer.add_string buf
             (F.block_header ~last ~block_type:0 ~size:block_len);
           Buffer.add_substring buf input pos block_len
         end);
    if not last then blocks (pos + block_len)
  in
  blocks 0;
  let checksum = zstd_content_checksum input in
  for i = 0 to 3 do
    Buffer.add_char buf
      (Char.chr
         (Int64.to_int
            (Int64.logand
               (Int64.shift_right_logical checksum (8 * i))
               0xffL)))
  done;
  Buffer.contents buf

(* Emission report across all three arms, for the request-body
   debug line: live raw/RLE, sequences with raw literals, and
   sequences with Huffman literals. *)
type full_emission_report = {
  report_live_bytes : int;
  report_sequences_bytes : int;
  report_full_bytes : int;
  report_choice : string;
}

let full_emission_report input =
  let live = String.length (C.zstd_compress input) in
  let sequences = String.length (F.zstd_compress_sequences input) in
  let full = String.length (zstd_compress_full input) in
  let choice =
    if full < sequences && full < live then "sequences+huffman"
    else if sequences < live then "sequences"
    else "raw/rle"
  in
  { report_live_bytes = live; report_sequences_bytes = sequences;
    report_full_bytes = full; report_choice = choice }

(* Frame-shape validation of an emitted frame (header only):
   magic, descriptor spelling, content size, block headers
   walk to the last block, checksum present. This checks our
   own emission shape; it is not a decoder. *)
type frame_shape = {
  shape_content_size : int;
  shape_blocks : (int * int) list; (* block type, size *)
  shape_has_checksum : bool;
}

let zstd_frame_shape frame =
  let len = String.length frame in
  if len < 9 || String.sub frame 0 4 <> "\x28\xb5\x2f\xfd" then None
  else if frame.[4] <> '\xa4' then None
  else begin
    let content_size =
      let value = ref 0 in
      for i = 3 downto 0 do
        value := (!value lsl 8) lor Char.code frame.[5 + i]
      done;
      !value
    in
    let rec walk pos acc =
      if pos + 3 > len then None
      else begin
        let header =
          Char.code frame.[pos]
          lor (Char.code frame.[pos + 1] lsl 8)
          lor (Char.code frame.[pos + 2] lsl 16)
        in
        let last = header land 1 = 1 in
        let block_type = (header lsr 1) land 3 in
        let size = header lsr 3 in
        let payload = if block_type = 1 then 1 else size in
        let next = pos + 3 + payload in
        if next > len then None
        else if last then
          Some (List.rev ((block_type, size) :: acc), next)
        else walk next ((block_type, size) :: acc)
      end
    in
    match walk 9 [] with
    | Some (blocks, next) ->
        Some
          { shape_content_size = content_size;
            shape_blocks = blocks;
            shape_has_checksum = next + 4 = len }
    | None -> None
  end

(* ================================================================= *)
(* 6. sqrequest four-capability acceptance semantics                 *)
(* ================================================================= *)

(* Codex_engine_acceptance decides acceptance per feature. This
   section is the acceptance semantics over a whole request:
   the matrix of (capability state x request shape) outcomes,
   probe transcript validation, generation invalidation, and
   observed-proof upgrading. Rules, in order:
   - a request that needs no capability always sends;
   - timeout_ms absence is parent-enforced, never a refusal,
     and the field is sent either way so an engine upgrade
     takes effect without a provider change;
   - a proxied --ws route without ws_proxy_head fails closed
     (dialing direct would bypass proxy policy);
   - an identity-bearing request without client_identity
     fails closed, and plain http with an identity is refused
     before capability is consulted;
   - h2 absence degrades to http/1.1 except prior knowledge,
     which fails closed;
   - when several refusals apply, the first in the order
     identity, ws proxy, h2 prior-knowledge is reported (the
     order upstream checks https_only, route, then ALPN);
   - capabilities belong to a host generation: a restart, a
     root re-derivation or an engine path change invalidates
     them, and a one-shot child is never probed;
   - an advertised capability is not proof: parent timeout
     enforcement stays armed until the engine's own timeout
     error is observed once. *)

type request_shape = {
  shape_timeout_ms : int option;
  shape_ws_proxied : bool;
  shape_ws_head_needed : bool;
  shape_identity_held : bool;
  shape_scheme : string;
  shape_h2_prior_knowledge : bool;
  shape_h2_preferred : bool;
}

let request_shape_default =
  { shape_timeout_ms = None; shape_ws_proxied = false;
    shape_ws_head_needed = false; shape_identity_held = false;
    shape_scheme = "https"; shape_h2_prior_knowledge = false;
    shape_h2_preferred = false }

type request_acceptance =
  | Request_send_engine (* every needed capability is engine-held *)
  | Request_send_parent_enforced of E.engine_feature list
  | Request_refuse of {
      refuse_feature : E.engine_feature;
      refuse_reason : string;
    }

let request_acceptance caps shape =
  let identity =
    E.client_identity_acceptance caps
      ~identity_held:shape.shape_identity_held
      ~scheme:shape.shape_scheme
  in
  let ws = E.ws_acceptance caps ~proxied:shape.shape_ws_proxied in
  let h2 =
    E.h2_acceptance caps
      ~prior_knowledge:shape.shape_h2_prior_knowledge
  in
  let refusals =
    List.filter_map
      (fun (feature, acceptance) ->
        match acceptance with
        | E.Accept_fail_closed reason -> Some (feature, reason)
        | _ -> None)
      [ (E.Feature_client_identity, identity);
        (E.Feature_ws_proxy_head, ws); (E.Feature_h2_alpn, h2) ]
  in
  match refusals with
  | (feature, reason) :: _ ->
      Request_refuse
        { refuse_feature = feature; refuse_reason = reason }
  | [] ->
      let parent_enforced =
        List.filter_map
          (fun (feature, needed, acceptance) ->
            if needed && acceptance = E.Accept_parent_enforced then
              Some feature
            else None)
          [ ( E.Feature_timeout_ms, shape.shape_timeout_ms <> None,
              E.timeout_acceptance caps );
            ( E.Feature_ws_proxy_head, shape.shape_ws_head_needed,
              E.ws_head_acceptance caps );
            ( E.Feature_h2_alpn,
              shape.shape_h2_preferred
              || shape.shape_h2_prior_knowledge,
              h2 ) ]
      in
      (match parent_enforced with
       | [] -> Request_send_engine
       | features -> Request_send_parent_enforced features)

(* The full matrix as data: every capability subset against
   the canonical shapes, for mechanical review. 16 subsets x
   shapes; the entry is the acceptance constructor name. *)
let capability_subsets =
  let rec subsets = function
    | [] -> [ [] ]
    | feature :: rest ->
        let without = subsets rest in
        without @ List.map (fun s -> feature :: s) without
  in
  subsets E.all_engine_features

let capabilities_of_features features =
  { E.cap_engine_version = None; E.cap_features = features;
    E.cap_unknown_features = [] }

let acceptance_matrix shapes =
  List.map
    (fun features ->
      let caps = capabilities_of_features features in
      ( features,
        List.map
          (fun shape ->
            match request_acceptance caps shape with
            | Request_send_engine -> "engine"
            | Request_send_parent_enforced _ -> "parent-enforced"
            | Request_refuse { refuse_feature; _ } ->
                "refuse:" ^ E.engine_feature_to_string refuse_feature)
          shapes ))
    capability_subsets

let canonical_shapes =
  [ ("plain", request_shape_default);
    ( "timed",
      { request_shape_default with shape_timeout_ms = Some 30_000 } );
    ( "ws-proxied",
      { request_shape_default with shape_ws_proxied = true;
        shape_ws_head_needed = true } );
    ( "identity",
      { request_shape_default with shape_identity_held = true } );
    ( "identity-http",
      { request_shape_default with shape_identity_held = true;
        shape_scheme = "http" } );
    ( "h2-preferred",
      { request_shape_default with shape_h2_preferred = true } );
    ( "h2-prior-knowledge",
      { request_shape_default with
        shape_h2_prior_knowledge = true } );
    ( "everything",
      { shape_timeout_ms = Some 45_000; shape_ws_proxied = true;
        shape_ws_head_needed = true; shape_identity_held = true;
        shape_scheme = "https"; shape_h2_prior_knowledge = false;
        shape_h2_preferred = true } ) ]

(* Probe transcript validation: the probe line we send names
   exactly the four features; a response is accepted only as
   a capabilities object, unknown names are retained but
   never acted on, duplicates collapse, and a response that
   advertises a feature under a different spelling is an
   unknown feature, not support. *)
type probe_verdict =
  | Probe_accepted of E.engine_capabilities
  | Probe_no_capabilities of string

let probe_verdict line =
  let caps = E.parse_capability_response line in
  if caps = E.no_capabilities then
    Probe_no_capabilities
      "engine predates the capability probe or answered \
       unparseably; parent-enforced / fail-closed applies"
  else Probe_accepted caps

let probe_line_names_all_features =
  List.for_all
    (fun feature ->
      U.contains_substring E.capability_probe_line
        (E.engine_feature_to_string feature))
    E.all_engine_features

(* Generation invalidation: capabilities are keyed by
   (host generation, engine path); either changing resets to
   unprobed. Equal key reuses the probed state. *)
type capability_key = {
  key_generation : int;
  key_engine_path : string;
}

type capability_cache = {
  mutable cache_key : capability_key option;
  mutable cache_state : E.capability_state;
}

let capability_cache_create () =
  { cache_key = None; cache_state = E.Caps_unprobed }

let capability_cache_lookup cache key =
  if cache.cache_key = Some key then cache.cache_state
  else begin
    cache.cache_key <- Some key;
    cache.cache_state <- E.Caps_unprobed;
    E.Caps_unprobed
  end

let capability_cache_store cache key state =
  cache.cache_key <- Some key;
  cache.cache_state <- state

(* Observed-proof upgrading: parent timeout enforcement is
   disarmed only after the engine's own timeout error frame
   is observed for this generation; a capability advertisement
   alone never disarms it, and a generation change re-arms. *)
type enforcement_state = {
  mutable enforcement_generation : int;
  mutable enforcement_engine_timeout_observed : bool;
}

let enforcement_create generation =
  { enforcement_generation = generation;
    enforcement_engine_timeout_observed = false }

let enforcement_observe_engine_timeout state ~generation =
  if generation = state.enforcement_generation then
    state.enforcement_engine_timeout_observed <- true

let enforcement_on_generation_change state generation =
  state.enforcement_generation <- generation;
  state.enforcement_engine_timeout_observed <- false

let enforcement_parent_armed state caps =
  E.timeout_parent_enforcement_armed caps
    ~engine_timeout_observed:
      state.enforcement_engine_timeout_observed

(* Downgrade rules as data, for the integrator checklist:
   which absences degrade, which refuse, and the wording
   family each refusal carries. *)
let capability_downgrade_rules =
  [ (E.Feature_timeout_ms, "parent-enforced",
     "host cancel / one-shot kill reproduces every shape");
    (E.Feature_ws_proxy_head, "fail-closed when proxied",
     "direct dial would bypass proxy policy");
    (E.Feature_client_identity, "fail-closed when held",
     "sending without identity is a silent auth downgrade");
    (E.Feature_h2_alpn, "degrade to http/1.1",
     "prior knowledge is the fail-closed exception") ]

(* ================================================================= *)
(* 7. Precision corners                                              *)
(* ================================================================= *)

(* Boundary tables for every size encoding this track emits.
   Each entry is (size, expected encoding length or tier) at
   and around the tier edges, checked against the encoders
   above and in Codex_zstd_fse. *)

let sequence_count_boundaries =
  [ (0, 1); (1, 1); (127, 1); (128, 2); (0x7eff, 2); (0x7f00, 3);
    (0x7f01, 3); (0x17eff, 3) ]

let sequence_count_boundaries_ok =
  List.for_all
    (fun (n, length) ->
      String.length (F.encode_sequence_count n) = length)
    sequence_count_boundaries

(* Sequence-count decode is the inverse the protocol track
   flagged: 2-byte form ((b0-128)<<8)+b1, 3-byte form
   0x7F00 + LE16. Stated here so both tracks agree. *)
let decode_sequence_count bytes =
  let len = String.length bytes in
  if len < 1 then None
  else begin
    let b0 = Char.code bytes.[0] in
    if b0 < 128 then Some (b0, 1)
    else if b0 < 255 then
      if len < 2 then None
      else Some (((b0 - 128) lsl 8) + Char.code bytes.[1], 2)
    else if len < 3 then None
    else
      Some
        ( 0x7f00 + Char.code bytes.[1]
          + (Char.code bytes.[2] lsl 8),
          3 )
  end

let sequence_count_round_trip_ok =
  List.for_all
    (fun (n, _) ->
      decode_sequence_count (F.encode_sequence_count n)
      = Some (n, String.length (F.encode_sequence_count n)))
    sequence_count_boundaries

let raw_literals_header_boundaries =
  [ (0, 1); (31, 1); (32, 2); (4095, 2); (4096, 3);
    (128 * 1024, 3) ]

let raw_literals_boundaries_ok =
  List.for_all
    (fun (size, header) ->
      String.length
        (F.encode_raw_literals (String.make size 'a'))
      = size + header)
    raw_literals_header_boundaries

let literals_size_format ~regenerated ~compressed =
  if regenerated < 1024 && compressed < 1024 then Some 0
  else if regenerated < 16384 && compressed < 16384 then Some 1
  else if regenerated < 262144 && compressed < 262144 then Some 3
  else None

let literals_size_format_boundaries_ok =
  literals_size_format ~regenerated:1023 ~compressed:1023 = Some 0
  && literals_size_format ~regenerated:1024 ~compressed:0 = Some 1
  && literals_size_format ~regenerated:16383 ~compressed:16383
     = Some 1
  && literals_size_format ~regenerated:16384 ~compressed:0 = Some 3
  && literals_size_format ~regenerated:262143 ~compressed:262143
     = Some 3
  && literals_size_format ~regenerated:262144 ~compressed:0 = None

(* Deadline arithmetic corners: zero budget already expired,
   negative elapsed (clock step) never expires a live budget,
   saturation never wraps into the past. *)
let deadline_expired ~armed_at_ms ~budget_ms ~now_ms =
  if budget_ms <= 0 then true
  else if now_ms < armed_at_ms then false
  else sat_sub now_ms armed_at_ms >= budget_ms

let deadline_remaining_ms ~armed_at_ms ~budget_ms ~now_ms =
  if budget_ms <= 0 then 0
  else
    max 0
      (sat_sub budget_ms (max 0 (sat_sub now_ms armed_at_ms)))

(* Retry-After / backoff corners: attempt counts clamp,
   cap wins over shift overflow, jitter bounds are inclusive
   low / exclusive high as upstream's [0.9, 1.1). *)
let jittered_backoff_ms ~base_ms ~cap_ms attempt ~jitter_permille =
  let jitter = clamp_int ~lo:900 ~hi:1099 jitter_permille in
  min cap_ms (sat_mul (backoff_ms ~base_ms ~cap_ms attempt) jitter / 1000)

(* Header duplicate precision: pair-form headers keep
   duplicates and order; a case-insensitive lookup returns
   the first, a join returns all in order (the wire plan's
   duplicate-merge rule starts from this). *)
let header_values name headers =
  List.filter_map
    (fun (key, value) ->
      if String.lowercase_ascii key = String.lowercase_ascii name
      then Some value
      else None)
    headers

let header_first name headers =
  match header_values name headers with
  | value :: _ -> Some value
  | [] -> None

let header_joined name headers =
  match header_values name headers with
  | [] -> None
  | values -> Some (String.concat ", " values)

(* JSON number precision at the provider boundary: integers
   up to 2^53 round-trip exactly through the JSON layer;
   beyond that the value is carried as text, never silently
   rounded (token counts and byte sizes stay exact). *)
let json_integer_exact value =
  value >= -9007199254740992 && value <= 9007199254740992

(* Float spelling for golden comparison: shortest round-trip
   is the JSON layer's job; here only the -0.0 / NaN / inf
   spellings that must never reach a golden or a wire body. *)
let float_wire_spelling value =
  if value <> value then None (* NaN *)
  else if value = infinity || value = neg_infinity then None
  else if value = 0.0 then Some "0.0"
  else Some (Printf.sprintf "%.17g" value)

(* Percent / ratio corners for usage reporting: a zero
   denominator is unknown, not 0% and not 100%. *)
let usage_percent ~used ~limit =
  if limit <= 0 then None
  else Some (clamp_int ~lo:0 ~hi:100 (sat_mul used 100 / limit))

(* The precision report: every boundary table above, as data. *)
let precision_report () =
  [ ("sequence-count boundaries", sequence_count_boundaries_ok);
    ("sequence-count round trip", sequence_count_round_trip_ok);
    ("raw literals boundaries", raw_literals_boundaries_ok);
    ("literals size formats", literals_size_format_boundaries_ok);
    ("probe line names features", probe_line_names_all_features);
    ("precomputed tables", precomputed_all_equal ());
    ( "main plans legal",
      List.for_all main_plan_is_legal
        [ E.Main_interactive; E.Main_exec; E.Main_review;
          E.Main_resume; E.Main_fork; E.Main_login; E.Main_logout;
          E.Main_mcp; E.Main_plugin; E.Main_app_server;
          E.Main_exec_server; E.Main_remote_control; E.Main_doctor;
          E.Main_update; E.Main_responses_api_proxy;
          E.Main_git_credential; E.Main_local_only "completion" ] ) ]
