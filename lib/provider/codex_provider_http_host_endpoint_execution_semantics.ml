(* Completeness deepening round 40 (2026-12-25): http-client
   host/endpoint/cookie/routing execution本体, semantic 1:1 at
   52baeae.  Transcribes the executing layer earlier rounds left
   as policy shaping over supplied state — lib.rs
   validate_endpoint_url / validate_https_endpoint_url whole
   over a url-crate-faithful parse (C0 trim, tab/LF/CR strip,
   scheme grammar, special-scheme host rules, IPv4 number
   forms normalized like the url crate, IPv6, port range,
   userinfo/fragment gates, loopback classification by host
   kind), chatgpt_hosts.rs whole, openai_headers.rs whole
   (constants, runtime-auth ownership, case-insensitive
   header-name equality), openai_endpoints.rs whole
   (strip-one-dot supported check vs trim-all-dots owned
   check, port_or_known_default, userinfo gate),
   chatgpt_cloudflare_cookies.rs cookie-url/allowlist/name/
   only-cloudflare arms plus the shared/configured store
   merge over a real cookie jar (domain/path/secure/expiry
   scoping), chatgpt_routing_affinity.rs whole
   (from_response ambiguity/oversize/jar-empty rejection,
   cookie_header origin+path pin, merge_cookie_header
   routing-name replacement, Debug/PartialEq identity), and
   request_draft.rs whole (HeaderUpdate Replace/Append
   replay order, prevent_body_redirects streaming wrap,
   build applying URL authentication once and carrying
   body/timeout/version).  Clock is a host parameter with the
   same ordering.  Overlap registered only: host/endpoint
   policy from Codex_http_client, cookie jar shaping from
   Codex_provider_http_transport_execution_semantics, draft
   shaping from Codex_provider_http_pool_execution_semantics;
   nothing replaced.  ococ overlap unchanged. *)

module H = Codex_http_client

let registry =
  [
    "lib validate endpoint https";
    "lib validate endpoint loopback http";
    "lib validate endpoint userinfo fragment";
    "lib validate endpoint invalid wording";
    "lib validate https endpoint wording";
    "url c0 trim tab strip";
    "url scheme grammar";
    "url ipv4 number forms";
    "url ipv4 ends in number reject";
    "url ipv6 loopback exact";
    "url port range and default";
    "url origin tuple";
    "url path dot segments";
    "chatgpt hosts exact";
    "chatgpt hosts subdomain suffix";
    "chatgpt hosts suffix tricks";
    "openai headers constants";
    "openai headers runtime auth set";
    "openai headers name case";
    "openai endpoints supported hosts";
    "openai endpoints chatgpt supported";
    "openai endpoints unsupported owned";
    "openai endpoints other provider";
    "openai endpoints trailing dots";
    "openai endpoints port userinfo scheme";
    "cookie url wss rewrite";
    "cookie url https chatgpt gate";
    "cloudflare cookie allowlist";
    "cloudflare cookie cf chl prefix";
    "set cookie name extraction";
    "only cloudflare cookies filter";
    "cookie jar domain scope";
    "cookie jar path scope";
    "cookie jar secure scope";
    "cookie jar expiry max age";
    "cookie jar host only default";
    "shared store configured merge";
    "shared store sensitive flag";
    "factory cookie header sensitive";
    "factory store response cookies";
    "routing affinity capture";
    "routing affinity ambiguous reject";
    "routing affinity oversize reject";
    "routing affinity jar empty reject";
    "routing affinity origin path pin";
    "routing affinity merge replace";
    "routing affinity debug eq identity";
    "request draft from request";
    "request draft extend headers";
    "request draft build replay order";
    "request draft url authentication";
    "request draft prevent body redirects";
  ]

let registry_count = List.length registry

(* ---------- small string helpers ---------- *)

let starts_with prefix s =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let ends_with suffix s =
  let n = String.length suffix and m = String.length s in
  m >= n && String.sub s (m - n) n = suffix

let contains_char s c = String.contains s c

let trim_ascii s =
  let n = String.length s in
  let is_ws c = c = ' ' || c = '\t' || c = '\n' || c = '\r' || c = '\x0c' in
  let i = ref 0 in
  while !i < n && is_ws s.[!i] do
    incr i
  done;
  let j = ref (n - 1) in
  while !j >= !i && is_ws s.[!j] do
    decr j
  done;
  if !j < !i then "" else String.sub s !i (!j - !i + 1)

let split_once s c =
  match String.index_opt s c with
  | None -> None
  | Some i ->
      Some (String.sub s 0 i, String.sub s (i + 1) (String.length s - i - 1))

let find_sub s sub =
  let n = String.length s and m = String.length sub in
  let rec go i =
    if i + m > n then None
    else if String.sub s i m = sub then Some i
    else go (i + 1)
  in
  if m = 0 then Some 0 else go 0

(* ---------- url crate parse (surface used by this cluster) ---------- *)

type host_kind =
  | Domain of string
  | Ipv4 of int * int * int * int
  | Ipv6 of int list (* eight 16-bit pieces *)

