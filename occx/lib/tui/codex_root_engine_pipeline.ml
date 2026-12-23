(* Root-engine pipeline, tui-side wiring semantics,
   round 11.  Upstream: codex-rs/tui/src/lib.rs
   run_main -> startup_orchestration -> run_ratatui_app
   -> App::run (app/startup.rs) -> event loop over
   TuiEvent (tui.rs) and AppEvent (app_event.rs),
   drawing through Tui::draw -> sync_update ->
   Terminal::draw_with_size (custom_terminal.rs).
   Occx side: the root engine (occx/lib/codex_engine.ml,
   integrator-owned) orders track body stages --
   round 10: config -> protocol -> cli -> provider ->
   tools -> sandbox -> tui surface conventions ->
   appserver -- and occx/lib/codex_integration.ml
   aliases each track's modules into occx_lib.
   This module transcribes the tui side of that
   wiring: the stage sequence the root must drive,
   the injected-effect boundary (what root supplies,
   what tui returns), the per-iteration event/draw
   semantics, exit/restore ordering, and the alias
   + stage registrations the integrator adds for
   rounds 10-11.  No root file is edited here; the
   registrations below are data for the integrator,
   following the exact pattern of the existing
   Tui_bidi_masking / Tui_paint_exec / Tui_ucd_delta
   aliases and the body10_pipeline stage list.
   ococ reuse (the wiring targets, CONTRACT section
   6): mini/mini_live scrollback+footer+loop,
   tui_notty paint/events/OSC, tui_input editor/
   grapheme kernel, tui_dialog picker, permission.ml
   hybrid Once/Always/Reject popup (already wired in
   occx/lib/codex_permission.ml), tui_util width/
   grapheme engine carried in Codex_buffer_grapheme_diff.
   Reused here: Codex_frame_sync wrapped_frame_plan,
   Codex_paint_exec frame_plan, Codex_terminal frame
   limiter + escape alphabet, Codex_golden_registry
   capture gate.  New-written: pipeline, boundary,
   iteration semantics, registrations. *)

module FS = Codex_frame_sync
module PE = Codex_paint_exec
module GR = Codex_golden_registry

(* ---- where tui sits in the root pipeline ---- *)

(* Round-10 body10_pipeline order, restated with the
   tui position marked.  The root engine consumes
   each track behind its injected-effect boundary in
   upstream order; tui is seventh of eight because
   its surface conventions (url/frame/emoji/bidi)
   are consumed by rendering, which needs config,
   protocol, provider, tools and sandbox semantics
   already resolved, while appserver exec bodies sit
   behind the app the tui drives. *)
type root_stage =
  | Root_config_body
  | Root_protocol_payload_codec
  | Root_cli_live_primitives
  | Root_provider_longtail
  | Root_tools_host_wiring
  | Root_sandbox_platform_exec
  | Root_tui_surface_conventions
  | Root_appserver_exec_body

let root_pipeline =
  [ Root_config_body; Root_protocol_payload_codec;
    Root_cli_live_primitives; Root_provider_longtail;
    Root_tools_host_wiring; Root_sandbox_platform_exec;
    Root_tui_surface_conventions; Root_appserver_exec_body ]

let tui_stage_index =
  let rec go i = function
    | [] -> -1
    | Root_tui_surface_conventions :: _ -> i
    | _ :: rest -> go (i + 1) rest
  in
  go 0 root_pipeline

(* Round-11 tui modules register as one further body
   stage after the round-10 tui stage, same position
   relative to neighbours: golden/emoji/idna/root
   wiring semantics are consumed by the same
   rendering and conformance paths. *)
let proposed_body11_tui_stage = "Tui_golden_registration"

(* Integration aliases the integrator adds, in the
   established Codex_integration pattern
   (module Tui_x = Codex_tui.Codex_x).  Round-10
   aliases already present: Tui_bidi_masking,
   Tui_paint_exec, Tui_ucd_delta.  Missing round-10
   modules and all round-11 modules are proposed
   here so the root surface is complete. *)
let proposed_integration_aliases =
  [ ("Tui_url_whatwg", "Codex_tui.Codex_url_whatwg");
    ("Tui_frame_sync", "Codex_tui.Codex_frame_sync");
    ("Tui_emoji_registry", "Codex_tui.Codex_emoji_registry");
    ("Tui_bidi_conventions", "Codex_tui.Codex_bidi_conventions");
    ("Tui_golden_registry", "Codex_tui.Codex_golden_registry");
    ("Tui_emoji_registration",
     "Codex_tui.Codex_emoji_registration");
    ("Tui_idna_domain_ascii", "Codex_tui.Codex_idna_domain_ascii");
    ("Tui_root_engine_pipeline", "Codex_tui.Codex_root_engine_pipeline") ]

