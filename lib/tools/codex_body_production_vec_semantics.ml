(* Completeness deepening round 85 (2026-12-26, tools
   line): body-level surface opened in round 30
   (primary-lens total 64,250; rounds 30-84 bodied
   predicate/error/panic/runtime macros, loop
   transfer, async move blocks, the whole [return]
   lens, let families through the computed-
   initializer heads of round 82 and every [format!]
   partition through round 84, 36,212 remaining);
   this round opens the [vec!] macro family and
   bodies its production-file partition, 511
   occurrences.  Only the invocation itself is
   bodied -- the text runs from [vec!] to its
   closing bracket, never the binding, field or
   call it feeds, whose inner occurrences stay in
   their own lens remainders in the old caliber.
   Elements evaluate left to right exactly as
   written and the vector holds exactly those
   values in that order: a fallible element
   propagates its error before any later element
   runs, so a scope list, approval key or command
   vector is never built from a defaulted element;
   the repeat form [vec![value; count]] clones the
   value the written number of times, never a
   truncated or padded count; the empty form is an
   empty vector, never a fabricated hunk, scope or
   argument.  Masked census as in round 30
   (string/comment/char-literal masked for
   detection, original text kept for verbatim
   excerpts; 636 files, reproducing round 30's
   [vec!] 1,588 exactly): production-file 511
   (this round), test-file 1,077 left for its own
   round, under the round 81 test-source definition
   (basename carries [test], or under [tests/] /
   [benches/]); a production file may still carry
   an inline [cfg(test)] module, which this
   file-level partition does not split, exactly as
   the [format!] partitions before it.  Forms:
   list 495, empty 13, repeat 3 ([vec![0;
   ID_FILTER_WORDS]], [vec![0; buffer_len]],
   [vec![0; full_len.min(MAX_SCRIPT_ERROR_BYTES)]]);
   element counts zero 13, one 368, two 62, three
   46, four 17, seven 4, eight 1.  Contexts:
   call-argument 284, field 132,
   binding-or-assignment 60, array-element 16,
   statement 9, return 4, closure-body 4,
   match-arm 2; a leading [&] / [&mut] reference
   on none.  15 of 18 crates carry any:
   shell-command 171, core/tools 137, apply-patch
   94, git-utils 28, codex-mcp 23, rmcp-client 16,
   tools 15, exec-server-protocol 12,
   code-mode-protocol 6, code-mode-runtime 4,
   execpolicy 1, ext/goal 1, file-search 1,
   file-system 1, file-watcher 1 (core/unified_exec,
   code-mode and code-mode-host none).  238
   single-line, spans total 2,002 lines, longest
   52.  A test-file invocation, a [vec] type or
   path with no [!], a path-qualified
   [std::vec!], a parenthesized [vec!(..)] form
   and a form merely mentioned in a string are not
   this family.  Semantics, as Rust defines them.
   Sampled production decisions match the bodied
   texts and fail closed: the dangerous-command
   shell vector ([vec!["sh".to_string(),
   "-c".to_string(), action.clone()]] in
   shell-command/src/command_safety/
   is_dangerous_command.rs) carries exactly the
   written shell, flag and action, never a
   defaulted command; the approval cache key
   vector in core/src/tools/approvals.rs holds
   exactly the one exec-command key built from the
   actual environment and command; the execpolicy
   amendment arguments ([vec![format!("host=
   {host}"), format!("protocol={protocol}"),
   format!("decision={decision}")]] in
   execpolicy/src/amend.rs) name the actual host,
   protocol and decision, never a defaulted allow;
   the shlex fallback vectors in shell-command/
   src/parse_command.rs hold exactly the script
   being parsed when splitting fails.  This module
   is the shared semantic core; the five sibling
   registry modules body all 511 occurrences
   semantic 1:1 (source, line, end_line,
   element_count, form, context, reference,
   invocation text verbatim with whitespace
   outside string literals collapsed and comments
   dropped, since collapsing would let a line
   comment swallow the following code):
   codex_core_body_production_vec_semantics.ml
   (core 137),
   codex_mcp_body_production_vec_semantics.ml
   (codex-mcp 23),
   codex_rmcp_client_body_production_vec_
   semantics.ml (rmcp-client 16),
   codex_shell_command_body_production_vec_
   semantics.ml (shell-command 171),
   codex_tools_body_production_vec_semantics.ml
   (remaining crates 164).  [element_count] and
   [form] (agreeing with every registry field),
   [is_production_vec] / [question_count] /
   [macro_count] / [await_count] read the
   invocation's own shape, with string literals
   (raw strings included) masked before any
   bracket scan so a bracket or comma inside an
   element string cannot move a boundary; host
   effects stay with the caller via [run]'s check
   callback.  ococ overlap: OCaml list literals
   have no Rust [vec!] repeat, move or [Clone]
   semantics to reuse; registered only, no
   replacement.  *)

type production_vec = {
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
    "array-element"; "statement"; "return"; "closure-body";
    "match-arm" ]

(* This family, and only this family: a bare
   production-file [vec![..]] whose derived form and
   element count agree with the registry.  A
   test-file invocation, a [vec] type or path with
   no [!], a path-qualified [std::vec!], a
   parenthesized [vec!(..)] form, a form merely
   mentioned in a string and a registry field
   disagreeing with the text are rejected, so a
   forbidden shape can never slip through as a
   defaulted command, scope, approval key or patch
   hunk: the vector holds exactly the written
   elements, in order, or it does not build at
   all. *)
let is_production_vec occurrence =
  let s = trim occurrence.text in
  starts_with s "vec!["
  && ends_with s "]"
  && element_count occurrence = occurrence.element_count
  && form occurrence = occurrence.form
  && List.mem occurrence.context valid_contexts
  && not (is_test_source occurrence)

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

let count_production_vec occurrences =
  count_where is_production_vec occurrences

let count_element_count count occurrences =
  count_where (fun o -> o.element_count = count) occurrences

let find ~source ~line occurrences =
  List.find_opt
    (fun o -> o.source = source && o.line = line)
    occurrences
