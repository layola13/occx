(* App-server event thread targeting, link hover and model
   provider browser surface.  Upstream:
   app/app_server_event_targets.rs (2 non-test residual
   declarations; its inline tests stay registered),
   app/link_hover.rs (10) and app/provider.rs (10) non-test
   bodies at 52baeae.  Host app/buffer effects are explicit
   plans; routing tables, hover guard order and provider
   wording follow upstream.  ococ overlap: mini thread-view
   and tui_dialog chooser shapes registered only; targeting,
   hover and provider policy are codex surface. *)

(* ---- app/app_server_event_targets.rs ---- *)

(* ServerRequest kinds carrying a params.thread_id. *)
let thread_scoped_requests =
  [ "CommandExecutionRequestApproval"; "FileChangeRequestApproval";
    "ToolRequestUserInput"; "McpServerElicitationRequest";
    "PermissionsRequestApproval"; "DynamicToolCall" ]

let unscoped_requests =
  [ "ChatgptAuthTokensRefresh"; "AttestationGenerate";
    "ApplyPatchApproval"; "ExecCommandApproval" ]

(* server_request_thread_id: unscoped kinds and unparseable
   ids both read as None. *)
let server_request_thread_id ~kind ~thread_id ~parse_thread_id =
  if List.mem kind thread_scoped_requests then parse_thread_id thread_id
  else None

type server_notification_thread_target =
  | Thread of string
  | Invalid_thread_id of string
  | App_scoped
  | Global

(* Notification kinds whose payload always carries thread_id
   (ThreadStarted carries thread.id instead). *)
let thread_notification_kinds =
  [ "Error"; "ThreadStarted"; "ThreadStatusChanged"; "ThreadReverted";
    "ThreadArchived"; "ThreadDeleted"; "ThreadUnarchived";
    "ThreadClosed"; "ThreadSectionChanged"; "ThreadNameUpdated";
    "ThreadAttachmentUpdated"; "ThreadProjectUpdated";
    "ThreadTokenUsageUpdated"; "ThreadGoalUpdated";
    "ThreadPredictionUpdated"; "ThreadGoalCleared";
    "ThreadQueueChanged"; "ThreadSettingsUpdated"; "TurnStarted";
    "HookStarted"; "TurnCompleted"; "HookCompleted";
    "TurnDiffUpdated"; "TurnPlanUpdated"; "ItemStarted";
    "ItemGuardianApprovalReviewStarted";
    "ItemGuardianApprovalReviewCompleted"; "StrictReviewRequired";
    "ItemCompleted"; "RawResponseItemCompleted";
    "RawResponseCompleted"; "AgentMessageDelta"; "PlanDelta";
    "CommandExecutionOutputDelta"; "TerminalInteraction";
    "FileChangeOutputDelta"; "FileChangePatchUpdated";
    "ServerRequestResolved"; "McpToolCallProgress";
    "ReasoningSummaryTextDelta"; "ReasoningSummaryPartAdded";
    "ReasoningTextDelta"; "ContextCompacted"; "ModelRerouted";
    "ModelVerification"; "ModelSafetyBufferingUpdated";
    "TurnModerationMetadata"; "ThreadRealtimeStarted";
    "ThreadRealtimeItemAdded"; "ThreadRealtimeItemStarted";
    "ThreadRealtimeItemTranscriptDelta";
    "ThreadRealtimeItemCompleted"; "ThreadRealtimeTranscriptDelta";
    "ThreadRealtimeTranscriptDone"; "ThreadRealtimeOutputAudioDelta";
    "ThreadRealtimeSdp"; "ThreadRealtimeError";
    "ThreadRealtimeClosed"; "AuthRecoveryStarted";
    "AuthRecoveryCompleted"; "ThreadReadStateChanged";
    "GuardianWarning" ]

(* Optional-thread kinds: Warning without a thread is global;
   MCP oauth/status without a thread is app-scoped. *)
let app_scoped_when_threadless =
  [ "McpServerOauthLoginCompleted"; "McpServerStatusUpdated" ]

