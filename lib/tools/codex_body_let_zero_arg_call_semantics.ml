(*
   Completeness deepening round 60 (2026-12-26, tools line): body-level
   surface opened in round 30 (primary-lens total 64,250, predicate
   macros 769 bodied round 30, anyhow error macros 391 round 31, panic
   macros 509 round 32, runtime macros 553 round 33, loop-transfer
   keywords 439 round 34, [async move] blocks 417 round 35, success-
   constructor returns 463 round 36, empty returns 541 round 37, error-
   constructor returns 619 round 38, plain-value returns 575 round 39
   closing the [return] lens, Option/Result constructor let-else
   bindings 482 round 40, let-match bindings 532 round 41, let
   conditional/block bindings 514 round 42, type-ascribed let bindings
   457 round 43, discard-pattern let bindings 453 round 44, struct-
   literal let bindings 534 round 45, Arc::new let bindings 547 round
   46, conversion-constructor let bindings 490 round 47, remaining let-
   else destructure bindings 336 round 48 closing the let-else lens,
   literal-construction macro let bindings 586 round 49, self-receiver
   let bindings 465 round 50, clone-tail let bindings 631 round 51,
   literal-value let bindings 476 round 52, plain place-expression let
   bindings 495 round 53, panic-variant extraction let bindings 517
   round 54, error-supplying combinator let bindings 501 round 55,
   value-combinator let bindings 486 round 56, zero-argument
   associated-constructor let bindings 603 round 57, argument-carrying
   associated-constructor let bindings 562 round 58, single-binding
   zero-argument associated-factory let bindings 517 round 59, 48,791
   remaining); this round bodies the next coherent family, the
   remaining zero-argument call let bindings -- the rest of the
   zero-input call partition of the [let] primary lens, where the
   bound value is obtained from a call taking no inputs at all but
   the callee is a plain in-scope function or the pattern destructures
   a tuple: single-binding plain calls [let <pat> = <fn>();] (236) and
   their fallible form [let <pat> = <fn>()?;] (109), tuple-destructure
   associated calls [let (<a>, <b>) = <Path>::<fn>();] (155, the
   channel-pair family round 59 deferred) and tuple-destructure plain
   calls [let (<a>, <b>) = <fn>();] (25), 525 occurrences. The single-
   binding [<Path>::<factory>();] form was bodied in rounds 57 and 59,
   so this round closes the zero-argument call partition. Masked
   census as in round 30 (string/comment/char-literal masked for
   detection, argument emptiness checked on the original text since a
   masked string argument would also read as empty, original text
   kept for verbatim excerpts; 636 files, reproducing round 30's
   [let] 21,822 exactly as a census check); if-let / while-let /
   let-chain heads excluded from this family as in earlier rounds. A
   remaining zero-argument call let occurrence is a [let] statement
   whose whole initializer, after stripping a trailing [?] try
   operator, is exactly [<callee>()] with no arguments, the pattern
   either a plain or [mut] identifier with a plain (unqualified)
   callee, or a tuple pattern with a plain or [::]-path callee: 525
   in all, none of them already bodied in rounds 40-59 under their
   pattern or initializer partitions, so this round bodies all 525
   and no occurrence is deducted twice. Patterns: plain identifier
   300, [mut] identifier 45, tuple 180 (arity 2 in 159, 3 in 12, 4 in
   9; 50 tuple patterns carry a [mut] element, 17 a discard-prefixed
   element); no struct, slice, discard, type-ascribed or let-else
   form remains in the family. Binding names led by [manager] 55,
   [tokens] 41, [thread_id] 27, [dir] 23, [runtime_context] 22;
   tuple elements led by [tx] 23, [response_tx] 16, [rx] 15,
   [response_rx] 15. Test-file 415, production-file 110; 15 of 18
   crates carry any: rmcp-client 154, codex-mcp 102, core/tools 86,
   code-mode-runtime 58, ext/goal 28, apply-patch 20, git-utils 18,
   code-mode-host 17, shell-command 16, file-watcher 7,
   core/unified_exec 6, file-search 5, tools 4, code-mode 3,
   code-mode-protocol 1 (exec-server-protocol, execpolicy and
   file-system none). Contexts: after [;] 297, block head after [{]
   206, after [}] 19, after an attribute 3. Terminator [;]
   throughout; all 525 single-line. Callee leaves: 62 distinct, led
   by [channel] 84, [tempdir] 57, [sample_tokens] 57,
   [thread_manager] 55, [unbounded_channel] 43, [test_thread_id] 27,
   [plugin_root] 21, [reusable_server_runtime_context] 19; 370
   callees are plain, 129 carry one [::] qualifier and 26 carry
   three. Call kinds: fixture 234, channel-pair 149, temporary 70,
   identity 30, environment 19, constructor-pair 15, guard 7, entry
   1. The 109 fallible sites are all single-binding plain calls,
   led by [tempdir()?] 57 and [test_thread_id()?] 27; no tuple
   destructure in the family is fallible.
   Semantics, as Rust defines them. A zero-argument call binding is
   where a value that needs no caller input enters scope: a plain
   in-scope helper names a canonical starting value the surrounding
   module or test harness supplies ([sample_tokens()] mints the
   fixture token set, [thread_manager()] the test manager,
   [tempdir()?] a fresh temporary directory whose creation can fail,
   hence the [?] before the binding exists, [test_thread_id()?]
   a minted identity), while a tuple destructure splits a pair that
   only makes sense together -- [oneshot::channel()] yields the
   (sender, receiver) ends of one channel, [mpsc::unbounded_channel()]
   the unbounded pair, [CancellationDelegate::new()] the delegate
   with its event stream, [controlled_fixture()] the four-part test
   rig -- so the binding site is where the two halves start their
   separate lifetimes, a [mut] element marking the half that will be
   driven in place and a discard-prefixed element the half held only
   to keep the channel open. [hold_virtual_time()] binds a guard
   whose drop ends the virtual clock, and [run_main()] binds the
   process exit code at the standalone entry point. Unlike the
   single-binding associated-factory form bodied in round 59, the
   callee here is resolved through the local scope (an imported or
   sibling helper) or produces several bindings at once. This module
   is the shared semantic core; the four sibling registry modules
   body all 525 occurrences semantic 1:1 (source, line, end_line,
   pattern_kind, call_kind, context, terminator, binding text
   verbatim with whitespace outside string literals collapsed and
   comments dropped, since collapsing would let a line comment
   swallow the following code):
   codex_core_body_let_zero_arg_call_semantics.ml (core 92),
   codex_mcp_body_let_zero_arg_call_semantics.ml (codex-mcp 102),
   codex_rmcp_client_body_let_zero_arg_call_semantics.ml
   (rmcp-client 154), codex_tools_body_let_zero_arg_call_semantics.ml
   (remaining crates 177). [pattern] / [binding_name] /
   [tuple_elements] / [tuple_arity] / [initializer_text] split the
   text at the binding [=], [pattern_kind] and [call_kind] (agreeing
   with every registry field) classify the pattern and the callee
   leaf, [callee_path] / [callee_leaf] / [path_segments] /
   [is_plain_callee] / [is_path_callee] / [is_zero_arg_call] /
   [is_fallible] / [try_suffix_count] and the kind predicates read
   the call's own shape. Host effects stay with the caller via
   [run]'s check callback. ococ overlap: OCaml [let x = f ()] and
   [let (a, b) = f ()] bind the same zero-input results, with no
   channel-pair or test-fixture convention; registered only, no
   replacement.
*)

