(* Legacy key actions, provider write notices, reasoning
   replay, background reconnect, replay filtering, safety
   recourse, server-version notice and sidebar image
   actions.  Upstream: app/input/legacy.rs (3 residual
   declarations), app/provider/write.rs (3),
   app/reasoning_replay.rs (3),
   app/reconnect/background.rs (3), app/replay_filter.rs
   (3), app/safety_recourse.rs (3),
   app/server_version_notice.rs (3) and
   app/sidebar_document/image_actions.rs (3) non-test
   bodies at 52baeae.  Host effects are explicit plans;
   wording and guard order follow upstream.  ococ overlap:
   tui_input/mini shapes registered only; no replacement. *)

(* Upstream declarations transcribed:
   handle_shared_app_keymap_action, finish_key_action,
   confirm_running_task_exit, SAVING_VIEW, SaveNotice,
   affected_catalog, ReasoningReplay, before_event,
   owns_event, backend_disconnected,
   finish_background_reconnect,
   bootstrap_for_backend_switch,
   snapshot_has_pending_interactive_request,
   omit_resolved_misalignment_errors,
   omit_completed_agent_deltas, supports_server,
   continue_with_rewrite, finish_rewrite,
   refresh_server_version_overview_notice,
   initialize_server_version_notice,
   update_server_version_overview_notice, MESSAGE,
   SHORT_MESSAGE, BUTTON_WIDTH *)

(* ---- app/input/legacy.rs ---- *)

let handle_shared_app_keymap_action_plan = function
  | None -> (false, `No_dispatch)
  | Some action -> (true, `Finish_key_action action)

