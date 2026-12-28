(* Shallow-surface deepening round (2026-12-24): semantic 1:1
   ontology for provider surface functions that the completeness
   rounds only registered through the generic naming-contract
   engine (codex_provider_surface_semantics).  Each function here
   transcribes the upstream body at baseline 52baeae for the pure,
   self-contained clusters where the generic engine cannot express
   the decision: analytics time/conversion helpers (four of which
   the registry re-audit found unregistered: now_unix_seconds,
   serialize_enum_as_string, usize_to_u64, option_i64_to_u64),
   accepted-line counting and fingerprint hashing, OTel metric
   validation/tag/resource-attribute rules, ChatGPT cookie scope
   and routing-pin merge, Retry-After delay parsing, codex-api
   search/safety-buffering/header/client-metadata helpers, secrets
   redaction, Bedrock region/catalog normalization, login
   same-owner/same-login identity comparison, connector snapshot
   selection, and AWS auth retryability.

   Typed functions carry the upstream decision; the *_json adapters
   at the end let the registered surface functions delegate here
   over the JSON boundary used across the provider line.  Copy
   complete first; literals and error wording verbatim. *)

module J = Codex_json

(* ---------- small string helpers ---------- *)

let starts_with prefix s =
  let lp = String.length prefix in
  String.length s >= lp && String.sub s 0 lp = prefix

let ends_with suffix s =
  let ls = String.length suffix and n = String.length s in
  n >= ls && String.sub s (n - ls) ls = suffix

let contains_sub s sub =
  let n = String.length s and m = String.length sub in
  if m = 0 then true
  else
    let rec go i = i + m <= n && (String.sub s i m = sub || go (i + 1)) in
    go 0

let trim_ascii s =
  let is_space c = c = ' ' || c = '\t' || c = '\n' || c = '\r' in
  let n = String.length s in
  let rec first i = if i < n && is_space s.[i] then first (i + 1) else i in
  let rec last i = if i > 0 && is_space s.[i - 1] then last (i - 1) else i in
  let a = first 0 and b = last n in
  if b <= a then "" else String.sub s a (b - a)

let trim_matches s chars =
  let n = String.length s in
  let rec first i =
    if i < n && List.mem s.[i] chars then first (i + 1) else i
  in
  let rec last i =
    if i > 0 && List.mem s.[i - 1] chars then last (i - 1) else i
  in
  let a = first 0 and b = last n in
  if b <= a then "" else String.sub s a (b - a)

let split_lines s =
  (* Rust str::lines: split on \n, strip a trailing \r per line,
     no final empty line for a trailing newline. *)
  let parts = String.split_on_char '\n' s in
  let parts =
    match List.rev parts with "" :: rest -> List.rev rest | _ -> parts
  in
  List.map
    (fun line ->
      if ends_with "\r" line then String.sub line 0 (String.length line - 1)
      else line)
    parts

