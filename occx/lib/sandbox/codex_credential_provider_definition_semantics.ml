(* Completeness deepening round 16: credential provider
   definitions body. Semantic 1:1 transcription against
   upstream 52baeae of the bodies earlier rounds only reached
   through provider-shape summaries
   (codex_credential_broker_policy / live_table):
   - credential_broker/providers.rs (215): CredentialProvider
     / CredentialSource shapes, provider table order,
     sources/dummy/translate/request-header/insert dispatch,
     CredentialHostBinding bypasses/matches_host/
     matches_hostname/requires_mitm/matches_request,
     credential_context/binding/env key iterators,
     translate_standard_request_header, shaped_dummy_value;
   - credential_broker/providers/openai.rs (95) and
     providers/github.rs (171): static provider tables,
     dummy/translate/request/insert, host bindings,
     prefix selection, github_host_hint;
   - credential_broker/destination.rs (195):
     CredentialDestinationScheme, parse_file_route, parse,
     is_wildcard, bypass, matches, requires_mitm/http,
     matches_request;
   - credential_broker/replacement.rs (155):
     replace_child_env_dummies, GeneratedAlias,
     generated_dummy_ranges, Replacements add/masked/render.
   Host effects enter as injected inputs: dummy randomness
   (rand::rng upstream), value_match_ranges, generated-alias
   store. No credential is read, no header is sent. Live
   broker execution and Windows env-key case folding remain
   unverified on this Linux host (platform_verified = false;
   on_windows is a parameter). Approximations registered:
   url::Url / rama Authority parsing and HeaderValue validity
   modelled by observable shape; normalize_host, trusted
   broker host, base64, sha256 and authorization-path safety
   reused copy-style from existing occx modules (round-16
   upstream-connector module for the last). ococ overlap
   registered only: no ococ credential broker. *)

let platform_verified = false
module Dm = Codex_domain_matcher
module Sdp = Codex_seccomp_domain_policy
module Cfg = Codex_proxy_config_dial_policy
module Up = Codex_proxy_upstream_connector_semantics
module B64 = Codex_credential_broker_policy

let dummy_alphanumeric =
  "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789"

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
  let rec go i =
    i + m <= n && (String.sub s i m = sub || go (i + 1))
  in
  m = 0 || go 0

let eq_ignore_case a b =
  String.lowercase_ascii a = String.lowercase_ascii b

(* env_key_matches / env_value (credential_broker.rs) *)
let env_key_matches ~on_windows candidate expected =
  if on_windows then eq_ignore_case candidate expected
  else candidate = expected

let env_value ~on_windows env key =
  List.find_map
    (fun (candidate, value) ->
      if env_key_matches ~on_windows candidate key then Some value
      else None)
    env

(* ---- destination.rs ---- *)
type destination_scheme = Http_scheme | Https_scheme

let destination_scheme_as_str = function
  | Http_scheme -> "http"
  | Https_scheme -> "https"

let destination_scheme_default_port = function
  | Http_scheme -> 80
  | Https_scheme -> 443

type credential_destination = {
  scheme : destination_scheme;
  host : string;
  wildcard : bool;
  port : int;
  path_prefix : string;
}

let is_loopback_destination_host host =
  Sdp.is_loopback_host host

(* Url::parse("https://{authority}") observable shape:
   userinfo/query/fragment, host, port, path. *)
