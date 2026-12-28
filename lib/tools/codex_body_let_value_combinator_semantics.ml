(*
   Completeness deepening round 56 (2026-12-25, tools
   line): body-level surface opened in round 30
   (primary-lens total 64,250; rounds 30-39 bodied the
   macro / loop-transfer / async-move / return families,
   rounds 40-55 the let families -- let-else, let-match,
   conditional, typed, discard, struct-literal, Arc::new,
   conversion, literal-macro, self-receiver, clone-tail,
   literal-value, place-expression, panic-variant
   extraction and error-supplying combinator bindings,
   50,959 remaining); this round bodies the next coherent
   family, the remaining value-combinator let bindings --
   the initializer-tail partition of the [let] primary
   lens where the bound value is produced by a tail
   combinator that transforms the success value or
   supplies the absent-variant value: [let <pat> =
   <expr>.map(f);] (139), [.and_then(f);] (87),
   [.unwrap_or_else(f);] (123), [.unwrap_or(v);] (86) and
   [.unwrap_or_default();] (51), 486 occurrences. The
   [.filter] / [.ok] / [.then] tails are their own later
   families. Masked census as in round 30
   (string/comment/char-literal masked for detection,
   original text kept for verbatim excerpts; 636 files);
   if-let / while-let / let-chain heads are excluded from
   this family as in earlier rounds. A value-combinator
   let occurrence is a [let] statement whose whole
   initializer, after stripping trailing [?] try
   operators, ends in a [.map(...)] / [.and_then(...)] /
   [.unwrap_or(...)] / [.unwrap_or_else(...)] /
   [.unwrap_or_default()] method call: 533 in all, of
   which 47 were already bodied in rounds 40-55 under
   their pattern or initializer partitions; this round
   bodies the remaining 486 and no occurrence is deducted
   twice. Patterns: plain identifier 405, [mut]
   identifier 75, tuple destructure 4, slice 2; no struct,
   discard, type-ascribed or let-else form remains in the
   family. Binding names led by [state] 22 (the poisoned-
   lock recoveries), [result] 13, [path] 9. Test-file 63,
   production-file 423; 17 of 18 crates carry any:
   core/tools 121, rmcp-client 106, codex-mcp 94,
   shell-command 31, code-mode-runtime 22,
   core/unified_exec 21, code-mode-protocol 16,
   git-utils 15, ext/goal 11, file-watcher 11,
   code-mode-host 10, code-mode 9, tools 7, apply-patch
   4, file-search 4, execpolicy 3, exec-server-protocol
   1; file-system none. Contexts: after [;] 272, block
   head after [{] 156, after [}] 56, after a [#[cfg(..)]]
   attribute 2. Terminator [;] throughout. Argument
   forms: closure 230 (115 of the [map] sites, 64 of
   [and_then], 51 of [unwrap_or_else]; closure parameters
   [||] 37, [|_|] 15), function/constructor path passed
   as a function pointer 123 (72 of them
   [PoisonError::into_inner] / [std::sync::PoisonError::
   into_inner] on [unwrap_or_else], [map(PathBuf::from)],
   [map(str::to_owned)]), plain identifier 40, empty 51
   (every [unwrap_or_default]), expression 18
   ([unwrap_or(&default_guidance)] and kin), quoted
   literal 12 (10 string, 2 char [unwrap_or('\0')]),
   number literal 9, tuple 3. Suffixes: no suffix 480,
   [?] propagation 6. Bodies: 149 single-line, spans
   total 2,123 lines, longest 48; the initializer itself
   awaits in 24 and carries a [?] in 18.

   Semantics, as Rust defines them. [Option::map] /
   [Result::map] apply their function only to the
   present / [Ok] value and pass the absent variant
   through untouched -- [map(PathBuf::from)] on the
   Windows powershell path, [map(str::to_owned)] on the
   patch environment id. [and_then] is the flattening
   form: its closure returns another [Option] / [Result],
   so a miss at either stage binds [None] --
   [span_w3c_trace_context(..).and_then(|trace|
   trace.traceparent)]. [unwrap_or_else] is the lazy
   default: the closure or function pointer runs only on
   the absent variant, which is why 72 sites pass
   [PoisonError::into_inner] to recover a poisoned mutex
   guard instead of propagating the poison. [unwrap_or]
   is the eager default: its argument is evaluated
   whether or not the value is present, so its 86 sites
   pass only cheap values (identifiers, [u64::MAX], the
   empty string, [-1]). [unwrap_or_default] takes the
   type's [Default] -- the proto session limits, the
   empty first line -- with no argument to evaluate.
   The receiver expression is evaluated exactly once and
   any [.await] inside it (24) completes before the
   variant is inspected. This module is the shared
   semantic core; the four sibling registry modules body
   all 486 occurrences semantic 1:1 (source, line,
   end_line, pattern_kind, tail_kind, context,
   terminator, binding text verbatim with whitespace
   outside string literals collapsed and comments
   dropped, since collapsing would let a line comment
   swallow the following code):
   codex_core_body_let_value_combinator_semantics.ml
   (core 142), codex_mcp_body_let_value_combinator_
   semantics.ml (codex-mcp 94),
   codex_rmcp_client_body_let_value_combinator_
   semantics.ml (rmcp-client 106),
   codex_tools_body_let_value_combinator_semantics.ml
   (remaining crates 144). [pattern] / [binding_name]
   / [initializer_text] split the text at the binding
   [=], [pattern_kind] and [tail_kind] (agreeing with
   every registry field) classify the pattern and the
   masked initializer tail, [transforms_success] /
   [supplies_default] / [is_lazy_default] /
   [is_eager_default] / [uses_type_default] /
   [argument_text] / [argument_form] / [closure_param] /
   [try_suffix_count] / [has_await] / [has_try] read the
   combinator's own shape; host effects stay with the
   caller via [run]'s check callback. ococ overlap:
   OCaml [Option.map] / [Option.bind] / [Option.value]
   supply the same values but there is no method-tail
   combinator grammar, eager [unwrap_or] argument or
   [Default] trait surface; registered only, no
   replacement.
*)

type value_combinator_let = {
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
   is at the end (6 single, 480 none). *)
let stripped_initializer occurrence =
  let rec strip s =
    let s = trim s in
    if ends_with s "?" then strip (String.sub s 0 (String.length s - 1))
    else s
  in
  strip (masked_initializer occurrence)

(* How many trailing [?] propagations follow the
   combinator tail (6 of 486, all on [and_then] x5 /
   [unwrap_or] x1 of a [Result] receiver). *)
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

let is_value_combinator occurrence =
  tail_kind occurrence = occurrence.tail_kind
  && (occurrence.tail_kind = "map"
      || occurrence.tail_kind = "and_then"
      || occurrence.tail_kind = "unwrap_or"
      || occurrence.tail_kind = "unwrap_or_else"
      || occurrence.tail_kind = "unwrap_or_default")

let is_map occurrence = tail_kind occurrence = "map"
let is_and_then occurrence = tail_kind occurrence = "and_then"
let is_unwrap_or occurrence = tail_kind occurrence = "unwrap_or"

let is_unwrap_or_else occurrence =
  tail_kind occurrence = "unwrap_or_else"

let is_unwrap_or_default occurrence =
  tail_kind occurrence = "unwrap_or_default"

(* [map] / [and_then] transform the success value
   ([and_then] flattening a nested [Option] / [Result]);
   the [unwrap_or*] tails supply the value for the
   absent / error variant instead. *)
let transforms_success occurrence =
  is_map occurrence || is_and_then occurrence

let supplies_default occurrence =
  is_unwrap_or occurrence || is_unwrap_or_else occurrence
  || is_unwrap_or_default occurrence

(* [unwrap_or_else] builds its default only on the
   absent variant (72 of its 123 sites pass
   [PoisonError::into_inner] to recover a poisoned
   lock guard); [unwrap_or]'s argument is evaluated
   eagerly either way, and [unwrap_or_default] takes
   the type's [Default] with no argument at all. *)
let is_lazy_default occurrence = is_unwrap_or_else occurrence
let is_eager_default occurrence = is_unwrap_or occurrence
let uses_type_default occurrence = is_unwrap_or_default occurrence

(* The masked combinator argument: the text between the
   tail call's parentheses on the masked
   initializer, so a quoted-literal argument reads
   as empty and parentheses inside it do not split. *)
let masked_argument occurrence =
  match tail_open occurrence with
  | None -> ""
  | Some open_idx ->
      let s = stripped_initializer occurrence in
      trim
        (String.sub s (open_idx + 1)
           (String.length s - open_idx - 2))

(* The combinator argument verbatim from the unmasked
   text.  The masked and unmasked initializers have
   the same length, so masked offsets index the
   original; stripping only cuts the end. *)
let argument_text occurrence =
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

(* The argument form, as the census classified it on
   the masked argument: an empty masked argument is
   the argument-less [unwrap_or_default] or a
   quoted-literal default to [unwrap_or]. *)
let is_number_text s =
  let n = String.length s in
  let start = if n > 0 && s.[0] = '-' then 1 else 0 in
  n > start
  && s.[start] >= '0' && s.[start] <= '9'
  && (let rec go i =
        i >= n
        || ((is_ident_char s.[i] || s.[i] = '.') && go (i + 1))
      in
      go start)

let argument_form occurrence =
  let a = masked_argument occurrence in
  if starts_with a "|" || starts_with a "move |" then "closure"
  else if a = "" then
    if is_unwrap_or_default occurrence then "empty"
    else "quoted-literal"
  else if is_ident_text a then "ident"
  else if is_path_text a then "path"
  else if is_number_text a then "number-literal"
  else if starts_with a "(" then "tuple"
  else "expression"

(* The closure parameter between the first pair of
   [|] bars ([||] reads empty); empty for the
   non-closure argument forms. *)
let closure_param occurrence =
  if argument_form occurrence <> "closure" then ""
  else
    let a = masked_argument occurrence in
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

let count_value_combinator occurrences =
  count_where is_value_combinator occurrences

let count_transforms_success occurrences =
  count_where transforms_success occurrences

let count_supplies_default occurrences =
  count_where supplies_default occurrences

let count_lazy_default occurrences =
  count_where is_lazy_default occurrences

let count_eager_default occurrences =
  count_where is_eager_default occurrences

let count_type_default occurrences =
  count_where uses_type_default occurrences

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
