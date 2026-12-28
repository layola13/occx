(* Round 17 T1 config: live execution backend semantics
   below the round-16 injected fold (round-16 remaining
   long tail: "real socket/TLS/CFNetwork/WinHTTP syscalls
   and OS entropy behind the injected surfaces").  This
   module transcribes the decision layer those syscalls
   obey on Linux -- errno taxonomy and retryability,
   getrandom(2) fill loop, nonblocking connect completion,
   poll deadline accounting, getaddrinfo result ordering,
   redirect/retry executors over an injected hop, streamed
   body truncation detection, TLS alert table and epoch
   transitions, platform proxy dispatch -- as pure
   functions over injected facts.  Nothing here opens a
   socket, resolves a name, or reads OS entropy (hard
   instruction to 2026-12-24 07:36 CST: transcription
   only, minimal build sanity).

   Reuse (iron rule, copy-style; config links only
   unix/str, never ocaml_opencode_lib): ococ sqrequest
   carries the same errno/EINTR/EAGAIN discipline in its
   curl-compat transport and its connect timeout handling;
   the classification shape is re-expressed here, not
   linked.  ococ has no route-aware redirect/retry
   executor, getaddrinfo ordering, or TLS alert/epoch
   state machine of this shape (sqrequest fixed egress);
   those bodies are new, surface rewritten from upstream
   http-client transport.rs / route_aware_redirect.rs /
   retry_after.rs and RFC 8446. *)

let live17_coverage =
  [ ("errno taxonomy",
     "Linux errno numbers + retryable/fatal per syscall site");
    ("getrandom fill loop",
     "getrandom(2) flags, partial/EINTR/EAGAIN handling");
    ("nonblocking connect",
     "EINPROGRESS -> poll -> SO_ERROR completion order");
    ("poll deadlines",
     "monotonic deadline, EINTR recompute, timeout shape");
    ("getaddrinfo ordering",
     "EAI codes, hints, RFC 6724-style preference sort");
    ("redirect executor",
     "route_aware_redirect loop over injected hop");
    ("retry executor",
     "Retry-After/backoff/idempotency over injected hop");
    ("streamed body fold",
     "content-length/chunked truncation + limit decisions");
    ("TLS alerts + epochs",
     "RFC 8446 alert table, key-update/close transitions");
    ("platform proxy dispatch",
     "Linux inert / macOS CF / Windows WinHTTP selection") ]

(* ---------- errno taxonomy (Linux asm-generic) ---------- *)

type errno =
  | Eperm | Enoent | Eintr | Eio | Eagain | Enomem | Eacces
  | Efault | Ebusy | Eexist | Enodev | Einval | Emfile
  | Enfile | Epipe | Enametoolong | Enosys | Enotempty
  | Eloop | Enomsg | Eproto | Emsgsize | Enoprotoopt
  | Eprotonosupport | Eafnosupport | Eaddrinuse
  | Eaddrnotavail | Enetdown | Enetunreach | Enetreset
  | Econnaborted | Econnreset | Enobufs | Eisconn
  | Enotconn | Eshutdown | Etimedout | Econnrefused
  | Ehostunreach | Ealready | Einprogress | Estale
  | Ecanceled | Eother of int

let errno_number = function
  | Eperm -> 1 | Enoent -> 2 | Eintr -> 4 | Eio -> 5
  | Eagain -> 11 | Enomem -> 12 | Eacces -> 13 | Efault -> 14
  | Ebusy -> 16 | Eexist -> 17 | Enodev -> 19 | Einval -> 22
  | Emfile -> 24 | Enfile -> 23 | Epipe -> 32
  | Enametoolong -> 36 | Enosys -> 38 | Enotempty -> 39
  | Eloop -> 40 | Enomsg -> 42 | Eproto -> 71
  | Emsgsize -> 90 | Enoprotoopt -> 92
  | Eprotonosupport -> 93 | Eafnosupport -> 97
  | Eaddrinuse -> 98 | Eaddrnotavail -> 99 | Enetdown -> 100
  | Enetunreach -> 101 | Enetreset -> 102
  | Econnaborted -> 103 | Econnreset -> 104 | Enobufs -> 105
  | Eisconn -> 106 | Enotconn -> 107 | Eshutdown -> 108
  | Etimedout -> 110 | Econnrefused -> 111
  | Ehostunreach -> 113 | Ealready -> 114
  | Einprogress -> 115 | Estale -> 116 | Ecanceled -> 125
  | Eother n -> n

let errno_of_number = function
  | 1 -> Eperm | 2 -> Enoent | 4 -> Eintr | 5 -> Eio
  | 11 -> Eagain | 12 -> Enomem | 13 -> Eacces | 14 -> Efault
  | 16 -> Ebusy | 17 -> Eexist | 19 -> Enodev | 22 -> Einval
  | 24 -> Emfile | 23 -> Enfile | 32 -> Epipe
  | 36 -> Enametoolong | 38 -> Enosys | 39 -> Enotempty
  | 40 -> Eloop | 42 -> Enomsg | 71 -> Eproto
  | 90 -> Emsgsize | 92 -> Enoprotoopt
  | 93 -> Eprotonosupport | 97 -> Eafnosupport
  | 98 -> Eaddrinuse | 99 -> Eaddrnotavail | 100 -> Enetdown
  | 101 -> Enetunreach | 102 -> Enetreset
  | 103 -> Econnaborted | 104 -> Econnreset | 105 -> Enobufs
  | 106 -> Eisconn | 107 -> Enotconn | 108 -> Eshutdown
  | 110 -> Etimedout | 111 -> Econnrefused
  | 113 -> Ehostunreach | 114 -> Ealready
  | 115 -> Einprogress | 116 -> Estale | 125 -> Ecanceled
  | n -> Eother n

let errno_name = function
  | Eperm -> "EPERM" | Enoent -> "ENOENT" | Eintr -> "EINTR"
  | Eio -> "EIO" | Eagain -> "EAGAIN" | Enomem -> "ENOMEM"
  | Eacces -> "EACCES" | Efault -> "EFAULT" | Ebusy -> "EBUSY"
  | Eexist -> "EEXIST" | Enodev -> "ENODEV"
  | Einval -> "EINVAL" | Emfile -> "EMFILE"
  | Enfile -> "ENFILE" | Epipe -> "EPIPE"
  | Enametoolong -> "ENAMETOOLONG" | Enosys -> "ENOSYS"
  | Enotempty -> "ENOTEMPTY" | Eloop -> "ELOOP"
  | Enomsg -> "ENOMSG" | Eproto -> "EPROTO"
  | Emsgsize -> "EMSGSIZE" | Enoprotoopt -> "ENOPROTOOPT"
  | Eprotonosupport -> "EPROTONOSUPPORT"
  | Eafnosupport -> "EAFNOSUPPORT"
  | Eaddrinuse -> "EADDRINUSE"
  | Eaddrnotavail -> "EADDRNOTAVAIL" | Enetdown -> "ENETDOWN"
  | Enetunreach -> "ENETUNREACH" | Enetreset -> "ENETRESET"
  | Econnaborted -> "ECONNABORTED"
  | Econnreset -> "ECONNRESET" | Enobufs -> "ENOBUFS"
  | Eisconn -> "EISCONN" | Enotconn -> "ENOTCONN"
  | Eshutdown -> "ESHUTDOWN" | Etimedout -> "ETIMEDOUT"
  | Econnrefused -> "ECONNREFUSED"
  | Ehostunreach -> "EHOSTUNREACH" | Ealready -> "EALREADY"
  | Einprogress -> "EINPROGRESS" | Estale -> "ESTALE"
  | Ecanceled -> "ECANCELED"
  | Eother n -> Printf.sprintf "E%d" n

(* std::io::ErrorKind mapping (Rust std, Linux arm).  The
   wording upstream surfaces is the OS strerror text; the
   kind is what classification branches on. *)
type io_error_kind =
  | Kind_not_found | Kind_permission_denied
  | Kind_connection_refused | Kind_connection_reset
  | Kind_connection_aborted | Kind_not_connected
  | Kind_addr_in_use | Kind_addr_not_available
  | Kind_broken_pipe | Kind_already_exists
  | Kind_would_block | Kind_invalid_input
  | Kind_invalid_data | Kind_timed_out | Kind_interrupted
  | Kind_unsupported | Kind_out_of_memory | Kind_other

let io_kind_of_errno = function
  | Enoent -> Kind_not_found
  | Eperm | Eacces -> Kind_permission_denied
  | Econnrefused -> Kind_connection_refused
  | Econnreset -> Kind_connection_reset
  | Econnaborted -> Kind_connection_aborted
  | Enotconn -> Kind_not_connected
  | Eaddrinuse -> Kind_addr_in_use
  | Eaddrnotavail -> Kind_addr_not_available
  | Epipe -> Kind_broken_pipe
  | Eexist -> Kind_already_exists
  | Eagain -> Kind_would_block
  | Einval -> Kind_invalid_input
  | Etimedout -> Kind_timed_out
  | Eintr -> Kind_interrupted
  | Enosys | Eafnosupport | Eprotonosupport | Enoprotoopt ->
      Kind_unsupported
  | Enomem | Enobufs -> Kind_out_of_memory
  | _ -> Kind_other

type syscall_site =
  | Site_getrandom | Site_connect | Site_send | Site_recv
  | Site_poll | Site_dns | Site_tls_read | Site_tls_write

type errno_disposition =
  | Retry_immediately        (* EINTR: reissue unchanged *)
  | Wait_writable            (* EAGAIN on connect/send *)
  | Wait_readable            (* EAGAIN on recv *)
  | In_progress              (* EINPROGRESS/EALREADY *)
  | Peer_closed              (* EPIPE/ECONNRESET on write *)
  | Fatal of io_error_kind

(* The disposition table the transport loop branches on.
   EINTR never surfaces; EAGAIN only waits on a
   nonblocking fd (a blocking fd returning EAGAIN means
   SO_RCVTIMEO/SO_SNDTIMEO expired, which std maps to
   WouldBlock and upstream treats as timeout). *)
let errno_disposition site errno ~nonblocking =
  match errno with
  | Eintr -> Retry_immediately
  | Einprogress | Ealready -> In_progress
  | Eagain ->
      if not nonblocking then Fatal Kind_timed_out
      else
        (match site with
         | Site_recv | Site_tls_read | Site_poll -> Wait_readable
         | Site_connect | Site_send | Site_tls_write ->
             Wait_writable
         | Site_getrandom | Site_dns -> Fatal Kind_would_block)
  | Epipe | Econnreset | Eshutdown ->
      (match site with
       | Site_send | Site_tls_write -> Peer_closed
       | _ -> Fatal (io_kind_of_errno errno))
  | _ -> Fatal (io_kind_of_errno errno)

(* Connect-failure retryability for the happy-eyeballs /
   address-iteration loop: a refused/unreachable address
   falls through to the next candidate; a local-resource
   or programming error aborts the whole attempt. *)
let connect_errno_falls_through = function
  | Econnrefused | Etimedout | Ehostunreach | Enetunreach
  | Enetdown | Eaddrnotavail | Econnreset | Econnaborted ->
      true
  | _ -> false

(* ---------- getrandom(2) fill loop ---------- *)

(* Flag values from linux/random.h, copied 1:1. *)
let grnd_nonblock = 0x0001
let grnd_random = 0x0002
let grnd_insecure = 0x0004

type entropy_request = {
  er_length : int;
  er_flags : int;
  (* ring/getrandom shape: the pool must be initialized;
     GRND_INSECURE is never set by upstream consumers. *)
  er_require_initialized : bool;
}

(* One injected getrandom call: bytes written, or errno.
   The loop is the real fill-or-fail semantics: partial
   reads continue at the offset, EINTR retries, EAGAIN
   (only possible with GRND_NONBLOCK before pool init)
   fails as WouldBlock, any other errno fails; a zero
   return with bytes outstanding is treated as EIO
   (cannot happen for getrandom, guarded anyway).  No
   partial success is ever returned. *)
type getrandom_step =
  | Gr_bytes of string
  | Gr_errno of errno

let getrandom_fill ~call request =
  if request.er_length < 0 then Error (Einval, "negative length")
  else if request.er_flags land grnd_insecure <> 0
          && request.er_require_initialized then
    Error (Einval, "GRND_INSECURE with initialized pool required")
  else
    let buf = Bytes.create request.er_length in
    let rec go offset =
      if offset >= request.er_length then
        Ok (Bytes.to_string buf)
      else
        match call ~offset ~remaining:(request.er_length - offset) with
        | Gr_bytes chunk ->
            let n = String.length chunk in
            if n = 0 then Error (Eio, "getrandom returned 0")
            else if n > request.er_length - offset then
              Error (Eio, "getrandom overfilled buffer")
            else begin
              Bytes.blit_string chunk 0 buf offset n;
              go (offset + n)
            end
        | Gr_errno Eintr -> go offset
        | Gr_errno errno ->
            Error
              ( errno,
                Printf.sprintf "getrandom failed: %s (%d)"
                  (errno_name errno) (errno_number errno) )
    in
    go 0

(* /dev/urandom fallback decision (getrandom crate):
   ENOSYS/EINVAL on old kernels falls back to opening
   /dev/urandom; EPERM (seccomp) also falls back in
   getrandom 0.3; anything else is fatal. *)
let getrandom_fallback_to_urandom = function
  | Enosys | Einval | Eperm -> true
  | _ -> false

(* ---------- poll deadline accounting ---------- *)

type deadline = {
  dl_start_ms : int64;   (* monotonic *)
  dl_budget_ms : int64;  (* <= 0 means no deadline *)
}

let deadline_remaining_ms deadline ~now_ms =
  if deadline.dl_budget_ms <= 0L then None
  else
    let elapsed = Int64.sub now_ms deadline.dl_start_ms in
    let remaining = Int64.sub deadline.dl_budget_ms elapsed in
    Some (if remaining < 0L then 0L else remaining)

(* poll(2) timeout argument: -1 infinite, 0 immediate,
   otherwise ceil to whole milliseconds so a sub-ms
   remainder never polls with 0 and busy-loops; capped
   at INT_MAX as poll takes a C int. *)
let poll_timeout_arg deadline ~now_ms =
  match deadline_remaining_ms deadline ~now_ms with
  | None -> -1
  | Some remaining ->
      if remaining <= 0L then 0
      else if remaining > 2147483647L then 2147483647
      else Int64.to_int remaining

type poll_outcome =
  | Poll_ready of int        (* revents mask *)
  | Poll_timeout
  | Poll_interrupted         (* recompute and re-poll *)
  | Poll_error of errno

let poll_step ~deadline ~now_ms result =
  match result with
  | Poll_interrupted ->
      (match deadline_remaining_ms deadline ~now_ms with
       | Some 0L -> Poll_timeout
       | _ -> Poll_interrupted)
  | other -> other

(* revents bits, copied 1:1 from poll.h. *)
let pollin = 0x001
let pollpri = 0x002
let pollout = 0x004
let pollerr = 0x008
let pollhup = 0x010
let pollnval = 0x020
let pollrdhup = 0x2000

(* POLLERR/POLLHUP on a connecting socket still mean
   "read SO_ERROR"; POLLNVAL is a programming error. *)
let poll_connect_verdict revents =
  if revents land pollnval <> 0 then `Invalid_fd
  else if revents land (pollout lor pollerr lor pollhup) <> 0
  then `Check_so_error
  else `Keep_waiting

(* ---------- nonblocking connect completion ---------- *)

type connect_state =
  | Connect_pending
  | Connect_established
  | Connect_failed of errno

(* Order upstream follows: connect() -> 0 established;
   EINPROGRESS -> poll for POLLOUT -> getsockopt
   SO_ERROR: 0 established, else that errno is the
   connect error (not the poll result).  EISCONN from a
   repeated connect() also means established. *)
let connect_after_syscall = function
  | Ok () -> Connect_established
  | Error Einprogress | Error Ealready -> Connect_pending
  | Error Eisconn -> Connect_established
  | Error errno -> Connect_failed errno

let connect_after_so_error = function
  | 0 -> Connect_established
  | n -> Connect_failed (errno_of_number n)

(* ---------- getaddrinfo ---------- *)

(* EAI_* codes (netdb.h, glibc), copied 1:1. *)
type eai_error =
  | Eai_badflags | Eai_noname | Eai_again | Eai_fail
  | Eai_family | Eai_socktype | Eai_service | Eai_memory
  | Eai_system of errno | Eai_overflow | Eai_nodata
  | Eai_other of int

let eai_of_code = function
  | -1 -> Eai_badflags | -2 -> Eai_noname | -3 -> Eai_again
  | -4 -> Eai_fail | -6 -> Eai_family | -7 -> Eai_socktype
  | -8 -> Eai_service | -10 -> Eai_memory
  | -11 -> Eai_system (Eother 0) | -12 -> Eai_overflow
  | -5 -> Eai_nodata
  | n -> Eai_other n

let eai_retryable = function
  | Eai_again -> true   (* temporary failure in name resolution *)
  | _ -> false

(* gai_strerror wording shape (glibc). *)
let eai_message = function
  | Eai_badflags -> "Bad value for ai_flags"
  | Eai_noname -> "Name or service not known"
  | Eai_again -> "Temporary failure in name resolution"
  | Eai_fail -> "Non-recoverable failure in name resolution"
  | Eai_family -> "ai_family not supported"
  | Eai_socktype -> "ai_socktype not supported"
  | Eai_service -> "Servname not supported for ai_socktype"
  | Eai_memory -> "Memory allocation failure"
  | Eai_system errno ->
      "System error: " ^ errno_name errno
  | Eai_overflow -> "Argument buffer overflow"
  | Eai_nodata -> "No address associated with hostname"
  | Eai_other n -> Printf.sprintf "Unknown error %d" n

(* AI_* hint flags, copied 1:1. *)
let ai_passive = 0x0001
let ai_canonname = 0x0002
let ai_numerichost = 0x0004
let ai_v4mapped = 0x0008
let ai_all = 0x0010
let ai_addrconfig = 0x0020
let ai_numericserv = 0x0400

type addr_candidate = {
  ac_family : [ `V4 | `V6 ];
  ac_text : string;
  ac_port : int;
  (* RFC 6724 scope/preference inputs, as facts. *)
  ac_scope : [ `Global | `Site_local | `Link_local
             | `Loopback | `Unique_local ];
  ac_deprecated : bool;
  ac_original_index : int;
}

