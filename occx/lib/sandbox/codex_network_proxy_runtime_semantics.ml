(* Completeness deepening round 8: plan-only / network-proxy.
   Semantic 1:1 transcription against upstream 52baeae of
   network-proxy/src/runtime.rs (3,035 lines), the largest
   network-proxy body earlier rounds only reached through
   fragments: the attribution registry projection in
   Codex_proxy_attribution, the blocked/domain summary in
   Codex_proxy_windows_residual, configured_host_decision in
   Codex_helper_stage_order, and the audit types in round 7's
   Codex_network_policy_audit_transaction_semantics.  Below:
   BlockedRequest construction + violation log line (serde
   field order / skip rules), ConfigState::new /
   with_platform_roots over state.rs build_policy_state,
   configured_host_decision, local_aws_signers, the
   ConfigReloader / BlockedRequestObserver trait impls
   (static, Arc forwarding, closure), LocalBindingPolicy
   resolve/resolved_config, every NetworkProxyState
   constructor, execution attribution register/unregister/
   revoke/for_execution_token/for_environment_id, the
   observer/span/metadata setters, credential-broker binding
   and every broker delegation in upstream order,
   install_config / revoke_file_credentials, prepare_
   credential_file gates, inject_mitm_request_credentials
   original-header arbitration, current_cfg / patterns /
   enabled / plaintext reads, force_reload /
   replace_config_state / reload_if_needed (blocked queue
   and, except force_reload, blocked_total preservation),
   host_requires_review, host_blocked{,_with_local_binding,
   _with_lookup} decision order, record_blocked FIFO cap,
   blocked_snapshot / drain_blocked, is_unix_socket_allowed,
   method/upstream/local-binding/mode reads, resolved_
   target_blocked, set_network_mode and update_domain_list
   optimistic-retry loops, evaluate_mitm_hook_request,
   bind_jwt_bearer_grant, host_mitm_requirement, and the
   free helpers host_resolves_to_non_public_ip,
   log_policy_changes, log_domain_list_changes,
   domains_match_host_or_unscoped, is_explicit_local_
   allowlisted, unix_timestamp, unix_socket_permissions_
   supported.

   Host effects enter as injected inputs at the upstream
   call boundary: DNS lookup outcome (incl. timeout), clock,
   canonicalize, MITM-state construction, hook evaluation,
   JWT binding, credential-broker/cache operations, parent
   environment capture, and the tracing sink (collected in
   [logs]).  Live listener/TLS/stream execution and the
   macOS unix-socket arm remain unverified on this Linux
   host (platform_verified = false), not claimed executed.
   ococ overlap registered only: no ococ network proxy
   exists; normalize_host / pattern sets / IP classification
   are reused copy-style from existing occx modules, no ococ
   library linking. *)

let platform_verified = false

module Dm = Codex_domain_matcher
module Sdp = Codex_seccomp_domain_policy
module Cfg = Codex_proxy_config_dial_policy

let max_blocked_events = 200
let dns_lookup_timeout_secs = 2
let network_policy_violation_prefix = "CODEX_NETWORK_POLICY_VIOLATION"

(* ---- audit metadata / host decision types ---- *)

type audit_metadata = {
  conversation_id : string option;
  app_version : string option;
  user_account_id : string option;
  auth_mode : string option;
  originator : string option;
  user_email : string option;
  terminal_type : string option;
  model : string option;
  slug : string option;
}

let default_audit_metadata =
  { conversation_id = None; app_version = None; user_account_id = None;
    auth_mode = None; originator = None; user_email = None;
    terminal_type = None; model = None; slug = None }

type host_block_reason = Denied | Not_allowed | Not_allowed_local

let host_block_reason_as_str = function
  | Denied -> Cfg.reason_denied
  | Not_allowed -> Cfg.reason_not_allowed
  | Not_allowed_local -> Cfg.reason_not_allowed_local

(* Display for HostBlockReason writes as_str. *)
let host_block_reason_display = host_block_reason_as_str

type host_authorization = Require_allowlist | Approved

type host_block_decision =
  | Allowed
  | Blocked of host_block_reason

type host_mitm_requirement =
  | Mitm_none
  | Mitm_credential of brokered_protocols
  | Mitm_always

and brokered_protocols = { proto_tls : bool; proto_http : bool }

(* ---- config / constraints records (runtime.rs fields) ---- *)

type runtime_config = {
  cfg_enabled : bool;
  cfg_mode : Cfg.network_mode;
  cfg_domains : Cfg.domain_entry list option;
  cfg_review_domains : string list;
  cfg_allow_unix_sockets : string list;
  cfg_allow_local_binding : bool option;
  cfg_dangerously_allow_all_unix_sockets : bool option;
  cfg_allow_upstream_proxy : bool;
  cfg_mitm : bool;
  cfg_mitm_ca_present : bool;
  cfg_credential_broker : bool;
  cfg_transparent_tcp : bool;
  cfg_enable_socks5 : bool;
  cfg_dangerously_allow_plaintext_credential_injection : bool;
  cfg_credential_broker_context : (string * string) list;
}

let default_runtime_config =
  { cfg_enabled = false; cfg_mode = Cfg.Full; cfg_domains = None;
    cfg_review_domains = []; cfg_allow_unix_sockets = [];
    cfg_allow_local_binding = None;
    cfg_dangerously_allow_all_unix_sockets = None;
    cfg_allow_upstream_proxy = true; cfg_mitm = false;
    cfg_mitm_ca_present = false; cfg_credential_broker = false;
    cfg_transparent_tcp = false; cfg_enable_socks5 = true;
    cfg_dangerously_allow_plaintext_credential_injection = false;
    cfg_credential_broker_context = [] }

let domain_entries config permission =
  match config.cfg_domains with
  | None -> None
  | Some entries ->
      (* effective_entries: deny wins exact-pattern duplicates. *)
      let order =
        List.fold_left
          (fun acc (e : Cfg.domain_entry) ->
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
                  (fun (e : Cfg.domain_entry) ->
                    e.entry_pattern = pattern
                    && e.entry_permission = Cfg.Deny_domain)
                  entries
              then Cfg.Deny_domain
              else Cfg.Allow_domain
            in
            if effective = permission then Some pattern else None)
          order
      in
      if selected = [] then None else Some selected

let allowed_domains config = domain_entries config Cfg.Allow_domain
let denied_domains config = domain_entries config Cfg.Deny_domain

let set_allowed_domains config domains =
  let existing = match config.cfg_domains with Some e -> e | None -> [] in
  let retained =
    List.filter
      (fun (e : Cfg.domain_entry) -> e.entry_permission <> Cfg.Allow_domain)
      existing
  in
  let entries =
    retained
    @ List.map
        (fun pattern ->
          { Cfg.entry_pattern = pattern;
            Cfg.entry_permission = Cfg.Allow_domain })
        domains
  in
  { config with
    cfg_domains = (if entries = [] then None else Some entries) }

let upsert_domain_permission config host permission =
  let entries = match config.cfg_domains with Some e -> e | None -> [] in
  let normalized = Dm.normalize_host host in
  let retained =
    List.filter
      (fun (e : Cfg.domain_entry) ->
        Dm.normalize_host e.entry_pattern <> normalized)
      entries
  in
  { config with
    cfg_domains =
      Some
        (retained
        @ [ { Cfg.entry_pattern = host; Cfg.entry_permission = permission } ])
  }

type runtime_constraints = {
  constraint_id : string;
  constraint_enabled : bool option;
  constraint_allowed_domains : string list option;
  constraint_allowlist_expansion_enabled : bool option;
  (* state.rs NetworkProxyConstraints denied arm; the earlier
     projection dropped it, so a fixed managed denylist could
     not be carried into update_domain_list at all (fail-open
     for add_denied_domain expansion). *)
  constraint_denied_domains : string list option;
  constraint_denylist_expansion_enabled : bool option;
}

let default_constraints =
  { constraint_id = "default"; constraint_enabled = None;
    constraint_allowed_domains = None;
    constraint_allowlist_expansion_enabled = None;
    constraint_denied_domains = None;
    constraint_denylist_expansion_enabled = None }

(* state.rs validate_policy_against_constraints over the runtime
   projection: the full field-order validator lives in
   Codex_proxy_upstream_policy; this bridge supplies the runtime
   config/constraints arms (enabled, allowed/denied domains and
   both expansion switches).  Fields the runtime projection does
   not carry (mode ceiling beyond the config mode, non-loopback,
   unix-socket ceiling) enter as unconstrained, never tightened;
   the MITM-hook arm stays with its owning surface.  This is the
   production [validate] update_domain_list expects, so a fixed
   managed baseline actually rejects add_*_domain expansion. *)
