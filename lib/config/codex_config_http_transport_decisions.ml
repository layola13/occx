(* Config injected-body semantics (round 10, T1 config line):
   the本体 logic behind the transport / PAC / WinHTTP resolver
   callbacks earlier rounds injected, serde_json scanner corners,
   full JSON Schema validation, and ICU Unicode-version
   differential registration.

   Upstream correspondence (baseline 52baeae):
   - http-client/src/transport.rs (384) + error.rs (57) +
     request.rs (492) + response.rs (152) + retry_after.rs (54) +
     route_aware_redirect.rs (159): ReqwestTransport execute /
     stream / stream_with_deadline outcome classification,
     bounded response bodies, error mapping, request-body
     preparation, redirect method/body/header rules.  Sockets,
     reqwest and zstd stay injected; every decision those
     callbacks feed is transcribed here.
   - http-client/src/outbound_proxy/macos.rs (428): CFNetwork
     proxy-array decision, PAC URL/script execution state
     machine (5s run-loop bound), configuration classification,
     manual-proxy switches.  CoreFoundation values arrive as
     injected facts; ordering/accumulation is本体.
   - http-client/src/outbound_proxy/windows.rs (364): WinHTTP
     IE-config order (PAC URL -> WPAD auto-detect -> static
     proxy + bypass), autoproxy option shapes, access-type
     handling, bypass matching incl. <local>, UTF-16 wide-string
     conversion, WinHTTP error classification.  WinHTTP calls
     stay injected; their inputs/outputs are transcribed.
   - serde_json 1.0.157 scanner corners beyond round 9: number
     classification / out-of-range, invalid UTF-8 (from_slice),
     BOM, ident/number/string edge spellings, exact depth
     accounting, duplicate-key Value semantics.
   - JSON Schema draft-07 full validation (the config fixture
     emits a subset; this is the whole keyword surface):
     pattern via the regex_lite engine in Codex_config_mcp,
     format assertions for every format the fixture emits
     (uint/uint64/int64/uint16/uint32/double/uint8/int32) plus
     the draft-07 standard formats, const/multipleOf/contains/
     uniqueItems/patternProperties/propertyNames/dependencies/
     if-then-else/tuple items/additionalItems/$ref pointers,
     with path-qualified error reporting.
   - ICU/IDNA Unicode-version differential registration v2:
     full Cargo.lock pin + dependency-edge transcription,
     affected-surface taxonomy, probe-plan generation,
     registry merge/serialization/gate over round 9's entries.
     Upstream ICU Unicode version remains UNVERIFIED (not in
     Cargo.lock, no-network window); nothing here fabricates it.

   Reuse (iron rule): proxy-list parsing / origin / route
   failure classes from Codex_config_auth_claims_proxy_routing; TransportError +
   Retry-After from Codex_config_callback_boundaries; regex_lite engine
   from Codex_config_mcp; JSON values from Codex_config_schema
   / Codex_config_cloud_bundle_delivery (ococ lib/json.ml shape); trim from
   Codex_config_path_and_shell_env.  ococ has no PAC/WinHTTP resolver, no
   route-aware redirect policy, no serde_json scanner and no
   JSON Schema validator (opencode config is not schema-
   validated; sqrequest is a fixed-egress transport), so those
   bodies are new code with the opencode surface rewritten. *)

module L = Codex_config_auth_claims_proxy_routing
module I = Codex_config_callback_boundaries
module M = Codex_config_mcp
module S = Codex_config_schema
module C = Codex_config_cloud_bundle_delivery
module LT = Codex_config_path_and_shell_env

type coverage_entry = {
  upstream_path : string;
  upstream_lines : int;
  occx_symbol : string;
  status : string;
}

let body_coverage =
  [
    { upstream_path = "http-client/src/transport.rs";
      upstream_lines = 384; occx_symbol = "transport_execute_outcome";
      status = "execute/stream/deadline/bounded-body decisions" };
    { upstream_path = "http-client/src/error.rs";
      upstream_lines = 57; occx_symbol = "transport_error_retry_after";
      status = "Display via injection; retry_after projection" };
    { upstream_path = "http-client/src/request.rs";
      upstream_lines = 492; occx_symbol = "prepare_wire_body";
      status = "encoded/private/omit/compression decisions" };
    { upstream_path = "http-client/src/route_aware_redirect.rs";
      upstream_lines = 159; occx_symbol = "redirect_request_decision";
      status = "method/body/sensitive/referer rules" };
    { upstream_path = "http-client/src/outbound_proxy/macos.rs";
      upstream_lines = 428; occx_symbol = "macos_proxy_array_decision";
      status = "CF facts injected; decision本体 transcribed" };
    { upstream_path = "http-client/src/outbound_proxy/windows.rs";
      upstream_lines = 364; occx_symbol = "winhttp_resolve_order";
      status = "WinHTTP injected; order/classify本体 transcribed" };
    { upstream_path = "serde_json 1.0.157 read.rs corners";
      upstream_lines = 0; occx_symbol = "serde_json_scan_v2";
      status = "number/utf8/bom/depth/duplicate corners" };
    { upstream_path = "JSON Schema draft-07 (full)";
      upstream_lines = 0; occx_symbol = "schema_validate_full";
      status = "pattern + format assertions + all keywords" };
    { upstream_path = "Cargo.lock icu/idna pins + edges";
      upstream_lines = 0; occx_symbol = "icu_pin_graph";
      status = "registration v2; ICU Unicode still unverified" };
  ]

let starts_with s prefix =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let ends_with s suffix =
  String.length s >= String.length suffix
  && String.sub s (String.length s - String.length suffix)
       (String.length suffix)
     = suffix

let contains_sub s sub =
  let n = String.length s and m = String.length sub in
  let rec go i = i + m <= n && (String.sub s i m = sub || go (i + 1)) in
  m = 0 || go 0

let lowercase = String.lowercase_ascii
let trim = LT.trim_ascii_ws

