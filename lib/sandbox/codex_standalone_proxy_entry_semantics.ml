(* Completeness deepening round 14: plan-only residual /
   network-proxy standalone binary entry (2026-12-24).

   Census at e700caca vs upstream 52baeae: remaining plan-only 0
   (round 4), exact-name network-proxy census 845/845 (round 6),
   mitm.rs deepened round 13, but main.rs (461 lines; 458
   non-test, the standalone codex-network-proxy binary) was only
   reached through round-4 plan records in
   Codex_proxy_upstream_dns_execution (step lists, no executable
   entry); its config document is deepened in the companion
   Codex_standalone_proxy_config_semantics.  This module
   transcribes main.rs semantic 1:1 under the upstream names:
   Args clap shape (linux policy-session / unix policy-socket
   cfg arms as parameters, required-unless-present, conflicts,
   requires, loopback value parser), parse_loopback_addr,
   readiness_io (real detached thread + oneshot channel),
   stage_readiness / publish_readiness (real staging file in
   the parent directory, fsync, no-clobber hard link, TempPath
   cleanup guard), Args::parse_config (strict switch,
   policy-socket ensures in upstream order), connect_policy
   (absolute canonical path, socket/parent mode + owner checks,
   peer-cred uid), SocketPolicy decide / reviews_requests /
   decide_transaction / ask (UDP + review-shape refusal,
   32-slot try-acquire semaphore, Destination JSON with
   skip-if-none, 16-byte reply cap, bool vs "allow_once" reply,
   30s timeout classification), Args::build_proxy (CA override,
   ignore-proxy-env, readiness/review ensures, builder flag
   order), StaticConfigReloader source_label / maybe_reload /
   reload_now, main, run (1 MiB config cap + contexts, linux
   policy-session handshake with u32 size cap and review
   domains, stage -> run -> publish -> wait, biased lease
   select).

   Host effects enter as injected inputs at the upstream call
   boundary through [entry_ops] / [socket_policy_ops]: tracing
   init, ConfigState construction, MITM hook validation,
   builder build_standalone, proxy run/wait, local-runtime
   addresses, peer credentials, policy-socket connect/write/
   read, session stream reads and lease select.  File reading,
   readiness staging/publish, connect_policy filesystem checks,
   argument parsing and the semaphore execute for real on this
   Linux host; live listener/TLS/stream execution, the linux
   policy-session lease against a real controller, and
   macOS/Windows cfg arms remain unverified
   (platform_verified = false), not claimed executed.
   Approximations registered: clap error wording is
   approximated (the conflict/requires/required semantics and
   flag set are exact); anyhow context chains render as
   "context: source"; tempfile staging names are random
   .tmpXXXXXX in the parent directory (upstream tempfile
   naming differs, same O_EXCL + 0600 contract); SO_PEERCRED
   has no OCaml stdlib surface, so peer uid/pid enter as
   injected inputs; the biased lease select is an injected
   combinator because serve/lease concurrency is host-owned.
   ococ overlap registered only: no ococ network proxy; the
   config document, constraint validation and JSON shapes are
   reused copy-style from the companion occx module, no ococ
   linking. *)

let platform_verified = false

module C = Codex_standalone_proxy_config_semantics

let ( >>= ) = C.( >>= )

(* ---- Args (clap shape; cfg arms as parameters) ---- *)

type platform_cfg = { cfg_linux : bool; cfg_unix : bool }

let native_platform_cfg = { cfg_linux = true; cfg_unix = true }

type socket_addr = { addr_ip : string; addr_port : int }

let socket_addr_to_string addr =
  if String.contains addr.addr_ip ':' then
    Printf.sprintf "[%s]:%d" addr.addr_ip addr.addr_port
  else Printf.sprintf "%s:%d" addr.addr_ip addr.addr_port

let parse_ipv4 text =
  match String.split_on_char '.' text with
  | [ a; b; c; d ] ->
      let octet part =
        if part = "" || String.length part > 3 then None
        else if String.length part > 1 && part.[0] = '0' then None
        else
          let rec digits i =
            i = String.length part
            || (part.[i] >= '0' && part.[i] <= '9' && digits (i + 1))
          in
          if digits 0 then
            let value = int_of_string part in
            if value <= 255 then Some value else None
          else None
      in
      (match (octet a, octet b, octet c, octet d) with
       | Some a, Some b, Some c, Some d -> Some (a, b, c, d)
       | _ -> None)
  | _ -> None

(* Rust Ipv6Addr parse: 8 hex groups, one "::" compression,
   optional trailing embedded IPv4.  Round 82: the earlier copy
   accepted any colon-bearing string as an IPv6 literal and
   only two spellings of ::1 as loopback. *)
