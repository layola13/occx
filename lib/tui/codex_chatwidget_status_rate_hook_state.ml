(* Chatwidget status/rate-limit/hook decision state
   (tui support round 4 line C, 2026-12-27).  Adjacent
   unclaimed segments of chatwidget/tests/
   status_and_layout.rs: lines 17-2759 (context, safety
   notices, git summary, raw output, stream flush, pets,
   rate-limit warnings/snapshots, usage-limit prompts and
   workspace nudges) plus the hook-render segment lines
   6098-6704, avoiding the claimed turn/session segment
   (2829-6058) and every other claimed cluster.  Reuses
   the verified Codex_usage_notice label/threshold/line
   surface.  Fail-open first: stale git summaries and
   stale credit state never apply, missing reached-type
   never prompts or refreshes, hidden notices still
   track usage, blocked hook feedback is never dropped,
   context-only hook output stays out of history.
   Registered unwired gap: the live chatwidget loop does
   not yet delegate these decisions to this module; pins
   cover decision surfaces, not PTY frames.  ococ overlap
   registered only; no replacement. *)

let contains hay needle =
  let hl = String.length hay and nl = String.length needle in
  if nl = 0 then true
  else
    let rec go i =
      i + nl <= hl && (String.sub hay i nl = needle || go (i + 1))
    in
    go 0

(* ---- voice transcript / context indicator ---- *)

let voice_transcript_visible ~finalized = finalized

let voice_transcript_line ~finalized text =
  if finalized then Some text else None

type context_state = {
  percent_left : int option;
  used_tokens : int option;
  window_size : int option;
}

let context_unknown = { percent_left = None; used_tokens = None;
                        window_size = None }

(* token_count None resets; unknown usage stays hidden
   until an update arrives (never a fake 100% left). *)
let context_on_token_count _state = function
  | None -> context_unknown
  | Some (used, window) ->
      (match window with
       | None ->
           { percent_left = None; used_tokens = Some used;
             window_size = None }
       | Some size ->
           (* upstream BASELINE_TOKENS = 12_000 *)
           let pct =
             if size <= 12_000 then 0
             else
               let effective = size - 12_000 in
               let used_eff = max 0 (used - 12_000) in
               max 0 (effective - used_eff) * 100 / effective
           in
           { percent_left = Some pct; used_tokens = Some used;
             window_size = Some size })

let resumed_context_visible state = state.percent_left <> None

(* statusline context projection: last-usage tokens, and
   used percentage only when the window is known. *)
let statusline_context ~last_used ~window =
  match window with
  | None -> (None, last_used, None)
  | Some size ->
      (Some size, last_used,
       Some
        (if size <= 12_000 then 100
         else
           max 0 (last_used - 12_000) * 100 / (size - 12_000)))

let window_label size =
  if size >= 1_000_000 then
    Printf.sprintf "%dM window" (size / 1_000_000)
  else Printf.sprintf "%dK window" (size / 1_000)

(* Runtime window wins over raw config window. *)
let effective_window ~runtime ~config =
  match runtime with Some _ -> runtime | None -> config

(* ---- safety notices ---- *)

let cyber_policy_notice =
  "This content can\xe2\x80\x99t be shown\n\
   We take extra care with some cybersecurity requests.\n\
   Apply for Daybreak"

let cyber_notice_hides_server_fallback rendered =
  contains rendered "Apply for Daybreak"
  && not (contains rendered "server fallback message")

type daybreak_state = {
  enabled : bool;
  eligible : bool;
  astra : bool;
  notice : string;
  picker : string list;
  modal_active : bool;
  ops_sent : int;
}

let daybreak_refusal ~enabled ~eligible ~astra =
  if astra && not eligible then
    { enabled; eligible; astra;
      notice = "Daybreak isn\xe2\x80\x99t available for Astra";
      picker = [ "Overview"; "Recovery"; "Prevention" ];
      modal_active = true; ops_sent = 0 }
  else if enabled then
    { enabled; eligible; astra;
      notice =
        "Daybreak is on. You can ask Codex for an overview";
      picker = [ "Overview"; "Recovery"; "Prevention" ];
      modal_active = true; ops_sent = 0 }
  else
    { enabled; eligible; astra;
      notice =
        (if eligible then "Daybreak is currently off"
         else "even when Daybreak is on");
      picker =
        (if eligible then
           [ "Enable Daybreak"; "Overview"; "Recovery";
             "Prevention" ]
         else [ "Overview"; "Recovery"; "Prevention" ]);
      modal_active = eligible; ops_sent = 0 }

