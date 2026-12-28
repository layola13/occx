(* Minimal JSON value + parser/printer for the occx protocol layer.
   Upstream equivalent: serde_json::Value (codex-rs, used throughout
   protocol/rollout/history crates).
   Reuse note: value shape follows ococ lib/json.ml (read-only reference):
   numbers keep their source text so printing round-trips exactly, which
   matches upstream's serde_json arbitrary_precision concern in
   rollout/src/lib.rs decode_rollout_line. Self-contained on purpose:
   no dune dependency on the ococ main library (first pass). *)

type t =
  | Null
  | Bool of bool
  | Number of string
  | String of string
  | Array of t list
  | Object of (string * t) list

exception Parse_error of string

let error msg = raise (Parse_error msg)

(* Rust str::trim: Unicode Pattern_White_Space (U+0009-U+000D,
   U+0020, U+0085, U+00A0, U+1680, U+2000-U+200A, U+2028,
   U+2029, U+202F, U+205F, U+3000). Carried from
   Codex_turn_metadata_records (fix round 1) so early modules
   (models/items/event payloads) share the exact semantics;
   OCaml String.trim is ASCII-only and diverges on NBSP etc. *)
let pattern_white_space_at s i =
  let n = String.length s in
  let byte j = if j < n then Char.code s.[j] else -1 in
  match byte i with
  | 0x09 | 0x0A | 0x0B | 0x0C | 0x0D | 0x20 -> Some 1
  | 0xC2 when byte (i + 1) = 0x85 || byte (i + 1) = 0xA0 -> Some 2
  | 0xE1 when byte (i + 1) = 0x9A && byte (i + 2) = 0x80 -> Some 3
  | 0xE2
    when byte (i + 1) = 0x80
         && ((byte (i + 2) >= 0x80 && byte (i + 2) <= 0x8A)
             || byte (i + 2) = 0xA8 || byte (i + 2) = 0xA9
             || byte (i + 2) = 0xAF) ->
      Some 3
  | 0xE2 when byte (i + 1) = 0x81 && byte (i + 2) = 0x9F -> Some 3
  | 0xE3 when byte (i + 1) = 0x80 && byte (i + 2) = 0x80 -> Some 3
  | _ -> None

let rust_trim_start s =
  let n = String.length s in
  let i = ref 0 in
  let rec loop () =
    if !i < n then
      match pattern_white_space_at s !i with
      | Some len -> i := !i + len; loop ()
      | None -> ()
  in
  loop ();
  String.sub s !i (n - !i)

let rust_trim_end s =
  let rec last_start i =
    if i <= 0 then 0
    else if Char.code s.[i] land 0xC0 = 0x80 then last_start (i - 1)
    else i
  in
  let j = ref (String.length s) in
  let rec loop () =
    if !j > 0 then
      let start = last_start (!j - 1) in
      match pattern_white_space_at s start with
      | Some len when start + len = !j -> j := start; loop ()
      | _ -> ()
  in
  loop ();
  String.sub s 0 !j

let rust_trim s = rust_trim_end (rust_trim_start s)

(* Rust String::from_utf8_lossy: valid UTF-8 passes through;
   each invalid sequence is replaced by one U+FFFD per
   maximal subpart (Unicode substitution policy): a
   truncated-but-otherwise-valid prefix collapses to a
   single replacement, a byte that cannot start/continue a
   sequence is replaced alone. Second-byte ranges reject
   overlong forms (C0/C1, E0 80-9F, F0 80-8F), surrogates
   (ED A0-BF) and values above U+10FFFF (F4 90-BF, F5-FF).
   Fix round 3: replaces the per-byte/pass-through models
   in path_uri, event mapping and exec_output. *)
