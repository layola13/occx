(*
   Completeness deepening round 48 (2026-12-25, tools line):
   body-level surface opened in round 30 (primary-lens total
   64,250; predicate macros 769 bodied round 30, anyhow error
   macros 391 round 31, panic macros 509 round 32, runtime
   macros 553 round 33, loop-transfer keywords 439 round 34,
   [async move] blocks 417 round 35, success-constructor
   returns 463 round 36, empty returns 541 round 37, error-
   constructor returns 619 round 38, plain-value returns 575
   round 39 closing the [return] lens, Option/Result
   constructor let-else bindings 482 round 40, let-match
   bindings 532 round 41, let conditional/block bindings 514
   round 42, type-ascribed let bindings 457 round 43, discard-
   pattern let bindings 453 round 44, struct-literal let
   bindings 534 round 45, Arc::new let bindings 547 round 46,
   conversion-constructor let bindings 490 round 47, 54,966
   remaining); this round bodies the next coherent family, the
   remaining let-else bindings [let <pat> = <expr> else {
   <diverge> };] whose pattern is not a bare [Some]/[Ok]/[Err]
   constructor -- the residual partition of the let-else
   subset lens inside the [let] primary lens, so this round
   closes the let-else lens round 40 opened -- 336
   occurrences.
   Masked census as in round 30 (string/comment/char-literal
   masked for detection, original text kept for verbatim
   excerpts; 636 files, hashless raw strings masked as raw
   strings as corrected in round 42), reproducing round 30's
   [matches!] 703, [while] 117, [loop] 101, [.await] 6,995,
   [break] 135, [continue] 304 and unsafe blocks 48 exactly as
   census checks ([let] recounts 21,822, [?] 5,795, [if] 4,868
   and [match] 1,504, each within a few of the registered
   figure, so registered figures are kept for the lens
   arithmetic). A let-else occurrence is a [let] statement
   (not an [if let] / [while let] / let-chain head after [&&],
   and not a block-scrutinee [let x = if .. else ..] whose
   [else] belongs to the [if]) with a top-level [else]
   diverging block: 818 in all, of which 482 were bodied in
   round 40 under their [Some]/[Ok]/[Err] constructor; this
   round bodies the remaining 336 and no occurrence is
   deducted twice. The recount is 2 over round 40's registered
   816 / 334 residual: two bare [Some] let-else bindings the
   round 40 census missed ([let Some(m) = matches.next()] in
   apply-patch invocation and [let Some(ip) = loopback_ip(..)]
   in rmcp-client oauth login) are bodied here with the
   residual, so the lens closes at zero by recount rather than
   by the registered figure. Patterns: constructor 187 (led by
   [ToolPayload::Function] 23, [RuntimeResponse::Result] 21,
   [ToolSpec::Namespace] 17, [ToolSpec::Function] 16 and
   [ToolSpec::Freeform] 15; the two bare [Some] above
   included), struct 113 (led by
   [McpServerTransportConfig::Stdio] 13 and [::StreamableHttp]
   11), slice 27, tuple 9; 103 distinct pattern heads. 106
   patterns carry a [..] rest, 3 a [mut] sub-binding, none a
   [ref]. Else-block first-statement divergence heads:
   [panic!] 216, [return] 74, [bail!] 19, [unreachable!] 17,
   [continue] 8, other statement sequences that still diverge
   by their end 2. Scrutinees: 69 are references, 16 contain
   an [.await] suspension, 8 a [?] try operator, 6 a
   [.clone()], 1 a macro invocation. Test-file 220,
   production-file 116; 14 of 18 crates carry any: core/tools
   136, codex-mcp 66, code-mode-runtime 44, rmcp-client 37,
   code-mode-host 16, code-mode 9, core/unified_exec 9, tools
   7, shell-command 4, ext/goal 2, file-search 2, git-utils 2,
   apply-patch 1, file-system 1; code-mode-protocol, exec-
   server-protocol, execpolicy and file-watcher none. Contexts
   (what immediately precedes the binding): after [;] 226,
   block head after [{] 91, after [}] 19. Terminator [;]
   throughout. Bodies: none single-line, spans total 1,514
   lines, longest 18. Verbatim full-text presence in prior
   body text (OCaml-escaped, whitespace-normalised): 1 of 336
   already present inside earlier bodies and re-bodied here so
   the cluster denominator closes.

   Semantics, as Rust defines them. [let <pat> = <expr> else {
   <diverge> };] evaluates [<expr>] once -- including any
   [.await] suspension (16) or [?] propagation (8) inside it,
   either of which can still divert first -- and matches it
   against the refutable pattern: on a match the sub-bindings
   bind (by value or [mut] as written; a [..] rest in 106
   patterns discards the unnamed fields or elements) and
   execution continues with those bindings in scope for the
   rest of the enclosing block; on a mismatch the else block
   runs and must diverge ([panic!] 216, [return] 74, [bail!]
   19, [unreachable!] 17, [continue] 8), so no binding is ever
   observed uninitialised and no fallthrough path exists. The
   constructor patterns (187) are the variant-dispatch form:
   [let ToolPayload::Function { arguments } =
   &invocation.payload else { return Err(RespondToModel(..))
   };] is where a handler rejects every non-function payload,
   and the [ToolSpec] / [RuntimeResponse] / [EventMsg] heads
   do the same for spec, code-mode result and elicitation
   shapes. The struct patterns (113) destructure a named
   record only when its enclosing variant matched, as in [let
   McpServerTransportConfig::Stdio { env: Some(env), .. } =
   &config.transport else { return None; };], where the nested
   [Some] makes the whole binding refutable. The slice
   patterns (27) fix an exact arity -- [let [owner, repo, ..]
   = components.as_slice() else { return None; };] binds the
   first two path components only when at least two exist --
   and the tuple patterns (9) require every component
   constructor to match at once. Unlike [if let], the bindings
   outlive the statement; unlike [unwrap]/[expect], the
   failure path is an explicit diverging block rather than a
   panic, which is why the production occurrences return a
   domain error or [None] while the test occurrences (220,
   mostly [panic!]) assert the expected shape. This module is
   the shared semantic core; the four sibling registry modules
   body all 336 occurrences semantic 1:1 (source, line,
   end_line, pattern_kind, divergence_kind, context,
   terminator, binding text verbatim with whitespace outside
   string literals collapsed and comments dropped, since
   collapsing would let a line comment swallow the following
   code): codex_core_body_let_else_destructure_semantics.ml
   (core 145),
   codex_mcp_body_let_else_destructure_semantics.ml (codex-mcp
   66),
   codex_rmcp_client_body_let_else_destructure_semantics.ml
   (rmcp-client 37),
   codex_tools_body_let_else_destructure_semantics.ml
   (remaining crates 88). [pattern] / [scrutinee] /
   [else_block] split the text at the binding [=] and the top-
   level [else] on the masked text, [pattern_head] reads the
   constructor/struct path, [pattern_kind] and
   [divergence_kind] (agreeing with every registry field)
   classify the pattern form and the else block's first
   statement head, [has_rest] / [has_mut] scan the masked
   pattern, [has_await] / [has_question_mark] / [has_macro] /
   [has_clone] / [is_reference_scrutinee] scan the masked
   scrutinee; host effects stay with the caller via [run]'s
   check callback. ococ overlap: OCaml has no Rust let-else
   surface (its refutable bindings go through [match] and
   exceptions); registered only, no replacement.
*)

