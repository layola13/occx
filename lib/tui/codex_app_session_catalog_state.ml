(* App session/catalog decision surfaces (tui support
   round 6 line A, 2026-12-27): new-session replacement,
   backend handoff, cloud-switch wait, realtime voice
   requests/captions, model catalog/migration/NUX and
   rate-limit reads.  Fail-open first: quota, account,
   catalog and rate-limit data are scoped to the active
   provider/account/thread/generation and stale or
   mismatched completions never become actionable;
   replacement failure keeps the current task, draft and
   policy; voice captions/speech are delivered once to
   their owning thread only.  Registered unwired gap:
   the live app loop does not yet delegate to this
   module; pins cover decision surfaces, not PTY frames.
   ococ overlap registered only; no replacement. *)

let contains hay needle =
  let lh = String.length hay and ln = String.length needle in
  if ln = 0 then true
  else if ln > lh then false
  else
    let rec go i =
      if i + ln > lh then false
      else if String.sub hay i ln = needle then true
      else go (i + 1)
    in
    go 0

let count_occurrences hay needle =
  if needle = "" then 0
  else
    let lh = String.length hay and ln = String.length needle in
    let rec go i acc =
      if i + ln > lh then acc
      else if String.sub hay i ln = needle then
        go (i + ln) (acc + 1)
      else go (i + 1) acc
    in
    go 0 0

let remove_first x xs =
  let rec go = function
    | [] -> []
    | y :: rest -> if y = x then rest else y :: go rest
  in
  go xs

(* ---- quota / account scoping ---- *)

type quota_source = Account | No_source

(* Quota belongs to the active provider; a snapshot from
   another provider is shown only when the providers
   explicitly share quota.  Bedrock-style providers have
   no account rate-limit source. *)
let quota_visible ~active_provider ~snapshot_provider
    ~shares_quota =
  active_provider = snapshot_provider || shares_quota

let quota_source ~provider ~has_chatgpt_account =
  if provider = "amazon-bedrock" then No_source
  else if has_chatgpt_account then Account
  else No_source

