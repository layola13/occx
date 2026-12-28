(* Credential broker destination, provider, replacement and JWT
   grant policy (sandbox side). Transcription only: no credential
   is read, no header is sent, no refresh runs. 12h hard rule to
   2026-12-24 07:36 CST.

   Upstream files (codex 52baeae) no earlier sandbox module
   named: network-proxy/src/credential_broker/destination.rs
   (195), providers.rs (215), providers/github.rs (171),
   providers/openai.rs (95), replacement.rs (155),
   file_routes.rs (192), context_text.rs (330),
   context_text/process_output.rs (178), configured.rs (611,
   bounds + environment-key + auth-method surfaces),
   registry.rs (473, builtin-shape + selection order surfaces),
   matching.rs (548, operational-path surface), jwt_grant.rs
   (241), jwt_presentation.rs (235). The live broker table,
   regex engine and refresh executor stay with the network-proxy
   track (OCCX-054/067); every pure decision they consult is
   pinned here. Credential values never enter this module:
   callers pass already-resolved strings exactly as upstream's
   trust boundary does, and dummy shaping takes its random
   filler from the caller (upstream draws it from rand).

   Reuse (copy-style; occx does not link ocaml_opencode_lib):
   normalize_host from Codex_domain_matcher,
   is_safe_for_authorization from
   Codex_network_proxy_request_policy, is_loopback_host /
   is_default_proxy_bypass_host from Codex_seccomp_domain_policy,
   sha256_hex from Codex_linux_helper_mounts. ococ checked: no
   credential-broker equivalent (sqrequest carries opencode
   transport semantics, CONTRACT section 6).
   Verbatim-copy registration: provider prefixes, env var names,
   host lists, bounds and error wordings below are copied 1:1
   from upstream; no secret value is copied. *)

(* ---- 0. shared helpers ---- *)

let starts_with ~prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let ends_with ~suffix s =
  String.length s >= String.length suffix
  && String.sub s (String.length s - String.length suffix)
       (String.length suffix)
     = suffix

let contains_sub s sub =
  let n = String.length s and m = String.length sub in
  if m = 0 then true
  else
    let rec go i =
      i + m <= n && (String.sub s i m = sub || go (i + 1))
    in
    go 0

let contains_char s c =
  let rec go i = i < String.length s && (s.[i] = c || go (i + 1)) in
  go 0

let trim s =
  let n = String.length s in
  let rec lo i =
    if i < n && (s.[i] = ' ' || s.[i] = '\t' || s.[i] = '\n'
                 || s.[i] = '\r')
    then lo (i + 1) else i
  in
  let rec hi i =
    if i > 0 && (s.[i - 1] = ' ' || s.[i - 1] = '\t'
                 || s.[i - 1] = '\n' || s.[i - 1] = '\r')
    then hi (i - 1) else i
  in
  let a = lo 0 and b = hi n in
  if b <= a then "" else String.sub s a (b - a)

let lower = String.lowercase_ascii

let split_once s sep =
  let n = String.length s and m = String.length sep in
  let rec go i =
    if i + m > n then None
    else if String.sub s i m = sep then
      Some (String.sub s 0 i, String.sub s (i + m) (n - i - m))
    else go (i + 1)
  in
  if m = 0 then None else go 0

let is_ascii_graphic c = c >= '!' && c <= '~'

(* base64 STANDARD + URL_SAFE_NO_PAD (base64 crate engines used
   by github.rs Basic translation and jwt_presentation.rs). *)
let b64_alphabet_std =
  "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

let b64_alphabet_url =
  "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_"

let b64_encode_with alphabet ~pad s =
  let n = String.length s in
  let buf = Buffer.create ((n + 2) / 3 * 4) in
  let rec go i =
    if i < n then begin
      let b0 = Char.code s.[i] in
      let b1 = if i + 1 < n then Char.code s.[i + 1] else 0 in
      let b2 = if i + 2 < n then Char.code s.[i + 2] else 0 in
      Buffer.add_char buf alphabet.[b0 lsr 2];
      Buffer.add_char buf alphabet.[((b0 land 3) lsl 4) lor (b1 lsr 4)];
      if i + 1 < n then
        Buffer.add_char buf
          alphabet.[((b1 land 15) lsl 2) lor (b2 lsr 6)]
      else if pad then Buffer.add_char buf '=';
      if i + 2 < n then Buffer.add_char buf alphabet.[b2 land 63]
      else if pad then Buffer.add_char buf '=';
      go (i + 3)
    end
  in
  go 0;
  Buffer.contents buf

let b64_encode_standard s = b64_encode_with b64_alphabet_std ~pad:true s
let b64_encode_url_no_pad s = b64_encode_with b64_alphabet_url ~pad:false s

let b64_decode_with alphabet ~pad_required s =
  let value_of c =
    let rec go i =
      if i >= 64 then None
      else if alphabet.[i] = c then Some i
      else go (i + 1)
    in
    go 0
  in
  let n = String.length s in
  let body =
    if pad_required then s
    else s
  in
  let stripped =
    let rec hi i = if i > 0 && body.[i - 1] = '=' then hi (i - 1) else i in
    String.sub body 0 (hi n)
  in
  let m = String.length stripped in
  if m mod 4 = 1 then None
  else if pad_required && n mod 4 <> 0 then None
  else begin
    let buf = Buffer.create (m * 3 / 4 + 3) in
    let rec go i acc bits =
      (* base64 crate engines reject nonzero trailing bits in
         the final partial quantum (round 75: signature "YR"
         decoded as happily as "YQ" before) *)
      if i >= m then
        if acc = 0 then Some (Buffer.contents buf) else None
      else
        match value_of stripped.[i] with
        | None -> None
        | Some v ->
            let acc = (acc lsl 6) lor v and bits = bits + 6 in
            if bits >= 8 then begin
              let bits = bits - 8 in
              Buffer.add_char buf (Char.chr ((acc lsr bits) land 255));
              go (i + 1) (acc land ((1 lsl bits) - 1)) bits
            end else go (i + 1) acc bits
    in
    go 0 0 0
  end

let b64_decode_standard s =
  b64_decode_with b64_alphabet_std ~pad_required:true s

let b64_decode_url_no_pad s =
  if contains_char s '=' then None
  else b64_decode_with b64_alphabet_url ~pad_required:false s

(* ---- 1. credential_broker/destination.rs ---- *)

type destination_scheme = Destination_http | Destination_https

let destination_scheme_as_str = function
  | Destination_http -> "http"
  | Destination_https -> "https"

let destination_scheme_default_port = function
  | Destination_http -> 80
  | Destination_https -> 443

type credential_destination = {
  dest_scheme : destination_scheme;
  dest_host : string;
  dest_wildcard : bool;
  dest_port : int;
  dest_path_prefix : string;
}

(* Authority parsing is the WHATWG url-crate shape in
   Codex_credential_destination_url_semantics (round 76: the
   hand split here accepted invalid ports as the default,
   kept forbidden host characters, and never percent-decoded,
   punycoded, IPv4-canonicalized or dot-segment-normalized). *)
