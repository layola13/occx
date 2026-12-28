(* WHATWG URL parsing as consumed by web_destination,
   round 10.
   Upstream: codex-rs/tui at 52baeae,
   src/terminal_hyperlinks.rs web_destination /
   sanitized_destination / markdown_destination /
   osc8_hyperlink: sanitized = reject over 8 KiB, strip
   control chars; then url 2.5.9 (Cargo.lock) Url::parse
   must succeed, scheme must be http/https, host_str()
   must be present; the returned destination is the
   sanitized input UNCHANGED, never the normalised
   serialization.  Rounds 7-9 approximated Url::parse to
   scheme+"://"+non-empty host shape; this module
   transcribes the WHATWG basic URL parser semantics
   that decide acceptance: leading/trailing C0-or-space
   trim, tab/LF/CR removal everywhere, scheme state,
   special schemes (ftp/file/http/https/ws/wss with
   default ports), special-authority slashes (missing
   slashes are a validation error, not a failure --
   "http:example.com" parses with host example.com),
   backslash as separator in special URLs, authority /
   userinfo (last '@' wins, earlier ones percent-encoded
   into the username), host parsing (percent-decode,
   domain-to-ASCII, forbidden host/domain code points,
   empty-host failure for special schemes, ends-in-a-
   number IPv4 with decimal/octal/hex parts and overflow
   rules, bracketed IPv6 with :: compression and IPv4
   tail), port state (empty = none, non-digit or >65535
   failure, default port elided), path state (dot-segment
   shortening incl. %2e spellings, percent-encode sets),
   cannot-be-a-base opaque paths, query/fragment states
   and their encode sets, serialization, and the url
   crate ParseError classification.  Validation errors
   (non-fatal) are collected by name.
   Registered delta: domain-to-ASCII here implements
   label splitting (incl. U+3002/U+FF0E/U+FF61), ASCII
   and fullwidth case folding, deviation code points
   kept (non-transitional: U+00DF, U+03C2, U+200C/D),
   a small ignored set, forbidden-domain rejection,
   label/domain length limits, xn-- validation and
   RFC 3492 punycode encoding.  The full UTS #46
   IdnaMappingTable + NFC + RFC 5893 bidi + CONTEXTJ/O
   tables are already transcribed by the config track
   (occx/lib/config/codex_config_idna.ml, 15.1.0); per
   CONTRACT section 6 there is no cross-library dune
   dependency in this round, so wiring domain_to_ascii
   to that module is the integration step.  Non-ASCII
   labels needing mapping/NFC beyond the subset above
   can therefore serialize differently; acceptance of
   http/https destinations is affected only for labels
   whose mapped form would be disallowed or empty.
   ococ reuse: no URL parser in ococ lib (mini/notty/
   permission/tui_util are paint/editor/grapheme);
   Codex_fuzzy_match codepoints/encode_cp for UTF-8,
   Codex_bidi_masking keeps sanitized_destination and
   now delegates its web_destination gate here.
   New-written: the parser. *)

module FM = Codex_fuzzy_match

(* ---- errors and validation errors ---- *)

(* url crate ParseError variants (Display wording in
   parentheses in parse_error_message). *)
type parse_error =
  | Empty_host
  | Idna_error
  | Invalid_port
  | Invalid_ipv4_address
  | Invalid_ipv6_address
  | Invalid_domain_character
  | Relative_url_without_base
  | Relative_url_with_cannot_be_a_base_base
  | Set_host_on_cannot_be_a_base_url
  | Overflow

let parse_error_message = function
  | Empty_host -> "empty host"
  | Idna_error -> "invalid international domain name"
  | Invalid_port -> "invalid port number"
  | Invalid_ipv4_address -> "invalid IPv4 address"
  | Invalid_ipv6_address -> "invalid IPv6 address"
  | Invalid_domain_character -> "invalid domain character"
  | Relative_url_without_base -> "relative URL without a base"
  | Relative_url_with_cannot_be_a_base_base ->
      "relative URL with a cannot-be-a-base base"
  | Set_host_on_cannot_be_a_base_url ->
      "a cannot-be-a-base URL doesn’t have a host to set"
  | Overflow -> "URLs longer than 4 GB are not supported"

(* WHATWG validation errors: reported, never fatal. *)
type validation_error =
  | Invalid_url_unit
  | Missing_following_solidus
  | Special_scheme_missing_following_solidus
  | File_scheme_missing_following_solidus
  | Invalid_credentials
  | Host_missing
  | Port_out_of_range
  | Invalid_port_validation
  | Invalid_ipv4_part
  | Ipv4_in_ipv6_out_of_range
  | Ipv6_unclosed
  | Ipv6_invalid_compression
  | Ipv6_too_many_pieces
  | Ipv6_multiple_compression
  | Ipv6_invalid_code_point
  | Ipv6_too_few_pieces
  | Ipv4_non_numeric_part
  | Ipv4_non_decimal_part
  | Ipv4_empty_part
  | Ipv4_too_many_parts
  | Ipv4_out_of_range_part
  | Domain_to_ascii_validation
  | Domain_to_unicode_validation
  | Domain_invalid_code_point
  | Domain_too_long
  | Domain_label_too_long
  | Domain_empty_label
  | Windows_drive_letter
  | Invalid_reverse_solidus

(* ---- URL value ---- *)

type host =
  | Domain of string (* ASCII, possibly xn-- labels *)
  | Ipv4 of int32
  | Ipv6 of int array (* 8 pieces *)
  | Opaque_host of string
  | Empty_host_value

type url = {
  scheme : string; (* lowercased *)
  username : string; (* percent-encoded, "" if none *)
  password : string option;
  host : host option;
  port : int option; (* default port already elided *)
  path : string list; (* segments; opaque path = [whole] *)
  cannot_be_a_base : bool;
  query : string option;
  fragment : string option;
  validation_errors : validation_error list;
}

