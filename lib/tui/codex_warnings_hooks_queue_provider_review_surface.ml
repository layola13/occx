(* Warnings view, hooks browser loading, input queue,
   provider errors, review popups, security setup, side
   conversation and slash command arguments.  Upstream:
   bottom_pane/warnings.rs (3 residual declarations),
   chatwidget/hooks.rs (3), chatwidget/input_queue.rs (4),
   chatwidget/provider_error.rs (3),
   chatwidget/review_popups.rs (4),
   chatwidget/security_setup.rs (4), chatwidget/side.rs
   (4) and chatwidget/slash_command_args.rs (4) non-test
   bodies at 52baeae.  Host effects are explicit plans;
   wording and guard order follow upstream.  ococ overlap:
   tui_dialog/mini shapes registered only; no replacement. *)

(* Upstream declarations transcribed: show_warnings,
   active_warning, warnings_active, add_hooks_output,
   on_hooks_loaded, open_hooks_browser, InputQueueState,
   take_submitted_message, recover_undispatched,
   take_pending_steer, provider_error_message,
   has_provider_error, show_provider_error,
   on_review_started, open_review_popup, show_review_commits,
   show_review_custom_prompt, inherit_security_setup,
   invalidate_security_setup, clear_security_setup_banner,
   show_security_setup, side_chat_creation_state,
   submit_user_message_as_plain_user_turn,
   set_side_conversation_active,
   set_side_conversation_context_label, ParsedCommandArgs,
   NamedArgument, NamedArgumentValue, has_switch *)

(* ---- bottom_pane/warnings.rs ---- *)

let show_warnings_plan ~daemon_restart_hint_at =
  `Install_view
    (daemon_restart_hint_at, `Record_activity, `Request_redraw)

(* The warnings view is active only with an empty view
   stack and no expanded questions. *)
let active_warning_plan ~has_view ~view_stack_empty
    ~questions_expanded =
  has_view && view_stack_empty && not questions_expanded

let warnings_active = active_warning_plan

(* ---- chatwidget/hooks.rs ---- *)

let add_hooks_output_plan target = `Fetch_hooks_list target

(* Stale targets drop; errors report verbatim. *)
let on_hooks_loaded_plan ~target_matches result =
  if not target_matches then `Drop_stale
  else
    match result with
    | `Ok -> `Open_hooks_browser
    | `Error err -> `Error ("Failed to load hooks: " ^ err)

let open_hooks_browser_plan = `Show_view_and_redraw

(* ---- chatwidget/input_queue.rs ---- *)

type input_queue_state = {
  iq_awaiting_dispatch : (string * string) list;
  iq_startup_submission : string option;
  iq_queued_user_messages : string list;
  iq_queued_history_records : string list;
  iq_user_turn_pending_start : bool;
  iq_pending_client_id : string option;
  iq_pending_history_record : string option;
  iq_rejected_steers : string list;
  iq_rejected_steer_sources : string list;
  iq_rejected_steer_history_records : string list;
  iq_pending_steers : string list;
  iq_submit_pending_steers_after_interrupt : bool;
  iq_suppress_queue_autosend : bool;
  iq_wait_for_picker : bool;
  iq_rate_limit_recovery_pending : bool;
  iq_recovered_queue : bool;
  iq_recovered_answers : bool;
}

(* The pending user message wins over a pending steer with
   the same client id; missing history defaults to plain
   user-message text. *)
