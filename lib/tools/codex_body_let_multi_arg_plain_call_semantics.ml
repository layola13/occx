(* Completeness deepening round 71 (2026-12-26, tools
   line): body-level surface opened in round 30
   (primary-lens total 64,250; rounds 30-70 bodied
   predicate/error/panic/runtime macros, loop
   transfer, async move blocks, the whole [return]
   lens and let families through the argument-
   carrying chained-receiver method-call bindings of
   round 70, 42,949 remaining); this round bodies the
   next coherent family at the registered round size,
   the remaining multi-argument plain-identifier call
   let bindings [let x = callee(<args>);] -- a [let]
   statement binding a plain identifier name (no
   [mut], no tuple, no type ascription) to one call
   of a bare-identifier callee carrying at least two
   arguments, 508 occurrences.  The callee place is
   read first, the arguments evaluate left to right,
   then the call runs; the returned value binds only
   after the call completes, so a wrapped shell
   command, a normalized tool list or a tool mode
   cannot be observed half-bound, and an absent
   snapshot, prefix flag or model capability is
   decided inside the callee, never defaulted by the
   binding.  Masked census as in round 30
   (string/comment/char-literal masked for detection,
   original text kept for verbatim excerpts; 636
   files, reproducing round 30's [let] 21,822,
   [if let] 1,036 and [while let] 56 exactly as
   census checks); if-let / while-let / let-chain
   heads excluded from this family as in earlier
   rounds, and a [mut] or tuple pattern, a type
   ascription, a single-argument or zero-argument
   call, a path callee ([Type::new(..)]), a method
   callee ([recv.method(..)]), a macro callee
   ([foo!(..)]), a turbofish callee, a fallible [?]
   tail, an [.await] tail, a let-else form and a
   top-level operator expression around the call are
   not this family.  The shape occurs 517 times as a
   statement binding; 9 were already bodied in
   rounds 40-70 under their pattern or combinator
   partitions, so this round bodies the remaining
   508 and no occurrence is deducted twice (checked
   by source and line against every earlier
   registry; a recount also found 22 occurrences
   bodied twice across the earliest let rounds,
   registered here without changing the lens
   arithmetic, as with the macro assert caveat).
   Patterns: plain identifier 508 throughout.  Bound
   names led by [invocation] 41, [rewritten] 37,
   [result] 18, [create_tool] 17, [tool] 14; callees
   led by [invocation] 35,
   [maybe_wrap_shell_lc_with_snapshot] 31,
   [tool_by_name] 20,
   [normalize_tools_for_model_with_prefix] 14,
   [rewrite_snapshot_credentials] 11.  Argument
   counts: 2 in 221, 3 in 119, 4 in 106, 5 in 19,
   6 in 41, 7 in 1, 11 in 1.  Test-file 327,
   production-file 181; 16 of the 18 crates carry
   any: core/tools 212, codex-mcp 105, rmcp-client
   62, ext/goal 32, shell-command 27,
   code-mode-runtime 18, tools 11, code-mode 10,
   git-utils 9, core/unified_exec 8,
   code-mode-protocol 7, code-mode-host 2,
   file-search 2, apply-patch 1, execpolicy 1,
   file-system 1 (file-watcher and
   exec-server-protocol none).  Contexts: after [;]
   391, block head after [{] 95, after [}] 22.
   Terminator [;] throughout; 238 single-line, spans
   total 2,181 lines, longest 40.  Semantics, as
   Rust defines them.  A bare-identifier callee is a
   function item, a closure variable or a constructor
   in scope; argument evaluation order is left to
   right as written, each argument fully evaluated
   (including any lock, registry or policy state it
   reads) before the next, and nothing binds on a
   panic or divergence in any argument or in the
   call itself.  Sampled production decisions match
   the bodied texts and fail closed: the unified-exec
   runtime ([let wrapped =
   maybe_wrap_shell_lc_with_snapshot(&command, shell,
   shell_snapshot_location.as_ref(), ..)] in
   runtimes/unified_exec.rs) binds the unwrapped
   command when there is no snapshot or it does not
   exist, so no snapshot environment is synthesized;
   the tool catalog ([let tools =
   normalize_tools_for_model_with_prefix(tools,
   self.prefix_mcp_tool_names,
   &self.non_prefixed_mcp_tool_servers, exposure)] in
   connection_manager/tool_catalog.rs) prefixes MCP
   tool names only under the explicit flag and the
   non-prefixed server list, never by default; the
   spec plan ([let mode = effective_tool_mode(
   turn_context, model_info)] in spec_plan.rs)
   derives the tool mode from the turn and model
   together, so neither alone grants a mode; no
   production deviation found this round.  This
   module is the shared semantic core; the four
   sibling registry modules body all 508 occurrences
   semantic 1:1 (source, line, end_line,
   pattern_kind, context, terminator, binding text
   verbatim with whitespace outside string literals
   collapsed and comments dropped, since collapsing
   would let a line comment swallow the following
   code): codex_core_body_let_multi_arg_plain_call_
   semantics.ml (core 220),
   codex_mcp_body_let_multi_arg_plain_call_
   semantics.ml (codex-mcp 105),
   codex_rmcp_client_body_let_multi_arg_plain_call_
   semantics.ml (rmcp-client 62),
   codex_tools_body_let_multi_arg_plain_call_
   semantics.ml (remaining crates 121).  [pattern] /
   [binding_name] / [initializer_text] split the text
   at the binding [=], [pattern_kind] (agreeing with
   every registry field) classifies the pattern,
   [callee_name] / [argument_count] /
   [is_multi_arg_plain_call] / [question_count] /
   [await_count] / [has_closure_argument] read the
   binding's own shape, with string literals (raw
   strings included) masked before any bracket scan
   so a parenthesis or [?] inside a string cannot
   move the tail boundary.  Host effects stay with
   the caller via [run]'s check callback.  ococ
   overlap: OCaml plain function application is
   juxtaposition ([callee arg1 arg2]) with labelled
   and optional arguments, and there is no
   parenthesised comma argument list surface to
   reuse; registered only, no replacement. *)

