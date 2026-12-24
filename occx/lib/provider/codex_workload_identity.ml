(* Workload identity assertion exchange.
   Upstream: workload-identity/src/{lib,assertion,exchange,
   exchange/grant,spiffe}.rs, login/src/auth/workload_identity.rs
   (env selection surface in Codex_auth_modes).
   Reuse: Codex_transport sqrequest sending; assertion file read
   mirrors ococ credential file handling. SPIFFE FetchJWTSVID is
   gRPC over a unix socket: protobuf + HTTP/2 framing transcribed
   below (HPACK literal encoding; decoding indexed/literal fields,
   Huffman-coded strings are rejected as unavailable). *)

module J = Codex_json
module U = Codex_encoding_utilities
module T = Codex_transport

(* Rust str::trim: Unicode White_Space, not just ASCII. *)
let unicode_trim text =
  let is_space = function
    | 0x09 | 0x0a | 0x0b | 0x0c | 0x0d | 0x20 | 0x85 | 0xa0 | 0x1680
    | 0x2000 | 0x2001 | 0x2002 | 0x2003 | 0x2004 | 0x2005 | 0x2006
    | 0x2007 | 0x2008 | 0x2009 | 0x200a | 0x2028 | 0x2029 | 0x202f
    | 0x205f | 0x3000 ->
        true
    | _ -> false
  in
  let n = String.length text in
  let rec lead i =
    if i >= n then i
    else
      match U.utf8_decode_at text i with
      | Some cp, len when is_space cp -> lead (i + len)
      | _ -> i
  in
  let start = lead 0 in
  let rec scan i last =
    if i >= n then last
    else
      match U.utf8_decode_at text i with
      | Some cp, len -> scan (i + len) (if is_space cp then last else i + len)
      | None, len -> scan (i + len) (i + len)
  in
  let stop = scan start start in
  if stop <= start then "" else String.sub text start (stop - start)

let max_assertion_bytes = 16 * 1024
let access_token_type = "urn:ietf:params:oauth:token-type:access_token"
let jwt_bearer_grant_type = "urn:ietf:params:oauth:grant-type:jwt-bearer"
let wag_token_type = "urn:ietf:params:oauth:token-type:wag"
let token_exchange_grant_type = "urn:ietf:params:oauth:grant-type:token-exchange"
let max_access_token_lifetime_seconds = 60 * 60
let max_response_bytes = 1024 * 1024
let request_timeout_seconds = 30
let spiffe_request_timeout_seconds = 10
let transient_failure_retry_delay_seconds = 30.0

type workload_error =
  | Invalid_federation_rule_id
  | Assertion_file_must_be_absolute
  | Invalid_assertion
  | Assertion_too_large
  | Invalid_spiffe_endpoint
  | Invalid_spiffe_audience
  | Invalid_spiffe_id
  | Unsupported_spiffe_platform
  | Spiffe_unavailable
  | Spiffe_rejected of string (* gRPC status name *)
  | Ambiguous_spiffe_identity
  | Assertion_file of { path : string; kind : string }
  | Http_client_configuration
  | Invalid_token_url
  | Exchange_unavailable
  | Exchange_tls_failure
  | Exchange_rejected of int
  | Invalid_exchange_response
  | Policy_denied of string

let assertion_file_error_message = function
  | "not_found" ->
      "Workload identity token file not found. Check that \
       OPENAI_IDENTITY_TOKEN_FILE points to a file visible to the Codex process."
  | "permission_denied" ->
      "Permission denied reading the workload identity token file. Check that \
       the Codex process can read the file configured by \
       OPENAI_IDENTITY_TOKEN_FILE."
  | _ ->
      "Could not read the workload identity token file. Check that \
       OPENAI_IDENTITY_TOKEN_FILE points to a file the Codex process can read."

let workload_error_to_string = function
  | Invalid_federation_rule_id ->
      "the workload identity federation rule ID must not be empty"
  | Assertion_file_must_be_absolute ->
      "the workload identity assertion file path must be absolute"
  | Invalid_assertion -> "the workload identity assertion is invalid"
  | Assertion_too_large -> "the workload identity assertion exceeds 16 KiB"
  | Invalid_spiffe_endpoint ->
      "the SPIFFE Workload API endpoint must be an absolute unix: socket URI"
  | Invalid_spiffe_audience ->
      "the SPIFFE JWT-SVID audience must not be empty or contain NUL"
  | Invalid_spiffe_id -> "the requested SPIFFE ID is invalid"
  | Unsupported_spiffe_platform ->
      "SPIFFE Workload API authentication requires a Unix platform"
  | Spiffe_unavailable -> "the SPIFFE Workload API is unavailable or timed out"
  | Spiffe_rejected code ->
      Printf.sprintf "the SPIFFE Workload API rejected the request with gRPC status %s" code
  | Ambiguous_spiffe_identity ->
      "the SPIFFE Workload API returned multiple JWT-SVIDs; configure an explicit SPIFFE ID"
  | Assertion_file { path; kind } ->
      Printf.sprintf "%s Path: %s" (assertion_file_error_message kind) path
  | Http_client_configuration ->
      "could not configure the workload identity HTTP client"
  | Invalid_token_url ->
      "the workload identity token URL must use HTTPS or loopback HTTP"
  | Exchange_unavailable -> "the workload identity token exchange is unavailable"
  | Exchange_tls_failure ->
      "Could not establish a secure connection for workload identity sign-in. \
       Check the trusted CA certificates on this host or container."
  | Exchange_rejected status ->
      Printf.sprintf "the workload identity token exchange was rejected with HTTP %d" status
  | Invalid_exchange_response ->
      "the workload identity token exchange returned an invalid response"
  | Policy_denied msg -> msg

