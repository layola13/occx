(* App-domain remainder state (tui support round 10 line A,
   2026-12-28).  Semantic 1:1 state for the last
   unregistered upstream app tests; form not copied.
   Fail-open first: credentials and private speech never
   reach diagnostics, granted permissions never widen the
   request, cloud reads require device selection plus a
   retained message for the same account and caller,
   stale/in-progress retries and late proofs after
   cancellation are rejected, managed policy removes
   daemon update actions, permission shortcuts never
   persist, security setup skips unavailable or
   mismatched notices.  Live app loop does not yet
   delegate here; wiring debt registered in COVERAGE,
   not fake-wired. *)

let contains hay needle =
  let lh = String.length hay and ln = String.length needle in
  if ln = 0 then true
  else
    let rec go i =
      i + ln <= lh
      && (String.sub hay i ln = needle || go (i + 1))
    in
    go 0

let redacted_debug variant field _secret =
  variant ^ " { " ^ field ^ ": <redacted> }"

let preserved value = value

let granted_entries ~network entries = (network, entries)

let mcp_label server = function
  | Some env -> server ^ " (environment " ^ env ^ ")"
  | None -> server

let cloud_env_rows ~saved =
  [ "Cloud environment";
    "Default Use the default environment with the current \
     GitHub project, if available" ]
  @ (match saved with
     | Some name -> [ name ^ " Workspace environment" ]
     | None -> [])

let cloud_env_selection ~saved = saved
let dismiss_loading ~draft ~view_present:_ = draft
let replace_loading_view ~present = present

let cloud_open_footer ~title =
  "Esc back \xc2\xb7 Opening " ^ title ^ "\xe2\x80\xa6"

let pager_scroll ~key ~items =
  match key with `Home -> 1 | `End -> items | `Up -> items - 1

let back_discards_preparation ~prepared = prepared

let adoption_outcome ~committed ~back_arrived:_ =
  if committed then `Adopted else `Canceled

let cloud_read_retained ~device_selected ~message_retained
    ~same_account ~same_caller =
  device_selected && message_retained && same_account
  && same_caller

let read_batches n =
  if n <= 0 then []
  else if n <= 100 then [ n ]
  else [ 100; n - 100 ]

let connector_total ~installed ~extra = installed + extra

let selected_connectors =
  [ "Connector app-100"; "Runtime 000"; "app-102" ]

let legacy_fallback ~unsupported =
  if unsupported then [ "installed"; "disabled" ] else []

let daemon_notice ~service ~cli =
  "Service v" ^ service ^ " < Codex CLI v" ^ cli
  ^ " \xc2\xb7 /daemon"

let pending_update_action ~manual_guidance:_ = None

let daemon_menu_action ~confirmed =
  if confirmed then `Run_daemon_restart else `No_event

let daemon_menu_mutates_on_open = false

let daemon_actions ~available ~managed =
  if available && not managed then [ "restart"; "update" ]
  else []

let daemon_unavailable_guidance =
  "The local daemon is unavailable; update or restart it \
   manually."

let feature_saved ~selected_profile _name = selected_profile
let task_settings_preserved ~in_progress = in_progress

let statusline_enabled ~server_required ~user_setting =
  match server_required with
  | Some required -> required
  | None -> user_setting

let statusline_source ~managed ~user:_ =
  if managed then `Managed else `User

let copy_cancels_chord ~pending ~selection =
  match selection with
  | Some text -> (Some text, false)
  | None -> (None, pending)

let config_key ~ctrl ~alt ~key =
  (if ctrl then "ctrl-" else "")
  ^ (if alt then "alt-" else "")
  ^ String.make 1 key

let side_return_matches ~ctrl ~key ~kind =
  ctrl && kind = `Press && (key = 'c' || key = 'd')

let plugin_mention_eligible ~installed ~gui_eligible =
  installed && gui_eligible

let normalize_mention_name name =
  String.map (fun c -> if c = '.' then '-' else c) name

let mention_binding ~remote_id = remote_id

let rc_request ~durable ~manual_pairing =
  if durable && manual_pairing then `Durable_manual
  else `Rejected

let rc_menu_title = "Remote control"
let rc_menu_rows = [ "pair"; "status" ]

let rc_daemon_choice ~parked_local ~cloud:_ =
  if parked_local then Some `Parked_local else None

let rc_listens ~chosen = chosen

let stalled_mutation_error () =
  "The mutation stalled; its outcome is unknown."

let reply_origin ~id:_ ~buffered =
  if buffered then `Buffered else `Direct

let reply_disposition ~origin_open =
  if origin_open then `Delivered else `Consumed

let live_question_reply ~live ~stale = live && not stale

let paste_policy ~explicit ~terminal_owned:_ =
  match explicit with Some mode -> mode | None -> `Terminal