let parse_credential_destination value =
  let value =
    Codex_credential_destination_url_semantics
    .trim_unicode_whitespace value
  in
  let explicit_scheme, authority =
    match split_once value "://" with
    | Some (scheme, rest) -> (Some scheme, rest)
    | None -> (None, value)
  in
  let wildcard, authority =
    if starts_with ~prefix:"*." authority then
      (true, String.sub authority 2 (String.length authority - 2))
    else (false, authority)
  in
  let authority =
    if wildcard then "wildcard." ^ authority else authority
  in
  match
    Codex_credential_destination_url_semantics.parse_https_authority
      authority
  with
  | Error _ as e -> e
  | Ok url ->
      if
        (not url.username_empty) || url.has_password || url.has_query
        || url.has_fragment
      then
        Error
          "credential destination cannot include user information, a \
           query, or a fragment"
      else
        let host_result =
          if wildcard then
            if starts_with ~prefix:"wildcard." url.host then
              Ok
                (String.sub url.host 9 (String.length url.host - 9))
            else Error "credential destination has an invalid wildcard"
          else Ok url.host
        in
        (match host_result with
         | Error _ as e -> e
         | Ok raw_host ->
             let host = Codex_domain_matcher.normalize_host raw_host in
             if
               host = "" || contains_char host '*'
               || contains_char host '/'
             then
               Error
                 "credential destination must have an exact hostname \
                  or scoped wildcard"
             else
               let loopback =
                 (not wildcard)
                 && Codex_seccomp_domain_policy.is_loopback_host host
               in
               let scheme_result =
                 match explicit_scheme with
                 | None ->
                     Ok
                       (if loopback then Destination_http
                        else Destination_https)
                 | Some scheme when lower scheme = "https" ->
                     Ok Destination_https
                 | Some scheme when lower scheme = "http" && loopback ->
                     Ok Destination_http
                 | Some _ ->
                     Error
                       "credential destination must use HTTPS unless \
                        it targets loopback over HTTP"
               in
               (match scheme_result with
                | Error _ as e -> e
                | Ok scheme ->
                    (* HTTPS parsing drops an explicit :443 and the
                       HTTP reparse drops :80; either way the
                       surviving explicit port or the scheme
                       default is the destination port. *)
                    Ok
                      {
                        dest_scheme = scheme;
                        dest_host = host;
                        dest_wildcard = wildcard;
                        dest_port =
                          (match url.port with
                           | Some p -> p
                           | None ->
                               destination_scheme_default_port scheme);
                        dest_path_prefix = url.path;
                      }))

(* parse_file_route: exact HTTPS origins + optional path prefix,
   2048-byte bound, no wildcard/percent/userinfo/query/fragment/
   backslash/control/whitespace, raw path must equal the parsed
   path prefix and be authorization-safe. *)
let parse_credential_file_route value =
  if String.length value > 2048 then
    Error "credential file route exceeds size limit"
  else if not (starts_with ~prefix:"https://" value) then
    Error "credential file routes require HTTPS"
  else
    let authority_and_path =
      String.sub value 8 (String.length value - 8)
    in
    let authority =
      match String.index_opt authority_and_path '/' with
      | None -> authority_and_path
      | Some i -> String.sub authority_and_path 0 i
    in
    let bad_char c =
      c = '*' || c = '%' || c = '@'
    in
    let any_bad s =
      let rec go i =
        i < String.length s
        && (bad_char s.[i] || go (i + 1))
      in
      go 0
    in
    (* Rust char::is_control / is_whitespace are Unicode-wide:
       a NBSP or NEL in the route is invalid upstream (round
       76; the byte scan here only saw ASCII). *)
    let any_control_or_space =
      Codex_credential_destination_url_semantics
      .contains_unicode_whitespace_or_control
    in
    if
      authority = "" || any_bad authority
      || contains_char authority_and_path '?'
      || contains_char authority_and_path '#'
      || contains_char authority_and_path '\\'
      || any_control_or_space authority_and_path
    then Error "invalid credential file route"
    else
      match parse_credential_destination value with
      | Error _ -> Error "invalid credential file route"
      | Ok route ->
          let raw_path =
            if starts_with ~prefix:authority authority_and_path then
              String.sub authority_and_path (String.length authority)
                (String.length authority_and_path
                 - String.length authority)
            else ""
          in
          if
            (raw_path = "" || raw_path = route.dest_path_prefix)
            && Codex_network_proxy_request_policy
                 .is_safe_for_authorization raw_path
          then Ok route
          else Error "ambiguous credential file route path"

let destination_is_wildcard dest = dest.dest_wildcard

let destination_bypasses_proxy_with_local_binding dest =
  ((not dest.dest_wildcard)
   || Codex_domain_matcher.parse_ip_addr dest.dest_host = None)
  && Codex_seccomp_domain_policy.is_default_proxy_bypass_host
       dest.dest_host

let destination_matches_hostname dest host =
  if dest.dest_wildcard then
    ends_with ~suffix:dest.dest_host host
    && String.length host > String.length dest.dest_host
    && host.[String.length host - String.length dest.dest_host - 1]
       = '.'
  else host = dest.dest_host

let destination_matches_host dest host port =
  dest.dest_port = port && destination_matches_hostname dest host

let destination_requires_mitm dest host port =
  dest.dest_scheme = Destination_https
  && destination_matches_host dest host port

let destination_requires_http_interception dest host port =
  dest.dest_scheme = Destination_http
  && destination_matches_host dest host port

type request_url = {
  req_scheme : string;
  req_port : int option;
  req_path : string;
}

let destination_matches_request dest host request =
  match request with
  | None -> false
  | Some req ->
      req.req_scheme = destination_scheme_as_str dest.dest_scheme
      && destination_matches_host dest host
           (match req.req_port with
            | Some p -> p
            | None ->
                destination_scheme_default_port dest.dest_scheme)
      && Codex_network_proxy_request_policy.is_safe_for_authorization
           req.req_path
      && (dest.dest_path_prefix = "/"
          || req.req_path = dest.dest_path_prefix
          || (starts_with ~prefix:dest.dest_path_prefix req.req_path
              && (ends_with ~suffix:"/" dest.dest_path_prefix
                  || (String.length req.req_path
                      > String.length dest.dest_path_prefix
                      && req.req_path
                           .[String.length dest.dest_path_prefix]
                         = '/'))))

(* ---- 2. credential_broker/providers.rs ---- *)

type credential_host_binding =
  | Exact_host of string
  | Exact_hosts of string list
  | Host_pattern of string list * string list
  | Configured_hosts of credential_destination list

let binding_bypasses_proxy_with_local_binding = function
  | Exact_host host ->
      Codex_seccomp_domain_policy.is_default_proxy_bypass_host host
  | Exact_hosts hosts | Host_pattern (hosts, _) ->
      List.exists
        Codex_seccomp_domain_policy.is_default_proxy_bypass_host hosts
  | Configured_hosts destinations ->
      List.exists destination_bypasses_proxy_with_local_binding
        destinations

let binding_matches_host binding host port =
  match binding with
  | Exact_host expected -> host = expected
  | Exact_hosts expected -> List.mem host expected
  | Host_pattern (exact_hosts, suffixes) ->
      List.mem host exact_hosts
      || List.exists (fun suffix -> ends_with ~suffix host) suffixes
  | Configured_hosts destinations ->
      List.exists
        (fun dest -> destination_matches_host dest host port)
        destinations

(* Hooks apply regardless of destination port/path. *)
let binding_matches_hostname binding host =
  match binding with
  | Configured_hosts destinations ->
      List.exists
        (fun dest -> destination_matches_hostname dest host)
        destinations
  | Exact_host _ | Exact_hosts _ | Host_pattern _ ->
      binding_matches_host binding host 443

let binding_requires_mitm binding host port =
  match binding with
  | Configured_hosts destinations ->
      List.exists
        (fun dest -> destination_requires_mitm dest host port)
        destinations
  | Exact_host _ | Exact_hosts _ | Host_pattern _ ->
      binding_matches_host binding host port

let binding_matches_request binding host request =
  match binding with
  | Configured_hosts destinations ->
      List.exists
        (fun dest -> destination_matches_request dest host request)
        destinations
  | Exact_host _ | Exact_hosts _ | Host_pattern _ ->
      (match request with
       | None -> true
       | Some req -> req.req_scheme = "https")
      && binding_matches_host binding host
           (match request with
            | Some { req_port = Some p; _ } -> p
            | _ -> 443)

type credential_provider = {
  provider_name : string;
  context_env_vars : string list;
  credential_prefixes : string list;
  ignored_credential_prefixes : string list;
  credential_watermark : string option;
  minimum_credential_len : int;
  source_env_vars : string list list;
  source_binding_env_vars : string list list;
  reset_on_configuration_change : bool;
}

