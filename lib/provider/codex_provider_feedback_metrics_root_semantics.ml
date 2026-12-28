(* Completeness deepening round 10 (2026-12-24): feedback +
   metrics root supply shallow surface, semantic 1:1 at 52baeae.

   What the generic engine still only pinned in
   codex_provider_surface_telemetry (11 feedback entries) and
   codex_provider_census_analytics (15 feedback/otel entries) was
   the feedback本体 (daemon log tails, connectivity diagnostics,
   guardian review-failure retention, request-tag emission,
   logger/metadata layers, rollout attachment reading, snapshot
   refresh/diagnostics) and the otel metrics client本体
   (counter/gauge/duration/observable admission with validation
   order, analytics-consent gate, new_with_exporters resource /
   exporter / temporality / catalog-lookup construction,
   with_v2_reader exponential-histogram view, runtime-metrics
   from_snapshot aggregation, session log_request, catalog
   dispatch_target, tag validation, global-recording disable).
   Effectful sends, SDK exporters and DB persistence stay with the
   wiring modules; every decision those calls depend on is
   computed here over supplied state, with outcomes injected so
   the ladders are executable.  Copy complete first; literals
   verbatim.  Credential values never cross the JSON boundary:
   proxy environment values and exporter header values are
   presence/shape only (the typed collect_from_pairs本体 keeps
   upstream verbatim values for in-process callers).

   JSON boundary convention (as registered): registry entries
   carry no [self], so adapters run over the default supplied
   state (empty feedback ring/tags, default diagnostics, active
   metrics client with no statsig settings) unless a parameter
   object carries supplied state. *)

module J = Codex_json
module S = Codex_provider_shallow_semantics
module F = Codex_sentry_feedback

(* ---------- small helpers (copy-style) ---------- *)

let starts_with prefix s =
  let lp = String.length prefix in
  String.length s >= lp && String.sub s 0 lp = prefix

let ends_with suffix s =
  let ls = String.length suffix and n = String.length s in
  n >= ls && String.sub s (n - ls) ls = suffix

let string_of_json = function J.Str s -> Some s | _ -> None
let string_or_empty j = Option.value (string_of_json j) ~default:""
let bool_of_json default = function J.Bool b -> b | _ -> default
let opt_string_json = function Some s -> J.str s | None -> J.Null
let field name j = J.get name j
let field_or_null name j = Option.value (J.get name j) ~default:J.Null

let int64_of_json default = function
  | J.Num n -> Option.value (Int64.of_string_opt n) ~default
  | _ -> default

let float_of_json default = function
  | J.Num n -> Option.value (float_of_string_opt n) ~default
  | _ -> default

let pairs_of_json j =
  match j with
  | J.Obj fields ->
      List.filter_map
        (fun (k, v) -> Option.map (fun s -> (k, s)) (string_of_json v))
        fields
  | J.Arr xs ->
      List.filter_map
        (function
          | J.Arr [ J.Str k; J.Str v ] -> Some (k, v)
          | J.Obj _ as o -> (
              match (J.get_string "key" o, J.get_string "value" o) with
              | Some k, Some v -> Some (k, v)
              | _ -> None)
          | _ -> None)
        xs
  | _ -> []

let pairs_to_json pairs =
  J.obj (List.map (fun (k, v) -> (k, J.str v)) pairs)

let sort_pairs pairs =
  List.sort (fun (a, _) (b, _) -> String.compare a b) pairs

(* ---------- feedback constants ---------- *)

let daemon_max_log_bytes = 256 * 1024
let daemon_log_names =
  [ "daemon-updater.stderr.log"; "app-server-updater.stderr.log" ]

let feedback_diagnostics_attachment_filename =
  "codex-connectivity-diagnostics.txt"

let proxy_env_vars =
  [ "HTTP_PROXY"; "http_proxy"; "HTTPS_PROXY"; "https_proxy"; "ALL_PROXY";
    "all_proxy" ]

let guardian_persist_timeout_ms = 250
let max_guardian_review_records = 64
let max_guardian_review_records_per_thread = 8
let max_guardian_review_bytes = 8 * 1024 * 1024
let feedback_tags_target = "feedback_tags"
let hook_timing_target = "codex_hook_timing"
let rollout_content_type = "application/jsonl"

(* ---------- daemon_logs.rs ---------- *)

type daemon_file_state = {
  symlink_is_file : bool;
  is_file : bool;
  len : int;
  buffer : string;
  error_kind : string option;
}

(* daemon_log_attachments ladder over supplied file states:
   suffix-major order, legacy name is a fallback (break on first
   non-empty), symlinks/non-regular files read as empty, tail is
   capped at 256 KiB, NotFound is silent, other errors warn
   verbatim and skip. *)
let daemon_log_attachments_of_states ~codex_home ~states =
  let attachments = ref [] in
  let warnings = ref [] in
  List.iter
    (fun suffix ->
      let rec go = function
        | [] -> ()
        | name :: rest ->
            let filename = name ^ suffix in
            let state = List.assoc_opt filename states in
            let result =
              match state with
              | None -> Error "NotFound"
              | Some st -> (
                  match st.error_kind with
                  | Some kind -> Error kind
                  | None ->
                      if not st.symlink_is_file then Ok ""
                      else if not st.is_file then Ok ""
                      else
                        let start =
                          max 0 (st.len - daemon_max_log_bytes)
                        in
                        let available =
                          String.length st.buffer - start
                        in
                        if available <= 0 then Ok ""
                        else
                          Ok
                            (String.sub st.buffer start
                               (min daemon_max_log_bytes available)))
            in
            (match result with
             | Ok buffer when buffer <> "" ->
                 attachments :=
                   J.obj
                     [ ("filename", J.str filename);
                       ("content_type", J.str "text/plain");
                       ("buffer", J.str buffer);
                       ("buffer_len", J.int (String.length buffer));
                       ( "path",
                         J.str
                           (codex_home ^ "/app-server-daemon/" ^ filename) )
                     ]
                   :: !attachments
                 (* break: fallback, not additional *)
             | Ok _ -> go rest
             | Error "NotFound" -> go rest
             | Error kind ->
                 warnings :=
                   J.obj
                     [ ("filename", J.str filename);
                       ("error_kind", J.str kind);
                       ( "message",
                         J.str
                           "failed to read daemon feedback log; skipping \
                            attachment" ) ]
                   :: !warnings;
                 go rest)
      in
      go daemon_log_names)
    [ ""; ".previous" ];
  J.obj
    [ ("attachments", J.arr (List.rev !attachments));
      ("warnings", J.arr (List.rev !warnings)) ]

(* Real filesystem arm: fixed names only, lstat rejects symlinks
   and non-regular files before opening, seek to the tail. *)
let daemon_file_state_of_disk path =
  try
    let lst = Unix.lstat path in
    if lst.Unix.st_kind <> Unix.S_REG then
      Some
        { symlink_is_file = false; is_file = false; len = 0; buffer = "";
          error_kind = None }
    else
      let fd = Unix.openfile path [ Unix.O_RDONLY ] 0 in
      let st = Unix.fstat fd in
      if st.Unix.st_kind <> Unix.S_REG then begin
        Unix.close fd;
        Some
          { symlink_is_file = true; is_file = false; len = 0; buffer = "";
            error_kind = None }
      end
      else begin
        let len = st.Unix.st_size in
        let start = max 0 (len - daemon_max_log_bytes) in
        ignore (Unix.lseek fd start Unix.SEEK_SET);
        let want = min daemon_max_log_bytes (len - start) in
        let buf = Bytes.create want in
        let rec read_all off =
          if off >= want then off
          else
            let n = Unix.read fd buf off (want - off) in
            if n = 0 then off else read_all (off + n)
        in
        let got = read_all 0 in
        Unix.close fd;
        Some
          { symlink_is_file = true; is_file = true; len;
            buffer = String.make start '\000' ^ Bytes.sub_string buf 0 got;
            error_kind = None }
      end
  with
  | Unix.Unix_error (Unix.ENOENT, _, _) -> None
  | Unix.Unix_error (err, _, _) ->
      Some
        { symlink_is_file = true; is_file = true; len = 0; buffer = "";
          error_kind = Some (Unix.error_message err) }

