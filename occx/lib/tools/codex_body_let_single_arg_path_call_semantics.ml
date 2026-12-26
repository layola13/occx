(* Completeness deepening round 75 (2026-12-26, tools
   line): body-level surface opened in round 30
   (primary-lens total 64,250; rounds 30-74 bodied
   predicate/error/panic/runtime macros, loop
   transfer, async move blocks, the whole [return]
   lens and let families through the remaining
   zero-argument method-call bindings of round 74,
   40,974 remaining); this round bodies the next
   coherent family at the registered round size, the
   single-argument path-call let bindings
   [let x = Path::callee(arg);] binding a plain
   identifier -- one qualified-path callee (at least
   one [::]), exactly one argument (a trailing comma
   does not make a second), no turbofish, no method
   chain, fallible or [.await] tail, and the
   [::clone] leaf excluded as its own later family
   (the path form [Arc::clone(&value)] is reference-
   count construction, distinct from the clone-tail
   [recv.clone()] bindings of round 51), 453
   occurrences.  The single argument evaluates first,
   in full, the path callee then runs, and the plain
   name binds only after the call completes, so a
   taken invocation id, a downgraded session handle
   or a spawned shutdown task cannot be observed
   half-bound, and an absent grant or exposure is
   decided inside the callee, never defaulted by the
   binding.  Masked census as in round 30
   (string/comment/char-literal masked for detection,
   original text kept for verbatim excerpts; 636
   files, reproducing round 30's [let] 21,822,
   [if let] 1,036, [while let] 56 and [let mut]
   2,851 exactly as census checks); if-let /
   while-let / let-chain heads excluded from this
   family as in earlier rounds, and a [mut], tuple,
   struct, discard or type-ascribed pattern, a bare-
   identifier callee, a macro callee, a zero- or
   multi-argument path call, a turbofish path call,
   a [::clone] leaf, a method chain, a fallible [?]
   tail, an [.await] tail, a let-else form and a
   top-level operator expression around the call are
   not this family.  The shape occurs 1,429 times as
   a statement binding; 976 were already bodied in
   rounds 40-74 under their pattern, constructor,
   combinator or message-extraction partitions, so
   this round bodies the remaining 453 and no
   occurrence is deducted twice (checked by source
   and line against every earlier let registry; the
   [::clone] form occurs a further 257 times, none
   yet bodied, and stays its own family).  Patterns:
   plain identifier 453 throughout.  Callee leaves
   led by [spawn] 98, [allow_any] 52, [for_test] 35,
   [make_mut] 23, [downgrade] 20, [plain] 18,
   [keyring] 15; bound names led by
   [approval_policy] 26, [permission_profile] 26,
   [step_context] 20, [provider] 19, [step] 14.
   Path segments: two 395, three 52, four 3, five
   3.  Test-file 338, production-file 115; 15 of 18
   crates carry any: core/tools 146, codex-mcp 123,
   rmcp-client 70, code-mode-runtime 32,
   code-mode-host 29, core/unified_exec 15, tools
   9, code-mode 8, ext/goal 5, git-utils 5,
   exec-server-protocol 3, file-watcher 3,
   code-mode-protocol 2, file-search 2, apply-patch
   1 (shell-command, execpolicy and file-system
   none).  Contexts: after [;] 338, block head after
   [{] 99, after [}] 16.  Terminator [;]
   throughout; 297 single-line, spans total 1,627
   lines, longest 59.  Semantics, as Rust defines
   them.  A path call resolves the qualified callee
   at compile time, evaluates its single argument
   exactly once, then runs the callee with that
   value; nothing binds on a panic or divergence
   inside the argument or the callee, and a
   [tokio::spawn(async move { .. })] argument is
   moved into the spawned task, never also retained
   by the binding.  Sampled production decisions
   match the bodied texts and fail closed: the
   taken invocation id ([let invocation_id =
   std::mem::take(&mut call.invocation_id)] in
   grpc_session/callbacks.rs) consumes the id
   exactly once and leaves the empty default behind,
   so a replayed callback cannot bind the same id
   twice; the downgraded session handle ([let
   session = Arc::downgrade(self)] in grpc/routing.rs)
   binds a weak handle that never keeps the session
   alive past shutdown; the plain tool name ([let
   name = ToolName::plain(LIST_AGENT_MODELS_TOOL_NAME)]
   in router.rs) binds exactly the constant name,
   with no namespace invented by the binding; no
   production deviation found this round.  This
   module is the shared semantic core; the four
   sibling registry modules body all 453 occurrences
   semantic 1:1 (source, line, end_line,
   pattern_kind, context, terminator, binding text
   verbatim with whitespace outside string literals
   collapsed and comments dropped, since collapsing
   would let a line comment swallow the following
   code): codex_core_body_let_single_arg_path_call_
   semantics.ml (core 161),
   codex_mcp_body_let_single_arg_path_call_
   semantics.ml (codex-mcp 123),
   codex_rmcp_client_body_let_single_arg_path_call_
   semantics.ml (rmcp-client 70),
   codex_tools_body_let_single_arg_path_call_
   semantics.ml (remaining crates 99).
   [pattern] / [binding_name] / [initializer_text]
   split the text at the binding [=], [pattern_kind]
   (agreeing with every registry field) classifies
   the pattern, [callee_path] / [leaf_name] /
   [path_segments] / [argument_count] /
   [is_single_arg_path_call] / [question_count] /
   [await_count] / [has_closure_argument] read the
   binding's own shape, with string literals (raw
   strings included) masked before any bracket scan
   so a parenthesis, comma or [?] inside a string
   cannot move the argument boundary.  Host effects
   stay with the caller via [run]'s check callback.
   ococ overlap: OCaml qualified calls are module-
   path applications with no Rust associated-
   function / path-resolution surface to reuse;
   registered only, no replacement.  *)

