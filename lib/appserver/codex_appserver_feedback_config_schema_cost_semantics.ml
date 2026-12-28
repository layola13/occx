(* Completeness deepening round 57 (appserver line, dispatch
   round 56): executable decision core for the feedback, strict
   config, schema fixture, frozen cloud skills, Bedrock service
   tier, goal empty-response, session-end and turn-cost census
   entries: feedback.rs (model-request share gate, upload
   concurrency and release, persisted evidence recovery, local
   save never overwrites, selected rollout preservation, rollout
   materialization, explicit rollout images), strict_config.rs
   (ignored-field warnings without values, strict unknown field,
   relative managed otel helper, managed auth fail-closed),
   schema_fixtures_tests.rs (typescript/json fixture trees,
   stable/experimental precomputed exports, bundled dynamic-tool
   branch, env-gated fixture writer), frozen_cloud_skills.rs
   (native catalog/read in both layouts, snapshot startup
   failure), bedrock_service_tier_tests.rs (ultrafast advertised
   without changing the default, custom tiers preserved),
   thread_goal_empty_responses.rs (three no-activity
   continuations block in every recovery shape), session_end.rs
   (hook before archive/delete move, shutdown for all loaded
   threads) and turn_cost_worker_tests.rs +
   turn_cost_worker_runtime_auth_tests.rs (late login wait,
   custom-provider auth retry, transient probe, sanitized
   failure logs, priced cost from captured telemetry,
   organization registration) (openai/codex 52baeae).  Pure
   decisions, gates, counts and wire shapes are transcribed;
   live uploads, model turns, hooks, SQLite stores, schema
   generation and cost backends stay behind these decisions.
   Overlap registered only: ococ has no app-server feedback
   share/save, strict-config startup, schema-fixture,
   frozen-cloud-skills, goal-breaker, session-end or turn-cost
   worker surface; no ococ code linked.  Production deviation
   fixed this round: feedback/upload never consulted
   feedback.enabled, so a config with [feedback] enabled=false
   still attempted the upload instead of rejecting with
   "sending feedback is disabled by configuration" before the
   concurrency permit (feedback/save stays allowed). *)

let transcribed_modules =
  [
    ("app-server/tests/suite/v2/feedback.rs", 1021);
    ("app-server/tests/suite/strict_config.rs", 172);
    ("app-server-protocol/src/schema_fixtures_tests.rs", 254);
    ("app-server/tests/suite/v2/frozen_cloud_skills.rs", 183);
    ("app-server/tests/suite/v2/bedrock_service_tier_tests.rs", 150);
    ("app-server/tests/suite/v2/thread_goal_empty_responses.rs", 189);
    ("app-server/tests/suite/v2/session_end.rs", 213);
    ("app-server/src/turn_cost_worker_tests.rs", 519);
    ("app-server/src/turn_cost_worker_runtime_auth_tests.rs", 124);
  ]

(* ---------- frozen_cloud_skills.rs ---------- *)

(* The process owns a frozen snapshot: a missing or invalid
   snapshot file fails startup (initialize errors), while a
   valid snapshot keeps serving after its source file is
   deleted.  Cloud parents have no local executor; local threads
   intentionally hide cloud skills. *)
type snapshot_state = Snapshot_missing | Snapshot_invalid | Snapshot_loaded

let frozen_startup_ok = function
  | Snapshot_loaded -> true
  | Snapshot_missing | Snapshot_invalid -> false

let frozen_snapshot_survives_source_deletion = true

let cloud_skills_visible ~enabled ~environments_empty =
  enabled && environments_empty

type catalog_layout = Legacy_layout | Descriptions_layout

(* Legacy layout names the alias root and the cloud package;
   the grouped descriptions layout shows one bounded plugin
   line and hides the individual skill name. *)
let frozen_catalog_line layout =
  match layout with
  | Legacy_layout ->
      [ "- `c0` = `skill://demo`"; "(cloud package: c0/work)" ]
  | Descriptions_layout -> [ "- demo (plugin, 1 skill) - Review a draft." ]

let frozen_catalog_hides_skill_name = function
  | Descriptions_layout -> true
  | Legacy_layout -> false

let frozen_list_arguments = function
  | Legacy_layout -> {|{"authority":{"kind":"cloud"}}|}
  | Descriptions_layout -> {|{"plugin":"demo"}|}

let frozen_read_package = function
  | Legacy_layout -> "c0/work"
  | Descriptions_layout -> "skill://demo/work"

