(* Proxy request-lifecycle / system-DNS / authorization-path /
   Windows ingress-attribution boundary semantics, completeness
   deepening round 83 (sandbox line).

   Upstream: network-proxy/src/request_cancellation.rs,
   request_disconnect.rs, system_dns.rs, authorization_path.rs,
   windows_proxy_ingress.rs and windows_tcp_attribution.rs at
   52baeae.  Earlier rounds transcribed these into
   Codex_proxy_connection_lifecycle_boundary_semantics,
   Codex_network_proxy_request_policy,
   Codex_proxy_upstream_connector_semantics,
   Codex_network_proxy_residual_semantics,
   Codex_proxy_upstream_policy and
   Codex_live_platform_executable_semantics; this round
   re-embodies the boundary algebra under upstream names,
   cross-checking the production copies.  No socket is opened,
   no DNS lookup runs and no Windows API is called.
   platform_verified = false.

   52 bodies: request_cancellation 6, request_disconnect 6,
   system_dns 8, authorization_path 6, windows_proxy_ingress
   14, windows_tcp_attribution 12.

   Production fail-open deviations fixed this round:
   (1) random_restricting_sid (residual) and
   restricting_sid_shape (upstream-policy) rendered u32 SID
   components with %d unmasked, so a signed 32-bit pattern
   produced "S-1-5-21--1-..." which can never match the token
   SID string ConvertSidToStringSidW returns; components are
   masked to 32 bits and render unsigned.
   (2) The residual windows ingress had no route/ingress drop
   at all, so a dropped WindowsProxyRoute stayed registered
   and kept authorizing its SID; drop_windows_route now
   unregisters only on services identity (Arc::ptr_eq) and
   drop_windows_ingress aborts both listener tasks.
   (3) tcp_owner_table_length_admissible (upstream-policy)
   had no overflow arm: a negative row_count read as a short
   admissible table and a huge count wrapped the extent;
   negative/non-positive-row-size/overflowing counts now
   report the upstream overflow wording.
   (4) aligned_buffer (live-platform) accepted a negative
   byte_len as an empty Ok buffer where upstream's usize
   length can only be the empty-length InvalidData; <= 0
   now errors.

   Upstream allowances kept exactly, never tightened: an
   empty path segment and a "..." segment are safe for
   authorization, "%2e%2efoo" and ".%2Egithub" are safe, a
   completed policy request publishes no disconnect, the
   first cancellation reason and first disconnect elapsed
   win, an empty DNS answer is Ok, the Windows lookup name
   for "" is ".", duplicate restricting SIDs matching one
   route are still multiple-route denial, and recording a
   cancellation reason never authorizes access.  Registered
   subset: rama/tokio timing, OS resolver answers, peer
   credentials, TCP owner table contents and token contents
   enter as host inputs.  ococ overlap registered only: ococ
   has no network-proxy request lifecycle or Windows ingress
   code to reuse. *)

let platform_verified = false

module L = Codex_proxy_connection_lifecycle_boundary_semantics
module Req = Codex_network_proxy_request_policy
module Up = Codex_proxy_upstream_connector_semantics
module R = Codex_network_proxy_residual_semantics
module P = Codex_proxy_upstream_policy
module Live = Codex_live_platform_executable_semantics

(* ---- request_cancellation.rs (6 bodies) ---- *)

type cancellation_reason =
  | Process_finished
  | Process_cancelled
  | Connection_closed
  | Timed_out

let cancellation_reason_name = function
  | Process_finished -> "ProcessFinished"
  | Process_cancelled -> "ProcessCancelled"
  | Connection_closed -> "ConnectionClosed"
  | Timed_out -> "TimedOut"

(* Shared OnceLock cell: clones observe the same recording. *)
type request_cancellation = {
  mutable recorded : cancellation_reason option;
}

let cancellation_default () = { recorded = None }
let cancellation_clone cell = cell
let cancellation_reason cell = cell.recorded

(* First known reason wins; cleanup cannot replace it. *)
let cancellation_record cell reason =
  match cell.recorded with
  | None -> cell.recorded <- Some reason
  | Some _ -> ()

(* Recording is metadata only; it never authorizes access. *)
let cancellation_authorizes _cell = false

(* ---- request_disconnect.rs (6 bodies) ---- *)

type request_disconnect = { mutable elapsed_ms : int option }

let disconnect_default () = { elapsed_ms = None }
let disconnect_clone cell = cell
let disconnect_elapsed cell = cell.elapsed_ms

(* HttpRequestGuard::drop: publish elapsed (a Duration, never
   negative), first write wins. *)
let disconnect_guard_drop cell elapsed_ms =
  match cell.elapsed_ms with
  | None -> cell.elapsed_ms <- Some (max 0 elapsed_ms)
  | Some _ -> ()

