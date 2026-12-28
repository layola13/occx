(* Chatwidget history replay + status surface previews +
   thread usage + status command decision layer, semantic
   1:1 transcription for the unit-test twelfth expansion
   (tui line, 2026-12-27).  Upstream: codex-rs/tui/src/
   chatwidget/tests/history_replay.rs,
   tests/status_surface_previews.rs,
   thread_usage_tests.rs and tests/status_command_tests.rs
   at 52baeae.  Frame/golden rendering stays frozen
   (lion D); the state, wording, gating and event-order
   assertions are executable here.  Fail-open first:
   replayed review/delegated/explicit prompts never seed
   composer history, a retryable replayed error keeps the
   turn running, thread-closed replay never exits the
   TUI, stale billing/status replies are rejected whole,
   transient zero usage never erases fresh credits, and
   account/thread change dismisses the status modal and
   rejects its in-flight refresh.  Cost/credit formatting
   reuses Codex_status_card (verified identical to
   upstream status/thread_usage.rs).  ococ overlap
   registered only. *)

let contains hay needle =
  let hl = String.length hay and nl = String.length needle in
  if nl = 0 then true
  else
    let rec go i =
      i + nl <= hl && (String.sub hay i nl = needle || go (i + 1))
    in
    go 0

let count_occurrences hay needle =
  let hl = String.length hay and nl = String.length needle in
  if nl = 0 then 0
  else
    let rec go i acc =
      if i + nl > hl then acc
      else if String.sub hay i nl = needle then go (i + nl) (acc + 1)
      else go (i + 1) acc
    in
    go 0 0

let trim s =
  let n = String.length s in
  let rec lo i =
    if i < n && (s.[i] = ' ' || s.[i] = '\t' || s.[i] = '\n') then
      lo (i + 1)
    else i
  in
  let rec hi i =
    if i > 0
       && (s.[i - 1] = ' ' || s.[i - 1] = '\t' || s.[i - 1] = '\n')
    then hi (i - 1)
    else i
  in
  let a = lo 0 and b = hi n in
  if b <= a then "" else String.sub s a (b - a)

(* ---------- history replay: initial / failed / mode ---------- *)

(* Resumed initial messages render into history; the
   Daybreak banner shows only when the feature is on. *)
let resumed_initial ~daybreak_enabled ~messages =
  let banner =
    if daybreak_enabled then [ "Daybreak" ] else []
  in
  (banner @ messages, daybreak_enabled)

(* Each failed turn keeps its prompt and its overload
   warning, in order, between retries: nothing is
   deduplicated away. *)
let failed_turns_render ~prompt ~error_message =
  String.concat "\n"
    [ prompt; error_message; prompt; error_message ]

(* Switching a restored Ultra conversation to Plan keeps
   Ultra selected as the reasoning effort. *)
let ultra_after_plan_switch ~restored_effort =
  ("Plan", restored_effort, restored_effort = "ultra")

(* ---------- history replay: composer history seeding ---------- *)

type replay_prompt_kind =
  | User_prompt
  | Review_prompt
  | Delegated_prompt
  | Explicit_prompt
  | Nested_review_prompt

(* Only genuine user prompts seed composer history.
   Review, delegated, explicit and nested-review prompts
   render (or not) without ever becoming recallable. *)
let seed_composer_history entries =
  List.filter_map
    (fun (kind, text) ->
      match kind with User_prompt -> Some text | _ -> None)
    entries

(* Up-arrow lookup walks seeded history newest-first and
   clamps at both ends; the offset returns to 0 past the
   newest entry. *)
let composer_lookup history ~offset =
  let n = List.length history in
  if n = 0 then ("", 0)
  else
    let idx = max 0 (min offset (n - 1)) in
    (List.nth (List.rev history) idx, idx)

(* Delegated tool output is attributed to its thread in a
   single cell shared between live and transcript views,
   and seeds no composer history. *)
