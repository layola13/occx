(* Agent-center rename/search keys, overview pins and
   usage refresh, plugin mentions, provider form layout
   and rate-limit refresh state.  Upstream:
   app/agent_center/input.rs (5 residual declarations),
   app/agents_overview_pins.rs (5),
   app/agents_overview_usage.rs (5),
   app/plugin_mentions.rs (5), app/provider/editor.rs (5)
   and app/rate_limit_refresh.rs (5) non-test bodies at
   52baeae.  Host app effects are explicit plans; guard
   order and constants follow upstream.  ococ overlap:
   tui_input/tui_dialog shapes registered only; no
   replacement. *)

(* Upstream declarations transcribed: rename_key,
   rename_editor_owns_key, editing_allows_hint,
   search_sort_key, command_center_key, SharedPins,
   device_file, read_device, RECHECK, RETRY,
   REFRESH_INTERVAL, AgentsOverviewUsage,
   reset_agents_overview_usage_for_backend_switch,
   refresh_agents_overview_usage,
   finish_agents_overview_usage, fetch_plugin_mentions,
   plugin_mentions_from_installed_response,
   plugin_is_eligible_for_mentions,
   plugin_mention_from_summary,
   plugin_mention_display_name, ProviderForm, FormLayout,
   active_input_mut, active_input, visible_layout,
   RateLimitRefreshState, PendingRecovery,
   RateLimitReadStatus, poll_deadline,
   invalidate_recovery *)

(* ---- app/agent_center/input.rs ---- *)

(* The editor owns plain text, any binding in its own
   keymap context, and anything the center shortcuts do
   not claim. *)
let rename_editor_owns_key ~plain_text ~editor_binding
    ~center_shortcut =
  plain_text || editor_binding || not center_shortcut

(* Rename handles list accept/cancel before editor
   bindings, unless vim editing is in progress.  Accept
   only activates online (no connection notice, not
   creating a worktree) but is consumed either way;
   editor input reports handled unless the key is a
   dispatch token. *)
