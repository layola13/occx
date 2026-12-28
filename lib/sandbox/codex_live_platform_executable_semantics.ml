(* Live/platform executable-body deepening (2026-12-24).

   The completeness round registered the remaining 245
   live/platform bodies (network-proxy 75 +
   windows-sandbox-rs 170) as state/plan records in the
   six *_execution modules.  This module deepens the
   subset whose bodies are executable without a live
   listener or a Windows host -- codecs, table parsers,
   decision branches, naming/path assembly, error
   classification -- to real 1:1 OCaml semantics against
   upstream 52baeae.  Host effects (Win32 calls, COM,
   sockets, filesystem probes) enter as injected inputs
   exactly at the upstream call boundary, so branch
   order, guard conditions, constants and error wording
   are the upstream ones; the effect itself is still not
   claimed executed on this Linux host.  [deepened]
   lists every body deepened here by (upstream, fn);
   the selftest checks it is a subset of the 245 plans,
   so the registry accounting stays closed. *)

(* ---------- small helpers ---------- *)

let starts_with prefix s =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let ends_with suffix s =
  let n = String.length suffix and m = String.length s in
  m >= n && String.sub s (m - n) n = suffix

let contains_substring needle s =
  let n = String.length needle and m = String.length s in
  let rec go i =
    i + n <= m && (String.sub s i n = needle || go (i + 1))
  in
  n = 0 || go 0

let eq_ignore_ascii_case a b =
  String.lowercase_ascii a = String.lowercase_ascii b

let is_ascii_digit c = c >= '0' && c <= '9'
let is_ascii_hexdigit c =
  is_ascii_digit c
  || (c >= 'a' && c <= 'f')
  || (c >= 'A' && c <= 'F')

(* Windows PathBuf::join for the spellings these bodies
   build: a separator is inserted unless the base already
   ends with one. *)
let win_join base component =
  if base = "" then component
  else if ends_with "\\" base || ends_with "/" base then
    base ^ component
  else base ^ "\\" ^ component

let win_parent path =
  let rec last_sep i =
    if i < 0 then None
    else if path.[i] = '\\' || path.[i] = '/' then Some i
    else last_sep (i - 1)
  in
  match last_sep (String.length path - 1) with
  | None -> None
  | Some 0 -> Some (String.sub path 0 1)
  | Some i -> Some (String.sub path 0 i)

let win_file_name path =
  let trimmed =
    let rec strip s =
      if s <> "" && (ends_with "\\" s || ends_with "/" s) then
        strip (String.sub s 0 (String.length s - 1))
      else s
    in
    strip path
  in
  match win_parent trimmed with
  | None -> trimmed
  | Some parent ->
      String.sub trimmed (String.length parent + 1)
        (String.length trimmed - String.length parent - 1)

let win_components path =
  String.split_on_char '\\' path
  |> List.concat_map (String.split_on_char '/')
  |> List.filter (fun c -> c <> "")

let utf16_of_string s =
  List.init (String.length s) (fun i -> Char.code s.[i])

(* ---------- network-proxy/src/main.rs ---------- *)

type socket_addr =
  | V4 of (int * int * int * int) * int
  | V6 of int list * int (* 8 groups, port *)

let parse_port s =
  if s = "" || not (String.for_all is_ascii_digit s) then None
  else
    match int_of_string_opt s with
    | Some p when p <= 65535 -> Some p
    | _ -> None

let parse_ipv4 s =
  match String.split_on_char '.' s with
  | [ a; b; c; d ] ->
      let octet x =
        if x = "" || not (String.for_all is_ascii_digit x) then
          None
        else if String.length x > 1 && x.[0] = '0' then None
        else
          match int_of_string_opt x with
          | Some v when v <= 255 -> Some v
          | _ -> None
      in
      (match (octet a, octet b, octet c, octet d) with
       | Some a, Some b, Some c, Some d -> Some (a, b, c, d)
       | _ -> None)
  | _ -> None

let parse_ipv6_groups s =
  let group g =
    if g = "" || String.length g > 4
       || not (String.for_all is_ascii_hexdigit g)
    then None
    else int_of_string_opt ("0x" ^ g)
  in
  let parse_side side =
    if side = "" then Some []
    else
      let parts = String.split_on_char ':' side in
      let rec go acc = function
        | [] -> Some (List.rev acc)
        | p :: rest -> (
            match group p with
            | Some v -> go (v :: acc) rest
            | None -> None)
      in
      go [] parts
  in
  match String.split_on_char ':' s with
  | _ when contains_substring "::" s ->
      let idx =
        let rec find i =
          if i + 1 < String.length s && s.[i] = ':' && s.[i + 1] = ':'
          then i
          else find (i + 1)
        in
        find 0
      in
      let left = String.sub s 0 idx in
      let right =
        String.sub s (idx + 2) (String.length s - idx - 2)
      in
      if contains_substring "::" right then None
      else
        (match (parse_side left, parse_side right) with
         | Some l, Some r ->
             let missing = 8 - List.length l - List.length r in
             if missing < 1 then None
             else Some (l @ List.init missing (fun _ -> 0) @ r)
         | _ -> None)
  | parts ->
      if List.length parts <> 8 then None else parse_side s

let parse_socket_addr value =
  if starts_with "[" value then
    match String.index_opt value ']' with
    | Some close
      when close + 1 < String.length value
           && value.[close + 1] = ':' -> (
        let host = String.sub value 1 (close - 1) in
        let port_s =
          String.sub value (close + 2)
            (String.length value - close - 2)
        in
        match (parse_ipv6_groups host, parse_port port_s) with
        | Some groups, Some port -> Some (V6 (groups, port))
        | _ -> None)
    | _ -> None
  else
    match String.rindex_opt value ':' with
    | Some i -> (
        let host = String.sub value 0 i in
        let port_s =
          String.sub value (i + 1) (String.length value - i - 1)
        in
        match (parse_ipv4 host, parse_port port_s) with
        | Some ip, Some port -> Some (V4 (ip, port))
        | _ -> None)
    | None -> None

let socket_addr_is_loopback = function
  | V4 ((127, _, _, _), _) -> true
  | V4 _ -> false
  | V6 (groups, _) -> groups = [ 0; 0; 0; 0; 0; 0; 0; 1 ]

(* parse_loopback_addr: SocketAddr parse, then ensure!
   loopback.  The parse error is anyhow's; the ensure
   wording is verbatim. *)
let parse_loopback_addr value =
  match parse_socket_addr value with
  | None -> Error "invalid socket address syntax"
  | Some addr ->
      if socket_addr_is_loopback addr then Ok addr
      else Error "listener override must be loopback-only"

(* ---------- network-proxy/src/http_proxy.rs ---------- *)

(* forward_request_credential_destinations: scheme
   defaults to http, a "*" path-and-query (server-wide
   OPTIONS) becomes "/", and plaintext credential
   injection adds the normalized bare host.  The
   enabled probe is the injected host effect; its error
   propagates ([?] upstream). *)
