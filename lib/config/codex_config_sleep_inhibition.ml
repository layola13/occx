(* Preventing idle sleep while a turn is running: the
   utils/sleep-inhibitor crate body, which earlier config
   rounds only met through the prevent-idle-sleep feature
   gate.

   Upstream correspondence (baseline 52baeae):
   - utils/sleep-inhibitor/src/lib.rs (113 lines): the
     enabled/turn-running state machine over a platform
     backend selected by cfg.
   - linux_inhibitor.rs (230 lines): systemd-inhibit /
     gnome-session-inhibit child process, preferred-backend
     fallback, missing-backend log-once, PDEATHSIG pre-exec.
   - macos.rs (107 lines) + iokit_bindings.rs (27 lines):
     IOKit power assertion create/release.
   - windows_inhibitor.rs (119 lines): PowerCreateRequest /
     PowerSetRequest / PowerClearRequest / CloseHandle.
   - dummy.rs (12 lines): no-op backend elsewhere.

   Process and OS calls are injected as facts/effects,
   exactly as upstream splits them from the decision logic;
   the state machines, command construction, guard order
   and warning wording below are the transcribed body.
   Nothing here spawns a process or calls an OS API
   (transcription only).

   Reuse (iron rule, copy-style; config links only unix/str,
   never ocaml_opencode_lib): io error kinds from
   Codex_config_home_directory.  ococ has no sleep-inhibition
   body; that is new, transcribed from upstream.  照抄登记:
   assertion reason/type, backend program names and argument
   spellings, blocker duration and warning wordings live in
   code only. *)

module Home = Codex_config_home_directory

let sleep_inhibition_coverage =
  [ ("SleepInhibitor::set_turn_running",
     "disabled releases, enabled acquires/releases by turn");
    ("linux acquire",
     "live child kept, dead child fallback, preferred order");
    ("linux spawn failure arms",
     "immediate exit, probe error kill/wait, NotFound silent");
    ("linux release/drop", "kill then wait, exited errors silent");
    ("linux command construction",
     "backend args, null stdio, PDEATHSIG pre-exec guard");
    ("macos assertion", "create once, release on drop, warnings");
    ("windows power request",
     "create/set/clear/close order and error wording");
    ("dummy backend", "acquire/release are no-ops") ]

let assertion_reason = "Codex is running an active turn"

type sleep_platform =
  | Platform_linux
  | Platform_macos
  | Platform_windows
  | Platform_other

(* Warning log records: tracing::warn! message plus the
   structured fields upstream attaches, rendered as
   key=value pairs in declaration order. *)
type sleep_warning = {
  warning_message : string;
  warning_fields : (string * string) list;
}

let warning message fields =
  { warning_message = message; warning_fields = fields }

(* ---------- lib.rs top-level state machine ---------- *)

type sleep_inhibitor = {
  inhibitor_enabled : bool;
  mutable inhibitor_turn_running : bool;
  mutable inhibitor_acquired : bool;
}

let sleep_inhibitor_new enabled =
  { inhibitor_enabled = enabled; inhibitor_turn_running = false;
    inhibitor_acquired = false }

(* Returns the platform effect the caller must perform:
   acquire and release are idempotent at every backend, and
   a disabled inhibitor releases on every update. *)
type sleep_effect =
  | Effect_acquire
  | Effect_release

let set_turn_running inhibitor turn_running =
  inhibitor.inhibitor_turn_running <- turn_running;
  if not inhibitor.inhibitor_enabled then begin
    inhibitor.inhibitor_acquired <- false;
    Effect_release
  end
  else if turn_running then begin
    inhibitor.inhibitor_acquired <- true;
    Effect_acquire
  end
  else begin
    inhibitor.inhibitor_acquired <- false;
    Effect_release
  end

let is_turn_running inhibitor = inhibitor.inhibitor_turn_running

(* ---------- dummy.rs ---------- *)

let dummy_acquire () = ()
let dummy_release () = ()

(* ---------- linux_inhibitor.rs ---------- *)

let linux_app_id = "codex"
let blocker_sleep_seconds = "2147483647"

type linux_backend =
  | Backend_systemd_inhibit
  | Backend_gnome_session_inhibit

let linux_backend_to_string = function
  | Backend_systemd_inhibit -> "SystemdInhibit"
  | Backend_gnome_session_inhibit -> "GnomeSessionInhibit"

let linux_backend_program = function
  | Backend_systemd_inhibit -> "systemd-inhibit"
  | Backend_gnome_session_inhibit -> "gnome-session-inhibit"