(* ---- startup sequence (lib.rs run_ratatui_app) ---- *)

(* The order upstream actually drives, compressed to
   the stages with tui-visible effects.  Two ordering
   facts matter for wiring: the terminal is entered
   and the startup draft paints before config/session
   resolution finishes (startup_draft.run_until pumps
   draws while futures resolve), and the screen-policy
   switch (alt screen / owned screen) is applied
   inside one sync_update after final config, before
   App::run.  Theme override likewise happens after
   the last possible config reload. *)
type startup_stage =
  | Enter_terminal
    (* raw mode, kitty keyboard, focus tracking,
       bracketed paste; TerminalRestoreGuard armed *)
  | Startup_draft_paint
    (* draft frame visible while bootstrap resolves *)
  | Resolve_config_and_session
    (* config layers, trust, resume picker, onboarding;
       draft redraws via run_until *)
  | Screen_policy_switch
    (* determine_alt_screen_mode + TranscriptMode;
       sync_update { set_alt_screen; set_owned_screen;
       redraw_if_visible } only when changed *)
  | Apply_final_settings
    (* markdown preferences, syntax theme override,
       residency requirement *)
  | App_run
    (* App::run: prepare_owned_screen, app-event
       channel, bootstrap, event loop *)
  | Restore_terminal
    (* restore_silently on every exit path, then
       daemon update task join, statsig finish;
       app_result surfaces last *)

let startup_pipeline =
  [ Enter_terminal; Startup_draft_paint;
    Resolve_config_and_session; Screen_policy_switch;
    Apply_final_settings; App_run; Restore_terminal ]

(* Restore is unconditional: normal exit, fatal
   ExitReason, startup cancellation and panic all
   pass through TerminalRestoreGuard (Drop impl);
   restore errors are reported to stderr with the
   reset hint and never mask the app result. *)
let restore_error_hint =
  "failed to restore terminal. Run `reset` or restart \
   your terminal to recover"

type exit_path =
  | Normal_exit
  | Fatal_exit_reason
  | Startup_cancelled
  | Panic_unwind

let restore_runs_on _path = true

let exit_result_precedence =
  "restore first (silently), join updater, finish \
   statsig, then return app_result; restore error \
   never replaces it"

(* ---- injected-effect boundary ---- *)

