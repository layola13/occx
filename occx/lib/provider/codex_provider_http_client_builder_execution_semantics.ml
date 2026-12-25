(* Completeness deepening round 41 (2026-12-25): http-client
   client/builder/request execution本体, semantic 1:1 at
   52baeae.  Transcribes the executing layer earlier rounds left
   as policy shaping over supplied state — header_map.rs whole
   (first-value text accessors, unreadable/empty IDs absent,
   preferred-ID ladder, summary Display/Debug omitting
   sensitive/unreadable, copy grouped by REQUEST_IDS order),
   client.rs whole (direct/routed backend, logging suppression
   preserving routing, default-header equality, verb builders,
   apply_default_headers append-only-if-absent, execute log
   arms, trace injector insert-or-skip), request_builder.rs
   whole (error short-circuit map, same-origin gate wording,
   header/bearer validation with sensitive flag, json
   content-type detection across queued updates, query
   urlencoded with empty-query removal, send dispatch, Debug
   URL redaction), client_builder.rs whole (defaults and every
   setter, factory build arms, build_with_tls/macos arms,
   build_respecting ladder, resolved-route explicit-roots arm,
   direct/legacy terminals with custom-CA fallback and reuse
   fallback marking, base builder option ordering),
   request.rs whole (EncodedJsonBody private/omit/trace arms,
   prepare/into_prepared compression and content headers),
   response.rs whole (permit-checked consumption, error_for_
   status arms, bytes_stream, PolicyBody revocation frame,
   unmanaged From arms), error.rs + retry_after.rs whole
   (TransportError/StreamError Display, retry_after capture,
   deadline/remaining with checked addition).  Transport,
   clock and span context are host callbacks with the same
   ordering.  Overlap registered only: header/proxy policy
   from Codex_http_client, draft replay from the round-40
   host/endpoint module, zstd from Codex_http_engine, retry
   deadline shaping from Codex_retry; nothing replaced.
   ococ overlap unchanged. *)

module H = Codex_http_client
module J = Codex_json

let registry =
  [
    "header map from into http";
    "header map request id accessors";
    "header map text first unreadable";
    "header map authorization encoded active";
    "header map imagegen request id";
    "header map preferred ladder";
    "header map copy grouped order";
    "header map summary entries sensitive";
    "header map summary display none";
    "header map summary debug map";
    "client new direct logging enabled";
    "client new without logging";
    "client without logging routed";
    "client from parts";
    "client has default headers";
    "client verb builders";
    "client request backend dispatch";
    "client request logging enabled";
    "client apply default headers";
    "transport execute log arms";
    "transport execute defaults trace extend";
    "transport log response fields";
    "transport log error summary fields";
    "client trace injector skip invalid";
    "request builder direct routed";
    "request builder debug redacted";
    "request builder map short circuit";
    "request builder protects sensitive";
    "request builder same origin gate";
    "request builder headers replace queue";
    "request builder header validation";
    "request builder bearer sensitive";
    "request builder timeout version";
    "request builder json content type";
    "request builder query empty removal";
    "request builder body stream";
    "request builder send dispatch";
    "builder defaults";
    "builder factory build client";
    "builder factory build without logging";
    "builder build with tls fallback pool";
    "builder macos rustls alpn";
    "builder http2 prior rustls";
    "builder setters pool reuse headers";
    "builder redirect tracking follows";
    "builder keepalive connect timeout";
    "builder cookie store arms";
    "builder build respecting pool gate";
    "builder build respecting direct route";
    "builder build resolved explicit roots";
    "builder build direct terminal";
    "builder legacy fallback terminals";
    "builder custom ca fallback reuse mark";
    "builder into reqwest parts";
    "builder reqwest proxy routing";
    "builder base option ordering";
    "builder base tls backend arms";
    "builder base redirect cookie arms";
    "request encoded json debug arms";
    "request encoded json private trace";
    "request body json accessor";
    "request new with json compression";
    "request into prepared stored bytes";
    "request prepare private rejection";
    "request prepare raw compression error";
    "request prepare encoded content headers";
    "response codex headers permit";
    "response bytes text json chunk";
    "response error for status arms";
    "response bytes stream permit";
    "response policy body revocation";
    "response policy body size hint";
    "response from reqwest unmanaged";
    "error transport display arms";
    "error transport retry after only http";
    "error stream display arms";
    "retry after from delay checked";
    "retry after from headers first";
    "retry after delta and date";
    "retry after deadline remaining";
  ]

let registry_count = List.length registry

(* ---------- header map (header_map.rs) ---------- *)

type header_value = { value_text : string; value_sensitive : bool }

let header_value text = { value_text = text; value_sensitive = false }
let sensitive_header_value text = { value_text = text; value_sensitive = true }

(* http::HeaderValue::to_str: visible ASCII only (space and tab
   are not visible, obs-text is unreadable). *)
let header_value_to_str value =
  if
    String.for_all
      (fun c -> let code = Char.code c in code >= 33 && code <= 126)
      value.value_text
  then Some value.value_text
  else None

(* HeaderMap storage: names canonical lowercase, insertion
   order retained, duplicates retained. *)
type header_map = (string * header_value) list

let canonical_name name = String.lowercase_ascii name

let header_map_append map name value =
  map @ [ (canonical_name name, value) ]

let header_map_insert map name value =
  let name = canonical_name name in
  List.filter (fun (key, _) -> canonical_name key <> name) map @ [ (name, value) ]

let header_map_remove map name =
  let name = canonical_name name in
  List.filter (fun (key, _) -> canonical_name key <> name) map

let header_map_get map name =
  let name = canonical_name name in
  List.find_map (fun (key, value) -> if canonical_name key = name then Some value else None) map

let header_map_get_all map name =
  let name = canonical_name name in
  List.filter_map
    (fun (key, value) -> if canonical_name key = name then Some value else None)
    map

let header_map_contains map name = header_map_get map name <> None

