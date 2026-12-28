(* Chatwidget goal / model / permission / usage state
   (tui support round C, 2026-12-27).  Semantic 1:1
   surface for the unmapped chatwidget cluster:
   goal_menu + goal_status + goal_validation,
   model_picker + session_model_selection +
   reasoning_shortcuts + model_display_name,
   luna_reserve_usage + permission_shortcuts +
   permission_picker + rate_limit_recovery,
   usage_notice_tests + backend_banners_tests.
   Snapshot golden format stays frozen (lion D);
   state and wording are pinned.  Reuses
   Codex_precision_clock_color_goal token/elapsed
   formatting and Codex_usage_notice sparse-update
   state rather than duplicating them.  ococ overlap
   registered only; no replacement. *)

module Goal_fmt = Codex_precision_clock_color_goal
module Usage = Codex_usage_notice

(* ---- goal status / menu / validation ---- *)

type goal_status = Goal_fmt.goal_status

let max_goal_objective_chars = 4_000

let active_goal_usage token_budget tokens_used time_used =
  match token_budget with
  | Some budget ->
      Some
        (Printf.sprintf "%s / %s"
           (Goal_fmt.format_tokens_compact tokens_used)
           (Goal_fmt.format_tokens_compact budget))
  | None ->
      Some (Goal_fmt.format_goal_elapsed_seconds time_used)

let stopped_goal_budget_usage token_budget tokens_used =
  Option.map
    (fun budget ->
      Printf.sprintf "%s / %s tokens"
        (Goal_fmt.format_tokens_compact tokens_used)
        (Goal_fmt.format_tokens_compact budget))
    token_budget

let completed_goal_usage token_budget tokens_used time_used =
  match token_budget with
  | Some _ ->
      Printf.sprintf "%s tokens"
        (Goal_fmt.format_tokens_compact tokens_used)
  | None -> Goal_fmt.format_goal_elapsed_seconds time_used

(* Status-line indicator: (label, usage).  Paused /
   blocked / usage-limited carry no usage figure. *)
let goal_indicator status token_budget tokens_used time_used =
  let open Goal_fmt in
  match status with
  | Active ->
      ( "active",
        active_goal_usage token_budget tokens_used time_used )
  | Paused -> ("paused", None)
  | Blocked -> ("blocked", None)
  | Usage_limited -> ("usage limited", None)
  | Budget_limited ->
      ( "budget limited",
        stopped_goal_budget_usage token_budget tokens_used )
  | Complete ->
      ( "complete",
        Some
          (completed_goal_usage token_budget tokens_used
             time_used) )

(* Active elapsed counts only from max(observed, turn
   start): idle time before the turn never counts. *)
let goal_time_with_turn ~observed_at ~now ~turn_started_at
    ~time_used_seconds =
  match turn_started_at with
  | None -> time_used_seconds
  | Some started ->
      let baseline = max observed_at started in
      time_used_seconds + max 0 (now - baseline)

let goal_summary ~objective ~status ~token_budget
    ~tokens_used ~time_used_seconds =
  Goal_fmt.goal_status_label status ^ ": "
  ^ Goal_fmt.goal_usage_summary ~objective
      ~time_used_seconds ~token_budget ~tokens_used

(* Editing a terminal goal restarts it; resumable
   stopped statuses (blocked / usage-limited) and
   paused/active are preserved, budget always kept. *)
let goal_edit_status = function
  | Goal_fmt.Budget_limited | Goal_fmt.Complete ->
      Goal_fmt.Active
  | status -> status

let goal_edit_submission ~objective ~status ~token_budget =
  (objective, goal_edit_status status, token_budget)

(* Resume prompt: default (first) choice resumes;
   the leave-paused choice emits nothing. *)
let resume_paused_choice index =
  if index = 0 then Some Goal_fmt.Active else None

let trim_leading_blank s =
  let n = String.length s in
  let rec go i =
    if i < n && (s.[i] = ' ' || s.[i] = '\n' || s.[i] = '\t'
                 || s.[i] = '\r')
    then go (i + 1)
    else i
  in
  let i = go 0 in
  String.sub s i (n - i)