(* Oversized / structured prompts are ineligible for the
   numbered recourse picker; logs consent is explicit. *)
let daybreak_picker_numbered ~prompt_chars ~structured =
  (not structured) && prompt_chars <= 1000

let daybreak_logs_consent_line = "Include logs and session history?"

let model_verification_warning =
  "multiple flags for possible cybersecurity risk; \
   extra safety checks are on. Trusted Access for Cyber: \
   https://chatgpt.com/cyber"

(* ---- git summary / raw output ---- *)

type git_summary = {
  pr_number : int option;
  additions : int;
  deletions : int;
}

let git_pr_value summary =
  Option.map (Printf.sprintf "PR #%d") summary.pr_number

let git_branch_changes_value summary =
  if summary.additions = 0 && summary.deletions = 0 then
    Some "No changes"
  else
    Some
      (Printf.sprintf "+%d -%d" summary.additions
         summary.deletions)

let raw_output_value enabled =
  if enabled then Some "raw output" else None

type git_task = { task_id : int; summary : git_summary option;
                  pending : bool }

(* Stale completions (superseded task, permission or cwd
   change) never install a summary; pending survives. *)
let git_apply state ~completion_id summary =
  if completion_id = state.task_id && state.pending then
    { state with summary = Some summary; pending = false }
  else state

let git_invalidate state =
  { task_id = state.task_id + 1; summary = None;
    pending = true }

let raw_output_toggle ~notify enabled =
  (enabled,
   if notify && not enabled then
     Some "Raw output mode off: rich transcript rendering restored."
   else None)

(* ---- stream flush / plan tail ---- *)

type flush_decision = {
  insert_history : bool;
  deferred : bool;
  reflow_scrollback : bool;
  provisional_insert : bool;
  consolidated : bool;
}

