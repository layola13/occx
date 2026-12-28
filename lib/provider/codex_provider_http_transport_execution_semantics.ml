(* Completeness deepening round 32 (2026-12-25): http-client
   request/transport execution本体, semantic 1:1 at 52baeae.
   Transcribes the executing layer earlier rounds left as shaping
   helpers over supplied state: request.rs whole (EncodedJsonBody
   encode/as_bytes/shared_bytes/with_private_json/omit_from_logs/
   trace_bytes and its redacted Debug, RequestCompression,
   RequestBody::json, PreparedRequestBody::body_bytes, Request
   new/with_json/with_compression/into_prepared incl. private and
   trace byte retention, prepare_body_for_send private gate,
   has_private_body, prepare_wire_body raw-compression gate,
   prepare_encoded_json prepared short-circuit, zstd level-3
   content-encoding conflict gate and content-type default),
   request_draft.rs surface via the round-32 pool module
   (RequestDraft, HeaderUpdate, prevent_body_redirects, build),
   request_builder.rs whole (direct/routed construction, Debug
   URL redaction, map error latching, protects_sensitive_headers,
   same_origin_redirects_only gate, headers/header/bearer_auth
   sensitive marking/timeout/version/json content-type detection
   across queued updates/query empty-query cleanup/body/
   body_stream/send direct vs routed),
   transport.rs whole (HttpTransport without_request_logging
   default, stream_with_deadline default, before_deadline,
   ReqwestTransport new/from_http_client/from_route_aware_client_
   pool/send private-body and method fallback, map_error,
   map_route_aware_error, trace_request/request_body_for_trace,
   execute success and error-body ladders incl. bounded-body
   failure hiding rules, stream/stream_with_deadline error-body
   charset/BOM path, bounded_response_stream content-length and
   per-chunk limits, bounded_response_bytes),
   response.rs whole (HttpResponse codex_headers, into_http_
   response policy body poll_frame/is_end_stream/size_hint,
   bytes/text/json/chunk permit runs, error_for_status{,_ref},
   bytes_stream, From reqwest/http responses),
   route_aware_redirect.rs whole (MAX_REDIRECTS, is_redirect,
   redirect_url, redirect_request method/body matrix,
   remove_sensitive_headers, insert_referer, same_origin with
   port_or_known_default), retry_after.rs whole (from_delay,
   from_headers, from_header delay-seconds and HTTP-date arms,
   deadline, remaining_delay), error.rs whole (TransportError
   variants and wording, retry_after accessor, StreamError),
   header_map.rs whole (CodexHeaderMap from/into, request-id
   accessors, authorization_error/encoded_error_json/
   active_limit/imagegen_request_id/preferred_request_id,
   request_id_summary entries/record_on/Display/Debug with
   sensitive filtering, copy_request_id_headers), and
   chatgpt_cloudflare_cookies.rs whole (shared store, ChatGpt
   CookieStore configured cookies, both CookieStore impls with
   jar domain/path/secure/max-age scoping, factory
   chatgpt_cookie_header/store_chatgpt_response_cookies,
   chatgpt_cookie_url wss rewrite, with_chatgpt_cloudflare_
   cookie_store, is_chatgpt_cookie_url, set-cookie allowlist
   filter, only_cloudflare_cookies, cookie name allowlist).
   Sends ride the round-32 pool/direct transport clients with the
   send injectable.  Overlap registered only: zstd encoder from
   Codex_http_engine/Codex_zstd_fse, URL/host policy from
   Codex_http_client, JSON from Codex_json; nothing replaced.
   ococ overlap unchanged. *)

module H = Codex_http_client
module E = Codex_http_engine
module U = Codex_encoding_utilities
module P = Codex_provider_http_pool_execution_semantics
module J = Codex_json

let registry_count = 52
let codex_provider_http_transport_execution_registry_count = registry_count

(* ---------- request.rs ---------- *)

type encoded_json_body = {
  bytes : string;
  trace_bytes : string option;
  prepared : bool;
  private_body : bool;
  omit_from_logs : bool;
}

let encoded_json_encode value =
  {
    bytes = J.to_string value;
    trace_bytes = None;
    prepared = false;
    private_body = false;
    omit_from_logs = false;
  }

let encoded_json_of_string bytes =
  {
    bytes;
    trace_bytes = None;
    prepared = false;
    private_body = false;
    omit_from_logs = false;
  }

let encoded_json_as_bytes body = body.bytes
let encoded_json_shared_bytes body = body.bytes

let encoded_json_with_private_json body json =
  {
    bytes = json;
    trace_bytes = Some body.bytes;
    prepared = false;
    private_body = true;
    omit_from_logs = body.omit_from_logs;
  }

let encoded_json_omit_from_logs body = { body with omit_from_logs = true }

let encoded_json_trace_bytes body =
  if body.omit_from_logs then "<redacted>"
  else Option.value body.trace_bytes ~default:body.bytes

let encoded_json_debug body =
  if body.private_body || body.omit_from_logs then
    Printf.sprintf "EncodedJsonBody { byte_len: %d, .. }"
      (String.length body.bytes)
  else
    Printf.sprintf
      "EncodedJsonBody { bytes: %S, trace_bytes: %s, prepared: %b }"
      body.bytes
      (match body.trace_bytes with
      | Some trace -> Printf.sprintf "Some(%S)" trace
      | None -> "None")
      body.prepared

type request_compression = Compression_none | Compression_zstd

type request_body =
  | Body_json of J.t
  | Body_encoded_json of encoded_json_body
  | Body_raw of string

let request_body_json = function Body_json value -> Some value | _ -> None

type prepared_request_body = {
  prepared_headers : P.header list;
  prepared_body : string option;
}

let prepared_body_bytes prepared = Option.value prepared.prepared_body ~default:""

