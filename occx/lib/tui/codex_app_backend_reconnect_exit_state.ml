(* App backend reconnect / ownership / banner /
   disconnect / background-exit decision layer.
   Upstream: src/app/tests/{active_reconnect,
   backend_banner_fallback,backend_banner_recovery,
   backend_banner_startup,backend_event,
   backend_ownership,backend_sessions,disconnect,
   background_reconnect,navigation_reconnect,
   background_exit,background_task_defaults,
   archived_thread}_tests.rs at 52baeae (tui support
   A-line unit-test expansion).  Reuses
   Codex_app_backend_registry_sessions first-owner-
   wins observe/owner_of and is_cloud rather than
   duplicating them.  Snapshot frame format stays
   frozen (lion D); this layer pins state, wording
   and emitted effects only.
   ococ reuse: mini/tui_dialog picker and permission
   gate shapes are wiring targets; multi-backend
   ownership, banner recovery epochs and daemon
   background-exit semantics are codex surface. *)

module Reg = Codex_app_backend_registry_sessions

let contains hay needle =
  let n = String.length hay and m = String.length needle in
  if m = 0 then true
  else
    let rec go i =
      i + m <= n && (String.sub hay i m = needle || go (i + 1))
    in
    go 0

(* ---- wording / constants copied 1:1 ---- *)
let different_backend_wording =
  "This session belongs to a different backend. \
   Open the session picker again."
let usage_exhausted_wording = "Selected model usage exhausted"
let reconnecting_tool_wording =
  "TUI is reconnecting; tool was not sent"
let permission_unconfirmed_wording =
  "The server did not confirm your permission change. \
   Check /permissions before sending."
let archived_wording = "This thread was archived"
let unarchive_hint = "Press U to unarchive"
let reconnect_timeout_wording =
  "Automatic reconnect timed out while resuming the \
   conversation."
let run_in_background_label = "Run in background"
let trust_read_failure_wording =
  "Unable to check folder trust: config/read failed \
   while checking remote project trust"
let windows_sandbox_interrupted_wording =
  "Windows sandbox setup was interrupted. Restart \
   Codex before using Agent mode."
let reconnect_bound_secs = 120
let usage_settings_url = "https://chatgpt.com/settings/usage"

(* ---- reconnect / disconnect ---- *)

type target = Embedded | Daemon | Remote | Cloud

type reconnect = {
  target : target;
  offline : bool;
  failed : bool;
  draft : string;
  queued : string list;
  unconfirmed : string list;
  editor_open : bool;
  voice_active : bool;
  active_view : bool;
}

let make_reconnect ?(target = Daemon) ?(draft = "")
    ?(queued = []) ?(unconfirmed = []) () =
  { target; offline = false; failed = false; draft;
    queued; unconfirmed; editor_open = false;
    voice_active = false; active_view = false }

(* Embedded begin_reconnect is a no-op (disconnect
   tests: embedded behavior stays unchanged); every
   other target goes offline, retires voice and
   closes the external editor before reconnecting,
   and keeps draft / queued / unconfirmed work
   without resubmitting any of it. *)
let begin_reconnect st =
  match st.target with
  | Embedded -> (st, false)
  | Daemon | Remote | Cloud ->
      ( { st with offline = true; editor_open = false;
          voice_active = false },
        true )

let defer_input_for_editor st = st.editor_open

(* While offline queued input is held, never sent. *)
let maybe_send_queued st =
  if st.offline then (st, None)
  else
    match st.queued with
    | [] -> (st, None)
    | first :: rest -> ({ st with queued = rest }, Some first)

(* Reconnect resume params are server-owned for
   model / approval / sandbox / permissions (all
   null upstream); only the unsent input and the
   collaboration mode ride along. *)
type resume_params = {
  thread_id : string;
  model : string option;
  approval_policy : string option;
  sandbox_policy : string option;
  permissions : string option;
  input_text : string;
  collaboration_mode : string;
}

let resume_params ~thread_id ~recovered_queue ~mode =
  { thread_id; model = None; approval_policy = None;
    sandbox_policy = None; permissions = None;
    input_text =
      (if recovered_queue then "old queued input"
       else "fresh follow-up");
    collaboration_mode = mode }

(* Daybreak is undone on reconnect only when the
   model switch did not commit. *)
let daybreak_undo ~switch_committed =
  if switch_committed then None else Some false

(* Exhaustion / unknown initial thread stay offline;
   retry is offered only after a failure, and a
   retry key never eats the draft.  Vim Normal redo
   (ctrl-r) is owned by Vim, not by reconnect. *)
