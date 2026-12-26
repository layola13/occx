(* Completeness deepening round 74 (2026-12-26, tools
   line): body-level surface opened in round 30
   (primary-lens total 64,250; rounds 30-73 bodied
   predicate/error/panic/runtime macros, loop
   transfer, async move blocks, the whole [return]
   lens and let families through the patterned
   plain-identifier call bindings of round 73, 41,519
   remaining); this round bodies the next coherent
   family at the registered round size, the remaining
   zero-argument method-call let bindings
   [let x = recv.method();] outside the round 69
   plain-identifier-pattern / plain-identifier-
   receiver partition -- one zero-argument method
   call, no turbofish, binding a plain identifier
   (receiver then necessarily a call, field, index,
   path, literal or mixed chain), a [mut] identifier,
   a tuple pattern or a struct pattern, 545
   occurrences, closing the plain zero-argument
   method-call bindings (the turbofish form
   [recv.collect::<Vec<_>>()] stays its own later
   family).  The receiver place is evaluated first
   (including every call, field load or index inside
   the chain), autoref/autoderef then selects the
   method, and the pattern matches only after the
   call completes, so an approval policy, a catalog
   exposure or a taken additional-permissions record
   cannot be observed half-bound, and an absent
   grant or exposure is decided inside the receiver
   chain, never defaulted by the binding.  Masked
   census as in round 30 (string/comment/char-literal
   masked for detection, original text kept for
   verbatim excerpts; 636 files, reproducing round
   30's [let] 21,822, [if let] 1,036 and [while let]
   56 exactly as census checks); if-let / while-let /
   let-chain heads excluded from this family as in
   earlier rounds, and a plain identifier pattern on
   a plain identifier receiver (round 69), a type
   ascription, a discard pattern, a plain or path
   callee, a macro callee, an argument-carrying
   method call, a turbofish method call, a fallible
   [?] tail, an [.await] tail, a let-else form and a
   top-level operator expression around the call are
   not this family.  The shape occurs 2,492 times as
   a statement binding; 1,947 were already bodied in
   rounds 40-73 under their pattern, clone-tail,
   combinator, message-extraction or round 69
   partitions, so this round bodies the remaining
   545 and no occurrence is deducted twice (checked
   by source and line against every earlier
   registry).  Patterns: plain identifier 375, [mut]
   identifier 133, tuple 36, struct 1.  Receivers:
   call chain 279, plain identifier 123 (only under
   a [mut]/tuple/struct pattern), field chain 109,
   string/byte-string literal 18, index 8, mixed
   call/field chain 6, path 2.  Bound names led by
   [cursor] 21, [tool_name] 13, [bytes] 11,
   [builder] 11, [path] 9; method leaves led by
   [to_string] 59, [collect] 27, [add_subscriber]
   23, [walk] 22, [abs] 21.  Test-file 200,
   production-file 345; all 18 crates carry any:
   core/tools 168, codex-mcp 81, rmcp-client 61,
   shell-command 48, code-mode-runtime 30,
   file-watcher 29, git-utils 27, core/unified_exec
   26, apply-patch 12, code-mode 12, ext/goal 11,
   code-mode-host 10, tools 10, file-search 9,
   code-mode-protocol 4, exec-server-protocol 3,
   execpolicy 3, file-system 1.  Contexts: after
   [;] 361, block head after [{] 125, after [}] 57,
   after an attribute 2.  Terminator [;] throughout;
   457 single-line, spans total 1,096 lines, longest
   74.  Semantics, as Rust defines them.  A method
   call evaluates its receiver expression exactly
   once, in full, before the method body runs with
   that value (or a reference to it) as [self]; with
   no arguments there is no second evaluation order
   to observe, a [take()] receiver therefore leaves
   [None] behind exactly once, and nothing binds on
   a panic or divergence inside the receiver chain
   or the method itself.  Sampled production
   decisions match the bodied texts and fail closed:
   the approvals policy binding ([let policy =
   ctx.review_context.turn().approval_policy()] in
   approvals.rs) binds the turn's actual policy, and
   a sandbox-override write-stdin request under
   [AskForApproval::Never] without preapproval is
   rejected before any prompt; the unified-exec
   additional-permissions binding ([let
   requested_additional_permissions =
   args.additional_permissions.take()] in
   preparation.rs) consumes the request exactly
   once, and an unpreapproved override under a
   policy that rejects prompts is an error before
   any command runs; the MCP resource exposure
   binding ([let exposure =
   mcp.config().mcp_server_catalog.exposure()] in
   list_mcp_resources.rs) binds the catalog's
   computed exposure, never a default-visible
   fallback; no production deviation found this
   round.  This module is the shared semantic core;
   the four sibling registry modules body all 545
   occurrences semantic 1:1 (source, line, end_line,
   pattern_kind, context, terminator, binding text
   verbatim with whitespace outside string literals
   collapsed and comments dropped, since collapsing
   would let a line comment swallow the following
   code): codex_core_body_let_remaining_zero_arg_
   method_call_semantics.ml (core 194),
   codex_mcp_body_let_remaining_zero_arg_method_
   call_semantics.ml (codex-mcp 81),
   codex_rmcp_client_body_let_remaining_zero_arg_
   method_call_semantics.ml (rmcp-client 61),
   codex_tools_body_let_remaining_zero_arg_method_
   call_semantics.ml (remaining crates 209).
   [pattern] / [binding_name] / [initializer_text]
   split the text at the binding [=], [pattern_kind]
   (agreeing with every registry field) classifies
   the pattern, [method_name] / [receiver_kind] /
   [is_remaining_zero_arg_method_call] /
   [question_count] / [await_count] /
   [has_closure_argument] read the binding's own
   shape, with string literals (raw strings
   included) masked before any bracket scan so a
   parenthesis or [?] inside a string cannot move
   the tail boundary.  Host effects stay with the
   caller via [run]'s check callback.  ococ overlap:
   OCaml method calls are object syntax
   ([obj#method]) with no Rust receiver/autoref
   surface to reuse; registered only, no
   replacement.  *)

type remaining_zero_arg_method_call_let = {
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
   a bracket or [?] inside a string receiver cannot
   move a boundary scan.  Raw strings ([r#".."#],
   [br#".."#], and the hashless [r".."] form) are
   masked whole -- their payloads carry quotes and
   braces that would otherwise split the scan -- and
   char literals of the ['x'] form are masked whole,
   lifetimes are not. *)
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
   itself; empty for a tuple or struct pattern, whose
   elements bind individually. *)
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
  if p = "_" then "discard"
  else if starts_with p "(" then "tuple"
  else if starts_with p "[" then "slice"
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

(* The masked initializer with whitespace removed, so
   a chain split across lines ([recv\n .method()])
   reads as one shape and a string receiver masks to
   a leading [.]. *)
let compact_initializer occurrence =
  let s = mask_literals (initializer_text occurrence) in
  let buf = Buffer.create (String.length s) in
  String.iter
    (fun c ->
      if c <> ' ' && c <> '\n' && c <> '\t' then Buffer.add_char buf c)
    s;
  Buffer.contents buf

(* Split a compact initializer ending in [.method()]
   into receiver and method leaf; [None] when it does
   not end in a zero-argument method call (an
   argument-carrying call, a turbofish call, a plain
   or path callee and a [?] / [.await] tail all end
   differently). *)
let method_split occurrence =
  let s = compact_initializer occurrence in
  let n = String.length s in
  if n < 4 || not (ends_with s "()") then None
  else
    let rec ident_start i =
      if i >= 0 && is_ident_char s.[i] then ident_start (i - 1)
      else i + 1
    in
    let start = ident_start (n - 3) in
    if start > n - 3 || start = 0 || s.[start - 1] <> '.' then None
    else
      let method_name = String.sub s start (n - 2 - start) in
      if not (is_ident_text method_name) then None
      else Some (String.sub s 0 (start - 1), method_name)

let method_name occurrence =
  match method_split occurrence with
  | Some (_, name) -> name
  | None -> ""

(* The receiver shape, derived as the census
   classified it: a call chain ([recv.make().build()]),
   a plain identifier ([recv.build()] under a
   [mut]/tuple/struct pattern), a field chain
   ([config.catalog.exposure()]), a string or
   byte-string literal (masked to a leading [.]), an
   index ([history[1..].to_vec()]), a path
   ([u32::MAX.to_le_bytes()]) or a mixed call/field
   chain ([mcp.config().catalog.exposure()]). *)
let receiver_kind occurrence =
  match method_split occurrence with
  | None -> ""
  | Some (receiver, _) ->
      if receiver = "" then "literal"
      else if is_ident_text receiver then "ident"
      else if ends_with receiver ")" then "call"
      else if ends_with receiver "]" then "index"
      else if
        let rec field i =
          i >= String.length receiver
          || ((is_ident_char receiver.[i] || receiver.[i] = '.')
             && field (i + 1))
        in
        field 0 && contains receiver "."
        && not (starts_with receiver ".")
      then "field"
      else if
        contains receiver "::"
        && (let rec path i =
              i >= String.length receiver
              || ((is_ident_char receiver.[i] || receiver.[i] = ':')
                 && path (i + 1))
            in
            path 0)
      then "path"
      else "mixed"

(* A top-level operator, fallible step, suspension or
   keyword form anywhere in the masked initializer,
   outside every bracket and outside a turbofish
   [::<..>] group: the call must be the whole
   initializer, not one operand of a larger expression
   ([ready && recv.method()], [!recv.is_empty()],
   [recv.method()?], [recv.method().await] and
   [recv.len() as u64] are not this family). *)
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
        [ '+'; '-'; '*'; '/'; '%'; '<'; '>'; '&'; '|'; '^'; '!'; '?';
          ':' ]
    then true
    else if
      word_at i "as" || word_at i "if" || word_at i "match"
      || word_at i "move" || word_at i "async"
      || word_at i "return" || word_at i "await"
    then true
    else go (i + 1) depth
  in
  go 0 0

(* This family: a [let] statement whose initializer
   is exactly one zero-argument method call without
   turbofish, closed by [;], outside the round 69
   plain-identifier-pattern / plain-identifier-
   receiver partition.  A type ascription, a discard
   pattern, a plain or path callee, a macro callee,
   an argument-carrying or turbofish method call, a
   fallible [?] tail, an [.await] tail, a let-else
   form, a top-level operator around the call and a
   string merely mentioning a method call are all
   rejected.  The receiver chain is evaluated in
   full before the method runs, so a [take()] leaves
   [None] behind exactly once and no pattern binds a
   value the call did not produce. *)
let is_remaining_zero_arg_method_call occurrence =
  starts_with occurrence.text "let "
  && ends_with occurrence.text ";"
  && (pattern_kind occurrence = "ident"
     || pattern_kind occurrence = "mut-ident"
     || pattern_kind occurrence = "tuple"
     || pattern_kind occurrence = "struct")
  && method_name occurrence <> ""
  && not
       (pattern_kind occurrence = "ident"
       && receiver_kind occurrence = "ident")
  && not (has_top_level_operator occurrence)

(* How many [?] steps the whole binding carries (3
   across the family, nested inside a receiver
   argument; the call itself admits no propagation
   step).  Counted on the masked text so a string
   mentioning [?] does not count. *)
let question_count occurrence =
  let s = mask_literals occurrence.text in
  let rec go i count =
    if i >= String.length s then count
    else if s.[i] = '?' then go (i + 1) (count + 1)
    else go (i + 1) count
  in
  go 0 0

(* How many [.await] suspensions the whole binding
   carries (2 across the family, nested inside
   receiver arguments; the call itself never
   suspends, which is what separates this family
   from the await families). *)
let await_count occurrence =
  let s = mask_literals occurrence.text in
  let rec go i count =
    if i + 6 > String.length s then count
    else if String.sub s i 6 = ".await" then go (i + 6) (count + 1)
    else go (i + 1) count
  in
  go 0 0

(* A closure or [async move] block passed anywhere in
   the binding (41 across the family: a closure
   argument inside the receiver chain is a decision
   the callee may or may not invoke, never one
   already taken). *)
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

let count_method_name name occurrences =
  count_where (fun o -> method_name o = name) occurrences

let count_receiver_kind name occurrences =
  count_where (fun o -> receiver_kind o = name) occurrences

let count_test_source occurrences =
  count_where is_test_source occurrences

let count_single_line occurrences =
  count_where is_single_line occurrences

let count_mutable occurrences = count_where is_mutable occurrences

let count_remaining_zero_arg_method_call occurrences =
  count_where is_remaining_zero_arg_method_call occurrences

let count_closure_argument occurrences =
  count_where has_closure_argument occurrences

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