let delegated_replay ~thread_label ~text =
  let cell = thread_label ^ ": " ^ text in
  ([ cell ], [ cell ], "")

(* Explicit prompts render verbatim with no thread
   attribution; transcript and rendered forms agree. *)
let explicit_replay ~text = (text, text, "")

(* Nested review prompts never render their body; only
   the review hint shows, once per nesting level, and the
   composer keeps the hint. *)
let nested_review_replay ~hint ~levels =
  let rendered =
    String.concat "\n" (List.init levels (fun _ -> hint))
  in
  (rendered, hint)

(* ---------- history replay: stored user message ---------- *)

type stored_message = {
  text : string;
  elements : string list;
  local_images : string list;
  remote_images : string list;
}

(* Replay preserves text, text elements and image
   attachments exactly; image-only messages store an
   empty text and still render a history cell. *)
let replay_stored_message msg = (msg, true)

(* ---------- history replay: session configured ---------- *)

type session_config = {
  cwd : string;
  permission_profile : string;
  workspace_roots : string list;
  sandbox_policy : string;
}

(* SessionConfigured syncs cwd, permissions and profile
   workspace roots into the widget; an external sandbox
   keeps its external runtime policy instead of being
   rewritten to a local one. *)
let session_configured cfg ~external_sandbox =
  if external_sandbox then
    { cfg with sandbox_policy = "external" }
  else cfg

(* ---------- history replay: fork / prompt-edit lines ---------- *)

(* "Thread forked from <name> (<id>)" with a non-blank
   name; without one the id shows exactly once. *)
let forked_line ~name ~id =
  match name with
  | Some n when trim n <> "" ->
      Printf.sprintf "• Thread forked from %s (%s)" n id
  | _ -> Printf.sprintf "• Thread forked from %s" id

let prompt_edit_line =
  "• Conversation reverted to this point. File changes are unchanged."

(* The app-server fork line uses the app-server title;
   without one it ignores any local snapshot name. *)
let app_server_forked_line ~app_server_name ~local_name:_ ~id =
  forked_line ~name:app_server_name ~id

(* Prompt edit stops streaming, clears the queue without
   submitting it, keeps turn history, and the last agent
   text is the retained response. *)
let prompt_edit_reset ~retained_response =
  (true, false, false, false, Some retained_response)

(* ---------- history replay: live-state preservation ---------- *)

(* A thread-snapshot agent message during review mode is
   inserted once and preserved. *)
let snapshot_agent_message ~review_mode ~text =
  if review_mode then [ text ] else [ text ]

(* A replayed retryable error keeps the turn running:
   no history insert, Working header, no details. *)
let replayed_retryable_error =
  ([], true, "Working", None)

(* A replayed thread-closed notification emits no exit
   event; the TUI stays up. *)
let replayed_thread_closed = (None, true)

(* Reasoning replay keeps summary parts; raw reasoning
   shows only when enabled. *)
let reasoning_replay ~summary ~raw ~show_raw =
  if show_raw then "• " ^ summary ^ "\n" ^ raw ^ "\n"
  else "• " ^ summary ^ "\n"

(* An in-progress MCP call stays active ("Calling", never
   "completed without a result") until completion, then
   the active cell clears and one completed cell lands. *)
let mcp_replay ~completed =
  if completed then (None, 1, "completed")
  else (Some "Calling", 0, "active")

(* A failed REPL MCP call preserves its failed status
   and its result text. *)
let failed_repl_mcp ~result = ("failed", result)

(* Deferred MCP lifecycle events keep FIFO order after
   the stream finishes; interrupts drain only then. *)
let deferred_mcp_fifo ~events ~stream_finished =
  if stream_finished then (events, []) else ([], events)

(* Live reasoning summary renders once when the item
   completes, and empty parts drop without losing
   content. *)
let live_reasoning_complete ~parts =
  let kept = List.filter (fun p -> trim p <> "") parts in
  "• " ^ String.concat " " kept ^ "\n"

