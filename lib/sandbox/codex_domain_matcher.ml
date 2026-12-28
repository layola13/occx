(* Network domain pattern matching for managed-network allow/deny
   lists.

   Upstream: codex-rs/network-proxy/src/domain_matcher.rs
   (DomainPatternSet, validated_pattern, normalize_host,
   expand_domain_pattern, byte-glob matches) and the domain decision
   shape of connect_policy.rs (deny wins over allow; no allow match
   means deny when an allowlist is configured). Baseline:
   openai/codex HEAD 52baeae.

   The proxy process itself (network-proxy crate: HTTP CONNECT /
   SOCKS5 listeners, TLS interception, credential brokering) is a
   separate track (OCCX-054/067); this module is the pure policy
   core the sandbox helper and that track share, transcribed here
   because execpolicy compiled_network_domains feeds it and the
   helper's managed-network context is its enforcement point.
   Callers normalize candidate hosts before matching; no IDNA
   conversion is performed. Byte matching preserves the historical
   globset wildcard semantics.

   ococ reuse: none applicable (ococ has no domain allowlist
   matcher; permission.ml is the approval popup). *)

type global_wildcard = Allow_global | Reject_global

type domain_pattern_set = {
  patterns : string list; (* expanded byte-glob patterns *)
  restricted_ip_literals : string list; (* canonical IP spellings *)
}

(* ---- IP literal recognition: std IpAddr parse / Display
   semantics (round 58 audit: the earlier loose group check
   accepted "1:2", "1::2::3" and "::::" as IPv6, canonicalization
   only knew the dotted ::ffff:/64:ff9b:: spellings, and numeric
   IPv4 spellings never entered the restricted set, so a deny
   rule written "2130706433" or "0:0:0:0:0:0:0:1" did not
   restrict 127.0.0.1 / ::1 as upstream does) ---- *)

let parse_ipv4 s =
  match String.split_on_char '.' s with
  | [ a; b; c; d ] ->
      let octet x =
        if x = "" || String.length x > 3 then None
        else if
          String.for_all (fun ch -> ch >= '0' && ch <= '9') x
          && (String.length x = 1 || x.[0] <> '0')
        then
          match int_of_string_opt x with
          | Some n when n <= 255 -> Some n
          | _ -> None
        else None
      in
      (match (octet a, octet b, octet c, octet d) with
       | Some a, Some b, Some c, Some d -> Some (a, b, c, d)
       | _ -> None)
  | _ -> None

type ip_addr = Ipv4_addr of (int * int * int * int) | Ipv6_addr of int list

(* std Ipv6Addr parse: eight 16-bit groups, "::" at most once and
   compressing at least one group, optional embedded dotted-quad
   tail counting as two groups, no zone id. *)
let parse_ipv6_segments s =
  let hex_group g =
    if g = "" || String.length g > 4 then None
    else if
      String.for_all
        (fun ch ->
          (ch >= '0' && ch <= '9')
          || (ch >= 'a' && ch <= 'f')
          || (ch >= 'A' && ch <= 'F'))
        g
    then int_of_string_opt ("0x" ^ g)
    else None
  in
  let parse_side side =
    if side = "" then Some []
    else
      let parts = String.split_on_char ':' side in
      let rec go acc = function
        | [] -> Some (List.rev acc)
        | [ last ] -> (
            match parse_ipv4 last with
            | Some (a, b, c, d) ->
                Some (List.rev acc @ [ (a lsl 8) lor b; (c lsl 8) lor d ])
            | None -> (
                match hex_group last with
                | Some v -> Some (List.rev (v :: acc))
                | None -> None))
        | g :: rest -> (
            match hex_group g with
            | Some v -> go (v :: acc) rest
            | None -> None)
      in
      go [] parts
  in
  let find_double_colon =
    let n = String.length s in
    let rec go i acc =
      if i + 1 >= n then List.rev acc
      else if s.[i] = ':' && s.[i + 1] = ':' then go (i + 2) (i :: acc)
      else go (i + 1) acc
    in
    go 0 []
  in
  match find_double_colon with
  | [] -> (
      match parse_side s with
      | Some segs when List.length segs = 8 -> Some segs
      | _ -> None)
  | [ i ] -> (
      let left = String.sub s 0 i in
      let right = String.sub s (i + 2) (String.length s - i - 2) in
      match (parse_side left, parse_side right) with
      | Some l, Some r ->
          let missing = 8 - List.length l - List.length r in
          if missing < 1 then None
          else Some (l @ List.init missing (fun _ -> 0) @ r)
      | _ -> None)
  | _ -> None

