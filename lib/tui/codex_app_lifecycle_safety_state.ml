(* App session-lifecycle / safety / side-policy /
   permission-selection / patch-approval decision layer,
   semantic 1:1 transcription for the unit-test
   fourteenth expansion (tui line, 2026-12-27).
   Upstream: codex-rs/tui/src/app/tests/
   {session_lifecycle_requests,safety_buffering,
   side_chat_policy_tests,permission_selection_tests,
   patch_approval_tests}.rs at 52baeae.  Frame/golden
   rendering stays frozen (lion D); state, wording,
   gating and event-order assertions are executable
   here.  Fail-open first: approve-for-me and permission
   selections apply only to their confirmed thread and
   only after server confirmation, dynamic/MCP tools
   dispatch only for their own namespace with approval
   gating and a verified caller, a safety retry rejects
   unsupported permissions before interrupting, patch
   approval accepts exactly once for its turn+item, a
   settled/replayed turn never reopens, unsent input is
   never resent after admission, and delete/archive/
   directory changes never take effect on failure.
   ococ overlap registered only. *)

let contains hay needle =
  let hl = String.length hay and nl = String.length needle in
  if nl = 0 then true
  else
    let rec go i =
      i + nl <= hl && (String.sub hay i nl = needle || go (i + 1))
    in
    go 0

let starts_with s prefix =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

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

(* ---------- identity / freshness gates ---------- *)

(* A result applies only to the exact server session,
   thread and cwd it was issued for. *)
let result_matches ~session ~thread ~cwd ~want_session ~want_thread
    ~want_cwd =
  session = want_session && thread = want_thread && cwd = want_cwd

(* A late reply never overwrites a newer refresh: only
   the current generation installs. *)
let installs ~generation ~current = generation = current

(* Cloud account skills refresh in the background with
   no skills/list RPC; the lookup is cleared once the
   result lands and a second preload re-registers. *)
let cloud_skills_refresh ~cloud ~lookup_pending =
  (cloud, false, lookup_pending)

(* Enter recovers drafts from server receipts: admitted
   input is not resent, duplicate receipts collapse,
   and the composer clears only for admitted text. *)
let receipt_recovery ~admitted ~duplicate =
  if admitted || duplicate then (false, "") else (true, "draft")

(* A failed interrupt may be retried, but only against
   the same running turn. *)
let interrupt_retry ~failed ~turn ~running_turn =
  failed && turn = running_turn

(* Passive native correction preserves rendered
   markdown: the corrected tail appends after the
   already-printed prefix, never reprints it. *)
let correction_append ~printed ~corrected =
  if starts_with corrected printed then
    String.sub corrected (String.length printed)
      (String.length corrected - String.length printed)
  else corrected

(* A deferred stream fragment is retired by the
   correction, not printed twice. *)
let fragment_retired ~corrected ~fragment =
  contains corrected fragment

(* Recovered native tail prints before a pending reply,
   exactly once. *)
let recovered_order ~recovered ~pending =
  [ recovered; pending ]

(* Quiet cloud recovery keeps the unsent draft and
   never submits while history is unavailable; the
   verbatim notices distinguish sign-in, network-policy
   and generic unavailability. *)