(* track_http_request: completion disarms the guard and
   publishes nothing; abandonment publishes before the policy
   future's cleanup can finish the owning tool call. *)
let track_http_request cell ~outcome =
  match outcome with
  | `Completed result -> result
  | `Abandoned elapsed_ms ->
      disconnect_guard_drop cell elapsed_ms;
      elapsed_ms

let disconnect_publish_order =
  [ "guard drop publishes elapsed"; "policy future cleanup";
    "tool call may finish" ]

(* ---- system_dns.rs (8 bodies) ---- *)

type resolved_addr = Resolved_v4 of string | Resolved_v6 of string

(* Family filters preserve resolver order; the other family
   is dropped, never substituted. *)
let system_dns_ipv4_filter addrs =
  List.filter_map
    (function Resolved_v4 ip -> Some ip | Resolved_v6 _ -> None)
    addrs

let system_dns_ipv6_filter addrs =
  List.filter_map
    (function Resolved_v6 ip -> Some ip | Resolved_v4 _ -> None)
    addrs

(* TXT is Unsupported, never rerouted to a resolver with
   different DNS routing. *)
let system_dns_txt_lookup _domain =
  Error
    ( "Unsupported",
      "the system address resolver does not support TXT lookups" )

(* Windows lookup names are absolute so a search suffix cannot
   turn an allowed short name into a denied host after policy
   checked it; macOS passes the name verbatim (split DNS). *)
let lookup_name_windows domain =
  let rec strip s =
    if s <> "" && s.[String.length s - 1] = '.' then
      strip (String.sub s 0 (String.length s - 1))
    else s
  in
  strip domain ^ "."

let lookup_name_macos domain = domain

(* lookup_host errors propagate; an empty answer is Ok. *)
let system_dns_lookup ~lookup ~want_v4 domain =
  match lookup domain with
  | Error err -> Error err
  | Ok addrs ->
      Ok
        (if want_v4 then system_dns_ipv4_filter addrs
         else system_dns_ipv6_filter addrs)

(* ---- authorization_path.rs (6 bodies) ---- *)

let decode_hex_digit c =
  if c >= '0' && c <= '9' then Some (Char.code c - Char.code '0')
  else if c >= 'a' && c <= 'f' then
    Some (Char.code c - Char.code 'a' + 10)
  else if c >= 'A' && c <= 'F' then
    Some (Char.code c - Char.code 'A' + 10)
  else None

(* A segment is unsafe when it carries a raw backslash or
   semicolon, a malformed percent escape, an encoded
   % / \ ;, or decodes to exactly one or two dots with
   nothing else. *)
let is_safe_segment_for_authorization segment =
  let n = String.length segment in
  let rec go index decoded_dots has_non_dot =
    if index >= n then
      has_non_dot || (decoded_dots <> 1 && decoded_dots <> 2)
    else
      match segment.[index] with
      | '.' -> go (index + 1) (decoded_dots + 1) has_non_dot
      | '\\' | ';' -> false
      | '%' -> (
          if index + 2 >= n then false
          else
            match
              ( decode_hex_digit segment.[index + 1],
                decode_hex_digit segment.[index + 2] )
            with
            | Some high, Some low -> (
                match Char.chr ((high lsl 4) lor low) with
                | '%' | '/' | '\\' | ';' -> false
                | '.' -> go (index + 3) (decoded_dots + 1) has_non_dot
                | _ -> go (index + 3) decoded_dots true)
            | _ -> false)
      | _ -> go (index + 1) decoded_dots true
  in
  go 0 0 false

let is_safe_for_authorization path =
  List.for_all is_safe_segment_for_authorization
    (String.split_on_char '/' path)

(* ---- windows_proxy_ingress.rs (14 bodies) ---- *)

type proxy_protocol = Http_protocol | Socks_protocol

(* IngressDispatcher::serve order: local addr, peer addr,
   restricting SIDs, registered route, protocol service. *)
let dispatcher_serve_order =
  [ "local_addr"; "peer_addr"; "restricting_sids_for_tcp_connection";
    "registered_route_for_sids"; "protocol service serve" ]

let dispatcher_service ~protocol ~http_service ~socks_service =
  match protocol with
  | Http_protocol -> Ok http_service
  | Socks_protocol -> (
      match socks_service with
      | Some service -> Ok service
      | None ->
          Error
            ( "PermissionDenied",
              "network proxy route does not enable SOCKS5" ))

(* registered_route_for_sids: zero matches and multiple
   matches are both PermissionDenied; duplicate SIDs naming
   the same route still count as multiple. *)
let registered_route_for_sids routes restricting_sids =
  let matching =
    List.filter_map
      (fun sid -> List.assoc_opt sid routes)
      restricting_sids
  in
  match matching with
  | [] ->
      Error
        ( "PermissionDenied",
          "proxy client token has no registered network proxy \
           route SID" )
  | [ route ] -> Ok route
  | _ ->
      Error
        ( "PermissionDenied",
          "proxy client token has multiple registered network \
           proxy route SIDs" )

let random_restricting_sid a b c d =
  let u32 value = value land 0xffffffff in
  Printf.sprintf "S-1-5-21-%d-%d-%d-%d" (u32 a) (u32 b) (u32 c)
    (u32 d)

(* shared(): clamp both addrs to managed loopback first, reuse
   a running shared ingress (ensuring SOCKS when requested),
   otherwise reserve listeners, convert, spawn HTTP then
   SOCKS, and only then publish the shared slot. *)
let shared_ingress_decision ~existing_running ~reserve_socks =
  match existing_running with
  | Some true ->
      if reserve_socks then `Reuse_ensure_socks else `Reuse
  | Some false | None -> `Reserve_fresh

let shared_ingress_contexts =
  [ "reserve shared managed Windows proxy ingress";
    "convert shared HTTP ingress listener";
    "convert shared SOCKS5 ingress listener";
    "start shared managed Windows proxy ingress" ]

(* is_running: HTTP task alive and SOCKS absent or alive. *)
let ingress_is_running ~http_finished ~socks_finished =
  (not http_finished)
  &&
  match socks_finished with
  | None -> true
  | Some finished -> not finished

(* active_socks_addr only while the SOCKS task runs. *)
let active_socks_addr ~socks_addr ~socks_finished =
  match socks_finished with
  | Some false -> Some socks_addr
  | Some true | None -> None

(* ensure_socks_listener: running task left alone, finished
   task is an error, absent task reserves/converts/spawns
   before publishing addr+task. *)
let ensure_socks_decision ~socks_finished =
  match socks_finished with
  | Some false -> Ok `Already_running
  | Some true ->
      Error "shared managed Windows SOCKS5 ingress stopped"
  | None -> Ok `Reserve_convert_spawn_publish

let ensure_socks_contexts =
  [ "reserve shared managed Windows SOCKS5 ingress";
    "read shared managed Windows SOCKS5 ingress address";
    "convert shared SOCKS5 ingress listener" ]

(* register_route regenerates the SID on collision. *)
let register_route_sid ~taken ~candidates =
  List.find_opt (fun sid -> not (List.mem sid taken)) candidates

(* Route drop unregisters only its own services identity;
   ingress drop aborts HTTP and SOCKS tasks. *)
let route_drop_decision ~registered_services ~own_services =
  match registered_services with
  | Some services when services == own_services -> `Remove
  | _ -> `Keep

let ingress_drop_actions ~has_socks_task =
  [ "abort http_task" ]
  @ (if has_socks_task then [ "abort socks_task" ] else [])

let run_listener_log ~protocol ~addr =
  Printf.sprintf
    "shared managed Windows %s proxy ingress listening on %s"
    protocol addr

(* ---- windows_tcp_attribution.rs (12 bodies) ---- *)

(* IPv4 only; anything else is Unsupported before any table
   query. *)
let attribution_family_gate ~local_is_v4 ~peer_is_v4 =
  if local_is_v4 && peer_is_v4 then Ok ()
  else
    Error
      ( "Unsupported",
        "Windows proxy connection attribution currently supports \
         IPv4 only" )

(* owning_process_id: size query must answer
   ERROR_INSUFFICIENT_BUFFER; the read retries while the
   table grows, other codes are win32 errors with context. *)
let tcp_table_size_decision ~result_is_insufficient_buffer =
  if result_is_insufficient_buffer then Ok `Allocate_and_read
  else Error "query IPv4 TCP owner table size"

let tcp_table_read_decision = function
  | `No_error -> Ok `Parse_rows
  | `Insufficient_buffer -> Ok `Retry_grown
  | `Other -> Error "read IPv4 TCP owner table"

(* parse_tcp_owner_rows / parse_token_groups guard shape:
   invalid length, checked-extent overflow, truncated. *)
let table_extent_decision ~byte_len ~buffer_len ~offset ~count
    ~entry_size ~invalid ~overflow ~truncated =
  if byte_len > buffer_len || byte_len < offset then
    Error ("InvalidData", invalid)
  else if
    count < 0 || entry_size <= 0
    || count > (max_int - offset) / entry_size
  then Error ("InvalidData", overflow)
  else if offset + (count * entry_size) > byte_len then
    Error ("InvalidData", truncated)
  else Ok count

let parse_tcp_owner_rows_decision ~byte_len ~buffer_len ~row_count =
  table_extent_decision ~byte_len ~buffer_len ~offset:4
    ~count:row_count ~entry_size:24
    ~invalid:"invalid IPv4 TCP owner table length"
    ~overflow:"IPv4 TCP owner table length overflow"
    ~truncated:"truncated IPv4 TCP owner table"

let parse_token_groups_decision ~byte_len ~buffer_len ~group_count =
  table_extent_decision ~byte_len ~buffer_len ~offset:8
    ~count:group_count ~entry_size:16
    ~invalid:"invalid restricting SID buffer length"
    ~overflow:"restricting SID buffer length overflow"
    ~truncated:"truncated restricting SID buffer"

(* client_row_matches: the owner-table row is the client
   socket, the exact reverse of the accepted four-tuple. *)
let ipv4_addr_matches table_addr (a, b, c, d) =
  table_addr land 0xff = a
  && (table_addr lsr 8) land 0xff = b
  && (table_addr lsr 16) land 0xff = c
  && (table_addr lsr 24) land 0xff = d

let tcp_port table_port =
  let p = table_port land 0xffff in
  ((p land 0xff) lsl 8) lor (p lsr 8)

type tcp_owner_row = {
  row_local_addr : int;
  row_local_port : int;
  row_remote_addr : int;
  row_remote_port : int;
  row_owning_pid : int;
}

let client_row_matches row ~accepted_local ~accepted_peer =
  let local_ip, local_port = accepted_local in
  let peer_ip, peer_port = accepted_peer in
  ipv4_addr_matches row.row_local_addr peer_ip
  && tcp_port row.row_local_port = peer_port
  && ipv4_addr_matches row.row_remote_addr local_ip
  && tcp_port row.row_remote_port = local_port

(* Exactly one matching row: absent is NotFound, multiple is
   InvalidData, even when the PIDs agree. *)
let unique_client_process_id rows ~accepted_local ~accepted_peer =
  let matching =
    List.filter
      (fun row ->
        client_row_matches row ~accepted_local ~accepted_peer)
      rows
  in
  match matching with
  | [] ->
      Error
        ( "NotFound",
          "accepted connection is absent from the IPv4 TCP owner \
           table" )
  | [ row ] -> Ok row.row_owning_pid
  | _ ->
      Error
        ( "InvalidData",
          "accepted connection has multiple IPv4 TCP owner rows" )

(* restricting_sids_for_process order and contexts. *)
let restricting_sids_contexts =
  [ "open proxy client process";
    "open proxy client process token";
    "query proxy client restricting SID buffer size";
    "read proxy client restricting SIDs";
    "convert proxy client restricting SID to string" ]

(* The token query size probe must fail with
   ERROR_INSUFFICIENT_BUFFER; success or another error is a
   last_error. *)
let token_query_size_decision ~queried_ok ~insufficient_buffer =
  if (not queried_ok) && insufficient_buffer then
    Ok `Allocate_and_read
  else Error "query proxy client restricting SID buffer size"

(* aligned_buffer: empty (or negative, in this model) length
   is InvalidData; otherwise zeroed usize words cover it. *)
let aligned_buffer_words byte_len =
  if byte_len <= 0 then
    Error
      ( "InvalidData", "Windows API returned an empty buffer length" )
  else Ok ((byte_len + 7) / 8)

(* owned_handle: null is last_os_error with the operation as
   context; win32_error/last_error render "operation: error"
   keeping the OS error kind. *)
let owned_handle_decision ~is_null ~operation =
  if is_null then Error operation else Ok ()

let win32_error_render ~operation ~error =
  Printf.sprintf "%s: %s" operation error

(* ---- negative / constraint probes (52) ---- *)

type probe = { probe_name : string; probe_passed : bool }

let sample_row pid =
  { row_local_addr = 0x0100007f;
    row_local_port = 0x901f;
    row_remote_addr = 0x0100007f;
    row_remote_port = 0x401f;
    row_owning_pid = pid }

let negative_probes =
  let cell = cancellation_default () in
  cancellation_record cell Timed_out;
  cancellation_record cell Process_finished;
  let dcell = disconnect_default () in
  ignore (track_http_request dcell ~outcome:(`Completed 42));
  let dcell2 = disconnect_default () in
  ignore (track_http_request dcell2 ~outcome:(`Abandoned 7));
  disconnect_guard_drop dcell2 99;
  let ingress =
    { R.ingress_http_addr = { R.ip = "127.0.0.1"; R.port = 3128 };
      R.ingress_socks_addr = { R.ip = "127.0.0.1"; R.port = 8081 };
      R.ingress_http_task_finished = false;
      R.ingress_socks_task_finished = Some false;
      R.ingress_routes = [] }
  in
  let counter = ref 0 in
  let route =
    R.register_route
      ~random_u32:(fun () ->
        incr counter;
        if !counter <= 4 then -1 else !counter)
      ingress "http" None
  in
  let sid_after_register = route.R.windows_route_sid in
  R.drop_windows_route route;
  let routes_after_drop = ingress.R.ingress_routes in
  [ { probe_name = "cancellation-first-reason-wins";
      probe_passed =
        cancellation_reason cell = Some Timed_out
        && cancellation_reason_name Timed_out = "TimedOut" };
    { probe_name = "cancellation-default-empty";
      probe_passed =
        cancellation_reason (cancellation_default ()) = None };
    { probe_name = "cancellation-clone-shares-cell";
      probe_passed =
        let c = cancellation_default () in
        cancellation_record (cancellation_clone c) Connection_closed;
        cancellation_reason c = Some Connection_closed };
    { probe_name = "cancellation-never-authorizes";
      probe_passed = not (cancellation_authorizes cell) };
    { probe_name = "cancellation-production-copy-agrees";
      probe_passed =
        let c = L.request_cancellation_default () in
        L.request_cancellation_record c L.Process_cancelled;
        L.request_cancellation_record c L.Timed_out;
        L.request_cancellation_reason c = Some L.Process_cancelled };
    { probe_name = "disconnect-completed-publishes-nothing";
      probe_passed = disconnect_elapsed dcell = None };
    { probe_name = "disconnect-abandoned-publishes-first";
      probe_passed = disconnect_elapsed dcell2 = Some 7 };
    { probe_name = "disconnect-negative-clamps-zero";
      probe_passed =
        let c = disconnect_default () in
        disconnect_guard_drop c (-5);
        disconnect_elapsed c = Some 0 };
    { probe_name = "disconnect-publish-before-cleanup";
      probe_passed =
        List.hd disconnect_publish_order
        = "guard drop publishes elapsed" };
    { probe_name = "disconnect-production-copy-agrees";
      probe_passed =
        let c = Req.make_request_disconnect () in
        Req.publish_disconnect c 10;
        Req.publish_disconnect c 20;
        c.Req.elapsed_ms = Some 10
        && Req.track_http_request_outcome ~completed:true
           = `No_disconnect };
    { probe_name = "disconnect-clone-shares-cell";
      probe_passed =
        let c = disconnect_default () in
        disconnect_guard_drop (disconnect_clone c) 3;
        disconnect_elapsed c = Some 3 };
    { probe_name = "dns-ipv4-filter-drops-v6";
      probe_passed =
        system_dns_ipv4_filter
          [ Resolved_v4 "127.0.0.1"; Resolved_v6 "::1";
            Resolved_v4 "127.0.0.2" ]
        = [ "127.0.0.1"; "127.0.0.2" ]
        && L.system_dns_ipv4_lookup
             [ L.Resolved_v4 "127.0.0.1"; L.Resolved_v6 "::1" ]
           = [ "127.0.0.1" ] };
    { probe_name = "dns-ipv6-filter-drops-v4";
      probe_passed =
        system_dns_ipv6_filter
          [ Resolved_v4 "127.0.0.1"; Resolved_v6 "::1" ]
        = [ "::1" ] };
    { probe_name = "dns-txt-unsupported-never-rerouted";
      probe_passed =
        system_dns_txt_lookup "example.com"
        = Error
            ( "Unsupported",
              "the system address resolver does not support TXT \
               lookups" )
        && L.system_dns_txt_lookup ()
           = Error
               ( "Unsupported",
                 "the system address resolver does not support TXT \
                  lookups" ) };
    { probe_name = "dns-windows-lookup-absolute";
      probe_passed =
        lookup_name_windows "blocked" = "blocked."
        && lookup_name_windows "blocked.example.com."
           = "blocked.example.com."
        && lookup_name_windows "blocked..." = "blocked."
        && lookup_name_windows "" = "."
        && Req.system_dns_lookup_name ~windows:true "host.."
           = "host." };
    { probe_name = "dns-macos-lookup-verbatim";
      probe_passed =
        lookup_name_macos "blocked" = "blocked"
        && Req.system_dns_lookup_name ~windows:false "blocked"
           = "blocked"
        && Up.lookup_name Up.Macos_dns "blocked" = "blocked" };
    { probe_name = "dns-lookup-error-propagates";
      probe_passed =
        system_dns_lookup
          ~lookup:(fun _ -> Error "nxdomain")
          ~want_v4:true "example.com"
        = Error "nxdomain" };
    { probe_name = "dns-empty-answer-ok";
      probe_passed =
        system_dns_lookup
          ~lookup:(fun _ -> Ok [ Resolved_v6 "::1" ])
          ~want_v4:true "example.com"
        = Ok [] };
    { probe_name = "dns-order-preserved";
      probe_passed =
        system_dns_ipv6_filter
          [ Resolved_v6 "::2"; Resolved_v4 "127.0.0.1";
            Resolved_v6 "::1" ]
        = [ "::2"; "::1" ] };
    { probe_name = "authpath-plain-and-odd-allowed";
      probe_passed =
        List.for_all is_safe_for_authorization
          [ "/openai/openai"; "/openai/openai/a..b";
            "/openai/openai/%20space";
            "/openai/openai/contents/%2Egitignore";
            "/openai/openai/contents/.%2Egithub";
            "/openai/openai/%2e%2efoo"; "/openai/openai/%2e%2e%2e";
            "/a//b"; "/a/.../b"; "" ]
        && List.for_all Req.is_safe_for_authorization
             [ "/a//b"; "/a/.../b" ] };
    { probe_name = "authpath-dot-segments-rejected";
      probe_passed =
        List.for_all
          (fun p -> not (is_safe_for_authorization p))
          [ "/openai/../codex"; "/openai/./issues"; "/.";
            "/%2e"; "/.%2e/a" ] };
    { probe_name = "authpath-encoded-separators-rejected";
      probe_passed =
        List.for_all
          (fun p -> not (is_safe_for_authorization p))
          [ "/a%2fb"; "/a%5cb"; "/a%252e%252e/b"; "/a%3bb";
            "/a%3Bb" ]
        && not (Up.is_safe_for_authorization "/a%2fb") };
    { probe_name = "authpath-raw-backslash-semicolon-rejected";
      probe_passed =
        not (is_safe_for_authorization "/a\\..\\b")
        && not (is_safe_for_authorization "/a;parameter")
        && not (L.is_safe_for_authorization "/a;b") };
    { probe_name = "authpath-malformed-percent-rejected";
      probe_passed =
        List.for_all
          (fun p -> not (is_safe_for_authorization p))
          [ "/a%"; "/a%2"; "/a%zz"; "/a%2g" ] };
    { probe_name = "authpath-hex-digit-table";
      probe_passed =
        decode_hex_digit '9' = Some 9
        && decode_hex_digit 'f' = Some 15
        && decode_hex_digit 'F' = Some 15
        && decode_hex_digit 'g' = None
        && decode_hex_digit '/' = None };
    { probe_name = "ingress-dispatcher-order";
      probe_passed =
        dispatcher_serve_order
        = [ "local_addr"; "peer_addr";
            "restricting_sids_for_tcp_connection";
            "registered_route_for_sids"; "protocol service serve" ] };
    { probe_name = "ingress-socks-missing-permission-denied";
      probe_passed =
        dispatcher_service ~protocol:Socks_protocol
          ~http_service:"http" ~socks_service:None
        = Error
            ( "PermissionDenied",
              "network proxy route does not enable SOCKS5" )
        && dispatcher_service ~protocol:Http_protocol
             ~http_service:"http" ~socks_service:None
           = Ok "http" };
    { probe_name = "ingress-route-none-denied";
      probe_passed =
        (match
           registered_route_for_sids [ ("S-1", "r") ] [ "S-2" ]
         with
         | Error ("PermissionDenied", _) -> true
         | _ -> false)
        && (match P.registered_route_for_sids [ ("S-1", "r") ]
                  [ "S-2" ]
            with
            | Error _ -> true
            | Ok _ -> false) };
    { probe_name = "ingress-route-multiple-denied";
      probe_passed =
        (match
           registered_route_for_sids
             [ ("S-1", "a"); ("S-2", "b") ]
             [ "S-1"; "S-2" ]
         with
         | Error ("PermissionDenied", _) -> true
         | _ -> false)
        && (match
              registered_route_for_sids [ ("S-1", "a") ]
                [ "S-1"; "S-1" ]
            with
            | Error ("PermissionDenied", _) -> true
            | _ -> false) };
    { probe_name = "ingress-random-sid-unsigned";
      probe_passed =
        random_restricting_sid (-1) 0 21 4294967295
        = "S-1-5-21-4294967295-0-21-4294967295"
        && P.restricting_sid_shape (-1) 0 0 0
           = "S-1-5-21-4294967295-0-0-0"
        && sid_after_register
           = "S-1-5-21-4294967295-4294967295-4294967295-4294967295" };
    { probe_name = "ingress-shared-reuse-decision";
      probe_passed =
        shared_ingress_decision ~existing_running:(Some true)
          ~reserve_socks:true
        = `Reuse_ensure_socks
        && shared_ingress_decision ~existing_running:(Some true)
             ~reserve_socks:false
           = `Reuse
        && shared_ingress_decision ~existing_running:(Some false)
             ~reserve_socks:true
           = `Reserve_fresh
        && shared_ingress_decision ~existing_running:None
             ~reserve_socks:false
           = `Reserve_fresh };
    { probe_name = "ingress-shared-contexts";
      probe_passed =
        List.length shared_ingress_contexts = 4
        && List.hd shared_ingress_contexts
           = "reserve shared managed Windows proxy ingress" };
    { probe_name = "ingress-is-running-arms";
      probe_passed =
        ingress_is_running ~http_finished:false
          ~socks_finished:None
        && ingress_is_running ~http_finished:false
             ~socks_finished:(Some false)
        && not
             (ingress_is_running ~http_finished:true
                ~socks_finished:None)
        && not
             (ingress_is_running ~http_finished:false
                ~socks_finished:(Some true))
        && R.is_running ingress };
    { probe_name = "ingress-active-socks-addr-arms";
      probe_passed =
        active_socks_addr ~socks_addr:"127.0.0.1:8081"
          ~socks_finished:(Some false)
        = Some "127.0.0.1:8081"
        && active_socks_addr ~socks_addr:"127.0.0.1:8081"
             ~socks_finished:(Some true)
           = None
        && active_socks_addr ~socks_addr:"127.0.0.1:8081"
             ~socks_finished:None
           = None };
    { probe_name = "ingress-ensure-socks-arms";
      probe_passed =
        ensure_socks_decision ~socks_finished:(Some false)
        = Ok `Already_running
        && ensure_socks_decision ~socks_finished:(Some true)
           = Error "shared managed Windows SOCKS5 ingress stopped"
        && ensure_socks_decision ~socks_finished:None
           = Ok `Reserve_convert_spawn_publish
        && List.length ensure_socks_contexts = 3 };
    { probe_name = "ingress-register-sid-collision-regenerates";
      probe_passed =
        register_route_sid ~taken:[ "S-1"; "S-2" ]
          ~candidates:[ "S-1"; "S-2"; "S-3" ]
        = Some "S-3"
        && register_route_sid ~taken:[ "S-1" ] ~candidates:[ "S-1" ]
           = None };
    { probe_name = "ingress-route-drop-unregisters";
      probe_passed = routes_after_drop = [] };
    { probe_name = "ingress-route-drop-identity-guard";
      probe_passed =
        let own = ref "services" in
        route_drop_decision ~registered_services:(Some own)
          ~own_services:own
        = `Remove
        && route_drop_decision
             ~registered_services:(Some (ref "services"))
             ~own_services:own
           = `Keep
        && route_drop_decision ~registered_services:None
             ~own_services:own
           = `Keep };
    { probe_name = "ingress-drop-aborts-tasks";
      probe_passed =
        ingress_drop_actions ~has_socks_task:true
        = [ "abort http_task"; "abort socks_task" ]
        && ingress_drop_actions ~has_socks_task:false
           = [ "abort http_task" ]
        && run_listener_log ~protocol:"HTTP" ~addr:"127.0.0.1:3128"
           = "shared managed Windows HTTP proxy ingress listening \
              on 127.0.0.1:3128" };
    { probe_name = "attribution-ipv4-only-gate";
      probe_passed =
        attribution_family_gate ~local_is_v4:true ~peer_is_v4:true
        = Ok ()
        && (match
              attribution_family_gate ~local_is_v4:false
                ~peer_is_v4:true
            with
            | Error ("Unsupported", _) -> true
            | _ -> false) };
    { probe_name = "attribution-table-size-query";
      probe_passed =
        tcp_table_size_decision
          ~result_is_insufficient_buffer:true
        = Ok `Allocate_and_read
        && (match
              tcp_table_size_decision
                ~result_is_insufficient_buffer:false
            with
            | Error _ -> true
            | Ok _ -> false) };
    { probe_name = "attribution-table-read-retry";
      probe_passed =
        tcp_table_read_decision `No_error = Ok `Parse_rows
        && tcp_table_read_decision `Insufficient_buffer
           = Ok `Retry_grown
        && (match tcp_table_read_decision `Other with
            | Error _ -> true
            | Ok _ -> false) };
    { probe_name = "attribution-parse-rows-guards";
      probe_passed =
        parse_tcp_owner_rows_decision ~byte_len:28 ~buffer_len:28
          ~row_count:1
        = Ok 1
        && (match
              parse_tcp_owner_rows_decision ~byte_len:100
                ~buffer_len:28 ~row_count:1
            with
            | Error ("InvalidData", _) -> true
            | _ -> false)
        && (match
              parse_tcp_owner_rows_decision ~byte_len:28
                ~buffer_len:28 ~row_count:2
            with
            | Error
                ( "InvalidData",
                  "truncated IPv4 TCP owner table" ) ->
                true
            | _ -> false)
        && (match
              parse_tcp_owner_rows_decision ~byte_len:28
                ~buffer_len:28 ~row_count:(-1)
            with
            | Error
                ( "InvalidData",
                  "IPv4 TCP owner table length overflow" ) ->
                true
            | _ -> false) };
    { probe_name = "attribution-parse-token-groups-guards";
      probe_passed =
        parse_token_groups_decision ~byte_len:24 ~buffer_len:24
          ~group_count:1
        = Ok 1
        && (match
              parse_token_groups_decision ~byte_len:24
                ~buffer_len:24 ~group_count:max_int
            with
            | Error
                ( "InvalidData",
                  "restricting SID buffer length overflow" ) ->
                true
            | _ -> false)
        && (match
              Live.parse_token_groups (String.make 24 '\000') 24
            with
            | Ok [] -> true
            | _ -> false) };
    { probe_name = "attribution-client-row-reversed-tuple";
      probe_passed =
        let row = sample_row 42 in
        client_row_matches row
          ~accepted_local:((127, 0, 0, 1), 0x1f40)
          ~accepted_peer:((127, 0, 0, 1), 0x1f90)
        && not
             (client_row_matches row
                ~accepted_local:((127, 0, 0, 1), 0x1f90)
                ~accepted_peer:((127, 0, 0, 1), 0x1f40)) };
    { probe_name = "attribution-ipv4-addr-and-port-codec";
      probe_passed =
        ipv4_addr_matches 0x0100007f (127, 0, 0, 1)
        && not (ipv4_addr_matches 0x0100007f (127, 0, 0, 2))
        && tcp_port 0x901f = 0x1f90
        && Live.tcp_port 0x901f = 0x1f90
        && Live.ipv4_addr_matches 0x0100007f (127, 0, 0, 1) };
    { probe_name = "attribution-unique-pid-arms";
      probe_passed =
        let local = ((127, 0, 0, 1), 0x1f40) in
        let peer = ((127, 0, 0, 1), 0x1f90) in
        unique_client_process_id [ sample_row 42 ]
          ~accepted_local:local ~accepted_peer:peer
        = Ok 42
        && (match
              unique_client_process_id [] ~accepted_local:local
                ~accepted_peer:peer
            with
            | Error ("NotFound", _) -> true
            | _ -> false)
        && (match
              unique_client_process_id
                [ sample_row 42; sample_row 42 ]
                ~accepted_local:local ~accepted_peer:peer
            with
            | Error ("InvalidData", _) -> true
            | _ -> false) };
    { probe_name = "attribution-sids-contexts-order";
      probe_passed =
        restricting_sids_contexts
        = [ "open proxy client process";
            "open proxy client process token";
            "query proxy client restricting SID buffer size";
            "read proxy client restricting SIDs";
            "convert proxy client restricting SID to string" ] };
    { probe_name = "attribution-token-query-size-probe";
      probe_passed =
        token_query_size_decision ~queried_ok:false
          ~insufficient_buffer:true
        = Ok `Allocate_and_read
        && (match
              token_query_size_decision ~queried_ok:true
                ~insufficient_buffer:true
            with
            | Error _ -> true
            | Ok _ -> false)
        && (match
              token_query_size_decision ~queried_ok:false
                ~insufficient_buffer:false
            with
            | Error _ -> true
            | Ok _ -> false) };
    { probe_name = "attribution-aligned-buffer-arms";
      probe_passed =
        aligned_buffer_words 1 = Ok 1
        && aligned_buffer_words 9 = Ok 2
        && (match aligned_buffer_words 0 with
            | Error ("InvalidData", _) -> true
            | _ -> false)
        && (match aligned_buffer_words (-8) with
            | Error ("InvalidData", _) -> true
            | _ -> false)
        && (match Live.aligned_buffer (-8) with
            | Error _ -> true
            | Ok _ -> false) };
    { probe_name = "attribution-owned-handle-and-error-render";
      probe_passed =
        owned_handle_decision ~is_null:false
          ~operation:"open proxy client process"
        = Ok ()
        && owned_handle_decision ~is_null:true
             ~operation:"open proxy client process"
           = Error "open proxy client process"
        && win32_error_render
             ~operation:"read IPv4 TCP owner table" ~error:"denied"
           = "read IPv4 TCP owner table: denied"
        && (match
              P.tcp_owner_table_length_admissible ~byte_len:28
                ~buffer_len:28 ~rows_offset:4 ~row_count:(-1)
                ~row_size:24
            with
            | Error "IPv4 TCP owner table length overflow" -> true
            | _ -> false) };
    { probe_name = "platform-verified-false";
      probe_passed =
        not platform_verified && not L.platform_verified
        && not R.platform_verified } ]

let negative_probes_pass =
  List.for_all (fun probe -> probe.probe_passed) negative_probes

let deepened_bodies =
  List.map
    (fun name ->
      ("network-proxy/src/request_cancellation.rs", name))
    [ "NetworkRequestCancellationReason"; "reason"; "record";
      "first-reason-wins"; "clone shares cell";
      "record never authorizes" ]
  @ List.map
      (fun name ->
        ("network-proxy/src/request_disconnect.rs", name))
      [ "NetworkRequestDisconnect"; "elapsed";
        "track_http_request"; "HttpRequestGuard::drop";
        "completed disarms guard"; "publish before cleanup" ]
  @ List.map
      (fun name -> ("network-proxy/src/system_dns.rs", name))
      [ "SystemDnsResolver"; "ipv4_lookup"; "ipv6_lookup";
        "txt_lookup"; "lookup_name windows"; "lookup_name macos";
        "lookup error propagates"; "empty answer ok" ]
  @ List.map
      (fun name ->
        ("network-proxy/src/authorization_path.rs", name))
      [ "is_safe_for_authorization";
        "is_safe_segment_for_authorization"; "decode_hex_digit";
        "dot-only segment rejection";
        "encoded separator rejection";
        "malformed percent rejection" ]
  @ List.map
      (fun name ->
        ("network-proxy/src/windows_proxy_ingress.rs", name))
      [ "IngressDispatcher::serve"; "WindowsProxyIngress::shared";
        "http_addr"; "socks_addr"; "active_socks_addr";
        "register_route"; "is_running"; "ensure_socks_listener";
        "WindowsProxyIngress::drop"; "spawn_socks_listener";
        "WindowsProxyRoute::sid"; "WindowsProxyRoute::drop";
        "registered_route_for_sids"; "random_restricting_sid" ]
  @ List.map
      (fun name ->
        ("network-proxy/src/windows_tcp_attribution.rs", name))
      [ "restricting_sids_for_tcp_connection"; "owning_process_id";
        "parse_tcp_owner_rows"; "unique_client_process_id";
        "client_row_matches"; "ipv4_addr_matches"; "tcp_port";
        "restricting_sids_for_process"; "parse_token_groups";
        "sid_to_string"; "aligned_buffer";
        "owned_handle/win32_error/last_error" ]

let deepened_count = List.length deepened_bodies