let parse_destination value =
  let value = String.trim value in
  let explicit_scheme, authority =
    match Up.find_sub value "://" with
    | Some i ->
        ( Some (String.sub value 0 i),
          String.sub value (i + 3) (String.length value - i - 3) )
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
  (* split authority / path / query / fragment *)
  let before_query, query =
    match String.index_opt authority '?' with
    | Some i ->
        ( String.sub authority 0 i,
          Some
            (String.sub authority (i + 1)
               (String.length authority - i - 1)) )
    | None -> (authority, None)
  in
  let before_fragment, fragment =
    match String.index_opt before_query '#' with
    | Some i ->
        ( String.sub before_query 0 i,
          Some
            (String.sub before_query (i + 1)
               (String.length before_query - i - 1)) )
    | None -> (before_query, None)
  in
  let hostport, path =
    match String.index_opt before_fragment '/' with
    | Some i ->
        ( String.sub before_fragment 0 i,
          String.sub before_fragment i
            (String.length before_fragment - i) )
    | None -> (before_fragment, "/")
  in
  let userinfo, hostport =
    match String.rindex_opt hostport '@' with
    | Some i ->
        ( Some (String.sub hostport 0 i),
          String.sub hostport (i + 1)
            (String.length hostport - i - 1) )
    | None -> (None, hostport)
  in
  if
    (match userinfo with Some u -> u <> "" | None -> false)
    || query <> None || fragment <> None
  then
    Error
      "credential destination cannot include user information, a \
       query, or a fragment"
  else
    let host, explicit_port =
      if starts_with ~prefix:"[" hostport then
        match String.index_opt hostport ']' with
        | Some j ->
            let h = String.sub hostport 1 (j - 1) in
            let rest =
              String.sub hostport (j + 1)
                (String.length hostport - j - 1)
            in
            if starts_with ~prefix:":" rest then
              ( h,
                int_of_string_opt
                  (String.sub rest 1 (String.length rest - 1)) )
            else (h, None)
        | None -> (hostport, None)
      else
        match String.rindex_opt hostport ':' with
        | Some i
          when not
                 (String.contains
                    (String.sub hostport 0 i)
                    ':') ->
            ( String.sub hostport 0 i,
              int_of_string_opt
                (String.sub hostport (i + 1)
                   (String.length hostport - i - 1)) )
        | _ -> (hostport, None)
    in
    if host = "" then Error "credential destination has no hostname"
    else
      let host =
        if wildcard then
          if starts_with ~prefix:"wildcard." host then
            String.sub host 9 (String.length host - 9)
          else host
        else host
      in
      if wildcard && not (starts_with ~prefix:"wildcard." (if wildcard then "wildcard." ^ host else host)) then
        Error "credential destination has an invalid wildcard"
      else
        let host = Dm.normalize_host host in
        if host = "" || String.contains host '*' || String.contains host '/' then
          Error
            "credential destination must have an exact hostname or \
             scoped wildcard"
        else
          let loopback =
            (not wildcard) && is_loopback_destination_host host
          in
          let scheme =
            match explicit_scheme with
            | None -> Ok (if loopback then Http_scheme else Https_scheme)
            | Some s when eq_ignore_case s "https" -> Ok Https_scheme
            | Some s when eq_ignore_case s "http" && loopback ->
                Ok Http_scheme
            | Some _ ->
                Error
                  "credential destination must use HTTPS unless it \
                   targets loopback over HTTP"
          in
          match scheme with
          | Error e -> Error e
          | Ok scheme ->
              (* HTTPS parsing drops explicit :443; HTTP reparse
                 retains :80 handling via explicit port here *)
              let port =
                match explicit_port with
                | Some p -> p
                | None -> destination_scheme_default_port scheme
              in
              Ok
                { scheme; host; wildcard; port;
                  path_prefix = if path = "" then "/" else path }

let parse_file_route value =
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
      | Some i -> String.sub authority_and_path 0 i
      | None -> authority_and_path
    in
    let invalid =
      authority = ""
      || String.contains authority '*'
      || String.contains authority '%'
      || String.contains authority '@'
      || String.contains authority_and_path '?'
      || String.contains authority_and_path '#'
      || String.contains authority_and_path '\\'
      || String.exists
           (fun c -> Char.code c <= 32 || Char.code c = 127)
           authority_and_path
    in
    if invalid then Error "invalid credential file route"
    else
      match parse_destination value with
      | Error _ -> Error "invalid credential file route"
      | Ok route ->
          let raw_path =
            if starts_with ~prefix:authority authority_and_path then
              String.sub authority_and_path
                (String.length authority)
                (String.length authority_and_path
                - String.length authority)
            else ""
          in
          if
            (raw_path = "" || raw_path = route.path_prefix)
            && Up.is_safe_for_authorization raw_path
          then Ok route
          else Error "ambiguous credential file route path"

let destination_is_wildcard d = d.wildcard

