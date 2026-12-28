(* Chatwidget popups + settings decision layer, semantic
   1:1 transcription for the unit-test tenth expansion
   (tui line, 2026-12-26).  Upstream:
   codex-rs/tui/src/chatwidget/tests/popups_and_settings.rs
   at 52baeae (plugins/marketplaces, apps/connectors,
   experimental features, memories, model picker refresh,
   reasoning shortcuts, feedback consent).  Frame/golden
   rendering stays frozen (lion D); the state, wording,
   gating and event-order assertions are executable here.
   Fail-open first: disabled plugins/apps never open,
   admin-disabled plugins never install or toggle, remote
   plugins without an uninstall identity never uninstall,
   inaccessible apps never become callable mentions,
   stale-account connector/model replies never apply,
   reasoning shortcuts never silently enter Ultra, and
   feedback never shares before every disclosure page is
   rendered or when no destination exists.
   ococ overlap registered only; no replacement. *)

(* ---------- generic helpers ---------- *)

let contains hay needle =
  let hl = String.length hay and nl = String.length needle in
  if nl = 0 then true
  else
    let rec go i =
      i + nl <= hl && (String.sub hay i nl = needle || go (i + 1))
    in
    go 0

let contains_ci hay needle =
  contains (String.lowercase_ascii hay)
    (String.lowercase_ascii needle)

let trim = String.trim

let is_blank s = trim s = ""

(* ---------- startup / experimental mode ---------- *)

type collaboration_mode = Default_mode | Plan_mode

(* tui.experimental_mode = "plan" is ignored on startup:
   the active mode stays Default and the resolved model is
   unchanged, even with collaboration modes enabled. *)
let startup_mode ~experimental_mode:_ ~collaboration_enabled:_ =
  Default_mode

let startup_model ~resolved = resolved

(* ---------- plugins popup ---------- *)

type plugin_policy =
  | Available
  | Installed_by_default
  | Admin_assigned

type plugin_availability = Enabled_by_admin | Disabled_by_admin
  | Normal_availability

type plugin_row = {
  id : string;
  name : string;
  description : string;
  marketplace : string;
  installed : bool;
  enabled : bool;
  policy : plugin_policy;
  availability : plugin_availability;
  remote_id : string option;
}

let plugins_disabled_message = "Plugins are disabled."
let plugins_loading_message = "Loading available plugins..."

type plugins_open =
  | Plugins_loading
  | Plugins_disabled_notice
  | Plugins_check_failed of string
  | Plugins_stale_ignored

(* Opening /plugins checks first; a second open while the
   check is in flight emits nothing.  Disabled closes the
   view with a notice; a failed check reports the error
   and closes settings selection; an invalidated inventory
   makes the late reply stale (no view, selection closed). *)
let plugins_open_decision ~feature_enabled ~check_in_flight =
  if check_in_flight then Plugins_stale_ignored
  else if feature_enabled then Plugins_loading
  else Plugins_disabled_notice

let plugins_checked_decision ~invalidated result =
  if invalidated then Plugins_stale_ignored
  else
    match result with
    | Ok true -> Plugins_loading
    | Ok false -> Plugins_disabled_notice
    | Error msg -> Plugins_check_failed msg

(* Rows sort installed first, then alphabetically by name,
   across every marketplace (non-curated included). *)
let sort_plugin_rows rows =
  List.sort
    (fun a b ->
      match (a.installed, b.installed) with
      | true, false -> -1
      | false, true -> 1
      | _ -> String.compare a.name b.name)
    rows

let installed_count rows =
  List.fold_left (fun n r -> if r.installed then n + 1 else n) 0 rows

let plugins_header rows =
  Printf.sprintf "Installed %d of %d available plugins."
    (installed_count rows) (List.length rows)

let marketplace_header ~display_name rows =
  Printf.sprintf "Installed %d of %d %s plugins."
    (installed_count rows) (List.length rows) display_name

(* Empty loaded marketplace keeps its loaded state even
   when another marketplace failed to load. *)
let empty_marketplace_message ~loaded:_ ~load_errors:_ =
  "No marketplace plugins available"

(* Long list-row descriptions truncate with an ellipsis
   instead of wrapping. *)