(* Preference order (RFC 6724 destination selection,
   reduced to the facts a resolver returns): usable
   scope first, non-deprecated before deprecated, IPv6
   before IPv4 at equal scope (happy-eyeballs then
   interleaves), original resolver order as the stable
   tiebreak.  Loopback is preferred only for loopback
   destinations, which the caller signals. *)
let addr_preference_key ~prefer_loopback candidate =
  let scope_rank =
    match candidate.ac_scope with
    | `Loopback -> if prefer_loopback then 0 else 4
    | `Global -> 1
    | `Unique_local -> 2
    | `Site_local -> 3
    | `Link_local -> 5
  in
  ( scope_rank,
    (if candidate.ac_deprecated then 1 else 0),
    (match candidate.ac_family with `V6 -> 0 | `V4 -> 1),
    candidate.ac_original_index )

let sort_addr_candidates ~prefer_loopback candidates =
  List.sort
    (fun a b ->
      compare
        (addr_preference_key ~prefer_loopback a)
        (addr_preference_key ~prefer_loopback b))
    candidates

(* Happy-eyeballs interleave: alternate families from
   the sorted list so a broken IPv6 path does not delay
   the first IPv4 attempt past one stagger interval. *)
let interleave_families candidates =
  let v6 =
    List.filter (fun c -> c.ac_family = `V6) candidates
  in
  let v4 =
    List.filter (fun c -> c.ac_family = `V4) candidates
  in
  let rec go a b =
    match (a, b) with
    | [], rest -> rest
    | rest, [] -> rest
    | x :: xs, y :: ys -> x :: y :: go xs ys
  in
  (* First candidate's family leads. *)
  match candidates with
  | [] -> []
  | first :: _ ->
      if first.ac_family = `V6 then go v6 v4 else go v4 v6

(* ---------- redirect executor ---------- *)

type hop_request = {
  hr_method : string;
  hr_url : string;
  hr_headers : (string * string) list;
  hr_body : string option;
  hr_body_replayable : bool;
}

type hop_response = {
  hp_status : int;
  hp_location : string option;
  hp_headers : (string * string) list;
  hp_body : string;
}

let max_redirects = 10

let is_redirect_status status =
  status = 301 || status = 302 || status = 303
  || status = 307 || status = 308

(* Method/body rewrite (route_aware_redirect.rs):
   303 always GET (HEAD stays HEAD) and drops the body;
   301/302 rewrite POST to GET and drop the body, other
   methods keep both; 307/308 keep method and body and
   therefore require a replayable body. *)
let redirect_rewrite status request =
  let drop_body req =
    { req with hr_body = None; hr_body_replayable = true }
  in
  match status with
  | 303 ->
      if request.hr_method = "HEAD" then Ok (drop_body request)
      else Ok { (drop_body request) with hr_method = "GET" }
  | 301 | 302 ->
      if request.hr_method = "POST" then
        Ok { (drop_body request) with hr_method = "GET" }
      else Ok request
  | 307 | 308 ->
      if request.hr_body <> None
         && not request.hr_body_replayable then
        Error "redirect requires replaying a non-replayable body"
      else Ok request
  | _ -> Error "not a redirect status"

let sensitive_headers =
  [ "authorization"; "cookie"; "proxy-authorization" ]

let strip_sensitive_headers headers =
  List.filter
    (fun (name, _) ->
      not
        (List.mem (String.lowercase_ascii name)
           sensitive_headers))
    headers

let header_value name headers =
  let wanted = String.lowercase_ascii name in
  let rec go = function
    | [] -> None
    | (n, v) :: rest ->
        if String.lowercase_ascii n = wanted then Some v
        else go rest
  in
  go headers

(* Origin comparison on the authority text the caller
   normalized (scheme://host[:port]); a downgrade
   https -> http also strips sensitive headers even
   same-host. *)
let origin_of_url url =
  match String.index_opt url '/' with
  | None -> url
  | Some _ ->
      let rec find_scheme_end i =
        if i + 2 < String.length url
           && url.[i] = ':' && url.[i + 1] = '/'
           && url.[i + 2] = '/' then Some (i + 3)
        else if i >= String.length url then None
        else find_scheme_end (i + 1)
      in
      (match find_scheme_end 0 with
       | None -> url
       | Some start ->
           let rec find_end i =
             if i >= String.length url
                || url.[i] = '/' || url.[i] = '?'
                || url.[i] = '#' then i
             else find_end (i + 1)
           in
           String.sub url 0 (find_end start))

let scheme_of_url url =
  match String.index_opt url ':' with
  | Some i -> String.sub url 0 i
  | None -> ""

type redirect_outcome =
  | Redirect_final of hop_response * hop_request
  | Redirect_too_many of int
  | Redirect_error of string

(* The executor loop: hop, then while the response is a
   redirect with a Location, rewrite and re-hop, at most
   [max_redirects] follows.  A redirect status without
   Location is final (upstream returns it as-is).
   [resolve_location] is the caller's URL join. *)
let execute_with_redirects ~hop ~resolve_location request =
  let rec go follows request =
    match hop request with
    | Error message -> Redirect_error message
    | Ok response ->
        if not (is_redirect_status response.hp_status) then
          Redirect_final (response, request)
        else
          (match response.hp_location with
           | None -> Redirect_final (response, request)
           | Some location ->
               if follows >= max_redirects then
                 Redirect_too_many follows
               else
                 (match redirect_rewrite response.hp_status request with
                  | Error message -> Redirect_error message
                  | Ok rewritten ->
                      let next_url =
                        resolve_location request.hr_url location
                      in
                      let cross_origin =
                        origin_of_url next_url
                        <> origin_of_url request.hr_url
                      in
                      let downgrade =
                        scheme_of_url request.hr_url = "https"
                        && scheme_of_url next_url = "http"
                      in
                      let headers =
                        if cross_origin || downgrade then
                          strip_sensitive_headers
                            rewritten.hr_headers
                        else rewritten.hr_headers
                      in
                      (* Content-Length/Type describe the
                         dropped body; remove with it. *)
                      let headers =
                        if rewritten.hr_body = None
                           && request.hr_body <> None then
                          List.filter
                            (fun (name, _) ->
                              let n =
                                String.lowercase_ascii name
                              in
                              n <> "content-length"
                              && n <> "content-type")
                            headers
                        else headers
                      in
                      go (follows + 1)
                        { rewritten with
                          hr_url = next_url;
                          hr_headers = headers }))
  in
  go 0 request

(* ---------- retry executor ---------- *)

type retry_policy = {
  rp_max_attempts : int;
  rp_base_delay_ms : int;
  rp_max_delay_ms : int;
  (* Only idempotent methods retry on transport error;
     429/503 retry regardless when Retry-After is
     present, per upstream bootstrap semantics. *)
  rp_retry_statuses : int list;
}

let default_retry_policy =
  { rp_max_attempts = 5; rp_base_delay_ms = 200;
    rp_max_delay_ms = 8000; rp_retry_statuses = [ 429; 503 ] }

let idempotent_method = function
  | "GET" | "HEAD" | "PUT" | "DELETE" | "OPTIONS"
  | "TRACE" -> true
  | _ -> false

(* Exponential backoff with the cap applied before
   jitter; jitter is injected as a fraction in [0,1)
   so the schedule is a pure function of the draw. *)
let backoff_delay_ms policy ~attempt ~jitter_fraction =
  let shift = min attempt 20 in
  let raw = policy.rp_base_delay_ms lsl shift in
  let capped = min raw policy.rp_max_delay_ms in
  let jitter =
    int_of_float (float_of_int capped *. jitter_fraction)
  in
  capped / 2 + jitter / 2

type retry_outcome =
  | Retry_final of hop_response * int (* attempts used *)
  | Retry_exhausted of string * int
  | Retry_error of string

(* [sleep_ms] and [jitter] are injected; Retry-After
   (already parsed to ms by the caller, retry_after.rs
   semantics in earlier rounds) wins over backoff but
   is still capped by the policy maximum. *)
let execute_with_retry ~hop ~sleep_ms ~jitter policy request =
  let rec go attempt =
    match hop request with
    | Error message ->
        if idempotent_method request.hr_method
           && attempt + 1 < policy.rp_max_attempts then begin
          sleep_ms
            (backoff_delay_ms policy ~attempt
               ~jitter_fraction:(jitter ()));
          go (attempt + 1)
        end
        else Retry_exhausted (message, attempt + 1)
    | Ok response ->
        if List.mem response.hp_status policy.rp_retry_statuses
           && attempt + 1 < policy.rp_max_attempts then
          let retry_after =
            match header_value "retry-after-ms" response.hp_headers with
            | Some text -> int_of_string_opt text
            | None -> None
          in
          let delay =
            match retry_after with
            | Some ms -> min ms policy.rp_max_delay_ms
            | None ->
                backoff_delay_ms policy ~attempt
                  ~jitter_fraction:(jitter ())
          in
          sleep_ms delay;
          go (attempt + 1)
        else Retry_final (response, attempt + 1)
  in
  if policy.rp_max_attempts < 1 then
    Retry_error "max_attempts must be at least 1"
  else go 0

(* ---------- streamed body fold ---------- *)

type body_framing =
  | Framing_content_length of int
  | Framing_chunked
  | Framing_until_close
  | Framing_no_body (* 1xx, 204, 304, HEAD *)

type body_fold_state = {
  bf_received : int;
  bf_limit : int; (* 0 = unbounded *)
  bf_complete : bool;
}

type body_fold_verdict =
  | Body_continue of body_fold_state
  | Body_complete of int
  | Body_truncated of int * int (* received, expected *)
  | Body_too_large of int       (* limit *)
  | Body_overrun of int * int   (* received, declared *)

(* Feed one decoded chunk (chunked framing is decoded
   by the wire layer; here only byte accounting and
   the terminal decision live).  Exceeding a declared
   Content-Length is a protocol error, not truncation;
   EOF short of it is truncation; the size limit trips
   on the chunk that crosses it, whole-chunk, matching
   the bounded-body state machine of earlier rounds. *)
let body_feed framing state chunk_length =
  let received = state.bf_received + chunk_length in
  if state.bf_limit > 0 && received > state.bf_limit then
    Body_too_large state.bf_limit
  else
    match framing with
    | Framing_no_body ->
        if chunk_length = 0 then Body_complete received
        else Body_overrun (received, 0)
    | Framing_content_length declared ->
        if received > declared then
          Body_overrun (received, declared)
        else if received = declared then Body_complete received
        else
          Body_continue
            { state with bf_received = received }
    | Framing_chunked | Framing_until_close ->
        Body_continue { state with bf_received = received }

let body_eof framing state =
  match framing with
  | Framing_content_length declared ->
      if state.bf_received < declared then
        Body_truncated (state.bf_received, declared)
      else Body_complete state.bf_received
  | Framing_chunked ->
      (* EOF before the terminal 0-chunk is truncation;
         the wire layer signals a clean terminal chunk
         by setting bf_complete. *)
      if state.bf_complete then Body_complete state.bf_received
      else Body_truncated (state.bf_received, -1)
  | Framing_until_close | Framing_no_body ->
      Body_complete state.bf_received

(* ---------- TLS alerts + epochs (RFC 8446) ---------- *)

type tls_alert =
  | Alert_close_notify | Alert_unexpected_message
  | Alert_bad_record_mac | Alert_record_overflow
  | Alert_handshake_failure | Alert_bad_certificate
  | Alert_unsupported_certificate
  | Alert_certificate_revoked | Alert_certificate_expired
  | Alert_certificate_unknown | Alert_illegal_parameter
  | Alert_unknown_ca | Alert_access_denied
  | Alert_decode_error | Alert_decrypt_error
  | Alert_protocol_version | Alert_insufficient_security
  | Alert_internal_error | Alert_inappropriate_fallback
  | Alert_user_canceled | Alert_missing_extension
  | Alert_unsupported_extension
  | Alert_unrecognized_name
  | Alert_bad_certificate_status_response
  | Alert_unknown_psk_identity
  | Alert_certificate_required
  | Alert_no_application_protocol
  | Alert_other of int

let tls_alert_code = function
  | Alert_close_notify -> 0
  | Alert_unexpected_message -> 10
  | Alert_bad_record_mac -> 20
  | Alert_record_overflow -> 22
  | Alert_handshake_failure -> 40
  | Alert_bad_certificate -> 42
  | Alert_unsupported_certificate -> 43
  | Alert_certificate_revoked -> 44
  | Alert_certificate_expired -> 45
  | Alert_certificate_unknown -> 46
  | Alert_illegal_parameter -> 47
  | Alert_unknown_ca -> 48
  | Alert_access_denied -> 49
  | Alert_decode_error -> 50
  | Alert_decrypt_error -> 51
  | Alert_protocol_version -> 70
  | Alert_insufficient_security -> 71
  | Alert_internal_error -> 80
  | Alert_inappropriate_fallback -> 86
  | Alert_user_canceled -> 90
  | Alert_missing_extension -> 109
  | Alert_unsupported_extension -> 110
  | Alert_unrecognized_name -> 112
  | Alert_bad_certificate_status_response -> 113
  | Alert_unknown_psk_identity -> 115
  | Alert_certificate_required -> 116
  | Alert_no_application_protocol -> 120
  | Alert_other n -> n

let tls_alert_of_code = function
  | 0 -> Alert_close_notify
  | 10 -> Alert_unexpected_message
  | 20 -> Alert_bad_record_mac
  | 22 -> Alert_record_overflow
  | 40 -> Alert_handshake_failure
  | 42 -> Alert_bad_certificate
  | 43 -> Alert_unsupported_certificate
  | 44 -> Alert_certificate_revoked
  | 45 -> Alert_certificate_expired
  | 46 -> Alert_certificate_unknown
  | 47 -> Alert_illegal_parameter
  | 48 -> Alert_unknown_ca
  | 49 -> Alert_access_denied
  | 50 -> Alert_decode_error
  | 51 -> Alert_decrypt_error
  | 70 -> Alert_protocol_version
  | 71 -> Alert_insufficient_security
  | 80 -> Alert_internal_error
  | 86 -> Alert_inappropriate_fallback
  | 90 -> Alert_user_canceled
  | 109 -> Alert_missing_extension
  | 110 -> Alert_unsupported_extension
  | 112 -> Alert_unrecognized_name
  | 113 -> Alert_bad_certificate_status_response
  | 115 -> Alert_unknown_psk_identity
  | 116 -> Alert_certificate_required
  | 120 -> Alert_no_application_protocol
  | n -> Alert_other n

(* TLS 1.3: every alert except close_notify and
   user_canceled is fatal; the level byte is legacy
   (warning=1 for those two, fatal=2 otherwise) and
   receivers ignore it. *)
let tls_alert_is_fatal = function
  | Alert_close_notify | Alert_user_canceled -> false
  | _ -> true

let tls_alert_level alert =
  if tls_alert_is_fatal alert then 2 else 1

type tls_epoch =
  | Epoch_plaintext
  | Epoch_early_data
  | Epoch_handshake
  | Epoch_application of int (* key-update generation *)

type tls_session_state = {
  ts_epoch : tls_epoch;
  ts_peer_closed : bool;
  ts_local_closed : bool;
  ts_fatal_alert : tls_alert option;
  ts_tickets_received : int;
}

let tls_session_new =
  { ts_epoch = Epoch_plaintext; ts_peer_closed = false;
    ts_local_closed = false; ts_fatal_alert = None;
    ts_tickets_received = 0 }

type tls_session_event =
  | Tls_handshake_keys_ready
  | Tls_application_keys_ready
  | Tls_key_update_received of bool (* update_requested *)
  | Tls_new_session_ticket
  | Tls_close_notify_received
  | Tls_alert_received of tls_alert
  | Tls_close_notify_sent

type tls_session_action =
  | Action_none
  | Action_send_key_update (* peer asked us to rekey *)
  | Action_send_close_notify
  | Action_abort of tls_alert

(* Epoch transitions: key updates only exist in the
   application epoch (elsewhere unexpected_message);
   a fatal alert aborts and no further records are
   processed; close_notify from the peer ends reads
   but a half-close may still send until our own
   close_notify.  Session tickets arrive only after
   application keys. *)
let tls_session_step state event =
  match state.ts_fatal_alert with
  | Some alert -> (state, Action_abort alert)
  | None ->
      (match event with
       | Tls_handshake_keys_ready ->
           ( { state with ts_epoch = Epoch_handshake },
             Action_none )
       | Tls_application_keys_ready ->
           ( { state with ts_epoch = Epoch_application 0 },
             Action_none )
       | Tls_key_update_received update_requested ->
           (match state.ts_epoch with
            | Epoch_application generation ->
                ( { state with
                    ts_epoch =
                      Epoch_application (generation + 1) },
                  if update_requested then
                    Action_send_key_update
                  else Action_none )
            | _ ->
                ( { state with
                    ts_fatal_alert =
                      Some Alert_unexpected_message },
                  Action_abort Alert_unexpected_message ))
       | Tls_new_session_ticket ->
           (match state.ts_epoch with
            | Epoch_application _ ->
                ( { state with
                    ts_tickets_received =
                      state.ts_tickets_received + 1 },
                  Action_none )
            | _ ->
                ( { state with
                    ts_fatal_alert =
                      Some Alert_unexpected_message },
                  Action_abort Alert_unexpected_message ))
       | Tls_close_notify_received ->
           ( { state with ts_peer_closed = true },
             if state.ts_local_closed then Action_none
             else Action_send_close_notify )
       | Tls_close_notify_sent ->
           ( { state with ts_local_closed = true },
             Action_none )
       | Tls_alert_received alert ->
           if tls_alert_is_fatal alert then
             ( { state with ts_fatal_alert = Some alert },
               Action_abort alert )
           else (state, Action_none))

let tls_session_fully_closed state =
  state.ts_peer_closed && state.ts_local_closed

(* ---------- platform proxy dispatch ---------- *)

type platform = Platform_linux | Platform_macos
              | Platform_windows | Platform_other

type proxy_resolver_kind =
  | Resolver_env_only        (* Linux: env + NO_PROXY *)
  | Resolver_cfnetwork       (* macOS PAC/manual *)
  | Resolver_winhttp         (* Windows PAC/WPAD/static *)

(* Upstream outbound_proxy.rs cfg arms: the system
   resolver exists only on macOS/Windows; Linux falls
   to the environment chain and the platform probes of
   earlier rounds are inert there. *)
let proxy_resolver_for_platform = function
  | Platform_macos -> Resolver_cfnetwork
  | Platform_windows -> Resolver_winhttp
  | Platform_linux | Platform_other -> Resolver_env_only

type proxy_dispatch_outcome =
  | Dispatch_direct
  | Dispatch_proxy of string
  | Dispatch_fallthrough_to_env
  | Dispatch_unavailable of string

(* Resolution order with the system resolver present:
   system result wins when it answers; an unavailable
   system resolver falls through to the env chain; an
   explicit unsupported proxy scheme does not fall
   through (fail closed, earlier rounds). *)
let proxy_dispatch ~platform ~system ~env =
  match proxy_resolver_for_platform platform with
  | Resolver_env_only -> env
  | Resolver_cfnetwork | Resolver_winhttp ->
      (match system with
       | Dispatch_fallthrough_to_env -> env
       | Dispatch_direct | Dispatch_proxy _
       | Dispatch_unavailable _ -> system)

let live17_remaining_long_tail =
  [ "real socket/TLS/CFNetwork/WinHTTP syscalls and OS \
     entropy behind the injected surfaces (provider/http \
     tracks, online pass; decision layer here)";
    "machine-level constant-time / bitsliced AES \
     performance shape (structure in r15/r16, differential \
     pass)";
    "pending goldens r17-* (see codex_config_differential_scan)" ]
