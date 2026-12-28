(* Root approval conversions, terminal and tool helpers.
   Upstream: app_server_approval_conversions.rs,
   auto_review_denials.rs, backend_banners.rs, backend_id.rs,
   clock_format.rs, custom_terminal.rs, dynamic_tools.rs,
   dynamic_tools_response.rs, exec_command.rs,
   experimental_features.rs, external_editor.rs,
   gateway_organization_notice.rs, goal_display.rs,
   hooks_rpc.rs, image_decode.rs, live_call.rs,
   local_chatgpt_auth.rs, main.rs non-test bodies at
   52baeae.  Host effects are explicit plans; wording
   follows upstream.  ococ overlap: tui_notty/permission
   shapes registered only; no replacement. *)

(* Upstream declarations transcribed: mcp_server_label,
   granted_permission_profile_from_request, MAX_RECENT_DENIALS,
   RecentAutoReviewDenials, LUNA_RESERVE_BANNER,
   LUNA_RESERVE_RECOVERY_VIEW_ID, BannerPresentation,
   BackendBannerCta, FOREIGN_SESSION, FORMAT,
   detect_time_locale, render_widget_ref, buffer_mut,
   current_buffer_mut, backend_mut, get_cursor_position,
   size_from_fd_or_backend, DELEGATION_TOOLS,
   MAX_RESPONSE_BYTES, truncate_content, escape_command,
   split_command_string, fetch_with_options,
   resolve_windows_program, is_gateway_response, GOAL_USAGE,
   write_hook_trusts, write_hook_trust, decode_preview,
   decode_oriented, MODEL, LiveCall, LocalChatgptAuth,
   load_local_chatgpt_auth, TopCli *)

(* ---- app_server_approval_conversions.rs ---- *)

let mcp_server_label server_name = function
  | Some environment_id ->
      Printf.sprintf "%s (environment %s)" server_name
        environment_id
  | None -> server_name

(* Network keeps only its enabled flag; the file-system
   profile converts directly. *)
let granted_permission_profile_from_request_plan
    ~network_enabled ~has_file_system =
  (network_enabled, has_file_system)

(* granted_permission_profile_from_request, executable
   shape: the core profile carries canonical entries plus
   an optional glob depth; legacy read/write roots are
   present only when the core profile is exactly the
   legacy shape.  Conversion back to the wire profile:
   legacy roots synthesize Read/Write entries (read paths
   first) and drop the glob depth; otherwise read/write
   lists are rebuilt only when every entry is a plain
   path with Read/Write access and no glob depth is set
   (a Deny or special-path entry keeps read/write absent,
   never downgraded), entries are preserved verbatim and
   the glob depth survives. *)
type fs_access = Fs_read | Fs_write | Fs_deny

type fs_entry = { fs_path : string; fs_access : fs_access }

type core_fs_permissions = {
  core_entries : fs_entry list;
  core_glob_scan_max_depth : int option;
  core_legacy_roots : (string list option * string list option) option;
}

type granted_fs_permissions = {
  granted_read : string list option;
  granted_write : string list option;
  granted_glob_scan_max_depth : int option;
  granted_entries : fs_entry list option;
}

let granted_fs_from_core core =
  match core.core_legacy_roots with
  | Some (read, write) ->
      let entries =
        (match read with
         | Some paths ->
             List.map
               (fun path -> { fs_path = path; fs_access = Fs_read })
               paths
         | None -> [])
        @ (match write with
           | Some paths ->
               List.map
                 (fun path ->
                   { fs_path = path; fs_access = Fs_write })
                 paths
           | None -> [])
      in
      { granted_read = read; granted_write = write;
        granted_glob_scan_max_depth = None;
        granted_entries = Some entries }
  | None ->
      let is_plain_path path =
        String.length path > 0 && path.[0] = '/'
      in
      let legacy_compatible =
        core.core_glob_scan_max_depth = None
        && List.for_all
             (fun entry ->
               is_plain_path entry.fs_path
               && entry.fs_access <> Fs_deny)
             core.core_entries
      in
      let paths access =
        List.filter_map
          (fun entry ->
            if entry.fs_access = access then Some entry.fs_path
            else None)
          core.core_entries
      in
      let read = paths Fs_read and write = paths Fs_write in
      { granted_read =
          (if legacy_compatible && read <> [] then Some read
           else None);
        granted_write =
          (if legacy_compatible && write <> [] then Some write
           else None);
        granted_glob_scan_max_depth =
          core.core_glob_scan_max_depth;
        granted_entries = Some core.core_entries }

