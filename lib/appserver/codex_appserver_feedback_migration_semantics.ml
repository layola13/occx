(* Completeness deepening round 13 (overall round 12, appserver
   line): behavioral 1:1 transcription of the feedback /
   external-agent-migration Partial modules that earlier rounds
   only noted generically (backend/long-tail notes): app-server
   request_processors/feedback_processor (+ model_request_share),
   feedback_doctor_report, feedback_rollout_attachment,
   feedback_rollout_history, feedback_thread_index,
   external_agent_migration mod/processor/protocol and
   app-server-protocol protocol/v2/feedback (openai/codex
   52baeae).  Upload/save admission and tag trust rules, rollout
   metadata/image/history attachment bounds, doctor-report
   derivation, thread-index selection, model-request sharing
   gates and turn selection, migration detect/import/history
   orchestration and protocol mapping; live Sentry upload,
   rollout/SQLite stores, doctor subprocess and migration
   backends stay in COVERAGE.md.  Overlap registered only: ococ
   lib/json.ml and archive shapes overlap in JSON/framing; no
   ococ code linked or copied. *)

let transcribed_modules =
  [
    ("app-server/src/request_processors/feedback_processor.rs", 1118);
    ( "app-server/src/request_processors/feedback_processor/model_request_share.rs",
      263 );
    ( "app-server/src/request_processors/feedback_doctor_report.rs",
      259 );
    ( "app-server/src/request_processors/feedback_rollout_attachment.rs",
      197 );
    ( "app-server/src/request_processors/feedback_rollout_history.rs",
      184 );
    ( "app-server/src/request_processors/feedback_thread_index.rs",
      93 );
    ("app-server/src/external_agent_migration/mod.rs", 6);
    ("app-server/src/external_agent_migration/processor.rs", 795);
    ("app-server/src/external_agent_migration/protocol.rs", 366);
    ("app-server-protocol/src/protocol/v2/feedback.rs", 82);
  ]

(* ---------- shared helpers ---------- *)

let starts_with prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let ends_with suffix s =
  String.length s >= String.length suffix
  && String.sub s (String.length s - String.length suffix)
       (String.length suffix)
     = suffix

let contains_char c s =
  let rec go i = i < String.length s && (s.[i] = c || go (i + 1)) in
  go 0

let is_absolute_path path = starts_with "/" path

(* ---------- protocol/v2/feedback.rs ---------- *)

(* FeedbackParams wire: camelCase, reason/threadId/extraLogFiles/
   tags optional-nullable, includeLogs defaults false and is
   skipped when false.  Upload/save flatten the params;
   modelRequestShare is experimental
   (feedback/upload.modelRequestShare), best-effort, and needs
   includeLogs, a loaded thread and a UUID tags.turn_id.
   FeedbackSaveParams.savePath is an absolute, previously unused
   ZIP path owned by the caller even after a disconnected RPC.
   Both responses carry threadId and a nullable promptHash. *)
let feedback_params_fields =
  [
    "classification";
    "reason";
    "threadId";
    "includeLogs";
    "extraLogFiles";
    "tags";
  ]

let feedback_include_logs_serialized include_logs = include_logs
let feedback_upload_experimental_field = "feedback/upload.modelRequestShare"
let feedback_model_request_share_fields = [ "userId"; "chatgptAccountId" ]

(* ---------- feedback_processor.rs admission ---------- *)

let max_concurrent_uploads = 3
let overloaded_error_code = -32001

let feedback_uploads_overloaded_message =
  "Three feedback uploads are already in progress; try again \
   after one finishes"

(* feedback/upload checks feedback_enabled before the shared
   response path; feedback/save checks only that savePath is
   absolute (no feedback_enabled gate) and forces
   model_request_share to None.  Both then take one of 3 upload
   permits (overloaded = -32001) before validating threadId. *)
type feedback_admission =
  | Feedback_disabled
  | Feedback_save_path_relative
  | Feedback_overloaded
  | Feedback_invalid_thread_id of string
  | Feedback_admitted

let feedback_admission ~save ~feedback_enabled ~save_path_absolute
    ~permit_available ~thread_id_valid =
  if (not save) && not feedback_enabled then Feedback_disabled
  else if save && not save_path_absolute then
    Feedback_save_path_relative
  else if not permit_available then Feedback_overloaded
  else if not thread_id_valid then
    Feedback_invalid_thread_id "invalid thread id"
  else Feedback_admitted

