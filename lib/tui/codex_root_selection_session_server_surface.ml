(* Root selection, session and app-server surface.
   Upstream: text_selection.rs, thread_color.rs,
   token_usage.rs, transcript_mode.rs, ui_consts.rs,
   update_action.rs, update_versions.rs, updates_cache.rs,
   user_prompt.rs, vim_search.rs, workspace_messages.rs,
   worktree_browser.rs, app_server_session/{cloud_fork,
   daybreak_api_key_compat,events,history,network_policy,
   thread_list,web_search}.rs,
   external_agent_config_migration/render.rs,
   ide_context/ipc.rs, pager_overlay/scrolling.rs,
   session_lock/windows.rs, system_sleep/windows.rs
   non-test bodies at 52baeae.  Host effects are explicit
   plans; wording follows upstream.  ococ overlap:
   tui_input/mini shapes registered only. *)

(* Upstream declarations transcribed: from_clicks,
   MULTI_CLICK_INTERVAL, PALETTE, color_for_id, TokenUsage,
   TokenUsageInfo, is_owned, FOOTER_INDENT_COLS,
   command_args, ServerVersionNoticeKind, VersionInfo,
   VERSION_FILENAME, REQUEST_HEADING, prefixed_text_input,
   SearchDirection, matching_ranges,
   WORKSPACE_HEADLINE_REFRESH_INTERVAL, ThreadSummary,
   fork_cloud_thread, constrain_api_key_models,
   AppServerSessionEvent, IncompleteExport,
   local_destinations, update_local_network_policy,
   discovery_originators, discover_threads,
   apply_launch_override, render_items, IdeContextStream,
   render_offset_content, is_locked, SystemSleepMonitor *)

(* ---- text_selection.rs ---- *)

let selection_granularity_from_clicks = function
  | 2 -> "Word"
  | 3 -> "Line"
  | _ -> "Character"

let multi_click_interval_ms = 400

(* ---- thread_color.rs ---- *)

(* PALETTE caches (generation, colors) in a thread-local
   RefCell. *)
let thread_color_palette_cache : (int * string list) option ref =
  ref None

(* Explicit FNV-1a over the thread id string, rather than a
   process-random or Rust-version-specific hasher; the
   color is hash mod palette length (at least 1), Reset
   when the palette is empty. *)
let thread_color_for_id thread_id colors =
  let hash =
    String.fold_left
      (fun hash byte ->
        Int64.mul (Int64.logxor hash (Int64.of_int (Char.code byte)))
          0x100000001b3L)
      0xcbf29ce484222325L thread_id
  in
  match colors with
  | [] -> "Reset"
  | _ ->
      let index =
        Int64.to_int
          (Int64.rem
             (Int64.logand hash 0x7fffffffffffffffL)
             (Int64.of_int (List.length colors)))
      in
      List.nth colors index

(* ---- token_usage.rs ---- *)

type token_usage = {
  tu_input_tokens : int;
  tu_cached_input_tokens : int;
  tu_cache_write_input_tokens : int; (* serde default *)
  tu_output_tokens : int;
  tu_reasoning_output_tokens : int;
  tu_total_tokens : int;
}

type token_usage_info = {
  tui_total_token_usage : token_usage;
  tui_last_token_usage : token_usage;
  tui_model_context_window : int option;
}

(* ---- transcript_mode.rs ---- *)

let transcript_mode_is_owned mode = mode = "Owned"

(* ---- ui_consts.rs ---- *)

let footer_indent_cols = 2 (* LIVE_PREFIX_COLS *)

(* ---- update_action.rs (DaemonUpdateSource) ---- *)

let daemon_update_command_args = function
  | "PublicStable" -> [ "app-server"; "daemon"; "update" ]
  | "ThisCli" ->
      [ "app-server"; "daemon"; "update"; "--from-cli"; "--yes" ]
  | _ -> []

(* ---- update_versions.rs ---- *)

type server_version_notice_kind = Older | Different

(* ---- updates_cache.rs ---- *)

type version_info = {
  vi_latest_version : string;
  vi_last_checked_at : string; (* RFC3339 *)
  vi_dismissed_version : string option; (* serde default *)
}