(* ================= HTTP transport本体 =================
   transport.rs module doc: "Each request's limit applies to
   observed body bytes, including unsuccessful responses;
   declared content lengths are only an additional
   early-rejection check.  A stream opening deadline ends at
   successful headers, or after reading an error body." *)

type header_map = (string * string) list

let header_get headers name =
  let name = lowercase name in
  List.find_map
    (fun (n, v) -> if lowercase n = name then Some v else None)
    headers

let header_contains headers name = header_get headers name <> None

(* HeaderMap::insert replaces all existing values of the name. *)
let header_insert headers name value =
  let name_l = lowercase name in
  (name, value)
  :: List.filter (fun (n, _) -> lowercase n <> name_l) headers

let header_remove headers name =
  let name_l = lowercase name in
  List.filter (fun (n, _) -> lowercase n <> name_l) headers

(* ---------- request body (request.rs) ---------- *)

type request_compression = Compression_none | Compression_zstd

type encoded_json_body = {
  ej_bytes : string;
  ej_trace_bytes : string option;
  ej_prepared : bool;
  ej_private : bool;
  ej_omit_from_logs : bool;
}

let encoded_json_encode bytes =
  { ej_bytes = bytes; ej_trace_bytes = None; ej_prepared = false;
    ej_private = false; ej_omit_from_logs = false }

(* with_private_json: wire bytes replaced, original kept as the
   trace body, prepared reset, omit flag carried. *)
let encoded_json_with_private_json body json =
  { ej_bytes = json; ej_trace_bytes = Some body.ej_bytes;
    ej_prepared = false; ej_private = true;
    ej_omit_from_logs = body.ej_omit_from_logs }

let encoded_json_omit_from_logs body =
  { body with ej_omit_from_logs = true }

(* trace_bytes: omit wins over private trace. *)
let encoded_json_trace_bytes body =
  if body.ej_omit_from_logs then "<redacted>"
  else Option.value body.ej_trace_bytes ~default:body.ej_bytes

(* Debug: private or omit collapses to byte_len + non-exhaustive;
   otherwise bytes/trace_bytes/prepared are shown.  Round 38:
   Bytes Debug is b"..." with ascii::escape_default per byte; the
   %S spelling dropped the b prefix and octal-escaped non-ASCII. *)
let encoded_json_debug body =
  if body.ej_private || body.ej_omit_from_logs then
    Printf.sprintf "EncodedJsonBody { byte_len: %d, .. }"
      (String.length body.ej_bytes)
  else
    Printf.sprintf
      "EncodedJsonBody { bytes: %s, trace_bytes: %s, prepared: %b }"
      (Codex_toml.rust_debug_bytes body.ej_bytes)
      (match body.ej_trace_bytes with
       | None -> "None"
       | Some b ->
          Printf.sprintf "Some(%s)"
            (Codex_toml.rust_debug_bytes b))
      body.ej_prepared

(* serde_json::Value object keys are a BTreeMap (no
   preserve_order feature in the workspace), so encoding a
   Json body sorts keys recursively; insertion order would
   put different bytes on the wire and in traces. *)
let rec json_value_sorted = function
  | C.Json_object entries ->
      C.Json_object
        (List.sort (fun (a, _) (b, _) -> String.compare a b)
           (List.map (fun (k, v) -> (k, json_value_sorted v)) entries))
  | C.Json_array items -> C.Json_array (List.map json_value_sorted items)
  | value -> value

let json_value_canonical_string value =
  C.json_to_string (json_value_sorted value)

type request_body =
  | Body_json of C.json_value
  | Body_encoded_json of encoded_json_body
  | Body_raw of string

let request_body_json = function Body_json v -> Some v | _ -> None

type http_request = {
  rq_method : string;
  rq_url : string;
  rq_headers : header_map;
  rq_body : request_body option;
  rq_compression : request_compression;
  rq_timeout_secs : float option;
  rq_response_body_limit_bytes : int option;
}

let http_request_new method_ url =
  { rq_method = method_; rq_url = url; rq_headers = [];
    rq_body = None; rq_compression = Compression_none;
    rq_timeout_secs = None; rq_response_body_limit_bytes = None }

let request_has_private_body req =
  match req.rq_body with
  | Some (Body_encoded_json body) -> body.ej_private
  | _ -> false

type wire_body = { wb_headers : header_map; wb_body : string option }

(* prepare_wire_body / prepare_encoded_json.  [compress] is the
   injected zstd encode_all(level 3); its error string passes
   through verbatim (io error Display upstream).  Guard order:
   raw+compression first; prepared bodies return untouched
   (headers NOT re-derived -- content-type was set when first
   prepared); compression refuses a preset content-encoding;
   content-type application/json only when absent. *)
let prepare_wire_body ~compress req : (wire_body, string) result =
  let prepare_encoded headers body =
    if body.ej_prepared then
      Ok { wb_headers = headers; wb_body = Some body.ej_bytes }
    else
      let bytes_result =
        if req.rq_compression <> Compression_none then
          if header_contains headers "content-encoding" then
            Error
              "request compression was requested but \
               content-encoding is already set"
          else
            match compress body.ej_bytes with
            | Ok compressed -> Ok (compressed, true)
            | Error e -> Error e
        else Ok (body.ej_bytes, false)
      in
      match bytes_result with
      | Error e -> Error e
      | Ok (bytes, compressed) ->
          let headers =
            if compressed then
              header_insert headers "content-encoding" "zstd"
            else headers
          in
          let headers =
            if header_contains headers "content-type" then headers
            else header_insert headers "content-type" "application/json"
          in
          Ok { wb_headers = headers; wb_body = Some bytes }
  in
  match req.rq_body with
  | Some (Body_raw raw) ->
      if req.rq_compression <> Compression_none then
        Error "request compression cannot be used with raw bodies"
      else Ok { wb_headers = req.rq_headers; wb_body = Some raw }
  | Some (Body_json value) ->
      prepare_encoded req.rq_headers
        (encoded_json_encode (json_value_canonical_string value))
  | Some (Body_encoded_json body) ->
      prepare_encoded req.rq_headers body
  | None -> Ok { wb_headers = req.rq_headers; wb_body = None }

(* prepare_body_for_send: private JSON is refused here even
   though prepare_wire_body (transport-internal) accepts it. *)
let prepare_body_for_send ~compress req =
  if request_has_private_body req then
    Error "private JSON requires Request::into_prepared"
  else prepare_wire_body ~compress req

(* into_prepared: trace-byte retention rules -- private keeps
   its canonical trace; otherwise, only when compressing AND
   trace logging is enabled AND not omit_from_logs, the
   pre-compression JSON is retained; raw/none retain nothing.
   Compression resets to None; a JSON body becomes prepared
   EncodedJson, raw stays raw, absent stays absent. *)
let request_into_prepared ~compress ~trace_enabled req =
  let is_json =
    match req.rq_body with
    | Some (Body_json _ | Body_encoded_json _) -> true
    | _ -> false
  in
  let omit_from_logs =
    match req.rq_body with
    | Some (Body_encoded_json body) -> body.ej_omit_from_logs
    | _ -> false
  in
  let private_trace =
    match req.rq_body with
    | Some (Body_encoded_json body) when body.ej_private ->
        body.ej_trace_bytes
    | _ -> None
  in
  let private_ = private_trace <> None in
  let trace_bytes =
    if private_ then private_trace
    else if
      (not omit_from_logs)
      && req.rq_compression <> Compression_none && trace_enabled
    then
      match req.rq_body with
      | Some (Body_json value) -> Some (json_value_canonical_string value)
      | Some (Body_encoded_json body) -> Some body.ej_bytes
      | _ -> None
    else None
  in
  match prepare_wire_body ~compress req with
  | Error e -> Error e
  | Ok wire ->
      let body =
        match (is_json, wire.wb_body) with
        | true, Some bytes ->
            Some
              (Body_encoded_json
                 { ej_bytes = bytes; ej_trace_bytes = trace_bytes;
                   ej_prepared = true; ej_private = private_;
                   ej_omit_from_logs = omit_from_logs })
        | false, Some bytes -> Some (Body_raw bytes)
        | _, None -> None
      in
      Ok
        { req with
          rq_headers = wire.wb_headers; rq_body = body;
          rq_compression = Compression_none }

(* request_body_for_trace (transport.rs trace_request). *)
let request_body_for_trace req =
  match req.rq_body with
  | Some (Body_json value) -> json_value_canonical_string value
  | Some (Body_encoded_json body) -> encoded_json_trace_bytes body
  | Some (Body_raw raw) ->
      Printf.sprintf "<raw body: %d bytes>" (String.length raw)
  | None -> ""

(* Method::from_bytes(...).unwrap_or(GET): an unparseable method
   token silently becomes GET in ReqwestTransport::send.  Valid
   tokens are RFC 9110 tchar sequences. *)
let method_of_bytes_or_get method_ =
  let is_tchar c =
    (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
    || (c >= '0' && c <= '9')
    || String.contains "!#$%&'*+-.^_`|~" c
  in
  if method_ <> "" && String.for_all is_tchar method_ then method_
  else "GET"

(* ---------- TransportError projection (error.rs) ---------- *)

let transport_error_retry_after = function
  | I.Transport_http { retry_after_secs; _ } -> retry_after_secs
  | _ -> None

let stream_error_to_string = function
  | `Stream message -> "stream failed: " ^ message
  | `Timeout -> "timeout"

(* map_error: policy first, then connect, then timeout, else
   network with the Display string; URL stripped before all. *)
type http_error_fact = {
  he_policy : I.network_policy_denied option;
  he_is_connect : bool;
  he_is_timeout : bool;
  he_display : string;
  he_url : string option;
}

(* without_url: reqwest error Display embeds the request URL
   ("error sending request for url (<url>): ..."); stripping
   removes that whole clause and any bare URL occurrence, so
   a secret in the query never reaches a transport error. *)
let http_error_display_without_url fact =
  match fact.he_url with
  | None -> fact.he_display
  | Some url ->
      let remove_all haystack needle =
        let n = String.length haystack and m = String.length needle in
        if m = 0 then haystack
        else begin
          let buf = Buffer.create n in
          let rec go i =
            if i + m <= n && String.sub haystack i m = needle then
              go (i + m)
            else if i < n then begin
              Buffer.add_char buf haystack.[i];
              go (i + 1)
            end
          in
          go 0;
          Buffer.contents buf
        end
      in
      fact.he_display
      |> (fun text -> remove_all text (" for url (" ^ url ^ ")"))
      |> fun text -> remove_all text url

let map_http_error fact : I.transport_error =
  match fact.he_policy with
  | Some denied -> I.Transport_policy denied
  | None ->
      if fact.he_is_connect then
        I.Transport_connection (http_error_display_without_url fact)
      else if fact.he_is_timeout then I.Transport_timeout
      else I.Transport_network (http_error_display_without_url fact)

(* map_route_aware_error variant mapping, verbatim. *)
type route_aware_error =
  | Ra_policy of I.network_policy_denied
  | Ra_request of http_error_fact
  | Ra_timeout
  | Ra_route of string (* BuildRouteAwareHttpClientError Display *)
  | Ra_build of string
  | Ra_unsupported_redirect_scheme of string
  | Ra_too_many_redirects

let route_aware_error_display = function
  | Ra_unsupported_redirect_scheme scheme ->
      Printf.sprintf "unsupported redirect scheme: %s" scheme
  | Ra_too_many_redirects -> "too many redirects"
  | Ra_build message -> message
  | Ra_route message -> message
  | Ra_timeout -> "timeout"
  | Ra_policy denied -> I.network_policy_denied_message denied
  | Ra_request fact -> fact.he_display

let map_route_aware_error = function
  | Ra_policy denied -> I.Transport_policy denied
  | Ra_request fact -> map_http_error fact
  | Ra_timeout -> I.Transport_timeout
  | Ra_route message -> I.Transport_build message
  | Ra_build message -> I.Transport_build message
  | (Ra_unsupported_redirect_scheme _ | Ra_too_many_redirects) as e ->
      I.Transport_network (route_aware_error_display e)

(* ---------- bounded response body ---------- *)

type bounded_stream_state = { bs_max_bytes : int; bs_remaining : int }

(* bounded_response_stream entry: declared content-length over
   the limit rejects before any chunk is read. *)
let bounded_stream_open ~content_length ~max_bytes =
  match content_length with
  | Some length when length > max_bytes ->
      Error (I.Transport_response_too_large { max_bytes })
  | _ -> Ok { bs_max_bytes = max_bytes; bs_remaining = max_bytes }

(* One chunk step: a chunk larger than the remaining budget is
   dropped whole and the stream errors (no partial yield);
   exactly-remaining is accepted and leaves zero. *)
let bounded_stream_chunk state chunk =
  let len = String.length chunk in
  if len <= state.bs_remaining then
    Ok (chunk, { state with bs_remaining = state.bs_remaining - len })
  else
    Error
      (I.Transport_response_too_large { max_bytes = state.bs_max_bytes })

(* bounded_response_bytes over an injected chunk list: first
   error (transport or too-large) wins, bytes concatenate. *)
let bounded_response_bytes ~content_length ~max_bytes chunks =
  match bounded_stream_open ~content_length ~max_bytes with
  | Error e -> Error e
  | Ok state ->
      let rec go state acc = function
        | [] -> Ok (String.concat "" (List.rev acc))
        | Error e :: _ -> Error e
        | Ok chunk :: rest -> (
            match bounded_stream_chunk state chunk with
            | Ok (chunk, state) -> go state (chunk :: acc) rest
            | Error e -> Error e)
      in
      go state [] chunks

(* ---------- execute / stream outcome classification ---------- *)

type transport_response_fact = {
  tr_status : int;
  tr_headers : header_map;
  tr_content_length : int option;
}

let status_is_success status = status >= 200 && status <= 299

(* Lossy UTF-8 for error bodies in execute(): String::from_utf8
   .ok() -- invalid UTF-8 yields None, NOT replacement chars.
   (stream() differs: reqwest text() replaces; see below.) *)
let utf8_valid s =
  let n = String.length s in
  let rec go i =
    if i >= n then true
    else
      let c = Char.code s.[i] in
      if c < 0x80 then go (i + 1)
      else
        let len, min_cp, init =
          if c >= 0xc2 && c <= 0xdf then (2, 0x80, c land 0x1f)
          else if c >= 0xe0 && c <= 0xef then (3, 0x800, c land 0x0f)
          else if c >= 0xf0 && c <= 0xf4 then (4, 0x10000, c land 0x07)
          else (0, 0, 0)
        in
        if len = 0 || i + len > n then false
        else
          let cp = ref init and ok = ref true in
          for j = 1 to len - 1 do
            let cc = Char.code s.[i + j] in
            if cc land 0xc0 <> 0x80 then ok := false
            else cp := (!cp lsl 6) lor (cc land 0x3f)
          done;
          !ok && !cp >= min_cp && !cp <= 0x10ffff
          && not (!cp >= 0xd800 && !cp <= 0xdfff)
          && go (i + len)
  in
  go 0

let utf8_lossy s =
  if utf8_valid s then s
  else
    (* replacement-char decoding, one U+FFFD per invalid byte
       run approximation of String::from_utf8_lossy *)
    let buf = Buffer.create (String.length s) in
    let n = String.length s in
    let i = ref 0 in
    while !i < n do
      let c = Char.code s.[!i] in
      let len =
        if c < 0x80 then 1
        else if c >= 0xc2 && c <= 0xdf then 2
        else if c >= 0xe0 && c <= 0xef then 3
        else if c >= 0xf0 && c <= 0xf4 then 4
        else 0
      in
      if len > 0 && !i + len <= n
         && utf8_valid (String.sub s !i len)
      then begin
        Buffer.add_string buf (String.sub s !i len);
        i := !i + len
      end
      else begin
        Buffer.add_string buf "\xef\xbf\xbd";
        incr i
      end
    done;
    Buffer.contents buf

(* execute(): body is read (bounded if a limit is set) BEFORE
   the status branch, so a bounded-read failure on a success
   response propagates, while on an error response:
   ResponseTooLarge/Policy propagate, other bounded failures
   collapse to body=None (status preserved), and unbounded
   failures propagate.  Retry-After is captured from headers
   regardless. *)
type execute_outcome =
  | Execute_ok of { status : int; headers : header_map; body : string }
  | Execute_error of I.transport_error

let transport_execute_outcome ~url ~now ~limit fact body_result =
  let retry_after = I.retry_after_of_headers ~now fact.tr_headers in
  if status_is_success fact.tr_status then
    match body_result with
    | Ok body ->
        Execute_ok
          { status = fact.tr_status; headers = fact.tr_headers; body }
    | Error e -> Execute_error e
  else
    let body =
      match body_result with
      | Ok bytes -> if utf8_valid bytes then Some bytes else None
      | Error (I.Transport_response_too_large _ as e) ->
          (* propagate: signalled via a sentinel branch below *)
          raise (Failure (I.transport_error_message e))
      | Error (I.Transport_policy _ as e) ->
          raise (Failure (I.transport_error_message e))
      | Error _ when limit <> None -> None
      | Error e -> raise (Failure (I.transport_error_message e))
    in
    Execute_error
      (I.Transport_http
         { status = fact.tr_status; url = Some url;
           headers = Some fact.tr_headers; body;
           retry_after_secs = retry_after })

(* The raising form above mirrors upstream's early returns;
   this total form is what callers should use. *)
let transport_execute ~url ~now ~limit fact body_result =
  try Ok (transport_execute_outcome ~url ~now ~limit fact body_result)
  with Failure _ -> (
    match body_result with
    | Error e -> Ok (Execute_error e)
    | Ok _ -> Error "unreachable execute classification")

(* stream_with_deadline error-body rules differ from execute:
   bounded path decodes with reqwest text() semantics (lossy,
   BOM/charset handled by the injected decoder) only AFTER the
   limit passes; ResponseTooLarge/Policy propagate, any other
   bounded failure -> body None; unbounded path: Policy
   propagates, everything else (incl. timeout of the error-body
   read under the deadline) collapses to body None. *)
type stream_open_outcome =
  | Stream_open_ok of { status : int; headers : header_map }
  | Stream_open_error of I.transport_error

let transport_stream_error_outcome ~url ~now ~limit fact
    ~decode_text body_result =
  let retry_after = I.retry_after_of_headers ~now fact.tr_headers in
  let http_error body =
    Stream_open_error
      (I.Transport_http
         { status = fact.tr_status; url = Some url;
           headers = Some fact.tr_headers; body;
           retry_after_secs = retry_after })
  in
  match (limit, body_result) with
  | Some _, Ok bytes -> http_error (Some (decode_text bytes))
  | Some _, Error (I.Transport_response_too_large _ as e) ->
      Stream_open_error e
  | Some _, Error (I.Transport_policy _ as e) -> Stream_open_error e
  | Some _, Error _ -> http_error None
  | None, Ok text -> http_error (Some text)
  | None, Error (I.Transport_policy _ as e) -> Stream_open_error e
  | None, Error _ -> http_error None

(* before_deadline: None deadline is identity; an elapsed
   deadline is TransportError::Timeout and the operation's own
   result is discarded. *)
let before_deadline ~deadline ~now result =
  match deadline with
  | None -> result
  | Some deadline ->
      if now >= deadline then Error I.Transport_timeout else result

(* RetryAfter capture (retry_after.rs): delay-seconds must be
   all digits (u64 parse; overflow -> None), otherwise an HTTP
   date; past dates are zero; the deadline is receipt+delay
   and remaining saturates at zero.  Date parsing reuses the
   injection IMF-fixdate engine; httpdate also accepts
   RFC 850 / asctime forms, registered here as accepted
   spellings with the same epoch computation. *)
let retry_after_deadline ~now_wall ~now_mono value =
  match I.retry_after_delay_secs ~now:now_wall value with
  | Some delay -> Some (now_mono +. delay)
  | None -> None

let retry_after_remaining ~deadline ~now_mono =
  max 0.0 (deadline -. now_mono)

let http_date_formats_accepted =
  [ "IMF-fixdate"; "RFC 850"; "asctime" ]

(* ---------- redirect本体 (route_aware_redirect.rs) ---------- *)

let max_redirects = 10

let is_redirect_status status =
  List.mem status [ 301; 302; 303; 307; 308 ]

type redirect_decision =
  | Redirect_follow of {
      method_ : string;
      drop_body : bool;
      remove_headers : string list;
    }
  | Redirect_not_redirect

(* redirect_request: 301/302 rewrite only POST->GET (dropping
   body); 303 rewrites everything except HEAD and always drops
   body; 307/308 preserve method+body and REQUIRE a replayable
   request (None upstream when the body cannot replay). *)
let redirect_request_decision ~status ~method_ =
  let method_u = String.uppercase_ascii method_ in
  match status with
  | 301 | 302 ->
      if method_u = "POST" then
        Redirect_follow
          { method_ = "GET"; drop_body = true;
            remove_headers =
              [ "content-type"; "content-length"; "content-encoding";
                "transfer-encoding" ] }
      else
        Redirect_follow
          { method_ = method_u; drop_body = false; remove_headers = [] }
  | 303 ->
      Redirect_follow
        { method_ = (if method_u = "HEAD" then "HEAD" else "GET");
          drop_body = true;
          remove_headers =
            [ "content-type"; "content-length"; "content-encoding";
              "transfer-encoding" ] }
  | 307 | 308 ->
      Redirect_follow
        { method_ = method_u; drop_body = false; remove_headers = [] }
  | _ -> Redirect_not_redirect

let redirect_requires_replay ~status ~method_ =
  match redirect_request_decision ~status ~method_ with
  | Redirect_follow { drop_body; _ } -> not drop_body
  | Redirect_not_redirect -> false

(* Origin comparison for sensitive-header stripping: scheme +
   host + port-or-known-default.  URLs arrive parsed as facts
   (the WHATWG parser lives in Codex_config_model_provider). *)
type url_fact = {
  uf_scheme : string;
  uf_host : string;
  uf_port : int option;
  uf_username : string;
  uf_password : string option;
  uf_path : string;
  uf_query : string option;
  uf_fragment : string option;
}

let known_default_port = function
  | "http" | "ws" -> Some 80
  | "https" | "wss" -> Some 443
  | "ftp" -> Some 21
  | _ -> None

let port_or_known_default url =
  match url.uf_port with
  | Some p -> Some p
  | None -> known_default_port (lowercase url.uf_scheme)

let same_origin a b =
  lowercase a.uf_scheme = lowercase b.uf_scheme
  && lowercase a.uf_host = lowercase b.uf_host
  && port_or_known_default a = port_or_known_default b

let sensitive_redirect_headers =
  [ "authorization"; "cookie"; "proxy-authorization";
    "www-authenticate"; "cookie2" ]

(* remove_sensitive_headers: cross-origin only; with protection
   on, every header carrying a sensitive-marked value also goes
   (names supplied as facts). *)
let remove_sensitive_headers ~protect ~sensitive_names headers previous
    next =
  if same_origin previous next then headers
  else
    let headers =
      List.fold_left header_remove headers sensitive_redirect_headers
    in
    if protect then List.fold_left header_remove headers sensitive_names
    else headers

(* insert_referer: always removes the old Referer; https->http
   downgrade inserts nothing; userinfo/fragment stripped;
   cross-origin collapses to origin root (path /, no query). *)
let referer_value previous next =
  if lowercase next.uf_scheme = "http"
     && lowercase previous.uf_scheme = "https"
  then None
  else
    let path, query =
      if same_origin previous next then (previous.uf_path, previous.uf_query)
      else ("/", None)
    in
    let port =
      match previous.uf_port with
      | Some p -> Printf.sprintf ":%d" p
      | None -> ""
    in
    Some
      (Printf.sprintf "%s://%s%s%s%s" (lowercase previous.uf_scheme)
         previous.uf_host port path
         (match query with Some q -> "?" ^ q | None -> ""))

let insert_referer headers previous next =
  let headers = header_remove headers "referer" in
  match referer_value previous next with
  | Some value -> header_insert headers "referer" value
  | None -> headers

(* prevent_body_redirects (request_draft.rs): a private body
   must not be replayed to a redirect target; modelled as the
   redirect policy the fixed client installs. *)
type body_redirect_policy = Follow_redirects | Prevent_body_redirects

let body_redirect_policy ~private_body =
  if private_body then Prevent_body_redirects else Follow_redirects

(* ================= macOS PAC本体 (outbound_proxy/macos.rs) =================
   CFNetwork facts: each proxy dictionary arrives typed; the
   decision order/accumulation below is upstream's. *)

let macos_pac_execution_timeout_secs = 5.0
let macos_pac_runloop_slice_ms = 50
let macos_dynamic_store_name = "Codex"

type macos_proxy_entry =
  | Mac_none
  | Mac_http of { host : string option; port : int option }
  | Mac_https of { host : string option; port : int option }
  | Mac_socks
  | Mac_pac_url of string option (* kCFProxyAutoConfigurationURLKey *)
  | Mac_pac_script of string option
  | Mac_unknown_type of string option (* incl. missing type key *)

type proxy_entry_decision =
  | Entry_direct
  | Entry_proxy of string
  | Entry_unsupported_scheme
  | Entry_unavailable

let bracket_ipv6_host host =
  if contains_sub host ":" && not (starts_with host "[") then
    "[" ^ host ^ "]"
  else host

(* concrete_proxy_entry: empty/missing host is Unavailable (not
   Direct); port only when > 0 (a CFNumber that does not fit
   i32 arrives as None upstream). *)
let macos_concrete_proxy_entry ~scheme host port =
  match host with
  | None -> Entry_unavailable
  | Some "" -> Entry_unavailable
  | Some host ->
      let host = bracket_ipv6_host host in
      Entry_proxy
        (match port with
         | Some port when port > 0 ->
             Printf.sprintf "%s://%s:%d" scheme host port
         | _ -> Printf.sprintf "%s://%s" scheme host)

(* proxy_array_decision: first Direct/Proxy wins (failover
   order is NOT retried later); unsupported/unavailable are
   remembered; unsupported outranks unavailable; an empty or
   all-unrecognized-with-no-flags array is Direct.  [decide]
   resolves one entry (PAC entries recurse through here). *)
let macos_proxy_array_decision decide entries =
  let rec go saw_unsupported saw_unavailable = function
    | [] ->
        if saw_unsupported then
          L.System_unavailable L.Unsupported_proxy_scheme
        else if saw_unavailable then
          L.System_unavailable L.Proxy_resolution_unavailable
        else L.System_direct
    | entry :: rest -> (
        match decide entry with
        | Entry_direct -> L.System_direct
        | Entry_proxy url -> L.System_proxy url
        | Entry_unsupported_scheme -> go true saw_unavailable rest
        | Entry_unavailable -> go saw_unsupported true rest)
  in
  go false false entries

(* pac_decision: execution failure classes collapse --
   UnsupportedScheme stays unsupported, every other failure is
   Unavailable; a successful PAC array re-enters the array
   decision and its Unavailable class likewise collapses
   except UnsupportedScheme. *)
let macos_pac_decision ~decide result =
  match result with
  | Error L.Unsupported_proxy_scheme -> Entry_unsupported_scheme
  | Error _ -> Entry_unavailable
  | Ok entries -> (
      match macos_proxy_array_decision decide entries with
      | L.System_direct -> Entry_direct
      | L.System_proxy url -> Entry_proxy url
      | L.System_unavailable L.Unsupported_proxy_scheme ->
          Entry_unsupported_scheme
      | L.System_unavailable _ -> Entry_unavailable)

(* proxy_entry_decision with injected PAC execution.
   kCFProxyTypeHTTPS is a tunneling proxy: scheme becomes
   http, NOT https (no TLS-to-proxy).  SOCKS is unsupported.
   Missing PAC URL/script values are Unavailable. *)
let rec macos_proxy_entry_decision ~execute_pac_url
    ~execute_pac_script entry =
  let decide e =
    macos_proxy_entry_decision ~execute_pac_url ~execute_pac_script e
  in
  match entry with
  | Mac_none -> Entry_direct
  | Mac_http { host; port } ->
      macos_concrete_proxy_entry ~scheme:"http" host port
  | Mac_https { host; port } ->
      macos_concrete_proxy_entry ~scheme:"http" host port
  | Mac_socks -> Entry_unsupported_scheme
  | Mac_pac_url None -> Entry_unavailable
  | Mac_pac_url (Some url) ->
      macos_pac_decision ~decide (execute_pac_url url)
  | Mac_pac_script None -> Entry_unavailable
  | Mac_pac_script (Some script) ->
      macos_pac_decision ~decide (execute_pac_script script)
  | Mac_unknown_type _ -> Entry_unavailable

(* resolve(): unparseable target URL -> InvalidProxyConfig;
   missing settings or null proxy array ->
   ProxyResolutionUnavailable.  Note the asymmetry: a bad URL
   is a config error, missing OS state is unavailable (env
   fallback then applies in the shared resolver). *)
let macos_resolve ~target_url_valid ~settings_present ~proxies
    ~execute_pac_url ~execute_pac_script =
  if not target_url_valid then
    L.System_unavailable L.Invalid_proxy_config
  else if not settings_present then
    L.System_unavailable L.Proxy_resolution_unavailable
  else
    match proxies with
    | None -> L.System_unavailable L.Proxy_resolution_unavailable
    | Some entries ->
        macos_proxy_array_decision
          (macos_proxy_entry_decision ~execute_pac_url
             ~execute_pac_script)
          entries

(* configuration(): privacy-safe classification; first
   recognized entry wins, unrecognized entries are skipped
   (find_map), SOCKS is unrecognized here; nothing recognized
   -> Unavailable.  PAC is never executed. *)
type macos_system_proxy_configuration =
  | Mac_config_automatic
  | Mac_config_manual
  | Mac_config_direct
  | Mac_config_unavailable

let macos_configuration_of_entries entries =
  let rec go = function
    | [] -> Mac_config_unavailable
    | (Mac_pac_url _ | Mac_pac_script _) :: _ -> Mac_config_automatic
    | (Mac_http _ | Mac_https _) :: _ -> Mac_config_manual
    | Mac_none :: _ -> Mac_config_direct
    | (Mac_socks | Mac_unknown_type _) :: rest -> go rest
  in
  go entries

let macos_configuration ~target_url_valid ~settings_present ~proxies =
  if (not target_url_valid) || not settings_present then
    Mac_config_unavailable
  else
    match proxies with
    | None -> Mac_config_unavailable
    | Some entries -> macos_configuration_of_entries entries

(* configuration(request_url): the destination is parsed as a
   CFURL first -- a string with spaces or controls is not a
   valid destination and the answer is Unavailable before
   any settings are read. *)
let macos_target_url_valid url =
  url <> ""
  && not (String.exists (fun c -> c <= ' ' || c = '\x7f') url)

let macos_configuration_for_url ~settings_present ~proxies url =
  macos_configuration
    ~target_url_valid:(macos_target_url_valid url) ~settings_present
    ~proxies

(* manual_proxies_disabled: reqwest's matcher consults only
   HTTPEnable/HTTPSEnable; disabled iff neither equals 1
   (missing/non-number counts as not-1); no settings -> None. *)
let macos_manual_proxies_disabled ~http_enable ~https_enable =
  match (http_enable, https_enable) with
  | None, None -> None
  | _ -> Some (http_enable <> Some 1 && https_enable <> Some 1)

(* PAC run-loop state machine (execute_pac): null source ->
   ProxyResolutionUnavailable immediately; callback with error
   or null proxies -> ProxyResolutionUnavailable; callback
   success -> array; 5s without callback -> source invalidated
   and ConnectTimeout.  The callback stops the run loop, so a
   late second callback cannot overwrite the first result. *)
type pac_run_state =
  | Pac_pending of { started_at : float }
  | Pac_done of (macos_proxy_entry list, L.route_failure_class) result
  | Pac_source_null

let pac_run_start ~source_created ~now =
  if source_created then Pac_pending { started_at = now }
  else Pac_source_null

let pac_run_callback state ~error_present ~proxies =
  match state with
  | Pac_pending _ ->
      Pac_done
        (if error_present || proxies = None then
           Error L.Proxy_resolution_unavailable
         else Ok (Option.value proxies ~default:[]))
  | (Pac_done _ | Pac_source_null) as state -> state

let pac_run_poll state ~now =
  match state with
  | Pac_source_null -> Some (Error L.Proxy_resolution_unavailable)
  | Pac_done result -> Some result
  | Pac_pending { started_at } ->
      if now -. started_at >= macos_pac_execution_timeout_secs then
        Some (Error L.Connect_timeout)
      else None

let pac_run_needs_invalidate state ~now =
  match state with
  | Pac_pending { started_at } ->
      now -. started_at >= macos_pac_execution_timeout_secs
  | _ -> false

(* cf_url_value: a CFURL value passes through; a CFString is
   re-parsed as a URL and may fail; anything else is None. *)
type cf_value_fact =
  | Cf_url of string
  | Cf_string of string
  | Cf_number of int
  | Cf_other

let cf_url_of_value ~parse_url = function
  | Cf_url url -> Some url
  | Cf_string s -> parse_url s
  | Cf_number _ | Cf_other -> None

let cf_i32_of_value = function Cf_number n -> Some n | _ -> None
let cf_string_of_value = function Cf_string s -> Some s | _ -> None

(* ================= Windows WinHTTP本体 =================
   outbound_proxy/windows.rs.  WinHTTP constants are the
   documented Win32 values windows-sys re-exports. *)

let winhttp_access_type_no_proxy = 1
let winhttp_access_type_named_proxy = 3
let winhttp_autoproxy_auto_detect = 0x00000001
let winhttp_autoproxy_config_url = 0x00000002
let winhttp_auto_detect_type_dhcp = 0x00000001
let winhttp_auto_detect_type_dns_a = 0x00000002
let error_file_not_found = 2

(* ERROR_WINHTTP_* (winhttp.h): *)
let winhttp_error_codes =
  [
    ("ERROR_WINHTTP_TIMEOUT", 12002);
    ("ERROR_WINHTTP_INTERNAL_ERROR", 12004);
    ("ERROR_WINHTTP_INVALID_URL", 12005);
    ("ERROR_WINHTTP_UNRECOGNIZED_SCHEME", 12006);
    ("ERROR_WINHTTP_NAME_NOT_RESOLVED", 12007);
    ("ERROR_WINHTTP_INVALID_OPTION", 12009);
    ("ERROR_WINHTTP_LOGIN_FAILURE", 12015);
    ("ERROR_WINHTTP_CANNOT_CONNECT", 12029);
    ("ERROR_WINHTTP_CONNECTION_ERROR", 12030);
    ("ERROR_WINHTTP_SECURE_FAILURE", 12175);
    ("ERROR_WINHTTP_SECURE_INVALID_CA", 12185);
    ("ERROR_WINHTTP_SECURE_INVALID_CERT", 12186);
    ("ERROR_WINHTTP_SECURE_CERT_REVOKED", 12187);
    ("ERROR_WINHTTP_AUTODETECTION_FAILED", 12180);
    ("ERROR_WINHTTP_BAD_AUTO_PROXY_SCRIPT", 12166);
    ("ERROR_WINHTTP_UNABLE_TO_DOWNLOAD_SCRIPT", 12167);
    ("ERROR_WINHTTP_UNHANDLED_SCRIPT_TYPE", 12168);
    ("ERROR_WINHTTP_SCRIPT_EXECUTION_ERROR", 12177);
    ("ERROR_WINHTTP_SECURE_CERT_CN_INVALID", 12181);
    ("ERROR_WINHTTP_SECURE_CERT_DATE_INVALID", 12182);
    ("ERROR_WINHTTP_SECURE_CERT_REV_FAILED", 12183);
    ("ERROR_WINHTTP_SECURE_CERT_WRONG_USAGE", 12184);
    ("ERROR_WINHTTP_SECURE_CHANNEL_ERROR", 12178);
  ]

let winhttp_error_code name = List.assoc_opt name winhttp_error_codes

(* classify_winhttp_error, verbatim arms; the default arm is
   ResolverError (not Unavailable). *)
let classify_winhttp_error code =
  let is names =
    List.exists (fun name -> winhttp_error_code name = Some code) names
  in
  if is [ "ERROR_WINHTTP_TIMEOUT" ] then L.Connect_timeout
  else if is [ "ERROR_WINHTTP_LOGIN_FAILURE" ] then
    L.Proxy_authentication_required
  else if
    is
      [ "ERROR_WINHTTP_AUTODETECTION_FAILED";
        "ERROR_WINHTTP_BAD_AUTO_PROXY_SCRIPT";
        "ERROR_WINHTTP_SCRIPT_EXECUTION_ERROR";
        "ERROR_WINHTTP_UNABLE_TO_DOWNLOAD_SCRIPT";
        "ERROR_WINHTTP_UNHANDLED_SCRIPT_TYPE" ]
  then L.Proxy_resolution_unavailable
  else if
    is
      [ "ERROR_WINHTTP_SECURE_CERT_CN_INVALID";
        "ERROR_WINHTTP_SECURE_CERT_DATE_INVALID";
        "ERROR_WINHTTP_SECURE_CERT_REVOKED";
        "ERROR_WINHTTP_SECURE_CERT_REV_FAILED";
        "ERROR_WINHTTP_SECURE_CERT_WRONG_USAGE";
        "ERROR_WINHTTP_SECURE_CHANNEL_ERROR";
        "ERROR_WINHTTP_SECURE_FAILURE";
        "ERROR_WINHTTP_SECURE_INVALID_CA";
        "ERROR_WINHTTP_SECURE_INVALID_CERT" ]
  then L.Tls_error
  else if
    is [ "ERROR_WINHTTP_INVALID_URL"; "ERROR_WINHTTP_UNRECOGNIZED_SCHEME" ]
  then L.Invalid_proxy_config
  else L.Resolver_error

type ie_proxy_config = {
  ie_auto_detect : bool;
  ie_auto_config_url : string option;
  ie_static_proxy : string option;
  ie_proxy_bypass : string option;
}

let ie_proxy_config_default =
  { ie_auto_detect = false; ie_auto_config_url = None;
    ie_static_proxy = None; ie_proxy_bypass = None }

(* current_user_ie_proxy_config: ERROR_FILE_NOT_FOUND means no
   IE settings exist and WinHTTP falls back to WPAD, so
   auto_detect is forced true with everything else empty;
   other errors classify.  Empty wide strings become None
   (GlobalWideString::into_string). *)
let ie_config_of_raw ~ok ~last_error ~auto_detect ~auto_config_url
    ~static_proxy ~proxy_bypass =
  if not ok then
    if last_error = error_file_not_found then
      Ok { ie_proxy_config_default with ie_auto_detect = true }
    else Error (classify_winhttp_error last_error)
  else
    let non_empty = function Some "" -> None | v -> v in
    Ok
      { ie_auto_detect = auto_detect;
        ie_auto_config_url = non_empty auto_config_url;
        ie_static_proxy = non_empty static_proxy;
        ie_proxy_bypass = non_empty proxy_bypass }

(* WINHTTP_AUTOPROXY_OPTIONS shapes: explicit PAC URL sets
   fAutoLogonIfChallenged=TRUE; WPAD auto-detect sets FALSE and
   DHCP|DNS_A.  Reserved fields are zero/null in both. *)
type winhttp_autoproxy_options = {
  wa_flags : int;
  wa_auto_detect_flags : int;
  wa_auto_config_url : string option;
  wa_auto_logon_if_challenged : bool;
}

let winhttp_options_for_pac_url pac_url =
  { wa_flags = winhttp_autoproxy_config_url; wa_auto_detect_flags = 0;
    wa_auto_config_url = Some pac_url;
    wa_auto_logon_if_challenged = true }

let winhttp_options_for_auto_detect =
  { wa_flags = winhttp_autoproxy_auto_detect;
    wa_auto_detect_flags =
      winhttp_auto_detect_type_dhcp lor winhttp_auto_detect_type_dns_a;
    wa_auto_config_url = None; wa_auto_logon_if_challenged = false }

(* WinHttpOpen agent/access: "Codex", NO_PROXY access type so
   the session itself never proxies the PAC fetch. *)
let winhttp_session_agent = "Codex"
let winhttp_session_access_type = winhttp_access_type_no_proxy

type winhttp_proxy_info = {
  wp_access_type : int;
  wp_proxy : string option;
  wp_proxy_bypass : string option;
}

(* resolve_with_winhttp_options outcome: session-open failure
   and GetProxyForUrl failure both classify GetLastError;
   NO_PROXY -> Direct; NAMED_PROXY with a proxy string goes to
   the shared proxy-list parser; any other access type, or a
   named proxy with no string, is ProxyResolutionUnavailable.
   The returned bypass string is deliberately ignored here. *)
let winhttp_options_decision ~origin result =
  match result with
  | Error last_error ->
      L.System_unavailable (classify_winhttp_error last_error)
  | Ok info ->
      if info.wp_access_type = winhttp_access_type_no_proxy then
        L.System_direct
      else if info.wp_access_type <> winhttp_access_type_named_proxy
      then L.System_unavailable L.Proxy_resolution_unavailable
      else
        match info.wp_proxy with
        | None -> L.System_unavailable L.Proxy_resolution_unavailable
        | Some proxy -> (
            match
              L.parse_proxy_list proxy ~target_scheme:origin.L.scheme
            with
            | L.Parsed_direct -> L.System_direct
            | L.Parsed_proxy url -> L.System_proxy url
            | L.Parsed_unsupported_scheme ->
                L.System_unavailable L.Unsupported_proxy_scheme
            | L.Parsed_unavailable ->
                L.System_unavailable L.Proxy_resolution_unavailable)

(* proxy_bypass_matches_origin: split on ';' ',' or any
   whitespace, trim, drop empties; "<local>" (any case) matches
   hosts without a dot; other entries reuse NO_PROXY matching. *)
let proxy_bypass_matches_origin bypass (origin : L.request_origin) =
  let entries =
    let buf = Buffer.create 32 in
    let acc = ref [] in
    let flush () =
      let entry = trim (Buffer.contents buf) in
      Buffer.clear buf;
      if entry <> "" then acc := entry :: !acc
    in
    String.iter
      (fun c ->
        if c = ';' || c = ',' || c = ' ' || c = '\t' || c = '\n'
           || c = '\r'
        then flush ()
        else Buffer.add_char buf c)
      bypass;
    flush ();
    List.rev !acc
  in
  List.exists
    (fun entry ->
      if lowercase entry = "<local>" then
        not (contains_sub origin.L.host ".")
      else L.no_proxy_matches_origin entry origin)
    entries

(* resolve() order: IE config error short-circuits; PAC URL is
   tried first and only an Unavailable result falls through;
   then WPAD auto-detect, same fall-through; then the static
   proxy (bypass -> Direct); if auto-config/auto-detect were
   configured but both failed, Unavailable; otherwise Direct.
   Note: a PAC/WPAD Direct or Proxy result is final even when
   a static proxy also exists. *)
let winhttp_resolve_order ~origin ~ie_config ~resolve_pac_url
    ~resolve_auto_detect =
  match ie_config with
  | Error failure -> L.System_unavailable failure
  | Ok config -> (
      let after_pac () =
        if config.ie_auto_detect then
          match resolve_auto_detect () with
          | L.System_unavailable _ -> None
          | decision -> Some decision
        else None
      in
      let automatic =
        match config.ie_auto_config_url with
        | Some pac_url -> (
            match resolve_pac_url pac_url with
            | L.System_unavailable _ -> after_pac ()
            | decision -> Some decision)
        | None -> after_pac ()
      in
      match automatic with
      | Some decision -> decision
      | None -> (
          match config.ie_static_proxy with
          | Some proxy ->
              if
                match config.ie_proxy_bypass with
                | Some bypass ->
                    proxy_bypass_matches_origin bypass origin
                | None -> false
              then L.System_direct
              else
                winhttp_options_decision ~origin
                  (Ok
                     { wp_access_type = winhttp_access_type_named_proxy;
                       wp_proxy = Some proxy; wp_proxy_bypass = None })
          | None ->
              if config.ie_auto_config_url <> None
                 || config.ie_auto_detect
              then
                L.System_unavailable L.Proxy_resolution_unavailable
              else L.System_direct))

(* wide_null: UTF-16 code units + terminating 0.  Surrogate
   pairs for astral code points; input is a Rust &str so it is
   valid UTF-8 (invalid sequences cannot occur upstream). *)
let utf8_decode_all s =
  let n = String.length s in
  let rec go i acc =
    if i >= n then List.rev acc
    else
      let c = Char.code s.[i] in
      if c < 0x80 then go (i + 1) (c :: acc)
      else
        let len =
          if c >= 0xc0 && c <= 0xdf then 2
          else if c >= 0xe0 && c <= 0xef then 3
          else 4
        in
        let cp = ref (c land (0x7f lsr len)) in
        for j = 1 to len - 1 do
          if i + j < n then
            cp := (!cp lsl 6) lor (Char.code s.[i + j] land 0x3f)
        done;
        go (i + len) (!cp :: acc)
  in
  go 0 []

let wide_null s =
  let units =
    List.concat_map
      (fun cp ->
        if cp < 0x10000 then [ cp ]
        else
          let v = cp - 0x10000 in
          [ 0xd800 + (v lsr 10); 0xdc00 + (v land 0x3ff) ])
      (utf8_decode_all s)
  in
  units @ [ 0 ]

(* String::from_utf16_lossy: unpaired surrogates become U+FFFD,
   one per unpaired unit. *)
let utf16_lossy_to_utf8 units =
  let buf = Buffer.create 64 in
  let add_cp cp =
    if cp < 0x80 then Buffer.add_char buf (Char.chr cp)
    else if cp < 0x800 then begin
      Buffer.add_char buf (Char.chr (0xc0 lor (cp lsr 6)));
      Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3f)))
    end
    else if cp < 0x10000 then begin
      Buffer.add_char buf (Char.chr (0xe0 lor (cp lsr 12)));
      Buffer.add_char buf (Char.chr (0x80 lor ((cp lsr 6) land 0x3f)));
      Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3f)))
    end
    else begin
      Buffer.add_char buf (Char.chr (0xf0 lor (cp lsr 18)));
      Buffer.add_char buf (Char.chr (0x80 lor ((cp lsr 12) land 0x3f)));
      Buffer.add_char buf (Char.chr (0x80 lor ((cp lsr 6) land 0x3f)));
      Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3f)))
    end
  in
  let rec go = function
    | [] -> ()
    | hi :: lo :: rest
      when hi >= 0xd800 && hi <= 0xdbff && lo >= 0xdc00
           && lo <= 0xdfff ->
        add_cp (0x10000 + ((hi - 0xd800) lsl 10) + (lo - 0xdc00));
        go rest
    | unit :: rest ->
        if unit >= 0xd800 && unit <= 0xdfff then add_cp 0xfffd
        else add_cp unit;
        go rest
  in
  go units;
  Buffer.contents buf

