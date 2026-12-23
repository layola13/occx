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
  | '-' | '+' -> 62
  | '_' | '/' -> 63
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
  (* accepts YYYY-MM-DDTHH:MM:SS(.frac)?(Z|+HH:MM|-HH:MM) *)
  try
    let n = String.length s in
    if n < 20 then None
    else begin
      let num off len = int_of_string (String.sub s off len) in
      let y = num 0 4 and mo = num 5 2 and d = num 8 2 in
      let hh = num 11 2 and mi = num 14 2 and ss = num 17 2 in
      let base =
        float_of_int (days_from_civil y mo d * 86400 + hh * 3600 + mi * 60 + ss)
      in
      let rec tz i =
        if i >= n then None
        else
          match s.[i] with
          | 'Z' | 'z' -> Some base
          | '+' | '-' ->
              let sign = if s.[i] = '+' then 1.0 else -1.0 in
              let th = num (i + 1) 2 in
              let tm =
                if i + 3 < n && s.[i + 3] = ':' then num (i + 4) 2
                else num (i + 3) 2
              in
              Some (base -. sign *. float_of_int (th * 3600 + tm * 60))
          | '.' -> tz (i + 1)
          | '0' .. '9' -> tz (i + 1)
          | _ -> None
      in
      tz 19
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
