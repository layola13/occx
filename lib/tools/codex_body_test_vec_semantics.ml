(* Completeness deepening round 86 (2026-12-26, tools
   line): body-level surface opened in round 30
   (primary-lens total 64,250; rounds 30-85 bodied
   predicate/error/panic/runtime macros, loop
   transfer, async move blocks, the whole [return]
   lens, let families through the computed-
   initializer heads of round 82, every [format!]
   partition through round 84 and the production-
   file [vec!] partition of round 85, 35,701
   remaining); this round bodies the core/src/tools
   and codex-mcp share of the test-file [vec!]
   partition, 523 occurrences.  Only the invocation
   itself is bodied -- the text runs from [vec!] to
   its closing bracket, never the assertion, binding
   or call it feeds, whose inner occurrences stay in
   their own lens remainders in the old caliber.
   Elements evaluate left to right exactly as
   written and the vector holds exactly those values
   in that order: a fallible element propagates its
   error before any later element runs, so an
   expected tool list, catalog page or plugin path
   vector is never built from a defaulted element;
   the repeat form [vec![value; count]] clones its
   value the written number of times, never a
   truncated or padded count -- the pagination
   boundary vectors [vec![(); MAX_MCP_CATALOG_ITEMS
   + 1]] and [vec![(); MAX_MCP_CATALOG_ITEMS]] in
   codex-mcp/src/pagination_tests.rs differ by
   exactly one element and the oversized page must
   fail; the empty form is an empty vector, never a
   fabricated tool, scope or argument.  Masked
   census as in round 30 (string/comment/char-
   literal masked for detection, original text kept
   for verbatim excerpts; 636 files, reproducing
   round 30's [vec!] 1,588 and round 85's 511
   production-file registry exactly, source, line,
   end_line, element_count, form, context and
   reference as a multiset): production-file 511
   bodied round 85, test-file 1,077, of which
   core/src/tools 311 and codex-mcp 212 are bodied
   here and the remaining 554 in other crates stay
   for their own partition, under the round 81
   test-source definition (basename carries [test],
   or under [tests/] / [benches/]).  Forms: list
   503, empty 17, repeat 3; element counts zero 17,
   one 352, two 79, three 59, four 6, five 7, six
   2, seven 1 (765 elements in all).  Contexts:
   call-argument 282, field 118,
   binding-or-assignment 106, statement 9,
   array-element 4, match-arm 3, closure-body 1; a
   leading [&] / [&mut] reference on 7.  325
   single-line, spans total 1,652 lines, longest
   43.  A production-file invocation, a test-file
   invocation in another crate, a [vec] type or
   path with no [!], a path-qualified [std::vec!],
   a parenthesized [vec!(..)] form and a form
   merely mentioned in a string are not this
   family.  Semantics, as Rust defines them.
   Sampled decisions match the bodied texts and
   fail closed: the oversized catalog page and the
   exact-limit page above; the verified-access
   response chunk [vec![b' ';
   MAX_VERIFIED_ACCESS_RESPONSE_BYTES]] in
   codex-mcp/src/trusted_access_tests.rs, sized to
   push the response over one mebibyte so it is
   rejected, never truncated into acceptance; the
   plugin path argument [&vec![format!("{}:{}",
   plugin_root.display(), plugin_data_root.display
   ())]] in codex-mcp/src/plugin_config_tests.rs,
   naming exactly the expanded plugin root and
   data root, never a defaulted path.  This module
   is the shared semantic core; the four sibling
   registry modules body all 523 occurrences
   semantic 1:1 (source, line, end_line,
   element_count, form, context, reference,
   invocation text verbatim with whitespace outside
   string literals collapsed and comments dropped,
   since collapsing would let a line comment
   swallow the following code):
   codex_core_test_vec_handlers_runtimes_
   semantics.ml (110),
   codex_core_test_vec_executed_tool_calls_
   semantics.ml (64),
   codex_core_test_vec_top_level_semantics.ml
   (137), codex_mcp_test_vec_semantics.ml (212).
   [element_count] and [form] (agreeing with every
   registry field), [is_test_vec] /
   [question_count] / [macro_count] / [await_count]
   read the invocation's own shape, with string
   literals (raw strings included) masked before
   any bracket scan so a bracket or comma inside an
   element string cannot move a boundary; host
   effects stay with the caller via [run]'s check
   callback.  ococ overlap: OCaml list literals
   have no Rust [vec!] repeat, move or [Clone]
   semantics to reuse; registered only, no
   replacement.  *)

type test_vec = {
  source : string;
  line : int;
  end_line : int;
  element_count : int;
  form : string;
  context : string;
  reference : bool;
  text : string;
}

let run ~check occurrence = check occurrence

let contains haystack needle =
  let n = String.length haystack and m = String.length needle in
  let rec go i =
    i + m <= n && (String.sub haystack i m = needle || go (i + 1))
  in
  m = 0 || go 0

let starts_with s prefix =
  let n = String.length s and m = String.length prefix in
  n >= m && String.sub s 0 m = prefix

let ends_with s suffix =
  let n = String.length s and m = String.length suffix in
  n >= m && String.sub s (n - m) m = suffix

