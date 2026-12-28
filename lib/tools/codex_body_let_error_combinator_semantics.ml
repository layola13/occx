(*
   Completeness deepening round 55 (2026-12-25, tools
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
   bindings 495 round 53, panic-variant extraction let
   bindings 517 round 54, 51,460 remaining); this
   round bodies the next coherent family, the
   remaining error-supplying combinator let bindings
   -- the initializer-tail partition of the [let]
   primary lens where the bound value is produced by
   a tail combinator that supplies or remaps the
   error channel and passes the success value through
   untouched: [let <pat> = <expr>.map_err(f)?;] (310),
   [.ok_or_else(f)?;] (163) and [.ok_or(e)?;] (28),
   501 occurrences. The success-side combinators
   [.map] / [.and_then] and the defaulting
   [.unwrap_or*] tails are their own later families.
   Masked census as in round 30 (string/comment/char-
   literal masked for detection, original text kept
   for verbatim excerpts; 636 files), reproducing
   round 30's [let] 21,822 exactly as a census check
   (if-let 1,036, while-let 56 and let-chain heads
   232 inside it, excluded from this family as in
   earlier rounds). An error-combinator let occurrence
   is a [let] statement whose whole initializer, after
   stripping trailing [?] try operators, ends in a
   [.map_err(...)] / [.ok_or_else(...)] / [.ok_or(...)]
   method call: 551 in all, of which 50 were already
   bodied in rounds 40-54 under their pattern or
   initializer partitions; this round bodies the
   remaining 501 and no occurrence is deducted twice.
   Patterns: plain identifier 473, [mut] identifier
   17, tuple destructure 11; no struct, slice,
   discard, type-ascribed or let-else form remains in
   the family. Binding names led by [session] 36,
   [goal] 25, [response] / [started] / [actual] 16.
   Test-file 136, production-file 365 -- the most
   production-heavy let family so far; 15 of 18
   crates carry any: rmcp-client 105, code-mode-host
   100, core/tools 93, code-mode-runtime 62,
   codex-mcp 46, ext/goal 35, code-mode 20,
   core/unified_exec 15, execpolicy 12, shell-command
   4, apply-patch 3, exec-server-protocol 3, tools 1,
   code-mode-protocol 1, file-watcher 1; git-utils,
   file-search and file-system none. Contexts: after
   [;] 328, block head after [{] 130, after [}] 43.
   Terminator [;] throughout. Error argument forms:
   closure 310 (every [ok_or_else] bar 5 and 152 of
   the [map_err] sites; closure parameters [||] 158
   on the [ok_or_else] side, [|err|] 56, [|_|] 53,
   [|error|] 32, [|source|] 9 on the [map_err] side),
   function/constructor path passed as a function
   pointer 163 ([map_err(io::Error::other)],
   [map_err(anyhow::Error::msg)],
   [map_err(FunctionCallError::RespondToModel)] and
   the unit-variant [ok_or] paths), plain identifier
   23, struct literal 3 (the unified-exec
   [ok_or(UnifiedExecError::UnknownProcessId
   { process_id })] sites), string literal 2 (both
   [ok_or("schema omits an encrypted parameter")]).
   Suffixes: [?] propagation 492, [??] double
   propagation 3, no suffix 6 (the binding takes the
   [Result] itself). Bodies: 31 single-line, spans
   total 2,751 lines, longest 66; the initializer
   itself awaits in 212 and carries a [?] in 497.
   Verbatim full-text presence in prior body text
   (whitespace-normalised): 3 of 501 already present
   inside earlier bodies and re-bodied here so the
   cluster denominator closes.

   Semantics, as Rust defines them. [Result::map_err]
   applies its function only to the [Err] value and
   leaves [Ok] untouched, re-typing the error channel
   at the boundary where a lower layer's error becomes
   the caller's -- [map_err(FunctionCallError::
   RespondToModel)] in the tool handlers,
   [map_err(io::Error::other)] in the rmcp transports,
   [map_err(|_| Status::resource_exhausted("process
   metrics collector is busy"))] discarding the
   semaphore error in code-mode-host.
   [Option::ok_or_else] is the lazy supply: the
   closure runs only on [None], so the formatted
   message or [Status::not_found] is built only when
   the lookup actually misses -- the unknown code-mode
   session, the missing tool name, the absent goal.
   [Option::ok_or] is the eager supply: its argument
   is evaluated whether or not the value is present,
   which is why its 28 sites pass only cheap values
   (unit variants, the two string literals, the three
   [UnknownProcessId] struct literals carrying an
   already-bound id). In 495 of the 501 the supplied
   or remapped error is immediately propagated by the
   trailing [?], so the binding only ever holds the
   success value and the error construction is the
   function's exit path; the receiver expression is
   evaluated exactly once and any [.await] inside it
   (212) completes before the variant is inspected.
   This module is the shared semantic core; the four
   sibling registry modules body all 501 occurrences
   semantic 1:1 (source, line, end_line,
   pattern_kind, tail_kind, context, terminator,
   binding text verbatim with whitespace outside
   string literals collapsed and comments dropped,
   since collapsing would let a line comment swallow
   the following code):
   codex_core_body_let_error_combinator_semantics.ml
   (core 108), codex_mcp_body_let_error_combinator_
   semantics.ml (codex-mcp 46),
   codex_rmcp_client_body_let_error_combinator_
   semantics.ml (rmcp-client 105),
   codex_tools_body_let_error_combinator_semantics.ml
   (remaining crates 242). [pattern] / [binding_name]
   / [initializer_text] split the text at the binding
   [=], [pattern_kind] and [tail_kind] (agreeing with
   every registry field) classify the pattern and the
   masked initializer tail, [remaps_error] /
   [supplies_error_from_option] / [is_lazy_error] /
   [error_argument_text] / [argument_form] /
   [closure_param] / [try_suffix_count] /
   [has_await] / [has_try] read the combinator's own
   shape; host effects stay with the caller via
   [run]'s check callback. ococ overlap: OCaml
   [Result.map_error] / [Option.to_result] supply the
   same error value but there is no method-tail
   combinator grammar or eager [ok_or] argument
   surface; registered only, no replacement.
*)

type error_combinator_let = {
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

(* The masked initializer with trailing [?] try
   operators stripped, so the combinator tail call
   is at the end (492 single, 3 double). *)
let stripped_initializer occurrence =
  let rec strip s =
    let s = trim s in
    if ends_with s "?" then strip (String.sub s 0 (String.length s - 1))
    else s
  in
  strip (masked_initializer occurrence)

(* How many trailing [?] propagations follow the
   combinator tail: 0 binds the [Result] itself. *)
let try_suffix_count occurrence =
  let s = masked_initializer occurrence in
  let rec go i count =
    if i >= 0 && s.[i] = '?' then go (i - 1) (count + 1)
    else count
  in
  go (String.length s - 1) 0

let propagates_error occurrence = try_suffix_count occurrence > 0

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

(* The combinator tail method name: the identifier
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

let is_error_combinator occurrence =
  tail_kind occurrence = occurrence.tail_kind
  && (occurrence.tail_kind = "map_err"
      || occurrence.tail_kind = "ok_or_else"
      || occurrence.tail_kind = "ok_or")

let is_map_err occurrence = tail_kind occurrence = "map_err"
let is_ok_or_else occurrence = tail_kind occurrence = "ok_or_else"
let is_ok_or occurrence = tail_kind occurrence = "ok_or"

(* [map_err] remaps an existing [Err]; [ok_or] /
   [ok_or_else] supply the error for a [None]. *)
let remaps_error occurrence = is_map_err occurrence

let supplies_error_from_option occurrence =
  is_ok_or_else occurrence || is_ok_or occurrence

(* [map_err] / [ok_or_else] build the error only on
   the failure variant; [ok_or]'s argument is
   evaluated eagerly either way. *)
let is_lazy_error occurrence =
  is_map_err occurrence || is_ok_or_else occurrence

(* The masked error argument: the text between the
   tail call's parentheses on the masked
   initializer, so a string-literal argument reads
   as empty and parentheses inside it do not split. *)
let masked_error_argument occurrence =
  match tail_open occurrence with
  | None -> ""
  | Some open_idx ->
      let s = stripped_initializer occurrence in
      trim
        (String.sub s (open_idx + 1)
           (String.length s - open_idx - 2))

(* The error argument verbatim from the unmasked
   text.  The masked and unmasked initializers have
   the same length, so masked offsets index the
   original; stripping only cuts the end. *)
let error_argument_text occurrence =
  match tail_open occurrence with
  | None -> ""
  | Some open_idx ->
      let original = initializer_text occurrence in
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

(* A [::] path of identifiers, as passed for a
   function or constructor: [io::Error::other]. *)
let is_path_text s =
  let n = String.length s in
  let segment i =
    if i >= n || not (is_ident_char s.[i]) then None
    else
      let rec go j =
        if j < n && is_ident_char s.[j] then go (j + 1) else j
      in
      Some (go i)
  in
  let rec go i segments =
    match segment i with
    | None -> false
    | Some j ->
        if j = n then segments >= 1
        else if j + 1 < n && s.[j] = ':' && s.[j + 1] = ':' then
          go (j + 2) (segments + 1)
        else false
  in
  go 0 0

(* The error argument form, as the census classified
   it on the masked argument. *)
let argument_form occurrence =
  let a = masked_error_argument occurrence in
  if starts_with a "|" || starts_with a "move |" then "closure"
  else if a = "" then "string-literal"
  else if is_ident_text a then "ident"
  else if is_path_text a then "path"
  else if contains a "{" then "struct-literal"
  else "other"

(* The closure parameter between the first pair of
   [|] bars ([||] reads empty); empty for the
   non-closure argument forms. *)
let closure_param occurrence =
  if argument_form occurrence <> "closure" then ""
  else
    let a = masked_error_argument occurrence in
    match String.index_opt a '|' with
    | None -> ""
    | Some first -> (
        match String.index_from_opt a (first + 1) '|' with
        | None -> ""
        | Some second ->
            trim (String.sub a (first + 1) (second - first - 1)))

let has_await occurrence =
  contains (masked_initializer occurrence) ".await"

let has_try occurrence = contains (masked_initializer occurrence) "?"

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

let count_argument_form name occurrences =
  count_where (fun o -> argument_form o = name) occurrences

let count_test_source occurrences =
  count_where is_test_source occurrences

let count_single_line occurrences =
  count_where is_single_line occurrences

let count_mutable occurrences = count_where is_mutable occurrences

let count_error_combinator occurrences =
  count_where is_error_combinator occurrences

let count_remaps_error occurrences =
  count_where remaps_error occurrences

let count_supplies_error_from_option occurrences =
  count_where supplies_error_from_option occurrences

let count_lazy_error occurrences =
  count_where is_lazy_error occurrences

let count_propagates_error occurrences =
  count_where propagates_error occurrences

let count_has_await occurrences = count_where has_await occurrences
let count_has_try occurrences = count_where has_try occurrences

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