let destination_bypasses_proxy_with_local_binding d =
  ((not d.wildcard)
  || Option.is_none (Sdp.numeric_host_address d.host)
     && not (String.contains d.host ':'))
  && Sdp.is_default_proxy_bypass_host d.host

let destination_matches_hostname d host =
  if d.wildcard then
    ends_with ~suffix:d.host host
    && String.length host > String.length d.host
    && host.[String.length host - String.length d.host - 1] = '.'
  else host = d.host

let destination_matches_host d host port =
  d.port = port && destination_matches_hostname d host

let destination_requires_mitm d host port =
  d.scheme = Https_scheme && destination_matches_host d host port

let destination_requires_http_interception d host port =
  d.scheme = Http_scheme && destination_matches_host d host port

type request_url = {
  url_scheme : string;
  url_port : int option;
  url_path : string;
}

let destination_matches_request d host request =
  match request with
  | None -> false
  | Some req ->
      if
        req.url_scheme <> destination_scheme_as_str d.scheme
        || not
             (destination_matches_host d host
                (Option.value req.url_port
                   ~default:
                     (destination_scheme_default_port d.scheme)))
      then false
      else if not (Up.is_safe_for_authorization req.url_path) then
        false
      else
        d.path_prefix = "/"
        || req.url_path = d.path_prefix
        || (starts_with ~prefix:d.path_prefix req.url_path
           &&
           let suffix =
             String.sub req.url_path
               (String.length d.path_prefix)
               (String.length req.url_path
               - String.length d.path_prefix)
           in
           ends_with ~suffix:"/" d.path_prefix
           || starts_with ~prefix:"/" suffix)

(* ---- providers.rs shapes ---- *)
type host_binding =
  | Exact_host of string
  | Exact_hosts of string list
  | Host_pattern of { exact_hosts : string list; suffixes : string list }
  | Configured_hosts of credential_destination list

let binding_bypasses_proxy_with_local_binding = function
  | Exact_host host -> Sdp.is_default_proxy_bypass_host host
  | Exact_hosts hosts ->
      List.exists Sdp.is_default_proxy_bypass_host hosts
  | Host_pattern { exact_hosts; _ } ->
      List.exists Sdp.is_default_proxy_bypass_host exact_hosts
  | Configured_hosts ds ->
      List.exists destination_bypasses_proxy_with_local_binding ds

let binding_matches_host binding host port =
  match binding with
  | Exact_host expected -> host = expected
  | Exact_hosts expected -> List.mem host expected
  | Host_pattern { exact_hosts; suffixes } ->
      List.mem host exact_hosts
      || List.exists (fun suffix -> ends_with ~suffix host) suffixes
  | Configured_hosts ds ->
      List.exists (fun d -> destination_matches_host d host port) ds

let binding_matches_hostname binding host =
  match binding with
  | Configured_hosts ds ->
      List.exists (fun d -> destination_matches_hostname d host) ds
  | Exact_host _ | Exact_hosts _ | Host_pattern _ ->
      binding_matches_host binding host 443

let binding_requires_mitm binding host port =
  match binding with
  | Configured_hosts ds ->
      List.exists (fun d -> destination_requires_mitm d host port) ds
  | Exact_host _ | Exact_hosts _ | Host_pattern _ ->
      binding_matches_host binding host port

let binding_matches_request binding host request =
  match binding with
  | Configured_hosts ds ->
      List.exists
        (fun d -> destination_matches_request d host request)
        ds
  | Exact_host _ | Exact_hosts _ | Host_pattern _ ->
      (match request with
       | None -> true
       | Some req -> req.url_scheme = "https")
      && binding_matches_host binding host
           (match request with
            | Some req -> Option.value req.url_port ~default:443
            | None -> 443)

(* shaped_dummy_value: prefix ^ "masked", padded with
   alphanumeric randomness to max(real, minimum, marker+22).
   Randomness injected as an index stream. *)
let shaped_dummy_value ~next_index real_value prefix minimum_len =
  let dummy = prefix ^ "masked" in
  let target_len =
    max (String.length real_value)
      (max minimum_len (String.length dummy + 22))
  in
  let buf = Buffer.create target_len in
  Buffer.add_string buf dummy;
  for _ = String.length dummy to target_len - 1 do
    let idx =
      next_index () mod String.length dummy_alphanumeric
    in
    let idx = if idx < 0 then idx + String.length dummy_alphanumeric else idx in
    Buffer.add_char buf dummy_alphanumeric.[idx]
  done;
  Buffer.contents buf

