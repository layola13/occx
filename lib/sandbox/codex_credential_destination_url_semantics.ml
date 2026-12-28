(* WHATWG URL authority parsing for credential destinations,
   completeness deepening round 76 (sandbox line).

   Upstream destination.rs parses Url::parse("https://" ^
   authority) and then reads username/password/query/fragment,
   host_str, port and path off the result.  Earlier occx copies
   modelled that with a hand split that accepted invalid ports
   as the default port, kept forbidden host characters, never
   percent-decoded or punycoded the host, never normalized
   alternate IPv4 spellings, dot segments or path escapes, and
   rejected an at-sign in the path that upstream allows.  This
   module is the single production parser both destination
   copies now consult; it reproduces the url crate's
   observable shape for a special-scheme authority: tab and
   newline removal, backslash as slash, leading-slash
   swallowing, empty userinfo, empty query/fragment presence,
   digit-only ports up to 65535, percent-decoded domain-to-
   ASCII with punycode labels, ends-in-number IPv4 validation
   and canonicalization, bracketed IPv6 canonicalization, and
   dot-segment path normalization with the path
   percent-encode set.

   Registered subset: UTS46 mapping covers label separators,
   fullwidth forms, ignored soft hyphen and friends, and
   simple lowercase for ASCII, Latin-1, Greek and Cyrillic;
   exotic compatibility mappings (ligatures, enclosed digits)
   punycode instead of mapping to ASCII, and joiner controls
   are rejected rather than context-checked.  Both are
   fail-closed: the configured host simply never matches a
   request host upstream would have produced.
   platform_verified = false. *)

let platform_verified = false

(* ---- UTF-8 codepoints ---- *)

let decode_utf8 s =
  let n = String.length s in
  let rec go i acc =
    if i >= n then Some (List.rev acc)
    else
      let b0 = Char.code s.[i] in
      if b0 < 0x80 then go (i + 1) (b0 :: acc)
      else if b0 >= 0xC2 && b0 <= 0xDF && i + 1 < n then
        let b1 = Char.code s.[i + 1] in
        if b1 land 0xC0 <> 0x80 then None
        else go (i + 2) (((b0 land 0x1F) lsl 6) lor (b1 land 0x3F) :: acc)
      else if b0 >= 0xE0 && b0 <= 0xEF && i + 2 < n then
        let b1 = Char.code s.[i + 1] and b2 = Char.code s.[i + 2] in
        if b1 land 0xC0 <> 0x80 || b2 land 0xC0 <> 0x80 then None
        else
          let cp =
            ((b0 land 0x0F) lsl 12) lor ((b1 land 0x3F) lsl 6)
            lor (b2 land 0x3F)
          in
          if cp < 0x800 || (cp >= 0xD800 && cp <= 0xDFFF) then None
          else go (i + 3) (cp :: acc)
      else if b0 >= 0xF0 && b0 <= 0xF4 && i + 3 < n then
        let b1 = Char.code s.[i + 1]
        and b2 = Char.code s.[i + 2]
        and b3 = Char.code s.[i + 3] in
        if
          b1 land 0xC0 <> 0x80 || b2 land 0xC0 <> 0x80
          || b3 land 0xC0 <> 0x80
        then None
        else
          let cp =
            ((b0 land 0x07) lsl 18) lor ((b1 land 0x3F) lsl 12)
            lor ((b2 land 0x3F) lsl 6) lor (b3 land 0x3F)
          in
          if cp < 0x10000 || cp > 0x10FFFF then None
          else go (i + 4) (cp :: acc)
      else None
  in
  go 0 []

let encode_utf8 cps =
  let buf = Buffer.create 64 in
  List.iter
    (fun cp ->
      if cp < 0x80 then Buffer.add_char buf (Char.chr cp)
      else if cp < 0x800 then begin
        Buffer.add_char buf (Char.chr (0xC0 lor (cp lsr 6)));
        Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3F)))
      end
      else if cp < 0x10000 then begin
        Buffer.add_char buf (Char.chr (0xE0 lor (cp lsr 12)));
        Buffer.add_char buf
          (Char.chr (0x80 lor ((cp lsr 6) land 0x3F)));
        Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3F)))
      end
      else begin
        Buffer.add_char buf (Char.chr (0xF0 lor (cp lsr 18)));
        Buffer.add_char buf
          (Char.chr (0x80 lor ((cp lsr 12) land 0x3F)));
        Buffer.add_char buf
          (Char.chr (0x80 lor ((cp lsr 6) land 0x3F)));
        Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3F)))
      end)
    cps;
  Buffer.contents buf