let daemon_log_attachments codex_home =
  let states =
    List.concat_map
      (fun suffix ->
        List.filter_map
          (fun name ->
            let filename = name ^ suffix in
            Option.map
              (fun st -> (filename, st))
              (daemon_file_state_of_disk
                 (codex_home ^ "/app-server-daemon/" ^ filename)))
          daemon_log_names)
      [ ""; ".previous" ]
  in
  daemon_log_attachments_of_states ~codex_home ~states

(* ---------- feedback_diagnostics.rs ---------- *)

type feedback_diagnostic = { headline : string; details : string list }

(* collect_from_pairs: proxy vars in fixed order, values verbatim
   (typed本体; the JSON adapter redacts). *)
let collect_diagnostics_from_pairs pairs =
  let details =
    List.filter_map
      (fun key ->
        Option.map
          (fun value -> Printf.sprintf "%s = %s" key value)
          (List.assoc_opt key pairs))
      proxy_env_vars
  in
  if details = [] then []
  else
    [ { headline =
          "Proxy environment variables are set and may affect connectivity.";
        details } ]

let diagnostics_to_json diagnostics =
  J.obj
    [ ( "diagnostics",
        J.arr
          (List.map
             (fun d ->
               J.obj
                 [ ("headline", J.str d.headline);
                   ("details", J.arr (List.map J.str d.details)) ])
             diagnostics) );
      ("is_empty", J.bool (diagnostics = []));
      ( "attachment_filename",
        J.str feedback_diagnostics_attachment_filename ) ]

(* attachment_text: None when empty, else the headline/details
   outline joined by '\n' with no trailing newline. *)
let attachment_text_of_diagnostics diagnostics =
  match diagnostics with
  | [] -> None
  | _ ->
      let lines =
        [ "Connectivity diagnostics"; "" ]
        @ List.concat_map
            (fun d ->
              ("- " ^ d.headline)
              :: List.map (fun detail -> "  - " ^ detail) d.details)
            diagnostics
      in
      Some (String.concat "\n" lines)

let diagnostics_of_json j =
  match field "diagnostics" j with
  | Some (J.Arr xs) ->
      List.map
        (fun d ->
          { headline = string_or_empty (field_or_null "headline" d);
            details =
              (match field "details" d with
               | Some (J.Arr ds) -> List.filter_map string_of_json ds
               | _ -> []) })
        xs
  | _ -> []

(* ---------- guardian.rs review-failure retention ---------- *)

type guardian_review_record = {
  record_id : string;
  thread_id : string;
  record : string;
}

type review_records = {
  records : guardian_review_record list;
  bytes : int;
  discarded_records : int;
}

let review_records_empty = { records = []; bytes = 0; discarded_records = 0 }

let remove_at index xs =
  let rec go i = function
    | [] -> []
    | _ :: rest when i = index -> rest
    | x :: rest -> x :: go (i + 1) rest
  in
  go 0 xs

(* ReviewRecords::push: oversized records discard; per-thread cap
   evicts that thread's oldest; global record/byte caps evict
   oldest-first; every eviction counts as discarded.  Byte
   accounting is record.len() + 1 (the jsonl newline). *)
let review_records_push state record =
  let size = String.length record.record + 1 in
  if size > max_guardian_review_bytes then
    { state with discarded_records = state.discarded_records + 1 }
  else
    let state =
      let same_thread =
        List.filter (fun e -> e.thread_id = record.thread_id) state.records
      in
      if List.length same_thread >= max_guardian_review_records_per_thread
      then
        let rec find_index i = function
          | [] -> None
          | e :: _ when e.thread_id = record.thread_id -> Some i
          | _ :: rest -> find_index (i + 1) rest
        in
        match find_index 0 state.records with
        | Some index ->
            let removed = List.nth state.records index in
            { records = remove_at index state.records;
              bytes = state.bytes - (String.length removed.record + 1);
              discarded_records = state.discarded_records + 1 }
        | None -> state
      else state
    in
    let rec evict state =
      if
        List.length state.records >= max_guardian_review_records
        || state.bytes + size > max_guardian_review_bytes
      then
        match state.records with
        | [] -> state
        | removed :: rest ->
            evict
              { records = rest;
                bytes = state.bytes - (String.length removed.record + 1);
                discarded_records = state.discarded_records + 1 }
      else state
    in
    let state = evict state in
    { records = state.records @ [ record ];
      bytes = state.bytes + size;
      discarded_records = state.discarded_records }

(* ReviewRecords::snapshot: attachment is the jsonl of retained
   records for the requested threads (retention order), thread
   ids are unique most-recent-first. *)
let review_records_snapshot state thread_ids =
  let wanted id = List.mem id thread_ids in
  let buffer =
    state.records
    |> List.filter (fun r -> wanted r.thread_id)
    |> List.map (fun r -> r.record ^ "\n")
    |> String.concat ""
  in
  let attachment =
    if buffer = "" then J.Null
    else
      J.obj
        [ ("filename", J.str "auto-review-failures.jsonl");
          ("content_type", J.str "application/x-ndjson");
          ("buffer", J.str buffer);
          ("buffer_len", J.int (String.length buffer)) ]
  in
  let seen = ref [] in
  let ordered =
    List.rev state.records
    |> List.filter (fun r ->
           wanted r.thread_id
           && not (List.mem r.thread_id !seen)
           && (seen := r.thread_id :: !seen; true))
    |> List.map (fun r -> r.thread_id)
  in
  J.obj
    [ ("attachment", attachment);
      ("thread_ids", J.arr (List.map J.str ordered));
      ("process_discarded_records", J.int state.discarded_records) ]

(* Process-wide retained records (upstream static RECORDS). *)
let guardian_records_global = ref review_records_empty

(* record_guardian_review_failure: retain in memory first, then
   persist under a 250ms timeout; anything but Ok(Ok) warns
   verbatim and keeps the in-memory fallback. *)
let record_guardian_review_failure_decision ~state_db_present
    ~persist_outcome ~record =
  guardian_records_global := review_records_push !guardian_records_global record;
  let warnings =
    if state_db_present && persist_outcome <> "ok" then
      [ "failed to persist Guardian feedback; retaining an in-memory fallback" ]
    else []
  in
  J.obj
    [ ("retained_records", J.int (List.length !guardian_records_global.records));
      ("retained_bytes", J.int !guardian_records_global.bytes);
      ( "discarded_records",
        J.int !guardian_records_global.discarded_records );
      ("persist_timeout_ms", J.int guardian_persist_timeout_ms);
      ("persist_attempted", J.bool state_db_present);
      ("warnings", J.arr (List.map J.str warnings)) ]

(* ---------- feedback lib.rs tags / layers ---------- *)

let feedback_request_tags_of_json tags =
  let opt_string name =
    match field name tags with Some (J.Str s) -> Some s | _ -> None
  in
  let opt_bool name =
    match field name tags with Some (J.Bool b) -> Some b | _ -> None
  in
  { F.endpoint = string_or_empty (field_or_null "endpoint" tags);
    auth_header_attached =
      bool_of_json false (field_or_null "auth_header_attached" tags);
    auth_header_name = opt_string "auth_header_name";
    auth_mode = opt_string "auth_mode";
    auth_retry_after_unauthorized = opt_bool "auth_retry_after_unauthorized";
    auth_recovery_mode = opt_string "auth_recovery_mode";
    auth_recovery_phase = opt_string "auth_recovery_phase";
    auth_connection_reused = opt_bool "auth_connection_reused";
    auth_request_id = opt_string "auth_request_id";
    auth_cf_ray = opt_string "auth_cf_ray";
    auth_error = opt_string "auth_error";
    auth_error_code = opt_string "auth_error_code";
    auth_recovery_followup_success =
      opt_bool "auth_recovery_followup_success";
    auth_recovery_followup_status =
      (match field "auth_recovery_followup_status" tags with
       | Some (J.Num n) -> int_of_string_opt n
       | _ -> None) }