(* Native list/read handler output, no MCP server involved. *)
let frozen_listed_skill = ("demo:work", "skill://demo/work")

let frozen_read_result =
  ("skill://demo/work/SKILL.md", "# Work\nExact frozen contents.\n", None)

(* ---------- bedrock_service_tier_tests.rs ---------- *)

type service_tier = { tier_id : string; tier_name : string; tier_description : string }

let ultrafast_tier =
  {
    tier_id = "ultrafast";
    tier_name = "Ultrafast";
    tier_description =
      "The fastest available responses for latency-sensitive work.";
  }

(* Only these catalog models advertise a service tier on each
   Bedrock provider; every other model keeps empty tiers and
   the default service tier stays unset. *)
let bedrock_tier_models provider =
  match provider with
  | "amazon-bedrock" ->
      [ "openai.gpt-6.2-astra"; "openai.gpt-6.1-sol"; "openai.gpt-6-astra" ]
  | "amazon-bedrock-runtime" ->
      [
        "global.openai.gpt-6.2-astra";
        "global.openai.gpt-6.1-sol";
        "global.openai.gpt-6-astra";
        "us.openai.gpt-6.2-astra";
        "us.openai.gpt-6.1-sol";
        "us.openai.gpt-6-astra";
      ]
  | _ -> []

type catalog_model = {
  model_id : string;
  additional_speed_tiers : string list;
  service_tiers : service_tier list;
  default_service_tier : string option;
}

(* A supplied model_catalog_json is preserved verbatim (custom
   tier name/description, additional speed tiers and an explicit
   default); only the bundled Bedrock catalog gains the
   ultrafast advertisement, and only on the listed models. *)
let bedrock_model_list ~provider ~custom_catalog models =
  if custom_catalog then models
  else
    let advertised = bedrock_tier_models provider in
    List.map
      (fun model ->
        if List.mem model.model_id advertised then
          { model with service_tiers = [ ultrafast_tier ] }
        else model)
      models

(* ---------- strict_config.rs ---------- *)

(* Ignored fields warn by name only; the configured value never
   reaches the warning summary.  The startup warning is not
   repeated on thread/start, and a trusted project's ignored
   field warns separately. *)
let ignored_field_warning field = Printf.sprintf "`%s` is ignored." field

let ignored_fields_summary fields =
  String.concat " " (List.map ignored_field_warning fields)

let startup_warning_repeated_on_thread_start = false

let strict_unknown_field_error field =
  Printf.sprintf "unknown configuration field `%s`" field

let strict_config_startup_ok ~strict_config ~unknown_fields =
  (not strict_config) || unknown_fields = []

(* A managed otel headers helper must be an absolute executable
   path: a bare name and a relative path both fail startup. *)
let otel_helper_error = "otel.headers_helper must be an absolute executable path"

let otel_helper_ok command =
  String.length command > 0 && command.[0] = '/'

(* Managed auth requirements fail closed: when no login method
   remains usable the standalone app-server refuses to start
   instead of falling back to defaults. *)
let managed_auth_error =
  "authentication requirements do not permit any usable login method"

let managed_auth_falls_back_to_defaults = false

let managed_auth_usable ~allowed_methods ~allowed_workspaces ~forced_method
    ~forced_workspaces =
  let methods =
    match allowed_methods with
    | Some allowed -> allowed
    | None -> [ "api"; "chatgpt" ]
  in
  let methods =
    match forced_method with
    | Some forced -> List.filter (fun m -> m = forced) methods
    | None -> methods
  in
  List.exists
    (fun method_ ->
      if method_ <> "chatgpt" then true
      else
        match (allowed_workspaces, forced_workspaces) with
        | Some [], _ -> false
        | Some allowed, Some forced ->
            List.exists (fun w -> List.mem w allowed) forced
        | _ -> true)
    methods

(* ---------- schema_fixtures_tests.rs ---------- *)

(* Fixture trees compare path sets first, then bytes per path;
   both failures point at the regeneration command. *)
type schema_tree_verdict =
  | Trees_match
  | Path_sets_differ of string
  | File_differs of string

