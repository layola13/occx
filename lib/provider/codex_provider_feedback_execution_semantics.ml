(* Completeness deepening round 24 (2026-12-25): feedback
   execution本体, semantic 1:1 at baseline 52baeae.  Rounds
   7/10/15 left feedback/src/{lib,archive,rollout_archive,
   upload,report_upload,daemon_logs,feedback_diagnostics,
   guardian}.rs as shaping/decision ladders over supplied
   state; this module executes them: CodexFeedback本体 (mutex
   ring + tags, writer, logger/metadata filter tables and
   on_event visitor, request-tag emission), snapshot本体
   (diagnostics from the real environment, refresh_logs),
   attachment-path reading on the real filesystem (rollout
   filename grammar, plain/compressed sibling resolution with
   the upstream open retry, bounded decoded prefix,
   undecodable raw fallback, custom-archive exact bytes),
   daemon tails, guardian retention (process-global table,
   250ms persist timeout), full upload_feedback (event accepted
   before diagnostics are read, lazy attachments in upstream
   order with the rollout archive spliced in, shared
   deadline/rate-limit gates, transport redaction),
   save_feedback and the report transport.  Seams where
   upstream injects or another crate owns: HTTP sends ride the
   sqrequest seam (send injectable, per-attempt timeout handed
   over); guardian state-db persist/list injected; zstd real
   for raw/RLE/skippable/concatenated frames with checksum
   verification, sequence-coded blocks are the external zstd
   crate's and surface as InvalidData driving upstream's
   undecodable fallback (decoder injectable); tracing is the
   host's, layers are filter tables plus typed on_event/emit.
   Credential-bearing values never appear in results, errors
   or logs beyond where upstream carries them; wording
   verbatim.  Overlap registered only: shaping from
   Codex_sentry_feedback, ladders from the feedback-metrics
   module, filename grammar from the rollout crate; nothing
   replaced.  ococ overlap unchanged. *)

module J = Codex_json
module U = Codex_encoding_utilities
module F = Codex_sentry_feedback
module M = Codex_provider_feedback_metrics_root_semantics
module T = Codex_transport
(* ---------- small helpers (copy-style) ---------- *)
let starts_with prefix s =
  let lp = String.length prefix in
  String.length s >= lp && String.sub s 0 lp = prefix

let ends_with suffix s =
  let ls = String.length suffix and n = String.length s in
  n >= ls && String.sub s (n - ls) ls = suffix

let join_path dir name =
  if dir = "" then name
  else if ends_with "/" dir then dir ^ name
  else dir ^ "/" ^ name

(* Path::file_name: None for a root, a trailing "..", or an
   empty final component; a trailing slash is ignored. *)
let path_file_name path =
  let n = ref (String.length path) in
  while !n > 1 && path.[!n - 1] = '/' do
    decr n
  done;
  let path = String.sub path 0 !n in
  let name =
    match String.rindex_opt path '/' with
    | Some i -> String.sub path (i + 1) (String.length path - i - 1)
    | None -> path
  in
  if name = "" || name = ".." || path = "/" then None else Some name

let path_parent path =
  let n = ref (String.length path) in
  while !n > 1 && path.[!n - 1] = '/' do
    decr n
  done;
  let path = String.sub path 0 !n in
  match String.rindex_opt path '/' with
  | None -> ""
  | Some 0 -> "/"
  | Some i -> String.sub path 0 i

(* Path::extension: after the final dot of the file name, with
   a leading-dot name having no extension. *)
let path_extension path =
  match path_file_name path with
  | None -> None
  | Some name -> (
      match String.rindex_opt name '.' with
      | Some i when i > 0 ->
          Some (String.sub name (i + 1) (String.length name - i - 1))
      | _ -> None)

let with_extension path extension =
  (* Path::with_extension replaces the final extension, or
     appends when there is none. *)
  let parent = path_parent path in
  match path_file_name path with
  | None -> path
  | Some name ->
      let stem =
        match String.rindex_opt name '.' with
        | Some i when i > 0 -> String.sub name 0 i
        | _ -> name
      in
      join_path parent (stem ^ "." ^ extension)

type io_error = {
  io_kind : string;
  io_message : string;
  io_raw_os_error : bool;
}

let io_error kind message =
  { io_kind = kind; io_message = message; io_raw_os_error = false }

let io_error_of_unix = function
  | Unix.Unix_error (err, _, _) ->
      let kind =
        match err with
        | Unix.ENOENT -> "NotFound"
        | Unix.EACCES | Unix.EPERM -> "PermissionDenied"
        | Unix.EEXIST -> "AlreadyExists"
        | Unix.EINVAL -> "InvalidInput"
        | Unix.EISDIR -> "IsADirectory"
        | Unix.ENOTDIR -> "NotADirectory"
        | Unix.EPIPE -> "BrokenPipe"
        | Unix.ECONNRESET -> "ConnectionReset"
        | Unix.ETIMEDOUT -> "TimedOut"
        | Unix.EINTR -> "Interrupted"
        | _ -> "Other"
      in
      {
        io_kind = kind;
        io_message = Unix.error_message err;
        io_raw_os_error = true;
      }
  | exn ->
      {
        io_kind = "Other";
        io_message = Printexc.to_string exn;
        io_raw_os_error = false;
      }
(* ---------- feedback constants (lib.rs) ---------- *)
let doctor_report_attachment_filename = F.doctor_report_attachment_filename
let codex_apps_tools_cache_attachment_filename =
  F.codex_apps_tools_cache_attachment_filename
let codex_app_directory_cache_attachment_filename =
  F.codex_app_directory_cache_attachment_filename
let guardian_message_board_attachment_filename =
  F.guardian_message_board_attachment_filename
let windows_sandbox_log_attachment_filename =
  F.windows_sandbox_log_attachment_filename

let rollout_content_type = F.rollout_content_type
(* codex_rollout::IMAGE_DB_FILENAME (state rollout_images). *)
let rollout_images_filename = "images_1.sqlite"
let rollout_image_omissions_filename = F.rollout_image_omissions_filename
let default_max_bytes = F.default_max_bytes
let upload_timeout_secs = F.upload_timeout_secs
let max_attachment_bytes = F.max_attachment_bytes
let max_attachments_bytes = F.max_attachments_bytes
let max_decoded_upload_bytes = F.max_decoded_upload_bytes
let max_event_bytes = F.max_event_bytes
let feedback_tags_target = F.feedback_tags_target
let max_feedback_tags = F.max_feedback_tags

type attachment = F.attachment
type feedback_rollouts = F.feedback_rollouts
type attachment_path = F.attachment_path
(* ---------- feedback_diagnostics.rs本体 ---------- *)
type feedback_diagnostic = M.feedback_diagnostic = {
  headline : string;
  details : string list;
}

type feedback_diagnostics = feedback_diagnostic list

let feedback_diagnostics_attachment_filename =
  M.feedback_diagnostics_attachment_filename

let diagnostics_new d = d
let diagnostics_is_empty d = d = []
let diagnostics_list d = d

(* collect_from_pairs: proxy vars in fixed order, values
   verbatim; the map build keeps the last duplicate key. *)
let diagnostics_collect_from_pairs = M.collect_diagnostics_from_pairs

let diagnostics_collect_from_env () =
  let pairs =
    Array.to_list (Unix.environment ())
    |> List.filter_map (fun entry ->
           match String.index_opt entry '=' with
           | Some i ->
               Some
                 ( String.sub entry 0 i,
                   String.sub entry (i + 1)
                     (String.length entry - i - 1) )
           | None -> None)
  in
  diagnostics_collect_from_pairs pairs

let diagnostics_attachment_text = M.attachment_text_of_diagnostics
(* ---------- CodexFeedback本体 (lib.rs) ---------- *)
type feedback = {
  ring : F.ring_buffer;
  ring_mutex : Mutex.t;
  tags : (string * string) list ref;
  tags_mutex : Mutex.t;
  capacity : int;
}

let feedback_with_capacity max_bytes =
  {
    ring = F.ring_create max_bytes;
    ring_mutex = Mutex.create ();
    tags = ref [];
    tags_mutex = Mutex.create ();
    capacity = max_bytes;
  }

let feedback_new () = feedback_with_capacity default_max_bytes
let feedback_default = feedback_new

let with_mutex mutex f =
  Mutex.lock mutex;
  match f () with
  | value ->
      Mutex.unlock mutex;
      value
  | exception exn ->
      Mutex.unlock mutex;
      raise exn

(* LogWriteFailureReporter::report_failure bypasses tracing so
   the diagnostic cannot return to the SQLite writer; a poisoned
   lock is recovered (into_inner), never propagated. *)
let feedback_report_failure fb diagnostic =
  with_mutex fb.ring_mutex (fun () -> F.ring_push fb.ring diagnostic)

