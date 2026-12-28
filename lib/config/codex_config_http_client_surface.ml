(* Split from codex_config_execution_backend.ml (5790 lines) to satisfy the
   <=2000-line source-file rule; code moved verbatim, semantics
   unchanged.  Upstream sources for the whole exec body are noted
   in the codex_config_execution_backend.ml facade header; this part covers:
   http-client/src/{header_map,request_draft,network_policy,
   chatgpt_hosts,chatgpt_cloudflare_cookies,
   chatgpt_routing_affinity,openai_headers,openai_endpoints}.rs
   (header map, URL facts, hosts/endpoints, cookie jar,
   Cloudflare cookie store, routing affinity, network policy,
   request draft).
   Parts form an include chain in original order, so every name
   stays in scope unqualified exactly as in the single file, and
   the facade re-exports the last part. *)

module Live = Codex_config_auth_claims_proxy_routing
module Body = Codex_config_http_transport_decisions
module Cloud = Codex_config_cloud_bundle_delivery
module Schema = Codex_config_schema
module Eff = Codex_config_ecma_regexp_json_rendering
module Interp = Codex_config_pac_javascript_interpreter
module LT = Codex_config_path_and_shell_env

(* ---------- small helpers ---------- *)

let starts_with s prefix =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let ends_with s suffix =
  let n = String.length suffix in
  String.length s >= n && String.sub s (String.length s - n) n = suffix

let contains_sub s sub =
  let n = String.length s and m = String.length sub in
  let rec go i =
    if i + m > n then false
    else if String.sub s i m = sub then true
    else go (i + 1)
  in
  m = 0 || go 0

let split_on_char c s =
  let rec go start i acc =
    if i >= String.length s then
      List.rev (String.sub s start (i - start) :: acc)
    else if s.[i] = c then
      go (i + 1) (i + 1) (String.sub s start (i - start) :: acc)
    else go start (i + 1) acc
  in
  go 0 0 []

let lower = String.lowercase_ascii
let trim = LT.trim_ascii_ws

