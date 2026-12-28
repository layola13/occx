(* Feedback-archive CLI-side semantics, plugin-bundle
   materialization CLI-entry semantics, and the remaining
   subcommand long tail (round 6, T3 cli).  Pure decision /
   classification / wording layer transcribed 1:1 from upstream
   52baeae; live bodies (ZIP/tar/gzip codecs, HTTP download, Sentry
   upload, RSA verify, filesystem mutation, OTEL provider) enter as
   classified inputs owned by the integrator / owning tracks.
   Nothing here is run live (hard rule to 2026-12-24 07:36 CST).

   Upstream modules transcribed:
   - feedback/src/lib.rs (CodexFeedback ring/tags/snapshot,
     FeedbackAttachment(Path) read rules, FeedbackRollouts,
     FeedbackUploadOptions, save_feedback / upload_feedback order,
     feedback_event title/level/fingerprint, upload_tags merge,
     feedback_attachments partition/order, display_classification,
     attachment filename constants, size budgets; the Sentry DSN
     value is a credential-shaped constant, deliberately not
     transcribed, as in codex_cli_effect_decisions.ml)
   - feedback/src/archive.rs (atomic local ZIP export: Limits,
     BudgetWriter, Role append rules, manifest, entry naming,
     persist_noclobber publication) + archive_tests.rs cases
   - feedback/src/rollout_archive.rs (rollouts.tar.gz upload
     archive, append_rollout naming/dedupe, envelope framing,
     retry-without-images, individual-attachment fallback)
   - feedback/src/feedback_diagnostics.rs (proxy-env diagnostics;
     values are reported VERBATIM upstream, no redaction)
   - feedback/src/daemon_logs.rs (bounded updater log tails)
   - feedback/src/guardian.rs (auto-review-failures attachment)
   - feedback/src/upload.rs, report_upload.rs: already in
     codex_cli_effect_decisions.ml, only cross-referenced here
   - app-server/src/request_processors/feedback_processor.rs
     (feedback/save + feedback/upload entry guards/wording as seen
     from the CLI side; processor body is appserver-track owned)
   - app-server/src/request_processors/feedback_doctor_report.rs
     (doctor --json --feedback subprocess contract + tags)
   - app-server-protocol/src/protocol/common.rs (feedback/upload,
     feedback/save wire names)
   - tui/src/app/feedback_upload.rs (LocalZip destination, staging,
     codex-diagnostics-<ts>-<suffix>.zip naming, error wording;
     TUI rendering itself is tui-track owned)
   - cli/src/main.rs (Subcommand inventory/hide/alias/cfg gates,
     plugin dispatch + reject_remote_mode_for_subcommand,
     prepend_config_flags order; no `codex feedback` subcommand
     exists upstream)
   - cli/src/plugin_cmd.rs (PluginCli/Add/List/Marketplace/Remove,
     run_plugin_add remote arm + with_archive_verification_
     telemetry wrapping, parse_plugin_selection)
   - core-plugin-common/src/plugin_id.rs (PluginId::parse/new,
     validate_plugin_segment) and installed.rs
     (MAX_REMOTE_PLUGIN_ID_BYTES, validate_plugin_version_segment)
   - plugin-materialization/src/remote_bundle.rs
     (validate_remote_plugin_bundle, download limits/error body,
     stage/install/checkout, manifest overwrites),
     plugin_bundle_archive.rs (pack/unpack tar.gz guards),
     error_subtype.rs (http_status_sub_error_type)
   - plugin-archive-verification/src/archive_verification.rs
     (signing metadata shape, verify order, failure taxonomy,
     telemetry events), cli_telemetry.rs
     (with_archive_verification_telemetry), install_telemetry.rs
     (PluginInstallTelemetry fields)

   Reuse (iron rule, ococ first): checked ococ lib/cli.ml (opencode
   session/flag semantics), lib/json.ml (opencode JSON shapes),
   lib/blob_store.ml and sqrequest/ (Bun-shaped gateway transport)
   -- none carries codex feedback/plugin wording or archive
   layout, so per lion's criterion nothing is carried verbatim
   from ococ.  In-library reuse instead: size budgets and upload
   classification from Codex_cli_effect_decisions, doctor detail redaction
   from Codex_doctor.redact_detail, exit classes from
   Codex_cli_subcommand_logic.  New-write share: 100% of this file. *)

(* ============================================================ *)
(* 1. Feedback command surface: there is no CLI subcommand       *)
(* ============================================================ *)

(* cli/src/main.rs Subcommand has no Feedback variant at 52baeae:
   `codex feedback ...` is a clap unknown-subcommand error (exit 2)
   on every platform.  The archive is reached only through the
   entries below. *)
let feedback_cli_subcommand_exists = false

type feedback_entry =
  | Feedback_tui_local_zip (* tui FeedbackDestination::LocalZip *)
  | Feedback_tui_upload (* tui FeedbackDestination::OpenAi *)
  | Feedback_rpc_save (* app-server feedback/save *)
  | Feedback_rpc_upload (* app-server feedback/upload *)
  | Feedback_doctor_subprocess (* codex doctor --json --feedback *)

let feedback_entry_wire_name = function
  | Feedback_tui_local_zip | Feedback_rpc_save -> "feedback/save"
  | Feedback_tui_upload | Feedback_rpc_upload -> "feedback/upload"
  | Feedback_doctor_subprocess -> "doctor --json --feedback"

(* app-server-protocol common.rs client-request table. *)
let feedback_upload_rpc = "feedback/upload"
let feedback_save_rpc = "feedback/save"

(* feedback_processor.rs entry guards, in upstream order.  Upload:
   config gate first.  Save: NO feedback_enabled check (local save
   stays available), absolute-path check, then AbsolutePathBuf
   conversion.  Both then share feedback_response (semaphore,
   thread-id parse, ...; body owned by appserver track). *)
let feedback_upload_disabled_message =
  "sending feedback is disabled by configuration"

let feedback_save_relative_path_message =
  "feedback savePath must be an absolute host path"

let feedback_save_invalid_path_message err =
  Printf.sprintf "invalid feedback savePath: %s" err

let feedback_invalid_thread_id_message err =
  Printf.sprintf "invalid thread id: %s" err

let feedback_max_concurrent_uploads = 3

let feedback_overloaded_message =
  "Three feedback uploads are already in progress; try again after one \
   finishes"

(* feedback_save response shape: savedPath (LegacyAppPathString of
   the absolute save path), threadId, promptHash.  feedback/upload
   response: threadId, promptHash. *)
let feedback_save_response_fields = [ "savedPath"; "threadId"; "promptHash" ]
let feedback_upload_response_fields = [ "threadId"; "promptHash" ]

(* tui/src/app/feedback_upload.rs staging + LocalZip naming. *)
let feedback_tui_max_client_log_bytes = 1024 * 1024
let feedback_tui_dir_name = "feedback"
let feedback_tui_staging_prefix = "tui-feedback-"
let feedback_tui_client_logs_name = "client-logs.txt"
let feedback_tui_logs_name = "tui-logs.txt"

(* codex-diagnostics-%Y-%m-%dT%H-%M-%SZ-<first uuid field, %08x>.zip
   under $CODEX_HOME/feedback/. *)
let feedback_zip_filename ~timestamp ~suffix =
  Printf.sprintf "codex-diagnostics-%s-%08x.zip" timestamp suffix

let feedback_tui_request_id ~save id =
  Printf.sprintf "feedback-%s-%s" (if save then "save" else "upload") id

let feedback_tui_no_codex_home_staging_message =
  "App server did not report $CODEX_HOME; cannot stage feedback logs"

let feedback_tui_no_codex_home_save_message =
  "The app server did not report its Codex home directory"

let feedback_tui_create_dir_context dir =
  Printf.sprintf "Could not create the feedback directory at %s" dir

let feedback_tui_method_unsupported_message =
  "Update the Codex server to save a feedback ZIP"

let feedback_tui_upload_context = "Failed to upload feedback"
let feedback_tui_save_context = "Failed to save feedback ZIP"

(* Staged-log failure is non-fatal: warn, append this to reason
   (get_or_insert ""), continue without client logs.  A failed
   tui-logs.txt write only drops that file, and on LocalZip the
   partial file is removed so it cannot eat the save budget. *)
let feedback_tui_staging_omitted_note =
  "\n\nTUI client logs were omitted because they could not be staged on \
   the app-server."

(* Client log tail: keep only the last MAX_CLIENT_LOG_SIZE bytes
   (base64 headroom under the 16 MiB fs/writeFile frame limit). *)
let feedback_client_log_tail bytes =
  let n = String.length bytes in
  if n <= feedback_tui_max_client_log_bytes then bytes
  else String.sub bytes (n - feedback_tui_max_client_log_bytes)
         feedback_tui_max_client_log_bytes

(* ============================================================ *)
(* 2. Feedback budgets, filenames, event shape (feedback/lib.rs) *)
(* ============================================================ *)

let feedback_default_ring_bytes = 4 * 1024 * 1024 (* DEFAULT_MAX_BYTES *)
let feedback_max_attachment_bytes = 64 * 1024 * 1024
let feedback_max_attachments_bytes = 126 * 1024 * 1024

(* Reused, not redefined: MAX_DECODED_UPLOAD_BYTES / MAX_EVENT_BYTES
   already transcribed in codex_cli_effect_decisions.ml. *)
let feedback_max_decoded_upload_bytes =
  Codex_cli_effect_decisions.feedback_max_decoded_upload_bytes

let feedback_max_event_bytes = Codex_cli_effect_decisions.feedback_max_event_bytes
let feedback_upload_timeout_secs = 300
let feedback_max_tags = 512
let feedback_tags_target = "feedback_tags"

let doctor_report_attachment_filename = "codex-doctor-report.json"
let codex_apps_tools_cache_attachment_filename = "codex-apps-tools-cache.json"

let codex_app_directory_cache_attachment_filename =
  "codex-app-directory-cache.json"

