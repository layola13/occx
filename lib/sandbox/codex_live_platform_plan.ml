(* Live/platform execution-body transcription substrate
   (completeness round, remaining 245: network-proxy 75 +
   windows-sandbox-rs 170).

   Each upstream live-host / platform fn body is transcribed
   1:1 as state + ordered effect plan: the exact upstream
   signature, the ordered sequence of effectful calls in the
   body (classified by effect kind), whether each call's
   failure propagates ([?] / bail: Fatal) or is guarded
   (match/if/unwrap_or recovery: Guarded), the body's string
   literals (error wordings, keys, paths) and numeric
   constants, and its control shape (match/loop/try).
   [execute] is the execution-body semantics: steps run in
   upstream order against a host effect handler; a Fatal
   failure short-circuits exactly like [?] propagation, a
   Guarded failure is recorded and execution continues on
   the recovery arm.  Completeness before correctness: the
   plan/state/wording layer is complete for all 245; actual
   listener/TLS/Win32 execution is NOT claimed verified on
   this Linux host and every plan carries that label. *)

type execution_class =
  | Live_host (* listener/TUN/spawn/credential endpoint *)
  | Platform_windows (* Win32/registry/WFP/ACL/token *)
  | Platform_mixed (* live body with platform arms *)

let execution_class_name = function
  | Live_host -> "live-host"
  | Platform_windows -> "platform-windows"
  | Platform_mixed -> "platform-mixed"

type effect_kind =
  | Listen_bind
  | Connect_dial
  | Accept_serve
  | Read_io
  | Write_io
  | Spawn_process
  | Wait_process
  | Pipe_ipc
  | File_io
  | Registry_io
  | Acl_security
  | Token_security
  | Firewall_wfp
  | Service_control
  | Desktop_session
  | Crypto_tls
  | Dns_lookup
  | Credential
  | Audit_log
  | State_mutation
  | Parse_validate
  | Error_wording
  | Pure_compute

let effect_kind_name = function
  | Listen_bind -> "listen-bind"
  | Connect_dial -> "connect-dial"
  | Accept_serve -> "accept-serve"
  | Read_io -> "read-io"
  | Write_io -> "write-io"
  | Spawn_process -> "spawn-process"
  | Wait_process -> "wait-process"
  | Pipe_ipc -> "pipe-ipc"
  | File_io -> "file-io"
  | Registry_io -> "registry-io"
  | Acl_security -> "acl-security"
  | Token_security -> "token-security"
  | Firewall_wfp -> "firewall-wfp"
  | Service_control -> "service-control"
  | Desktop_session -> "desktop-session"
  | Crypto_tls -> "crypto-tls"
  | Dns_lookup -> "dns-lookup"
  | Credential -> "credential"
  | Audit_log -> "audit-log"
  | State_mutation -> "state-mutation"
  | Parse_validate -> "parse-validate"
  | Error_wording -> "error-wording"
  | Pure_compute -> "pure-compute"

type failure_mode =
  | Fatal (* upstream [?] / bail!: propagates, body aborts *)
  | Guarded (* upstream match/if/unwrap_or: recovery arm *)

type plan_step = {
  step_call : string; (* upstream callee, exact name *)
  step_effect : effect_kind;
  step_failure : failure_mode;
}

let step step_failure step_effect step_call =
  { step_call; step_effect; step_failure }

type control_shape =
  | Branch_match
  | Loop_repeat
  | Try_propagate
  | Early_return

let control_shape_name = function
  | Branch_match -> "match"
  | Loop_repeat -> "loop"
  | Try_propagate -> "try-propagate"
  | Early_return -> "early-return"

(* State threaded through a body: named bindings the caller
   supplies (handles, addrs, config, sids, paths...), kept
   verbatim so plan execution is reproducible/inspectable. *)
type body_state = { bindings : (string * string) list }

let state_of_bindings bindings = { bindings }
let empty_state = { bindings = [] }

let binding state name = List.assoc_opt name state.bindings

type execution_plan = {
  plan_upstream : string; (* crate-relative source path *)
  plan_fn : string; (* exact upstream fn name *)
  plan_signature : string; (* exact upstream signature *)
  plan_class : execution_class;
  plan_state : body_state;
  plan_steps : plan_step list; (* upstream call order *)
  plan_literals : string list; (* body string literals *)
  plan_constants : string list; (* body numeric constants *)
  plan_control : control_shape list;
  plan_body_lines : int; (* upstream body size, accounting *)
  plan_verified : bool;
      (* false: live/platform execution not verified here *)
}

let make_plan ~upstream ~fn_name ~signature ~execution_class ~steps
    ~literals ~constants ~control ~body_lines state =
  { plan_upstream = upstream;
    plan_fn = fn_name;
    plan_signature = signature;
    plan_class = execution_class;
    plan_state = state;
    plan_steps = steps;
    plan_literals = literals;
    plan_constants = constants;
    plan_control = control;
    plan_body_lines = body_lines;
    plan_verified = false }

type step_outcome =
  | Step_ok of string
  | Step_guarded_failure of string * string
  | Step_fatal_failure of string * string

type execution_outcome = {
  outcome_trace : step_outcome list; (* in execution order *)
  outcome_completed : bool;
  outcome_fatal : (string * string) option;
}

(* Execution-body semantics: run steps in upstream order.
   [host] performs one effect (real listener/Win32 call on
   a capable host; a recording stub in selftest).  Fatal
   failure aborts remaining steps ([?] propagation);
   Guarded failure is traced and the recovery arm runs. *)
let execute host plan =
  let rec go trace = function
    | [] ->
        { outcome_trace = List.rev trace;
          outcome_completed = true;
          outcome_fatal = None }
    | s :: rest -> (
        match host s plan.plan_state with
        | Ok () -> go (Step_ok s.step_call :: trace) rest
        | Error msg -> (
            match s.step_failure with
            | Guarded ->
                go
                  (Step_guarded_failure (s.step_call, msg) :: trace)
                  rest
            | Fatal ->
                { outcome_trace =
                    List.rev
                      (Step_fatal_failure (s.step_call, msg) :: trace);
                  outcome_completed = false;
                  outcome_fatal = Some (s.step_call, msg) }))
  in
  go [] plan.plan_steps

let plan_summary plan =
  Printf.sprintf "%s::%s [%s] steps=%d literals=%d verified=%b"
    plan.plan_upstream plan.plan_fn
    (execution_class_name plan.plan_class)
    (List.length plan.plan_steps)
    (List.length plan.plan_literals) plan.plan_verified

(* Census accounting for the 245: every transcribed body is
   listed once by its group module; this checks a group's
   plans are unique by (upstream, fn) and all honestly
   labelled unverified live/platform execution. *)
let group_is_complete expected plans =
  List.length plans = expected
  && List.for_all (fun p -> not p.plan_verified) plans
  && List.for_all (fun p -> p.plan_steps <> []) plans
  &&
  let keys =
    List.map (fun p -> p.plan_upstream ^ "::" ^ p.plan_fn) plans
  in
  List.length (List.sort_uniq String.compare keys)
  = List.length keys