let validate_against_constraints config constraints =
  let module Ups = Codex_proxy_upstream_policy in
  let policy_config =
    { Ups.policy_enabled = config.cfg_enabled;
      Ups.policy_mode =
        (match config.cfg_mode with
         | Cfg.Limited -> Ups.Network_limited
         | Cfg.Full -> Ups.Network_full);
      Ups.policy_allow_upstream_proxy = config.cfg_allow_upstream_proxy;
      Ups.policy_dangerously_allow_non_loopback_proxy = false;
      Ups.policy_dangerously_allow_all_unix_sockets =
        config.cfg_dangerously_allow_all_unix_sockets;
      Ups.policy_allowed_domains =
        Option.value (allowed_domains config) ~default:[];
      Ups.policy_denied_domains =
        Option.value (denied_domains config) ~default:[];
      Ups.policy_allow_unix_sockets = config.cfg_allow_unix_sockets;
      Ups.policy_allow_local_binding =
        Option.value config.cfg_allow_local_binding ~default:false;
      Ups.policy_mitm = config.cfg_mitm;
      Ups.policy_credential_broker = config.cfg_credential_broker;
      Ups.policy_transparent_tcp = config.cfg_transparent_tcp;
      Ups.policy_enable_socks5 = config.cfg_enable_socks5;
      Ups.policy_mitm_ca_present = config.cfg_mitm_ca_present }
  in
  let policy_constraints =
    { Ups.empty_policy_constraints with
      Ups.constraint_enabled = constraints.constraint_enabled;
      Ups.constraint_allowed_domains =
        constraints.constraint_allowed_domains;
      Ups.constraint_allowlist_expansion_enabled =
        constraints.constraint_allowlist_expansion_enabled;
      Ups.constraint_denied_domains =
        constraints.constraint_denied_domains;
      Ups.constraint_denylist_expansion_enabled =
        constraints.constraint_denylist_expansion_enabled }
  in
  match
    Ups.validate_policy_against_constraints policy_config
      policy_constraints
      ~pattern_allows:(fun managed candidate ->
        Sdp.domain_pattern_allows
          (Sdp.parse_domain_pattern_for_constraints managed)
          (Sdp.parse_domain_pattern_for_constraints candidate))
  with
  | Ok () -> Ok ()
  | Error error -> Error (Ups.constraint_error_message error)

(* ---- BlockedRequest ---- *)

type blocked_request = {
  blocked_host : string;
  blocked_reason : string;
  blocked_client : string option;
  blocked_method : string option;
  blocked_mode : Cfg.network_mode option;
  blocked_protocol : string;
  mutable blocked_execution_id : string option;
  blocked_decision : string option;
  blocked_source : string option;
  blocked_port : int option;
  blocked_timestamp : int64;
}

type blocked_request_args = {
  args_host : string;
  args_reason : string;
  args_client : string option;
  args_method : string option;
  args_mode : Cfg.network_mode option;
  args_protocol : string;
  args_decision : string option;
  args_source : string option;
  args_port : int option;
}

let unix_timestamp ~now = now

let blocked_request_new ~now args =
  { blocked_host = args.args_host; blocked_reason = args.args_reason;
    blocked_client = args.args_client; blocked_method = args.args_method;
    blocked_mode = args.args_mode; blocked_protocol = args.args_protocol;
    blocked_execution_id = None; blocked_decision = args.args_decision;
    blocked_source = args.args_source; blocked_port = args.args_port;
    blocked_timestamp = unix_timestamp ~now }

let json_escape s =
  let buf = Buffer.create (String.length s + 2) in
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string buf "\\\""
      | '\\' -> Buffer.add_string buf "\\\\"
      | '\n' -> Buffer.add_string buf "\\n"
      | '\r' -> Buffer.add_string buf "\\r"
      | '\t' -> Buffer.add_string buf "\\t"
      | c when Char.code c < 0x20 ->
          Buffer.add_string buf (Printf.sprintf "\\u%04x" (Char.code c))
      | c -> Buffer.add_char buf c)
    s;
  Buffer.contents buf

let json_string s = "\"" ^ json_escape s ^ "\""

let json_opt_string = function
  | None -> "null"
  | Some s -> json_string s

(* serde Serialize: declaration order; execution_id skipped
   entirely; decision/source/port skip_serializing_if none;
   client/method/mode serialize as null.  NetworkMode serde
   names are the config spellings. *)
let blocked_request_to_json entry =
  let fields =
    [ "\"host\":" ^ json_string entry.blocked_host;
      "\"reason\":" ^ json_string entry.blocked_reason;
      "\"client\":" ^ json_opt_string entry.blocked_client;
      "\"method\":" ^ json_opt_string entry.blocked_method;
      "\"mode\":"
      ^ (match entry.blocked_mode with
         | None -> "null"
         | Some mode -> json_string (Cfg.network_mode_name mode));
      "\"protocol\":" ^ json_string entry.blocked_protocol ]
    @ (match entry.blocked_decision with
       | None -> []
       | Some d -> [ "\"decision\":" ^ json_string d ])
    @ (match entry.blocked_source with
       | None -> []
       | Some s -> [ "\"source\":" ^ json_string s ])
    @ (match entry.blocked_port with
       | None -> []
       | Some p -> [ "\"port\":" ^ string_of_int p ])
    @ [ "\"timestamp\":" ^ Int64.to_string entry.blocked_timestamp ]
  in
  "{" ^ String.concat "," fields ^ "}"

(* serialize is injected so the Err arm (debug log + bare
   host/reason fallback) stays reachable exactly as upstream. *)
let blocked_request_violation_log_line ~serialize ~log entry =
  match serialize entry with
  | Ok json -> network_policy_violation_prefix ^ " " ^ json
  | Error err ->
      log
        ("debug: failed to serialize blocked request for violation log: "
        ^ err);
      Printf.sprintf "%s host=%s reason=%s" network_policy_violation_prefix
        entry.blocked_host entry.blocked_reason

(* ---- IP literal parsing (policy.rs call boundary) ---- *)

let parse_ipv6_segments s =
  let embedded_v4 part =
    match Dm.parse_ipv4 part with
    | Some (a, b, c, d) -> Some [ (a lsl 8) lor b; (c lsl 8) lor d ]
    | None -> None
  in
  let hex_group g =
    if g = "" || String.length g > 4 then None
    else
      try
        let v = int_of_string ("0x" ^ g) in
        if v <= 0xFFFF then Some v else None
      with _ -> None
  in
  let parse_side side =
    if side = "" then Some []
    else
      let parts = String.split_on_char ':' side in
      let rec go = function
        | [] -> Some []
        | [ last ] -> (
            match embedded_v4 last with
            | Some segs -> Some segs
            | None -> (
                match hex_group last with
                | Some v -> Some [ v ]
                | None -> None))
        | part :: rest -> (
            match (hex_group part, go rest) with
            | Some v, Some segs -> Some (v :: segs)
            | _ -> None)
      in
      go parts
  in
  let find_double_colon =
    let n = String.length s in
    let rec go i =
      if i + 1 >= n then None
      else if s.[i] = ':' && s.[i + 1] = ':' then Some i
      else go (i + 1)
    in
    go 0
  in
  match find_double_colon with
  | None -> (
      match parse_side s with
      | Some segs when List.length segs = 8 -> Some segs
      | _ -> None)
  | Some i -> (
      let left = String.sub s 0 i in
      let right = String.sub s (i + 2) (String.length s - i - 2) in
      match (parse_side left, parse_side right) with
      | Some l, Some r ->
          let missing = 8 - List.length l - List.length r in
          if missing < 1 then None
          else Some (l @ List.init missing (fun _ -> 0) @ r)
      | _ -> None)

let parse_ip_addr s =
  match Dm.parse_ipv4 s with
  | Some (a, b, c, d) -> Some (Sdp.Ipv4 (a, b, c, d))
  | None -> (
      match parse_ipv6_segments s with
      | Some segs -> Some (Sdp.Ipv6 segs)
      | None -> None)

let ip_addr_to_string = function
  | Sdp.Ipv4 (a, b, c, d) -> Printf.sprintf "%d.%d.%d.%d" a b c d
  | Sdp.Ipv6 segs ->
      String.concat ":" (List.map (Printf.sprintf "%x") segs)

(* policy.rs numeric_host_address: std IpAddr parse first
   (IPv6 included), then WHATWG numeric IPv4 spellings. *)
let numeric_host_address host =
  let unscoped =
    Option.value (Dm.unscoped_ip_literal host) ~default:host
  in
  match parse_ip_addr unscoped with
  | Some ip -> Some ip
  | None -> Sdp.numeric_host_address host