let parse_ipv6_groups text =
  let group part =
    if part = "" || String.length part > 4 then None
    else
      let rec go i acc =
        if i = String.length part then Some acc
        else
          let c = part.[i] in
          let digit =
            if c >= '0' && c <= '9' then Char.code c - Char.code '0'
            else if c >= 'a' && c <= 'f' then
              Char.code c - Char.code 'a' + 10
            else if c >= 'A' && c <= 'F' then
              Char.code c - Char.code 'A' + 10
            else -1
          in
          if digit < 0 then None else go (i + 1) ((acc * 16) + digit)
      in
      go 0 0
  in
  let parse_side side =
    if side = "" then Some []
    else
      let parts = String.split_on_char ':' side in
      let rec go acc = function
        | [] -> Some (List.rev acc)
        | [ last ] when String.contains last '.' -> (
            match parse_ipv4 last with
            | Some (a, b, c, d) ->
                Some (List.rev acc @ [ (a * 256) + b; (c * 256) + d ])
            | None -> None)
        | part :: rest -> (
            match group part with
            | Some value -> go (value :: acc) rest
            | None -> None)
      in
      go [] parts
  in
  let rec find_double_colon i =
    if i + 1 >= String.length text then None
    else if text.[i] = ':' && text.[i + 1] = ':' then Some i
    else find_double_colon (i + 1)
  in
  match find_double_colon 0 with
  | Some index ->
      let left = String.sub text 0 index in
      let right =
        String.sub text (index + 2) (String.length text - index - 2)
      in
      if String.contains right ':' && find_double_colon (index + 2) <> None
      then None
      else
        (match (parse_side left, parse_side right) with
         | Some l, Some r ->
             let missing = 8 - List.length l - List.length r in
             if missing < 1 then None
             else Some (l @ List.init missing (fun _ -> 0) @ r)
         | _ -> None)
  | None -> (
      match parse_side text with
      | Some groups when List.length groups = 8 -> Some groups
      | _ -> None)

let is_loopback_ip ip =
  match parse_ipv4 ip with
  | Some (127, _, _, _) -> true
  | Some _ -> false
  | None -> parse_ipv6_groups ip = Some [ 0; 0; 0; 0; 0; 0; 0; 1 ]

(* Rust u16 FromStr: optional leading '+', then ASCII digits
   only.  Round 82: int_of_string_opt also accepted 0x/0o/0b
   and underscore spellings upstream rejects. *)
let parse_port text =
  let digits =
    if String.length text > 0 && text.[0] = '+' then
      String.sub text 1 (String.length text - 1)
    else text
  in
  if digits = "" then None
  else
    let rec go i acc =
      if i = String.length digits then Some acc
      else if digits.[i] < '0' || digits.[i] > '9' then None
      else
        let acc = (acc * 10) + (Char.code digits.[i] - Char.code '0') in
        if acc > 65535 then None else go (i + 1) acc
    in
    go 0 0

(* Rust SocketAddr FromStr: "ip:port" or "[ipv6]:port". *)
let parse_socket_addr value =
  let invalid = Error (Printf.sprintf "invalid socket address: %s" value) in
  if String.length value > 0 && value.[0] = '[' then
    match String.index_opt value ']' with
    | Some close
      when close + 1 < String.length value && value.[close + 1] = ':' -> (
        let ip = String.sub value 1 (close - 1) in
        let port_text =
          String.sub value (close + 2) (String.length value - close - 2)
        in
        match (parse_ipv6_groups ip, parse_port port_text) with
        | Some _, Some port -> Ok { addr_ip = ip; addr_port = port }
        | _ -> invalid)
    | _ -> invalid
  else
    match String.rindex_opt value ':' with
    | Some index -> (
        let ip = String.sub value 0 index in
        let port_text =
          String.sub value (index + 1) (String.length value - index - 1)
        in
        match (parse_ipv4 ip, parse_port port_text) with
        | Some _, Some port -> Ok { addr_ip = ip; addr_port = port }
        | _ -> invalid)
    | None -> invalid

let parse_loopback_addr value =
  parse_socket_addr value >>= fun addr ->
  if is_loopback_ip addr.addr_ip then Ok addr
  else Error "listener override must be loopback-only"

type args = {
  arg_config : string option;
  arg_policy_session : bool;
  arg_strict : bool;
  arg_policy_socket : string option;
  arg_review_requests : bool;
  arg_http_addr : socket_addr option;
  arg_socks_addr : socket_addr option;
  arg_ready_file : string option;
  arg_ignore_proxy_env : bool;
  arg_mitm_ca_certificate : string option;
  arg_mitm_ca_key : string option;
}