let parse_ip_addr s =
  match parse_ipv4 s with
  | Some quad -> Some (Ipv4_addr quad)
  | None -> (
      match parse_ipv6_segments s with
      | Some segs -> Some (Ipv6_addr segs)
      | None -> None)

let is_ipv6_literal s = parse_ipv6_segments s <> None

let is_ip_literal s = parse_ip_addr s <> None

let ipv4_to_string (a, b, c, d) = Printf.sprintf "%d.%d.%d.%d" a b c d

(* std Ipv6Addr Display: lowercase hex, longest zero run of
   length >= 2 compressed (first such run wins), IPv4-mapped and
   IPv4-compatible forms printed with a dotted tail. *)
let ipv6_to_string segs =
  let dotted_tail hi lo =
    Printf.sprintf "%d.%d.%d.%d" (hi lsr 8) (hi land 0xFF) (lo lsr 8)
      (lo land 0xFF)
  in
  match segs with
  | [ 0; 0; 0; 0; 0; 0; 0; 0 ] -> "::"
  | [ 0; 0; 0; 0; 0; 0; 0; 1 ] -> "::1"
  | [ 0; 0; 0; 0; 0; 0; hi; lo ] -> "::" ^ dotted_tail hi lo
  | [ 0; 0; 0; 0; 0; 0xFFFF; hi; lo ] -> "::ffff:" ^ dotted_tail hi lo
  | _ ->
      let arr = Array.of_list segs in
      let best_start = ref (-1) and best_len = ref 0 in
      let i = ref 0 in
      while !i < 8 do
        if arr.(!i) = 0 then begin
          let j = ref !i in
          while !j < 8 && arr.(!j) = 0 do
            incr j
          done;
          if !j - !i > !best_len then begin
            best_start := !i;
            best_len := !j - !i
          end;
          i := !j
        end
        else incr i
      done;
      if !best_len < 2 then
        String.concat ":" (List.map (Printf.sprintf "%x") segs)
      else
        let left =
          List.init !best_start (fun k -> Printf.sprintf "%x" arr.(k))
        in
        let right =
          List.init
            (8 - !best_start - !best_len)
            (fun k -> Printf.sprintf "%x" arr.(!best_start + !best_len + k))
        in
        String.concat ":" left ^ "::" ^ String.concat ":" right

let ip_to_string = function
  | Ipv4_addr quad -> ipv4_to_string quad
  | Ipv6_addr segs -> ipv6_to_string segs

(* Ipv6Addr::to_ipv4_mapped / to_canonical and policy.rs
   canonical_ip_for_restrictions: the NAT64 well-known prefix
   64:ff9b::/96 and IPv4-mapped forms embed the IPv4 destination;
   the IPv4-compatible ::a.b.c.d form is NOT canonicalized. *)
let canonical_ip_addr = function
  | Ipv4_addr _ as ip -> ip
  | Ipv6_addr [ 0x64; 0xFF9B; 0; 0; 0; 0; hi; lo ] ->
      Ipv4_addr (hi lsr 8, hi land 0xFF, lo lsr 8, lo land 0xFF)
  | Ipv6_addr [ 0; 0; 0; 0; 0; 0xFFFF; hi; lo ] ->
      Ipv4_addr (hi lsr 8, hi land 0xFF, lo lsr 8, lo land 0xFF)
  | Ipv6_addr _ as ip -> ip

let canonical_ip_for_restrictions s =
  match parse_ip_addr s with
  | Some ip -> ip_to_string (canonical_ip_addr ip)
  | None -> String.lowercase_ascii s

let unscoped_ip_literal host =
  match String.index_opt host '%' with
  | None -> None
  | Some i ->
      let ip = String.sub host 0 i in
      if is_ip_literal ip then Some ip else None

(* policy.rs is_non_public_ipv4 / is_non_public_ipv6 /
   is_non_public_ip, needed by is_local_literal below. *)
let ipv4_in_cidr (a, b, c, d) (ba, bb, bc, bd) prefix =
  let to_int (w, x, y, z) = (w lsl 24) lor (x lsl 16) lor (y lsl 8) lor z in
  if prefix = 0 then true
  else
    let mask = (-1) lsl (32 - prefix) in
    to_int (a, b, c, d) land mask = to_int (ba, bb, bc, bd) land mask