(* policy.rs is_local_literal: localhost, or an unscoped
   std-parseable non-public IP literal.  Numeric spellings
   like 127.1 do NOT count here (unlike is_loopback_host). *)
let is_local_literal host =
  let unscoped =
    Option.value (Dm.unscoped_ip_literal host) ~default:host
  in
  host = "localhost"
  ||
  match parse_ip_addr unscoped with
  | Some ip -> Sdp.is_non_public_ip ip
  | None -> false

let host_parse input =
  let normalized = Dm.normalize_host input in
  if normalized = "" then Error "host is empty" else Ok normalized

(* ---- ConfigState ---- *)

type config_state = {
  executor_os : string;
  mutable state_config : runtime_config;
  brokerage_created_default_allowlist : bool;
  allow_set : Dm.domain_pattern_set;
  deny_set : Dm.domain_pattern_set;
  review_set : Dm.domain_pattern_set;
  mutable state_mitm : string option;
  mutable mitm_hooks : string list;
  mutable aws_signer_hooks : string list;
  state_constraints : runtime_constraints;
  mutable blocked : blocked_request list;
  mutable blocked_total : int64;
}

let domains_match_host_or_unscoped set host =
  Dm.is_match set host
  ||
  match Dm.unscoped_ip_literal host with
  | Some ip -> Dm.is_match set ip
  | None -> false

(* state.rs build_policy_state, upstream order.  Hook
   compilation and unix-socket path validation enter as
   injected inputs; their bodies live in mitm_hook.rs /
   config.rs surfaces transcribed in earlier rounds. *)
let build_policy_state ~compile_mitm_hooks ~validate_unix_socket_paths
    config constraints executor_os =
  let config =
    if constraints.constraint_enabled = Some false then
      { config with cfg_credential_broker = false }
    else config
  in
  let brokerage_created_proxy =
    config.cfg_credential_broker && not config.cfg_enabled
  in
  let brokerage_created_default_allowlist =
    brokerage_created_proxy
    && allowed_domains config = None
    && constraints.constraint_allowed_domains = None
  in
  let config =
    if brokerage_created_proxy then { config with cfg_enabled = true }
    else config
  in
  let config =
    if brokerage_created_default_allowlist then
      set_allowed_domains config [ "*" ]
    else config
  in
  if
    config.cfg_transparent_tcp
    && not (config.cfg_enabled && config.cfg_enable_socks5)
  then Error "transparent_tcp requires an enabled managed SOCKS5 proxy"
  else
    match validate_unix_socket_paths config executor_os with
    | Error _ as e -> e
    | Ok () ->
        if config.cfg_credential_broker && not config.cfg_mitm then
          Error "network.credential_broker requires network.mitm = true"
        else if config.cfg_mitm_ca_present && not config.cfg_mitm then
          Error "network.mitm_ca requires network.mitm = true"
        else
          let allowed = Option.value (allowed_domains config) ~default:[] in
          let denied = Option.value (denied_domains config) ~default:[] in
          match
            List.find_opt Dm.is_global_wildcard_domain_pattern denied
          with
          | Some pattern ->
              Error
                (Printf.sprintf
                   "invalid value for network.denied_domains: %s \
                    (allowed exact hosts or scoped wildcards like \
                    *.example.com or **.example.com)"
                   (Dm.trim pattern))
          | None -> (
              match Dm.domain_pattern_set_new denied Dm.Reject_global with
            | Error _ as e -> e
            | Ok deny_set -> (
                match Dm.domain_pattern_set_new allowed Dm.Allow_global with
                | Error _ as e -> e
                | Ok allow_set -> (
                    match
                      Dm.domain_pattern_set_new config.cfg_review_domains
                        Dm.Allow_global
                    with
                    | Error _ as e -> e
                    | Ok review_set -> (
                        match compile_mitm_hooks config with
                        | Error _ as e -> e
                        | Ok (hooks, signer_hooks) ->
                            Ok
                              { executor_os; state_config = config;
                                brokerage_created_default_allowlist;
                                allow_set; deny_set; review_set;
                                state_mitm = None; mitm_hooks = hooks;
                                aws_signer_hooks = signer_hooks;
                                state_constraints = constraints;
                                blocked = []; blocked_total = 0L }))))

(* ConfigState::with_platform_roots: build, then MITM state
   only when config.mitm; construction failure propagates. *)
let config_state_with_platform_roots ~build ~make_mitm_state config
    constraints executor_os platform_roots =
  match build config constraints executor_os with
  | Error _ as e -> e
  | Ok state ->
      if state.state_config.cfg_mitm then
        match
          make_mitm_state
            state.state_config.cfg_allow_upstream_proxy
            state.state_config.cfg_mitm_ca_present platform_roots
        with
        | Error _ as e -> e
        | Ok mitm ->
            state.state_mitm <- Some mitm;
            Ok state
      else Ok state

let config_state_new ~build ~make_mitm_state config constraints executor_os =
  config_state_with_platform_roots ~build ~make_mitm_state config
    constraints executor_os "PlatformRoots::new()"

(* Explicit deny wins over review and allow, including
   equivalent numeric hosts; review membership demotes an
   allow to NotAllowed (the review flow re-checks). *)
let configured_host_decision state host =
  let numeric = numeric_host_address host in
  let restricts set =
    match numeric with
    | Some ip -> Dm.restricts_ip set (ip_addr_to_string ip)
    | None -> false
  in
  if domains_match_host_or_unscoped state.deny_set host || restricts state.deny_set
  then Blocked Denied
  else if
    (not (domains_match_host_or_unscoped state.review_set host))
    && (not (restricts state.review_set))
    && domains_match_host_or_unscoped state.allow_set host
  then Allowed
  else Blocked Not_allowed

let local_aws_signers state =
  let config = state.state_config in
  if not (config.cfg_enabled && config.cfg_credential_broker && config.cfg_mitm)
  then []
  else state.aws_signer_hooks

(* ---- ConfigReloader / BlockedRequestObserver ---- *)

type config_reloader = {
  reloader_source_label : unit -> string;
  reloader_maybe_reload : unit -> (config_state option, string) result;
  reloader_reload_now : unit -> (config_state, string) result;
}

let static_config_reloader =
  { reloader_source_label = (fun () -> "static config state");
    reloader_maybe_reload = (fun () -> Ok None);
    reloader_reload_now =
      (fun () -> Error "static config state cannot be reloaded") }

let static_network_proxy_reloader state =
  { reloader_source_label = (fun () -> "StaticNetworkProxyReloader");
    reloader_maybe_reload = (fun () -> Ok None);
    reloader_reload_now = (fun () -> Ok state) }

type blocked_request_observer = blocked_request -> unit

(* Arc<O> forwarding impl and closure impl are both the
   identity delegation at this boundary. *)
let observer_arc_forward observer entry = observer entry
let observer_closure_forward observer entry = observer entry

(* ---- LocalBindingPolicy ---- *)

type local_binding_policy = Default_false | Require_true

let local_binding_resolve policy config =
  match config.cfg_allow_local_binding with
  | Some value -> value
  | None -> config.cfg_enabled && policy = Require_true

let local_binding_resolved_config policy config =
  { config with
    cfg_allow_local_binding = Some (local_binding_resolve policy config) }

(* ---- credential broker / file credentials (injected) ---- *)

type env_map = (string * string) list ref
type header_map = (string * string) list ref

type broker_environment = {
  provider_context_keys : string list;
  broker_env_label : string;
}

type credential_broker = {
  mutable broker_enabled : bool;
  mutable broker_revision : int64;
  mutable broker_configured_with : runtime_config option;
  broker_ops : broker_ops;
}

and broker_ops = {
  op_configure : credential_broker -> runtime_config -> unit;
  op_discover_parent : env_map -> env_map -> string option -> unit;
  op_virtualize_child : env_map -> string option -> unit;
  op_restore_child : env_map -> string list ref -> unit;
  op_virtualize_snapshot : env_map -> string option -> unit;
  op_child_alias_matches :
    string -> string -> string -> string option -> bool;
  op_restore_and_disable_child : env_map -> string list ref -> unit;
  op_virtualize_text : string ref -> env_map -> bool;
  op_mask_context_text : string -> string option -> string option;
  op_redact_context_blocks : string list -> string option -> string list option;
  op_context_text_replacement : string option -> string option -> string option;
  op_handle_unmasked : env_map -> string -> (unit, string) result;
  op_environment : env_map -> broker_environment;
  op_environment_for_text : string -> env_map -> broker_environment;
  op_source_matches_text : string -> string -> string -> bool;
  op_provider_sources_allowed :
    string -> string -> env_map -> (string -> bool) -> bool;
  op_restore_text : string ref -> bool;
  op_inject_request_headers : string -> header_map -> string option -> unit;
  op_host_protocols : string -> int -> string option -> brokered_protocols;
  op_request_matches_hooked_host_alias :
    string -> header_map -> string list -> string option -> bool;
}

