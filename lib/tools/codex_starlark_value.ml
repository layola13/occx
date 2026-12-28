(* Starlark policy evaluator (fix round 13 / pass 14,
   tools partition): the executable half of
   execpolicy/src/parser.rs that rounds 1-12 left as an
   injected oracle.  Upstream PolicyParser::parse runs
   AstModule::parse with Dialect::Extended +
   enable_f_strings, GlobalsBuilder::standard() plus the
   three policy builtins (prefix_rule / network_rule /
   host_executable) over a PolicyBuilder in
   Evaluator.extra, then validates pending examples from
   the count at parse start.  This module transcribes
   that surface: lexer (indentation, triple/raw/f/bytes
   strings), parser (Extended dialect: def/lambda,
   comprehensions, dicts, slices, *args/**kwargs, load
   rejected with the no-loader wording), evaluator
   (lexical closures, mutable list/dict, standard
   globals and string/list/dict methods), and the
   starlark crate's diagnostic rendering (traceback
   frames for builtin-raised errors, codemap span
   underline).  The builtin bodies themselves stay in
   Codex_execpolicy_body and are called here in upstream
   validation order; example validation stays deferred
   exactly as parser.rs.
   Oracle differential: codex execpolicy check
   (0.164.0-alpha.9) over generated policy files; the
   oracle predates canonical_matching, which the source
   baseline 52baeae has and this evaluator accepts
   (registered skew, not a defect).
   Fix round 14: arbitrary-precision integers
   (Codex_starlark_bigint), the crate's scientific
   float shape (floor-log10 exponent, mantissa
   integer/fraction parts formatted separately, so
   99999999.0 renders 9e+07 and 5e-324 renders
   infe-324), call-stack overflow at depth 49, and
   the diagnostic span/wording residuals from the
   pass-14 oracle differential.  Registered residual:
   iterator values materialize as lists (type name
   "iterator" kept for string elems/codepoints).
   ococ overlap: none (ococ has no Starlark evaluator);
   copy-style reuse of Codex_execpolicy_body builtins,
   Codex_json string escaping and the ryu digit body. *)

module Policy = Codex_execpolicy_body
module Json = Codex_json
module Ryu = Codex_ryu_float_rendering_body
module Bigint = Codex_starlark_bigint

(* ============================================================ *)
(* Spans, errors, diagnostic rendering                          *)
(* ============================================================ *)

type span = {
  file : string;
  begin_line : int; (* 1-based *)
  begin_col : int; (* 0-based, in characters *)
  end_line : int;
  end_col : int; (* exclusive *)
}

let span_of file bl bc el ec =
  { file; begin_line = bl; begin_col = bc; end_line = el; end_col = ec }

let span_join a b =
  { a with end_line = b.end_line; end_col = b.end_col }

type frame = {
  frame_file : string;
  frame_line : int;
  frame_func : string;
  frame_source : string;
}

type star_error = {
  message : string;
  error_span : span;
  frames : frame list; (* outermost first, as displayed *)
  source_lines : string array;
  (* crate method-call evaluation: an attribute-not-found
     error raised for a callee [recv.name] carries the
     whole call span, while errors raised evaluating the
     receiver keep their inner span.  Only the attribute
     producer sets this; eval_call consumes it. *)
  widen_span_to_call : bool;
}

type value =
  | V_none
  | V_bool of bool
  | V_int of Bigint.t
  | V_float of float
  | V_string of string
  | V_bytes of string
  | V_list of value list ref
  | V_tuple of value list
  | V_dict of (value * value) list ref
  | V_range of int64 * int64 * int64
  | V_ellipsis
  | V_iterator of value list
  | V_function of user_function
  | V_builtin of string * builtin_fn

and user_function = {
  fn_name : string;
  fn_qualified : string;
  fn_params : param list;
  fn_body : stmt list;
  fn_defaults : (string * value) list;
  fn_env : env;
  fn_is_lambda : bool;
}

and param = {
  param_name : string;
  param_default : expr option;
  param_kind : [ `Positional | `Args | `Kwargs ];
}

and builtin_fn =
  span -> frame -> value list -> (string * value) list -> value

and env = {
  vars : (string * value ref) list ref;
  parent : env option;
  func_name : string;
  is_module : bool;
}

and expr = { edesc : expr_desc; espan : span }

and expr_desc =
  | E_none
  | E_ellipsis
  | E_bool of bool
  | E_int of Bigint.t
  | E_float of float
  | E_string of string
  | E_bytes of string
  | E_fstring of fstring_part list
  | E_name of string
  | E_list of expr list
  | E_tuple of expr list
  | E_dict of (expr * expr) list
  | E_comprehension of comprehension
  | E_unary of string * expr
  | E_binary of string * expr * expr
  | E_compare of expr * (string * expr) list
  | E_if of expr * expr * expr (* cond, then, else *)
  | E_call of expr * call_arg list
  | E_index of expr * expr
  | E_slice of expr * expr option * expr option * expr option
  | E_attr of expr * string
  | E_lambda of param list * expr

and fstring_part = F_lit of string | F_expr of expr

and comprehension = {
  comp_kind : [ `List | `Dict of expr ];
  comp_expr : expr;
  comp_clauses : comp_clause list;
}

and comp_clause =
  | Comp_for of expr * expr (* target, iterable *)
  | Comp_if of expr

and call_arg =
  | Arg_pos of expr
  | Arg_kw of string * expr
  | Arg_star of expr
  | Arg_starstar of expr

and stmt = { sdesc : stmt_desc; sspan : span }

and stmt_desc =
  | S_expr of expr
  | S_assign of expr * expr
  | S_aug_assign of string * expr * expr
  | S_if of (expr * stmt list) list * stmt list
  | S_for of expr * expr * stmt list
  | S_def of string * param list * stmt list
  | S_return of expr option
  | S_break
  | S_continue
  | S_pass
  | S_load of string * span

exception Star_error of star_error
exception Return_value of value
exception Break_loop
exception Continue_loop

(* The file currently being evaluated, for frames and
   rendering.  Evaluation is single-threaded per parse. *)
let current_file = ref ""
let current_lines : string array ref = ref [||]

let line_text lines n =
  if n >= 1 && n <= Array.length lines then lines.(n - 1) else ""

let make_error message error_span frames =
  {
    message;
    error_span;
    frames;
    source_lines = !current_lines;
    widen_span_to_call = false;
  }

let raise_error message error_span =
  raise (Star_error (make_error message error_span []))

let raise_attr_error message error_span =
  raise
    (Star_error
       {
         (make_error message error_span []) with
         widen_span_to_call = true;
       })

let raise_call_error message error_span frame =
  raise (Star_error (make_error message error_span [ frame ]))

let frame_of_span span func_name =
  {
    frame_file = span.file;
    frame_line = span.begin_line;
    frame_func = func_name;
    frame_source =
      (let source =
         String.trim (line_text !current_lines span.begin_line)
       in
       if String.length source > 80 then
         String.sub source 0 77 ^ "..."
       else source);
  }

(* codemap-style rendering, as starlark::Error Display:
   optional traceback, then "error: msg", then the span
   underline block.  A span starting past the last
   source line (synthetic newline at EOF inside an
   unterminated bracket) renders degenerate at 1:1
   with no source line, exactly as the crate's codemap
   lookup failure does.  Multi-line spans use the
   codemap margin form: first line underlined with
   underscores up to the begin column, following lines
   carry the "|" margin and the last line underscores
   up to the end column. *)
let render_error error =
  let buf = Buffer.create 256 in
  (match error.frames with
   | [] -> ()
   | frames ->
       Buffer.add_string buf "Traceback (most recent call last):\n";
       List.iter
         (fun frame ->
           Printf.bprintf buf "  * %s:%d, in %s\n      %s\n"
             frame.frame_file frame.frame_line frame.frame_func
             frame.frame_source)
         frames);
  Printf.bprintf buf "error: %s\n" error.message;
  let span = error.error_span in
  let line_count =
    (* a trailing newline does not create a codemap line *)
    let n = Array.length error.source_lines in
    if n > 0 && error.source_lines.(n - 1) = "" then n - 1 else n
  in
  if span.begin_line > line_count then begin
    Printf.bprintf buf "--> %s:1:1\n" span.file;
    Buffer.add_string buf " |\n |\n"
  end
  else begin
    let width = String.length (string_of_int span.end_line) in
    let gutter = String.make width ' ' in
    Printf.bprintf buf "%s--> %s:%d:%d\n" gutter span.file
      span.begin_line (span.begin_col + 1);
    Printf.bprintf buf "%s |\n" gutter;
    if span.begin_line = span.end_line then begin
      Printf.bprintf buf "%d | %s\n" span.begin_line
        (line_text error.source_lines span.begin_line);
      let carets = max 0 (span.end_col - span.begin_col) in
      Printf.bprintf buf "%s | %s%s\n" gutter
        (String.make span.begin_col ' ')
        (String.make carets '^')
    end
    else begin
      for line = span.begin_line to span.end_line do
        let marker =
          if line = span.begin_line then "  " else "| "
        in
        Printf.bprintf buf "%d | %s%s\n" line marker
          (line_text error.source_lines line);
        if line = span.begin_line then
          Printf.bprintf buf "%s |  %s^\n" gutter
            (String.make (span.begin_col + 1) '_')
        else if line = span.end_line then
          Printf.bprintf buf "%s | |%s^\n" gutter
            (String.make span.end_col '_')
      done
    end;
    Printf.bprintf buf "%s |\n" gutter
  end;
  Buffer.contents buf

let error_location_of_span span =
  Policy.error_location_from_span span.file
    (span.begin_line - 1, span.begin_col)
    (span.end_line - 1, span.end_col)

(* ============================================================ *)
(* UTF-8 helpers (starlark strings are unicode scalars)         *)
(* ============================================================ *)

let utf8_decode_at s i =
  let n = String.length s in
  if i >= n then None
  else
    let b0 = Char.code s.[i] in
    if b0 < 0x80 then Some (b0, 1)
    else if b0 >= 0xC2 && b0 <= 0xDF && i + 1 < n then
      Some (((b0 land 0x1F) lsl 6) lor (Char.code s.[i + 1] land 0x3F), 2)
    else if b0 >= 0xE0 && b0 <= 0xEF && i + 2 < n then
      Some
        ( ((b0 land 0x0F) lsl 12)
          lor ((Char.code s.[i + 1] land 0x3F) lsl 6)
          lor (Char.code s.[i + 2] land 0x3F),
          3 )
    else if b0 >= 0xF0 && b0 <= 0xF4 && i + 3 < n then
      Some
        ( ((b0 land 0x07) lsl 18)
          lor ((Char.code s.[i + 1] land 0x3F) lsl 12)
          lor ((Char.code s.[i + 2] land 0x3F) lsl 6)
          lor (Char.code s.[i + 3] land 0x3F),
          4 )
    else Some (b0, 1)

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

let codepoints s =
  let rec go i acc =
    if i >= String.length s then List.rev acc
    else
      match utf8_decode_at s i with
      | Some (cp, len) -> go (i + len) (cp :: acc)
      | None -> List.rev acc
  in
  go 0 []

let string_of_codepoints cps =
  let buf = Buffer.create 16 in
  List.iter (utf8_encode buf) cps;
  Buffer.contents buf

let char_count s = List.length (codepoints s)

let substring_chars s start len =
  let cps = codepoints s in
  let rec drop n = function
    | [] -> []
    | _ :: rest when n > 0 -> drop (n - 1) rest
    | l -> l
  in
  let rec take n = function
    | [] -> []
    | _ when n <= 0 -> []
    | x :: rest -> x :: take (n - 1) rest
  in
  string_of_codepoints (take len (drop start cps))

(* ============================================================ *)
(* Value rendering, truthiness, equality, ordering, hash        *)
(* ============================================================ *)

let type_name = function
  | V_none -> "NoneType"
  | V_bool _ -> "bool"
  | V_int _ -> "int"
  | V_float _ -> "float"
  | V_string _ -> "string"
  | V_bytes _ -> "bytes"
  | V_list _ -> "list"
  | V_tuple _ -> "tuple"
  | V_dict _ -> "dict"
  | V_range _ -> "range"
  | V_ellipsis -> "ellipsis"
  | V_iterator _ -> "iterator"
  | V_function _ -> "function"
  | V_builtin _ -> "function"

(* starlark float Display: ryu shortest digits in
   decimal range; outside it (floor(log10(abs)) >= 6
   or <= -6) the crate's scientific shape: exponent
   from floor(log10), mantissa = abs / 10^exp with the
   integer and fraction parts formatted separately
   (fraction to 6 places, overflow discarded), signed
   at-least-two-digit exponent.  That is why
   99999999.0 renders "9e+07", 1e-320 renders
   "10.019802e-321" and 5e-324 renders "infe-324"
   (10^-324 underflows to zero).  +inf / -inf / nan
   for the non-finite values. *)
let float_to_string value =
  if Float.is_nan value then "nan"
  else if Float.is_infinite value then
    if value > 0.0 then "+inf" else "-inf"
  else if value = 0.0 then
    if Float.sign_bit value then "-0.0" else "0.0"
  else
    let exponent =
      int_of_float (Float.floor (Float.log10 (Float.abs value)))
    in
    if exponent >= 6 || exponent <= -6 then
      let sign = if value < 0.0 then "-" else "" in
      let mantissa =
        Float.abs value /. Float.pow 10.0 (float_of_int exponent)
      in
      let mantissa_text =
        if Float.is_infinite mantissa then "inf"
        else
          let integer_part = Float.floor mantissa in
          let fraction = mantissa -. integer_part in
          let fraction_text = Printf.sprintf "%.6f" fraction in
          let digits =
            match String.index_opt fraction_text '.' with
            | Some dot ->
                String.sub fraction_text (dot + 1)
                  (String.length fraction_text - dot - 1)
            | None -> ""
          in
          let rec trim text =
            if String.ends_with ~suffix:"0" text then
              trim (String.sub text 0 (String.length text - 1))
            else text
          in
          let digits = trim digits in
          let integer_text =
            Printf.sprintf "%.0f" integer_part
          in
          if digits = "" then integer_text
          else integer_text ^ "." ^ digits
      in
      Printf.sprintf "%s%se%+03d" sign mantissa_text exponent
    else
      match Ryu.shortest_digits_f64 value with
      | None -> Ryu.ryu_format_f64 value
      | Some d ->
          let sign = if d.Ryu.negative then "-" else "" in
          let ndigits = String.length d.Ryu.digits in
          if d.Ryu.exp10 <= 0 then
            sign ^ "0." ^ String.make (-d.Ryu.exp10) '0'
            ^ d.Ryu.digits
          else if d.Ryu.exp10 >= ndigits then
            sign ^ d.Ryu.digits
            ^ String.make (d.Ryu.exp10 - ndigits) '0' ^ ".0"
          else
            sign
            ^ String.sub d.Ryu.digits 0 d.Ryu.exp10
            ^ "."
            ^ String.sub d.Ryu.digits d.Ryu.exp10
                (ndigits - d.Ryu.exp10)

let quote_string s =
  (* starlark repr: double-quoted, control characters
     escaped, non-printable as hex or unicode escapes *)
  let buf = Buffer.create (String.length s + 2) in
  Buffer.add_char buf '"';
  List.iter
    (fun cp ->
      match cp with
      | 0x22 -> Buffer.add_string buf "\\\""
      | 0x5C -> Buffer.add_string buf "\\\\"
      | 0x0A -> Buffer.add_string buf "\\n"
      | 0x0D -> Buffer.add_string buf "\\r"
      | 0x09 -> Buffer.add_string buf "\\t"
      | _ when cp < 0x20 || cp = 0x7F ->
          Printf.bprintf buf "\\x%02x" cp
      | _ -> utf8_encode buf cp)
    (codepoints s);
  Buffer.add_char buf '"';
  Buffer.contents buf

let quote_bytes s =
  let buf = Buffer.create (String.length s + 3) in
  Buffer.add_string buf "b\"";
  String.iter
    (fun c ->
      let code = Char.code c in
      match c with
      | '"' -> Buffer.add_string buf "\\\""
      | '\\' -> Buffer.add_string buf "\\\\"
      | '\n' -> Buffer.add_string buf "\\n"
      | '\r' -> Buffer.add_string buf "\\r"
      | '\t' -> Buffer.add_string buf "\\t"
      | _ when code < 0x20 || code >= 0x7F ->
          Printf.bprintf buf "\\x%02x" code
      | _ -> Buffer.add_char buf c)
    s;
  Buffer.add_char buf '"';
  Buffer.contents buf

let rec repr_value = function
  | V_none -> "None"
  | V_bool b -> if b then "True" else "False"
  | V_int i -> Bigint.to_string i
  | V_float f -> float_to_string f
  | V_string s -> quote_string s
  | V_bytes s -> quote_bytes s
  | V_list items ->
      "[" ^ String.concat ", " (List.map repr_value !items) ^ "]"
  | V_tuple [] -> "()"
  | V_tuple [ single ] -> "(" ^ repr_value single ^ ",)"
  | V_tuple items ->
      "(" ^ String.concat ", " (List.map repr_value items) ^ ")"
  | V_dict entries ->
      "{"
      ^ String.concat ", "
          (List.map
             (fun (k, v) -> repr_value k ^ ": " ^ repr_value v)
             !entries)
      ^ "}"
  | V_ellipsis -> "Ellipsis"
  | V_range (start, stop, step) ->
      if start = 0L && step = 1L then
        Printf.sprintf "range(%Ld)" stop
      else if step = 1L then
        Printf.sprintf "range(%Ld, %Ld)" start stop
      else Printf.sprintf "range(%Ld, %Ld, %Ld)" start stop step
  | V_iterator _ -> "iterator"
  | V_function fn -> "<function " ^ fn.fn_name ^ ">"
  | V_builtin (name, _) -> "<built-in function " ^ name ^ ">"

let str_value = function
  | V_string s -> s
  | other -> repr_value other

let truthy = function
  | V_none -> false
  | V_bool b -> b
  | V_int i -> not (Bigint.is_zero i)
  | V_float f -> f <> 0.0
  | V_string s | V_bytes s -> s <> ""
  | V_list items -> !items <> []
  | V_tuple items -> items <> []
  | V_dict entries -> !entries <> []
  | V_range (start, stop, step) ->
      if step > 0L then start < stop else start > stop
  | V_iterator items -> items <> []
  | V_ellipsis -> true
  | V_function _ | V_builtin _ -> true

let rec values_equal a b =
  match (a, b) with
  | V_none, V_none -> true
  | V_bool x, V_bool y -> x = y
  | V_int x, V_int y -> Bigint.equal x y
  | V_float x, V_float y -> x = y
  | V_int x, V_float y -> Bigint.equal_float x y
  | V_float x, V_int y -> Bigint.equal_float y x
  | V_string x, V_string y -> x = y
  | V_bytes x, V_bytes y -> x = y
  | V_list x, V_list y -> lists_equal !x !y
  | V_tuple x, V_tuple y -> lists_equal x y
  | V_dict x, V_dict y ->
      List.length !x = List.length !y
      && List.for_all
           (fun (k, v) ->
             match
               List.find_opt (fun (k2, _) -> values_equal k k2) !y
             with
             | Some (_, v2) -> values_equal v v2
             | None -> false)
           !x
  | V_range (a1, b1, c1), V_range (a2, b2, c2) ->
      a1 = a2 && b1 = b2 && c1 = c2
  | V_ellipsis, V_ellipsis -> true
  | V_function x, V_function y -> x == y
  | V_builtin (x, _), V_builtin (y, _) -> x = y
  | _ -> false

and lists_equal xs ys =
  List.length xs = List.length ys
  && List.for_all2 values_equal xs ys

(* Ordering: None on type mismatch (caller renders the
   compare error). *)
let rec compare_values a b =
  match (a, b) with
  | V_int x, V_int y -> Some (Bigint.compare x y)
  | V_float x, V_float y -> Some (Float.compare x y)
  | V_int x, V_float y -> (
      match Bigint.compare_float x y with
      | Some cmp -> Some cmp
      | None -> Some (Float.compare (Bigint.to_float x) y))
  | V_float x, V_int y -> (
      match Bigint.compare_float y x with
      | Some cmp -> Some (-cmp)
      | None -> Some (Float.compare x (Bigint.to_float y)))
  | V_string x, V_string y -> Some (String.compare x y)
  | V_bytes x, V_bytes y -> Some (String.compare x y)
  | V_bool x, V_bool y -> Some (Bool.compare x y)
  | V_list x, V_list y -> compare_lists !x !y
  | V_tuple x, V_tuple y -> compare_lists x y
  | _ -> None

and compare_lists xs ys =
  match (xs, ys) with
  | [], [] -> Some 0
  | [], _ -> Some (-1)
  | _, [] -> Some 1
  | x :: xs', y :: ys' -> (
      match compare_values x y with
      | Some 0 -> compare_lists xs' ys'
      | other -> other)

(* starlark hash: string folds h = h*31 + codepoint
   (i32 wrapping); int is itself truncated; bool 0/1;
   tuple folds like string over element hashes. *)
let rec hash_value span = function
  | V_none -> 0l
  | V_bool b -> if b then 1l else 0l
  | V_int i -> Bigint.to_int32_trunc i
  | V_float f ->
      if Float.is_integer f && Float.abs f < 2147483648.0 then
        Int32.of_float f
      else
        let bits = Int64.bits_of_float f in
        Int64.to_int32 (Int64.logxor bits (Int64.shift_right_logical bits 32))
  | V_string s ->
      List.fold_left
        (fun h cp -> Int32.add (Int32.mul h 31l) (Int32.of_int cp))
        0l (codepoints s)
  | V_bytes s ->
      let h = ref 0l in
      String.iter
        (fun c ->
          h := Int32.add (Int32.mul !h 31l) (Int32.of_int (Char.code c)))
        s;
      !h
  | V_tuple items ->
      List.fold_left
        (fun h item ->
          Int32.add (Int32.mul h 31l) (hash_value span item))
        0l items
  | other ->
      raise_error
        (Printf.sprintf "Value of type `%s` is not hashable" (type_name other))
        span