(* providers/github.rs PROVIDER table, verbatim. *)
let github_provider =
  {
    provider_name = "github";
    context_env_vars = [ "GH_HOST" ];
    credential_prefixes =
      [ "github_pat_"; "ghp_"; "gho_"; "ghu_"; "ghs_"; "ghr_" ];
    ignored_credential_prefixes = [];
    credential_watermark = None;
    minimum_credential_len = 40;
    source_env_vars =
      [
        [ "GH_TOKEN"; "GITHUB_TOKEN" ];
        [ "GH_ENTERPRISE_TOKEN"; "GITHUB_ENTERPRISE_TOKEN" ];
      ];
    source_binding_env_vars = [ []; [ "GH_HOST" ] ];
    reset_on_configuration_change = false;
  }

let github_cloud_hosts =
  [ "api.github.com"; "github.com"; "uploads.github.com" ]

let github_cloud_host_suffixes = [ ".ghe.com" ]

let github_cloud_host host =
  List.mem host github_cloud_hosts
  || List.exists
       (fun suffix -> ends_with ~suffix host)
       github_cloud_host_suffixes

let github_cloud_binding =
  Host_pattern (github_cloud_hosts, github_cloud_host_suffixes)

(* providers/openai.rs PROVIDER table, verbatim. *)
let openai_provider =
  {
    provider_name = "openai";
    context_env_vars = [ "OPENAI_BASE_URL" ];
    credential_prefixes =
      [ "sk-proj-"; "sk-svcacct-"; "sk-admin-"; "sk-" ];
    ignored_credential_prefixes = [ "sk-ant-"; "sk-or-" ];
    credential_watermark = Some "T3BlbkFJ";
    minimum_credential_len = 51;
    source_env_vars = [ [ "OPENAI_API_KEY" ] ];
    source_binding_env_vars = [ [ "OPENAI_BASE_URL" ] ];
    reset_on_configuration_change = true;
  }

let openai_api_host = "api.openai.com"

(* CREDENTIAL_PROVIDERS order: github, then openai. *)
let credential_providers = [ github_provider; openai_provider ]

let credential_env_keys =
  List.concat_map
    (fun provider -> List.concat provider.source_env_vars)
    credential_providers

let env_key_matches brokered key =
  brokered = key || lower brokered = lower key

let credential_context_env_keys brokered_keys =
  credential_providers
  |> List.filter (fun provider ->
         List.exists
           (fun env_vars ->
             List.exists
               (fun key ->
                 List.exists
                   (fun brokered -> env_key_matches brokered key)
                   brokered_keys)
               env_vars)
           provider.source_env_vars)
  |> List.concat_map (fun provider -> provider.context_env_vars)

let credential_binding_env_keys brokered_keys =
  credential_providers
  |> List.concat_map (fun provider ->
         List.combine provider.source_env_vars
           provider.source_binding_env_vars)
  |> List.filter (fun (env_vars, _) ->
         List.exists
           (fun key ->
             List.exists
               (fun brokered -> env_key_matches brokered key)
               brokered_keys)
           env_vars)
  |> List.concat_map snd

(* shaped_dummy_value: "{prefix}masked" + alphanumerics, target
   max(real, minimum, marker+22) -- over 128 bits after marker.
   Filler is caller-supplied (upstream: rand over
   DUMMY_ALPHANUMERIC); shape is pinned, randomness is not. *)
let dummy_alphanumeric =
  "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789"

let shaped_dummy_target_len ~real_len ~prefix ~minimum_len =
  max real_len (max minimum_len (String.length prefix + 6 + 22))

let shaped_dummy_value ~real_value ~prefix ~minimum_len ~filler =
  let marker = prefix ^ "masked" in
  let target =
    shaped_dummy_target_len ~real_len:(String.length real_value)
      ~prefix ~minimum_len
  in
  let need = target - String.length marker in
  let rec take i acc =
    if i >= need then acc
    else
      let c =
        if String.length filler = 0 then 'A'
        else filler.[i mod String.length filler]
      in
      take (i + 1) (acc ^ String.make 1 c)
  in
  marker ^ take 0 ""

let github_token_prefix value =
  match
    List.find_opt
      (fun prefix -> starts_with ~prefix value)
      github_provider.credential_prefixes
  with
  | Some prefix -> prefix
  | None -> "ghp_"

let openai_api_key_prefix value =
  match
    List.find_opt
      (fun prefix -> starts_with ~prefix value)
      openai_provider.credential_prefixes
  with
  | Some prefix -> prefix
  | None -> "sk-"

(* github_host_hint: GH_HOST must be a bare authority; optional
   :port must parse as u16; result normalized. *)
let github_host_hint value =
  let value = trim value in
  if
    value = ""
    || List.exists (contains_char value) [ '/'; '\\'; '@'; '?'; '#'; '*' ]
  then None
  else
    let host_part, port_part =
      if starts_with ~prefix:"[" value then
        match String.index_opt value ']' with
        | Some j ->
            ( String.sub value 1 (j - 1),
              String.sub value (j + 1) (String.length value - j - 1) )
        | None -> (value, "")
      else
        match split_once value ":" with
        | Some (h, p) -> (h, ":" ^ p)
        | None -> (value, "")
    in
    let port_ok =
      port_part = ""
      || (starts_with ~prefix:":" port_part
          &&
          match
            int_of_string_opt
              (String.sub port_part 1 (String.length port_part - 1))
          with
          | Some p -> p >= 0 && p <= 65535
          | None -> false)
    in
    if not port_ok then None
    else
      let host = Codex_domain_matcher.normalize_host host_part in
      if host = "" then None else Some host

let github_enterprise_binding env_host =
  match env_host with
  | Some value ->
      (match github_host_hint value with
       | Some host when not (github_cloud_host host) ->
           Some (Exact_host host)
       | _ -> None)
  | None -> None

let github_enterprise_invalidates env_host =
  match env_host with
  | None -> false
  | Some value ->
      (match github_host_hint value with
       | None -> true
       | Some host -> github_cloud_host host)

(* openai host_binding: api.openai.com first, then configured /
   trusted OPENAI_BASE_URL hosts, deduplicated in order. *)
let openai_host_binding ~configured_host ~trusted_base_url_host =
  let hosts = ref [ openai_api_host ] in
  List.iter
    (fun host ->
      if not (List.mem host !hosts) then hosts := !hosts @ [ host ])
    (List.filter_map
       (fun x -> x)
       [ configured_host; trusted_base_url_host ]);
  match !hosts with
  | [ host ] -> Exact_host host
  | hosts -> Exact_hosts hosts

(* Header translation. Header values must be visible ASCII
   (HeaderValue::from_str); invalid replacement yields None. *)
let header_value_valid value =
  let rec go i =
    i >= String.length value
    || ((value.[i] = '\t' || (value.[i] >= ' ' && value.[i] <= '~'))
        && go (i + 1))
  in
  go 0

let bearer_header_value value =
  let header = "Bearer " ^ value in
  if header_value_valid header then Some header else None

let openai_translate_request_header ~authorization ~expected ~replacement =
  match authorization with
  | Some header when contains_sub header expected ->
      bearer_header_value replacement
  | _ -> None

(* github translate_request_header: Basic (whole value, or
   username/password field), Bearer and Token schemes; scheme
   spelling is preserved. *)
let github_translate_request_header ~authorization ~expected ~replacement =
  match authorization with
  | None -> None
  | Some header ->
      (match split_once header " " with
       | None -> None
       | Some (scheme, raw_value) ->
           let value = trim raw_value in
           if lower scheme = "basic" then
             match b64_decode_standard value with
             | None -> None
             | Some decoded ->
                 let translated =
                   if decoded = expected then Some replacement
                   else
                     match String.index_opt decoded ':' with
                     | None -> None
                     | Some sep ->
                         let username = String.sub decoded 0 sep in
                         let password =
                           String.sub decoded (sep + 1)
                             (String.length decoded - sep - 1)
                         in
                         if username <> expected && password <> expected
                         then None
                         else
                           Some
                             ((if username = expected then replacement
                               else username)
                              ^ ":"
                              ^ if password = expected then replacement
                                else password)
                 in
                 (match translated with
                  | None -> None
                  | Some text ->
                      let header =
                        scheme ^ " " ^ b64_encode_standard text
                      in
                      if header_value_valid header then Some header
                      else None)
           else if
             (lower scheme = "bearer" || lower scheme = "token")
             && value = expected
           then
             let header = scheme ^ " " ^ replacement in
             if header_value_valid header then Some header else None
           else None)

