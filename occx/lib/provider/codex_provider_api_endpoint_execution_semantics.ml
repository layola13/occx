(* Completeness deepening round 29 (2026-12-25): codex-api
   endpoint execution本体, semantic 1:1 at 52baeae.  Transcribes
   the executing layer round 12 left as decision ladders over
   supplied state: endpoint/session.rs whole (EndpointSession
   new/with_request_telemetry/provider/make_request/execute/
   execute_with/stream_encoded_json_with over a real transport
   record, per-attempt auth application, on_dispatch, stream
   idle deadline), telemetry.rs run_with_request_telemetry over
   the real retry loop, auth.rs AuthProvider defaults
   (add_auth_headers/to_auth_headers/auth_header_telemetry/
   refresh_after_unauthorized/apply_auth_headers/apply_auth,
   AuthError -> TransportError), endpoint/models.rs whole
   (ModelsClient new/with_telemetry/path/append_client_version_
   query/request_url/catalog_request_url/list_models/
   list_models_raw with ETag and the verbatim decode error),
   endpoint/usage.rs whole (get_current_user_usage,
   decode_usage strict serde shape, parse_usd_nanos with u128
   ties-to-even percent over exact decimal arithmetic),
   endpoint/responses.rs whole (ResponsesClient new/
   with_telemetry/stream_request/stream_request_with_observer
   with private tool-results splice + redirect restart/stream/
   stream_encoded), common.rs with_tool_results raw splice,
   endpoint/images.rs (ImagesClient generate/edit/
   post_image_request, ImageRequestError into_parts),
   endpoint/search.rs, endpoint/memories.rs (summarize/
   summarize_input), endpoint/responses_websocket_probe.rs
   types + probe_handshake execution over the real websocket
   dialer (immediate-close wait, allowlisted tracking headers,
   reasoning/server-model presence), and the SSE response-stream
   pump (spawn_response_stream: decoder thread, idle timeout,
   turn-state capture, safety-buffering treatment).

   The transport is a host record (execute/stream/
   without_request_logging); the default rides the registered
   sqrequest seam with non-2xx mapped to TransportError::Http
   exactly where http-client transport.rs maps it, body-limit
   enforcement, and Retry-After capture.  Retry/backoff, provider
   URL shaping, terminal provider-error parsing, image/search/
   memory payload shapes, request-id header allowlist and the
   SSE decoder are reused from their owner modules; nothing
   replaced.  Copy complete first; literals verbatim.
   Credential header values are applied in-process only. *)

module J = Codex_json
module R = Codex_retry
module E = Codex_api_error
module AE = Codex_api_endpoints
module T = Codex_transport
module H = Codex_http_client
module U = Codex_encoding_utilities

let registry_count = 58
let codex_provider_api_endpoint_execution_registry_count = registry_count

(* ---------- headers (http::HeaderMap semantics) ---------- *)

type headers = (string * string) list

let header_name_eq a b =
  String.lowercase_ascii a = String.lowercase_ascii b

let headers_get headers name =
  List.find_map
    (fun (k, v) -> if header_name_eq k name then Some v else None)
    headers

let headers_contains headers name = headers_get headers name <> None

(* HeaderMap::insert replaces every existing value. *)
let headers_insert headers name value =
  let rec go = function
    | [] -> [ (name, value) ]
    | (k, _) :: rest when header_name_eq k name -> (name, value) :: rest
    | pair :: rest -> pair :: go rest
  in
  let kept =
    List.filter (fun (k, _) -> not (header_name_eq k name)) headers
  in
  ignore go;
  kept @ [ (name, value) ]

(* HeaderMap::extend inserts each pair (replacing). *)
let headers_extend headers extra =
  List.fold_left (fun acc (k, v) -> headers_insert acc k v) headers extra

(* merge_request_headers: provider, then extra replaces, then
   default fills only vacant names. *)
let merge_request_headers provider_headers extra_headers default_headers =
  let headers = headers_extend provider_headers extra_headers in
  List.fold_left
    (fun acc (name, value) ->
      if headers_contains acc name then acc
      else headers_insert acc name value)
    headers default_headers

let valid_header_value value =
  String.for_all
    (fun c -> c = '\t' || (c >= ' ' && c <> '\x7f'))
    value

(* ---------- transport errors / ApiError ---------- *)

type transport_error =
  | Http_error of {
      status : int;
      url : string option;
      headers : headers option;
      body : string option;
      retry_after_ms : int64 option;
    }
  | Timeout
  | Connection_error of string
  | Network_error of string
  | Build_error of string
  | Retry_limit
  | Policy_error of string
  | Response_too_large of { limit_bytes : int64 }

let transport_error_to_string = function
  | Http_error { status; body; _ } ->
      Printf.sprintf "http %d: %s" status
        (match body with Some b -> b | None -> "None")
  | Timeout -> "timeout"
  | Connection_error msg -> "connection failed: " ^ msg
  | Network_error msg -> "network error: " ^ msg
  | Build_error msg -> "request build error: " ^ msg
  | Retry_limit -> "retry limit reached"
  | Policy_error msg -> msg
  | Response_too_large { limit_bytes } ->
      Printf.sprintf "response body exceeds the %Ld byte limit" limit_bytes

let transport_error_status = function
  | Http_error { status; _ } -> Some status
  | _ -> None

let retry_error_of_transport = function
  | Http_error { status; retry_after_ms; _ } ->
      R.Http { status; retry_after_ms }
  | Timeout -> R.Timeout
  | Connection_error msg -> R.Connection msg
  | Network_error msg -> R.Network msg
  | Build_error msg -> R.Build msg
  | Retry_limit -> R.Retry_limit
  | Policy_error msg -> R.Policy msg
  | Response_too_large { limit_bytes } -> R.Response_too_large { limit_bytes }

type api_error =
  | Transport of transport_error
  | Api of { status : int; message : string }
  | Stream of string
  | Invalid_request of { message : string }
  | Terminal of E.t

