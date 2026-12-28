(* JSON / JSONC values, mirroring how opencode parses configuration:
   core/src/config.ts uses jsonc-parser with allowTrailingComma, so
   comments and trailing commas are accepted in opencode.json and
   opencode.jsonc alike. Numbers keep their source text so printing
   round-trips exactly. *)

type t =
  | Null
  | Bool of bool
  | Number of string
  | String of string
  | Array of t list
  | Object of (string * t) list

type error = { message : string; offset : int; line : int; column : int }

let error_to_string e =
  Printf.sprintf "%s at line %d column %d" e.message e.line e.column

(* Bun JSON.parse SyntaxError wording (the original runtime):
   "SyntaxError: JSON Parse error: <detail>". Detail classes
   verified against Bun 1.4.4 for the common malformations. *)
let syntax_error_string text (e : error) =
  let trimmed = String.trim text in
  let detail =
    if trimmed = "" then "Unexpected EOF"
    else if
      (* unterminated string: odd unescaped quotes *)
      let quotes = ref 0 in
      String.iteri
        (fun i c ->
          if c = '"' && (i = 0 || text.[i - 1] <> '\\') then incr quotes)
        text;
      !quotes mod 2 = 1
    then "Unterminated string"
    else if e.offset >= String.length text then "Unexpected EOF"
    else
      let c = text.[e.offset] in
      match c with
      | '}' | ']' | ':' | ',' ->
          if
            c = '}' && e.offset > 0
            && (let j = ref (e.offset - 1) in
                while !j >= 0 && (text.[!j] = ' ' || text.[!j] = '\n'
                                  || text.[!j] = '\t' || text.[!j] = '\r')
                do decr j done;
                !j >= 0 && text.[!j] = ',')
          then "Property name must be a string literal"
          else Printf.sprintf "Unexpected token '%c'" c
      | _ ->
          if
            trimmed.[0] = '{'
            && not (String.contains trimmed ':')
          then "Expected '}'"
          else if
            (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
          then
            let j = ref e.offset in
            while
              !j < String.length text
              && ((text.[!j] >= 'a' && text.[!j] <= 'z')
                  || (text.[!j] >= 'A' && text.[!j] <= 'Z'))
            do incr j done;
            Printf.sprintf "Unexpected identifier %S"
              (String.sub text e.offset (!j - e.offset))
          else Printf.sprintf "Unexpected token '%c'" c
  in
  "SyntaxError: JSON Parse error: " ^ detail

let find key = function
  | Object fields ->
      List.find_map
        (fun (k, v) -> if String.equal k key then Some v else None)
        fields
  | _ -> None

let as_string = function String s -> Some s | _ -> None
let as_bool = function Bool b -> Some b | _ -> None
let as_array = function Array items -> Some items | _ -> None
let as_object = function Object fields -> Some fields | _ -> None

let as_float = function
  | Number raw -> float_of_string_opt raw
  | _ -> None

let as_int value =
  match as_float value with
  | Some f when Float.is_integer f && abs_float f < 9.007199254740992e15 ->
      Some (int_of_float f)
  | _ -> None

let rec equal a b =
  match (a, b) with
  | Null, Null -> true
  | Bool x, Bool y -> x = y
  | Number x, Number y -> (
      match (float_of_string_opt x, float_of_string_opt y) with
      | Some fx, Some fy -> fx = fy
      | _ -> x = y)
  | String x, String y -> x = y
  | Array xs, Array ys ->
      List.length xs = List.length ys && List.for_all2 equal xs ys
  | Object xs, Object ys ->
      List.length xs = List.length ys
      && List.for_all
           (fun (key, value) ->
             match find key (Object ys) with
             | Some other -> equal value other
             | None -> false)
           xs
  | _ -> false

(* --- printing --- *)

(* A lone surrogate from a \u escape is kept as its WTF-8 byte
   sequence (ED A0..BF 80..BF), mirroring the JS string code unit;
   printing escapes it back as \udXXX like JSON.stringify
   (dual-serve v2.5.1, par167). Raw input bytes never produce
   this sequence: the parser sanitizes invalid UTF-8 to U+FFFD. *)
let wtf8_surrogate_at s i =
  let n = String.length s in
  if
    i + 2 < n
    && Char.code s.[i] = 0xED
    && Char.code s.[i + 1] >= 0xA0
    && Char.code s.[i + 1] <= 0xBF
    && Char.code s.[i + 2] >= 0x80
    && Char.code s.[i + 2] <= 0xBF
  then
    Some
      (((Char.code s.[i] land 0x0F) lsl 12)
       lor ((Char.code s.[i + 1] land 0x3F) lsl 6)
       lor (Char.code s.[i + 2] land 0x3F))
  else None

let has_lone_surrogate s =
  let rec go i =
    i < String.length s
    && (wtf8_surrogate_at s i <> None || go (i + 1))
  in
  go 0

(* A string holding raw file bytes (a SKILL.md body, say) reaches
   the printer with invalid UTF-8 sequences. The original holds
   JS strings, decoded lossily on read, so JSON.stringify emits
   U+FFFD per WHATWG maximal subpart; copying the raw bytes made
   the whole response invalid JSON (par182 dual-serve). Valid
   sequences copy verbatim; a WTF-8 lone surrogate still escapes
   as \udXXX above. *)
let escape_into buf s =
  Buffer.add_char buf '"';
  let n = String.length s in
  let byte i = Char.code s.[i] in
  let cont i lo hi = i < n && byte i >= lo && byte i <= hi in
  let rec go i =
    if i < n then
      match wtf8_surrogate_at s i with
      | Some code ->
          Buffer.add_string buf (Printf.sprintf "\\u%04x" code);
          go (i + 3)
      | None -> (
          match s.[i] with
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
              Buffer.add_string buf
                (Printf.sprintf "\\u%04x" (Char.code c));
              go (i + 1)
          | c when Char.code c < 0x80 ->
              Buffer.add_char buf c;
              go (i + 1)
          | c ->
              let b = Char.code c in
              let width, lo, hi =
                if b >= 0xC2 && b <= 0xDF then (2, 0x80, 0xBF)
                else if b = 0xE0 then (3, 0xA0, 0xBF)
                else if b = 0xED then (3, 0x80, 0x9F)
                else if b >= 0xE1 && b <= 0xEF then (3, 0x80, 0xBF)
                else if b = 0xF0 then (4, 0x90, 0xBF)
                else if b = 0xF4 then (4, 0x80, 0x8F)
                else if b >= 0xF1 && b <= 0xF3 then (4, 0x80, 0xBF)
                else (0, 0, 0)
              in
              if width = 0 then begin
                Buffer.add_string buf "\xef\xbf\xbd";
                go (i + 1)
              end
              else begin
                let rec take k =
                  if k >= width then k
                  else if
                    cont (i + k)
                      (if k = 1 then lo else 0x80)
                      (if k = 1 then hi else 0xBF)
                  then take (k + 1)
                  else k
                in
                let taken = take 1 in
                if taken = width then
                  Buffer.add_substring buf s i width
                else Buffer.add_string buf "\xef\xbf\xbd";
                go (i + taken)
              end)
  in
  go 0;
  Buffer.add_char buf '"'

let to_buffer buf value =
  let rec go = function
    | Null -> Buffer.add_string buf "null"
    | Bool true -> Buffer.add_string buf "true"
    | Bool false -> Buffer.add_string buf "false"
    | Number raw -> Buffer.add_string buf raw
    | String s -> escape_into buf s
    | Array items ->
        Buffer.add_char buf '[';
        List.iteri
          (fun i item ->
            if i > 0 then Buffer.add_char buf ',';
            go item)
          items;
        Buffer.add_char buf ']'
    | Object fields ->
        Buffer.add_char buf '{';
        List.iteri
          (fun i (key, item) ->
            if i > 0 then Buffer.add_char buf ',';
            escape_into buf key;
            Buffer.add_char buf ':';
            go item)
          fields;
        Buffer.add_char buf '}'
  in
  go value

let to_string value =
  let buf = Buffer.create 256 in
  to_buffer buf value;
  Buffer.contents buf

let to_string_pretty value =
  let buf = Buffer.create 256 in
  let rec go indent = function
    | Array [] -> Buffer.add_string buf "[]"
    | Object [] -> Buffer.add_string buf "{}"
    | Array items ->
        Buffer.add_string buf "[\n";
        List.iteri
          (fun i item ->
            Buffer.add_string buf (String.make (indent + 2) ' ');
            go (indent + 2) item;
            if i < List.length items - 1 then Buffer.add_char buf ',';
            Buffer.add_char buf '\n')
          items;
        Buffer.add_string buf (String.make indent ' ');
        Buffer.add_char buf ']'
    | Object fields ->
        Buffer.add_string buf "{\n";
        List.iteri
          (fun i (key, item) ->
            Buffer.add_string buf (String.make (indent + 2) ' ');
            escape_into buf key;
            Buffer.add_string buf ": ";
            go (indent + 2) item;
            if i < List.length fields - 1 then Buffer.add_char buf ',';
            Buffer.add_char buf '\n')
          fields;
        Buffer.add_string buf (String.make indent ' ');
        Buffer.add_char buf '}'
    | scalar -> Buffer.add_string buf (to_string scalar)
  in
  go 0 value;
  Buffer.contents buf

(* --- parsing (JSONC: comments and trailing commas allowed) --- *)

exception Parse_error of error

let parse_gen strict input =
  let len = String.length input in
  let pos = ref 0 in
  let fail_at offset message =
    let line = ref 1 and line_start = ref 0 in
    for i = 0 to min offset len - 1 do
      if input.[i] = '\n' then begin
        incr line;
        line_start := i + 1
      end
    done;
    raise
      (Parse_error
         { message; offset; line = !line; column = offset - !line_start + 1 })
  in
  let fail message = fail_at !pos message in
  (* Allocation-free peek: [Some c] per character allocated a
     block on every step of the catalog decode. *)
  let at_end () = !pos >= len in
  let peek_is c = !pos < len && input.[!pos] = c in
  let rec skip_space_and_comments () =
    (* A leading UTF-8 BOM is accepted by jsonc-parser/Bun. *)
    if
      !pos = 0 && len >= 3 && input.[0] = '\xef' && input.[1] = '\xbb'
      && input.[2] = '\xbf'
    then begin
      pos := 3;
      skip_space_and_comments ()
    end
    else if peek_is ' ' || peek_is '\t' || peek_is '\n' || peek_is '\r'
    then begin
      incr pos;
      skip_space_and_comments ()
    end
    else if
      (not strict) && peek_is '/' && !pos + 1 < len && input.[!pos + 1] = '/'
    then begin
      while !pos < len && input.[!pos] <> '\n' do
        incr pos
      done;
      skip_space_and_comments ()
    end
    else if
      (not strict) && peek_is '/' && !pos + 1 < len && input.[!pos + 1] = '*'
    then begin
      let start = !pos in
      pos := !pos + 2;
      let rec scan () =
        if !pos + 1 >= len then fail_at start "Unterminated comment"
        else if input.[!pos] = '*' && input.[!pos + 1] = '/' then
          pos := !pos + 2
        else begin
          incr pos;
          scan ()
        end
      in
      scan ();
      skip_space_and_comments ()
    end
  in
  let expect_char c =
    if peek_is c then incr pos
    else fail (Printf.sprintf "Expected '%c'" c)
  in
  let utf8_encode buf code =
    if code < 0x80 then Buffer.add_char buf (Char.chr code)
    else if code < 0x800 then begin
      Buffer.add_char buf (Char.chr (0xC0 lor (code lsr 6)));
      Buffer.add_char buf (Char.chr (0x80 lor (code land 0x3F)))
    end
    else if code < 0x10000 then begin
      Buffer.add_char buf (Char.chr (0xE0 lor (code lsr 12)));
      Buffer.add_char buf (Char.chr (0x80 lor ((code lsr 6) land 0x3F)));
      Buffer.add_char buf (Char.chr (0x80 lor (code land 0x3F)))
    end
    else begin
      Buffer.add_char buf (Char.chr (0xF0 lor (code lsr 18)));
      Buffer.add_char buf (Char.chr (0x80 lor ((code lsr 12) land 0x3F)));
      Buffer.add_char buf (Char.chr (0x80 lor ((code lsr 6) land 0x3F)));
      Buffer.add_char buf (Char.chr (0x80 lor (code land 0x3F)))
    end
  in
  let parse_hex4 () =
    if !pos + 4 > len then fail "Invalid unicode escape";
    let value = ref 0 in
    for i = 0 to 3 do
      let c = input.[!pos + i] in
      let digit =
        match c with
        | '0' .. '9' -> Char.code c - Char.code '0'
        | 'a' .. 'f' -> Char.code c - Char.code 'a' + 10
        | 'A' .. 'F' -> Char.code c - Char.code 'A' + 10
        | _ -> fail "Invalid unicode escape"
      in
      value := (!value * 16) + digit
    done;
    pos := !pos + 4;
    !value
  in
  let parse_string () =
    expect_char '"';
    let buf = Buffer.create 64 in
    let rec loop () =
      (* Copy the plain run in one substring instead of a
         peek/alloc/add_char per character. *)
      let start = !pos in
      while
        !pos < len
        &&
        let c = input.[!pos] in
        c <> '"' && c <> '\\' && Char.code c >= 0x20
      do
        incr pos
      done;
      if !pos > start then begin
        (* The original decodes the body as UTF-8 before
           JSON.parse: invalid sequences become U+FFFD per
           WHATWG maximal subpart (par167). Valid runs (the
           overwhelmingly common case) copy verbatim. *)
        let stop = !pos in
        let byte i = Char.code input.[i] in
        let cont i lo hi = i < stop && byte i >= lo && byte i <= hi in
        let rec scan i =
          if i >= stop then true
          else
            let b = byte i in
            if b < 0x80 then scan (i + 1)
            else if b >= 0xC2 && b <= 0xDF then
              cont (i + 1) 0x80 0xBF && scan (i + 2)
            else if b = 0xE0 then
              cont (i + 1) 0xA0 0xBF && cont (i + 2) 0x80 0xBF
              && scan (i + 3)
            else if b = 0xED then
              cont (i + 1) 0x80 0x9F && cont (i + 2) 0x80 0xBF
              && scan (i + 3)
            else if b >= 0xE1 && b <= 0xEF then
              cont (i + 1) 0x80 0xBF && cont (i + 2) 0x80 0xBF
              && scan (i + 3)
            else if b = 0xF0 then
              cont (i + 1) 0x90 0xBF && cont (i + 2) 0x80 0xBF
              && cont (i + 3) 0x80 0xBF && scan (i + 4)
            else if b = 0xF4 then
              cont (i + 1) 0x80 0x8F && cont (i + 2) 0x80 0xBF
              && cont (i + 3) 0x80 0xBF && scan (i + 4)
            else if b >= 0xF1 && b <= 0xF3 then
              cont (i + 1) 0x80 0xBF && cont (i + 2) 0x80 0xBF
              && cont (i + 3) 0x80 0xBF && scan (i + 4)
            else false
        in
        if scan start then
          Buffer.add_substring buf input start (stop - start)
        else begin
          let rec emit i =
            if i < stop then
              let b = byte i in
              let width, lo, hi =
                if b >= 0xC2 && b <= 0xDF then (2, 0x80, 0xBF)
                else if b = 0xE0 then (3, 0xA0, 0xBF)
                else if b = 0xED then (3, 0x80, 0x9F)
                else if b >= 0xE1 && b <= 0xEF then (3, 0x80, 0xBF)
                else if b = 0xF0 then (4, 0x90, 0xBF)
                else if b = 0xF4 then (4, 0x80, 0x8F)
                else if b >= 0xF1 && b <= 0xF3 then (4, 0x80, 0xBF)
                else (0, 0, 0)
              in
              if b < 0x80 then begin
                Buffer.add_char buf input.[i];
                emit (i + 1)
              end
              else if width = 0 then begin
                utf8_encode buf 0xFFFD;
                emit (i + 1)
              end
              else begin
                (* Maximal subpart: the lead plus each valid
                   continuation consumed before the failure. *)
                let rec take k =
                  if k >= width then k
                  else if
                    cont (i + k)
                      (if k = 1 then lo else 0x80)
                      (if k = 1 then hi else 0xBF)
                  then take (k + 1)
                  else k
                in
                let taken = take 1 in
                if taken = width then
                  Buffer.add_substring buf input i width
                else utf8_encode buf 0xFFFD;
                emit (i + taken)
              end
          in
          emit start
        end
      end;
      if at_end () then fail "Unterminated string"
      else
        match input.[!pos] with
        | '"' ->
            incr pos;
            Buffer.contents buf
        | '\\' -> (
            incr pos;
            if at_end () then fail "Unterminated string"
            else
              let esc = input.[!pos] in
              incr pos;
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
                   let code = parse_hex4 () in
                   (* Lone surrogates stay lone code units in the
                      original JS string; keep them as WTF-8 and
                      let a following escape parse on its own
                      (par167). A valid pair still combines. *)
                   if code >= 0xD800 && code <= 0xDBFF then begin
                     let paired =
                       if
                         !pos + 5 < len
                         && input.[!pos] = '\\'
                         && input.[!pos + 1] = 'u'
                       then
                         let hex i =
                           match input.[!pos + 2 + i] with
                           | '0' .. '9' as c -> Char.code c - Char.code '0'
                           | 'a' .. 'f' as c ->
                               Char.code c - Char.code 'a' + 10
                           | 'A' .. 'F' as c ->
                               Char.code c - Char.code 'A' + 10
                           | _ -> -1
                         in
                         let digits = List.init 4 hex in
                         if List.exists (fun d -> d < 0) digits then None
                         else
                           let low =
                             List.fold_left
                               (fun acc d -> (acc * 16) + d)
                               0 digits
                           in
                           if low >= 0xDC00 && low <= 0xDFFF then
                             Some low
                           else None
                       else None
                     in
                     match paired with
                     | Some low ->
                         pos := !pos + 6;
                         utf8_encode buf
                           (0x10000 + ((code - 0xD800) lsl 10)
                            + (low - 0xDC00))
                     | None -> utf8_encode buf code
                   end
                   else utf8_encode buf code
               | _ -> fail "Invalid escape sequence");
              loop ())
        | _ -> fail "Control character in string"
    in
    loop ()
  in
  let parse_number () =
    let start = !pos in
    let digit_at i = i < len && input.[i] >= '0' && input.[i] <= '9' in
    if peek_is '-' then incr pos;
    (if at_end () then fail_at start "Invalid number"
     else
       match input.[!pos] with
       | '0' -> incr pos
       | '1' .. '9' ->
         while digit_at !pos do
           incr pos
         done
     | _ -> fail_at start "Invalid number");
    if peek_is '.' then begin
      incr pos;
      if not (digit_at !pos) then fail "Invalid number";
      while digit_at !pos do
        incr pos
      done
    end;
    (match if at_end () then '\000' else input.[!pos] with
     | 'e' | 'E' ->
         incr pos;
         (if peek_is '+' || peek_is '-' then incr pos);
         if not (digit_at !pos) then fail "Invalid number";
         while digit_at !pos do
           incr pos
         done
     | _ -> ());
    Number (String.sub input start (!pos - start))
  in
  let parse_literal word value =
    let start = !pos in
    if !pos + String.length word <= len
       && String.sub input !pos (String.length word) = word
    then begin
      pos := !pos + String.length word;
      value
    end
    else fail_at start ("Expected " ^ word)
  in
  (* JS object semantics: a duplicate key keeps its first
     position and takes the last value. *)
  let dedup_fields fields =
    let count = List.length fields in
    if count < 2 then fields
    else if count <= 32 then begin
      let rec has_dup = function
        | [] -> false
        | (key, _) :: rest ->
            List.exists (fun (k, _) -> String.equal k key) rest || has_dup rest
      in
      if not (has_dup fields) then fields
      else
        List.fold_left
          (fun acc (key, value) ->
            if List.exists (fun (k, _) -> String.equal k key) acc then
              List.map
                (fun (k, v) -> if String.equal k key then (k, value) else (k, v))
                acc
            else acc @ [ (key, value) ])
          [] fields
    end
    else begin
      let seen = Hashtbl.create 64 in
      let order = ref [] in
      List.iter
        (fun (key, value) ->
          if not (Hashtbl.mem seen key) then order := key :: !order;
          Hashtbl.replace seen key value)
        fields;
      List.rev_map (fun key -> (key, Hashtbl.find seen key)) !order
    end
  in
  (* Cooperative yield on large inputs: the catalog decode runs
     on a background thread, but OCaml systhreads share one
     runtime lock, so an 800ms multi-MB parse starves the TUI
     draw/input thread for its whole duration (draw measured at
     100-200ms/frame during startup catalog decode). Yielding
     every few thousand values lets frames interleave; small
     inputs never yield. *)
  let values = ref 0 in
  (* Depth cap (audit V3): unbounded nesting overflowed the
     stack (segfault) on hostile config/provider JSON. *)
  let max_depth = 512 in
  let rec parse_value depth =
    if depth > max_depth then fail "Maximum JSON nesting depth exceeded";
    if len > 262_144 then begin
      incr values;
      if !values land 0xFFF = 0 then Thread.yield ()
    end;
    skip_space_and_comments ();
    if at_end () then fail "Unexpected end of input"
    else
      match input.[!pos] with
      | '{' -> parse_object depth
      | '[' -> parse_array depth
      | '"' -> String (parse_string ())
      | 't' -> parse_literal "true" (Bool true)
      | 'f' -> parse_literal "false" (Bool false)
      | 'n' -> parse_literal "null" Null
      | '-' | '0' .. '9' -> parse_number ()
      | c -> fail (Printf.sprintf "Unexpected character '%c'" c)
  and parse_array depth =
    expect_char '[';
    skip_space_and_comments ();
    if peek_is ']' then begin
      incr pos;
      Array []
    end
    else
      let rec items acc =
        let value = parse_value (depth + 1) in
        skip_space_and_comments ();
        if at_end () then fail "Expected ',' or ']'"
        else
          match input.[!pos] with
          | ',' ->
              incr pos;
              skip_space_and_comments ();
              if peek_is ']' && not strict then begin
                incr pos;
                Array (List.rev (value :: acc))
              end
              else items (value :: acc)
          | ']' ->
              incr pos;
              Array (List.rev (value :: acc))
          | _ -> fail "Expected ',' or ']'"
      in
      items []
  and parse_object depth =
    expect_char '{';
    skip_space_and_comments ();
    if peek_is '}' then begin
      incr pos;
      Object []
    end
    else
      let rec fields acc =
        skip_space_and_comments ();
        let key =
          if peek_is '"' then parse_string ()
          else fail "Expected string key"
        in
        skip_space_and_comments ();
        expect_char ':';
        let value = parse_value (depth + 1) in
        skip_space_and_comments ();
        if at_end () then fail "Expected ',' or '}'"
        else
          match input.[!pos] with
          | ',' ->
              incr pos;
              skip_space_and_comments ();
              if peek_is '}' && not strict then begin
                incr pos;
                Object (dedup_fields (List.rev ((key, value) :: acc)))
              end
              else fields ((key, value) :: acc)
          | '}' ->
              incr pos;
              Object (dedup_fields (List.rev ((key, value) :: acc)))
          | _ -> fail "Expected ',' or '}'"
      in
      fields []
  in
  try
    let value = parse_value 0 in
    skip_space_and_comments ();
    if !pos <> len then fail "Unexpected trailing content";
    Ok value
  with Parse_error error -> Error error

