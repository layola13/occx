(* App background requests / catalog fetches.
   Upstream (52baeae): app/background_requests.rs (1843;
   non-test to line 1526).
   Transcription only; no pty/differential this round.
   ococ reuse (header-named, no dune dep per CONTRACT
   section 6): mini/mini_live loop+footer, tui_notty
   paint, tui_input editor, tui_dialog picker,
   permission.ml hybrid Once/Always/Reject shape
   (unchanged), tui_util width/grapheme.  ococ has no
   app-server background catalog, rate-limit source,
   plugin marketplace or feedback submission glue;
   new-written codex surface.  0 lines moved.
   Approximations: ThreadId/Uuid strings, request handles
   injected, async spawn/timeout as decision plans,
   error strings injected. *)

(* ---- wording / constants copied 1:1 ---- *)
let thread_usage_timeout_secs = 65
let rate_limit_reset_timeout_secs = 15
let workspace_headline_timeout_ms = 2000
let cli_hidden_marketplaces = [ "openai-bundled" ]
let rate_limits_timeout_wording =
  "account/rateLimits/read timed out in TUI"
let thread_usage_timeout_wording =
  "thread usage request timed out in TUI"
let reset_credit_timeout_wording =
  "account/rateLimitResetCredit/consume timed out in TUI"
let workspace_messages_timeout_wording =
  "account/workspaceMessages/read timed out in TUI"
let cloud_skills_timeout_wording = "Cloud skill discovery timed out"
let usage_unavailable_wording = "usage unavailable for this provider"
let feedback_zip_local_wording =
  "Saving a feedback ZIP requires a local app server."
let feedback_changed_wording =
  "The thread or feedback settings changed. Reopen /feedback to send a report."

let request_id_prefix = function
  | `Startup_skills -> "startup-skills-list-"
  | `Mcp_inventory -> "mcp-inventory-"
  | `Account_rate_limits -> "account-rate-limits-"
  | `Thread_usage -> "thread-usage-"
  | `Reset_credit -> "consume-rate-limit-reset-"
  | `Workspace_messages -> "workspace-messages-"
  | `Add_credits_nudge -> "add-credits-nudge-"
  | `Apps_list -> "apps-list-"
  | `Plugin_list -> "plugin-list-"
  | `Plugin_read -> "plugin-read-"
  | `Marketplace_add -> "marketplace-add-"
  | `Marketplace_remove -> "marketplace-remove-"
  | `Marketplace_upgrade -> "marketplace-upgrade-"
  | `Plugin_install -> "plugin-install-"
  | `Plugin_uninstall -> "plugin-uninstall-"

let failure_wording = function
  | `Mcp_inventory -> "Failed to load MCP inventory: "
  | `Mcp_status_list -> "mcpServerStatus/list failed in TUI"
  | `Rate_limits -> "account/rateLimits/read failed in TUI"
  | `Thread_usage -> "account/usage/read failed for thread usage in TUI"
  | `Reset_credit ->
      "account/rateLimitResetCredit/consume failed in TUI"
  | `Workspace_messages ->
      "account/workspaceMessages/read failed in TUI"
  | `Add_credits -> "account/sendAddCreditsNudgeEmail failed in TUI"
  | `Skills_list -> "skills/list failed in TUI"
  | `Apps_list -> "app/list failed in TUI"
  | `Plugin_list_menu ->
      "plugin/list failed while loading the plugins menu"
  | `Plugin_list -> "plugin/list failed in TUI"
  | `Plugin_read -> "plugin/read failed in TUI"
  | `Marketplace_add -> "marketplace/add failed in TUI"
  | `Marketplace_remove -> "marketplace/remove failed in TUI"
  | `Marketplace_upgrade -> "marketplace/upgrade failed in TUI"
  | `Plugin_install -> "plugin/install failed in TUI"
  | `Plugin_uninstall -> "plugin/uninstall failed in TUI"

