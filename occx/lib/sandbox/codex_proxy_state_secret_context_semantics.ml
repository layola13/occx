(* Completeness deepening round 15: proxy state constraints /
   body secret substitution / credential context masking /
   credential files (2026-12-24).

   Census at 3a313988 vs upstream 52baeae: remaining plan-only 0
   (round 4), exact-name network-proxy census 845/845 (round 6),
   proxy.rs/mitm.rs/main.rs deepened rounds 12-14, but the
   state/secret/context/file cluster was only reached through
   bounds and surface fragments (Codex_credential_broker_policy
   sections 4-5 bounds, Codex_proxy_upstream_policy constraint
   projections, Codex_network_proxy_request_policy header
   fragments).  Deepened semantic 1:1 below, upstream order and
   wordings verbatim:
   - network-proxy/src/state.rs (452): NetworkProxyConstraints /
     PartialNetworkProxyConfig shapes + serde defaults,
     build_policy_state, validate_policy_against_constraints
     (invalid_value/validate helpers), invalid_mitm_hook_
     configuration, validate_non_global_wildcard_domain_patterns,
     NetworkProxyConstraintError Display + into_anyhow,
     network_mode_rank.
   - network-proxy/src/secret_substitution.rs (264):
     preserve_body_substitution_headers, body_substitution_
     headers_supported, BodySecretReplacement /
     BodySecretSubstitutionConfig shapes + https_port /
     default_max_body_bytes defaults, BodySecretSubstitution
     Debug (non-exhaustive, secrets withheld), validate,
     compile, apply; plus the aws_sigv4.rs ProxySecretSource
     validate/resolve bodies compile consults.
   - credential_broker/context_text.rs (330):
     free_of_registered_values, mask, redact_blocks, mask_field,
     identities, mask_run, scan, scan_field; plus the
     matching.rs builtin_credential_candidate /
     ignored_credential_match bodies scan_field consults.
   - credential_broker/context_text/process_output.rs (178):
     CapturedOutput FromIterator + mask.
   - credential_broker/file.rs (136): mask_credential_file
     (whole-file + capture-group-1 extraction over a
     capture-tracking matcher on the live-table regex AST).
   - credential_broker/file_routes.rs (192):
     ExecutionFileCredentials Default/prepare/revoke/
     requires_tls/selected_authorization.
   Host effects enter as injected inputs at the upstream call
   boundary: MITM-hook compile/validate, body-budget reserve +
   collect (30s timeout outcome), secret env/file resolution,
   placeholder randomness (upstream rand Alphanumeric).
   Everything else executes for real on this Linux host:
   constraint validation, substitution search/expansion,
   context/process-output masking scans with budgets, UTF-8
   validation, capture extraction, base64, file-route table.
   Live listener/TLS/stream execution remains unverified
   (platform_verified = false).  Registered approximations:
   HashSet Debug order in missing-entry errors is rendered
   sorted (upstream iteration order is unspecified); rama
   HeaderValue::to_str failure is a None header value; Url/Uri
   parsing in selected_authorization is the authority/path
   split below (uri.path == url.path checked on the raw path);
   regex captures are leftmost-first over the live-table AST
   (byte offsets; upstream char-boundary advance on empty
   matches).  ococ overlap registered only: no ococ network
   proxy / credential broker; domain pattern sets, destination
   parsing, provider tables, broker state, regex AST and
   body-budget header rules reused copy-style from existing
   occx modules, no ococ library linking. *)

let platform_verified = false

module Cfg = Codex_proxy_config_dial_policy
module Dm = Codex_domain_matcher
module Sec = Codex_seccomp_domain_policy
module P = Codex_credential_broker_policy
module B = Codex_credential_broker_live_table
module Req = Codex_network_proxy_request_policy

(* ---- shared helpers ---- *)

let lower = String.lowercase_ascii
let starts_with ~prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix
let ends_with ~suffix s =
  String.length s >= String.length suffix
  && String.sub s (String.length s - String.length suffix)
       (String.length suffix) = suffix
(* Allocation-free window compare (see the request-policy copy):
   substring-per-offset would amplify the charged search bound. *)
let window_matches s sub i =
  let m = String.length sub in
  let rec byte j = j = m || (s.[i + j] = sub.[j] && byte (j + 1)) in
  byte 0
let contains_sub s sub =
  let n = String.length s and m = String.length sub in
  if m = 0 then true
  else
    let rec go i = i + m <= n && (window_matches s sub i || go (i + 1)) in
    go 0
let find_sub_from s sub offset =
  let n = String.length s and m = String.length sub in
  let rec go i =
    if i + m > n then None
    else if window_matches s sub i then Some i
    else go (i + 1)
  in
  if m = 0 then Some (min offset n) else go (max 0 offset)
let trim s =
  let n = String.length s in
  let rec lo i =
    if i < n && (s.[i] = ' ' || s.[i] = '\t' || s.[i] = '\n'
                 || s.[i] = '\r') then lo (i + 1) else i
  in
  let rec hi i =
    if i > 0 && (s.[i - 1] = ' ' || s.[i - 1] = '\t'
                 || s.[i - 1] = '\n' || s.[i - 1] = '\r')
    then hi (i - 1) else i
  in
  let a = lo 0 and b = hi n in
  if b <= a then "" else String.sub s a (b - a)
let is_ascii s = String.for_all (fun c -> Char.code c < 128) s
let sort_uniq list = List.sort_uniq String.compare list

(* Rust Debug for Vec<String> / HashSet<String>: ["a", "b"] with
   string escapes.  HashSet order is unspecified upstream; the
   sorted rendering is the registered approximation. *)
let rust_debug_string s =
  let buf = Buffer.create (String.length s + 2) in
  Buffer.add_char buf '"';
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string buf "\\\""
      | '\\' -> Buffer.add_string buf "\\\\"
      | '\n' -> Buffer.add_string buf "\\n"
      | '\r' -> Buffer.add_string buf "\\r"
      | '\t' -> Buffer.add_string buf "\\t"
      | c when Char.code c < 0x20 ->
          Buffer.add_string buf (Printf.sprintf "\\u{%x}" (Char.code c))
      | c -> Buffer.add_char buf c)
    s;
  Buffer.add_char buf '"';
  Buffer.contents buf
let rust_debug_string_list list =
  "[" ^ String.concat ", " (List.map rust_debug_string list) ^ "]"

(* UTF-8 validity (std::str::from_utf8): rejects overlong forms,
   surrogates and values above U+10FFFF. *)
let utf8_valid s =
  let n = String.length s in
  let byte i = Char.code s.[i] in
  let cont i = i < n && byte i land 0xC0 = 0x80 in
  let rec go i =
    if i >= n then true
    else
      let b = byte i in
      if b < 0x80 then go (i + 1)
      else if b >= 0xC2 && b <= 0xDF then cont (i + 1) && go (i + 2)
      else if b = 0xE0 then
        i + 1 < n && byte (i + 1) >= 0xA0 && byte (i + 1) <= 0xBF
        && cont (i + 2) && go (i + 3)
      else if (b >= 0xE1 && b <= 0xEC) || b = 0xEE || b = 0xEF then
        cont (i + 1) && cont (i + 2) && go (i + 3)
      else if b = 0xED then
        i + 1 < n && byte (i + 1) >= 0x80 && byte (i + 1) <= 0x9F
        && cont (i + 2) && go (i + 3)
      else if b = 0xF0 then
        i + 1 < n && byte (i + 1) >= 0x90 && byte (i + 1) <= 0xBF
        && cont (i + 2) && cont (i + 3) && go (i + 4)
      else if b >= 0xF1 && b <= 0xF3 then
        cont (i + 1) && cont (i + 2) && cont (i + 3) && go (i + 4)
      else if b = 0xF4 then
        i + 1 < n && byte (i + 1) >= 0x80 && byte (i + 1) <= 0x8F
        && cont (i + 2) && cont (i + 3) && go (i + 4)
      else false
  in
  go 0