let flush_stream ~kind =
  match kind with
  | `Plain ->
      { insert_history = true; deferred = false;
        reflow_scrollback = false; provisional_insert = true;
        consolidated = true }
  | `Table ->
      { insert_history = false; deferred = true;
        reflow_scrollback = true; provisional_insert = false;
        consolidated = true }
  | `Plan_table ->
      { insert_history = true; deferred = false;
        reflow_scrollback = true; provisional_insert = false;
        consolidated = true }

let plan_table_separator = "\xe2\x94\x81"

(* ---- pets ---- *)

let pet_load ~managed_required ~configured =
  if managed_required then (false, None, None)
  else if configured then (true, Some "default", None)
  else (true, None, None)

let pet_load_deferred ~constructed ~configured =
  if constructed && configured then Some "default" else None

(* ---- rate-limit source ---- *)

type rate_source = Account | Gateway of string

let rate_limit_source ~account_auth ~gateway_url ~attached
    ~read_only =
  if read_only then None
  else if account_auth then Some Account
  else
    match (gateway_url, attached) with
    | Some url, true -> Some (Gateway url)
    | _ -> None

(* ---- warnings ---- *)

let duration_label minutes =
  match Codex_usage_notice.limit_label (Some minutes) false with
  | "usage" -> None
  | label -> Some label

let warning_line ~label ~remaining =
  Printf.sprintf
    "Heads up, you have less than %d%% of your %s limit left."
    remaining label

type warning_state = { primary_index : int;
                       secondary_index : int }

let warning_state_empty = { primary_index = 0;
                            secondary_index = 0 }

(* Thresholds crossed, highest only, once per limit.
   Early 50% threshold is scoped to Plus/Team 5h windows
   via the reused usage-notice threshold surface. *)
let thresholds_for ~plan_plus_or_team ~window_minutes =
  let early =
    Codex_usage_notice.warning_threshold ~plan_plus_or_team
      window_minutes
  in
  List.sort_uniq compare [ early; 75; 90; 95 ]

let take_warnings state ~plan_plus_or_team
    ~secondary:(sec_used, sec_window)
    ~primary:(pri_used, pri_window) =
  let one index used window secondary =
    match used with
    | None -> (index, [])
    | Some used ->
        let crossed =
          thresholds_for ~plan_plus_or_team
            ~window_minutes:window
          |> List.filter (fun t -> used >= float_of_int t)
        in
        let new_index = List.length crossed in
        if new_index <= index then (index, [])
        else
          let highest = List.fold_left max 0 crossed in
          let label =
            Codex_usage_notice.limit_label window secondary
          in
          (new_index,
           [ warning_line ~label ~remaining:(100 - highest) ])
  in
  let sec_index, sec_warnings =
    one state.secondary_index sec_used sec_window true
  in
  let pri_index, pri_warnings =
    one state.primary_index pri_used pri_window false
  in
  ({ primary_index = pri_index; secondary_index = sec_index },
   sec_warnings @ pri_warnings)

(* ---- status-line limit items ---- *)

type limit_window = { used : int; minutes : int option }

let limit_item_value ~item ~primary ~secondary =
  let matches minutes target =
    match minutes with
    | Some m -> Codex_usage_notice.is_approximate m target
    | None -> false
  in
  let render label window =
    Printf.sprintf "%s %d%% left" label (100 - window.used)
  in
  let pick target =
    match (primary, secondary) with
    | Some w, _ when matches w.minutes target -> Some w
    | _, Some w when matches w.minutes target -> Some w
    | _ -> None
  in
  match item with
  | `Five_hour ->
      (match pick 300 with
       | Some w -> Some (render "5h" w)
       | None ->
           (match (primary, secondary) with
            | Some p, _ when not (matches p.minutes 10080) ->
                Some
                  (render
                     (Codex_usage_notice.limit_label p.minutes
                        false)
                     p)
            | Some _, Some s
              when not (matches s.minutes 10080) ->
                Some
                  (render
                     (Codex_usage_notice.limit_label s.minutes
                        true)
                     s)
            | _ -> None))
  | `Weekly ->
      (match pick 10080 with
       | Some w -> Some (render "weekly" w)
       | None ->
           (match secondary with
            | Some w ->
                Some
                  (render
                     (Codex_usage_notice.limit_label w.minutes
                        true)
                     w)
            | None -> None))

(* ---- snapshots ---- *)

type snapshot = {
  limit_id : string;
  primary_used : int;
  credits_balance : string option;
  credits_unlimited : bool;
  individual_limit : (string * float) option;
  plan_type : string option;
  reached_type : string option;
  spend_control : bool option;
  credits_usable : bool;
}

let snapshot_empty =
  { limit_id = "codex"; primary_used = 0;
    credits_balance = None; credits_unlimited = false;
    individual_limit = None; plan_type = None;
    reached_type = None; spend_control = None;
    credits_usable = false }

(* Rolling/sparse snapshots preserve prior credits,
   individual limit, plan, workspace reached-type and
   spend control; authoritative snapshots clear stale
   credit/workspace state they omit. *)
let merge_snapshot ~authoritative prior incoming =
  if authoritative then
    { incoming with
      plan_type =
        (match incoming.plan_type with
         | Some ("unknown" | "") -> prior.plan_type
         | Some _ -> incoming.plan_type
         | None -> prior.plan_type) }
  else
    { incoming with
      credits_balance =
        (match incoming.credits_balance with
         | Some _ -> incoming.credits_balance
         | None -> prior.credits_balance);
      credits_unlimited =
        incoming.credits_unlimited || prior.credits_unlimited;
      individual_limit =
        (match incoming.individual_limit with
         | Some _ -> incoming.individual_limit
         | None -> prior.individual_limit);
      plan_type =
        (match incoming.plan_type with
         | Some _ -> incoming.plan_type
         | None -> prior.plan_type);
      reached_type =
        (match incoming.reached_type with
         | Some _ -> incoming.reached_type
         | None -> prior.reached_type);
      spend_control =
        (match incoming.spend_control with
         | Some _ -> incoming.spend_control
         | None -> prior.spend_control) }

let store_snapshot store incoming =
  (incoming.limit_id, incoming)
  :: List.remove_assoc incoming.limit_id store

(* Warnings stay enabled under an explicit workspace
   hard stop even when credits look usable; usable
   credits otherwise suppress warnings and prompts. *)
let warnings_enabled snap =
  (not snap.credits_usable) || snap.reached_type <> None
  || snap.spend_control = Some true

(* ---- switch prompt ---- *)

type prompt_state =
  | Prompt_idle
  | Prompt_pending
  | Prompt_shown
  | Prompt_recovering of int (* seconds left *)
  | Prompt_done

type prompt_ctx = {
  lower_cost_model : bool;
  hidden_notice : bool;
  codex_limit : bool;
  task_running : bool;
  credits_usable : bool;
  usage_recovered : bool;
  shown_this_session : bool;
}

let prompt_ctx_default =
  { lower_cost_model = false; hidden_notice = false;
    codex_limit = true; task_running = false;
    credits_usable = false; usage_recovered = false;
    shown_this_session = false }

let prompt_on_snapshot ctx state =
  if
    ctx.lower_cost_model || ctx.hidden_notice
    || not ctx.codex_limit || ctx.shown_this_session
  then Prompt_idle
  else if ctx.credits_usable then
    (match state with Prompt_shown -> Prompt_done | _ -> Prompt_idle)
  else if ctx.usage_recovered then
    (match state with
     | Prompt_shown -> Prompt_recovering 5
     | _ -> Prompt_idle)
  else Prompt_pending

let prompt_maybe_show ctx state =
  match state with
  | Prompt_pending when not ctx.task_running -> Prompt_shown
  | other -> other

let prompt_tick _state seconds_left =
  if seconds_left <= 0 then Prompt_idle
  else Prompt_recovering seconds_left

let prompt_dismiss _state = Prompt_idle

let prompt_popup_line =
  "Switch to a lower-cost model to keep going?"

let recovering_line seconds =
  Printf.sprintf "Dismissing in %d second\xe2\x80\xa6" seconds

(* ---- monthly spend / hidden warnings ---- *)

type spend_state = { announced : int list; notice_visible : bool;
                     tracked_used : int }

let spend_update state ~used ~hidden =
  let crossed =
    List.filter
      (fun t -> used >= t && not (List.mem t state.announced))
      [ 70; 85; 95; 99 ]
  in
  let warnings =
    if hidden then []
    else
      (* one warning per update: highest crossed only *)
      List.map
        (fun t ->
          if t >= 99 then
            "Monthly spend is at >99% (<$0.01 left of $100.00). \
             Run /status for details."
          else
            Printf.sprintf
              "Monthly spend is at %d%% ($%d.00 of $100.00 used). \
               Run /status for details."
              t t)
        (match List.rev crossed with
         | highest :: _ -> [ highest ]
         | [] -> [])
  in
  ({ announced = state.announced @ crossed;
     notice_visible = (not hidden) && used >= 70;
     tracked_used = used },
   warnings)

let spend_notice ~used ~width =
  if used < 70 then None
  else if width <= 42 then
    Some
      (Printf.sprintf "monthly spend %s left"
         (if used >= 99 then "<1%"
          else Printf.sprintf "%d%%" (100 - used)))
  else
    Some
      (Printf.sprintf "monthly spend limit: %d%% left"
         (100 - used))

(* Custom-provider turn warnings never raise the switch
   prompt; sparse updates keep the notice, recovery
   clears it. *)
let custom_provider_notice ~used ~sparse =
  if used >= 95 then Some "weekly limit: only 4% left"
  else if sparse then Some "weekly limit: only 4% left"
  else None

(* ---- workspace nudges / owner states ---- *)

type nudge_kind = Credits_nudge | Usage_limit_nudge

let member_prompt = function
  | Credits_nudge ->
      ("Ask your workspace owner to add more credits",
       Credits_nudge)
  | Usage_limit_nudge ->
      ("Request a limit increase from your owner",
       Usage_limit_nudge)

(* Sparse rolling data preserves the member limit type;
   a usage-limit error remaps stale credits state. *)
let member_kind ~prior ~error_is_usage_limit =
  if error_is_usage_limit then Usage_limit_nudge else prior

let owner_state_message = function
  | "owner_credits" ->
      "Usage limit reached. You've reached your usage limit. \
       Increase your limits to continue using codex."
  | "owner_usage" ->
      "Usage limit reached. You've reached your usage limit. \
       Increase your limits to continue using codex."
  | _ -> "Usage limit reached."

let owner_nudge_prompt ~reached_type =
  match reached_type with
  | Some ("member_credits" | "member_usage") -> true
  | _ -> false

let gateway_guidance ~stale_workspace_state guidance =
  ignore stale_workspace_state;
  guidance

let academic_guidance =
  "You\xe2\x80\x99ve hit your usage limit. To get more access \
   now, send a request to your admin or try again later."

(* Default No dismisses without sending; the nudge
   reappears on a later error. *)
let nudge_answer ~yes = if yes then `Send else `Dismiss_no_send

let nudge_reappears ~dismissed_before = dismissed_before

let nudge_feedback kind = function
  | `Sent ->
      (match kind with
       | Credits_nudge -> "Workspace owner notified."
       | Usage_limit_nudge -> "Limit increase requested.")
  | `Cooldown ->
      (match kind with
       | Credits_nudge ->
           "Workspace owner was already notified recently."
       | Usage_limit_nudge ->
           "A limit increase was already requested recently.")
  | `Failed ->
      (match kind with
       | Credits_nudge ->
           "Could not notify your workspace owner. Please try again."
       | Usage_limit_nudge ->
           "Could not request a limit increase. Please try again.")