type let_else_destructure = {
  source : string;
  line : int;
  end_line : int;
  pattern_kind : string;
  divergence_kind : string;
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
let is_ctor_pattern occurrence = occurrence.pattern_kind = "ctor"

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

(* Mask string/char literals and comments (blanked,
   newlines and length kept) so body scans count
   code only, as the census did. *)
let mask text =
  let n = String.length text in
  let out = Bytes.of_string text in
  let blank i = if Bytes.get out i <> '\n' then Bytes.set out i ' ' in
  let is_ident c =
    (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
    || (c >= '0' && c <= '9') || c = '_'
  in
  let rec blank_range i j =
    if i < j && i < n then begin
      blank i;
      blank_range (i + 1) j
    end
  in
  let rec go i =
    if i >= n then ()
    else if i + 1 < n && text.[i] = '/' && text.[i + 1] = '/' then begin
      let rec line j =
        if j < n && text.[j] <> '\n' then line (j + 1) else j
      in
      let j = line i in
      blank_range i j;
      go j
    end
    else if i + 1 < n && text.[i] = '/' && text.[i + 1] = '*' then begin
      let rec block j depth =
        if j >= n || depth = 0 then j
        else if j + 1 < n && text.[j] = '/' && text.[j + 1] = '*'
        then block (j + 2) (depth + 1)
        else if j + 1 < n && text.[j] = '*' && text.[j + 1] = '/'
        then block (j + 2) (depth - 1)
        else block (j + 1) depth
      in
      let j = block (i + 2) 1 in
      blank_range i j;
      go j
    end
    else if
      (text.[i] = 'r'
       && i + 1 < n
       && (text.[i + 1] = '"' || text.[i + 1] = '#')
       && (i = 0 || not (is_ident text.[i - 1])
          || (text.[i - 1] = 'b'
             && (i < 2 || not (is_ident text.[i - 2])))))
    then begin
      (* Raw string r#"..."# / r"..." (the [b] of
         br#.. is kept, harmless). *)
      let rec hashes j =
        if j < n && text.[j] = '#' then hashes (j + 1) else j
      in
      let h_end = hashes (i + 1) in
      if h_end < n && text.[h_end] = '"' then begin
        let count = h_end - (i + 1) in
        let close = "\"" ^ String.make count '#' in
        let rec find j =
          if j + String.length close > n then n
          else if String.sub text j (String.length close) = close
          then j + String.length close
          else find (j + 1)
        in
        let j = find (h_end + 1) in
        blank_range i j;
        go j
      end
      else go (i + 1)
    end
    else if
      text.[i] = '"'
      || (text.[i] = 'b' && i + 1 < n && text.[i + 1] = '"'
         && (i = 0 || not (is_ident text.[i - 1])))
    then begin
      let start = if text.[i] = 'b' then i + 2 else i + 1 in
      let rec scan j =
        if j >= n then n
        else if text.[j] = '\\' then scan (j + 2)
        else if text.[j] = '"' then j + 1
        else scan (j + 1)
      in
      let j = scan start in
      blank_range i j;
      go j
    end
    else if
      text.[i] = '\''
      && i + 2 < n
      && (text.[i + 2] = '\'' || text.[i + 1] = '\\')
      && (i = 0 || not (is_ident text.[i - 1]))
    then begin
      (* Char literal 'x' / '\n' / '\u{..}'; a
         lifetime ['a] has no closing quote in this
         position and is left alone. *)
      let rec scan j =
        if j >= n then n
        else if text.[j] = '\\' then scan (j + 2)
        else if text.[j] = '\'' then j + 1
        else scan (j + 1)
      in
      let j = scan (i + 1) in
      blank_range i j;
      go j
    end
    else go (i + 1)
  in
  go 0;
  Bytes.to_string out

(* Position of the binding [=] on the masked text:
   no pattern in this family contains a top-level
   [=], so the first [=] that is not part of [==] /
   [=>] and does not follow [!] / [<] / [>] is it. *)
let binding_eq occurrence =
  let m = mask occurrence.text in
  let n = String.length m in
  let rec go i =
    if i >= n then None
    else if
      m.[i] = '=' && i > 0
      && not (i + 1 < n && (m.[i + 1] = '=' || m.[i + 1] = '>'))
      && not (m.[i - 1] = '=' || m.[i - 1] = '!'
              || m.[i - 1] = '<' || m.[i - 1] = '>')
    then Some i
    else go (i + 1)
  in
  go 3

(* The pattern between [let] and the binding [=]. *)
let pattern occurrence =
  match binding_eq occurrence with
  | Some eq -> trim (String.sub occurrence.text 3 (eq - 3))
  | None -> ""

(* The bound name without a leading [mut]. *)
let binding_name occurrence =
  let p = pattern occurrence in
  if starts_with p "mut " then trim (String.sub p 4 (String.length p - 4))
  else p

let is_mutable occurrence = starts_with (pattern occurrence) "mut "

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

let is_ident_char c =
  (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
  || (c >= '0' && c <= '9') || c = '_'

(* The masked initializer, trimmed: classification
   scans run on this so string contents never count
   as heads, macros or operators. *)
let masked_initializer occurrence =
  trim (mask (initializer_text occurrence))



(* The top-level [else] of the masked text: depth
   zero, word-bounded, after the binding [=].  The
   scrutinee may itself contain [if .. else ..] or
   closures, but those sit inside delimiters or
   after a scrutinee head this census excluded. *)
let else_pos occurrence =
  let m = mask occurrence.text in
  let n = String.length m in
  let start =
    match binding_eq occurrence with Some eq -> eq + 1 | None -> 0
  in
  let rec go i depth =
    if i + 4 > n then None
    else if m.[i] = '(' || m.[i] = '[' || m.[i] = '{' then
      go (i + 1) (depth + 1)
    else if m.[i] = ')' || m.[i] = ']' || m.[i] = '}' then
      go (i + 1) (depth - 1)
    else if
      depth = 0
      && String.sub m i 4 = "else"
      && not (is_ident_char m.[i - 1])
      && (i + 4 >= n || not (is_ident_char m.[i + 4]))
    then Some i
    else go (i + 1) depth
  in
  go start 0

(* The scrutinee between [=] and the top-level
   [else]. *)
let scrutinee occurrence =
  match (binding_eq occurrence, else_pos occurrence) with
  | Some eq, Some ep ->
      trim (String.sub occurrence.text (eq + 1) (ep - eq - 1))
  | _ -> initializer_text occurrence

let masked_scrutinee occurrence = trim (mask (scrutinee occurrence))

(* The diverging else block, braces included,
   without the final [;]. *)
let else_block occurrence =
  match else_pos occurrence with
  | Some ep ->
      let len = String.length occurrence.text in
      let stop =
        if len > ep && occurrence.text.[len - 1] = ';' then len - 1
        else len
      in
      trim (String.sub occurrence.text (ep + 4) (stop - ep - 4))
  | None -> ""

(* The constructor/struct path heading the pattern;
   empty for slice and tuple patterns. *)
let pattern_head occurrence =
  let p = trim (mask (pattern occurrence)) in
  let n = String.length p in
  let rec take i =
    if i < n && (is_ident_char p.[i] || p.[i] = ':') then take (i + 1)
    else i
  in
  String.sub p 0 (take 0)

(* The pattern form, derived as the census
   classified it; the registry [pattern_kind] field
   carries the same value.  The first top-level
   delimiter decides: [(] constructor, [{] struct;
   a leading [[(] is slice/tuple. *)
let pattern_kind occurrence =
  let p = trim (mask (pattern occurrence)) in
  let n = String.length p in
  if n > 0 && p.[0] = '[' then "slice"
  else if n > 0 && p.[0] = '(' then "tuple"
  else
    let rec go i depth =
      if i >= n then "ctor"
      else if p.[i] = '{' && depth = 0 then "struct"
      else if p.[i] = '(' && depth = 0 then "ctor"
      else if p.[i] = '(' || p.[i] = '[' || p.[i] = '{' then
        go (i + 1) (depth + 1)
      else if p.[i] = ')' || p.[i] = ']' || p.[i] = '}' then
        go (i + 1) (depth - 1)
      else go (i + 1) depth
    in
    go 0 0

(* The else block's first statement head, as the
   census classified it; the registry
   [divergence_kind] field carries the same value. *)
let divergence_kind occurrence =
  let b = trim (mask (else_block occurrence)) in
  let inner =
    if starts_with b "{" then
      trim (String.sub b 1 (String.length b - 1))
    else b
  in
  let n = String.length inner in
  let rec take i =
    if i < n && (is_ident_char inner.[i] || inner.[i] = ':') then
      take (i + 1)
    else i
  in
  let head = String.sub inner 0 (take 0) in
  let last =
    match String.rindex_opt head ':' with
    | Some i -> String.sub head (i + 1) (String.length head - i - 1)
    | None -> head
  in
  if
    List.mem last
      [ "return"; "continue"; "break"; "panic"; "bail"; "unreachable" ]
  then last
  else "other"

let has_rest occurrence = contains (mask (pattern occurrence)) ".."

let has_mut occurrence =
  contains (mask (pattern occurrence)) "mut "

let is_reference_scrutinee occurrence =
  starts_with (masked_scrutinee occurrence) "&"

let remove_spaces s =
  let buf = Buffer.create (String.length s) in
  String.iter
    (fun c ->
      if c <> ' ' && c <> '\n' && c <> '\t' then Buffer.add_char buf c)
    s;
  Buffer.contents buf

(* An [.await] suspension inside the scrutinee: it
   suspends before the pattern is tried. *)
let has_await occurrence =
  contains (remove_spaces (masked_scrutinee occurrence)) ".await"

(* A [?] try operator inside the scrutinee: its
   propagation can divert before the else block. *)
let has_question_mark occurrence =
  contains (masked_scrutinee occurrence) "?"

(* A macro invocation inside the scrutinee: an
   identifier immediately followed by [!] and a
   delimiter, so [!=] never counts. *)
let has_macro occurrence =
  let m = masked_scrutinee occurrence in
  let n = String.length m in
  let rec delimiter j =
    j < n
    && (m.[j] = '(' || m.[j] = '[' || m.[j] = '{'
        || (m.[j] = ' ' && delimiter (j + 1)))
  in
  let rec go i =
    i + 2 < n
    && ((is_ident_char m.[i] && m.[i + 1] = '!' && delimiter (i + 2))
        || go (i + 1))
  in
  go 0

let has_clone occurrence =
  contains (remove_spaces (masked_scrutinee occurrence)) ".clone("

let count_where pred occurrences =
  List.length (List.filter pred occurrences)

let count_pattern_kind name occurrences =
  count_where (fun o -> o.pattern_kind = name) occurrences

let count_divergence_kind name occurrences =
  count_where (fun o -> o.divergence_kind = name) occurrences

let count_context name occurrences =
  count_where (fun o -> o.context = name) occurrences

let count_terminator name occurrences =
  count_where (fun o -> o.terminator = name) occurrences

let count_test_source occurrences =
  count_where is_test_source occurrences

let count_single_line occurrences =
  count_where is_single_line occurrences

let count_with_rest occurrences = count_where has_rest occurrences
let count_with_mut occurrences = count_where has_mut occurrences

let count_reference_scrutinee occurrences =
  count_where is_reference_scrutinee occurrences

let count_with_await occurrences = count_where has_await occurrences

let count_with_question_mark occurrences =
  count_where has_question_mark occurrences

let count_with_macro occurrences = count_where has_macro occurrences

let count_with_clone occurrences = count_where has_clone occurrences

(* Every registry [pattern_kind] / [divergence_kind]
   agrees with the form derived from the bodied
   text. *)
let count_pattern_kind_agree occurrences =
  count_where (fun o -> pattern_kind o = o.pattern_kind) occurrences

let count_divergence_kind_agree occurrences =
  count_where
    (fun o -> divergence_kind o = o.divergence_kind)
    occurrences

let find ~source ~line occurrences =
  List.find_opt
    (fun o -> o.source = source && o.line = line)
    occurrences