let guardian_message_board_attachment_filename = "guardian-message-board.json"
let windows_sandbox_log_attachment_filename = "windows-sandbox.log"
let rollout_content_type = "application/jsonl"
let rollout_image_omissions_filename = "omitted-rollout-images.txt"
let feedback_diagnostics_attachment_filename =
  "codex-connectivity-diagnostics.txt"

let feedback_log_attachment_filename = "codex-logs.log"
let guardian_failures_attachment_filename = "auto-review-failures.jsonl"
let feedback_extra_log_fallback_filename = "extra-log.log"

(* ROLLOUT_IMAGES_FILENAME re-exports codex_rollout::IMAGE_DB_FILENAME
   (protocol-track constant); classified here, not guessed. *)
let rollout_images_filename_is_rollout_crate_constant = true

(* RingBuffer::push_bytes: empty push is a no-op; a chunk >=
   capacity keeps only its trailing capacity bytes; otherwise the
   oldest bytes are evicted so the tail fits.  snapshot_bytes is
   oldest-to-newest.  Pure model on strings. *)
let feedback_ring_push ~capacity current chunk =
  if chunk = "" then current
  else if String.length chunk >= capacity then
    String.sub chunk (String.length chunk - capacity) capacity
  else
    let keep = capacity - String.length chunk in
    let cur =
      if String.length current <= keep then current
      else String.sub current (String.length current - keep) keep
    in
    cur ^ chunk

(* logger_layer filter table (Targets, default TRACE): diagnostics
   are captured independently of RUST_LOG; payload-bearing and
   credential-bearing targets are capped or off.  fmt layer:
   SystemTime timer, no ANSI, no target. *)
type feedback_log_level = Level_off | Level_error | Level_warn | Level_info
  | Level_debug | Level_trace

let feedback_logger_default_level = Level_trace

let feedback_logger_target_levels =
  [
    ("codex_protocol::hooks timing target (HOOK_TIMING_TARGET)", Level_off);
    ("codex_otel.log_only", Level_off);
    ("codex_http_client::transport", Level_debug);
    ("codex_api::sse", Level_debug);
    ("rmcp::transport::auth", Level_info);
    ("tungstenite", Level_debug);
    ("codex_api::responses_websocket_timing", Level_off);
    ("codex_core::post_sampling_token_estimate", Level_off);
  ]

(* metadata_layer: only target feedback_tags, TRACE.  on_event
   re-checks the target, expands a tags_json field (JSON object of
   string->string; parse failure silently ignored, other fields
   still kept), drops empty tag sets, and caps the store at
   MAX_FEEDBACK_TAGS distinct keys (existing keys always update). *)
let feedback_metadata_accept ~target ~tag_count ~key_is_new =
  target = feedback_tags_target
  && not (tag_count >= feedback_max_tags && key_is_new)

(* FeedbackTagsVisitor: i64/u64/bool/f64/str record via Display,
   debug via Debug ({value:?}, so strings arrive quoted). *)
type feedback_tag_value_kind = Tag_display | Tag_debug

(* snapshot(): thread_id is the session id string, or
   "no-active-thread-<new ThreadId>" when there is no session.
   refresh_logs replaces bytes only, preserving tags/thread. *)
let feedback_snapshot_thread_id ~session_id ~new_id =
  match session_id with
  | Some id -> id
  | None -> "no-active-thread-" ^ new_id

(* feedback_event level + display_classification. *)
let feedback_event_is_error_level = function
  | "bug" | "bad_result" | "safety_check" -> true
  | _ -> false

let display_classification = function
  | "bug" -> "Bug"
  | "bad_result" -> "Bad result"
  | "good_result" -> "Good result"
  | "safety_check" -> "Safety check"
  | _ -> "Other"

(* Title: trimmed non-empty feedback_title tag wins verbatim and
   forces fingerprint = [event_id] (a shared title must not merge
   reports); otherwise "[<Display>]: Codex session <thread_id>".
   message = title; reason, when present, becomes the sole
   exception {ty = title, value = reason}. *)
let feedback_event_title ~classification ~thread_id ~custom_title =
  match custom_title with
  | Some title ->
      let trimmed = String.trim title in
      if trimmed <> "" then (trimmed, true)
      else
        ( Printf.sprintf "[%s]: Codex session %s"
            (display_classification classification) thread_id,
          false )
  | None ->
      ( Printf.sprintf "[%s]: Codex session %s"
          (display_classification classification) thread_id,
        false )

(* upload_tags: base thread_id/classification/cli_version, then
   session_source and reason preview when present; client tags then
   snapshot tags merge vacant-only, reserved keys always skipped
   (so caller/snapshot can never override the base five).  Reason
   preview: first 200 chars, CR/LF flattened to spaces (Sentry tag
   limits); full reason stays in the exception body. *)
let feedback_reserved_tag_keys =
  [ "thread_id"; "classification"; "cli_version"; "session_source"; "reason" ]

let utf8_take_chars n s =
  let len = String.length s in
  let rec go i count =
    if i >= len || count = n then String.sub s 0 i
    else
      let step =
        let c = Char.code s.[i] in
        if c < 0x80 then 1
        else if c < 0xe0 then 2
        else if c < 0xf0 then 3
        else 4
      in
      go (min len (i + step)) (count + 1)
  in
  go 0 0

let feedback_reason_tag_preview reason =
  utf8_take_chars 200 reason
  |> String.map (fun c -> if c = '\r' || c = '\n' then ' ' else c)

let feedback_merge_tags ~base ~client_tags ~snapshot_tags =
  let insert tags (k, v) =
    if List.mem k feedback_reserved_tag_keys || List.mem_assoc k tags then tags
    else tags @ [ (k, v) ]
  in
  List.fold_left insert (List.fold_left insert base client_tags) snapshot_tags

(* FeedbackRequestTags -> snapshot defaults: missing strings become
   "", missing bool/u16 become "" via Display of the value when
   present.  Auth-env variant adds presence booleans only; the
   provider env-key NAME is bucketed upstream (arbitrary config
   text), never the key value.  Field order below is the tracing
   field order. *)
let feedback_request_tag_fields =
  [
    "endpoint"; "auth_header_attached"; "auth_header_name"; "auth_mode";
    "auth_retry_after_unauthorized"; "auth_recovery_mode";
    "auth_recovery_phase"; "auth_connection_reused"; "auth_request_id";
    "auth_cf_ray"; "auth_error"; "auth_error_code";
    "auth_recovery_followup_success"; "auth_recovery_followup_status";
  ]

let feedback_request_auth_env_fields =
  [
    "auth_env_openai_api_key_present"; "auth_env_codex_api_key_present";
    "auth_env_codex_api_key_enabled"; "auth_env_provider_key_name";
    "auth_env_provider_key_present";
    "auth_env_refresh_token_url_override_present";
  ]

(* ============================================================ *)
(* 3. Attachment read rules (FeedbackAttachmentPath)             *)
(* ============================================================ *)

type feedback_attachment = {
  filename : string;
  content_type : string option;
  buffer_len : int;
}

(* read_attachment_bytes decision order.  Inputs are classified
   filesystem facts; [decoded] is codex_rollout::read_rollout_prefix
   (protocol track) with limit max_bytes+1.
   - rollout path (known or id-recognised): decoded prefix; missing/
     nonregular -> skip (error log, Ok None); decode error may fall
     back to the raw .jsonl.zst sibling (see below), else propagate.
   - plain path: metadata error propagates; nonregular -> skip;
     metadata len > max -> skip; read take(max+1) so growth past
     the limit is detected, then len > max -> skip.
   Skips are never errors at this layer; callers decide. *)
type feedback_read_outcome =
  | Read_attachment of feedback_attachment
  | Read_skipped of string (* tracing::error! wording *)
  | Read_propagate_error

let feedback_read_skip_rollout_missing =
  "feedback attachment skipped: rollout is missing or not a regular file"

let feedback_read_skip_not_regular =
  "feedback attachment skipped: not a regular file"

let feedback_read_skip_size = "feedback attachment skipped: size limit exceeded"

let feedback_read_skip_decoded_size =
  "feedback attachment skipped: decoded size limit exceeded"

(* undecodable_rollout_path: only for a recognised rollout whose
   plain sibling does NOT exist, on a non-OS decode error of kind
   UnexpectedEof / InvalidData / Other; result is plain path with
   extension replaced by jsonl.zst, and the attachment filename
   gains a .zst suffix if it lacks one. *)
type io_error_kind =
  | Io_unexpected_eof
  | Io_invalid_data
  | Io_other
  | Io_not_found
  | Io_file_too_large
  | Io_other_kind

let feedback_undecodable_raw_fallback ~is_recognised_rollout ~has_os_error
    ~kind ~plain_exists =
  is_recognised_rollout && (not has_os_error)
  && (match kind with Io_unexpected_eof | Io_invalid_data | Io_other -> true
      | _ -> false)
  && not plain_exists

(* read_rollout_attachment custom-archive rule: an explicitly
   selected .zst file that is NOT a recognised rollout keeps its
   exact compressed bytes when decoding fails or yields nothing. *)
let feedback_custom_zst_preserved ~extension_is_zst ~is_recognised_rollout
    ~decoded_some =
  extension_is_zst && (not is_recognised_rollout) && not decoded_some

(* Filename: override wins; else basename of the plain rollout path
   (rollouts) or the attachment path; no basename -> extra-log.log.
   Content type: known non-raw rollout -> application/jsonl; .jsonl
   extension (case-insensitive) -> text/plain; else mime_guess
   first-or-octet-stream essence.  Table below covers the feedback
   attachment extensions; unknown extensions are octet-stream. *)
let feedback_attachment_filename ~override_name ~basename =
  match override_name with
  | Some name -> name
  | None -> (
      match basename with
      | Some name -> name
      | None -> feedback_extra_log_fallback_filename)

let feedback_raw_rollout_filename ~raw_rollout filename =
  if raw_rollout && not (Filename.check_suffix filename ".zst") then
    filename ^ ".zst"
  else filename