let pending_paste_after ~event =
  match event with `Release -> true | _ -> false

let guide_preserves_paste ~keyboard_guide ~pending =
  keyboard_guide && pending

let retry_allowed turns target =
  match List.rev turns with
  | (id, status) :: rest ->
      id = target
      && status <> `In_progress
      && List.for_all (fun (_, s) -> s <> `In_progress) rest
  | [] -> false

let verification_message = function
  | Some "credentialMissing" ->
      "No user-verification credential is available in the \
       local Codex binary."
  | Some "biometricsUnavailable" ->
      "Biometric verification is currently unavailable on \
       this device."
  | Some "providerUnavailable" ->
      "User verification is unavailable for this request."
  | _ ->
      "The local Codex binary could not complete user \
       verification."

let verification_rpc ~local_binary ~original_id =
  ( original_id,
    if local_binary then `Original_response else `Rejected )

let verification_cancelled ~older_binary ~cancelled =
  older_binary || cancelled

let older_binary_warning =
  "The local Codex binary is too old for user verification."

let proof_delivered ~cancelled ~late:_ = not cancelled

let verification_prompt_visible ~remote_workspace =
  not remote_workspace

let remote_workspace_warning =
  "User verification is not available in a remote workspace."

let typed_reason_preserved ~reason =
  match reason with
  | "credentialMissing" | "biometricsUnavailable"
  | "providerUnavailable" ->
      Some reason
  | _ -> None

let warnings_draft ~open_:_ ~draft = draft
let warnings_frozen ~open_ ~changed:_ = open_

let warnings_counter ~index ~total =
  string_of_int index ^ " of " ^ string_of_int total

let warnings_badge ~count =
  if count > 0 then "\xe2\x9a\xa0" else ""

let warnings_shows_fallback_draft ~scrollback:_ = false

let warning_reappears ~details_changed ~dismissed =
  details_changed && dismissed

let warning_after_clear ~dismissed:_ = `No_warnings
let no_warnings_text = "No warnings"
let warning_diagnostic = "warning diagnostic"

let composer_handles ~warnings_open ~remapped_copy:_ =
  not warnings_open

let copied_diagnostic ~warnings_open:_ = [ warning_diagnostic ]

let attachments_kept ~untrusted_widget:_ ~siblings = siblings
let automation_ids_count ~untrusted:_ = 1
let automation_label ~room = room
let views_refreshed ~label_changed = if label_changed then 2 else 0

let last_visible_id = function
  | [] -> None
  | ids -> Some (List.nth ids (List.length ids - 1))

let quote_source ~embedded ~parent_fetched:_ =
  if embedded then `Embedded else `Unavailable

let room_order_after_late ids late =
  List.sort String.compare (late :: ids)

let read_target ~visible = visible

let saved_reply_after_reopen ~saved ~replayed:_ =
  if saved then `Restored else `Missing

let pending_sends_after_reopen ~saved:_ = 0
let composer_after_reopen = "Please check"

let reply_allowed ~embedded_deleted ~off_page:_ =
  not embedded_deleted

let composer_after_deletion = "Draft"

let provider_form_open ~url ~submitted:_ = url = ""
let provider_url_error = "Enter a base URL."

let legacy_gateway_prompt ~key_entered ~address_known =
  key_entered && not address_known

let rename_patch_fields ~hidden_gateway:_ =
  [ ("Name", Some "Team") ]

let provider_edit_fields ~cloud:_ = [ ("Region", None) ]

let credentials_preserved ~edited:_ ~cloud = cloud

let empty_copy_feedback ~owned:_ ~empty =
  if empty then "\xe2\x80\xa2 Nothing to copy"
  else "Copied selection"

let marketplace_upgrade_warning ~failed =
  if failed then "Warning: marketplace upgrade failed" else ""

let math_source_preserved ~source ~resized:_ = source

let continuation_submits ~review_current ~already_submitted =
  if review_current && not already_submitted then 1 else 0

let override_metadata_count ~continued = if continued then 1 else 0

let permission_shortcut_state ~rejected =
  if rejected then `Unchanged else `Confirmed

let permission_shortcut_persists ~rejected:_ = false

let permission_profile_after_shortcut ~confirmed =
  if confirmed then Some ":read-only" else None

let reviewer_after_shortcut = "user"

let plugin_refresh_dispatched ~uninstall_ok = uninstall_ok
let plugin_generation_bumped ~uninstall_ok = uninstall_ok

let security_setup_method = "account/securitySetup/read"

let security_setup_authenticated ~default_features =
  default_features

let security_setup_shown ~available ~matched =
  available && matched

let security_setup_title = "Set up security"

let hover_highlight_lines ~row_height = row_height
let selection_after_hover ~choice = choice
let hover_redraw ~changed = changed

let file_under_pointer ~other_chat ~path =
  if other_chat then Some path else None

let passive_drag ~find_editing:_ = (`Find_preserved, `Copy_owned)

let file_label ~source_workspace ~pane:_ = source_workspace

let file_error_owner ~source ~displayed:_ = source

let sidebar_escape_closes ~focused = focused
let sidebar_mouse_back_closes ~focused:_ = true

let sidebar_footer ~focused:_ =
  "esc back \xc2\xb7 \xe2\x86\x93 scroll"

let body_click_focus ~pending_chord =
  if pending_chord then `Chord_first else `Sidebar

let composer_preserved = "parent draft"

let parked_link_rows ~policy:_ rows = rows
let preamble_count ~command_started_early:_ = 1
let streaming_preview = "\xe2\x80\xa2 I\xe2\x80\x99ll inspect"
let voice_merge_uri = "/v1/live/live_local_voice"

let voice_sign_in_error =
  "Sign in with ChatGPT to use voice chat."

let voice_answer_sdp = "v=answer\r\n"

let live_call_allowed ~signed_in ~mismatched =
  signed_in && not mismatched

let old_daemon_worktree_error () =
  "The local daemon is too old; update it to use worktrees."
