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

(* Serde derive strictness for the workload-identity wire shapes
   (exchange.rs TokenExchangeResponse, exchange/grant.rs
   GrantResponse/Header/Claims, spiffe.rs JwtClaims): a
   non-object payload fails; a duplicated known field fails
   instead of resolving last-wins through J.get; a required
   field of the wrong type fails; an Option field may be absent
   or null but a present wrong-typed value fails instead of
   being masked as absent; Option<IgnoredAny> is present for
   any non-null value.  Unknown fields, duplicated or not, are
   ignored, as serde ignores them.  u64 fields read through
   Value::as_u64 (-0 is zero; negatives, fractions, exponents
   and above-u64 spellings fail) and saturate above the OCaml
   int64 range instead of wrapping.  The one exception is the
   exchange response flatten metadata: it lands in a
   serde_json::Value map, so duplicated metadata keys collapse
   last-wins before the metadata struct decode. *)
let wire_fields = function J.Obj fields -> Some fields | _ -> None

let wire_values name fields =
  List.filter_map (fun (k, v) -> if k = name then Some v else None) fields

let wire_required_string fields name =
  match wire_values name fields with [ J.Str s ] -> Some s | _ -> None

let wire_optional_string fields name =
  match wire_values name fields with
  | [] | [ J.Null ] -> Some None
  | [ J.Str s ] -> Some (Some s)
  | _ -> None

let wire_saturate_u64 value =
  if Int64.unsigned_compare value Int64.max_int > 0 then Int64.max_int
  else value

let wire_required_u64 fields name =
  match wire_values name fields with
  | [ value ] -> Option.map wire_saturate_u64 (J.as_u64 value)
  | _ -> None

let wire_optional_u64 fields name =
  match wire_values name fields with
  | [] | [ J.Null ] -> Some None
  | [ value ] ->
      Option.map (fun n -> Some (wire_saturate_u64 n)) (J.as_u64 value)
  | _ -> None

(* Option<IgnoredAny>: Some true when present and non-null. *)
let wire_optional_ignored fields name =
  match wire_values name fields with
  | [] | [ J.Null ] -> Some false
  | [ _ ] -> Some true
  | _ -> None

(* Option<WorkloadIdentityProduct> (snake_case chatgpt/api). *)
let wire_optional_product fields name =
  match wire_values name fields with
  | [] | [ J.Null ] -> Some None
  | [ J.Str ("chatgpt" as product) ] | [ J.Str ("api" as product) ] ->
      Some (Some product)
  | _ -> None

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
      String.contains raw_path '?' || String.contains raw_path '#'
      || socket_path = "" || Filename.is_relative socket_path
      || String.contains socket_path '\x00'
    then Error Invalid_spiffe_endpoint
    else if unicode_trim audience = "" || String.contains audience '\x00' then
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
      (* A JwtSvid message without the svid field decodes to an
         empty string upstream (prost default); it still counts
         toward ambiguity instead of being dropped. *)
      let svids =
        List.map
          (fun msg ->
            Option.value ~default:"" (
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
            inner 0))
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
                      (* JwtClaims derive: sub String and aud untagged
                         String / Vec<String>, duplicated known
                         fields fail, a non-string audience element
                         fails the whole decode. *)
                      let decoded =
                        match wire_fields claims with
                        | None -> None
                        | Some fields -> (
                            match
                              ( wire_required_string fields "sub",
                                wire_values "aud" fields )
                            with
                            | Some sub, [ J.Str a ] -> Some (sub, [ a ])
                            | Some sub, [ J.Arr items ] ->
                                let rec strings acc = function
                                  | [] -> Some (List.rev acc)
                                  | J.Str a :: rest ->
                                      strings (a :: acc) rest
                                  | _ -> None
                                in
                                Option.map
                                  (fun audiences -> (sub, audiences))
                                  (strings [] items)
                            | _ -> None)
                      in
                      match decoded with
                      | None -> Error Invalid_assertion
                      | Some (sub, audiences) ->
                          if not (validate_spiffe_id sub) then
                            Error Invalid_assertion
                          else
                            let audience_matches =
                              List.mem api.audience audiences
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

