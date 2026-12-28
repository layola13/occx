(* App agents overview actions / discovery / threads /
   pins / usage / details / new / preload / archive.
   Upstream (52baeae): app/agents_overview_actions.rs
   (753) + agents_overview_threads.rs (867) +
   agents_overview_discovery.rs (806) +
   agents_overview_new.rs (383) + agents_overview_pins.rs
   (276) + agents_overview_usage.rs (228) +
   agents_overview_details.rs (341) +
   agents_overview_archive.rs (106) +
   agents_overview_preload.rs (114).
   Transcription only; no pty/differential this round.
   ococ reuse (header-named, no dune dep per CONTRACT
   section 6): mini/mini_live loop+footer+scrollback,
   tui_notty paint/events, tui_input editor, tui_dialog
   picker/confirm, permission.ml hybrid Once/Always/
   Reject shape (unchanged; archive/delete confirm is
   codex wording over that interaction), tui_util
   width/grapheme.  ococ has no shared/device pins,
   demand-driven history discovery, cloud preload or
   worktree session creation; new-written codex surface.
   0 lines moved.  Approximations: ThreadId/BackendId/
   Uuid strings, Thread rows injected, async RPC/fs/
   worktree as decision plans, SHA-256 hex injected. *)

(* ---- wording / constants copied 1:1 ---- *)
let archive_sign_in_error =
  "Could not verify Cloud sign-in. Sign in again and reopen Codex."
let reconnect_before_archive =
  "Reconnect to this task before archiving it."
let reconnect_before_pin =
  "Reconnect to this task before changing its pin."
let unpinned_in_cloud = "Unpinned in Cloud"
let still_pinned_device =
  "Still pinned on this device. Unpin again to remove the device pin."
let action_view_id = "agents-overview-action"
let cancel_label = "Cancel"
let back_to_agents = "Back to agents"
let no_valid_server_response = "No valid response from the server."
let no_saved_history = "No saved history for this task."
let close_other_session =
  "Close this task or its agents in the other session."
let work_may_have_stopped =
  "Work may have stopped. Resume the task to continue, or retry the action."
let page_size = 10
let pinned_page_limit = 100
let no_state_db_wording =
  "state DB unavailable for section-ordered thread listing"
let repeated_cursor_wording =
  "Pinned history returned a repeated cursor"
let recent_detail_limit = 10
let pin_batch = 8
let pin_recheck_secs = 60
let pin_retry_secs = 10
let pin_resolve_deadline_secs = 2
let usage_refresh_interval_secs = 60
let preview_chars = 512
let cloud_preview_timed_out = "Cloud preview timed out"
let cloud_preview_unavailable = "Cloud preview unavailable"
let device_pin_read_error = "Cannot read the device pin list."
let device_pin_load_warn =
  "failed to load cloud pins from this device"
let list_pinned_warn = "failed to list pinned agent threads"
let read_agent_thread_warn = "failed to read agent thread"
let list_more_warn = "failed to list more agent threads"
let list_archived_pins_warn = "failed to list archived pins"
let usage_timeout_wording = "dashboard usage request timed out"

(* ---- discovery visibility / pinning support ---- *)
let is_visible_in_overview ~ephemeral ~attached_to =
  (not ephemeral) && attached_to = None

let is_overview_root ~ephemeral ~attached_to ~parent
    ~source_is_thread_spawn =
  is_visible_in_overview ~ephemeral ~attached_to
  && parent = None && not source_is_thread_spawn

(* supports_pinning: root only.  Cloud: non-subagent and
   originator in CLOUD_ORIGINATORS.  Local: Cli/VsCode/
   Exec/AppServer or Custom atlas/chatgpt. *)
let supports_pinning ~is_root ~cloud ~source ~originator
    ~cloud_originators =
  if not is_root then false
  else if cloud then
    source <> "SubAgent"
    && (match originator with
        | Some o -> List.mem o cloud_originators | None -> false)
  else
    List.mem source [ "Cli"; "VsCode"; "Exec"; "AppServer" ]
    || source = "Custom:atlas" || source = "Custom:chatgpt"

(* listed_threads: unread iff read_states[id].first_unread
   present; receipt paired before buffering/merging. *)
let listed_unread ~has_read_state ~first_unread =
  has_read_state && first_unread