let special_schemes =
  [ ("ftp", Some 21); ("file", None); ("http", Some 80);
    ("https", Some 443); ("ws", Some 80); ("wss", Some 443) ]

let is_special scheme = List.mem_assoc scheme special_schemes

let default_port scheme =
  match List.assoc_opt scheme special_schemes with
  | Some p -> p
  | None -> None

let serialize_host = function
  | Domain d -> d
  | Opaque_host h -> h
  | Empty_host_value -> ""
  | Ipv4 n ->
      Printf.sprintf "%ld.%ld.%ld.%ld"
        (Int32.shift_right_logical n 24)
        (Int32.logand (Int32.shift_right_logical n 16) 0xffl)
        (Int32.logand (Int32.shift_right_logical n 8) 0xffl)
        (Int32.logand n 0xffl)
  | Ipv6 pieces ->
      (* WHATWG IPv6 serializer: compress the longest run
         of zero pieces (first such run); a single zero
         piece is not compressed. *)
      let best = ref None and best_len = ref 0 in
      let i = ref 0 in
      while !i < 8 do
        if pieces.(!i) = 0 then begin
          let j = ref !i in
          while !j < 8 && pieces.(!j) = 0 do incr j done;
          if !j - !i > !best_len then begin
            best := Some !i;
            best_len := !j - !i
          end;
          i := !j
        end
        else incr i
      done;
      let compress = if !best_len >= 2 then !best else None in
      let buf = Buffer.create 32 in
      Buffer.add_char buf '[';
      let ignore0 = ref false in
      for idx = 0 to 7 do
        if compress = Some idx then begin
          if idx = 0 then Buffer.add_string buf "::"
          else Buffer.add_char buf ':';
          ignore0 := true
        end;
        if !ignore0 && pieces.(idx) = 0 then ()
        else begin
          if !ignore0 then ignore0 := false;
          Buffer.add_string buf (Printf.sprintf "%x" pieces.(idx));
          if idx < 7 then Buffer.add_char buf ':'
        end
      done;
      Buffer.add_char buf ']';
      Buffer.contents buf

(* Url::host_str: serialized host; IPv6 keeps brackets,
   None when the URL has no host. *)
let host_str url = Option.map serialize_host url.host

let has_host url = url.host <> None

let serialize url =
  let buf = Buffer.create 64 in
  Buffer.add_string buf url.scheme;
  Buffer.add_char buf ':';
  (match url.host with
   | Some host ->
       Buffer.add_string buf "//";
       if url.username <> "" || url.password <> None then begin
         Buffer.add_string buf url.username;
         (match url.password with
          | Some pw ->
              Buffer.add_char buf ':';
              Buffer.add_string buf pw
          | None -> ());
         Buffer.add_char buf '@'
       end;
       Buffer.add_string buf (serialize_host host);
       (match url.port with
        | Some p -> Buffer.add_string buf (Printf.sprintf ":%d" p)
        | None -> ())
   | None -> ());
  if url.cannot_be_a_base then
    Buffer.add_string buf (String.concat "" url.path)
  else begin
    List.iter
      (fun segment ->
        Buffer.add_char buf '/';
        Buffer.add_string buf segment)
      url.path;
    if url.host = None && url.path <> []
       && String.length (List.hd url.path) >= 2
       && String.sub (List.hd url.path) 0 2 = "//"
    then Buffer.add_string buf "/."
  end;
  (match url.query with
   | Some q ->
       Buffer.add_char buf '?';
       Buffer.add_string buf q
   | None -> ());
  (match url.fragment with
   | Some f ->
       Buffer.add_char buf '#';
       Buffer.add_string buf f
   | None -> ());
  Buffer.contents buf

(* Url::path: "/" joined segments, opaque path verbatim. *)
let path_string url =
  if url.cannot_be_a_base then String.concat "" url.path
  else
    match url.path with
    | [] -> ""
    | segments -> "/" ^ String.concat "/" segments

(* ---- percent encoding ---- *)

let is_c0 cp = cp <= 0x1f || cp > 0x7e

(* Percent-encode sets (WHATWG): a code point in the set
   is UTF-8 percent-encoded; '%' itself is never encoded
   by the parser (existing escapes pass through). *)
type encode_set =
  | C0_set
  | Fragment_set
  | Query_set
  | Special_query_set
  | Path_set
  | Userinfo_set
  | Component_set
  | Opaque_host_set

let in_encode_set set cp =
  let c0 = cp <= 0x1f || cp > 0x7e in
  match set with
  | C0_set -> c0
  | Fragment_set ->
      c0 || List.mem cp [ 0x20; 0x22; 0x3c; 0x3e; 0x60 ]
  | Query_set -> c0 || List.mem cp [ 0x20; 0x22; 0x23; 0x3c; 0x3e ]
  | Special_query_set ->
      c0 || List.mem cp [ 0x20; 0x22; 0x23; 0x27; 0x3c; 0x3e ]
  | Path_set ->
      c0
      || List.mem cp
           [ 0x20; 0x22; 0x23; 0x3c; 0x3e; 0x3f; 0x5e; 0x60; 0x7b; 0x7d ]
  | Userinfo_set ->
      c0
      || List.mem cp
           [ 0x20; 0x22; 0x23; 0x3c; 0x3e; 0x3f; 0x5e; 0x60; 0x7b; 0x7d;
             0x2f; 0x3a; 0x3b; 0x3d; 0x40; 0x5b; 0x5c; 0x5d; 0x7c ]
  | Component_set ->
      c0
      || List.mem cp
           [ 0x20; 0x22; 0x23; 0x3c; 0x3e; 0x3f; 0x5e; 0x60; 0x7b; 0x7d;
             0x24; 0x25; 0x26; 0x2b; 0x2c ]
  | Opaque_host_set -> cp <= 0x1f || cp > 0x7e