let is_non_public_ipv4 ((a, b, _, _) as ip) =
  a = 127
  || a = 10
  || (a = 172 && b >= 16 && b <= 31)
  || (a = 192 && b = 168)
  || (a = 169 && b = 254)
  || ip = (0, 0, 0, 0)
  || (a >= 224 && a <= 239)
  || ip = (255, 255, 255, 255)
  || ipv4_in_cidr ip (0, 0, 0, 0) 8
  || ipv4_in_cidr ip (100, 64, 0, 0) 10
  || ipv4_in_cidr ip (192, 0, 0, 0) 24
  || ipv4_in_cidr ip (192, 0, 2, 0) 24
  || ipv4_in_cidr ip (198, 18, 0, 0) 15
  || ipv4_in_cidr ip (198, 51, 100, 0) 24
  || ipv4_in_cidr ip (203, 0, 113, 0) 24
  || ipv4_in_cidr ip (240, 0, 0, 0) 4

let ipv6_to_ipv4 = function
  | [ 0; 0; 0; 0; 0; 0xFFFF; hi; lo ] | [ 0; 0; 0; 0; 0; 0; hi; lo ] ->
      Some (hi lsr 8, hi land 0xFF, lo lsr 8, lo land 0xFF)
  | _ -> None

let is_non_public_ipv6 segs =
  match ipv6_to_ipv4 segs with
  | Some v4 -> is_non_public_ipv4 v4 || segs = [ 0; 0; 0; 0; 0; 0; 0; 1 ]
  | None ->
      (match segs with 0x64 :: 0xFF9B :: 1 :: _ -> true | _ -> false)
      || segs = [ 0; 0; 0; 0; 0; 0; 0; 1 ]
      || List.for_all (( = ) 0) segs
      || (match segs with s :: _ -> s land 0xFF00 = 0xFF00 | [] -> false)
      || (match segs with s :: _ -> s land 0xFE00 = 0xFC00 | [] -> false)
      || (match segs with s :: _ -> s land 0xFFC0 = 0xFE80 | [] -> false)

let is_non_public_ip ip =
  match canonical_ip_addr ip with
  | Ipv4_addr quad -> is_non_public_ipv4 quad
  | Ipv6_addr segs -> is_non_public_ipv6 segs

(* policy.rs numeric_host_address: std parse first, then the
   WHATWG numeric IPv4 spellings (shortened, integer, octal, hex)
   behind the digit/hexdigit/dot/x gate.  Returns the canonical
   spelling; callers needing the typed address parse it back. *)
let parse_whatwg_ipv4 host =
  let parts = String.split_on_char '.' host in
  let parts =
    match List.rev parts with
    | "" :: rest when List.length parts > 1 -> List.rev rest
    | _ -> parts
  in
  if parts = [] || List.length parts > 4 then None
  else
    let parse_part s =
      if s = "" then None
      else if
        String.length s >= 2 && s.[0] = '0' && (s.[1] = 'x' || s.[1] = 'X')
      then
        let digits = String.sub s 2 (String.length s - 2) in
        if digits = "" then Some 0L
        else try Some (Int64.of_string ("0x" ^ digits)) with _ -> None
      else if String.length s >= 2 && s.[0] = '0' then
        try Some (Int64.of_string ("0o" ^ s)) with _ -> None
      else try Some (Int64.of_string s) with _ -> None
    in
    let values = List.map parse_part parts in
    if List.exists Option.is_none values then None
    else
      let values = List.map Option.get values in
      let n = List.length values in
      let last = List.nth values (n - 1) in
      let head = List.filteri (fun i _ -> i < n - 1) values in
      if List.exists (fun v -> v > 255L) head then None
      else if last >= Int64.shift_left 1L (8 * (5 - n)) then None
      else
        let addr =
          List.fold_left
            (fun acc (i, v) ->
              Int64.logor acc (Int64.shift_left v (8 * (3 - i))))
            last
            (List.mapi (fun i v -> (i, v)) head)
        in
        Some
          ( Int64.to_int (Int64.shift_right_logical addr 24) land 0xFF,
            Int64.to_int (Int64.shift_right_logical addr 16) land 0xFF,
            Int64.to_int (Int64.shift_right_logical addr 8) land 0xFF,
            Int64.to_int addr land 0xFF )