let header_map_keys map =
  List.fold_left
    (fun keys (key, _) -> if List.mem key keys then keys else keys @ [ key ])
    [] map

(* HeaderMap::extend appends every pair. *)
let header_map_extend map other =
  List.fold_left (fun acc (name, value) -> header_map_append acc name value) map
    other

(* HeaderMap equality: same names with the same value lists,
   regardless of entry order; sensitive flags ride along. *)
let header_map_equal left right =
  List.sort compare (header_map_keys left)
  = List.sort compare (header_map_keys right)
  && List.for_all
       (fun name -> header_map_get_all left name = header_map_get_all right name)
       (header_map_keys left)

let header_map_from_http map = map
let header_map_into_http map = map

let request_ids =
  [
    ("request_id", "x-request-id");
    ("oai_request_id", "x-oai-request-id");
    ("openai_request_id", "x-openai-request-id");
    ("ms_request_id", "x-ms-request-id");
    ("cf_ray", "cf-ray");
  ]

let request_id_value_of value =
  match header_value_to_str value with
  | Some id when id <> "" -> Some id
  | _ -> None

let codex_header_text map name =
  match header_map_get map name with
  | Some value -> header_value_to_str value
  | None -> None

let codex_request_id map name =
  match header_map_get map name with
  | Some value -> request_id_value_of value
  | None -> None

let request_id map = codex_request_id map "x-request-id"
let oai_request_id map = codex_request_id map "x-oai-request-id"
let openai_request_id map = codex_request_id map "x-openai-request-id"
let ms_request_id map = codex_request_id map "x-ms-request-id"
let cf_ray map = codex_request_id map "cf-ray"

let authorization_error map = codex_header_text map "x-openai-authorization-error"
let encoded_error_json map = codex_header_text map "x-error-json"
let active_limit map = codex_header_text map "x-codex-active-limit"

let imagegen_request_id map =
  codex_request_id map "x-codex-imagegen-request-id"

let preferred_request_id map =
  match request_id map with
  | Some _ as id -> id
  | None -> (
      match oai_request_id map with
      | Some _ as id -> id
      | None -> (
          match openai_request_id map with
          | Some _ as id -> id
          | None -> ms_request_id map))

(* Retain all occurrences, grouped in REQUEST_IDS order under
   the canonical name. *)
let copy_request_id_headers map =
  List.concat_map
    (fun (_, name) ->
      List.map (fun value -> (name, value)) (header_map_get_all map name))
    request_ids

let request_id_summary_entries map =
  List.filter_map
    (fun (field, name) ->
      match header_map_get map name with
      | Some value when not value.value_sensitive -> (
          match request_id_value_of value with
          | Some id -> Some (field, name, id)
          | None -> None)
      | _ -> None)
    request_ids

let request_id_summary_record map =
  List.map
    (fun (field, _, id) -> (field, id))
    (request_id_summary_entries map)

let request_id_summary_to_string map =
  match request_id_summary_entries map with
  | [] -> "none"
  | entries ->
      String.concat ", "
        (List.map (fun (_, name, id) -> name ^ ": " ^ id) entries)

let request_id_summary_debug map =
  let entries =
    List.map
      (fun (_, name, id) -> Printf.sprintf "%S: %S" name id)
      (request_id_summary_entries map)
  in
  "{" ^ String.concat ", " entries ^ "}"

(* Production agreement: Codex_http_client accessors over plain
   pairs (sensitive flags do not ride there). *)
let production_agrees pairs =
  let map = List.map (fun (name, text) -> (canonical_name name, header_value text)) pairs in
  preferred_request_id map = H.preferred_request_id pairs
  && copy_request_id_headers map
     = List.map
         (fun (name, text) -> (canonical_name name, header_value text))
         (H.copy_request_id_headers pairs)

(* ---------- client.rs ---------- *)

type request_logging = Logging_enabled | Logging_disabled

let request_logging_default = Logging_enabled

type transport_client = {
  inner_id : string;
  transport_logging : request_logging;
  transport_default_headers : header_map;
}

let transport_client_new inner_id logging default_headers =
  {
    inner_id;
    transport_logging = logging;
    transport_default_headers = default_headers;
  }

let transport_client_debug client =
  Printf.sprintf "TransportClient { request_logging: %s, .. }"
    (match client.transport_logging with
    | Logging_enabled -> "Enabled"
    | Logging_disabled -> "Disabled")

type routed_pool = {
  pool_id : string;
  mutable pool_logging : request_logging;
  pool_default_headers : header_map;
  pool_protects_sensitive : bool;
}

type http_client_backend =
  | Direct_backend of transport_client
  | Routed_backend of routed_pool

type http_client = { backend : http_client_backend }

let http_client_new inner_id =
  {
    backend =
      Direct_backend (transport_client_new inner_id Logging_enabled []);
  }