let feedback_disabled_message =
  "sending feedback is disabled by configuration"

let feedback_save_path_message =
  "feedback savePath must be an absolute host path"

(* Tag trust: client cot_removed is always dropped, then
   re-inserted from the loaded thread's last sampling state;
   prompt_hash/prompt_version are reserved (see metadata below);
   doctor tags merge with or_insert (client tags win). *)
let cot_removed_tag ~client_value ~thread_value =
  ignore client_value;
  thread_value

let doctor_tag_merge ~client_tags ~doctor_tags =
  client_tags
  @ List.filter
      (fun (k, _) -> not (List.mem_assoc k client_tags))
      doctor_tags

(* Model-request share preparation gate: includeLogs, a share
   account, a conversation id and a UUID-parseable tags.turn_id
   (normalized in place).  root_session_id is tagged only when
   the share session differs from the conversation. *)
let share_prepare_gate ~include_logs ~has_account
    ~has_conversation ~turn_id_is_uuid =
  include_logs && has_account && has_conversation && turn_id_is_uuid

let root_session_tag ~session_id ~conversation_id =
  if session_id <> conversation_id then Some session_id else None

(* includeLogs collection: subtree listing failure falls back to
   the reported thread alone; attached threads extend it;
   guardian failures and the in-memory guardian board attach
   only with logs; the thread index bounds the final set. *)
let feedback_subtree_fallback ~listing_ok ~reported_id ~listed =
  if listing_ok then listed else [ reported_id ]

(* Attachment path assembly order with dedup by path: indexed
   threads' rollouts (reported, failed-review children, newest
   children) each followed by its guardian rollout, the index
   itself inserted first among extra attachments, windows
   sandbox log, tool caches, then explicit extraLogFiles
   (deduplicated against everything seen, even without logs);
   recognized explicit rollouts move into the rollout list via
   history discovery before the rest append. *)
let auto_review_rollout_filename thread_id =
  "auto-review-rollout-" ^ thread_id ^ ".jsonl"

let feedback_index_archive_filename ~save =
  if save then None else Some "rollouts.tar.gz"

let dedup_preserving_order paths =
  let rec go seen = function
    | [] -> []
    | p :: rest ->
        if List.mem p seen then go seen rest
        else p :: go (p :: seen) rest
  in
  go [] paths

(* Preparation strictness: save fails on a preparation error
   (internal error), upload proceeds; deferred whole-file
   rollouts are only possible for upload.  Daemon logs attach
   inside the blocking operation only with includeLogs; empty
   tags serialize as absent; the permit is held until upload
   and any share publication finish. *)
let feedback_prepare_strict ~save = save
let feedback_deferred_rollouts_allowed ~save = not save
let feedback_tags_present tags = tags <> []

let feedback_operation_name ~save = if save then "save" else "upload"

let feedback_failure_message ~save detail =
  "failed to " ^ feedback_operation_name ~save ^ " feedback: "
  ^ detail

(* resolve_rollout_path: a loaded thread wins; for save its
   feedback rollout path is strict (materialization errors are
   internal errors, explicit files stay strict separately);
   otherwise the state DB lookup is best-effort (errors warn and
   yield None). *)
type rollout_path_route =
  | Rollout_loaded_feedback_path
  | Rollout_loaded_path
  | Rollout_state_db
  | Rollout_none

let rollout_path_route ~save ~thread_loaded ~loaded_path_present
    ~state_db_present =
  if thread_loaded && save then Rollout_loaded_feedback_path
  else if thread_loaded && loaded_path_present then
    Rollout_loaded_path
  else if state_db_present then Rollout_state_db
  else Rollout_none

(* feedback_cwd: loaded thread cwd, else persisted thread cwd,
   else the configured fallback (also on lookup error/miss and
   with no conversation). *)
let feedback_cwd_route ~has_conversation ~thread_loaded
    ~state_db_present ~metadata_present =
  if not has_conversation then `Fallback
  else if thread_loaded then `Loaded_thread
  else if state_db_present && metadata_present then `Persisted_thread
  else `Fallback