let numeric_host_address host =
  let host = Option.value (unscoped_ip_literal host) ~default:host in
  match parse_ip_addr host with
  | Some ip -> Some ip
  | None ->
      if
        host = ""
        || not (host.[0] >= '0' && host.[0] <= '9')
        || not
             (String.for_all
                (fun c ->
                  (c >= '0' && c <= '9')
                  || (c >= 'a' && c <= 'f')
                  || (c >= 'A' && c <= 'F')
                  || c = '.' || c = 'x' || c = 'X')
                host)
      then None
      else
        match parse_whatwg_ipv4 host with
        | Some quad -> Some (Ipv4_addr quad)
        | None -> None

(* ---- host normalization (domain_matcher.rs) ---- *)

(* Rust char::is_whitespace (Unicode White_Space property) over
   UTF-8 bytes; invalid sequences are not whitespace. *)
let utf8_codepoint_at s i =
  let n = String.length s in
  let byte k = Char.code s.[k] in
  if i >= n then None
  else
    let b0 = byte i in
    if b0 < 0x80 then Some (b0, 1)
    else if b0 >= 0xC2 && b0 <= 0xDF && i + 1 < n && byte (i + 1) land 0xC0 = 0x80
    then Some (((b0 land 0x1F) lsl 6) lor (byte (i + 1) land 0x3F), 2)
    else if
      b0 >= 0xE0 && b0 <= 0xEF && i + 2 < n
      && byte (i + 1) land 0xC0 = 0x80
      && byte (i + 2) land 0xC0 = 0x80
    then
      Some
        ( ((b0 land 0x0F) lsl 12)
          lor ((byte (i + 1) land 0x3F) lsl 6)
          lor (byte (i + 2) land 0x3F),
          3 )
    else if
      b0 >= 0xF0 && b0 <= 0xF4 && i + 3 < n
      && byte (i + 1) land 0xC0 = 0x80
      && byte (i + 2) land 0xC0 = 0x80
      && byte (i + 3) land 0xC0 = 0x80
    then
      Some
        ( ((b0 land 0x07) lsl 18)
          lor ((byte (i + 1) land 0x3F) lsl 12)
          lor ((byte (i + 2) land 0x3F) lsl 6)
          lor (byte (i + 3) land 0x3F),
          4 )
    else None

let is_unicode_whitespace cp =
  List.mem cp
    [ 0x09; 0x0A; 0x0B; 0x0C; 0x0D; 0x20; 0x85; 0xA0; 0x1680; 0x2000;
      0x2001; 0x2002; 0x2003; 0x2004; 0x2005; 0x2006; 0x2007; 0x2008;
      0x2009; 0x200A; 0x2028; 0x2029; 0x202F; 0x205F; 0x3000 ]

let contains_unicode_whitespace s =
  let rec go i =
    if i >= String.length s then false
    else
      match utf8_codepoint_at s i with
      | Some (cp, len) -> is_unicode_whitespace cp || go (i + len)
      | None -> go (i + 1)
  in
  go 0

let trim s =
  let n = String.length s in
  let i = ref 0 in
  let advancing = ref true in
  while !advancing && !i < n do
    match utf8_codepoint_at s !i with
    | Some (cp, len) when is_unicode_whitespace cp -> i := !i + len
    | _ -> advancing := false
  done;
  let j = ref n in
  let last_codepoint_start k =
    if k <= !i then !i
    else if Char.code s.[k - 1] < 0x80 then k - 1
    else
      let rec back m =
        if m <= !i then !i
        else if Char.code s.[m] land 0xC0 <> 0x80 then m
        else back (m - 1)
      in
      back (k - 1)
  in
  let trimming = ref true in
  while !trimming && !j > !i do
    let start = last_codepoint_start !j in
    match utf8_codepoint_at s start with
    | Some (cp, len) when is_unicode_whitespace cp && start + len = !j ->
        j := start
    | _ -> trimming := false
  done;
  if !j <= !i then "" else String.sub s !i (!j - !i)

let trim_end_dots s =
  let n = ref (String.length s) in
  while !n > 0 && s.[!n - 1] = '.' do
    decr n
  done;
  String.sub s 0 !n

