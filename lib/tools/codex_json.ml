(* Minimal JSON value, parser and serializer.
   Upstream equivalent: serde_json::Value (used throughout
   codex-rs/tools and codex-rs/core/src/tools). This is a local
   stand-in so the tools library is self-contained in the first
   transcription pass; when the protocol line lands its JSON
   module, this should be replaced by that shared type.
   Object members keep insertion order (serde_json with the
   preserve_order feature behaves the same; BTreeMap-backed
   schemas are sorted by construction in codex_tool_spec). *)

type t =
  | Null
  | Bool of bool
  | Int of int
  | Float of float
  (* serde_json arbitrary_precision Number: the exact
     literal as parsed (1.50, 1e16, u64/i128-range ints),
     rendered back byte-identically.  Float literals and
     ints outside OCaml int range parse to this; Int/Float
     remain for constructed values. *)
  | Raw_number of string
  | String of string
  | Array of t list
  | Object of (string * t) list

let member name = function
  | Object fields -> List.assoc_opt name fields
  | _ -> None

let to_string_opt = function String s -> Some s | _ -> None
let to_bool_opt = function Bool b -> Some b | _ -> None

let to_int_opt = function
  | Int i -> Some i
  | Float f when Float.is_integer f -> Some (int_of_float f)
  | Raw_number text -> (
      match int_of_string_opt text with
      | Some _ as value -> value
      | None -> (
          match float_of_string_opt text with
          | Some f when Float.is_integer f -> Some (int_of_float f)
          | _ -> None))
  | _ -> None

let to_float_opt = function
  | Int i -> Some (float_of_int i)
  | Float f -> Some f
  | Raw_number text -> float_of_string_opt text
  | _ -> None

let is_number = function
  | Int _ | Float _ | Raw_number _ -> true
  | Null | Bool _ | String _ | Array _ | Object _ -> false

(* serde_json Number equality under arbitrary_precision is
   numeric for values that fit i64/u64/f64; compare through
   f64 when either side is not a plain int. *)
let number_equal a b =
  match (a, b) with
  | Int x, Int y -> x = y
  | _ -> (
      match (to_float_opt a, to_float_opt b) with
      | Some x, Some y -> x = y
      | _ -> false)

(* ---- serialization ---- *)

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

let rec write buf = function
  | Null -> Buffer.add_string buf "null"
  | Bool b -> Buffer.add_string buf (if b then "true" else "false")
  | Int i -> Buffer.add_string buf (string_of_int i)
  | Float f ->
      if Float.is_integer f && Float.abs f < 1e15 then
        Buffer.add_string buf (Printf.sprintf "%.1f" f)
      else Buffer.add_string buf (Printf.sprintf "%g" f)
  | Raw_number text -> Buffer.add_string buf text
  | String s -> escape_into buf s
  | Array items ->
      Buffer.add_char buf '[';
      List.iteri
        (fun i item ->
          if i > 0 then Buffer.add_char buf ',';
          write buf item)
        items;
      Buffer.add_char buf ']'
  | Object fields ->
      Buffer.add_char buf '{';
      List.iteri
        (fun i (k, v) ->
          if i > 0 then Buffer.add_char buf ',';
          escape_into buf k;
          Buffer.add_char buf ':';
          write buf v)
        fields;
      Buffer.add_char buf '}'

let to_string v =
  let buf = Buffer.create 256 in
  write buf v;
  Buffer.contents buf

(* ---- parsing ---- *)

exception Parse_error of string

type parser = { input : string; mutable pos : int }

let peek p =
  if p.pos < String.length p.input then Some p.input.[p.pos] else None

let error p msg =
  raise
    (Parse_error
       (Printf.sprintf "%s at line 1 column %d" msg (p.pos + 1)))

let skip_ws p =
  while
    match peek p with
    | Some (' ' | '\t' | '\n' | '\r') ->
        p.pos <- p.pos + 1;
        true
    | _ -> false
  do
    ()
  done

let expect p c =
  skip_ws p;
  match peek p with
  | Some c' when c' = c -> p.pos <- p.pos + 1
  | _ -> error p (Printf.sprintf "expected %c" c)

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
  if p.pos + 4 > String.length p.input then error p "invalid unicode escape";
  let s = String.sub p.input p.pos 4 in
  p.pos <- p.pos + 4;
  match int_of_string_opt ("0x" ^ s) with
  | Some n -> n
  | None -> error p "invalid unicode escape"