let default_args =
  { arg_config = None; arg_policy_session = false; arg_strict = false;
    arg_policy_socket = None; arg_review_requests = false;
    arg_http_addr = None; arg_socks_addr = None; arg_ready_file = None;
    arg_ignore_proxy_env = false; arg_mitm_ca_certificate = None;
    arg_mitm_ca_key = None }

type parse_outcome = Parsed of args | Help of string

let args_help cfg =
  let lines =
    [ "Codex network policy proxy"; ""; "Usage: codex-network-proxy [OPTIONS]";
      ""; "Options:";
      "      --config <PATH>  Standalone JSON configuration containing a \
       `network` object" ]
  in
  let lines =
    if cfg.cfg_linux then
      lines
      @ [ "      --policy-session  Obtain policy from the controller and \
           exit when its lifetime stream closes" ]
    else lines
  in
  let lines =
    lines
    @ [ "      --strict  Reject unknown config fields and require \
         explicit managed constraints" ]
  in
  let lines =
    if cfg.cfg_unix then
      lines
      @ [ "      --policy-socket <PATH>  Ask a trusted Unix socket about \
           destinations missing from an expandable allowlist";
          "      --review-requests  Review individual HTTP requests on \
           allowlist misses. Never grant an opaque tunnel" ]
    else lines
  in
  String.concat "\n"
    (lines
    @ [ "      --http-addr <HTTP_ADDR>  Host-local HTTP listener, \
         independent of the exported policy endpoint";
        "      --socks-addr <SOCKS_ADDR>  Host-local SOCKS listener, \
         independent of the exported policy endpoint";
        "      --ready-file <PATH>  Publish listener addresses \
         atomically at a fresh path protected from workload writes";
        "      --ignore-proxy-env  Use direct upstream transport even \
         if policy permits environment proxies";
        "      --mitm-ca-certificate <PATH>  Host-owned certificate \
         material for the policy's TLS interception";
        "      --mitm-ca-key <PATH>  Host-owned private key; never \
         expose this file to the workload";
        "  -h, --help  Print help" ])

(* clap derive semantics: known flags per cfg, --flag=value,
   no positionals, no repeats, then conflicts / requires /
   required validation. *)
let parse_args cfg argv =
  let value_flags =
    [ "--config"; "--http-addr"; "--socks-addr"; "--ready-file";
      "--mitm-ca-certificate"; "--mitm-ca-key" ]
    @ if cfg.cfg_unix then [ "--policy-socket" ] else []
  in
  let bool_flags =
    [ "--strict"; "--ignore-proxy-env" ]
    @ (if cfg.cfg_linux then [ "--policy-session" ] else [])
    @ if cfg.cfg_unix then [ "--review-requests" ] else []
  in
  let seen = ref [] in
  let args = ref default_args in
  let rec go = function
    | [] -> validate ()
    | ("-h" | "--help") :: _ -> Ok (Help (args_help cfg))
    | "--" :: rest ->
        if rest = [] then validate ()
        else
          Error
            (Printf.sprintf "error: unexpected argument '%s' found"
               (List.hd rest))
    | token :: rest ->
        let name, inline_value =
          match String.index_opt token '=' with
          | Some index when String.length token > 2 && token.[1] = '-' ->
              ( String.sub token 0 index,
                Some
                  (String.sub token (index + 1)
                     (String.length token - index - 1)) )
          | _ -> (token, None)
        in
        if List.mem name !seen then
          Error
            (Printf.sprintf
               "error: the argument '%s' was provided more than once"
               name)
        else if List.mem name bool_flags then
          if inline_value <> None then
            Error
              (Printf.sprintf
                 "error: unexpected value for '%s' found; no more \
                  expected"
                 name)
          else begin
            seen := name :: !seen;
            args :=
              (match name with
               | "--strict" -> { !args with arg_strict = true }
               | "--ignore-proxy-env" ->
                   { !args with arg_ignore_proxy_env = true }
               | "--policy-session" ->
                   { !args with arg_policy_session = true }
               | _ -> { !args with arg_review_requests = true });
            go rest
          end
        else if List.mem name value_flags then
          let value, rest =
            match (inline_value, rest) with
            | Some value, rest -> (Some value, rest)
            | None, value :: rest
              when not (String.length value > 1 && value.[0] = '-') ->
                (Some value, rest)
            | None, rest -> (None, rest)
          in
          (match value with
           | None ->
               Error
                 (Printf.sprintf
                    "error: a value is required for '%s' but none was \
                     supplied"
                    name)
           | Some value ->
               seen := name :: !seen;
               apply_value name value rest)
        else
          Error
            (Printf.sprintf "error: unexpected argument '%s' found" token)
  and apply_value name value rest =
    match name with
    | "--http-addr" | "--socks-addr" -> (
        match parse_loopback_addr value with
        | Error message ->
            Error
              (Printf.sprintf "error: invalid value '%s' for '%s': %s"
                 value name message)
        | Ok addr ->
            args :=
              (if name = "--http-addr" then
                 { !args with arg_http_addr = Some addr }
               else { !args with arg_socks_addr = Some addr });
            go rest)
    | "--config" ->
        args := { !args with arg_config = Some value };
        go rest
    | "--policy-socket" ->
        args := { !args with arg_policy_socket = Some value };
        go rest
    | "--ready-file" ->
        args := { !args with arg_ready_file = Some value };
        go rest
    | "--mitm-ca-certificate" ->
        args := { !args with arg_mitm_ca_certificate = Some value };
        go rest
    | _ ->
        args := { !args with arg_mitm_ca_key = Some value };
        go rest
  and validate () =
    let a = !args in
    let conflict x y =
      Error
        (Printf.sprintf "error: the argument '%s' cannot be used with '%s'"
           x y)
    in
    let requires x y =
      Error (Printf.sprintf "error: '%s' requires '%s'" x y)
    in
    if a.arg_policy_session && a.arg_config <> None then
      conflict "--policy-session" "--config"
    else if a.arg_policy_session && a.arg_policy_socket = None then
      requires "--policy-session" "--policy-socket"
    else if a.arg_policy_socket <> None && not a.arg_strict then
      requires "--policy-socket" "--strict"
    else if a.arg_review_requests && a.arg_policy_socket = None then
      requires "--review-requests" "--policy-socket"
    else if a.arg_mitm_ca_certificate <> None && a.arg_mitm_ca_key = None
    then requires "--mitm-ca-certificate" "--mitm-ca-key"
    else if a.arg_mitm_ca_key <> None && a.arg_mitm_ca_certificate = None
    then requires "--mitm-ca-key" "--mitm-ca-certificate"
    else if a.arg_config = None && not a.arg_policy_session then
      Error
        "error: the following required arguments were not provided: \
         --config <PATH>"
    else Ok (Parsed a)
  in
  go argv