(* ---- provider tables ---- *)
type provider_id = Github_provider | Openai_provider

type credential_source = {
  env_vars : string list;
  binding_env_vars : string list;
  invalidates_host_binding :
    on_windows:bool -> (string * string) list -> bool;
  host_binding :
    on_windows:bool ->
    (string * string) list ->
    string option ->
    host_binding option;
}

type credential_provider = {
  id : provider_id;
  context_env_vars : string list;
  credential_prefixes : string list;
  ignored_credential_prefixes : string list;
  credential_watermark : string option;
  minimum_credential_len : int;
  sources : credential_source list;
  reset_on_configuration_change : bool;
}

let github_token_prefixes =
  [ "github_pat_"; "ghp_"; "gho_"; "ghu_"; "ghs_"; "ghr_" ]

let github_cloud_hosts =
  [ "api.github.com"; "github.com"; "uploads.github.com" ]

let github_cloud_host_suffixes = [ ".ghe.com" ]

let github_cloud_host host =
  List.mem host github_cloud_hosts
  || List.exists
       (fun suffix -> ends_with ~suffix host)
       github_cloud_host_suffixes

let github_token_prefix value =
  Option.value
    (List.find_opt
       (fun prefix -> starts_with ~prefix value)
       github_token_prefixes)
    ~default:"ghp_"

let openai_api_key_prefixes =
  [ "sk-proj-"; "sk-svcacct-"; "sk-admin-"; "sk-" ]

let openai_api_key_prefix value =
  Option.value
    (List.find_opt
       (fun prefix -> starts_with ~prefix value)
       openai_api_key_prefixes)
    ~default:"sk-"

(* github_host_hint *)
let github_host_hint ~on_windows env =
  match env_value ~on_windows env "GH_HOST" with
  | None -> None
  | Some raw ->
      let value = String.trim raw in
      if
        value = ""
        || List.exists (String.contains value)
             [ '/'; '\\'; '@'; '?'; '#'; '*' ]
      then None
      else
        let is_ip =
          Option.is_some (Sdp.numeric_host_address value)
          || Option.is_some (Dm.unscoped_ip_literal value)
          || String.contains value ':'
             && Option.is_some (Up.parse_ipv6_segments value)
        in
        let authority =
          if is_ip && not (starts_with ~prefix:"[" value) then
            "[" ^ value ^ "]"
          else value
        in
        (* Authority parse: host[:port] *)
        let host_part, suffix =
          if starts_with ~prefix:"[" authority then
            match String.index_opt authority ']' with
            | Some j ->
                ( String.sub authority 0 (j + 1),
                  String.sub authority (j + 1)
                    (String.length authority - j - 1) )
            | None -> (authority, "")
          else
            match String.index_opt authority ':' with
            | Some i ->
                ( String.sub authority 0 i,
                  String.sub authority i
                    (String.length authority - i) )
            | None -> (authority, "")
        in
        let suffix_ok =
          suffix = ""
          ||
          (starts_with ~prefix:":" suffix
          &&
          match
            int_of_string_opt
              (String.sub suffix 1 (String.length suffix - 1))
          with
          | Some p -> p >= 0 && p <= 65535
          | None -> false)
        in
        if not suffix_ok then None
        else
          let raw_host =
            if starts_with ~prefix:"[" host_part then
              String.sub host_part 1 (String.length host_part - 2)
            else host_part
          in
          let host = Dm.normalize_host raw_host in
          let ip_literal =
            Option.is_some (Sdp.numeric_host_address host)
            || Option.is_some (Dm.unscoped_ip_literal host)
            || String.contains host ':'
          in
          if
            (not ip_literal)
            && (starts_with ~prefix:"[" host_part
               || host = ""
               || String.contains host ' '
               || String.contains host '_')
          then None
          else Some host

let github_cloud_binding ~on_windows:_ _env _configured =
  Some
    (Host_pattern
       { exact_hosts = github_cloud_hosts;
         suffixes = github_cloud_host_suffixes })