(* ---------- rollout turn metadata ---------- *)

(* Scan: the first session-meta base instructions set the prompt
   hash (later metas only fill a still-missing hash); turn
   context matches the reported turn, or the latest wins when
   none is reported; unparseable lines skip; a FileTooLarge
   truncation keeps an explicit match but clears the
   latest-turn guess; other IO errors propagate. *)
type metadata_scan_state = {
  prompt_hash : string option;
  turn : (string * string option) option;
}

let metadata_scan_step ~reported_turn state event =
  match event with
  | `Session_meta hash ->
      if state.prompt_hash = None then
        { state with prompt_hash = hash }
      else state
  | `Turn_context (turn_id, model, effort) ->
      if reported_turn = None || reported_turn = turn_id then
        { state with turn = Some (model, effort) }
      else state
  | `Unparseable -> state
  | `File_too_large ->
      if reported_turn = None then { state with turn = None }
      else state

(* apply_feedback_turn_metadata: reserved tags are removed
   unconditionally; model/effort come from the rollout (effort
   formatted as the Rust Option Debug: Some(High) / None);
   prompt_hash is inserted only when the rollout has one. *)
let effort_tag = function
  | Some effort -> "Some(" ^ effort ^ ")"
  | None -> "None"

let apply_feedback_turn_metadata ~tags ~metadata =
  let tags =
    List.filter
      (fun (k, _) -> k <> "prompt_hash" && k <> "prompt_version")
      tags
  in
  match metadata with
  | None -> tags
  | Some (model_and_effort, prompt_hash) ->
      let tags =
        match model_and_effort with
        | Some (model, effort) ->
            tags @ [ ("model", model); ("effort", effort_tag effort) ]
        | None -> tags
      in
      (match prompt_hash with
       | Some hash -> tags @ [ ("prompt_hash", hash) ]
       | None -> tags)

(* normalized_prompt_hash hashes the whitespace-normalized prompt
   (split on whitespace, join with single spaces) with SHA-256
   hex; later developer messages are not included. *)
let normalized_prompt prompt =
  let words = ref [] and cur = Buffer.create 16 in
  let flush () =
    if Buffer.length cur > 0 then (
      words := Buffer.contents cur :: !words;
      Buffer.clear cur)
  in
  String.iter
    (fun c ->
      if c = ' ' || c = '\t' || c = '\n' || c = '\r' then flush ()
      else Buffer.add_char cur c)
    prompt;
  flush ();
  String.concat " " (List.rev !words)

let prompt_hash_sample =
  ( "actual developer prompt",
    "9ae77301cc2a30e729c28661b7a0f9490c80a72e7d23277e7e74f0ac81779541"
  )

(* ---------- tool caches / windows log ---------- *)

let tools_cache_attachment_filename = "codex-apps-tools-cache.json"
let directory_cache_attachment_filename =
  "codex-app-directory-cache.json"

let windows_sandbox_log_attachment_filename = "windows-sandbox.log"

(* Tools cache attaches whenever the file exists; the directory
   cache additionally requires auth using the Codex backend
   (account id may be absent).  Order: tools, then directory. *)
let tool_cache_attachments ~tools_cache_is_file ~auth_present
    ~auth_uses_backend ~directory_cache_is_file =
  let acc = [] in
  let acc =
    if tools_cache_is_file then
      acc @ [ tools_cache_attachment_filename ]
    else acc
  in
  if auth_present && auth_uses_backend && directory_cache_is_file
  then acc @ [ directory_cache_attachment_filename ]
  else acc

let windows_sandbox_log_attachment ~is_windows ~log_is_file =
  if is_windows && log_is_file then
    Some windows_sandbox_log_attachment_filename
  else None

(* ---------- log collection ---------- *)

(* collect_feedback_logs: flush first; SQLite logs only with a
   state DB and a non-empty thread set (empty result = absent);
   legacy logs read when log_dir is unset or current logs are
   absent; a log-DB write failure discards SQLite logs (legacy
   kept); the snapshot refreshes last. *)
let legacy_logs_read ~log_dir_configured ~sqlite_logs_present =
  (not log_dir_configured) || not sqlite_logs_present

let sqlite_logs_kept ~write_failure ~logs_present =
  logs_present && not write_failure

