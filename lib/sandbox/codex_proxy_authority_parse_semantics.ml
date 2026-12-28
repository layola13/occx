(* Rama Authority parse semantics, completeness deepening
   round 77 (sandbox line).

   Upstream: transaction.rs capture and mitm.rs
   evaluate_mitm_policy both decide whether a held request
   really addresses the policy target by parsing an authority
   (uri authority or Host header) with rama_http::uri::
   Authority and comparing normalize_host(authority.host())
   plus the port.  Four production copies each hand-rolled
   that parse and each admitted spellings rama rejects --
   junk or empty ports reading as the default port, hex /
   signed / underscored ports through int_of_string, spaces
   trimmed away by normalize_host, bracket junk -- so a
   request whose authority upstream calls unparseable (and
   therefore not reviewable / a tunnel destination mismatch)
   matched the target here.  This module is the one parser
   all four copies now delegate to.

   Rama/http Authority shape modelled: [userinfo@]host[:port]
   with a reg-name or bracketed IPv6 host.  The port is
   digit-only up to 65535, an empty port after the colon is
   present-but-None (port_u16() = None while as_str() differs
   from host(), which the transaction default-port arm
   distinguishes), and leading zeros of any length are fine.
   Host characters are the URI reg-name set; space, tab,
   controls, DEL, obs-text and the delimiters slash, question, hash,
   backslash, angle brackets, quote, caret, backtick and braces reject, as do stray brackets and a second colon
   outside brackets.  Bracketed hosts must be IPv6 literals
   (embedded IPv4 and a %25 / % zone suffix allowed).
   platform_verified = false. *)

let platform_verified = false

type authority = {
  authority_raw : string;
  authority_userinfo : string option;
  (* rama host(): brackets kept for IPv6 literals. *)
  authority_host : string;
  authority_port : int option;
  authority_has_port_colon : bool;
}

let is_digit c = c >= '0' && c <= '9'
let is_hex c =
  is_digit c || (c >= 'a' && c <= 'f') || (c >= 'A' && c <= 'F')
