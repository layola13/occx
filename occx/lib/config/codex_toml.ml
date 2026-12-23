(* TOML parser / serializer for occx (OCCX-005).

   Upstream correspondence: codex itself does not contain a TOML parser; it
   depends on the Rust crates `toml` (with feature "preserve_order") and
   `toml_edit` -- see codex-rs/config/Cargo.toml at baseline 52baeae.  The
   value model below mirrors `toml::Value` (String / Integer(i64) / Float /
   Boolean / Datetime / Array / Table, table entries in insertion order),
   and the diagnostics shape mirrors codex-rs/config/src/diagnostics.rs
   (1-based line/column).  Error message wording follows the toml_edit /
   winnow style upstream surfaces to users (e.g. "duplicate key `x` in
   table root"); exact byte parity with the Rust parser's messages is a
   known gap to close with differential fixtures, not claimed here.

   Reuse note: no ococ code is reused (ococ has no TOML parser); the
   hand-rolled recursive-descent approach and the {message; offset; line;
   column} error record follow the precedent of ococ lib/json.ml.

   Coverage: bare/quoted/literal keys, dotted keys, [table] and
   [[array-of-tables]] headers, basic/literal strings (single-line and
   multiline, escapes incl. \uXXXX / \UXXXXXXXX / \e / \xHH), integers
   (decimal/hex/octal/binary, underscores, signs), floats (exponent,
   inf/nan), booleans, offset/local datetimes, local dates and times,
   arrays (nested, comments, trailing comma), inline tables (nested,
   dotted keys), comments and CRLF.  Duplicate keys, redefined tables and
   extension of inline/dotted tables are rejected. *)

type datetime_kind =
  | Offset_datetime
  | Local_datetime
  | Local_date
  | Local_time

type value =
  | String of string
  | Integer of int64
  | Float of float
  | Boolean of bool
  | Datetime of string * datetime_kind
  | Array of value list
  | Table of (string * value) list

type error = { message : string; offset : int; line : int; column : int }

let type_name = function
  | String _ -> "string"
  | Integer _ -> "integer"
  | Float _ -> "float"
  | Boolean _ -> "boolean"
  | Datetime _ -> "datetime"
  | Array _ -> "array"
  | Table _ -> "table"

let rec equal a b =
  match (a, b) with
  | String x, String y -> x = y
  | Integer x, Integer y -> x = y
  | Float x, Float y -> x = y || (Float.is_nan x && Float.is_nan y)
  | Boolean x, Boolean y -> x = y
  | Datetime (x, kx), Datetime (y, ky) -> x = y && kx = ky
  | Array xs, Array ys ->
      List.length xs = List.length ys && List.for_all2 equal xs ys
  | Table xs, Table ys ->
      List.length xs = List.length ys
      && List.for_all
           (fun (k, v) ->
             match List.assoc_opt k ys with
             | Some v' -> equal v v'
             | None -> false)
           xs
  | _ -> false

let get key = function Table entries -> List.assoc_opt key entries | _ -> None

let get_path path value =
  List.fold_left
    (fun acc key -> match acc with Some v -> get key v | None -> None)
    (Some value) path

let as_table = function Table entries -> Some entries | _ -> None
let as_string = function String s -> Some s | _ -> None
let as_bool = function Boolean b -> Some b | _ -> None
let as_int64 = function Integer i -> Some i | _ -> None
let as_array = function Array xs -> Some xs | _ -> None

(* ---------- mutable tree used while parsing (duplicate detection) ---------- *)

type origin = Implicit | Explicit | Dotted | Inline

type mtable = {
  entries : (string * mnode) list ref;
  mutable origin : origin;
}

and mnode =
  | MLeaf of value
  | MTable of mtable
  | MArray_tables of mtable list ref

let new_table origin = { entries = ref []; origin }

let rec freeze_node = function
  | MLeaf v -> v
  | MTable t -> freeze_table t
  | MArray_tables tables -> Array (List.map freeze_table !tables)

and freeze_table t =
  Table (List.map (fun (k, n) -> (k, freeze_node n)) !(t.entries))

let rec thaw_value = function
  | Table entries ->
      let t = new_table Inline in
      t.entries :=
        List.map (fun (k, v) -> (k, thaw_value v)) entries;
      MTable t
  | v -> MLeaf v

(* ---------- parser ---------- *)

type parser = { src : string; len : int; mutable pos : int }

exception Parse_error of error

let position_of src offset =
  let line = ref 1 and line_start = ref 0 in
  for i = 0 to min offset (String.length src) - 1 do
    if src.[i] = '\n' then begin
      incr line;
      line_start := i + 1
    end
  done;
  (!line, offset - !line_start + 1)

let fail p message =
  let line, column = position_of p.src p.pos in
  raise (Parse_error { message; offset = p.pos; line; column })

let fail_at p offset message =
  let line, column = position_of p.src offset in
  raise (Parse_error { message; offset; line; column })

let peek p = if p.pos < p.len then Some p.src.[p.pos] else None
let peek_at p n = if p.pos + n < p.len then Some p.src.[p.pos + n] else None
let advance p = p.pos <- p.pos + 1
let is_ws = function ' ' | '\t' -> true | _ -> false
let is_digit c = c >= '0' && c <= '9'
let is_bare_key_char c =
  (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || is_digit c || c = '_'
  || c = '-'

let skip_ws p = while match peek p with Some c -> is_ws c | None -> false do advance p done

let skip_comment p =
  (* assumes current char is '#' *)
  advance p;
  while
    match peek p with
    | Some '\n' | None -> false
    | Some c ->
        if c < '\x20' && c <> '\t' then
          fail p "control characters are not allowed in comments";
        true
  do
    advance p
  done

(* whitespace, newlines and comments: legal inside arrays *)
let skip_ws_newlines_comments p =
  let rec loop () =
    match peek p with
    | Some c when is_ws c || c = '\n' || c = '\r' ->
        advance p;
        loop ()
    | Some '#' ->
        skip_comment p;
        loop ()
    | _ -> ()
  in
  loop ()

let expect_newline_or_eof p =
  skip_ws p;
  match peek p with
  | None -> ()
  | Some '#' ->
      skip_comment p;
      (match peek p with
       | None -> ()
       | Some '\n' -> advance p
       | Some '\r' ->
           advance p;
           if peek p = Some '\n' then advance p
       | Some _ -> fail p "expected newline, `#`")
  | Some '\n' -> advance p
  | Some '\r' ->
      advance p;
      if peek p = Some '\n' then advance p else fail p "expected newline"
  | Some _ -> fail p "expected newline, `#`"

let utf8_encode buf cp =
  if cp < 0 || cp > 0x10FFFF || (cp >= 0xD800 && cp <= 0xDFFF) then
    invalid_arg "invalid unicode scalar value";
  Buffer.add_utf_8_uchar buf (Uchar.of_int cp)

let parse_escape p buf =
  (* current char is the char after backslash *)
  match peek p with
  | None -> fail p "unterminated escape sequence"
  | Some c ->
      advance p;
      (match c with
       | 'b' -> Buffer.add_char buf '\b'
       | 't' -> Buffer.add_char buf '\t'
       | 'n' -> Buffer.add_char buf '\n'
       | 'f' -> Buffer.add_char buf '\x0c'
       | 'r' -> Buffer.add_char buf '\r'
       | 'e' -> Buffer.add_char buf '\x1b'
       | '"' -> Buffer.add_char buf '"'
       | '\\' -> Buffer.add_char buf '\\'
       | 'x' | 'u' | 'U' ->
           let n = if c = 'x' then 2 else if c = 'u' then 4 else 8 in
           let v = ref 0 in
           for _ = 1 to n do
             match peek p with
             | Some h
               when is_digit h
                    || (h >= 'a' && h <= 'f')
                    || (h >= 'A' && h <= 'F') ->
                 advance p;
                 let d =
                   if is_digit h then Char.code h - Char.code '0'
                   else if h >= 'a' then Char.code h - Char.code 'a' + 10
                   else Char.code h - Char.code 'A' + 10
                 in
                 v := (!v * 16) + d
             | _ -> fail p "invalid escape sequence"
           done;
           (try utf8_encode buf !v
            with Invalid_argument _ -> fail p "invalid escape sequence")
       | _ -> fail p (Printf.sprintf "invalid escape sequence: `\\%c`" c))

let starts_with p s =
  let n = String.length s in
  p.pos + n <= p.len && String.sub p.src p.pos n = s

let parse_basic_string p =
  (* current char is '"' ; handles triple-quote multiline *)
  if starts_with p "\"\"\"" then begin
    p.pos <- p.pos + 3;
    if peek p = Some '\n' then advance p
    else if starts_with p "\r\n" then p.pos <- p.pos + 2;
    let buf = Buffer.create 64 in
    let rec loop () =
      if p.pos >= p.len then fail p "unterminated string"
      else if starts_with p "\"\"\"" then begin
        p.pos <- p.pos + 3;
        (* up to two extra quotes may close a multiline string *)
        let extra = ref 0 in
        while peek p = Some '"' && !extra < 2 do
          Buffer.add_char buf '"';
          advance p;
          incr extra
        done;
        Buffer.contents buf
      end
      else
        match p.src.[p.pos] with
        | '\\' ->
            advance p;
            (* line-ending backslash: trims following whitespace/newlines *)
            let save = p.pos in
            skip_ws p;
            (match peek p with
             | Some ('\n' | '\r') -> skip_ws_newlines_comments p
             | _ ->
                 p.pos <- save;
                 parse_escape p buf);
            loop ()
        | c ->
            if c < '\x20' && c <> '\t' && c <> '\n' && c <> '\r' then
              fail p "control characters are not allowed in strings";
            Buffer.add_char buf c;
            advance p;
            loop ()
    in
    loop ()
  end
  else begin
    advance p;
    let buf = Buffer.create 32 in
    let rec loop () =
      match peek p with
      | None | Some '\n' -> fail p "unterminated string"
      | Some '"' ->
          advance p;
          Buffer.contents buf
      | Some '\\' ->
          advance p;
          parse_escape p buf;
          loop ()
      | Some c ->
          if c < '\x20' && c <> '\t' then
            fail p "control characters are not allowed in strings";
          Buffer.add_char buf c;
          advance p;
          loop ()
    in
    loop ()
  end

let parse_literal_string p =
  (* current char is '\'' ; handles triple-quote multiline *)
  if starts_with p "'''" then begin
    p.pos <- p.pos + 3;
    if peek p = Some '\n' then advance p
    else if starts_with p "\r\n" then p.pos <- p.pos + 2;
    let buf = Buffer.create 64 in
    let rec loop () =
      if p.pos >= p.len then fail p "unterminated string"
      else if starts_with p "'''" then begin
        p.pos <- p.pos + 3;
        let extra = ref 0 in
        while peek p = Some '\'' && !extra < 2 do
          Buffer.add_char buf '\'';
          advance p;
          incr extra
        done;
        Buffer.contents buf
      end
      else begin
        Buffer.add_char buf p.src.[p.pos];
        advance p;
        loop ()
      end
    in
    loop ()
  end
  else begin
    advance p;
    let start = p.pos in
    let rec loop () =
      match peek p with
      | None | Some '\n' -> fail p "unterminated string"
      | Some '\'' ->
          let s = String.sub p.src start (p.pos - start) in
          advance p;
          s
      | Some _ ->
          advance p;
          loop ()
    in
    loop ()
  end

let parse_key_part p =
  skip_ws p;
  match peek p with
  | Some '"' ->
      if starts_with p "\"\"\"" then fail p "expected a table key, found a string";
      parse_basic_string p
  | Some '\'' ->
      if starts_with p "'''" then fail p "expected a table key, found a string";
      parse_literal_string p
  | Some c when is_bare_key_char c ->
      let start = p.pos in
      while match peek p with Some c -> is_bare_key_char c | None -> false do
        advance p
      done;
      String.sub p.src start (p.pos - start)
  | _ -> fail p "expected a table key, found a right bracket"

let parse_key p =
  let first = parse_key_part p in
  let rec loop acc =
    skip_ws p;
    match peek p with
    | Some '.' ->
        advance p;
        loop (parse_key_part p :: acc)
    | _ -> List.rev acc
  in
  loop [ first ]

(* numbers / booleans / datetimes: scan a bare token, then classify *)
let is_token_char c =
  not (is_ws c || c = '\n' || c = '\r' || c = ',' || c = ']' || c = '}'
       || c = '#')

let valid_date y m d =
  m >= 1 && m <= 12 && d >= 1
  &&
  let leap = y mod 4 = 0 && (y mod 100 <> 0 || y mod 400 = 0) in
  let days =
    [| 31; (if leap then 29 else 28); 31; 30; 31; 30; 31; 31; 30; 31; 30; 31 |]
  in
  d <= days.(m - 1)

let digits s i n =
  let ok = ref true in
  for j = i to i + n - 1 do
    if j >= String.length s || not (is_digit s.[j]) then ok := false
  done;
  !ok

let int_of_digits s i n = int_of_string (String.sub s i n)

let classify_datetime tok =
  let n = String.length tok in
  let is_date_at i =
    digits tok i 4 && i + 10 <= n && tok.[i + 4] = '-' && digits tok (i + 5) 2
    && tok.[i + 7] = '-' && digits tok (i + 8) 2
    && valid_date (int_of_digits tok i 4) (int_of_digits tok (i + 5) 2)
         (int_of_digits tok (i + 8) 2)
  in
  let is_time_at i =
    digits tok i 2 && i + 8 <= n && tok.[i + 2] = ':' && digits tok (i + 3) 2
    && tok.[i + 5] = ':' && digits tok (i + 6) 2
    && int_of_digits tok i 2 <= 23
    && int_of_digits tok (i + 3) 2 <= 59
    && int_of_digits tok (i + 6) 2 <= 60
  in
  if n = 10 && is_date_at 0 then Some Local_date
  else if is_date_at 0 && n > 11 && (tok.[10] = 'T' || tok.[10] = 't')
          && is_time_at 11
  then
    let rest = String.sub tok 19 (n - 19) in
    let frac_ok r =
      r = "" || (r.[0] = '.' && String.length r > 1
                 && String.for_all is_digit (String.sub r 1 (String.length r - 1)))
    in
    if frac_ok rest then Some Local_datetime
    else if rest = "Z" || rest = "z" then Some Offset_datetime
    else if String.length rest >= 6
            && (rest.[0] = '+' || rest.[0] = '-')
            && digits rest 1 2 && rest.[3] = ':' && digits rest 4 2
            && String.length rest = 6
    then Some Offset_datetime
    else if String.length rest > 1 && rest.[0] = '.' then
      (* fractional seconds followed by an offset *)
      let i = ref 1 in
      while !i < String.length rest && is_digit rest.[!i] do incr i done;
      let tail = String.sub rest !i (String.length rest - !i) in
      if tail = "Z" || tail = "z" then Some Offset_datetime
      else if String.length tail = 6
              && (tail.[0] = '+' || tail.[0] = '-')
              && digits tail 1 2 && tail.[3] = ':' && digits tail 4 2
      then Some Offset_datetime
      else if tail = "" then Some Local_datetime
      else None
    else None
  else if is_time_at 0 then
    let rest = String.sub tok 8 (n - 8) in
    if rest = "" then Some Local_time
    else if rest.[0] = '.' && String.length rest > 1
            && String.for_all is_digit (String.sub rest 1 (String.length rest - 1))
    then Some Local_time
    else None
  else None

let strip_underscores tok =
  (* underscores must sit between digits (or hex letters) *)
  let n = String.length tok in
  let buf = Buffer.create n in
  let ok = ref true in
  for i = 0 to n - 1 do
    if tok.[i] = '_' then begin
      if i = 0 || i = n - 1 then ok := false
      else
        let prev = tok.[i - 1] and next = tok.[i + 1] in
        let alnum c =
          is_digit c || (c >= 'a' && c <= 'f') || (c >= 'A' && c <= 'F')
        in
        if not (alnum prev && alnum next) then ok := false
    end
    else Buffer.add_char buf tok.[i]
  done;
  if !ok then Some (Buffer.contents buf) else None

let parse_bare_value p tok =
  match tok with
  | "true" -> Boolean true
  | "false" -> Boolean false
  | "inf" | "+inf" -> Float Float.infinity
  | "-inf" -> Float Float.neg_infinity
  | "nan" | "+nan" | "-nan" -> Float Float.nan
  | _ -> (
      match classify_datetime tok with
      | Some kind -> Datetime (tok, kind)
      | None -> (
          match strip_underscores tok with
          | None -> fail p (Printf.sprintf "invalid number: `%s`" tok)
          | Some clean -> (
              let is_prefixed =
                String.length clean > 2 && clean.[0] = '0'
                && (clean.[1] = 'x' || clean.[1] = 'o' || clean.[1] = 'b')
              in
              if is_prefixed then
                try Integer (Int64.of_string clean)
                with _ -> fail p (Printf.sprintf "invalid number: `%s`" tok)
              else if
                String.contains clean '.' || String.contains clean 'e'
                || String.contains clean 'E'
              then
                (* reject leading zeros in the integer part, TOML-style *)
                let body =
                  if clean.[0] = '+' || clean.[0] = '-' then
                    String.sub clean 1 (String.length clean - 1)
                  else clean
                in
                if String.length body > 1 && body.[0] = '0' && is_digit body.[1]
                then fail p (Printf.sprintf "invalid number: `%s`" tok)
                else
                  try Float (float_of_string clean)
                  with _ -> fail p (Printf.sprintf "invalid number: `%s`" tok)
              else
                let body =
                  if clean.[0] = '+' || clean.[0] = '-' then
                    String.sub clean 1 (String.length clean - 1)
                  else clean
                in
                if body = "" || not (String.for_all is_digit body) then
                  fail p
                    (Printf.sprintf
                       "expected string, found an identifier: `%s`" tok)
                else if String.length body > 1 && body.[0] = '0' then
                  fail p (Printf.sprintf "invalid number: `%s`" tok)
                else
                  try Integer (Int64.of_string clean)
                  with _ ->
                    fail p
                      (Printf.sprintf
                         "number too large to fit in target type: `%s`" tok))))

let rec parse_value p =
  skip_ws p;
  match peek p with
  | None -> fail p "expected string, found end of input"
  | Some '"' -> String (parse_basic_string p)
  | Some '\'' -> String (parse_literal_string p)
  | Some '[' -> parse_array p
  | Some '{' -> parse_inline_table p
  | Some _ ->
      let start = p.pos in
      while match peek p with Some c -> is_token_char c | None -> false do
        advance p
      done;
      let tok = String.sub p.src start (p.pos - start) in
      if tok = "" then fail p "expected string"
      else if
        (* offset/local datetime with a space instead of 'T' *)
        String.length tok = 10
        && classify_datetime tok = Some Local_date
        && peek p = Some ' '
        && (match peek_at p 1 with Some c -> is_digit c | None -> false)
      then begin
        let save = p.pos in
        advance p;
        let tstart = p.pos in
        while match peek p with Some c -> is_token_char c | None -> false do
          advance p
        done;
        let time_tok = String.sub p.src tstart (p.pos - tstart) in
        let joined = tok ^ "T" ^ time_tok in
        match classify_datetime joined with
        | Some kind -> Datetime (tok ^ " " ^ time_tok, kind)
        | None ->
            p.pos <- save;
            parse_bare_value p tok
      end
      else parse_bare_value p tok

and parse_array p =
  advance p (* '[' *);
  let rec loop acc =
    skip_ws_newlines_comments p;
    match peek p with
    | Some ']' ->
        advance p;
        Array (List.rev acc)
    | None -> fail p "expected `]`"
    | _ ->
        let v = parse_value p in
        skip_ws_newlines_comments p;
        (match peek p with
         | Some ',' ->
             advance p;
             loop (v :: acc)
         | Some ']' ->
             advance p;
             Array (List.rev (v :: acc))
         | _ -> fail p "expected `,` or `]`")
  in
  loop []

and parse_inline_table p =
  advance p (* '{' *);
  let table = new_table Inline in
  skip_ws p;
  (match peek p with
   | Some '}' ->
       advance p;
       freeze_table table
   | _ ->
       let rec loop () =
         let key = parse_key p in
         skip_ws p;
         (match peek p with
          | Some '=' -> advance p
          | _ -> fail p "expected an equals, found an identifier");
         let v = parse_value p in
         insert_dotted p table key v;
         skip_ws p;
         match peek p with
         | Some ',' ->
             advance p;
             skip_ws p;
             (match peek p with
              | Some '}' -> fail p "expected a table key, found a right brace"
              | _ -> loop ())
         | Some '}' -> advance p
         | Some '\n' -> fail p "newline in inline table"
         | _ -> fail p "expected `,` or `}`"
       in
       loop ();
       freeze_table table)

and insert_dotted p table key value =
  match key with
  | [] -> fail p "expected a table key"
  | [ k ] -> (
      match List.assoc_opt k !(table.entries) with
      | Some _ ->
          fail p
            (Printf.sprintf "duplicate key `%s` in table root" k)
      | None -> table.entries := !(table.entries) @ [ (k, thaw_value value) ])
  | k :: rest -> (
      match List.assoc_opt k !(table.entries) with
      | None ->
          let child = new_table Dotted in
          table.entries := !(table.entries) @ [ (k, MTable child) ];
          insert_dotted p child rest value
      | Some (MTable child) ->
          if child.origin = Inline then
            fail p
              (Printf.sprintf "duplicate key `%s` in table root" k)
          else insert_dotted p child rest value
      | Some _ ->
          fail p (Printf.sprintf "duplicate key `%s` in table root" k))

(* navigate/create parent tables for a header; returns the parent mtable *)
let navigate_parents p root path =
  let rec go table = function
    | [] -> table
    | k :: rest -> (
        match List.assoc_opt k !(table.entries) with
        | None ->
            let child = new_table Implicit in
            table.entries := !(table.entries) @ [ (k, MTable child) ];
            go child rest
        | Some (MTable child) ->
            if child.origin = Inline then
              fail p (Printf.sprintf "duplicate key `%s` in table root" k)
            else go child rest
        | Some (MArray_tables tables) -> (
            match List.rev !tables with
            | last :: _ -> go last rest
            | [] -> fail p (Printf.sprintf "duplicate key `%s` in table root" k))
        | Some (MLeaf _) ->
            fail p (Printf.sprintf "duplicate key `%s` in table root" k))
  in
  go root path

let split_last path =
  match List.rev path with
  | last :: rev_rest -> (List.rev rev_rest, last)
  | [] -> ([], "")

let parse_document p =
  let root = new_table Explicit in
  let current = ref root in
  let rec loop () =
    skip_ws p;
    match peek p with
    | None -> ()
    | Some '\n' ->
        advance p;
        loop ()
    | Some '\r' ->
        advance p;
        if peek p = Some '\n' then advance p;
        loop ()
    | Some '#' ->
        skip_comment p;
        expect_newline_or_eof p;
        loop ()
    | Some '[' ->
        let array_table = peek_at p 1 = Some '[' in
        advance p;
        if array_table then advance p;
        let key = parse_key p in
        skip_ws p;
        if array_table then begin
          match (peek p, peek_at p 1) with
          | Some ']', Some ']' -> p.pos <- p.pos + 2
          | _ -> fail p "expected `]]`"
        end
        else begin
          match peek p with
          | Some ']' -> advance p
          | _ -> fail p "expected `]`"
        end;
        let parents, last = split_last key in
        let parent = navigate_parents p root parents in
        if array_table then begin
          match List.assoc_opt last !(parent.entries) with
          | None ->
              let elem = new_table Explicit in
              parent.entries :=
                !(parent.entries) @ [ (last, MArray_tables (ref [ elem ])) ];
              current := elem
          | Some (MArray_tables tables) ->
              let elem = new_table Explicit in
              tables := !tables @ [ elem ];
              current := elem
          | Some _ ->
              fail p
                (Printf.sprintf "duplicate key `%s` in table root" last)
        end
        else begin
          match List.assoc_opt last !(parent.entries) with
          | None ->
              let t = new_table Explicit in
              parent.entries := !(parent.entries) @ [ (last, MTable t) ];
              current := t
          | Some (MTable t) ->
              if t.origin = Implicit then begin
                t.origin <- Explicit;
                current := t
              end
              else
                fail p
                  (Printf.sprintf
                     "duplicate key `%s` in table root" last)
          | Some _ ->
              fail p
                (Printf.sprintf "duplicate key `%s` in table root" last)
        end;
        expect_newline_or_eof p;
        loop ()
    | Some _ ->
        let key = parse_key p in
        skip_ws p;
        (match peek p with
         | Some '=' -> advance p
         | _ -> fail p "expected an equals, found an identifier");
        let v = parse_value p in
        insert_dotted p !current key v;
        expect_newline_or_eof p;
        loop ()
  in
  loop ();
  freeze_table root

let parse src =
  (* strip a UTF-8 BOM, as toml_edit does *)
  let src =
    if String.length src >= 3 && String.sub src 0 3 = "\xef\xbb\xbf" then
      String.sub src 3 (String.length src - 3)
    else src
  in
  let p = { src; len = String.length src; pos = 0 } in
  try Ok (parse_document p) with Parse_error e -> Error e

(* Parse a standalone TOML value (used for `-c key=value` overrides;
   upstream: codex-rs/utils/cli/src/config_override.rs parse_toml_value). *)
let parse_value_str src =
  let p = { src; len = String.length src; pos = 0 } in
  try
    let v = parse_value p in
    skip_ws p;
    (match peek p with
     | None -> Ok v
     | Some _ -> fail p "expected newline, `#`")
  with Parse_error e -> Error e

(* ---------- serialization ---------- *)

let escape_string buf s =
  Buffer.add_char buf '"';
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string buf "\\\""
      | '\\' -> Buffer.add_string buf "\\\\"
      | '\b' -> Buffer.add_string buf "\\b"
      | '\t' -> Buffer.add_string buf "\\t"
      | '\n' -> Buffer.add_string buf "\\n"
      | '\x0c' -> Buffer.add_string buf "\\f"
      | '\r' -> Buffer.add_string buf "\\r"
      | c when c < '\x20' || c = '\x7f' ->
          Buffer.add_string buf (Printf.sprintf "\\u%04X" (Char.code c))
      | c -> Buffer.add_char buf c)
    s;
  Buffer.add_char buf '"'

let key_to_string k =
  if k <> "" && String.for_all is_bare_key_char k then k
  else
    let buf = Buffer.create (String.length k + 2) in
    escape_string buf k;
    Buffer.contents buf

let float_to_string f =
  if Float.is_nan f then "nan"
  else if f = Float.infinity then "inf"
  else if f = Float.neg_infinity then "-inf"
  else
    let s = Printf.sprintf "%.17g" f in
    if String.contains s '.' || String.contains s 'e' then s else s ^ ".0"

let rec value_to_string = function
  | String s ->
      let buf = Buffer.create (String.length s + 2) in
      escape_string buf s;
      Buffer.contents buf
  | Integer i -> Int64.to_string i
  | Float f -> float_to_string f
  | Boolean b -> if b then "true" else "false"
  | Datetime (s, _) -> s
  | Array xs ->
      "[" ^ String.concat ", " (List.map value_to_string xs) ^ "]"
  | Table entries ->
      "{"
      ^ String.concat ", "
          (List.map
             (fun (k, v) -> key_to_string k ^ " = " ^ value_to_string v)
             entries)
      ^ "}"

(* Render a root table as a TOML document.  Arrays whose elements are all
   tables render as [[array-of-tables]]; other tables as [table] sections.
   This is a value-level dump (comments/formatting are not preserved);
   comment-preserving editing is upstream toml_edit territory and is a
   marked STUB for OCCX-023 write-back. *)
let to_string value =
  match value with
  | Table _ ->
      let buf = Buffer.create 256 in
      let rec emit path entries =
        let scalars, tables =
          List.partition
            (fun (_, v) ->
              match v with
              | Table _ -> false
              | Array (Table _ :: _) -> false
              | _ -> true)
            entries
        in
        List.iter
          (fun (k, v) ->
            Buffer.add_string buf
              (key_to_string k ^ " = " ^ value_to_string v ^ "\n"))
          scalars;
        List.iter
          (fun (k, v) ->
            let path' = path @ [ k ] in
            let header =
              String.concat "." (List.map key_to_string path')
            in
            match v with
            | Table sub ->
                Buffer.add_string buf ("\n[" ^ header ^ "]\n");
                emit path' sub
            | Array elems ->
                List.iter
                  (function
                    | Table sub ->
                        Buffer.add_string buf ("\n[[" ^ header ^ "]]\n");
                        emit path' sub
                    | _ -> ())
                  elems
            | _ -> ())
          tables
      in
      (match value with Table entries -> emit [] entries | _ -> ());
      Buffer.contents buf
  | v -> value_to_string v ^ "\n"