let utf8_lossy bytes =
  let n = String.length bytes in
  let byte i = if i < n then Char.code bytes.[i] else -1 in
  let cont i = byte i >= 0x80 && byte i <= 0xBF in
  let buf = Buffer.create n in
  let replacement = "\xEF\xBF\xBD" in
  let rec go i =
    if i < n then begin
      let b0 = byte i in
      if b0 < 0x80 then begin
        Buffer.add_char buf bytes.[i];
        go (i + 1)
      end
      else
        (* (sequence length, second-byte lo, second-byte hi) *)
        let shape =
          if b0 >= 0xC2 && b0 <= 0xDF then Some (2, 0x80, 0xBF)
          else if b0 = 0xE0 then Some (3, 0xA0, 0xBF)
          else if b0 >= 0xE1 && b0 <= 0xEC then Some (3, 0x80, 0xBF)
          else if b0 = 0xED then Some (3, 0x80, 0x9F)
          else if b0 = 0xEE || b0 = 0xEF then Some (3, 0x80, 0xBF)
          else if b0 = 0xF0 then Some (4, 0x90, 0xBF)
          else if b0 >= 0xF1 && b0 <= 0xF3 then Some (4, 0x80, 0xBF)
          else if b0 = 0xF4 then Some (4, 0x80, 0x8F)
          else None
        in
        match shape with
        | None ->
            Buffer.add_string buf replacement;
            go (i + 1)
        | Some (len, lo, hi) ->
            let b1 = byte (i + 1) in
            if b1 < lo || b1 > hi then begin
              Buffer.add_string buf replacement;
              go (i + 1)
            end
            else if len = 2 then begin
              Buffer.add_string buf (String.sub bytes i 2);
              go (i + 2)
            end
            else if not (cont (i + 2)) then begin
              (* valid 2-byte prefix, then truncation/break *)
              Buffer.add_string buf replacement;
              go (i + 2)
            end
            else if len = 3 then begin
              Buffer.add_string buf (String.sub bytes i 3);
              go (i + 3)
            end
            else if not (cont (i + 3)) then begin
              Buffer.add_string buf replacement;
              go (i + 3)
            end
            else begin
              Buffer.add_string buf (String.sub bytes i 4);
              go (i + 4)
            end
    end
  in
  go 0;
  Buffer.contents buf

(* ---------- accessors ---------- *)

let find key = function
  | Object fields ->
      List.find_map (fun (k, v) -> if String.equal k key then Some v else None) fields
  | _ -> None

let as_string = function String s -> Some s | _ -> None
let as_bool = function Bool b -> Some b | _ -> None
let as_array = function Array xs -> Some xs | _ -> None
let as_object = function Object fs -> Some fs | _ -> None

let as_int64 = function
  | Number n -> ( try Some (Int64.of_string n) with _ -> None)
  | _ -> None

let as_int j = match as_int64 j with Some i -> Some (Int64.to_int i) | None -> None

let as_float = function
  | Number n -> ( try Some (float_of_string n) with _ -> None)
  | _ -> None

let string_exn ctx = function
  | String s -> s
  | _ -> error (Printf.sprintf "%s: expected string" ctx)

let field ctx obj key =
  match find key obj with
  | Some v -> v
  | None -> error (Printf.sprintf "%s: missing field `%s`" ctx key)

let req_string ctx obj key = string_exn (ctx ^ "." ^ key) (field ctx obj key)

let opt_string obj key =
  match find key obj with None | Some Null -> None | Some (String s) -> Some s | Some _ -> None

let opt_bool obj key =
  match find key obj with None | Some Null -> None | Some (Bool b) -> Some b | Some _ -> None

let bool_or obj key default =
  match find key obj with Some (Bool b) -> b | _ -> default

let opt_int64 obj key =
  match find key obj with None | Some Null -> None | Some v -> as_int64 v

let int64_or obj key default =
  match opt_int64 obj key with Some i -> i | None -> default

let opt_array obj key =
  match find key obj with None | Some Null -> None | Some (Array xs) -> Some xs | Some _ -> None

let array_or obj key = match opt_array obj key with Some xs -> xs | None -> []

let string_list obj key =
  List.filter_map as_string (array_or obj key)

(* ---------- constructors / object building ---------- *)

let str s = String s
let bool b = Bool b
let int i = Number (string_of_int i)
let int64 i = Number (Int64.to_string i)