let global_notification_kinds =
  [ "ProjectChanged"; "SkillsChanged"; "AccountUpdated";
    "GatewayOAuthChanged"; "AccountRateLimitsUpdated";
    "AppListUpdated"; "EnvironmentConnected";
    "EnvironmentDisconnected"; "RemoteControlStatusChanged";
    "ExternalAgentConfigImportProgress";
    "ExternalAgentConfigImportCompleted"; "DeprecationNotice";
    "ConfigWarning"; "ThreadSearchPartial";
    "FuzzyFileSearchSessionUpdated";
    "FuzzyFileSearchSessionCompleted"; "CommandExecOutputDelta";
    "ProcessOutputDelta"; "ProcessExited"; "ThreadSampleTextDelta";
    "McpServerEventStream"; "FsChanged";
    "WindowsWorldWritableWarning"; "WindowsSandboxSetupCompleted";
    "AccountLoginCompleted" ]

(* server_notification_thread_target *)
let server_notification_thread_target ~kind ~thread_id
    ~parse_thread_id =
  let scoped thread_id =
    match parse_thread_id thread_id with
    | Some parsed -> Thread parsed
    | None -> Invalid_thread_id thread_id
  in
  if List.mem kind thread_notification_kinds then
    match thread_id with Some id -> scoped id | None -> Global
  else if kind = "Warning" then
    match thread_id with Some id -> scoped id | None -> Global
  else if List.mem kind app_scoped_when_threadless then
    match thread_id with Some id -> scoped id | None -> App_scoped
  else Global

(* ---- app/link_hover.rs ---- *)

type rect = { x : int; y : int; width : int; height : int }

let rect_contains rect ~column ~row =
  column >= rect.x && column < rect.x + rect.width && row >= rect.y
  && row < rect.y + rect.height

let rect_intersects a b =
  a.x < b.x + b.width && b.x < a.x + a.width && a.y < b.y + b.height
  && b.y < a.y + a.height

(* observe_pointer: schedule a frame only when the hovered
   sidebar target or hover areas actually changed. *)
let observe_pointer ~previous ~current ~previous_sidebar
    ~current_sidebar ~previous_areas ~current_areas =
  if previous = current then false
  else previous_sidebar <> current_sidebar
       || previous_areas <> current_areas

(* hover_pointer gate *)
let hover_pointer ~owned_screen ~overlay_active ~in_shortcut_hud
    ~pane_resize_active ~sidebar_close_active =
  owned_screen && not overlay_active && not in_shortcut_hud
  && not pane_resize_active && not sidebar_close_active

type hover_decision =
  | No_hover
  | Disclosure_area
  | Warning_notice_area
  | Status_line_link
  | Transcript_link

type hover_facts = {
  point_in_buffer : bool;
  passive : bool;
  ordinary_input : bool;
  modifiers_empty : bool;
  active_modal : bool;
  centered_dialog : bool;
  disclosure_area : bool;
  warning_notice : bool;
  status_line_contains : bool;
  painted_link_present : bool;
  select_mode : bool;
  view_present : bool;
  selection_range : bool;
  destination_present : bool;
}

(* hover_target_areas guard order: disclosure/warning first
   (inline approvals allow disclosure above the prompt),
   then ordinary-input gate, status-line painted link,
   select-mode cut, selection-range cut. *)
let hover_target_areas facts =
  if not facts.point_in_buffer then No_hover
  else if
    (not facts.passive) && facts.modifiers_empty
    && (facts.ordinary_input
        || (facts.active_modal && not facts.centered_dialog))
    && facts.disclosure_area
  then Disclosure_area
  else if (not facts.passive) && facts.warning_notice then
    Warning_notice_area
  else if not facts.ordinary_input then No_hover
  else if
    (not facts.passive) && facts.status_line_contains
    && facts.painted_link_present
  then Status_line_link
  else if (not facts.passive) && facts.select_mode then No_hover
  else if not facts.view_present then No_hover
  else if facts.selection_range then No_hover
  else if facts.destination_present then Transcript_link
  else No_hover

(* paint_hover preview label: HTTP(S) skips userinfo; if even
   the origin would clip, keep the end of host and port. *)
let hover_preview_label ~label ~scheme ~host ~after_host ~width =
  match scheme with
  | Some ("http" | "https" as scheme) ->
      if String.length scheme + 3 + String.length host >= width then
        let keep = max 0 (width - 1) in
        let start = max 0 (String.length host - keep) in
        "\226\128\166"
        ^ String.sub host start (String.length host - start)
      else scheme ^ "://" ^ after_host
  | _ -> label

