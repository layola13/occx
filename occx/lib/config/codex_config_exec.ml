(* Live execution backend本体 + cloud backend execution +
   generated-schema body + crate goldens + precision corners
   (round 13, T1 config line).  Closes the round-12 remaining
   long tail on the semantic side:

   - Live execution backend semantics behind the injection
     boundary: http-client/src/{header_map,request_draft,
     network_policy,chatgpt_hosts,chatgpt_cloudflare_cookies,
     chatgpt_routing_affinity,openai_headers,openai_endpoints,
     route_aware_client_pool,route_aware_client_pool/execution}
     .rs transcribed as executable state machines (header map,
     cookie jar, network-policy permits/revocation, request
     draft replay, route-aware pool cache + execution loop with
     redirect / Windows-407 / rustls-fallback retries), plus the
     socket/TLS/zstd/CFNetwork/WinHTTP本体 those decisions drive:
     Happy-Eyeballs connect scheduling, TLS record layer +
     ClientHello/ServerHello grammar + certificate decision
     chain, a real zstd frame codec (encode raw/RLE blocks,
     decode raw/RLE/Huffman/FSE compressed blocks, xxHash64
     content checksum), CFNetwork proxy-stream callback state
     machine and WinHTTP handle/option/callback lifecycle.
     Nothing here opens a socket, resolves DNS, calls CFNetwork
     or WinHTTP (hard instruction to 2026-12-24 07:36 CST: no
     network testing, no login/dialogue testing, transcription
     only, minimal build sanity); the platform call into these
     bodies is the provider/http track's, exactly as upstream
     splits reqwest/hyper/rustls from codex-http-client.
   - Cloud backend execution: the config-bundle fetch sequence
     composed over the pool/policy/cache semantics (permit per
     hop, bootstrap system-proxy fallback, cache publish only
     when current, refresh coalescing generations), wiring
     Codex_config_cloud / Codex_config_cloud_backend decisions
     into one executable order.
   - Generated schema体: a schemars-0.8.22-style generator
     engine over type descriptors (struct/enum representations:
     externally/adjacently/internally tagged, untagged,
     transparent, flatten, rename rules, deny_unknown_fields,
     defaults, definition registration/dedup/recursion, root
     assembly with $schema/title/definitions), so the schema
     body is generated, not only inventoried/validated.
   - PAC host-object本体 (round-12 residue: regex literals,
     prototypes, Date): ECMA Date time-value arithmetic +
     parsing/formatting, RegExp host object (exec/test/
     lastIndex, String match/replace $-substitution/split/
     search) over the round-11/12 ECMA engines, and String/
     Array/Object/Number prototype method semantics.
   - Precision corners: v-flag negated string-class complement,
     \q{...} longest-first alternation order, RGI_Emoji
     sequence recognizer (keycap/flag/modifier/tag/ZWJ/
     presentation), additional ryu/zmij + regex_lite span
     goldens.
   - Crate goldens r13: computed goldens over the bodies above
     plus pending-differential entries (real zstd level-3 byte
     output, CFNetwork/WinHTTP platform behaviour, ICU Unicode
     version) that are never presented as verified.

   Reuse (iron rule, copy-style; occx config links only
   unix/str, never ocaml_opencode_lib): sqrequest/sq_tls.ml
   ClientHello extension shape (SNI omitted for IP literals,
   pre_shared_key last, binder truncation) and record-layer
   framing carried and rewritten to the rustls/reqwest surface;
   sqrequest/sqrequest.ml chunked/content-length response
   decisions carried into the HTTP/1.1 wire parser; ococ
   lib/js_subset.ml coercion shape via the PAC host values;
   Codex_config_live route/policy/failure types,
   Codex_config_body redirect/header decisions,
   Codex_config_cloud JSON + cache decisions,
   Codex_config_schema JSON value/printer,
   Codex_config_effects/interp ECMA engines,
   Codex_config_state SHA-256, Codex_config_longtail trim.
   ococ has no route-aware pool, network-policy permits,
   cookie jar, zstd codec, schemars generator or ECMA Date/
   RegExp host object (sqrequest fixed egress, opencode config
   unvalidated); those bodies are new, surface rewritten. *)

module Live = Codex_config_live
module Body = Codex_config_body
module Cloud = Codex_config_cloud
module Schema = Codex_config_schema
module Eff = Codex_config_effects
module Interp = Codex_config_interp
module LT = Codex_config_longtail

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
      (List.map (fun (_, name, id) -> Printf.sprintf "%S: %S" name id) entries)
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

(* restrict_to_endpoints intersects with any existing endpoint
   restriction; it can only narrow. *)
let policy_restrict_to_endpoints policy endpoints =
  let endpoints = sorted_unique endpoints in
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
  | Some endpoints when not (List.mem url_text endpoints) ->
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
  rd_private_body : bool;
  rd_same_origin_redirects_only : bool;
  rd_timeout_ms : int option;
  rd_version : string;
}

let draft_from_request ~method_ ~url ~headers ~body =
  { rd_method = method_; rd_url = url;
    rd_headers = [ Replace_headers headers ]; rd_body = body;
    rd_body_replayable = true; rd_private_body = false;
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
  br_timeout_ms : int option;
  br_version : string;
}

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
      when url.uf_username <> "" && not (hm_contains headers "authorization") ->
        let password = Option.value url.uf_password ~default:"" in
        let encoded = base64_encode (url.uf_username ^ ":" ^ password) in
        (match header_value ~sensitive:true ("Basic " ^ encoded) with
         | Some v -> hm_insert headers "authorization" v
         | None -> headers)
    | _ -> headers
  in
  { br_method = draft.rd_method; br_url = draft.rd_url; br_headers = headers;
    br_body = draft.rd_body; br_body_replayable = draft.rd_body_replayable;
    br_timeout_ms = draft.rd_timeout_ms; br_version = draft.rd_version }

(* prevent_body_redirects: wrapping the body as a stream keeps
   the exact length but makes try_clone fail, so redirects and
   retries cannot replay it. *)
let prevent_body_redirects request =
  { request with br_body_replayable = false }

let request_try_clone request =
  if request.br_body = None || request.br_body_replayable then Some request
  else None

(* ---------- route-aware pool本体 ---------- *)

type custom_ca_fallback =
  | Ca_legacy_direct
  | Ca_disabled
  | Ca_legacy_transport_default

type selected_tls_backend = Tls_transport_default | Tls_rustls_fallback

type proxy_routing = Routing_direct | Routing_transport_default

let max_cached_routes = 16

type pool_error =
  | Pool_resolve of string
  | Pool_build of string
  | Pool_build_task of string

let pool_error_display = function
  | Pool_resolve e -> "failed to resolve the outbound proxy route: " ^ e
  | Pool_build e -> e
  | Pool_build_task e -> "HTTP transport construction task failed: " ^ e

type route_request_error =
  | Rr_policy of network_policy_denied
  | Rr_request of string * int option (* message, status *)
  | Rr_route of pool_error
  | Rr_build of string
  | Rr_unsupported_redirect_scheme of string
  | Rr_too_many_redirects
  | Rr_timeout

let route_request_error_display = function
  | Rr_policy denied -> network_policy_denied_display denied
  | Rr_request (message, _) -> message
  | Rr_route e -> pool_error_display e
  | Rr_build e -> "failed to build route-aware request: " ^ e
  | Rr_unsupported_redirect_scheme scheme ->
      "redirect target uses unsupported URL scheme: " ^ scheme
  | Rr_too_many_redirects -> "too many redirects"
  | Rr_timeout -> "route-aware request timed out"

let route_request_error_status = function
  | Rr_request (_, status) -> status
  | _ -> None

(* failure_class: timeout first, then 407 status, then the
   source chain (rustls/native-tls marker, tunnel-auth string),
   then build-error classes.  [chain] is the transcribed source
   chain: marker strings the downcast walk would see. *)
let route_failure_class ~is_timeout ~chain error =
  if is_timeout then Some Live.Connect_timeout
  else if route_request_error_status error = Some 407 then
    Some Live.Proxy_authentication_required
  else if
    List.exists
      (fun marker -> marker = "rustls::Error" || marker = "native_tls::Error")
      chain
  then Some Live.Tls_error
  else if
    List.exists
      (fun marker -> marker = "tunnel error: proxy authorization required")
      chain
  then Some Live.Proxy_authentication_required
  else
    match error with
    | Rr_route (Pool_build message)
      when contains_sub message "custom CA"
           || contains_sub message "explicit TLS" ->
        Some Live.Tls_error
    | Rr_route (Pool_build message)
      when contains_sub message "invalid proxy" ->
        Some Live.Invalid_proxy_config
    | Rr_route (Pool_resolve _) -> Some Live.Proxy_resolution_unavailable
    | _ -> None

type pool_client = { pc_id : int; pc_route : Live.outbound_proxy_route }

type route_pool = {
  rp_policy : Live.outbound_proxy_policy;
  rp_custom_ca_fallback : custom_ca_fallback;
  rp_direct_proxy : bool;
  rp_follows_redirects : bool;
  rp_network_policy_managed : bool;
  rp_protects_sensitive : bool;
  rp_tls_fallback_enabled : bool;
  rp_unix_socket : string option;
  rp_default_headers : header_map;
  mutable rp_clients : (Live.outbound_proxy_route * pool_client) list;
  mutable rp_socket_identity : (int * int * int * int) option;
  mutable rp_next_client_id : int;
  mutable rp_rustls_routes : Live.outbound_proxy_route list;
  mutable rp_rustls_origins : (string * Live.outbound_proxy_route) list;
}

let route_pool_new policy =
  { rp_policy = policy; rp_custom_ca_fallback = Ca_disabled;
    rp_direct_proxy = false; rp_follows_redirects = true;
    rp_network_policy_managed = false; rp_protects_sensitive = false;
    rp_tls_fallback_enabled = false; rp_unix_socket = None;
    rp_default_headers = hm_empty; rp_clients = [];
    rp_socket_identity = None; rp_next_client_id = 1; rp_rustls_routes = [];
    rp_rustls_origins = [] }

let pool_with_outbound_proxy_policy pool policy = { pool with rp_policy = policy }
let pool_with_direct_proxy pool = { pool with rp_direct_proxy = true }

let pool_with_legacy_custom_ca_fallback pool =
  { pool with rp_custom_ca_fallback = Ca_legacy_transport_default }

let pool_with_legacy_direct pool =
  { pool with rp_custom_ca_fallback = Ca_legacy_direct }

let pool_with_tls_backend_fallback pool =
  { pool with rp_tls_fallback_enabled = true }

let pool_for_unix_socket pool path =
  { pool with
    rp_direct_proxy = true; rp_follows_redirects = false;
    rp_unix_socket = Some path }

(* follows_redirects_manually: builder follows redirects AND
   (system-proxy policy OR managed network policy OR sensitive
   header protection OR rustls fallback cache present). *)
let pool_follows_redirects_manually pool =
  pool.rp_follows_redirects
  && (pool.rp_policy = Live.Respect_system_proxy
      || pool.rp_network_policy_managed || pool.rp_protects_sensitive
      || pool.rp_tls_fallback_enabled)

(* client_builder_for_route / rustls_client_for_route redirect
   posture: manual following disables reqwest redirects on the
   per-route client. *)
let pool_client_redirects_enabled pool =
  pool.rp_follows_redirects && not (pool_follows_redirects_manually pool)

type build_decision =
  | Build_with_custom_ca_fallback of proxy_routing
  | Build_for_resolved_route

(* The (policy, custom_ca_fallback) match in
   client_for_url_with_resolver, verbatim arms. *)
let pool_build_decision pool =
  match (pool.rp_policy, pool.rp_custom_ca_fallback) with
  | _, Ca_legacy_direct -> Build_with_custom_ca_fallback Routing_direct
  | Live.Reqwest_default, Ca_legacy_transport_default ->
      Build_with_custom_ca_fallback Routing_transport_default
  | Live.Reqwest_default, Ca_disabled
  | Live.Respect_system_proxy, Ca_disabled
  | Live.Respect_system_proxy, Ca_legacy_transport_default ->
      Build_for_resolved_route

let pool_route_is_direct pool =
  pool.rp_direct_proxy || pool.rp_custom_ca_fallback = Ca_legacy_direct

(* Unix-socket identity check: a replaced listener (dev/ino/
   ctime/ctime_nsec change, or metadata gone) clears the whole
   client cache; identity is recorded either way. *)
let pool_check_socket_identity pool identity =
  if pool.rp_unix_socket <> None then begin
    if identity = None || identity <> pool.rp_socket_identity then
      pool.rp_clients <- [];
    pool.rp_socket_identity <- identity
  end

let pool_remember_rustls pool origin route =
  if not (List.mem route pool.rp_rustls_routes) then
    pool.rp_rustls_routes <- pool.rp_rustls_routes @ [ route ];
  if not (List.mem (origin, route) pool.rp_rustls_origins) then
    pool.rp_rustls_origins <- pool.rp_rustls_origins @ [ (origin, route) ]

let pool_requires_rustls pool url route =
  match parse_url_facts url with
  | Some facts ->
      List.mem (url_origin facts, route) pool.rp_rustls_origins
  | None -> false

(* client_for_url_with_resolver decision order over injected
   resolve/build facts:
   1. direct pools skip resolution entirely;
   2. unix-socket identity eviction;
   3. remembered rustls destination with a cached rustls client
      wins over the transport-default cache;
   4. cached route client;
   5. build (double-checked under the build lock upstream),
      evicting one arbitrary route at MAX_CACHED_ROUTES=16
      (HashMap iteration upstream; first-inserted here, the
      registered deterministic choice), then insert. *)
let pool_client_for_url pool ~url ~resolve_route ~socket_identity ~build =
  let route_result =
    if pool_route_is_direct pool then Ok Live.Direct
    else
      match resolve_route url with
      | Ok route -> Ok route
      | Error e -> Error (Pool_resolve e)
  in
  match route_result with
  | Error _ as e -> e
  | Ok route ->
      pool_check_socket_identity pool socket_identity;
      if
        pool.rp_tls_fallback_enabled && pool_requires_rustls pool url route
        && List.mem route pool.rp_rustls_routes
      then
        Ok
          ( route,
            { pc_id = 0; pc_route = route },
            Tls_rustls_fallback )
      else
        match List.assoc_opt route pool.rp_clients with
        | Some client -> Ok (route, client, Tls_transport_default)
        | None -> (
            match build (pool_build_decision pool) route with
            | Error e -> Error (Pool_build e)
            | Ok () ->
                let client =
                  { pc_id = pool.rp_next_client_id; pc_route = route }
                in
                pool.rp_next_client_id <- pool.rp_next_client_id + 1;
                if List.length pool.rp_clients >= max_cached_routes then
                  pool.rp_clients <-
                    (match pool.rp_clients with
                     | _ :: rest -> rest
                     | [] -> []);
                pool.rp_clients <- pool.rp_clients @ [ (route, client) ];
                Ok (route, client, Tls_transport_default))

(* ---------- execution loop本体 (execution.rs) ---------- *)

type hop_outcome =
  | Hop_response of int * header_map (* status, headers *)
  | Hop_error of route_request_error * string list (* error, source chain *)
  | Hop_connect_error of route_request_error * string list

type execution_step =
  | Exec_send of built_request * Live.outbound_proxy_route * selected_tls_backend
  | Exec_retry_windows_proxy of built_request
  | Exec_retry_rustls of built_request
  | Exec_redirect of built_request
  | Exec_done of int * header_map
  | Exec_failed of route_request_error

(* set_remaining_timeout: an expired/zero remaining budget is
   RouteAwareRequestError::Timeout before the hop runs. *)
let set_remaining_timeout ~now_ms ~deadline_ms request =
  match deadline_ms with
  | None -> Ok request
  | Some deadline ->
      let remaining = deadline - now_ms in
      if remaining <= 0 then Error Rr_timeout
      else Ok { request with br_timeout_ms = Some remaining }

(* One execution, as a state machine over injected hop outcomes.
   Order transcribed from send_authorized:
   outer permit acquire (send_with_resolver) -> per hop: permit
   acquire, route+client select, draft build once + default
   headers, unix-socket proxy-authorization removal, route-change
   proxy-authorization removal, remaining timeout, private-body
   wrap on hop 0 only, send; on error: Windows connect-407 retry
   first, else rustls retry; on redirect (manual mode): build
   next request, then scheme gate, redirect-count gate,
   same-origin gate, sensitive-header strip, referer insert.
   [send] performs one hop; [resolve_route]/[build] feed the
   pool; [windows]/[rustls_retry] perform the retry sends and
   return their outcome. *)
let pool_execute pool ~policy ~draft ~now_ms ~resolve_route ~socket_identity
    ~build ~send ~windows_retry ~rustls_retry ~redirect_next =
  let manual = pool_follows_redirects_manually pool in
  let deadline_ms =
    Option.map (fun t -> now_ms + t) draft.rd_timeout_ms
  in
  match parse_url_facts draft.rd_url with
  | None -> Error (Rr_build ("invalid URL: " ^ draft.rd_url))
  | Some initial_url -> (
      match policy_acquire policy draft.rd_url initial_url with
      | Error denied -> Error (Rr_policy denied)
      | Ok _outer_permit ->
          let rec loop request_opt draft_headers redirects previous_route =
            let current_url_text =
              match request_opt with
              | Some r -> r.br_url
              | None -> draft.rd_url
            in
            match parse_url_facts current_url_text with
            | None -> Error (Rr_build ("invalid URL: " ^ current_url_text))
            | Some current_url -> (
                match policy_acquire policy current_url_text current_url with
                | Error denied -> Error (Rr_policy denied)
                | Ok _permit -> (
                    match
                      pool_client_for_url pool ~url:current_url_text
                        ~resolve_route ~socket_identity ~build
                    with
                    | Error e -> Error (Rr_route e)
                    | Ok (route, _client, backend) ->
                        let request, draft_headers =
                          match (request_opt, draft_headers) with
                          | _, Some headers ->
                              let built =
                                draft_build
                                  { draft with rd_headers = headers }
                              in
                              let built =
                                { built with
                                  br_headers =
                                    apply_default_headers built.br_headers
                                      pool.rp_default_headers }
                              in
                              (built, None)
                          | Some r, None -> (r, None)
                          | None, None -> (draft_build draft, None)
                        in
                        let request =
                          if pool.rp_unix_socket <> None then
                            { request with
                              br_headers =
                                hm_remove request.br_headers
                                  "proxy-authorization" }
                          else request
                        in
                        let request =
                          match previous_route with
                          | Some prev when prev <> route ->
                              { request with
                                br_headers =
                                  hm_remove request.br_headers
                                    "proxy-authorization" }
                          | _ -> request
                        in
                        (match
                           set_remaining_timeout ~now_ms ~deadline_ms request
                         with
                         | Error _ as e -> e
                         | Ok request ->
                             let replay = request_try_clone request in
                             let private_body =
                               draft.rd_private_body && redirects = 0
                             in
                             let send_request =
                               if private_body then
                                 prevent_body_redirects request
                               else request
                             in
                             let outcome =
                               send send_request route backend manual
                             in
                             let outcome =
                               match outcome with
                               | Hop_connect_error (error, chain)
                                 when route_failure_class ~is_timeout:false
                                        ~chain error
                                      = Some
                                          Live.Proxy_authentication_required
                                      && (match route with
                                          | Live.Proxy _ -> true
                                          | _ -> false)
                                      && current_url.uf_scheme = "https" ->
                                   windows_retry replay route backend error
                               | Hop_error (Rr_request _ as error, chain)
                               | Hop_connect_error (Rr_request _ as error, chain)
                                 ->
                                   rustls_retry replay route backend error
                                     chain
                               | other -> other
                             in
                             (match outcome with
                              | Hop_error (error, _)
                              | Hop_connect_error (error, _) -> Error error
                              | Hop_response (status, headers) ->
                                  let next =
                                    if manual && Body.is_redirect_status status
                                    then
                                      redirect_next status request headers
                                        (if private_body then None else replay)
                                    else None
                                  in
                                  (match next with
                                   | None -> Ok (status, headers)
                                   | Some next_request -> (
                                       match
                                         parse_url_facts next_request.br_url
                                       with
                                       | None ->
                                           Error
                                             (Rr_build
                                                ("invalid URL: "
                                                 ^ next_request.br_url))
                                       | Some next_url ->
                                           if
                                             next_url.uf_scheme <> "http"
                                             && next_url.uf_scheme <> "https"
                                           then
                                             Error
                                               (Rr_unsupported_redirect_scheme
                                                  next_url.uf_scheme)
                                           else if
                                             redirects >= Body.max_redirects
                                           then Error Rr_too_many_redirects
                                           else if
                                             draft.rd_same_origin_redirects_only
                                             && url_origin current_url
                                                <> url_origin next_url
                                           then
                                             Error (Rr_policy Denied_destination)
                                           else
                                             let sensitive_names =
                                               List.filter_map
                                                 (fun e ->
                                                   if e.he_value.hv_sensitive
                                                   then Some e.he_name
                                                   else None)
                                                 next_request.br_headers
                                             in
                                             let stripped =
                                               if
                                                 url_origin current_url
                                                 = url_origin next_url
                                               then next_request.br_headers
                                               else
                                                 let h =
                                                   List.fold_left hm_remove
                                                     next_request.br_headers
                                                     Body.sensitive_redirect_headers
                                                 in
                                                 if pool.rp_protects_sensitive
                                                 then
                                                   List.fold_left hm_remove h
                                                     sensitive_names
                                                 else h
                                             in
                                             let to_body_fact u =
                                               { Body.uf_scheme = u.uf_scheme;
                                                 Body.uf_host =
                                                   Option.value u.uf_host
                                                     ~default:"";
                                                 Body.uf_port = u.uf_port;
                                                 Body.uf_username =
                                                   u.uf_username;
                                                 Body.uf_password =
                                                   u.uf_password;
                                                 Body.uf_path = u.uf_path;
                                                 Body.uf_query = u.uf_query;
                                                 Body.uf_fragment = None }
                                             in
                                             let with_referer =
                                               let h =
                                                 hm_remove stripped "referer"
                                               in
                                               match
                                                 Body.referer_value
                                                   (to_body_fact current_url)
                                                   (to_body_fact next_url)
                                               with
                                               | Some value -> (
                                                   match header_value value with
                                                   | Some v ->
                                                       hm_insert h "referer" v
                                                   | None -> h)
                                               | None -> h
                                             in
                                             let next_request =
                                               { next_request with
                                                 br_headers = with_referer }
                                             in
                                             loop (Some next_request)
                                               draft_headers (redirects + 1)
                                               (Some route)))))))
          in
          loop None (Some draft.rd_headers) 0 None)

