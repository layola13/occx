(* Unit-test round 31 (appserver line, tui-support ninth
   round): environment/add trusted-header gate URL /
   loopback value arms, semantic 1:1 from upstream
   exec-server/src/environment/connect_options.rs
   (into_transport_params: only when trusted headers are
   present is the URL parsed with url::Url::parse, and
   the destination must be wss:// or loopback --
   Host::Domain "localhost" case-insensitive,
   Host::Ipv4 is_loopback (127.0.0.0/8), Host::Ipv6
   is_loopback (::1 only)) and
   app-server/src/request_processors/
   environment_processor.rs (every ExecServerError::
   Protocol rejection reaches the wire as invalid_request
   -32600 with the Display prefix "exec-server protocol
   error: ").

   The url crate parses WHATWG hosts, so the loopback
   surface is wider and narrower than dotted-decimal
   spelling: 127.1, 127.0.1, 2130706433, 0x7f000001,
   0177.0.0.1 and 127.0.0.1. are all 127.0.0.1;
   127.999.1.1 / 127.0.0.256 end in a number but fail
   IPv4 parsing ("invalid IPv4 address") instead of
   falling back to a domain; [0:0:0:0:0:0:0:1] is ::1
   while [::ffff:127.0.0.1] is not loopback; a bracketed
   non-IPv6 host is "invalid IPv6 address"; localhost.
   (trailing dot) is a different domain and not
   loopback; an empty port (ws://127.0.0.1:/) parses.

   What the probes found: production classified
   loopback by dotted-decimal spelling only, so the
   short/hex/octal/single-number 127 forms and the
   expanded ::1 form were rejected with trusted headers
   (fail-closed deviation), while 127.999.1.1 was
   accepted as loopback and registered with the bearer
   header (fail-open: upstream rejects the URL before
   registration), a bracketed garbage host reported the
   headers gate instead of the invalid-IPv6 wording, an
   empty port reported "invalid port number", and every
   environment/add protocol rejection lacked the
   "exec-server protocol error: " wire prefix.  This
   module is the shared decision surface the production
   validate_add now calls.

   Lion four-class: pure semantic = host classification
   + gate wording below; mock IO = in-process dispatch
   probes in codex_selftest.ml (rejections register
   nothing, status stays unknown; accepted loopback
   forms register pending); blocked = the 14 native
   census arms (13 windows / 1 macOS, re-audited per
   arm this round, none fake-converted); implementation
   detail = none beyond the pinned wording.  Registered
   residuals, not faked: IDNA/punycode domain parsing,
   percent-encoded hosts and special-scheme missing-
   slashes forms (ws:127.0.0.1) stay outside this
   classifier.  ococ overlap: none (no app-server
   environment surface); registered only. *)

let blocked_count = 14
let blocked_windows_count = 13
let blocked_macos_count = 1
let blocked_converted_this_round = 0

let transcribed_modules =
  [
    "exec-server/src/environment/connect_options.rs";
    "app-server/src/request_processors/environment_processor.rs";
    "exec-server/src/client.rs";
  ]

let protocol_error_prefix = "exec-server protocol error: "

let headers_gate_message =
  protocol_error_prefix
  ^ "exec-server WebSocket headers require wss:// or a \
     loopback destination"

type host_class = Loopback | Non_loopback

let lowercase = String.lowercase_ascii

let is_digit c = c >= '0' && c <= '9'

(* WHATWG IPv4 number parser: 0x hex, leading-0 octal,
   else decimal; an empty remainder after the radix
   prefix is 0.  Values are capped above 2^32 so the
   range checks below reject them. *)
let ipv4_number text =
  let len = String.length text in
  if len = 0 then None
  else
    let radix, digits =
      if len >= 2 && text.[0] = '0' && (text.[1] = 'x' || text.[1] = 'X')
      then (16, String.sub text 2 (len - 2))
      else if len >= 2 && text.[0] = '0' then
        (8, String.sub text 1 (len - 1))
      else (10, text)
    in
    if digits = "" then Some 0L
    else
      let digit_value c =
        if is_digit c then Some (Char.code c - Char.code '0')
        else if c >= 'a' && c <= 'f' then
          Some (Char.code c - Char.code 'a' + 10)
        else if c >= 'A' && c <= 'F' then
          Some (Char.code c - Char.code 'A' + 10)
        else None
      in
      let rec go index acc =
        if index = String.length digits then Some acc
        else
          match digit_value digits.[index] with
          | Some value when value < radix ->
              let acc =
                Int64.add
                  (Int64.mul acc (Int64.of_int radix))
                  (Int64.of_int value)
              in
              go (index + 1)
                (if acc > 0x1_0000_0000L then 0x1_0000_0001L
                 else acc)
          | _ -> None
      in
      go 0 0L

(* WHATWG ends-in-a-number check: decides IPv4 vs domain. *)
let ends_in_number parts =
  let last =
    match List.rev parts with
    | "" :: second :: _ -> second
    | last :: _ -> last
    | [] -> ""
  in
  last <> ""
  && (String.for_all is_digit last || ipv4_number last <> None)

(* WHATWG IPv4 parser.  Returns the 32-bit address. *)
let parse_ipv4 parts =
  let parts =
    match List.rev parts with
    | "" :: rest when List.length parts > 1 -> List.rev rest
    | _ -> parts
  in
  let count = List.length parts in
  if count > 4 then None
  else
    let numbers =
      List.fold_right
        (fun part acc ->
          match (ipv4_number part, acc) with
          | Some value, Some values -> Some (value :: values)
          | _ -> None)
        parts (Some [])
    in
    match numbers with
    | None -> None
    | Some numbers ->
        let rec check_leading = function
          | [] | [ _ ] -> true
          | value :: rest -> value <= 255L && check_leading rest
        in
        let last = List.nth numbers (count - 1) in
        let last_limit =
          Int64.shift_left 1L (8 * (5 - count))
        in
        if (not (check_leading numbers)) || last >= last_limit
        then None
        else
          let rec address index = function
            | [] -> 0L
            | [ value ] -> value
            | value :: rest ->
                Int64.add
                  (Int64.mul value
                     (Int64.shift_left 1L (8 * (3 - index))))
                  (address (index + 1) rest)
          in
          Some (address 0 numbers)

let classify_domain_or_ipv4 host =
  let parts = String.split_on_char '.' host in
  if ends_in_number parts then
    match parse_ipv4 parts with
    | Some address ->
        Ok
          (if Int64.shift_right_logical address 24 = 127L then
             Loopback
           else Non_loopback)
    | None -> Error "invalid IPv4 address"
  else if lowercase host = "localhost" then Ok Loopback
  else Ok Non_loopback

(* WHATWG IPv6 parser, reduced to the loopback question:
   valid syntax (groups, one :: compression, embedded
   dotted-decimal IPv4 tail) and value exactly ::1. *)
let classify_ipv6 host =
  let len = String.length host in
  let hex_group text =
    let n = String.length text in
    if n = 0 || n > 4 then None
    else
      let rec go index acc =
        if index = n then Some acc
        else
          let c = text.[index] in
          let value =
            if is_digit c then Some (Char.code c - Char.code '0')
            else if c >= 'a' && c <= 'f' then
              Some (Char.code c - Char.code 'a' + 10)
            else if c >= 'A' && c <= 'F' then
              Some (Char.code c - Char.code 'A' + 10)
            else None
          in
          match value with
          | Some value -> go (index + 1) ((acc * 16) + value)
          | None -> None
      in
      go 0 0
  in
  let ipv4_tail text =
    match String.split_on_char '.' text with
    | [ a; b; c; d ] ->
        let piece part =
          if
            part = "" || not (String.for_all is_digit part)
            || (String.length part > 1 && part.[0] = '0')
          then None
          else
            match int_of_string_opt part with
            | Some value when value <= 255 -> Some value
            | _ -> None
        in
        (match (piece a, piece b, piece c, piece d) with
        | Some a, Some b, Some c, Some d ->
            Some [ (a * 256) + b; (c * 256) + d ]
        | _ -> None)
    | _ -> None
  in
  let groups_of text =
    if text = "" then Some []
    else
      let parts = String.split_on_char ':' text in
      let rec go = function
        | [] -> Some []
        | [ last ] when String.contains last '.' -> ipv4_tail last
        | part :: rest -> (
            match (hex_group part, go rest) with
            | Some value, Some values -> Some (value :: values)
            | _ -> None)
      in
      go parts
  in
  let find_double_colon =
    let rec go index =
      if index + 1 >= len then None
      else if host.[index] = ':' && host.[index + 1] = ':' then
        Some index
      else go (index + 1)
    in
    go 0
  in
  let expanded =
    match find_double_colon with
    | Some index ->
        let head = String.sub host 0 index in
        let tail =
          String.sub host (index + 2) (len - index - 2)
        in
        if String.contains tail ':' && groups_of tail = None then
          None
        else
          (match (groups_of head, groups_of tail) with
          | Some head_groups, Some tail_groups ->
              let present =
                List.length head_groups + List.length tail_groups
              in
              if present >= 8 then None
              else
                Some
                  (head_groups
                  @ List.init (8 - present) (fun _ -> 0)
                  @ tail_groups)
          | _ -> None)
    | None -> (
        match groups_of host with
        | Some groups when List.length groups = 8 -> Some groups
        | _ -> None)
  in
  match expanded with
  | Some [ 0; 0; 0; 0; 0; 0; 0; 1 ] -> Ok Loopback
  | Some _ -> Ok Non_loopback
  | None -> Error "invalid IPv6 address"

let find_substring needle text =
  let ln = String.length needle and lt = String.length text in
  let rec go index =
    if index + ln > lt then None
    else if String.sub text index ln = needle then Some index
    else go (index + 1)
  in
  go 0

let is_scheme_char c =
  (c >= 'a' && c <= 'z')
  || (c >= 'A' && c <= 'Z')
  || is_digit c || c = '+' || c = '-' || c = '.'

(* Minimal url::Url::parse surface for the header gate:
   scheme "://" authority, optional userinfo, bracketed
   IPv6 or domain/IPv4 host, optional port (empty port
   parses, >65535 is "invalid port number").  Returns
   the lowercased scheme and the host class, or the url
   crate error wording. *)
let classify_url url =
  match find_substring "://" url with
  | None -> Error "relative URL without a base"
  | Some scheme_end ->
      let scheme = String.sub url 0 scheme_end in
      if
        scheme = ""
        || not
             ((scheme.[0] >= 'a' && scheme.[0] <= 'z')
             || (scheme.[0] >= 'A' && scheme.[0] <= 'Z'))
        || not (String.for_all is_scheme_char scheme)
      then Error "relative URL without a base"
      else
        let rest =
          String.sub url (scheme_end + 3)
            (String.length url - scheme_end - 3)
        in
        let authority_end =
          let rec scan index =
            if index >= String.length rest then index
            else
              match rest.[index] with
              | '/' | '?' | '#' -> index
              | _ -> scan (index + 1)
          in
          scan 0
        in
        let authority = String.sub rest 0 authority_end in
        let host_port =
          match String.rindex_opt authority '@' with
          | Some at ->
              String.sub authority (at + 1)
                (String.length authority - at - 1)
          | None -> authority
        in
        let host, port, bracketed =
          if String.length host_port > 0 && host_port.[0] = '['
          then
            match String.index_opt host_port ']' with
            | Some close ->
                let host = String.sub host_port 1 (close - 1) in
                let tail =
                  String.sub host_port (close + 1)
                    (String.length host_port - close - 1)
                in
                if tail = "" then (host, None, true)
                else if tail.[0] = ':' then
                  ( host,
                    Some
                      (String.sub tail 1
                         (String.length tail - 1)),
                    true )
                else (host, Some tail, true)
            | None -> (host_port, None, true)
          else
            match String.rindex_opt host_port ':' with
            | Some colon ->
                ( String.sub host_port 0 colon,
                  Some
                    (String.sub host_port (colon + 1)
                       (String.length host_port - colon - 1)),
                  false )
            | None -> (host_port, None, false)
        in
        if host = "" then Error "empty host"
        else
          match port with
          | Some digits
            when digits <> ""
                 && (not (String.for_all is_digit digits)
                    || (match int_of_string_opt digits with
                       | Some value -> value > 65535
                       | None -> true)) ->
              Error "invalid port number"
          | _ -> (
              let classified =
                if bracketed then
                  if
                    String.length host_port > 0
                    && host_port.[0] = '['
                    && String.index_opt host_port ']' = None
                  then Error "invalid IPv6 address"
                  else classify_ipv6 host
                else classify_domain_or_ipv4 host
              in
              match classified with
              | Ok host_class -> Ok (lowercase scheme, host_class)
              | Error _ as error -> error)

(* into_transport_params header gate: parse first, then
   wss-or-loopback.  Full wire wording, prefix included. *)
let header_gate_error url =
  match classify_url url with
  | Error message ->
      Some
        (protocol_error_prefix
        ^ "invalid exec-server WebSocket URL: " ^ message)
  | Ok (scheme, host_class) ->
      if scheme <> "wss" && host_class <> Loopback then
        Some headers_gate_message
      else None
