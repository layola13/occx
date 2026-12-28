(* App account/activity/archive orchestration.
   Upstream (52baeae): app/account_status.rs (72),
   app/activity_groups.rs (155), app/archived_thread.rs
   (122), app/backend_preferences.rs (107),
   app/composer_hints.rs (26).  Transcription only
   (hard rule until 2026-12-24 07:36 CST; no network/
   login/debug).  ococ reuse (header-named, no dune dep
   per CONTRACT section 6): mini/mini_live loop+footer,
   tui_notty paint, tui_input editor, tui_dialog picker,
   permission.ml hybrid shape, tui_util width.  ococ has
   no account-email refresh lease, activity-group join,
   archived-channel replay or backend preference scope;
   new-written codex surface.  0 lines moved.
   Approximations: Uuid/BackendId/ThreadId strings,
   async app-server calls as decision plans, Style tags. *)

(* ---- account_status.rs ---- *)
let account_email_timeout_secs = 30
let account_status_request_id uuid = "account-status-" ^ uuid
let account_email_warn =
  "failed to read account identity after account update"

type account_email_request = {
  id : string;
  backend_id : string;
  provider_id : string;
  provider_present : bool;
  uses_openai_auth : bool;
}

(* uses_openai_auth = widget requires && provider exists
   && provider requires; absent provider -> false. *)
let make_account_email_request ~id ~backend_id ~provider_id
    ~provider_requires_openai_auth ~widget_requires_openai_auth =
  { id; backend_id; provider_id;
    provider_present = provider_requires_openai_auth <> None;
    uses_openai_auth =
      widget_requires_openai_auth
      && provider_requires_openai_auth = Some true }

type account_read_outcome =
  | Chatgpt_identity of
      { email : string option; plan_type : string option;
        workspace : string option }
  | Other_account
  | Read_failed_or_timeout

(* Only Account::Chatgpt emits AccountEmailLoaded;
   other accounts emit nothing; error/timeout only warns.
   Request id + backend/provider snapshot let the receiver
   reject obsolete identities after account change or
   reconnect (stale iff any snapshot field differs). *)
let account_email_event ~request ~current = function
  | Chatgpt_identity _ when request <> current -> `Stale_drop
  | Chatgpt_identity _ -> `Emit_loaded
  | Other_account -> `No_event
  | Read_failed_or_timeout -> `Warn_only

(* ---- activity_groups.rs ---- *)
type exec_call = { call_id : string; finished : bool }
type activity_cell =
  | Exec_group of exec_call list
  | Other_cell
  | Hidden_activity_detail

(* pending_command_group: reverse scan, first ExecCell
   holding an unfinished call with this id; returns
   (cell index, member index). *)
let pending_command_group cells id =
  let rec go i = function
    | [] -> None
    | Exec_group calls :: rest ->
        let rec pos j = function
          | [] -> None
          | c :: _ when c.call_id = id && not c.finished -> Some j
          | _ :: r -> pos (j + 1) r
        in
        (match pos 0 calls with
         | Some member -> Some (i, member)
         | None -> go (i + 1) rest)
    | _ :: rest -> go (i + 1) rest
  in
  go 0 (List.rev cells)
  |> Option.map (fun (rev_i, m) ->
         (List.length cells - 1 - rev_i, m))

type complete_background_plan =
  | Insert_completed_cell (* transcript cleared meanwhile *)
  | Replace_member_print_result (* unprinted launch, native *)
  | Replace_member_redraw

let complete_background_plan ~pending_found ~native_width
    ~owner_printed ~defer_accepted =
  if not pending_found then Insert_completed_cell
  else if native_width && not owner_printed && not defer_accepted
  then Replace_member_print_result
  else Replace_member_redraw

(* join_older_activity_group decision order: last visible
   cell before boundary is start; first visible at/after
   boundary is newer.  Hidden details between fold into
   start first (reasoning-only page joins preceding group
   even if answer/separator follows); fold failure aborts
   untouched.  newer at end -> prepend active computer,
   else exploration, history into live tail and pop cell.
   Otherwise join_computer_groups else
   join_exploration_groups; only persisted member
   adjacency within one turn permits either join. *)
type join_plan =
  | No_visible_older
  | Fold_hidden_then of join_plan
  | Absorb_tail_computer
  | Absorb_tail_exploration
  | Join_computer
  | Join_exploration
  | No_join

let join_plan ~has_visible_older ~hidden_between
    ~fold_ok ~newer_at_end ~computer_prepend ~exploration_prepend
    ~computer_join ~exploration_join =
  if not has_visible_older then No_visible_older
  else if hidden_between && not fold_ok then No_join
  else
    let tail =
      if newer_at_end then
        if computer_prepend then Absorb_tail_computer
        else if exploration_prepend then Absorb_tail_exploration
        else No_join
      else if computer_join then Join_computer
      else if exploration_join then Join_exploration
      else No_join
    in
    if hidden_between then Fold_hidden_then tail else tail