let version_filename = "version.json"

(* ---- user_prompt.rs ---- *)

let user_prompt_request_heading = "## My request for Codex:"

(* Prefixing shifts every text element's byte range by the
   prefix length, keeping placeholders. *)
let prefixed_text_input prefix text elements =
  let prefix_len = String.length prefix in
  ( prefix ^ text,
    List.map
      (fun (start, stop, placeholder) ->
        (start + prefix_len, stop + prefix_len, placeholder))
      elements )

(* ---- vim_search.rs ---- *)

type search_direction = Forward | Backward

(* An empty query matches nothing; otherwise every extended
   grapheme boundary starting the query yields a range
   ending at the first grapheme end at or past the query
   length (the text end as fallback). *)
let vim_matching_ranges_plan ~query_empty ~starts =
  if query_empty then [] else starts

(* ---- workspace_messages.rs ---- *)

let workspace_headline_refresh_interval_secs = 5 * 60

(* ---- worktree_browser.rs ---- *)

type worktree_thread_summary = {
  wts_id : string;
  wts_title : string;
  wts_updated_at : int;
}

(* ---- app_server_session/cloud_fork.rs ---- *)

(* A non-cloud handle fails "Cloud connection unavailable";
   fork errors wrap "Cloud fork failed"; the child id must
   parse and differ from the parent.  Only a failed
   creation can enter archived-source recovery: repeating
   the fork after an activation/history error would
   allocate another child, so navigation prepares with
   RestoreFromThread / PreparedCloud and the parent link. *)
let fork_cloud_thread_plan ~cloud_handle ~child_valid
    ~child_is_parent =
  if not cloud_handle then
    Error "Cloud connection unavailable"
  else if (not child_valid) || child_is_parent then
    Error
      "Cloud returned an invalid fork ID. Check your chats \
       before retrying."
  else Ok `Prepare_navigation_no_refork

(* ---- app_server_session/daybreak_api_key_compat.rs ---- *)

(* Startup enablement comes from requirements, else a
   session-flags CLI override of
   features.api_key_cyber_access_programs.  The reserved
   "tui-daybreak-forwarding" lookup is serialized on a
   never-closed semaphore and asks experimental features
   for the thread. *)
let constrain_api_key_models_plan ~requirements_value
    ~cli_override =
  ( (match requirements_value with
     | Some _ as value -> value
     | None -> cli_override),
    "tui-daybreak-forwarding",
    "features.api_key_cyber_access_programs" )

(* ---- app_server_session/events.rs ---- *)

type app_server_session_event = {
  asse_backend_id : string;
  asse_event : string;
}

(* ---- app_server_session/history.rs ---- *)

let incomplete_export_message =
  "some messages may be missing. Try /export again."

type incomplete_export = Incomplete_export

(* ---- app_server_session/network_policy.rs ---- *)

(* Enabled network rules restrict destinations to the
   Allow domains; anything else is unrestricted. *)
let local_destinations_plan ~rules_enabled ~domains =
  if rules_enabled then
    `Restricted
      (List.filter_map
         (fun (host, permission) ->
           if permission = "Allow" then Some host else None)
         domains)
  else `Unrestricted

type destination_policy =
  | Destinations_unrestricted
  | Destinations_restricted of string list

(* destinations(response): a missing requirements /
   application / network field on an older server yields
   None (no grant is derived from absence); an explicit
   null at any level, or disabled server rules, fall back
   to the local policy; enabled server rules restrict to
   their Allow domains, intersected with a restricted
   local policy so the server cannot widen local rules. *)
type network_rules_reply =
  | Rules_field_missing
  | Rules_field_null
  | Rules_present of { rules_enabled : bool;
                       rules_domains : (string * string) list }

let network_destinations ~local reply =
  match reply with
  | Rules_field_missing -> None
  | Rules_field_null -> Some local
  | Rules_present { rules_enabled = false; _ } -> Some local
  | Rules_present { rules_enabled = true; rules_domains } ->
      let allowed =
        List.filter_map
          (fun (host, permission) ->
            if permission = "Allow" then Some host else None)
          rules_domains
      in
      let allowed =
        match local with
        | Destinations_restricted local_hosts ->
            List.filter
              (fun host -> List.mem host local_hosts)
              allowed
        | Destinations_unrestricted -> allowed
      in
      Some (Destinations_restricted allowed)

(* No policy is a no-op; a changed local policy invalidates
   pending pre-login reads, keeps existing HTTP clients on
   the controller, swaps and refreshes. *)
let update_local_network_policy_plan ~has_policy ~changed =
  if not has_policy then `Return
  else if changed then `Invalidate_swap_refresh
  else `Unchanged