let normalize_ip_literal host =
  if is_ip_literal host then Some host
  else
    let try_delim delim =
      match
        let ld = String.length delim in
        let rec find i =
          if i + ld > String.length host then None
          else if String.sub host i ld = delim then Some i
          else find (i + 1)
        in
        find 0
      with
      | Some i ->
          let ip = String.sub host 0 i in
          if is_ip_literal ip then
            Some
              (ip ^ "%"
              ^ String.sub host (i + String.length delim)
                  (String.length host - i - String.length delim))
          else None
      | None -> None
    in
    match try_delim "%25" with
    | Some _ as r -> r
    | None -> try_delim "%"

let normalize_dns_host_or_ip_literal host =
  let host = trim_end_dots (String.lowercase_ascii host) in
  match normalize_ip_literal host with Some ip -> ip | None -> host

(* Normalize host fragments for policy matching (trim whitespace,
   strip ports/brackets, lowercase). *)
let normalize_host host =
  let host = trim host in
  if String.length host > 0 && host.[0] = '[' then
    match String.index_opt host ']' with
    | Some end_ ->
        normalize_dns_host_or_ip_literal (String.sub host 1 (end_ - 1))
    | None -> normalize_dns_host_or_ip_literal host
  else if
    (* exactly one ':' -> strip :port; unbracketed IPv6 untouched *)
    List.length (String.split_on_char ':' host) = 2
  then
    let host = List.hd (String.split_on_char ':' host) in
    normalize_dns_host_or_ip_literal host
  else normalize_dns_host_or_ip_literal host

let normalize_pattern pattern =
  let pattern = trim pattern in
  if pattern = "*" then "*"
  else
    let prefix, remainder =
      if
        String.length pattern >= 3 && String.sub pattern 0 3 = "**."
      then ("**.", String.sub pattern 3 (String.length pattern - 3))
      else if
        String.length pattern >= 2 && String.sub pattern 0 2 = "*."
      then ("*.", String.sub pattern 2 (String.length pattern - 2))
      else ("", pattern)
    in
    let remainder = normalize_host remainder in
    if prefix = "" then remainder else prefix ^ remainder

let expand_domain_pattern pattern =
  let pattern = trim pattern in
  let domain =
    if String.length pattern >= 3 && String.sub pattern 0 3 = "**." then
      Some (String.sub pattern 3 (String.length pattern - 3))
    else if String.length pattern >= 2 && String.sub pattern 0 2 = "*." then
      Some (String.sub pattern 2 (String.length pattern - 2))
    else None
  in
  match domain with
  | None -> [ pattern ]
  | Some domain ->
      let domain = trim domain in
      if domain = "" then [ "" ]
      else if String.length pattern >= 3 && String.sub pattern 0 3 = "**."
      then [ domain; "?*." ^ domain ]
      else [ "?*." ^ domain ]

let is_global_wildcard_domain_pattern pattern =
  List.mem "*" (expand_domain_pattern (normalize_pattern pattern))

(* ---- pattern validation (validated_pattern, wording verbatim) ---- *)

let contains_sub s sub =
  let ls = String.length s and ln = String.length sub in
  let rec go i =
    if i + ln > ls then false
    else if String.sub s i ln = sub then true
    else go (i + 1)
  in
  ln = 0 || go 0

let validated_pattern pattern global_wildcard =
  if
    global_wildcard = Reject_global
    && is_global_wildcard_domain_pattern pattern
  then
    Error
      "unsupported global wildcard domain pattern \"*\"; use exact hosts \
       or scoped wildcards like *.example.com or **.example.com"
  else
    let raw = trim pattern in
    if
      String.exists
        (fun ch -> ch = '{' || ch = '}' || ch = '\\' || ch = '/')
        raw
      || contains_unicode_whitespace raw
    then Error (Printf.sprintf "unsupported domain pattern syntax: %s" pattern)
    else
      let host =
        if String.length raw >= 3 && String.sub raw 0 3 = "**." then
          String.sub raw 3 (String.length raw - 3)
        else if String.length raw >= 2 && String.sub raw 0 2 = "*." then
          String.sub raw 2 (String.length raw - 2)
        else raw
      in
      if contains_sub host "**" then
        Error (Printf.sprintf "unsupported repeated wildcard: %s" pattern)
      else if String.contains host '[' || String.contains host ']' then
        let literal_ok =
          if String.length host > 0 && host.[0] = '[' then
            match String.index_opt host ']' with
            | Some i ->
                let ip = String.sub host 1 (i - 1) in
                let suffix =
                  String.sub host (i + 1) (String.length host - i - 1)
                in
                let normalized = normalize_dns_host_or_ip_literal ip in
                let unscoped =
                  match String.index_opt normalized '%' with
                  | Some j -> String.sub normalized 0 j
                  | None -> normalized
                in
                (not (String.contains ip '[' || String.contains ip ']'))
                && (normalized = "*" || is_ipv6_literal unscoped)
                && (not (String.contains suffix '[' || String.contains suffix ']'))
                && (String.for_all (fun ch -> ch = '.') suffix
                   || (String.length suffix > 0 && suffix.[0] = ':'))
            | None -> false
          else false
        in
        if not literal_ok then
          Error
            (Printf.sprintf
               "brackets are only supported for IPv6 literals or [*]: %s"
               pattern)
        else
          let normalized = normalize_pattern pattern in
          if List.mem normalized [ ""; "*."; "**." ] then
            Error "domain pattern is empty"
          else Ok normalized
      else
        let normalized = normalize_pattern pattern in
        if List.mem normalized [ ""; "*."; "**." ] then
          Error "domain pattern is empty"
        else Ok normalized