(* ---- readiness_io / stage_readiness / publish_readiness ---- *)

(* Neither the controller read nor runtime shutdown can wait
   for a stalled filesystem: the operation runs on a detached
   thread and the answer arrives over a oneshot channel. *)
let readiness_io operation =
  let mutex = Mutex.create () in
  let condition = Condition.create () in
  let slot = ref None in
  let worker () =
    let result =
      try operation ()
      with exn -> Error (Printexc.to_string exn)
    in
    Mutex.lock mutex;
    slot := Some result;
    Condition.signal condition;
    Mutex.unlock mutex
  in
  match Thread.create worker () with
  | exception exn -> Error (Printexc.to_string exn)
  | _thread ->
      Mutex.lock mutex;
      while !slot = None do
        Condition.wait condition mutex
      done;
      let result = Option.get !slot in
      Mutex.unlock mutex;
      result

type local_runtime = {
  local_http_addr : string;
  local_socks_addr : string option;
}

type staging_file = {
  staging_path : string;
  mutable staging_armed : bool;
}

type temp_path = { temp_path : string; mutable temp_armed : bool }

let drop_staging staging =
  if staging.staging_armed then begin
    staging.staging_armed <- false;
    try Unix.unlink staging.staging_path with Unix.Unix_error _ -> ()
  end

let drop_temp_path guard =
  if guard.temp_armed then begin
    guard.temp_armed <- false;
    try Unix.unlink guard.temp_path with Unix.Unix_error _ -> ()
  end

let keep_temp_path guard = guard.temp_armed <- false

(* Path::parent: None only for "" and root; a bare file name
   has parent Some(""). *)
let rust_parent path =
  if path = "" || path = "/" then None
  else
    let trimmed =
      let rec strip text =
        if String.length text > 1 && text.[String.length text - 1] = '/'
        then strip (String.sub text 0 (String.length text - 1))
        else text
      in
      strip path
    in
    match String.rindex_opt trimmed '/' with
    | None -> Some ""
    | Some 0 -> Some "/"
    | Some index -> Some (String.sub trimmed 0 index)

let staging_counter = ref 0

let create_staging_file parent =
  let rec attempt tries =
    if tries <= 0 then
      Error "create readiness staging file: too many collisions"
    else
      let name =
        incr staging_counter;
        Printf.sprintf ".tmp%d-%d-%d" (Unix.getpid ())
          !staging_counter
          (Random.int 0x3FFFFFFF)
      in
      let path =
        if parent = "" then name
        else if parent = "/" then "/" ^ name
        else parent ^ "/" ^ name
      in
      match
        Unix.openfile path
          [ Unix.O_WRONLY; Unix.O_CREAT; Unix.O_EXCL ]
          0o600
      with
      | fd -> Ok (path, fd)
      | exception Unix.Unix_error (Unix.EEXIST, _, _) ->
          attempt (tries - 1)
      | exception Unix.Unix_error (error, _, _) ->
          Error
            ("create readiness staging file: "
            ^ Unix.error_message error)
  in
  attempt 16