let schema_tree_verdict ~label fixture generated =
  let fixture_paths = List.map fst fixture in
  let generated_paths = List.map fst generated in
  if fixture_paths <> generated_paths then
    Path_sets_differ
      (Printf.sprintf
         "Vendored %s app-server schema fixture file set doesn't match \
          freshly generated output. Run `just write-app-server-schema` to \
          overwrite with your changes."
         label)
  else
    match
      List.find_opt
        (fun (path, bytes) ->
          match List.assoc_opt path generated with
          | Some generated_bytes -> generated_bytes <> bytes
          | None -> true)
        fixture
    with
    | Some (path, _) ->
        File_differs
          (Printf.sprintf
             "Vendored %s app-server schema fixture %s differs from \
              generated output. Run `just write-app-server-schema` to \
              overwrite with your changes."
             label path)
    | None -> Trees_match

(* TypeScript fixture reads normalize CRLF/CR and strip the
   generated banner; export reads normalize CRLF only. *)
let generated_ts_header = "// GENERATED CODE! DO NOT MODIFY BY HAND!\n\n"

let normalize_newlines text =
  let buffer = Buffer.create (String.length text) in
  let rec go i =
    if i < String.length text then begin
      (match text.[i] with
      | '\r' ->
          Buffer.add_char buffer '\n';
          if i + 1 < String.length text && text.[i + 1] = '\n' then go (i + 2)
          else go (i + 1)
      | c ->
          Buffer.add_char buffer c;
          go (i + 1))
    end
  in
  go 0;
  Buffer.contents buffer

let normalize_ts_fixture text =
  let text = normalize_newlines text in
  let header = generated_ts_header in
  if
    String.length text >= String.length header
    && String.sub text 0 (String.length header) = header
  then String.sub text (String.length header) (String.length text - String.length header)
  else text

(* JSON canonicalization sorts object keys and sorts an array
   only when every element has a stable sort key (scalar, $ref
   or title); otherwise the original order is preserved. *)
type schema_json =
  | S_null
  | S_bool of bool
  | S_number of string
  | S_string of string
  | S_array of schema_json list
  | S_object of (string * schema_json) list

let schema_array_item_sort_key = function
  | S_null -> Some "null"
  | S_bool b -> Some (Printf.sprintf "b:%b" b)
  | S_number n -> Some ("n:" ^ n)
  | S_string s -> Some ("s:" ^ s)
  | S_object fields -> (
      match List.assoc_opt "$ref" fields with
      | Some (S_string reference) -> Some ("ref:" ^ reference)
      | _ -> (
          match List.assoc_opt "title" fields with
          | Some (S_string title) -> Some ("title:" ^ title)
          | _ -> None))
  | S_array _ -> None

let rec canonicalize_schema_json = function
  | S_array items ->
      let items = List.map canonicalize_schema_json items in
      let keys = List.map schema_array_item_sort_key items in
      if List.exists (fun key -> key = None) keys then S_array items
      else
        S_array
          (List.map snd
             (List.sort
                (fun (a, _) (b, _) -> String.compare a b)
                (List.map2
                   (fun key item -> (Option.get key, item))
                   keys items)))
  | S_object fields ->
      S_object
        (List.sort
           (fun (a, _) (b, _) -> String.compare a b)
           (List.map
              (fun (key, value) -> (key, canonicalize_schema_json value))
              fields))
  | scalar -> scalar

(* Stable ConfigRequirements.ts may import PathUri only when
   PathUri.ts was generated alongside it. *)
let path_uri_import_ok ~config_requirements ~generated_paths =
  let contains needle =
    let rec go i =
      i + String.length needle <= String.length config_requirements
      && (String.sub config_requirements i (String.length needle) = needle
         || go (i + 1))
    in
    go 0
  in
  (not (contains "../PathUri")) || List.mem "PathUri.ts" generated_paths

(* Stable precomputed exports carry typescript, json and the
   internal json schema; experimental exports carry no internal
   schema.  Both are written zstd-compressed (level 19) under
   precomputed/app-server-exports-<name>.json.zst; the stable
   writer empties schema/typescript and schema/json first,
   the experimental writer generates into a temp dir only. *)
let precomputed_internal_empty ~experimental_api = experimental_api

let precomputed_export_path ~experimental_api =
  Printf.sprintf "precomputed/app-server-exports-%s.json.zst"
    (if experimental_api then "experimental" else "stable")

let precomputed_zstd_level = 19

let schema_writer_empties_fixture_dirs ~experimental_api = not experimental_api

(* The bundled DynamicToolCallResponse content-items branch
   resolves through its local $ref when present and requires
   exactly contentItems and success, in both export flavours. *)