let canonical_pattern pattern global_wildcard =
  match validated_pattern pattern global_wildcard with
  | Error e -> Error e
  | Ok pattern ->
      (* Subdomains-only selectors compile to one byte glob with this
         prefix; the explicitly written glob is the same selector. *)
      if String.length pattern >= 3 && String.sub pattern 0 3 = "?*." then
        Ok ("*." ^ String.sub pattern 3 (String.length pattern - 3))
      else Ok pattern

let restrictive_pattern_identity pattern =
  match parse_ipv6_segments pattern with
  | Some segs -> ipv6_to_string segs
  | None -> pattern

(* Validate and normalize an allow selector using the proxy
   matcher's syntax.  policy.rs is_local_literal: exact
   "localhost" or a non-public IP literal under std parse (the
   numeric WHATWG spellings deliberately do not qualify, and no
   normalization happens here -- callers pass a normalized host). *)
let is_local_literal host =
  let unscoped = Option.value (unscoped_ip_literal host) ~default:host in
  host = "localhost"
  ||
  match parse_ip_addr unscoped with
  | Some ip -> is_non_public_ip ip
  | None -> false

let canonical_allow_pattern pattern =
  match canonical_pattern pattern Allow_global with
  | Error e -> Error e
  | Ok host ->
      if
        (String.contains pattern '*' || String.contains pattern '?')
        && (not (String.contains host '*' || String.contains host '?'))
        && is_local_literal host
      then
        Ok
          (if String.contains host ':' then "[" ^ host ^ "]:*"
           else host ^ ":*")
      else Ok host

let canonical_deny_pattern pattern =
  match canonical_pattern pattern Reject_global with
  | Ok p -> Ok (restrictive_pattern_identity p)
  | Error e -> Error e

let canonical_review_pattern pattern =
  match canonical_pattern pattern Allow_global with
  | Ok p -> Ok (restrictive_pattern_identity p)
  | Error e -> Error e

(* ---- byte-glob matching (matches): * any run, ? one byte,
   ASCII case-insensitive literals. Only the latest star needs
   retrying; work is O(pattern * host). ---- *)
let glob_matches pattern host =
  let lp = String.length pattern and lh = String.length host in
  let p = ref 0 and h = ref 0 in
  let star = ref None in
  let ok = ref true in
  while !ok && !h < lh do
    if !p < lp && pattern.[!p] = '*' then begin
      star := Some (!p + 1, !h);
      incr p
    end
    else if
      !p < lp
      && (pattern.[!p] = '?'
         || Char.lowercase_ascii pattern.[!p]
            = Char.lowercase_ascii host.[!h])
    then begin
      incr p;
      incr h
    end
    else
      match !star with
      | Some (resume, consumed) ->
          star := Some (resume, consumed + 1);
          p := resume;
          h := consumed + 1
      | None -> ok := false
  done;
  !ok
  &&
  let rec rest i = i >= lp || (pattern.[i] = '*' && rest (i + 1)) in
  rest !p

(* ---- DomainPatternSet ---- *)