(* ---- MCP login / inventory ---- *)
(* start_mcp_login spawn: McpServerOauthLogin params
   environment/name/thread Some, registration/scopes/
   timeout None; event McpLoginStarted{request_id,result
   stringified}. *)
let mcp_login_order =
  [ "spawn"; "mcp_server_oauth_login"; "event_mcp_login_started" ]

(* mcp_inventory_request_thread_id: only active thread and
   agent entry absent or not closed (closed agent thread
   omits thread_id). *)
let mcp_inventory_thread_plan ~is_active ~agent_closed =
  is_active && not agent_closed

(* fetch inventory spawn -> McpInventoryLoaded{result,
   detail, original thread_id}; names: no thread ->
   names None immediately; ToolsAndAuthOnly, environment
   filter, tui-tools namespace row hidden unless
   environment row, names trimmed non-empty no control,
   sort+dedup. *)
let mcp_server_names_filter ~environment_matches ~tui_tools
    ~row_has_environment ~is_tui_namespace ~name =
  environment_matches
  && (not tui_tools || row_has_environment
      || not is_tui_namespace)
  && name <> ""

let sort_dedup_names names =
  let sorted = List.sort compare names in
  let rec go = function
    | [] -> [] | [ x ] -> [ x ]
    | x :: (y :: _ as rest) -> if x = y then go rest else x :: go rest
  in
  go sorted

(* fetch_all statuses paginates cursor until exhausted;
   committed inventory loading cleared on result. *)
let mcp_pagination_plan ~next_cursor = next_cursor <> None

(* ---- rate limits ---- *)
(* live thread: active = widget thread and not
   should_attach_live_thread_for_selection.  Source:
   Account always; Provider only live thread match.
   Poll deadline from refresh state + widget interval. *)
let rate_limit_source_plan ~is_account ~provider_thread_matches =
  is_account || provider_thread_matches

type rate_origin = Origin_startup_prefetch | Origin_usage_menu
  | Origin_reset_picker | Origin_reset_consume
  | Origin_recovery | Origin_periodic | Origin_status_command

(* Origin source: startup/usage/reset/recovery force
   Account; periodic/status use active source.  No source
   + status command finishes empty.  Recovery/reset-
   consume invalidate ordinary recovery + hold recovery.
   Start gate dedupes (request_id, hard_stop_generation). *)
let rate_origin_forces_account = function
  | Origin_startup_prefetch | Origin_usage_menu
  | Origin_reset_picker | Origin_reset_consume
  | Origin_recovery -> true
  | Origin_periodic | Origin_status_command -> false

let rate_origin_holds_recovery = function
  | Origin_recovery | Origin_reset_consume -> true | _ -> false

(* Params: provider thread, or account live thread only
   if account selected (+ usage notice read);
   supports_luna_reserve true; exclude reset details
   only Periodic.  Timeout 15s for recovery/periodic/
   reset origins; startup/status/usage await unbounded.
   Event RateLimitsLoaded with generation+source. *)
let rate_params_plan origin ~account_selected ~live_thread =
  (origin = Origin_periodic,
   if account_selected then live_thread else None)

let rate_timeout_plan = function
  | Origin_recovery | Origin_periodic | Origin_reset_consume
  | Origin_reset_picker -> Some rate_limit_reset_timeout_secs
  | Origin_startup_prefetch | Origin_status_command
  | Origin_usage_menu -> None

(* Thread usage: pending gate, 65s timeout, event.
   Reset credit consume: 15s, idempotency key + optional
   credit id.  Workspace headline: 2000ms, workspace
   messages read.  Add-credits nudge email spawn. *)
let thread_usage_gate ~pending = pending

(* ---- skills / connectors / hooks ---- *)
(* Startup skills, cloud account skills (timeout wording),
   connectors list (apps-list), hooks list, plugin
   mentions refresh, trust hook(s) error wording
   "Failed to trust hook: {}" / "hooks". *)
let trust_error_wording ~plural error =
  (if plural then "Failed to trust hooks: "
   else "Failed to trust hook: ") ^ error