let parse input = parse_gen false input

(* JS double printing (JSON.stringify of the JSON.parse value):
   1e3 -> 1000, 1.50 -> 1.5, -0 -> 0, 9007199254740993 ->
   9007199254740992, 1e21 -> 1e+21. Same algorithm as
   Config_load.js_number_text (par186). *)
let js_number_text value =
  if Float.is_nan value then "NaN"
  else if value = Float.infinity then "Infinity"
  else if value = Float.neg_infinity then "-Infinity"
  else if value = 0. then "0"
  else
    let rec shortest prec =
      let text = Printf.sprintf "%.*e" prec value in
      if float_of_string text = value || prec >= 17 then text
      else shortest (prec + 1)
    in
    let text = shortest 0 in
    let mantissa, exponent =
      match String.split_on_char 'e' text with
      | [ m; e ] -> (m, int_of_string e)
      | _ -> (text, 0)
    in
    let sign, mantissa =
      if String.length mantissa > 0 && mantissa.[0] = '-' then
        ("-", String.sub mantissa 1 (String.length mantissa - 1))
      else ("", mantissa)
    in
    let digits = String.concat "" (String.split_on_char '.' mantissa) in
    let digits =
      let rec strip d =
        if String.length d > 1 && d.[String.length d - 1] = '0' then
          strip (String.sub d 0 (String.length d - 1))
        else d
      in
      strip digits
    in
    let ndigits = String.length digits in
    if exponent >= 21 || exponent <= -7 then
      let mantissa =
        if ndigits = 1 then digits
        else String.sub digits 0 1 ^ "." ^ String.sub digits 1 (ndigits - 1)
      in
      Printf.sprintf "%s%se%s%d" sign mantissa
        (if exponent >= 0 then "+" else "-")
        (abs exponent)
    else if exponent >= ndigits - 1 then
      sign ^ digits ^ String.make (exponent - ndigits + 1) '0'
    else if exponent >= 0 then
      sign
      ^ String.sub digits 0 (exponent + 1)
      ^ "."
      ^ String.sub digits (exponent + 1) (ndigits - exponent - 1)
    else sign ^ "0." ^ String.make (-exponent - 1) '0' ^ digits