let forward_request_credential_destinations ~scheme ~authority
    ~host ~path_and_query ~plaintext_enabled =
  let scheme = Option.value scheme ~default:"http" in
  let request_path =
    match path_and_query with
    | Some path when path <> "*" -> path
    | _ -> "/"
  in
  let destinations =
    [ Printf.sprintf "%s://%s%s" scheme authority request_path ]
  in
  match plaintext_enabled with
  | Error _ as err -> err
  | Ok true ->
      Ok
        (destinations
        @ [ Codex_domain_matcher.normalize_host host ])
  | Ok false -> Ok destinations

(* ---------- network-proxy/src/mitm.rs ---------- *)

type mitm_policy_decision =
  | Mitm_allow
  | Mitm_block of (int * string) (* status, body *)

(* mitm_blocking_response: Allow -> None, Block -> the
   response; evaluation error propagates. *)
let mitm_blocking_response decision =
  match decision with
  | Error _ as err -> err
  | Ok Mitm_allow -> Ok None
  | Ok (Mitm_block response) -> Ok (Some response)

(* ---------- network-proxy/src/windows_tcp_attribution.rs ---------- *)

(* MIB_TCPROW_OWNER_PID: six u32 fields; the table's
   row array follows the u32 count (offset 4). *)
let tcp_owner_row_size = 24
let tcp_owner_rows_offset = 4

type tcp_owner_row = {
  row_state : int;
  row_local_addr : int;
  row_local_port : int;
  row_remote_addr : int;
  row_remote_port : int;
  row_owning_pid : int;
}

let read_u32_le buf offset =
  Char.code buf.[offset]
  lor (Char.code buf.[offset + 1] lsl 8)
  lor (Char.code buf.[offset + 2] lsl 16)
  lor (Char.code buf.[offset + 3] lsl 24)

let io_invalid_data message = Error ("InvalidData: " ^ message)

(* parse_tcp_owner_rows: length guards in upstream
   order, checked multiply/add for the row extent. *)
let parse_tcp_owner_rows buffer byte_len =
  if byte_len > String.length buffer
     || byte_len < tcp_owner_rows_offset
  then io_invalid_data "invalid IPv4 TCP owner table length"
  else
    let row_count = read_u32_le buffer 0 in
    if row_count > (max_int - tcp_owner_rows_offset)
                   / tcp_owner_row_size
    then io_invalid_data "IPv4 TCP owner table length overflow"
    else
      let rows_byte_len =
        tcp_owner_rows_offset + (row_count * tcp_owner_row_size)
      in
      if rows_byte_len > byte_len then
        io_invalid_data "truncated IPv4 TCP owner table"
      else
        Ok
          (List.init row_count (fun i ->
               let base =
                 tcp_owner_rows_offset + (i * tcp_owner_row_size)
               in
               { row_state = read_u32_le buffer base;
                 row_local_addr = read_u32_le buffer (base + 4);
                 row_local_port = read_u32_le buffer (base + 8);
                 row_remote_addr = read_u32_le buffer (base + 12);
                 row_remote_port = read_u32_le buffer (base + 16);
                 row_owning_pid = read_u32_le buffer (base + 20) }))

(* ipv4_addr_matches: table_addr.to_ne_bytes() == octets;
   the table is read on a little-endian host. *)
let ipv4_addr_matches table_addr (a, b, c, d) =
  table_addr land 0xff = a
  && (table_addr lsr 8) land 0xff = b
  && (table_addr lsr 16) land 0xff = c
  && (table_addr lsr 24) land 0xff = d

(* tcp_port: u16::from_be(table_port as u16). *)
let tcp_port table_port =
  let p = table_port land 0xffff in
  ((p land 0xff) lsl 8) lor (p lsr 8)

(* client_row_matches: the row is the server side of the
   accepted connection, so local/remote are swapped
   against the accepted local/peer addrs. *)
let client_row_matches row ~accepted_local ~accepted_peer =
  let local_ip, local_port = accepted_local in
  let peer_ip, peer_port = accepted_peer in
  ipv4_addr_matches row.row_local_addr peer_ip
  && tcp_port row.row_local_port = peer_port
  && ipv4_addr_matches row.row_remote_addr local_ip
  && tcp_port row.row_remote_port = local_port

(* unique_client_process_id: exactly one matching row. *)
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
        "NotFound: accepted connection is absent from the IPv4 \
         TCP owner table"
  | [ row ] -> Ok row.row_owning_pid
  | _ ->
      io_invalid_data
        "accepted connection has multiple IPv4 TCP owner rows"

(* TOKEN_GROUPS on 64-bit: u32 count, padding, then
   SID_AND_ATTRIBUTES entries (pointer + u32 attributes
   + padding = 16 bytes) at offset 8. *)
let token_groups_offset = 8
let sid_and_attributes_size = 16

(* parse_token_groups: same guard shape as the TCP
   table parser, with its own wordings.  Returns
   (sid pointer value, attributes) per entry. *)
let parse_token_groups buffer byte_len =
  if byte_len > String.length buffer
     || byte_len < token_groups_offset
  then io_invalid_data "invalid restricting SID buffer length"
  else
    let group_count = read_u32_le buffer 0 in
    if group_count > (max_int - token_groups_offset)
                     / sid_and_attributes_size
    then io_invalid_data "restricting SID buffer length overflow"
    else
      let groups_byte_len =
        token_groups_offset
        + (group_count * sid_and_attributes_size)
      in
      if groups_byte_len > byte_len then
        io_invalid_data "truncated restricting SID buffer"
      else
        Ok
          (List.init group_count (fun i ->
               let base =
                 token_groups_offset
                 + (i * sid_and_attributes_size)
               in
               let sid_ptr =
                 Int64.logor
                   (Int64.of_int (read_u32_le buffer base))
                   (Int64.shift_left
                      (Int64.of_int (read_u32_le buffer (base + 4)))
                      32)
               in
               (sid_ptr, read_u32_le buffer (base + 8))))

(* aligned_buffer: zeroed usize words covering byte_len;
   an empty length from the API is InvalidData. *)
let aligned_buffer byte_len =
  if byte_len <= 0 then
    io_invalid_data "Windows API returned an empty buffer length"
  else
    let words = (byte_len + 7) / 8 in
    Ok (List.init words (fun _ -> 0))

(* owned_handle: a null handle is last_os_error with the
   operation as context. *)
let owned_handle handle operation =
  if handle = 0 then Error operation else Ok handle

(* sid_to_string over the binary SID ConvertSidToStringSidW
   consumes: revision, sub-authority count, 6-byte
   big-endian authority, little-endian u32 sub-authorities. *)
let sid_to_string bytes =
  let n = String.length bytes in
  if n < 8 then
    Error "convert proxy client restricting SID to string"
  else
    let revision = Char.code bytes.[0] in
    let count = Char.code bytes.[1] in
    if n < 8 + (4 * count) then
      Error "convert proxy client restricting SID to string"
    else
      let authority =
        let acc = ref 0L in
        for i = 2 to 7 do
          acc :=
            Int64.logor (Int64.shift_left !acc 8)
              (Int64.of_int (Char.code bytes.[i]))
        done;
        !acc
      in
      let subs =
        List.init count (fun i ->
            read_u32_le bytes (8 + (4 * i)))
      in
      Ok
        (Printf.sprintf "S-%d-%Ld%s" revision authority
           (String.concat ""
              (List.map (Printf.sprintf "-%d") subs)))