type single_arg_path_call_let = {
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
   separators visible: [["remote", "docs"]] is two
   arguments, not one masked comma. *)
let mask_placeholders s = mask_literals_gen ~placeholder:true s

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

(* The bound name: the plain identifier itself; empty
   for any other pattern, whose elements bind
   individually or not at all. *)
let binding_name occurrence =
  let p = pattern occurrence in
  if is_ident_text p then p else ""

let is_mutable occurrence = starts_with (pattern occurrence) "mut "

(* The pattern kind, derived as the census classified
   it; the registry [pattern_kind] field carries the
   same value. *)
let pattern_kind occurrence =
  let p = pattern occurrence in
  if p = "_" then "discard"
  else if starts_with p "(" then "tuple"
  else if starts_with p "[" then "slice"
  else if starts_with p "mut " then "mut-ident"
  else if is_ident_text p then "ident"
  else if contains p "{" then "struct"
  else if contains p ":" then "typed"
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

(* Split a masked initializer that is exactly one
   path call [Path::callee(args)] into callee path
   and the masked argument text; [None] when the
   initializer is anything else -- a bare-identifier
   or macro callee, a turbofish callee, a method
   chain, a fallible [?] or [.await] tail, a
   top-level operator around the call and a string
   merely mentioning a path call all fail the split,
   because the call's closing parenthesis must be
   the initializer's last character. *)
let path_call_split occurrence =
  let s = trim (mask_placeholders (initializer_text occurrence)) in
  let n = String.length s in
  let rec ident_end i =
    if i < n && is_ident_char s.[i] then ident_end (i + 1) else i
  in
  let rec path_end i segments =
    let j = ident_end i in
    if j = i || not (is_ident_text (String.sub s i (j - i)))
    then None
    else if j + 2 < n && String.sub s j 2 = "::" && s.[j + 2] <> '<'
    then path_end (j + 2) (segments + 1)
    else Some (j, segments)
  in
  match path_end 0 1 with
  | None -> None
  | Some (_, 1) -> None
  | Some (j, _) ->
      let k =
        let rec skip i =
          if i < n && s.[i] = ' ' then skip (i + 1) else i
        in
        skip j
      in
      if k >= n || s.[k] <> '(' || not (ends_with s ")") then None
      else
        let rec close i depth =
          if i >= n then -1
          else if s.[i] = '(' then close (i + 1) (depth + 1)
          else if s.[i] = ')' then
            if depth = 1 then i else close (i + 1) (depth - 1)
          else close (i + 1) depth
        in
        if close k 0 <> n - 1 then None
        else
          Some
            ( String.sub s 0 j,
              String.sub s (k + 1) (n - k - 2) )

let callee_path occurrence =
  match path_call_split occurrence with
  | Some (path, _) -> path
  | None -> ""

(* The callee leaf: the segment after the last [::]
   ([spawn] in [tokio::spawn]). *)
let leaf_name occurrence =
  let path = callee_path occurrence in
  let n = String.length path in
  let rec last i =
    if i + 1 >= n then None
    else if String.sub path i 2 = "::" then
      match last (i + 2) with
      | Some _ as found -> found
      | None -> Some i
    else last (i + 1)
  in
  match last 0 with
  | Some i -> String.sub path (i + 2) (n - i - 2)
  | None -> path

let path_segments occurrence =
  let path = callee_path occurrence in
  if path = "" then 0
  else
    let rec go i count =
      if i + 1 >= String.length path then count
      else if String.sub path i 2 = "::" then go (i + 2) (count + 1)
      else go (i + 1) count
    in
    go 0 1

(* How many arguments the path call carries, counted
   on the masked argument text: top-level commas
   separate arguments, a trailing comma does not add
   one, commas inside a turbofish [::<..>] group or
   any bracket do not separate, and string literals
   mask to an [S] placeholder so a string argument
   still counts, and two string arguments keep their
   separating comma. *)
let argument_count occurrence =
  match path_call_split occurrence with
  | None -> 0
  | Some (_, masked_args) ->
      let trimmed = trim masked_args in
      let body =
        if ends_with trimmed "," then
          trim (String.sub trimmed 0 (String.length trimmed - 1))
        else trimmed
      in
      if body = "" then 0
      else
        let n = String.length body in
        let rec skip_turbofish i depth =
          if i >= n then i
          else if body.[i] = '<' then skip_turbofish (i + 1) (depth + 1)
          else if body.[i] = '>' then
            if depth = 1 then i + 1
            else skip_turbofish (i + 1) (depth - 1)
          else skip_turbofish (i + 1) depth
        in
        let rec go i depth count =
          if i >= n then count
          else if body.[i] = '(' || body.[i] = '[' || body.[i] = '{'
          then go (i + 1) (depth + 1) count
          else if body.[i] = ')' || body.[i] = ']' || body.[i] = '}'
          then go (i + 1) (depth - 1) count
          else if
            depth = 0 && i + 2 < n && String.sub body i 3 = "::<"
          then go (skip_turbofish (i + 2) 0) depth count
          else if body.[i] = ',' && depth = 0 then
            go (i + 1) depth (count + 1)
          else go (i + 1) depth count
        in
        go 0 0 1

(* This family: a [let] statement binding a plain
   identifier to exactly one single-argument path
   call whose leaf is not [clone], closed by [;].  A
   [mut], tuple, struct, discard or type-ascribed
   pattern, a bare-identifier or macro callee, a
   zero- or multi-argument path call, a turbofish
   path call, a [::clone] leaf, a method chain, a
   fallible [?] tail, an [.await] tail, a let-else
   form, a top-level operator around the call and a
   string merely mentioning a path call are all
   rejected.  The argument evaluates in full before
   the callee runs, so a [std::mem::take] leaves the
   default behind exactly once and no name binds a
   value the callee did not produce. *)
let is_single_arg_path_call occurrence =
  starts_with occurrence.text "let "
  && ends_with occurrence.text ";"
  && pattern_kind occurrence = "ident"
  && callee_path occurrence <> ""
  && leaf_name occurrence <> "clone"
  && argument_count occurrence = 1

(* How many [?] steps the whole binding carries (22
   across the family, nested inside the argument;
   the call itself admits no propagation step).
   Counted on the masked text so a string mentioning
   [?] does not count. *)
let question_count occurrence =
  let s = mask_literals occurrence.text in
  let rec go i count =
    if i >= String.length s then count
    else if s.[i] = '?' then go (i + 1) (count + 1)
    else go (i + 1) count
  in
  go 0 0

(* How many [.await] suspensions the whole binding
   carries (87 across the family, nested inside the
   argument -- chiefly the [async move] bodies handed
   to [tokio::spawn]; the call itself never suspends,
   which is what separates this family from the
   await families). *)
let await_count occurrence =
  let s = mask_literals occurrence.text in
  let rec go i count =
    if i + 6 > String.length s then count
    else if String.sub s i 6 = ".await" then go (i + 6) (count + 1)
    else go (i + 1) count
  in
  go 0 0

(* A closure or [async move] block passed anywhere in
   the binding (84 across the family: a closure or
   future argument is a decision the callee may or
   may not invoke, never one already taken). *)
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

let count_leaf_name name occurrences =
  count_where (fun o -> leaf_name o = name) occurrences

let count_path_segments segments occurrences =
  count_where (fun o -> path_segments o = segments) occurrences

let count_test_source occurrences =
  count_where is_test_source occurrences

let count_single_line occurrences =
  count_where is_single_line occurrences

let count_mutable occurrences = count_where is_mutable occurrences

let count_single_arg_path_call occurrences =
  count_where is_single_arg_path_call occurrences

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
