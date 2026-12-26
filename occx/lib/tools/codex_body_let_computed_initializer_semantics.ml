(* Completeness deepening round 82 (2026-12-26, tools
   line): body-level surface opened in round 30
   (primary-lens total 64,250; rounds 30-81 bodied
   predicate/error/panic/runtime macros, loop
   transfer, async move blocks, the whole [return]
   lens, let families through the conditional
   [Some]-pattern heads of round 80 and the
   explicit-argument [format!] invocations of
   round 81, 37,774 remaining); this round bodies
   the next let family, the remaining statement
   let bindings whose initializer head is computed
   rather than a place, call, literal or struct:
   a closure ([let f = |x| ..;], [move] / [async]
   forms included), a top-level operator
   expression ([let ok = a && b;], [==], [+],
   [||], [/], [-], [!=], [>], [*], [<<], [|],
   [%], [<=]) or a macro invocation
   ([let ok = matches!(..);], [tokio::select!],
   [tokio::join!], [std::pin::pin!], the
   [tracing] span macros, [anyhow!], [cfg!],
   negated [!matches!] included), 510 occurrences.
   Only the statement is bodied -- the text runs
   from [let] to its closing [;], never the code
   that later reads the binding, whose inner
   occurrences stay in their own lens remainders
   in the old caliber.  The initializer evaluates
   first, in full, and the pattern binds only
   after it completes: a closure captures its
   environment without running its body, so no
   approval, grant or error mapping inside it can
   fire at binding time; [&&] / [||] short-circuit,
   so a false network-approval or discovery gate
   never evaluates the right-hand side that would
   widen it; a comparison binds exactly the
   boolean the operands decide, never a defaulted
   [true]; a macro initializer expands to exactly
   its written arms, so a [select!] cancellation
   arm binds the cancellation error, never the
   tool output, and a fallible [?] inside any of
   these propagates its error before any name
   exists.  Masked census as in round 30
   (string/comment/char-literal masked for
   detection, original text kept for verbatim
   excerpts; 636 files, reproducing round 30's
   [let] 21,822, [if let] 1,036, [while let] 56
   and [let mut] 2,851 exactly as census checks).
   Of the 21,822 lets, 20,709 were bodied by the
   earlier let families (22 source lines bodied
   twice in the early rounds, registered since
   round 71); the uncovered heads are 1,084 on
   lines no earlier let registry covers plus 51
   conditional heads sharing a line with an
   earlier statement span, which rounds 79-80
   expressly did not re-body and which stay
   registered, not deducted twice.  The uncovered
   statement heads are 727: this family 510
   (closure 166, operator 216, macro 128), and
   217 left for their own rounds (plain/other
   initializer 66, [None] literal 46, async block
   30, reference 18, unsafe block 15, no-[=] macro
   argument or declaration 13, cast-only 11, loop
   10, parenthesized 8); the uncovered conditional
   heads are 357 ([Err]/[Ok]/nested-[Some]/path/
   tuple/slice patterns), left likewise.  A
   conditional [if let] / [while let] / let-chain
   head, a plain call or place initializer, an
   async-block, loop, reference, cast-only,
   parenthesized or [None] initializer, a
   declaration with no initializer and a form
   merely mentioned in a string are not this
   family.  Operator leaves: [&&] 69, [==] 52,
   [+] 29, [||] 21, [/] 13, [-] 12, [!=] 8,
   [>] 4, [*] 3, [<<] 2, [|] 1, [%] 1, [<=] 1;
   macro leaves: [matches] 44 (2 negated),
   [select] 36, [join] 20, [pin] 17,
   [info_span] 6, [anyhow] 2, [enabled] 1,
   [trace_span] 1, [cfg] 1; closures: plain 158,
   [async] 4, [move] 3, [async move] 1, parameter
   counts zero 36, one 87, two 28, three 13,
   four 1, five 1.  Patterns: ident 474,
   tuple 21, [mut] ident 15.  Test-file 183,
   production-file 327; 16 of 18 crates carry
   any: core/tools 143, rmcp-client 108,
   codex-mcp 99, code-mode-runtime 37,
   core/unified_exec 23, git-utils 17,
   shell-command 17, code-mode-host 15,
   code-mode-protocol 11, code-mode 10,
   ext/goal 10, file-search 10,
   exec-server-protocol 3, file-watcher 3,
   apply-patch 2, tools 2 (execpolicy and
   file-system none).  176 single-line, spans
   total 3,165 lines, longest 53.  Semantics, as
   Rust defines them.  Sampled production
   decisions match the bodied texts and fail
   closed: the network-approval test
   ([matches!(action, ApprovalAction::
   NetworkAccess { .. })] in
   core/src/tools/approvals.rs) binds [true] only
   for a network-access action, never for a
   command approval; the cell phase gate
   ([matches!( *self.phase.lock().., CellPhase::
   Running | CellPhase::Completed { .. })] in
   code-mode-runtime/src/cell_actor/types.rs)
   accepts work only in a running or completed
   phase; the Codex-apps server test
   ([server_name == CODEX_APPS_MCP_SERVER_NAME]
   in codex-mcp/src/rmcp_client.rs) is exact
   equality, never a prefix or default; the
   re-offer gate ([is_discovery_request &&
   handshake.modern_version_offered] in
   rmcp-client/src/http_client_adapter.rs)
   short-circuits closed when the request is not
   a discovery request; the optional-discovery
   gate ([first_page && ..is_some_and(..)] in
   rmcp-client/src/rmcp_client.rs) binds [false]
   on any later page without probing the peer;
   the delegate [tokio::select!] in
   code-mode-host/src/grpc/delegate.rs binds the
   cancellation error when cancellation wins,
   never a fabricated tool output; the
   change-directory error closure in
   apply-patch/src/invocation.rs only builds its
   [IoError] when later called with the actual
   source error.  This module is the shared
   semantic core; the four sibling registry
   modules body all 510 occurrences semantic 1:1
   (source, line, end_line, initializer_kind,
   head_leaf, pattern_kind, statement text
   verbatim with whitespace outside string
   literals collapsed and comments dropped, since
   collapsing would let a line comment swallow
   the following code):
   codex_core_body_let_computed_initializer_
   semantics.ml (core 166),
   codex_mcp_body_let_computed_initializer_
   semantics.ml (codex-mcp 99),
   codex_rmcp_client_body_let_computed_
   initializer_semantics.ml (rmcp-client 108),
   codex_tools_body_let_computed_initializer_
   semantics.ml (remaining crates 137).
   [initializer_kind] / [head_leaf] /
   [pattern_kind] (agreeing with every registry
   field), [pattern_text] / [initializer_text] /
   [binding_name] / [is_mutable] /
   [is_computed_initializer_let] /
   [question_count] / [await_count] /
   [macro_count] read the statement's own shape,
   with string literals (raw strings included)
   masked before any bracket or operator scan so
   an operator or bracket inside a string cannot
   move a boundary, turbofish [::<..>] skipped
   so its angle brackets are never read as
   comparison operators, and a cast [as &dyn]
   reference never read as a bitwise [&].  Host
   effects stay with the caller via [run]'s check
   callback.  ococ overlap: OCaml [let] with a
   [fun] or operator initializer is the nearest
   surface, but it has no Rust capture, [move] /
   [async] closure, short-circuit borrow or
   macro-expansion ([select!] / [matches!])
   semantics to reuse; registered only, no
   replacement.  *)