let is_alpha c = (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')

(* URI reg-name / userinfo characters (unreserved +
   sub-delims + pct, colon only in userinfo).  Underscore is
   unreserved and stays allowed, exactly upstream. *)
let reg_name_char c =
  is_alpha c || is_digit c
  || String.contains "-._~!$&'()*+,;=%" c

let userinfo_char c = reg_name_char c || c = ':'

let all_chars pred s =
  let rec go i = i = String.length s || (pred s.[i] && go (i + 1)) in
  go 0

(* Digit-only port up to 65535; leading zeros never overflow,
   matching the rama accumulator.  Empty is present-but-None. *)
let parse_port s =
  if s = "" then Some None
  else if not (all_chars is_digit s) then None
  else
    let rec go i acc =
      if i = String.length s then Some (Some acc)
      else
        let acc = (acc * 10) + (Char.code s.[i] - Char.code '0') in
        if acc > 65535 then None else go (i + 1) acc
    in
    go 0 0

let valid_ipv4 s =
  match String.split_on_char '.' s with
  | [ a; b; c; d ] ->
      List.for_all
        (fun part ->
          part <> "" && String.length part <= 3
          && all_chars is_digit part
          &&
          match int_of_string_opt part with
          | Some n -> n <= 255
          | None -> false)
        [ a; b; c; d ]
  | _ -> false

(* IPv6 literal inside brackets: hex groups, at most one ::
   compression, optional embedded IPv4 tail, optional zone
   suffix after %25 or %. *)
let valid_ipv6_literal s =
  let addr, zone =
    match String.index_opt s '%' with
    | None -> (s, None)
    | Some i ->
        let rest = String.sub s (i + 1) (String.length s - i - 1) in
        let zone =
          if String.length rest >= 2 && String.sub rest 0 2 = "25"
          then String.sub rest 2 (String.length rest - 2)
          else rest
        in
        (String.sub s 0 i, Some zone)
  in
  (match zone with
   | None -> true
   | Some z ->
       z <> ""
       && all_chars
            (fun c -> is_alpha c || is_digit c || String.contains "-._~" c)
            z)
  && String.contains addr ':'
  &&
  let group_ok g =
    (g <> "" && String.length g <= 4 && all_chars is_hex g)
    || valid_ipv4 g
  in
  let count_groups parts =
    List.fold_left
      (fun acc g -> acc + if String.contains g '.' then 2 else 1)
      0 parts
  in
  (* split on "::" at most once *)
  let rec find_double i =
    if i + 1 >= String.length addr then None
    else if addr.[i] = ':' && addr.[i + 1] = ':' then Some i
    else find_double (i + 1)
  in
  match find_double 0 with
  | Some i ->
      let left = String.sub addr 0 i in
      let right =
        String.sub addr (i + 2) (String.length addr - i - 2)
      in
      (not (String.contains right ':')
       || Option.is_none
            (let rec again j =
               if j + 1 >= String.length right then None
               else if right.[j] = ':' && right.[j + 1] = ':'
               then Some j
               else again (j + 1)
             in
             again 0))
      &&
      let left_parts =
        if left = "" then [] else String.split_on_char ':' left
      in
      let right_parts =
        if right = "" then [] else String.split_on_char ':' right
      in
      List.for_all group_ok (left_parts @ right_parts)
      && count_groups left_parts + count_groups right_parts <= 7
      (* an embedded IPv4 may only end the address *)
      && List.for_all
           (fun g -> not (String.contains g '.'))
           left_parts
      &&
      (match List.rev right_parts with
       | _ :: rest ->
           List.for_all (fun g -> not (String.contains g '.')) rest
       | [] -> true)
  | None ->
      let parts = String.split_on_char ':' addr in
      List.for_all group_ok parts && count_groups parts = 8
      &&
      (match List.rev parts with
       | _ :: rest ->
           List.for_all (fun g -> not (String.contains g '.')) rest
       | [] -> false)

let parse_authority raw =
  if raw = "" then None
  else
    let userinfo, host_port =
      match String.rindex_opt raw '@' with
      | Some at ->
          ( Some (String.sub raw 0 at),
            String.sub raw (at + 1) (String.length raw - at - 1) )
      | None -> (None, raw)
    in
    if
      (match userinfo with
       | Some u -> not (all_chars userinfo_char u)
       | None -> false)
      || host_port = ""
    then None
    else if host_port.[0] = '[' then
      match String.index_opt host_port ']' with
      | None -> None
      | Some close ->
          let inside = String.sub host_port 1 (close - 1) in
          let rest =
            String.sub host_port (close + 1)
              (String.length host_port - close - 1)
          in
          if not (valid_ipv6_literal inside) then None
          else if rest = "" then
            Some
              { authority_raw = raw;
                authority_userinfo = userinfo;
                authority_host = String.sub host_port 0 (close + 1);
                authority_port = None;
                authority_has_port_colon = false }
          else if rest.[0] = ':' then
            match
              parse_port
                (String.sub rest 1 (String.length rest - 1))
            with
            | Some port ->
                Some
                  { authority_raw = raw;
                    authority_userinfo = userinfo;
                    authority_host =
                      String.sub host_port 0 (close + 1);
                    authority_port = port;
                    authority_has_port_colon = true }
            | None -> None
          else None
    else
      match String.rindex_opt host_port ':' with
      | None ->
          if all_chars reg_name_char host_port then
            Some
              { authority_raw = raw;
                authority_userinfo = userinfo;
                authority_host = host_port;
                authority_port = None;
                authority_has_port_colon = false }
          else None
      | Some colon ->
          let host = String.sub host_port 0 colon in
          if
            host = "" || String.contains host ':'
            || not (all_chars reg_name_char host)
          then None
          else
            match
              parse_port
                (String.sub host_port (colon + 1)
                   (String.length host_port - colon - 1))
            with
            | Some port ->
                Some
                  { authority_raw = raw;
                    authority_userinfo = userinfo;
                    authority_host = host;
                    authority_port = port;
                    authority_has_port_colon = true }
            | None -> None

(* transaction.rs capture matches(): no userinfo, normalized
   host equals the policy host, and either the explicit port
   equals the request port or there is no port colon at all
   (as_str() = host()) and the scheme default equals it.  An
   empty port therefore never default-matches. *)
let transaction_authority_matches ~request_host ~request_port
    ~default_port raw =
  (not (String.contains raw '@'))
  &&
  match parse_authority raw with
  | None -> false
  | Some authority ->
      Codex_domain_matcher.normalize_host authority.authority_host
      = request_host
      && (authority.authority_port = Some request_port
          || (not authority.authority_has_port_colon
              && default_port = request_port))

(* mitm.rs evaluate_mitm_policy matches_target: no userinfo,
   normalized host equals the target, port_u16().unwrap_or(80)
   equals the target port -- an empty port does default to 80
   here, unlike the transaction arm. *)
let mitm_http_authority_matches ~target_host ~target_port raw =
  (not (String.contains raw '@'))
  &&
  match parse_authority raw with
  | None -> false
  | Some authority ->
      Codex_domain_matcher.normalize_host authority.authority_host
      = target_host
      && Option.value authority.authority_port ~default:80
         = target_port