(* Ryu pretty rendering (serde_json f64): shortest digits
   that round-trip; plain decimal when the scientific
   exponent e satisfies -4 <= e < 16 (integral plain forms
   get ".0"), otherwise scientific "d[.ddd]e<e>" with no
   plus sign or leading zeros. Fix round 5 replaced %g
   (e+21 / 1e-07 shapes serde_json never produces) with a
   printf precision search; fix round 11 (#18) replaces
   that search with Ryu's own accept-interval digit
   generation, copy-style reused from
   Codex_ryu_table_cover_trainer.ryu_digits_of_m2_e2
   (this base module cannot depend on it): the printf
   search picks the closest shortest candidate and fails
   to the next precision when the interval is asymmetric,
   Ryu picks the in-interval candidate, ties to even. *)
type ryu_bignum = int array

let ryu_bn_zero : ryu_bignum = [||]
let ryu_bn_is_zero a = Array.length a = 0

let ryu_bn_normalize a =
  let n = ref (Array.length a) in
  while !n > 0 && a.(!n - 1) = 0 do
    decr n
  done;
  if !n = Array.length a then a else Array.sub a 0 !n

let ryu_bn_of_int64 v =
  if v = 0L then ryu_bn_zero
  else
    let limbs = ref [] in
    let x = ref v in
    while !x <> 0L do
      limbs :=
        Int64.to_int (Int64.logand !x 0x3FFFFFFFL) :: !limbs;
      x := Int64.shift_right_logical !x 30
    done;
    Array.of_list (List.rev !limbs)

let ryu_bn_compare a b =
  let la = Array.length a and lb = Array.length b in
  if la <> lb then compare la lb
  else begin
    let result = ref 0 in
    let i = ref (la - 1) in
    while !i >= 0 && !result = 0 do
      if a.(!i) <> b.(!i) then result := compare a.(!i) b.(!i);
      decr i
    done;
    !result
  end

let ryu_bn_mul_small a m =
  if m = 0 || ryu_bn_is_zero a then ryu_bn_zero
  else if m = 1 then a
  else begin
    let out = Array.make (Array.length a + 2) 0 in
    let carry = ref 0L in
    for i = 0 to Array.length a - 1 do
      let cur =
        Int64.add
          (Int64.mul (Int64.of_int a.(i)) (Int64.of_int m))
          !carry
      in
      out.(i) <- Int64.to_int (Int64.logand cur 0x3FFFFFFFL);
      carry := Int64.shift_right_logical cur 30
    done;
    let i = ref (Array.length a) in
    while !carry <> 0L do
      out.(!i) <- Int64.to_int (Int64.logand !carry 0x3FFFFFFFL);
      carry := Int64.shift_right_logical !carry 30;
      incr i
    done;
    ryu_bn_normalize out
  end

let ryu_bn_shift_left a bits =
  if ryu_bn_is_zero a || bits = 0 then a
  else
    let limb_shift = bits / 30 and bit_shift = bits mod 30 in
    let shifted =
      if bit_shift = 0 then a
      else ryu_bn_mul_small a (1 lsl bit_shift)
    in
    if limb_shift = 0 then shifted
    else Array.append (Array.make limb_shift 0) shifted

let ryu_bn_sub a b =
  let out = Array.make (Array.length a) 0 in
  let borrow = ref 0 in
  for i = 0 to Array.length a - 1 do
    let bi = if i < Array.length b then b.(i) else 0 in
    let cur = a.(i) - bi - !borrow in
    if cur < 0 then begin
      out.(i) <- cur + (1 lsl 30);
      borrow := 1
    end
    else begin
      out.(i) <- cur;
      borrow := 0
    end
  done;
  ryu_bn_normalize out

let ryu_digits_f64 f =
  let bits = Int64.bits_of_float f in
  let exponent_field =
    Int64.to_int
      (Int64.logand (Int64.shift_right_logical bits 52) 0x7FFL)
  in
  let mantissa = Int64.logand bits 0xFFFFFFFFFFFFFL in
  let m2, e2, lower_closer =
    if exponent_field = 0 then
      (mantissa, 1 - 1023 - 52, false)
    else
      ( Int64.add mantissa 0x10000000000000L,
        exponent_field - 1023 - 52,
        mantissa = 0L && exponent_field > 1 )
  in
  let even = Int64.logand m2 1L = 0L in
  let mv = Int64.mul 4L m2 in
  let mm = Int64.sub mv (if lower_closer then 1L else 2L) in
  let mp = Int64.add mv 2L in
  let shift = e2 - 2 in
  let num_lo, num_v, num_hi, den =
    if shift >= 0 then
      ( ryu_bn_shift_left (ryu_bn_of_int64 mm) shift,
        ryu_bn_shift_left (ryu_bn_of_int64 mv) shift,
        ryu_bn_shift_left (ryu_bn_of_int64 mp) shift,
        ryu_bn_of_int64 1L )
    else
      ( ryu_bn_of_int64 mm,
        ryu_bn_of_int64 mv,
        ryu_bn_of_int64 mp,
        ryu_bn_shift_left (ryu_bn_of_int64 1L) (-shift) )
  in
  let num_lo = ref num_lo and num_v = ref num_v
  and num_hi = ref num_hi and den = ref den in
  let exponent = ref 0 in
  while ryu_bn_compare !num_v (ryu_bn_mul_small !den 10) >= 0 do
    den := ryu_bn_mul_small !den 10;
    incr exponent
  done;
  while ryu_bn_compare !num_v !den < 0 do
    num_lo := ryu_bn_mul_small !num_lo 10;
    num_v := ryu_bn_mul_small !num_v 10;
    num_hi := ryu_bn_mul_small !num_hi 10;
    decr exponent
  done;
  let digits = ref [] in
  let finished = ref false in
  let append_digit d =
    if d = 10 then begin
      let rec carry = function
        | [] -> [ 1 ]
        | 9 :: rest -> 0 :: carry rest
        | x :: rest -> (x + 1) :: rest
      in
      match carry (List.rev !digits) with
      | [ 1 ] ->
          digits := [ 1 ];
          incr exponent
      | carried -> digits := List.rev carried
    end
    else digits := !digits @ [ d ]
  in
  let iterations = ref 0 in
  while not !finished && !iterations < 25 do
    incr iterations;
    let d = ref 0 in
    while
      !d < 9
      && ryu_bn_compare !num_v (ryu_bn_mul_small !den (!d + 1)) >= 0
    do
      incr d
    done;
    let d = !d in
    let d_den = ryu_bn_mul_small !den d in
    let d1_den = ryu_bn_mul_small !den (d + 1) in
    let low_ok =
      ryu_bn_compare !num_lo d_den < 0
      || (even && ryu_bn_compare !num_lo d_den = 0)
    in
    let high_ok =
      ryu_bn_compare !num_hi d1_den > 0
      || (even && ryu_bn_compare !num_hi d1_den = 0)
    in
    if low_ok || high_ok then begin
      let chosen =
        if low_ok && high_ok then begin
          let twice_v = ryu_bn_mul_small !num_v 2 in
          let midpoint = ryu_bn_mul_small !den (2 * d + 1) in
          match ryu_bn_compare twice_v midpoint with
          | c when c < 0 -> d
          | c when c > 0 -> d + 1
          | _ -> if d mod 2 = 0 then d else d + 1
        end
        else if low_ok then d
        else d + 1
      in
      append_digit chosen;
      finished := true
    end
    else begin
      append_digit d;
      num_lo := ryu_bn_mul_small (ryu_bn_sub !num_lo d_den) 10;
      num_v := ryu_bn_mul_small (ryu_bn_sub !num_v d_den) 10;
      num_hi := ryu_bn_mul_small (ryu_bn_sub !num_hi d_den) 10
    end
  done;
  let rec strip ds =
    match List.rev ds with
    | 0 :: rest when rest <> [] -> strip (List.rev rest)
    | _ -> ds
  in
  ( String.concat "" (List.map string_of_int (strip !digits)),
    !exponent )

let float f =
  if Float.is_nan f || Float.is_infinite f then Null
  else if f = 0.0 then
    Number (if copysign 1.0 f < 0.0 then "-0.0" else "0.0")
  else
    let digits, exponent = ryu_digits_f64 (abs_float f) in
    let k = String.length digits in
    let sign = if f < 0.0 then "-" else "" in
    let text =
      if exponent >= -4 && exponent < 16 then
        if exponent >= k - 1 then
          sign ^ digits
          ^ String.make (exponent - (k - 1)) '0'
          ^ ".0"
        else if exponent >= 0 then
          sign
          ^ String.sub digits 0 (exponent + 1)
          ^ "."
          ^ String.sub digits (exponent + 1) (k - exponent - 1)
        else sign ^ "0." ^ String.make (-exponent - 1) '0' ^ digits
      else
        sign
        ^ String.sub digits 0 1
        ^ (if k > 1 then "." ^ String.sub digits 1 (k - 1) else "")
        ^ "e" ^ string_of_int exponent
    in
    Number text

let opt f = function None -> None | Some v -> Some (f v)

(* Build an object from (key, value option) pairs, dropping Nones.
   Mirrors serde skip_serializing_if = "Option::is_none". *)
let obj fields =
  Object
    (List.filter_map
       (fun (k, v) -> match v with Some v -> Some (k, v) | None -> None)
       fields)

let some v = Some v

(* ---------- printer (serde_json::to_string shape: compact) ---------- *)

let escape_into buf s =
  Buffer.add_char buf '"';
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
    s;
  Buffer.add_char buf '"'

let rec print_into buf = function
  | Null -> Buffer.add_string buf "null"
  | Bool b -> Buffer.add_string buf (if b then "true" else "false")
  | Number n -> Buffer.add_string buf n
  | String s -> escape_into buf s
  | Array xs ->
      Buffer.add_char buf '[';
      List.iteri
        (fun i x ->
          if i > 0 then Buffer.add_char buf ',';
          print_into buf x)
        xs;
      Buffer.add_char buf ']'
  | Object fields ->
      Buffer.add_char buf '{';
      List.iteri
        (fun i (k, v) ->
          if i > 0 then Buffer.add_char buf ',';
          escape_into buf k;
          Buffer.add_char buf ':';
          print_into buf v)
        fields;
      Buffer.add_char buf '}'

let to_string j =
  let buf = Buffer.create 256 in
  print_into buf j;
  Buffer.contents buf

(* ---------- parser (serde_json 1.0.157 exact) ----------

   Fix round 13 (#19/#71): grammar and error wording/positions
   are serde_json's, verified against the oracle binary
   (exec --output-schema invalid-JSON surface, pass 13):
   "expected value", "key must be a string", "expected `:`",
   "expected `,` or `}`/`]`", "trailing comma", "trailing
   characters", "expected ident", "invalid number", "invalid
   escape", "control character (\\u0000-\\u001F) found while
   parsing a string", "lone leading surrogate in hex escape",
   "unexpected end of hex escape", "EOF while parsing a
   value/an object/a list/a string", "recursion limit
   exceeded" (128th nested container), each suffixed
   " at line L column C" (byte columns; peek errors point at
   the offending byte, EOF errors one past the last byte,
   consumed errors at the consumed index). Numbers keep
   source text (arbitrary_precision is enabled in the codex
   build: 1e999 and -0 are valid and preserved). Duplicate
   object keys are retained in order: serde derive decoders
   must see them to raise duplicate-field; Value-typed
   consumers dedup last-wins at first position
   (preserve_order/IndexMap), see the strict parser in
   Codex_export_goldens_number_rendering. *)

type parser = { src : string; mutable pos : int }

let peek p = if p.pos < String.length p.src then Some p.src.[p.pos] else None

let skip_ws p =
  while
    p.pos < String.length p.src
    &&
    match p.src.[p.pos] with ' ' | '\t' | '\n' | '\r' -> true | _ -> false
  do
    p.pos <- p.pos + 1
  done

(* serde_json Position::from_source: line = newlines before
   the effective index + 1, column = effective index - line
   start. Peek errors use index+1 (offending byte column),
   EOF/consumed errors use the index itself. *)
let parse_error_at p message effective_index =
  let n = String.length p.src in
  let index = max 0 (min effective_index n) in
  let line = ref 1 in
  let line_start = ref 0 in
  for i = 0 to index - 1 do
    if p.src.[i] = '\n' then begin
      incr line;
      line_start := i + 1
    end
  done;
  error
    (Printf.sprintf "%s at line %d column %d" message !line
       (index - !line_start))

let peek_error p message = parse_error_at p message (p.pos + 1)
let consumed_error p message = parse_error_at p message p.pos

let utf8_encode buf cp =
  if cp < 0x80 then Buffer.add_char buf (Char.chr cp)
  else if cp < 0x800 then begin
    Buffer.add_char buf (Char.chr (0xC0 lor (cp lsr 6)));
    Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3F)))
  end
  else if cp < 0x10000 then begin
    Buffer.add_char buf (Char.chr (0xE0 lor (cp lsr 12)));
    Buffer.add_char buf (Char.chr (0x80 lor ((cp lsr 6) land 0x3F)));
    Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3F)))
  end
  else begin
    Buffer.add_char buf (Char.chr (0xF0 lor (cp lsr 18)));
    Buffer.add_char buf (Char.chr (0x80 lor ((cp lsr 12) land 0x3F)));
    Buffer.add_char buf (Char.chr (0x80 lor ((cp lsr 6) land 0x3F)));
    Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3F)))
  end