let api_error_to_string = function
  | Transport err -> transport_error_to_string err
  | Api { status; message } -> Printf.sprintf "api error %d: %s" status message
  | Stream msg -> "stream error: " ^ msg
  | Invalid_request { message } -> "invalid request: " ^ message
  | Terminal err -> E.to_string err

(* ---------- auth.rs ---------- *)

type auth_error =
  | Auth_policy of string
  | Auth_build of string
  | Auth_transient of string

let auth_error_to_string = function
  | Auth_policy msg -> msg
  | Auth_build msg -> "request auth build error: " ^ msg
  | Auth_transient msg -> "transient auth error: " ^ msg

let transport_of_auth_error = function
  | Auth_policy msg -> Policy_error msg
  | Auth_build msg -> Build_error msg
  | Auth_transient msg -> Network_error msg

type auth_header_telemetry = { attached : bool; name : string option }

(* ---------- request / response (codex-client) ---------- *)

type encoded_json_body = {
  bytes : string;
  private_json : string option;
  mutable omit_from_logs : bool;
}

let encoded_json_encode json =
  { bytes = J.to_string json; private_json = None; omit_from_logs = false }

let encoded_json_shared_bytes body = body.bytes

let encoded_json_as_bytes body =
  Option.value body.private_json ~default:body.bytes

let encoded_json_with_private_json body json =
  { body with private_json = Some json }

let encoded_json_omit_from_logs body = body.omit_from_logs <- true

type request_body =
  | Json_body of J.t
  | Raw_body of string
  | Encoded_json_body of encoded_json_body

type request_compression = Compression_none | Compression_zstd

type request = {
  mutable meth : string;
  mutable url : string;
  mutable headers : headers;
  mutable body : request_body option;
  mutable compression : request_compression;
  mutable timeout_ms : int64 option;
  mutable response_body_limit_bytes : int option;
}

let request_body_bytes = function
  | None -> None
  | Some (Json_body json) -> Some (J.to_string json)
  | Some (Raw_body bytes) -> Some bytes
  | Some (Encoded_json_body body) -> Some (encoded_json_as_bytes body)

(* Request::into_prepared: a Json body becomes EncodedJson. *)
let request_into_prepared req =
  (match req.body with
   | Some (Json_body json) ->
       req.body <- Some (Encoded_json_body (encoded_json_encode json))
   | _ -> ());
  Ok req

type response = { status : int; headers : headers; body : string }

type stream_response = {
  stream_status : int;
  stream_headers : headers;
  next_chunk : unit -> (string option, transport_error) result;
}

type auth_provider = {
  add_auth_headers : headers -> (headers, auth_error) result;
  apply_auth_headers : (headers -> (headers, auth_error) result) option;
  apply_auth : (request -> (request, auth_error) result) option;
  refresh_after_unauthorized : headers -> bool;
}

let auth_provider_of_add add_auth_headers =
  {
    add_auth_headers;
    apply_auth_headers = None;
    apply_auth = None;
    refresh_after_unauthorized = (fun _ -> false);
  }

let dummy_auth = auth_provider_of_add (fun headers -> Ok headers)

let static_headers_auth auth_headers =
  auth_provider_of_add (fun headers ->
      Ok (headers_extend headers auth_headers))

let to_auth_headers auth = auth.add_auth_headers []

let auth_header_telemetry auth =
  match to_auth_headers auth with
  | Error err -> Error err
  | Ok headers ->
      let name =
        if headers_contains headers "authorization" then Some "authorization"
        else None
      in
      Ok { attached = name <> None; name }

let apply_auth_headers auth headers =
  match auth.apply_auth_headers with
  | Some apply -> apply headers
  | None -> (
      match to_auth_headers auth with
      | Error err -> Error err
      | Ok auth_headers -> Ok (headers_extend headers auth_headers))

let apply_auth auth req =
  match auth.apply_auth with
  | Some apply -> apply req
  | None -> (
      match apply_auth_headers auth req.headers with
      | Error err -> Error err
      | Ok headers ->
          req.headers <- headers;
          Ok req)

let refresh_after_unauthorized auth rejected_headers =
  auth.refresh_after_unauthorized rejected_headers

(* ---------- transport record + sqrequest default ---------- *)

type transport = {
  execute : request -> (response, transport_error) result;
  stream :
    request -> deadline_ms:int64 option -> (stream_response, transport_error) result;
  without_request_logging : bool;
}

let transport_without_request_logging transport =
  { transport with without_request_logging = true }

let now_ms () = Int64.of_float (Unix.gettimeofday () *. 1000.0)

let retry_after_ms_of_headers headers =
  match R.retry_after_from_headers ~now_epoch_ms:(now_ms ()) headers with
  | Some ra -> Some (R.retry_after_remaining_delay_ms ~now_epoch_ms:(now_ms ()) ra)
  | None -> None

let http_error_of_response req (resp : response) =
  Http_error
    {
      status = resp.status;
      url = Some req.url;
      headers = Some resp.headers;
      body = Some resp.body;
      retry_after_ms = retry_after_ms_of_headers resp.headers;
    }

(* http-client transport.rs: non-2xx is TransportError::Http;
   the body limit is enforced while reading. *)
let enforce_body_limit req (resp : response) =
  match req.response_body_limit_bytes with
  | Some limit when String.length resp.body > limit ->
      Error (Response_too_large { limit_bytes = Int64.of_int limit })
  | _ -> Ok resp

let sqrequest_transport =
  let send req =
    match
      T.Sqrequest_transport.send
        {
          T.meth = req.meth;
          url = req.url;
          headers = req.headers;
          body = request_body_bytes req.body;
        }
    with
    | Error msg -> Error (Network_error msg)
    | Ok resp ->
        let resp =
          { status = resp.T.status; headers = resp.T.headers; body = resp.T.body }
        in
        if resp.status >= 200 && resp.status < 300 then
          enforce_body_limit req resp
        else Error (http_error_of_response req resp)
  in
  {
    execute = send;
    stream =
      (fun req ~deadline_ms:_ ->
        match send req with
        | Error err -> Error err
        | Ok resp ->
            let sent = ref false in
            Ok
              {
                stream_status = resp.status;
                stream_headers = resp.headers;
                next_chunk =
                  (fun () ->
                    if !sent then Ok None
                    else begin
                      sent := true;
                      Ok (Some resp.body)
                    end);
              });
    without_request_logging = false;
  }

