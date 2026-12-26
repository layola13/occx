(* Completeness deepening round 78 (2026-12-26, tools
   line): body-level surface opened in round 30
   (primary-lens total 64,250; rounds 30-77 bodied
   predicate/error/panic/runtime macros, loop
   transfer, async move blocks, the whole [return]
   lens and let families through the explicit-
   disambiguation bindings of round 77, 39,623
   remaining); this round bodies the next coherent
   family at the registered round size, the remaining
   method-call let bindings
   [let <pattern> = <receiver>.<method>(<args>);] and
   its fallible form [<receiver>.<method>(<args>)?;]
   -- the method-call bindings the earlier partitions
   expressly deferred: a fallible [?] tail on any
   receiver (the plain [recv.method(..)?] form rounds
   67-68 left as its own later family), a field, path,
   parenthesized, macro, async-block, index or
   unary-[!] receiver, and the zero-argument fallible
   tails the remaining zero-argument round excluded,
   441 occurrences.  The receiver evaluates first, in
   full, the method then runs on exactly that
   receiver, and the pattern binds only after the call
   completes; a fallible tail propagates the error
   before any name exists, so a failed
   [command.output()?], a missing environment from
   [resolve_env(..)?] or a denied feature gate can
   never leave a half-bound name or a default grant.
   Masked census as in round 30 (string/comment/
   char-literal masked for detection, original text
   kept for verbatim excerpts; 636 files, reproducing
   round 30's [let] 21,822, [if let] 1,036,
   [while let] 56 and [let mut] 2,851 exactly as
   census checks); if-let / while-let / let-chain
   heads excluded from this family as in earlier
   rounds, and a discard, type-ascribed, constructor
   or struct pattern, a plain or path callee, a macro
   callee, a string-literal receiver (48 further
   statement bindings), a receiver carrying a
   top-level operator (140, chiefly [match]/[if]
   scrutinees feeding a method tail), a turbofish in
   the receiver or outer call (27), an [.await] tail,
   a let-else form and a top-level operator around
   the call are not this family.  The shape occurs
   6,955 times as a statement binding; 6,514 were
   already bodied in rounds 40-77 under their
   receiver, pattern, combinator, extraction or
   explicit-disambiguation partitions, so this round
   bodies the remaining 441 and no occurrence is
   deducted twice (checked by source and line against
   every earlier let registry).  Patterns: plain
   identifier 404, [mut] identifier 23, tuple 14.
   Fallible tail 282, plain tail 159.  Receiver
   kinds: call 181, field 112, plain identifier 99,
   parenthesized 21, async-block 9, unary-[!] 7,
   path 6, macro 3, index 2, fallible-place 1.
   Argument counts: zero 217 (chiefly the fallible
   [output()?]), one 192, two 21, three 4, four 2,
   five 3, six 1, seven 1.  Method leaves led by
   [output] 72, [ok] 29, [then] 15, [get] 14,
   [ready_mut] 13, [join] 11, [filter] 10; bound
   names led by [output] 40, [environment] 13,
   [replay] 11, [child] 10.  Test-file 152,
   production-file 289; 17 of 18 crates carry any:
   core/tools 98, shell-command 82, rmcp-client 69,
   codex-mcp 59, git-utils 45, code-mode-host 18,
   ext/goal 13, code-mode-runtime 11, apply-patch 11,
   core/unified_exec 9, code-mode 7, tools 7,
   file-search 3, file-system 3, file-watcher 2,
   code-mode-protocol 2, exec-server-protocol 2
   (execpolicy none).  Contexts: after [;] 280,
   block head after [{] 110, after [}] 49, after []]
   2.  Terminator [;] throughout; 237 single-line,
   spans total 1,526 lines, longest 68.  Semantics,
   as Rust defines them.  A method call evaluates its
   receiver, then its arguments left to right, then
   runs the one method resolution selected for that
   receiver type; nothing is re-read, widened or
   defaulted by the binding, and a [?] tail unwraps
   the success payload or returns from the enclosing
   function (converting the error through [From])
   before the pattern binds.  Sampled production
   decisions match the bodied texts and fail closed:
   the granted permissions
   ([let grants = tool_ctx.step_context.turn
   .granted_permissions(..)] in
   core/src/tools/handlers/apply_patch.rs) bind
   exactly the permissions the turn granted for that
   environment, never a wider default; the resolved
   environment ([let env = invocation.step_context
   .environments.resolve_env(id.as_deref())?] in
   core/src/tools/handlers/extension_tools.rs) binds
   nothing when the environment is absent; the
   feature gate ([let verify =
   turn.config.features.enabled(
   Feature::GuardianApproval)] in
   core/src/tools/handlers/request_user_input.rs)
   binds the configured verdict as read, a disabled
   feature staying disabled; the command output
   ([let output = command.output()?] in
   git-utils/src/operations.rs) binds only a
   completed process output, a spawn failure
   propagating instead of an empty success; no
   production deviation found this round.  This
   module is the shared semantic core; the four
   sibling registry modules body all 441 occurrences
   semantic 1:1 (source, line, end_line,
   pattern_kind, context, terminator, binding text
   verbatim with whitespace outside string literals
   collapsed and comments dropped, since collapsing
   would let a line comment swallow the following
   code):
   codex_core_body_let_remaining_method_call_
   semantics.ml (core 107),
   codex_mcp_body_let_remaining_method_call_
   semantics.ml (codex-mcp 59),
   codex_rmcp_client_body_let_remaining_method_call_
   semantics.ml (rmcp-client 69),
   codex_tools_body_let_remaining_method_call_
   semantics.ml (remaining crates 206).  [pattern] /
   [binding_name] / [initializer_text] split the text
   at the binding [=], [pattern_kind] (agreeing with
   every registry field) classifies the pattern,
   [receiver_text] / [leaf_name] / [receiver_kind] /
   [argument_count] / [is_fallible] /
   [is_remaining_method_call] / [question_count] /
   [await_count] / [has_closure_argument] read the
   binding's own shape, with string literals (raw
   strings included) masked before any bracket scan
   so a parenthesis, comma or [?] inside a string
   cannot move a boundary.  Host effects stay with
   the caller via [run]'s check callback.  ococ
   overlap: OCaml method invocation is object
   dispatch with no Rust receiver-resolution or [?]
   propagation surface to reuse; registered only, no
   replacement.  *)