type feedback_writer = { writer_feedback : feedback }
type feedback_make_writer = { make_writer_feedback : feedback }

let feedback_make_writer fb = { make_writer_feedback = fb }

let make_writer_writer make_writer =
  { writer_feedback = make_writer.make_writer_feedback }

(* FeedbackWriter::write: a poisoned ring lock is io Other;
   flush is a no-op. *)
let writer_write writer buf =
  with_mutex writer.writer_feedback.ring_mutex (fun () ->
      F.ring_push writer.writer_feedback.ring buf);
  String.length buf

let writer_flush _writer = ()

(* tracing level ordering: ERROR < WARN < INFO < DEBUG < TRACE;
   a filter admits events at or below its cap. *)
type level = Level_error | Level_warn | Level_info | Level_debug | Level_trace

let level_rank = function
  | Level_error -> 1
  | Level_warn -> 2
  | Level_info -> 3
  | Level_debug -> 4
  | Level_trace -> 5

let level_name = function
  | Level_error -> "ERROR"
  | Level_warn -> "WARN"
  | Level_info -> "INFO"
  | Level_debug -> "DEBUG"
  | Level_trace -> "TRACE"

type level_filter = Filter_off | Filter_level of level

(* Targets: a default plus per-target caps; the longest target
   prefix matching the event target wins (tracing-subscriber
   Targets semantics), no default means disabled unless a
   target matches. *)
type targets_filter = {
  filter_default : level_filter option;
  filter_targets : (string * level_filter) list;
}

let targets_enabled filter ~target ~level =
  let best =
    List.fold_left
      (fun best (prefix, cap) ->
        if starts_with prefix target then
          match best with
          | Some (len, _) when len >= String.length prefix -> best
          | _ -> Some (String.length prefix, cap)
        else best)
      None filter.filter_targets
  in
  let cap =
    match best with
    | Some (_, cap) -> Some cap
    | None -> filter.filter_default
  in
  match cap with
  | None | Some Filter_off -> false
  | Some (Filter_level cap) -> level_rank level <= level_rank cap

(* logger_layer: fmt layer over the ring writer, SystemTime
   timer, no ANSI, no target, TRACE default with the verbatim
   per-target caps. *)
type logger_layer = {
  logger_feedback : feedback;
  logger_timer : string;
  logger_ansi : bool;
  logger_target : bool;
  logger_filter : targets_filter;
}

let hook_timing_target = M.hook_timing_target

let feedback_logger_layer fb =
  {
    logger_feedback = fb;
    logger_timer = "SystemTime";
    logger_ansi = false;
    logger_target = false;
    logger_filter =
      {
        filter_default = Some (Filter_level Level_trace);
        filter_targets =
          [
            (hook_timing_target, Filter_off);
            ("codex_otel.log_only", Filter_off);
            ("codex_http_client::transport", Filter_level Level_debug);
            ("codex_api::sse", Filter_level Level_debug);
            ("rmcp::transport::auth", Filter_level Level_info);
            ("tungstenite", Filter_level Level_debug);
            ("codex_api::responses_websocket_timing", Filter_off);
            ("codex_core::post_sampling_token_estimate", Filter_off);
          ];
      };
  }

(* A formatted log line the host's fmt layer produced: admitted
   by the filter, then written to the ring. *)
let logger_layer_on_event layer ~target ~level ~formatted =
  if targets_enabled layer.logger_filter ~target ~level then
    ignore
      (writer_write
         (make_writer_writer (feedback_make_writer layer.logger_feedback))
         formatted)

(* FeedbackTagsVisitor field values: record_i64/u64/bool/f64/
   str keep their Display spelling, record_debug keeps the
   Debug spelling the host formatted. *)
type tag_field_value =
  | Tag_i64 of int64
  | Tag_u64 of int64
  | Tag_bool of bool
  | Tag_f64 of float
  | Tag_str of string
  | Tag_debug of string

(* Rust f64 Display: shortest round-trip, no exponent, integral
   values without a fraction, inf/-inf/NaN spelled out. *)
let rust_f64_display value =
  if value <> value then "NaN"
  else if value = infinity then "inf"
  else if value = neg_infinity then "-inf"
  else if value = floor value && abs_float value < 1e16 then
    Printf.sprintf "%.0f" value
  else
    let text = Printf.sprintf "%.15g" value in
    text

let tag_field_spelling = function
  | Tag_i64 value -> Int64.to_string value
  | Tag_u64 value -> Printf.sprintf "%Lu" value
  | Tag_bool value -> string_of_bool value
  | Tag_f64 value -> rust_f64_display value
  | Tag_str value -> value
  | Tag_debug value -> value

type metadata_layer = {
  metadata_feedback : feedback;
  metadata_filter : targets_filter;
}

(* metadata_layer: only feedback_tags at TRACE. *)
let feedback_metadata_layer fb =
  {
    metadata_feedback = fb;
    metadata_filter =
      {
        filter_default = None;
        filter_targets =
          [ (feedback_tags_target, Filter_level Level_trace) ];
      };
  }

(* FeedbackMetadataLayer::on_event: the target guard holds even
   without the filter; tags_json expands over same-name fields
   (strict string map, see Codex_sentry_feedback), empty field
   sets record nothing, and the 512 cap drops new keys while
   existing keys still update. *)
let metadata_layer_on_event layer ~target fields =
  if target <> feedback_tags_target then ()
  else
    let fields =
      List.map (fun (k, v) -> (k, tag_field_spelling v)) fields
    in
    (* BTreeMap visitor: duplicate field names keep the last. *)
    let fields =
      List.fold_left
        (fun acc (k, v) -> (k, v) :: List.remove_assoc k acc)
        [] fields
      |> List.rev
    in
    if fields = [] then ()
    else
      with_mutex layer.metadata_feedback.tags_mutex (fun () ->
          let holder =
            {
              F.ring = layer.metadata_feedback.ring;
              F.tags = !(layer.metadata_feedback.tags);
            }
          in
          F.record_feedback_tags holder fields;
          layer.metadata_feedback.tags := holder.F.tags)
(* ---------- request-tag emission (lib.rs) ---------- *)
type feedback_request_tags = F.feedback_request_tags

type auth_env_telemetry = {
  openai_api_key_env_present : bool;
  codex_api_key_env_present : bool;
  codex_api_key_env_enabled : bool;
  provider_env_key_name : string option;
  provider_env_key_present : bool option;
  refresh_token_url_override_present : bool;
}

type emitted_event = {
  emitted_target : string;
  emitted_level : level;
  emitted_fields : (string * string) list;
}

(* emit_feedback_request_tags: info event on the feedback_tags
   target, every field debug-formatted.  The returned event is
   what the host tracing layer would carry; emit_*_to also
   delivers it through a metadata layer, which is where the
   tags land in the feedback table. *)
let emit_feedback_request_tags tags =
  {
    emitted_target = feedback_tags_target;
    emitted_level = Level_info;
    emitted_fields = F.feedback_request_tag_fields tags;
  }

let emit_feedback_request_tags_with_auth_env tags auth_env =
  let base = emit_feedback_request_tags tags in
  let opt_bool = function
    | Some value -> Printf.sprintf "%S" (string_of_bool value)
    | None -> Printf.sprintf "%S" ""
  in
  {
    base with
    emitted_fields =
      base.emitted_fields
      @ [
          ( "auth_env_openai_api_key_present",
            string_of_bool auth_env.openai_api_key_env_present );
          ( "auth_env_codex_api_key_present",
            string_of_bool auth_env.codex_api_key_env_present );
          ( "auth_env_codex_api_key_enabled",
            string_of_bool auth_env.codex_api_key_env_enabled );
          (* Custom provider env_key is arbitrary config text, so
             emit only the safe bucket the caller computed. *)
          ( "auth_env_provider_key_name",
            Printf.sprintf "%S"
              (Option.value auth_env.provider_env_key_name ~default:"")
          );
          ( "auth_env_provider_key_present",
            opt_bool auth_env.provider_env_key_present );
          ( "auth_env_refresh_token_url_override_present",
            string_of_bool auth_env.refresh_token_url_override_present );
        ];
  }

let deliver_emitted layer event =
  metadata_layer_on_event layer ~target:event.emitted_target
    (List.map (fun (k, v) -> (k, Tag_debug v)) event.emitted_fields)
(* ---------- FeedbackSnapshot本体 (lib.rs) ---------- *)
type snapshot = {
  mutable snapshot_bytes : string;
  snapshot_tags : (string * string) list;
  snapshot_diagnostics : feedback_diagnostics;
  snapshot_thread_id : string;
}