(* Rust char::is_whitespace (Unicode White_Space) and
   char::is_control (general category Cc). *)
let is_unicode_whitespace cp =
  (cp >= 0x09 && cp <= 0x0D)
  || cp = 0x20 || cp = 0x85 || cp = 0xA0 || cp = 0x1680
  || (cp >= 0x2000 && cp <= 0x200A)
  || cp = 0x2028 || cp = 0x2029 || cp = 0x202F || cp = 0x205F
  || cp = 0x3000

let is_unicode_control cp =
  cp <= 0x1F || (cp >= 0x7F && cp <= 0x9F)

(* str::trim: both ends, Unicode whitespace.  Invalid UTF-8 is
   unreachable upstream (the input is a &str); bytes are kept
   as-is so later stages reject them. *)
let trim_unicode_whitespace s =
  match decode_utf8 s with
  | None -> s
  | Some cps ->
      let rec drop_front = function
        | cp :: rest when is_unicode_whitespace cp -> drop_front rest
        | rest -> rest
      in
      let cps = drop_front cps in
      let cps = List.rev (drop_front (List.rev cps)) in
      encode_utf8 cps

(* parse_file_route's control/whitespace scan.  Invalid UTF-8
   counts as invalid: upstream cannot produce it. *)
let contains_unicode_whitespace_or_control s =
  match decode_utf8 s with
  | None -> true
  | Some cps ->
      List.exists
        (fun cp -> is_unicode_whitespace cp || is_unicode_control cp)
        cps

(* ---- punycode encoding (RFC 3492) for one label ---- *)

let punycode_encode_label cps =
  let base = 36 and tmin = 1 and tmax = 26 and skew = 38 in
  let damp = 700 and initial_bias = 72 and initial_n = 128 in
  let adapt delta numpoints first =
    let delta = if first then delta / damp else delta / 2 in
    let delta = delta + (delta / numpoints) in
    let rec go k delta =
      if delta > (base - tmin) * tmax / 2 then
        go (k + base) (delta / (base - tmin))
      else k + ((base - tmin + 1) * delta / (delta + skew))
    in
    go 0 delta
  in
  let digit d =
    if d < 26 then Char.chr (Char.code 'a' + d)
    else Char.chr (Char.code '0' + d - 26)
  in
  let buf = Buffer.create 32 in
  let basic = List.filter (fun cp -> cp < 0x80) cps in
  List.iter (fun cp -> Buffer.add_char buf (Char.chr cp)) basic;
  let b = List.length basic in
  if b > 0 then Buffer.add_char buf '-';
  let total = List.length cps in
  let rec outer n delta bias handled =
    if handled >= total then ()
    else begin
      let m =
        List.fold_left
          (fun acc cp -> if cp >= n && cp < acc then cp else acc)
          max_int cps
      in
      let delta = delta + ((m - n) * (handled + 1)) in
      let n = m in
      let rec inner delta bias handled = function
        | [] -> (delta, bias, handled)
        | cp :: rest ->
            if cp < n then inner (delta + 1) bias handled rest
            else if cp = n then begin
              let rec emit q k =
                let t =
                  if k <= bias then tmin
                  else if k >= bias + tmax then tmax
                  else k - bias
                in
                if q < t then Buffer.add_char buf (digit q)
                else begin
                  Buffer.add_char buf
                    (digit (t + ((q - t) mod (base - t))));
                  emit ((q - t) / (base - t)) (k + base)
                end
              in
              emit delta base;
              let bias = adapt delta (handled + 1) (handled = b) in
              inner 0 bias (handled + 1) rest
            end
            else inner delta bias handled rest
      in
      let delta, bias, handled = inner delta bias handled cps in
      outer (n + 1) (delta + 1) bias handled
    end
  in
  outer initial_n 0 initial_bias b;
  Buffer.contents buf

(* ---- domain-to-ASCII subset ---- *)

