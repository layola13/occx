(* Starlark lexer: indentation, string prefixes, operators.
   See codex_starlark_value.ml for provenance. *)

include Codex_starlark_value

(* ============================================================ *)
(* Lexer                                                        *)
(* ============================================================ *)

type token_desc =
  | T_ident of string
  | T_int of Bigint.t
  | T_float of float
  | T_string of string
  | T_bytes of string
  | T_fstring of (string, string * span) Either.t list
  | T_op of string
  | T_newline
  | T_indent
  | T_dedent
  | T_eof

type token = { tdesc : token_desc; tspan : span }

let reserved_keywords =
  [ "while"; "class"; "import"; "try"; "except"; "finally";
    "with"; "as"; "assert"; "del"; "global"; "nonlocal";
    "raise"; "yield"; "async"; "await"; "is" ]

let is_ident_start c =
  (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || c = '_' || Char.code c >= 0x80

let is_ident_char c =
  is_ident_start c || (c >= '0' && c <= '9')

let is_digit c = c >= '0' && c <= '9'

type lexer = {
  input : string;
  file : string;
  mutable pos : int; (* byte offset *)
  mutable line : int;
  mutable col : int; (* character column *)
}

let lexer_span lx begin_line begin_col =
  span_of lx.file begin_line begin_col lx.line lx.col

let lexer_error lx message begin_line begin_col =
  raise_error
    ("Parse error: " ^ message)
    (lexer_span lx begin_line begin_col)

let peek_char lx =
  if lx.pos < String.length lx.input then Some lx.input.[lx.pos]
  else None

let peek_char_at lx offset =
  if lx.pos + offset < String.length lx.input then
    Some lx.input.[lx.pos + offset]
  else None

let advance_char lx =
  match peek_char lx with
  | None -> ()
  | Some '\n' ->
      lx.pos <- lx.pos + 1;
      lx.line <- lx.line + 1;
      lx.col <- 0
  | Some c ->
      let len =
        if Char.code c < 0x80 then 1
        else
          match utf8_decode_at lx.input lx.pos with
          | Some (_, len) -> len
          | None -> 1
      in
      lx.pos <- lx.pos + len;
      lx.col <- lx.col + 1

let advance_n lx n = for _ = 1 to n do advance_char lx done

(* String literal body after the opening quote(s).
   raw: no escape processing (a backslash still escapes
   the quote for termination purposes in starlark raw
   strings only when followed by the quote). *)
let lex_string_body lx ~quote ~triple ~raw ~bytes ~begin_line
    ~begin_col =
  let buf = Buffer.create 32 in
  let rec go () =
    match peek_char lx with
    | None ->
        lexer_error lx "unfinished string literal" begin_line
          begin_col
    | Some '\n' when not triple ->
        lexer_error lx "unfinished string literal" begin_line
          begin_col
    | Some c when c = quote ->
        if triple then
          if peek_char_at lx 1 = Some quote
             && peek_char_at lx 2 = Some quote
          then advance_n lx 3
          else begin
            Buffer.add_char buf c;
            advance_char lx;
            go ()
          end
        else advance_char lx
    | Some '\\' when not raw -> (
        advance_char lx;
        match peek_char lx with
        | None ->
            lexer_error lx "unexpected end of file" begin_line
              begin_col
        | Some esc ->
            let simple =
              match esc with
              | 'n' -> Some '\n'
              | 'r' -> Some '\r'
              | 't' -> Some '\t'
              | '\\' -> Some '\\'
              | '\'' -> Some '\''
              | '"' -> Some '"'
              | 'a' -> Some '\007'
              | 'b' -> Some '\008'
              | 'f' -> Some '\012'
              | 'v' -> Some '\011'
              | '0' -> Some '\000'
              | _ -> None
            in
            (match simple with
             | Some ch ->
                 Buffer.add_char buf ch;
                 advance_char lx
             | None -> (
                 match esc with
                 | 'x' ->
                     advance_char lx;
                     let hex = ref 0 in
                     for _ = 1 to 2 do
                       match peek_char lx with
                       | Some h
                         when is_digit h
                              || (h >= 'a' && h <= 'f')
                              || (h >= 'A' && h <= 'F') ->
                           let digit =
                             if is_digit h then Char.code h - 48
                             else if h <= 'F' then Char.code h - 55
                             else Char.code h - 87
                           in
                           hex := (!hex * 16) + digit;
                           advance_char lx
                       | _ ->
                           lexer_error lx
                             "invalid escape sequence" lx.line lx.col
                     done;
                     if bytes then Buffer.add_char buf (Char.chr !hex)
                     else utf8_encode buf !hex
                 | 'u' | 'U' ->
                     let count = if esc = 'u' then 4 else 8 in
                     advance_char lx;
                     let cp = ref 0 in
                     for _ = 1 to count do
                       match peek_char lx with
                       | Some h
                         when is_digit h
                              || (h >= 'a' && h <= 'f')
                              || (h >= 'A' && h <= 'F') ->
                           let digit =
                             if is_digit h then Char.code h - 48
                             else if h <= 'F' then Char.code h - 55
                             else Char.code h - 87
                           in
                           cp := (!cp * 16) + digit;
                           advance_char lx
                       | _ ->
                           lexer_error lx
                             "invalid escape sequence" lx.line lx.col
                     done;
                     utf8_encode buf !cp
                 | '\n' -> advance_char lx (* line continuation *)
                 | _ ->
                     lexer_error lx
                       (Printf.sprintf
                          "invalid escape sequence \\%c" esc)
                       lx.line (lx.col - 1)));
            go ())
    | Some '\\' when raw ->
        (* raw: backslash is literal, but an escaped quote does not end *)
        if peek_char_at lx 1 = Some quote then begin
          Buffer.add_char buf '\\';
          Buffer.add_char buf quote;
          advance_n lx 2;
          go ()
        end
        else begin
          Buffer.add_char buf '\\';
          advance_char lx;
          go ()
        end
    | Some c ->
        let len =
          if Char.code c < 0x80 then 1
          else
            match utf8_decode_at lx.input lx.pos with
            | Some (_, len) -> len
            | None -> 1
        in
        Buffer.add_substring buf lx.input lx.pos len;
        advance_char lx;
        go ()
  in
  go ();
  Buffer.contents buf

(* f-string body: literal text with {{ }} escapes and
   {expr} / {expr!r} / {expr:spec} interpolations.  The
   expression source is handed to the parser. *)
let lex_fstring_body lx ~quote ~triple ~begin_line ~begin_col =
  let parts = ref [] in
  let buf = Buffer.create 32 in
  let flush () =
    if Buffer.length buf > 0 then begin
      parts := Either.Left (Buffer.contents buf) :: !parts;
      Buffer.clear buf
    end
  in
  let rec go () =
    match peek_char lx with
    | None ->
        lexer_error lx "unfinished string literal" begin_line
          begin_col
    | Some '\n' when not triple ->
        lexer_error lx "unfinished string literal" begin_line
          begin_col
    | Some c when c = quote ->
        if triple then
          if peek_char_at lx 1 = Some quote
             && peek_char_at lx 2 = Some quote
          then advance_n lx 3
          else begin
            Buffer.add_char buf c;
            advance_char lx;
            go ()
          end
        else advance_char lx
    | Some '{' when peek_char_at lx 1 = Some '{' ->
        Buffer.add_char buf '{';
        advance_n lx 2;
        go ()
    | Some '}' when peek_char_at lx 1 = Some '}' ->
        Buffer.add_char buf '}';
        advance_n lx 2;
        go ()
    | Some '{' ->
        flush ();
        advance_char lx;
        let expr_line = lx.line in
        let expr_col = lx.col in
        let expr_buf = Buffer.create 32 in
        let depth = ref 0 in
        let rec collect () =
          match peek_char lx with
          | None ->
              lexer_error lx "unexpected end of file" begin_line
                begin_col
          | Some '}' when !depth = 0 -> advance_char lx
          | Some ('{' | '[' | '(') ->
              incr depth;
              Buffer.add_char expr_buf (Option.get (peek_char lx));
              advance_char lx;
              collect ()
          | Some ('}' | ']' | ')') ->
              decr depth;
              Buffer.add_char expr_buf (Option.get (peek_char lx));
              advance_char lx;
              collect ()
          | Some ('"' | '\'') as q ->
              (* copy quoted text verbatim *)
              let quote_char = Option.get q in
              Buffer.add_char expr_buf quote_char;
              advance_char lx;
              let rec copy () =
                match peek_char lx with
                | None -> ()
                | Some '\\' ->
                    Buffer.add_char expr_buf '\\';
                    advance_char lx;
                    (match peek_char lx with
                     | Some c ->
                         Buffer.add_char expr_buf c;
                         advance_char lx
                     | None -> ());
                    copy ()
                | Some c ->
                    Buffer.add_char expr_buf c;
                    advance_char lx;
                    if c <> quote_char then copy ()
              in
              copy ();
              collect ()
          | Some c ->
              Buffer.add_char expr_buf c;
              advance_char lx;
              collect ()
        in
        collect ();
        parts :=
          Either.Right
            ( Buffer.contents expr_buf,
              span_of lx.file expr_line expr_col lx.line lx.col )
          :: !parts;
        go ()
    | Some '\\' ->
        (* escapes inside f-strings follow string rules *)
        let save_pos = lx.pos in
        let save_line = lx.line in
        let save_col = lx.col in
        advance_char lx;
        (match peek_char lx with
         | Some ('n' | 'r' | 't' | '\\' | '\'' | '"' | 'a' | 'b'
                | 'f' | 'v' | '0') as esc ->
             let ch =
               match Option.get esc with
               | 'n' -> '\n'
               | 'r' -> '\r'
               | 't' -> '\t'
               | 'a' -> '\007'
               | 'b' -> '\008'
               | 'f' -> '\012'
               | 'v' -> '\011'
               | '0' -> '\000'
               | c -> c
             in
             Buffer.add_char buf ch;
             advance_char lx
         | _ ->
             lx.pos <- save_pos;
             lx.line <- save_line;
             lx.col <- save_col;
             Buffer.add_char buf '\\';
             advance_char lx);
        go ()
    | Some c ->
        let len =
          if Char.code c < 0x80 then 1
          else
            match utf8_decode_at lx.input lx.pos with
            | Some (_, len) -> len
            | None -> 1
        in
        Buffer.add_substring buf lx.input lx.pos len;
        advance_char lx;
        go ()
  in
  go ();
  flush ();
  List.rev !parts

let operators =
  [ "//="; "<<="; ">>="; "..."; "**"; "->"; "=="; "!="; "<=";
    ">="; "//"; "<<"; ">>"; "+="; "-="; "*="; "/="; "%=";
    "&="; "|="; "^=";
    "+"; "-"; "*"; "/"; "%"; "&"; "|"; "^"; "~"; "<"; ">";
    "="; "("; ")"; "["; "]"; "{"; "}"; ","; ":"; ";"; "." ]

let lex_number lx begin_line begin_col =
  let start = lx.pos in
  let is_float = ref false in
  (match (peek_char lx, peek_char_at lx 1, peek_char_at lx 2) with
   | Some '0', Some ('x' | 'X'), Some c
     when is_digit c || (c >= 'a' && c <= 'f')
          || (c >= 'A' && c <= 'F') ->
       advance_n lx 2;
       while
         match peek_char lx with
         | Some c ->
             is_digit c || (c >= 'a' && c <= 'f')
             || (c >= 'A' && c <= 'F')
         | None -> false
       do
         advance_char lx
       done
   | Some '0', Some ('o' | 'O'), Some c when c >= '0' && c <= '7' ->
       advance_n lx 2;
       while
         match peek_char lx with
         | Some c -> c >= '0' && c <= '7'
         | None -> false
       do
         advance_char lx
       done
   | Some '0', Some ('b' | 'B'), Some ('0' | '1') ->
       advance_n lx 2;
       while
         match peek_char lx with
         | Some ('0' | '1') -> true
         | _ -> false
       do
         advance_char lx
       done
   | _ ->
       while
         match peek_char lx with
         | Some c -> is_digit c          | None -> false
       do
         advance_char lx
       done;
       (match (peek_char lx, peek_char_at lx 1) with
        | Some '.', Some c when is_digit c ->
            is_float := true;
            advance_char lx;
            while
              match peek_char lx with
              | Some c -> is_digit c               | None -> false
            do
              advance_char lx
            done
        | _ -> ());
       (match peek_char lx with
        | Some ('e' | 'E') ->
            let next = peek_char_at lx 1 in
            let next2 = peek_char_at lx 2 in
            let exponent_ok =
              match next with
              | Some c when is_digit c -> true
              | Some ('+' | '-') ->
                  (match next2 with
                   | Some c -> is_digit c
                   | None -> false)
              | _ -> false
            in
            if exponent_ok then begin
              is_float := true;
              advance_char lx;
              (match peek_char lx with
               | Some ('+' | '-') -> advance_char lx
               | _ -> ());
              while
                match peek_char lx with
                | Some c -> is_digit c                 | None -> false
              do
                advance_char lx
              done
            end
        | _ -> ()));
  let text = String.sub lx.input start (lx.pos - start) in
  let span = lexer_span lx begin_line begin_col in
  if !is_float then
    { tdesc = T_float (float_of_string text); tspan = span }
  else
    let radix, digits =
      if String.length text > 2 && text.[0] = '0' then
        match text.[1] with
        | 'x' | 'X' -> (16, String.sub text 2 (String.length text - 2))
        | 'o' | 'O' -> (8, String.sub text 2 (String.length text - 2))
        | 'b' | 'B' -> (2, String.sub text 2 (String.length text - 2))
        | _ -> (10, text)
      else (10, text)
    in
    let value =
      match Bigint.of_digits_radix ~radix digits with
      | Some value -> value
      | None -> Bigint.zero
    in
    { tdesc = T_int value; tspan = span }

(* Full token stream with NEWLINE/INDENT/DEDENT. *)
let lex_all ~file input =
  let lx = { input; file; pos = 0; line = 1; col = 0 } in
  let tokens = ref [] in
  (* end of the last emitted token: the crate anchors
     indentation/tab diagnostics there *)
  let last_token_end = ref (span_of file 1 0 1 0) in
  let push tdesc begin_line begin_col =
    let tspan = lexer_span lx begin_line begin_col in
    (match tdesc with
     | T_newline | T_indent | T_dedent | T_eof -> ()
     | _ ->
         last_token_end :=
           span_of file tspan.end_line tspan.end_col
             tspan.end_line tspan.end_col);
    tokens := { tdesc; tspan } :: !tokens
  in
  let indent_stack = ref [ 0 ] in
  let bracket_depth = ref 0 in
  let at_line_start = ref true in
  let rec loop () =
    (* indentation handling at physical line starts,
       outside brackets *)
    if !at_line_start && !bracket_depth = 0 then begin
      let begin_line = lx.line in
      let indent = ref 0 in
      let blank = ref false in
      (* tabs in leading whitespace are rejected unless
         the line is blank or a comment; the diagnostic
         anchors at the previous token's end *)
      let leading_tab =
        let rec scan offset =
          match peek_char_at lx offset with
          | Some ' ' | Some '\r' -> scan (offset + 1)
          | Some '\t' -> (
              match scan (offset + 1) with
              | `Blank -> `Blank
              | _ -> `Tab)
          | Some ('\n' | '#') | None -> `Blank
          | Some _ -> `Content
        in
        scan 0 = `Tab
      in
      if leading_tab then
        raise_error "Parse error: tabs are not allowed"
          !last_token_end;
      let rec measure () =
        match peek_char lx with
        | Some ' ' ->
            incr indent;
            advance_char lx;
            measure ()
        | Some '\t' ->
            indent := (!indent / 8 + 1) * 8;
            advance_char lx;
            measure ()
        | Some '\r' ->
            advance_char lx;
            measure ()
        | Some '#' ->
            while
              match peek_char lx with
              | Some '\n' | None -> false
              | Some _ -> true
            do
              advance_char lx
            done;
            measure ()
        | Some '\n' ->
            blank := true;
            advance_char lx
        | None -> blank := true
        | Some _ -> ()
      in
      measure ();
      if !blank && peek_char lx <> None then begin
        at_line_start := true;
        loop ()
      end
      else if !blank then begin
        (* EOF after blank lines: fall through to the
           token branch, which emits dedents + EOF *)
        at_line_start := false;
        loop ()
      end
      else begin
        at_line_start := false;
        let current = List.hd !indent_stack in
        if !indent > current then begin
          indent_stack := !indent :: !indent_stack;
          push T_indent begin_line 0
        end
        else if !indent < current then begin
          let rec dedent () =
            match !indent_stack with
            | top :: rest when top > !indent ->
                indent_stack := rest;
                push T_dedent begin_line 0;
                dedent ()
            | _ -> ()
          in
          dedent ();
          if List.hd !indent_stack <> !indent then
            raise_error "Parse error: incorrect indentation"
              {
                file;
                begin_line = !last_token_end.begin_line;
                begin_col = !last_token_end.begin_col;
                end_line = begin_line;
                end_col = !indent;
              }
        end;
        loop ()
      end
    end
    else begin
      (* skip inline whitespace and comments *)
      let rec skip () =
        match peek_char lx with
        | Some '\t' ->
            raise_error "Parse error: tabs are not allowed"
              (span_of file lx.line lx.col lx.line lx.col)
        | Some (' ' | '\r') ->
            advance_char lx;
            skip ()
        | Some '#' ->
            while
              match peek_char lx with
              | Some '\n' | None -> false
              | Some _ -> true
            do
              advance_char lx
            done;
            skip ()
        | Some '\\' when peek_char_at lx 1 = Some '\n' ->
            advance_n lx 2;
            skip ()
        | _ -> ()
      in
      skip ();
      let begin_line = lx.line in
      let begin_col = lx.col in
      match peek_char lx with
      | None ->
          if !bracket_depth > 0 then begin
            (* unterminated bracket: the crate reports the
               missing expression at a synthetic newline *)
            push T_newline begin_line begin_col;
            push T_eof begin_line begin_col
          end
          else begin
          (* final newline + dedents *)
          (match !tokens with
           | { tdesc = T_newline; _ } :: _ | [] -> ()
           | _ -> push T_newline begin_line begin_col);
          List.iter
            (fun _ -> push T_dedent begin_line begin_col)
            (List.tl !indent_stack);
          push T_eof begin_line begin_col
          end
      | Some '\n' ->
          advance_char lx;
          if !bracket_depth = 0 then begin
            push T_newline begin_line begin_col;
            at_line_start := true
          end;
          loop ()
      | Some c when is_digit c
                    || (c = '.' && (match peek_char_at lx 1 with
                                    | Some d -> is_digit d
                                    | None -> false)) ->
          let token = lex_number lx begin_line begin_col in
          last_token_end :=
            span_of file token.tspan.end_line token.tspan.end_col
              token.tspan.end_line token.tspan.end_col;
          tokens := token :: !tokens;
          loop ()
      | Some c when is_ident_start c ->
          let start = lx.pos in
          while
            match peek_char lx with
            | Some c -> is_ident_char c
            | None -> false
          do
            advance_char lx
          done;
          let word = String.sub lx.input start (lx.pos - start) in
          let lower = String.lowercase_ascii word in
          let is_prefix =
            List.mem lower [ "r"; "b"; "f"; "rb"; "br"; "rf"; "fr" ]
          in
          (match peek_char lx with
           | Some ('"' | '\'') when is_prefix ->
               let quote = Option.get (peek_char lx) in
               let triple =
                 peek_char_at lx 1 = Some quote
                 && peek_char_at lx 2 = Some quote
               in
               advance_char lx;
               if triple then advance_n lx 2;
               let raw = String.contains lower 'r' in
               let bytes = String.contains lower 'b' in
               let fstring = String.contains lower 'f' in
               if fstring then
                 push
                   (T_fstring
                      (lex_fstring_body lx ~quote ~triple
                         ~begin_line ~begin_col))
                   begin_line begin_col
               else
                 let body =
                   lex_string_body lx ~quote ~triple ~raw ~bytes
                     ~begin_line ~begin_col
                 in
                 push
                   (if bytes then T_bytes body else T_string body)
                   begin_line begin_col
           | _ -> push (T_ident word) begin_line begin_col);
          loop ()
      | Some ('"' | '\'') ->
          let quote = Option.get (peek_char lx) in
          let triple =
            peek_char_at lx 1 = Some quote
            && peek_char_at lx 2 = Some quote
          in
          advance_char lx;
          if triple then advance_n lx 2;
          let body =
            lex_string_body lx ~quote ~triple ~raw:false
              ~bytes:false ~begin_line ~begin_col
          in
          push (T_string body) begin_line begin_col;
          loop ()
      | Some _ ->
          let rest =
            String.sub lx.input lx.pos
              (min 3 (String.length lx.input - lx.pos))
          in
          let matched =
            List.find_opt
              (fun op -> String.starts_with ~prefix:op rest)
              operators
          in
          (match matched with
           | Some op ->
               advance_n lx (String.length op);
               (match op with
                | "(" | "[" | "{" -> incr bracket_depth
                | ")" | "]" | "}" -> decr bracket_depth
                | _ -> ());
               push (T_op op) begin_line begin_col;
               loop ()
           | None ->
               lexer_error lx
                 (Printf.sprintf "unexpected character %S"
                    (String.sub lx.input lx.pos 1))
                 begin_line begin_col)
    end
  in
  loop ();
  Array.of_list (List.rev !tokens)