let snapshot_of_feedback fb ~session_id ?env_pairs () =
  let bytes =
    with_mutex fb.ring_mutex (fun () -> F.ring_snapshot fb.ring)
  in
  let tags =
    with_mutex fb.tags_mutex (fun () ->
        List.sort (fun (a, _) (b, _) -> String.compare a b) !(fb.tags))
  in
  {
    snapshot_bytes = bytes;
    snapshot_tags = tags;
    snapshot_diagnostics =
      (match env_pairs with
       | Some pairs -> diagnostics_collect_from_pairs pairs
       | None -> diagnostics_collect_from_env ());
    snapshot_thread_id =
      (match session_id with
       | Some id -> id
       | None -> "no-active-thread-" ^ U.uuid_v7 ());
  }

(* refresh_logs: bytes refresh, metadata and thread identity
   are preserved. *)
let snapshot_refresh_logs snapshot fb =
  snapshot.snapshot_bytes <-
    with_mutex fb.ring_mutex (fun () -> F.ring_snapshot fb.ring)

let snapshot_log_attachment snapshot logs_override =
  {
    F.filename = "codex-logs.log";
    F.content_type = Some "text/plain";
    F.buffer = Option.value logs_override ~default:snapshot.snapshot_bytes;
  }

let snapshot_feedback_diagnostics snapshot = snapshot.snapshot_diagnostics

let snapshot_with_feedback_diagnostics snapshot diagnostics =
  { snapshot with snapshot_diagnostics = diagnostics }

let snapshot_diagnostics_attachment_text snapshot ~include_logs =
  if not include_logs then None
  else diagnostics_attachment_text snapshot.snapshot_diagnostics

let snapshot_to_shaping snapshot : F.snapshot =
  {
    F.bytes = snapshot.snapshot_bytes;
    F.tags = snapshot.snapshot_tags;
    F.thread_id = snapshot.snapshot_thread_id;
  }

let display_classification = F.display_classification

(* FeedbackSnapshot::upload_tags / feedback_event, over the
   shaping layer. *)
let snapshot_upload_tags snapshot ~cli_version ~classification ~reason
    ~client_tags ~session_source =
  F.upload_tags (snapshot_to_shaping snapshot) ~cli_version ~classification
    ~reason ~client_tags ~session_source

let snapshot_feedback_event snapshot ~cli_version ~classification ~reason
    ~client_tags ~session_source =
  F.feedback_event (snapshot_to_shaping snapshot) ~cli_version
    ~classification ~reason ~client_tags ~session_source
(* ---------- rollout filename grammar (rollout crate) ---------- *)
(* compression::file_name::parse_rollout_file_name: strip one
   .zst suffix, then rollout-*.jsonl. *)
let parse_rollout_file_name name =
  let name =
    if ends_with ".zst" name then
      String.sub name 0 (String.length name - 4)
    else name
  in
  if starts_with "rollout-" name && ends_with ".jsonl" name then Some name
  else None

let days_in_month year month =
  match month with
  | 1 | 3 | 5 | 7 | 8 | 10 | 12 -> 31
  | 4 | 6 | 9 | 11 -> 30
  | 2 ->
      if year mod 4 = 0 && (year mod 100 <> 0 || year mod 400 = 0) then 29
      else 28
  | _ -> 0

(* RolloutFileName::parse: rollout-<19-char timestamp>-<ids>
   .jsonl[.zst], ids split once on '_' into thread/rollout,
   both UUIDs, timestamp a real PrimitiveDateTime. *)
let rollout_file_name_parse name =
  match parse_rollout_file_name name with
  | None -> None
  | Some name -> (
      let core =
        String.sub name 8 (String.length name - 8 - 6)
      in
      if String.length core < 21 || core.[19] <> '-' then None
      else
        let timestamp = String.sub core 0 19 in
        let ids = String.sub core 20 (String.length core - 20) in
        let thread_id, rollout_id =
          match String.index_opt ids '_' with
          | Some i ->
              ( String.sub ids 0 i,
                String.sub ids (i + 1) (String.length ids - i - 1) )
          | None -> (ids, ids)
        in
        let digits_at offset len =
          let rec go i =
            i >= offset + len
            || (timestamp.[i] >= '0' && timestamp.[i] <= '9' && go (i + 1))
          in
          go offset
        in
        let number offset len =
          int_of_string (String.sub timestamp offset len)
        in
        let timestamp_ok =
          timestamp.[4] = '-' && timestamp.[7] = '-'
          && timestamp.[10] = 'T' && timestamp.[13] = '-'
          && timestamp.[16] = '-'
          && digits_at 0 4 && digits_at 5 2 && digits_at 8 2
          && digits_at 11 2 && digits_at 14 2 && digits_at 17 2
          &&
          let year = number 0 4
          and month = number 5 2
          and day = number 8 2
          and hour = number 11 2
          and minute = number 14 2
          and second = number 17 2 in
          month >= 1 && month <= 12 && day >= 1
          && day <= days_in_month year month && hour <= 23 && minute <= 59
          && second <= 59
        in
        match
          ( timestamp_ok,
            F.uuid_normalize thread_id,
            F.uuid_normalize rollout_id )
        with
        | true, Some thread_id, Some rollout_id ->
            Some (timestamp, thread_id, rollout_id)
        | _ -> None)

(* rollout_id_from_path: canonical filename only. *)
let rollout_id_from_path path =
  match path_file_name path with
  | None -> None
  | Some name -> (
      match rollout_file_name_parse name with
      | Some (_, _, rollout_id) -> Some rollout_id
      | None -> None)

let thread_id_from_rollout_path path =
  match path_file_name path with
  | None -> None
  | Some name -> (
      match rollout_file_name_parse name with
      | Some (_, thread_id, _) -> Some thread_id
      | None -> None)

(* plain_rollout_path: strip a trailing .zst from the file
   name, whatever the name is. *)
let plain_rollout_path path =
  match path_file_name path with
  | Some name when ends_with ".zst" name ->
      join_path (path_parent path)
        (String.sub name 0 (String.length name - 4))
  | _ -> path

let compressed_rollout_path path =
  let plain = plain_rollout_path path in
  plain ^ ".zst"

let is_compressed_rollout_path path =
  match path_file_name path with
  | Some name -> ends_with ".jsonl.zst" name
  | None -> false
(* ---------- zstd frame prefix decoding ---------- *)
(* xxHash64, for the zstd content checksum (low 32 bits). *)
let xxhash64 data =
  let open Int64 in
  let prime1 = 0x9E3779B185EBCA87L
  and prime2 = 0xC2B2AE3D27D4EB4FL
  and prime3 = 0x165667B19E3779F9L
  and prime4 = 0x85EBCA77C2B2AE63L
  and prime5 = 0x27D4EB2F165667C5L in
  let rotl x r = logor (shift_left x r) (shift_right_logical x (64 - r)) in
  let round acc input =
    mul (rotl (add acc (mul input prime2)) 31) prime1
  in
  let merge acc value =
    mul (logxor acc (round 0L value)) prime1 |> add prime4
  in
  let len = String.length data in
  let read64 offset =
    let value = ref 0L in
    for i = 7 downto 0 do
      value :=
        logor (shift_left !value 8)
          (of_int (Char.code data.[offset + i]))
    done;
    !value
  in
  let read32 offset =
    let value = ref 0L in
    for i = 3 downto 0 do
      value :=
        logor (shift_left !value 8)
          (of_int (Char.code data.[offset + i]))
    done;
    !value
  in
  let pos = ref 0 in
  let hash =
    if len >= 32 then begin
      let v1 = ref (add prime1 prime2)
      and v2 = ref prime2
      and v3 = ref 0L
      and v4 = ref (neg prime1) in
      while !pos + 32 <= len do
        v1 := round !v1 (read64 !pos);
        v2 := round !v2 (read64 (!pos + 8));
        v3 := round !v3 (read64 (!pos + 16));
        v4 := round !v4 (read64 (!pos + 24));
        pos := !pos + 32
      done;
      let hash =
        add
          (add (rotl !v1 1) (rotl !v2 7))
          (add (rotl !v3 12) (rotl !v4 18))
      in
      let hash = merge hash !v1 in
      let hash = merge hash !v2 in
      let hash = merge hash !v3 in
      merge hash !v4
    end
    else add prime5 0L
  in
  let hash = add hash (of_int len) in
  let hash = ref hash in
  while !pos + 8 <= len do
    let k = round 0L (read64 !pos) in
    hash := add (mul (rotl (logxor !hash k) 27) prime1) prime4;
    pos := !pos + 8
  done;
  if !pos + 4 <= len then begin
    hash :=
      add
        (mul (rotl (logxor !hash (mul (read32 !pos) prime1)) 23) prime2)
        prime3;
    pos := !pos + 4
  end;
  while !pos < len do
    hash :=
      mul
        (rotl (logxor !hash (mul (of_int (Char.code data.[!pos])) prime5)) 11)
        prime1;
    incr pos
  done;
  let hash = logxor !hash (shift_right_logical !hash 33) in
  let hash = mul hash prime2 in
  let hash = logxor hash (shift_right_logical hash 29) in
  let hash = mul hash prime3 in
  logxor hash (shift_right_logical hash 32)

