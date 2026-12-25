(* Completeness round 43 (2026-12-25), protocol line:
   inherent-method body let semantics, the sixth bodied
   cluster of the round-38 body occurrence layer.  The
   let lens is bodied in part: its protocol and rollout
   cluster, 558 of the 1,738 occurrences (protocol 341
   in 132 bodies, rollout 217 in 78), registered
   verbatim (let text to its semicolon, body brace,
   chain [&&] or guard [=>], whitespace outside string
   literals collapsed, comments removed) in
   codex_inherent_body_let_registry.ml and counted in
   codex_inherent_body_let_census.ml.  The remaining
   1,180 let occurrences (state 628,
   app-server-protocol 264, utils/path-uri 108,
   history 85, prompts 48, utils/json-equality 17,
   utils/absolute-path 15, utils/model-facing-id 14,
   utils/output-truncation 1) stay registered by lens.
   With the macro (324), loop/transfer (659), effect
   (569), match (366) and state-question (642)
   clusters bodied, the primary body occurrences
   remaining are 2,339 of 5,457 (let 1,180, if 840,
   question 319), a raw occurrence sum across lenses
   with no equivalent deduction for already-bodied
   asserts; the secondary overlapping lenses stay
   registered, never added in.

   Corpus shape, audited occurrence by occurrence.
   Context: let_statement 408, let_else 56, if_let 79,
   let_chain 12 (eleven in if conditions, one in a
   match guard), while_let 3.  The context and the
   pattern shape agree without exception: every
   refutable context (if, while, chain, else) binds a
   tuple_variant (124) or struct_pattern (26) -- Some
   alone is 99 of the tuple variants, then Ok 12 and
   Err 6, and Self::Create is 13 of the struct
   patterns -- while a plain statement binds an ident
   (365), a tuple (31, arity two 27 and three 4), a
   wildcard (9, eight metrics emissions and one
   awaited completion signal, each evaluated and
   dropped at once) or an irrefutable struct_pattern
   (3).  No or-pattern, at-binding, reference, slice,
   path, literal or range pattern occurs; 18 struct
   patterns carry a [..] rest and 4 patterns bind a
   mut inside (Some(mut x) and tuple forms).  Every
   let mut (79, agreeing with the round-38 let_mut
   lens body for body) and every type annotation (22,
   mostly Vec and slice types that pin inference) is
   on a plain statement; the if_let (79) and
   while_let (3) secondary lenses also agree body for
   body.  The let_else secondary lens was approximate
   and undercounts this cluster by 5 (51 registered,
   56 exact: three struct-pattern let-elses, one
   long awaited initializer and one in
   bound_executed_tool_calls_with_budget), a ledger
   approximation now superseded by the exact count,
   not a production deviation.  Initializers:
   method_call 199 and call 92 (callees led by new 30
   and collect 21 over 118 distinct names), question
   68, reference 40, ident 30, match 30, if 20,
   operator 17 (the arithmetic of budget_units and
   the boolean guards of permissions; a top-level
   operator outranks a macro, call or unary head, so
   matches!(..) && .. is an operator), field 12,
   struct_literal 11, await 11 (all in rollout;
   protocol's bodies are synchronous here), macro 8
   (vec, format and format_description), literal 11
   (numeric counters and false flags), closure 5, and one each of
   path, async_block, array and unary (a deref).
   Continuations: semicolon 464, body_brace 81,
   chain_and 12, fat_arrow 1.  Of the 56 let-else
   else blocks, 43 head with return, 7 with continue
   and 2 reach break, the rest assigning or calling
   before they return: every one diverges, as the
   form requires, and none can use the bindings.
   19 registered texts contain a further let inside
   the initializer or else block, each its own
   occurrence.

   This module is the semantic home: literal-aware
   parsing of a registered site into context, pattern
   form, initializer form, mutability and annotation,
   and the evaluation model -- the initializer is
   evaluated once, then the pattern is matched
   against it; a statement pattern is irrefutable and
   always binds, a refutable context binds only on a
   match and otherwise skips the branch, ends the
   loop, short-circuits the chain or runs the
   diverging else block; bindings are immutable
   unless mut, a wildcard drops its value
   immediately, and a shadowed binding stays alive
   until its scope ends.

   ococ overlap registered only; nothing reused. *)

module Body = Codex_inherent_body_surface

let starts_with = Body.starts_with
let trim = Body.trim
let contains_sub = Body.contains_sub

let is_ident_char c =
  (c >= 'a' && c <= 'z')
  || (c >= 'A' && c <= 'Z')
  || (c >= '0' && c <= '9')
  || c = '_'

let ends_with suffix s =
  let n = String.length s and m = String.length suffix in
  n >= m && String.sub s (n - m) m = suffix

let starts_with_at s i prefix =
  let n = String.length s and m = String.length prefix in
  i + m <= n && String.sub s i m = prefix

let find_sub_from s start sub =
  let n = String.length s and m = String.length sub in
  let rec go i =
    if i + m > n then -1
    else if String.sub s i m = sub then i
    else go (i + 1)
  in
  go start

(* ---------- literal masking ---------- *)

(* Replace every string, raw-string, byte-string and
   char literal by a [0] followed by spaces, same
   length, so structural scans never see delimiters
   or operators inside a literal and a literal still
   reads as a numeric head.  Lifetimes are untouched:
   a quote only opens a char literal when a closing
   quote follows one character or one escape. *)
let mask_literals s =
  let n = String.length s in
  let buf = Bytes.of_string s in
  let blank a b =
    for i = a to b - 1 do
      Bytes.set buf i ' '
    done;
    if b > a then Bytes.set buf a '0'
  in
  let prev_is_ident i = i > 0 && is_ident_char s.[i - 1] in
  let raw_string_end i =
    let j =
      if starts_with_at s i "br" then i + 2
      else if s.[i] = 'r' then i + 1
      else -1
    in
    if j < 0 then -1
    else begin
      let k = ref j in
      while !k < n && s.[!k] = '#' do
        incr k
      done;
      if !k < n && s.[!k] = '"' then begin
        let hashes = String.sub s j (!k - j) in
        let close = find_sub_from s (!k + 1) ("\"" ^ hashes) in
        if close < 0 then n else close + 1 + String.length hashes
      end
      else -1
    end
  in
  let quoted_end i =
    (* i at the opening quote *)
    let rec go j =
      if j >= n then n
      else if s.[j] = '\\' then go (j + 2)
      else if s.[j] = '"' then j + 1
      else go (j + 1)
    in
    go (i + 1)
  in
  let char_end i =
    (* i at the opening quote *)
    if i + 1 >= n then -1
    else if s.[i + 1] = '\\' then begin
      let rec go j =
        if j >= n then -1
        else if s.[j] = '\'' then j + 1
        else go (j + 1)
      in
      go (i + 2)
    end
    else if i + 2 < n && s.[i + 2] = '\'' && s.[i + 1] <> '\''
    then i + 3
    else -1
  in
  let rec scan i =
    if i < n then begin
      let c = s.[i] in
      let lit_end =
        if (c = 'r' || c = 'b') && not (prev_is_ident i) then
          raw_string_end i
        else -1
      in
      if lit_end > i then begin
        blank i lit_end;
        scan lit_end
      end
      else if c = '"' then begin
        let e = quoted_end i in
        blank i e;
        scan e
      end
      else if
        (starts_with_at s i "b\"" || starts_with_at s i "c\"")
        && not (prev_is_ident i)
      then begin
        let e = quoted_end (i + 1) in
        blank i e;
        scan e
      end
      else if starts_with_at s i "b'" && not (prev_is_ident i)
      then begin
        let e = char_end (i + 1) in
        if e > i then begin
          blank i e;
          scan e
        end
        else scan (i + 1)
      end
      else if c = '\'' then begin
        let e = char_end i in
        if e > i then begin
          blank i e;
          scan e
        end
        else scan (i + 1)
      end
      else scan (i + 1)
    end
  in
  scan 0;
  Bytes.to_string buf

(* Positions at delimiter depth zero, marked before
   the character at each position is processed. *)
let top_level s =
  let n = String.length s in
  let arr = Array.make n false in
  let paren = ref 0 and bracket = ref 0 and brace = ref 0 in
  for i = 0 to n - 1 do
    if !paren = 0 && !bracket = 0 && !brace = 0 then
      arr.(i) <- true;
    match s.[i] with
    | '(' -> incr paren
    | '[' -> incr bracket
    | '{' -> incr brace
    | ')' -> if !paren > 0 then decr paren
    | ']' -> if !bracket > 0 then decr bracket
    | '}' -> if !brace > 0 then decr brace
    | _ -> ()
  done;
  arr

let word_at s i =
  let n = String.length s in
  let rec go j =
    if j < n && is_ident_char s.[j] then go (j + 1) else j
  in
  if i < n && (is_ident_char s.[i] && not (s.[i] >= '0' && s.[i] <= '9'))
  then String.sub s i (go i - i)
  else ""

let head_word s =
  let t = trim s in
  word_at t 0

let contains_word word s =
  let masked = mask_literals s in
  let n = String.length masked and m = String.length word in
  let rec go i =
    if i + m > n then false
    else if
      String.sub masked i m = word
      && (i = 0 || not (is_ident_char masked.[i - 1]))
      && (i + m >= n || not (is_ident_char masked.[i + m]))
    then true
    else go (i + 1)
  in
  go 0

(* ---------- site parsing ---------- *)

type context =
  | Let_statement
  | Let_else
  | If_let
  | While_let
  | Let_chain

let context_of_keyword = function
  | "let_statement" -> Some Let_statement
  | "let_else" -> Some Let_else
  | "if_let" -> Some If_let
  | "while_let" -> Some While_let
  | "let_chain" -> Some Let_chain
  | _ -> None

let context_name = function
  | Let_statement -> "let_statement"
  | Let_else -> "let_else"
  | If_let -> "if_let"
  | While_let -> "while_let"
  | Let_chain -> "let_chain"

let is_refutable_context = function
  | Let_statement -> false
  | Let_else | If_let | While_let | Let_chain -> true

(* Index of the top-level [=] separating pattern and
   initializer in masked text, or -1.  Comparison,
   fat-arrow, compound and range [=] do not count. *)
let find_eq masked =
  let n = String.length masked in
  let top = top_level masked in
  let rec go i =
    if i >= n then -1
    else if
      top.(i) && masked.[i] = '='
      && not (starts_with_at masked i "==")
      && not (starts_with_at masked i "=>")
      && (i = 0
          || not
               (contains_sub (String.make 1 masked.[i - 1])
                  "<>!+-*/%&|^."))
    then i
    else go (i + 1)
  in
  go 0

(* Pattern, initializer (masked, else block and
   trailing semicolon stripped), mutability,
   annotation, and whether a let-else else is present.
   An else after an if initializer belongs to the if,
   not to the let. *)
let split_let text =
  let masked = mask_literals text in
  let eq = find_eq masked in
  let head, init_raw =
    if eq < 0 then (masked, "")
    else
      ( String.sub masked 0 eq,
        String.sub masked (eq + 1)
          (String.length masked - eq - 1) )
  in
  let after_let =
    let t = trim head in
    if starts_with "let" t then
      trim (String.sub t 3 (String.length t - 3))
    else t
  in
  let is_mut, after_mut =
    if
      starts_with "mut" after_let
      && (String.length after_let = 3
          || not (is_ident_char after_let.[3]))
    then
      ( true,
        trim
          (String.sub after_let 3
             (String.length after_let - 3)) )
    else (false, after_let)
  in
  let colon =
    let top = top_level after_mut in
    let n = String.length after_mut in
    let rec go i =
      if i >= n then -1
      else if
        top.(i) && after_mut.[i] = ':'
        && not (starts_with_at after_mut i "::")
        && (i = 0 || after_mut.[i - 1] <> ':')
      then i
      else go (i + 1)
    in
    go 0
  in
  let pattern, typed =
    if colon < 0 then (trim after_mut, false)
    else (trim (String.sub after_mut 0 colon), true)
  in
  let init_trim = trim init_raw in
  let else_idx =
    if head_word init_trim = "if" then -1
    else begin
      let top = top_level init_trim in
      let n = String.length init_trim in
      let rec go i =
        if i + 4 > n then -1
        else if
          top.(i) && word_at init_trim i = "else"
          && (i = 0 || not (is_ident_char init_trim.[i - 1]))
        then i
        else go (i + 1)
      in
      go 0
    end
  in
  let has_else = else_idx >= 0 in
  let init =
    let body =
      if has_else then trim (String.sub init_trim 0 else_idx)
      else init_trim
    in
    if ends_with ";" body then
      trim (String.sub body 0 (String.length body - 1))
    else body
  in
  let else_block =
    if has_else then
      String.sub init_trim else_idx
        (String.length init_trim - else_idx)
    else ""
  in
  (pattern, init, is_mut, typed, has_else, else_block)

let pattern_of text =
  let pattern, _, _, _, _, _ = split_let text in
  pattern

let initializer_of text =
  let _, init, _, _, _, _ = split_let text in
  init

let is_mut text =
  let _, _, m, _, _, _ = split_let text in
  m

let is_typed text =
  let _, _, _, t, _, _ = split_let text in
  t

let has_else text =
  let _, _, _, _, e, _ = split_let text in
  e

let else_block_of text =
  let _, _, _, _, _, b = split_let text in
  b

(* ---------- pattern classification ---------- *)

type pattern_form =
  | Pat_ident
  | Pat_tuple_variant
  | Pat_struct
  | Pat_tuple
  | Pat_wildcard
  | Pat_reference
  | Pat_or
  | Pat_at
  | Pat_slice
  | Pat_path
  | Pat_literal
  | Pat_range
  | Pat_other

let pattern_form_name = function
  | Pat_ident -> "ident"
  | Pat_tuple_variant -> "tuple_variant"
  | Pat_struct -> "struct_pattern"
  | Pat_tuple -> "tuple"
  | Pat_wildcard -> "wildcard"
  | Pat_reference -> "reference"
  | Pat_or -> "or_pattern"
  | Pat_at -> "at_binding"
  | Pat_slice -> "slice"
  | Pat_path -> "path"
  | Pat_literal -> "literal"
  | Pat_range -> "range"
  | Pat_other -> "other"

let is_path_text s =
  let n = String.length s in
  n > 0
  && (let rec go i =
        i >= n
        || ((is_ident_char s.[i] || s.[i] = ':') && go (i + 1))
      in
      go 0)
  && word_at s 0 <> ""

let pattern_form text =
  let p = pattern_of text in
  if p = "_" then Pat_wildcard
  else if p = "" then Pat_other
  else begin
    let top = top_level p in
    let n = String.length p in
    let exists_top pred =
      let rec go i = i < n && ((top.(i) && pred i) || go (i + 1)) in
      go 0
    in
    if
      exists_top (fun i ->
          p.[i] = '|'
          && not (starts_with_at p i "||")
          && (i = 0 || p.[i - 1] <> '|'))
    then Pat_or
    else if exists_top (fun i -> p.[i] = '@') then Pat_at
    else if p.[0] = '&' then Pat_reference
    else if p.[0] = '(' then Pat_tuple
    else if p.[0] = '[' then Pat_slice
    else if
      (p.[0] >= '0' && p.[0] <= '9')
      || p = "true" || p = "false"
      || (p.[0] = '-' && n > 1 && p.[1] >= '0' && p.[1] <= '9')
    then if contains_sub ".." p then Pat_range else Pat_literal
    else if ends_with "}" p then Pat_struct
    else if ends_with ")" p then Pat_tuple_variant
    else if is_path_text p then
      if contains_sub "::" p || (p.[0] >= 'A' && p.[0] <= 'Z')
      then Pat_path
      else Pat_ident
    else Pat_other
  end

(* Leading path of the pattern: the binding name of an
   ident pattern, the variant of a tuple or struct
   pattern. *)
let pattern_head text =
  let p = pattern_of text in
  let n = String.length p in
  let rec go i =
    if i < n && (is_ident_char p.[i] || p.[i] = ':') then
      go (i + 1)
    else i
  in
  String.sub p 0 (go 0)

let binding_name text =
  if pattern_form text = Pat_ident then pattern_of text
  else ""

let pattern_has_rest text =
  pattern_form text = Pat_struct
  && contains_sub ".." (pattern_of text)

let pattern_binds_mut text =
  contains_word "mut" (pattern_of text)

(* ---------- initializer classification ---------- *)

type init_form =
  | Init_method_call
  | Init_call
  | Init_question
  | Init_reference
  | Init_ident
  | Init_match
  | Init_if
  | Init_operator
  | Init_field
  | Init_struct_literal
  | Init_await
  | Init_macro
  | Init_literal
  | Init_closure
  | Init_path
  | Init_async_block
  | Init_array
  | Init_unary
  | Init_block
  | Init_unsafe
  | Init_loop
  | Init_index
  | Init_tuple
  | Init_none
  | Init_other

let init_form_name = function
  | Init_method_call -> "method_call"
  | Init_call -> "call"
  | Init_question -> "question"
  | Init_reference -> "reference"
  | Init_ident -> "ident"
  | Init_match -> "match"
  | Init_if -> "if"
  | Init_operator -> "operator"
  | Init_field -> "field"
  | Init_struct_literal -> "struct_literal"
  | Init_await -> "await"
  | Init_macro -> "macro"
  | Init_literal -> "literal"
  | Init_closure -> "closure"
  | Init_path -> "path"
  | Init_async_block -> "async_block"
  | Init_array -> "array"
  | Init_unary -> "unary"
  | Init_block -> "block"
  | Init_unsafe -> "unsafe_block"
  | Init_loop -> "loop"
  | Init_index -> "index"
  | Init_tuple -> "tuple"
  | Init_none -> "none"
  | Init_other -> "other"

(* A genuine top-level binary operator: logic,
   comparison, arithmetic, range or cast.  Angle
   brackets alone are not counted (turbofish and
   generics), shifts need surrounding spaces, and a
   single [&] or [|] counts only between operands, so
   references and closure parameters do not. *)
let has_top_operator s =
  let n = String.length s in
  let top = top_level s in
  let prev_nonspace i =
    let rec go j =
      if j < 0 then -1
      else if s.[j] = ' ' then go (j - 1)
      else j
    in
    go (i - 1)
  in
  let operand_before i =
    let j = prev_nonspace i in
    j >= 0
    && (is_ident_char s.[j] || s.[j] = ')' || s.[j] = ']'
        || s.[j] = '}')
  in
  let rec go i =
    if i >= n then false
    else if not top.(i) then go (i + 1)
    else if
      starts_with_at s i "&&" || starts_with_at s i "||"
      || starts_with_at s i "==" || starts_with_at s i "!="
      || starts_with_at s i "<=" || starts_with_at s i ">="
      || starts_with_at s i " << " || starts_with_at s i " >> "
      || (starts_with_at s i ".."
          && (i = 0 || s.[i - 1] <> '.'))
      || (word_at s i = "as"
          && (i = 0 || not (is_ident_char s.[i - 1])))
    then true
    else if
      contains_sub (String.make 1 s.[i]) "+-*/%^"
      && operand_before i
      && not (starts_with_at s i "->")
    then true
    else if
      (s.[i] = '&' || s.[i] = '|')
      && operand_before i
      && (i + 1 >= n || s.[i + 1] <> s.[i])
      && (i = 0 || s.[i - 1] <> s.[i])
    then true
    else go (i + 1)
  in
  go 0

(* Index of the delimiter matching the one at [i], or
   -1.  Input is masked, so literals hold no
   delimiters. *)
let matching_delim s i =
  let n = String.length s in
  let open_c = s.[i] in
  let close_c =
    match open_c with '(' -> ')' | '[' -> ']' | _ -> '}'
  in
  let rec go j depth =
    if j >= n then -1
    else if s.[j] = open_c then go (j + 1) (depth + 1)
    else if s.[j] = close_c then
      if depth = 1 then j else go (j + 1) (depth - 1)
    else go (j + 1) depth
  in
  go i 0

let matching_open_paren s =
  let n = String.length s in
  let rec go i depth =
    if i < 0 then -1
    else if s.[i] = ')' then go (i - 1) (depth + 1)
    else if s.[i] = '(' then
      if depth = 1 then i else go (i - 1) (depth - 1)
    else go (i - 1) depth
  in
  go (n - 1) 0

let trailing_ident s =
  let n = String.length s in
  let rec go i =
    if i >= 0 && is_ident_char s.[i] then go (i - 1) else i + 1
  in
  let start = go (n - 1) in
  (String.sub s start (n - start), start)

let strip_turbofish s =
  let t = trim s in
  if ends_with ">" t then begin
    let n = String.length t in
    let rec go i depth =
      if i < 0 then -1
      else if t.[i] = '>' then go (i - 1) (depth + 1)
      else if t.[i] = '<' then
        if depth = 1 then i else go (i - 1) (depth - 1)
      else go (i - 1) depth
    in
    let lt = go (n - 1) 0 in
    if lt >= 2 && String.sub t (lt - 2) 2 = "::" then
      trim (String.sub t 0 (lt - 2))
    else t
  end
  else t

(* Callee name and whether it is a method call, for an
   initializer ending in [)]; [None] otherwise. *)