let map_domain_codepoint cp =
  if cp = 0x3002 || cp = 0xFF0E || cp = 0xFF61 then Some 0x2E
  else if cp >= 0xFF01 && cp <= 0xFF5E then Some (cp - 0xFEE0)
  else if
    cp = 0x00AD || cp = 0x1806 || cp = 0x200B || cp = 0x2060
    || cp = 0xFEFF
  then None
  else if cp >= 0x41 && cp <= 0x5A then Some (cp + 32)
  else if cp >= 0xC0 && cp <= 0xDE && cp <> 0xD7 then Some (cp + 32)
  else if cp >= 0x391 && cp <= 0x3AB && cp <> 0x3A2 then Some (cp + 32)
  else if cp >= 0x410 && cp <= 0x42F then Some (cp + 32)
  else if cp >= 0x400 && cp <= 0x40F then Some (cp + 80)
  else Some cp

let is_forbidden_domain_codepoint cp =
  cp <= 0x20 || cp = 0x7F
  || List.mem cp
       [ 0x23; 0x25; 0x2F; 0x3A; 0x3C; 0x3E; 0x3F; 0x40; 0x5B;
         0x5C; 0x5D; 0x5E; 0x7C ]

(* WHATWG IPv4 number: hex with 0x, octal with a leading 0,
   else decimal; every character must fit the radix. *)
let parse_ipv4_number s =
  let n = String.length s in
  if n = 0 then None
  else
    let radix, digits =
      if n >= 2 && s.[0] = '0' && (s.[1] = 'x' || s.[1] = 'X') then
        (16, String.sub s 2 (n - 2))
      else if n >= 2 && s.[0] = '0' then (8, String.sub s 1 (n - 1))
      else (10, s)
    in
    if digits = "" then Some 0L
    else
      let value_of c =
        if c >= '0' && c <= '9' then Char.code c - Char.code '0'
        else if c >= 'a' && c <= 'f' then Char.code c - Char.code 'a' + 10
        else if c >= 'A' && c <= 'F' then Char.code c - Char.code 'A' + 10
        else -1
      in
      let rec go i acc =
        if i >= String.length digits then Some acc
        else
          let v = value_of digits.[i] in
          if v < 0 || v >= radix then None
          else
            let acc =
              Int64.add (Int64.mul acc (Int64.of_int radix))
                (Int64.of_int v)
            in
            (* far past every IPv4 bound: keep failing closed
               without overflowing *)
            if acc > 0x1_0000_0000L then go (i + 1) acc
            else go (i + 1) acc
      in
      go 0 0L

let ends_in_number labels =
  let rec last_nonempty = function
    | [] -> None
    | [ "" ] -> None
    | [ label ] -> Some label
    | _ :: rest -> last_nonempty rest
  in
  (* a single trailing empty label (trailing dot) is skipped *)
  let labels =
    match List.rev labels with
    | "" :: rest when rest <> [] -> List.rev rest
    | _ -> labels
  in
  match last_nonempty labels with
  | None -> false
  | Some label ->
      (label <> ""
       && String.for_all (fun c -> c >= '0' && c <= '9') label)
      || parse_ipv4_number label <> None

let parse_whatwg_ipv4 labels =
  let labels =
    match List.rev labels with
    | "" :: rest when rest <> [] -> List.rev rest
    | _ -> labels
  in
  let count = List.length labels in
  if count = 0 || count > 4 then None
  else
    let values = List.map parse_ipv4_number labels in
    if List.exists Option.is_none values then None
    else
      let values = List.map Option.get values in
      let last = List.nth values (count - 1) in
      let head = List.filteri (fun i _ -> i < count - 1) values in
      if List.exists (fun v -> v > 255L) head then None
      else if last >= Int64.shift_left 1L (8 * (5 - count)) then None
      else
        let addr =
          List.fold_left
            (fun acc (i, v) ->
              Int64.logor acc (Int64.shift_left v (8 * (3 - i))))
            last
            (List.mapi (fun i v -> (i, v)) head)
        in
        Some
          (Printf.sprintf "%d.%d.%d.%d"
             (Int64.to_int (Int64.shift_right_logical addr 24) land 0xFF)
             (Int64.to_int (Int64.shift_right_logical addr 16) land 0xFF)
             (Int64.to_int (Int64.shift_right_logical addr 8) land 0xFF)
             (Int64.to_int addr land 0xFF))