type transport_request = {
  req_method : string;
  req_url : string;
  req_headers : P.header list;
  req_body : request_body option;
  req_compression : request_compression;
  req_timeout_ms : float option;
  response_body_limit_bytes : int option;
}

let transport_request_new meth url =
  {
    req_method = meth;
    req_url = url;
    req_headers = [];
    req_body = None;
    req_compression = Compression_none;
    req_timeout_ms = None;
    response_body_limit_bytes = None;
  }

let transport_request_with_json request value =
  { request with req_body = Some (Body_json value) }

let transport_request_with_compression request compression =
  { request with req_compression = compression }

let request_has_private_body request =
  match request.req_body with
  | Some (Body_encoded_json body) -> body.private_body
  | _ -> false

let prepare_encoded_json request headers body =
  if body.prepared then Ok { prepared_headers = headers; prepared_body = Some body.bytes }
  else
    let bytes_result =
      match request.req_compression with
      | Compression_none -> Ok (headers, body.bytes)
      | Compression_zstd ->
          if P.headers_contain headers "content-encoding" then
            Error
              "request compression was requested but content-encoding is \
               already set"
          else
            Ok
              ( P.headers_insert headers
                  (P.header "content-encoding" "zstd"),
                E.zstd_compress body.bytes )
    in
    match bytes_result with
    | Error error -> Error error
    | Ok (headers, bytes) ->
        let headers =
          if P.headers_contain headers "content-type" then headers
          else
            P.headers_insert headers
              (P.header "content-type" "application/json")
        in
        Ok { prepared_headers = headers; prepared_body = Some bytes }

let request_prepare_wire_body request =
  match request.req_body with
  | Some (Body_raw raw) ->
      if request.req_compression <> Compression_none then
        Error "request compression cannot be used with raw bodies"
      else Ok { prepared_headers = request.req_headers; prepared_body = Some raw }
  | Some (Body_json value) ->
      prepare_encoded_json request request.req_headers
        (encoded_json_encode value)
  | Some (Body_encoded_json body) ->
      prepare_encoded_json request request.req_headers body
  | None -> Ok { prepared_headers = request.req_headers; prepared_body = None }

let request_prepare_body_for_send request =
  if request_has_private_body request then
    Error "private JSON requires Request::into_prepared"
  else request_prepare_wire_body request

let request_into_prepared ?(trace_enabled = false) request =
  let is_json =
    match request.req_body with
    | Some (Body_json _ | Body_encoded_json _) -> true
    | _ -> false
  in
  let omit_from_logs =
    match request.req_body with
    | Some (Body_encoded_json body) -> body.omit_from_logs
    | _ -> false
  in
  let private_trace =
    match request.req_body with
    | Some (Body_encoded_json body) when body.private_body -> body.trace_bytes
    | _ -> None
  in
  let private_body = private_trace <> None in
  let trace_bytes =
    if private_body then private_trace
    else if
      (not omit_from_logs)
      && request.req_compression <> Compression_none && trace_enabled
    then
      match request.req_body with
      | Some (Body_json value) -> Some (J.to_string value)
      | Some (Body_encoded_json body) -> Some body.bytes
      | Some (Body_raw _) | None -> None
    else None
  in
  match request_prepare_wire_body request with
  | Error error -> Error error
  | Ok prepared ->
      let body =
        match (is_json, prepared.prepared_body) with
        | true, Some bytes ->
            Some
              (Body_encoded_json
                 {
                   bytes;
                   trace_bytes;
                   prepared = true;
                   private_body;
                   omit_from_logs;
                 })
        | false, Some raw -> Some (Body_raw raw)
        | _, None -> None
      in
      Ok
        {
          request with
          req_headers = prepared.prepared_headers;
          req_body = body;
          req_compression = Compression_none;
        }

(* ---------- retry_after.rs ---------- *)

type retry_after = { deadline_ms : float }

let retry_after_from_delay ~now_ms delay_ms =
  if delay_ms < 0.0 then None else Some { deadline_ms = now_ms +. delay_ms }

let month_of_name = function
  | "Jan" -> Some 1
  | "Feb" -> Some 2
  | "Mar" -> Some 3
  | "Apr" -> Some 4
  | "May" -> Some 5
  | "Jun" -> Some 6
  | "Jul" -> Some 7
  | "Aug" -> Some 8
  | "Sep" -> Some 9
  | "Oct" -> Some 10
  | "Nov" -> Some 11
  | "Dec" -> Some 12
  | _ -> None

(* httpdate: IMF-fixdate, RFC 850 and asctime forms. *)
let parse_http_date_ms value =
  let fields =
    String.split_on_char ' ' value |> List.filter (fun f -> f <> "")
  in
  let epoch_ms year month day h m s =
    let days = U.days_from_civil year month day in
    ((float_of_int days *. 86400.0)
     +. float_of_int ((h * 3600) + (m * 60) + s))
    *. 1000.0
  in
  let time_parts text =
    match String.split_on_char ':' text with
    | [ h; m; s ] -> (
        match (int_of_string_opt h, int_of_string_opt m, int_of_string_opt s) with
        | Some h, Some m, Some s -> Some (h, m, s)
        | _ -> None)
    | _ -> None
  in
  match fields with
  | [ _weekday; day; month; year; time; "GMT" ] -> (
      (* IMF-fixdate: Sun, 06 Nov 1994 08:49:37 GMT *)
      match
        ( int_of_string_opt day,
          month_of_name month,
          int_of_string_opt year,
          time_parts time )
      with
      | Some day, Some month, Some year, Some (h, m, s) ->
          Some (epoch_ms year month day h m s)
      | _ -> None)
  | [ _weekday; date; time; "GMT" ] -> (
      (* RFC 850: Sunday, 06-Nov-94 08:49:37 GMT *)
      match String.split_on_char '-' date with
      | [ day; month; year ] -> (
          match
            ( int_of_string_opt day,
              month_of_name month,
              int_of_string_opt year,
              time_parts time )
          with
          | Some day, Some month, Some year, Some (h, m, s) ->
              let year = if year >= 70 then 1900 + year else 2000 + year in
              Some (epoch_ms year month day h m s)
          | _ -> None)
      | _ -> None)
  | [ _weekday; month; day; time; year ] -> (
      (* asctime: Sun Nov  6 08:49:37 1994 *)
      match
        ( month_of_name month,
          int_of_string_opt day,
          time_parts time,
          int_of_string_opt year )
      with
      | Some month, Some day, Some (h, m, s), Some year ->
          Some (epoch_ms year month day h m s)
      | _ -> None)
  | _ -> None