(* replace_activity_group order: native consolidate,
   transcript-view replace, overlay regroup (transcript
   overlay only), splice cells.  Overlay retains the
   displayed source revision before replacement. *)
let replace_group_steps =
  [ "native_history.consolidate"; "transcript_view.replace_group";
    "overlay.regroup_cells"; "transcript_cells.splice" ]

(* ---- archived_thread.rs ---- *)
type read_only_reason = Archived | Unarchived | External_writer

(* Archived-session error wins over active-writer error. *)
let read_only_reason_of_error ~archived_session_error
    ~active_writer_error =
  if archived_session_error then Some Archived
  else if active_writer_error then Some External_writer
  else None

type channel_state = { archived : bool; external_writer : bool }

let show_read_only channel = function
  | Archived -> { archived = true; external_writer = channel.external_writer }
  | Unarchived -> { archived = false; external_writer = channel.external_writer }
  | External_writer -> { channel with external_writer = true }

type archive_notification = Thread_archived | Thread_unarchived | Other

(* Unknown channel: ignore.  Unarchived on a non-archived
   channel: ignore (no resume).  Displayed thread only:
   show cached read-only state, and on unarchive emit
   ResumeUnarchivedThread. *)
let update_archived ~channel ~displayed = function
  | Thread_archived ->
      (Some { channel with archived = true }, displayed, false)
  | Thread_unarchived when channel.archived ->
      (Some { channel with archived = false }, displayed, displayed)
  | Thread_unarchived | Other -> (None, false, false)

(* resume_after_unarchive consumes the transition first
   (show Unarchived) so a queued notification cannot
   retry it, then resumes.  Non-root: clear archived,
   select agent thread, error wording below.  Root:
   resume target session (cwd/history_mode None); Exit
   run-control re-emits Exit(Immediate); archived flag
   clears only if displayed thread is this one and the
   view is no longer archived (writer conflict does not
   establish unarchive). *)
let failed_reopen_agent error = "Failed to reopen agent: " ^ error
let resume_clears_archived ~displayed_is_thread ~archived_view =
  displayed_is_thread && not archived_view

let cached_read_only_reason channel =
  if channel.archived then Some Archived
  else if channel.external_writer then Some External_writer
  else None

(* ---- backend_preferences.rs ---- *)
(* Project-root markers: first non-Project config layer
   (high to low) that yields markers, else defaults.
   Cloud cwd/credentials never determine host scope. *)
let pick_project_root_markers layers =
  let rec go = function
    | [] -> None
    | (is_project, markers) :: rest ->
        if is_project then go rest
        else (match markers with Some _ as m -> m | None -> go rest)
  in
  go layers

type saved_environment = {
  env_id : string; env_name : string; workspace_shared : bool;
}

(* cloud_environment: non-cloud handle -> None.  Explicit
   CLI environment wins without catalog fetch (name=id,
   workspace_shared=false).  Empty defaults -> None.
   Scope/defaults/catalog misses all -> None. *)
let cloud_environment_plan ~is_cloud ~cli_environment
    ~defaults_empty ~scope ~default_id ~catalog =
  if not is_cloud then None
  else
    match cli_environment with
    | Some id -> Some { env_id = id; env_name = id;
                        workspace_shared = false }
    | None ->
        if defaults_empty || scope = None then None
        else
          (match default_id with
           | None -> None
           | Some id ->
               List.find_opt (fun e -> e.env_id = id) catalog)

(* scope user key: chatgpt:<id> when id present;
   ChatGPT auth without id -> None (never fall back to
   local); otherwise "local".  Project key is
   project_trust_key(find_project_root(local_cwd)). *)
let preference_user_key ~chatgpt_user_id ~is_chatgpt_auth =
  match chatgpt_user_id with
  | Some id -> Some ("chatgpt:" ^ id)
  | None -> if is_chatgpt_auth then None else Some "local"

(* ---- composer_hints.rs ---- *)
(* Usage hint above fullscreen composer only when no
   modal/popup, following tail, no active interaction,
   backtrack neither primed nor overlay-previewing;
   width-2 must stay positive (checked_sub). *)
let composer_hint_width ~no_modal_or_popup ~following
    ~active_interaction ~backtrack_primed
    ~backtrack_overlay_preview ~width =
  if (not no_modal_or_popup) || not following
     || active_interaction || backtrack_primed
     || backtrack_overlay_preview
  then None
  else if width <= 2 then None
  else Some (width - 2)

let app_account_activity_pins_hold =
  account_email_timeout_secs = 30
  && account_status_request_id "u" = "account-status-u"
  && pending_command_group
       [ Exec_group [ { call_id = "a"; finished = true } ];
         Exec_group [ { call_id = "b"; finished = false } ] ]
       "b" = Some (1, 0)
  && composer_hint_width ~no_modal_or_popup:true ~following:true
       ~active_interaction:false ~backtrack_primed:false
       ~backtrack_overlay_preview:false ~width:80 = Some 78
  && preference_user_key ~chatgpt_user_id:None
       ~is_chatgpt_auth:true = None