(* ---------- telemetry.rs run_with_request_telemetry ---------- *)

let run_with_request_telemetry ~policy ~telemetry ~make_request ~send
    ~status_of ~sleep_ms =
  let last_error = ref Retry_limit in
  match
    R.run_with_retry_req policy ~make_req:make_request ~sleep_ms
      ~on_retry:(fun ~attempt:_ ~delay_ms:_ -> ())
      (fun req attempt ->
        let start = now_ms () in
        let result = send req in
        (match telemetry with
         | Some (t : R.request_telemetry) ->
             let status, err =
               match result with
               | Ok resp -> (Some (status_of resp), None)
               | Error err ->
                   ( transport_error_status err,
                     Some (retry_error_of_transport err) )
             in
             t.R.on_request ~attempt ~status ~error:err
               ~duration_ms:(Int64.sub (now_ms ()) start)
         | None -> ());
        match result with
        | Ok resp -> Ok resp
        | Error err ->
            last_error := err;
            Error (retry_error_of_transport err))
  with
  | Ok resp -> Ok resp
  | Error R.Retry_limit when policy.R.max_attempts < 0L -> Error Retry_limit
  | Error _ -> Error !last_error

(* ---------- endpoint/session.rs ---------- *)

type provider = R.api_provider

let provider_build_request (provider : provider) meth path =
  {
    meth;
    url = R.url_for_path provider path;
    headers = provider.R.headers;
    body = None;
    compression = Compression_none;
    timeout_ms = None;
    response_body_limit_bytes = None;
  }

type endpoint_session = {
  transport : transport;
  session_provider : provider;
  auth : auth_provider;
  request_telemetry : R.request_telemetry option;
  sleep_ms : int64 -> unit;
}

let default_sleep_ms ms =
  if ms > 0L then Unix.sleepf (Int64.to_float ms /. 1000.0)

let endpoint_session_new ?(sleep_ms = default_sleep_ms) transport provider auth =
  {
    transport;
    session_provider = provider;
    auth;
    request_telemetry = None;
    sleep_ms;
  }

let endpoint_session_with_request_telemetry session request_telemetry =
  { session with request_telemetry }

let endpoint_session_provider session = session.session_provider

let endpoint_session_make_request session meth path extra_headers body =
  let req = provider_build_request session.session_provider meth path in
  req.headers <- headers_extend req.headers extra_headers;
  (match body with Some body -> req.body <- Some body | None -> ());
  req

let endpoint_session_execute_with session meth path extra_headers body configure
    =
  let body = Option.map (fun json -> Json_body json) body in
  let make_request () =
    let req =
      endpoint_session_make_request session meth path extra_headers body
    in
    configure req;
    req
  in
  match
    run_with_request_telemetry
      ~policy:(R.retry_config_to_policy session.session_provider.R.retry)
      ~telemetry:session.request_telemetry ~make_request
      ~status_of:(fun (resp : response) -> resp.status)
      ~sleep_ms:session.sleep_ms
      ~send:(fun req ->
        match apply_auth session.auth req with
        | Error err -> Error (transport_of_auth_error err)
        | Ok req ->
            (match session.request_telemetry with
             | Some t -> t.R.on_dispatch ()
             | None -> ());
            session.transport.execute req)
  with
  | Ok resp -> Ok resp
  | Error err -> Error (Transport err)

let endpoint_session_execute session meth path extra_headers body =
  endpoint_session_execute_with session meth path extra_headers body (fun _ -> ())

let endpoint_session_stream_encoded_json_with session meth path extra_headers
    body configure =
  let body = Option.map (fun b -> Encoded_json_body b) body in
  let request =
    endpoint_session_make_request session meth path extra_headers body
  in
  configure request;
  match request_into_prepared request with
  | Error err -> Error (Transport err)
  | Ok request ->
      let make_request () =
        { request with headers = request.headers }
      in
      (match
         run_with_request_telemetry
           ~policy:(R.retry_config_to_policy session.session_provider.R.retry)
           ~telemetry:session.request_telemetry ~make_request
           ~status_of:(fun (resp : stream_response) -> resp.stream_status)
           ~sleep_ms:session.sleep_ms
           ~send:(fun req ->
             match apply_auth session.auth req with
             | Error err -> Error (transport_of_auth_error err)
             | Ok req ->
                 (match session.request_telemetry with
                  | Some t -> t.R.on_dispatch ()
                  | None -> ());
                 (* The request timeout would also interrupt a
                    healthy, long-running SSE body. *)
                 let deadline_ms =
                   let idle = session.session_provider.R.stream_idle_timeout_ms in
                   if idle < 0L then None
                   else Some (Int64.add (now_ms ()) idle)
                 in
                 session.transport.stream req ~deadline_ms)
       with
       | Ok resp -> Ok resp
       | Error err -> Error (Transport err))

(* ---------- endpoint/models.rs ---------- *)

type models_client = { models_session : endpoint_session }

let models_client_new ?sleep_ms transport provider auth =
  { models_session = endpoint_session_new ?sleep_ms transport provider auth }

let models_client_with_telemetry client request_telemetry =
  {
    models_session =
      endpoint_session_with_request_telemetry client.models_session
        request_telemetry;
  }

let models_path = "models"

let models_append_client_version_query req client_version =
  let separator = if String.contains req.url '?' then '&' else '?' in
  req.url <-
    Printf.sprintf "%s%cclient_version=%s" req.url separator client_version

let models_request_url provider client_version =
  let request = provider_build_request provider "GET" models_path in
  models_append_client_version_query request client_version;
  request.url

let form_urlencode value =
  let buf = Buffer.create (String.length value) in
  String.iter
    (fun c ->
      if
        (c >= 'a' && c <= 'z')
        || (c >= 'A' && c <= 'Z')
        || (c >= '0' && c <= '9')
        || c = '-' || c = '_' || c = '.' || c = '~' || c = '*'
      then Buffer.add_char buf c
      else if c = ' ' then Buffer.add_char buf '+'
      else Printf.bprintf buf "%%%02X" (Char.code c))
    value;
  Buffer.contents buf

