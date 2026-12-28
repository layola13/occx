(* Completeness deepening round 81 (2026-12-26, tools
   line): body-level surface opened in round 30
   (primary-lens total 64,250; rounds 30-80 bodied
   predicate/error/panic/runtime macros, loop
   transfer, async move blocks, the whole [return]
   lens and let families through the conditional
   [Some]-pattern heads of round 80, 38,266
   remaining); this round bodies every explicit-
   argument [format!] invocation, 492 occurrences,
   the first [format!] partition.  Only the
   invocation itself is bodied -- the text runs from
   [format!] to its closing parenthesis, never the
   statement, field or call it feeds, whose inner
   occurrences stay in their own lens remainders.
   The format literal is fixed text chosen by the
   author; every explicit argument evaluates left
   to right, in full, before formatting, and the
   placeholders then read those values (or a
   captured identifier) exactly as written: a
   placeholder with no argument, an argument no
   placeholder reads positionally out of range, or
   a named argument the literal never names is a
   compile error upstream, never a defaulted,
   widened or fabricated value at run time, and a
   fallible [?] argument propagates its error
   before any string exists.  Masked census as in
   round 30 (string/comment/char-literal masked for
   detection, original text kept for verbatim
   excerpts; 636 files, reproducing round 30's
   [let] 21,822, [if let] 1,036, [while let] 56,
   [let mut] 2,851 and [matches!] 703 exactly as
   census checks; [format!] recounts 1,541 against
   the registered 1,539, the same few-over
   registered-figure gap round 42 registered for
   the macro total, so registered figures are kept
   for the lens arithmetic and the 2 are not
   allocated away).  Of the 1,541, 492 carry at
   least one explicit argument and are this round;
   the 1,049 captured-identifier-only / argument-
   free invocations stay in the macro remainder for
   their own round.  Argument counts: one 435, two
   42, three 12, four 3; kinds: positional 491,
   named 1, mixed 0.  Contexts: call-argument 202,
   binding-or-assignment 135, field 57, statement
   45, closure-body 36, match-arm 8, array-element
   7, macro-argument 1, comparison 1; a leading
   [&] / [&mut] reference on 73.  Placeholders in
   the literals: 648 in all (empty [{}] 550,
   named/captured 78, indexed 13, spec-only 7);
   21 literals are raw strings.  Test-file 287,
   production-file 205; 15 of 18 crates carry any:
   rmcp-client 226, core/tools 65, apply-patch 49,
   codex-mcp 41, git-utils 27, shell-command 20,
   code-mode-host 12, code-mode-runtime 12,
   code-mode 11, execpolicy 9, code-mode-protocol
   8, core/unified_exec 6, tools 4, ext/goal 1,
   file-search 1 (file-system,
   file-watcher and exec-server-protocol none).
   309 single-line, spans total 1,228 lines,
   longest 19.  A captured-only [format!("{host}")],
   a [format_args!] / [write!] / [writeln!] form, a
   path-qualified [std::format!], a brace-delimited
   [format!{..}] and a form merely mentioned in a
   string are not this family.  Semantics, as Rust
   defines them.  Sampled production decisions
   match the bodied texts and fail closed: the
   network-approval prompt ([format!("Network
   access to {} requires approval", request.host)]
   in core/src/tools/network_approval.rs) names
   the host actually requesting access, never a
   defaulted one; the policy block ([format!(
   "Network access to \"{}\" is blocked by
   policy.", network_approval_context.host)] in
   core/src/tools/orchestrator.rs) reports the
   blocked host as the policy gate decided it; the
   sandbox retry approval id ([format!(
   "{SANDBOX_RETRY_APPROVAL_PREFIX}{}",
   uuid::Uuid::new_v4())] in
   core/src/tools/approvals.rs) binds the prefix
   to a fresh uuid, so a late reply to the first
   prompt can never authorize the retry; the
   credential-masking warning ([format!("Credential
   masking is unavailable for shell `{}` on
   environment `{environment_id}`. ..",
   prepared.resolved.shell.shell.name())] in
   core/src/tools/runtimes/unified_exec.rs) names
   the shell that will run unmasked instead of
   silently proceeding; the OAuth issuer change
   ([format!("OAuth authorization server issuer
   changed for server {}; authorization required",
   tokens.server_name)] in
   rmcp-client/src/oauth/issuer_binding.rs) fails
   closed to re-authorization for that server.
   This module is the shared semantic core; the
   four sibling registry modules body all 492
   occurrences semantic 1:1 (source, line,
   end_line, argument_count, argument_kind,
   context, reference, invocation text verbatim
   with whitespace outside string literals
   collapsed and comments dropped, since
   collapsing would let a line comment swallow the
   following code):
   codex_core_body_explicit_argument_format_
   semantics.ml (core 71),
   codex_mcp_body_explicit_argument_format_
   semantics.ml (codex-mcp 41),
   codex_rmcp_client_body_explicit_argument_
   format_semantics.ml (rmcp-client 226),
   codex_tools_body_explicit_argument_format_
   semantics.ml (remaining crates 154).
   [argument_count] and [argument_kind] (agreeing
   with every registry field), [format_literal] /
   [placeholder_count] and its empty / indexed /
   named / spec-only splits, [is_explicit_argument_
   format] / [question_count] / [macro_count] /
   [has_display_argument] read the invocation's
   own shape, with string literals (raw strings
   included) masked before any bracket scan so a
   parenthesis or comma inside the literal cannot
   move a boundary.  Host effects stay with the
   caller via [run]'s check callback.  ococ
   overlap: OCaml [Printf] is the nearest surface,
   but it has no Rust captured-identifier,
   named-argument or [Display] placeholder
   semantics to reuse; registered only, no
   replacement.  *)

type explicit_argument_format = {
  source : string;
  line : int;
  end_line : int;
  argument_count : int;
  argument_kind : string;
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

let argument_count occurrence =
  max 0 (List.length (invocation_parts occurrence) - 1)

let count_argument_count_agree occurrences =
  List.fold_left
    (fun acc o ->
      if argument_count o = o.argument_count then acc + 1 else acc)
    0 occurrences

(* A named argument is [<ident> = <expr>] with a
   single [=]; [==] comparison and [=>] are not. *)
let is_named_argument part =
  let s = trim part in
  let n = String.length s in
  let rec ident_end i =
    if i < n && is_ident_char s.[i] then ident_end (i + 1) else i
  in
  let j = ident_end 0 in
  j > 0
  && is_ident_text (String.sub s 0 j)
  && (let k =
        let rec skip i =
          if i < n && s.[i] = ' ' then skip (i + 1) else i
        in
        skip j
      in
      k < n && s.[k] = '='
      && not (k + 1 < n && (s.[k + 1] = '=' || s.[k + 1] = '>')))

let argument_kind occurrence =
  match invocation_parts occurrence with
  | [] | [ _ ] -> "none"
  | _ :: args ->
      let named = List.filter is_named_argument args in
      if named = [] then "positional"
      else if List.length named = List.length args then "named"
      else "mixed"

let count_argument_kind_agree occurrences =
  List.fold_left
    (fun acc o ->
      if argument_kind o = o.argument_kind then acc + 1 else acc)
    0 occurrences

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

let has_display_argument occurrence =
  contains (mask_literals occurrence.text) ".display()"

let valid_contexts =
  [ "call-argument"; "binding-or-assignment"; "field";
    "statement"; "closure-body"; "match-arm";
    "array-element"; "macro-argument"; "comparison";
    "return" ]

(* This family, and only this family: a bare
   [format!(<string literal>, <arg>, ..)] with at
   least one explicit argument.  A captured-only
   invocation, [format_args!] / [write!], a
   path-qualified or brace-delimited form and a
   form merely mentioned in a string are rejected,
   so a forbidden shape can never slip through as
   a defaulted host, approval id or policy reason. *)
let is_explicit_argument_format occurrence =
  let s = trim occurrence.text in
  (starts_with s "format!(" || starts_with s "format! (")
  && argument_count occurrence >= 1
  && (match invocation_parts occurrence with
      | first :: _ -> starts_with (trim first) "S"
      | [] -> false)
  && argument_kind occurrence = occurrence.argument_kind
  && argument_count occurrence = occurrence.argument_count
  && List.mem occurrence.context valid_contexts

let count_where pred occurrences =
  List.fold_left
    (fun acc o -> if pred o then acc + 1 else acc)
    0 occurrences

let count_argument_kind name occurrences =
  count_where (fun o -> o.argument_kind = name) occurrences

let count_context name occurrences =
  count_where (fun o -> o.context = name) occurrences

let count_reference occurrences =
  count_where (fun o -> o.reference) occurrences

let count_test_source occurrences =
  count_where is_test_source occurrences

let count_single_line occurrences =
  count_where is_single_line occurrences

let count_explicit_argument_format occurrences =
  count_where is_explicit_argument_format occurrences

let count_captured_placeholder occurrences =
  count_where has_captured_placeholder occurrences

let count_display_argument occurrences =
  count_where has_display_argument occurrences

let count_raw_literal occurrences =
  count_where is_raw_literal occurrences

let count_argument_count count occurrences =
  count_where (fun o -> o.argument_count = count) occurrences

let find ~source ~line occurrences =
  List.find_opt
    (fun o -> o.source = source && o.line = line)
    occurrences
