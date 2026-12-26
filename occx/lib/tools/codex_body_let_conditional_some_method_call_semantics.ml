(* Completeness deepening round 79 (2026-12-26, tools
   line): body-level surface opened in round 30
   (primary-lens total 64,250; rounds 30-78 bodied
   predicate/error/panic/runtime macros, loop
   transfer, async move blocks, the whole [return]
   lens and let families through the remaining
   method-call statement bindings of round 78,
   39,182 remaining); this round opens the
   conditional-let heads the statement partitions
   expressly excluded and bodies the first coherent
   family at the registered round size, the
   [Some]-pattern method-call conditional bindings
   [if let Some(<name>) = <receiver>.<method>(<args>)]
   with its [while let] and let-chain ([&& let])
   forms, 475 occurrences.  Only the binding head is
   bodied -- the text runs from [let] to the
   then-block [{] or the chain [&&] that follows the
   scrutinee, never the guarded block itself, whose
   inner occurrences stay in their own lens
   remainders exactly as a statement binding's
   following statements do.  The scrutinee method
   call evaluates first, in full; the name binds
   only when the call returns [Some], and only
   inside the guarded block (or the rest of the
   chain): a [None] -- no decision recorded yet, no
   grant pinned, no sandbox registered for the
   environment, no ready environment -- takes the
   else path, ends the [while] loop or
   short-circuits the chain, and can never leave a
   half-bound name, a default grant or a fabricated
   environment behind.  Masked census as in round 30
   (string/comment/char-literal masked for
   detection, original text kept for verbatim
   excerpts; 636 files, reproducing round 30's
   [let] 21,822, [if let] 1,036, [while let] 56 and
   [let mut] 2,851 exactly as census checks).  The
   conditional [Some(<ident>)] / [Some(mut <ident>)]
   heads occur 953 times (if-let, while-let and
   let-chain contexts); 478 are not this family: a
   place or reference scrutinee (336), a plain or
   path callee (81), an [.await] tail (29), a
   fallible [?] tail (17) and 15 heads already
   bodied inside an earlier conditional-initializer
   statement span on the same line, so this round
   bodies the remaining 475 and no occurrence is
   deducted twice (checked by source and line
   against every earlier let registry).  A nested,
   tuple, struct, discard, type-ascribed or
   [Ok]/[Err] pattern, a string-literal receiver
   (none occur), a top-level operator in or around
   the scrutinee and a statement [let Some(..) = ..;]
   are not this family; a turbofish outer call
   ([get::<T>()], [downcast_ref::<E>()], 17) is,
   the type argument being part of the one method
   resolution the receiver selects.  Contexts:
   if-let 362, let-chain 90, while-let 23;
   terminators then-block 380, chain-and 95 (a chain
   head may itself end at the then-block).
   Patterns: [Some(<ident>)] 472, [Some(mut
   <ident>)] 3.  Receiver kinds: ident 283, field
   109, call 79, index 2, await 2.  Argument counts:
   zero 249, one 219, two 6, five 1.  Method leaves
   led by [as_ref] 56, [get] 41, [and_then] 35,
   [get_mut] 25, [remove] 24, [strip_prefix] 24,
   [take] 19, [as_mut] 18; bound names led by
   [value] 13, [state] 12, [c] / [owner_call] /
   [cell] 10.  Test-file 20, production-file 455;
   16 of 18 crates carry any: core/tools 102,
   codex-mcp 72, rmcp-client 65, shell-command 41,
   git-utils 32, tools 25, code-mode-runtime 24,
   core/unified_exec 20, code-mode 19, ext/goal 18,
   code-mode-host 18, apply-patch 17,
   code-mode-protocol 13, execpolicy 3,
   file-watcher 3, file-search 2,
   exec-server-protocol 1 (file-system none).
   288 single-line, spans total 890 lines, longest
   55.  Semantics, as Rust defines them.  A method
   call evaluates its receiver, then its arguments
   left to right, then runs the one method
   resolution selected for that receiver type; the
   [Some] pattern then matches the returned
   [Option] by value (or by the reference the
   receiver handed back, for [as_ref] / [get] and
   kin): on [Some] the payload binds for the
   guarded block only, on [None] nothing binds and
   control never enters the block -- there is no
   defaulting, widening or re-reading by the
   binding.  Sampled production decisions match the
   bodied texts and fail closed: the network
   approval decision ([let Some(decision) =
   self.decision.get()] in
   core/src/tools/network_approval.rs) returns a
   decision only once one is recorded, otherwise
   the waiter keeps waiting; the pinned EMA grant
   ([let Some(grant) = self.local_grant.get()] in
   codex-mcp/src/ema_auth.rs) is reused only when
   already pinned; the environment sandbox
   ([let Some(sandbox) =
   environment_sandboxes.get(..)] in
   codex-mcp/src/mcp/mod.rs) grants environment
   permissions only for a registered sandbox, a
   non-local server without one being dropped, not
   defaulted; the ready environment ([let
   Some(environment) = self.ready_environments
   .get(..).cloned().or_else(..)] in
   codex-mcp/src/runtime.rs) binds only a ready or
   registered environment; no production deviation
   found this round.  This module is the shared
   semantic core; the four sibling registry modules
   body all 475 occurrences semantic 1:1 (source,
   line, end_line, pattern_kind, context,
   terminator, head text verbatim with whitespace
   outside string literals collapsed and comments
   dropped, since collapsing would let a line
   comment swallow the following code):
   codex_core_body_let_conditional_some_method_call_
   semantics.ml (core 122),
   codex_mcp_body_let_conditional_some_method_call_
   semantics.ml (codex-mcp 72),
   codex_rmcp_client_body_let_conditional_some_
   method_call_semantics.ml (rmcp-client 65),
   codex_tools_body_let_conditional_some_method_
   call_semantics.ml (remaining crates 216).
   [pattern] / [binding_name] / [scrutinee_text]
   split the text at the binding [=], [pattern_kind]
   (agreeing with every registry field) classifies
   the pattern, [receiver_text] / [leaf_name] /
   [receiver_kind] / [argument_count] /
   [is_turbofish] / [is_conditional_some_method_call]
   / [question_count] / [await_count] /
   [has_closure_argument] read the head's own shape,
   with string literals (raw strings included)
   masked before any bracket scan so a parenthesis,
   comma or [?] inside a string cannot move a
   boundary.  Host effects stay with the caller via
   [run]'s check callback.  ococ overlap: OCaml
   [match] on an [option] is the nearest surface,
   but it has no Rust receiver-resolution, borrow
   or let-chain short-circuit semantics to reuse;
   registered only, no replacement.  *)

type conditional_some_method_call_let = {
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
let method_call_split occurrence =
  let s = trim (mask_placeholders (scrutinee_text occurrence)) in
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
      (* turbofish tail: [<leaf>::<..>] before the args *)
      let leaf_end, turbofish =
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
            (lt - 2, true)
          else (bn, false)
        else (bn, false)
      in
      let rec leaf_start i =
        if i > 0 && is_ident_char before.[i - 1] then leaf_start (i - 1)
        else i
      in
      let ls = leaf_start leaf_end in
      if
        ls = leaf_end
        || not (is_ident_text (String.sub before ls (leaf_end - ls)))
      then None
      else
        let rec dot i =
          if i > 0 && before.[i - 1] = ' ' then dot (i - 1) else i
        in
        let d = dot ls in
        if d = 0 || before.[d - 1] <> '.' then None
        else
          let receiver = trim (String.sub before 0 (d - 1)) in
          if
            receiver = "" || receiver = "S"
            || starts_with receiver "match "
            || starts_with receiver "if "
            || starts_with receiver "loop "
            || starts_with receiver "while "
            || has_top_level_operator receiver
          then None
          else
            Some
              ( receiver,
                String.sub before ls (leaf_end - ls),
                String.sub s (open_paren + 1) (n - open_paren - 2),
                turbofish )

let receiver_text occurrence =
  match method_call_split occurrence with
  | Some (receiver, _, _, _) -> receiver
  | None -> ""

(* The method leaf: the identifier after the final
   receiver dot ([get] in [self.decision.get()],
   [downcast_ref] in [error.downcast_ref::<E>()]). *)
let leaf_name occurrence =
  match method_call_split occurrence with
  | Some (_, leaf, _, _) -> leaf
  | None -> ""

(* How many arguments the outer method call carries,
   counted on the masked argument text: top-level
   commas separate arguments, a trailing comma does
   not add one, commas inside a turbofish [::<..>]
   group or any bracket do not separate, and string
   literals mask to an [S] placeholder so a string
   argument still counts. *)
let argument_count occurrence =
  match method_call_split occurrence with
  | None -> 0
  | Some (_, _, masked_args, _) ->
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

(* The turbofish form: the outer method carries an
   explicit type argument ([get::<T>()],
   [downcast_ref::<E>()], 17 of 475), part of the
   one method resolution the receiver selects; the
   [Some] payload still binds only on a hit, a
   missed downcast or absent typed slot binding
   nothing. *)
let is_turbofish occurrence =
  match method_call_split occurrence with
  | Some (_, _, _, turbofish) -> turbofish
  | None -> false

(* Which receiver form the outer method runs on, as
   the census classified it: a plain identifier, a
   field chain, a call result, an index place or an
   [.await] result in this family; reference, deref,
   not, parenthesized, async-block, macro,
   fallible-place and path forms are classified for
   the negative probes. *)
let receiver_kind occurrence =
  let receiver = receiver_text occurrence in
  let normalized =
    let buf = Buffer.create (String.length receiver) in
    String.iter
      (fun c -> if c <> ' ' && c <> '\n' && c <> '\t' then Buffer.add_char buf c)
      receiver;
    Buffer.contents buf
  in
  let n = String.length normalized in
  let macro_exact =
    match String.index_opt normalized '!' with
    | Some bang when bang + 1 < n && normalized.[bang + 1] = '(' ->
        let prefix = String.sub normalized 0 bang in
        let rec path_chars i =
          i >= bang
          || ((is_ident_char prefix.[i] || prefix.[i] = ':')
             && path_chars (i + 1))
        in
        let rec matching i depth =
          if i >= n then -1
          else if normalized.[i] = '(' then matching (i + 1) (depth + 1)
          else if normalized.[i] = ')' then
            if depth = 1 then i else matching (i + 1) (depth - 1)
          else matching (i + 1) depth
        in
        path_chars 0 && matching (bang + 1) 0 = n - 1
    | _ -> false
  in
  if receiver = "" then ""
  else if starts_with normalized "&" then "reference"
  else if starts_with normalized "*" then "deref"
  else if starts_with normalized "!" then "not"
  else if starts_with normalized "async" then "async-block"
  else if starts_with normalized "(" then "paren"
  else if macro_exact then "macro"
  else if ends_with normalized ".await" then "await"
  else if ends_with normalized ")" then "call"
  else if ends_with normalized "]" then "index"
  else if ends_with normalized "?" then "fallible-place"
  else if contains normalized "." then "field"
  else if contains normalized "::" then "path"
  else if is_ident_text normalized then "ident"
  else "other"

(* A let-else tail: the word [else] at bracket depth
   zero in the masked text.  An [else] nested inside
   the initializer (an [if]/[else] a closure argument
   carries) does not make the binding a let-else. *)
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
let is_conditional_some_method_call occurrence =
  starts_with occurrence.text "let Some("
  && (occurrence.context = "if-let"
     || occurrence.context = "while-let"
     || occurrence.context = "let-chain")
  && (occurrence.terminator = "then-block"
     || occurrence.terminator = "chain-and")
  && not (has_let_else occurrence)
  && pattern_kind occurrence = occurrence.pattern_kind
  && (pattern_kind occurrence = "some-ident"
     || pattern_kind occurrence = "some-mut-ident")
  && method_call_split occurrence <> None

(* How many [?] steps the whole head carries (4
   across the family, nested in the receiver or
   arguments; the outer call itself has no fallible
   tail).  Counted on the masked text so a string
   mentioning [?] does not count. *)
let question_count occurrence =
  let s = mask_literals occurrence.text in
  let rec go i count =
    if i >= String.length s then count
    else if s.[i] = '?' then go (i + 1) (count + 1)
    else go (i + 1) count
  in
  go 0 0

(* How many [.await] suspensions the whole head
   carries (3 across the family, nested inside the
   receiver; the outer method call itself does not
   suspend). *)
let await_count occurrence =
  let s = mask_literals occurrence.text in
  let rec go i count =
    if i + 6 > String.length s then count
    else if String.sub s i 6 = ".await" then go (i + 6) (count + 1)
    else go (i + 1) count
  in
  go 0 0

(* A closure or [async move] block passed anywhere in
   the head (59 heads carry a [|] anywhere in
   the masked text, chiefly the predicate and
   fallback closures a method argument carries; a
   closure argument is a decision the callee may or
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

let count_receiver_kind name occurrences =
  count_where (fun o -> receiver_kind o = name) occurrences

let count_test_source occurrences =
  count_where is_test_source occurrences

let count_single_line occurrences =
  count_where is_single_line occurrences

let count_mutable occurrences = count_where is_mutable occurrences

let count_conditional_some_method_call occurrences =
  count_where is_conditional_some_method_call occurrences

let count_turbofish occurrences = count_where is_turbofish occurrences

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