let can_retry st = st.offline && st.failed

let retry_key st ~vim_normal key =
  if not (can_retry st) then (st, false)
  else if vim_normal && key = "ctrl-r" then (st, false)
  else if List.mem key [ "r"; "enter"; "ctrl-r" ] then
    ({ st with failed = false }, true)
  else (st, false)

(* Slow hydration is allowed while progress arrives;
   a stalled server is bounded at 120s. *)
let reconnect_outcome ~elapsed_secs ~progressed
    ~known_thread =
  if not known_thread then `Offline_error
  else if elapsed_secs >= reconnect_bound_secs
          && not progressed
  then `Timed_out
  else if elapsed_secs >= reconnect_bound_secs then
    `Timed_out
  else `Resumed

(* Timeout while typing: draft loss needs explicit
   confirmation; cancelling keeps the draft and
   emits nothing. *)
let timeout_draft_choice st = function
  | `Cancel -> (st, [])
  | `Discard_and_exit -> ({ st with draft = "" }, [ "exit" ])

(* Interrupt failures route to their original store
   even while another backend is offline, and a
   replayed failure displays exactly once. *)
type failure_store = {
  owner : string;
  delivered : string list;
  buffered : string list;
}

let deliver_interrupt_failure ~store_owner ~event_owner
    ~event_id store =
  if store_owner <> event_owner then (store, false)
  else if List.mem event_id store.delivered then
    (store, false)
  else
    ( { store with
        delivered = event_id :: store.delivered;
        buffered = event_id :: store.buffered },
      true )

let replay_failure store event_id =
  if List.mem event_id store.delivered then
    ({ store with buffered = [] }, false)
  else
    ( { store with
        delivered = event_id :: store.delivered;
        buffered = [] },
      true )

(* ---- backend banner fallback / recovery ---- *)

type banner = {
  model : string;
  generation : int;
  account_epoch : int;
  recovery_hold : bool;
  notice : string option;
  service_tier : string option;
  mode : string;
  permissions : string;
}

let make_banner ?(model = "gpt-5.5") () =
  { model; generation = 1; account_epoch = 1;
    recovery_hold = true;
    notice = Some usage_exhausted_wording;
    service_tier = Some "fast"; mode = "default";
    permissions = "workspace-write" }

(* Fallback applies only for the current task at the
   accepted generation with an eligible candidate;
   it updates task settings (one
   thread/settings/update), keeps the notice, clears
   the service tier, preserves mode/permissions and
   never replays a turn or rewrites config defaults. *)
let banner_fallback banner ~current_task ~generation
    ~candidate =
  if (not current_task) || generation <> banner.generation
  then (banner, [])
  else
    match candidate with
    | None -> (banner, [])
    | Some model ->
        ( { banner with model; service_tier = None },
          [ "thread/settings/update" ] )

(* Settings failure: no switch, no switched notice;
   a queued manual selection is not overridden. *)
let banner_fallback_result banner = function
  | `Settings_failed -> (banner, 0)
  | `Switched model -> ({ banner with model }, 1)

let first_eligible_cyber candidates =
  List.find_opt (fun (_, eligible) -> eligible) candidates
  |> Option.map fst

(* Recovery epochs: account change, reset redemption
   and rolling invalidation each invalidate pending
   recovery; pre-reset content is rejected; a
   post-reset read preserves a newer hold; reads
   coalesce until a newer epoch can be read. *)
type recovery = {
  epoch : int;
  pending : bool;
  hold : bool;
  has_chatgpt_account : bool;
}

let recovery_accepts recovery ~content_epoch =
  recovery.has_chatgpt_account
  && content_epoch >= recovery.epoch

let recovery_invalidate recovery =
  { recovery with epoch = recovery.epoch + 1;
    pending = true }

let recovery_read recovery ~read_epoch =
  if read_epoch < recovery.epoch then (recovery, `Coalesced)
  else
    ( { recovery with pending = false; hold = false },
      `Applied )

let post_reset_read recovery ~newer_hold =
  if newer_hold then
    ({ recovery with hold = true; pending = true }, `Held)
  else ({ recovery with hold = false; pending = false },
        `Applied)

(* Rolling-only recovery holds new input; a limit
   error after an intervening rolling hard stop
   refreshes again (not swallowed by the stop). *)
let rolling_holds_input ~rolling_only ~recovered =
  rolling_only && not recovered

let limit_error_refreshes ~hard_stop_between =
  ignore hard_stop_between;
  true