let retry_after_from_header ~wall_now_ms ~now_ms value =
  let value = String.trim value in
  let delay_ms =
    if
      value <> ""
      && String.for_all (fun c -> c >= '0' && c <= '9') value
    then
      match float_of_string_opt value with
      | Some seconds -> Some (seconds *. 1000.0)
      | None -> None
    else
      match parse_http_date_ms value with
      | Some date_ms -> Some (max 0.0 (date_ms -. wall_now_ms))
      | None -> None
  in
  match delay_ms with
  | Some delay -> retry_after_from_delay ~now_ms delay
  | None -> None

let retry_after_from_headers ~wall_now_ms ~now_ms headers =
  match P.headers_get headers "retry-after" with
  | None -> None
  | Some value -> retry_after_from_header ~wall_now_ms ~now_ms value

let retry_after_deadline retry = retry.deadline_ms

let retry_after_remaining_delay_ms ~now_ms retry =
  max 0.0 (retry.deadline_ms -. now_ms)

(* ---------- error.rs ---------- *)

type transport_error =
  | Transport_policy of P.network_policy_denied
  | Transport_http of {
      status : int;
      url : string option;
      headers : P.header list option;
      body : string option;
      retry_after : retry_after option;
    }
  | Transport_retry_limit
  | Transport_timeout
  | Transport_connection of P.route_aware_request_error
  | Transport_network of string
  | Transport_build of string
  | Transport_response_too_large of { max_bytes : int }

let transport_error_to_string = function
  | Transport_policy denied -> P.network_policy_denied_to_string denied
  | Transport_http { status; body; _ } ->
      Printf.sprintf "http %d: %s" status
        (match body with
        | Some body -> Printf.sprintf "Some(%S)" body
        | None -> "None")
  | Transport_retry_limit -> "retry limit reached"
  | Transport_timeout -> "timeout"
  | Transport_connection error ->
      "connection failed: " ^ P.route_aware_request_error_to_string error
  | Transport_network message -> "network error: " ^ message
  | Transport_build message -> "request build error: " ^ message
  | Transport_response_too_large { max_bytes } ->
      Printf.sprintf "response body exceeds the %d byte limit" max_bytes

let transport_error_retry_after = function
  | Transport_http { retry_after; _ } -> retry_after
  | _ -> None

type stream_error = Stream_failed of string | Stream_timeout

let stream_error_to_string = function
  | Stream_failed message -> "stream failed: " ^ message
  | Stream_timeout -> "timeout"

(* ---------- header_map.rs ---------- *)

type codex_header_map = P.header list

let codex_header_map_from_http headers = headers
let codex_header_map_into_http headers = headers

let request_id_value headers name =
  match P.headers_get headers name with
  | Some value when value <> "" -> Some value
  | _ -> None

let header_request_id headers = request_id_value headers "x-request-id"
let header_oai_request_id headers = request_id_value headers "x-oai-request-id"

let header_openai_request_id headers =
  request_id_value headers "x-openai-request-id"

let header_ms_request_id headers = request_id_value headers "x-ms-request-id"
let header_cf_ray headers = request_id_value headers "cf-ray"
let header_authorization_error headers =
  P.headers_get headers "x-openai-authorization-error"

let header_encoded_error_json headers = P.headers_get headers "x-error-json"
let header_active_limit headers = P.headers_get headers "x-codex-active-limit"

let header_imagegen_request_id headers =
  request_id_value headers "x-codex-imagegen-request-id"

let header_preferred_request_id headers =
  match header_request_id headers with
  | Some _ as found -> found
  | None -> (
      match header_oai_request_id headers with
      | Some _ as found -> found
      | None -> (
          match header_openai_request_id headers with
          | Some _ as found -> found
          | None -> header_ms_request_id headers))

let request_id_summary_entries headers =
  List.filter_map
    (fun (field, name) ->
      match
        List.find_opt (P.header_name_is name) headers
      with
      | Some h when not h.P.sensitive -> (
          match request_id_value headers name with
          | Some value -> Some (field, name, value)
          | None -> None)
      | _ -> None)
    H.request_id_headers

let request_id_summary_display headers =
  match request_id_summary_entries headers with
  | [] -> "none"
  | entries ->
      String.concat ", "
        (List.map (fun (_, name, value) -> name ^ ": " ^ value) entries)

let request_id_summary_debug headers =
  "{"
  ^ String.concat ", "
      (List.map
         (fun (_, name, value) -> Printf.sprintf "%S: %S" name value)
         (request_id_summary_entries headers))
  ^ "}"

let request_id_summary_record_on headers record =
  List.iter (fun (field, _, value) -> record field value)
    (request_id_summary_entries headers)

let copy_request_id_headers headers =
  List.concat_map
    (fun (_, name) ->
      List.filter (P.header_name_is name) headers)
    H.request_id_headers

(* ---------- route_aware_redirect.rs ---------- *)

let max_redirects = E.max_redirects
let is_redirect = E.is_redirect
let same_origin = E.same_origin

let redirect_url (response : P.http_response) =
  match P.headers_get response.P.headers "location" with
  | None -> None
  | Some location ->
      E.resolve_redirect_url ~current:response.P.url ~location

let redirect_request = P.redirect_next_request
let remove_sensitive_headers = P.remove_sensitive_typed_headers
let insert_referer = P.insert_typed_referer

