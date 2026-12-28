(*
   Completeness deepening round 61 (2026-12-26, tools line): body-level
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
   value-combinator let bindings 486 round 56, zero-argument associated-
   constructor let bindings 603 round 57, argument-carrying associated-
   constructor let bindings 562 round 58, single-binding zero-argument
   associated-factory let bindings 517 round 59, remaining zero-
   argument call let bindings 525 round 60, 48,266 remaining); this
   round bodies the next coherent family, the non-plain-pattern await
   let bindings -- the pattern partition of the [.await]-tail [let]
   bindings where the pattern does work beyond naming the awaited
   value: a tuple destructure [let (a, b) = <expr>.await;] (382), a
   mutable binding [let mut x = <expr>.await;] (110) or a struct
   destructure [let S { f, .. } = <expr>.await;] (12), each with an
   optional trailing [?] (164 fallible), 504 occurrences.  The plain-
   identifier await bindings (1,351 by the same census) are their own
   later family.  Masked census as in round 30 (string/comment/char-
   literal masked for detection, original text kept for verbatim
   excerpts; 636 files, reproducing round 30's [let] 21,822 within one
   occurrence as a census check); if-let / while-let / let-chain heads
   and let-else forms excluded from this family as in earlier rounds.
   A non-plain-pattern await let occurrence is a [let] statement whose
   whole initializer, after stripping a trailing [?], ends in
   [.await], the pattern a tuple, a [mut] identifier or a struct
   pattern: 504 in all, none of them already bodied in rounds 40-60
   under their pattern or initializer partitions (checked by source
   and line against every earlier let registry), so this round bodies
   all 504 and no occurrence is deducted twice.  Patterns: tuple 382
   (arity 2 in 318, 3 in 64; 156 carry a [mut] element, 157 a discard
   or discard-prefixed element), [mut] identifier 110, struct 12 (the
   [AppliedPatch] / [ApplyPatchFileUpdate] patch results, the
   [StreamingOutputHarness] and [PreparedProcessHandles] exec rigs and
   the rmcp [EmaIdpIdentity] / [EmaResource] identities).  Tuple
   elements led by [turn] 183, [session] 160, [_] 49, [server] 29,
   [_server] 28; [mut] names led by [fixture] 12, [client] 10,
   [child] 8.  Test-file 421, production-file 83; 7 of 18 crates carry
   any: core/tools 222, rmcp-client 120, code-mode-host 55, codex-mcp
   55, core/unified_exec 46, apply-patch 5, code-mode 1.  Contexts:
   block head after [{] 279, after [;] 207, after [}] 18.  Terminator
   [;] throughout; 368 single-line, spans total 1,079 lines, longest
   23 (the codex-mcp EMA token exchange).  Awaited receivers: plain
   call 368, method call 78, path call 54, place 4 ([waiting.await],
   [startup.await?], [list.await?] and the field future
   [request.idp_identity.await?]); receiver leaves led by
   [make_session_and_context] 158, [test_context] 28, [lock] 26,
   [open_session] 21, [spawn_streamable_http_server] 19.  The 164
   fallible sites split tuple 102, [mut] 50 and all 12 struct
   destructures.
   Semantics, as Rust defines them.  The [.await] is where a future
   is driven to completion inside the binding: nothing is bound until
   the awaited value exists, a trailing [?] propagates its error
   before any name enters scope, and only then does the pattern run
   -- splitting the session/turn pair a test harness minted together
   ([let (session, turn) = make_session_and_context().await;], a
   discard element keeping one half alive without naming it, a [mut]
   element marking the half driven in place), unpacking the fields
   of an awaited patch or identity struct, or binding the awaited
   value [mut] because the next statements drive it in place (a
   [lock().await] guard, a spawned [child], a connected [client]).
   Unlike the plain-identifier await form left for a later round, the
   binding site here is also where the awaited value's shape is
   taken apart or its mutability fixed.  This module is the shared
   semantic core; the four sibling registry modules body all 504
   occurrences semantic 1:1 (source, line, end_line, pattern_kind,
   await_kind, context, terminator, binding text verbatim with
   whitespace outside string literals collapsed and comments dropped,
   since collapsing would let a line comment swallow the following
   code):
   codex_core_body_let_await_pattern_semantics.ml (core 268),
   codex_mcp_body_let_await_pattern_semantics.ml (codex-mcp 55),
   codex_rmcp_client_body_let_await_pattern_semantics.ml
   (rmcp-client 120),
   codex_tools_body_let_await_pattern_semantics.ml (remaining crates
   61).  [pattern] / [binding_name] / [tuple_elements] /
   [tuple_arity] / [struct_name] / [initializer_text] split the text
   at the binding [=], [pattern_kind] and [await_kind] (agreeing with
   every registry field) classify the pattern and the awaited
   receiver, [receiver_text] / [receiver_leaf] /
   [is_await_pattern] / [is_fallible] / [try_suffix_count] /
   [has_mutable_element] / [has_discard_element] / [is_lock_guard]
   and the kind predicates read the binding's own shape, with string
   literals masked before any bracket scan so a parenthesis inside a
   message cannot move the receiver boundary.  Host effects stay
   with the caller via [run]'s check callback.  ococ overlap: OCaml
   [let (a, b) = f ()] and [let mut]-style [ref] bindings split or
   mutate a synchronously produced value; there is no [.await]
   suspension point or session/turn harness convention; registered
   only, no replacement.
