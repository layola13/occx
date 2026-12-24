(* Sentry feedback reporting transport, executable wiring.
   Upstream: feedback/src/lib.rs (CodexFeedback ring buffer + tag
   collection, FeedbackSnapshot::feedback_event/upload_tags/
   upload_feedback/save_feedback attachment ordering),
   feedback/src/upload.rs (envelope_request, send_envelope retry
   state machine, sentry_rate_limit_delay, parse_retry_after,
   encode_envelope/encode_attachment_envelope),
   feedback/src/report_upload.rs (FeedbackTransport::send
   delivery classification, prepare_report_event/attachment).
   The appserver track holds decision-level copies of some of
   these rules for its processors; this module is the provider
   transport that actually serializes envelopes and sends them.
   Reuse: Codex_transport sqrequest subprocess is the sending
   engine (ococ, no opencode semantics); Codex_retry supplies
   the HTTP-date parser for Retry-After. No ococ feedback/Sentry
   equivalent exists (opencode has no Sentry feedback upload),
   so the semantics are transcribed new. gzip uses real DEFLATE
   compression (Codex_compress), so encode_envelope's
   smaller-of decision compresses compressible envelopes and
   still falls back to raw when gzip would grow them; the wire
   envelope is identical either way. *)

module J = Codex_json
module U = Codex_encoding_utilities
module T = Codex_transport

(* ---------- constants (feedback/src/lib.rs) ---------- *)

let doctor_report_attachment_filename = "codex-doctor-report.json"
let codex_apps_tools_cache_attachment_filename = "codex-apps-tools-cache.json"
let codex_app_directory_cache_attachment_filename =
  "codex-app-directory-cache.json"

let guardian_message_board_attachment_filename = "guardian-message-board.json"
let windows_sandbox_log_attachment_filename = "windows-sandbox.log"
let rollout_content_type = "application/jsonl"
let rollout_image_omissions_filename = "omitted-rollout-images.txt"
let default_max_bytes = 4 * 1024 * 1024

let sentry_dsn =
  "https://ae32ed50620d7a7792c1ce5df38b3e3e@o33249.ingest.us.sentry.io/4510195390611458"

let upload_timeout_secs = 300.0
let report_part_upload_timeout_secs = 300.0
let max_attachment_bytes = 64 * 1024 * 1024
let max_attachments_bytes = 126 * 1024 * 1024
let max_decoded_upload_bytes = 200 * 1024 * 1024
let max_event_bytes = 1024 * 1024
let feedback_tags_target = "feedback_tags"
let max_feedback_tags = 512
let default_rate_limit_secs = 60.0

(* ---------- DSN (sentry::types::Dsn surface used here) ---------- *)

type dsn = {
  scheme : string;
  public_key : string;
  host : string;
  port : int option;
  project_id : string;
  path_prefix : string;
}

(* Dsn::from_str: scheme://public_key[:secret]@host[:port][/path]/
   project_id. The project id is the last path segment. *)
let parse_dsn value =
  let find_sub s sub =
    let n = String.length s and m = String.length sub in
    let rec go i =
      if i + m > n then None
      else if String.sub s i m = sub then Some i
      else go (i + 1)
    in
    go 0
  in
  match find_sub value "://" with
  | None -> Error "missing scheme"
  | Some i ->
      let scheme = String.sub value 0 i in
      let rest = String.sub value (i + 3) (String.length value - i - 3) in
      (match String.rindex_opt rest '@' with
       | None -> Error "missing public key"
       | Some at ->
           let userinfo = String.sub rest 0 at in
           let public_key =
             match String.index_opt userinfo ':' with
             | Some c -> String.sub userinfo 0 c
             | None -> userinfo
           in
           let hostpath =
             String.sub rest (at + 1) (String.length rest - at - 1)
           in
           let hostport, path =
             match String.index_opt hostpath '/' with
             | Some s ->
                 ( String.sub hostpath 0 s,
                   String.sub hostpath s (String.length hostpath - s) )
             | None -> (hostpath, "")
           in
           let host, port =
             match String.rindex_opt hostport ':' with
             | Some c ->
                 let p =
                   String.sub hostport (c + 1)
                     (String.length hostport - c - 1)
                 in
                 (match int_of_string_opt p with
                  | Some port -> (String.sub hostport 0 c, Some port)
                  | None -> (hostport, None))
             | None -> (hostport, None)
           in
           let segments =
             String.split_on_char '/' path |> List.filter (fun s -> s <> "")
           in
           (match List.rev segments with
            | [] -> Error "missing project id"
            | project_id :: rev_prefix ->
                if public_key = "" || host = "" then
                  Error "missing public key or host"
                else
                  Ok
                    {
                      scheme;
                      public_key;
                      host;
                      port;
                      project_id;
                      path_prefix =
                        (match List.rev rev_prefix with
                         | [] -> ""
                         | prefix -> "/" ^ String.concat "/" prefix);
                    }))

(* Dsn::envelope_api_url *)
let envelope_api_url dsn =
  Printf.sprintf "%s://%s%s%s/api/%s/envelope/" dsn.scheme dsn.host
    (match dsn.port with Some p -> ":" ^ string_of_int p | None -> "")
    dsn.path_prefix dsn.project_id

(* Dsn::to_auth(user_agent): "Sentry sentry_version=7,
   sentry_client=<ua>, sentry_key=<public_key>". ClientOptions::
   default user_agent is the sentry-rust SDK identifier; the
   exact SDK version is a build-time constant upstream. *)
let sentry_auth_header ?(user_agent = "sentry-rust") dsn =
  Printf.sprintf "Sentry sentry_version=7, sentry_client=%s, sentry_key=%s"
    user_agent dsn.public_key

(* ---------- ring buffer + tag collection (lib.rs) ---------- *)

type ring_buffer = { max : int; mutable buf : string }

let ring_create capacity = { max = capacity; buf = "" }

(* RingBuffer::push_bytes: keep only the trailing [max] bytes. *)
let ring_push ring data =
  if data <> "" then
    if String.length data >= ring.max then
      ring.buf <-
        String.sub data (String.length data - ring.max) ring.max
    else begin
      let keep = ring.max - String.length data in
      let cur =
        if String.length ring.buf > keep then
          String.sub ring.buf (String.length ring.buf - keep) keep
        else ring.buf
      in
      ring.buf <- cur ^ data
    end

let ring_snapshot ring = ring.buf

type feedback = {
  ring : ring_buffer;
  mutable tags : (string * string) list;
}

let feedback_create ?(capacity = default_max_bytes) () =
  { ring = ring_create capacity; tags = [] }

let feedback_write fb data = ring_push fb.ring data

(* LogWriteFailureReporter::report_failure bypasses tracing. *)
let report_log_failure fb diagnostic = ring_push fb.ring diagnostic

