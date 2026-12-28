(* Completeness deepening round 77 (2026-12-26, tools
   line): body-level surface opened in round 30
   (primary-lens total 64,250; rounds 30-76 bodied
   predicate/error/panic/runtime macros, loop
   transfer, async move blocks, the whole [return]
   lens and let families through the remaining
   path-call bindings of round 76, 40,065 remaining);
   this round bodies the next coherent family at the
   registered round size, the explicit-
   disambiguation let bindings rounds 75-76 expressly
   deferred -- [let x = Arc::clone(&value);]
   reference-count construction (257, the [::clone]
   leaf excluded from both path-call rounds) and let
   bindings whose initializer carries a top-level
   turbofish [::<...>] explicit type argument (185,
   the turbofish path calls likewise excluded), 442
   occurrences.  Both forms spell out what inference
   or method resolution would otherwise leave
   implicit: [Arc::clone] names the reference-count
   construction instead of a deep [Clone] of the
   pointee, and a turbofish names the type a generic
   callee produces instead of letting the binding
   context infer it.  Neither form decides anything
   by itself: the clone shares exactly the allocation
   it was given and the turbofish only fixes the type
   of the value the callee already produced, so an
   absent session, gate, credential or sandbox entry
   is never defaulted into existence by the binding.
   Masked census as in round 30 (string/comment/
   char-literal masked for detection, original text
   kept for verbatim excerpts; 636 files, reproducing
   round 30's [let] 21,822, [if let] 1,036,
   [while let] 56 and [let mut] 2,851 exactly as
   census checks); if-let / while-let / let-chain
   heads excluded from this family as in earlier
   rounds, and a discard, type-ascribed or
   constructor pattern, a method-tail [value.clone()]
   (round 51), a bare [clone(value)], a non-[Arc]
   [::clone] path (none occurs), a turbofish nested
   only inside a closure, async block or argument
   list (25 further statement bindings, left to the
   closure/async families), a string merely
   mentioning either form and a let-else form are not
   this family.  The [Arc::clone] form occurs 257
   times as a statement binding and the top-level-
   turbofish form 185 times; none was already bodied
   in rounds 40-76 under another partition (checked
   by source and line against every earlier let
   registry), so this round bodies all 442 and no
   occurrence is deducted twice.  Patterns: plain
   identifier 360 (all 257 clones, 103 turbofish),
   [mut] identifier 71 and tuple 11 (turbofish only).
   Clone paths: [Arc::clone] 253,
   [std::sync::Arc::clone] 4; clone argument by
   reference 229, by value 28.  Turbofish leaves led
   by [collect] 123, [IntoTransport] 12, [channel] 8,
   [HashMap] 7, [BTreeMap] 6; exactly one top-level
   turbofish per turbofish binding.  Bound names led
   by [recorded] 14, [session] 13, [inner] 12,
   [server] 12.  Test-file 252, production-file 190;
   16 of 18 crates carry any: rmcp-client 114,
   codex-mcp 111, core/tools 81, code-mode-host 32,
   core/unified_exec 24, code-mode 15, git-utils 15,
   shell-command 15, code-mode-runtime 14, ext/goal
   5, tools 5, code-mode-protocol 3, file-watcher 3,
   execpolicy 2, file-search 2,
   exec-server-protocol 1 (apply-patch and
   file-system none).  Contexts: after [;] 306, block
   head after [{] 108, after [}] 28.  Terminator [;]
   throughout; 322 single-line, spans total 1,474
   lines, longest 156 (a credential-alias collect in
   shell-command).  Semantics, as Rust defines them.
   [Arc::clone(&value)] increments the strong count
   of the same allocation and binds a second handle
   to it; it does not clone the pointee, does not
   reset any state behind the handle, and the
   argument evaluates first, so a fallible argument
   ([Arc::clone(current.config.as_ref().ok_or_else(
   ..)?)] in codex-mcp/src/runtime/status.rs) binds
   nothing when the config is absent -- fail-closed,
   no default config substituted.  A turbofish fixes
   the generic argument at the call site; the
   initializer still evaluates in full before the
   pattern binds, and collecting into an explicitly
   typed [HashMap]/[Vec] neither adds nor drops
   entries.  Sampled production decisions match the
   bodied texts and fail closed: the network-approval
   handle ([let network_approval =
   Arc::clone(&network_approval)] in
   core/src/tools/network_approval.rs) shares the
   one approval state, never a fresh unapproved or
   pre-approved copy; the execution gate
   ([let execution_gate =
   Arc::clone(&runtime.parallel_execution)] in
   core/src/tools/parallel.rs) shares the one
   parallel-execution gate, so cloned handles cannot
   bypass its limit; the pinned credential store
   ([let pinned_credential_store =
   Arc::clone(pinned_credential_store)] in
   rmcp-client/src/rmcp_client.rs) shares the pinned
   store, never an unpinned fallback; the environment
   sandboxes ([collect::<HashMap<_, _>>()] in
   codex-mcp/src/mcp/mod.rs) collect exactly the
   sandboxes given, keyed as given; no production
   deviation found this round.  This module is the
   shared semantic core; the four sibling registry
   modules body all 442 occurrences semantic 1:1
   (source, line, end_line, pattern_kind, context,
   terminator, binding text verbatim with whitespace
   outside string literals collapsed and comments
   dropped, since collapsing would let a line
   comment swallow the following code):
   codex_core_body_let_explicit_disambiguation_
   semantics.ml (core 105),
   codex_mcp_body_let_explicit_disambiguation_
   semantics.ml (codex-mcp 111),
   codex_rmcp_client_body_let_explicit_
   disambiguation_semantics.ml (rmcp-client 114),
   codex_tools_body_let_explicit_disambiguation_
   semantics.ml (remaining crates 112).
   [pattern] / [binding_name] / [initializer_text]
   split the text at the binding [=], [pattern_kind]
   (agreeing with every registry field) classifies
   the pattern, [callee_path] / [leaf_name] /
   [path_segments] / [argument_count] read an exact
   path call, [is_arc_clone] / [clone_argument_is_ref]
   / [has_top_level_turbofish] / [turbofish_count] /
   [turbofish_leaf] / [family_kind] /
   [is_explicit_disambiguation] / [question_count] /
   [await_count] / [has_closure_argument] read the
   binding's own shape, with string literals (raw
   strings included) masked before any bracket scan
   so a parenthesis, comma or [::<] inside a string
   cannot move a boundary.  Host effects stay with
   the caller via [run]'s check callback.  ococ
   overlap: OCaml has no Rust [Arc::clone] /
   turbofish disambiguation surface to reuse;
   registered only, no replacement.  *)