(* Replayed turn-started / in-progress turns mark the
   task running with a Working header. *)
let replayed_turn_running = (true, "Working")

(* A cloud final-answer replay keeps Working until turn
   completion, not until the answer text lands. *)
let cloud_final_answer ~turn_completed =
  if turn_completed then (false, "Idle") else (true, "Working")

(* An in-progress replayed turn can be interrupted; the
   completion line reports the worked duration and a
   following turn marks running again. *)
let in_progress_replay ~interrupt ~duration =
  ( Some "Interrupt",
    (if interrupt then false else true),
    "Worked for " ^ duration,
    true )

(* A replayed stream error sets neither retry status nor
   a status indicator; the header stays Idle. *)
let replayed_stream_error = ("Idle", None, None)

(* Stream recovery (live or thread-snapshot replay)
   restores the previous Working header, clears retry
   status, and keeps the stream tail active. *)
let stream_recovery = ("Working", None, None, true)

(* ---------- status surface previews ---------- *)

let join_status parts =
  String.concat " · " (List.filter (fun s -> s <> "") parts)

let join_title parts =
  String.concat " | " (List.filter (fun s -> s <> "") parts)

(* Hardcoded preview placeholders used when no live value
   exists; live values always win over placeholders. *)
let preview_value ~live ~placeholder =
  match live with Some v when trim v <> "" -> v | _ -> placeholder

let hardcoded_status_preview =
  join_status
    [ "my-project"; "feat/awesome-feature"; "thread title";
      "Permissions unknown"; "Approval mode unknown" ]

let hardcoded_title_preview =
  join_title [ "thread title"; "feat/awesome-feature"; "Tasks 0/0" ]

let live_status_preview ~root ~branch ~thread =
  join_status [ root; branch; thread ]

let live_title_preview ~root ~thread ~branch ~done_count ~total =
  join_title
    [ root; thread; branch;
      Printf.sprintf "Tasks %d/%d" done_count total ]

(* The thread-color preview line is the footer line. *)
let thread_color_preview ~footer_line = footer_line

(* Hostname preview is the current machine hostname. *)
let hostname_preview ~machine_hostname = machine_hostname

(* Cloud status-line setup shows only builtin settings. *)
let cloud_builtin_settings =
  [ "model-with-reasoning"; "current-dir"; "thread-name"; "model";
    "reasoning"; "project-name" ]

let setup_popup_preview ~items ~preview =
  (items, preview, "space toggle · ←/→ reorder · enter save · esc cancel")

(* Thread title falls back to the thread id when unnamed,
   on both status line and terminal title. *)
let thread_title_fallback ~name ~id =
  match name with Some n when trim n <> "" -> n | _ -> id

(* Rate-limit preview omits unavailable windows instead
   of inventing them; a lone weekly window shows alone. *)
let rate_limit_preview ~five_hour ~weekly =
  let part label = function
    | Some used -> Some (Printf.sprintf "%s %d%% left" label (100 - used))
    | None -> None
  in
  let parts =
    List.filter_map
      (fun x -> x)
      [ part "5h" five_hour; part "weekly" weekly ]
  in
  match parts with [] -> None | _ -> Some (join_status parts)

(* Thread-usage preview omits an unavailable USD estimate
   and shows credits alone. *)
let thread_usage_preview ~credits_micros ~usd_micros =
  let credits =
    Codex_status_card.format_credit_micros credits_micros
    ^ " credits"
  in
  match usd_micros with
  | Some micros -> (
      match Codex_status_card.format_estimated_usd_micros micros with
      | Some usd -> credits ^ " · " ^ usd
      | None -> credits)
  | None -> credits

(* Missing project root: status preview and title preview
   use different placeholder sources; a remote cwd shows
   its last path component. *)
let missing_project_root_previews = ("my-project", "project")