(* JS own-property order (Object.entries / JSON.stringify):
   canonical array-index keys ("0".."4294967294", no leading
   zeros) first in ascending numeric order, then the remaining
   string keys in insertion order. A duplicate key keeps its
   first position and takes the last value, as object
   construction does. *)
let js_entries fields =
  let index_of key =
    let len = String.length key in
    if
      len = 0 || len > 10
      || (len > 1 && key.[0] = '0')
      || not
           (String.for_all (fun c -> c >= '0' && c <= '9') key)
    then None
    else
      let value = Int64.of_string key in
      if value < 4294967295L then Some value else None
  in
  let deduped =
    List.fold_left
      (fun acc (key, value) ->
        if List.exists (fun (k, _) -> String.equal k key) acc then
          List.map
            (fun (k, v) -> if String.equal k key then (k, value) else (k, v))
            acc
        else acc @ [ (key, value) ])
      [] fields
  in
  let indices, rest =
    List.partition (fun (key, _) -> index_of key <> None) deduped
  in
  List.sort
    (fun (a, _) (b, _) ->
      Int64.compare (Option.get (index_of a)) (Option.get (index_of b)))
    indices
  @ rest

(* Finite numbers normalize to the JS double text; non-finite
   source text (1e400) is kept so schema finite checks still
   reject it instead of seeing null. *)
let rec normalize_js_numbers = function
  | Number text -> (
      match float_of_string_opt text with
      | Some value when Float.is_finite value -> Number (js_number_text value)
      | _ -> Number text)
  | Array items -> Array (List.map normalize_js_numbers items)
  | Object fields ->
      Object (List.map (fun (k, v) -> (k, normalize_js_numbers v)) fields)
  | value -> value

(* Strict JSON (no comments, no trailing commas): HTTP payload
   bodies decode with JSON.parse in the original, unlike config
   files which are JSONC. Numbers therefore carry JS double
   values, and verbatim echoes (prompt metadata etc.) print
   canonical double text (par189 dual-serve). *)
let parse_strict input =
  match parse_gen true input with
  | Ok value -> Ok (normalize_js_numbers value)
  | Error _ as error -> error

let parse_exn input =
  match parse input with
  | Ok value -> value
  | Error error -> failwith (error_to_string error)
