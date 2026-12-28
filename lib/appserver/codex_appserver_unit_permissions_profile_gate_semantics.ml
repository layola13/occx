(* Unit-test transcription round 22 (appserver line):
   named permissions-profile resolution fail-closed arms,
   semantic 1:1 from upstream
   app-server/src/request_processors/turn_processor.rs
   (build_thread_settings_overrides: sandboxPolicy +
   permissions conflict first, SandboxPolicy::try_to_core
   next, then load_permission_config_for_thread with the
   requested profile as default_permissions, error via
   config_load_error), request_processors/config_errors.rs
   (config_load_error = invalid_request
   "failed to load configuration: {err}"),
   config_manager.rs (load_permission_config_for_thread),
   request_processors/thread_processor.rs
   (thread_resume_inner: sandbox + permissions conflict
   before the running probe; a running resume ignores the
   permissions override with a mismatch warning
   (collect_resume_override_mismatches), a cold/history
   resume loads config with default_permissions =
   permissions after native_runtime_workspace_roots;
   thread_fork_inner: conflict before source load,
   boundary/roots before load_for_cwd config load, fork
   created only after) and config/src/permissions_toml.rs
   + core/src/config/permissions.rs (undefined profile /
   unknown built-in / extends-undefined / cycle wording,
   already transcribed in Codex_thread_store
   .resolve_permission_profile).

   Arms transcribed:
   - turn/start with an unresolvable permissions profile
     rejects before any sticky override (approvalPolicy /
     cwd / sandbox) lands or the turn executes; it never
     executes under the previous, possibly wider, sandbox.
     Guard order: typed decode, thread load, direct-input
     gate, toolOutput/input-limit/additionalContext,
     environment resolution, permissions/sandboxPolicy
     conflict, sandboxPolicy try_to_core, then profile
     resolution.
   - thread/resume cold and history arms reject an
     unresolvable profile before the thread is loaded,
     created or persisted and before approval/cwd/sandbox
     overrides land (history: the config-load error is
     propagated, not swallowed into read-only defaults
     with a persisted thread).  A running resume keeps
     the upstream ignore-with-mismatch arm: it rejoins
     under the live snapshot and does not reject.
   - thread/fork rejects an unresolvable profile after
     source load, boundary and native-roots guards and
     before the fork thread is created; the source
     snapshot is never silently inherited instead.
   - A resolvable profile (built-in or named through the
     user [permissions] table, plus the params.config
     [permissions] override on resume/fork) still lands
     its sandbox + active profile; absent/null preserves.
   - thread/start and thread/settings/update already
     rejected through the same resolver (registered,
     re-pinned by the probes); this round closes the
     remaining three production arms.

   Lion four-class: pure semantic = the gate decision
   below over raw params + user config (profile-config
   source selection, config-load error wording); mock IO
   = in-process dispatch probes in codex_selftest.ml
   (turn/start, cold/running/history resume, fork, with
   sticky/sandbox/store side effects observed); blocked
   = live model execution behind a valid turn, managed
   requirements allowed-profile narrowing and cloud
   config-bundle error data behind config_load_error,
   websocket/unix approval channels (still
   explicit-reject, not wired) and the 14 native census
   arms (13 windows / 1 macOS, cfg re-audited this round,
   none fake-converted); implementation detail = the
   running-resume mismatch warning text (not surfaced on
   the wire here) and profile filesystem/network inner
   grants behind the legacy sandbox projection.
   ococ overlap: none (no app-server permissions-profile
   surface); registered only. *)

module J = Codex_json
module Store = Codex_thread_store

let blocked_count = 14
let blocked_windows_count = 13
let blocked_macos_count = 1
let blocked_converted_this_round = 0

let transcribed_modules =
  [
    "app-server/src/request_processors/turn_processor.rs";
    "app-server/src/request_processors/thread_processor.rs";
    "app-server/src/request_processors/config_errors.rs";
    "app-server/src/config_manager.rs";
    "config/src/permissions_toml.rs";
  ]

(* config_load_error (config_errors.rs): the io error from
   the config load, invalid_request. *)
let config_load_error_message message =
  "failed to load configuration: " ^ message

(* Profile-config source: resume/fork request overrides
   (params.config) replace the [permissions] table when
   present, mirroring resolve_thread_defaults; turn/start
   and thread/settings/update have no config field, so an
   unknown config key never supplies profiles there. *)
let profile_config_of_params ~honor_config_override ~user_config
    params =
  if not honor_config_override then user_config
  else
    match J.find "config" params with
    | Some overrides -> (
        match J.find "permissions" overrides with
        | Some permissions ->
            J.Object [ ("permissions", permissions) ]
        | None -> user_config)
    | None -> user_config

(* The gate: a present permissions profile must resolve
   before the caller mutates sticky state, creates or
   persists a thread, or executes a turn.  Absent/null
   preserves the previous selection.  A wrong-typed
   permissions never reaches here (typed decode rejects
   the whole request first). *)
let permissions_gate_error ~honor_config_override ~user_config
    params =
  match J.string_field "permissions" params with
  | None -> None
  | Some profile -> (
      let config =
        profile_config_of_params ~honor_config_override
          ~user_config params
      in
      match Store.resolve_permission_profile config profile with
      | Ok _ -> None
      | Error message -> Some (config_load_error_message message))

(* Resume arm selection: only a cold or history resume
   loads config with the requested profile; a running
   resume ignores the override (mismatch warning) and
   rejoins under the live snapshot. *)
type resume_permissions_arm =
  | Resume_loads_config
  | Resume_running_ignores

let resume_permissions_arm ~running ~history_instantiated =
  if running && not history_instantiated then
    Resume_running_ignores
  else Resume_loads_config