let default_broker_ops =
  { op_configure =
      (fun broker config -> broker.broker_configured_with <- Some config);
    op_discover_parent = (fun _ _ _ -> ());
    op_virtualize_child = (fun _ _ -> ());
    op_restore_child = (fun _ _ -> ());
    op_virtualize_snapshot = (fun _ _ -> ());
    op_child_alias_matches = (fun _ _ _ _ -> false);
    op_restore_and_disable_child = (fun _ _ -> ());
    op_virtualize_text = (fun _ _ -> false);
    op_mask_context_text = (fun _ _ -> None);
    op_redact_context_blocks = (fun _ _ -> None);
    op_context_text_replacement = (fun _ _ -> None);
    op_handle_unmasked = (fun _ _ -> Ok ());
    op_environment =
      (fun _ -> { provider_context_keys = []; broker_env_label = "" });
    op_environment_for_text =
      (fun _ _ -> { provider_context_keys = []; broker_env_label = "" });
    op_source_matches_text = (fun _ _ _ -> false);
    op_provider_sources_allowed = (fun _ _ _ _ -> false);
    op_restore_text = (fun _ -> false);
    op_inject_request_headers = (fun _ _ _ -> ());
    op_host_protocols =
      (fun _ _ _ -> { proto_tls = false; proto_http = false });
    op_request_matches_hooked_host_alias = (fun _ _ _ _ -> false) }

let credential_broker_new enabled =
  { broker_enabled = enabled; broker_revision = 0L;
    broker_configured_with = None; broker_ops = default_broker_ops }

let broker_configure broker config =
  broker.broker_ops.op_configure broker config

type file_credentials = {
  file_revoked : bool ref;
  file_prepare :
    string -> string -> string list -> bool -> (string option, string) result;
  file_selected_authorization : string -> header_map -> string option;
  file_requires_tls : string -> int -> bool;
}

let default_file_credentials () =
  { file_revoked = ref false;
    file_prepare = (fun _ _ _ _ -> Ok None);
    file_selected_authorization = (fun _ _ -> None);
    file_requires_tls = (fun _ _ -> false) }

type execution_attribution = {
  attribution_environment_id : string;
  attribution_execution_id : string;
  attribution_file_credentials : file_credentials;
}

(* ---- NetworkProxyState ---- *)

type network_proxy_state = {
  proxy_state : config_state ref;
  proxy_local_binding_policy : local_binding_policy;
  mutable proxy_standalone : bool;
  proxy_private_ips_via_upstream : bool ref;
  proxy_tcp_upstream : string option ref;
  proxy_reloader : config_reloader;
  proxy_blocked_observer : blocked_request_observer option ref;
  proxy_policy_audit_observer : (string -> unit) option ref;
  proxy_launch_span_context : string option ref;
  proxy_process_log_metadata : string ref;
  proxy_credential_broker : credential_broker ref;
  proxy_local_aws_signers : string list ref;
  proxy_audit_metadata : audit_metadata;
  proxy_attributions : (string * execution_attribution) list ref;
  proxy_file_credentials : file_credentials option;
  proxy_environment_id : string option;
  proxy_execution_id : string option;
  proxy_logs : string list ref;
  proxy_on_macos : bool;
}

let log_line state line = state.proxy_logs := !(state.proxy_logs) @ [ line ]

(* Clone shares every Arc/RwLock cell; only the plain
   fields (policy, standalone, metadata, ids) copy. *)
let clone_network_proxy_state state = { state with proxy_standalone = state.proxy_standalone }

let debug_network_proxy_state _state = "NetworkProxyState { .. }"

let set_proxy_private_ips_via_upstream state enabled =
  state.proxy_private_ips_via_upstream := enabled

let set_tcp_upstream_proxy state proxy =
  state.proxy_tcp_upstream := Some proxy

let with_reloader_and_audit_metadata_and_blocked_observer state reloader
    audit_metadata local_binding_policy blocked_observer =
  let broker = credential_broker_new state.state_config.cfg_credential_broker in
  broker_configure broker
    (local_binding_resolved_config local_binding_policy state.state_config);
  { proxy_state = ref state;
    proxy_local_binding_policy = local_binding_policy;
    proxy_standalone = false;
    proxy_private_ips_via_upstream = ref false;
    proxy_tcp_upstream = ref None;
    proxy_reloader = reloader;
    proxy_blocked_observer = ref blocked_observer;
    proxy_policy_audit_observer = ref None;
    proxy_launch_span_context = ref None;
    proxy_process_log_metadata = ref "";
    proxy_credential_broker = ref broker;
    proxy_local_aws_signers = ref (local_aws_signers state);
    proxy_audit_metadata = audit_metadata;
    proxy_attributions = ref [];
    proxy_file_credentials = None;
    proxy_environment_id = None;
    proxy_execution_id = None;
    proxy_logs = ref [];
    proxy_on_macos = false }

let with_reloader_and_audit_metadata state reloader audit_metadata
    local_binding_policy =
  with_reloader_and_audit_metadata_and_blocked_observer state reloader
    audit_metadata local_binding_policy None

let with_reloader state reloader =
  with_reloader_and_audit_metadata state reloader default_audit_metadata
    Default_false

let with_reloader_and_blocked_observer state reloader blocked_observer =
  with_reloader_and_audit_metadata_and_blocked_observer state reloader
    default_audit_metadata Default_false blocked_observer

let from_standalone_config state reloader =
  let proxy = with_reloader state reloader in
  proxy.proxy_standalone <- true;
  proxy

let from_static_config state audit_metadata local_binding_policy =
  let reloader = static_network_proxy_reloader state in
  with_reloader_and_audit_metadata state reloader audit_metadata
    local_binding_policy

let from_executor_policy ~build config constraints executor_os audit_metadata =
  match build config constraints executor_os with
  | Error _ as e -> e
  | Ok policy ->
      Ok
        (with_reloader_and_audit_metadata policy static_config_reloader
           audit_metadata Default_false)

type remote_launch_config = {
  launch_proxy_enabled : bool;
  launch_into_config : unit -> runtime_config;
  launch_audit_metadata : audit_metadata;
  launch_environment_id : string option;
  launch_execution_id : string option;
}

let from_remote_launch_config ~build ~configure_broker_environment
    ~broker_if_enabled launch executor_os environment =
  if not launch.launch_proxy_enabled then
    Error "executor-local network proxy launch requires an enabled proxy"
  else
    let config =
      configure_broker_environment (launch.launch_into_config ()) environment
    in
    match build config default_constraints executor_os with
    | Error _ as e -> e
    | Ok state ->
        let cached_broker =
          broker_if_enabled launch.launch_environment_id
            launch.launch_audit_metadata.conversation_id state.state_config
        in
        let proxy =
          { (with_reloader_and_audit_metadata state static_config_reloader
               launch.launch_audit_metadata Default_false) with
            proxy_environment_id = launch.launch_environment_id;
            proxy_execution_id = launch.launch_execution_id }
        in
        (match cached_broker with
         | Some broker -> proxy.proxy_credential_broker := broker
         | None -> ());
        Ok proxy

(* ---- execution attribution ---- *)

let register_execution state attribution_token environment_id execution_id =
  if List.mem_assoc attribution_token !(state.proxy_attributions) then
    Error "network proxy attribution token is already in use"
  else begin
    state.proxy_attributions :=
      ( attribution_token,
        { attribution_environment_id = environment_id;
          attribution_execution_id = execution_id;
          attribution_file_credentials = default_file_credentials () } )
      :: !(state.proxy_attributions);
    Ok ()
  end

let unregister_execution state attribution_token =
  match List.assoc_opt attribution_token !(state.proxy_attributions) with
  | None -> ()
  | Some execution ->
      state.proxy_attributions :=
        List.remove_assoc attribution_token !(state.proxy_attributions);
      (* Existing TLS connections retain the table after
         their token is unregistered. *)
      execution.attribution_file_credentials.file_revoked := true

let revoke_execution_file_credentials state token =
  match List.assoc_opt token !(state.proxy_attributions) with
  | None -> ()
  | Some registration ->
      registration.attribution_file_credentials.file_revoked := true

