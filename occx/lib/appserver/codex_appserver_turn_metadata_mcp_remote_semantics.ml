(* Long-tail semantic transcription (T8 continuation): pure logic,
   validation, constants and wire shapes of formerly-Stub upstream
   modules whose deep backend (core/config/provider/network) stays
   registered in COVERAGE.md.  Each section names its upstream file
   (openai/codex 52baeae, codex-rs/).  No network, no login/dialogue
   testing per the 12h hard rule; build sanity only.

   Reuse (iron rule, CONTRACT section 6): JSON accessors via
   Codex_json (ococ lib/json.ml shape); MCP framing/codec shapes are
   codex_mcp/codex_mcp_client (ococ lib/mcp.ml) and codex_transport
   (ococ lib/websocket.ml); nothing with opencode semantics copied. *)

module J = Codex_json
module R = Codex_rpc

let starts_with prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let contains_sub hay needle =
  let lh = String.length hay and ln = String.length needle in
  let rec go i = i + ln <= lh && (String.sub hay i ln = needle || go (i + 1)) in
  ln = 0 || go 0

let lowercase = String.lowercase_ascii
let trim = String.trim

(* ---------- turn_metadata/schema.rs + turn_metadata.rs ---------- *)

let turn_metadata_format = 4096 (* extractors/mod.rs FORMAT *)
let turn_metadata_cache_file = "turn_metadata_1.sqlite"

let turn_metadata_schema =
  "\nDROP TABLE IF EXISTS facts;\nDROP TABLE IF EXISTS turns;\nCREATE TABLE \
   turns (\n    id INTEGER PRIMARY KEY,\n    rollout TEXT NOT NULL, turn_id \
   TEXT NOT NULL,\n    position INTEGER NOT NULL, final_agent_ordinal \
   INTEGER,\n    UNIQUE(rollout,turn_id)\n);\nCREATE INDEX private_turns ON \
   turns(rollout) WHERE position<0;\nCREATE TABLE facts (\n    turn INTEGER \
   NOT NULL REFERENCES turns(id) ON DELETE CASCADE,\n    ordinal INTEGER NOT \
   NULL, fact_index INTEGER NOT NULL, item_id TEXT,\n    payload BLOB,\n    \
   PRIMARY KEY(turn,ordinal,fact_index)\n);\nCREATE INDEX unsupported ON \
   facts(turn) WHERE payload IS NULL;\n"

let turn_metadata_pragma_user_version format =
  Printf.sprintf "PRAGMA user_version=%d" format

let turn_metadata_delete_rollout_sql = "DELETE FROM turns WHERE rollout=?"
let turn_metadata_delete_private_sql =
  "DELETE FROM turns WHERE rollout=? AND turn_id<>? AND position<0"

(* extractors/mod.rs: empty item id -> unsupported (None); dispatch
   by payload kind to the per-kind collectors below. *)
