(* Git diff command policy, npm registry readiness,
   renderable scrolling, screen-reader detection,
   statusline MCP inventory and Linux sleep inhibition.
   Upstream: get_git_diff.rs (6 residual declarations),
   npm_registry.rs (6), render/renderable.rs (6),
   screen_reader.rs (6), statusline_provider/inventory.rs
   (6) and system_sleep/linux.rs (6) non-test bodies at
   52baeae.  Host process/bus effects are explicit plans;
   guard order, wording and constants follow upstream.
   ococ overlap: tui_input/mini shapes registered only;
   no replacement. *)

(* Upstream declarations transcribed: DIFF_COMMAND_TIMEOUT,
   DISABLE_HOOKS_CONFIG, WORKTREE_PROBE, UNTRACKED_LIST,
   EXECUTABLE_FILTER_CONFIG_PATTERN, DiffCommands,
   PACKAGE_URL, NpmPackageInfo, NpmPackageVersionInfo,
   NpmPackageDist, ensure_version_ready,
   version_info_with_dist, render_scrolled, RenderableItem,
   FlexChild, RenderableExt, DETECTION_TIMEOUT,
   ANIMATION_DEFAULT, animation_default,
   initialize_with_probe, read_config,
   windows_screen_reader, StatuslineServer, try_from,
   InventoryPage, read_page, global_pages, local_server,
   CLEANUP_TIMEOUT, INITIAL_RETRY, start_voice,
   resume_after_job_control_suspend, bus_call,
   SystemSleepMonitor *)

(* ---- get_git_diff.rs ---- *)

let diff_command_timeout_secs = 30

let disable_hooks_config ~windows =
  if windows then "core.hooksPath=NUL"
  else "core.hooksPath=/dev/null"

let worktree_probe =
  [ "rev-parse"; "--is-inside-work-tree"; "--show-cdup";
    "--absolute-git-dir" ]

let untracked_list =
  [ "-c"; "core.quotePath=true"; "ls-files"; "--others";
    "--exclude-standard" ]

let executable_filter_config_pattern =
  "^filter\\..*\\.(clean|process)$"

(* `/diff` may execute Git through a remote workspace, so
   git-utils owns probe policy while this adapter keeps
   command execution in the TUI layer.  WorkspaceCommand
   bounds each call; there is no aggregate deadline. *)
type diff_commands = {
  dc_runner : string;
  dc_cwd : string;
  dc_root_args : string list;
  dc_permission_profile : string option;
}

(* Keep Git local regardless of session network
   permissions: deny all transports for older Git that
   ignores GIT_NO_LAZY_FETCH.  Keep the session cwd for
   permission resolution; only Git changes directory, so
   root args splice in right after argv[0]. *)
let diff_command_plan dc argv =
  let argv =
    match argv with
    | [] -> dc.dc_root_args
    | head :: rest -> head :: (dc.dc_root_args @ rest)
  in
  ( argv, dc.dc_cwd,
    [ ("GIT_NO_LAZY_FETCH", "1"); ("GIT_ALLOW_PROTOCOL", "") ],
    dc.dc_permission_profile )

(* Fsmonitor probe: safe-bare config first; only a
   successful run yields stdout bytes. *)
let diff_probe_argv safe_bare_config args =
  "git" :: "-c" :: safe_bare_config :: args

let diff_probe_result ~success ~stdout =
  if success then Some stdout else None

(* A reattached client inherits the profile ID but not
   the flags that defined it: custom (non-':') IDs are
   checked once so all Git commands agree. *)
let diff_permission_profile ~profile ~has_profile =
  match profile with
  | Some id when not (String.starts_with ~prefix:":" id) ->
      if has_profile id then Some id else None
  | other -> other

(* ---- npm_registry.rs ---- *)

let package_url = "https://registry.npmjs.org/@openai%2fcodex"

type npm_package_dist = {
  npd_tarball : string option;
  npd_integrity : string option;
}

type npm_package_version_info = {
  npvi_dist : npm_package_dist option;
}

type npm_package_info = {
  npi_dist_tags : (string * string) list;
  npi_versions : (string * npm_package_version_info) list;
}

(* Root dist must exist with non-empty tarball and
   integrity; each failure names the version. *)
let version_info_with_dist info version =
  match List.assoc_opt version info.npi_versions with
  | None ->
      Error
        (Printf.sprintf "npm package version %s is missing"
           version)
  | Some ({ npvi_dist = None } as _info) ->
      Error
        (Printf.sprintf
           "npm package version %s is missing dist metadata"
           version)
  | Some ({ npvi_dist = Some dist } as vinfo) ->
      let nonempty = function
        | Some s -> s <> ""
        | None -> false
      in
      if not (nonempty dist.npd_tarball) then
        Error
          (Printf.sprintf
             "npm package version %s is missing dist.tarball"
             version)
      else if not (nonempty dist.npd_integrity) then
        Error
          (Printf.sprintf
             "npm package version %s is missing dist.integrity"
             version)
      else Ok vinfo