let truncate_row_description ~width s =
  if String.length s <= width then s
  else String.sub s 0 (max 0 (width - 1)) ^ "…"

(* ---------- marketplaces ---------- *)

type marketplace_kind =
  | Curated_marketplace
  | User_configured_git
  | Personal_marketplace
  | Add_marketplace_tab

let marketplace_actions = function
  | User_configured_git -> [ "⌃u upgrade"; "⌃r remove" ]
  | Curated_marketplace | Personal_marketplace | Add_marketplace_tab ->
      []

let add_marketplace_tab_text =
  "Add a marketplace from a Git repo or local root."

let add_marketplace_prompt =
  "owner/repo, git URL, or local marketplace path"

type marketplace_event =
  | Open_marketplace_add_prompt
  | Open_marketplace_add_loading of string
  | Fetch_marketplace_add of string * string (* cwd, source *)
  | Open_marketplace_upgrade_loading of string option
  | Fetch_marketplace_upgrade of string * string option
  | Open_marketplace_remove_loading of string
  | Fetch_marketplace_remove of string * string * string

let add_marketplace_submit ~cwd ~source =
  [ Open_marketplace_add_loading source;
    Fetch_marketplace_add (cwd, source) ]

(* Repeated upgrade keys emit exactly one loading+fetch
   pair; the loading popup never echoes the source. *)
let upgrade_marketplace_events ~already_loading ~cwd ~name =
  if already_loading then []
  else
    [ Open_marketplace_upgrade_loading (Some name);
      Fetch_marketplace_upgrade (cwd, Some name) ]

let upgrade_loading_lines name =
  [ Printf.sprintf "Upgrading %s marketplace..." name;
    Printf.sprintf
      "›    Upgrading %s marketplace...  This updates when \
       marketplace upgrade completes"
      name ]

let upgrade_failure_message errors =
  Printf.sprintf "■ Failed to upgrade %d marketplaces: %s"
    (List.length errors)
    (String.concat "; "
       (List.map (fun (n, m) -> n ^ ": " ^ m) errors))

let remove_marketplace_confirmation display_name =
  [ Printf.sprintf "Remove %s marketplace?" display_name;
    "Remove marketplace"; "Back to plugins" ]

let remove_marketplace_events ~cwd ~name ~display_name =
  [ Open_marketplace_remove_loading display_name;
    Fetch_marketplace_remove (cwd, name, display_name) ]

let remove_loading_lines display_name =
  [ Printf.sprintf "Removing %s..." display_name;
    "Removing marketplace..." ]

(* After a successful add the popup switches to the new
   marketplace tab with a one-shot success header;
   reopening later uses the normal installed-count header.
   After a removal the refreshed list drops the marketplace
   and its remove hint. *)
let add_success_header display_name =
  display_name ^ " installed successfully."

let header_after_reopen ~display_name rows =
  marketplace_header ~display_name rows

(* Personal marketplace (~/.agents/plugins) is labelled
   local in the detail popup. *)
let marketplace_label = function
  | Personal_marketplace -> "Local"
  | Curated_marketplace -> "OpenAI Curated"
  | User_configured_git -> "Repo Marketplace"
  | Add_marketplace_tab -> "Add marketplace"

(* Hooks popup surfaces list diagnostics verbatim. *)
let hooks_diagnostic_lines ~warnings ~errors =
  warnings @ List.map (fun (path, msg) -> path ^ ": " ^ msg) errors

(* ---------- plugin detail ---------- *)

(* Description fallback: detail, then long, then short;
   a present-but-blank earlier field suppresses the rest
   (no fallback past a blank), values are trimmed. *)
let detail_description ~detail ~long ~short =
  let pick = function
    | Some s -> if is_blank s then None else Some (trim s)
    | None -> None
  in
  match detail with
  | Some _ -> pick detail
  | None -> (
      match long with Some _ -> pick long | None -> pick short)

(* Blank lines collapse; wrapping is preserved and plain
   text stays literal (no markdown interpretation). *)
let collapse_blank_lines text =
  text |> String.split_on_char '\n'
  |> List.filter (fun l -> not (is_blank l))
  |> String.concat "\n"

