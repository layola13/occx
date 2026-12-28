(*
   Completeness deepening round 50 (2026-12-25, tools line):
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
   conversion-constructor let bindings 490 round 47, remaining
   let-else destructure bindings 336 round 48 closing the
   let-else lens, literal-construction macro let bindings 586
   round 49, 54,044 remaining); this round bodies the next
   coherent family, the remaining self-receiver let bindings
   [let <pat> = self.<member>...;] -- the initializer-head
   partition of the [let] primary lens where the bound value
   is read off the method receiver, through a field chain, a
   method call on [self], a [self.clone()] snapshot or a
   tuple-struct field -- 465 occurrences.
   Masked census as in round 30 (string/comment/char-literal
   masked for detection, original text kept for verbatim
   excerpts; 636 files, hashless raw strings masked as raw
   strings as corrected in round 42), reproducing round 30's
   [matches!] 703, [while] 117, [loop] 101, [.await] 6,995,
   [break] 135, [continue] 304, unsafe blocks 48 and [if]
   4,867 exactly as census checks ([let] recounts 21,815,
   [?] 5,797 and [match] 1,504, each a few off the registered
   figure, so registered figures are kept for the lens
   arithmetic). A self-receiver let occurrence is a [let]
   statement (not an [if let] / [while let] / let-chain head)
   whose initializer head is [self.]: 553 in all, of which 88
   were already bodied in rounds 40-49 under their pattern or
   initializer partitions (let-else, let-match, conditional,
   typed, discard, struct-literal, Arc::new, conversion and
   literal-macro bindings whose initializer also starts at
   the receiver); this round bodies the remaining 465 and no
   occurrence is deducted twice. Member kinds: field chain
   288 ([self.state.session(..)], [self.inner.lock()..]),
   method call on [self] 160 ([self.get_config().await]),
   [self.clone()] snapshot 12, tuple-struct field 5
   ([self.0.clone()]). First members are led by [inner] 59,
   [state] 37, [current] 21, [lock_state] 13, [client] 12 and
   [clone] 12. Patterns: plain identifier 338, [mut]
   identifier 108, tuple destructure 18, struct destructure
   1 (the [let Self { .. } = self.clone();] snapshot in
   codex-mcp); no type-ascribed, discard or let-else form
   remains in the family. Initializers: 104 contain an
   [.await] suspension, 95 a [?] try operator, 65 a
   [.clone()] (56 of them the terminal call, so the binding
   is a snapshot copy), 74 a [.lock()] guard acquisition.
   Binding names are led by [state] 35, [current] 26,
   [inner] 22, [result] 16 and [session] 11. Test-file 41,
   production-file 424; 17 of 18 crates carry any:
   rmcp-client 140, codex-mcp 98, core/tools 77, ext/goal
   31, code-mode-host 28, core/unified_exec 24, code-mode
   19, code-mode-protocol 13, code-mode-runtime 13,
   file-watcher 6, file-search 3, file-system 3, tools 3,
   apply-patch 2, git-utils 2, shell-command 2, execpolicy
   1; exec-server-protocol none. Contexts (what immediately
   precedes the binding): block head after [{] 237, after
   [;] 179, after [}] 48, after an attribute 1 (the
   [#[allow(clippy::unwrap_used)]] guard binding in
   file-search). Terminator [;] throughout. Bodies: 432
   single-line, spans total 788 lines, longest 68 (a
   run-with-snapshot closure in codex-mcp binding.rs).
   Verbatim full-text presence in prior body text (OCaml-
   escaped, whitespace-normalised): 27 of 465 already
   present inside earlier bodies and re-bodied here so the
   cluster denominator closes.

   Semantics, as Rust defines them. The initializer is
   evaluated against the receiver exactly as written before
   the binding is observed, and what the binding owns
   depends on the member kind. A field chain (288) borrows
   [self] for the duration of the chain: a plain field read
   copies a [Copy] field ([let source = self.source;] in
   approvals) or moves only where the receiver is owned,
   while the common shapes clone out of the field
   ([self.dispatch_rx.clone()], 56 terminal clones), lock
   it ([self.session_approved_hosts.lock().await.clone()],
   the snapshot whose copy semantics the network-approval
   sync relies on), or call through it
   ([self.state.session(..)?]), so the binding typically
   owns a handle, guard or snapshot rather than a borrow of
   [self] itself. A method call on [self] (160) takes
   whatever receiver the method declares -- shared,
   exclusive or [Arc<Self>] -- and 104 of the family suspend
   on [.await] inside that call, so the receiver borrow is
   held across the suspension exactly as the future's
   captured state dictates. [self.clone()] (12) snapshots
   the whole receiver value before destructuring or
   handing it on, which is why the one struct pattern in
   the family can move every field out of the clone while
   the original stays intact. Tuple fields (5) read through
   a newtype wrapper ([self.0]). The [mut] bindings (108)
   are the ones the following code mutates -- cloned
   sandbox contexts, taken permits, edited snapshots --
   and that mutation must not reach back into [self]: the
   stdin-approval [let mut context = self.sandbox.clone();]
   then rewrites [context.permissions] to [Restricted]
   precisely because the clone, not the receiver's field,
   is being narrowed. Unlike the round 49 literal macros,
   nothing here is spelled out at the binding site: the
   value already existed inside the receiver. This module
   is the shared semantic core; the four sibling registry
   modules body all 465 occurrences semantic 1:1 (source,
   line, end_line, pattern_kind, member_kind, context,
   terminator, binding text verbatim with whitespace
   outside string literals collapsed and comments dropped,
   since collapsing would let a line comment swallow the
   following code): codex_core_body_let_self_receiver_
   semantics.ml (core 101),
   codex_mcp_body_let_self_receiver_semantics.ml (codex-mcp
   98), codex_rmcp_client_body_let_self_receiver_
   semantics.ml (rmcp-client 140),
   codex_tools_body_let_self_receiver_semantics.ml
   (remaining crates 126). [pattern] / [binding_name] /
   [initializer_text] split the text at the binding [=],
   [member_name] / [member_kind] (agreeing with every
   registry [member_kind]) read the receiver member off the
   masked initializer, [has_await] / [has_question_mark] /
   [has_clone] / [is_clone_tail] / [has_lock] scan the
   masked initializer; host effects stay with the caller
   via [run]'s check callback. ococ overlap: OCaml records
   and objects spell receiver access without a Rust [self]
   surface; there is no ococ counterpart to reuse,
   registered only, no replacement.
*)