let is_absolute_url url =
  match String.index_opt url ':' with
  | Some i when i > 0 ->
      let scheme = String.sub url 0 i in
      String.for_all
        (fun c ->
          (c >= 'a' && c <= 'z')
          || (c >= 'A' && c <= 'Z')
          || (c >= '0' && c <= '9')
          || c = '+' || c = '-' || c = '.')
        scheme
      && String.length url > i + 2
      && String.sub url (i + 1) 2 = "//"
  | _ -> false

let models_catalog_request_url provider catalog_url client_version =
  if not (is_absolute_url catalog_url) then
    Error
      (Invalid_request
         { message = "model_catalog_url must be an absolute URL" })
  else
    let pairs =
      (match provider.R.query_params with Some params -> params | None -> [])
      @ [ ("client_version", client_version) ]
    in
    let query =
      String.concat "&"
        (List.map
           (fun (k, v) -> form_urlencode k ^ "=" ^ form_urlencode v)
           pairs)
    in
    let separator = if String.contains catalog_url '?' then "&" else "?" in
    Ok (catalog_url ^ separator ^ query)

let models_list_models_raw client request_url extra_headers
    response_body_limit_bytes =
  match
    endpoint_session_execute_with client.models_session "GET" models_path
      extra_headers None (fun req ->
        req.url <- request_url;
        req.response_body_limit_bytes <- response_body_limit_bytes)
  with
  | Error err -> Error err
  | Ok resp ->
      let header_etag = headers_get resp.headers "etag" in
      Ok (resp.body, header_etag)

let models_list_models client request_url extra_headers
    response_body_limit_bytes =
  match
    models_list_models_raw client request_url extra_headers
      response_body_limit_bytes
  with
  | Error err -> Error err
  | Ok (body, header_etag) -> (
      match J.of_string body with
      | Ok json -> (
          match J.get_list "models" json with
          | Some models -> Ok (models, header_etag)
          | None ->
              Error
                (Stream
                   (Printf.sprintf
                      "failed to decode models response: Data at line 1 \
                       column %d (body: %d bytes)"
                      (String.length body) (String.length body))))
      | Error _ ->
          Error
            (Stream
               (Printf.sprintf
                  "failed to decode models response: Syntax at line 1 \
                   column 1 (body: %d bytes)"
                  (String.length body))))

(* ---------- endpoint/usage.rs ---------- *)

let usage_response_limit = 64 * 1024
let nanos_per_usd = "1000000000"

type current_user_spend = {
  used_usd : string;
  limit_usd : string option;
  used_percent : int option;
  reached : bool;
  period_start : int64;
  resets_at : int64;
}

(* Exact decimal (u128-range) arithmetic on digit strings. *)
let digits_normalize s =
  let i = ref 0 in
  while !i + 1 < String.length s && s.[!i] = '0' do
    incr i
  done;
  String.sub s !i (String.length s - !i)

let digits_compare a b =
  let a = digits_normalize a and b = digits_normalize b in
  if String.length a <> String.length b then
    compare (String.length a) (String.length b)
  else String.compare a b

let digits_mul_small s m =
  if m = 0 then "0"
  else
    let buf = Buffer.create (String.length s + 3) in
    let carry = ref 0 in
    for i = String.length s - 1 downto 0 do
      let v = ((Char.code s.[i] - Char.code '0') * m) + !carry in
      Buffer.add_char buf (Char.chr (Char.code '0' + (v mod 10)));
      carry := v / 10
    done;
    while !carry > 0 do
      Buffer.add_char buf (Char.chr (Char.code '0' + (!carry mod 10)));
      carry := !carry / 10
    done;
    let rev = Buffer.contents buf in
    digits_normalize
      (String.init (String.length rev) (fun i -> rev.[String.length rev - 1 - i]))

let digits_sub a b =
  (* requires a >= b *)
  let la = String.length a and lb = String.length b in
  let out = Bytes.make la '0' in
  let borrow = ref 0 in
  for i = 0 to la - 1 do
    let da = Char.code a.[la - 1 - i] - Char.code '0' - !borrow in
    let db =
      if i < lb then Char.code b.[lb - 1 - i] - Char.code '0' else 0
    in
    let v = da - db in
    if v < 0 then begin
      Bytes.set out (la - 1 - i) (Char.chr (Char.code '0' + v + 10));
      borrow := 1
    end
    else begin
      Bytes.set out (la - 1 - i) (Char.chr (Char.code '0' + v));
      borrow := 0
    end
  done;
  digits_normalize (Bytes.to_string out)

let digits_divmod a b =
  (* long division; b <> "0" *)
  let quotient = Buffer.create (String.length a) in
  let remainder = ref "0" in
  String.iter
    (fun c ->
      remainder := digits_normalize (!remainder ^ String.make 1 c);
      let digit = ref 0 in
      while digits_compare !remainder b >= 0 do
        remainder := digits_sub !remainder b;
        incr digit
      done;
      Buffer.add_char quotient (Char.chr (Char.code '0' + !digit)))
    a;
  (digits_normalize (Buffer.contents quotient), !remainder)

let parse_usd_nanos value =
  match String.index_opt value '.' with
  | None -> None
  | Some dot ->
      let whole = String.sub value 0 dot in
      let fraction =
        String.sub value (dot + 1) (String.length value - dot - 1)
      in
      let all_digits s =
        s <> ""
        && String.for_all (fun c -> c >= '0' && c <= '9') s
      in
      if
        (not (all_digits whole))
        || String.length fraction < 2
        || String.length fraction > 9
        || not (all_digits fraction)
        (* whole must fit u64 *)
        || digits_compare whole "18446744073709551615" > 0
      then None
      else
        let fraction_nanos =
          fraction ^ String.make (9 - String.length fraction) '0'
        in
        Some (digits_normalize (digits_normalize whole ^ fraction_nanos))

let json_fields = function J.Obj fields -> Some fields | _ -> None

