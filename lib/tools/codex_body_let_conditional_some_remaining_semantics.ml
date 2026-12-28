(* Completeness deepening round 80 (2026-12-26, tools
   line): body-level surface opened in round 30
   (primary-lens total 64,250; rounds 30-79 bodied
   predicate/error/panic/runtime macros, loop
   transfer, async move blocks, the whole [return]
   lens and let families through the conditional
   [Some]-pattern method-call heads of round 79,
   38,707 remaining); this round bodies every
   remaining conditional [Some(<name>)] /
   [Some(mut <name>)] let head, 441 occurrences,
   closing that pattern surface.  Only the binding
   head is bodied -- the text runs from [let] to
   the then-block [{], the chain [&&] or the
   match-guard [=>] that follows the scrutinee,
   never the guarded block itself, whose inner
   occurrences stay in their own lens remainders,
   as do the [if] / [while] lens heads themselves.
   The scrutinee evaluates first, in full; the
   name binds only on [Some], and only inside the
   guarded block (or the rest of the chain): a
   [None] -- no permission profile resolved, no
   policy rejection reason, no guardian or session
   host decision, no EMA lease -- takes the else
   path, ends the [while] loop or short-circuits
   the chain, and can never leave a half-bound
   name, a default grant or a fabricated decision
   behind; a fallible [?] tail propagates its
   error before any binding at all.  Masked census
   as in round 30 (string/comment/char-literal
   masked for detection, original text kept for
   verbatim excerpts; 636 files, reproducing round
   30's [let] 21,822, [if let] 1,036, [while let]
   56 and [let mut] 2,851 exactly as census
   checks).  The conditional [Some(<ident>)] /
   [Some(mut <ident>)] heads occur 953 times
   (if-let, while-let and let-chain contexts);
   round 79 bodied 475 method-call heads and 15
   further method-call heads already lay on the
   same line as an earlier conditional-initializer
   statement span, so they were not deducted
   twice.  Of the 463 heads round 79's partition
   left, 22 more lay on the same line as such a
   statement span (place or reference 18, plain
   call 2, [.await] tail 2) and are likewise not
   re-bodied here; the remaining 441 are this
   round, checked by source and line against every
   earlier let registry so no occurrence is
   deducted twice.  Two heads round 79's
   terminators misread are corrected here, not
   silently absorbed: a match-guard method-call
   head closed by [=>] (rmcp-client
   http_client_adapter.rs:1310, counted as a place
   scrutinee there) and a [tokio::select!] macro
   scrutinee (core unified_exec
   process_manager.rs:768, counted as a place
   there); both are bodied now under their true
   scrutinee kinds, so the 953 partition still
   reconciles exactly.  A nested, tuple, struct,
   discard, type-ascribed or [Ok]/[Err] pattern, a
   string-literal scrutinee, a macro callee in
   call form, a top-level operator in or around
   the scrutinee, a method-call scrutinee closed
   by a then-block or chain [&&] (round 79's
   family) and a statement [let Some(..) = ..;]
   are not this family.  Scrutinee kinds:
   place-ref 316, plain-call 58, [.await] tail 27,
   path-call 21, [?] tail 17, macro-call 1,
   method-call guard 1.  Contexts: if-let 366,
   let-chain 50, while-let 25; terminators
   then-block 372, chain-and 68, guard-arrow 1.
   Patterns: [Some(<ident>)] 436, [Some(mut
   <ident>)] 5.  Place forms: ident 200, reference
   76, field 30, ref-mut 10.  Plain/path argument
   counts: zero 5, one 43, two 22, three 3, four
   6.  Callee leaves led by [var_os] 9, [next] 6,
   [join_next] / [run_git_command_with_timeout] /
   [map_err] 4; bound names led by [path] 15,
   [value] 10, [description] 8.  Test-file 72,
   production-file 369; all 18 crates carry any:
   rmcp-client 111, core/tools 85, codex-mcp 72,
   shell-command 35, git-utils 30,
   code-mode-runtime 22, core/unified_exec 19,
   tools 15, ext/goal 12, code-mode-host 11,
   apply-patch 6, code-mode 5, execpolicy 4,
   file-watcher 4, code-mode-protocol 3,
   exec-server-protocol 3, file-search 2,
   file-system 2.  322 single-line, spans total
   689 lines, longest 16.  Semantics, as Rust
   defines them.  The scrutinee evaluates in full
   -- a place read or borrowed as it stands, a
   callee run with its arguments left to right, a
   future awaited, a fallible step propagated, a
   [select!] race resolved -- and the [Some]
   pattern then matches the resulting [Option]:
   on [Some] the payload binds for the guarded
   block only, on [None] nothing binds and control
   never enters the block; there is no defaulting,
   widening or re-reading by the binding.
   Sampled production decisions match the bodied
   texts and fail closed: the permission profile
   ([let Some(permission_profile) =
   permission_profile] in
   codex-mcp/src/connection_manager.rs) attaches
   sandbox metadata only when a profile actually
   resolved for the server; the policy rejection
   reason ([let Some(reason) =
   prompt_is_rejected_by_policy(..)] in
   core/src/tools/approvals.rs) rejects the prompt
   only when policy names a reason, otherwise
   approval proceeds to its next gate, never to a
   fabricated approval; the guardian decision
   ([let Some(decision) =
   self.request_guardian_approval(..).await], same
   file) is taken only when the guardian actually
   decides, otherwise the user prompt runs; the
   session host decision ([let Some(decision) =
   self.session_host_decision(&key).await] in
   core/src/tools/network_approval.rs) returns
   only a recorded decision, otherwise policy
   denial and approval flow decide; the EMA lease
   ([let Some(lease) = ..lease_account_oauth_
   grant().await.map_err(..)?] in
   codex-mcp/src/ema_token_source.rs) binds only
   a lease actually granted, a credential read
   failure propagating as an error before any
   binding; no production deviation found this
   round.  This module is the shared semantic
   core; the four sibling registry modules body
   all 441 occurrences semantic 1:1 (source, line,
   end_line, pattern_kind, scrutinee_kind,
   context, terminator, head text verbatim with
   whitespace outside string literals collapsed
   and comments dropped, since collapsing would
   let a line comment swallow the following code):
   codex_core_body_let_conditional_some_remaining_
   semantics.ml (core 104),
   codex_mcp_body_let_conditional_some_remaining_
   semantics.ml (codex-mcp 72),
   codex_rmcp_client_body_let_conditional_some_
   remaining_semantics.ml (rmcp-client 111),
   codex_tools_body_let_conditional_some_
   remaining_semantics.ml (remaining crates 154).
   [pattern] / [binding_name] / [scrutinee_text]
   split the text at the binding [=],
   [pattern_kind] and [scrutinee_kind] (agreeing
   with every registry field) classify the head,
   [place_kind] / [leaf_name] / [argument_count] /
   [is_conditional_some_remaining] /
   [question_count] / [await_count] /
   [has_closure_argument] read the head's own
   shape, with string literals (raw strings
   included) masked before any bracket scan so a
   parenthesis, comma or [?] inside a string
   cannot move a boundary.  Host effects stay with
   the caller via [run]'s check callback.  ococ
   overlap: OCaml [match] on an [option] is the
   nearest surface, but it has no Rust borrow,
   let-chain short-circuit or match-guard
   semantics to reuse; registered only, no
   replacement.  *)

type conditional_some_remaining_let = {
  source : string;
  line : int;
  end_line : int;
  pattern_kind : string;
  scrutinee_kind : string;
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
   separators visible and a string-literal receiver
   reads as the bare placeholder [S], which this
   family rejects. *)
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

(* The bound name: the identifier inside the [Some]
   pattern, [mut] stripped; empty for any other
   pattern, which this family rejects. *)
let binding_name occurrence =
  let p = pattern occurrence in
  let inner =
    if starts_with p "Some(" && ends_with p ")" then
      trim (String.sub p 5 (String.length p - 6))
    else ""
  in
  if is_ident_text inner then inner
  else if
    starts_with inner "mut "
    && is_ident_text (String.sub inner 4 (String.length inner - 4))
  then String.sub inner 4 (String.length inner - 4)
  else ""

let is_mutable occurrence =
  let p = pattern occurrence in
  starts_with p "Some(mut " || starts_with p "Some( mut "

(* The pattern kind, derived as the census classified
   it; the registry [pattern_kind] field carries the
   same value.  Only the two [Some] identifier forms
   are this family. *)
let pattern_kind occurrence =
  if binding_name occurrence = "" then "other"
  else if is_mutable occurrence then "some-mut-ident"
  else "some-ident"

(* The scrutinee between [=] and the head terminator
   (the then-block [{] or chain [&&] is not part of
   the bodied text). *)
let scrutinee_text occurrence =
  match binding_eq occurrence with
  | Some eq ->
      let len = String.length occurrence.text in
      trim (String.sub occurrence.text (eq + 1) (len - eq - 1))
  | None -> ""

(* A top-level operator in a masked receiver: a
   binary or cast operator at bracket depth zero.
   Operators nested inside a call, index, closure or
   block in the receiver do not count; a leading
   unary [&] / [*] / [!] is the reference, deref or
   not receiver form, a turbofish [::<..>] group is
   skipped whole, and an operator is binary only
   after a value-ending token, so a comparison or
   boolean combination feeding the method tail --
   [a && b.method()], [x == y.method()] -- is not
   this family, while [get::<T>()] is. *)
let has_top_level_operator s =
  let n = String.length s in
  let prev_nonspace i =
    let rec go j =
      if j < 0 then -1 else if s.[j] = ' ' then go (j - 1) else j
    in
    go i
  in
  let rec go i depth =
    if i >= n then false
    else if s.[i] = '(' || s.[i] = '[' || s.[i] = '{' then
      go (i + 1) (depth + 1)
    else if s.[i] = ')' || s.[i] = ']' || s.[i] = '}' then
      go (i + 1) (depth - 1)
    else if depth > 0 then go (i + 1) depth
    else if
      i + 2 < n && String.sub s i 3 = "::<"
    then
      let rec skip j d =
        if j >= n then j
        else if s.[j] = '<' then skip (j + 1) (d + 1)
        else if s.[j] = '>' then
          if d = 1 then j + 1 else skip (j + 1) (d - 1)
        else skip (j + 1) d
      in
      go (skip (i + 2) 0) depth
    else if
      i + 1 < n
      && (String.sub s i 2 = "||" || String.sub s i 2 = "&&"
         || String.sub s i 2 = "==" || String.sub s i 2 = "!="
         || String.sub s i 2 = "<=" || String.sub s i 2 = ">=")
    then true
    else if i + 3 < n && String.sub s i 4 = " as " then true
    else if
      s.[i] = '+' || s.[i] = '-' || s.[i] = '*' || s.[i] = '/'
      || s.[i] = '%' || s.[i] = '&' || s.[i] = '^'
      || s.[i] = '<' || s.[i] = '>'
    then
      let j = prev_nonspace (i - 1) in
      if
        j >= 0
        && (is_ident_char s.[j] || s.[j] = ')' || s.[j] = ']')
        && not (s.[i] = '>' && j >= 0 && s.[j] = '-')
      then true
      else go (i + 1) depth
    else go (i + 1) depth
  in
  go 0 0

(* Split a masked scrutinee that is exactly one
   outer method call [<receiver>.<method>(<args>)]
   or its turbofish form
   [<receiver>.<method>::<T>(<args>)] into receiver,
   method leaf, masked argument text and the
   turbofish flag; [None] when the scrutinee is
   anything else -- a place, a plain or path callee,
   a macro callee, a string-literal receiver, an
   [.await] or [?] tail, a top-level operator in or
   around the receiver all fail the split, because
   the outer call's closing parenthesis must end the
   scrutinee.  A [?] or [.await] nested in the
   receiver ([foo()?.bar()], [fut.await.expect(..)])
   is part of the receiver, not the tail. *)

(* The scrutinee with string literals masked to a
   single [S] placeholder, so a parenthesis, comma,
   [?] or [.await] inside a string cannot move a
   boundary, and a string-literal scrutinee reads
   as the bare placeholder [S], which this family
   rejects. *)
let scrutinee_masked occurrence =
  trim (mask_placeholders (scrutinee_text occurrence))

(* Split a masked scrutinee that is exactly one
   outer call [<callee>(<args>)] (turbofish
   [<callee>::<T>(<args>)] included) into callee
   text, callee leaf, masked argument text and the
   call kind the callee shape selects: a bare
   identifier is a plain call, a [::] path a path
   call, a receiver dot a method call (round 79's
   family, present here only as the one match-guard
   head its terminators did not reach) and a [!] a
   macro callee, which is not this family in call
   form.  [None] when the scrutinee does not end
   in the call's closing parenthesis or carries a
   top-level operator around the callee, so
   [ready && fetch()], [fetch() == expected] and a
   place scrutinee all fail the split. *)
let call_split_masked s =
  let n = String.length s in
  if n = 0 || s.[n - 1] <> ')' then None
  else
    let rec matching i depth =
      if i < 0 then -1
      else if s.[i] = ')' then matching (i - 1) (depth + 1)
      else if s.[i] = '(' then
        if depth = 1 then i else matching (i - 1) (depth - 1)
      else matching (i - 1) depth
    in
    let open_paren = matching (n - 1) 0 in
    if open_paren <= 0 then None
    else
      let before = trim (String.sub s 0 open_paren) in
      let bn = String.length before in
      let leaf_end =
        if bn > 0 && before.[bn - 1] = '>' then
          let rec scan i depth =
            if i < 0 then -1
            else if before.[i] = '>' then scan (i - 1) (depth + 1)
            else if before.[i] = '<' then
              if depth = 1 then i else scan (i - 1) (depth - 1)
            else scan (i - 1) depth
          in
          let lt = scan (bn - 1) 0 in
          if lt >= 2 && String.sub before (lt - 2) 2 = "::" then
            lt - 2
          else bn
        else bn
      in
      let rec leaf_start i =
        if i > 0 && is_ident_char before.[i - 1]
        then leaf_start (i - 1)
        else i
      in
      let ls = leaf_start leaf_end in
      if
        ls = leaf_end
        || not (is_ident_text (String.sub before ls (leaf_end - ls)))
      then None
      else
        let pre = trim (String.sub before 0 ls) in
        let kind =
          if pre = "" then "plain-call"
          else if ends_with pre "::" then "path-call"
          else if ends_with pre "." then "method-call"
          else if ends_with pre "!" then "macro-call"
          else "other"
        in
        if kind = "other" || has_top_level_operator before
        then None
        else
          Some
            ( before,
              String.sub before ls (leaf_end - ls),
              String.sub s (open_paren + 1) (n - open_paren - 2),
              kind )

let call_split occurrence =
  call_split_masked (scrutinee_masked occurrence)

(* A macro-block scrutinee [<path>! { .. }], the
   [tokio::select!] cancellation race: the macro
   path, a [!], then one brace block closing the
   scrutinee.  The arms inside decide [Some] or
   [None]; a cancelled wait yields [None] and the
   guarded block never runs on a fabricated
   output.  A macro call in parenthesis form
   ([format!(..)]) is not this shape. *)
let macro_block_leaf s =
  let n = String.length s in
  if n = 0 || s.[n - 1] <> '}' then ""
  else
    match String.index_opt s '!' with
    | None -> ""
    | Some bang ->
        let path = trim (String.sub s 0 bang) in
        let rest =
          trim (String.sub s (bang + 1) (n - bang - 1))
        in
        let path_chars =
          let rec go i =
            i >= String.length path
            || ((is_ident_char path.[i] || path.[i] = ':')
               && go (i + 1))
          in
          String.length path > 0 && go 0
        in
        if
          (not path_chars) || rest = "" || rest.[0] <> '{'
          || has_top_level_operator path
        then ""
        else
          let rec leaf_start i =
            if i > 0 && is_ident_char path.[i - 1]
            then leaf_start (i - 1)
            else i
          in
          let ls = leaf_start (String.length path) in
          String.sub path ls (String.length path - ls)

(* A place or reference scrutinee: an identifier, a
   field chain, a reference (shared or [mut]) to
   either, with no top-level operator, no call, no
   macro and no block or keyword head.  The place
   is read (or borrowed) exactly as it stands: a
   stored [None] -- no permission profile resolved,
   no retained grants, no updated OAuth grant --
   binds nothing and fabricates no default. *)
let is_place_ref s =
  s <> "" && s <> "S"
  && (not (ends_with s ")"))
  && (not (ends_with s "}"))
  && (not (ends_with s ".await"))
  && (not (ends_with s "?"))
  && (not (starts_with s "match "))
  && (not (starts_with s "if "))
  && (not (starts_with s "loop "))
  && (not (starts_with s "while "))
  && (not (contains s "!"))
  && not (has_top_level_operator s)

(* The scrutinee kind, derived as the census
   classified it; the registry [scrutinee_kind]
   field carries the same value.  An [.await] tail
   suspends first and binds only the [Some] the
   future resolves to -- a guardian decision, a
   session host decision, a joined task result; a
   [?] tail propagates its error before any
   binding, so an EMA lease that fails to read is
   an error, never a lease; a plain or path call
   binds only the [Some] the callee returns -- a
   policy rejection reason, a resolved schema
   reference, an environment variable that is
   actually set. *)
let scrutinee_kind occurrence =
  let s = scrutinee_masked occurrence in
  if ends_with s ".await" then
    if has_top_level_operator s then "other" else "await-tail"
  else if ends_with s "?" then
    if has_top_level_operator s then "other" else "question-tail"
  else
    match call_split_masked s with
    | Some (_, _, _, kind) ->
        if kind = "macro-call" then "other" else kind
    | None ->
        if macro_block_leaf s <> "" then "macro-call"
        else if is_place_ref s then "place-ref"
        else "other"

(* Which place form a place-ref scrutinee takes, as
   the census classified it: a plain identifier, a
   field chain, a shared reference or a [mut]
   reference in this family; deref, parenthesized,
   index and path forms are classified for the
   negative probes. *)
let place_kind occurrence =
  if scrutinee_kind occurrence <> "place-ref" then ""
  else
    let s = scrutinee_masked occurrence in
    let normalized =
      let buf = Buffer.create (String.length s) in
      String.iter
        (fun c ->
          if c <> ' ' && c <> '\n' && c <> '\t'
          then Buffer.add_char buf c)
        s;
      Buffer.contents buf
    in
    if starts_with normalized "&mut" then "ref-mut"
    else if starts_with normalized "&" then "reference"
    else if starts_with normalized "*" then "deref"
    else if starts_with normalized "(" then "paren"
    else if ends_with normalized "]" then "index"
    else if contains normalized "." then "field"
    else if contains normalized "::" then "path"
    else if is_ident_text normalized then "ident"
    else "other"

(* The callee leaf: the plain or path callee
   ([prompt_is_rejected_by_policy], [var_os]), the
   inner callee under an [.await] or [?] tail
   ([request_guardian_approval], [try_wait]), the
   guard head's method leaf ([and_then]) or the
   macro leaf ([select]); empty for a place
   scrutinee and for a fallible place ([result?]),
   which call nothing. *)
let leaf_name occurrence =
  let s = scrutinee_masked occurrence in
  let rec strip_tails t =
    let t = trim t in
    if ends_with t ".await" then
      strip_tails (String.sub t 0 (String.length t - 6))
    else if ends_with t "?" then
      strip_tails (String.sub t 0 (String.length t - 1))
    else t
  in
  match call_split_masked (strip_tails s) with
  | Some (_, leaf, _, _) -> leaf
  | None -> macro_block_leaf s

(* How many arguments an outer plain or path call
   carries, counted on the masked argument text:
   top-level commas separate arguments, a trailing
   comma does not add one, commas inside a
   turbofish [::<..>] group or any bracket do not
   separate, and string literals mask to an [S]
   placeholder so a string argument still counts.
   Place, tail and macro scrutinees carry no outer
   argument list and count zero. *)
let argument_count occurrence =
  match call_split occurrence with
  | Some (_, _, masked_args, ("plain-call" | "path-call")) ->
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
          else if body.[i] = '<'
          then skip_turbofish (i + 1) (depth + 1)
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
  | _ -> 0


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

(* This family: a conditional [let] head -- [if
   let], [while let] or a let-chain [&& let] --
   binding [Some(<ident>)] or [Some(mut <ident>)] to
   exactly one outer method call, turbofish allowed,
   the head closed by the then-block or the chain
   [&&].  A nested, tuple, struct, discard,
   type-ascribed or [Ok]/[Err] pattern, a place
   scrutinee, a plain or path callee, a macro
   callee, a string-literal receiver, a top-level
   operator in or around the scrutinee, an [.await]
   or [?] tail, a statement [let Some(..) = ..;], a
   form merely mentioned in a string and a let-else
   form are all rejected.  The call decides exactly
   what its receiver and arguments give it: a
   recorded decision, a pinned grant, a registered
   sandbox and a ready environment bind only when
   present, and [None] never enters the guarded
   block. *)

(* This family: a conditional [let] head -- [if
   let], [while let] or a let-chain [&& let] --
   binding [Some(<ident>)] or [Some(mut <ident>)]
   to a remaining scrutinee form: a place or
   reference, a plain or path call, an [.await] or
   [?] tail, a macro-block scrutinee, or the one
   match-guard method call round 79's terminators
   did not reach; the head closed by the
   then-block, the chain [&&] or the guard [=>].
   A nested, tuple, struct, discard,
   type-ascribed or [Ok]/[Err] pattern, a
   string-literal scrutinee, a macro callee in
   call form, a top-level operator in or around
   the scrutinee, a method-call scrutinee closed
   by a then-block or chain [&&] (round 79's
   family, already bodied), a statement
   [let Some(..) = ..;], a form merely mentioned
   in a string and a let-else form are all
   rejected.  The scrutinee decides exactly what
   it holds: a resolved permission profile, a
   policy rejection reason, a guardian or session
   host decision and an EMA lease bind only when
   present, an error on a [?] tail propagates
   before any binding, and [None] never enters
   the guarded block. *)
let is_conditional_some_remaining occurrence =
  starts_with occurrence.text "let Some("
  && (occurrence.context = "if-let"
     || occurrence.context = "while-let"
     || occurrence.context = "let-chain")
  && (occurrence.terminator = "then-block"
     || occurrence.terminator = "chain-and"
     || occurrence.terminator = "guard-arrow")
  && not (has_let_else occurrence)
  && pattern_kind occurrence = occurrence.pattern_kind
  && (pattern_kind occurrence = "some-ident"
     || pattern_kind occurrence = "some-mut-ident")
  && scrutinee_kind occurrence = occurrence.scrutinee_kind
  && scrutinee_kind occurrence <> "other"
  && not
       (scrutinee_kind occurrence = "method-call"
       && occurrence.terminator <> "guard-arrow")

(* How many [?] steps the whole head carries (17
   across the family, every one the scrutinee's
   own fallible tail).  Counted on the masked text
   so a string mentioning [?] does not count. *)
let question_count occurrence =
  let s = mask_literals occurrence.text in
  let rec go i count =
    if i >= String.length s then count
    else if s.[i] = '?' then go (i + 1) (count + 1)
    else go (i + 1) count
  in
  go 0 0

(* How many [.await] suspensions the whole head
   carries (35 across the family: the 27
   [.await]-tail scrutinees plus suspensions
   nested under [?] tails and inside arguments). *)
let await_count occurrence =
  let s = mask_literals occurrence.text in
  let rec go i count =
    if i + 6 > String.length s then count
    else if String.sub s i 6 = ".await" then go (i + 6) (count + 1)
    else go (i + 1) count
  in
  go 0 0

(* A closure or [async move] block passed anywhere
   in the head (3 heads carry a [|] anywhere in
   the masked text, in callee arguments; a closure
   argument is a decision the callee may or may
   not invoke, never one already taken). *)
let has_closure_argument occurrence =
  let masked = mask_literals occurrence.text in
  contains masked "async move" || contains masked "|"

let count_where pred occurrences =
  List.length (List.filter pred occurrences)

let count_pattern_kind name occurrences =
  count_where (fun o -> o.pattern_kind = name) occurrences

let count_scrutinee_kind name occurrences =
  count_where (fun o -> o.scrutinee_kind = name) occurrences

let count_context name occurrences =
  count_where (fun o -> o.context = name) occurrences

let count_terminator name occurrences =
  count_where (fun o -> o.terminator = name) occurrences

let count_binding_name name occurrences =
  count_where (fun o -> binding_name o = name) occurrences

let count_leaf_name name occurrences =
  count_where (fun o -> leaf_name o = name) occurrences

let count_place_kind name occurrences =
  count_where (fun o -> place_kind o = name) occurrences

let count_test_source occurrences =
  count_where is_test_source occurrences

let count_single_line occurrences =
  count_where is_single_line occurrences

let count_mutable occurrences = count_where is_mutable occurrences

let count_conditional_some_remaining occurrences =
  count_where is_conditional_some_remaining occurrences

let count_closure_argument occurrences =
  count_where has_closure_argument occurrences

let count_argument_count count occurrences =
  count_where (fun o -> argument_count o = count) occurrences

(* Every registry [pattern_kind] and
   [scrutinee_kind] agrees with the kind derived
   from the bodied text. *)
let count_pattern_kind_agree occurrences =
  count_where
    (fun o -> pattern_kind o = o.pattern_kind)
    occurrences

let count_scrutinee_kind_agree occurrences =
  count_where
    (fun o -> scrutinee_kind o = o.scrutinee_kind)
    occurrences

let find ~source ~line occurrences =
  List.find_opt
    (fun o -> o.source = source && o.line = line)
    occurrences