let stage_readiness ~local_runtime path socks_enabled =
  match local_runtime () with
  | None -> Error "missing proxy listeners"
  | Some local -> (
      match rust_parent path with
      | None -> Error "missing readiness directory"
      | Some parent ->
          let status =
            C.Jobject
              [ ("http_addr", C.Jstring local.local_http_addr);
                ( "socks_addr",
                  if socks_enabled then
                    C.json_of_option C.json_of_string
                      local.local_socks_addr
                  else C.Jnull ) ]
          in
          readiness_io (fun () ->
              create_staging_file parent >>= fun (staging_path, fd) ->
              let staging =
                { staging_path; staging_armed = true }
              in
              let bytes = C.json_to_string status in
              (* write_all: a partial write must not publish a
                 truncated readiness document (round 82). *)
              let rec write_all offset =
                if offset >= String.length bytes then Ok ()
                else
                  match
                    Unix.write_substring fd bytes offset
                      (String.length bytes - offset)
                  with
                  | 0 -> Error "failed to write whole buffer"
                  | written -> write_all (offset + written)
                  | exception Unix.Unix_error (error, _, _) ->
                      Error (Unix.error_message error)
              in
              match write_all 0 with
              | Error message ->
                  Unix.close fd;
                  drop_staging staging;
                  Error message
              | Ok () -> (
                  match Unix.fsync fd with
                  | exception Unix.Unix_error (error, _, _) ->
                      Unix.close fd;
                      drop_staging staging;
                      Error (Unix.error_message error)
                  | () ->
                      Unix.close fd;
                      Ok staging)))

(* Only take responsibility for cleanup after a successful,
   no-clobber link.  If the controller disconnected, the
   undelivered guard removes the marker. *)
let publish_readiness path staging =
  readiness_io (fun () ->
      match Unix.link staging.staging_path path with
      | exception Unix.Unix_error (error, _, _) ->
          drop_staging staging;
          Error
            ("publish readiness at a new path: "
            ^ Unix.error_message error)
      | () ->
          drop_staging staging;
          Ok { temp_path = path; temp_armed = true })

(* ---- Args::parse_config ---- *)

let is_absolute_path path =
  String.length path > 0 && path.[0] = '/'

let parse_config cfg args bytes =
  (if args.arg_strict then C.from_slice_strict bytes
   else C.from_slice bytes)
  >>= fun config ->
  if cfg.cfg_unix then
    match args.arg_policy_socket with
    | None -> Ok config
    | Some path ->
        if not (is_absolute_path path) then
          Error "--policy-socket requires an absolute path"
        else if
          config.C.static_constraints.C.constraint_allowlist_expansion_enabled
          <> Some true
        then
          Error
            "--policy-socket requires \
             constraints.allowlist_expansion_enabled = true"
        else if
          config.C.static_network.C.cfg_dangerously_allow_all_unix_sockets
          = Some true
          || C.allow_unix_sockets config.C.static_network <> []
        then
          (* An allowed socket could alias the policy socket
             after startup. *)
          Error
            "--policy-socket cannot be combined with workload Unix \
             socket grants"
        else Ok config
  else Ok config

(* ---- connect_policy ---- *)

type 'stream peer_credentials = {
  peer_uid : int;
  peer_pid : int option;
  peer_stream : 'stream;
}

let connect_policy ~connect ~peer_cred path =
  (* Upstream short-circuits: a relative path is refused with
     the absolute/symlink wording before canonicalize runs
     (round 82). *)
  if not (is_absolute_path path) then
    Error "callback path must be absolute without symlinks"
  else
  let canonical =
    try Ok (Unix.realpath path)
    with Unix.Unix_error (error, _, _) ->
      Error (Unix.error_message error)
  in
  canonical >>= fun canonical ->
  if canonical <> path then
    Error "callback path must be absolute without symlinks"
  else
    let metadata =
      try Ok (Unix.lstat path)
      with Unix.Unix_error (error, _, _) ->
        Error (Unix.error_message error)
    in
    metadata >>= fun metadata ->
    (match rust_parent path with
     | None | Some "" -> Error "callback parent missing"
     | Some parent -> Ok parent)
    >>= fun parent_path ->
    let parent =
      try Ok (Unix.stat parent_path)
      with Unix.Unix_error (error, _, _) ->
        Error (Unix.error_message error)
    in
    parent >>= fun parent ->
    if
      not
        (metadata.Unix.st_kind = Unix.S_SOCK
        && metadata.Unix.st_perm land 0o077 = 0
        && parent.Unix.st_kind = Unix.S_DIR
        && parent.Unix.st_perm land 0o077 = 0
        && parent.Unix.st_uid = metadata.Unix.st_uid)
    then
      Error
        "callback socket and directory must be private and have the \
         same owner"
    else
      connect path >>= fun stream ->
      peer_cred stream >>= fun cred ->
      if cred.peer_uid <> metadata.Unix.st_uid then
        Error "unexpected controller UID"
      else Ok { cred with peer_stream = stream }

