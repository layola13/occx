(* Small helpers with no upstream module of their own: base64url
   (login/src/token_data.rs decode_jwt_payload, login/src/oauth/
   pkce.rs), SHA-256 for PKCE S256 (login/src/oauth/pkce.rs),
   form/query percent-encoding (login/src/oauth/authorization.rs
   via url::Url query_pairs_mut), RFC 3339 timestamps
   (chrono::DateTime<Utc> in auth.json last_refresh and
   models_cache.json fetched_at). Stdlib + unix only. *)

(* ---------- base64url, no padding (URL_SAFE_NO_PAD) ---------- *)

let b64_alphabet =
  "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_"

let base64url_encode s =
  let n = String.length s in
  let buf = Buffer.create ((n + 2) / 3 * 4) in
  let rec loop i =
    if i + 3 <= n then begin
      let a = Char.code s.[i] and b = Char.code s.[i + 1] and c = Char.code s.[i + 2] in
      Buffer.add_char buf b64_alphabet.[a lsr 2];
      Buffer.add_char buf b64_alphabet.[((a land 3) lsl 4) lor (b lsr 4)];
      Buffer.add_char buf b64_alphabet.[((b land 15) lsl 2) lor (c lsr 6)];
      Buffer.add_char buf b64_alphabet.[c land 63];
      loop (i + 3)
    end
    else if i + 2 = n then begin
      let a = Char.code s.[i] and b = Char.code s.[i + 1] in
      Buffer.add_char buf b64_alphabet.[a lsr 2];
      Buffer.add_char buf b64_alphabet.[((a land 3) lsl 4) lor (b lsr 4)];
      Buffer.add_char buf b64_alphabet.[(b land 15) lsl 2]
    end
    else if i + 1 = n then begin
      let a = Char.code s.[i] in
      Buffer.add_char buf b64_alphabet.[a lsr 2];
      Buffer.add_char buf b64_alphabet.[(a land 3) lsl 4]
    end
  in
  loop 0;
  Buffer.contents buf

let b64_value c =
  match c with
  | 'A' .. 'Z' -> Char.code c - Char.code 'A'
  | 'a' .. 'z' -> Char.code c - Char.code 'a' + 26
  | '0' .. '9' -> Char.code c - Char.code '0' + 52
  (* URL_SAFE_NO_PAD alphabet only: the standard '+'
     and '/' are invalid here, as upstream's decoder
     rejects them. *)
  | '-' -> 62
  | '_' -> 63
  | _ -> -1

let base64url_decode s =
  (* tolerate padding even though upstream emits none *)
  let s =
    let n = ref (String.length s) in
    while !n > 0 && s.[!n - 1] = '=' do
      decr n
    done;
    String.sub s 0 !n
  in
  let n = String.length s in
  if n mod 4 = 1 then Error "invalid base64url length"
  else begin
    let buf = Buffer.create (n * 3 / 4 + 3) in
    let rec loop i =
      if i + 4 <= n then begin
        let v k = b64_value s.[i + k] in
        if v 0 < 0 || v 1 < 0 || v 2 < 0 || v 3 < 0 then
          raise (Invalid_argument "base64url");
        Buffer.add_char buf (Char.chr ((v 0 lsl 2) lor (v 1 lsr 4)));
        Buffer.add_char buf
          (Char.chr (((v 1 land 15) lsl 4) lor (v 2 lsr 2)));
        Buffer.add_char buf (Char.chr (((v 2 land 3) lsl 6) lor v 3));
        loop (i + 4)
      end
      else if i + 3 = n then begin
        let v k = b64_value s.[i + k] in
        if v 0 < 0 || v 1 < 0 || v 2 < 0 then
          raise (Invalid_argument "base64url");
        Buffer.add_char buf (Char.chr ((v 0 lsl 2) lor (v 1 lsr 4)));
        Buffer.add_char buf
          (Char.chr (((v 1 land 15) lsl 4) lor (v 2 lsr 2)))
      end
      else if i + 2 = n then begin
        let v k = b64_value s.[i + k] in
        if v 0 < 0 || v 1 < 0 then raise (Invalid_argument "base64url");
        Buffer.add_char buf (Char.chr ((v 0 lsl 2) lor (v 1 lsr 4)))
      end
    in
    try
      loop 0;
      Ok (Buffer.contents buf)
    with Invalid_argument _ -> Error "invalid base64url character"
  end

(* ---------- SHA-256 (FIPS 180-4), for PKCE S256 ---------- *)