(* /goal objective: blank first lines are dropped,
   internal newlines preserved, and an oversized
   objective is emitted whole (never truncated here;
   the limit is enforced downstream).  No submit op
   is produced for a goal command. *)
let parse_goal_command text =
  let prefix = "/goal" in
  let plen = String.length prefix in
  if String.length text >= plen
     && String.sub text 0 plen = prefix
  then
    let rest =
      trim_leading_blank
        (String.sub text plen (String.length text - plen))
    in
    if rest = "" then None else Some rest
  else None

let paste_placeholder paste =
  Printf.sprintf "[Pasted Content %d chars]"
    (String.length paste)

(* Only the paste actually inserted becomes a pending
   paste; a literal placeholder typed in the composer
   stays literal text in the objective. *)
let goal_draft_with_inserted_paste ~composer_prefix ~paste =
  let placeholder = paste_placeholder paste in
  ( composer_prefix ^ placeholder,
    [ (placeholder, paste) ] )

(* A queued goal command drains first and stops the
   queue: later queued messages stay queued. *)
let drain_queued_goal queue =
  match queue with
  | [] -> (None, [])
  | first :: rest -> (
      match parse_goal_command first with
      | Some objective -> (Some objective, rest)
      | None -> (None, queue))

(* ---- reasoning shortcuts ---- *)

type direction = Raise | Lower

(* Advertised order wins (custom levels included);
   an unsupported current effort has no inferred
   position; bounds clamp to a no-op. *)
let next_reasoning_effort choices current direction =
  match current with
  | None -> None
  | Some current -> (
      let rec index i = function
        | [] -> None
        | choice :: _ when choice = current -> Some i
        | _ :: rest -> index (i + 1) rest
      in
      match index 0 choices with
      | None -> None
      | Some i ->
          let target =
            match direction with
            | Raise -> i + 1
            | Lower -> i - 1
          in
          if target < 0 then None
          else List.nth_opt choices target)

(* ---- model picker / session selection ---- *)

type server_target =
  | Local_daemon
  | Cloud
  | Remote
  | Embedded

let parse_version s =
  let s =
    if String.length s > 0 && s.[0] = 'v' then
      String.sub s 1 (String.length s - 1)
    else s
  in
  match String.split_on_char '.' s with
  | [ a; b; c ] -> (
      try
        Some
          ( int_of_string a, int_of_string b,
            int_of_string c )
      with _ -> None)
  | _ -> None

(* Older-local-server warning: local daemon only,
   known older server, notice enabled, not the
   reserve model; /daemon hint only for a managed
   daemon with daemon updates enabled.  Ownership
   is never copied across a cloud rebuild. *)
let model_menu_warning ~target ~managed_daemon
    ~daemon_updates ~show_notice ~model ~client ~server =
  if target <> Local_daemon || not show_notice
     || model = "gpt-reserve"
  then None
  else
    match (parse_version client, Option.bind server parse_version) with
    | Some client_v, Some server_v when server_v < client_v ->
        let base =
          Printf.sprintf
            "Older server v%s may list fewer models than \
             CLI v%s."
            (Option.value server ~default:"")
            client
        in
        if managed_daemon && daemon_updates then
          Some (base ^ " To update, see /daemon.")
        else Some base
    | _ -> None

(* Catalog request gate: only the current request id
   may populate the catalog; stale/late replies are
   ignored and never release queued input. *)
type catalog = {
  request_id : int option;
  models : string list;
  provider : string option;
  default_models : string list;
  session_only : bool;
  popup_open : bool;
  queued : string list;
}

let empty_catalog =
  { request_id = None; models = []; provider = None;
    default_models = []; session_only = false;
    popup_open = false; queued = [] }

let catalog_loading catalog = catalog.models = []

let on_models_loaded catalog request_id models =
  if catalog.request_id = Some request_id then
    ( true,
      { catalog with
        request_id = None; models; queued = [] } )
  else (false, catalog)

let on_models_failed catalog request_id =
  if catalog.request_id = Some request_id then
    (true, { catalog with request_id = None; queued = [] })
  else (false, catalog)