let feedback_logs_filename = "codex-logs-legacy.log"

(* ---------- feedback_doctor_report.rs ---------- *)

let doctor_report_timeout_secs = 35
let doctor_report_attachment_filename = "codex-doctor-report.json"
let max_doctor_tag_value_len = 256

(* Command: <exe> --cd <workspace> doctor --json --feedback with
   process cwd and CODEX_HOME both the codex home (a missing
   workspace never becomes the process cwd), stdin null,
   kill-on-drop.  Executable: configured self exe, else current
   exe, else no report. *)
let doctor_command_args ~workspace =
  [ "--cd"; workspace; "doctor"; "--json"; "--feedback" ]

let doctor_executable ~configured ~current_exe =
  match configured with Some _ -> configured | None -> current_exe

(* Best effort: spawn failure, timeout, no '{' in stdout or
   invalid JSON all skip the attachment; JSON is taken from the
   first '{' and trimmed; pretty-printing falls back to the raw
   slice. *)
type doctor_outcome =
  | Doctor_skipped
  | Doctor_attached

let doctor_outcome ~spawn_ok ~timed_out ~has_json_start ~json_valid
    =
  if spawn_ok && not timed_out && has_json_start && json_valid then
    Doctor_attached
  else Doctor_skipped

let truncate_doctor_tag value =
  let chars = ref [] in
  String.iter (fun c -> chars := c :: !chars) value;
  let chars = List.rev !chars in
  if List.length chars <= max_doctor_tag_value_len then value
  else
    let rec take n = function
      | [] -> []
      | _ :: _ when n = 0 -> []
      | c :: rest -> c :: take (n - 1) rest
    in
    let prefix =
      take (max_doctor_tag_value_len - 3) chars
      |> List.map (String.make 1) |> String.concat ""
    in
    prefix ^ "..."

(* Tags: overall status, ok/warning/fail counts (always present),
   comma-joined failed/warning check ids (only when non-empty,
   missing id = "unknown"); checks may be an array or a keyed
   object; unknown statuses count nowhere. *)
let doctor_report_tags ~overall_status ~checks =
  let count status =
    List.length (List.filter (fun (_, s) -> s = status) checks)
  in
  let ids status =
    List.filter_map
      (fun (id, s) ->
        if s = status then
          Some (match id with Some id -> id | None -> "unknown")
        else None)
      checks
  in
  let tags = [] in
  let tags =
    match overall_status with
    | Some status ->
        tags
        @ [ ("doctor_overall_status", truncate_doctor_tag status) ]
    | None -> tags
  in
  let tags =
    tags
    @ [
        ("doctor_ok_count", string_of_int (count "ok"));
        ("doctor_warning_count", string_of_int (count "warning"));
        ("doctor_fail_count", string_of_int (count "fail"));
      ]
  in
  let tags =
    match ids "fail" with
    | [] -> tags
    | failed ->
        tags
        @ [
            ( "doctor_failed_checks",
              truncate_doctor_tag (String.concat "," failed) );
          ]
  in
  match ids "warning" with
  | [] -> tags
  | warning ->
      tags
      @ [
          ( "doctor_warning_checks",
            truncate_doctor_tag (String.concat "," warning) );
        ]

(* ---------- feedback_rollout_history.rs ---------- *)

let max_history_rollouts = 64
let history_lookup_timeout_secs = 5
let max_attachment_bytes = 64 * 1024 * 1024
let max_attachments_bytes = 126 * 1024 * 1024
let max_decoded_upload_bytes = 200 * 1024 * 1024
let rollout_content_type = "application/jsonl"

(* Discovery walk (BFS over rollouts then explicit files, then
   discovered parents): non-explicit files skip when ancestors
   are excluded; only .jsonl/.jsonl.zst names qualify; a
   canonical explicit rollout is recognized before its header
   is read, a non-canonical one only after; history bases count
   only with ancestors included, from the same home, with end
   offset <= 64MiB; a repeated thread keeps the max end; at most
   64 prefixes; an external parent sets the omission flag.  On
   timeout, recognition so far still moves explicit files into
   the rollout list. *)
let history_file_qualifies ~include_ancestors ~is_explicit ~filename
    =
  (include_ancestors || is_explicit)
  && (ends_with ".jsonl" filename
     || ends_with ".jsonl.zst" filename)