let github_enterprise_binding ~on_windows env _configured =
  match github_host_hint ~on_windows env with
  | Some host when not (github_cloud_host host) ->
      Some (Exact_host host)
  | _ -> None

let openai_host_binding ~on_windows env configured_host =
  let hosts = ref [ "api.openai.com" ] in
  let add host =
    if not (List.mem host !hosts) then hosts := !hosts @ [ host ]
  in
  Option.iter add configured_host;
  (match env_value ~on_windows env "OPENAI_BASE_URL" with
   | Some v -> Option.iter add (Cfg.trusted_credential_broker_host v)
   | None -> ());
  Some
    (match !hosts with
     | [ host ] -> Exact_host host
     | hosts -> Exact_hosts hosts)

let github_provider =
  { id = Github_provider;
    context_env_vars = [ "GH_HOST" ];
    credential_prefixes = github_token_prefixes;
    ignored_credential_prefixes = [];
    credential_watermark = None;
    minimum_credential_len = 40;
    sources =
      [ { env_vars = [ "GH_TOKEN"; "GITHUB_TOKEN" ];
          binding_env_vars = [];
          invalidates_host_binding =
            (fun ~on_windows:_ _env -> false);
          host_binding = github_cloud_binding };
        { env_vars =
            [ "GH_ENTERPRISE_TOKEN"; "GITHUB_ENTERPRISE_TOKEN" ];
          binding_env_vars = [ "GH_HOST" ];
          invalidates_host_binding =
            (fun ~on_windows env ->
              Option.is_some (env_value ~on_windows env "GH_HOST")
              &&
              match github_host_hint ~on_windows env with
              | None -> true
              | Some host -> github_cloud_host host);
          host_binding = github_enterprise_binding } ];
    reset_on_configuration_change = false }

let openai_provider =
  { id = Openai_provider;
    context_env_vars = [ "OPENAI_BASE_URL" ];
    credential_prefixes = openai_api_key_prefixes;
    ignored_credential_prefixes = [ "sk-ant-"; "sk-or-" ];
    credential_watermark = Some "T3BlbkFJ";
    minimum_credential_len = 51;
    sources =
      [ { env_vars = [ "OPENAI_API_KEY" ];
          binding_env_vars = [ "OPENAI_BASE_URL" ];
          invalidates_host_binding =
            (fun ~on_windows env ->
              match env_value ~on_windows env "OPENAI_BASE_URL" with
              | Some v ->
                  Option.is_none
                    (Cfg.trusted_credential_broker_host v)
              | None -> false);
          host_binding = openai_host_binding } ];
    reset_on_configuration_change = true }

(* CREDENTIAL_PROVIDERS order: github, then openai *)
let credential_providers = [ github_provider; openai_provider ]

let provider_sources provider = provider.sources

let provider_dummy_value ~next_index provider real_value =
  match provider.id with
  | Github_provider ->
      shaped_dummy_value ~next_index real_value
        (github_token_prefix real_value) 40
  | Openai_provider ->
      shaped_dummy_value ~next_index real_value
        (openai_api_key_prefix real_value) 51

let header_value_of s =
  if Up.header_value_valid s then Some s else None

let provider_request_header_value _provider value =
  header_value_of ("Bearer " ^ value)

let provider_insert_request_header _provider headers value =
  ("authorization", value)
  :: List.filter
       (fun (k, _) -> not (eq_ignore_case k "authorization"))
       headers

let get_authorization headers =
  List.find_map
    (fun (k, v) ->
      if eq_ignore_case k "authorization" then Some v else None)
    headers

(* github::translate_request_header *)
let github_translate_request_header headers expected replacement =
  match get_authorization headers with
  | None -> None
  | Some header -> (
      match String.index_opt header ' ' with
      | None -> None
      | Some i ->
          let scheme = String.sub header 0 i in
          let value =
            String.trim
              (String.sub header (i + 1)
                 (String.length header - i - 1))
          in
          if eq_ignore_case scheme "basic" then
            match B64.b64_decode_standard value with
            | None -> None
            | Some decoded ->
                if decoded = expected then
                  header_value_of
                    (scheme ^ " " ^ B64.b64_encode_standard replacement)
                else
                  (match String.index_opt decoded ':' with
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
                         let translated =
                           (if username = expected then replacement
                            else username)
                           ^ ":"
                           ^ if password = expected then replacement
                             else password
                         in
                         header_value_of
                           (scheme ^ " "
                           ^ B64.b64_encode_standard translated))
          else if
            (eq_ignore_case scheme "bearer"
            || eq_ignore_case scheme "token")
            && value = expected
          then header_value_of (scheme ^ " " ^ replacement)
          else None)