(* translate_standard_request_header delegates to github. *)
let translate_standard_request_header = github_translate_request_header

(* ---- 3. credential_broker/replacement.rs ---- *)

type replacement_span = {
  span_start : int;
  span_end : int;
  span_value : string;
  span_dummy : string option;
}

let replacements_masked text spans =
  let masked = Bytes.of_string text in
  List.iter
    (fun span ->
      for i = span.span_start to span.span_end - 1 do
        if i >= 0 && i < Bytes.length masked then
          Bytes.set masked i '\000'
      done)
    spans;
  Bytes.to_string masked

(* render: longest spans win overlaps, then left-to-right
   splice; returns output plus (dummy, new range) pairs whose
   range is not a natural value-match range (generated aliases
   upstream records by digest). *)
let replacements_render text spans ~natural_ranges =
  if spans = [] then (text, false, [])
  else
    let by_length =
      List.sort
        (fun a b ->
          compare (b.span_end - b.span_start)
            (a.span_end - a.span_start))
        spans
    in
    let selected =
      List.fold_left
        (fun acc span ->
          if
            List.exists
              (fun kept ->
                kept.span_start < span.span_end
                && span.span_start < kept.span_end)
              acc
          then acc
          else span :: acc)
        [] by_length
    in
    let selected =
      List.sort (fun a b -> compare a.span_start b.span_start) selected
    in
    let buf = Buffer.create (String.length text) in
    let previous = ref 0 in
    let dummies = ref [] in
    List.iter
      (fun span ->
        Buffer.add_string buf
          (String.sub text !previous (span.span_start - !previous));
        let start = Buffer.length buf in
        Buffer.add_string buf span.span_value;
        (match span.span_dummy with
         | Some dummy ->
             dummies := (dummy, start, Buffer.length buf) :: !dummies
         | None -> ());
        previous := span.span_end)
      selected;
    Buffer.add_string buf
      (String.sub text !previous (String.length text - !previous));
    let output = Buffer.contents buf in
    let generated =
      List.filter
        (fun (dummy, start, stop) ->
          not (List.mem (start, stop) (natural_ranges output dummy)))
        (List.rev !dummies)
    in
    (output, true, generated)

type generated_alias = {
  alias_digest_hex : string;
  alias_len : int;
  alias_range_start : int;
  alias_range_end : int;
}

let generated_alias_of_output output range_start range_end =
  {
    alias_digest_hex = Codex_linux_helper_mounts.sha256_hex output;
    alias_len = String.length output;
    alias_range_start = range_start;
    alias_range_end = range_end;
  }

(* generated_dummy_ranges: a dummy occurrence counts only when
   some recorded alias context hashes to its digest. *)
let generated_dummy_ranges ~dummy_value ~aliases text =
  let n = String.length text and m = String.length dummy_value in
  (* upstream scans char_indices and slices with text.get, so
     an occurrence or an alias context that starts or ends
     inside a UTF-8 sequence never counts (round 76). *)
  let is_char_boundary i =
    i = 0 || i = n || Char.code text.[i] land 0xC0 <> 0x80
  in
  let rec occurrences i acc =
    if i + m > n then List.rev acc
    else if is_char_boundary i && String.sub text i m = dummy_value
    then occurrences (i + 1) (i :: acc)
    else occurrences (i + 1) acc
  in
  if m = 0 then []
  else
    List.filter_map
      (fun start ->
        let confirmed =
          List.exists
            (fun alias ->
              let offset = start - alias.alias_range_start in
              offset >= 0
              && offset + alias.alias_len <= n
              && is_char_boundary offset
              && is_char_boundary (offset + alias.alias_len)
              && Codex_linux_helper_mounts.sha256_hex
                   (String.sub text offset alias.alias_len)
                 = alias.alias_digest_hex)
            aliases
        in
        if confirmed then Some (start, start + m) else None)
      (occurrences 0 [])

(* replace_child_env_dummies decision: each credential's dummy
   maps to its replacement; the replacement's own record (if
   any) becomes the generated-alias owner. *)
let child_env_replacement_plan ~credentials ~replacements =
  List.map
    (fun dummy ->
      let replacement =
        match List.assoc_opt dummy replacements with
        | Some value -> value
        | None -> dummy
      in
      let target =
        if List.mem replacement credentials then Some replacement
        else None
      in
      (dummy, replacement, target))
    credentials

(* ---- 4. credential_broker/file_routes.rs bounds ---- *)

let max_credential_file_routes = 64
let max_credential_file_route_bytes = 16 * 1024
let max_credential_files_per_command = 64

let credential_file_routes_admissible routes ~allow_local_binding =
  if List.length routes > max_credential_file_routes then
    Error "too many credential file routes"
  else if
    List.fold_left (fun acc route -> acc + String.length route) 0 routes
    > max_credential_file_route_bytes
  then Error "credential file routes exceed size limit"
  else
    let parsed =
      List.fold_left
        (fun acc route ->
          match acc with
          | Error _ as e -> e
          | Ok list ->
              (match parse_credential_file_route route with
               | Ok dest -> Ok (dest :: list)
               | Error _ as e -> e))
        (Ok []) routes
    in
    (match parsed with
     | Error _ as e -> e
     | Ok destinations ->
         if
           allow_local_binding
           && List.exists
                destination_bypasses_proxy_with_local_binding
                destinations
         then Error "credential file destination bypasses the proxy"
         else Ok (List.rev destinations))

let credential_file_registration_admissible ~existing_files
    ~existing_placeholders ~placeholders ~masked_present ~route_count =
  if (not masked_present) || route_count = 0 then Ok false
  else if existing_files >= max_credential_files_per_command then
    Error "too many credential files for this command"
  else if
    List.exists
      (fun placeholder -> List.mem placeholder existing_placeholders)
      placeholders
  then Error "duplicate credential file placeholder"
  else Ok true

(* ---- 5. context_text.rs / process_output.rs bounds ---- *)

let max_context_field_bytes = 1 lsl 20
let max_context_identities = 1024
let max_context_matches = 1024
let context_scan_budget_bytes = 64 lsl 20
let captured_output_limit = max_context_field_bytes + 128

type substitution = Redact_unmatched | Registered_values

let free_of_registered_values_admissible ~credentials ~owners ~text_len =
  let identities = (credentials * 2) + owners in
  identities <= max_context_identities
  && text_len <= max_context_field_bytes
  && identities * text_len <= context_scan_budget_bytes

let redact_blocks_admissible ~enabled ~block_lengths =
  if (not enabled) || List.length block_lengths > max_context_matches
  then None
  else
    let rec go len ends = function
      | [] -> Some (List.rev ends)
      | block :: rest ->
          let len = len + block in
          if len > max_context_field_bytes then None
          else go len (len :: ends) rest
    in
    go 0 [] block_lengths

type process_output_chunk =
  | Stdout_chunk of string
  | Stderr_chunk of string
  | Omission_chunk of string

type unmatched_credential = Redact | Withhold_output

let unmatched_substitution = function
  | Redact -> Redact_unmatched
  | Withhold_output -> Registered_values

(* CapturedOutput::from_iter: display is read order; adjacent
   same-pipe ranges merge; omission belongs to neither pipe. *)