(* emit_feedback_request_tags: info event on the feedback_tags
   target, every field debug-formatted (snapshot reused from
   Codex_sentry_feedback). *)
let emit_feedback_request_tags_decision tags =
  J.obj
    [ ("target", J.str feedback_tags_target);
      ("level", J.str "INFO");
      ( "fields",
        J.obj
          (List.map
             (fun (k, v) -> (k, J.str v))
             (F.feedback_request_tag_fields
                (feedback_request_tags_of_json tags))) ) ]

let emit_feedback_request_tags_with_auth_env_decision ~tags ~auth_env =
  let base = emit_feedback_request_tags_decision tags in
  let opt_bool_string name =
    match field name auth_env with
    | Some (J.Bool b) -> Printf.sprintf "%S" (string_of_bool b)
    | _ -> Printf.sprintf "%S" ""
  in
  let extra =
    [ ( "auth_env_openai_api_key_present",
        string_of_bool
          (bool_of_json false
             (field_or_null "openai_api_key_env_present" auth_env)) );
      ( "auth_env_codex_api_key_present",
        string_of_bool
          (bool_of_json false
             (field_or_null "codex_api_key_env_present" auth_env)) );
      ( "auth_env_codex_api_key_enabled",
        string_of_bool
          (bool_of_json false
             (field_or_null "codex_api_key_env_enabled" auth_env)) );
      ( "auth_env_provider_key_name",
        Printf.sprintf "%S"
          (string_or_empty (field_or_null "provider_env_key_name" auth_env))
      );
      ("auth_env_provider_key_present", opt_bool_string "provider_env_key_present");
      ( "auth_env_refresh_token_url_override_present",
        string_of_bool
          (bool_of_json false
             (field_or_null "refresh_token_url_override_present" auth_env)) )
    ]
  in
  match base with
  | J.Obj fields ->
      let fields =
        List.map
          (fun (k, v) ->
            if k = "fields" then
              match v with
              | J.Obj existing ->
                  (k, J.Obj (existing @ List.map (fun (a, b) -> (a, J.str b)) extra))
              | other -> (k, other)
            else (k, v))
          fields
      in
      J.Obj fields
  | other -> other

(* make_writer: shares the inner ring/tags (Arc clone). *)
let make_writer_decision ~capacity ~ring_len ~tags_count =
  J.obj
    [ ("writer", J.str "FeedbackMakeWriter");
      ("shares_inner", J.bool true);
      ("capacity", J.int capacity);
      ("ring_len", J.int ring_len);
      ("tags_count", J.int tags_count) ]

(* logger_layer: fmt layer, SystemTime timer, no ansi/target,
   TRACE default with the verbatim per-target caps. *)
let logger_layer_decision ~capacity =
  J.obj
    [ ("layer", J.str "fmt");
      ("writer", make_writer_decision ~capacity ~ring_len:0 ~tags_count:0);
      ("timer", J.str "SystemTime");
      ("ansi", J.bool false);
      ("target", J.bool false);
      ( "filter",
        J.obj
          [ ("default", J.str "TRACE");
            ( "targets",
              J.arr
                (List.map
                   (fun (target, level) ->
                     J.obj
                       [ ("target", J.str target); ("level", J.str level) ])
                   [ (hook_timing_target, "OFF");
                     ("codex_otel.log_only", "OFF");
                     ("codex_http_client::transport", "DEBUG");
                     ("codex_api::sse", "DEBUG");
                     ("rmcp::transport::auth", "INFO");
                     ("tungstenite", "DEBUG");
                     ("codex_api::responses_websocket_timing", "OFF");
                     ("codex_core::post_sampling_token_estimate", "OFF") ]) )
          ] ) ]

(* metadata_layer: only feedback_tags at TRACE. *)
let metadata_layer_decision =
  J.obj
    [ ("layer", J.str "FeedbackMetadataLayer");
      ("shares_inner", J.bool true);
      ( "filter",
        J.obj
          [ ("default", J.Null);
            ( "targets",
              J.arr
                [ J.obj
                    [ ("target", J.str feedback_tags_target);
                      ("level", J.str "TRACE") ] ] ) ] ) ]

(* ---------- rollout attachment reading ---------- *)

let basename path =
  match String.rindex_opt path '/' with
  | Some i -> String.sub path (i + 1) (String.length path - i - 1)
  | None -> path

let extension_of path =
  let name = basename path in
  match String.rindex_opt name '.' with
  | Some i when i > 0 ->
      Some (String.sub name (i + 1) (String.length name - i - 1))
  | _ -> None

let plain_rollout_path path =
  if ends_with ".zst" path then String.sub path 0 (String.length path - 4)
  else path

(* rollout_id_from_path outcome is supplied (filename grammar
   lives in the rollout crate); a recognized name is the plain
   .jsonl spelling. *)
let read_attachment_decision ~max_bytes ~path ~filename_override
    ~known_rollout ~rollout_recognized ~decoded ~decoded_error
    ~plain_exists ~metadata ~file_buffer =
  let is_rollout = known_rollout || rollout_recognized in
  let rollout_path = if is_rollout then Some (plain_rollout_path path) else None in
  (* undecodable_rollout_path *)
  let raw_fallback =
    match decoded_error with
    | Some (kind, raw_os_error_present)
      when rollout_recognized && not raw_os_error_present
           && List.mem kind [ "UnexpectedEof"; "InvalidData"; "Other" ]
           && not plain_exists ->
        Some (plain_rollout_path path ^ ".zst")
    | _ -> None
  in
  let attachment_path, rollout_path, raw_rollout, decoded_buffer, early =
    if rollout_path <> None then
      match decoded with
      | Some buffer -> (path, rollout_path, false, Some buffer, None)
      | None -> (
          match decoded_error with
          | Some _ -> (
              match raw_fallback with
              | Some raw_path -> (raw_path, None, true, None, None)
              | None ->
                  ( path, rollout_path, false, None,
                    Some
                      (J.obj
                         [ ("ok", J.bool false);
                           ( "error_kind",
                             J.str (fst (Option.get decoded_error)) ) ]) ))
          | None ->
              ( path, rollout_path, false, None,
                Some
                  (J.obj
                     [ ("ok", J.bool true);
                       ("attachment", J.Null);
                       ( "log",
                         J.str
                           "feedback attachment skipped: rollout is \
                            missing or not a regular file" ) ]) ))
    else (path, None, false, None, None)
  in
  match early with
  | Some result -> result
  | None ->
      let buffer_result =
        match decoded_buffer with
        | Some buffer -> Ok buffer
        | None -> (
            match metadata with
            | None ->
                Error
                  (J.obj
                     [ ("ok", J.bool false);
                       ("error_kind", J.str "NotFound") ])
            | Some (is_file, len) ->
                if not is_file then
                  Error
                    (J.obj
                       [ ("ok", J.bool true);
                         ("attachment", J.Null);
                         ( "log",
                           J.str
                             "feedback attachment skipped: not a regular \
                              file" ) ])
                else if len > max_bytes then
                  Error
                    (J.obj
                       [ ("ok", J.bool true);
                         ("attachment", J.Null);
                         ( "log",
                           J.str
                             "feedback attachment skipped: size limit \
                              exceeded" );
                         ("bytes", J.int len);
                         ("max_bytes", J.int max_bytes) ])
                else
                  (* take(max_bytes + 1) detects growth past the limit *)
                  let capped =
                    if String.length file_buffer > max_bytes + 1 then
                      String.sub file_buffer 0 (max_bytes + 1)
                    else file_buffer
                  in
                  Ok capped)
      in
      (match buffer_result with
       | Error result -> result
       | Ok buffer ->
           if String.length buffer > max_bytes then
             J.obj
               [ ("ok", J.bool true);
                 ("attachment", J.Null);
                 ( "log",
                   J.str
                     "feedback attachment skipped: decoded size limit \
                      exceeded" );
                 ("bytes_read", J.int (String.length buffer));
                 ("max_bytes", J.int max_bytes) ]
           else
             let filename =
               match filename_override with
               | Some name -> name
               | None ->
                   let source =
                     Option.value rollout_path ~default:attachment_path
                   in
                   (match basename source with
                    | "" -> "extra-log.log"
                    | name -> name)
             in
             let filename =
               if raw_rollout && not (ends_with ".zst" filename) then
                 filename ^ ".zst"
               else filename
             in
             let content_type =
               if known_rollout && not raw_rollout then rollout_content_type
               else
                 match extension_of filename with
                 | Some ext
                   when String.lowercase_ascii ext = "jsonl" ->
                     "text/plain"
                 | _ -> F.attachment_content_type filename
             in
             J.obj
               [ ("ok", J.bool true);
                 ( "attachment",
                   J.obj
                     [ ("filename", J.str filename);
                       ("content_type", J.str content_type);
                       ("buffer", J.str buffer);
                       ("buffer_len", J.int (String.length buffer));
                       ("raw_rollout", J.bool raw_rollout) ] ) ])