let for_execution_token state token =
  match List.assoc_opt token !(state.proxy_attributions) with
  | None -> None
  | Some attribution ->
      Some
        { (clone_network_proxy_state state) with
          proxy_environment_id = Some attribution.attribution_environment_id;
          proxy_execution_id = Some attribution.attribution_execution_id;
          proxy_file_credentials =
            Some attribution.attribution_file_credentials }

let for_environment_id state environment_id =
  { (clone_network_proxy_state state) with
    proxy_file_credentials = None;
    proxy_environment_id =
      (match environment_id with
       | Some _ as id -> id
       | None -> state.proxy_environment_id) }

let environment_id state = state.proxy_environment_id
let execution_id state = state.proxy_execution_id

let set_blocked_request_observer state observer =
  state.proxy_blocked_observer := observer

let set_policy_audit_observer state observer =
  state.proxy_policy_audit_observer := Some observer

(* SpanContext::is_valid gate: invalid contexts are dropped. *)
let set_launch_span_context ~is_valid state span_context =
  state.proxy_launch_span_context :=
    (if is_valid span_context then Some span_context else None)

let set_process_log_metadata state metadata =
  state.proxy_process_log_metadata := metadata

let audit_metadata state = state.proxy_audit_metadata
let credential_broker state = !(state.proxy_credential_broker)

(* ---- policy-change logging ---- *)

let log_domain_list_changes list_name previous next =
  let lower = String.lowercase_ascii in
  let previous_set = List.sort_uniq compare (List.map lower previous) in
  let next_set = List.sort_uniq compare (List.map lower next) in
  let added =
    List.filter (fun k -> not (List.mem k previous_set)) next_set
  in
  let removed =
    List.filter (fun k -> not (List.mem k next_set)) previous_set
  in
  let seen = ref [] in
  let added_lines =
    List.filter_map
      (fun entry ->
        let key = lower entry in
        if List.mem key !seen then None
        else begin
          seen := key :: !seen;
          if List.mem key added then
            Some
              (Printf.sprintf "info: config entry added to %s: %s" list_name
                 entry)
          else None
        end)
      next
  in
  let seen = ref [] in
  let removed_lines =
    List.filter_map
      (fun entry ->
        let key = lower entry in
        if List.mem key !seen then None
        else begin
          seen := key :: !seen;
          if List.mem key removed then
            Some
              (Printf.sprintf "info: config entry removed from %s: %s"
                 list_name entry)
          else None
        end)
      previous
  in
  added_lines @ removed_lines

let log_policy_changes previous next =
  log_domain_list_changes "allowlist"
    (Option.value (allowed_domains previous) ~default:[])
    (Option.value (allowed_domains next) ~default:[])
  @ log_domain_list_changes "denylist"
      (Option.value (denied_domains previous) ~default:[])
      (Option.value (denied_domains next) ~default:[])

let revoke_file_credentials state =
  List.iter
    (fun (_, execution) ->
      execution.attribution_file_credentials.file_revoked := true)
    !(state.proxy_attributions)

(* Recompiling identical config can still replace the
   upstream CA roots: file credentials revoke and signers
   refresh before the swap, unconditionally. *)
let install_config state next =
  revoke_file_credentials state;
  state.proxy_local_aws_signers := local_aws_signers next;
  state.proxy_state := next

let reload_if_needed state =
  match state.proxy_reloader.reloader_maybe_reload () with
  | Error _ as e -> e
  | Ok None -> Ok ()
  | Ok (Some new_state) ->
      broker_configure (credential_broker state)
        (local_binding_resolved_config state.proxy_local_binding_policy
           new_state.state_config);
      List.iter (log_line state)
        (log_policy_changes !(state.proxy_state).state_config
           new_state.state_config);
      new_state.blocked <- !(state.proxy_state).blocked;
      new_state.blocked_total <- !(state.proxy_state).blocked_total;
      install_config state new_state;
      log_line state
        ("info: reloaded config from "
        ^ state.proxy_reloader.reloader_source_label ());
      Ok ()

let permits_remote_tcp_dns state =
  match reload_if_needed state with
  | Error _ as e -> e
  | Ok () ->
      let guard = !(state.proxy_state) in
      Ok
        (local_binding_resolve state.proxy_local_binding_policy
           guard.state_config
        && (not (Dm.may_restrict_ip guard.deny_set))
        && not (Dm.may_restrict_ip guard.review_set))

(* ---- credential-broker binding + delegations ---- *)

let bind_credential_broker_environment ~configure_broker_environment
    ~broker_if_enabled state environment =
  match reload_if_needed state with
  | Error _ as e -> e
  | Ok () ->
      let guard = !(state.proxy_state) in
      let config =
        configure_broker_environment
          (local_binding_resolved_config state.proxy_local_binding_policy
             guard.state_config)
          environment
      in
      (* Captures are complete environments: absent hints are
         removals, not launch fallbacks. *)
      let broker_env =
        (credential_broker state).broker_ops.op_environment environment
      in
      let context =
        List.filter_map
          (fun key ->
            match List.assoc_opt key !environment with
            | Some value -> Some (key, value)
            | None -> None)
          broker_env.provider_context_keys
      in
      let config = { config with cfg_credential_broker_context = context } in
      (match
         broker_if_enabled (environment_id state)
           state.proxy_audit_metadata.conversation_id config
       with
       | None ->
           Error
             "credential brokerage is disabled for the startup environment"
       | Some broker ->
           guard.state_config <-
             { guard.state_config with
               cfg_credential_broker_context = context };
           state.proxy_credential_broker := broker;
           Ok ())

let mask_local_aws_credentials ~mask_local_aws_env state env ca_path =
  mask_local_aws_env !(state.proxy_local_aws_signers) env ca_path

let virtualize_child_credentials_for_environment ~parent_env state env
    environment_id =
  let broker = credential_broker state in
  broker.broker_ops.op_discover_parent parent_env env environment_id;
  broker.broker_ops.op_virtualize_child env environment_id

let virtualize_child_credentials ~parent_env state env =
  virtualize_child_credentials_for_environment ~parent_env state env
    (environment_id state)

let restore_child_credentials state env command =
  (credential_broker state).broker_ops.op_restore_child env command

let virtualize_snapshot_credentials state env environment_id =
  (credential_broker state).broker_ops.op_virtualize_snapshot env
    environment_id

let child_credential_alias_matches state key value snapshot_value
    environment_id =
  (credential_broker state).broker_ops.op_child_alias_matches key value
    snapshot_value environment_id

let restore_and_disable_child_credentials state env command =
  (credential_broker state).broker_ops.op_restore_and_disable_child env
    command

let virtualize_brokered_text ~mask_local_aws_text state text env =
  mask_local_aws_text !(state.proxy_local_aws_signers) text;
  (credential_broker state).broker_ops.op_virtualize_text text env

let mask_context_text state text environment_id =
  (credential_broker state).broker_ops.op_mask_context_text text
    environment_id

let redact_context_blocks state blocks environment_id =
  (credential_broker state).broker_ops.op_redact_context_blocks blocks
    environment_id

let context_text_replacement state text environment_id =
  (credential_broker state).broker_ops.op_context_text_replacement text
    environment_id

let handle_unmasked_credentials state env mode =
  (credential_broker state).broker_ops.op_handle_unmasked env mode

let credential_broker_environment state env =
  (credential_broker state).broker_ops.op_environment env

let credential_broker_environment_for_text state text env =
  (credential_broker state).broker_ops.op_environment_for_text text env

let credential_broker_source_matches_text state source source_value text =
  (credential_broker state).broker_ops.op_source_matches_text source
    source_value text

let credential_broker_sources_allowed state value virtualized source_env
    is_allowed =
  (credential_broker state).broker_ops.op_provider_sources_allowed value
    virtualized source_env is_allowed

let restore_brokered_text state text =
  (credential_broker state).broker_ops.op_restore_text text

let inject_request_credentials state host headers =
  (credential_broker state).broker_ops.op_inject_request_headers host headers
    (environment_id state)

let prepare_credential_file state contents extraction https_routes =
  match state.proxy_file_credentials with
  | None -> Error "credential files require an attributed execution"
  | Some files -> (
      match reload_if_needed state with
      | Error _ as e -> e
      | Ok () ->
          let policy = !(state.proxy_state) in
          if
            not
              (policy.state_config.cfg_enabled
              && policy.state_config.cfg_credential_broker
              && policy.state_mitm <> None)
          then
            Error
              "credential file routing requires credential masking and \
               HTTPS interception"
          else if policy.mitm_hooks <> [] then
            Error "credential file routing is incompatible with MITM hooks"
          else
            files.file_prepare contents extraction https_routes
              (local_binding_resolve state.proxy_local_binding_policy
                 policy.state_config))