(* Ready only when latest dist-tag equals the trimmed
   GitHub release version and root dist is complete. *)
let ensure_version_ready info version =
  let version = String.trim version in
  match List.assoc_opt "latest" info.npi_dist_tags with
  | Some latest when latest = version ->
      Result.map (fun _ -> ()) (version_info_with_dist info version)
  | Some latest ->
      Error
        (Printf.sprintf
           "npm latest dist-tag points to %s, expected GitHub \
            release %s"
           latest version)
  | None -> Error "npm package is missing latest dist-tag"

(* ---- render/renderable.rs ---- *)

(* Default render_scrolled is false and must leave the
   buffer unchanged so callers use full-height fallback;
   supporting wrappers forward. *)
let render_scrolled_default _area _scroll_offset = false

type renderable_item =
  | Owned of string
  | Borrowed of string

let renderable_item_child = function
  | Owned child | Borrowed child -> child

(* Owned/Borrowed forward render, desired_height,
   render_scrolled, cursor_pos and cursor_style alike. *)
let renderable_item_render_scrolled item ~forward =
  forward (renderable_item_child item)

type flex_child = {
  fc_flex : int;
  fc_child : renderable_item;
  fc_cached_height : (int * int) option;
}

(* Flex children (flex > 0) share remaining space after
   non-flex children, proportional to flex factor. *)
let flex_allocations ~height children =
  let fixed =
    List.fold_left
      (fun acc c ->
        if c.fc_flex > 0 then acc
        else
          acc
          + (match c.fc_cached_height with
             | Some (_, h) -> h
             | None -> 0))
      0 children
  in
  let remaining = max 0 (height - fixed) in
  let total_flex =
    List.fold_left
      (fun acc c -> acc + max 0 c.fc_flex)
      0 children
  in
  List.map
    (fun c ->
      if c.fc_flex > 0 && total_flex > 0 then
        remaining * c.fc_flex / total_flex
      else
        match c.fc_cached_height with
        | Some (_, h) -> h
        | None -> 0)
    children

(* Inset render_scrolled: preserve clipped inset padding
   while forwarding only visible child rows. *)
let inset_render_scrolled_plan ~area_width ~area_height
    ~insets:(top, right, bottom, left) ~scroll_offset
    ~child_desired_height =
  let top_padding = max 0 (top - scroll_offset) in
  let child_width = max 0 (area_width - (left + right)) in
  if child_width = 0 || top_padding >= area_height then
    `Handled_empty
  else
    let child_offset = max 0 (scroll_offset - top) in
    let child_height =
      min
        (max 0 (child_desired_height child_width - child_offset))
        (max 0 (area_height - top_padding - bottom))
    in
    if child_height = 0 then `Handled_empty
    else
      `Forward
        (child_width, child_height, child_offset, top_padding)

(* RenderableExt::inset wraps any renderable as Owned
   inside an InsetRenderable, itself Owned. *)
type insets = {
  in_top : int;
  in_right : int;
  in_bottom : int;
  in_left : int;
}

let renderable_ext_inset child insets =
  (Owned child, insets)

(* ---- screen_reader.rs ---- *)

let detection_timeout_ms = 450

(* ANIMATION_DEFAULT OnceLock: unset reads Animated. *)
let animation_default_cell : string option ref = ref None

let animation_default () =
  Option.value !animation_default_cell ~default:"Animated"

let animation_default_set mode =
  match !animation_default_cell with
  | Some _ -> false
  | None ->
      animation_default_cell := Some mode;
      true

(* initialize_with_probe: no user config file, or
   detection already recorded, short-circuits Animated
   without probing.  Otherwise probe (bounded by
   DETECTION_TIMEOUT on macOS/Windows; the detached
   thread bounds startup) and record
   screen_reader_detection_done, defaulting animations
   off only when a screen reader is found and animations
   were not explicitly configured. *)
let initialize_with_probe_plan ~has_user_config
    ~detection_done ~animations_configured ~probe_detected =
  if (not has_user_config) || detection_done then
    ("Animated", [])
  else
    let mode =
      if probe_detected && not animations_configured then
        "Reduced"
      else "Animated"
    in
    ( mode,
      [ "probe_with_timeout_450ms";
        "write_screen_reader_detection_done" ]
      @
      if probe_detected && not animations_configured then
        [ "write_animations_false" ]
      else [] )

(* read_config: missing file is an empty document;
   unparseable contents are the fixed invalid-TOML error;
   other IO errors propagate. *)
let read_config_outcome = function
  | `Contents _ -> Ok "DocumentMut"
  | `Not_found -> Ok "DocumentMut::new"
  | `Invalid_toml -> Error "invalid TOML in user config"
  | `Io_error err -> Error err

(* windows_screen_reader module is cfg(windows) only,
   loaded from screen_reader_windows.rs. *)
let windows_screen_reader_path = "screen_reader_windows.rs"
let windows_screen_reader_cfg = "windows"

(* ---- statusline_provider/inventory.rs ---- *)

type statusline_server = {
  ss_name : string;
  ss_runtime_status : string option;
  ss_plugin_id : string option;
  ss_tools : (string list, string) result;
}

(* try_from: an explicit tools_error wins; a Failed
   runtime without one synthesizes the not-connected
   error; plugin_id parses or the row errors. *)
let statusline_server_try_from ~name ~runtime_status
    ~plugin_id ~tools ~tools_error ~parse_plugin_id =
  let tools =
    match tools_error with
    | Some error -> Error error
    | None when runtime_status = Some "Failed" ->
        Error
          (Printf.sprintf "MCP server %s is not connected" name)
    | None -> Ok tools
  in
  match plugin_id with
  | Some raw -> (
      match parse_plugin_id raw with
      | Ok parsed ->
          Ok
            { ss_name = name; ss_runtime_status = runtime_status;
              ss_plugin_id = Some parsed; ss_tools = tools }
      | Error e -> Error e)
  | None ->
      Ok
        { ss_name = name; ss_runtime_status = runtime_status;
          ss_plugin_id = None; ss_tools = tools }

type inventory_page = {
  ip_data : string list;
  ip_next_cursor : string option;
}

(* read_page issues one McpServerStatusList typed request
   with a fresh UUID request id. *)
let read_page_request ~uuid ~params =
  ("McpServerStatusList", "String:" ^ uuid, params)

(* global_pages: request the whole inventory; some hosts
   paginate by offset into a newly rebuilt catalog, so a
   repeated cursor is a hard error, not a loop. *)
let global_pages_next ~cursor ~seen =
  match cursor with
  | None -> `Done
  | Some c when List.mem c seen ->
      `Error "MCP inventory repeated a cursor"
  | Some c -> `Fetch (c, c :: seen)