type explicit_disambiguation_let = {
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

(* The bound name: the plain or [mut] identifier
   itself; empty for a tuple or struct pattern, whose
   elements bind individually. *)
let binding_name occurrence =
  let p = pattern occurrence in
  if is_ident_text p then p
  else if
    starts_with p "mut "
    && is_ident_text (String.sub p 4 (String.length p - 4))
  then String.sub p 4 (String.length p - 4)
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
  else if
    starts_with p "mut "
    && is_ident_text (String.sub p 4 (String.length p - 4))
  then "mut-ident"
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
   ([clone] in [Arc::clone]). *)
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

(* Top-level turbofish positions in the masked
   initializer: [::<] at bracket depth zero.  A
   turbofish nested inside a closure, async block or
   argument list is not this family -- it belongs to
   the enclosing closure/async binding family -- and
   a [::<] inside a string literal is masked away
   before the scan, so a string merely mentioning a
   turbofish cannot qualify a binding. *)
let top_level_turbofish_positions occurrence =
  let s = mask_literals (initializer_text occurrence) in
  let n = String.length s in
  let rec go i depth acc =
    if i >= n then List.rev acc
    else if s.[i] = '(' || s.[i] = '[' || s.[i] = '{' then
      go (i + 1) (depth + 1) acc
    else if s.[i] = ')' || s.[i] = ']' || s.[i] = '}' then
      go (i + 1) (depth - 1) acc
    else if
      depth = 0 && i + 2 < n && String.sub s i 3 = "::<"
    then go (i + 3) depth (i :: acc)
    else go (i + 1) depth acc
  in
  go 0 0 []

let turbofish_count occurrence =
  List.length (top_level_turbofish_positions occurrence)

let has_top_level_turbofish occurrence =
  turbofish_count occurrence >= 1

(* The callee leaf the first top-level turbofish
   disambiguates ([collect] in
   [iter.collect::<Vec<_>>()], [channel] in
   [mpsc::channel::<u8>()]); empty when the binding
   carries no top-level turbofish. *)
let turbofish_leaf occurrence =
  let s = mask_literals (initializer_text occurrence) in
  match top_level_turbofish_positions occurrence with
  | [] -> ""
  | pos :: _ ->
      let rec first i =
        if i > 0 && is_ident_char s.[i - 1] then first (i - 1)
        else i
      in
      let a = first pos in
      String.sub s a (pos - a)

(* The [Arc::clone] form: the initializer is exactly
   one qualified-path call whose leaf is [clone], the
   path is [Arc] or [std::sync::Arc] (253 + 4 across
   the family -- no other [::clone] path occurs), and
   it carries exactly one argument.  A method-tail
   [value.clone()] (round 51), a bare [clone(value)]
   and a multi-argument [Arc::clone(a, b)] are not
   this form. *)