let header_get headers name =
  let name = String.lowercase_ascii name in
  List.find_map
    (fun (k, v) ->
      if String.lowercase_ascii k = name then Some v else None)
    !headers

let header_insert headers name value =
  let lowered = String.lowercase_ascii name in
  headers :=
    (name, value)
    :: List.filter
         (fun (k, _) -> String.lowercase_ascii k <> lowered)
         !headers

(* Select both sources against the original headers.  Never
   redeem an alias introduced by another translation, or
   overwrite a conflicting grant. *)
let inject_mitm_request_credentials state destination headers =
  let file_header =
    match state.proxy_file_credentials with
    | None -> None
    | Some files -> files.file_selected_authorization destination headers
  in
  match file_header with
  | None -> inject_request_credentials state destination headers
  | Some file_header ->
      let original = header_get headers "authorization" in
      inject_request_credentials state destination headers;
      let current = header_get headers "authorization" in
      if current = original then
        header_insert headers "authorization" file_header
      else if current <> Some file_header then
        match original with
        | Some value -> header_insert headers "authorization" value
        | None ->
            headers :=
              List.filter
                (fun (k, _) -> String.lowercase_ascii k <> "authorization")
                !headers

(* ---- config reads / reload / replace ---- *)

let plaintext_credential_injection_enabled state =
  match reload_if_needed state with
  | Error _ as e -> e
  | Ok () ->
      Ok
        !(state.proxy_state).state_config
          .cfg_dangerously_allow_plaintext_credential_injection

let current_cfg_with_brokerage_provenance state =
  match reload_if_needed state with
  | Error _ as e -> e
  | Ok () ->
      let guard = !(state.proxy_state) in
      Ok
        ( guard.state_config,
          guard.brokerage_created_default_allowlist,
          guard.executor_os )

let current_cfg state =
  match current_cfg_with_brokerage_provenance state with
  | Ok (config, _, _) -> Ok config
  | Error _ as e -> e

let credential_broker_config_revision state =
  (credential_broker state).broker_revision

let current_patterns state =
  match reload_if_needed state with
  | Error _ as e -> e
  | Ok () ->
      let guard = !(state.proxy_state) in
      Ok
        ( Option.value (allowed_domains guard.state_config) ~default:[],
          Option.value (denied_domains guard.state_config) ~default:[] )

let enabled state =
  match reload_if_needed state with
  | Error _ as e -> e
  | Ok () -> Ok !(state.proxy_state).state_config.cfg_enabled

(* force_reload preserves the blocked queue but NOT
   blocked_total (the fresh state's counter wins) -- unlike
   reload_if_needed / replace_config_state. *)
let force_reload state =
  match state.proxy_reloader.reloader_reload_now () with
  | Ok new_state ->
      broker_configure (credential_broker state)
        (local_binding_resolved_config state.proxy_local_binding_policy
           new_state.state_config);
      List.iter (log_line state)
        (log_policy_changes !(state.proxy_state).state_config
           new_state.state_config);
      new_state.blocked <- !(state.proxy_state).blocked;
      install_config state new_state;
      log_line state
        ("info: reloaded config from "
        ^ state.proxy_reloader.reloader_source_label ());
      Ok ()
  | Error err ->
      log_line state
        (Printf.sprintf
           "warn: failed to reload config from %s: %s; keeping previous \
            config"
           (state.proxy_reloader.reloader_source_label ()) err);
      Error err

let replace_config_state state new_state =
  match reload_if_needed state with
  | Error _ as e -> e
  | Ok () ->
      broker_configure (credential_broker state)
        (local_binding_resolved_config state.proxy_local_binding_policy
           new_state.state_config);
      List.iter (log_line state)
        (log_policy_changes !(state.proxy_state).state_config
           new_state.state_config);
      new_state.blocked <- !(state.proxy_state).blocked;
      new_state.blocked_total <- !(state.proxy_state).blocked_total;
      install_config state new_state;
      log_line state "info: updated network proxy config state";
      Ok ()

(* ---- host decision ---- *)

let is_explicit_local_allowlisted allowed_domains host =
  let unscoped = Dm.unscoped_ip_literal host in
  List.exists
    (fun pattern ->
      let pattern = Dm.trim pattern in
      if
        pattern = "*"
        || (String.length pattern >= 2 && String.sub pattern 0 2 = "*.")
        || (String.length pattern >= 3 && String.sub pattern 0 3 = "**.")
        || String.contains pattern '*'
        || String.contains pattern '?'
      then false
      else
        let normalized_pattern = Dm.normalize_host pattern in
        normalized_pattern = host
        ||
        match unscoped with
        | Some ip -> normalized_pattern = ip
        | None -> false)
    allowed_domains

type lookup_outcome =
  | Lookup_ok of string list
  | Lookup_error of string
  | Lookup_timeout

(* Fail closed: a DNS error or timeout blocks, because the
   connect-time resolution is a second lookup. *)
let host_resolves_to_non_public_ip ~log host port lookup =
  match parse_ip_addr host with
  | Some ip -> Sdp.is_non_public_ip ip
  | None -> (
      match lookup host port with
      | Lookup_error err ->
          log
            (Printf.sprintf
               "debug: blocking host because DNS lookup failed during \
                local/private IP check (host=%s, port=%d): %s"
               host port err);
          true
      | Lookup_timeout ->
          log
            (Printf.sprintf
               "debug: blocking host because DNS lookup timed out during \
                local/private IP check (host=%s, port=%d)"
               host port);
          true
      | Lookup_ok addrs ->
          List.exists
            (fun addr ->
              match parse_ip_addr addr with
              | Some ip -> Sdp.is_non_public_ip ip
              | None -> false)
            addrs)

let host_blocked_with_lookup state host port allow_local_binding
    authorization lookup =
  match reload_if_needed state with
  | Error _ as e -> e
  | Ok () -> (
      match host_parse host with
      | Error _ -> Ok (Blocked Not_allowed)
      | Ok host ->
          let local_literal = is_local_literal host in
          let guard = !(state.proxy_state) in
          let explicitly_allows_host rules =
            is_explicit_local_allowlisted rules host
          in
          let standalone_subset =
            state.proxy_standalone
            && allow_local_binding = None
            && guard.state_constraints
                 .constraint_allowlist_expansion_enabled
               = None
          in
          let explicit_local_allow =
            local_literal
            && (match allowed_domains guard.state_config with
                | Some rules -> explicitly_allows_host rules
                | None -> false)
            && (standalone_subset
               || guard.state_constraints
                    .constraint_allowlist_expansion_enabled
                  = Some true
               ||
               match guard.state_constraints.constraint_allowed_domains with
               | None -> true
               | Some rules -> explicitly_allows_host rules)
          in
          let configured = configured_host_decision guard host in
          let allow_local_binding =
            (match allow_local_binding with
             | Some value -> value
             | None ->
                 local_binding_resolve state.proxy_local_binding_policy
                   guard.state_config)
            && guard.state_config.cfg_allow_local_binding <> Some false
          in
          (* 1) explicit deny  2) local/private opt-in
             3) review precedes allow (in configured)
             4) DNS needs allowlist match or approval *)
          if configured = Blocked Denied then Ok configured
          else
            let is_authorized =
              authorization = Approved || configured = Allowed
            in
            if not allow_local_binding then
              if local_literal then
                if not explicit_local_allow then
                  Ok (Blocked Not_allowed_local)
                else if is_authorized then Ok Allowed
                else Ok (Blocked Not_allowed)
              else if
                is_authorized
                && host_resolves_to_non_public_ip
                     ~log:(log_line state) host port lookup
              then Ok (Blocked Not_allowed_local)
              else if is_authorized then Ok Allowed
              else Ok (Blocked Not_allowed)
            else if is_authorized then Ok Allowed
            else Ok (Blocked Not_allowed))

let host_blocked_with_local_binding ~lookup state host port
    allow_local_binding authorization =
  host_blocked_with_lookup state host port allow_local_binding authorization
    lookup

let host_blocked ~lookup state host port =
  host_blocked_with_local_binding ~lookup state host port None
    Require_allowlist

let host_requires_review ~lookup state host port =
  match host_parse host with
  | Error _ as e -> e
  | Ok host ->
      let decision =
        if is_local_literal host then host_blocked ~lookup state host port
        else
          match reload_if_needed state with
          | Error _ as e -> e
          | Ok () -> Ok (configured_host_decision !(state.proxy_state) host)
      in
      (match decision with
       | Ok decision -> Ok (decision = Blocked Not_allowed)
       | Error _ as e -> e)

(* ---- blocked queue ---- *)