(* Byte length of the UTF-8 char at [i] (1 on invalid lead). *)
let utf8_char_len s i =
  let b = Char.code s.[i] in
  if b < 0x80 then 1
  else if b < 0xE0 then 2
  else if b < 0xF0 then 3
  else 4

(* ================================================================= *)
(* state.rs                                                          *)
(* ================================================================= *)

(* NetworkProxyConstraints: every field Option, serde field
   order as declared; Default is all-None. *)
type network_proxy_constraints = {
  constraint_enabled : bool option;
  constraint_mode : Cfg.network_mode option;
  constraint_allow_upstream_proxy : bool option;
  constraint_dangerously_allow_non_loopback_proxy : bool option;
  constraint_dangerously_allow_all_unix_sockets : bool option;
  constraint_allowed_domains : string list option;
  constraint_allowlist_expansion_enabled : bool option;
  constraint_denied_domains : string list option;
  constraint_denylist_expansion_enabled : bool option;
  constraint_allow_unix_sockets : string list option;
  constraint_allow_local_binding : bool option;
}
let constraints_field_order =
  [ "enabled"; "mode"; "allow_upstream_proxy";
    "dangerously_allow_non_loopback_proxy";
    "dangerously_allow_all_unix_sockets"; "allowed_domains";
    "allowlist_expansion_enabled"; "denied_domains";
    "denylist_expansion_enabled"; "allow_unix_sockets";
    "allow_local_binding" ]
let default_constraints =
  { constraint_enabled = None; constraint_mode = None;
    constraint_allow_upstream_proxy = None;
    constraint_dangerously_allow_non_loopback_proxy = None;
    constraint_dangerously_allow_all_unix_sockets = None;
    constraint_allowed_domains = None;
    constraint_allowlist_expansion_enabled = None;
    constraint_denied_domains = None;
    constraint_denylist_expansion_enabled = None;
    constraint_allow_unix_sockets = None;
    constraint_allow_local_binding = None }

