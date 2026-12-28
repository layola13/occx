(*
   Completeness deepening round 54 (2026-12-25, tools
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
   type-ascribed let bindings 457 round 43, discard-
   pattern let bindings 453 round 44, struct-literal
   let bindings 534 round 45, Arc::new let bindings
   547 round 46, conversion-constructor let bindings
   490 round 47, remaining let-else destructure
   bindings 336 round 48 closing the let-else lens,
   literal-construction macro let bindings 586 round
   49, self-receiver let bindings 465 round 50, clone-
   tail let bindings 631 round 51, literal-value let
   bindings 476 round 52, plain place-expression let
   bindings 495 round 53, 51,977 remaining); this
   round bodies the next coherent family, the
   remaining panic-variant extraction let bindings --
   the initializer-tail partition of the [let] primary
   lens where the bound value is extracted from an
   [Option]/[Result] by a tail call that panics on
   the opposite variant: [let <pat> = <expr>.unwrap();]
   (342), [let <pat> = <expr>.unwrap_err();] (41) and
   [let <pat> = <expr>.expect_err(msg);] (134), 517
   occurrences. The message-carrying success-side
   [.expect(msg)] tail (1,198 remaining) is its own
   later family, as are the defaulting tails
   [.unwrap_or*]. Masked census as in round 30
   (string/comment/char-literal masked for detection,
   original text kept for verbatim excerpts; 636
   files), reproducing round 30's [let] 21,822 exactly
   as a census check (if-let 1,036 and while-let 56
   inside it, let-chain heads excluded from this
   family as in earlier rounds). A panic-extraction
   let occurrence is a [let] statement whose whole
   initializer, after stripping a trailing [?] (2,
   both [.await?.unwrap()?]) or [.await], ends in a
   [.unwrap()] / [.unwrap_err()] / [.expect_err(...)]
   method call: 585 in all, of which 67 were already
   bodied in rounds 40-53 under their pattern or
   initializer partitions and 1 is a let-chain head;
   this round bodies the remaining 517 and no
   occurrence is deducted twice. Patterns: plain
   identifier 488, [mut] identifier 15, tuple
   destructure 14; no struct, slice, discard,
   type-ascribed or let-else form remains in the
   family. Binding names led by [error] 128 and [err]
   14 (the expect_err/unwrap_err extraction binds the
   failure value under its own name), [dir] 31,
   [response] 18. Test-file 435, production-file 82
   (mostly inline test modules in production files);
   16 of 18 crates carry any: rmcp-client 131,
   code-mode-runtime 75, core/tools 62, codex-mcp 59,
   apply-patch 52, code-mode-host 37, shell-command
   34, file-search 23, code-mode 10, core/unified_exec
   10, tools 8, execpolicy 6, exec-server-protocol 5,
   code-mode-protocol 2, file-watcher 2, ext/goal 1;
   git-utils and file-system none. Contexts: after
   [;] 394, block head after [{] 108, after [}] 11,
   after an attribute 4 (the file-search
   [#[allow(clippy::unwrap_used)]] lock sites).
   Terminator [;] throughout. Bodies: 266 single-line,
   spans total 2,080 lines, longest 34. The
   initializer itself awaits in 246, carries a [?] in
   33 and an inner [.expect(...)] in 14; 14 bind a
   [.lock().unwrap()] mutex guard, where the panic is
   lock poisoning, not a variant mismatch. Verbatim
   full-text presence in prior body text (whitespace-
   normalised): 6 of 517 already present inside
   earlier bodies and re-bodied here so the cluster
   denominator closes.

   Semantics, as Rust defines them. [.unwrap()] on
   [Option] panics on [None] and on [Result] panics
   on [Err] with the error's [Debug] rendering;
   [.unwrap_err()] is the mirror, panicking on [Ok]
   and binding the error, and [.expect_err(msg)]
   binds the error while panicking on [Ok] with
   [msg] plus the value's [Debug] -- the test-side
   shape [let error = call.expect_err("...");] (134,
   binding [error]/[err] in most) asserting that a
   call must fail, as in the rmcp protocol-mode
   [stdio_mode(Some("1999-01-01"))] rejection and the
   execpolicy wildcard network-rule rejection. The
   production shape is the lock guard
   [let mut completed = mutex.lock().unwrap();] in
   file-search, where a poisoned mutex (a panicking
   holder) turns the extraction itself into the
   panic, and the serialization [let json =
   serde_json::to_string(file_match).unwrap();] in
   its stdio reporter. Extraction consumes the
   [Option]/[Result] by value, so the receiver
   expression is evaluated exactly once and any
   [.await] inside it (246) completes before the
   variant is inspected. This module is the shared
   semantic core; the four sibling registry modules
   body all 517 occurrences semantic 1:1 (source,
   line, end_line, pattern_kind, tail_kind, context,
   terminator, binding text verbatim with whitespace
   outside string literals collapsed and comments
   dropped, since collapsing would let a line comment
   swallow the following code):
   codex_core_body_let_unwrap_semantics.ml (core 72),
   codex_mcp_body_let_unwrap_semantics.ml (codex-mcp
   59), codex_rmcp_client_body_let_unwrap_semantics.ml
   (rmcp-client 131),
   codex_tools_body_let_unwrap_semantics.ml
   (remaining crates 255). [pattern] / [binding_name]
   / [initializer_text] split the text at the binding
   [=], [pattern_kind] and [tail_kind] (agreeing with
   every registry field) classify the pattern and the
   masked initializer tail, [extracts_error] /
   [message_text] / [has_await] / [has_try] /
   [is_lock_guard] read the extraction's own shape;
   host effects stay with the caller via [run]'s
   check callback. ococ overlap: OCaml [Option.get] /
   [Result.get_ok] panic on the wrong variant too but
   there is no [expect_err] message surface or
   method-tail extraction grammar; registered only,
   no replacement.
*)

type unwrap_let = {
  source : string;
  line : int;
  end_line : int;
  pattern_kind : string;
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
   leading [mut]; destructure patterns return the
   whole pattern. *)
let binding_name occurrence =
  let p = pattern occurrence in
  if starts_with p "mut " then trim (String.sub p 4 (String.length p - 4))
  else p

let is_mutable occurrence = starts_with (pattern occurrence) "mut "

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

(* The pattern kind, derived as the census classified
   it; the registry [pattern_kind] field carries the
   same value. *)
let pattern_kind occurrence =
  let p = pattern occurrence in
  if starts_with p "mut " && is_ident_text (binding_name occurrence)
  then "mut-ident"
  else if is_ident_text p then "ident"
  else if starts_with p "(" then "tuple"
  else if starts_with p "[" then "slice"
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

(* The masked initializer, trimmed: classification
   scans run on this so string contents inside the
   receiver never count as tails or operators. *)
let masked_initializer occurrence =
  trim (mask (initializer_text occurrence))

(* The masked initializer with a trailing [?] or
   [.await] stripped (the two [.await?.unwrap()?]
   sites), so the extraction tail is at the end. *)
let stripped_initializer occurrence =
  let rec strip s =
    let s = trim s in
    if ends_with s "?" then strip (String.sub s 0 (String.length s - 1))
    else if ends_with s ".await" then
      strip (String.sub s 0 (String.length s - 6))
    else s
  in
  strip (masked_initializer occurrence)

(* Index of the [(] matching the final [)] of the
   stripped masked initializer, or [None] when the
   initializer does not end in a call. *)
let tail_open occurrence =
  let s = stripped_initializer occurrence in
  let n = String.length s in
  if n = 0 || s.[n - 1] <> ')' then None
  else
    let rec go i depth =
      if i < 0 then None
      else if s.[i] = ')' then go (i - 1) (depth + 1)
      else if s.[i] = '(' then
        if depth = 1 then Some i else go (i - 1) (depth - 1)
      else go (i - 1) depth
    in
    go (n - 1) 0

(* The extraction tail method name: the identifier
   after the last [.] before the tail call's [(]. *)
let tail_kind occurrence =
  let s = stripped_initializer occurrence in
  match tail_open occurrence with
  | None -> "none"
  | Some open_idx ->
      let rec name_start i =
        if i >= 0 && is_ident_char s.[i] then name_start (i - 1)
        else i + 1
      in
      let start = name_start (open_idx - 1) in
      if start > 0 && s.[start - 1] = '.' then
        String.sub s start (open_idx - start)
      else "none"

let is_panic_extraction occurrence =
  tail_kind occurrence = occurrence.tail_kind
  && (occurrence.tail_kind = "unwrap"
      || occurrence.tail_kind = "unwrap_err"
      || occurrence.tail_kind = "expect_err")

let is_unwrap occurrence = tail_kind occurrence = "unwrap"
let is_unwrap_err occurrence = tail_kind occurrence = "unwrap_err"
let is_expect_err occurrence = tail_kind occurrence = "expect_err"

(* [unwrap_err] / [expect_err] bind the failure
   value; [unwrap] binds the success value. *)
let extracts_error occurrence =
  is_unwrap_err occurrence || is_expect_err occurrence

(* The [expect_err] message argument, verbatim from
   the unmasked text (empty for the other tails):
   the text between the tail call's parentheses,
   located on the masked initializer so parentheses
   inside the message string do not split it.  The
   masked and unmasked initializers have the same
   length, so masked offsets index the original. *)
let message_text occurrence =
  if not (is_expect_err occurrence) then ""
  else
    match tail_open occurrence with
    | None -> ""
    | Some open_idx ->
        let original = initializer_text occurrence in
        (* [stripped_initializer] may have removed a
           trailing [?] / [.await]; the tail call sits
           at the same offset from the start either
           way, since stripping only cuts the end. *)
        let masked = masked_initializer occurrence in
        let rec find_close i depth =
          if i >= String.length masked then String.length masked
          else if masked.[i] = '(' then find_close (i + 1) (depth + 1)
          else if masked.[i] = ')' then
            if depth = 1 then i else find_close (i + 1) (depth - 1)
          else find_close (i + 1) depth
        in
        let close_idx = find_close open_idx 0 in
        if close_idx > open_idx + 1
           && close_idx <= String.length original
        then
          trim
            (String.sub original (open_idx + 1)
               (close_idx - open_idx - 1))
        else ""

let has_await occurrence =
  contains (masked_initializer occurrence) ".await"

let has_try occurrence = contains (masked_initializer occurrence) "?"

(* [mutex.lock().unwrap()]: the panic is lock
   poisoning, not a variant mismatch. *)
let is_lock_guard occurrence =
  is_unwrap occurrence
  && contains (masked_initializer occurrence) ".lock()"

let count_where pred occurrences =
  List.length (List.filter pred occurrences)

let count_pattern_kind name occurrences =
  count_where (fun o -> o.pattern_kind = name) occurrences

let count_tail_kind name occurrences =
  count_where (fun o -> o.tail_kind = name) occurrences

let count_context name occurrences =
  count_where (fun o -> o.context = name) occurrences

let count_terminator name occurrences =
  count_where (fun o -> o.terminator = name) occurrences

let count_test_source occurrences =
  count_where is_test_source occurrences

let count_single_line occurrences =
  count_where is_single_line occurrences

let count_mutable occurrences = count_where is_mutable occurrences

let count_panic_extraction occurrences =
  count_where is_panic_extraction occurrences

let count_extracts_error occurrences =
  count_where extracts_error occurrences

let count_has_await occurrences = count_where has_await occurrences
let count_has_try occurrences = count_where has_try occurrences
let count_lock_guard occurrences = count_where is_lock_guard occurrences

(* Every registry [pattern_kind] / [tail_kind]
   agrees with the kind derived from the bodied
   text. *)
let count_pattern_kind_agree occurrences =
  count_where
    (fun o -> pattern_kind o = o.pattern_kind)
    occurrences

let count_tail_kind_agree occurrences =
  count_where (fun o -> tail_kind o = o.tail_kind) occurrences

let find ~source ~line occurrences =
  List.find_opt
    (fun o -> o.source = source && o.line = line)
    occurrences