let is_ascii_alphanumeric c =
  (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || (c >= '0' && c <= '9')

let hex_of_bytes bytes =
  let buf = Buffer.create (String.length bytes * 2) in
  String.iter
    (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
    bytes;
  Buffer.contents buf

(* ---------- analytics/src/lib.rs helpers ---------- *)

(* now_unix_seconds: SystemTime::now() since UNIX_EPOCH, default
   (zero) on error, whole seconds. *)
let now_unix_seconds () =
  let t = Unix.gettimeofday () in
  if t <= 0.0 then 0L else Int64.of_float t

(* now_unix_millis: as_millis clamped to u64::MAX. *)
let now_unix_millis () =
  let t = Unix.gettimeofday () in
  if t <= 0.0 then 0L else Int64.of_float (t *. 1000.0)

(* serialize_enum_as_string: serde_json::to_value then as_str.  Over
   the JSON boundary the value is already the serialized form. *)
let serialize_enum_as_string = function J.Str s -> Some s | _ -> None

(* usize_to_u64: u64::try_from(value).unwrap_or(u64::MAX); OCaml int
   is narrower than u64, so non-negative values pass through. *)
let usize_to_u64 value = if value < 0 then Int64.max_int else Int64.of_int value

(* option_i64_to_u64: negative values drop to None. *)
let option_i64_to_u64 = function
  | Some value when value >= 0L -> Some value
  | _ -> None

(* ---------- analytics/src/accepted_lines.rs ---------- *)

type accepted_line_counts = {
  accepted_added_lines : int;
  accepted_deleted_lines : int;
}

(* accepted_line_counts_from_unified_diff: hunk state machine; file
   headers outside a hunk are skipped, header-shaped lines inside a
   hunk count. *)
let accepted_line_counts_from_unified_diff unified_diff =
  let in_hunk = ref false in
  let added = ref 0 and deleted = ref 0 in
  List.iter
    (fun line ->
      if starts_with "diff --git " line then in_hunk := false
      else if starts_with "@@ " line then in_hunk := true
      else if
        (not !in_hunk) && (starts_with "+++ " line || starts_with "--- " line)
      then ()
      else if starts_with "+" line then incr added
      else if starts_with "-" line then incr deleted)
    (split_lines unified_diff);
  { accepted_added_lines = !added; accepted_deleted_lines = !deleted }

(* fingerprint_hash: sha1("file-line-v1\0" domain "\0" value) hex. *)
let fingerprint_hash ~domain ~value =
  hex_of_bytes
    (Codex_encoding_utilities.sha1 ("file-line-v1\000" ^ domain ^ "\000" ^ value))

(* accepted_line_fingerprint_event_requests: the single
   codex_accepted_line_fingerprints TrackEventRequest envelope. *)
let accepted_line_fingerprint_event_requests ~event_type ~turn_id ~thread_id
    ~product_surface ~model_slug ~completed_at ~repo_hash ~accepted_added_lines
    ~accepted_deleted_lines =
  let opt = function Some s -> J.str s | None -> J.Null in
  [
    J.obj
      [
        ("event_type", J.str "codex_accepted_line_fingerprints");
        ( "event_params",
          J.obj
            [
              ("event_type", J.str event_type);
              ("turn_id", J.str turn_id);
              ("thread_id", J.str thread_id);
              ("product_surface", opt product_surface);
              ("model_slug", opt model_slug);
              ("completed_at", J.int64 completed_at);
              ("repo_hash", opt repo_hash);
              ("accepted_added_lines", J.int accepted_added_lines);
              ("accepted_deleted_lines", J.int accepted_deleted_lines);
              ("line_fingerprints", J.arr []);
            ] );
      ];
  ]

(* ---------- otel metrics validation / tags ---------- *)

(* MetricsError shapes (otel/src/metrics/error.rs): the variant name
   plus its fields; Display wording rides the error modules. *)
type metrics_error =
  | Empty_metric_name
  | Invalid_metric_name of string
  | Empty_tag_component of string
  | Invalid_tag_component of string * string

let is_metric_char c =
  is_ascii_alphanumeric c || c = '.' || c = '_' || c = '-'

let is_tag_key_char c =
  is_ascii_alphanumeric c || c = '.' || c = '_' || c = '-' || c = '/' || c = '+'

let all_chars pred s =
  let rec go i = i >= String.length s || (pred s.[i] && go (i + 1)) in
  go 0

(* validate_metric_name (otel/src/metrics/validation.rs).  Upstream
   iterates Unicode chars; non-ASCII bytes fail is_metric_char the
   same way non-ASCII chars do. *)
let validate_metric_name name =
  if name = "" then Error Empty_metric_name
  else if not (all_chars is_metric_char name) then
    Error (Invalid_metric_name name)
  else Ok ()

let validate_tag_component value label is_valid =
  if value = "" then Error (Empty_tag_component label)
  else if not (all_chars is_valid value) then
    Error (Invalid_tag_component (label, value))
  else Ok ()

let validate_tag_key key = validate_tag_component key "tag key" is_tag_key_char

let validate_tag_value value =
  validate_tag_component value "tag value" (fun c -> c = ':' || is_tag_key_char c)

(* validate_tags: BTreeMap order (sorted keys), key before value,
   first error wins. *)
let validate_tags tags =
  let sorted = List.sort (fun (a, _) (b, _) -> String.compare a b) tags in
  let rec go = function
    | [] -> Ok ()
    | (key, value) :: rest -> (
        match validate_tag_key key with
        | Error _ as e -> e
        | Ok () -> (
            match validate_tag_value value with
            | Error _ as e -> e
            | Ok () -> go rest))
  in
  go sorted

(* sanitize_metric_tag_value (utils/string): invalid chars become
   '_', '_' trimmed from both ends, empty/non-alphanumeric becomes
   "unspecified", capped at 256 bytes. *)
let sanitize_metric_tag_value value =
  let sanitized =
    String.map
      (fun ch ->
        if is_ascii_alphanumeric ch || ch = '.' || ch = '_' || ch = '-'
           || ch = '/'
        then ch
        else '_')
      value
  in
  let trimmed = trim_matches sanitized [ '_' ] in
  if trimmed = "" || all_chars (fun ch -> not (is_ascii_alphanumeric ch)) trimmed
  then "unspecified"
  else if String.length trimmed <= 256 then trimmed
  else String.sub trimmed 0 256

let known_originator_tag_values =
  [
    "codex_desktop";
    "codex-app-server";
    "codex_mcp_server";
    "codex_cli_rs";
    "codex-tui";
    "codex_vscode";
    "none";
    "codex_exec";
    "codex-cli";
    "codex_sdk_ts";
    "codex-app-server-sdk";
  ]

(* bounded_originator_tag_value (otel/src/metrics/tags.rs). *)
let bounded_originator_tag_value originator =
  let sanitized = sanitize_metric_tag_value originator in
  if List.mem sanitized known_originator_tag_values then sanitized else "other"

type session_metric_tag_values = {
  auth_mode : string option;
  session_source : string;
  originator : string;
  service_name : string option;
  model : string;
  app_version : string;
}

(* SessionMetricTagValues::into_tags: fixed order, optional tags
   skipped when None, each validated before pushing. *)
let session_metric_into_tags values =
  let tags = ref [] in
  let push key value =
    match value with
    | None -> Ok ()
    | Some value -> (
        match validate_tag_key key with
        | Error _ as e -> e
        | Ok () -> (
            match validate_tag_value value with
            | Error _ as e -> e
            | Ok () ->
                tags := !tags @ [ (key, value) ];
                Ok ()))
  in
  let steps =
    [
      ("auth_mode", values.auth_mode);
      ("session_source", Some values.session_source);
      ("originator", Some values.originator);
      ("service_name", values.service_name);
      ("model", Some values.model);
      ("app.version", Some values.app_version);
    ]
  in
  let rec go = function
    | [] -> Ok !tags
    | (key, value) :: rest -> (
        match push key value with Error _ as e -> e | Ok () -> go rest)
  in
  go steps

(* validate_resource_attributes (otel/src/resource_attributes.rs). *)
let validate_resource_attributes attributes =
  if List.exists (fun (key, _) -> key = "") attributes then
    Error "configured resource attribute key must not be empty"
  else Ok ()

(* merge_resource_attributes: configured attributes never replace
   the reserved identity keys or any caller builtin; survivors are
   appended after the builtins. *)
let merge_resource_attributes ~builtins ~configured =
  let reserved = [ "service.name"; "service.version"; "env"; "host.name" ] in
  let custom =
    List.filter
      (fun (key, _) ->
        (not (List.mem key reserved))
        && not (List.exists (fun (builtin, _) -> builtin = key) builtins))
      configured
  in
  builtins @ custom

(* CatalogLookups dispatch_target (otel/src/metrics/
   catalog_lookups.rs): no scoped endpoint is "unclassified". *)
let dispatch_target ~expected_endpoint ~matches_endpoint =
  match expected_endpoint with
  | None -> "unclassified"
  | Some expected -> if matches_endpoint expected then "configured" else "other"

(* ---------- http-client ChatGPT cookies ---------- *)

(* is_allowed_chatgpt_host (http-client/src/chatgpt_hosts.rs). *)
let is_allowed_chatgpt_host host =
  List.mem host [ "chatgpt.com"; "chat.openai.com"; "chatgpt-staging.com" ]
  || ends_with ".chatgpt.com" host
  || ends_with ".chatgpt-staging.com" host

(* Split scheme://authority/path; authority may carry userinfo/port. *)
let parse_url_parts uri =
  let find_scheme_end =
    let rec go i =
      if i + 2 < String.length uri && String.sub uri i 3 = "://" then Some i
      else if i < String.length uri then go (i + 1)
      else None
    in
    go 0
  in
  match find_scheme_end with
  | None -> None
  | Some i ->
      let scheme = String.sub uri 0 i in
      let rest = String.sub uri (i + 3) (String.length uri - i - 3) in
      let authority_end =
        let rec go j =
          if j >= String.length rest then j
          else if rest.[j] = '/' || rest.[j] = '?' || rest.[j] = '#' then j
          else go (j + 1)
        in
        go 0
      in
      let authority = String.sub rest 0 authority_end in
      let path = String.sub rest authority_end (String.length rest - authority_end) in
      let hostport =
        match String.rindex_opt authority '@' with
        | Some at ->
            String.sub authority (at + 1) (String.length authority - at - 1)
        | None -> authority
      in
      let host =
        match String.index_opt hostport ':' with
        | Some colon -> String.sub hostport 0 colon
        | None -> hostport
      in
      if scheme = "" || host = "" then None
      else Some (scheme, host, authority, path)

(* chatgpt_cookie_url: wss shares the https cookie scope; only
   allowed ChatGPT hosts over https qualify.  Returns the normalized
   https URL. *)
let chatgpt_cookie_url uri =
  match parse_url_parts uri with
  | None -> None
  | Some (scheme, host, authority, path) ->
      let scheme = if scheme = "wss" then "https" else scheme in
      if scheme <> "https" || not (is_allowed_chatgpt_host host) then None
      else Some ("https://" ^ authority ^ path)

(* is_allowed_cloudflare_cookie_name: the infrastructure allowlist
   plus the cf_chl_ prefix family. *)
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
  || starts_with "cf_chl_" name

(* set_cookie_name: text before the first '=', trimmed, non-empty. *)
let set_cookie_name header =
  match String.index_opt header '=' with
  | None -> None
  | Some i ->
      let name = trim_ascii (String.sub header 0 i) in
      if name = "" then None else Some name

let is_allowed_cloudflare_set_cookie_header header =
  match set_cookie_name header with
  | Some name -> is_allowed_cloudflare_cookie_name name
  | None -> false

(* only_cloudflare_cookies: keep allowlisted name=value parts. *)
let only_cloudflare_cookies header =
  let cookies =
    List.filter_map
      (fun cookie ->
        let cookie = trim_ascii cookie in
        match String.index_opt cookie '=' with
        | None -> None
        | Some i ->
            let name = trim_ascii (String.sub cookie 0 i) in
            if is_allowed_cloudflare_cookie_name name then Some cookie
            else None)
      (String.split_on_char ';' header)
  in
  match cookies with [] -> None | _ -> Some (String.concat "; " cookies)

let routing_cookie_names = [ "__oailb"; "__cflb" ]

(* merge_cookie_header (chatgpt_routing_affinity.rs): drop existing
   routing cookies, keep unrelated parts, append the scoped pin.
   [pin] is the still-valid cookie_header for the endpoint; None
   (pin no longer valid) yields None. *)
let merge_cookie_header ~pin ~existing =
  match pin with
  | None -> None
  | Some pin ->
      let parts =
        match existing with
        | None -> []
        | Some value ->
            List.filter
              (fun part ->
                part <> ""
                &&
                match String.index_opt part '=' with
                | Some i ->
                    not
                      (List.mem
                         (trim_ascii (String.sub part 0 i))
                         routing_cookie_names)
                | None -> true)
              (List.map trim_ascii (String.split_on_char ';' value))
      in
      Some (String.concat "; " (parts @ [ pin ]))

(* configured_cookies: the factory-scoped configured cookie list. *)
let configured_cookies cookies = cookies

(* ChatGptCookieStore::cookies join: cloudflare value first, then
   configured cookies, "; " separated; empty yields None. *)
let join_cookie_store_values ~cloudflare ~configured =
  let parts =
    (match cloudflare with Some c when c <> "" -> [ c ] | _ -> [])
    @ List.filter (fun c -> c <> "") configured
  in
  match parts with [] -> None | _ -> Some (String.concat "; " parts)

(* ---------- http-client Retry-After ---------- *)

(* RetryAfter::from_header delay-seconds arm: trimmed all-digit
   value is seconds; anything else goes to the HTTP-date arm, which
   the caller resolves against wall time (http_date_delay). *)
let retry_after_delay_seconds value =
  let value = trim_ascii value in
  if
    value <> ""
    && all_chars (fun c -> c >= '0' && c <= '9') value
  then
    match Int64.of_string_opt value with
    | Some seconds -> Some seconds
    | None -> None
  else None

(* remaining_delay: saturating duration until the deadline. *)
let retry_after_remaining_delay ~deadline ~now =
  if deadline <= now then 0.0 else deadline -. now

(* ---------- codex-api helpers ---------- *)

let search_mcp_connector_id = "connector_openai_search_service"
let search_mcp_context_key = "openai/search_context"

(* search_mcp_resource_action (codex-api/src/search.rs): exactly
   connector/target/action after trimming slashes. *)
let search_mcp_resource_action uri =
  let trimmed = trim_matches uri [ '/' ] in
  match String.split_on_char '/' trimmed with
  | [ connector; target; action ]
    when connector = search_mcp_connector_id && target <> "" && action <> "" ->
      Some action
  | _ -> None

let x_codex_safety_buffering_enabled_header = "x-codex-safety-buffering-enabled"
let x_codex_safety_buffering_faster_model_header =
  "x-codex-safety-buffering-faster-model"

(* treatment_from_headers (codex-api/src/safety_buffering.rs):
   presence of either header yields a treatment; the enabled value
   does not gate the faster-model fallback.  Header names are
   matched case-insensitively, as HeaderMap does. *)
let treatment_from_headers headers =
  let get name =
    List.find_map
      (fun (key, value) ->
        if String.lowercase_ascii key = name then Some value else None)
      headers
  in
  if
    get x_codex_safety_buffering_enabled_header = None
    && get x_codex_safety_buffering_faster_model_header = None
  then None
  else Some (get x_codex_safety_buffering_faster_model_header)

(* insert_header (codex-api/src/requests/headers.rs): silently
   drops invalid header names/values; name stored lowercased,
   replacing any existing entry. *)
let is_valid_header_name name =
  name <> ""
  && all_chars
       (fun c ->
         is_ascii_alphanumeric c
         || List.mem c
              [ '!'; '#'; '$'; '%'; '&'; '\''; '*'; '+'; '-'; '.'; '^'; '_';
                '`'; '|'; '~' ])
       name

let is_valid_header_value value =
  all_chars
    (fun c -> c = '\t' || (Char.code c >= 0x20 && Char.code c <> 0x7f))
    value

let insert_header headers ~name ~value =
  if is_valid_header_name name && is_valid_header_value value then
    let name = String.lowercase_ascii name in
    List.filter (fun (key, _) -> String.lowercase_ascii key <> name) headers
    @ [ (name, value) ]
  else headers

let ws_request_header_traceparent_client_metadata_key =
  "ws_request_header_traceparent"

let ws_request_header_tracestate_client_metadata_key =
  "ws_request_header_tracestate"

(* response_create_client_metadata (codex-api/src/common.rs): trace
   fields overwrite same-named metadata; empty result is None. *)
let response_create_client_metadata ~client_metadata ~traceparent ~tracestate =
  let metadata = match client_metadata with Some m -> m | None -> [] in
  let metadata =
    match traceparent with
    | Some value ->
        List.filter
          (fun (k, _) -> k <> ws_request_header_traceparent_client_metadata_key)
          metadata
        @ [ (ws_request_header_traceparent_client_metadata_key, value) ]
    | None -> metadata
  in
  let metadata =
    match tracestate with
    | Some value ->
        List.filter
          (fun (k, _) -> k <> ws_request_header_tracestate_client_metadata_key)
          metadata
        @ [ (ws_request_header_tracestate_client_metadata_key, value) ]
    | None -> metadata
  in
  match metadata with [] -> None | _ -> Some metadata

(* ---------- secrets redaction ---------- *)

let redacted_secret = "[REDACTED_SECRET]"

let is_word_char c = is_ascii_alphanumeric c || c = '_'

let word_boundary_before s i = i = 0 || not (is_word_char s.[i - 1])

let word_boundary_after s i = i >= String.length s || not (is_word_char s.[i])

(* Generic leftmost scanner: [try_match s i] returns
   (consumed, replacement) for a match starting exactly at i. *)
let scan_replace s try_match =
  let n = String.length s in
  let buf = Buffer.create n in
  let rec go i =
    if i >= n then Buffer.contents buf
    else
      match try_match s i with
      | Some (consumed, replacement) when consumed > 0 ->
          Buffer.add_string buf replacement;
          go (i + consumed)
      | _ ->
          Buffer.add_char buf s.[i];
          go (i + 1)
  in
  go 0

let match_literal_ci s i literal =
  let m = String.length literal in
  i + m <= String.length s
  && String.lowercase_ascii (String.sub s i m) = String.lowercase_ascii literal

let count_run s i pred =
  let n = String.length s in
  let rec go j = if j < n && pred s.[j] then go (j + 1) else j in
  go i - i

(* BEARER_TOKEN_REGEX: (?i:\bBearer)[ \t]+[A-Za-z0-9._~+/-]{16,}=* *)
let bearer_match s i =
  if word_boundary_before s i && match_literal_ci s i "Bearer" then
    let j = i + 6 in
    let spaces = count_run s j (fun c -> c = ' ' || c = '\t') in
    if spaces = 0 then None
    else
      let token_start = j + spaces in
      let token_len =
        count_run s token_start (fun c ->
            is_ascii_alphanumeric c || List.mem c [ '.'; '_'; '~'; '+'; '/'; '-' ])
      in
      if token_len < 16 then None
      else
        let equals = count_run s (token_start + token_len) (fun c -> c = '=') in
        Some (token_start + token_len + equals - i, "Bearer " ^ redacted_secret)
  else None

(* OPENAI_KEY_REGEX: sk-[A-Za-z0-9]{20,} *)
let openai_key_match s i =
  if starts_with "sk-" (String.sub s i (min 3 (String.length s - i))) then
    let token_len = count_run s (i + 3) is_ascii_alphanumeric in
    if token_len >= 20 then Some (3 + token_len, redacted_secret) else None
  else None

(* AWS_ACCESS_KEY_ID_REGEX: \bAKIA[0-9A-Z]{16}\b *)
let aws_key_match s i =
  if
    word_boundary_before s i
    && i + 20 <= String.length s
    && String.sub s i 4 = "AKIA"
    && all_chars
         (fun c -> (c >= '0' && c <= '9') || (c >= 'A' && c <= 'Z'))
         (String.sub s (i + 4) 16)
    && word_boundary_after s (i + 20)
  then Some (20, redacted_secret)
  else None

(* SECRET_ASSIGNMENT_REGEX: case-insensitive keyword, separator,
   optional quote, 8+ non-space value; replacement keeps the
   keyword, separator and quote. *)
let secret_assignment_match s i =
  if not (word_boundary_before s i) then None
  else
    let keywords = [ "api_key"; "api-key"; "apikey"; "token"; "secret"; "password" ] in
    match
      List.find_opt
        (fun keyword ->
          match_literal_ci s i keyword
          && word_boundary_after s (i + String.length keyword))
        keywords
    with
    | None -> None
    | Some keyword ->
        let j = i + String.length keyword in
        let spaces1 =
          count_run s j (fun c -> c = ' ' || c = '\t' || c = '\n' || c = '\r')
        in
        let sep = j + spaces1 in
        if sep >= String.length s || (s.[sep] <> ':' && s.[sep] <> '=') then None
        else
          let spaces2 =
            count_run s (sep + 1) (fun c ->
                c = ' ' || c = '\t' || c = '\n' || c = '\r')
          in
          let quote_start = sep + 1 + spaces2 in
          let quote_len =
            if
              quote_start < String.length s
              && (s.[quote_start] = '"' || s.[quote_start] = '\'')
            then 1
            else 0
          in
          let value_start = quote_start + quote_len in
          let value_len =
            count_run s value_start (fun c ->
                c <> ' ' && c <> '\t' && c <> '\n' && c <> '\r' && c <> '"'
                && c <> '\'')
          in
          if value_len < 8 then None
          else
            Some
              ( value_start + value_len - i,
                String.sub s i (value_start - i) ^ redacted_secret )

(* redact_secrets (secrets/src/sanitizer.rs): bearer, OpenAI key,
   AWS key, then secret assignments, in that order. *)
let redact_secrets input =
  let redacted = scan_replace input bearer_match in
  let redacted = scan_replace redacted openai_key_match in
  let redacted = scan_replace redacted aws_key_match in
  scan_replace redacted secret_assignment_match

(* Command-history matcher alternatives, in upstream order:
   1. [\w+.-]+://[^\s/?#]*@\S*            (URL credentials)
   2. (\\[nrt]|\b)(sk-|github_pat_|gh[pousr]_)[A-Za-z0-9_-]{20,}
   3. assignment names ending in a secret keyword, optional quote,
      separator, then mask through end of line. *)
let url_credentials_match s i =
  let scheme_len =
    count_run s i (fun c -> is_word_char c || c = '+' || c = '.' || c = '-')
  in
  if scheme_len = 0 then None
  else
    let sep = i + scheme_len in
    if sep + 3 > String.length s || String.sub s sep 3 <> "://" then None
    else
      let authority_start = sep + 3 in
      let authority_len =
        count_run s authority_start (fun c ->
            c <> ' ' && c <> '\t' && c <> '\n' && c <> '\r' && c <> '/'
            && c <> '?' && c <> '#')
      in
      let authority = String.sub s authority_start authority_len in
      if not (String.contains authority '@') then None
      else
        let rest_len =
          count_run s authority_start (fun c ->
              c <> ' ' && c <> '\t' && c <> '\n' && c <> '\r')
        in
        Some (authority_start + rest_len - i, redacted_secret)

let prefixed_token_match s i =
  let escape_len, token_start =
    if
      i + 2 <= String.length s
      && s.[i] = '\\'
      && List.mem s.[i + 1] [ 'n'; 'r'; 't' ]
    then (2, i + 2)
    else if word_boundary_before s i then (0, i)
    else (-1, i)
  in
  if escape_len < 0 then None
  else
    let prefixes = [ "sk-"; "github_pat_"; "ghp_"; "gho_"; "ghu_"; "ghs_"; "ghr_" ] in
    match
      List.find_opt
        (fun prefix ->
          token_start + String.length prefix <= String.length s
          && String.sub s token_start (String.length prefix) = prefix)
        prefixes
    with
    | None -> None
    | Some prefix ->
        let body_start = token_start + String.length prefix in
        let body_len =
          count_run s body_start (fun c -> is_ascii_alphanumeric c || c = '_' || c = '-')
        in
        if body_len < 20 then None
        else
          Some
            ( body_start + body_len - i,
              String.sub s i escape_len ^ redacted_secret )

let command_assignment_match s i =
  if not (word_boundary_before s i) then None
  else
    (* optional (?:[a-z0-9]+[_-])* prefix segments, case-insensitive *)
    let rec segments j =
      let seg_len =
        count_run s j (fun c ->
            (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
            || (c >= '0' && c <= '9'))
      in
      if
        seg_len > 0
        && j + seg_len < String.length s
        && (s.[j + seg_len] = '_' || s.[j + seg_len] = '-')
      then
        (* Prefer treating the segment as a prefix only when a
           keyword still follows; the caller tries every start, so
           consuming greedily here matches the regex on the
           leftmost-longest assignment names it targets. *)
        let next = segments (j + seg_len + 1) in
        if next > j + seg_len + 1 then next else j
      else j
    in
    let keywords =
      [
        "api_key";
        "api-key";
        "apikey";
        "secret_access_key";
        "secret-access-key";
        "secretaccesskey";
        "authtoken";
        "auth_token";
        "auth-token";
        "_authtoken";
        "_auth_token";
        "_auth-token";
        "token";
        "_auth";
        "secret";
        "pgpassword";
        "password";
      ]
    in
    let try_at j =
      List.find_opt
        (fun keyword ->
          match_literal_ci s j keyword
          && word_boundary_after s (j + String.length keyword))
        keywords
    in
    let keyword_at =
      match try_at (segments i) with
      | Some _ as found -> Some (segments i, found)
      | None -> (
          match try_at i with
          | Some _ as found -> Some (i, found)
          | None -> None)
    in
    match keyword_at with
    | None -> None
    | Some (j, Some keyword) ->
        let after_keyword = j + String.length keyword in
        let quote_len =
          if
            after_keyword < String.length s
            && (s.[after_keyword] = '"' || s.[after_keyword] = '\'')
          then 1
          else 0
        in
        let spaces =
          count_run s (after_keyword + quote_len) (fun c -> c = ' ' || c = '\t')
        in
        let sep = after_keyword + quote_len + spaces in
        if sep >= String.length s || (s.[sep] <> ':' && s.[sep] <> '=') then None
        else
          let spaces2 =
            count_run s (sep + 1) (fun c ->
                c = ' ' || c = '\t' || c = '\n' || c = '\r')
          in
          let value_start = sep + 1 + spaces2 in
          let value_len =
            count_run s value_start (fun c -> c <> '\r' && c <> '\n')
          in
          Some
            ( value_start + value_len - i,
              String.sub s i (value_start - i) ^ redacted_secret )
    | Some (_, None) -> None

let command_history_match s i =
  match url_credentials_match s i with
  | Some _ as m -> m
  | None -> (
      match prefixed_token_match s i with
      | Some _ as m -> m
      | None -> command_assignment_match s i)

(* redact_command_history: whole-text redaction when credential
   headers/flags are present; otherwise bearer + AWS passes, a
   cheap skip for ordinary text, then the command matcher. *)
let redact_command_history text =
  let lower = String.lowercase_ascii text in
  let words =
    List.filter (fun w -> w <> "") (String.split_on_char ' ' (String.map (fun c -> if c = '\t' || c = '\n' || c = '\r' then ' ' else c) lower))
  in
  if
    contains_sub lower "authorization:"
    || contains_sub lower "cookie:"
    || contains_sub lower "sshpass"
    || contains_sub lower "--password"
    || List.exists
         (fun arg -> List.mem (trim_matches arg [ '\''; '"' ]) [ "--token"; "--api-key" ])
         words
    || contains_sub lower "--user="
    || (contains_sub lower "curl"
       && List.exists
            (fun arg ->
              List.mem arg [ "--user"; "--cookie" ]
              || starts_with "--cookie=" arg
              || starts_with "-u" arg
              || starts_with "-b" arg)
            words)
  then redacted_secret
  else
    let redacted = scan_replace text bearer_match in
    let redacted = scan_replace redacted aws_key_match in
    if
      (not (String.contains redacted '='))
      && (not (String.contains redacted ':'))
      && (not (String.contains redacted '_'))
      && not (contains_sub redacted "sk-")
    then redacted
    else scan_replace redacted command_history_match

(* ---------- model-provider Bedrock ---------- *)

(* region_from_config (amazon_bedrock/mantle.rs): trimmed,
   non-empty configured region. *)
let region_from_config region =
  match region with
  | None -> None
  | Some region ->
      let region = trim_ascii region in
      if region = "" then None else Some region

let non_empty_env_var value =
  match value with
  | None -> None
  | Some value ->
      let value = trim_ascii value in
      if value = "" then None else Some value

(* bearer_token_region (amazon_bedrock/auth.rs): config, then
   AWS_REGION, then AWS_DEFAULT_REGION, else the fatal wording. *)
let bearer_token_region ~config_region ~aws_region ~aws_default_region =
  match region_from_config config_region with
  | Some region -> Ok region
  | None -> (
      match non_empty_env_var aws_region with
      | Some region -> Ok region
      | None -> (
          match non_empty_env_var aws_default_region with
          | Some region -> Ok region
          | None ->
              Error
                "Amazon Bedrock bearer token auth requires \
                 `model_providers.amazon-bedrock.aws.region`, `AWS_REGION`, \
                 or `AWS_DEFAULT_REGION`"))

let bedrock_mantle_supported_regions =
  [
    "us-east-2";
    "us-east-1";
    "us-west-2";
    "ap-southeast-3";
    "ap-south-1";
    "ap-northeast-1";
    "eu-central-1";
    "eu-west-1";
    "eu-west-2";
    "eu-south-1";
    "eu-north-1";
    "sa-east-1";
  ]

let bedrock_gov_cloud_supported_regions = [ "us-gov-east-1"; "us-gov-west-1" ]

let is_amazon_bedrock_gov_cloud_region region =
  List.mem region bedrock_gov_cloud_supported_regions

let is_supported_amazon_bedrock_region region =
  List.mem region bedrock_mantle_supported_regions
  || is_amazon_bedrock_gov_cloud_region region

(* base_url (amazon_bedrock/mantle.rs). *)
let bedrock_mantle_base_url region =
  if is_supported_amazon_bedrock_region region then
    Ok ("https://bedrock-mantle." ^ region ^ ".api.aws/openai/v1")
  else
    Error ("Fatal error: Amazon Bedrock does not support region `" ^ region ^ "`")

(* normalize_bedrock_catalog over the JSON catalog shape: drop the
   persistent reasoning level (and a persistent default), drop the
   audio input modality for the Astra slugs, force text web search
   on every model. *)
let normalize_bedrock_catalog catalog =
  let astra_slugs =
    [
      "gpt-6.3-astra";
      "openai.gpt-6.3-astra";
      "global.openai.gpt-6.3-astra";
      "us.openai.gpt-6.3-astra";
    ]
  in
  let normalize_model = function
    | J.Obj fields ->
        let slug =
          match List.assoc_opt "slug" fields with
          | Some (J.Str s) -> s
          | _ -> ""
        in
        let fields =
          List.map
            (fun (key, value) ->
              match (key, value) with
              | "supported_reasoning_levels", J.Arr levels ->
                  ( key,
                    J.Arr
                      (List.filter
                         (fun level ->
                           J.get_string "effort" level <> Some "persistent")
                         levels) )
              | "default_reasoning_level", J.Str "persistent" -> (key, J.Null)
              | "input_modalities", J.Arr modalities
                when List.mem slug astra_slugs ->
                  ( key,
                    J.Arr
                      (List.filter (fun m -> m <> J.Str "audio") modalities) )
              | "web_search_tool_type", _ -> (key, J.str "text")
              | _ -> (key, value))
            fields
        in
        let fields =
          if List.mem_assoc "web_search_tool_type" fields then fields
          else fields @ [ ("web_search_tool_type", J.str "text") ]
        in
        J.Obj fields
    | other -> other
  in
  match catalog with
  | J.Obj fields ->
      J.Obj
        (List.map
           (fun (key, value) ->
             match (key, value) with
             | "models", J.Arr models -> (key, J.Arr (List.map normalize_model models))
             | _ -> (key, value))
           fields)
  | other -> other

(* ---------- login identity comparison ---------- *)

type auth_identity = {
  api_auth_mode : string;
  api_workload_identity : string option;
  chatgpt_user_id : string option;
  account_id : string option;
  login_owner_id : string option;
}

(* same_owner (login/src/auth/change_state.rs): both present, same
   api auth mode; a workload identity decides alone; otherwise the
   previous user/workspace must be non-blank and match current, and
   login owner ids must not conflict. *)
let same_owner previous current =
  match (previous, current) with
  | Some previous, Some current ->
      if previous.api_auth_mode <> current.api_auth_mode then false
      else begin
        match previous.api_workload_identity with
        | Some subject -> current.api_workload_identity = Some subject
        | None -> (
            match (previous.chatgpt_user_id, previous.account_id) with
            | Some user, Some workspace ->
                (current.login_owner_id = None
                || previous.login_owner_id = current.login_owner_id)
                && trim_ascii user <> ""
                && trim_ascii workspace <> ""
                && current.chatgpt_user_id = Some user
                && current.account_id = Some workspace
            | _ -> false)
      end
  | _ -> false

(* same_login: same owner and identical login owner ids. *)
let same_login previous current =
  same_owner previous current
  &&
  match (previous, current) with
  | Some previous, Some current ->
      previous.login_owner_id = current.login_owner_id
  | _ -> false

(* ApiAuthMode::has_chatgpt_account (protocol/src/auth.rs), the
   decision behind CodexAuth::is_chatgpt_auth. *)
let has_chatgpt_account api_auth_mode =
  List.mem api_auth_mode [ "chatgpt"; "chatgpt_auth_tokens"; "personal_access_token" ]

let is_chatgpt_auth identity = has_chatgpt_account identity.api_auth_mode

(* is_external_chatgpt_tokens: variant check on the auth kind. *)
let is_external_chatgpt_tokens auth_kind = auth_kind = "chatgpt_auth_tokens"

(* auth_mode_is_allowed (login/src/auth/manager.rs): backend modes
   map to the Chatgpt forced method, others to Api; no restriction
   list allows everything.  uses_codex_backend is the caller's
   AuthMode decision. *)
let auth_mode_is_allowed ~allowed_login_methods ~uses_codex_backend =
  let method_ = if uses_codex_backend then "chatgpt" else "api" in
  match allowed_login_methods with
  | None -> true
  | Some allowed -> List.mem method_ allowed

(* ---------- connectors snapshot ---------- *)

type plugin_connector_source = {
  plugin_id : string;
  plugin_display_name : string;
  connector_ids : string list;
}

(* PluginConnectorSource::from_connector_ids: blank ids dropped,
   duplicates removed keeping first contribution order. *)
let plugin_connector_source_from_ids ~plugin_id ~plugin_display_name
    ~connector_ids =
  let seen = ref [] in
  let kept =
    List.filter
      (fun id ->
        trim_ascii id <> ""
        && (not (List.mem id !seen))
        && (seen := id :: !seen; true))
      connector_ids
  in
  { plugin_id; plugin_display_name; connector_ids = kept }

let plugin_display_name source = source.plugin_display_name

type connector_snapshot = {
  snapshot_connector_ids : string list;
  plugin_display_names_by_connector_id : (string * string list) list;
  disabled_connector_ids : string list;
}

(* ConnectorSnapshot::from_plugin_sources: disabled plugins
   contribute only disabled ids; canonical-disabled ids are skipped
   for enabled sources; display names sorted and deduplicated;
   disabled set loses ids an enabled source still provides, then
   gains the canonical set. *)
let connector_snapshot_from_plugin_sources ~sources ~disabled_plugin_ids
    ~canonical_disabled_connector_ids =
  let connector_ids = ref [] in
  let seen = ref [] in
  let names = ref [] in
  let disabled = ref [] in
  List.iter
    (fun source ->
      if List.mem source.plugin_id disabled_plugin_ids then
        disabled := !disabled @ source.connector_ids
      else
        List.iter
          (fun connector_id ->
            if List.mem connector_id canonical_disabled_connector_ids then ()
            else begin
              if not (List.mem connector_id !seen) then begin
                seen := connector_id :: !seen;
                connector_ids := !connector_ids @ [ connector_id ]
              end;
              let existing =
                match List.assoc_opt connector_id !names with
                | Some ns -> ns
                | None -> []
              in
              names :=
                (connector_id, existing @ [ source.plugin_display_name ])
                :: List.remove_assoc connector_id !names
            end)
          source.connector_ids)
    sources;
  let names =
    List.map
      (fun (id, ns) ->
        let sorted = List.sort String.compare ns in
        let rec dedup = function
          | a :: (b :: _ as rest) -> if a = b then dedup rest else a :: dedup rest
          | other -> other
        in
        (id, dedup sorted))
      !names
  in
  let disabled =
    List.filter (fun id -> not (List.mem id !seen)) !disabled
    @ canonical_disabled_connector_ids
  in
  let disabled =
    let rec dedup acc = function
      | [] -> List.rev acc
      | id :: rest ->
          if List.mem id acc then dedup acc rest else dedup (id :: acc) rest
    in
    dedup [] disabled
  in
  {
    snapshot_connector_ids = !connector_ids;
    plugin_display_names_by_connector_id = names;
    disabled_connector_ids = disabled;
  }

let disabled_connector_ids snapshot = snapshot.disabled_connector_ids

let plugin_display_names_for_connector_id snapshot connector_id =
  match List.assoc_opt connector_id snapshot.plugin_display_names_by_connector_id with
  | Some names -> names
  | None -> []

(* fresh_records predicate (connectors/src/metadata_store.rs):
   unexpired, and tool summaries present when requested. *)
let connector_record_is_fresh ~now ~expires_at ~include_tools ~has_tool_summaries =
  now < expires_at && ((not include_tools) || has_tool_summaries)

(* ---------- aws-auth retryability ---------- *)

(* AwsAuthError::is_retryable (aws-auth/src/lib.rs): only credential
   provider timeout/provider errors retry; every other variant is
   terminal.  [variant] is the AwsAuthError variant name and
   [credentials_error] the inner CredentialsError variant. *)
let aws_auth_error_is_retryable ~variant ~credentials_error =
  variant = "credentials"
  && (credentials_error = Some "provider_timed_out"
     || credentials_error = Some "provider_error")

(* ---------- JSON adapters for surface delegation ---------- *)

let string_of_json = function J.Str s -> Some s | _ -> None

let headers_of_json = function
  | J.Obj fields ->
      List.filter_map
        (fun (key, value) ->
          match value with J.Str v -> Some (key, v) | _ -> None)
        fields
  | J.Arr pairs ->
      List.filter_map
        (function
          | J.Arr [ J.Str key; J.Str value ] -> Some (key, value)
          | J.Obj _ as pair -> (
              match (J.get_string "name" pair, J.get_string "value" pair) with
              | Some key, Some value -> Some (key, value)
              | _ -> None)
          | _ -> None)
        pairs
  | _ -> []

let headers_to_json headers =
  J.obj (List.map (fun (key, value) -> (key, J.str value)) headers)

let metrics_error_to_json = function
  | Empty_metric_name -> J.obj [ ("ok", J.bool false); ("error", J.str "empty_metric_name") ]
  | Invalid_metric_name name ->
      J.obj
        [
          ("ok", J.bool false);
          ("error", J.str "invalid_metric_name");
          ("name", J.str name);
        ]
  | Empty_tag_component label ->
      J.obj
        [
          ("ok", J.bool false);
          ("error", J.str "empty_tag_component");
          ("label", J.str label);
        ]
  | Invalid_tag_component (label, value) ->
      J.obj
        [
          ("ok", J.bool false);
          ("error", J.str "invalid_tag_component");
          ("label", J.str label);
          ("value", J.str value);
        ]

let validation_to_json = function
  | Ok () -> J.obj [ ("ok", J.bool true) ]
  | Error error -> metrics_error_to_json error

let auth_identity_of_json = function
  | J.Obj _ as auth ->
      Some
        {
          api_auth_mode =
            (match J.get_string "api_auth_mode" auth with
             | Some mode -> mode
             | None -> (
                 match J.get_string "auth_mode" auth with
                 | Some mode -> mode
                 | None -> ""));
          api_workload_identity = J.get_string "api_workload_identity" auth;
          chatgpt_user_id =
            (match J.get_string "chatgpt_user_id" auth with
             | Some _ as id -> id
             | None -> J.get_string "user_id" auth);
          account_id = J.get_string "account_id" auth;
          login_owner_id = J.get_string "login_owner_id" auth;
        }
  | _ -> None

(* Registry of the deepened surface functions: (crate, file,
   upstream name).  The four analytics helpers were missing from
   every earlier registry; the rest were shallow engine pins. *)
let codex_provider_shallow_semantics_registry =
  [
    ("analytics", "analytics/src/lib.rs", "now_unix_seconds");
    ("analytics", "analytics/src/lib.rs", "serialize_enum_as_string");
    ("analytics", "analytics/src/lib.rs", "usize_to_u64");
    ("analytics", "analytics/src/lib.rs", "option_i64_to_u64");
    ("analytics", "analytics/src/accepted_lines.rs", "accepted_line_counts_from_unified_diff");
    ("analytics", "analytics/src/accepted_lines.rs", "fingerprint_hash");
    ("analytics", "analytics/src/accepted_lines.rs", "accepted_line_fingerprint_event_requests");
    ("otel", "otel/src/metrics/validation.rs", "validate_metric_name");
    ("otel", "otel/src/metrics/validation.rs", "validate_tag_key");
    ("otel", "otel/src/metrics/validation.rs", "validate_tag_value");
    ("otel", "otel/src/metrics/validation.rs", "validate_tags");
    ("otel", "otel/src/metrics/tags.rs", "bounded_originator_tag_value");
    ("otel", "otel/src/metrics/tags.rs", "into_tags");
    ("otel", "otel/src/resource_attributes.rs", "validate_resource_attributes");
    ("otel", "otel/src/resource_attributes.rs", "merge_resource_attributes");
    ("otel", "otel/src/metrics/catalog_lookups.rs", "dispatch_target");
    ("http-client", "http-client/src/chatgpt_cloudflare_cookies.rs", "chatgpt_cookie_url");
    ("http-client", "http-client/src/chatgpt_cloudflare_cookies.rs", "configured_cookies");
    ("http-client", "http-client/src/chatgpt_routing_affinity.rs", "merge_cookie_header");
    ("http-client", "http-client/src/retry_after.rs", "remaining_delay");
    ("codex-api", "codex-api/src/search.rs", "search_mcp_resource_action");
    ("codex-api", "codex-api/src/safety_buffering.rs", "treatment_from_headers");
    ("codex-api", "codex-api/src/requests/headers.rs", "insert_header");
    ("codex-api", "codex-api/src/common.rs", "response_create_client_metadata");
    ("secrets", "secrets/src/sanitizer.rs", "redact_command_history");
    ("model-provider", "model-provider/src/amazon_bedrock/auth.rs", "bearer_token_region");
    ("model-provider", "model-provider/src/amazon_bedrock/mantle.rs", "region_from_config");
    ("model-provider", "model-provider/src/amazon_bedrock/catalog.rs", "normalize_bedrock_catalog");
    ("login", "login/src/auth/change_state.rs", "same_owner");
    ("login", "login/src/auth/change_state.rs", "same_login");
    ("login", "login/src/auth/manager.rs", "is_chatgpt_auth");
    ("login", "login/src/auth/manager.rs", "is_external_chatgpt_tokens");
    ("connectors", "connectors/src/snapshot.rs", "plugin_display_name");
    ("connectors", "connectors/src/snapshot.rs", "disabled_connector_ids");
    ("connectors", "connectors/src/snapshot.rs", "plugin_display_names_for_connector_id");
    ("connectors", "connectors/src/metadata_store.rs", "fresh_records");
    ("aws-auth", "aws-auth/src/lib.rs", "is_retryable");
  ]

let codex_provider_shallow_semantics_registry_count =
  List.length codex_provider_shallow_semantics_registry