let sha256 s =
  let k =
    [|
      0x428a2f98l; 0x71374491l; 0xb5c0fbcfl; 0xe9b5dba5l; 0x3956c25bl;
      0x59f111f1l; 0x923f82a4l; 0xab1c5ed5l; 0xd807aa98l; 0x12835b01l;
      0x243185bel; 0x550c7dc3l; 0x72be5d74l; 0x80deb1fel; 0x9bdc06a7l;
      0xc19bf174l; 0xe49b69c1l; 0xefbe4786l; 0x0fc19dc6l; 0x240ca1ccl;
      0x2de92c6fl; 0x4a7484aal; 0x5cb0a9dcl; 0x76f988dal; 0x983e5152l;
      0xa831c66dl; 0xb00327c8l; 0xbf597fc7l; 0xc6e00bf3l; 0xd5a79147l;
      0x06ca6351l; 0x14292967l; 0x27b70a85l; 0x2e1b2138l; 0x4d2c6dfcl;
      0x53380d13l; 0x650a7354l; 0x766a0abbl; 0x81c2c92el; 0x92722c85l;
      0xa2bfe8a1l; 0xa81a664bl; 0xc24b8b70l; 0xc76c51a3l; 0xd192e819l;
      0xd6990624l; 0xf40e3585l; 0x106aa070l; 0x19a4c116l; 0x1e376c08l;
      0x2748774cl; 0x34b0bcb5l; 0x391c0cb3l; 0x4ed8aa4al; 0x5b9cca4fl;
      0x682e6ff3l; 0x748f82eel; 0x78a5636fl; 0x84c87814l; 0x8cc70208l;
      0x90befffal; 0xa4506cebl; 0xbef9a3f7l; 0xc67178f2l;
    |]
  in
  let h =
    [|
      0x6a09e667l; 0xbb67ae85l; 0x3c6ef372l; 0xa54ff53al; 0x510e527fl;
      0x9b05688cl; 0x1f83d9abl; 0x5be0cd19l;
    |]
  in
  let ( +| ) = Int32.add in
  let rotr x n =
    Int32.logor (Int32.shift_right_logical x n) (Int32.shift_left x (32 - n))
  in
  let msg_len = String.length s in
  let padded_len = ((msg_len + 9 + 63) / 64) * 64 in
  let msg = Bytes.make padded_len '\000' in
  Bytes.blit_string s 0 msg 0 msg_len;
  Bytes.set msg msg_len '\128';
  let bit_len = Int64.mul (Int64.of_int msg_len) 8L in
  for i = 0 to 7 do
    Bytes.set msg (padded_len - 1 - i)
      (Char.chr
         (Int64.to_int
            (Int64.logand (Int64.shift_right_logical bit_len (8 * i)) 0xffL)))
  done;
  let w = Array.make 64 0l in
  for block = 0 to padded_len / 64 - 1 do
    for i = 0 to 15 do
      let o = block * 64 + i * 4 in
      w.(i) <-
        Int32.logor
          (Int32.shift_left (Int32.of_int (Char.code (Bytes.get msg o))) 24)
          (Int32.logor
             (Int32.shift_left
                (Int32.of_int (Char.code (Bytes.get msg (o + 1))))
                16)
             (Int32.logor
                (Int32.shift_left
                   (Int32.of_int (Char.code (Bytes.get msg (o + 2))))
                   8)
                (Int32.of_int (Char.code (Bytes.get msg (o + 3))))))
    done;
    for i = 16 to 63 do
      let s0 =
        Int32.logxor (rotr w.(i - 15) 7)
          (Int32.logxor (rotr w.(i - 15) 18)
             (Int32.shift_right_logical w.(i - 15) 3))
      in
      let s1 =
        Int32.logxor (rotr w.(i - 2) 17)
          (Int32.logxor (rotr w.(i - 2) 19)
             (Int32.shift_right_logical w.(i - 2) 10))
      in
      w.(i) <- w.(i - 16) +| s0 +| w.(i - 7) +| s1
    done;
    let a = ref h.(0) and b = ref h.(1) and c = ref h.(2) and d = ref h.(3) in
    let e = ref h.(4) and f = ref h.(5) and g = ref h.(6) and hh = ref h.(7) in
    for i = 0 to 63 do
      let s1 =
        Int32.logxor (rotr !e 6) (Int32.logxor (rotr !e 11) (rotr !e 25))
      in
      let ch =
        Int32.logxor (Int32.logand !e !f)
          (Int32.logand (Int32.lognot !e) !g)
      in
      let t1 = !hh +| s1 +| ch +| k.(i) +| w.(i) in
      let s0 =
        Int32.logxor (rotr !a 2) (Int32.logxor (rotr !a 13) (rotr !a 22))
      in
      let maj =
        Int32.logxor (Int32.logand !a !b)
          (Int32.logxor (Int32.logand !a !c) (Int32.logand !b !c))
      in
      let t2 = s0 +| maj in
      hh := !g;
      g := !f;
      f := !e;
      e := !d +| t1;
      d := !c;
      c := !b;
      b := !a;
      a := t1 +| t2
    done;
    h.(0) <- h.(0) +| !a;
    h.(1) <- h.(1) +| !b;
    h.(2) <- h.(2) +| !c;
    h.(3) <- h.(3) +| !d;
    h.(4) <- h.(4) +| !e;
    h.(5) <- h.(5) +| !f;
    h.(6) <- h.(6) +| !g;
    h.(7) <- h.(7) +| !hh
  done;
  let out = Bytes.create 32 in
  Array.iteri
    (fun i v ->
      for j = 0 to 3 do
        Bytes.set out (i * 4 + j)
          (Char.chr
             (Int32.to_int
                (Int32.logand
                   (Int32.shift_right_logical v (24 - 8 * j))
                   0xffl)))
      done)
    h;
  Bytes.to_string out

