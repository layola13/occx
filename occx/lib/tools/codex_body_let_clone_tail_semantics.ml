(*
   Completeness deepening round 51 (2026-12-25, tools line):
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
   round 49, self-receiver let bindings 465 round 50, 53,579
   remaining); this round bodies the next coherent family, the
   remaining clone-tail let bindings
   [let <pat> = <receiver>.clone();] -- the initializer-tail
   partition of the [let] primary lens where the bound value
   is a snapshot copy produced by the terminal [Clone] call,
   whatever the receiver expression is -- 631 occurrences.
   Masked census as in round 30 (string/comment/char-literal
   masked for detection, original text kept for verbatim
   excerpts; 636 files, hashless raw strings masked as raw
   strings as corrected in round 42), reproducing round 30's
   [matches!] 703, [while] 117, [loop] 101, [.await] 6,995,
   [break] 135, [continue] 304, unsafe blocks 48 and [if]
   4,867 exactly as census checks ([let] recounts 21,815,
   [?] 5,797 and [match] 1,504, each a few off the registered
   figure, so registered figures are kept for the lens
   arithmetic). A clone-tail let occurrence is a [let]
   statement (not an [if let] / [while let] / let-chain head)
   whose masked initializer ends in [.clone()]: 689 in all,
   of which 58 were already bodied in rounds 43 and 50 under
   their type-ascribed (2) and self-receiver (56) partitions;
   this round bodies the remaining 631 and no occurrence is
   deducted twice. Receiver kinds: plain identifier 348,
   field chain 159, parenthesised deref [( *x).clone()] 54,
   call result 53 ([server.config().clone()]), index 9
   ([enabled_tools[1].clone()]), call/try chain ending in a
   field 7, path 1 ([Dialect::Extended.clone()]). Patterns:
   plain identifier 380, [mut] identifier 251; no tuple,
   struct, discard, type-ascribed or let-else form remains in
   the family. 91 bindings reuse the receiver's own name
   ([let config = config.clone();] shadowing). Initializers:
   2 contain an [.await] suspension, 3 a [?] try operator,
   3 a [.lock()] guard acquisition, none a second nested
   [.clone()]. Binding names are led by [config] 64,
   [expected] 28, [turn] 23, [cell_id] 13 and [original] 10.
   Test-file 399, production-file 232; 16 of 18 crates carry
   any: core/tools 230, rmcp-client 137, codex-mcp 109,
   code-mode-host 39, core/unified_exec 24, code-mode-runtime
   18, shell-command 17, tools 17, file-search 8, git-utils
   8, exec-server-protocol 7, execpolicy 4, ext/goal 4,
   file-watcher 4, code-mode 3, code-mode-protocol 2;
   apply-patch and file-system none. Contexts (what
   immediately precedes the binding): after [;] 488, block
   head after [{] 120, after [}] 18, after an attribute 5.
   Terminator [;] throughout. Bodies: 608 single-line, spans
   total 733 lines, longest 14. Verbatim full-text presence
   in prior body text (OCaml-escaped, whitespace-normalised):
   69 of 631 already present inside earlier bodies and
   re-bodied here so the cluster denominator closes.

   Semantics, as Rust defines them. The receiver expression
   is evaluated exactly as written and then [Clone::clone]
   is called on it by shared reference, so the binding owns
   a fresh value and the receiver stays usable and unchanged
   -- the whole point of the family. For a plain identifier
   (348) or field chain (159) the clone is what lets both
   copies live on: [let config = config.clone();] shadows
   the original with an owned snapshot (91 same-name
   bindings), and the [mut] bindings (251) are the ones the
   following code then rewrites -- cloned settings with
   [userVerification] removed, a cloned tool whose input
   schema is rewritten for local file paths, a cloned
   environment with managed proxy keys stripped, cloned
   OAuth tokens with the derived [expires_in] cleared --
   and none of that mutation may reach back into the
   receiver. A parenthesised deref (54) clones through an
   [Arc]/lock guard ([( *startup).clone()],
   [( *turn.config).clone()]), so the snapshot is taken under
   whatever guard the deref holds and then outlives it. A
   call result (53) clones a temporary the call produced
   ([server.config().clone()]), a chain (7) clones the field
   at the end of a call/try sequence, an index (9) clones
   one element out of a collection while the collection
   keeps its own copy, and the one path receiver clones a
   unit-like dialect value before enabling f-strings on the
   copy. Where the cloned type is itself a handle ([Arc],
   cancellation token, channel sender), [clone] bumps the
   shared count rather than copying the payload, so the
   binding aliases the same underlying state by design --
   the distinction the call sites rely on either way.
   Unlike the round 50 self-receiver bindings, the receiver
   here is any expression and the terminal [.clone()] is
   what defines the family. This module is the shared
   semantic core; the four sibling registry modules body
   all 631 occurrences semantic 1:1 (source, line, end_line,
   pattern_kind, receiver_kind, context, terminator, binding
   text verbatim with whitespace outside string literals
   collapsed and comments dropped, since collapsing would
   let a line comment swallow the following code):
   codex_core_body_let_clone_tail_semantics.ml (core 254),
   codex_mcp_body_let_clone_tail_semantics.ml (codex-mcp
   109), codex_rmcp_client_body_let_clone_tail_semantics.ml
   (rmcp-client 137), codex_tools_body_let_clone_tail_
   semantics.ml (remaining crates 131). [pattern] /
   [binding_name] / [initializer_text] split the text at the
   binding [=], [receiver_text] / [receiver_kind] (agreeing
   with every registry [receiver_kind]) read the receiver
   off the masked initializer with the terminal [.clone()]
   stripped, [is_same_name] spots the shadowing snapshot,
   [has_await] / [has_question_mark] / [has_lock] scan the
   masked initializer; host effects stay with the caller
   via [run]'s check callback. ococ overlap: OCaml values
   are immutable by default and spell copying without a
   Rust [Clone] surface; there is no ococ counterpart to
   reuse, registered only, no replacement.