type zero_arg_call_let = {
  source : string;
  line : int;
  end_line : int;
  pattern_kind : string;
  call_kind : string;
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

(* Position of the binding [=]: the first [=] at
   bracket depth zero that is not part of [==] /
   [=>] and does not follow [!] / [<] / [>].  The
   family text carries no string literal, so no
   literal-aware scan is needed. *)
let binding_eq occurrence =
  let s = occurrence.text in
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

(* The bound name for a single binding, without a
   leading [mut]; empty for a tuple pattern. *)
let binding_name occurrence =
  let p = pattern occurrence in
  if starts_with p "(" then ""
  else if starts_with p "mut " then
    trim (String.sub p 4 (String.length p - 4))
  else p

let is_mutable occurrence = starts_with (pattern occurrence) "mut "

(* The tuple pattern's elements, split at depth-zero
   commas; empty for a single binding. *)
let tuple_elements occurrence =
  let p = pattern occurrence in
  if not (starts_with p "(" && ends_with p ")") then []
  else
    let inner = String.sub p 1 (String.length p - 2) in
    let n = String.length inner in
    let rec go i depth start acc =
      if i >= n then
        let last = trim (String.sub inner start (n - start)) in
        List.rev (if last = "" then acc else last :: acc)
      else if inner.[i] = '(' || inner.[i] = '[' || inner.[i] = '{'
      then go (i + 1) (depth + 1) start acc
      else if inner.[i] = ')' || inner.[i] = ']' || inner.[i] = '}'
      then go (i + 1) (depth - 1) start acc
      else if inner.[i] = ',' && depth = 0 then
        go (i + 1) depth (i + 1)
          (trim (String.sub inner start (i - start)) :: acc)
      else go (i + 1) depth start acc
    in
    go 0 0 0 []

let tuple_arity occurrence = List.length (tuple_elements occurrence)

let is_tuple_pattern occurrence = starts_with (pattern occurrence) "("

(* A tuple element bound [mut] is the half driven in
   place (50 of 180); a discard-prefixed element is
   held only to keep its channel open (17). *)
let has_mutable_element occurrence =
  List.exists (fun e -> starts_with e "mut ") (tuple_elements occurrence)

let has_discard_element occurrence =
  List.exists
    (fun e ->
      starts_with e "_" && not (starts_with e "mut "))
    (tuple_elements occurrence)

(* The pattern kind, derived as the census classified
   it; the registry [pattern_kind] field carries the
   same value. *)
let pattern_kind occurrence =
  let p = pattern occurrence in
  if starts_with p "(" then "tuple"
  else if starts_with p "mut " && is_ident_text (binding_name occurrence)
  then "mut-ident"
  else if is_ident_text p then "ident"
  else if starts_with p "[" then "slice"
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

(* How many trailing [?] propagations follow the call
   (109 of 525, all single-binding plain calls: the
   [tempdir()?] and [test_thread_id()?] sites). *)
let try_suffix_count occurrence =
  let s = initializer_text occurrence in
  let rec go i count =
    if i >= 0 && s.[i] = '?' then go (i - 1) (count + 1)
    else count
  in
  go (String.length s - 1) 0

let is_fallible occurrence = try_suffix_count occurrence > 0

(* The initializer with any trailing [?] stripped:
   the call proper. *)
let call_text occurrence =
  let s = initializer_text occurrence in
  let rec strip t =
    let t = trim t in
    if ends_with t "?" then strip (String.sub t 0 (String.length t - 1))
    else t
  in
  strip s

(* A [::] path of identifiers: [tempdir],
   [oneshot::channel], [tokio::sync::mpsc::
   unbounded_channel]. *)
let is_path_text s =
  let n = String.length s in
  let segment i =
    if i >= n || not (is_ident_char s.[i]) then None
    else
      let rec go j =
        if j < n && is_ident_char s.[j] then go (j + 1) else j
      in
      Some (go i)
  in
  let rec go i =
    match segment i with
    | None -> false
    | Some j ->
        if j = n then true
        else if j + 1 < n && s.[j] = ':' && s.[j + 1] = ':' then
          go (j + 2)
        else false
  in
  n > 0 && go 0

(* The callee: the call up to the final [()], so
   [tokio::sync::mpsc::unbounded_channel()] reads
   [tokio::sync::mpsc::unbounded_channel]; empty when
   the initializer is not a zero-argument call. *)
let callee_path occurrence =
  let s = call_text occurrence in
  if ends_with s "()" then trim (String.sub s 0 (String.length s - 2))
  else ""

(* The callee leaf: the last [::] segment
   ([channel] for [oneshot::channel], [tempdir] for
   the plain call). *)
let callee_leaf occurrence =
  let p = callee_path occurrence in
  let n = String.length p in
  let rec last_segment i start =
    if i + 1 < n && p.[i] = ':' && p.[i + 1] = ':' then
      last_segment (i + 2) (i + 2)
    else if i < n then last_segment (i + 1) start
    else start
  in
  let start = last_segment 0 0 in
  if start < n then String.sub p start (n - start) else p

(* How many [::] qualifiers precede the leaf (370
   plain, 129 with one, 26 with three). *)
let path_segments occurrence =
  let p = callee_path occurrence in
  let n = String.length p in
  let rec go i count =
    if i + 1 < n && p.[i] = ':' && p.[i + 1] = ':' then
      go (i + 2) (count + 1)
    else if i < n then go (i + 1) count
    else count
  in
  go 0 0

let is_plain_callee occurrence = path_segments occurrence = 0
let is_path_callee occurrence = path_segments occurrence > 0

(* This family: a remaining zero-argument call --
   a single identifier binding from a plain callee,
   or a tuple destructure from a plain or path
   callee, optionally fallible.  The single-binding
   path factory (rounds 57/59), an argument-carrying
   call, a method chained after the call and an
   awaited call are all rejected. *)
let is_zero_arg_call occurrence =
  is_path_text (callee_path occurrence)
  && is_ident_text (callee_leaf occurrence)
  && ((pattern_kind occurrence = "ident"
       || pattern_kind occurrence = "mut-ident")
      && is_plain_callee occurrence
      || pattern_kind occurrence = "tuple")

(* The call kind, by callee leaf: a channel pair, a
   temporary file or repository, a minted identity,
   a process-environment read, a scope guard, the
   process entry point, a constructor pair, or --
   the residual -- a named test fixture or helper
   value.  The registry [call_kind] field carries
   the same value. *)
let call_kind occurrence =
  match callee_leaf occurrence with
  | "channel" | "unbounded_channel" | "unbounded" | "watch_channel"
  | "event_notification_channel" | "pending" ->
      "channel-pair"
  | "tempdir" | "private_dir" | "init_repo"
  | "repository_with_linked_checkout" ->
      "temporary"
  | "test_thread_id" | "generate_chunk_id" | "rng" -> "identity"
  | "fallback_file_path" | "find_codex_home" | "fd_count"
  | "parse_bind_addr" | "now_unix_timestamp_ms" | "resolve_environment"
  | "get_user_shell_path" ->
      "environment"
  | "hold_virtual_time" -> "guard"
  | "run_main" -> "entry"
  | "new" -> "constructor-pair"
  | _ -> "fixture"

let is_channel_pair occurrence = call_kind occurrence = "channel-pair"
let is_temporary occurrence = call_kind occurrence = "temporary"
let is_fixture occurrence = call_kind occurrence = "fixture"
let is_identity occurrence = call_kind occurrence = "identity"
let is_environment occurrence = call_kind occurrence = "environment"
let is_guard occurrence = call_kind occurrence = "guard"
let is_entry occurrence = call_kind occurrence = "entry"

let is_constructor_pair occurrence =
  call_kind occurrence = "constructor-pair"

let is_tempdir occurrence = callee_leaf occurrence = "tempdir"

let is_channel occurrence =
  callee_leaf occurrence = "channel"
  || callee_leaf occurrence = "unbounded_channel"

let count_where pred occurrences =
  List.length (List.filter pred occurrences)

let count_pattern_kind name occurrences =
  count_where (fun o -> o.pattern_kind = name) occurrences

let count_call_kind name occurrences =
  count_where (fun o -> o.call_kind = name) occurrences

let count_context name occurrences =
  count_where (fun o -> o.context = name) occurrences

let count_terminator name occurrences =
  count_where (fun o -> o.terminator = name) occurrences

let count_callee_leaf name occurrences =
  count_where (fun o -> callee_leaf o = name) occurrences

let count_test_source occurrences =
  count_where is_test_source occurrences

let count_single_line occurrences =
  count_where is_single_line occurrences

let count_mutable occurrences = count_where is_mutable occurrences

let count_tuple_pattern occurrences =
  count_where is_tuple_pattern occurrences

let count_zero_arg_call occurrences =
  count_where is_zero_arg_call occurrences

let count_fallible occurrences = count_where is_fallible occurrences

let count_plain_callee occurrences =
  count_where is_plain_callee occurrences

let count_path_callee occurrences =
  count_where is_path_callee occurrences

let count_channel_pair occurrences =
  count_where is_channel_pair occurrences

let count_temporary occurrences = count_where is_temporary occurrences
let count_fixture occurrences = count_where is_fixture occurrences
let count_identity occurrences = count_where is_identity occurrences

let count_environment occurrences =
  count_where is_environment occurrences

let count_guard occurrences = count_where is_guard occurrences
let count_entry occurrences = count_where is_entry occurrences

let count_constructor_pair occurrences =
  count_where is_constructor_pair occurrences

let count_tempdir occurrences = count_where is_tempdir occurrences
let count_channel occurrences = count_where is_channel occurrences

let count_mutable_element occurrences =
  count_where has_mutable_element occurrences

let count_discard_element occurrences =
  count_where has_discard_element occurrences

(* Every registry [pattern_kind] / [call_kind]
   agrees with the kind derived from the bodied
   text. *)
let count_pattern_kind_agree occurrences =
  count_where
    (fun o -> pattern_kind o = o.pattern_kind)
    occurrences

let count_call_kind_agree occurrences =
  count_where (fun o -> call_kind o = o.call_kind) occurrences

let find ~source ~line occurrences =
  List.find_opt
    (fun o -> o.source = source && o.line = line)
    occurrences