let percent_encode set s =
  let buf = Buffer.create (String.length s) in
  List.iter
    (fun cp ->
      if in_encode_set set cp then begin
        let tmp = Buffer.create 4 in
        FM.encode_cp tmp cp;
        String.iter
          (fun byte -> Buffer.add_string buf (Printf.sprintf "%%%02X" (Char.code byte)))
          (Buffer.contents tmp)
      end
      else FM.encode_cp buf cp)
    (FM.codepoints s);
  Buffer.contents buf

let hex_val c =
  match c with
  | '0' .. '9' -> Some (Char.code c - Char.code '0')
  | 'a' .. 'f' -> Some (Char.code c - Char.code 'a' + 10)
  | 'A' .. 'F' -> Some (Char.code c - Char.code 'A' + 10)
  | _ -> None

(* Percent-decode to bytes; invalid escapes stay literal. *)
let percent_decode_bytes s =
  let buf = Buffer.create (String.length s) in
  let n = String.length s in
  let i = ref 0 in
  while !i < n do
    if s.[!i] = '%' && !i + 2 < n then
      match (hex_val s.[!i + 1], hex_val s.[!i + 2]) with
      | Some hi, Some lo ->
          Buffer.add_char buf (Char.chr ((hi * 16) + lo));
          i := !i + 3
      | _ ->
          Buffer.add_char buf s.[!i];
          incr i
    else begin
      Buffer.add_char buf s.[!i];
      incr i
    end
  done;
  Buffer.contents buf

(* Strict UTF-8 decode: None on any invalid sequence
   (overlong, surrogate, > U+10FFFF, truncated). *)
let utf8_decode_strict s =
  let n = String.length s in
  let cps = ref [] in
  let i = ref 0 in
  let ok = ref true in
  let byte k = Char.code s.[k] in
  while !ok && !i < n do
    let b0 = byte !i in
    if b0 < 0x80 then begin
      cps := b0 :: !cps;
      incr i
    end
    else if b0 >= 0xc2 && b0 <= 0xdf && !i + 1 < n
            && byte (!i + 1) land 0xc0 = 0x80 then begin
      cps := (((b0 land 0x1f) lsl 6) lor (byte (!i + 1) land 0x3f)) :: !cps;
      i := !i + 2
    end
    else if b0 >= 0xe0 && b0 <= 0xef && !i + 2 < n
            && byte (!i + 1) land 0xc0 = 0x80
            && byte (!i + 2) land 0xc0 = 0x80 then begin
      let cp =
        ((b0 land 0x0f) lsl 12)
        lor ((byte (!i + 1) land 0x3f) lsl 6)
        lor (byte (!i + 2) land 0x3f)
      in
      if cp < 0x800 || (cp >= 0xd800 && cp <= 0xdfff) then ok := false
      else begin
        cps := cp :: !cps;
        i := !i + 3
      end
    end
    else if b0 >= 0xf0 && b0 <= 0xf4 && !i + 3 < n
            && byte (!i + 1) land 0xc0 = 0x80
            && byte (!i + 2) land 0xc0 = 0x80
            && byte (!i + 3) land 0xc0 = 0x80 then begin
      let cp =
        ((b0 land 0x07) lsl 18)
        lor ((byte (!i + 1) land 0x3f) lsl 12)
        lor ((byte (!i + 2) land 0x3f) lsl 6)
        lor (byte (!i + 3) land 0x3f)
      in
      if cp < 0x10000 || cp > 0x10ffff then ok := false
      else begin
        cps := cp :: !cps;
        i := !i + 4
      end
    end
    else ok := false
  done;
  if !ok then Some (List.rev !cps) else None

let string_of_cps cps =
  let buf = Buffer.create 16 in
  List.iter (FM.encode_cp buf) cps;
  Buffer.contents buf

(* ---- domain-to-ASCII (subset; see header) ---- *)

(* RFC 3492 punycode encoding of one label. *)
let punycode_encode cps =
  let base = 36 and tmin = 1 and tmax = 26 and skew = 38 in
  let damp = 700 and initial_bias = 72 and initial_n = 128 in
  let adapt delta numpoints first =
    let delta = if first then delta / damp else delta / 2 in
    let delta = delta + (delta / numpoints) in
    let k = ref 0 in
    let d = ref delta in
    while !d > ((base - tmin) * tmax) / 2 do
      d := !d / (base - tmin);
      k := !k + base
    done;
    !k + (((base - tmin + 1) * !d) / (!d + skew))
  in
  let digit d =
    if d < 26 then Char.chr (Char.code 'a' + d)
    else Char.chr (Char.code '0' + d - 26)
  in
  let buf = Buffer.create 16 in
  let basic = List.filter (fun cp -> cp < 0x80) cps in
  List.iter (fun cp -> Buffer.add_char buf (Char.chr cp)) basic;
  let b = List.length basic in
  let h = ref b in
  if b > 0 && b < List.length cps then Buffer.add_char buf '-';
  let n = ref initial_n and delta = ref 0 and bias = ref initial_bias in
  while !h < List.length cps do
    let m =
      List.fold_left
        (fun acc cp -> if cp >= !n && cp < acc then cp else acc)
        max_int cps
    in
    delta := !delta + ((m - !n) * (!h + 1));
    n := m;
    List.iter
      (fun cp ->
        if cp < !n then incr delta
        else if cp = !n then begin
          let q = ref !delta in
          let k = ref base in
          let looping = ref true in
          while !looping do
            let t =
              if !k <= !bias then tmin
              else if !k >= !bias + tmax then tmax
              else !k - !bias
            in
            if !q < t then looping := false
            else begin
              Buffer.add_char buf (digit (t + ((!q - t) mod (base - t))));
              q := (!q - t) / (base - t);
              k := !k + base
            end
          done;
          Buffer.add_char buf (digit !q);
          bias := adapt !delta (!h + 1) (!h = b);
          delta := 0;
          incr h
        end)
      cps;
    incr delta;
    incr n
  done;
  Buffer.contents buf

