(* Minimal strict JSON value + codec for the app-server wire.

   Reuse note: shape follows ococ's lib/json.ml (read-only reference,
   no dune dependency on the ococ main library): numbers keep their
   source text so printing round-trips exactly, objects keep field
   order, [find]/[as_string]/... accessor naming mirrors it.  Unlike
   ococ's JSONC config parser this one is strict JSON (no comments,
   no trailing commas), matching upstream serde_json decoding of
   JSONRPCMessage in app-server-transport/src/transport/mod.rs
   (parse_incoming_message).  Duplicate object keys keep the
   last value, matching serde_json::Value Map insert
   (unit round 17).  Container nesting is capped at 127
   (serde_json recursion limit drops deeper lines) and a
   sole "$serde_json::private::Number" object with a valid
   JSON number string parses as that number, while any
   other private-key object fails the parse, matching
   serde_json arbitrary_precision Value decoding
   (unit round 18).  Raw input must be valid UTF-8
   (upstream stdin lines() yields String, so invalid
   bytes never reach serde_json; unit round 19). *)

type t =
  | Null
  | Bool of bool
  | Number of string
  | String of string
  | Array of t list
  | Object of (string * t) list

type error = { message : string; offset : int }

exception Parse_error of error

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

let as_int = function
  | Number text -> ( try Some (int_of_string text) with _ -> None)
  | _ -> None

let string_field key json =
  match find key json with Some (String s) -> Some s | _ -> None

let bool_field key json =
  match find key json with Some (Bool b) -> Some b | _ -> None

let obj fields = Object fields
let str s = String s
let bool b = Bool b
let int n = Number (string_of_int n)
let null = Null

let opt_string = function None -> Null | Some s -> String s
let opt_bool = function None -> Null | Some b -> Bool b

(* ---- printer (serde_json::to_string shape: compact, no spaces) ---- *)

let add_escaped buf s =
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

let to_string json =
  let buf = Buffer.create 256 in
  let rec go = function
    | Null -> Buffer.add_string buf "null"
    | Bool true -> Buffer.add_string buf "true"
    | Bool false -> Buffer.add_string buf "false"
    | Number text -> Buffer.add_string buf text
    | String s -> add_escaped buf s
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
          (fun i (k, v) ->
            if i > 0 then Buffer.add_char buf ',';
            add_escaped buf k;
            Buffer.add_char buf ':';
            go v)
          fields;
        Buffer.add_char buf '}'
  in
  go json;
  Buffer.contents buf

(* ---- parser ---- *)

let add_utf8 buf cp =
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

(* Strict UTF-8 validity (unit round 19): rejects
   overlong forms, UTF-8-encoded surrogates, code
   points above U+10FFFF, truncated sequences and
   lone continuation bytes. *)
(* RFC 3629 / Unicode scalar validity: rejects overlong
   forms, UTF-8-encoded surrogates, code points above
   U+10FFFF, truncated sequences and lone continuation
   bytes -- the set Rust String / serde_json accept. *)
let valid_utf8 text =
  let len = String.length text in
  let byte i = Char.code text.[i] in
  let continuation i = i < len && byte i land 0xC0 = 0x80 in
  let rec go i =
    if i >= len then true
    else
      let b = byte i in
      if b < 0x80 then go (i + 1)
      else if b >= 0xC2 && b <= 0xDF then
        continuation (i + 1) && go (i + 2)
      else if b = 0xE0 then
        i + 1 < len
        && byte (i + 1) >= 0xA0
        && byte (i + 1) <= 0xBF
        && continuation (i + 2)
        && go (i + 3)
      else if b >= 0xE1 && b <= 0xEC then
        continuation (i + 1) && continuation (i + 2) && go (i + 3)
      else if b = 0xED then
        (* exclude surrogates U+D800..U+DFFF *)
        i + 1 < len
        && byte (i + 1) >= 0x80
        && byte (i + 1) <= 0x9F
        && continuation (i + 2)
        && go (i + 3)
      else if b >= 0xEE && b <= 0xEF then
        continuation (i + 1) && continuation (i + 2) && go (i + 3)
      else if b = 0xF0 then
        i + 1 < len
        && byte (i + 1) >= 0x90
        && byte (i + 1) <= 0xBF
        && continuation (i + 2)
        && continuation (i + 3)
        && go (i + 4)
      else if b >= 0xF1 && b <= 0xF3 then
        continuation (i + 1)
        && continuation (i + 2)
        && continuation (i + 3)
        && go (i + 4)
      else if b = 0xF4 then
        i + 1 < len
        && byte (i + 1) >= 0x80
        && byte (i + 1) <= 0x8F
        && continuation (i + 2)
        && continuation (i + 3)
        && go (i + 4)
      else false
  in
  go 0