(* ---- plugins / marketplace ---- *)
let plugin_error_wording = function
  | `Marketplace_add e -> "Failed to add marketplace: " ^ e
  | `Marketplace_remove e -> "Failed to remove marketplace: " ^ e
  | `Marketplace_upgrade e -> "Failed to upgrade marketplace: " ^ e
  | `Plugin_install e -> "Failed to install plugin: " ^ e
  | `Plugin_uninstall e -> "Failed to uninstall plugin: " ^ e

(* Remote sections: vertical layout; labels OpenAI
   Curated / Workspace / Shared with me by kind
   workspace/shared-with-me.  Additional sections fetched
   after local list; sharing-disabled error targets
   shared-with-me. *)
let remote_section_label = function
  | "workspace" -> "Workspace"
  | "shared-with-me" -> "Shared with me"
  | _ -> "OpenAI Curated"

(* plugin_remote_section_error_next_step classification
   in order (substring, ASCII-lowercased upstream):
   api-key auth; authentication/not signed/logged in;
   plugins/sharing disabled feature; workspace with
   access or mismatch; not found/404; old build/update/
   stale; service unavailable/503/failed to send/any
   request/status mention; disabled by admin; plugin
   disabled only for the Shared with me section; else
   no next step (message stays the bare error). *)
let contains_sub hay needle =
  let lh = String.length hay and ln = String.length needle in
  let rec go i = i + ln <= lh && (String.sub hay i ln = needle || go (i+1)) in
  ln = 0 || go 0

let plugin_error_next_step ~label error =
  let e = String.lowercase_ascii error in
  if contains_sub e "api key auth is not supported" then
    "Sign in with ChatGPT auth; API key auth cannot load remote plugin catalogs"
  else if contains_sub e "authentication required"
          || contains_sub e "not signed in"
          || contains_sub e "not logged in" then
    "Sign in to ChatGPT, then try loading this section again"
  else if contains_sub e "codex plugins are disabled"
          || contains_sub e "plugin sharing is disabled"
          || contains_sub e "plugin sharing is not enabled"
          || contains_sub e "feature disabled" then
    "Ask a workspace admin to enable Codex plugins or plugin sharing"
  else if contains_sub e "workspace"
          && (contains_sub e "access"
              || contains_sub e "mismatch") then
    "Switch to the matching workspace or ask the sharer for access"
  else if contains_sub e "not found" || contains_sub e "status 404" then
    "Check that you are signed in to the correct workspace and still have access"
  else if contains_sub e "old build" || contains_sub e "update codex"
          || contains_sub e "stale" then
    "Update Codex, then try opening the shared plugin again"
  else if contains_sub e "service unavailable"
          || contains_sub e "temporarily unavailable"
          || contains_sub e "status 503"
          || contains_sub e "failed to send"
          || contains_sub e "request"
          || contains_sub e "status" then
    "Try again later; local plugin functionality is still available"
  else if contains_sub e "disabled by admin"
          || contains_sub e "admin disabled" then
    "Ask a workspace admin to confirm plugin access"
  else if label = "Shared with me"
          && contains_sub e "plugin"
          && contains_sub e "disabled" then
    "Ask the sharer or a workspace admin to confirm plugin access"
  else ""

let plugin_error_message ~label ~error =
  match plugin_error_next_step ~label error with
  | "" -> error
  | next_step -> error ^ " " ^ next_step

(* plugin_sharing_disabled_remote_section_error targets
   the shared-with-me section. *)
let plugin_sharing_disabled_error =
  ("shared-with-me", "Shared with me",
   "Enable plugin sharing for this Codex session to load \
    shared plugins")

(* hide_cli_only: remove openai-bundled marketplace from
   CLI list.  Plugin list cwd must be absolute; location
   params select exactly one location. *)
let hide_cli_marketplaces names =
  List.filter (fun n -> not (List.mem n cli_hidden_marketplaces))
    names

let plugin_cwd_plan ~is_absolute = is_absolute

(* marketplace_add_source_for_request: split a trailing
   #ref (preferred) or @ref suffix at the last separator;
   only "."/".." or ./ ../ .\\ ..\\ prefixed bases are
   resolved against cwd (lexical absolutize: "." dropped,
   ".." pops, never above root) and the suffix reattached;
   every other source (owner/repo, ~/...) is unchanged. *)
let marketplace_add_source_for_request ~cwd source =
  let split_last sep =
    let rec go i =
      if i < 0 then None
      else if source.[i] = sep then
        Some (String.sub source 0 i,
              String.sub source i (String.length source - i))
      else go (i - 1)
    in
    go (String.length source - 1)
  in
  let base, suffix =
    match split_last '#' with
    | Some _ as hit -> (match hit with
        | Some (b, s) -> (b, s) | None -> (source, ""))
    | None ->
        (match split_last '@' with
         | Some (b, s) -> (b, s)
         | None -> (source, ""))
  in
  let starts prefix =
    String.length base >= String.length prefix
    && String.sub base 0 (String.length prefix) = prefix
  in
  if base = "." || base = ".." || starts "./" || starts "../"
     || starts ".\\" || starts "..\\" then
    let unix_base =
      String.map (fun c -> if c = '\\' then '/' else c) base
    in
    let components path =
      List.filter (fun c -> c <> "" && c <> ".")
        (String.split_on_char '/' path)
    in
    let resolved =
      List.fold_left
        (fun acc comp ->
          if comp = ".." then
            (match List.rev acc with
             | _ :: rest -> List.rev rest
             | [] -> [])
          else acc @ [ comp ])
        (components cwd) (components unix_base)
    in
    "/" ^ String.concat "/" resolved ^ suffix
  else source

let marketplace_add_source_plan ~is_relative_local:_ ~cwd
    ~source =
  marketplace_add_source_for_request ~cwd source

(* ---- feedback ---- *)
(* share target eligibility, submit spawn, cloud flush,
   thread event enqueue/handle, submitted receipt.
   ZIP requires local server; changed thread/settings
   error; saved wording "Feedback ZIP saved to {path}".
   build_feedback_params: thread id + rollout path only
   with logs; tags incl. internal_safety_share_consent
   v1, turn_id when present. *)
let feedback_zip_saved path = "Feedback ZIP saved to " ^ path

let feedback_params_plan ~include_logs ~has_thread ~has_rollout =
  (has_thread, include_logs && has_rollout)

let feedback_submit_gate ~is_local ~settings_match =
  if not is_local then Error feedback_zip_local_wording
  else if not settings_match then Error feedback_changed_wording
  else Ok ()

(* ---- generic spawn shape ---- *)
(* Every fetch: clone handle+tx, spawn, typed request,
   stringify error, send loaded event with request id;
   stale results dropped by receiver generation/id. *)
let spawn_fetch_order =
  [ "clone_handle_tx"; "spawn"; "typed_request";
    "stringify_error"; "send_loaded_event" ]

let app_background_requests_catalog_pins_hold =
  mcp_inventory_thread_plan ~is_active:true ~agent_closed:true
  = false
  && sort_dedup_names [ "b"; "a"; "b" ] = [ "a"; "b" ]
  && rate_origin_forces_account Origin_recovery
  && not (rate_origin_forces_account Origin_periodic)
  && rate_timeout_plan Origin_periodic
     = Some rate_limit_reset_timeout_secs
  && rate_timeout_plan Origin_startup_prefetch = None
  && hide_cli_marketplaces [ "openai-bundled"; "mine" ] = [ "mine" ]
  && plugin_error_next_step ~label:"Workspace" "status 404 not found"
     = "Check that you are signed in to the correct workspace and still have access"
  && remote_section_label "shared-with-me" = "Shared with me"
  && feedback_params_plan ~include_logs:false ~has_thread:true
       ~has_rollout:true = (true, false)