let callee_of init =
  let t = trim init in
  if not (ends_with ")" t) then None
  else
    let open_idx = matching_open_paren t in
    if open_idx < 0 then None
    else
      let head = strip_turbofish (String.sub t 0 open_idx) in
      let name, start = trailing_ident head in
      if name = "" then None
      else
        let before = trim (String.sub head 0 start) in
        Some (name, ends_with "." before)

let callee_name text =
  let init = initializer_of text in
  let stripped =
    if ends_with "?" init then
      trim (String.sub init 0 (String.length init - 1))
    else if ends_with ".await" init then
      trim (String.sub init 0 (String.length init - 6))
    else init
  in
  match callee_of stripped with
  | Some (name, _) -> name
  | None -> ""

(* Macro name when the initializer is one macro
   invocation spanning the whole initializer. *)
let macro_name_of init =
  let t = trim init in
  let n = String.length t in
  let rec path_end i =
    if i < n && (is_ident_char t.[i] || t.[i] = ':') then
      path_end (i + 1)
    else i
  in
  let pe = path_end 0 in
  if
    pe > 0 && pe + 1 < n && t.[pe] = '!'
    && (t.[pe + 1] = '(' || t.[pe + 1] = '['
        || t.[pe + 1] = '{')
    && matching_delim t (pe + 1) = n - 1
  then
    let path = String.sub t 0 pe in
    let name, _ = trailing_ident path in
    name
  else ""