let captured_output_of_chunks chunks =
  let display = Buffer.create 256 in
  let pipes = [| []; [] |] in
  List.iter
    (fun chunk ->
      let pipe_index, bytes =
        match chunk with
        | Stdout_chunk bytes -> (Some 0, bytes)
        | Stderr_chunk bytes -> (Some 1, bytes)
        | Omission_chunk bytes -> (None, bytes)
      in
      let start = Buffer.length display in
      Buffer.add_string display bytes;
      match pipe_index with
      | None -> ()
      | Some index ->
          let stop = Buffer.length display in
          (match pipes.(index) with
           | (_, last_end) :: rest when last_end = start ->
               let last_start =
                 match pipes.(index) with
                 | (s, _) :: _ -> s
                 | [] -> start
               in
               pipes.(index) <- (last_start, stop) :: rest
           | _ ->
               if bytes <> "" then
                 pipes.(index) <- (start, stop) :: pipes.(index)))
    chunks;
  ( Buffer.contents display,
    List.rev pipes.(0),
    List.rev pipes.(1) )

let captured_output_mask_admissible ~enabled ~display ~credentials
    ~owners =
  enabled
  && String.length display <= captured_output_limit
  && not (contains_char display '\000')
  && credentials + owners <= max_context_identities

(* ---- 6. configured.rs / registry.rs / matching.rs surfaces ---- *)

let max_configured_regex_bytes = 2048
let max_configured_regex_repeat = 64
let max_dummy_attempts = 64
let min_distinctive_credential_prefix_length = 4
let max_dummy_value_bytes = 2048

let valid_environment_key key =
  String.length key > 0
  && (key.[0] = '_'
      || (key.[0] >= 'A' && key.[0] <= 'Z')
      || (key.[0] >= 'a' && key.[0] <= 'z'))
  &&
  let rec go i =
    i >= String.length key
    || ((key.[i] = '_'
         || (key.[i] >= 'A' && key.[i] <= 'Z')
         || (key.[i] >= 'a' && key.[i] <= 'z')
         || (key.[i] >= '0' && key.[i] <= '9'))
        && go (i + 1))
  in
  go 1

type credential_auth_method = Bearer_auth | Basic_auth | Header_auth

(* auth_methods: empty config defaults to [Bearer]. *)
let configured_auth_methods methods =
  if methods = [] then [ Bearer_auth ] else methods

(* is_builtin_shaped_credential shape gate (recognized-match
   body stays with matching.rs owner; prefix+length pinned). *)
let builtin_shaped_credential_shape value =
  List.exists
    (fun provider ->
      String.length value >= provider.minimum_credential_len
      && List.exists
           (fun prefix -> starts_with ~prefix value)
           provider.credential_prefixes
      && not
           (List.exists
              (fun prefix -> starts_with ~prefix value)
              provider.ignored_credential_prefixes))
    credential_providers

(* ---- 7. jwt_presentation.rs ---- *)
let max_source_jwt_bytes = 16 * 1024
let max_disclosed_claims = 8
let max_claim_name_bytes = 128
let max_claim_text_bytes = 256
(* Strict JSON scanning mirroring serde_json::from_slice plus
   SourceMembers (round 75 audit: the earlier loose scan
   accepted trailing garbage after the closing brace, a
   trailing comma, a missing member value, invalid string
   escapes and raw control bytes, and compared keys without
   decoding \u escapes, so an escaped duplicate or private
   key and an escaped "none" alg all slipped through).
   Keys are returned decoded; raw values keep upstream's
   duplicate/rounding discipline. *)
let json_utf8_encode buf cp =
  if cp < 0x80 then Buffer.add_char buf (Char.chr cp)
  else if cp < 0x800 then begin
    Buffer.add_char buf (Char.chr (0xC0 lor (cp lsr 6)));
    Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3F)))
  end
  else if cp < 0x10000 then begin
    Buffer.add_char buf (Char.chr (0xE0 lor (cp lsr 12)));
    Buffer.add_char buf
      (Char.chr (0x80 lor ((cp lsr 6) land 0x3F)));
    Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3F)))
  end
  else begin
    Buffer.add_char buf (Char.chr (0xF0 lor (cp lsr 18)));
    Buffer.add_char buf
      (Char.chr (0x80 lor ((cp lsr 12) land 0x3F)));
    Buffer.add_char buf
      (Char.chr (0x80 lor ((cp lsr 6) land 0x3F)));
    Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3F)))
  end
(* Length of the valid UTF-8 sequence at [i], or 0.  serde_json
   rejects invalid UTF-8 anywhere in the slice. *)
let json_utf8_len text i =
  let n = String.length text in
  let byte k = Char.code text.[k] in
  let cont k = k < n && byte k land 0xC0 = 0x80 in
  let b0 = byte i in
  if b0 < 0x80 then 1
  else if b0 >= 0xC2 && b0 <= 0xDF && cont (i + 1) then 2
  else if
    b0 >= 0xE0 && b0 <= 0xEF && cont (i + 1) && cont (i + 2)
    && not (b0 = 0xE0 && byte (i + 1) < 0xA0)
    && not (b0 = 0xED && byte (i + 1) > 0x9F)
  then 3
  else if
    b0 >= 0xF0 && b0 <= 0xF4 && cont (i + 1) && cont (i + 2)
    && cont (i + 3)
    && not (b0 = 0xF0 && byte (i + 1) < 0x90)
    && not (b0 = 0xF4 && byte (i + 1) > 0x8F)
  then 4
  else 0
(* Parse a JSON string at [i] (text.[i] = '"'), returning the
   decoded text and the index past the closing quote.  Only
   the JSON escapes are accepted; \uXXXX needs a paired
   surrogate for astral codepoints; raw control bytes and
   invalid UTF-8 are rejected, as serde_json does. *)
let json_parse_string_at text i =
  let n = String.length text in
  if i >= n || text.[i] <> '"' then None
  else
    let buf = Buffer.create 32 in
    let hex4 j =
      if j + 4 > n then None
      else
        let rec go k acc =
          if k = 4 then Some acc
          else
            let c = text.[j + k] in
            let v =
              if c >= '0' && c <= '9' then Char.code c - Char.code '0'
              else if c >= 'a' && c <= 'f' then
                Char.code c - Char.code 'a' + 10
              else if c >= 'A' && c <= 'F' then
                Char.code c - Char.code 'A' + 10
              else -1
            in
            if v < 0 then None else go (k + 1) ((acc lsl 4) lor v)
        in
        go 0 0
    in
    let rec go i =
      if i >= n then None
      else
        match text.[i] with
        | '"' -> Some (Buffer.contents buf, i + 1)
        | '\\' ->
            if i + 1 >= n then None
            else
              (match text.[i + 1] with
               | '"' ->
                   Buffer.add_char buf '"';
                   go (i + 2)
               | '\\' ->
                   Buffer.add_char buf '\\';
                   go (i + 2)
               | '/' ->
                   Buffer.add_char buf '/';
                   go (i + 2)
               | 'b' ->
                   Buffer.add_char buf '\b';
                   go (i + 2)
               | 'f' ->
                   Buffer.add_char buf '\012';
                   go (i + 2)
               | 'n' ->
                   Buffer.add_char buf '\n';
                   go (i + 2)
               | 'r' ->
                   Buffer.add_char buf '\r';
                   go (i + 2)
               | 't' ->
                   Buffer.add_char buf '\t';
                   go (i + 2)
               | 'u' -> (
                   match hex4 (i + 2) with
                   | None -> None
                   | Some cp
                     when cp >= 0xD800 && cp <= 0xDBFF -> (
                       (* high surrogate: a low one must follow *)
                       if
                         i + 7 < n && text.[i + 6] = '\\'
                         && text.[i + 7] = 'u'
                       then
                         match hex4 (i + 8) with
                         | Some lo
                           when lo >= 0xDC00 && lo <= 0xDFFF ->
                             json_utf8_encode buf
                               (0x10000
                                + ((cp - 0xD800) lsl 10)
                                + (lo - 0xDC00));
                             go (i + 12)
                         | _ -> None
                       else None)
                   | Some cp when cp >= 0xDC00 && cp <= 0xDFFF ->
                       None
                   | Some cp ->
                       json_utf8_encode buf cp;
                       go (i + 6))
               | _ -> None)
        | c when Char.code c < 0x20 -> None
        | _ ->
            let len = json_utf8_len text i in
            if len = 0 then None
            else begin
              Buffer.add_substring buf text i len;
              go (i + len)
            end
    in
    go (i + 1)