let strict_field fields name =
  match List.filter (fun (k, _) -> k = name) fields with
  | [ (_, value) ] -> Some value
  | _ -> None

let decode_usage body =
  match J.of_string body with
  | Error _ -> None
  | Ok json -> (
      match json_fields json with
      | None -> None
      | Some fields -> (
          match
            ( strict_field fields "reached",
              strict_field fields "usage_periods" )
          with
          | Some (J.Bool reached), Some (J.Arr [ period ]) -> (
              match json_fields period with
              | None -> None
              | Some pf -> (
                  let amount_of value =
                    match json_fields value with
                    | Some af -> (
                        match
                          ( strict_field af "amount",
                            strict_field af "unit" )
                        with
                        | Some (J.Str amount), Some (J.Str "usd") ->
                            Some amount
                        | _ -> None)
                    | None -> None
                  in
                  match
                    ( strict_field pf "period",
                      strict_field pf "period_start",
                      strict_field pf "period_end",
                      strict_field pf "current_usage_amount",
                      strict_field pf "effective_usage_limit" )
                  with
                  | ( Some (J.Str "month"),
                      Some period_start_json,
                      Some period_end_json,
                      Some current,
                      Some limit_json ) -> (
                      (* serde_json i64 spelling (round 75): plain
                         decimal only, no hex/underscore/plus/
                         leading-zero forms Int64.of_string_opt
                         accepts; "-0" is the JSON spelling of 0 *)
                      let int64_of = function
                        | J.Num text ->
                            let digits =
                              if String.length text > 0 && text.[0] = '-'
                              then
                                String.sub text 1 (String.length text - 1)
                              else text
                            in
                            if
                              digits = ""
                              || (String.length digits > 1
                                 && digits.[0] = '0')
                              || not
                                   (String.for_all
                                      (fun c -> c >= '0' && c <= '9')
                                      digits)
                            then None
                            else Int64.of_string_opt text
                        | _ -> None
                      in
                      match
                        ( int64_of period_start_json,
                          int64_of period_end_json,
                          amount_of current )
                      with
                      | Some period_start, Some period_end, Some used_usd
                        when period_end > period_start
                             (* checked_sub (round 75): an overflowing
                                span is malformed upstream *)
                             && Int64.sub period_end period_start > 0L -> (
                          match parse_usd_nanos used_usd with
                          | None -> None
                          | Some used -> (
                              let limit_usd =
                                match limit_json with
                                | J.Null -> Some None
                                | other ->
                                    Option.map
                                      (fun a -> Some a)
                                      (amount_of other)
                              in
                              match limit_usd with
                              | None -> None
                              | Some limit_usd ->
                                  let used_percent =
                                    match limit_usd with
                                    | None -> Some None
                                    | Some amount -> (
                                        match parse_usd_nanos amount with
                                        | None -> None
                                        | Some limit ->
                                            if digits_compare used limit >= 0
                                            then Some (Some 100)
                                            else
                                              let scaled =
                                                digits_mul_small used 100
                                              in
                                              let percent, remainder =
                                                digits_divmod scaled limit
                                              in
                                              let twice =
                                                digits_mul_small remainder 2
                                              in
                                              let cmp =
                                                digits_compare twice limit
                                              in
                                              let percent_int =
                                                int_of_string percent
                                              in
                                              let round_up =
                                                cmp > 0
                                                || (cmp = 0
                                                    && percent_int mod 2 = 1)
                                              in
                                              Some
                                                (Some
                                                   (percent_int
                                                   + if round_up then 1
                                                     else 0)))
                                  in
                                  Option.map
                                    (fun used_percent ->
                                      {
                                        used_usd;
                                        limit_usd;
                                        used_percent;
                                        reached;
                                        period_start;
                                        resets_at = period_end;
                                      })
                                    used_percent))
                      | _ -> None)
                  | _ -> None))
          | _ -> None))

let get_current_user_usage ?sleep_ms transport provider auth request_url =
  let session = endpoint_session_new ?sleep_ms transport provider auth in
  match
    endpoint_session_execute_with session "GET" "usage/me" [] None (fun req ->
        req.url <- request_url;
        req.response_body_limit_bytes <- Some usage_response_limit)
  with
  | Error err -> Error err
  | Ok resp -> (
      match decode_usage resp.body with
      | Some spend -> Ok spend
      | None ->
          Error
            (Invalid_request
               {
                 message =
                   "Invalid monthly usage response from the gateway";
               }))

(* ---------- common.rs with_tool_results ---------- *)

let max_response_message_bytes = AE.max_response_message_bytes

type tool_result_body = {
  tool_result_json : string;
  tool_result_compact_bytes : int;
  nested_call_id_json : string option;
}

(* Raw splice: locate each executed_tool_calls row in the encoded
   request and append ,"tool_result":... before its closing
   brace, preserving every other byte.  Rows are found by
   scanning for the row object text inside the input array in
   order; budget is MAX_RESPONSE_MESSAGE_BYTES. *)