*)

type await_pattern_let = {
  source : string;
  line : int;
  end_line : int;
  pattern_kind : string;
  await_kind : string;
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
   a bracket or [=] inside a message cannot move a
   boundary scan.  Byte and raw strings are masked by
   their opening quote the same way; char literals of
   the ['x'] form are masked whole, lifetimes are not. *)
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

(* The bound name for a [mut] binding, without the
   [mut]; empty for a destructure. *)
let binding_name occurrence =
  let p = pattern occurrence in
  if starts_with p "mut " then
    trim (String.sub p 4 (String.length p - 4))
  else ""

let is_mutable occurrence = starts_with (pattern occurrence) "mut "

let is_tuple_pattern occurrence = starts_with (pattern occurrence) "("

let is_struct_pattern occurrence =
  (not (is_tuple_pattern occurrence))
  && contains (pattern occurrence) "{"

(* Split at depth-zero commas in the masked text,
   reading the pieces back from the original. *)
let split_top_level s =
  let masked = mask_literals s in
  let n = String.length s in
  let rec go i depth start acc =
    if i >= n then
      let last = trim (String.sub s start (n - start)) in
      List.rev (if last = "" then acc else last :: acc)
    else if masked.[i] = '(' || masked.[i] = '[' || masked.[i] = '{'
    then go (i + 1) (depth + 1) start acc
    else if masked.[i] = ')' || masked.[i] = ']' || masked.[i] = '}'
    then go (i + 1) (depth - 1) start acc
    else if masked.[i] = ',' && depth = 0 then
      go (i + 1) depth (i + 1)
        (trim (String.sub s start (i - start)) :: acc)
    else go (i + 1) depth start acc
  in
  go 0 0 0 []