type remaining_method_call_let = {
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

(* The bound name: the plain or [mut] identifier
   itself; empty for a tuple pattern, whose elements
   bind individually. *)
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

(* A top-level operator in a masked receiver: a
   binary or cast operator at bracket depth zero.
   Operators nested inside a call, index, closure or
   async block in the receiver do not count, a
   leading unary [!] is the not-receiver form this
   family includes, and a [<] opening a generic
   argument after an identifier is not a comparison.
   A receiver carrying one -- chiefly a [match] / [if]
   scrutinee feeding a method tail -- is not this
   family. *)
let has_top_level_operator s =
  let n = String.length s in
  let rec go i depth =
    if i >= n then false
    else if s.[i] = '(' || s.[i] = '[' || s.[i] = '{' then
      go (i + 1) (depth + 1)
    else if s.[i] = ')' || s.[i] = ']' || s.[i] = '}' then
      go (i + 1) (depth - 1)
    else if depth > 0 then go (i + 1) depth
    else if
      i + 1 < n
      && (String.sub s i 2 = "||" || String.sub s i 2 = "&&"
         || String.sub s i 2 = "==" || String.sub s i 2 = "!="
         || String.sub s i 2 = "<=" || String.sub s i 2 = ">="
         || String.sub s i 2 = "<<" || String.sub s i 2 = ">>"
         || String.sub s i 2 = "..")
    then true
    else if i + 3 < n && String.sub s i 4 = " as " then true
    else if
      s.[i] = '+' || s.[i] = '-' || s.[i] = '*' || s.[i] = '/'
      || s.[i] = '%' || s.[i] = '&' || s.[i] = '|' || s.[i] = '^'
    then true
    else if s.[i] = '<' then
      not (i > 0 && is_ident_char s.[i - 1]) || go (i + 1) depth
    else if s.[i] = '>' then
      not (i > 0 && (s.[i - 1] = '-' || s.[i - 1] = '='))
      || go (i + 1) depth
    else go (i + 1) depth
  in
  go 0 0

(* Split a masked initializer that is exactly one
   outer method call [<receiver>.<method>(<args>)]
   with an optional single fallible [?] tail into
   receiver, method leaf and masked argument text;
   [None] when the initializer is anything else -- a
   plain or path callee, a macro callee, a
   string-literal receiver, a turbofish in the
   receiver or outer call, a receiver carrying a
   top-level operator, an [.await] tail, a double
   [??] and a top-level operator around the call all
   fail the split, because the outer call's closing
   parenthesis (plus the one [?]) must end the
   initializer.  A [?] nested in the receiver
   ([foo()?.bar()]) is part of the receiver, not the
   tail. *)
let method_call_split occurrence =
  let s = trim (mask_placeholders (initializer_text occurrence)) in
  let core =
    if ends_with s "?" then trim (String.sub s 0 (String.length s - 1))
    else s
  in
  let n = String.length core in
  if n = 0 || core.[n - 1] <> ')' then None
  else
    let rec matching i depth =
      if i < 0 then -1
      else if core.[i] = ')' then matching (i - 1) (depth + 1)
      else if core.[i] = '(' then
        if depth = 1 then i else matching (i - 1) (depth - 1)
      else matching (i - 1) depth
    in
    let open_paren = matching (n - 1) 0 in
    if open_paren <= 0 then None
    else
      let before = trim (String.sub core 0 open_paren) in
      let bn = String.length before in
      let rec leaf_start i =
        if i > 0 && is_ident_char before.[i - 1] then leaf_start (i - 1)
        else i
      in
      let ls = leaf_start bn in
      if ls = bn || not (is_ident_text (String.sub before ls (bn - ls)))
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
            || contains before "::<"
            || starts_with receiver "match "
            || starts_with receiver "if "
            || starts_with receiver "loop "
            || starts_with receiver "while "
            || starts_with receiver "unsafe "
            || has_top_level_operator receiver
          then None
          else
            Some
              ( receiver,
                String.sub before ls (bn - ls),
                String.sub core (open_paren + 1) (n - open_paren - 2) )

let receiver_text occurrence =
  match method_call_split occurrence with
  | Some (receiver, _, _) -> receiver
  | None -> ""

(* The method leaf: the identifier after the final
   receiver dot ([output] in [command.output()?]). *)
let leaf_name occurrence =
  match method_call_split occurrence with
  | Some (_, leaf, _) -> leaf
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
  | Some (_, _, masked_args) ->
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

(* The fallible form: the initializer ends in exactly
   one [?] after the outer call (282 of 441), so the
   success payload binds or the enclosing function
   returns before the name exists -- a failed
   [command.output()?], a missing environment or a
   denied grant binds nothing, never a default. *)
let is_fallible occurrence =
  let s = trim (mask_literals (initializer_text occurrence)) in
  ends_with s "?" && method_call_split occurrence <> None

(* Which receiver form the outer method runs on, as
   the census classified it: a plain identifier, a
   field chain, a call (or fallible call) result, a
   parenthesized condition, an async block, a
   unary-[!] place, a path constant, a macro result,
   an index place or a fallible place. *)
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
  else if is_ident_text normalized then "ident"
  else if starts_with normalized "async" then "async-block"
  else if starts_with normalized "(" then "paren"
  else if starts_with normalized "!" then "not"
  else if macro_exact then "macro"
  else if ends_with normalized ")" || ends_with normalized ")?"
  then "call"
  else if ends_with normalized "]" then "index"
  else if contains normalized "." then "field"
  else if ends_with normalized "?" then "fallible-place"
  else if contains normalized "::" then "path"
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

(* This family: a [let] statement binding a plain,
   [mut] or tuple pattern to exactly one outer method
   call with an optional single fallible [?] tail,
   closed by [;] -- the method-call bindings the
   earlier receiver, pattern and zero-argument
   partitions deferred.  A discard, type-ascribed,
   constructor or struct pattern, a plain or path
   callee, a macro callee, a string-literal receiver,
   a top-level operator in or around the receiver, a
   turbofish outer call, an [.await] tail, a form
   merely mentioned in a string, an [if let] /
   [while let] head and a let-else form are all
   rejected.  The call decides exactly what its
   receiver and arguments give it: granted
   permissions bind as granted, a resolved
   environment binds only when it exists, a feature
   gate binds its configured verdict and a command
   output binds only on completion. *)
let is_remaining_method_call occurrence =
  starts_with occurrence.text "let "
  && ends_with occurrence.text ";"
  && not (has_let_else occurrence)
  && (pattern_kind occurrence = "ident"
     || pattern_kind occurrence = "mut-ident"
     || pattern_kind occurrence = "tuple")
  && method_call_split occurrence <> None

(* How many [?] steps the whole binding carries (338
   across the family, the fallible tail and any [?]
   nested in the receiver or arguments).  Counted on
   the masked text so a string mentioning [?] does
   not count. *)
let question_count occurrence =
  let s = mask_literals occurrence.text in
  let rec go i count =
    if i >= String.length s then count
    else if s.[i] = '?' then go (i + 1) (count + 1)
    else go (i + 1) count
  in
  go 0 0

(* How many [.await] suspensions the whole binding
   carries (16 across the family, nested inside the
   receiver or arguments; the outer method call
   itself does not suspend). *)
let await_count occurrence =
  let s = mask_literals occurrence.text in
  let rec go i count =
    if i + 6 > String.length s then count
    else if String.sub s i 6 = ".await" then go (i + 6) (count + 1)
    else go (i + 1) count
  in
  go 0 0

(* A closure or [async move] block passed anywhere in
   the binding (62 bindings carry a [|] anywhere in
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

let count_remaining_method_call occurrences =
  count_where is_remaining_method_call occurrences

let count_fallible occurrences = count_where is_fallible occurrences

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