(* What root supplies to the tui and what it gets
   back.  Everything effectful crosses here; the
   transcribed tui modules are pure functions over
   these values, which is what makes the golden
   registry's byte expectations well-defined. *)
type injected_effect =
  | Stdin_bytes
    (* raw input; tui parses key/paste/mouse/focus/
       resize (crossterm event stream upstream) *)
  | Stdout_sink
    (* byte sink for paint commands; flush is a
       distinct effect (sync_update error paths) *)
  | Terminal_size_query
  | Clock_ms
    (* frame limiter + heartbeat lifetimes *)
  | App_server_channel
    (* AppEvent out, notifications in; embedded or
       remote target decided by root *)
  | Config_snapshot
    (* final config + local settings after last reload *)
  | Domain_to_ascii_injection
    (* Codex_idna_domain_ascii.adapt of the config track
       implementation, supplied by root *)
  | Clipboard_and_osc52
  | External_editor_spawn
    (* run_with_paused_input: suspend/resume around
       the editor, KeepScreen repaint wrapped *)

let injected_effects =
  [ Stdin_bytes; Stdout_sink; Terminal_size_query; Clock_ms;
    App_server_channel; Config_snapshot;
    Domain_to_ascii_injection; Clipboard_and_osc52;
    External_editor_spawn ]

(* ococ engine behind each effect at wiring time.
   Header-named only, per CONTRACT section 6: no
   dune dependency from codex_tui on the ococ main
   library in transcription rounds. *)
let ococ_engine_for = function
  | Stdin_bytes -> "tui_notty events + tui_input editor kernel"
  | Stdout_sink -> "mini_live paint loop + tui_notty OSC"
  | Terminal_size_query -> "tui_notty winsize"
  | Clock_ms -> "mini_live frame scheduling"
  | App_server_channel -> "root engine (occx_lib), no ococ analogue"
  | Config_snapshot -> "config track, no ococ analogue"
  | Domain_to_ascii_injection ->
      "config track Codex_config_model_provider"
  | Clipboard_and_osc52 -> "tui_notty OSC 52"
  | External_editor_spawn -> "mini suspend/resume"

(* ---- event loop iteration ---- *)

(* TuiEvent (tui.rs) verbatim shape: Key and Paste
   arrive after focus/paste/protocol bookkeeping;
   Resize is separate from Draw so pre-render logic
   can run; Resume is the first repaint after ^Z. *)
type tui_event =
  | Key_event
  | Paste_event of string
  | Mouse_event
  | Resize_event of (int * int)
  | Draw_event
  | Resume_event
  | Focus_gained
  | Focus_lost

(* One loop iteration: drain pending app events and
   app-server notifications, handle at most one
   terminal event, then draw if a frame was
   requested and the frame limiter allows.  Draw
   requests coalesce: many state changes between
   frames produce one paint. *)
type iteration_step =
  | Drain_app_events
  | Drain_app_server_notifications
  | Handle_terminal_event
  | Request_frame_if_dirty
  | Frame_limiter_gate
    (* min interval 8_333_334 ns upstream
       (Codex_terminal.min_frame_interval_ns) *)
  | Draw_wrapped_frame
    (* sync_update { draw_with_size } -- the round-10
       wrapped_frame_plan *)
  | Flush_history_before_draw
    (* pending history lines flush inside the draw,
       before the viewport paint; deferred-clear
       replay wraps separately *)

let iteration_pipeline =
  [ Drain_app_events; Drain_app_server_notifications;
    Handle_terminal_event; Request_frame_if_dirty;
    Flush_history_before_draw; Frame_limiter_gate;
    Draw_wrapped_frame ]

(* Draw decision as a pure predicate over the
   transcribed pieces: dirty state, limiter, and
   event kind.  Resize and Resume always draw
   (geometry may have changed while suspended);
   FocusLost never paints by itself. *)
let should_draw ~dirty ~limiter ~now_ms event =
  match event with
  | Resize_event _ | Resume_event -> true
  | Focus_lost -> false
  | Key_event | Paste_event _ | Mouse_event | Draw_event
  | Focus_gained ->
      dirty && Codex_terminal.should_draw limiter ~now_ms

(* The wrapped frame the root's stdout sink receives:
   round-10 plan, restated as the wiring contract.
   Begin/End markers bracket exactly one
   draw_with_size; flush after End; nesting only via
   the registered reachable paths (draw ->
   enter_alt_screen -> deferred history flush, and
   startup sync closures -> redraw_if_visible ->
   draw), never by the loop itself. *)
let frame_bytes_contract (input : PE.frame_input) =
  FS.wrapped_frame_plan input

let loop_nests_sync_frames = false

(* Approval flow across the boundary: the hybrid
   gate (CONTRACT section 9) -- codex approval
   overlay wording/keybindings over ococ
   permission.ml Once/Always/Reject.  Root supplies
   the AskForApproval + execpolicy decision; tui
   returns the reply; Always amends the session
   prefix rule root-side.  Non-interactive Ask
   rejects without painting. *)
type approval_reply =
  | Approve_once
  | Approve_always
  | Reject

let approval_keybindings = [ ('y', Approve_once);
                             ('a', Approve_always);
                             ('n', Reject) ]
(* plus p/d/esc/n per CONTRACT section 9 overlay
   wording; the full overlay is Codex_approval. *)

(* ---- wiring validation ---- *)

(* A root wiring is well-formed when: tui stage sits
   between sandbox and appserver, startup stages are
   in order with restore last, every injected effect
   has an engine, and no capture-based golden is
   consulted before the hard-rule deadline. *)
let pipeline_order_ok stages expected = stages = expected

let wiring_well_formed ~now_cst =
  tui_stage_index = 6
  && pipeline_order_ok startup_pipeline
       [ Enter_terminal; Startup_draft_paint;
         Resolve_config_and_session; Screen_policy_switch;
         Apply_final_settings; App_run; Restore_terminal ]
  && List.for_all
       (fun e -> ococ_engine_for e <> "")
       injected_effects
  && (GR.capture_allowed ~now_cst
      || List.for_all
           (fun (c : GR.deciding_case) ->
             c.GR.status = GR.Registered_awaiting_capture)
           GR.registry)

(* Remaining root-side work this registration does
   not do, named for the integrator: parameterise
   Codex_url_whatwg.parse with the injected
   domain_to_ascii (Codex_idna_domain_ascii step 1), add
   the proposed aliases + body11 stage, connect
   stdin/stdout/clock effects to mini/notty, and --
   post-hard-rule only -- run the golden registry
   captures.  Login/dialogue flows stay deferred by
   instruction. *)
let integrator_followups =
  [ "parameterise url parse with injected domain_to_ascii";
    "add proposed_integration_aliases to codex_integration.ml";
    "add Tui_golden_registration stage to codex_engine.ml";
    "connect injected effects to mini/notty/permission";
    "post-hard-rule: golden captures per Codex_golden_registry" ]