(* GlobalWideString::into_string over injected units: null ->
   None, empty -> None, else lossy decode. *)
let global_wide_string_into_string = function
  | None -> None
  | Some [] -> None
  | Some units ->
      let s = utf16_lossy_to_utf8 units in
      if s = "" then None else Some s

(* ================= serde_json scanner corners =================
   Round 9 carried the message table + structural scanner.
   This section carries the corners that scanner collapsed:
   number classification/range, invalid UTF-8, BOM, ident and
   string edge spellings, container-depth accounting, and
   serde_json::Value construction semantics (duplicate keys,
   key ordering, number rendering).  Error codes/messages are
   round 9's table; offsets are byte indices, display columns
   are byte-based (L.serde_json_position). *)

type serde_input_mode = From_str | From_slice

type serde_number_kind =
  | Number_i64 of int64
  | Number_u64 of string (* decimal text, may exceed int64 *)
  | Number_f64 of float

(* Number classification (arbitrary_precision off): integers
   that fit i64/u64 stay integers; a longer integer literal
   falls back to f64 (precision loss is upstream behavior, not
   an error); a float literal that overflows f64 is
   NumberOutOfRange, underflow to zero is accepted. *)
let serde_classify_number raw =
  let is_float =
    contains_sub raw "." || contains_sub raw "e"
    || contains_sub raw "E"
  in
  if is_float then
    match float_of_string_opt raw with
    | Some f when f = infinity || f = neg_infinity ->
        Error L.Sj_number_out_of_range
    | Some f -> Ok (Number_f64 f)
    | None -> Error L.Sj_invalid_number
  else if starts_with raw "-" then
    match Int64.of_string_opt raw with
    | Some v -> Ok (Number_i64 v)
    | None -> (
        (* magnitude beyond i64: f64 fallback *)
        match float_of_string_opt raw with
        | Some f when f <> neg_infinity -> Ok (Number_f64 f)
        | _ -> Error L.Sj_number_out_of_range)
  else
    (* unsigned: compare against u64::MAX textually *)
    let digits =
      let rec strip i =
        if i < String.length raw - 1 && raw.[i] = '0' then strip (i + 1)
        else String.sub raw i (String.length raw - i)
      in
      strip 0
    in
    let u64_max = "18446744073709551615" in
    if
      String.length digits < String.length u64_max
      || (String.length digits = String.length u64_max
          && digits <= u64_max)
    then
      match Int64.of_string_opt raw with
      | Some v -> Ok (Number_i64 v)
      | None -> Ok (Number_u64 digits)
    else
      match float_of_string_opt raw with
      | Some f when f <> infinity -> Ok (Number_f64 f)
      | _ -> Error L.Sj_number_out_of_range