let dynamic_tool_required ~experimental_api:_ = [ "contentItems"; "success" ]

let resolve_schema_ref reference =
  if String.length reference > 0 && reference.[0] = '#' then
    Some (String.sub reference 1 (String.length reference - 1))
  else None

(* write_schema_fixtures_from_env is an ignored writer test:
   the schema root env var is required and the experimental
   flag must be exactly 0 or 1. *)
let schema_write_env_outcome ~root ~experimental =
  match (root, experimental) with
  | None, _ -> Error "CODEX_APP_SERVER_SCHEMA_ROOT must be set"
  | Some _, None -> Error "CODEX_APP_SERVER_SCHEMA_EXPERIMENTAL must be set"
  | Some _, Some "0" -> Ok false
  | Some _, Some "1" -> Ok true
  | Some _, Some value ->
      Error
        (Printf.sprintf
           "CODEX_APP_SERVER_SCHEMA_EXPERIMENTAL must be 0 or 1, got %S" value)

(* ---------- thread_goal_empty_responses.rs ---------- *)

(* The goal extension's no-activity breaker: three consecutive
   continuations without activity block the goal.  Progress
   text (either phase) or a tool call resets the streak, so
   those shapes block three empty turns later; interrupted
   continuations count as no activity. *)
type goal_turn_activity = Empty_turn | Progress_turn | Tool_turn | Interrupted_turn

let goal_block_threshold = 3

let goal_streak_after streak = function
  | Empty_turn | Interrupted_turn -> streak + 1
  | Progress_turn | Tool_turn -> 0

let goal_blocked_after activities =
  let rec go streak index = function
    | [] -> None
    | activity :: rest ->
        let streak = goal_streak_after streak activity in
        if streak >= goal_block_threshold then Some (index + 1)
        else go streak (index + 1) rest
  in
  go 0 0 activities

type goal_recovery = No_recovery | Draft_recovery | Commentary_recovery | Tool_recovery | Interrupt_recovery

let goal_turn_count = function
  | No_recovery -> 3
  | Interrupt_recovery -> 4
  | Draft_recovery | Commentary_recovery | Tool_recovery -> 6

let goal_activity_sequence = function
  | No_recovery -> [ Empty_turn; Empty_turn; Empty_turn ]
  | Draft_recovery | Commentary_recovery ->
      [ Empty_turn; Empty_turn; Progress_turn; Empty_turn; Empty_turn; Empty_turn ]
  | Tool_recovery ->
      [ Empty_turn; Empty_turn; Tool_turn; Empty_turn; Empty_turn; Empty_turn ]
  | Interrupt_recovery ->
      [ Progress_turn; Interrupted_turn; Interrupted_turn; Interrupted_turn ]

(* The interrupt shape completes its first turn, then every
   continuation is interrupted by the pre-compact hook
   (continue:false) once usage passes the compact limit. *)
let goal_turn_status recovery turn =
  if recovery = Interrupt_recovery && turn > 1 then "interrupted" else "completed"

(* ---------- session_end.rs ---------- *)

(* SessionEnd hooks (matcher "other", 3s timeout) run while the
   transcript still exists: before archive moves it, before
   delete removes it, and for every loaded thread on shutdown
   by EOF or SIGTERM, which still exits successfully. *)
type session_end_trigger = Archive_thread | Delete_thread | Shutdown_eof | Shutdown_sigterm

let session_end_reason = "other"
let session_end_hook_timeout_secs = 3
let session_end_matcher = "other"

let session_end_steps = function
  | Archive_thread -> [ "run_session_end_hooks"; "move_transcript" ]
  | Delete_thread -> [ "run_session_end_hooks"; "remove_transcript" ]
  | Shutdown_eof | Shutdown_sigterm ->
      [ "run_session_end_hooks"; "exit_successfully" ]

let session_end_threads ~loaded_threads = loaded_threads

let session_end_payload ~thread_id =
  [
    ("session_id", thread_id);
    ("hook_event_name", "SessionEnd");
    ("reason", session_end_reason);
    ("transcript_exists", "true");
  ]

(* ---------- feedback.rs ---------- *)

(* Model-request share: exactly one of the six shapes posts to
   the share endpoint -- logs included, the selected workspace
   is the account workspace, the pinned turn exists on the
   reported (non-fork) thread.  The posted body has four
   fields; turn_ids runs up to and including the pinned turn
   and session_id equals thread_id. *)