(* FeedbackMetadataLayer::on_event: expand tags_json first
   (ordinary fields win on duplicate keys because extend happens
   after remove but before insert into the shared map... upstream
   visitor.tags.extend(tags) lets tags_json overwrite same-name
   fields), then insert under the MAX_FEEDBACK_TAGS cap: new
   keys beyond the cap are dropped, existing keys still update. *)
let record_feedback_tags fb fields =
  let fields =
    match List.assoc_opt "tags_json" fields with
    | Some json -> (
        let rest = List.remove_assoc "tags_json" fields in
        match J.of_string json with
        | Ok (J.Obj pairs)
          when List.for_all
                 (fun (_, v) -> match v with J.Str _ -> true | _ -> false)
                 pairs ->
            (* serde BTreeMap<String, String>: any non-string value
               fails the whole expansion (tags_json already removed);
               duplicate keys keep the last value. *)
            let expanded =
              List.fold_left
                (fun acc (k, v) ->
                  match v with
                  | J.Str value -> (k, value) :: List.remove_assoc k acc
                  | _ -> acc)
                [] pairs
              |> List.rev
            in
            (* BTreeMap extend: expanded overwrites same-name *)
            List.filter
              (fun (k, _) -> not (List.mem_assoc k expanded))
              rest
            @ expanded
        | _ -> rest)
    | None -> fields
  in
  if fields <> [] then
    List.iter
      (fun (k, v) ->
        if List.length fb.tags >= max_feedback_tags
           && not (List.mem_assoc k fb.tags)
        then ()
        else
          fb.tags <-
            (k, v) :: List.remove_assoc k fb.tags)
      fields

(* FeedbackRequestTags snapshot: Options collapse to "" and
   bools/numbers to their Display spelling before emission. *)
type feedback_request_tags = {
  endpoint : string;
  auth_header_attached : bool;
  auth_header_name : string option;
  auth_mode : string option;
  auth_retry_after_unauthorized : bool option;
  auth_recovery_mode : string option;
  auth_recovery_phase : string option;
  auth_connection_reused : bool option;
  auth_request_id : string option;
  auth_cf_ray : string option;
  auth_error : string option;
  auth_error_code : string option;
  auth_recovery_followup_success : bool option;
  auth_recovery_followup_status : int option;
}

let feedback_request_tag_fields t =
  let opt = Option.value ~default:"" in
  let opt_bool = function
    | Some b -> string_of_bool b
    | None -> ""
  in
  [
    ("endpoint", Printf.sprintf "%S" t.endpoint);
    ("auth_header_attached", string_of_bool t.auth_header_attached);
    ("auth_header_name", Printf.sprintf "%S" (opt t.auth_header_name));
    ("auth_mode", Printf.sprintf "%S" (opt t.auth_mode));
    ( "auth_retry_after_unauthorized",
      Printf.sprintf "%S" (opt_bool t.auth_retry_after_unauthorized) );
    ("auth_recovery_mode", Printf.sprintf "%S" (opt t.auth_recovery_mode));
    ("auth_recovery_phase", Printf.sprintf "%S" (opt t.auth_recovery_phase));
    ( "auth_connection_reused",
      Printf.sprintf "%S" (opt_bool t.auth_connection_reused) );
    ("auth_request_id", Printf.sprintf "%S" (opt t.auth_request_id));
    ("auth_cf_ray", Printf.sprintf "%S" (opt t.auth_cf_ray));
    ("auth_error", Printf.sprintf "%S" (opt t.auth_error));
    ("auth_error_code", Printf.sprintf "%S" (opt t.auth_error_code));
    ( "auth_recovery_followup_success",
      Printf.sprintf "%S" (opt_bool t.auth_recovery_followup_success) );
    ( "auth_recovery_followup_status",
      Printf.sprintf "%S"
        (match t.auth_recovery_followup_status with
         | Some s -> string_of_int s
         | None -> "") );
  ]

(* ---------- snapshot + event shaping ---------- *)

type attachment = {
  filename : string;
  content_type : string option;
  buffer : string;
}

type snapshot = {
  bytes : string;
  tags : (string * string) list;
  thread_id : string;
}

let snapshot fb ~thread_id =
  {
    bytes = ring_snapshot fb.ring;
    tags =
      List.sort (fun (a, _) (b, _) -> String.compare a b) fb.tags;
    thread_id =
      (match thread_id with
       | Some id -> id
       | None ->
           "no-active-thread-"
           ^ U.uuid_of_bytes (U.random_bytes 16));
  }

let display_classification = function
  | "bug" -> "Bug"
  | "bad_result" -> "Bad result"
  | "good_result" -> "Good result"
  | "safety_check" -> "Safety check"
  | _ -> "Other"

let reserved_tag_keys =
  [ "thread_id"; "classification"; "cli_version"; "session_source"; "reason" ]

(* FeedbackSnapshot::upload_tags. BTreeMap ordering on output;
   reserved keys cannot be overridden by client or collected
   tags; client tags win over collected tags (vacant-entry
   insert order). Reason preview: first 200 chars, CR/LF -> ' '. *)
let upload_tags snap ~cli_version ~classification ~reason ~client_tags
    ~session_source =
  let tags = ref [] in
  let insert k v = tags := (k, v) :: List.remove_assoc k !tags in
  insert "thread_id" snap.thread_id;
  insert "classification" classification;
  insert "cli_version" cli_version;
  (match session_source with
   | Some source -> insert "session_source" source
   | None -> ());
  (match reason with
   | Some reason ->
       let preview =
         U.utf8_take_chars 200 reason
         |> String.map (fun c -> if c = '\r' || c = '\n' then ' ' else c)
       in
       insert "reason" preview
   | None -> ());
  let merge source =
    List.iter
      (fun (k, v) ->
        if List.mem k reserved_tag_keys then ()
        else if not (List.mem_assoc k !tags) then insert k v)
      source
  in
  (match client_tags with Some tags -> merge tags | None -> ());
  merge snap.tags;
  List.sort (fun (a, _) (b, _) -> String.compare a b) !tags

type feedback_event = {
  event_id : string;
  level : string;
  title : string;
  fingerprint : string list option;
  exception_ : (string * string) option;
  tags : (string * string) list;
}

