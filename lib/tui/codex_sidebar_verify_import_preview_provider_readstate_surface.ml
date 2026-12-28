(* Sidebar pointer input, user-verification requests,
   external-agent config import, Windows file preview,
   provider selection and thread read state.  Upstream:
   app/sidebar_input.rs (4 residual declarations),
   app/user_verification_requests.rs (4),
   app_server_session/external_agent_config.rs (4),
   app_server_session/fs/windows_preview.rs (4),
   app_server_session/provider_selection.rs (4) and
   app_server_session/read_state.rs (4) non-test bodies
   at 52baeae.  Host app/server effects are explicit
   plans; wording and guard order follow upstream.  ococ
   overlap: tui_input/mini shapes registered only; no
   replacement. *)

(* Upstream declarations transcribed: SidebarPress,
   PointerResult, SidebarAction, handle_sidebar_input,
   PendingVerification, UserVerificationAttempt,
   note_request, cancel_thread,
   external_agent_config_detect,
   external_agent_config_import,
   external_agent_config_import_in_progress,
   consume_external_agent_config_import_completion,
   PreviewError, WindowsPreview, can_start, read_pinned,
   explicit_provider,
   client_provider_override_for_new_chats,
   explicit_model_provider, history_model_provider,
   remember_read_state, freeze_viewed_receipt,
   viewed_revision, acknowledge_read *)

(* ---- app/sidebar_input.rs ---- *)

type sidebar_press = {
  sp_parent : string option;
  sp_state : string;
  sp_target : string;
  sp_area : int * int * int * int;
  sp_button : string;
}

type sidebar_action =
  | Sidebar_file of string
  | Sidebar_step_tab of int
  | Sidebar_activate_tab of string
  | Sidebar_close_tab of string
  | Sidebar_open_chooser
  | Sidebar_hide
  | Sidebar_restore

type pointer_result =
  | Pointer_consumed
  | Pointer_unhandled
  | Pointer_continue
  | Pointer_chooser of string
  | Pointer_action of sidebar_action

(* Without conversation focus or an available chooser the
   press clears and input is unhandled.  Mouse results:
   Consumed/Unhandled return at once, Continue falls to
   keyboard handling, Action/Chooser dispatch. *)
let handle_sidebar_input_plan ~focus_available
    ~chooser_available ~pointer =
  if (not focus_available) || not chooser_available then
    `Clear_press_unhandled
  else
    match pointer with
    | Pointer_consumed -> `Handled
    | Pointer_unhandled -> `Unhandled
    | Pointer_continue -> `Keyboard
    | Pointer_chooser _ -> `Chooser_action
    | Pointer_action _ -> `Sidebar_action

(* ---- app/user_verification_requests.rs ---- *)

type pending_verification = {
  pv_params : string;
  pv_attempt : string option;
  pv_cancelled : bool;
}

type user_verification_attempt = {
  uva_id : string;
  uva_params : string;
  uva_cancelled : bool;
}

(* Dropping a pending verification cancels its token. *)
let pending_verification_drop pending =
  { pending with pv_cancelled = true }

(* Only UserVerification elicitations register, keyed by
   (thread, server, request). *)
let note_request_plan ~is_user_verification ~thread_id
    ~server_name ~request_id =
  if is_user_verification then
    Some (thread_id, server_name, request_id)
  else None

(* Cancelling a thread discards its pending entries and
   returns (server, request) pairs; other threads stay.
   Dropping entries cancels their tokens. *)
let cancel_thread pending thread_id =
  let discarded, kept =
    List.partition
      (fun ((pending_thread, _, _), _) ->
        pending_thread = thread_id)
      pending
  in
  ( List.map
      (fun ((_, server, request), _) -> (server, request))
      discarded,
    kept )

let retain_verification_threads pending keep =
  List.filter (fun ((thread, _, _), _) -> keep thread) pending

(* ---- app_server_session/external_agent_config.rs ---- *)

let external_agent_config_detect_plan =
  ( "ExternalAgentConfigDetect",
    "externalAgentConfig/detect failed during external agent \
     import" )

(* Import refuses while one is in progress; source is
   cli, provider_id carries the migration source. *)
let external_agent_config_import_plan ~in_progress
    ~migration_source =
  if in_progress then `Bail_in_progress
  else
    `Import
      ("ExternalAgentConfigImport", Some "cli",
       Some migration_source)

(* Poisoned locks recover inner state for both checks. *)
let external_agent_config_import_in_progress pending =
  pending <> None