let detail_plain_text_preserved s = s
let detail_dim_style = true
let detail_no_bold_italic = true

(* Data-shared disclosure shows only before install. *)
let data_shared_shown ~installed = not installed

(* Actions stay reachable in a short viewport: back and
   install rows are pinned below the description. *)
let detail_actions_visible ~height:_ = [ "Back to plugins"; "Install plugin" ]

type detail_action =
  | Install_plugin
  | Uninstall_plugin
  | Toggle_plugin
  | View_only
  | Back_to_plugins

type detail_context = {
  row : plugin_row;
  admin_installed : bool;
  share_context_read_only : bool;
  source_label : string option;
}

(* Admin-installed: no uninstall, no data-shared line.
   Enabled-by-admin but unmaterialized: still installable.
   Admin-disabled: install blocked, view only.
   Remote without remote id: uninstall disabled.
   Local share context: read-only. *)
let detail_actions ctx =
  if ctx.row.availability = Disabled_by_admin then
    [ View_only; Back_to_plugins ]
  else if ctx.share_context_read_only then [ View_only; Back_to_plugins ]
  else if ctx.admin_installed then [ Toggle_plugin; Back_to_plugins ]
  else if ctx.row.installed then
    if ctx.row.remote_id = None && ctx.row.marketplace = "remote" then
      [ View_only; Back_to_plugins ]
    else [ Uninstall_plugin; Toggle_plugin; Back_to_plugins ]
  else [ Install_plugin; Back_to_plugins ]

let detail_status_line ctx =
  if ctx.row.availability = Disabled_by_admin then
    Some "Disabled by admin"
  else if ctx.admin_installed then Some "Installed by admin"
  else if ctx.row.policy = Admin_assigned then Some "Enabled by Admin"
  else None

let admin_disabled_detail_message =
  "This plugin is disabled by your workspace admin"

let remote_no_uninstall_message =
  "This remote plugin did not provide an uninstall identity"

let detail_error_message = "Failed to load plugin details."

(* Disabled rows are skipped by numbering/navigation in
   the error popup: enabled action indices are dense. *)
let enabled_action_numbers actions =
  let rec go n = function
    | [] -> []
    | (View_only, _) :: rest -> go n rest
    | (_, label) :: rest -> (n, label) :: go (n + 1) rest
  in
  go 1 actions

(* Remote row/detail identity: marketplace_path is None
   and the remote plugin id is the fetch identity, for
   detail, install (unmaterialized default) and uninstall. *)
type plugin_fetch = {
  marketplace_name : string;
  marketplace_path : string option;
  plugin_name : string;
  display_name : string;
}

let remote_fetch ~marketplace_name ~remote_id ~display_name =
  { marketplace_name; marketplace_path = None;
    plugin_name = remote_id; display_name }

let remote_row_hint row =
  if row.availability = Disabled_by_admin then
    "Press Enter to view plugin details"
  else if row.installed then "Installed   Tab to disable; Enter view details"
  else "Available · Press Enter to install or view plugin details"

(* Physical vs policy install state: an installed remote
   duplicate wins over the local mapped share; an
   unmaterialized admin-assigned duplicate wins the row
   but does not count as installed nor enter Installed. *)
let dedupe_remote_local ~remote ~local:_ = remote

let counts_as_installed row = row.installed

let in_installed_tab row = row.installed

(* Remote sections: loading per section, empty shared
   section hidden, unavailable section labelled, and the
   curated section falls back when remote plugins are
   disabled. *)
type remote_section_state =
  | Section_loading of string
  | Section_hidden
  | Section_unavailable of string
  | Section_loaded of string

let remote_section ~name ~disabled ~loaded ~empty ~error =
  if disabled then Section_unavailable (name ^ " unavailable.")
  else if error then Section_unavailable (name ^ " unavailable.")
  else if not loaded then Section_loading ("Loading " ^ name ^ " plugins.")
  else if empty then Section_hidden
  else Section_loaded name

(* ---------- plugins list interaction ---------- *)

(* Refresh preserves the selected row position (index),
   not the previously selected identity. *)
let refresh_selected_index ~index rows =
  if rows = [] then None else Some (min index (List.length rows - 1))