(* ---------- network-proxy/src/connect_policy.rs ---------- *)

(* ResolvedTargetsDenied::caused: walk the source chain. *)
let resolved_targets_denied_caused chain =
  List.exists (fun tag -> tag = "ResolvedTargetsDenied") chain

(* ---------- network-proxy/src/jwt_grant.rs ---------- *)

type resolved_jwt = {
  jwt_bearer : string;
  jwt_expires_at : int;
  jwt_generation : int64;
  jwt_lifecycle_generation : int64;
  jwt_lifecycle_changed_ok : bool;
}

(* ResolvedJwt::is_current / into_header_if_current:
   lifecycle readable, generation still the granted one,
   and expiry strictly in the future. *)
let resolved_jwt_is_current ~now jwt =
  jwt.jwt_lifecycle_changed_ok
  && jwt.jwt_generation = jwt.jwt_lifecycle_generation
  && jwt.jwt_expires_at > now

let into_header_if_current ~now jwt =
  if resolved_jwt_is_current ~now jwt then Some jwt.jwt_bearer
  else None

(* invalidate_access_token's generation transition:
   zero (revoked) stays zero; checked_add overflow
   revokes.  Generations are u64, modelled as int64
   bit patterns. *)
let invalidate_access_token_generation generation =
  if generation = 0L then 0L
  else if generation = -1L then 0L
  else Int64.add generation 1L

(* ---------- network-proxy/src/jwt_presentation.rs ---------- *)

let claim_expecting =
  "a JSON claim with unique keys and integer-only numbers"

type jwt_claim =
  | Claim_null
  | Claim_bool of bool
  | Claim_int of int64
  | Claim_str of string
  | Claim_seq of jwt_claim list

let visit_unit () = Ok Claim_null
let visit_bool value = Ok (Claim_bool value)

(* visit_i64: serde_json sends 0 to visit_u64, so a 0
   here is -0 and is rejected verbatim. *)
let visit_i64 value =
  if value = 0L then Error "negative zero in JWT claim"
  else Ok (Claim_int value)

let visit_u64 value = Ok (Claim_int value)
let visit_str value = Ok (Claim_str value)
let visit_seq values = Ok (Claim_seq values)

(* ---------- network-proxy/src/body_budget.rs ---------- *)

type retained_body = {
  retained_is_end_stream : bool;
  retained_size_hint : int * int option;
  retained_has_lease : bool;
}

(* RetainedBody::is_end_stream / size_hint delegate to
   the inner body unchanged. *)
let retained_is_end_stream body = body.retained_is_end_stream
let retained_size_hint body = body.retained_size_hint

type body_frame =
  | Data_frame of string * bool (* payload, lease attached *)
  | Trailers_frame
  | Frame_error of string

(* RetainedBody::poll_frame: data frames carry the lease
   when one was upgraded; every other outcome passes
   through untouched. *)
let retained_poll_frame body outcome =
  match outcome with
  | Some (Data_frame (payload, _)) ->
      Some (Data_frame (payload, body.retained_has_lease))
  | other -> other

(* ---------- network-proxy/src/config/standalone.rs ---------- *)

type static_proxy_config = {
  static_network_enabled : bool;
  static_mode_limited : bool;
  static_mitm : bool;
  static_mitm_hooks_nonempty : bool;
  static_has_constraints : bool;
}

(* normalize: mitm is forced on by limited mode or by
   any mitm hook. *)
let normalize_static_config config =
  { config with
    static_mitm =
      config.static_mitm || config.static_mode_limited
      || config.static_mitm_hooks_nonempty }

(* deserialize_document: the first unknown field path is
   reported; only a top-level "metadata" path is
   extensible, and only when allow_metadata. *)
let first_unknown_field ~allow_metadata unknown_paths =
  List.find_opt
    (fun path -> not (allow_metadata && path = "metadata"))
    unknown_paths

(* from_slice: metadata allowed, constraints optional,
   then normalize. *)
let static_config_from_slice ~unknown_paths config =
  match first_unknown_field ~allow_metadata:true unknown_paths with
  | Some path -> Error ("unknown field: " ^ path)
  | None -> Ok (normalize_static_config config)

(* from_slice_strict: metadata rejected, constraints
   required, trailing data rejected (deserializer.end),
   then normalize. *)
let static_config_from_slice_strict ~unknown_paths
    ~trailing_data config =
  match first_unknown_field ~allow_metadata:false unknown_paths with
  | Some path -> Error ("unknown field: " ^ path)
  | None ->
      if not config.static_has_constraints then
        Error "missing field `constraints`"
      else if trailing_data then Error "trailing characters"
      else Ok (normalize_static_config config)

