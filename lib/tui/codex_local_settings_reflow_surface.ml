(* Local client settings + transcript reflow scheduling.
   Upstream: local_settings.rs (13 residual declarations) and
   transcript_reflow.rs (13) non-test bodies at 52baeae.
   Config-layer values are host-supplied records; precedence
   (admin pins, host-only audio/analytics, live-setting
   preservation) and reflow state transitions follow upstream.
   ococ overlap: none direct; registered only. *)

(* ---- local_settings.rs ---- *)

type copy_on_select = Copy_always | Copy_never | Copy_auto
type alt_screen_mode = Alt_never | Alt_auto | Alt_always
type motion_mode = Motion_animated | Motion_reduced

type tui_settings = {
  max_conversation_width : int option;
  disable_paste_burst : bool option;
  session_picker_view : string option;
  screen_reader_detection_done : bool option;
  fullscreen_transcript : bool option;
  alternate_screen : alt_screen_mode;
  animations : bool;
  auto_recap : bool;
  starfield : bool;
  show_tooltips : bool;
  copy_on_select : copy_on_select;
  terminal_resize_reflow_max_rows : int option;
  default_hosts : string list;
  default_cloud_environments : string list;
}

(* LocalSettings *)
type local_settings = {
  prefer_search_mcp : bool;
  audio : (string, string) result;
  tui : tui_settings;
  transcript_mode_owned : bool;
  history_persistence : string;
  log_dir : string option;
  notices : string;
  custom_notification_filters : bool;
  codex_home : string;
  respect_system_proxy : bool;
  system_proxy_fallback : bool;
  psp : bool;
  check_for_update_on_startup : bool;
  user_config_path : string;
}

(* client_features: policy allows AND (admin pin OR configured
   OR default). *)
let client_features ~policy_allows ~required_pin ~configured ~default
    feature =
  policy_allows feature
  && (match required_pin feature with
      | Some v -> v
      | None ->
          (match configured feature with
           | Some v -> v
           | None -> default feature))

type http_factory_plan = {
  proxy : [ `Respect_system_proxy | `Reqwest_default ];
  with_system_proxy_fallback : bool;
  with_psp_cookie : bool;
}

let http_client_factory (settings : local_settings) =
  { proxy =
      (if settings.respect_system_proxy then `Respect_system_proxy
       else `Reqwest_default);
    with_system_proxy_fallback =
      (not settings.respect_system_proxy)
      && settings.system_proxy_fallback;
    with_psp_cookie = settings.psp }

let psp_cookie = "oai-chat-psp=true"

let conversation_width (settings : local_settings) available_width =
  match settings.tui.max_conversation_width with
  | None -> available_width
  | Some max_width -> min available_width max_width

let log_root (settings : local_settings) =
  match settings.log_dir with
  | Some dir -> dir
  | None -> settings.codex_home ^ "/log"

let workspace_enabled (settings : local_settings) ~feature_tui_workspace =
  settings.transcript_mode_owned && feature_tui_workspace

(* host_settings: merge low-to-high, project layers excluded. *)
type config_layer = {
  is_project : bool;
  values : (string * string) list;
}

let host_settings layers key =
  List.fold_left
    (fun acc layer ->
      if layer.is_project then acc
      else
        match List.assoc_opt key layer.values with
        | Some v -> (key, v) :: List.remove_assoc key acc
        | None -> acc)
    [] layers

let launch_analytics_enabled layers ~parse_enabled =
  match parse_enabled (host_settings layers "analytics") with
  | Ok enabled -> Ok enabled
  | Error e -> Error e

let custom_notification_filters_of ~notifications_is_array =
  notifications_is_array

type bootstrap_input = {
  tui : tui_settings;
  config_disable_paste_burst : bool option;
  feature : string -> bool;
  history_persistence : string;
  required_log_dir : string option;
  config_log_dir : string option;
  notices : string;
  custom_notification_filters : bool;
  required_check_update : bool option;
  config_check_update : bool option;
  user_config_file : string option;
  codex_home : string;
  default_hosts : string list;
  default_cloud_environments : string list;
  animations_configured : bool;
  system_motion : motion_mode;
  screen_reader_default : motion_mode;
  audio : (string, string) result;
}

(* apply_host_preferences *)
let apply_host_preferences (settings : local_settings) (input : bootstrap_input) =
  let animations = settings.tui.animations in
  let animations =
    if input.screen_reader_default = Motion_reduced then
      animations && input.animations_configured
    else animations
  in
  let animations =
    animations && input.system_motion = Motion_animated
  in
  let audio =
    match input.audio with
    | Ok _ as ok -> ok
    | Error e -> Error ("Invalid machine audio settings: " ^ e)
  in
  { settings with
    audio;
    tui =
      { settings.tui with
        default_hosts = input.default_hosts;
        default_cloud_environments = input.default_cloud_environments;
        animations } }