(* FeedbackSnapshot::feedback_event. *)
let feedback_event snap ~cli_version ~classification ~reason ~client_tags
    ~session_source =
  let level =
    match classification with
    | "bug" | "bad_result" | "safety_check" -> "error"
    | _ -> "info"
  in
  let custom_title =
    match client_tags with
    | Some tags -> (
        match List.assoc_opt "feedback_title" tags with
        | Some title ->
            let title = U.trim title in
            if title = "" then None else Some title
        | None -> None)
    | None -> None
  in
  let title =
    match custom_title with
    | Some title -> title
    | None ->
        Printf.sprintf "[%s]: Codex session %s"
          (display_classification classification)
          snap.thread_id
  in
  let event_id = U.uuid_of_bytes (U.random_bytes 16) in
  {
    event_id;
    level;
    title;
    (* A shared title must not merge independent reports. *)
    fingerprint =
      (match custom_title with Some _ -> Some [ event_id ] | None -> None);
    exception_ =
      (match reason with Some reason -> Some (title, reason) | None -> None);
    tags =
      upload_tags snap ~cli_version ~classification ~reason ~client_tags
        ~session_source;
  }

(* sentry::protocol::Event JSON (fields upstream sets; the rest
   are SDK defaults omitted here). *)
let event_to_json ~timestamp ev =
  let fields =
    [
      ("event_id", J.str ev.event_id);
      ("timestamp", J.float timestamp);
      ("level", J.str ev.level);
      ("message", J.obj [ ("formatted", J.str ev.title) ]);
      ( "tags",
        J.obj (List.map (fun (k, v) -> (k, J.str v)) ev.tags) );
    ]
  in
  let fields =
    match ev.fingerprint with
    | Some fp -> fields @ [ ("fingerprint", J.arr (List.map J.str fp)) ]
    | None -> fields
  in
  let fields =
    match ev.exception_ with
    | Some (ty, value) ->
        fields
        @ [
            ( "exception",
              J.obj
                [
                  ( "values",
                    J.arr
                      [
                        J.obj
                          [ ("type", J.str ty); ("value", J.str value) ];
                      ] );
                ] );
          ]
    | None -> fields
  in
  J.obj fields

let log_attachment snap logs_override =
  {
    filename = "codex-logs.log";
    content_type = Some "text/plain";
    buffer = Option.value logs_override ~default:snap.bytes;
  }

(* ---------- envelope encoding (upload.rs) ---------- *)

type envelope_item =
  | Event_item of feedback_event
  | Attachment_item of attachment

(* Envelope::to_writer: header JSON line, then per item an
   item-header JSON line + raw payload. *)
let envelope_to_bytes ~timestamp ~event_id items =
  let buf = Buffer.create 4096 in
  Buffer.add_string buf
    (J.to_string (J.obj [ ("event_id", J.str event_id) ]));
  Buffer.add_char buf '\n';
  List.iter
    (fun item ->
      let header, payload =
        match item with
        | Event_item ev ->
            let payload = J.to_string (event_to_json ~timestamp ev) in
            ( J.obj
                [
                  ("type", J.str "event");
                  ("length", J.int (String.length payload));
                ],
              payload )
        | Attachment_item att ->
            let fields =
              [
                ("type", J.str "attachment");
                ("length", J.int (String.length att.buffer));
                ("filename", J.str att.filename);
              ]
              @ (match att.content_type with
                 | Some ct -> [ ("content_type", J.str ct) ]
                 | None -> [])
            in
            (J.obj fields, att.buffer)
      in
      Buffer.add_string buf (J.to_string header);
      Buffer.add_char buf '\n';
      Buffer.add_string buf payload;
      Buffer.add_char buf '\n')
    items;
  Buffer.contents buf

(* gzip with real DEFLATE compression (Codex_compress);
   encode_envelope below still reuses the raw envelope when
   gzip does not make it smaller, exactly as upstream. *)
let gzip_stored = Codex_compress.gzip_compress

(* encode_envelope: gzip, but reuse the raw envelope when gzip
   does not make it smaller. Returns (body, decoded_bytes). *)
let encode_envelope ~timestamp ~event_id items =
  let raw = envelope_to_bytes ~timestamp ~event_id items in
  let decoded = String.length raw in
  let gz = gzip_stored raw in
  if String.length gz >= decoded then (raw, decoded) else (gz, decoded)

let encode_attachment_envelope ~timestamp ~event_id att =
  if String.length att.buffer > max_decoded_upload_bytes then
    Error "feedback attachment exceeds the size limit"
  else
    let body, decoded =
      encode_envelope ~timestamp ~event_id [ Attachment_item att ]
    in
    if decoded > max_decoded_upload_bytes then
      Error "feedback attachment envelope exceeds the size limit"
    else Ok body

(* ---------- rate-limit headers (upload.rs) ---------- *)

(* parse_retry_after: u64 delta-seconds, else HTTP-date delta
   clamped at zero; unparsable is None. *)
let parse_retry_after ~now_epoch value =
  (* Rust u64::from_str: optional leading '+', digits only, and
     overflow past u64::MAX fails (then HTTP-date also fails). *)
  let digits =
    let body =
      if String.length value > 0 && value.[0] = '+' then
        String.sub value 1 (String.length value - 1)
      else value
    in
    let stripped =
      let i = ref 0 in
      while !i < String.length body && body.[!i] = '0' do
        incr i
      done;
      String.sub body !i (String.length body - !i)
    in
    if
      body <> ""
      && (let rec go i =
            i >= String.length body
            || (body.[i] >= '0' && body.[i] <= '9' && go (i + 1))
          in
          go 0)
      && (String.length stripped < 20
          || (String.length stripped = 20
              && stripped <= "18446744073709551615"))
    then Some body
    else None
  in
  match digits with
  | Some body -> float_of_string_opt body
  | None ->
    match Codex_retry.parse_http_date value with
    | Some epoch -> Some (max 0.0 (Int64.to_float epoch -. now_epoch))
    | None -> None

(* sentry_rate_limit_delay over all X-Sentry-Rate-Limits values. *)
let sentry_rate_limit_delay header_values =
  let best = ref None in
  List.iter
    (fun value ->
      List.iter
        (fun quota ->
          let fields = String.split_on_char ':' (U.trim quota) in
          let seconds = match fields with s :: _ -> s | [] -> "" in
          let categories =
            match fields with _ :: c :: _ -> c | _ -> ""
          in
          let applies =
            categories = ""
            || List.exists
                 (fun cat -> cat = "error" || cat = "attachment")
                 (String.split_on_char ';' categories)
          in
          if applies then begin
            let delay =
              match float_of_string_opt seconds with
              | Some secs
                when secs = secs && secs >= 0.0
                     && secs < 1.8446744073709552e19 ->
                  (* Duration::try_from_secs_f64(ceil): inf/NaN/
                     negative/overflow all fall back to 60s. *)
                  ceil secs
              | _ -> default_rate_limit_secs
            in
            best :=
              Some
                (match !best with
                 | Some b -> max b delay
                 | None -> delay)
          end)
        (String.split_on_char ',' value))
    header_values;
  !best

