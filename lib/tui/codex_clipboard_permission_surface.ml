(* Clipboard paste/copy feedback + permission-profile discovery.
   Upstream: chatwidget/clipboard.rs (14 residual declarations)
   and chatwidget/permission_discovery.rs (14) non-test bodies
   at 52baeae.  Widget/host effects are explicit state plus
   ordered effect lists; guard order, wording, 250ms repeat
   window and 3s flashes follow upstream.
   ococ overlap: permission.ml hybrid gate registered only. *)

(* ---- chatwidget/clipboard.rs ---- *)

let image_paste_repeat_window_ms = 250
let flash_duration_secs = 3

type clipboard_paste_context =
  | Context_composer | Context_empty_paste | Context_draft_handoff

(* CopyNotice: (expiry, line) *)
type copy_notice = (int * string) option

type pending_copy =
  | Pending_message of int * string * bool (* id, label, has feedback *)
  | Pending_selection of int

(* PendingImagePaste *)
type pending_image_paste = {
  job_deadline_ms : int;
  thread : string option;
  context : clipboard_paste_context;
}

type clipboard_state = {
  pending_image_paste : pending_image_paste option;
  pending_clipboard : pending_copy option;
  suppress_image_paste_until_ms : int;
  thread_id : string option;
}

type clipboard_effect =
  | Request_redraw
  | Settle_before_handoff_image
  | Reserve_image_paste of bool (* implicit *)
  | Finish_image_paste_paths of string list
  | Refresh_startup_recovery
  | Add_error_message of string
  | Add_info_message of string
  | Footer_flash of string * string * int (* text, style, secs *)
  | Send_copy_notice of copy_notice
  | Prepare_composer_clipboard_paste
  | Finish_composer_copy

let cancel_image_paste state =
  if state.pending_image_paste <> None then
    ({ state with pending_image_paste = None }, [ Request_redraw ])
  else (state, [])

let start_image_paste state context ~has_active_view ~can_attach ~read =
  if state.pending_image_paste <> None || has_active_view
     || not (can_attach context) then (state, [])
  else
    match read () with
    | Ok deadline_ms ->
        let effects =
          (if context = Context_draft_handoff then
             [ Settle_before_handoff_image ]
           else [])
          @ [ Reserve_image_paste (context = Context_empty_paste);
              Request_redraw ]
        in
        ( { state with
            pending_image_paste =
              Some { job_deadline_ms = deadline_ms;
                     thread = state.thread_id; context } },
          effects )
    | Error _ when context = Context_empty_paste -> (state, [])
    | Error error ->
        (state, [ Add_error_message ("Failed to paste image: " ^ error) ])

type paste_event =
  | Paste_event_draw | Paste_event_focus_lost | Paste_event_resume
  | Paste_event_other

let finish_image_paste state event ~visible ~image_paste_is_current
    ~poll ~can_attach =
  match state.pending_image_paste with
  | None -> (state, [])
  | Some pending ->
      if not visible
         || event = Paste_event_focus_lost || event = Paste_event_resume
         || pending.thread <> state.thread_id
         || not image_paste_is_current then cancel_image_paste state
      else if event <> Paste_event_draw then (state, [])
      else
        (match poll () with
         | None -> (state, [])
         | Some result ->
             let effects =
               match result with
               | Ok paths ->
                   if can_attach pending.context then
                     [ Finish_image_paste_paths paths;
                       Refresh_startup_recovery ]
                   else []
               | Error _ when pending.context = Context_empty_paste -> []
               | Error error ->
                   [ Add_error_message ("Failed to paste image: " ^ error) ]
             in
             let state, cancel_effects = cancel_image_paste state in
             (state, effects @ cancel_effects))

let handoff_image_deadline state =
  match state.pending_image_paste with
  | Some p when p.context = Context_draft_handoff ->
      Some p.job_deadline_ms
  | _ -> None

type key_event = {
  kind : [ `Press | `Repeat | `Release ];
  code : [ `Char of char | `Insert | `Other ];
  ctrl : bool; alt : bool; shift : bool; modifiers_exact_ctrl : bool;
}

