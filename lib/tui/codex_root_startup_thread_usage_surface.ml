(* Root startup, thread and usage surface.  Upstream:
   managed_new_thread_defaults.rs,
   managed_worktree_tools.rs, permission_discovery.rs,
   reactive.rs, screen_reader_windows.rs, security_setup.rs,
   session_lock.rs, session_logs.rs, shortcut_help.rs,
   sidebar_file.rs, sidebar_image.rs, slash_command.rs,
   slash_command_settings.rs, startup_draft_handoff.rs,
   startup_draft_input.rs, startup_draft_layout.rs,
   startup_preflight.rs, startup_presentation.rs,
   statusline_metrics.rs, subscription.rs, system_motion.rs,
   terminal_size_telemetry.rs, terminal_title.rs,
   terminal_visualization_instructions.rs non-test bodies
   at 52baeae.  Host effects are explicit plans; wording
   follows upstream.  ococ overlap: tui_input/mini shapes
   registered only; no replacement. *)

(* Upstream declarations transcribed:
   apply_managed_new_thread_defaults, StatusArguments,
   discovery_error, RETAINED_READS, FRESH_FOR,
   narrator_running, process_session, from_auth, Activation,
   file_fields, LogGuard, COLUMN_GAP, VIEWERS, SidebarImage,
   supported_format, DuringTask, ModelSpeeds, Names,
   with_picker, handle_startup_draft_key, OwnedStartupLayout,
   should_delay_startup_composer_for_first_login,
   StartupPresentation, StatuslineMetrics, with_env,
   SubscriptionDisplay, SYSTEM_MOTION, LaunchTags,
   TitleEncoding, clear_terminal_title,
   TERMINAL_VISUALIZATION_INSTRUCTIONS,
   with_terminal_visualization_instructions *)

(* ---- managed_new_thread_defaults.rs ---- *)

(* Managed values are defaults, not enforcement: explicit
   launch choices (dedicated flags, -c settings, selected
   profiles) win.  Model and reasoning effort are a
   compatibility-sensitive pair, so overriding either opts
   out of both; service tier is independent. *)
let apply_managed_new_thread_defaults_plan ~has_defaults
    ~explicit_model ~explicit_effort ~explicit_tier =
  if not has_defaults then `Return
  else
    `Apply
      (not (explicit_model || explicit_effort), not explicit_tier)

(* ---- managed_worktree_tools.rs ---- *)

(* camelCase, unknown fields denied. *)
type managed_worktree_status_arguments = {
  mwsa_operation_id : string;
}

(* ---- permission_discovery.rs ---- *)

(* -32601, or -32600 naming permissionProfile/list,
   configRequirements/read or config/read, means the server
   lacks permission discovery; anything else is a load
   failure carrying the error. *)
let permission_discovery_error ~code ~message ~error =
  if
    code = -32601
    || (code = -32600
        && List.exists
             (fun needle ->
               let rec contains i =
                 i + String.length needle <= String.length message
                 && (String.sub message i (String.length needle)
                     = needle
                     || contains (i + 1))
               in
               contains 0)
             [ "permissionProfile/list"; "configRequirements/read";
               "config/read" ])
  then
    "This server does not support permission discovery. \
     Upgrade the Codex server to use this menu."
  else "Failed to load permissions: " ^ error

(* ---- reactive.rs ---- *)

let reactive_retained_reads = 8

let reactive_fresh_for_secs = 15

(* ---- screen_reader_windows.rs ---- *)

(* Narrator is running when a Narrator.exe process (case-
   insensitive) shares the current session; an inaccessible
   match makes the answer unknown rather than false, as do
   a missing own session or snapshot. *)
let narrator_running_plan ~own_session ~snapshot_ok
    ~same_session_match ~inaccessible_match =
  if (not own_session) || not snapshot_ok then None
  else if same_session_match then Some true
  else if inaccessible_match then None
  else Some false

(* ProcessIdToSessionId success yields the session id. *)
let process_session_plan ~ok ~session =
  if ok then Some session else None