(* read_rollout_attachment: a custom .zst archive (unrecognized
   rollout name) whose decode did not produce an attachment
   falls back to reading the exact compressed bytes. *)
let read_rollout_attachment_decision ~max_bytes ~path ~filename_override
    ~rollout_recognized ~decoded ~decoded_error ~plain_exists ~metadata
    ~file_buffer =
  let result =
    read_attachment_decision ~max_bytes ~path ~filename_override
      ~known_rollout:true ~rollout_recognized ~decoded ~decoded_error
      ~plain_exists ~metadata ~file_buffer
  in
  let produced =
    match field "attachment" result with
    | Some (J.Obj _) -> true
    | _ -> false
  in
  if
    extension_of path = Some "zst" && not rollout_recognized
    && not produced
  then
    read_attachment_decision ~max_bytes ~path ~filename_override
      ~known_rollout:false ~rollout_recognized ~decoded:None
      ~decoded_error:None ~plain_exists ~metadata ~file_buffer
  else result

(* ---------- snapshot refresh / diagnostics ---------- *)

let snapshot_to_json ~bytes ~tags ~diagnostics ~thread_id =
  J.obj
    [ ("bytes", J.str bytes);
      ("bytes_len", J.int (String.length bytes));
      ("tags", pairs_to_json (sort_pairs tags));
      ("feedback_diagnostics", diagnostics_to_json diagnostics);
      ("thread_id", J.str thread_id) ]

(* refresh_logs: bytes come from the feedback ring (reused),
   metadata and thread identity are preserved. *)
let refresh_logs_decision ~snapshot ~feedback_bytes ~capacity =
  let fb = F.feedback_create ~capacity () in
  F.feedback_write fb feedback_bytes;
  snapshot_to_json ~bytes:(F.ring_snapshot fb.ring)
    ~tags:(pairs_of_json (field_or_null "tags" snapshot))
    ~diagnostics:
      (diagnostics_of_json (field_or_null "feedback_diagnostics" snapshot))
    ~thread_id:(string_or_empty (field_or_null "thread_id" snapshot))

let with_feedback_diagnostics_decision ~snapshot ~diagnostics =
  snapshot_to_json
    ~bytes:(string_or_empty (field_or_null "bytes" snapshot))
    ~tags:(pairs_of_json (field_or_null "tags" snapshot))
    ~diagnostics
    ~thread_id:(string_or_empty (field_or_null "thread_id" snapshot))

(* ---------- otel metrics client ---------- *)

let meter_name = "codex"
let millisecond_duration_unit = "ms"
let millisecond_duration_description = "Duration in milliseconds."

let millisecond_duration_boundaries =
  [ 0.0; 5.0; 10.0; 25.0; 50.0; 75.0; 100.0; 250.0; 500.0; 750.0; 1000.0;
    1250.0; 1500.0; 1750.0; 2000.0; 2250.0; 2500.0; 3000.0; 3500.0; 4000.0;
    4500.0; 5000.0; 6000.0; 7000.0; 7500.0; 8000.0; 9000.0; 10000.0;
    12000.0; 15000.0; 20000.0; 30000.0; 60000.0; 120000.0 ]

let second_duration_unit = "s"

let second_duration_boundaries =
  [ 0.0; 0.005; 0.01; 0.025; 0.05; 0.075; 0.1; 0.25; 0.5; 0.75; 1.0; 2.5;
    5.0; 7.5; 10.0; 12.0; 15.0; 20.0; 30.0; 60.0; 120.0 ]

let statsig_disabled_metrics =
  [ "codex.api_request"; "codex.api_request.duration_ms";
    "codex.conversation.turn.count"; "exec_server_client_requests_total";
    "codex.responses_api_engine_iapi_ttft.duration_ms";
    "codex.responses_api_engine_service_tbt.duration_ms";
    "codex.responses_api_engine_service_ttft.duration_ms";
    "codex.tool.call"; "codex.tool.call.duration_ms";
    "codex.turn.cost_microusd"; "codex.turn.token_usage" ]

let catalog_lookup_metric = "codex.remote_models.lookup.outcome"

type metrics_client_state = {
  active_present : bool;
  statsig_settings_present : bool;
  disabled_metrics : string list;
  default_tags : (string * string) list;
  instruments : string list;
}

let metrics_client_default =
  { active_present = true;
    statsig_settings_present = false;
    disabled_metrics = [];
    default_tags = [];
    instruments = [] }

let metrics_client_of_json j =
  match j with
  | J.Obj _ ->
      let statsig =
        bool_of_json false (field_or_null "statsig_settings_present" j)
      in
      { active_present =
          bool_of_json true (field_or_null "active_present" j);
        statsig_settings_present = statsig;
        disabled_metrics =
          (match field "statsig_disabled_metrics" j with
           | Some (J.Arr xs) -> List.filter_map string_of_json xs
           | _ -> if statsig then statsig_disabled_metrics else []);
        default_tags = pairs_of_json (field_or_null "default_tags" j);
        instruments =
          (match field "instruments" j with
           | Some (J.Arr xs) -> List.filter_map string_of_json xs
           | _ -> []) }
  | _ -> metrics_client_default

let metrics_client_to_json client =
  J.obj
    [ ("active_present", J.bool client.active_present);
      ( "statsig_settings_present",
        J.bool client.statsig_settings_present );
      ( "statsig_disabled_metrics",
        J.arr (List.map J.str client.disabled_metrics) );
      ("default_tags", pairs_to_json (sort_pairs client.default_tags));
      ("instruments", J.arr (List.map J.str client.instruments)) ]

let client_of_params params =
  let rec go = function
    | [] -> metrics_client_default
    | j :: rest -> (
        match field "client" j with
        | Some c -> metrics_client_of_json c
        | None -> go rest)
  in
  go params

(* MetricsError Display wording (otel/src/metrics/error.rs). *)
let metrics_error_to_json = function
  | S.Empty_metric_name ->
      J.obj
        [ ("variant", J.str "EmptyMetricName");
          ("message", J.str "metric name cannot be empty") ]
  | S.Invalid_metric_name name ->
      J.obj
        [ ("variant", J.str "InvalidMetricName");
          ("name", J.str name);
          ( "message",
            J.str ("metric name contains invalid characters: " ^ name) ) ]
  | S.Empty_tag_component label ->
      J.obj
        [ ("variant", J.str "EmptyTagComponent");
          ("label", J.str label);
          ("message", J.str (label ^ " cannot be empty")) ]
  | S.Invalid_tag_component (label, value) ->
      J.obj
        [ ("variant", J.str "InvalidTagComponent");
          ("label", J.str label);
          ("value", J.str value);
          ( "message",
            J.str (label ^ " contains invalid characters: " ^ value) ) ]

