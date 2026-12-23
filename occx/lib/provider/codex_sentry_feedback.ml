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
   so the semantics are transcribed new. gzip uses stored
   DEFLATE blocks (valid frame, no ratio -- same caveat as the
   zstd encoder in Codex_http_engine), so encode_envelope's
   raw-fallback branch is the one normally taken; the wire
   envelope is identical either way. *)

module J = Codex_json
module U = Codex_util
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
        | Ok (J.Obj pairs) ->
            let expanded =
              List.filter_map
                (fun (k, v) ->
                  match v with J.Str s -> Some (k, s) | _ -> None)
                pairs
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

(* gzip with stored DEFLATE blocks (see header note). *)
let gzip_stored data =
  let crc_table =
    Array.init 256 (fun n ->
        let c = ref n in
        for _ = 1 to 8 do
          c :=
            if !c land 1 <> 0 then 0xedb88320 lxor (!c lsr 1)
            else !c lsr 1
        done;
        !c)
  in
  let crc = ref 0xffffffff in
  String.iter
    (fun ch ->
      crc :=
        crc_table.((!crc lxor Char.code ch) land 0xff) lxor (!crc lsr 8))
    data;
  let crc = !crc lxor 0xffffffff in
  let buf = Buffer.create (String.length data + 64) in
  Buffer.add_string buf "\x1f\x8b\x08\x00\x00\x00\x00\x00\x00\xff";
  let len = String.length data in
  let rec blocks off =
    let chunk = min 65535 (len - off) in
    let last = off + chunk >= len in
    Buffer.add_char buf (if last then '\x01' else '\x00');
    Buffer.add_char buf (Char.chr (chunk land 0xff));
    Buffer.add_char buf (Char.chr ((chunk lsr 8) land 0xff));
    let nlen = chunk lxor 0xffff in
    Buffer.add_char buf (Char.chr (nlen land 0xff));
    Buffer.add_char buf (Char.chr ((nlen lsr 8) land 0xff));
    Buffer.add_substring buf data off chunk;
    if not last then blocks (off + chunk)
  in
  blocks 0;
  let put32 v =
    for i = 0 to 3 do
      Buffer.add_char buf (Char.chr ((v lsr (8 * i)) land 0xff))
    done
  in
  put32 crc;
  put32 (len land 0xffffffff);
  Buffer.contents buf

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
  let digits =
    value <> ""
    && (let rec go i =
          i >= String.length value
          || (value.[i] >= '0' && value.[i] <= '9' && go (i + 1))
        in
        go 0)
  in
  if digits then
    match float_of_string_opt value with
    | Some secs -> Some secs
    | None -> None
  else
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
              | Some secs when secs = secs && secs >= 0.0 ->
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

(* prepare_report_event: stable caller UUID as event id; auth
   tags retained only when this report's caller supplied them. *)
let prepare_report_event snap ~cli_version ~report_id ~classification ~reason
    ~client_tags ~session_source ~timestamp =
  if U.uuid_parse_bytes report_id = None then
    Error "invalid feedback report ID"
  else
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
  if U.uuid_parse_bytes report_id = None then
    Error "invalid feedback report ID"
  else
    match encode_attachment_envelope ~timestamp ~event_id:report_id att with
    | Ok body -> Ok body
    | Error _ -> Error "feedback envelope exceeds the size limit"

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
   rollout archive, then remaining diagnostic paths (the caller
   supplies already-read attachments in those buckets; rollout
   archive packing itself is rollout_archive.rs, outside the
   provider transport). *)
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
                 "Sentry rejected feedback upload with HTTP status %d" status)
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