*)

type clone_tail_let = {
  source : string;
  line : int;
  end_line : int;
  pattern_kind : string;
  receiver_kind : string;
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

(* The receiver expression: the masked initializer with
   the terminal [.clone()] stripped, spaces removed so
   classification sees one token stream. *)
let remove_spaces s =
  let buf = Buffer.create (String.length s) in
  String.iter
    (fun c ->
      if c <> ' ' && c <> '\n' && c <> '\t' then Buffer.add_char buf c)
    s;
  Buffer.contents buf

let compact_initializer occurrence =
  remove_spaces (masked_initializer occurrence)

let is_clone_tail occurrence =
  ends_with (compact_initializer occurrence) ".clone()"

let receiver_text occurrence =
  let c = compact_initializer occurrence in
  if ends_with c ".clone()" then
    String.sub c 0 (String.length c - 8)
  else c

let all_chars pred s =
  let rec go i = i >= String.length s || (pred s.[i] && go (i + 1)) in
  go 0

(* The receiver kind, derived as the census classified
   it; the registry [receiver_kind] field carries the
   same value. *)
let receiver_kind occurrence =
  let r = receiver_text occurrence in
  let n = String.length r in
  let is_lower c = (c >= 'a' && c <= 'z') || c = '_' in
  if n > 0 && is_lower r.[0] && all_chars is_ident_char r then "ident"
  else if
    n > 0
    && all_chars (fun c -> is_ident_char c || c = '.' || c = '#') r
    && contains r "."
  then "field"
  else if starts_with r "(*" && ends_with r ")" then "deref"
  else if ends_with r "]" then "index"
  else if ends_with r ")" then "call"
  else if contains r "(" || contains r "?" then "chain"
  else if contains r "::" then "path"
  else "other"

let is_mutable_snapshot occurrence =
  is_mutable occurrence && is_clone_tail occurrence

(* [let config = config.clone();]: the binding shadows
   the receiver's own name with the snapshot. *)
let is_same_name occurrence =
  receiver_kind occurrence = "ident"
  && binding_name occurrence = receiver_text occurrence

(* An [.await] suspension inside the receiver
   expression: the snapshot is taken after it. *)
let has_await occurrence =
  contains (compact_initializer occurrence) ".await"

(* A [?] try operator inside the receiver expression:
   its propagation can divert before the clone. *)
let has_question_mark occurrence =
  contains (masked_initializer occurrence) "?"

let has_lock occurrence =
  contains (compact_initializer occurrence) ".lock("

let count_where pred occurrences =
  List.length (List.filter pred occurrences)

let count_pattern_kind name occurrences =
  count_where (fun o -> o.pattern_kind = name) occurrences

let count_receiver_kind name occurrences =
  count_where (fun o -> o.receiver_kind = name) occurrences

let count_context name occurrences =
  count_where (fun o -> o.context = name) occurrences

let count_terminator name occurrences =
  count_where (fun o -> o.terminator = name) occurrences

let count_test_source occurrences =
  count_where is_test_source occurrences

let count_single_line occurrences =
  count_where is_single_line occurrences

let count_mutable occurrences = count_where is_mutable occurrences

let count_clone_tail occurrences =
  count_where is_clone_tail occurrences

let count_same_name occurrences =
  count_where is_same_name occurrences

let count_with_await occurrences = count_where has_await occurrences

let count_with_question_mark occurrences =
  count_where has_question_mark occurrences

let count_with_lock occurrences = count_where has_lock occurrences

(* Every registry [receiver_kind] agrees with the
   receiver derived from the bodied text. *)
let count_receiver_kind_agree occurrences =
  count_where (fun o -> receiver_kind o = o.receiver_kind) occurrences

let find ~source ~line occurrences =
  List.find_opt
    (fun o -> o.source = source && o.line = line)
    occurrences
