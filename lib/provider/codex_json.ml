(* Minimal JSON value, parser and printer (stdlib only).
   Upstream equivalent: serde_json::Value as used across codex-api,
   login and models-manager. First pass carries its own copy instead
   of depending on the ococ main library (lib/json.ml, 857 lines,
   is the reuse candidate once occx links ococ modules; see
   ALIGNMENT decision 8-10). Object field order is preserved,
   which the Responses request body relies on (codex-api/src/
   common.rs: "serde serializes struct fields in declaration
   order"). Numbers keep their raw spelling. *)

type t =
  | Null
  | Bool of bool
  | Num of string
  | Str of string
  | Arr of t list
  | Obj of (string * t) list

let null = Null
let bool b = Bool b
let str s = Str s
let int i = Num (string_of_int i)
let int64 i = Num (Int64.to_string i)
(* serde_json f64 spelling (ryu shortest round-trip, integral
   values keep ".0"): search the shortest %e precision that
   parses back to the same double, then render decimal inside
   [1e-6, 1e21) and exponent form outside, ryu-style
   ("1e21", "1.5e-7", no plus, no leading-zero exponent). *)
let float_to_string f =
  if f = 0.0 then if Float.sign_bit f then "-0.0" else "0.0"
  else
    let rec shortest prec =
      let text = Printf.sprintf "%.*e" prec f in
      if prec >= 17 || float_of_string text = f then text
      else shortest (prec + 1)
    in
    let sci = shortest 0 in
    (* sci = [-]d[.ddd]e<exp> *)
    let epos = String.index sci 'e' in
    let mantissa = String.sub sci 0 epos in
    let exp =
      int_of_string (String.sub sci (epos + 1) (String.length sci - epos - 1))
    in
    let sign, mantissa =
      if mantissa <> "" && mantissa.[0] = '-' then
        ("-", String.sub mantissa 1 (String.length mantissa - 1))
      else ("", mantissa)
    in
    let digits =
      String.concat "" (String.split_on_char '.' mantissa)
    in
    let ndigits = String.length digits in
    let abs_f = Float.abs f in
    if abs_f >= 1e-6 && abs_f < 1e21 then
      if exp >= ndigits - 1 then
        sign ^ digits ^ String.make (exp - ndigits + 1) '0' ^ ".0"
      else if exp >= 0 then
        sign
        ^ String.sub digits 0 (exp + 1)
        ^ "."
        ^ String.sub digits (exp + 1) (ndigits - exp - 1)
      else
        sign ^ "0." ^ String.make (-exp - 1) '0' ^ digits
    else
      let mantissa =
        if ndigits = 1 then digits
        else
          String.sub digits 0 1 ^ "." ^ String.sub digits 1 (ndigits - 1)
      in
      Printf.sprintf "%s%se%d" sign mantissa exp

let float f = Num (float_to_string f)

let arr xs = Arr xs
let obj fields = Obj fields

(* serde_json::Value object semantics: duplicate keys keep
   the last value. *)
let get key = function
  | Obj fields ->
      List.fold_left
        (fun acc (k, v) -> if k = key then Some v else acc)
        None fields
  | _ -> None

let get_string key j =
  match get key j with Some (Str s) -> Some s | _ -> None

let get_bool key j =
  match get key j with Some (Bool b) -> Some b | _ -> None

let get_int key j =
  match get key j with
  | Some (Num n) -> int_of_string_opt n
  | _ -> None

let get_int64 key j =
  match get key j with
  | Some (Num n) -> Int64.of_string_opt n
  | _ -> None

let get_list key j =
  match get key j with Some (Arr xs) -> Some xs | _ -> None

let as_string = function Str s -> Some s | _ -> None
let as_list = function Arr xs -> Some xs | _ -> None

(* serde_json Number::as_u64: canonical non-negative integer
   spelling only ("-0" is u64 zero), full u64 range carried in
   int64 bit patterns; fractions, exponents, signs, leading
   zeros and overflow are absent. *)
let as_u64 = function
  | Num "-0" -> Some 0L
  | Num n
    when n <> ""
         && String.for_all (fun c -> c >= '0' && c <= '9') n
         && (String.length n = 1 || n.[0] <> '0') ->
      let rec go i acc =
        if i >= String.length n then Some acc
        else
          let digit = Int64.of_int (Char.code n.[i] - Char.code '0') in
          let limit = Int64.unsigned_div (Int64.sub (-1L) digit) 10L in
          if Int64.unsigned_compare acc limit > 0 then None
          else go (i + 1) (Int64.add (Int64.mul acc 10L) digit)
      in
      go 0 0L
  | _ -> None

(* ---------- printer ---------- *)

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
  | Num n -> Buffer.add_string buf n
  | Str s -> escape_into buf s
  | Arr xs ->
      Buffer.add_char buf '[';
      List.iteri
        (fun i x ->
          if i > 0 then Buffer.add_char buf ',';
          print_into buf x)
        xs;
      Buffer.add_char buf ']'
  | Obj fields ->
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

(* serde_json::Value Display (Value::to_string): the Value map
   is a BTreeMap (no preserve_order), so object keys print
   sorted with duplicate keys collapsed last-wins, recursively;
   float numbers re-spell ryu-style ("1e2" prints "100.0"),
   integer spellings pass through ("-0" is zero). *)
let value_display j =
  let number n =
    if n = "-0" then "0"
    else if String.exists (fun c -> c = '.' || c = 'e' || c = 'E') n then
      match float_of_string_opt n with
      | Some f when Float.is_finite f -> float_to_string f
      | _ -> n
    else n
  in
  let rec go buf = function
    | Null -> Buffer.add_string buf "null"
    | Bool b -> Buffer.add_string buf (if b then "true" else "false")
    | Num n -> Buffer.add_string buf (number n)
    | Str s -> escape_into buf s
    | Arr xs ->
        Buffer.add_char buf '[';
        List.iteri
          (fun i x ->
            if i > 0 then Buffer.add_char buf ',';
            go buf x)
          xs;
        Buffer.add_char buf ']'
    | Obj fields ->
        let collapsed =
          List.fold_left
            (fun acc (k, v) -> (k, v) :: List.remove_assoc k acc)
            [] fields
          |> List.sort (fun (a, _) (b, _) -> String.compare a b)
        in
        Buffer.add_char buf '{';
        List.iteri
          (fun i (k, v) ->
            if i > 0 then Buffer.add_char buf ',';
            escape_into buf k;
            Buffer.add_char buf ':';
            go buf v)
          collapsed;
        Buffer.add_char buf '}'
  in
  let buf = Buffer.create 256 in
  go buf j;
  Buffer.contents buf

(* Pretty printer, 2-space indent, byte-matching
   serde_json::to_string_pretty: ": " after keys, empty
   containers inline, and float numbers re-spelled ryu-style
   (a parsed "1e2" prints "100.0", as serde Value does);
   integer spellings pass through. *)
let to_string_pretty j =
  let buf = Buffer.create 1024 in
  let indent n = Buffer.add_string buf (String.make (n * 2) ' ') in
  let rec go depth = function
    | Arr [] -> Buffer.add_string buf "[]"
    | Obj [] -> Buffer.add_string buf "{}"
    | Arr xs ->
        Buffer.add_string buf "[\n";
        List.iteri
          (fun i x ->
            if i > 0 then Buffer.add_string buf ",\n";
            indent (depth + 1);
            go (depth + 1) x)
          xs;
        Buffer.add_char buf '\n';
        indent depth;
        Buffer.add_char buf ']'
    | Obj fields ->
        Buffer.add_string buf "{\n";
        List.iteri
          (fun i (k, v) ->
            if i > 0 then Buffer.add_string buf ",\n";
            indent (depth + 1);
            escape_into buf k;
            Buffer.add_string buf ": ";
            go (depth + 1) v)
          fields;
        Buffer.add_char buf '\n';
        indent depth;
        Buffer.add_char buf '}'
    | Num n
      when String.contains n '.' || String.contains n 'e'
           || String.contains n 'E' -> (
        match float_of_string_opt n with
        | Some f when Float.is_finite f ->
            Buffer.add_string buf (float_to_string f)
        | _ -> Buffer.add_string buf n)
    | scalar -> print_into buf scalar
  in
  go 0 j;
  Buffer.contents buf

(* ---------- parser ---------- *)

exception Parse_error of string

type parser = { s : string; mutable pos : int }

let peek p =
  if p.pos < String.length p.s then Some p.s.[p.pos] else None

let skip_ws p =
  while
    p.pos < String.length p.s
    &&
    match p.s.[p.pos] with ' ' | '\t' | '\n' | '\r' -> true | _ -> false
  do
    p.pos <- p.pos + 1
  done

let expect p c =
  skip_ws p;
  match peek p with
  | Some c' when c' = c -> p.pos <- p.pos + 1
  | _ ->
      raise
        (Parse_error
           (Printf.sprintf "expected %c at byte %d" c p.pos))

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

let parse_hex4 p =
  if p.pos + 4 > String.length p.s then
    raise (Parse_error "truncated \\u escape");
  let digit c =
    if c >= '0' && c <= '9' then Char.code c - Char.code '0'
    else if c >= 'a' && c <= 'f' then Char.code c - Char.code 'a' + 10
    else if c >= 'A' && c <= 'F' then Char.code c - Char.code 'A' + 10
    else -1
  in
  let v = ref 0 in
  for i = 0 to 3 do
    let d = digit p.s.[p.pos + i] in
    if d < 0 then raise (Parse_error "invalid \\u escape");
    v := (!v lsl 4) lor d
  done;
  p.pos <- p.pos + 4;
  !v

let parse_string p =
  expect p '"';
  let buf = Buffer.create 64 in
  let rec loop () =
    if p.pos >= String.length p.s then
      raise (Parse_error "unterminated string");
    match p.s.[p.pos] with
    | '"' -> p.pos <- p.pos + 1
    | '\\' ->
        p.pos <- p.pos + 1;
        if p.pos >= String.length p.s then
          raise (Parse_error "unterminated escape");
        (match p.s.[p.pos] with
        | '"' -> Buffer.add_char buf '"'
        | '\\' -> Buffer.add_char buf '\\'
        | '/' -> Buffer.add_char buf '/'
        | 'b' -> Buffer.add_char buf '\b'
        | 'f' -> Buffer.add_char buf '\012'
        | 'n' -> Buffer.add_char buf '\n'
        | 'r' -> Buffer.add_char buf '\r'
        | 't' -> Buffer.add_char buf '\t'
        | 'u' ->
            p.pos <- p.pos + 1;
            let cp = parse_hex4 p in
            if cp >= 0xD800 && cp <= 0xDBFF then begin
              (* surrogate pair; serde_json rejects a high
                 surrogate not followed by a low-surrogate
                 escape, and any lone low surrogate *)
              if
                p.pos + 6 <= String.length p.s
                && p.s.[p.pos] = '\\'
                && p.s.[p.pos + 1] = 'u'
              then begin
                p.pos <- p.pos + 2;
                let lo = parse_hex4 p in
                if lo >= 0xDC00 && lo <= 0xDFFF then
                  utf8_encode buf
                    (0x10000 + ((cp - 0xD800) lsl 10) + (lo - 0xDC00))
                else raise (Parse_error "lone leading surrogate in \\u escape")
              end
              else raise (Parse_error "lone leading surrogate in \\u escape")
            end
            else if cp >= 0xDC00 && cp <= 0xDFFF then
              raise (Parse_error "lone trailing surrogate in \\u escape")
            else utf8_encode buf cp;
            p.pos <- p.pos - 1
        | c ->
            raise (Parse_error (Printf.sprintf "invalid escape \\%c" c)));
        p.pos <- p.pos + 1;
        loop ()
    | c when Char.code c < 0x20 ->
        raise (Parse_error "control character in string")
    | c when Char.code c < 0x80 ->
        Buffer.add_char buf c;
        p.pos <- p.pos + 1;
        loop ()
    | c ->
        (* serde_json::from_slice validates UTF-8; copy one
           well-formed sequence, reject overlong forms,
           surrogates and values above U+10FFFF *)
        let b0 = Char.code c in
        let cont j =
          j < String.length p.s
          && Char.code p.s.[j] >= 0x80
          && Char.code p.s.[j] <= 0xBF
        in
        let byte j = Char.code p.s.[j] in
        let len =
          if b0 >= 0xC2 && b0 <= 0xDF && cont (p.pos + 1) then 2
          else if
            b0 = 0xE0 && cont (p.pos + 1) && byte (p.pos + 1) >= 0xA0
            && cont (p.pos + 2)
          then 3
          else if
            b0 >= 0xE1 && b0 <= 0xEC && cont (p.pos + 1)
            && cont (p.pos + 2)
          then 3
          else if
            b0 = 0xED && cont (p.pos + 1) && byte (p.pos + 1) <= 0x9F
            && cont (p.pos + 2)
          then 3
          else if
            b0 >= 0xEE && b0 <= 0xEF && cont (p.pos + 1)
            && cont (p.pos + 2)
          then 3
          else if
            b0 = 0xF0 && cont (p.pos + 1) && byte (p.pos + 1) >= 0x90
            && cont (p.pos + 2) && cont (p.pos + 3)
          then 4
          else if
            b0 >= 0xF1 && b0 <= 0xF3 && cont (p.pos + 1)
            && cont (p.pos + 2) && cont (p.pos + 3)
          then 4
          else if
            b0 = 0xF4 && cont (p.pos + 1) && byte (p.pos + 1) <= 0x8F
            && cont (p.pos + 2) && cont (p.pos + 3)
          then 4
          else raise (Parse_error "invalid UTF-8 in string")
        in
        Buffer.add_substring buf p.s p.pos len;
        p.pos <- p.pos + len;
        loop ()
  in
  loop ();
  Buffer.contents buf

let parse_literal p lit value =
  let n = String.length lit in
  if p.pos + n <= String.length p.s && String.sub p.s p.pos n = lit then begin
    p.pos <- p.pos + n;
    value
  end
  else raise (Parse_error (Printf.sprintf "invalid literal at byte %d" p.pos))

(* serde_json number grammar: optional minus, zero or a
   non-zero digit then digits, optional fraction with at
   least one digit, optional exponent with at least one
   digit.  Leading zeros, a bare minus, a trailing decimal
   point and an empty exponent all fail. *)
let parse_number p =
  let start = p.pos in
  let is_digit c = c >= '0' && c <= '9' in
  let fail () =
    raise (Parse_error (Printf.sprintf "invalid number at byte %d" start))
  in
  if peek p = Some '-' then p.pos <- p.pos + 1;
  (match peek p with
  | Some '0' -> p.pos <- p.pos + 1
  | Some c when c >= '1' && c <= '9' ->
      while p.pos < String.length p.s && is_digit p.s.[p.pos] do
        p.pos <- p.pos + 1
      done
  | _ -> fail ());
  if peek p = Some '.' then begin
    p.pos <- p.pos + 1;
    (match peek p with Some c when is_digit c -> () | _ -> fail ());
    while p.pos < String.length p.s && is_digit p.s.[p.pos] do
      p.pos <- p.pos + 1
    done
  end;
  (match peek p with
  | Some ('e' | 'E') ->
      p.pos <- p.pos + 1;
      (match peek p with Some ('+' | '-') -> p.pos <- p.pos + 1 | _ -> ());
      (match peek p with Some c when is_digit c -> () | _ -> fail ());
      while p.pos < String.length p.s && is_digit p.s.[p.pos] do
        p.pos <- p.pos + 1
      done
  | _ -> ());
  Num (String.sub p.s start (p.pos - start))

let rec parse_value ?(depth = 0) ?(recursion_limit = 128) p =
  skip_ws p;
  match peek p with
  | Some '{' ->
      if depth >= recursion_limit then
        raise (Parse_error "recursion limit exceeded");
      p.pos <- p.pos + 1;
      skip_ws p;
      if peek p = Some '}' then begin
        p.pos <- p.pos + 1;
        Obj []
      end
      else begin
        let rec fields acc =
          skip_ws p;
          let k = parse_string p in
          expect p ':';
          let v = parse_value ~depth:(depth + 1) ~recursion_limit p in
          skip_ws p;
          match peek p with
          | Some ',' ->
              p.pos <- p.pos + 1;
              fields ((k, v) :: acc)
          | Some '}' ->
              p.pos <- p.pos + 1;
              Obj (List.rev ((k, v) :: acc))
          | _ -> raise (Parse_error "expected , or } in object")
        in
        fields []
      end
  | Some '[' ->
      if depth >= recursion_limit then
        raise (Parse_error "recursion limit exceeded");
      p.pos <- p.pos + 1;
      skip_ws p;
      if peek p = Some ']' then begin
        p.pos <- p.pos + 1;
        Arr []
      end
      else begin
        let rec items acc =
          let v = parse_value ~depth:(depth + 1) ~recursion_limit p in
          skip_ws p;
          match peek p with
          | Some ',' ->
              p.pos <- p.pos + 1;
              items (v :: acc)
          | Some ']' ->
              p.pos <- p.pos + 1;
              Arr (List.rev (v :: acc))
          | _ -> raise (Parse_error "expected , or ] in array")
        in
        items []
      end
  | Some '"' -> Str (parse_string p)
  | Some 't' -> parse_literal p "true" (Bool true)
  | Some 'f' -> parse_literal p "false" (Bool false)
  | Some 'n' -> parse_literal p "null" Null
  | Some _ -> parse_number p
  | None -> raise (Parse_error "unexpected end of input")

let of_string_with_recursion_limit recursion_limit s =
  let p = { s; pos = 0 } in
  try
    let v = parse_value ~recursion_limit p in
    skip_ws p;
    if p.pos <> String.length s then
      Error (Printf.sprintf "trailing characters at byte %d" p.pos)
    else Ok v
  with Parse_error msg -> Error msg

let of_string s = of_string_with_recursion_limit 128 s

(* ---------- ASCII JSON (utils/string/src/json.rs) ----------
   to_ascii_json_string: serde_json with a formatter escaping
   non-ASCII string fragments as \uXXXX UTF-16 code units.
   New code: ococ lib/json.ml has no ensure-ascii mode. *)

let escape_ascii_into buf s =
  Buffer.add_char buf '"';
  let n = String.length s in
  let rec go i =
    if i < n then begin
      let c = s.[i] in
      match c with
      | '"' ->
          Buffer.add_string buf "\\\"";
          go (i + 1)
      | '\\' ->
          Buffer.add_string buf "\\\\";
          go (i + 1)
      | '\n' ->
          Buffer.add_string buf "\\n";
          go (i + 1)
      | '\r' ->
          Buffer.add_string buf "\\r";
          go (i + 1)
      | '\t' ->
          Buffer.add_string buf "\\t";
          go (i + 1)
      | '\b' ->
          Buffer.add_string buf "\\b";
          go (i + 1)
      | '\012' ->
          Buffer.add_string buf "\\f";
          go (i + 1)
      | c when Char.code c < 0x20 ->
          Buffer.add_string buf (Printf.sprintf "\\u%04x" (Char.code c));
          go (i + 1)
      | c when Char.code c < 0x80 ->
          Buffer.add_char buf c;
          go (i + 1)
      | _ ->
          (* decode one UTF-8 scalar; ill-formed bytes become
             U+FFFD as in from_utf8_lossy inputs upstream *)
          let b0 = Char.code c in
          let cont j =
            j < n && Char.code s.[j] >= 0x80 && Char.code s.[j] <= 0xbf
          in
          let cp, len =
            if b0 >= 0xc2 && b0 <= 0xdf && cont (i + 1) then
              (((b0 land 0x1f) lsl 6) lor (Char.code s.[i + 1] land 0x3f), 2)
            else if
              b0 >= 0xe0 && b0 <= 0xef && cont (i + 1) && cont (i + 2)
            then
              ( ((b0 land 0x0f) lsl 12)
                lor ((Char.code s.[i + 1] land 0x3f) lsl 6)
                lor (Char.code s.[i + 2] land 0x3f),
                3 )
            else if
              b0 >= 0xf0 && b0 <= 0xf4 && cont (i + 1) && cont (i + 2)
              && cont (i + 3)
            then
              ( ((b0 land 0x07) lsl 18)
                lor ((Char.code s.[i + 1] land 0x3f) lsl 12)
                lor ((Char.code s.[i + 2] land 0x3f) lsl 6)
                lor (Char.code s.[i + 3] land 0x3f),
                4 )
            else (0xfffd, 1)
          in
          if cp < 0x10000 then
            Buffer.add_string buf (Printf.sprintf "\\u%04x" cp)
          else begin
            let v = cp - 0x10000 in
            Buffer.add_string buf
              (Printf.sprintf "\\u%04x\\u%04x" (0xd800 lor (v lsr 10))
                 (0xdc00 lor (v land 0x3ff)))
          end;
          go (i + len)
    end
  in
  go 0;
  Buffer.add_char buf '"'

let rec print_ascii_into buf = function
  | Null -> Buffer.add_string buf "null"
  | Bool b -> Buffer.add_string buf (if b then "true" else "false")
  | Num n -> Buffer.add_string buf n
  | Str s -> escape_ascii_into buf s
  | Arr xs ->
      Buffer.add_char buf '[';
      List.iteri
        (fun i x ->
          if i > 0 then Buffer.add_char buf ',';
          print_ascii_into buf x)
        xs;
      Buffer.add_char buf ']'
  | Obj fields ->
      Buffer.add_char buf '{';
      List.iteri
        (fun i (k, v) ->
          if i > 0 then Buffer.add_char buf ',';
          escape_ascii_into buf k;
          Buffer.add_char buf ':';
          print_ascii_into buf v)
        fields;
      Buffer.add_char buf '}'

let to_ascii_string j =
  let buf = Buffer.create 256 in
  print_ascii_into buf j;
  Buffer.contents buf

(* serialized_json_bytes *)
let serialized_bytes j = String.length (to_string j)
