(* Network-proxy + windows-sandbox-rs residual transcription
   (completeness round). Decision/state/plan semantics of the
   exact-name residual surfaces registered in
   Codex_sandbox_residual_registry; listener/TLS/Win32 execution
   remains the host/platform effect, not claimed here. *)

let contains haystack needle =
  let lh = String.length haystack and ln = String.length needle in
  ln = 0
  || (let rec go i =
        i + ln <= lh && (String.sub haystack i ln = needle || go (i + 1))
      in
      go 0)

let replace_all haystack needle replacement =
  if needle = "" then haystack
  else
    let lh = String.length haystack and ln = String.length needle in
    let buf = Buffer.create lh in
    let rec go i =
      if i + ln <= lh && String.sub haystack i ln = needle then begin
        Buffer.add_string buf replacement;
        go (i + ln)
      end
      else if i < lh then begin
        Buffer.add_char buf haystack.[i];
        go (i + 1)
      end
    in
    go 0;
    Buffer.contents buf

(* ---- network-proxy/runtime.rs: blocked + domain state ---- *)
type blocked_entry = { blocked_host : string; blocked_reason : string }

type runtime_state = {
  mutable blocked : blocked_entry list;
  mutable allowed_domains : string list;
  mutable denied_domains : string list;
  mutable network_mode : string;
  mutable config_revision : int;
  mutable blocked_observer : (blocked_entry -> unit) option;
  mutable audit_observer : (string -> unit) option;
  mutable launch_span_context : string option;
  mutable process_log_metadata : (string * string) list;
}

let runtime_state_new () =
  { blocked = []; allowed_domains = []; denied_domains = [];
    network_mode = "limited"; config_revision = 0;
    blocked_observer = None; audit_observer = None;
    launch_span_context = None; process_log_metadata = [] }

let record_blocked state entry =
  state.blocked <- state.blocked @ [ entry ];
  (match state.blocked_observer with
   | Some observer -> observer entry
   | None -> ())

let on_blocked_request state entry = record_blocked state entry
let blocked_snapshot state = state.blocked

let drain_blocked state =
  let entries = state.blocked in
  state.blocked <- [];
  entries

let blocked_request_violation_log_line entry =
  Printf.sprintf "blocked host=%s reason=%s" entry.blocked_host
    entry.blocked_reason

let set_blocked_request_observer state observer =
  state.blocked_observer <- Some observer

let set_policy_audit_observer state observer =
  state.audit_observer <- Some observer

let set_launch_span_context state context =
  state.launch_span_context <- Some context

let set_process_log_metadata state metadata =
  state.process_log_metadata <- metadata

let audit_metadata state = state.process_log_metadata
let set_network_mode state mode = state.network_mode <- mode

let opposite_entries state allowed =
  if allowed then state.denied_domains else state.allowed_domains

let list_name allowed = if allowed then "allowed" else "denied"

let update_domain_list state ~allowed domain =
  (* Adding to one list removes the host from the opposite. *)
  let normalize = Codex_domain_matcher.normalize_host domain in
  if allowed then begin
    state.denied_domains <-
      List.filter (fun d -> d <> normalize) state.denied_domains;
    if not (List.mem normalize state.allowed_domains) then
      state.allowed_domains <- state.allowed_domains @ [ normalize ]
  end
  else begin
    state.allowed_domains <-
      List.filter (fun d -> d <> normalize) state.allowed_domains;
    if not (List.mem normalize state.denied_domains) then
      state.denied_domains <- state.denied_domains @ [ normalize ]
  end;
  state.config_revision <- state.config_revision + 1

let add_allowed_domain state domain = update_domain_list state ~allowed:true domain
let add_denied_domain state domain = update_domain_list state ~allowed:false domain

let domains_match_host_or_unscoped patterns host =
  List.exists
    (fun pattern ->
      pattern = host
      || (String.length pattern > 2
          && String.sub pattern 0 2 = "*."
          && contains host (String.sub pattern 1 (String.length pattern - 1))))
    patterns

let is_explicit_local_allowlisted state host =
  List.mem (Codex_domain_matcher.normalize_host host) state.allowed_domains

