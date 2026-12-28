(*
   Completeness deepening round 67 (2026-12-26, tools line): body-level
   surface opened in round 30 (primary-lens total 64,250; rounds 30-66
   bodied predicate/error/panic/runtime macros, loop transfer, async
   move blocks, the whole [return] lens and let families through the
   chained-receiver message-extraction bindings of round 66, 44,963
   remaining); this round bodies the next coherent family, the
   remaining fallible let bindings whose initializer is not a plain
   method call -- a [let] statement whose initializer ends in a
   single [?] propagation step over a plain call
   [let x = f(<args>)?;] (240), an associated-function call
   [let x = Path::f(<args>)?;] (166), a turbofish call
   [let x = Path::f::<T>(<args>)?;] or
   [let x = <chain>.collect::<Result<..>>()?;] (32), a macro call
   [let x = tokio::try_join!(..)?;] (4), a bare place
   [let x = value?;] (26) or the one [unsafe] block
   [let server = unsafe { .. }?;], 469 occurrences.  The [?]
   unwraps the [Result] / [Option] inside the binding: on the
   success variant the payload binds, on the error variant the
   enclosing function returns (converting the error through
   [From]) before the name exists, so a failed call cannot leave
   a half-bound name or a default value.  Masked census as in
   round 30 (string/comment/char-literal masked for detection,
   original text kept for verbatim excerpts; 636 files,
   reproducing round 30's [let] 21,822 exactly as a census check);
   if-let / while-let / let-chain heads excluded from this family
   as in earlier rounds, and a plain method-call receiver
   ([let x = recv.method(..)?;], 287 fresh) is not this family --
   it stays in the [let] remainder as its own later family.  The
   shape occurs 805 times as a statement binding; 336 were
   already bodied in rounds 40-66 under their pattern, await,
   zero-argument or message-extraction partitions, so this round
   bodies the remaining 469 and no occurrence is deducted twice
   (checked by source and line against every earlier registry).
   Patterns: plain identifier 407, tuple 34, [mut] identifier 22,
   struct destructure 6 (the parsed-argument bindings
   [let EnvironmentInfoArgs { environment_id } =
   parse_arguments(arguments)?;] and kin).  Bound names led by
   [key] 31, [arguments] 16, [args] 10, [server] 10, [program] 9;
   callee leaves led by [compute_store_key] 35, [parse] 29,
   [cargo_bin] 20, [to_value] 13, [collect] 12.  Argument counts:
   0 in 20 (the turbofish [collect] / [next_value] tails), 1 in
   227, 2 in 122, 3 in 37, 4 in 22, 5 or more in 14; place and
   block carry none.  Test-file 148, production-file 321; 17 of
   18 crates carry any: rmcp-client 191, core/tools 71,
   shell-command 42, git-utils 34, code-mode-host 22,
   apply-patch 21, codex-mcp 21, code-mode-runtime 17,
   exec-server-protocol 14, tools 8, code-mode 7, execpolicy 7,
   code-mode-protocol 5, file-search 4, file-system 3,
   file-watcher 1, core/unified_exec 1 (ext/goal none).
   Contexts: after [;] 290, block head after [{] 153, after [}]
   26.  Terminator [;] throughout; exactly one trailing [?]
   each, 388 single-line, spans total 832 lines, longest 18.
   Semantics, as Rust defines them.  The initializer evaluates
   first, left to right -- arguments, receiver chain, macro
   expansion -- and only then does the [?] step run, inside the
   binding: success binds the payload (the pattern, plain, [mut],
   tuple or struct, destructures only the unwrapped value),
   failure returns from the enclosing function with the error
   converted, before any name is bound.  Nothing is bound until
   the propagation yields, so a failed parse, store-key
   computation or credential load cannot fall through with a
   default.  Sampled production decisions match the bodied texts
   and fail closed: the environment-info handler
   ([let EnvironmentInfoArgs { environment_id } =
   parse_arguments(arguments)?;] in environment_info.rs)
   propagates a malformed argument payload rather than selecting
   a default environment, the OAuth store key
   ([let key = compute_store_key(server_name, url)?;] in
   oauth.rs, 35 sites) propagates rather than keying credentials
   under a fallback identity, and the MCP resource handler
   ([let server_key =
   resolve_resource_server(step, server, environment_id
   .as_deref())?;] in mcp_resource.rs) propagates rather than
   reading from an unresolved server; no production deviation
   found this round.  This module is the shared semantic core;
   the four sibling registry modules body all 469 occurrences
   semantic 1:1 (source, line, end_line, pattern_kind,
   call_kind, context, terminator, binding text verbatim with
   whitespace outside string literals collapsed and comments
   dropped, since collapsing would let a line comment swallow
   the following code): codex_core_body_let_fallible_call_
   semantics.ml (core 72), codex_mcp_body_let_fallible_call_
   semantics.ml (codex-mcp 21),
   codex_rmcp_client_body_let_fallible_call_semantics.ml
   (rmcp-client 191), codex_tools_body_let_fallible_call_
   semantics.ml (remaining crates 185).  [pattern] /
   [binding_name] / [initializer_text] split the text at the
   binding [=], [pattern_kind] and [call_kind] (agreeing with
   every registry field) classify the pattern and the fallible
   initializer, [callee_text] / [callee_leaf] /
   [argument_count] / [try_tail_count] / [is_fallible_call] /
   [question_count] / [has_closure_argument] and the kind
   predicates read the binding's own shape, with string literals
   (raw strings included) masked before any bracket scan so a
   parenthesis or [?] inside a string argument cannot move the
   tail boundary.  Host effects stay with the caller via [run]'s
   check callback.  ococ overlap: OCaml [let x = f ()] binds a
   synchronously produced value and raises or returns a result
   explicitly; there is no [?] propagation operator that exits
   the enclosing function before the name binds; registered
   only, no replacement.
*)


type fallible_call_let = {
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
    (* [i] at the [r] of [r#*".."#*] (or the [b] of
       [br#*".."#*]); returns the end position or -1. *)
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

(* The initializer with any trailing [?] propagations
   stripped, and how many there were: exactly one in
   this family, the step that returns from the
   enclosing function on the error variant before the
   name binds. *)
let initializer_core occurrence =
  let s = initializer_text occurrence in
  let rec strip t count =
    let t = trim t in
    if ends_with t "?" then
      strip (String.sub t 0 (String.length t - 1)) (count + 1)
    else (t, count)
  in
  strip s 0

let try_tail_count occurrence = snd (initializer_core occurrence)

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
  let core, _ = initializer_core occurrence in
  matching_open (mask_literals core)

(* The text before the tail call's [(], trimmed:
   [<receiver>.expect], [<receiver>.context] or
   [<receiver>.with_context] in this family. *)

let ends_with_dot_ident masked =
  let n = String.length masked in
  let rec ident_start i =
    if i >= 0 && is_ident_char masked.[i] then ident_start (i - 1)
    else i
  in
  let dot = ident_start (n - 1) in
  dot >= 0 && dot < n - 1 && masked.[dot] = '.'

(* Last position of [needle] in [haystack], or -1. *)
let find_last haystack needle =
  let n = String.length haystack and m = String.length needle in
  let rec go i found =
    if i + m > n then found
    else if String.sub haystack i m = needle then go (i + 1) i
    else go (i + 1) found
  in
  go 0 (-1)

(* The callee text before the tail call's [(], trimmed:
   [<fn>], [<Path>::<fn>], [<chain>.<method>::<T>] or
   [<path>!] in this family; empty for a place or a
   block, which carry no call. *)
let callee_text occurrence =
  let core, _ = initializer_core occurrence in
  let open_pos = tail_call_open occurrence in
  if open_pos < 0 then ""
  else trim (String.sub core 0 open_pos)

(* The call kind, derived as the census classified it:
   [plain-call] (240) for a bare in-scope function,
   [path-call] (166) for an associated function,
   [turbofish-call] (32) where explicit type arguments
   close the callee (associated or method chain alike,
   as in round 66), [macro-call] (4), [place] (26) for
   a bare already-computed [Result] / [Option] and
   [block] (1) for the [unsafe] block.  A plain method
   call ([recv.method(..)?]) is classified
   [method-call] but rejected here: it is its own
   later family.  The registry [call_kind] field
   carries the same value. *)
let call_kind occurrence =
  let core, _ = initializer_core occurrence in
  let masked_core = mask_literals core in
  if ends_with masked_core ")" then
    let callee = callee_text occurrence in
    let masked = mask_literals callee in
    if ends_with masked "!" then "macro-call"
    else if
      contains masked "::<"
      && ends_with
           (trim
              (String.sub masked
                 (find_last masked "::<")
                 (String.length masked
                  - find_last masked "::<")))
           ">"
    then "turbofish-call"
    else if ends_with_dot_ident masked then "method-call"
    else if is_ident_text callee then "plain-call"
    else if
      contains callee "::"
      && (let rec go i =
            i >= String.length callee
            || ((is_ident_char callee.[i] || callee.[i] = ':')
               && go (i + 1))
          in
          go 0)
    then "path-call"
    else "other-call"
  else if
    starts_with masked_core "unsafe {"
    || starts_with masked_core "unsafe{"
  then "block"
  else if
    is_ident_text core
    || (contains core "."
        && (let rec go i =
              i >= String.length core
              || ((is_ident_char core.[i] || core.[i] = '.')
                 && go (i + 1))
            in
            go 0))
  then "place"
  else "other"

(* The callee leaf: the last step of the callee
   ([compute_store_key] 35, [parse] 29, [cargo_bin]
   20); a macro [!] and a turbofish segment are
   dropped before the leaf is read, a place is its own
   leaf and a block carries none. *)
let callee_leaf occurrence =
  let core, _ = initializer_core occurrence in
  let base =
    if call_kind occurrence = "place" then core
    else
      let callee = callee_text occurrence in
      let masked = mask_literals callee in
      let callee =
        if contains masked "::<" then
          trim
            (String.sub callee 0 (find_last masked "::<"))
        else callee
      in
      if ends_with callee "!" then
        trim (String.sub callee 0 (String.length callee - 1))
      else callee
  in
  let bmasked = mask_literals base in
  let n = String.length bmasked in
  let rec skip i =
    if i >= 0 && not (is_ident_char bmasked.[i]) then skip (i - 1)
    else i
  in
  let last = skip (n - 1) in
  let rec start i =
    if i >= 0 && is_ident_char bmasked.[i] then start (i - 1)
    else i
  in
  let first = start last + 1 in
  if last < 0 || first > last then ""
  else String.sub base first (last - first + 1)

(* How many arguments the tail call carries: top-level
   commas in the masked argument text, a trailing
   comma not counting as another argument, and a
   string-literal argument counting even though it
   masks to blanks.  [-1] for a place or a block,
   which carry no call. *)
let argument_count occurrence =
  let core, _ = initializer_core occurrence in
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

(* This family: a [let] statement (plain, [mut], tuple
   or struct pattern) whose initializer is exactly a
   plain / path / turbofish / macro call, a bare place
   or an [unsafe] block, closed by exactly one [?]
   propagation and a [;].  A plain method call (the
   later family), an [.await] tail (the await
   families), an [.expect(..)] extraction (rounds
   65/66), a double [??], a let-else form, an
   infallible call with no [?] and a string argument
   merely mentioning [?] are all rejected. *)
let is_fallible_call occurrence =
  starts_with occurrence.text "let "
  && ends_with occurrence.text ";"
  && (pattern_kind occurrence = "ident"
      || pattern_kind occurrence = "mut-ident"
      || pattern_kind occurrence = "tuple"
      || pattern_kind occurrence = "struct")
  && try_tail_count occurrence = 1
  && (call_kind occurrence = "plain-call"
      || call_kind occurrence = "path-call"
      || call_kind occurrence = "turbofish-call"
      || call_kind occurrence = "macro-call"
      || call_kind occurrence = "place"
      || call_kind occurrence = "block")

let is_plain_call occurrence = call_kind occurrence = "plain-call"
let is_path_call occurrence = call_kind occurrence = "path-call"

let is_turbofish_call occurrence =
  call_kind occurrence = "turbofish-call"

let is_macro_call occurrence = call_kind occurrence = "macro-call"
let is_place occurrence = call_kind occurrence = "place"
let is_block occurrence = call_kind occurrence = "block"

(* How many [?] steps the whole binding carries (501
   across the family: the 469 tails plus 32 inner
   propagations inside the arguments or chain).
   Counted on the masked text so a string argument
   mentioning [?] does not count. *)
let question_count occurrence =
  let s = mask_literals occurrence.text in
  let rec go i count =
    if i >= String.length s then count
    else if s.[i] = '?' then go (i + 1) (count + 1)
    else go (i + 1) count
  in
  go 0 0

(* A closure or [async move] block passed anywhere in
   the binding (10: the [collect] mapping closures and
   the watcher / lock-contention callbacks). *)
let has_closure_argument occurrence =
  let masked = mask_literals occurrence.text in
  contains masked "async move" || contains masked "|"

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

let count_binding_name name occurrences =
  count_where (fun o -> binding_name o = name) occurrences

let count_callee_leaf name occurrences =
  count_where (fun o -> callee_leaf o = name) occurrences

let count_test_source occurrences =
  count_where is_test_source occurrences

let count_single_line occurrences =
  count_where is_single_line occurrences

let count_mutable occurrences = count_where is_mutable occurrences

let count_fallible_call occurrences =
  count_where is_fallible_call occurrences

let count_plain_call occurrences =
  count_where is_plain_call occurrences

let count_path_call occurrences =
  count_where is_path_call occurrences

let count_turbofish_call occurrences =
  count_where is_turbofish_call occurrences

let count_macro_call occurrences =
  count_where is_macro_call occurrences

let count_place occurrences = count_where is_place occurrences
let count_block occurrences = count_where is_block occurrences

let count_closure_argument occurrences =
  count_where has_closure_argument occurrences

let count_try_tail count occurrences =
  count_where (fun o -> try_tail_count o = count) occurrences

let count_argument_count count occurrences =
  count_where (fun o -> argument_count o = count) occurrences

(* Every registry [pattern_kind] / [call_kind] agrees
   with the kind derived from the bodied text. *)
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