let metrics_error_json variant message extra =
  J.obj
    ([ ("variant", J.str variant); ("message", J.str message) ] @ extra)

let record_error client error =
  J.obj
    [ ("ok", J.bool false);
      ("recorded", J.Null);
      ("error", error);
      ("client", metrics_client_to_json client) ]

let record_ok client recorded =
  J.obj
    [ ("ok", J.bool true);
      ("recorded", recorded);
      ("client", metrics_client_to_json client) ]

let record_skipped client reason =
  J.obj
    [ ("ok", J.bool true);
      ("recorded", J.Null);
      ("reason", J.str reason);
      ("client", metrics_client_to_json client) ]

(* attributes(): empty tags reuse default_tags as-is (no
   validation); otherwise each tag validates key-then-value in
   caller order and merges over the defaults, BTree order out. *)
let attributes_decision client tags =
  if tags = [] then Ok (sort_pairs client.default_tags)
  else
    let rec validate = function
      | [] -> Ok ()
      | (key, value) :: rest -> (
          match S.validate_tag_key key with
          | Error e -> Error e
          | Ok () -> (
              match S.validate_tag_value value with
              | Error e -> Error e
              | Ok () -> validate rest))
    in
    match validate tags with
    | Error e -> Error e
    | Ok () ->
        let merged =
          List.fold_left
            (fun acc (k, v) -> (k, v) :: List.remove_assoc k acc)
            client.default_tags tags
        in
        Ok (sort_pairs merged)

(* Inner instrument admission shared by counter/gauge/duration/
   observable: name validation, caller-specific pre-check,
   attributes, statsig-disabled skip, instrument key registration
   (name+unit+description), then the measurement. *)
let record_instrument client ~kind ~name ~description ~unit ~value ~tags
    ~boundaries ~pre_check =
  match S.validate_metric_name name with
  | Error e -> record_error client (metrics_error_to_json e)
  | Ok () -> (
      match pre_check with
      | Some error -> record_error client error
      | None -> (
          match attributes_decision client tags with
          | Error e -> record_error client (metrics_error_to_json e)
          | Ok attributes ->
              if List.mem name client.disabled_metrics then
                record_skipped client "statsig_disabled_metric"
              else
                let key =
                  kind ^ ":" ^ name ^ ":"
                  ^ Option.value unit ~default:""
                  ^ ":"
                  ^ Option.value description ~default:""
                in
                let client =
                  if List.mem key client.instruments then client
                  else
                    { client with instruments = client.instruments @ [ key ] }
                in
                record_ok client
                  (J.obj
                     [ ("kind", J.str kind);
                       ("name", J.str name);
                       ("description", opt_string_json description);
                       ("unit", opt_string_json unit);
                       ("value", value);
                       ("attributes", pairs_to_json attributes);
                       ( "boundaries",
                         match boundaries with
                         | Some bs -> J.arr (List.map J.float bs)
                         | None -> J.Null ) ])))

(* record_if_active: no active inner is Ok(()) with no validation. *)
let record_if_active client record =
  if not client.active_present then record_skipped client "no_active_inner"
  else record client

let counter_decision client ~name ~description ~inc ~tags =
  record_if_active client (fun client ->
      record_instrument client ~kind:"counter" ~name ~description
        ~unit:None ~value:(J.int64 inc) ~tags ~boundaries:None
        ~pre_check:
          (if inc < 0L then
             Some
               (metrics_error_json "NegativeCounterIncrement"
                  (Printf.sprintf
                     "counter increment must be non-negative for %s: %Ld"
                     name inc)
                  [ ("name", J.str name); ("inc", J.int64 inc) ])
           else None))

(* counter_with_analytics_consent: consent gate applies only to
   the built-in (statsig) exporter, before any validation. *)
let counter_with_analytics_consent_decision client ~name ~inc ~tags
    ~analytics_enabled =
  if not client.active_present then record_skipped client "no_active_inner"
  else if client.statsig_settings_present && not analytics_enabled then
    record_skipped client "analytics_consent_disabled"
  else counter_decision client ~name ~description:None ~inc ~tags

let gauge_decision client ~name ~description ~value ~tags =
  record_if_active client (fun client ->
      record_instrument client ~kind:"gauge" ~name ~description ~unit:None
        ~value:(J.int64 value) ~tags ~boundaries:None ~pre_check:None)

let register_observable_gauge_decision client ~name ~description ~observe
    ~tags =
  record_if_active client (fun client ->
      record_instrument client ~kind:"observable_gauge" ~name
        ~description:(Some description) ~unit:None ~value:observe ~tags
        ~boundaries:None ~pre_check:None)

let record_duration_ms_f64_decision client ~name ~duration_ms ~tags =
  record_if_active client (fun client ->
      record_instrument client ~kind:"duration_histogram" ~name
        ~description:(Some millisecond_duration_description)
        ~unit:(Some millisecond_duration_unit) ~value:(J.float duration_ms)
        ~tags ~boundaries:(Some millisecond_duration_boundaries)
        ~pre_check:None)

let duration_seconds_of_json j =
  match j with
  | J.Num _ -> float_of_json 0.0 j
  | J.Obj _ ->
      let secs = float_of_json 0.0 (field_or_null "secs" j) in
      let nanos = float_of_json 0.0 (field_or_null "nanos" j) in
      secs +. (nanos /. 1e9)
  | _ -> 0.0

let record_duration_seconds_decision client ~name ~description ~duration
    ~tags =
  record_if_active client (fun client ->
      record_instrument client ~kind:"duration_histogram" ~name
        ~description:(Some description) ~unit:(Some second_duration_unit)
        ~value:(J.float (duration_seconds_of_json duration)) ~tags
        ~boundaries:(Some second_duration_boundaries) ~pre_check:None)

(* ---------- new_with_exporters / with_v2_reader ---------- *)

let otlp_metrics_temporality exporter preference =
  match exporter with
  | "None" | "Statsig" -> "Delta"
  | _ -> (
      match preference with
      | Some value when String.lowercase_ascii value = "cumulative" ->
          "Cumulative"
      | Some value when String.lowercase_ascii value = "lowmemory" ->
          "LowMemory"
      | _ -> "Delta")

(* os_resource_attributes: sanitized os/os_version, unspecified
   skipped (sanitize reused from shallow semantics). *)
let os_resource_attributes ~os_type ~os_version =
  let attributes = ref [] in
  let os_type = S.sanitize_metric_tag_value os_type in
  if os_type <> "unspecified" then
    attributes := !attributes @ [ ("os", os_type) ];
  let os_version = S.sanitize_metric_tag_value os_version in
  if os_version <> "unspecified" then
    attributes := !attributes @ [ ("os_version", os_version) ];
  !attributes

(* v2_histogram_name: version before the measurement, preserving
   namespace and unit suffix. *)
let v2_histogram_name name =
  let rsplit s c =
    match String.rindex_opt s c with
    | Some i ->
        Some
          ( String.sub s 0 i,
            String.sub s (i + 1) (String.length s - i - 1) )
    | None -> None
  in
  match rsplit name '.' with
  | Some (prefix, measurement) -> prefix ^ ".v2." ^ measurement
  | None ->
      if ends_with "_duration_seconds" name then
        String.sub name 0 (String.length name - 17) ^ "_v2_duration_seconds"
      else "v2." ^ name