let header_values headers name =
  List.filter_map
    (fun (k, v) ->
      if String.lowercase_ascii k = name then Some v else None)
    headers

(* ---------- send path (upload.rs + report_upload.rs) ---------- *)

type transport_failure = {
  message : string;
  is_timeout : bool;
  is_connect : bool;
  is_request : bool;
  is_body : bool;
  has_failure_class : bool;
}

type send_outcome =
  | Responded of { status : int; headers : (string * string) list }
  | Transport_failed of transport_failure

(* The sqrequest engine reports one stderr string; classification
   into timeout/connect/request/body is by wording, mirroring
   http-client failure classes at the boundary we can observe. *)
let classify_transport_error message =
  let lower = String.lowercase_ascii message in
  let has sub = U.contains_substring lower sub in
  {
    message;
    is_timeout = has "timeout" || has "timed out";
    is_connect = has "connect" || has "dns" || has "resolve";
    is_request = has "request" || has "tls" || has "handshake";
    is_body = has "body" || has "eof" || has "closed";
    has_failure_class = false;
  }

let default_send (req : T.http_request) =
  match T.Sqrequest_transport.send req with
  | Ok resp -> Responded { status = resp.status; headers = resp.headers }
  | Error message -> Transport_failed (classify_transport_error message)

(* envelope_request: POST to the DSN envelope URL with
   X-Sentry-Auth; Content-Encoding: gzip iff the persisted body
   starts with the gzip magic (an uncompressed envelope starts
   with a JSON header). *)
let envelope_request dsn body =
  let is_gzip =
    String.length body >= 2 && body.[0] = '\x1f' && body.[1] = '\x8b'
  in
  {
    T.meth = "POST";
    url = envelope_api_url dsn;
    headers =
      [ ("X-Sentry-Auth", sentry_auth_header dsn) ]
      @ (if is_gzip then [ ("Content-Encoding", "gzip") ] else []);
    body = Some body;
  }

type envelope_kind = Event_kind | Attachment_kind

(* send_envelope: shared deadline; the event (core) is never
   replayed, attachments retry at most twice (250ms, 500ms)
   on 408/429/5xx or timeout/connect/request/body transport
   failures without a failure class. A nonzero Sentry quota or
   a successful response carrying a nonzero/invalid Retry-After
   marks the whole report rate-limited and stops. A 429 without
   Retry-After, or with retries exhausted, also marks
   rate-limited. An invalid Retry-After on a retryable response
   waits out the deadline instead of sending immediately; a
   cooldown reaching the deadline defers to a later submission.
   Returns the final status or the transport message. *)
let send_envelope ~send ~now ~sleep dsn body kind ~deadline ~rate_limited =
  let retry_delays = ref [ 0.250; 0.500 ] in
  let rec loop () =
    let timeout = deadline -. now () in
    if timeout <= 0.0 then Error "feedback upload deadline exceeded"
    else
      let response = send (envelope_request dsn body) in
      let quota_stop =
        match response with
        | Responded { status; headers } ->
            let quota =
              sentry_rate_limit_delay
                (header_values headers "x-sentry-rate-limits")
            in
            (match quota with Some d when d <> 0.0 -> true | _ -> false)
            || (status >= 200 && status < 300
                &&
                match header_values headers "retry-after" with
                | value :: _ ->
                    (match parse_retry_after ~now_epoch:(now ()) value with
                     | None -> true
                     | Some d -> d <> 0.0)
                | [] -> false)
        | Transport_failed _ -> false
      in
      if quota_stop then begin
        rate_limited := true;
        finish response
      end
      else
        let retryable =
          match response with
          | Responded { status; _ } ->
              status = 408 || status = 429 || (status >= 500 && status <= 599)
          | Transport_failed e ->
              e.is_timeout
              || ((not e.has_failure_class)
                  && (e.is_connect || e.is_request || e.is_body))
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
            | Responded { status = 429; headers } ->
                retry_delay = None
                || header_values headers "retry-after" = []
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
                  | Responded { headers; _ } -> (
                      match header_values headers "retry-after" with
                      | value :: _ ->
                          Some
                            (match
                               parse_retry_after ~now_epoch:(now ()) value
                             with
                             | Some d -> d
                             | None -> deadline -. now ())
                      | [] -> None)
                  | Transport_failed _ -> None
                in
                let delay = max retry_delay (Option.value retry_after ~default:0.0) in
                if delay >= deadline -. now () then begin
                  rate_limited := true;
                  finish response
                end
                else begin
                  sleep delay;
                  loop ()
                end
  and finish = function
    | Responded { status; _ } -> Ok status
    | Transport_failed e ->
        Error ("failed to upload feedback to Sentry: " ^ e.message)
  in
  loop ()

(* FeedbackTransport::send (report_upload.rs): one attempt, no
   retries; callers own retry decisions and retain the bytes. *)
type feedback_delivery =
  | Accepted of { retry_after : float option }
  | Rejected of { status : int; retry_after : float option }
  | Unconfirmed

let feedback_transport_send ~send ~now dsn envelope =
  match send (envelope_request dsn envelope) with
  | Transport_failed _ -> Unconfirmed
  | Responded { status; headers } ->
      let retry_after =
        List.fold_left
          (fun acc value ->
            let delay =
              Option.value
                (parse_retry_after ~now_epoch:(now ()) value)
                ~default:default_rate_limit_secs
            in
            Some (match acc with Some a -> max a delay | None -> delay))
          None
          (header_values headers "retry-after")
      in
      let retry_after =
        match
          ( retry_after,
            sentry_rate_limit_delay
              (header_values headers "x-sentry-rate-limits") )
        with
        | Some a, Some b -> Some (max a b)
        | Some a, None -> Some a
        | None, b -> b
      in
      let retry_after =
        if status = 429 && retry_after = None then
          Some default_rate_limit_secs
        else retry_after
      in
      if status >= 200 && status < 300 then Accepted { retry_after }
      else Rejected { status; retry_after }

(* Uuid::parse_str spellings (hyphenated, simple, braced, urn)
   normalized to the hyphenated lowercase Display form the
   envelope header carries. *)
let uuid_normalize value =
  let hex_digits text =
    let rec go i =
      i >= String.length text
      || ((text.[i] >= '0' && text.[i] <= '9')
          || (text.[i] >= 'a' && text.[i] <= 'f')
          || (text.[i] >= 'A' && text.[i] <= 'F'))
         && go (i + 1)
    in
    go 0
  in
  let hyphenated text =
    String.length text = 36
    && text.[8] = '-' && text.[13] = '-' && text.[18] = '-'
    && text.[23] = '-'
    &&
    let stripped =
      String.concat ""
        (String.split_on_char '-' text)
    in
    String.length stripped = 32 && hex_digits stripped
  in
  let candidate =
    if String.length value = 32 && hex_digits value then
      Some
        (String.sub value 0 8 ^ "-" ^ String.sub value 8 4 ^ "-"
       ^ String.sub value 12 4 ^ "-" ^ String.sub value 16 4 ^ "-"
       ^ String.sub value 20 12)
    else if
      String.length value = 38
      && value.[0] = '{'
      && value.[37] = '}'
    then Some (String.sub value 1 36)
    else if
      String.length value = 45
      && String.sub value 0 9 = "urn:uuid:"
    then Some (String.sub value 9 36)
    else Some value
  in
  match candidate with
  | Some text when hyphenated text -> Some (String.lowercase_ascii text)
  | _ -> None

