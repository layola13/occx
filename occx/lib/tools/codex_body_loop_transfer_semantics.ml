(* Completeness deepening round 34 (2026-12-25, tools
   line): body-level surface opened in round 30
   (primary-lens total 64,250; predicate macros 769
   bodied round 30, anyhow error macros 391 round 31,
   panic macros 509 round 32, runtime macros 553
   round 33, 62,028 remaining).  This round bodies the
   next coherent family, the loop-transfer keywords
   [break]/[continue] -- the whole abrupt-transfer
   sub-lens for loops, [return] staying its own lens:
   439 occurrences (break 135, continue 304), exactly
   the round-30 census sub-counts.  Masked census as
   in round 30 (string/comment/char-literal masked
   for detection, original text kept for verbatim
   excerpts; 636 files), reproducing round 30's
   [matches!] 703 and the 70 distinct macro paths
   exactly as census checks.  Test-file 57,
   production-file 382; 13 of 18 crates carry any:
   shell-command 95, core/tools 77, rmcp-client 62,
   git-utils 46, codex-mcp 42, code-mode-runtime 34,
   core/unified_exec 31, code-mode-host 16, tools 11,
   file-watcher 10, apply-patch 7,
   code-mode-protocol 5, file-search 3; code-mode,
   exec-server-protocol, execpolicy, ext/goal and
   file-system none.  Forms: bare 402, [break] with a
   value expression 35 (the loop expression's result;
   [continue] never carries one), labelled 2 (both
   [break 'history] in seen_ids.rs, the census's only
   labelled loop); terminators [;] 388, match/select
   arm [,] 48, block-end [}] 3.  Verbatim full-text
   presence in prior body text: 412 of 439 already
   present, but 402 of those are the bare keywords
   themselves, present trivially; re-bodied here so
   the cluster denominator closes.

   Semantics, as Rust defines them.  [break] exits
   the innermost enclosing loop (or the labelled
   loop) immediately, skipping the rest of the body;
   with a value it is the value of the [loop]
   expression, and every value-carrying [break] of
   one loop must agree on the type.  [continue]
   skips to the next iteration of the innermost (or
   labelled) loop, re-evaluating a [while] condition
   or advancing a [for] iterator, and never carries
   a value.  In a [match]/[select!] arm both are
   diverging expressions of never type, so the arm
   needs no other value.  This module is the shared
   semantic core; the three sibling registry modules
   body all 439 occurrences semantic 1:1 (source,
   line, kind, transfer text verbatim with whitespace
   collapsed, terminator excluded).  [label] and
   [value_expression] derive the written form,
   [exits_loop]/[next_iteration] the transfer
   direction; host effects (the loop bodies
   themselves) stay with the caller via [run]'s
   check callback.  ococ overlap: ococ is OCaml with
   no Rust [break]/[continue] surface (its loops use
   recursion/exceptions behind host callbacks);
   registered only, no replacement. *)

type loop_transfer = {
  source : string;
  line : int;
  kind : string;
  text : string;
}

let run ~check occurrence = check occurrence

let contains haystack needle =
  let n = String.length haystack and m = String.length needle in
  let rec go i =
    i + m <= n && (String.sub haystack i m = needle || go (i + 1))
  in
  m = 0 || go 0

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

let is_break occurrence = occurrence.kind = "break"
let is_continue occurrence = occurrence.kind = "continue"

(* [break] leaves the loop; [continue] stays in it. *)
let exits_loop = is_break
let next_iteration = is_continue

let trim s =
  let n = String.length s in
  let rec first i = if i < n && s.[i] = ' ' then first (i + 1) else i in
  let rec last i = if i >= 0 && s.[i] = ' ' then last (i - 1) else i in
  let a = first 0 and b = last (n - 1) in
  if b < a then "" else String.sub s a (b - a + 1)

(* Text after the keyword: [""] bare, ["'label"],
   ["'label value"] or ["value"]. *)
let operand occurrence =
  let s = occurrence.text in
  let k = String.length occurrence.kind in
  if String.length s <= k then ""
  else trim (String.sub s k (String.length s - k))

let is_ident_char c =
  (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
  || (c >= '0' && c <= '9') || c = '_'

(* The loop label verbatim with its quote
   (["'history"]), when the operand opens with one.
   A char-literal value would close its quote; no
   census occurrence carries one, and the closing
   quote check keeps the two apart regardless. *)
let label occurrence =
  let op = operand occurrence in
  let n = String.length op in
  if n < 2 || op.[0] <> '\'' then None
  else
    let rec name_end i =
      if i < n && is_ident_char op.[i] then name_end (i + 1) else i
    in
    let e = name_end 1 in
    if e = 1 || (e < n && op.[e] = '\'') then None
    else Some (String.sub op 0 e)

(* The value a [break] yields from its [loop]
   expression, label stripped; [None] for bare and
   label-only transfers and for every [continue]. *)
let value_expression occurrence =
  let op = operand occurrence in
  let rest =
    match label occurrence with
    | Some label ->
        trim
          (String.sub op (String.length label)
             (String.length op - String.length label))
    | None -> op
  in
  if rest = "" then None else Some rest

let has_value occurrence = value_expression occurrence <> None
let is_bare occurrence = operand occurrence = ""

(* Written form: ["bare"], ["label"] or ["value"]
   (a label-plus-value transfer would be ["value"]
   with [label] also set; none occurs). *)
let form occurrence =
  if has_value occurrence then "value"
  else if label occurrence <> None then "label"
  else "bare"

let count_where pred occurrences =
  List.length (List.filter pred occurrences)

let count_kind name occurrences =
  count_where (fun o -> o.kind = name) occurrences

let count_form name occurrences =
  count_where (fun o -> form o = name) occurrences

let count_test_source occurrences =
  count_where is_test_source occurrences

let count_with_label occurrences =
  count_where (fun o -> label o <> None) occurrences

let count_with_value occurrences = count_where has_value occurrences

let find ~source ~line occurrences =
  List.find_opt
    (fun o -> o.source = source && o.line = line)
    occurrences