let linux_backend_args = function
  | Backend_systemd_inhibit ->
      [ "--what=idle"; "--mode=block"; "--who"; linux_app_id;
        "--why"; assertion_reason; "--"; "sleep";
        blocker_sleep_seconds ]
  | Backend_gnome_session_inhibit ->
      [ "--inhibit"; "idle"; "--reason"; assertion_reason;
        "sleep"; blocker_sleep_seconds ]

type linux_command = {
  command_program : string;
  command_args : string list;
  command_stdin_null : bool;
  command_stdout_null : bool;
  command_stderr_null : bool;
  command_parent_death_signal : string;
}

let linux_spawn_command backend =
  { command_program = linux_backend_program backend;
    command_args = linux_backend_args backend;
    command_stdin_null = true; command_stdout_null = true;
    command_stderr_null = true;
    command_parent_death_signal = "SIGTERM" }

(* pre_exec: arm PR_SET_PDEATHSIG=SIGTERM, then check the
   parent captured before spawn is still the parent; a
   changed parent means it already died, so raise SIGTERM
   in the child.  prctl failure returns the OS error. *)
type pre_exec_outcome =
  | Pre_exec_ok
  | Pre_exec_prctl_failed of Home.io_error
  | Pre_exec_parent_died_raise_sigterm

let linux_pre_exec_decision ~prctl_result ~parent_pid ~current_ppid =
  match prctl_result with
  | Error error -> Pre_exec_prctl_failed error
  | Ok () ->
      if current_ppid <> parent_pid then
        Pre_exec_parent_died_raise_sigterm
      else Pre_exec_ok

(* child_exited: InvalidInput is how std reports kill/wait
   on an already-exited child; those errors are silent. *)
let child_exited error = error.Home.kind = Home.Kind_invalid_input

type child_status =
  | Child_running
  | Child_exited of string

type linux_child_facts = {
  spawn_backend :
    linux_backend -> (int, Home.io_error) result;
  try_wait : int -> (child_status, Home.io_error) result;
  kill_child : int -> (unit, Home.io_error) result;
  wait_child : int -> (unit, Home.io_error) result;
}

type linux_inhibit_state =
  | Linux_inactive
  | Linux_active of linux_backend * int

type linux_sleep_inhibitor = {
  mutable linux_state : linux_inhibit_state;
  mutable linux_preferred_backend : linux_backend option;
  mutable linux_missing_backend_logged : bool;
}

let linux_sleep_inhibitor_new () =
  { linux_state = Linux_inactive; linux_preferred_backend = None;
    linux_missing_backend_logged = false }

let linux_backend_order preferred =
  match preferred with
  | Some Backend_systemd_inhibit ->
      [ Backend_systemd_inhibit; Backend_gnome_session_inhibit ]
  | Some Backend_gnome_session_inhibit ->
      [ Backend_gnome_session_inhibit; Backend_systemd_inhibit ]
  | None ->
      [ Backend_systemd_inhibit; Backend_gnome_session_inhibit ]

(* acquire: a still-running child is kept as-is.  An exited
   or unqueryable child logs and falls through to a fresh
   spawn sweep in preferred-backend order.  Each spawn is
   probed immediately: running wins (and becomes preferred,
   clearing the missing-backend log latch), immediate exit
   logs, a probe error logs then kills and reaps.  Spawn
   NotFound is silent; other spawn errors log.  When no
   backend works, the unavailable warning logs once until a
   later success clears the latch. *)
