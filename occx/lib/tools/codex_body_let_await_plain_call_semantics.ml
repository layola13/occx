(*
   Completeness deepening round 62 (2026-12-26, tools line): body-level
   surface opened in round 30 (primary-lens total 64,250; rounds 30-61
   bodied predicate/error/panic/runtime macros, loop transfer, async
   move blocks, the whole [return] lens and let families through the
   non-plain-pattern await bindings of round 61, 47,762 remaining);
   this round bodies the next coherent family, the plain-identifier
   await let bindings whose awaited receiver is a plain in-scope call
   -- [let x = <callee>(<args>).await;] and its fallible twin
   [let x = <callee>(<args>).await?;], 633 occurrences.  Round 61
   registered the plain-identifier await bindings as their own later
   family; this census (masked as in round 30: string/comment/char
   literals masked for detection, original text kept for verbatim
   excerpts; 636 files, [let] 21,821 against round 30's 21,822 within
   one occurrence as a census check) finds 1,542 of them, of which 152
   were already bodied under earlier partitions (discard [_]/[_x]
   bindings, self-receiver bindings, conversion constructors) and are
   not deducted twice, leaving 1,390 fresh: plain-call receiver 633
   (this round), method-call 384, path-call 335, place 37 and one
   parenthesised-callee form, which stay in the [let] remainder as
   later families.  If-let / while-let / let-chain heads and let-else
   forms excluded as in earlier rounds.  A plain-call await let
   occurrence is a [let] statement binding one plain identifier (not
   [_]/[_x], not [mut], no type ascription) whose whole initializer,
   after stripping trailing [?]s, ends in [.await] over a call whose
   callee is a bare in-scope identifier: 633 in all, none already
   bodied in rounds 40-61 (checked by source and line against every
   earlier registry).  Fallible 299 (one double [??], the
   [timeout(..).await??] in rmcp user-verification cancellation
   tests), infallible 334.  Bound names led by [client] 93,
   [response] 49, [plan] 43, [actual] 36, [runtime] 36, [result] 31;
   callees led by [execute] 79, [create_client] 69, [probe] 43,
   [probe_with] 39, [test_runtime] 27, [server] 17.  Argument counts:
   0 in 43, 1 in 202, 2 in 202, 3 in 131, 4 or more in 55 (longest
   9); 117 pass a closure or [async move] block argument (the
   [collect_paginated] fetch closures).  Test-file 554,
   production-file 79; 10 of 18 crates carry any: rmcp-client 215,
   core/tools 131, codex-mcp 81, code-mode-host 54, code-mode-runtime
   40, git-utils 35, ext/goal 32, core/unified_exec 28, apply-patch
   10, file-watcher 6, code-mode 1.  Contexts: after [;] 460, block
   head after [{] 158, after [}] 15.  Terminator [;] throughout; 335
   single-line, spans total 3,376 lines, longest 58 (the codex-mcp
   [collect_paginated_with_limit] tools/list fetch).
   Semantics, as Rust defines them.  The plain call mints the future
   in scope -- a test harness constructor ([create_client(..).await],
   [test_runtime(..).await]), a free helper ([probe(..).await],
   [execute(..).await]) or a production free function
   ([checked_directory(..).await?], [get_git_remotes(cwd).await?],
   [bind_tcp_listener(..).await?]) -- and the [.await] drives it to
   completion inside the binding: nothing is bound until the awaited
   value exists, a trailing [?] propagates its error before the name
   enters scope (the double [??] unwrapping the timeout layer and
   then the inner result), and only then does the single identifier
   name the whole value, with no destructure and no [mut] because the
   next statements consume it by value or by shared reference.
   Unlike the method-call await form left for a later round, no
   receiver expression is evaluated first; unlike the path-call
   form, the callee was brought into scope by a [use] or defined in
   the module.  This module is the shared semantic core; the four
   sibling registry modules body all 633 occurrences semantic 1:1
   (source, line, end_line, pattern_kind, await_kind, context,
   terminator, binding text verbatim with whitespace outside string
   literals collapsed and comments dropped, since collapsing would
   let a line comment swallow the following code):
   codex_core_body_let_await_plain_call_semantics.ml (core 159),
   codex_mcp_body_let_await_plain_call_semantics.ml (codex-mcp 81),
   codex_rmcp_client_body_let_await_plain_call_semantics.ml
   (rmcp-client 215), codex_tools_body_let_await_plain_call_
   semantics.ml (remaining crates 178).  [pattern] / [binding_name] /
   [initializer_text] split the text at the binding [=],
   [pattern_kind] and [await_kind] (agreeing with every registry
   field) classify the pattern and the awaited receiver,
   [receiver_text] / [receiver_leaf] / [argument_count] /
   [is_await_plain_call] / [is_fallible] / [try_suffix_count] /
   [has_closure_argument] and the kind predicates read the binding's
   own shape, with string literals masked before any bracket scan so
   a parenthesis inside a message cannot move the receiver boundary.
   Host effects stay with the caller via [run]'s check callback.
   ococ overlap: OCaml [let x = f ()] binds a synchronously produced
   value; there is no [.await] suspension point or harness-minting
   convention; registered only, no replacement.
*)