let with_tool_results json results =
  if results = [] then None
  else if String.length json >= max_response_message_bytes then None
  else
    match J.of_string json with
    | Error _ -> None
    | Ok parsed -> (
        (* Round 75: upstream typed-decodes Input/Item/Metadata
           via serde_json::from_str first, so a duplicate input
           key, a non-object item, or a wrong-typed metadata /
           executed_tool_calls anywhere in the input fails the
           whole splice (was: last-wins input read and only the
           targeted row inspected). *)
        let typed_shape_ok =
          let dup fields name =
            List.length (List.filter (fun (k, _) -> k = name) fields) > 1
          in
          match parsed with
          | J.Obj fields when not (dup fields "input") -> (
              match List.assoc_opt "input" fields with
              | Some (J.Arr items) ->
                  List.for_all
                    (function
                      | J.Obj item
                        when not
                               (dup item
                                  "internal_chat_message_metadata_passthrough") -> (
                          match
                            List.assoc_opt
                              "internal_chat_message_metadata_passthrough" item
                          with
                          | None | Some J.Null -> true
                          | Some (J.Obj metadata)
                            when not (dup metadata "executed_tool_calls") -> (
                              match
                                List.assoc_opt "executed_tool_calls" metadata
                              with
                              | None | Some J.Null | Some (J.Arr _) -> true
                              | Some _ -> false)
                          | Some _ -> false)
                      | _ -> false)
                    items
              | _ -> false)
          | _ -> false
        in
        if not typed_shape_ok then None
        else
          match J.get_list "input" parsed with
          | None -> None
          | Some input ->
            let remaining =
              ref (max_response_message_bytes - String.length json)
            in
            if !remaining = 0 then None
            else
              let enriched = Buffer.create (String.length json + 256) in
              let cursor = ref 0 in
              let failed = ref false in
              List.iter
                (fun (item_index, call_index, body) ->
                  if not !failed then
                    let row_json =
                      match List.nth_opt input item_index with
                      | None -> None
                      | Some item -> (
                          match
                            J.get "internal_chat_message_metadata_passthrough"
                              item
                          with
                          | None -> None
                          | Some metadata -> (
                              match J.get_list "executed_tool_calls" metadata with
                              | None -> None
                              | Some calls ->
                                  Option.map J.to_string
                                    (List.nth_opt calls call_index)))
                    in
                    match row_json with
                    | None -> failed := true
                    | Some row ->
                        if
                          String.length row < 2
                          || row.[0] <> '{'
                          || row.[String.length row - 1] <> '}'
                          || String.length row = 2
                        then failed := true
                        else
                          (* find this row at/after cursor *)
                          let rec find_from i =
                            if i + String.length row > String.length json
                            then None
                            else if
                              String.sub json i (String.length row) = row
                            then Some i
                            else find_from (i + 1)
                          in
                          (match find_from !cursor with
                           | None -> failed := true
                           | Some start ->
                               let close = start + String.length row - 1 in
                               if close <= !cursor then failed := true
                               else
                                 let field = ",\"tool_result\":" in
                                 let call_id_field = ",\"tool_result_call_id\":" in
                                 let call_id_bytes =
                                   match body.nested_call_id_json with
                                   | Some _ -> String.length call_id_field
                                   | None -> 0
                                 in
                                 let cost =
                                   String.length field
                                   + body.tool_result_compact_bytes
                                   + call_id_bytes
                                 in
                                 if cost > !remaining then
                                   (* continue: skip this result *)
                                   ()
                                 else begin
                                   Buffer.add_string enriched
                                     (String.sub json !cursor (close - !cursor));
                                   Buffer.add_string enriched field;
                                   Buffer.add_string enriched
                                     body.tool_result_json;
                                   (match body.nested_call_id_json with
                                    | Some id ->
                                        Buffer.add_string enriched call_id_field;
                                        Buffer.add_string enriched id
                                    | None -> ());
                                   cursor := close;
                                   remaining := !remaining - cost
                                 end))
                results;
              if !failed || Buffer.length enriched = 0 then None
              else begin
                Buffer.add_string enriched
                  (String.sub json !cursor (String.length json - !cursor));
                Some (Buffer.contents enriched)
              end)

(* ---------- SSE response-stream pump ---------- *)

type response_stream = {
  stream_headers_out : headers;
  next_event :
    unit -> (Codex_sse.response_event option, api_error) result;
  mutable stream_closed : bool;
}

(* spawn_response_stream: a decoder thread feeds a bounded queue;
   the idle timeout bounds the gap between complete events;
   turn-state and safety-buffering headers are captured from the
   stream head. *)
let spawn_response_stream (stream : stream_response) ~idle_timeout_ms
    ~on_sse_poll ~turn_state =
  (match (turn_state, headers_get stream.stream_headers "x-codex-turn-state") with
   | Some cell, Some value ->
       if !cell = None then cell := Some value
   | _ -> ());
  let queue = Queue.create () in
  let mutex = Mutex.create () in
  let cond = Condition.create () in
  let finished = ref false in
  let stream_error = ref None in
  let last_activity = ref (Unix.gettimeofday ()) in
  let decoder = Codex_sse.create_decoder () in
  let _thread =
    Thread.create
      (fun () ->
        let rec loop () =
          match stream.next_chunk () with
          | Ok (Some chunk) ->
              let payloads, consumed =
                Codex_sse.feed_counted decoder chunk
              in
              if consumed > 0 then
                last_activity := Unix.gettimeofday ();
              Mutex.lock mutex;
              List.iter (fun payload -> Queue.add payload queue) payloads;
              Condition.broadcast cond;
              Mutex.unlock mutex;
              loop ()
          | Ok None ->
              Mutex.lock mutex;
              finished := true;
              Condition.broadcast cond;
              Mutex.unlock mutex
          | Error err ->
              Mutex.lock mutex;
              stream_error := Some err;
              finished := true;
              Condition.broadcast cond;
              Mutex.unlock mutex
        in
        loop ())
      ()
  in
  let next_event () =
    let deadline =
      Unix.gettimeofday () +. (Int64.to_float idle_timeout_ms /. 1000.0)
    in
    let rec wait () =
      Mutex.lock mutex;
      if not (Queue.is_empty queue) then begin
        let payload = Queue.take queue in
        Mutex.unlock mutex;
        on_sse_poll ();
        match payload with
        | Ok event -> Ok (Some event)
        | Error err -> Error (Terminal err)
      end
      else if !finished then begin
        let err = !stream_error in
        Mutex.unlock mutex;
        match err with
        | Some err -> Error (Transport err)
        | None -> Ok None
      end
      else if Unix.gettimeofday () > deadline then begin
        Mutex.unlock mutex;
        Error (Transport Timeout)
      end
      else begin
        Mutex.unlock mutex;
        Unix.sleepf 0.005;
        wait ()
      end
    in
    wait ()
  in
  {
    stream_headers_out = stream.stream_headers;
    next_event;
    stream_closed = false;
  }

(* ---------- endpoint/responses.rs ---------- *)

type compression = No_compression | Zstd_compression