let punycode_decode body =
  (* Validation-grade decoder: enough to check an xn--
     label round-trips to a non-ASCII label. *)
  let base = 36 and tmin = 1 and tmax = 26 and skew = 38 in
  let damp = 700 and initial_bias = 72 and initial_n = 128 in
  let adapt delta numpoints first =
    let delta = if first then delta / damp else delta / 2 in
    let delta = delta + (delta / numpoints) in
    let k = ref 0 and d = ref delta in
    while !d > ((base - tmin) * tmax) / 2 do
      d := !d / (base - tmin);
      k := !k + base
    done;
    !k + (((base - tmin + 1) * !d) / (!d + skew))
  in
  let digit_val c =
    match c with
    | 'a' .. 'z' -> Some (Char.code c - Char.code 'a')
    | 'A' .. 'Z' -> Some (Char.code c - Char.code 'A')
    | '0' .. '9' -> Some (Char.code c - Char.code '0' + 26)
    | _ -> None
  in
  let last_dash =
    match String.rindex_opt body '-' with Some i -> i | None -> -1
  in
  let basic = if last_dash >= 0 then String.sub body 0 last_dash else "" in
  if String.exists (fun c -> Char.code c >= 0x80) basic then None
  else begin
    let output =
      ref (List.init (String.length basic) (fun i -> Char.code basic.[i]))
    in
    let idx = ref (last_dash + 1) in
    let n = ref initial_n and i_acc = ref 0 and bias = ref initial_bias in
    let ok = ref true in
    while !ok && !idx < String.length body do
      let old_i = !i_acc in
      let w = ref 1 and k = ref base in
      let looping = ref true in
      while !ok && !looping do
        if !idx >= String.length body then ok := false
        else
          match digit_val body.[!idx] with
          | None -> ok := false
          | Some d ->
              incr idx;
              i_acc := !i_acc + (d * !w);
              let t =
                if !k <= !bias then tmin
                else if !k >= !bias + tmax then tmax
                else !k - !bias
              in
              if d < t then looping := false
              else begin
                w := !w * (base - t);
                k := !k + base
              end
      done;
      if !ok then begin
        let out_len = List.length !output + 1 in
        bias := adapt (!i_acc - old_i) out_len (old_i = 0);
        n := !n + (!i_acc / out_len);
        i_acc := !i_acc mod out_len;
        if !n > 0x10ffff || (!n >= 0xd800 && !n <= 0xdfff) then ok := false
        else begin
          let rec insert pos = function
            | [] -> [ !n ]
            | x :: rest ->
                if pos = 0 then !n :: x :: rest else x :: insert (pos - 1) rest
          in
          output := insert !i_acc !output;
          incr i_acc
        end
      end
    done;
    if !ok then Some !output else None
  end

let is_forbidden_host_cp cp =
  cp <= 0x1f
  || List.mem cp
       [ 0x20; 0x23; 0x2f; 0x3a; 0x3c; 0x3e; 0x3f; 0x40; 0x5b; 0x5c; 0x5d;
         0x5e; 0x7c ]

let is_forbidden_domain_cp cp =
  is_forbidden_host_cp cp || cp = 0x25 || cp = 0x7f

(* UTS #46 mapping subset: fullwidth forms fold to ASCII,
   ASCII uppercase folds, a few ignored code points drop,
   deviation code points stay (non-transitional). *)
let map_domain_cp cp =
  if cp >= 0xff01 && cp <= 0xff5e then [ cp - 0xfee0 ]
  else if cp >= 0x41 && cp <= 0x5a then [ cp + 32 ]
  else if List.mem cp [ 0x00ad; 0x1806; 0x200b; 0x2060; 0xfeff ]
          || (cp >= 0xfe00 && cp <= 0xfe0f)
          || (cp >= 0x180b && cp <= 0x180d)
  then []
  else [ cp ]

let is_label_separator cp =
  cp = 0x2e || cp = 0x3002 || cp = 0xff0e || cp = 0xff61

(* domain_to_ascii with WHATWG parameters
   (CheckHyphens=false, CheckBidi=true, CheckJoiners=true,
   Transitional=false, UseSTD3ASCIIRules=false); the
   bidi/joiner/full-mapping checks are the registered
   delta in the header.  Returns Error Idna_error. *)
let domain_to_ascii input_cps =
  let mapped =
    List.concat_map
      (fun cp ->
        if is_label_separator cp then [ 0x2e ] else map_domain_cp cp)
      input_cps
  in
  if List.exists is_forbidden_domain_cp mapped then Error Idna_error
  else begin
    (* split into labels on '.' *)
    let labels = ref [] and current = ref [] in
    List.iter
      (fun cp ->
        if cp = 0x2e then begin
          labels := List.rev !current :: !labels;
          current := []
        end
        else current := cp :: !current)
      mapped;
    labels := List.rev (List.rev !current :: !labels);
    let labels = !labels in
    let trailing_dot =
      match List.rev labels with [] :: _ -> true | _ -> false
    in
    let body_labels =
      if trailing_dot then
        match List.rev labels with _ :: rest -> List.rev rest | [] -> []
      else labels
    in
    if List.exists (fun l -> l = []) body_labels then Error Idna_error
    else begin
      let encode_label label =
        if List.for_all (fun cp -> cp < 0x80) label then begin
          let s = string_of_cps label in
          let lower = String.lowercase_ascii s in
          if String.length lower > 63 then Error Idna_error
          else if String.length lower >= 4 && String.sub lower 0 4 = "xn--" then
            (* validate: must decode to non-ASCII and
               re-encode to itself *)
            match punycode_decode (String.sub lower 4 (String.length lower - 4)) with
            | Some cps
              when List.exists (fun cp -> cp >= 0x80) cps
                   && "xn--" ^ punycode_encode cps = lower ->
                Ok lower
            | _ -> Error Idna_error
          else Ok lower
        end
        else if List.length label > 63 then Error Idna_error
        else Ok ("xn--" ^ punycode_encode label)
      in
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | label :: rest ->
            (match encode_label label with
             | Error e -> Error e
             | Ok ascii ->
                 if String.length ascii > 63 then Error Idna_error
                 else go (ascii :: acc) rest)
      in
      match go [] body_labels with
      | Error e -> Error e
      | Ok ascii_labels ->
          let joined = String.concat "." ascii_labels in
          let total = String.length joined in
          if total > 253 then Error Idna_error
          else Ok (if trailing_dot && joined <> "" then joined ^ "." else joined)
    end
  end

