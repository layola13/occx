(*
   Completeness deepening round 68 (2026-12-26, tools line): body-level
   surface opened in round 30 (primary-lens total 64,250; rounds 30-67
   bodied predicate/error/panic/runtime macros, loop transfer, async
   move blocks, the whole [return] lens and let families through the
   fallible non-method-call bindings of round 67, 44,494 remaining);
   this round bodies the next coherent family at the registered
   round size, the remaining plain-identifier-receiver
   argument-carrying method-call let bindings
   [let x = recv.method(<args>);] -- a [let] statement whose
   initializer is one method call on a bare identifier receiver
   carrying at least one argument, 496 occurrences.  The receiver
   is evaluated first, then the arguments left to right, then the
   method runs with the receiver as [self]; the returned value
   binds only after the call completes, so a policy check, a
   sandbox-context derivation or a pending-approval registration
   cannot be observed half-bound.  Masked census as in round 30
   (string/comment/char-literal masked for detection, original text
   kept for verbatim excerpts; 636 files, reproducing round 30's
   [let] 21,822, [if let] 1,036 and [while let] 56 exactly as
   census checks); if-let / while-let / let-chain heads excluded
   from this family as in earlier rounds, a [self] receiver is the
   round 50 family, a chained or field receiver, a zero-argument
   call, a fallible [recv.method(..)?;] tail (287 fresh, still its
   own later family), an [.await] tail and a turbofish call are
   not this family.  A string-literal argument counts as an
   argument even though masking blanks it, so [root.join("x")]
   is in the family and [root.join()] would not be.  The shape
   occurs 690 times as a statement binding; 194 were already
   bodied in rounds 40-67 under their pattern, await, combinator
   or message-extraction partitions, so this round bodies the
   remaining 496 and no occurrence is deducted twice (checked by
   source and line against every earlier registry).  Patterns:
   plain identifier 454, tuple 25, [mut] identifier 17.  Bound
   names led by [sender] 14, [remaining] 12, [evaluation] 11,
   [response] 10, [first] 10; receivers led by [policy] 23,
   [root] 19, [manager] 19, [service] 17, [cache] 16; method
   leaves led by [join] 72, [make_sender] 19,
   [get_or_create_pending_approval] 15, [check] 14,
   [get_or_build] 12.  Argument counts: 1 in 321, 2 in 111, 3 in
   26, 4 in 24, 5 in 7, 6 in 7.  Test-file 265, production-file
   231; 15 of 18 crates carry any: core/tools 137, codex-mcp 96,
   rmcp-client 82, git-utils 33, code-mode-runtime 31,
   file-watcher 25, execpolicy 24, code-mode-host 15,
   shell-command 13, file-search 12, apply-patch 11,
   core/unified_exec 7, code-mode 4, code-mode-protocol 3,
   ext/goal 3 (tools, exec-server-protocol and file-system
   none).  Contexts: after [;] 388, block head after [{] 87,
   after [}] 20, after []] 1.  Terminator [;] throughout; 365
   single-line, spans total 1,097 lines, longest 24.  Semantics,
   as Rust defines them.  The receiver place is read (or
   autoref/autoderef-adjusted) before any argument evaluates;
   arguments then evaluate left to right in the caller's scope,
   closures among them capturing by the usual rules (52 bindings
   pass a closure or [async move] block); the method body runs
   to completion -- including any lock, registry or policy state
   it mutates -- and only its return value destructures into the
   pattern.  Nothing binds on a panic or divergence inside the
   call.  Sampled production decisions match the bodied texts
   and fail closed: the execpolicy evaluation
   ([let evaluation = policy.check(&tokens(&["rm", "-rf", ..]),
   &allow_all);] in execpolicy/tests/basic.rs) yields [Forbidden]
   from the prefix rule even under an allow-all heuristic, the
   apply-patch handler ([let sandbox =
   turn_environment.sandbox_context(grants);] in apply_patch.rs)
   derives the sandbox from the granted permissions before the
   patch cwd is checked against it, and the network-approval
   registry ([let (first, first_is_owner) =
   service.get_or_create_pending_approval(key.clone());] in
   network_approval_tests.rs) hands ownership to exactly one
   waiter per pending key; no production deviation found this
   round.  This module is the shared semantic core; the four
   sibling registry modules body all 496 occurrences semantic
   1:1 (source, line, end_line, pattern_kind, context,
   terminator, binding text verbatim with whitespace outside
   string literals collapsed and comments dropped, since
   collapsing would let a line comment swallow the following
   code): codex_core_body_let_ident_receiver_method_call_
   semantics.ml (core 144), codex_mcp_body_let_ident_receiver_
   method_call_semantics.ml (codex-mcp 96),
   codex_rmcp_client_body_let_ident_receiver_method_call_
   semantics.ml (rmcp-client 82), codex_tools_body_let_ident_
   receiver_method_call_semantics.ml (remaining crates 174).
   [pattern] / [binding_name] / [initializer_text] split the text
   at the binding [=], [pattern_kind] (agreeing with every
   registry field) classifies the pattern, [receiver_text] /
   [method_leaf] / [argument_count] /
   [is_ident_receiver_method_call] / [question_count] /
   [await_count] / [has_closure_argument] read the binding's own
   shape, with string literals (raw strings included) masked
   before any bracket scan so a parenthesis or [?] inside a
   string argument cannot move the tail boundary, while a
   string-literal argument still counts as an argument.  Host
   effects stay with the caller via [run]'s check callback.
   ococ overlap: OCaml method calls go through objects
   ([recv#method arg]) or module functions; there is no Rust
   dot-method receiver surface to reuse; registered only, no
   replacement.
*)


type ident_receiver_method_call_let = {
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
   a boundary scan.  Raw strings ([r#".."#], [br#".."#])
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

(* The callee text before the tail call's [(], trimmed:
   [<receiver>.<method>] in this family. *)
let callee_text occurrence =
  let core = initializer_text occurrence in
  let open_pos = tail_call_open occurrence in
  if open_pos < 0 then "" else trim (String.sub core 0 open_pos)

(* The receiver before the callee's final [.]: a bare
   identifier in this family ([policy] 23, [root] 19,
   [manager] 19); empty when the callee carries no
   dot. *)
let receiver_text occurrence =
  let callee = callee_text occurrence in
  let masked = mask_literals callee in
  match String.rindex_opt masked '.' with
  | Some dot -> trim (String.sub callee 0 dot)
  | None -> ""

(* The method leaf after the callee's final [.]
   ([join] 72, [make_sender] 19,
   [get_or_create_pending_approval] 15, [check] 14);
   empty when the callee carries no dot. *)
let method_leaf occurrence =
  let callee = callee_text occurrence in
  let masked = mask_literals callee in
  match String.rindex_opt masked '.' with
  | Some dot ->
      trim
        (String.sub callee (dot + 1)
           (String.length callee - dot - 1))
  | None -> ""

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

(* This family: a [let] statement (plain, [mut] or
   tuple pattern) whose initializer is exactly one
   method call on a plain-identifier receiver (never
   [self], the round 50 family) carrying at least one
   argument, closed by [;].  A zero-argument call, a
   chained or field receiver, a plain or path call, a
   fallible [?] tail (its own later family), an
   [.await] tail, a let-else form and a string
   argument merely mentioning a method call are all
   rejected. *)
let is_ident_receiver_method_call occurrence =
  starts_with occurrence.text "let "
  && ends_with occurrence.text ";"
  && (pattern_kind occurrence = "ident"
      || pattern_kind occurrence = "mut-ident"
      || pattern_kind occurrence = "tuple")
  && is_ident_text (receiver_text occurrence)
  && receiver_text occurrence <> "self"
  && is_ident_text (method_leaf occurrence)
  && argument_count occurrence >= 1

(* How many [?] steps the whole binding carries (6
   across the family, all inner propagations inside
   closure arguments).  Counted on the masked text so
   a string argument mentioning [?] does not count. *)
let question_count occurrence =
  let s = mask_literals occurrence.text in
  let rec go i count =
    if i >= String.length s then count
    else if s.[i] = '?' then go (i + 1) (count + 1)
    else go (i + 1) count
  in
  go 0 0

(* How many [.await] suspensions the whole binding
   carries (7 across the family, all inside closure
   or [async move] arguments; the tail itself never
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
   the binding (52: the [then] / [is_some_and] /
   [get_or_init] callbacks and kin). *)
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

let count_receiver name occurrences =
  count_where (fun o -> receiver_text o = name) occurrences

let count_method_leaf name occurrences =
  count_where (fun o -> method_leaf o = name) occurrences

let count_test_source occurrences =
  count_where is_test_source occurrences

let count_single_line occurrences =
  count_where is_single_line occurrences

let count_mutable occurrences = count_where is_mutable occurrences

let count_ident_receiver_method_call occurrences =
  count_where is_ident_receiver_method_call occurrences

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