(* ---------- response.rs ---------- *)

type http_response_with_permit = {
  response : P.http_response;
  permit : P.network_permit;
  chunks : string list ref;
}

let http_response_new response permit =
  { response; permit; chunks = ref [ response.P.body ] }

let http_response_codex_headers wrapped = wrapped.response.P.headers

let http_response_from_inner (response : P.http_response) =
  let permit =
    match
      P.network_policy_acquire P.network_policy_unmanaged response.P.url
    with
    | Ok permit -> permit
    | Error _ -> { P.inner = None }
  in
  http_response_new response permit

let http_response_bytes wrapped =
  match
    P.network_permit_run wrapped.permit (fun () -> Ok wrapped.response.P.body)
  with
  | Error denied -> Error (P.Request_policy denied)
  | Ok result -> result

let decode_response_text headers body =
  (* reqwest text(): charset from content-type, BOM stripping and
     lossy replacement; utf-8 is the fallback here. *)
  let _ = headers in
  let body =
    if
      String.length body >= 3
      && body.[0] = '\239' && body.[1] = '\187' && body.[2] = '\191'
    then String.sub body 3 (String.length body - 3)
    else body
  in
  U.utf8_lossy body

let http_response_text wrapped =
  match http_response_bytes wrapped with
  | Error error -> Error error
  | Ok body -> Ok (decode_response_text wrapped.response.P.headers body)

let http_response_json wrapped =
  match http_response_bytes wrapped with
  | Error error -> Error error
  | Ok body -> (
      match J.of_string body with
      | Ok value -> Ok value
      | Error message ->
          Error
            (P.Request_reqwest
               (P.reqwest_error ~is_body:true message)))

let http_response_chunk wrapped =
  match P.network_permit_check wrapped.permit with
  | Error denied -> Error (P.Request_policy denied)
  | Ok () -> (
      match !(wrapped.chunks) with
      | [] -> Ok None
      | chunk :: rest ->
          wrapped.chunks := rest;
          Ok (Some chunk))

let http_response_error_for_status wrapped =
  match P.network_permit_check wrapped.permit with
  | Error denied -> Error (P.Request_policy denied)
  | Ok () ->
      if wrapped.response.P.status >= 400 then
        Error
          (P.Request_reqwest
             (P.reqwest_error ~status:(Some wrapped.response.P.status)
                ~url:(Some wrapped.response.P.url)
                (Printf.sprintf "HTTP status client error (%d)"
                   wrapped.response.P.status)))
      else Ok wrapped

let http_response_error_for_status_ref wrapped =
  match http_response_error_for_status wrapped with
  | Ok _ -> Ok wrapped
  | Error error -> Error error

type chunk_stream = {
  next_chunk :
    unit -> ((string, P.route_aware_request_error) result * chunk_stream) option;
}

let http_response_bytes_stream wrapped =
  let rec stream =
    {
      next_chunk =
        (fun () ->
          match http_response_chunk wrapped with
          | Ok (Some chunk) -> Some (Ok chunk, stream)
          | Ok None -> None
          | Error error ->
              Some (Error error, { next_chunk = (fun () -> None) }));
    }
  in
  stream

(* PolicyBody: poll_frame revocation, is_end_stream, size_hint. *)
type policy_body = {
  mutable body_frames : string list;
  body_permit : P.network_permit;
}

let http_response_into_policy_body wrapped =
  {
    body_frames =
      (if wrapped.response.P.body = "" then [] else [ wrapped.response.P.body ]);
    body_permit = wrapped.permit;
  }

let policy_body_poll_frame body =
  match body.body_frames with
  | [] -> None
  | frame :: rest ->
      if P.network_permit_revoked body.body_permit then begin
        body.body_frames <- [];
        Some (Error (P.Request_policy P.Revoked))
      end
      else begin
        body.body_frames <- rest;
        Some (Ok frame)
      end

let policy_body_is_end_stream body = body.body_frames = []

let policy_body_size_hint body =
  List.fold_left (fun acc frame -> acc + String.length frame) 0 body.body_frames

(* ---------- chatgpt_cloudflare_cookies.rs ---------- *)

type cookie_entry = {
  cookie_name : string;
  cookie_value : string;
  cookie_domain : string;
  cookie_host_only : bool;
  cookie_path : string;
  cookie_secure : bool;
  cookie_expires_ms : float option;
}

type cookie_jar = { mutable jar_entries : cookie_entry list }

let cookie_jar_create () = { jar_entries = [] }

let shared_chatgpt_cloudflare_cookie_store = cookie_jar_create ()

let is_allowed_cloudflare_cookie_name name =
  List.mem name
    [
      "__cf_bm";
      "__cflb";
      "__cfruid";
      "__cfseq";
      "__cfwaitingroom";
      "__oailb";
      "_cfuvid";
      "cf_clearance";
      "cf_ob_info";
      "cf_use_ob";
    ]
  || U.starts_with ~prefix:"cf_chl_" name

let set_cookie_name header =
  match String.index_opt header '=' with
  | None -> None
  | Some i ->
      let name = String.trim (String.sub header 0 i) in
      if name = "" then None else Some name

let is_allowed_cloudflare_set_cookie_header header =
  match set_cookie_name header with
  | Some name -> is_allowed_cloudflare_cookie_name name
  | None -> false

let is_chatgpt_cookie_url url =
  match H.parse_url url with
  | Some parsed when parsed.H.scheme = "https" -> (
      match parsed.H.host with
      | Some host -> H.is_allowed_chatgpt_host host
      | None -> false)
  | _ -> false

let chatgpt_cookie_url uri =
  let url =
    if U.starts_with ~prefix:"wss://" uri then
      "https://" ^ String.sub uri 6 (String.length uri - 6)
    else uri
  in
  if is_chatgpt_cookie_url url then Some url else None