(* ---- IPv4 ---- *)

(* WHATWG IPv4 number parser: 0x hex, leading 0 octal,
   empty after prefix = 0. *)
let parse_ipv4_number s =
  if s = "" then Error Invalid_ipv4_address
  else begin
    let radix, digits =
      if String.length s >= 2 && s.[0] = '0' && (s.[1] = 'x' || s.[1] = 'X')
      then (16, String.sub s 2 (String.length s - 2))
      else if String.length s >= 2 && s.[0] = '0' then
        (8, String.sub s 1 (String.length s - 1))
      else (10, s)
    in
    if digits = "" then Ok 0L
    else begin
      let value = ref 0L and ok = ref true in
      String.iter
        (fun c ->
          match hex_val c with
          | Some d when d < radix ->
              value :=
                Int64.add (Int64.mul !value (Int64.of_int radix))
                  (Int64.of_int d);
              if !value > 0xffffffffL then ok := false
          | _ -> ok := false)
        digits;
      if !ok then Ok !value else Error Invalid_ipv4_address
    end
  end

let ends_in_number domain =
  let parts = String.split_on_char '.' domain in
  let parts =
    match List.rev parts with
    | "" :: rest when List.length parts > 1 -> List.rev rest
    | _ -> parts
  in
  match List.rev parts with
  | [] -> false
  | last :: _ ->
      if last <> ""
         && String.for_all (fun c -> c >= '0' && c <= '9') last
      then true
      else Result.is_ok (parse_ipv4_number last) && last <> ""

let parse_ipv4 domain =
  let parts = String.split_on_char '.' domain in
  let parts =
    match List.rev parts with
    | "" :: rest when List.length parts > 1 -> List.rev rest
    | _ -> parts
  in
  if List.length parts > 4 then Error Invalid_ipv4_address
  else begin
    let rec numbers acc = function
      | [] -> Ok (List.rev acc)
      | part :: rest ->
          (match parse_ipv4_number part with
           | Ok n -> numbers (n :: acc) rest
           | Error e -> Error e)
    in
    match numbers [] parts with
    | Error e -> Error e
    | Ok nums ->
        let count = List.length nums in
        let rec check_leading = function
          | [] | [ _ ] -> true
          | n :: rest -> n <= 255L && check_leading rest
        in
        let last = List.nth nums (count - 1) in
        let last_limit = Int64.shift_left 1L (8 * (5 - count)) in
        if not (check_leading nums) || last >= last_limit then
          Error Invalid_ipv4_address
        else begin
          let value = ref last in
          List.iteri
            (fun i n ->
              if i < count - 1 then
                value :=
                  Int64.add !value
                    (Int64.shift_left n (8 * (3 - i))))
            nums;
          Ok (Int64.to_int32 !value)
        end
  end

(* ---- IPv6 ---- *)

let parse_ipv6 input =
  let parse_piece s =
    if s = "" || String.length s > 4 then None
    else begin
      let value = ref 0 and ok = ref true in
      String.iter
        (fun c ->
          match hex_val c with
          | Some d -> value := (!value * 16) + d
          | None -> ok := false)
        s;
      if !ok then Some !value else None
    end
  in
  let parse_ipv4_tail s =
    let parts = String.split_on_char '.' s in
    if List.length parts <> 4 then None
    else begin
      let nums = ref [] and ok = ref true in
      List.iter
        (fun part ->
          if part = "" || String.length part > 3
             || not (String.for_all (fun c -> c >= '0' && c <= '9') part)
             || (String.length part > 1 && part.[0] = '0')
          then ok := false
          else begin
            let v = int_of_string part in
            if v > 255 then ok := false else nums := v :: !nums
          end)
        parts;
      if !ok then
        let nums = List.rev !nums in
        Some
          [ (List.nth nums 0 * 256) + List.nth nums 1;
            (List.nth nums 2 * 256) + List.nth nums 3 ]
      else None
    end
  in
  (* A side of a "::" split: colon-separated pieces, the
     final piece of the whole address may be IPv4. *)
  let parse_side ~allow_ipv4_tail s =
    if s = "" then Some []
    else begin
      let parts = String.split_on_char ':' s in
      let count = List.length parts in
      let rec go i acc = function
        | [] -> Some (List.rev acc)
        | part :: rest ->
            if allow_ipv4_tail && i = count - 1 && String.contains part '.'
            then
              (match parse_ipv4_tail part with
               | Some pieces -> Some (List.rev acc @ pieces)
               | None -> None)
            else
              (match parse_piece part with
               | Some v -> go (i + 1) (v :: acc) rest
               | None -> None)
      in
      go 0 [] parts
    end
  in
  let find_compress s =
    let n = String.length s in
    let rec go i =
      if i + 1 >= n then None
      else if s.[i] = ':' && s.[i + 1] = ':' then Some i
      else go (i + 1)
    in
    go 0
  in
  match find_compress input with
  | Some at ->
      let left = String.sub input 0 at in
      let right =
        String.sub input (at + 2) (String.length input - at - 2)
      in
      if find_compress right <> None then Error Invalid_ipv6_address
      else begin
        match
          ( parse_side ~allow_ipv4_tail:false left,
            parse_side ~allow_ipv4_tail:true right )
        with
        | Some left_pieces, Some right_pieces ->
            let explicit =
              List.length left_pieces + List.length right_pieces
            in
            (* "::" must stand for at least one zero piece;
               8 explicit pieces plus "::" overflows. *)
            if explicit > 7 then Error Invalid_ipv6_address
            else begin
              let pieces = Array.make 8 0 in
              List.iteri (fun i v -> pieces.(i) <- v) left_pieces;
              List.iteri
                (fun i v ->
                  pieces.(8 - List.length right_pieces + i) <- v)
                right_pieces;
              Ok pieces
            end
        | _ -> Error Invalid_ipv6_address
      end
  | None ->
      (match parse_side ~allow_ipv4_tail:true input with
       | Some pieces when List.length pieces = 8 ->
           Ok (Array.of_list pieces)
       | _ -> Error Invalid_ipv6_address)