let json_skip_ws text i =
  let n = String.length text in
  let rec go i =
    if
      i < n
      && (text.[i] = ' ' || text.[i] = '\t' || text.[i] = '\n'
          || text.[i] = '\r')
    then go (i + 1)
    else i
  in
  go i
(* Validate one JSON value at [i] (serde_json grammar,
   recursion capped at its 128 depth), returning the index
   just past it.  Numbers keep the full JSON grammar here;
   the Claim layer below rejects non-integers for stable
   claims. *)
let rec json_value_end text depth i =
  let n = String.length text in
  let i = json_skip_ws text i in
  if i >= n || depth > 128 then None
  else
    match text.[i] with
    | '"' -> (
        match json_parse_string_at text i with
        | Some (_, next) -> Some next
        | None -> None)
    | '{' ->
        let rec members i first =
          let i = json_skip_ws text i in
          if i < n && text.[i] = '}' then
            if first then Some (i + 1) else None
          else
            match json_parse_string_at text i with
            | None -> None
            | Some (_, after_name) ->
                let colon = json_skip_ws text after_name in
                if colon >= n || text.[colon] <> ':' then None
                else
                  (match json_value_end text (depth + 1) (colon + 1) with
                   | None -> None
                   | Some value_end ->
                       let next = json_skip_ws text value_end in
                       if next < n && text.[next] = ',' then
                         members (next + 1) false
                       else if next < n && text.[next] = '}' then
                         Some (next + 1)
                       else None)
        in
        members (i + 1) true
    | '[' ->
        let rec elements i first =
          let i = json_skip_ws text i in
          if i < n && text.[i] = ']' then
            if first then Some (i + 1) else None
          else
            match json_value_end text (depth + 1) i with
            | None -> None
            | Some value_end ->
                let next = json_skip_ws text value_end in
                if next < n && text.[next] = ',' then
                  elements (next + 1) false
                else if next < n && text.[next] = ']' then
                  Some (next + 1)
                else None
        in
        elements (i + 1) true
    | 't' ->
        if i + 4 <= n && String.sub text i 4 = "true" then
          Some (i + 4)
        else None
    | 'f' ->
        if i + 5 <= n && String.sub text i 5 = "false" then
          Some (i + 5)
        else None
    | 'n' ->
        if i + 4 <= n && String.sub text i 4 = "null" then
          Some (i + 4)
        else None
    | '-' | '0' .. '9' ->
        let digit k = k < n && text.[k] >= '0' && text.[k] <= '9' in
        let j = if text.[i] = '-' then i + 1 else i in
        let j =
          if j < n && text.[j] = '0' then Some (j + 1)
          else if digit j && text.[j] <> '0' then
            let rec go k = if digit k then go (k + 1) else k in
            Some (go j)
          else None
        in
        (match j with
         | None -> None
         | Some j ->
             let j =
               if j < n && text.[j] = '.' then
                 if digit (j + 1) then
                   let rec go k =
                     if digit k then go (k + 1) else k
                   in
                   Some (go (j + 1))
                 else None
               else Some j
             in
             (match j with
              | None -> None
              | Some j ->
                  if j < n && (text.[j] = 'e' || text.[j] = 'E')
                  then
                    let k =
                      if
                        j + 1 < n
                        && (text.[j + 1] = '+' || text.[j + 1] = '-')
                      then j + 2
                      else j + 1
                    in
                    if digit k then
                      let rec go k =
                        if digit k then go (k + 1) else k
                      in
                      Some (go k)
                    else None
                  else Some j))
    | _ -> None
(* Top-level object members: decoded name, raw value span.
   Duplicate keys (after decoding) and private serde keys
   are rejected, and nothing but whitespace may follow the
   closing brace. *)
let json_object_members text =
  let n = String.length text in
  let start = json_skip_ws text 0 in
  if start >= n || text.[start] <> '{' then None
  else
    let rec members i first acc =
      let i = json_skip_ws text i in
      if i < n && text.[i] = '}' then
        if first && json_skip_ws text (i + 1) = n then
          Some (List.rev acc)
        else None
      else
        match json_parse_string_at text i with
        | None -> None
        | Some (name, after_name) ->
            let colon = json_skip_ws text after_name in
            if colon >= n || text.[colon] <> ':' then None
            else
              let value_start = json_skip_ws text (colon + 1) in
              (match json_value_end text 1 value_start with
               | None -> None
               | Some value_end ->
                   let raw =
                     String.sub text value_start
                       (value_end - value_start)
                   in
                   if
                     starts_with
                       ~prefix:"$serde_json::private::" name
                     || List.mem_assoc name acc
                   then None
                   else
                     let next = json_skip_ws text value_end in
                     if next < n && text.[next] = ',' then
                       members (next + 1) false
                         ((name, raw) :: acc)
                     else if next < n && text.[next] = '}' then
                       if json_skip_ws text (next + 1) = n then
                         Some (List.rev ((name, raw) :: acc))
                       else None
                     else None)
    in
    members (start + 1) true []
let jwt_segment_members segment =
  match b64_decode_url_no_pad segment with
  | None -> None
  | Some bytes -> json_object_members bytes
(* numeric_date: integral Unix seconds inside the time
   crate's OffsetDateTime range (years 0000..=9999); the
   earlier copy accepted any machine int, so an exp far
   past any representable date read as never expiring. *)
let jwt_numeric_date raw =
  let raw = trim raw in
  let n = String.length raw in
  let digits_from j =
    let rec go k =
      k >= n || (raw.[k] >= '0' && raw.[k] <= '9' && go (k + 1))
    in
    j < n && go j
  in
  let grammar_ok =
    if n = 0 then false
    else if raw = "-0" then true
    else if raw.[0] = '-' then
      n > 1 && raw.[1] <> '0' && digits_from 1
    else if raw.[0] = '0' then n = 1
    else digits_from 0
  in
  if not grammar_ok then None
  else
    match Int64.of_string_opt raw with
    | Some seconds
      when seconds >= -62167219200L && seconds <= 253402300799L ->
        Some (Int64.to_int seconds)
    | _ -> None
(* serde_json string serialization: quote, backslash and
   control bytes escaped (\b \f \n \r \t, else \u00XX);
   everything else, including UTF-8, rides raw. *)
let json_escape_string text =
  let buf = Buffer.create (String.length text + 2) in
  Buffer.add_char buf '"';
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string buf "\\\""
      | '\\' -> Buffer.add_string buf "\\\\"
      | '\b' -> Buffer.add_string buf "\\b"
      | '\012' -> Buffer.add_string buf "\\f"
      | '\n' -> Buffer.add_string buf "\\n"
      | '\r' -> Buffer.add_string buf "\\r"
      | '\t' -> Buffer.add_string buf "\\t"
      | c when Char.code c < 0x20 ->
          Buffer.add_string buf
            (Printf.sprintf "\\u%04x" (Char.code c))
      | c -> Buffer.add_char buf c)
    text;
  Buffer.add_char buf '"';
  Buffer.contents buf
type claim_value =
  | Claim_string of string
  | Claim_bool
  | Claim_number
  | Claim_other
(* Claim visitor: canonical serialization of one stable
   claim, or None.  Numbers must be integers in i64/u64
   range (-0 and every float spelling rejected, at any
   depth); nested object keys are unique after decoding,
   private keys rejected, and keys sort for the digest, so
   reordered or re-escaped spellings of the same authority
   project identically. *)