let domain_pattern_set_new patterns global_wildcard =
  let compiled = ref [] in
  let restricted = ref [] in
  let seen = ref [] in
  let rec go = function
    | [] ->
        Ok
          { patterns = List.rev !compiled;
            restricted_ip_literals = !restricted }
    | pattern :: rest -> (
        match validated_pattern pattern global_wildcard with
        | Error e -> Error e
        | Ok validated ->
            List.iter
              (fun candidate ->
                if not (List.mem candidate !seen) then begin
                  seen := candidate :: !seen;
                  (* Keep exact address equivalence separate from
                     ordinary allowlist matching. A scoped IP rule
                     must never apply to other interfaces. *)
                  if not (String.contains candidate '%') then begin
                    match numeric_host_address candidate with
                    | Some ip ->
                        restricted :=
                          ip_to_string (canonical_ip_addr ip) :: !restricted
                    | None -> ()
                  end;
                  compiled := candidate :: !compiled
                end)
              (expand_domain_pattern validated);
            go rest)
  in
  go patterns

let is_match set host =
  List.exists (fun pattern -> glob_matches pattern host) set.patterns

(* Conservatively include wildcard patterns that could match a
   canonical IP spelling. *)
let may_restrict_ip set =
  set.restricted_ip_literals <> []
  || List.exists
       (fun p ->
         (String.contains p '*' || String.contains p '?')
         && String.for_all
              (fun ch ->
                (ch >= '0' && ch <= '9')
                || (ch >= 'a' && ch <= 'f')
                || (ch >= 'A' && ch <= 'F')
                || ch = ':' || ch = '.' || ch = '*' || ch = '?')
              p
         &&
         let tail =
           match String.index_opt p '.' with
           | Some i -> String.sub p i (String.length p - i)
           | None -> ""
         in
         String.for_all
           (fun ch ->
             (ch >= '0' && ch <= '9') || ch = '.' || ch = '*' || ch = '?')
           tail)
       set.patterns

(* Match exact restrictions across IPv4, IPv4-mapped IPv6, and the
   well-known NAT64 prefix. *)
let restricts_ip set ip =
  if set.patterns = [] then false
  else
    match parse_ip_addr ip with
    | None -> is_match set ip
    | Some parsed ->
        let destination = ip_to_string (canonical_ip_addr parsed) in
        if List.mem destination set.restricted_ip_literals then true
        else
          (* Wildcard patterns can restrict the NAT64 route itself:
             match on the to_canonical form (only IPv4-mapped
             collapses; a NAT64 destination still matches as
             64:ff9b::...), plus the mapped spelling for IPv4. *)
          (match parsed with
           | Ipv4_addr quad ->
               is_match set (ipv4_to_string quad)
               || is_match set ("::ffff:" ^ ipv4_to_string quad)
           | Ipv6_addr [ 0; 0; 0; 0; 0; 0xFFFF; hi; lo ] ->
               let quad = (hi lsr 8, hi land 0xFF, lo lsr 8, lo land 0xFF) in
               is_match set (ipv4_to_string quad)
               || is_match set ("::ffff:" ^ ipv4_to_string quad)
           | Ipv6_addr segs -> is_match set (ipv6_to_string segs))

(* ---- connect decision (connect_policy.rs shape) ---- *)

type domain_decision =
  | Allow_domain
  | Deny_domain of string (* reason wording for the proxy response *)

(* Deny list wins; when an allowlist is configured a host must match
   it; an empty allowlist with no deny match is the unrestricted
   (managed-network disabled) case and allows. Hosts are normalized
   before matching, as the proxy stack hands them over. *)
let decide_domain ~allow ~deny host =
  let host = normalize_host host in
  if is_match deny host then
    Deny_domain
      (Printf.sprintf "domain %s is denied by network policy" host)
  else if allow.patterns <> [] && not (is_match allow host) then
    Deny_domain
      (Printf.sprintf "domain %s is not in the network allowlist" host)
  else Allow_domain

(* Compile the execpolicy network-domain lists (allowed/denied from
   Codex_execpolicy.compiled_network_domains) into matcher sets:
   allow selectors permit the global wildcard, deny selectors
   reject it, exactly as canonical_allow/deny_pattern enforce. *)
let compile_domain_lists ~allowed ~denied =
  match domain_pattern_set_new allowed Allow_global with
  | Error e -> Error e
  | Ok allow -> (
      match domain_pattern_set_new denied Reject_global with
      | Error e -> Error e
      | Ok deny -> Ok (allow, deny))