(* list_pinned_threads params copied: include_attached
   false, current_account_only true, limit 100, sort
   SectionPosition, model_providers [], archived flag,
   section PINNED, use_state_db_only true; cloud one
   source pass, local adds Exec+AppServer pass. *)
let pinned_source_passes ~cloud =
  if cloud then [ [] ] else [ []; [ "Exec"; "AppServer" ] ]

(* Server error -32602..=-32600, or archived -32603
   ending NO_STATE_DB, yields Ok(None) (pinning
   unsupported); other errors propagate; repeated cursor
   is a hard error. *)
type pinned_list_plan = Pinned_ok | Pinned_unsupported
  | Pinned_error of string

let pinned_list_error_plan ~code ~message ~archived =
  if code >= -32602 && code <= -32600 then Pinned_unsupported
  else if archived && code = -32603
          && String.length message >= String.length no_state_db_wording
          && String.sub message
               (String.length message
                - String.length no_state_db_wording)
               (String.length no_state_db_wording)
             = no_state_db_wording
  then Pinned_unsupported
  else Pinned_error message

let pinned_cursor_plan ~seen cursor =
  if List.mem cursor seen then Error repeated_cursor_wording
  else Ok (cursor :: seen)

(* ---- discovery paging ---- *)
(* SourcePage default: RecencyAt, PAGE_SIZE=10, not
   archived, not exhausted.  Two sources: interactive +
   other (Exec/AppServer); cloud forces other exhausted. *)
let discovery_has_more sources =
  List.exists (fun (exhausted, rows) -> (not exhausted) || rows > 0)
    sources

(* next_batch: fill both sources concurrently (join),
   merge by timestamp desc, tie id desc, up to limit;
   complete = both fills complete.  Timestamp: search
   sort timestamp else recency_at else updated_at. *)
let batch_timestamp ~search_timestamp ~recency_at ~updated_at =
  match search_timestamp with
  | Some t -> t
  | None -> (match recency_at with Some t -> t | None -> updated_at)

let merge_batch_order rows =
  List.sort
    (fun (ta, ida) (tb, idb) ->
      match compare tb ta with 0 -> compare idb ida | c -> c)
    rows

(* next_overview_page local non-refresh: dedupe by parsed
   ThreadId, first occurrence wins. *)
let dedupe_rows ids =
  let rec go seen = function
    | [] -> []
    | x :: rest ->
        if List.mem x seen then go seen rest
        else x :: go (x :: seen) rest
  in
  go [] ids

(* Cloud refresh walks displayed history independently of
   Show more; restart clears cloud_refresh; frontier is
   oldest delivered (timestamp,id). *)
let cloud_refresh_pending_plan ~has_cloud_refresh =
  has_cloud_refresh

(* HistorySort order_key/timestamp: Relevance ranks title
   match then recency; Created/Updated by timestamp. *)
type title_match = Match_exact | Match_prefix | Match_substring
  | Match_none

let title_match_rank = function
  | Match_exact -> 0 | Match_prefix -> 1
  | Match_substring -> 2 | Match_none -> 3

let matches_query ~title ~name ~cwd ~query =
  (* Upstream searches "{name} {} {cwd}" lowercased
     haystack (discovery.rs matches_query); query is
     pre-lowercased by caller. *)
  let hay = String.lowercase_ascii (name ^ " " ^ title ^ " " ^ cwd) in
  let q = String.lowercase_ascii query in
  if q = "" then true
  else
    let lh = String.length hay and lq = String.length q in
    let rec go i =
      i + lq <= lh && (String.sub hay i lq = q || go (i + 1))
    in
    go 0

(* HistoryCursor: has_more iff cursor present and not
   exhausted; invalidate_backend drops that backend's
   discovery + search starts. *)
let history_cursor_has_more ~cursor ~exhausted =
  cursor <> None && not exhausted

let invalidate_backend_plan ~backend ~owner = backend = owner

(* search_agents_overview: each new query scans active
   backend from start with own paging cursor; apply page
   only for current search id. *)
let apply_search_page_plan ~page_search_id ~current_search_id =
  page_search_id = current_search_id

(* ---- pins ---- *)
type shared_pins = Shared_unknown | Shared_disabled
  | Shared_listed of string list
type pin_target = Pin_shared | Pin_device | Pin_shared_and_device
type pin_error = Pin_sign_in | Pin_failed of string
  | Pin_device_cleanup