(* HistogramExporter::with_v2_reader plan. *)
let with_v2_reader_decision ~exporter ~resource ~interval_ms =
  J.obj
    [ ("exporter_kind", J.str "Original");
      ("shared_exporter", J.bool true);
      ("exporter", exporter);
      ( "v2_reader",
        J.obj
          [ ("kind", J.str "PeriodicReader");
            ("interval_ms", interval_ms);
            ("exporter_kind", J.str "V2") ] );
      ( "v2_provider",
        J.obj
          [ ("resource", resource);
            ( "view_aggregation",
              J.obj
                [ ("kind", J.str "Base2ExponentialHistogram");
                  ("max_size", J.int 160);
                  ("max_scale", J.int 20);
                  ("record_min_max", J.bool true) ] ) ] );
      ("v2_meter", J.str meter_name) ]

let periodic_reader_plan interval_ms =
  J.obj
    [ ("kind", J.str "PeriodicReader"); ("interval_ms", interval_ms) ]

let build_provider_plan ~resource ~interval_ms ~runtime_reader =
  J.obj
    [ ("resource", resource);
      ( "readers",
        J.arr
          ((if runtime_reader then
              [ J.obj
                  [ ("kind", J.str "SharedManualReader");
                    ("temporality", J.str "Delta") ] ]
            else [])
          @ [ periodic_reader_plan interval_ms ]) ) ]

(* build_otlp_metric_exporter decision arms.  Header values are
   presence/shape only (names), endpoints ride as supplied. *)
let rec build_otlp_metric_exporter_decision ~exporter ~temporality
    ~exporter_scope_all ~configure_http_client ~otlp_env_present
    ~resolved_statsig_exporter =
  let variant = string_or_empty (field_or_null "variant" exporter) in
  match variant with
  | "None" ->
      Error
        (metrics_error_json "ExporterDisabled"
           "metrics exporter is disabled" [])
  | "Statsig" ->
      let compression =
        if otlp_env_present then J.Null else J.str "Zstd"
      in
      (match
         build_otlp_metric_exporter_decision
           ~exporter:resolved_statsig_exporter ~temporality
           ~exporter_scope_all ~configure_http_client ~otlp_env_present
           ~resolved_statsig_exporter
       with
       | Ok plan ->
           Ok
             (J.obj
                [ ("resolved_from", J.str "Statsig");
                  ("compression", compression);
                  ("headers_helper", J.Null);
                  ("exporter", plan) ])
       | Error e -> Error e)
  | "OtlpGrpc" when not exporter_scope_all ->
      Error
        (metrics_error_json "InvalidConfig"
           "invalid OTLP metrics configuration: this provider requires \
            OTLP/HTTP for metrics"
           [ ( "message_detail",
               J.str "this provider requires OTLP/HTTP for metrics" ) ])
  | "OtlpGrpc" ->
      Ok
        (J.obj
           [ ("kind", J.str "OtlpGrpc");
             ("endpoint", field_or_null "endpoint" exporter);
             ("temporality", J.str temporality);
             ( "header_names",
               J.arr
                 (List.map J.str
                    (List.map fst
                       (pairs_of_json (field_or_null "headers" exporter)))) );
             ( "tls",
               J.obj
                 [ ("enabled_roots", J.bool true);
                   ("assume_http2", J.bool true);
                   ( "custom_tls_present",
                     J.bool (field_or_null "tls" exporter <> J.Null) ) ] );
             ("unsupported_sdk_policy", J.str "network_policy") ])
  | "OtlpHttp" ->
      let protocol =
        match string_or_empty (field_or_null "protocol" exporter) with
        | "Json" -> "HttpJson"
        | _ -> "HttpBinary"
      in
      Ok
        (J.obj
           [ ("kind", J.str "OtlpHttp");
             ("endpoint", field_or_null "endpoint" exporter);
             ("temporality", J.str temporality);
             ("protocol", J.str protocol);
             ( "header_names",
               J.arr
                 (List.map J.str
                    (List.map fst
                       (pairs_of_json (field_or_null "headers" exporter)))) );
             ("configure_http_client", J.bool configure_http_client);
             ( "timeout_env",
               J.str "OTEL_EXPORTER_OTLP_METRICS_TIMEOUT" );
             ("unsupported_sdk_policy", J.str "network_policy") ])
  | _ ->
      Error
        (metrics_error_json "InvalidConfig"
           "invalid OTLP metrics configuration: unknown exporter" [])

(* MetricsClient::new_with_exporters construction ladder. *)
let new_with_exporters_decision config =
  let default_tags = pairs_of_json (field_or_null "default_tags" config) in
  let configured_resource =
    pairs_of_json (field_or_null "resource_attributes" config)
  in
  match S.validate_tags default_tags with
  | Error e ->
      J.obj
        [ ("ok", J.bool false); ("error", metrics_error_to_json e) ]
  | Ok () -> (
      match S.validate_resource_attributes configured_resource with
      | Error message ->
          J.obj
            [ ("ok", J.bool false);
              ( "error",
                metrics_error_json "InvalidConfig"
                  ("invalid OTLP metrics configuration: " ^ message)
                  [ ("message_detail", J.str message) ] ) ]
      | Ok () ->
          let statsig_settings =
            bool_of_json false
              (field_or_null "statsig_settings_present" config)
          in
          let disabled =
            if statsig_settings then statsig_disabled_metrics else []
          in
          let exporter = field_or_null "exporter" config in
          let exporter_variant =
            string_or_empty (field_or_null "variant" exporter)
          in
          let otel_exporter = field_or_null "otel_exporter" exporter in
          let otel_variant =
            string_or_empty (field_or_null "variant" otel_exporter)
          in
          let resource_attributes =
            [ ( "service.version",
                string_or_empty (field_or_null "service_version" config) );
              ( "env",
                string_or_empty (field_or_null "environment" config) ) ]
            @ os_resource_attributes
                ~os_type:
                  (string_or_empty (field_or_null "os_type" config))
                ~os_version:
                  (string_or_empty (field_or_null "os_version" config))
          in
          let resource_attributes =
            if
              exporter_variant = "Otlp"
              && (otel_variant = "Statsig" || otel_variant = "None")
            then resource_attributes
            else
              S.merge_resource_attributes ~builtins:resource_attributes
                ~configured:configured_resource
          in
          let resource =
            J.obj
              [ ( "service_name",
                  field_or_null "service_name" config );
                ("attributes", pairs_to_json resource_attributes) ]
          in
          let runtime_reader =
            bool_of_json false (field_or_null "runtime_reader" config)
          in
          let interval_ms = field_or_null "export_interval_ms" config in
          let provider_result =
            match exporter_variant with
            | "InMemory" ->
                Ok
                  ( build_provider_plan ~resource ~interval_ms
                      ~runtime_reader,
                    J.Null )
            | _ ->
                let temporality =
                  otlp_metrics_temporality otel_variant
                    (match field "temporality_preference" config with
                     | Some (J.Str s) -> Some s
                     | _ -> None)
                in
                let transport =
                  if
                    string_or_empty (field_or_null "target_os" config)
                    = "macos"
                    && statsig_settings
                    && bool_of_json false
                         (field_or_null "network_policy_managed" config)
                  then "MacosRustls"
                  else "PreferBlocking"
                in
                (match
                   build_otlp_metric_exporter_decision
                     ~exporter:otel_exporter ~temporality
                     ~exporter_scope_all:
                       (bool_of_json true
                          (field_or_null "exporter_scope_all" config))
                     ~configure_http_client:
                       (bool_of_json true
                          (field_or_null "configure_http_client" config))
                     ~otlp_env_present:
                       (bool_of_json false
                          (field_or_null "otlp_env_present" config))
                     ~resolved_statsig_exporter:
                       (field_or_null "resolved_statsig_exporter" config)
                 with
                 | Error e -> Error e
                 | Ok exporter_plan ->
                     let v2 =
                       with_v2_reader_decision ~exporter:exporter_plan
                         ~resource ~interval_ms
                     in
                     Ok
                       ( build_provider_plan ~resource ~interval_ms
                           ~runtime_reader,
                         J.obj
                           [ ("temporality", J.str temporality);
                             ("transport", J.str transport);
                             ("exporter", exporter_plan);
                             ("histogram_exporter", v2) ] ))
          in
          (match provider_result with
           | Error e -> J.obj [ ("ok", J.bool false); ("error", e) ]
           | Ok (provider, otlp) ->
               let catalog_lookups =
                 not (List.mem catalog_lookup_metric disabled)
               in
               J.obj
                 [ ("ok", J.bool true);
                   ( "client",
                     J.obj
                       [ ("active", J.Null);
                         ("meter", J.str meter_name);
                         ("meter_provider", provider);
                         ("otlp", otlp);
                         ( "v2_meter",
                           if exporter_variant = "InMemory" then J.Null
                           else J.str meter_name );
                         ( "catalog_lookups",
                           if catalog_lookups then
                             J.obj
                               [ ("metric", J.str catalog_lookup_metric);
                                 ( "collect_metric",
                                   J.str
                                     "codex.remote_models.lookup.collect" );
                                 ( "default_tags",
                                   pairs_to_json
                                     (List.filter
                                        (fun (k, _) ->
                                          not
                                            (List.mem k
                                               [ "purpose"; "outcome";
                                                 "source" ]))
                                        (sort_pairs default_tags)) ) ]
                           else J.Null );
                         ( "runtime_reader",
                           J.bool runtime_reader );
                         ( "statsig_settings_present",
                           J.bool statsig_settings );
                         ( "statsig_disabled_metrics",
                           J.arr (List.map J.str disabled) );
                         ( "default_tags",
                           pairs_to_json (sort_pairs default_tags) );
                         ("counters", J.obj []);
                         ("gauges", J.obj []);
                         ("histograms", J.obj []);
                         ("duration_histograms", J.obj []) ] ) ]))