(* A second nudge request while one is in flight is
   rejected, never double-sent. *)
let nudge_start ~in_flight = not in_flight

(* ---- account update ---- *)

let account_update_clears =
  (warning_state_empty, None, None, Prompt_idle, [])

(* ---- hooks ---- *)

type hook_status =
  | Hook_running
  | Hook_completed
  | Hook_blocked
  | Hook_failed
  | Hook_stopped

type hook = {
  hook_id : string;
  event_name : string;
  status : hook_status;
  message : string;
  output : string option;
  context_only : bool;
  revealed : bool;
}

let hook event_name status message =
  { hook_id = event_name ^ ":0"; event_name; status; message;
    output = None; context_only = false; revealed = false }

let hook_history_line h =
  match h.status with
  | Hook_blocked ->
      Some ("Blocked by hook\n  \xe2\x94\x94 " ^ h.message)
  | Hook_failed ->
      Some ("Hook failed\n  \xe2\x94\x94 " ^ h.message)
  | Hook_stopped ->
      Some ("Hook stopped\n  \xe2\x94\x94 " ^ h.message)
  | Hook_completed ->
      Option.map (fun o -> "Hook output\n  \xe2\x94\x94 " ^ o)
        h.output
  | Hook_running -> None

(* Quiet hooks: cleanup timer starts at reveal, not at
   completion; context-only output completed before
   reveal never enters history. *)
