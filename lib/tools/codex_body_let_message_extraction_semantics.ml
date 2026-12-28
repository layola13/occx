(*
   Completeness deepening round 65 (2026-12-26, tools line): body-level
   surface opened in round 30 (primary-lens total 64,250; rounds 30-64
   bodied predicate/error/panic/runtime macros, loop transfer, async
   move blocks, the whole [return] lens and let families through the
   await-chain bindings of round 64, 45,855 remaining); this round
   bodies the next coherent family, the message-annotated extraction
   let bindings whose receiver is a plain or path call -- a [let]
   statement whose initializer is exactly a free-function call
   [let x = f(<args>).expect(msg);] (240) or an associated-function
   call [let x = Path::f(<args>).expect(msg);] (242), where the tail
   step carries a message: [.expect(msg)] (450, panics with the
   message on the opposite variant), [.context(msg)?] (20, annotates
   and propagates; 2 bind the annotated error itself with no [?]) or
   [.with_context(|| format!(..))?] (12, lazily builds the message
   only on the error path), 482 occurrences in all.  Masked census
   as in round 30 (string/comment/char-literal masked for detection,
   original text kept for verbatim excerpts; 636 files, reproducing
   round 30's [let] 21,822 exactly as a census check); if-let /
   while-let / let-chain heads excluded from this family as in
   earlier rounds (none carries this shape), and a method-call or
   place receiver ([<recv>.method(..).expect(msg)], [<place>
   .expect(msg)]) is not this family -- the receiver must be exactly
   one plain or [::]-path call, which is what separates this family
   from the remaining message-extraction bindings.  The shape occurs
   637 times as a statement binding; 155 were already bodied in
   rounds 40-64 under their pattern or initializer partitions
   (type-ascribed, discard, struct and the like), leaving these 482
   fresh (checked by source and line against every earlier
   registry), so no occurrence is deducted twice.  Patterns: plain
   identifier 463, [mut] identifier 14, tuple 5.  Bound names led by
   [schema] 42, [dir] 28, [outcome] 25, [temp_dir] 23, [codex_home]
   21; receiver leaves led by [tempdir] 106, [new] 53,
   [parse_tool_input_schema] 44, [parse] 35, [to_value] 25.
   Receiver argument counts: 0 in 143, 1 in 237, 2 in 35, 3 in 34,
   4 or more in 33.  Test-file 340, production-file 142; 15 of 18
   crates carry any: core/tools 133, codex-mcp 69, git-utils 65,
   tools 64, rmcp-client 53, shell-command 20,
   exec-server-protocol 20, execpolicy 15, file-search 14,
   file-watcher 13, core/unified_exec 6, code-mode-runtime 4,
   code-mode-host 4, apply-patch 1, code-mode-protocol 1.
   Contexts: after [;] 266, block head after [{] 208, after [}] 8.
   Terminator [;] throughout; 30 end in a fallible [?;] tail (the
   [context] / [with_context] propagations), 271 single-line, spans
   total 1,869 lines, longest 49.  Semantics, as Rust and anyhow
   define them.  The receiver call runs first and yields an
   [Option] / [Result]; only then does the message step run, inside
   the binding -- [expect] panics with its message before the name
   exists, [context(..)?] annotates and propagates the error before
   the name exists, [with_context] evaluates its closure only when
   the receiver failed, and the two [context] bindings without [?]
   name the annotated error value itself.  Nothing is bound until
   the extraction yields, so a failed call cannot leave a
   half-bound name, and the pattern (plain, [mut] or tuple)
   destructures only the extracted value.  Sampled production
   decisions match the bodied texts: the OAuth callback parse
   ([Url::parse(server_url).with_context(..)?] in oauth_callback.rs)
   and the issuer binding ([Url::parse(..).context("OAuth
   authorization endpoint must be a valid URL")?] in
   issuer_binding.rs) fail closed -- an invalid URL propagates
   before [parsed] / [authorization_endpoint] binds, never a
   default endpoint -- and the merged-permissions extraction
   ([merge_permission_profiles(..).expect("merged permissions")] in
   handlers/mod.rs) panics rather than binding a partial profile;
   no production deviation found this round.  This module is the
   shared semantic core; the four sibling registry modules body all
   482 occurrences semantic 1:1 (source, line, end_line,
   pattern_kind, receiver_kind, tail_kind, context, terminator,
   binding text verbatim with whitespace outside string literals
   collapsed and comments dropped, since collapsing would let a
   line comment swallow the following code):
   codex_core_body_let_message_extraction_semantics.ml (core 139),
   codex_mcp_body_let_message_extraction_semantics.ml (codex-mcp
   69), codex_rmcp_client_body_let_message_extraction_semantics.ml
   (rmcp-client 53),
   codex_tools_body_let_message_extraction_semantics.ml (remaining
   crates 221).  [pattern] / [binding_name] / [initializer_text]
   split the text at the binding [=], [pattern_kind] /
   [receiver_kind] / [tail_kind] (agreeing with every registry
   field) classify the pattern, the receiver call and the message
   tail, [receiver_text] / [receiver_leaf] / [argument_count] /
   [message_text] / [try_tail_count] / [is_message_extraction] /
   [expect_count] / [has_closure_argument] and the kind predicates
   read the binding's own shape, with string literals (raw strings
   included) masked before any bracket scan so a parenthesis or
   [.expect] inside a message cannot move the tail boundary.  Host
   effects stay with the caller via [run]'s check callback.  ococ
   overlap: OCaml [let x = f ()] binds a synchronously produced
   value and raises or returns a result explicitly; there is no
   [.expect(msg)] / anyhow [context] extraction convention;
   registered only, no replacement.
*)


type message_extraction_let = {
  source : string;
  line : int;
  end_line : int;
  pattern_kind : string;
  receiver_kind : string;
  tail_kind : string;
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
   a bracket or [.expect] inside a message cannot move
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
   stripped, and how many there were: the [context] /
   [with_context] tails propagate (30), the [expect]
   tail never does, and the 2 [context] bindings
   without [?] name the annotated error itself. *)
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

(* Position of the [(] matching the final [)] of the
   masked initializer core, or -1 when the core does
   not end in a call. *)
let tail_call_open occurrence =
  let core, _ = initializer_core occurrence in
  let s = mask_literals core in
  let n = String.length s in
  if n = 0 || s.[n - 1] <> ')' then -1
  else
    let rec go i depth =
      if i < 0 then -1
      else if s.[i] = ')' then go (i - 1) (depth + 1)
      else if s.[i] = '(' then
        if depth = 1 then i else go (i - 1) (depth - 1)
      else go (i - 1) depth
    in
    go (n - 1) 0

(* The text before the tail call's [(], trimmed:
   [<receiver>.expect], [<receiver>.context] or
   [<receiver>.with_context] in this family. *)
let tail_callee occurrence =
  let core, _ = initializer_core occurrence in
  let open_pos = tail_call_open occurrence in
  if open_pos < 0 then ""
  else trim (String.sub core 0 open_pos)

(* The message tail, as the census classified it:
   [expect] / [context] / [with_context] when the
   initializer ends in that step, [other] otherwise.
   [with_context] is checked first, since it also
   ends in [context].  The registry [tail_kind] field
   carries the same value. *)
let tail_kind occurrence =
  let callee = tail_callee occurrence in
  let masked = mask_literals callee in
  if ends_with masked ".with_context" then "with_context"
  else if ends_with masked ".expect" then "expect"
  else if ends_with masked ".context" then "context"
  else "other"

(* The receiver expression before the message tail:
   the plain or path call whose [Option] / [Result]
   the tail extracts from. *)
let receiver_text occurrence =
  let callee = tail_callee occurrence in
  let suffix = "." ^ tail_kind occurrence in
  if tail_kind occurrence = "other" then ""
  else if ends_with callee suffix then
    trim
      (String.sub callee 0
         (String.length callee - String.length suffix))
  else
    (* Whitespace before the tail leaf, as in
       [<call> .expect(msg)]: drop the leaf and the
       dot separately. *)
    let leaf = tail_kind occurrence in
    if ends_with callee leaf then
      let before =
        trim
          (String.sub callee 0
             (String.length callee - String.length leaf))
      in
      if ends_with before "." then
        trim (String.sub before 0 (String.length before - 1))
      else ""
    else ""

(* Position of the [(] matching the receiver call's
   final [)], on the masked receiver text. *)
let receiver_call_open occurrence =
  let s = mask_literals (receiver_text occurrence) in
  let n = String.length s in
  if n = 0 || s.[n - 1] <> ')' then -1
  else
    let rec go i depth =
      if i < 0 then -1
      else if s.[i] = ')' then go (i - 1) (depth + 1)
      else if s.[i] = '(' then
        if depth = 1 then i else go (i - 1) (depth - 1)
      else go (i - 1) depth
    in
    go (n - 1) 0

(* The receiver callee: [tempdir], [Url::parse],
   [serde_json::to_value] and the like. *)
let receiver_callee occurrence =
  let recv = receiver_text occurrence in
  let open_pos = receiver_call_open occurrence in
  if open_pos < 0 then "" else trim (String.sub recv 0 open_pos)

(* The receiver kind, derived as the census
   classified it: [plain-call] for a free function,
   [path-call] for an associated function, [other]
   for a method-call or place receiver (not this
   family).  The registry [receiver_kind] field
   carries the same value. *)
let receiver_kind occurrence =
  let callee = receiver_callee occurrence in
  if is_ident_text callee then "plain-call"
  else if
    contains callee "::"
    && (let rec go i =
          i >= String.length callee
          || ((is_ident_char callee.[i] || callee.[i] = ':')
             && go (i + 1))
        in
        go 0)
  then "path-call"
  else "other"

(* The receiver leaf: the last path segment
   ([tempdir] 106, [new] 53, [parse] 35). *)
let receiver_leaf occurrence =
  let callee = receiver_callee occurrence in
  let n = String.length callee in
  let rec go i =
    if i >= 0 && is_ident_char callee.[i] then go (i - 1) else i
  in
  let start = go (n - 1) + 1 in
  if start >= n then "" else String.sub callee start (n - start)

(* How many arguments the receiver call carries
   (0 in 143, 1 in 237): top-level commas in the
   masked argument text, a trailing comma not
   counting as another argument. *)
let argument_count occurrence =
  let recv = receiver_text occurrence in
  let masked = mask_literals recv in
  let open_pos = receiver_call_open occurrence in
  let n = String.length masked in
  if open_pos < 0 || n = 0 then 0
  else
    let args =
      trim (String.sub masked (open_pos + 1) (n - open_pos - 2))
    in
    (* Emptiness is read on the original text: a lone
       string-literal argument masks to spaces but is
       still one argument. *)
    let original_args =
      trim (String.sub recv (open_pos + 1) (n - open_pos - 2))
    in
    if original_args = "" then 0
    else
      let rec go i depth count =
        if i >= String.length args then count
        else if args.[i] = '(' || args.[i] = '[' || args.[i] = '{'
        then go (i + 1) (depth + 1) count
        else if args.[i] = ')' || args.[i] = ']' || args.[i] = '}'
        then go (i + 1) (depth - 1) count
        else if args.[i] = ',' && depth = 0 then
          go (i + 1) depth (count + 1)
        else go (i + 1) depth count
      in
      let commas = go 0 0 0 in
      (* The trailing-comma test also reads the
         original text: a final string-literal argument
         masks to spaces and would leave the separating
         comma looking trailing. *)
      if ends_with original_args "," then commas else commas + 1

(* The message argument verbatim: a string literal
   for [expect] / [context], a [|| format!(..)]
   closure for [with_context]. *)
let message_text occurrence =
  let core, _ = initializer_core occurrence in
  let open_pos = tail_call_open occurrence in
  if open_pos < 0 then ""
  else
    trim
      (String.sub core (open_pos + 1)
         (String.length core - open_pos - 2))

(* This family: a [let] statement (plain, [mut] or
   tuple pattern) whose initializer is exactly a
   plain or path call followed by a message tail.
   A method-call or place receiver, an [unwrap] tail,
   an [expect] that is not the tail, a let-else form
   and a message merely mentioning [.expect] are all
   rejected. *)
let is_message_extraction occurrence =
  starts_with occurrence.text "let "
  && (pattern_kind occurrence = "ident"
      || pattern_kind occurrence = "mut-ident"
      || pattern_kind occurrence = "tuple")
  && tail_kind occurrence <> "other"
  && (receiver_kind occurrence = "plain-call"
      || receiver_kind occurrence = "path-call")
  && message_text occurrence <> ""

let is_expect_tail occurrence = tail_kind occurrence = "expect"
let is_context_tail occurrence = tail_kind occurrence = "context"

let is_with_context_tail occurrence =
  tail_kind occurrence = "with_context"

let is_plain_call_receiver occurrence =
  receiver_kind occurrence = "plain-call"

let is_path_call_receiver occurrence =
  receiver_kind occurrence = "path-call"

(* A fallible [?;] tail: the annotated error
   propagates before the name binds (30). *)
let is_fallible_tail occurrence = try_tail_count occurrence > 0

(* How many [expect] steps the whole binding carries
   (460 across the family: the 450 tails plus 10
   inner extractions inside receiver arguments).
   Counted on the masked text so a message mentioning
   [expect] does not count. *)
let expect_count occurrence =
  let s = mask_literals occurrence.text in
  let needle = ".expect(" in
  let n = String.length s and m = String.length needle in
  let rec go i count =
    if i + m > n then count
    else if String.sub s i m = needle then go (i + m) (count + 1)
    else go (i + 1) count
  in
  go 0 0

(* A closure or [async move] block passed anywhere in
   the binding (the [with_context] message closures
   and the receiver-argument closures). *)
let has_closure_argument occurrence =
  let masked = mask_literals occurrence.text in
  contains masked "async move" || contains masked "|"

let count_where pred occurrences =
  List.length (List.filter pred occurrences)

let count_pattern_kind name occurrences =
  count_where (fun o -> o.pattern_kind = name) occurrences

let count_receiver_kind name occurrences =
  count_where (fun o -> o.receiver_kind = name) occurrences

let count_tail_kind name occurrences =
  count_where (fun o -> o.tail_kind = name) occurrences

let count_context name occurrences =
  count_where (fun o -> o.context = name) occurrences

let count_terminator name occurrences =
  count_where (fun o -> o.terminator = name) occurrences

let count_binding_name name occurrences =
  count_where (fun o -> binding_name o = name) occurrences

let count_receiver_leaf name occurrences =
  count_where (fun o -> receiver_leaf o = name) occurrences

let count_test_source occurrences =
  count_where is_test_source occurrences

let count_single_line occurrences =
  count_where is_single_line occurrences

let count_mutable occurrences = count_where is_mutable occurrences

let count_message_extraction occurrences =
  count_where is_message_extraction occurrences

let count_expect_tail occurrences =
  count_where is_expect_tail occurrences

let count_context_tail occurrences =
  count_where is_context_tail occurrences

let count_with_context_tail occurrences =
  count_where is_with_context_tail occurrences

let count_plain_call_receiver occurrences =
  count_where is_plain_call_receiver occurrences

let count_path_call_receiver occurrences =
  count_where is_path_call_receiver occurrences

let count_fallible_tail occurrences =
  count_where is_fallible_tail occurrences

let count_closure_argument occurrences =
  count_where has_closure_argument occurrences

let count_try_tail count occurrences =
  count_where (fun o -> try_tail_count o = count) occurrences

let count_argument_count count occurrences =
  count_where (fun o -> argument_count o = count) occurrences

(* Every registry [pattern_kind] / [receiver_kind] /
   [tail_kind] agrees with the kind derived from the
   bodied text. *)
let count_pattern_kind_agree occurrences =
  count_where
    (fun o -> pattern_kind o = o.pattern_kind)
    occurrences

let count_receiver_kind_agree occurrences =
  count_where
    (fun o -> receiver_kind o = o.receiver_kind)
    occurrences

let count_tail_kind_agree occurrences =
  count_where (fun o -> tail_kind o = o.tail_kind) occurrences

let find ~source ~line occurrences =
  List.find_opt
    (fun o -> o.source = source && o.line = line)
    occurrences