(* Number Display: integers verbatim; f64 via ryu shortest
   round-trip with a mandatory fraction/exponent marker
   (1e2 renders 100.0, -0.0 keeps its sign).  OCaml's
   string_of_float is the local shortest-ish rendering; exact
   ryu digit choice is a differential-pass item. *)
let serde_number_display = function
  | Number_i64 v -> Int64.to_string v
  | Number_u64 digits -> digits
  | Number_f64 f ->
      if f = 0.0 then if copysign 1.0 f < 0.0 then "-0.0" else "0.0"
      else
        let s = Printf.sprintf "%.15g" f in
        if contains_sub s "." || contains_sub s "e" then s
        else s ^ ".0"

type serde_scan_error = {
  sse_code : L.serde_json_error_code;
  sse_offset : int;
  sse_detail : string;
}

let serde_scan_error_display input error =
  L.serde_json_error_display error.sse_code input error.sse_offset

(* Scanner v2.  Differences from round 9's scanner:
   - BOM is not skipped (expected value at offset 0);
   - '+' / '.' / 'N' / 'I' start no value (expected value),
     while a truncated/misspelled true/false/null is
     expected ident at the ident start;
   - number grammar stops at the first non-number byte, so
     "01" is 0 + trailing characters and "[01]" is expected
     comma-or-end; "1." / "1e" / "1e+" / "-" are invalid
     number at the byte after the incomplete part;
   - float overflow is number out of range at the number end;
   - from_slice validates UTF-8 inside strings (invalid
     unicode code point at the first bad byte); from_str
     cannot contain invalid UTF-8 by construction;
   - depth counts containers: 128 nested containers parse,
     the 129th opener is recursion limit exceeded;
   - a lone trailing surrogate escape reports the same
     lone-leading-surrogate message upstream uses. *)