let record_blocked state entry =
  match reload_if_needed state with
  | Error _ as e -> e
  | Ok () ->
      entry.blocked_execution_id <- execution_id state;
      let blocked_for_observer = entry in
      let observer = !(state.proxy_blocked_observer) in
      let violation_line =
        blocked_request_violation_log_line
          ~serialize:(fun e -> Ok (blocked_request_to_json e))
          ~log:(log_line state) entry
      in
      let guard = !(state.proxy_state) in
      guard.blocked <- guard.blocked @ [ entry ];
      guard.blocked_total <- Int64.succ guard.blocked_total;
      let total = guard.blocked_total in
      while List.length guard.blocked > max_blocked_events do
        guard.blocked <-
          (match guard.blocked with _ :: rest -> rest | [] -> [])
      done;
      let buffered = List.length guard.blocked in
      let debug_opt = function
        | None -> "None"
        | Some value -> Printf.sprintf "Some(%S)" value
      in
      log_line state
        (Printf.sprintf
           "debug: recorded blocked request telemetry (total=%Ld, \
            host=%s, reason=%s, decision=%s, source=%s, protocol=%s, \
            port=%s, buffered=%d)"
           total entry.blocked_host entry.blocked_reason
           (debug_opt entry.blocked_decision)
           (debug_opt entry.blocked_source) entry.blocked_protocol
           (match entry.blocked_port with
            | None -> "None"
            | Some p -> Printf.sprintf "Some(%d)" p)
           buffered);
      log_line state ("debug: " ^ violation_line);
      (match observer with
       | Some observer -> observer blocked_for_observer
       | None -> ());
      Ok ()

let blocked_snapshot state =
  match reload_if_needed state with
  | Error _ as e -> e
  | Ok () -> Ok !(state.proxy_state).blocked

let drain_blocked state =
  match reload_if_needed state with
  | Error _ as e -> e
  | Ok () ->
      let guard = !(state.proxy_state) in
      let blocked = guard.blocked in
      guard.blocked <- [];
      Ok blocked

(* ---- unix sockets ---- *)

let unix_socket_permissions_supported ~on_macos = on_macos

let normalize_absolute_path path =
  if String.contains path '\000' then None
  else
    let parts = String.split_on_char '/' path in
    let rec go acc = function
      | [] -> Some ("/" ^ String.concat "/" (List.rev acc))
      | ("" | ".") :: rest -> go acc rest
      | ".." :: rest -> (
          match acc with
          | _ :: acc -> go acc rest
          | [] -> go [] rest)
      | part :: rest -> go (part :: acc) rest
    in
    go [] parts

type validated_unix_socket_path =
  | Native_path of string
  | Unix_style_absolute of string

let validated_unix_socket_path_parse socket_path =
  if String.length socket_path > 0 && socket_path.[0] = '/' then
    match normalize_absolute_path socket_path with
    | Some path -> Ok (Native_path path)
    | None ->
        Error
          (Printf.sprintf "failed to normalize unix socket path %S"
             socket_path)
  else Error (Printf.sprintf "expected an absolute path, got %S" socket_path)

let is_unix_socket_allowed ~canonicalize state path =
  match reload_if_needed state with
  | Error _ as e -> e
  | Ok () ->
      if not (unix_socket_permissions_supported ~on_macos:state.proxy_on_macos)
      then Ok false
      else if not (String.length path > 0 && path.[0] = '/') then Ok false
      else
        let guard = !(state.proxy_state) in
        if guard.state_config.cfg_dangerously_allow_all_unix_sockets
           = Some true
        then Ok true
        else
          match normalize_absolute_path path with
          | None -> Ok false
          | Some requested_abs ->
              let requested_canonical = canonicalize requested_abs in
              let rec go = function
                | [] -> Ok false
                | allowed :: rest -> (
                    match validated_unix_socket_path_parse allowed with
                    | Ok (Unix_style_absolute _) -> go rest
                    | Error err ->
                        log_line state
                          ("warn: ignoring invalid \
                            network.allow_unix_sockets entry at runtime: "
                          ^ err);
                        go rest
                    | Ok (Native_path allowed_path) ->
                        if allowed_path = requested_abs then Ok true
                        else
                          match requested_canonical with
                          | None -> go rest
                          | Some requested_canonical -> (
                              match canonicalize allowed_path with
                              | Some allowed_canonical
                                when allowed_canonical = requested_canonical
                                ->
                                  Ok true
                              | _ -> go rest))
              in
              go guard.state_config.cfg_allow_unix_sockets

(* ---- mode / method / target reads ---- *)

let method_allowed state method_ =
  match reload_if_needed state with
  | Error _ as e -> e
  | Ok () ->
      Ok (Cfg.allows_method !(state.proxy_state).state_config.cfg_mode method_)

let allow_upstream_proxy state =
  match reload_if_needed state with
  | Error _ as e -> e
  | Ok () -> Ok !(state.proxy_state).state_config.cfg_allow_upstream_proxy

let allow_local_binding state =
  match reload_if_needed state with
  | Error _ as e -> e
  | Ok () ->
      Ok
        (local_binding_resolve state.proxy_local_binding_policy
           !(state.proxy_state).state_config)

let network_mode state =
  match reload_if_needed state with
  | Error _ as e -> e
  | Ok () -> Ok !(state.proxy_state).state_config.cfg_mode

let mitm_state state =
  match reload_if_needed state with
  | Error _ as e -> e
  | Ok () -> Ok !(state.proxy_state).state_mitm

let resolved_target_blocked state host ip authorization =
  match reload_if_needed state with
  | Error _ as e -> e
  | Ok () ->
      let guard = !(state.proxy_state) in
      if Dm.restricts_ip guard.deny_set ip then Ok true
      else if not (Dm.restricts_ip guard.review_set ip) then Ok false
      else if authorization <> Approved then Ok true
      else
        match host_parse host with
        | Error _ as e -> e
        | Ok host ->
            Ok
              ((not (domains_match_host_or_unscoped guard.review_set host))
              &&
              match numeric_host_address host with
              | None -> true
              | Some target ->
                  ip_addr_to_string
                    (Sdp.canonical_ip_for_restrictions target)
                  <> (match parse_ip_addr ip with
                      | Some parsed ->
                          ip_addr_to_string
                            (Sdp.canonical_ip_for_restrictions parsed)
                      | None -> ip))

let set_network_mode ~validate state mode =
  let rec loop () =
    match reload_if_needed state with
    | Error _ as e -> e
    | Ok () ->
        let guard = !(state.proxy_state) in
        let candidate = { guard.state_config with cfg_mode = mode } in
        let constraints = guard.state_constraints in
        let resolved =
          local_binding_resolved_config state.proxy_local_binding_policy
            candidate
        in
        (match validate resolved constraints with
         | Error err ->
             Error ("network.mode constrained by managed config: " ^ err)
         | Ok () ->
             let guard = !(state.proxy_state) in
             if guard.state_constraints <> constraints then loop ()
             else begin
               if guard.state_config.cfg_mode <> mode then begin
                 revoke_file_credentials state;
                 guard.state_config <-
                   { guard.state_config with cfg_mode = mode }
               end;
               log_line state
                 ("info: updated network mode to "
                 ^ (match mode with Cfg.Limited -> "Limited" | Cfg.Full -> "Full"));
               Ok ()
             end)
  in
  loop ()

(* ---- MITM hooks / JWT / requirement ---- *)

type hook_evaluation =
  | Hook_matched of bool (* actions.jwt.is_some() *)
  | Hooked_host_no_match
  | No_hooks_for_host

let evaluate_mitm_hook_request ~evaluate_hooks state host method_ headers
    credential_destinations =
  match reload_if_needed state with
  | Error _ as e -> e
  | Ok () ->
      let guard = !(state.proxy_state) in
      (match evaluate_hooks guard.mitm_hooks host method_ headers
               (environment_id state) with
       | Hook_matched true
         when (not guard.state_config.cfg_enabled)
              || (not guard.state_config.cfg_credential_broker)
              || (not guard.state_config.cfg_mitm)
              || configured_host_decision guard host <> Allowed
              || not (Cfg.allows_method guard.state_config.cfg_mode method_)
         ->
           Ok Hooked_host_no_match
       | No_hooks_for_host when guard.mitm_hooks <> [] ->
           let hooked_hosts = guard.mitm_hooks in
           let broker = credential_broker state in
           if
             List.exists
               (fun destination ->
                 broker.broker_ops.op_request_matches_hooked_host_alias
                   destination headers hooked_hosts (environment_id state))
               credential_destinations
           then Ok Hooked_host_no_match
           else Ok No_hooks_for_host
       | evaluation -> Ok evaluation)