let parse_string p =
  expect p '"';
  let buf = Buffer.create 64 in
  let rec loop () =
    match peek p with
    | None -> error p "unterminated string"
    | Some '"' -> p.pos <- p.pos + 1
    | Some '\\' -> (
        p.pos <- p.pos + 1;
        match peek p with
        | None -> error p "unterminated escape"
        | Some esc ->
            p.pos <- p.pos + 1;
            (match esc with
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
                   (* surrogate pair *)
                   if
                     p.pos + 1 < String.length p.input
                     && p.input.[p.pos] = '\\'
                     && p.input.[p.pos + 1] = 'u'
                   then begin
                     p.pos <- p.pos + 2;
                     let lo = parse_hex4 p in
                     let cp =
                       0x10000 + ((cp - 0xD800) lsl 10) + (lo - 0xDC00)
                     in
                     utf8_encode buf cp
                   end
                   else utf8_encode buf 0xFFFD
                 end
                 else utf8_encode buf cp
             | _ -> error p "invalid escape");
            loop ())
    | Some c ->
        Buffer.add_char buf c;
        p.pos <- p.pos + 1;
        loop ()
  in
  loop ();
  Buffer.contents buf

let parse_number p =
  let start = p.pos in
  let is_digit = function '0' .. '9' -> true | _ -> false in
  (match peek p with Some '-' -> p.pos <- p.pos + 1 | _ -> ());
  while match peek p with Some c when is_digit c -> p.pos <- p.pos + 1; true | _ -> false do
    ()
  done;
  let is_float = ref false in
  (match peek p with
   | Some '.' ->
       is_float := true;
       p.pos <- p.pos + 1;
       while
         match peek p with
         | Some c when is_digit c -> p.pos <- p.pos + 1; true
         | _ -> false
       do
         ()
       done
   | _ -> ());
  (match peek p with
   | Some ('e' | 'E') ->
       is_float := true;
       p.pos <- p.pos + 1;
       (match peek p with Some ('+' | '-') -> p.pos <- p.pos + 1 | _ -> ());
       while
         match peek p with
         | Some c when is_digit c -> p.pos <- p.pos + 1; true
         | _ -> false
       do
         ()
       done
   | _ -> ());
  let text = String.sub p.input start (p.pos - start) in
  if text = "" || text = "-" then error p "invalid number";
  if !is_float then
    match float_of_string_opt text with
    | Some _ -> Raw_number text
    | None -> error p "invalid number"
  else
    match int_of_string_opt text with
    | Some i -> Int i
    | None -> (
        match float_of_string_opt text with
        | Some _ -> Raw_number text
        | None -> error p "invalid number")

let literal p word value =
  let len = String.length word in
  if p.pos + len <= String.length p.input
     && String.sub p.input p.pos len = word
  then begin
    p.pos <- p.pos + len;
    value
  end
  else error p "expected value"

let rec parse_value p =
  skip_ws p;
  match peek p with
  | None -> error p "unexpected end of input"
  | Some '{' ->
      p.pos <- p.pos + 1;
      skip_ws p;
      if peek p = Some '}' then begin
        p.pos <- p.pos + 1;
        Object []
      end
      else begin
        let rec fields acc =
          skip_ws p;
          let key = parse_string p in
          expect p ':';
          let value = parse_value p in
          skip_ws p;
          match peek p with
          | Some ',' ->
              p.pos <- p.pos + 1;
              fields ((key, value) :: acc)
          | Some '}' ->
              p.pos <- p.pos + 1;
              Object (List.rev ((key, value) :: acc))
          | _ -> error p "expected , or }"
        in
        fields []
      end
  | Some '[' ->
      p.pos <- p.pos + 1;
      skip_ws p;
      if peek p = Some ']' then begin
        p.pos <- p.pos + 1;
        Array []
      end
      else begin
        let rec items acc =
          let value = parse_value p in
          skip_ws p;
          match peek p with
          | Some ',' ->
              p.pos <- p.pos + 1;
              items (value :: acc)
          | Some ']' ->
              p.pos <- p.pos + 1;
              Array (List.rev (value :: acc))
          | _ -> error p "expected , or ]"
        in
        items []
      end
  | Some '"' -> String (parse_string p)
  | Some 't' -> literal p "true" (Bool true)
  | Some 'f' -> literal p "false" (Bool false)
  | Some 'n' -> literal p "null" Null
  | Some ('-' | '0' .. '9') -> parse_number p
  | Some _ -> error p "expected value"

let of_string s =
  let p = { input = s; pos = 0 } in
  try
    let v = parse_value p in
    skip_ws p;
    if p.pos <> String.length s then error p "trailing characters";
    Ok v
  with Parse_error msg -> Error msg