let serde_json_scan_v2 ~mode input =
  let n = String.length input in
  let pos = ref 0 in
  let exception Scan of serde_scan_error in
  let fail code offset detail =
    raise (Scan { sse_code = code; sse_offset = offset; sse_detail = detail })
  in
  let peek () = if !pos < n then Some input.[!pos] else None in
  let skip_ws () =
    while
      !pos < n
      && (input.[!pos] = ' ' || input.[!pos] = '\t'
          || input.[!pos] = '\n' || input.[!pos] = '\r')
    do
      incr pos
    done
  in
  let hex_value c =
    match c with
    | '0' .. '9' -> Some (Char.code c - Char.code '0')
    | 'a' .. 'f' -> Some (Char.code c - Char.code 'a' + 10)
    | 'A' .. 'F' -> Some (Char.code c - Char.code 'A' + 10)
    | _ -> None
  in
  let rec value depth =
    skip_ws ();
    match peek () with
    | None -> fail L.Sj_eof_while_parsing_value !pos "empty input"
    | Some '{' ->
        if depth >= L.serde_json_recursion_limit then
          fail L.Sj_recursion_limit_exceeded !pos "object depth";
        incr pos;
        object_body (depth + 1)
    | Some '[' ->
        if depth >= L.serde_json_recursion_limit then
          fail L.Sj_recursion_limit_exceeded !pos "list depth";
        incr pos;
        list_body (depth + 1)
    | Some '"' -> string_body ()
    | Some ('t' | 'f' | 'n') -> ident ()
    | Some ('-' | '0' .. '9') -> number ()
    | Some _ -> fail L.Sj_expected_some_value !pos "no value starts here"
  and ident () =
    let expected =
      match input.[!pos] with 't' -> "true" | 'f' -> "false" | _ -> "null"
    in
    let start = !pos in
    let len = String.length expected in
    if !pos + len > n || String.sub input !pos len <> expected then
      fail L.Sj_expected_some_ident start expected
    else pos := !pos + len
  and number () =
    let start = !pos in
    if peek () = Some '-' then incr pos;
    (match peek () with
     | Some '0' -> incr pos
     | Some ('1' .. '9') ->
         while
           match peek () with Some ('0' .. '9') -> true | _ -> false
         do
           incr pos
         done
     | _ -> fail L.Sj_invalid_number !pos "integer part");
    if peek () = Some '.' then begin
      incr pos;
      match peek () with
      | Some ('0' .. '9') ->
          while
            match peek () with Some ('0' .. '9') -> true | _ -> false
          do
            incr pos
          done
      | _ -> fail L.Sj_invalid_number !pos "fraction part"
    end;
    if peek () = Some 'e' || peek () = Some 'E' then begin
      incr pos;
      if peek () = Some '+' || peek () = Some '-' then incr pos;
      match peek () with
      | Some ('0' .. '9') ->
          while
            match peek () with Some ('0' .. '9') -> true | _ -> false
          do
            incr pos
          done
      | _ -> fail L.Sj_invalid_number !pos "exponent part"
    end;
    let raw = String.sub input start (!pos - start) in
    match serde_classify_number raw with
    | Ok _ -> ()
    | Error code -> fail code !pos raw
  and string_body () =
    incr pos;
    let rec go () =
      match peek () with
      | None -> fail L.Sj_eof_while_parsing_string !pos "unterminated"
      | Some '"' -> incr pos
      | Some '\\' -> (
          incr pos;
          match peek () with
          | None -> fail L.Sj_eof_while_parsing_string !pos "escape eof"
          | Some ('"' | '\\' | '/' | 'b' | 'f' | 'n' | 'r' | 't') ->
              incr pos;
              go ()
          | Some 'u' ->
              incr pos;
              hex_escape ();
              go ()
          | Some _ -> fail L.Sj_invalid_escape !pos "bad escape")
      | Some c when c < '\x20' ->
          fail L.Sj_control_character_while_parsing_string !pos
            "raw control byte"
      | Some c when Char.code c >= 0x80 && mode = From_slice ->
          (* validate one UTF-8 sequence *)
          let len =
            if Char.code c >= 0xc2 && Char.code c <= 0xdf then 2
            else if Char.code c >= 0xe0 && Char.code c <= 0xef then 3
            else if Char.code c >= 0xf0 && Char.code c <= 0xf4 then 4
            else 0
          in
          if len = 0 || !pos + len > n
             || not (utf8_valid (String.sub input !pos len))
          then
            fail L.Sj_invalid_unicode_code_point !pos "invalid utf-8"
          else begin
            pos := !pos + len;
            go ()
          end
      | Some _ ->
          incr pos;
          go ()
    in
    go ()
  and hex_escape () =
    let read4 () =
      let v = ref 0 in
      for _ = 1 to 4 do
        match peek () with
        | None -> fail L.Sj_unexpected_end_of_hex_escape !pos "hex eof"
        | Some c -> (
            match hex_value c with
            | Some digit ->
                v := (!v lsl 4) lor digit;
                incr pos
            | None -> fail L.Sj_invalid_escape !pos "bad hex digit")
      done;
      !v
    in
    let first = read4 () in
    if first >= 0xd800 && first <= 0xdbff then
      if !pos + 1 < n && input.[!pos] = '\\' && input.[!pos + 1] = 'u'
      then begin
        pos := !pos + 2;
        let second = read4 () in
        if second < 0xdc00 || second > 0xdfff then
          fail L.Sj_lone_leading_surrogate_in_hex_escape !pos
            "leading surrogate not followed by trailing"
      end
      else
        fail L.Sj_lone_leading_surrogate_in_hex_escape !pos
          "leading surrogate at end"
    else if first >= 0xdc00 && first <= 0xdfff then
      fail L.Sj_lone_leading_surrogate_in_hex_escape !pos
        "lone trailing surrogate"
  and list_body depth =
    skip_ws ();
    match peek () with
    | None -> fail L.Sj_eof_while_parsing_list !pos "unterminated list"
    | Some ']' -> incr pos
    | Some _ ->
        let rec elements () =
          value depth;
          skip_ws ();
          match peek () with
          | None -> fail L.Sj_eof_while_parsing_list !pos "list eof"
          | Some ',' ->
              incr pos;
              skip_ws ();
              if peek () = Some ']' then
                fail L.Sj_trailing_comma !pos "trailing comma in list";
              elements ()
          | Some ']' -> incr pos
          | Some _ ->
              fail L.Sj_expected_list_comma_or_end !pos "list separator"
        in
        elements ()
  and object_body depth =
    skip_ws ();
    match peek () with
    | None -> fail L.Sj_eof_while_parsing_object !pos "unterminated"
    | Some '}' -> incr pos
    | Some _ ->
        let rec members () =
          skip_ws ();
          (match peek () with
           | None -> fail L.Sj_eof_while_parsing_object !pos "key eof"
           | Some '"' -> string_body ()
           | Some _ -> fail L.Sj_key_must_be_a_string !pos "key");
          skip_ws ();
          (match peek () with
           | Some ':' -> incr pos
           | _ -> fail L.Sj_expected_colon !pos "colon");
          value depth;
          skip_ws ();
          match peek () with
          | None -> fail L.Sj_eof_while_parsing_object !pos "object eof"
          | Some ',' ->
              incr pos;
              skip_ws ();
              if peek () = Some '}' then
                fail L.Sj_trailing_comma !pos "trailing comma in object";
              members ()
          | Some '}' -> incr pos
          | Some _ ->
              fail L.Sj_expected_object_comma_or_end !pos "separator"
        in
        members ()
  in
  try
    value 0;
    skip_ws ();
    if !pos < n then
      Error
        { sse_code = L.Sj_trailing_characters; sse_offset = !pos;
          sse_detail = "after top-level value" }
    else Ok ()
  with Scan error -> Error error