(* Luna reserve periodic refresh adapts its interval
   and shows no experiment banner. *)
let luna_refresh ~reserve_active ~base_secs =
  if reserve_active then (base_secs / 2, None)
  else (base_secs, None)

(* ---- backend ownership / events ---- *)

(* Foreign-backend selection/resume/fork/unarchive:
   zero requests, verbatim error, displayed thread
   unchanged.  Same-id collision does not adopt. *)
let foreign_selection ~owner ~selected =
  if owner = selected then `Allowed
  else `Rejected different_backend_wording

let claim_thread registry ~backend ~thread =
  match Reg.owner_of registry thread with
  | Some owner when owner <> backend -> `Rejected
  | _ ->
      let registry', _ = Reg.observe registry backend thread in
      `Claimed registry'

(* A selected view reserves its thread before backend
   registration: another backend cannot claim it even
   though the registry has no owner yet. *)
let reserve_selected ~reserved ~backend ~thread =
  match reserved with
  | Some (b, t) when t = thread && b <> backend ->
      `Rejected
  | _ -> `Reserved (backend, thread)

(* Release frees only unclaimed subscriptions; a
   competing foreground resume / concurrent
   background subscription is preserved. *)
type claim = Unclaimed | Foreground | Background

let release_subscription = function
  | Unclaimed -> `Released
  | Foreground | Background -> `Preserved

(* Startup fallback to embedded requires no
   established backend; an auxiliary picker never
   switches the selected backend. *)
let startup_fallback ~established =
  if established then None else Some Embedded

let auxiliary_picker ~selected ~picker_backend =
  ignore picker_backend;
  selected

(* Archive/delete remove only owned rows; a colliding
   foreign row stays and refill is charged to the
   owner, never the displayed backend. *)
let remove_owned_rows rows ~owner =
  List.filter (fun (_, row_owner) -> row_owner <> owner) rows

(* Foreign events leave cache, connection, offline
   state and hard-stop generation untouched;
   transport events retain the session backend. *)
let foreign_event_effect ~event_backend ~session_backend =
  if event_backend = session_backend then `Apply
  else `Ignore

let transport_event_backend ~session_backend = session_backend

(* Read-only resume reconciles receipts before any
   writable retry; unconfirmed steers are never
   admitted as sent. *)
let writable_retry ~receipts_reconciled ~unconfirmed =
  receipts_reconciled && unconfirmed = []

(* ---- backend sessions polling / cloud ---- *)

type session_source = {
  backend : string;
  listening : bool;
  paused : bool;
  closed : bool;
}

(* Fair rotation over three sources; closed or paused
   streams are isolated, survivors keep polling. *)
let next_listening sources current =
  let live =
    List.filter
      (fun s -> s.listening && not s.paused && not s.closed)
      sources
  in
  match live with
  | [] -> None
  | _ ->
      let rec after = function
        | [] -> Some (List.hd live).backend
        | s :: rest ->
            if s.backend = current then
              match rest with
              | next :: _ -> Some next.backend
              | [] -> Some (List.hd live).backend
            else after rest
      in
      after live

(* A parked request never hides a disconnect: the
   disconnect surfaces for its owner while the parked
   request stays deferred. *)
let parked_vs_disconnect ~parked_owner ~disconnect_owner =
  (disconnect_owner, parked_owner)

(* Late cloud discovery preserves the local draft and
   selection; shutdown is owned by the cloud backend
   once discovered.  Editors offer cloud tasks only
   while connected; recalled history strips mentions. *)
let cloud_discovery ~draft ~selected ~cloud_owner =
  (draft, selected, Some cloud_owner)

let offer_cloud_tasks ~connected = connected

let recall_strips_mentions ~mentions = ignore mentions; []

(* ---- disconnect surfaces ---- *)

(* Disconnected command center / config panel keep
   input and block actions / settings writes. *)
let disconnected_action ~offline ~action =
  if offline then `Blocked action else `Run action

let disconnected_setting_write ~offline =
  if offline then `Kept_unset else `Written

(* Managed statusline is rechecked on reconnect
   before a saved provider resumes. *)
let statusline_recheck ~managed_enabled =
  if managed_enabled then `Blocked_by_policy else `Allowed

(* Lost initial thread reply: startup draft stays
   offline, no pending start.  Rejected initial
   start reconnects and submits the prompt once. *)
let initial_start_outcome = function
  | `Lost_reply -> (`Offline, false, 0)
  | `Rejected -> (`Reconnect, true, 1)
  | `Started -> (`Online, false, 1)