type share_attempt = {
  include_logs : bool;
  workspace_matches_account : bool;
  workspace_present : bool;
  on_fork_thread : bool;
  pinned_turn_exists : bool;
}

let feedback_share_posted attempt =
  attempt.include_logs && attempt.workspace_present
  && attempt.workspace_matches_account && (not attempt.on_fork_thread)
  && attempt.pinned_turn_exists

let feedback_share_posted_fields =
  [ "report_id"; "session_id"; "thread_id"; "turn_ids" ]

let feedback_share_turn_ids ~turns ~pinned_index =
  List.filteri (fun i _ -> i <= pinned_index) turns

(* A pinned turn id is normalized (dashes removed / upper case
   in the tag) back to canonical UUID form before sharing. *)
let normalize_pinned_turn_id pin =
  let hex = String.concat "" (String.split_on_char '-' (String.lowercase_ascii pin)) in
  if String.length hex = 32 then
    Some
      (Printf.sprintf "%s-%s-%s-%s-%s"
         (String.sub hex 0 8) (String.sub hex 8 4) (String.sub hex 12 4)
         (String.sub hex 16 4) (String.sub hex 20 12))
  else None

(* Upload concurrency: three uploads in flight, the fourth is
   overloaded (-32001); a failed upload (-32603) releases its
   permit so a later upload is admitted again. *)
let feedback_max_concurrent_uploads = 3
let feedback_overloaded_code = -32001
let feedback_upload_failure_code = -32603

let feedback_upload_admitted ~in_progress =
  in_progress < feedback_max_concurrent_uploads

let feedback_upload_failure_message = "failed to upload feedback"

(* Persisted evidence: without logs nothing is attached.  With
   logs the reported thread and its attached child rollouts,
   the persisted guardian review record and the updater daemon
   logs (current and previous) are recovered; the app-server
   daemon's own stderr logs are not.  The legacy log database
   is only a fallback when the current one is corrupt. *)
type evidence_phase = Without_logs | Write_failure | Corrupt_logs

let feedback_evidence_attachments phase =
  match phase with
  | Without_logs -> []
  | Write_failure ->
      [
        "rollouts.tar.gz";
        "auto-review-failures.jsonl";
        "codex-logs.log";
        "daemon-updater.stderr.log";
        "daemon-updater.stderr.log.previous";
      ]
  | Corrupt_logs ->
      [
        "rollouts.tar.gz";
        "auto-review-failures.jsonl";
        "codex-logs.log";
        "codex-logs-legacy.log";
        "daemon-updater.stderr.log";
        "daemon-updater.stderr.log.previous";
      ]

let feedback_rollout_threads ~thread_id ~attached_id ~unrelated_id:_ =
  [ thread_id; attached_id ]

let feedback_log_write_warning =
  "Codex couldn't save diagnostic logs to its local database. Use \
   /feedback with logs included before closing Codex, or run `codex \
   doctor` for diagnostics."

(* The write-failure warning is emitted before submission; the
   corrupt phase emits none.  Sanitized log lines name the
   failure kind, never the underlying secret or history. *)
let feedback_warning_emitted = function
  | Write_failure -> true
  | Without_logs | Corrupt_logs -> false

let feedback_flush_log_line = function
  | Write_failure -> "failed to flush logs to SQLite error=\"constraint\""
  | Corrupt_logs -> "failed to flush logs to SQLite error=\"corrupt\""
  | Without_logs -> ""

(* Local save: disabling uploads still permits local ZIPs.
   The save path must be an absolute host path, an existing
   file is never overwritten, and a missing parent fails
   without leaving a partial archive or touching the network. *)
let feedback_disabled_message = "sending feedback is disabled by configuration"

let feedback_upload_allowed ~feedback_enabled = feedback_enabled
let feedback_save_allowed ~feedback_enabled:_ = true

type save_path_verdict =
  | Save_path_ok
  | Save_path_not_absolute
  | Save_path_exists
  | Save_path_parent_missing

let feedback_save_path_verdict ~path ~exists ~parent_exists =
  let absolute =
    String.length path > 0 && path.[0] = '/'
  in
  if not absolute then Save_path_not_absolute
  else if exists then Save_path_exists
  else if not parent_exists then Save_path_parent_missing
  else Save_path_ok

let feedback_save_path_message = function
  | Save_path_ok -> ""
  | Save_path_not_absolute -> "feedback savePath must be an absolute host path"
  | Save_path_exists -> "feedback save path already exists"
  | Save_path_parent_missing -> "failed to save feedback"