(* Test context by source path, same granularity as
   round 30. *)
let is_test_source occurrence =
  let base =
    match String.rindex_opt occurrence.source '/' with
    | Some i ->
        String.sub occurrence.source (i + 1)
          (String.length occurrence.source - i - 1)
    | None -> occurrence.source
  in
  contains base "test" || contains occurrence.source "/tests/"
  || contains occurrence.source "/benches/"

let span_lines occurrence = occurrence.end_line - occurrence.line + 1
let is_single_line occurrence = occurrence.line = occurrence.end_line

let trim s =
  let n = String.length s in
  let rec first i =
    if i < n && (s.[i] = ' ' || s.[i] = '\n' || s.[i] = '\t')
    then first (i + 1)
    else i
  in
  let rec last i =
    if i >= 0 && (s.[i] = ' ' || s.[i] = '\n' || s.[i] = '\t')
    then last (i - 1)
    else i
  in
  let a = first 0 and b = last (n - 1) in
  if b < a then "" else String.sub s a (b - a + 1)

let is_ident_char c =
  (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
  || (c >= '0' && c <= '9') || c = '_'

let is_ident_text s =
  String.length s > 0
  && not (s.[0] >= '0' && s.[0] <= '9')
  && (let rec go i =
        i >= String.length s || (is_ident_char s.[i] && go (i + 1))
      in
      go 0)

(* String literals masked to spaces (length kept), so
   a bracket, comma or [?] inside a string argument
   cannot move a boundary scan.  Raw strings
   ([r#".."#], [br#".."#], and the hashless [r".."]
   form) are masked whole -- their payloads carry
   quotes and braces that would otherwise split the
   scan -- and char literals of the ['x'] form are
   masked whole, lifetimes are not. *)
let mask_literals_gen ~placeholder s =
  let n = String.length s in
  let out = Bytes.of_string s in
  let blank i j =
    for k = i to min j (n - 1) do
      if Bytes.get out k <> '\n' then Bytes.set out k ' '
    done;
    if placeholder && i < n then Bytes.set out i 'S'
  in
  let raw_string_end i =
    let start = if s.[i] = 'b' || s.[i] = 'c' then i + 1 else i in
    if start >= n || s.[start] <> 'r' then -1
    else
      let rec hashes j =
        if j < n && s.[j] = '#' then hashes (j + 1) else j
      in
      let j = hashes (start + 1) in
      if j >= n || s.[j] <> '"' then -1
      else
        let hash_count = j - start - 1 in
        let rec scan k =
          if k >= n then n
          else if s.[k] = '"' then
            let rec closing m count =
              if count = hash_count then Some m
              else if m < n && s.[m] = '#'
              then closing (m + 1) (count + 1)
              else None
            in
            match closing (k + 1) 0 with
            | Some e -> e
            | None -> scan (k + 1)
          else scan (k + 1)
        in
        scan (j + 1)
  in
  let rec go i =
    if i >= n then ()
    else if
      (s.[i] = 'r'
      || ((s.[i] = 'b' || s.[i] = 'c') && i + 1 < n
         && s.[i + 1] = 'r'))
      && (i = 0 || not (is_ident_char s.[i - 1]))
      && raw_string_end i > i
    then (
      let j = raw_string_end i in
      blank i (j - 1);
      go j)
    else if
      s.[i] = '"'
      || ((s.[i] = 'b' || s.[i] = 'c') && i + 1 < n
         && s.[i + 1] = '"'
         && (i = 0 || not (is_ident_char s.[i - 1])))
    then (
      let rec scan j =
        if j >= n then n
        else if s.[j] = '\\' then scan (j + 2)
        else if s.[j] = '"' then j + 1
        else scan (j + 1)
      in
      let j = scan (if s.[i] = '"' then i + 1 else i + 2) in
      blank i (j - 1);
      go j)
    else if
      s.[i] = '\''
      && i + 2 < n
      && s.[i + 2] = '\''
      && s.[i + 1] <> '\\'
    then (
      blank i (i + 2);
      go (i + 3))
    else if
      s.[i] = '\''
      && i + 3 < n
      && s.[i + 1] = '\\'
      && s.[i + 3] = '\''
    then (
      blank i (i + 3);
      go (i + 4))
    else go (i + 1)
  in
  go 0;
  Bytes.to_string out

let mask_literals s = mask_literals_gen ~placeholder:false s

(* Literals masked to a single [S] placeholder, so an
   argument list of string literals keeps its
   separators visible and a string-literal receiver
   reads as the bare placeholder [S], which this
   family rejects. *)
let mask_placeholders s = mask_literals_gen ~placeholder:true s

(* The invocation body's top-level shape in
   placeholder-masked text: commas and semicolons at
   bracket depth one, and whether the body is empty
   or ends in a trailing comma.  A string-literal
   element keeps its [S] placeholder, so it is never
   mistaken for blank space after a comma. *)
let body_shape occurrence =
  let s = mask_placeholders occurrence.text in
  let n = String.length s in
  let open_bracket =
    let rec go i =
      if i >= n then -1 else if s.[i] = '[' then i else go (i + 1)
    in
    go 0
  in
  if open_bracket < 0 then (0, 0, true, false)
  else
    let rec go i depth commas semis last_nonspace =
      if i >= n then (commas, semis, last_nonspace < 0,
                      last_nonspace >= 0
                      && s.[last_nonspace] = ',')
      else if s.[i] = '(' || s.[i] = '[' || s.[i] = '{' then
        go (i + 1) (depth + 1) commas semis i
      else if s.[i] = ')' || s.[i] = ']' || s.[i] = '}' then
        if depth = 1 && s.[i] = ']' then
          (commas, semis, last_nonspace < 0,
           last_nonspace >= 0 && s.[last_nonspace] = ',')
        else go (i + 1) (depth - 1) commas semis i
      else if s.[i] = ',' && depth = 1 then
        go (i + 1) depth (commas + 1) semis i
      else if s.[i] = ';' && depth = 1 then
        go (i + 1) depth commas (semis + 1) i
      else if s.[i] = ' ' || s.[i] = '\n' || s.[i] = '\t' then
        go (i + 1) depth commas semis last_nonspace
      else go (i + 1) depth commas semis i
    in
    go (open_bracket + 1) 1 0 0 (-1)

let form occurrence =
  let _commas, semis, empty, _trailing = body_shape occurrence in
  if empty then "empty"
  else if semis >= 1 then "repeat"
  else "list"

let element_count occurrence =
  let commas, semis, empty, trailing = body_shape occurrence in
  if empty then 0
  else if semis >= 1 then 1
  else if trailing then commas
  else commas + 1

let question_count occurrence =
  let s = mask_literals occurrence.text in
  let rec go i acc =
    if i >= String.length s then acc
    else go (i + 1) (if s.[i] = '?' then acc + 1 else acc)
  in
  go 0 0

let await_count occurrence =
  let s = mask_literals occurrence.text in
  let rec go i acc =
    if i + 6 > String.length s then acc
    else if String.sub s i 6 = ".await" then go (i + 6) (acc + 1)
    else go (i + 1) acc
  in
  go 0 0

(* Nested macro invocations inside the elements:
   [<path>!] followed by a delimiter, the head
   [vec!] itself excluded. *)
let macro_count occurrence =
  let s = mask_literals occurrence.text in
  let n = String.length s in
  let rec go i acc =
    if i >= n then acc
    else if
      s.[i] = '!' && i > 4
      && (let j =
            let rec skip k =
              if k < n && s.[k] = ' ' then skip (k + 1) else k
            in
            skip (i + 1)
          in
          j < n && (s.[j] = '(' || s.[j] = '[' || s.[j] = '{'))
      && is_ident_char s.[i - 1]
    then go (i + 1) (acc + 1)
    else go (i + 1) acc
  in
  go 0 0

let count_element_count_agree occurrences =
  List.fold_left
    (fun acc o ->
      if element_count o = o.element_count then acc + 1 else acc)
    0 occurrences

let count_form_agree occurrences =
  List.fold_left
    (fun acc o -> if form o = o.form then acc + 1 else acc)
    0 occurrences

let valid_contexts =
  [ "call-argument"; "binding-or-assignment"; "field";
    "array-element"; "statement"; "closure-body";
    "match-arm" ]

(* This family, and only this family: a bare
   test-file [vec![..]] in core/src/tools or
   codex-mcp whose derived form and element count
   agree with the registry.  A production-file
   invocation, a test-file invocation in another
   crate (the remaining 554 test-file [vec!] heads
   are their own partition), a [vec] type or path
   with no [!], a path-qualified [std::vec!], a
   parenthesized [vec!(..)] form, a form merely
   mentioned in a string and a registry field
   disagreeing with the text are rejected, so a
   forbidden shape can never slip through as a
   defaulted expected value: the vector holds
   exactly the written elements, in order, or it
   does not build at all. *)
let in_partition occurrence =
  starts_with occurrence.source "core/src/tools/"
  || starts_with occurrence.source "codex-mcp/"

let is_test_vec occurrence =
  let s = trim occurrence.text in
  starts_with s "vec!["
  && ends_with s "]"
  && element_count occurrence = occurrence.element_count
  && form occurrence = occurrence.form
  && List.mem occurrence.context valid_contexts
  && is_test_source occurrence
  && in_partition occurrence

let count_where pred occurrences =
  List.fold_left
    (fun acc o -> if pred o then acc + 1 else acc)
    0 occurrences

let count_form name occurrences =
  count_where (fun o -> o.form = name) occurrences

let count_context name occurrences =
  count_where (fun o -> o.context = name) occurrences

let count_reference occurrences =
  count_where (fun o -> o.reference) occurrences

let count_test_source occurrences =
  count_where is_test_source occurrences

let count_single_line occurrences =
  count_where is_single_line occurrences

let count_test_vec occurrences =
  count_where is_test_vec occurrences

let count_element_count count occurrences =
  count_where (fun o -> o.element_count = count) occurrences

let find ~source ~line occurrences =
  List.find_opt
    (fun o -> o.source = source && o.line = line)
    occurrences