(* ---- security_setup.rs ---- *)

(* Identity exists only with both account and ChatGPT user
   ids present. *)
let security_setup_from_auth_plan ~account ~user =
  match (account, user) with
  | Some account, Some user -> Some (account, user)
  | _ -> None

(* ---- session_lock.rs ---- *)

(* Activation = Pin<Box<dyn Future<Output = Result<()>> +
   Send>>. *)
type session_lock_activation = unit -> (unit, string) result

(* ---- session_logs.rs ---- *)

(* File fields start as an empty default visitor over the
   writer. *)
let session_log_file_fields_plan = `Empty_default_visitor

type log_guard = {
  lg_sender : string option;
  lg_finished : string;
}

(* ---- shortcut_help.rs ---- *)

let shortcut_help_column_gap = 4

(* ---- sidebar_file.rs ---- *)

let sidebar_file_viewers =
  [ "/System/Applications/Preview.app";
    "/System/Applications/TextEdit.app";
    "/System/Applications/QuickTime Player.app";
    "/System/Applications/Music.app"; "/Applications/VLC.app";
    "/Applications/IINA.app";
    "/Applications/Visual Studio Code.app";
    "/Applications/Xcode.app"; "/Applications/Pages.app";
    "/Applications/Numbers.app"; "/Applications/Keynote.app";
    "/Applications/Microsoft Word.app";
    "/Applications/Microsoft Excel.app";
    "/Applications/Microsoft PowerPoint.app" ]

(* ---- sidebar_image.rs ---- *)

type sidebar_image = {
  si_label : string;
  si_source_size : int * int;
  si_raster : string;
  si_fitted : string option;
}

let sidebar_image_supported_format = function
  | "Png" | "Jpeg" | "Gif" | "WebP" -> true
  | _ -> false

(* ---- slash_command.rs ---- *)

type during_task = Run | Queue | Disable

(* ---- slash_command_settings.rs ---- *)

(* Advertised speed IDs by model argument; None identifies
   the current model.  Names = &'static [&'static str]. *)
type model_speeds = (string option * string list) list

type slash_setting_names = string list

(* ---- startup_draft_handoff.rs ---- *)

(* StartupDraft::with_picker delegates to its pump.  The
   pump keeps the draft event stream active until the
   picker can discard its own typeahead: flush pending
   events and pause for the Picker handoff, retrying
   WouldBlock every 50ms up to 30s (an unterminated frame
   can swallow even Ctrl+C; an opened picker is never
   timed out or retried), then cancel chord matching and
   run the picker with paused input. *)
let startup_draft_with_picker_plan =
  (30, 50,
   "Timed out waiting for terminal input to finish. Restart \
    Codex and paste after startup.",
   `Flush_pause_retry_cancel_chords_run_paused)

(* ---- startup_draft_input.rs ---- *)

(* Flush due paste-burst first.  Releases, unsafe bare
   Enter, Tab/BackTab and startup composer actions are
   ignored; Ctrl/Alt-R/V are ignored; a Ctrl-C/D press
   flushes the burst, interrupts when the composer is
   empty, and Ctrl-C otherwise goes to on_ctrl_c. *)
let handle_startup_draft_key_plan ~release ~bare_enter
    ~safe_editor_key ~tab ~composer_action ~ctrl_alt_rv
    ~ctrl_c ~ctrl_d ~composer_empty =
  if
    release || (bare_enter && not safe_editor_key) || tab
    || composer_action || ctrl_alt_rv
  then `Ignore
  else if (ctrl_c || ctrl_d) && composer_empty then
    `Flush_interrupt_cancelled
  else if ctrl_c then `Flush_on_ctrl_c
  else `Handle_key

(* ---- startup_draft_layout.rs ---- *)

type owned_startup_layout = {
  osl_pump : string;
  osl_bottom : string;
  osl_next_frame : float option ref;
}

(* ---- startup_preflight.rs ---- *)