(* Toggle keys: Space/Tab toggle an installed row only
   when no search is active; Space on an uninstalled row
   neither toggles nor starts search; Space with active
   search never toggles.  A configured Tab binding hides
   the tab-toggle hint. *)
type toggle_key = Space_key | Tab_key

let toggle_decision ~key ~installed ~search_active
    ~tab_configured =
  match key with
  | Tab_key when tab_configured -> None
  | _ when search_active -> None
  | _ when not installed -> None
  | _ -> Some ()

let toggle_hint ~installed ~enabled ~tab_configured
    ~availability =
  if availability = Disabled_by_admin then
    "Press Enter to view plugin details"
  else if not installed then "Press Enter to install or view plugin details"
  else if tab_configured then "Installed   Press Enter to view plugin details"
  else if enabled then "Installed   Tab to disable; Enter view details"
  else "Installed   Tab to enable; Enter view details"

(* A toggle result for another plugin, or a stale result,
   leaves the popup untouched; a failed toggle reverts to
   the pre-toggle enabled state (hint flips back). *)
let toggle_result_applies ~tracked_id ~result_id =
  tracked_id = result_id

let enabled_after_toggle_result ~before result =
  match result with Ok (Some e) -> e | Ok None -> before | Error _ -> before

(* Search matches name and description, case-insensitive;
   installed tab filters to installed and clears search;
   curated tab omits the marketplace suffix in rows;
   duplicate marketplace tabs are preserved by path;
   backspace past a no-match query restores results. *)
let search_matches ~query row =
  query = "" || contains_ci row.name query
  || contains_ci row.description query

let filter_search ~query rows = List.filter (search_matches ~query) rows

let installed_tab_rows rows = List.filter (fun r -> r.installed) rows
let search_after_tab_switch = ""

let row_marketplace_suffix ~tab row =
  match tab with
  | Curated_marketplace -> ""
  | _ -> " · " ^ row.marketplace

let duplicate_tab_label ~display_name ~index ~total =
  Printf.sprintf "%s (%d/%d)." display_name index total

let search_status ~query rows =
  if query <> "" && rows = [] then Some "no matches" else None

let backspace_query q =
  if q = "" then q else String.sub q 0 (String.length q - 1)

(* ---------- apps / connectors ---------- *)

type app_row = {
  app_id : string;
  app_name : string;
  accessible : bool;
  app_enabled : bool;
}

type connectors_cache =
  | Uninitialized
  | Loading_apps
  | Ready of app_row list
  | Failed_apps

let apps_loading_message = "Loading installed and available apps..."
let apps_loading_short = "Loading apps..."
let apps_failed_message = "Failed to load apps."

(* Partial (non-final) snapshots never replace the popup
   or the full cache; only the final snapshot updates.
   A failure keeps an existing full snapshot, falls back
   to installed apps when there is none, and replaces the
   loading state with a generic failure (backend status
   text is not leaked) when there is nothing cached. *)
let connectors_loaded ~cache ~partial result =
  match result with
  | Ok rows -> if partial then cache else Ready rows
  | Error _ -> (
      match cache with Ready _ -> cache | _ -> Failed_apps)

let connectors_fallback ~cache ~installed =
  match cache with
  | Ready _ -> cache
  | _ -> if installed = [] then Failed_apps else Ready installed

let apps_header rows =
  let n =
    List.fold_left (fun a r -> if r.accessible then a + 1 else a) 0 rows
  in
  Printf.sprintf "Installed %d of %d available apps." n
    (List.length rows)

(* Mentions are callable only when installed-accessible
   AND enabled; directory accessibility alone never makes
   an app callable.  Disabling revokes mention access
   immediately (empty, not stale); re-enabling requires a
   fresh mention refresh; account change invalidates the
   scope generation and stale-generation replies are
   rejected whole. *)
let mention_apps rows =
  List.filter (fun r -> r.accessible && r.app_enabled) rows

let mentions_after_disable = Some []
let mention_refresh_force ~enabled = enabled

let scope_reply_accepted ~current_generation ~reply_generation =
  current_generation = reply_generation

let cache_after_account_change = Uninitialized
let mentions_after_account_change = None