(* Recover: a non-archived view resumes directly; unarchive
   failure resumes on a non-Cloud active-writer error, or
   when another client already restored it ("no archived
   rollout found for thread id ..." and thread_read ok);
   otherwise the failure is reported.  Interrupt loops back
   through composer dispatch unless exit/side-return
   handled it. *)
let finish_key_action_plan = function
  | "Handled" -> `Return
  | "Recover" -> `Recover_archived
  | "SelectAdjacent" -> `Select_adjacent
  | "Interrupt" -> `Confirm_exit_or_redispatch
  | "OpenWarnings" -> `Verify_daemon_then_open_warnings
  | "AdvanceConversation" -> `Advance_conversation
  | _ -> `Return

let unarchive_already_restored_message thread_id =
  "no archived rollout found for thread id " ^ thread_id

let unarchive_failure_message error =
  "Failed to unarchive thread: " ^ error

(* Only local-daemon Ctrl-C press with no overlay, modal or
   popup, empty composer and no side parent prompts.
   Background is offered only without a running side thread
   or queued follow-ups. *)
let confirm_running_task_exit_plan ~local_daemon ~overlay
    ~modal_or_popup ~composer_empty ~side_parent ~ctrl_c_press
    ~running ~side_running ~queued =
  if
    not
      (local_daemon && not overlay && not modal_or_popup
       && composer_empty && not side_parent && ctrl_c_press)
  then `No_prompt
  else if not running then `No_prompt
  else
    `Prompt
      ( "Task is still running",
        "Choose what happens to the current task.",
        (not side_running) && not queued )

let running_task_exit_items =
  [ ("Cancel task", "Stop the current task and stay in Codex");
    ("Run in background",
     "Exit Codex and leave the task running");
    ("Exit", "Stop the current task and exit Codex") ]

(* ---- app/provider/write.rs ---- *)

let saving_view = "model_provider_saving"

type save_notice =
  | Saved of string
  | Selected of { revision : string; message : string }
  | Unconfirmed_create

(* A pure display rename of a custom gateway (name only,
   no base_url/env_key) affects no catalog. *)
let affected_catalog_plan ~is_settings ~provider
    ~custom_gateway_name_only_rename =
  if not is_settings then None
  else
    match provider with
    | None -> None
    | Some id ->
        if custom_gateway_name_only_rename then None
        else Some id

(* ---- app/reasoning_replay.rs ---- *)

type reasoning_replay = {
  rr_started : (string * string) option;
  rr_parts : (string list * string list) option;
}

(* Typed reasoning starts restore their origin before the
   owned-event restore runs. *)
let reasoning_before_event_plan ~is_reasoning_start ~owns =
  ( (if is_reasoning_start then `Remember_typed_reasoning
     else `No_remember),
    if owns then `Restore else `No_restore )

let reasoning_owns_event ~started ~event_kind ~turn_id
    ~item_id =
  match started with
  | None -> false
  | Some (started_turn, started_item) ->
      List.mem event_kind
        [ "ItemStarted"; "ReasoningSummaryTextDelta";
          "ReasoningTextDelta"; "ReasoningSummaryPartAdded" ]
      && turn_id = started_turn && item_id = started_item

(* ---- app/reconnect/background.rs ---- *)

(* An existing background reconnect is left alone; the
   selected backend and non-local-daemon targets never
   spawn one.  Disconnect cleanup always runs first. *)
let backend_disconnected_plan ~already_reconnecting
    ~is_selected ~has_settings ~local_daemon =
  if already_reconnecting then `Noop
  else if is_selected || not has_settings || not local_daemon
  then `Disconnect_cleanup_only
  else `Disconnect_and_spawn_background_reconnect

let finish_background_reconnect_steps =
  [ "clear_disconnected_overview";
    "install_reconnected_session"; "register_reconnected_backend";
    "refresh_agents_overview_threads"; "resume_events" ]

let bootstrap_unavailable_message =
  "The connection for this conversation is unavailable. \
   Open the session picker again."

let bootstrap_local_daemon_unavailable_message =
  "The local daemon is unavailable."

(* A cancelled opening propagates; a local-daemon transport
   error falls through to background reconnect; other
   errors bail, as does any non-local-daemon failure. *)
let bootstrap_for_backend_switch_plan ~accepts_requests
    ~prepare ~local_daemon =
  match (accepts_requests, prepare) with
  | true, `Ok -> `Bootstrap
  | true, `Canceled -> `Propagate_cancel
  | true, `Transport_error when local_daemon ->
      `Background_reconnect
  | true, _ -> `Bail_prepare_failed
  | false, _ when local_daemon -> `Background_reconnect
  | false, _ -> `Bail_unavailable

(* ---- app/replay_filter.rs ---- *)

let pending_interactive_request_kinds =
  [ "CommandExecutionRequestApproval";
    "FileChangeRequestApproval"; "McpServerElicitationRequest";
    "PermissionsRequestApproval"; "ToolRequestUserInput" ]

let snapshot_has_pending_interactive_request kinds =
  List.exists
    (fun kind -> List.mem kind pending_interactive_request_kinds)
    kinds

(* Misalignment errors from turns other than the latest are
   dropped from events and cleared from turn records. *)
let omit_resolved_misalignment_plan ~turn_id ~latest_turn
    ~is_misalignment =
  is_misalignment && turn_id <> latest_turn

(* Scanning backwards, agent-message deltas of a completed
   item drop until any other event breaks the run. *)
let omit_completed_agent_deltas events =
  let completed = ref [] in
  let kept =
    List.fold_left
      (fun acc event ->
        match event with
        | `Item_completed_agent key ->
            completed := key :: !completed;
            event :: acc
        | `Agent_delta key ->
            if List.mem key !completed then acc
            else event :: acc
        | `Other ->
            completed := [];
            event :: acc)
      [] (List.rev events)
  in
  kept

(* ---- app/safety_recourse.rs ---- *)

(* Remote servers before 0.151.0 ignore the turn trigger;
   an unknown version supports only the embedded server. *)
let supports_server_plan ~version ~embedded =
  match version with
  | None -> embedded
  | Some (major, minor, patch) ->
      (major, minor, patch) >= (0, 151, 0)

let continue_with_rewrite_guards ~supported ~active_is_thread
    ~root_is_thread ~last_turn_matches ~turn_pending_or_running
    ~queued =
  supported && active_is_thread && root_is_thread
  && last_turn_matches && not turn_pending_or_running
  && not queued

let rewrite_permissions_updating_message =
  "permissions are still updating"

let rewrite_blocked_turn_stale_message =
  "the blocked turn is no longer the latest turn"

(* Success with a running turn, or a recovered transport
   error with an attached fork, returns silently; other
   failures report the sanitized prompt.  The prompt
   returns to the composer only on the active fork. *)
let finish_rewrite_plan ~result ~turn_running
    ~transport_recovered ~attached_fork ~fork_active ~prompt =
  match result with
  | `Ok when turn_running -> `Return
  | `Ok -> `Restore_if_fork_active fork_active
  | `Error _ when transport_recovered && attached_fork -> `Return
  | `Error _ ->
      `Report
        ("Couldn\226\128\153t start a new chat for this \
          rewrite. " ^ prompt)

(* ---- app/server_version_notice.rs ---- *)

(* A disabled notice clears pending and seen state; the
   server version strips a leading 'v'. *)
let refresh_server_version_notice_plan ~enabled ~version =
  let stripped =
    match version with
    | Some v when String.length v > 0 && v.[0] = 'v' ->
        Some (String.sub v 1 (String.length v - 1))
    | other -> other
  in
  ((if enabled then `Keep else `Clear_pending_and_seen), stripped)

let initialize_server_version_notice_plan ~embedded = not embedded

(* Guidance " · /daemon" only for a local daemon with
   DaemonUpdates enabled; Older is "<", Different is "≠". *)
let update_server_version_notice_plan ~client ~server
    ~local_daemon ~daemon_updates ~kind =
  match (server, kind) with
  | None, _ | _, None -> None
  | Some server, Some kind ->
      let comparison = if kind = "Older" then "<" else "\226\137\160" in
      let guidance =
        if local_daemon && daemon_updates then " \194\183 /daemon"
        else ""
      in
      Some
        (Printf.sprintf "Service v%s %s Codex CLI v%s%s" server
           comparison client guidance)

(* ---- app/sidebar_document/image_actions.rs ---- *)

let image_preview_unavailable_message =
  "Image preview unavailable in this terminal"

let image_preview_unavailable_short_message =
  "Image preview unavailable"

let image_action_button_width = 21