(* openai::translate_request_header *)
let openai_translate_request_header headers expected replacement =
  match get_authorization headers with
  | Some header when contains_sub header expected ->
      header_value_of ("Bearer " ^ replacement)
  | _ -> None

let provider_translate_request_header provider headers expected
    replacement =
  match provider.id with
  | Github_provider ->
      github_translate_request_header headers expected replacement
  | Openai_provider ->
      openai_translate_request_header headers expected replacement

let translate_standard_request_header =
  github_translate_request_header

(* key iterators *)
let credential_context_env_keys ~on_windows brokered_keys =
  credential_providers
  |> List.filter (fun provider ->
         List.exists
           (fun source ->
             List.exists
               (fun key ->
                 List.exists
                   (fun brokered ->
                     env_key_matches ~on_windows brokered key)
                   brokered_keys)
               source.env_vars)
           provider.sources)
  |> List.concat_map (fun provider -> provider.context_env_vars)

let credential_binding_env_keys ~on_windows brokered_keys =
  credential_providers
  |> List.concat_map (fun provider -> provider.sources)
  |> List.filter (fun source ->
         List.exists
           (fun key ->
             List.exists
               (fun brokered ->
                 env_key_matches ~on_windows brokered key)
               brokered_keys)
           source.env_vars)
  |> List.concat_map (fun source -> source.binding_env_vars)

let credential_env_keys =
  credential_providers
  |> List.concat_map (fun provider -> provider.sources)
  |> List.concat_map (fun source -> source.env_vars)

(* ---- replacement.rs ---- *)
type generated_alias = {
  digest_hex : string;
  alias_len : int;
  range_start : int;
  range_end : int;
}

(* generated_dummy_ranges: dummy occurrences at char boundaries
   whose surrounding generated context hashes to a recorded
   alias digest. *)
let generated_dummy_ranges ~dummy_value ~aliases text =
  let n = String.length text and m = String.length dummy_value in
  let is_char_boundary i =
    i = 0 || i = n
    || (Char.code text.[i] land 0xC0) <> 0x80
  in
  let rec go i acc =
    if i + m > n then List.rev acc
    else if
      is_char_boundary i
      && String.sub text i m = dummy_value
      && List.exists
           (fun alias ->
             let offset = i - alias.range_start in
             offset >= 0
             && offset + alias.alias_len <= n
             && Codex_linux_helper_mounts.sha256_hex
                  (String.sub text offset alias.alias_len)
                = alias.digest_hex)
           aliases
    then go (i + 1) ((i, i + m) :: acc)
    else go (i + 1) acc
  in
  if m = 0 then [] else go 0 []

type replacement_span = {
  span_start : int;
  span_end : int;
  span_value : string;
  span_dummy : string option;
  (* dummy_value of target record, for alias recording *)
}

type replacements = { spans : replacement_span list }

let empty_replacements = { spans = [] }

let replacements_add replacements ranges value dummy =
  { spans =
      replacements.spans
      @ List.map
          (fun (s, e) ->
            { span_start = s; span_end = e; span_value = value;
              span_dummy = dummy })
          ranges }

let replacements_masked replacements text =
  let buf = Bytes.of_string text in
  List.iter
    (fun span ->
      for i = span.span_start to span.span_end - 1 do
        if i >= 0 && i < Bytes.length buf then Bytes.set buf i '\000'
      done)
    replacements.spans;
  Bytes.to_string buf

(* render: longest spans win overlaps, then left-to-right;
   records a GeneratedAlias for each emitted dummy whose range
   is not already a value_match_range of the output.
   Returns (changed, output, new aliases by dummy). *)