(* Percent-decode a host, then domain-to-ASCII.  Returns the
   url crate host_str spelling (trailing dot preserved). *)
let parse_domain_host raw =
  let n = String.length raw in
  let buf = Buffer.create n in
  let hex_value c =
    if c >= '0' && c <= '9' then Char.code c - Char.code '0'
    else if c >= 'a' && c <= 'f' then Char.code c - Char.code 'a' + 10
    else if c >= 'A' && c <= 'F' then Char.code c - Char.code 'A' + 10
    else -1
  in
  let rec decode i =
    if i >= n then true
    else if raw.[i] = '%' then
      if i + 2 < n && hex_value raw.[i + 1] >= 0
         && hex_value raw.[i + 2] >= 0
      then begin
        Buffer.add_char buf
          (Char.chr
             ((hex_value raw.[i + 1] lsl 4) lor hex_value raw.[i + 2]));
        decode (i + 3)
      end
      else begin
        (* invalid percent stays literal, then the forbidden
           check rejects the percent sign itself *)
        Buffer.add_char buf '%';
        decode (i + 1)
      end
    else begin
      Buffer.add_char buf raw.[i];
      decode (i + 1)
    end
  in
  ignore (decode 0);
  match decode_utf8 (Buffer.contents buf) with
  | None -> Error "invalid domain character"
  | Some cps ->
      if List.exists (fun cp -> cp = 0x200C || cp = 0x200D) cps then
        Error "invalid domain character"
      else
        let mapped = List.filter_map map_domain_codepoint cps in
        if List.exists is_forbidden_domain_codepoint mapped then
          Error "invalid domain character"
        else
          let labels =
            let rec split acc current = function
              | [] -> List.rev (List.rev current :: acc)
              | 0x2E :: rest -> split (List.rev current :: acc) [] rest
              | cp :: rest -> split acc (cp :: current) rest
            in
            split [] [] mapped
          in
          let ascii_labels =
            List.map
              (fun label ->
                if List.for_all (fun cp -> cp < 0x80) label then
                  encode_utf8 label
                else "xn--" ^ punycode_encode_label label)
              labels
          in
          if ends_in_number ascii_labels then
            match parse_whatwg_ipv4 ascii_labels with
            | Some ipv4 -> Ok ipv4
            | None -> Error "invalid IPv4 address"
          else Ok (String.concat "." ascii_labels)

(* url crate IPv6 host_str: no dotted tail, longest zero run
   of at least two groups compressed, first such run wins. *)
let format_ipv6_host segs =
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

(* ---- path normalization ---- *)

let is_single_dot_segment segment =
  let lower = String.lowercase_ascii segment in
  lower = "." || lower = "%2e"

let is_double_dot_segment segment =
  let lower = String.lowercase_ascii segment in
  lower = ".." || lower = ".%2e" || lower = "%2e." || lower = "%2e%2e"

let percent_encode_path_segment segment =
  let buf = Buffer.create (String.length segment) in
  String.iter
    (fun c ->
      let code = Char.code c in
      if
        code <= 0x1F || code >= 0x7F || c = ' ' || c = '"'
        || c = '#' || c = '<' || c = '>' || c = '?' || c = '^'
        || c = '`' || c = '{' || c = '}'
      then Buffer.add_string buf (Printf.sprintf "%%%02X" code)
      else Buffer.add_char buf c)
    segment;
  Buffer.contents buf

(* raw_path is "" or starts with '/' (backslashes already
   folded); the result always starts with '/'. *)
let normalize_url_path raw_path =
  if raw_path = "" then "/"
  else
    let segments = String.split_on_char '/' raw_path in
    (* first segment is the empty string before the leading / *)
    let segments = match segments with _ :: rest -> rest | [] -> [] in
    let rec go stack = function
      | [] -> (List.rev stack, false)
      | [ last ] when is_double_dot_segment last ->
          ((match stack with _ :: rest -> List.rev rest | [] -> []), true)
      | [ last ] when is_single_dot_segment last ->
          (List.rev stack, true)
      | segment :: rest when is_double_dot_segment segment ->
          go (match stack with _ :: tail -> tail | [] -> []) rest
      | segment :: rest when is_single_dot_segment segment ->
          go stack rest
      | segment :: rest ->
          go (percent_encode_path_segment segment :: stack) rest
    in
    let kept, trailing_slash = go [] segments in
    let path = "/" ^ String.concat "/" kept in
    if trailing_slash && not (String.ends_with ~suffix:"/" path) then
      path ^ "/"
    else path

