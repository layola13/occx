(* Execpolicy Starlark evaluation corners, round 7: the
   value-semantics edges of the dialect parser.rs runs
   (Dialect::Extended + f-strings, GlobalsBuilder::standard plus
   prefix_rule / network_rule / host_executable), transcribed as
   pure decision functions the evaluator in Codex_execpolicy is
   measured against.  Transcription only; nothing is executed
   against a policy file here.

   Upstream (openai/codex 52baeae):
   - codex-rs/execpolicy/src/parser.rs (PolicyParser::parse:
     pending-validation snapshot, dialect, globals, eval, then
     validate only this file's examples; builtin argument shapes)
   - codex-rs/execpolicy-rules/src/{rule,policy,decision}.rs
     (pattern/example validation wording, via Codex_execpolicy)
   - starlark crate semantics for Dialect::Extended: integer
     floor division/modulo, slice normalization, string codepoint
     indexing, repr escaping, argument binding, short-circuit
     evaluation order, frozen values after load().

   Reuse: value type and policy types from Codex_execpolicy (the
   evaluator this module specifies corners for); no ococ Starlark
   evaluator exists to reuse. *)

module Ep = Codex_execpolicy

type value = Ep.value

(* ================================================================= *)
(* 1. Integer arithmetic corners                                     *)
(* ================================================================= *)

(* Starlark // is floor division and % takes the divisor's sign,
   unlike OCaml's truncating / and mod.  Division by zero is an
   evaluation error, not a value. *)
let floor_div a b : (int, string) result =
  if b = 0 then Error "integer division by zero"
  else
    let q = a / b in
    if a mod b <> 0 && (a < 0) <> (b < 0) then Ok (q - 1) else Ok q

let floor_mod a b : (int, string) result =
  if b = 0 then Error "integer modulo by zero"
  else
    match floor_div a b with
    | Ok q -> Ok (a - (q * b))
    | Error e -> Error e

(* Plain / on ints is also floor division in Starlark (there is
   no float result for int/int in the extended dialect's integer
   path used by .rules files). *)
let int_divide = floor_div

(* Bitwise operators exist in the extended dialect with Python
   precedence: | lowest, then ^, then &, then << >>, then
   additive.  ~x = -x-1.  Negative shift counts are errors;
   right shift is arithmetic (floor). *)
let bitwise_or a b = a lor b
let bitwise_xor a b = a lxor b
let bitwise_and a b = a land b
let bitwise_not a = lnot a

let shift_left a n : (int, string) result =
  if n < 0 then Error "negative shift count" else Ok (a lsl n)

let shift_right a n : (int, string) result =
  if n < 0 then Error "negative shift count" else Ok (a asr n)

(* Operator precedence table (loosest to tightest), for the
   evaluator's recursive descent levels. *)
let precedence_table =
  [ "conditional (x if c else y)";
    "or";
    "and";
    "not (unary)";
    "comparison == != < <= > >= in / not in (chainable)";
    "|";
    "^";
    "&";
    "<< >>";
    "+ - (binary)";
    "* / // %";
    "unary + - ~";
    "postfix index/slice/call/method";
    "primary" ]

(* Integer literal forms: decimal, 0x hex, 0o octal, 0b binary;
   underscores may separate digits but may not lead, trail, or
   double.  A leading zero on a multi-digit decimal is not an
   octal literal in Starlark. *)
let parse_int_literal (text : string) : (int, string) result =
  let n = String.length text in
  if n = 0 then Error "empty integer literal"
  else if text.[0] = '_' || text.[n - 1] = '_' then
    Error "integer literal may not start or end with underscore"
  else
    let rec double_underscore i =
      i + 1 < n && (text.[i] = '_' && text.[i + 1] = '_' || double_underscore (i + 1))
    in
    if double_underscore 0 then Error "integer literal may not contain __"
    else
      let digits = String.concat "" (String.split_on_char '_' text) in
      let body, radix =
        if String.length digits > 2 && String.sub digits 0 2 = "0x" then
          (String.sub digits 2 (String.length digits - 2), 16)
        else if String.length digits > 2 && String.sub digits 0 2 = "0o" then
          (String.sub digits 2 (String.length digits - 2), 8)
        else if String.length digits > 2 && String.sub digits 0 2 = "0b" then
          (String.sub digits 2 (String.length digits - 2), 2)
        else (digits, 10)
      in
      if body = "" then Error "integer literal has no digits"
      else
        let digit_value c =
          if c >= '0' && c <= '9' then Char.code c - Char.code '0'
          else if c >= 'a' && c <= 'f' then Char.code c - Char.code 'a' + 10
          else if c >= 'A' && c <= 'F' then Char.code c - Char.code 'A' + 10
          else -1
        in
        let rec go i acc =
          if i >= String.length body then Ok acc
          else
            let d = digit_value body.[i] in
            if d < 0 || d >= radix then
              Error (Printf.sprintf "invalid digit in integer literal %s" text)
            else go (i + 1) ((acc * radix) + d)
        in
        go 0 0

(* ================================================================= *)
(* 2. Comparison, equality, hashability                              *)
(* ================================================================= *)

(* Equality is structural and type-strict except int/bool are
   distinct types (True == 1 is False in Starlark).  Ordering
   comparisons require comparable types: int/int, string/string,
   list/list and tuple/tuple lexicographically; cross-type
   ordering is an error, cross-type equality is just False.
   Chained comparisons a < b < c evaluate b once and
   short-circuit. *)
let rec value_equal (a : value) (b : value) : bool =
  match (a, b) with
  | Ep.VString x, Ep.VString y -> x = y
  | Ep.VBool x, Ep.VBool y -> x = y
  | Ep.VInt x, Ep.VInt y -> x = y
  | Ep.VNone, Ep.VNone -> true
  | Ep.VList xs, Ep.VList ys | Ep.VTuple xs, Ep.VTuple ys ->
      List.length xs = List.length ys && List.for_all2 value_equal xs ys
  | Ep.VDict xs, Ep.VDict ys ->
      List.length xs = List.length ys
      && List.for_all
           (fun (k, v) ->
             List.exists
               (fun (k', v') -> value_equal k k' && value_equal v v')
               ys)
           xs
  | Ep.VFunction f, Ep.VFunction g -> f.Ep.fn_name = g.Ep.fn_name
  | _ -> false

let rec value_compare (a : value) (b : value) : (int, string) result =
  match (a, b) with
  | Ep.VInt x, Ep.VInt y -> Ok (compare x y)
  | Ep.VString x, Ep.VString y -> Ok (String.compare x y)
  | Ep.VBool x, Ep.VBool y -> Ok (compare x y)
  | (Ep.VList xs, Ep.VList ys) | (Ep.VTuple xs, Ep.VTuple ys) ->
      let rec go = function
        | [], [] -> Ok 0
        | [], _ -> Ok (-1)
        | _, [] -> Ok 1
        | x :: xs, y :: ys -> (
            match value_compare x y with
            | Ok 0 -> go (xs, ys)
            | other -> other)
      in
      go (xs, ys)
  | _ ->
      Error
        (Printf.sprintf "%s and %s are not comparable"
           (Ep.value_type_name a) (Ep.value_type_name b))

(* Dict keys / set-like membership require hashable values:
   None, bool, int, string, and tuples of hashable values.
   Lists and dicts are unhashable. *)
let rec is_hashable : value -> bool = function
  | Ep.VNone | Ep.VBool _ | Ep.VInt _ | Ep.VString _ -> true
  | Ep.VTuple items -> List.for_all is_hashable items
  | Ep.VList _ | Ep.VDict _ | Ep.VFunction _ -> false

let unhashable_error v =
  Printf.sprintf "unhashable type: %s" (Ep.value_type_name v)

(* Membership: `in` over list/tuple (equality), string (substring,
   empty needle is contained), dict (key presence); `not in` is
   its negation with the same evaluation order. *)
let contains (container : value) (item : value) : (bool, string) result =
  match container with
  | Ep.VList items | Ep.VTuple items ->
      Ok (List.exists (value_equal item) items)
  | Ep.VString haystack -> (
      match item with
      | Ep.VString needle ->
          let n = String.length needle and m = String.length haystack in
          let rec find i =
            i + n <= m && (String.sub haystack i n = needle || find (i + 1))
          in
          Ok (n = 0 || find 0)
      | other ->
          Error
            (Printf.sprintf "argument of type %s is not iterable"
               (Ep.value_type_name other)))
  | Ep.VDict pairs -> Ok (List.exists (fun (k, _) -> value_equal k item) pairs)
  | other ->
      Error
        (Printf.sprintf "argument of type %s is not iterable"
           (Ep.value_type_name other))

(* ================================================================= *)
(* 3. Short-circuit evaluation order                                 *)
(* ================================================================= *)

(* and/or return operand values (not booleans) and do not
   evaluate the right side when the left decides; conditional
   expressions evaluate the condition first, then exactly one
   branch.  These thunk forms are the semantics; an evaluator
   that parses-and-evaluates both sides eagerly would surface
   errors (undefined names, fail()) from untaken branches. *)
let eval_and (left : value) (right : unit -> value) : value =
  if Ep.value_truthy left then right () else left

let eval_or (left : value) (right : unit -> value) : value =
  if Ep.value_truthy left then left else right ()

let eval_conditional (cond : value) (then_ : unit -> value)
    (else_ : unit -> value) : value =
  if Ep.value_truthy cond then then_ () else else_ ()

(* Chained comparison: middle operands evaluate once, left to
   right, stopping at the first false link. *)
let eval_chain (first : value)
    (links : (string * (unit -> value)) list) : (bool, string) result =
  let apply op cmp =
    match op with
    | "==" -> cmp = 0
    | "!=" -> cmp <> 0
    | "<" -> cmp < 0
    | "<=" -> cmp <= 0
    | ">" -> cmp > 0
    | ">=" -> cmp >= 0
    | _ -> false
  in
  let rec go left = function
    | [] -> Ok true
    | (op, thunk) :: rest -> (
        let right = thunk () in
        if op = "in" || op = "not in" then
          match contains right left with
          | Error e -> Error e
          | Ok found ->
              if (op = "in") = found then go right rest else Ok false
        else if op = "==" || op = "!=" then
          let eq = value_equal left right in
          if (op = "==") = eq then go right rest else Ok false
        else
          match value_compare left right with
          | Error e -> Error e
          | Ok cmp -> if apply op cmp then go right rest else Ok false)
  in
  go first links

(* ================================================================= *)
(* 4. Strings: codepoints, escapes, repr, format                     *)
(* ================================================================= *)

(* Starlark strings are sequences of Unicode codepoints for
   len/index/slice/iteration, not bytes. *)
let utf8_codepoints (s : string) : string list =
  let n = String.length s in
  let rec go i acc =
    if i >= n then List.rev acc
    else
      let len =
        let b = Char.code s.[i] in
        if b < 0x80 then 1
        else if b < 0xE0 then 2
        else if b < 0xF0 then 3
        else 4
      in
      let len = min len (n - i) in
      go (i + len) (String.sub s i len :: acc)
  in
  go 0 []

let string_len s = List.length (utf8_codepoints s)

let string_index s index : (string, string) result =
  let points = utf8_codepoints s in
  let n = List.length points in
  let i = if index < 0 then n + index else index in
  if i < 0 || i >= n then Error "index out of range" else Ok (List.nth points i)

(* Slice normalization with step (Python/Starlark rules): step 0
   is an error; negative step walks backwards with defaults
   start=last, stop=before-first; bounds clamp, never error. *)
let slice_indices ~length ~start ~stop ~step : (int list, string) result =
  let step = Option.value step ~default:1 in
  if step = 0 then Error "slice step cannot be zero"
  else
    let clamp_forward i =
      let i = if i < 0 then length + i else i in
      max 0 (min length i)
    in
    let clamp_backward i =
      let i = if i < 0 then length + i else i in
      max (-1) (min (length - 1) i)
    in
    if step > 0 then
      let lo = clamp_forward (Option.value start ~default:0) in
      let hi = clamp_forward (Option.value stop ~default:length) in
      let rec go i acc = if i < hi then go (i + step) (i :: acc) else List.rev acc in
      Ok (go lo [])
    else
      let hi = clamp_backward (Option.value start ~default:(length - 1)) in
      let lo = clamp_backward (Option.value stop ~default:(-length - 1)) in
      let rec go i acc = if i > lo then go (i + step) (i :: acc) else List.rev acc in
      Ok (go hi [])

let string_slice s ~start ~stop ~step : (string, string) result =
  let points = utf8_codepoints s in
  match slice_indices ~length:(List.length points) ~start ~stop ~step with
  | Error e -> Error e
  | Ok indices -> Ok (String.concat "" (List.map (List.nth points) indices))

let list_slice items ~start ~stop ~step : (value list, string) result =
  match slice_indices ~length:(List.length items) ~start ~stop ~step with
  | Error e -> Error e
  | Ok indices -> Ok (List.map (List.nth items) indices)

(* String literal forms: single/double quotes, triple-quoted
   (newlines literal), r-prefix raw (no escape processing except
   a backslash still prevents quote termination), and the usual
   backslash escapes: n r t backslash quote a b f v, octal up to
   3 digits, xHH, uXXXX, UXXXXXXXX.  Unknown escapes are errors
   in Starlark, not literal characters. *)
let decode_escape (s : string) (i : int) : (string * int, string) result =
  (* s.[i] is the character after the backslash. *)
  let n = String.length s in
  if i >= n then Error "unterminated escape sequence"
  else
    let hex_value c =
      if c >= '0' && c <= '9' then Char.code c - Char.code '0'
      else if c >= 'a' && c <= 'f' then Char.code c - Char.code 'a' + 10
      else if c >= 'A' && c <= 'F' then Char.code c - Char.code 'A' + 10
      else -1
    in
    let take_hex count =
      if i + count >= n then Error "truncated hex escape"
      else
        let rec go j acc =
          if j > count then Ok acc
          else
            let d = hex_value s.[i + j] in
            if d < 0 then Error "invalid hex escape" else go (j + 1) ((acc * 16) + d)
        in
        go 1 0
    in
    let encode code =
      let buf = Buffer.create 4 in
      (try Buffer.add_utf_8_uchar buf (Uchar.of_int code)
       with Invalid_argument _ -> Buffer.add_utf_8_uchar buf Uchar.rep);
      Buffer.contents buf
    in
    match s.[i] with
    | 'n' -> Ok ("\n", i + 1)
    | 'r' -> Ok ("\r", i + 1)
    | 't' -> Ok ("\t", i + 1)
    | '\\' -> Ok ("\\", i + 1)
    | '\'' -> Ok ("'", i + 1)
    | '"' -> Ok ("\"", i + 1)
    | 'a' -> Ok ("\007", i + 1)
    | 'b' -> Ok ("\008", i + 1)
    | 'f' -> Ok ("\012", i + 1)
    | 'v' -> Ok ("\011", i + 1)
    | 'x' -> (
        match take_hex 2 with
        | Ok code -> Ok (encode code, i + 3)
        | Error e -> Error e)
    | 'u' -> (
        match take_hex 4 with
        | Ok code -> Ok (encode code, i + 5)
        | Error e -> Error e)
    | 'U' -> (
        match take_hex 8 with
        | Ok code -> Ok (encode code, i + 9)
        | Error e -> Error e)
    | c when c >= '0' && c <= '7' ->
        let rec go j acc =
          if j < 3 && i + j < n && s.[i + j] >= '0' && s.[i + j] <= '7' then
            go (j + 1) ((acc * 8) + (Char.code s.[i + j] - Char.code '0'))
          else (acc, i + j)
        in
        let code, next = go 0 0 in
        Ok (encode code, next)
    | c -> Error (Printf.sprintf "invalid escape sequence \\%c" c)

(* repr(): double-quoted, escaping quote, backslash, and control
   characters as \n \r \t or \xHH; printable Unicode passes
   through. *)
let string_repr (s : string) : string =
  let buf = Buffer.create (String.length s + 2) in
  Buffer.add_char buf '"';
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string buf "\\\""
      | '\\' -> Buffer.add_string buf "\\\\"
      | '\n' -> Buffer.add_string buf "\\n"
      | '\r' -> Buffer.add_string buf "\\r"
      | '\t' -> Buffer.add_string buf "\\t"
      | c when Char.code c < 0x20 || Char.code c = 0x7f ->
          Buffer.add_string buf (Printf.sprintf "\\x%02x" (Char.code c))
      | c -> Buffer.add_char buf c)
    s;
  Buffer.add_char buf '"';
  Buffer.contents buf

let rec value_repr_corner : value -> string = function
  | Ep.VString s -> string_repr s
  | Ep.VList items ->
      "[" ^ String.concat ", " (List.map value_repr_corner items) ^ "]"
  | Ep.VTuple items ->
      "(" ^ String.concat ", " (List.map value_repr_corner items)
      ^ (if List.length items = 1 then "," else "") ^ ")"
  | Ep.VDict pairs ->
      "{"
      ^ String.concat ", "
          (List.map
             (fun (k, v) -> value_repr_corner k ^ ": " ^ value_repr_corner v)
             pairs)
      ^ "}"
  | other -> Ep.value_to_string other

(* Percent-formatting corners: literal percent, s/r/d verbs
   (bool rejected for d), width/zero-pad/left-justify; too few
   arguments and leftover arguments are both errors (a single
   non-tuple argument counts as one). *)
let starlark_percent_format (fmt : string) (arg : value) : (string, string) result =
  let args = match arg with Ep.VTuple items -> items | single -> [ single ] in
  let remaining = ref args in
  let buf = Buffer.create (String.length fmt) in
  let n = String.length fmt in
  let error = ref None in
  let i = ref 0 in
  while !i < n && !error = None do
    if fmt.[!i] <> '%' then begin
      Buffer.add_char buf fmt.[!i];
      incr i
    end
    else if !i + 1 >= n then error := Some "incomplete format specifier"
    else if fmt.[!i + 1] = '%' then begin
      Buffer.add_char buf '%';
      i := !i + 2
    end
    else begin
      let j = ref (!i + 1) in
      let left = ref false and zero = ref false in
      while !j < n && (fmt.[!j] = '-' || fmt.[!j] = '0' || fmt.[!j] = '+'
                       || fmt.[!j] = ' ') do
        if fmt.[!j] = '-' then left := true;
        if fmt.[!j] = '0' then zero := true;
        incr j
      done;
      let width = ref 0 in
      while !j < n && fmt.[!j] >= '0' && fmt.[!j] <= '9' do
        width := (!width * 10) + (Char.code fmt.[!j] - Char.code '0');
        incr j
      done;
      if !j >= n then error := Some "incomplete format specifier"
      else
        let verb = fmt.[!j] in
        (match !remaining with
         | [] -> error := Some "not enough arguments for format string"
         | value :: rest -> (
             remaining := rest;
             let rendered =
               match (verb, value) with
               | 's', v -> Ok (Ep.value_to_string v)
               | 'r', v -> Ok (value_repr_corner v)
               | 'd', Ep.VInt num -> Ok (string_of_int num)
               | 'd', other ->
                   Error
                     (Printf.sprintf "%%d format: a number is required, not %s"
                        (Ep.value_type_name other))
               | other, _ ->
                   Error (Printf.sprintf "unsupported format character %%%c" other)
             in
             match rendered with
             | Error e -> error := Some e
             | Ok text ->
                 let pad_len = max 0 (!width - String.length text) in
                 if !left then begin
                   Buffer.add_string buf text;
                   Buffer.add_string buf (String.make pad_len ' ')
                 end
                 else if !zero && verb = 'd' then begin
                   if String.length text > 0 && text.[0] = '-' then begin
                     Buffer.add_char buf '-';
                     Buffer.add_string buf (String.make pad_len '0');
                     Buffer.add_string buf
                       (String.sub text 1 (String.length text - 1))
                   end
                   else begin
                     Buffer.add_string buf (String.make pad_len '0');
                     Buffer.add_string buf text
                   end
                 end
                 else begin
                   Buffer.add_string buf (String.make pad_len ' ');
                   Buffer.add_string buf text
                 end));
        i := !j + 1
    end
  done;
  match !error with
  | Some e -> Error e
  | None ->
      if !remaining <> [] then
        Error "not all arguments converted during string formatting"
      else Ok (Buffer.contents buf)

(* f-string corners: {{ and }} are literal braces; !r / !s
   conversions apply repr/str before the format spec; the format
   spec subset is [[fill]align][width] with align < > ^, applied
   to the converted text. *)
let apply_format_spec (text : string) (spec : string) : string =
  let n = String.length spec in
  if n = 0 then text
  else
    let fill, align, rest =
      if n >= 2 && List.mem spec.[1] [ '<'; '>'; '^' ] then
        (spec.[0], spec.[1], String.sub spec 2 (n - 2))
      else if List.mem spec.[0] [ '<'; '>'; '^' ] then
        (' ', spec.[0], String.sub spec 1 (n - 1))
      else (' ', '>', spec)
    in
    let width = try int_of_string rest with _ -> 0 in
    let pad = max 0 (width - string_len text) in
    match align with
    | '<' -> text ^ String.make pad fill
    | '^' ->
        let left = pad / 2 in
        String.make left fill ^ text ^ String.make (pad - left) fill
    | _ -> String.make pad fill ^ text

let fstring_convert (value : value) (conversion : char option) : string =
  match conversion with
  | Some 'r' -> value_repr_corner value
  | Some 's' | None -> Ep.value_to_string value
  | Some _ -> Ep.value_to_string value

(* ================================================================= *)
(* 5. String/list/dict method corners                                *)
(* ================================================================= *)

(* split: no-arg splits on runs of whitespace and drops empties;
   explicit separator (any length) keeps empties; maxsplit caps
   from the left (rsplit from the right); empty separator is an
   error. *)
let split_whitespace s =
  let points = utf8_codepoints s in
  let is_ws p = List.mem p [ " "; "\t"; "\n"; "\r"; "\011"; "\012" ] in
  let rec go acc current = function
    | [] -> List.rev (if current = "" then acc else current :: acc)
    | p :: rest ->
        if is_ws p then
          go (if current = "" then acc else current :: acc) "" rest
        else go acc (current ^ p) rest
  in
  go [] "" points

let split_sep s sep ~maxsplit : (string list, string) result =
  if sep = "" then Error "empty separator"
  else
    let n = String.length s and m = String.length sep in
    let rec go i splits acc =
      if maxsplit >= 0 && splits >= maxsplit then
        List.rev (String.sub s i (n - i) :: acc)
      else
        let rec find j =
          if j + m > n then None
          else if String.sub s j m = sep then Some j
          else find (j + 1)
        in
        match find i with
        | None -> List.rev (String.sub s i (n - i) :: acc)
        | Some j -> go (j + m) (splits + 1) (String.sub s i (j - i) :: acc)
    in
    Ok (go 0 0 [])

let rsplit_sep s sep ~maxsplit : (string list, string) result =
  match split_sep s sep ~maxsplit:(-1) with
  | Error e -> Error e
  | Ok parts ->
      if maxsplit < 0 || List.length parts <= maxsplit + 1 then Ok parts
      else
        let keep = List.length parts - maxsplit - 1 in
        let rec take i = function
          | [] -> []
          | x :: rest -> if i < keep then x :: take (i + 1) rest else []
        in
        let rec drop i = function
          | [] -> []
          | _ :: _ as xs -> if i < keep then drop (i + 1) xs else xs
        in
        Ok (String.concat sep (take 0 parts) :: drop 0 parts)

(* strip/lstrip/rstrip take an optional character set (any of
   those codepoints), default whitespace. *)
let strip_chars s chars ~left ~right =
  let points = utf8_codepoints s in
  let set =
    match chars with
    | None -> [ " "; "\t"; "\n"; "\r"; "\011"; "\012" ]
    | Some c -> utf8_codepoints c
  in
  let rec drop_left = function
    | p :: rest when List.mem p set -> drop_left rest
    | xs -> xs
  in
  let points = if left then drop_left points else points in
  let points =
    if right then List.rev (drop_left (List.rev points)) else points
  in
  String.concat "" points

(* replace with count; empty old inserts between codepoints
   (count-limited).  startswith/endswith accept a tuple of
   candidates.  removeprefix/removesuffix are no-ops when absent.
   partition/rpartition return (before, sep, after) with empty
   sep when not found. *)
let replace_count s old new_ ~count =
  if old = "" then
    let points = utf8_codepoints s in
    let buf = Buffer.create (String.length s) in
    let inserted = ref 0 in
    let maybe_insert () =
      if count < 0 || !inserted < count then begin
        Buffer.add_string buf new_;
        incr inserted
      end
    in
    maybe_insert ();
    List.iter
      (fun p ->
        Buffer.add_string buf p;
        maybe_insert ())
      points;
    Buffer.contents buf
  else
    let n = String.length s and m = String.length old in
    let buf = Buffer.create n in
    let i = ref 0 and done_ = ref 0 in
    while !i < n do
      if
        (count < 0 || !done_ < count)
        && !i + m <= n
        && String.sub s !i m = old
      then begin
        Buffer.add_string buf new_;
        i := !i + m;
        incr done_
      end
      else begin
        Buffer.add_char buf s.[!i];
        incr i
      end
    done;
    Buffer.contents buf

let startswith_any s candidates =
  List.exists
    (fun prefix ->
      String.length s >= String.length prefix
      && String.sub s 0 (String.length prefix) = prefix)
    candidates

let endswith_any s candidates =
  List.exists
    (fun suffix ->
      String.length s >= String.length suffix
      && String.sub s (String.length s - String.length suffix)
           (String.length suffix)
         = suffix)
    candidates

let removeprefix s prefix =
  if startswith_any s [ prefix ] then
    String.sub s (String.length prefix) (String.length s - String.length prefix)
  else s

let removesuffix s suffix =
  if endswith_any s [ suffix ] then
    String.sub s 0 (String.length s - String.length suffix)
  else s

let partition s sep : (string * string * string, string) result =
  if sep = "" then Error "empty separator"
  else
    let n = String.length s and m = String.length sep in
    let rec find j =
      if j + m > n then None
      else if String.sub s j m = sep then Some j
      else find (j + 1)
    in
    match find 0 with
    | None -> Ok (s, "", "")
    | Some j ->
        Ok
          ( String.sub s 0 j,
            sep,
            String.sub s (j + m) (n - j - m) )

let rpartition s sep : (string * string * string, string) result =
  if sep = "" then Error "empty separator"
  else
    let n = String.length s and m = String.length sep in
    let rec find j =
      if j < 0 then None
      else if String.sub s j m = sep then Some j
      else find (j - 1)
    in
    match find (n - m) with
    | None -> Ok ("", "", s)
    | Some j ->
        Ok (String.sub s 0 j, sep, String.sub s (j + m) (n - j - m))

(* List mutation corners: append/extend/insert/remove/pop/clear
   mutate in place and return None (a discarded append still
   takes effect); index raises when absent (the string find/index
   distinction: find returns -1, index raises); sort is stable
   and accepts reverse.  Frozen lists (from load()) reject every
   mutation. *)
type mutation_outcome = Mutated of value list | Mutation_error of string

let list_append ~frozen items item =
  if frozen then Mutation_error "cannot append to frozen list"
  else Mutated (items @ [ item ])

let list_insert ~frozen items index item =
  if frozen then Mutation_error "cannot insert into frozen list"
  else
    let n = List.length items in
    let i = max 0 (min n (if index < 0 then n + index else index)) in
    let rec go j = function
      | [] -> [ item ]
      | x :: rest -> if j = i then item :: x :: rest else x :: go (j + 1) rest
    in
    Mutated (go 0 items)

let list_remove ~frozen items needle =
  if frozen then Mutation_error "cannot remove from frozen list"
  else
    let rec go acc = function
      | [] -> Mutation_error "item not in list"
      | x :: rest ->
          if value_equal x needle then Mutated (List.rev acc @ rest)
          else go (x :: acc) rest
    in
    go [] items

let list_pop ~frozen items index : (value * value list, string) result =
  if frozen then Error "cannot pop from frozen list"
  else
    let n = List.length items in
    let i = if index < 0 then n + index else index in
    if i < 0 || i >= n then Error "pop index out of range"
    else
      let rec go j acc = function
        | [] -> Error "pop index out of range"
        | x :: rest ->
            if j = i then Ok (x, List.rev acc @ rest)
            else go (j + 1) (x :: acc) rest
      in
      go 0 [] items

let list_index items needle : (int, string) result =
  let rec go i = function
    | [] -> Error "item not in list"
    | x :: rest -> if value_equal x needle then Ok i else go (i + 1) rest
  in
  go 0 items

let string_find s needle ~start =
  let n = String.length s and m = String.length needle in
  let rec go i =
    if i + m > n then -1
    else if String.sub s i m = needle then i
    else go (i + 1)
  in
  go (max 0 start)

let string_index_method s needle ~start : (int, string) result =
  match string_find s needle ~start with
  | -1 -> Error "substring not found"
  | i -> Ok i

(* Dict corners: duplicate keys keep first position, last value;
   get with default; pop raises without default; setdefault
   inserts only when absent; update overwrites in argument
   order; keys/values/items preserve insertion order. *)
let dict_upsert pairs key value =
  if List.exists (fun (k, _) -> value_equal k key) pairs then
    List.map
      (fun (k, v) -> if value_equal k key then (k, value) else (k, v))
      pairs
  else pairs @ [ (key, value) ]

let dict_of_pairs pairs =
  List.fold_left (fun acc (k, v) -> dict_upsert acc k v) [] pairs

let dict_pop pairs key default : (value * (value * value) list, string) result =
  let rec go acc = function
    | [] -> (
        match default with
        | Some d -> Ok (d, pairs)
        | None -> Error "key not found in dictionary")
    | (k, v) :: rest ->
        if value_equal k key then Ok (v, List.rev acc @ rest)
        else go ((k, v) :: acc) rest
  in
  go [] pairs

let dict_setdefault pairs key default =
  match List.find_opt (fun (k, _) -> value_equal k key) pairs with
  | Some (_, v) -> (v, pairs)
  | None -> (default, pairs @ [ (key, default) ])

(* ================================================================= *)
(* 6. Argument binding corners                                       *)
(* ================================================================= *)

(* Starlark function signatures: positional-or-keyword params
   with defaults, *args, keyword-only params after star-args (or a
   bare star), star-star kwargs.  Binding order and error classes:
   positional fill left to right (overflow goes to *args or is an
   error), keywords match by name (duplicate with a positional
   fill is an error, unknown keyword goes to **kwargs or is an
   error), defaults fill the rest, missing required is an error.
   The three policy builtins use the same machinery: prefix_rule
   (pattern, decision=None, match=None, not_match=None,
   justification=None, canonical_matching=None), network_rule
   (host, protocol, decision, justification=None),
   host_executable (name, paths). *)
type param = {
  param_name : string;
  param_default : value option;
  param_keyword_only : bool;
}

type signature = {
  sig_name : string;
  sig_params : param list;
  sig_varargs : string option; (* *args name *)
  sig_kwargs : string option; (* **kwargs name *)
}

type bound_args = {
  bound_values : (string * value) list;
  bound_varargs : value list;
  bound_kwargs : (string * value) list;
}

let bind_arguments (sig_ : signature) ~(positional : value list)
    ~(keyword : (string * value) list) : (bound_args, string) result =
  let positional_params =
    List.filter (fun p -> not p.param_keyword_only) sig_.sig_params
  in
  let rec fill params args acc =
    match (params, args) with
    | [], rest -> Ok (List.rev acc, rest)
    | p :: params, arg :: args -> fill params args ((p.param_name, arg) :: acc)
    | _ :: _, [] -> Ok (List.rev acc, [])
  in
  match fill positional_params positional [] with
  | Error e -> Error e
  | Ok (filled, overflow) -> (
      if overflow <> [] && sig_.sig_varargs = None then
        Error
          (Printf.sprintf "%s: too many positional arguments" sig_.sig_name)
      else
        let bound = ref filled in
        let kwargs = ref [] in
        let error = ref None in
        List.iter
          (fun (name, value) ->
            if !error = None then
              if List.mem_assoc name !bound then
                error :=
                  Some
                    (Printf.sprintf
                       "%s: argument %s given by position and by name"
                       sig_.sig_name name)
              else if
                List.exists (fun p -> p.param_name = name) sig_.sig_params
              then bound := !bound @ [ (name, value) ]
              else if sig_.sig_kwargs <> None then
                kwargs := !kwargs @ [ (name, value) ]
              else
                error :=
                  Some
                    (Printf.sprintf "%s: unexpected keyword argument %s"
                       sig_.sig_name name))
          keyword;
        match !error with
        | Some e -> Error e
        | None -> (
            let missing =
              List.filter
                (fun p ->
                  (not (List.mem_assoc p.param_name !bound))
                  && p.param_default = None)
                sig_.sig_params
            in
            match missing with
            | p :: _ ->
                Error
                  (Printf.sprintf "%s: missing argument %s" sig_.sig_name
                     p.param_name)
            | [] ->
                let with_defaults =
                  List.fold_left
                    (fun acc p ->
                      if List.mem_assoc p.param_name acc then acc
                      else
                        match p.param_default with
                        | Some d -> acc @ [ (p.param_name, d) ]
                        | None -> acc)
                    !bound sig_.sig_params
                in
                Ok
                  { bound_values = with_defaults;
                    bound_varargs = overflow;
                    bound_kwargs = !kwargs }))

let prefix_rule_signature =
  { sig_name = "prefix_rule";
    sig_params =
      [ { param_name = "pattern"; param_default = None; param_keyword_only = false };
        { param_name = "decision"; param_default = Some Ep.VNone;
          param_keyword_only = false };
        { param_name = "match"; param_default = Some Ep.VNone;
          param_keyword_only = false };
        { param_name = "not_match"; param_default = Some Ep.VNone;
          param_keyword_only = false };
        { param_name = "justification"; param_default = Some Ep.VNone;
          param_keyword_only = false };
        { param_name = "canonical_matching"; param_default = Some Ep.VNone;
          param_keyword_only = false } ];
    sig_varargs = None;
    sig_kwargs = None }

let network_rule_signature =
  { sig_name = "network_rule";
    sig_params =
      [ { param_name = "host"; param_default = None; param_keyword_only = false };
        { param_name = "protocol"; param_default = None; param_keyword_only = false };
        { param_name = "decision"; param_default = None; param_keyword_only = false };
        { param_name = "justification"; param_default = Some Ep.VNone;
          param_keyword_only = false } ];
    sig_varargs = None;
    sig_kwargs = None }

let host_executable_signature =
  { sig_name = "host_executable";
    sig_params =
      [ { param_name = "name"; param_default = None; param_keyword_only = false };
        { param_name = "paths"; param_default = None; param_keyword_only = false } ];
    sig_varargs = None;
    sig_kwargs = None }

(* Call-site unpacking: star-args splice positionals, star-star splice keywords
   splices keywords (string keys only); both may appear once in
   the extended dialect call grammar positions the evaluator
   accepts, after plain positionals / before plain keywords
   respectively in source order. *)
let expand_call_args ~(positional : value list)
    ~(star : value option) ~(keyword : (string * value) list)
    ~(starstar : value option) :
    (value list * (string * value) list, string) result =
  let positional =
    match star with
    | None -> Ok positional
    | Some (Ep.VList items) | Some (Ep.VTuple items) -> Ok (positional @ items)
    | Some other ->
        Error
          (Printf.sprintf "argument of type %s is not iterable"
             (Ep.value_type_name other))
  in
  match positional with
  | Error e -> Error e
  | Ok positional -> (
      match starstar with
      | None -> Ok (positional, keyword)
      | Some (Ep.VDict pairs) ->
          let rec go acc = function
            | [] -> Ok (List.rev acc)
            | (Ep.VString k, v) :: rest -> go ((k, v) :: acc) rest
            | (other, _) :: _ ->
                Error
                  (Printf.sprintf "keywords must be strings (got %s)"
                     (Ep.value_type_name other))
          in
          (match go [] pairs with
           | Ok extra -> Ok (positional, keyword @ extra)
           | Error e -> Error e)
      | Some other ->
          Error
            (Printf.sprintf "argument of type %s is not a mapping"
               (Ep.value_type_name other)))

(* ================================================================= *)
(* 7. Statements, comprehensions, load, frozen                       *)
(* ================================================================= *)

(* Assignment corners: tuple unpacking (exact length, nested),
   augmented assignment for every binary operator (+= -= *= /=
   //= %= |= ^= &= <<= >>=) with list += extending in place,
   index assignment into list/dict (frozen rejects), and the
   Starlark rule that a name assigned anywhere in a function is
   local throughout it. *)
let unpack_tuple (value : value) (names : string list) :
    ((string * value) list, string) result =
  match value with
  | Ep.VList items | Ep.VTuple items ->
      if List.length items <> List.length names then
        Error
          (Printf.sprintf "unpack: expected %d values, got %d"
             (List.length names) (List.length items))
      else Ok (List.combine names items)
  | Ep.VString s ->
      let points = List.map (fun p -> Ep.VString p) (utf8_codepoints s) in
      if List.length points <> List.length names then
        Error "unpack: string length does not match"
      else Ok (List.combine names points)
  | other ->
      Error
        (Printf.sprintf "value of type %s is not iterable"
           (Ep.value_type_name other))

let augmented_operators =
  [ "+="; "-="; "*="; "/="; "//="; "%="; "|="; "^="; "&="; "<<="; ">>=" ]

(* Comprehension clause order: clauses nest left to right
   (for/if/for/if), the body evaluates per surviving combination,
   comprehension variables do not leak, dict comprehensions
   {k: v for ...} upsert in iteration order.  Iteration over a
   dict yields keys in insertion order; over a string, codepoints;
   over range, ints. *)
let iterable_items (value : value) : (value list, string) result =
  match value with
  | Ep.VList items | Ep.VTuple items -> Ok items
  | Ep.VDict pairs -> Ok (List.map fst pairs)
  | Ep.VString s -> Ok (List.map (fun p -> Ep.VString p) (utf8_codepoints s))
  | other ->
      Error
        (Printf.sprintf "value of type %s is not iterable"
           (Ep.value_type_name other))

(* range corners: range(stop), range(start, stop),
   range(start, stop, step); step 0 errors; negative step counts
   down; empty when start is already past stop in step direction. *)
let range_values args : (int list, string) result =
  let build start stop step =
    if step = 0 then Error "range step cannot be zero"
    else
      let rec go i acc =
        if (step > 0 && i < stop) || (step < 0 && i > stop) then
          go (i + step) (i :: acc)
        else List.rev acc
      in
      Ok (go start [])
  in
  match args with
  | [ stop ] -> build 0 stop 1
  | [ start; stop ] -> build start stop 1
  | [ start; stop; step ] -> build start stop step
  | _ -> Error "range: wrong number of arguments"

(* sorted/min/max corners: sorted(iterable, key=None,
   reverse=False) is stable; min/max take either one iterable or
   varargs, with key; empty min/max without default errors.
   zip stops at the shortest; enumerate(iterable, start=0). *)
let sorted_values items ~reverse : (value list, string) result =
  let rec check = function
    | [] | [ _ ] -> Ok ()
    | a :: (b :: _ as rest) -> (
        match value_compare a b with
        | Ok _ -> check rest
        | Error e -> Error e)
  in
  match check items with
  | Error e -> Error e
  | Ok () ->
      let cmp a b =
        match value_compare a b with Ok c -> c | Error _ -> 0
      in
      let sorted = List.stable_sort cmp items in
      Ok (if reverse then List.rev sorted else sorted)

let min_max ~is_min items : (value, string) result =
  match items with
  | [] -> Error (if is_min then "min: empty list" else "max: empty list")
  | first :: rest ->
      List.fold_left
        (fun acc item ->
          match acc with
          | Error e -> Error e
          | Ok best -> (
              match value_compare item best with
              | Error e -> Error e
              | Ok cmp ->
                  Ok (if (if is_min then cmp < 0 else cmp > 0) then item else best)))
        (Ok first) rest

let zip_values lists =
  let rec go acc lists =
    if List.exists (fun xs -> xs = []) lists then List.rev acc
    else
      go
        (Ep.VTuple (List.map List.hd lists) :: acc)
        (List.map List.tl lists)
  in
  go [] lists

let enumerate_values items ~start =
  List.mapi (fun i item -> Ep.VTuple [ Ep.VInt (start + i); item ]) items

(* int(x, base) corners: base 0 infers 0x/0o/0b prefixes,
   explicit bases 2..36, surrounding whitespace and sign allowed,
   underscores between digits.  bool/int/str conversions:
   int(True)=1, bool of empty containers/0/""/None is False. *)
let int_of_string_base (text : string) (base : int) : (int, string) result =
  let trimmed = String.trim text in
  let sign, body =
    if String.length trimmed > 0 && trimmed.[0] = '-' then
      (-1, String.sub trimmed 1 (String.length trimmed - 1))
    else if String.length trimmed > 0 && trimmed.[0] = '+' then
      (1, String.sub trimmed 1 (String.length trimmed - 1))
    else (1, trimmed)
  in
  if base = 0 then
    match parse_int_literal body with
    | Ok n -> Ok (sign * n)
    | Error e -> Error e
  else if base < 2 || base > 36 then Error "int: base must be 0 or 2..36"
  else
    let digits = String.concat "" (String.split_on_char '_' body) in
    let digit_value c =
      if c >= '0' && c <= '9' then Char.code c - Char.code '0'
      else if c >= 'a' && c <= 'z' then Char.code c - Char.code 'a' + 10
      else if c >= 'A' && c <= 'Z' then Char.code c - Char.code 'A' + 10
      else -1
    in
    let rec go i acc =
      if i >= String.length digits then Ok (sign * acc)
      else
        let d = digit_value digits.[i] in
        if d < 0 || d >= base then
          Error (Printf.sprintf "invalid int literal: %s" text)
        else go (i + 1) ((acc * base) + d)
    in
    if digits = "" then Error "invalid int literal: " else go 0 0

(* load() corners: only at top level, arguments are string
   literals (path then symbol names, alias = "name" renames);
   loaded module values are frozen for the importer; a symbol
   the loaded file does not define is an error; loading is
   idempotent per resolved path within one parse.  In the
   execpolicy builder the loaded file's prefix_rule /
   network_rule / host_executable calls join the same builder. *)
type load_spec = { load_path : string; load_symbols : (string * string) list }
(* (imported name, local alias) *)

let load_spec_of_args ~(positional : value list)
    ~(keyword : (string * value) list) : (load_spec, string) result =
  match positional with
  | Ep.VString path :: symbols ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | Ep.VString name :: rest -> go ((name, name) :: acc) rest
        | other :: _ ->
            Error
              (Printf.sprintf "load symbols must be strings (got %s)"
                 (Ep.value_type_name other))
      in
      (match go [] symbols with
       | Error e -> Error e
       | Ok plain ->
           let rec aliases acc = function
             | [] -> Ok (List.rev acc)
             | (alias, Ep.VString name) :: rest ->
                 aliases ((name, alias) :: acc) rest
             | _ :: _ -> Error "load aliases must be strings"
           in
           (match aliases [] keyword with
            | Ok extra -> Ok { load_path = path; load_symbols = plain @ extra }
            | Error e -> Error e))
  | _ -> Error "load requires a path and symbol names"

(* PolicyParser::parse order (parser.rs): snapshot pending
   validation count, parse AST (dialect Extended + f-strings),
   build standard globals + policy builtins, evaluate module with
   the builder in Evaluator.extra, then validate examples only
   from the snapshot onward (earlier files' examples are not
   revalidated against later host_executable registrations);
   validation checks not_match before match, against a policy
   containing only that rule's rules plus current host
   executables.  build() consumes the builder. *)
let policy_parse_order =
  [ "snapshot pending_example_validations.len()";
    "AstModule::parse(identifier, contents, Extended + f-strings)";
    "GlobalsBuilder::standard().with(policy_builtins).build()";
    "Module::with_temp_heap + Evaluator.extra = builder; eval_module";
    "validate_pending_examples_from(snapshot): per rule, \
     not_match examples first, then match examples";
    "build(): Policy::from_parts(rules_by_program, network_rules, \
     host_executables_by_name)" ]

(* prefix_rule evaluation order inside the builtin: decision
   parse, justification non-blank, pattern parse, match/not_match
   example parse, call-site location capture, split first token,
   one rule per first-token alternative sharing the rest,
   pending validation registered before rules are added.
   network_rule: protocol parse, decision parse (deny maps to
   Forbidden), justification, host normalization, append.
   host_executable: name validation, per-path string/absolute/
   basename checks with dedup, insert replacing any prior entry
   for the lookup key. *)
let prefix_rule_builtin_order =
  [ "decision parse (default allow)";
    "justification trim non-empty";
    "parse_pattern (non-empty, alternatives non-empty)";
    "parse match examples"; "parse not_match examples";
    "capture call-stack location";
    "split first token; one PrefixRule per alternative";
    "add_pending_example_validation";
    "add_rule per alternative" ]

let network_rule_builtin_order =
  [ "protocol parse (http/https/socks5_tcp/socks5_udp)";
    "decision parse (deny -> forbidden)";
    "justification trim non-empty";
    "normalize_network_rule_host";
    "add_network_rule (append, order preserved)" ]

let host_executable_builtin_order =
  [ "validate bare name (single component, non-empty)";
    "per path: string, absolute, basename lookup key equals name \
     lookup key, dedup preserving order";
    "insert by executable_lookup_key (replaces prior entry)" ]
