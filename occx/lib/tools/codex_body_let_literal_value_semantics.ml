(*
   Completeness deepening round 52 (2026-12-25, tools line):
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
   round 49, self-receiver let bindings 465 round 50, clone-
   tail let bindings 631 round 51, 52,948 remaining); this
   round bodies the next coherent family, the remaining
   literal-value let bindings [let <pat> = <literal>;] -- the
   initializer partition of the [let] primary lens where the
   bound value is spelled out at the binding site as a string,
   byte-string, array, tuple, numeric or boolean literal, with
   no call, operator or macro producing it (the round 49
   literal-macro family is the macro-spelled sibling) -- 476
   occurrences. Masked census as in round 30 (string/comment/
   char-literal masked for detection, original text kept for
   verbatim excerpts; 636 files, hashless raw strings masked
   as raw strings as corrected in round 42), reproducing
   round 30's [matches!] 703, [loop] 101, [break] 135,
   [continue] 304 and unsafe blocks 48 exactly as census
   checks ([let] recounts 21,821, [while] 120, [if] 4,875,
   [match] 1,504, [.await] 6,990 and [?] 5,794, each a few off
   the registered figure, so registered figures are kept for
   the lens arithmetic). A literal-value let occurrence is a
   [let] statement (not an [if let] / [while let] / let-chain
   head) whose whole initializer is one literal: a string or
   byte-string literal alone (masked initializer empty), an
   array literal [[..]] (repeat form [[value; count]]
   included), a tuple literal [(a, b, ..)] with a top-level
   comma and a non-closure head, a numeric literal, or
   [true] / [false]: 493 in all, of which 17 were already
   bodied in rounds 40-51 under their pattern or initializer
   partitions; this round bodies the remaining 476 and no
   occurrence is deducted twice. Literal kinds: string 240
   (raw strings 56 of them), array 116 (repeat form 10, empty
   1), numeric 54 (led by [0] 40 and [0usize] 6), bool 47
   ([false] 40, [true] 7), tuple 15, byte-string 4.
   Patterns: plain identifier 327, [mut] identifier 148, tuple
   destructure 1; no type-ascribed, discard or let-else form
   remains in the family. Binding names are led by [inner]
   33, [patch] 16, [real] 14, [policy_src] 13 and [source]
   11. Test-file 273, production-file 203; 17 of 18 crates
   carry any: core/tools 111, shell-command 101, rmcp-client
   76, apply-patch 41, codex-mcp 33, code-mode-runtime 26,
   execpolicy 16, git-utils 15, code-mode-host 13,
   code-mode-protocol 10, core/unified_exec 10, tools 9,
   file-search 5, code-mode 3, exec-server-protocol 3,
   ext/goal 3, file-system 1; file-watcher none. Contexts
   (what immediately precedes the binding): after [;] 293,
   block head after [{] 154, after [}] 24, after an attribute
   5. Terminator [;] throughout. Bodies: 379 single-line,
   spans total 1,699 lines, longest 96. Verbatim full-text
   presence in prior body text (OCaml-escaped, whitespace-
   normalised): 15 of 476 already present inside earlier
   bodies and re-bodied here so the cluster denominator
   closes.

   Semantics, as Rust defines them. The initializer is a
   compile-time-spelled value: evaluating it runs no user
   code of its own, so the binding simply names that value,
   and the [mut] bindings (148) are the accumulators and
   flags the following code then rewrites -- counters seeded
   at [0] (40 of the 54 numeric literals), [false] contention
   and completion flags (40 of the 47 booleans), a zeroed
   [let mut generation = [0; 32];] epoch array. A string
   literal (240) binds a [&'static str] borrowed from the
   binary, raw strings (56) keeping their contents byte-exact
   -- the execpolicy [policy_src] rule texts and apply-patch
   [patch] fixtures are spelled that way so the parser under
   test sees exactly the bytes written -- while a byte-string
   (4) binds [&'static [u8; N]], the shell-snapshot
   [b"\0CODEX_SNAPSHOT_POSIX_STARTUP\0"] marker being the
   production case: the NUL framing is part of the value and
   no UTF-8 validity is promised. An array literal (116)
   evaluates its element expressions left to right into a
   fixed-size [ [T; N] ] (the repeat form [[value; count]],
   10, evaluates [value] once and copies it, which is why
   only [Copy] elements or a const block may repeat), and a
   tuple literal (15) evaluates its components left to right
   into an anonymous product, the elicitation
   [let key = (server_name, id);] composite map key being
   the production shape. Element and component expressions
   inside an array or tuple may themselves call, clone or
   await; the literal only fixes the container. This module
   is the shared semantic core; the four sibling registry
   modules body all 476 occurrences semantic 1:1 (source,
   line, end_line, pattern_kind, literal_kind, context,
   terminator, binding text verbatim with whitespace outside
   string literals collapsed and comments dropped, since
   collapsing would let a line comment swallow the following
   code): codex_core_body_let_literal_value_semantics.ml
   (core 121), codex_mcp_body_let_literal_value_semantics.ml
   (codex-mcp 33), codex_rmcp_client_body_let_literal_value_
   semantics.ml (rmcp-client 76), codex_tools_body_let_
   literal_value_semantics.ml (remaining crates 246).
   [pattern] / [binding_name] / [initializer_text] split the
   text at the binding [=], [literal_kind] (agreeing with
   every registry [literal_kind]) classifies the masked
   initializer, [is_raw_string] / [is_repeat_array] /
   [array_element_count] / [tuple_arity] / [bool_value] /
   [numeric_text] read the literal's own shape; host effects
   stay with the caller via [run]'s check callback. ococ
   overlap: OCaml spells these values with its own string,
   array, tuple, numeric and boolean literals and has no
   Rust byte-string or raw-string surface; there is no ococ
   counterpart to reuse, registered only, no replacement.
*)

type literal_value_let = {
  source : string;
  line : int;
  end_line : int;
  pattern_kind : string;
  literal_kind : string;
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


(* The literal kind, derived as the census classified it;
   the registry [literal_kind] field carries the same
   value. A string or byte-string literal masks to an
   empty initializer; the byte prefix on the unmasked
   text tells the two apart. *)
let literal_kind occurrence =
  let masked = masked_initializer occurrence in
  let raw = initializer_text occurrence in
  if masked = "" then
    if starts_with raw "b\"" || starts_with raw "br" then
      "byte-string"
    else "string"
  else if masked = "true" || masked = "false" then "bool"
  else if starts_with masked "[" && ends_with masked "]" then
    "array"
  else if starts_with masked "(" && ends_with masked ")" then
    "tuple"
  else "numeric"

let is_literal_value occurrence =
  literal_kind occurrence = occurrence.literal_kind

(* A raw string [r#".."#] / [r".."](: contents are kept
   byte-exact, no escape processing. *)
let is_raw_string occurrence =
  let raw = initializer_text occurrence in
  starts_with raw "r\"" || starts_with raw "r#"

(* Top-level separators inside the masked initializer's
   outer brackets: commas for element lists, the [;] of
   the repeat form. *)
let top_level_count occurrence target =
  let masked = masked_initializer occurrence in
  let n = String.length masked in
  let rec go i depth acc =
    if i >= n then acc
    else
      let c = masked.[i] in
      if c = '(' || c = '[' || c = '{' then
        go (i + 1) (depth + 1) acc
      else if c = ')' || c = ']' || c = '}' then
        go (i + 1) (depth - 1) acc
      else if c = target && depth = 1 then
        go (i + 1) depth (acc + 1)
      else go (i + 1) depth acc
  in
  go 0 0 0

(* [[value; count]]: [value] is evaluated once and
   copied into every slot. *)
let is_repeat_array occurrence =
  literal_kind occurrence = "array"
  && top_level_count occurrence ';' > 0

let is_empty_array occurrence =
  literal_kind occurrence = "array"
  && masked_initializer occurrence = "[]"

(* Element count of a list-form array literal; the
   repeat form and the empty array report [None] /
   [Some 0] respectively, since their counts are not
   spelled as element lists. *)
(* Whether the masked initializer's outer bracket
   closes right after a trailing comma, which does not
   add an element or component. *)
let has_trailing_comma occurrence =
  let masked = masked_initializer occurrence in
  let rec go i =
    if i < 0 then false
    else if masked.[i] = ' ' || masked.[i] = '\n'
            || masked.[i] = '\t'
    then go (i - 1)
    else masked.[i] = ','
  in
  go (String.length masked - 2)

let array_element_count occurrence =
  if literal_kind occurrence <> "array" then None
  else if is_empty_array occurrence then Some 0
  else if is_repeat_array occurrence then None
  else
    let commas = top_level_count occurrence ',' in
    Some
      ((if has_trailing_comma occurrence then commas - 1
        else commas)
       + 1)

(* Component count of a tuple literal, from its
   top-level commas (a trailing comma does not add a
   component). *)
let tuple_arity occurrence =
  if literal_kind occurrence <> "tuple" then None
  else
    let commas = top_level_count occurrence ',' in
    let trimmed =
      if has_trailing_comma occurrence then commas - 1
      else commas
    in
    Some (trimmed + 1)

let bool_value occurrence =
  match masked_initializer occurrence with
  | "true" -> Some true
  | "false" -> Some false
  | _ -> None

(* The numeric literal as spelled, suffix included
   ([0usize], [16_384]); [None] for other kinds. *)
let numeric_text occurrence =
  if literal_kind occurrence = "numeric" then
    Some (masked_initializer occurrence)
  else None

let is_mutable_literal occurrence = is_mutable occurrence

let count_where pred occurrences =
  List.length (List.filter pred occurrences)

let count_pattern_kind name occurrences =
  count_where (fun o -> o.pattern_kind = name) occurrences

let count_literal_kind name occurrences =
  count_where (fun o -> o.literal_kind = name) occurrences

let count_context name occurrences =
  count_where (fun o -> o.context = name) occurrences

let count_terminator name occurrences =
  count_where (fun o -> o.terminator = name) occurrences

let count_test_source occurrences =
  count_where is_test_source occurrences

let count_single_line occurrences =
  count_where is_single_line occurrences

let count_mutable occurrences = count_where is_mutable occurrences

let count_literal_value occurrences =
  count_where is_literal_value occurrences

let count_raw_string occurrences =
  count_where is_raw_string occurrences

let count_repeat_array occurrences =
  count_where is_repeat_array occurrences

let count_empty_array occurrences =
  count_where is_empty_array occurrences

(* Every registry [literal_kind] agrees with the kind
   derived from the bodied text. *)
let count_literal_kind_agree occurrences =
  count_where
    (fun o -> literal_kind o = o.literal_kind)
    occurrences

let find ~source ~line occurrences =
  List.find_opt
    (fun o -> o.source = source && o.line = line)
    occurrences