let claim_canonical raw =
  let text = trim raw in
  let n = String.length text in
  let rec go depth i =
    let i = json_skip_ws text i in
    if i >= n || depth > 128 then None
    else
      match text.[i] with
      | '"' -> (
          match json_parse_string_at text i with
          | Some (decoded, next) ->
              Some (json_escape_string decoded, Claim_string decoded, next)
          | None -> None)
      | '{' ->
          let rec members i first acc =
            let i = json_skip_ws text i in
            if i < n && text.[i] = '}' then
              if first then Some (List.rev acc, i + 1) else None
            else
              match json_parse_string_at text i with
              | None -> None
              | Some (name, after_name) ->
                  let colon = json_skip_ws text after_name in
                  if colon >= n || text.[colon] <> ':' then None
                  else if
                    starts_with
                      ~prefix:"$serde_json::private::" name
                    || List.mem_assoc name acc
                  then None
                  else
                    (match go (depth + 1) (colon + 1) with
                     | None -> None
                     | Some (canonical, _, value_end) ->
                         let next = json_skip_ws text value_end in
                         if next < n && text.[next] = ',' then
                           members (next + 1) false
                             ((name, canonical) :: acc)
                         else if next < n && text.[next] = '}' then
                           Some
                             ( List.rev ((name, canonical) :: acc),
                               next + 1 )
                         else None)
          in
          (match members (i + 1) true [] with
           | None -> None
           | Some (members, next) ->
               let sorted =
                 List.sort
                   (fun (a, _) (b, _) -> compare a b)
                   members
               in
               Some
                 ( "{"
                   ^ String.concat ","
                       (List.map
                          (fun (name, canonical) ->
                            json_escape_string name ^ ":"
                            ^ canonical)
                          sorted)
                   ^ "}",
                   Claim_other,
                   next ))
      | '[' ->
          let rec elements i first acc =
            let i = json_skip_ws text i in
            if i < n && text.[i] = ']' then
              if first then Some (List.rev acc, i + 1) else None
            else
              match go (depth + 1) i with
              | None -> None
              | Some (canonical, _, value_end) ->
                  let next = json_skip_ws text value_end in
                  if next < n && text.[next] = ',' then
                    elements (next + 1) false (canonical :: acc)
                  else if next < n && text.[next] = ']' then
                    Some (List.rev (canonical :: acc), next + 1)
                  else None
          in
          (match elements (i + 1) true [] with
           | None -> None
           | Some (elements, next) ->
               Some
                 ( "[" ^ String.concat "," elements ^ "]",
                   Claim_other,
                   next ))
      | 't' ->
          if i + 4 <= n && String.sub text i 4 = "true" then
            Some ("true", Claim_bool, i + 4)
          else None
      | 'f' ->
          if i + 5 <= n && String.sub text i 5 = "false" then
            Some ("false", Claim_bool, i + 5)
          else None
      | 'n' ->
          if i + 4 <= n && String.sub text i 4 = "null" then
            Some ("null", Claim_other, i + 4)
          else None
      | '-' | '0' .. '9' -> (
          match json_value_end text depth i with
          | None -> None
          | Some next ->
              let spelling = String.sub text i (next - i) in
              if
                contains_char spelling '.'
                || contains_char spelling 'e'
                || contains_char spelling 'E'
                || spelling = "-0"
              then None
              else
                (* i64/u64 range: compare digit strings *)
                let negative =
                  String.length spelling > 0 && spelling.[0] = '-'
                in
                let digits =
                  if negative then
                    String.sub spelling 1
                      (String.length spelling - 1)
                  else spelling
                in
                let limit =
                  if negative then "9223372036854775808"
                  else "18446744073709551615"
                in
                if
                  String.length digits > String.length limit
                  || (String.length digits = String.length limit
                      && digits > limit)
                then None
                else Some (spelling, Claim_number, next))
      | _ -> None
  in
  match go 0 0 with
  | Some (canonical, kind, next)
    when json_skip_ws text next = n ->
      Some (canonical, kind)
  | _ -> None
(* A raw member that must be exactly one JSON string
   (alg, jti): decoded, never the raw inner spelling. *)
let json_string_exact raw =
  let raw = trim raw in
  match json_parse_string_at raw 0 with
  | Some (decoded, next) when next = String.length raw ->
      Some decoded
  | _ -> None
type jwt_projection = {
  encoded_payload : string;
  authority_digest_hex : string;
}
let disclosed_claim_name_valid name =
  name <> ""
  && String.length name <= max_claim_name_bytes
  && (let rec go i =
        i >= String.length name
        || (is_ascii_graphic name.[i] && go (i + 1))
      in
      go 0)
  && not
       (List.mem name
          [ "access_token"; "refresh_token"; "id_token";
            "client_secret" ])
(* Scalar disclosed values: bounded graphic string (bounds
   on the decoded text and its serialization, so an escape
   spelling cannot smuggle a control byte or inflate past
   the cap), bool, or integer number; null/array/object
   rejected. *)
let disclosed_claim_value_valid raw =
  match claim_canonical raw with
  | Some (_, Claim_string text) ->
      String.length text <= max_claim_text_bytes
      && String.length (json_escape_string text)
         <= max_claim_text_bytes + 2
      &&
      let rec go i =
        i >= String.length text
        || ((text.[i] = ' ' || is_ascii_graphic text.[i])
            && go (i + 1))
      in
      go 0
  | Some (_, (Claim_bool | Claim_number)) -> true
  | _ -> false
(* parse_source_jwt: expiry may be past (identity for refresh);
   nbf must be <= now and < exp; volatile claims removed from
   the stable set; every stable claim passes the Claim
   visitor before hashing or disclosure; disclosed set
   re-encoded sorted by name from canonical values. *)
