(* Proxy config, dial policy and blocked-response semantics.
   Residual exact-name transcription from the round-26 census
   recheck. Upstream (codex 52baeae): network-proxy/src/
   config.rs (1178), connect_policy.rs (520), responses.rs
   (121), reasons.rs (9), socket_path.rs (36). Pure decisions
   only: no listener is bound, no DNS is resolved, no socket is
   dialed; host execution stays with the integrator/live class
   in Codex_sandbox_surface_census. Reuse (copy-style):
   Codex_domain_matcher.normalize_host and its pattern-set
   compiler for compile_allowlist/compile_denylist validity,
   Codex_network_proxy loopback shape. ococ has no proxy
   config equivalent. Verbatim copy: defaults, env/warning/
   error wordings, reason strings, bounds. *)
module Dm = Codex_domain_matcher
(* ---- reasons.rs ---- *)
let reason_denied = "denied"
let reason_method_not_allowed = "method_not_allowed"
let reason_mitm_hook_denied = "mitm_hook_denied"
let reason_mitm_required = "mitm_required"
let reason_not_allowed = "not_allowed"
let reason_not_allowed_local = "not_allowed_local"
let reason_policy_denied = "policy_denied"
let reason_proxy_disabled = "proxy_disabled"
let reason_unix_socket_unsupported = "unix_socket_unsupported"
(* ---- config.rs types ---- *)
type network_mode = Limited | Full
let network_mode_name = function Limited -> "limited" | Full -> "full"
let allows_method mode method_ =
  match mode with
  | Full -> true
  | Limited -> List.mem method_ [ "GET"; "HEAD"; "OPTIONS" ]
type domain_permission = Allow_domain | Deny_domain
type domain_entry = { entry_pattern : string;
                      entry_permission : domain_permission }
type unix_socket_permission = Allow_socket | Deny_socket
type proxy_config = {
  cfg_enabled : bool;
  cfg_proxy_url : string;
  cfg_enable_socks5 : bool;
  cfg_transparent_tcp : bool;
  cfg_socks_url : string;
  cfg_enable_socks5_udp : bool;
  cfg_allow_upstream_proxy : bool;
  cfg_dangerously_allow_non_loopback_proxy : bool;
  cfg_dangerously_allow_all_unix_sockets : bool option;
  cfg_mode : network_mode;
  cfg_domains : domain_entry list option;
  cfg_review_domains : string list;
  cfg_unix_sockets : (string * unix_socket_permission) list option;
  cfg_allow_local_binding : bool option;
  cfg_mitm : bool;
  cfg_mitm_ca : string option;
  cfg_credential_broker : bool;
  cfg_credential_broker_enabled_mitm : bool;
  cfg_credential_provider_env_keys : string list;
  cfg_credential_broker_openai_host : string option;
  cfg_dangerously_allow_plaintext_credential_injection : bool;
  cfg_mitm_hooks : string list;
}
let default_proxy_url = "http://127.0.0.1:3128"
let default_socks_url = "http://127.0.0.1:8081"
let default_proxy_config =
  { cfg_enabled = false; cfg_proxy_url = default_proxy_url;
    cfg_enable_socks5 = true; cfg_transparent_tcp = false;
    cfg_socks_url = default_socks_url; cfg_enable_socks5_udp = true;
    cfg_allow_upstream_proxy = true;
    cfg_dangerously_allow_non_loopback_proxy = false;
    cfg_dangerously_allow_all_unix_sockets = None; cfg_mode = Full;
    cfg_domains = None; cfg_review_domains = [];
    cfg_unix_sockets = None; cfg_allow_local_binding = None;
    cfg_mitm = false; cfg_mitm_ca = None;
    cfg_credential_broker = false;
    cfg_credential_broker_enabled_mitm = false;
    cfg_credential_provider_env_keys = [];
    cfg_credential_broker_openai_host = None;
    cfg_dangerously_allow_plaintext_credential_injection = false;
    cfg_mitm_hooks = [] }
let allow_local_binding cfg =
  match cfg.cfg_allow_local_binding with Some v -> v | None -> false