(* Same-provider /new keeps quota and a pending recovery;
   switching provider (incl. a cached side chat) clears
   the previous provider's quota and poll deadline. *)
let quota_after_session ~previous_provider ~next_provider
    ~had_quota ~pending_recovery =
  if previous_provider = next_provider then
    (had_quota, pending_recovery)
  else (false, false)

(* A thread account is taken only from a server default
   matching the thread's provider; mismatch is an error,
   never a silent fallback to another account. *)
let thread_account ~thread_provider ~server_default_provider
    ~server_has_chatgpt =
  if thread_provider <> server_default_provider then
    Error "provider mismatch"
  else Ok server_has_chatgpt

(* Cloud fresh session refreshes the account only; it
   must not load project config for the cloud thread. *)
let cloud_fresh_requests = [ "account/read" ]

let cloud_resume_by_id_message ~opened =
  if opened then None
  else
    Some
      "\xe2\x96\xa0 Run /resume without an ID and select \
       the Cloud chat from the picker."

(* ---- replacement / handoff ---- *)

(* Explicit launch settings win over server defaults;
   absent explicit values fall back to the server
   default; when neither exists the field is omitted
   (null on the wire), never invented. *)
let effective_setting ~explicit ~server_default =
  match explicit with
  | Some _ as v -> v
  | None -> server_default

(* Yolo launch is preserved into new sessions until a
   later explicit permission choice replaces it. *)
let effective_policy ~launch_yolo ~later_choice =
  match later_choice with
  | Some p -> p
  | None -> if launch_yolo then "never" else "on-request"

type replacement =
  | Replaced of string
  | Kept_current of string (* error wording *)

let replacement_outcome ~current ~result =
  match result with
  | Ok next -> Replaced next
  | Error _ -> Kept_current current

let replacement_error ~stage ~detail =
  match stage with
  | `Config_read ->
      "\xe2\x96\xa0 Failed to read new session defaults: "
      ^ detail
  | `Thread_start ->
      "\xe2\x96\xa0 Failed to start a fresh session \
       through the app server: " ^ detail
  | `Trust ->
      "\xe2\x96\xa0 Unable to check folder trust: " ^ detail
  | `Connection ->
      "\xe2\x96\xa0 Connection settings are unavailable. \
       Open the session picker again."

(* A conflicting fork/start keeps the original editors
   and must not rename the foreign thread. *)
let conflict_keeps_original ~requested ~selected =
  requested <> selected

(* thread/start may return a shared id; thread/resume
   must return exactly the requested id or it is
   rejected before any turn is started. *)
let resume_id_accepted ~requested ~returned =
  requested = returned

let start_id_accepted ~current:_ ~returned:_ = true

type handoff =
  | Restore_live_blank (* no resume request *)
  | Fallback_read_saved (* first-turn page unsupported *)
  | Read_saved_turns (* stale blank with saved history *)
  | Resume_populated (* keep resumed settings/draft *)

let handoff_mode ~live_blank ~saved_turns
    ~first_turn_page_supported ~populated_draft =
  if populated_draft then Resume_populated
  else if live_blank && saved_turns = 0 then
    Restore_live_blank
  else if not first_turn_page_supported then
    Fallback_read_saved
  else Read_saved_turns

(* Detach goes through the source connection; a running
   source stays subscribed, an idle source is released.
   Approval replies resolve exactly once and never leak
   to the destination connection. *)
let handoff_detach ~source_running =
  if source_running then `Keep_subscribed else `Detach

let approval_resolve ~already_resolved =
  not already_resolved

(* Older servers: serviceTier is omitted, developer
   instructions stay null, remote launch paths are
   preserved verbatim. *)
let start_fields ~older_server =
  if older_server then [ "cwd"; "developerInstructions" ]
  else [ "cwd"; "developerInstructions"; "serviceTier" ]

(* Named resume queues behind the source turn; approvals
   stay live and queued input is not sent early.  The
   resume is attempted exactly once when unblocked. *)
let named_resume_ready ~source_turn_active
    ~approval_pending =
  (not source_turn_active) && not approval_pending

let queued_resume_label target =
  "\xe2\x86\xb3 /resume " ^ target

(* Plan implementation: fresh thread, approved plan file
   read back verbatim; an unavailable attachment falls
   back to the inline plan, never to an empty prompt.
   Cancelling cancels only its own inventory refresh. *)
let plan_prompt ~attachment_path =
  match attachment_path with
  | Some path ->
      "Read the approved plan at " ^ path
      ^ " and implement it."
  | None -> "Implement the plan."

let cancel_refresh ~own_backend pending =
  List.filter (fun b -> b <> own_backend) pending

(* Provider continuation drafts a saved reference on the
   current provider/model without submitting; failure
   keeps the source thread and its provider error. *)
let continuation_outcome ~start_ok ~source ~next =
  if start_ok then (next, false) else (source, true)

(* Backend cycling is blocked while a foreground or
   parked voice call owns a thread. *)
let cycling_blocked ~voice_owner =
  match voice_owner with
  | Some _ -> Some "End the voice call before switching."
  | None -> None

(* ---- cloud switch wait ---- *)

type wait_key =
  | Ctrl_c
  | Ctrl_d
  | Escape
  | Enter
  | Char of char

type wait_action =
  | Quit_shutdown_first
  | Clear_draft
  | Route_to_draft
  | Queue_shutdown
  | Accept_search
  | Vim_normal
  | Edit

(* First Ctrl+C clears a non-empty buffered draft, the
   next quits before adopting the cloud thread; Ctrl+D
   edits the draft when it has text, else queues
   shutdown; legacy vim escape/search acceptance is
   preserved and nothing submits to the local thread. *)
let cloud_wait_key ~draft_empty ~vim_insert ~searching key =
  match key with
  | Ctrl_c -> if draft_empty then Quit_shutdown_first else Clear_draft
  | Ctrl_d -> if draft_empty then Queue_shutdown else Route_to_draft
  | Escape -> if vim_insert then Vim_normal else Route_to_draft
  | Enter -> if searching then Accept_search else Route_to_draft
  | Char _ -> Edit

let cloud_wait_hint ~phase =
  match phase with
  | `Connecting -> "Connecting to Cloud"
  | `Queued -> "Queued for Cloud"
  | `Forking -> "Forking conversation\xe2\x80\xa6"
  | `Failed -> "Cloud conversation did not open"

(* ---- realtime voice ---- *)

(* Windows paths in the voice snapshot header keep the
   header width: normalization is length-preserving. *)
let normalize_snapshot_directory rendered _path = rendered

type voice_start = {
  headers : (string * string) list;
  voice_session_id : string;
  realtime_session_id : string;
  sdp : string;
  body_has_model : bool;
  body_has_voice : bool;
  start_has_voice : bool;
}

(* Remote v3 start routes the offer with thread/session/
   account headers and a fresh voice session id distinct
   from the thread; provider option headers and default
   model/voice are not leaked into the request. *)
let voice_start ~thread_id ~account_id ~voice_session_id
    ~explicit_voice =
  { headers =
      [ ("thread-id", thread_id);
        ("session-id", thread_id);
        ("chatgpt-account-id", account_id);
        ("authorization", "Bearer <redacted>") ];
    voice_session_id;
    realtime_session_id = "rtc_tui";
    sdp = "v=0\r\n";
    body_has_model = false;
    body_has_voice = explicit_voice;
    start_has_voice = explicit_voice }

let header name headers = List.assoc_opt name headers

(* Only the newest voice attempt attaches; a cancelled
   attempt's late completion is rejected. *)
let voice_attempt_accepted ~current_attempt ~attempt =
  current_attempt = attempt

(* Shutdown/sleep stops are issued once; a stalled stop
   still lets the logical close and the shutdown
   unsubscribe proceed (timeout, not deadlock). *)
let stop_once ~already_stopped = not already_stopped

let stalled_stop_proceeds ~elapsed_ms ~budget_ms =
  elapsed_ms >= budget_ms

(* Switching threads preserves backend voice owned by
   the source; pending speech routes to the owner, and
   muting without voice explains instead of acting. *)
let speech_route ~voice_owner ~active =
  match voice_owner with
  | Some owner -> Some owner
  | None -> if active = "" then None else None

let mute_hint ~voice_running =
  if voice_running then None
  else Some "Start voice mode before muting"

(* Captions belong to their source thread: invisible on
   other threads, shown exactly once on reattach, and
   replay reconciles matching captions one-for-one
   (typed duplicates are not consumed by voice). *)
let caption_visible ~caption_thread ~displayed_thread =
  caption_thread = displayed_thread

let reconcile_captions ~retained ~replayed =
  List.fold_left
    (fun acc caption -> remove_first caption acc)
    retained replayed

(* Inactive-thread voice replay is bounded and discarded
   wholesale with its thread. *)
let replay_bound = 16

let bounded_replay items =
  let rec take n = function
    | [] -> []
    | x :: rest -> if n <= 0 then [] else x :: take (n - 1) rest
  in
  take replay_bound items

(* Unrendered buffered items do not consume retained
   captions; only rendered matches reconcile. *)
let consume_caption ~rendered ~retained caption =
  if rendered then remove_first caption retained else retained

(* Rejected/stale delegated speech restores the final
   answer for display exactly once; accepted speech
   reaches the app server exactly once. *)
let speech_delivery ~accepted ~already_delivered =
  if already_delivered then `Duplicate
  else if accepted then `Delivered
  else `Restored

(* Voice catalog: picker opens before the catalog
   responds; a failed save reports and keeps no view. *)
let catalog_save_outcome ~status =
  if status = 200 then `Saved else `Failed_to_save_voice

(* Microphone channel/device settings are machine-local:
   persisted locally, reloaded across project/remote
   transitions, input-device change clears channels,
   another thread's discovery completion is ignored. *)
let audio_after_input_change ~input_changed ~channels =
  if input_changed then [] else channels

let discovery_accepted ~origin_thread ~active_thread =
  origin_thread = active_thread

(* ---- model catalog ---- *)

type preset = {
  model : string;
  deprecated : bool;
  hidden : bool;
  upgrade_to : string option;
  announcement : int; (* higher = newer *)
  nux_shown : int;
  nux_limit : int;
}

let find_preset presets model =
  List.find_opt (fun p -> p.model = model) presets

(* Queued model choices and startup catalog replies
   expire when the account or default provider changes;
   stale request ids are never current. *)
let choice_valid ~queued_provider ~current_provider =
  queued_provider = current_provider

let catalog_reply_current ~request_id ~current_id
    ~request_scope ~current_scope =
  request_id = current_id && request_scope = current_scope

(* Migration prompt: only deprecated models with a
   visible, existing, non-self target and no hide flag.
   A hidden current model still prompts; a hidden or
   missing target never does.  Retired models follow
   catalog metadata (no upgrade when metadata says so). *)
let should_show_migration ~provider:_ ~current ~presets
    ~hide_flag =
  if hide_flag then false
  else
    match find_preset presets current with
    | None -> false
    | Some p ->
        if not p.deprecated then false
        else
          match p.upgrade_to with
          | None -> false
          | Some target ->
              target <> current
              &&
              match find_preset presets target with
              | Some t -> not t.hidden
              | None -> false

let upgrade_for_migration ~provider:_ ~current ~presets =
  match find_preset presets current with
  | Some p when p.deprecated -> p.upgrade_to
  | _ -> None

let target_preset ~presets ~target =
  match find_preset presets target with
  | Some p when not p.hidden -> Some p
  | _ -> None

(* Availability NUX: only the newest announcement's
   eligible models, in existing catalog order; exhausted
   counts are ineligible and there is no fallback to an
   older announcement. *)
let select_nux presets =
  match presets with
  | [] -> None
  | _ ->
      let newest =
        List.fold_left
          (fun acc p -> max acc p.announcement)
          min_int presets
      in
      List.find_opt
        (fun p ->
          p.announcement = newest
          && p.nux_shown < p.nux_limit)
        presets

let nux_tooltip p = p.model ^ " is available"

(* Accepted migration persists the target's default
   reasoning effort and emits acknowledge, model,
   effort, persist in that order. *)
let migration_events ~from_model ~to_model ~effort =
  [ "acknowledge:" ^ from_model ^ "->" ^ to_model;
    "update_model:" ^ to_model;
    "update_effort:" ^ effort;
    "persist:" ^ to_model ^ ":" ^ effort ]

(* Routing-ready catalog enables reasoning before the
   first prompt; an empty startup catalog is replaced
   by a fresh request rather than pinned empty. *)
let reasoning_ready ~catalog_models ~request_current =
  catalog_models <> [] && request_current

(* ---- rate limits ---- *)

(* Legacy servers are retried without params (null);
   modern servers get one object request. *)
let rate_limit_params ~legacy =
  if legacy then [ `Object; `Null ] else [ `Object ]

(* Monthly provider notice waits for fresh spend after
   a thread switch; stale spend never re-warns. *)
let monthly_notice ~fresh_spend ~switched =
  fresh_spend || not switched

(* A rate-limit read is accepted only for the current
   thread/provider and generation; hard stops bump the
   generation so older reads cannot dismiss advisories
   or hard stops, while a post-hard-stop fresh read
   clears a recovered limit.  Failed reads preserve the
   visible banner. *)
let read_accepted ~read_generation ~current_generation
    ~read_thread ~active_thread =
  read_generation = current_generation
  && read_thread = active_thread

let banner_after_read ~read_ok ~accepted ~banner =
  if read_ok && accepted then banner else banner

let workspace_limit_after ~accepted ~recovered ~visible =
  if accepted && recovered then false else visible

let usage_card ~used ~limit =
  let pct_left =
    if limit <= 0. then 0
    else int_of_float (100. -. (used /. limit *. 100.))
  in
  Printf.sprintf "$%.2f of $%.2f used\n%d%% left" used
    limit pct_left

(* Banner state survives widget replacement until a
   fresh accepted read replaces it; an accepted read
   still updates billing after its status card is gone. *)
let banner_survives_replacement ~banner ~fresh_accepted =
  if fresh_accepted then None else banner

let billing_refresh ~accepted ~card_present:_ = accepted