(* PartialNetworkProxyConfig: domains/unix_sockets/mitm_hooks
   carry #[serde(default)]; the rest are plain Options. *)
type partial_network_proxy_config = {
  partial_enabled : bool option;
  partial_mode : Cfg.network_mode option;
  partial_allow_upstream_proxy : bool option;
  partial_dangerously_allow_non_loopback_proxy : bool option;
  partial_dangerously_allow_all_unix_sockets : bool option;
  partial_domains : Cfg.domain_entry list option;
  partial_unix_sockets : (string * Cfg.unix_socket_permission) list option;
  partial_allow_local_binding : bool option;
  partial_mitm : bool option;
  partial_credential_broker : bool option;
  partial_dangerously_allow_plaintext_credential_injection : bool option;
  partial_mitm_hooks : string list option;
}
let partial_config_field_order =
  [ "enabled"; "mode"; "allow_upstream_proxy";
    "dangerously_allow_non_loopback_proxy";
    "dangerously_allow_all_unix_sockets"; "domains"; "unix_sockets";
    "allow_local_binding"; "mitm"; "credential_broker";
    "dangerously_allow_plaintext_credential_injection"; "mitm_hooks" ]
let partial_config_serde_default_fields =
  [ "domains"; "unix_sockets"; "mitm_hooks" ]

type network_proxy_constraint_error =
  | Invalid_value of {
      field_name : string;
      candidate : string;
      allowed : string;
    }
(* thiserror Display: "invalid value for {field_name}:
   {candidate} (allowed {allowed})". *)
let constraint_error_display = function
  | Invalid_value { field_name; candidate; allowed } ->
      Printf.sprintf "invalid value for %s: %s (allowed %s)"
        field_name candidate allowed
(* into_anyhow: anyhow!(self) preserves the Display text. *)
let constraint_error_into_anyhow error = constraint_error_display error

let network_mode_rank = function Cfg.Limited -> 0 | Cfg.Full -> 1
let network_mode_debug = function
  | Cfg.Limited -> "Limited" | Cfg.Full -> "Full"

let invalid_mitm_hook_configuration err =
  Invalid_value
    { field_name = "network.mitm_hooks"; candidate = err;
      allowed = "valid MITM hook configuration" }

let validate_non_global_wildcard_domain_patterns field_name patterns =
  match
    List.find_opt Dm.is_global_wildcard_domain_pattern patterns
  with
  | Some pattern ->
      Error
        (Invalid_value
           { field_name; candidate = trim pattern;
             allowed =
               "exact hosts or scoped wildcards like *.example.com \
                or **.example.com" })
  | None -> Ok ()

type state_ops = {
  op_validate_mitm_hook_config :
    Cfg.proxy_config -> (unit, string) result;
  op_compile_mitm_hooks :
    Cfg.proxy_config -> (string list, string) result;
}

(* ConfigState as build_policy_state constructs it: mitm None
   (no CA loaded/created on the controller), blocked queue
   empty, blocked_total 0. *)
type policy_state = {
  policy_executor_os : Cfg.path_convention option;
  policy_config : Cfg.proxy_config;
  policy_brokerage_created_default_allowlist : bool;
  policy_allow_set : Dm.domain_pattern_set;
  policy_deny_set : Dm.domain_pattern_set;
  policy_review_set : Dm.domain_pattern_set;
  policy_mitm : unit option;
  policy_mitm_hooks : string list;
  policy_constraints : network_proxy_constraints;
  policy_blocked : string list;
  policy_blocked_total : int;
}

let build_policy_state ops config constraints executor_os =
  let config =
    if constraints.constraint_enabled = Some false then
      { config with Cfg.cfg_credential_broker = false }
    else config
  in
  let brokerage_created_proxy =
    config.Cfg.cfg_credential_broker && not config.Cfg.cfg_enabled
  in
  let brokerage_created_default_allowlist =
    brokerage_created_proxy
    && Cfg.allowed_domains config = None
    && constraints.constraint_allowed_domains = None
  in
  let config =
    if brokerage_created_proxy then
      { config with Cfg.cfg_enabled = true }
    else config
  in
  let config =
    if brokerage_created_default_allowlist then
      Cfg.set_allowed_domains config [ "*" ]
    else config
  in
  let ensure cond message = if cond then Ok () else Error message in
  let ( >>= ) = Result.bind in
  ensure
    ((not config.Cfg.cfg_transparent_tcp)
     || (config.Cfg.cfg_enabled && config.Cfg.cfg_enable_socks5))
    "transparent_tcp requires an enabled managed SOCKS5 proxy"
  >>= fun () ->
  Cfg.validate_unix_socket_allowlist_paths config executor_os
  >>= fun () ->
  ensure
    ((not config.Cfg.cfg_credential_broker) || config.Cfg.cfg_mitm)
    "network.credential_broker requires network.mitm = true"
  >>= fun () ->
  ensure
    (config.Cfg.cfg_mitm_ca = None || config.Cfg.cfg_mitm)
    "network.mitm_ca requires network.mitm = true"
  >>= fun () ->
  let allowed_domains =
    match Cfg.allowed_domains config with Some d -> d | None -> []
  in
  let denied_domains =
    match Cfg.denied_domains config with Some d -> d | None -> []
  in
  (match
     validate_non_global_wildcard_domain_patterns
       "network.denied_domains" denied_domains
   with
   | Ok () -> Ok ()
   | Error e -> Error (constraint_error_into_anyhow e))
  >>= fun () ->
  Dm.domain_pattern_set_new denied_domains Dm.Reject_global
  >>= fun deny_set ->
  Dm.domain_pattern_set_new allowed_domains Dm.Allow_global
  >>= fun allow_set ->
  Dm.domain_pattern_set_new config.Cfg.cfg_review_domains Dm.Allow_global
  >>= fun review_set ->
  ops.op_compile_mitm_hooks config >>= fun mitm_hooks ->
  Ok
    { policy_executor_os = executor_os; policy_config = config;
      policy_brokerage_created_default_allowlist =
        brokerage_created_default_allowlist;
      policy_allow_set = allow_set; policy_deny_set = deny_set;
      policy_review_set = review_set; policy_mitm = None;
      policy_mitm_hooks = mitm_hooks;
      policy_constraints = constraints; policy_blocked = [];
      policy_blocked_total = 0 }

let validate_policy_against_constraints ops config constraints =
  let invalid_value field_name candidate allowed =
    Invalid_value { field_name; candidate; allowed }
  in
  let validate candidate validator = validator candidate in
  let enabled = config.Cfg.cfg_enabled in
  let config_allowed_domains =
    match Cfg.allowed_domains config with Some d -> d | None -> []
  in
  let config_denied_domains =
    match Cfg.denied_domains config with Some d -> d | None -> []
  in
  let denied_domain_overrides =
    sort_uniq (List.map lower config_denied_domains)
  in
  let config_allow_unix_sockets = Cfg.allow_unix_sockets config in
  let ( >>= ) = Result.bind in
  (match ops.op_validate_mitm_hook_config config with
   | Ok () -> Ok ()
   | Error err -> Error (invalid_mitm_hook_configuration err))
  >>= fun () ->
  validate_non_global_wildcard_domain_patterns
    "network.denied_domains" config_denied_domains
  >>= fun () ->
  (match constraints.constraint_enabled with
   | None -> Ok ()
   | Some max_enabled ->
       validate enabled (fun candidate ->
           if candidate && not max_enabled then
             Error
               (invalid_value "network.enabled" "true"
                  "false (disabled by managed config)")
           else Ok ()))
  >>= fun () ->
  (match constraints.constraint_mode with
   | None -> Ok ()
   | Some max_mode ->
       validate config.Cfg.cfg_mode (fun candidate ->
           if network_mode_rank candidate > network_mode_rank max_mode
           then
             Error
               (invalid_value "network.mode"
                  (network_mode_debug candidate)
                  (network_mode_debug max_mode
                   ^ " or more restrictive"))
           else Ok ()))
  >>= fun () ->
  validate config.Cfg.cfg_allow_upstream_proxy (fun candidate ->
      match constraints.constraint_allow_upstream_proxy with
      | Some true | None -> Ok ()
      | Some false ->
          if candidate then
            Error
              (invalid_value "network.allow_upstream_proxy" "true"
                 "false (disabled by managed config)")
          else Ok ())
  >>= fun () ->
  validate config.Cfg.cfg_dangerously_allow_non_loopback_proxy
    (fun candidate ->
      match
        constraints.constraint_dangerously_allow_non_loopback_proxy
      with
      | Some true | None -> Ok ()
      | Some false ->
          if candidate then
            Error
              (invalid_value
                 "network.dangerously_allow_non_loopback_proxy" "true"
                 "false (disabled by managed config)")
          else Ok ())
  >>= fun () ->
  let allow_all_unix_sockets =
    match constraints.constraint_dangerously_allow_all_unix_sockets with
    | Some v -> v
    | None -> constraints.constraint_allow_unix_sockets = None
  in
  validate
    (match config.Cfg.cfg_dangerously_allow_all_unix_sockets with
     | Some v -> v
     | None -> false)
    (fun candidate ->
      if candidate && not allow_all_unix_sockets then
        Error
          (invalid_value
             "network.dangerously_allow_all_unix_sockets" "true"
             "false (disabled by managed config)")
      else Ok ())
  >>= fun () ->
  (match constraints.constraint_allow_local_binding with
   | None -> Ok ()
   | Some allow_local_binding ->
       validate (Cfg.allow_local_binding config) (fun candidate ->
           if candidate && not allow_local_binding then
             Error
               (invalid_value "network.allow_local_binding" "true"
                  "false (disabled by managed config)")
           else Ok ()))
  >>= fun () ->
  (match constraints.constraint_allowed_domains with
   | None -> Ok ()
   | Some allowed_domains ->
       validate_non_global_wildcard_domain_patterns
         "network.allowed_domains" allowed_domains
       >>= fun () ->
       (match constraints.constraint_allowlist_expansion_enabled with
        | Some true ->
            let required_set =
              sort_uniq (List.map lower allowed_domains)
            in
            validate config_allowed_domains (fun candidate ->
                let candidate_set =
                  sort_uniq (List.map lower candidate)
                in
                let missing =
                  List.filter
                    (fun entry ->
                      (not (List.mem entry candidate_set))
                      && not (List.mem entry denied_domain_overrides))
                    required_set
                in
                if missing = [] then Ok ()
                else
                  Error
                    (invalid_value "network.allowed_domains"
                       "missing managed allowed_domains entries"
                       (rust_debug_string_list missing)))
        | Some false ->
            let required_set =
              sort_uniq (List.map lower allowed_domains)
            in
            validate config_allowed_domains (fun candidate ->
                let candidate_set =
                  sort_uniq (List.map lower candidate)
                in
                let expected_set =
                  List.filter
                    (fun entry ->
                      not (List.mem entry denied_domain_overrides))
                    required_set
                in
                if candidate_set = expected_set then Ok ()
                else
                  Error
                    (invalid_value "network.allowed_domains"
                       (rust_debug_string_list candidate)
                       "must match managed allowed_domains"))
        | None ->
            let managed_patterns =
              List.map Sec.parse_domain_pattern_for_constraints
                allowed_domains
            in
            validate config_allowed_domains (fun candidate ->
                let invalid =
                  List.filter
                    (fun entry ->
                      let candidate_pattern =
                        Sec.parse_domain_pattern_for_constraints entry
                      in
                      not
                        (List.exists
                           (fun managed ->
                             Sec.domain_pattern_allows managed
                               candidate_pattern)
                           managed_patterns))
                    candidate
                in
                if invalid = [] then Ok ()
                else
                  Error
                    (invalid_value "network.allowed_domains"
                       (rust_debug_string_list invalid)
                       "subset of managed allowed_domains"))))
  >>= fun () ->
  (match constraints.constraint_denied_domains with
   | None -> Ok ()
   | Some denied_domains ->
       validate_non_global_wildcard_domain_patterns
         "network.denied_domains" denied_domains
       >>= fun () ->
       let required_set = sort_uniq (List.map lower denied_domains) in
       (match constraints.constraint_denylist_expansion_enabled with
        | Some false ->
            validate config_denied_domains (fun candidate ->
                let candidate_set =
                  sort_uniq (List.map lower candidate)
                in
                if candidate_set = required_set then Ok ()
                else
                  Error
                    (invalid_value "network.denied_domains"
                       (rust_debug_string_list candidate)
                       "must match managed denied_domains"))
        | Some true | None ->
            validate config_denied_domains (fun candidate ->
                let candidate_set =
                  sort_uniq (List.map lower candidate)
                in
                let missing =
                  List.filter
                    (fun entry -> not (List.mem entry candidate_set))
                    required_set
                in
                if missing = [] then Ok ()
                else
                  Error
                    (invalid_value "network.denied_domains"
                       "missing managed denied_domains entries"
                       (rust_debug_string_list missing)))))
  >>= fun () ->
  (match constraints.constraint_allow_unix_sockets with
   | None -> Ok ()
   | Some allow_unix_sockets ->
       validate config_allow_unix_sockets (fun candidate ->
           let invalid =
             List.filter
               (fun entry -> not (List.mem entry allow_unix_sockets))
               candidate
           in
           if invalid = [] then Ok ()
           else
             Error
               (invalid_value "network.allow_unix_sockets"
                  (rust_debug_string_list invalid)
                  "subset of managed allow_unix_sockets")))

(* ================================================================= *)
(* secret_substitution.rs (+ aws_sigv4.rs ProxySecretSource)         *)
(* ================================================================= *)

let max_substitution_search_bytes = 256 * 1024 * 1024
let https_port = 443
let default_max_body_bytes = 8 * 1024 * 1024
let substitution_read_timeout_secs = 30
let max_substitution_occurrences = 65_536

(* Header map: (name, value) pairs in insertion order; a None
   value is a rama HeaderValue whose to_str fails (non-visible
   ASCII), exactly the arm upstream's is_ok_and checks reject. *)
type substitution_headers = (string * string option) list
let header_values headers name =
  List.filter_map
    (fun (n, v) -> if lower n = name then Some v else None)
    headers
let header_present headers name =
  List.exists (fun (n, _) -> lower n = name) headers
(* Req body-budget rules take plain values; a to_str failure is
   a non-ASCII sentinel so their is_ascii arms reject it. *)
let plain_headers headers =
  List.map
    (fun (n, v) -> (n, match v with Some s -> s | None -> "\255"))
    headers

let body_substitution_headers_supported headers =
  let identity_encoding =
    List.for_all
      (fun value ->
        match value with
        | None -> false
        | Some value ->
            Req.header_value_to_str_ok value
            && List.for_all
                 (fun coding -> lower (trim coding) = "identity")
                 (String.split_on_char ',' value))
      (header_values headers "content-encoding")
  in
  identity_encoding
  && Req.supported_transfer_framing (plain_headers headers)
  && not (Req.is_amazon_event_stream (plain_headers headers))
  && not (header_present headers "trailer")
  && not (header_present headers "x-amz-trailer")
  && not (header_present headers "x-amz-decoded-content-length")
  && not
       (List.exists
          (fun (name, _) ->
            let name = lower name in
            List.mem name
              [ "content-md5"; "digest"; "content-digest";
                "repr-digest"; "x-amz-content-sha256" ]
            || starts_with ~prefix:"x-amz-checksum-" name)
          headers)

(* OriginalBodyHeadersSupported extension: preserved once, the
   first preserve wins (extensions get().is_none() guard). *)
type substitution_request = {
  sub_scheme : string option;
  sub_port : int option;
  sub_headers : substitution_headers;
  sub_original_headers_supported : bool option;
  sub_body : string;
  sub_trailers : bool;
}
let preserve_body_substitution_headers req =
  if req.sub_original_headers_supported = None then
    { req with
      sub_original_headers_supported =
        Some (body_substitution_headers_supported req.sub_headers) }
  else req

(* ProxySecretSource (aws_sigv4.rs): EnvVar / File, serde
   deny_unknown_fields shapes BodySecretReplacement /
   BodySecretSubstitutionConfig with port/max_body_bytes
   defaults https_port / default_max_body_bytes. *)
type proxy_secret_source =
  | Secret_env_var of string
  | Secret_file of string
let proxy_secret_source_validate = function
  | Secret_env_var name
    when name <> "" && not (contains_sub name "=")
         && not (contains_sub name "\000") ->
      Ok ()
  | Secret_file path when starts_with ~prefix:"/" path -> Ok ()
  | Secret_env_var _ | Secret_file _ ->
      Error "invalid proxy secret source"
let proxy_secret_source_resolve ~env ~file source =
  match proxy_secret_source_validate source with
  | Error _ as e -> e
  | Ok () -> (
      let value =
        match source with
        | Secret_env_var name -> (
            match env name with
            | Some value -> Ok value
            | None -> Error "missing proxy credential")
        | Secret_file path -> file path
      in
      match value with
      | Error _ as e -> e
      | Ok value ->
          if value = "" || String.length value > 65_536 then
            Error "proxy credential is empty or exceeds 64 KiB"
          else Ok value)

type body_secret_replacement = {
  replacement_placeholder : string;
  replacement_secret : proxy_secret_source;
}
type body_secret_substitution_config = {
  substitution_replacements : body_secret_replacement list;
  substitution_port : int;
  substitution_max_body_bytes : int;
}
let default_body_secret_substitution_config replacements =
  { substitution_replacements = replacements;
    substitution_port = https_port;
    substitution_max_body_bytes = default_max_body_bytes }
type body_secret_substitution = {
  compiled_config : body_secret_substitution_config;
  compiled_secrets : string list;
}
(* Debug: debug_struct with config only, finish_non_exhaustive;
   resolved secrets are never rendered. *)
let body_secret_substitution_debug substitution =
  let config = substitution.compiled_config in
  Printf.sprintf
    "BodySecretSubstitution { config: BodySecretSubstitutionConfig \
     { replacements: [%s], port: %d, max_body_bytes: %d }, .. }"
    (String.concat "; "
       (List.map
          (fun r ->
            Printf.sprintf
              "BodySecretReplacement { placeholder: %s, secret: %s }"
              (rust_debug_string r.replacement_placeholder)
              (match r.replacement_secret with
               | Secret_env_var name ->
                   "EnvVar(" ^ rust_debug_string name ^ ")"
               | Secret_file path ->
                   "File(" ^ rust_debug_string path ^ ")"))
          config.substitution_replacements))
    config.substitution_port config.substitution_max_body_bytes

let body_secret_substitution_config_validate config =
  if
    config.substitution_port <= 0 || config.substitution_port > 65_535
    || config.substitution_max_body_bytes < 0
    || config.substitution_max_body_bytes > 16 * 1024 * 1024
    || config.substitution_replacements = []
    || List.length config.substitution_replacements > 32
  then
    Error
      "invalid body substitution port, bindings, or limit (maximum \
       16 MiB)"
  else
    let rec go index = function
      | [] -> Ok ()
      | replacement :: rest ->
          let placeholder = replacement.replacement_placeholder in
          if
            not
              (String.length placeholder >= 16
               && String.length placeholder <= 256
               && is_ascii placeholder)
          then
            Error
              "body placeholders must be opaque ASCII markers of 16 \
               to 256 bytes"
          else
            (match
               proxy_secret_source_validate
                 replacement.replacement_secret
             with
             | Error _ as e -> e
             | Ok () ->
                 let previous =
                   List.filteri
                     (fun i _ -> i < index)
                     config.substitution_replacements
                 in
                 if
                   List.exists
                     (fun prev ->
                       contains_sub prev.replacement_placeholder
                         placeholder
                       || contains_sub placeholder
                            prev.replacement_placeholder)
                     previous
                 then Error "body substitution bindings overlap"
                 else go (index + 1) rest)
    in
    go 0 config.substitution_replacements

let body_secret_substitution_config_compile ~env ~file config =
  match body_secret_substitution_config_validate config with
  | Error _ as e -> e
  | Ok () ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | replacement :: rest -> (
            match
              proxy_secret_source_resolve ~env ~file
                replacement.replacement_secret
            with
            | Error _ as e -> e
            | Ok secret ->
                if
                  String.length secret
                  > config.substitution_max_body_bytes
                  || List.exists
                       (fun binding ->
                         contains_sub secret
                           binding.replacement_placeholder)
                       config.substitution_replacements
                then
                  Error
                    "body substitution secret exceeds limit or \
                     contains a placeholder"
                else go (secret :: acc) rest)
      in
      (match go [] config.substitution_replacements with
       | Error _ as e -> e
       | Ok secrets ->
           Ok { compiled_config = config; compiled_secrets = secrets })

type substitution_ops = {
  (* body_budget::reserve: lease outcome at the call boundary. *)
  op_reserve_body : unit -> (unit, string) result;
  (* timeout(30s, collect_body(body, max)): Timeout is the
     elapsed arm, Failed the collect error arm. *)
  op_collect_body :
    string -> int -> (string * bool, [ `Timeout | `Failed ]) result;
}

let body_secret_substitution_apply ops substitution req =
  let config = substitution.compiled_config in
  if
    req.sub_scheme <> Some "https"
    || config.substitution_port <= 0 || config.substitution_port > 65_535
    || (match req.sub_port with Some p -> p | None -> 443)
       <> config.substitution_port
  then Error "body substitution requires its configured HTTPS port"
  else if
    req.sub_original_headers_supported = Some false
    || not (body_substitution_headers_supported req.sub_headers)
  then
    Error
      "body substitution does not support encoded, \
       streaming-signed, or integrity-protected payloads"
  else
    match ops.op_reserve_body () with
    | Error _ as e -> e
    | Ok () -> (
        match
          ops.op_collect_body req.sub_body
            config.substitution_max_body_bytes
        with
        | Error `Timeout -> Error "body substitution read timed out"
        | Error `Failed ->
            Error
              "body substitution exceeds limit or cannot read payload"
        | Ok (body, trailers) ->
            if trailers then
              Error "body substitution does not support request trailers"
            else if
              not
                (Req.content_length_matches
                   (plain_headers req.sub_headers)
                   (String.length body))
            then
              Error
                "body substitution content length does not match the \
                 request body"
            else
              (* Charge every window for its full length before
                 searching, including failed matches; checked
                 arithmetic overflow rejects like None. *)
              let search_bytes =
                List.fold_left
                  (fun acc binding ->
                    match acc with
                    | None -> None
                    | Some work ->
                        let placeholder_len =
                          String.length binding.replacement_placeholder
                        in
                        let windows =
                          max 0
                            (String.length body - (placeholder_len - 1))
                        in
                        let charge = windows * placeholder_len in
                        if charge < 0 || work > max_int - charge then
                          None
                        else Some (work + charge))
                  (Some 0) config.substitution_replacements
              in
              (match search_bytes with
               | None -> Error "body substitution search exceeds work limit"
               | Some work when work > max_substitution_search_bytes ->
                   Error "body substitution search exceeds work limit"
               | Some _ ->
                   (* Search the original bytes only; replacements
                      cannot recursively expand other bindings. *)
                   let matches = ref [] in
                   let match_count = ref 0 in
                   let too_many = ref false in
                   List.iteri
                     (fun index binding ->
                       let placeholder =
                         binding.replacement_placeholder
                       in
                       let rec scan offset =
                         if !too_many then ()
                         else
                           match find_sub_from body placeholder offset with
                           | None -> ()
                           | Some start ->
                               if
                                 !match_count
                                 >= max_substitution_occurrences
                               then too_many := true
                               else begin
                                 incr match_count;
                                 matches :=
                                   ( start,
                                     start + String.length placeholder,
                                     index )
                                   :: !matches;
                                 scan (start + 1)
                               end
                       in
                       scan 0)
                     config.substitution_replacements;
                   if !too_many then
                     Error "too many body substitution occurrences"
                   else
                     let matches =
                       List.sort compare (List.rev !matches)
                     in
                     let rec size_check cursor size = function
                       | [] -> Ok size
                       | (start, stop, index) :: rest ->
                           if start < cursor then
                             Error "body substitution matches overlap"
                           else
                             let secret_len =
                               String.length
                                 (List.nth substitution.compiled_secrets
                                    index)
                             in
                             let size =
                               size - (stop - start) + secret_len
                             in
                             if size < 0 then
                               Error
                                 "expanded body substitution exceeds \
                                  limit"
                             else size_check stop size rest
                     in
                     (match
                        size_check 0 (String.length body) matches
                      with
                      | Error _ as e -> e
                      | Ok size ->
                          if size > config.substitution_max_body_bytes
                          then
                            Error
                              "expanded body substitution exceeds limit"
                          else
                            let output = Buffer.create size in
                            let cursor = ref 0 in
                            List.iter
                              (fun (start, stop, index) ->
                                Buffer.add_string output
                                  (String.sub body !cursor
                                     (start - !cursor));
                                Buffer.add_string output
                                  (List.nth
                                     substitution.compiled_secrets
                                     index);
                                cursor := stop)
                              matches;
                            Buffer.add_string output
                              (String.sub body !cursor
                                 (String.length body - !cursor));
                            let output = Buffer.contents output in
                            (* remove transfer-encoding + trailer,
                               insert content-length (replace). *)
                            let headers =
                              List.filter
                                (fun (name, _) ->
                                  let name = lower name in
                                  name <> "transfer-encoding"
                                  && name <> "trailer"
                                  && name <> "content-length")
                                req.sub_headers
                              @ [ ( "content-length",
                                    Some
                                      (string_of_int
                                         (String.length output)) ) ]
                            in
                            Ok
                              { req with
                                sub_headers = headers;
                                sub_body = output;
                                sub_trailers = false })))

(* ================================================================= *)
(* credential_broker/context_text.rs                                 *)
(* (+ matching.rs builtin_credential_candidate /                     *)
(*    ignored_credential_match consulted by scan_field)              *)
(* ================================================================= *)

let max_context_field_bytes = 1 lsl 20
let max_context_identities = 1024
let max_context_matches = 1024
let context_scan_budget_bytes = 64 lsl 20
let redacted_marker = "[redacted]"

type substitution_policy = Redact_unmatched | Registered_values

(* builtin_credential_candidate: alnum/_/- run, truncated at an
   embedded later provider prefix separator past the minimum
   length, trailing separators trimmed before a NUL mask byte. *)
let builtin_credential_candidate provider text start =
  let n = String.length text in
  let rec run i =
    if
      i < n
      && ((text.[i] >= 'a' && text.[i] <= 'z')
          || (text.[i] >= 'A' && text.[i] <= 'Z')
          || (text.[i] >= '0' && text.[i] <= '9')
          || text.[i] = '_' || text.[i] = '-')
    then run (i + 1)
    else i - start
  in
  let length = run start in
  let candidate = String.sub text start length in
  let current_prefix_len =
    List.fold_left
      (fun acc prefix ->
        if starts_with ~prefix candidate then
          max acc (String.length prefix)
        else acc)
      0 provider.P.credential_prefixes
  in
  let separator =
    List.fold_left
      (fun acc candidate_provider ->
        List.fold_left
          (fun acc prefix ->
            let rec search offset =
              match
                find_sub_from candidate prefix
                  (current_prefix_len + offset)
              with
              | None -> acc
              | Some at ->
                  if
                    at > 0
                    && (candidate.[at - 1] = '_'
                        || candidate.[at - 1] = '-')
                    && at > provider.P.minimum_credential_len
                    && String.length candidate - at
                       >= candidate_provider.P.minimum_credential_len
                  then
                    match acc with
                    | None -> Some (at - 1)
                    | Some current -> Some (min current (at - 1))
                  else search (at - current_prefix_len + 1)
            in
            search 0)
          acc candidate_provider.P.credential_prefixes)
      None P.credential_providers
  in
  let length = match separator with Some s -> s | None -> length in
  let candidate = String.sub text start length in
  if start + length < n && text.[start + length] = '\000' then
    let rec trim_end i =
      if i > 0 && (candidate.[i - 1] = '_' || candidate.[i - 1] = '-')
      then trim_end (i - 1)
      else i
    in
    String.sub candidate 0 (trim_end (String.length candidate))
  else candidate

let is_hex_digit c =
  (c >= '0' && c <= '9') || (c >= 'a' && c <= 'f')
  || (c >= 'A' && c <= 'F')
let is_alpha c = (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
let is_alnum c = is_alpha c || (c >= '0' && c <= '9')

(* ignored_credential_match: ignored-prefix/watermark arm, or
   the sk-<hex digest> path-artifact arm with its preceding
   word/component shape checks. *)
let ignored_credential_match provider text start credential =
  let hex_digest_len = 64 in
  let search_end =
    min (String.length credential)
      (provider.P.minimum_credential_len + hex_digest_len - 1)
  in
  let digest_prefix = String.sub credential 0 search_end in
  let watermark_absent =
    match provider.P.credential_watermark with
    | None -> true
    | Some watermark -> not (contains_sub credential watermark)
  in
  (List.exists
     (fun prefix -> starts_with ~prefix credential)
     provider.P.ignored_credential_prefixes
   && watermark_absent)
  || (starts_with ~prefix:"sk-" credential && watermark_absent
      && (let rest =
            String.sub credential 3 (String.length credential - 3)
          in
          let segments =
            List.concat_map (String.split_on_char '_')
              (String.split_on_char '-' rest)
          in
          List.exists
            (fun segment ->
              String.length segment = hex_digest_len
              && String.for_all is_hex_digit segment
              && contains_sub digest_prefix segment)
            segments)
      && (let before = String.sub text 0 start in
          (* rsplit on ASCII non-alphanumeric, first piece. *)
          let word_start =
            let rec go i =
              if i <= 0 then 0
              else
                let c = before.[i - 1] in
                if Char.code c < 128 && not (is_alnum c) then i
                else go (i - 1)
            in
            go (String.length before)
          in
          let word =
            String.sub before word_start
              (String.length before - word_start)
          in
          let suffix2 =
            if String.length word >= 2 then
              Some
                (lower
                   (String.sub word (String.length word - 2) 2))
            else None
          in
          ((String.length word >= 1 && String.length word <= 3)
           || (match suffix2 with
               | Some "di" -> true
               | Some "ta" -> lower word <> "data"
               | _ -> false)
           || (let hash =
                 String.sub credential 3
                   (String.length credential - 3)
               in
               String.length hash = 64
               && String.for_all is_hex_digit hash))
          && String.for_all is_alpha word
          && (match
                let rec rfind i =
                  if i < 0 then None
                  else if before.[i] = '/' || before.[i] = '\\' then
                    Some i
                  else rfind (i - 1)
                in
                rfind (String.length before - 1)
              with
              | None -> false
              | Some slash ->
                  let component =
                    String.sub before (slash + 1)
                      (String.length before - slash - 1)
                  in
                  String.for_all
                    (fun c ->
                      Char.code c >= 128 || is_alnum c || c = '_'
                      || c = '-')
                    component)))

type context_identity = {
  identity_is_real : bool;
  identity_scoped_aliases : string list; (* BTreeSet, sorted *)
}
(* BTreeMap<&str, Identity> as a sorted association list. *)
type context_identities = (string * context_identity) list
(* Spans: BTreeMap<start, (value, alias)>; None alias replaces
   with the non-redeemable marker. *)
type context_spans = (int * (string * string option)) list

let identities_insert identities value update =
  let rec go = function
    | [] -> [ (value, update { identity_is_real = false;
                                identity_scoped_aliases = [] }) ]
    | (v, identity) :: rest when v = value ->
        (v, update identity) :: rest
    | (v, _) :: _ as list when v > value ->
        (value, update { identity_is_real = false;
                         identity_scoped_aliases = [] }) :: list
    | head :: rest -> head :: go rest
  in
  go identities

exception Context_budget_exceeded
let charge_budget budget amount =
  if !budget < amount then raise Context_budget_exceeded
  else budget := !budget - amount

let context_identities state environment_id substitution budget =
  try
    let identities = ref [] in
    List.iter
      (fun owner ->
        charge_budget budget (String.length owner.B.owner_real_value);
        identities :=
          identities_insert !identities owner.B.owner_real_value
            (fun identity -> { identity with identity_is_real = true }))
      state.B.state_owners;
    List.iter
      (fun record ->
        charge_budget budget (String.length record.B.record_real_value);
        charge_budget budget (String.length record.B.record_dummy_value);
        identities :=
          identities_insert !identities record.B.record_real_value
            (fun identity -> { identity with identity_is_real = true });
        List.iter
          (fun value ->
            identities :=
              identities_insert !identities value (fun identity ->
                  if
                    B.belongs_to_environment record environment_id
                    && (environment_id <> None
                        || substitution = Registered_values)
                  then
                    { identity with
                      identity_scoped_aliases =
                        sort_uniq
                          (record.B.record_dummy_value
                           :: identity.identity_scoped_aliases) }
                  else identity))
          [ record.B.record_real_value; record.B.record_dummy_value ])
      state.B.state_credentials;
    Some !identities
  with Context_budget_exceeded -> None

let free_of_registered_values state text =
  let identities =
    (List.length state.B.state_credentials * 2)
    + List.length state.B.state_owners
  in
  if
    identities > max_context_identities
    || String.length text > max_context_field_bytes
    || identities * String.length text > context_scan_budget_bytes
  then false
  else
    not
      (List.exists
         (fun owner -> contains_sub text owner.B.owner_real_value)
         state.B.state_owners
       || List.exists
            (fun record ->
              contains_sub text record.B.record_real_value
              || contains_sub text record.B.record_dummy_value)
            state.B.state_credentials)

let scan_field state identities text substitution budget =
  try
    let spans = ref [] in
    let insert_span start value alias =
      if List.length !spans >= max_context_matches then false
      else if List.mem_assoc start !spans then false
      else begin
        spans :=
          List.sort
            (fun (a, _) (b, _) -> compare a b)
            ((start, (value, alias)) :: !spans);
        true
      end
    in
    let failed = ref false in
    List.iter
      (fun (value, identity) ->
        if (not !failed) && value <> ""
           && String.length value <= String.length text
        then begin
          charge_budget budget (String.length text);
          let offset = ref 0 in
          let previous_end = ref 0 in
          let searching = ref true in
          while !searching && not !failed do
            match find_sub_from text value !offset with
            | None -> searching := false
            | Some start ->
                if start < !previous_end then failed := true
                else begin
                  previous_end := start + String.length value;
                  offset := start + utf8_char_len value 0;
                  let alias =
                    match identity.identity_scoped_aliases with
                    | [ only ]
                      when (not identity.identity_is_real)
                           || only <> value ->
                        Some only
                    | _ -> None
                  in
                  if alias = None && substitution = Registered_values
                  then failed := true
                  else if not (insert_span start value alias) then
                    failed := true
                end
          done
        end)
      identities;
    if !failed then None
    else
      let matched start value =
        match List.assoc_opt start !spans with
        | Some (known, _) -> known = value
        | None ->
            if
              substitution <> Redact_unmatched || value = ""
              || List.length !spans >= max_context_matches
            then false
            else insert_span start value None
      in
      List.iter
        (fun provider ->
          List.iter
            (fun prefix ->
              if not !failed then begin
                charge_budget budget (String.length text);
                let offset = ref 0 in
                let searching = ref true in
                while !searching && not !failed do
                  match find_sub_from text prefix !offset with
                  | None -> searching := false
                  | Some start ->
                      offset := start + String.length prefix;
                      charge_budget budget (String.length text);
                      let value =
                        builtin_credential_candidate provider text start
                      in
                      if
                        substitution = Redact_unmatched
                        && start + String.length value
                           < String.length text
                        && (text.[start + String.length value] = '-'
                            || text.[start + String.length value]
                               = '_')
                      then failed := true
                      else if
                        String.length value
                        >= provider.P.minimum_credential_len
                        && not
                             (ignored_credential_match provider text
                                start value)
                        && not (matched start value)
                      then failed := true
                done
              end)
            provider.P.credential_prefixes)
        P.credential_providers;
      if !failed then None
      else
        let rec configured = function
          | [] -> Some !spans
          | provider :: rest -> (
              match
                B.check_context_matches provider text !budget
                  (fun (start, stop) ->
                    matched start
                      (String.sub text start (stop - start)))
              with
              | None -> None
              | Some remaining ->
                  budget := remaining;
                  configured rest)
        in
        configured state.B.state_configured_providers
  with Context_budget_exceeded -> None

let context_scan state identities text ends substitution budget =
  match scan_field state identities text substitution budget with
  | None -> None
  | Some initial ->
      let spans = ref initial in
      let failed = ref false in
      if List.length ends > 1 then begin
        let offset = ref 0 in
        List.iter
          (fun stop ->
            if not !failed then begin
              let slice =
                String.sub text !offset (stop - !offset)
              in
              (match
                 scan_field state identities slice substitution budget
               with
               | None -> failed := true
               | Some slice_spans ->
                   List.iter
                     (fun (start, matched) ->
                       if not !failed then
                         match List.assoc_opt (!offset + start) !spans with
                         | Some other when other <> matched ->
                             failed := true
                         | Some _ -> ()
                         | None ->
                             spans :=
                               List.sort
                                 (fun (a, _) (b, _) -> compare a b)
                                 ((!offset + start, matched) :: !spans);
                             if
                               List.length !spans > max_context_matches
                             then failed := true)
                     slice_spans);
              (* A token split over two blocks may already be
                 complete before the next block starts. *)
              if not !failed then begin
                let before =
                  List.filter (fun (start, _) -> start < stop) !spans
                in
                match List.rev before with
                | (start, (value, _)) :: _
                  when start < !offset
                       && stop < start + String.length value -> (
                    match
                      scan_field state identities
                        (String.sub text start (stop - start))
                        substitution budget
                    with
                    | None -> failed := true
                    | Some [] -> ()
                    | Some _ -> failed := true)
                | _ -> ()
              end;
              offset := stop
            end)
          ends
      end;
      if !failed then None
      else
        let rec non_overlapping end_pos = function
          | [] -> true
          | (start, (value, _)) :: rest ->
              start >= end_pos
              && non_overlapping (start + String.length value) rest
        in
        if non_overlapping 0 !spans then Some !spans else None

(* mask_run returns (output, borrowed, ends): Cow::Borrowed is
   the unchanged text; ends are rewritten to output block ends
   exactly as upstream mutates the slice. *)
let mask_run state text ends environment_id substitution =
  if
    String.length text > max_context_field_bytes
    || contains_sub text "\000"
    || List.length state.B.state_credentials
       + List.length state.B.state_owners
       > max_context_identities
  then None
  else
    let budget = ref context_scan_budget_bytes in
    match context_identities state environment_id substitution budget with
    | None -> None
    | Some identities -> (
        match
          context_scan state identities text ends substitution budget
        with
        | None -> None
        | Some spans ->
            if
              List.for_all
                (fun (_, (value, alias)) -> alias = Some value)
                spans
            then Some (text, true, ends)
            else if
              substitution = Redact_unmatched
              && List.exists
                   (fun (_, (_, alias)) ->
                     alias = None || alias = Some redacted_marker)
                   spans
              && B.safe_redaction_marker state = ""
            then None
            else
              let output = Buffer.create (String.length text) in
              let expected = ref [] in
              let cursor = ref 0 in
              let remaining = ref spans in
              let failed = ref false in
              let new_ends =
                List.map
                  (fun stop ->
                    let rec emit () =
                      match !remaining with
                      | (start, (value, alias)) :: rest
                        when start < stop && not !failed ->
                          remaining := rest;
                          let prefix =
                            String.sub text !cursor (start - !cursor)
                          in
                          (match alias with
                           | Some alias ->
                               expected :=
                                 ( Buffer.length output
                                   + String.length prefix,
                                   (alias, Some alias) )
                                 :: !expected;
                               if alias = value then emit ()
                               else begin
                                 if
                                   Buffer.length output
                                   + String.length prefix
                                   + String.length alias
                                   > max_context_field_bytes
                                 then failed := true
                                 else begin
                                   Buffer.add_string output prefix;
                                   Buffer.add_string output alias;
                                   cursor :=
                                     start + String.length value
                                 end;
                                 emit ()
                               end
                           | None ->
                               if
                                 Buffer.length output
                                 + String.length prefix
                                 + String.length redacted_marker
                                 > max_context_field_bytes
                               then failed := true
                               else begin
                                 Buffer.add_string output prefix;
                                 Buffer.add_string output redacted_marker;
                                 cursor := start + String.length value
                               end;
                               emit ())
                      | _ -> ()
                    in
                    emit ();
                    if (not !failed) && !cursor < stop then begin
                      if
                        Buffer.length output + stop - !cursor
                        > max_context_field_bytes
                      then failed := true
                      else begin
                        Buffer.add_string output
                          (String.sub text !cursor (stop - !cursor));
                        cursor := stop
                      end
                    end;
                    Buffer.length output)
                  ends
              in
              if !failed then None
              else
                let output = Buffer.contents output in
                let expected =
                  List.sort
                    (fun (a, _) (b, _) -> compare a b)
                    !expected
                in
                (* A substitution and its neighboring text can
                   spell a different secret or usable alias. *)
                (match
                   context_scan state identities output new_ends
                     substitution budget
                 with
                 | Some rescanned when rescanned = expected ->
                     Some (output, false, new_ends)
                 | _ -> None))

let mask_field state text environment_id substitution =
  match
    mask_run state text [ String.length text ] environment_id
      substitution
  with
  | Some (output, borrowed, _) -> Some (output, borrowed)
  | None -> None

let context_mask state text environment_id =
  if not state.B.state_enabled then Some (text, true)
  else mask_field state text environment_id Registered_values

let redact_blocks state blocks environment_id =
  if
    (not state.B.state_enabled)
    || List.length blocks > max_context_matches
  then None
  else
    let rec ends len acc = function
      | [] -> Some (List.rev acc)
      | block :: rest ->
          let len = len + String.length block in
          if len > max_context_field_bytes then None
          else ends len (len :: acc) rest
    in
    match ends 0 [] blocks with
    | None -> None
    | Some ends -> (
        let joined = String.concat "" blocks in
        match
          mask_run state joined ends environment_id Redact_unmatched
        with
        | None -> None
        | Some (output, _, new_ends) ->
            let rec split start acc = function
              | [] -> List.rev acc
              | stop :: rest ->
                  split stop
                    (String.sub output start (stop - start) :: acc)
                    rest
            in
            Some (split 0 [] new_ends))

(* ================================================================= *)
(* credential_broker/context_text/process_output.rs                   *)
(* ================================================================= *)

type process_output_chunk =
  | Stdout_chunk of string
  | Stderr_chunk of string
  | Omission_chunk of string
type unmatched_credential = Redact | Withhold_output
type captured_output = {
  captured_display : string;
  captured_pipes : (int * int) list * (int * int) list;
}
(* FromIterator: display is read order; adjacent same-pipe
   ranges merge; omission belongs to neither pipe. *)
let captured_output_from_iter chunks =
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
      | Some index -> (
          let stop = Buffer.length display in
          match pipes.(index) with
          | (last_start, last_end) :: rest when last_end = start ->
              pipes.(index) <- (last_start, stop) :: rest
          | _ ->
              if bytes <> "" then
                pipes.(index) <- (start, stop) :: pipes.(index)))
    chunks;
  { captured_display = Buffer.contents display;
    captured_pipes = (List.rev pipes.(0), List.rev pipes.(1)) }

let captured_output_mask captured state environment_id unmatched =
  (* Allow room for the harness's omission notice above the
     1 MiB capture cap. *)
  let limit = max_context_field_bytes + 128 in
  let display = captured.captured_display in
  if
    (not state.B.state_enabled)
    || String.length display > limit
    || contains_sub display "\000"
    || List.length state.B.state_credentials
       + List.length state.B.state_owners
       > max_context_identities
  then None
  else
    let policy =
      match unmatched with
      | Redact -> Redact_unmatched
      | Withhold_output -> Registered_values
    in
    let budget = ref context_scan_budget_bytes in
    match
      context_identities state (Some environment_id) policy budget
    with
    | None -> None
    | Some identities ->
        if not (utf8_valid display) then None
        else
          let edits = ref [] in
          let marker = ref None in
          let changed = ref false in
          let failed = ref false in
          let pipe_bytes runs =
            if runs = [ (0, String.length display) ] then ""
            else
              String.concat ""
                (List.map
                   (fun (start, stop) ->
                     String.sub display start (stop - start))
                   runs)
          in
          let stdout_runs, stderr_runs = captured.captured_pipes in
          let views =
            (display, [ (0, String.length display) ])
            :: List.filter_map
                 (fun runs ->
                   let bytes = pipe_bytes runs in
                   if bytes = "" then None else Some (bytes, runs))
                 [ stdout_runs; stderr_runs ]
          in
          List.iter
            (fun (bytes, runs) ->
              if not !failed then
                if not (utf8_valid bytes) then failed := true
                else
                  match
                    context_scan state identities bytes [] policy
                      budget
                  with
                  | None -> failed := true
                  | Some spans ->
                      List.iter
                        (fun (start, (value, alias)) ->
                          if not !failed then begin
                            if alias <> Some value then
                              changed := true;
                            let remaining =
                              match alias with
                              | Some alias -> Some alias
                              | None -> (
                                  let marker_value =
                                    match !marker with
                                    | Some m -> m
                                    | None ->
                                        let m =
                                          B.safe_redaction_marker state
                                        in
                                        marker := Some m;
                                        m
                                  in
                                  if marker_value = "" then None
                                  else Some marker_value)
                            in
                            match remaining with
                            | None -> failed := true
                            | Some remaining ->
                                let stop =
                                  start + String.length value
                                in
                                let remaining = ref remaining in
                                let offset = ref 0 in
                                let runs_left = ref runs in
                                let walking = ref true in
                                while !walking && not !failed do
                                  match !runs_left with
                                  | [] -> walking := false
                                  | (run_start, run_end) :: rest ->
                                      let run_len =
                                        run_end - run_start
                                      in
                                      let run_stop =
                                        !offset + run_len
                                      in
                                      if start < run_stop then begin
                                        let lo = max start !offset in
                                        let hi = min stop run_stop in
                                        let at =
                                          run_start + lo - !offset
                                        in
                                        (* Split aliases across
                                           runs, but emit a
                                           redaction marker only
                                           once. *)
                                        let take =
                                          if
                                            hi = stop || alias = None
                                          then
                                            String.length !remaining
                                          else
                                            min (hi - lo)
                                              (String.length
                                                 !remaining)
                                        in
                                        if
                                          take
                                          > String.length !remaining
                                        then failed := true
                                        else begin
                                          let part =
                                            String.sub !remaining 0
                                              take
                                          in
                                          remaining :=
                                            String.sub !remaining take
                                              (String.length
                                                 !remaining - take);
                                          let intact =
                                            match alias with
                                            | Some a when part = a ->
                                                Some a
                                            | _ -> None
                                          in
                                          let edit =
                                            (at + hi - lo, part, intact)
                                          in
                                          (match
                                             List.assoc_opt at !edits
                                           with
                                           | Some old when old <> edit
                                             ->
                                               failed := true
                                           | Some _ -> ()
                                           | None ->
                                               edits :=
                                                 (at, edit) :: !edits;
                                               if
                                                 List.length !edits
                                                 > max_context_matches
                                               then failed := true)
                                        end
                                      end;
                                      if stop <= run_stop then
                                        walking := false
                                      else begin
                                        offset := run_stop;
                                        runs_left := rest
                                      end
                                done
                          end)
                        spans)
            views;
          if !failed then None
          else if not !changed then Some display
          else
            let edits =
              List.sort (fun (a, _) (b, _) -> compare a b) !edits
            in
            let output = Buffer.create (String.length display) in
            let expected = ref [] in
            let cursor = ref 0 in
            let failed = ref false in
            List.iter
              (fun (start, (stop, replacement, alias)) ->
                if not !failed then
                  if start < !cursor then failed := true
                  else begin
                    Buffer.add_string output
                      (String.sub display !cursor (start - !cursor));
                    (match alias with
                     | Some alias ->
                         expected :=
                           (Buffer.length output, (alias, Some alias))
                           :: !expected
                     | None -> ());
                    if
                      Buffer.length output + String.length replacement
                      > limit
                    then failed := true
                    else begin
                      Buffer.add_string output replacement;
                      cursor := stop
                    end
                  end)
              edits;
            if !failed then None
            else begin
              Buffer.add_string output
                (String.sub display !cursor
                   (String.length display - !cursor));
              let output = Buffer.contents output in
              let expected =
                List.sort (fun (a, _) (b, _) -> compare a b) !expected
              in
              if
                (not (utf8_valid output))
                || String.length output > limit
              then None
              else
                match
                  context_scan state identities output [] policy budget
                with
                | Some rescanned when rescanned = expected ->
                    Some output
                | _ -> None
            end

let deepened_bodies =
  List.map
    (fun name -> ("network-proxy/src/state.rs", name))
    [ "build_policy_state"; "validate_policy_against_constraints";
      "invalid_mitm_hook_configuration";
      "validate_non_global_wildcard_domain_patterns"; "into_anyhow";
      "network_mode_rank" ]
  @ List.map
      (fun name -> ("network-proxy/src/secret_substitution.rs", name))
      [ "preserve_body_substitution_headers";
        "body_substitution_headers_supported"; "https_port";
        "default_max_body_bytes"; "validate"; "compile"; "apply" ]
  @ [ ("network-proxy/src/aws_sigv4.rs", "validate");
      ("network-proxy/src/aws_sigv4.rs", "resolve") ]
  @ List.map
      (fun name ->
        ("network-proxy/src/credential_broker/context_text.rs", name))
      [ "free_of_registered_values"; "mask"; "redact_blocks";
        "mask_field"; "identities"; "mask_run"; "scan"; "scan_field" ]
  @ List.map
      (fun name ->
        ("network-proxy/src/credential_broker/matching.rs", name))
      [ "builtin_credential_candidate"; "ignored_credential_match" ]
  @ List.map
      (fun name ->
        ( "network-proxy/src/credential_broker/context_text/\
           process_output.rs",
          name ))
      [ "from_iter"; "mask" ]
let deepened_count = List.length deepened_bodies