let feedback_content_type ~known_rollout ~raw_rollout filename =
  let ext =
    match String.rindex_opt filename '.' with
    | Some i ->
        String.lowercase_ascii
          (String.sub filename (i + 1) (String.length filename - i - 1))
    | None -> ""
  in
  if known_rollout && not raw_rollout then rollout_content_type
  else if ext = "jsonl" then "text/plain"
  else
    match ext with
    | "json" -> "application/json"
    | "txt" | "log" -> "text/plain"
    | "gz" -> "application/gzip"
    | "zip" -> "application/zip"
    | "png" -> "image/png"
    | "jpg" | "jpeg" -> "image/jpeg"
    | "gif" -> "image/gif"
    | "webp" -> "image/webp"
    | "html" -> "text/html"
    | "md" -> "text/markdown"
    | _ -> "application/octet-stream"

(* ============================================================ *)
(* 4. Local archive save (feedback/src/archive.rs)               *)
(* ============================================================ *)

(* Limits::default: max_bytes = MAX_DECODED_UPLOAD_BYTES (200 MiB,
   bounds UNCOMPRESSED entry contents + manifest, checked before
   each chunk write), max_attachments = 128. *)
type feedback_archive_limits = { max_bytes : int; max_attachments : int }

let feedback_archive_default_limits =
  { max_bytes = feedback_max_decoded_upload_bytes; max_attachments = 128 }

(* save() guard order + wording.  Path must be absolute, must not
   exist, must have a parent; the ZIP is written to a NamedTempFile
   in the parent directory, fsynced, then persist_noclobber (atomic
   same-directory publication, never replaces).  Any failure drops
   the temp file: no partial archive is ever published and the
   destination directory is left clean (archive_tests). *)
let feedback_save_path_not_absolute = "feedback save path must be absolute"
let feedback_save_path_exists = "feedback save path already exists"
let feedback_save_path_no_parent = "feedback save path has no parent"

let feedback_save_guard ~is_absolute ~exists ~has_parent =
  if not is_absolute then Error feedback_save_path_not_absolute
  else if exists then Error feedback_save_path_exists
  else if not has_parent then Error feedback_save_path_no_parent
  else Ok ()

(* BudgetWriter: checked_sub before writing; on overflow the chunk
   is NOT written and the error is io FileTooLarge with the
   caller's limit_error.  ZIP writer uses the archive wording;
   rollout gzip stream uses the compressed wording (section 6). *)
let feedback_archive_limit_error =
  "feedback archive exceeds the uncompressed size limit"

let feedback_rollout_archive_limit_error =
  "compressed rollout archive exceeds the size limit"

let budget_write ~remaining ~limit_error chunk_len =
  if chunk_len > remaining then Error (Io_file_too_large, limit_error)
  else Ok (remaining - chunk_len)

(* Entry layout, in write order:
     report.json                      (the feedback event JSON)
     attachments/0000/<basename>      (required, then selected
     attachments/0001/<basename>       rollouts, then optional
     ...                               images, then omissions)
     manifest.json                    (always last)
   Every entry: SimpleFileOptions deflated + large_file(true).
   Numbered directories keep duplicate basenames without unsafe
   ZIP paths. *)
let feedback_archive_report_entry = "report.json"
let feedback_archive_manifest_entry = "manifest.json"
let feedback_archive_compression = "deflated"
let feedback_archive_large_file = true

(* Basename: last '/'- or '\'-separated component; empty, "." or
   ".." fall back to "attachment". *)
let feedback_archive_basename filename =
  let parts =
    String.split_on_char '/' filename
    |> List.concat_map (String.split_on_char '\\')
  in
  match List.rev parts with
  | last :: _ when last <> "" && last <> "." && last <> ".." -> last
  | _ -> "attachment"

let feedback_archive_entry_name ~index ~filename =
  Printf.sprintf "attachments/%04d/%s" index
    (feedback_archive_basename filename)

(* Manifest entry JSON object, key order as written upstream:
   {"entry":..., "filename":<original, unsanitised>,
    "contentType":<string|null>} plus, on the images entry when
   omissions exist, "imageOmissions":"Some rollout images were
   omitted." -- a short explanation reserved even when the full
   omissions note cannot fit by count or bytes.  Manifest is a
   compact JSON array (serde_json::to_writer). *)
let json_escape s =
  let buf = Buffer.create (String.length s + 2) in
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string buf "\\\""
      | '\\' -> Buffer.add_string buf "\\\\"
      | '\n' -> Buffer.add_string buf "\\n"
      | '\r' -> Buffer.add_string buf "\\r"
      | '\t' -> Buffer.add_string buf "\\t"
      | c when Char.code c < 0x20 ->
          Buffer.add_string buf (Printf.sprintf "\\u%04x" (Char.code c))
      | c -> Buffer.add_char buf c)
    s;
  Buffer.contents buf

type feedback_manifest_entry = {
  entry : string;
  filename : string;
  content_type : string option;
  image_omissions_note : bool;
}

let feedback_image_omissions_note = "Some rollout images were omitted."

let feedback_manifest_entry_json e =
  Printf.sprintf "{\"entry\":\"%s\",\"filename\":\"%s\",\"contentType\":%s%s}"
    (json_escape e.entry) (json_escape e.filename)
    (match e.content_type with
     | Some ct -> Printf.sprintf "\"%s\"" (json_escape ct)
     | None -> "null")
    (if e.image_omissions_note then
       Printf.sprintf ",\"imageOmissions\":\"%s\""
         feedback_image_omissions_note
     else "")

let feedback_manifest_json entries =
  "[" ^ String.concat "," (List.map feedback_manifest_entry_json entries) ^ "]"

(* Role append decision (archive.rs append closure), in order:
   1. optional (images/omissions) at index == max_attachments:
      silently not appended, Ok(false) -- before reading anything.
   2. index >= max_attachments: hard error (required overflow, or
      optional past the cap); wording below.
   3. path inputs are read with the REMAINING budget; read error
      and missing/nonregular/oversize are hard errors with the
      two contexts below (selected files are required: preserve
      the selected rollout or fail without publishing).
   4. manifest entry is pushed (with imageOmissions note for the
      images role when omissions exist) BEFORE the optional fit
      check, so the check prices the manifest including this entry.
   5. optional and buffer_len + manifest_json_len > remaining:
      pop the manifest entry, Ok(false).
   6. otherwise write entry + buffer through the budget writer;
      overflow there is the FileTooLarge limit error. *)
type feedback_archive_role = Role_required | Role_images | Role_omissions

let feedback_archive_count_limit_error =
  "feedback archive exceeds the attachment count limit"

let feedback_archive_read_context path =
  Printf.sprintf "failed to read selected attachment %s" path

let feedback_archive_missing_context path =
  Printf.sprintf
    "selected attachment %s is missing, nonregular, or exceeds the \
     remaining decoded size limit"
    path

type feedback_append_decision =
  | Append_written
  | Append_omitted_optional (* Ok(false): caller may substitute *)
  | Append_error of string

let feedback_append_decision ~role ~index ~limits ~remaining ~buffer_len
    ~manifest_len_with_entry =
  let optional = role <> Role_required in
  if optional && index = limits.max_attachments then Append_omitted_optional
  else if index >= limits.max_attachments then
    Append_error feedback_archive_count_limit_error
  else if optional && buffer_len + manifest_len_with_entry > remaining then
    Append_omitted_optional
  else Append_written

(* Images that do not fit are replaced by a fresh omissions note
   (discarding any previous omissions attachment) and a warn;
   the omissions append itself is optional and may still be
   omitted silently.  Required appends propagate errors. *)
let feedback_images_omitted_warn =
  "feedback archive limit reached; omitting rollout images"

let feedback_images_omitted_attachment : feedback_attachment =
  {
    filename = rollout_image_omissions_filename;
    content_type = Some "text/plain";
    buffer_len =
      String.length "All images omitted: feedback archive limit reached.";
  }

let feedback_images_omitted_body =
  "All images omitted: feedback archive limit reached."

(* save_feedback (lib.rs) assembly order for the ZIP:
   report event JSON (<= MAX_EVENT_BYTES, else the size error,
   before any file is created), then required inputs in order:
   logs (only include_logs; logs_override wins over ring bytes),
   extra_attachments, diagnostics text (only include_logs and
   non-empty), extra_attachment_paths (read lazily, required),
   selected rollouts (required); then optional images, optional
   omissions.  Consent gating is the caller's job: include_logs /
   attachments are only passed after consent. *)
let feedback_event_too_large_error = "feedback event exceeds the size limit"

let feedback_save_event_guard report_len =
  if report_len <= feedback_max_event_bytes then Ok ()
  else Error feedback_event_too_large_error

type feedback_save_input_kind =
  | Save_logs
  | Save_extra_attachment
  | Save_diagnostics
  | Save_extra_path
  | Save_selected_rollout
  | Save_images
  | Save_omissions

let feedback_save_input_order ~include_logs ~has_diagnostics ~has_images
    ~has_omissions =
  (if include_logs then [ Save_logs ] else [])
  @ [ Save_extra_attachment ]
  @ (if include_logs && has_diagnostics then [ Save_diagnostics ] else [])
  @ [ Save_extra_path; Save_selected_rollout ]
  @ (if has_images then [ Save_images ] else [])
  @ if has_omissions then [ Save_omissions ] else []

(* Upload assembly order differs (feedback_attachments): logs,
   extra, diagnostics, rollout archive (or individual fallback),
   then non-rollout diagnostic paths.  extra_attachment_paths are
   partitioned by rollout_id_from_path; has_rollouts counts
   selected/images/omissions/rollout_paths.  Diagnostic-path read
   failure context below; the event is accepted (on_accepted)
   before any attachment is read or sent. *)
let feedback_upload_attachment_context =
  "feedback attachment is not a regular file or exceeds the size limit"

type feedback_upload_input_kind =
  | Upload_logs
  | Upload_extra_attachment
  | Upload_diagnostics
  | Upload_rollout_archive
  | Upload_diagnostic_path