let linux_acquire facts inhibitor =
  let warnings = ref [] in
  let log warning = warnings := warning :: !warnings in
  let keep_existing =
    match inhibitor.linux_state with
    | Linux_active (backend, child) -> (
        match facts.try_wait child with
        | Ok Child_running -> true
        | Ok (Child_exited status) ->
            log
              (warning
                 "Linux sleep inhibitor backend exited \
                  unexpectedly; attempting fallback"
                 [ ("backend", linux_backend_to_string backend);
                   ("status", status) ]);
            false
        | Error error ->
            log
              (warning
                 "Failed to query Linux sleep inhibitor backend \
                  status; attempting restart"
                 [ ("backend", linux_backend_to_string backend);
                   ("reason", error.Home.message) ]);
            false)
    | Linux_inactive -> false
  in
  if not keep_existing then begin
    inhibitor.linux_state <- Linux_inactive;
    let should_log = not inhibitor.linux_missing_backend_logged in
    let rec sweep = function
      | [] -> false
      | backend :: rest -> (
          match facts.spawn_backend backend with
          | Ok child -> (
              match facts.try_wait child with
              | Ok Child_running ->
                  inhibitor.linux_state <-
                    Linux_active (backend, child);
                  inhibitor.linux_preferred_backend <- Some backend;
                  inhibitor.linux_missing_backend_logged <- false;
                  true
              | Ok (Child_exited status) ->
                  if should_log then
                    log
                      (warning
                         "Linux sleep inhibitor backend exited \
                          immediately"
                         [ ( "backend",
                             linux_backend_to_string backend );
                           ("status", status) ]);
                  sweep rest
              | Error error ->
                  if should_log then
                    log
                      (warning
                         "Failed to query Linux sleep inhibitor \
                          backend status after spawn"
                         [ ( "backend",
                             linux_backend_to_string backend );
                           ("reason", error.Home.message) ]);
                  (match facts.kill_child child with
                   | Error kill_error
                     when not (child_exited kill_error) ->
                       log
                         (warning
                            "Failed to stop Linux sleep inhibitor \
                             backend after status probe failure"
                            [ ( "backend",
                                linux_backend_to_string backend );
                              ("reason", kill_error.Home.message) ])
                   | _ -> ());
                  (match facts.wait_child child with
                   | Error wait_error
                     when not (child_exited wait_error) ->
                       log
                         (warning
                            "Failed to reap Linux sleep inhibitor \
                             backend after status probe failure"
                            [ ( "backend",
                                linux_backend_to_string backend );
                              ("reason", wait_error.Home.message) ])
                   | _ -> ());
                  sweep rest)
          | Error error ->
              if
                should_log
                && error.Home.kind <> Home.Kind_not_found
              then
                log
                  (warning
                     "Failed to start Linux sleep inhibitor backend"
                     [ ("backend", linux_backend_to_string backend);
                       ("reason", error.Home.message) ]);
              sweep rest)
    in
    if not (sweep (linux_backend_order inhibitor.linux_preferred_backend))
    then
      if should_log then begin
        log (warning "No Linux sleep inhibitor backend is available" []);
        inhibitor.linux_missing_backend_logged <- true
      end
  end;
  List.rev !warnings

(* release (and Drop): kill then wait, in that order, with
   already-exited errors silent. *)
let linux_release facts inhibitor =
  let warnings = ref [] in
  (match inhibitor.linux_state with
   | Linux_inactive -> ()
   | Linux_active (backend, child) ->
       inhibitor.linux_state <- Linux_inactive;
       (match facts.kill_child child with
        | Error error when not (child_exited error) ->
            warnings :=
              warning "Failed to stop Linux sleep inhibitor backend"
                [ ("backend", linux_backend_to_string backend);
                  ("reason", error.Home.message) ]
              :: !warnings
        | _ -> ());
       (match facts.wait_child child with
        | Error error when not (child_exited error) ->
            warnings :=
              warning "Failed to reap Linux sleep inhibitor backend"
                [ ("backend", linux_backend_to_string backend);
                  ("reason", error.Home.message) ]
              :: !warnings
        | _ -> ()));
  List.rev !warnings

let linux_drop = linux_release

(* ---------- macos.rs + iokit_bindings.rs ---------- *)

let iokit_return_success = 0
let iopm_assertion_level_off = 0
let iopm_assertion_level_on = 255

(* Apple exposes this assertion type as a CFSTR macro, so
   bindgen cannot generate a reusable constant for it. *)
let assertion_type_prevent_user_idle_system_sleep =
  "PreventUserIdleSystemSleep"

type macos_sleep_inhibitor = {
  mutable macos_assertion_id : int option;
}

let macos_sleep_inhibitor_new () = { macos_assertion_id = None }

(* acquire is a no-op while an assertion is held; creation
   failure logs the IOKit error code and stays unheld, so a
   later acquire retries. *)
let macos_acquire create_assertion inhibitor =
  match inhibitor.macos_assertion_id with
  | Some _ -> []
  | None -> (
      match
        create_assertion
          assertion_type_prevent_user_idle_system_sleep
          iopm_assertion_level_on assertion_reason
      with
      | Ok assertion_id ->
          inhibitor.macos_assertion_id <- Some assertion_id;
          []
      | Error iokit_error ->
          [ warning
              "Failed to create macOS sleep-prevention assertion"
              [ ("iokit_error", string_of_int iokit_error) ] ])

(* release drops the assertion, whose Drop releases it
   exactly once; a non-success release code logs. *)
let macos_release release_assertion inhibitor =
  match inhibitor.macos_assertion_id with
  | None -> []
  | Some assertion_id ->
      inhibitor.macos_assertion_id <- None;
      let result = release_assertion assertion_id in
      if result = iokit_return_success then []
      else
        [ warning "Failed to release macOS sleep-prevention assertion"
            [ ("iokit_error", string_of_int result) ] ]

(* ---------- windows_inhibitor.rs ---------- *)