(* Hide the composer when the default file-backed account
   cannot already be authenticated: any access-token /
   federation / identity-token environment credential, an
   existing or unreadable system config, a non-directory
   codex home, or an existing auth.json/config.toml/
   environments.toml (keyring storage need not create
   auth.json) keeps it visible. *)
let should_delay_startup_composer_plan ~env_credential
    ~system_config_absent ~home_is_dir ~state_file_absent =
  (not env_credential) && system_config_absent && home_is_dir
  && state_file_absent

let startup_preflight_state_files =
  [ "auth.json"; "config.toml"; "environments.toml" ]

(* ---- startup_presentation.rs ---- *)

(* Screen policy and the already-loaded bootstrap
   configuration for this exact loading context. *)
type startup_presentation = {
  sp_bootstrap_config : string;
  sp_config_cwd : string option;
  sp_screen : string;
  sp_local_settings : string;
}

(* ---- statusline_metrics.rs ---- *)

type statusline_metrics = {
  sm_first_prompt_recorded : bool;
  sm_collector : string option;
  sm_analytics_enabled : bool;
}

(* The exporter captures resource attributes and headers at
   launch; custom values may identify the installation and
   belong only in an explicitly configured collector.
   Statsig is eligible only in the default environment with
   a bounded originator and no OTEL resource/header env;
   gateway/OTLP exporters are eligible, none is not.
   Analytics is on unless explicitly false. *)
let statusline_metrics_with_env_plan ~exporter
    ~default_environment ~originator_bounded ~otel_env_empty
    ~analytics_enabled =
  let eligible =
    match exporter with
    | "None" -> false
    | "Statsig" ->
        default_environment && originator_bounded
        && otel_env_empty
    | "Gateway" | "OtlpHttp" | "OtlpGrpc" -> true
    | _ -> false
  in
  (eligible, analytics_enabled <> Some false)

let statusline_metrics_otel_env_keys =
  [ "OTEL_RESOURCE_ATTRIBUTES";
    "OTEL_EXPORTER_OTLP_METRICS_HEADERS";
    "OTEL_EXPORTER_OTLP_HEADERS" ]

(* ---- subscription.rs ---- *)

type subscription_display = Status | Analytics

(* ---- system_motion.rs ---- *)

(* SYSTEM_MOTION is a OnceLock<MotionMode> cache. *)
let system_motion_cache : string option ref = ref None

(* ---- terminal_size_telemetry.rs ---- *)

(* Launch tags are empty when startup did not install a
   metrics exporter. *)
type launch_tags = {
  lt_labels : (string * string) list;
  lt_analytics_enabled : bool;
}

(* ---- terminal_title.rs ---- *)

type title_encoding = Unicode | Ascii

(* Clear by writing an empty OSC title payload, only on a
   terminal stdout; this does not restore the shell's
   previous title. *)
let clear_terminal_title_plan ~stdout_is_terminal =
  if stdout_is_terminal then `Write_empty_osc_title
  else `Return_ok

(* ---- terminal_visualization_instructions.rs ---- *)

let terminal_visualization_instructions =
  "- This surface is a terminal. When the formatting rules \
   require a visual, include one in the final answer using \
   compact ASCII diagrams, trees, timelines, or tables.\n\
   - Use tables for exact mappings or comparisons rather \
   than collapsing known mappings into prose.\n\
   - Use trees for hierarchy or one-to-many relationships, \
   and diagrams or timelines for sequence, change, or \
   state transferred between records across event order.\n\
   - Use only ASCII characters in visuals."

(* With the feature off the control instructions pass
   through; on, they (or developer instructions) gain the
   terminal instructions after a blank line when non-blank,
   else stand alone. *)
let with_terminal_visualization_instructions_plan ~enabled
    ~existing =
  if not enabled then existing
  else
    match existing with
    | Some text when Codex_markdown_table_render.trim_whitespace text <> "" ->
        Some (text ^ "\n\n" ^ terminal_visualization_instructions)
    | _ -> Some terminal_visualization_instructions