exception Spiffe_cancelled
exception Spiffe_timed_out

(* fetch_assertion: reconnect on each exchange, the whole fetch
   is bounded by the 10s request timeout, and a network-policy
   revocation (cancelled) abandons a pending fetch instead of
   waiting out the timeout, matching permit.run cancellation
   upstream.  The timeout is injectable only so a unit probe
   can shorten it the way a paused clock does upstream. *)
let fetch_spiffe_assertion
    ?(timeout_seconds = float_of_int spiffe_request_timeout_seconds)
    ?(cancelled = fun () -> false) api =
  try
    if cancelled () then raise Spiffe_cancelled;
    let deadline = Unix.gettimeofday () +. timeout_seconds in
    let fd = Unix.socket Unix.PF_UNIX Unix.SOCK_STREAM 0 in
    Unix.setsockopt_float fd Unix.SO_SNDTIMEO timeout_seconds;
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
        else begin
          if cancelled () then raise Spiffe_cancelled;
          let remaining = deadline -. Unix.gettimeofday () in
          if remaining <= 0.0 then raise Spiffe_timed_out;
          match Unix.select [ fd ] [] [] (min remaining 0.05) with
          | [], _, _ -> go off
          | _ ->
              let read = Unix.read fd buf off (len - off) in
              if read = 0 then raise End_of_file else go (off + read)
        end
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
  with
  | Spiffe_cancelled ->
      Error (Policy_denied "application network permission was revoked")
  | Spiffe_timed_out | Unix.Unix_error _ | End_of_file ->
      Error Spiffe_unavailable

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
  (* Upstream decode_object: the payload must start an object;
     per-shape serde strictness (duplicated known fields,
     wrong-typed Option fields) is enforced by each shape
     decoder below, since the known-field set differs per
     shape and unknown duplicates are ignored. *)
  if trimmed = "" || trimmed.[0] <> '{' then Error Invalid_exchange_response
  else
    match J.of_string bytes with
    | Ok (J.Obj _ as j) -> Ok j
    | Ok _ -> Error Invalid_exchange_response
    | Error _ -> Error Invalid_exchange_response

(* Flatten metadata lands in a serde_json::Value map upstream,
   so duplicated metadata keys collapse last-wins (J.get) before
   the ChatgptTokenMetadata / ApiTokenMetadata decode; the
   named TokenExchangeResponse fields themselves are strict. *)
let non_empty_opt = function
  | Some s when unicode_trim s <> "" -> Some s
  | _ -> None