(* retry_with_rustls gate order: cache present, replay present,
   https, not already rustls, should_retry marker, replay
   cloneable; remember only after a successful retry (and never
   for a Windows auth pipe destination). *)
let rustls_retry_gate pool ~backend ~url ~should_retry ~replay =
  if not pool.rp_tls_fallback_enabled then `Return_error
  else if replay = None then `Return_error
  else
    match parse_url_facts url with
    | Some facts when facts.uf_scheme = "https" ->
        if backend = Tls_rustls_fallback || not should_retry then
          `Return_error
        else `Retry
    | _ -> `Return_error

(* retry_windows_proxy gate: proxy route, cloneable replay,
   https only; pipe timeout maps to Timeout, other pipe errors
   return the original error. *)
let windows_retry_gate ~route ~url ~replay =
  match route with
  | Live.Proxy _ -> (
      match (replay, parse_url_facts url) with
      | Some _, Some facts when facts.uf_scheme = "https" -> `Retry
      | _ -> `Return_error)
  | _ -> `Return_error

(* ---------- socket本体: Happy Eyeballs connect schedule ---------- *)

(* RFC 8305 as hyper/reqwest's connector drives it: DNS results
   interleaved IPv6-first, attempts staggered (250ms default,
   resolution delay 50ms before the first attempt when only one
   family has answered), first success wins and cancels the
   rest, all-fail aggregates the last error.  Pure schedule:
   given address facts and per-attempt outcomes with latencies,
   compute the attempt timeline and winner. *)
type address_family = Addr_ipv6 | Addr_ipv4

type resolved_address = { ra_text : string; ra_family : address_family }

let interleave_addresses addresses =
  let v6 = List.filter (fun a -> a.ra_family = Addr_ipv6) addresses in
  let v4 = List.filter (fun a -> a.ra_family = Addr_ipv4) addresses in
  let rec go a b =
    match (a, b) with
    | [], rest -> rest
    | rest, [] -> rest
    | x :: xs, y :: ys -> x :: y :: go xs ys
  in
  go v6 v4

type connect_attempt = {
  ca_address : resolved_address;
  ca_start_ms : int;
  ca_end_ms : int;
  ca_result : (unit, string) result;
}

type connect_outcome =
  | Connected of resolved_address * int (* winner, connect time ms *)
  | Connect_failed of string (* last error, hyper shape *)

let happy_eyeballs ~stagger_ms ~resolution_delay_ms addresses outcomes =
  let ordered = interleave_addresses addresses in
  let rec schedule index start acc =
    match ordered with
    | [] -> List.rev acc
    | _ when index >= List.length ordered -> List.rev acc
    | _ ->
        let address = List.nth ordered index in
        let latency, result =
          match List.assoc_opt address.ra_text outcomes with
          | Some pair -> pair
          | None -> (0, Error "no outcome fact")
        in
        let attempt =
          { ca_address = address; ca_start_ms = start;
            ca_end_ms = start + latency; ca_result = result }
        in
        (* next attempt starts at min(stagger, this failure) *)
        let next_start =
          match result with
          | Ok () -> start + stagger_ms
          | Error _ -> min (start + stagger_ms) (start + latency)
        in
        schedule (index + 1) next_start (attempt :: acc)
  in
  let attempts = schedule 0 resolution_delay_ms [] in
  let successes =
    List.filter (fun a -> a.ca_result = Ok ()) attempts
  in
  match successes with
  | [] ->
      let last_error =
        match List.rev attempts with
        | last :: _ -> (
            match last.ca_result with
            | Error e -> e
            | Ok () -> "connect failed")
        | [] -> "no addresses resolved"
      in
      (attempts, Connect_failed last_error)
  | first :: rest ->
      let winner =
        List.fold_left
          (fun best a -> if a.ca_end_ms < best.ca_end_ms then a else best)
          first rest
      in
      (attempts, Connected (winner.ca_address, winner.ca_end_ms))

let happy_eyeballs_defaults =
  (250 (* stagger ms *), 50 (* resolution delay ms *))

(* ---------- HTTP/1.1 wire本体 (hyper client) ---------- *)

(* Request serialization: origin-form for direct, absolute-form
   for plain-HTTP proxies, CONNECT authority-form for tunnels;
   Host first (hyper writes it from the URI), Content-Length
   from the known body, chunked when streaming/unknown. *)
type http_request_wire = {
  hw_method : string;
  hw_target : string;
  hw_headers : header_map;
  hw_body : string option;
  hw_chunked : bool;
}

let http_request_target ~via_proxy ~connect url =
  match (connect, via_proxy, url.uf_host) with
  | true, _, Some host ->
      host ^ ":" ^ string_of_int (Option.value (url_port_or_known_default url) ~default:443)
  | _, true, Some _ ->
      url.uf_scheme ^ "://" ^ url_origin url
      |> fun _ ->
      let origin = url_origin url in
      origin ^ url.uf_path
      ^ (match url.uf_query with Some q -> "?" ^ q | None -> "")
  | _ ->
      url.uf_path ^ (match url.uf_query with Some q -> "?" ^ q | None -> "")

let http_serialize_request wire =
  let buf = Buffer.create 512 in
  Buffer.add_string buf
    (wire.hw_method ^ " " ^ wire.hw_target ^ " HTTP/1.1\r\n");
  List.iter
    (fun e ->
      Buffer.add_string buf (e.he_name ^ ": " ^ e.he_value.hv_bytes ^ "\r\n"))
    wire.hw_headers;
  (match wire.hw_body with
   | Some body when not wire.hw_chunked ->
       Buffer.add_string buf
         ("content-length: " ^ string_of_int (String.length body) ^ "\r\n")
   | _ ->
       if wire.hw_chunked then
         Buffer.add_string buf "transfer-encoding: chunked\r\n");
  Buffer.add_string buf "\r\n";
  (match wire.hw_body with
   | Some body when wire.hw_chunked ->
       Buffer.add_string buf
         (Printf.sprintf "%x\r\n%s\r\n0\r\n\r\n" (String.length body) body)
   | Some body -> Buffer.add_string buf body
   | None -> ());
  Buffer.contents buf

type http_response_head = {
  hr_version : string;
  hr_status : int;
  hr_reason : string;
  hr_headers : header_map;
  hr_body_framing : [ `Length of int | `Chunked | `Until_close | `No_body ];
  hr_keep_alive : bool;
}

(* Response head parsing (hyper http1): status line, header
   continuation is rejected (obs-fold), duplicate Content-Length
   must agree, Transfer-Encoding chunked wins over
   Content-Length, 1xx/204/304 and HEAD responses have no body,
   Connection: close / HTTP/1.0 without keep-alive closes. *)