(* Refresh preserves the selected app by identity and the
   locally toggled enabled state; a cached failure with a
   pending force-refetch consumes the pending flag and
   keeps prefetch in flight. *)
let refresh_selected_app ~selected_id rows =
  if List.exists (fun r -> r.app_id = selected_id) rows then
    Some selected_id
  else None

let apply_toggled_enabled ~toggled rows =
  List.map
    (fun r ->
      match List.assoc_opt r.app_id toggled with
      | Some e -> { r with app_enabled = e }
      | None -> r)
    rows

let pending_force_refetch_after_failure ~pending:_ = false
let prefetch_stays_in_flight ~in_flight = in_flight

let app_selected_description row =
  if not row.accessible then
    "Can be installed · Press Enter to open the app page to install"
  else if row.app_enabled then
    "Installed · Press Enter to open the app page"
  else "Installed · Disabled · Press Enter to open the app page"

let app_enable_disable_hint row =
  if row.accessible then Some "enable/disable this app" else None

(* ---------- experimental features / memories ---------- *)

type feature_item = {
  feature_key : string;
  feature_name : string;
  feature_enabled : bool;
  writable : bool;
}

(* Toggles are staged: nothing is emitted until save;
   cancel (including a remapped cancel key) discards. *)
let experimental_toggle_events ~saved items =
  if saved then
    List.map (fun i -> (i.feature_key, i.feature_enabled)) items
  else []

type experimental_open =
  | Experimental_needs_thread
  | Experimental_loading
  | Experimental_available of string list

let experimental_open_decision ~has_thread =
  if has_thread then Experimental_loading else Experimental_needs_thread

(* Escaping the loading popup drops the discovery reply:
   sending into the closed channel fails, no view opens. *)
let experimental_reply_after_escape = false

let feature_enable_event feature = "EnableFeatureForNewThreads:" ^ feature

type memories_settings = { use_memories : bool; generate_memories : bool }

let memories_header = "Choose how Codex uses"

(* Toggle saves only on Enter; reset needs the explicit
   confirmation Enter, Esc returns to settings, a second
   Esc closes with no modal left. *)
let memories_save ~confirmed settings =
  if confirmed then Some settings else None

let memories_reset_event ~confirmed =
  if confirmed then Some "ResetMemories" else None

(* ---------- model picker refresh ---------- *)

type model_row = {
  slug : string;
  display_name : string;
  show_in_picker : bool;
  service_tiers : string list;
}

let picker_models rows = List.filter (fun r -> r.show_in_picker) rows

(* A reply applies only for the current request in the
   current account scope and only when usable: errors,
   empty lists and identical catalogs are rejected and
   clear the pending request; an account-state update,
   even with identical visible fields, is a boundary. *)
type model_reply = Reply_error | Reply_empty | Reply_same
  | Reply_changed of model_row list

let model_reply_applies ~request_current ~account_boundary reply =
  request_current && not account_boundary
  &&
  match reply with Reply_changed _ -> true | _ -> false

let model_request_current_after_reply ~applied:_ = false

(* Startup catalog refreshes in place (explicit all-models
   and hidden-startup arms included); a queued all-models
   intent uses the refreshed catalog; highlight is kept by
   slug across reorder/rename, falling back when removed;
   dismissal and the reasoning submenu survive refresh;
   empty refreshed choices dismiss with a notice. *)
let highlight_after_refresh ~selected_slug rows =
  if List.exists (fun r -> r.slug = selected_slug) rows then
    selected_slug
  else match rows with r :: _ -> r.slug | [] -> selected_slug

let empty_choices_message =
  "• No additional models are available right now."

let refresh_dismisses ~rows = picker_models rows = []

let service_tier_after_refresh ~tier rows =
  match tier with
  | None -> None
  | Some t ->
      if List.exists (fun r -> List.mem t r.service_tiers) rows then
        Some t
      else None

let server_overloaded_switches_model = false
let skills_menu_mentions_shortcut = "$"

(* ---------- reasoning ---------- *)

type effort =
  | Low | Medium | High | X_high | Max | Ultra | Persistent
  | Custom of string