(* Bounded zstd decoding for the frame shapes this partition
   can execute itself: skippable frames, raw blocks and RLE
   blocks, concatenated frames, optional content checksum
   past the bytes it returns. *)
let zstd_decode_prefix ~limit data =
  let len = String.length data in
  let out = Buffer.create (min limit 65536) in
  let invalid message = Error (io_error "InvalidData" message) in
  let truncated () =
    Error (io_error "UnexpectedEof" "incomplete zstd frame")
  in
  let byte offset = Char.code data.[offset] in
  let read_le offset count =
    let value = ref 0 in
    for i = count - 1 downto 0 do
      value := (!value lsl 8) lor byte (offset + i)
    done;
    !value
  in
  let rec frames pos =
    if Buffer.length out >= limit then Ok (Buffer.contents out)
    else if pos >= len then
      (* Decoder::new on an empty stream errors; a stream that
         ended exactly at a frame boundary is complete. *)
      if pos = 0 then truncated () else Ok (Buffer.contents out)
    else if pos + 4 > len then truncated ()
    else
      let magic = read_le pos 4 in
      if magic >= 0x184D2A50 && magic <= 0x184D2A5F then
        (* Skippable frame: 4-byte little-endian payload size. *)
        if pos + 8 > len then truncated ()
        else
          let size = read_le (pos + 4) 4 in
          if pos + 8 + size > len then truncated ()
          else frames (pos + 8 + size)
      else if magic <> 0xFD2FB528 then
        invalid "unknown zstd frame magic"
      else frame_body (pos + 4)
  and frame_body pos =
    if pos >= len then truncated ()
    else
      let descriptor = byte pos in
      let fcs_flag = descriptor lsr 6
      and single_segment = descriptor land 0x20 <> 0
      and checksum = descriptor land 0x04 <> 0
      and dictionary_flag = descriptor land 0x03 in
      let pos = pos + 1 in
      let pos = if single_segment then pos else pos + 1 in
      let dictionary_size =
        match dictionary_flag with 0 -> 0 | 1 -> 1 | 2 -> 2 | _ -> 4
      in
      let fcs_size =
        match fcs_flag with
        | 0 -> if single_segment then 1 else 0
        | 1 -> 2
        | 2 -> 4
        | _ -> 8
      in
      if pos + dictionary_size + fcs_size > len then truncated ()
      else
        let frame_start = Buffer.length out in
        blocks ~checksum ~frame_start (pos + dictionary_size + fcs_size)
  and blocks ~checksum ~frame_start pos =
    if Buffer.length out >= limit then Ok (Buffer.contents out)
    else if pos + 3 > len then truncated ()
    else
      let header = read_le pos 3 in
      let last = header land 1 = 1
      and block_type = (header lsr 1) land 3
      and block_size = header lsr 3 in
      let pos = pos + 3 in
      let finish pos =
        if not last then blocks ~checksum ~frame_start pos
        else if checksum then
          if pos + 4 > len then truncated ()
          else
            let stored = read_le pos 4 in
            let produced =
              Buffer.sub out frame_start (Buffer.length out - frame_start)
            in
            let actual =
              Int64.to_int
                (Int64.logand (xxhash64 produced) 0xffffffffL)
            in
            if stored <> actual then
              invalid "zstd content checksum mismatch"
            else frames (pos + 4)
        else frames pos
      in
      match block_type with
      | 0 ->
          (* Raw block. *)
          if pos + block_size > len then truncated ()
          else begin
            let take = min block_size (limit - Buffer.length out) in
            Buffer.add_substring out data pos take;
            if take < block_size then Ok (Buffer.contents out)
            else finish (pos + block_size)
          end
      | 2 ->
          (* RLE block: one byte repeated block_size times. *)
          if pos + 1 > len then truncated ()
          else begin
            let take = min block_size (limit - Buffer.length out) in
            Buffer.add_string out (String.make take data.[pos]);
            if take < block_size then Ok (Buffer.contents out)
            else finish (pos + 1)
          end
      | 1 ->
          invalid
            "zstd sequence-coded block requires the external decoder"
      | _ -> invalid "reserved zstd block type"
  in
  frames 0
(* ---------- rollout prefix reading (seekable_reader.rs) ---------- *)
let read_fd_capped fd limit =
  let buffer = Buffer.create (min limit 65536) in
  let chunk = Bytes.create 65536 in
  let rec go () =
    if Buffer.length buffer >= limit then Buffer.contents buffer
    else
      let want = min (Bytes.length chunk) (limit - Buffer.length buffer) in
      match Unix.read fd chunk 0 want with
      | 0 -> Buffer.contents buffer
      | read ->
          Buffer.add_subbytes buffer chunk 0 read;
          go ()
  in
  go ()

let read_file_capped path limit =
  let fd = Unix.openfile path [ Unix.O_RDONLY ] 0 in
  match read_fd_capped fd limit with
  | contents ->
      Unix.close fd;
      contents
  | exception exn ->
      Unix.close fd;
      raise exn

type rollout_source = Source_plain of string | Source_compressed of string

(* RolloutReader::open: plain sibling first, then compressed,
   four attempts with 50ms between compressed-missing retries
   (a concurrent compression/materialization window). *)
let rollout_reader_open ?(sleep = Unix.sleepf) path =
  let plain = plain_rollout_path path in
  let compressed = plain ^ ".zst" in
  let try_open candidate =
    try
      let fd = Unix.openfile candidate [ Unix.O_RDONLY ] 0 in
      Unix.close fd;
      Ok ()
    with exn -> Error (io_error_of_unix exn)
  in
  let rec attempt index =
    match try_open plain with
    | Ok () -> Ok (Source_plain plain)
    | Error error when error.io_kind <> "NotFound" -> Error error
    | Error _ -> (
        match try_open compressed with
        | Ok () -> Ok (Source_compressed compressed)
        | Error error
          when error.io_kind = "NotFound" && index < 3 ->
            sleep 0.050;
            attempt (index + 1)
        | Error error -> Error error)
  in
  attempt 0

(* read_rollout_prefix: None for nonregular files; recognized
   rollouts resolve plain/compressed siblings, a custom .zst
   decodes in place, anything else reads plain; at most
   max_bytes decoded bytes. *)
let read_rollout_prefix ?sleep ?decode path ~max_bytes =
  let metadata_not_file =
    try (Unix.stat path).Unix.st_kind <> Unix.S_REG
    with Unix.Unix_error _ -> false
  in
  if metadata_not_file then Ok None
  else
    let source =
      if rollout_id_from_path path <> None then
        rollout_reader_open ?sleep path
      else if path_extension path = Some "zst" then
        Ok (Source_compressed path)
      else Ok (Source_plain path)
    in
    match source with
    | Error error -> Error error
    | Ok source -> (
        let source_path =
          match source with
          | Source_plain p | Source_compressed p -> p
        in
        try
          let fd = Unix.openfile source_path [ Unix.O_RDONLY ] 0 in
          let finish result =
            Unix.close fd;
            result
          in
          if (Unix.fstat fd).Unix.st_kind <> Unix.S_REG then
            finish (Ok None)
          else
            match source with
            | Source_plain _ ->
                finish (Ok (Some (read_fd_capped fd max_bytes)))
            | Source_compressed _ ->
                (* The decoder consumes the compressed stream;
                   cap the input read at a generous bound derived
                   from the output limit plus frame overhead,
                   unless an injected decoder wants it whole. *)
                let input_cap =
                  match decode with
                  | Some _ -> max_int / 4
                  | None -> max_bytes + (max_bytes / 8) + 65536
                in
                let compressed = read_fd_capped fd input_cap in
                let decoded =
                  match decode with
                  | Some decode -> decode ~limit:max_bytes compressed
                  | None -> zstd_decode_prefix ~limit:max_bytes compressed
                in
                finish
                  (match decoded with
                   | Ok bytes -> Ok (Some bytes)
                   | Error error -> Error error)
        with exn -> Error (io_error_of_unix exn))
(* ---------- FeedbackAttachmentPath reading (lib.rs) ---------- *)
(* mime_guess first_or_octet_stream for the extensions feedback
   attachments carry; unknown is application/octet-stream. *)
let attachment_content_type = F.attachment_content_type

type attachment_read = {
  read_attachment : attachment option;
  read_logs : string list;
}

