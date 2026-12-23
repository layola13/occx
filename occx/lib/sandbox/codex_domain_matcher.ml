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

(* ---- IP literal recognition (policy.rs numeric_host_address /
   canonical_ip_for_restrictions, reduced to the spellings the
   matcher consults: dotted-quad IPv4, IPv6 with optional zone,
   IPv4-mapped IPv6 canonicalized to the IPv4 form) ---- *)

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

let is_ipv6_literal s =
  (* std IpAddr parse equivalent for the forms patterns carry:
     hex groups, :: compression, optional embedded IPv4 tail,
     optional %zone (zone stripped by callers that need it). *)
  let body =
    match String.index_opt s '%' with
    | Some i -> String.sub s 0 i
    | None -> s
  in
  if not (String.contains body ':') then false
  else
    let groups = String.split_on_char ':' body in
    let hex_group g =
      g <> "" && String.length g <= 4
      && String.for_all
           (fun ch ->
             (ch >= '0' && ch <= '9')
             || (ch >= 'a' && ch <= 'f')
             || (ch >= 'A' && ch <= 'F'))
           g
    in
    let rec check = function
      | [] -> true
      | [ last ] -> hex_group last || parse_ipv4 last <> None
      | g :: rest -> (g = "" || hex_group g) && check rest
    in
    check groups
    && List.length (List.filter (fun g -> g <> "") groups) <= 8

let is_ip_literal s = parse_ipv4 s <> None || is_ipv6_literal s

(* canonical_ip_for_restrictions: IPv4-mapped IPv6 (::ffff:a.b.c.d)
   and the well-known NAT64 prefix (64:ff9b::a.b.c.d) canonicalize
   to the embedded IPv4 address. *)
let canonical_ip_for_restrictions s =
  let lower = String.lowercase_ascii s in
  let strip_prefix prefix =
    let lp = String.length prefix in
    if String.length lower > lp && String.sub lower 0 lp = prefix then
      Some (String.sub lower lp (String.length lower - lp))
    else None
  in
  match strip_prefix "::ffff:" with
  | Some rest when parse_ipv4 rest <> None -> rest
  | _ -> (
      match strip_prefix "64:ff9b::" with
      | Some rest when parse_ipv4 rest <> None -> rest
      | _ -> lower)

(* ---- host normalization (domain_matcher.rs) ---- *)

let trim s =
  let n = String.length s in
  let i = ref 0 in
  while !i < n && (s.[!i] = ' ' || s.[!i] = '\t' || s.[!i] = '\r' || s.[!i] = '\n') do
    incr i
  done;
  let j = ref (n - 1) in
  while
    !j >= !i && (s.[!j] = ' ' || s.[!j] = '\t' || s.[!j] = '\r' || s.[!j] = '\n')
  do
    decr j
  done;
  if !j < !i then "" else String.sub s !i (!j - !i + 1)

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

let unscoped_ip_literal host =
  match String.index_opt host '%' with
  | None -> None
  | Some i ->
      let ip = String.sub host 0 i in
      if is_ip_literal ip then Some ip else None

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
        (fun ch ->
          ch = '{' || ch = '}' || ch = '\\' || ch = '/'
          || ch = ' ' || ch = '\t' || ch = '\n' || ch = '\r')
        raw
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
  if is_ipv6_literal pattern then
    String.lowercase_ascii pattern
  else pattern

(* Validate and normalize an allow selector using the proxy
   matcher's syntax. (The local-binding wildcard-port retention in
   upstream consults policy.rs is_local_literal; the spelling rule
   is transcribed, the literal check is the loopback set.) *)
let is_local_literal host =
  List.mem (normalize_host host)
    [ "localhost"; "127.0.0.1"; "::1" ]
  || (match parse_ipv4 (normalize_host host) with
      | Some (127, _, _, _) -> true
      | _ -> false)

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
                  if
                    (not (String.contains candidate '%'))
                    && is_ip_literal candidate
                  then
                    restricted :=
                      canonical_ip_for_restrictions candidate :: !restricted;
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
    let destination = canonical_ip_for_restrictions ip in
    if List.mem destination set.restricted_ip_literals then true
    else if parse_ipv4 ip <> None then
      is_match set ip || is_match set ("::ffff:" ^ ip)
    else is_match set ip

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
