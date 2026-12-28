(* Completeness deepening round 37 (2026-12-25, tools
   line): body-level surface opened in round 30
   (primary-lens total 64,250; predicate macros 769
   bodied round 30, anyhow error macros 391 round 31,
   panic macros 509 round 32, runtime macros 553 round
   33, loop-transfer keywords 439 round 34, [async
   move] blocks 417 round 35, success-constructor
   returns 463 round 36, 60,709 remaining).  This round
   bodies the next coherent family, the empty early
   returns [return None] and bare [return] -- the
   no-payload half of the abrupt-transfer [return]
   lens, the [return Err(..)] (619) and plain-value
   returns staying their own remainder: 541
   occurrences (None 277, bare 264).  Round 36
   registered bare as [return;] 245; the further 19
   bare returns terminated by a match-arm [,] (18) or
   the enclosing [}] (1) sat in its plain-value
   remainder and are bodied here so the bare
   denominator closes, leaving the return lens at
   1,193.  Masked census as in round 30 (string/
   comment/char-literal masked for detection, original
   text kept for verbatim excerpts; 636 files),
   reproducing round 30's [matches!] 703, [while] 117,
   [loop] 101, unsafe blocks 48, [.await] 6,995, [?]
   5,795 and the async-block total 719, and round 36's
   [return None] 277 / [return;] 245 sub-counts exactly
   as census checks.  Test-file 8 (all bare; every
   [None] is production), production-file 533; 16 of
   18 crates carry any: core/tools 114, codex-mcp 79,
   git-utils 66, shell-command 61, ext/goal 49,
   code-mode-runtime 46, rmcp-client 42, code-mode 22,
   tools 16, core/unified_exec 15, file-watcher 15,
   code-mode-host 5, file-search 4, code-mode-protocol
   4, apply-patch 2, exec-server-protocol 1; execpolicy
   and file-system none.  Contexts (what immediately
   precedes the return): block head after [{] 421,
   after [;] 80, match/select arm after [=>] 35, after
   [}] 5.  Terminators: [;] 505 (None 260, bare 245),
   match-arm [,] 35 (None 17, bare 18), enclosing [}]
   1 (bare, code-mode-runtime ui/failures.rs:79).
   Every occurrence is single-line and carries no
   payload expression, so none contains a [?],
   [.await], macro call or closure.  Verbatim
   full-text presence in prior body text: all 541
   already present inside earlier bodies (the two
   short texts [return None] / [return] occur
   trivially) and re-bodied here so the cluster
   denominator closes.

   Semantics, as Rust defines them.  [return None]
   exits the enclosing function (or closure) at once
   with [Option::None]: no payload is evaluated, locals
   drop in reverse declaration order, no further
   statement or arm runs, and the caller observes
   absence -- these are the guard points where a
   lookup, gate or parse declines (missing entry,
   disabled feature, rejected input) rather than
   producing a value.  Bare [return] is the same abrupt
   exit carrying the unit value [()]: the function
   commits to doing nothing further -- an already-
   satisfied check, an empty work list, a dropped
   callback -- and the caller observes only that it
   finished.  The terminator is syntax, not semantics:
   [return;], an arm's [return,] and a block-final
   [return}] all transfer identically.  This module is
   the shared semantic core; the three sibling registry
   modules body all 541 occurrences semantic 1:1
   (source, line, end_line, kind, context, terminator,
   return text verbatim).  [caller_observes] is the
   value the caller receives ([absent] for [None],
   [unit] for bare), [has_payload] is false throughout,
   [is_arm] marks the match/select-arm form; host
   effects stay with the caller via [run]'s check
   callback.  ococ overlap: ococ is OCaml with no Rust
   [Option::None]/unit early-return surface (its
   absence is the [None] constructor returned as a tail
   expression); registered only, no replacement. *)

type empty_return = {
  source : string;
  line : int;
  end_line : int;
  kind : string;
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
let is_none occurrence = occurrence.kind = "None"
let is_bare occurrence = occurrence.kind = "bare"
let is_arm occurrence = occurrence.context = "arm"

(* Neither form evaluates a payload expression: [None]
   is a unit variant and bare [return] carries [()]. *)
let has_payload _occurrence = false

(* The value the caller observes when the transfer
   fires. *)
let caller_observes occurrence =
  if is_none occurrence then "absent" else "unit"

(* The abrupt transfer itself: both forms exit the
   enclosing function or closure immediately, dropping
   locals, with no further statement or arm running. *)
let exits_immediately _occurrence = true

let count_where pred occurrences =
  List.length (List.filter pred occurrences)

let count_kind name occurrences =
  count_where (fun o -> o.kind = name) occurrences

let count_context name occurrences =
  count_where (fun o -> o.context = name) occurrences

let count_terminator name occurrences =
  count_where (fun o -> o.terminator = name) occurrences

let count_caller_observes name occurrences =
  count_where (fun o -> caller_observes o = name) occurrences

let count_test_source occurrences =
  count_where is_test_source occurrences

let count_single_line occurrences =
  count_where is_single_line occurrences

let find ~source ~line occurrences =
  List.find_opt
    (fun o -> o.source = source && o.line = line)
    occurrences