let from_bootstrap (input : bootstrap_input) =
  let tui =
    { input.tui with
      disable_paste_burst =
        Some
          (match input.tui.disable_paste_burst with
           | Some _ as v -> Option.get v
           | None ->
               Option.value input.config_disable_paste_burst ~default:false);
      session_picker_view =
        Some (Option.value input.tui.session_picker_view ~default:"default");
      screen_reader_detection_done = None }
  in
  let settings =
    { prefer_search_mcp = input.feature "prefer_search_mcp";
      audio = Ok "default";
      tui;
      transcript_mode_owned =
        (match tui.fullscreen_transcript with
         | Some v -> v
         | None -> tui.alternate_screen <> Alt_never);
      history_persistence = input.history_persistence;
      log_dir =
        (match input.required_log_dir with
         | Some _ as v -> v
         | None -> input.config_log_dir);
      notices = input.notices;
      custom_notification_filters = input.custom_notification_filters;
      codex_home = input.codex_home;
      respect_system_proxy = input.feature "respect_system_proxy";
      system_proxy_fallback = input.feature "system_proxy_fallback";
      psp = input.feature "psp";
      check_for_update_on_startup =
        (match input.required_check_update with
         | Some v -> v
         | None -> Option.value input.config_check_update ~default:true);
      user_config_path =
        Option.value input.user_config_file
          ~default:(input.codex_home ^ "/config.toml") }
  in
  apply_host_preferences settings input

(* from_layers: deserialize effective config then from_bootstrap. *)
let from_layers ~deserialize input =
  match deserialize () with
  | Error e -> Error e
  | Ok () -> Ok (from_bootstrap input)

let for_tui (settings : local_settings) ~transcript_mode_owned ~alt_screen_enabled =
  let alternate_screen =
    if not alt_screen_enabled then Alt_never
    else if settings.tui.alternate_screen = Alt_never then Alt_auto
    else settings.tui.alternate_screen
  in
  { settings with
    transcript_mode_owned;
    tui = { settings.tui with alternate_screen } }

let preserve_live_settings (live : local_settings) (settings : local_settings) =
  { settings with
    transcript_mode_owned = live.transcript_mode_owned;
    tui =
      { settings.tui with
        alternate_screen = live.tui.alternate_screen;
        animations = live.tui.animations;
        auto_recap = live.tui.auto_recap;
        starfield = live.tui.starfield;
        disable_paste_burst = live.tui.disable_paste_burst;
        show_tooltips = live.tui.show_tooltips } }

let reloaded (live : local_settings) ~from_layers_result =
  Result.map (preserve_live_settings live) from_layers_result

let copy_on_select_with (settings : local_settings) forwards_copy_shortcut =
  match settings.tui.copy_on_select with
  | Copy_always -> true
  | Copy_never -> false
  | Copy_auto -> not forwards_copy_shortcut

let copy_on_select (settings : local_settings) ~forwards_copy_shortcut =
  copy_on_select_with settings forwards_copy_shortcut

type terminal_resize_reflow_max_rows =
  | Reflow_auto | Reflow_disabled | Reflow_limit of int

let terminal_resize_reflow (settings : local_settings) =
  match settings.tui.terminal_resize_reflow_max_rows with
  | None -> Reflow_auto
  | Some 0 -> Reflow_disabled
  | Some rows -> Reflow_limit rows

(* ---- transcript_reflow.rs ---- *)

let transcript_reflow_debounce_ms = 75

type transcript_reflow_state = {
  refill_deadline_ms : int option;
  last_observed_width : int option;
  last_reflow_width : int option;
  pending_reflow_width : int option;
  pending_until_ms : int option;
  visible_history_rows : int option;
  ran_during_stream : bool;
  resize_requested_during_stream : bool;
}

let reflow_state_default =
  { refill_deadline_ms = None; last_observed_width = None;
    last_reflow_width = None; pending_reflow_width = None;
    pending_until_ms = None; visible_history_rows = None;
    ran_during_stream = false; resize_requested_during_stream = false }

let reflow_clear _state = reflow_state_default

let set_visible_history_rows state rows =
  { state with visible_history_rows = Some (max rows 1) }

let visible_history_rows state = state.visible_history_rows
let last_observed_width state = state.last_observed_width

(* TranscriptWidthChange *)
type transcript_width_change = { changed : bool; initialized : bool }

let note_width state width =
  let previous = state.last_observed_width in
  let state =
    { state with
      last_observed_width = Some width;
      last_reflow_width =
        (if previous = None then Some width else state.last_reflow_width) }
  in
  ( state,
    { changed =
        (match previous with Some p -> p <> width | None -> false);
      initialized = previous = None } )

let reflow_needed_for_width state width =
  state.last_reflow_width <> Some width
  && state.pending_reflow_width <> Some width

let schedule_debounced state target_width ~now_ms =
  let state =
    match target_width with
    | Some w -> { state with pending_reflow_width = Some w }
    | None -> state
  in
  ( { state with
      pending_until_ms = Some (now_ms + transcript_reflow_debounce_ms) },
    false )

let schedule_immediate state ~now_ms =
  { state with pending_reflow_width = None;
               pending_until_ms = Some now_ms }

let pending_is_due state now_ms =
  match state.pending_until_ms with
  | Some deadline -> now_ms >= deadline
  | None -> false

let pending_until state = state.pending_until_ms
let has_pending_reflow state = state.pending_until_ms <> None

let clear_pending_reflow state =
  { state with pending_until_ms = None; pending_reflow_width = None }

let mark_reflowed_width state width =
  ( { state with last_reflow_width = Some width },
    state.last_reflow_width <> Some width )

let mark_ran_during_stream state = { state with ran_during_stream = true }

let mark_resize_requested_during_stream state =
  { state with resize_requested_during_stream = true }

let take_stream_finish_reflow_needed state =
  ( { state with ran_during_stream = false;
                 resize_requested_during_stream = false },
    state.ran_during_stream || state.resize_requested_during_stream )

let clear_stream_flags state =
  { state with ran_during_stream = false;
               resize_requested_during_stream = false }