let take_submitted_message_plan ~pending_client_id ~client_id
    ~has_prompt =
  if pending_client_id = Some client_id then
    if has_prompt then `Take_pending_message
    else `Clear_pending_no_message
  else `Take_pending_steer

(* Undispatched messages requeue at the front in original
   order (walked in reverse, pushed front), as literal
   awaiting-dispatch entries with their history records. *)
let recover_undispatched_plan waiting =
  List.rev waiting

let take_pending_steer steers client_id =
  let rec go before = function
    | [] -> None
    | steer :: rest ->
        if steer = client_id then
          Some (steer, List.rev before @ rest)
        else go (steer :: before) rest
  in
  go [] steers

(* ---- chatwidget/provider_error.rs ---- *)

(* A configured non-blank provider name wins over the id. *)
let provider_display_name ~configured_name ~id =
  match configured_name with
  | Some name
    when Codex_markdown_table_render.trim_whitespace name <> "" ->
      name
  | _ -> id

let provider_error_message_plan = function
  | `Mismatch (provider, current) ->
      Printf.sprintf
        "This chat uses %s, but Codex now uses %s, so this \
         chat is read-only."
        provider current
  | `Not_configured provider ->
      Printf.sprintf
        "This chat uses model provider \226\128\156%s\226\128\157, \
         which is no longer configured. Restore this \
         provider\226\128\153s configuration to continue."
        provider
  | `Policy_conflict (provider, required, _message)
    when provider <> required ->
      Printf.sprintf
        "This chat uses model provider \226\128\156%s\226\128\157, \
         but your organization requires \226\128\156%s\226\128\157. \
         Contact your administrator or start a new chat using \
         the required provider."
        provider required
  | `Policy_conflict (_, _, message) -> message

let has_provider_error = function Some _ -> true | None -> false

(* Showing blocks direct input, suppresses autosend and
   marks the queue recovered; a rejected pending message
   requeues its safety prompt at the front, a rejected
   steer moves to the rejected queue. *)
let show_provider_error_plan ~rejected_is_pending
    ~rejected_is_steer =
  ( `Collapse_questions_block_input_suppress_autosend,
    if rejected_is_pending then `Requeue_safety_prompt_front
    else if rejected_is_steer then `Move_steer_to_rejected
    else `No_requeue )

(* ---- chatwidget/review_popups.rs ---- *)

let on_review_started_plan =
  `Dismiss_sparkle_and_clear_pending_questions

let review_popup_title = "Select a review preset"

let review_popup_items =
  [ ("Review against a base branch", Some "(PR Style)", false);
    ("Review uncommitted changes", None, true);
    ("Review a commit", None, false);
    ("Custom review instructions", None, false) ]

(* Commit rows search on "subject sha" and dismiss. *)
let show_review_commits_plan commits =
  ( "Panel", "Select a commit to review", true,
    "Type to search commits",
    List.map
      (fun (subject, sha) -> (subject, subject ^ " " ^ sha))
      commits )

let show_review_custom_prompt_plan prompt =
  let trimmed =
    Codex_markdown_table_render.trim_whitespace prompt
  in
  if trimmed = "" then `Ignore_empty
  else `Review_custom trimmed

let review_custom_prompt_labels =
  ("Custom review instructions",
   "Type instructions and press Enter")

(* ---- chatwidget/security_setup.rs ---- *)

(* Inheritance preserves request, identity and dismissal;
   a presented banner transfers only when no applicable
   backend banner owns the slot. *)
let inherit_security_setup_plan ~presented ~dismissed
    ~banner_dismissed ~has_backend_banner =
  ( dismissed || (presented && banner_dismissed),
    presented && not has_backend_banner )

let invalidate_security_setup_plan =
  `New_request_id_and_clear_banner_keep_dismissal

let clear_security_setup_banner_plan ~presented
    ~banner_dismissed ~dismissed =
  if presented then (dismissed || banner_dismissed, `Clear)
  else (dismissed, `Keep)

(* Invalid notices and already presented/dismissed or
   backend-banner-blocked occurrences never present; a new
   identity resets dismissal first. *)
let show_security_setup_plan ~valid ~same_identity ~presented
    ~dismissed ~has_backend_banner =
  if not valid then `Ignore_invalid
  else if presented || dismissed then `Keep_occurrence
  else if has_backend_banner then `Blocked_by_backend_banner
  else `Present (not same_identity)

(* ---- chatwidget/side.rs ---- *)

let side_chat_creation_state ~has_thread ~has_turn_history =
  if has_thread && has_turn_history then "Available"
  else "WaitingForMainMessage"

let submit_plain_user_turn_plan = `Shell_escape_disallow

(* Deactivating while direct input is blocked restores the
   parent-owned thread marker. *)
let set_side_conversation_active_plan ~active
    ~blocks_direct_input =
  ( (if active then `Side_placeholder else `Normal_placeholder),
    blocks_direct_input && not active )

let set_side_conversation_context_label_plan label = label

(* ---- chatwidget/slash_command_args.rs ---- *)

type named_argument_value =
  | Value of string
  | Switch
  | Boolean of bool

type named_argument = {
  na_name : string;
  na_value : named_argument_value;
}

type parsed_command_args = {
  pca_positionals : string list;
  pca_named : named_argument list;
}

let has_switch args name =
  List.exists
    (fun arg -> arg.na_name = name && arg.na_value = Switch)
    args.pca_named