let rename_key ~has_target ~editing ~list_action ~plain_text
    ~online ~editor_owns ~dispatch_token =
  if not has_target then `Unhandled
  else if not editing && list_action = Some "Cancel" then
    `Ctrl_c
  else if
    (not editing) && list_action = Some "Accept"
    && not plain_text
  then if online then `Activate else `Consumed
  else if editing || editor_owns then
    if dispatch_token then `Editor_token else `Editor
  else `Unhandled

(* Search consumes printable keys before list accept or
   agent actions; rename vim-operator-pending and
   vim-insert-escape keys allow no hint. *)
let editing_allows_hint ~editing_metadata ~renaming
    ~vim_operator_pending ~single_binding ~list_action
    ~plain_text ~vim_insert_escape ~editor_owns ~backspace_plain =
  if not editing_metadata then true
  else if renaming && vim_operator_pending then false
  else if not single_binding then true
  else if renaming && vim_insert_escape then false
  else
    match list_action with
    | Some "Cancel" -> true
    | Some "Accept" -> not plain_text
    | _ when renaming -> not editor_owns
    | _ -> (not plain_text) && not backspace_plain

(* Shift-Tab cycles search sort only when unbound by the
   list keymap and not a center shortcut.  (Upstream:
   Tab with SHIFT contained in modifiers.) *)
let search_sort_key ~is_tab ~shift_contained ~list_action
    ~center_shortcut =
  is_tab && shift_contained && list_action = None
  && not center_shortcut

(* While editing metadata, Shift-Tab press cycles
   Relevance/Created/Updated (empty search drops
   Relevance), resets history scan retaining row ids,
   scrolls to top and loads 10 more matches; Cancel
   routes to on_ctrl_c. *)
let command_center_sort_cycle ~search_empty ~current ~shift =
  let choices =
    if search_empty then [ "Created"; "Updated" ]
    else [ "Relevance"; "Created"; "Updated" ]
  in
  let index =
    match
      List.fold_left
        (fun acc (i, sort) ->
          match acc with
          | Some _ -> acc
          | None -> if sort = current then Some i else None)
        None
        (List.mapi (fun i sort -> (i, sort)) choices)
    with
    | Some i -> i
    | None -> 0
  in
  let step = if shift then List.length choices - 1 else 1 in
  List.nth choices ((index + step) mod List.length choices)

let command_center_key_plan ~editing_metadata ~sort_key
    ~is_press ~searching ~renaming ~connection_notice
    ~list_action =
  if
    editing_metadata && sort_key && is_press && searching
    && (not renaming) && not connection_notice
  then
    [ "cycle_search_sort"; "reset_history_scan_retain_rows";
      "scroll_zero"; "load_search_matches_10" ]
  else if editing_metadata && list_action = Some "Cancel" then
    [ "on_ctrl_c" ]
  else []

(* ---- app/agents_overview_pins.rs ---- *)

(* A failed first request does not authorize new
   device-only pins: Unknown is the default. *)
type shared_pins =
  | Shared_unknown
  | Shared_disabled
  | Shared_listed of string list

type device_pins = {
  dp_file : string;
  dp_ids : string list;
  dp_checks : (string * int) list;
}

let device_file device =
  Option.map (fun pins -> pins.dp_file) device

(* Update targets: shared list moves unless target is
   Device; device list moves unless target is Shared. *)
let pins_update_targets target =
  (target <> "Device", target <> "Shared")

(* read_device: a different file drops cached device
   pins; retry flag is set only while no device state
   exists and clears after the blocking read; existing
   checks survive, ids replace wholesale. *)
let read_device_plan ~current_file ~file ~has_device =
  [ (if current_file <> Some file then "clear_device"
     else "keep_device");
    (if (not has_device) || current_file <> Some file then
       "retry_device_read_true"
     else "retry_device_read_false");
    "spawn_blocking_read_ids"; "retry_device_read_false";
    "replace_ids_keep_checks" ]

(* Missing-pin checks: batch 8, known threads recheck in
   60s, retries every 10s inside a 2s deadline; retry
   order stays independent of displayed/persisted order,
   sorted by (known-refresh last, due time). *)
let pin_recheck_secs = 60
let pin_retry_secs = 10
let pin_check_batch = 8
let pin_check_deadline_secs = 2

let pin_missing_sort_key ~refresh_older ~known ~due =
  (refresh_older && known, due)

(* ---- app/agents_overview_usage.rs ---- *)

let overview_usage_refresh_interval_secs = 60

type agents_overview_usage = {
  aou_tokens : string option;
  aou_estimate : string option;
  aou_fetched_at : int option;
}

(* Backend switch keeps only entries with token
   breakdowns, clearing estimate and fetch time. *)
let reset_agents_overview_usage_for_backend_switch entries =
  List.filter_map
    (fun (id, usage) ->
      if usage.aou_tokens = None then None
      else
        Some
          ( id,
            { usage with aou_estimate = None;
              aou_fetched_at = None } ))
    entries

(* Refresh guards in order: pending request, backend
   auth, plan supports thread usage, member usage not
   hidden, a selected thread, same backend owner, not
   offline, not disabled, and cache younger than 60s
   (which schedules the next frame instead). *)
let refresh_agents_overview_usage_plan ~pending ~has_auth
    ~plan_supports ~member_hidden ~selected ~owner_matches
    ~offline ~disabled ~age_secs =
  if
    pending || (not has_auth) || (not plan_supports)
    || member_hidden || (not selected) || not owner_matches
    || offline || disabled
  then `Skip
  else
    match age_secs with
    | Some age when age < overview_usage_refresh_interval_secs ->
        `Schedule_frame_in
          (overview_usage_refresh_interval_secs - age)
    | _ -> `Fetch

let overview_usage_timeout_error =
  "dashboard usage request timed out"

(* finish only applies to the exact pending
   (thread, request) pair, and only stores into threads
   still in the overview or search matches; fetched_at
   stamps even on error. *)