let default_cookie_path request_path =
  if request_path = "" || request_path.[0] <> '/' then "/"
  else
    match String.rindex_opt request_path '/' with
    | Some 0 -> "/"
    | Some i -> String.sub request_path 0 i
    | None -> "/"

let parse_set_cookie ~now_ms url header =
  match H.parse_url url with
  | None -> None
  | Some parsed -> (
      match parsed.H.host with
      | None -> None
      | Some host ->
          let parts = String.split_on_char ';' header in
          (match parts with
          | [] -> None
          | first :: attributes -> (
              match String.index_opt first '=' with
              | None -> None
              | Some i ->
                  let name = String.trim (String.sub first 0 i) in
                  let value =
                    String.sub first (i + 1) (String.length first - i - 1)
                  in
                  if name = "" then None
                  else
                    let domain = ref host in
                    let host_only = ref true in
                    let path =
                      ref (default_cookie_path parsed.H.path)
                    in
                    let secure = ref false in
                    let expires = ref None in
                    List.iter
                      (fun attribute ->
                        let attribute = String.trim attribute in
                        let key, attr_value =
                          match String.index_opt attribute '=' with
                          | Some j ->
                              ( String.lowercase_ascii
                                  (String.trim
                                     (String.sub attribute 0 j)),
                                String.trim
                                  (String.sub attribute (j + 1)
                                     (String.length attribute - j - 1)) )
                          | None ->
                              (String.lowercase_ascii attribute, "")
                        in
                        match key with
                        | "domain" when attr_value <> "" ->
                            let value =
                              if attr_value.[0] = '.' then
                                String.sub attr_value 1
                                  (String.length attr_value - 1)
                              else attr_value
                            in
                            domain := String.lowercase_ascii value;
                            host_only := false
                        | "path"
                          when attr_value <> "" && attr_value.[0] = '/' ->
                            path := attr_value
                        | "secure" -> secure := true
                        | "max-age" -> (
                            match float_of_string_opt attr_value with
                            | Some seconds ->
                                expires := Some (now_ms +. (seconds *. 1000.0))
                            | None -> ())
                        | "expires" -> (
                            match parse_http_date_ms attr_value with
                            | Some date -> expires := Some date
                            | None -> ())
                        | _ -> ())
                      attributes;
                    Some
                      {
                        cookie_name = name;
                        cookie_value = value;
                        cookie_domain = !domain;
                        cookie_host_only = !host_only;
                        cookie_path = !path;
                        cookie_secure = !secure;
                        cookie_expires_ms = !expires;
                      })))

let jar_set_cookies ~now_ms jar headers url =
  if not (is_chatgpt_cookie_url url) then ()
  else
    List.iter
      (fun header ->
        if is_allowed_cloudflare_set_cookie_header header then
          match parse_set_cookie ~now_ms url header with
          | None -> ()
          | Some entry ->
              jar.jar_entries <-
                List.filter
                  (fun existing ->
                    not
                      (existing.cookie_name = entry.cookie_name
                      && existing.cookie_domain = entry.cookie_domain
                      && existing.cookie_path = entry.cookie_path))
                  jar.jar_entries;
              let expired =
                match entry.cookie_expires_ms with
                | Some expires -> expires <= now_ms
                | None -> false
              in
              if not expired then
                jar.jar_entries <- jar.jar_entries @ [ entry ])
      headers

let cookie_path_matches cookie_path request_path =
  let request_path = if request_path = "" then "/" else request_path in
  request_path = cookie_path
  || (U.starts_with ~prefix:cookie_path request_path
     && (cookie_path.[String.length cookie_path - 1] = '/'
        || request_path.[String.length cookie_path] = '/'))

let only_cloudflare_cookies header_value =
  let cookies =
    String.split_on_char ';' header_value
    |> List.filter_map (fun cookie ->
           let cookie = String.trim cookie in
           match String.index_opt cookie '=' with
           | None -> None
           | Some i ->
               let name = String.trim (String.sub cookie 0 i) in
               if is_allowed_cloudflare_cookie_name name then Some cookie
               else None)
  in
  match cookies with [] -> None | _ -> Some (String.concat "; " cookies)

let jar_cookies ~now_ms jar url =
  if not (is_chatgpt_cookie_url url) then None
  else
    match H.parse_url url with
    | None -> None
    | Some parsed -> (
        match parsed.H.host with
        | None -> None
        | Some host ->
            jar.jar_entries <-
              List.filter
                (fun entry ->
                  match entry.cookie_expires_ms with
                  | Some expires -> expires > now_ms
                  | None -> true)
                jar.jar_entries;
            let matching =
              List.filter
                (fun entry ->
                  (if entry.cookie_host_only then host = entry.cookie_domain
                   else
                     host = entry.cookie_domain
                     || U.ends_with
                          ~suffix:("." ^ entry.cookie_domain)
                          host)
                  && cookie_path_matches entry.cookie_path parsed.H.path
                  && ((not entry.cookie_secure) || parsed.H.scheme = "https"))
                jar.jar_entries
            in
            (match matching with
            | [] -> None
            | _ ->
                only_cloudflare_cookies
                  (String.concat "; "
                     (List.map
                        (fun entry ->
                          entry.cookie_name ^ "=" ^ entry.cookie_value)
                        matching))))

type chatgpt_cookie_store = {
  store_jar : cookie_jar;
  configured_cookies : (string * bool) list;
}

let chatgpt_cookie_store_new cookies =
  {
    store_jar = shared_chatgpt_cloudflare_cookie_store;
    configured_cookies = cookies;
  }

let chatgpt_cookie_store_configured store = store.configured_cookies

let store_set_cookies ~now_ms store headers url =
  jar_set_cookies ~now_ms store.store_jar headers url

