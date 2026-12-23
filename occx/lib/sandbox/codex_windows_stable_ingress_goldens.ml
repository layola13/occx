(* Windows stable shared-ingress route selection, restricted-token
   child exercise and cleanup goldens (sandbox side).
   Transcription only: no socket, token, process or platform API
   runs here. 12h hard rule to 2026-12-24 07:36 CST; seatbelt /
   windows / MXC arms are P2 parameter semantics (OCCX-057/058).

   Upstream file (codex 52baeae) no earlier sandbox module named:
   network-proxy/tests/windows_stable_ingress.rs (595 lines,
   #![cfg(target_os = "windows")]) -- the last unmentioned file
   in the sandbox-adjacent crates (sandboxing, linux-sandbox,
   windows-sandbox-rs, windows-sandbox-service, mxc-sandbox,
   execpolicy, shell-command, network-proxy, guardian-context,
   arg0, bwrap). Its two tests
   (restricted_tokens_select_stable_routes_and_cleanup,
   restricted_child_exercises_http_and_socks) plus helpers
   (local_addrs, build_proxy, recording_decider,
   assert_recorded_requests, requested_addrs, start_http_origin,
   run_restricted_child[_blocking], required_env, http_status,
   socks_status, consume_socks_bound_address, configure_stream,
   read_http_status) are transcribed below as pure decisions,
   wire shapes and golden expectations.

   Reuse (copy-style, no ocaml_opencode_lib link):
   route-SID registry decisions from Codex_proxy_upstream_policy
   (windows_proxy_ingress.rs), SOCKS5 greeting/CONNECT framing
   shape from Codex_linux_managed_proxy_routing (managed_tcp.rs),
   restricted-token spawn shape from Codex_platform_spawn /
   Codex_spawn_exec. ococ checked: no shared-ingress, route-SID
   or restricted-token equivalent exists to carry over.
   Verbatim-copy registration: env key spellings, child mode
   spellings, environment ids, denied host, capability SID test
   literal, timeouts, wire bytes and error wordings below are
   copied 1:1 from upstream; no credential value appears. *)

(* ---- 0. shared helpers ---- *)

let starts_with ~prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let ends_with ~suffix s =
  String.length s >= String.length suffix
  && String.sub s (String.length s - String.length suffix)
       (String.length suffix)
     = suffix

let contains_substring haystack needle =
  let n = String.length haystack and m = String.length needle in
  if m = 0 then true
  else
    let rec go i =
      i + m <= n && (String.sub haystack i m = needle || go (i + 1))
    in
    go 0

let split_ascii_whitespace s =
  let n = String.length s in
  let is_ws c = c = ' ' || c = '\t' || c = '\n' || c = '\r' in
  let rec skip i = if i < n && is_ws s.[i] then skip (i + 1) else i in
  let rec take i j =
    if j < n && not (is_ws s.[j]) then take i (j + 1)
    else (String.sub s i (j - i), j)
  in
  let rec go i acc =
    let i = skip i in
    if i >= n then List.rev acc
    else
      let word, j = take i i in
      go j (word :: acc)
  in
  go 0 []

let parse_ipv4 s =
  match String.split_on_char '.' s with
  | [ a; b; c; d ] -> (
      let octet x =
        if x = "" || String.length x > 3 then None
        else
          let rec digits i =
            i >= String.length x
            || (x.[i] >= '0' && x.[i] <= '9' && digits (i + 1))
          in
          if not (digits 0) then None
          else
            let v = int_of_string x in
            if v <= 255 then Some v else None
      in
      match (octet a, octet b, octet c, octet d) with
      | Some a, Some b, Some c, Some d -> Some (a, b, c, d)
      | _ -> None)
  | _ -> None

(* ---- 1. verbatim constants (windows_stable_ingress.rs head) ---- *)

let child_mode_env = "CODEX_WINDOWS_PROXY_TEST_CHILD"
let http_addr_env = "CODEX_WINDOWS_PROXY_TEST_HTTP_ADDR"
let socks_addr_env = "CODEX_WINDOWS_PROXY_TEST_SOCKS_ADDR"
let origin_port_env = "CODEX_WINDOWS_PROXY_TEST_ORIGIN_PORT"
let allowed_host_env = "CODEX_WINDOWS_PROXY_TEST_ALLOWED_HOST"
let denied_host_env = "CODEX_WINDOWS_PROXY_TEST_DENIED_HOST"
let first_environment_id = "first-environment"
let second_environment_id = "second-environment"
let decider_denied_host = "not-allowed.invalid"
let child_timeout_ms = 30_000
let wait_object_0 = 0
let capability_sid_literal = "S-1-5-21-10-20-30-40"
let stream_timeout_secs = 5
let origin_request_buffer_bytes = 1024
let origin_response_bytes =
  "HTTP/1.1 200 OK\r\nContent-Length: 2\r\nConnection: close\r\n\r\nOK"

let child_env_keys_in_insert_order =
  [ http_addr_env; socks_addr_env; origin_port_env; child_mode_env;
    allowed_host_env; denied_host_env ]

(* StaticReloader: source_label verbatim; maybe_reload always
   Ok(None); reload_now returns the cloned state. *)
let static_reloader_source_label = "test config"

type reloader_answer = Reload_none | Reload_state

let static_reloader_maybe_reload = Reload_none
let static_reloader_reload_now = Reload_state

(* ---- 2. build_proxy config shape ---- *)

type proxy_build = {
  build_http_addr : string;
  build_socks_addr : string;
  build_allowed_domain : string;
  build_enable_socks5 : bool;
  build_has_decider : bool;
}

(* NetworkProxyConfig fields set explicitly in build_proxy;
   everything else is ..NetworkProxyConfig::default(). *)
let build_proxy_config_fields build =
  [ ("enabled", "true");
    ("proxy_url", "http://" ^ build.build_http_addr);
    ("socks_url", "socks5://" ^ build.build_socks_addr);
    ("enable_socks5", string_of_bool build.build_enable_socks5);
    ("enable_socks5_udp", "false");
    ("allow_local_binding", "Some(true)");
    ("mode", "NetworkMode::Full");
    ("allowed_domains", build.build_allowed_domain) ]

(* Builder order: state first, policy_decider_arc only when a
   decider is supplied, then build().await. *)
let build_proxy_steps build =
  [ "ConfigState::new(config, Default::default(), Platform::native())";
    "NetworkProxyState::with_reloader(config_state, StaticReloader)";
    "NetworkProxy::builder().state(state)" ]
  @ (if build.build_has_decider then [ "builder.policy_decider_arc(decider)" ]
     else [])
  @ [ "builder.build().await" ]

(* local_addrs: shared ingress requires a local proxy. *)
let local_addrs_error = "shared ingress requires a local proxy"

let local_addrs_decision ~has_local_runtime =
  if has_local_runtime then Ok "local.http_addr(), local.socks_addr()"
  else Error local_addrs_error

(* requested_addrs: two ephemeral loopback listeners, http first
   then socks; the pair is only a request -- the stable ingress
   may substitute the already-running addresses (section 3). *)
let requested_addrs_steps =
  [ "TcpListener::bind((Ipv4Addr::LOCALHOST, 0)) for http";
    "TcpListener::bind((Ipv4Addr::LOCALHOST, 0)) for socks";
    "Ok((http.local_addr()?, socks.local_addr()?))" ]

(* ---- 3. stable address selection (the scenario core) ---- *)

type socket_addr = { addr_host : string; addr_port : int }

let addr_to_string addr =
  Printf.sprintf "%s:%d" addr.addr_host addr.addr_port

(* First proxy: initial_addrs = its local addrs. Second proxy is
   requested on fresh addrs (assert_ne on http) with socks
   enabled; the stable addrs keep the FIRST http addr and take
   the SECOND requested socks addr, and the first proxy then
   also reports the stable pair. *)
let stable_addrs ~initial ~second_requested =
  (fst initial, snd second_requested)

let stable_selection_holds ~initial ~second_requested ~stable
    ~first_reported_after =
  fst second_requested <> fst initial
  && fst stable = fst initial
  && snd stable = snd second_requested
  && first_reported_after = stable

(* After both proxies shut down and are dropped, a third proxy
   requested on different addrs still binds the stable pair:
   the ingress addresses outlive every individual proxy. *)
let third_proxy_reuses_stable ~third_requested ~stable ~third_local =
  third_requested <> stable && third_local = stable

(* ---- 4. route SID lifecycle ---- *)

type route_owner =
  | Default_route
  | Environment_route of string

type route_state = {
  route_sid : string option;
  route_running : bool;
  route_dropped : bool;
}

(* network_proxy_restricting_sid(None) on a running proxy is
   Some ("running proxy should have a route SID"); per
   environment after prepare_for_optional_environment it is
   Some ("first/second environment should have a route SID");
   distinct proxies and distinct environments get distinct
   SIDs; after drop(third_handle) the default SID is None. *)
let running_route_sid_expectation = "running proxy should have a route SID"

let environment_route_sid_expectation environment_id =
  if environment_id = first_environment_id then
    "first environment should have a route SID"
  else "second environment should have a route SID"

let route_sid_available state =
  state.route_running && not state.route_dropped
  && state.route_sid <> None

let route_sids_distinct sids =
  let rec go seen = function
    | [] -> true
    | sid :: rest -> not (List.mem sid seen) && go (sid :: seen) rest
  in
  go [] sids

(* Shutdown of one proxy revokes only its own routes: after
   first_handle.shutdown(), children carrying the first default
   or first-environment SID see a missing route, while the
   second proxy's routes keep working. Dropping the handle
   (third proxy) has the same revoking effect and makes
   network_proxy_restricting_sid(None) return None. *)
type route_probe_outcome = Route_served | Route_missing

let probe_after_shutdown ~owner_shutdown ~owner_dropped =
  if owner_shutdown || owner_dropped then Route_missing else Route_served

(* prepare_for_optional_environment takes an empty env map and
   Some(environment_id) in the scenario. *)
let prepare_environment_args environment_id =
  ("HashMap::new()", "Some(" ^ environment_id ^ ")")

(* ---- 5. recording decider + recorded-request assertions ---- *)

type network_protocol = Protocol_http | Protocol_socks5_tcp

let protocol_name = function
  | Protocol_http -> "NetworkProtocol::Http"
  | Protocol_socks5_tcp -> "NetworkProtocol::Socks5Tcp"

(* recording_decider pushes every request, then denies with the
   verbatim reason. Poisoned mutexes are recovered with
   into_inner on both the push and the assert side. *)
let decider_denial_reason = "integration test denial"
let decider_mutex_poison_recovery = "PoisonError::into_inner"

type recorded_request = {
  recorded_environment_id : string option;
  recorded_host : string;
  recorded_port : int;
  recorded_protocol : network_protocol;
}

(* assert_recorded_requests: exact count, exact protocol list in
   order, and every request carries the environment id, host
   and origin port. *)
let recorded_requests_match ~requests ~environment_id ~host ~port
    ~expected_protocols =
  List.length requests = List.length expected_protocols
  && List.map (fun r -> r.recorded_protocol) requests
     = expected_protocols
  && List.for_all
       (fun r ->
         r.recorded_environment_id = Some environment_id
         && r.recorded_host = host && r.recorded_port = port)
       requests

(* Scenario expectations: first environment records one Http
   denial for not-allowed.invalid and the second records
   nothing yet; then second environment records Http +
   Socks5Tcp; re-asserting the first list afterwards proves no
   cross-route leakage. *)
let first_environment_expected = [ Protocol_http ]
let second_environment_expected = [ Protocol_http; Protocol_socks5_tcp ]

(* ---- 6. restricted child: env, argv, token, wait ---- *)

type child_mode = Child_missing_route | Child_http_only | Child_policy

let child_mode_name = function
  | Child_missing_route -> "missing-route"
  | Child_http_only -> "http-only"
  | Child_policy -> "policy"

(* Policy Some + expect_socks=false -> http-only; Some + true
   -> policy; None -> missing-route (no allowed/denied keys). *)
let child_mode_of_policy ~has_policy ~expect_socks =
  match (has_policy, expect_socks) with
  | false, _ -> Child_missing_route
  | true, false -> Child_http_only
  | true, true -> Child_policy

let child_env_entries ~http_addr ~socks_addr ~origin_port ~policy
    ~expect_socks =
  let base =
    [ (http_addr_env, addr_to_string http_addr);
      (socks_addr_env, addr_to_string socks_addr);
      (origin_port_env, string_of_int origin_port) ]
  in
  match policy with
  | Some (allowed, denied) ->
      base
      @ [ (child_mode_env,
           child_mode_name
             (child_mode_of_policy ~has_policy:true ~expect_socks));
          (allowed_host_env, allowed); (denied_host_env, denied) ]
  | None -> base @ [ (child_mode_env, child_mode_name Child_missing_route) ]

(* The child is the test binary itself re-invoked on the exact
   child test, single-threaded, with nocapture. *)
let child_command test_exe =
  [ test_exe; "--exact"; "restricted_child_exercises_http_and_socks";
    "--nocapture"; "--test-threads=1" ]

(* Token construction order: route SID and the fixed capability
   SID are parsed with LocalSid::from_string, the current token
   is taken for restriction, then
   create_readonly_token_with_caps_and_user_from(base,
   [capability], [route]) -- capability first, route second. *)
let restricted_token_steps =
  [ "LocalSid::from_string(route_sid)";
    "LocalSid::from_string(capability_sid_literal)";
    "get_current_token_for_restriction()";
    "create_readonly_token_with_caps_and_user_from(base_token, \
     [capability_sid], [route_sid])" ]

(* Spawn: create_process_as_user(restricted_token, command, cwd,
   env, logs_base_dir=None, stdio=None, ConsoleMode::Inherit,
   LaunchDesktop::prepare(None)); both process and thread
   handles are owned; wait CHILD_TIMEOUT_MS, TerminateProcess
   with exit 1 on timeout, then GetExitCodeProcess. *)
let child_spawn_steps =
  [ "create_process_as_user(restricted_token, &command, &cwd, &env, \
     None, None, ConsoleMode::Inherit, \
     LaunchDesktop::prepare(None)?)";
    "OwnedHandle::from_raw_handle(spawned.process_info.hProcess)";
    "OwnedHandle::from_raw_handle(spawned.process_info.hThread)";
    "WaitForSingleObject(process, CHILD_TIMEOUT_MS)";
    "TerminateProcess(process, 1) when wait != WAIT_OBJECT_0";
    "GetExitCodeProcess(process, &mut exit_code)" ]

let child_failure_wording ~wait ~exit_code =
  Printf.sprintf "restricted proxy child failed (wait=%d, exit=%d)" wait
    exit_code

let child_outcome_ok ~wait ~exit_code =
  wait = wait_object_0 && exit_code = 0

(* run_restricted_child hops to spawn_blocking; the async test
   runs on a multi_thread runtime with 2 worker threads. *)
let scenario_runtime = "#[tokio::test(flavor = \"multi_thread\", worker_threads = 2)]"
let child_hop = "tokio::task::spawn_blocking(...).await??"

(* ---- 7. child exercise: missing-route / http-only / policy ---- *)

type child_expectation =
  | Expect_http_error_and_socks_error
  | Expect_http_allowed_200_denied_403_socks_error
  | Expect_http_allowed_200_denied_403_socks_connected_denied

let child_expectation_of_mode = function
  | Child_missing_route -> Expect_http_error_and_socks_error
  | Child_http_only ->
      Expect_http_allowed_200_denied_403_socks_error
  | Child_policy ->
      Expect_http_allowed_200_denied_403_socks_connected_denied

(* No CHILD_MODE_ENV at all: the child test returns Ok(())
   immediately, so a plain test run is a no-op. *)
let child_without_mode_env = "return Ok(())"

(* required_env: std::env::var(key) with the error converted;
   addrs parse as SocketAddr, origin port as u16. *)
let required_env_steps =
  [ "required_env(HTTP_ADDR_ENV)?.parse::<SocketAddr>()?";
    "required_env(SOCKS_ADDR_ENV)?.parse::<SocketAddr>()?";
    "required_env(ORIGIN_PORT_ENV)?.parse::<u16>()?" ]

let authority ~host ~origin_port =
  Printf.sprintf "%s:%d" host origin_port

(* missing-route probes localhost:<origin> over both protocols
   and requires both to error (connection-level, not 403). *)
let missing_route_probe_host = "localhost"

(* ---- 8. HTTP wire shape (http_status / read_http_status) ---- *)

let http_request_bytes ~authority =
  Printf.sprintf
    "GET http://%s/ HTTP/1.1\r\nHost: %s\r\nConnection: close\r\n\r\n"
    authority authority

(* configure_stream: 5s read and write timeouts, read first. *)
let configure_stream_steps =
  [ "set_read_timeout(Some(Duration::from_secs(5)))";
    "set_write_timeout(Some(Duration::from_secs(5)))" ]

type http_status_error =
  | Http_eof_before_status_line
  | Http_missing_status_code
  | Http_status_parse_error of string

let http_status_error_wording = function
  | Http_eof_before_status_line ->
      "proxy closed before an HTTP status line"
  | Http_missing_status_code -> "missing HTTP status code"
  | Http_status_parse_error detail -> detail

let http_status_error_kind = function
  | Http_eof_before_status_line -> "UnexpectedEof"
  | Http_missing_status_code -> "InvalidData"
  | Http_status_parse_error _ -> "InvalidData"

(* read_http_status: first line, second whitespace token, u16. *)
let read_http_status status_line =
  if status_line = "" then Error Http_eof_before_status_line
  else
    match split_ascii_whitespace status_line with
    | _ :: code :: _ -> (
        match int_of_string_opt code with
        | Some value when value >= 0 && value <= 65535 -> Ok value
        | _ -> Error (Http_status_parse_error code))
    | _ -> Error Http_missing_status_code

(* Origin: ephemeral loopback listener; each accepted stream
   reads up to 1024 bytes once and writes the fixed response;
   the task is aborted at scenario end. *)
let origin_steps =
  [ "tokio TcpListener::bind((Ipv4Addr::LOCALHOST, 0))";
    "accept loop spawns per-stream task";
    "read up to [0_u8; 1024] once";
    "write_all(origin_response_bytes)";
    "origin_task.abort() at scenario end" ]

(* ---- 9. SOCKS5 wire shape (socks_status) ---- *)

type socks_outcome = Socks_connected | Socks_denied of int

let socks_greeting_bytes = [ 5; 1; 0 ]
let socks_greeting_reply_expected = [ 5; 0 ]

let socks_no_auth_rejected_wording =
  "SOCKS5 proxy rejected no-authentication method"

let socks_hostname_too_long_wording = "SOCKS5 hostname too long"
let socks_invalid_version_wording = "invalid SOCKS5 response version"

let socks_invalid_bound_address_type_wording =
  "invalid SOCKS5 bound address type"

(* Request: [5;1;0] then ATYP 1 + 4 octets for an IPv4 literal,
   else ATYP 3 + u8 length + host bytes; port big-endian. *)
let socks_request_bytes ~host ~origin_port =
  let port_bytes = [ origin_port lsr 8 land 0xff; origin_port land 0xff ] in
  match parse_ipv4 host with
  | Some (a, b, c, d) -> Ok ([ 5; 1; 0; 1; a; b; c; d ] @ port_bytes)
  | None ->
      if String.length host > 255 then
        Error socks_hostname_too_long_wording
      else
        let host_bytes =
          List.init (String.length host) (fun i -> Char.code host.[i])
        in
        Ok ([ 5; 1; 0; 3; String.length host ] @ host_bytes @ port_bytes)

(* Reply: 4 bytes; version must be 5; nonzero REP is Denied(rep)
   (not an error); REP 0 consumes the bound address by ATYP
   (1 -> 4 bytes, 3 -> length-prefixed, 4 -> 16) plus 2 port
   bytes, then Connected. *)
let socks_reply_decision reply =
  match reply with
  | [ version; rep; _reserved; _atyp ] ->
      if version <> 5 then Error socks_invalid_version_wording
      else if rep <> 0 then Ok (Socks_denied rep)
      else Ok Socks_connected
  | _ -> Error socks_invalid_version_wording

let socks_bound_address_len ~atyp ~domain_len =
  match atyp with
  | 1 -> Ok 4
  | 3 -> Ok domain_len
  | 4 -> Ok 16
  | _ -> Error socks_invalid_bound_address_type_wording

let socks_bound_consume_len ~atyp ~domain_len =
  match socks_bound_address_len ~atyp ~domain_len with
  | Ok len -> Ok (len + 2)
  | Error _ as err -> err

(* ---- 10. scenario step registry (goldens) ---- *)

type golden = { golden_name : string; golden_expectation : string }

let stable_ingress_goldens =
  [ { golden_name = "origin starts first";
      golden_expectation = "start_http_origin before any proxy" };
    { golden_name = "first proxy localhost http-only";
      golden_expectation =
        "allowed localhost, enable_socks5=false, decider present" };
    { golden_name = "initial addrs from first proxy";
      golden_expectation = "local_addrs(&first) before run" };
    { golden_name = "first run then default route sid";
      golden_expectation = running_route_sid_expectation };
    { golden_name = "first environment prepared";
      golden_expectation = "prepare_for_optional_environment first" };
    { golden_name = "first environment route sid";
      golden_expectation =
        environment_route_sid_expectation first_environment_id };
    { golden_name = "second requested http differs";
      golden_expectation = "assert_ne(second_requested.0, initial.0)" };
    { golden_name = "second proxy loopback socks";
      golden_expectation =
        "allowed 127.0.0.1, enable_socks5=true, decider present" };
    { golden_name = "stable http is initial http";
      golden_expectation = "stable_addrs.0 = initial_addrs.0" };
    { golden_name = "stable socks is second requested socks";
      golden_expectation = "stable_addrs.1 = second_requested.1" };
    { golden_name = "first proxy reports stable pair";
      golden_expectation = "local_addrs(&first) = stable_addrs" };
    { golden_name = "second default sid differs from first";
      golden_expectation = "assert_ne(second_sid, first_sid)" };
    { golden_name = "second environment route sid";
      golden_expectation =
        environment_route_sid_expectation second_environment_id };
    { golden_name = "first environment child http-only";
      golden_expectation =
        "allowed localhost, denied not-allowed.invalid, no socks" };
    { golden_name = "first decider records one http denial";
      golden_expectation = "first_requests = [Http] for first env" };
    { golden_name = "second decider still empty";
      golden_expectation = "second_requests.is_empty()" };
    { golden_name = "second environment child with socks";
      golden_expectation =
        "allowed 127.0.0.1, denied not-allowed.invalid, socks" };
    { golden_name = "first decider unchanged after second child";
      golden_expectation = "first_requests still [Http]" };
    { golden_name = "second decider records http and socks";
      golden_expectation = "second_requests = [Http; Socks5Tcp]" };
    { golden_name = "first default route child";
      golden_expectation = "allowed localhost, denied 127.0.0.1" };
    { golden_name = "second default route child";
      golden_expectation = "allowed 127.0.0.1, denied localhost" };
    { golden_name = "first shutdown revokes default route";
      golden_expectation = "first_sid child missing-route" };
    { golden_name = "first shutdown revokes environment route";
      golden_expectation = "first_environment_sid child missing-route" };
    { golden_name = "second route survives first shutdown";
      golden_expectation = "second_sid child still served" };
    { golden_name = "second shutdown then drop both";
      golden_expectation = "drop((first, second))" };
    { golden_name = "third requested differs from stable";
      golden_expectation = "assert_ne(third_requested, stable_addrs)" };
    { golden_name = "third proxy binds stable pair";
      golden_expectation = "local_addrs(&third) = stable_addrs" };
    { golden_name = "third sid differs from first and second";
      golden_expectation = "assert_ne third vs first, third vs second" };
    { golden_name = "third child served without decider";
      golden_expectation = "allowed localhost, denied 127.0.0.1" };
    { golden_name = "drop handle clears default sid";
      golden_expectation =
        "network_proxy_restricting_sid(None) = None" };
    { golden_name = "dropped route child missing";
      golden_expectation = "third_sid child missing-route" };
    { golden_name = "origin aborted last";
      golden_expectation = "origin_task.abort(); Ok(())" };
    { golden_name = "child no mode env is noop";
      golden_expectation = child_without_mode_env };
    { golden_name = "child missing-route both protocols error";
      golden_expectation = "http_status err and socks_status err" };
    { golden_name = "child allowed http 200";
      golden_expectation = "http_status(allowed) = 200" };
    { golden_name = "child denied http 403";
      golden_expectation = "http_status(denied) = 403" };
    { golden_name = "child http-only socks errors";
      golden_expectation = "socks_status(allowed) is_err" };
    { golden_name = "child policy socks connected";
      golden_expectation = "socks_status(allowed) = Connected" };
    { golden_name = "child policy socks denied outcome";
      golden_expectation = "socks_status(denied) = Denied(rep)" };
    { golden_name = "decider denial reason verbatim";
      golden_expectation = decider_denial_reason };
    { golden_name = "child timeout thirty seconds";
      golden_expectation = "CHILD_TIMEOUT_MS = 30_000" };
    { golden_name = "stream timeout five seconds";
      golden_expectation = "Duration::from_secs(5) read and write" };
    { golden_name = "origin response fixed bytes";
      golden_expectation = origin_response_bytes };
    { golden_name = "socks greeting no-auth";
      golden_expectation = "[5;1;0] then reply [5;0]" };
    { golden_name = "capability sid test literal";
      golden_expectation = capability_sid_literal } ]

let stable_ingress_golden_count = List.length stable_ingress_goldens

let goldens_unique goldens =
  let names = List.map (fun g -> g.golden_name) goldens in
  route_sids_distinct names

(* ---- 11. differential scan registry extension 280-319 ---- *)

type scan_entry = {
  scan_id : int;
  scan_surface : string;
  scan_upstream : string;
  scan_module : string;
}

let scan_entry scan_id scan_surface scan_upstream scan_module =
  { scan_id; scan_surface; scan_upstream; scan_module }

let ingress_upstream = "network-proxy/tests/windows_stable_ingress.rs"
let ingress_module = "codex_windows_stable_ingress_goldens"
let service_module = "codex_windows_service_runtime_contract"

let differential_surfaces_stable_ingress =
  [ scan_entry 280 "stable ingress first proxy initial addrs"
      ingress_upstream ingress_module;
    scan_entry 281 "stable http addr kept second socks adopted"
      ingress_upstream ingress_module;
    scan_entry 282 "first proxy reports stable pair after second"
      ingress_upstream ingress_module;
    scan_entry 283 "route sid distinct per proxy and environment"
      ingress_upstream ingress_module;
    scan_entry 284 "prepare optional environment empty env map"
      ingress_upstream ingress_module;
    scan_entry 285 "recording decider denial reason and poison recovery"
      ingress_upstream ingress_module;
    scan_entry 286 "recorded requests exact protocol order assertion"
      ingress_upstream ingress_module;
    scan_entry 287 "first environment child http only policy"
      ingress_upstream ingress_module;
    scan_entry 288 "second environment child http and socks policy"
      ingress_upstream ingress_module;
    scan_entry 289 "default route children cross denied hosts"
      ingress_upstream ingress_module;
    scan_entry 290 "shutdown revokes only owner routes"
      ingress_upstream ingress_module;
    scan_entry 291 "third proxy reuses stable addrs after drop"
      ingress_upstream ingress_module;
    scan_entry 292 "drop handle clears restricting sid"
      ingress_upstream ingress_module;
    scan_entry 293 "child mode env missing route http only policy"
      ingress_upstream ingress_module;
    scan_entry 294 "child env insert order and required env parse"
      ingress_upstream ingress_module;
    scan_entry 295 "restricted token capability then route sid order"
      ingress_upstream ingress_module;
    scan_entry 296 "child spawn argv exact test nocapture single thread"
      ingress_upstream ingress_module;
    scan_entry 297 "child wait timeout terminate exit wording"
      ingress_upstream ingress_module;
    scan_entry 298 "http status request bytes and status parse"
      ingress_upstream ingress_module;
    scan_entry 299 "socks greeting request reply bound address shapes"
      ingress_upstream ingress_module;
    scan_entry 300 "origin fixed response and abort order"
      ingress_upstream ingress_module;
    scan_entry 301 "windows service dispatcher init and table shape"
      "windows-sandbox-service/src/service.rs" service_module;
    scan_entry 302 "windows service main stop reason selection"
      "windows-sandbox-service/src/service.rs" service_module;
    scan_entry 303 "windows service dacl sddl hardening order"
      "windows-sandbox-service/src/service.rs" service_module;
    scan_entry 304 "windows service control handler stop interrogate session"
      "windows-sandbox-service/src/service.rs" service_module;
    scan_entry 305 "windows service status report pending running fields"
      "windows-sandbox-service/src/service.rs" service_module;
    scan_entry 306 "windows service event log ids truncation control chars"
      "windows-sandbox-service/src/service.rs" service_module;
    scan_entry 307 "windows service fatal hresult chain selection"
      "windows-sandbox-service/src/service.rs" service_module;
    scan_entry 308 "provisioning ipc run loop refresh accept dispatch order"
      "windows-sandbox-service/src/ipc.rs" service_module;
    scan_entry 309 "provisioning ipc accept disconnected reset wording"
      "windows-sandbox-service/src/ipc.rs" service_module;
    scan_entry 310 "provisioning ipc wake retry until stopped"
      "windows-sandbox-service/src/ipc.rs" service_module;
    scan_entry 311 "provisioning pipe security descriptor sddl"
      "windows-sandbox-service/src/ipc.rs" service_module;
    scan_entry 312 "provisioning request frame size idle timeout validation"
      "windows-sandbox-service/src/ipc.rs" service_module;
    scan_entry 313 "provisioning response error truncation 512 bytes"
      "windows-sandbox-service/src/ipc.rs" service_module;
    scan_entry 314 "policy rejection diagnostic stage detail redaction"
      "windows-sandbox-service/src/ipc.rs" service_module;
    scan_entry 315 "windows token prepare three branches session store"
      "sandboxing/src/windows.rs" service_module;
    scan_entry 316 "windows overrides unelevated deny read refusal wording"
      "sandboxing/src/windows.rs" service_module;
    scan_entry 317 "managed proxy routing dedicated versus shared ingress"
      "sandboxing/src/windows.rs" service_module;
    scan_entry 318 "spawn process windows arm order and tty finish"
      "sandboxing/src/spawn.rs" service_module;
    scan_entry 319 "filename naming scan resident semantic names"
      "occx/lib/sandbox/COVERAGE.md" ingress_module ]

let differential_stable_ingress_count =
  List.length differential_surfaces_stable_ingress

let differential_stable_ingress_ids_unique =
  route_sids_distinct
    (List.map
       (fun e -> string_of_int e.scan_id)
       differential_surfaces_stable_ingress)

let differential_stable_ingress_nonempty =
  List.for_all
    (fun e ->
      e.scan_surface <> "" && e.scan_upstream <> ""
      && e.scan_module <> "")
    differential_surfaces_stable_ingress

(* Resident filename-naming scan (entry 319, re-checked every
   round): no round/serial/index suffix and no non-semantic
   suffix (tail, longtail, extra, edges, corners, live, misc,
   deep, part, v-number, r-number); every filename is a true
   semantic class/module name. *)
let filename_has_non_semantic_suffix name =
  let base =
    if ends_with ~suffix:".ml" name then
      String.sub name 0 (String.length name - 3)
    else name
  in
  let bad_suffixes =
    [ "_tail"; "_longtail"; "_extra"; "_edges"; "_corners"; "_live";
      "_misc"; "_deep"; "_part" ]
  in
  List.exists (fun suffix -> ends_with ~suffix base) bad_suffixes
  || (let n = String.length base in
      n >= 3
      && (base.[n - 2] = 'r' || base.[n - 2] = 'v')
      && base.[n - 3] = '_'
      && base.[n - 1] >= '0' && base.[n - 1] <= '9')

let sandbox_module_filenames =
  [ "codex_approval"; "codex_bwrap"; "codex_credential_broker_policy";
    "codex_daemon_remote_spawn"; "codex_dangerous_command";
    "codex_differential_goldens"; "codex_domain_matcher";
    "codex_embedded_assets"; "codex_execpolicy";
    "codex_execpolicy_check_migration";
    "codex_guardian_context_preparation"; "codex_guardian_review";
    "codex_guardian_session"; "codex_guardian_transcript";
    "codex_helper_stage_order"; "codex_linux_helper_mounts";
    "codex_linux_managed_proxy_routing"; "codex_linux_sandbox";
    "codex_local_process"; "codex_managed_tcp_stack";
    "codex_mount_planner"; "codex_mount_projection_policy";
    "codex_network_proxy"; "codex_network_proxy_request_policy";
    "codex_permission_profile"; "codex_platform_effect_plans";
    "codex_platform_exec"; "codex_platform_host";
    "codex_platform_spawn"; "codex_platform_spawn_pipeline";
    "codex_policy_proxy_test_fixtures"; "codex_proxy_attribution";
    "codex_proxy_upstream_policy"; "codex_pty_spawn_helper";
    "codex_sandbox_effect_interpreter";
    "codex_sandbox_golden_expectations"; "codex_sandbox_integrity";
    "codex_sandbox_launch"; "codex_sandbox_manager";
    "codex_sandbox_policy"; "codex_sandbox_selftest";
    "codex_sandbox_summary_debug_service"; "codex_seatbelt_windows";
    "codex_seccomp"; "codex_seccomp_domain_policy";
    "codex_session_spawn"; "codex_shell_lowering";
    "codex_shell_snapshot"; "codex_spawn_exec";
    "codex_starlark_value_semantics"; "codex_synthetic_registry";
    "codex_test_function_registry";
    "codex_windows_sandbox_service_lifecycle";
    "codex_windows_stable_ingress_goldens";
    "codex_windows_service_runtime_contract";
    "codex_windows_unified_exec_shell" ]

let filename_naming_scan_hold =
  List.for_all
    (fun name -> not (filename_has_non_semantic_suffix name))
    sandbox_module_filenames

(* ---- 12. pure hold checks (compile-checked) ---- *)

let windows_stable_ingress_hold =
  differential_stable_ingress_count = 40
  && differential_stable_ingress_ids_unique
  && differential_stable_ingress_nonempty
  && filename_naming_scan_hold
  && List.length sandbox_module_filenames = 56
  && stable_ingress_golden_count = 45
  && goldens_unique stable_ingress_goldens
  && child_timeout_ms = 30_000
  && stream_timeout_secs = 5
  && child_mode_of_policy ~has_policy:false ~expect_socks:true
     = Child_missing_route
  && child_mode_of_policy ~has_policy:true ~expect_socks:false
     = Child_http_only
  && child_mode_of_policy ~has_policy:true ~expect_socks:true
     = Child_policy
  && read_http_status "HTTP/1.1 200 OK" = Ok 200
  && read_http_status "" = Error Http_eof_before_status_line
  && socks_request_bytes ~host:"127.0.0.1" ~origin_port:8080
     = Ok [ 5; 1; 0; 1; 127; 0; 0; 1; 31; 144 ]
  && socks_reply_decision [ 5; 2; 0; 1 ] = Ok (Socks_denied 2)
  && socks_bound_consume_len ~atyp:4 ~domain_len:0 = Ok 18
  && stable_addrs
       ~initial:({ addr_host = "127.0.0.1"; addr_port = 1000 },
                 { addr_host = "127.0.0.1"; addr_port = 1001 })
       ~second_requested:({ addr_host = "127.0.0.1"; addr_port = 2000 },
                          { addr_host = "127.0.0.1"; addr_port = 2001 })
     = ({ addr_host = "127.0.0.1"; addr_port = 1000 },
        { addr_host = "127.0.0.1"; addr_port = 2001 })
  && probe_after_shutdown ~owner_shutdown:true ~owner_dropped:false
     = Route_missing
  && contains_substring (http_request_bytes ~authority:"localhost:9")
       "Host: localhost:9"
  && starts_with ~prefix:"HTTP/1.1 200" origin_response_bytes