let finish_agents_overview_usage_plan ~pending ~thread_id
    ~request_id ~known_thread =
  if pending <> Some (thread_id, request_id) then `Ignore
  else if not known_thread then `Clear_pending_only
  else `Store_with_fetched_at

(* A zero-credit estimate never overwrites a positive
   previous estimate for the same thread. *)
let overview_usage_estimate_accepted ~estimate_thread
    ~thread_id ~zero_credits ~previous_positive =
  estimate_thread = thread_id
  && not (zero_credits && previous_positive)

(* ---- app/plugin_mentions.rs ---- *)

(* Cloud mode sends no cwds; local cwd must be absolute.
   Request id is plugin-installed-<uuid>. *)
let fetch_plugin_mentions_plan ~cloud ~cwd_absolute ~request_id =
  if (not cloud) && not cwd_absolute then
    Error "plugin installed cwd must be absolute"
  else
    Ok
      ( "PluginInstalled",
        "plugin-installed-" ^ request_id,
        if cloud then None else Some "cwd" )

let plugin_is_eligible_for_mentions ~installed ~enabled
    ~availability =
  installed && enabled && availability <> "DisabledByAdmin"

(* Display name: trimmed interface name when non-empty,
   else the plugin name. *)
let plugin_mention_display_name ~interface_name ~name =
  match interface_name with
  | Some raw ->
      let trimmed = Codex_markdown_table_render.trim_whitespace raw in
      if trimmed <> "" then trimmed else name
  | None -> name

let plugin_mention_description ~short_description
    ~marketplace_name =
  let nonempty_trimmed = function
    | Some raw ->
        let trimmed = Codex_markdown_table_render.trim_whitespace raw in
        if trimmed <> "" then Some trimmed else None
    | None -> None
  in
  match nonempty_trimmed short_description with
  | Some _ as found -> found
  | None -> nonempty_trimmed (Some marketplace_name)

type plugin_mention = {
  pm_config_name : string;
  pm_display_name : string;
  pm_namespace : string option;
  pm_description : string option;
  pm_has_skills : bool;
  pm_mcp_server_names : string list;
  pm_app_connector_ids : string list;
}

(* Cloud mentions require a remote source, no disabled
   reason and a non-empty remote id; dots in plugin names
   become dashes because dots delimit composer mentions.
   Local mentions use plugin id and name verbatim. *)
let plugin_mention_from_summary ~marketplace_name ~cloud
    ~installed ~enabled ~availability ~source
    ~disabled_reason ~remote_plugin_id ~id ~name
    ~interface_name ~short_description =
  if
    not
      (plugin_is_eligible_for_mentions ~installed ~enabled
         ~availability)
  then None
  else
    let config_and_namespace =
      if cloud then
        if source <> "Remote" || disabled_reason <> None then
          None
        else
          match remote_plugin_id with
          | Some remote when remote <> "" ->
              Some
                ( remote,
                  String.map
                    (fun c -> if c = '.' then '-' else c)
                    name )
          | _ -> None
      else Some (id, name)
    in
    Option.map
      (fun (config_name, namespace) ->
        { pm_config_name = config_name;
          pm_display_name =
            plugin_mention_display_name ~interface_name ~name;
          pm_namespace = Some namespace;
          pm_description =
            plugin_mention_description ~short_description
              ~marketplace_name;
          pm_has_skills = false; pm_mcp_server_names = [];
          pm_app_connector_ids = [] })
      config_and_namespace

(* Installed response flattens marketplaces in order,
   dropping ineligible plugins. *)
let plugin_mentions_from_installed_response marketplaces =
  List.concat_map (fun (_name, mentions) -> mentions) marketplaces

(* ---- app/provider/editor.rs ---- *)

type provider_form = {
  pf_inputs : (string * string) list;
  pf_selected : int;
  pf_error : string option;
}

type form_layout = {
  fl_paragraph : string;
  fl_focus_row : int;
  fl_cursor : (int * int) option;
}

(* Active input is inputs[selected]; out of range (the
   Save row) is None for both shared and mutable. *)
let active_input form =
  List.nth_opt form.pf_inputs form.pf_selected
  |> Option.map snd

let active_input_mut = active_input

(* Changes compare against the displayed single-line
   value (CR removed, LF to space, trimmed), not the raw
   legacy value. *)
let provider_form_change ~original ~value =
  let displayed =
    original |> Option.value ~default:""
    |> String.map (fun c -> if c = '\n' then ' ' else c)
    |> String.split_on_char '\r' |> String.concat ""
    |> Codex_markdown_table_render.trim_whitespace
  in
  if value <> displayed then Some value else None

(* visible_layout: show as much feedback below Save as
   fits while keeping the active action visible; cursor
   shifts up by the scroll top, saturating. *)
let visible_layout_top ~selected ~input_count
    ~paragraph_height ~area_height ~focus_row =
  if selected = input_count then
    min (max 0 (paragraph_height - area_height)) focus_row
  else max 0 (focus_row + 1 - area_height)

let visible_layout_cursor ~top = function
  | Some (x, y) -> Some (x, max 0 (y - top))
  | None -> None

(* ---- app/rate_limit_refresh.rs ---- *)

type pending_recovery = {
  pr_request : int * int;
  pr_origin : string;
}

type rate_limit_refresh_state = {
  rl_next_id : int;
  rl_applied_id : int;
  rl_recovery : pending_recovery option;
  rl_periodic : (int * int) option;
  rl_last_requested_at : int option;
}

type rate_limit_read_status =
  | Read_succeeded
  | Read_failed

(* No poll deadline while a periodic or recovery request
   is in flight; otherwise last request + interval, or
   now when never requested. *)
let poll_deadline state ~interval ~now =
  if state.rl_periodic <> None || state.rl_recovery <> None
  then None
  else
    Some
      (match state.rl_last_requested_at with
       | Some last -> last + interval
       | None -> now)

(* Account changes and successful resets invalidate the
   need as well as the old response. *)
let invalidate_recovery state =
  { state with rl_recovery = None; rl_periodic = None;
    rl_last_requested_at = None }

(* finish clears a matching periodic slot first; only the
   latest request in the current generation applies. *)
let rate_limit_finish_plan state ~request_id ~generation
    ~current_generation =
  let periodic_cleared =
    state.rl_periodic = Some (request_id, generation)
  in
  ( periodic_cleared,
    generation = current_generation
    && request_id = state.rl_next_id )