(* Choices stay session-only until the new provider
   source is verified against its definition. *)
let provider_requires_session_selection ~verified = not verified

let session_only_hint session_only =
  if session_only then
    Some "Changes apply only to this session."
  else None

type selection_event =
  | Select_session_model of string * string option
  | Apply_model_selection of string * string option
  | Astra_session of string * string * string option
  | No_selection

(* Existing thread: an effort-only change on the same
   model is session-only; switching model persists.
   Alternate/unverified provider: Enter is session
   only.  Astra final choices notify the original
   task.  A conflicting accept binding hides the
   session shortcut and 's' acts as accept. *)
let selection_on_final_choice ~current_model ~model ~effort
    ~alternate_provider ~session_key ~astra_thread =
  match astra_thread with
  | Some thread -> Astra_session (thread, model, effort)
  | None ->
      if alternate_provider || session_key
         || model = current_model
      then Select_session_model (model, effort)
      else Apply_model_selection (model, effort)

let session_shortcut_hint ~accept_binding =
  if accept_binding = "s" then None else Some "s session"

(* Settings-only /model command accepts the current
   hidden model; naming a model explicitly there
   selects nothing. *)
let settings_only_command ~current_model ~args_has_model
    ~effort ~service_tier =
  ignore service_tier;
  if args_has_model then No_selection
  else Select_session_model (current_model, effort)

(* Speed choices follow the target model, not the
   current one; completion completes the target's
   tier prefix; clearing the catalog closes the
   completion popup. *)
let speed_completion ~target_tiers ~prefix =
  List.find_opt
    (fun tier ->
      String.length tier >= String.length prefix
      && String.sub tier 0 (String.length prefix) = prefix)
    target_tiers

let speed_submission ~target_model ~target_tiers ~tier =
  if List.mem tier target_tiers then
    Some (target_model, tier)
  else None

let unconfirmed_provider_message =
  "Restart Codex to refresh /model. Use /exit, then \
   run codex again."

(* An unconfirmed provider switch blocks cached
   choices in old and new chats alike: no fetch, no
   selection, no scoped picker. *)
let picker_blocked_by_unconfirmed ~unconfirmed = unconfirmed

(* Display names are presentation only; the wire slug
   is what selection persists. *)
let default_model_display_name = "loading"
let luna_reserve_model = "gpt-reserve"

let model_display_name catalog model =
  if model = "" then default_model_display_name
  else if model = luna_reserve_model then "Luna Reserve"
  else
    match List.assoc_opt model catalog with
    | Some display -> display
    | None -> model

(* ---- luna reserve ---- *)

let luna_credits_url =
  "https://chatgpt.com/settings/usage?credits_modal=true"

let luna_pricing_url =
  "https://chatgpt.com/?cta_tab=personal&highlight_plan=plus#pricing"

(* Selector: arrows + Enter, digit shortcuts, Esc
   opens nothing; the draft survives every path and
   a periodic reply never reopens a closed selector. *)
let luna_selector_destination keys =
  let rec go selected = function
    | [] -> None
    | "down" :: rest -> go 1 rest
    | "up" :: rest -> go 0 rest
    | "enter" :: _ ->
        Some
          (if selected = 0 then luna_credits_url
           else luna_pricing_url)
    | "1" :: _ -> Some luna_credits_url
    | "2" :: _ -> Some luna_pricing_url
    | "esc" :: _ -> None
    | _ :: rest -> go selected rest
  in
  go 0 keys

let luna_status_label model =
  if model = luna_reserve_model then Some "Luna Reserve"
  else None

(* ---- permission shortcuts / picker ---- *)

(* A control binding whose letter is not ASCII (e.g.
   Cyrillic lookalike) is ambiguous and rejected;
   the physical cancellation key never selects a
   permission mode. *)
let binding_is_ambiguous ~ctrl ~letter_is_ascii =
  ctrl && not letter_is_ascii

let permission_key_applies ~ctrl ~letter_is_ascii
    ~is_cancellation =
  not (is_cancellation || binding_is_ambiguous ~ctrl
         ~letter_is_ascii)