let power_request_context_version = 0
let power_request_context_simple_string = 1
let power_request_system_required = "PowerRequestSystemRequired"

(* OsStr::encode_wide plus the terminating NUL: UTF-16 code
   units with surrogate pairs for astral scalars. *)
let encode_wide_reason reason =
  let units = ref [] in
  let n = String.length reason in
  let rec go i =
    if i < n then begin
      let byte = Char.code reason.[i] in
      let cp, len =
        if byte < 0x80 then (byte, 1)
        else if byte land 0xe0 = 0xc0 && i + 1 < n then
          ( ((byte land 0x1f) lsl 6)
            lor (Char.code reason.[i + 1] land 0x3f),
            2 )
        else if byte land 0xf0 = 0xe0 && i + 2 < n then
          ( ((byte land 0x0f) lsl 12)
            lor ((Char.code reason.[i + 1] land 0x3f) lsl 6)
            lor (Char.code reason.[i + 2] land 0x3f),
            3 )
        else if byte land 0xf8 = 0xf0 && i + 3 < n then
          ( ((byte land 0x07) lsl 18)
            lor ((Char.code reason.[i + 1] land 0x3f) lsl 12)
            lor ((Char.code reason.[i + 2] land 0x3f) lsl 6)
            lor (Char.code reason.[i + 3] land 0x3f),
            4 )
        else (byte, 1)
      in
      if cp < 0x10000 then units := cp :: !units
      else begin
        let offset = cp - 0x10000 in
        (* units accumulate in reverse; push the high
           surrogate first so the final List.rev yields
           high-then-low encode_wide order *)
        units := (0xd800 lor (offset lsr 10)) :: !units;
        units := (0xdc00 lor (offset land 0x3ff)) :: !units
      end;
      go (i + len)
    end
  in
  go 0;
  List.rev !units @ [ 0 ]

type windows_power_facts = {
  power_create_request :
    version:int -> flags:int -> wide_reason:int list -> int option;
  power_set_request : int -> string -> bool;
  power_clear_request : int -> string -> bool;
  close_handle : int -> bool;
  last_os_error : unit -> string;
}

type windows_sleep_inhibitor = {
  mutable windows_request_handle : int option;
}

let windows_sleep_inhibitor_new () =
  { windows_request_handle = None }

(* Match macOS PreventUserIdleSystemSleep: prevent idle
   system sleep without forcing the display to stay on.
   A null/invalid handle and a failed set are distinct
   error wordings; the set-failure arm closes the handle
   before returning. *)
let windows_acquire facts inhibitor =
  match inhibitor.windows_request_handle with
  | Some _ -> []
  | None -> (
      let handle =
        facts.power_create_request
          ~version:power_request_context_version
          ~flags:power_request_context_simple_string
          ~wide_reason:(encode_wide_reason assertion_reason)
      in
      match handle with
      | None | Some (-1) ->
          (* Upstream rejects both a null handle and
             INVALID_HANDLE_VALUE (-1) from PowerCreateRequest. *)
          [ warning
              "Failed to acquire Windows sleep-prevention request"
              [ ( "reason",
                  "PowerCreateRequest failed: "
                  ^ facts.last_os_error () ) ] ]
      | Some handle ->
          if facts.power_set_request handle
               power_request_system_required
          then begin
            inhibitor.windows_request_handle <- Some handle;
            []
          end
          else begin
            let error = facts.last_os_error () in
            ignore (facts.close_handle handle);
            [ warning
                "Failed to acquire Windows sleep-prevention request"
                [ ("reason", "PowerSetRequest failed: " ^ error) ] ]
          end)

(* Drop clears the request then closes the handle, each
   failure logging independently. *)
let windows_release facts inhibitor =
  match inhibitor.windows_request_handle with
  | None -> []
  | Some handle ->
      inhibitor.windows_request_handle <- None;
      let warnings = ref [] in
      if
        not
          (facts.power_clear_request handle
             power_request_system_required)
      then
        warnings :=
          warning "Failed to clear Windows sleep-prevention request"
            [ ("reason", facts.last_os_error ()) ]
          :: !warnings;
      if not (facts.close_handle handle) then
        warnings :=
          warning
            "Failed to close Windows sleep-prevention request handle"
            [ ("reason", facts.last_os_error ()) ]
          :: !warnings;
      List.rev !warnings

let sleep_inhibition_remaining_long_tail =
  [ "real systemd/gnome helper processes and PDEATHSIG \
     delivery (platform capture)";
    "IOKit assertion and Windows power-request syscalls \
     behind the injected facts (platform capture)";
    "tracing warn field rendering byte shape (crate golden)" ]