(* ---- host parser ---- *)

let parse_host_with ~domain_to_ascii ~is_special_scheme ~is_file input =
  if String.length input > 0 && input.[0] = '[' then begin
    if input.[String.length input - 1] <> ']' then
      Error Invalid_ipv6_address
    else
      match parse_ipv6 (String.sub input 1 (String.length input - 2)) with
      | Ok pieces -> Ok (Ipv6 pieces)
      | Error e -> Error e
  end
  else if is_special_scheme then begin
    let decoded_bytes = percent_decode_bytes input in
    match utf8_decode_strict decoded_bytes with
    | None -> Error Idna_error
    | Some cps ->
        (match domain_to_ascii cps with
         | Error e -> Error e
         | Ok ascii ->
             if ascii = "" then
               if is_file then Ok Empty_host_value else Error Empty_host
             else if List.exists is_forbidden_domain_cp (FM.codepoints ascii)
             then Error Invalid_domain_character
             else if ends_in_number ascii then
               (match parse_ipv4 ascii with
                | Ok n -> Ok (Ipv4 n)
                | Error e -> Error e)
             else Ok (Domain ascii))
  end
  else begin
    (* opaque host: forbidden host code points fail,
       everything else C0-percent-encoded *)
    let cps = FM.codepoints input in
    if List.exists is_forbidden_host_cp cps then
      Error Invalid_domain_character
    else Ok (Opaque_host (percent_encode Opaque_host_set input))
  end

(* ---- the basic URL parser (no base: Url::parse) ---- *)