let hex_of_string s =
  let buf = Buffer.create (String.length s * 2) in
  String.iter
    (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
    s;
  Buffer.contents buf

let string_of_hex h =
  let n = String.length h in
  if n mod 2 <> 0 then None
  else
    let digit c =
      if c >= '0' && c <= '9' then Some (Char.code c - Char.code '0')
      else if c >= 'a' && c <= 'f' then Some (Char.code c - Char.code 'a' + 10)
      else if c >= 'A' && c <= 'F' then Some (Char.code c - Char.code 'A' + 10)
      else None
    in
    let buf = Buffer.create (n / 2) in
    let rec go i =
      if i >= n then Some (Buffer.contents buf)
      else
        match (digit h.[i], digit h.[i + 1]) with
        | Some a, Some b ->
            Buffer.add_char buf (Char.chr ((a lsl 4) lor b));
            go (i + 2)
        | _ -> None
    in
    go 0

type coverage_entry = {
  upstream_path : string;
  disposition : string;
}

let exec_coverage =
  [ { upstream_path = "http-client/src/header_map.rs";
      disposition = "CodexHeaderMap本体: case-insensitive multi-value map, sensitive flag, request-id accessors/summary/copy" };
    { upstream_path = "http-client/src/openai_headers.rs";
      disposition = "header name constants + RUNTIME_AUTH_HEADERS stripping" };
    { upstream_path = "http-client/src/chatgpt_hosts.rs";
      disposition = "is_allowed_chatgpt_host exact/suffix table" };
    { upstream_path = "http-client/src/openai_endpoints.rs";
      disposition = "classify_openai_api_url supported/unsupported/other incl. trailing-dot quirks" };
    { upstream_path = "http-client/src/chatgpt_cloudflare_cookies.rs";
      disposition = "allowlist filter + RFC6265 cookie jar本体 + configured-cookie merge" };
    { upstream_path = "http-client/src/chatgpt_routing_affinity.rs";
      disposition = "__oailb/__cflb pin capture/merge, ambiguity + 8192-byte rejection" };
    { upstream_path = "http-client/src/network_policy.rs";
      disposition = "controller/policy/permit state machine: publish/unavailable/invalidate/revoke/account binding" };
    { upstream_path = "http-client/src/request_draft.rs";
      disposition = "header-update replay order, URL-auth extraction, prevent_body_redirects replayability" };
    { upstream_path = "http-client/src/route_aware_client_pool.rs";
      disposition = "16-route client cache, custom-CA fallback matrix, unix-socket identity eviction, error/failure_class" };
    { upstream_path = "http-client/src/route_aware_client_pool/execution.rs";
      disposition = "execution loop: per-hop permit, proxy-auth removal, private body, 407/rustls retries, redirect gate order" };
    { upstream_path = "http-client/src/request.rs (zstd::stream encode_all level 3 / decode_all)";
      disposition = "zstd frame codec本体: xxHash64, raw/RLE encode, Huffman/FSE compressed decode" };
    { upstream_path = "reqwest/hyper/rustls behind transport.rs";
      disposition = "HTTP/1.1 wire serialize/parse, Happy-Eyeballs connect schedule, TLS record/handshake/cert decisions" };
    { upstream_path = "http-client/src/outbound_proxy/macos.rs (CFNetwork call)";
      disposition = "CF proxy-stream callback/runloop state machine + error domain mapping over injected facts" };
    { upstream_path = "http-client/src/outbound_proxy/windows.rs (WinHTTP call)";
      disposition = "WinHTTP session/connect/request handle lifecycle, option order, callback status sequence" };
    { upstream_path = "cloud-config/src/{service,cache,bundle_loader,backend}.rs execution";
      disposition = "bundle fetch sequence over pool/policy/cache: coalescing generations, publish-if-current" };
    { upstream_path = "config/src/schema.rs + schemars 0.8.22 derive";
      disposition = "schema generator engine over descriptors: tagging/flatten/rename/definitions/root assembly" };
    { upstream_path = "PAC JS host (CFNetwork/WinHTTP JS engine)";
      disposition = "ECMA Date/RegExp host objects + String/Array/Object/Number prototypes" };
    { upstream_path = "ECMA-262 v-flag / RGI_Emoji (round-12 residue)";
      disposition = "negated string-class complement, \\q longest-first, emoji sequence recognizer" };
    { upstream_path = "crate goldens (zmij/ryu/regex-lite/icu/zstd)";
      disposition = "r13 computed goldens + pending-differential registry, pending never passes" } ]

(* ---------- header map本体 (header_map.rs + http crate) ---------- *)

(* http::HeaderName: token chars, ASCII case-insensitive, stored
   lowercase.  http::HeaderValue: visible ASCII + obs-text
   (0x80..=0xFF) + HTAB; to_str succeeds only for visible ASCII
   and spaces/tabs (header_map.rs text() treats unreadable as
   absent).  Sensitive flag is per-value. *)
type header_value = { hv_bytes : string; hv_sensitive : bool }

type header_entry = { he_name : string; he_value : header_value }

type header_map = header_entry list

let header_name_valid name =
  let token c =
    (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
    || (c >= '0' && c <= '9')
    || String.contains "!#$%&'*+-.^_`|~" c
  in
  String.length name > 0
  && (let ok = ref true in
      String.iter (fun c -> if not (token c) then ok := false) name;
      !ok)

let header_value_valid bytes =
  let ok = ref true in
  String.iter
    (fun c ->
      let code = Char.code c in
      if not (code = 9 || (code >= 32 && code <= 126) || code >= 128) then
        ok := false)
    bytes;
  !ok

let header_value ?(sensitive = false) bytes =
  if header_value_valid bytes then Some { hv_bytes = bytes; hv_sensitive = sensitive }
  else None

let header_value_to_str v =
  let ok = ref true in
  String.iter
    (fun c ->
      let code = Char.code c in
      if not (code = 9 || (code >= 32 && code <= 126)) then ok := false)
    v.hv_bytes;
  if !ok then Some v.hv_bytes else None

(* http crate HeaderValue Debug: sensitive values render as the
   bare word Sensitive; otherwise the value is double-quoted with
   only the double quote escaped -- backslash and HTAB stay
   verbatim, every non-visible-ASCII byte (obs-text included)
   becomes \xNN with lowercase hex and no zero padding
   (write!(f, "\\x{:x}", b)). *)
let header_value_debug v =
  if v.hv_sensitive then "Sensitive"
  else
    let buf = Buffer.create (String.length v.hv_bytes + 2) in
    Buffer.add_char buf '"';
    String.iter
      (fun c ->
        let code = Char.code c in
        if c = '"' then Buffer.add_string buf "\\\""
        else if code = 9 || (code >= 32 && code < 127) then
          Buffer.add_char buf c
        else Buffer.add_string buf (Printf.sprintf "\\x%x" code))
      v.hv_bytes;
    Buffer.add_char buf '"';
    Buffer.contents buf

let hm_empty : header_map = []

let hm_append map name value =
  if header_name_valid name then
    map @ [ { he_name = lower name; he_value = value } ]
  else map

(* HeaderMap::insert replaces all existing values for the name,
   keeping the position of the first replaced entry. *)
let hm_insert map name value =
  if not (header_name_valid name) then map
  else
    let name = lower name in
    let rec go placed = function
      | [] -> if placed then [] else [ { he_name = name; he_value = value } ]
      | e :: rest when e.he_name = name ->
          if placed then go true rest
          else { he_name = name; he_value = value } :: go true rest
      | e :: rest -> e :: go placed rest
    in
    go false map

let hm_get map name =
  let name = lower name in
  match List.find_opt (fun e -> e.he_name = name) map with
  | Some e -> Some e.he_value
  | None -> None

let hm_get_all map name =
  let name = lower name in
  List.filter_map
    (fun e -> if e.he_name = name then Some e.he_value else None)
    map

let hm_contains map name = hm_get map name <> None

let hm_remove map name =
  let name = lower name in
  List.filter (fun e -> e.he_name <> name) map

(* HeaderMap::extend: each entry of the source replaces in the
   destination (insert semantics per distinct name, first source
   value wins the slot, later source values append).  This is
   the reqwest builder.headers() behaviour request_draft
   replays. *)
let hm_extend map source =
  let names =
    List.fold_left
      (fun acc e -> if List.mem e.he_name acc then acc else acc @ [ e.he_name ])
      [] source
  in
  List.fold_left
    (fun acc name ->
      let values = hm_get_all source name in
      let acc = hm_remove acc name in
      List.fold_left (fun a v -> hm_append a name v) acc values)
    map names

let hm_keys map =
  List.fold_left
    (fun acc e -> if List.mem e.he_name acc then acc else acc @ [ e.he_name ])
    [] map

let hm_len map = List.length map
let hm_is_empty map = map = []

(* apply_default_headers (client.rs): defaults fill only names
   absent from the request; all default values append. *)
let apply_default_headers map defaults =
  List.fold_left
    (fun acc name ->
      if hm_contains acc name then acc
      else
        List.fold_left (fun a v -> hm_append a name v) acc
          (hm_get_all defaults name))
    map (hm_keys defaults)

(* openai_headers.rs constants, verbatim. *)
let chatgpt_account_id_header = "chatgpt-account-id"
let openai_agent_assertion_header = "x-openai-agent-assertion"
let openai_fedramp_header = "x-openai-fedramp"
let openai_organization_header = "openai-organization"
let openai_project_header = "openai-project"

let runtime_auth_headers =
  [ "authorization"; openai_agent_assertion_header;
    chatgpt_account_id_header; openai_fedramp_header ]

(* Runtime auth owns these names even when it omits a header:
   strip before applying runtime-auth headers so a configured
   value cannot survive an omitted runtime value. *)
let strip_runtime_auth_headers map =
  List.fold_left hm_remove map runtime_auth_headers

(* header_map.rs request-id table (field => header), verbatim. *)
let request_id_table =
  [ ("request_id", "x-request-id");
    ("oai_request_id", "x-oai-request-id");
    ("openai_request_id", "x-openai-request-id");
    ("ms_request_id", "x-ms-request-id");
    ("cf_ray", "cf-ray") ]

let request_id_value value =
  match header_value_to_str value with
  | Some id when id <> "" -> Some id
  | _ -> None

let hm_text map name =
  match hm_get map name with
  | Some v -> header_value_to_str v
  | None -> None

let hm_request_id_field map field =
  match List.assoc_opt field request_id_table with
  | None -> None
  | Some header -> (
      match hm_get map header with
      | Some v -> request_id_value v
      | None -> None)

let hm_authorization_error map = hm_text map "x-openai-authorization-error"
let hm_encoded_error_json map = hm_text map "x-error-json"
let hm_active_limit map = hm_text map "x-codex-active-limit"

let hm_imagegen_request_id map =
  match hm_get map "x-codex-imagegen-request-id" with
  | Some v -> request_id_value v
  | None -> None

(* preferred_request_id: request > oai > openai > ms (cf-ray is
   not in the preference chain upstream). *)
let hm_preferred_request_id map =
  let rec go = function
    | [] -> None
    | field :: rest -> (
        match hm_request_id_field map field with
        | Some _ as hit -> hit
        | None -> go rest)
  in
  go [ "request_id"; "oai_request_id"; "openai_request_id"; "ms_request_id" ]

(* copy_request_id_headers: retain ALL occurrences, in table
   order, grouped by name. *)
let hm_copy_request_id_headers map =
  List.fold_left
    (fun acc (_, name) ->
      List.fold_left (fun a v -> hm_append a name v) acc (hm_get_all map name))
    hm_empty request_id_table

(* RequestIdSummary: entries skip sensitive values; Display is
   "none" or "name: value, ..."; Debug is a map of name->value. *)
let request_id_summary_entries map =
  List.filter_map
    (fun (field, name) ->
      match hm_get map name with
      | Some v when not v.hv_sensitive -> (
          match request_id_value v with
          | Some id -> Some (field, name, id)
          | None -> None)
      | _ -> None)
    request_id_table

let request_id_summary_display map =
  match request_id_summary_entries map with
  | [] -> "none"
  | entries ->
      String.concat ", "
        (List.map (fun (_, name, id) -> name ^ ": " ^ id) entries)

let request_id_summary_debug map =
  let entries = request_id_summary_entries map in
  "{"
  ^ String.concat ", "
      (List.map
       (fun (_, name, id) ->
         Printf.sprintf "%s: %s" (Codex_toml.rust_debug_string name) (Codex_toml.rust_debug_string id))
       entries)
  ^ "}"

(* ---------- URL facts (shared by hosts/endpoints/cookies) ---------- *)

type url_facts = {
  uf_scheme : string;
  uf_username : string;
  uf_password : string option;
  uf_host : string option;
  uf_port : int option;
  uf_path : string;
  uf_query : string option;
}

let url_known_default_port = function
  | "http" | "ws" -> Some 80
  | "https" | "wss" -> Some 443
  | "ftp" -> Some 21
  | _ -> None

let url_port_or_known_default u =
  match u.uf_port with
  | Some _ as p -> p
  | None -> url_known_default_port u.uf_scheme

let url_origin u =
  match u.uf_host with
  | None -> "null"
  | Some host ->
      let port =
        match u.uf_port with
        | Some p when Some p <> url_known_default_port u.uf_scheme ->
            ":" ^ string_of_int p
        | _ -> ""
      in
      u.uf_scheme ^ "://" ^ host ^ port

(* Minimal absolute-URL splitter for the classification surfaces
   (full WHATWG parsing lives in Codex_config_model_provider;
   these callers consume reqwest::Url facts: scheme, host_str,
   port_or_known_default, username, password, path).  Host is
   lowercased like WHATWG domain parsing; a trailing dot is
   preserved (classify_openai_api_url depends on it). *)
let parse_url_facts text =
  let find_sub s sub start =
    let n = String.length s and m = String.length sub in
    let rec go i =
      if i + m > n then None
      else if String.sub s i m = sub then Some i
      else go (i + 1)
    in
    go start
  in
  match find_sub text "://" 0 with
  | None -> None
  | Some i ->
      let scheme = lower (String.sub text 0 i) in
      if scheme = "" then None
      else
        let rest = String.sub text (i + 3) (String.length text - i - 3) in
        let authority_end =
          let rec go j =
            if j >= String.length rest then j
            else if rest.[j] = '/' || rest.[j] = '?' || rest.[j] = '#' then j
            else go (j + 1)
          in
          go 0
        in
        let authority = String.sub rest 0 authority_end in
        let tail =
          String.sub rest authority_end (String.length rest - authority_end)
        in
        let userinfo, hostport =
          match String.rindex_opt authority '@' with
          | Some at ->
              ( Some (String.sub authority 0 at),
                String.sub authority (at + 1)
                  (String.length authority - at - 1) )
          | None -> (None, authority)
        in
        let username, password =
          match userinfo with
          | None -> ("", None)
          | Some ui -> (
              match String.index_opt ui ':' with
              | Some c ->
                  ( String.sub ui 0 c,
                    Some (String.sub ui (c + 1) (String.length ui - c - 1)) )
              | None -> (ui, None))
        in
        let host, port =
          if starts_with hostport "[" then
            match String.index_opt hostport ']' with
            | Some close ->
                let h = String.sub hostport 0 (close + 1) in
                let rest_hp =
                  String.sub hostport (close + 1)
                    (String.length hostport - close - 1)
                in
                if starts_with rest_hp ":" then
                  ( Some (lower h),
                    int_of_string_opt
                      (String.sub rest_hp 1 (String.length rest_hp - 1)) )
                else (Some (lower h), None)
            | None -> (None, None)
          else
            match String.rindex_opt hostport ':' with
            | Some c ->
                let p =
                  String.sub hostport (c + 1) (String.length hostport - c - 1)
                in
                ( Some (lower (String.sub hostport 0 c)),
                  if p = "" then None else int_of_string_opt p )
            | None ->
                ( (if hostport = "" then None else Some (lower hostport)),
                  None )
        in
        let path, query =
          let nofrag =
            match String.index_opt tail '#' with
            | Some h -> String.sub tail 0 h
            | None -> tail
          in
          match String.index_opt nofrag '?' with
          | Some q ->
              ( String.sub nofrag 0 q,
                Some (String.sub nofrag (q + 1) (String.length nofrag - q - 1)) )
          | None -> (nofrag, None)
        in
        Some
          { uf_scheme = scheme; uf_username = username; uf_password = password;
            uf_host = host; uf_port = port;
            uf_path = (if path = "" then "/" else path); uf_query = query }

(* ---------- chatgpt hosts + openai endpoints ---------- *)

let is_allowed_chatgpt_host host =
  let exact = [ "chatgpt.com"; "chat.openai.com"; "chatgpt-staging.com" ] in
  let suffixes = [ ".chatgpt.com"; ".chatgpt-staging.com" ] in
  List.mem host exact || List.exists (ends_with host) suffixes

type openai_destination = Dest_supported | Dest_unsupported | Dest_other

(* classify_openai_api_url (openai_endpoints.rs), quirks kept:
   host strips ONE trailing dot for the supported table, but
   the owned-domain check trims ALL trailing dots, so
   api.openai.com.. is owned-but-unsupported, not Other. *)
let classify_openai_api_url destination =
  match parse_url_facts destination with
  | None -> Dest_other
  | Some url -> (
      match url.uf_host with
      | None -> Dest_other
      | Some raw_host ->
          let host =
            if ends_with raw_host "." then
              String.sub raw_host 0 (String.length raw_host - 1)
            else raw_host
          in
          let trim_dots s =
            let n = ref (String.length s) in
            while !n > 0 && s.[!n - 1] = '.' do
              decr n
            done;
            String.sub s 0 !n
          in
          let owned_domains =
            [ "openai.com"; "openai.org"; "openai-staging.com"; "chatgpt.com";
              "chatgpt-staging.com" ]
          in
          let openai_owned =
            List.exists
              (fun domain ->
                let h = trim_dots host in
                h = domain
                || (ends_with h domain
                    && String.length h > String.length domain
                    && h.[String.length h - String.length domain - 1] = '.'))
              owned_domains
          in
          if not openai_owned then Dest_other
          else
            let supported_hosts =
              [ "api.openai.com"; "gov.api.openai.com"; "us.api.openai.com";
                "eu.api.openai.com"; "au.api.openai.com"; "ca.api.openai.com";
                "jp.api.openai.com"; "in.api.openai.com"; "sg.api.openai.com";
                "kr.api.openai.com"; "gb.api.openai.com"; "ae.api.openai.com";
                "mtls.api.openai.com"; "mtls-us.api.openai.com";
                "mtls-eu.api.openai.com"; "api.openai.org";
                "api.openai-staging.com" ]
            in
            let supported_host =
              List.mem host supported_hosts || is_allowed_chatgpt_host host
            in
            if
              supported_host && url.uf_scheme = "https"
              && url_port_or_known_default url = Some 443
              && url.uf_username = "" && url.uf_password = None
            then Dest_supported
            else Dest_unsupported)

let is_openai_api_url destination =
  classify_openai_api_url destination = Dest_supported

(* ---------- cookie jar本体 (RFC 6265, reqwest::cookie::Jar) ---------- *)

(* The jar reqwest delegates to (cookie_store crate semantics):
   Set-Cookie parsing, domain/path scoping, Secure, expiry
   (Max-Age beats Expires), replacement keeping creation time,
   send order = longer path first, then earlier creation.
   Time is injected (seconds since epoch); no clock is read. *)
type cookie = {
  ck_name : string;
  ck_value : string;
  ck_domain : string;
  ck_host_only : bool;
  ck_path : string;
  ck_secure : bool;
  ck_http_only : bool;
  ck_expires : int64 option; (* None = session cookie *)
  ck_created : int64;
}

type cookie_jar = cookie list

let cookie_default_path uri_path =
  if uri_path = "" || uri_path.[0] <> '/' then "/"
  else
    match String.rindex_opt uri_path '/' with
    | Some 0 | None -> "/"
    | Some i -> String.sub uri_path 0 i

let domain_matches host domain =
  host = domain || ends_with host ("." ^ domain)

let path_matches request_path cookie_path =
  request_path = cookie_path
  || (starts_with request_path cookie_path
      && (ends_with cookie_path "/"
          || (String.length request_path > String.length cookie_path
              && request_path.[String.length cookie_path] = '/')))

(* IMF-fixdate / RFC 850 / asctime expiry parsing, reduced to
   the fields cookie Expires carries.  Month table + day/time
   extraction; invalid dates are ignored (attribute dropped),
   per RFC 6265bis date parsing failure. *)
let cookie_parse_expires text =
  let months =
    [ ("jan", 1); ("feb", 2); ("mar", 3); ("apr", 4); ("may", 5);
      ("jun", 6); ("jul", 7); ("aug", 8); ("sep", 9); ("oct", 10);
      ("nov", 11); ("dec", 12) ]
  in
  let tokens =
    split_on_char ' ' (String.map (fun c -> if c = '-' || c = ',' then ' ' else c) text)
    |> List.filter (fun t -> t <> "")
  in
  let month =
    List.fold_left
      (fun acc t ->
        match acc with
        | Some _ -> acc
        | None -> List.assoc_opt (lower (String.sub t 0 (min 3 (String.length t)))) months)
      None tokens
  in
  let numbers =
    List.filter_map
      (fun t ->
        if contains_sub t ":" then None else int_of_string_opt t)
      tokens
  in
  let time_parts =
    List.fold_left
      (fun acc t ->
        match acc with
        | Some _ -> acc
        | None ->
            if contains_sub t ":" then
              match List.map int_of_string_opt (split_on_char ':' t) with
              | [ Some h; Some m; Some s ] -> Some (h, m, s)
              | _ -> None
            else None)
      None tokens
  in
  match (month, numbers, time_parts) with
  | Some mon, day :: year :: _, Some (h, mi, s) ->
      let year =
        if year >= 70 && year <= 99 then year + 1900
        else if year >= 0 && year <= 69 then year + 2000
        else year
      in
      if day < 1 || day > 31 || year < 1601 then None
      else
        (* days-from-civil (Howard Hinnant), proleptic Gregorian *)
        let y = if mon <= 2 then year - 1 else year in
        let era = (if y >= 0 then y else y - 399) / 400 in
        let yoe = y - (era * 400) in
        let mp = (mon + 9) mod 12 in
        let doy = ((153 * mp) + 2) / 5 + day - 1 in
        let doe = (yoe * 365) + (yoe / 4) - (yoe / 100) + doy in
        let days = (era * 146097) + doe - 719468 in
        Some
          (Int64.add
             (Int64.mul (Int64.of_int days) 86400L)
             (Int64.of_int ((h * 3600) + (mi * 60) + s)))
  | _ -> None

(* Parse one Set-Cookie header value in the context of [url] at
   [now].  Returns None when the cookie is rejected (no '=',
   empty name, Domain attribute not matching the request host,
   __Secure-/__Host- prefix violations). *)
let cookie_parse_set_cookie ~now url header =
  match String.index_opt header ';' with
  | _ -> (
      let parts = split_on_char ';' header in
      match parts with
      | [] -> None
      | first :: attrs -> (
          match String.index_opt first '=' with
          | None -> None
          | Some eq ->
              let name = trim (String.sub first 0 eq) in
              let value =
                trim
                  (String.sub first (eq + 1) (String.length first - eq - 1))
              in
              let value =
                if
                  String.length value >= 2 && value.[0] = '"'
                  && value.[String.length value - 1] = '"'
                then String.sub value 1 (String.length value - 2)
                else value
              in
              if name = "" then None
              else
                match url.uf_host with
                | None -> None
                | Some host ->
                    let domain_attr = ref None in
                    let path_attr = ref None in
                    let secure = ref false in
                    let http_only = ref false in
                    let max_age = ref None in
                    let expires = ref None in
                    List.iter
                      (fun attr ->
                        let attr = trim attr in
                        let aname, avalue =
                          match String.index_opt attr '=' with
                          | Some i ->
                              ( lower (trim (String.sub attr 0 i)),
                                Some
                                  (trim
                                     (String.sub attr (i + 1)
                                        (String.length attr - i - 1))) )
                          | None -> (lower attr, None)
                        in
                        match (aname, avalue) with
                        | "domain", Some d ->
                            let d = lower d in
                            let d =
                              if starts_with d "." then
                                String.sub d 1 (String.length d - 1)
                              else d
                            in
                            if d <> "" then domain_attr := Some d
                        | "path", Some p ->
                            if p <> "" && p.[0] = '/' then path_attr := Some p
                        | "secure", _ -> secure := true
                        | "httponly", _ -> http_only := true
                        | "max-age", Some v -> (
                            match int_of_string_opt v with
                            | Some n -> max_age := Some n
                            | None -> ())
                        | "expires", Some v -> expires := cookie_parse_expires v
                        | _ -> ())
                      attrs;
                    let domain, host_only, domain_ok =
                      match !domain_attr with
                      | None -> (host, true, true)
                      | Some d -> (d, false, domain_matches host d)
                    in
                    let path =
                      match !path_attr with
                      | Some p -> p
                      | None -> cookie_default_path url.uf_path
                    in
                    let prefix_ok =
                      if starts_with name "__Secure-" then
                        !secure && url.uf_scheme = "https"
                      else if starts_with name "__Host-" then
                        !secure && url.uf_scheme = "https" && host_only
                        && path = "/"
                      else true
                    in
                    if not (domain_ok && prefix_ok) then None
                    else
                      let expiry =
                        match !max_age with
                        | Some n -> Some (Int64.add now (Int64.of_int n))
                        | None -> !expires
                      in
                      Some
                        { ck_name = name; ck_value = value; ck_domain = domain;
                          ck_host_only = host_only; ck_path = path;
                          ck_secure = !secure; ck_http_only = !http_only;
                          ck_expires = expiry; ck_created = now }))

(* Jar::set_cookies: expired cookies delete any existing cookie
   with the same (name, domain, path); replacement keeps the
   original creation time for send ordering. *)
let cookie_jar_set ~now jar url headers =
  List.fold_left
    (fun jar header ->
      match cookie_parse_set_cookie ~now url header with
      | None -> jar
      | Some fresh ->
          let same c =
            c.ck_name = fresh.ck_name && c.ck_domain = fresh.ck_domain
            && c.ck_path = fresh.ck_path
          in
          let existing = List.find_opt same jar in
          let jar = List.filter (fun c -> not (same c)) jar in
          let expired =
            match fresh.ck_expires with
            | Some e -> e <= now
            | None -> false
          in
          if expired then jar
          else
            let created =
              match existing with
              | Some old -> old.ck_created
              | None -> fresh.ck_created
            in
            jar @ [ { fresh with ck_created = created } ])
    jar headers

(* Jar::cookies: matching, unexpired cookies in send order
   (longer path first, earlier creation first), joined
   "name=value; ...".  Secure cookies only over https/wss. *)
let cookie_jar_cookies ~now jar url =
  match url.uf_host with
  | None -> None
  | Some host ->
      let secure_transport =
        url.uf_scheme = "https" || url.uf_scheme = "wss"
      in
      let matching =
        List.filter
          (fun c ->
            (if c.ck_host_only then host = c.ck_domain
             else domain_matches host c.ck_domain)
            && path_matches url.uf_path c.ck_path
            && (not c.ck_secure || secure_transport)
            && (match c.ck_expires with
                | Some e -> e > now
                | None -> true))
          jar
      in
      let ordered =
        List.sort
          (fun a b ->
            let by_path =
              compare (String.length b.ck_path) (String.length a.ck_path)
            in
            if by_path <> 0 then by_path
            else Int64.compare a.ck_created b.ck_created)
          matching
      in
      (match ordered with
       | [] -> None
       | _ ->
           Some
             (String.concat "; "
                (List.map (fun c -> c.ck_name ^ "=" ^ c.ck_value) ordered)))

(* ---------- ChatGPT Cloudflare cookie store ---------- *)

let cloudflare_cookie_names =
  [ "__cf_bm"; "__cflb"; "__cfruid"; "__cfseq"; "__cfwaitingroom";
    "__oailb"; "_cfuvid"; "cf_clearance"; "cf_ob_info"; "cf_use_ob" ]

let is_allowed_cloudflare_cookie_name name =
  List.mem name cloudflare_cookie_names || starts_with name "cf_chl_"

let set_cookie_name header =
  match String.index_opt header '=' with
  | None -> None
  | Some i ->
      let name = trim (String.sub header 0 i) in
      if name = "" then None else Some name

let is_allowed_cloudflare_set_cookie_header header =
  match set_cookie_name header with
  | Some name -> is_allowed_cloudflare_cookie_name name
  | None -> false

let is_chatgpt_cookie_url url =
  url.uf_scheme = "https"
  && (match url.uf_host with
      | Some host -> is_allowed_chatgpt_host host
      | None -> false)

(* chatgpt_cookie_url: wss handshake shares the https cookie
   scope; anything else is None. *)
let chatgpt_cookie_url text =
  match parse_url_facts text with
  | None -> None
  | Some url ->
      let url =
        if url.uf_scheme = "wss" then { url with uf_scheme = "https" }
        else url
      in
      if is_chatgpt_cookie_url url then Some url else None

let only_cloudflare_cookies header =
  let kept =
    List.filter_map
      (fun cookie ->
        let cookie = trim cookie in
        match String.index_opt cookie '=' with
        | None -> None
        | Some i ->
            let name = trim (String.sub cookie 0 i) in
            if is_allowed_cloudflare_cookie_name name then Some cookie
            else None)
      (split_on_char ';' header)
  in
  match kept with [] -> None | _ -> Some (String.concat "; " kept)

(* ChatGptCloudflareCookieStore: set only on ChatGPT https URLs
   and only allowlisted names; get re-filters (defense in depth
   against a jar that somehow holds more). *)
let cloudflare_store_set ~now jar url headers =
  if not (is_chatgpt_cookie_url url) then jar
  else
    cookie_jar_set ~now jar url
      (List.filter is_allowed_cloudflare_set_cookie_header headers)

let cloudflare_store_cookies ~now jar url =
  if not (is_chatgpt_cookie_url url) then None
  else
    match cookie_jar_cookies ~now jar url with
    | None -> None
    | Some header -> only_cloudflare_cookies header

(* ChatGptCookieStore: configured cookies are appended after the
   Cloudflare ones on ChatGPT URLs; on other URLs only the
   Cloudflare store answers (which itself refuses non-ChatGPT).
   Sensitive if any part is sensitive. *)
let chatgpt_cookie_store_cookies ~now jar configured url =
  if not (is_chatgpt_cookie_url url) then
    match cloudflare_store_cookies ~now jar url with
    | None -> None
    | Some c -> Some (c, false)
  else
    let cloudflare = cloudflare_store_cookies ~now jar url in
    let sensitive =
      List.exists (fun (_, s) -> s) configured
    in
    let parts =
      (match cloudflare with Some c -> [ c ] | None -> [])
      @ List.map fst configured
    in
    match parts with
    | [] -> None
    | _ -> Some (String.concat "; " parts, sensitive)

(* HttpClientFactory cookie surface: the shared process-global
   Cloudflare store (allowlisted infrastructure cookies only,
   never account/session data) is the same jar HTTP clients
   and the WebSocket handshake read/write.  The factory read
   marks the merged header sensitive unconditionally; the
   factory write retains only allowlisted Set-Cookie headers
   from a ChatGPT https/wss response.  Configured cookies
   stay scoped to their factory and are appended on read. *)
let shared_chatgpt_cloudflare_jar : cookie_jar ref = ref []

let chatgpt_cookie_header ~now configured uri =
  match chatgpt_cookie_url uri with
  | None -> None
  | Some url -> (
      match
        chatgpt_cookie_store_cookies ~now
          !shared_chatgpt_cloudflare_jar configured url
      with
      | None -> None
      | Some (value, _) -> Some (value, true))

let store_chatgpt_response_cookies ~now uri headers =
  match chatgpt_cookie_url uri with
  | None -> ()
  | Some url ->
      let set_cookies =
        List.filter_map header_value_to_str
          (hm_get_all headers "set-cookie")
      in
      shared_chatgpt_cloudflare_jar :=
        cloudflare_store_set ~now !shared_chatgpt_cloudflare_jar url
          set_cookies

(* ---------- routing affinity (__oailb / __cflb pin) ---------- *)

let routing_cookie_names = [ "__oailb"; "__cflb" ]

type routing_affinity = {
  ra_url : url_facts;
  ra_jar : cookie_jar;
  ra_identity : int; (* Arc identity: equality is by capture *)
}

let routing_affinity_counter = ref 0

(* from_response: ambiguous (duplicate) or oversized (>8192
   bytes) routing cookies reject the whole pin; a pin whose jar
   yields no cookie for the URL is None. *)
let routing_affinity_from_response ~now uri headers =
  match chatgpt_cookie_url uri with
  | None -> None
  | Some url ->
      let set_cookies = hm_get_all headers "set-cookie" in
      let rec collect names acc =
        match names with
        | [] -> Some (List.rev acc)
        | name :: rest ->
            let matches =
              List.filter
                (fun v ->
                  match header_value_to_str v with
                  | Some text -> set_cookie_name text = Some name
                  | None -> false)
                set_cookies
            in
            (match matches with
             | [] -> collect rest acc
             | [ single ] ->
                 if String.length single.hv_bytes > 8192 then None
                 else collect rest (single.hv_bytes :: acc)
             | _ -> None)
      in
      (match collect routing_cookie_names [] with
       | None -> None
       | Some cookies ->
           let jar = cookie_jar_set ~now [] url cookies in
           (match cookie_jar_cookies ~now jar url with
            | None -> None
            | Some _ ->
                incr routing_affinity_counter;
                Some
                  { ra_url = url; ra_jar = jar;
                    ra_identity = !routing_affinity_counter }))

let routing_affinity_equal a b = a.ra_identity = b.ra_identity

(* Debug is redacted upstream: the pin never renders. *)
let routing_affinity_debug _affinity = "ChatGptRoutingAffinity { .. }"

(* cookie_header: same origin AND same endpoint path only;
   value is marked sensitive upstream. *)
let routing_affinity_cookie_header ~now affinity uri =
  match chatgpt_cookie_url uri with
  | None -> None
  | Some url ->
      if url_origin url <> url_origin affinity.ra_url
         || url.uf_path <> affinity.ra_url.uf_path
      then None
      else cookie_jar_cookies ~now affinity.ra_jar url

(* merge_cookie_header: routing cookies in the existing header
   are replaced by the pin, unrelated cookies preserved. *)
let routing_affinity_merge ~now affinity uri existing =
  match routing_affinity_cookie_header ~now affinity uri with
  | None -> None
  | Some pin ->
      let parts =
        match existing with
        | None -> []
        | Some text ->
            List.filter
              (fun part ->
                part <> ""
                && not
                     (match String.index_opt part '=' with
                      | Some i ->
                          List.mem (trim (String.sub part 0 i))
                            routing_cookie_names
                      | None -> false))
              (List.map trim (split_on_char ';' text))
      in
      Some (String.concat "; " (parts @ [ pin ]))

(* The pin and any merge carrying it are sensitive header
   values upstream; the string forms above lose that flag, so
   header consumers use these. *)
let routing_affinity_cookie_header_value ~now affinity uri =
  match routing_affinity_cookie_header ~now affinity uri with
  | None -> None
  | Some pin -> header_value ~sensitive:true pin

let routing_affinity_merge_value ~now affinity uri existing =
  match routing_affinity_merge ~now affinity uri existing with
  | None -> None
  | Some merged -> header_value ~sensitive:true merged

(* ---------- network policy本体 (network_policy.rs) ---------- *)

type destination_policy =
  | Policy_unrestricted
  | Policy_restricted of string list (* exact normalized hosts, sorted set *)

type network_policy_denied =
  | Denied_unavailable
  | Denied_destination
  | Denied_revoked
  | Denied_unsupported_transport

let network_policy_denied_display = function
  | Denied_unavailable -> "application network policy is unavailable"
  | Denied_destination -> "destination denied by application network policy"
  | Denied_revoked -> "application network permission was revoked"
  | Denied_unsupported_transport ->
      "this SDK transport is disabled by application network restrictions"

let destination_policy_allows policy url =
  match policy with
  | Policy_unrestricted -> true
  | Policy_restricted hosts ->
      (url.uf_scheme = "https" || url.uf_scheme = "wss")
      && (match url.uf_host with
          | Some host ->
              let host =
                if ends_with host "." then
                  String.sub host 0 (String.length host - 1)
                else host
              in
              List.mem host hosts
          | None -> false)

type permit_destination =
  | Permit_url of url_facts
  | Permit_unrestricted_sdk

let permit_destination_allowed_by destination policy =
  match destination with
  | Permit_url url -> destination_policy_allows policy url
  | Permit_unrestricted_sdk -> policy = Policy_unrestricted

type network_permit = {
  np_destination : permit_destination;
  np_revoked : bool ref;
  np_managed : bool;
}

type policy_state = {
  mutable ps_policy : destination_policy option;
  mutable ps_revision : int;
  mutable ps_account : int;
  mutable ps_permits : network_permit list;
  mutable ps_changes : int; (* watch-channel generation *)
}

type network_policy = {
  npl_state : policy_state option;
  npl_endpoints : string list option; (* exact URL strings, sorted set *)
  npl_account : int option;
}

type network_policy_controller = { npc_state : policy_state }

let network_policy_controller_new () =
  { npc_state =
      { ps_policy = None; ps_revision = 0; ps_account = 0; ps_permits = [];
        ps_changes = 0 } }

let controller_policy controller =
  { npl_state = Some controller.npc_state; npl_endpoints = None;
    npl_account = None }

let controller_revision controller = controller.npc_state.ps_revision

(* unavailable: only for the current revision; drops the policy
   (notifying only if one was present) and revokes+dains all
   permits.  Account identity is untouched. *)
let controller_unavailable controller revision =
  let state = controller.npc_state in
  if state.ps_revision = revision then begin
    (match state.ps_policy with
     | Some _ ->
         state.ps_policy <- None;
         state.ps_changes <- state.ps_changes + 1
     | None -> ());
    List.iter (fun p -> p.np_revoked := true) state.ps_permits;
    state.ps_permits <- []
  end

(* publish: stale revision is a no-op returning false; permits
   the new policy no longer allows are revoked but retained;
   change notification only when the policy value changes. *)
let controller_publish controller revision policy =
  let state = controller.npc_state in
  if state.ps_revision <> revision then false
  else begin
    List.iter
      (fun p ->
        if not (permit_destination_allowed_by p.np_destination policy) then
          p.np_revoked := true)
      state.ps_permits;
    if state.ps_policy <> Some policy then begin
      state.ps_policy <- Some policy;
      state.ps_changes <- state.ps_changes + 1
    end;
    true
  end

let network_policy_unmanaged =
  { npl_state = None; npl_endpoints = None; npl_account = None }

let sorted_unique strings =
  List.sort_uniq String.compare strings

(* Endpoint identity is reqwest::Url equality, not raw text:
   scheme/host case, an explicit default port and an empty
   path normalize away, while userinfo, a non-default port,
   the query and the fragment all distinguish endpoints.
   Percent-encoding and dot-segment spellings are not
   normalized here (registered residual); they can only make
   an endpoint restriction narrower, never wider. *)
let canonical_endpoint_url text =
  match parse_url_facts text with
  | None -> text
  | Some url ->
      let fragment =
        match String.index_opt text '#' with
        | Some i -> String.sub text i (String.length text - i)
        | None -> ""
      in
      let userinfo =
        if url.uf_username = "" && url.uf_password = None then ""
        else
          url.uf_username
          ^ (match url.uf_password with
             | Some password -> ":" ^ password
             | None -> "")
          ^ "@"
      in
      let port =
        match url.uf_port with
        | Some p when Some p <> url_known_default_port url.uf_scheme ->
            ":" ^ string_of_int p
        | _ -> ""
      in
      url.uf_scheme ^ "://" ^ userinfo
      ^ Option.value url.uf_host ~default:""
      ^ port ^ url.uf_path
      ^ (match url.uf_query with Some q -> "?" ^ q | None -> "")
      ^ fragment

(* restrict_to_endpoints intersects with any existing endpoint
   restriction; it can only narrow. *)
let policy_restrict_to_endpoints policy endpoints =
  let endpoints = sorted_unique (List.map canonical_endpoint_url endpoints) in
  let merged =
    match policy.npl_endpoints with
    | None -> endpoints
    | Some existing ->
        List.filter (fun e -> List.mem e endpoints) existing
  in
  { policy with npl_endpoints = Some merged }

let policy_for_current_account policy =
  { policy with
    npl_account =
      (match policy.npl_state with
       | Some state -> Some state.ps_account
       | None -> None) }

(* with_account_binding: different managed controllers or
   different account bindings cannot authorize together (None);
   endpoint restrictions intersect. *)
let policy_with_account_binding policy credentials =
  let state_result =
    match (policy.npl_state, credentials.npl_state) with
    | Some a, Some b -> if a == b then Some policy.npl_state else None
    | None, Some _ -> Some credentials.npl_state
    | Some _, None -> Some policy.npl_state
    | None, None -> Some None
  in
  match state_result with
  | None -> None
  | Some state -> (
      match (policy.npl_account, credentials.npl_account) with
      | Some a, Some b when a <> b -> None
      | _ ->
          let account =
            match policy.npl_account with
            | Some _ as a -> a
            | None -> credentials.npl_account
          in
          let bound =
            { npl_state = state; npl_endpoints = policy.npl_endpoints;
              npl_account = account }
          in
          Some
            (match credentials.npl_endpoints with
             | None -> bound
             | Some endpoints -> policy_restrict_to_endpoints bound endpoints))

let policy_is_managed policy = policy.npl_state <> None

let policy_revision policy =
  match policy.npl_state with
  | Some state -> state.ps_revision
  | None -> 0

(* changes(): a watch receiver over the notification
   generation.  Subscribing marks the current generation
   seen; publishing an unchanged policy, or failing a load
   that had no policy, does not notify (the generation only
   advances on an effective change, unavailable-with-policy
   and invalidate).  Unmanaged policies have no receiver. *)
type policy_changes = {
  pc_state : policy_state;
  mutable pc_seen : int;
}

let policy_changes policy =
  match policy.npl_state with
  | None -> None
  | Some state -> Some { pc_state = state; pc_seen = state.ps_changes }

let policy_changes_has_changed changes =
  changes.pc_state.ps_changes <> changes.pc_seen

(* changed().await: resolves once a notification is pending
   and marks it seen; with none pending the caller would
   wait, so the synchronous form reports that instead of
   fabricating a change. *)
let policy_changes_changed changes =
  if policy_changes_has_changed changes then begin
    changes.pc_seen <- changes.pc_state.ps_changes;
    Ok ()
  end
  else Error "no pending policy change"

(* invalidate (read side): revision+account advance, policy
   dropped, all permits revoked and drained. *)
let policy_invalidate policy =
  match policy.npl_state with
  | None -> ()
  | Some state ->
      state.ps_revision <- state.ps_revision + 1;
      state.ps_account <- state.ps_account + 1;
      state.ps_policy <- None;
      state.ps_changes <- state.ps_changes + 1;
      List.iter (fun p -> p.np_revoked := true) state.ps_permits;
      state.ps_permits <- []

let policy_acquire_destination policy destination =
  match policy.npl_state with
  | None ->
      Ok
        { np_destination = destination; np_revoked = ref false;
          np_managed = false }
  | Some state -> (
      match policy.npl_account with
      | Some account when account <> state.ps_account -> Error Denied_revoked
      | _ -> (
          match state.ps_policy with
          | None -> Error Denied_unavailable
          | Some current ->
              if not (permit_destination_allowed_by destination current) then
                Error
                  (match destination with
                   | Permit_url _ -> Denied_destination
                   | Permit_unrestricted_sdk -> Denied_unsupported_transport)
              else
                let permit =
                  { np_destination = destination; np_revoked = ref false;
                    np_managed = true }
                in
                state.ps_permits <- state.ps_permits @ [ permit ];
                Ok permit))

(* acquire: endpoint restriction is checked BEFORE the managed
   policy (and before proxy resolution/DNS upstream). *)
let policy_acquire policy url_text url =
  match policy.npl_endpoints with
  | Some endpoints
    when not (List.mem (canonical_endpoint_url url_text) endpoints) ->
      Error Denied_destination
  | _ -> policy_acquire_destination policy (Permit_url url)

let policy_acquire_for_unsupported_sdk policy =
  match policy.npl_endpoints with
  | Some _ -> Error Denied_unsupported_transport
  | None -> policy_acquire_destination policy Permit_unrestricted_sdk

let permit_check permit =
  if permit.np_managed && !(permit.np_revoked) then Error Denied_revoked
  else Ok ()

(* permit.run: biased select -- revocation wins over a result
   that completes at the same instant. *)
let permit_run permit operation_result =
  match permit_check permit with
  | Error _ as e -> e
  | Ok () -> Ok operation_result

(* ---------- request draft本体 (request_draft.rs) ---------- *)

(* Header operations are the sole header state until build;
   replay order decides precedence, and reqwest owns URL
   authentication: building a request whose URL carries
   userinfo inserts Authorization: Basic base64(user:pass)
   unless an Authorization header is already present after
   replay.  Redirects/TLS retries reuse the built request
   without repeating construction. *)
type header_update =
  | Replace_headers of header_map
  | Append_header of string * header_value

type request_draft = {
  rd_method : string;
  rd_url : string;
  rd_headers : header_update list;
  rd_body : string option;
  rd_body_replayable : bool;
  rd_body_streaming : bool;
  rd_private_body : bool;
  rd_same_origin_redirects_only : bool;
  rd_timeout_ms : int option;
  rd_version : string;
}

let draft_from_request ~method_ ~url ~headers ~body =
  { rd_method = method_; rd_url = url;
    rd_headers = [ Replace_headers headers ]; rd_body = body;
    rd_body_replayable = true; rd_body_streaming = false;
    rd_private_body = false;
    rd_same_origin_redirects_only = false; rd_timeout_ms = None;
    rd_version = "HTTP/1.1" }

let draft_extend_headers draft headers =
  { draft with rd_headers = draft.rd_headers @ [ Replace_headers headers ] }

let draft_append_header draft name value =
  { draft with rd_headers = draft.rd_headers @ [ Append_header (name, value) ] }

let base64_encode text =
  let alphabet =
    "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
  in
  let n = String.length text in
  let buf = Buffer.create (((n + 2) / 3) * 4) in
  let rec go i =
    if i < n then begin
      let a = Char.code text.[i] in
      let b = if i + 1 < n then Char.code text.[i + 1] else 0 in
      let c = if i + 2 < n then Char.code text.[i + 2] else 0 in
      Buffer.add_char buf alphabet.[a lsr 2];
      Buffer.add_char buf alphabet.[((a land 3) lsl 4) lor (b lsr 4)];
      Buffer.add_char buf
        (if i + 1 < n then alphabet.[((b land 15) lsl 2) lor (c lsr 6)]
         else '=');
      Buffer.add_char buf (if i + 2 < n then alphabet.[c land 63] else '=');
      go (i + 3)
    end
  in
  go 0;
  Buffer.contents buf

type built_request = {
  br_method : string;
  br_url : string;
  br_headers : header_map;
  br_body : string option;
  br_body_replayable : bool;
  br_body_streaming : bool;
  br_timeout_ms : int option;
  br_version : string;
}

(* reqwest URL authentication: userinfo is percent-decoded
   and read as lossy UTF-8 (invalid sequences become U+FFFD),
   so "user:p%40ss" authenticates as user:p@ss and a lone
   password (empty username) still produces a Basic header. *)
let percent_decode_lossy text =
  let hex c =
    if c >= '0' && c <= '9' then Char.code c - Char.code '0'
    else if c >= 'a' && c <= 'f' then Char.code c - Char.code 'a' + 10
    else if c >= 'A' && c <= 'F' then Char.code c - Char.code 'A' + 10
    else -1
  in
  let bytes = Buffer.create (String.length text) in
  let rec decode i =
    if i < String.length text then begin
      if
        text.[i] = '%' && i + 2 < String.length text
        && hex text.[i + 1] >= 0 && hex text.[i + 2] >= 0
      then begin
        Buffer.add_char bytes
          (Char.chr ((hex text.[i + 1] * 16) + hex text.[i + 2]));
        decode (i + 3)
      end
      else begin
        Buffer.add_char bytes text.[i];
        decode (i + 1)
      end
    end
  in
  decode 0;
  let raw = Buffer.contents bytes in
  let out = Buffer.create (String.length raw) in
  let cont i =
    i < String.length raw
    && Char.code raw.[i] >= 0x80 && Char.code raw.[i] < 0xc0
  in
  let rec lossy i =
    if i < String.length raw then begin
      let lead = Char.code raw.[i] in
      let width, min_cp =
        if lead < 0x80 then (1, 0)
        else if lead >= 0xc2 && lead < 0xe0 then (2, 0x80)
        else if lead >= 0xe0 && lead < 0xf0 then (3, 0x800)
        else if lead >= 0xf0 && lead < 0xf5 then (4, 0x10000)
        else (0, 0)
      in
      let valid =
        width > 0 && i + width <= String.length raw
        && (let ok = ref true in
            for k = 1 to width - 1 do
              if not (cont (i + k)) then ok := false
            done;
            !ok)
        &&
        let cp =
          let acc =
            ref (lead land (0x7f lsr width))
          in
          for k = 1 to width - 1 do
            acc := (!acc lsl 6) lor (Char.code raw.[i + k] land 0x3f)
          done;
          !acc
        in
        cp >= min_cp && cp <= 0x10ffff
        && not (cp >= 0xd800 && cp <= 0xdfff)
      in
      if valid then begin
        Buffer.add_substring out raw i width;
        lossy (i + width)
      end
      else begin
        Buffer.add_string out "\xef\xbf\xbd";
        (* consume a valid continuation prefix, as
           String::from_utf8_lossy does *)
        let rec prefix k =
          if k < width && cont (i + k) then prefix (k + 1) else k
        in
        lossy (i + max 1 (prefix 1))
      end
    end
  in
  lossy 0;
  Buffer.contents out

(* build(): replay header updates in order through a fresh
   builder (Replace = builder.headers extend semantics, Append
   = builder.header append), then URL authentication, then the
   draft's body/timeout/version move over. *)
let draft_build draft =
  let headers =
    List.fold_left
      (fun acc update ->
        match update with
        | Replace_headers map -> hm_extend acc map
        | Append_header (name, value) -> hm_append acc name value)
      hm_empty draft.rd_headers
  in
  let headers =
    match parse_url_facts draft.rd_url with
    | Some url
      when (url.uf_username <> "" || url.uf_password <> None)
           && not (hm_contains headers "authorization") ->
        let password = Option.value url.uf_password ~default:"" in
        let encoded =
          base64_encode
            (percent_decode_lossy url.uf_username ^ ":"
             ^ percent_decode_lossy password)
        in
        (match header_value ~sensitive:true ("Basic " ^ encoded) with
         | Some v -> hm_insert headers "authorization" v
         | None -> headers)
    | _ -> headers
  in
  { br_method = draft.rd_method; br_url = draft.rd_url; br_headers = headers;
    br_body = draft.rd_body; br_body_replayable = draft.rd_body_replayable;
    br_body_streaming = draft.rd_body_streaming;
    br_timeout_ms = draft.rd_timeout_ms; br_version = draft.rd_version }

(* prevent_body_redirects: wrapping the body as a stream keeps
   the exact length but makes try_clone fail, so redirects and
   retries cannot replay it. *)
let prevent_body_redirects request =
  { request with br_body_replayable = false }

let request_try_clone request =
  if request.br_body = None || request.br_body_replayable then Some request
  else None


(* ---------- client.rs trace_headers ---------- *)

(* W3C TraceContext propagation of the current span:
   traceparent 00-<32 hex trace id>-<16 hex span id>-<flags>,
   plus tracestate when present.  An invalid span context
   (zero or malformed ids) injects nothing, matching the
   propagator skipping an invalid context. *)
let is_hex_id length text =
  String.length text = length
  && String.for_all
       (fun c ->
         (c >= '0' && c <= '9') || (c >= 'a' && c <= 'f')
         || (c >= 'A' && c <= 'F'))
       text
  && String.exists (fun c -> c <> '0') text

let trace_headers_of_span_context ~trace_id ~span_id ~sampled
    ~tracestate =
  if not (is_hex_id 32 trace_id && is_hex_id 16 span_id) then []
  else
    let traceparent =
      Printf.sprintf "00-%s-%s-%s"
        (String.lowercase_ascii trace_id)
        (String.lowercase_ascii span_id)
        (if sampled then "01" else "00")
    in
    ("traceparent", traceparent)
    ::
    (match tracestate with
     | Some state when state <> "" -> [ ("tracestate", state) ]
     | _ -> [])

let parse_traceparent value =
  match String.split_on_char '-' value with
  | [ "00"; trace_id; span_id; flags ]
    when is_hex_id 32 trace_id && is_hex_id 16 span_id
         && String.length flags = 2 ->
      Some
        ( String.lowercase_ascii trace_id,
          String.lowercase_ascii span_id,
          flags = "01" )
  | _ -> None