(* The tuple pattern's elements; empty otherwise. *)
let tuple_elements occurrence =
  let p = pattern occurrence in
  if is_tuple_pattern occurrence && ends_with p ")" then
    split_top_level (String.sub p 1 (String.length p - 2))
  else []

let tuple_arity occurrence = List.length (tuple_elements occurrence)

(* A [mut] tuple element is the half driven in place
   (156 of 382); a discard element is held only to
   keep its half alive (157). *)
let has_mutable_element occurrence =
  List.exists (fun e -> starts_with e "mut ") (tuple_elements occurrence)

let has_discard_element occurrence =
  List.exists
    (fun e -> starts_with e "_" && not (starts_with e "mut "))
    (tuple_elements occurrence)

(* The struct pattern's type name and field pieces;
   empty for the other patterns. *)
let struct_name occurrence =
  let p = pattern occurrence in
  if is_struct_pattern occurrence then
    match String.index_opt p '{' with
    | Some i -> trim (String.sub p 0 i)
    | None -> ""
  else ""

let struct_fields occurrence =
  let p = pattern occurrence in
  if is_struct_pattern occurrence && ends_with p "}" then
    match String.index_opt p '{' with
    | Some i ->
        split_top_level
          (String.sub p (i + 1) (String.length p - i - 2))
    | None -> []
  else []

let has_rest_field occurrence =
  List.exists (fun f -> f = "..") (struct_fields occurrence)

(* The pattern kind, derived as the census classified
   it; the registry [pattern_kind] field carries the
   same value.  A plain identifier is not this family. *)
let pattern_kind occurrence =
  let p = pattern occurrence in
  if starts_with p "(" then "tuple"
  else if starts_with p "mut " && is_ident_text (binding_name occurrence)
  then "mut-ident"
  else if contains p "{" then "struct"
  else if is_ident_text p then "ident"
  else if starts_with p "[" then "slice"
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

(* How many trailing [?] propagations follow the
   [.await] (164 of 504, one each: the error leaves
   before any name is bound). *)
let try_suffix_count occurrence =
  let s = initializer_text occurrence in
  let rec go i count =
    if i >= 0 && s.[i] = '?' then go (i - 1) (count + 1)
    else count
  in
  go (String.length s - 1) 0

let is_fallible occurrence = try_suffix_count occurrence > 0

(* The awaited receiver: the initializer with any
   trailing [?] and the final [.await] stripped, so
   [make_session_and_context().await] reads
   [make_session_and_context()] and the field future
   [request.idp_identity.await?] reads
   [request.idp_identity]; empty when the initializer
   does not end in [.await]. *)
let receiver_text occurrence =
  let s = initializer_text occurrence in
  let rec strip_try t =
    let t = trim t in
    if ends_with t "?" then strip_try (String.sub t 0 (String.length t - 1))
    else t
  in
  let core = strip_try s in
  if ends_with core "await" then
    let before =
      trim (String.sub core 0 (String.length core - 5))
    in
    if ends_with before "." then
      trim (String.sub before 0 (String.length before - 1))
    else ""
  else ""

let has_await_tail occurrence = receiver_text occurrence <> ""

(* The receiver kind, as the census classified it:
   a plain in-scope call, a [::]-path call, a method
   call on a receiver expression, or a bare place
   (a named or field future).  The registry
   [await_kind] field carries the same value. *)
let await_kind occurrence =
  let masked = mask_literals (receiver_text occurrence) in
  let s = trim masked in
  let n = String.length s in
  if n = 0 then "other"
  else if s.[n - 1] <> ')' then "place"
  else
    let rec matching i depth =
      if i < 0 then -1
      else if s.[i] = ')' || s.[i] = ']' || s.[i] = '}' then
        matching (i - 1) (depth + 1)
      else if s.[i] = '(' || s.[i] = '[' || s.[i] = '{' then
        if depth = 1 then i else matching (i - 1) (depth - 1)
      else matching (i - 1) depth
    in
    let open_paren = matching (n - 1) 0 in
    if open_paren < 0 then "other"
    else
      let before = trim (String.sub s 0 open_paren) in
      let m = String.length before in
      let rec leaf_start i =
        if i > 0 && (is_ident_char before.[i - 1] || before.[i - 1] = ':')
        then leaf_start (i - 1)
        else i
      in
      let start = leaf_start m in
      let callee = String.sub before start (m - start) in
      let pre = trim (String.sub before 0 start) in
      if ends_with pre "." then "method-call"
      else if contains callee "::" then "path-call"
      else if pre = "" then "plain-call"
      else "other"

(* The receiver leaf: the callee's last [::] segment
   ([make_session_and_context], [lock] for
   [tracker.lock().await]), or the place's last field
   ([idp_identity] for [request.idp_identity]). *)
let receiver_leaf occurrence =
  let masked = mask_literals (receiver_text occurrence) in
  let s = trim masked in
  let n = String.length s in
  if n = 0 then ""
  else if s.[n - 1] = ')' then
    let rec matching i depth =
      if i < 0 then -1
      else if s.[i] = ')' || s.[i] = ']' || s.[i] = '}' then
        matching (i - 1) (depth + 1)
      else if s.[i] = '(' || s.[i] = '[' || s.[i] = '{' then
        if depth = 1 then i else matching (i - 1) (depth - 1)
      else matching (i - 1) depth
    in
    let open_paren = matching (n - 1) 0 in
    if open_paren < 0 then ""
    else
      let before = trim (String.sub s 0 open_paren) in
      let m = String.length before in
      let rec leaf_start i =
        if i > 0 && is_ident_char before.[i - 1] then leaf_start (i - 1)
        else i
      in
      let start = leaf_start m in
      String.sub before start (m - start)
  else
    let rec leaf_start i =
      if i > 0 && is_ident_char s.[i - 1] then leaf_start (i - 1)
      else i
    in
    let start = leaf_start n in
    String.sub s start (n - start)

(* This family: a tuple, [mut]-identifier or struct
   pattern bound from an [.await] tail, optionally
   fallible.  A plain-identifier await binding, a
   destructure of a synchronous value and an await
   buried inside the initializer ([.await.expect(..)])
   are all rejected. *)
let is_await_pattern occurrence =
  has_await_tail occurrence
  && (pattern_kind occurrence = "tuple"
      || pattern_kind occurrence = "mut-ident"
      || pattern_kind occurrence = "struct")

let is_plain_call occurrence = await_kind occurrence = "plain-call"
let is_method_call occurrence = await_kind occurrence = "method-call"
let is_path_call occurrence = await_kind occurrence = "path-call"
let is_place occurrence = await_kind occurrence = "place"

(* A [lock().await] guard: the [mut] binding is the
   held mutex, dropped at scope end (26). *)
let is_lock_guard occurrence = receiver_leaf occurrence = "lock"

let is_session_pair occurrence =
  receiver_leaf occurrence = "make_session_and_context"
  || receiver_leaf occurrence = "make_session_and_context_with_rx"

let count_where pred occurrences =
  List.length (List.filter pred occurrences)

let count_pattern_kind name occurrences =
  count_where (fun o -> o.pattern_kind = name) occurrences

let count_await_kind name occurrences =
  count_where (fun o -> o.await_kind = name) occurrences

let count_context name occurrences =
  count_where (fun o -> o.context = name) occurrences

let count_terminator name occurrences =
  count_where (fun o -> o.terminator = name) occurrences

let count_receiver_leaf name occurrences =
  count_where (fun o -> receiver_leaf o = name) occurrences

let count_test_source occurrences =
  count_where is_test_source occurrences

let count_single_line occurrences =
  count_where is_single_line occurrences

let count_mutable occurrences = count_where is_mutable occurrences

let count_tuple_pattern occurrences =
  count_where is_tuple_pattern occurrences

let count_struct_pattern occurrences =
  count_where is_struct_pattern occurrences

let count_await_pattern occurrences =
  count_where is_await_pattern occurrences

let count_fallible occurrences = count_where is_fallible occurrences

let count_plain_call occurrences = count_where is_plain_call occurrences

let count_method_call occurrences =
  count_where is_method_call occurrences

let count_path_call occurrences = count_where is_path_call occurrences
let count_place occurrences = count_where is_place occurrences
let count_lock_guard occurrences = count_where is_lock_guard occurrences

let count_session_pair occurrences =
  count_where is_session_pair occurrences

let count_mutable_element occurrences =
  count_where has_mutable_element occurrences

let count_discard_element occurrences =
  count_where has_discard_element occurrences

let count_rest_field occurrences =
  count_where has_rest_field occurrences

(* Every registry [pattern_kind] / [await_kind]
   agrees with the kind derived from the bodied
   text. *)
let count_pattern_kind_agree occurrences =
  count_where
    (fun o -> pattern_kind o = o.pattern_kind)
    occurrences

let count_await_kind_agree occurrences =
  count_where (fun o -> await_kind o = o.await_kind) occurrences

let find ~source ~line occurrences =
  List.find_opt
    (fun o -> o.source = source && o.line = line)
    occurrences