let set_credential_broker_enabled cfg enabled =
  let cfg = { cfg with cfg_credential_broker = enabled } in
  if enabled then
    { cfg with
      cfg_credential_broker_enabled_mitm =
        cfg.cfg_credential_broker_enabled_mitm || not cfg.cfg_mitm;
      cfg_mitm = true }
  else if cfg.cfg_credential_broker_enabled_mitm then
    { cfg with
      cfg_mitm = cfg.cfg_mitm_hooks <> [] || cfg.cfg_mitm_ca <> None;
      cfg_credential_broker_enabled_mitm = false }
  else cfg
(* trusted_credential_broker_host: https, no userinfo, host
   normalized. URL shape only; no request is made. *)
let trusted_credential_broker_host base_url =
  let lower = String.lowercase_ascii base_url in
  let prefix = "https://" in
  let plen = String.length prefix in
  if String.length lower < plen || String.sub lower 0 plen <> prefix
  then None
  else
    let rest = String.sub base_url plen (String.length base_url - plen) in
    let authority =
      match String.index_opt rest '/' with
      | Some i -> String.sub rest 0 i
      | None -> rest
    in
    if authority = "" || String.contains authority '@' then None
    else
      let host =
        if String.length authority > 0 && authority.[0] = '[' then
          match String.index_opt authority ']' with
          | Some i -> String.sub authority 1 (i - 1)
          | None -> authority
        else
          match String.rindex_opt authority ':' with
          | Some i -> String.sub authority 0 i
          | None -> authority
      in
      if host = "" then None else Some (Dm.normalize_host host)
let set_credential_broker_openai_base_url cfg base_url =
  { cfg with
    cfg_credential_broker_openai_host =
      (match base_url with
       | None -> None
       | Some url -> trusted_credential_broker_host url) }
let eq_ignore_ascii_case a b =
  String.lowercase_ascii a = String.lowercase_ascii b
(* is_provider_key is injected: the provider env-key registry
   lives in Codex_credential_broker_policy; configured provider
   env/url-prefix keys ride in cfg_credential_provider_env_keys. *)
let has_ambiguous_windows_credential_environment ~is_provider_key cfg
    environment =
  List.exists
    (fun (key, value) ->
      (is_provider_key key
       || List.exists (eq_ignore_ascii_case key)
            cfg.cfg_credential_provider_env_keys)
      && List.exists
           (fun (candidate, candidate_value) ->
             key <> candidate && eq_ignore_ascii_case key candidate
             && value <> candidate_value)
           environment)
    environment
let ambiguous_windows_warning =
  "credential brokerage disabled because shell environment \
   overrides contain conflicting case-insensitive provider keys"
(* Returns (config, warning option, context captured). Capture
   itself is the credential-broker context table, transcribed
   in Codex_credential_broker_live_table. *)
let configure_credential_broker_environment ~windows ~is_provider_key
    cfg environment =
  let cfg, warning =
    if
      windows && cfg.cfg_credential_broker
      && has_ambiguous_windows_credential_environment ~is_provider_key
           cfg environment
    then
      ( set_credential_broker_enabled cfg false,
        Some ambiguous_windows_warning )
    else (cfg, None)
  in
  (cfg, warning, cfg.cfg_credential_broker)
(* ---- domain / unix-socket entries ---- *)
let domain_entries cfg permission =
  match cfg.cfg_domains with
  | None -> None
  | Some entries ->
      (* config.rs domain_entries reads effective_entries
         (round 80: this copy filtered raw entries, so an
         allow+deny duplicate pattern appeared in
         allowed_domains and entered the allow set /
         constraint comparison as allowed): exact-pattern
         duplicates collapse to the max permission, deny wins
         in either order, first-seen order. *)
      let order =
        List.fold_left
          (fun acc e ->
            if List.mem e.entry_pattern acc then acc
            else acc @ [ e.entry_pattern ])
          [] entries
      in
      let selected =
        List.filter_map
          (fun pattern ->
            let effective =
              if
                List.exists
                  (fun e ->
                    e.entry_pattern = pattern
                    && e.entry_permission = Deny_domain)
                  entries
              then Deny_domain
              else Allow_domain
            in
            if effective = permission then Some pattern else None)
          order
      in
      if selected = [] then None else Some selected