let explicit_recognized ~canonical ~header_read_ok =
  canonical || header_read_ok

type history_base_decision =
  | History_no_base
  | History_external_parent
  | History_end_too_large
  | History_extend_existing
  | History_cap_reached
  | History_parent_missing
  | History_parent_external
  | History_add_prefix

let history_base_decision ~include_ancestors ~has_base
    ~source_home_is_home ~end_offset ~already_known ~prefix_count
    ~parent_found ~parent_home_is_home =
  if (not include_ancestors) || not has_base then History_no_base
  else if not source_home_is_home then History_external_parent
  else if end_offset > max_attachment_bytes then
    History_end_too_large
  else if already_known then History_extend_existing
  else if prefix_count >= max_history_rollouts then
    History_cap_reached
  else if not parent_found then History_parent_missing
  else if not parent_home_is_home then History_parent_external
  else History_add_prefix

(* Prefix reads: budget is min(126MiB, remaining); an oversized
   ancestor skips without blocking smaller later ones; only an
   exact-length read attaches; failures are best-effort. *)
let history_prefix_budget ~remaining =
  min max_attachments_bytes remaining

let history_prefix_attaches ~end_offset ~remaining ~read_len =
  end_offset <= remaining && read_len = Some end_offset

(* ---------- feedback_rollout_attachment.rs ---------- *)

let max_feedback_image_bytes = 32 * 1024 * 1024
let rollout_images_filename = "images_1.sqlite"
let rollout_image_omissions_filename = "omitted-rollout-images.txt"
let guardian_board_attachment_filename = "guardian-message-board.json"

(* Selected rollout snapshot: fits the remaining budget, or is
   deferred whole for upload only while remaining budget is
   below the decoded-upload cap; otherwise it is a reported
   failure (other attachments still prepare, the failure is
   returned at the end). *)
type snapshot_decision =
  | Snapshot_taken
  | Snapshot_deferred
  | Snapshot_failed

let snapshot_decision ~snapshot_present ~upload_paths_present
    ~remaining =
  if snapshot_present then Snapshot_taken
  else if upload_paths_present && remaining < max_decoded_upload_bytes
  then Snapshot_deferred
  else Snapshot_failed

(* A history prefix is redundant only when a complete snapshot
   with the same rollout id, rollout content type and at least
   the prefix length is already selected. *)
let history_prefix_redundant ~prefix_id ~snapshot_id ~snapshot_len
    ~prefix_end ~snapshot_is_rollout =
  prefix_id <> None && snapshot_id = prefix_id
  && snapshot_len >= prefix_end && snapshot_is_rollout

(* Image collection: blob budget min(32MiB, remaining after
   prefixes); digests deduplicated/sorted per rollout; omission
   notes cap at 64 entries plus one "additional" line; external
   parent and deferred-rollout notes come first. *)
let image_blob_budget ~remaining =
  min max_feedback_image_bytes remaining

let omission_note_admitted ~current_count = current_count < 64
let omission_overflow_note_at = 64

let feedback_omission_notes ~omitted_external_parent ~deferred =
  let notes = [] in
  let notes =
    if omitted_external_parent then
      notes
      @ [
          "Parent history outside the configured Codex home was \
           not included.";
        ]
    else notes
  in
  if deferred then
    notes
    @ [
        "Images were not collected for selected rollouts that \
         could not be snapshotted.";
      ]
  else notes

(* Image database attachment appears only when images were
   collected; a database-creation failure omits all images with
   a note.  Owner identity comes from the exact attached bytes;
   the database from the source home. *)
let images_attachment ~collected ~db_created =
  if collected && db_created then
    Some (rollout_images_filename, "application/vnd.sqlite3")
  else None

(* ---------- feedback_thread_index.rs ---------- *)

let max_feedback_tree_threads = 8
let max_listed_omissions = 64

(* Selection: reported thread first, then retained-failure
   descendants in failure order, then remaining descendants
   newest-first (descending id string), deduplicated, capped at
   8 total; omissions list at most 64 with an unlisted count. *)