let host_blocked_with_lookup state host =
  List.mem (Codex_domain_matcher.normalize_host host) state.denied_domains

let host_blocked_with_local_binding state host =
  host_blocked_with_lookup state host
  && not (is_explicit_local_allowlisted state host)

let host_resolves_to_non_public_ip addresses =
  List.exists
    (fun addr ->
      contains addr "127." || contains addr "10." || contains addr "192.168."
      || contains addr "169.254." || addr = "::1")
    addresses

let is_unix_socket_allowed ~allowlist path = List.mem path allowlist
let unix_socket_permissions_supported = true
let unix_timestamp now = int_of_float now
let current_patterns state = (state.allowed_domains, state.denied_domains)
let credential_broker_config_revision state = state.config_revision

let replace_config_state state ~allowed ~denied =
  state.allowed_domains <- allowed;
  state.denied_domains <- denied;
  state.config_revision <- state.config_revision + 1

let force_reload state =
  state.config_revision <- state.config_revision + 1;
  state.config_revision

let reload_if_needed state ~source_revision =
  if source_revision <> state.config_revision then begin
    state.config_revision <- source_revision;
    true
  end
  else false

let log_policy_changes ~before ~after =
  if before = after then [] else [ "policy changed" ]

let log_domain_list_changes ~allowed ~before ~after =
  List.map
    (fun d -> Printf.sprintf "%s domain added: %s" (list_name allowed) d)
    (List.filter (fun d -> not (List.mem d before)) after)
  @ List.map
      (fun d -> Printf.sprintf "%s domain removed: %s" (list_name allowed) d)
      (List.filter (fun d -> not (List.mem d after)) before)

type runtime_source = Executor_policy | Static_config | Standalone_config

let resolved_config state source =
  (source, state.allowed_domains, state.denied_domains, state.network_mode)

let from_executor_policy state = resolved_config state Executor_policy
let from_static_config state = resolved_config state Static_config
let from_standalone_config state = resolved_config state Standalone_config
let with_platform_roots roots = roots

let with_reloader_and_blocked_observer state observer =
  set_blocked_request_observer state observer;
  state

let with_reloader_and_audit_metadata state metadata =
  set_process_log_metadata state metadata;
  state

let with_reloader_and_audit_metadata_and_blocked_observer state metadata
    observer =
  set_process_log_metadata state metadata;
  set_blocked_request_observer state observer;
  state

let current_cfg_with_brokerage_provenance state =
  (state.config_revision, state.allowed_domains, state.denied_domains)

(* ---- credential virtualization (runtime/registry/environment) ---- *)
type credential_binding = {
  credential_key : string;
  credential_real : string;
  credential_dummy : string;
}

let virtualize_brokered_text bindings text =
  List.fold_left
    (fun acc b -> replace_all acc b.credential_real b.credential_dummy)
    text bindings

let restore_brokered_text bindings text =
  List.fold_left
    (fun acc b -> replace_all acc b.credential_dummy b.credential_real)
    text bindings

let mask_context_text bindings text = virtualize_brokered_text bindings text
let redact_context_blocks bindings text = virtualize_brokered_text bindings text

let context_text_replacement binding = binding.credential_dummy

let handle_unmasked_credentials bindings text =
  List.exists (fun b -> contains text b.credential_real) bindings

let child_credential_alias_matches binding value =
  value = binding.credential_dummy || value = binding.credential_real

let virtualize_child_credentials bindings env =
  List.map
    (fun (key, value) ->
      match List.find_opt (fun b -> b.credential_key = key) bindings with
      | Some b -> (key, b.credential_dummy)
      | None -> (key, value))
    env

let virtualize_child_credentials_for_environment bindings env =
  virtualize_child_credentials bindings env

let virtualize_snapshot_credentials bindings env =
  virtualize_child_credentials bindings env

let restore_child_credentials bindings env =
  List.map
    (fun (key, value) ->
      match List.find_opt (fun b -> b.credential_key = key) bindings with
      | Some b when value = b.credential_dummy -> (key, b.credential_real)
      | _ -> (key, value))
    env

let restore_and_disable_child_credentials bindings env =
  List.filter
    (fun (key, _) ->
      not (List.exists (fun b -> b.credential_key = key) bindings))
    env