(* ---- SocketPolicy ---- *)

type network_protocol =
  | Proto_http
  | Proto_https_connect
  | Proto_socks5_tcp
  | Proto_socks5_udp

let network_protocol_name = function
  | Proto_http -> "http"
  | Proto_https_connect -> "https_connect"
  | Proto_socks5_tcp -> "socks5_tcp"
  | Proto_socks5_udp -> "socks5_udp"

type policy_request = {
  request_host : string;
  request_port : int;
  request_protocol : network_protocol;
}

type network_decision = Decision_allow | Decision_deny of string

let decision_deny reason =
  Decision_deny (if reason = "" then "policy_denied" else reason)

type socket_policy = {
  policy_review_requests : bool;
  policy_controller_pid : int option;
  policy_path : string;
  policy_slots_available : int ref;
}

let socket_policy_new ~review_requests ~controller_pid ~path =
  { policy_review_requests = review_requests;
    policy_controller_pid = controller_pid; policy_path = path;
    policy_slots_available = ref C.socket_policy_slots }

type 'stream socket_policy_ops = {
  (* connect_policy + peer credentials for the fresh stream *)
  op_connect : string -> ('stream peer_credentials, string) result;
  op_write_all : 'stream -> string -> (unit, string) result;
  (* read_to_end over take(MAX_REPLY + 1) *)
  op_read_reply : 'stream -> int -> (string, string) result;
  op_with_timeout :
    'a. (unit -> ('a, string) result) -> [ `Done of ('a, string) result | `Timeout ];
}

let default_with_timeout operation = `Done (operation ())

(* Destination serialization: protocol/transaction skip-if-none,
   declaration order host, port, protocol, transaction. *)
let destination_json policy request transaction =
  let members =
    [ ("host", C.Jstring request.request_host);
      ("port", C.Jint (Int64.of_int request.request_port)) ]
  in
  let members =
    if policy.policy_controller_pid <> None || policy.policy_review_requests
    then
      members
      @ [ ( "protocol",
            C.Jstring (network_protocol_name request.request_protocol) ) ]
    else members
  in
  let members =
    match transaction with
    | None -> members
    | Some value -> members @ [ ("transaction", value) ]
  in
  C.json_to_string (C.Jobject members) ^ "\n"

let socket_policy_ask ops policy request transaction =
  (* Neither protocol permits UDP escalation. *)
  if
    request.request_protocol = Proto_socks5_udp
    || policy.policy_review_requests <> (transaction <> None)
  then decision_deny "not_allowed"
  else if !(policy.policy_slots_available) <= 0 then
    decision_deny "policy_busy"
  else begin
    decr policy.policy_slots_available;
    let exchange () =
      ops.op_connect policy.policy_path >>= fun cred ->
      (match policy.policy_controller_pid with
       | Some pid when cred.peer_pid <> Some pid ->
           Error "controller changed"
       | _ -> Ok ())
      >>= fun () ->
      let question = destination_json policy request transaction in
      ops.op_write_all cred.peer_stream question >>= fun () ->
      (* Require EOF after one answer, never accept a truncated
         "true" prefix. *)
      ops.op_read_reply cred.peer_stream (C.max_policy_reply_bytes + 1)
      >>= fun reply ->
      if String.length reply > C.max_policy_reply_bytes then
        Error "oversized policy reply"
      else if policy.policy_review_requests then
        (* An older destination-only engine cannot accidentally
           approve a transaction. *)
        Ok
          (match C.json_parse reply with
           | Ok (C.Jstring "allow_once") -> true
           | _ -> false)
      else
        match C.json_parse reply with
        | Ok (C.Jbool value) -> Ok value
        | Ok _ -> Error "invalid type: expected a boolean"
        | Error message -> Error message
    in
    let outcome =
      try ops.op_with_timeout exchange
      with exn -> `Done (Error (Printexc.to_string exn))
    in
    incr policy.policy_slots_available;
    match outcome with
    | `Done (Ok true) -> Decision_allow
    | `Done (Ok false) -> decision_deny "policy_denied"
    | `Done (Error _) -> decision_deny "policy_unavailable"
    | `Timeout -> decision_deny "policy_timeout"
  end