let random_bytes n =
  let ic = open_in_bin "/dev/urandom" in
  let buf = Bytes.create n in
  really_input ic buf 0 n;
  close_in ic;
  Bytes.to_string buf

(* ---------- percent-encoding (application/x-www-form-urlencoded,
   matching url::form_urlencoded used by query_pairs_mut) ---------- *)

let percent_encode s =
  let buf = Buffer.create (String.length s) in
  String.iter
    (fun c ->
      match c with
      | 'A' .. 'Z' | 'a' .. 'z' | '0' .. '9' | '*' | '-' | '.' | '_' ->
          Buffer.add_char buf c
      | ' ' -> Buffer.add_char buf '+'
      | c -> Buffer.add_string buf (Printf.sprintf "%%%02X" (Char.code c)))
    s;
  Buffer.contents buf

let percent_decode s =
  let buf = Buffer.create (String.length s) in
  let n = String.length s in
  let rec loop i =
    if i < n then begin
      match s.[i] with
      | '+' ->
          Buffer.add_char buf ' ';
          loop (i + 1)
      | '%' when i + 2 < n -> (
          match int_of_string_opt ("0x" ^ String.sub s (i + 1) 2) with
          | Some v ->
              Buffer.add_char buf (Char.chr v);
              loop (i + 3)
          | None ->
              Buffer.add_char buf '%';
              loop (i + 1))
      | c ->
          Buffer.add_char buf c;
          loop (i + 1)
    end
  in
  loop 0;
  Buffer.contents buf

let encode_query pairs =
  pairs
  |> List.map (fun (k, v) -> percent_encode k ^ "=" ^ percent_encode v)
  |> String.concat "&"

let decode_query qs =
  if qs = "" then []
  else
    String.split_on_char '&' qs
    |> List.filter (fun p -> p <> "")
    |> List.map (fun p ->
           match String.index_opt p '=' with
           | Some i ->
               ( percent_decode (String.sub p 0 i),
                 percent_decode
                   (String.sub p (i + 1) (String.length p - i - 1)) )
           | None -> (percent_decode p, ""))

(* ---------- RFC 3339 / epoch ---------- *)