type parsed_url = {
  scheme : string;
  username : string;
  password : string option;
  host : host_kind option;
  host_str : string option;
  port : int option;
  path : string;
  query : string option;
  fragment : string option;
}

let known_default_port = function
  | "http" | "ws" -> Some 80
  | "https" | "wss" -> Some 443
  | "ftp" -> Some 21
  | _ -> None

let is_special_scheme s =
  List.mem s [ "http"; "https"; "ws"; "wss"; "ftp"; "file" ]

let port_or_known_default url =
  match url.port with Some _ as p -> p | None -> known_default_port url.scheme

(* url crate: leading/trailing C0 control or space removed, all
   ASCII tab/LF/CR removed anywhere. *)
let url_preprocess value =
  let stripped =
    String.concat ""
      (List.filter_map
         (fun c ->
           if c = '\t' || c = '\n' || c = '\r' then None
           else Some (String.make 1 c))
         (List.init (String.length value) (String.get value)))
  in
  let n = String.length stripped in
  let i = ref 0 in
  while !i < n && Char.code stripped.[!i] <= 0x20 do
    incr i
  done;
  let j = ref (n - 1) in
  while !j >= !i && Char.code stripped.[!j] <= 0x20 do
    decr j
  done;
  if !j < !i then "" else String.sub stripped !i (!j - !i + 1)