let init_form text =
  let init = initializer_of text in
  if init = "" then Init_none
  else begin
    let hw = head_word init in
    if hw = "match" then Init_match
    else if hw = "if" then Init_if
    else if hw = "while" || hw = "for" || hw = "loop" then
      Init_loop
    else if hw = "unsafe" then Init_unsafe
    else if hw = "async" then Init_async_block
    else if hw = "move" && contains_sub "|" init then
      Init_closure
    else if init.[0] = '|' then Init_closure
    else if init.[0] = '{' then Init_block
    else if has_top_operator init then Init_operator
    else if init.[0] = '&' then Init_reference
    else if
      init.[0] = '!' || init.[0] = '-' || init.[0] = '*'
    then
      if init.[0] = '-' && String.length init > 1
         && init.[1] >= '0' && init.[1] <= '9'
      then Init_literal
      else Init_unary
    else if macro_name_of init <> "" then Init_macro
    else if ends_with ".await" init then Init_await
    else if ends_with "?" init then Init_question
    else if ends_with ")" init then
      match callee_of init with
      | Some (_, true) -> Init_method_call
      | Some (_, false) -> Init_call
      | None -> Init_other
    else if ends_with "]" init then
      if init.[0] = '[' && matching_delim init 0 = String.length init - 1
      then Init_array
      else Init_index
    else if ends_with "}" init then Init_struct_literal
    else if
      (init.[0] >= '0' && init.[0] <= '9')
      || init = "true" || init = "false"
    then Init_literal
    else if is_path_text init then
      if contains_sub "::" init then Init_path else Init_ident
    else if
      let name, start = trailing_ident init in
      name <> "" && start >= 2
      && String.sub init (start - 2) 2 = " ."
      || (name <> "" && start >= 1 && init.[start - 1] = '.')
    then Init_field
    else if init.[0] = '(' then Init_tuple
    else Init_other
  end