let workload_error_is_transient = function
  | Assertion_file { kind; _ } ->
      List.mem kind [ "interrupted"; "not_found"; "timed_out"; "would_block" ]
  | Exchange_unavailable | Exchange_tls_failure | Spiffe_unavailable -> true
  | Exchange_rejected status ->
      status = 408 || status = 429 || (status >= 500 && status <= 599)
  | Spiffe_rejected code ->
      List.mem code
        [ "Unavailable"; "DeadlineExceeded"; "ResourceExhausted"; "Aborted";
          "Cancelled"; "Internal" ]
  | _ -> false

(* ---------- config / assertion source ---------- *)

type spiffe_api = {
  socket_path : string;
  audience : string;
  spiffe_id : string option;
}

type assertion_source = File of string | Spiffe of spiffe_api

type config = {
  assertion_source : assertion_source;
  federation_rule_id : string;
  workload_identity_context : string option;
}

let config_create ~federation_rule_id ~assertion_source ~workload_identity_context =
  let federation_rule_id = unicode_trim federation_rule_id in
  if federation_rule_id = "" then Error Invalid_federation_rule_id
  else
    match assertion_source with
    | File path when not (Filename.is_relative path |> not) ->
        Error Assertion_file_must_be_absolute
    | _ -> Ok { assertion_source; federation_rule_id; workload_identity_context }

let validate_assertion assertion =
  if String.length assertion > max_assertion_bytes then Error Assertion_too_large
  else if not (U.utf8_is_valid assertion) then Error Invalid_assertion
  else
    let trimmed = unicode_trim assertion in
    if trimmed = "" || String.contains trimmed '\x00' then Error Invalid_assertion
    else Ok trimmed

let read_assertion_file path =
  try
    let ic = open_in_bin path in
    let buf = Buffer.create 4096 in
    (try
       while Buffer.length buf <= max_assertion_bytes do
         Buffer.add_channel buf ic 4096
       done
     with End_of_file -> ());
    close_in ic;
    let bytes = Buffer.contents buf in
    if String.length bytes > max_assertion_bytes then Error Assertion_too_large
    else validate_assertion bytes
  with Sys_error _ ->
    let kind =
      if not (Sys.file_exists path) then "not_found"
      else
        try
          Unix.access path [ Unix.R_OK ];
          "other"
        with Unix.Unix_error _ -> "permission_denied"
    in
    Error (Assertion_file { path; kind })

(* ---------- SPIFFE ID / endpoint validation ---------- *)

