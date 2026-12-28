(* Completeness deepening round 46 (2026-12-25, tools
   line): body-level surface opened in round 30
   (primary-lens total 64,250; predicate macros 769
   bodied round 30, anyhow error macros 391 round 31,
   panic macros 509 round 32, runtime macros 553 round
   33, loop-transfer keywords 439 round 34, [async
   move] blocks 417 round 35, success-constructor
   returns 463 round 36, empty returns 541 round 37,
   error-constructor returns 619 round 38, plain-value
   returns 575 round 39 closing the [return] lens,
   Option/Result constructor let-else bindings 482
   round 40, let-match bindings 532 round 41, let
   conditional/block bindings 514 round 42,
   type-ascribed let bindings 457 round 43,
   discard-pattern let bindings 453 round 44,
   struct-literal let bindings 534 round 45, 56,003
   remaining); this round bodies the next coherent
   family, the remaining shared-ownership constructor
   let bindings [let <name> = Arc::new(<inner>);] --
   the initializer-head partition of the [let] primary
   lens where the bound value is moved into a fresh
   atomically reference-counted allocation, so the
   binding site is where shared ownership of that
   value begins -- 547 occurrences.  Masked census as
   in round 30 (string/comment/char-literal masked
   for detection, original text kept for verbatim
   excerpts; 636 files, hashless raw strings masked
   as raw strings as corrected in round 42),
   reproducing round 30's [matches!] 703, [while] 117,
   [loop] 101, [.await] 6,995, [break] 135,
   [continue] 304 and unsafe blocks 48 exactly as
   census checks ([let] recounts 21,815, [?] 5,797
   and [match] 1,504, each a few off the registered
   figure, so registered figures are kept for the
   lens arithmetic).  An Arc::new let occurrence is
   a [let] statement (not an [if let] / [while let] /
   let-chain head) whose initializer head is
   [Arc::new(]: 561 in all, of which 14 were already
   bodied under their pattern in rounds 40-45; this
   round bodies the remaining 547 and no occurrence
   is deducted twice.  Patterns: plain identifier
   546, [mut] identifier 1; no destructuring,
   discard, type-ascribed or let-else form remains in
   the family.  Inner values (what is moved into the
   Arc): call 181, sync-primitive constructor 154
   (AtomicUsize::new 41, Mutex::new 41, Notify::new
   35, AtomicBool::new 12, tokio::sync::Mutex::new
   6, tokio::sync::Notify::new 5, std::sync::Mutex
   ::new 3, OnceLock::new 3, Barrier::new 3,
   Semaphore::new 2, RwLock forms 2,
   tokio::sync::OnceCell::new 1), bare path 140 (an
   already-built value moved in: [turn] 58, [session]
   35, [manager] 20), struct literal 58, closure 5
   (all [move]), method call 5, macro 2, array
   literal 1, parenthesised tuple 1.  Call heads are
   led by FileWatcher::noop 16, RecordingDelegate
   ::default 15, ReleasableToolDelegate::default 11
   and RecordingHttpClient::default 8.  Binding
   names are led by [turn] 58, [session] 36,
   [delegate] 32, [client] 23, [manager] 23 and
   [watcher] 21.  9 bindings cast the result
   ([as Arc<dyn CoreToolRuntime>]), 17 nest another
   [Arc::new] inside the inner value.  Initializers:
   26 contain a macro invocation, 40 a [.clone()],
   24 an [.await] suspension, 19 a [?] try
   operator.  Test-file 449, production-file 98; 13
   of 18 crates carry any: core/tools 162, codex-mcp
   143, rmcp-client 91, code-mode-host 39,
   code-mode-runtime 32, file-watcher 23,
   core/unified_exec 15, file-search 15, code-mode
   13, git-utils 6, ext/goal 5, tools 2,
   code-mode-protocol 1; apply-patch, exec-server-
   protocol, execpolicy, file-system and
   shell-command none.  Contexts (what immediately
   precedes the binding): after [;] 443, block head
   after [{] 91, after [}] 13.  Terminators: plain
   [;] 547.  Bodies: 433 single-line, spans total
   1,288 lines, longest 26.  Verbatim full-text
   presence in prior body text (OCaml-escaped,
   whitespace-normalised): 9 of 547 already present
   inside earlier bodies and re-bodied here so the
   cluster denominator closes.

   Semantics, as Rust defines them.  [Arc::new(v)]
   evaluates [v], moves it into a fresh heap
   allocation beside an atomic strong count of one,
   and binds the sole owning handle; cloning the
   handle (elsewhere, [Arc::clone]) bumps the count
   rather than copying [v], and the value is dropped
   only when the last strong handle goes away, which
   is why the sync-primitive inners (154: a [Mutex],
   [Notify] or atomic behind the Arc) give every
   clone the same lock or counter, and why a bare
   path inner ([let turn = Arc::new(turn);], 140)
   is the exact point where a uniquely owned value
   becomes shareable across tasks and threads
   ([Arc<T>: Send + Sync] when [T] is).  The inner
   expression is evaluated before the allocation, so
   an [.await] or [?] inside it (24 / 19) can divert
   before any sharing begins, and a [move] closure
   inner (5) captures its environment into the
   shared allocation.  A struct-literal inner (58)
   builds the record in place and moves it in whole;
   the 9 [as Arc<dyn CoreToolRuntime>] casts erase
   the concrete type at the binding site, fixing the
   trait-object vtable the clones will dispatch
   through.  [Arc::downgrade] handles taken later do
   not keep the value alive; nothing at this binding
   site creates one.  The single [mut] binding makes
   the handle itself reassignable, not the shared
   value, which stays immutable through the Arc
   unless the inner type provides interior
   mutability.  This module is the shared semantic
   core; the four sibling registry modules body all
   547 occurrences semantic 1:1 (source, line,
   end_line, pattern_kind, inner_kind, context,
   terminator, binding text verbatim with whitespace
   outside string literals collapsed and comments
   dropped, since collapsing would let a line comment
   swallow the following code):
   codex_core_body_let_arc_new_semantics.ml (core
   177), codex_mcp_body_let_arc_new_semantics.ml
   (codex-mcp 143), codex_rmcp_client_body_let_arc_
   new_semantics.ml (rmcp-client 91),
   codex_tools_body_let_arc_new_semantics.ml
   (remaining crates 136).  [pattern] /
   [binding_name] / [initializer_text] split the text
   at the binding [=] on the masked text,
   [inner_text] reads the masked argument of the
   outer [Arc::new(..)] and [inner_kind] (agreeing
   with every registry [inner_kind]) classifies its
   head, [has_dyn_cast] reads the postfix cast,
   [has_nested_arc_new] / [has_await] /
   [has_question_mark] / [has_macro] / [has_clone] /
   [has_move_closure] scan the masked initializer;
   host effects stay with the caller via [run]'s
   check callback.  ococ overlap: OCaml values are
   already heap-allocated and shared by reference,
   the GC replaces the strong count, and there is no
   Arc/Weak distinction or [dyn] cast at a binding
   site; registered only, no replacement. *)

type let_arc_new = {
  source : string;
  line : int;
  end_line : int;
  pattern_kind : string;
  inner_kind : string;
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
let is_mut_pattern occurrence = occurrence.pattern_kind = "mut-ident"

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
   the pattern is an identifier (optionally [mut]),
   so the first [=] that is not part of [==] / [=>]
   and does not follow [!] / [<] / [>] is it. *)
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

(* The masked argument of the outer [Arc::new(..)]:
   the text between its parentheses, trimmed.  The
   matching close is found by depth on the masked
   initializer, so nested calls and struct literals
   stay inside. *)
let inner_text occurrence =
  let t = masked_initializer occurrence in
  let n = String.length t in
  let rec find_open i =
    if i >= n then None
    else if t.[i] = '(' then Some i
    else find_open (i + 1)
  in
  match find_open 0 with
  | None -> ""
  | Some open_pos ->
      let rec find_close i depth =
        if i >= n then None
        else if t.[i] = '(' then find_close (i + 1) (depth + 1)
        else if t.[i] = ')' then
          if depth = 1 then Some i else find_close (i + 1) (depth - 1)
        else find_close (i + 1) depth
      in
      (match find_close open_pos 0 with
       | Some close_pos ->
           trim (String.sub t (open_pos + 1) (close_pos - open_pos - 1))
       | None -> "")

(* Whatever follows the outer [Arc::new(..)] in the
   initializer: empty, or a cast such as
   [as Arc<dyn CoreToolRuntime>]. *)
let postfix_text occurrence =
  let t = masked_initializer occurrence in
  let n = String.length t in
  let rec find_open i =
    if i >= n then None
    else if t.[i] = '(' then Some i
    else find_open (i + 1)
  in
  match find_open 0 with
  | None -> ""
  | Some open_pos ->
      let rec find_close i depth =
        if i >= n then None
        else if t.[i] = '(' then find_close (i + 1) (depth + 1)
        else if t.[i] = ')' then
          if depth = 1 then Some i else find_close (i + 1) (depth - 1)
        else find_close (i + 1) depth
      in
      (match find_close open_pos 0 with
       | Some close_pos ->
           trim (String.sub t (close_pos + 1) (n - close_pos - 1))
       | None -> "")

let has_dyn_cast occurrence =
  starts_with (postfix_text occurrence) "as Arc<dyn "

(* The head path of the inner value: the leading
   identifier/qualified path, e.g. [Mutex::new],
   [turn], [RecordingDelegate::default]. *)
let inner_head occurrence =
  let t = inner_text occurrence in
  let n = String.length t in
  let rec take i =
    if i < n && (is_ident_char t.[i] || t.[i] = ':') then take (i + 1)
    else i
  in
  String.sub t 0 (take 0)

(* A synchronisation primitive constructed directly
   behind the Arc, so every clone shares the same
   lock, counter or notification. *)
let is_sync_primitive_head head =
  List.mem head
    [ "Mutex::new"; "RwLock::new"; "Notify::new";
      "Semaphore::new"; "Barrier::new"; "OnceLock::new";
      "OnceCell::new"; "tokio::sync::Mutex::new";
      "tokio::sync::RwLock::new"; "tokio::sync::Notify::new";
      "tokio::sync::Semaphore::new"; "tokio::sync::OnceCell::new";
      "std::sync::Mutex::new"; "std::sync::RwLock::new" ]
  || (starts_with head "Atomic"
      && String.length head > 6
      && contains head "::new")

(* The shape of the value moved into the Arc, derived
   from the masked inner text as the census
   classified it; the registry [inner_kind] field
   carries the same value. *)
let inner_kind occurrence =
  let t = inner_text occurrence in
  let head = inner_head occurrence in
  let rest =
    trim (String.sub t (String.length head)
            (String.length t - String.length head))
  in
  if is_sync_primitive_head head then "sync-primitive"
  else if starts_with t "move |" || starts_with t "|" then "closure"
  else if starts_with rest "{" then "struct-literal"
  else if starts_with rest "!" then "macro"
  else if starts_with t "[" then "array-literal"
  else if starts_with t "(" then "paren"
  else if rest = "" && head <> "" then "bare-path"
  else if starts_with rest "(" then "call"
  else "method-call"

let remove_spaces s =
  let buf = Buffer.create (String.length s) in
  String.iter
    (fun c ->
      if c <> ' ' && c <> '\n' && c <> '\t' then Buffer.add_char buf c)
    s;
  Buffer.contents buf

(* Another [Arc::new] nested inside the inner value:
   a second shared allocation built before the outer
   one. *)
let has_nested_arc_new occurrence =
  contains (remove_spaces (inner_text occurrence)) "Arc::new("

(* An [.await] suspension inside the initializer,
   evaluated before the allocation. *)
let has_await occurrence =
  contains (remove_spaces (masked_initializer occurrence)) ".await"

(* A [?] try operator inside the initializer: its
   propagation can divert before the binding. *)
let has_question_mark occurrence =
  contains (masked_initializer occurrence) "?"

(* A macro invocation inside the initializer: an
   identifier immediately followed by [!] and a
   delimiter, so [!=] never counts. *)
let has_macro occurrence =
  let m = masked_initializer occurrence in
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
  contains (remove_spaces (masked_initializer occurrence)) ".clone("

let has_move_closure occurrence =
  starts_with (inner_text occurrence) "move |"

let count_where pred occurrences =
  List.length (List.filter pred occurrences)

let count_pattern_kind name occurrences =
  count_where (fun o -> o.pattern_kind = name) occurrences

let count_inner_kind name occurrences =
  count_where (fun o -> o.inner_kind = name) occurrences

let count_context name occurrences =
  count_where (fun o -> o.context = name) occurrences

let count_terminator name occurrences =
  count_where (fun o -> o.terminator = name) occurrences

let count_test_source occurrences =
  count_where is_test_source occurrences

let count_single_line occurrences =
  count_where is_single_line occurrences

let count_mutable occurrences = count_where is_mutable occurrences

let count_with_dyn_cast occurrences =
  count_where has_dyn_cast occurrences

let count_with_nested_arc_new occurrences =
  count_where has_nested_arc_new occurrences

let count_with_await occurrences = count_where has_await occurrences

let count_with_question_mark occurrences =
  count_where has_question_mark occurrences

let count_with_macro occurrences = count_where has_macro occurrences

let count_with_clone occurrences = count_where has_clone occurrences

let count_with_move_closure occurrences =
  count_where has_move_closure occurrences

(* Every registry [inner_kind] agrees with the inner
   shape derived from the bodied text. *)
let count_inner_kind_agree occurrences =
  count_where (fun o -> inner_kind o = o.inner_kind) occurrences

let find ~source ~line occurrences =
  List.find_opt
    (fun o -> o.source = source && o.line = line)
    occurrences