(* undecodable_rollout_path: the raw compressed sibling when
   decoding failed without an OS error, the error kind is
   UnexpectedEof/InvalidData/Other, and no plain rollout
   exists. *)
let undecodable_rollout_path path error =
  match rollout_id_from_path path with
  | None -> None
  | Some _ ->
      let plain = plain_rollout_path path in
      (* try_exists error counts as exists upstream
         (unwrap_or(true)): only a clean ENOENT allows it. *)
      let plain_missing =
        try
          ignore (Unix.stat plain);
          false
        with
        | Unix.Unix_error (Unix.ENOENT, _, _) -> true
        | Unix.Unix_error _ -> false
      in
      if
        (not error.io_raw_os_error)
        && List.mem error.io_kind [ "UnexpectedEof"; "InvalidData"; "Other" ]
        && plain_missing
      then Some (with_extension plain "jsonl.zst")
      else None

let read_attachment_bytes ?sleep ?decode path ~max_bytes ~known_rollout =
  let is_rollout = known_rollout || rollout_id_from_path path.F.attachment_path <> None in
  let rollout_path =
    if is_rollout then Some (plain_rollout_path path.F.attachment_path)
    else None
  in
  let logs = ref [] in
  let decoded_state =
    match rollout_path with
    | None -> `Plain_file (path.F.attachment_path, None, false)
    | Some _ -> (
        match
          read_rollout_prefix ?sleep ?decode path.F.attachment_path
            ~max_bytes:(max_bytes + 1)
        with
        | Ok (Some buffer) -> `Decoded buffer
        | Ok None ->
            `Skipped
              "feedback attachment skipped: rollout is missing or not a \
               regular file"
        | Error error -> (
            match undecodable_rollout_path path.F.attachment_path error with
            | Some raw_path -> `Plain_file (raw_path, None, true)
            | None -> `Failed error))
  in
  match decoded_state with
  | `Skipped log -> Ok { read_attachment = None; read_logs = [ log ] }
  | `Failed error -> Error error
  | (`Decoded _ | `Plain_file (_, _, _)) as state ->
      let attachment_path, effective_rollout_path, raw_rollout, buffer_result =
        match state with
        | `Decoded buffer ->
            (path.F.attachment_path, rollout_path, false, Ok (Some buffer))
        | `Plain_file (file_path, rp, raw) ->
            let result =
              try
                let stat = Unix.stat file_path in
                if stat.Unix.st_kind <> Unix.S_REG then begin
                  logs :=
                    "feedback attachment skipped: not a regular file"
                    :: !logs;
                  Ok None
                end
                else if stat.Unix.st_size > max_bytes then begin
                  logs :=
                    Printf.sprintf
                      "feedback attachment skipped: size limit exceeded \
                       bytes=%d max_bytes=%d"
                      stat.Unix.st_size max_bytes
                    :: !logs;
                  Ok None
                end
                else
                  Ok
                    (Some
                       (read_file_capped file_path (max_bytes + 1)))
              with exn -> Error (io_error_of_unix exn)
            in
            (file_path, rp, raw, result)
        | `Skipped _ | `Failed _ -> assert false
      in
      (match buffer_result with
       | Error error -> Error error
       | Ok None -> Ok { read_attachment = None; read_logs = List.rev !logs }
       | Ok (Some buffer) ->
           if String.length buffer > max_bytes then
             Ok
               {
                 read_attachment = None;
                 read_logs =
                   [
                     Printf.sprintf
                       "feedback attachment skipped: decoded size limit \
                        exceeded bytes_read=%d max_bytes=%d"
                       (String.length buffer) max_bytes;
                   ];
               }
           else
             let filename =
               match path.F.attachment_filename_override with
               | Some name -> name
               | None -> (
                   let source =
                     Option.value effective_rollout_path
                       ~default:attachment_path
                   in
                   match path_file_name source with
                   | Some name -> name
                   | None -> "extra-log.log")
             in
             let filename =
               if raw_rollout && not (ends_with ".zst" filename) then
                 filename ^ ".zst"
               else filename
             in
             let content_type =
               if known_rollout && not raw_rollout then rollout_content_type
               else
                 match path_extension filename with
                 | Some extension
                   when String.lowercase_ascii extension = "jsonl" ->
                     "text/plain"
                 | _ -> attachment_content_type filename
             in
             Ok
               {
                 read_attachment =
                   Some
                     {
                       F.filename;
                       F.content_type = Some content_type;
                       F.buffer;
                     };
                 read_logs = List.rev !logs;
               })

(* read_attachment: whole regular file within the limit;
   recognized rollouts decode. *)
let attachment_path_read ?sleep ?decode path ~max_bytes =
  read_attachment_bytes ?sleep ?decode path ~max_bytes ~known_rollout:false

(* read_rollout_attachment: a custom .zst archive (unrecognized
   name) whose decode produced nothing falls back to the exact
   compressed bytes. *)
let attachment_path_read_rollout ?sleep ?decode path ~max_bytes =
  let decoded =
    read_attachment_bytes ?sleep ?decode path ~max_bytes ~known_rollout:true
  in
  let produced =
    match decoded with
    | Ok { read_attachment = Some _; _ } -> true
    | _ -> false
  in
  if
    path_extension path.F.attachment_path = Some "zst"
    && rollout_id_from_path path.F.attachment_path = None
    && not produced
  then attachment_path_read ?sleep ?decode path ~max_bytes
  else decoded
(* ---------- daemon_logs.rs本体 ---------- *)
let daemon_max_log_bytes = M.daemon_max_log_bytes
let daemon_log_names = M.daemon_log_names

(* At most two 256KiB updater tails, suffix-major, legacy name
   is a fallback; symlinks and nonregular files are rejected
   before opening; NotFound is silent, other errors warn. *)
let daemon_log_attachments codex_home =
  let directory = join_path codex_home "app-server-daemon" in
  let attachments = ref [] in
  let warnings = ref [] in
  List.iter
    (fun suffix ->
      let rec go = function
        | [] -> ()
        | name :: rest ->
            let filename = name ^ suffix in
            let path = join_path directory filename in
            let result =
              try
                let lst = Unix.lstat path in
                if lst.Unix.st_kind <> Unix.S_REG then Ok ""
                else
                  let fd = Unix.openfile path [ Unix.O_RDONLY ] 0 in
                  let finish value =
                    Unix.close fd;
                    value
                  in
                  let stat = Unix.fstat fd in
                  if stat.Unix.st_kind <> Unix.S_REG then finish (Ok "")
                  else begin
                    let start =
                      max 0 (stat.Unix.st_size - daemon_max_log_bytes)
                    in
                    ignore (Unix.lseek fd start Unix.SEEK_SET);
                    finish (Ok (read_fd_capped fd daemon_max_log_bytes))
                  end
              with exn -> Error (io_error_of_unix exn)
            in
            (match result with
             | Ok buffer when buffer <> "" ->
                 attachments :=
                   {
                     F.filename;
                     F.content_type = Some "text/plain";
                     F.buffer;
                   }
                   :: !attachments
                 (* break: fallback, not additional *)
             | Ok _ -> go rest
             | Error error when error.io_kind = "NotFound" -> go rest
             | Error error ->
                 warnings :=
                   Printf.sprintf
                     "failed to read daemon feedback log; skipping \
                      attachment filename=%s error_kind=%s"
                     filename error.io_kind
                   :: !warnings;
                 go rest)
      in
      go daemon_log_names)
    [ ""; ".previous" ];
  (List.rev !attachments, List.rev !warnings)
(* ---------- guardian.rs本体 ---------- *)
type guardian_review_record = M.guardian_review_record = {
  record_id : string;
  thread_id : string;
  record : string;
}

type guardian_review_failures = {
  failures_attachment : attachment option;
  failures_thread_ids : string list;
  failures_discarded_records : int;
}

let guardian_persist_timeout_secs = 0.250
let max_guardian_review_records = M.max_guardian_review_records

let max_guardian_review_records_per_thread =
  M.max_guardian_review_records_per_thread

let max_guardian_review_bytes = M.max_guardian_review_bytes

(* Process-wide retained records (upstream static RECORDS). *)
let guardian_records_global = ref M.review_records_empty
let guardian_records_mutex = Mutex.create ()

let review_records_snapshot_typed state thread_ids =
  let wanted id = List.mem id thread_ids in
  let buffer =
    state.M.records
    |> List.filter (fun r -> wanted r.thread_id)
    |> List.map (fun r -> r.record ^ "\n")
    |> String.concat ""
  in
  let attachment =
    if buffer = "" then None
    else
      Some
        {
          F.filename = "auto-review-failures.jsonl";
          F.content_type = Some "application/x-ndjson";
          F.buffer;
        }
  in
  let seen = ref [] in
  let ordered =
    List.rev state.M.records
    |> List.filter (fun r ->
           wanted r.thread_id
           && not (List.mem r.thread_id !seen)
           && (seen := r.thread_id :: !seen; true))
    |> List.map (fun r -> r.thread_id)
  in
  {
    failures_attachment = attachment;
    failures_thread_ids = ordered;
    failures_discarded_records = state.M.discarded_records;
  }

(* record_guardian_review_failure: retain in memory first, then
   persist under the 250ms timeout; anything but success warns
   verbatim and keeps the in-memory fallback.  The persist arm
   runs on its own thread so a busy store cannot delay review
   completion past the timeout. *)
let record_guardian_review_failure ?persist
    ?(persist_timeout = guardian_persist_timeout_secs) record =
  with_mutex guardian_records_mutex (fun () ->
      guardian_records_global :=
        M.review_records_push !guardian_records_global record);
  match persist with
  | None -> []
  | Some persist ->
      let outcome = ref None in
      let outcome_mutex = Mutex.create () in
      let worker =
        Thread.create
          (fun () ->
            let result =
              try persist record with _ -> Error "persist failed"
            in
            with_mutex outcome_mutex (fun () -> outcome := Some result))
          ()
      in
      let deadline = Unix.gettimeofday () +. persist_timeout in
      let rec wait () =
        let done_ =
          with_mutex outcome_mutex (fun () -> !outcome <> None)
        in
        if done_ then ()
        else if Unix.gettimeofday () >= deadline then ()
        else begin
          Unix.sleepf 0.001;
          wait ()
        end
      in
      wait ();
      let result = with_mutex outcome_mutex (fun () -> !outcome) in
      (match result with
       | Some (Ok ()) ->
           Thread.join worker;
           []
       | _ ->
           (* Timed out or failed: the worker is detached, as a
              dropped tokio timeout future leaves the store to
              finish or abandon the write on its own. *)
           [
             "failed to persist Guardian feedback; retaining an \
              in-memory fallback";
           ])

(* guardian_review_failures: persisted records merged with the
   in-memory fallback, sorted by id, deduped, re-retained under
   the caps; the discarded count describes only the fallback. *)
let guardian_review_failures ?list_persisted thread_ids =
  let fallback =
    with_mutex guardian_records_mutex (fun () -> !guardian_records_global)
  in
  match list_persisted with
  | None -> (review_records_snapshot_typed fallback thread_ids, [])
  | Some list_persisted -> (
      match (try list_persisted () with _ -> Error "list failed") with
      | Error _ ->
          ( review_records_snapshot_typed fallback thread_ids,
            [ "failed to load persisted Guardian feedback" ] )
      | Ok persisted ->
          let records = persisted @ fallback.M.records in
          let records =
            List.sort
              (fun a b -> String.compare a.record_id b.record_id)
              records
          in
          let records =
            List.fold_left
              (fun acc record ->
                match acc with
                | previous :: _ when previous.record_id = record.record_id ->
                    acc
                | _ -> record :: acc)
              [] records
            |> List.rev
          in
          let retained =
            List.fold_left M.review_records_push M.review_records_empty
              records
          in
          let retained =
            { retained with M.discarded_records = fallback.M.discarded_records }
          in
          (review_records_snapshot_typed retained thread_ids, []))
(* ---------- upload.rs本体 (send path) ---------- *)
type envelope_kind = F.envelope_kind = Event_kind | Attachment_kind
type send_outcome = F.send_outcome

(* The send seam: one HTTP attempt with its timeout, returning
   the response status/headers or the transport failure class.
   Default rides the sqrequest engine. *)
type send_fn = timeout:float -> T.http_request -> send_outcome

let default_send ~timeout:_ request = F.default_send request

let envelope_request = F.envelope_request
let sentry_rate_limit_delay = F.sentry_rate_limit_delay
let parse_retry_after = F.parse_retry_after
let default_rate_limit_secs = F.default_rate_limit_secs

(* send_envelope: shared deadline; the event (core) is never
   replayed, attachments retry at most twice (250ms, 500ms) on
   408/429/5xx or timeout/connect/request/body transport
   later submission. *)
let send_envelope ~send ~now ~sleep dsn body kind ~deadline ~rate_limited =
  let retry_delays = ref [ 0.250; 0.500 ] in
  let rec loop () =
    let timeout = deadline -. now () in
    if timeout <= 0.0 then
      Error
        (io_error "Other" "feedback upload deadline exceeded")
    else
      let response = send ~timeout (envelope_request dsn body) in
      let quota_stop =
        match response with
        | F.Responded { status; headers } ->
            let quota =
              sentry_rate_limit_delay
                (F.header_values headers "x-sentry-rate-limits")
            in
            (match quota with Some d when d <> 0.0 -> true | _ -> false)
            || (status >= 200 && status < 300
                &&
                match F.header_values headers "retry-after" with
                | value :: _ -> (
                    match parse_retry_after ~now_epoch:(now ()) value with
                    | None -> true
                    | Some d -> d <> 0.0)
                | [] -> false)
        | F.Transport_failed _ -> false
      in
      if quota_stop then begin
        rate_limited := true;
        finish response
      end
      else
        let retryable =
          match response with
          | F.Responded { status; _ } ->
              status = 408 || status = 429
              || (status >= 500 && status <= 599)
          | F.Transport_failed e ->
              e.F.is_timeout
              || ((not e.F.has_failure_class)
                  && (e.F.is_connect || e.F.is_request || e.F.is_body))
        in
        if kind = Event_kind || not retryable then finish response
        else
          let retry_delay =
            match !retry_delays with
            | d :: rest ->
                retry_delays := rest;
                Some d
            | [] -> None
          in
          let rate_limit_exhausted =
            match response with
            | F.Responded { status = 429; headers } ->
                retry_delay = None
                || F.header_values headers "retry-after" = []
            | _ -> false
          in
          if rate_limit_exhausted then begin
            rate_limited := true;
            finish response
          end
          else
            match retry_delay with
            | None -> finish response
            | Some retry_delay ->
                let retry_after =
                  match response with
                  | F.Responded { headers; _ } -> (
                      match F.header_values headers "retry-after" with
                      | value :: _ ->
                          Some
                            (match
                               parse_retry_after ~now_epoch:(now ()) value
                             with
                             | Some d -> d
                             | None -> deadline -. now ())
                      | [] -> None)
                  | F.Transport_failed _ -> None
                in
                let delay =
                  max retry_delay (Option.value retry_after ~default:0.0)
                in
                if delay >= deadline -. now () then begin
                  rate_limited := true;
                  finish response
                end
                else begin
                  sleep delay;
                  loop ()
                end
  and finish = function
    | F.Responded { status; _ } -> Ok status
    | F.Transport_failed e ->
        (* Transport error strings can contain credential-bearing
           URLs: the class summary is all that crosses. *)
        Error
          (io_error "Other"
             (Printf.sprintf
                "failed to upload feedback to Sentry: feedback transport \
                 failed: class=%s, timeout=%b, connect=%b, request=%b, \
                 body=%b"
                (if e.F.has_failure_class then "Some" else "None")
                e.F.is_timeout e.F.is_connect e.F.is_request e.F.is_body))
  in
  loop ()

(* encode_envelope / encode_attachment_envelope over the
   shaping layer (gzip, raw reuse when gzip does not shrink). *)
let encode_envelope = F.encode_envelope
let encode_attachment_envelope = F.encode_attachment_envelope
(* ---------- rollout_archive.rs本体 ---------- *)
type archive_error = F.archive_error

(* upload_archive: path rollouts first (read errors skip the
   entry), then buffered rollouts; no entries is Ok None.  The
   compressed stream is budget-checked at max_bytes, then the
   Sentry framing measure.  Path reads go through the real
   attachment reader, so compressed siblings decode. *)
let upload_archive ?sleep ?decode ~event_id ~paths rollouts ~max_bytes =
  let tar = Buffer.create 8192 in
  let filenames = ref [] in
  let logs = ref [] in
  List.iter
    (fun path ->
      match attachment_path_read ?sleep ?decode path ~max_bytes with
      | Ok { read_attachment = Some rollout; read_logs } ->
          logs := read_logs @ !logs;
          F.append_rollout tar filenames rollout ~max_bytes
      | Ok { read_attachment = None; read_logs } ->
          logs := read_logs @ !logs
      | Error error ->
          logs :=
            Printf.sprintf "failed to read rollout; skipping attachment: %s"
              error.io_message
            :: !logs)
    paths;
  List.iter
    (fun rollout -> F.append_rollout tar filenames rollout ~max_bytes)
    rollouts;
  if !filenames = [] then (Ok None, List.rev !logs)
  else begin
    Buffer.add_string tar (String.make 1024 '\x00');
    let archive = Codex_compress.gzip_compress (Buffer.contents tar) in
    if String.length archive > max_bytes then
      ( Error
          {
            F.archive_error_message =
              "compressed rollout archive exceeds the size limit";
            F.archive_error_file_too_large = true;
          },
        List.rev !logs )
    else
      let attachment =
        {
          F.filename = "rollouts.tar.gz";
          F.content_type = Some "application/gzip";
          F.buffer = archive;
        }
      in
      let framing =
        String.length
          (F.envelope_to_bytes ~timestamp:0.0 ~event_id
             [ F.Attachment_item { attachment with F.buffer = "" } ])
      in
      let archive_bytes = String.length archive in
      let digits =
        let rec go value acc =
          if value >= 10 then go (value / 10) (acc + 1) else acc
        in
        go archive_bytes 0
      in
      if framing + archive_bytes + digits > max_bytes then
        ( Error
            {
              F.archive_error_message =
                "rollout archive envelope exceeds the size limit";
              F.archive_error_file_too_large = true;
            },
          List.rev !logs )
      else (Ok (Some attachment), List.rev !logs)
  end

(* upload_rollouts: selected+images+omissions in one archive;
   a FileTooLarge archive with optional images/omissions
   retries without them; any other failure uploads the
   lazy attachment thunks in upload order. *)
let upload_rollout_thunks ?sleep ?decode ~event_id ~paths rollouts ~max_bytes
    =
  let optional =
    (match rollouts.F.rollout_images with Some a -> [ a ] | None -> [])
    @ (match rollouts.F.rollout_omissions with
       | Some a -> [ a ]
       | None -> [])
  in
  let archive, logs =
    upload_archive ?sleep ?decode ~event_id ~paths
      (rollouts.F.selected_rollouts @ optional)
      ~max_bytes
  in
  let archive, logs =
    match archive with
    | Error error
      when error.F.archive_error_file_too_large && optional <> [] ->
        let archive, retry_logs =
          upload_archive ?sleep ?decode ~event_id ~paths
            rollouts.F.selected_rollouts ~max_bytes
        in
        ( archive,
          logs
          @ [
              Printf.sprintf
                "retrying rollout archive without optional images: %s"
                error.F.archive_error_message;
            ]
          @ retry_logs )
    | other -> (other, logs)
  in
  match archive with
  | Ok None -> ([], logs)
  | Ok (Some attachment) -> ([ (fun () -> Ok attachment) ], logs)
  | Error error ->
      let buffered =
        List.map
          (fun attachment () -> Ok attachment)
          (rollouts.F.selected_rollouts @ optional)
      in
      let path_thunks =
        List.map
          (fun path () ->
            match attachment_path_read ?sleep ?decode path ~max_bytes with
            | Ok { read_attachment = Some attachment; _ } -> Ok attachment
            | Ok { read_attachment = None; _ } ->
                Error
                  "feedback attachment is not a regular file or exceeds \
                   the size limit"
            | Error read_error -> Error read_error.io_message)
          paths
      in
      ( buffered @ path_thunks,
        logs
        @ [
            Printf.sprintf
              "rollout archiving failed; uploading individual attachments: \
               %s"
              error.F.archive_error_message;
          ] )
(* ---------- upload_feedback / save_feedback (lib.rs) ---------- *)
type upload_options = {
  classification : string;
  reason : string option;
  client_tags : (string * string) list option;
  include_logs : bool;
  rollouts : feedback_rollouts;
  extra_attachments : attachment list;
  extra_attachment_paths : attachment_path list;
  session_source : string option;
  logs_override : string option;
}

type upload_result = {
  upload_outcome : (unit, string) result;
  uploaded_attachments : int;
  upload_logs : string list;
}

(* feedback_attachments: partition path metadata without
   reading files; generated diagnostics first (logs, extra,
   diagnostics), then the rollout archive, then remaining
   diagnostic paths in caller order.  Each entry is a thunk so
   files are read only when their turn comes. *)
let feedback_attachment_thunks ?sleep ?decode snapshot ~event_id
    (options : upload_options) =
  let rollout_paths, diagnostic_paths =
    List.partition
      (fun path -> rollout_id_from_path path.F.attachment_path <> None)
      options.extra_attachment_paths
  in
  let has_rollouts =
    options.rollouts.F.selected_rollouts <> []
    || options.rollouts.F.rollout_images <> None
    || options.rollouts.F.rollout_omissions <> None
    || rollout_paths <> []
  in
  let archive_thunks, archive_logs =
    if has_rollouts then
      upload_rollout_thunks ?sleep ?decode ~event_id ~paths:rollout_paths
        options.rollouts ~max_bytes:max_decoded_upload_bytes
    else ([], [])
  in
  let logs_attachment =
    if options.include_logs then
      [ snapshot_log_attachment snapshot options.logs_override ]
    else []
  in
  let diagnostics_attachment =
    match
      snapshot_diagnostics_attachment_text snapshot
        ~include_logs:options.include_logs
    with
    | Some text ->
        [
          {
            F.filename = feedback_diagnostics_attachment_filename;
            F.content_type = Some "text/plain";
            F.buffer = text;
          };
        ]
    | None -> []
  in
  let generated =
    List.map
      (fun attachment () -> Ok attachment)
      (logs_attachment @ options.extra_attachments @ diagnostics_attachment)
  in
  let diagnostic_thunks =
    List.map
      (fun path () ->
        match
          attachment_path_read ?sleep ?decode path
            ~max_bytes:max_decoded_upload_bytes
        with
        | Ok { read_attachment = Some attachment; _ } -> Ok attachment
        | Ok { read_attachment = None; _ } ->
            Error
              "feedback attachment is not a regular file or exceeds the \
               size limit"
        | Error error -> Error error.io_message)
      diagnostic_paths
  in
  (generated @ archive_thunks @ diagnostic_thunks, archive_logs)

(* upload_feedback_with_dsn: accept the event before reading
   diagnostics; all envelopes share one deadline; on_accepted
   fires with the report id once the event is accepted, before
   attachments; attachment failures are collected, not fatal
   until the end. *)
let upload_feedback_with_dsn ?sleep ?decode ~send ~now ~sleep_fn ~cli_version
    snapshot (options : upload_options) ~dsn_text ~deadline ~on_accepted =
  let started_at = now () in
  match F.parse_dsn dsn_text with
  | Error error ->
      {
        upload_outcome = Error ("invalid DSN: " ^ error);
        uploaded_attachments = 0;
        upload_logs = [];
      }
  | Ok dsn ->
      let event =
        snapshot_feedback_event snapshot ~cli_version
          ~classification:options.classification ~reason:options.reason
          ~client_tags:options.client_tags
          ~session_source:options.session_source
      in
      let report_id = event.F.event_id in
      let event_body, event_bytes =
        encode_envelope ~timestamp:(now ()) ~event_id:report_id
          [ F.Event_item event ]
      in
      if event_bytes > max_event_bytes then
        {
          upload_outcome = Error "feedback event exceeds the size limit";
          uploaded_attachments = 0;
          upload_logs = [];
        }
      else
        let rate_limited = ref false in
        (match
           send_envelope ~send ~now ~sleep:sleep_fn dsn event_body
             Event_kind ~deadline ~rate_limited
         with
         | Error error ->
             {
               upload_outcome = Error error.io_message;
               uploaded_attachments = 0;
               upload_logs = [];
             }
         | Ok status when status < 200 || status >= 300 ->
             {
               upload_outcome =
                 Error
                   (Printf.sprintf
                      "Sentry rejected feedback upload with HTTP status %s"
                      (U.http_status_display status));
               uploaded_attachments = 0;
               upload_logs = [];
             }
         | Ok _ ->
             on_accepted report_id;
             let thunks, archive_logs =
               feedback_attachment_thunks ?sleep ?decode snapshot
                 ~event_id:report_id options
             in
             let logs = ref archive_logs in
             let uploaded = ref 0 in
             let attachments_failed = ref false in
             let rec go = function
               | [] -> ()
               | thunk :: rest ->
                   if !rate_limited || now () >= deadline then begin
                     attachments_failed := true;
                     logs :=
                       Printf.sprintf
                         "remaining feedback attachments skipped reason=%s"
                         (if !rate_limited then "rate limit"
                          else "upload deadline")
                       :: !logs
                   end
                   else
                     let attachment = thunk () in
                     if now () >= deadline then begin
                       attachments_failed := true;
                       logs :=
                         "remaining feedback attachments skipped: upload \
                          deadline reached while reading attachment"
                         :: !logs
                     end
                     else begin
                       let result =
                         match attachment with
                         | Error message -> Error (None, message)
                         | Ok attachment -> (
                             match
                               encode_attachment_envelope
                                 ~timestamp:(now ()) ~event_id:report_id
                                 attachment
                             with
                             | Error message -> Error (None, message)
                             | Ok body -> (
                                 match
                                   send_envelope ~send ~now
                                     ~sleep:sleep_fn dsn body Attachment_kind
                                     ~deadline ~rate_limited
                                 with
                                 | Error error ->
                                     Error (None, error.io_message)
                                 | Ok status
                                   when status >= 200 && status < 300 ->
                                     Ok ()
                                 | Ok status ->
                                     Error
                                       ( Some status,
                                         "Sentry rejected attachment" )))
                       in
                       (match result with
                        | Ok () -> incr uploaded
                        | Error (status, message) ->
                            attachments_failed := true;
                            logs :=
                              Printf.sprintf
                                "feedback attachment upload failed; \
                                 continuing status=%s error=%s"
                                (match status with
                                 | Some status -> string_of_int status
                                 | None -> "none")
                                message
                              :: !logs);
                       go rest
                     end
             in
             go thunks;
             let elapsed_ms =
               int_of_float ((now () -. started_at) *. 1000.0)
             in
             logs :=
               Printf.sprintf
                 "feedback event uploaded to Sentry thread_id=%s \
                  uploaded_attachments=%d attachments_failed=%b \
                  elapsed_ms=%d"
                 snapshot.snapshot_thread_id !uploaded !attachments_failed
                 elapsed_ms
               :: !logs;
             {
               upload_outcome =
                 (if !attachments_failed then
                    Error
                      "feedback report was accepted, but some attachments \
                       failed to upload"
                  else Ok ());
               uploaded_attachments = !uploaded;
               upload_logs = List.rev !logs;
             })

let upload_feedback ?sleep ?decode ~send ~now ~sleep_fn ~cli_version snapshot
    options ~on_accepted =
  upload_feedback_with_dsn ?sleep ?decode ~send ~now ~sleep_fn ~cli_version
    snapshot options ~dsn_text:F.sentry_dsn
    ~deadline:(now () +. upload_timeout_secs) ~on_accepted

(* save_feedback: atomically save the consent-selected report
   and attachments without uploading; existing paths are
   rejected and failures never publish a partial archive.
   inside the archive writer. *)
let save_feedback ~now ~cli_version snapshot (options : upload_options) ~path
    =
  let event =
    snapshot_feedback_event snapshot ~cli_version
      ~classification:options.classification ~reason:options.reason
      ~client_tags:options.client_tags
      ~session_source:options.session_source
  in
  let report =
    J.to_string (F.event_to_json ~timestamp:(now ()) event)
  in
  if String.length report > max_event_bytes then
    Error "feedback event exceeds the size limit"
  else
    let logs =
      if options.include_logs then
        [ snapshot_log_attachment snapshot options.logs_override ]
      else []
    in
    let diagnostics =
      match
        snapshot_diagnostics_attachment_text snapshot
          ~include_logs:options.include_logs
      with
      | Some text ->
          [
            {
              F.filename = feedback_diagnostics_attachment_filename;
              F.content_type = Some "text/plain";
              F.buffer = text;
            };
          ]
      | None -> []
    in
    let inputs =
      List.map
        (fun attachment -> F.Archive_owned attachment)
        (logs @ options.extra_attachments @ diagnostics)
      @ List.map
          (fun path -> F.Archive_path path)
          options.extra_attachment_paths
    in
    F.save_feedback_archive ~path ~report ~attachments:inputs
      ~rollouts:options.rollouts ~limits:F.default_archive_limits
(* ---------- report_upload.rs本体 ---------- *)
type feedback_delivery = F.feedback_delivery =
  | Accepted of { retry_after : float option }
  | Rejected of { status : int; retry_after : float option }
  | Unconfirmed

let report_part_upload_timeout_secs = F.report_part_upload_timeout_secs

type feedback_transport = { transport_dsn : F.dsn }

(* FeedbackTransport::new: DSN parse failure is the verbatim
   invalid-feedback-DSN wording. *)
let feedback_transport_new () =
  match F.parse_dsn F.sentry_dsn with
  | Ok dsn -> Ok { transport_dsn = dsn }
  | Error _ -> Error "invalid feedback DSN"

(* One attempt, no retries; callers own retry decisions and
   retain the same bytes. *)
let feedback_transport_send ~send ~now transport envelope =
  let send_once request =
    send ~timeout:report_part_upload_timeout_secs request
  in
  F.feedback_transport_send ~send:send_once ~now transport.transport_dsn
    envelope

(* prepare_report_event: stable caller UUID as event id; auth
   tags retained only when this report's caller supplied them. *)
let prepare_report_event snapshot ~cli_version ~report_id ~classification
    ~reason ~client_tags ~session_source ~timestamp =
  F.prepare_report_event (snapshot_to_shaping snapshot) ~cli_version
    ~report_id ~classification ~reason ~client_tags ~session_source
    ~timestamp

let prepare_report_attachment = F.prepare_report_attachment
(* ---------- registry ---------- *)
let registry =
  [
    "lib::ROLLOUT_CONTENT_TYPE"; "lib::ROLLOUT_IMAGES_FILENAME"; "lib::ROLLOUT_IMAGE_OMISSIONS_FILENAME";
    "FeedbackRequestSnapshot::from_tags"; "lib::emit_feedback_request_tags"; "lib::emit_feedback_request_tags_with_auth_env";
    "CodexFeedback::report_failure"; "CodexFeedback::default"; "CodexFeedback::new";
    "CodexFeedback::with_capacity"; "CodexFeedback::make_writer"; "CodexFeedback::logger_layer";
    "CodexFeedback::metadata_layer"; "CodexFeedback::snapshot"; "FeedbackInner::new";
    "FeedbackMakeWriter::make_writer"; "FeedbackWriter::write"; "FeedbackWriter::flush";
    "RingBuffer::new"; "RingBuffer::push_bytes"; "RingBuffer::snapshot_bytes";
    "FeedbackAttachmentPath::undecodable_rollout_path"; "FeedbackAttachmentPath::read_attachment"; "FeedbackAttachmentPath::read_rollout_attachment";
    "FeedbackAttachmentPath::read_attachment_bytes"; "FeedbackSnapshot::refresh_logs"; "FeedbackSnapshot::feedback_event";
    "FeedbackSnapshot::log_attachment"; "FeedbackSnapshot::feedback_diagnostics"; "FeedbackSnapshot::with_feedback_diagnostics";
    "FeedbackSnapshot::feedback_diagnostics_attachment_text"; "FeedbackSnapshot::upload_feedback"; "FeedbackSnapshot::save_feedback";
    "FeedbackSnapshot::upload_feedback_with_dsn"; "FeedbackSnapshot::upload_tags"; "FeedbackSnapshot::feedback_attachments";
    "lib::display_classification"; "FeedbackMetadataLayer::on_event"; "FeedbackTagsVisitor::record_i64";
    "FeedbackTagsVisitor::record_u64"; "FeedbackTagsVisitor::record_bool"; "FeedbackTagsVisitor::record_f64";
    "FeedbackTagsVisitor::record_str"; "FeedbackTagsVisitor::record_debug"; "archive::Limits::default";
    "archive::BudgetWriter::write"; "archive::BudgetWriter::flush"; "archive::save";
    "rollout_archive::upload_archive"; "rollout_archive::upload_rollouts"; "rollout_archive::append_rollout";
    "upload::envelope_request"; "upload::send_envelope"; "upload::sentry_rate_limit_delay";
    "upload::parse_retry_after"; "upload::encode_envelope"; "upload::encode_attachment_envelope";
    "upload::CountingWriter::write"; "upload::CountingWriter::flush"; "report_upload::FeedbackTransport::new";
    "report_upload::FeedbackTransport::send"; "report_upload::FeedbackSnapshot::prepare_report_event"; "report_upload::prepare_report_attachment";
    "report_upload::prepare_envelope"; "daemon_logs::daemon_log_attachments"; "feedback_diagnostics::FeedbackDiagnostics::new";
    "feedback_diagnostics::FeedbackDiagnostics::collect_from_env"; "feedback_diagnostics::FeedbackDiagnostics::collect_from_pairs"; "feedback_diagnostics::FeedbackDiagnostics::is_empty";
    "feedback_diagnostics::FeedbackDiagnostics::diagnostics"; "feedback_diagnostics::FeedbackDiagnostics::attachment_text"; "guardian::ReviewRecords::push";
    "guardian::ReviewRecords::snapshot"; "guardian::record_guardian_review_failure"; "guardian::guardian_review_failures";
    "rollout::read_rollout_prefix"; "rollout::rollout_id_from_path"; "rollout::plain_rollout_path";
  ]

let registry_count = List.length registry