let feedback_thread_selection ~reported ~subtree ~failure_ids =
  let subtree =
    List.sort (fun a b -> String.compare b a) subtree
    |> dedup_preserving_order
    |> List.filter (fun id -> id <> reported)
  in
  let rec take acc = function
    | [] -> List.rev acc
    | _ when List.length acc >= max_feedback_tree_threads - 1 ->
        List.rev acc
    | id :: rest ->
        if List.mem id subtree && not (List.mem id acc) then
          take (id :: acc) rest
        else take acc rest
  in
  let chosen = take [] (failure_ids @ subtree) in
  let omitted =
    List.filter (fun id -> not (List.mem id chosen)) subtree
  in
  let listed_omitted =
    let rec first n = function
      | [] -> []
      | _ :: _ when n = 0 -> []
      | x :: rest -> x :: first (n - 1) rest
    in
    first max_listed_omissions omitted
  in
  ( reported :: chosen,
    listed_omitted,
    List.length omitted - List.length listed_omitted )

let feedback_thread_index_filename = "feedback-thread-index.json"

let feedback_thread_index_notes =
  "Selection only, not an upload receipt. Null filenames mean no \
   path was available. Omitted threads exceeded the rollout \
   thread limit; their retained reviews are still in \
   auto-review-failures.jsonl. Review evidence is persisted and \
   bounded; missing evidence does not imply no denial. The \
   discarded-record count covers only the process-wide in-memory \
   fallback and resets on restart."

(* ---------- model_request_share.rs ---------- *)

let max_shared_turns = 10_000
let share_publish_deadline_secs = 5
let share_history_page_timeout_secs = 2

(* Prepare gates: ChatGPT auth matching the reported user and
   account, no workload identity, an auth owner, a loaded
   thread, direct-share config and a selectable turn set. *)
let share_prepare_allowed ~workload_identity ~auth_is_chatgpt
    ~user_matches ~account_matches ~has_owner ~thread_loaded
    ~allows_direct ~turns_selected =
  (not workload_identity) && auth_is_chatgpt && user_matches
  && account_matches && has_owner && thread_loaded && allows_direct
  && turns_selected

(* allows_direct_share conjuncts. *)
let allows_direct_share ~feedback_enabled ~runtime_agent_instances
    ~first_party_auth_path ~supports_backend_routes
    ~gateway_oauth_present ~openai_api_url ~base_url_has_query_or_fragment
    =
  feedback_enabled && not runtime_agent_instances
  && first_party_auth_path && supports_backend_routes
  && not gateway_oauth_present && openai_api_url
  && not base_url_has_query_or_fragment

(* Checked config must retain provider id, provider definition
   and base URL; publish re-checks discovery URL stability,
   required base-URL origin and current auth ownership, all
   inside a 5s deadline with a try-acquired setup permit. *)
let share_publish_allowed ~permit_available ~checked_config_ok
    ~discovery_stable ~origin_matches ~owner_current_and_matches =
  permit_available && checked_config_ok && discovery_stable
  && origin_matches && owner_current_and_matches

(* Turn selection: history is newest-first; the newest turns up
   to and including the selected turn's last occurrence are
   dropped, leaving its predecessors to share, a running
   selected turn shares all history, a just-finished one needs a
   fresh-history position; non-UUID ids drop, at most 9,999
   predecessors, reversed to oldest-first with the selected
   turn last. *)
let share_turn_ids ~history_newest_first ~selected ~is_uuid
    ~selected_is_current =
  let rec rposition idx = function
    | [] -> None
    | id :: rest ->
        let later = rposition (idx + 1) rest in
        (match later with
         | Some _ -> later
         | None -> if id = selected then Some idx else None)
  in
  match rposition 0 history_newest_first with
  | None when not selected_is_current -> None
  | found ->
      let skip =
        match found with Some idx -> idx + 1 | None -> 0
      in
      let rec drop n = function
        | [] -> []
        | _ :: rest when n > 0 -> drop (n - 1) rest
        | ids -> ids
      in
      let ids =
        drop skip history_newest_first |> List.filter is_uuid
      in
      let rec first n = function
        | [] -> []
        | _ :: _ when n = 0 -> []
        | x :: rest -> x :: first (n - 1) rest
      in
      Some (List.rev (first (max_shared_turns - 1) ids) @ [ selected ])

