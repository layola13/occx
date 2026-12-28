(* Completeness deepening round 84 (2026-12-26, tools
   line): body-level surface opened in round 30
   (primary-lens total 64,250; rounds 30-83 bodied
   predicate/error/panic/runtime macros, loop
   transfer, async move blocks, the whole [return]
   lens, let families through the computed-
   initializer heads of round 82, the explicit-
   argument [format!] invocations of round 81 and
   the production-file captured-identifier-only
   [format!] invocations of round 83, 36,720
   remaining); this round bodies the last
   [format!] partition, every test-file captured-
   identifier-only invocation, 508 occurrences.
   Only the invocation itself is bodied -- the text
   runs from [format!] to its closing parenthesis,
   never the assertion, binding or call it feeds,
   whose inner occurrences stay in their own lens
   remainders.  The format literal is fixed text;
   every placeholder names an in-scope identifier
   and reads exactly that binding, with its
   written format spec: a name that is not in
   scope, an empty [{}] or indexed [{0}]
   placeholder with no explicit argument to read,
   or a spec-only [{:?}] is a compile error
   upstream, never a defaulted expected value,
   policy source, credential header or pipe name
   at run time, and no argument evaluates at all,
   so nothing fallible can be smuggled past the
   literal.  Masked census as in round 30
   (string/comment/char-literal masked for
   detection, original text kept for verbatim
   excerpts; 636 files).  The unqualified
   parenthesized [format!] recount is 1,541,
   reproducing round 81's registered figure
   exactly: the 492 explicit-argument invocations
   bodied in round 81 (reproduced exactly, source
   and line) and 1,049 captured-identifier-only
   invocations, of which 540 production-file were
   bodied in round 83, 508 are test-file (basename
   carries [test], or under [tests/] / [benches/],
   the round 81 test-source definition; this
   round) and one production-file invocation,
   codex-mcp/src/agent_plugin_config.rs:490
   ([format!(r"\\\\{path}")], a hashless raw
   literal), was missed by round 83's recount
   (which registered 1,537 / 1,045 / 505 test) and
   stays registered here as a one-occurrence
   residual in the macro remainder, not silently
   absorbed into this test-file family.  The
   context / reference classifier reproduces round
   83's 540 registry fields exactly.  Placeholder
   counts: one 427, two 59, three 21, four 1; 612
   placeholders in all, every one named, 73 of
   them carrying a format spec ([?] 33, [#] 32,
   [#?] 3, zero-pad 5) across 61 invocations; 34
   raw-string literals, 4 of them hashless.
   Contexts: call-argument 196,
   binding-or-assignment 82, macro-argument 79,
   field 67, array-element 60, statement 11,
   closure-body 9, comparison 4; a leading [&] /
   [&mut] reference on 81.  16 of 18 crates carry
   any: rmcp-client 178, core/tools 88,
   shell-command 79, codex-mcp 29, code-mode-host
   28, code-mode-runtime 22, apply-patch 16,
   execpolicy 12, tools 12, code-mode-protocol
   11, git-utils 10, ext/goal 7, file-search 5,
   code-mode 4, exec-server-protocol 4,
   core/unified_exec 3 (file-system and
   file-watcher none).  428 single-line, spans
   total 748 lines, longest 12.  A production-file
   invocation, an explicit-argument invocation, a
   [format_args!] / [write!] form, a path-
   qualified [std::format!], a brace-delimited
   [format!{..}], a non-literal first argument and
   a form merely mentioned in a string are not
   this family.  Semantics, as Rust defines them.
   Sampled test decisions match the bodied texts
   and fail closed: the execpolicy forbidden-rule
   source ([format!(r#"prefix_rule(pattern=
   ["{path}", ["push", "send-pack"]],
   canonical_matching={insensitive},
   decision="forbidden")"#)] in execpolicy/tests/
   basic.rs) builds the policy under test from the
   actual path and sensitivity bindings, never a
   defaulted allow; the Windows parent-socket
   pipe names in rmcp-client/src/
   parent_socket_windows_tests.rs name the actual
   [{id}] in hashless raw literals; the
   WWW-Authenticate challenge in rmcp-client/src/
   www_authenticate_tests.rs carries the actual
   [{pointer}] in its Bearer header; the shell
   snapshot script in shell-command/src/
   shell_snapshot_tests.rs keeps
   [readonly CODEX_THREAD_ID] ahead of the actual
   [{script}]; the apply-patch CLI patch text in
   apply-patch/tests/suite/cli.rs names the actual
   [{file}] being added.  This module is the
   shared semantic core; the four sibling registry
   modules body all 508 occurrences semantic 1:1
   (source, line, end_line, placeholder_count,
   capture_kind, context, reference, invocation
   text verbatim with whitespace outside string
   literals collapsed and comments dropped, since
   collapsing would let a line comment swallow the
   following code):
   codex_core_body_test_captured_format_
   semantics.ml (core 91),
   codex_mcp_body_test_captured_format_
   semantics.ml (codex-mcp 29),
   codex_rmcp_client_body_test_captured_format_
   semantics.ml (rmcp-client 178),
   codex_tools_body_test_captured_format_
   semantics.ml (remaining crates 210).
   [placeholder_count] and [capture_kind]
   (agreeing with every registry field),
   [captured_names] / [format_literal] / the empty
   / indexed / named / spec-only placeholder
   splits, [is_test_captured_format] /
   [question_count] / [macro_count] read the
   invocation's own shape, with string literals
   (raw strings included) masked before any
   bracket scan so a parenthesis or comma inside
   the literal cannot move a boundary.  Host
   effects stay with the caller via [run]'s check
   callback.  ococ overlap: OCaml [Printf] is the
   nearest surface, but it has no Rust captured-
   identifier or [Display] placeholder semantics
   to reuse; registered only, no replacement.  *)

type test_captured_format = {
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
  [ "call-argument"; "binding-or-assignment";
    "macro-argument"; "field"; "array-element";
    "statement"; "closure-body"; "comparison" ]

(* This family, and only this family: a bare
   test-file [format!(<string literal>)] with no
   explicit argument and at least one named
   captured placeholder, every placeholder named.
   A production-file or explicit-argument
   invocation, an empty / indexed / spec-only
   placeholder, a [format_args!] / [write!] form,
   a path-qualified or brace-delimited form and a
   form merely mentioned in a string are rejected,
   so a forbidden shape can never slip through as
   a defaulted expected value, policy source,
   credential header or pipe name: a placeholder
   naming nothing in scope never formats at all,
   and a test expectation built from the wrong
   binding fails to compile rather than passing
   vacuously. *)
let is_test_captured_format occurrence =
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
  && is_test_source occurrence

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

let count_test_captured_format occurrences =
  count_where is_test_captured_format occurrences

let count_raw_literal occurrences =
  count_where is_raw_literal occurrences

let count_placeholder_count count occurrences =
  count_where (fun o -> o.placeholder_count = count) occurrences

let find ~source ~line occurrences =
  List.find_opt
    (fun o -> o.source = source && o.line = line)
    occurrences