(* Selected attachments are preserved byte-for-byte; a missing
   explicit file fails the whole save (-32603, selected
   attachment) and leaves no destination behind.  Automatic
   untouched rollouts are omitted without materializing them
   (thread index records null filenames), while a deleted
   persisted rollout fails like a missing explicit file. *)
type rollout_state =
  | Rollout_untouched
  | Rollout_materialized
  | Rollout_deleted
  | Rollout_explicit_present
  | Rollout_explicit_missing

type rollout_inclusion = Include_rollout | Omit_rollout | Fail_selected_attachment

let feedback_rollout_inclusion ~explicit state =
  match (explicit, state) with
  | true, Rollout_explicit_present -> Include_rollout
  | true, _ -> Fail_selected_attachment
  | false, Rollout_materialized -> Include_rollout
  | false, Rollout_untouched -> Omit_rollout
  | false, Rollout_deleted -> Fail_selected_attachment
  | false, (Rollout_explicit_present | Rollout_explicit_missing) ->
      Fail_selected_attachment

let feedback_selected_attachment_code = -32603

let feedback_selected_attachment_message =
  "failed to save feedback: could not prepare selected attachment"

let feedback_save_materializes_rollout = false

(* Explicit rollout images bundle even without automatic logs:
   the images database carries the owner's image bytes.  When
   the image database is gone the rollout is still preserved,
   the images file is omitted and an omissions note names the
   rollout instead. *)
let feedback_images_bundled ~explicit_rollout ~image_db_present =
  explicit_rollout && image_db_present

let feedback_image_omission_note ~explicit_rollout ~image_db_present =
  explicit_rollout && not image_db_present

(* ---------- turn_cost_worker_tests.rs ---------- *)

(* The worker waits for a late API-key login instead of
   exiting, and a transient probe failure (HTTP 500 or an
   undecodable 200) keeps it alive for the next probe.  A
   custom provider's 401 retries after the credential changes
   without any auth-change signal. *)
type probe_outcome = Probe_ready | Probe_retry | Probe_disabled | Probe_waiting_login

let turn_cost_probe_outcome ~has_auth ~http_status ~decodable =
  if not has_auth then Probe_waiting_login
  else
    match http_status with
    | Some 200 when decodable -> Probe_ready
    | Some _ -> Probe_retry
    | None -> Probe_retry

let turn_cost_worker_alive_after = function
  | Probe_ready | Probe_retry | Probe_waiting_login -> true
  | Probe_disabled -> false

let turn_cost_path ~custom_provider =
  if custom_provider then "/analytics/codex/turn-costs"
  else "/v1/analytics/codex/turn-costs"

(* Failure logs name the stage, never the response body. *)
let turn_cost_probe_failure_log = "backend availability check failed temporarily"
let turn_cost_query_failure_log = "failed to query turn costs"
let turn_cost_logs_response_body = false

(* A priced cost settles the turn from telemetry captured at
   turn start, even after the thread itself was removed. *)
type turn_cost_entry_state = {
  telemetry_captured : bool;
  responses_completed : string list;
  finished : bool;
  interrupted : bool;
}

let priced_cost_settles entry ~status ~total_usd =
  entry.telemetry_captured && entry.finished && status = "priced"
  && total_usd <> None

(* ---------- turn_cost_worker_runtime_auth_tests.rs ---------- *)

(* Runtime-authenticated requests register with the requested
   organization and carry it on the cost request.  An OpenAI
   alias provider sends both requests; the default OpenAI
   provider's registration denial stops the cost request.
   Every request carries a fresh proof: dual-header mode keeps
   the bearer token plus an assertion header, assertion-only
   mode replaces the authorization value. *)
type runtime_auth_mode = Dual_header | Assertion_only

let turn_cost_registration_organization = "org-a"
let turn_cost_organization_header = "openai-organization"

let turn_cost_requests_after_registration ~openai_alias ~registration_status =
  if registration_status = 200 && openai_alias then 2 else 0

let turn_cost_proof_shape = function
  | Dual_header -> ("Bearer <token>", Some "x-openai-agent-assertion")
  | Assertion_only -> ("AgentAssertion <proof>", None)

let turn_cost_proofs_are_fresh ~proofs =
  List.length (List.sort_uniq String.compare proofs) = List.length proofs