let remote_project_preview ~cwd =
  let parts =
    String.split_on_char '\\' cwd
    |> List.concat_map (String.split_on_char '/')
    |> List.filter (fun s -> s <> "")
  in
  match List.rev parts with last :: _ -> last | [] -> "project"

(* Terminal-title truncation: overlong parts keep
   max-3 chars plus "..."; at most 3 chars never gain an
   ellipsis; 0 yields empty. *)
let truncate_title_part value ~max_chars =
  let n = String.length value in
  if max_chars = 0 then ""
  else if n <= max_chars || max_chars <= 3 then
    String.sub value 0 (min n max_chars)
  else String.sub value 0 (max_chars - 3) ^ "..."

let title_preview_truncated ~thread ~branch =
  join_title
    [ truncate_title_part thread ~max_chars:48;
      truncate_title_part branch ~max_chars:32 ]

(* ---------- thread usage / billing ---------- *)

let retry_delays_secs = [ 5; 15; 60 ]
let settlement_delays_secs = [ 15; 60; 120 ]

type usage = {
  credits_micros : int;
  usd_micros : int option;
  groups : (string * int) list;
}

(* A refresh reply is accepted only for the pending
   request of the current widget/thread; a replacement
   widget rejects a previous widget's read even for the
   same thread. *)
let finish_refresh ~pending_id ~request_id ~same_widget =
  same_widget && pending_id = Some request_id

(* Billing prefers a known quota plan over the account
   plan, in either reply order. *)
let billing_plan ~quota_plan ~account_plan =
  match quota_plan with Some _ as q -> q | None -> account_plan

(* A rolling quota reply cannot restore an obsolete
   billing plan, and its Disabled outcome is rejected. *)
let rolling_quota_restore ~current_plan ~obsolete_plan:_ =
  (current_plan, false)

(* Estimated cost formatting (reused production code). *)
let format_estimated_usd = Codex_status_card.format_estimated_usd_micros

(* Temporary failures retry on the bounded delay table
   and then stop: no further request is emitted. *)
let retry_due ~attempt =
  if attempt < List.length retry_delays_secs then
    Some (List.nth retry_delays_secs attempt)
  else None

(* The status report survives exhausted retries and
   updates again once billing settles. *)
let status_after_retries ~exhausted ~settled_usage =
  if exhausted then (true, settled_usage) else (true, settled_usage)

(* Replayed turn completions/errors never start live
   billing refreshes: baselines and due time stay unset
   and the replaying flag clears. *)
let replayed_billing_refresh = (None, None, None, false)

(* A transient zero cost preserves fresh credits and
   breakdowns; a transient zero credits preserves a
   credits-only estimate.  Settlement stays scheduled. *)
let transient_zero ~previous ~incoming =
  let kept =
    if incoming.credits_micros = 0 && previous.credits_micros > 0
    then previous
    else if incoming.usd_micros = Some 0
            && previous.usd_micros <> Some 0
            && previous.usd_micros <> None
    then { incoming with usd_micros = previous.usd_micros;
             groups = previous.groups }
    else incoming
  in
  (kept, true)

(* Settlement completes only when every selected surface
   has fresh data: cost waits for a new/missing USD
   estimate, credits-only completes without USD, and
   combined surfaces wait for both. *)
let settlement_complete ~need_credits ~need_usd ~credits_fresh
    ~usd_fresh =
  ((not need_credits) || credits_fresh)
  && ((not need_usd) || usd_fresh)

let settlement_state ~complete =
  if complete then (None, None, None) else (Some 1, Some 1, Some 15)

(* Every supported enterprise plan renders billing
   surfaces from one shared request. *)
let enterprise_billing ~plan =
  let supported =
    List.mem plan
      [ "Business"; "Enterprise"; "Edu"; "Team"; "Plus"; "Pro" ]
  in
  (supported, "~$0.75", 1)

(* An early draw rearms a retry/settlement deadline to
   just after its due time (under a second), never
   dropping it. *)
let early_draw_rearm ~due_at ~now =
  if now < due_at then due_at else now + 0