let global_pages_params =
  [ ("connector_id", "None"); ("thread_id", "None") ]

(* local_server: stdio servers are eligible.  The app
   server sets httpOrigin to null for stdio and for
   invalid/unsupported HTTP URLs; entries from older hosts
   omitting the field are skipped (transport unknown),
   and unparseable rows drop to None. *)
let local_server_eligible http_origin =
  http_origin = Some `Null

let local_server_outcome ~http_origin ~parsed =
  if not (local_server_eligible http_origin) then None
  else parsed

(* ---- system_sleep/linux.rs ---- *)

(* Bound cleanup even if the app cannot process the
   wakeup or finish its stop RPC. *)
let cleanup_timeout_secs = 1
let initial_retry_secs = 1
let max_retry_secs = 30

type linux_sleep_state = {
  ls_voice : bool;
  ls_suspended : bool;
  ls_generation : int;
  ls_acquiring : bool;
  ls_held : bool;
}

(* start_voice marks voice active and returns a session
   guard sharing the control. *)
let start_voice state = { state with ls_voice = true }

(* Job-control suspend waits at most 250ms for a pending
   bus call to drop its reply stream; a stalled bus must
   never prevent Ctrl-Z. *)
let prepare_for_job_control_suspend state =
  ({ state with ls_suspended = true }, 250)

let resume_after_job_control_suspend state =
  { state with ls_suspended = false }

(* bus_call bounds every logind request at 3s. *)
let bus_call_timeout_secs = 3
let bus_call_timeout_error = "logind request timed out"

let bus_call_outcome = function
  | `Ok value -> Ok value
  | `Timeout -> Error bus_call_timeout_error
  | `Bus_error err -> Error err

(* Backoff doubles from INITIAL_RETRY, capped MAX_RETRY. *)
let linux_sleep_backoff delay = min max_retry_secs (delay * 2)

(* Monitor runs only while voice is on and not suspended;
   an ended stream or failed subscription needs a new bus
   connection and releases the held inhibitor. *)
let linux_sleep_monitor_active state =
  if state.ls_voice && not state.ls_suspended then
    Some state.ls_generation
  else None

type system_sleep_monitor = {
  ssm_control : linux_sleep_state;
  ssm_task_abort_on_drop : bool;
}

(* Dropping the monitor clears voice, which stops the
   monitor task's subscription loop. *)
let system_sleep_monitor_drop monitor =
  { monitor.ssm_control with ls_voice = false }