type await_plain_call_let = {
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

(* The bound name: the plain identifier itself; empty
   for any non-identifier pattern. *)
let binding_name occurrence =
  let p = pattern occurrence in
  if is_ident_text p then p else ""

let is_mutable occurrence = starts_with (pattern occurrence) "mut "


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
   [.await] (299 of 633 fallible, one double [??]:
   the error leaves before the name is bound). *)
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
   [create_client(..).await] reads [create_client(..)]
   and [get_git_remotes(cwd).await?] reads
   [get_git_remotes(cwd)]; empty when the initializer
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

(* This family: one plain identifier bound from a
   plain-call [.await] tail, optionally fallible.  A
   tuple/[mut]/struct await pattern (round 61), a
   method/path/place receiver, a synchronous call and
   an await buried inside the initializer
   ([.await.expect(..)]) are all rejected. *)
let is_await_plain_call occurrence =
  has_await_tail occurrence
  && pattern_kind occurrence = "ident"
  && await_kind occurrence = "plain-call"

(* Top-level argument count of the awaited call,
   counted on the masked receiver so commas inside
   string literals or nested calls do not count. *)
let argument_count occurrence =
  let masked = mask_literals (receiver_text occurrence) in
  let s = trim masked in
  let n = String.length s in
  if n = 0 || s.[n - 1] <> ')' then 0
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
    if open_paren < 0 then 0
    else
      let inner =
        trim (String.sub s (open_paren + 1) (n - open_paren - 2))
      in
      if inner = "" then 0
      else
        let rec go i depth count =
          if i >= String.length inner then count
          else if
            inner.[i] = '(' || inner.[i] = '[' || inner.[i] = '{'
          then go (i + 1) (depth + 1) count
          else if
            inner.[i] = ')' || inner.[i] = ']' || inner.[i] = '}'
          then go (i + 1) (depth - 1) count
          else if inner.[i] = ',' && depth = 0 then
            go (i + 1) depth (count + 1)
          else
            (* a trailing comma before [)] does not mint
               an extra argument *)
            go (i + 1) depth count
        in
        let commas = go 0 0 0 in
        if ends_with inner "," then commas else commas + 1

(* A closure or [async move] block passed to the
   awaited call (117: the [collect_paginated] fetch
   closures and their kin). *)
let has_closure_argument occurrence =
  let masked = mask_literals occurrence.text in
  contains masked "async move" || contains masked "|"

let is_plain_call occurrence = await_kind occurrence = "plain-call"
let is_method_call occurrence = await_kind occurrence = "method-call"
let is_path_call occurrence = await_kind occurrence = "path-call"
let is_place occurrence = await_kind occurrence = "place"

(* Harness-minting callees: [create_client] /
   [create_test_managed_client] mint the client the
   rest of the test drives (82); [probe] / [probe_with]
   run the goal probe (82). *)
let is_client_mint occurrence =
  receiver_leaf occurrence = "create_client"
  || receiver_leaf occurrence = "create_test_managed_client"

let is_probe occurrence =
  receiver_leaf occurrence = "probe"
  || receiver_leaf occurrence = "probe_with"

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

let count_await_plain_call occurrences =
  count_where is_await_plain_call occurrences

let count_fallible occurrences = count_where is_fallible occurrences

let count_plain_call occurrences = count_where is_plain_call occurrences

let count_method_call occurrences =
  count_where is_method_call occurrences

let count_path_call occurrences = count_where is_path_call occurrences
let count_place occurrences = count_where is_place occurrences
let count_client_mint occurrences =
  count_where is_client_mint occurrences

let count_probe occurrences = count_where is_probe occurrences

let count_closure_argument occurrences =
  count_where has_closure_argument occurrences

let count_argument_count count occurrences =
  count_where (fun o -> argument_count o = count) occurrences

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