(* History id sources: legacy/forked threads read the rollout
   (unreadable = empty; forked keeps only the suffix from its
   own settings-applied marker; only the suffix after the last
   rollback; root-turn filter; turn-started and review-mode
   entries); paginated threads page the store descending with
   archived included, forked intersected with local ids. *)
let share_history_source ~forked ~legacy =
  if forked || legacy then `Rollout else `Store_page

let share_root_turn ~turn_id ~root_turn_id =
  match root_turn_id with None -> true | Some root -> root = turn_id

(* ---------- external_agent_migration protocol ---------- *)

type migration_item_type =
  | Mig_config
  | Mig_skills
  | Mig_agents_md
  | Mig_plugins
  | Mig_mcp_server_config
  | Mig_subagents
  | Mig_hooks
  | Mig_commands
  | Mig_memory
  | Mig_sessions

let migration_item_type_wire = function
  | Mig_config -> "CONFIG"
  | Mig_skills -> "SKILLS"
  | Mig_agents_md -> "AGENTS_MD"
  | Mig_plugins -> "PLUGINS"
  | Mig_mcp_server_config -> "MCP_SERVER_CONFIG"
  | Mig_subagents -> "SUBAGENTS"
  | Mig_hooks -> "HOOKS"
  | Mig_commands -> "COMMANDS"
  | Mig_memory -> "MEMORY"
  | Mig_sessions -> "SESSIONS"

let migration_item_type_of_wire = function
  | "CONFIG" -> Some Mig_config
  | "SKILLS" -> Some Mig_skills
  | "AGENTS_MD" -> Some Mig_agents_md
  | "PLUGINS" -> Some Mig_plugins
  | "MCP_SERVER_CONFIG" -> Some Mig_mcp_server_config
  | "SUBAGENTS" -> Some Mig_subagents
  | "HOOKS" -> Some Mig_hooks
  | "COMMANDS" -> Some Mig_commands
  | "MEMORY" -> Some Mig_memory
  | "SESSIONS" -> Some Mig_sessions
  | _ -> None

(* Completed-notification ordering differs from wire order:
   sessions (8) before memory (9). *)
let migration_completed_order = function
  | Mig_config -> 0
  | Mig_skills -> 1
  | Mig_agents_md -> 2
  | Mig_plugins -> 3
  | Mig_mcp_server_config -> 4
  | Mig_subagents -> 5
  | Mig_hooks -> 6
  | Mig_commands -> 7
  | Mig_sessions -> 8
  | Mig_memory -> 9

let migration_analytics_item_type = migration_item_type_wire

(* Details mapping is field-for-field both ways: plugins
   (marketplaceName/pluginNames), skills, sessions
   (path/cwd/title), mcpServers, hooks, subagents, commands
   (named) and memory.  Connector sources map identity:
   remoteMcpServersConfig / sessionToolUse. *)
let migration_details_fields =
  [
    "plugins";
    "skills";
    "sessions";
    "mcpServers";
    "hooks";
    "subagents";
    "commands";
    "memory";
  ]

let connector_source_wire = function
  | `Remote_mcp_servers_config -> "remoteMcpServersConfig"
  | `Session_tool_use -> "sessionToolUse"

(* completed_notification merges results by item type (first
   occurrence fixes position before the final sort), extending
   successes and failures in arrival order. *)
let completed_type_order item_types =
  let rec dedup seen = function
    | [] -> List.rev seen
    | t :: rest ->
        if List.mem t seen then dedup seen rest
        else dedup (t :: seen) rest
  in
  dedup [] item_types
  |> List.sort (fun a b ->
         compare (migration_completed_order a)
           (migration_completed_order b))

(* History records decode the stored item-type string; an
   unknown value is an internal error naming it. *)
let import_history_item_type stored =
  match migration_item_type_of_wire stored with
  | Some t -> Ok t
  | None ->
      Error ("failed to decode import item type " ^ stored)

(* ---------- external_agent_migration processor ---------- *)

let default_session_import_max_age_secs = 30 * 24 * 60 * 60
let default_session_import_max_count = 50

(* Detect: memory settings reload (failure = disabled, V1),
   session limits from params (days to seconds) or defaults
   (30 days / 50), options pass through, detected session
   connectors are recorded (failure is an internal error)
   before the response. *)