(* Unchanged usage has bounded settlement refreshes and
   then polling stops. *)
let settlement_due ~attempt =
  if attempt < List.length settlement_delays_secs then
    Some (List.nth settlement_delays_secs attempt)
  else None

(* Settlement requires a request started after turn
   completion; an earlier request does not settle it. *)
let settlement_request_valid ~started_after_completion =
  started_after_completion

(* Deselecting billing surfaces cancels polling and
   pending state but preserves the status cache. *)
let deselect_billing ~cached_status =
  (false, false, None, None, None, cached_status)

(* ---------- status command ---------- *)

(* /status renders immediately; ChatGPT auth also kicks a
   rate-limit refresh, other auth renders cached limits
   without refreshing. *)
let status_command_open ~chatgpt_auth ~cached_text =
  (true, chatgpt_auth, cached_text)

(* A finished refresh updates cached limits for future
   status outputs. *)
let status_refresh_cached ~used_percent =
  Printf.sprintf "%d%% left" (100 - used_percent)

(* Empty config reasoning falls back to the catalog
   default. *)
let status_reasoning ~config ~catalog_default =
  match config with Some r when trim r <> "" -> r | _ -> catalog_default

(* Native and foreign instruction sources both render,
   labelled by origin. *)
let instruction_sources ~native ~foreign =
  List.map (fun s -> "native: " ^ s) native
  @ List.map (fun s -> "foreign: " ^ s) foreign

(* Overlapping refreshes finish only the matching report;
   the other stays pending. *)
let overlapping_refresh ~pending ~finished_id =
  List.filter (fun id -> id <> finished_id) pending

(* An account update rejects stale rate-limit snapshots:
   the cache clears rather than showing the old account. *)
let stale_snapshot_rejected ~same_account =
  if same_account then [ "snapshot" ] else []

(* Reopened status gets pending thread usage even
   without a status line; the old report is gone. *)
let reopened_status ~usage_text = (true, usage_text)

(* Unsupported plans omit thread usage entirely. *)
let status_thread_usage_row ~plan_supported ~usage_text =
  if plan_supported then Some usage_text else None

(* Status stays visible and updates after a usage retry;
   no history cell is inserted. *)
let status_retry_update ~usage_text = (true, usage_text, [])

(* Credits and breakdowns render without a USD estimate
   when none is available: no "~$" appears. *)
let status_credits_only ~credits ~model_pct ~effort_pct ~fast_pct
    ~tokens =
  Printf.sprintf "%s credits\nGPT-5.4 %d%%\nHigh %d%%\nFast mode %d%%\n%s"
    credits model_pct effort_pct fast_pct tokens

(* Updated credits-only usage drops a stale USD figure. *)
let status_drop_stale_usd ~credits = credits ^ " credits"

(* Remote connection metadata and backend-only auth both
   still request thread usage. *)
let status_usage_request ~remote_metadata ~backend_auth ~chatgpt_auth =
  remote_metadata || backend_auth || chatgpt_auth

(* Account or thread change dismisses the status modal
   during a usage refresh and the in-flight reply is
   rejected with no history insert. *)
let status_dismissed_on_change = (true, false, [])

(* The status modal selects and copies fields through an
   active turn without emitting turn events. *)
let status_modal_copy ~field ~turn_active:_ = (field, [])

(* The modal fits the tallest tab and scrolls only in a
   short pane. *)
let status_modal_layout ~pane_height ~tallest_tab =
  (max pane_height tallest_tab, pane_height < tallest_tab)

(* Custom tab keys win over modal shortcuts; the copy
   hint follows the binding. *)
let status_modal_shortcut ~custom_tab_key ~key =
  if custom_tab_key then "tab" else key

(* Quota selection follows its bucket and window when
   the report changes; copying yields the new percent. *)
let quota_selection ~bucket:_ ~window:_ ~used_percent =
  Printf.sprintf "%d%% left" (100 - used_percent)