(* Internal actions such as "2 replies" have no painted URL
   to preview; search/selection/prompt navigation keep
   control of their hints. *)
let paint_hover_preview ~external_url ~painted_present ~thread_link
    ~backtrack_preview ~selection_interaction ~view_interaction =
  if external_url && not painted_present && not thread_link then false
  else
    not (backtrack_preview || selection_interaction || view_interaction)

(* Preview row: one row for the entire wrapped link, from
   the pane's last two rows, avoiding link areas and cursor. *)
let hover_preview_row ~rows ~areas ~cursor_row =
  let candidates =
    match List.rev rows with
    | a :: b :: _ -> [ a; b ]
    | other -> other
  in
  List.find_opt
    (fun row ->
      (not (List.exists (rect_intersects row) areas))
      && (match cursor_row with
          | None -> true
          | Some cursor -> not (row.y <= cursor && cursor < row.y + row.height)))
    candidates

let hover_preview_width ~line_width ~row_width =
  min (line_width + 4) row_width

(* transcript_link_at / link_view_at modifier gate: only
   empty, Ctrl or Super modifiers resolve a view. *)
let link_view_modifiers_ok ~modifiers_empty ~ctrl_or_super =
  modifiers_empty || ctrl_or_super

type link_view_choice = Panel_view | Passive_view | Main_view | No_view

let link_view_at ~modifiers_ok ~panel_contains ~sidebar_present
    ~passive_contains ~passive_present ~passive_select_mode =
  if not modifiers_ok then No_view
  else if panel_contains && sidebar_present then Panel_view
  else if passive_contains then
    if (not passive_present) || passive_select_mode then No_view
    else Passive_view
  else Main_view

type passive_drag_event =
  | Draw_event
  | Focus_gained
  | Mouse_moved
  | Mouse_drag_or_up
  | Mouse_scroll
  | Other_event

type passive_drag_decision =
  | Keep_drag_noop
  | Forward_to_passive of bool (* refresh first *)
  | End_drag

(* continue_passive_link_drag: passive drags stay with their
   original view; draw/focus/move keep it armed; scroll
   forwards only while the pane geometry still matches. *)
let continue_passive_link_drag ~drag_present ~focus_available
    ~mouse_capture_disabled ~event ~can_scroll_without_refresh
    ~pane_matches ~is_up =
  if not drag_present then End_drag
  else if (not focus_available) || mouse_capture_disabled then End_drag
  else
    match event with
    | Draw_event | Focus_gained | Mouse_moved -> Keep_drag_noop
    | Mouse_drag_or_up ->
        if pane_matches then Forward_to_passive true else End_drag
    | Mouse_scroll ->
        if pane_matches then
          Forward_to_passive (not can_scroll_without_refresh)
        else End_drag
    | Other_event ->
        ignore is_up;
        End_drag

type pointer_shape = Default_shape | Resize_shape | Link_shape

type refresh_facts = {
  in_shortcut_hud : bool;
  owned_screen : bool;
  overlay_active : bool;
  divider_drag : bool;
  divider_drag_center : bool;
  focus_available : bool;
  over_divider : bool;
  divider_settled : bool;
  over_center_divider : bool;
  ordinary_input : bool;
  transcript_link_present : bool;
}

(* refresh_link_hover shape priority, plus whether the
   sidebar divider flag arms. *)
let refresh_link_hover facts =
  if facts.in_shortcut_hud || not facts.owned_screen
     || facts.overlay_active
  then (Default_shape, false)
  else if facts.divider_drag then
    (Resize_shape, not facts.divider_drag_center)
  else if facts.focus_available && facts.over_divider
          && facts.divider_settled
  then (Resize_shape, true)
  else if facts.over_center_divider then (Resize_shape, false)
  else if facts.ordinary_input && facts.transcript_link_present then
    (Link_shape, false)
  else (Default_shape, false)

(* painted_link: scan the row's OSC 8 fragments; Skip cells
   inherit the running destination; a wide glyph carries the
   link on its first column only. *)
let painted_link cells ~point_x =
  let rec go column start destination =
    if column >= Array.length cells then
      match destination with
      | None -> None
      | Some url -> Some (start, column - start, url)
    else
      let link, width = cells.(column) in
      let link = match link with `Skip -> destination | `Link url -> url in
      if link <> destination && column > point_x then
        match destination with
        | None -> None
        | Some url -> Some (start, column - start, url)
      else
        let start, destination =
          if link <> destination then (column, link)
          else (start, destination)
        in
        go (column + max 1 width) start destination
  in
  go 0 0 None

(* paint_hover_foreground: reversed cells keep their colors. *)
let paint_hover_foreground ~reversed ~hover_foreground =
  if reversed then None else hover_foreground

(* ---- app/provider.rs ---- *)

let loading_view = "model_provider_loading"
let list_view = "model_provider_list"
let create_custom_provider = "Create a custom provider or gateway"

let model_list_restart_hint =
  "Restart Codex to refresh /model. Use /exit, then run codex again."

let offline_providers_error =
  "Reconnect to the app server to browse model providers."

type selection_view = {
  view_id : string option;
  title : string option;
  subtitle : string option;
  items : string list;
  allow_input_when_disconnected : bool;
}

let back_item = "Back"

(* load_error *)
let load_error title error =
  { view_id = None; title = Some title; subtitle = Some error;
    items = [ back_item ]; allow_input_when_disconnected = true }

(* loading_with_notice / progress: destroying a popup
   invalidates its own request, even if another popup has
   the same ID (watch channel per view). *)
let loading_with_notice notice =
  ( { view_id = Some loading_view;
      title = Some "Loading model providers\226\128\166";
      subtitle = None; items = [ back_item ];
      allow_input_when_disconnected = true },
    notice )

(* refresh_list_if_present: only a modal/popup replaces the
   list view in place. *)
let refresh_list_if_present ~no_modal_or_popup ~replaced =
  if no_modal_or_popup then None
  else if replaced then Some `Load_event
  else None

type provider_summary = {
  provider_id : string;
  provider_name : string;
  can_edit : bool;
  is_openai_settings : bool;
}

(* provider_item *)
let provider_item provider default_id =
  let is_default = provider.provider_id = default_id in
  ( (if is_default then "\226\151\143 " else "\226\151\139 "),
    provider.provider_name,
    Some provider.provider_id,
    is_default )

type provider_list_labels = {
  current_label : string;
  default_label : string;
  note : string;
  can_select : bool;
  subtitle : string;
}

(* list() labels: a client launch override relabels the
   default and blocks selection. *)
let provider_list_labels ~current ~can_change_default ~client_override
    ~default_provider_id =
  let current_label =
    match current with Some id -> id | None -> "No active chat"
  in
  let default_label =
    if client_override <> None then "Server default"
    else "Default for new chats"
  in
  let note =
    match client_override with
    | Some id ->
        "This client's launch settings select " ^ id
        ^ " for new chats."
    | None when not can_change_default ->
        "The server configuration fixes the default provider."
    | None -> "Use /new to start a chat with the selected provider."
  in
  { current_label; default_label; note;
    can_select = can_change_default && client_override = None;
    subtitle =
      "Current chat: " ^ current_label ^ " \194\183 " ^ default_label
      ^ ": " ^ default_provider_id }

(* Secondary space action only on selectable non-defaults. *)
let provider_secondary_action ~can_select ~is_default =
  can_select && not is_default

(* edit_view owner watch channel: writes subscribe to the
   editor's own dismissal token. *)
let edit_view_event = `Write_settings

(* provider_hint: accept/details, optional space/set-default,
   cancel/back, joined with dim separators. *)
let provider_hint ~accept_key ~cancel_key ~select =
  let parts =
    (match accept_key with
     | Some key -> [ key ^ " details" ]
     | None -> [])
    @ (if select then [ "space set default" ] else [])
    @ (match cancel_key with
       | Some key -> [ key ^ " back" ]
       | None -> [])
  in
  String.concat " \194\183 " parts

(* details() absent-value wording per field kind. *)
let provider_field_absent kind =
  match kind with
  | "url" | "managed_url" -> "Not reported"
  | "external_auth" -> "Managed externally"
  | "variable" -> "None"
  | _ -> "Not set"

let provider_details_title = "Model provider details"
let provider_edit_action_label = "Edit configuration"

(* Details pager edit action: editable non-OpenAI only. *)
let provider_details_editable provider =
  provider.can_edit && not provider.is_openai_settings

(* Loaded-event staleness: origin backend and dismissal. *)
let provider_event_current ~origin ~backend ~dismissed_changed =
  origin = backend && not dismissed_changed