let is_arc_clone occurrence =
  (callee_path occurrence = "Arc::clone"
  || callee_path occurrence = "std::sync::Arc::clone")
  && argument_count occurrence = 1

(* Whether the cloned argument is passed by reference
   ([Arc::clone(&session)], 229 of 257) rather than
   by value ([Arc::clone(client)], 28): either way
   the binding shares the same allocation, it never
   deep-copies the pointee and never invents a fresh
   session, gate or credential store. *)
let clone_argument_is_ref occurrence =
  match path_call_split occurrence with
  | Some (_, masked_args) ->
      starts_with (trim masked_args) "&"
  | None -> false

(* Which explicit-disambiguation form the binding
   carries: ["arc-clone"], ["turbofish"], or [""]
   when neither -- the two forms are disjoint across
   the family (no [Arc::clone] binding carries a
   turbofish, and no turbofish binding is an
   [Arc::clone] call). *)
let family_kind occurrence =
  if is_arc_clone occurrence then "arc-clone"
  else if has_top_level_turbofish occurrence then "turbofish"
  else ""

(* This family: a [let] statement binding a plain,
   [mut] or tuple pattern to an explicit-
   disambiguation initializer -- exactly one
   [Arc::clone] reference-count construction, or an
   initializer carrying a top-level turbofish --
   closed by [;].  These are the two forms the
   path-call partitions of rounds 75-76 expressly
   deferred.  A discard, type-ascribed or constructor
   pattern, a method-tail [value.clone()], a bare
   [clone(value)], a non-[Arc] [::clone] path, a
   nested-only turbofish, a turbofish or [Arc::clone]
   merely mentioned in a string, an [if let] /
   [while let] head and a let-else form are all
   rejected.  The explicit form decides nothing by
   itself: [Arc::clone] shares the allocation it was
   given (a network-approval handle, an execution
   gate, a pinned credential store) and a turbofish
   only fixes the type the callee already produces
   (a collected sandbox map, an excluded-env list);
   neither defaults an absent grant, session or
   credential into existence. *)
(* A let-else tail: the word [else] at bracket
   depth zero in the masked text.  An [else] nested
   inside the initializer (an [if]/[else] expression
   a turbofish collect consumes) does not make the
   binding a let-else. *)
let has_let_else occurrence =
  let s = mask_literals occurrence.text in
  let n = String.length s in
  let rec go i depth =
    if i >= n then false
    else if s.[i] = '(' || s.[i] = '[' || s.[i] = '{' then
      go (i + 1) (depth + 1)
    else if s.[i] = ')' || s.[i] = ']' || s.[i] = '}' then
      go (i + 1) (depth - 1)
    else if
      depth = 0 && i + 4 <= n && String.sub s i 4 = "else"
      && (i = 0 || not (is_ident_char s.[i - 1]))
      && (i + 4 >= n || not (is_ident_char s.[i + 4]))
    then true
    else go (i + 1) depth
  in
  go 0 0

let is_explicit_disambiguation occurrence =
  starts_with occurrence.text "let "
  && ends_with occurrence.text ";"
  && not (has_let_else occurrence)
  && (pattern_kind occurrence = "ident"
     || pattern_kind occurrence = "mut-ident"
     || pattern_kind occurrence = "tuple")
  && family_kind occurrence <> ""

(* How many [?] steps the whole binding carries (20
   across the family, nested inside the initializer
   or as its fallible tail).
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
   carries (3 across the family, nested inside the
   initializer; neither explicit form suspends by
   itself). *)
let await_count occurrence =
  let s = mask_literals occurrence.text in
  let rec go i count =
    if i + 6 > String.length s then count
    else if String.sub s i 6 = ".await" then go (i + 6) (count + 1)
    else go (i + 1) count
  in
  go 0 0

(* A closure or [async move] block passed anywhere in
   the binding (98 bindings carry a [|] anywhere in the
   masked text, chiefly the iterator closures a
   turbofish [collect] consumes; a closure argument
   is a decision the callee may or may not invoke,
   never one already taken). *)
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

let count_explicit_disambiguation occurrences =
  count_where is_explicit_disambiguation occurrences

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

let count_family_kind name occurrences =
  count_where (fun o -> family_kind o = name) occurrences

let count_arc_clone occurrences =
  count_where is_arc_clone occurrences

let count_clone_argument_is_ref occurrences =
  count_where clone_argument_is_ref occurrences

let count_turbofish_leaf name occurrences =
  count_where (fun o -> turbofish_leaf o = name) occurrences

let count_turbofish_count count occurrences =
  count_where (fun o -> turbofish_count o = count) occurrences

let find ~source ~line occurrences =
  List.find_opt
    (fun o -> o.source = source && o.line = line)
    occurrences