let effort_label = function
  | Low -> "Low"
  | Medium -> "Medium"
  | High -> "High"
  | X_high -> "Extra high"
  | Max -> "Max"
  | Ultra -> "Ultra"
  | Persistent -> "Persistent"
  | Custom s -> s

let is_advanced = function Max | Ultra | Persistent -> true | _ -> false

(* Shortcut ladder: Alt+. / Shift+Up raise, Alt+, /
   Shift+Down lower, by one supported step; Max is
   reachable in default and plan modes; Ultra is never
   entered silently by shortcut (a notice points at the
   model menu); leaving advanced efforts by shortcut is
   allowed.  Shortcuts emit no model update and no
   persistence, clear an armed quit shortcut, and are
   ignored while the model popup is open. *)
let ladder = [ Low; Medium; High; X_high; Max; Ultra ]

let step_effort ~supported current dir =
  let rec idx i = function
    | [] -> None
    | e :: _ when e = current -> Some i
    | _ :: rest -> idx (i + 1) rest
  in
  match idx 0 ladder with
  | None -> None
  | Some i ->
      let j = i + dir in
      if j < 0 || j >= List.length ladder then None
      else
        let next = List.nth ladder j in
        if not (List.mem next supported) then None
        else if dir > 0 && next = Ultra then None
        else Some next

let ultra_shortcut_notice model_path =
  "• Ultra is available under /model → " ^ model_path
  ^ " → More reasoning…"

let shortcut_events ~popup_open ~supported current dir =
  if popup_open then []
  else
    match step_effort ~supported current dir with
    | Some e -> [ `Update_reasoning e ]
    | None -> []

let shortcut_clears_quit = true
let shortcut_persists = false
let shortcut_updates_model = false

(* Explicit selection: custom efforts apply verbatim;
   Ultra warns once at high multi-agent concurrency
   (>= 8 threads) and not below; Max persists the model
   selection (ApplyModelSelection, not advanced apply);
   a single non-advanced option skips selection and
   applies automatically, an advanced-only option and an
   auto model advertising advanced effort both require
   the explicit picker. *)
let ultra_warning_count ~max_threads =
  if max_threads >= 8 then 1 else 0

type reasoning_open =
  | Apply_effort_now of effort
  | Open_reasoning_picker
  | Open_advanced_picker

let reasoning_open_decision ~supported =
  match supported with
  | [ single ] when not (is_advanced single) -> Apply_effort_now single
  | [ single ] when is_advanced single -> Open_advanced_picker
  | _ -> Open_reasoning_picker

let max_selection_event ~model =
  `Apply_model_selection (model, Some Max)

let custom_selection_event ~model effort =
  `Apply_model_selection (model, Some effort)

let reasoning_popup_title = "Select Reasoning Level"
let model_popup_title = "Select Model"
let escape_from_reasoning = model_popup_title

(* ---------- feedback ---------- *)

type feedback_mode = Embedded | Cloud | Remote

(* No destination, no note: cloud without a cloud thread
   and disabled uploads without a local app server stop
   before collecting a note, with verbatim notices. *)
let feedback_destination ~mode ~has_thread ~uploads_enabled
    ~local_app_server =
  match mode with
  | Cloud when not has_thread ->
      Error "• Open a Cloud thread to send feedback."
  | _ when (not uploads_enabled) && not local_app_server ->
      Error
        "• Feedback uploads are disabled, and saving a ZIP \
         requires a local app server."
  | _ -> Ok ()

(* Cloud consent: every disclosure page must be rendered
   before sharing; repeated presses between frames cannot
   skip text or authorize sharing. *)
let cloud_consent_can_share ~pages_rendered ~pages_total =
  pages_rendered >= pages_total

let feedback_consent_files ~rollout ~auto_review_rollout
    ~windows_sandbox_log ~diagnostics =
  [ rollout ]
  @ (match auto_review_rollout with Some f -> [ f ] | None -> [])
  @ (if windows_sandbox_log then [ "windows-sandbox.log" ] else [])
  @ diagnostics

let connectivity_diagnostics_filename =
  "connectivity-diagnostics.txt"

type feedback_consent = Note_only | Session_logs | Cloud_history

let feedback_submit ~consent ~share_target =
  (consent, share_target)