type reviewer = User | Auto_review

(* Builtin cycle (guardian enabled): workspace/user
   -> workspace/auto-review -> read-only/user ->
   workspace/user; previous from read-only/user goes
   to workspace/auto-review.  Approval policy stays
   on-request; a pending shortcut is not duplicated. *)
let cycle_permission ~current ~reviewer ~direction =
  match (current, reviewer, direction) with
  | ":workspace", User, Raise -> (":workspace", Auto_review)
  | ":workspace", Auto_review, Raise -> (":read-only", User)
  | ":read-only", User, Raise -> (":workspace", User)
  | ":read-only", User, Lower -> (":workspace", Auto_review)
  | _ -> (current, reviewer)

(* Managed requirements can leave no alternative:
   then nothing is submitted, only a notice shows. *)
let permission_shortcut_allowed ~managed_no_alternative =
  not managed_no_alternative

(* Catalog loads once: pending fetch is reused, the
   loaded catalog is cached for the picker, and a
   disconnect forces a refetch. *)
type permission_catalog =
  | Not_loaded
  | Fetch_pending
  | Cached
  | Disconnected

let permission_fetch_needed = function
  | Not_loaded | Disconnected -> true
  | Fetch_pending | Cached -> false

(* Full-access confirmation: clipped rendering must
   disclose hidden warning text; the complete text
   carries the risk warning (cyber specialty adds
   its own).  Cancelling returns to the picker and
   applies nothing. *)
let full_access_complete_text specialty =
  match specialty with
  | Some "cyber" ->
      "Cyber models carry a higher risk. Ask for \
       approval. Yes, continue anyway"
  | _ ->
      "without your approval there is a risk of data \
       loss. Yes, continue anyway"

let full_access_clipped_discloses ~clipped_marker
    ~complete_text =
  clipped_marker
  && not (String.length complete_text = 0)

(* ---- rate-limit recovery ---- *)

type recovery = {
  pending : bool;
  queue : string list;
  settings_hold : bool;
  model : string;
}

(* Submissions during recovery are held in queue
   order; finishing after a model change drains
   exactly one, on the new model; a second finish
   is a no-op.  A settings hold survives recovery;
   an account change clears pending, not the queue. *)
let recovery_submit recovery message =
  if recovery.pending then
    { recovery with queue = recovery.queue @ [ message ] }
  else recovery

let recovery_finish recovery =
  if not recovery.pending || recovery.settings_hold then
    ({ recovery with pending = false }, None)
  else
    match recovery.queue with
    | [] -> ({ recovery with pending = false }, None)
    | first :: rest ->
        ( { recovery with pending = false; queue = rest },
          Some (recovery.model, first) )

let recovery_account_change recovery =
  { recovery with pending = false }

(* ---- usage notice ---- *)

(* Line wording: emphasis from 90% (bold), "only"
   from 95%, remaining clamps to <1% at/above 100;
   no hard-stop claim. *)
let usage_remaining used =
  if used >= 100 then "only <1%"
  else if used >= 95 then
    Printf.sprintf "only %d%%" (100 - used)
  else Printf.sprintf "%d%%" (100 - used)

let usage_bold used = used >= 90

(* Only a valid future reset time is shown: past,
   present and overflowing timestamps are omitted. *)
let reset_time_valid ~now ~resets_at =
  match resets_at with
  | Some ts -> ts > now && ts < 253_402_300_800
  | None -> false

let usage_line ~width ~used ~reset_suffix =
  if width <= 0 then None
  else
    let summary =
      Printf.sprintf "\xe2\x9a\xa0 5h limit: %s left%s \
                      \xc2\xb7 /status"
        (usage_remaining used) reset_suffix
    in
    let compact =
      Printf.sprintf "\xe2\x9a\xa0 5h %s left"
        (usage_remaining used)
    in
    let candidates =
      [ summary;
        Printf.sprintf "\xe2\x9a\xa0 5h limit: %s left \
                        \xc2\xb7 /status"
          (usage_remaining used);
        Printf.sprintf "\xe2\x9a\xa0 5h limit: %s left"
          (usage_remaining used);
        compact ]
    in
    match
      List.find_opt
        (fun c -> Codex_text.display_width c <= width)
        candidates
    with
    | Some _ as found -> found
    | None ->
        if Codex_text.display_width compact <= width then
          Some compact
        else None