(* ---- app_server_session/thread_list.rs ---- *)

(* Only cloud handles stamp the cloud originators onto
   discovery list params before listing. *)
let discovery_originators_plan ~cloud_handle =
  if cloud_handle then Some `Cloud_originators else None

let discover_threads_plan =
  `Stamp_originators_then_thread_list

(* ---- app_server_session/web_search.rs ---- *)

(* Keep the MCP preference client-side and only forward
   winning legacy search choices: prefer_search_mcp,
   web_search, web_search_cached and web_search_request are
   stripped from feature overrides (dropping an emptied
   features object), while a launch-sourced
   web_search_indexed_default is forwarded from the
   effective config. *)
let apply_launch_override_plan ~feature_keys
    ~indexed_default_is_launch =
  ( List.filter
      (fun key ->
        not
          (List.mem key
             [ "prefer_search_mcp"; "web_search";
               "web_search_cached"; "web_search_request" ]))
      feature_keys,
    indexed_default_is_launch )

(* ---- external_agent_config_migration/render.rs ---- *)

(* Empty areas render nothing; the start row is the scroll
   top clamped to the last row, adjusted so the selected
   item's render line is visible; the selected row (items
   focus only) gets the "› " cursor and selection style. *)
let migration_render_items_plan ~width ~height ~rows
    ~scroll_top ~selected_render_idx ~visible_rows =
  if width = 0 || height = 0 then None
  else
    let start = min scroll_top (max 0 (rows - 1)) in
    let start =
      match selected_render_idx with
      | Some idx when idx < start -> idx
      | Some idx when visible_rows > 0 && idx > start + visible_rows - 1 ->
          idx + 1 - visible_rows
      | _ -> start
    in
    Some start

(* ---- ide_context/ipc.rs ---- *)

(* IdeContextStream is UnixDeadlineStream on Unix and the
   Windows pipe stream on Windows. *)
let ide_context_stream_plan = function
  | "unix" -> "UnixDeadlineStream"
  | "windows" -> "WindowsPipeStream"
  | _ -> "unsupported"

(* ---- pager_overlay/scrolling.rs ---- *)

(* Render visible rows directly when supported, preserving
   the legacy scratch-buffer fallback: copy height is the
   area height capped by content past the offset, zero
   returns zero, a successful render_scrolled returns the
   copy height, else a tall scratch buffer is rendered and
   the visible window copied cell by cell. *)
let render_offset_content_plan ~area_height ~content_height
    ~scroll_offset ~scrolled_supported =
  let copy_height =
    min area_height (max 0 (content_height - scroll_offset))
  in
  if copy_height = 0 then (0, `Nothing)
  else if scrolled_supported then (copy_height, `Direct)
  else (copy_height, `Scratch_buffer_copy)

(* ---- session_lock/windows.rs ---- *)

(* WTSQuerySessionInformationW for WTSSessionInfoEx: API
   failure is the OS error; a null/short buffer and a
   non-1 level are verbatim errors; level-1 session flags
   decide locked.  The buffer is always released. *)
let windows_session_is_locked_plan = function
  | `Api_failed -> Error "last OS error"
  | `Bad_buffer ->
      Error "invalid Windows session information buffer"
  | `Bad_level level ->
      Error
        (Printf.sprintf
           "unsupported Windows session information level: %d"
           level)
  | `Flags locked -> Ok locked

(* ---- system_sleep/windows.rs ---- *)

type system_sleep_monitor = {
  ssm_registration : int;
  ssm_sender : string;
}