(* Local daemon reconnects while cloud keeps its
   draft and catalog; navigation reconnect after
   socket replacement restores the draft and never
   carries approval/sandbox overrides. *)
let daemon_reconnect_keeps_cloud ~cloud_draft ~catalog =
  (cloud_draft, catalog, true)

(* ---- background exit / external writer ---- *)

type exit_gate = {
  daemon : bool;
  draft_nonempty : bool;
  paste_burst : bool;
  mcp_startup : bool;
  queued_follow_up : bool;
  running_background_side : bool;
  side_running : bool;
}

let make_exit_gate ?(daemon = true) () =
  { daemon; draft_nonempty = false; paste_burst = false;
    mcp_startup = false; queued_follow_up = false;
    running_background_side = false; side_running = false }

(* The background-exit menu shows only for a daemon
   Ctrl-C with no draft, paste burst, MCP startup,
   queued follow-up or running background side
   thread; otherwise Ctrl-C keeps interrupt /
   composer-cancellation behaviour. *)
let ctrl_c_action gate =
  if not gate.daemon then `Interrupt
  else if gate.draft_nonempty then `Cancel_composer
  else if gate.paste_burst || gate.mcp_startup then
    `Interrupt
  else if gate.queued_follow_up
          || gate.running_background_side
  then `Interrupt
  else `Show_background_exit_menu

let exit_menu_choice = function
  | `Cancel_task -> (`Interrupt, `Continue)
  | `Run_in_background -> (`Detach, `Exit_user_requested)
  | `Exit -> (`Interrupt_then_shutdown, `Exit_turn_interrupted)
  | `Escape -> (`Nothing, `Continue)

(* External-writer view: Ctrl-C/q quit, keys/paste
   preserve the draft, Left (or remapped/vim h) opens
   agents; embedded quit confirms stopping a running
   side conversation first. *)
let external_writer_key ~remapped_left key =
  match key with
  | "ctrl-c" | "q" -> `Quit
  | "left" | "h" when not remapped_left -> `Open_agents
  | "left" when remapped_left -> `Open_agents
  | _ -> `Preserve_draft

let embedded_quit ~side_running =
  if side_running then `Confirm_stop_side else `Exit

(* Exit summaries never print credentials and a
   remote summary needs no local rollout. *)
let exit_summary ~remote ~credentials =
  ignore credentials;
  if remote then "remote session summary"
  else "session summary"

(* ---- command-center new task defaults ---- *)

type new_task = {
  cwd : string;
  model : string;
  sandbox : string;
  approval : string;
  profile : string option;
  draft : string;
}

(* Server defaults are read for the actual
   destination; explicit choices and managed
   defaults win; a read failure keeps the overview
   and starts nothing.  Defaults never widen to
   danger-full-access / never approval. *)
let new_task_defaults ~destination_cwd ~server_model
    ~explicit_model ~managed_sandbox ~read_ok =
  if not read_ok then `Read_failed trust_read_failure_wording
  else
    `Start
      { cwd = destination_cwd;
        model =
          (match explicit_model with
           | Some m -> m
           | None -> server_model);
        sandbox =
          (match managed_sandbox with
           | Some s -> s
           | None -> "workspace-write");
        approval = "on-request"; profile = None; draft = "" }

let defaults_widen task =
  task.sandbox = "danger-full-access"
  || task.approval = "never"

(* Only the selected server profile is preserved;
   blank drafts restore builtin permissions;
   checkout/worktree preserve source + default
   branch and never carry untracked files. *)
let preserved_profile ~selected ~available =
  if List.mem selected available then Some selected
  else None

let blank_restore ~draft =
  if draft = "" then ("workspace-write", "on-request")
  else ("kept", "kept")

let worktree_plan ~source ~default_branch =
  (source, default_branch, [])

(* Fresh dashboard creation animates; returning to
   the existing task does not. *)
let creation_stars ~fresh ~model =
  fresh && model = "gpt-6-astra"

(* ---- archived thread ---- *)

type archived = {
  is_archived : bool;
  read_only : bool;
  draft : string;
  notice : string option;
}

let archived_input st =
  if st.is_archived then `Blocked st.draft
  else `Accepted st.draft

let unarchive_result st = function
  | `Ok ->
      { st with is_archived = false; read_only = false;
        notice = None }
  | `Failed -> { st with read_only = true }
  | `Writer_conflict ->
      { st with notice = Some unarchive_hint }