type computed_initializer_let = {
  source : string;
  line : int;
  end_line : int;
  initializer_kind : string;
  head_leaf : string;
  pattern_kind : string;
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
   a bracket, operator or [?] inside a string cannot
   move a boundary scan.  Raw strings ([r#".."#],
   [br#".."#], and the hashless [r".."] form) are
   masked whole and char literals of the ['x'] form
   are masked whole; lifetimes are not. *)
let mask_literals s =
  let n = String.length s in
  let out = Bytes.of_string s in
  let blank i j =
    for k = i to min j (n - 1) do
      if Bytes.get out k <> '\n' then Bytes.set out k ' '
    done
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

(* The top-level [=] separating pattern from
   initializer in masked text, or [-1]: [==] and
   [=>] are not it, and an [=] inside brackets is
   a default or arm, never the binding. *)
let binding_eq masked =
  let n = String.length masked in
  let rec go i depth =
    if i >= n then -1
    else if masked.[i] = '(' || masked.[i] = '[' || masked.[i] = '{'
    then go (i + 1) (depth + 1)
    else if masked.[i] = ')' || masked.[i] = ']' || masked.[i] = '}'
    then if depth = 0 then -1 else go (i + 1) (depth - 1)
    else if
      depth = 0 && masked.[i] = '='
      && not (i + 1 < n && (masked.[i + 1] = '=' || masked.[i + 1] = '>'))
    then i
    else if depth = 0 && masked.[i] = ';' then -1
    else go (i + 1) depth
  in
  go 0 0

let pattern_text occurrence =
  let masked = mask_literals occurrence.text in
  let eq = binding_eq masked in
  if eq < 0 then ""
  else
    let head = trim (String.sub masked 0 eq) in
    if starts_with head "let " then
      trim (String.sub head 4 (String.length head - 4))
    else head

let initializer_text occurrence =
  let masked = mask_literals occurrence.text in
  let eq = binding_eq masked in
  if eq < 0 then ""
  else
    let rest =
      String.sub masked (eq + 1) (String.length masked - eq - 1)
    in
    let rest = trim rest in
    if ends_with rest ";" then
      trim (String.sub rest 0 (String.length rest - 1))
    else rest

let pattern_kind occurrence =
  let pattern = pattern_text occurrence in
  if starts_with pattern "(" then "tuple"
  else if starts_with pattern "mut " then "mut-ident"
  else if is_ident_text pattern then "ident"
  else "other"

let is_mutable occurrence = pattern_kind occurrence = "mut-ident"

(* The first bound name: the ident itself, the
   [mut] ident, or the first ident of a tuple
   pattern. *)
let binding_name occurrence =
  let pattern = pattern_text occurrence in
  let n = String.length pattern in
  let rec go i =
    if i >= n then ""
    else if is_ident_char pattern.[i] && not (pattern.[i] >= '0' && pattern.[i] <= '9')
    then
      let rec stop j =
        if j < n && is_ident_char pattern.[j] then stop (j + 1) else j
      in
      let word = String.sub pattern i (stop i - i) in
      if word = "mut" then go (stop i) else word
    else go (i + 1)
  in
  go 0

let operators =
  [ "&&"; "||"; "=="; "!="; "<="; ">="; "<<"; ">>"; "..="; "..";
    "+"; "-"; "*"; "/"; "%"; "<"; ">"; "&"; "|"; "^" ]

(* The first top-level binary operator of a masked
   initializer, or [None].  Turbofish [::<..>] is
   skipped whole, [->] / [=>] / [::] are not
   operators, a leading or post-operator sign is
   unary, and the [&] of a cast [as &dyn] is a
   reference in the type, never a bitwise [and]. *)
let first_top_operator init =
  let n = String.length init in
  let prev_nonspace i =
    let rec go j =
      if j < 0 then None
      else if init.[j] = ' ' then go (j - 1)
      else Some (j, init.[j])
    in
    go (i - 1)
  in
  let turbofish_end i =
    let rec go j depth =
      if j >= n then n
      else if init.[j] = '<' then go (j + 1) (depth + 1)
      else if init.[j] = '>' then
        if depth <= 1 then j + 1 else go (j + 1) (depth - 1)
      else go (j + 1) depth
    in
    go i 0
  in
  let rec go i depth =
    if i >= n then None
    else if init.[i] = '(' || init.[i] = '[' || init.[i] = '{' then
      go (i + 1) (depth + 1)
    else if init.[i] = ')' || init.[i] = ']' || init.[i] = '}' then
      go (i + 1) (depth - 1)
    else if depth <> 0 then go (i + 1) depth
    else if starts_with (String.sub init i (min 3 (n - i))) "::<" then
      go (turbofish_end (i + 2)) depth
    else if
      i + 1 < n
      && ((init.[i] = '-' && init.[i + 1] = '>')
         || (init.[i] = '=' && init.[i + 1] = '>')
         || (init.[i] = ':' && init.[i + 1] = ':'))
    then go (i + 2) depth
    else
      match
        List.find_opt
          (fun op ->
            i + String.length op <= n
            && String.sub init i (String.length op) = op)
          operators
      with
      | None -> go (i + 1) depth
      | Some op -> (
          match prev_nonspace i with
          | None -> go (i + String.length op) depth
          | Some (j, prev) ->
              if
                List.mem prev
                  [ '('; ','; '='; '<'; '>'; '!'; '&'; '|'; '+'; '-';
                    '*'; '/'; '%'; '?'; ':'; ';'; '{'; '[' ]
                || (j >= 2 && String.sub init (j - 2) 3 = " as")
              then go (i + String.length op) depth
              else Some op)
  in
  go 0 0

(* A macro head: an optional [!] then a path
   [ident(::ident)*] then [!] and a delimiter.
   Returns the leaf segment. *)
let macro_head init =
  let s = trim init in
  let s =
    if starts_with s "!" then trim (String.sub s 1 (String.length s - 1))
    else s
  in
  let n = String.length s in
  let rec ident_end i =
    if i < n && is_ident_char s.[i] then ident_end (i + 1) else i
  in
  let rec path_end i last_start =
    let j = ident_end i in
    if j = i then (-1, "")
    else if j + 2 < n && s.[j] = ':' && s.[j + 1] = ':' && is_ident_char s.[j + 2]
    then path_end (j + 2) (j + 2)
    else (j, String.sub s last_start (j - last_start))
  in
  match path_end 0 0 with
  | -1, _ -> None
  | j, leaf ->
      let k =
        let rec skip i =
          if i < n && s.[i] = ' ' then skip (i + 1) else i
        in
        skip j
      in
      if
        k < n && s.[k] = '!'
        && (let m =
              let rec skip i =
                if i < n && s.[i] = ' ' then skip (i + 1) else i
              in
              skip (k + 1)
            in
            m < n && (s.[m] = '(' || s.[m] = '[' || s.[m] = '{'))
      then Some leaf
      else None

let is_closure_head init =
  let s = trim init in
  starts_with s "|"
  || starts_with s "move |"
  || starts_with s "async |"
  || starts_with s "async move |"

(* Head shape wins over what the head contains: a
   closure body or macro arm holding an operator
   is still a closure / macro initializer, and an
   operator expression whose operand is a macro
   ([cfg!(..) && matches!(..)] is the one such
   head) reads as its macro head. *)
let initializer_kind occurrence =
  let init = initializer_text occurrence in
  if is_closure_head init then "closure"
  else if macro_head init <> None then "macro"
  else if first_top_operator init <> None then "operator"
  else "other"

let head_leaf occurrence =
  let init = initializer_text occurrence in
  if is_closure_head init then "closure"
  else
    match macro_head init with
    | Some leaf -> leaf
    | None -> (
        match first_top_operator init with
        | Some op -> op
        | None -> "other")

let question_count occurrence =
  let s = mask_literals occurrence.text in
  let rec go i acc =
    if i >= String.length s then acc
    else go (i + 1) (if s.[i] = '?' then acc + 1 else acc)
  in
  go 0 0

let await_count occurrence =
  let s = mask_literals occurrence.text in
  let n = String.length s in
  let rec go i acc =
    if i + 6 > n then acc
    else if String.sub s i 6 = ".await" then go (i + 6) (acc + 1)
    else go (i + 1) acc
  in
  go 0 0

(* Macro invocations anywhere in the statement:
   [<path>!] followed by a delimiter. *)
let macro_count occurrence =
  let s = mask_literals occurrence.text in
  let n = String.length s in
  let rec go i acc =
    if i >= n then acc
    else if
      s.[i] = '!' && i > 0 && is_ident_char s.[i - 1]
      && (let j =
            let rec skip k =
              if k < n && s.[k] = ' ' then skip (k + 1) else k
            in
            skip (i + 1)
          in
          j < n && (s.[j] = '(' || s.[j] = '[' || s.[j] = '{'))
    then go (i + 1) (acc + 1)
    else go (i + 1) acc
  in
  go 0 0

(* This family, and only this family: a statement
   [let <ident|mut ident|tuple> = <closure |
   operator expression | macro invocation>;].  A
   conditional head, a plain call or place, an
   async-block, loop, reference, cast-only,
   parenthesized or [None] initializer, a
   declaration with no initializer and a form
   merely mentioned in a string are rejected, so
   a forbidden shape can never slip through as a
   defaulted gate, grant or decision. *)
let is_computed_initializer_let occurrence =
  let s = trim occurrence.text in
  starts_with s "let "
  && ends_with s ";"
  && List.mem occurrence.initializer_kind
       [ "closure"; "operator"; "macro" ]
  && initializer_kind occurrence = occurrence.initializer_kind
  && head_leaf occurrence = occurrence.head_leaf
  && List.mem occurrence.pattern_kind
       [ "ident"; "mut-ident"; "tuple" ]
  && pattern_kind occurrence = occurrence.pattern_kind

let count_where pred occurrences =
  List.fold_left
    (fun acc o -> if pred o then acc + 1 else acc)
    0 occurrences

let count_initializer_kind name occurrences =
  count_where (fun o -> o.initializer_kind = name) occurrences

let count_head_leaf name occurrences =
  count_where (fun o -> o.head_leaf = name) occurrences

let count_pattern_kind name occurrences =
  count_where (fun o -> o.pattern_kind = name) occurrences

let count_binding_name name occurrences =
  count_where (fun o -> binding_name o = name) occurrences

let count_test_source occurrences =
  count_where is_test_source occurrences

let count_single_line occurrences =
  count_where is_single_line occurrences

let count_mutable occurrences = count_where is_mutable occurrences

let count_computed_initializer_let occurrences =
  count_where is_computed_initializer_let occurrences

let count_initializer_kind_agree occurrences =
  count_where
    (fun o -> initializer_kind o = o.initializer_kind)
    occurrences

let count_head_leaf_agree occurrences =
  count_where (fun o -> head_leaf o = o.head_leaf) occurrences

let count_pattern_kind_agree occurrences =
  count_where (fun o -> pattern_kind o = o.pattern_kind) occurrences

let find ~source ~line occurrences =
  List.find_opt
    (fun o -> o.source = source && o.line = line)
    occurrences