let detect_session_limits ~max_age_days ~max_sessions =
  ( (match max_age_days with
     | Some days -> days * 24 * 60 * 60
     | None -> default_session_import_max_age_secs),
    match max_sessions with
    | Some n -> n
    | None -> default_session_import_max_count )

let memory_import_settings ~config_load_ok ~feature_enabled
    ~version =
  if config_load_ok then (feature_enabled, version)
  else (false, "V1")

(* Import guards, in order: memory items while memory import is
   disabled, then memory items with no selected memory. *)
type import_guard =
  | Import_memory_disabled
  | Import_memory_empty_selection
  | Import_admitted

let import_guard ~has_memory_item ~include_memory
    ~memory_selection_empty =
  if has_memory_item && not include_memory then
    Import_memory_disabled
  else if has_memory_item && memory_selection_empty then
    Import_memory_empty_selection
  else Import_admitted

let import_guard_message = function
  | Import_memory_disabled ->
      Some "external agent memory import is disabled"
  | Import_memory_empty_selection ->
      Some "memory import requires at least one selected memory"
  | Import_admitted -> None

(* Runtime refresh types (config/skills/mcp/hooks/commands/
   plugins); agents-md, subagents, memory and sessions do not
   refresh.  Refresh runs after the sync import, before the
   import response is sent. *)
let migration_needs_runtime_refresh item_types =
  List.exists
    (fun t ->
      List.mem t
        [
          Mig_config;
          Mig_skills;
          Mig_mcp_server_config;
          Mig_hooks;
          Mig_commands;
          Mig_plugins;
        ])
    item_types

(* Import orchestration: response (importId) is sent before any
   progress/completion; empty items end there; session
   validation progress precedes sync results; background
   session/plugin imports join, then plugin/skill caches clear
   only when plugin items were requested, then completion.
   Completion records history (failure warns only), tracks
   analytics per type plus per failure, then notifies. *)
type import_flow =
  | Import_empty_done
  | Import_sync_completion
  | Import_background_completion

let import_flow ~has_items ~pending_sessions ~pending_plugins =
  if not has_items then Import_empty_done
  else if pending_sessions || pending_plugins then
    Import_background_completion
  else Import_sync_completion

let import_completion_steps =
  [
    "log-failures";
    "track-analytics";
    "record-history-warn-only";
    "send-completed-notification";
  ]

let import_failure_error_type ~error_type ~failure_stage =
  match error_type with Some t -> t | None -> failure_stage

(* Session validation: only Sessions items' details; canonical
   source path deduplicates (first original kept); undetected
   and unresolvable sessions record session_missing /
   session_source_path errors; no sessions = no result.  The
   sync import excludes Sessions items entirely. *)
type session_validation =
  | Session_undetected
  | Session_unresolvable
  | Session_duplicate
  | Session_selected

let session_validation ~resolved ~already_selected =
  match resolved with
  | `Missing -> Session_undetected
  | `Error -> Session_unresolvable
  | `Canonical _ ->
      if already_selected then Session_duplicate
      else Session_selected

let session_validation_error = function
  | Session_undetected ->
      Some ("session_missing", "session_not_detected")
  | Session_unresolvable ->
      Some
        ( "session_source_path",
          "failed_to_resolve_session_source_path" )
  | Session_duplicate | Session_selected -> None

let sync_import_includes item_type = item_type <> Mig_sessions

(* Histories: no state DB is an internal error for both read
   and record; read connectors always report the
   remoteMcpServersConfig source; record keeps failures as
   supplied and rebuilds successes field-for-field. *)
let import_histories_state_db_error = "state database is unavailable"
let imported_connector_source = `Remote_mcp_servers_config

(* Detected session connectors: only existing files; candidates
   merge by lowercased name (first candidate's identity kept,
   session counts saturating-add), emitted in lowercased-name
   order; per-source-path names keep detection order. *)
let connector_merge_key name = String.lowercase_ascii name

let connector_session_count_add a b =
  if a > max_int - b then max_int else a + b

(* Plugin outcome: each succeeded id records success with
   source = target = plugin id and no title; raw errors append
   after successes.  A plugin import error records
   failure_stage plugin_import with no sub-error/source. *)
let plugin_success_record plugin_id =
  (Some plugin_id, Some plugin_id, None)

let plugin_import_error_stage = "plugin_import"