(* ---------- evaluation model ---------- *)

type outcome =
  | Bound
  | Skipped_branch
  | Loop_ended
  | Chain_short_circuit
  | Diverged_else

let outcome_name = function
  | Bound -> "bound"
  | Skipped_branch -> "skipped_branch"
  | Loop_ended -> "loop_ended"
  | Chain_short_circuit -> "chain_short_circuit"
  | Diverged_else -> "diverged_else"

(* The initializer has been evaluated once; [matches]
   is whether the pattern matched its value.  A
   statement pattern is irrefutable, so [matches] is
   always true there. *)
let eval_context context matches =
  if matches then Bound
  else
    match context with
    | Let_statement -> Bound
    | If_let -> Skipped_branch
    | While_let -> Loop_ended
    | Let_chain -> Chain_short_circuit
    | Let_else -> Diverged_else

(* A let chain evaluates its conditions left to right
   and stops at the first mismatch; the count of
   conditions actually evaluated comes back with the
   outcome. *)
let eval_chain conditions =
  let rec go evaluated = function
    | [] -> (Bound, evaluated)
    | true :: rest -> go (evaluated + 1) rest
    | false :: _ -> (Chain_short_circuit, evaluated + 1)
  in
  go 0 conditions

(* A while-let re-evaluates its scrutinee each
   iteration and ends on the first mismatch; the
   number of bound iterations comes back. *)