(* ---------- runtime_metrics from_snapshot ---------- *)

let f64_to_u64 value =
  if not (Float.is_finite value) || value <= 0.0 then 0L
  else
    let clamped = min value 1.8446744073709552e19 in
    Int64.of_float (Float.round clamped)

let snapshot_metrics snapshot =
  let direct = match field "metrics" snapshot with
    | Some (J.Arr xs) -> xs
    | _ -> []
  in
  let scoped =
    match field "scope_metrics" snapshot with
    | Some (J.Arr scopes) ->
        List.concat_map
          (fun scope ->
            match field "metrics" scope with
            | Some (J.Arr xs) -> xs
            | _ -> [])
          scopes
    | _ -> []
  in
  direct @ scoped

let sum_counter snapshot name =
  snapshot_metrics snapshot
  |> List.filter (fun m -> J.get_string "name" m = Some name)
  |> List.fold_left
       (fun acc m ->
         if J.get_string "kind" m = Some "sum_u64" then
           match field "data_points" m with
           | Some (J.Arr points) ->
               List.fold_left
                 (fun acc p ->
                   Int64.add acc
                     (int64_of_json 0L (field_or_null "value" p)))
                 acc points
           | _ -> acc
         else acc)
       0L

let sum_histogram_f64 snapshot name =
  snapshot_metrics snapshot
  |> List.filter (fun m -> J.get_string "name" m = Some name)
  |> List.fold_left
       (fun acc m ->
         if J.get_string "kind" m = Some "histogram_f64" then
           match field "data_points" m with
           | Some (J.Arr points) ->
               List.fold_left
                 (fun acc p ->
                   acc +. float_of_json 0.0 (field_or_null "sum" p))
                 acc points
           | _ -> acc
         else acc)
       0.0

let sum_histogram_ms snapshot name =
  f64_to_u64 (sum_histogram_f64 snapshot name)

let runtime_totals_json snapshot count_metric duration_metric =
  J.obj
    [ ("count", J.int64 (sum_counter snapshot count_metric));
      ("duration_ms", J.int64 (sum_histogram_ms snapshot duration_metric)) ]

let from_snapshot_decision snapshot =
  J.obj
    [ ( "tool_calls",
        runtime_totals_json snapshot "codex.tool.call"
          "codex.tool.call.duration_ms" );
      ( "api_calls",
        runtime_totals_json snapshot "codex.api_request"
          "codex.api_request.duration_ms" );
      ( "streaming_events",
        runtime_totals_json snapshot "codex.sse_event"
          "codex.sse_event.duration_ms" );
      ( "websocket_calls",
        runtime_totals_json snapshot "codex.websocket.request"
          "codex.websocket.request.duration_ms" );
      ( "websocket_events",
        runtime_totals_json snapshot "codex.websocket.event"
          "codex.websocket.event.duration_ms" );
      ( "responses_api_overhead_ms",
        J.int64
          (sum_histogram_ms snapshot
             "codex.responses_api_overhead.duration_ms") );
      ( "responses_api_inference_time_ms",
        J.int64
          (sum_histogram_ms snapshot
             "codex.responses_api_inference_time.duration_ms") );
      ( "responses_api_engine_iapi_ttft_ms",
        J.int64
          (sum_histogram_ms snapshot
             "codex.responses_api_engine_iapi_ttft.duration_ms") );
      ( "responses_api_engine_service_ttft_ms",
        J.int64
          (sum_histogram_ms snapshot
             "codex.responses_api_engine_service_ttft.duration_ms") );
      ( "responses_api_engine_iapi_tbt_ms",
        J.float
          (sum_histogram_f64 snapshot
             "codex.responses_api_engine_iapi_tbt.duration_ms") );
      ( "responses_api_engine_service_tbt_ms",
        J.float
          (sum_histogram_f64 snapshot
             "codex.responses_api_engine_service_tbt.duration_ms") );
      ( "turn_ttft_ms",
        J.int64 (sum_histogram_ms snapshot "codex.turn.ttft.duration_ms") );
      ( "turn_ttfm_ms",
        J.int64 (sum_histogram_ms snapshot "codex.turn.ttfm.duration_ms") )
    ]

(* ---------- session log_request / catalog dispatch ---------- *)

(* log_request: run f, then record_api_request with the verbatim
   defaults; the response passes through untouched. *)
let log_request_decision ~attempt ~outcome =
  let status, error =
    match string_or_empty (field_or_null "variant" outcome) with
    | "Err" ->
        ( field_or_null "error_status" outcome,
          field_or_null "error" outcome )
    | _ -> (field_or_null "status" outcome, J.Null)
  in
  J.obj
    [ ( "record_api_request",
        J.obj
          [ ("attempt", attempt);
            ("status", status);
            ("error", error);
            ("duration_ms", field_or_null "duration_ms" outcome);
            ("auth_header_attached", J.bool false);
            ("auth_header_name", J.Null);
            ("retry_after_unauthorized", J.bool false);
            ("recovery_mode", J.Null);
            ("recovery_phase", J.Null);
            ("endpoint", J.str "unknown");
            ("request_id", J.Null);
            ("cf_ray", J.Null);
            ("auth_error", J.Null);
            ("auth_error_code", J.Null);
            ("agent_identity_telemetry", J.Null) ] );
      ("response", outcome) ]

(* dispatch_target over supplied scope state (shallow本体). *)
let dispatch_target_decision ~expected_endpoint ~matches =
  S.dispatch_target ~expected_endpoint ~matches_endpoint:(fun _ -> matches)

(* disable_global_recording / buffered GLOBAL::disable: Startup
   disables only with no owner; Ready disables only when the
   owner is the installed destination (clearing active first);
   everything else is a no-op. *)
let disable_global_recording_decision ~state ~owner_present
    ~owner_matches_destination ~active_present =
  match (state, owner_present, owner_matches_destination) with
  | "Startup", false, _ ->
      J.obj
        [ ("state", J.str "Disabled"); ("active_cleared", J.bool false) ]
  | "Ready", true, true ->
      J.obj
        [ ("state", J.str "Disabled");
          ("active_cleared", J.bool active_present) ]
  | _ ->
      J.obj
        [ ("state", J.str state); ("active_cleared", J.bool false) ]