(* ---- authority parse ---- *)

type url_authority = {
  username_empty : bool;
  has_password : bool;
  has_query : bool;
  has_fragment : bool;
  host : string;
  port : int option;
  path : string;
}

let parse_port raw =
  if raw = "" then Ok None
  else if not (String.for_all (fun c -> c >= '0' && c <= '9') raw)
  then Error "invalid port number"
  else
    let rec go i acc =
      if i >= String.length raw then
        if acc > 65535 then Error "invalid port number"
        else Ok (Some acc)
      else
        let acc = (acc * 10) + (Char.code raw.[i] - Char.code '0') in
        (* cap the accumulator: anything past the bound only
           needs to stay past it *)
        go (i + 1) (min acc 65536)
    in
    go 0 0

(* Url::parse("https://" ^ authority) observable shape. *)
let parse_https_authority authority =
  let authority =
    let buf = Buffer.create (String.length authority) in
    String.iter
      (fun c ->
        if c <> '\t' && c <> '\r' && c <> '\n' then
          Buffer.add_char buf c)
      authority;
    Buffer.contents buf
  in
  let before_fragment, has_fragment =
    match String.index_opt authority '#' with
    | Some i -> (String.sub authority 0 i, true)
    | None -> (authority, false)
  in
  let before_query, has_query =
    match String.index_opt before_fragment '?' with
    | Some i -> (String.sub before_fragment 0 i, true)
    | None -> (before_fragment, false)
  in
  (* special-scheme authority: leading slashes and backslashes
     are swallowed *)
  let rec strip_leading i =
    if
      i < String.length before_query
      && (before_query.[i] = '/' || before_query.[i] = '\\')
    then strip_leading (i + 1)
    else i
  in
  let start = strip_leading 0 in
  let rest =
    String.sub before_query start (String.length before_query - start)
  in
  let hostport, raw_path =
    let rec find i =
      if i >= String.length rest then None
      else if rest.[i] = '/' || rest.[i] = '\\' then Some i
      else find (i + 1)
    in
    match find 0 with
    | None -> (rest, "")
    | Some i ->
        ( String.sub rest 0 i,
          String.map
            (fun c -> if c = '\\' then '/' else c)
            (String.sub rest i (String.length rest - i)) )
  in
  let username_empty, has_password, hostport =
    match String.rindex_opt hostport '@' with
    | None -> (true, false, hostport)
    | Some i ->
        let userinfo = String.sub hostport 0 i in
        ( userinfo = "",
          String.contains userinfo ':',
          String.sub hostport (i + 1) (String.length hostport - i - 1) )
  in
  let host_result, port_result =
    if String.starts_with ~prefix:"[" hostport then
      match String.index_opt hostport ']' with
      | None -> (Error "invalid IPv6 address", Ok None)
      | Some j ->
          let inner = String.sub hostport 1 (j - 1) in
          let tail =
            String.sub hostport (j + 1) (String.length hostport - j - 1)
          in
          let host =
            match Codex_domain_matcher.parse_ipv6_segments inner with
            | Some segs -> Ok (format_ipv6_host segs)
            | None -> Error "invalid IPv6 address"
          in
          let port =
            if tail = "" then Ok None
            else if String.starts_with ~prefix:":" tail then
              parse_port (String.sub tail 1 (String.length tail - 1))
            else Error "invalid port number"
          in
          (host, port)
    else
      let host_raw, port =
        match String.index_opt hostport ':' with
        | None -> (hostport, Ok None)
        | Some i ->
            ( String.sub hostport 0 i,
              parse_port
                (String.sub hostport (i + 1)
                   (String.length hostport - i - 1)) )
      in
      let host =
        if host_raw = "" then Error "empty host"
        else parse_domain_host host_raw
      in
      (host, port)
  in
  match (host_result, port_result) with
  | Error _ as e, _ -> e
  | _, (Error _ as e) -> e
  | Ok host, Ok port ->
      Ok
        {
          username_empty;
          has_password;
          has_query;
          has_fragment;
          host;
          port;
          path = normalize_url_path raw_path;
        }