type self_receiver_let = {
  source : string;
  line : int;
  end_line : int;
  pattern_kind : string;
  member_kind : string;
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

(* The bound name for identifier patterns, without a
   leading [mut]; tuple/struct patterns return the
   whole pattern. *)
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
   as members or operators. *)
let masked_initializer occurrence =
  trim (mask (initializer_text occurrence))

(* The receiver member heading the initializer:
   [inner], [state], [clone], [0], ... *)
let member_name occurrence =
  let m = masked_initializer occurrence in
  if not (starts_with m "self.") then ""
  else
    let n = String.length m in
    let rec take i =
      if i < n && is_ident_char m.[i] then take (i + 1) else i
    in
    String.sub m 5 (take 5 - 5)

(* What immediately follows the member name on the
   masked initializer, spaces skipped: [(] for a
   method call, [.] for a field chain, anything
   else for a plain field read. *)
let member_postfix occurrence =
  let m = masked_initializer occurrence in
  let n = String.length m in
  let rec take i =
    if i < n && is_ident_char m.[i] then take (i + 1) else i
  in
  let rec skip i =
    if i < n && m.[i] = ' ' then skip (i + 1) else i
  in
  let j = skip (take 5) in
  if j < n then String.sub m j 1 else ""

(* The member kind, derived as the census classified
   it; the registry [member_kind] field carries the
   same value. *)
let member_kind occurrence =
  let name = member_name occurrence in
  let is_digit c = c >= '0' && c <= '9' in
  if name <> "" && is_digit name.[0] then "tuple-field"
  else if name = "clone" && member_postfix occurrence = "(" then
    "self-clone"
  else if member_postfix occurrence = "(" then "method"
  else "field"

let is_method_head occurrence = member_kind occurrence = "method"

let remove_spaces s =
  let buf = Buffer.create (String.length s) in
  String.iter
    (fun c ->
      if c <> ' ' && c <> '\n' && c <> '\t' then Buffer.add_char buf c)
    s;
  Buffer.contents buf

let compact_initializer occurrence =
  remove_spaces (masked_initializer occurrence)

(* An [.await] suspension inside the initializer:
   the receiver borrow is held across it. *)
let has_await occurrence =
  contains (compact_initializer occurrence) ".await"

(* A [?] try operator inside the initializer: its
   propagation can divert before the binding. *)
let has_question_mark occurrence =
  contains (masked_initializer occurrence) "?"

let has_clone occurrence =
  contains (compact_initializer occurrence) ".clone("

(* The terminal call is [.clone()]: the binding is
   a snapshot copy, and mutating it must not reach
   back into the receiver. *)
let is_clone_tail occurrence =
  ends_with (compact_initializer occurrence) ".clone()"

(* A [.lock()] guard acquisition inside the
   initializer. *)
let has_lock occurrence =
  contains (compact_initializer occurrence) ".lock("

let count_where pred occurrences =
  List.length (List.filter pred occurrences)

let count_pattern_kind name occurrences =
  count_where (fun o -> o.pattern_kind = name) occurrences

let count_member_kind name occurrences =
  count_where (fun o -> o.member_kind = name) occurrences

let count_context name occurrences =
  count_where (fun o -> o.context = name) occurrences

let count_terminator name occurrences =
  count_where (fun o -> o.terminator = name) occurrences

let count_test_source occurrences =
  count_where is_test_source occurrences

let count_single_line occurrences =
  count_where is_single_line occurrences

let count_mutable occurrences = count_where is_mutable occurrences

let count_with_await occurrences = count_where has_await occurrences

let count_with_question_mark occurrences =
  count_where has_question_mark occurrences

let count_with_clone occurrences = count_where has_clone occurrences

let count_clone_tail occurrences = count_where is_clone_tail occurrences

let count_with_lock occurrences = count_where has_lock occurrences

(* Every registry [member_kind] agrees with the
   member derived from the bodied text. *)
let count_member_kind_agree occurrences =
  count_where (fun o -> member_kind o = o.member_kind) occurrences

let find ~source ~line occurrences =
  List.find_opt
    (fun o -> o.source = source && o.line = line)
    occurrences