let allowed_domains cfg = domain_entries cfg Allow_domain
let denied_domains cfg = domain_entries cfg Deny_domain
let allow_unix_sockets cfg =
  match cfg.cfg_unix_sockets with
  | None -> []
  | Some entries ->
      (* Upstream entries is a BTreeMap (round 80: this copy
         filtered the raw list, so an allow+deny duplicate path
         still read as allowed): last write wins per exact
         path, iteration in sorted path order. *)
      let collapsed =
        List.fold_left
          (fun acc (path, permission) ->
            (path, permission) :: List.remove_assoc path acc)
          [] entries
      in
      List.filter_map
        (fun (path, permission) ->
          if permission = Allow_socket then Some path else None)
        (List.sort (fun (a, _) (b, _) -> String.compare a b) collapsed)
let upsert_domain_permission cfg host permission normalize =
  let entries = match cfg.cfg_domains with Some e -> e | None -> [] in
  let normalized_host = normalize host in
  let retained =
    List.filter
      (fun e -> normalize e.entry_pattern <> normalized_host)
      entries
  in
  let entries =
    retained @ [ { entry_pattern = host; entry_permission = permission } ]
  in
  { cfg with cfg_domains = (if entries = [] then None else Some entries) }
let set_domain_entries cfg entries permission =
  let existing = match cfg.cfg_domains with Some e -> e | None -> [] in
  let retained =
    List.filter (fun e -> e.entry_permission <> permission) existing
  in
  let rec add acc = function
    | [] -> acc
    | entry :: rest ->
        if
          List.exists
            (fun e ->
              e.entry_pattern = entry && e.entry_permission = permission)
            acc
        then add acc rest
        else
          add
            (acc
             @ [ { entry_pattern = entry; entry_permission = permission } ])
            rest
  in
  let entries = add retained entries in
  { cfg with cfg_domains = (if entries = [] then None else Some entries) }
let set_allowed_domains cfg domains =
  set_domain_entries cfg domains Allow_domain
let set_denied_domains cfg domains =
  set_domain_entries cfg domains Deny_domain
let compile_allowlist_ok patterns =
  match Dm.domain_pattern_set_new patterns Dm.Allow_global with
  | Ok _ -> true
  | Error _ -> false
let compile_denylist_ok patterns =
  match Dm.domain_pattern_set_new patterns Dm.Reject_global with
  | Ok _ -> true
  | Error _ -> false
(* apply_saved_domain_rules: valid saved denials apply even when
   a malformed batch invalidates its grants; denial upserts
   normalize by ASCII lowercase only, grants by normalize_host. *)
let apply_saved_domain_rules cfg allowed denied =
  let valid_denials = compile_denylist_ok denied in
  let cfg =
    if valid_denials && compile_allowlist_ok allowed then
      List.fold_left
        (fun acc host ->
          upsert_domain_permission acc host Allow_domain Dm.normalize_host)
        cfg allowed
    else cfg
  in
  List.fold_left
    (fun acc host ->
      if (not valid_denials) && not (compile_denylist_ok [ host ]) then acc
      else
        upsert_domain_permission acc host Deny_domain
          String.lowercase_ascii)
    cfg denied
let set_unix_socket_entries cfg entries permission =
  let existing =
    match cfg.cfg_unix_sockets with Some e -> e | None -> []
  in
  let retained =
    List.filter (fun (_, p) -> p <> permission) existing
  in
  let rec add acc = function
    | [] -> acc
    | entry :: rest ->
        add
          (List.filter (fun (path, _) -> path <> entry) acc
           @ [ (entry, permission) ])
          rest
  in
  { cfg with cfg_unix_sockets = Some (add retained entries) }
let set_allow_unix_sockets cfg sockets =
  set_unix_socket_entries cfg sockets Allow_socket