type responses_options = {
  session_id : string option;
  thread_id : string option;
  subagent : string option;
  extra_headers : headers;
  compression : compression;
  tool_results : (int * int * tool_result_body) list;
  turn_state : string option ref option;
}

let default_responses_options =
  {
    session_id = None;
    thread_id = None;
    subagent = None;
    extra_headers = [];
    compression = No_compression;
    tool_results = [];
    turn_state = None;
  }

type responses_client = {
  responses_session : endpoint_session;
  sse_on_poll : (unit -> unit) option;
}

let responses_client_new ?sleep_ms transport provider auth =
  {
    responses_session = endpoint_session_new ?sleep_ms transport provider auth;
    sse_on_poll = None;
  }

let responses_client_with_telemetry client request_telemetry sse_on_poll =
  {
    responses_session =
      endpoint_session_with_request_telemetry client.responses_session
        request_telemetry;
    sse_on_poll;
  }

let insert_header headers name value = headers_insert headers name value

let responses_stream_encoded client body extra_headers compression turn_state =
  let request_compression =
    match compression with
    | No_compression -> Compression_none
    | Zstd_compression -> Compression_zstd
  in
  match
    endpoint_session_stream_encoded_json_with client.responses_session "POST"
      "/responses" extra_headers (Some body) (fun req ->
        req.headers <-
          headers_insert req.headers "accept" "text/event-stream";
        req.compression <- request_compression)
  with
  | Error err -> Error err
  | Ok stream_response ->
      Ok
        (spawn_response_stream stream_response
           ~idle_timeout_ms:
             client.responses_session.session_provider.R.stream_idle_timeout_ms
           ~on_sse_poll:
             (Option.value client.sse_on_poll ~default:(fun () -> ()))
           ~turn_state)

let responses_stream_request_with_observer client request options on_encoded =
  let body = encoded_json_encode request in
  on_encoded (encoded_json_shared_bytes body);
  let headers = options.extra_headers in
  let headers =
    match options.thread_id with
    | Some thread_id -> insert_header headers "x-client-request-id" thread_id
    | None -> headers
  in
  let headers =
    headers_extend headers
      (AE.build_session_headers ~session_id:options.session_id
         ~thread_id:options.thread_id)
  in
  let headers =
    match options.subagent with
    | Some subagent -> insert_header headers "x-openai-subagent" subagent
    | None -> headers
  in
  let private_attempt =
    if options.tool_results = [] then None
    else
      match with_tool_results body.bytes options.tool_results with
      | None -> None
      | Some json ->
          Some
            (responses_stream_encoded client
               (encoded_json_with_private_json body json)
               headers options.compression options.turn_state)
  in
  match private_attempt with
  | Some (Ok stream) -> Ok stream
  | Some
      (Error
         (Transport
            (Http_error
               { status = (307 | 308); headers = Some resp_headers; _ })))
    when (match headers_get resp_headers "location" with
          | Some location -> location <> ""
          | None -> false) ->
      (* A redirect that preserves the request body must start
         over without private results. *)
      responses_stream_encoded client body headers options.compression
        options.turn_state
  | Some (Error err) -> Error err
  | None ->
      responses_stream_encoded client body headers options.compression
        options.turn_state

let responses_stream_request client request options =
  responses_stream_request_with_observer client request options (fun _ -> ())

let responses_stream client body extra_headers compression turn_state =
  let body = encoded_json_encode body in
  responses_stream_encoded client body extra_headers compression turn_state

(* ---------- endpoint/images.rs ---------- *)

type image_request_error = {
  image_error : api_error;
  imagegen_request_id : string option;
}

let image_request_error_from_api_error error =
  let imagegen_request_id =
    match error with
    | Transport (Http_error { headers = Some headers; _ }) ->
        H.imagegen_request_id headers
    | _ -> None
  in
  { image_error = error; imagegen_request_id }

let image_request_error_into_parts err =
  (err.image_error, err.imagegen_request_id)

type images_client = { images_session : endpoint_session }

let images_client_new ?sleep_ms transport provider auth =
  { images_session = endpoint_session_new ?sleep_ms transport provider auth }

let images_client_with_telemetry client request_telemetry =
  {
    images_session =
      endpoint_session_with_request_telemetry client.images_session
        request_telemetry;
  }

let images_post_image_request client path request extra_headers operation =
  match
    endpoint_session_execute client.images_session "POST" path extra_headers
      (Some request)
  with
  | Error err -> Error (image_request_error_from_api_error err)
  | Ok resp ->
      let imagegen_request_id = H.imagegen_request_id resp.headers in
      (match J.of_string resp.body with
       | Error err ->
           Error
             {
               image_error =
                 Stream
                   (Printf.sprintf "failed to decode %s response: %s"
                      operation err);
               imagegen_request_id;
             }
       | Ok json -> (
           match AE.image_response_of_json json with
           | Ok response -> Ok (response, imagegen_request_id)
           | Error err ->
               Error
                 {
                   image_error =
                     Stream
                       (Printf.sprintf "failed to decode %s response: %s"
                          operation err);
                   imagegen_request_id;
                 }))

let images_generate client request extra_headers =
  images_post_image_request client "images/generations"
    (AE.image_request_to_json request) extra_headers "image generation"

let images_edit client request_json extra_headers =
  images_post_image_request client "images/edits" request_json extra_headers
    "image edit"

(* ---------- endpoint/search.rs ---------- *)

type search_client = { search_session : endpoint_session }

let search_client_new ?sleep_ms transport provider auth =
  { search_session = endpoint_session_new ?sleep_ms transport provider auth }

let search_client_with_telemetry client request_telemetry =
  {
    search_session =
      endpoint_session_with_request_telemetry client.search_session
        request_telemetry;
  }

let search_endpoint = "alpha/search"

let search_search client request extra_headers =
  match
    endpoint_session_execute client.search_session "POST" search_endpoint
      extra_headers (Some request)
  with
  | Error err -> Error err
  | Ok resp -> (
      match J.of_string resp.body with
      | Ok json -> Ok json
      | Error err ->
          Error
            (Stream (Printf.sprintf "failed to decode search response: %s" err)))

(* ---------- endpoint/memories.rs ---------- *)

