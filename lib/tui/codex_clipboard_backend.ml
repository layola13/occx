(* Clipboard backend bodies, round 15: arboard /
   Wayland / X11 execution level.

   Upstream: codex-rs/tui at 52baeae,
   src/clipboard_copy.rs (arboard_copy, ClipboardLease,
   copy_to_clipboard native construction),
   src/clipboard_copy/worker.rs (session-lived worker,
   setup deadline, destinations, PRIMARY deferral,
   read queueing, poll, bounded drop),
   src/clipboard_copy/primary.rs (Linux PRIMARY via
   arboard SetExtLinux/GetExtLinux),
   src/clipboard_copy/wsl.rs (Windows writers,
   read-only setup cache, clip.exe input shape),
   src/terminal_capabilities.rs ClipboardCapabilities::
   detect, and src/terminal_capabilities/primary.rs
   (wl-clipboard-rs primary-selection probe, DISPLAY
   parsing, same-listener credential check).
   Round 14 (Codex_clipboard_editor) transcribed the
   routing decision and OSC 52 construction; this
   module transcribes the backend bodies behind that
   routing as pure state machines over injected
   results and injected clocks.  No clipboard, socket
   or process is touched here.

   ococ reuse (header-named, no dune dep per CONTRACT
   section 6): ococ tui_notty carries OSC emission at
   wiring, mini/mini_live the frame-request loop the
   worker schedules frames on, tui_input paste
   folding, permission.ml the hybrid popup shape for
   copy feedback.  ococ has no arboard/Wayland/X11
   backend, PRIMARY selection, or clipboard worker;
   those are codex surface, new-written.  Reused in
   code: Codex_clipboard_editor copy_status / routing
   vocabulary.  Estimate: 0 lines moved. *)

module CE = Codex_clipboard_editor

(* ---- timing constants (worker.rs / wsl.rs) ---- *)

let setup_timeout_ms = 5_000 (* SETUP_TIMEOUT *)
let setup_timeout_message =
  "clipboard setup timed out; copy abandoned"
let worker_drop_budget_ms = 250
(* ClipboardWorker::drop recv_timeout budget *)
let image_drop_budget_ms = 250 (* image_job.rs, same *)
let wsl_deadline_ms = 5_000
(* copy_to_clipboard wsl_deadline = now + 5s *)
let wsl_clip_discovery_budget_ms = 200
(* clip.exe lookup: deadline.min(now + 200ms) *)
let wsl_clip_write_budget_ms = 1_000
(* clip.exe write: deadline.min(now + 1s) *)
let wsl_native_setup_budget_ms = 1_000
(* wsl::native_clipboard fresh 1s, not the copy deadline *)

(* ---- ClipboardCapabilities::detect ---- *)

type terminal_name =
  | Rex
  | Other_terminal
  (* for_terminal: Rex -> Osc52, everything else
     FallbackOsc52; the full TerminalName alphabet is
     Codex_terminal / terminal-detection track *)

type detect_inputs = {
  vscode_dev_container : bool;
  linux : bool;
  wayland_display_nonempty : bool;
  tmux : bool;
  ssh : bool;
  attachable : bool; (* HERDR_ENV=1 or HC_TERMINAL_ID *)
  terminal : terminal_name;
  display_nonempty : bool;
}

type capabilities = {
  copy_mode : CE.copy_mode;
  forwarded_x11 : bool;
}

(* Precedence is exact: dev container first (Prefer-
   Terminal, native-for-large only on Linux with a
   non-empty WAYLAND_DISPLAY, client_buffer = tmux),
   then tmux ClientBuffer, then ssh/attachable Osc52,
   else per-terminal.  forwarded_x11 is independent:
   ssh AND non-empty DISPLAY. *)