(* decode_hex_escape: four chars are consumed even when one
   is not hex (error position is after the fourth); running
   out of input is EOF-while-parsing-a-string. *)
let parse_hex4 p =
  let n = String.length p.src in
  let v = ref 0 in
  let ok = ref true in
  for i = 0 to 3 do
    if p.pos + i >= n then begin
      p.pos <- n;
      consumed_error p "EOF while parsing a string"
    end;
    let c = p.src.[p.pos + i] in
    let d =
      match c with
      | '0' .. '9' -> Char.code c - Char.code '0'
      | 'a' .. 'f' -> Char.code c - Char.code 'a' + 10
      | 'A' .. 'F' -> Char.code c - Char.code 'A' + 10
      | _ ->
          ok := false;
          0
    in
    v := (!v lsl 4) lor d
  done;
  p.pos <- p.pos + 4;
  if not !ok then consumed_error p "invalid escape";
  !v

let parse_string p =
  (* at opening quote *)
  p.pos <- p.pos + 1;
  let buf = Buffer.create 64 in
  let rec loop () =
    match peek p with
    | None -> consumed_error p "EOF while parsing a string"
    | Some '"' -> p.pos <- p.pos + 1
    | Some '\\' -> (
        p.pos <- p.pos + 1;
        match peek p with
        | None -> consumed_error p "EOF while parsing a string"
        | Some e ->
            p.pos <- p.pos + 1;
            (match e with
             | '"' -> Buffer.add_char buf '"'
             | '\\' -> Buffer.add_char buf '\\'
             | '/' -> Buffer.add_char buf '/'
             | 'b' -> Buffer.add_char buf '\b'
             | 'f' -> Buffer.add_char buf '\012'
             | 'n' -> Buffer.add_char buf '\n'
             | 'r' -> Buffer.add_char buf '\r'
             | 't' -> Buffer.add_char buf '\t'
             | 'u' ->
                 let cp = parse_hex4 p in
                 if cp >= 0xD800 && cp <= 0xDBFF then begin
                   (* leading surrogate: \uDC00-\uDFFF must follow *)
                   let n = String.length p.src in
                   if p.pos + 1 < n && p.src.[p.pos] = '\\'
                      && p.src.[p.pos + 1] = 'u'
                   then begin
                     p.pos <- p.pos + 2;
                     let lo = parse_hex4 p in
                     if lo >= 0xDC00 && lo <= 0xDFFF then
                       utf8_encode buf
                         (0x10000 + ((cp - 0xD800) lsl 10)
                          + (lo - 0xDC00))
                     else
                       consumed_error p
                         "lone leading surrogate in hex escape"
                   end
                   else if p.pos >= n then
                     consumed_error p "EOF while parsing a string"
                   else
                     peek_error p "unexpected end of hex escape"
                 end
                 else if cp >= 0xDC00 && cp <= 0xDFFF then
                   consumed_error p
                     "lone leading surrogate in hex escape"
                 else utf8_encode buf cp
             | _ -> consumed_error p "invalid escape");
            loop ())
    | Some c when Char.code c < 0x20 ->
        peek_error p
          "control character (\\u0000-\\u001F) found while parsing \
           a string"
    | Some c ->
        Buffer.add_char buf c;
        p.pos <- p.pos + 1;
        loop ()
  in
  loop ();
  Buffer.contents buf