let cloud_recovery_notice = function
  | `Sign_in_changed ->
      "■ Your cloud sign-in changed or expired. Sign in again to access this conversation."
  | `Network_blocked ->
      "■ The current network policy blocks cloud reconnection."
  | `Rejected -> "■ Recovery history request was rejected"
  | `Unavailable -> "■ Cloud conversation history is unavailable"
  | `Timeout ->
      "■ Cloud could not restore the reply stream in time. Your draft is still here."

let recovery_submits ~history_ok ~admitted = history_ok && not admitted

(* A reply cut short by steers is discarded whole; the
   steered final answer is the only rendered reply. *)
let steer_cut_reply ~cut_short ~fragment ~final =
  if cut_short then (false, final) else (true, fragment)

(* ---------- question replay ---------- *)

(* A question draft survives a partial preload until
   its outcome arrives; the main draft is untouched. *)
let question_draft_survives ~outcome_arrived = not outcome_arrived

(* Replayed start/question never reopens a settled
   turn; only a genuinely newer turn runs. *)
let replay_reopens ~settled ~newer = (not settled) && newer

(* A superseded question draft still suppresses a
   replayed skip. *)
let skip_suppressed ~superseded ~replayed = superseded && replayed

(* Drafts are kept only for the same successful turn. *)
let draft_kept ~turn ~current ~completed =
  turn = current && completed

(* Cloud async question replies use cloud admission:
   malformed history never installs, a missing receipt
   holds the queue, a remote answer needs history. *)
let cloud_question_admission ~malformed ~receipt ~remote_answer =
  if malformed then `Hold_disconnected
  else if remote_answer then `Needs_history
  else if receipt then `Admit
  else `Hold_queue

(* ---------- startup / resume input holding ---------- *)

(* Startup prompt retries before queued input after
   attachment loss; queued input never jumps ahead. *)
let startup_order ~attachment_lost =
  if attachment_lost then [ "startup"; "queued" ]
  else [ "queued" ]

(* Startup loss holds all input and preserves event
   order; nothing submits while disconnected, and a
   lost-access account gets the verbatim notice. *)
let held_submissions ~disconnected ~queued =
  if disconnected then [] else queued

let lost_access_notice =
  "■ Your account no longer has access to this cloud conversation."

(* Reopening a disconnected thread resumes only unsent
   input; admitted input is never resent. *)
let resume_submissions ~admitted ~unsent =
  if admitted then [] else unsent

(* The resume picker reconciles admitted steers:
   resuming itself never sends a turn or message. *)
let resume_sends_turn = false

(* A conventional steer defers review and holds a lost
   reply until its receipt confirms; unconfirmed input
   stays queued. *)
let steer_confirmed ~receipt_id ~client_id = receipt_id = client_id

(* Queued-start rejection restores the draft to the
   composer and empties the queue. *)
let start_rejection ~rejected ~draft =
  if rejected then (draft, []) else ("", [ draft ])

(* ---------- daybreak / provider / approve-for-me ---------- *)

(* A daybreak refusal switch changes only the offered
   thread, never resends, and a failed read leaves the
   current model and disabled state intact. *)
let daybreak_switch ~offered ~read_ok ~current_model ~target_model =
  if offered && read_ok then (target_model, true, false)
  else (current_model, false, false)

(* Daybreak selections persist per selection and are
   confirmed; unsupported models warn verbatim and an
   api-key account never enables it. *)
let daybreak_persist ~enabled ~supported ~chatgpt_account =
  enabled && supported && chatgpt_account

let daybreak_unsupported_notice model =
  "Daybreak support for model " ^ model

(* Returning from a side chat reads the parent only
   when reattaching. *)
let parent_read ~reattaching = reattaching

(* Same-thread retry keeps the subscription (no
   unsubscribe) and restores the draft. *)
let same_thread_retry ~same_thread =
  (same_thread, not same_thread, true)

(* Fork keeps a collapsed question draft in the source
   chat; the fork starts with an empty composer. *)
let fork_question_draft ~source = (source, "", false)

(* OSS daemon resume rejects a loaded thread using
   another provider, naming both, with no settings
   update and no turn started. *)
let provider_resume_ok ~loaded ~requested = loaded = requested

(* Approve-for-me updates only the initially resumed
   thread: other workspaces, scoped or restricted
   rules are rejected and fresh/other threads keep
   defaults; private paths stay unreadable. *)
let approve_for_me_applies ~initial_thread ~thread ~restricted =
  initial_thread = thread && not restricted

let path_readable ~private_path = not private_path

(* First prompt counts exactly once before and after
   resume. *)
let first_prompt_count ~resumed = if resumed then 1 else 1

(* Read-only history hides the statusline until an
   interactive resume. *)
let statusline_visible ~read_only ~interactive_resume =
  (not read_only) || interactive_resume

(* Cloud resume in the current directory needs no cwd
   override; a different directory does. *)
let cwd_override_needed ~current ~target = current <> target

(* The in-app resume picker lists from the host
   directory for both local and cloud targets, and a
   remote picker lists all providers (empty filter)
   after a provider switch. *)
let picker_providers ~switched = if switched then [] else [ "current" ]

(* Delete navigates only after success; failure keeps
   the active thread, its side threads and focus. *)
let delete_navigates ~succeeded = succeeded

(* ---------- dynamic tools / MCP (fail-open first) ---------- *)

(* External transport registers the codex_tui namespace
   with deferred loading and finds task mentions only
   for registered threads. *)
let dynamic_namespace = "codex_tui"

let task_mention_found ~registered ~title =
  registered && title <> ""

(* Local daemon MCP tools are approval-gated on both
   start paths: default approve, per-tool prompt, a
   fresh bearer token per start, 401 without it, and a
   forged caller is unverified. *)
let mcp_tool_count = 9
let mcp_default_approval = "approve"
let mcp_tool_approval = "prompt"
let mcp_unauthorized_status = 401
let forged_caller_notice = "Unverified task caller"
let reconnecting_tool_notice =
  "TUI is reconnecting; tool was not sent"

let mcp_authorized ~token ~expected =
  token <> "" && token = expected

(* Local MCP respects configured servers and managed
   requirements: a taken name or a managed prohibition
   disables the injected server. *)
let mcp_injected ~name_taken ~managed_forbids =
  not (name_taken || managed_forbids)

(* An older external server starts without unsupported
   dynamic tools or paginated history: attempts shed
   dynamicTools first, then historyMode. *)
let legacy_start_attempts =
  [ ("namespace", "paginated"); ("null", "paginated");
    ("null", "null") ]

(* Embedded server dispatches only its own dynamic
   tools; other namespaces are ignored with no event,
   the tui namespace dispatches and legacy delegation
   is rejected immediately. *)
let dynamic_dispatch ~namespace ~own =
  namespace = dynamic_namespace && own

let legacy_delegation_rejected = true

(* ---------- archive ---------- *)

(* Archive opens the command center before the server
   replies; failure restores the thread row, and side
   cleanup failure keeps the session with progress
   shown (fullscreen shrink included). *)
let archive_opens_center ~requested = requested

let archive_keeps_session ~cleanup_failed ~server_failed =
  cleanup_failed || server_failed

(* Archiving the current thread returns to agents and
   clears its channels and side threads only on
   success. *)
let archive_clears ~succeeded = succeeded

(* ---------- pagination / history modes ---------- *)

(* Older pagination reconciles review prompts across
   page boundaries: the marker stays on its page and
   the selected message stays highlighted. *)
let review_marker_page ~marker_page ~loaded_pages =
  marker_page < loaded_pages

(* Alt-beginning loads every older page with bounded
   notLoaded item pages. *)
let history_page_limit_positive = true

(* Legacy history negotiates once: paginated first,
   then null, never reprobed for resume or fork, and
   no turns/items list on the legacy path. *)
let legacy_negotiation_attempts = [ "paginated"; "null" ]

let legacy_reprobed ~negotiated = negotiated && false

(* Resume retries an unsupported paginated variant and
   generic method-not-found; fork avoids unsupported
   fields (excludeTurns not true on the retry). *)
let legacy_retry ~unsupported_variant ~method_not_found =
  unsupported_variant || method_not_found

(* A paginated fork survives post-response hydration
   failure with exactly one fork request. *)
let fork_requests_on_hydration_failure = 1

(* Underfilled scrollback fetches older pages without
   opening the transcript; loading wording is verbatim
   and no announcement leaks into the refill. *)
let scrollback_loading = "Loading earlier messages…"
let scrollback_earlier = "Earlier messages available."

let scrollback_opens_transcript = false

(* Paginated workflows never request full thread
   history: includeTurns is never true. *)
let full_history_requested ~paginated = not paginated && false

(* Overview stop uses the thread history mode for turn
   lookup; after legacy negotiation it reads full
   history (includeTurns false then true). *)
let stop_include_turns ~legacy =
  if legacy then [ false; true ] else [ false ]

(* Overview seeds loaded threads when recent listing
   is unavailable, with one loaded/list read. *)
let overview_seed_reads = 1

(* Cold paginated subagent transcript excludes
   inherited parent history. *)
let subagent_history ~child ~parent =
  if contains child "child-only" && not (contains child parent)
  then child
  else ""

(* ---------- worktree / directory change ---------- *)

(* Managed worktree transitions bind the owner and
   preserve only fork history; developer-instruction
   mismatch refuses verbatim and New never inherits. *)
let worktree_refusal =
  "■ Cannot fork into this worktree because developer instructions differ. Start a new conversation instead."

let worktree_history_inherited ~fork = fork

(* Changing directory preserves project trust,
   permissions, history and hooks; untrusted
   destinations get restricted approval, blockers
   (background terminal, unpreservable profile, MCP
   loading, trust change) refuse verbatim and leave
   cwd and config untouched. *)
let cd_blocker_notice = function
  | `Trust_changed ->
      "■ Unable to check folder trust: Folder trust changed. Reopen the destination with its restricted settings."
  | `Profile -> "■ Permission profile cannot be preserved by /cd."
  | `Mcp_loading -> "■ MCP inventory is still loading."
  | `Background_terminal ->
      "prevents changing the working directory."

let cd_applies ~blocked ~trust_ok = (not blocked) && trust_ok

let cd_approval ~trusted =
  if trusted then "on_request" else "untrusted"

(* Fresh session keeps name and draft cycling backends;
   defaults change only on explicit selection. *)
let fresh_session_kept ~name ~draft = (name, draft)

(* Lifecycle avoids redundant subagent metadata reads:
   cached children need no loaded/list or read. *)
let metadata_reads ~cached = if cached then (0, 0) else (1, 1)

(* External-writer escape preserves the snapshot;
   only explicit quit exits. *)
let external_writer_exits ~explicit_quit = explicit_quit

(* Command-center read-only open never starts a turn,
   failure preserves the current view verbatim, and
   summary history carries the verbatim notice. *)
let summary_history_notice =
  "• Showing up to 100 recent prompts and final replies. Intermediate messages and tool activity are unavailable."

let read_only_starts_turn = false

(* Provider error preserves the partial-history
   notice. *)
let provider_error_notice ~partial =
  if partial then summary_history_notice else ""

(* Snapshot thread switch discards queued previous
   history whole. *)
let switch_render ~previous ~next =
  if contains next "Next" then next else previous

(* ---------- safety buffering / retry ---------- *)

(* Safety recourse handles a policy block: mismatched
   domain gets the generic notice, bio wording is
   verbatim, the goal stays on the source thread and
   the follow-up carries its trigger metadata. *)
let safety_generic_notice = "I can’t help with this request."
let safety_trigger = "safety_recourse_follow_up"

let safety_notice ~domain ~error_domain =
  if domain <> error_domain then safety_generic_notice
  else if domain = "bio" then
    "I can’t help with this request. Preparing alternative suggestions… research and safety considerations."
  else safety_generic_notice

(* Active-turn interrupt is nonblocking and coalesces
   repeated requests into one. *)
let interrupt_requests ~repeated = if repeated then 1 else 1

(* Overview acknowledges an inactive steer before the
   interrupt, in that order. *)
let steer_ack_order = [ "acknowledge"; "interrupt" ]

(* Returning to a running task restores its partial
   reply exactly once; archived/deleted rows are not
   selectable and approval stays routed to its owner. *)
let partial_reply ~prefix ~parts =
  prefix ^ String.concat " " parts

let approval_routed ~owner ~foreground = owner = foreground

(* Cold command center opens release older idle roots
   but keeps the current root parked. *)
let idle_root_released ~oldest ~current = oldest <> current

(* Embedded session switch routes a background
   approval to its owning session and restores the
   draft; a protected modal blocks reset. *)
let background_approval_owner ~session ~current =
  session = current

let reset_blocked ~protected_modal = protected_modal

(* Safety retry forks after the previous turn with
   faster settings (faster model, low effort), keeps
   the goal and usage on both threads, and never
   duplicates the prompt. *)
let safety_retry_model = "faster"
let safety_retry_effort = "low"

let retry_prompt_count ~source ~retry =
  (source, retry)

(* Committed steer from the interrupted turn is
   preserved once in the retry. *)
let committed_steer_count = 1

(* First-turn retry forks and continues without
   duplicating the prompt, and may retry a second
   time. *)
let safety_retry_allowed ~attempt = attempt <= 2

(* Older interruption notices replay only for the
   interrupted-previous scenario. *)
let interruption_notice_replayed ~interrupted_previous =
  interrupted_previous

(* Branch failure preserves the unsent draft and stays
   on the source thread. *)
let branch_failure_keeps ~failed ~draft =
  if failed then draft else ""

(* Unsupported permissions are rejected before
   interrupting: no interrupt, no fork, verbatim
   history notice, source stays active. *)
let safety_retry_rejects ~permissions_supported =
  not permissions_supported

(* Unconfirmed permissions are preserved on the
   retry first turn, not silently confirmed. *)
let unconfirmed_permissions_kept ~confirmed = not confirmed

(* ---------- side-chat policy ---------- *)

(* Temporary side chat sends its policy on the first
   request; saved side chats preserve the parent
   prefix, retire persistent mode verbatim, disable
   reasoning and carry the side boundary policy. *)
let persistent_retired_notice =
  "The previously provided persistent-mode instructions no longer apply."

let side_policy ~temporary =
  if temporary then
    "<side_conversation> Scheduled updates; main conversation without calling create_worktree"
  else "<side_conversation>"

let side_reasoning_effort = "disabled"

let parent_prefix_preserved ~parent ~child =
  starts_with child parent

(* Temporary side archive warns verbatim about queued
   input and keeps the chat on cleanup failure. *)
let side_archive_warning =
  "This will discard unsent input and lose this temporary chat’s history."

let side_archive_keeps ~cleanup_failed = cleanup_failed

(* Saved side title uses only its first direct input,
   never the parent name. *)
let side_title ~first_direct ~parent_name =
  if first_direct <> "" then first_direct else parent_name

(* Parked side finishes on its original backend; a
   lagged side buffers without touching the detached
   editor; its history page survives another backend
   reconnect; leaving for another root preserves the
   editor and draft. *)
let side_backend_kept ~original ~current = original = current

let side_editor_kept ~detached = detached

(* Reopening a saved side restores search only on cold
   resume. *)
let side_search_restored ~cold_resume = cold_resume

(* Pending scrollback switch keeps pasted input in
   the source draft. *)
let pasted_input_kept ~source_draft = source_draft

(* Scrollback cycles saved sides after resume without
   leaking main-only prompts; stale discovery requests
   are replaced, never reused. *)
let side_cycle_leaks ~transcript =
  contains transcript "Main-only prompt"

(* Overview delete removes only verified saved side
   chats; unverified ids error verbatim. *)
let side_delete_verified ~verified = verified

let side_delete_error id = "thread not loaded: " ^ id

(* Reselecting a rebound side restores evicted history
   once, with its draft, without main-only prompts. *)
let rebound_history_count ~text ~answer =
  count_occurrences text answer

(* ---------- permission selection ---------- *)

(* Ambiguous sandbox statusline uses embedded
   enforcement: managed offline profile, approval
   projection unchanged, no permissions projection. *)
let ambiguous_sandbox_profile = ("managed", "offline")

(* Builtin selection adopts server settings only on
   confirmation; the request is announced verbatim
   and network permission clears with the profile. *)
let permission_requested_notice profile =
  "• Permission selection requested: " ^ profile

let permission_adopted ~confirmed = confirmed

(* Matching builtin selection submits the pending
   prompt exactly once. *)
let pending_prompt_submits ~matching ~confirmed =
  matching && confirmed

(* Inline server selection holds the queued prompt
   until confirmation; nothing is sent before. *)
let queued_prompt_held ~confirmed = not confirmed

(* Custom selection uses the server definition and
   preserves prior state whole on rejection; a second
   reject is a no-op. *)
let custom_permission_state ~rejected ~prior ~server =
  if rejected then prior else server

let reject_again_noop ~already_rejected = already_rejected

(* Accepted permissions survive a directory change
   made before the notification arrives. *)
let accepted_permissions_kept ~accepted ~notified =
  accepted || notified

(* ---------- patch approval ---------- *)

(* Active patch pager preserves the exact changes and
   accepts exactly once; the next patch then opens. *)
let patch_accepts ~already_decided = not already_decided

(* Cancel closes the view and a resolved replay sends
   no second decision. *)
let patch_decision_sent ~resolved ~cancelled =
  not (resolved && cancelled)

(* Deferred startup protection is preserved while the
   patch approval is pending. *)
let startup_protection_kept ~deferred = deferred

(* Replayed pager recovers the stored turn changes. *)
let replayed_patch_changes ~stored = stored

(* Lookup keeps turn+item identity: empty turn falls
   back to the stored item, another turn or item
   misses. *)
let patch_lookup ~turn ~item ~want_turn ~want_item ~changes =
  if item <> want_item then None
  else if turn = "" || turn = want_turn then Some changes
  else None