let detect_capabilities i =
  let copy_mode =
    if i.vscode_dev_container then
      CE.Prefer_terminal
        { native_for_large_copies =
            i.linux && i.wayland_display_nonempty;
          client_buffer = i.tmux }
    else if i.tmux then CE.Client_buffer
    else if i.ssh || i.attachable then CE.Osc52
    else
      match i.terminal with
      | Rex -> CE.Osc52
      | Other_terminal -> CE.Fallback_osc52
  in
  { copy_mode; forwarded_x11 = i.ssh && i.display_nonempty }

(* Osc52Target::detect: tmux transport beats screen. *)
type osc52_target = Direct | Escaped_dcs | Chunked_dcs

let detect_osc52_target ~tmux_transport ~screen_active =
  if tmux_transport then Escaped_dcs
  else if screen_active then Chunked_dcs
  else Direct

(* ---- native construction (copy_to_clipboard) ---- *)

type platform =
  | Linux
  | Openbsd
  | Macos
  | Windows
  | Android
  | Other_unix

(* The arboard handle is constructed eagerly, before
   begin_delivery, only when uses_native && not WSL:
   on WSL even initialization can block forever, so
   construction is deferred into wsl::native_clipboard
   with its own 1s read-only-setup budget.  Android
   has no arboard at all. *)
type native_construction =
  | Eager_arboard
  | Deferred_wsl_native
  | Android_unavailable

let native_construction ~platform env text =
  match platform with
  | Android -> Android_unavailable
  | _ ->
      if CE.uses_native env text && not env.CE.wsl_session
      then Eager_arboard
      else Deferred_wsl_native

let android_native_error = "native clipboard unavailable on Android"

(* begin_delivery is called after construction but
   before routing: either a setup success or failure
   could otherwise start a write long after the user
   abandoned the request. *)
type copy_entry_step =
  | Detect_capabilities
  | Construct_native_maybe
  | Begin_delivery_gate
  | Route_copy

let copy_entry_order =
  [ Detect_capabilities; Construct_native_maybe;
    Begin_delivery_gate; Route_copy ]

(* arboard_copy: HTML first with plain-text alt, any
   HTML error falls back to set_text; the fallback's
   error is the reported one, wrapped once.  A lease
   is retained only on Linux/OpenBSD, where X11 and
   some Wayland compositors need the owner process to
   serve paste requests. *)
type arboard_result =
  | Html_set
  | Html_failed_text_set
  | Set_failed of string