(* Shared sections take precedence; device pins are
   ordered IDs for connected user+workspace only; never
   upload device pins on refresh.  A failed first request
   (Unknown) does not authorize new device-only pins. *)
let pin_target_of ~shared ~device_ids ~has_device id =
  let in_device = List.mem id device_ids in
  match shared with
  | Shared_listed _ids when not in_device -> Some Pin_shared
  | Shared_listed ids when List.mem id ids ->
      Some Pin_shared_and_device
  | Shared_unknown when not in_device -> None
  | _ -> if has_device then Some Pin_device else None

(* ids: shared first, then visible device pins. *)
let pin_ids ~shared ~visible_device =
  (match shared with Shared_listed ids -> ids | _ -> [])
  @ visible_device

(* visible_device_pin: owner matches, not archived/
   removed, listed row supports cloud pinning.  A device
   file alone cannot establish ownership. *)
let visible_device_pin ~owner_matches ~archived ~removed
    ~listed_supports =
  owner_matches && not archived && not removed && listed_supports

let update_ids ids id ~pinned =
  if not pinned then List.filter (fun x -> x <> id) ids
  else if List.mem id ids then ids else ids @ [ id ]

(* update: shared unless target Device; device unless
   target Shared. *)
let pin_update_plan target =
  (target <> Pin_device, target <> Pin_shared)

(* pin_check_due: retry read, shared Unknown, or any
   device check missing/due. *)
let pin_check_due ~retry_device_read ~shared ~checks_due =
  retry_device_read || shared = Shared_unknown || checks_due

(* pin_file: codex_home/cloud-pins-{sha256 hex of JSON
   [viewer]}.json; lock file replaces extension. *)
let pin_file_name ~digest_hex = "cloud-pins-" ^ digest_hex ^ ".json"
let pin_lock_name file =
  if Filename.check_suffix file ".json" then
    Filename.chop_suffix file ".json" ^ ".lock"
  else file ^ ".lock"

(* read_ids: NotFound -> []; parse failure -> InvalidData
   wording above; other io errors propagate. *)
type read_ids_plan = Read_ids_ok | Read_ids_empty
  | Read_ids_invalid | Read_ids_error

let read_ids_plan ~not_found ~parse_ok =
  if not_found then Read_ids_empty
  else if parse_ok then Read_ids_ok else Read_ids_invalid

(* save_device_pin: create lock (no truncate), try_lock,
   re-read, update, write_atomically JSON ids. *)
let save_device_pin_order =
  [ "open_lock_create_no_truncate"; "try_lock"; "read_ids";
    "update_ids"; "write_atomically" ]

(* load_device: cloud handle + viewer required; no viewer
   clears device + retry flag; read error warns wording;
   resolve only with device + discovery. *)