(* serde derive expected-list grammar: one -> `a`; two ->
   `a` or `b`; more -> `a`, `b`, or `c` style joining used by
   unknown-field/variant messages. *)
let serde_expected_list names =
  let quoted = List.map (fun n -> "`" ^ n ^ "`") names in
  match quoted with
  | [] -> "nothing"
  | [ one ] -> one
  | [ a; b ] -> a ^ " or " ^ b
  | _ ->
      let rec go = function
        | [] -> ""
        | [ last ] -> "or " ^ last
        | x :: rest -> x ^ ", " ^ go rest
      in
      go quoted

let serde_unknown_field_message field expected =
  Printf.sprintf "unknown field `%s`, expected %s" field
    (serde_expected_list expected)

let serde_unknown_variant_message variant expected =
  Printf.sprintf "unknown variant `%s`, expected %s" variant
    (serde_expected_list expected)

(* Value construction: duplicate object keys keep the LAST
   value; without preserve_order the map is a BTreeMap, so keys
   serialize sorted.  (Whether upstream enables preserve_order
   is a Cargo-feature fact not in Cargo.lock; sorted is the
   serde_json default and is registered as such.) *)
let serde_value_object entries =
  let deduped =
    List.fold_left
      (fun acc (k, v) -> (k, v) :: List.remove_assoc k acc)
      [] entries
  in
  C.Json_object
    (List.sort (fun (a, _) (b, _) -> String.compare a b) deduped)

let serde_value_number raw =
  match serde_classify_number raw with
  | Ok kind -> Ok (C.Json_number (serde_number_display kind))
  | Error code -> Error code

(* Data-error position: derive errors report the position
   where the enclosing value ended, not where the bad field
   started; modelled as end-offset display. *)
let serde_data_error_display code input end_offset =
  L.serde_json_error_display code input end_offset

(* ================= JSON Schema full validation =================
   Draft-07 core + validation vocabularies, plus the numeric
   formats schemars emits.  Upstream only GENERATES the schema
   (config/src/schema.rs); validation semantics are draft-07's,
   transcribed so config payloads can be checked against the
   emitted fixture.  Errors are path-qualified; boolean
   schemas, $ref JSON pointers (local), and annotation
   keywords follow the spec. *)

type schema_error = {
  se_path : string; (* JSON-pointer-ish instance path *)
  se_keyword : string;
  se_message : string;
}

let schema_error path keyword message =
  { se_path = path; se_keyword = keyword; se_message = message }

let schema_get schema key =
  match schema with S.Obj entries -> List.assoc_opt key entries | _ -> None

let rec json_equal a b =
  (* numeric equality across spellings: 1 == 1.0 in JSON Schema *)
  match (a, b) with
  | S.Num x, S.Num y -> (
      match (float_of_string_opt x, float_of_string_opt y) with
      | Some fx, Some fy -> fx = fy
      | _ -> x = y)
  | S.Arr xs, S.Arr ys ->
      List.length xs = List.length ys && List.for_all2 (fun x y -> x = y || json_equal x y) xs ys
  | S.Obj xs, S.Obj ys ->
      List.length xs = List.length ys
      && List.for_all
           (fun (k, v) ->
             match List.assoc_opt k ys with
             | Some v' -> json_equal v v'
             | None -> false)
           xs
  | _ -> a = b

let json_type_name = L.schema_json_type_name

let json_is_integer value =
  match value with
  | S.Num raw -> (
      match float_of_string_opt raw with
      | Some f -> f = Float.floor f && Float.is_finite f
      | None -> false)
  | _ -> false

let codepoint_length s = List.length (utf8_decode_all s)

(* ECMA-262 pattern: unanchored search.  The regex_lite engine
   (Codex_config_mcp) carries the common subset; ECMA-only
   constructs (lookahead, backreference syntax \1 is shared,
   named groups (?<name>..) differ) that regex_lite rejects
   make the SCHEMA invalid, reported as a pattern error rather
   than a validation failure of the instance. *)
let schema_pattern_matches pattern candidate =
  match M.rl_parse pattern with
  | Error message -> Error message
  | Ok regex -> Ok (M.rl_is_match regex candidate)

(* Format assertions.  Fixture formats (schemars integer/float
   types) assert range/integrality; draft-07 standard formats
   assert their grammars.  Unknown formats are annotations
   (spec: validators may ignore unknown formats). *)
let format_int_range = function
  | "int8" -> Some (-128.0, 127.0)
  | "int16" -> Some (-32768.0, 32767.0)
  | "int32" -> Some (-2147483648.0, 2147483647.0)
  | "int64" -> Some (-9223372036854775808.0, 9223372036854775807.0)
  | "uint8" -> Some (0.0, 255.0)
  | "uint16" -> Some (0.0, 65535.0)
  | "uint32" -> Some (0.0, 4294967295.0)
  | "uint64" -> Some (0.0, 18446744073709551615.0)
  | "uint" -> Some (0.0, 18446744073709551615.0)
  | _ -> None

let is_digit c = c >= '0' && c <= '9'
let all_digits s = s <> "" && String.for_all is_digit s

let valid_ipv4 s =
  match String.split_on_char '.' s with
  | [ a; b; c; d ] ->
      List.for_all
        (fun part ->
          all_digits part
          && (part = "0" || not (starts_with part "0"))
          && match int_of_string_opt part with
             | Some v -> v <= 255
             | None -> false)
        [ a; b; c; d ]
  | _ -> false

let valid_ipv6 s =
  (* structural check: hex groups, at most one ::, optional
     trailing ipv4 *)
  let is_hex_group g =
    g <> "" && String.length g <= 4
    && String.for_all
         (fun c ->
           is_digit c || (c >= 'a' && c <= 'f')
           || (c >= 'A' && c <= 'F'))
         g
  in
  if not (contains_sub s ":") then false
  else
    let halves = String.split_on_char ':' s in
    let rec count_empty = function
      | [] -> 0
      | "" :: rest -> 1 + count_empty rest
      | _ :: rest -> count_empty rest
    in
    let groups = List.filter (fun g -> g <> "") halves in
    count_empty halves <= 2
    && List.length groups <= 8
    && List.for_all
         (fun g -> is_hex_group g || valid_ipv4 g)
         groups