let store_cookies ~now_ms store url =
  if not (is_chatgpt_cookie_url url) then jar_cookies ~now_ms store.store_jar url
    |> Option.map (fun value -> (value, false))
  else
    let cloudflare = jar_cookies ~now_ms store.store_jar url in
    let sensitive = ref false in
    let cookies = ref (Option.value cloudflare ~default:"") in
    List.iter
      (fun (cookie, cookie_sensitive) ->
        if cookie_sensitive then sensitive := true;
        if !cookies <> "" then cookies := !cookies ^ "; ";
        cookies := !cookies ^ cookie)
      store.configured_cookies;
    if !cookies = "" then None else Some (!cookies, !sensitive)

let factory_chatgpt_cookie_header ~now_ms factory uri =
  match chatgpt_cookie_url uri with
  | None -> None
  | Some url -> (
      let cookies =
        match P.factory_chatgpt_cookie_store factory with
        | Some configured ->
            store_cookies ~now_ms
              (chatgpt_cookie_store_new configured)
              url
        | None ->
            jar_cookies ~now_ms shared_chatgpt_cloudflare_cookie_store url
            |> Option.map (fun value -> (value, false))
      in
      match cookies with
      | None -> None
      | Some (value, _) -> Some (value, true))

let factory_store_chatgpt_response_cookies ~now_ms _factory uri headers =
  match chatgpt_cookie_url uri with
  | None -> ()
  | Some url ->
      jar_set_cookies ~now_ms shared_chatgpt_cloudflare_cookie_store
        (P.headers_get_all headers "set-cookie")
        url