(* ---------- registry adapters (26 entries) ---------- *)

let codex_provider_feedback_metrics_root_registry_count = 26

let daemon_log_attachments_json ~codex_home =
  match codex_home with
  | J.Obj _ ->
      let states =
        match field "files" codex_home with
        | Some (J.Arr xs) ->
            List.filter_map
              (fun f ->
                match J.get_string "filename" f with
                | None -> None
                | Some filename ->
                    Some
                      ( filename,
                        { symlink_is_file =
                            bool_of_json true
                              (field_or_null "symlink_is_file" f);
                          is_file =
                            bool_of_json true (field_or_null "is_file" f);
                          len =
                            Option.value (J.get_int "len" f)
                              ~default:
                                (String.length
                                   (string_or_empty
                                      (field_or_null "buffer" f)));
                          buffer =
                            string_or_empty (field_or_null "buffer" f);
                          error_kind = J.get_string "error_kind" f } ))
              xs
        | _ -> []
      in
      daemon_log_attachments_of_states
        ~codex_home:(string_or_empty (field_or_null "path" codex_home))
        ~states
  | _ -> daemon_log_attachments (string_or_empty codex_home)

let collect_from_env_json () =
  let pairs =
    List.filter_map
      (fun key ->
        Option.map (fun _ -> (key, "<redacted>")) (Sys.getenv_opt key))
      proxy_env_vars
  in
  diagnostics_to_json (collect_diagnostics_from_pairs pairs)

let attachment_text_json () =
  opt_string_json (attachment_text_of_diagnostics [])

let record_guardian_review_failure_json ~state_db ~record =
  record_guardian_review_failure_decision
    ~state_db_present:(state_db <> J.Null)
    ~persist_outcome:
      (string_or_empty (field_or_null "persist_outcome" state_db))
    ~record:
      { record_id = string_or_empty (field_or_null "id" record);
        thread_id = string_or_empty (field_or_null "thread_id" record);
        record = string_or_empty (field_or_null "record" record) }

let emit_feedback_request_tags_json ~tags =
  emit_feedback_request_tags_decision tags

let emit_feedback_request_tags_with_auth_env_json ~tags ~auth_env =
  emit_feedback_request_tags_with_auth_env_decision ~tags ~auth_env

let make_writer_json () =
  make_writer_decision ~capacity:F.default_max_bytes ~ring_len:0
    ~tags_count:0

let logger_layer_json () = logger_layer_decision ~capacity:F.default_max_bytes
let metadata_layer_json () = metadata_layer_decision

let read_rollout_attachment_json ~max_bytes =
  let supplied = match max_bytes with J.Obj _ -> max_bytes | _ -> J.obj [] in
  let max =
    match max_bytes with
    | J.Num _ -> int64_of_json 0L max_bytes |> Int64.to_int
    | _ ->
        Option.value (J.get_int "max_bytes" supplied) ~default:0
  in
  read_rollout_attachment_decision ~max_bytes:max
    ~path:(string_or_empty (field_or_null "path" supplied))
    ~filename_override:(J.get_string "attachment_filename_override" supplied)
    ~rollout_recognized:
      (bool_of_json false (field_or_null "rollout_recognized" supplied))
    ~decoded:(J.get_string "decoded" supplied)
    ~decoded_error:
      (match J.get_string "decoded_error_kind" supplied with
       | Some kind ->
           Some
             ( kind,
               bool_of_json false
                 (field_or_null "decoded_raw_os_error_present" supplied) )
       | None -> None)
    ~plain_exists:
      (bool_of_json true (field_or_null "plain_exists" supplied))
    ~metadata:
      (match field "metadata" supplied with
       | Some m ->
           Some
             ( bool_of_json true (field_or_null "is_file" m),
               Option.value (J.get_int "len" m) ~default:0 )
       | None -> None)
    ~file_buffer:(string_or_empty (field_or_null "file_buffer" supplied))

let refresh_logs_json ~feedback =
  refresh_logs_decision
    ~snapshot:(field_or_null "snapshot" feedback)
    ~feedback_bytes:(string_or_empty (field_or_null "ring_bytes" feedback))
    ~capacity:
      (Option.value (J.get_int "capacity" feedback)
         ~default:F.default_max_bytes)

let with_feedback_diagnostics_json ~feedback_diagnostics =
  with_feedback_diagnostics_decision
    ~snapshot:(field_or_null "snapshot" feedback_diagnostics)
    ~diagnostics:(diagnostics_of_json feedback_diagnostics)

let log_request_json ~attempt ~f = log_request_decision ~attempt ~outcome:f

let dispatch_target_json ~matches_endpoint =
  let expected, matches =
    match matches_endpoint with
    | J.Bool b -> (Some "", b)
    | J.Obj _ ->
        ( J.get_string "expected_endpoint" matches_endpoint,
          bool_of_json false (field_or_null "matches" matches_endpoint) )
    | _ -> (None, false)
  in
  J.str (dispatch_target_decision ~expected_endpoint:expected ~matches)

let counter_with_analytics_consent_json ~name ~inc ~tags ~analytics_enabled =
  counter_with_analytics_consent_decision (client_of_params [ tags ])
    ~name:(string_or_empty name) ~inc:(int64_of_json 0L inc)
    ~tags:(pairs_of_json tags)
    ~analytics_enabled:(bool_of_json false analytics_enabled)

let counter_with_description_json ~name ~description ~inc ~tags =
  counter_decision (client_of_params [ tags ])
    ~name:(string_or_empty name)
    ~description:(string_of_json description) ~inc:(int64_of_json 0L inc)
    ~tags:(pairs_of_json tags)

let disable_global_recording_json () =
  disable_global_recording_decision ~state:"Startup" ~owner_present:true
    ~owner_matches_destination:false ~active_present:false

let gauge_with_description_json ~name ~description ~value ~tags =
  gauge_decision (client_of_params [ tags ]) ~name:(string_or_empty name)
    ~description:(string_of_json description)
    ~value:(int64_of_json 0L value) ~tags:(pairs_of_json tags)

let new_with_exporters_json ~config = new_with_exporters_decision config

let record_duration_ms_f64_json ~name ~duration_ms ~tags =
  record_duration_ms_f64_decision (client_of_params [ tags ])
    ~name:(string_or_empty name)
    ~duration_ms:(float_of_json 0.0 duration_ms) ~tags:(pairs_of_json tags)

let record_duration_seconds_with_description_json ~name ~description
    ~duration ~tags =
  record_duration_seconds_decision (client_of_params [ tags ])
    ~name:(string_or_empty name)
    ~description:(string_or_empty description) ~duration
    ~tags:(pairs_of_json tags)

let register_observable_gauge_with_description_json ~name ~description
    ~observe =
  register_observable_gauge_decision (client_of_params [ observe ])
    ~name:(string_or_empty name)
    ~description:(string_or_empty description) ~observe ~tags:[]

let with_v2_reader_json ~exporter ~resource ~interval =
  with_v2_reader_decision ~exporter ~resource ~interval_ms:interval

let from_snapshot_json ~snapshot = from_snapshot_decision snapshot

let validate_tag_key_json ~key =
  match S.validate_tag_key (string_or_empty key) with
  | Ok () -> J.obj [ ("ok", J.bool true) ]
  | Error e ->
      J.obj [ ("ok", J.bool false); ("error", metrics_error_to_json e) ]

let validate_tag_value_json ~value =
  match S.validate_tag_value (string_or_empty value) with
  | Ok () -> J.obj [ ("ok", J.bool true) ]
  | Error e ->
      J.obj [ ("ok", J.bool false); ("error", metrics_error_to_json e) ]