type multi_arg_plain_call_let = {
  source : string;
  line : int;
  end_line : int;
  pattern_kind : string;
  context : string;
  terminator : string;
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
   a bracket or [?] inside a string argument cannot move
   a boundary scan.  Raw strings ([r#".."#, [br#".."#])
   are masked whole -- their JSON payloads carry quotes
   and braces that would otherwise split the scan --
   and char literals of the ['x'] form are masked
   whole, lifetimes are not. *)
let mask_literals s =
  let n = String.length s in
  let out = Bytes.of_string s in
  let blank i j =
    for k = i to min j (n - 1) do
      if Bytes.get out k <> '\n' then Bytes.set out k ' '
    done
  in
  let raw_string_end i =
    let start = if s.[i] = 'b' then i + 1 else i in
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
      (s.[i] = 'r' || (s.[i] = 'b' && i + 1 < n && s.[i + 1] = 'r'))
      && (i = 0 || not (is_ident_char s.[i - 1]))
      && raw_string_end i > i
    then (
      let j = raw_string_end i in
      blank i (j - 1);
      go j)
    else if
      s.[i] = '"'
      || (s.[i] = 'b' && i + 1 < n && s.[i + 1] = '"'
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

(* Position of the binding [=]: the first [=] at
   bracket depth zero in the masked text that is not
   part of [==] / [=>] and does not follow [!] / [<]
   / [>]. *)
let binding_eq occurrence =
  let s = mask_literals occurrence.text in
  let n = String.length s in
  let rec go i depth =
    if i >= n then None
    else if s.[i] = '(' || s.[i] = '[' || s.[i] = '{' then
      go (i + 1) (depth + 1)
    else if s.[i] = ')' || s.[i] = ']' || s.[i] = '}' then
      go (i + 1) (depth - 1)
    else if
      s.[i] = '=' && depth = 0 && i > 3
      && not (i + 1 < n && (s.[i + 1] = '=' || s.[i + 1] = '>'))
      && not
           (s.[i - 1] = '=' || s.[i - 1] = '!' || s.[i - 1] = '<'
           || s.[i - 1] = '>')
    then Some i
    else go (i + 1) depth
  in
  go 0 0

(* The pattern between [let] and the binding [=]. *)
let pattern occurrence =
  match binding_eq occurrence with
  | Some eq -> trim (String.sub occurrence.text 3 (eq - 3))
  | None -> ""

(* The bound name: the plain or [mut] identifier
   itself; empty for a tuple pattern. *)
let binding_name occurrence =
  let p = pattern occurrence in
  if is_ident_text p then p
  else if starts_with p "mut " then
    let rest = trim (String.sub p 4 (String.length p - 4)) in
    if is_ident_text rest then rest else ""
  else ""

let is_mutable occurrence = starts_with (pattern occurrence) "mut "

(* The pattern kind, derived as the census classified
   it; the registry [pattern_kind] field carries the
   same value. *)
let pattern_kind occurrence =
  let p = pattern occurrence in
  if starts_with p "(" then "tuple"
  else if is_mutable occurrence && binding_name occurrence <> ""
  then "mut-ident"
  else if is_ident_text p then "ident"
  else if contains p "{" then "struct"
  else if contains p "(" then "ctor"
  else "other"

(* The initializer between [=] and the final [;]. *)
let initializer_text occurrence =
  match binding_eq occurrence with
  | Some eq ->
      let len = String.length occurrence.text in
      let stop =
        if len > eq + 1 && occurrence.text.[len - 1] = ';'
        then len - 1
        else len
      in
      trim (String.sub occurrence.text (eq + 1) (stop - eq - 1))
  | None -> ""

(* Position of the [(] matching the final [)] of a
   masked text, or -1 when it does not end in a
   call. *)
let matching_open masked =
  let n = String.length masked in
  if n = 0 || masked.[n - 1] <> ')' then -1
  else
    let rec go i depth =
      if i < 0 then -1
      else if masked.[i] = ')' then go (i - 1) (depth + 1)
      else if masked.[i] = '(' then
        if depth = 1 then i else go (i - 1) (depth - 1)
      else go (i - 1) depth
    in
    go (n - 1) 0

let tail_call_open occurrence =
  matching_open (mask_literals (initializer_text occurrence))

(* The callee text before the tail call's [(],
   trimmed: a bare identifier in this family
   ([invocation] 35, [maybe_wrap_shell_lc_with_
   snapshot] 31, [tool_by_name] 20); empty when the
   initializer does not end in a call. *)
let callee_name occurrence =
  let core = initializer_text occurrence in
  let open_pos = tail_call_open occurrence in
  if open_pos < 0 then "" else trim (String.sub core 0 open_pos)

(* How many arguments the tail call carries: top-level
   commas in the masked argument text, a trailing
   comma not counting as another argument, and a
   string-literal argument counting even though it
   masks to blanks.  [-1] when the initializer does
   not end in a call. *)
let argument_count occurrence =
  let core = initializer_text occurrence in
  let open_pos = tail_call_open occurrence in
  if open_pos < 0 then -1
  else
    let args =
      trim
        (String.sub core (open_pos + 1)
           (String.length core - open_pos - 2))
    in
    if args = "" then 0
    else
      let masked = mask_literals args in
      let rec go i depth count =
        if i >= String.length masked then count
        else if masked.[i] = '(' || masked.[i] = '['
                || masked.[i] = '{'
        then go (i + 1) (depth + 1) count
        else if masked.[i] = ')' || masked.[i] = ']'
                || masked.[i] = '}'
        then go (i + 1) (depth - 1) count
        else if masked.[i] = ',' && depth = 0 then
          go (i + 1) depth (count + 1)
        else go (i + 1) depth count
      in
      let commas = go 0 0 0 in
      if ends_with args "," then commas else commas + 1

(* A top-level operator, fallible step, suspension or
   keyword form anywhere in the masked initializer,
   outside every bracket and outside a turbofish
   [::<..>] group: the chain must be the whole
   initializer, not one operand of a larger expression
   ([a && b.c().d(x)], [!b.c().d(x)], [b.c()?.d(x)]
   and [b.c().await.d(x)] are not this family). *)
let has_top_level_operator occurrence =
  let s = mask_literals (initializer_text occurrence) in
  let n = String.length s in
  let word_at i word =
    let m = String.length word in
    i + m <= n
    && String.sub s i m = word
    && (i = 0
       || not
            (is_ident_char s.[i - 1] || s.[i - 1] = '.'))
    && (i + m >= n || not (is_ident_char s.[i + m]))
  in
  let rec skip_turbofish i depth =
    if i >= n then i
    else if s.[i] = '<' then skip_turbofish (i + 1) (depth + 1)
    else if s.[i] = '>' then
      if depth = 1 then i + 1
      else skip_turbofish (i + 1) (depth - 1)
    else skip_turbofish (i + 1) depth
  in
  let rec go i depth =
    if i >= n then false
    else if s.[i] = '(' || s.[i] = '[' || s.[i] = '{' then
      go (i + 1) (depth + 1)
    else if s.[i] = ')' || s.[i] = ']' || s.[i] = '}' then
      go (i + 1) (depth - 1)
    else if depth <> 0 then go (i + 1) depth
    else if i + 2 < n && String.sub s i 3 = "::<" then
      go (skip_turbofish (i + 2) 0) depth
    else if i + 1 < n && String.sub s i 2 = "::" then
      go (i + 2) depth
    else if i + 6 <= n && String.sub s i 6 = ".await" then true
    else if
      List.mem s.[i]
        [ '+'; '-'; '*'; '/'; '%'; '<'; '>'; '&'; '|'; '^'; '!';
          '?'; ':' ]
    then true
    else if
      word_at i "as" || word_at i "if" || word_at i "match"
      || word_at i "move" || word_at i "async"
      || word_at i "return" || word_at i "await"
    then true
    else go (i + 1) depth
  in
  go 0 0

(* This family: a [let] statement with a plain
   identifier pattern whose initializer is exactly
   one call of a bare-identifier callee carrying at
   least two arguments, closed by [;].  A [mut] or
   tuple pattern, a type ascription, a
   single-argument or zero-argument call, a path
   callee, a method callee, a macro callee, a
   turbofish callee, a fallible [?] tail, an
   [.await] tail, a let-else form, a top-level
   operator around the call and a string merely
   mentioning a plain call are all rejected. *)
let is_multi_arg_plain_call occurrence =
  starts_with occurrence.text "let "
  && ends_with occurrence.text ";"
  && pattern_kind occurrence = "ident"
  && is_ident_text (callee_name occurrence)
  && argument_count occurrence >= 2
  && not (has_top_level_operator occurrence)

(* How many [?] steps the whole binding carries (2
   across the family, all nested inside closure or
   block arguments; the chain itself admits no
   propagation step).  Counted on the masked text so
   a string mentioning [?] does not count. *)
let question_count occurrence =
  let s = mask_literals occurrence.text in
  let rec go i count =
    if i >= String.length s then count
    else if s.[i] = '?' then go (i + 1) (count + 1)
    else go (i + 1) count
  in
  go 0 0

(* How many [.await] suspensions the whole binding
   carries (7 across the family, all nested inside
   closure or block arguments; the chain itself never
   suspends, which is what separates this family from
   the await families). *)
let await_count occurrence =
  let s = mask_literals occurrence.text in
  let rec go i count =
    if i + 6 > String.length s then count
    else if String.sub s i 6 = ".await" then go (i + 6) (count + 1)
    else go (i + 1) count
  in
  go 0 0

(* A closure or [async move] block passed anywhere in
   the binding (24 across the family: a closure
   argument is a decision the callee may or may
   not invoke, never one already taken). *)
let has_closure_argument occurrence =
  let masked = mask_literals occurrence.text in
  contains masked "async move" || contains masked "|"

let count_where pred occurrences =
  List.length (List.filter pred occurrences)

let count_pattern_kind name occurrences =
  count_where (fun o -> o.pattern_kind = name) occurrences

let count_context name occurrences =
  count_where (fun o -> o.context = name) occurrences

let count_terminator name occurrences =
  count_where (fun o -> o.terminator = name) occurrences

let count_binding_name name occurrences =
  count_where (fun o -> binding_name o = name) occurrences

let count_callee_name name occurrences =
  count_where (fun o -> callee_name o = name) occurrences

let count_test_source occurrences =
  count_where is_test_source occurrences

let count_single_line occurrences =
  count_where is_single_line occurrences

let count_mutable occurrences = count_where is_mutable occurrences

let count_multi_arg_plain_call occurrences =
  count_where is_multi_arg_plain_call occurrences

let count_closure_argument occurrences =
  count_where has_closure_argument occurrences

let count_argument_count count occurrences =
  count_where (fun o -> argument_count o = count) occurrences

(* Every registry [pattern_kind] agrees with the kind
   derived from the bodied text. *)
let count_pattern_kind_agree occurrences =
  count_where
    (fun o -> pattern_kind o = o.pattern_kind)
    occurrences

let find ~source ~line occurrences =
  List.find_opt
    (fun o -> o.source = source && o.line = line)
    occurrences