let turn_metadata_extract_kind item =
  match J.string_field "id" item with
  | None | Some "" -> None
  | Some _ -> (
      match J.string_field "type" item with
      | Some "userMessage" -> Some `Attachments
      | Some "webSearch" -> Some `Web_search
      | Some "imageGeneration" -> Some `Images
      | Some ("subAgentActivity" | "collabAgentToolCall") -> Some `Agents
      | Some "mcpToolCall" -> Some `Mcp
      | Some "dynamicToolCall" -> Some `Native_dynamic
      | Some _ -> Some `Activity
      | None -> None)

(* extractors/images.rs: inline pixels stay on the original item;
   only file_id survives, panorama prompt detection verbatim. *)
let image_has_panorama_prompt revised_prompt =
  Option.map
    (fun prompt ->
      let prompt = lowercase prompt in
      contains_sub prompt "360" || contains_sub prompt "equirectangular"
      || contains_sub prompt "panorama")
    revised_prompt

let generated_image_record image =
  let file_id =
    match J.find "image" image with
    | Some ref_ -> (
        match J.string_field "type" ref_ with
        | Some "file" -> J.string_field "fileId" ref_
        | _ -> None)
    | None -> None
  in
  J.Object
    [
      ("type", J.String "generatedImage");
      ("fileId", J.opt_string file_id);
      ("imageRef", J.Null);
      ("generationId", Option.value (J.find "generationId" image) ~default:J.Null);
      ("status", Option.value (J.find "status" image) ~default:J.Null);
      ("savedPath", Option.value (J.find "savedPath" image) ~default:J.Null);
      ( "savedPathUri",
        Option.value (J.find "savedPathUri" image) ~default:J.Null );
      ( "hasPanoramaPrompt",
        J.opt_bool (image_has_panorama_prompt (J.string_field "revisedPrompt" image)) );
      ("failure", Option.value (J.find "failure" image) ~default:J.Null);
      ( "transparentBackground",
        Option.value (J.find "transparentBackground" image) ~default:J.Null );
    ]

(* extractors/attachments.rs: audio makes the item unsupported;
   summary keeps only local-image attachment paths; steer inline
   images (rollout ref or data: URL, case-insensitive) keep detail;
   client_id is consumed by the first steer record. *)
let attachment_records ~content ~client_id ~in_summary =
  let client_id = ref client_id in
  let take_client_id () =
    let value = !client_id in
    client_id := None;
    value
  in
  let rec go index = function
    | [] -> Some []
    | input :: rest -> (
        match J.string_field "type" input with
        | Some ("audio" | "localAudio") -> None
        | Some "localImage" when in_summary -> (
            match go (index + 1) rest with
            | None -> None
            | Some records ->
                Some
                  (J.Object
                     [
                       ("type", J.String "attachment");
                       ( "path",
                         J.opt_string (J.string_field "path" input) );
                     ]
                  :: records))
        | _ when in_summary -> go (index + 1) rest
        | Some "image"
          when (match J.find "image" input with
                | Some ref_ -> (
                    match J.string_field "url" ref_ with
                    | Some url ->
                        starts_with "@codex-rollout-image:" url
                        || starts_with "data:"
                             (lowercase
                                (String.sub url 0 (min 5 (String.length url))))
                    | None -> false)
                | None -> false) -> (
            match go (index + 1) rest with
            | None -> None
            | Some records ->
                Some
                  (J.Object
                     [
                       ("type", J.String "steerInlineImage");
                       ("imageRef", J.Null);
                       ( "detail",
                         Option.value (J.find "detail" input) ~default:J.Null );
                       ("contentIndex", J.int index);
                       ("clientId", J.opt_string (take_client_id ()));
                     ]
                  :: records))
        | _ -> (
            match go (index + 1) rest with
            | None -> None
            | Some records ->
                Some
                  (J.Object
                     [
                       ("type", J.String "steer");
                       ("contentIndex", J.int index);
                       ("clientId", J.opt_string (take_client_id ()));
                       ("input", input);
                     ]
                  :: records)))
  in
  go 0 content

(* ---------- thread_fork_goal.rs ---------- *)

(* Inherit the source goal snapshot onto the fork; missing goal or
   invalid objective -> false (warn-and-skip), else retarget. *)
let inherit_thread_goal_snapshot ~goal ~target_thread_id
    ~validate_objective =
  match goal with
  | None -> (false, None)
  | Some goal -> (
      match J.string_field "objective" goal with
      | Some objective when Result.is_error (validate_objective objective) ->
          (false, None)
      | _ -> (
          match goal with
          | J.Object fields ->
              ( true,
                Some
                  (J.Object
                     (("threadId", J.String target_thread_id)
                      :: List.remove_assoc "threadId" fields)) )
          | _ -> (false, None)))

(* ---------- realtime_history.rs ---------- *)

(* thread/realtime/list params -> store query; limit defaults to
   100, order defaults, invalid thread id wording verbatim. *)
let realtime_list_query params ~valid_thread_id =
  match J.string_field "threadId" params with
  | None -> Error (R.invalid_request "missing field `threadId`")
  | Some thread_id when not (valid_thread_id thread_id) ->
      Error
        (R.invalid_request
           (Printf.sprintf "invalid thread id: %s" thread_id))
  | Some thread_id ->
      let limit =
        match J.find "limit" params with
        | Some (J.Number n) -> int_of_string_opt n
        | _ -> None
      in
      Ok
        (J.Object
           [
             ("threadId", J.String thread_id);
             ("sessionId", Option.value (J.find "sessionId" params) ~default:J.Null);
             ( "fromObservedAtMs",
               Option.value (J.find "fromObservedAtMs" params) ~default:J.Null );
             ( "toObservedAtMs",
               Option.value (J.find "toObservedAtMs" params) ~default:J.Null );
             ( "order",
               Option.value (J.find "order" params)
                 ~default:(J.String "observedAt") );
             ( "afterPosition",
               Option.value (J.find "afterPosition" params) ~default:J.Null );
             ("eventId", Option.value (J.find "eventId" params) ~default:J.Null);
             ("cursor", Option.value (J.find "cursor" params) ~default:J.Null);
             ("pageSize", J.int (Option.value limit ~default:100));
             ( "snapshotEnd",
               Option.value (J.find "snapshotEnd" params) ~default:J.Null );
             ( "requiredThroughPosition",
               Option.value (J.find "requiredThroughPosition" params)
                 ~default:J.Null );
           ])

(* ---------- account_processor/backend_client.rs ---------- *)

(* Backend client construction failures surface as internal errors
   carrying the upstream Display text unchanged. *)
let backend_client_error message = R.internal_error message

(* ---------- thread_resume_account.rs ---------- *)

let resume_account_mismatch_message =
  "This thread was created with a different ChatGPT account or workspace. \
   Sign in with the original account to resume it."

(* Gate: feature on, CLI client, persisted rollout, creator tags
   present, and ChatGPT auth; any mismatch on a present tag fails. *)
let check_resume_account ~feature_enabled ~client_name ~has_rollout
    ~creator_user_id ~creator_account_id ~auth_user_id ~auth_account_id
    ~is_chatgpt_auth =
  if
    (not feature_enabled)
    || not (client_name = Some "codex-tui" || client_name = Some "codex_exec")
    || (not has_rollout)
    || (creator_user_id = None && creator_account_id = None)
    || not is_chatgpt_auth
  then Ok ()
  else if
    (match creator_user_id with
     | Some creator -> auth_user_id <> Some creator
     | None -> false)
    || match creator_account_id with
       | Some creator -> auth_account_id <> Some creator
       | None -> false
  then Error (R.invalid_request resume_account_mismatch_message)
  else Ok ()

(* ---------- thread_goal_user_context.rs ---------- *)

let goal_record_error err =
  Printf.sprintf "failed to record goal instruction: %s" err

let goal_locate_error thread_id err =
  Printf.sprintf "failed to locate thread id %s: %s" thread_id err

let goal_thread_not_found thread_id =
  Printf.sprintf "thread not found: %s" thread_id

(* ---------- config_errors.rs ---------- *)

(* Cloud bundle load error data shape; Auth code adds relogin. *)
let cloud_config_bundle_error_data ~code ~detail ~status_code =
  let fields =
    [
      ("reason", J.String "cloudConfigBundle");
      ("errorCode", J.String code);
      ("detail", J.String detail);
    ]
  in
  let fields =
    match status_code with
    | Some status -> fields @ [ ("statusCode", J.int status) ]
    | None -> fields
  in
  let fields =
    if code = "Auth" then fields @ [ ("action", J.String "relogin") ]
    else fields
  in
  J.Object fields

let config_load_error ~message ~data =
  {
    R.code = R.invalid_request_error_code;
    message = Printf.sprintf "failed to load configuration: %s" message;
    data;
  }

let model_provider_error ~message ~data =
  { R.code = R.invalid_request_error_code; message; data }

(* ---------- daemon_snapshot.rs ---------- *)

(* Recovery candidates: persistent, root, non-subagent threads not
   pending unload; persist failure skips the thread. *)
let daemon_snapshot_candidate ~pending_unload ~ephemeral ~has_parent
    ~non_root_agent =
  (not pending_unload) && (not ephemeral) && (not has_parent)
  && not non_root_agent

let daemon_snapshot_interrupted_json ~turn_id ~client_turn_id
    ~output_schema ~service_tier ~cyber_access_program ~local_environment =
  J.Object
    [
      ("turnId", J.String turn_id);
      ("clientTurnId", J.opt_string client_turn_id);
      ("outputSchema", Option.value output_schema ~default:J.Null);
      ("serviceTier", J.opt_string service_tier);
      ("cyberAccessProgram", J.opt_bool cyber_access_program);
      ("localEnvironment", Option.value local_environment ~default:J.Null);
    ]

(* ---------- export_user_verification.rs ---------- *)

let user_verification_mode = "openai/userVerification"

(* filter_json: drop array items whose /properties/mode/enum is
   exactly [MODE], recursing into arrays and objects. *)
let rec filter_user_verification_json = function
  | J.Array items ->
      J.Array
        (List.filter_map
           (fun item ->
             let is_mode_item =
               match J.find "properties" item with
               | Some properties -> (
                   match J.find "mode" properties with
                   | Some mode -> (
                       match J.find "enum" mode with
                       | Some (J.Array [ J.String m ]) ->
                           m = user_verification_mode
                       | _ -> false)
                   | None -> false)
               | None -> false
             in
             if is_mode_item then None
             else Some (filter_user_verification_json item))
           items)
  | J.Object fields ->
      J.Object
        (List.map (fun (k, v) -> (k, filter_user_verification_json v)) fields)
  | other -> other

(* ---------- account_processor/usage.rs ---------- *)

let usage_unavailable_error provider_id =
  {
    R.code = R.invalid_request_error_code;
    message =
      Printf.sprintf "usage is unavailable for model provider `%s`"
        provider_id;
    data = Some (J.Object [ ("reason", J.String "usageUnavailable") ]);
  }

(* Spend snapshot mapping: limit defaults to "unlimited",
   remaining percent is 100 - used percent (default 0). *)
let spend_rate_limit_snapshot ~provider_id ~provider_name ~limit_usd
    ~used_usd ~used_percent ~resets_at ~reached =
  let snapshot =
    J.Object
      [
        ("limitId", J.String provider_id);
        ("limitName", J.String provider_name);
        ("normalModelSlug", J.Null);
        ("primary", J.Null);
        ("secondary", J.Null);
        ("credits", J.Null);
        ( "individualLimit",
          J.Object
            [
              ("unit", J.String "usd");
              ( "limit",
                J.String (Option.value limit_usd ~default:"unlimited") );
              ("used", J.String used_usd);
              ( "remainingPercent",
                J.int (100 - Option.value used_percent ~default:0) );
              ("resetsAt", J.opt_string resets_at);
            ] );
        ("spendControlReached", J.Bool reached);
        ("planType", J.Null);
        ("rateLimitReachedType", J.Null);
      ]
  in
  J.Object
    [
      ("rateLimits", snapshot);
      ("rateLimitsByLimitId", J.Object [ (provider_id, snapshot) ]);
    ]

(* ---------- models_refresh_worker.rs ---------- *)

let models_refresh_interval_seconds = (4 * 60) + 30
let models_refresh_blocked_message =
  "model catalog refresh blocked by provider requirements"

(* ---------- otel_config.rs ---------- *)

let otel_redacted_placeholder = "[redacted]"

(* redact_otel_exporter_headers: mask every header value under
   exporter/trace_exporter/metrics_exporter before the API boundary. *)
let redact_otel_exporter_headers otel =
  match otel with
  | J.Object fields ->
      J.Object
        (List.map
           (fun (key, value) ->
             if
               List.mem key
                 [ "exporter"; "trace_exporter"; "metrics_exporter" ]
             then
               match value with
               | J.Object exporters ->
                   ( key,
                     J.Object
                       (List.map
                          (fun (name, config) ->
                            match config with
                            | J.Object config_fields ->
                                ( name,
                                  J.Object
                                    (List.map
                                       (fun (ck, cv) ->
                                         if ck = "headers" then
                                           match cv with
                                           | J.Object headers ->
                                               ( ck,
                                                 J.Object
                                                   (List.map
                                                      (fun (hk, _) ->
                                                        ( hk,
                                                          J.String
                                                            otel_redacted_placeholder
                                                        ))
                                                      headers) )
                                           | _ -> (ck, cv)
                                         else (ck, cv))
                                       config_fields) )
                            | _ -> (name, config))
                          exporters) )
               | _ -> (key, value)
             else (key, value))
           fields)
  | other -> other

let otel_http_protocol_name = function
  | `Binary -> "binary"
  | `Json -> "json"

(* ---------- bin/notify_capture.rs ---------- *)

(* Atomic payload capture: write <path>.tmp, sync, rename; error
   wording verbatim.  Real local IO, no network. *)
let notify_capture ~output_path ~payload =
  let temp_path = output_path ^ ".tmp" in
  try
    let oc =
      try open_out_bin temp_path
      with _ -> failwith (Printf.sprintf "failed to create %s" temp_path)
    in
    (try output_string oc payload
     with _ ->
       close_out_noerr oc;
       failwith (Printf.sprintf "failed to write %s" temp_path));
    (try Unix.fsync (Unix.descr_of_out_channel oc)
     with _ ->
       close_out_noerr oc;
       failwith (Printf.sprintf "failed to sync %s" temp_path));
    close_out oc;
    (try Unix.rename temp_path output_path
     with _ ->
       failwith
         (Printf.sprintf "failed to move %s into %s" temp_path output_path));
    Ok ()
  with Failure message -> Error message

let notify_capture_args = function
  | [] -> Error "expected output path as first argument"
  | [ _ ] -> Error "expected payload as final argument"
  | [ output_path; payload ] -> Ok (output_path, payload)
  | _ -> Error "expected payload as final argument"

(* ---------- codex_home_metrics.rs ---------- *)

let codex_home_size_metric = "codex.app_server.codex_home.size_bytes"

let codex_home_size_boundaries =
  [
    1_048_576.0;
    10_485_760.0;
    104_857_600.0;
    1_073_741_824.0;
    10_737_418_240.0;
    107_374_182_400.0;
  ]

(* Recursive directory size for the histogram; unreadable entries
   are skipped (upstream logs "Skipping CODEX_HOME size metrics"). *)
let rec directory_size_bytes path =
  try
    if Sys.is_directory path then
      Sys.readdir path |> Array.to_list
      |> List.fold_left
           (fun acc name -> acc + directory_size_bytes (Filename.concat path name))
           0
    else (Unix.stat path).Unix.st_size
  with _ -> 0

(* ---------- plugin_mcp_launch.rs ---------- *)

let plugin_mcp_launch_flags =
  [
    "plugin-mcp-launch-cwd";
    "plugin-mcp-launch-command";
    "plugin-mcp-launch-env";
    "mcp-launch-cwd";
  ]

let plugin_mcp_launch_duplicate_command plugin_id server =
  Printf.sprintf "duplicate --plugin-mcp-launch-command for %S and %S"
    plugin_id server

let plugin_mcp_launch_duplicate_env plugin_id server =
  Printf.sprintf "duplicate --plugin-mcp-launch-env for %S and %S" plugin_id
    server

(* into_settings validation order: nonempty server, UTF-8-ish
   plugin id/env/executable presence. *)
let validate_plugin_mcp_launch ~server ~plugin_id ~env_json ~executable =
  if trim server = "" then Error "server name must be nonempty UTF-8"
  else if trim plugin_id = "" then Error "plugin ID must be UTF-8"
  else if trim executable = "" then Error "executable must be UTF-8"
  else
    match env_json with
    | None -> Ok ()
    | Some text -> (
        match J.parse text with
        | Ok (J.Object _) -> Ok ()
        | _ -> Error "invalid launch environment")

(* ---------- turn_cost_worker_chatgpt.rs ---------- *)

(* Settled-cost emission: only when every locally observed response
   has settled and a visible nonnegative amount exists; micros are
   formatted without floating point. *)
let format_usd_micros micros =
  Printf.sprintf "%d.%06d" (micros / 1_000_000) (micros mod 1_000_000)

let chatgpt_turn_cost_settled ~expected_response_ids ~settled_ids
    ~visible_micros =
  match (visible_micros, settled_ids) with
  | Some micros, Some settled
    when expected_response_ids <> []
         && List.for_all (fun id -> List.mem id settled) expected_response_ids
    ->
      Some (format_usd_micros micros, List.length settled)
  | _ -> None

(* ---------- app_server_tracing.rs ---------- *)

let app_server_request_span_name = "app_server.request"

let transport_span_attribute = function
  | `Stdio -> "stdio"
  | `Unix_socket -> "unix-socket"
  | `Web_socket -> "websocket"
  | `Off -> "off"
  | `In_process -> "in-process"

let request_span_attributes ~method_ ~transport ~client_name ~client_version =
  [
    ("rpc.system", "jsonrpc");
    ("rpc.method", method_);
    ("app_server.transport", transport_span_attribute transport);
    ("app_server.client_name", Option.value client_name ~default:"");
    ("app_server.client_version", Option.value client_version ~default:"");
  ]

(* ---------- application_network.rs ---------- *)

let application_network_lock_poisoned =
  "application network policy snapshot lock poisoned"

(* Destination policy decision shape: allowed only when the loaded
   application policy permits the destination. *)
let destination_allowed ~policy_loaded ~destination_permitted =
  policy_loaded && destination_permitted

(* ---------- in_process_storage.rs / in_process_bootstrap.rs ---------- *)

let embedded_storage_already_started = "embedded server already has storage"
let embedded_diagnostic_unavailable_code = "diagnostic_database_unavailable"
let embedded_diagnostic_unavailable_message = "diagnostic database unavailable"
let embedded_default_chatgpt_base_url = "https://chatgpt.com/backend-api/"
let embedded_client_name = "codex_tui"

(* ---------- extensions/audio_transcripts.rs ---------- *)

let transcription_timeout_seconds = 30

(* ---------- account_switching_policy.rs ---------- *)

let account_switching_not_allowed_message =
  "Your workspace does not allow adding or switching accounts"

let selected_workspace_unavailable_message =
  "The selected workspace is unavailable"

let government_workspace_sign_in_message =
  "Sign in to switch government workspaces"

(* Plan types that count as commercial workspaces for switching. *)
let commercial_workspace_plan_types =
  [ "free_workspace"; "rosalind_academic"; "rosalind_academic_prolite";
    "quorum"; "deprecated_edu" ]

let check_account_switch_policy ~switching_allowed ~workspace_available
    ~government_workspace ~signed_in =
  if not switching_allowed then Error account_switching_not_allowed_message
  else if not workspace_available then
    Error selected_workspace_unavailable_message
  else if government_workspace && not signed_in then
    Error government_workspace_sign_in_message
  else Ok ()

(* ---------- bedrock_auth.rs ---------- *)

let bedrock_credential_export_message =
  "Amazon Bedrock is configured to use `aws.credential_export`. Please clear \
   this setting to use another sign-in method."

let bedrock_config_load_error err =
  Printf.sprintf "failed to load configuration layers: %s" err

let bedrock_reload_error err =
  Printf.sprintf "failed to reload Amazon Bedrock configuration: %s" err

(* Provider config edits: profile/region keys under aws.* *)
let bedrock_provider_config_edits ~profile ~region =
  List.filter_map
    (fun (key, value) -> Option.map (fun v -> (key, v)) value)
    [ ("aws.profile", profile); ("aws.region", region) ]

(* ---------- daemon_continuation.rs ---------- *)

let daemon_continuation_source = "daemon_recovery"
let daemon_resuming_message = "Resuming interrupted work"

let daemon_continuation_error = function
  | `Read_history -> "failed to read interrupted turn history"
  | `Close_history -> "failed to close interrupted turn history"
  | `Not_started -> "recovery continuation was not started"
  | `Must_start_or_decline -> "continuation must start or decline"
  | `Failed -> "recovery continuation failed"

(* ---------- feedback_* (thread_index/rollout_history/
   rollout_attachment/doctor_report/model_request_share) ---------- *)

let max_feedback_tree_threads = 8
let max_listed_omissions = 64
let feedback_thread_index_filename = "feedback-thread-index.json"
let feedback_rollouts_archive_filename = "rollouts.tar.gz"
let max_history_rollouts = 64
let history_lookup_timeout_seconds = 5
let max_feedback_image_bytes = 32 * 1024 * 1024
let doctor_feedback_report_timeout_seconds = 35
let max_doctor_tag_value_len = 256
let max_shared_turns = 10_000
let feedback_max_concurrent_uploads = 3
let feedback_max_decoded_upload_bytes = 200 * 1024 * 1024
let feedback_max_tags = 512

let feedback_history_is_rollout_file name =
  let ends suffix =
    String.length name >= String.length suffix
    && String.sub name (String.length name - String.length suffix)
         (String.length suffix)
       = suffix
  in
  ends ".jsonl" || ends ".jsonl.zst"

let feedback_omission_lines omissions =
  let listed, rest =
    let rec take n = function
      | [] -> ([], [])
      | x :: xs ->
          if n <= 0 then ([], x :: xs)
          else
            let a, b = take (n - 1) xs in
            (x :: a, b)
    in
    take max_listed_omissions omissions
  in
  listed
  @ if rest = [] then [] else [ "Additional image omissions are not listed." ]

let doctor_tag_value value =
  if String.length value > max_doctor_tag_value_len then
    String.sub value 0 max_doctor_tag_value_len
  else value

(* Doctor report tags: overall status + ok/warning/fail counts. *)
let doctor_feedback_tags report =
  let checks =
    match J.find "checks" report with
    | Some (J.Array items) -> items
    | _ -> []
  in
  let count status =
    List.length
      (List.filter
         (fun check -> J.string_field "status" check = Some status)
         checks)
  in
  [
    ( "doctor_overall_status",
      Option.value (J.string_field "overallStatus" report) ~default:"" );
    ("doctor_ok_count", string_of_int (count "ok"));
    ("doctor_warning_count", string_of_int (count "warning"));
    ("doctor_fail_count", string_of_int (count "fail"));
  ]

(* ---------- apps_processor/read.rs ---------- *)

let apps_read_duration_metric = "codex.apps.read.duration_ms"
let app_read_max_ids = 100

let validate_app_read ~app_ids ~chatgpt_auth =
  if List.length app_ids > app_read_max_ids then
    Error
      (Printf.sprintf "app/read accepts at most %d appIds" app_read_max_ids)
  else if not chatgpt_auth then Error "app/read requires ChatGPT auth"
  else Ok ()

(* ---------- plugins/local.rs + plugins/reconcile.rs ---------- *)

let plugin_config_load_concurrency = 5

let plugin_reconcile_error err =
  Printf.sprintf "failed to reconcile remote installed plugins: %s" err

let plugin_hook_trust_error err =
  Printf.sprintf "failed to trust materialized plugin hooks: %s" err

let plugin_hook_trust_cancelled err =
  Printf.sprintf "plugin hook trust update was cancelled: %s" err

(* ---------- effective_plugin_change.rs ---------- *)

let max_extension_warning_bytes = 256
let extension_warning_subscriber_timeout_seconds = 10

let truncate_extension_warning warning =
  if String.length warning > max_extension_warning_bytes then
    String.sub warning 0 max_extension_warning_bytes
  else warning

(* ---------- turn_metadata/reader.rs + worker.rs ---------- *)

let turn_metadata_page_records = 128
let turn_metadata_read_wait_ms = 50
let turn_metadata_max_repeated_id_bytes = 256

let turn_metadata_cursor_error err =
  Printf.sprintf "failed to encode metadata cursor: %s" err

let turn_metadata_invalid_cursor = "invalid metadata cursor for this listing"

(* ---------- experimental_api.rs ---------- *)

let experimental_required_message reason =
  Printf.sprintf "%s requires experimentalApi capability" reason

(* ---------- protocol/rpc.rs + lib.rs + v2/mod.rs ---------- *)

let jsonrpc_version = "2.0"

(* RequestId: string or integer, serialized untagged. *)
let request_id_is_valid = function
  | J.String _ | J.Number _ -> true
  | _ -> false

(* ---------- protocol/turn_items_view.rs ---------- *)

(* Delivered-prompt detection: delegation envelopes and automation
   prompts from known senders are not user-delivered prompts. *)
let is_delivered_prompt text =
  let trimmed = trim text in
  not
    (starts_with "<codex_delegation>" trimmed
    || starts_with "Automation: " trimmed)

let delegation_source_thread_id text =
  let marker = "<source_thread_id>" in
  let rec find i =
    if i + String.length marker > String.length text then None
    else if String.sub text i (String.length marker) = marker then
      let start = i + String.length marker in
      match String.index_from_opt text start '<' with
      | Some stop -> Some (String.sub text start (stop - start))
      | None -> None
    else find (i + 1)
  in
  find 0

(* ---------- extractors/activity.rs ---------- *)

(* Skill/plugin path lines in activity text are metadata, not prose. *)
let activity_line_is_skill_path line =
  contains_sub line "skill.md"
  && (contains_sub line ".codex" || contains_sub line ".agents"
     || contains_sub line "plugins" || contains_sub line "skills")

(* ---------- extractors/agents.rs ---------- *)

(* Sub-agent request extraction: quoted heading tail after the last
   separator; a second quote makes it ambiguous (None). *)
let agent_request_of_prompt prompt =
  match String.rindex_opt prompt '\n' with
  | Some i ->
      let tail = String.sub prompt (i + 1) (String.length prompt - i - 1) in
      if contains_sub tail "\"" then None else Some (trim tail)
  | None -> Some (trim prompt)

(* ---------- extractors/file_edits.rs ---------- *)

let file_patch_record ~item_id ~ordinal ~started_at_ms ~completed_at_ms =
  J.Object
    [
      ("type", J.String "filePatch");
      ("sourceItemId", J.String item_id);
      ("firstSeenOrdinal", J.int ordinal);
      ("startedAtMs", J.opt_string started_at_ms);
      ("completedAtMs", J.opt_string completed_at_ms);
    ]

(* ---------- extractors/pages.rs + native.rs + mcp.rs +
   tool_cards.rs (card extraction shapes) ---------- *)

let pages_tool_action tool =
  let strip prefix =
    if starts_with prefix tool then
      Some
        (String.sub tool (String.length prefix)
           (String.length tool - String.length prefix))
    else None
  in
  match strip "chatgpt_space." with
  | Some action -> Some action
  | None -> (
      match strip "chatgpt_space_" with
      | Some action -> Some action
      | None -> strip "pages_")

let pages_activity_of_tool = function
  | "create_space" | "create_page" | "create_canvas" | "create_presentation"
  | "create_spreadsheet" ->
      Some "created"
  | "move_page" -> Some "moved"
  | "read_page" -> Some "read"
  | _ -> None

let mcp_resource_activities_key = "openai/resourceActivities"
let mcp_tool_source_key = "openai/toolSource"

let tool_card_url_fields =
  [
    "documentUrl"; "document_url"; "fileUrl"; "file_url"; "presentationUrl";
    "presentation_url"; "spreadsheetUrl"; "spreadsheet_url"; "display_url";
  ]

let tool_card_url result =
  List.find_map (fun field -> J.string_field field result) tool_card_url_fields

let native_dynamic_tool_names =
  [ "request_environment_input"; "finalize_environment"; "create_thread" ]

let is_native_dynamic_tool name = List.mem name native_dynamic_tool_names

(* ---------- protocol/v2/environment.rs, experimental_feature.rs,
   fs.rs, hook.rs, process.rs, project.rs (typed shapes) ---------- *)

let environment_status_kinds = [ "ready"; "pending"; "disconnected"; "notConfigured" ]

let experimental_feature_stages =
  [ "beta"; "underDevelopment"; "stable"; "deprecated"; "removed" ]

let hook_event_names =
  [
    "preModelRequest"; "postModelRequest"; "preToolUse"; "permissionRequest";
    "postToolUse"; "preCompact"; "postCompact"; "sessionStart"; "sessionEnd";
    "userPromptSubmit"; "subagentStart"; "subagentStop"; "stop"; "interrupt";
  ]

let hook_handler_types = [ "command"; "mcpTool"; "prompt"; "agent" ]
let hook_scopes = [ "thread"; "turn" ]
let hook_trust_statuses = [ "managed"; "untrusted"; "trusted"; "modified" ]
let process_output_streams = [ "stdout"; "stderr" ]
let project_sort_keys = [ "position"; "recencyAt" ]
let project_change_types = [ "created"; "updated"; "deleted" ]

(* fs read response: base64 payload under dataBase64. *)
let fs_read_file_response data_base64 =
  J.Object [ ("dataBase64", J.String data_base64) ]

(* ---------- config_manager_service_* (credential_edits,
   model_providers, provider_setup, provider_write) ---------- *)

let credential_providers_path = [ "features"; "network_proxy"; "credentials" ]

let model_provider_supported_fields =
  [
    "base_url"; "env_key"; "experimental_bearer_token"; "requires_openai_auth";
    "http_headers"; "env_http_headers"; "query_params"; "aws.profile";
    "aws.region"; "project_id"; "location"; "credential_file";
  ]

let provider_write_errors =
  [
    "A custom provider or gateway cannot use a built-in provider ID.";
    "Unknown provider ID.";
    "A base URL is required to create a custom provider.";
    "A supplied field is not editable for this provider.";
    "This configuration field is read-only.";
    "The user configuration is not writable.";
  ]

let provider_setup_preview_error key source =
  Printf.sprintf "Cannot configure `%s`: %s" key source

let provider_overridden_message = "Overridden by another configuration layer"

let valid_provider_endpoint url =
  starts_with "https://" url || starts_with "http://" url

(* ---------- startup_config/oauth.rs ---------- *)

let startup_oauth_errors =
  [
    "Could not initialize configuration server sign-in";
    "Could not start browser sign-in";
    "Configuration server sign-in was cancelled";
    "Configuration server sign-in failed";
    "Startup login requires the configServer target";
    "Startup supports browser authentication only";
    "Sign-in already in progress";
    "Configuration server OAuth is not configured";
    "Unknown startup OAuth method";
    "Invalid startup OAuth parameters";
  ]

let startup_oauth_methods =
  [ "configRequirements/read"; "account/gatewayOAuth/login";
    "account/gatewayOAuth/cancel" ]

(* ---------- account_processor/enterprise_login.rs,
   organization_messages.rs, rate_limit_resets.rs, gcp_setup.rs ---------- *)

let enterprise_login_errors =
  [
    "enterprise sign-in was cancelled";
    "previous enterprise sign-in did not close";
    "Codex account changed during enterprise sign-in";
    "failed to start enterprise sign-in";
    "Enterprise sign-in was cancelled.";
    "Enterprise sign-in authorization failed.";
    "Enterprise sign-in credential commit failed.";
  ]

let organization_messages_state_file = "organization-message-dismissals.json"
let organization_messages_load_timeout_seconds = 10

let organization_message_errors =
  [
    "Sign in to the management gateway to read announcements";
    "Management gateway sign-in is required";
    "Management gateway credentials are invalid";
    "Could not load gateway announcements.";
    "The gateway returned invalid announcements";
    "Loading gateway announcements timed out.";
    "Another Codex window is saving dismissal. Try again.";
  ]

let rate_limit_reset_request_timeout_seconds = 10
let rate_limit_reset_details_timeout_seconds = 5
let rate_limit_reset_credit_statuses = [ "available"; "redeeming"; "redeemed" ]

let validate_rate_limit_reset_consume ~idempotency_key ~credit_id =
  if trim idempotency_key = "" then Error "idempotencyKey must not be empty"
  else
    match credit_id with
    | Some id when trim id = "" -> Error "creditId must not be empty"
    | _ -> Ok ()

let gcp_setup_errors =
  [
    "Missing GCP auth manager.";
    "Cannot find gcloud on the app-server host. Check its installation and \
     PATH.";
    "The Google Cloud auth command could not obtain an access token.";
    "Expected a Google Cloud credential file containing a JSON object with a \
     nonempty string type.";
  ]

(* GCP credential file: JSON object with nonempty string type. *)
let validate_gcp_credential_json text =
  match J.parse text with
  | Ok json -> (
      match J.string_field "type" json with
      | Some kind when trim kind <> "" -> Ok kind
      | _ ->
          Error
            "Expected a Google Cloud credential file containing a JSON \
             object with a nonempty string type.")
  | Error _ ->
      Error
        "Expected a Google Cloud credential file containing a JSON object \
         with a nonempty string type."

(* ---------- mcp_event_stream.rs ---------- *)

let max_mcp_event_streams_per_connection = 64
let max_mcp_event_stream_reconnect_attempts = 3
let mcp_event_stream_reconnect_delay_seconds = 1
let mcp_event_stream_startup_timeout_seconds = 90

let mcp_event_stream_errors subscription_id =
  [
    "MCP event subscriptions are only supported for hosted apps";
    Printf.sprintf "MCP event subscription '%s' already exists"
      subscription_id;
    Printf.sprintf "MCP event subscription limit of %d reached"
      max_mcp_event_streams_per_connection;
    "MCP event subscription authentication changed during startup";
    "MCP event stream ended before becoming active";
    "MCP event stream startup timed out";
  ]

let mcp_event_notifications =
  [ "notifications/events/active"; "notifications/events/terminated" ]

(* ---------- projects.rs ---------- *)

let validate_project_create ~name ~idempotency_key =
  if trim name = "" then Error "project name must not be empty"
  else
    match idempotency_key with
    | Some key when trim key = "" -> Error "idempotencyKey must not be empty"
    | Some key when String.length key > 512 ->
        Error "idempotencyKey must be at most 512 bytes"
    | _ -> Ok ()

let project_not_found project_id =
  Printf.sprintf "project not found: %s" project_id

let project_sort_requires_key = "sortDirection requires sortKey"

(* ---------- thread_delete.rs ---------- *)

let thread_delete_metric = "codex.app_server.thread_delete"
let thread_delete_duration_metric = "codex.app_server.thread_delete.duration"

let thread_delete_outcomes =
  [ "success"; "timeout"; "transport"; "client_error"; "server_error";
    "unexpected_status" ]

(* ---------- user_verification.rs ---------- *)

let user_verification_errors =
  [
    "User verification is not available in this build or account.";
    "Another user verification operation is still running.";
    "User verification could not start.";
    "User verification could not complete.";
    "User verification timed out.";
  ]

(* ---------- turn_cost_worker.rs ---------- *)

let turn_cost_poll_interval_seconds = 150
let turn_cost_request_timeout_seconds = 15
let turn_cost_observation_channel_capacity = 16_384
let turn_cost_max_tracked_turns = 4_096
let turn_cost_max_query_turns = 100
let turn_cost_max_tracked_responses_per_turn = 4_096
let turn_cost_max_stalled_poll_attempts = 5
let turn_cost_endpoint = "analytics/codex/turn-costs"

(* ---------- otel_reloader.rs ---------- *)

let otel_reloaded_metric = "codex.app_server.otel_reloaded"

let otel_reload_errors =
  [
    "failed to reload telemetry config";
    "failed to rebuild telemetry exporters";
    "failed to install telemetry exporters";
  ]

(* ---------- codex-mcp: agent_plugin_config.rs ---------- *)

let agent_plugin_mcp_schema_uri =
  "https://agent-plugins.org/schemas/1.0.0/mcp.schema.json"

let supported_agent_plugin_mcp_schema_uris = [ agent_plugin_mcp_schema_uri ]
let plugin_root_variable = "PLUGIN_ROOT"
let plugin_data_variable = "PLUGIN_DATA"

(* ${PLUGIN_ROOT}/${PLUGIN_DATA} substitution in plugin MCP config. *)
let substitute_plugin_variables ~root ~data value =
  let replace_all hay needle replacement =
    let lh = String.length hay and ln = String.length needle in
    let buf = Buffer.create lh in
    let rec go i =
      if i + ln <= lh && String.sub hay i ln = needle then begin
        Buffer.add_string buf replacement;
        go (i + ln)
      end
      else if i < lh then begin
        Buffer.add_char buf hay.[i];
        go (i + 1)
      end
    in
    go 0;
    Buffer.contents buf
  in
  value
  |> (fun v -> replace_all v "${PLUGIN_ROOT}" root)
  |> fun v -> replace_all v "${PLUGIN_DATA}" data

let agent_plugin_forbidden_headers =
  [
    "authorization"; "connection"; "content-encoding"; "content-length";
    "content-type"; "last-event-id"; "mcp-protocol-version";
  ]

(* ---------- codex-mcp: auth.rs / ema_account.rs / ema_auth.rs /
   ema_token_source.rs ---------- *)

let mcp_auth_errors =
  [
    "MCP request auth owner changed";
    "runtime authentication is not initialized";
    "runtime authentication changed the MCP connection's network policy";
    "Sign in to your Codex account again to enable this enterprise MCP \
     server";
    "enterprise MCP requires an account owner";
    "enterprise MCP account credential validation failed";
    "enterprise MCP requires an enabled, directly configured server";
    "enterprise MCP registration is missing";
    "failed to read enterprise credentials";
    "enterprise credential read task failed";
    "enterprise MCP authorization was revoked";
    "Complete enterprise sign-in to use this MCP server";
    "failed to clear rejected enterprise credentials";
  ]

(* EMA issuer comparison: trailing-slash-only difference is a
   configuration issue with its own wording. *)
let ema_issuer_configuration_issue ~codex_issuer ~ema_issuer =
  if codex_issuer = ema_issuer then None
  else if
    codex_issuer ^ "/" = ema_issuer || ema_issuer ^ "/" = codex_issuer
  then
    Some
      "Codex sign-in and enterprise MCP issuer strings differ by a trailing \
       slash; align their OIDC issuer configuration"
  else
    Some
      "Sign in to your Codex account again to enable this enterprise MCP \
       server"

(* ---------- codex-mcp: binding_clients.rs +
   connection_manager/resources.rs ---------- *)

let mcp_binding_errors server =
  [
    Printf.sprintf "MCP server '%s' was not ready for this step" server;
    Printf.sprintf "resources/list failed for `%s`" server;
    Printf.sprintf "resources/templates/list failed for `%s`" server;
    Printf.sprintf "unknown MCP server '%s'" server;
  ]

let mcp_resource_read_error server uri =
  Printf.sprintf "resources/read failed for `%s` (%s)" server uri

let mcp_list_failure kind server error =
  Printf.sprintf "Failed to list %s for MCP server '%s': %s" kind server error

(* Resource cache key: server + environment. *)
let mcp_resource_cache_key ~server ~environment_id =
  server ^ "\x00" ^ Option.value environment_id ~default:""

(* ---------- codex-mcp: connection_manager/network_policy.rs +
   startup.rs ---------- *)

let mcp_network_policy_errors =
  [
    "MCP network policy metadata source is unavailable";
    "MCP server has no captured permission authority";
    "MCP request metadata must be an object";
  ]

(* network_policy_meta_for_call: metadata must be an object; the
   policy fields ride under _meta. *)
let mcp_network_policy_meta params =
  match J.find "_meta" params with
  | None -> Ok (J.Object [])
  | Some (J.Object _ as meta) -> Ok meta
  | Some _ -> Error "MCP request metadata must be an object"

let mcp_startup_failure_message ~server_name ~auth_status ~recovery_hint =
  Printf.sprintf "The %s MCP server %s. %s" server_name auth_status
    recovery_hint

let mcp_oauth_recovery_hints server_name =
  [
    "Sign in to your enterprise provider in Codex, then start a new thread.";
    "Use your client's MCP OAuth sign-in flow.";
    Printf.sprintf "Run `codex mcp login %s`." server_name;
  ]

let mcp_init_error_display message =
  if contains_sub message "timed out" then
    "timed out handshaking with MCP server"
  else if contains_sub message "request timed out" then
    "MCP client startup timed out"
  else message

let github_copilot_mcp_url = "https://api.githubcopilot.com/mcp/"

(* ---------- codex-mcp: connection_pool.rs +
   rmcp_client/managed_client.rs ---------- *)

let mcp_lease_capability = "codex/connection-lease"
let mcp_lease_meta_key = "codex/connectionLease"
let mcp_lease_request_timeout_seconds = 5
let mcp_lease_methods = [ "codex/connection/open"; "codex/connection/release" ]

let mcp_lease_errors =
  [
    "failed to release a server-side MCP lease";
    "timed out waiting for the MCP server to open a connection lease";
    "MCP connection lease has been released";
    "MCP tool metadata must be an object";
  ]

(* ---------- codex-mcp: plugin_config.rs ---------- *)

let plugin_mcp_config_errors =
  [
    "plugin MCP declarations cannot select ema_auth; configure enterprise \
     authentication in host policy";
    "`env_http_headers` requires executor-side environment resolution for an \
     executor-owned HTTP MCP";
  ]

let plugin_mcp_cwd_error ~configured_cwd ~root =
  Printf.sprintf "cwd `%s` must remain within plugin root `%s`"
    configured_cwd root

(* ---------- codex-mcp: resource_origin.rs ---------- *)

let resource_origin_max_origins = 64
let resource_origin_max_origin_bytes = 1024

let resource_origin_errors =
  [
    "originating MCP tool call was not found or did not complete \
     successfully";
    "resource link expired or does not match the originating call";
    "originating MCP tool call does not match the requested resource";
    "originating MCP tool call has ambiguous account selection";
    "originating MCP tool is unavailable";
    "originating MCP tool connector does not match its app context";
  ]

(* ---------- codex-mcp: runtime/status.rs + lib.rs + runtime.rs -- *)

let mcp_runtime_not_configured = "MCP runtime is not configured"

(* Status snapshot selection: explicit names win, else all. *)
let select_status_servers ~requested ~configured =
  match requested with
  | [] -> configured
  | names -> List.filter (fun name -> List.mem name names) configured

(* ---------- codex-mcp: trusted_access.rs ---------- *)

let entitlement_context_key = "openai/entitlementContext"
let requested_entitlements_key = "openai/requestedEntitlements"
let cyber_trusted_access_entitlement = "cyber_trusted_access"
let trusted_access_timeout_ms = 2_500
let max_verified_access_response_bytes = 1024 * 1024

let trusted_access_context entitlements =
  J.Object
    [
      ("schemaVersion", J.int 1);
      ( "entitlements",
        J.Array (List.map (fun e -> J.String e) entitlements) );
    ]

(* ---------- codex-mcp: codex_apps/file_params.rs ---------- *)

let meta_openai_file_params = "openai/fileParams"

(* Declared file-input params: schema properties whose
   openai/fileParams marker is present. *)
let declared_openai_file_input_param_names schema =
  match J.find "properties" schema with
  | Some (J.Object properties) ->
      List.filter_map
        (fun (name, property) ->
          match J.find meta_openai_file_params property with
          | Some _ -> Some name
          | None -> None)
        properties
  | _ -> []

(* ---------- remote_control: auth/clients/controller/enroll/mod/
   persistence/server_api/client_tracker/websocket ---------- *)

let remote_control_disabled_env_var =
  "CODEX_INTERNAL_APP_SERVER_REMOTE_CONTROL_DISABLED"

let remote_control_disabled_of_env value = value = Some "1"
let remote_control_client_management_timeout_seconds = 30
let remote_control_pairing_timeout_seconds = 30
let remote_control_response_body_max_bytes = 4096
let remote_control_server_token_refresh_skew_seconds = 5 * 60
let remote_control_retry_after_jitter_max_millis = 30_000
let remote_control_enroll_timeout_seconds = 30
let remote_control_server_token_refresh_backoff_min_seconds = 24
let remote_control_server_token_refresh_backoff_max_seconds = 36
let remote_control_client_idle_timeout_seconds = 10 * 60
let remote_control_idle_sweep_interval_seconds = 30
let remote_control_transport_event_send_timeout_seconds = 5
let remote_control_installation_id_header = "x-codex-installation-id"

let remote_control_auth_errors =
  [
    "remote control requires ChatGPT authentication";
    "remote control requires ChatGPT authentication; API key auth is not \
     supported";
    "remote control enrollment is waiting for a ChatGPT account id";
    "remote control cannot be enabled because sqlite state db is \
     unavailable";
    "remote control is disabled by managed requirements";
    "remote control authentication changed";
    "remote control is shutting down";
    "remote control pairing requires remote control to be enabled";
    "remote control websocket task panicked";
  ]

let validate_remote_control_client_list ~environment_id ~limit =
  match environment_id with
  | None -> Error "remote control client list requires environmentId"
  | Some _ -> (
      match limit with
      | Some n when n < 1 || n > 100 ->
          Error "remote control client list limit must be between 1 and 100"
      | _ -> Ok ())

let validate_remote_control_client_revoke ~environment_id ~client_id =
  match (environment_id, client_id) with
  | None, _ -> Error "remote control client revoke requires environmentId"
  | _, None -> Error "remote control client revoke requires clientId"
  | _ -> Ok ()

(* preview_remote_control_response_body: bounded preview. *)
let remote_control_response_body_preview body =
  if String.length body > remote_control_response_body_max_bytes then
    String.sub body 0 remote_control_response_body_max_bytes
  else body

(* should_refresh_server_token: refresh inside the skew window. *)
let should_refresh_server_token ~now_seconds ~expires_at_seconds =
  expires_at_seconds - now_seconds
  <= remote_control_server_token_refresh_skew_seconds

(* retry_after_with_jitter: clamp jitter to the max. *)
let remote_control_retry_delay_ms ~retry_after_ms ~jitter_ms =
  retry_after_ms
  + min (max jitter_ms 0) remote_control_retry_after_jitter_max_millis

(* ---------- protocol: thread_history_projection.rs,
   live_thread_projection.rs, item_builders.rs, thread_history.rs -- *)

let live_projection_command_output_char_limit = 20_000
let live_projection_truncated_prefix = "[output truncated]\n"
let thread_history_turn_item_index_threshold = 32
let item_builders_move_prefix = "\n\nMoved to: "

let truncate_command_output output =
  if String.length output > live_projection_command_output_char_limit then
    live_projection_truncated_prefix
    ^ String.sub output 0 live_projection_command_output_char_limit
  else output

let review_requested_text = "Review requested."

(* project_rollout_line change-set shape: kind + item payload. *)
let rollout_line_change_set line =
  J.Object
    [
      ("kind", Option.value (J.find "type" line) ~default:J.Null);
      ("payload", Option.value (J.find "payload" line) ~default:J.Null);
    ]

(* ---------- protocol: export.rs, precomputed_exports.rs,
   schema_fixtures.rs ---------- *)

let generated_ts_header = "// GENERATED CODE! DO NOT MODIFY BY HAND!\n\n"
let export_ignored_definitions = [ "Option<()>" ]
let export_json_v1_allowlist = [ "InitializeParams"; "InitializeResponse" ]

let export_special_definitions =
  [ "ClientNotification"; "ClientRequest"; "ServerNotification";
    "ServerRequest" ]

let export_v1_client_request_methods =
  [ "getConversationSummary"; "gitDiffToRemote"; "getAuthStatus" ]

let export_excluded_server_notifications =
  [ "rawResponseItem/completed"; "rawResponse/completed" ]

let export_discriminator_keys =
  [ "type"; "method"; "mode"; "status"; "role"; "reason" ]

let precomputed_exports_paths =
  [
    "../schema/precomputed/app-server-exports-stable.json.zst";
    "../schema/precomputed/app-server-exports-experimental.json.zst";
  ]

let schema_fixture_env_vars =
  [
    "CODEX_APP_SERVER_SCHEMA_ROOT"; "CODEX_APP_SERVER_SCHEMA_PRETTIER";
    "CODEX_APP_SERVER_SCHEMA_EXPERIMENTAL";
  ]

(* trim_trailing_line_whitespace *)
let trim_trailing_line_whitespace text =
  String.split_on_char '\n' text
  |> List.map (fun line ->
         let rec strip i =
           if i > 0 && (line.[i - 1] = ' ' || line.[i - 1] = '\t') then
             strip (i - 1)
           else i
         in
         String.sub line 0 (strip (String.length line)))
  |> String.concat "\n"

(* ---------- config_manager.rs / startup_config.rs /
   thread_image_references.rs / extensions.rs / mcp_refresh.rs /
   session_importer.rs / workspace_routing.rs /
   workspace_switching.rs / apps_processor/installed.rs /
   thread_resume_redaction.rs / protocol/v2/permissions.rs ---------- *)

let config_manager_errors =
  [
    "failed to update cloud config bundle loader";
    "failed to clear cloud config bundle loader";
    "failed to sync default client residency requirement after auth refresh";
    "configuration is unavailable; using default settings";
    "sandboxPolicy exceeds the built-in permissions. Select an allowed \
     permission profile.";
    "session flags must be a table";
    "`bypass_hook_trust` override must be a boolean";
  ]

let config_provider_change_error ~saved ~requested =
  Printf.sprintf
    "Cannot change this thread's model provider from `%s` to `%s` on resume."
    saved requested

let thread_image_reference_id ~thread_id ~index =
  Printf.sprintf "%s:%d" thread_id index

let mcp_refresh_errors =
  [
    "failed to reload MCP configuration";
    "failed to load thread for MCP configuration refresh";
    "failed to load session configuration";
    "enterprise MCP configuration was rejected; affected sessions retained \
     their previous configuration with enterprise MCP disabled";
  ]

let session_import_concurrency = 5

let session_import_error_kinds =
  [ "not_found"; "permission_denied"; "already_exists"; "invalid_input" ]

let workspace_routing_errors =
  [
    "workspace routing requires a ChatGPT account id";
    "workspace routing discovery cancelled";
    "account changed during workspace routing discovery";
    "workspace routing discovery unauthorized (401)";
    "workspace routing discovery failed";
    "selected workspace missing from routing discovery";
    "duplicate workspace in routing discovery";
    "configuration changed during workspace routing discovery; retry \
     account/read";
    "invalid model provider URL";
    "invalid ChatGPT backend URL";
    "invalid session ChatGPT backend URL";
    "ChatGPT backend changed; start a new thread before sending more \
     content";
    "workspace routing discovery timed out";
    "workspace routing discovery missing backend origin";
    "workspace routing discovery has invalid account routing override";
  ]

let workspace_switching_errors =
  [
    "Finish or cancel the current login before refreshing workspaces";
    "Authentication is unavailable";
    "Authentication changed during workspace switching";
    "Use accountSession/switch after adding an account";
    "Finish or cancel the current sign-in before adding an account";
    "Account switching is unavailable in government workspaces";
    "Failed to load workspace policy";
    "Authentication changed while loading workspace policy";
    "Finish or cancel the current login before switching workspaces";
    "The selected workspace requires a new sign-in";
    "This account needs to sign in again";
    "Workspace metadata request timed out";
    "Failed to fetch workspace metadata";
  ]

let sandbox_policy_kinds =
  [ "dangerFullAccess"; "readOnly"; "externalSandbox"; "workspaceWrite" ]

let sandbox_policy_legacy_errors =
  [
    "readOnly.access is no longer supported; use permissionProfile for \
     restricted reads";
    "workspaceWrite.readOnlyAccess is no longer supported; use \
     permissionProfile for restricted reads";
  ]

let validate_writable_root path =
  if Filename.is_relative path then
    Error (Printf.sprintf "writable root is not absolute: %s" path)
  else Ok ()

(* Modules transcribed above (inventory flip list, COVERAGE.md):
   turn_metadata/{schema,reader,worker}, turn_metadata_extractors/
   {mod,images,attachments,activity,agents,file_edits,pages,native,
   mcp,tool_cards}, thread_fork_goal, realtime_history,
   account_processor/{backend_client,usage,account_switching_policy,
   enterprise_login,gcp_setup,organization_messages,rate_limit_resets,
   workspace_routing,workspace_switching}, thread_resume_account,
   thread_goal_user_context, config_errors, daemon_snapshot,
   daemon_continuation, export_user_verification, models_refresh_worker,
   otel_config, otel_reloader, bin/notify_capture, codex_home_metrics,
   plugin_mcp_launch, turn_cost_worker{,_chatgpt}, app_server_tracing,
   application_network, in_process_{storage,bootstrap},
   extensions/audio_transcripts, bedrock_auth, feedback_{thread_index,
   rollout_history,rollout_attachment,doctor_report},
   feedback_processor/model_request_share, apps_processor/{read,installed},
   plugins/{local,reconcile}, effective_plugin_change, experimental_api,
   protocol/{rpc,turn_items_view,thread_history_projection,
   live_thread_projection,item_builders,thread_history},
   protocol/v2/{environment,experimental_feature,fs,hook,process,project,
   permissions}, protocol/{lib,export,precomputed_exports,schema_fixtures},
   v2/mod, config_manager{,_service_credential_edits,
   _service_model_providers,_service_provider_setup,_service_provider_write},
   startup_config{,/oauth}, mcp_event_stream, projects, thread_delete,
   user_verification, thread_image_references, extensions, mcp_refresh,
   external_agent_migration/session_importer, thread_resume_redaction,
   codex-mcp/{agent_plugin_config,auth,ema_account,ema_auth,ema_token_source,
   binding_clients,plugin_config,resource_origin,trusted_access,lib,runtime,
   connection_pool,codex_apps/file_params,connection_manager/{network_policy,
   resources,startup},rmcp_client/managed_client,runtime/status},
   remote_control/{auth,clients,controller,enroll,mod,persistence,server_api,
   client_tracker,websocket}.  Permissions_history backends (network/account/core wiring)
   remain registered in COVERAGE.md. *)

(* ---------- SHA-256 (FIPS 180-4) for PKCE / prompt hash ----------
   ococ computes SHA-256 via Provider_bedrock.sha256_hex in the main
   library; CONTRACT section 6 forbids the dune dependency, so the
   standard algorithm is transcribed here (same shape as the SHA-1
   in codex_transport.ml, carried from ococ lib/websocket.ml). *)

let sha256_hex message =
  let k =
    [|
      0x428a2f98l; 0x71374491l; 0xb5c0fbcfl; 0xe9b5dba5l; 0x3956c25bl;
      0x59f111f1l; 0x923f82a4l; 0xab1c5ed5l; 0xd807aa98l; 0x12835b01l;
      0x243185bel; 0x550c7dc3l; 0x72be5d74l; 0x80deb1fel; 0x9bdc06a7l;
      0xc19bf174l; 0xe49b69c1l; 0xefbe4786l; 0x0fc19dc6l; 0x240ca1ccl;
      0x2de92c6fl; 0x4a7484aal; 0x5cb0a9dcl; 0x76f988dal; 0x983e5152l;
      0xa831c66dl; 0xb00327c8l; 0xbf597fc7l; 0xc6e00bf3l; 0xd5a79147l;
      0x06ca6351l; 0x14292967l; 0x27b70a85l; 0x2e1b2138l; 0x4d2c6dfcl;
      0x53380d13l; 0x650a7354l; 0x766a0abbl; 0x81c2c92el; 0x92722c85l;
      0xa2bfe8a1l; 0xa81a664bl; 0xc24b8b70l; 0xc76c51a3l; 0xd192e819l;
      0xd6990624l; 0xf40e3585l; 0x106aa070l; 0x19a4c116l; 0x1e376c08l;
      0x2748774cl; 0x34b0bcb5l; 0x391c0cb3l; 0x4ed8aa4al; 0x5b9cca4fl;
      0x682e6ff3l; 0x748f82eel; 0x78a5636fl; 0x84c87814l; 0x8cc70208l;
      0x90befffal; 0xa4506cebl; 0xbef9a3f7l; 0xc67178f2l;
    |]
  in
  let h =
    [|
      0x6a09e667l; 0xbb67ae85l; 0x3c6ef372l; 0xa54ff53al; 0x510e527fl;
      0x9b05688cl; 0x1f83d9abl; 0x5be0cd19l;
    |]
  in
  let len = String.length message in
  let padded_len = ((len + 9 + 63) / 64) * 64 in
  let buf = Bytes.make padded_len '\x00' in
  Bytes.blit_string message 0 buf 0 len;
  Bytes.set buf len '\x80';
  let bit_len = Int64.mul (Int64.of_int len) 8L in
  for i = 0 to 7 do
    Bytes.set buf
      (padded_len - 1 - i)
      (Char.chr
         (Int64.to_int
            (Int64.logand (Int64.shift_right_logical bit_len (8 * i)) 0xffL)))
  done;
  let rotr x n =
    Int32.logor (Int32.shift_right_logical x n) (Int32.shift_left x (32 - n))
  in
  let w = Array.make 64 0l in
  for chunk = 0 to padded_len / 64 - 1 do
    for i = 0 to 15 do
      let o = (chunk * 64) + (i * 4) in
      w.(i) <-
        Int32.logor
          (Int32.shift_left (Int32.of_int (Char.code (Bytes.get buf o))) 24)
          (Int32.logor
             (Int32.shift_left
                (Int32.of_int (Char.code (Bytes.get buf (o + 1))))
                16)
             (Int32.logor
                (Int32.shift_left
                   (Int32.of_int (Char.code (Bytes.get buf (o + 2))))
                   8)
                (Int32.of_int (Char.code (Bytes.get buf (o + 3))))))
    done;
    for i = 16 to 63 do
      let s0 =
        Int32.logxor (rotr w.(i - 15) 7)
          (Int32.logxor (rotr w.(i - 15) 18)
             (Int32.shift_right_logical w.(i - 15) 3))
      in
      let s1 =
        Int32.logxor (rotr w.(i - 2) 17)
          (Int32.logxor (rotr w.(i - 2) 19)
             (Int32.shift_right_logical w.(i - 2) 10))
      in
      w.(i) <-
        Int32.add w.(i - 16)
          (Int32.add s0 (Int32.add w.(i - 7) s1))
    done;
    let a = ref h.(0) and b = ref h.(1) and c = ref h.(2) and d = ref h.(3) in
    let e = ref h.(4) and f = ref h.(5) and g = ref h.(6) and hh = ref h.(7) in
    for i = 0 to 63 do
      let s1 =
        Int32.logxor (rotr !e 6) (Int32.logxor (rotr !e 11) (rotr !e 25))
      in
      let ch =
        Int32.logxor (Int32.logand !e !f)
          (Int32.logand (Int32.lognot !e) !g)
      in
      let temp1 =
        Int32.add !hh
          (Int32.add s1 (Int32.add ch (Int32.add k.(i) w.(i))))
      in
      let s0 =
        Int32.logxor (rotr !a 2) (Int32.logxor (rotr !a 13) (rotr !a 22))
      in
      let maj =
        Int32.logxor (Int32.logand !a !b)
          (Int32.logxor (Int32.logand !a !c) (Int32.logand !b !c))
      in
      let temp2 = Int32.add s0 maj in
      hh := !g;
      g := !f;
      f := !e;
      e := Int32.add !d temp1;
      d := !c;
      c := !b;
      b := !a;
      a := Int32.add temp1 temp2
    done;
    h.(0) <- Int32.add h.(0) !a;
    h.(1) <- Int32.add h.(1) !b;
    h.(2) <- Int32.add h.(2) !c;
    h.(3) <- Int32.add h.(3) !d;
    h.(4) <- Int32.add h.(4) !e;
    h.(5) <- Int32.add h.(5) !f;
    h.(6) <- Int32.add h.(6) !g;
    h.(7) <- Int32.add h.(7) !hh
  done;
  let hex = Buffer.create 64 in
  Array.iter (fun x -> Buffer.add_string hex (Printf.sprintf "%08lx" x)) h;
  Buffer.contents hex

let hex_to_bytes hex =
  let buf = Buffer.create (String.length hex / 2) in
  for i = 0 to String.length hex / 2 - 1 do
    Buffer.add_char buf
      (Char.chr (int_of_string ("0x" ^ String.sub hex (i * 2) 2)))
  done;
  Buffer.contents buf

(* base64url without padding (PKCE S256 challenge encoding);
   standard base64 shape carried from ococ lib/websocket.ml via
   codex_transport.base64_encode. *)
let base64url_encode data =
  Codex_transport.base64_encode data
  |> String.map (function '+' -> '-' | '/' -> '_' | c -> c)
  |> fun s ->
  let rec strip i =
    if i > 0 && s.[i - 1] = '=' then strip (i - 1) else String.sub s 0 i
  in
  strip (String.length s)

let pkce_challenge verifier =
  base64url_encode (hex_to_bytes (sha256_hex verifier))