(* prepare_report_event: stable caller UUID as event id; auth
   tags retained only when this report's caller supplied them. *)
let prepare_report_event snap ~cli_version ~report_id ~classification ~reason
    ~client_tags ~session_source ~timestamp =
  match uuid_normalize report_id with
  | None -> Error "invalid feedback report ID"
  | Some report_id ->
    let ev =
      feedback_event snap ~cli_version ~classification ~reason ~client_tags
        ~session_source
    in
    let caller_has key =
      match client_tags with
      | Some tags -> List.mem_assoc key tags
      | None -> false
    in
    let ev =
      {
        ev with
        event_id = report_id;
        tags =
          List.filter
            (fun (k, _) ->
              (k <> "account_id" && k <> "chatgpt_user_id") || caller_has k)
            ev.tags;
      }
    in
    let body, decoded =
      encode_envelope ~timestamp ~event_id:report_id [ Event_item ev ]
    in
    if decoded > max_event_bytes then
      Error "feedback envelope exceeds the size limit"
    else Ok body

let prepare_report_attachment ~report_id ~timestamp att =
  match uuid_normalize report_id with
  | None -> Error "invalid feedback report ID"
  | Some report_id -> (
      (* prepare_envelope only: the decoded-envelope bound, not
         encode_attachment_envelope's attachment bound. *)
      let body, decoded =
        encode_envelope ~timestamp ~event_id:report_id
          [ Attachment_item att ]
      in
      if decoded > max_decoded_upload_bytes then
        Error "feedback envelope exceeds the size limit"
      else Ok body)

(* ---------- upload_feedback (lib.rs) ---------- *)

type upload_options = {
  classification : string;
  reason : string option;
  client_tags : (string * string) list option;
  include_logs : bool;
  rollouts : attachment list;
  extra_attachments : attachment list;
  diagnostics_text : string option;
  session_source : string option;
  logs_override : string option;
}

(* Attachment order: logs, extra attachments, diagnostics,
   rollout archive, then remaining diagnostic paths. The
   caller supplies the rollout bucket through [upload_rollouts]
   below (rollout_archive.rs packing, fix round 4) and splices
   its results at the [options.rollouts] position. *)
let ordered_attachments snap options =
  (if options.include_logs then [ log_attachment snap options.logs_override ]
   else [])
  @ options.extra_attachments
  @ (match (options.include_logs, options.diagnostics_text) with
     | true, Some text ->
         [
           {
             filename = "codex-connectivity-diagnostics.txt";
             content_type = Some "text/plain";
             buffer = text;
           };
         ]
     | _ -> [])
  @ options.rollouts

(* upload_feedback_with_dsn: accept the event before reading
   diagnostics; all envelopes share one deadline; attachment
   failures are collected, not fatal until the end. *)
let upload_feedback ~send ~now ~sleep ~cli_version snap options ~on_accepted =
  match parse_dsn sentry_dsn with
  | Error err -> Error ("invalid DSN: " ^ err)
  | Ok dsn ->
      let deadline = now () +. upload_timeout_secs in
      let ev =
        feedback_event snap ~cli_version
          ~classification:options.classification ~reason:options.reason
          ~client_tags:options.client_tags
          ~session_source:options.session_source
      in
      let report_id = ev.event_id in
      let event_body, event_bytes =
        encode_envelope ~timestamp:(now ()) ~event_id:report_id
          [ Event_item ev ]
      in
      if event_bytes > max_event_bytes then
        Error "feedback event exceeds the size limit"
      else
        let rate_limited = ref false in
        match
          send_envelope ~send ~now ~sleep dsn event_body Event_kind ~deadline
            ~rate_limited
        with
        | Error err -> Error err
        | Ok status when status < 200 || status >= 300 ->
            Error
              (Printf.sprintf
                 "Sentry rejected feedback upload with HTTP status %s"
                 (U.http_status_display status))
        | Ok _ ->
            on_accepted report_id;
            let attachments = ordered_attachments snap options in
            let attachments_failed = ref false in
            let rec go = function
              | [] -> ()
              | att :: rest ->
                  if !rate_limited || now () >= deadline then
                    attachments_failed := true
                  else begin
                    (match
                       encode_attachment_envelope ~timestamp:(now ())
                         ~event_id:report_id att
                     with
                     | Error _ -> attachments_failed := true
                     | Ok body -> (
                         match
                           send_envelope ~send ~now ~sleep dsn body
                             Attachment_kind ~deadline ~rate_limited
                         with
                         | Ok status when status >= 200 && status < 300 -> ()
                         | _ -> attachments_failed := true));
                    go rest
                  end
            in
            go attachments;
            if !attachments_failed then
              Error
                "feedback report was accepted, but some attachments failed \
                 to upload"
            else Ok ()

(* ---------- rollout archive (feedback/src/rollout_archive.rs) ----------
   Bounded rollouts.tar.gz attachment for feedback uploads:
   tar (GNU headers, mode 0o600, mtime 0) inside gzip
   (flate2 Compression::default class; here Codex_compress
   DEFLATE), spool budget = max_bytes on the compressed
   stream, then a Sentry-envelope framing measure. Retry
   without optional images/omissions when only they put the
   archive over budget; otherwise fall back to individual
   attachments. Path attachments are read at upload time;
   oversized/nonregular files are skipped in the archive arm
   and error in the individual arm, as upstream. *)

type feedback_rollouts = {
  selected_rollouts : attachment list;
  rollout_images : attachment option;
  rollout_omissions : attachment option;
}

let empty_feedback_rollouts =
  { selected_rollouts = []; rollout_images = None; rollout_omissions = None }

type attachment_path = {
  attachment_path : string;
  attachment_filename_override : string option;
}

(* mime_guess first_or_octet_stream for the extensions feedback
   attachments actually carry; unknown extensions are
   application/octet-stream. *)
let attachment_content_type filename =
  let extension =
    match String.rindex_opt filename '.' with
    | Some i when i + 1 < String.length filename ->
        Some
          (String.lowercase_ascii
             (String.sub filename (i + 1)
                (String.length filename - i - 1)))
    | _ -> None
  in
  match extension with
  | Some "jsonl" -> "text/plain"
  | Some "json" -> "application/json"
  | Some "log" | Some "txt" -> "text/plain"
  | Some "png" -> "image/png"
  | Some "jpg" | Some "jpeg" -> "image/jpeg"
  | Some "gif" -> "image/gif"
  | Some "webp" -> "image/webp"
  | Some "sqlite3" | Some "db" -> "application/vnd.sqlite3"
  | Some "gz" -> "application/gzip"
  | Some "zst" -> "application/zstd"
  | Some "zip" -> "application/zip"
  | Some "tar" -> "application/x-tar"
  | Some "md" -> "text/markdown"
  | Some "toml" -> "application/toml"
  | Some "yaml" | Some "yml" -> "application/yaml"
  | _ -> "application/octet-stream"

(* FeedbackAttachmentPath::read_attachment (plain-file arm):
   regular file within max_bytes, read capped at max_bytes+1
   so a file that grows past the limit is still skipped;
   filename override wins over the basename, missing basename
   is "extra-log.log". The recognized-rollout arm (decoded
   JSONL from a .jsonl.zst sibling) needs a zstd decoder the
   provider partition does not carry; such paths read as
   their stored bytes here and are registered as the residual
   of item 37. *)
let read_attachment_path ~max_bytes path =
  try
    let stat = Unix.stat path.attachment_path in
    if stat.Unix.st_kind <> Unix.S_REG then Ok None
    else if stat.Unix.st_size > max_bytes then Ok None
    else begin
      let channel = open_in_bin path.attachment_path in
      let buffer = Buffer.create (min max_bytes 65536) in
      let chunk = Bytes.create 65536 in
      let rec go () =
        if Buffer.length buffer > max_bytes then ()
        else begin
          let want =
            min (Bytes.length chunk) (max_bytes + 1 - Buffer.length buffer)
          in
          let read = input channel chunk 0 want in
          if read > 0 then begin
            Buffer.add_subbytes buffer chunk 0 read;
            go ()
          end
        end
      in
      go ();
      close_in channel;
      let buffer = Buffer.contents buffer in
      if String.length buffer > max_bytes then Ok None
      else begin
        let filename =
          match path.attachment_filename_override with
          | Some name -> name
          | None -> (
              match Filename.basename path.attachment_path with
              | "" | "/" -> "extra-log.log"
              | name -> name)
        in
        Ok
          (Some
             {
               filename;
               content_type = Some (attachment_content_type filename);
               buffer;
             })
      end
    end
  with Unix.Unix_error (error, _, _) ->
    Error (Unix.error_message error)

(* tar::Header::new_gnu + set_size/set_mode(0o600)/set_mtime(0)/
   set_entry_type(Regular), append_data path handling: names
   over 100 bytes get a GNU longname ('L', "././@LongLink")
   entry first. Numeric fields are zero-padded octal with a
   NUL terminator; the checksum field is 6 octal digits, NUL,
   space. Archive ends with two zero blocks. *)
let tar_octal_field width value =
  let digits = Printf.sprintf "%0*o" (width - 1) value in
  let digits =
    if String.length digits > width - 1 then
      String.sub digits (String.length digits - (width - 1)) (width - 1)
    else digits
  in
  digits ^ "\x00"

let tar_header ~name ~size ~typeflag =
  let header = Bytes.make 512 '\x00' in
  let put offset text =
    Bytes.blit_string text 0 header offset
      (min (String.length text) (512 - offset))
  in
  put 0 (String.sub name 0 (min 100 (String.length name)));
  put 100 (tar_octal_field 8 0o600);
  put 108 (tar_octal_field 8 0);
  put 116 (tar_octal_field 8 0);
  put 124 (tar_octal_field 12 size);
  put 136 (tar_octal_field 12 0);
  Bytes.fill header 148 8 ' ';
  Bytes.set header 156 typeflag;
  put 257 "ustar ";
  put 263 " \x00";
  put 329 (tar_octal_field 8 0);
  put 337 (tar_octal_field 8 0);
  let checksum = ref 0 in
  Bytes.iter (fun c -> checksum := !checksum + Char.code c) header;
  put 148 (Printf.sprintf "%06o\x00 " !checksum);
  Bytes.to_string header

let tar_append buf ~name buffer =
  if String.length name > 100 then begin
    let longname = name ^ "\x00" in
    Buffer.add_string buf
      (tar_header ~name:"././@LongLink" ~size:(String.length longname)
         ~typeflag:'L');
    Buffer.add_string buf longname;
    let padding = (512 - (String.length longname mod 512)) mod 512 in
    Buffer.add_string buf (String.make padding '\x00')
  end;
  Buffer.add_string buf
    (tar_header ~name ~size:(String.length buffer) ~typeflag:'0');
  Buffer.add_string buf buffer;
  let padding = (512 - (String.length buffer mod 512)) mod 512 in
  Buffer.add_string buf (String.make padding '\x00')

type archive_error = {
  archive_error_message : string;
  archive_error_file_too_large : bool;
}

(* append_rollout: oversized entries are skipped; an empty,
   dot, separator/colon-bearing or duplicate filename is
   skipped unless it is a trusted rollout
   (content_type = ROLLOUT_CONTENT_TYPE), which is renamed
   custom-rollout-{filenames.len()}.jsonl, probing upward. *)
let append_rollout buf filenames rollout ~max_bytes =
  if String.length rollout.buffer > max_bytes then ()
  else begin
    let invalid =
      rollout.filename = ""
      || rollout.filename = "." || rollout.filename = ".."
      || String.contains rollout.filename '/'
      || String.contains rollout.filename '\\'
      || String.contains rollout.filename ':'
      || List.mem rollout.filename !filenames
    in
    let filename =
      if not invalid then Some rollout.filename
      else if rollout.content_type <> Some rollout_content_type then None
      else begin
        let rec probe index =
          let candidate = Printf.sprintf "custom-rollout-%d.jsonl" index in
          if List.mem candidate !filenames then probe (index + 1)
          else candidate
        in
        Some (probe (List.length !filenames))
      end
    in
    match filename with
    | None -> ()
    | Some filename ->
        tar_append buf ~name:filename rollout.buffer;
        filenames := filename :: !filenames
  end

(* upload_archive: paths first (read errors skip the entry),
   then the buffered rollouts; no entries is Ok None. The
   compressed stream is budget-checked at max_bytes
   (BudgetWriter FileTooLarge), then the Sentry framing
   measure: empty-attachment envelope length + archive bytes
   + extra decimal digits of the length field. *)
let upload_archive ~event_id ~paths rollouts ~max_bytes =
  let tar = Buffer.create 8192 in
  let filenames = ref [] in
  List.iter
    (fun path ->
      match read_attachment_path ~max_bytes path with
      | Ok (Some rollout) -> append_rollout tar filenames rollout ~max_bytes
      | Ok None -> ()
      | Error _ -> ())
    paths;
  List.iter
    (fun rollout -> append_rollout tar filenames rollout ~max_bytes)
    rollouts;
  if !filenames = [] then Ok None
  else begin
    Buffer.add_string tar (String.make 1024 '\x00');
    let archive = Codex_compress.gzip_compress (Buffer.contents tar) in
    if String.length archive > max_bytes then
      Error
        {
          archive_error_message =
            "compressed rollout archive exceeds the size limit";
          archive_error_file_too_large = true;
        }
    else begin
      let attachment =
        {
          filename = "rollouts.tar.gz";
          content_type = Some "application/gzip";
          buffer = archive;
        }
      in
      let framing =
        String.length
          (envelope_to_bytes ~timestamp:0.0 ~event_id
             [ Attachment_item { attachment with buffer = "" } ])
      in
      let archive_bytes = String.length archive in
      let digits =
        let rec go value acc =
          if value >= 10 then go (value / 10) (acc + 1) else acc
        in
        go archive_bytes 0
      in
      if framing + archive_bytes + digits > max_bytes then
        Error
          {
            archive_error_message =
              "rollout archive envelope exceeds the size limit";
            archive_error_file_too_large = true;
          }
      else Ok (Some attachment)
    end
  end

(* upload_rollouts: selected+images+omissions in one archive;
   a FileTooLarge archive with optional images/omissions
   retries without them; any other failure uploads the
   buffered rollouts individually, then the paths (whose read
   failures now error with the upstream context). *)
let upload_rollouts ~event_id ~paths rollouts ~max_bytes =
  let optional =
    (match rollouts.rollout_images with Some a -> [ a ] | None -> [])
    @ (match rollouts.rollout_omissions with Some a -> [ a ] | None -> [])
  in
  let archive =
    upload_archive ~event_id ~paths
      (rollouts.selected_rollouts @ optional)
      ~max_bytes
  in
  let archive =
    match archive with
    | Error error
      when error.archive_error_file_too_large && optional <> [] ->
        upload_archive ~event_id ~paths rollouts.selected_rollouts
          ~max_bytes
    | other -> other
  in
  match archive with
  | Ok None -> []
  | Ok (Some attachment) -> [ Ok attachment ]
  | Error _ ->
      List.map
        (fun attachment -> Ok attachment)
        (rollouts.selected_rollouts @ optional)
      @ List.map
          (fun path ->
            match read_attachment_path ~max_bytes path with
            | Ok (Some attachment) -> Ok attachment
            | Ok None ->
                Error
                  "feedback attachment is not a regular file or exceeds \
                   the size limit"
            | Error message -> Error message)
          paths

(* ---------- local feedback export (feedback/src/archive.rs) ----------
   Atomic ZIP export with bounded contents and no file
   replacement: report.json first, attachments under
   attachments/{index:04}/{basename}, manifest.json last.
   The byte budget counts uncompressed content writes only
   (BudgetWriter wraps the content writes; ZIP headers are
   the writer's own), the count budget caps attachments at
   128 by default, optional images/omissions use only the
   remaining budget, and publication is same-directory
   no-clobber (link + unlink of the temp file), so a failed
   export leaves no partial ZIP. Entries are DEFLATE
   (Codex_compress) with CRC-32; timestamps are the ZIP epoch
   (zip-rs DateTime default class), external attributes
   regular-file 0o644. *)

type archive_input =
  | Archive_owned of attachment
  | Archive_path of attachment_path

type archive_limits = {
  archive_max_bytes : int;
  archive_max_attachments : int;
}

let default_archive_limits =
  {
    archive_max_bytes = max_decoded_upload_bytes;
    archive_max_attachments = 128;
  }

let zip_local_header ~name ~crc ~compressed_size ~size =
  let buf = Buffer.create (30 + String.length name) in
  let put16 value =
    Buffer.add_char buf (Char.chr (value land 0xff));
    Buffer.add_char buf (Char.chr ((value lsr 8) land 0xff))
  in
  let put32 value =
    for i = 0 to 3 do
      Buffer.add_char buf (Char.chr ((value lsr (8 * i)) land 0xff))
    done
  in
  put32 0x04034b50;
  put16 20;
  (* version needed: deflate *)
  put16 0x0800;
  (* flags: UTF-8 names *)
  put16 8;
  (* method: deflated *)
  put16 0;
  (* mod time: ZIP epoch *)
  put16 0x21;
  (* mod date: 1980-01-01 *)
  put32 crc;
  put32 compressed_size;
  put32 size;
  put16 (String.length name);
  put16 0;
  Buffer.add_string buf name;
  Buffer.contents buf

let zip_central_header ~name ~crc ~compressed_size ~size ~offset =
  let buf = Buffer.create (46 + String.length name) in
  let put16 value =
    Buffer.add_char buf (Char.chr (value land 0xff));
    Buffer.add_char buf (Char.chr ((value lsr 8) land 0xff))
  in
  let put32 value =
    for i = 0 to 3 do
      Buffer.add_char buf (Char.chr ((value lsr (8 * i)) land 0xff))
    done
  in
  put32 0x02014b50;
  put16 ((3 lsl 8) lor 20);
  (* version made by: Unix, 2.0 *)
  put16 20;
  put16 0x0800;
  put16 8;
  put16 0;
  put16 0x21;
  put32 crc;
  put32 compressed_size;
  put32 size;
  put16 (String.length name);
  put16 0;
  (* extra *)
  put16 0;
  (* comment *)
  put16 0;
  (* disk start *)
  put16 0;
  (* internal attrs *)
  put32 (0o100644 lsl 16);
  put32 offset;
  Buffer.add_string buf name;
  Buffer.contents buf

type zip_entry = {
  zip_name : string;
  zip_crc : int;
  zip_compressed_size : int;
  zip_size : int;
  zip_offset : int;
}

let save_feedback_archive ~path ~report ~attachments ~rollouts ~limits =
  if not (Filename.is_relative path = false) then
    Error "feedback save path must be absolute"
  else if
    (* Path::exists follows symlinks upstream, but publication is
       no-clobber: a dangling symlink at the destination still
       blocks persist_noclobber, so lstat is the honest gate. *)
    (try
       ignore (Unix.lstat path);
       true
     with Unix.Unix_error _ -> false)
  then Error "feedback save path already exists"
  else begin
    let parent = Filename.dirname path in
    (* NamedTempFile::new_in(parent) happens before any attachment
       is read upstream: an unwritable parent fails first and a
       failed export leaves no partial ZIP behind. *)
    let temp =
      try Ok (Filename.temp_file ~temp_dir:parent "feedback-archive-" ".tmp")
      with Sys_error message -> Error message
    in
    match temp with
    | Error message -> Error message
    | Ok temp -> begin
    let remaining = ref limits.archive_max_bytes in
    let budget_write contents =
      if String.length contents > !remaining then
        Error "feedback archive exceeds the uncompressed size limit"
      else begin
        remaining := !remaining - String.length contents;
        Ok ()
      end
    in
    let out = Buffer.create 8192 in
    let entries = ref [] in
    let write_entry name contents =
      match budget_write contents with
      | Error e -> Error e
      | Ok () ->
          let compressed = Codex_compress.deflate contents in
          let crc = Codex_compress.crc32 contents in
          let offset = Buffer.length out in
          Buffer.add_string out
            (zip_local_header ~name ~crc
               ~compressed_size:(String.length compressed)
               ~size:(String.length contents));
          Buffer.add_string out compressed;
          entries :=
            {
              zip_name = name;
              zip_crc = crc;
              zip_compressed_size = String.length compressed;
              zip_size = String.length contents;
              zip_offset = offset;
            }
            :: !entries;
          Ok ()
    in
    let manifest = ref [] in
    let has_omissions = rollouts.rollout_omissions <> None in
    let append input role =
      let optional = role <> `Required in
      let index = List.length !manifest in
      if optional && index = limits.archive_max_attachments then Ok false
      else if index >= limits.archive_max_attachments then
        Error "feedback archive exceeds the attachment count limit"
      else begin
        let attachment_result =
          match input with
          | Archive_owned attachment -> Ok attachment
          | Archive_path path -> (
              match read_attachment_path ~max_bytes:!remaining path with
              | Ok (Some attachment) -> Ok attachment
              | Ok None ->
                  Error
                    (Printf.sprintf
                       "selected attachment %s is missing, nonregular, \
                        or exceeds the remaining decoded size limit"
                       path.attachment_path)
              | Error message ->
                  Error
                    (Printf.sprintf "failed to read selected attachment %s: %s"
                       path.attachment_path message))
        in
        match attachment_result with
        | Error e -> Error e
        | Ok attachment ->
            let basename =
              let name = attachment.filename in
              let cut =
                max
                  (match String.rindex_opt name '/' with
                   | Some i -> i
                   | None -> -1)
                  (match String.rindex_opt name '\\' with
                   | Some i -> i
                   | None -> -1)
              in
              let base =
                String.sub name (cut + 1) (String.length name - cut - 1)
              in
              if base = "" || base = "." || base = ".." then "attachment"
              else base
            in
            let entry =
              Printf.sprintf "attachments/%04d/%s" index basename
            in
            let manifest_entry =
              J.obj
                ([
                   ("entry", J.str entry);
                   ("filename", J.str attachment.filename);
                   ( "contentType",
                     match attachment.content_type with
                     | Some ct -> J.str ct
                     | None -> J.Null );
                 ]
                @
                if role = `Images && has_omissions then
                  [
                    ( "imageOmissions",
                      J.str "Some rollout images were omitted." );
                  ]
                else [])
            in
            let manifest_with =
              J.to_string (J.arr (!manifest @ [ manifest_entry ]))
            in
            if
              optional
              && String.length attachment.buffer
                 + String.length manifest_with
                 > !remaining
            then Ok false
            else begin
              manifest := !manifest @ [ manifest_entry ];
              match write_entry entry attachment.buffer with
              | Ok () -> Ok true
              | Error e -> Error e
            end
      end
    in
    let rec append_all inputs role =
      match inputs with
      | [] -> Ok ()
      | input :: rest -> (
          match append input role with
          | Ok _ -> append_all rest role
          | Error e -> Error e)
    in
    let result =
      match write_entry "report.json" report with
      | Error e -> Error e
      | Ok () -> (
          let required =
            attachments
            @ List.map
                (fun a -> Archive_owned a)
                rollouts.selected_rollouts
          in
          match append_all required `Required with
          | Error e -> Error e
          | Ok () -> (
              let omissions = ref rollouts.rollout_omissions in
              let images_result =
                match rollouts.rollout_images with
                | None -> Ok ()
                | Some images -> (
                    match append (Archive_owned images) `Images with
                    | Ok true -> Ok ()
                    | Ok false ->
                        omissions :=
                          Some
                            {
                              filename = rollout_image_omissions_filename;
                              content_type = Some "text/plain";
                              buffer =
                                "All images omitted: feedback archive \
                                 limit reached.";
                            };
                        Ok ()
                    | Error e -> Error e)
              in
              match images_result with
              | Error e -> Error e
              | Ok () -> (
                  let omissions_result =
                    match !omissions with
                    | None -> Ok ()
                    | Some omissions -> (
                        match append (Archive_owned omissions) `Omissions with
                        | Ok _ -> Ok ()
                        | Error e -> Error e)
                  in
                  match omissions_result with
                  | Error e -> Error e
                  | Ok () ->
                      write_entry "manifest.json"
                        (J.to_string (J.arr !manifest)))))
    in
    match result with
    | Error e ->
        (try Unix.unlink temp with _ -> ());
        Error e
    | Ok () ->
        let central_offset = Buffer.length out in
        let entries = List.rev !entries in
        List.iter
          (fun entry ->
            Buffer.add_string out
              (zip_central_header ~name:entry.zip_name ~crc:entry.zip_crc
                 ~compressed_size:entry.zip_compressed_size
                 ~size:entry.zip_size ~offset:entry.zip_offset))
          entries;
        let central_size = Buffer.length out - central_offset in
        let put16 value =
          Buffer.add_char out (Char.chr (value land 0xff));
          Buffer.add_char out (Char.chr ((value lsr 8) land 0xff))
        in
        let put32 value =
          for i = 0 to 3 do
            Buffer.add_char out (Char.chr ((value lsr (8 * i)) land 0xff))
          done
        in
        put32 0x06054b50;
        put16 0;
        put16 0;
        put16 (List.length entries);
        put16 (List.length entries);
        put32 central_size;
        put32 central_offset;
        put16 0;
        (* Same-directory temp (created up front) + no-clobber
           publication. *)
        let publish () =
          let channel = open_out_bin temp in
          output_string channel (Buffer.contents out);
          close_out channel;
          let fd = Unix.openfile temp [ Unix.O_RDONLY ] 0 in
          Unix.fsync fd;
          Unix.close fd;
          Unix.link temp path;
          Unix.unlink temp
        in
        (match publish () with
         | () -> Ok ()
         | exception Unix.Unix_error (error, _, _) ->
             (try Unix.unlink temp with _ -> ());
             Error (Unix.error_message error))
      end
  end