let with_chatgpt_cloudflare_cookie_store plan =
  { plan with P.plan_cookie_store = `Shared }

(* ---------- request_builder.rs ---------- *)

type request_builder_backend =
  | Builder_direct of P.transport_client
  | Builder_routed of P.route_aware_client_pool

type request_builder = {
  builder_backend : request_builder_backend;
  builder_request :
    (P.request_draft, P.route_aware_request_error) result;
}

let request_builder_direct client meth url =
  {
    builder_backend = Builder_direct client;
    builder_request =
      P.request_draft_new meth url
      |> Result.map_error (fun error -> P.Request_reqwest error);
  }

let request_builder_routed pool meth url =
  {
    builder_backend = Builder_routed pool;
    builder_request =
      P.request_draft_new meth url
      |> Result.map_error (fun error -> P.Request_reqwest error);
  }

let request_builder_debug builder =
  let meth =
    match builder.builder_request with
    | Ok draft -> Printf.sprintf "Some(%s)" draft.P.draft_request.P.meth
    | Error _ -> "None"
  in
  Printf.sprintf "RequestBuilder { method: %s, url: \"<redacted>\", .. }" meth

let request_builder_map builder update =
  {
    builder with
    builder_request =
      (match builder.builder_request with
      | Error error -> Error error
      | Ok draft -> update draft);
  }

let request_builder_protects_sensitive_headers builder =
  match builder.builder_backend with
  | Builder_routed pool -> P.pool_protects_sensitive_headers pool
  | Builder_direct _ -> false

let request_builder_same_origin_redirects_only builder =
  let protected = request_builder_protects_sensitive_headers builder in
  request_builder_map builder (fun draft ->
      if not protected then
        Error
          (P.Request_build
             "same-origin redirects require sensitive header protection")
      else Ok { draft with P.same_origin_redirects_only = true })

let request_builder_headers builder headers =
  request_builder_map builder (fun draft ->
      Ok (P.request_draft_extend_headers draft headers))

let request_builder_header builder name value =
  request_builder_map builder (fun draft ->
      if not (P.valid_header_name name) then
        Error (P.Request_build "invalid header name")
      else if not (P.valid_header_value value) then
        Error (P.Request_build "invalid header value")
      else
        Ok
          {
            draft with
            P.draft_headers =
              draft.P.draft_headers
              @ [ P.Append_header (P.header name value) ];
          })

let request_builder_bearer_auth builder token =
  request_builder_map builder (fun draft ->
      let value = "Bearer " ^ token in
      if not (P.valid_header_value value) then
        Error (P.Request_build "invalid header value")
      else
        Ok
          {
            draft with
            P.draft_headers =
              draft.P.draft_headers
              @ [
                  P.Append_header
                    (P.header ~sensitive:true "authorization" value);
                ];
          })

let request_builder_timeout builder timeout_ms =
  request_builder_map builder (fun draft ->
      Ok
        {
          draft with
          P.draft_request =
            { draft.P.draft_request with P.timeout_ms = Some timeout_ms };
        })

let request_builder_version builder version =
  request_builder_map builder (fun draft ->
      Ok
        {
          draft with
          P.draft_request = { draft.P.draft_request with P.version };
        })

let request_builder_json builder value =
  request_builder_map builder (fun draft ->
      let body = J.to_string value in
      let has_content_type =
        List.exists
          (function
            | P.Replace_headers headers ->
                P.headers_contain headers "content-type"
            | P.Append_header h -> P.header_name_is "content-type" h)
          draft.P.draft_headers
      in
      let draft =
        if has_content_type then draft
        else
          {
            draft with
            P.draft_headers =
              draft.P.draft_headers
              @ [
                  P.Append_header
                    (P.header "content-type" "application/json");
                ];
          }
      in
      Ok
        {
          draft with
          P.draft_request =
            { draft.P.draft_request with P.body = Some body };
        })

let request_builder_query builder pairs =
  request_builder_map builder (fun draft ->
      let url = draft.P.draft_request.P.url in
      let encoded = U.encode_query pairs in
      let url =
        if encoded = "" then url
        else if String.contains url '?' then url ^ "&" ^ encoded
        else url ^ "?" ^ encoded
      in
      (* An empty serialized query leaves no trailing '?'. *)
      let url =
        if U.ends_with ~suffix:"?" url then
          String.sub url 0 (String.length url - 1)
        else url
      in
      Ok
        {
          draft with
          P.draft_request = { draft.P.draft_request with P.url };
        })

let request_builder_body builder body =
  request_builder_map builder (fun draft ->
      Ok
        {
          draft with
          P.draft_request =
            { draft.P.draft_request with P.body = Some body };
        })

let request_builder_body_stream builder chunks =
  (* Streaming bodies are not replayable on redirects. *)
  request_builder_map builder (fun draft ->
      Ok
        {
          draft with
          P.draft_request =
            {
              draft.P.draft_request with
              P.body = Some (String.concat "" chunks);
              P.replayable = false;
            };
        })

let request_builder_send builder =
  match builder.builder_request with
  | Error error -> Error error
  | Ok draft -> (
      match builder.builder_backend with
      | Builder_routed pool -> (
          match P.pool_send pool draft with
          | Ok (response, permit) -> Ok (http_response_new response permit)
          | Error error -> Error error)
      | Builder_direct client -> (
          match P.request_draft_build draft client with
          | Error reqwest -> Error (P.Request_reqwest reqwest)
          | Ok request -> (
              match P.transport_client_execute client request with
              | Ok response -> Ok (http_response_from_inner response)
              | Error reqwest -> Error (P.Request_reqwest reqwest))))

(* HttpClient get/head/post/delete/request (client.rs). *)
let http_client_request client meth url =
  match client.P.backend with
  | P.Backend_direct transport -> request_builder_direct transport meth url
  | P.Backend_routed pool -> request_builder_routed pool meth url

let http_client_get client url = http_client_request client "GET" url
let http_client_head client url = http_client_request client "HEAD" url
let http_client_post client url = http_client_request client "POST" url
let http_client_delete client url = http_client_request client "DELETE" url

let pool_request pool meth url = request_builder_routed pool meth url
let pool_get pool url = pool_request pool "GET" url
let pool_post pool url = pool_request pool "POST" url
let pool_put pool url = pool_request pool "PUT" url
let pool_delete pool url = pool_request pool "DELETE" url

(* ---------- transport.rs ---------- *)

type stream_response = {
  stream_status : int;
  stream_headers : P.header list;
  stream_chunks : string list;
}

type reqwest_transport_client =
  | Transport_fixed of P.http_client
  | Transport_route_aware of P.route_aware_client_pool

type reqwest_transport = { transport_client : reqwest_transport_client }

let reqwest_transport_from_http_client client =
  { transport_client = Transport_fixed client }

let reqwest_transport_new client =
  reqwest_transport_from_http_client (P.http_client_new client)

let reqwest_transport_from_route_aware_client_pool pool =
  { transport_client = Transport_route_aware pool }

let transport_without_request_logging transport =
  match transport.transport_client with
  | Transport_fixed client ->
      reqwest_transport_from_http_client
        (P.http_client_without_request_logging client)
  | Transport_route_aware pool ->
      reqwest_transport_from_route_aware_client_pool
        {
          pool with
          P.pool_builder =
            { pool.P.pool_builder with P.request_logging = P.Logging_disabled };
        }

let transport_map_error error =
  let error = P.request_error_without_url error in
  match error with
  | P.Request_policy denied -> Transport_policy denied
  | _ when P.request_error_is_connect error -> Transport_connection error
  | _ when P.request_error_is_timeout error -> Transport_timeout
  | _ ->
      Transport_network (P.route_aware_request_error_to_string error)

let transport_map_route_aware_error error =
  match P.request_error_without_url error with
  | P.Request_policy denied -> Transport_policy denied
  | P.Request_reqwest _ as reqwest -> transport_map_error reqwest
  | P.Request_timeout -> Transport_timeout
  | P.Request_route pool_error ->
      Transport_build (P.route_aware_client_pool_error_to_string pool_error)
  | P.Request_build message -> Transport_build message
  | (P.Request_unsupported_redirect_scheme _ | P.Request_too_many_redirects)
    as other ->
      Transport_network (P.route_aware_request_error_to_string other)

let request_body_for_trace request =
  match request.req_body with
  | Some (Body_json value) -> J.to_string value
  | Some (Body_encoded_json body) ->
      U.utf8_lossy (encoded_json_trace_bytes body)
  | Some (Body_raw raw) ->
      Printf.sprintf "<raw body: %d bytes>" (String.length raw)
  | None -> ""

let transport_request_logging_enabled transport =
  match transport.transport_client with
  | Transport_fixed client -> P.http_client_request_logging_enabled client
  | Transport_route_aware pool -> P.pool_request_logging_enabled pool

let transport_trace_request ~trace_enabled ~log transport request =
  if transport_request_logging_enabled transport && trace_enabled then
    log
      (Printf.sprintf "%s to %s: %s" request.req_method request.req_url
         (request_body_for_trace request))

let valid_http_method meth =
  meth <> ""
  && String.for_all
       (fun c -> c > ' ' && c <> '\127' && not (String.contains "()<>@,;:\\\"/[]?={}" c))
       meth

let transport_send transport request =
  let private_body = request_has_private_body request in
  match request_prepare_wire_body request with
  | Error message -> Error (Transport_build message)
  | Ok prepared -> (
      let meth =
        if valid_http_method request.req_method then request.req_method
        else "GET"
      in
      match P.request_draft_new meth request.req_url with
      | Error reqwest ->
          Error (transport_map_error (P.Request_reqwest reqwest))
      | Ok draft ->
          let draft = P.request_draft_extend_headers draft prepared.prepared_headers in
          let draft =
            {
              draft with
              P.private_body;
              P.draft_request =
                {
                  draft.P.draft_request with
                  P.timeout_ms = request.req_timeout_ms;
                  P.body = prepared.prepared_body;
                };
            }
          in
          (match transport.transport_client with
          | Transport_fixed client -> (
              match client.P.backend with
              | P.Backend_routed pool -> (
                  match P.pool_send pool draft with
                  | Ok (response, permit) ->
                      Ok (http_response_new response permit)
                  | Error error -> Error (transport_map_route_aware_error error))
              | P.Backend_direct direct -> (
                  match P.request_draft_build draft direct with
                  | Error reqwest ->
                      Error (transport_map_error (P.Request_reqwest reqwest))
                  | Ok built ->
                      let built =
                        if private_body then P.prevent_body_redirects built
                        else built
                      in
                      (match P.transport_client_execute direct built with
                      | Ok response -> Ok (http_response_from_inner response)
                      | Error reqwest ->
                          Error
                            (transport_map_error (P.Request_reqwest reqwest)))))
          | Transport_route_aware pool -> (
              match P.pool_send pool draft with
              | Ok (response, permit) -> Ok (http_response_new response permit)
              | Error error -> Error (transport_map_route_aware_error error))))

let before_deadline ~now_ms deadline operation =
  match deadline with
  | Some deadline when now_ms () >= deadline -> Error Transport_timeout
  | _ -> (
      match operation () with
      | Ok _ as ok -> ok
      | Error _ as error -> error)

let bounded_response_stream wrapped max_bytes =
  match wrapped.response.P.content_length with
  | Some length when length > max_bytes ->
      Error (Transport_response_too_large { max_bytes })
  | _ ->
      let chunks =
        match !(wrapped.chunks) with
        | [] -> []
        | chunks -> chunks
      in
      let rec go remaining = function
        | [] -> Ok []
        | chunk :: rest ->
            if String.length chunk > remaining then
              Error (Transport_response_too_large { max_bytes })
            else
              (match go (remaining - String.length chunk) rest with
              | Ok tail -> Ok (chunk :: tail)
              | Error error -> Error error)
      in
      (match P.network_permit_check wrapped.permit with
      | Error denied -> Error (Transport_policy denied)
      | Ok () -> go max_bytes chunks)

let bounded_response_bytes wrapped max_bytes =
  match bounded_response_stream wrapped max_bytes with
  | Ok chunks -> Ok (String.concat "" chunks)
  | Error error -> Error error

type execute_response = {
  execute_status : int;
  execute_headers : P.header list;
  execute_body : string;
}

let transport_execute ?(trace_enabled = false) ?(log = fun _ -> ())
    ~wall_now_ms ~now_ms transport request =
  transport_trace_request ~trace_enabled ~log transport request;
  let url = request.req_url in
  let limit = request.response_body_limit_bytes in
  match transport_send transport request with
  | Error error -> Error error
  | Ok wrapped ->
      let status = wrapped.response.P.status in
      let headers = wrapped.response.P.headers in
      let retry_after =
        retry_after_from_headers ~wall_now_ms ~now_ms:(now_ms ()) headers
      in
      let bytes =
        match limit with
        | Some max_bytes -> bounded_response_bytes wrapped max_bytes
        | None -> (
            match http_response_bytes wrapped with
            | Ok body -> Ok body
            | Error error -> Error (transport_map_error error))
      in
      if status < 200 || status >= 300 then
        let body_result =
          match bytes with
          | Ok body ->
              Ok (if U.utf8_is_valid body then Some body else None)
          | Error (Transport_response_too_large _ | Transport_policy _) as
            error ->
              error
          | Error _ when limit <> None -> Ok None
          | Error error -> Error error
        in
        (match body_result with
        | Error error -> Error error
        | Ok body ->
            Error
              (Transport_http
                 {
                   status;
                   url = Some url;
                   headers = Some headers;
                   body;
                   retry_after;
                 }))
      else
        (match bytes with
        | Error error -> Error error
        | Ok body ->
            Ok
              {
                execute_status = status;
                execute_headers = headers;
                execute_body = body;
              })

let transport_stream_with_deadline ?(trace_enabled = false)
    ?(log = fun _ -> ()) ~wall_now_ms ~now_ms transport request deadline =
  transport_trace_request ~trace_enabled ~log transport request;
  let url = request.req_url in
  let limit = request.response_body_limit_bytes in
  match
    before_deadline ~now_ms deadline (fun () ->
        transport_send transport request)
  with
  | Error error -> Error error
  | Ok wrapped ->
      let status = wrapped.response.P.status in
      let headers = wrapped.response.P.headers in
      if status < 200 || status >= 300 then
        let retry_after =
          retry_after_from_headers ~wall_now_ms ~now_ms:(now_ms ()) headers
        in
        let body_result =
          match limit with
          | Some max_bytes -> (
              match
                before_deadline ~now_ms deadline (fun () ->
                    bounded_response_bytes wrapped max_bytes)
              with
              | Ok body -> Ok (Some (decode_response_text headers body))
              | Error (Transport_response_too_large _ | Transport_policy _) as
                error ->
                  error
              | Error _ -> Ok None)
          | None -> (
              match
                before_deadline ~now_ms deadline (fun () ->
                    match http_response_text wrapped with
                    | Ok text -> Ok text
                    | Error error -> Error (transport_map_error error))
              with
              | Error (Transport_policy _) as error -> error
              | Ok text -> Ok (Some text)
              | Error _ -> Ok None)
        in
        (match body_result with
        | Error error -> Error error
        | Ok body ->
            Error
              (Transport_http
                 {
                   status;
                   url = Some url;
                   headers = Some headers;
                   body;
                   retry_after;
                 }))
      else
        (match limit with
        | Some max_bytes -> (
            match bounded_response_stream wrapped max_bytes with
            | Error error -> Error error
            | Ok chunks ->
                Ok
                  {
                    stream_status = status;
                    stream_headers = headers;
                    stream_chunks = chunks;
                  })
        | None ->
            Ok
              {
                stream_status = status;
                stream_headers = headers;
                stream_chunks = !(wrapped.chunks);
              })

let transport_stream ?trace_enabled ?log ~wall_now_ms ~now_ms transport
    request =
  transport_stream_with_deadline ?trace_enabled ?log ~wall_now_ms ~now_ms
    transport request None
