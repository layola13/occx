(* Completeness deepening round 83 (2026-12-26, tools
   line): body-level surface opened in round 30
   (primary-lens total 64,250; rounds 30-82 bodied
   predicate/error/panic/runtime macros, loop
   transfer, async move blocks, the whole [return]
   lens, let families through the computed-
   initializer heads of round 82 and the explicit-
   argument [format!] invocations of round 81,
   37,264 remaining); this round bodies the next
   [format!] partition, every production-file
   captured-identifier-only invocation, 540
   occurrences.  Only the invocation itself is
   bodied -- the text runs from [format!] to its
   closing parenthesis, never the statement, field
   or call it feeds, whose inner occurrences stay
   in their own lens remainders.  The format
   literal is fixed text; every placeholder names
   an in-scope identifier and reads exactly that
   binding, with its written format spec: a name
   that is not in scope, an empty [{}] or indexed
   [{0}] placeholder with no explicit argument to
   read, or a spec-only [{:?}] is a compile error
   upstream, never a defaulted host, approval
   target, credential warning or policy reason at
   run time, and no argument evaluates at all, so
   nothing fallible can be smuggled past the
   literal.  Masked census as in round 30
   (string/comment/char-literal masked for
   detection, original text kept for verbatim
   excerpts; 636 files).  The unqualified
   parenthesized [format!] recount is 1,537: the
   492 explicit-argument invocations bodied in
   round 81 (reproduced exactly, source and line)
   and 1,045 captured-identifier-only invocations,
   of which 540 are production-file (this round)
   and 505 test-file (basename carries [test], or
   under [tests/] / [benches/], the round 81
   test-source definition; left for their own
   round).  Round 81 registered 1,541 / 1,049
   against its census; the 4-occurrence gap is the
   same few-over registered-figure gap round 42
   registered for the macro total, kept visible,
   not allocated away, and registered figures are
   kept for the lens arithmetic.  One invocation
   round 81's partition boundary turns on is
   corrected here, not silently absorbed:
   apply-patch/src/lib.rs:196 carries only a
   trailing comma after its raw literal, so it is
   captured-only and bodied now.  Placeholder
   counts: one 401, two 105, three 20, four 9,
   five 1, six 2, eleven 1, thirteen 1; 748
   placeholders in all, every one named, 49 of
   them carrying a format spec ([?] 21, [#] 13,
   precision 10, [x]/[X] 3, zero-pad 2) across 45
   invocations; 15 raw-string literals.  Contexts:
   call-argument 268, statement 90,
   binding-or-assignment 53, closure-body 52,
   field 35, array-element 15, macro-argument 13,
   match-arm 10, return 3, comparison 1; a leading
   [&] / [&mut] reference on 37.  17 of 18 crates
   carry any: core/tools 186, rmcp-client 79,
   codex-mcp 52, code-mode 31, code-mode-protocol
   25, shell-command 25, git-utils 24, ext/goal
   23, apply-patch 21, code-mode-runtime 21,
   code-mode-host 17, tools 12, execpolicy 11,
   core/unified_exec 9, exec-server-protocol 2,
   file-search 1, file-system 1 (file-watcher
   none).  373 single-line, spans total 990 lines,
   longest 42.  An explicit-argument invocation, a
   test-file invocation, a [format_args!] /
   [write!] form, a path-qualified [std::format!],
   a brace-delimited [format!{..}], a non-literal
   first argument and a form merely mentioned in a
   string are not this family.  Semantics, as Rust
   defines them.  Sampled production decisions
   match the bodied texts and fail closed: the
   approval-policy rejection ([format!("approval
   policy is {approval_policy:?}; reject command
   ..")] in core/src/tools/handlers/mod.rs) names
   the policy actually in force while rejecting,
   never granting the additional permissions; the
   policy block ([format!("Network access to
   \"{target}\" was blocked by policy.")] in
   core/src/tools/network_approval.rs) reports the
   target actually blocked; the credential-masking
   warnings in core/src/tools/runtimes/
   unified_exec.rs name the environment that will
   run unmasked instead of silently proceeding;
   the denied-reads escalation failure in
   core/src/tools/sandboxing.rs surfaces its
   [{err}] instead of escalating unverified; the
   write_stdin approval failure in
   core/src/tools/handlers/unified_exec/
   write_stdin.rs reports the approval error
   rather than fabricating approval.  This module
   is the shared semantic core; the four sibling
   registry modules body all 540 occurrences
   semantic 1:1 (source, line, end_line,
   placeholder_count, capture_kind, context,
   reference, invocation text verbatim with
   whitespace outside string literals collapsed
   and comments dropped, since collapsing would
   let a line comment swallow the following code):
   codex_core_body_captured_format_semantics.ml
   (core 195),
   codex_mcp_body_captured_format_semantics.ml
   (codex-mcp 52),
   codex_rmcp_client_body_captured_format_
   semantics.ml (rmcp-client 79),
   codex_tools_body_captured_format_semantics.ml
   (remaining crates 214).  [placeholder_count]
   and [capture_kind] (agreeing with every
   registry field), [captured_names] /
   [format_literal] / the empty / indexed / named
   / spec-only placeholder splits,
   [is_captured_format] / [question_count] /
   [macro_count] read the invocation's own shape,
   with string literals (raw strings included)
   masked before any bracket scan so a parenthesis
   or comma inside the literal cannot move a
   boundary.  Host effects stay with the caller
   via [run]'s check callback.  ococ overlap:
   OCaml [Printf] is the nearest surface, but it
   has no Rust captured-identifier or [Display]
   placeholder semantics to reuse; registered
   only, no replacement.  *)

type captured_format = {
  source : string;
  line : int;
  end_line : int;
  placeholder_count : int;
  capture_kind : string;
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

(* The invocation's top-level comma-separated parts
   in placeholder-masked text: part 0 is the format
   literal (masked to a leading [S]), the rest are
   the explicit arguments.  A trailing comma leaves
   a blank final part, dropped here; a string-
   literal argument keeps its [S] placeholder, so
   it is never mistaken for that blank. *)
let invocation_parts occurrence =
  let s = mask_placeholders occurrence.text in
  let n = String.length s in
  let open_paren =
    let rec go i =
      if i >= n then -1 else if s.[i] = '(' then i else go (i + 1)
    in
    go 0
  in
  if open_paren < 0 then []
  else
    let rec go i depth start acc =
      if i >= n then List.rev (String.sub s start (n - start) :: acc)
      else if s.[i] = '(' || s.[i] = '[' || s.[i] = '{' then
        go (i + 1) (depth + 1) start acc
      else if s.[i] = ')' || s.[i] = ']' || s.[i] = '}' then
        if depth = 1 && s.[i] = ')' then
          List.rev (String.sub s start (i - start) :: acc)
        else go (i + 1) (depth - 1) start acc
      else if s.[i] = ',' && depth = 1 then
        go (i + 1) depth (i + 1)
          (String.sub s start (i - start) :: acc)
      else go (i + 1) depth start acc
    in
    let parts = go (open_paren + 1) 1 (open_paren + 1) [] in
    match List.rev parts with
    | last :: rest when trim last = "" && rest <> [] ->
        List.rev rest
    | _ -> parts

(* The format literal's content: raw-string payload
   as written, escaped-string payload with escapes
   kept as written (placeholder braces are never
   escape products in a Rust format literal). *)
let format_literal occurrence =
  let s = occurrence.text in
  let n = String.length s in
  let rec skip i =
    if i < n && (s.[i] = ' ' || s.[i] = '(') then skip (i + 1)
    else i
  in
  let start = skip 7 in
  if start >= n then ""
  else if s.[start] = '"' then
    let rec scan j =
      if j >= n then n
      else if s.[j] = '\\' then scan (j + 2)
      else if s.[j] = '"' then j
      else scan (j + 1)
    in
    let e = scan (start + 1) in
    String.sub s (start + 1) (e - start - 1)
  else
    (* raw string [r#*".."#*], optionally [b]/[c]
       prefixed *)
    let rec find_quote i =
      if i >= n then -1
      else if s.[i] = '"' then i
      else find_quote (i + 1)
    in
    let q = find_quote start in
    if q < 0 then ""
    else
      let hashes = q - start - 1 - (if s.[start] = 'r' then 0 else 1) in
      let hashes = max 0 hashes in
      let rec scan j =
        if j >= n then n
        else if s.[j] = '"' then
          let rec closing m count =
            if count = hashes then Some m
            else if m < n && s.[m] = '#' then
              closing (m + 1) (count + 1)
            else None
          in
          match closing (j + 1) 0 with
          | Some _ -> j
          | None -> scan (j + 1)
        else scan (j + 1)
      in
      let e = scan (q + 1) in
      String.sub s (q + 1) (e - q - 1)

let is_raw_literal occurrence =
  let s = trim occurrence.text in
  starts_with s "format!(r\"" || starts_with s "format!(r#"
  || starts_with s "format!( r\"" || starts_with s "format!( r#"

(* Placeholder bodies inside the literal, [{{] and
   [}}] escapes excluded. *)
let placeholders occurrence =
  let lit = format_literal occurrence in
  let n = String.length lit in
  let rec go i acc =
    if i >= n then List.rev acc
    else if
      i + 1 < n
      && ((lit.[i] = '{' && lit.[i + 1] = '{')
         || (lit.[i] = '}' && lit.[i + 1] = '}'))
    then go (i + 2) acc
    else if lit.[i] = '{' then
      let rec close j =
        if j >= n then -1
        else if lit.[j] = '}' then j
        else close (j + 1)
      in
      let e = close (i + 1) in
      if e < 0 then List.rev acc
      else go (e + 1) (String.sub lit (i + 1) (e - i - 1) :: acc)
    else go (i + 1) acc
  in
  go 0 []

let placeholder_count occurrence =
  List.length (placeholders occurrence)

let placeholder_head body =
  match String.index_opt body ':' with
  | Some i -> String.sub body 0 i
  | None -> body

let is_digits s =
  String.length s > 0
  && (let rec go i =
        i >= String.length s
        || (s.[i] >= '0' && s.[i] <= '9' && go (i + 1))
      in
      go 0)

let count_placeholders_where pred occurrence =
  List.fold_left
    (fun acc body -> if pred body then acc + 1 else acc)
    0 (placeholders occurrence)

let empty_placeholder_count occurrence =
  count_placeholders_where (fun body -> body = "") occurrence

let indexed_placeholder_count occurrence =
  count_placeholders_where
    (fun body -> is_digits (placeholder_head body))
    occurrence

let named_placeholder_count occurrence =
  count_placeholders_where
    (fun body -> is_ident_text (placeholder_head body))
    occurrence

let spec_placeholder_count occurrence =
  count_placeholders_where
    (fun body -> starts_with body ":")
    occurrence

let has_captured_placeholder occurrence =
  named_placeholder_count occurrence > 0

let question_count occurrence =
  let s = mask_literals occurrence.text in
  let rec go i acc =
    if i >= String.length s then acc
    else go (i + 1) (if s.[i] = '?' then acc + 1 else acc)
  in
  go 0 0

(* Nested macro invocations inside the arguments:
   [<path>!] followed by a delimiter, the head
   [format!] itself excluded. *)
let macro_count occurrence =
  let s = mask_literals occurrence.text in
  let n = String.length s in
  let rec go i acc =
    if i >= n then acc
    else if
      s.[i] = '!' && i > 7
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


(* Explicit arguments beyond the literal: this
   family has none; a trailing comma leaves a blank
   final part, already dropped by
   [invocation_parts]. *)
let argument_count occurrence =
  max 0 (List.length (invocation_parts occurrence) - 1)

let capture_kind occurrence =
  if placeholder_count occurrence <= 1 then "single"
  else "multiple"

let count_placeholder_count_agree occurrences =
  List.fold_left
    (fun acc o ->
      if placeholder_count o = o.placeholder_count then acc + 1
      else acc)
    0 occurrences

let count_capture_kind_agree occurrences =
  List.fold_left
    (fun acc o ->
      if capture_kind o = o.capture_kind then acc + 1 else acc)
    0 occurrences

let captured_names occurrence =
  List.map placeholder_head (placeholders occurrence)

(* Placeholders carrying a written format spec
   ([{err:?}], [{value:.4}]); [spec_placeholder_
   count] above counts only the spec-only [{:?}]
   form this family rejects. *)
let spec_bearing_count occurrence =
  count_placeholders_where
    (fun body -> contains body ":")
    occurrence

let valid_contexts =
  [ "call-argument"; "binding-or-assignment"; "field";
    "statement"; "closure-body"; "match-arm";
    "array-element"; "macro-argument"; "comparison";
    "return" ]

(* This family, and only this family: a bare
   production-file [format!(<string literal>)] with
   no explicit argument and at least one named
   captured placeholder, every placeholder named.
   An explicit-argument or test-file invocation, an
   empty / indexed / spec-only placeholder, a
   [format_args!] / [write!] form, a path-qualified
   or brace-delimited form and a form merely
   mentioned in a string are rejected, so a
   forbidden shape can never slip through as a
   defaulted host, approval target or policy
   reason. *)
let is_captured_format occurrence =
  let s = trim occurrence.text in
  (starts_with s "format!(" || starts_with s "format! (")
  && argument_count occurrence = 0
  && (match invocation_parts occurrence with
      | [ first ] -> starts_with (trim first) "S"
      | _ -> false)
  && placeholder_count occurrence >= 1
  && named_placeholder_count occurrence
     = placeholder_count occurrence
  && empty_placeholder_count occurrence = 0
  && indexed_placeholder_count occurrence = 0
  && spec_placeholder_count occurrence = 0
  && placeholder_count occurrence
     = occurrence.placeholder_count
  && capture_kind occurrence = occurrence.capture_kind
  && List.mem occurrence.context valid_contexts
  && not (is_test_source occurrence)

let count_where pred occurrences =
  List.fold_left
    (fun acc o -> if pred o then acc + 1 else acc)
    0 occurrences

let count_capture_kind name occurrences =
  count_where (fun o -> o.capture_kind = name) occurrences

let count_context name occurrences =
  count_where (fun o -> o.context = name) occurrences

let count_reference occurrences =
  count_where (fun o -> o.reference) occurrences

let count_test_source occurrences =
  count_where is_test_source occurrences

let count_single_line occurrences =
  count_where is_single_line occurrences

let count_captured_format occurrences =
  count_where is_captured_format occurrences

let count_raw_literal occurrences =
  count_where is_raw_literal occurrences

let count_placeholder_count count occurrences =
  count_where (fun o -> o.placeholder_count = count) occurrences

let find ~source ~line occurrences =
  List.find_opt
    (fun o -> o.source = source && o.line = line)
    occurrences
