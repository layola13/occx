(* Completeness deepening round 58 (sandbox line): network
   domain-matcher / policy boundary, semantic 1:1 against
   upstream 52baeae.  Census: remaining plan-only 0 (round 4,
   re-verified), absent-by-name 0 (round 53), guardian
   absent-by-name 0 (round 43); this round re-embodies the
   shallow production projections at the domain allow/deny
   boundary under upstream names with the exact control flow,
   and fixes the production deviations listed in COVERAGE.md
   round 58.  49 bodies:
   - network-proxy/src/domain_matcher.rs (18):
     DomainPatternSet::new / is_match / may_restrict_ip /
     restricts_ip, canonical_allow_pattern /
     canonical_deny_pattern / canonical_review_pattern,
     restrictive_pattern_identity, canonical_pattern,
     validated_pattern, normalize_host,
     normalize_dns_host_or_ip_literal, unscoped_ip_literal,
     normalize_ip_literal, normalize_pattern,
     is_global_wildcard_domain_pattern, expand_domain_pattern,
     matches (byte glob);
   - network-proxy/src/policy.rs (21): Host::parse / as_str,
     numeric_host_address, is_loopback_host, is_local_literal,
     is_default_proxy_bypass_host,
     canonical_ip_for_restrictions, is_non_public_ip,
     is_non_public_ipv4, ipv4_in_cidr, is_private_network_ip,
     is_non_public_ipv6, compile_allowlist, compile_denylist,
     DomainPattern::parse_for_constraints / allows,
     parse_domain_for_constraints, normalize_domain, domain_eq,
     is_subdomain_or_equal, is_strict_subdomain;
   - std / url helpers the bodies consult (10): Ipv4Addr parse,
     Ipv6Addr parse, IpAddr parse, Ipv6Addr Display, IpAddr
     Display, to_canonical, to_ipv4, to_ipv4_mapped,
     IpAddr::is_loopback, UrlHost::parse IPv4 arm (WHATWG
     numeric spellings).
   Upstream allowances kept exactly, never tightened: the
   numeric WHATWG spellings ("2130706433", "127.1") restrict
   through numeric_host_address but do NOT qualify as loopback /
   local / NO_PROXY-bypass literals (std parse only there);
   canonical_allow_pattern keeps the grant spelling of an IPv6
   literal while deny/review compare by canonical address;
   a scoped IP rule never restricts other interfaces; connecting
   semantics aside, "*.example.com" never matches the apex and
   "?" is one byte, not one character.  platform_verified =
   false.  ococ overlap registered only: no ococ domain-matcher
   or network-policy code. *)

let platform_verified = false
let deepened_count = 49

module Dm = Codex_domain_matcher
module Sdp = Codex_seccomp_domain_policy

(* ================= std IpAddr helpers ================= *)

type ip_addr = Ipv4 of (int * int * int * int) | Ipv6 of int list

let parse_ipv4_addr s =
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