let token_of_response j =
  match wire_fields j with
  | None -> Error Invalid_exchange_response
  | Some fields -> (
      (* wif_product carries #[serde(default)]: absent means
         chatgpt, but a present null / wrong spelling / duplicate
         fails the enum decode. *)
      let product =
        match wire_values "wif_product" fields with
        | [] -> Some "chatgpt"
        | [ J.Str ("chatgpt" as product) ] | [ J.Str ("api" as product) ] ->
            Some product
        | _ -> None
      in
      match
        ( wire_required_string fields "access_token",
          wire_required_u64 fields "expires_in",
          wire_required_string fields "issued_token_type",
          wire_required_string fields "token_type",
          product )
      with
      | Some access_token, Some expires_in, Some issued, Some token_type,
        Some product ->
          if
            unicode_trim access_token = ""
            || issued <> access_token_type
            || String.lowercase_ascii token_type <> "bearer"
            || expires_in <= 0L
            || expires_in > Int64.of_int max_access_token_lifetime_seconds
          then Error Invalid_exchange_response
          else if product = "chatgpt" then (
            match
              ( non_empty_opt (J.get_string "chatgpt_account_id" j),
                non_empty_opt (J.get_string "chatgpt_account_user_id" j),
                non_empty_opt (J.get_string "scope" j),
                non_empty_opt (J.get_string "user_id" j) )
            with
            | Some account, Some account_user, Some scope, Some user_id -> (
                (* chatgpt_plan_type is Option<String> in the
                   metadata decode: absent/null default, a
                   wrong-typed value fails, a present blank
                   fails validation. *)
                match J.get "chatgpt_plan_type" j with
                | None | Some J.Null ->
                    Ok
                      {
                        access_token;
                        expires_in;
                        metadata =
                          Chatgpt_meta
                            {
                              chatgpt_account_id = account;
                              chatgpt_account_user_id = account_user;
                              chatgpt_plan_type = None;
                              scope;
                              user_id;
                            };
                        version = 0;
                      }
                | Some (J.Str plan) when unicode_trim plan <> "" ->
                    Ok
                      {
                        access_token;
                        expires_in;
                        metadata =
                          Chatgpt_meta
                            {
                              chatgpt_account_id = account;
                              chatgpt_account_user_id = account_user;
                              chatgpt_plan_type = Some plan;
                              scope;
                              user_id;
                            };
                        version = 0;
                      }
                | Some _ -> Error Invalid_exchange_response)
            | _ -> Error Invalid_exchange_response)
          else (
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

type grant_response = {
  grant_access_token : string;
  grant_issued_token_type : string;
  grant_token_type : string;
  grant_expires_in : int64;
  grant_expires_at : int64 option;
  grant_broker_token_endpoint : string option;
  grant_broker_issuer : string option;
  grant_has_scope : bool;
  grant_has_resource : bool;
  grant_partner_issuer : string option;
  grant_chatgpt_account_id : string option;
  grant_wif_product : string option;
  grant_has_refresh_token : bool;
  grant_has_id_token : bool;
}

(* GrantResponse derive decode: every Option field is typed, so
   a present wrong-typed value fails instead of being masked as
   absent, and a duplicated known field fails. *)
let grant_response_of_json j =
  match wire_fields j with
  | None -> None
  | Some fields -> (
      match
        ( wire_required_string fields "access_token",
          wire_required_string fields "issued_token_type",
          wire_required_string fields "token_type",
          wire_required_u64 fields "expires_in",
          wire_optional_u64 fields "expires_at",
          wire_optional_string fields "broker_token_endpoint",
          wire_optional_string fields "broker_issuer",
          wire_optional_ignored fields "scope",
          wire_optional_ignored fields "resource",
          wire_optional_string fields "partner_issuer",
          wire_optional_string fields "chatgpt_account_id",
          wire_optional_product fields "wif_product",
          wire_optional_ignored fields "refresh_token",
          wire_optional_ignored fields "id_token" )
      with
      | ( Some grant_access_token, Some grant_issued_token_type,
          Some grant_token_type, Some grant_expires_in, Some grant_expires_at,
          Some grant_broker_token_endpoint, Some grant_broker_issuer,
          Some grant_has_scope, Some grant_has_resource,
          Some grant_partner_issuer, Some grant_chatgpt_account_id,
          Some grant_wif_product, Some grant_has_refresh_token,
          Some grant_has_id_token ) ->
          Some
            {
              grant_access_token;
              grant_issued_token_type;
              grant_token_type;
              grant_expires_in;
              grant_expires_at;
              grant_broker_token_endpoint;
              grant_broker_issuer;
              grant_has_scope;
              grant_has_resource;
              grant_partner_issuer;
              grant_chatgpt_account_id;
              grant_wif_product;
              grant_has_refresh_token;
              grant_has_id_token;
            }
      | _ -> None)

let grant_response_claims ?(now = Int64.of_float (Unix.gettimeofday ())) j =
  match grant_response_of_json j with
  | None -> Error Invalid_exchange_response
  | Some response ->
      let access_token = response.grant_access_token in
      if
        response.grant_issued_token_type <> wag_token_type
        || String.lowercase_ascii response.grant_token_type <> "n_a"
        || response.grant_has_refresh_token || response.grant_has_id_token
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
                 (* Header / Claims derive decodes: Option scope,
                    nbf and platform_iss are typed, resource is
                    Option<IgnoredAny> (null is absent), iat/exp
                    are u64. *)
                 let decoded =
                   match (wire_fields header, wire_fields claims_j) with
                   | Some header_fields, Some claims_fields -> (
                       match
                         ( wire_required_string header_fields "typ",
                           wire_required_string header_fields "alg",
                           wire_required_string claims_fields "iss",
                           wire_required_string claims_fields "sub",
                           wire_required_string claims_fields "aud",
                           wire_required_string claims_fields "jti",
                           wire_optional_string claims_fields "scope",
                           wire_optional_ignored claims_fields "resource",
                           wire_optional_u64 claims_fields "nbf",
                           wire_required_u64 claims_fields "iat",
                           wire_required_u64 claims_fields "exp",
                           wire_optional_string claims_fields "platform_iss" )
                       with
                       | ( Some typ, Some alg, Some iss, Some sub, Some aud,
                           Some jti, Some scope, Some has_resource, Some nbf,
                           Some iat, Some exp, Some platform_iss ) ->
                           Some
                             ( typ, alg,
                               {
                                 iss;
                                 sub;
                                 aud;
                                 jti;
                                 scope;
                                 has_resource;
                                 nbf;
                                 iat;
                                 exp;
                                 platform_iss;
                               } )
                       | _ -> None)
                   | _ -> None
                 in
                 match decoded with
                 | Some (typ, alg, claims) ->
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
                       || claims.iss = "" || claims.sub = ""
                       || claims.aud = "" || claims.jti = ""
                       || (match claims.scope with
                           | Some s -> unicode_trim s = ""
                           | None -> false)
                       || (match claims.nbf with
                           | Some nbf -> nbf > now
                           | None -> false)
                       || not
                            (valid_window ~iat:claims.iat ~exp:claims.exp
                               ~expires_in:response.grant_expires_in ~now)
                       || Option.value response.grant_expires_at
                            ~default:claims.exp
                          <> claims.exp
                     then Error Invalid_exchange_response
                     else Ok (access_token, claims)
                 | None -> Error Invalid_exchange_response)
             | _ -> Error Invalid_exchange_response)
         | _ -> Error Invalid_exchange_response)