(* Thresholds / sparse merge / authoritative replace
   / credits suppression reuse Codex_usage_notice. *)
let usage_window used minutes resets : Usage.window =
  { Usage.window_used_percent = used;
    window_minutes = minutes; window_resets_at = resets }

let usage_snapshot ?(credits = None) primary secondary
    plan_plus_or_team : Usage.snapshot =
  { Usage.snapshot_primary = primary;
    snapshot_secondary = secondary;
    snapshot_credits_usable = credits;
    snapshot_spend = None;
    snapshot_plan_plus_or_team = plan_plus_or_team }

let usage_current state =
  Option.map
    (fun (window, secondary) ->
      (window.Usage.window_used_percent, secondary))
    (Usage.current_window state)

(* Limit blockers suppress the notice and force a
   redraw; clearing them restores it, also redrawn. *)
let notice_visible ~has_notice ~blocked =
  has_notice && not blocked

(* Read ordering: a newer read failing never
   discards an older success; a rolling update
   invalidates only reads already started. *)
type read_gate = {
  started : int list;
  invalidated : int list;
}

let read_start gate id =
  { gate with started = gate.started @ [ id ] }

let read_rolling_update gate =
  { gate with invalidated = gate.started }

let read_applies gate id =
  List.mem id gate.started
  && not (List.mem id gate.invalidated)

(* ---- backend banner ---- *)

type presentation = Inline | Dismissible | No_presentation

let banner_esc_dismisses = function
  | Dismissible -> true
  | Inline | No_presentation -> false

(* Occurrence identity: explicit blocked-model slug
   wins over the legacy model slug; copy changes do
   not create a new occurrence, a new reset time or
   a reappearance after absence does. *)
type occurrence = {
  source_model : string;
  reset_at : int option;
  generation : int;
}

let occurrence_source ~explicit ~legacy =
  match explicit with Some slug -> slug | None -> legacy

let banner_visible ~occurrence ~dismissed ~current_model
    ~shown_models =
  let applicable =
    if shown_models = [] then
      occurrence.source_model = current_model
    else List.mem current_model shown_models
  in
  applicable && dismissed <> Some occurrence

(* A CTA never implies recovery: the banner stays,
   a duplicate owner-notification request while one
   is pending is refused, and its completion cannot
   cross an account change. *)
let owner_request_allowed ~pending ~same_account =
  same_account && not pending

(* Zero or unsupported actions preserve guidance and
   leave keys to the composer. *)
let banner_digit_goes_to_composer ~supported_actions =
  supported_actions = 0

(* A new turn dismisses only shown dismissible
   content; a turn on another model preserves a
   hidden occurrence. *)
let banner_after_turn ~presentation ~shown_before_submit =
  not (presentation = Dismissible && shown_before_submit)

(* A programmatically displaced switch prompt is
   restored; a user-dismissed one is not. *)
let switch_prompt_restored ~user_dismissed =
  not user_dismissed

(* Invalid content or absence removes the banner and
   restores the fallback notice. *)
let banner_content_valid ~title ~presentation_known =
  presentation_known
  && String.trim title <> ""

(* Fallback: first visible candidate in fallback
   order, only when auth is required; after the
   fallback finishes there is no further fallback,
   but the banner follows the selected model. *)
let banner_fallback ~requires_auth ~candidates =
  if not requires_auth then None
  else
    List.find_map
      (fun (model, visible) ->
        if visible then Some model else None)
      candidates

(* Sparse rolling updates preserve visible and
   dismissed occurrences unchanged. *)
let banner_sparse_preserved ~before ~after_rolling =
  before = after_rolling

(* A changed remedy keeps the fallback wording until
   an applicable replacement banner arrives. *)
let banner_remedy ~replacement_applicable ~fallback_text
    ~replacement_text =
  if replacement_applicable then replacement_text
  else fallback_text
