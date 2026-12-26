(* Hook trust execution gate (sandbox line, unit-test round 5).

   Registered residual advanced here: hook engine triggering and
   trust hash.  The engine wiring itself lives outside this
   library (hook-owning line), so this module is the safe landing
   point inside the sandbox partition: a single gate every hook
   command must pass before it may execute, with the lion
   hook-trust criteria as production behaviour, not probe algebra:

   - untrusted / unknown hooks never execute;
   - an observation hook skipped for trust is skipped only with a
     visible notice (returned to the caller, never silent);
   - a constraint hook skipped for trust follows upstream
     behaviour 1:1 (the guarded action is not blocked by the
     skipped hook) but is returned as an explicit fail-open
     residual record, never as a plain success;
   - a changed hash is untrusted: new hook code never runs under
     an old trust record.  The current hash is computed here from
     the command itself, so a caller cannot assert a stale hash
     for changed code.

   ococ overlap registered only: ococ has no hook trust gate.
   platform_verified = false: no platform arm is claimed. *)

let platform_verified = false

type hook_kind = Observation | Constraint

type trust_record =
  | Trusted of string (* hash recorded when trust was granted *)
  | Untrusted
  | Unknown

type decision =
  | Execute
  | Skip_visible_notice
  | Skip_fail_open_residual

type outcome =
  | Executed of Unix.process_status
  | Skipped_visible of string (* notice the caller must surface *)
  | Skipped_fail_open_residual of string (* ledger entry *)

(* Hash of the exact hook command text.  Any edit to the command,
   however small, changes the hash and therefore the trust state. *)
let hash_hook_command command = Digest.to_hex (Digest.string command)

let effective_trust ~recorded ~command =
  match recorded with
  | Trusted hash ->
      if hash = hash_hook_command command then Trusted hash else Untrusted
  | (Untrusted | Unknown) as record -> record

let decision ~kind ~recorded ~command =
  match effective_trust ~recorded ~command with
  | Trusted _ -> Execute
  | Untrusted | Unknown -> (
      match kind with
      | Observation -> Skip_visible_notice
      | Constraint -> Skip_fail_open_residual)

let kind_name = function Observation -> "observation" | Constraint -> "constraint"

(* The only execution path.  There is deliberately no parameter
   that forces execution: trust is decided from the record and
   the command hash, and anything but Trusted-with-same-hash
   returns a skip outcome without spawning the command. *)
let run_hook ~kind ~recorded ~command =
  match decision ~kind ~recorded ~command with
  | Execute -> Executed (Unix.system command)
  | Skip_visible_notice ->
      Skipped_visible
        (Printf.sprintf
           "hook skipped: %s hook is not trusted (hash %s); \
            review and trust it before it can run"
           (kind_name kind) (hash_hook_command command))
  | Skip_fail_open_residual ->
      Skipped_fail_open_residual
        (Printf.sprintf
           "fail-open residual: %s hook skipped because it is not \
            trusted (hash %s); the guarded action was not blocked \
            by this hook"
           (kind_name kind) (hash_hook_command command))