let socket_policy_decide ops policy request =
  socket_policy_ask ops policy request None

let socket_policy_reviews_requests policy = policy.policy_review_requests

let socket_policy_decide_transaction ops policy request transaction =
  socket_policy_ask ops policy request (Some transaction)

(* ---- StaticConfigReloader ---- *)

type 'state config_reloader = {
  reloader_source_label : unit -> string;
  reloader_maybe_reload : unit -> ('state option, string) result;
  reloader_reload_now : unit -> ('state, string) result;
}

let static_config_reloader state =
  { reloader_source_label =
      (fun () -> C.standalone_reloader_source_label);
    reloader_maybe_reload = (fun () -> Ok None);
    reloader_reload_now = (fun () -> Ok state) }

(* ---- Args::build_proxy ---- *)

type ('state, 'proxy) proxy_builder = {
  builder_state : 'state;
  builder_reloader : 'state config_reloader;
  builder_reserve_listeners : bool;
  builder_policy_decider : socket_policy option;
  builder_http_addr : socket_addr option;
  builder_socks_addr : socket_addr option;
}

type ('state, 'proxy, 'handle, 'lease) entry_ops = {
  op_tracing_init : unit -> unit;
  op_native_platform : string;
  op_validate_mitm_hooks :
    C.network_proxy_config -> (unit, string) result;
  op_make_config_state :
    C.network_proxy_config ->
    C.network_proxy_constraints ->
    string ->
    ('state, string) result;
  op_build_standalone :
    ('state, 'proxy) proxy_builder -> ('proxy, string) result;
  op_local_runtime : 'proxy -> local_runtime option;
  op_run_proxy : 'proxy -> ('handle, string) result;
  op_wait_handle : 'handle -> (unit, string) result;
  (* linux policy session: connect + handshake reads + lease *)
  op_connect_session :
    string -> ('lease * int option, string) result;
  op_read_u32 : 'lease -> (int, string) result;
  op_read_exact : 'lease -> int -> (string, string) result;
  op_handshake_timeout :
    'a. (unit -> ('a, string) result) -> [ `Done of ('a, string) result | `Timeout ];
  op_select_lease :
    'lease -> (unit -> (unit, string) result) -> (unit, string) result;
}

let build_proxy cfg ops args config controller_pid =
  let config =
    match (args.arg_mitm_ca_certificate, args.arg_mitm_ca_key) with
    | Some certificate_file, Some private_key_file ->
        { config with
          C.static_network =
            { config.C.static_network with
              C.cfg_mitm_ca =
                Some
                  { C.ca_certificate_file = certificate_file;
                    C.ca_private_key_file = private_key_file } } }
    | _ -> config
  in
  let network = config.C.static_network in
  if not (network.C.cfg_mitm || network.C.cfg_mitm_ca = None) then
    Error "CA override requires TLS interception in a policy"
  else
    let config =
      if args.arg_ignore_proxy_env then
        { config with
          C.static_network =
            { network with C.cfg_allow_upstream_proxy = false } }
      else config
    in
    let network = config.C.static_network in
    if not (args.arg_ready_file = None || network.C.cfg_enabled) then
      Error "disabled proxy cannot publish readiness"
    else if
      cfg.cfg_unix && args.arg_review_requests
      && network.C.cfg_allow_upstream_proxy
    then Error "request review requires direct transport"
    else if
      cfg.cfg_unix && args.arg_review_requests && network.C.cfg_mitm
      && network.C.cfg_mitm_ca = None
    then Error "reviewed TLS requires host-owned CA material"
    else
      (match
         C.build_state ~validate_mitm_hooks:ops.op_validate_mitm_hooks
           ~make_config_state:ops.op_make_config_state config
           ops.op_native_platform
       with
       | Error message ->
           Error
             ("failed to initialize network proxy policy: " ^ message)
       | Ok state -> Ok state)
      >>= fun state ->
      let builder =
        { builder_state = state;
          builder_reloader = static_config_reloader state;
          builder_reserve_listeners =
            args.arg_ready_file <> None || args.arg_http_addr <> None
            || args.arg_socks_addr <> None;
          builder_policy_decider =
            (if cfg.cfg_unix then
               Option.map
                 (fun path ->
                   socket_policy_new
                     ~review_requests:args.arg_review_requests
                     ~controller_pid ~path)
                 args.arg_policy_socket
             else None);
          builder_http_addr = args.arg_http_addr;
          builder_socks_addr = args.arg_socks_addr }
      in
      ops.op_build_standalone builder

(* ---- run / main ---- *)

let read_config_file path =
  let opened =
    try Ok (Unix.openfile path [ Unix.O_RDONLY ] 0)
    with Unix.Unix_error (error, _, _) ->
      Error
        (Printf.sprintf "failed to read network proxy config: %s: %s"
           path (Unix.error_message error))
  in
  opened >>= fun fd ->
  let buffer = Bytes.create (C.max_config_bytes + 1) in
  let rec fill offset =
    if offset > C.max_config_bytes then Ok offset
    else
      match
        Unix.read fd buffer offset (Bytes.length buffer - offset)
      with
      | 0 -> Ok offset
      | read -> fill (offset + read)
      | exception Unix.Unix_error (error, _, _) ->
          Error (Unix.error_message error)
  in
  let result = fill 0 in
  Unix.close fd;
  result >>= fun length ->
  if length > C.max_config_bytes then
    Error
      (Printf.sprintf "network proxy config exceeds %d bytes"
         C.max_config_bytes)
  else Ok (Bytes.sub_string buffer 0 length)

let run cfg ops args =
  let lease = ref None in
  let config_and_pid =
    match args.arg_config with
    | Some path ->
        read_config_file path >>= fun bytes ->
        (match parse_config cfg args bytes with
         | Ok config -> Ok config
         | Error message ->
             Error
               (Printf.sprintf "invalid network proxy config: %s: %s"
                  path message))
        >>= fun config -> Ok (config, None)
    | None ->
        if not cfg.cfg_linux then Error "missing --config"
        else
          (match args.arg_policy_socket with
           | None -> Error "missing policy socket"
           | Some path -> Ok path)
          >>= fun path ->
          if not (args.arg_policy_session && args.arg_strict) then
            Error "expected a strict policy session"
          else
            let handshake () =
              ops.op_connect_session path >>= fun (stream, peer_pid) ->
              (match peer_pid with
               | Some pid when pid > 0 -> Ok pid
               | _ -> Error "missing controller PID")
              >>= fun pid ->
              ops.op_read_u32 stream >>= fun size ->
              if size > C.max_config_bytes then
                Error "oversized session config"
              else
                ops.op_read_exact stream size >>= fun bytes ->
                (match C.json_parse bytes with
                 | Ok (C.Jarray [ C.Jstring document; reviews ]) ->
                     C.string_list reviews >>= fun reviews ->
                     Ok (document, reviews)
                 | Ok _ ->
                     Error
                       "invalid type: expected a [document, reviews] \
                        tuple"
                 | Error message -> Error message)
                >>= fun (document, reviews) ->
                parse_config cfg args document >>= fun config ->
                let config =
                  { config with
                    C.static_network =
                      { config.C.static_network with
                        C.cfg_review_domains = reviews } }
                in
                lease := Some stream;
                Ok (config, Some pid)
            in
            (match ops.op_handshake_timeout handshake with
             | `Done result -> result
             | `Timeout -> Error "deadline has elapsed")
  in
  config_and_pid >>= fun (config, controller_pid) ->
  let serve () =
    let socks_enabled = config.C.static_network.C.cfg_enable_socks5 in
    build_proxy cfg ops args config controller_pid >>= fun proxy ->
    (match args.arg_ready_file with
     | None -> Ok None
     | Some path ->
         stage_readiness
           ~local_runtime:(fun () -> ops.op_local_runtime proxy)
           path socks_enabled
         >>= fun staging -> Ok (Some (path, staging)))
    >>= fun ready ->
    ops.op_run_proxy proxy >>= fun handle ->
    (match ready with
     | None -> Ok None
     | Some (path, staging) ->
         publish_readiness path staging >>= fun marker ->
         Ok (Some marker))
    >>= fun marker ->
    let result = ops.op_wait_handle handle in
    (match marker with
     | Some guard -> drop_temp_path guard
     | None -> ());
    result
  in
  if cfg.cfg_linux then
    match !lease with
    | Some stream -> ops.op_select_lease stream serve
    | None -> serve ()
  else serve ()

let main cfg ops argv =
  ops.op_tracing_init ();
  match parse_args cfg argv with
  | Error message -> Error message
  | Ok (Help text) -> Ok (`Help text)
  | Ok (Parsed args) -> (
      match run cfg ops args with
      | Ok () -> Ok `Ran
      | Error message -> Error message)

let deepened_bodies =
  [ "Args::parse"; "parse_loopback_addr"; "readiness_io";
    "stage_readiness"; "publish_readiness"; "Args::parse_config";
    "connect_policy"; "SocketPolicy::decide";
    "SocketPolicy::reviews_requests";
    "SocketPolicy::decide_transaction"; "SocketPolicy::ask";
    "Args::build_proxy"; "StaticConfigReloader::source_label";
    "StaticConfigReloader::maybe_reload";
    "StaticConfigReloader::reload_now"; "main"; "run" ]

let deepened_count = List.length deepened_bodies