let parse_number p =
  let start = p.pos in
  let is_digit c = c >= '0' && c <= '9' in
  let digits () =
    let count = ref 0 in
    while p.pos < String.length p.src && is_digit p.src.[p.pos] do
      p.pos <- p.pos + 1;
      incr count
    done;
    !count
  in
  if peek p = Some '-' then p.pos <- p.pos + 1;
  (match peek p with
   | None -> consumed_error p "EOF while parsing a value"
   | Some '0' ->
       p.pos <- p.pos + 1;
       (match peek p with
        | Some c when is_digit c -> peek_error p "invalid number"
        | _ -> ())
   | Some ('1' .. '9') -> ignore (digits ())
   | Some _ -> peek_error p "invalid number");
  (if peek p = Some '.' then begin
     p.pos <- p.pos + 1;
     match peek p with
     | None -> consumed_error p "EOF while parsing a value"
     | Some c when is_digit c -> ignore (digits ())
     | Some _ -> peek_error p "invalid number"
   end);
  (match peek p with
   | Some ('e' | 'E') ->
       p.pos <- p.pos + 1;
       (match peek p with
        | Some ('+' | '-') -> p.pos <- p.pos + 1
        | _ -> ());
       (match peek p with
        | None -> consumed_error p "EOF while parsing a value"
        | Some c when is_digit c -> ignore (digits ())
        | Some _ -> peek_error p "invalid number")
   | _ -> ());
  Number (String.sub p.src start (p.pos - start))