let http_client_without_request_logging client =
  match client.backend with
  | Direct_backend transport ->
      {
        backend =
          Direct_backend
            { transport with transport_logging = Logging_disabled };
      }
  | Routed_backend pool ->
      (* Arc::make_mut: the caller's pool copy is mutated. *)
      pool.pool_logging <- Logging_disabled;
      client

let http_client_new_without_request_logging inner_id =
  http_client_without_request_logging (http_client_new inner_id)

let http_client_from_parts inner_id logging default_headers =
  {
    backend =
      Direct_backend (transport_client_new inner_id logging default_headers);
  }

let http_client_has_default_headers client headers =
  match client.backend with
  | Direct_backend transport ->
      header_map_equal transport.transport_default_headers headers
  | Routed_backend pool -> header_map_equal pool.pool_default_headers headers

let http_client_request_logging_enabled client =
  match client.backend with
  | Direct_backend transport -> transport.transport_logging = Logging_enabled
  | Routed_backend pool -> pool.pool_logging = Logging_enabled

(* apply_default_headers: a default name already present (any
   value) is skipped whole; otherwise every default value is
   appended in order. *)
let apply_default_headers headers defaults =
  List.fold_left
    (fun headers name ->
      if header_map_contains headers name then headers
      else
        List.fold_left
          (fun acc value -> header_map_append acc name value)
          headers (header_map_get_all defaults name))
    headers (header_map_keys defaults)

(* HeaderMapInjector::set: invalid name or value is skipped;
   a valid pair inserts (replaces). *)
let header_name_valid name =
  name <> ""
  && String.for_all
       (fun c ->
         (c >= 'a' && c <= 'z')
         || (c >= 'A' && c <= 'Z')
         || (c >= '0' && c <= '9')
         || String.contains "!#$%&'*+-.^_`|~" c)
       name

let header_value_valid text =
  String.for_all
    (fun c ->
      let code = Char.code c in
      code = 9 || (code >= 32 && code <= 126) || code >= 128)
    text

let trace_headers_inject pairs =
  List.fold_left
    (fun map (name, text) ->
      if header_name_valid name && header_value_valid text then
        header_map_insert map name (header_value text)
      else map)
    [] pairs

type wire_request = {
  wire_method : string;
  wire_url : string;
  wire_headers : header_map;
  wire_body : string option;
  wire_timeout_ms : int64 option;
  wire_version : string;
}

type wire_response = {
  response_status : int;
  response_headers : header_map;
  response_version : string;
  response_body : string;
}

type wire_error = {
  error_status : int option;
  error_message : string;
  error_is_timeout : bool;
  error_is_connect : bool;
}

(* execute_without_request_logging: defaults first, then trace
   headers extend (append) over them. *)
let transport_execute_without_logging client ~trace request ~send =
  let headers = apply_default_headers request.wire_headers client.transport_default_headers in
  let headers = header_map_extend headers (trace_headers_inject trace) in
  send { request with wire_headers = headers }

let transport_log_response client ~log meth url response =
  if client.transport_logging = Logging_enabled then
    log
      (Printf.sprintf
         "Request completed method=%s url=%s status=%d headers=%s version=%s"
         meth url response.response_status
         (String.concat ", "
            (List.map
               (fun (name, value) -> name ^ ": " ^ value.value_text)
               response.response_headers))
         response.response_version)

let transport_log_error client ~log meth url error =
  if client.transport_logging = Logging_enabled then
    log
      (Printf.sprintf "Request failed method=%s url=%s status=%s error=%s" meth
         url
         (match error.error_status with
         | Some status -> string_of_int status
         | None -> "None")
         error.error_message)

let transport_log_error_summary client ~log meth url error =
  if client.transport_logging = Logging_enabled then
    log
      (Printf.sprintf
         "Request failed method=%s url=%s status=%s is_timeout=%b \
          is_connect=%b"
         meth url
         (match error.error_status with
         | Some status -> string_of_int status
         | None -> "None")
         error.error_is_timeout error.error_is_connect)

(* execute: method/url captured before send; exactly one of
   the response/error log arms runs after. *)
let transport_execute client ~trace ~log request ~send =
  let meth = request.wire_method and url = request.wire_url in
  match transport_execute_without_logging client ~trace request ~send with
  | Ok response ->
      transport_log_response client ~log meth url response;
      Ok response
  | Error error ->
      transport_log_error client ~log meth url error;
      Error error

(* ---------- request_builder.rs ---------- *)

type http_error =
  | Http_request_error of string
  | Http_build_error of string
  | Http_transport_error of wire_error

let http_error_to_string = function
  | Http_request_error message -> message
  | Http_build_error message -> message
  | Http_transport_error error -> error.error_message

type header_update =
  | Replace_headers of header_map
  | Append_header of string * header_value

type request_draft = {
  draft_method : string;
  draft_url : string;
  draft_updates : header_update list;
  draft_body : string option;
  draft_body_streaming : bool;
  draft_timeout_ms : int64 option;
  draft_version : string;
  draft_same_origin_only : bool;
  draft_private_body : bool;
}

type request_builder = {
  builder_backend : http_client_backend;
  builder_request : (request_draft, http_error) result;
}

(* RequestDraft::new: IntoUrl failure is HttpError::Request;
   an unparseable URL never reaches the queue. *)
let request_draft_new meth url =
  match H.parse_url url with
  | None -> Error (Http_request_error ("builder error: invalid url: " ^ url))
  | Some _ ->
      Ok
        {
          draft_method = meth;
          draft_url = url;
          draft_updates = [ Replace_headers [] ];
          draft_body = None;
          draft_body_streaming = false;
          draft_timeout_ms = None;
          draft_version = "HTTP/1.1";
          draft_same_origin_only = false;
          draft_private_body = false;
        }

let request_builder_direct client meth url =
  {
    builder_backend = Direct_backend client;
    builder_request = request_draft_new meth url;
  }

let request_builder_routed pool meth url =
  {
    builder_backend = Routed_backend pool;
    builder_request = request_draft_new meth url;
  }

let http_client_request client meth url =
  match client.backend with
  | Direct_backend transport -> request_builder_direct transport meth url
  | Routed_backend pool -> request_builder_routed pool meth url

let http_client_get client url = http_client_request client "GET" url
let http_client_head client url = http_client_request client "HEAD" url
let http_client_post client url = http_client_request client "POST" url
let http_client_delete client url = http_client_request client "DELETE" url

let request_builder_debug builder =
  let meth =
    match builder.builder_request with
    | Ok draft -> Printf.sprintf "Some(%S)" draft.draft_method
    | Error _ -> "None"
  in
  Printf.sprintf "RequestBuilder { method: %s, url: \"<redacted>\", .. }" meth

(* map: an already-failed builder stays failed; the update
   closure does not run. *)
let request_builder_map builder update =
  match builder.builder_request with
  | Error _ -> builder
  | Ok draft -> { builder with builder_request = update draft }

let request_builder_protects_sensitive_headers builder =
  match builder.builder_backend with
  | Routed_backend pool -> pool.pool_protects_sensitive
  | Direct_backend _ -> false

let request_builder_same_origin_redirects_only builder =
  let protected = request_builder_protects_sensitive_headers builder in
  request_builder_map builder (fun draft ->
      if not protected then
        Error
          (Http_build_error
             "same-origin redirects require sensitive header protection")
      else Ok { draft with draft_same_origin_only = true })

let request_builder_headers builder headers =
  request_builder_map builder (fun draft ->
      Ok
        {
          draft with
          draft_updates = draft.draft_updates @ [ Replace_headers headers ];
        })

(* http crate conversion errors, verbatim Display. *)
let header_name_error = "invalid HTTP header name"
let header_value_error = "failed to parse header value"

let request_builder_header builder name text =
  request_builder_map builder (fun draft ->
      if not (header_name_valid name) then
        Error (Http_build_error header_name_error)
      else if not (header_value_valid text) then
        Error (Http_build_error header_value_error)
      else
        Ok
          {
            draft with
            draft_updates =
              draft.draft_updates
              @ [ Append_header (canonical_name name, header_value text) ];
          })

let request_builder_bearer_auth builder token =
  request_builder_map builder (fun draft ->
      let text = "Bearer " ^ token in
      if not (header_value_valid text) then
        Error (Http_build_error header_value_error)
      else
        Ok
          {
            draft with
            draft_updates =
              draft.draft_updates
              @ [ Append_header ("authorization", sensitive_header_value text) ];
          })

let request_builder_timeout builder timeout_ms =
  request_builder_map builder (fun draft ->
      Ok { draft with draft_timeout_ms = Some timeout_ms })

let request_builder_version builder version =
  request_builder_map builder (fun draft ->
      Ok { draft with draft_version = version })

(* json: serialize first (failure queues nothing), then append
   application/json only when no queued update already carries
   a content-type, then replace the body. *)
let request_builder_json builder json =
  request_builder_map builder (fun draft ->
      let body = J.to_string json in
      let has_content_type =
        List.exists
          (function
            | Replace_headers headers ->
                header_map_contains headers "content-type"
            | Append_header (name, _) -> name = "content-type")
          draft.draft_updates
      in
      let updates =
        if has_content_type then draft.draft_updates
        else
          draft.draft_updates
          @ [
              Append_header
                ("content-type", header_value "application/json");
            ]
      in
      Ok { draft with draft_updates = updates; draft_body = Some body })

(* serde_urlencoded query_pairs_mut: form encoding, appended
   after any existing query; an empty result query is removed
   (set_query(None)) so no trailing '?' survives. *)
let form_encode text =
  let buffer = Buffer.create (String.length text) in
  String.iter
    (fun c ->
      match c with
      | 'A' .. 'Z' | 'a' .. 'z' | '0' .. '9' | '*' | '-' | '.' | '_' ->
          Buffer.add_char buffer c
      | ' ' -> Buffer.add_char buffer '+'
      | c -> Buffer.add_string buffer (Printf.sprintf "%%%02X" (Char.code c)))
    text;
  Buffer.contents buffer

let request_builder_query builder pairs =
  request_builder_map builder (fun draft ->
      let encoded =
        String.concat "&"
          (List.map
             (fun (key, value) -> form_encode key ^ "=" ^ form_encode value)
             pairs)
      in
      let url = draft.draft_url in
      let base, existing =
        match String.index_opt url '?' with
        | Some index ->
            ( String.sub url 0 index,
              Some (String.sub url (index + 1) (String.length url - index - 1))
            )
        | None -> (url, None)
      in
      let query =
        match (existing, encoded) with
        | Some existing, "" -> existing
        | Some existing, encoded -> existing ^ "&" ^ encoded
        | None, encoded -> encoded
      in
      let url = if query = "" then base else base ^ "?" ^ query in
      Ok { draft with draft_url = url })

let request_builder_body builder body =
  request_builder_map builder (fun draft ->
      Ok { draft with draft_body = Some body; draft_body_streaming = false })

(* body_stream wraps: same bytes, no longer replayable. *)
let request_builder_body_stream builder chunks =
  request_builder_map builder (fun draft ->
      Ok
        {
          draft with
          draft_body = Some (String.concat "" chunks);
          draft_body_streaming = true;
        })

(* Draft build replay (round 40): Replace applies reqwest
   headers() semantics (insert per name), Append appends. *)
let request_draft_build draft =
  let headers =
    List.fold_left
      (fun headers update ->
        match update with
        | Replace_headers replacement ->
            List.fold_left
              (fun acc name ->
                let values = header_map_get_all replacement name in
                let acc = header_map_remove acc name in
                List.fold_left
                  (fun acc value -> header_map_append acc name value)
                  acc values)
              headers (header_map_keys replacement)
        | Append_header (name, value) -> header_map_append headers name value)
      [] draft.draft_updates
  in
  {
    wire_method = draft.draft_method;
    wire_url = draft.draft_url;
    wire_headers = headers;
    wire_body = draft.draft_body;
    wire_timeout_ms = draft.draft_timeout_ms;
    wire_version = draft.draft_version;
  }

(* send: routed pools select transport at send time; direct
   builds then executes.  A queued error short-circuits both. *)
let request_builder_send builder ~pool_send ~direct_send =
  match builder.builder_request with
  | Error error -> Error error
  | Ok draft -> (
      match builder.builder_backend with
      | Routed_backend pool -> pool_send pool draft
      | Direct_backend client -> direct_send client (request_draft_build draft))

(* ---------- client_builder.rs ---------- *)

type tls_backend_kind =
  | Tls_transport_default
  | Tls_rustls
  | Tls_macos_rustls of string list (* ALPN protocols *)

type client_tls_config = {
  tls_root_certificate : string option;
  tls_client_identity : string option;
}

let client_tls_config_default =
  { tls_root_certificate = None; tls_client_identity = None }

type builder_state = {
  state_http2_prior_knowledge : bool;
  state_http2_keep_alive : (int64 * int64) option;
  state_disable_pool_idle_timeout : bool;
  state_default_headers : header_map option;
  state_follow_redirects : bool;
  state_redirect_observed : bool ref option;
  state_connect_timeout_ms : int64 option;
  state_chatgpt_cookie_store_flag : bool;
  state_chatgpt_cookie_store : string option;
  state_request_logging : request_logging;
  state_tls_backend : tls_backend_kind;
  state_reuse_key : (string * bool ref) option; (* routing, fallback *)
  state_tls : client_tls_config;
  state_unix_socket : string option;
  state_windows_proxy_pipe : string option;
}

let builder_default =
  {
    state_http2_prior_knowledge = false;
    state_http2_keep_alive = None;
    state_disable_pool_idle_timeout = false;
    state_default_headers = None;
    state_follow_redirects = true;
    state_redirect_observed = None;
    state_connect_timeout_ms = None;
    state_chatgpt_cookie_store_flag = false;
    state_chatgpt_cookie_store = None;
    state_request_logging = Logging_enabled;
    state_tls_backend = Tls_transport_default;
    state_reuse_key = None;
    state_tls = client_tls_config_default;
    state_unix_socket = None;
    state_windows_proxy_pipe = None;
  }

let builder_new () = builder_default

let builder_http2_prior_knowledge state =
  {
    state with
    state_tls_backend = Tls_rustls;
    state_http2_prior_knowledge = true;
  }

let builder_without_pool_idle_timeout state =
  { state with state_disable_pool_idle_timeout = true }

let builder_with_reuse_key state key = { state with state_reuse_key = Some key }

let builder_default_headers state headers =
  { state with state_default_headers = Some headers }

let builder_without_redirects state =
  { state with state_follow_redirects = false }

let builder_with_redirect_tracking state flag =
  { state with state_redirect_observed = Some flag }

let builder_follows_redirects state = state.state_follow_redirects

let builder_request_logging_enabled state =
  state.state_request_logging = Logging_enabled

let builder_with_rustls_tls state = { state with state_tls_backend = Tls_rustls }

let builder_http2_keep_alive state interval_ms timeout_ms =
  { state with state_http2_keep_alive = Some (interval_ms, timeout_ms) }

let builder_connect_timeout state timeout_ms =
  { state with state_connect_timeout_ms = Some timeout_ms }

let builder_with_chatgpt_cloudflare_cookie_store state =
  { state with state_chatgpt_cookie_store_flag = true }

let builder_with_chatgpt_cookies state factory_cookie_store =
  {
    state with
    state_chatgpt_cookie_store_flag = true;
    state_chatgpt_cookie_store = factory_cookie_store;
  }

let builder_without_request_logging state =
  { state with state_request_logging = Logging_disabled }

let builder_with_windows_proxy_pipe state path =
  { state with state_windows_proxy_pipe = Some path }

(* The reqwest builder option sequence base_reqwest_builder
   applies, in upstream order. *)
let builder_base_options state =
  let options = ref [] in
  let push option = options := option :: !options in
  (match state.state_reuse_key with
  | Some ("direct", _) -> push "no_proxy(reuse-key)"
  | _ -> ());
  (match state.state_unix_socket with
  | Some path -> push ("unix_socket(" ^ path ^ ")")
  | None -> ());
  (match state.state_windows_proxy_pipe with
  | Some path -> push ("windows_named_pipe(" ^ path ^ ")")
  | None -> ());
  if state.state_disable_pool_idle_timeout then push "pool_idle_timeout(None)";
  if state.state_http2_prior_knowledge then push "http2_prior_knowledge";
  (match state.state_http2_keep_alive with
  | Some (interval, timeout) ->
      push
        (Printf.sprintf "http2_keep_alive_interval(%Ld)" interval);
      push (Printf.sprintf "http2_keep_alive_timeout(%Ld)" timeout)
  | None -> ());
  (match state.state_tls_backend with
  | Tls_macos_rustls alpn ->
      push ("use_preconfigured_tls(alpn=" ^ String.concat "," alpn ^ ")")
  | Tls_transport_default when state.state_tls.tls_client_identity = None -> ()
  | Tls_rustls | Tls_transport_default ->
      push "ensure_rustls_crypto_provider";
      push "use_rustls_tls");
  (match state.state_tls.tls_root_certificate with
  | Some _ ->
      push "tls_built_in_root_certs(false)";
      push "add_root_certificate"
  | None -> ());
  (match state.state_tls.tls_client_identity with
  | Some _ ->
      push "identity";
      push "https_only(true)"
  | None -> ());
  if not state.state_follow_redirects then push "redirect(Policy::none)"
  else if state.state_redirect_observed <> None then
    push "redirect(Policy::custom tracking)";
  (match state.state_connect_timeout_ms with
  | Some timeout -> push (Printf.sprintf "connect_timeout(%Ld)" timeout)
  | None -> ());
  if state.state_chatgpt_cookie_store_flag then
    push
      (match state.state_chatgpt_cookie_store with
      | Some store -> "cookie_provider(" ^ store ^ ")"
      | None -> "with_chatgpt_cloudflare_cookie_store");
  List.rev !options

type proxy_routing = Routing_transport_default | Routing_direct

let builder_reqwest_options state routing =
  builder_base_options state
  @ (match routing with
    | Routing_transport_default -> []
    | Routing_direct -> [ "no_proxy" ])

let builder_into_parts state =
  ( builder_base_options state,
    state.state_request_logging,
    Option.value state.state_default_headers ~default:[] )

(* Terminals over host construction callbacks. *)
type builder_host = {
  host_build_with_custom_ca :
    string list -> (string, string) result;
  host_build_plain : string list -> (string, string) result;
  host_new_client : unit -> string;
  host_warn : string -> unit;
}

let builder_build_direct state host =
  let options = builder_reqwest_options state Routing_direct in
  match host.host_build_with_custom_ca options with
  | Ok inner ->
      Ok
        (http_client_from_parts inner state.state_request_logging
           (Option.value state.state_default_headers ~default:[]))
  | Error error -> Error error

(* build_with_custom_ca_fallback_using: custom-CA failure marks
   the reuse key, warns twice at most, and degrades builder ->
   plain build -> Client::new. *)
let builder_build_with_custom_ca_fallback state routing host =
  let options = builder_reqwest_options state routing in
  let inner =
    match host.host_build_with_custom_ca options with
    | Ok inner -> inner
    | Error error ->
        (match state.state_reuse_key with
        | Some (_, fallback) -> fallback := true
        | None -> ());
        host.host_warn
          "event codex.http_client.custom_ca_fallback: HTTP client fell \
           back to system root certificates";
        host.host_warn
          ("failed to build HTTP client with custom CA: " ^ error);
        (match host.host_build_plain options with
        | Ok inner -> inner
        | Error fallback_error ->
            host.host_warn
              ("failed to build fallback HTTP client: " ^ fallback_error);
            host.host_new_client ())
  in
  transport_client_new inner state.state_request_logging
    (Option.value state.state_default_headers ~default:[])

let builder_build_with_transport_default_fallback state host =
  {
    backend =
      Direct_backend
        (builder_build_with_custom_ca_fallback state
           Routing_transport_default host);
  }

let builder_build_direct_with_fallback state host =
  {
    backend =
      Direct_backend
        (builder_build_with_custom_ca_fallback state Routing_direct host);
  }

(* build_respecting_outbound_proxy_policy ladder. *)
type factory_view = {
  factory_managed : bool;
  factory_protects_sensitive : bool;
  factory_cookie_store : string option;
  factory_resolve_route : string -> string;
  factory_windows_can_authenticate : string -> string -> bool;
}

type build_outcome =
  | Build_pooled of builder_state * string (* route class *)
  | Build_pooled_initial_route of builder_state * string * string
  | Build_direct_client of http_client
  | Build_failed of string

let builder_build_respecting state factory request_url route_class ~build_route =
  if factory.factory_managed || factory.factory_protects_sensitive then
    Build_pooled (state, route_class)
  else
    let route = factory.factory_resolve_route request_url in
    if factory.factory_windows_can_authenticate request_url route then
      Build_pooled_initial_route (state, route_class, route)
    else
      let state =
        { state with state_chatgpt_cookie_store = factory.factory_cookie_store }
      in
      let options, logging, default_headers = builder_into_parts state in
      match build_route options route_class route with
      | Ok inner ->
          Build_direct_client
            (http_client_from_parts inner logging default_headers)
      | Error error -> Build_failed error

(* build_for_resolved_route: explicit roots bypass the custom
   CA builder and surface ExplicitTls wording. *)
let builder_build_for_resolved_route state factory route_class route
    ~configure_route ~build_route =
  let state =
    { state with state_chatgpt_cookie_store = factory.factory_cookie_store }
  in
  let explicit_roots = state.state_tls.tls_root_certificate <> None in
  let options, logging, default_headers = builder_into_parts state in
  let built =
    if explicit_roots then
      match configure_route options route_class route with
      | Error error -> Error error
      | Ok configured -> (
          match build_route configured route_class route with
          | Ok inner -> Ok inner
          | Error error ->
              Error
                ("Failed to build HTTP client with explicit TLS \
                  configuration: "
                ^ error))
    else build_route options route_class route
  in
  match built with
  | Ok inner -> Ok (transport_client_new inner logging default_headers)
  | Error error -> Error error

(* build_with_tls: strict pooled client with TLS fallback. *)
let builder_build_with_tls state route_class tls =
  let state = { state with state_tls = tls } in
  (state, route_class, true (* with_tls_backend_fallback *))

(* build_with_macos_rustls: platform verifier, h2+http/1.1
   ALPN, no fallback retry (already rustls). *)
let builder_build_with_macos_rustls state route_class ~platform_config =
  match platform_config with
  | Error error -> Error error
  | Ok () ->
      let state =
        {
          state with
          state_tls_backend = Tls_macos_rustls [ "h2"; "http/1.1" ];
        }
      in
      Ok (state, route_class, false)

let factory_build_client factory request_url route_class ~build_route =
  builder_build_respecting (builder_new ()) factory request_url route_class
    ~build_route

let factory_build_client_without_request_logging factory request_url route_class
    ~build_route =
  builder_build_respecting
    (builder_without_request_logging (builder_new ()))
    factory request_url route_class ~build_route

(* Production agreement: builder defaults. *)
let production_builder_agrees =
  let production = H.default_http_client_builder in
  production.H.follow_redirects = builder_default.state_follow_redirects
  && production.H.request_logging
     = builder_request_logging_enabled builder_default
  && production.H.http2_prior_knowledge
     = builder_default.state_http2_prior_knowledge

(* ---------- request.rs ---------- *)

type encoded_json_body = {
  encoded_bytes : string;
  encoded_trace_bytes : string option;
  encoded_prepared : bool;
  encoded_private : bool;
  encoded_omit_from_logs : bool;
}

let encoded_json_encode json =
  {
    encoded_bytes = J.to_string json;
    encoded_trace_bytes = None;
    encoded_prepared = false;
    encoded_private = false;
    encoded_omit_from_logs = false;
  }

let encoded_json_as_bytes body = body.encoded_bytes
let encoded_json_shared_bytes body = body.encoded_bytes

let encoded_json_with_private body json =
  {
    encoded_bytes = json;
    encoded_trace_bytes = Some body.encoded_bytes;
    encoded_prepared = false;
    encoded_private = true;
    encoded_omit_from_logs = body.encoded_omit_from_logs;
  }

let encoded_json_omit_from_logs body =
  { body with encoded_omit_from_logs = true }

let encoded_json_trace_bytes body =
  if body.encoded_omit_from_logs then "<redacted>"
  else Option.value body.encoded_trace_bytes ~default:body.encoded_bytes

let encoded_json_debug body =
  if body.encoded_private || body.encoded_omit_from_logs then
    Printf.sprintf "EncodedJsonBody { byte_len: %d, .. }"
      (String.length body.encoded_bytes)
  else
    Printf.sprintf
      "EncodedJsonBody { bytes: %S, trace_bytes: %s, prepared: %b }"
      body.encoded_bytes
      (match body.encoded_trace_bytes with
      | Some trace -> Printf.sprintf "Some(%S)" trace
      | None -> "None")
      body.encoded_prepared

type request_compression = Compression_none | Compression_zstd

type request_body_kind =
  | Body_json of J.t
  | Body_encoded_json of encoded_json_body
  | Body_raw of string

let request_body_json = function Body_json json -> Some json | _ -> None

type prepared_request_body = {
  prepared_headers : header_map;
  prepared_body : string option;
}

let prepared_body_bytes prepared = Option.value prepared.prepared_body ~default:""

type codex_request = {
  request_method : string;
  request_url : string;
  request_headers : header_map;
  request_body : request_body_kind option;
  request_compression : request_compression;
  request_timeout_ms : int64 option;
  request_response_body_limit : int option;
}

let codex_request_new meth url =
  {
    request_method = meth;
    request_url = url;
    request_headers = [];
    request_body = None;
    request_compression = Compression_none;
    request_timeout_ms = None;
    request_response_body_limit = None;
  }

(* with_json: serialization failure leaves body None. *)
let codex_request_with_json request json =
  { request with request_body = Some (Body_json json) }

let codex_request_with_compression request compression =
  { request with request_compression = compression }

let codex_request_has_private_body request =
  match request.request_body with
  | Some (Body_encoded_json body) -> body.encoded_private
  | _ -> false

let prepare_encoded_json request headers body ~compress =
  if body.encoded_prepared then
    Ok { prepared_headers = headers; prepared_body = Some body.encoded_bytes }
  else
    let compressed =
      match request.request_compression with
      | Compression_none -> Ok (body.encoded_bytes, headers)
      | Compression_zstd ->
          if header_map_contains headers "content-encoding" then
            Error
              "request compression was requested but content-encoding is \
               already set"
          else
            Ok
              ( compress body.encoded_bytes,
                header_map_insert headers "content-encoding"
                  (header_value "zstd") )
    in
    match compressed with
    | Error error -> Error error
    | Ok (bytes, headers) ->
        let headers =
          if header_map_contains headers "content-type" then headers
          else
            header_map_insert headers "content-type"
              (header_value "application/json")
        in
        Ok { prepared_headers = headers; prepared_body = Some bytes }

let prepare_wire_body request ~compress =
  match request.request_body with
  | Some (Body_raw raw) ->
      if request.request_compression <> Compression_none then
        Error "request compression cannot be used with raw bodies"
      else
        Ok
          {
            prepared_headers = request.request_headers;
            prepared_body = Some raw;
          }
  | Some (Body_json json) ->
      prepare_encoded_json request request.request_headers
        (encoded_json_encode json) ~compress
  | Some (Body_encoded_json body) ->
      prepare_encoded_json request request.request_headers body ~compress
  | None ->
      Ok
        {
          prepared_headers = request.request_headers;
          prepared_body = None;
        }

let codex_request_prepare_body_for_send request ~compress =
  if codex_request_has_private_body request then
    Error "private JSON requires Request::into_prepared"
  else prepare_wire_body request ~compress

(* into_prepared: exact wire bytes stored once, compression
   cleared, private trace retained, trace bytes only when
   compressing with TRACE enabled and not omitted. *)
let codex_request_into_prepared request ~compress ~trace_enabled =
  let is_json =
    match request.request_body with
    | Some (Body_json _ | Body_encoded_json _) -> true
    | _ -> false
  in
  let omit_from_logs =
    match request.request_body with
    | Some (Body_encoded_json body) -> body.encoded_omit_from_logs
    | _ -> false
  in
  let private_trace =
    match request.request_body with
    | Some (Body_encoded_json body) when body.encoded_private ->
        body.encoded_trace_bytes
    | _ -> None
  in
  let is_private = private_trace <> None in
  let trace_bytes =
    if is_private then private_trace
    else if
      (not omit_from_logs)
      && request.request_compression <> Compression_none
      && trace_enabled
    then
      match request.request_body with
      | Some (Body_json json) -> Some (J.to_string json)
      | Some (Body_encoded_json body) -> Some body.encoded_bytes
      | Some (Body_raw _) | None -> None
    else None
  in
  match prepare_wire_body request ~compress with
  | Error error -> Error error
  | Ok prepared ->
      let body =
        match (is_json, prepared.prepared_body) with
        | true, Some bytes ->
            Some
              (Body_encoded_json
                 {
                   encoded_bytes = bytes;
                   encoded_trace_bytes = trace_bytes;
                   encoded_prepared = true;
                   encoded_private = is_private;
                   encoded_omit_from_logs = omit_from_logs;
                 })
        | false, Some bytes -> Some (Body_raw bytes)
        | _, None -> None
      in
      Ok
        {
          request with
          request_headers = prepared.prepared_headers;
          request_body = body;
          request_compression = Compression_none;
        }

type codex_response = {
  codex_status : int;
  codex_headers : header_map;
  codex_body : string;
}

(* ---------- response.rs ---------- *)

type network_permit = { permit_revoked : bool ref; permit_managed : bool }

let unmanaged_permit = { permit_revoked = ref false; permit_managed = false }

let permit_check permit =
  if permit.permit_managed && !(permit.permit_revoked) then
    Error "application network permission was revoked"
  else Ok ()

(* permit.run: revocation wins biased over a ready operation
   only when already revoked at poll time. *)
let permit_run permit operation =
  match permit_check permit with
  | Error error -> Error error
  | Ok () -> Ok (operation ())

type http_response = {
  inner_response : wire_response;
  response_permit : network_permit;
}

let http_response_new inner permit =
  { inner_response = inner; response_permit = permit }

let http_response_codex_headers response = response.inner_response.response_headers

let http_response_bytes response ~read =
  match permit_run response.response_permit (fun () -> read response) with
  | Error error -> Error error
  | Ok result -> result

let http_response_text response ~read = http_response_bytes response ~read
let http_response_json response ~read = http_response_bytes response ~read
let http_response_chunk response ~read = http_response_bytes response ~read

(* error_for_status: permit check precedes the status check. *)
let http_response_error_for_status response =
  match permit_check response.response_permit with
  | Error error -> Error error
  | Ok () ->
      if
        response.inner_response.response_status >= 400
        && response.inner_response.response_status < 600
      then
        Error
          (Printf.sprintf "HTTP status client error (%d)"
             response.inner_response.response_status)
      else Ok response

let http_response_error_for_status_ref response =
  match http_response_error_for_status response with
  | Ok _ -> Ok response
  | Error error -> Error error

(* bytes_stream: each chunk re-runs the permit. *)
let http_response_bytes_stream response chunks =
  let rec go = function
    | [] -> []
    | chunk :: rest -> (
        match permit_run response.response_permit (fun () -> chunk) with
        | Error error -> [ Error error ]
        | Ok chunk -> Ok chunk :: go rest)
  in
  go chunks

(* PolicyBody::poll_frame. *)
type policy_body = {
  mutable policy_inner : string list option;
  policy_permit : network_permit;
  policy_revoked_ready : bool ref;
}

let policy_body_poll_frame body =
  match body.policy_inner with
  | None -> None
  | Some frames ->
      if
        permit_check body.policy_permit <> Ok ()
        || !(body.policy_revoked_ready)
      then (
        body.policy_inner <- None;
        Some (Error "application network permission was revoked"))
      else
        (match frames with
        | [] -> None
        | frame :: rest ->
            body.policy_inner <- Some rest;
            Some (Ok frame))

let policy_body_is_end_stream body =
  match body.policy_inner with None -> true | Some [] -> true | Some _ -> false

let policy_body_size_hint body =
  match body.policy_inner with
  | None -> (0, None)
  | Some frames ->
      (List.fold_left (fun acc frame -> acc + String.length frame) 0 frames, None)

let http_response_into_http_response response =
  {
    policy_inner = Some [ response.inner_response.response_body ];
    policy_permit = response.response_permit;
    policy_revoked_ready = response.response_permit.permit_revoked;
  }

(* From<reqwest::Response>: unmanaged permit, never denied. *)
let http_response_from_inner inner =
  { inner_response = inner; response_permit = unmanaged_permit }

(* ---------- error.rs + retry_after.rs ---------- *)

type retry_after = { retry_deadline_ms : int64 }

type transport_error =
  | Transport_policy of string
  | Transport_http of {
      http_status : int;
      http_url : string option;
      http_headers : header_map option;
      http_body : string option;
      http_retry_after : retry_after option;
    }
  | Transport_retry_limit
  | Transport_timeout
  | Transport_connection of string
  | Transport_network of string
  | Transport_build of string
  | Transport_response_too_large of int

let transport_error_to_string = function
  | Transport_policy message -> message
  | Transport_http { http_status; http_body; _ } ->
      Printf.sprintf "http %d: %s" http_status
        (match http_body with
        | Some body -> Printf.sprintf "Some(%S)" body
        | None -> "None")
  | Transport_retry_limit -> "retry limit reached"
  | Transport_timeout -> "timeout"
  | Transport_connection message -> "connection failed: " ^ message
  | Transport_network message -> "network error: " ^ message
  | Transport_build message -> "request build error: " ^ message
  | Transport_response_too_large max_bytes ->
      Printf.sprintf "response body exceeds the %d byte limit" max_bytes

let transport_error_retry_after = function
  | Transport_http { http_retry_after; _ } -> http_retry_after
  | _ -> None

type stream_error = Stream_failed of string | Stream_timeout

let stream_error_to_string = function
  | Stream_failed message -> "stream failed: " ^ message
  | Stream_timeout -> "timeout"

(* RetryAfter::from_delay: checked addition. *)
let retry_after_from_delay ~now_ms delay_ms =
  if delay_ms < 0L then None
  else
    let deadline = Int64.add now_ms delay_ms in
    if deadline < now_ms then None else Some { retry_deadline_ms = deadline }

(* from_header: wall time sampled first upstream; digit-only
   delta seconds (u64), else HTTP date clamped at zero. *)
let retry_after_from_header ~now_ms value =
  let trimmed = String.trim value in
  if
    trimmed <> ""
    && String.for_all (fun c -> c >= '0' && c <= '9') trimmed
  then
    match Int64.of_string_opt trimmed with
    | Some seconds ->
        retry_after_from_delay ~now_ms (Int64.mul seconds 1000L)
    | None -> None
  else
    match Codex_retry.parse_http_date trimmed with
    | Some epoch_seconds ->
        let deadline = Int64.mul epoch_seconds 1000L in
        Some
          {
            retry_deadline_ms =
              (if deadline < now_ms then now_ms else deadline);
          }
    | None -> None

let retry_after_from_headers ~now_ms headers =
  match header_map_get headers "retry-after" with
  | Some value -> (
      match header_value_to_str value with
      | Some text -> retry_after_from_header ~now_ms text
      | None -> None)
  | None -> None

let retry_after_deadline retry = retry.retry_deadline_ms

let retry_after_remaining_delay ~now_ms retry =
  let remaining = Int64.sub retry.retry_deadline_ms now_ms in
  if remaining < 0L then 0L else remaining
