(* Completeness deepening round 11: plan-only residual /
   network-proxy MITM hook compile+evaluate surface (2026-12-24).

   Census at 02334041 vs upstream 52baeae: remaining plan-only 0
   (round 4), exact-name network-proxy census 845/845 (round 6),
   http_proxy.rs deepened round 9, socks5.rs round 10 -- but
   mitm_hook.rs (1,581 lines; 929 non-test) was only reached
   through renamed projections (codex_proxy_upstream_policy
   config-validation / pattern-matcher / jwt-binding summaries)
   and round-8 evaluate_mitm_hook_request.  Its compile and
   evaluation bodies had no executable semantic body under the
   upstream names.

   This module transcribes those bodies semantic 1:1 under
   upstream names: MitmHookConfig/Match/Actions/InjectedHeader/
   Body config shapes, MitmHook/Matcher/QueryConstraint/
   HeaderConstraint/Actions, JwtHookBinding (Debug non-exhaustive,
   PartialEq exact_path + grant ptr_eq, active_grant,
   matches_guest single Bearer alias), ResolvedInjectedHeader/
   SecretSource, PathMatcher/ValueMatcher/CompiledGlobMatcher
   (Debug pattern-only, PartialEq pattern-only, is_match),
   bind_jwt, MitmHookOrigin, HookEvaluation,
   validate_mitm_hook_config, compile_mitm_hooks (real env /
   secret-file read with 64 KiB bound + trim),
   StrippedAuthorization, evaluate_mitm_hooks (first match,
   environment binding gate, alias-digest HookedHostNoMatch
   guard), compile_mitm_hooks_with_resolvers,
   compile_injected_header, hook_matches, query_matches
   (single-value rule), headers_match (single value, comma/glob
   rule, empty allowed = presence), path_matches,
   compile_path_matchers / compile_value_matchers /
   parse_matcher_pattern (pattern:/literal: prefixes),
   compile_glob_matcher (globset: backslash_escape,
   literal_separator for paths only), normalize_hook_host,
   normalize_methods (standard-method case folding, extension
   methods case-preserved), validate_query_constraints,
   normalize_query_name, validate_header_constraints,
   validate_strip_request_headers, validate_injected_headers
   (User-Agent refusal, placeholder header denylist),
   parse_header_name, parse_secret_file.  authorization_path.rs
   is_safe_for_authorization and policy.rs normalize_host are
   reused copy-style from existing occx modules; sha256 from
   codex_linux_helper_mounts.  No ococ library linking; ococ
   has no network proxy (overlap registered only).

   Host effects enter as injected inputs at the upstream call
   boundary: AwsSigV4Config/BodySecretSubstitutionConfig
   validate+compile, validate_guest_placeholders, env/file
   resolvers (real defaults in compile_mitm_hooks), grant
   liveness (Weak upgrade + is_active modeled as a shared cell).
   Live TLS/MITM stream execution remains unverified on this
   Linux host (platform_verified = false), not claimed executed.
   Globset error wording after the upstream
   [invalid glob pattern %S: ] prefix is approximated (the
   globset crate's Display is not transcribed); match semantics
   (star / question / classes do not cross [/] under literal_separator,
   ** crosses, {a,b} alternates, backslash escape) are exact. *)

let platform_verified = false

module Dm = Codex_domain_matcher
module Rp = Codex_network_proxy_request_policy

let normalize_host = Dm.normalize_host
let is_safe_for_authorization = Rp.is_safe_for_authorization
let sha256_hex = Codex_linux_helper_mounts.sha256_hex

let pattern_prefix = "pattern:"
let literal_prefix = "literal:"

let starts_with s prefix =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let strip_prefix s prefix =
  if starts_with s prefix then
    Some
      (String.sub s (String.length prefix)
         (String.length s - String.length prefix))
  else None

let trim s =
  let n = String.length s in
  let i = ref 0 and j = ref n in
  while !i < n && (s.[!i] = ' ' || s.[!i] = '\t' || s.[!i] = '\n'
                   || s.[!i] = '\r') do
    incr i
  done;
  while !j > !i
        && (s.[!j - 1] = ' ' || s.[!j - 1] = '\t' || s.[!j - 1] = '\n'
            || s.[!j - 1] = '\r')
  do
    decr j
  done;
  String.sub s !i (!j - !i)

(* anyhow context chain rendering: outer context first, as
   [{context}: {source}] (anyhow Debug/Display of a context
   error in the call sites that format it). *)
let with_context context = function
  | Ok _ as ok -> ok
  | Error e -> Error (context ^ ": " ^ e)

let rust_debug_string s = Printf.sprintf "%S" s

(* ---- config shapes (serde defaults: every field default) ---- *)

type mitm_hook_body_config = Body_config of string
(* serde_json::Value rendered opaquely; only presence is read. *)

type injected_header_config = {
  cfg_placeholder : string option;
  cfg_name : string;
  cfg_secret_env_var : string option;
  cfg_secret_file : string option;
  cfg_prefix : string option;
}

let default_injected_header_config =
  { cfg_placeholder = None; cfg_name = ""; cfg_secret_env_var = None;
    cfg_secret_file = None; cfg_prefix = None }

type mitm_hook_match_config = {
  cfg_schemes : string list;
  cfg_ports : int list;
  cfg_methods : string list;
  cfg_path_prefixes : string list;
  cfg_query : (string * string list) list; (* BTreeMap order *)
  cfg_headers : (string * string list) list;
  cfg_body : mitm_hook_body_config option;
}

let default_mitm_hook_match_config =
  { cfg_schemes = []; cfg_ports = []; cfg_methods = [];
    cfg_path_prefixes = []; cfg_query = []; cfg_headers = [];
    cfg_body = None }

(* AwsSigV4Config / BodySecretSubstitutionConfig are opaque
   here: only validate()/compile() at the boundary. *)
type mitm_hook_actions_config = {
  cfg_body_secret_substitution : string option;
  cfg_aws_sigv4 : string option;
  cfg_strip_request_headers : string list;
  cfg_inject_request_headers : injected_header_config list;
}

let default_mitm_hook_actions_config =
  { cfg_body_secret_substitution = None; cfg_aws_sigv4 = None;
    cfg_strip_request_headers = []; cfg_inject_request_headers = [] }

type mitm_hook_config = {
  cfg_host : string;
  cfg_matcher : mitm_hook_match_config;
  cfg_actions : mitm_hook_actions_config;
}

let default_mitm_hook_config =
  { cfg_host = ""; cfg_matcher = default_mitm_hook_match_config;
    cfg_actions = default_mitm_hook_actions_config }

(* NetworkProxyConfig projection: only the two fields
   mitm_hook.rs reads. *)
type network_proxy_config = {
  np_mitm : bool;
  np_mitm_hooks : mitm_hook_config list;
}

(* ---- compiled shapes ---- *)

(* JwtBearerGrant projection: alias + generation liveness.
   Weak upgrade failure and revoke both read as inactive. *)
type jwt_bearer_grant = {
  grant_id : int;
  grant_alias : string;
  grant_active : bool ref;
  grant_alive : bool ref;
}

let make_jwt_bearer_grant ~id ~alias =
  { grant_id = id; grant_alias = alias; grant_active = ref true;
    grant_alive = ref true }

let grant_is_active grant = !(grant.grant_active)

type jwt_hook_binding = {
  binding_grant : jwt_bearer_grant;
  binding_alias_digest : string; (* sha256 hex of alias *)
  binding_exact_path : string;
}

(* Debug: debug_struct("JwtHookBinding").finish_non_exhaustive() *)
let jwt_hook_binding_debug _binding = "JwtHookBinding { .. }"

(* PartialEq: exact_path + Weak::ptr_eq (same grant identity;
   alias_digest deliberately not compared). *)
let jwt_hook_binding_eq a b =
  a.binding_exact_path = b.binding_exact_path
  && a.binding_grant.grant_id = b.binding_grant.grant_id

let active_grant binding =
  if !(binding.binding_grant.grant_alive)
     && grant_is_active binding.binding_grant
  then Some binding.binding_grant
  else None

type secret_source = Env_var of string | File of string

type resolved_injected_header = {
  resolved_placeholder : string option;
  resolved_name : string; (* canonical lowercase HeaderName *)
  resolved_value : string; (* sensitive HeaderValue *)
  resolved_source : secret_source;
}

type mitm_hook_body_matcher = { body_raw : string }

(* ---- globset matcher ---- *)

type glob_token =
  | Glob_lit of char
  | Glob_star (* * : any run, no [/] if literal_separator *)
  | Glob_double_star (* ** : any run incl. [/] *)
  | Glob_question (* ? : one char, no [/] if literal_separator *)
  | Glob_class of bool * (char * char) list (* negated, ranges *)
  | Glob_alt of glob_token list list

type compiled_glob_matcher = {
  glob_pattern : string;
  glob_literal_separator : bool;
  glob_tokens : glob_token list;
}

let compiled_glob_matcher_debug m =
  Printf.sprintf "CompiledGlobMatcher { pattern: %S }" m.glob_pattern

let compiled_glob_matcher_eq a b = a.glob_pattern = b.glob_pattern

let rec glob_tokens_match literal_separator tokens s pos =
  match tokens with
  | [] -> pos = String.length s
  | Glob_lit c :: rest ->
      pos < String.length s && s.[pos] = c
      && glob_tokens_match literal_separator rest s (pos + 1)
  | Glob_question :: rest ->
      pos < String.length s
      && (not literal_separator || s.[pos] <> '/')
      && glob_tokens_match literal_separator rest s (pos + 1)
  | Glob_class (negated, ranges) :: rest ->
      pos < String.length s
      && (not literal_separator || s.[pos] <> '/')
      && (List.exists
            (fun (lo, hi) -> s.[pos] >= lo && s.[pos] <= hi)
            ranges
          <> negated)
      && glob_tokens_match literal_separator rest s (pos + 1)
  | Glob_star :: rest ->
      let rec try_at p =
        glob_tokens_match literal_separator rest s p
        || (p < String.length s
            && (not literal_separator || s.[p] <> '/')
            && try_at (p + 1))
      in
      try_at pos
  | Glob_double_star :: Glob_lit '/' :: rest ->
      (* [**/] also matches zero directories. *)
      glob_tokens_match literal_separator rest s pos
      || glob_tokens_match literal_separator
           (Glob_double_star :: rest) s pos
  | Glob_double_star :: rest ->
      let rec try_at p =
        glob_tokens_match literal_separator rest s p
        || (p < String.length s && try_at (p + 1))
      in
      try_at pos
  | Glob_alt alts :: rest ->
      List.exists
        (fun alt ->
          glob_tokens_match literal_separator (alt @ rest) s pos)
        alts

let compiled_glob_is_match m candidate =
  glob_tokens_match m.glob_literal_separator m.glob_tokens candidate 0

(* GlobBuilder parse: backslash_escape(true).  Errors keep the
   upstream prefix; the globset Display tail is approximated. *)
let ( let* ) = Result.bind

let parse_glob_tokens pattern =
  let n = String.length pattern in
  let rec parse i stop_chars : (glob_token list * int, string) result =
    (* returns (tokens, next_index) *)
    if i >= n || List.mem pattern.[i] stop_chars then Ok ([], i)
    else
      match pattern.[i] with
      | '\\' ->
          if i + 1 >= n then Error "dangling '\\'"
          else
            let* rest, j = parse (i + 2) stop_chars in
            Ok (Glob_lit pattern.[i + 1] :: rest, j)
      | '*' ->
          if i + 1 < n && pattern.[i + 1] = '*' then
            let* rest, j = parse (i + 2) stop_chars in
            Ok (Glob_double_star :: rest, j)
          else
            let* rest, j = parse (i + 1) stop_chars in
            Ok (Glob_star :: rest, j)
      | '?' ->
          let* rest, j = parse (i + 1) stop_chars in
          Ok (Glob_question :: rest, j)
      | '[' -> (
          match parse_class (i + 1) with
          | Error _ as e -> e
          | Ok (token, j) ->
              let* rest, k = parse j stop_chars in
              Ok (token :: rest, k))
      | '{' -> (
          match parse_alts (i + 1) with
          | Error _ as e -> e
          | Ok (alts, j) ->
              let* rest, k = parse j stop_chars in
              Ok (Glob_alt alts :: rest, k))
      | c ->
          let* rest, j = parse (i + 1) stop_chars in
          Ok (Glob_lit c :: rest, j)
  and parse_class i =
    let negated, i =
      if i < n && (pattern.[i] = '!' || pattern.[i] = '^') then
        (true, i + 1)
      else (false, i)
    in
    let rec items i first acc =
      if i >= n then Error "unclosed character class"
      else if pattern.[i] = ']' && not first then
        Ok (Glob_class (negated, List.rev acc), i + 1)
      else
        let lo, i =
          if pattern.[i] = '\\' && i + 1 < n then (pattern.[i + 1], i + 2)
          else (pattern.[i], i + 1)
        in
        if i + 1 < n && pattern.[i] = '-' && pattern.[i + 1] <> ']' then
          let hi, j =
            if pattern.[i + 1] = '\\' && i + 2 < n then
              (pattern.[i + 2], i + 3)
            else (pattern.[i + 1], i + 2)
          in
          if hi < lo then Error "invalid character range"
          else items j false ((lo, hi) :: acc)
        else items i false ((lo, lo) :: acc)
    in
    items i true []
  and parse_alts i =
    let rec collect i acc =
      match parse i [ ','; '}' ] with
      | Error _ as e -> e
      | Ok (tokens, j) ->
          if j >= n then Error "unclosed alternates"
          else if pattern.[j] = ',' then collect (j + 1) (tokens :: acc)
          else Ok (List.rev (tokens :: acc), j + 1)
    in
    collect i []
  in
  match parse 0 [] with
  | Ok (tokens, _) -> Ok tokens
  | Error _ as e -> e

let compile_glob_matcher pattern literal_separator =
  match parse_glob_tokens pattern with
  | Ok tokens ->
      Ok
        { glob_pattern = pattern;
          glob_literal_separator = literal_separator;
          glob_tokens = tokens }
  | Error e ->
      Error
        (Printf.sprintf "invalid glob pattern %s: %s"
           (rust_debug_string pattern) e)

type path_matcher = Prefix of string | Glob of compiled_glob_matcher
type value_matcher = Exact of string | Value_glob of compiled_glob_matcher

let path_matcher_matches matcher candidate =
  match matcher with
  | Prefix prefix -> starts_with candidate prefix
  | Glob glob -> compiled_glob_is_match glob candidate

let value_matcher_matches matcher candidate =
  match matcher with
  | Exact value -> value = candidate
  | Value_glob glob -> compiled_glob_is_match glob candidate

type query_constraint = {
  query_name : string;
  query_allowed_values : value_matcher list;
}

type header_constraint = {
  header_name : string;
  header_allowed_values : value_matcher list;
}

type mitm_hook_matcher = {
  matcher_schemes : string list;
  matcher_ports : int list;
  matcher_methods : string list;
  matcher_path_prefixes : path_matcher list;
  matcher_query : query_constraint list;
  matcher_headers : header_constraint list;
  matcher_body : mitm_hook_body_matcher option;
}

type mitm_hook_actions = {
  mutable actions_jwt : jwt_hook_binding option;
  actions_body_secret_substitution : string option;
  actions_aws_sigv4 : string option;
  actions_strip_request_headers : string list;
  actions_inject_request_headers : resolved_injected_header list;
}

type mitm_hook = {
  hook_host : string;
  hook_matcher : mitm_hook_matcher;
  hook_actions : mitm_hook_actions;
  mutable hook_jwt_by_environment : (string * jwt_hook_binding) list;
}

type mitm_hooks_by_host = (string * mitm_hook list) list

(* Request projection: method, uri path/query, header values by
   canonical name, StrippedAuthorization extension presence. *)
type request = {
  req_method : string;
  req_path : string;
  req_query : string option;
  req_headers : (string * string list) list;
  req_stripped_authorization : bool;
}

let make_request ?(query = None) ?(headers = [])
    ?(stripped_authorization = false) ~method_ ~path () =
  { req_method = method_; req_path = path; req_query = query;
    req_headers = headers;
    req_stripped_authorization = stripped_authorization }

let header_values req name =
  match List.assoc_opt name req.req_headers with
  | Some values -> values
  | None -> []

let authorization = "authorization"
let user_agent = "user-agent"

(* JwtHookBinding::matches_guest: exactly one Authorization
   header, Bearer scheme, token == grant alias (Weak upgrade;
   is_active not consulted here). *)
let matches_guest binding req =
  match header_values req authorization with
  | [ value ] -> (
      match strip_prefix value "Bearer " with
      | Some token ->
          !(binding.binding_grant.grant_alive)
          && token = binding.binding_grant.grant_alias
      | None -> false)
  | _ -> false

(* ---- matcher compilation helpers ---- *)

type matcher_pattern = Literal of string | Glob_pattern of string

let parse_matcher_pattern pattern =
  match strip_prefix pattern literal_prefix with
  | Some literal -> Ok (Literal literal)
  | None -> (
      match strip_prefix pattern pattern_prefix with
      | None -> Ok (Literal pattern)
      | Some "" -> Error "glob pattern must not be empty"
      | Some glob -> Ok (Glob_pattern glob))

let compile_path_matchers path_prefixes =
  let rec go = function
    | [] -> Ok []
    | prefix :: rest -> (
        match parse_matcher_pattern prefix with
        | Error _ as e -> e
        | Ok (Literal "") ->
            Error "path_prefixes must not contain empty entries"
        | Ok (Literal literal) -> (
            match go rest with
            | Ok tail -> Ok (Prefix literal :: tail)
            | Error _ as e -> e)
        | Ok (Glob_pattern glob) -> (
            match compile_glob_matcher glob true with
            | Error _ as e -> e
            | Ok compiled -> (
                match go rest with
                | Ok tail -> Ok (Glob compiled :: tail)
                | Error _ as e -> e)))
  in
  go path_prefixes

let compile_value_matchers values =
  let rec go = function
    | [] -> Ok []
    | value :: rest -> (
        match parse_matcher_pattern value with
        | Error _ as e -> e
        | Ok (Literal literal) -> (
            match go rest with
            | Ok tail -> Ok (Exact literal :: tail)
            | Error _ as e -> e)
        | Ok (Glob_pattern glob) -> (
            match compile_glob_matcher glob false with
            | Error _ as e -> e
            | Ok compiled -> (
                match go rest with
                | Ok tail -> Ok (Value_glob compiled :: tail)
                | Error _ as e -> e)))
  in
  go values

let normalize_hook_host host =
  let normalized = normalize_host host in
  if normalized = "" then Error "host must not be empty"
  else if String.contains normalized '*' then
    Error "MITM hook hosts must be exact hosts and cannot contain wildcards"
  else Ok normalized

let normalize_methods methods =
  let standard =
    [ "GET"; "HEAD"; "POST"; "PUT"; "DELETE"; "CONNECT"; "OPTIONS";
      "TRACE"; "PATCH" ]
  in
  let rec go = function
    | [] -> Ok []
    | method_ :: rest ->
        let method_ = trim method_ in
        if method_ = "" then Error "methods must not contain empty entries"
        else
          let normalized =
            match
              List.find_opt
                (fun name ->
                  String.lowercase_ascii name
                  = String.lowercase_ascii method_)
                standard
            with
            | Some name -> name
            | None -> method_
          in
          (match go rest with
           | Ok tail -> Ok (normalized :: tail)
           | Error _ as e -> e)
  in
  go methods

let normalize_query_name name =
  if name = "" then Error "query keys must not be empty" else Ok name

(* HeaderName::from_bytes: RFC token, canonical lowercase. *)
let is_valid_header_name name =
  name <> ""
  && String.for_all
       (fun c ->
         (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
         || (c >= '0' && c <= '9')
         || String.contains "!#$%&'*+-.^_`|~" c)
       name

let parse_header_name name =
  if is_valid_header_name name then Ok (String.lowercase_ascii name)
  else
    Error
      (Printf.sprintf "invalid header name %s: invalid header name"
         (rust_debug_string name))

(* HeaderValue::from_str: visible ASCII, space, tab, obs-text. *)
let header_value_valid value =
  String.for_all
    (fun c ->
      let code = Char.code c in
      code = 9 || (code >= 32 && code <> 127))
    value

let parse_header_value value =
  if header_value_valid value then Ok value
  else Error "invalid header value"

let parse_secret_file path =
  if trim path = "" then Error "secret_file must not be empty"
  else if not (starts_with path "/") then
    Error
      (Printf.sprintf "secret_file must be an absolute path: %s"
         (rust_debug_string path))
  else Ok path

let validate_query_constraints query =
  let rec go = function
    | [] -> Ok ()
    | (name, values) :: rest -> (
        match normalize_query_name name with
        | Error _ as e -> e
        | Ok "" -> Error "query keys must not be empty"
        | Ok _ ->
            if values = [] then
              Error
                (Printf.sprintf
                   "query key %s must list at least one allowed value"
                   (rust_debug_string name))
            else
              match
                with_context
                  (Printf.sprintf "invalid matcher for query key %s"
                     (rust_debug_string name))
                  (compile_value_matchers values)
              with
              | Error _ as e -> e
              | Ok _ -> go rest)
  in
  go query

let validate_header_constraints headers =
  let rec go = function
    | [] -> Ok ()
    | (name, values) :: rest -> (
        match parse_header_name name with
        | Error _ as e -> e
        | Ok _ -> (
            match
              with_context
                (Printf.sprintf "invalid matcher for header %s"
                   (rust_debug_string name))
                (compile_value_matchers values)
            with
            | Error _ as e -> e
            | Ok _ -> go rest))
  in
  go headers

let validate_strip_request_headers header_names =
  let rec go = function
    | [] -> Ok ()
    | name :: rest -> (
        match parse_header_name name with
        | Error _ as e -> e
        | Ok _ -> go rest)
  in
  go header_names

let validate_injected_headers headers =
  let rec go = function
    | [] -> Ok ()
    | header :: rest -> (
        match parse_header_name header.cfg_name with
        | Error _ as e -> e
        | Ok name ->
            if name = user_agent then
              Error "proxy secrets cannot be injected into User-Agent"
            else
              let placeholder_check =
                match header.cfg_placeholder with
                | None -> Ok ()
                | Some placeholder ->
                    if placeholder = ""
                       || List.mem name
                            [ "host"; "content-length";
                              "transfer-encoding"; "connection";
                              "trailer"; "upgrade" ]
                    then
                      Error
                        "invalid secret substitution header or placeholder"
                    else
                      (match parse_header_value placeholder with
                       | Ok _ -> Ok ()
                       | Error _ as e -> e)
              in
              (match placeholder_check with
               | Error _ as e -> e
               | Ok () -> (
                   match
                     (header.cfg_secret_env_var, header.cfg_secret_file)
                   with
                   | Some secret_env_var, None ->
                       if trim secret_env_var = "" then
                         Error "secret_env_var must not be empty"
                       else go rest
                   | None, Some secret_file -> (
                       match parse_secret_file secret_file with
                       | Error _ as e -> e
                       | Ok _ -> go rest)
                   | _ ->
                       Error
                         "expected exactly one of secret_env_var or \
                          secret_file")))
  in
  go headers

(* ---- validate / compile ---- *)

type hook_compile_ops = {
  validate_aws_sigv4 : string -> (unit, string) result;
  validate_body_secret_substitution : string -> (unit, string) result;
  compile_aws_sigv4 :
    resolve_env:(string -> string option) ->
    read_secret_file:(string -> (string, string) result) ->
    string -> (string, string) result;
  compile_body_secret_substitution :
    resolve_env:(string -> string option) ->
    read_secret_file:(string -> (string, string) result) ->
    string -> (string, string) result;
  validate_guest_placeholders : string list -> (unit, string) result;
}

let default_hook_compile_ops =
  { validate_aws_sigv4 = (fun _ -> Ok ());
    validate_body_secret_substitution = (fun _ -> Ok ());
    compile_aws_sigv4 =
      (fun ~resolve_env:_ ~read_secret_file:_ cfg -> Ok cfg);
    compile_body_secret_substitution =
      (fun ~resolve_env:_ ~read_secret_file:_ cfg -> Ok cfg);
    validate_guest_placeholders = (fun _ -> Ok ()) }

let validate_mitm_hook_config ops config =
  let hooks = config.np_mitm_hooks in
  if hooks = [] then Ok ()
  else if not config.np_mitm then
    Error "network.mitm_hooks requires network.mitm = true"
  else
    let rec go index = function
      | [] -> Ok ()
      | hook :: rest -> (
          let ctx field =
            Printf.sprintf "invalid network.mitm_hooks[%d].%s" index field
          in
          match
            with_context (ctx "host") (normalize_hook_host hook.cfg_host)
          with
          | Error _ as e -> e
          | Ok host ->
              if
                List.exists
                  (fun scheme ->
                    String.lowercase_ascii scheme <> "http"
                    && String.lowercase_ascii scheme <> "https")
                  hook.cfg_matcher.cfg_schemes
                || List.mem 0 hook.cfg_matcher.cfg_ports
              then
                Error
                  "MITM hook schemes must be HTTP/HTTPS and ports must \
                   be nonzero"
              else
                match
                  with_context (ctx "match.methods")
                    (normalize_methods hook.cfg_matcher.cfg_methods)
                with
                | Error _ as e -> e
                | Ok [] ->
                    Error
                      (Printf.sprintf
                         "network.mitm_hooks[%d].match.methods must not \
                          be empty"
                         index)
                | Ok _ -> (
                    match
                      with_context (ctx "match.path_prefixes")
                        (compile_path_matchers
                           hook.cfg_matcher.cfg_path_prefixes)
                    with
                    | Error _ as e -> e
                    | Ok [] ->
                        Error
                          (Printf.sprintf
                             "network.mitm_hooks[%d].match.path_prefixes \
                              must not be empty"
                             index)
                    | Ok _ -> (
                        match hook.cfg_matcher.cfg_body with
                        | Some _ ->
                            Error
                              (Printf.sprintf
                                 "network.mitm_hooks[%d].match.body is \
                                  reserved for a future release and is \
                                  not yet supported"
                                 index)
                        | None -> (
                            let steps =
                              [ (fun () ->
                                  with_context (ctx "match.query")
                                    (validate_query_constraints
                                       hook.cfg_matcher.cfg_query));
                                (fun () ->
                                  with_context (ctx "match.headers")
                                    (validate_header_constraints
                                       hook.cfg_matcher.cfg_headers));
                                (fun () ->
                                  with_context
                                    (ctx "actions.strip_request_headers")
                                    (validate_strip_request_headers
                                       hook.cfg_actions
                                         .cfg_strip_request_headers));
                                (fun () ->
                                  match hook.cfg_actions.cfg_aws_sigv4 with
                                  | None -> Ok ()
                                  | Some signing ->
                                      ops.validate_aws_sigv4 signing);
                                (fun () ->
                                  match
                                    hook.cfg_actions
                                      .cfg_body_secret_substitution
                                  with
                                  | None -> Ok ()
                                  | Some substitution ->
                                      ops
                                        .validate_body_secret_substitution
                                        substitution);
                                (fun () ->
                                  with_context
                                    (ctx "actions.inject_request_headers")
                                    (validate_injected_headers
                                       hook.cfg_actions
                                         .cfg_inject_request_headers)) ]
                            in
                            let rec run = function
                              | [] ->
                                  if host = "" then
                                    Error
                                      (Printf.sprintf
                                         "network.mitm_hooks[%d].host \
                                          must not be empty"
                                         index)
                                  else go (index + 1) rest
                              | step :: tail -> (
                                  match step () with
                                  | Error _ as e -> e
                                  | Ok () -> run tail)
                            in
                            run steps))))
    in
    go 0 hooks

let compile_injected_header ~resolve_env_var ~read_secret_file header =
  match parse_header_name header.cfg_name with
  | Error _ as e -> e
  | Ok name -> (
      let secret_source =
        match (header.cfg_secret_env_var, header.cfg_secret_file) with
        | Some env_var, None -> (
            match resolve_env_var env_var with
            | None ->
                Error
                  (Printf.sprintf
                     "missing required environment variable %s" env_var)
            | Some value -> Ok (value, Env_var env_var))
        | None, Some secret_file -> (
            match parse_secret_file secret_file with
            | Error _ as e -> e
            | Ok path -> (
                match read_secret_file path with
                | Error _ as e -> e
                | Ok value -> Ok (value, File path)))
        | _ ->
            Error "expected exactly one of secret_env_var or secret_file"
      in
      match secret_source with
      | Error _ as e -> e
      | Ok (secret, source) ->
          let prefix =
            match header.cfg_prefix with Some p -> p | None -> ""
          in
          (match
             with_context
               (Printf.sprintf "invalid value for injected header %s"
                  header.cfg_name)
               (parse_header_value (prefix ^ secret))
           with
           | Error _ as e -> e
           | Ok value -> (
               let placeholder =
                 match header.cfg_placeholder with
                 | None -> Ok None
                 | Some p -> (
                     match parse_header_value p with
                     | Ok v -> Ok (Some v)
                     | Error _ as e -> e)
               in
               match placeholder with
               | Error _ as e -> e
               | Ok placeholder ->
                   Ok
                     { resolved_placeholder = placeholder;
                       resolved_name = name; resolved_value = value;
                       resolved_source = source })))

let map_result f list =
  let rec go = function
    | [] -> Ok []
    | x :: rest -> (
        match f x with
        | Error _ as e -> e
        | Ok y -> (
            match go rest with
            | Ok tail -> Ok (y :: tail)
            | Error _ as e -> e))
  in
  go list

let compile_mitm_hooks_with_resolvers ops config ~resolve_env_var
    ~read_secret_file =
  match validate_mitm_hook_config ops config with
  | Error _ as e -> e
  | Ok () ->
      let compile_hook hook =
        match normalize_hook_host hook.cfg_host with
        | Error _ as e -> e
        | Ok host -> (
            match normalize_methods hook.cfg_matcher.cfg_methods with
            | Error _ as e -> e
            | Ok methods -> (
                match
                  compile_path_matchers hook.cfg_matcher.cfg_path_prefixes
                with
                | Error _ as e -> e
                | Ok path_prefixes -> (
                    match
                      map_result
                        (fun (name, values) ->
                          match normalize_query_name name with
                          | Error _ as e -> e
                          | Ok name -> (
                              match compile_value_matchers values with
                              | Error _ as e -> e
                              | Ok allowed ->
                                  Ok
                                    { query_name = name;
                                      query_allowed_values = allowed }))
                        hook.cfg_matcher.cfg_query
                    with
                    | Error _ as e -> e
                    | Ok query -> (
                        match
                          map_result
                            (fun (name, values) ->
                              match parse_header_name name with
                              | Error _ as e -> e
                              | Ok name -> (
                                  match compile_value_matchers values with
                                  | Error _ as e -> e
                                  | Ok allowed ->
                                      Ok
                                        { header_name = name;
                                          header_allowed_values = allowed }))
                            hook.cfg_matcher.cfg_headers
                        with
                        | Error _ as e -> e
                        | Ok headers -> (
                            match
                              map_result parse_header_name
                                hook.cfg_actions.cfg_strip_request_headers
                            with
                            | Error _ as e -> e
                            | Ok strip -> (
                                match
                                  map_result
                                    (fun header ->
                                      with_context
                                        (Printf.sprintf
                                           "failed to compile injected \
                                            header %s"
                                           header.cfg_name)
                                        (compile_injected_header
                                           ~resolve_env_var
                                           ~read_secret_file header))
                                    hook.cfg_actions
                                      .cfg_inject_request_headers
                                with
                                | Error _ as e -> e
                                | Ok inject -> (
                                    let substitution =
                                      match
                                        hook.cfg_actions
                                          .cfg_body_secret_substitution
                                      with
                                      | None -> Ok None
                                      | Some cfg -> (
                                          match
                                            ops
                                              .compile_body_secret_substitution
                                              ~resolve_env:resolve_env_var
                                              ~read_secret_file cfg
                                          with
                                          | Ok v -> Ok (Some v)
                                          | Error _ as e -> e)
                                    in
                                    let aws =
                                      match hook.cfg_actions.cfg_aws_sigv4 with
                                      | None -> Ok None
                                      | Some cfg -> (
                                          match
                                            ops.compile_aws_sigv4
                                              ~resolve_env:resolve_env_var
                                              ~read_secret_file cfg
                                          with
                                          | Ok v -> Ok (Some v)
                                          | Error _ as e -> e)
                                    in
                                    match (substitution, aws) with
                                    | Error _ as e, _ -> e
                                    | _, (Error _ as e) -> e
                                    | Ok substitution, Ok aws ->
                                        Ok
                                          { hook_host = host;
                                            hook_jwt_by_environment = [];
                                            hook_matcher =
                                              { matcher_schemes =
                                                  List.map
                                                    String.lowercase_ascii
                                                    hook.cfg_matcher
                                                      .cfg_schemes;
                                                matcher_ports =
                                                  hook.cfg_matcher
                                                    .cfg_ports;
                                                matcher_methods = methods;
                                                matcher_path_prefixes =
                                                  path_prefixes;
                                                matcher_query = query;
                                                matcher_headers = headers;
                                                matcher_body = None };
                                            hook_actions =
                                              { actions_jwt = None;
                                                actions_body_secret_substitution =
                                                  substitution;
                                                actions_aws_sigv4 = aws;
                                                actions_strip_request_headers =
                                                  strip;
                                                actions_inject_request_headers =
                                                  inject } })))))))
      in
      (match map_result compile_hook config.np_mitm_hooks with
       | Error _ as e -> e
       | Ok compiled ->
           let hooks_by_host =
             List.fold_left
               (fun acc hook ->
                 match List.assoc_opt hook.hook_host acc with
                 | Some existing ->
                     (hook.hook_host, existing @ [ hook ])
                     :: List.remove_assoc hook.hook_host acc
                 | None -> acc @ [ (hook.hook_host, [ hook ]) ])
               [] compiled
           in
           let signers =
             List.filter_map
               (fun hook -> hook.hook_actions.actions_aws_sigv4)
               compiled
           in
           (match ops.validate_guest_placeholders signers with
            | Error _ as e -> e
            | Ok () -> Ok hooks_by_host))

(* compile_mitm_hooks: env::var / secret file (take 65_537,
   read_to_string, > 64 KiB refusal, trim). *)
let read_secret_file_real path =
  try
    let ic = open_in_bin path in
    let buf = Buffer.create 256 in
    (try
       while Buffer.length buf < 65_537 do
         Buffer.add_channel buf ic
           (min 8192 (65_537 - Buffer.length buf))
       done
     with End_of_file -> ());
    close_in ic;
    let value = Buffer.contents buf in
    if String.length value > 65_536 then
      Error "proxy secret file exceeds 64 KiB"
    else Ok (trim value)
  with Sys_error _ -> Error "failed to read proxy secret file"

let compile_mitm_hooks ops config =
  compile_mitm_hooks_with_resolvers ops config
    ~resolve_env_var:Sys.getenv_opt
    ~read_secret_file:read_secret_file_real

(* ---- match / evaluate ---- *)

let path_matches path_prefixes path =
  List.exists (fun m -> path_matcher_matches m path) path_prefixes

let form_urlencoded_parse query =
  if query = "" then []
  else
    let decode s =
      let buf = Buffer.create (String.length s) in
      let rec go i =
        if i < String.length s then
          match s.[i] with
          | '+' ->
              Buffer.add_char buf ' ';
              go (i + 1)
          | '%' when i + 2 < String.length s -> (
              let hex c =
                if c >= '0' && c <= '9' then Char.code c - Char.code '0'
                else if c >= 'a' && c <= 'f' then
                  Char.code c - Char.code 'a' + 10
                else if c >= 'A' && c <= 'F' then
                  Char.code c - Char.code 'A' + 10
                else -1
              in
              let hi = hex s.[i + 1] and lo = hex s.[i + 2] in
              if hi >= 0 && lo >= 0 then begin
                Buffer.add_char buf (Char.chr ((hi lsl 4) lor lo));
                go (i + 3)
              end
              else begin
                Buffer.add_char buf '%';
                go (i + 1)
              end)
          | c ->
              Buffer.add_char buf c;
              go (i + 1)
      in
      go 0;
      Buffer.contents buf
    in
    List.filter_map
      (fun pair ->
        if pair = "" then None
        else
          match String.index_opt pair '=' with
          | Some i ->
              Some
                ( decode (String.sub pair 0 i),
                  decode
                    (String.sub pair (i + 1)
                       (String.length pair - i - 1)) )
          | None -> Some (decode pair, ""))
      (String.split_on_char '&' query)

let query_matches query_constraints req =
  if query_constraints = [] then true
  else
    let actual_query =
      match req.req_query with Some q -> q | None -> ""
    in
    let actual_values =
      List.fold_left
        (fun acc (name, value) ->
          match List.assoc_opt name acc with
          | Some existing ->
              (name, existing @ [ value ]) :: List.remove_assoc name acc
          | None -> acc @ [ (name, [ value ]) ])
        [] (form_urlencoded_parse actual_query)
    in
    List.for_all
      (fun constraint_ ->
        match List.assoc_opt constraint_.query_name actual_values with
        | Some [ candidate ] ->
            List.exists
              (fun allowed -> value_matcher_matches allowed candidate)
              constraint_.query_allowed_values
        | _ -> false)
      query_constraints

let headers_match header_constraints req =
  List.for_all
    (fun constraint_ ->
      match header_values req constraint_.header_name with
      | [] -> false
      | [ candidate ] ->
          if constraint_.header_allowed_values = [] then true
          else
            List.exists
              (fun allowed ->
                (not (String.contains candidate ',')
                 || match allowed with Exact _ -> true | _ -> false)
                && value_matcher_matches allowed candidate)
              constraint_.header_allowed_values
      | _ :: _ :: _ ->
          (* first value present but a second exists: presence-only
             constraints still pass upstream (empty allowed returns
             before the uniqueness check). *)
          constraint_.header_allowed_values = [])
    header_constraints

type mitm_hook_origin = { origin_scheme : string; origin_port : int }

let hook_matches hook req origin =
  if
    (hook.hook_matcher.matcher_schemes <> []
     && not
          (List.mem origin.origin_scheme
             hook.hook_matcher.matcher_schemes))
    || (hook.hook_matcher.matcher_ports <> []
        && not (List.mem origin.origin_port hook.hook_matcher.matcher_ports))
  then false
  else if
    not (List.mem req.req_method hook.hook_matcher.matcher_methods)
  then false
  else if
    (not (is_safe_for_authorization req.req_path))
    || not (path_matches hook.hook_matcher.matcher_path_prefixes req.req_path)
  then false
  else if not (query_matches hook.hook_matcher.matcher_query req) then
    false
  else headers_match hook.hook_matcher.matcher_headers req

(* Debug rendering of compiled actions: injected header values
   are sensitive HeaderValues upstream and never render; only
   the header name and a Sensitive marker appear. *)
let mitm_hook_actions_debug actions =
  let inject =
    String.concat "; "
      (List.map
         (fun header ->
           Printf.sprintf "%s: Sensitive" header.resolved_name)
         actions.actions_inject_request_headers)
  in
  Printf.sprintf "MitmHookActions { strip: [%s], inject: [%s] }"
    (String.concat "; " actions.actions_strip_request_headers)
    inject

type hook_evaluation =
  | No_hooks_for_host
  | Matched of mitm_hook_actions
  | Hooked_host_no_match

let evaluate_mitm_hooks hooks_by_host host req origin environment_id =
  let normalized_host = normalize_host host in
  match List.assoc_opt normalized_host hooks_by_host with
  | None -> No_hooks_for_host
  | Some hooks ->
      let rec go = function
        | [] -> Hooked_host_no_match
        | hook :: rest ->
            if not (hook_matches hook req origin) then go rest
            else
              let binding =
                match environment_id with
                | None -> None
                | Some id -> (
                    match
                      List.assoc_opt id hook.hook_jwt_by_environment
                    with
                    | Some binding
                      when (header_values req authorization <> []
                            || req.req_stripped_authorization)
                           && binding.binding_exact_path = req.req_path
                           && active_grant binding <> None ->
                        Some binding
                    | _ -> None)
              in
              if
                binding = None
                && List.exists
                     (fun h -> h.hook_jwt_by_environment <> [])
                     hooks
                && List.exists
                     (fun header ->
                       match strip_prefix header "Bearer " with
                       | Some token ->
                           let digest = sha256_hex token in
                           List.exists
                             (fun h ->
                               List.exists
                                 (fun (_, b) ->
                                   b.binding_alias_digest = digest)
                                 h.hook_jwt_by_environment)
                             hooks
                       | None -> false)
                     (header_values req authorization)
              then Hooked_host_no_match
              else
                let actions =
                  { hook.hook_actions with actions_jwt = binding }
                in
                Matched actions
      in
      go hooks

(* ---- bind_jwt ---- *)

let bind_jwt hooks environment_id host exact_path grant =
  if
    trim environment_id = ""
    || normalize_host host <> host
    || not (starts_with exact_path "/")
    || (let rec contains_double_slash i =
          i + 1 < String.length exact_path
          && ((exact_path.[i] = '/' && exact_path.[i + 1] = '/')
              || contains_double_slash (i + 1))
        in
        contains_double_slash 0)
    || not
         (String.for_all
            (fun c ->
              (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
              || (c >= '0' && c <= '9')
              || String.contains "/-_.~" c)
            exact_path)
    || not (is_safe_for_authorization exact_path)
  then
    Error
      "JWT binding needs an environment, canonical host and exact safe path"
  else if not (grant_is_active grant) then Error "JWT grant is revoked"
  else begin
    (* Reclaim withdrawn owners on attachment. *)
    List.iter
      (fun (_, host_hooks) ->
        List.iter
          (fun hook ->
            hook.hook_jwt_by_environment <-
              List.filter
                (fun (_, binding) -> active_grant binding <> None)
                hook.hook_jwt_by_environment)
          host_hooks)
      hooks;
    let alias_digest = sha256_hex grant.grant_alias in
    if
      List.exists
        (fun (_, host_hooks) ->
          List.exists
            (fun hook ->
              List.exists
                (fun (_, binding) ->
                  binding.binding_alias_digest = alias_digest)
                hook.hook_jwt_by_environment)
            host_hooks)
        hooks
    then Error "JWT grant is already bound"
    else
      let matching =
        match List.assoc_opt host hooks with
        | None -> []
        | Some host_hooks ->
            List.filter
              (fun hook ->
                path_matches hook.hook_matcher.matcher_path_prefixes
                  exact_path)
              host_hooks
      in
      match matching with
      | [] -> Error "no compiled rule for JWT binding"
      | _ :: _ :: _ ->
          Error
            "JWT binding requires one unambiguous HTTPS rule that only \
             strips Authorization"
      | [ hook ] ->
          let unambiguous =
            (match hook.hook_matcher.matcher_path_prefixes with
             | [ Prefix prefix ] -> (
                 match strip_prefix exact_path prefix with
                 | Some rest ->
                     rest = ""
                     || (String.length prefix > 0
                         && prefix.[String.length prefix - 1] = '/')
                     || starts_with rest "/"
                 | None -> false)
             | _ -> false)
            && hook.hook_matcher.matcher_schemes = [ "https" ]
            && (match hook.hook_matcher.matcher_ports with
                | [ port ] -> port <> 0
                | _ -> false)
            && hook.hook_matcher.matcher_methods <> []
            && not
                 (List.exists
                    (fun m -> m = "TRACE" || m = "CONNECT")
                    hook.hook_matcher.matcher_methods)
            && hook.hook_actions.actions_strip_request_headers
               = [ authorization ]
            && hook.hook_actions.actions_inject_request_headers = []
            && hook.hook_actions.actions_aws_sigv4 = None
            && hook.hook_actions.actions_body_secret_substitution = None
            && not
                 (List.mem_assoc environment_id
                    hook.hook_jwt_by_environment)
          in
          if not unambiguous then
            Error
              "JWT binding requires one unambiguous HTTPS rule that \
               only strips Authorization"
          else begin
            hook.hook_jwt_by_environment <-
              hook.hook_jwt_by_environment
              @ [ ( environment_id,
                    { binding_grant = grant;
                      binding_alias_digest = alias_digest;
                      binding_exact_path = exact_path } ) ];
            Ok ()
          end
  end

let deepened_bodies =
  [ "JwtHookBinding::fmt"; "JwtHookBinding::eq";
    "JwtHookBinding::active_grant"; "JwtHookBinding::matches_guest";
    "CompiledGlobMatcher::fmt"; "CompiledGlobMatcher::eq";
    "CompiledGlobMatcher::is_match"; "bind_jwt";
    "validate_mitm_hook_config"; "compile_mitm_hooks";
    "evaluate_mitm_hooks"; "compile_mitm_hooks_with_resolvers";
    "compile_injected_header"; "hook_matches"; "query_matches";
    "headers_match"; "path_matches"; "PathMatcher::matches";
    "ValueMatcher::matches"; "compile_path_matchers";
    "compile_value_matchers"; "parse_matcher_pattern";
    "compile_glob_matcher"; "normalize_hook_host";
    "normalize_methods"; "validate_query_constraints";
    "normalize_query_name"; "validate_header_constraints";
    "validate_strip_request_headers"; "validate_injected_headers";
    "parse_header_name"; "parse_secret_file" ]

let deepened_count = List.length deepened_bodies