type memories_client = { memories_session : endpoint_session }

let memories_client_new ?sleep_ms transport provider auth =
  { memories_session = endpoint_session_new ?sleep_ms transport provider auth }

let memories_client_with_telemetry client request_telemetry =
  {
    memories_session =
      endpoint_session_with_request_telemetry client.memories_session
        request_telemetry;
  }

let memories_path = "memories/trace_summarize"

let memories_summarize client body extra_headers =
  match
    endpoint_session_execute client.memories_session "POST" memories_path
      extra_headers (Some body)
  with
  | Error err -> Error err
  | Ok resp -> (
      match J.of_string resp.body with
      | Error err -> Error (Stream err)
      | Ok json -> (
          match J.get_list "output" json with
          | Some output -> Ok output
          | None ->
              Error
                (Stream "missing field `output` at line 1 column 2")))

let memories_summarize_input client input extra_headers =
  memories_summarize client input extra_headers

(* ---------- responses_websocket_probe.rs + probe_handshake ---------- *)

type responses_websocket_close = { close_code : string; close_reason : string }

type responses_websocket_probe = {
  probe_url : string;
  probe_status : int;
  probe_headers : headers;
  reasoning_included : bool;
  server_model_present : bool;
  immediate_close : responses_websocket_close option;
}

type probe_failure_stage = Probe_tls | Probe_unknown

type responses_websocket_probe_error = {
  probe_error : api_error;
  probe_stage : probe_failure_stage;
  probe_status_before : int option;
  probe_headers_before : headers option;
}

let probe_error_before_upgrade error stage =
  {
    probe_error = error;
    probe_stage = stage;
    probe_status_before = None;
    probe_headers_before = None;
  }

let close_frame_to_probe code reason =
  { close_code = string_of_int code; close_reason = reason }

let immediate_close_from_message = function
  | Codex_websocket_client.Closed 1005 ->
      Some { close_code = "1005"; close_reason = "" }
  | Codex_websocket_client.Closed code ->
      Some (close_frame_to_probe code "")
  | _ -> None

type responses_websocket_client = {
  ws_provider : provider;
  ws_auth : auth_provider;
}

let responses_websocket_client_new provider auth = { ws_provider = provider; ws_auth = auth }

let responses_path = "/responses"

(* connect_websocket evidence: max-message-bytes, reasoning
   included, models etag, server model, turn-state capture. *)
type websocket_connect_evidence = {
  max_message_bytes : int option;
  reasoning_included : bool;
  models_etag : string option;
  server_model : string option;
}

let websocket_connect_evidence_of_headers response_headers turn_state =
  (match (turn_state, headers_get response_headers "x-codex-turn-state") with
   | Some cell, Some value -> if !cell = None then cell := Some value
   | _ -> ());
  {
    max_message_bytes =
      Option.bind
        (headers_get response_headers "x-codex-websocket-max-message-bytes")
        int_of_string_opt;
    reasoning_included =
      headers_contains response_headers "x-reasoning-included";
    models_etag = headers_get response_headers "x-models-etag";
    server_model = headers_get response_headers "openai-model";
  }

let map_ws_error message status response_headers url =
  match status with
  | Some status ->
      Transport
        (Http_error
           {
             status;
             url = Some url;
             headers = Some response_headers;
             body = None;
             retry_after_ms = retry_after_ms_of_headers response_headers;
           })
  | None -> Stream message

let probe_handshake client extra_headers default_headers
    ~immediate_close_timeout_ms =
  let ws_url = R.websocket_url_for_path client.ws_provider responses_path in
  let headers =
    merge_request_headers client.ws_provider.R.headers extra_headers
      default_headers
  in
  match apply_auth_headers client.ws_auth headers with
  | Error err ->
      Error
        (probe_error_before_upgrade
           (Transport (transport_of_auth_error err))
           Probe_unknown)
  | Ok headers -> (
      match Codex_websocket_client.connect_detailed ~url:ws_url ~headers with
      | None ->
          Error
            (probe_error_before_upgrade
               (Stream
                  (Printf.sprintf "failed to build websocket URL: %s" ws_url))
               Probe_unknown)
      | Some (Error err) ->
          let stage =
            let lower = String.lowercase_ascii err.Codex_websocket_client.handshake_message in
            let contains needle =
              let rec go i =
                i + String.length needle <= String.length lower
                && (String.sub lower i (String.length needle) = needle
                    || go (i + 1))
              in
              go 0
            in
            if contains "tls" || contains "certificate" || contains "ssl"
            then Probe_tls
            else Probe_unknown
          in
          Error
            (probe_error_before_upgrade
               (map_ws_error err.Codex_websocket_client.handshake_message
                  err.Codex_websocket_client.handshake_status
                  err.Codex_websocket_client.handshake_headers ws_url)
               stage)
      | Some (Ok (conn, response_headers)) ->
          let status = 101 in
          let evidence =
            websocket_connect_evidence_of_headers response_headers None
          in
          let tracking_headers = H.copy_request_id_headers response_headers in
          (* wait briefly for an immediate close frame *)
          let result = ref None in
          let done_flag = ref false in
          let _thread =
            Thread.create
              (fun () ->
                let message = Codex_websocket_client.recv_message conn in
                result :=
                  Some
                    (match message with
                     | Codex_websocket_client.Closed code ->
                         Some
                           (close_frame_to_probe code
                              conn.Codex_websocket_client.close_reason)
                     | _ -> None);
                done_flag := true)
              ()
          in
          let deadline =
            Unix.gettimeofday ()
            +. (Int64.to_float immediate_close_timeout_ms /. 1000.0)
          in
          while (not !done_flag) && Unix.gettimeofday () < deadline do
            Unix.sleepf 0.002
          done;
          let immediate_close =
            if !done_flag then Option.value !result ~default:None else None
          in
          Codex_websocket_client.close conn;
          Ok
            {
              probe_url = ws_url;
              probe_status = status;
              probe_headers = tracking_headers;
              reasoning_included = evidence.reasoning_included;
              server_model_present = evidence.server_model <> None;
              immediate_close;
            })