let http_parse_response_head ~request_method text =
  let lines = split_on_char '\n' text in
  let lines =
    List.map
      (fun l -> if ends_with l "\r" then String.sub l 0 (String.length l - 1) else l)
      lines
  in
  match lines with
  | [] -> Error "empty response"
  | status_line :: rest -> (
      let parts = split_on_char ' ' status_line in
      match parts with
      | version :: status_text :: reason_parts
        when starts_with version "HTTP/" -> (
          match int_of_string_opt status_text with
          | None -> Error ("invalid status code: " ^ status_text)
          | Some status ->
              let rec collect acc = function
                | [] -> Ok (List.rev acc)
                | "" :: _ -> Ok (List.rev acc)
                | line :: more ->
                    if line <> "" && (line.[0] = ' ' || line.[0] = '\t') then
                      Error "obsolete line folding rejected"
                    else
                      (match String.index_opt line ':' with
                       | None -> Error ("invalid header line: " ^ line)
                       | Some i ->
                           let name = trim (String.sub line 0 i) in
                           let value =
                             trim
                               (String.sub line (i + 1)
                                  (String.length line - i - 1))
                           in
                           (match header_value value with
                            | None -> Error ("invalid header value: " ^ name)
                            | Some v ->
                                collect
                                  ({ he_name = lower name; he_value = v }
                                   :: acc)
                                  more))
              in
              (match collect [] rest with
               | Error _ as e -> e
               | Ok headers ->
                   let lengths =
                     List.filter_map int_of_string_opt
                       (List.map (fun v -> trim v.hv_bytes)
                          (hm_get_all headers "content-length"))
                   in
                   let length_conflict =
                     match lengths with
                     | [] | [ _ ] -> false
                     | first :: others -> List.exists (fun n -> n <> first) others
                   in
                   if length_conflict then
                     Error "conflicting content-length headers"
                   else
                     let chunked =
                       List.exists
                         (fun v ->
                           contains_sub (lower v.hv_bytes) "chunked")
                         (hm_get_all headers "transfer-encoding")
                     in
                     let no_body =
                       request_method = "HEAD"
                       || (status >= 100 && status < 200)
                       || status = 204 || status = 304
                     in
                     let framing =
                       if no_body then `No_body
                       else if chunked then `Chunked
                       else
                         match lengths with
                         | n :: _ -> `Length n
                         | [] -> `Until_close
                     in
                     let connection =
                       match hm_text headers "connection" with
                       | Some v -> lower v
                       | None -> ""
                     in
                     let keep_alive =
                       if contains_sub connection "close" then false
                       else if version = "HTTP/1.0" then
                         contains_sub connection "keep-alive"
                       else true
                     in
                     Ok
                       { hr_version = version; hr_status = status;
                         hr_reason = String.concat " " reason_parts;
                         hr_headers = headers; hr_body_framing = framing;
                         hr_keep_alive = keep_alive && framing <> `Until_close }))
      | _ -> Error ("invalid status line: " ^ status_line))

(* Chunked body decoding: hex size (extensions ignored),
   trailers collected, final 0-chunk.  Carried decision shape
   from sqrequest dechunking, rewritten to hyper errors. *)
let http_decode_chunked text =
  let n = String.length text in
  let find_crlf from =
    let rec go i =
      if i + 1 >= n then None
      else if text.[i] = '\r' && text.[i + 1] = '\n' then Some i
      else go (i + 1)
    in
    go from
  in
  let buf = Buffer.create 1024 in
  let rec go pos trailers =
    match find_crlf pos with
    | None -> Error "truncated chunked response body"
    | Some eol ->
        let size_line = String.sub text pos (eol - pos) in
        let size_text =
          match String.index_opt size_line ';' with
          | Some i -> trim (String.sub size_line 0 i)
          | None -> trim size_line
        in
        (match int_of_string_opt ("0x" ^ size_text) with
         | None -> Error ("invalid chunk size: " ^ size_line)
         | Some 0 ->
             let rec collect_trailers pos acc =
               match find_crlf pos with
               | None -> Error "truncated chunk trailers"
               | Some eol ->
                   if eol = pos then Ok (Buffer.contents buf, List.rev acc)
                   else
                     let line = String.sub text pos (eol - pos) in
                     collect_trailers (eol + 2) (line :: acc)
             in
             collect_trailers (eol + 2) trailers
         | Some size ->
             let start = eol + 2 in
             if start + size + 2 > n then
               Error "truncated chunked response body"
             else begin
               Buffer.add_string buf (String.sub text start size);
               go (start + size + 2) trailers
             end)
  in
  go 0 []

(* 100-continue / interim responses: 1xx heads are consumed and
   parsing resumes at the next head (101 upgrades stop). *)
let http_is_interim status = status >= 100 && status < 200 && status <> 101

(* ---------- TLS本体: record layer + handshake grammar ---------- *)

(* Record layer (RFC 8446 §5): type(1) version(2) length(2),
   plaintext fragment <= 2^14, ciphertext <= 2^14+256.  Carried
   framing shape from sqrequest/sq_tls.ml record layer. *)
type tls_record = {
  tr_type : int;
  tr_version : int;
  tr_fragment : string;
}

let tls_record_encode record =
  let n = String.length record.tr_fragment in
  let buf = Buffer.create (5 + n) in
  Buffer.add_char buf (Char.chr record.tr_type);
  Buffer.add_char buf (Char.chr ((record.tr_version lsr 8) land 0xff));
  Buffer.add_char buf (Char.chr (record.tr_version land 0xff));
  Buffer.add_char buf (Char.chr ((n lsr 8) land 0xff));
  Buffer.add_char buf (Char.chr (n land 0xff));
  Buffer.add_string buf record.tr_fragment;
  Buffer.contents buf

let tls_record_decode text offset =
  let n = String.length text in
  if offset + 5 > n then Error "truncated TLS record header"
  else
    let typ = Char.code text.[offset] in
    let version =
      (Char.code text.[offset + 1] lsl 8) lor Char.code text.[offset + 2]
    in
    let length =
      (Char.code text.[offset + 3] lsl 8) lor Char.code text.[offset + 4]
    in
    let limit = if typ = 23 then 16640 else 16384 in
    if length > limit then Error "TLS record too large"
    else if offset + 5 + length > n then Error "truncated TLS record"
    else
      Ok
        ( { tr_type = typ; tr_version = version;
            tr_fragment = String.sub text (offset + 5) length },
          offset + 5 + length )

let tls_content_type_name = function
  | 20 -> "change_cipher_spec"
  | 21 -> "alert"
  | 22 -> "handshake"
  | 23 -> "application_data"
  | n -> "unknown(" ^ string_of_int n ^ ")"

let tls_alert_name level description =
  let level_name = if level = 2 then "fatal" else "warning" in
  let description_name =
    match description with
    | 0 -> "close_notify"
    | 10 -> "unexpected_message"
    | 20 -> "bad_record_mac"
    | 40 -> "handshake_failure"
    | 42 -> "bad_certificate"
    | 43 -> "unsupported_certificate"
    | 44 -> "certificate_revoked"
    | 45 -> "certificate_expired"
    | 46 -> "certificate_unknown"
    | 47 -> "illegal_parameter"
    | 48 -> "unknown_ca"
    | 49 -> "access_denied"
    | 50 -> "decode_error"
    | 51 -> "decrypt_error"
    | 70 -> "protocol_version"
    | 71 -> "insufficient_security"
    | 80 -> "internal_error"
    | 86 -> "inappropriate_fallback"
    | 90 -> "user_canceled"
    | 109 -> "missing_extension"
    | 110 -> "unsupported_extension"
    | 111 -> "certificate_unobtainable"
    | 112 -> "unrecognized_name"
    | 113 -> "bad_certificate_status_response"
    | 115 -> "bad_certificate_hash_value"
    | 116 -> "certificate_required"
    | 120 -> "no_application_protocol"
    | n -> "unknown(" ^ string_of_int n ^ ")"
  in
  level_name ^ " " ^ description_name

let u16 n =
  String.make 1 (Char.chr ((n lsr 8) land 0xff))
  ^ String.make 1 (Char.chr (n land 0xff))

let u24 n =
  String.make 1 (Char.chr ((n lsr 16) land 0xff)) ^ u16 n

let vec8 s = String.make 1 (Char.chr (String.length s)) ^ s
let vec16 s = u16 (String.length s) ^ s
let tls_ext typ data = u16 typ ^ vec16 data
let list16 items = vec16 (String.concat "" (List.map u16 items))

(* ClientHello builder (rustls shape): legacy version 0x0303,
   SNI omitted for IP literals (sqrequest carry), ALPN from the
   client config, supported_versions 1.3+1.2, key_share from
   injected shares, pre_shared_key LAST with binder truncation
   point returned for binder computation. *)
type client_hello_config = {
  ch_host : string;
  ch_alpn : string list;
  ch_ciphers : int list;
  ch_groups : int list;
  ch_sigalgs : int list;
  ch_shares : (int * string) list;
  ch_session_id : string;
  ch_random : string;
  ch_cookie : string option;
  ch_psk : (string * int * string) option; (* identity, obfuscated age, binder *)
  ch_ocsp : bool;
}

let tls_is_ip_literal host =
  String.length host > 0
  && (let ok = ref true in
      String.iter
        (fun c ->
          if not ((c >= '0' && c <= '9') || c = '.' || c = ':') then
            ok := false)
        host;
      !ok)

let build_client_hello config =
  let sni =
    if tls_is_ip_literal config.ch_host then ""
    else
      tls_ext 0 (vec16 (String.make 1 '\x00' ^ vec16 config.ch_host))
  in
  let alpn =
    if config.ch_alpn = [] then ""
    else
      tls_ext 16
        (vec16 (String.concat "" (List.map vec8 config.ch_alpn)))
  in
  let extensions =
    String.concat ""
      [ sni;
        tls_ext 23 "";
        tls_ext 65281 "\x00";
        tls_ext 10 (list16 config.ch_groups);
        tls_ext 11 (vec8 "\x00");
        tls_ext 35 "";
        alpn;
        (if config.ch_ocsp then tls_ext 5 "\x01\x00\x00\x00\x00" else "");
        tls_ext 13 (list16 config.ch_sigalgs);
        tls_ext 18 "";
        tls_ext 51
          (vec16
             (String.concat ""
                (List.map
                   (fun (group, public) -> u16 group ^ vec16 public)
                   config.ch_shares)));
        tls_ext 45 (vec8 "\x01");
        tls_ext 43 (vec8 (u16 772 ^ u16 771));
        (match config.ch_cookie with
         | None -> ""
         | Some data -> tls_ext 44 data) ]
  in
  let extensions, binders_len =
    match config.ch_psk with
    | None -> (extensions, 0)
    | Some (identity, age, binder) ->
        let identities =
          vec16
            (vec16 identity
             ^ String.make 1 (Char.chr ((age lsr 24) land 0xff))
             ^ String.make 1 (Char.chr ((age lsr 16) land 0xff))
             ^ u16 age)
        in
        let binders = vec16 (vec8 binder) in
        (extensions ^ tls_ext 41 (identities ^ binders), String.length binders)
  in
  let body =
    u16 771 ^ config.ch_random ^ vec8 config.ch_session_id
    ^ list16 config.ch_ciphers ^ vec8 "\x00" ^ vec16 extensions
  in
  let message = "\x01" ^ u24 (String.length body) ^ body in
  let truncated =
    String.sub message 0 (String.length message - binders_len)
  in
  (message, truncated)

(* ServerHello / HelloRetryRequest parse: random == HRR magic
   distinguishes retry; selected version/ALPN/key_share/group
   extracted from extensions. *)
let hrr_random_magic =
  "\xcf\x21\xad\x74\xe5\x9a\x61\x11\xbe\x1d\x8c\x02\x1e\x65\xb8\x91\
   \xc2\xa2\x11\x16\x7a\xbb\x8c\x5e\x07\x9e\x09\xe2\xc8\xa8\x33\x9c"

type server_hello = {
  sh_is_retry : bool;
  sh_cipher : int;
  sh_version : int option;
  sh_alpn : string option;
  sh_key_share_group : int option;
  sh_cookie : string option;
  sh_psk_selected : int option;
}

let parse_server_hello message =
  let n = String.length message in
  if n < 4 || message.[0] <> '\x02' then Error "not a ServerHello"
  else
    let body_len =
      (Char.code message.[1] lsl 16)
      lor (Char.code message.[2] lsl 8)
      lor Char.code message.[3]
    in
    if 4 + body_len > n then Error "truncated ServerHello"
    else
      let body = String.sub message 4 body_len in
      let bn = String.length body in
      if bn < 2 + 32 + 1 then Error "truncated ServerHello body"
      else
        let random = String.sub body 2 32 in
        let session_len = Char.code body.[34] in
        let pos = 35 + session_len in
        if pos + 3 > bn then Error "truncated ServerHello cipher"
        else
          let cipher =
            (Char.code body.[pos] lsl 8) lor Char.code body.[pos + 1]
          in
          let pos = pos + 3 in
          (* compression method byte skipped *)
          if pos + 2 > bn then
            Ok
              { sh_is_retry = random = hrr_random_magic; sh_cipher = cipher;
                sh_version = None; sh_alpn = None; sh_key_share_group = None;
                sh_cookie = None; sh_psk_selected = None }
          else
            let ext_len =
              (Char.code body.[pos] lsl 8) lor Char.code body.[pos + 1]
            in
            let rec parse_exts pos stop acc =
              if pos + 4 > stop then acc
              else
                let typ =
                  (Char.code body.[pos] lsl 8) lor Char.code body.[pos + 1]
                in
                let len =
                  (Char.code body.[pos + 2] lsl 8)
                  lor Char.code body.[pos + 3]
                in
                let data =
                  if pos + 4 + len <= bn then
                    String.sub body (pos + 4) len
                  else ""
                in
                parse_exts (pos + 4 + len) stop ((typ, data) :: acc)
            in
            let exts = parse_exts (pos + 2) (min bn (pos + 2 + ext_len)) [] in
            let find typ = List.assoc_opt typ exts in
            let version =
              match find 43 with
              | Some data when String.length data >= 2 ->
                  Some ((Char.code data.[0] lsl 8) lor Char.code data.[1])
              | _ -> None
            in
            let alpn =
              match find 16 with
              | Some data when String.length data >= 3 ->
                  let len = Char.code data.[2] in
                  if 3 + len <= String.length data then
                    Some (String.sub data 3 len)
                  else None
              | _ -> None
            in
            let key_share_group =
              match find 51 with
              | Some data when String.length data >= 2 ->
                  Some ((Char.code data.[0] lsl 8) lor Char.code data.[1])
              | _ -> None
            in
            let psk_selected =
              match find 41 with
              | Some data when String.length data >= 2 ->
                  Some ((Char.code data.[0] lsl 8) lor Char.code data.[1])
              | _ -> None
            in
            Ok
              { sh_is_retry = random = hrr_random_magic; sh_cipher = cipher;
                sh_version = version; sh_alpn = alpn;
                sh_key_share_group = key_share_group;
                sh_cookie = find 44; sh_psk_selected = psk_selected }

(* ALPN selection (server picks first of ITS list the client
   offered; rustls client validates the pick was offered). *)
let alpn_select ~server_preference ~client_offered =
  List.find_opt (fun proto -> List.mem proto client_offered) server_preference

let alpn_validate ~client_offered selected =
  match selected with
  | None -> Ok ()
  | Some proto ->
      if List.mem proto client_offered then Ok ()
      else Error "no_application_protocol"

(* Certificate decision chain over injected cert facts
   (webpki/rustls-webpki order): validity window, SAN match
   (wildcard one label, IP exact), EKU serverAuth, basic
   constraints + path length for issuers, unknown issuer.
   Signature verification itself is the crypto track's fact. *)
type cert_facts = {
  cf_subject : string;
  cf_issuer : string;
  cf_sans : string list;
  cf_not_before : int64;
  cf_not_after : int64;
  cf_is_ca : bool;
  cf_path_len : int option;
  cf_eku_server_auth : bool;
  cf_signature_valid : bool;
}

type cert_verdict =
  | Cert_ok
  | Cert_expired
  | Cert_not_yet_valid
  | Cert_name_mismatch
  | Cert_unknown_issuer
  | Cert_bad_signature
  | Cert_not_ca
  | Cert_path_len_exceeded
  | Cert_wrong_eku

let cert_verdict_alert = function
  | Cert_ok -> None
  | Cert_expired | Cert_not_yet_valid -> Some "certificate_expired"
  | Cert_name_mismatch -> Some "bad_certificate"
  | Cert_unknown_issuer -> Some "unknown_ca"
  | Cert_bad_signature -> Some "bad_certificate"
  | Cert_not_ca | Cert_path_len_exceeded -> Some "bad_certificate"
  | Cert_wrong_eku -> Some "unsupported_certificate"

let san_matches ~host san =
  let host = lower host and san = lower san in
  if starts_with san "*." then
    let suffix = String.sub san 1 (String.length san - 1) in
    ends_with host suffix
    && (let label =
          String.sub host 0 (String.length host - String.length suffix)
        in
        label <> "" && not (contains_sub label "."))
  else host = san

let verify_certificate_chain ~now ~host ~roots chain =
  match chain with
  | [] -> Cert_unknown_issuer
  | leaf :: issuers ->
      if now < leaf.cf_not_before then Cert_not_yet_valid
      else if now > leaf.cf_not_after then Cert_expired
      else if not leaf.cf_signature_valid then Cert_bad_signature
      else if not (List.exists (san_matches ~host) leaf.cf_sans) then
        Cert_name_mismatch
      else if not leaf.cf_eku_server_auth then Cert_wrong_eku
      else
        let rec walk depth = function
          | [] ->
              (* chain must terminate at a trusted root *)
              let top = List.nth chain (List.length chain - 1) in
              if List.mem top.cf_subject roots then Cert_ok
              else Cert_unknown_issuer
          | issuer :: rest ->
              if now < issuer.cf_not_before then Cert_not_yet_valid
              else if now > issuer.cf_not_after then Cert_expired
              else if not issuer.cf_signature_valid then Cert_bad_signature
              else if not issuer.cf_is_ca then Cert_not_ca
              else if
                (match issuer.cf_path_len with
                 | Some limit -> depth > limit
                 | None -> false)
              then Cert_path_len_exceeded
              else walk (depth + 1) rest
        in
        walk 0 issuers

(* Session resumption decision: ticket age within lifetime and
   clock skew tolerance, same SNI/ALPN binding, PSK offered
   only for TLS 1.3-capable configs. *)
let psk_resumption_decision ~ticket_age_ms ~lifetime_ms ~skew_ms
    ~same_host ~same_alpn =
  if not same_host then `Full_handshake "different host"
  else if not same_alpn then `Full_handshake "different ALPN"
  else if ticket_age_ms > lifetime_ms then `Full_handshake "ticket expired"
  else if ticket_age_ms < -skew_ms then `Full_handshake "ticket from future"
  else `Offer_psk

(* ---------- zstd本体 (RFC 8878, zstd crate encode_all/decode_all) ---------- *)

(* Frame codec: encode emits spec-valid frames (raw/RLE blocks,
   single-segment, optional xxHash64 content checksum) -- the
   level-3 encoder choices libzstd makes are a pending golden,
   not claimed byte-identical.  Decode is the full format:
   skippable frames, window descriptor, dictionary-ID check,
   raw/RLE/compressed blocks, literals (raw/RLE/Huffman
   compressed/treeless, 1X1/4X1, direct + FSE weight headers),
   sequences (predefined/RLE/FSE/repeat tables, repeat offsets,
   window history across blocks).  Entropy-layer semantics
   copy-style carried from the protocol track's
   codex_zstd_entropy.ml and provider track's codex_compress.ml
   ML table (read, not linked; config links only unix/str). *)

let zstd_err_corruption = "Data corruption detected"
let zstd_err_src_size = "Src size is incorrect"
let zstd_err_checksum = "Restored data doesn't match checksum"
let zstd_err_dict_mismatch = "Dictionary mismatch"

let highbit n =
  let rec go acc v = if v <= 1 then acc else go (acc + 1) (v lsr 1) in
  if n <= 0 then -1 else go 0 n

let le_int data offset len =
  let acc = ref 0L in
  for i = len - 1 downto 0 do
    acc :=
      Int64.logor (Int64.shift_left !acc 8)
        (Int64.of_int (Char.code data.[offset + i]))
  done;
  !acc

let le_bytes value len =
  String.init len (fun i ->
      Char.chr
        (Int64.to_int
           (Int64.logand (Int64.shift_right_logical value (8 * i)) 0xffL)))

(* xxHash64 (seed 0), the frame content checksum hash. *)
let xxh64 ?(seed = 0L) data =
  let open Int64 in
  let p1 = 0x9E3779B185EBCA87L and p2 = 0xC2B2AE3D27D4EB4FL in
  let p3 = 0x165667B19E3779F9L and p4 = 0x85EBCA77C2B2AE63L in
  let p5 = 0x27D4EB2F165667C5L in
  let rotl x r = logor (shift_left x r) (shift_right_logical x (64 - r)) in
  let round acc input = mul (rotl (add acc (mul input p2)) 31) p1 in
  let merge acc value =
    let acc = logxor acc (round 0L value) in
    add (mul acc p1) p4
  in
  let len = String.length data in
  let read64 offset = le_int data offset 8 in
  let read32 offset = le_int data offset 4 in
  let pos = ref 0 in
  let h =
    if len >= 32 then begin
      let v1 = ref (add seed p1 |> fun x -> add x p2) in
      let v2 = ref (add seed p2) in
      let v3 = ref seed in
      let v4 = ref (sub seed p1) in
      while !pos + 32 <= len do
        v1 := round !v1 (read64 !pos);
        v2 := round !v2 (read64 (!pos + 8));
        v3 := round !v3 (read64 (!pos + 16));
        v4 := round !v4 (read64 (!pos + 24));
        pos := !pos + 32
      done;
      let h =
        add (add (rotl !v1 1) (rotl !v2 7))
          (add (rotl !v3 12) (rotl !v4 18))
      in
      merge (merge (merge (merge h !v1) !v2) !v3) !v4
    end
    else add seed p5
  in
  let h = ref (add h (of_int len)) in
  while !pos + 8 <= len do
    let k = round 0L (read64 !pos) in
    h := add (mul (rotl (logxor !h k) 27) p1) p4;
    pos := !pos + 8
  done;
  if !pos + 4 <= len then begin
    h := add (mul (rotl (logxor !h (mul (read32 !pos) p1)) 23) p2) p3;
    pos := !pos + 4
  end;
  while !pos < len do
    h :=
      mul (rotl (logxor !h (mul (of_int (Char.code data.[!pos])) p5)) 11) p1;
    incr pos
  done;
  let h = logxor !h (shift_right_logical !h 33) in
  let h = mul h p2 in
  let h = logxor h (shift_right_logical h 29) in
  let h = mul h p3 in
  logxor h (shift_right_logical h 32)

let zstd_frame_checksum content =
  Int64.logand (Int64.shift_right_logical (xxh64 content) 11) 0xffffffffL

(* Encoder: single-segment frame, FCS in 4 bytes (flag 2) or
   1 byte for tiny inputs, blocks of at most 128 KiB, RLE block
   when a block is one repeated byte. *)
let zstd_encode ?(checksum = true) content =
  let n = String.length content in
  let buf = Buffer.create (n + 32) in
  Buffer.add_string buf "\x28\xb5\x2f\xfd";
  let fcs_flag, fcs_bytes =
    if n < 256 then (0, le_bytes (Int64.of_int n) 1)
    else (2, le_bytes (Int64.of_int n) 4)
  in
  let descriptor =
    (fcs_flag lsl 6) lor (1 lsl 5) lor (if checksum then 1 lsl 2 else 0)
  in
  Buffer.add_char buf (Char.chr descriptor);
  Buffer.add_string buf fcs_bytes;
  let rec blocks pos =
    let remaining = n - pos in
    let size = min remaining (128 * 1024) in
    let last = pos + size >= n in
    let all_same =
      size > 1
      && (let c = content.[pos] in
          let rec go i = i >= pos + size || (content.[i] = c && go (i + 1)) in
          go (pos + 1))
    in
    if all_same then begin
      let header =
        (if last then 1 else 0) lor (1 lsl 1) lor (size lsl 3)
      in
      Buffer.add_string buf (le_bytes (Int64.of_int header) 3);
      Buffer.add_char buf content.[pos]
    end
    else begin
      let header = (if last then 1 else 0) lor (size lsl 3) in
      Buffer.add_string buf (le_bytes (Int64.of_int header) 3);
      Buffer.add_substring buf content pos size
    end;
    if not last then blocks (pos + size)
  in
  blocks 0;
  if checksum then
    Buffer.add_string buf (le_bytes (zstd_frame_checksum content) 4);
  Buffer.contents buf

(* --- bit readers --- *)

type fwd_reader = { fr_data : string; mutable fr_pos : int }

let fwd_read br nbits =
  if br.fr_pos + nbits > String.length br.fr_data * 8 then
    Error zstd_err_src_size
  else begin
    let value = ref 0 in
    for i = 0 to nbits - 1 do
      let index = br.fr_pos + i in
      let bit = (Char.code br.fr_data.[index / 8] lsr (index mod 8)) land 1 in
      value := !value lor (bit lsl i)
    done;
    br.fr_pos <- br.fr_pos + nbits;
    Ok !value
  end

let fwd_peek br nbits =
  let value = ref 0 in
  for i = 0 to nbits - 1 do
    let index = br.fr_pos + i in
    if index < String.length br.fr_data * 8 then begin
      let bit = (Char.code br.fr_data.[index / 8] lsr (index mod 8)) land 1 in
      value := !value lor (bit lsl i)
    end
  done;
  if br.fr_pos + nbits > String.length br.fr_data * 8 then
    Error zstd_err_src_size
  else Ok !value

type rev_reader = { rr_data : string; mutable rr_remaining : int }

let rev_reader data =
  let len = String.length data in
  if len = 0 then Error zstd_err_src_size
  else
    let last = Char.code data.[len - 1] in
    if last = 0 then Error zstd_err_corruption
    else
      Ok { rr_data = data; rr_remaining = ((len - 1) * 8) + highbit last }

let rev_bit_at rr index =
  (Char.code rr.rr_data.[index / 8] lsr (index mod 8)) land 1

let rev_read rr nbits =
  if nbits = 0 then Ok 0
  else if rr.rr_remaining < nbits then Error zstd_err_src_size
  else begin
    let base = rr.rr_remaining - nbits in
    let value = ref 0 in
    for i = 0 to nbits - 1 do
      value := !value lor (rev_bit_at rr (base + i) lsl i)
    done;
    rr.rr_remaining <- base;
    Ok !value
  end

let rev_peek rr nbits =
  let value = ref 0 in
  for i = 0 to nbits - 1 do
    let index = rr.rr_remaining - nbits + i in
    if index >= 0 then value := !value lor (rev_bit_at rr index lsl i)
  done;
  !value

(* --- FSE --- *)

type fse_table = {
  ft_accuracy_log : int;
  ft_symbols : int array;
  ft_nb_bits : int array;
  ft_base : int array;
  ft_counts : int array;
}

let fse_parse_counts ~max_accuracy_log ~max_symbol data offset =
  let available = String.length data - offset in
  if available < 1 then Error zstd_err_src_size
  else
    let br =
      { fr_data = String.sub data offset available; fr_pos = 0 }
    in
    match fwd_read br 4 with
    | Error e -> Error e
    | Ok stored ->
        let accuracy_log = stored + 5 in
        if accuracy_log > max_accuracy_log then
          Error "Table log is too large"
        else begin
          let table_size = 1 lsl accuracy_log in
          let counts = Array.make (max_symbol + 1) 0 in
          let remaining = ref (table_size + 1) in
          let threshold = ref table_size in
          let nb_bits = ref (accuracy_log + 1) in
          let charnum = ref 0 in
          let previous_zero = ref false in
          let error = ref None in
          while
            !error = None && !remaining > 1 && !charnum <= max_symbol
          do
            if !previous_zero then begin
              let rec flags () =
                match fwd_read br 2 with
                | Error e -> error := Some e
                | Ok flag ->
                    charnum := !charnum + flag;
                    if flag = 3 then flags ()
              in
              flags ();
              previous_zero := false
            end;
            if !error = None then begin
              if !charnum > max_symbol then
                error := Some "Max Symbol Value is too large"
              else begin
                let max_value = (2 * !threshold - 1) - !remaining in
                let read_value () =
                  match fwd_peek br (!nb_bits - 1) with
                  | Error e -> Error e
                  | Ok low ->
                      if low < max_value then fwd_read br (!nb_bits - 1)
                      else
                        match fwd_read br !nb_bits with
                        | Error e -> Error e
                        | Ok v ->
                            Ok (if v >= !threshold then v - max_value else v)
                in
                match read_value () with
                | Error e -> error := Some e
                | Ok stored_value ->
                    let count = stored_value - 1 in
                    remaining := !remaining - abs count;
                    counts.(!charnum) <- count;
                    charnum := !charnum + 1;
                    previous_zero := count = 0;
                    while !remaining < !threshold && !threshold > 1 do
                      threshold := !threshold lsr 1;
                      nb_bits := !nb_bits - 1
                    done
              end
            end
          done;
          match !error with
          | Some e -> Error e
          | None ->
              if !remaining <> 1 then Error zstd_err_corruption
              else
                let max_present = ref 0 in
                Array.iteri
                  (fun s c -> if c <> 0 then max_present := s)
                  counts;
                Ok
                  ( accuracy_log,
                    Array.sub counts 0 (!max_present + 1),
                    (br.fr_pos + 7) / 8 )
        end

let fse_build_table accuracy_log counts =
  let total =
    Array.fold_left (fun acc c -> acc + if c = -1 then 1 else c) 0 counts
  in
  if total <> 1 lsl accuracy_log then Error zstd_err_corruption
  else begin
    let size = 1 lsl accuracy_log in
    let spread = Array.make size (-1) in
    let high_threshold = ref (size - 1) in
    Array.iteri
      (fun s c ->
        if c = -1 then begin
          spread.(!high_threshold) <- s;
          decr high_threshold
        end)
      counts;
    let step = (size lsr 1) + (size lsr 3) + 3 in
    let mask = size - 1 in
    let pos = ref 0 in
    Array.iteri
      (fun s c ->
        for _ = 1 to c do
          spread.(!pos) <- s;
          pos := (!pos + step) land mask;
          while !pos > !high_threshold do
            pos := (!pos + step) land mask
          done
        done)
      counts;
    if Array.exists (fun s -> s < 0) spread then Error zstd_err_corruption
    else begin
      let symbol_next =
        Array.map (fun c -> if c = -1 then 1 else c) counts
      in
      let nb_bits_arr = Array.make size 0 in
      let base_arr = Array.make size 0 in
      Array.iteri
        (fun index s ->
          let rank = symbol_next.(s) in
          symbol_next.(s) <- rank + 1;
          let nb = accuracy_log - highbit rank in
          nb_bits_arr.(index) <- nb;
          base_arr.(index) <- (rank lsl nb) - size)
        spread;
      Ok
        { ft_accuracy_log = accuracy_log; ft_symbols = spread;
          ft_nb_bits = nb_bits_arr; ft_base = base_arr; ft_counts = counts }
    end
  end

type fse_state = { mutable fs_index : int }

let fse_init table rr =
  match rev_read rr table.ft_accuracy_log with
  | Ok index -> Ok { fs_index = index }
  | Error e -> Error e

let fse_peek table state = table.ft_symbols.(state.fs_index)

let fse_update table state rr =
  match rev_read rr table.ft_nb_bits.(state.fs_index) with
  | Ok bits ->
      state.fs_index <- table.ft_base.(state.fs_index) + bits;
      Ok ()
  | Error e -> Error e

let fse_decode_symbol table state rr =
  let symbol = fse_peek table state in
  match fse_update table state rr with
  | Ok () -> Ok symbol
  | Error e -> Error e

(* --- Huffman --- *)

type huff_table = {
  ht_table_log : int;
  ht_decode : (int * int) array; (* slot -> symbol, nb_bits *)
}

let huff_build weights table_log =
  let size = 1 lsl table_log in
  let decode = Array.make size (-1, 0) in
  let slot = ref 0 in
  let error = ref None in
  for w = 1 to table_log do
    Array.iteri
      (fun symbol weight ->
        if weight = w && !error = None then begin
          let nb_bits = table_log + 1 - w in
          let span = 1 lsl (w - 1) in
          if !slot + span > size then error := Some zstd_err_corruption
          else begin
            for i = 0 to span - 1 do
              decode.(!slot + i) <- (symbol, nb_bits)
            done;
            slot := !slot + span
          end
        end)
      weights
  done;
  match !error with
  | Some e -> Error e
  | None ->
      if !slot <> size then Error zstd_err_corruption
      else Ok { ht_table_log = table_log; ht_decode = decode }

let huff_weights_of_encoded encoded =
  let total =
    Array.fold_left
      (fun acc w -> if w > 0 then acc + (1 lsl (w - 1)) else acc)
      0 encoded
  in
  if total = 0 then Error zstd_err_corruption
  else
    let table_log = highbit total + 1 in
    let rest = (1 lsl table_log) - total in
    if rest <= 0 || rest land (rest - 1) <> 0 then
      Error zstd_err_corruption
    else if table_log > 11 then Error "Table log is too large"
    else
      let last_weight = highbit rest + 1 in
      if Array.exists (fun w -> w > table_log) encoded then
        Error zstd_err_corruption
      else Ok (Array.append encoded [| last_weight |], table_log)

let huff_parse_weights data offset =
  if offset >= String.length data then Error zstd_err_src_size
  else
    let header = Char.code data.[offset] in
    if header >= 128 then begin
      let num_weights = header - 127 in
      let bytes_needed = 1 + ((num_weights + 1) / 2) in
      if offset + bytes_needed > String.length data then
        Error zstd_err_src_size
      else
        let encoded =
          Array.init num_weights (fun i ->
              let byte = Char.code data.[offset + 1 + (i / 2)] in
              if i mod 2 = 0 then byte lsr 4 else byte land 0x0f)
        in
        match huff_weights_of_encoded encoded with
        | Ok (weights, table_log) -> Ok (weights, table_log, bytes_needed)
        | Error e -> Error e
    end
    else if header = 0 || offset + 1 + header > String.length data then
      Error zstd_err_src_size
    else
      match
        fse_parse_counts ~max_accuracy_log:6 ~max_symbol:12 data (offset + 1)
      with
      | Error e -> Error e
      | Ok (accuracy_log, counts, header_bytes) -> (
          match fse_build_table accuracy_log counts with
          | Error e -> Error e
          | Ok table -> (
              let bitstream_start = offset + 1 + header_bytes in
              let bitstream_len = header - header_bytes in
              if bitstream_len < 1 then Error zstd_err_src_size
              else
                match
                  rev_reader (String.sub data bitstream_start bitstream_len)
                with
                | Error e -> Error e
                | Ok rr -> (
                    match fse_init table rr with
                    | Error e -> Error e
                    | Ok state1 -> (
                        match fse_init table rr with
                        | Error e -> Error e
                        | Ok state2 ->
                            let weights = ref [] in
                            let error = ref None in
                            while
                              !error = None && rr.rr_remaining > 0
                              && List.length !weights < 254
                            do
                              (match fse_decode_symbol table state1 rr with
                               | Ok w -> weights := w :: !weights
                               | Error e -> error := Some e);
                              if !error = None && rr.rr_remaining > 0 then
                                match fse_decode_symbol table state2 rr with
                                | Ok w -> weights := w :: !weights
                                | Error e -> error := Some e
                            done;
                            match !error with
                            | Some e -> Error e
                            | None ->
                                weights :=
                                  fse_peek table state1 :: !weights;
                                weights :=
                                  fse_peek table state2 :: !weights;
                                let encoded =
                                  Array.of_list (List.rev !weights)
                                in
                                (match huff_weights_of_encoded encoded with
                                 | Ok (weights, table_log) ->
                                     Ok (weights, table_log, 1 + header)
                                 | Error e -> Error e)))))

let huff_decode_1x1 table data count =
  match rev_reader data with
  | Error e -> Error e
  | Ok rr ->
      let out = Bytes.make count '\x00' in
      let error = ref None in
      let i = ref 0 in
      while !error = None && !i < count do
        if rr.rr_remaining = 0 then error := Some zstd_err_src_size
        else begin
          let peek = rev_peek rr table.ht_table_log in
          let symbol, nb_bits = table.ht_decode.(peek) in
          if symbol < 0 then error := Some zstd_err_corruption
          else
            match rev_read rr nb_bits with
            | Ok _ ->
                Bytes.set out !i (Char.chr symbol);
                incr i
            | Error e -> error := Some e
        end
      done;
      (match !error with
       | Some e -> Error e
       | None ->
           if rr.rr_remaining <> 0 then Error zstd_err_corruption
           else Ok (Bytes.to_string out))

let huff_decode_4x1 table data count =
  if String.length data < 6 then Error zstd_err_src_size
  else
    let sizes =
      [ Int64.to_int (le_int data 0 2); Int64.to_int (le_int data 2 2);
        Int64.to_int (le_int data 4 2) ]
    in
    let fourth = String.length data - 6 - List.fold_left ( + ) 0 sizes in
    if fourth < 0 then Error zstd_err_src_size
    else
      let sizes = sizes @ [ fourth ] in
      let segment = (count + 3) / 4 in
      let counts = [ segment; segment; segment; count - (3 * segment) ] in
      if List.exists (fun c -> c < 0) counts then Error zstd_err_corruption
      else
        let rec go offset sizes counts acc =
          match (sizes, counts) with
          | [], [] -> Ok (String.concat "" (List.rev acc))
          | size :: sizes', cnt :: counts' -> (
              match
                huff_decode_1x1 table (String.sub data offset size) cnt
              with
              | Ok part -> go (offset + size) sizes' counts' (part :: acc)
              | Error e -> Error e)
          | _ -> Error zstd_err_corruption
        in
        go 6 sizes counts []

(* --- literals section --- *)

type literals_result = {
  lr_literals : string;
  lr_table : huff_table option;
  lr_consumed : int;
}

let literals_decode previous_table data offset =
  if offset >= String.length data then Error zstd_err_src_size
  else
    let byte0 = Char.code data.[offset] in
    let block_type = byte0 land 3 in
    let size_format = (byte0 lsr 2) land 3 in
    let byte_at i =
      if offset + i < String.length data then Char.code data.[offset + i]
      else 0
    in
    let header =
      match (block_type, size_format) with
      | (0 | 1), (0 | 2) ->
          let regen = byte0 lsr 3 in
          Ok (regen, (if block_type = 1 then 1 else regen), 1, 1)
      | (0 | 1), 1 ->
          let regen = (byte0 lsr 4) lor (byte_at 1 lsl 4) in
          Ok (regen, (if block_type = 1 then 1 else regen), 2, 1)
      | (0 | 1), _ ->
          let regen =
            (byte0 lsr 4) lor (byte_at 1 lsl 4) lor (byte_at 2 lsl 12)
          in
          Ok (regen, (if block_type = 1 then 1 else regen), 3, 1)
      | _, (0 | 2) ->
          let regen = (byte0 lsr 4) lor ((byte_at 1 land 0x3f) lsl 4) in
          let comp = (byte_at 1 lsr 6) lor (byte_at 2 lsl 2) in
          Ok (regen, comp, 3, 1)
      | _, 1 ->
          let regen =
            (byte0 lsr 4) lor (byte_at 1 lsl 4)
            lor ((byte_at 2 land 0x03) lsl 12)
          in
          let comp = (byte_at 2 lsr 2) lor (byte_at 3 lsl 6) in
          Ok (regen, comp, 4, 4)
      | _, _ ->
          let regen =
            (byte0 lsr 4) lor (byte_at 1 lsl 4)
            lor ((byte_at 2 land 0x3f) lsl 12)
          in
          let comp =
            (byte_at 2 lsr 6) lor (byte_at 3 lsl 2) lor (byte_at 4 lsl 10)
          in
          Ok (regen, comp, 5, 4)
    in
    match header with
    | Error e -> Error e
    | Ok (regen, comp, header_bytes, streams) ->
        let payload_start = offset + header_bytes in
        if payload_start + comp > String.length data then
          Error zstd_err_src_size
        else
          let payload = String.sub data payload_start comp in
          let consumed = header_bytes + comp in
          (match block_type with
           | 0 -> Ok { lr_literals = payload; lr_table = previous_table;
                       lr_consumed = consumed }
           | 1 ->
               if comp <> 1 then Error zstd_err_corruption
               else
                 Ok
                   { lr_literals = String.make regen payload.[0];
                     lr_table = previous_table; lr_consumed = consumed }
           | 2 -> (
               match huff_parse_weights payload 0 with
               | Error e -> Error e
               | Ok (weights, table_log, weights_bytes) -> (
                   match huff_build weights table_log with
                   | Error e -> Error e
                   | Ok table ->
                       let stream =
                         String.sub payload weights_bytes
                           (String.length payload - weights_bytes)
                       in
                       let decoded =
                         if streams = 4 then
                           huff_decode_4x1 table stream regen
                         else huff_decode_1x1 table stream regen
                       in
                       (match decoded with
                        | Ok literals ->
                            Ok
                              { lr_literals = literals;
                                lr_table = Some table;
                                lr_consumed = consumed }
                        | Error e -> Error e)))
           | _ -> (
               match previous_table with
               | None -> Error zstd_err_corruption
               | Some table ->
                   let decoded =
                     if streams = 4 then huff_decode_4x1 table payload regen
                     else huff_decode_1x1 table payload regen
                   in
                   (match decoded with
                    | Ok literals ->
                        Ok
                          { lr_literals = literals;
                            lr_table = previous_table;
                            lr_consumed = consumed }
                    | Error e -> Error e)))

(* --- sequences section --- *)

let ll_bases =
  [| 0; 1; 2; 3; 4; 5; 6; 7; 8; 9; 10; 11; 12; 13; 14; 15; 16; 18; 20; 22;
     24; 28; 32; 40; 48; 64; 128; 256; 512; 1024; 2048; 4096; 8192; 16384;
     32768; 65536 |]

let ll_extra =
  [| 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 1; 1; 1; 2; 2; 3;
     3; 4; 6; 7; 8; 9; 10; 11; 12; 13; 14; 15; 16 |]

let ml_bases =
  [| 3; 4; 5; 6; 7; 8; 9; 10; 11; 12; 13; 14; 15; 16; 17; 18; 19; 20; 21;
     22; 23; 24; 25; 26; 27; 28; 29; 30; 31; 32; 33; 34; 35; 37; 39; 41;
     43; 47; 51; 59; 67; 83; 99; 131; 259; 515; 1027; 2051; 4099; 8195;
     16387; 32771; 65539; 131075; 262147; 524291 |]

let ml_extra =
  [| 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0;
     0; 0; 0; 0; 0; 0; 0; 0; 0; 1; 1; 1; 1; 2; 2; 3; 3; 4; 4; 5; 7; 8; 9;
     10; 11; 12; 13; 14; 15; 16; 17; 18 |]

let ll_predefined_counts =
  [| 4; 3; 2; 2; 2; 2; 2; 2; 2; 2; 2; 2; 2; 1; 1; 1; 2; 2; 2; 2; 2; 2; 2;
     2; 2; 3; 2; 1; 1; 1; 1; 1; -1; -1; -1; -1 |]

let ml_predefined_counts =
  [| 1; 4; 3; 2; 2; 2; 2; 2; 2; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1;
     1; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1; 1;
     -1; -1; -1; -1; -1; -1; -1 |]

let of_predefined_counts = [| 1; 1; 1; 1; 1; 1; 6; 4; 4; 4; 4; 4 |]

type seq_table = Seq_fse of fse_table | Seq_rle of int

type seq_tables = {
  st_ll : seq_table;
  st_of : seq_table;
  st_ml : seq_table;
}

type repeat_offsets = {
  mutable rep1 : int;
  mutable rep2 : int;
  mutable rep3 : int;
}

let resolve_offset reps ~literal_length value =
  if value < 1 then Error zstd_err_corruption
  else if value > 3 then begin
    let offset = value - 3 in
    reps.rep3 <- reps.rep2;
    reps.rep2 <- reps.rep1;
    reps.rep1 <- offset;
    Ok offset
  end
  else if literal_length = 0 then
    let offset =
      match value with 1 -> reps.rep2 | 2 -> reps.rep3 | _ -> reps.rep1 - 1
    in
    if offset < 1 then Error zstd_err_corruption
    else begin
      reps.rep3 <- reps.rep2;
      reps.rep2 <- reps.rep1;
      reps.rep1 <- offset;
      Ok offset
    end
  else
    let offset =
      match value with 1 -> reps.rep1 | 2 -> reps.rep2 | _ -> reps.rep3
    in
    if value > 1 then begin
      if value = 3 then reps.rep3 <- reps.rep2;
      reps.rep2 <- reps.rep1;
      reps.rep1 <- offset
    end;
    Ok offset

(* Decode one compressed block's sequences against [history]
   (window bytes before this block) and [literals]; returns the
   block output and the tables to carry forward. *)
let sequences_decode previous data offset block_end literals history reps =
  if offset >= block_end then Error zstd_err_src_size
  else
    let byte0 = Char.code data.[offset] in
    let count, count_bytes =
      if byte0 = 0 then (0, 1)
      else if byte0 < 128 then (byte0, 1)
      else if byte0 < 255 then
        if offset + 2 > block_end then (-1, 2)
        else (((byte0 - 0x80) lsl 8) + Char.code data.[offset + 1], 2)
      else if offset + 3 > block_end then (-1, 3)
      else
        ( Char.code data.[offset + 1]
          + (Char.code data.[offset + 2] lsl 8) + 0x7f00,
          3 )
    in
    if count < 0 then Error zstd_err_src_size
    else if count = 0 then Ok (literals, previous)
    else if offset + count_bytes >= block_end then Error zstd_err_src_size
    else
      let modes = Char.code data.[offset + count_bytes] in
      if modes land 3 <> 0 then Error zstd_err_corruption
      else
        let ll_mode = modes lsr 6 in
        let of_mode = (modes lsr 4) land 3 in
        let ml_mode = (modes lsr 2) land 3 in
        let pos = ref (offset + count_bytes + 1) in
        let resolve mode previous_table predefined max_log max_symbol =
          match mode with
          | 1 ->
              if !pos >= block_end then Error zstd_err_src_size
              else begin
                let code = Char.code data.[!pos] in
                incr pos;
                if code > max_symbol then Error zstd_err_corruption
                else Ok (Seq_rle code)
              end
          | 2 -> (
              match
                fse_parse_counts ~max_accuracy_log:max_log
                  ~max_symbol data !pos
              with
              | Error e -> Error e
              | Ok (accuracy_log, counts, header_bytes) ->
                  pos := !pos + header_bytes;
                  (match fse_build_table accuracy_log counts with
                   | Ok table -> Ok (Seq_fse table)
                   | Error e -> Error e))
          | 3 -> (
              match previous_table with
              | Some table -> Ok table
              | None -> Error zstd_err_corruption)
          | _ -> (
              match predefined () with
              | Ok table -> Ok (Seq_fse table)
              | Error e -> Error e)
        in
        let prev_ll = Option.map (fun t -> t.st_ll) previous in
        let prev_of = Option.map (fun t -> t.st_of) previous in
        let prev_ml = Option.map (fun t -> t.st_ml) previous in
        (match
           resolve ll_mode prev_ll
             (fun () -> fse_build_table 6 ll_predefined_counts) 9 35
         with
         | Error e -> Error e
         | Ok st_ll -> (
             match
               resolve of_mode prev_of
                 (fun () -> fse_build_table 5 of_predefined_counts) 8 31
             with
             | Error e -> Error e
             | Ok st_of -> (
                 match
                   resolve ml_mode prev_ml
                     (fun () -> fse_build_table 6 ml_predefined_counts) 9 52
                 with
                 | Error e -> Error e
                 | Ok st_ml ->
                     let tables = { st_ll; st_of; st_ml } in
                     let bitstream =
                       String.sub data !pos (block_end - !pos)
                     in
                     (match rev_reader bitstream with
                      | Error e -> Error e
                      | Ok rr ->
                          let init table =
                            match table with
                            | Seq_rle _ -> Ok None
                            | Seq_fse t -> (
                                match fse_init t rr with
                                | Ok state -> Ok (Some state)
                                | Error e -> Error e)
                          in
                          (* initial states: LL, OF, ML order *)
                          (match init st_ll with
                           | Error e -> Error e
                           | Ok ll_state -> (
                               match init st_of with
                               | Error e -> Error e
                               | Ok of_state -> (
                                   match init st_ml with
                                   | Error e -> Error e
                                   | Ok ml_state ->
                                       let peek table state =
                                         match (table, state) with
                                         | Seq_rle code, _ -> code
                                         | Seq_fse t, Some s -> fse_peek t s
                                         | Seq_fse _, None -> -1
                                       in
                                       let update table state =
                                         match (table, state) with
                                         | Seq_rle _, _ -> Ok ()
                                         | Seq_fse t, Some s ->
                                             fse_update t s rr
                                         | Seq_fse _, None ->
                                             Error zstd_err_corruption
                                       in
                                       let out = Buffer.create 4096 in
                                       Buffer.add_string out history;
                                       let history_len =
                                         String.length history
                                       in
                                       let literal_pos = ref 0 in
                                       let error = ref None in
                                       for seq_index = 1 to count do
                                         if !error = None then begin
                                           (* extra bits order:
                                              OF, ML, LL *)
                                           let of_code =
                                             peek st_of of_state
                                           in
                                           let ml_code =
                                             peek st_ml ml_state
                                           in
                                           let ll_code =
                                             peek st_ll ll_state
                                           in
                                           if
                                             of_code < 0 || of_code > 31
                                             || ml_code < 0 || ml_code > 52
                                             || ll_code < 0 || ll_code > 35
                                           then
                                             error :=
                                               Some zstd_err_corruption
                                           else
                                             match rev_read rr of_code with
                                             | Error e -> error := Some e
                                             | Ok of_extra -> (
                                                 match
                                                   rev_read rr
                                                     ml_extra.(ml_code)
                                                 with
                                                 | Error e ->
                                                     error := Some e
                                                 | Ok ml_extra_v -> (
                                                     match
                                                       rev_read rr
                                                         ll_extra.(ll_code)
                                                     with
                                                     | Error e ->
                                                         error := Some e
                                                     | Ok ll_extra_v ->
                                                         let lit_len =
                                                           ll_bases.(ll_code)
                                                           + ll_extra_v
                                                         in
                                                         let match_len =
                                                           ml_bases.(ml_code)
                                                           + ml_extra_v
                                                         in
                                                         let offset_value =
                                                           (1 lsl of_code)
                                                           + of_extra
                                                         in
                                                         if
                                                           !literal_pos
                                                           + lit_len
                                                           > String.length
                                                               literals
                                                         then
                                                           error :=
                                                             Some
                                                               zstd_err_corruption
                                                         else begin
                                                           Buffer.add_substring
                                                             out literals
                                                             !literal_pos
                                                             lit_len;
                                                           literal_pos :=
                                                             !literal_pos
                                                             + lit_len;
                                                           (match
                                                              resolve_offset
                                                                reps
                                                                ~literal_length:
                                                                  lit_len
                                                                offset_value
                                                            with
                                                            | Error e ->
                                                                error :=
                                                                  Some e
                                                            | Ok offset ->
                                                                if
                                                                  offset
                                                                  > Buffer.length
                                                                      out
                                                                then
                                                                  error :=
                                                                    Some
                                                                      zstd_err_corruption
                                                                else
                                                                  for
                                                                    _ =
                                                                      1
                                                                    to
                                                                    match_len
                                                                  do
                                                                    let index =
                                                                      Buffer.length
                                                                        out
                                                                      - offset
                                                                    in
                                                                    Buffer.add_char
                                                                      out
                                                                      (Buffer.nth
                                                                         out
                                                                         index)
                                                                  done);
                                                           if
                                                             seq_index < count
                                                             && !error = None
                                                           then begin
                                                             (* state updates:
                                                                LL, ML, OF *)
                                                             (match
                                                                update st_ll
                                                                  ll_state
                                                              with
                                                              | Error e ->
                                                                  error :=
                                                                    Some e
                                                              | Ok () -> ());
                                                             (match
                                                                update st_ml
                                                                  ml_state
                                                              with
                                                              | Error e ->
                                                                  error :=
                                                                    Some e
                                                              | Ok () -> ());
                                                             (match
                                                                update st_of
                                                                  of_state
                                                              with
                                                              | Error e ->
                                                                  error :=
                                                                    Some e
                                                              | Ok () -> ())
                                                           end
                                                         end))
                                         end
                                       done;
                                       (match !error with
                                        | Some e -> Error e
                                        | None ->
                                            let remaining =
                                              String.length literals
                                              - !literal_pos
                                            in
                                            Buffer.add_substring out literals
                                              !literal_pos remaining;
                                            let whole = Buffer.contents out in
                                            Ok
                                              ( String.sub whole history_len
                                                  (String.length whole
                                                   - history_len),
                                                Some tables )))))))))

(* --- frame decode --- *)

type zstd_frame_info = {
  zf_window_size : int;
  zf_content_size : int64 option;
  zf_dictionary_id : int64;
  zf_checksum : bool;
  zf_single_segment : bool;
}

let zstd_window_size_of_descriptor byte =
  let exponent = byte lsr 3 in
  let mantissa = byte land 7 in
  let window_log = 10 + exponent in
  let window_base = 1 lsl window_log in
  window_base + ((window_base / 8) * mantissa)

let zstd_decode_frame ?(expected_dictionary_id = 0L) data offset =
  let n = String.length data in
  if offset + 4 > n then Error zstd_err_src_size
  else
    let magic = le_int data offset 4 in
    if magic >= 0x184D2A50L && magic <= 0x184D2A5FL then begin
      (* skippable frame *)
      if offset + 8 > n then Error zstd_err_src_size
      else
        let size = Int64.to_int (le_int data (offset + 4) 4) in
        if offset + 8 + size > n then Error zstd_err_src_size
        else Ok ("", offset + 8 + size, None)
    end
    else if magic <> 0xFD2FB528L then Error zstd_err_corruption
    else if offset + 5 > n then Error zstd_err_src_size
    else
      let descriptor = Char.code data.[offset + 4] in
      if descriptor land 0x08 <> 0 then Error "Unknown frame descriptor"
      else
        let fcs_flag = descriptor lsr 6 in
        let single_segment = descriptor land 0x20 <> 0 in
        let checksum = descriptor land 0x04 <> 0 in
        let dict_id_flag = descriptor land 0x03 in
        let pos = ref (offset + 5) in
        let window_size =
          if single_segment then 0
          else begin
            let w = zstd_window_size_of_descriptor (Char.code data.[!pos]) in
            incr pos;
            w
          end
        in
        let dict_id_size =
          match dict_id_flag with 0 -> 0 | 1 -> 1 | 2 -> 2 | _ -> 4
        in
        let dictionary_id =
          if dict_id_size = 0 then 0L
          else begin
            let id = le_int data !pos dict_id_size in
            pos := !pos + dict_id_size;
            id
          end
        in
        if dictionary_id <> 0L && dictionary_id <> expected_dictionary_id
        then Error zstd_err_dict_mismatch
        else
          let fcs_size =
            match fcs_flag with
            | 0 -> if single_segment then 1 else 0
            | 1 -> 2
            | 2 -> 4
            | _ -> 8
          in
          let content_size =
            if fcs_size = 0 then None
            else begin
              let raw = le_int data !pos fcs_size in
              pos := !pos + fcs_size;
              Some (if fcs_flag = 1 then Int64.add raw 256L else raw)
            end
          in
          let window_size =
            if single_segment then
              match content_size with
              | Some size -> Int64.to_int size
              | None -> 0
            else window_size
          in
          let info =
            { zf_window_size = window_size; zf_content_size = content_size;
              zf_dictionary_id = dictionary_id; zf_checksum = checksum;
              zf_single_segment = single_segment }
          in
          let out = Buffer.create 4096 in
          let reps = { rep1 = 1; rep2 = 4; rep3 = 8 } in
          let huff_table = ref None in
          let seq_tables = ref None in
          let error = ref None in
          let last = ref false in
          while !error = None && not !last do
            if !pos + 3 > n then error := Some zstd_err_src_size
            else begin
              let header = Int64.to_int (le_int data !pos 3) in
              pos := !pos + 3;
              last := header land 1 = 1;
              let block_type = (header lsr 1) land 3 in
              let block_size = header lsr 3 in
              match block_type with
              | 0 ->
                  if !pos + block_size > n then
                    error := Some zstd_err_src_size
                  else begin
                    Buffer.add_substring out data !pos block_size;
                    pos := !pos + block_size
                  end
              | 1 ->
                  if !pos + 1 > n then error := Some zstd_err_src_size
                  else begin
                    Buffer.add_string out
                      (String.make block_size data.[!pos]);
                    pos := !pos + 1
                  end
              | 2 ->
                  if !pos + block_size > n then
                    error := Some zstd_err_src_size
                  else begin
                    let block_end = !pos + block_size in
                    (match literals_decode !huff_table data !pos with
                     | Error e -> error := Some e
                     | Ok literals ->
                         huff_table := literals.lr_table;
                         let history =
                           let whole = Buffer.contents out in
                           let keep =
                             min (String.length whole)
                               (max window_size (128 * 1024))
                           in
                           String.sub whole (String.length whole - keep) keep
                         in
                         (match
                            sequences_decode !seq_tables data
                              (!pos + literals.lr_consumed) block_end
                              literals.lr_literals history reps
                          with
                          | Error e -> error := Some e
                          | Ok (block_out, tables) ->
                              seq_tables := tables;
                              Buffer.add_string out block_out));
                    pos := block_end
                  end
              | _ -> error := Some zstd_err_corruption
            end
          done;
          (match !error with
           | Some e -> Error e
           | None ->
               let content = Buffer.contents out in
               let size_ok =
                 match content_size with
                 | None -> true
                 | Some size -> size = Int64.of_int (String.length content)
               in
               if not size_ok then Error zstd_err_corruption
               else if checksum then
                 if !pos + 4 > n then Error zstd_err_src_size
                 else
                   let stored = le_int data !pos 4 in
                   if stored <> zstd_frame_checksum content then
                     Error zstd_err_checksum
                   else Ok (content, !pos + 4, Some info)
               else Ok (content, !pos, Some info))

(* decode_all: concatenated frames, skippable frames dropped. *)
let zstd_decode_all ?expected_dictionary_id data =
  let rec go offset acc =
    if offset >= String.length data then
      Ok (String.concat "" (List.rev acc))
    else
      match zstd_decode_frame ?expected_dictionary_id data offset with
      | Error e -> Error e
      | Ok (content, next, _) -> go next (content :: acc)
  in
  if data = "" then Error zstd_err_src_size else go 0 []

(* ---------- CFNetwork本体 (macos.rs platform call) ---------- *)

(* CFNetwork proxy resolution lifecycle: copy system proxy
   settings dictionary, create proxy support from URL+settings,
   schedule on a run loop, callback delivers the proxy array or
   an error; 5s timeout invalidates the source.  The decision
   layer over the delivered array is Codex_config_body; this is
   the callback/runloop state machine feeding it, over injected
   CF facts. *)
type cf_proxy_source =
  | Cf_settings_dictionary
  | Cf_pac_url of string
  | Cf_pac_script of string

type cf_stream_state =
  | Cf_idle
  | Cf_scheduled of cf_proxy_source
  | Cf_callback_received
  | Cf_timed_out
  | Cf_invalidated
  | Cf_failed of string

type cf_error = { cf_domain : string; cf_code : int }

let cf_error_display error =
  error.cf_domain ^ " error " ^ string_of_int error.cf_code

(* kCFErrorDomainCFNetwork codes the resolver can surface. *)
let cf_error_classify error =
  match (error.cf_domain, error.cf_code) with
  | "kCFErrorDomainCFNetwork", -1001 -> `Connect_timeout
  | "kCFErrorDomainCFNetwork", -1003 -> `Cannot_find_host
  | "kCFErrorDomainCFNetwork", -1004 -> `Cannot_connect_to_host
  | "kCFErrorDomainCFNetwork", -1005 -> `Network_connection_lost
  | "kCFErrorDomainCFNetwork", -1009 -> `Not_connected_to_internet
  | "kCFErrorDomainCFNetwork", -1012 -> `User_cancelled_authentication
  | "kCFErrorDomainCFNetwork", -1200 -> `Secure_connection_failed
  | "kCFErrorDomainCFNetwork", -1202 -> `Server_certificate_untrusted
  | "kCFErrorDomainCFNetwork", -1203 -> `Server_certificate_has_bad_date
  | "kCFErrorDomainCFNetwork", -1204 -> `Server_certificate_not_yet_valid
  | "kCFErrorDomainCFNetwork", -1205 -> `Client_certificate_rejected
  | "kCFErrorDomainCFNetwork", -1206 -> `Client_certificate_required
  | _ -> `Other

type cf_event =
  | Cf_schedule of cf_proxy_source
  | Cf_callback of (string list, cf_error) result
  | Cf_timeout_tick of int (* elapsed ms *)
  | Cf_invalidate

let cf_proxy_timeout_ms = 5000

(* First callback wins; a callback after timeout/invalidate is
   dropped; timeout at >=5s invalidates and reports
   ConnectTimeout (body layer wording). *)
let cf_stream_step state event =
  match (state, event) with
  | Cf_idle, Cf_schedule source -> (Cf_scheduled source, `Wait)
  | Cf_scheduled _, Cf_callback (Ok proxies) ->
      (Cf_callback_received, `Deliver proxies)
  | Cf_scheduled _, Cf_callback (Error error) ->
      (Cf_failed (cf_error_display error), `Fail error)
  | Cf_scheduled _, Cf_timeout_tick elapsed
    when elapsed >= cf_proxy_timeout_ms ->
      (Cf_timed_out, `Timeout)
  | Cf_scheduled _, Cf_timeout_tick _ -> (state, `Wait)
  | Cf_scheduled _, Cf_invalidate -> (Cf_invalidated, `Dropped)
  | (Cf_timed_out | Cf_invalidated | Cf_callback_received | Cf_failed _),
    Cf_callback _ ->
      (state, `Dropped)
  | _ -> (state, `Dropped)

(* Settings-dictionary keys (CFNetworkSupport): the manual proxy
   switches and PAC keys body layer reads, with CF type coercion
   facts (NSNumber bool / NSString / NSNumber port). *)
let cf_settings_keys =
  [ ("HTTPEnable", "bool"); ("HTTPProxy", "string"); ("HTTPPort", "number");
    ("HTTPSEnable", "bool"); ("HTTPSProxy", "string");
    ("HTTPSPort", "number"); ("SOCKSEnable", "bool");
    ("SOCKSProxy", "string"); ("SOCKSPort", "number");
    ("ProxyAutoConfigEnable", "bool");
    ("ProxyAutoConfigURLString", "string");
    ("ProxyAutoDiscoveryEnable", "bool");
    ("ExceptionsList", "array"); ("ExcludeSimpleHostnames", "bool") ]

let cf_value_as_bool = function
  | `Bool b -> Some b
  | `Number n -> Some (n <> 0)
  | _ -> None

let cf_value_as_string = function `String s -> Some s | _ -> None

let cf_value_as_port = function
  | `Number n when n > 0 && n <= 65535 -> Some n
  | _ -> None

(* ---------- WinHTTP本体 (windows.rs platform call) ---------- *)

(* WinHTTP handle lifecycle: session (WinHttpOpen) -> connect
   (WinHttpConnect, only for requests) / autoproxy
   (WinHttpGetProxyForUrl with WINHTTP_AUTOPROXY_OPTIONS);
   every handle closed exactly once, children before parents;
   async callback status sequence for the request path. *)
type winhttp_handle_kind = Wh_session | Wh_connect | Wh_request

type winhttp_handle = {
  wh_kind : winhttp_handle_kind;
  wh_id : int;
  mutable wh_closed : bool;
}

type winhttp_session = {
  ws_agent : string;
  ws_access_type : int; (* WINHTTP_ACCESS_TYPE_* *)
  mutable ws_handles : winhttp_handle list;
  mutable ws_next_id : int;
}

let winhttp_access_no_proxy = 1
let winhttp_access_default_proxy = 0
let winhttp_access_named_proxy = 3
let winhttp_access_automatic_proxy = 4

let winhttp_open ~agent ~access_type =
  { ws_agent = agent; ws_access_type = access_type; ws_handles = [];
    ws_next_id = 1 }

let winhttp_new_handle session kind =
  let handle =
    { wh_kind = kind; wh_id = session.ws_next_id; wh_closed = false }
  in
  session.ws_next_id <- session.ws_next_id + 1;
  session.ws_handles <- session.ws_handles @ [ handle ];
  handle

(* Close order: request, connect, session; double-close is a
   programming error reported, not a crash. *)
let winhttp_close session handle =
  if handle.wh_closed then Error "WinHTTP handle already closed"
  else
    let children_open =
      List.exists
        (fun h ->
          not h.wh_closed
          && ((handle.wh_kind = Wh_session && h.wh_kind <> Wh_session)
              || (handle.wh_kind = Wh_connect && h.wh_kind = Wh_request)))
        session.ws_handles
    in
    if children_open then Error "WinHTTP child handle still open"
    else begin
      handle.wh_closed <- true;
      Ok ()
    end

(* WINHTTP_AUTOPROXY_OPTIONS flag words. *)
let winhttp_autoproxy_auto_detect = 0x00000001
let winhttp_autoproxy_config_url = 0x00000002
let winhttp_auto_detect_type_dhcp = 0x00000001
let winhttp_auto_detect_type_dns_a = 0x00000002

type winhttp_autoproxy_options = {
  wa_flags : int;
  wa_auto_detect_flags : int;
  wa_config_url : string option;
  wa_autologon_if_challenged : bool;
}

(* PAC URL form: CONFIG_URL flag, autologon TRUE (upstream
   windows.rs).  WPAD form: AUTO_DETECT + DHCP|DNS_A,
   autologon FALSE. *)
let winhttp_autoproxy_for_pac_url url =
  { wa_flags = winhttp_autoproxy_config_url; wa_auto_detect_flags = 0;
    wa_config_url = Some url; wa_autologon_if_challenged = true }

let winhttp_autoproxy_for_wpad =
  { wa_flags = winhttp_autoproxy_auto_detect;
    wa_auto_detect_flags =
      winhttp_auto_detect_type_dhcp lor winhttp_auto_detect_type_dns_a;
    wa_config_url = None; wa_autologon_if_challenged = false }

(* WINHTTP_PROXY_INFO access types returned by
   WinHttpGetProxyForUrl / WinHttpGetIEProxyConfigForCurrentUser. *)
let winhttp_proxy_info_decision access_type proxy bypass =
  match access_type with
  | 1 -> `Direct (* WINHTTP_ACCESS_TYPE_NO_PROXY *)
  | 3 -> `Named_proxy (proxy, bypass) (* bypass ignored upstream *)
  | _ -> `Unavailable

(* WinHTTP error codes (winhttp.h) the resolver classifies;
   ERROR_FILE_NOT_FOUND from IE config falls through to WPAD
   (body layer), the rest are ResolverError by default. *)
let winhttp_error_name = function
  | 2 -> "ERROR_FILE_NOT_FOUND"
  | 12002 -> "ERROR_WINHTTP_TIMEOUT"
  | 12004 -> "ERROR_WINHTTP_INTERNAL_ERROR"
  | 12005 -> "ERROR_WINHTTP_INVALID_URL"
  | 12006 -> "ERROR_WINHTTP_UNRECOGNIZED_SCHEME"
  | 12007 -> "ERROR_WINHTTP_NAME_NOT_RESOLVED"
  | 12008 -> "ERROR_WINHTTP_INVALID_OPTION"
  | 12009 -> "ERROR_WINHTTP_OPTION_NOT_SETTABLE"
  | 12010 -> "ERROR_WINHTTP_SHUTDOWN"
  | 12011 -> "ERROR_WINHTTP_LOGIN_FAILURE"
  | 12012 -> "ERROR_WINHTTP_OPERATION_CANCELLED"
  | 12013 -> "ERROR_WINHTTP_INCORRECT_HANDLE_TYPE"
  | 12014 -> "ERROR_WINHTTP_INCORRECT_HANDLE_STATE"
  | 12015 -> "ERROR_WINHTTP_CANNOT_CONNECT"
  | 12016 -> "ERROR_WINHTTP_CONNECTION_ERROR"
  | 12017 -> "ERROR_WINHTTP_RESEND_REQUEST"
  | 12018 -> "ERROR_WINHTTP_CLIENT_AUTH_CERT_NEEDED"
  | 12019 -> "ERROR_WINHTTP_CANNOT_CALL_BEFORE_OPEN"
  | 12020 -> "ERROR_WINHTTP_CANNOT_CALL_BEFORE_SEND"
  | 12021 -> "ERROR_WINHTTP_CANNOT_CALL_AFTER_SEND"
  | 12022 -> "ERROR_WINHTTP_CANNOT_CALL_AFTER_OPEN"
  | 12023 -> "ERROR_WINHTTP_HEADER_NOT_FOUND"
  | 12024 -> "ERROR_WINHTTP_INVALID_SERVER_RESPONSE"
  | 12025 -> "ERROR_WINHTTP_INVALID_HEADER"
  | 12026 -> "ERROR_WINHTTP_INVALID_QUERY_REQUEST"
  | 12027 -> "ERROR_WINHTTP_HEADER_ALREADY_EXISTS"
  | 12028 -> "ERROR_WINHTTP_REDIRECT_FAILED"
  | 12029 -> "ERROR_WINHTTP_AUTO_PROXY_SERVICE_ERROR"
  | 12030 -> "ERROR_WINHTTP_BAD_AUTO_PROXY_SCRIPT"
  | 12031 -> "ERROR_WINHTTP_UNABLE_TO_DOWNLOAD_SCRIPT"
  | 12032 -> "ERROR_WINHTTP_SECURE_INVALID_CA"
  | 12033 -> "ERROR_WINHTTP_SECURE_CERT_CN_INVALID"
  | 12034 -> "ERROR_WINHTTP_SECURE_CERT_DATE_INVALID"
  | 12035 -> "ERROR_WINHTTP_SECURE_CERT_REV_FAILED"
  | 12036 -> "ERROR_WINHTTP_SECURE_CHANNEL_ERROR"
  | 12037 -> "ERROR_WINHTTP_SECURE_INVALID_CERT"
  | 12038 -> "ERROR_WINHTTP_SECURE_CERT_REVOKED"
  | 12039 -> "ERROR_WINHTTP_SECURE_CERT_WRONG_USAGE"
  | 12040 -> "ERROR_WINHTTP_AUTODETECTION_FAILED"
  | 12152 -> "ERROR_WINHTTP_INVALID_SERVER_RESPONSE"
  | 12175 -> "ERROR_WINHTTP_SECURE_FAILURE"
  | n -> "ERROR_WINHTTP_UNKNOWN(" ^ string_of_int n ^ ")"

let winhttp_error_classify code =
  match code with
  | 2 -> `Fall_through_wpad
  | 12002 -> `Connect_timeout
  | 12029 | 12030 | 12031 | 12040 -> `Proxy_resolution_unavailable
  | 12032 | 12033 | 12034 | 12035 | 12036 | 12037 | 12038 | 12039 | 12175 ->
      `Tls_error
  | _ -> `Resolver_error

(* Async status callback sequence (WINHTTP_CALLBACK_STATUS codes):
   resolving -> resolved -> connecting -> connected -> sending
   -> sent -> receiving -> headers -> reading -> complete. *)
let winhttp_callback_sequence =
  [ (0x00000001, "RESOLVING_NAME"); (0x00000002, "NAME_RESOLVED");
    (0x00000004, "CONNECTING_TO_SERVER"); (0x00000008, "CONNECTED_TO_SERVER");
    (0x00000010, "SENDING_REQUEST"); (0x00000020, "REQUEST_SENT");
    (0x00000040, "RECEIVING_RESPONSE");
    (0x00000080, "RESPONSE_RECEIVED"); (0x00000100, "CLOSING_CONNECTION");
    (0x00000200, "CONNECTION_CLOSED"); (0x00000400, "HANDLE_CREATED");
    (0x00000800, "HANDLE_CLOSING"); (0x00001000, "DETECTING_PROXY");
    (0x00002000, "REDIRECT"); (0x00004000, "INTERMEDIATE_RESPONSE");
    (0x00008000, "SECURE_FAILURE"); (0x00010000, "HEADERS_AVAILABLE");
    (0x00020000, "DATA_AVAILABLE"); (0x00040000, "READ_COMPLETE");
    (0x00080000, "WRITE_COMPLETE"); (0x00100000, "REQUEST_ERROR");
    (0x00200000, "SENDREQUEST_COMPLETE") ]

(* UTF-16 wide string conversion (windows.rs wide_null /
   from_utf16_lossy): NUL-terminated, unpaired surrogates
   become U+FFFD. *)
let utf16_encode text =
  (* decode UTF-8 code points, emit UTF-16 units *)
  let units = ref [] in
  let i = ref 0 in
  let n = String.length text in
  while !i < n do
    let b = Char.code text.[!i] in
    let cp, len =
      if b < 0x80 then (b, 1)
      else if b < 0xe0 && !i + 1 < n then
        (((b land 0x1f) lsl 6) lor (Char.code text.[!i + 1] land 0x3f), 2)
      else if b < 0xf0 && !i + 2 < n then
        ( ((b land 0x0f) lsl 12)
          lor ((Char.code text.[!i + 1] land 0x3f) lsl 6)
          lor (Char.code text.[!i + 2] land 0x3f),
          3 )
      else if !i + 3 < n then
        ( ((b land 0x07) lsl 18)
          lor ((Char.code text.[!i + 1] land 0x3f) lsl 12)
          lor ((Char.code text.[!i + 2] land 0x3f) lsl 6)
          lor (Char.code text.[!i + 3] land 0x3f),
          4 )
      else (0xfffd, 1)
    in
    i := !i + len;
    if cp < 0x10000 then units := cp :: !units
    else begin
      let v = cp - 0x10000 in
      units := (0xdc00 + (v land 0x3ff)) :: (0xd800 + (v lsr 10)) :: !units
    end
  done;
  List.rev !units

let utf16_decode_lossy units =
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
    | 0 :: _ -> () (* NUL terminates *)
    | hi :: lo :: rest when hi >= 0xd800 && hi <= 0xdbff
                            && lo >= 0xdc00 && lo <= 0xdfff ->
        add_cp (0x10000 + ((hi - 0xd800) lsl 10) + (lo - 0xdc00));
        go rest
    | unit :: rest ->
        if unit >= 0xd800 && unit <= 0xdfff then add_cp 0xfffd
        else add_cp unit;
        go rest
  in
  go units;
  Buffer.contents buf

(* ---------- cloud backend execution本体 ---------- *)

(* The config-bundle fetch sequence composed over the bodies
   above + Codex_config_cloud service/cache decisions:
   acquire policy permit -> resolve route -> pooled client ->
   bootstrap GET (5s, system-proxy fallback once when the
   factory allows and the request is replayable) -> decode
   bundle -> validate -> stage cache -> publish only if the
   generation is still current; concurrent refreshes coalesce
   onto one generation, waiters share the outcome, a cancelled
   leader promotes the next waiter. *)
type cloud_refresh_state = {
  mutable cr_generation : int;
  mutable cr_in_flight : int option; (* generation being fetched *)
  mutable cr_waiters : int list;
  mutable cr_last_outcome : (int * (string, string) result) option;
}

let cloud_refresh_new () =
  { cr_generation = 0; cr_in_flight = None; cr_waiters = [];
    cr_last_outcome = None }

type cloud_refresh_decision =
  | Refresh_lead of int (* generation to fetch *)
  | Refresh_wait of int (* generation to await *)
  | Refresh_cached of (string, string) result

let cloud_refresh_request state ~force =
  match state.cr_in_flight with
  | Some generation ->
      state.cr_waiters <- state.cr_waiters @ [ generation ];
      Refresh_wait generation
  | None -> (
      match (force, state.cr_last_outcome) with
      | false, Some (_, outcome) -> Refresh_cached outcome
      | _ ->
          state.cr_generation <- state.cr_generation + 1;
          state.cr_in_flight <- Some state.cr_generation;
          Refresh_lead state.cr_generation)

let cloud_refresh_complete state generation outcome =
  if state.cr_in_flight = Some generation then begin
    state.cr_in_flight <- None;
    state.cr_last_outcome <- Some (generation, outcome);
    let waiters = state.cr_waiters in
    state.cr_waiters <- [];
    `Wake waiters
  end
  else `Stale_generation

(* Cancelled leader: in-flight clears without recording an
   outcome; the next request leads a new generation. *)
let cloud_refresh_cancel state generation =
  if state.cr_in_flight = Some generation then begin
    state.cr_in_flight <- None;
    state.cr_waiters <- [];
    `Promote_next
  end
  else `Stale_generation

type cloud_fetch_step =
  | Fetch_acquire_permit
  | Fetch_resolve_route
  | Fetch_bootstrap_get of int (* timeout ms *)
  | Fetch_system_proxy_fallback
  | Fetch_decode_bundle
  | Fetch_validate_bundle
  | Fetch_stage_cache
  | Fetch_publish_if_current
  | Fetch_done
  | Fetch_failed of string

(* exec_bootstrap_get order (backend-client): 5s bound; on a
   retryable transport failure with system-proxy fallback
   allowed and a replayable request, rebuild headers and retry
   once through the system proxy; auth/HTTP errors never fall
   back. *)
let cloud_bootstrap_plan ~fallback_allowed ~replayable ~first_outcome =
  let steps = [ Fetch_acquire_permit; Fetch_resolve_route;
                Fetch_bootstrap_get 5000 ] in
  match first_outcome with
  | `Ok -> steps @ [ Fetch_decode_bundle; Fetch_validate_bundle;
                     Fetch_stage_cache; Fetch_publish_if_current; Fetch_done ]
  | `Http_error status ->
      steps @ [ Fetch_failed ("HTTP " ^ string_of_int status) ]
  | `Auth_error -> steps @ [ Fetch_failed "unauthorized" ]
  | `Transport_error message ->
      if fallback_allowed && replayable then
        steps
        @ [ Fetch_system_proxy_fallback; Fetch_bootstrap_get 5000;
            Fetch_decode_bundle; Fetch_validate_bundle; Fetch_stage_cache;
            Fetch_publish_if_current; Fetch_done ]
      else steps @ [ Fetch_failed message ]

(* Cache publish atomicity (cloud-config cache.rs): write temp
   in the same directory, fsync file, rename over, fsync
   directory; a staged bundle from a superseded generation is
   dropped, never published. *)
let cloud_cache_publish_plan ~staged_generation ~current_generation =
  if staged_generation <> current_generation then
    [ "drop staged bundle (superseded generation)" ]
  else
    [ "write temp file in cache directory"; "fsync temp file";
      "rename temp over cache file"; "fsync cache directory" ]

(* Bundle-loader choice order (bundle_loader.rs): fresh cache
   wins without network; stale cache + fetch failure serves
   stale with a warning; no cache + fetch failure is an error
   unless the caller allows empty layers. *)
let cloud_bundle_loader_decision ~cache_state ~fetch_outcome ~allow_empty =
  match (cache_state, fetch_outcome) with
  | `Fresh, _ -> `Use_cache
  | `Stale, `Ok -> `Use_fetched
  | `Stale, `Error _ -> `Use_stale_with_warning
  | `Missing, `Ok -> `Use_fetched
  | `Missing, `Error message ->
      if allow_empty then `Use_empty_layers else `Fail message
  | `Corrupt, `Ok -> `Use_fetched
  | `Corrupt, `Error message -> `Fail message

(* ---------- generated schema体 (schemars 0.8.22 generator) ---------- *)

(* A generator engine over type descriptors, mirroring schemars
   derive + SchemaGenerator: named types register once in
   definitions (BTreeMap order in the root), recursive
   references become $ref, struct fields honour rename /
   rename_all / skip / flatten / default / deny_unknown_fields,
   enums honour the four serde representations, Option is
   nullable only when option_add_null_type (config schema sets
   it false: Option<T> = T, absence carries optionality),
   primitives carry format/minimum annotations.  Output is
   Codex_config_schema.json in insertion order; the root
   assembly is draft-07 ($schema/title/definitions). *)
type rename_rule =
  | Rename_none
  | Rename_lowercase
  | Rename_uppercase
  | Rename_pascal_case
  | Rename_camel_case
  | Rename_snake_case
  | Rename_screaming_snake_case
  | Rename_kebab_case
  | Rename_screaming_kebab_case

let split_words name =
  (* snake_case / PascalCase identifier -> word list, lowercase *)
  let words = ref [] in
  let current = Buffer.create 8 in
  let flush () =
    if Buffer.length current > 0 then begin
      words := lower (Buffer.contents current) :: !words;
      Buffer.clear current
    end
  in
  String.iteri
    (fun i c ->
      if c = '_' || c = '-' then flush ()
      else if c >= 'A' && c <= 'Z' && i > 0 && Buffer.length current > 0 then begin
        flush ();
        Buffer.add_char current c
      end
      else Buffer.add_char current c)
    name;
  flush ();
  List.rev !words

let capitalize word =
  if word = "" then word
  else String.make 1 (Char.uppercase_ascii word.[0])
       ^ String.sub word 1 (String.length word - 1)

let apply_rename_rule rule name =
  let words = split_words name in
  match rule with
  | Rename_none -> name
  | Rename_lowercase -> String.concat "" words
  | Rename_uppercase -> String.uppercase_ascii (String.concat "" words)
  | Rename_pascal_case -> String.concat "" (List.map capitalize words)
  | Rename_camel_case -> (
      match words with
      | [] -> ""
      | first :: rest -> first ^ String.concat "" (List.map capitalize rest))
  | Rename_snake_case -> String.concat "_" words
  | Rename_screaming_snake_case ->
      String.uppercase_ascii (String.concat "_" words)
  | Rename_kebab_case -> String.concat "-" words
  | Rename_screaming_kebab_case ->
      String.uppercase_ascii (String.concat "-" words)

type schema_type =
  | St_bool
  | St_string
  | St_char
  | St_i8 | St_i16 | St_i32 | St_i64 | St_isize
  | St_u8 | St_u16 | St_u32 | St_u64 | St_usize
  | St_f32 | St_f64
  | St_unit
  | St_option of schema_type
  | St_vec of schema_type
  | St_map of schema_type (* string keys *)
  | St_named of string
  | St_inline of schema_descriptor
  | St_any

and schema_field = {
  sf_name : string;
  sf_rename : string option;
  sf_type : schema_type;
  sf_optional : bool; (* Option<T> or #[serde(default)] *)
  sf_default : Schema.json option;
  sf_flatten : bool;
  sf_skip : bool;
  sf_description : string option;
  sf_deprecated : bool;
}

and schema_variant =
  | Sv_unit of string * string option (* name, rename *)
  | Sv_newtype of string * string option * schema_type
  | Sv_tuple of string * string option * schema_type list
  | Sv_struct of string * string option * schema_field list

and enum_representation =
  | Enum_external
  | Enum_internal of string (* tag *)
  | Enum_adjacent of string * string (* tag, content *)
  | Enum_untagged

and schema_descriptor =
  | Sd_struct of {
      sd_name : string;
      sd_fields : schema_field list;
      sd_rename_all : rename_rule;
      sd_deny_unknown : bool;
      sd_description : string option;
      sd_transparent : bool;
    }
  | Sd_enum of {
      sd_name : string;
      sd_variants : schema_variant list;
      sd_rename_all : rename_rule;
      sd_representation : enum_representation;
      sd_description : string option;
    }
  | Sd_alias of { sd_name : string; sd_target : schema_type;
                  sd_description : string option }

let schema_field ?rename ?default ?description ?(optional = false)
    ?(flatten = false) ?(skip = false) ?(deprecated = false) name ty =
  { sf_name = name; sf_rename = rename; sf_type = ty; sf_optional = optional;
    sf_default = default; sf_flatten = flatten; sf_skip = skip;
    sf_description = description; sf_deprecated = deprecated }

type schema_generator = {
  sg_definitions : (string * Schema.json) list ref;
  sg_registered : string list ref;
  sg_descriptors : (string * schema_descriptor) list;
  sg_option_add_null_type : bool;
}

let schema_generator_new ?(option_add_null_type = false) descriptors =
  { sg_definitions = ref []; sg_registered = ref [];
    sg_descriptors = descriptors; sg_option_add_null_type = option_add_null_type }

let json_obj pairs = Schema.Obj pairs
let json_str s = Schema.Str s
let json_arr items = Schema.Arr items

let primitive_schema = function
  | St_bool -> Some (json_obj [ ("type", json_str "boolean") ])
  | St_string | St_char -> Some (json_obj [ ("type", json_str "string") ])
  | St_i8 ->
      Some
        (json_obj
           [ ("type", json_str "integer"); ("format", json_str "int8");
             ("minimum", Schema.Num "-128"); ("maximum", Schema.Num "127") ])
  | St_i16 ->
      Some
        (json_obj
           [ ("type", json_str "integer"); ("format", json_str "int16");
             ("minimum", Schema.Num "-32768");
             ("maximum", Schema.Num "32767") ])
  | St_i32 ->
      Some
        (json_obj
           [ ("type", json_str "integer"); ("format", json_str "int32") ])
  | St_i64 | St_isize ->
      Some
        (json_obj
           [ ("type", json_str "integer"); ("format", json_str "int64") ])
  | St_u8 ->
      Some
        (json_obj
           [ ("type", json_str "integer"); ("format", json_str "uint8");
             ("minimum", Schema.Num "0"); ("maximum", Schema.Num "255") ])
  | St_u16 ->
      Some
        (json_obj
           [ ("type", json_str "integer"); ("format", json_str "uint16");
             ("minimum", Schema.Num "0"); ("maximum", Schema.Num "65535") ])
  | St_u32 ->
      Some
        (json_obj
           [ ("type", json_str "integer"); ("format", json_str "uint32");
             ("minimum", Schema.Num "0") ])
  | St_u64 | St_usize ->
      Some
        (json_obj
           [ ("type", json_str "integer"); ("format", json_str "uint64");
             ("minimum", Schema.Num "0") ])
  | St_f32 ->
      Some
        (json_obj
           [ ("type", json_str "number"); ("format", json_str "float") ])
  | St_f64 ->
      Some
        (json_obj
           [ ("type", json_str "number"); ("format", json_str "double") ])
  | St_unit -> Some (json_obj [ ("type", json_str "null") ])
  | St_any -> Some (json_obj [])
  | _ -> None

let rec generate_type gen ty =
  match primitive_schema ty with
  | Some schema -> schema
  | None -> (
      match ty with
      | St_option inner ->
          let inner_schema = generate_type gen inner in
          if gen.sg_option_add_null_type then
            json_obj
              [ ( "anyOf",
                  json_arr
                    [ inner_schema;
                      json_obj [ ("type", json_str "null") ] ] ) ]
          else inner_schema
      | St_vec inner ->
          json_obj
            [ ("type", json_str "array");
              ("items", generate_type gen inner) ]
      | St_map inner ->
          json_obj
            [ ("type", json_str "object");
              ("additionalProperties", generate_type gen inner) ]
      | St_named name ->
          register_definition gen name;
          json_obj [ ("$ref", json_str ("#/definitions/" ^ name)) ]
      | St_inline descriptor -> generate_descriptor gen descriptor
      | _ -> json_obj [])

and register_definition gen name =
  if not (List.mem name !(gen.sg_registered)) then begin
    gen.sg_registered := name :: !(gen.sg_registered);
    match List.assoc_opt name gen.sg_descriptors with
    | None -> ()
    | Some descriptor ->
        let schema = generate_descriptor gen descriptor in
        gen.sg_definitions := !(gen.sg_definitions) @ [ (name, schema) ]
  end

and generate_descriptor gen descriptor =
  match descriptor with
  | Sd_alias { sd_target; sd_description; _ } ->
      let schema = generate_type gen sd_target in
      (match (schema, sd_description) with
       | Schema.Obj pairs, Some description ->
           (* $ref + description wraps in allOf (schemars 0.8) *)
           if List.mem_assoc "$ref" pairs then
             json_obj
               [ ("description", json_str description);
                 ("allOf", json_arr [ schema ]) ]
           else
             json_obj (("description", json_str description) :: pairs)
       | _ -> schema)
  | Sd_struct
      { sd_fields; sd_rename_all; sd_deny_unknown; sd_description;
        sd_transparent; _ } ->
      if sd_transparent then
        match sd_fields with
        | [ field ] -> generate_type gen field.sf_type
        | _ -> json_obj []
      else
        let properties = ref [] in
        let required = ref [] in
        let flatten_schemas = ref [] in
        List.iter
          (fun field ->
            if not field.sf_skip then
              if field.sf_flatten then
                flatten_schemas :=
                  generate_type gen field.sf_type :: !flatten_schemas
              else begin
                let name =
                  match field.sf_rename with
                  | Some rename -> rename
                  | None -> apply_rename_rule sd_rename_all field.sf_name
                in
                let schema = generate_type gen field.sf_type in
                let schema =
                  match (schema, field.sf_description) with
                  | Schema.Obj pairs, Some description ->
                      if List.mem_assoc "$ref" pairs then
                        json_obj
                          [ ("description", json_str description);
                            ("allOf", json_arr [ schema ]) ]
                      else
                        json_obj
                          (("description", json_str description) :: pairs)
                  | _ -> schema
                in
                let schema =
                  match (schema, field.sf_default) with
                  | Schema.Obj pairs, Some default ->
                      Schema.Obj (pairs @ [ ("default", default) ])
                  | _ -> schema
                in
                let schema =
                  match schema with
                  | Schema.Obj pairs when field.sf_deprecated ->
                      Schema.Obj (pairs @ [ ("deprecated", Schema.Bool true) ])
                  | _ -> schema
                in
                properties := !properties @ [ (name, schema) ];
                if not field.sf_optional then
                  required := !required @ [ name ]
              end)
          sd_fields;
        let base_pairs =
          (match sd_description with
           | Some description -> [ ("description", json_str description) ]
           | None -> [])
          @ [ ("type", json_str "object");
              ("properties", json_obj !properties) ]
          @ (if !required = [] then []
             else
               [ ( "required",
                   json_arr (List.map json_str !required) ) ])
          @ (if sd_deny_unknown then
               [ ("additionalProperties", Schema.Bool false) ]
             else [])
        in
        (match !flatten_schemas with
         | [] -> json_obj base_pairs
         | flats ->
             json_obj
               [ ( "allOf",
                   json_arr (json_obj base_pairs :: List.rev flats) ) ])
  | Sd_enum
      { sd_variants; sd_rename_all; sd_representation; sd_description; _ } ->
      let variant_name name rename =
        match rename with
        | Some rename -> rename
        | None -> apply_rename_rule sd_rename_all name
      in
      let unit_variants =
        List.filter_map
          (function
            | Sv_unit (name, rename) -> Some (variant_name name rename)
            | _ -> None)
          sd_variants
      in
      let all_unit = List.length unit_variants = List.length sd_variants in
      if all_unit && sd_representation = Enum_external then
        (* unit-only enums are a string enum (schemars 0.8) *)
        json_obj
          ((match sd_description with
            | Some description -> [ ("description", json_str description) ]
            | None -> [])
           @ [ ("type", json_str "string");
               ("enum", json_arr (List.map json_str unit_variants)) ])
      else
        let variant_schema variant =
          match (variant, sd_representation) with
          | Sv_unit (name, rename), Enum_external ->
              json_obj
                [ ("type", json_str "string");
                  ( "enum",
                    json_arr [ json_str (variant_name name rename) ] ) ]
          | Sv_unit (name, rename), Enum_internal tag ->
              json_obj
                [ ("type", json_str "object");
                  ( "properties",
                    json_obj
                      [ ( tag,
                          json_obj
                            [ ("type", json_str "string");
                              ( "enum",
                                json_arr
                                  [ json_str (variant_name name rename) ] )
                            ] ) ] );
                  ("required", json_arr [ json_str tag ]) ]
          | Sv_unit (name, rename), Enum_adjacent (tag, _) ->
              json_obj
                [ ("type", json_str "object");
                  ( "properties",
                    json_obj
                      [ ( tag,
                          json_obj
                            [ ("type", json_str "string");
                              ( "enum",
                                json_arr
                                  [ json_str (variant_name name rename) ] )
                            ] ) ] );
                  ("required", json_arr [ json_str tag ]) ]
          | Sv_unit _, Enum_untagged ->
              json_obj [ ("type", json_str "null") ]
          | Sv_newtype (name, rename, inner), Enum_external ->
              json_obj
                [ ("type", json_str "object");
                  ( "properties",
                    json_obj
                      [ (variant_name name rename, generate_type gen inner) ]
                  );
                  ( "required",
                    json_arr [ json_str (variant_name name rename) ] );
                  ("additionalProperties", Schema.Bool false) ]
          | Sv_newtype (_, _, inner), Enum_untagged ->
              generate_type gen inner
          | Sv_newtype (name, rename, inner), Enum_adjacent (tag, content) ->
              json_obj
                [ ("type", json_str "object");
                  ( "properties",
                    json_obj
                      [ ( tag,
                          json_obj
                            [ ("type", json_str "string");
                              ( "enum",
                                json_arr
                                  [ json_str (variant_name name rename) ] )
                            ] );
                        (content, generate_type gen inner) ] );
                  ( "required",
                    json_arr [ json_str tag; json_str content ] ) ]
          | Sv_newtype (_, _, inner), Enum_internal _ ->
              generate_type gen inner
          | Sv_tuple (name, rename, items), Enum_external ->
              json_obj
                [ ("type", json_str "object");
                  ( "properties",
                    json_obj
                      [ ( variant_name name rename,
                          json_obj
                            [ ("type", json_str "array");
                              ( "items",
                                json_arr (List.map (generate_type gen) items)
                              );
                              ( "minItems",
                                Schema.Num
                                  (string_of_int (List.length items)) );
                              ( "maxItems",
                                Schema.Num
                                  (string_of_int (List.length items)) ) ]
                        ) ] );
                  ( "required",
                    json_arr [ json_str (variant_name name rename) ] );
                  ("additionalProperties", Schema.Bool false) ]
          | Sv_tuple (_, _, items), _ ->
              json_obj
                [ ("type", json_str "array");
                  ("items", json_arr (List.map (generate_type gen) items)) ]
          | Sv_struct (name, rename, fields), Enum_external ->
              let inner =
                generate_descriptor gen
                  (Sd_struct
                     { sd_name = name; sd_fields = fields;
                       sd_rename_all = Rename_none; sd_deny_unknown = false;
                       sd_description = None; sd_transparent = false })
              in
              json_obj
                [ ("type", json_str "object");
                  ( "properties",
                    json_obj [ (variant_name name rename, inner) ] );
                  ( "required",
                    json_arr [ json_str (variant_name name rename) ] );
                  ("additionalProperties", Schema.Bool false) ]
          | Sv_struct (name, rename, fields), Enum_internal tag ->
              let inner =
                generate_descriptor gen
                  (Sd_struct
                     { sd_name = name; sd_fields = fields;
                       sd_rename_all = Rename_none; sd_deny_unknown = false;
                       sd_description = None; sd_transparent = false })
              in
              (match inner with
               | Schema.Obj pairs ->
                   let properties =
                     match List.assoc_opt "properties" pairs with
                     | Some (Schema.Obj props) -> props
                     | _ -> []
                   in
                   let required =
                     match List.assoc_opt "required" pairs with
                     | Some (Schema.Arr items) -> items
                     | _ -> []
                   in
                   json_obj
                     [ ("type", json_str "object");
                       ( "properties",
                         json_obj
                           ( ( tag,
                               json_obj
                                 [ ("type", json_str "string");
                                   ( "enum",
                                     json_arr
                                       [ json_str
                                           (variant_name name rename) ] ) ]
                             )
                             :: properties ) );
                       ( "required",
                         json_arr (json_str tag :: required) ) ]
               | _ -> inner)
          | Sv_struct (_, _, fields), _ ->
              generate_descriptor gen
                (Sd_struct
                   { sd_name = ""; sd_fields = fields;
                     sd_rename_all = Rename_none; sd_deny_unknown = false;
                     sd_description = None; sd_transparent = false })
        in
        json_obj
          ((match sd_description with
            | Some description -> [ ("description", json_str description) ]
            | None -> [])
           @ [ ( "oneOf",
                 json_arr (List.map variant_schema sd_variants) ) ])

(* Root assembly: draft-07 settings (config schema.rs):
   $schema, title = root type name, definitions sorted by name
   (BTreeMap), root properties inline. *)
let generate_root_schema ~title ~descriptors root =
  let gen = schema_generator_new descriptors in
  let root_schema = generate_descriptor gen root in
  let definitions =
    List.sort (fun (a, _) (b, _) -> String.compare a b) !(gen.sg_definitions)
  in
  let root_pairs =
    match root_schema with Schema.Obj pairs -> pairs | _ -> []
  in
  json_obj
    ([ ("$schema", json_str "http://json-schema.org/draft-07/schema#");
       ("title", json_str title) ]
     @ root_pairs
     @ [ ("definitions", json_obj definitions) ])

(* features_schema shape (config/src/schema.rs): object with a
   property per feature key, FeatureToml<T> = boolean | table
   anyOf, skipped keys absent. *)
let feature_toml_schema gen config_type =
  json_obj
    [ ( "anyOf",
        json_arr
          [ json_obj [ ("type", json_str "boolean") ];
            generate_type gen config_type ] ) ]

let features_schema_generated ~features ~skipped =
  let gen = schema_generator_new [] in
  let properties =
    List.filter_map
      (fun (key, config_type) ->
        if List.mem key skipped then None
        else Some (key, feature_toml_schema gen config_type))
      features
  in
  json_obj
    [ ("type", json_str "object"); ("properties", json_obj properties) ]

(* ---------- PAC host-object本体 (Date / RegExp / prototypes) ---------- *)

(* Round-12 residue: PAC regex literals, prototypes and the
   Date host object were loud errors outside the PAC subset.
   This is their本体 semantics, executable standalone and
   wireable into the interpreter: ECMA-262 Date time-value
   arithmetic, RegExp host object over the round-12 ECMA v2
   engine, and the String/Array/Object/Number prototype
   methods PAC scripts use.  Clock and timezone offset are
   injected facts; nothing reads the system clock. *)

type js_value =
  | Js_undefined
  | Js_null
  | Js_bool of bool
  | Js_number of float
  | Js_string of string
  | Js_array of js_value list
  | Js_object of (string * js_value) list

let js_typeof = function
  | Js_undefined -> "undefined"
  | Js_null -> "object"
  | Js_bool _ -> "boolean"
  | Js_number _ -> "number"
  | Js_string _ -> "string"
  | Js_array _ | Js_object _ -> "object"

let js_truthy = function
  | Js_undefined | Js_null -> false
  | Js_bool b -> b
  | Js_number n -> n <> 0.0 && n = n
  | Js_string s -> s <> ""
  | Js_array _ | Js_object _ -> true

let rec js_to_string = function
  | Js_undefined -> "undefined"
  | Js_null -> "null"
  | Js_bool b -> if b then "true" else "false"
  | Js_number n -> js_number_to_string n
  | Js_string s -> s
  | Js_array items ->
      String.concat ","
        (List.map
           (function
             | Js_undefined | Js_null -> ""
             | value -> js_to_string value)
           items)
  | Js_object _ -> "[object Object]"

and js_number_to_string n =
  if n <> n then "NaN"
  else if n = infinity then "Infinity"
  else if n = neg_infinity then "-Infinity"
  else if n = 0.0 then "0"
  else Eff.ryu_format n

let rec js_to_number = function
  | Js_undefined -> nan
  | Js_null -> 0.0
  | Js_bool b -> if b then 1.0 else 0.0
  | Js_number n -> n
  | Js_string s -> js_string_to_number s
  | Js_array items -> js_string_to_number (js_to_string (Js_array items))
  | Js_object _ -> nan

and js_string_to_number s =
  let s = trim s in
  if s = "" then 0.0
  else if s = "Infinity" || s = "+Infinity" then infinity
  else if s = "-Infinity" then neg_infinity
  else if starts_with s "0x" || starts_with s "0X" then
    (match int_of_string_opt s with
     | Some n -> float_of_int n
     | None -> nan)
  else
    match float_of_string_opt s with
    | Some n -> n
    | None -> nan

let js_to_integer_or_infinity value =
  let n = js_to_number value in
  if n <> n then 0.0
  else if n = infinity || n = neg_infinity then n
  else if n >= 0.0 then floor n
  else ceil n

(* --- Date --- *)

(* ECMA time value: ms since 1970-01-01T00:00:00Z, range
   ±8.64e15 (100,000,000 days); outside = Invalid Date (NaN). *)
let date_time_clip ms =
  if ms <> ms || abs_float ms > 8.64e15 then nan else float_of_int (int_of_float ms)

let days_from_civil year month day =
  let y = if month <= 2 then year - 1 else year in
  let era = (if y >= 0 then y else y - 399) / 400 in
  let yoe = y - (era * 400) in
  let mp = (month + 9) mod 12 in
  let doy = ((153 * mp) + 2) / 5 + day - 1 in
  let doe = (yoe * 365) + (yoe / 4) - (yoe / 100) + doy in
  (era * 146097) + doe - 719468

let civil_from_days days =
  let z = days + 719468 in
  let era = (if z >= 0 then z else z - 146096) / 146097 in
  let doe = z - (era * 146097) in
  let yoe = (doe - (doe / 1460) + (doe / 36524) - (doe / 146096)) / 365 in
  let y = yoe + (era * 400) in
  let doy = doe - ((365 * yoe) + (yoe / 4) - (yoe / 100)) in
  let mp = ((5 * doy) + 2) / 153 in
  let day = doy - ((153 * mp + 2) / 5) + 1 in
  let month = if mp < 10 then mp + 3 else mp - 9 in
  ((if month <= 2 then y + 1 else y), month, day)

let is_leap_year year =
  year mod 4 = 0 && (year mod 100 <> 0 || year mod 400 = 0)

let days_in_month year month =
  match month with
  | 1 | 3 | 5 | 7 | 8 | 10 | 12 -> 31
  | 4 | 6 | 9 | 11 -> 30
  | 2 -> if is_leap_year year then 29 else 28
  | _ -> 30

(* MakeDay: month/day overflow rolls over (month 12 = next
   January, day 0 = last day of previous month). *)
let date_make_day year month day =
  let total_months = (year * 12) + month in
  let year =
    if total_months >= 0 then total_months / 12
    else - ((-total_months + 11) / 12)
  in
  let month = total_months - (year * 12) in
  days_from_civil year (month + 1) 1 + (day - 1)

let date_make_time hour minute second ms =
  ((hour * 60 + minute) * 60 + second) * 1000 + ms

let date_utc year month day hour minute second ms =
  let year = if year >= 0 && year <= 99 then year + 1900 else year in
  let days = date_make_day year month day in
  date_time_clip
    (float_of_int ((days * 86400000) + date_make_time hour minute second ms))

type date_parts = {
  dp_year : int;
  dp_month : int; (* 0-based *)
  dp_day : int;
  dp_weekday : int; (* 0 = Sunday *)
  dp_hour : int;
  dp_minute : int;
  dp_second : int;
  dp_ms : int;
}

let date_parts_of_ms ms =
  if ms <> ms then None
  else
    let total_ms = int_of_float ms in
    let days = total_ms / 86400000 in
    let rem = total_ms - (days * 86400000) in
    let days, rem =
      if rem < 0 then (days - 1, rem + 86400000) else (days, rem)
    in
    let year, month, day = civil_from_days days in
    let weekday = ((days + 4) mod 7 + 7) mod 7 in
    Some
      { dp_year = year; dp_month = month - 1; dp_day = day;
        dp_weekday = weekday; dp_hour = rem / 3600000;
        dp_minute = (rem / 60000) mod 60; dp_second = (rem / 1000) mod 60;
        dp_ms = rem mod 1000 }

let date_to_iso_string ms =
  match date_parts_of_ms ms with
  | None -> Error "RangeError: Invalid time value"
  | Some p ->
      let year_text =
        if p.dp_year >= 0 && p.dp_year <= 9999 then
          Printf.sprintf "%04d" p.dp_year
        else Printf.sprintf "%+07d" p.dp_year
      in
      Ok
        (Printf.sprintf "%s-%02d-%02dT%02d:%02d:%02d.%03dZ" year_text
           (p.dp_month + 1) p.dp_day p.dp_hour p.dp_minute p.dp_second
           p.dp_ms)

let date_to_utc_string ms =
  match date_parts_of_ms ms with
  | None -> "Invalid Date"
  | Some p ->
      let weekdays = [| "Sun"; "Mon"; "Tue"; "Wed"; "Thu"; "Fri"; "Sat" |] in
      let months =
        [| "Jan"; "Feb"; "Mar"; "Apr"; "May"; "Jun"; "Jul"; "Aug"; "Sep";
           "Oct"; "Nov"; "Dec" |]
      in
      Printf.sprintf "%s, %02d %s %04d %02d:%02d:%02d GMT"
        weekdays.(p.dp_weekday) p.dp_day months.(p.dp_month) p.dp_year
        p.dp_hour p.dp_minute p.dp_second

(* Date.parse for the ECMA date-time string format (ISO subset)
   plus RFC 2822-ish GMT strings PAC scripts see; anything else
   is NaN (implementation-defined upstream, registered). *)
let date_parse text =
  let text = trim text in
  let parse_iso () =
    (* YYYY-MM-DD[THH:mm[:ss[.sss]][Z|±HH:mm]] *)
    let n = String.length text in
    let digits start len =
      if start + len > n then None
      else int_of_string_opt (String.sub text start len)
    in
    match (digits 0 4, digits 5 2, digits 8 2) with
    | Some year, Some month, Some day
      when n >= 10 && text.[4] = '-' && text.[7] = '-'
           && month >= 1 && month <= 12 && day >= 1
           && day <= days_in_month year month ->
        if n = 10 then
          Some (date_utc year (month - 1) day 0 0 0 0)
        else if text.[10] = 'T' || text.[10] = ' ' then
          match (digits 11 2, digits 14 2) with
          | Some hour, Some minute when n >= 16 && text.[13] = ':' ->
              let second, ms, pos =
                if n >= 19 && text.[16] = ':' then
                  match digits 17 2 with
                  | Some s ->
                      if n >= 21 && text.[19] = '.' then
                        let frac =
                          let rec take i acc =
                            if i < n && text.[i] >= '0' && text.[i] <= '9'
                               && String.length acc < 3
                            then take (i + 1) (acc ^ String.make 1 text.[i])
                            else (acc, i)
                          in
                          take 20 ""
                        in
                        let frac_text, after = frac in
                        let ms =
                          int_of_string (frac_text
                                         ^ String.make
                                             (3 - String.length frac_text)
                                             '0')
                        in
                        (s, ms, after)
                      else (s, 0, 19)
                  | None -> (0, 0, 16)
                else (0, 0, 16)
              in
              let offset_ms =
                if pos >= n then 0 (* local time: offset injected by caller *)
                else if text.[pos] = 'Z' then 0
                else if (text.[pos] = '+' || text.[pos] = '-')
                        && pos + 6 <= n && text.[pos + 3] = ':' then
                  match (digits (pos + 1) 2, digits (pos + 4) 2) with
                  | Some oh, Some om ->
                      let sign = if text.[pos] = '+' then 1 else -1 in
                      sign * ((oh * 60 + om) * 60000)
                  | _ -> 0
                else 0
              in
              Some
                (date_time_clip
                   (date_utc year (month - 1) day hour minute second ms
                    -. float_of_int offset_ms))
          | _ -> None
        else None
    | _ -> None
  in
  match parse_iso () with
  | Some ms -> ms
  | None -> (
      match cookie_parse_expires text with
      | Some seconds -> float_of_int (Int64.to_int seconds * 1000)
      | None -> nan)

(* Local-time getters/setters over an injected offset (minutes
   east of UTC); getTimezoneOffset is the negated offset. *)
let date_local_parts ~offset_minutes ms =
  date_parts_of_ms (ms +. float_of_int (offset_minutes * 60000))

let date_get_timezone_offset ~offset_minutes _ms = -offset_minutes

(* --- RegExp host object --- *)

type js_regexp = {
  jr_source : string;
  jr_flags : string;
  jr_compiled : Interp.ecma2_regex;
  mutable jr_last_index : int; (* UTF-16 units, as JS *)
}

let regexp_new source flags =
  match Interp.ecma2_compile_flags ~flag_text:flags source with
  | Ok compiled ->
      Ok
        { jr_source = (if source = "" then "(?:)" else source);
          jr_flags = flags; jr_compiled = compiled; jr_last_index = 0 }
  | Error e ->
      Error
        (Printf.sprintf "SyntaxError: Invalid regular expression: /%s/%s: %s"
           source flags e.Interp.e2_message)

type regexp_match = {
  rm_text : string;
  rm_index : int; (* UTF-16 units *)
  rm_captures : string option list;
  rm_named : (string * string option) list;
  rm_input : string;
}

(* RegExp.prototype.exec: global/sticky start at lastIndex
   (UTF-16), advance it past the match (empty match advances
   one code unit); failure resets lastIndex to 0. *)
let regexp_exec regexp input =
  let global_or_sticky =
    contains_sub regexp.jr_flags "g" || contains_sub regexp.jr_flags "y"
  in
  let start_cp =
    if global_or_sticky then
      Interp.ecma2_codepoint_index_of_utf16 input regexp.jr_last_index
    else 0
  in
  match Interp.ecma2_search ~last_index:start_cp regexp.jr_compiled input with
  | None ->
      if global_or_sticky then regexp.jr_last_index <- 0;
      None
  | Some m ->
      let end_utf16 = Interp.ecma2_utf16_index_of_codepoint input m.Interp.e2_end in
      if global_or_sticky then
        regexp.jr_last_index <-
          (if m.Interp.e2_end = m.Interp.e2_start then end_utf16 + 1
           else end_utf16);
      Some
        { rm_text =
            Option.value
              (Interp.ecma2_capture_text input
                 (Some (m.Interp.e2_start, m.Interp.e2_end)))
              ~default:"";
          rm_index = Interp.ecma2_utf16_index_of_codepoint input m.Interp.e2_start;
          rm_captures =
            List.map (Interp.ecma2_capture_text input) m.Interp.e2_captures;
          rm_named =
            List.map
              (fun (name, span) ->
                (name, Interp.ecma2_capture_text input span))
              m.Interp.e2_named;
          rm_input = input }

let regexp_test regexp input = regexp_exec regexp input <> None

(* String.prototype.match: global returns all match texts (or
   null), non-global returns the exec result. *)
let string_match regexp input =
  if contains_sub regexp.jr_flags "g" then begin
    regexp.jr_last_index <- 0;
    let rec go acc =
      match regexp_exec regexp input with
      | None -> List.rev acc
      | Some m -> go (m.rm_text :: acc)
    in
    match go [] with [] -> None | matches -> Some matches
  end
  else
    match regexp_exec regexp input with
    | None -> None
    | Some m -> Some [ m.rm_text ]

let string_search regexp input =
  let saved = regexp.jr_last_index in
  regexp.jr_last_index <- 0;
  let result =
    match regexp_exec regexp input with
    | None -> -1
    | Some m -> m.rm_index
  in
  regexp.jr_last_index <- saved;
  result

(* $-substitution in replace (GetSubstitution): $$, $&, $`,
   $', $n/$nn, $<name>. *)
let get_substitution replacement matched input index captures named =
  let buf = Buffer.create 64 in
  let n = String.length replacement in
  let rec go i =
    if i < n then
      if replacement.[i] = '$' && i + 1 < n then
        let next = replacement.[i + 1] in
        if next = '$' then begin
          Buffer.add_char buf '$';
          go (i + 2)
        end
        else if next = '&' then begin
          Buffer.add_string buf matched;
          go (i + 2)
        end
        else if next = '`' then begin
          Buffer.add_substring buf input 0
            (min index (String.length input));
          go (i + 2)
        end
        else if next = '\'' then begin
          let after = index + String.length matched in
          if after < String.length input then
            Buffer.add_substring buf input after
              (String.length input - after);
          go (i + 2)
        end
        else if next = '<' then
          match String.index_from_opt replacement (i + 2) '>' with
          | Some close ->
              let name = String.sub replacement (i + 2) (close - i - 2) in
              (match List.assoc_opt name named with
               | Some (Some text) -> Buffer.add_string buf text
               | _ -> ());
              go (close + 1)
          | None ->
              Buffer.add_char buf '$';
              go (i + 1)
        else if next >= '1' && next <= '9' then begin
          let two_digit =
            if i + 2 < n && replacement.[i + 2] >= '0'
               && replacement.[i + 2] <= '9'
            then
              int_of_string_opt (String.sub replacement (i + 1) 2)
            else None
          in
          let group, consumed =
            match two_digit with
            | Some g when g >= 1 && g <= List.length captures -> (g, 3)
            | _ -> (Char.code next - Char.code '0', 2)
          in
          if group >= 1 && group <= List.length captures then begin
            (match List.nth captures (group - 1) with
             | Some text -> Buffer.add_string buf text
             | None -> ());
            go (i + consumed)
          end
          else begin
            Buffer.add_char buf '$';
            go (i + 1)
          end
        end
        else begin
          Buffer.add_char buf '$';
          go (i + 1)
        end
      else begin
        Buffer.add_char buf replacement.[i];
        go (i + 1)
      end
  in
  go 0;
  Buffer.contents buf

(* String.prototype.replace with a RegExp: global replaces
   all, otherwise first; replacement is a $-string here (the
   function form is the interpreter's callback shape). *)
let string_replace_regexp regexp input replacement =
  let global = contains_sub regexp.jr_flags "g" in
  if global then regexp.jr_last_index <- 0;
  let buf = Buffer.create (String.length input) in
  let last_end_cp = ref 0 in
  let text_cps = Interp.utf8_decode input in
  let slice_cp start stop =
    Interp.utf8_encode
      (Array.to_list (Array.sub text_cps start (stop - start)))
  in
  let rec go () =
    match regexp_exec regexp input with
    | None -> ()
    | Some m ->
        let start_cp =
          Interp.ecma2_codepoint_index_of_utf16 input m.rm_index
        in
        let end_cp = start_cp + Array.length (Interp.utf8_decode m.rm_text) in
        Buffer.add_string buf (slice_cp !last_end_cp start_cp);
        Buffer.add_string buf
          (get_substitution replacement m.rm_text input
             (String.length (slice_cp 0 start_cp))
             m.rm_captures m.rm_named);
        last_end_cp := end_cp;
        if global then go ()
  in
  go ();
  Buffer.add_string buf
    (slice_cp !last_end_cp (Array.length text_cps));
  Buffer.contents buf

(* String.prototype.split with a RegExp separator: captures are
   spliced into the result, limit honoured. *)
let string_split_regexp regexp input limit =
  let flags =
    if contains_sub regexp.jr_flags "y" then regexp.jr_flags
    else regexp.jr_flags ^ "y"
  in
  match regexp_new regexp.jr_source flags with
  | Error _ -> [ input ]
  | Ok sticky ->
      let text_cps = Interp.utf8_decode input in
      let total = Array.length text_cps in
      let slice_cp start stop =
        Interp.utf8_encode
          (Array.to_list (Array.sub text_cps start (stop - start)))
      in
      let results = ref [] in
      let last_end = ref 0 in
      let pos = ref 0 in
      let full () =
        match limit with Some l -> List.length !results >= l | None -> false
      in
      while !pos <= total && not (full ()) do
        sticky.jr_last_index <-
          Interp.ecma2_utf16_index_of_codepoint input !pos;
        match regexp_exec sticky input with
        | Some m when m.rm_text <> "" || !pos > 0 ->
            let end_cp =
              Interp.ecma2_codepoint_index_of_utf16 input
                (m.rm_index + Interp.ecma2_utf16_length m.rm_text)
            in
            if end_cp = !last_end && m.rm_text = "" then
              pos := !pos + 1
            else begin
              results := slice_cp !last_end !pos :: !results;
              List.iter
                (fun capture ->
                  if not (full ()) then
                    results :=
                      Option.value capture ~default:"" :: !results)
                m.rm_captures;
              last_end := end_cp;
              pos := end_cp
            end
        | _ -> pos := !pos + 1
      done;
      if not (full ()) then
        results := slice_cp !last_end total :: !results;
      List.rev !results

(* --- String / Array / Object / Number prototypes --- *)

let utf16_units text = utf16_encode text

let js_string_length text = List.length (utf16_units text)

let js_string_char_at text index =
  let units = utf16_units text in
  if index < 0 || index >= List.length units then ""
  else utf16_decode_lossy [ List.nth units index ]

let js_string_char_code_at text index =
  let units = utf16_units text in
  if index < 0 || index >= List.length units then nan
  else float_of_int (List.nth units index)

let js_string_slice text start stop =
  let units = utf16_units text in
  let len = List.length units in
  let clamp i =
    if i < 0 then max 0 (len + i) else min len i
  in
  let start = clamp start in
  let stop = match stop with None -> len | Some s -> clamp s in
  if stop <= start then ""
  else
    utf16_decode_lossy
      (List.filteri (fun i _ -> i >= start && i < stop) units)

let js_string_substring text start stop =
  let len = js_string_length text in
  let clamp i = max 0 (min len i) in
  let start = clamp start in
  let stop = match stop with None -> len | Some s -> clamp s in
  let lo, hi = if start <= stop then (start, stop) else (stop, start) in
  js_string_slice text lo (Some hi)

let js_string_index_of text search from =
  let n = String.length text and m = String.length search in
  let rec go i =
    if i + m > n then -1
    else if String.sub text i m = search then
      Interp.ecma2_utf16_length (String.sub text 0 i)
    else go (i + 1)
  in
  go (max 0 from)

let js_string_repeat text count =
  if count < 0 then Error "RangeError: Invalid count value"
  else
    let buf = Buffer.create (String.length text * count) in
    for _ = 1 to count do
      Buffer.add_string buf text
    done;
    Ok (Buffer.contents buf)

let js_string_pad_start text target pad =
  let len = js_string_length text in
  if len >= target then text
  else
    let pad = if pad = "" then " " else pad in
    let needed = target - len in
    let buf = Buffer.create needed in
    while Buffer.length buf < needed do
      Buffer.add_string buf pad
    done;
    String.sub (Buffer.contents buf) 0 needed ^ text

let js_string_trim text = trim text
let js_string_to_lower text = lower text
let js_string_to_upper text = String.uppercase_ascii text

let js_array_join items separator =
  String.concat separator
    (List.map
       (function
         | Js_undefined | Js_null -> ""
         | value -> js_to_string value)
       items)

let js_array_slice items start stop =
  let len = List.length items in
  let clamp i = if i < 0 then max 0 (len + i) else min len i in
  let start = clamp start in
  let stop = match stop with None -> len | Some s -> clamp s in
  List.filteri (fun i _ -> i >= start && i < stop) items

let js_array_index_of items target =
  let rec go i = function
    | [] -> -1
    | item :: rest -> if item = target then i else go (i + 1) rest
  in
  go 0 items

let js_array_includes items target =
  (* SameValueZero: NaN matches NaN *)
  List.exists
    (fun item ->
      item = target
      || (match (item, target) with
          | Js_number a, Js_number b -> a <> a && b <> b
          | _ -> false))
    items

let js_object_keys object_ = List.map fst object_
let js_object_values object_ = List.map snd object_
let js_object_entries object_ = object_

let js_object_assign target sources =
  List.fold_left
    (fun acc source ->
      List.fold_left
        (fun acc (key, value) ->
          if List.mem_assoc key acc then
            List.map
              (fun (k, v) -> if k = key then (k, value) else (k, v))
              acc
          else acc @ [ (key, value) ])
        acc source)
    target sources

(* Number.prototype.toString(radix) + toFixed. *)
let js_number_to_string_radix n radix =
  if radix < 2 || radix > 36 then
    Error "RangeError: toString() radix argument must be between 2 and 36"
  else if n <> n then Ok "NaN"
  else if n = infinity then Ok "Infinity"
  else if n = neg_infinity then Ok "-Infinity"
  else if radix = 10 then Ok (js_number_to_string n)
  else
    let sign = if n < 0.0 then "-" else "" in
    let n = abs_float n in
    let int_part = int_of_float (floor n) in
    let digits = "0123456789abcdefghijklmnopqrstuvwxyz" in
    let rec int_digits value acc =
      if value = 0 then if acc = "" then "0" else acc
      else
        int_digits (value / radix)
          (String.make 1 digits.[value mod radix] ^ acc)
    in
    let frac = n -. floor n in
    let frac_text =
      if frac = 0.0 then ""
      else
        let buf = Buffer.create 16 in
        Buffer.add_char buf '.';
        let remaining = ref frac in
        let guard = ref 0 in
        while !remaining > 0.0 && !guard < 32 do
          remaining := !remaining *. float_of_int radix;
          let digit = int_of_float (floor !remaining) in
          Buffer.add_char buf digits.[digit];
          remaining := !remaining -. float_of_int digit;
          incr guard
        done;
        Buffer.contents buf
    in
    Ok (sign ^ int_digits int_part "" ^ frac_text)

let js_number_to_fixed n digits =
  if digits < 0 || digits > 100 then
    Error "RangeError: toFixed() digits argument must be between 0 and 100"
  else if n <> n then Ok "NaN"
  else if n = infinity then Ok "Infinity"
  else if n = neg_infinity then Ok "-Infinity"
  else Ok (Printf.sprintf "%.*f" digits n)

(* parseInt / parseFloat precision (ECMA: longest valid prefix,
   radix inference, 0x only for radix 0/16). *)
let js_parse_int text radix =
  let text = trim text in
  let sign, text =
    if starts_with text "-" then (-1.0, String.sub text 1 (String.length text - 1))
    else if starts_with text "+" then
      (1.0, String.sub text 1 (String.length text - 1))
    else (1.0, text)
  in
  let radix, text =
    if (radix = 0 || radix = 16)
       && (starts_with text "0x" || starts_with text "0X")
    then (16, String.sub text 2 (String.length text - 2))
    else if radix = 0 then (10, text)
    else (radix, text)
  in
  if radix < 2 || radix > 36 then nan
  else
    let digit_value c =
      if c >= '0' && c <= '9' then Char.code c - Char.code '0'
      else if c >= 'a' && c <= 'z' then Char.code c - Char.code 'a' + 10
      else if c >= 'A' && c <= 'Z' then Char.code c - Char.code 'A' + 10
      else 99
    in
    let value = ref 0.0 in
    let any = ref false in
    let i = ref 0 in
    while
      !i < String.length text && digit_value text.[!i] < radix
    do
      value := (!value *. float_of_int radix) +. float_of_int (digit_value text.[!i]);
      any := true;
      incr i
    done;
    if !any then sign *. !value else nan

let js_parse_float text =
  let text = trim text in
  if starts_with text "Infinity" || starts_with text "+Infinity" then infinity
  else if starts_with text "-Infinity" then neg_infinity
  else
    let n = String.length text in
    let rec scan i seen_digit seen_dot seen_exp =
      if i >= n then i
      else
        let c = text.[i] in
        if c >= '0' && c <= '9' then scan (i + 1) true seen_dot seen_exp
        else if c = '.' && not seen_dot && not seen_exp then
          scan (i + 1) seen_digit true seen_exp
        else if (c = 'e' || c = 'E') && seen_digit && not seen_exp then
          let j =
            if i + 1 < n && (text.[i + 1] = '+' || text.[i + 1] = '-')
            then i + 2
            else i + 1
          in
          if j < n && text.[j] >= '0' && text.[j] <= '9' then
            scan j true seen_dot true
          else i
        else if (c = '+' || c = '-') && i = 0 then
          scan (i + 1) seen_digit seen_dot seen_exp
        else i
    in
    let stop = scan 0 false false false in
    if stop = 0 then nan
    else
      match float_of_string_opt (String.sub text 0 stop) with
      | Some value -> value
      | None -> nan

(* ---------- precision corners: v-flag / \q / RGI_Emoji ---------- *)

(* \q{...} string literals in a v-mode class: alternatives are
   tried longest-first (ECMA CharacterClassStringDisjunction
   sorts by length descending so a longer string wins over its
   prefix); equal lengths keep source order. *)
let q_alternatives_order alternatives =
  List.stable_sort
    (fun a b -> compare (String.length b) (String.length a))
    alternatives

(* Negated string class complement: [^\q{ab}c] matches a single
   code point that is not c AND does not begin the string "ab"
   at this position... precisely, ECMA complement of a string
   set matches any string not in the set, consumed as ONE code
   point when the set contains multi-code-point strings: the
   matcher succeeds consuming 1 cp iff that cp alone is not a
   member and no member string is a prefix... the registered
   semantics here: consume 1 cp unless the input at pos starts
   with a member string (then no match at this pos) or the cp
   is a single-cp member. *)
let negated_string_class_match members text pos =
  let cps = Interp.utf8_decode text in
  if pos >= Array.length cps then None
  else
    let starts_with_member =
      List.exists
        (fun member ->
          let member_cps = Interp.utf8_decode member in
          let m = Array.length member_cps in
          m > 0 && pos + m <= Array.length cps
          && (let rec go i =
                i >= m || (cps.(pos + i) = member_cps.(i) && go (i + 1))
              in
              go 0))
        members
    in
    if starts_with_member then None else Some (pos + 1)

(* RGI_Emoji sequence recognizer (UTS #51): keycap, flag
   (regional pair), modifier (base + skin tone), tag sequence
   (base + tag chars + cancel tag), ZWJ chains of emoji with
   optional presentation/modifier, basic emoji with optional
   U+FE0F.  Membership of the base set uses the round-12 emoji
   code-point predicate; exact RGI list membership remains a
   pending golden. *)
let is_regional_indicator cp = cp >= 0x1f1e6 && cp <= 0x1f1ff
let is_skin_tone cp = cp >= 0x1f3fb && cp <= 0x1f3ff
let is_tag_char cp = cp >= 0xe0020 && cp <= 0xe007e
let cancel_tag = 0xe007f
let variation_selector_16 = 0xfe0f
let combining_enclosing_keycap = 0x20e3
let zwj = 0x200d

let rgi_emoji_match_at text pos =
  let cps = Interp.utf8_decode text in
  let n = Array.length cps in
  let at i = if i < n then Some cps.(i) else None in
  (* one emoji unit: base [FE0F] [skin-tone] | flag | keycap |
     tag sequence *)
  let unit_end i =
    match at i with
    | None -> None
    | Some cp when is_regional_indicator cp -> (
        match at (i + 1) with
        | Some cp2 when is_regional_indicator cp2 -> Some (i + 2)
        | _ -> None)
    | Some cp
      when (cp >= 0x30 && cp <= 0x39) || cp = 0x23 || cp = 0x2a -> (
        (* keycap: [#*0-9] FE0F? 20E3 *)
        let j = if at (i + 1) = Some variation_selector_16 then i + 2 else i + 1 in
        if at j = Some combining_enclosing_keycap then Some (j + 1)
        else None)
    | Some cp when Interp.ecma2_is_emoji_cp cp ->
        let j = ref (i + 1) in
        if at !j = Some variation_selector_16 then incr j;
        if
          match at !j with
          | Some tone -> is_skin_tone tone
          | None -> false
        then incr j;
        (* tag sequence *)
        if
          match at !j with
          | Some tag -> is_tag_char tag
          | None -> false
        then begin
          while
            match at !j with
            | Some tag -> is_tag_char tag
            | None -> false
          do
            incr j
          done;
          if at !j = Some cancel_tag then Some (!j + 1) else None
        end
        else Some !j
    | _ -> None
  in
  match unit_end pos with
  | None -> None
  | Some first_end ->
      (* ZWJ chain *)
      let rec chain end_pos =
        if at end_pos = Some zwj then
          match unit_end (end_pos + 1) with
          | Some next_end -> chain next_end
          | None -> end_pos
        else end_pos
      in
      Some (chain first_end)

let rgi_emoji_is_match text =
  match rgi_emoji_match_at text 0 with
  | Some end_pos -> end_pos = Array.length (Interp.utf8_decode text)
  | None -> false

(* Additional ryu/zmij boundary goldens (computed): the
   fixed/scientific switch and shortest-digit spellings the
   differential pass compares byte-exact. *)
let ryu_golden_spellings =
  [ (0.0, "0.0"); (-0.0, "-0.0"); (1.0, "1.0"); (0.1, "0.1");
    (1e15, "1000000000000000.0"); (1e16, "1e16"); (1e21, "1e21");
    (0.0001, "0.0001"); (0.00001, "1e-5"); (123456789.123456789, "123456789.12345679") ]

let ryu_goldens_verify () =
  List.filter
    (fun (value, expected) -> Eff.ryu_format value <> expected)
    ryu_golden_spellings

(* ---------- crate goldens r13 + remaining registry ---------- *)

(* Computed goldens over this module's bodies, in the round-12
   precomputed registry shape; pending entries name the real
   crate/platform and never pass. *)
let precomputed_goldens_r13 =
  let entry id kind input expected source =
    { Interp.pe_id = id; Interp.pe_kind = kind; Interp.pe_input = input;
      Interp.pe_expected = expected; Interp.pe_source = source }
  in
  [ entry "r13-zstd-empty-frame" Interp.Pre_generic_text "encode \"\""
      "28b52ffd24000100001d3bea66" "RFC 8878 frame + xxHash64 checksum";
    entry "r13-zstd-roundtrip" Interp.Pre_generic_text
      "decode_all (encode s)" "hello hello hello" "zstd frame codec";
    entry "r13-xxh64-empty" Interp.Pre_generic_text "xxh64 \"\""
      "ef46db3751d8e999" "xxHash64 reference value";
    entry "r13-openai-classify" Interp.Pre_generic_text
      "classify api.openai.com / :8443 / example.test"
      "supported/unsupported/other" "openai_endpoints.rs";
    entry "r13-date-iso" Interp.Pre_generic_text "Date.UTC(2026,11,23)"
      "2026-12-23T00:00:00.000Z" "ECMA-262 Date";
    entry "r13-replace-substitution" Interp.Pre_generic_text
      "\"ab\".replace(/(a)(b)/, \"$2-$1\")" "b-a"
      "ECMA-262 GetSubstitution";
    entry "r13-schema-rename" Interp.Pre_generic_text
      "rename_all kebab-case" "kebab-case-name" "serde rename rules";
    entry "r13-request-id-summary" Interp.Pre_generic_text "empty header map"
      "none" "header_map.rs RequestIdSummary Display";
    entry "r13-zstd-level3-bytes" Interp.Pre_generic_text
      "encode_all level 3 byte output"
      "<pending:zstd 0.13/libzstd level-3 encoder byte output>"
      "real crate, online pass";
    entry "r13-cfnetwork-platform" Interp.Pre_generic_text
      "CFNetwork FindProxyForURL"
      "<pending:CFNetwork platform behaviour>" "macOS platform, online pass";
    entry "r13-winhttp-platform" Interp.Pre_generic_text
      "WinHTTP GetProxyForUrl"
      "<pending:WinHTTP platform behaviour>" "Windows platform, online pass";
    entry "r13-icu-unicode-version" Interp.Pre_icu_probe
      "icu_properties_data Unicode version"
      "<pending:icu_properties_data 2.2.0 source>"
      "crate-source evidence, online pass" ]

let precomputed_actual_r13 entry =
  match entry.Interp.pe_id with
  | "r13-zstd-empty-frame" -> hex_of_string (zstd_encode "")
  | "r13-zstd-roundtrip" -> (
      match zstd_decode_all (zstd_encode "hello hello hello") with
      | Ok text -> text
      | Error e -> "error: " ^ e)
  | "r13-xxh64-empty" -> Printf.sprintf "%016Lx" (xxh64 "")
  | "r13-openai-classify" ->
      let name = function
        | Dest_supported -> "supported"
        | Dest_unsupported -> "unsupported"
        | Dest_other -> "other"
      in
      name (classify_openai_api_url "https://api.openai.com/v1")
      ^ "/"
      ^ name (classify_openai_api_url "https://api.openai.com:8443/v1")
      ^ "/"
      ^ name (classify_openai_api_url "https://example.test/v1")
  | "r13-date-iso" -> (
      match date_to_iso_string (date_utc 2026 11 23 0 0 0 0) with
      | Ok text -> text
      | Error e -> e)
  | "r13-replace-substitution" -> (
      match regexp_new "(a)(b)" "" with
      | Ok regexp -> string_replace_regexp regexp "ab" "$2-$1"
      | Error e -> e)
  | "r13-schema-rename" ->
      apply_rename_rule Rename_kebab_case "kebab_case_name"
  | "r13-request-id-summary" -> request_id_summary_display hm_empty
  | _ -> ""

let precomputed_verify_r13 () =
  Interp.precomputed_run precomputed_goldens_r13 precomputed_actual_r13

let exec_remaining_long_tail =
  [ "real socket/TLS handshake crypto, CFNetwork and WinHTTP syscalls \
     (provider/http tracks, online pass; bodies here, platform call \
     is not)";
    "libzstd level-3 encoder byte output vs spec-valid raw/RLE frames \
     (pending golden r13-zstd-level3-bytes)";
    "exact RGI_Emoji membership list vs sequence grammar recognizer";
    "Date.parse implementation-defined formats beyond ISO/RFC2822";
    "upstream ICU Unicode version + post-15.1 goldens (pending)";
    "ryu/zmij + regex_lite span byte-verification vs real crates \
     (pending goldens from round 12)" ]