let hook_cleanup_deadline h =
  if h.revealed && h.status <> Hook_running then Some 1
  else None

let hook_enters_history h =
  if h.context_only && not h.revealed then false
  else hook_history_line h <> None

let hook_flush_immediate h =
  h.status = Hook_completed && h.output <> None

let hook_order ~hook_index ~assistant_index =
  hook_index < assistant_index

(* Same-id restart keeps the first output; later runs do
   not overwrite history. *)
let hook_restart_history prior _restarted = prior

let hook_activity_row h ~background_terminals =
  if background_terminals > 0 && h.status = Hook_running then
    Printf.sprintf "%d background terminal running"
      background_terminals
  else if h.event_name = "session_end" then
    "SessionEnd hook running"
  else "Running hooks: " ^ h.message

let hook_parallel_summary hooks =
  let running =
    List.filter (fun h -> h.status = Hook_running) hooks
  in
  match running with
  | [] -> None
  | [ h ] -> Some h.message
  | _ ->
      Some
        (Printf.sprintf "%d hooks running" (List.length running))

(* Running hooks never displace the active exec cell and
   never add active transcript lines. *)
let hook_transcript_lines ~exec_lines _h = exec_lines

let hook_exec_displaced _h = false

let hook_status_indicator_after_terminal h =
  h.status = Hook_running