let parse_ipv6_addr s =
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
      let rec go acc = function
        | [] -> Some (List.rev acc)
        | [ last ] -> (
            match parse_ipv4_addr last with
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
      go [] (String.split_on_char ':' side)
  in
  let n = String.length s in
  let rec doubles i acc =
    if i + 1 >= n then List.rev acc
    else if s.[i] = ':' && s.[i + 1] = ':' then doubles (i + 2) (i :: acc)
    else doubles (i + 1) acc
  in
  match doubles 0 [] with
  | [] -> (
      match parse_side s with
      | Some segs when List.length segs = 8 -> Some segs
      | _ -> None)
  | [ i ] -> (
      match
        ( parse_side (String.sub s 0 i),
          parse_side (String.sub s (i + 2) (n - i - 2)) )
      with
      | Some l, Some r ->
          let missing = 8 - List.length l - List.length r in
          if missing < 1 then None
          else Some (l @ List.init missing (fun _ -> 0) @ r)
      | _ -> None)
  | _ -> None

let parse_ip_addr s =
  match parse_ipv4_addr s with
  | Some quad -> Some (Ipv4 quad)
  | None -> (
      match parse_ipv6_addr s with
      | Some segs -> Some (Ipv6 segs)
      | None -> None)

let ipv4_display (a, b, c, d) = Printf.sprintf "%d.%d.%d.%d" a b c d

let ipv6_display segs =
  let dotted hi lo =
    Printf.sprintf "%d.%d.%d.%d" (hi lsr 8) (hi land 0xFF) (lo lsr 8)
      (lo land 0xFF)
  in
  match segs with
  | [ 0; 0; 0; 0; 0; 0; 0; 0 ] -> "::"
  | [ 0; 0; 0; 0; 0; 0; 0; 1 ] -> "::1"
  | [ 0; 0; 0; 0; 0; 0; hi; lo ] -> "::" ^ dotted hi lo
  | [ 0; 0; 0; 0; 0; 0xFFFF; hi; lo ] -> "::ffff:" ^ dotted hi lo
  | _ ->
      let arr = Array.of_list segs in
      let best = ref (-1, 0) in
      let i = ref 0 in
      while !i < 8 do
        if arr.(!i) = 0 then begin
          let j = ref !i in
          while !j < 8 && arr.(!j) = 0 do
            incr j
          done;
          if !j - !i > snd !best then best := (!i, !j - !i);
          i := !j
        end
        else incr i
      done;
      let start, len = !best in
      if len < 2 then String.concat ":" (List.map (Printf.sprintf "%x") segs)
      else
        String.concat ":"
          (List.init start (fun k -> Printf.sprintf "%x" arr.(k)))
        ^ "::"
        ^ String.concat ":"
            (List.init (8 - start - len) (fun k ->
                 Printf.sprintf "%x" arr.(start + len + k)))

let ip_display = function
  | Ipv4 quad -> ipv4_display quad
  | Ipv6 segs -> ipv6_display segs

let to_ipv4 = function
  | [ 0; 0; 0; 0; 0; 0xFFFF; hi; lo ] | [ 0; 0; 0; 0; 0; 0; hi; lo ] ->
      Some (hi lsr 8, hi land 0xFF, lo lsr 8, lo land 0xFF)
  | _ -> None

let to_ipv4_mapped = function
  | [ 0; 0; 0; 0; 0; 0xFFFF; hi; lo ] ->
      Some (hi lsr 8, hi land 0xFF, lo lsr 8, lo land 0xFF)
  | _ -> None

let to_canonical = function
  | Ipv6 segs -> (
      match to_ipv4_mapped segs with
      | Some quad -> Ipv4 quad
      | None -> Ipv6 segs)
  | Ipv4 _ as ip -> ip

let ip_is_loopback = function
  | Ipv4 (127, _, _, _) -> true
  | Ipv6 segs -> segs = [ 0; 0; 0; 0; 0; 0; 0; 1 ]
  | Ipv4 _ -> false

(* UrlHost::parse IPv4 arm: WHATWG numeric spellings. *)
let url_host_parse_ipv4 host =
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

(* ================= policy.rs ================= *)

let unscoped_ip_literal host =
  match String.index_opt host '%' with
  | None -> None
  | Some i ->
      let ip = String.sub host 0 i in
      if parse_ip_addr ip <> None then Some ip else None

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
        match url_host_parse_ipv4 host with
        | Some quad -> Some (Ipv4 quad)
        | None -> None

let canonical_ip_for_restrictions = function
  | Ipv6 [ 0x64; 0xFF9B; 0; 0; 0; 0; hi; lo ] ->
      Ipv4 (hi lsr 8, hi land 0xFF, lo lsr 8, lo land 0xFF)
  | ip -> to_canonical ip

let ipv4_in_cidr (a, b, c, d) (ba, bb, bc, bd) prefix =
  let to_int (w, x, y, z) = (w lsl 24) lor (x lsl 16) lor (y lsl 8) lor z in
  if prefix = 0 then true
  else
    let mask = (-1) lsl (32 - prefix) in
    to_int (a, b, c, d) land mask = to_int (ba, bb, bc, bd) land mask

let is_non_public_ipv4 ((a, b, _, _) as ip) =
  a = 127 || a = 10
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

let is_non_public_ipv6 segs =
  match to_ipv4 segs with
  | Some v4 -> is_non_public_ipv4 v4 || segs = [ 0; 0; 0; 0; 0; 0; 0; 1 ]
  | None ->
      (match segs with 0x64 :: 0xFF9B :: 1 :: _ -> true | _ -> false)
      || segs = [ 0; 0; 0; 0; 0; 0; 0; 1 ]
      || List.for_all (( = ) 0) segs
      || (match segs with s :: _ -> s land 0xFF00 = 0xFF00 | [] -> false)
      || (match segs with s :: _ -> s land 0xFE00 = 0xFC00 | [] -> false)
      || (match segs with s :: _ -> s land 0xFFC0 = 0xFE80 | [] -> false)

let is_non_public_ip ip =
  match canonical_ip_for_restrictions ip with
  | Ipv4 quad -> is_non_public_ipv4 quad
  | Ipv6 segs -> is_non_public_ipv6 segs

let rec is_private_network_ip = function
  | Ipv4 ((a, b, _, _) as ip) ->
      a = 10
      || (a = 172 && b >= 16 && b <= 31)
      || (a = 192 && b = 168)
      || ipv4_in_cidr ip (100, 64, 0, 0) 10
  | Ipv6 segs -> (
      match to_ipv4 segs with
      | Some quad -> is_private_network_ip (Ipv4 quad)
      | None -> (
          match segs with s :: _ -> s land 0xFE00 = 0xFC00 | [] -> false))

(* ================= domain_matcher.rs ================= *)

let trim = Dm.trim

let trim_end_dots s =
  let n = ref (String.length s) in
  while !n > 0 && s.[!n - 1] = '.' do
    decr n
  done;
  String.sub s 0 !n

let normalize_ip_literal host =
  if parse_ip_addr host <> None then Some host
  else
    let try_delim delim =
      let ld = String.length delim in
      let rec find i =
        if i + ld > String.length host then None
        else if String.sub host i ld = delim then Some i
        else find (i + 1)
      in
      match find 0 with
      | Some i ->
          let ip = String.sub host 0 i in
          if parse_ip_addr ip <> None then
            Some
              (ip ^ "%"
              ^ String.sub host (i + ld) (String.length host - i - ld))
          else None
      | None -> None
    in
    match try_delim "%25" with Some _ as r -> r | None -> try_delim "%"

let normalize_dns_host_or_ip_literal host =
  let host = trim_end_dots (String.lowercase_ascii host) in
  match normalize_ip_literal host with Some ip -> ip | None -> host

let normalize_host host =
  let host = trim host in
  if String.length host > 0 && host.[0] = '[' then
    match String.index_opt host ']' with
    | Some end_ ->
        normalize_dns_host_or_ip_literal (String.sub host 1 (end_ - 1))
    | None -> normalize_dns_host_or_ip_literal host
  else if List.length (String.split_on_char ':' host) = 2 then
    normalize_dns_host_or_ip_literal (List.hd (String.split_on_char ':' host))
  else normalize_dns_host_or_ip_literal host

(* policy.rs Host / loopback / local / bypass (std parse only) *)
let host_parse input =
  let normalized = normalize_host input in
  if normalized = "" then Error "host is empty" else Ok normalized

let host_as_str host = host

let is_loopback_host host =
  let host = host_as_str host in
  let unscoped = Option.value (unscoped_ip_literal host) ~default:host in
  if host = "localhost" then true
  else
    match parse_ip_addr unscoped with
    | Some ip -> ip_is_loopback ip
    | None -> false

let is_local_literal host =
  let unscoped = Option.value (unscoped_ip_literal host) ~default:host in
  host = "localhost"
  ||
  match parse_ip_addr unscoped with
  | Some ip -> is_non_public_ip ip
  | None -> false

let is_default_proxy_bypass_host host =
  let host = normalize_host host in
  match parse_ip_addr host with
  | Some (Ipv4 ((a, b, _, _) as ip)) ->
      ip = (127, 0, 0, 1)
      || a = 10
      || (a = 172 && b >= 16 && b <= 31)
      || (a = 192 && b = 168)
  | Some (Ipv6 segs) -> segs = [ 0; 0; 0; 0; 0; 0; 0; 1 ]
  | None ->
      host = "localhost"
      || (String.length host > 10
          && String.sub host (String.length host - 10) 10 = ".localhost")

let normalize_pattern pattern =
  let pattern = trim pattern in
  if pattern = "*" then "*"
  else
    let prefix, remainder =
      if String.length pattern >= 3 && String.sub pattern 0 3 = "**." then
        ("**.", String.sub pattern 3 (String.length pattern - 3))
      else if String.length pattern >= 2 && String.sub pattern 0 2 = "*." then
        ("*.", String.sub pattern 2 (String.length pattern - 2))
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

let contains_sub s sub =
  let ls = String.length s and ln = String.length sub in
  let rec go i =
    if i + ln > ls then false
    else if String.sub s i ln = sub then true
    else go (i + 1)
  in
  ln = 0 || go 0

type global_wildcard = Allow | Reject

let validated_pattern pattern global_wildcard =
  if global_wildcard = Reject && is_global_wildcard_domain_pattern pattern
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
      || Dm.contains_unicode_whitespace raw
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
                && (normalized = "*" || parse_ipv6_addr unscoped <> None)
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
      if String.length pattern >= 3 && String.sub pattern 0 3 = "?*." then
        Ok ("*." ^ String.sub pattern 3 (String.length pattern - 3))
      else Ok pattern

let restrictive_pattern_identity pattern =
  match parse_ipv6_addr pattern with
  | Some segs -> ipv6_display segs
  | None -> pattern

let canonical_allow_pattern pattern =
  match canonical_pattern pattern Allow with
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
  match canonical_pattern pattern Reject with
  | Ok p -> Ok (restrictive_pattern_identity p)
  | Error e -> Error e

let canonical_review_pattern pattern =
  match canonical_pattern pattern Allow with
  | Ok p -> Ok (restrictive_pattern_identity p)
  | Error e -> Error e

(* byte glob: * any run, ? one byte, ASCII case-insensitive *)
let matches pattern host =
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

type domain_pattern_set = {
  patterns : string list;
  restricted_ip_literals : string list;
}

let domain_pattern_set_new patterns global_wildcard =
  let compiled = ref [] in
  let restricted = ref [] in
  let seen = ref [] in
  let rec go = function
    | [] ->
        Ok { patterns = List.rev !compiled; restricted_ip_literals = !restricted }
    | pattern :: rest -> (
        match validated_pattern pattern global_wildcard with
        | Error e -> Error e
        | Ok validated ->
            List.iter
              (fun candidate ->
                if not (List.mem candidate !seen) then begin
                  seen := candidate :: !seen;
                  if not (String.contains candidate '%') then begin
                    match numeric_host_address candidate with
                    | Some ip ->
                        restricted :=
                          ip_display (canonical_ip_for_restrictions ip)
                          :: !restricted
                    | None -> ()
                  end;
                  compiled := candidate :: !compiled
                end)
              (expand_domain_pattern validated);
            go rest)
  in
  go patterns

let compile_allowlist patterns = domain_pattern_set_new patterns Allow
let compile_denylist patterns = domain_pattern_set_new patterns Reject

let is_match set host =
  List.exists (fun pattern -> matches pattern host) set.patterns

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

let restricts_ip set ip =
  if set.patterns = [] then false
  else
    let destination = ip_display (canonical_ip_for_restrictions ip) in
    if List.mem destination set.restricted_ip_literals then true
    else
      match to_canonical ip with
      | Ipv4 quad ->
          is_match set (ipv4_display quad)
          || is_match set ("::ffff:" ^ ipv4_display quad)
      | Ipv6 segs -> is_match set (ipv6_display segs)

(* ================= policy.rs DomainPattern ================= *)

type domain_pattern =
  | Apex_and_subdomains of string
  | Subdomains_only of string
  | Exact of string

let parse_domain_for_constraints domain =
  let domain = trim_end_dots (trim domain) in
  if domain = "" then ""
  else
    let host =
      if
        String.length domain >= 2
        && domain.[0] = '['
        && domain.[String.length domain - 1] = ']'
      then String.sub domain 1 (String.length domain - 2)
      else domain
    in
    if
      String.contains host '*' || String.contains host '?'
      || String.contains host '%'
    then domain
    else
      (* UrlHost::parse: WHATWG IPv4, bracketed IPv6 already
         unwrapped above, otherwise IDNA/lowercase domain;
         forbidden host code points fail to empty. *)
      match url_host_parse_ipv4 host with
      | Some quad -> ipv4_display quad
      | None -> (
          match parse_ipv6_addr host with
          | Some segs -> ipv6_display segs
          | None ->
              if
                String.exists
                  (fun ch ->
                    List.mem ch
                      [ '\000'; '\t'; '\n'; '\r'; ' '; '#'; '/'; ':'; '<';
                        '>'; '?'; '@'; '['; '\\'; ']'; '^'; '|' ])
                  host
              then ""
              else String.lowercase_ascii host)

let domain_pattern_parse_for_constraints input =
  let input = trim input in
  if input = "" then Exact ""
  else if String.length input >= 3 && String.sub input 0 3 = "**." then
    Apex_and_subdomains
      (parse_domain_for_constraints
         (String.sub input 3 (String.length input - 3)))
  else if String.length input >= 2 && String.sub input 0 2 = "*." then
    Subdomains_only
      (parse_domain_for_constraints
         (String.sub input 2 (String.length input - 2)))
  else Exact (parse_domain_for_constraints input)

let normalize_domain domain =
  String.lowercase_ascii (trim_end_dots domain)

let domain_eq left right = normalize_domain left = normalize_domain right

let ends_with suffix s =
  let ls = String.length s and ln = String.length suffix in
  ls >= ln && String.sub s (ls - ln) ln = suffix

let is_subdomain_or_equal child parent =
  let child = normalize_domain child in
  let parent = normalize_domain parent in
  child = parent || ends_with ("." ^ parent) child

let is_strict_subdomain child parent =
  let child = normalize_domain child in
  let parent = normalize_domain parent in
  child <> parent && ends_with ("." ^ parent) child

let domain_pattern_allows pattern candidate =
  match pattern with
  | Exact domain -> (
      match candidate with
      | Exact candidate -> domain_eq candidate domain
      | _ -> false)
  | Subdomains_only domain -> (
      match candidate with
      | Exact candidate -> is_strict_subdomain candidate domain
      | Subdomains_only candidate -> is_subdomain_or_equal candidate domain
      | Apex_and_subdomains candidate -> is_strict_subdomain candidate domain)
  | Apex_and_subdomains domain -> (
      match candidate with
      | Exact candidate -> is_subdomain_or_equal candidate domain
      | Subdomains_only candidate -> is_subdomain_or_equal candidate domain
      | Apex_and_subdomains candidate -> is_subdomain_or_equal candidate domain)

(* ================= negative / constraint probes =================
   Each probe constructs a request that violates a constraint
   and asserts the system blocks it, cross-checking the
   production Dm / Sdp bodies against the semantics bodies and
   the absolute upstream expectation. *)

type probe = { probe_name : string; probe_passed : bool }

let deny_set patterns =
  match compile_denylist patterns with Ok set -> set | Error _ -> assert false

let prod_deny_set patterns =
  match Dm.domain_pattern_set_new patterns Dm.Reject_global with
  | Ok set -> set
  | Error _ -> assert false

let restricts_both patterns ip_spelling =
  let ip = Option.get (parse_ip_addr ip_spelling) in
  restricts_ip (deny_set patterns) ip
  && Dm.restricts_ip (prod_deny_set patterns) ip_spelling

let not_restricts_both patterns ip_spelling =
  let ip = Option.get (parse_ip_addr ip_spelling) in
  (not (restricts_ip (deny_set patterns) ip))
  && not (Dm.restricts_ip (prod_deny_set patterns) ip_spelling)

let negative_probes =
  [ { probe_name = "deny-integer-ipv4-spelling-restricts-loopback";
      probe_passed = restricts_both [ "2130706433" ] "127.0.0.1" };
    { probe_name = "deny-hex-ipv4-spelling-restricts-loopback";
      probe_passed = restricts_both [ "0x7f000001" ] "127.0.0.1" };
    { probe_name = "deny-octal-ipv4-spelling-restricts-loopback";
      probe_passed = restricts_both [ "0177.0.0.1" ] "127.0.0.1" };
    { probe_name = "deny-shortened-ipv4-spelling-restricts-loopback";
      probe_passed = restricts_both [ "127.1" ] "127.0.0.1" };
    { probe_name = "deny-expanded-ipv6-restricts-compressed";
      probe_passed = restricts_both [ "0:0:0:0:0:0:0:1" ] "::1" };
    { probe_name = "deny-mapped-hex-restricts-ipv4";
      probe_passed =
        restricts_both [ "::ffff:7f00:1" ] "127.0.0.1"
        && restricts_both [ "::ffff:10.1.2.3" ] "10.1.2.3"
        && restricts_both [ "64:ff9b::10.1.2.3" ] "10.1.2.3" };
    { probe_name = "deny-ipv4-restricts-mapped-destination";
      probe_passed = restricts_both [ "127.0.0.1" ] "::ffff:127.0.0.1" };
    { probe_name = "deny-nat64-embedded-restricts-ipv4";
      probe_passed = restricts_both [ "64:ff9b::a9fe:a9fe" ] "169.254.169.254" };
    { probe_name = "deny-ipv4-restricts-nat64-destination";
      probe_passed = restricts_both [ "169.254.169.254" ] "64:ff9b::169.254.169.254" };
    { probe_name = "deny-nat64-wildcard-restricts-translated-route";
      probe_passed =
        restricts_both [ "64:ff9b::*" ] "64:ff9b::8.8.8.8"
        && not_restricts_both [ "64:ff9b::*" ] "8.8.8.8" };
    { probe_name = "scoped-ip-rule-never-restricts-other-interface";
      probe_passed =
        not_restricts_both [ "[fe80::1%25lo0]" ] "fe80::1"
        && (let set = deny_set [ "[fe80::1%25lo0]" ] in
            is_match set "fe80::1%lo0" && not (is_match set "fe80::1%lo1")) };
    { probe_name = "deny-global-wildcard-rejected-all-spellings";
      probe_passed =
        List.for_all
          (fun p ->
            Result.is_error (compile_denylist [ p ])
            && Result.is_error
                 (Dm.domain_pattern_set_new [ p ] Dm.Reject_global))
          [ "*"; "[*]"; "[*]:443"; "**.*"; "*.**" ] };
    { probe_name = "allow-global-wildcard-still-compiles";
      probe_passed =
        Result.is_ok (compile_allowlist [ "*" ])
        && is_match
             (match compile_allowlist [ "*" ] with Ok s -> s | _ -> assert false)
             "anything.example" };
    { probe_name = "invalid-pattern-syntax-rejected-not-dropped";
      probe_passed =
        List.for_all
          (fun p ->
            Result.is_error (compile_allowlist [ "valid.com"; p ])
            && Result.is_error (compile_denylist [ "valid.com"; p ])
            && Result.is_error
                 (Dm.domain_pattern_set_new [ "valid.com"; p ] Dm.Allow_global))
          [ ""; " "; "*."; "**."; "**"; "a**b.com"; "[ab].com"; "a[bc].com";
            "{a,b}.com"; "a\\*.com"; "a/b.com"; "a b.com"; "[::1]suffix";
            "[fe80::1%abc[def]"; "[::1]:443[ab]"; "example.com:{a,b}";
            "[1:2]"; "[1::2::3]"; "[::::]"; "[12345::]" ] };
    { probe_name = "unicode-whitespace-pattern-rejected";
      probe_passed =
        Result.is_error (compile_denylist [ "exam\xc2\xa0ple.com" ])
        && Result.is_error
             (Dm.domain_pattern_set_new [ "exam\xc2\xa0ple.com" ]
                Dm.Reject_global)
        && normalize_host "\xc2\xa0Example.COM\xc2\xa0" = "example.com"
        && Dm.normalize_host "\xc2\xa0Example.COM\xc2\xa0" = "example.com" };
    { probe_name = "subdomains-only-never-matches-apex";
      probe_passed =
        (let set = deny_set [ "*.example.com" ] in
         is_match set "api.example.com"
         && is_match set "a.b.example.com"
         && not (is_match set "example.com"))
        && Dm.is_match (prod_deny_set [ "*.example.com" ]) "api.example.com"
        && not (Dm.is_match (prod_deny_set [ "*.example.com" ]) "example.com") };
    { probe_name = "question-mark-is-one-byte-not-one-char";
      probe_passed =
        (let set = deny_set [ "api?.com" ] in
         is_match set "api1.com" && not (is_match set "api\xc3\xa9.com"))
        && (let set = deny_set [ "api??.com" ] in
            is_match set "api\xc3\xa9.com") };
    { probe_name = "canonical-deny-ipv6-identity-by-address";
      probe_passed =
        canonical_deny_pattern "2001:0db8:0:0:0:0:0:1" = Ok "2001:db8::1"
        && Dm.canonical_deny_pattern "2001:0db8:0:0:0:0:0:1"
           = Ok "2001:db8::1"
        && canonical_allow_pattern "2001:0db8:0:0:0:0:0:1"
           = Ok "2001:0db8:0:0:0:0:0:1" };
    { probe_name = "canonical-allow-wildcard-port-retained-for-local";
      probe_passed =
        List.for_all
          (fun (pattern, expected) ->
            canonical_allow_pattern pattern = Ok expected
            && Dm.canonical_allow_pattern pattern = Ok expected)
          [ ("[::1]:*", "[::1]:*"); ("127.0.0.1:*", "127.0.0.1:*");
            ("10.0.0.1:*", "10.0.0.1:*"); ("192.168.1.1:?", "192.168.1.1:*");
            ("[fe80::1]:*", "[fe80::1]:*"); ("[fd00::1]:*", "[fd00::1]:*");
            ("100.64.0.1:*", "100.64.0.1:*");
            ("8.8.8.8:*", "8.8.8.8") ] };
    { probe_name = "numeric-spelling-not-local-literal-allowance";
      probe_passed =
        (not (is_local_literal "2130706433"))
        && (not (Dm.is_local_literal "2130706433"))
        && (not (Sdp.is_local_literal "2130706433"))
        && is_local_literal "127.0.0.1" && Sdp.is_local_literal "fe80::1"
        && not (Sdp.is_local_literal "8.8.8.8") };
    { probe_name = "numeric-spelling-not-loopback-allowance";
      probe_passed =
        (not (is_loopback_host "2130706433"))
        && (not (Sdp.is_loopback_host "2130706433"))
        && is_loopback_host "::1" && Sdp.is_loopback_host "0:0:0:0:0:0:0:1"
        && not (Sdp.is_loopback_host "::ffff:127.0.0.1") };
    { probe_name = "default-proxy-bypass-ipv6-localhost";
      probe_passed =
        is_default_proxy_bypass_host "::1"
        && Sdp.is_default_proxy_bypass_host "::1"
        && Sdp.is_default_proxy_bypass_host "[::1]:443"
        && not (Sdp.is_default_proxy_bypass_host "2130706433")
        && Sdp.is_default_proxy_bypass_host "foo.localhost"
        && not (Sdp.is_default_proxy_bypass_host "100.64.0.1") };
    { probe_name = "numeric-host-address-ipv6-arm";
      probe_passed =
        numeric_host_address "::1" = Some (Ipv6 [ 0; 0; 0; 0; 0; 0; 0; 1 ])
        && Sdp.numeric_host_address "fe80::1"
           = Some (Sdp.Ipv6 [ 0xFE80; 0; 0; 0; 0; 0; 0; 1 ])
        && Sdp.numeric_host_address "fe80::1%lo0"
           = Some (Sdp.Ipv6 [ 0xFE80; 0; 0; 0; 0; 0; 0; 1 ]) };
    { probe_name = "may-restrict-ip-conservative-wildcards";
      probe_passed =
        may_restrict_ip (deny_set [ "64:ff9b::*" ])
        && Dm.may_restrict_ip (prod_deny_set [ "64:ff9b::*" ])
        && may_restrict_ip (deny_set [ "127.0.0.*" ])
        && not (may_restrict_ip (deny_set [ "*.example.com" ]))
        && not (Dm.may_restrict_ip (prod_deny_set [ "*.example.com" ]))
        && not (may_restrict_ip (deny_set [ "example.com" ])) };
    { probe_name = "non-public-classification-boundaries";
      probe_passed =
        List.for_all
          (fun (spelling, expected) ->
            is_non_public_ip (Option.get (parse_ip_addr spelling)) = expected
            && Sdp.is_non_public_ip
                 (match Option.get (Sdp.numeric_host_address spelling) with
                  | ip -> ip)
               = expected)
          [ ("100.63.255.255", false); ("100.64.0.0", true);
            ("100.127.255.255", true); ("100.128.0.0", false);
            ("172.15.0.1", false); ("172.16.0.1", true);
            ("172.31.255.255", true); ("172.32.0.1", false);
            ("192.0.0.1", true); ("192.0.1.1", false);
            ("198.18.0.1", true); ("198.20.0.1", false);
            ("240.0.0.1", true); ("223.255.255.255", false);
            ("64:ff9b:1::8.8.8.8", true); ("64:ff9b::8.8.8.8", false);
            ("64:ff9b::169.254.169.254", true);
            ("::ffff:8.8.8.8", false); ("::ffff:10.0.0.1", true);
            ("fe80::1", true); ("fec0::1", false); ("ff02::1", true) ] };
    { probe_name = "private-network-ip-routing-class";
      probe_passed =
        is_private_network_ip (Ipv4 (100, 64, 0, 1))
        && not (is_private_network_ip (Ipv4 (127, 0, 0, 1)))
        && not (is_private_network_ip (Ipv4 (169, 254, 0, 1)))
        && is_private_network_ip
             (Ipv6 [ 0xFD00; 0; 0; 0; 0; 0; 0; 1 ])
        && Sdp.is_private_network_ip (Sdp.Ipv4 (192, 168, 0, 1)) };
    { probe_name = "constraint-pattern-allows-negatives";
      probe_passed =
        (let sub = domain_pattern_parse_for_constraints "*.example.com" in
         (not
            (domain_pattern_allows sub
               (domain_pattern_parse_for_constraints "example.com")))
         && (not
               (domain_pattern_allows sub
                  (domain_pattern_parse_for_constraints "**.example.com")))
         && domain_pattern_allows sub
              (domain_pattern_parse_for_constraints "*.api.example.com")
         && domain_pattern_allows sub
              (domain_pattern_parse_for_constraints "api.example.com"))
        && (let exact = domain_pattern_parse_for_constraints "example.com" in
            not
              (domain_pattern_allows exact
                 (domain_pattern_parse_for_constraints "*.example.com"))) };
    { probe_name = "constraint-domain-parse-numeric-and-invalid";
      probe_passed =
        parse_domain_for_constraints "2130706433" = "127.0.0.1"
        && parse_domain_for_constraints "EXAMPLE.com." = "example.com"
        && parse_domain_for_constraints "[::1]" = "::1"
        && parse_domain_for_constraints "exa mple.com" = ""
        && parse_domain_for_constraints "*.example.com" = "*.example.com" };
    { probe_name = "host-parse-empty-rejected";
      probe_passed =
        host_parse "  " = Error "host is empty"
        && host_parse "[::1]:443" = Ok "::1"
        && host_parse "Example.COM.:443" = Ok "example.com" };
    { probe_name = "bracketed-pattern-normalization-equivalence";
      probe_passed =
        List.for_all
          (fun (bracketed, plain) ->
            match (compile_allowlist [ bracketed ], compile_allowlist [ plain ]) with
            | Ok a, Ok b -> a.patterns = b.patterns
            | _ -> false)
          [ ("[*]", "*"); ("[*]:443", "*"); ("[*.]", "*"); ("[*].", "*");
            ("[::1]:443", "::1"); ("[::1.]", "::1"); ("[::1].", "::1");
            ("[fe80::1%25en0]:443", "fe80::1%en0") ] };
    { probe_name = "production-agreement-host-normalization-table";
      probe_passed =
        List.for_all
          (fun host -> normalize_host host = Dm.normalize_host host)
          [ "  ExAmPlE.CoM  "; "example.com:1234"; "2001:db8::1";
            "example.com."; "example.com.:443"; "[::1]"; "[::1]:443";
            "fe80::1%lo0"; "[fe80::1%25lo0]"; "[::1"; "a:b"; ":443";
            "EXAMPLE.com:443:extra" ] };
    { probe_name = "production-agreement-canonical-pattern-table";
      probe_passed =
        List.for_all
          (fun pattern ->
            canonical_allow_pattern pattern = Dm.canonical_allow_pattern pattern
            && canonical_deny_pattern pattern = Dm.canonical_deny_pattern pattern
            && canonical_review_pattern pattern
               = Dm.canonical_review_pattern pattern)
          [ "?*.EXAMPLE.com."; "[::1]:*"; "2001:0db8:0:0:0:0:0:1";
            "*.example.com"; "**.example.com"; "api?.example.com";
            "10.0.0.1:*"; "8.8.8.8:*"; "[fe80::1%25lo0]"; "*" ] };
    { probe_name = "ipv6-display-compression-rules";
      probe_passed =
        ipv6_display [ 0x2001; 0xDB8; 0; 0; 1; 0; 0; 1 ] = "2001:db8::1:0:0:1"
        && ipv6_display [ 0x2001; 0; 0; 1; 0; 0; 0; 1 ] = "2001:0:0:1::1"
        && ipv6_display [ 0x2001; 0xDB8; 0; 1; 1; 1; 1; 1 ]
           = "2001:db8:0:1:1:1:1:1"
        && ipv6_display [ 0; 0; 0; 0; 0; 0; 0; 0 ] = "::"
        && Dm.ipv6_to_string [ 0; 0; 0; 0; 0; 0; 0; 1 ] = "::1" };
    { probe_name = "strict-ipv6-parse-rejects-loose-forms";
      probe_passed =
        List.for_all
          (fun s ->
            parse_ipv6_addr s = None && not (Dm.is_ipv6_literal s))
          [ "1:2"; "1::2::3"; "::::"; "1:2:3:4:5:6:7:8:9"; ":1:2:3:4:5:6:7";
            "1:2:3:4:5:6:7:"; "12345::"; "::ffff:999.1.1.1"; "fe80::1%lo0" ]
        && List.for_all
             (fun s -> parse_ipv6_addr s <> None && Dm.is_ipv6_literal s)
             [ "::"; "::1"; "1::"; "1:2:3:4:5:6:7:8"; "::ffff:127.0.0.1";
               "64:ff9b::8.8.8.8" ] };
    { probe_name = "deny-decision-end-to-end-blocked";
      probe_passed =
        (match
           Dm.compile_domain_lists ~allowed:[ "*.example.com" ]
             ~denied:[ "2130706433"; "evil.example.com" ]
         with
         | Ok (allow, deny) ->
             (match Dm.decide_domain ~allow ~deny "evil.example.com" with
              | Dm.Deny_domain _ -> true
              | Dm.Allow_domain -> false)
             && (match Dm.decide_domain ~allow ~deny "other.org" with
                 | Dm.Deny_domain _ -> true
                 | Dm.Allow_domain -> false)
             && (match Dm.decide_domain ~allow ~deny "api.example.com" with
                 | Dm.Allow_domain -> true
                 | Dm.Deny_domain _ -> false)
         | Error _ -> false) } ]

let negative_probes_pass =
  List.for_all (fun probe -> probe.probe_passed) negative_probes
  && not platform_verified