type granted_permission_profile = {
  granted_network_enabled : bool option option;
  granted_file_system : granted_fs_permissions option;
}

let granted_permission_profile_from_request ~network_enabled
    ~file_system =
  { granted_network_enabled = network_enabled;
    granted_file_system = Option.map granted_fs_from_core file_system }

(* ---- auto_review_denials.rs ---- *)

let max_recent_denials = 10

type recent_auto_review_denials = {
  rad_entries : string list; (* VecDeque, capped at 10 *)
}

(* ---- backend_banners.rs ---- *)

let luna_reserve_banner = "luna_reserve"

let luna_reserve_recovery_view_id = "luna-reserve-recovery"

(* Serde snake_case, Inline is the default. *)
type banner_presentation = Inline | Dismissible

type backend_banner_cta = {
  bbc_action : string;
  bbc_label : string;
}

(* ---- backend_id.rs ---- *)

let foreign_session_message =
  "This session belongs to a different backend. Open the \
   session picker again."

(* ---- clock_format.rs ---- *)

(* FORMAT is a OnceLock<ClockFormat> cache. *)
let clock_format_cache : string option ref = ref None

(* C/POSIX locales are 24-hour.  On glibc the locale's
   T_FMT pattern is parsed from an independent newlocale
   (read before freelocale); musl/bionic return None rather
   than mistaking the C fallback for the user's preference. *)
let detect_time_locale_plan ~locale ~glibc ~pattern_parsed =
  if List.mem locale [ "C"; "POSIX"; "C.UTF-8"; "C.utf8" ]
  then Some "TwentyFourHour"
  else if glibc then pattern_parsed
  else None

(* ---- custom_terminal.rs ---- *)

(* render_widget_ref renders into the frame buffer for the
   given area; buffer_mut/current_buffer_mut/backend_mut
   expose the frame buffer, buffers[current] and backend;
   get_cursor_position delegates to the backend (position
   after the last draw). *)
let custom_terminal_accessors =
  [ "render_widget_ref"; "buffer_mut"; "current_buffer_mut";
    "backend_mut"; "get_cursor_position" ]

(* macOS: TIOCGWINSZ on the output fd wins when it succeeds
   with non-zero columns and rows, else the backend size. *)
let size_from_fd_or_backend_plan ~ioctl_ok ~cols ~rows =
  if ioctl_ok && cols <> 0 && rows <> 0 then
    `Fd_size (cols, rows)
  else `Backend_size

(* ---- dynamic_tools.rs ---- *)

let delegation_tools =
  [ "create_thread"; "send_message_to_thread"; "fork_thread" ]

(* ---- dynamic_tools_response.rs ---- *)

let dynamic_tools_max_response_bytes = 8_000

(* Only text/title/summary/message string fields longer
   than the limit are shortened (by chars); IDs, cursors,
   phases, status and other protocol fields never are.
   Objects recurse otherwise, arrays recurse per element,
   scalars are untouched, and a truncated object gains
   "truncated": true. *)
let truncate_content_plan ~key ~is_string ~char_count ~limit =
  if
    List.mem key [ "text"; "title"; "summary"; "message" ]
    && is_string && char_count > limit
  then `Take_limit_chars_mark_truncated
  else `Recurse

(* ---- exec_command.rs ---- *)

(* Shell-join the command, falling back to a plain space
   join when quoting fails. *)
let escape_command_plan ~quoted ~parts =
  match quoted with
  | Some joined -> joined
  | None -> String.concat " " parts

(* Split only when the parts round-trip exactly, or (with
   no drive marker) re-split to the same parts;
   otherwise the whole string is one part. *)
let split_command_string_plan ~command ~parts ~round_trip
    ~resplit_matches =
  match parts with
  | None -> [ command ]
  | Some parts ->
      if round_trip = Some command
         || ((not (String.contains command ':'))
             && resplit_matches)
      then parts
      else [ command ]

(* ---- experimental_features.rs ---- *)

(* Pages of 100, at most 10 pages, one request id reused
   (the client rejects duplicate pending IDs, bounding
   unanswered requests across cancellation and retry);
   cursors and feature names are deduplicated across pages. *)
let fetch_experimental_features_options_plan =
  (10, 100, `Reuse_request_id_dedupe_cursors_and_names)

(* ---- external_editor.rs ---- *)

(* Windows: resolve through PATH + PATHEXT (code ->
   code.cmd) since Command::new will not; fall back to the
   original program name. *)
let resolve_windows_program_plan ~resolved ~program =
  Option.value resolved ~default:program

(* ---- gateway_organization_notice.rs ---- *)

(* A gateway response carries a gateway payload, or fails
   as a server error whose data reason is
   organizationMessageLoadFailed. *)
let is_gateway_response_plan = function
  | `Ok has_gateway -> has_gateway
  | `Error reason -> reason = Some "organizationMessageLoadFailed"

(* ---- goal_display.rs ---- *)

let goal_usage = "Usage: /goal [<objective>|clear|edit|pause|resume]"

(* ---- hooks_rpc.rs ---- *)

(* One ConfigBatchWrite "hooks-config-write-{uuid}" upserts
   hooks.state as {key: {"trusted_hash": hash}}, no file
   path or expected version, reloading user config; failure
   wraps as below.  The single form delegates with one
   update. *)
let write_hook_trusts_plan =
  ( "hooks-config-write-{uuid}", "hooks.state", "Upsert",
    "config/batchWrite failed while updating hook trust in TUI" )

let write_hook_trust_plan = `Delegate_single_update

(* ---- image_decode.rs ---- *)

(* Preview decode caps allocation at 32 MiB; an oversized
   JPEG hitting the memory limit retries scaled at one
   sample per block from the same bytes, other errors
   propagate. *)
let decode_preview_plan ~format ~limit_memory_error =
  (32 * 1024 * 1024,
   if format = "Jpeg" && limit_memory_error then
     `Retry_scaled_jpeg
   else `Propagate_or_ok)

(* Match ImageReader::decode's allocation check before
   allocating pixels: reserve total bytes, set decoder
   limits, decode, then apply orientation when present. *)
let decode_oriented_plan ~has_orientation =
  if has_orientation then `Reserve_decode_apply_orientation
  else `Reserve_decode

(* ---- live_call.rs ---- *)

let live_call_model = "gpt-live-1.1-codex"

type live_call = {
  lc_gateway : string;
  lc_bootstrap : string;
}

(* ---- local_chatgpt_auth.rs ---- *)

type local_chatgpt_auth = {
  lca_access_token : string;
  lca_chatgpt_account_id : string;
  lca_chatgpt_plan_type : string option;
}

(* Load auth.json (default keyring backend): missing file,
   API-key mode, missing tokens, missing account id (token
   account id, else id-token claim) and a forced-workspace
   mismatch each fail with their verbatim message. *)
let load_local_chatgpt_auth_plan = function
  | `Load_error err -> Error ("failed to load local auth: " ^ err)
  | `Missing -> Error "no local auth available"
  | `Api_key -> Error "local auth is not a ChatGPT login"
  | `No_tokens ->
      Error "local ChatGPT auth is missing token data"
  | `No_account_id ->
      Error "local ChatGPT auth is missing chatgpt account id"
  | `Workspace_mismatch (expected, found) ->
      Error
        (Printf.sprintf
           "local ChatGPT auth must use one of workspace(s) \
            %s, but found %s"
           expected found)
  | `Ok -> Ok ()

(* ---- main.rs ---- *)

(* Flattened CLI: config overrides plus the inner Cli; the
   override usage is captured and raw overrides splice ahead
   of the inner ones before run_main. *)
type top_cli = {
  tc_config_overrides : string list;
  tc_inner : string;
}

let top_cli_plan =
  `Capture_override_usage_splice_raw_overrides_first