let feedback_upload_input_order ~include_logs ~has_diagnostics ~has_rollouts =
  (if include_logs then [ Upload_logs ] else [])
  @ [ Upload_extra_attachment ]
  @ (if include_logs && has_diagnostics then [ Upload_diagnostics ] else [])
  @ (if has_rollouts then [ Upload_rollout_archive ] else [])
  @ [ Upload_diagnostic_path ]

(* Upload completion semantics (upload_feedback_with_dsn; transport
   classification itself is in codex_cli_effect_decisions.ml): event first,
   status must be success ("Sentry rejected feedback upload with
   HTTP status {status}"), on_accepted(report_id) fires before
   attachments; each attachment failure is logged and the rest
   still attempted; rate-limit/deadline skips the remainder;
   final error iff any attachment failed/skipped.  Success means
   HTTP acceptance, not durable storage. *)
let feedback_upload_rejected_message status =
  Printf.sprintf "Sentry rejected feedback upload with HTTP status %s" status

let feedback_attachment_rejected_message = "Sentry rejected attachment"

let feedback_partial_upload_error =
  "feedback report was accepted, but some attachments failed to upload"

let feedback_remaining_skipped_log = "remaining feedback attachments skipped"

let feedback_remaining_skipped_reading_log =
  "remaining feedback attachments skipped: upload deadline reached while \
   reading attachment"

let feedback_invalid_dsn_context err = Printf.sprintf "invalid DSN: %s" err

let feedback_event_serialize_context = "failed to serialize feedback event"

(* ============================================================ *)
(* 5. Diagnostics + daemon logs + guardian (redaction rules)     *)
(* ============================================================ *)

(* feedback_diagnostics.rs: proxy env vars are reported with RAW
   values verbatim -- deliberately no redaction at this layer
   (collect_from_pairs_reports_raw_values test).  Order is the
   PROXY_ENV_VARS table order, not env order; absent vars skipped;
   empty/whitespace values preserved.  Attachment only when
   include_logs and at least one var is set. *)
let feedback_proxy_env_vars =
  [ "HTTP_PROXY"; "http_proxy"; "HTTPS_PROXY"; "https_proxy"; "ALL_PROXY";
    "all_proxy" ]

let feedback_proxy_headline =
  "Proxy environment variables are set and may affect connectivity."

let feedback_diagnostics_text env =
  let details =
    List.filter_map
      (fun key ->
        match List.assoc_opt key env with
        | Some value -> Some (Printf.sprintf "%s = %s" key value)
        | None -> None)
      feedback_proxy_env_vars
  in
  match details with
  | [] -> None
  | _ ->
      Some
        (String.concat "\n"
           (("Connectivity diagnostics" :: "" :: ("- " ^ feedback_proxy_headline)
             :: List.map (fun d -> "  - " ^ d) details)))

(* daemon_logs.rs: at most two 256 KiB tails (current, .previous)
   from $CODEX_HOME/app-server-daemon; per suffix the first
   non-empty of daemon-updater.stderr.log then the legacy
   app-server-updater.stderr.log wins (legacy is a fallback, not
   an extra attachment).  Symlinks/nonregular rejected via
   symlink_metadata before open and re-checked after open;
   NotFound and empty are silent; other read errors warn+skip.
   Call only after log consent, on a blocking worker. *)
let feedback_daemon_log_max_bytes = 256 * 1024
let feedback_daemon_log_dir = "app-server-daemon"

let feedback_daemon_log_names =
  [ "daemon-updater.stderr.log"; "app-server-updater.stderr.log" ]

let feedback_daemon_log_suffixes = [ ""; ".previous" ]

let feedback_daemon_log_warn =
  "failed to read daemon feedback log; skipping attachment"

(* guardian.rs: bounded in-memory review-failure records (caps are
   codex_state constants, state-track owned) rendered as
   auto-review-failures.jsonl; persistence wait is capped. *)
let feedback_guardian_persist_timeout_ms = 250

(* Redaction that DOES apply on the feedback path:
   - doctor JSON report details go through doctor/output.rs
     redaction (already transcribed; reused here unchanged).
   - editor/pager env values collapse to "set" in JSON output
     (arbitrary arguments / inline assignments must not ride the
     feedback attachment); human output keeps full values.
   - transport errors are re-rendered without the URL (credential-
     bearing URLs must not leak); see format below.
   - plugin bundle download URLs and signing metadata are omitted
     from Debug (section 8). *)
let feedback_doctor_redact_detail = Codex_doctor.redact_detail

let feedback_editor_env_vars =
  [ "EDITOR"; "VISUAL"; "PAGER"; "GIT_PAGER"; "GH_PAGER"; "LESS" ]

let feedback_editor_env_json_value ~name ~value =
  if
    List.mem name feedback_editor_env_vars
    && String.lowercase_ascii (String.trim value) <> "not set"
  then "set"
  else value

let feedback_transport_failed_message ~failure_class ~timeout ~connect
    ~request ~body =
  Printf.sprintf
    "feedback transport failed: class=%s, timeout=%b, connect=%b, \
     request=%b, body=%b"
    failure_class timeout connect request body

(* ============================================================ *)
(* 6. Rollout upload archive (feedback/src/rollout_archive.rs)   *)
(* ============================================================ *)

let rollout_archive_filename = "rollouts.tar.gz"
let rollout_archive_content_type = "application/gzip"
let rollout_archive_tar_mode = 0o600
let rollout_archive_tar_mtime = 0
let rollout_archive_tar_header = "gnu"
let rollout_archive_entry_type = "regular"

(* append_rollout: oversize (> max_bytes) skipped with error log;
   empty / "." / ".." / containing '/', '\' or ':' / duplicate
   filenames are invalid: non-rollout content types are skipped,
   trusted rollouts (application/jsonl) are renamed
   custom-rollout-<n>.jsonl with n starting at the current
   filename count and probing upward.  Tar write context below. *)
let rollout_archive_skip_oversize_log = "rollout skipped: size limit exceeded"

let rollout_archive_skip_invalid_log =
  "rollout skipped: invalid or duplicate archive filename"

let rollout_archive_write_context = "failed to write rollout archive"

let rollout_archive_name_invalid ~filename ~already_present =
  filename = "" || filename = "." || filename = ".."
  || String.exists (fun c -> c = '/' || c = '\\' || c = ':') filename
  || already_present

let rollout_archive_custom_name index =
  Printf.sprintf "custom-rollout-%d.jsonl" index

type rollout_append_decision =
  | Rollout_append_as of string
  | Rollout_skip of string (* error-log wording *)

let rollout_append_decision ~filename ~content_type ~buffer_len ~max_bytes
    ~existing =
  if buffer_len > max_bytes then Rollout_skip rollout_archive_skip_oversize_log
  else if
    rollout_archive_name_invalid ~filename
      ~already_present:(List.mem filename existing)
  then
    if content_type <> Some rollout_content_type then
      Rollout_skip rollout_archive_skip_invalid_log
    else
      let rec probe i =
        let name = rollout_archive_custom_name i in
        if List.mem name existing then probe (i + 1) else name
      in
      Rollout_append_as (probe (List.length existing))
  else Rollout_append_as filename

(* upload_archive: spool tar.gz (flate2 default compression) to a
   tempfile through the budget writer (compressed wording);
   path inputs read with max_bytes, missing/oversize silently
   skipped (reader already logged), read errors logged+skipped;
   buffered selected+images+omissions appended after paths; empty
   filename set -> no archive.  Envelope framing is measured with
   an empty attachment, then archive bytes plus the extra decimal
   digits its length field gains: framing + bytes + ilog10(bytes)
   (0 for empty) must fit max_bytes. *)
let rollout_archive_envelope_limit_error =
  "rollout archive envelope exceeds the size limit"

let rollout_archive_read_skip_log = "failed to read rollout; skipping attachment"

let ilog10 n =
  if n <= 0 then 0
  else
    let rec go acc m = if m < 10 then acc else go (acc + 1) (m / 10) in
    go 0 n

let rollout_archive_envelope_bytes ~framing_len ~archive_len =
  framing_len + archive_len + ilog10 archive_len

let rollout_archive_envelope_fits ~framing_len ~archive_len ~max_bytes =
  rollout_archive_envelope_bytes ~framing_len ~archive_len <= max_bytes

(* upload_rollouts fallback ladder:
   1. archive with images+omissions;
   2. on FileTooLarge only, and only when images or omissions were
      present: warn + retry with selected only;
   3. any remaining archive error: error log + individual
      attachments (buffered selected/images/omissions first, then
      path reads with the upload context).  Non-FileTooLarge errors
      skip step 2. *)
let rollout_archive_retry_warn =
  "retrying rollout archive without optional images"

let rollout_archive_fallback_log =
  "rollout archiving failed; uploading individual attachments"

type rollout_archive_plan =
  | Rollout_archive_ok
  | Rollout_archive_retry_without_optional
  | Rollout_archive_individual_fallback

let rollout_archive_plan ~error_kind ~has_images ~has_omissions =
  match error_kind with
  | None -> Rollout_archive_ok
  | Some Io_file_too_large when has_images || has_omissions ->
      Rollout_archive_retry_without_optional
  | Some _ -> Rollout_archive_individual_fallback

(* ============================================================ *)
(* 7. Doctor feedback report (feedback_doctor_report.rs)         *)
(* ============================================================ *)

(* Subprocess contract: <codex_self_exe|current_exe> --cd
   <workspace> doctor --json --feedback, cwd = codex_home,
   CODEX_HOME env set, stdin null, kill_on_drop, 35 s timeout
   (25 s diagnostic allowance + 8 s filesystem probe + overhead).
   --feedback (hidden) caps each database integrity scan at 1 s.
   Every failure mode skips the attachment with a warn; feedback
   never depends on doctor succeeding.  Exit status of the
   subprocess is NOT checked: stdout JSON from the first '{'
   (trimmed) is what counts; attachment is pretty-printed JSON,
   falling back to the raw slice. *)
let doctor_feedback_timeout_secs = 35
let doctor_feedback_db_scan_budget_secs = 1
let doctor_feedback_max_tag_value_len = 256

let doctor_feedback_argv ~executable ~workspace =
  [ executable; "--cd"; workspace; "doctor"; "--json"; "--feedback" ]

let doctor_feedback_spawn_warn = "failed to run doctor report for feedback; skipping attachment"
let doctor_feedback_timeout_warn = "timed out running doctor report for feedback; skipping attachment"
let doctor_feedback_no_json_warn = "doctor report for feedback did not produce JSON; skipping attachment"
let doctor_feedback_bad_json_warn = "doctor report for feedback was not valid JSON; skipping attachment"

let doctor_feedback_json_slice stdout =
  match String.index_opt stdout '{' with
  | None -> None
  | Some i ->
      Some (String.trim (String.sub stdout i (String.length stdout - i)))

(* Tags: doctor_overall_status (when overallStatus is a string),
   doctor_ok_count / doctor_warning_count / doctor_fail_count
   (always, decimal), doctor_failed_checks / doctor_warning_checks
   (comma-joined ids, only when non-empty; missing id = "unknown";
   unknown statuses count nowhere).  Checks iterate array values
   or object values (both report shapes).  Values truncate to 256
   chars with a "..." suffix.  Caller merges without overriding
   explicit client tags. *)
let utf8_char_count s =
  let n = ref 0 in
  String.iter (fun c -> if Char.code c land 0xc0 <> 0x80 then incr n) s;
  !n

let doctor_feedback_truncate_tag value =
  if utf8_char_count value <= doctor_feedback_max_tag_value_len then value
  else
    utf8_take_chars (doctor_feedback_max_tag_value_len - 3) value ^ "..."

let doctor_feedback_tag_keys =
  [
    "doctor_overall_status"; "doctor_ok_count"; "doctor_warning_count";
    "doctor_fail_count"; "doctor_failed_checks"; "doctor_warning_checks";
  ]

(* ============================================================ *)
(* 8. Plugin bundle CLI entry (cli/src/main.rs + plugin_cmd.rs)  *)
(* ============================================================ *)

(* Dispatch: `codex plugin` rejects --remote mode first
   (reject_remote_mode_for_subcommand "plugin"), root -c overrides
   are prepended to the plugin config overrides, then:
     add    -> run_plugin_add(&overrides, args)
     list   -> run_plugin_list(&overrides, args)
     marketplace -> root+plugin overrides prepended again into
                    marketplace overrides, MarketplaceCli::run
     remove -> run_plugin_remove(&overrides, args)
   Any Err propagates to main: anyhow "Error: ..." + exit 1
   (Codex_cli_subcommand_logic.Exit_anyhow_error).  Success output shapes are
   already transcribed in codex_cli_effect_decisions.ml. *)
let plugin_dispatch_remote_reject_name = "plugin"

type plugin_subcommand = Plugin_add | Plugin_list | Plugin_marketplace
  | Plugin_remove

let plugin_subcommand_name = function
  | Plugin_add -> "add"
  | Plugin_list -> "list"
  | Plugin_marketplace -> "marketplace"
  | Plugin_remove -> "remove"

let plugin_bin_name = "codex plugin"

let plugin_add_after_help =
  "Examples:\n  codex plugin add sample@debug\n  codex plugin add sample \
   --marketplace debug"

let plugin_list_after_help =
  "Examples:\n  codex plugin list\n  codex plugin list --marketplace \
   debug\n  codex plugin list --json\n  codex plugin list --available --json"

let plugin_remove_after_help =
  "Examples:\n  codex plugin remove sample@debug\n  codex plugin remove \
   sample --marketplace debug"

(* parse_plugin_selection + PluginId (core-plugin-common).
   PluginId::parse splits on the LAST '@'; empty halves are the
   invalid-key error; segment errors gain " in `<key>`" suffix.
   Selection table:
     parse ok, no --marketplace      -> parsed id
     parse ok, --marketplace matches -> parsed id
     parse ok, --marketplace differs -> bail (wording below)
     parse err, --marketplace given  -> PluginId::new(plugin, mkt)
                                        (segment errors propagate)
     parse err, no --marketplace     -> bail requires-marketplace *)
let validate_plugin_segment ~kind segment =
  let allow_dots = kind = "plugin name" in
  let contains_sub s sub =
    let n = String.length sub and h = String.length s in
    let rec go i = i + n <= h && (String.sub s i n = sub || go (i + 1)) in
    go 0
  in
  if segment = "" then
    Error (Printf.sprintf "invalid %s: must not be empty" kind)
  else if allow_dots && (segment = "." || segment = "..") then
    Error (Printf.sprintf "invalid %s: path traversal is not allowed" kind)
  else if
    allow_dots
    && (segment.[0] = '.'
       || segment.[String.length segment - 1] = '.'
       || contains_sub segment "..")
  then
    Error
      (Printf.sprintf "invalid %s: dots must separate non-empty name segments"
         kind)
  else if
    not
      (String.for_all
         (fun c ->
           (c >= 'a' && c <= 'z')
           || (c >= 'A' && c <= 'Z')
           || (c >= '0' && c <= '9')
           || c = '-' || c = '_' || (allow_dots && c = '.'))
         segment)
  then
    Error
      (Printf.sprintf "invalid %s: only %s are allowed" kind
         (if allow_dots then "ASCII letters, digits, `.`, `_`, and `-`"
          else "ASCII letters, digits, `_`, and `-`"))
  else Ok ()

type plugin_id = { plugin_name : string; marketplace_name : string }

let plugin_id_key id = id.plugin_name ^ "@" ^ id.marketplace_name

let plugin_id_new ~plugin_name ~marketplace_name =
  match validate_plugin_segment ~kind:"plugin name" plugin_name with
  | Error e -> Error e
  | Ok () -> (
      match validate_plugin_segment ~kind:"marketplace name" marketplace_name with
      | Error e -> Error e
      | Ok () -> Ok { plugin_name; marketplace_name })

let plugin_id_parse key =
  match String.rindex_opt key '@' with
  | None ->
      Error
        (Printf.sprintf "invalid plugin key `%s`; expected <plugin>@<marketplace>"
           key)
  | Some i ->
      let plugin_name = String.sub key 0 i in
      let marketplace_name =
        String.sub key (i + 1) (String.length key - i - 1)
      in
      if plugin_name = "" || marketplace_name = "" then
        Error
          (Printf.sprintf
             "invalid plugin key `%s`; expected <plugin>@<marketplace>" key)
      else
        (match plugin_id_new ~plugin_name ~marketplace_name with
         | Ok id -> Ok id
         | Error e -> Error (Printf.sprintf "%s in `%s`" e key))

let parse_plugin_selection ~plugin ~marketplace_name =
  match (plugin_id_parse plugin, marketplace_name) with
  | Ok id, None -> Ok id
  | Ok id, Some mkt ->
      if id.marketplace_name <> mkt then
        Error
          (Printf.sprintf
             "plugin id `%s` belongs to marketplace `%s`, but --marketplace \
              specified `%s`"
             plugin id.marketplace_name mkt)
      else Ok id
  | Error _, Some mkt -> plugin_id_new ~plugin_name:plugin ~marketplace_name:mkt
  | Error _, None ->
      Error "plugin requires --marketplace unless passed as <plugin>@<marketplace>"

(* validate_plugin_version_segment (installed.rs): dots allowed
   anywhere except the traversal names; '+' also allowed. *)
let validate_plugin_version_segment version =
  if version = "" then Error "invalid plugin version: must not be empty"
  else if version = "." || version = ".." then
    Error "invalid plugin version: path traversal is not allowed"
  else if
    not
      (String.for_all
         (fun c ->
           (c >= 'a' && c <= 'z')
           || (c >= 'A' && c <= 'Z')
           || (c >= '0' && c <= '9')
           || c = '-' || c = '_' || c = '.' || c = '+')
         version)
  then
    Error
      "invalid plugin version: only ASCII letters, digits, `.`, `+`, `_`, \
       and `-` are allowed"
  else Ok ()

(* run_plugin_add remote arm (marketplace = REMOTE_GLOBAL, already
   in effects as remote_global_marketplace_name): fetch listing
   PreferFreshCache, refetch ForceRefetch when the fresh cache
   lacks the plugin, resolve exactly one, then
   manager.install_remote_plugin with install_attempt_id=None and
   on_effective_plugins_changed=None, wrapped in
   with_archive_verification_telemetry; `.installed` is the
   outcome.  Local arm: find_marketplace_for_plugin then
   manager.install_plugin.  Context load (config, auth with
   codex-api-key env enabled, remote-catalog manager choice) is
   already classified in codex_cli_effect_decisions.ml. *)
let plugin_add_remote_install_attempt_id_is_none = true
let plugin_add_on_effective_plugins_changed_is_none = true

(* with_archive_verification_telemetry (cli_telemetry.rs): the
   telemetry closure receives exactly these two event names; the
   CLI builds an OTEL provider (service_name_override=None,
   default_analytics_enabled=false) and a dispatch filtered to
   those names.  No provider -> install runs bare.  Provider
   present -> install runs under the dispatch (when built), then
   provider shutdown with a 2 s timeout, result unchanged either
   way (errors propagate verbatim, telemetry never masks them). *)
let archive_verification_event = "codex.plugins.archive_verification"
let archive_download_failed_event = "codex.plugins.archive_download_failed"

let archive_telemetry_event_names =
  [ archive_verification_event; archive_download_failed_event ]

let archive_telemetry_shutdown_timeout_secs = 2
let archive_telemetry_log_target = "codex_otel.log_only"

(* ============================================================ *)
(* 9. Remote bundle validation + download (remote_bundle.rs)     *)
(* ============================================================ *)

let remote_bundle_download_timeout_secs = 60
let remote_bundle_max_download_bytes = 100 * 1024 * 1024
let remote_bundle_error_body_max_bytes = 8 * 1024
let remote_bundle_max_extracted_bytes = 512 * 1024 * 1024
let npm_bundle_max_extracted_bytes = 250 * 1024 * 1024
let max_remote_plugin_id_bytes = 1024

(* Debug-only escape hatch: http loopback downloads allowed only
   in debug builds with this env var exactly "1".  Release builds
   never read it. *)
let test_allow_loopback_http_env =
  "CODEX_TEST_ALLOW_HTTP_REMOTE_PLUGIN_BUNDLE_DOWNLOADS"

let allow_test_loopback_http ~debug_assertions ~env_value =
  debug_assertions && env_value = Some "1"

(* is_allowed_bundle_download_url: https always; http only with
   the test hatch AND a loopback host (IPv4/IPv6 loopback or
   case-insensitive "localhost"); every other scheme rejected.
   Applied to the backend URL before download AND to the final
   post-redirect URL before the status is even read. *)
type bundle_url_host =
  | Host_ipv4_loopback
  | Host_ipv6_loopback
  | Host_domain of string
  | Host_none
  | Host_other

let bundle_url_is_loopback = function
  | Host_ipv4_loopback | Host_ipv6_loopback -> true
  | Host_domain host -> String.lowercase_ascii host = "localhost"
  | Host_none | Host_other -> false

let bundle_download_url_allowed ~scheme ~host ~allow_loopback_http =
  match scheme with
  | "https" -> true
  | "http" -> allow_loopback_http && bundle_url_is_loopback host
  | _ -> false

(* Error taxonomy: Display wording verbatim.  [source]/[body] are
   the classified inner renderings; URL-bearing sources are
   stripped with without_url() and only the host is kept
   ("unknown-host" when the URL has none). *)
type bundle_install_error =
  | Missing_release_version of string
  | Invalid_release_version of string * string
  | Missing_bundle_download_url of string
  | Invalid_bundle_download_url of string * string
  | Unsupported_bundle_download_url_scheme of string * string
  | Invalid_plugin_id of string * string
  | Download_request of string * string
  | Download_status of string * int * string
  | Download_body of string * string
  | Download_too_large of string * int
  | Unsupported_bundle_download_final_url of string * string
  | Archive_verification of string * string * string
  | Extracted_bundle_too_large of int * int
  | Bundle_io of string * string
  | Invalid_bundle of string
  | Bundle_store_io of string * string
  | Bundle_store_invalid of string

let bundle_install_error_display = function
  | Missing_release_version id ->
      Printf.sprintf
        "backend did not return a release version for remote plugin `%s`" id
  | Invalid_release_version (id, message) ->
      Printf.sprintf
        "backend returned an invalid release version for remote plugin \
         `%s`: %s"
        id message
  | Missing_bundle_download_url id ->
      Printf.sprintf
        "backend did not return a download URL for remote plugin `%s`" id
  | Invalid_bundle_download_url (id, source) ->
      Printf.sprintf
        "backend returned an invalid download URL for remote plugin `%s`: %s"
        id source
  | Unsupported_bundle_download_url_scheme (id, scheme) ->
      Printf.sprintf
        "backend returned an unsupported download URL scheme for remote \
         plugin `%s`: %s"
        id scheme
  | Invalid_plugin_id (id, source) ->
      Printf.sprintf
        "backend returned an invalid local plugin id for remote plugin \
         `%s`: %s"
        id source
  | Download_request (host, source) ->
      Printf.sprintf
        "failed to send remote plugin bundle download request to %s: %s" host
        source
  | Download_status (host, status, body) ->
      Printf.sprintf
        "remote plugin bundle download from %s failed with status %d: %s"
        host status body
  | Download_body (host, source) ->
      Printf.sprintf
        "failed to read remote plugin bundle download response from %s: %s"
        host source
  | Download_too_large (host, max_bytes) ->
      Printf.sprintf
        "remote plugin bundle download from %s exceeded maximum size of %d \
         bytes"
        host max_bytes
  | Unsupported_bundle_download_final_url (host, scheme) ->
      Printf.sprintf
        "remote plugin bundle download from %s resolved to unsupported URL \
         scheme %s"
        host scheme
  | Archive_verification (plugin_id, version, source) ->
      Printf.sprintf "plugin `%s` version `%s` failed archive verification: %s"
        plugin_id version source
  | Extracted_bundle_too_large (bytes, max_bytes) ->
      Printf.sprintf
        "remote plugin bundle extracted size would be %d bytes, exceeding \
         the maximum total size of %d bytes"
        bytes max_bytes
  | Bundle_io (context, source) | Bundle_store_io (context, source) ->
      Printf.sprintf "%s: %s" context source
  | Invalid_bundle message | Bundle_store_invalid message -> message

(* download_failure_reason: only pre-verification failures count;
   missing-URL carries the backend reason (unknown when absent),
   the rest of the download class is "download_error". *)
let bundle_download_failure_reason ~missing_url_reason = function
  | Missing_bundle_download_url _ ->
      Some (Option.value missing_url_reason ~default:"unknown")
  | Invalid_bundle_download_url _ | Unsupported_bundle_download_url_scheme _
  | Download_request _ | Download_status _ | Download_body _
  | Download_too_large _ | Unsupported_bundle_download_final_url _ ->
      Some "download_error"
  | Missing_release_version _ | Invalid_release_version _
  | Invalid_plugin_id _ | Archive_verification _
  | Extracted_bundle_too_large _ | Bundle_io _ | Invalid_bundle _
  | Bundle_store_io _ | Bundle_store_invalid _ ->
      None

(* sub_error_type: verification failure slug; io context slug
   (lowercase, spaces to underscores); store io likewise, store
   invalid none; download status via http_status_sub_error_type;
   everything else none. *)
let http_status_sub_error_type status =
  match status with
  | 401 -> "http_401"
  | 403 -> "http_403"
  | 404 -> "http_404"
  | 409 -> "http_409"
  | 429 -> "http_429"
  | _ when status >= 500 && status < 600 -> "http_5xx"
  | _ -> "http_other"

let error_context_sub_error_type context =
  String.map
    (fun c -> if c = ' ' then '_' else Char.lowercase_ascii c)
    context

let bundle_sub_error_type ~verification_slug = function
  | Archive_verification _ -> verification_slug
  | Bundle_io (context, _) | Bundle_store_io (context, _) ->
      Some (error_context_sub_error_type context)
  | Download_status (_, status, _) -> Some (http_status_sub_error_type status)
  | _ -> None

(* validate_remote_plugin_bundle guard order:
   1. trimmed remote id > 1024 bytes -> store-invalid error below
   2. PluginId::new(plugin_name, marketplace) -> InvalidPluginId
   3. release version trimmed, non-empty -> MissingReleaseVersion
   4. version segment valid -> InvalidReleaseVersion
   5. download URL trimmed, non-empty -> MissingBundleDownloadUrl
      (carrying backend reason + release id for telemetry)
   6. URL parses -> InvalidBundleDownloadUrl
   7. scheme allowed -> UnsupportedBundleDownloadUrlScheme
   Validated bundle Debug shows id/version/remote id only: the
   download URL (credential-bearing) never prints. *)
let remote_plugin_id_too_long_message =
  "remote plugin ID exceeds its byte limit"

let validate_bundle_guard_order =
  [
    "remote_id_byte_limit"; "plugin_id"; "release_version_present";
    "release_version_segment"; "download_url_present"; "download_url_parse";
    "download_url_scheme";
  ]

(* Download body handling: caller limit is min(limit, 100 MiB);
   content-length over limit fails before reading; streaming
   chunks re-check the running total.  Non-success status: body
   read up to 8 KiB, lossy UTF-8, with truncation / read-error
   suffixes appended verbatim. *)
let bundle_download_effective_limit limit =
  min (Option.value limit ~default:remote_bundle_max_download_bytes)
    remote_bundle_max_download_bytes

let bundle_error_body_truncated_suffix =
  Printf.sprintf "\n[response body truncated after %d bytes]"
    remote_bundle_error_body_max_bytes

let bundle_error_body_read_failed_suffix source =
  Printf.sprintf "\n[failed to read response body: %s]" source

let bundle_unknown_host = "unknown-host"

(* Join failures of the blocking install/extract tasks. *)
let bundle_install_join_error err =
  Printf.sprintf "failed to join remote plugin bundle install task: %s" err

let bundle_extract_join_error err =
  Printf.sprintf "failed to join remote plugin bundle extraction task: %s" err

(* ============================================================ *)
(* 10. Archive verification (plugin-archive-verification)        *)
(* ============================================================ *)

let archive_signing_algorithm = "RSA_PKCS1_SHA256"
let archive_max_signature_base64_bytes = 2048
let archive_max_key_id_bytes = 512

type bundle_download_error_reason =
  | Unsigned_blocked
  | Signature_rejected
  | Invalid_metadata
  | Url_unavailable

let bundle_download_error_as_str = function
  | Unsigned_blocked -> "unsigned_blocked"
  | Signature_rejected -> "signature_rejected"
  | Invalid_metadata -> "invalid_metadata"
  | Url_unavailable -> "url_unavailable"

let bundle_download_error_of_str = function
  | "unsigned_blocked" -> Some Unsigned_blocked
  | "signature_rejected" -> Some Signature_rejected
  | "invalid_metadata" -> Some Invalid_metadata
  | "url_unavailable" -> Some Url_unavailable
  | _ -> None

(* RemotePluginArchiveDownload serde rules: only bundle_download_url
   serialises; bundle_size_bytes deserialises to Some only for a
   positive u64 (0/negative/float/string -> None, never an error);
   bundle_download_error is isolated -- malformed or duplicate
   diagnostic fields yield None and never fail the catalog;
   release id ("id") is Some only for a non-empty string; signing
   metadata is skip_serializing (persisted catalogs drop it) and
   omitted from Debug together with the URL. *)
let bundle_size_of_json ~is_u64 ~value =
  if is_u64 && value > 0 then Some value else None

let release_id_of_json ~is_string ~value =
  if is_string && value <> "" then Some value else None

type signing_metadata_state = Signing_absent | Signing_present
  | Signing_malformed

(* Deserialize: null -> Absent (legacy, verification not
   required); object parsing as {sha256, signature, key_id,
   algorithm} -> Present; object that fails, or any bool/number/
   string/array -> Malformed, deferred until download so unchanged
   cached versions stay reusable. *)
let signing_state_of_json_kind = function
  | `Null -> Signing_absent
  | `Object_parses -> Signing_present
  | `Object_fails | `Bool | `Number | `String | `Array -> Signing_malformed

type archive_verification_outcome = Verified | Not_required

let archive_verification_as_str = function
  | Verified -> "verified"
  | Not_required -> "not_required"

(* Failure taxonomy: Display + slug.  Diagnostics contain no
   signature or key material; SigningMetadata Debug is
   "SigningMetadata { .. }". *)
type archive_verification_failure =
  | Malformed_metadata
  | Unsupported_archive_algorithm
  | Digest_mismatch
  | Digest_computation_failed
  | Authentication_required
  | Signing_keys_unavailable
  | Invalid_signing_keys_response
  | Unknown_signing_key
  | Unsupported_key_purpose
  | Unsupported_key_algorithm
  | Invalid_public_key
  | Signature_mismatch

let archive_verification_failure_display = function
  | Malformed_metadata -> "archive signature metadata is malformed"
  | Unsupported_archive_algorithm -> "archive signature algorithm is unsupported"
  | Digest_mismatch -> "archive digest does not match its signed metadata"
  | Digest_computation_failed -> "archive digest computation failed"
  | Authentication_required ->
      "authentication is required to fetch archive signing keys"
  | Signing_keys_unavailable -> "archive signing keys are unavailable"
  | Invalid_signing_keys_response -> "archive signing-key response is invalid"
  | Unknown_signing_key -> "archive signing key is unknown"
  | Unsupported_key_purpose -> "archive signing key has an unsupported purpose"
  | Unsupported_key_algorithm ->
      "archive signing key has an unsupported algorithm"
  | Invalid_public_key -> "archive signing public key is invalid"
  | Signature_mismatch -> "archive signature does not verify"

let archive_verification_failure_as_str = function
  | Malformed_metadata -> "malformed_metadata"
  | Unsupported_archive_algorithm -> "unsupported_archive_algorithm"
  | Digest_mismatch -> "digest_mismatch"
  | Digest_computation_failed -> "digest_computation_failed"
  | Authentication_required -> "authentication_required"
  | Signing_keys_unavailable -> "signing_keys_unavailable"
  | Invalid_signing_keys_response -> "invalid_signing_keys_response"
  | Unknown_signing_key -> "unknown_signing_key"
  | Unsupported_key_purpose -> "unsupported_key_purpose"
  | Unsupported_key_algorithm -> "unsupported_key_algorithm"
  | Invalid_public_key -> "invalid_public_key"
  | Signature_mismatch -> "signature_mismatch"

(* DetachedSignature::try_from order: algorithm first
   (UnsupportedArchiveAlgorithm), then sha256 must be 64-char
   LOWERCASE hex (uppercase decodes but is rejected), signature
   base64 <= 2048 bytes and non-empty after decode, key_id
   1..=512 bytes; all other shape failures are MalformedMetadata. *)
let archive_sha256_is_lowercase_hex s =
  String.length s = 64
  && String.for_all
       (fun c ->
         (c >= '0' && c <= '9') || (c >= 'a' && c <= 'f'))
       s

let detached_signature_guard ~algorithm ~sha256 ~signature_b64_len
    ~signature_decoded_len ~key_id =
  if algorithm <> archive_signing_algorithm then
    Error Unsupported_archive_algorithm
  else if
    (not (archive_sha256_is_lowercase_hex sha256))
    || signature_b64_len > archive_max_signature_base64_bytes
    || key_id = ""
    || String.length key_id > archive_max_key_id_bytes
    || signature_decoded_len = 0
  then Error Malformed_metadata
  else Ok ()

(* verify() order: Absent -> NotRequired (bytes untouched);
   Malformed -> MalformedMetadata; metadata shape; SHA-256 digest
   (blocking task failure -> DigestComputationFailed); digest
   compare BEFORE any key fetch; signing-key lookup (auth /
   unavailable / invalid response / unknown / purpose failures
   from the key cache); key algorithm; SPKI base64 + RSA
   PKCS1 2048-8192 SHA256 key parse (InvalidPublicKey); signature
   over the digest (SignatureMismatch).  The catalog scope label
   tags telemetry only, never selects trusted keys; the key
   request must use the authorized Plugin Service route.
   Telemetry: counter + duration_ms on
   codex.plugins.archive_verification with tags outcome /
   archive_kind ("unknown" until the key list resolves) /
   plugin_scope, plus a log_only event with plugin_release_id;
   failures also warn "plugin archive verification failed".
   record_download_failure mirrors this on the download-failed
   event with plugin_scope / failure_reason tags. *)
let archive_verification_order =
  [
    "signing_state"; "metadata_shape"; "digest_compute"; "digest_compare";
    "signing_key_lookup"; "key_algorithm"; "public_key_parse";
    "signature_verify";
  ]

let archive_verification_duration_event =
  "codex.plugins.archive_verification.duration_ms"

let archive_verification_failed_warn = "plugin archive verification failed"
let archive_kind_unknown = "unknown"

(* PluginInstallTelemetry (install_telemetry.rs): fields flattened
   into the install event, all skip_serializing_if none.
   installed: archive_verification only.  missing_download_url:
   failure_reason + release id.  archive_failed: error_type
   "remote_bundle_archive_verification", sub slug, release id.
   remote_plugin_id attribution: catalog id wins over requested. *)
let install_telemetry_archive_failed_error_type =
  "remote_bundle_archive_verification"

let install_telemetry_remote_plugin_id ~requested ~catalog =
  Option.value catalog ~default:requested

(* ============================================================ *)
(* 11. Bundle pack/unpack (plugin_bundle_archive.rs)             *)
(* ============================================================ *)

(* Pack: plugin_path must be a directory containing
   .codex-plugin/plugin.json or a valid Agent Plugin manifest;
   tree append is depth-first with entries sorted by file name;
   dirs and regular files only (symlinks/other types are the
   unsupported-entry io error); gzip default compression through
   a size-limited buffer (overflow reports the would-be size). *)
let pack_invalid_not_directory = "expected a plugin directory"

let pack_invalid_missing_manifest =
  "missing .codex-plugin/plugin.json or valid Agent Plugin manifest"

let pack_invalid_path_display ~path ~reason =
  Printf.sprintf "invalid plugin path `%s`: %s" path reason

let pack_too_large_display ~bytes ~max_bytes =
  Printf.sprintf
    "plugin archive would be %d bytes, exceeding maximum size of %d bytes"
    bytes max_bytes

let pack_io_display source =
  Printf.sprintf "failed to archive plugin bundle: %s" source

let pack_unsupported_entry_message path =
  Printf.sprintf "unsupported plugin archive entry type: %s" path

let pack_relative_path_message ~path ~err =
  Printf.sprintf "failed to compute plugin archive path for `%s`: %s" path err

(* Unpack (destination private to the extraction, created with
   create_dir_all): entries in tar order; output path checked
   component-wise -- Normal components only (on Windows a Normal
   component containing ':' also escapes), CurDir skipped,
   ParentDir/RootDir/Prefix escape; no Normal component at all is
   the empty-path error.  Dirs create_dir_all; files price the
   running extracted total BEFORE writing (checked add, overflow
   reports u64::MAX) then unpack; hard/sym links and every other
   entry type are InvalidBundle.  Contexts verbatim below; the
   extracted-too-large variant is remapped by remote_bundle to
   its "remote plugin bundle ..." wording. *)
let unpack_create_dir_context =
  "failed to create plugin bundle extraction directory"

let unpack_read_tar_context = "failed to read plugin bundle tar"
let unpack_read_entry_context = "failed to read plugin bundle tar entry"
let unpack_read_entry_path_context = "failed to read plugin bundle tar entry path"
let unpack_create_bundle_dir_context = "failed to create plugin bundle directory"
let unpack_entry_context = "failed to unpack plugin bundle entry"

let unpack_too_large_display ~bytes ~max_bytes =
  Printf.sprintf
    "plugin bundle extracted size would be %d bytes, exceeding maximum \
     total size of %d bytes"
    bytes max_bytes

let unpack_link_message entry =
  Printf.sprintf "plugin bundle tar entry `%s` is a link" entry

let unpack_unsupported_type_message ~entry ~entry_type_debug =
  Printf.sprintf "plugin bundle tar entry `%s` has unsupported type %s" entry
    entry_type_debug

let unpack_escapes_message entry =
  Printf.sprintf "plugin bundle tar entry `%s` escapes extraction root" entry

let unpack_empty_path_message = "plugin bundle tar entry has an empty path"

let unpack_no_parent_message path =
  Printf.sprintf "plugin bundle output path has no parent: %s" path

type tar_component = Tar_normal of string | Tar_cur_dir | Tar_parent_dir
  | Tar_root_dir | Tar_prefix

let checked_tar_output_path ~destination ~entry_display ~windows components =
  let rec go acc has = function
    | [] ->
        if has then Ok acc else Error unpack_empty_path_message
    | Tar_cur_dir :: rest -> go acc has rest
    | Tar_normal name :: rest
      when (not windows) || not (String.contains name ':') ->
        go (acc ^ "/" ^ name) true rest
    | _ :: _ -> Error (unpack_escapes_message entry_display)
  in
  go destination false components

(* Extracted-size accounting (u64 upstream; modelled on int with
   the overflow sentinel named). *)
let unpack_extracted_overflow_bytes = "u64::MAX"

let unpack_enforce_extracted_size ~entry_size ~extracted ~max_bytes =
  let next = extracted + entry_size in
  if next > max_bytes then
    Error (Extracted_bundle_too_large (next, max_bytes))
  else Ok next

(* npm package unpack: fresh "extracted" dir inside the caller's
   staging TempDir, 250 MiB cap, plugin root is extracted/package
   and must be a directory.  Errors are plain strings here. *)
let npm_extract_create_context = "failed to create npm extraction directory"
let npm_extract_failed_prefix = "failed to extract npm plugin package: "

let npm_missing_package_message path =
  Printf.sprintf
    "npm pack completed without creating plugin package directory %s" path

(* ============================================================ *)
(* 12. Stage / install / checkout (remote_bundle.rs)             *)
(* ============================================================ *)

(* stage_remote_plugin_bundle order:
   tempdir ".plugin-install-*" in the staging dir beside the live
   root ("failed to stage plugin entry"); entry/<version> is the
   extraction target (512 MiB cap); extracted root must be a
   standard plugin root (manifest findable) at the extraction
   root itself -- no nested-root search; global-marketplace
   manifest overwrites; validated install manifest; command
   migration; workspace-hook detection; install metadata write;
   hook root absolutised when workspace hooks exist. *)
let stage_temp_prefix = ".plugin-install-"
let stage_entry_dir = "entry"
let stage_failed_context = "failed to stage plugin entry"
let stage_invalid_hook_root_context = "invalid staged hook root"

let bundle_no_standard_root_message =
  "remote plugin bundle did not contain a standard plugin root with \
   plugin.json"

let bundle_no_valid_manifest_message =
  "remote plugin bundle did not contain a valid plugin.json"

(* prepare_extracted_remote_plugin_root: ONLY the global
   marketplace (remote_global_marketplace_name in effects) gets
   overwrites; every other scope installs the bundle as-is.
   Version overwrite: manifest must exist, be readable, parse as
   a JSON object; a supported Agent Plugin manifest is left
   untouched; "version" is replaced with the release version.
   App manifest overwrite: manifest-declared apps path, else
   .app.json at the root.  JSON writes are pretty + trailing
   newline, parents created. *)
let bundle_manifest_read_context = "failed to read remote plugin manifest"
let bundle_manifest_write_context = "failed to write remote plugin manifest"
let bundle_app_manifest_write_context = "failed to write remote plugin app manifest"
let bundle_manifest_not_object_message = "remote plugin manifest must be a JSON object"
let bundle_default_app_manifest_name = ".app.json"

let bundle_manifest_parse_message err =
  Printf.sprintf "failed to parse remote plugin manifest: %s" err

let bundle_json_serialize_message err =
  Printf.sprintf "failed to serialize remote plugin JSON override: %s" err

let bundle_output_no_parent_message path =
  Printf.sprintf "remote plugin output path has no parent: %s" path

(* Workspace hooks: marketplace is the workspace marketplace AND
   (manifest declares hooks OR legacy format with hooks/hooks.json
   present).  Only then is a hook root recorded for trust. *)
let remote_workspace_marketplace_name = "workspace-directory"

let bundle_has_workspace_hooks ~marketplace_name ~manifest_declares_hooks
    ~legacy_format ~hooks_file_present =
  marketplace_name = remote_workspace_marketplace_name
  && (manifest_declares_hooks || (legacy_format && hooks_file_present))

(* install: stage, then replace_remote_plugin_root against the
   pre-install entry state; Applied(Some backup) cleans the
   backup up, Applied(None) and SameReleaseInstalled are no-ops;
   result installed_path is store.plugin_root(id, version).
   Downloaded bytes stay bound to the metadata that verified
   them (DownloadedRemotePluginBundle). *)
type remote_replacement = Replacement_applied_backup
  | Replacement_applied_no_backup | Replacement_same_release

let replacement_cleanup_backup = function
  | Replacement_applied_backup -> true
  | Replacement_applied_no_backup | Replacement_same_release -> false

(* Checkout-to-path (download_and_extract..._to_path): destination
   must not exist and must have a parent; parent created; tempdir
   "remote-plugin-checkout-*" in the parent; extract; standard
   root; manifest name must equal the remote plugin name; keep
   tempdir and rename onto the destination. *)
let checkout_temp_prefix = "remote-plugin-checkout-"
let checkout_create_dir_context = "failed to create plugin checkout directory"

let checkout_create_extract_context =
  "failed to create remote plugin bundle extraction directory"

let checkout_activate_context = "failed to activate checked out plugin directory"

let checkout_destination_exists_message path =
  Printf.sprintf "plugin checkout destination already exists: %s" path

let checkout_destination_no_parent_message path =
  Printf.sprintf "plugin checkout destination has no parent: %s" path

let checkout_name_mismatch_message ~manifest_name ~remote_name =
  Printf.sprintf "plugin.json name `%s` does not match remote plugin name `%s`"
    manifest_name remote_name

(* ============================================================ *)
(* 13. Exit codes for this surface                               *)
(* ============================================================ *)

(* Feedback archive: no CLI process of its own.  RPC failures are
   JSON-RPC errors (invalid_request for the entry guards above,
   OVERLOADED for the semaphore); the TUI surfaces them as a
   failed receipt, the interactive process exit code is decided
   by the TUI/app-exit path, not by feedback.  Doctor subprocess
   exit status is ignored (section 7).  Plugin add/list/remove/
   marketplace: clap parse errors exit 2; every runtime Err
   (selection, catalog, download, verification, unpack, store)
   is anyhow main Err -> "Error: {err}" on stderr, exit 1;
   success (incl. BrokenPipe on list) exits 0.  Reused classes: *)
let plugin_runtime_error_exit =
  Codex_cli_subcommand_logic.exit_code_of_class Codex_cli_subcommand_logic.Exit_anyhow_error

let plugin_parse_error_exit = 2
let plugin_success_exit = 0

(* ============================================================ *)
(* 14. Remaining subcommand long tail (cli/src/main.rs)          *)
(* ============================================================ *)

(* Full Subcommand inventory at 52baeae with clap visibility and
   platform gates.  All 29 names are in codex_cli_spec.ml except
   `app`, which is cfg(macos|windows) upstream: on Linux x64 it is
   an unknown subcommand (clap error, exit 2), and the spec
   correctly omits it; Codex_cli_dispatch.App exists for the
   shared dispatch table.  Hidden: tcp-tunnel, git-credential,
   execpolicy, responses-api-proxy (plus debug trace-reduce /
   clear-memories).  Visible alias: exec = e.  Nested surfaces
   (login status, sandbox uninstall, debug models/app-server
   send-message-v2/prompt-input/trace-reduce/clear-memories,
   app-server daemon/proxy/generate-*, features list/enable/
   disable, plugin add/list/marketplace/remove, mcp ...) are in
   the spec; their live bodies stay with the owning tracks as
   classified inputs (see COVERAGE long tail). *)
type subcommand_surface = {
  name : string;
  hidden : bool;
  visible_alias : string option;
  platform_gate : string option;
  about : string;
}

let subcommand_inventory =
  let s name about =
    { name; hidden = false; visible_alias = None; platform_gate = None; about }
  in
  let h name about = { (s name about) with hidden = true } in
  [
    s "agents" "Open the agent command center to browse and switch sessions.";
    h "tcp-tunnel"
      "Internal: forward SSH stdio or a local TCP socket through an HTTP/3 \
       CONNECT proxy.";
    { (s "exec" "Run Codex non-interactively.") with
      visible_alias = Some "e" };
    s "review" "Run a code review non-interactively.";
    s "login" "Manage login.";
    h "git-credential"
      "Supply the existing Codex login to Git's credential-helper protocol.";
    s "logout" "Remove stored authentication credentials.";
    s "mcp" "Manage external MCP servers for Codex.";
    s "plugin" "Manage Codex plugins.";
    s "app-server" "[experimental] Run the app server or related tooling.";
    s "remote-control"
      "[experimental] Manage the app-server daemon with remote control \
       enabled.";
    { (s "app" "Launch the Desktop app (opens the app installer if missing).")
      with platform_gate = Some "macos|windows" };
    s "completion" "Generate shell completion scripts.";
    s "update" "Update Codex to the latest version.";
    s "doctor"
      "Diagnose local Codex installation, config, auth, and runtime health.";
    s "sandbox" "Run commands within a Codex-provided sandbox.";
    s "debug" "Debugging tools.";
    h "execpolicy" "Execpolicy tooling.";
    s "resume"
      "Resume a previous interactive session (picker by default; use --last \
       to continue the most recent).";
    s "queue" "Queue a message for an existing session.";
    s "archive" "Archive a saved session by id or session name.";
    s "delete" "Permanently delete a saved session by id or session name.";
    s "migrate-rollouts"
      "Inspect or migrate legacy local sessions to paginated thread history.";
    s "migrate-nfs-db"
      "[experimental] Migrate configured SQLite databases to DELETE mode in \
       place.";
    s "unarchive" "Unarchive a saved session by id or session name.";
    s "fork"
      "Fork a previous interactive session (picker by default; use --last to \
       fork the most recent).";
    h "responses-api-proxy" "Internal: run the responses API proxy.";
    s "exec-server" "[EXPERIMENTAL] Run the standalone exec-server service.";
    s "features" "Inspect feature flags.";
  ]

let subcommand_count = List.length subcommand_inventory

let debug_subcommand_inventory =
  [
    ("models", false, "Render the raw model catalog as JSON.");
    ("app-server", false, "Tooling: helps debug the app server.");
    ("prompt-input", false, "Render the model-visible prompt input list as JSON.");
    ("trace-reduce", true, "Replay a rollout trace bundle and write reduced state JSON.");
    ("clear-memories", true, "Internal: reset local memory state for a fresh start.");
  ]

(* Root MultitoolCli shape: bin_name "codex", subcommand_negates_reqs,
   override_usage two lines, author+version; no subcommand forwards
   to the interactive CLI.  Completion shell positional defaults to
   bash.  Update has no args and the long about below. *)
let root_bin_name = "codex"
let root_override_usage = "codex [OPTIONS] [PROMPT]\n       codex [OPTIONS] <COMMAND> [ARGS]"
let root_about =
  "Codex CLI\n\nIf no subcommand is specified, options will be forwarded to \
   the interactive CLI."

let completion_default_shell = "bash"

let update_long_about =
  "Update Codex to the latest version.\n\nIf automatic updates are enabled, \
   this also updates the managed background server. Restarting the server \
   may interrupt active or queued work."