(* [preserve_duplicates] keeps every object member so
   envelope struct decode can fail a duplicated known
   field per variant (unit round 20); the plain [parse]
   is the serde_json::Value shape (last value wins). *)
let parse_gen preserve_duplicates text : (t, error) result =
  let len = String.length text in
  let pos = ref 0 in
  let fail message = raise (Parse_error { message; offset = !pos }) in
  let peek () = if !pos < len then Some text.[!pos] else None in
  let skip_ws () =
    while
      !pos < len
      && (text.[!pos] = ' ' || text.[!pos] = '\t' || text.[!pos] = '\n'
        || text.[!pos] = '\r')
    do
      incr pos
    done
  in
  let expect_char c =
    match peek () with
    | Some c' when c' = c -> incr pos
    | _ -> fail (Printf.sprintf "expected `%c`" c)
  in
  let parse_hex4 () =
    if !pos + 4 > len then fail "truncated \\u escape";
    let value = ref 0 in
    for i = 0 to 3 do
      let c = text.[!pos + i] in
      let digit =
        match c with
        | '0' .. '9' -> Char.code c - Char.code '0'
        | 'a' .. 'f' -> Char.code c - Char.code 'a' + 10
        | 'A' .. 'F' -> Char.code c - Char.code 'A' + 10
        | _ -> fail "invalid \\u escape"
      in
      value := (!value lsl 4) lor digit
    done;
    pos := !pos + 4;
    !value
  in
  let parse_string () =
    expect_char '"';
    let buf = Buffer.create 32 in
    let rec loop () =
      match peek () with
      | None -> fail "unterminated string"
      | Some '"' ->
          incr pos;
          Buffer.contents buf
      | Some '\\' -> (
          incr pos;
          match peek () with
          | None -> fail "unterminated escape"
          | Some esc ->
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
                  let cp = parse_hex4 () in
                  if cp >= 0xD800 && cp <= 0xDBFF then begin
                    (* high surrogate: expect a low surrogate escape *)
                    if !pos + 2 <= len && text.[!pos] = '\\'
                       && text.[!pos + 1] = 'u'
                    then begin
                      pos := !pos + 2;
                      let lo = parse_hex4 () in
                      if lo >= 0xDC00 && lo <= 0xDFFF then
                        add_utf8 buf
                          (0x10000 + ((cp - 0xD800) lsl 10) + (lo - 0xDC00))
                      else fail "invalid low surrogate"
                    end
                    else fail "lone leading surrogate in hex escape"
                  end
                  else if cp >= 0xDC00 && cp <= 0xDFFF then
                    fail "lone trailing surrogate in hex escape"
                  else add_utf8 buf cp
              | _ -> fail "invalid escape");
              loop ())
      | Some c when Char.code c < 0x20 ->
          fail "control character in string"
      | Some c ->
          Buffer.add_char buf c;
          incr pos;
          loop ()
    in
    loop ()
  in
  let parse_number () =
    let start = !pos in
    (match peek () with Some '-' -> incr pos | _ -> ());
    (match peek () with
    | Some '0' -> incr pos
    | Some ('1' .. '9') ->
        while
          match peek () with Some ('0' .. '9') -> true | _ -> false
        do
          incr pos
        done
    | _ -> fail "invalid number");
    (match peek () with
    | Some '.' ->
        incr pos;
        (match peek () with
        | Some ('0' .. '9') -> ()
        | _ -> fail "invalid number");
        while
          match peek () with Some ('0' .. '9') -> true | _ -> false
        do
          incr pos
        done
    | _ -> ());
    (match peek () with
    | Some ('e' | 'E') ->
        incr pos;
        (match peek () with Some ('+' | '-') -> incr pos | _ -> ());
        (match peek () with
        | Some ('0' .. '9') -> ()
        | _ -> fail "invalid number");
        while
          match peek () with Some ('0' .. '9') -> true | _ -> false
        do
          incr pos
        done
    | _ -> ());
    Number (String.sub text start (!pos - start))
  in
  let parse_literal literal value =
    let n = String.length literal in
    if !pos + n <= len && String.sub text !pos n = literal then begin
      pos := !pos + n;
      value
    end
    else fail "invalid literal"
  in
  (* JSON number grammar, for the arbitrary_precision
     private-number object below: a sole
     "$serde_json::private::Number" key whose string
     value is a valid number parses as that number; any
     other private-key object fails the whole Value
     parse upstream, so the line is dropped. *)
  let valid_number_text s =
    let n = String.length s in
    let digit i = i < n && s.[i] >= '0' && s.[i] <= '9' in
    let rec digits i = if digit i then digits (i + 1) else i in
    let i = if n > 0 && s.[0] = '-' then 1 else 0 in
    let i =
      if i < n && s.[i] = '0' then i + 1
      else if digit i then digits i
      else -1
    in
    let i =
      if i < 0 then i
      else if i < n && s.[i] = '.' then
        if digit (i + 1) then digits (i + 1) else -1
      else i
    in
    let i =
      if i < 0 then i
      else if i < n && (s.[i] = 'e' || s.[i] = 'E') then
        let j =
          if i + 1 < n && (s.[i + 1] = '+' || s.[i + 1] = '-') then i + 2
          else i + 1
        in
        if digit j then digits j else -1
      else i
    in
    i = n && n > 0
  in
  let object_of_fields fields =
    if List.mem_assoc "$serde_json::private::Number" fields then
      match fields with
      | [ (_, String number) ] when valid_number_text number ->
          Number number
      | _ -> fail "invalid private number object"
    else Object fields
  in
  let rec parse_value depth =
    skip_ws ();
    (* serde_json recursion limit: 127 nested containers
       parse, the 128th fails and the line is dropped *)
    (match peek () with
    | Some ('{' | '[') when depth >= 127 ->
        fail "recursion limit exceeded"
    | _ -> ());
    match peek () with
    | None -> fail "unexpected end of input"
    | Some '{' ->
        incr pos;
        skip_ws ();
        (match peek () with
        | Some '}' ->
            incr pos;
            Object []
        | _ ->
            let rec members acc =
              skip_ws ();
              let key = parse_string () in
              skip_ws ();
              expect_char ':';
              let value = parse_value (depth + 1) in
              skip_ws ();
              match peek () with
              | Some ',' ->
                  incr pos;
                  members ((key, value) :: acc)
              | Some '}' ->
                  incr pos;
                  (* serde_json::Value object (unit round 17):
                     a duplicated key keeps the LAST value,
                     at its first-occurrence position; the
                     shadowed value never reaches decode.
                     Envelope parse (unit round 20) preserves
                     members so struct decode sees duplicates;
                     Value subtrees are normalized there. *)
                  let fields = List.rev ((key, value) :: acc) in
                  if preserve_duplicates then object_of_fields fields
                  else
                    let rec dedupe acc = function
                      | [] -> List.rev acc
                      | (k, v) :: rest ->
                          if List.mem_assoc k acc then
                            dedupe
                              (List.map
                                 (fun (k', v') ->
                                   if k' = k then (k', v) else (k', v'))
                                 acc)
                              rest
                          else dedupe ((k, v) :: acc) rest
                    in
                    object_of_fields (dedupe [] fields)
              | _ -> fail "expected `,` or `}`"
            in
            members [])
    | Some '[' ->
        incr pos;
        skip_ws ();
        (match peek () with
        | Some ']' ->
            incr pos;
            Array []
        | _ ->
            let rec elements acc =
              let value = parse_value (depth + 1) in
              skip_ws ();
              match peek () with
              | Some ',' ->
                  incr pos;
                  elements (value :: acc)
              | Some ']' ->
                  incr pos;
                  Array (List.rev (value :: acc))
              | _ -> fail "expected `,` or `]`"
            in
            elements [])
    | Some '"' -> String (parse_string ())
    | Some 't' -> parse_literal "true" (Bool true)
    | Some 'f' -> parse_literal "false" (Bool false)
    | Some 'n' -> parse_literal "null" Null
    | Some ('-' | '0' .. '9') -> parse_number ()
    | Some c -> fail (Printf.sprintf "unexpected character `%c`" c)
  in
  try
    if not (valid_utf8 text) then fail "invalid utf-8";
    let value = parse_value 0 in
    skip_ws ();
    if !pos <> len then fail "trailing characters";
    Ok value
  with Parse_error e -> Error e

let parse text = parse_gen false text

(* Envelope entry parse: members preserved for the
   duplicate-known-field struct arms (unit round 20). *)
let parse_preserving_duplicates text = parse_gen true text