let valid_scheme s =
  let n = String.length s in
  n > 0
  && (let c = s.[0] in
      (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z'))
  && List.for_all
       (fun c ->
         (c >= 'a' && c <= 'z')
         || (c >= 'A' && c <= 'Z')
         || (c >= '0' && c <= '9')
         || c = '+' || c = '-' || c = '.')
       (List.init n (String.get s))

(* IPv4 number: decimal, 0x hex, leading-0 octal; empty after a
   radix prefix is 0 (url crate). *)
let parse_ipv4_number s =
  if s = "" then None
  else
    let radix, digits =
      if starts_with "0x" s || starts_with "0X" s then
        (16, String.sub s 2 (String.length s - 2))
      else if String.length s >= 2 && s.[0] = '0' then
        (8, String.sub s 1 (String.length s - 1))
      else (10, s)
    in
    if digits = "" then Some 0L
    else
      let digit_value c =
        if c >= '0' && c <= '9' then Some (Char.code c - Char.code '0')
        else if c >= 'a' && c <= 'f' then Some (Char.code c - Char.code 'a' + 10)
        else if c >= 'A' && c <= 'F' then Some (Char.code c - Char.code 'A' + 10)
        else None
      in
      let rec go i acc =
        if i = String.length digits then Some acc
        else
          match digit_value digits.[i] with
          | Some d when d < radix ->
              let acc = Int64.add (Int64.mul acc (Int64.of_int radix)) (Int64.of_int d) in
              if acc > 0xFFFFFFFFL then None else go (i + 1) acc
          | _ -> None
      in
      go 0 0L

let ends_in_number parts =
  match List.rev parts with
  | [] -> false
  | last :: _ ->
      last <> ""
      && (List.for_all
            (fun c -> c >= '0' && c <= '9')
            (List.init (String.length last) (String.get last))
          || parse_ipv4_number last <> None)

(* url crate IPv4 parser: 1-4 parts, last part spans the
   remaining bytes; a trailing empty part is dropped first. *)
let parse_ipv4 host =
  let parts = String.split_on_char '.' host in
  let parts =
    match List.rev parts with
    | "" :: rest when List.length parts > 1 -> List.rev rest
    | _ -> parts
  in
  if List.length parts > 4 || parts = [] then None
  else
    let numbers = List.map parse_ipv4_number parts in
    if List.exists (fun n -> n = None) numbers then None
    else
      let numbers = List.filter_map (fun n -> n) numbers in
      let count = List.length numbers in
      let rec check_prefix = function
        | [] | [ _ ] -> true
        | n :: rest -> n <= 255L && check_prefix rest
      in
      let last = List.nth numbers (count - 1) in
      let last_limit =
        Int64.shift_left 1L (8 * (5 - count))
      in
      if not (check_prefix numbers) || last >= last_limit then None
      else
        let value =
          let rec go i = function
            | [] -> last
            | [ _ ] -> last
            | n :: rest ->
                Int64.add
                  (Int64.mul n (Int64.shift_left 1L (8 * (3 - i))))
                  (go (i + 1) rest)
          in
          go 0 numbers
        in
        let byte shift =
          Int64.to_int (Int64.logand (Int64.shift_right_logical value shift) 0xFFL)
        in
        Some (byte 24, byte 16, byte 8, byte 0)

let parse_ipv6 s =
  let parse_piece p =
    let n = String.length p in
    if n = 0 || n > 4 then None
    else
      let rec go i acc =
        if i = n then Some acc
        else
          let c = p.[i] in
          let d =
            if c >= '0' && c <= '9' then Some (Char.code c - Char.code '0')
            else if c >= 'a' && c <= 'f' then Some (Char.code c - Char.code 'a' + 10)
            else if c >= 'A' && c <= 'F' then Some (Char.code c - Char.code 'A' + 10)
            else None
          in
          match d with Some d -> go (i + 1) (acc * 16 + d) | None -> None
      in
      go 0 0
  in
  let expand_tail pieces =
    (* an embedded IPv4 tail counts as two pieces *)
    match List.rev pieces with
    | last :: rest when contains_char last '.' -> (
        match parse_ipv4 last with
        | Some (a, b, c, d) ->
            Some (List.rev rest @ [ string_of_int (a * 256 + b); string_of_int (c * 256 + d) ])
        | None -> None)
    | _ -> Some pieces
  in
  let collect pieces =
    match expand_tail pieces with
    | None -> None
    | Some pieces ->
        let parsed = List.map parse_piece pieces in
        if List.exists (fun p -> p = None) parsed then None
        else Some (List.filter_map (fun p -> p) parsed)
  in
  match find_sub s "::" with
  | Some i ->
      let left = String.sub s 0 i in
      let right = String.sub s (i + 2) (String.length s - i - 2) in
      if find_sub right "::" <> None then None
      else
        let left_pieces = if left = "" then [] else String.split_on_char ':' left in
        let right_pieces = if right = "" then [] else String.split_on_char ':' right in
        (match (collect left_pieces, collect right_pieces) with
        | Some l, Some r ->
            let total = List.length l + List.length r in
            if total > 7 then None
            else Some (l @ List.init (8 - total) (fun _ -> 0) @ r)
        | _ -> None)
  | None ->
      let pieces = String.split_on_char ':' s in
      (match collect pieces with
      | Some ps when List.length ps = 8 -> Some ps
      | _ -> None)

let ipv6_to_string pieces =
  (* url crate serialization: longest zero run (>=2) compressed *)
  let arr = Array.of_list pieces in
  let best_start = ref (-1) and best_len = ref 0 in
  let i = ref 0 in
  while !i < 8 do
    if arr.(!i) = 0 then begin
      let j = ref !i in
      while !j < 8 && arr.(!j) = 0 do
        incr j
      done;
      if !j - !i > !best_len then begin
        best_start := !i;
        best_len := !j - !i
      end;
      i := !j
    end
    else incr i
  done;
  let buf = Buffer.create 32 in
  let idx = ref 0 in
  let need_colon = ref false in
  while !idx < 8 do
    if !best_len >= 2 && !idx = !best_start then begin
      Buffer.add_string buf "::";
      idx := !idx + !best_len;
      need_colon := false
    end
    else begin
      if !need_colon then Buffer.add_char buf ':';
      Buffer.add_string buf (Printf.sprintf "%x" arr.(!idx));
      need_colon := true;
      incr idx
    end
  done;
  let out = Buffer.contents buf in
  if out = "" then "::" else out

let host_to_string = function
  | Domain d -> d
  | Ipv4 (a, b, c, d) -> Printf.sprintf "%d.%d.%d.%d" a b c d
  | Ipv6 pieces -> "[" ^ ipv6_to_string pieces ^ "]"

(* Special-scheme host: forbidden host code points reject;
   ends-in-number must parse as IPv4.  Domain is lowercased
   (IDNA/punycode is the wiring layer's). *)
let parse_host raw =
  if raw = "" then None
  else if raw.[0] = '[' then
    if ends_with "]" raw then
      match parse_ipv6 (String.sub raw 1 (String.length raw - 2)) with
      | Some pieces -> Some (Ipv6 pieces)
      | None -> None
    else None
  else
    let forbidden c =
      Char.code c <= 0x20 || List.mem c [ '#'; '/'; ':'; '<'; '>'; '?'; '@'; '['; '\\'; ']'; '^'; '|' ]
    in
    if List.exists forbidden (List.init (String.length raw) (String.get raw)) then None
    else
      let parts = String.split_on_char '.' raw in
      if ends_in_number parts then
        match parse_ipv4 raw with
        | Some (a, b, c, d) -> Some (Ipv4 (a, b, c, d))
        | None -> None
      else Some (Domain (String.lowercase_ascii raw))

let normalize_path path =
  if path = "" then "/"
  else
    let segments = String.split_on_char '/' path in
    let rec go acc = function
      | [] -> List.rev acc
      | ("." | "%2e" | "%2E") :: rest ->
          go (if rest = [] then "" :: acc else acc) rest
      | (".." | ".%2e" | ".%2E" | "%2e." | "%2E." | "%2e%2e" | "%2E%2E"
        | "%2e%2E" | "%2E%2e") :: rest ->
          let acc = match acc with _ :: tl -> tl | [] -> [] in
          go (if rest = [] then "" :: acc else acc) rest
      | seg :: rest -> go (seg :: acc) rest
    in
    (* the leading empty segment anchors the absolute path *)
    match segments with
    | "" :: rest ->
        let kept = go [] rest in
        "/" ^ String.concat "/" kept
    | _ -> path

let parse_url value =
  let value = url_preprocess value in
  match String.index_opt value ':' with
  | None -> None
  | Some i ->
      let scheme_raw = String.sub value 0 i in
      if not (valid_scheme scheme_raw) then None
      else
        let scheme = String.lowercase_ascii scheme_raw in
        let rest = String.sub value (i + 1) (String.length value - i - 1) in
        if is_special_scheme scheme && not (starts_with "//" rest) then None
        else if not (starts_with "//" rest) then
          (* opaque-path URL: no host; still a Url upstream *)
          let rest, fragment =
            match split_once rest '#' with
            | Some (a, b) -> (a, Some b)
            | None -> (rest, None)
          in
          let path, query =
            match split_once rest '?' with
            | Some (a, b) -> (a, Some b)
            | None -> (rest, None)
          in
          Some
            {
              scheme;
              username = "";
              password = None;
              host = None;
              host_str = None;
              port = None;
              path;
              query;
              fragment;
            }
        else
          let rest = String.sub rest 2 (String.length rest - 2) in
          let rest, fragment =
            match split_once rest '#' with
            | Some (a, b) -> (a, Some b)
            | None -> (rest, None)
          in
          let rest, query =
            match split_once rest '?' with
            | Some (a, b) -> (a, Some b)
            | None -> (rest, None)
          in
          let authority, path =
            (* special schemes treat backslash as slash *)
            let rest =
              if is_special_scheme scheme then
                String.map (fun c -> if c = '\\' then '/' else c) rest
              else rest
            in
            match String.index_opt rest '/' with
            | Some j ->
                (String.sub rest 0 j, String.sub rest j (String.length rest - j))
            | None -> (rest, "")
          in
          let username, password, hostport =
            match String.rindex_opt authority '@' with
            | Some j ->
                let userinfo = String.sub authority 0 j in
                let hp =
                  String.sub authority (j + 1) (String.length authority - j - 1)
                in
                (match split_once userinfo ':' with
                | Some (u, p) -> (u, Some p, hp)
                | None -> (userinfo, None, hp))
            | None -> ("", None, authority)
          in
          let host_raw, port_raw =
            if hostport <> "" && hostport.[0] = '[' then
              match String.index_opt hostport ']' with
              | Some j ->
                  let h = String.sub hostport 0 (j + 1) in
                  let tail =
                    String.sub hostport (j + 1) (String.length hostport - j - 1)
                  in
                  if tail = "" then (h, None)
                  else if tail.[0] = ':' then
                    (h, Some (String.sub tail 1 (String.length tail - 1)))
                  else (h, Some "\x00invalid")
              | None -> (hostport, Some "\x00invalid")
            else
              match split_once hostport ':' with
              | Some (h, p) -> (h, Some p)
              | None -> (hostport, None)
          in
          let port =
            match port_raw with
            | None | Some "" -> Some None
            | Some p ->
                if
                  List.for_all
                    (fun c -> c >= '0' && c <= '9')
                    (List.init (String.length p) (String.get p))
                then
                  match int_of_string_opt p with
                  | Some n when n <= 65535 ->
                      (* a default port serializes away *)
                      if known_default_port scheme = Some n then Some None
                      else Some (Some n)
                  | _ -> None
                else None
          in
          (match (parse_host host_raw, port) with
          | Some host, Some port ->
              Some
                {
                  scheme;
                  username;
                  password;
                  host = Some host;
                  host_str = Some (host_to_string host);
                  port;
                  path = normalize_path path;
                  query;
                  fragment;
                }
          | _ -> None)

let origin_of_url url =
  match url.host with
  | None -> None
  | Some host ->
      let port =
        match port_or_known_default url with
        | Some p when known_default_port url.scheme <> Some p ->
            ":" ^ string_of_int p
        | _ -> ""
      in
      Some (url.scheme ^ "://" ^ host_to_string host ^ port)

let url_to_string url =
  let authority =
    match url.host with
    | None -> ""
    | Some host ->
        let userinfo =
          if url.username = "" && url.password = None then ""
          else
            url.username
            ^ (match url.password with Some p -> ":" ^ p | None -> "")
            ^ "@"
        in
        "//" ^ userinfo ^ host_to_string host
        ^ (match url.port with Some p -> ":" ^ string_of_int p | None -> "")
  in
  url.scheme ^ ":" ^ authority ^ url.path
  ^ (match url.query with Some q -> "?" ^ q | None -> "")
  ^ (match url.fragment with Some f -> "#" ^ f | None -> "")

(* ---------- lib.rs validate_endpoint_url ---------- *)

let host_is_loopback = function
  | Domain host -> String.lowercase_ascii host = "localhost"
  | Ipv4 (127, _, _, _) -> true
  | Ipv4 _ -> false
  | Ipv6 pieces -> pieces = [ 0; 0; 0; 0; 0; 0; 0; 1 ]

let validate_endpoint_url value field =
  match parse_url value with
  | None -> Error (Printf.sprintf "invalid %s URL" field)
  | Some url ->
      let loopback =
        match url.host with Some host -> host_is_loopback host | None -> false
      in
      if
        url.host = None || url.username <> "" || url.password <> None
        || url.fragment <> None
        || not (url.scheme = "https" || (url.scheme = "http" && loopback))
      then
        Error
          (Printf.sprintf
             "%s must use HTTPS (or loopback HTTP), without userinfo or a \
              fragment"
             field)
      else Ok url

let validate_https_endpoint_url value field =
  match validate_endpoint_url value field with
  | Ok url when url.scheme = "https" -> Ok url
  | _ ->
      Error
        (Printf.sprintf "%s URLs must use HTTPS without userinfo or fragments"
           field)

(* ---------- chatgpt_hosts.rs ---------- *)

let is_allowed_chatgpt_host host =
  List.mem host [ "chatgpt.com"; "chat.openai.com"; "chatgpt-staging.com" ]
  || List.exists (fun suffix -> ends_with suffix host)
       [ ".chatgpt.com"; ".chatgpt-staging.com" ]

(* ---------- openai_headers.rs ---------- *)

let chatgpt_account_id_header = "chatgpt-account-id"
let openai_agent_assertion_header = "x-openai-agent-assertion"
let openai_fedramp_header = "x-openai-fedramp"

let runtime_auth_headers =
  [
    "authorization";
    openai_agent_assertion_header;
    chatgpt_account_id_header;
    openai_fedramp_header;
  ]

let openai_organization_header = "openai-organization"
let openai_project_header = "openai-project"

(* http::HeaderName equality is ASCII case-insensitive *)
let header_name_eq a b =
  String.lowercase_ascii a = String.lowercase_ascii b

let is_runtime_auth_header name =
  List.exists (header_name_eq name) runtime_auth_headers

(* ---------- openai_endpoints.rs ---------- *)

type openai_destination = Supported | Unsupported | Other

let supported_openai_hosts =
  [
    "api.openai.com";
    "gov.api.openai.com";
    "us.api.openai.com";
    "eu.api.openai.com";
    "au.api.openai.com";
    "ca.api.openai.com";
    "jp.api.openai.com";
    "in.api.openai.com";
    "sg.api.openai.com";
    "kr.api.openai.com";
    "gb.api.openai.com";
    "ae.api.openai.com";
    "mtls.api.openai.com";
    "mtls-us.api.openai.com";
    "mtls-eu.api.openai.com";
    "api.openai.org";
    "api.openai-staging.com";
  ]

let classify_openai_api_url destination =
  match parse_url destination with
  | None -> Other
  | Some url -> (
      match url.host_str with
      | None -> Other
      | Some raw_host ->
          let host =
            if ends_with "." raw_host then
              String.sub raw_host 0 (String.length raw_host - 1)
            else raw_host
          in
          let openai_owned =
            List.exists
              (fun domain ->
                let trimmed =
                  let rec strip s =
                    if ends_with "." s then
                      strip (String.sub s 0 (String.length s - 1))
                    else s
                  in
                  strip host
                in
                trimmed = domain
                ||
                let n = String.length trimmed and m = String.length domain in
                n > m
                && String.sub trimmed (n - m) m = domain
                && trimmed.[n - m - 1] = '.')
              [
                "openai.com";
                "openai.org";
                "openai-staging.com";
                "chatgpt.com";
                "chatgpt-staging.com";
              ]
          in
          if not openai_owned then Other
          else
            let supported_host =
              List.mem host supported_openai_hosts
              || is_allowed_chatgpt_host host
            in
            if
              supported_host && url.scheme = "https"
              && port_or_known_default url = Some 443
              && url.username = "" && url.password = None
            then Supported
            else Unsupported)

let is_openai_api_url destination =
  classify_openai_api_url destination = Supported

(* ---------- cookie jar (reqwest Jar semantics used here) ---------- *)

type cookie = {
  cookie_name : string;
  cookie_value : string;
  cookie_domain : string;
  cookie_host_only : bool;
  cookie_path : string;
  cookie_secure : bool;
  cookie_expires_at : float option; (* epoch seconds *)
  cookie_creation : int;
}

type cookie_jar = { mutable jar_cookies : cookie list; mutable jar_seq : int }

let cookie_jar_create () = { jar_cookies = []; jar_seq = 0 }

(* RFC 6265 default-path *)
let default_cookie_path path =
  if path = "" || path.[0] <> '/' then "/"
  else
    match String.rindex_opt path '/' with
    | Some 0 -> "/"
    | Some i -> String.sub path 0 i
    | None -> "/"

let path_matches request_path cookie_path =
  request_path = cookie_path
  || (starts_with cookie_path request_path
      && (ends_with "/" cookie_path
          || (String.length request_path > String.length cookie_path
              && request_path.[String.length cookie_path] = '/')))

let domain_matches host cookie =
  if cookie.cookie_host_only then host = cookie.cookie_domain
  else
    host = cookie.cookie_domain
    || ends_with ("." ^ cookie.cookie_domain) host

(* Max-Age wins over Expires; a non-positive Max-Age expires
   immediately.  Expires parsing accepts the IMF-fixdate shape
   the jar sees in practice. *)
let parse_cookie_expires value =
  let months =
    [
      ("Jan", 1); ("Feb", 2); ("Mar", 3); ("Apr", 4); ("May", 5);
      ("Jun", 6); ("Jul", 7); ("Aug", 8); ("Sep", 9); ("Oct", 10);
      ("Nov", 11); ("Dec", 12);
    ]
  in
  let fields =
    List.filter (fun f -> f <> "") (String.split_on_char ' ' (trim_ascii value))
  in
  match fields with
  | [ _weekday; day; month; year; time; _zone ] -> (
      match
        ( int_of_string_opt day,
          List.assoc_opt month months,
          int_of_string_opt year,
          String.split_on_char ':' time )
      with
      | Some d, Some m, Some y, [ hh; mm; ss ] -> (
          match
            (int_of_string_opt hh, int_of_string_opt mm, int_of_string_opt ss)
          with
          | Some h, Some mi, Some sec ->
              let days =
                Codex_encoding_utilities.days_from_civil y m d
              in
              Some
                (float_of_int days *. 86400.0
                +. float_of_int ((h * 3600) + (mi * 60) + sec))
          | _ -> None)
      | _ -> None)
  | _ -> None

let jar_set_cookie jar ~now url header =
  match url.host_str with
  | None -> ()
  | Some host -> (
      let segments = String.split_on_char ';' header in
      match segments with
      | [] -> ()
      | first :: attrs -> (
          match split_once first '=' with
          | None -> ()
          | Some (raw_name, raw_value) ->
              let name = trim_ascii raw_name in
              let value = trim_ascii raw_value in
              if name = "" then ()
              else
                let domain = ref host in
                let host_only = ref true in
                let path = ref (default_cookie_path url.path) in
                let secure = ref false in
                let max_age = ref None in
                let expires = ref None in
                let domain_ok = ref true in
                List.iter
                  (fun attr ->
                    let attr = trim_ascii attr in
                    let key, attr_value =
                      match split_once attr '=' with
                      | Some (k, v) -> (String.lowercase_ascii (trim_ascii k), trim_ascii v)
                      | None -> (String.lowercase_ascii attr, "")
                    in
                    match key with
                    | "domain" ->
                        let d =
                          let d = String.lowercase_ascii attr_value in
                          if starts_with "." d then
                            String.sub d 1 (String.length d - 1)
                          else d
                        in
                        if d = "" || not (host = d || ends_with ("." ^ d) host)
                        then domain_ok := false
                        else begin
                          domain := d;
                          host_only := false
                        end
                    | "path" ->
                        if attr_value <> "" && attr_value.[0] = '/' then
                          path := attr_value
                    | "secure" -> secure := true
                    | "max-age" -> (
                        match int_of_string_opt attr_value with
                        | Some n -> max_age := Some n
                        | None -> ())
                    | "expires" -> expires := parse_cookie_expires attr_value
                    | _ -> ())
                  attrs;
                if not !domain_ok then ()
                else
                  let expires_at =
                    match !max_age with
                    | Some n -> Some (now +. float_of_int n)
                    | None -> !expires
                  in
                  jar.jar_cookies <-
                    List.filter
                      (fun c ->
                        not
                          (c.cookie_name = name
                          && c.cookie_domain = !domain
                          && c.cookie_path = !path))
                      jar.jar_cookies;
                  let expired =
                    match expires_at with
                    | Some t -> t <= now
                    | None -> false
                  in
                  if not expired then begin
                    jar.jar_seq <- jar.jar_seq + 1;
                    jar.jar_cookies <-
                      jar.jar_cookies
                      @ [
                          {
                            cookie_name = name;
                            cookie_value = value;
                            cookie_domain = !domain;
                            cookie_host_only = !host_only;
                            cookie_path = !path;
                            cookie_secure = !secure;
                            cookie_expires_at = expires_at;
                            cookie_creation = jar.jar_seq;
                          };
                        ]
                  end))

let jar_cookies jar ~now url =
  match url.host_str with
  | None -> None
  | Some host ->
      jar.jar_cookies <-
        List.filter
          (fun c ->
            match c.cookie_expires_at with
            | Some t -> t > now
            | None -> true)
          jar.jar_cookies;
      let matching =
        List.filter
          (fun c ->
            domain_matches host c
            && path_matches url.path c.cookie_path
            && ((not c.cookie_secure) || url.scheme = "https"))
          jar.jar_cookies
      in
      (* longer paths first, then earlier creation (RFC 6265) *)
      let matching =
        List.sort
          (fun a b ->
            let by_path =
              compare (String.length b.cookie_path)
                (String.length a.cookie_path)
            in
            if by_path <> 0 then by_path
            else compare a.cookie_creation b.cookie_creation)
          matching
      in
      (match matching with
      | [] -> None
      | _ ->
          Some
            (String.concat "; "
               (List.map
                  (fun c -> c.cookie_name ^ "=" ^ c.cookie_value)
                  matching)))

(* ---------- chatgpt_cloudflare_cookies.rs ---------- *)

let is_chatgpt_cookie_url url =
  url.scheme = "https"
  &&
  match url.host_str with
  | Some host -> is_allowed_chatgpt_host host
  | None -> false

let chatgpt_cookie_url uri =
  match parse_url uri with
  | None -> None
  | Some url ->
      let url =
        if url.scheme = "wss" then { url with scheme = "https" } else url
      in
      if is_chatgpt_cookie_url url then Some url else None

let set_cookie_name header =
  match split_once header '=' with
  | None -> None
  | Some (name, _) ->
      let name = trim_ascii name in
      if name = "" then None else Some name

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

let is_allowed_cloudflare_set_cookie_header header =
  match set_cookie_name header with
  | Some name -> is_allowed_cloudflare_cookie_name name
  | None -> false

let only_cloudflare_cookies header =
  let cookies =
    List.filter_map
      (fun cookie ->
        let cookie = trim_ascii cookie in
        match split_once cookie '=' with
        | None -> None
        | Some (name, _) ->
            if is_allowed_cloudflare_cookie_name (trim_ascii name) then
              Some cookie
            else None)
      (String.split_on_char ';' header)
  in
  match cookies with [] -> None | _ -> Some (String.concat "; " cookies)

type cloudflare_cookie_store = { store_jar : cookie_jar }

let cloudflare_store_create () = { store_jar = cookie_jar_create () }

let cloudflare_store_set_cookies store ~now url headers =
  if is_chatgpt_cookie_url url then
    List.iter
      (fun header ->
        if is_allowed_cloudflare_set_cookie_header header then
          jar_set_cookie store.store_jar ~now url header)
      headers

let cloudflare_store_cookies store ~now url =
  if is_chatgpt_cookie_url url then
    match jar_cookies store.store_jar ~now url with
    | Some header -> only_cloudflare_cookies header
    | None -> None
  else None

type header_value = { header_text : string; header_sensitive : bool }

type chatgpt_cookie_store = {
  cloudflare : cloudflare_cookie_store;
  configured : header_value list;
}

let chatgpt_cookie_store_cookies store ~now url =
  if not (is_chatgpt_cookie_url url) then
    match cloudflare_store_cookies store.cloudflare ~now url with
    | Some text -> Some { header_text = text; header_sensitive = false }
    | None -> None
  else
    let cloudflare = cloudflare_store_cookies store.cloudflare ~now url in
    let sensitive =
      List.exists (fun c -> c.header_sensitive) store.configured
    in
    let parts =
      (match cloudflare with Some text -> [ text ] | None -> [])
      @ List.map (fun c -> c.header_text) store.configured
    in
    match parts with
    | [] -> None
    | _ ->
        Some
          {
            header_text = String.concat "; " parts;
            header_sensitive = sensitive;
          }

let chatgpt_cookie_store_set_cookies store ~now url headers =
  cloudflare_store_set_cookies store.cloudflare ~now url headers

(* HttpClientFactory arms over an explicit store selection:
   [store] is the factory-scoped store when configured cookies
   exist, otherwise the shared cloudflare store. *)
let factory_chatgpt_cookie_header ~now ~store ~shared uri =
  match chatgpt_cookie_url uri with
  | None -> None
  | Some url -> (
      let cookies =
        match store with
        | Some store -> chatgpt_cookie_store_cookies store ~now url
        | None -> (
            match cloudflare_store_cookies shared ~now url with
            | Some text ->
                Some { header_text = text; header_sensitive = false }
            | None -> None)
      in
      match cookies with
      | Some value -> Some { value with header_sensitive = true }
      | None -> None)

let factory_store_chatgpt_response_cookies ~now ~shared uri headers =
  match chatgpt_cookie_url uri with
  | Some url -> cloudflare_store_set_cookies shared ~now url headers
  | None -> ()

(* ---------- chatgpt_routing_affinity.rs ---------- *)

let routing_cookie_names = [ "__oailb"; "__cflb" ]
let routing_cookie_max_bytes = 8192

type routing_affinity = {
  affinity_url : parsed_url;
  affinity_jar : cookie_jar;
  affinity_id : int;
}

let affinity_seq = ref 0

let routing_affinity_debug _affinity = "ChatGptRoutingAffinity { .. }"

(* Equality identifies the captured connection (Arc identity),
   independently of cookie expiry. *)
let routing_affinity_eq a b = a.affinity_id = b.affinity_id

let routing_affinity_from_response ~now uri headers =
  match chatgpt_cookie_url uri with
  | None -> None
  | Some url ->
      let set_cookies =
        List.filter_map
          (fun (name, value) ->
            if header_name_eq name "set-cookie" then Some value else None)
          headers
      in
      let rec collect names acc =
        match names with
        | [] -> Some (List.rev acc)
        | name :: rest ->
            let matches =
              List.filter
                (fun header ->
                  match split_once header '=' with
                  | Some (cookie_name, _) -> trim_ascii cookie_name = name
                  | None -> false)
                set_cookies
            in
            (match matches with
            | [] -> collect rest acc
            | [ cookie ] ->
                if String.length cookie > routing_cookie_max_bytes then None
                else collect rest (cookie :: acc)
            | _ :: _ :: _ -> None)
      in
      (match collect routing_cookie_names [] with
      | None -> None
      | Some cookies ->
          let jar = cookie_jar_create () in
          List.iter (jar_set_cookie jar ~now url) cookies;
          (match jar_cookies jar ~now url with
          | None -> None
          | Some _ ->
              incr affinity_seq;
              Some
                {
                  affinity_url = url;
                  affinity_jar = jar;
                  affinity_id = !affinity_seq;
                }))

let routing_affinity_cookie_header ~now affinity uri =
  match chatgpt_cookie_url uri with
  | None -> None
  | Some url ->
      if
        origin_of_url url <> origin_of_url affinity.affinity_url
        || url.path <> affinity.affinity_url.path
      then None
      else
        match jar_cookies affinity.affinity_jar ~now url with
        | Some text -> Some { header_text = text; header_sensitive = true }
        | None -> None

let routing_affinity_merge_cookie_header ~now affinity uri existing =
  match routing_affinity_cookie_header ~now affinity uri with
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
                match split_once part '=' with
                | Some (name, _) ->
                    not (List.mem (trim_ascii name) routing_cookie_names)
                | None -> true)
              (List.map trim_ascii (String.split_on_char ';' value.header_text))
      in
      Some
        {
          header_text = String.concat "; " (parts @ [ pin.header_text ]);
          header_sensitive = true;
        }

(* ---------- request_draft.rs ---------- *)

type draft_body =
  | Draft_no_body
  | Draft_replayable of string
  | Draft_streaming of string (* wrap: exact length, no replay *)

type draft_request = {
  draft_meth : string;
  draft_url : parsed_url;
  draft_body : draft_body;
  draft_timeout_ms : int64 option;
  draft_version : string;
}

type header_update =
  | Replace_headers of (string * string) list
  | Append_header of string * string

type request_draft = {
  draft_request : draft_request;
  draft_headers : header_update list;
  draft_private_body : bool;
  draft_same_origin_redirects_only : bool;
}

(* From<reqwest::Request>: the request's headers move into a
   single leading Replace update; the request holds none. *)
let request_draft_from_request request headers =
  {
    draft_request = request;
    draft_headers = [ Replace_headers headers ];
    draft_private_body = false;
    draft_same_origin_redirects_only = false;
  }

let request_draft_new meth url =
  match parse_url url with
  | None -> Error "builder error: invalid URL"
  | Some parsed ->
      Ok
        (request_draft_from_request
           {
             draft_meth = meth;
             draft_url = parsed;
             draft_body = Draft_no_body;
             draft_timeout_ms = None;
             draft_version = "HTTP/1.1";
           }
           [])

let request_draft_extend_headers draft headers =
  { draft with draft_headers = draft.draft_headers @ [ Replace_headers headers ] }

(* Streaming preserves the exact length but prevents reqwest
   from replaying the body on redirects. *)
let prevent_body_redirects request =
  match request.draft_body with
  | Draft_replayable body ->
      { request with draft_body = Draft_streaming body }
  | Draft_no_body | Draft_streaming _ -> request

let draft_body_len = function
  | Draft_no_body -> None
  | Draft_replayable body | Draft_streaming body -> Some (String.length body)

let draft_body_replayable = function
  | Draft_replayable _ -> true
  | Draft_no_body | Draft_streaming _ -> false

(* HeaderMap insert replaces every existing value of the name;
   append keeps them.  Names compare case-insensitively and
   serialize lowercased. *)
let headers_insert headers (name, value) =
  let name = String.lowercase_ascii name in
  List.filter (fun (n, _) -> n <> name) headers @ [ (name, value) ]

let headers_append headers (name, value) =
  headers @ [ (String.lowercase_ascii name, value) ]

let base64_standard s =
  let alphabet =
    "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
  in
  let buf = Buffer.create ((String.length s + 2) / 3 * 4) in
  let n = String.length s in
  let rec go i =
    if i < n then begin
      let a = Char.code s.[i] in
      let b = if i + 1 < n then Char.code s.[i + 1] else 0 in
      let c = if i + 2 < n then Char.code s.[i + 2] else 0 in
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
  built_meth : string;
  built_url : parsed_url;
  built_headers : (string * string) list;
  built_body : draft_body;
  built_timeout_ms : int64 option;
  built_version : string;
}

(* build: reqwest owns URL authentication and header
   precedence.  Header operations replay in order over the
   builder seeded with method+URL; a URL username/password
   becomes a Basic Authorization header unless one is already
   present; body, timeout and version carry over from the
   draft request. *)
let request_draft_build draft =
  let headers =
    List.fold_left
      (fun acc update ->
        match update with
        | Replace_headers map -> List.fold_left headers_insert acc map
        | Append_header (name, value) -> headers_append acc (name, value))
      [] draft.draft_headers
  in
  let url = draft.draft_request.draft_url in
  let headers =
    if
      (url.username <> "" || url.password <> None)
      && not (List.exists (fun (n, _) -> n = "authorization") headers)
    then
      let credentials =
        url.username ^ ":" ^ Option.value url.password ~default:""
      in
      headers_append headers
        ("authorization", "Basic " ^ base64_standard credentials)
    else headers
  in
  {
    built_meth = draft.draft_request.draft_meth;
    built_url = url;
    built_headers = headers;
    built_body = draft.draft_request.draft_body;
    built_timeout_ms = draft.draft_request.draft_timeout_ms;
    built_version = draft.draft_request.draft_version;
  }

(* Cross-check surface against the production policy module:
   the two must agree on every destination the production
   parser accepts. *)
let production_agrees destination =
  match H.classify_openai_api_url destination with
  | H.Supported -> classify_openai_api_url destination = Supported
  | H.Unsupported -> classify_openai_api_url destination = Unsupported
  | H.Other -> classify_openai_api_url destination = Other