let arboard_copy ~platform ~html result =
  let _html_was_offered = html <> None in
  match result with
  | Html_set | Html_failed_text_set ->
      Ok
        (match platform with
         | Linux | Openbsd -> Some `Lease
         | Macos | Windows | Android | Other_unix -> None)
  | Set_failed e ->
      Error ("failed to set clipboard text: " ^ e)

let html_attempted = function Some _ -> true | None -> false

(* ClipboardLease shape per platform: a retained
   arboard::Clipboard on Linux/OpenBSD, an empty
   struct elsewhere; test() carries None. *)
let lease_retains_handle = function
  | Linux | Openbsd -> true
  | Macos | Windows | Android | Other_unix -> false

(* ---- PRIMARY detection (terminal_capabilities/
        primary.rs, wl-clipboard-rs) ---- *)

type paste_owner = Terminal_owned | Local_owned

type primary_detect_inputs = {
  ssh : bool;
  tmux : bool;
  wsl : bool;
  paste_owner : paste_owner;
  wayland_socket_inherited : bool;
  display : string option;
  wayland_display : string option;
}

(* detect_primary_selection returns a shared
   AtomicBool.  The gates return constant false:
   never forward PRIMARY over SSH, tmux or WSL, never
   when the terminal owns paste, and never consume an
   inherited WAYLAND_SOCKET.  With no WAYLAND_DISPLAY
   the answer is synchronous: DISPLAY present (even
   empty -- var_os presence, not non-emptiness).
   With Wayland, false is published immediately and a
   detached thread stores the probe result Relaxed;
   input never blocks on the compositor. *)
type primary_detection =
  | Constant_false
  | Synchronous of bool
  | Async_probe_pending_false

let detect_primary i =
  if
    i.ssh || i.tmux || i.wsl
    || i.paste_owner = Terminal_owned
    || i.wayland_socket_inherited
  then Constant_false
  else
    match i.wayland_display with
    | None -> Synchronous (i.display <> None)
    | Some _ -> Async_probe_pending_false

(* DISPLAY parsing inside wayland_primary_available:
   rsplit at the last ':', host must be "" or "unix/"
   (remote X11 addresses are rejected because arboard
   may retry X11 on a later Wayland failure), then
   the display number is the part before the first
   '.' parsed as u16.  Non-UTF8 DISPLAY yields None. *)
let parse_display_number display =
  let n = String.length display in
  let rec last_colon i =
    if i < 0 then None
    else if display.[i] = ':' then Some i
    else last_colon (i - 1)
  in
  match last_colon (n - 1) with
  | None -> None
  | Some i ->
      let host = String.sub display 0 i in
      if host <> "" && host <> "unix/" then None
      else
        let suffix = String.sub display (i + 1) (n - i - 1) in
        let num =
          match String.index_opt suffix '.' with
          | Some d -> String.sub suffix 0 d
          | None -> suffix
        in
        if num = "" then None
        else
          match int_of_string_opt num with
          | Some v when v >= 0 && v <= 65_535 -> Some v
          | _ -> None

type primary_probe =
  | Probe_supported of bool
  | Probe_missing_protocol
  | Probe_other_error
(* wl_clipboard_rs PrimarySelectionCheckError:
   MissingProtocol is distinguished; every other
   error (NoSeats, connection, ...) is false *)

(* wayland_primary_available, decision for decision:
   Ok(supported) requires supported AND (no DISPLAY
   OR a local display number); MissingProtocol falls
   back to the XWayland same-listener check, which
   needs a number; any other error is false and the
   same-session check is not consulted. *)
let wayland_primary_available ~probe ~display ~same_session =
  let number =
    match display with
    | None -> None
    | Some d -> parse_display_number d
  in
  match probe with
  | Probe_supported supported ->
      supported && (display = None || number <> None)
  | Probe_missing_protocol -> (
      match number with
      | Some n -> same_session n
      | None -> false)
  | Probe_other_error -> false

(* same_listener: relative WAYLAND_DISPLAY resolves
   under XDG_RUNTIME_DIR (absent -> None); connect to
   the compositor, then to X11 preferring the
   abstract socket /tmp/.X11-unix/X{n} over the
   filesystem socket (x11rb's preference); compare
   SO_PEERCRED of both.  A peer outside our PID
   namespace reports pid 0 and can never match:
   pid must be > 0 and credentials equal.  Every
   failure is None, read as false by the caller. *)
type peer_credentials = { pid : int; uid : int; gid : int }

let same_listener_verdict ~compositor ~x11 =
  match (compositor, x11) with
  | Some c, Some x -> Some (c.pid > 0 && c = x)
  | _ -> None

let x11_socket_path number =
  Printf.sprintf "/tmp/.X11-unix/X%d" number

let wayland_socket_path ~xdg_runtime_dir wayland =
  if String.length wayland > 0 && wayland.[0] = '/' then
    Some wayland
  else
    match xdg_runtime_dir with
    | Some dir -> Some (dir ^ "/" ^ wayland)
    | None -> None

(* ---- PRIMARY copy/read (clipboard_copy/primary.rs) ---- *)

(* Linux: construct arboard first, then begin_delivery,
   then set().clipboard(Primary).text.  Construction
   failure is reported bare; set failure is prefixed
   "primary selection: ".  Success always carries a
   native lease.  Non-Linux: constant error, and
   begin_delivery is never called. *)
type primary_copy_step =
  | Construct_arboard
  | Begin_delivery
  | Set_primary_text
  | Store_primary_lease

let primary_copy_order ~platform =
  match platform with
  | Linux ->
      [ Construct_arboard; Begin_delivery; Set_primary_text;
        Store_primary_lease ]
  | _ -> []

let primary_unavailable_error = "X11 primary selection unavailable"

let primary_set_error e = "primary selection: " ^ e

(* PRIMARY read goes through the same native_result
   validation as CLIPBOARD text (paste body module):
   ContentNotAvailable is empty text, other arboard
   errors are the generic unavailable wording. *)

(* ---- worker: setup phase (worker.rs CopySetup) ---- *)

type setup_phase =
  | Pending of int (* deadline ms *)
  | Delivering
  | Abandoned

(* timed_out: Pending past deadline flips to
   Abandoned (sticky); Delivering never times out --
   once delivery starts it must finish. *)
let setup_timed_out ~now = function
  | Pending deadline when now >= deadline -> (Abandoned, true)
  | Abandoned -> (Abandoned, true)
  | phase -> (phase, false)

(* begin_delivery, under the phase mutex: timeout
   first, then owner-scope liveness (only while
   Pending; a dropped selection scope aborts with
   its own wording), else Delivering.  Poisoned
   mutex is recovered, never propagated. *)
let begin_delivery ~now ~owner_alive phase =
  let phase, timed_out = setup_timed_out ~now phase in
  if timed_out then Error setup_timeout_message
  else if
    (match phase with Pending _ -> true | _ -> false)
    && not owner_alive
  then Error "selection ended before clipboard delivery"
  else Ok Delivering

(* CopySetup::timed_out (UI poll side) re-arms the
   frame schedule at the deadline after every poll
   while Pending, because earlier draws consume
   scheduled frames. *)
let poll_rearm_ms ~now = function
  | Pending deadline -> Some (max 0 (deadline - now))
  | Delivering | Abandoned -> None

(* ---- worker: destinations ---- *)

type copy_destination =
  | Clipboard
  | Primary
  | Clipboard_and_primary of string
(* the Arc<str> is the plain text for PRIMARY when
   the CLIPBOARD payload differs (Markdown) *)

let primary_text destination text =
  match destination with
  | Clipboard -> None
  | Primary -> Some text
  | Clipboard_and_primary plain -> Some plain

type paste_source = Paste_clipboard | Paste_primary

(* ---- worker: UI-side state machine ---- *)

type worker_state = {
  busy_copy : bool; (* pending.is_some() *)
  busy_read : bool;
  (* pending_read with response channel started *)
  busy_image : bool; (* images.is_reading() *)
  next_id : int;
  completed : (int * (CE.copy_status, string) result) option;
  deferred_primary : (string * bool) option;
  (* text, owner scope alive *)
  pending_read : paste_source option;
}

let worker_idle =
  { busy_copy = false; busy_read = false; busy_image = false;
    next_id = 0; completed = None; deferred_primary = None;
    pending_read = None }

let is_busy w = w.busy_image || w.busy_copy || w.busy_read

(* copy_to: busy is a status, not an error, and is
   checked before emptiness; empty text errors
   before the worker is even started; ids increment
   before send, so a send failure consumes an id;
   the last completion is retained while a newer
   request runs; a frame is scheduled at the setup
   timeout. *)
type copy_admission =
  | Admit_pending of int
  | Admit_busy
  | Admit_empty_error
  | Admit_send_error of string

let empty_copy_error =
  "nothing to copy: the selected content is empty"

let admit_copy w ~text ~send_ok =
  if is_busy w then (w, Admit_busy)
  else if text = "" then (w, Admit_empty_error)
  else
    let id = w.next_id + 1 in
    if not send_ok then
      ( { w with next_id = id },
        Admit_send_error "clipboard worker stopped" )
    else
      ( { w with next_id = id; busy_copy = true },
        Admit_pending id )

(* select(): the deferred PRIMARY slot is cleared
   before every attempt; on Busy only PRIMARY is
   retained (never defer a CLIPBOARD copy), keyed to
   the fresh owner scope. *)
let select_admission w ~text ~destination ~send_ok =
  let w = { w with deferred_primary = None } in
  let primary = primary_text destination text in
  let w, admission = admit_copy w ~text ~send_ok in
  match (admission, primary) with
  | Admit_busy, Some p ->
      ({ w with deferred_primary = Some (p, true) }, admission)
  | _ -> (w, admission)

(* read_text admission: one pending read total;
   CLIPBOARD never queues behind anything, PRIMARY
   may wait behind its own publication (busy worker
   or a deferred primary).  The 5s budget starts at
   admission, not at start_read. *)
type read_admission = Read_started | Read_waiting | Read_refused

let admit_read w source =
  if w.pending_read <> None then (w, Read_refused)
  else if source = Paste_clipboard && is_busy w then
    (w, Read_refused)
  else
    let wait =
      is_busy w
      || (source = Paste_primary && w.deferred_primary <> None)
    in
    let w =
      { w with pending_read = Some source;
               busy_read = not wait }
    in
    (w, if wait then Read_waiting else Read_started)

(* advance(): only at an idle draw boundary, after
   owner validation.  Order: drop a dead-owner read,
   publish deferred PRIMARY (PlainText, Primary
   destination) if its owner lives, then start the
   waiting read if still idle; a start failure is
   delivered as the read result, not dropped.
   Polling a completion before a key must never
   preempt that key with an automatic copy -- that
   is why this is not part of poll. *)
type advance_action =
  | Advance_none_busy
  | Drop_dead_read
  | Publish_deferred_primary of string
  | Start_waiting_read
  | Deliver_read_start_error of string

let advance_plan w ~read_owner_alive ~start_read_ok =
  if is_busy w then [ Advance_none_busy ]
  else
    let drop =
      if w.pending_read <> None && not read_owner_alive then
        [ Drop_dead_read ]
      else []
    in
    let publish, busy_after =
      match w.deferred_primary with
      | Some (text, true) -> ([ Publish_deferred_primary text ], true)
      | _ -> ([], false)
    in
    let start =
      if
        (not busy_after) && w.pending_read <> None
        && read_owner_alive
      then
        if start_read_ok then [ Start_waiting_read ]
        else
          [ Deliver_read_start_error "clipboard worker stopped" ]
      else []
    in
    drop @ publish @ start

(* take_text_result: the original deadline follows
   the read until consumption; a dead owner yields
   None (result discarded), an expired deadline
   replaces even a successful result. *)
let take_text_result ~owner_alive ~now ~deadline result =
  if not owner_alive then None
  else if now >= deadline then
    Some (Error "clipboard read timed out")
  else Some result

(* ---- worker: thread-side loop ---- *)

type worker_request =
  | Warm_text_reader
  | Copy_request of copy_destination
  | Read_request of paste_source

(* Thread body: one session-lived thread named
   "clipboard-copy"; the text reader is a LazyCell
   forced by WarmTextReader or first CLIPBOARD read;
   CLIPBOARD and PRIMARY leases are separate slots --
   an ordinary copy must not relinquish PRIMARY or
   vice versa.  PRIMARY is attempted first; for a
   Primary-only destination its result is the whole
   outcome, reported Unconfirmed(None) so the
   CLIPBOARD lease slot is untouched; for combined
   destinations an unavailable PRIMARY must not
   break the configured CLIPBOARD copy, and its
   error is discarded.  Reads answer on their own
   channel and schedule a frame.  On channel close,
   leases drop before the response channel closes
   (Linux/OpenBSD) so clipboard-manager handoff
   finishes before disconnect is observable. *)
type thread_outcome =
  | Warm_only
  | Primary_only_unconfirmed
  | Clipboard_copy_runs
  | Read_answered

let thread_request_outcome = function
  | Warm_text_reader -> Warm_only
  | Copy_request Primary -> Primary_only_unconfirmed
  | Copy_request (Clipboard | Clipboard_and_primary _) ->
      Clipboard_copy_runs
  | Read_request _ -> Read_answered

let worker_thread_name = "clipboard-copy"
let lease_slots_separate = true
let leases_drop_before_disconnect = function
  | Linux | Openbsd -> true
  | _ -> false

(* Backend::send on NotStarted or a dead thread is
   the same wording; ensure_started spawns lazily
   and a spawn failure is wrapped once. *)
let worker_stopped_error = "clipboard worker stopped"
let worker_spawn_error e =
  "could not start clipboard worker: " ^ e

(* poll(): read side first, then copy side.  A read
   whose owner died or whose deadline passed is
   expired: its late result is drained and
   discarded, never delivered; expiry itself
   delivers the timeout error once.  A disconnected
   read channel delivers worker-stopped.  Copy side:
   setup timeout completes the request (not the
   blocked worker) with the timeout wording; the
   eventual response is drained without replacing
   the failure or emitting terminal output.  OSC 52
   terminal sequence is written by the UI at poll
   time; its failure only replaces a non-Confirmed
   result. *)
type poll_copy_event =
  | Poll_setup_timed_out
  | Poll_response of (CE.copy_status, string) result
  | Poll_disconnected
  | Poll_empty

let poll_copy ~already_completed event =
  match event with
  | Poll_setup_timed_out when not already_completed ->
      Some (Error setup_timeout_message)
  | Poll_response _ when already_completed ->
      None (* drained, failure stands *)
  | Poll_response result -> Some result
  | Poll_disconnected when not already_completed ->
      Some (Error worker_stopped_error)
  | Poll_disconnected | Poll_setup_timed_out | Poll_empty ->
      None

let osc52_write_failure ~result ~osc_error =
  match result with
  | Ok CE.Confirmed -> result
  | _ -> Error osc_error

(* Drop: backend is set NotStarted first (closing
   the request channel), then responses are drained
   for at most 250ms; a queued result does not mean
   lease handoff finished -- only disconnection
   follows cleanup, including unpolled copies.  Even
   dropping a native clipboard can stall on X11, so
   the wait is bounded and abandonment is silent. *)
let drop_drain_budget_ms = worker_drop_budget_ms
let drop_waits_for_disconnect_not_result = true

(* ---- WSL Windows writers (wsl.rs) ---- *)

(* clip_input: clip.exe only for single-line graphic
   ASCII plus space/tab.  It normalizes newlines and
   guesses UTF-16 for some even-length ASCII, so an
   even byte count gets a trailing NUL appended
   (which does not enter the clipboard); odd counts
   are borrowed unchanged.  Empty text is graphic-
   vacuously and even, so it becomes "\0" -- but
   empty copies are rejected upstream in routing. *)
let clip_input text =
  let ok =
    let rec go i =
      i >= String.length text
      || (let c = text.[i] in
          ((c >= '!' && c <= '~') || c = ' ' || c = '\t')
          && go (i + 1))
    in
    go 0
  in
  if not ok then None
  else if String.length text mod 2 = 0 then Some (text ^ "\000")
  else Some text

(* Writer precedence: an installed Linux adapter
   named powershell.exe beats both Windows writers
   and clip.exe discovery is skipped entirely when
   an adapter exists; otherwise clip.exe (when the
   input shape allows) with a 1s sub-deadline, then
   built-in PowerShell discovered lazily only on
   clip failure/absence.  Combined error wording is
   "clip; powershell", clip error first. *)
type wsl_writer =
  | Linux_adapter_powershell
  | Clip_exe
  | Builtin_powershell

let wsl_writer_plan ~adapter ~clip ~text =
  if adapter then [ Linux_adapter_powershell ]
  else
    (if clip && clip_input text <> None then [ Clip_exe ]
     else [])
    @ [ Builtin_powershell ]

let powershell_args =
  [ "-NoProfile"; "-Command";
    "[Console]::InputEncoding = \
     [System.Text.Encoding]::UTF8; \
     $ErrorActionPreference = 'Stop'; $text = \
     [Console]::In.ReadToEnd(); Set-Clipboard -Value $text" ]
(* exact released signature: trusted adapters may
   match it verbatim *)

let writer_error ~name = function
  | `Spawn_or_io e -> name ^ ": " ^ e
  | `Exited status ->
      Printf.sprintf "%s exited with status %s" name status

(* read_only_setup: at most one outstanding task of
   each kind (SETUP / CLIP / POWERSHELL / NATIVE
   statics), spawned on a "wsl-clipboard-setup"
   thread; the caller waits only until its deadline
   and a timeout leaves the task cached for reuse
   by the next caller, while any completed result
   (success or failure) clears the slot.  Neither
   task may capture text or write a clipboard.
   An already-expired deadline fails before the
   slot is even inspected. *)
type setup_cache_state = Cache_empty | Cache_pending | Cache_done

let read_only_setup_step ~now ~deadline state =
  if now >= deadline then `Expired_before_lookup
  else
    match state with
    | Cache_empty -> `Spawn_and_wait
    | Cache_pending -> `Wait_on_existing
    | Cache_done -> `Take_and_clear

let setup_cache_after = function
  | `Timeout -> Cache_pending
  | `Completed _ -> Cache_done

let wsl_setup_thread_name = "wsl-clipboard-setup"
let clipboard_setup_timed_out = "clipboard setup timed out"

(* write_command: process group 0, piped stdin,
   null stdout/stderr (clipboard contents must not
   leak through PowerShell errors, nor block on a
   full stderr pipe), kill_on_drop.  Deadline is
   checked before spawn and again after a possibly
   stalled spawn; the whole write+wait races the
   deadline, and any error path reaps via
   stop_wsl_helper before returning -- the worker
   is never released while a writer can still run. *)
type write_command_step =
  | Check_deadline_pre_spawn
  | Spawn_process_group
  | Check_deadline_post_spawn
  | Write_stdin_all
  | Close_stdin
  | Wait_exit
  | Reap_on_error

let write_command_order =
  [ Check_deadline_pre_spawn; Spawn_process_group;
    Check_deadline_post_spawn; Write_stdin_all; Close_stdin;
    Wait_exit; Reap_on_error ]

let wsl_writer_timed_out = "Windows clipboard writer timed out"
let wsl_unavailable_error =
  "Windows clipboard unavailable on this platform"
let wsl_native_unavailable_error =
  "WSL native clipboard unavailable on this platform"

(* ---- corners ---- *)

let corner_detect =
  let base =
    { vscode_dev_container = false; linux = true;
      wayland_display_nonempty = false; tmux = false;
      ssh = false; attachable = false;
      terminal = Other_terminal; display_nonempty = false }
  in
  (detect_capabilities base).copy_mode = CE.Fallback_osc52
  && (detect_capabilities { base with terminal = Rex }).copy_mode
     = CE.Osc52
  && (detect_capabilities { base with tmux = true; ssh = true })
       .copy_mode
     = CE.Client_buffer
  && (detect_capabilities
        { base with vscode_dev_container = true; tmux = true;
                    wayland_display_nonempty = true })
       .copy_mode
     = CE.Prefer_terminal
         { native_for_large_copies = true; client_buffer = true }
  && (detect_capabilities
        { base with vscode_dev_container = true; linux = false;
                    wayland_display_nonempty = true })
       .copy_mode
     = CE.Prefer_terminal
         { native_for_large_copies = false; client_buffer = false }
  && (detect_capabilities
        { base with ssh = true; display_nonempty = true })
       .forwarded_x11
  && not
       (detect_capabilities { base with display_nonempty = true })
         .forwarded_x11

let corner_display_parse =
  parse_display_number ":0" = Some 0
  && parse_display_number "unix/:1.0" = Some 1
  && parse_display_number "host:0" = None
  && parse_display_number ":65535" = Some 65_535
  && parse_display_number ":65536" = None
  && parse_display_number ":" = None
  && parse_display_number "0" = None
  && parse_display_number ":0:1" = None
(* rsplit host is ":0", not "" *)

let corner_primary_available =
  wayland_primary_available ~probe:(Probe_supported true)
    ~display:None ~same_session:(fun _ -> false)
  && not
       (wayland_primary_available ~probe:(Probe_supported true)
          ~display:(Some "host:0") ~same_session:(fun _ -> true))
  && wayland_primary_available ~probe:Probe_missing_protocol
       ~display:(Some ":2") ~same_session:(fun n -> n = 2)
  && not
       (wayland_primary_available ~probe:Probe_missing_protocol
          ~display:None ~same_session:(fun _ -> true))
  && not
       (wayland_primary_available ~probe:Probe_other_error
          ~display:(Some ":0") ~same_session:(fun _ -> true))

let corner_clip_input =
  clip_input "ab" = Some "ab\000"
  && clip_input "abc" = Some "abc"
  && clip_input "a b\tc" = Some "a b\tc"
  && clip_input "a\nb" = None
  && clip_input "héllo" = None
  && clip_input "" = Some "\000"

let corner_setup =
  begin_delivery ~now:10 ~owner_alive:true (Pending 10)
  = Error setup_timeout_message
  && begin_delivery ~now:9 ~owner_alive:false (Pending 10)
     = Error "selection ended before clipboard delivery"
  && begin_delivery ~now:99 ~owner_alive:false Delivering
     = Ok Delivering
  && setup_timed_out ~now:0 Abandoned = (Abandoned, true)

let corner_worker_admission =
  let w, a = admit_copy worker_idle ~text:"" ~send_ok:true in
  a = Admit_empty_error && w.next_id = 0
  && (let w, a =
        admit_copy { worker_idle with busy_image = true }
          ~text:"" ~send_ok:true
      in
      a = Admit_busy && w.next_id = 0)
  && (let w, a = admit_copy worker_idle ~text:"x" ~send_ok:false in
      a = Admit_send_error worker_stopped_error && w.next_id = 1)
  && (let _, a = admit_read worker_idle Paste_clipboard in
      a = Read_started)
  && (let _, a =
        admit_read { worker_idle with busy_copy = true }
          Paste_primary
      in
      a = Read_waiting)
  && (let _, a =
        admit_read { worker_idle with busy_copy = true }
          Paste_clipboard
      in
      a = Read_refused)

(* ---- deciding goldens (registered, not run) ---- *)

type golden_case = {
  id : string;
  source : string;
  probe : string;
  pinned : string;
  alternative : string;
}

let golden_cases =
  [ { id = "clipboard-wayland-primary-protocol";
      source = "oracle pty / live Wayland compositor";
      probe =
        "compositor without primary-selection protocol, \
         XWayland same listener vs different listener";
      pinned =
        "MissingProtocol falls back to same-listener \
         credential equality; pid 0 never matches";
      alternative =
        "protocol absence read as unsupported outright" };
    { id = "clipboard-arboard-x11-lease-handoff";
      source = "oracle pty frame + X11 selection owner";
      probe =
        "copy, exit UI, paste from another X11 client \
         within and after the 250ms drop drain";
      pinned =
        "lease retained on worker; drop waits for \
         disconnect, bounded 250ms, then abandons";
      alternative = "lease dropped with the copy call" };
    { id = "clipboard-worker-setup-timeout-drain";
      source = "upstream worker_tests / oracle pty";
      probe = "native setup blocked past 5s, then completes";
      pinned =
        "timeout wording stands, late response drained, \
         no terminal sequence emitted";
      alternative = "late success replaces the timeout" };
    { id = "clipboard-wsl-clip-exe-utf16-guess";
      source = "WSL oracle / upstream wsl_tests";
      probe = "even-length graphic ASCII via clip.exe";
      pinned = "trailing NUL forces OEM text, not in clipboard";
      alternative = "even ASCII guessed UTF-16, garbled paste" };
    { id = "clipboard-primary-never-forwarded";
      source = "oracle pty over ssh/tmux";
      probe = "selection copy with ssh or tmux session";
      pinned = "PRIMARY detection constant false, no forwarding";
      alternative = "PRIMARY forwarded like CLIPBOARD" } ]

let golden_ids_unique =
  let ids = List.map (fun c -> c.id) golden_cases in
  List.length ids = List.length (List.sort_uniq compare ids)