(* ---- socket_path.rs ---- *)
type path_convention = Posix_convention | Windows_convention
let windows_path_is_absolute path =
  let n = String.length path in
  let is_sep c = c = '\\' || c = '/' in
  let is_alpha c =
    (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
  in
  if n >= 3 && is_alpha path.[0] && path.[1] = ':' && is_sep path.[2]
  then true
  else if n >= 2 && is_sep path.[0] && is_sep path.[1] then
    if n >= 4 && String.sub path 0 4 = "\\\\?\\" then true
    else if n >= 3 && path.[2] = '.' && n >= 4 && is_sep path.[3] then
      true
    else
      let rest = String.sub path 2 (n - 2) in
      let parts =
        String.split_on_char '\\' rest
        |> List.concat_map (String.split_on_char '/')
      in
      match parts with
      | server :: share :: _ -> server <> "" && share <> ""
      | _ -> false
  else false
let socket_path_is_absolute convention path =
  (String.length path > 0 && path.[0] = '/')
  ||
  match convention with
  | Some Posix_convention -> false
  | Some Windows_convention | None -> windows_path_is_absolute path
let validate_unix_socket_allowlist_paths cfg convention =
  let rec go index = function
    | [] -> Ok ()
    | socket_path :: rest ->
        if
          socket_path_is_absolute convention socket_path
          && not (String.contains socket_path '\000')
        then go (index + 1) rest
        else
          Error
            (Printf.sprintf
               "invalid network.allow_unix_sockets[%d]: expected a \
                NUL-free absolute path, got %S"
               index socket_path)
  in
  go 0 (allow_unix_sockets cfg)
(* ---- host/port parsing ---- *)
type socket_address_parts = { part_host : string; part_port : int }
let trim s =
  let n = String.length s in
  let rec lo i =
    if i < n && (s.[i] = ' ' || s.[i] = '\t' || s.[i] = '\n'
                 || s.[i] = '\r')
    then lo (i + 1)
    else i
  in
  let rec hi i =
    if i > 0 && (s.[i - 1] = ' ' || s.[i - 1] = '\t'
                  || s.[i - 1] = '\n' || s.[i - 1] = '\r')
    then hi (i - 1)
    else i
  in
  let a = lo 0 and b = hi n in
  if b <= a then "" else String.sub s a (b - a)
let parse_port s =
  match int_of_string_opt s with
  | Some p when p >= 0 && p <= 65535 -> Some p
  | _ -> None
let missing_host_error input =
  "missing host in network proxy address: " ^ input
let parse_host_port_fallback input default_port =
  let without_scheme =
    match String.index_opt input ':' with
    | Some i
      when i + 2 < String.length input
           && String.sub input i 3 = "://" ->
        String.sub input (i + 3) (String.length input - i - 3)
    | _ -> input
  in
  let host_port =
    match String.index_opt without_scheme '/' with
    | Some i -> String.sub without_scheme 0 i
    | None -> without_scheme
  in
  let host_port =
    match String.rindex_opt host_port '@' with
    | Some i ->
        String.sub host_port (i + 1) (String.length host_port - i - 1)
    | None -> host_port
  in
  if String.length host_port > 0 && host_port.[0] = '[' then
    match String.index_opt host_port ']' with
    | Some end_ ->
        let host = String.sub host_port 1 (end_ - 1) in
        if host = "" then Error (missing_host_error input)
        else
          let rest =
            String.sub host_port (end_ + 1)
              (String.length host_port - end_ - 1)
          in
          let port =
            if String.length rest > 1 && rest.[0] = ':' then
              match
                parse_port
                  (String.sub rest 1 (String.length rest - 1))
              with
              | Some p -> p
              | None -> default_port
            else default_port
          in
          Ok { part_host = host; part_port = port }
    | None -> Ok { part_host = host_port; part_port = default_port }
  else
    let colons =
      String.fold_left
        (fun acc c -> if c = ':' then acc + 1 else acc)
        0 host_port
    in
    if colons = 1 then
      match String.rindex_opt host_port ':' with
      | Some i ->
          let host = String.sub host_port 0 i in
          if host = "" then Error (missing_host_error input)
          else
            let port_s =
              String.sub host_port (i + 1)
                (String.length host_port - i - 1)
            in
            Ok
              { part_host = host;
                part_port =
                  (match parse_port port_s with
                   | Some p -> p
                   | None -> default_port) }
      | None -> Ok { part_host = host_port; part_port = default_port }
    else if host_port = "" then Error (missing_host_error input)
    else Ok { part_host = host_port; part_port = default_port }
let contains_sub s sub =
  let n = String.length s and m = String.length sub in
  let rec go i =
    i + m <= n && (String.sub s i m = sub || go (i + 1))
  in
  m = 0 || go 0
let parse_host_port url default_port =
  let trimmed = trim url in
  if trimmed = "" then Error (missing_host_error url)
  else if
    Dm.is_ipv6_literal trimmed
    && not (String.length trimmed > 0 && trimmed.[0] = '[')
  then Ok { part_host = trimmed; part_port = default_port }
  else
    (* URL-parser arm, reduced to its observable shape: scheme,
       userinfo, path/query/fragment stripped, bracketed host
       unbracketed, explicit port kept, invalid port falls to
       the fallback parser exactly as upstream. *)
    let candidate =
      if contains_sub trimmed "://" then trimmed
      else "http://" ^ trimmed
    in
    match String.index_opt candidate ':' with
    | Some i
      when i + 2 < String.length candidate
           && String.sub candidate i 3 = "://" ->
        let rest =
          String.sub candidate (i + 3)
            (String.length candidate - i - 3)
        in
        let authority =
          let cut =
            List.fold_left
              (fun acc c ->
                match String.index_opt rest c with
                | Some j -> min acc j
                | None -> acc)
              (String.length rest) [ '/'; '?'; '#' ]
          in
          String.sub rest 0 cut
        in
        let authority =
          match String.rindex_opt authority '@' with
          | Some j ->
              String.sub authority (j + 1)
                (String.length authority - j - 1)
          | None -> authority
        in
        if authority = "" then Error (missing_host_error url)
        else if authority.[0] = '[' then
          match String.index_opt authority ']' with
          | Some end_ ->
              let host = String.sub authority 1 (end_ - 1) in
              if host = "" then Error (missing_host_error url)
              else
                let tail =
                  String.sub authority (end_ + 1)
                    (String.length authority - end_ - 1)
                in
                if tail = "" then
                  Ok { part_host = host; part_port = default_port }
                else if String.length tail > 1 && tail.[0] = ':' then
                  match
                    parse_port
                      (String.sub tail 1 (String.length tail - 1))
                  with
                  | Some p -> Ok { part_host = host; part_port = p }
                  | None -> parse_host_port_fallback trimmed default_port
                else parse_host_port_fallback trimmed default_port
          | None -> parse_host_port_fallback trimmed default_port
        else
          let colons =
            String.fold_left
              (fun acc c -> if c = ':' then acc + 1 else acc)
              0 authority
          in
          if colons = 0 then
            Ok { part_host = authority; part_port = default_port }
          else if colons = 1 then
            let j = String.rindex authority ':' in
            let host = String.sub authority 0 j in
            let port_s =
              String.sub authority (j + 1)
                (String.length authority - j - 1)
            in
            if host = "" then Error (missing_host_error url)
            else
              match parse_port port_s with
              | Some p -> Ok { part_host = host; part_port = p }
              | None -> parse_host_port_fallback trimmed default_port
          else parse_host_port_fallback trimmed default_port
    | _ -> parse_host_port_fallback trimmed default_port
let format_host_and_port host port =
  if String.contains host ':' then
    Printf.sprintf "[%s]:%d" host port
  else Printf.sprintf "%s:%d" host port
let host_and_port_from_network_addr value default_port =
  let trimmed = trim value in
  if trimmed = "" then "<missing>"
  else
    match parse_host_port trimmed default_port with
    | Ok parts -> format_host_and_port parts.part_host parts.part_port
    | Error _ -> format_host_and_port trimmed default_port
let is_loopback_host host =
  host = "127.0.0.1" || host = "::1"
  || (String.length host > 4 && String.sub host 0 4 = "127.")
let resolve_addr url default_port =
  match parse_host_port url default_port with
  | Error e -> Error e
  | Ok parts ->
      let host =
        if eq_ignore_ascii_case parts.part_host "localhost" then
          "127.0.0.1"
        else parts.part_host
      in
      if Dm.is_ip_literal host then Ok (host, parts.part_port)
      else Ok ("127.0.0.1", parts.part_port)
(* ---- clamp_bind_addrs, with verbatim warnings ---- *)
let clamp_non_loopback (ip, port) allow_non_loopback name
    override_setting_name =
  if is_loopback_host ip then ((ip, port), None)
  else if allow_non_loopback then
    ( (ip, port),
      Some
        (Printf.sprintf "DANGEROUS: %s listening on non-loopback \
                         address %s"
           name (format_host_and_port ip port)) )
  else
    ( ("127.0.0.1", port),
      Some
        (Printf.sprintf
           "%s requested non-loopback bind (%s); clamping to \
            127.0.0.1:%d (set %s to override)"
           name (format_host_and_port ip port) port
           override_setting_name) )
let clamp_bind_addrs http_addr socks_addr cfg =
  let http_addr, w1 =
    clamp_non_loopback http_addr
      cfg.cfg_dangerously_allow_non_loopback_proxy "HTTP proxy"
      "dangerously_allow_non_loopback_proxy"
  in
  let socks_addr, w2 =
    clamp_non_loopback socks_addr
      cfg.cfg_dangerously_allow_non_loopback_proxy "SOCKS5 proxy"
      "dangerously_allow_non_loopback_proxy"
  in
  let warnings = List.filter_map (fun w -> w) [ w1; w2 ] in
  if
    allow_unix_sockets cfg = []
    && not
         (match cfg.cfg_dangerously_allow_all_unix_sockets with
          | Some v -> v
          | None -> false)
  then (http_addr, socks_addr, warnings)
  else
    let http_addr, warnings =
      if
        cfg.cfg_dangerously_allow_non_loopback_proxy
        && not (is_loopback_host (fst http_addr))
      then
        ( ("127.0.0.1", snd http_addr),
          warnings
          @ [ "unix socket proxying is enabled; ignoring \
               dangerously_allow_non_loopback_proxy and clamping \
               HTTP proxy to loopback" ] )
      else (http_addr, warnings)
    in
    let socks_addr, warnings =
      if
        cfg.cfg_dangerously_allow_non_loopback_proxy
        && not (is_loopback_host (fst socks_addr))
      then
        ( ("127.0.0.1", snd socks_addr),
          warnings
          @ [ "unix socket proxying is enabled; ignoring \
               dangerously_allow_non_loopback_proxy and clamping \
               SOCKS5 proxy to loopback" ] )
      else (socks_addr, warnings)
    in
    (http_addr, socks_addr, warnings)
type runtime_config = {
  runtime_http_addr : string * int;
  runtime_socks_addr : string * int;
  runtime_warnings : string list;
}
let resolve_runtime cfg convention =
  match validate_unix_socket_allowlist_paths cfg convention with
  | Error e -> Error e
  | Ok () -> (
      match resolve_addr cfg.cfg_proxy_url 3128 with
      | Error e ->
          Error ("invalid network.proxy_url: " ^ cfg.cfg_proxy_url
                 ^ ": " ^ e)
      | Ok http_addr -> (
          match resolve_addr cfg.cfg_socks_url 8081 with
          | Error e ->
              Error
                ("invalid network.socks_url: " ^ cfg.cfg_socks_url
                 ^ ": " ^ e)
          | Ok socks_addr ->
              let http_addr, socks_addr, warnings =
                clamp_bind_addrs http_addr socks_addr cfg
              in
              Ok
                { runtime_http_addr = http_addr;
                  runtime_socks_addr = socks_addr;
                  runtime_warnings = warnings }))
let managed_proxy_ports cfg convention =
  match resolve_runtime cfg convention with
  | Error e -> Error e
  | Ok runtime ->
      if snd runtime.runtime_http_addr = 0 then
        Error
          "network.proxy_url must use a fixed non-zero port for \
           managed proxy provisioning"
      else if cfg.cfg_enable_socks5 && snd runtime.runtime_socks_addr = 0
      then
        Error
          "network.socks_url must use a fixed non-zero port for \
           managed proxy provisioning"
      else
        let ports =
          snd runtime.runtime_http_addr
          :: (if cfg.cfg_enable_socks5 then
                [ snd runtime.runtime_socks_addr ]
              else [])
        in
        Ok (List.sort_uniq compare ports)
(* ---- connect_policy.rs ---- *)
let blocked_attempt_bit = 1
let dialed_attempt_bit = 2
let resolved_targets_denied_message =
  "all resolved addresses were blocked by network policy"
let network_target_rejected_message = "network target rejected by policy"
type dial_host = Dial_name of string | Dial_address of string
type dial_authorization =
  | Require_allowlist
  | Authorized_allow
  | Authorized_deny
type dial_policy = {
  dial_target_host : dial_host;
  dial_target_port : int;
  dial_grant : dial_authorization;
  dial_protocol : string;
  dial_client : string option;
  dial_method : string option;
}
let trim_end_dots s =
  let rec go n = if n > 0 && s.[n - 1] = '.' then go (n - 1) else n in
  String.sub s 0 (go (String.length s))
let dial_policy_for_target policy target_host target_port =
  if policy.dial_target_port <> target_port then None
  else
    let matches =
      match (policy.dial_target_host, target_host) with
      | Dial_name a, Dial_name b ->
          eq_ignore_ascii_case (trim_end_dots a) (trim_end_dots b)
      | Dial_name name, Dial_address ip
        when policy.dial_protocol = "socks5_tcp" ->
          (* SOCKS5 can encode a literal as a domain; match only
             the literal, never a DNS answer. IPv4 only upstream. *)
          Dm.parse_ipv4 (trim_end_dots name) <> None
          && trim_end_dots name = ip
      | a, b -> a = b
    in
    if matches then Some policy else None
let dial_authorization_for policy target_host target_port =
  match policy with
  | None -> Require_allowlist
  | Some p -> (
      match dial_policy_for_target p target_host target_port with
      | Some p -> p.dial_grant
      | None -> Require_allowlist)
(* is_non_public_ip is injected from Codex_network_proxy policy
   predicates; localhost name arm is exact here. *)
let is_non_public_target ~is_non_public_ip = function
  | Dial_address ip -> is_non_public_ip ip
  | Dial_name name ->
      eq_ignore_ascii_case (trim_end_dots name) "localhost"
let target_matches_non_public_addr host addr =
  match host with
  | Dial_address ip -> ip = addr
  | Dial_name name ->
      eq_ignore_ascii_case (trim_end_dots name) "localhost"
      && is_loopback_host addr
type dial_attempt_outcome =
  | Dial_allowed
  | Dial_blocked of string
(* TargetCheckedStreamConnector::connect decision order:
   resolved-target block, then non-public without allowance,
   else dial. Attempt bits accumulate BLOCKED/DIALED. *)
let dial_attempt_decision ~resolved_target_blocked ~is_non_public
    ~allows_non_public attempts =
  if resolved_target_blocked || (is_non_public && not allows_non_public)
  then
    ( attempts lor blocked_attempt_bit,
      Dial_blocked network_target_rejected_message )
  else (attempts lor dialed_attempt_bit, Dial_allowed)
let resolved_targets_denied ~result_is_error ~attempts ~has_policy =
  result_is_error && attempts = blocked_attempt_bit && has_policy
(* ---- responses.rs ---- *)
type http_response_shape = {
  response_status : int;
  response_headers : (string * string) list;
  response_body : string;
}
let text_response status body =
  { response_status = status;
    response_headers = [ ("content-type", "text/plain") ];
    response_body = body }
let json_response serialized =
  match serialized with
  | Ok body ->
      { response_status = 200;
        response_headers = [ ("content-type", "application/json") ];
        response_body = body }
  | Error _ ->
      { response_status = 200;
        response_headers = [ ("content-type", "application/json") ];
        response_body = "{}" }
let blocked_header_value reason =
  if reason = reason_not_allowed || reason = reason_not_allowed_local
  then "blocked-by-allowlist"
  else if reason = reason_denied then "blocked-by-denylist"
  else if reason = reason_method_not_allowed then
    "blocked-by-method-policy"
  else if reason = reason_mitm_hook_denied then "blocked-by-mitm-hook"
  else if reason = reason_mitm_required then "blocked-by-mitm-required"
  else "blocked-by-policy"
let blocked_message reason =
  if reason = reason_not_allowed then "Domain not in allowlist."
  else if reason = reason_not_allowed_local then
    "Sandbox policy blocks local/private network addresses."
  else if reason = reason_denied then
    "Domain denied by the sandbox policy."
  else if reason = reason_method_not_allowed then
    "Method not allowed in limited mode."
  else if reason = reason_mitm_hook_denied then
    "HTTPS request denied by MITM hook policy."
  else if reason = reason_mitm_required then
    "MITM required for limited HTTPS."
  else if reason = reason_proxy_disabled then
    "network proxy is disabled"
  else "Request blocked by network policy."
let blocked_text_response reason =
  { response_status = 403;
    response_headers =
      [ ("content-type", "text/plain");
        ("x-proxy-error", blocked_header_value reason) ];
    response_body = blocked_message reason }
type policy_decision_details = {
  detail_decision : string;
  detail_reason : string;
  detail_source : string;
  detail_protocol : string;
  detail_host : string;
  detail_port : int;
}
let blocked_message_with_policy reason _details = blocked_message reason
let blocked_text_response_with_policy reason details =
  { (blocked_text_response reason) with
    response_body = blocked_message_with_policy reason details }
(* ---- differential scan registry extension 415-429 ---- *)
type differential_surface = {
  surface_id : int;
  surface_name : string;
  surface_upstream : string;
  surface_module : string;
  surface_verdict : string;
}
let differential_surfaces_proxy_config =
  let entry surface_id surface_name surface_upstream =
    { surface_id; surface_name; surface_upstream;
      surface_module = "codex_proxy_config_dial_policy";
      surface_verdict = "not-run" }
  in
  [ entry 415 "proxy config defaults broker mitm toggle restore"
      "network-proxy/src/config.rs";
    entry 416 "ambiguous windows credential environment disable"
      "network-proxy/src/config.rs";
    entry 417 "domain entries allow deny empty none shape"
      "network-proxy/src/config.rs";
    entry 418 "set domain entries preserve opposite permission"
      "network-proxy/src/config.rs";
    entry 419 "apply saved domain rules malformed grant denial"
      "network-proxy/src/config.rs";
    entry 420 "trusted credential broker host https no userinfo"
      "network-proxy/src/config.rs";
    entry 421 "clamp bind addrs unix socket loopback warnings"
      "network-proxy/src/config.rs";
    entry 422 "parse host port scheme userinfo ipv6 fallback"
      "network-proxy/src/config.rs";
    entry 423 "resolve runtime managed proxy ports fixed nonzero"
      "network-proxy/src/config.rs";
    entry 424 "unix socket allowlist absolute path validation"
      "network-proxy/src/socket_path.rs";
    entry 425 "dial policy target root dot socks literal match"
      "network-proxy/src/connect_policy.rs";
    entry 426 "dial attempt blocked dialed bits denied outcome"
      "network-proxy/src/connect_policy.rs";
    entry 427 "blocked header value message reason table"
      "network-proxy/src/responses.rs";
    entry 428 "text json blocked response shapes status headers"
      "network-proxy/src/responses.rs";
    { surface_id = 429;
      surface_name = "filename naming scan resident semantic names";
      surface_upstream = "occx/lib/sandbox/COVERAGE.md";
      surface_module = "codex_proxy_config_dial_policy";
      surface_verdict = "not-run" } ]
let differential_proxy_config_count =
  List.length differential_surfaces_proxy_config
let proxy_config_dial_policy_hold =
  differential_proxy_config_count = 15
  && allows_method Limited "GET" && not (allows_method Limited "POST")
  && blocked_message reason_not_allowed = "Domain not in allowlist."
  && host_and_port_from_network_addr "" 3128 = "<missing>"
  && (match parse_host_port "2001:db8::1" 3128 with
      | Ok parts -> parts.part_host = "2001:db8::1"
      | Error _ -> false)