let is_ascii_alpha c =
  (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')

let is_scheme_char c =
  is_ascii_alpha c || (c >= '0' && c <= '9')
  || c = '+' || c = '-' || c = '.'

let trim_and_strip input =
  let errors = ref [] in
  let n = String.length input in
  let start = ref 0 and stop = ref n in
  while !start < !stop && Char.code input.[!start] <= 0x20 do incr start done;
  while !stop > !start && Char.code input.[!stop - 1] <= 0x20 do decr stop done;
  if !start > 0 || !stop < n then errors := Invalid_url_unit :: !errors;
  let buf = Buffer.create (!stop - !start) in
  for i = !start to !stop - 1 do
    match input.[i] with
    | '\t' | '\n' | '\r' -> errors := Invalid_url_unit :: !errors
    | c -> Buffer.add_char buf c
  done;
  (Buffer.contents buf, List.rev !errors)

let split_once s c =
  match String.index_opt s c with
  | Some i -> (String.sub s 0 i, Some (String.sub s (i + 1) (String.length s - i - 1)))
  | None -> (s, None)

let is_windows_drive_letter s =
  String.length s = 2 && is_ascii_alpha s.[0] && (s.[1] = ':' || s.[1] = '|')

let is_single_dot_segment s =
  s = "." || String.lowercase_ascii s = "%2e"

let is_double_dot_segment s =
  let lower = String.lowercase_ascii s in
  List.mem lower [ ".."; ".%2e"; "%2e."; "%2e%2e" ]

(* Path state over the remaining input (already cut at
   '?'/'#' by the caller): segments with dot shortening.
   [special] makes '\' a separator. *)
let parse_path ~special ~is_file rest =
  let segments = ref [] in
  let push seg = segments := seg :: !segments in
  let pop () =
    match !segments with _ :: tl -> segments := tl | [] -> ()
  in
  let n = String.length rest in
  let i = ref 0 in
  (* leading separator is consumed by state transitions *)
  if n > 0 && (rest.[0] = '/' || (special && rest.[0] = '\\')) then i := 1;
  let current = Buffer.create 16 in
  let flush_segment ~at_end =
    let seg = Buffer.contents current in
    Buffer.clear current;
    if is_double_dot_segment seg then begin
      pop ();
      if not at_end then () else push ""
    end
    else if is_single_dot_segment seg then begin
      if at_end then push ""
    end
    else begin
      let seg =
        if is_file && !segments = [] && is_windows_drive_letter seg then
          String.sub seg 0 1 ^ ":"
        else seg
      in
      push (percent_encode Path_set seg)
    end
  in
  while !i < n do
    let c = rest.[!i] in
    if c = '/' || (special && c = '\\') then begin
      flush_segment ~at_end:false;
      incr i
    end
    else begin
      Buffer.add_char current c;
      incr i
    end
  done;
  (* EOF: flush unless input ended with a separator and
     nothing is pending -- WHATWG still appends the final
     (possibly empty) segment when the path state is
     entered; a trailing separator yields a trailing "" *)
  flush_segment ~at_end:true;
  List.rev !segments

let parse_with ~domain_to_ascii input =
  if String.length input > 0x7fffffff then Error Overflow
  else begin
    let input, trim_errors = trim_and_strip input in
    let errors = ref trim_errors in
    let n = String.length input in
    (* scheme state *)
    if n = 0 || not (is_ascii_alpha input.[0]) then
      Error Relative_url_without_base
    else begin
      let i = ref 1 in
      while !i < n && is_scheme_char input.[!i] do incr i done;
      if !i >= n || input.[!i] <> ':' then
        Error Relative_url_without_base
      else begin
        let scheme =
          String.lowercase_ascii (String.sub input 0 !i)
        in
        let rest = String.sub input (!i + 1) (n - !i - 1) in
        let special = is_special scheme in
        let is_file = scheme = "file" in
        (* cut fragment, then query, from the tail states;
           '#'/'?' inside authority/path end those states,
           which is exactly this cut order *)
        let rest, fragment =
          match split_once rest '#' with
          | before, Some frag ->
              (before, Some (percent_encode Fragment_set frag))
          | before, None -> (before, None)
        in
        let rest, query =
          match split_once rest '?' with
          | before, Some q ->
              let set = if special then Special_query_set else Query_set in
              (before, Some (percent_encode set q))
          | before, None -> (before, None)
        in
        let finish ~username ~password ~host ~port ~path ~cannot_be_a_base =
          Ok
            { scheme; username; password; host; port; path;
              cannot_be_a_base; query; fragment;
              validation_errors = List.rev !errors }
        in
        (* authority + path, shared by special and
           non-special "//" forms *)
        let parse_authority_and_path authority path_rest =
          let username, password, hostport =
            match String.rindex_opt authority '@' with
            | None -> ("", None, authority)
            | Some at ->
                let userinfo = String.sub authority 0 at in
                let hostport =
                  String.sub authority (at + 1)
                    (String.length authority - at - 1)
                in
                if String.contains userinfo '@' then
                  errors := Invalid_credentials :: !errors;
                (match split_once userinfo ':' with
                 | user, Some pw ->
                     ( percent_encode Userinfo_set user,
                       Some (percent_encode Userinfo_set pw),
                       hostport )
                 | user, None ->
                     (percent_encode Userinfo_set user, None, hostport))
          in
          if is_file && (username <> "" || password <> None) then
            errors := Invalid_credentials :: !errors;
          (* host/port split *)
          let host_input, port_input =
            if String.length hostport > 0 && hostport.[0] = '[' then
              match String.index_opt hostport ']' with
              | Some close ->
                  let host = String.sub hostport 0 (close + 1) in
                  let after =
                    String.sub hostport (close + 1)
                      (String.length hostport - close - 1)
                  in
                  if after = "" then (host, None)
                  else if after.[0] = ':' then
                    (host, Some (String.sub after 1 (String.length after - 1)))
                  else (hostport, None)
              | None -> (hostport, None)
            else
              match String.index_opt hostport ':' with
              | Some colon ->
                  ( String.sub hostport 0 colon,
                    Some
                      (String.sub hostport (colon + 1)
                         (String.length hostport - colon - 1)) )
              | None -> (hostport, None)
          in
          let port_result =
            match port_input with
            | None | Some "" -> Ok None
            | Some digits ->
                if not (String.for_all (fun c -> c >= '0' && c <= '9') digits)
                then Error Invalid_port
                else begin
                  (* strip leading zeros before range check *)
                  let rec strip s =
                    if String.length s > 1 && s.[0] = '0' then
                      strip (String.sub s 1 (String.length s - 1))
                    else s
                  in
                  let digits = strip digits in
                  if String.length digits > 5 then Error Invalid_port
                  else begin
                    let value = int_of_string digits in
                    if value > 65535 then Error Invalid_port
                    else if Some value = default_port scheme then Ok None
                    else Ok (Some value)
                  end
                end
          in
          match port_result with
          | Error e -> Error e
          | Ok port ->
              if is_file && port <> None then Error Invalid_port
              else begin
                match
                  parse_host_with ~domain_to_ascii ~is_special_scheme:special
                    ~is_file host_input
                with
                | Error e -> Error e
                | Ok host ->
                    let host =
                      if is_file && host = Domain "localhost" then
                        Empty_host_value
                      else host
                    in
                    let path =
                      parse_path ~special ~is_file path_rest
                    in
                    finish ~username ~password ~host:(Some host) ~port
                      ~path ~cannot_be_a_base:false
              end
        in
        let split_authority s =
          (* authority ends at '/', '\' (special), or EOF;
             '?'/'#' already cut *)
          let len = String.length s in
          let i = ref 0 in
          while
            !i < len && s.[!i] <> '/' && not (special && s.[!i] = '\\')
          do
            incr i
          done;
          (String.sub s 0 !i, String.sub s !i (len - !i))
        in
        if special && not is_file then begin
          (* special authority slashes state *)
          let rest =
            if String.length rest >= 2 && rest.[0] = '/' && rest.[1] = '/'
            then String.sub rest 2 (String.length rest - 2)
            else begin
              errors := Special_scheme_missing_following_solidus :: !errors;
              (* skip any leading slashes/backslashes *)
              let i = ref 0 in
              while
                !i < String.length rest
                && (rest.[!i] = '/' || rest.[!i] = '\\')
              do
                incr i
              done;
              String.sub rest !i (String.length rest - !i)
            end
          in
          let authority, path_rest = split_authority rest in
          parse_authority_and_path authority path_rest
        end
        else if is_file then begin
          (* file state: "//host/path", "/path", "path",
             drive letters; host may be empty *)
          let had_authority_slashes =
            String.length rest >= 2 && rest.[0] = '/' && rest.[1] = '/'
          in
          let rest =
            if had_authority_slashes then
              String.sub rest 2 (String.length rest - 2)
            else begin
              if String.length rest = 0 || rest.[0] <> '/' then
                errors := File_scheme_missing_following_solidus :: !errors;
              rest
            end
          in
          if not had_authority_slashes then
            (* file:path and file:/path are paths on the
               empty host, never an authority *)
            finish ~username:"" ~password:None
              ~host:(Some Empty_host_value) ~port:None
              ~path:(parse_path ~special:true ~is_file:true rest)
              ~cannot_be_a_base:false
          else
          if String.length rest >= 2 && rest.[0] = '/' && rest.[1] = '/' then
            (* unreachable after strip; kept for shape *)
            finish ~username:"" ~password:None ~host:(Some Empty_host_value)
              ~port:None ~path:[] ~cannot_be_a_base:false
          else begin
            let authority, path_rest = split_authority rest in
            (* a lone drive letter as "authority" is path *)
            if is_windows_drive_letter authority && path_rest = "" then
              finish ~username:"" ~password:None
                ~host:(Some Empty_host_value) ~port:None
                ~path:[ String.sub authority 0 1 ^ ":" ]
                ~cannot_be_a_base:false
            else if
              String.length rest > 0 && rest.[0] = '/'
              && not (String.length input >= String.length scheme + 3
                      && String.sub input (String.length scheme + 1) 2 = "//")
            then
              (* file:/path -- no authority *)
              finish ~username:"" ~password:None
                ~host:(Some Empty_host_value) ~port:None
                ~path:(parse_path ~special:true ~is_file:true rest)
                ~cannot_be_a_base:false
            else parse_authority_and_path authority path_rest
          end
        end
        else if String.length rest >= 2 && rest.[0] = '/' && rest.[1] = '/'
        then begin
          let rest = String.sub rest 2 (String.length rest - 2) in
          let authority, path_rest = split_authority rest in
          parse_authority_and_path authority path_rest
        end
        else if String.length rest > 0 && rest.[0] = '/' then
          (* path-absolute, no authority *)
          finish ~username:"" ~password:None ~host:None ~port:None
            ~path:(parse_path ~special:false ~is_file:false rest)
            ~cannot_be_a_base:false
        else
          (* cannot-be-a-base: opaque path, C0 encode set;
             a leading "//" was handled above *)
          finish ~username:"" ~password:None ~host:None ~port:None
            ~path:[ percent_encode C0_set rest ]
            ~cannot_be_a_base:true
      end
    end
  end

(* Round 12 integrator step 1 (Codex_idna_domain_ascii): the
   parser is parameterised over domain_to_ascii so the
   root can inject config's full UTS #46 implementation
   through Codex_idna_domain_ascii.adapt.  The unparameterised
   names keep the round-10 subset semantics exactly:
   parse = parse_with the subset, by construction, so
   every existing consumer and golden is unchanged.
   Injection changes only the domain-to-ASCII step of
   parse_host_with; percent-decode, strict UTF-8, the
   empty-host rule, the forbidden-domain post-check and
   ends-in-a-number IPv4 stay here, in upstream order,
   for any injected function -- including a hostile one:
   its output still passes the post-checks, and its
   Error is propagated verbatim (adapt maps config's
   unit error to Idna_error; nothing here reclassifies). *)
let parse_host ~is_special_scheme ~is_file input =
  parse_host_with ~domain_to_ascii ~is_special_scheme ~is_file input

let parse input = parse_with ~domain_to_ascii input

(* ---- web_destination (terminal_hyperlinks.rs) ---- *)

let max_hyperlink_destination_bytes = 8 * 1024

(* char::is_control is exactly general category Cc. *)
let is_control_cp cp = cp <= 0x1f || (cp >= 0x7f && cp <= 0x9f)

let sanitized_destination destination =
  if String.length destination > max_hyperlink_destination_bytes then None
  else
    Some
      (string_of_cps
         (List.filter (fun cp -> not (is_control_cp cp))
            (FM.codepoints destination)))

(* The exact gate: parse must succeed, scheme http/https,
   host present; return the sanitized input unchanged.
   Consequences of WHATWG semantics worth naming:
   "http:example.com" and "http:/\\/\\example.com" accept
   (missing-slashes validation error only); "http://"
   fails Empty_host; "http://example.com:99999" fails
   Invalid_port; "http://exam ple.com" fails (space is
   forbidden in domain, and sanitized_destination does
   not strip it); "HTTP://EXAMPLE.COM" accepts and is
   returned verbatim; userinfo, IPv4 shorthand
   (http://127.1), hex IPv4 (http://0x7f.1) and
   percent-encoded hosts accept. *)
let web_destination_with ~domain_to_ascii destination =
  match sanitized_destination destination with
  | None -> None
  | Some safe ->
      (match parse_with ~domain_to_ascii safe with
       | Ok url
         when (url.scheme = "http" || url.scheme = "https")
              && host_str url <> None ->
           Some safe
       | _ -> None)

(* markdown_destination minus the thread-id arm (that
   check lives in thread_links, protocol surface). *)
let web_destination destination =
  web_destination_with ~domain_to_ascii destination

let markdown_destination_with ~domain_to_ascii destination =
  web_destination_with ~domain_to_ascii destination

let markdown_destination destination = web_destination destination

(* osc8_hyperlink: wrap or return the text plain. *)
let osc8_hyperlink_with ~domain_to_ascii destination text =
  match web_destination_with ~domain_to_ascii destination with
  | Some safe -> "\x1b]8;;" ^ safe ^ "\x07" ^ text ^ "\x1b]8;;\x07"
  | None -> text

(* trusted_file_destination shape: file scheme and
   to_file_path succeeds (host empty or localhost --
   localhost already normalised to empty by the parser;
   a non-empty host is a UNC path on Windows and an
   error on Unix, where codex runs). *)
let osc8_hyperlink destination text =
  osc8_hyperlink_with ~domain_to_ascii destination text

let trusted_file_destination_with ~domain_to_ascii destination =
  match sanitized_destination destination with
  | None -> None
  | Some safe ->
      (match parse_with ~domain_to_ascii safe with
       | Ok url when url.scheme = "file" ->
           (match url.host with
            | Some Empty_host_value -> Some safe
            | _ -> None)
       | _ -> None)

let trusted_file_destination destination =
  trusted_file_destination_with ~domain_to_ascii destination