let parse_ident p word value =
  let n = String.length p.src in
  let len = String.length word in
  for i = 0 to len - 1 do
    if p.pos + i >= n then begin
      p.pos <- n;
      consumed_error p "EOF while parsing a value"
    end
    else if p.src.[p.pos + i] <> word.[i] then begin
      p.pos <- p.pos + i + 1;
      consumed_error p "expected ident"
    end
  done;
  p.pos <- p.pos + len;
  value

let rec parse_value depth p =
  skip_ws p;
  match peek p with
  | None -> consumed_error p "EOF while parsing a value"
  | Some '{' ->
      if depth >= 127 then peek_error p "recursion limit exceeded";
      p.pos <- p.pos + 1;
      skip_ws p;
      (match peek p with
       | Some '}' ->
           p.pos <- p.pos + 1;
           Object []
       | None -> consumed_error p "EOF while parsing an object"
       | _ ->
           let rec fields after_comma acc =
             skip_ws p;
             (match peek p with
              | Some '"' -> ()
              | None ->
                  (* after a comma serde expects the next key as
                     a value: EOF while parsing a value *)
                  consumed_error p
                    (if after_comma then
                       "EOF while parsing a value"
                     else "EOF while parsing an object")
              | Some _ -> peek_error p "key must be a string");
             let k = parse_string p in
             skip_ws p;
             (match peek p with
              | Some ':' -> p.pos <- p.pos + 1
              | None ->
                  consumed_error p "EOF while parsing an object"
              | Some _ -> peek_error p "expected `:`");
             let v = parse_value (depth + 1) p in
             skip_ws p;
             match peek p with
             | Some ',' ->
                 p.pos <- p.pos + 1;
                 skip_ws p;
                 (match peek p with
                  | Some '}' -> peek_error p "trailing comma"
                  | _ -> fields true ((k, v) :: acc))
             | Some '}' ->
                 p.pos <- p.pos + 1;
                 Object (List.rev ((k, v) :: acc))
             | None -> consumed_error p "EOF while parsing an object"
             | Some _ -> peek_error p "expected `,` or `}`"
           in
           fields false [])
  | Some '[' ->
      if depth >= 127 then peek_error p "recursion limit exceeded";
      p.pos <- p.pos + 1;
      skip_ws p;
      (match peek p with
       | Some ']' ->
           p.pos <- p.pos + 1;
           Array []
       | None -> consumed_error p "EOF while parsing a list"
       | _ ->
           let rec items acc =
             let v = parse_value (depth + 1) p in
             skip_ws p;
             match peek p with
             | Some ',' ->
                 p.pos <- p.pos + 1;
                 skip_ws p;
                 (match peek p with
                  | Some ']' -> peek_error p "trailing comma"
                  | _ -> items (v :: acc))
             | Some ']' ->
                 p.pos <- p.pos + 1;
                 Array (List.rev (v :: acc))
             | None -> consumed_error p "EOF while parsing a list"
             | Some _ -> peek_error p "expected `,` or `]`"
           in
           items [])
  | Some '"' -> String (parse_string p)
  | Some 't' -> parse_ident p "true" (Bool true)
  | Some 'f' -> parse_ident p "false" (Bool false)
  | Some 'n' -> parse_ident p "null" Null
  | Some ('-' | '0' .. '9') -> parse_number p
  | Some _ -> peek_error p "expected value"