let is_image_paste_key ~windows ~allows_image_paste key =
  let shift_insert = windows && key.shift && key.code = `Insert in
  key.kind = `Press
  && (((match key.code with
        | `Char c -> Char.lowercase_ascii c = 'v'
        | _ -> false)
       && (key.ctrl || key.alt)
       && allows_image_paste key)
      || shift_insert)

type key_event_action =
  | Action_none
  | Action_paste_image of {
      text_fallback : [ `Char of char | `Insert | `Other ] option;
      context : clipboard_paste_context;
    }

let image_paste_key_action state key context ~now_ms ~windows ~linux
    ~is_ssh ~is_wsl ~allows_image_paste =
  if not (is_image_paste_key ~windows ~allows_image_paste key) then begin
    let state =
      if key.kind = `Press || key.kind = `Release then
        { state with suppress_image_paste_until_ms = now_ms }
      else state
    in
    (state, None, [])
  end else begin
    let suppressed = now_ms < state.suppress_image_paste_until_ms in
    let state =
      { state with
        suppress_image_paste_until_ms =
          now_ms + image_paste_repeat_window_ms }
    in
    if suppressed then (state, Some Action_none, [])
    else begin
      let local_linux = linux && not is_ssh && not is_wsl in
      let text_fallback =
        if key.code = `Insert
           || (key.modifiers_exact_ctrl && (windows || local_linux)) then
          Some key.code
        else None
      in
      let effects =
        if text_fallback <> None && context = Context_composer then
          [ Prepare_composer_clipboard_paste ]
        else []
      in
      (state, Some (Action_paste_image { text_fallback; context }), effects)
    end
  end

let paste_image state context text_fallback ~now_ms ~result
    ~allows_text_fallback =
  let state =
    { state with
      suppress_image_paste_until_ms =
        now_ms + image_paste_repeat_window_ms }
  in
  let effects =
    if context = Context_draft_handoff && text_fallback <> None
       && (match result with
           | Error e -> allows_text_fallback e
           | Ok () -> false)
    then [ Prepare_composer_clipboard_paste ]
    else []
  in
  (state, result, effects)

let paste_review_hint = "paste review" (* host PASTE_REVIEW_HINT *)

let show_paste_pending =
  [ Footer_flash (paste_review_hint, "dim", flash_duration_secs) ]

type copy_status =
  | Copy_pending of int
  | Copy_unconfirmed
  | Copy_done of string (* status.message(label) precomputed per label *)

type copy_result = (copy_status, string) result

let status_message status label =
  match status with
  | Copy_done _ -> "Copied " ^ label
  | Copy_pending _ -> "Copying " ^ label
  | Copy_unconfirmed -> "Copy sent"

let show_clipboard_flash result =
  let text, style =
    match result with
    | Ok status -> (status_message status "selection", "dim")
    | Error error -> ("Copy failed: " ^ error, "red")
  in
  [ Footer_flash (text, style, flash_duration_secs) ]

let report_copy_result state label result ~has_feedback ~now_ms =
  let state =
    match result with
    | Ok (Copy_pending id) ->
        { state with
          pending_clipboard = Some (Pending_message (id, label, has_feedback)) }
    | _ -> state
  in
  let message =
    match result with
    | Ok Copy_unconfirmed when has_feedback ->
        "Sent " ^ label ^ " \xc2\xb7 try pasting"
    | Ok status -> status_message status label
    | Error error -> "Copy failed: " ^ error
  in
  let effects =
    if has_feedback then
      [ Send_copy_notice
          (Some (now_ms + flash_duration_secs * 1000, message)) ]
    else if Result.is_error result then [ Add_error_message message ]
    else [ Add_info_message message ]
  in
  (state, effects @ [ Request_redraw ])

let finish_clipboard state completion_id result ~composer_visible:_ ~now_ms =
  let pending_id =
    match state.pending_clipboard with
    | Some (Pending_message (id, _, _) | Pending_selection id) -> Some id
    | None -> None
  in
  let state, effects =
    if pending_id = Some completion_id then
      match state.pending_clipboard with
      | Some (Pending_message (_, label, has_feedback)) ->
          report_copy_result
            { state with pending_clipboard = None }
            label result ~has_feedback ~now_ms
      | Some (Pending_selection _) ->
          ( { state with pending_clipboard = None },
            show_clipboard_flash result )
      | None -> (state, [])
    else (state, [])
  in
  (state, effects @ [ Finish_composer_copy ])

(* ---- chatwidget/permission_discovery.rs ---- *)

let view_id = "permission-profiles"
let loading_profiles_label = "Loading permission profiles\xe2\x80\xa6"
let update_permissions_title = "Update Model Permissions"

type inline_permission_profile_selection =
  | Selection_discovering of string
  | Selection_applying

(* PermissionProfileArgs *)
type permission_profile_args = {
  profile_id : string;
  approval_policy : string option;
  reviewer : string option;
}

let parse_approval_policy ~parse_granular value =
  match value with
  | "untrusted" -> Ok "unless-trusted"
  | "on-request" -> Ok "on-request"
  | "never" -> Ok "never"
  | _ ->
      (match parse_granular value with
       | Some policy -> Ok policy
       | None ->
           Error
             (Printf.sprintf
                "Unknown approval policy `%s`. Expected `untrusted`, \
                 `on-request`, `never`, or a granular policy."
                value))

let parse_reviewer value =
  match value with
  | "user" -> Ok "user"
  | "auto_review" -> Ok "auto_review"
  | _ ->
      Error
        (Printf.sprintf
           "Unknown permission reviewer `%s`. Expected `user` or \
            `auto_review`."
           value)

let permissions_usage =
  "Usage: /permissions <profile-id> [--approval-policy=<policy>] \
   [--reviewer=user|auto_review]"

(* parse_permission_profile_args over host slash-arg parse. *)
let parse_permission_profile_args ~parse_granular ~positionals
    ~approval_value ~reviewer_value =
  match positionals with
  | [] -> Error permissions_usage
  | profile_id :: extra ->
      (match extra with
       | argument :: _ ->
           Error
             (Printf.sprintf "Unexpected permission argument `%s`." argument)
       | [] ->
           let approval =
             match approval_value with
             | None -> Ok None
             | Some v ->
                 Result.map Option.some (parse_approval_policy ~parse_granular v)
           in
           (match approval with
            | Error e -> Error e
            | Ok approval_policy ->
                (match reviewer_value with
                 | None -> Ok { profile_id; approval_policy; reviewer = None }
                 | Some v ->
                     Result.map
                       (fun reviewer ->
                         { profile_id; approval_policy;
                           reviewer = Some reviewer })
                       (parse_reviewer v))))

type permission_state = {
  inline_selection : inline_permission_profile_selection option;
  discovery_cached : bool;
  menu_opened : bool;
  popup_request_id : string option;
  recovered_queue : bool;
  has_queued_follow_ups : bool;
  pending_steers_empty : bool;
  has_initial_user_message : bool;
  suppress_queue_autosend : bool;
}

type permission_effect =
  | Perm_add_error of string
  | Settings_selection_closed
  | Set_queue_autosend_suppressed of bool
  | Restore_user_message_to_composer
  | Dismiss_view_by_id of string
  | Open_permission_profiles_popup
  | Show_loading_profiles_view
  | Show_retry_profiles_view of string
  | Fetch_permission_profiles of string * bool (* request id, has cwd *)
  | Resolve_permission_profile of string
  | Open_permissions_popup

let pending_permission_profile_args state =
  match state.inline_selection with
  | Some (Selection_discovering args) -> Some args
  | Some Selection_applying | None -> None

let inline_permission_profile_selection_pending state =
  state.inline_selection <> None

let retain_input_after_failed_permission_selection state =
  let state =
    { state with
      recovered_queue =
        state.recovered_queue || state.has_queued_follow_ups
        || not state.pending_steers_empty }
  in
  if state.has_initial_user_message then
    ( { state with has_initial_user_message = false },
      [ Restore_user_message_to_composer ] )
  else (state, [])

let complete_inline_permission_profile_selection state =
  ( { state with inline_selection = None },
    state.inline_selection <> None )

let recover_inline_permission_profile_selection state =
  let state, completed = complete_inline_permission_profile_selection state in
  if not completed then (state, false, [])
  else
    let state, effects =
      retain_input_after_failed_permission_selection state
    in
    (state, true, effects)

let apply_pending_permission_profile state ~parse_args ~try_select =
  if not state.discovery_cached then (state, false, [])
  else
    match pending_permission_profile_args state with
    | None -> (state, false, [])
    | Some args ->
        (match parse_args args with
         | Error _ ->
             let state, _, effects =
               recover_inline_permission_profile_selection state
             in
             (state, true, effects)
         | Ok parsed ->
             let state =
               { state with inline_selection = Some Selection_applying }
             in
             let selected =
               try_select parsed.profile_id parsed.approval_policy
                 parsed.reviewer
             in
             let state, effects =
               if selected then (state, [])
               else
                 let state, _, effects =
                   recover_inline_permission_profile_selection state
                 in
                 (state, effects)
             in
             (state, true, effects @ [ Settings_selection_closed ]))

let request_permission_profiles state ~new_request_id ~has_thread =
  let effects = [ Dismiss_view_by_id view_id ] in
  if state.discovery_cached then
    ( { state with menu_opened = true },
      effects @ [ Open_permission_profiles_popup ] )
  else begin
    let effects = effects @ [ Show_loading_profiles_view ] in
    if state.popup_request_id <> None then (state, effects)
    else
      let request_id = new_request_id () in
      ( { state with popup_request_id = Some request_id },
        effects @ [ Fetch_permission_profiles (request_id, has_thread) ] )
  end

let select_permission_profile state args ~parse_args ~try_select
    ~new_request_id ~has_thread =
  match parse_args args with
  | Error message ->
      let state, effects =
        retain_input_after_failed_permission_selection state
      in
      ( state,
        [ Perm_add_error message ] @ effects
        @ [ Settings_selection_closed ] )
  | Ok _ ->
      let state =
        { state with
          suppress_queue_autosend = true;
          inline_selection = Some (Selection_discovering args) }
      in
      let state, applied, effects =
        apply_pending_permission_profile state ~parse_args ~try_select
      in
      if applied then
        (state, [ Set_queue_autosend_suppressed true ] @ effects)
      else
        let state, req_effects =
          request_permission_profiles state ~new_request_id ~has_thread
        in
        (state, [ Set_queue_autosend_suppressed true ] @ req_effects)

let cancel_pending_permission_profile_selection state =
  if pending_permission_profile_args state = None then (state, false, [])
  else
    let state, _, effects =
      recover_inline_permission_profile_selection state
    in
    (state, true, effects @ [ Settings_selection_closed ])

let invalidate_permission_discovery state ~dismissed =
  let state = { state with popup_request_id = None } in
  let state, recovered, effects =
    recover_inline_permission_profile_selection state
  in
  let effects = [ Dismiss_view_by_id view_id ] @ effects in
  if recovered || (dismissed && state.suppress_queue_autosend) then
    (state, effects @ [ Settings_selection_closed ])
  else (state, effects)

let permission_popup_request_is_current state request_id =
  state.popup_request_id = Some request_id

let on_permission_profiles_loaded state request_id result
    ~dismiss_active ~dismiss_covered ~parse_args ~try_select =
  if not (permission_popup_request_is_current state request_id) then
    (state, [])
  else begin
    let state = { state with popup_request_id = None } in
    let state =
      match result with
      | Ok () -> { state with discovery_cached = true }
      | Error _ -> state
    in
    if not dismiss_active then begin
      if dismiss_covered && Result.is_ok result then (state, [])
      else begin
        let effects =
          match result with
          | Error message
            when pending_permission_profile_args state <> None ->
              [ Perm_add_error message ]
          | _ -> []
        in
        let state, _, cancel_effects =
          cancel_pending_permission_profile_selection state
        in
        (state, effects @ cancel_effects)
      end
    end else
      match result with
      | Ok () ->
          let state, applied, effects =
            apply_pending_permission_profile state ~parse_args ~try_select
          in
          if applied then (state, effects)
          else
            ( { state with menu_opened = true },
              [ Open_permission_profiles_popup ] )
      | Error message ->
          (state, [ Show_retry_profiles_view message ])
  end

(* Retry item action: resolve pending args or reopen popup. *)
let retry_action state =
  match pending_permission_profile_args state with
  | Some args -> Resolve_permission_profile args
  | None -> Open_permissions_popup