(* Completion consumes only the exact pending import id. *)
let consume_external_agent_config_import_completion pending
    import_id =
  if pending <> Some import_id then (pending, false)
  else (None, true)

(* ---- app_server_session/fs/windows_preview.rs ---- *)

type preview_error =
  | Preview_timeout
  | Preview_temporary
  | Preview_too_large
  | Preview_outside_workspace

let preview_error_message = function
  | Preview_timeout -> "Preview timed out"
  | Preview_temporary -> "Preview temporarily unavailable"
  | Preview_too_large -> "File exceeds the 8 MiB preview limit"
  | Preview_outside_workspace ->
      "File is outside the current workspace"

type windows_preview = {
  wp_tab_changed_ok : bool;
  wp_slot_permits : int;
}

(* One preview slot; can_start needs a live tab watch and
   a free permit. *)
let windows_preview_new =
  { wp_tab_changed_ok = true; wp_slot_permits = 1 }

let windows_preview_can_start preview =
  preview.wp_tab_changed_ok && preview.wp_slot_permits <> 0

(* Read requires local Windows file tab support and a
   local file, else unavailable/temporary. *)
let windows_preview_read_plan ~supports_tabs ~has_file =
  if not supports_tabs then `Unavailable_windows
  else if not has_file then `Error Preview_temporary
  else `Read

(* read_pinned try-acquires the slot (temporary when
   busy) and pins handles in the spawned task.  Closing
   a tab may cancel work up to dispatch; dropping an
   accepted fs/readFile future would not stop the server
   opening the path, so tab liveness rechecks inside. *)
let read_pinned_plan ~permit_available ~tab_changed_ok =
  if not permit_available then `Error Preview_temporary
  else if not tab_changed_ok then `Error Preview_temporary
  else `Spawn_pinned_read

(* ---- app_server_session/provider_selection.rs ---- *)

(* Explicit provider: the highest layer setting
   model_provider must be SessionFlags or a named user
   profile; then the configured provider id wins. *)
let explicit_provider ~highest_layer ~provider_id =
  match highest_layer with
  | Some ("SessionFlags" | "User(profile=Some)") ->
      Some provider_id
  | _ -> None

(* A remote client forwards its local named profile.
   Embedded sessions reload that profile from disk before
   /new, so only invocation flags can pin its provider.
   Cloud never overrides. *)
let client_provider_override_for_new_chats ~mode
    ~explicit ~launch_flag =
  match mode with
  | "Cloud" -> None
  | "Remote" -> explicit
  | _ -> if launch_flag then explicit else None

(* A launch override yields to a required provider from
   the layer stack; otherwise explicit config applies. *)
let explicit_model_provider ~override_provider
    ~required_provider ~explicit =
  match override_provider with
  | Some provider ->
      Some (Option.value required_provider ~default:provider)
  | None -> explicit

(* History provider: explicit first, else effective
   config at the thread cwd; no cwd is None. *)
let history_model_provider_plan ~explicit ~has_cwd =
  match explicit with
  | Some _ -> `Explicit
  | None -> if has_cwd then `Effective_config else `None

(* ---- app_server_session/read_state.rs ---- *)

(* Remembering inserts the unread revision or removes
   the entry when the state has none. *)
let remember_read_state entries id revision =
  let entries =
    List.filter (fun (thread, _) -> thread <> id) entries
  in
  match revision with
  | Some rev -> (id, rev) :: entries
  | None -> entries

(* Freezing moves the thread's unread revision into the
   frozen receipt slot. *)
let freeze_viewed_receipt entries thread_id =
  ( List.filter (fun (thread, _) -> thread <> thread_id) entries,
    Option.map
      (fun revision -> (thread_id, revision))
      (List.assoc_opt thread_id entries) )

(* Keep the observed revision for a later visit if the
   write fails, but send it only once per focused view;
   the server notification clears successful live reads.
   Frozen receipts match only their thread. *)
let viewed_revision_plan ~frozen ~frozen_receipt ~unread
    ~attempted ~id =
  let revision =
    if frozen then
      match frozen_receipt with
      | Some (thread, revision) when thread = id ->
          Some revision
      | _ -> None
    else unread
  in
  match revision with
  | None -> (attempted, None)
  | Some revision ->
      if attempted = Some revision then (attempted, None)
      else (Some revision, Some revision)

(* Acknowledge sends ThreadReadStateUpdate Read with the
   expected revision; a conflict returns the current
   receipt and a newer result requires a fresh view. *)
let acknowledge_read_plan ~thread_id ~expected_revision =
  ( "ThreadReadStateUpdate", thread_id, expected_revision,
    "Read" )