let replacements_render ~value_match_ranges replacements text =
  if replacements.spans = [] then (false, text, [])
  else
    let by_len_desc =
      List.sort
        (fun a b ->
          compare (b.span_end - b.span_start)
            (a.span_end - a.span_start))
        replacements.spans
    in
    let selected =
      List.fold_left
        (fun acc span ->
          if
            List.exists
              (fun s ->
                s.span_start < span.span_end
                && span.span_start < s.span_end)
              acc
          then acc
          else span :: acc)
        [] by_len_desc
    in
    let selected =
      List.sort
        (fun a b -> compare a.span_start b.span_start)
        selected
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
    let new_aliases =
      List.filter_map
        (fun (dummy, s, e) ->
          if List.mem (s, e) (value_match_ranges output dummy) then
            None
          else
            Some
              ( dummy,
                { digest_hex =
                    Codex_linux_helper_mounts.sha256_hex output;
                  alias_len = String.length output;
                  range_start = s; range_end = e } ))
        (List.rev !dummies)
    in
    (true, output, new_aliases)

(* replace_child_env_dummies over an env assoc list *)
let replace_child_env_dummies ~credentials ~value_match_ranges env
    replacements =
  if replacements = [] then (env, [])
  else
    let resolved =
      List.map
        (fun dummy_value ->
          let replacement =
            match
              List.find_opt
                (fun (dummy, _) -> dummy = dummy_value)
                replacements
            with
            | Some (_, replacement) -> replacement
            | None -> dummy_value
          in
          let target =
            if List.mem replacement credentials then
              Some replacement
            else None
          in
          (dummy_value, replacement, target))
        credentials
    in
    let aliases = ref [] in
    let env =
      List.map
        (fun (key, value) ->
          let spans =
            List.fold_left
              (fun acc (dummy_value, replacement, target) ->
                replacements_add acc
                  (value_match_ranges value dummy_value)
                  replacement target)
              empty_replacements resolved
          in
          let _changed, output, new_aliases =
            replacements_render ~value_match_ranges spans value
          in
          aliases := !aliases @ new_aliases;
          (key, output))
        env
    in
    (env, !aliases)

let deepened_bodies =
  [ "providers::CredentialProvider::sources";
    "providers::CredentialProvider::dummy_value";
    "providers::CredentialProvider::translate_request_header";
    "providers::CredentialProvider::request_header_value";
    "providers::CredentialProvider::insert_request_header";
    "providers::CredentialHostBinding::bypasses_proxy_with_local_binding";
    "providers::CredentialHostBinding::matches_host";
    "providers::CredentialHostBinding::matches_hostname";
    "providers::CredentialHostBinding::requires_mitm";
    "providers::CredentialHostBinding::matches_request";
    "providers::credential_context_env_keys";
    "providers::credential_binding_env_keys";
    "providers::credential_env_keys";
    "providers::credential_providers";
    "providers::translate_standard_request_header";
    "providers::shaped_dummy_value";
    "providers/openai::dummy_value";
    "providers/openai::translate_request_header";
    "providers/openai::request_header_value";
    "providers/openai::insert_request_header";
    "providers/openai::host_binding";
    "providers/openai::openai_api_key_prefix";
    "providers/github::dummy_value";
    "providers/github::request_header_value";
    "providers/github::insert_request_header";
    "providers/github::translate_request_header";
    "providers/github::github_cloud_binding";
    "providers/github::github_enterprise_binding";
    "providers/github::github_cloud_host";
    "providers/github::github_token_prefix";
    "providers/github::github_host_hint";
    "destination::CredentialDestinationScheme::as_str";
    "destination::CredentialDestinationScheme::default_port";
    "destination::parse_file_route"; "destination::parse";
    "destination::is_wildcard";
    "destination::bypasses_proxy_with_local_binding";
    "destination::matches_host"; "destination::matches_hostname";
    "destination::requires_mitm";
    "destination::requires_http_interception";
    "destination::matches_request";
    "replacement::replace_child_env_dummies";
    "replacement::generated_dummy_ranges";
    "replacement::Replacements::add";
    "replacement::Replacements::masked";
    "replacement::Replacements::render" ]

let deepened_count = List.length deepened_bodies