let valid_hostname s =
  let label_ok label =
    label <> "" && String.length label <= 63
    && not (starts_with label "-")
    && not (ends_with label "-")
    && String.for_all
         (fun c ->
           (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
           || is_digit c || c = '-')
         label
  in
  s <> "" && String.length s <= 253
  && List.for_all label_ok (String.split_on_char '.' s)

let valid_email s =
  match String.split_on_char '@' s with
  | [ local; domain ] ->
      local <> "" && String.length local <= 64
      && not (starts_with local ".") && not (ends_with local ".")
      && valid_hostname domain
  | _ -> false

let valid_date s =
  match String.split_on_char '-' s with
  | [ y; m; d ] ->
      String.length y = 4 && all_digits y && String.length m = 2
      && all_digits m && String.length d = 2 && all_digits d
      &&
      let month = int_of_string m and day = int_of_string d in
      let year = int_of_string y in
      month >= 1 && month <= 12 && day >= 1
      &&
      let leap =
        year mod 4 = 0 && (year mod 100 <> 0 || year mod 400 = 0)
      in
      let days =
        [| 31; (if leap then 29 else 28); 31; 30; 31; 30; 31; 31; 30;
           31; 30; 31 |]
      in
      day <= days.(month - 1)
  | _ -> false

let valid_time s =
  (* HH:MM:SS[.frac](Z|+HH:MM|-HH:MM) *)
  let n = String.length s in
  n >= 9
  && all_digits (String.sub s 0 2) && s.[2] = ':'
  && all_digits (String.sub s 3 2) && s.[5] = ':'
  && all_digits (String.sub s 6 2)
  &&
  let hour = int_of_string (String.sub s 0 2) in
  let minute = int_of_string (String.sub s 3 2) in
  let second = int_of_string (String.sub s 6 2) in
  hour <= 23 && minute <= 59 && second <= 60
  &&
  let rest = String.sub s 8 (n - 8) in
  let rest =
    if starts_with rest "." then
      let digits_end =
        let i = ref 1 in
        while !i < String.length rest && is_digit rest.[!i] do
          incr i
        done;
        !i
      in
      if digits_end = 1 then "" else
        String.sub rest digits_end (String.length rest - digits_end)
    else rest
  in
  rest = "Z" || rest = "z"
  || (String.length rest = 6
      && (rest.[0] = '+' || rest.[0] = '-')
      && all_digits (String.sub rest 1 2) && rest.[3] = ':'
      && all_digits (String.sub rest 4 2))

let valid_date_time s =
  match String.index_opt s 'T' with
  | Some i ->
      valid_date (String.sub s 0 i)
      && valid_time (String.sub s (i + 1) (String.length s - i - 1))
  | None -> (
      match String.index_opt s 't' with
      | Some i ->
          valid_date (String.sub s 0 i)
          && valid_time (String.sub s (i + 1) (String.length s - i - 1))
      | None -> false)

let valid_duration s =
  (* ISO 8601 duration: P[nY][nM][nD][T[nH][nM][nS]] / PnW *)
  starts_with s "P" && String.length s > 1
  && String.for_all
       (fun c -> is_digit c || String.contains "PYMDTHSW.," c)
       s

let valid_uuid s =
  let hex c =
    is_digit c || (c >= 'a' && c <= 'f') || (c >= 'A' && c <= 'F')
  in
  String.length s = 36
  && List.for_all (fun i -> s.[i] = '-') [ 8; 13; 18; 23 ]
  && String.for_all (fun c -> c = '-' || hex c) s

let valid_json_pointer s =
  s = ""
  || (starts_with s "/"
      && not (contains_sub s "~2")
      && String.for_all (fun c -> c <> '~' || true) s
      &&
      let rec go i =
        i >= String.length s
        || (s.[i] <> '~'
            || (i + 1 < String.length s
                && (s.[i + 1] = '0' || s.[i + 1] = '1')))
           && go (i + 1)
      in
      go 0)

let valid_uri s =
  match String.index_opt s ':' with
  | Some i ->
      i > 0
      && String.for_all
           (fun c ->
             (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
             || is_digit c || c = '+' || c = '-' || c = '.')
           (String.sub s 0 i)
      && not (contains_sub s " ")
  | None -> false

let schema_format_assert format value =
  match (format, value) with
  | _, S.Num raw -> (
      match format_int_range format with
      | Some (lo, hi) -> (
          match float_of_string_opt raw with
          | Some f -> json_is_integer value && f >= lo && f <= hi
          | None -> false)
      | None -> (
          match format with
          | "float" | "double" -> float_of_string_opt raw <> None
          | _ -> true))
  | _, S.Str s -> (
      match format with
      | "date-time" -> valid_date_time s
      | "date" -> valid_date s
      | "time" -> valid_time s
      | "duration" -> valid_duration s
      | "email" | "idn-email" -> valid_email s
      | "hostname" | "idn-hostname" -> valid_hostname s
      | "ipv4" -> valid_ipv4 s
      | "ipv6" -> valid_ipv6 s
      | "uri" | "iri" -> valid_uri s
      | "uri-reference" | "iri-reference" -> not (contains_sub s " ")
      | "uri-template" -> not (contains_sub s " ")
      | "uuid" -> valid_uuid s
      | "regex" -> (
          match M.rl_parse s with Ok _ -> true | Error _ -> false)
      | "json-pointer" -> valid_json_pointer s
      | "relative-json-pointer" ->
          s <> "" && is_digit s.[0]
      | _ -> true (* unknown format: annotation *))
  | _ -> true

let fixture_formats =
  [ ("uint", 34); ("uint64", 19); ("int64", 17); ("uint16", 9);
    ("uint32", 7); ("double", 7); ("uint8", 6); ("int32", 1) ]

let fixture_pattern =
  ("MultiAgentV2ConfigToml.tool_namespace", "^[a-zA-Z0-9_-]+$")

(* Full validator: returns every error (empty = valid).
   [root] is the document schema for local $ref pointers
   (#/definitions/X, #/$defs/X, #/properties/x, plain #). *)
let schema_resolve_pointer root pointer =
  if pointer = "#" || pointer = "" then Some root
  else if starts_with pointer "#/" then
    let parts =
      String.split_on_char '/'
        (String.sub pointer 2 (String.length pointer - 2))
      |> List.map (fun part ->
             let buf = Buffer.create (String.length part) in
             let i = ref 0 in
             while !i < String.length part do
               if part.[!i] = '~' && !i + 1 < String.length part
                  && part.[!i + 1] = '1'
               then begin
                 Buffer.add_char buf '/';
                 i := !i + 2
               end
               else if part.[!i] = '~' && !i + 1 < String.length part
                       && part.[!i + 1] = '0'
               then begin
                 Buffer.add_char buf '~';
                 i := !i + 2
               end
               else begin
                 Buffer.add_char buf part.[!i];
                 incr i
               end
             done;
             Buffer.contents buf)
    in
    List.fold_left
      (fun acc part ->
        match acc with
        | Some (S.Obj entries) -> List.assoc_opt part entries
        | Some (S.Arr items) -> (
            match int_of_string_opt part with
            | Some i when i >= 0 && i < List.length items ->
                Some (List.nth items i)
            | _ -> None)
        | _ -> None)
      (Some root) parts
  else None

let rec schema_validate_full ~root ~path schema value =
  match schema with
  | S.Bool true -> []
  | S.Bool false ->
      [ schema_error path "false" "boolean schema false rejects all" ]
  | S.Obj _ ->
      let errors = ref [] in
      let add keyword message =
        errors := schema_error path keyword message :: !errors
      in
      let sub_errors sub_path sub_schema sub_value =
        schema_validate_full ~root ~path:sub_path sub_schema sub_value
      in
      (* $ref: draft-07 ignores siblings; later drafts apply
         both.  The fixture wraps described refs in allOf, so
         applying siblings too is safe for it and matches
         2019-09+; registered divergence. *)
      (match schema_get schema "$ref" with
       | Some (S.Str pointer) -> (
           match schema_resolve_pointer root pointer with
           | Some target ->
               errors :=
                 sub_errors path target value @ !errors
           | None -> add "$ref" ("unresolvable reference " ^ pointer))
       | _ -> ());
      (match schema_get schema "type" with
       | Some (S.Str expected) ->
           let actual = json_type_name value in
           let ok =
             if expected = "integer" then json_is_integer value
             else if expected = "number" then
               match value with S.Num _ -> true | _ -> false
             else actual = expected
           in
           if not ok then
             add "type"
               (Printf.sprintf "expected %s, got %s" expected actual)
       | Some (S.Arr options) ->
           let names =
             List.filter_map
               (function S.Str s -> Some s | _ -> None)
               options
           in
           let ok =
             List.exists
               (fun expected ->
                 if expected = "integer" then json_is_integer value
                 else if expected = "number" then
                   match value with S.Num _ -> true | _ -> false
                 else json_type_name value = expected)
               names
           in
           if not ok then
             add "type"
               ("expected one of " ^ String.concat ", " names)
       | _ -> ());
      (match schema_get schema "const" with
       | Some constant ->
           if not (json_equal value constant) then
             add "const" "value does not equal const"
       | None -> ());
      (match schema_get schema "enum" with
       | Some (S.Arr options) ->
           if not (List.exists (json_equal value) options) then
             add "enum" "value is not one of the enumerated values"
       | _ -> ());
      (match value with
       | S.Num raw -> (
           match float_of_string_opt raw with
           | None -> add "type" "unparseable number"
           | Some v ->
               let bound key cmp message =
                 match schema_get schema key with
                 | Some (S.Num b) -> (
                     match float_of_string_opt b with
                     | Some b -> if not (cmp v b) then add key message
                     | None -> ())
                 | Some (S.Bool true) when key = "exclusiveMinimum" ->
                     (* draft-04 boolean form *)
                     (match schema_get schema "minimum" with
                      | Some (S.Num b) -> (
                          match float_of_string_opt b with
                          | Some b ->
                              if not (v > b) then
                                add key "not greater than minimum"
                          | None -> ())
                      | _ -> ())
                 | _ -> ()
               in
               bound "minimum" ( >= ) "less than minimum";
               bound "maximum" ( <= ) "greater than maximum";
               bound "exclusiveMinimum" ( > )
                 "not greater than exclusiveMinimum";
               bound "exclusiveMaximum" ( < )
                 "not less than exclusiveMaximum";
               (match schema_get schema "multipleOf" with
                | Some (S.Num divisor) -> (
                    match float_of_string_opt divisor with
                    | Some d when d > 0.0 ->
                        let quotient = v /. d in
                        if
                          Float.abs (quotient -. Float.round quotient)
                          > 1e-9
                        then add "multipleOf" "not a multiple"
                    | _ -> add "multipleOf" "divisor must be positive")
                | _ -> ()))
       | _ -> ());
      (match value with
       | S.Str s ->
           let len = codepoint_length s in
           let bound key cmp message =
             match schema_get schema key with
             | Some (S.Num b) -> (
                 match int_of_string_opt b with
                 | Some b -> if not (cmp len b) then add key message
                 | None -> ())
             | _ -> ()
           in
           bound "minLength" ( >= ) "shorter than minLength";
           bound "maxLength" ( <= ) "longer than maxLength";
           (match schema_get schema "pattern" with
            | Some (S.Str pattern) -> (
                match schema_pattern_matches pattern s with
                | Ok true -> ()
                | Ok false -> add "pattern" "does not match pattern"
                | Error message ->
                    add "pattern" ("invalid pattern: " ^ message))
            | _ -> ())
       | _ -> ());
      (match schema_get schema "format" with
       | Some (S.Str format) ->
           if not (schema_format_assert format value) then
             add "format" ("does not satisfy format " ^ format)
       | _ -> ());
      (match value with
       | S.Arr items ->
           let len = List.length items in
           let bound key cmp message =
             match schema_get schema key with
             | Some (S.Num b) -> (
                 match int_of_string_opt b with
                 | Some b -> if not (cmp len b) then add key message
                 | None -> ())
             | _ -> ()
           in
           bound "minItems" ( >= ) "fewer than minItems";
           bound "maxItems" ( <= ) "more than maxItems";
           (match schema_get schema "uniqueItems" with
            | Some (S.Bool true) ->
                let rec dup = function
                  | [] -> false
                  | x :: rest ->
                      List.exists (json_equal x) rest || dup rest
                in
                if dup items then add "uniqueItems" "items not unique"
            | _ -> ());
           (match schema_get schema "contains" with
            | Some sub ->
                if
                  not
                    (List.exists
                       (fun item -> sub_errors path sub item = [])
                       items)
                then add "contains" "no item matches contains"
            | None -> ());
           (match schema_get schema "items" with
            | Some (S.Arr tuple) ->
                List.iteri
                  (fun i item ->
                    let item_path =
                      Printf.sprintf "%s/%d" path i
                    in
                    if i < List.length tuple then
                      errors :=
                        sub_errors item_path (List.nth tuple i) item
                        @ !errors
                    else
                      match schema_get schema "additionalItems" with
                      | Some sub ->
                          errors :=
                            sub_errors item_path sub item @ !errors
                      | None -> ())
                  items
            | Some sub ->
                List.iteri
                  (fun i item ->
                    errors :=
                      sub_errors (Printf.sprintf "%s/%d" path i) sub
                        item
                      @ !errors)
                  items
            | None -> ())
       | _ -> ());
      (match value with
       | S.Obj entries ->
           let properties =
             match schema_get schema "properties" with
             | Some (S.Obj props) -> props
             | _ -> []
           in
           let pattern_properties =
             match schema_get schema "patternProperties" with
             | Some (S.Obj props) -> props
             | _ -> []
           in
           let bound key cmp message =
             match schema_get schema key with
             | Some (S.Num b) -> (
                 match int_of_string_opt b with
                 | Some b ->
                     if not (cmp (List.length entries) b) then
                       add key message
                 | None -> ())
             | _ -> ()
           in
           bound "minProperties" ( >= ) "fewer than minProperties";
           bound "maxProperties" ( <= ) "more than maxProperties";
           (match schema_get schema "required" with
            | Some (S.Arr names) ->
                List.iter
                  (function
                    | S.Str name ->
                        if not (List.mem_assoc name entries) then
                          add "required"
                            ("missing required property " ^ name)
                    | _ -> ())
                  names
            | _ -> ());
           (match schema_get schema "propertyNames" with
            | Some sub ->
                List.iter
                  (fun (name, _) ->
                    if sub_errors path sub (S.Str name) <> [] then
                      add "propertyNames"
                        ("property name rejected: " ^ name))
                  entries
            | None -> ());
           List.iter
             (fun (name, v) ->
               let prop_path = path ^ "/" ^ name in
               let matched = ref false in
               (match List.assoc_opt name properties with
                | Some sub ->
                    matched := true;
                    errors := sub_errors prop_path sub v @ !errors
                | None -> ());
               List.iter
                 (fun (pattern, sub) ->
                   match schema_pattern_matches pattern name with
                   | Ok true ->
                       matched := true;
                       errors := sub_errors prop_path sub v @ !errors
                   | _ -> ())
                 pattern_properties;
               if not !matched then
                 match schema_get schema "additionalProperties" with
                 | Some (S.Bool false) ->
                     errors :=
                       schema_error prop_path "additionalProperties"
                         "additional property not allowed"
                       :: !errors
                 | Some sub ->
                     errors := sub_errors prop_path sub v @ !errors
                 | None -> ())
             entries;
           (* dependencies (draft-07) + dependentRequired /
              dependentSchemas (2019-09+) *)
           let dependency keyword =
             match schema_get schema keyword with
             | Some (S.Obj deps) ->
                 List.iter
                   (fun (name, dep) ->
                     if List.mem_assoc name entries then
                       match dep with
                       | S.Arr required ->
                           List.iter
                             (function
                               | S.Str req ->
                                   if not (List.mem_assoc req entries)
                                   then
                                     add keyword
                                       (Printf.sprintf
                                          "%s requires %s" name req)
                               | _ -> ())
                             required
                       | sub ->
                           errors := sub_errors path sub value @ !errors)
                   deps
             | _ -> ()
           in
           dependency "dependencies";
           dependency "dependentRequired";
           dependency "dependentSchemas"
       | _ -> ());
      let subschema_list key =
        match schema_get schema key with
        | Some (S.Arr subs) -> subs
        | _ -> []
      in
      List.iter
        (fun sub -> errors := sub_errors path sub value @ !errors)
        (subschema_list "allOf");
      (match subschema_list "anyOf" with
       | [] -> ()
       | subs ->
           if
             not
               (List.exists
                  (fun sub -> sub_errors path sub value = [])
                  subs)
           then add "anyOf" "no anyOf subschema matches");
      (match subschema_list "oneOf" with
       | [] -> ()
       | subs ->
           let matches =
             List.length
               (List.filter
                  (fun sub -> sub_errors path sub value = [])
                  subs)
           in
           if matches <> 1 then
             add "oneOf"
               (Printf.sprintf "%d oneOf subschemas match" matches));
      (match schema_get schema "not" with
       | Some sub ->
           if sub_errors path sub value = [] then
             add "not" "matches the not schema"
       | None -> ());
      (match schema_get schema "if" with
       | Some condition ->
           (if sub_errors path condition value = [] then
              match schema_get schema "then" with
              | Some sub -> errors := sub_errors path sub value @ !errors
              | None -> ()
            else
              match schema_get schema "else" with
              | Some sub -> errors := sub_errors path sub value @ !errors
              | None -> ())
       | None -> ());
      List.rev !errors
  | _ -> [ schema_error path "schema" "schema is not an object" ]

let schema_is_valid_full schema value =
  schema_validate_full ~root:schema ~path:"" schema value = []

(* Keywords this validator asserts vs annotations it ignores,
   for coverage bookkeeping. *)
let schema_asserted_keywords =
  [ "$ref"; "type"; "const"; "enum"; "minimum"; "maximum";
    "exclusiveMinimum"; "exclusiveMaximum"; "multipleOf";
    "minLength"; "maxLength"; "pattern"; "format"; "minItems";
    "maxItems"; "uniqueItems"; "contains"; "items";
    "additionalItems"; "minProperties"; "maxProperties";
    "required"; "propertyNames"; "properties";
    "patternProperties"; "additionalProperties"; "dependencies";
    "dependentRequired"; "dependentSchemas"; "allOf"; "anyOf";
    "oneOf"; "not"; "if"; "then"; "else" ]

let schema_annotation_keywords =
  [ "$schema"; "$id"; "title"; "description"; "default";
    "examples"; "readOnly"; "writeOnly"; "definitions"; "$defs";
    "contentEncoding"; "contentMediaType" ]

(* ================= ICU Unicode differential registration v2 =================
   Cargo.lock transcription (baseline 52baeae): every icu_*
   pin and the dependency edges that carry Unicode data into
   config's IDNA path (url -> idna -> idna_adapter ->
   icu_normalizer/icu_properties + their _data crates). *)

let icu_crate_pins =
  [ ("icu_calendar", "2.2.1"); ("icu_calendar_data", "2.2.0");
    ("icu_collections", "2.2.0"); ("icu_decimal", "2.2.0");
    ("icu_decimal_data", "2.2.0"); ("icu_locale", "2.2.0");
    ("icu_locale_core", "2.2.0"); ("icu_locale_data", "2.2.0");
    ("icu_normalizer", "2.2.0"); ("icu_normalizer_data", "2.2.0");
    ("icu_plurals", "2.2.0"); ("icu_plurals_data", "2.2.0");
    ("icu_properties", "2.2.0"); ("icu_properties_data", "2.2.0");
    ("icu_provider", "2.2.0"); ("idna", "1.1.0");
    ("idna_adapter", "1.2.1"); ("url", "2.5.9");
    ("unicode-normalization", "0.1.25"); ("serde_json", "1.0.157");
    ("schemars", "0.8.22"); ("regex-lite", "0.1.8") ]

let icu_dependency_edges =
  [ ("url", [ "form_urlencoded"; "idna"; "percent-encoding" ]);
    ("idna", [ "idna_adapter"; "smallvec"; "utf8_iter" ]);
    ("idna_adapter", [ "icu_normalizer"; "icu_properties" ]);
    ( "icu_normalizer",
      [ "icu_collections"; "icu_normalizer_data"; "icu_properties";
        "icu_provider"; "smallvec"; "zerovec" ] );
    ( "icu_properties",
      [ "icu_collections"; "icu_locale_core";
        "icu_properties_data"; "icu_provider"; "zerotrie";
        "zerovec" ] );
    ("unicode-normalization", [ "tinyvec" ]) ]

(* Which occx surface each upstream data crate feeds. *)
type unicode_surface =
  | Surface_idna_mapping
  | Surface_nfc
  | Surface_general_category
  | Surface_script
  | Surface_bidi_joining
  | Surface_regex_property
  | Surface_case_folding

let unicode_surface_to_string = function
  | Surface_idna_mapping -> "idna_mapping"
  | Surface_nfc -> "nfc"
  | Surface_general_category -> "general_category"
  | Surface_script -> "script"
  | Surface_bidi_joining -> "bidi_joining"
  | Surface_regex_property -> "regex_property"
  | Surface_case_folding -> "case_folding"

let unicode_surface_module = function
  | Surface_idna_mapping -> "Codex_config_idna"
  | Surface_nfc -> "Codex_config_idna"
  | Surface_general_category -> "Codex_config_unicode"
  | Surface_script -> "Codex_config_unicode"
  | Surface_bidi_joining -> "Codex_config_unicode"
  | Surface_regex_property -> "Codex_config_mcp"
  | Surface_case_folding -> "Codex_config_mcp"

let diff_kind_surfaces (kind : L.ucd_diff_kind) =
  match kind with
  | L.Diff_newly_assigned ->
      [ Surface_idna_mapping; Surface_general_category;
        Surface_script; Surface_regex_property ]
  | L.Diff_mapping_changed -> [ Surface_idna_mapping ]
  | L.Diff_decomposition_changed | L.Diff_composition_changed ->
      [ Surface_nfc; Surface_idna_mapping ]
  | L.Diff_bidi_class_changed | L.Diff_joining_changed ->
      [ Surface_bidi_joining; Surface_idna_mapping ]
  | L.Diff_script_changed -> [ Surface_script; Surface_regex_property ]
  | L.Diff_age_changed -> [ Surface_regex_property ]

(* Probe plan: the code points a differential run must sample
   to detect a Unicode-version delta without enumerating all
   1.1M -- every code point this track reads as unassigned at a
   block boundary, plus the four deviation code points and
   CONTEXTJ/CONTEXTO specials whose status is version-stable
   controls.  Generation is deterministic and offline; the
   upstream readings themselves are collected post-hard-rule. *)
let unicode_probe_controls =
  [ 0x00df; 0x03c2; 0x200c; 0x200d; 0x00b7; 0x05f3; 0x30fb;
    0x0660; 0x06f0; 0x1f600 ]

let unicode_probe_plan ~unassigned_block_starts =
  let sorted =
    List.sort_uniq compare
      (unicode_probe_controls @ unassigned_block_starts)
  in
  List.map
    (fun cp ->
      Printf.sprintf "U+%04X probe idna+nfc+gc+script" cp)
    sorted

(* Registry v2: merge two registries (later observation wins,
   round 9 normalize), summarize by surface/disposition, and
   gate a pin bump.  Serialization is round 9's golden line;
   a v2 header records the pin set the entries were observed
   against so a stale registry cannot gate a new pin. *)
let ucd_registry_merge older newer =
  L.ucd_diff_registry_normalize (older @ newer)

type ucd_registry_summary = {
  urs_total : int;
  urs_by_surface : (string * int) list;
  urs_undecided : int;
  urs_refresh : int;
  urs_accepted : int;
}

let ucd_registry_summarize entries =
  let entries = L.ucd_diff_registry_normalize entries in
  let count_surface surface =
    List.length
      (List.filter
         (fun (e : L.ucd_diff_entry) ->
           List.mem surface (diff_kind_surfaces e.kind))
         entries)
  in
  let surfaces =
    [ Surface_idna_mapping; Surface_nfc; Surface_general_category;
      Surface_script; Surface_bidi_joining; Surface_regex_property;
      Surface_case_folding ]
  in
  { urs_total = List.length entries;
    urs_by_surface =
      List.map
        (fun s -> (unicode_surface_to_string s, count_surface s))
        surfaces;
    urs_undecided =
      List.length
        (List.filter
           (fun (e : L.ucd_diff_entry) -> e.disposition = `Undecided)
           entries);
    urs_refresh =
      List.length
        (List.filter
           (fun (e : L.ucd_diff_entry) ->
             e.disposition = `Refresh_table)
           entries);
    urs_accepted =
      List.length
        (List.filter
           (fun (e : L.ucd_diff_entry) -> e.disposition = `Accept_delta)
           entries) }

let ucd_registry_header =
  "# occx ucd-diff v2 tables=15.1.0 idna_adapter=1.2.1 \
   icu=2.2.0 upstream_unicode=unverified"

let ucd_registry_serialize entries =
  String.concat "\n"
    (ucd_registry_header
     :: List.map L.ucd_diff_entry_to_line
          (L.ucd_diff_registry_normalize entries))

let ucd_registry_parse text =
  let lines =
    String.split_on_char '\n' text
    |> List.filter (fun line -> line <> "" && not (starts_with line "#"))
  in
  let parsed = List.map L.ucd_diff_entry_of_line lines in
  if List.exists (fun entry -> entry = None) parsed then None
  else
    Some
      (L.ucd_diff_registry_normalize
         (List.filter_map (fun entry -> entry) parsed))

(* Pin-bump gate: a registry observed against the current pins
   gates by disposition (round 9); entries whose
   first_seen_unicode is still "unverified" block a silent
   bump regardless of disposition, because the delta's version
   attribution is unknown. *)
type pin_bump_decision =
  | Pin_bump_allowed
  | Pin_bump_refresh_first of int
  | Pin_bump_blocked_undecided of int
  | Pin_bump_blocked_unverified of int

let pin_bump_gate entries =
  let unverified =
    List.length
      (List.filter
         (fun (e : L.ucd_diff_entry) ->
           e.first_seen_unicode = "unverified")
         entries)
  in
  match L.ucd_pin_gate entries with
  | L.Gate_refresh_required n -> Pin_bump_refresh_first n
  | L.Gate_blocked_undecided n -> Pin_bump_blocked_undecided n
  | L.Gate_pin_unchanged ->
      if unverified > 0 then Pin_bump_blocked_unverified unverified
      else Pin_bump_allowed

(* Version comparison for table refreshes: dotted numeric,
   missing components are zero; non-numeric is incomparable. *)
let unicode_version_compare a b =
  let parts s =
    String.split_on_char '.' s |> List.map int_of_string_opt
  in
  let rec go xs ys =
    match (xs, ys) with
    | [], [] -> Some 0
    | x :: xs, [] -> go (x :: xs) [ Some 0 ]
    | [], y :: ys -> go [ Some 0 ] (y :: ys)
    | Some x :: xs, Some y :: ys ->
        if x <> y then Some (compare x y) else go xs ys
    | _ -> None
  in
  go (parts a) (parts b)

let occx_unicode_version = L.occx_table_unicode_version

let upstream_unicode_version_status =
  match L.upstream_idna_unicode_status with
  | L.Unicode_pinned version -> "pinned " ^ version
  | L.Unicode_unverified why -> "unverified: " ^ why