let workload_grant ~send ~(config : config) ~token_url route =
  if
    unicode_trim route.workspace_id = ""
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
                        match
                          ( grant_response_claims first,
                            grant_response_of_json first )
                        with
                        | Error e, _ -> Error e
                        | Ok _, None -> Error Invalid_exchange_response
                        | Ok (first_token, platform), Some first_response ->
                            let advertised_ok =
                              match
                                first_response.grant_broker_token_endpoint
                              with
                              | None -> true
                              | Some advertised -> (
                                  match parse advertised with
                                  | Ok v -> v = endpoint
                                  | Error _ -> false)
                            in
                            if
                              (not advertised_ok)
                              || first_response.grant_wif_product
                                 <> Some "chatgpt"
                              || first_response.grant_expires_at
                                 <> Some platform.exp
                              || first_response.grant_chatgpt_account_id
                                 <> Some route.workspace_id
                              || platform.iss <> route.platform_issuer
                              || platform.aud <> route.broker_issuer
                              || first_response.grant_has_scope
                              || first_response.grant_has_resource
                              || (match first_response.grant_broker_issuer with
                                  | Some issuer ->
                                      issuer <> route.broker_issuer
                                  | None -> false)
                              || platform.scope <> None || platform.has_resource
                              || (match first_response.grant_partner_issuer with
                                  | Some issuer ->
                                      issuer <> route.partner_issuer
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