let eval_while_let scrutinees =
  let rec go bound = function
    | [] -> bound
    | true :: rest -> go (bound + 1) rest
    | false :: _ -> bound
  in
  go 0 scrutinees

let can_reassign text = is_mut text

(* [let _ = expr] evaluates and drops at once, unlike
   a named binding, which lives to its scope end even
   when shadowed. *)
let drops_immediately text = pattern_form text = Pat_wildcard

let else_diverges text =
  let block = else_block_of text in
  block <> ""
  && (contains_word "return" block
      || contains_word "continue" block
      || contains_word "break" block)

(* ---------- checks ---------- *)

let checks =
  [ ( "ident statement",
      pattern_form "let scale = previous * 2;" = Pat_ident
      && binding_name "let scale = previous * 2;" = "scale"
      && init_form "let scale = previous * 2;" = Init_operator );
    ( "mut typed statement",
      is_mut "let mut roots: Vec<_> = Vec::new();"
      && is_typed "let mut roots: Vec<_> = Vec::new();"
      && init_form "let mut roots: Vec<_> = Vec::new();"
         = Init_call
      && callee_name "let mut roots: Vec<_> = Vec::new();"
         = "new" );
    ( "tuple variant if-let",
      pattern_form "let Some(prefix) = proposed" = Pat_tuple_variant
      && pattern_head "let Some(prefix) = proposed" = "Some"
      && init_form "let Some(prefix) = proposed" = Init_ident
      && not (has_else "let Some(prefix) = proposed") );
    ( "struct pattern let-else",
      pattern_form
        "let FileSystemPath::Path { path } = &entry.path else { return None; };"
      = Pat_struct
      && pattern_head
           "let FileSystemPath::Path { path } = &entry.path else { return None; };"
         = "FileSystemPath::Path"
      && init_form
           "let FileSystemPath::Path { path } = &entry.path else { return None; };"
         = Init_reference
      && has_else
           "let FileSystemPath::Path { path } = &entry.path else { return None; };"
      && else_diverges
           "let FileSystemPath::Path { path } = &entry.path else { return None; };" );
    ( "if initializer else is not let-else",
      init_form "let scale = if ready { 1.0 } else { 0.5 };"
      = Init_if
      && not (has_else "let scale = if ready { 1.0 } else { 0.5 };") );
    ( "operator outranks macro head",
      init_form
        "let bound = matches!(entry.path, FileSystemPath::Path { .. }) && implicit == Some(path);"
      = Init_operator );
    ( "macro spanning initializer",
      init_form "let mut decisions = vec![Approved, ApprovedForSession];"
      = Init_macro
      && macro_name_of (initializer_of "let mut decisions = vec![Approved];")
         = "vec" );
    ( "turbofish method callee",
      init_form "let roots = entries.iter().collect::<Vec<_>>();"
      = Init_method_call
      && callee_name "let roots = entries.iter().collect::<Vec<_>>();"
         = "collect" );
    ( "question initializer",
      init_form "let path = path.to_abs_path().ok()?;"
      = Init_question
      && callee_name "let path = path.to_abs_path().ok()?;" = "ok" );
    ( "await initializer",
      init_form "let page = list_threads_db(ctx).await;"
      = Init_await
      && callee_name "let page = list_threads_db(ctx).await;"
         = "list_threads_db" );
    ( "closure initializer with comma parameters",
      init_form "let event = |message, moderation| { message };"
      = Init_closure );
    ( "reference and field initializers",
      init_form "let Some(meta) = &self.meta" = Init_reference
      && init_form "let limit = self.auto_compact_token_limit;"
         = Init_field );
    ( "wildcard drops immediately",
      pattern_form "let _ = metrics.counter(name, 1, tags);"
      = Pat_wildcard
      && drops_immediately "let _ = metrics.counter(name, 1, tags);"
      && not (drops_immediately "let count = metrics.counter(name, 1, tags);") );
    ( "context of keyword",
      context_of_keyword "let_statement" = Some Let_statement
      && context_of_keyword "let_else" = Some Let_else
      && context_of_keyword "if_let" = Some If_let
      && context_of_keyword "while_let" = Some While_let
      && context_of_keyword "let_chain" = Some Let_chain
      && context_of_keyword "let" = None
      && is_refutable_context If_let
      && not (is_refutable_context Let_statement) );
    ( "statement and branch outcomes",
      eval_context Let_statement true = Bound
      && eval_context If_let true = Bound
      && eval_context If_let false = Skipped_branch
      && eval_context While_let false = Loop_ended );
    ( "let-else outcomes",
      eval_context Let_else true = Bound
      && eval_context Let_else false = Diverged_else
      && eval_context Let_chain false = Chain_short_circuit );
    ( "chain short-circuits",
      eval_chain [ true; true; false; true ]
      = (Chain_short_circuit, 3)
      && eval_chain [ true; true ] = (Bound, 2) );
    ( "while-let ends on mismatch",
      eval_while_let [ true; true; true; false; true ] = 3
      && eval_while_let [ false ] = 0 );
    ( "mutability governs reassignment",
      can_reassign "let mut count = 0;"
      && not (can_reassign "let count = 0;")
      && pattern_binds_mut "let Some(mut reader) = slot.take() else { return; };"
      && not (pattern_binds_mut "let Some(reader) = slot.take() else { return; };") );
    ( "tuple and struct rest patterns",
      pattern_form "let (message, tool) = pair;" = Pat_tuple
      && pattern_has_rest
           "let Self::Create { session_id, .. } = self"
      && not
           (pattern_has_rest "let Self { session_id } = self") );
    ( "literal masking keeps structure",
      init_form "let text = format!(\"a; } && b\");" = Init_macro
      && pattern_form "let marker = ';';" = Pat_ident
      && init_form "let marker = ';';" = Init_literal
      && init_form "let raw = r#\"x } y\"#;" = Init_literal );
    ( "form and outcome names",
      pattern_form_name Pat_tuple_variant = "tuple_variant"
      && pattern_form_name Pat_struct = "struct_pattern"
      && init_form_name Init_method_call = "method_call"
      && init_form_name Init_question = "question"
      && context_name Let_else = "let_else"
      && outcome_name Diverged_else = "diverged_else" ) ]

let check_count = List.length checks