let of_string s =
  let p = { src = s; pos = 0 } in
  let v = parse_value 0 p in
  skip_ws p;
  if p.pos <> String.length s then peek_error p "trailing characters";
  v

let of_string_result s =
  try Ok (of_string s) with Parse_error msg -> Error msg

(* ---------- serde_json::Number (typed, source-text preserving) -------
   Upstream fields typed serde_json::Number (e.g. PersistentCostBudget
   in openai_models.rs) keep the exact source spelling: "1.50e2" prints
   back byte-identical, unlike an f64 round trip. This record is that
   type; construction validates the JSON number grammar so a value can
   never carry non-number text. Reuse: ococ lib/json.ml keeps numbers
   as source text for the same reason (see header); the typed wrapper
   is new because ococ has no Number-typed surface. *)

type json_number = { number_text : string }

let json_number_is_valid s =
  let n = String.length s in
  let digit i = i < n && s.[i] >= '0' && s.[i] <= '9' in
  let i = ref 0 in
  if !i < n && s.[!i] = '-' then incr i;
  let int_ok =
    if digit !i && s.[!i] = '0' then begin
      incr i;
      true
    end
    else if digit !i && s.[!i] <> '0' then begin
      while digit !i do
        incr i
      done;
      true
    end
    else false
  in
  let frac_ok =
    if !i < n && s.[!i] = '.' then begin
      incr i;
      if digit !i then begin
        while digit !i do
          incr i
        done;
        true
      end
      else false
    end
    else true
  in
  let exp_ok =
    if !i < n && (s.[!i] = 'e' || s.[!i] = 'E') then begin
      incr i;
      if !i < n && (s.[!i] = '+' || s.[!i] = '-') then incr i;
      if digit !i then begin
        while digit !i do
          incr i
        done;
        true
      end
      else false
    end
    else true
  in
  int_ok && frac_ok && exp_ok && !i = n