let load_device_plan ~is_cloud ~has_viewer =
  if not is_cloud then `Skip
  else if not has_viewer then `Clear_device
  else `Read_and_resolve

(* DevicePins.resolve: known rows recheck +60s; missing
   due (or refresh_older) sorted unstarted/known-last by
   due, truncate BATCH=8 unless refresh_older, 2s
   deadline, buffer_unordered 8; failure retry +10s,
   success recheck +60s, unsupported known id ->
   unavailable_cloud_pins. *)
let pin_resolve_truncate ~refresh_older missing =
  if refresh_older then missing
  else
    let rec take n = function
      | [] -> [] | x :: r -> if n <= 0 then [] else x :: take (n-1) r
    in
    take pin_batch missing

let pin_resolve_outcome ~ok ~supported ~known =
  if not ok then `Retry_after pin_retry_secs
  else if supported then `Insert_and_recheck pin_recheck_secs
  else if known then `Unavailable_and_recheck pin_recheck_secs
  else `Recheck pin_recheck_secs

(* ---- actions ---- *)
type overview_action = Action_archive | Action_delete
  | Action_pin | Action_unpin

let action_verb = function
  | Action_archive -> "archive" | Action_delete -> "delete"
  | Action_pin -> "pin" | Action_unpin -> "unpin"

(* confirm modal: Archive “{name}”? / Delete wording,
   Cancel item; lifecycle header lines render above. *)
let confirm_title action name =
  match action with
  | Action_archive -> "Archive “" ^ name ^ "”?"
  | Action_delete -> "Delete “" ^ name ^ "”?"
  | Action_pin -> "Pin “" ^ name ^ "”?"
  | Action_unpin -> "Unpin “" ^ name ^ "”?"

(* toggle pin: reconnect gate, login check for cloud
   (archive sign-in error), complete maps PinError:
   SignIn -> archive_sign_in_error, DeviceCleanup ->
   Unpinned in Cloud + still-pinned note when shared
   removed but device remains, Failed -> Failed to
   Failed to pin-or-unpin task with error. *)
let pin_failure_wording ~pinned error =
  "Failed to " ^ (if pinned then "pin" else "unpin")
  ^ " task: " ^ error

let pin_complete_notice = function
  | Pin_sign_in -> Some archive_sign_in_error
  | Pin_device_cleanup -> Some unpinned_in_cloud
  | Pin_failed e -> Some e

(* run action with login: known subtree first; no rollout
   / no saved history / other-session errors map to
   wording above; failure "Could not {verb} task" plus
   work-may-have-stopped for archive/delete. *)
let action_error_wording action error =
  "Could not " ^ action_verb action ^ " task"
  ^ (if error = "" then "" else " " ^ error)

let known_subtree_plan ~root ~children =
  root :: children

(* refresh_after_overview_action: refresh owner backend,
   selection successor precomputed, removal finish
   clears pending archive/hidden state. *)
let refresh_after_action_order =
  [ "selection_successor"; "finish_overview_removal";
    "refresh_backend"; "repaint" ]

(* archive/unarchive thread: archive hides + pending
   outcome; unarchive restores archived marker + pin
   refresh. *)
let archive_thread_plan ~archiving =
  if archiving then [ "start_archive"; "hide_row"; "await_outcome" ]
  else [ "clear_archived"; "pin_refresh"; "refresh_threads" ]

(* ---- threads refresh ---- *)
(* detail_thread_ids capped RECENT_DETAIL_LIMIT=10;
   establishes_task on content/status; show_started_task
   inserts + selects; remove clears stores; show_more
   pages discovery; notification tracking marks unread/
   activity; refresh coalesces per backend. *)
let detail_thread_ids ids =
  let rec take n = function
    | [] -> [] | x :: r -> if n <= 0 then [] else x :: take (n-1) r
  in
  take recent_detail_limit ids

let refresh_coalesce_plan ~active_backend ~backend =
  if active_backend = Some backend then `Coalesce else `Start

(* ---- usage ---- *)
(* refresh every 60s for selected/visible thread;
   backend switch resets; finish only for pending
   (thread,uuid); lines: Tokens: {in} in / {out} out,
   Est. usage: {credits} credits. *)
let usage_lines ~input_tokens ~output_tokens ~credits =
  [ "Tokens: " ^ input_tokens ^ " in / " ^ output_tokens ^ " out";
    "Est. usage: " ^ credits ^ " credits" ]

(* usage_lines (agents_overview_usage.rs): token totals
   come from the tokens record when present, else the
   per-group sum -- a group sum is None when there are no
   groups or any group count is missing/negative, so
   incomplete billing never shows partial totals; each
   present side renders "{compact} in/out" joined by
   " \xc2\xb7 ".  Estimate line (hidden for member usage):
   credits unless a native-USD plan or negative micros,
   plus the estimated/native USD cost when formattable,
   joined the same way; empty value lists drop the line. *)
let usage_lines_of_groups ~tokens ~groups ~credits_micros
    ~native_usd_plan ~native_micros ~estimated_micros
    ~member_usage_hidden =
  let sum pick =
    match groups with
    | [] -> None
    | _ ->
        List.fold_left
          (fun acc group ->
            match (acc, pick group) with
            | Some total, Some n when n >= 0 -> Some (total + n)
            | _ -> None)
          (Some 0) groups
  in
  let input =
    match tokens with
    | Some (input, _) -> Some input
    | None -> sum fst
  in
  let output =
    match tokens with
    | Some (_, output) -> Some output
    | None -> sum snd
  in
  let token_parts =
    (match input with
     | Some n ->
         [ Codex_status_card.format_tokens_compact n ^ " in" ]
     | None -> [])
    @ (match output with
       | Some n ->
           [ Codex_status_card.format_tokens_compact n ^ " out" ]
       | None -> [])
  in
  let estimate_parts =
    if member_usage_hidden then []
    else
      (match credits_micros with
       | Some micros when (not native_usd_plan) && micros >= 0 ->
           [ Codex_status_card.format_credit_micros micros
             ^ " credits" ]
       | _ -> [])
      @ (match
           Codex_status_card.thread_cost_micros
             ~native_usd_plan ~native_micros ~estimated_micros
         with
         | Some micros ->
             (match
                Codex_status_card.format_estimated_usd_micros
                  micros
              with
              | Some cost -> [ cost ]
              | None -> [])
         | None -> [])
  in
  (match token_parts with
   | [] -> []
   | parts -> [ "Tokens: " ^ String.concat " \xc2\xb7 " parts ])
  @ (match estimate_parts with
     | [] -> []
     | parts ->
         [ "Est. usage: " ^ String.concat " \xc2\xb7 " parts ])

let usage_finish_plan ~pending_thread ~pending_id
    ~thread ~id =
  pending_thread = Some thread && pending_id = Some id

(* ---- details / activity ---- *)
let detail_attention_wording = function
  | `Needs_attention -> "Needs attention"
  | `Open_to_review -> "Open task to review."
  | `Waiting_approval -> "Waiting for approval."
  | `Waiting_response -> "Waiting for your response."
  | `Error -> "Task encountered an error."
  | `Latest -> "Latest activity"

(* preview capped PREVIEW_CHARS=512 chars; markdown
   preview strips to text; agent prefix "Agent: ". *)
(* take(PREVIEW_CHARS) counts chars, not bytes. *)
let preview_truncate s =
  let cps = Codex_fuzzy_match.codepoints s in
  if List.length cps <= preview_chars then s
  else
    let rec take n = function
      | [] -> 0
      | cp :: rest ->
          if n = 0 then 0
          else Codex_unicode_context.utf8_len cp + take (n - 1) rest
    in
    String.sub s 0 (take preview_chars cps)

let request_preview_plan ~has_request = has_request

(* ---- new session / worktree ---- *)
let new_session_wording =
  [ "Could not remove unclaimed worktree";
    "Could not start the session.";
    "Could not load the new session settings.";
    "Cannot continue into the new worktree because source configuration changed.";
    "New sessions are paused while active turns finish or are canceled. The default shutdown wait is up to one minute.";
    " If the server restarts, Codex will reconnect automatically.";
    "Codex's background server is shutting down";
    "The server did not apply the worktree directory.";
    "Could not open the new session.";
    "Managed worktrees require local worktree support.";
    "The source project is not trusted." ]

(* PendingWorktree drop removes unclaimed worktree;
   retained error keeps checkout + title + reason;
   new session gates: trusted source, local worktree
   support, config unchanged, server applied directory. *)
let new_worktree_gate ~trusted ~local_support
    ~config_unchanged ~server_applied_dir =
  trusted && local_support && config_unchanged && server_applied_dir

(* ---- preload ---- *)
(* preload cloud thread into preview cache; bind preview
   only for current key; timeout/unavailable wording. *)
let bind_cloud_preview_plan ~key_matches ~has_preview =
  key_matches && has_preview

let app_agents_overview_actions_discovery_pins_hold =
  supports_pinning ~is_root:true ~cloud:false ~source:"Custom:atlas"
    ~originator:None ~cloud_originators:[]
  && not (supports_pinning ~is_root:true ~cloud:true
            ~source:"Cli" ~originator:(Some "other")
            ~cloud_originators:[ "codex" ])
  && pin_target_of ~shared:Shared_unknown ~device_ids:[]
       ~has_device:true "a" = None
  && pin_target_of ~shared:(Shared_listed [ "a" ])
       ~device_ids:[ "a" ] ~has_device:true "a"
     = Some Pin_shared_and_device
  && update_ids [ "a" ] "b" ~pinned:true = [ "a"; "b" ]
  && update_ids [ "a"; "b" ] "a" ~pinned:false = [ "b" ]
  && dedupe_rows [ "a"; "b"; "a" ] = [ "a"; "b" ]
  && List.length (detail_thread_ids
       [ "1";"2";"3";"4";"5";"6";"7";"8";"9";"10";"11" ]) = 10
  && pinned_list_error_plan ~code:(-32601) ~message:"x"
       ~archived:false = Pinned_unsupported
  && matches_query ~title:"Fix Bug" ~name:"" ~cwd:"/tmp"
       ~query:"bug"
