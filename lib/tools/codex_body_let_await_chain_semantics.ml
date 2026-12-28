(*
   Completeness deepening round 64 (2026-12-26, tools line): body-level
   surface opened in round 30 (primary-lens total 64,250; rounds 30-63
   bodied predicate/error/panic/runtime macros, loop transfer, async
   move blocks, the whole [return] lens and let families through the
   receiver-expression await bindings of round 63, 46,372 remaining);
   this round bodies the next coherent family, the await-chain let
   bindings -- a [let] statement whose initializer has a top-level
   [.await] that is not the tail, so the awaited value is chained
   further before anything binds: [let x = <expr>.await.expect(..);]
   (393), [.await.context(..)?] (41), [.await.err()...] (27),
   [.await.ok()] (12), [.await.unwrap()] (11) and the remaining
   first chain steps ([map_err], [into_inner], [with_context],
   fields and one each of several), each optionally preceded by
   [?] propagations on the await itself ([.await?.<chain>] 30,
   [.await??.<chain>] 7), 517 occurrences in all.  Masked census as
   in round 30 (string/comment/char-literal masked for detection,
   original text kept for verbatim excerpts; 636 files, reproducing
   round 30's [let] 21,822 exactly as a census check); if-let /
   while-let / let-chain heads and let-else forms excluded as in
   earlier rounds, and an [.await] buried inside a closure, an
   [async] block argument or a [match] scrutinee is not this family
   -- the [.await] must sit at bracket depth zero in the initializer
   and be followed by a chain step, which is what separates this
   family from the await-tail bindings of rounds 61-63.  None of
   the 517 was already bodied in rounds 40-63 (checked by source
   and line against every earlier registry), so no occurrence is
   deducted twice.  Patterns: plain identifier 461, [mut]
   identifier 35, tuple 21.  Bound names led by [output] 40,
   [root] 39, [event] 20, [error] 17, [response] 16.  Test-file
   423, production-file 94; 9 of 18 crates carry any: core/tools
   176, rmcp-client 104, code-mode-host 96, codex-mcp 61,
   git-utils 34, file-watcher 19, code-mode-runtime 13,
   core/unified_exec 11, code-mode 2, apply-patch 1.  Contexts:
   after [;] 457, block head after [{] 41, after [}] 19.
   Terminator [;] throughout; 61 end in a fallible [?;] tail, 78
   single-line, spans total 3,157 lines, longest 52.  Semantics, as
   Rust defines them.  The receiver expression is evaluated and
   its future driven to completion first; only then does the chain
   run on the awaited value, in order, inside the binding -- an
   [expect] panics with its message before the name exists, a
   [context(..)?] annotates and propagates the error before the
   name exists, an [ok()] / [err()] folds the result into an
   [Option] the binding then names, and a [?] directly on the
   [.await] propagates before the chain even starts.  Nothing is
   bound until the whole chain yields, so a failed await or chain
   step cannot leave a half-bound name, and the pattern (plain,
   [mut] or tuple) destructures only the chain's final value.
   Sampled production decisions match the bodied texts: the
   network-approval proxy launch ([environment().info().await
   .map_err(..)?.capabilities.network_proxy()] in
   network_approval.rs) fails closed -- a capability query error
   propagates before [network_proxy] binds -- and the apply-patch
   delete path ([read_file_text(.., sandbox).await.ok()] in
   apply-patch lib.rs) folds a read error to [None] and then marks
   the delta inexact, so the error is recorded, not swallowed into
   a false exact delta; no production deviation found this round.
   This module is the shared semantic core; the four sibling
   registry modules body all 517 occurrences semantic 1:1 (source,
   line, end_line, pattern_kind, chain_kind, context, terminator,
   binding text verbatim with whitespace outside string literals
   collapsed and comments dropped, since collapsing would let a
   line comment swallow the following code):
   codex_core_body_let_await_chain_semantics.ml (core 187),
   codex_mcp_body_let_await_chain_semantics.ml (codex-mcp 61),
   codex_rmcp_client_body_let_await_chain_semantics.ml
   (rmcp-client 104), codex_tools_body_let_await_chain_semantics.ml
   (remaining crates 165).  [pattern] / [binding_name] /
   [initializer_text] split the text at the binding [=],
   [pattern_kind] and [chain_kind] (agreeing with every registry
   field) classify the pattern and the first post-await chain step,
   [chain_text] / [try_before_chain_count] / [is_await_chain] /
   [await_count] / [expect_count] / [is_fallible_tail] /
   [has_closure_argument] and the kind predicates read the
   binding's own shape, with string literals masked before any
   bracket scan so a parenthesis or [.await] inside a message
   cannot move the chain boundary.  Host effects stay with the
   caller via [run]'s check callback.  ococ overlap: OCaml
   [let x = f ()] binds a synchronously produced value; there is
   no [.await] suspension point or post-await chain convention;
   registered only, no replacement.
*)


type await_chain_let = {
  source : string;
  line : int;
  end_line : int;
  pattern_kind : string;
  chain_kind : string;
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
   a bracket or [.await] inside a message cannot move
   a boundary scan.  Char literals of the ['x'] form
   are masked whole, lifetimes are not. *)
let mask_literals s =
  let n = String.length s in
  let out = Bytes.of_string s in
  let blank i j =
    for k = i to min j (n - 1) do
      if Bytes.get out k <> '\n' then Bytes.set out k ' '
    done
  in
  let rec go i =
    if i >= n then ()
    else if s.[i] = '"' then (
      let rec scan j =
        if j >= n then n
        else if s.[j] = '\\' then scan (j + 2)
        else if s.[j] = '"' then j + 1
        else scan (j + 1)
      in
      let j = scan (i + 1) in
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

(* Positions of the top-level [.await]s in the masked
   initializer: bracket depth zero only, so an
   [.await] inside a closure, an [async] block
   argument or a nested call does not count. *)
let top_await_positions occurrence =
  let s = mask_literals (initializer_text occurrence) in
  let n = String.length s in
  let rec go i depth acc =
    if i >= n then List.rev acc
    else if s.[i] = '(' || s.[i] = '[' || s.[i] = '{' then
      go (i + 1) (depth + 1) acc
    else if s.[i] = ')' || s.[i] = ']' || s.[i] = '}' then
      go (i + 1) (depth - 1) acc
    else if
      depth = 0 && i + 6 <= n
      && String.sub s i 6 = ".await"
      && not (i + 6 < n && is_ident_char s.[i + 6])
    then go (i + 6) depth (i :: acc)
    else go (i + 1) depth acc
  in
  go 0 0 []

let await_count occurrence =
  List.length (top_await_positions occurrence)

(* The chain after the first top-level [.await]:
   [.expect(..)], [?.context(..)?], [.ok()] and the
   like; empty when there is no top-level [.await],
   and just [?]s when the await is the tail (rounds
   61-63, not this family). *)
let chain_text occurrence =
  let s = initializer_text occurrence in
  match top_await_positions occurrence with
  | [] -> ""
  | pos :: _ ->
      trim (String.sub s (pos + 6) (String.length s - pos - 6))

(* How many [?] propagations sit directly on the
   [.await] before the chain starts (30 single, 7
   double in this family: the error leaves before
   the chain, let alone the name, is reached). *)
let try_before_chain_count occurrence =
  let s = chain_text occurrence in
  let rec go i count =
    if i < String.length s && s.[i] = '?' then go (i + 1) (count + 1)
    else if i < String.length s && s.[i] = ' ' then go (i + 1) count
    else count
  in
  go 0 0

(* The chain with any leading [?]s stripped. *)
let chain_core occurrence =
  let s = chain_text occurrence in
  let rec go i =
    if i < String.length s && (s.[i] = '?' || s.[i] = ' ')
    then go (i + 1)
    else i
  in
  let i = go 0 in
  String.sub s i (String.length s - i)

(* The first chain step, as the census classified it:
   the method leaf ([expect], [context], [err], ...)
   when the step is a call, [field:<name>] when it is
   a bare field access, [other] when there is no
   chain step.  The registry [chain_kind] field
   carries the same value. *)
let chain_kind occurrence =
  let s = mask_literals (chain_core occurrence) in
  let n = String.length s in
  if n < 2 || s.[0] <> '.' then "other"
  else
    let rec leaf_end i =
      if i < n && is_ident_char s.[i] then leaf_end (i + 1) else i
    in
    let e = leaf_end 1 in
    if e = 1 then "other"
    else
      let leaf = String.sub s 1 (e - 1) in
      let rest = trim (String.sub s e (n - e)) in
      if starts_with rest "(" then leaf else "field:" ^ leaf

(* This family: a [let] statement (plain, [mut] or
   tuple pattern) whose initializer has a top-level
   [.await] followed by a chain step.  An await tail
   (rounds 61-63), a synchronous [expect] chain, an
   [.await] buried in a closure argument, a
   [match]-scrutinee [.await] and a let-else form are
   all rejected. *)
let is_await_chain occurrence =
  starts_with occurrence.text "let "
  && (pattern_kind occurrence = "ident"
      || pattern_kind occurrence = "mut-ident"
      || pattern_kind occurrence = "tuple")
  && starts_with (chain_core occurrence) "."
  && chain_kind occurrence <> "other"

let is_expect_chain occurrence = chain_kind occurrence = "expect"
let is_context_chain occurrence = chain_kind occurrence = "context"
let is_err_chain occurrence = chain_kind occurrence = "err"
let is_ok_chain occurrence = chain_kind occurrence = "ok"
let is_unwrap_chain occurrence = chain_kind occurrence = "unwrap"

(* A fallible [?;] tail: the chain's last step can
   still propagate before the name binds (61). *)
let is_fallible_tail occurrence =
  ends_with (initializer_text occurrence) "?"

(* How many [expect] steps the whole binding carries
   (467 across the family: the double-[expect]
   chains unwrap a join/timeout layer and then the
   inner result).  Counted on the masked text so a
   message mentioning [expect] does not count. *)
let expect_count occurrence =
  let s = mask_literals occurrence.text in
  let needle = ".expect(" in
  let n = String.length s and m = String.length needle in
  let rec go i count =
    if i + m > n then count
    else if String.sub s i m = needle then go (i + m) (count + 1)
    else go (i + 1) count
  in
  go 0 0

(* A closure or [async move] block passed anywhere in
   the binding (the [with_context] / [map_err]
   closures and the timeout futures). *)
let has_closure_argument occurrence =
  let masked = mask_literals occurrence.text in
  contains masked "async move" || contains masked "|"

let count_where pred occurrences =
  List.length (List.filter pred occurrences)

let count_pattern_kind name occurrences =
  count_where (fun o -> o.pattern_kind = name) occurrences

let count_chain_kind name occurrences =
  count_where (fun o -> o.chain_kind = name) occurrences

let count_context name occurrences =
  count_where (fun o -> o.context = name) occurrences

let count_terminator name occurrences =
  count_where (fun o -> o.terminator = name) occurrences

let count_binding_name name occurrences =
  count_where (fun o -> binding_name o = name) occurrences

let count_test_source occurrences =
  count_where is_test_source occurrences

let count_single_line occurrences =
  count_where is_single_line occurrences

let count_mutable occurrences = count_where is_mutable occurrences

let count_await_chain occurrences =
  count_where is_await_chain occurrences

let count_expect_chain occurrences =
  count_where is_expect_chain occurrences

let count_context_chain occurrences =
  count_where is_context_chain occurrences

let count_err_chain occurrences = count_where is_err_chain occurrences
let count_ok_chain occurrences = count_where is_ok_chain occurrences

let count_unwrap_chain occurrences =
  count_where is_unwrap_chain occurrences

let count_fallible_tail occurrences =
  count_where is_fallible_tail occurrences

let count_closure_argument occurrences =
  count_where has_closure_argument occurrences

let count_try_before_chain count occurrences =
  count_where (fun o -> try_before_chain_count o = count) occurrences

(* Every registry [pattern_kind] / [chain_kind]
   agrees with the kind derived from the bodied
   text. *)
let count_pattern_kind_agree occurrences =
  count_where
    (fun o -> pattern_kind o = o.pattern_kind)
    occurrences

let count_chain_kind_agree occurrences =
  count_where (fun o -> chain_kind o = o.chain_kind) occurrences

let find ~source ~line occurrences =
  List.find_opt
    (fun o -> o.source = source && o.line = line)
    occurrences