(* days from civil date, Howard Hinnant's algorithm *)
let days_from_civil y m d =
  let y = if m <= 2 then y - 1 else y in
  let era = if y >= 0 then y else y - 399 in
  let era = era / 400 in
  let yoe = y - era * 400 in
  let mp = if m > 2 then m - 3 else m + 9 in
  let doy = (153 * mp + 2) / 5 + d - 1 in
  let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy in
  era * 146097 + doe - 719468

let civil_from_days z =
  let z = z + 719468 in
  let era = if z >= 0 then z else z - 146096 in
  let era = era / 146097 in
  let doe = z - era * 146097 in
  let yoe = (doe - doe / 1460 + doe / 36524 - doe / 146096) / 365 in
  let y = yoe + era * 400 in
  let doy = doe - (365 * yoe + yoe / 4 - yoe / 100) in
  let mp = (5 * doy + 2) / 153 in
  let d = doy - (153 * mp + 2) / 5 + 1 in
  let m = if mp < 10 then mp + 3 else mp - 9 in
  ((if m <= 2 then y + 1 else y), m, d)

let rfc3339_of_epoch epoch =
  let secs = int_of_float (Float.floor epoch) in
  let days = secs / 86400 and rem = secs mod 86400 in
  let days, rem = if rem < 0 then (days - 1, rem + 86400) else (days, rem) in
  let y, m, d = civil_from_days days in
  Printf.sprintf "%04d-%02d-%02dT%02d:%02d:%02dZ" y m d (rem / 3600)
    (rem mod 3600 / 60) (rem mod 60)

let epoch_of_rfc3339 s =
  (* chrono DateTime::parse_from_rfc3339 shape:
     YYYY-MM-DDTHH:MM:SS(.frac)?(Z|+HH:MM|-HH:MM), with
     field ranges validated and the fractional second
     part of the instant. *)
  try
    let n = String.length s in
    if n < 20 then None
    else begin
      let digit i = s.[i] >= '0' && s.[i] <= '9' in
      let num off len =
        let rec go i acc =
          if i = off + len then acc
          else if digit i then
            go (i + 1) ((acc * 10) + Char.code s.[i] - Char.code '0')
          else raise Exit
        in
        go off 0
      in
      if
        s.[4] <> '-' || s.[7] <> '-'
        || (s.[10] <> 'T' && s.[10] <> 't')
        || s.[13] <> ':' || s.[16] <> ':'
      then None
      else
        let y = num 0 4 and mo = num 5 2 and d = num 8 2 in
        let hh = num 11 2 and mi = num 14 2 and ss = num 17 2 in
        let leap = y mod 4 = 0 && (y mod 100 <> 0 || y mod 400 = 0) in
        let days_in_month =
          match mo with
          | 1 | 3 | 5 | 7 | 8 | 10 | 12 -> 31
          | 4 | 6 | 9 | 11 -> 30
          | 2 -> if leap then 29 else 28
          | _ -> 0
        in
        if
          mo < 1 || mo > 12 || d < 1 || d > days_in_month || hh > 23
          || mi > 59 || ss > 60
        then None
        else
          let base =
            float_of_int
              (days_from_civil y mo d * 86400 + hh * 3600 + mi * 60 + ss)
          in
          let fraction, i =
            if s.[19] = '.' then begin
              let rec digits i acc scale count =
                if i < n && digit i then
                  if count < 9 then
                    digits (i + 1)
                      (acc +. float_of_int (Char.code s.[i] - Char.code '0') *. scale)
                      (scale /. 10.0) (count + 1)
                  else digits (i + 1) acc scale count
                else (acc, i, count)
              in
              let value, i, count = digits 20 0.0 0.1 0 in
              if count = 0 then raise Exit;
              (value, i)
            end
            else (0.0, 19)
          in
          if i >= n then None
          else
            match s.[i] with
            | 'Z' | 'z' ->
                if i + 1 = n then Some (base +. fraction) else None
            | '+' | '-' ->
                let sign = if s.[i] = '+' then 1.0 else -1.0 in
                let th, tm, consumed =
                  if i + 3 < n && s.[i + 3] = ':' then
                    (num (i + 1) 2, num (i + 4) 2, 6)
                  else (num (i + 1) 2, num (i + 3) 2, 5)
                in
                if th > 23 || tm > 59 || i + consumed <> n then None
                else
                  Some
                    (base +. fraction
                    -. sign *. float_of_int (th * 3600 + tm * 60))
            | _ -> None
    end
  with _ -> None

let trim s =
  let n = String.length s in
  let i = ref 0 and j = ref (n - 1) in
  while !i < n && (s.[!i] = ' ' || s.[!i] = '\t' || s.[!i] = '\n' || s.[!i] = '\r') do
    incr i
  done;
  while !j >= !i && (s.[!j] = ' ' || s.[!j] = '\t' || s.[!j] = '\n' || s.[!j] = '\r') do
    decr j
  done;
  if !j < !i then "" else String.sub s !i (!j - !i + 1)

let starts_with ~prefix s =
  let lp = String.length prefix in
  String.length s >= lp && String.sub s 0 lp = prefix

let ends_with ~suffix s =
  let ls = String.length suffix and n = String.length s in
  n >= ls && String.sub s (n - ls) ls = suffix

let trim_end_matches c s =
  let n = ref (String.length s) in
  while !n > 0 && s.[!n - 1] = c do
    decr n
  done;
  String.sub s 0 !n

(* ---------- HTTP status Display (http crate StatusCode) ----------
   "401 Unauthorized"; codes without a canonical reason render
   as the bare number. Shared by PAT metadata, OAuth token
   rejection, agent-identity registration and refresh errors,
   which all format `{status}` upstream. *)

let http_status_reason = function
  | 100 -> Some "Continue"
  | 101 -> Some "Switching Protocols"
  | 102 -> Some "Processing"
  | 103 -> Some "Early Hints"
  | 200 -> Some "OK"
  | 201 -> Some "Created"
  | 202 -> Some "Accepted"
  | 203 -> Some "Non-Authoritative Information"
  | 204 -> Some "No Content"
  | 205 -> Some "Reset Content"
  | 206 -> Some "Partial Content"
  | 207 -> Some "Multi-Status"
  | 208 -> Some "Already Reported"
  | 226 -> Some "IM Used"
  | 300 -> Some "Multiple Choices"
  | 301 -> Some "Moved Permanently"
  | 302 -> Some "Found"
  | 303 -> Some "See Other"
  | 304 -> Some "Not Modified"
  | 305 -> Some "Use Proxy"
  | 307 -> Some "Temporary Redirect"
  | 308 -> Some "Permanent Redirect"
  | 400 -> Some "Bad Request"
  | 401 -> Some "Unauthorized"
  | 402 -> Some "Payment Required"
  | 403 -> Some "Forbidden"
  | 404 -> Some "Not Found"
  | 405 -> Some "Method Not Allowed"
  | 406 -> Some "Not Acceptable"
  | 407 -> Some "Proxy Authentication Required"
  | 408 -> Some "Request Timeout"
  | 409 -> Some "Conflict"
  | 410 -> Some "Gone"
  | 411 -> Some "Length Required"
  | 412 -> Some "Precondition Failed"
  | 413 -> Some "Payload Too Large"
  | 414 -> Some "URI Too Long"
  | 415 -> Some "Unsupported Media Type"
  | 416 -> Some "Range Not Satisfiable"
  | 417 -> Some "Expectation Failed"
  | 418 -> Some "I'm a teapot"
  | 421 -> Some "Misdirected Request"
  | 422 -> Some "Unprocessable Entity"
  | 423 -> Some "Locked"
  | 424 -> Some "Failed Dependency"
  | 425 -> Some "Too Early"
  | 426 -> Some "Upgrade Required"
  | 428 -> Some "Precondition Required"
  | 429 -> Some "Too Many Requests"
  | 431 -> Some "Request Header Fields Too Large"
  | 451 -> Some "Unavailable For Legal Reasons"
  | 500 -> Some "Internal Server Error"
  | 501 -> Some "Not Implemented"
  | 502 -> Some "Bad Gateway"
  | 503 -> Some "Service Unavailable"
  | 504 -> Some "Gateway Timeout"
  | 505 -> Some "HTTP Version Not Supported"
  | 506 -> Some "Variant Also Negotiates"
  | 507 -> Some "Insufficient Storage"
  | 508 -> Some "Loop Detected"
  | 510 -> Some "Not Extended"
  | 511 -> Some "Network Authentication Required"
  | _ -> None

(* http::StatusCode Display: "{code} {reason}", with
   "<unknown status code>" when there is no canonical reason. *)
let http_status_display status =
  match http_status_reason status with
  | Some reason -> Printf.sprintf "%d %s" status reason
  | None -> Printf.sprintf "%d <unknown status code>" status

(* ---------- substring helpers (Rust str::contains / replace) ---------- *)

let contains_substring haystack needle =
  let n = String.length haystack and m = String.length needle in
  if m = 0 then true
  else
    let rec go i = i + m <= n && (String.sub haystack i m = needle || go (i + 1)) in
    go 0

(* Rust str::replace: non-overlapping, left to right; an empty
   needle inserts between every char (and both ends). *)
let replace_all text needle replacement =
  if needle = "" then begin
    let buf = Buffer.create (String.length text + 16) in
    Buffer.add_string buf replacement;
    String.iter
      (fun c ->
        Buffer.add_char buf c;
        Buffer.add_string buf replacement)
      text;
    Buffer.contents buf
  end
  else begin
    let n = String.length text and m = String.length needle in
    let buf = Buffer.create n in
    let rec go i =
      if i >= n then ()
      else if i + m <= n && String.sub text i m = needle then begin
        Buffer.add_string buf replacement;
        go (i + m)
      end
      else begin
        Buffer.add_char buf text.[i];
        go (i + 1)
      end
    in
    go 0;
    Buffer.contents buf
  end

(* ---------- UTF-8 char helpers (Rust chars()/from_utf8_lossy) ----------
   New code: ococ has no lossy-UTF8 or char-take helper with
   Rust semantics (checked lib/*.ml); the decoder below follows
   the Unicode substitution policy Rust uses (maximal subpart
   of an ill-formed sequence becomes one U+FFFD). *)

(* Decode one scalar at [i]; returns (codepoint, byte length),
   or (None, consumed) for an ill-formed maximal subpart. *)
let utf8_decode_at s i =
  let n = String.length s in
  let byte j = if j < n then Char.code s.[j] else -1 in
  let cont j lo hi =
    let b = byte j in
    b >= lo && b <= hi
  in
  let b0 = byte i in
  if b0 < 0x80 then (Some b0, 1)
  else if b0 >= 0xc2 && b0 <= 0xdf then
    if cont (i + 1) 0x80 0xbf then
      (Some (((b0 land 0x1f) lsl 6) lor (byte (i + 1) land 0x3f)), 2)
    else (None, 1)
  else if b0 >= 0xe0 && b0 <= 0xef then begin
    let lo, hi = if b0 = 0xe0 then (0xa0, 0xbf) else if b0 = 0xed then (0x80, 0x9f) else (0x80, 0xbf) in
    if not (cont (i + 1) lo hi) then (None, 1)
    else if not (cont (i + 2) 0x80 0xbf) then (None, 2)
    else
      ( Some
          (((b0 land 0x0f) lsl 12)
           lor ((byte (i + 1) land 0x3f) lsl 6)
           lor (byte (i + 2) land 0x3f)),
        3 )
  end
  else if b0 >= 0xf0 && b0 <= 0xf4 then begin
    let lo, hi = if b0 = 0xf0 then (0x90, 0xbf) else if b0 = 0xf4 then (0x80, 0x8f) else (0x80, 0xbf) in
    if not (cont (i + 1) lo hi) then (None, 1)
    else if not (cont (i + 2) 0x80 0xbf) then (None, 2)
    else if not (cont (i + 3) 0x80 0xbf) then (None, 3)
    else
      ( Some
          (((b0 land 0x07) lsl 18)
           lor ((byte (i + 1) land 0x3f) lsl 12)
           lor ((byte (i + 2) land 0x3f) lsl 6)
           lor (byte (i + 3) land 0x3f)),
        4 )
  end
  else (None, 1)

let utf8_encode_into buf cp =
  if cp < 0x80 then Buffer.add_char buf (Char.chr cp)
  else if cp < 0x800 then begin
    Buffer.add_char buf (Char.chr (0xc0 lor (cp lsr 6)));
    Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3f)))
  end
  else if cp < 0x10000 then begin
    Buffer.add_char buf (Char.chr (0xe0 lor (cp lsr 12)));
    Buffer.add_char buf (Char.chr (0x80 lor ((cp lsr 6) land 0x3f)));
    Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3f)))
  end
  else begin
    Buffer.add_char buf (Char.chr (0xf0 lor (cp lsr 18)));
    Buffer.add_char buf (Char.chr (0x80 lor ((cp lsr 12) land 0x3f)));
    Buffer.add_char buf (Char.chr (0x80 lor ((cp lsr 6) land 0x3f)));
    Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3f)))
  end

(* String::from_utf8_lossy *)
let utf8_lossy s =
  let buf = Buffer.create (String.length s) in
  let n = String.length s in
  let rec go i =
    if i < n then begin
      match utf8_decode_at s i with
      | Some cp, len ->
          utf8_encode_into buf cp;
          go (i + len)
      | None, len ->
          Buffer.add_string buf "\xef\xbf\xbd";
          go (i + len)
    end
  in
  go 0;
  Buffer.contents buf

let utf8_is_valid s = utf8_lossy s = s

(* chars().take(n).collect(): ill-formed bytes count as one
   replacement char each maximal subpart, matching lossy input
   upstream (bodies are already Strings there). *)
let utf8_take_chars n s =
  let buf = Buffer.create (min (String.length s) (4 * n)) in
  let len = String.length s in
  let rec go i taken =
    if i < len && taken < n then begin
      match utf8_decode_at s i with
      | Some cp, used ->
          utf8_encode_into buf cp;
          go (i + used) (taken + 1)
      | None, used ->
          Buffer.add_string buf "\xef\xbf\xbd";
          go (i + used) (taken + 1)
    end
  in
  go 0 0;
  Buffer.contents buf

let utf8_char_count s =
  let n = String.length s in
  let rec go i acc =
    if i >= n then acc
    else
      let _, used = utf8_decode_at s i in
      go (i + used) (acc + 1)
  in
  go 0 0

(* ---------- SHA-1 + UUIDv5 ----------
   SHA-1 mechanism搬自 ococ lib/machine_link.ml (RFC 6455
   accept key); provider cannot link the ococ main library, so
   the engine is copied unchanged in shape. UUIDv5 is needed
   for thread-context-ids request_ids.id_by_content. *)

let sha1 text =
  let h = [| 0x67452301l; 0xefcdab89l; 0x98badcfel; 0x10325476l; 0xc3d2e1f0l |] in
  let length = String.length text in
  let padded_length = ((length + 9 + 63) / 64) * 64 in
  let padded = Bytes.make padded_length '\000' in
  Bytes.blit_string text 0 padded 0 length;
  Bytes.set padded length '\128';
  let bit_length = Int64.mul (Int64.of_int length) 8L in
  for i = 0 to 7 do
    Bytes.set padded (padded_length - 1 - i)
      (Char.chr
         (Int64.to_int
            (Int64.logand (Int64.shift_right_logical bit_length (i * 8)) 0xffL)))
  done;
  let rotl x n =
    Int32.logor (Int32.shift_left x n) (Int32.shift_right_logical x (32 - n))
  in
  let w = Array.make 80 0l in
  for block = 0 to padded_length / 64 - 1 do
    for i = 0 to 15 do
      let o = (block * 64) + (i * 4) in
      w.(i) <-
        Int32.logor
          (Int32.shift_left (Int32.of_int (Char.code (Bytes.get padded o))) 24)
          (Int32.logor
             (Int32.shift_left (Int32.of_int (Char.code (Bytes.get padded (o + 1)))) 16)
             (Int32.logor
                (Int32.shift_left (Int32.of_int (Char.code (Bytes.get padded (o + 2)))) 8)
                (Int32.of_int (Char.code (Bytes.get padded (o + 3))))))
    done;
    for i = 16 to 79 do
      w.(i) <-
        rotl
          (Int32.logxor w.(i - 3)
             (Int32.logxor w.(i - 8) (Int32.logxor w.(i - 14) w.(i - 16))))
          1
    done;
    let a = ref h.(0) and b = ref h.(1) and c = ref h.(2) in
    let d = ref h.(3) and e = ref h.(4) in
    for i = 0 to 79 do
      let f, k =
        if i < 20 then
          ( Int32.logor (Int32.logand !b !c) (Int32.logand (Int32.lognot !b) !d),
            0x5a827999l )
        else if i < 40 then
          (Int32.logxor !b (Int32.logxor !c !d), 0x6ed9eba1l)
        else if i < 60 then
          ( Int32.logor (Int32.logand !b !c)
              (Int32.logor (Int32.logand !b !d) (Int32.logand !c !d)),
            0x8f1bbcdcl )
        else (Int32.logxor !b (Int32.logxor !c !d), 0xca62c1d6l)
      in
      let tmp =
        Int32.add (rotl !a 5) (Int32.add f (Int32.add !e (Int32.add k w.(i))))
      in
      e := !d;
      d := !c;
      c := rotl !b 30;
      b := !a;
      a := tmp
    done;
    h.(0) <- Int32.add h.(0) !a;
    h.(1) <- Int32.add h.(1) !b;
    h.(2) <- Int32.add h.(2) !c;
    h.(3) <- Int32.add h.(3) !d;
    h.(4) <- Int32.add h.(4) !e
  done;
  let out = Bytes.create 20 in
  Array.iteri
    (fun i word ->
      for j = 0 to 3 do
        Bytes.set out ((i * 4) + j)
          (Char.chr
             (Int32.to_int
                (Int32.logand (Int32.shift_right_logical word (24 - (8 * j))) 0xffl)))
      done)
    h;
  Bytes.to_string out

(* Uuid::NAMESPACE_OID bytes *)
let uuid_namespace_oid =
  "\x6b\xa7\xb8\x12\x9d\xad\x11\xd1\x80\xb4\x00\xc0\x4f\xd4\x30\xc8"

let uuid_of_bytes bytes =
  let hex = Buffer.create 36 in
  String.iteri
    (fun i c ->
      if i = 4 || i = 6 || i = 8 || i = 10 then Buffer.add_char hex '-';
      Buffer.add_string hex (Printf.sprintf "%02x" (Char.code c)))
    bytes;
  Buffer.contents hex

(* Uuid::new_v5(namespace, name) *)
let uuid_v5 ~namespace name =
  let digest = sha1 (namespace ^ name) in
  let bytes = Bytes.of_string (String.sub digest 0 16) in
  Bytes.set bytes 6
    (Char.chr ((Char.code (Bytes.get bytes 6) land 0x0f) lor 0x50));
  Bytes.set bytes 8
    (Char.chr ((Char.code (Bytes.get bytes 8) land 0x3f) lor 0x80));
  uuid_of_bytes (Bytes.to_string bytes)

(* Uuid::now_v7: 48-bit unix-ms timestamp, version 7,
   variant 10, remaining bits random. Thread/context-window
   ids upstream are v7; a plain random uuid is visibly
   off-shape in turn metadata. *)
let uuid_v7 () =
  let ms = Int64.of_float (Unix.gettimeofday () *. 1000.0) in
  let bytes = Bytes.of_string (random_bytes 16) in
  for i = 0 to 5 do
    Bytes.set bytes i
      (Char.chr
         (Int64.to_int
            (Int64.logand
               (Int64.shift_right_logical ms (8 * (5 - i)))
               0xffL)))
  done;
  Bytes.set bytes 6
    (Char.chr ((Char.code (Bytes.get bytes 6) land 0x0f) lor 0x70));
  Bytes.set bytes 8
    (Char.chr ((Char.code (Bytes.get bytes 8) land 0x3f) lor 0x80));
  uuid_of_bytes (Bytes.to_string bytes)

let uuid_parse_bytes uuid =
  let hex = replace_all uuid "-" "" in
  if String.length hex <> 32 then None
  else
    let out = Bytes.create 16 in
    let rec go i =
      if i = 16 then Some (Bytes.to_string out)
      else
        match int_of_string_opt ("0x" ^ String.sub hex (2 * i) 2) with
        | Some v ->
            Bytes.set out i (Char.chr v);
            go (i + 1)
        | None -> None
    in
    go 0

(* ---------- OAuth diagnostics (login/src/oauth/diagnostics.rs) ----------
   New code: ococ redaction (lib/cli.ml) is argv-shaped, not
   URL-shaped; no reusable equivalent. *)

let sensitive_url_query_keys =
  [
    "access_token";
    "api_key";
    "client_secret";
    "code";
    "code_verifier";
    "id_token";
    "key";
    "refresh_token";
    "requested_token";
    "state";
    "subject_token";
    "token";
  ]

let redacted_url_value = "<redacted>"

let redact_sensitive_query_value key value =
  if
    List.exists
      (fun candidate ->
        String.lowercase_ascii candidate = String.lowercase_ascii key)
      sensitive_url_query_keys
  then redacted_url_value
  else value

(* sanitize_url_for_logging: url::Url::parse, strip username/
   password/fragment, redact sensitive query values and
   re-serialize query pairs form-urlencoded; unparseable input
   is "<invalid-url>". Special schemes (http/https/ws/wss/ftp)
   require an authority; host is lowercased, a default port is
   dropped and an empty path becomes "/", as url crate does. *)
let sanitize_url_for_logging url =
  let invalid = "<invalid-url>" in
  let has_bad_char =
    String.exists (fun c -> Char.code c <= 0x20 || Char.code c = 0x7f) url
  in
  match String.index_opt url ':' with
  | _ when has_bad_char -> invalid
  | None -> invalid
  | Some colon ->
      let scheme = String.sub url 0 colon in
      let scheme_ok =
        String.length scheme > 0
        && scheme.[0] >= 'a' && scheme.[0] <= 'z'
           || (String.length scheme > 0 && scheme.[0] >= 'A' && scheme.[0] <= 'Z')
      in
      let scheme_chars_ok =
        String.for_all
          (fun c ->
            (c >= 'a' && c <= 'z')
            || (c >= 'A' && c <= 'Z')
            || (c >= '0' && c <= '9')
            || c = '+' || c = '-' || c = '.')
          scheme
      in
      if not (scheme_ok && scheme_chars_ok) then invalid
      else
        let scheme = String.lowercase_ascii scheme in
        let rest = String.sub url (colon + 1) (String.length url - colon - 1) in
        let special =
          List.mem scheme [ "http"; "https"; "ws"; "wss"; "ftp"; "file" ]
        in
        let authority, after_authority =
          if starts_with ~prefix:"//" rest then
            let body = String.sub rest 2 (String.length rest - 2) in
            let stop =
              let rec find i =
                if i >= String.length body then String.length body
                else if
                  body.[i] = '/' || body.[i] = '?' || body.[i] = '#'
                then i
                else find (i + 1)
              in
              find 0
            in
            ( Some (String.sub body 0 stop),
              String.sub body stop (String.length body - stop) )
          else (None, rest)
        in
        if special && scheme <> "file" && authority = None then invalid
        else
          let authority =
            match authority with
            | None -> None
            | Some auth ->
                (* strip userinfo *)
                let auth =
                  match String.rindex_opt auth '@' with
                  | Some at ->
                      String.sub auth (at + 1) (String.length auth - at - 1)
                  | None -> auth
                in
                if auth = "" && scheme <> "file" then None
                else
                  (* lowercase host, drop default port *)
                  let host, port =
                    if starts_with ~prefix:"[" auth then
                      match String.index_opt auth ']' with
                      | Some close ->
                          let host = String.sub auth 0 (close + 1) in
                          let tail =
                            String.sub auth (close + 1)
                              (String.length auth - close - 1)
                          in
                          if starts_with ~prefix:":" tail then
                            ( host,
                              Some
                                (String.sub tail 1 (String.length tail - 1)) )
                          else (host, None)
                      | None -> (auth, None)
                    else
                      match String.rindex_opt auth ':' with
                      | Some c ->
                          ( String.sub auth 0 c,
                            Some
                              (String.sub auth (c + 1)
                                 (String.length auth - c - 1)) )
                      | None -> (auth, None)
                  in
                  let default_port =
                    match scheme with
                    | "http" | "ws" -> Some "80"
                    | "https" | "wss" -> Some "443"
                    | "ftp" -> Some "21"
                    | _ -> None
                  in
                  let port =
                    match port with
                    | Some p when Some p = default_port -> None
                    | other -> other
                  in
                  Some
                    (String.lowercase_ascii host
                    ^ match port with Some p -> ":" ^ p | None -> "")
          in
          if special && scheme <> "file" && authority = None then invalid
          else
            (* split path / query / fragment; fragment dropped *)
            let no_fragment =
              match String.index_opt after_authority '#' with
              | Some i -> String.sub after_authority 0 i
              | None -> after_authority
            in
            let path, query =
              match String.index_opt no_fragment '?' with
              | Some i ->
                  ( String.sub no_fragment 0 i,
                    Some
                      (String.sub no_fragment (i + 1)
                         (String.length no_fragment - i - 1)) )
              | None -> (no_fragment, None)
            in
            let path =
              if special && path = "" then "/" else path
            in
            let query =
              match query with
              | None -> ""
              | Some q ->
                  let pairs = decode_query q in
                  if pairs = [] then ""
                  else
                    "?"
                    ^ encode_query
                        (List.map
                           (fun (k, v) -> (k, redact_sensitive_query_value k v))
                           pairs)
            in
            scheme ^ ":"
            ^ (match authority with Some a -> "//" ^ a | None -> "")
            ^ path ^ query

(* redact_request_secrets: for each non-empty secret, replace
   form-encoded, then JSON-escaped (serde_json::to_string
   inner), then plain occurrences with [REDACTED]. *)
let redact_request_secrets text secrets =
  List.fold_left
    (fun redacted secret ->
      if secret = "" then redacted
      else
        let redacted =
          replace_all redacted (percent_encode secret) "[REDACTED]"
        in
        (* JSON-escaped inner form *)
        let buf = Buffer.create (String.length secret) in
        String.iter
          (fun c ->
            match c with
            | '"' -> Buffer.add_string buf "\\\""
            | '\\' -> Buffer.add_string buf "\\\\"
            | '\n' -> Buffer.add_string buf "\\n"
            | '\r' -> Buffer.add_string buf "\\r"
            | '\t' -> Buffer.add_string buf "\\t"
            | '\b' -> Buffer.add_string buf "\\b"
            | '\012' -> Buffer.add_string buf "\\f"
            | c when Char.code c < 0x20 ->
                Buffer.add_string buf (Printf.sprintf "\\u%04x" (Char.code c))
            | c -> Buffer.add_char buf c)
          secret;
        let redacted = replace_all redacted (Buffer.contents buf) "[REDACTED]" in
        replace_all redacted secret "[REDACTED]")
    text secrets