let parse_source_jwt token ~disclose ~now_unix_seconds =
  if
    String.length token > max_source_jwt_bytes
    || List.length disclose > max_disclosed_claims
  then None
  else
    match split_once token "." with
    | None -> None
    | Some (header_segment, rest) ->
        (match split_once rest "." with
         | None -> None
         | Some (payload_segment, signature) ->
             if
               signature = ""
               || b64_decode_url_no_pad signature = None
               || contains_char signature '.'
             then None
             else
               (match
                  ( jwt_segment_members header_segment,
                    jwt_segment_members payload_segment )
                with
                | Some header, Some claims ->
                    let alg =
                      match List.assoc_opt "alg" header with
                      | Some raw -> json_string_exact raw
                      | None -> None
                    in
                    let header_ok =
                      match alg with
                      | Some alg ->
                          alg <> ""
                          && lower alg <> "none"
                          && (let rec go i =
                                i >= String.length alg
                                || (is_ascii_graphic alg.[i]
                                    && go (i + 1))
                              in
                              go 0)
                          && not (List.mem_assoc "crit" header)
                          && (match List.assoc_opt "b64" header with
                              | None -> true
                              | Some raw -> trim raw = "true")
                      | None -> false
                    in
                    if not header_ok then None
                    else
                      (match List.assoc_opt "exp" claims with
                       | None -> None
                       | Some exp_raw ->
                           (match jwt_numeric_date exp_raw with
                            | None -> None
                            | Some expires_at ->
                                let nbf_ok =
                                  match List.assoc_opt "nbf" claims with
                                  | None -> true
                                  | Some raw ->
                                      (match jwt_numeric_date raw with
                                       | Some nbf ->
                                           nbf <= now_unix_seconds
                                           && nbf < expires_at
                                       | None -> false)
                                in
                                let iat_ok =
                                  match List.assoc_opt "iat" claims with
                                  | None -> true
                                  | Some raw ->
                                      jwt_numeric_date raw <> None
                                in
                                let jti_ok =
                                  match List.assoc_opt "jti" claims with
                                  | None -> true
                                  | Some raw ->
                                      json_string_exact raw <> None
                                in
                                if not (nbf_ok && iat_ok && jti_ok)
                                then None
                                else
                                  let stable_raw =
                                    List.filter
                                      (fun (name, _) ->
                                        not
                                          (List.mem name
                                             [ "exp"; "nbf"; "iat";
                                               "jti" ]))
                                      claims
                                  in
                                  let rec canonicalize acc = function
                                    | [] -> Some (List.rev acc)
                                    | (name, raw) :: rest -> (
                                        match claim_canonical raw with
                                        | None -> None
                                        | Some (canonical, kind) ->
                                            canonicalize
                                              ((name, canonical, kind)
                                               :: acc)
                                              rest)
                                  in
                                  (match
                                     canonicalize [] stable_raw
                                   with
                                   | None -> None
                                   | Some stable ->
                                       let rec collect seen acc =
                                         function
                                         | [] ->
                                             Some (List.rev acc)
                                         | name :: rest ->
                                             if
                                               (not
                                                  (disclosed_claim_name_valid
                                                     name))
                                               || List.mem name seen
                                             then None
                                             else
                                               (match
                                                  List.find_opt
                                                    (fun (n, _, _) ->
                                                      n = name)
                                                    stable
                                                with
                                                | None -> None
                                                | Some
                                                    (_, canonical, kind)
                                                  ->
                                                    let value_ok =
                                                      match kind with
                                                      | Claim_string
                                                          text ->
                                                          String.length
                                                            text
                                                          <= max_claim_text_bytes
                                                          && String.length
                                                               (json_escape_string
                                                                  text)
                                                             <= max_claim_text_bytes
                                                                + 2
                                                          &&
                                                          let rec go i =
                                                            i
                                                            >= String.length
                                                                 text
                                                            || ((text.[i]
                                                                 = ' '
                                                                 || is_ascii_graphic
                                                                      text.[i])
                                                                && go
                                                                     (i
                                                                      + 1))
                                                          in
                                                          go 0
                                                      | Claim_bool
                                                      | Claim_number ->
                                                          true
                                                      | Claim_other ->
                                                          false
                                                    in
                                                    if value_ok then
                                                      collect
                                                        (name :: seen)
                                                        (( name,
                                                           canonical )
                                                         :: acc)
                                                        rest
                                                    else None)
                                       in
                                       (match collect [] [] disclose with
                                        | None -> None
                                        | Some disclosed ->
                                            let sorted =
                                              List.sort
                                                (fun (a, _) (b, _) ->
                                                  compare a b)
                                                disclosed
                                            in
                                            let payload_json =
                                              "{"
                                              ^ String.concat ","
                                                  (List.map
                                                     (fun (name, canonical) ->
                                                       json_escape_string
                                                         name
                                                       ^ ":"
                                                       ^ canonical)
                                                     sorted)
                                              ^ "}"
                                            in
                                            let stable_json =
                                              "{"
                                              ^ String.concat ","
                                                  (List.map
                                                     (fun (name, canonical, _) ->
                                                       json_escape_string
                                                         name
                                                       ^ ":"
                                                       ^ canonical)
                                                     (List.sort
                                                        (fun (a, _, _)
                                                             (b, _, _) ->
                                                          compare a b)
                                                        stable))
                                              ^ "}"
                                            in
                                            Some
                                              ( expires_at,
                                                {
                                                  encoded_payload =
                                                    b64_encode_url_no_pad
                                                      payload_json;
                                                  authority_digest_hex =
                                                    Codex_linux_helper_mounts
                                                    .sha256_hex
                                                      stable_json;
                                                } )))))
                | _ -> None))
(* new_alias: ES256 header, disclosed payload, 32-byte random
   sentinel supplied by caller (upstream: rand). *)
let jwt_alias_header_json = "{\"alg\":\"ES256\",\"typ\":\"JWT\"}"
let jwt_new_alias projection ~sentinel_bytes =
  if String.length sentinel_bytes <> 32 then None
  else
    Some
      (b64_encode_url_no_pad jwt_alias_header_json
       ^ "." ^ projection.encoded_payload ^ "."
       ^ b64_encode_url_no_pad sentinel_bytes)

(* ---- 8. jwt_grant.rs lifecycle ---- *)

let jwt_refresh_timeout_seconds = 30

type jwt_grant_state = {
  grant_generation : int;
  grant_cached_expires_at : int option;
  grant_pending : bool;
}

(* Zero generation is permanently revoked; initial generation
   is 1; an expired initial token establishes identity but is
   not cached. *)
let jwt_grant_new ~expires_at ~now =
  {
    grant_generation = 1;
    grant_cached_expires_at =
      (if expires_at > now then Some expires_at else None);
    grant_pending = false;
  }

let jwt_grant_is_active state = state.grant_generation <> 0

let jwt_grant_invalidate state =
  if state.grant_generation = 0 then state
  else
    {
      state with
      grant_generation =
        (if state.grant_generation = max_int then 0
         else state.grant_generation + 1);
    }

let jwt_grant_revoke state = { state with grant_generation = 0 }

let resolved_jwt_is_current ~generation ~lifecycle_generation
    ~expires_at ~now =
  (* generation 0 is permanently revoked: a resolved token
     stamped 0 (or a dropped lifecycle sender upstream) is
     never current, even when both sides read 0 *)
  generation <> 0 && generation = lifecycle_generation
  && expires_at > now

type jwt_resolve_decision =
  | Resolve_revoked
  | Resolve_cached
  | Resolve_refresh
  | Resolve_wait_pending

let jwt_resolve_decision state ~now =
  if state.grant_generation = 0 then Resolve_revoked
  else
    match state.grant_cached_expires_at with
    | Some expires_at when expires_at > now -> Resolve_cached
    | _ ->
        if state.grant_pending then Resolve_wait_pending
        else Resolve_refresh

(* Refresh result admission: projection must equal the expected
   one and expiry must be future; any failure revokes. *)
let jwt_refresh_admission ~projection_matches ~expires_at ~now
    ~generation ~lifecycle_generation =
  projection_matches && expires_at > now
  && generation = lifecycle_generation
  && lifecycle_generation <> 0

let jwt_grant_new_error = "invalid host JWT or claim disclosure policy"
let jwt_grant_bearer_error = "invalid host JWT bearer"

(* ---- 9. pure hold checks (compile-checked) ---- *)

let credential_broker_policy_hold =
  (match parse_credential_destination "api.example.com/v1" with
   | Ok dest ->
       dest.dest_scheme = Destination_https && dest.dest_port = 443
       && destination_matches_request dest "api.example.com"
            (Some
               { req_scheme = "https"; req_port = None;
                 req_path = "/v1/models" })
       && not
            (destination_matches_request dest "api.example.com"
               (Some
                  { req_scheme = "https"; req_port = None;
                    req_path = "/v10/models" }))
   | Error _ -> false)
  && (match parse_credential_destination "*.example.com" with
      | Ok dest ->
          destination_matches_hostname dest "a.example.com"
          && not (destination_matches_hostname dest "example.com")
      | Error _ -> false)
  && (match parse_credential_destination "http://example.com" with
      | Error _ -> true
      | Ok _ -> false)
  && (match
        parse_credential_file_route "https://api.example.com/v1"
      with
      | Ok _ -> true
      | Error _ -> false)
  && (match parse_credential_file_route "https://*.example.com" with
      | Error _ -> true
      | Ok _ -> false)
  && github_cloud_host "uploads.github.com"
  && github_cloud_host "tenant.ghe.com"
  && not (github_cloud_host "example.com")
  && binding_matches_hostname github_cloud_binding "api.github.com"
  && shaped_dummy_target_len ~real_len:10 ~prefix:"ghp_"
       ~minimum_len:40
     = 40
  && github_translate_request_header
       ~authorization:(Some "token OLD") ~expected:"OLD"
       ~replacement:"NEW"
     = Some "token NEW"
  && openai_translate_request_header
       ~authorization:(Some "Bearer OLD") ~expected:"OLD"
       ~replacement:"NEW"
     = Some "Bearer NEW"
  && valid_environment_key "OPENAI_API_KEY"
  && not (valid_environment_key "1KEY")
  && jwt_grant_is_active (jwt_grant_new ~expires_at:100 ~now:50)
  && not
       (jwt_grant_is_active
          (jwt_grant_revoke (jwt_grant_new ~expires_at:100 ~now:50)))
  && b64_decode_standard (b64_encode_standard "user:pass")
     = Some "user:pass"