let bind_jwt_bearer_grant ~bind_jwt state env_id host exact_path grant =
  match reload_if_needed state with
  | Error _ as e -> e
  | Ok () ->
      let guard = !(state.proxy_state) in
      if
        (not guard.state_config.cfg_enabled)
        || (not guard.state_config.cfg_credential_broker)
        || (not guard.state_config.cfg_mitm)
        ||
        (match environment_id state with
         | Some id -> id <> env_id
         | None -> false)
      then
        Error "JWT binding requires an active managed proxy for the environment"
      else bind_jwt guard env_id host exact_path grant

let host_mitm_requirement state host port =
  match reload_if_needed state with
  | Error _ as e -> e
  | Ok () ->
      let normalized_host = Dm.normalize_host host in
      let guard = !(state.proxy_state) in
      let host_has_mitm_hooks = List.mem normalized_host guard.mitm_hooks in
      let protocols =
        (credential_broker state).broker_ops.op_host_protocols
          normalized_host port (environment_id state)
      in
      let protocols =
        { protocols with
          proto_tls =
            protocols.proto_tls
            ||
            match state.proxy_file_credentials with
            | Some files -> files.file_requires_tls normalized_host port
            | None -> false }
      in
      Ok
        (if host_has_mitm_hooks then Mitm_always
         else if protocols.proto_tls || protocols.proto_http then
           Mitm_credential protocols
         else Mitm_none)

(* ---- domain list updates ---- *)

type domain_list_kind = Allow_list | Deny_list

let domain_list_name = function
  | Allow_list -> "allowlist"
  | Deny_list -> "denylist"

let domain_list_constraint_field = function
  | Allow_list -> "network.allowed_domains"
  | Deny_list -> "network.denied_domains"

let domain_list_permission = function
  | Allow_list -> Cfg.Allow_domain
  | Deny_list -> Cfg.Deny_domain

let domain_list_entries kind config =
  Option.value
    (match kind with
     | Allow_list -> allowed_domains config
     | Deny_list -> denied_domains config)
    ~default:[]

let domain_list_opposite_entries kind config =
  domain_list_entries
    (match kind with Allow_list -> Deny_list | Deny_list -> Allow_list)
    config

let update_domain_list ~validate ~build state host target =
  match host_parse host with
  | Error err -> Error ("invalid network host: " ^ err)
  | Ok normalized_host ->
      let list_name = domain_list_name target in
      let constraint_field = domain_list_constraint_field target in
      let rec loop () =
        match reload_if_needed state with
        | Error _ as e -> e
        | Ok () ->
            let guard = !(state.proxy_state) in
            let previous_cfg = guard.state_config in
            let constraints = guard.state_constraints in
            let blocked = guard.blocked in
            let blocked_total = guard.blocked_total in
            let executor_os = guard.executor_os in
            let contains entries =
              List.exists
                (fun entry -> Dm.normalize_host entry = normalized_host)
                entries
            in
            let target_contains =
              contains (domain_list_entries target previous_cfg)
            in
            let opposite_contains =
              contains (domain_list_opposite_entries target previous_cfg)
            in
            if target_contains && not opposite_contains then Ok ()
            else
              let candidate =
                upsert_domain_permission previous_cfg normalized_host
                  (domain_list_permission target)
              in
              let resolved =
                local_binding_resolved_config
                  state.proxy_local_binding_policy candidate
              in
              (match validate resolved constraints with
               | Error err ->
                   Error
                     (constraint_field
                      ^ " constrained by managed config: " ^ err)
               | Ok () -> (
                   match build candidate constraints executor_os with
                   | Error err ->
                       Error
                         (Printf.sprintf
                            "failed to compile updated network %s: %s"
                            list_name err)
                   | Ok new_state ->
                       new_state.blocked <- blocked;
                       new_state.blocked_total <- blocked_total;
                       let guard = !(state.proxy_state) in
                       if
                         guard.state_constraints <> constraints
                         || guard.state_config <> previous_cfg
                         || guard.executor_os <> executor_os
                       then loop ()
                       else begin
                         (* Editing a domain changes neither the
                            local CA nor where the proxy is hosted. *)
                         new_state.state_mitm <- guard.state_mitm;
                         List.iter (log_line state)
                           (log_policy_changes guard.state_config candidate);
                         install_config state new_state;
                         log_line state
                           (Printf.sprintf "info: updated network %s with %s"
                              list_name normalized_host);
                         Ok ()
                       end))
      in
      loop ()

let add_allowed_domain ~validate ~build state host =
  update_domain_list ~validate ~build state host Allow_list

let add_denied_domain ~validate ~build state host =
  update_domain_list ~validate ~build state host Deny_list

(* ---- deepened registry (round 8) ---- *)

let deepened =
  List.map
    (fun fn_name -> ("network-proxy/src/runtime.rs", fn_name))
    [ "HostBlockReason::as_str"; "HostBlockReason::fmt";
      "BlockedRequest::new"; "blocked_request_violation_log_line";
      "ConfigState::new"; "ConfigState::with_platform_roots";
      "ConfigState::configured_host_decision";
      "ConfigState::local_aws_signers";
      "StaticConfigReloader::source_label";
      "StaticConfigReloader::maybe_reload";
      "StaticConfigReloader::reload_now";
      "StaticNetworkProxyReloader::source_label";
      "StaticNetworkProxyReloader::maybe_reload";
      "StaticNetworkProxyReloader::reload_now";
      "BlockedRequestObserver::on_blocked_request (Arc)";
      "BlockedRequestObserver::on_blocked_request (closure)";
      "LocalBindingPolicy::resolve";
      "LocalBindingPolicy::resolved_config";
      "NetworkProxyState::fmt"; "NetworkProxyState::clone";
      "set_proxy_private_ips_via_upstream"; "set_tcp_upstream_proxy";
      "permits_remote_tcp_dns"; "from_executor_policy";
      "from_remote_launch_config"; "from_static_config";
      "from_standalone_config"; "with_reloader";
      "with_reloader_and_blocked_observer";
      "with_reloader_and_audit_metadata";
      "with_reloader_and_audit_metadata_and_blocked_observer";
      "register_execution"; "unregister_execution";
      "revoke_execution_file_credentials"; "for_execution_token";
      "for_environment_id"; "environment_id"; "execution_id";
      "set_blocked_request_observer"; "set_policy_audit_observer";
      "set_launch_span_context"; "set_process_log_metadata";
      "audit_metadata"; "credential_broker";
      "bind_credential_broker_environment"; "install_config";
      "revoke_file_credentials"; "mask_local_aws_credentials";
      "virtualize_child_credentials";
      "virtualize_child_credentials_for_environment";
      "restore_child_credentials"; "virtualize_snapshot_credentials";
      "child_credential_alias_matches";
      "restore_and_disable_child_credentials"; "virtualize_brokered_text";
      "mask_context_text"; "redact_context_blocks";
      "context_text_replacement"; "handle_unmasked_credentials";
      "credential_broker_environment";
      "credential_broker_environment_for_text";
      "credential_broker_source_matches_text";
      "credential_broker_sources_allowed"; "restore_brokered_text";
      "inject_request_credentials"; "prepare_credential_file";
      "inject_mitm_request_credentials";
      "plaintext_credential_injection_enabled"; "current_cfg";
      "credential_broker_config_revision";
      "current_cfg_with_brokerage_provenance"; "current_patterns";
      "enabled"; "force_reload"; "replace_config_state";
      "host_requires_review"; "host_blocked";
      "host_blocked_with_local_binding"; "host_blocked_with_lookup";
      "record_blocked"; "blocked_snapshot"; "drain_blocked";
      "is_unix_socket_allowed"; "method_allowed";
      "allow_upstream_proxy"; "resolved_target_blocked";
      "allow_local_binding"; "network_mode"; "set_network_mode";
      "mitm_state"; "evaluate_mitm_hook_request";
      "bind_jwt_bearer_grant"; "host_mitm_requirement";
      "add_allowed_domain"; "add_denied_domain"; "update_domain_list";
      "reload_if_needed"; "DomainListKind::list_name";
      "DomainListKind::constraint_field"; "DomainListKind::permission";
      "DomainListKind::entries"; "DomainListKind::opposite_entries";
      "unix_socket_permissions_supported";
      "host_resolves_to_non_public_ip"; "log_policy_changes";
      "log_domain_list_changes"; "domains_match_host_or_unscoped";
      "is_explicit_local_allowlisted"; "unix_timestamp" ]
  @ [ ("network-proxy/src/state.rs", "build_policy_state") ]

let deepened_count = List.length deepened