let json_number_of_string s =
  if json_number_is_valid s then Ok { number_text = s }
  else Error (Printf.sprintf "invalid number: %s" s)

let json_number_of_json = function
  | Number n -> json_number_of_string n
  | _ -> Error "expected a JSON number"

let json_number_to_json num = Number num.number_text
let json_number_to_string num = num.number_text

let json_number_of_int64 i = { number_text = Int64.to_string i }
let json_number_of_int i = { number_text = string_of_int i }

(* Number::from_f64: None for NaN/infinite *)
let json_number_of_float f =
  if Float.is_nan f || Float.is_infinite f then None
  else
    match float f with
    | Number text -> Some { number_text = text }
    | _ -> None

let json_number_is_i64 num =
  json_number_is_valid num.number_text
  && (try
        ignore (Int64.of_string num.number_text);
        true
      with _ -> false)

let json_number_is_u64 num =
  json_number_is_valid num.number_text
  && String.length num.number_text > 0
  && num.number_text.[0] <> '-'
  && (try
        let v = Int64.of_string num.number_text in
        v >= 0L
      with _ ->
        (* > i64::MAX but <= u64::MAX still counts upstream *)
        let max_u64 = "18446744073709551615" in
        String.length num.number_text < String.length max_u64
        || (String.length num.number_text = String.length max_u64
            && num.number_text <= max_u64))

let json_number_is_f64 num =
  String.contains num.number_text '.'
  || String.contains num.number_text 'e'
  || String.contains num.number_text 'E'

let json_number_as_i64 num =
  try Some (Int64.of_string num.number_text) with _ -> None

let json_number_as_f64 num =
  try Some (float_of_string num.number_text) with _ -> None

let json_number_zero = { number_text = "0" }