(* build_state's enabled gate, verbatim. *)
let static_config_build_state_gate config =
  let config = normalize_static_config config in
  if config.static_network_enabled then Ok config
  else
    Error "standalone network proxy requires network.enabled = true"

(* ---------- windows-sandbox-rs/src/elevated/ipc_framed.rs ---------- *)

let base64_alphabet =
  "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

(* encode_bytes: STANDARD base64 with padding. *)
let encode_bytes data =
  let n = String.length data in
  let buf = Buffer.create ((n + 2) / 3 * 4) in
  let byte i = if i < n then Char.code data.[i] else 0 in
  let rec go i =
    if i < n then begin
      let a = byte i and b = byte (i + 1) and c = byte (i + 2) in
      Buffer.add_char buf base64_alphabet.[a lsr 2];
      Buffer.add_char buf
        base64_alphabet.[((a land 3) lsl 4) lor (b lsr 4)];
      Buffer.add_char buf
        (if i + 1 < n then
           base64_alphabet.[((b land 15) lsl 2) lor (c lsr 6)]
         else '=');
      Buffer.add_char buf
        (if i + 2 < n then base64_alphabet.[c land 63] else '=');
      go (i + 3)
    end
  in
  go 0;
  Buffer.contents buf

let base64_value c =
  match String.index_opt base64_alphabet c with
  | Some v -> Some v
  | None -> None

(* decode_bytes: STANDARD decode; invalid symbol and
   padding shapes are errors, never silently skipped. *)
let decode_bytes data =
  let n = String.length data in
  if n mod 4 <> 0 then Error "Invalid padding"
  else
    let padding =
      if n >= 2 && data.[n - 1] = '=' && data.[n - 2] = '=' then 2
      else if n >= 1 && data.[n - 1] = '=' then 1
      else 0
    in
    let rec validate i =
      if i >= n then Ok ()
      else if data.[i] = '=' then
        if i >= n - padding then validate (i + 1)
        else Error "Invalid padding"
      else
        match base64_value data.[i] with
        | Some _ -> validate (i + 1)
        | None ->
            Error
              (Printf.sprintf "Invalid byte %d, offset %d."
                 (Char.code data.[i]) i)
    in
    match validate 0 with
    | Error _ as err -> err
    | Ok () ->
        let value i =
          if data.[i] = '=' then 0
          else Option.get (base64_value data.[i])
        in
        let buf = Buffer.create (n / 4 * 3) in
        let rec go i =
          if i < n then begin
            let a = value i and b = value (i + 1) in
            let c = value (i + 2) and d = value (i + 3) in
            Buffer.add_char buf
              (Char.chr ((a lsl 2) lor (b lsr 4)));
            if i + 2 < n - padding then
              Buffer.add_char buf
                (Char.chr (((b land 15) lsl 4) lor (c lsr 2)));
            if i + 3 < n - padding then
              Buffer.add_char buf
                (Char.chr (((c land 3) lsl 6) lor d));
            go (i + 4)
          end
        in
        go 0;
        Ok (Buffer.contents buf)

(* ---------- windows-sandbox-rs/src/framed_io.rs ---------- *)

let max_frame_len = 8 * 1024 * 1024
let frame_poll_interval_ms = 5

(* write_frame: u32 little-endian length prefix, payload,
   flush; oversize bails before any write. *)
let write_frame payload =
  let len = String.length payload in
  if len > max_frame_len then
    Error (Printf.sprintf "frame too large: %d" len)
  else
    let header =
      String.init 4 (fun i ->
          Char.chr ((len lsr (8 * i)) land 0xff))
    in
    Ok (header ^ payload)

(* read_frame: EOF anywhere in the length prefix is
   Ok(None) upstream (read_exact UnexpectedEof); an
   oversize length bails; a truncated payload is the
   read_exact error.  Returns payload and the unread
   remainder. *)
let read_frame buffer =
  if String.length buffer < 4 then Ok None
  else
    let len = read_u32_le buffer 0 in
    if len > max_frame_len then
      Error (Printf.sprintf "frame too large: %d" len)
    else if String.length buffer < 4 + len then
      Error "failed to fill whole buffer"
    else
      Ok
        (Some
           ( String.sub buffer 4 len,
             String.sub buffer (4 + len)
               (String.length buffer - 4 - len) ))

type frame_wait_decision =
  | Frame_complete
  | Frame_too_large of int
  | Frame_timed_out
  | Frame_wait_ms of int
  | Frame_peek_failed

(* wait_for_complete_frame's loop decision for one
   PeekNamedPipe result: complete only when the whole
   frame is buffered, oversize is InvalidData at once,
   otherwise sleep min(remaining, 5ms) and re-peek. *)
let wait_for_complete_frame_step ~peek_ok ~bytes_read
    ~total_available ~len_buf ~remaining_ms =
  if not peek_ok then Frame_peek_failed
  else if bytes_read = 4 then
    let frame_len = read_u32_le len_buf 0 in
    if frame_len > max_frame_len then Frame_too_large frame_len
    else if total_available >= 4 + frame_len then Frame_complete
    else if remaining_ms <= 0 then Frame_timed_out
    else Frame_wait_ms (min remaining_ms frame_poll_interval_ms)
  else if remaining_ms <= 0 then Frame_timed_out
  else Frame_wait_ms (min remaining_ms frame_poll_interval_ms)

let frame_wait_error = function
  | Frame_too_large len ->
      Some
        (Printf.sprintf "InvalidData: frame too large: %d" len)
  | Frame_timed_out ->
      Some "TimedOut: timed out waiting for a complete IPC frame"
  | Frame_complete | Frame_wait_ms _ | Frame_peek_failed -> None

(* ---------- windows-sandbox-rs/src/elevated/runner_client.rs ---------- *)

let error_account_disabled = 1331
let error_logon_failure = 1326
let error_no_such_logon_session = 1312
let error_service_already_running = 1056

(* is_refreshable_windows_error. *)
let is_refreshable_windows_error code =
  code = error_account_disabled || code = error_logon_failure
  || code = error_no_such_logon_session

(* command_targets_windows_apps: any path component of
   argv[0] is WindowsApps, ASCII case-insensitive. *)
let command_targets_windows_apps command =
  match command with
  | [] -> false
  | program :: _ ->
      List.exists
        (fun component ->
          eq_ignore_ascii_case component "WindowsApps")
        (win_components program)

type runner_error_shape =
  | Runner_logon_error of int
  | Runner_startup_error of string * int option
  | Runner_other_error

(* is_refreshable_sandbox_creds_error: a logon error with
   a refreshable code, or a SpawnChild startup error
   whose code is refreshable -- except 1312 for a
   WindowsApps command, which password rotation cannot
   fix. *)
let is_refreshable_sandbox_creds_error error command =
  match error with
  | Runner_logon_error code -> is_refreshable_windows_error code
  | Runner_startup_error (stage, code) ->
      stage = "SpawnChild"
      && (match code with
          | Some code ->
              is_refreshable_windows_error code
              && (code <> error_no_such_logon_session
                  || not (command_targets_windows_apps command))
          | None -> false)
  | Runner_other_error -> false

(* retry_runner_spawn_once's branch selection: already-
   running retries with the same creds, refreshable
   rotates creds first, anything else propagates. *)
type runner_retry_decision =
  | Retry_same_creds
  | Retry_refreshed_creds
  | Propagate_runner_error

let runner_retry_decision error command =
  match error with
  | Runner_logon_error code
    when code = error_service_already_running ->
      Retry_same_creds
  | _ ->
      if is_refreshable_sandbox_creds_error error command then
        Retry_refreshed_creds
      else Propagate_runner_error

(* ---------- windows-sandbox-rs/src/helper_materialization.rs ---------- *)

let dev_build_version_sentinel = "0.0.0"
let command_runner_exe = "codex-command-runner.exe"
let bin_dirname = "bin"
let resources_dirname = "codex-resources"

(* helper_bin_dir: sandbox_bin_dir(codex_home). *)
let helper_bin_dir codex_home = win_join codex_home ".sandbox-bin"

(* materialized_file_name. *)
let materialized_file_name suffix =
  Printf.sprintf "codex-command-runner-%s.exe" suffix

(* dev_build_suffix: "<len>-<mtime secs hex>", with the
   three context wordings in upstream order.  Metadata
   and mtime enter as the host results. *)
let dev_build_suffix ~source ~metadata_len ~mtime_secs =
  match metadata_len with
  | None ->
      Error
        (Printf.sprintf "read helper source metadata %s" source)
  | Some len -> (
      match mtime_secs with
      | None ->
          Error
            (Printf.sprintf "read helper source mtime %s" source)
      | Some secs when secs < 0 ->
          Error
            (Printf.sprintf "convert helper source mtime %s"
               source)
      | Some secs -> Ok (Printf.sprintf "%d-%x" len secs))

(* helper_version_suffix: the dev sentinel version falls
   back to the source-derived suffix. *)
let helper_version_suffix ~version ~source ~metadata_len
    ~mtime_secs =
  if version = dev_build_version_sentinel then
    dev_build_suffix ~source ~metadata_len ~mtime_secs
  else Ok version

(* bundled_executable_path_for_exe: direct sibling, then
   bin/../codex-resources, then ./codex-resources; on a
   miss the whole search retries beside the canonical
   exe (installer bin junctions). *)
let bundled_executable_path_for_exe ~is_file ~canonicalize exe
    file_name =
  let find exe =
    match win_parent exe with
    | None -> None
    | Some dir ->
        let direct = win_join dir file_name in
        if is_file direct then Some direct
        else if win_file_name dir = bin_dirname then
          match win_parent dir with
          | Some package_dir ->
              let candidate =
                win_join
                  (win_join package_dir resources_dirname)
                  file_name
              in
              if is_file candidate then Some candidate
              else
                let resource =
                  win_join (win_join dir resources_dirname)
                    file_name
                in
                if is_file resource then Some resource else None
          | None -> None
        else
          let resource =
            win_join (win_join dir resources_dirname) file_name
          in
          if is_file resource then Some resource else None
  in
  match find exe with
  | Some _ as found -> found
  | None -> (
      match canonicalize exe with
      | Some real -> find real
      | None -> None)

(* sibling_source_path's failure wording. *)
let sibling_source_path ~is_file ~canonicalize exe =
  match
    bundled_executable_path_for_exe ~is_file ~canonicalize exe
      command_runner_exe
  with
  | Some path -> Ok path
  | None ->
      Error
        (Printf.sprintf
           "helper not found next to current executable or \
            under %s: %s"
           resources_dirname exe)

(* legacy_lookup: bundled candidate or the bare name
   (PATH lookup by the spawner). *)
let legacy_lookup ~is_file ~canonicalize current_exe =
  match current_exe with
  | Some exe -> (
      match
        bundled_executable_path_for_exe ~is_file ~canonicalize
          exe command_runner_exe
      with
      | Some candidate -> candidate
      | None -> command_runner_exe)
  | None -> command_runner_exe

(* ---------- windows-sandbox-rs/src/wfp_setup.rs ---------- *)

type panic_payload =
  | Panic_string of string
  | Panic_str of string
  | Panic_other

(* panic_payload_to_string: String, then &'static str,
   then the unknown-payload wording. *)
let panic_payload_to_string = function
  | Panic_string message -> message
  | Panic_str message -> message
  | Panic_other -> "unknown panic payload"

(* ---------- windows-sandbox-rs/src/desktop.rs ---------- *)

let private_desktop_prefix = "CodexSandboxDesktop-"

(* open_private's name gate: prefix plus a 1..=32 char
   ASCII-hex nonce, nothing else. *)
let private_desktop_name_valid name =
  if not (starts_with private_desktop_prefix name) then false
  else
    let nonce =
      String.sub name (String.length private_desktop_prefix)
        (String.length name - String.length private_desktop_prefix)
    in
    nonce <> "" && String.length nonce <= 32
    && String.for_all is_ascii_hexdigit nonce

let open_private_name_gate name =
  if private_desktop_name_valid name then Ok name
  else Error "invalid private desktop name"

(* from_private_desktop's startup name: window station,
   backslash, desktop name, NUL -- as UTF-16 units. *)
let startup_info_desktop_name ~window_station ~desktop_name =
  window_station @ [ Char.code '\\' ]
  @ utf16_of_string desktop_name @ [ 0 ]

(* user_object_name's tail: UOI_NAME size is bytes
   including the terminator; the buffer is ceil(bytes/2)
   units and must end in a single popped NUL with a
   non-empty name before it. *)
let user_object_name_buffer_len byte_len = (byte_len + 1) / 2

let user_object_name_validate units =
  match List.rev units with
  | 0 :: rest when rest <> [] -> Ok (List.rev rest)
  | _ -> Error "invalid user object name"

(* current_window_station_name: user_object_name with
   the "get window station name" context. *)
let current_window_station_name units =
  match units with
  | Error _ -> Error "get window station name"
  | Ok units -> user_object_name_validate units

(* ---------- windows-sandbox-rs/src/no_reparse_dir.rs ---------- *)

(* is_disk_volume: \Device\HarddiskVolume<digits> only,
   prefix ASCII case-insensitive, no subpath. *)
let is_disk_volume target =
  let prefix = "\\Device\\HarddiskVolume" in
  let prefix_len = String.length prefix in
  if List.length target < prefix_len then false
  else
    let head, number =
      let rec split i acc = function
        | rest when i = 0 -> (List.rev acc, rest)
        | [] -> (List.rev acc, [])
        | u :: rest -> split (i - 1) (u :: acc) rest
      in
      split prefix_len [] target
    in
    List.for_all2
      (fun unit expected ->
        unit < 128
        && Char.lowercase_ascii (Char.chr unit)
           = Char.lowercase_ascii (Char.chr expected))
      head (utf16_of_string prefix)
    && number <> []
    && List.for_all
         (fun unit ->
           unit >= Char.code '0' && unit <= Char.code '9')
         number

(* local_directory_nt_path's assembly after QueryDosDeviceW:
   a verbatim-disk prefix shifts the drive offset by 4,
   the resolved device must be a disk volume, the rest
   of the path is appended with '/' rewritten to '\\',
   NUL-terminated.  The device resolution itself is the
   injected host result. *)
let local_directory_nt_path ~path ~resolved_device =
  let source_offset =
    if starts_with "\\\\?\\" path then 4 else 0
  in
  match resolved_device with
  | None -> Error "resolve directory drive"
  | Some device ->
      let device_units = utf16_of_string device in
      if not (is_disk_volume device_units) then
        Error "directory drive must resolve directly to a disk volume"
      else
        let rest =
          String.sub path (source_offset + 2)
            (String.length path - source_offset - 2)
        in
        let rest_units =
          List.map
            (fun unit ->
              if unit = Char.code '/' then Char.code '\\'
              else unit)
            (utf16_of_string rest)
        in
        Ok (device_units @ rest_units @ [ 0 ])

(* ---------- windows-sandbox-rs/src/uninstall_windows/processes.rs ---------- *)

(* is_sandbox_user: a null SID is never a sandbox user. *)
let is_sandbox_user ~sid ~user_sids =
  match sid with
  | None -> false
  | Some sid -> List.exists (fun user -> user = sid) user_sids

(* ---------- windows-sandbox-rs/src/bin/managed_deny_probe/win.rs ---------- *)

(* access_was_denied: PermissionDenied kind or raw 5. *)
let access_was_denied ~kind ~raw_os_error =
  kind = "PermissionDenied" || raw_os_error = Some 5

(* ---------- windows-sandbox-rs/src/acl.rs ---------- *)

let object_inherit_ace_flag = 0x01
let inherit_only_ace = 0x08
let inherited_ace = 0x10
let access_allowed_ace_type = 0
let access_denied_ace_type = 1
let generic_read_mask = 0x80000000
let generic_write_mask = 0x40000000
let generic_execute_mask = 0x20000000
let generic_all_mask = 0x10000000
let file_generic_read = 0x00120089
let file_generic_write = 0x00120116
let file_generic_execute = 0x001200a0
let file_all_access = 0x001f01ff

(* STANDARD_USER_MUTATION_MASK components. *)
let standard_user_mutation_mask =
  0x0002 (* FILE_WRITE_DATA *)
  lor 0x0004 (* FILE_APPEND_DATA *)
  lor 0x0010 (* FILE_WRITE_EA *)
  lor 0x0100 (* FILE_WRITE_ATTRIBUTES *)
  lor 0x00010000 (* DELETE *)
  lor 0x0040 (* FILE_DELETE_CHILD *)
  lor 0x00040000 (* WRITE_DAC *)
  lor 0x00080000 (* WRITE_OWNER *)

type ace_scope =
  | Ace_effective
  | Ace_explicit
  | Ace_effective_or_child_file

type ace = {
  ace_type : int;
  ace_flags : int;
  ace_mask : int;
  ace_sid : string;
}

(* MapGenericMask with the file GENERIC_MAPPING. *)
let map_generic_mask mask =
  let mapped = ref (mask land lnot 0xf0000000) in
  if mask land generic_read_mask <> 0 then
    mapped := !mapped lor file_generic_read;
  if mask land generic_write_mask <> 0 then
    mapped := !mapped lor file_generic_write;
  if mask land generic_execute_mask <> 0 then
    mapped := !mapped lor file_generic_execute;
  if mask land generic_all_mask <> 0 then
    mapped := !mapped lor file_all_access;
  !mapped

(* dacl_mask_allows_with_scope over a fetched DACL:
   null DACL allows nothing here (the standard-user
   wrapper below treats null separately), only allow
   ACEs count, inherit-only ACEs count only for a
   directly inherited child file, explicit scope skips
   inherited ACEs, generic bits are mapped before the
   all/any mask test. *)
let dacl_mask_allows_with_scope dacl sids desired_mask
    require_all_bits scope =
  match dacl with
  | None -> false
  | Some aces ->
      List.exists
        (fun ace ->
          ace.ace_type = access_allowed_ace_type
          && not
               (ace.ace_flags land inherit_only_ace <> 0
                && (scope <> Ace_effective_or_child_file
                    || ace.ace_flags land object_inherit_ace_flag
                       = 0))
          && not
               (scope = Ace_explicit
                && ace.ace_flags land inherited_ace <> 0)
          && List.mem ace.ace_sid sids
          &&
          let mask = map_generic_mask ace.ace_mask in
          if require_all_bits then
            mask land desired_mask = desired_mask
          else mask land desired_mask <> 0)
        aces

(* path_mask_allows_with_scope: fetch, test, free; the
   fetch result is the injected host boundary. *)
let path_mask_allows_with_scope ~dacl sids desired_mask
    require_all_bits scope =
  match dacl with
  | Error _ as err -> err
  | Ok dacl ->
      Ok
        (dacl_mask_allows_with_scope dacl sids desired_mask
           require_all_bits scope)

let standard_user_sids = [ "Users"; "Authenticated Users"; "Everyone" ]

(* path_has_standard_user_mutation_allow_with_scope: a
   null DACL means everyone can mutate (true), an
   invalid DACL is an error naming the path, otherwise
   any mutation bit for a broad standard-user principal
   counts; deny ACEs are deliberately not evaluated. *)
let path_has_standard_user_mutation_allow_with_scope ~path
    ~dacl ~dacl_valid scope =
  match dacl with
  | Error _ as err -> err
  | Ok None -> Ok true
  | Ok (Some aces) ->
      if not dacl_valid then
        Error (Printf.sprintf "invalid DACL for %s" path)
      else
        Ok
          (dacl_mask_allows_with_scope (Some aces)
             standard_user_sids standard_user_mutation_mask
             false scope)

(* ---------- windows-sandbox-rs/src/spawn_prep.rs ---------- *)

let normalize_win_path path =
  let path =
    String.map (fun c -> if c = '/' then '\\' else c) path
  in
  let trimmed =
    let rec strip s =
      if String.length s > 3 && ends_with "\\" s then
        strip (String.sub s 0 (String.length s - 1))
      else s
    in
    strip path
  in
  String.lowercase_ascii trimmed

(* workspace_write_root_contains_path shape: the root
   itself or a descendant at a component boundary. *)
let win_root_contains_path root path =
  let root = normalize_win_path root in
  let path = normalize_win_path path in
  path = root || starts_with (root ^ "\\") path

let win_root_overlaps_path root path =
  win_root_contains_path root path
  || win_root_contains_path path root

let win_root_specificity root =
  String.length (normalize_win_path root)

type root_capability = {
  capability_root : string;
  capability_sid : string;
}

(* matching_root_capability: the most specific containing
   root; max_by_key keeps the last maximum on ties. *)
let matching_root_capability path root_sids =
  List.fold_left
    (fun best candidate ->
      if not (win_root_contains_path candidate.capability_root path)
      then best
      else
        match best with
        | None -> Some candidate
        | Some current ->
            if
              win_root_specificity candidate.capability_root
              >= win_root_specificity current.capability_root
            then Some candidate
            else best)
    None root_sids

(* deny_root_capabilities_for_path: overlapping roots, or
   every root when none overlap (deny by default). *)
let deny_root_capabilities_for_path path root_sids =
  let matching =
    List.filter
      (fun root ->
        win_root_overlaps_path root.capability_root path)
      root_sids
  in
  if matching = [] then root_sids else matching

(* root_capability_sids: sort by canonical root, drop
   adjacent canonical duplicates, then mint each SID;
   a minting error propagates in root order. *)
let root_capability_sids ~canonicalize ~sid_for_root roots =
  let sorted =
    List.stable_sort
      (fun a b -> String.compare (canonicalize a) (canonicalize b))
      roots
  in
  let deduped =
    List.fold_left
      (fun acc root ->
        match acc with
        | previous :: _ when canonicalize previous = canonicalize root
          ->
            acc
        | _ -> root :: acc)
      [] sorted
    |> List.rev
  in
  let rec go acc = function
    | [] -> Ok (List.rev acc)
    | root :: rest -> (
        match sid_for_root root with
        | Error _ as err -> err
        | Ok sid ->
            go
              ({ capability_root = root; capability_sid = sid }
               :: acc)
              rest)
  in
  go [] deduped

(* legacy_session_capability_roots: write-capability
   sessions use the effective write roots, others the
   plain allow paths. *)
let legacy_session_capability_roots
    ~uses_write_capabilities_for_cwd ~allow_paths
    ~effective_write_roots =
  if uses_write_capabilities_for_cwd then effective_write_roots
  else allow_paths

(* allow_null_device_for_workspace_write's guard. *)
let allow_null_device_for_workspace_write is_workspace_write =
  is_workspace_write

(* ---------- windows-sandbox-rs/src/app_package.rs ---------- *)

let offline_username = "CodexSandboxOffline"
let online_username = "CodexSandboxOnline"
let app_core_runner_alias = "codex-core-command-runner.exe"

type sandbox_runtime_account =
  | Account_offline
  | Account_online

let sandbox_runtime_account_username = function
  | Account_offline -> offline_username
  | Account_online -> online_username

(* registered_runner_alias's account classification,
   ASCII case-insensitive, wording verbatim. *)
let registered_runner_account sandbox_username =
  if eq_ignore_ascii_case sandbox_username offline_username then
    Ok Account_offline
  else if eq_ignore_ascii_case sandbox_username online_username
  then Ok Account_online
  else
    Error "app runtime registration requires a managed sandbox account"

type installation_record_shape = {
  record_user_sid : string;
  record_codex_home : string;
  record_retiring : bool;
  record_ready_for_package : bool;
}

(* authorize_runner_receipt: owner, home, retiring,
   readiness -- checked in that order, wordings verbatim. *)
let authorize_runner_receipt record ~owner ~codex_home =
  if record.record_user_sid <> owner then
    Error "registered Core setup belongs to another owner"
  else if record.record_codex_home <> codex_home then
    Error "registered Core setup belongs to another Codex home"
  else if record.record_retiring then
    Error "registered Core setup is being removed"
  else if not record.record_ready_for_package then
    Error
      "registered Core setup is not complete for the installed \
       app; retry sandbox setup"
  else Ok ()

(* check_registration: no package or no record is false,
   never an error; otherwise home must match and the
   caller's check must hold. *)
let check_registration ~package ~record_home ~home ~check =
  match (package, record_home) with
  | None, _ | _, None -> Ok false
  | Some _, Some record_home -> Ok (record_home = home && check)

let win_path_is_absolute path =
  (String.length path >= 3
   && path.[1] = ':'
   && (path.[2] = '\\' || path.[2] = '/'))
  || starts_with "\\\\" path

(* registered_runner_alias's tail validation: account
   entry SID still matches, alias present, absolute,
   and named exactly the runner alias. *)
let registered_runner_alias_tail ~entry_user_sid ~resolved_sid
    ~alias_path =
  if entry_user_sid <> resolved_sid then
    Error "managed runtime account changed; retry setup"
  else
    match alias_path with
    | None ->
        Error "registered Core alias is not ready; retry setup"
    | Some path ->
        if
          win_path_is_absolute path
          && win_file_name path = app_core_runner_alias
        then Ok path
        else
          Error "registered Core setup contains an invalid alias"

(* ---------- windows-sandbox-rs/src/runtime_ownership.rs ---------- *)

type setup_runtime =
  | Runtime_legacy
  | Runtime_registered

(* SetupRuntime::is_legacy. *)
let setup_runtime_is_legacy runtime = runtime = Runtime_legacy

(* ---------- windows-sandbox-rs/src/setup_error.rs + setup.rs ---------- *)

type setup_failure = {
  failure_code : string;
  failure_message : string;
}

(* SetupFailure::from_report / Display. *)
let setup_failure_from_report code message =
  { failure_code = code; failure_message = message }

let setup_failure_display failure =
  Printf.sprintf "%s: %s" failure.failure_code
    failure.failure_message

type shared_setup_error = {
  shared_code : string option;
  shared_message : string;
}

(* SharedSetupError::from_error / into_error roundtrip:
   a typed failure keeps its code, anything else keeps
   only the formatted message. *)
let shared_setup_error_from_error extracted formatted =
  match extracted with
  | Some failure ->
      { shared_code = Some failure.failure_code;
        shared_message = failure.failure_message }
  | None -> { shared_code = None; shared_message = formatted }

let shared_setup_error_into_error shared =
  match shared.shared_code with
  | Some code ->
      Error
        (setup_failure_display
           { failure_code = code;
             failure_message = shared.shared_message })
  | None -> Error shared.shared_message

(* ---------- windows-sandbox-rs/src/provisioning_client.rs ---------- *)

let error_broken_pipe = 109
let error_no_data = 232
let error_pipe_not_connected = 233

type service_exchange_decision =
  | Exchange_passthrough
  | Exchange_unavailable
  | Exchange_raise of string (* setup error code *)

(* service_exchange_error: only transport-shaped io
   errors classify; unregistered callers see Unavailable,
   registered-core callers get the typed failure. *)
let service_exchange_error ~kind ~raw_os_error ~registered_core =
  let code =
    match kind with
    | "TimedOut" -> Some "registered_service_timed_out"
    | "UnexpectedEof" -> Some "registered_service_pipe_closed"
    | _ -> (
        match raw_os_error with
        | Some code
          when code = error_broken_pipe || code = error_no_data
               || code = error_pipe_not_connected ->
            Some "registered_service_pipe_closed"
        | _ -> None)
  in
  match code with
  | None -> Exchange_passthrough
  | Some code ->
      if registered_core then Exchange_raise code
      else Exchange_unavailable

(* ---------- windows-sandbox-rs/src/setup_provisioning/firewall.rs ---------- *)

(* validate_local_policy_modify_result: COM failure,
   S_FALSE partial answer, and ineffective modify state
   are three distinct failures; S_OK + OK passes.  The
   Debug spellings enter as host-formatted inputs. *)
let validate_local_policy_modify_result ~hresult ~hresult_debug
    ~modify_state_ok ~modify_state_debug =
  if hresult < 0 then
    Error
      ( "helper_firewall_policy_access_failed",
        Printf.sprintf
          "INetFwPolicy2::LocalPolicyModifyState failed: %s"
          hresult_debug )
  else if hresult <> 0 then
    Error
      ( "helper_firewall_policy_ineffective",
        Printf.sprintf
          "local firewall policy modifications do not apply to \
           every current profile: LocalPolicyModifyState \
           result=%s"
          hresult_debug )
  else if modify_state_ok then Ok ()
  else
    Error
      ( "helper_firewall_policy_ineffective",
        Printf.sprintf
          "local firewall policy modifications will not take \
           effect: LocalPolicyModifyState=%s"
          modify_state_debug )

(* remove_rule_if_present: absent is success with no log;
   present removes then logs, removal failure is typed. *)
let remove_rule_if_present ~present ~remove_result internal_name =
  if not present then Ok []
  else
    match remove_result with
    | Error debug ->
        Error
          ( "helper_firewall_rule_create_or_add_failed",
            Printf.sprintf "Rules::Remove failed for %s: %s"
              internal_name debug )
    | Ok () ->
        Ok
          [ Printf.sprintf "firewall rule removed name=%s"
              internal_name ]

type block_rule_spec = {
  rule_internal_name : string;
  rule_friendly_desc : string;
  rule_direction : int;
  rule_protocol : int;
  rule_local_user_spec : string;
  rule_offline_sid : string;
  rule_remote_addresses : string option;
  rule_remote_ports : string option;
}

(* configure_rule_network_scope: protocol, remote
   addresses (default "*"), remote ports only when set,
   in that order; each setter failure is typed with its
   own wording. *)
let configure_rule_network_scope spec =
  [ ("SetProtocol", string_of_int spec.rule_protocol);
    ( "SetRemoteAddresses",
      Option.value spec.rule_remote_addresses ~default:"*" ) ]
  @ (match spec.rule_remote_ports with
     | Some ports -> [ ("SetRemotePorts", ports) ]
     | None -> [])

let configure_rule_setter_error setter debug =
  ( "helper_firewall_rule_create_or_add_failed",
    Printf.sprintf "%s failed: %s" setter debug )

(* configure_rule's read-back verification. *)
let configure_rule_verify_scope spec actual =
  if contains_substring spec.rule_offline_sid actual then Ok ()
  else
    Error
      ( "helper_firewall_rule_verify_failed",
        Printf.sprintf
          "offline firewall rule user scope mismatch: expected \
           SID %s, got %s"
          spec.rule_offline_sid actual )

(* ensure_block_rule's configured log line. *)
let ensure_block_rule_log_line spec =
  Printf.sprintf
    "firewall rule configured name=%s protocol=%d \
     RemoteAddresses=%s RemotePorts=%s \
     LocalUserAuthorizedList=%s"
    spec.rule_internal_name spec.rule_protocol
    (Option.value spec.rule_remote_addresses ~default:"*")
    (Option.value spec.rule_remote_ports ~default:"*")
    spec.rule_local_user_spec

(* ---------- deepened registry ---------- *)

(* Every body deepened above, by upstream path and exact
   fn name.  The selftest asserts this list is a subset
   of the 245 registered plans and has no duplicates. *)
let deepened =
  [ ("network-proxy/src/main.rs", "parse_loopback_addr");
    ("network-proxy/src/http_proxy.rs", "forward_request_credential_destinations");
    ("network-proxy/src/mitm.rs", "mitm_blocking_response");
    ("network-proxy/src/windows_tcp_attribution.rs", "parse_tcp_owner_rows");
    ("network-proxy/src/windows_tcp_attribution.rs", "ipv4_addr_matches");
    ("network-proxy/src/windows_tcp_attribution.rs", "parse_token_groups");
    ("network-proxy/src/windows_tcp_attribution.rs", "aligned_buffer");
    ("network-proxy/src/windows_tcp_attribution.rs", "owned_handle");
    ("network-proxy/src/windows_tcp_attribution.rs", "sid_to_string");
    ("network-proxy/src/connect_policy.rs", "caused");
    ("network-proxy/src/jwt_grant.rs", "into_header_if_current");
    ("network-proxy/src/jwt_grant.rs", "invalidate_access_token");
    ("network-proxy/src/jwt_presentation.rs", "expecting");
    ("network-proxy/src/jwt_presentation.rs", "visit_unit");
    ("network-proxy/src/jwt_presentation.rs", "visit_bool");
    ("network-proxy/src/jwt_presentation.rs", "visit_i64");
    ("network-proxy/src/jwt_presentation.rs", "visit_u64");
    ("network-proxy/src/jwt_presentation.rs", "visit_str");
    ("network-proxy/src/jwt_presentation.rs", "visit_seq");
    ("network-proxy/src/body_budget.rs", "is_end_stream");
    ("network-proxy/src/body_budget.rs", "size_hint");
    ("network-proxy/src/body_budget.rs", "poll_frame");
    ("network-proxy/src/config/standalone.rs", "from_slice");
    ("network-proxy/src/config/standalone.rs", "from_slice_strict");
    ("windows-sandbox-rs/src/elevated/ipc_framed.rs", "encode_bytes");
    ("windows-sandbox-rs/src/elevated/ipc_framed.rs", "decode_bytes");
    ("windows-sandbox-rs/src/elevated/ipc_framed.rs", "read_frame");
    ("windows-sandbox-rs/src/framed_io.rs", "wait_for_complete_frame");
    ("windows-sandbox-rs/src/elevated/runner_client.rs", "is_refreshable_windows_error");
    ("windows-sandbox-rs/src/elevated/runner_client.rs", "command_targets_windows_apps");
    ("windows-sandbox-rs/src/elevated/runner_client.rs", "is_refreshable_sandbox_creds_error");
    ("windows-sandbox-rs/src/helper_materialization.rs", "helper_bin_dir");
    ("windows-sandbox-rs/src/helper_materialization.rs", "materialized_file_name");
    ("windows-sandbox-rs/src/helper_materialization.rs", "helper_version_suffix");
    ("windows-sandbox-rs/src/helper_materialization.rs", "dev_build_suffix");
    ("windows-sandbox-rs/src/helper_materialization.rs", "bundled_executable_path_for_exe");
    ("windows-sandbox-rs/src/helper_materialization.rs", "sibling_source_path");
    ("windows-sandbox-rs/src/helper_materialization.rs", "legacy_lookup");
    ("windows-sandbox-rs/src/wfp_setup.rs", "panic_payload_to_string");
    ("windows-sandbox-rs/src/desktop.rs", "current_window_station_name");
    ("windows-sandbox-rs/src/desktop.rs", "from_private_desktop");
    ("windows-sandbox-rs/src/desktop.rs", "startup_info_desktop");
    ("windows-sandbox-rs/src/desktop.rs", "user_object_name");
    ("windows-sandbox-rs/src/no_reparse_dir.rs", "is_disk_volume");
    ("windows-sandbox-rs/src/no_reparse_dir.rs", "local_directory_nt_path");
    ("windows-sandbox-rs/src/uninstall_windows/processes.rs", "is_sandbox_user");
    ("windows-sandbox-rs/src/bin/managed_deny_probe/win.rs", "access_was_denied");
    ("windows-sandbox-rs/src/acl.rs", "path_mask_allows_with_scope");
    ("windows-sandbox-rs/src/acl.rs", "path_has_standard_user_mutation_allow_with_scope");
    ("windows-sandbox-rs/src/spawn_prep.rs", "matching_root_capability");
    ("windows-sandbox-rs/src/spawn_prep.rs", "deny_root_capabilities_for_path");
    ("windows-sandbox-rs/src/spawn_prep.rs", "root_capability_sids");
    ("windows-sandbox-rs/src/spawn_prep.rs", "legacy_session_capability_roots");
    ("windows-sandbox-rs/src/spawn_prep.rs", "allow_null_device_for_workspace_write");
    ("windows-sandbox-rs/src/app_package.rs", "registered_runner_alias");
    ("windows-sandbox-rs/src/app_package.rs", "authorize_runner_receipt");
    ("windows-sandbox-rs/src/app_package.rs", "check_registration");
    ("windows-sandbox-rs/src/runtime_ownership.rs", "is_legacy");
    ("windows-sandbox-rs/src/setup_error.rs", "from_report");
    ("windows-sandbox-rs/src/setup.rs", "from_error");
    ("windows-sandbox-rs/src/setup.rs", "into_error");
    ("windows-sandbox-rs/src/provisioning_client.rs", "service_exchange_error");
    ("windows-sandbox-rs/src/setup_provisioning/firewall.rs", "validate_local_policy_modify_result");
    ("windows-sandbox-rs/src/setup_provisioning/firewall.rs", "remove_rule_if_present");
    ("windows-sandbox-rs/src/setup_provisioning/firewall.rs", "configure_rule_network_scope");
    ("windows-sandbox-rs/src/setup_provisioning/firewall.rs", "configure_rule");
    ("windows-sandbox-rs/src/setup_provisioning/firewall.rs", "ensure_block_rule") ]

let deepened_count = List.length deepened