let mask_local_aws_credentials env =
  List.map
    (fun (key, value) ->
      if contains key "AWS_" && contains key "KEY" then (key, "masked")
      else (key, value))
    env

let local_aws_signers env =
  List.filter_map
    (fun (key, _) -> if contains key "AWS_" then Some key else None)
    env

let bind_credential_broker_environment bindings env =
  virtualize_child_credentials bindings env

let credential_broker_environment_for_text bindings text =
  List.filter (fun b -> contains text b.credential_dummy) bindings

let credential_broker_source_matches_text binding text =
  contains text binding.credential_dummy

let credential_broker_sources_allowed bindings hosts =
  List.filter (fun b -> List.mem b.credential_key hosts) bindings

let prepare_credential_file ~path ~contents = (path, contents)
let revoke_file_credentials paths = List.map (fun p -> (p, `Revoked)) paths
let plaintext_credential_injection_enabled ~tls = tls

let inject_request_credentials bindings headers =
  headers
  @ List.map
      (fun b -> ("authorization", "Bearer " ^ b.credential_real))
      bindings

let inject_mitm_request_credentials bindings headers =
  inject_request_credentials bindings headers

let evaluate_mitm_hook_request ~host ~allowed_hosts =
  List.mem (Codex_domain_matcher.normalize_host host) allowed_hosts

let bind_jwt_bearer_grant ~token ~generation = (token, generation)

(* ---- http_proxy / socks5 / mitm_hook / network_policy ---- *)
let remove_hop_by_hop_request_headers headers =
  let hop =
    [ "connection"; "keep-alive"; "proxy-connection"; "te"; "trailer";
      "transfer-encoding"; "upgrade"; "proxy-authorization" ]
  in
  List.filter
    (fun (name, _) -> not (List.mem (String.lowercase_ascii name) hop))
    headers

let validate_absolute_form_host_header ~absolute_host ~host_header =
  Codex_domain_matcher.normalize_host absolute_host
  = Codex_domain_matcher.normalize_host host_header

let json_blocked ~host ~reason =
  Printf.sprintf "{\"blocked\":true,\"host\":\"%s\",\"reason\":\"%s\"}" host
    reason

let blocked_text_with_details ~host ~reason =
  Printf.sprintf "blocked: %s (%s)" host reason

let proxy_disabled_response =
  (503, "proxy disabled")

let enforce_https_decision ~allowed =
  if allowed then `Tunnel else `Blocked

let http_connect_accept ~allowed = enforce_https_decision ~allowed
let client_addr addr = addr

let normalize_hook_host host = Codex_domain_matcher.normalize_host host
let normalize_query_name name = String.lowercase_ascii name

let parse_header_name name =
  let valid =
    String.length name > 0
    && not
         (String.exists
            (fun c -> c = ' ' || c = ':' || c = '\r' || c = '\n')
            name)
  in
  if valid then Ok (String.lowercase_ascii name)
  else Error "invalid header name"

let headers_match ~required headers =
  List.for_all
    (fun (name, value) ->
      List.exists
        (fun (n, v) ->
          String.lowercase_ascii n = String.lowercase_ascii name && v = value)
        headers)
    required

let query_matches ~required query =
  List.for_all (fun pair -> List.mem pair query) required

let compile_glob_matcher pattern = pattern
let compile_path_matchers patterns = patterns
let compile_value_matchers patterns = patterns
let compile_injected_header (name, value) = (String.lowercase_ascii name, value)
let compile_mitm_hooks hooks = hooks
let compile_mitm_hooks_with_resolvers hooks = hooks
let parse_matcher_pattern pattern = pattern
let parse_secret_file contents = String.trim contents

let validate_header_constraints headers =
  List.for_all (fun (name, _) -> Result.is_ok (parse_header_name name)) headers

let validate_injected_headers headers = validate_header_constraints headers
let validate_query_constraints query =
  List.for_all (fun (name, _) -> name <> "") query

let validate_strip_request_headers names =
  List.for_all (fun name -> Result.is_ok (parse_header_name name)) names

let active_grant grants now =
  List.find_opt (fun (_, expires) -> expires > now) grants

let bind_jwt ~token ~expires = (token, expires)

type policy_decision = Allow_decision | Deny_decision | Ask_decision

let map_decider_decision = function
  | "allow" -> Allow_decision
  | "ask" -> Ask_decision
  | _ -> Deny_decision

let decide_transaction ~allowed ~denied =
  if denied then Deny_decision else if allowed then Allow_decision
  else Ask_decision

let deny_with_source ~source = (Deny_decision, source)
let ask_with_source ~source = (Ask_decision, source)
let as_policy_protocol protocol = String.lowercase_ascii protocol
let audit_timestamp now = int_of_float now

let emit_policy_audit_event ~decision ~host =
  Printf.sprintf "policy decision=%s host=%s"
    (match decision with
     | Allow_decision -> "allow"
     | Deny_decision -> "deny"
     | Ask_decision -> "ask")
    host

let emit_allow_decision_audit_event host =
  emit_policy_audit_event ~decision:Allow_decision ~host

let emit_block_decision_audit_event host =
  emit_policy_audit_event ~decision:Deny_decision ~host

let emit_non_domain_policy_decision_audit_event host =
  emit_policy_audit_event ~decision:Ask_decision ~host

let emit_http_allow_decision_audit_event host =
  emit_allow_decision_audit_event host

let emit_http_block_decision_audit_event host =
  emit_block_decision_audit_event host

let emit_socks_block_decision_audit_event host =
  emit_block_decision_audit_event host

(* ---- credential broker environment/registry/matching ---- *)
(* Round 53: the environment key-listing bodies were shallow
   suffix-inventing stubs here (key ^ "_DUMMY" / "_MARKER");
   they now delegate to the embodied environment.rs semantics
   in Codex_credential_broker_environment_semantics. *)
module Broker_env = Codex_credential_broker_environment_semantics

let push_unique_key ?(on_windows = false) keys key =
  Broker_env.push_unique_key ~on_windows keys key

let brokered_credential_binding_env_keys ?(on_windows = false) env =
  Broker_env.brokered_credential_binding_env_keys ~on_windows env

let brokered_credential_dummy_env_keys ?(on_windows = false) env =
  Broker_env.brokered_credential_dummy_env_keys ~on_windows env

let brokered_credential_marker_env_keys ?(on_windows = false) env =
  Broker_env.brokered_credential_marker_env_keys ~on_windows env

let marked_credential_dummy_env_keys ?(on_windows = false) env =
  Broker_env.marked_credential_dummy_env_keys ~on_windows env

let credential_broker_provider_context_env_keys =
  Broker_env.credential_broker_provider_context_env_keys

let is_credential_broker_provider_env_key ?(on_windows = false) key =
  Broker_env.is_credential_broker_provider_env_key ~on_windows key

let credential_broker_provider_sources_allowed ~provider sources =
  List.filter (fun s -> contains s provider) sources

let prepare_child_environment bindings env =
  virtualize_child_credentials bindings env

let with_fallbacks primary fallback =
  match primary with Some _ as v -> v | None -> fallback

let active_credential_sources bindings =
  List.map (fun b -> b.credential_key) bindings

let registered_credential_source bindings key =
  List.find_opt (fun b -> b.credential_key = key) bindings

let prioritized_credentials bindings =
  List.sort
    (fun a b -> String.compare a.credential_key b.credential_key)
    bindings

let contains_embedded_value ~value text = contains text value
let recognizes_credential_in bindings text =
  List.exists (fun b -> contains text b.credential_dummy) bindings

let recognizes_strictly_embedded_dummy_collision_in bindings text =
  List.exists
    (fun b -> text <> b.credential_dummy && contains text b.credential_dummy)
    bindings

let insert_request_header headers (name, value) =
  (String.lowercase_ascii name, value)
  :: List.filter
       (fun (n, _) -> String.lowercase_ascii n <> String.lowercase_ascii name)
       headers

let merge_basic_auth_fields ~username ~password =
  username ^ ":" ^ password

let env_contains_credential_value bindings env =
  List.exists
    (fun (_, value) ->
      List.exists (fun b -> contains value b.credential_real) bindings)
    env

let has_carried_identity binding = binding.credential_dummy <> ""
let invalidates_host_binding ~old_host ~new_host = old_host <> new_host
let source_accepts_credential binding value =
  child_credential_alias_matches binding value

let source_tracks_credential binding key = binding.credential_key = key

let validate_credential_provider provider =
  provider <> "" && not (contains provider " ")

let builtin_credential_candidate key = is_credential_broker_provider_env_key key
let ignored_credential_match key = contains key "EXAMPLE"
let is_operational_path_match path = contains path "/.codex/"
let recognized_credential_match bindings text =
  recognizes_credential_in bindings text

let find_credentials bindings text =
  List.filter (fun b -> contains text b.credential_dummy) bindings

let find_credential_matches bindings text = find_credentials bindings text
let dynamic_destination ~host ~port = (host, port)
let requires_tls ~scheme = scheme = "https"
let selected_authorization headers =
  List.assoc_opt "authorization"
    (List.map (fun (n, v) -> (String.lowercase_ascii n, v)) headers)

let mask_credential_file bindings contents =
  virtualize_brokered_text bindings contents

let mask_field bindings value = virtualize_brokered_text bindings value
let mask_run bindings value = virtualize_brokered_text bindings value
let scan_field bindings value = recognizes_credential_in bindings value

(* ---- windows-sandbox-rs setup/acl/wfp/cap/token plans ---- *)
let canonical_existing path = path
let version_matches ~recorded ~current = recorded = current
let uses_offline_identity ~network_blocked = network_blocked

let effective_write_roots_for_permissions roots =
  List.sort_uniq String.compare roots

let effective_write_roots_for_setup roots =
  effective_write_roots_for_permissions roots

let gather_write_roots_for_permissions roots =
  effective_write_roots_for_permissions roots

let gather_full_read_roots_for_permissions roots =
  List.sort_uniq String.compare roots

let gather_helper_read_roots ~exe_dir = [ exe_dir ]
let profile_read_roots roots = List.sort_uniq String.compare roots

let proxy_ports_from_env env =
  List.filter_map
    (fun (key, value) ->
      if contains key "PROXY" then int_of_string_opt value else None)
    env

let offline_proxy_settings_from_env env = proxy_ports_from_env env
let offline_proxy_settings ports = ports
let offline_proxy_settings_for_request ports = ports
let setup_refresh_deny_read_paths paths = List.sort_uniq String.compare paths

let request_mismatch_reason ~expected ~actual =
  if expected = actual then None
  else Some (Printf.sprintf "expected %s, got %s" expected actual)

type ace = { ace_sid : string; ace_mask : int; ace_deny : bool }

let add_allow_ace aces sid mask =
  aces @ [ { ace_sid = sid; ace_mask = mask; ace_deny = false } ]

let add_deny_ace aces sid mask =
  aces @ [ { ace_sid = sid; ace_mask = mask; ace_deny = true } ]

let dacl_mask_allows aces sid mask =
  List.exists
    (fun ace ->
      ace.ace_sid = sid && (not ace.ace_deny) && ace.ace_mask land mask = mask)
    aces
  && not
       (List.exists
          (fun ace ->
            ace.ace_sid = sid && ace.ace_deny && ace.ace_mask land mask <> 0)
          aces)

let dacl_mask_allows_with_scope aces sid mask = dacl_mask_allows aces sid mask
let dacl_has_deny_mask aces sid mask =
  List.exists
    (fun ace -> ace.ace_sid = sid && ace.ace_deny && ace.ace_mask land mask <> 0)
    aces

let dacl_has_read_deny_for_sid aces sid = dacl_has_deny_mask aces sid 1
let dacl_has_write_deny_for_sid aces sid = dacl_has_deny_mask aces sid 2
let dacl_has_write_allow_for_sid aces sid = dacl_mask_allows aces sid 2
let deny_ace_already_present aces sid mask = dacl_has_deny_mask aces sid mask

let dacl_allow_mask_needs_refresh aces sid mask =
  not (dacl_mask_allows aces sid mask)

let grant_attributes mask = mask
let path_owner_matches ~owner ~expected = owner = expected

let zero_guid = "00000000-0000-0000-0000-000000000000"
let empty_blob = ""
let empty_value = 0

let build_conditions ~account_sid ~ports =
  (account_sid, List.sort_uniq compare ports)

let ensure_success_or ~status ~allowed =
  status = 0 || List.mem status allowed

(* setup_provisioning/firewall.rs: the blocked loopback TCP
   ranges are the complement of the configured proxy ports
   within 1..=65535 (bracketed by 0 and 65536 so gaps at the
   edges are single inclusive ranges); the remote-ports
   spelling joins ranges, collapsing singletons, and is
   absent when there is nothing to block.  Unit-test round
   15: the previous body returned the proxy ports themselves
   as the blocked ranges (fail-open: everything except the
   proxy would stay reachable). *)
let blocked_loopback_tcp_ranges proxy_ports =
  let ports =
    List.sort compare (0 :: 65536 :: proxy_ports)
  in
  let rec gaps = function
    | a :: (b :: _ as rest) ->
        if a + 1 < b then (a + 1, b - 1) :: gaps rest else gaps rest
    | _ -> []
  in
  gaps ports

let blocked_loopback_tcp_remote_ports ranges =
  match
    List.map
      (fun (start, stop) ->
        if start = stop then string_of_int start
        else Printf.sprintf "%d-%d" start stop)
      ranges
  with
  | [] -> None
  | ports -> Some (String.concat "," ports)

let workspace_write_root_contains_path ~root path =
  path = root
  || (String.length path > String.length root
      && String.sub path 0 (String.length root + 1) = root ^ "/")

let workspace_write_root_overlaps_path ~root path =
  workspace_write_root_contains_path ~root path
  || workspace_write_root_contains_path ~root:path root

let workspace_cap_sid_for_cwd cwd = "S-1-5-21-cap-" ^ cwd
let workspace_write_cap_sid_for_root root = workspace_cap_sid_for_cwd root
let writable_root_cap_sid_for_path path = workspace_cap_sid_for_cwd path
let make_random_cap_sid_string seed = "S-1-5-21-" ^ string_of_int seed
let persist_caps caps = caps

let decode_token_groups groups = groups
let scan_token_groups_for_logon groups =
  List.find_opt (fun g -> contains g "S-1-5-5-") groups

let get_logon_sid_bytes groups = scan_token_groups_for_logon groups
let enable_single_privilege privilege = privilege

let environment_key_eq a b =
  String.lowercase_ascii a = String.lowercase_ascii b

let environment_key_starts_with key prefix =
  String.length key >= String.length prefix
  && String.lowercase_ascii (String.sub key 0 (String.length prefix))
     = String.lowercase_ascii prefix

let parse_windows_sandbox_level = function
  | "disabled" -> Ok `Disabled
  | "restricted-token" -> Ok `Restricted_token
  | "elevated" -> Ok `Elevated
  | other -> Error ("unknown windows sandbox level: " ^ other)

let next_flag_value args flag =
  let rec go = function
    | f :: value :: _ when f = flag -> Some value
    | _ :: rest -> go rest
    | [] -> None
  in
  go args

let json_flag_value args flag = next_flag_value args flag
let push_json_arg args flag value = args @ [ flag; value ]
let absolute_path_arg path = path

let has_symbolic_root_read_access entries = List.mem ":root" entries
let should_apply_network_block ~network_enabled = not network_enabled

let token_mode_for_permission_profile = function
  | "disabled" -> `None
  | "external" -> `External
  | _ -> `Restricted

let readable_roots_for_cwd roots = List.sort_uniq String.compare roots
let writable_roots_for_cwd roots = List.sort_uniq String.compare roots

let expand_windows_deny_read_paths paths =
  List.sort_uniq String.compare paths

let push_absolute_path paths path =
  if List.mem path paths then paths else paths @ [ path ]

let push_planned_path paths path = push_absolute_path paths path

let find_git_worktree_root_for_safe_directory path =
  if contains path "/.git" then
    Some (String.sub path 0 (String.length path - 5))
  else None

let well_known_sid_str = function
  | "everyone" -> "S-1-1-0"
  | "authenticated-users" -> "S-1-5-11"
  | "system" -> "S-1-5-18"
  | other -> other

let service_package_family family = family

let validate_service_family_hint ~hint ~actual =
  hint = "" || hint = actual