let validate_spiffe_id id =
  (* spiffe://<trust-domain>[/<path segments>] *)
  let prefix = "spiffe://" in
  if not (U.starts_with ~prefix id) then false
  else
    let rest =
      String.sub id (String.length prefix) (String.length id - String.length prefix)
    in
    if rest = "" || String.contains rest '\x00' then false
    else
      let parts = String.split_on_char '/' rest in
      match parts with
      | domain :: segments ->
          domain <> ""
          && String.for_all
               (fun c ->
                 (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9')
                 || c = '-' || c = '.' || c = '_')
               domain
          && List.for_all
               (fun seg ->
                 seg <> "" && seg <> "." && seg <> ".."
                 && String.for_all
                      (fun c ->
                        (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
                        || (c >= '0' && c <= '9')
                        || String.contains "-._~" c)
                      seg)
               segments
      | [] -> false

let spiffe_api_create ~endpoint ~audience ~spiffe_id =
  let prefix = "unix:" in
  if not (U.starts_with ~prefix endpoint) then Error Invalid_spiffe_endpoint
  else
    let raw_path =
      String.sub endpoint (String.length prefix)
        (String.length endpoint - String.length prefix)
    in
    let socket_path = U.percent_decode raw_path in
    if
      socket_path = "" || Filename.is_relative socket_path
      || String.contains socket_path '\x00'
    then Error Invalid_spiffe_endpoint
    else if String.trim audience = "" || String.contains audience '\x00' then
      Error Invalid_spiffe_audience
    else
      match spiffe_id with
      | Some id when not (validate_spiffe_id id) -> Error Invalid_spiffe_id
      | _ -> Ok { socket_path; audience; spiffe_id }

(* ---------- protobuf (FetchJWTSVID) ---------- *)

let proto_varint n =
  let buf = Buffer.create 10 in
  let rec go v =
    if v < 128 then Buffer.add_char buf (Char.chr v)
    else begin
      Buffer.add_char buf (Char.chr ((v land 0x7f) lor 0x80));
      go (v lsr 7)
    end
  in
  go n;
  Buffer.contents buf

let proto_string_field tag value =
  proto_varint ((tag lsl 3) lor 2)
  ^ proto_varint (String.length value) ^ value

let jwt_request_encode api =
  proto_string_field 1 api.audience
  ^ (match api.spiffe_id with
     | Some id -> proto_string_field 2 id
     | None -> proto_string_field 2 "")

let proto_read_varint s pos =
  let rec go shift acc pos =
    if pos >= String.length s then None
    else
      let byte = Char.code s.[pos] in
      let acc = acc lor ((byte land 0x7f) lsl shift) in
      if byte land 0x80 = 0 then Some (acc, pos + 1)
      else if shift >= 63 then None
      else go (shift + 7) acc (pos + 1)
  in
  go 0 0 pos

(* Decode JwtResponse: repeated message field 1, each JwtSvid with
   string field 2. Unknown fields skipped by wire type. *)
let jwt_response_decode s =
  let rec fields pos acc =
    if pos >= String.length s then Some (List.rev acc)
    else
      match proto_read_varint s pos with
      | None -> None
      | Some (key, pos) -> (
          let tag = key lsr 3 and wire = key land 7 in
          match wire with
          | 0 -> (
              match proto_read_varint s pos with
              | Some (_, pos) -> fields pos acc
              | None -> None)
          | 2 -> (
              match proto_read_varint s pos with
              | Some (len, pos) ->
                  if pos + len > String.length s then None
                  else
                    let value = String.sub s pos len in
                    let acc = if tag = 1 then value :: acc else acc in
                    fields (pos + len) acc
              | None -> None)
          | 1 -> fields (pos + 8) acc
          | 5 -> fields (pos + 4) acc
          | _ -> None)
  in
  match fields 0 [] with
  | None -> None
  | Some svid_messages ->
      let svids =
        List.filter_map
          (fun msg ->
            let rec inner pos =
              if pos >= String.length msg then None
              else
                match proto_read_varint msg pos with
                | None -> None
                | Some (key, pos) -> (
                    let tag = key lsr 3 and wire = key land 7 in
                    match wire with
                    | 2 -> (
                        match proto_read_varint msg pos with
                        | Some (len, pos) ->
                            if pos + len > String.length msg then None
                            else if tag = 2 then Some (String.sub msg pos len)
                            else inner (pos + len)
                        | None -> None)
                    | 0 -> (
                        match proto_read_varint msg pos with
                        | Some (_, pos) -> inner pos
                        | None -> None)
                    | 1 -> inner (pos + 8)
                    | 5 -> inner (pos + 4)
                    | _ -> None)
            in
            inner 0)
          svid_messages
      in
      Some svids

let select_spiffe_assertion api svids =
  match svids with
  | [] -> Error Invalid_assertion
  | _ :: _ :: _ -> Error Ambiguous_spiffe_identity
  | [ svid ] -> (
      match validate_assertion svid with
      | Error e -> Error e
      | Ok assertion -> (
          match String.split_on_char '.' assertion with
          | [ _; payload; _ ] -> (
              match U.base64url_decode payload with
              | Error _ -> Error Invalid_assertion
              | Ok bytes -> (
                  match J.of_string bytes with
                  | Error _ -> Error Invalid_assertion
                  | Ok claims -> (
                      match J.get_string "sub" claims with
                      | None -> Error Invalid_assertion
                      | Some sub ->
                          if not (validate_spiffe_id sub) then
                            Error Invalid_assertion
                          else
                            let audience_matches =
                              match J.get "aud" claims with
                              | Some (J.Str a) -> a = api.audience
                              | Some (J.Arr items) ->
                                  List.exists
                                    (fun item -> item = J.Str api.audience)
                                    items
                              | _ -> false
                            in
                            if
                              (not audience_matches)
                              || (match api.spiffe_id with
                                  | Some expected -> expected <> sub
                                  | None -> false)
                            then Error Invalid_assertion
                            else Ok assertion)))
          | _ -> Error Invalid_assertion))

(* ---------- HTTP/2 gRPC unary client over unix socket ---------- *)

let h2_frame ~typ ~flags ~stream_id payload =
  let len = String.length payload in
  let header = Bytes.make 9 '\x00' in
  Bytes.set header 0 (Char.chr ((len lsr 16) land 0xff));
  Bytes.set header 1 (Char.chr ((len lsr 8) land 0xff));
  Bytes.set header 2 (Char.chr (len land 0xff));
  Bytes.set header 3 (Char.chr typ);
  Bytes.set header 4 (Char.chr flags);
  for i = 0 to 3 do
    Bytes.set header (5 + i)
      (Char.chr ((stream_id lsr (24 - (8 * i))) land 0x7f))
  done;
  Bytes.to_string header ^ payload

(* HPACK literal without indexing, plain strings *)
let hpack_string s =
  if String.length s < 127 then
    String.make 1 (Char.chr (String.length s)) ^ s
  else
    let rec varint n =
      if n < 128 then String.make 1 (Char.chr n)
      else String.make 1 (Char.chr ((n land 0x7f) lor 0x80)) ^ varint (n lsr 7)
    in
    "\x7f" ^ varint (String.length s - 127) ^ s

let hpack_literal name value = "\x00" ^ hpack_string name ^ hpack_string value

let grpc_status_name = function
  | 0 -> "Ok" | 1 -> "Cancelled" | 2 -> "Unknown" | 3 -> "InvalidArgument"
  | 4 -> "DeadlineExceeded" | 5 -> "NotFound" | 6 -> "AlreadyExists"
  | 7 -> "PermissionDenied" | 8 -> "ResourceExhausted"
  | 9 -> "FailedPrecondition" | 10 -> "Aborted" | 11 -> "OutOfRange"
  | 12 -> "Unimplemented" | 13 -> "Internal" | 14 -> "Unavailable"
  | 15 -> "DataLoss" | 16 -> "Unauthenticated"
  | n -> Printf.sprintf "Code(%d)" n

(* HPACK decode: indexed + literal forms, dynamic table; Huffman
   strings unsupported (returns None). *)
let hpack_decode block dynamic =
  let static =
    [| (":authority", ""); (":method", "GET"); (":method", "POST");
       (":path", "/"); (":path", "/index.html"); (":scheme", "http");
       (":scheme", "https"); (":status", "200"); (":status", "204");
       (":status", "206"); (":status", "304"); (":status", "400");
       (":status", "404"); (":status", "500"); ("accept-charset", "");
       ("accept-encoding", "gzip, deflate"); ("accept-language", "");
       ("accept-ranges", ""); ("accept", ""); ("access-control-allow-origin", "");
       ("age", ""); ("allow", ""); ("authorization", ""); ("cache-control", "");
       ("content-disposition", ""); ("content-encoding", "");
       ("content-language", ""); ("content-length", ""); ("content-location", "");
       ("content-range", ""); ("content-type", ""); ("cookie", ""); ("date", "");
       ("etag", ""); ("expect", ""); ("expires", ""); ("from", ""); ("host", "");
       ("if-match", ""); ("if-modified-since", ""); ("if-none-match", "");
       ("if-range", ""); ("if-unmodified-since", ""); ("last-modified", "");
       ("link", ""); ("location", ""); ("max-forwards", "");
       ("proxy-authenticate", ""); ("proxy-authorization", ""); ("range", "");
       ("referer", ""); ("refresh", ""); ("retry-after", ""); ("server", "");
       ("set-cookie", ""); ("strict-transport-security", "");
       ("transfer-encoding", ""); ("user-agent", ""); ("vary", ""); ("via", "");
       ("www-authenticate", "") |]
  in
  let n = String.length block in
  let read_int pos prefix_bits =
    let mask = (1 lsl prefix_bits) - 1 in
    if pos >= n then None
    else
      let first = Char.code block.[pos] land mask in
      if first < mask then Some (first, pos + 1)
      else
        let rec go pos shift acc =
          if pos >= n then None
          else
            let byte = Char.code block.[pos] in
            let acc = acc + ((byte land 0x7f) lsl shift) in
            if byte land 0x80 = 0 then Some (mask + acc, pos + 1)
            else go (pos + 1) (shift + 7) acc
        in
        go (pos + 1) 0 0
  in
  let read_string pos =
    if pos >= n then None
    else if Char.code block.[pos] land 0x80 <> 0 then None (* Huffman *)
    else
      match read_int pos 7 with
      | Some (len, pos) ->
          if pos + len > n then None
          else Some (String.sub block pos len, pos + len)
      | None -> None
  in
  let entry index =
    if index >= 1 && index <= Array.length static then Some static.(index - 1)
    else
      let dyn_index = index - Array.length static - 1 in
      if dyn_index >= 0 && dyn_index < List.length !dynamic then
        Some (List.nth !dynamic dyn_index)
      else None
  in
  let rec go pos acc =
    if pos >= n then Some (List.rev acc)
    else
      let byte = Char.code block.[pos] in
      if byte land 0x80 <> 0 then
        match read_int pos 7 with
        | Some (index, pos) -> (
            match entry index with
            | Some pair -> go pos (pair :: acc)
            | None -> None)
        | None -> None
      else if byte land 0xc0 = 0x40 then
        match read_int pos 6 with
        | Some (index, pos) -> (
            let name_result =
              if index = 0 then read_string pos
              else
                match entry index with
                | Some (name, _) -> Some (name, pos)
                | None -> None
            in
            match name_result with
            | Some (name, pos) -> (
                match read_string pos with
                | Some (value, pos) ->
                    dynamic := (name, value) :: !dynamic;
                    go pos ((name, value) :: acc)
                | None -> None)
            | None -> None)
        | None -> None
      else if byte land 0xe0 = 0x20 then
        match read_int pos 5 with
        | Some (_, pos) -> go pos acc (* dynamic table size update *)
        | None -> None
      else
        (* literal without/never indexing, 4-bit prefix *)
        match read_int pos 4 with
        | Some (index, pos) -> (
            let name_result =
              if index = 0 then read_string pos
              else
                match entry index with
                | Some (name, _) -> Some (name, pos)
                | None -> None
            in
            match name_result with
            | Some (name, pos) -> (
                match read_string pos with
                | Some (value, pos) -> go pos ((name, value) :: acc)
                | None -> None)
            | None -> None)
        | None -> None
  in
  go 0 []

let fetch_spiffe_assertion api =
  try
    let fd = Unix.socket Unix.PF_UNIX Unix.SOCK_STREAM 0 in
    Unix.setsockopt_float fd Unix.SO_RCVTIMEO
      (float_of_int spiffe_request_timeout_seconds);
    Unix.setsockopt_float fd Unix.SO_SNDTIMEO
      (float_of_int spiffe_request_timeout_seconds);
    Unix.connect fd (Unix.ADDR_UNIX api.socket_path);
    let send_all s =
      let bytes = Bytes.of_string s in
      let rec go off =
        if off < Bytes.length bytes then
          go (off + Unix.write fd bytes off (Bytes.length bytes - off))
      in
      go 0
    in
    send_all "PRI * HTTP/2.0\r\n\r\nSM\r\n\r\n";
    send_all (h2_frame ~typ:4 ~flags:0 ~stream_id:0 "");
    let headers =
      hpack_literal ":method" "POST"
      ^ hpack_literal ":scheme" "http"
      ^ hpack_literal ":path" "/SpiffeWorkloadAPI/FetchJWTSVID"
      ^ hpack_literal ":authority" "localhost"
      ^ hpack_literal "content-type" "application/grpc"
      ^ hpack_literal "te" "trailers"
      ^ hpack_literal "workload.spiffe.io" "true"
    in
    send_all (h2_frame ~typ:1 ~flags:0x4 ~stream_id:1 headers);
    let request = jwt_request_encode api in
    let grpc_payload =
      let len = String.length request in
      let prefix = Bytes.make 5 '\x00' in
      for i = 0 to 3 do
        Bytes.set prefix (1 + i)
          (Char.chr ((len lsr (24 - (8 * i))) land 0xff))
      done;
      Bytes.to_string prefix ^ request
    in
    send_all (h2_frame ~typ:0 ~flags:0x1 ~stream_id:1 grpc_payload);
    let dynamic = ref [] in
    let data = Buffer.create 4096 in
    let trailers = ref [] in
    let read_exact len =
      let buf = Bytes.create len in
      let rec go off =
        if off = len then Bytes.to_string buf
        else
          let read = Unix.read fd buf off (len - off) in
          if read = 0 then raise End_of_file else go (off + read)
      in
      go 0
    in
    let rec read_frames () =
      let header = read_exact 9 in
      let len =
        (Char.code header.[0] lsl 16)
        lor (Char.code header.[1] lsl 8) lor Char.code header.[2]
      in
      let typ = Char.code header.[3] in
      let flags = Char.code header.[4] in
      let payload = if len = 0 then "" else read_exact len in
      match typ with
      | 4 ->
          if flags land 0x1 = 0 then
            send_all (h2_frame ~typ:4 ~flags:0x1 ~stream_id:0 "");
          read_frames ()
      | 6 ->
          if flags land 0x1 = 0 then
            send_all (h2_frame ~typ:6 ~flags:0x1 ~stream_id:0 payload);
          read_frames ()
      | 0 ->
          (* DATA: strip padding if present *)
          let payload =
            if flags land 0x8 <> 0 && String.length payload > 0 then
              let pad = Char.code payload.[0] in
              String.sub payload 1 (String.length payload - 1 - pad)
            else payload
          in
          Buffer.add_string data payload;
          if flags land 0x1 <> 0 then `Done else read_frames ()
      | 1 ->
          let payload =
            let p = payload in
            let p =
              if flags land 0x8 <> 0 && String.length p > 0 then
                let pad = Char.code p.[0] in
                String.sub p 1 (String.length p - 1 - pad)
              else p
            in
            if flags land 0x20 <> 0 && String.length p >= 5 then
              String.sub p 5 (String.length p - 5)
            else p
          in
          (match hpack_decode payload dynamic with
           | Some fields -> trailers := fields @ !trailers
           | None -> ());
          if flags land 0x1 <> 0 then `Done else read_frames ()
      | 7 -> `Done
      | _ -> read_frames ()
    in
    let _ = read_frames () in
    Unix.close fd;
    let status =
      match List.assoc_opt "grpc-status" !trailers with
      | Some s -> int_of_string_opt s
      | None -> None
    in
    (match status with
     | Some code when code <> 0 ->
         Error (Spiffe_rejected (grpc_status_name code))
     | _ ->
         let body = Buffer.contents data in
         if String.length body < 5 then Error Spiffe_unavailable
         else
           let msg_len =
             (Char.code body.[1] lsl 24) lor (Char.code body.[2] lsl 16)
             lor (Char.code body.[3] lsl 8) lor Char.code body.[4]
           in
           if 5 + msg_len > String.length body then Error Spiffe_unavailable
           else
             match jwt_response_decode (String.sub body 5 msg_len) with
             | None -> Error Invalid_assertion
             | Some svids -> select_spiffe_assertion api svids)
  with Unix.Unix_error _ | End_of_file -> Error Spiffe_unavailable

let acquire_assertion source =
  match source with
  | File path -> read_assertion_file path
  | Spiffe api -> fetch_spiffe_assertion api

(* ---------- token exchange ---------- *)

let validate_token_url url =
  match Codex_http_client.parse_url url with
  | None -> Error Invalid_token_url
  | Some parsed ->
      if
        parsed.Codex_http_client.username <> ""
        || parsed.Codex_http_client.password <> None
        || parsed.Codex_http_client.query <> None
        || parsed.Codex_http_client.fragment <> None
      then Error Invalid_token_url
      else
        let host = Option.value parsed.Codex_http_client.host ~default:"" in
        let is_loopback =
          String.lowercase_ascii host = "localhost" || host = "::1"
          || (match String.split_on_char '.' host with
              | [ "127"; a; b; c ] ->
                  List.for_all
                    (fun part ->
                      match int_of_string_opt part with
                      | Some n -> n >= 0 && n <= 255
                      | None -> false)
                    [ a; b; c ]
              | _ -> false)
        in
        if
          parsed.Codex_http_client.scheme <> "https"
          && not (parsed.Codex_http_client.scheme = "http" && is_loopback)
        then Error Invalid_token_url
        else Ok is_loopback

type api_metadata = {
  api_organization_id : string;
  api_project_id : string;
  api_user_id : string;
}

type chatgpt_metadata = {
  chatgpt_account_id : string;
  chatgpt_account_user_id : string;
  chatgpt_plan_type : string option;
  scope : string;
  user_id : string;
}

type token_metadata = Chatgpt_meta of chatgpt_metadata | Api_meta of api_metadata

type workload_token = {
  access_token : string;
  expires_in : int64;
  metadata : token_metadata;
  version : int;
}

let decode_object bytes =
  let trimmed =
    let i = ref 0 in
    while
      !i < String.length bytes
      && (bytes.[!i] = ' ' || bytes.[!i] = '\t' || bytes.[!i] = '\n'
          || bytes.[!i] = '\r')
    do
      incr i
    done;
    String.sub bytes !i (String.length bytes - !i)
  in
  if trimmed = "" || trimmed.[0] <> '{' then Error Invalid_exchange_response
  else
    match J.of_string bytes with
    | Ok (J.Obj fields as j) ->
        (* serde struct decoding rejects duplicate known fields *)
        let known =
          [ "access_token"; "expires_in"; "issued_token_type"; "token_type";
            "wif_product"; "typ"; "alg"; "iss"; "sub"; "aud"; "jti";
            "scope"; "resource"; "nbf"; "iat"; "exp"; "platform_iss";
            "expires_at"; "broker_token_endpoint"; "broker_issuer";
            "partner_issuer"; "chatgpt_account_id"; "refresh_token";
            "id_token" ]
        in
        if
          List.exists
            (fun key ->
              List.length (List.filter (fun (k, _) -> k = key) fields) > 1)
            known
        then Error Invalid_exchange_response
        else Ok j
    | Ok j -> Ok j
    | Error _ -> Error Invalid_exchange_response

let non_empty_opt = function
  | Some s when String.trim s <> "" -> Some s
  | _ -> None

let token_of_response j =
  match
    ( J.get_string "access_token" j, J.get_int64 "expires_in" j,
      J.get_string "issued_token_type" j, J.get_string "token_type" j )
  with
  | Some access_token, Some expires_in, Some issued, Some token_type ->
      if
        String.trim access_token = ""
        || issued <> access_token_type
        || String.lowercase_ascii token_type <> "bearer"
        || expires_in <= 0L
        || expires_in > Int64.of_int max_access_token_lifetime_seconds
      then Error Invalid_exchange_response
      else
        let product =
          match J.get "wif_product" j with
          | None -> "chatgpt"
          | Some (J.Str product) -> product
          | Some _ -> ""
        in
        (match product with
         | "chatgpt" -> (
             match
               ( non_empty_opt (J.get_string "chatgpt_account_id" j),
                 non_empty_opt (J.get_string "chatgpt_account_user_id" j),
                 non_empty_opt (J.get_string "scope" j),
                 non_empty_opt (J.get_string "user_id" j) )
             with
             | Some account, Some account_user, Some scope, Some user_id ->
                 let plan =
                   match J.get "chatgpt_plan_type" j with
                   | None | Some J.Null -> None
                   | Some (J.Str plan) -> Some plan
                   | Some _ -> Some ""
                 in
                 if
                   match plan with
                   | Some p -> String.trim p = ""
                   | None -> false
                 then Error Invalid_exchange_response
                 else
                   Ok
                     {
                       access_token;
                       expires_in;
                       metadata =
                         Chatgpt_meta
                           {
                             chatgpt_account_id = account;
                             chatgpt_account_user_id = account_user;
                             chatgpt_plan_type = plan;
                             scope;
                             user_id;
                           };
                       version = 0;
                     }
             | _ -> Error Invalid_exchange_response)
         | "api" -> (
             match
               ( non_empty_opt (J.get_string "api_organization_id" j),
                 non_empty_opt (J.get_string "api_project_id" j),
                 non_empty_opt (J.get_string "user_id" j) )
             with
             | Some org, Some project, Some user_id ->
                 Ok
                   {
                     access_token;
                     expires_in;
                     metadata =
                       Api_meta
                         {
                           api_organization_id = org;
                           api_project_id = project;
                           api_user_id = user_id;
                         };
                     version = 0;
                   }
             | _ -> Error Invalid_exchange_response)
         | _ -> Error Invalid_exchange_response)
  | _ -> Error Invalid_exchange_response

let post_form ~send ~url ~body =
  match
    send
      {
        T.meth = "POST";
        url;
        headers = [ ("content-type", "application/x-www-form-urlencoded") ];
        body = Some body;
      }
  with
  | Error _ -> Error Exchange_unavailable
  | Ok resp ->
      if resp.T.status < 200 || resp.T.status >= 300 then
        Error (Exchange_rejected resp.T.status)
      else if String.length resp.T.body > max_response_bytes then
        Error Invalid_exchange_response
      else decode_object resp.T.body

let request_wif_body config ~assertion ~broker_issuer =
  let pairs =
    [ ("grant_type", jwt_bearer_grant_type);
      ("assertion", assertion);
      ("federation_rule_id", config.federation_rule_id) ]
  in
  let pairs =
    match config.workload_identity_context with
    | Some context -> pairs @ [ ("workload_identity_context", context) ]
    | None -> pairs
  in
  let pairs =
    match broker_issuer with
    | Some issuer ->
        pairs @ [ ("requested_token_type", wag_token_type); ("broker_issuer", issuer) ]
    | None -> pairs
  in
  U.encode_query pairs

let exchange_uncached ~send ~config ~token_url =
  match acquire_assertion config.assertion_source with
  | Error e -> Error e
  | Ok assertion -> (
      let body = request_wif_body config ~assertion ~broker_issuer:None in
      match post_form ~send ~url:token_url ~body with
      | Error e -> Error e
      | Ok j -> token_of_response j)

(* CacheState / CachedToken *)
type cached_token = {
  expires_at : float;
  mutable refresh_at : float;
  token : workload_token;
}

type cache_state = {
  mutable cached : cached_token option;
  mutable last_attempt_error : workload_error option;
  mutable token_generation : int;
  mutable completed_attempts : int;
}

let cache_create () =
  { cached = None; last_attempt_error = None; token_generation = 0;
    completed_attempts = 0 }

let cached_token_new token valid_from =
  let lifetime = Int64.to_float token.expires_in in
  let refresh_margin = min 120.0 (lifetime /. 2.0) in
  {
    expires_at = valid_from +. lifetime;
    refresh_at = valid_from +. lifetime -. refresh_margin;
    token;
  }

let cached_token_at cached now =
  let remaining = cached.expires_at -. now in
  if remaining <= 0.0 then None
  else
    Some
      {
        cached.token with
        expires_in = Int64.of_float (ceil remaining);
      }

let cache_store state token valid_from now =
  let generation = state.token_generation + 1 in
  let token = { token with version = generation } in
  let cached = cached_token_new token valid_from in
  match cached_token_at cached now with
  | None -> Error Invalid_exchange_response
  | Some resolved ->
      state.cached <- Some cached;
      state.token_generation <- generation;
      Ok resolved

let complete_attempt state error =
  state.last_attempt_error <- error;
  state.completed_attempts <- state.completed_attempts + 1

let resolve ~send ~config ~token_url state =
  let observed = state.completed_attempts in
  let now = Unix.gettimeofday () in
  let cached_hit =
    match state.cached with
    | Some cached when cached.refresh_at > now -> cached_token_at cached now
    | _ -> None
  in
  match cached_hit with
  | Some token -> Ok token
  | None ->
      if state.completed_attempts <> observed then
        match state.last_attempt_error with
        | Some e -> Error e
        | None -> (
            match
              Option.bind state.cached (fun c -> cached_token_at c now)
            with
            | Some token -> Ok token
            | None -> Error Invalid_exchange_response)
      else
        let valid_from = Unix.gettimeofday () in
        let result =
          match exchange_uncached ~send ~config ~token_url with
          | Ok token -> cache_store state token valid_from (Unix.gettimeofday ())
          | Error e when workload_error_is_transient e -> (
              let now = Unix.gettimeofday () in
              match state.cached with
              | Some cached when cached.expires_at > now ->
                  cached.refresh_at <-
                    min (now +. transient_failure_retry_delay_seconds)
                      cached.expires_at;
                  (match cached_token_at cached now with
                   | Some token -> Ok token
                   | None -> Error Invalid_exchange_response)
              | _ -> Error e)
          | Error e -> Error e
        in
        complete_attempt state
          (match result with Ok _ -> None | Error e -> Some e);
        result

let refresh ~send ~config ~token_url state ~observed_token_version =
  let now = Unix.gettimeofday () in
  if state.token_generation <> observed_token_version then
    match Option.bind state.cached (fun c -> cached_token_at c now) with
    | Some token -> Ok token
    | None -> (
        state.cached <- None;
        let valid_from = Unix.gettimeofday () in
        let result =
          match exchange_uncached ~send ~config ~token_url with
          | Ok token -> cache_store state token valid_from (Unix.gettimeofday ())
          | Error e -> Error e
        in
        complete_attempt state
          (match result with Ok _ -> None | Error e -> Some e);
        result)
  else begin
    state.cached <- None;
    let valid_from = Unix.gettimeofday () in
    let result =
      match exchange_uncached ~send ~config ~token_url with
      | Ok token -> cache_store state token valid_from (Unix.gettimeofday ())
      | Error e -> Error e
    in
    complete_attempt state
      (match result with Ok _ -> None | Error e -> Some e);
    result
  end

let invalidate_if_current state ~observed_token_version =
  if state.token_generation = observed_token_version then begin
    state.cached <- None;
    state.last_attempt_error <- None
  end

(* ---------- exchange/grant.rs: one-shot WIF grant ---------- *)

type grant_route = {
  federation_rule_id : string;
  workspace_id : string;
  wif_token_endpoint : string;
  platform_issuer : string;
  broker_issuer : string;
  broker_token_endpoint : string;
  partner_issuer : string;
}

type grant_claims = {
  iss : string;
  sub : string;
  aud : string;
  jti : string;
  scope : string option;
  has_resource : bool;
  nbf : int64 option;
  iat : int64;
  exp : int64;
  platform_iss : string option;
}

let valid_window ~iat ~exp ~expires_in ~now =
  let lead = if iat > now then Int64.sub iat now else 0L in
  lead <= 5L && exp > now && expires_in > 0L
  && (let ttl = Int64.sub exp iat in ttl >= expires_in && ttl <= 60L)

let grant_response_claims ?(now = Int64.of_float (Unix.gettimeofday ())) j =
  match
    ( J.get_string "access_token" j, J.get_string "issued_token_type" j,
      J.get_string "token_type" j, J.get_int64 "expires_in" j )
  with
  | Some access_token, Some issued, Some token_type, Some expires_in ->
      let present key =
        match J.get key j with None | Some J.Null -> false | Some _ -> true
      in
      if
        issued <> wag_token_type
        || String.lowercase_ascii token_type <> "n_a"
        || present "refresh_token" || present "id_token"
        || String.length access_token > 16 * 1024
      then Error Invalid_exchange_response
      else
        (match String.split_on_char '.' access_token with
         | [ header_b64; claims_b64; signature ] -> (
             let decode_part part =
               match U.base64url_decode part with
               | Ok bytes -> (
                   match decode_object bytes with
                   | Ok obj -> Some obj
                   | Error _ -> None)
               | Error _ -> None
             in
             match (decode_part header_b64, decode_part claims_b64) with
             | Some header, Some claims_j -> (
                 match
                   ( J.get_string "typ" header, J.get_string "alg" header,
                     J.get_string "iss" claims_j, J.get_string "sub" claims_j,
                     J.get_string "aud" claims_j, J.get_string "jti" claims_j,
                     J.get_int64 "iat" claims_j, J.get_int64 "exp" claims_j )
                 with
                 | ( Some typ, Some alg, Some iss, Some sub, Some aud, Some jti,
                     Some iat, Some exp ) ->
                     let claims =
                       {
                         iss; sub; aud; jti;
                         scope = J.get_string "scope" claims_j;
                         has_resource = J.get "resource" claims_j <> None;
                         nbf = J.get_int64 "nbf" claims_j;
                         iat; exp;
                         platform_iss = J.get_string "platform_iss" claims_j;
                       }
                     in
                     let expires_at = J.get_int64 "expires_at" j in
                     if
                       signature = ""
                       || (match U.base64url_decode signature with
                           | Ok _ -> false
                           | Error _ -> true)
                       || not
                            (String.lowercase_ascii typ = "oauth-wag+jwt"
                             || String.lowercase_ascii typ
                                = "application/oauth-wag+jwt")
                       || not (List.mem alg [ "ES256"; "RS256"; "PS256" ])
                       || iss = "" || sub = "" || aud = "" || jti = ""
                       || (match claims.scope with
                           | Some s -> String.trim s = ""
                           | None -> false)
                       || (match claims.nbf with
                           | Some nbf -> nbf > now
                           | None -> false)
                       || not (valid_window ~iat ~exp ~expires_in ~now)
                       || Option.value expires_at ~default:exp <> exp
                     then Error Invalid_exchange_response
                     else Ok (access_token, claims)
                 | _ -> Error Invalid_exchange_response)
             | _ -> Error Invalid_exchange_response)
         | _ -> Error Invalid_exchange_response)
  | _ -> Error Invalid_exchange_response

let workload_grant ~send ~(config : config) ~token_url route =
  if
    String.trim route.workspace_id = ""
    || route.federation_rule_id <> config.federation_rule_id
    || route.broker_issuer = route.partner_issuer
    || route.platform_issuer = route.broker_issuer
  then Error Invalid_exchange_response
  else
    match validate_token_url token_url with
    | Error e -> Error e
    | Ok local ->
        let parse value =
          let malformed =
            String.exists
              (fun c -> c = ' ' || c = '\t' || c = '\n' || c = '\r' || c < '\x20')
              value
          in
          if malformed then Error Invalid_exchange_response
          else
            match validate_token_url value with
            | Error _ -> Error Invalid_exchange_response
            | Ok is_loopback ->
                if is_loopback && not local then Error Invalid_exchange_response
                else Ok value
        in
        (match
           ( parse route.broker_token_endpoint, parse route.platform_issuer,
             parse route.broker_issuer, parse route.partner_issuer,
             parse route.wif_token_endpoint )
         with
         | Ok endpoint, Ok _, Ok _, Ok _, Ok wif_endpoint ->
             if wif_endpoint <> token_url || endpoint = token_url then
               Error Invalid_exchange_response
             else
               (match acquire_assertion config.assertion_source with
                | Error e -> Error e
                | Ok assertion -> (
                    let body =
                      request_wif_body config ~assertion
                        ~broker_issuer:(Some route.broker_issuer)
                    in
                    match post_form ~send ~url:token_url ~body with
                    | Error e -> Error e
                    | Ok first -> (
                        match grant_response_claims first with
                        | Error e -> Error e
                        | Ok (first_token, platform) ->
                            let advertised_ok =
                              match J.get_string "broker_token_endpoint" first with
                              | None -> true
                              | Some advertised -> (
                                  match parse advertised with
                                  | Ok v -> v = endpoint
                                  | Error _ -> false)
                            in
                            if
                              (not advertised_ok)
                              || J.get_string "wif_product" first <> Some "chatgpt"
                              || J.get_int64 "expires_at" first <> Some platform.exp
                              || J.get_string "chatgpt_account_id" first
                                 <> Some route.workspace_id
                              || platform.iss <> route.platform_issuer
                              || platform.aud <> route.broker_issuer
                              || J.get "scope" first <> None
                              || J.get "resource" first <> None
                              || (match J.get_string "broker_issuer" first with
                                  | Some issuer -> issuer <> route.broker_issuer
                                  | None -> false)
                              || platform.scope <> None || platform.has_resource
                              || (match J.get_string "partner_issuer" first with
                                  | Some issuer -> issuer <> route.partner_issuer
                                  | None -> false)
                            then Error Invalid_exchange_response
                            else
                              let body =
                                U.encode_query
                                  [ ("grant_type", token_exchange_grant_type);
                                    ("subject_token", first_token);
                                    ("subject_token_type", wag_token_type);
                                    ("requested_token_type", wag_token_type);
                                    ("audience", route.partner_issuer) ]
                              in
                              (match post_form ~send ~url:endpoint ~body with
                               | Error e -> Error e
                               | Ok second -> (
                                   match grant_response_claims second with
                                   | Error e -> Error e
                                   | Ok (second_token, enterprise) ->
                                       if
                                         enterprise.aud <> route.partner_issuer
                                         || enterprise.iss <> platform.aud
                                         || enterprise.platform_iss
                                            <> Some platform.iss
                                         || enterprise.exp > platform.exp
                                         || enterprise.jti = platform.jti
                                       then Error Invalid_exchange_response
                                       else Ok second_token)))))
         | _ -> Error Invalid_exchange_response)
