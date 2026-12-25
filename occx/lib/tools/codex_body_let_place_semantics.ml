(*
   Completeness deepening round 53 (2026-12-25, tools line):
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
   tail let bindings 631 round 51, literal-value let bindings
   476 round 52, 52,472 remaining); this round bodies the next
   coherent family, the remaining plain place-expression let
   bindings [let <pat> = <place>;] -- the initializer partition
   of the [let] primary lens where the bound value is read
   straight out of an existing place (a bare identifier, a
   [::] path, a field chain, or an index/slice place),
   optionally under a [&] / [&mut] borrow, a [&*] reborrow or
   a [*] dereference, with no call, operator, macro or literal
   producing it -- 495 occurrences. Masked census as in round
   30 (string/comment/char-literal masked for detection,
   original text kept for verbatim excerpts; 636 files,
   hashless raw strings and byte-char literals masked as
   corrected in rounds 42/53), reproducing round 30's
   [matches!] 703, [loop] 101, [break] 135, [continue] 304,
   [let] 21,822, [while] 117, [.await] 6,995, [?] 5,795 and
   unsafe blocks 48 exactly as census checks ([if] recounts
   4,868 and [match] 1,504, each a few off the registered
   figure, so registered figures are kept for the lens
   arithmetic). A place-expression let occurrence is a [let]
   statement (not an [if let] / [while let] / let-chain head)
   whose whole initializer matches the place grammar
   [prefix? ident (::ident | .field | .0 |
   [index])*] on the masked text, excluding the unit
   constructor [None] (46 remaining, its own family) and
   [.await] tails (a future poll, not a field): 577 in all, of
   which 82 were already bodied in rounds 40-52 under their
   pattern or initializer partitions; this round bodies the
   remaining 495 and no occurrence is deducted twice. Prefixes:
   plain 322, [&] borrow 157, [&mut] borrow 6, [&*] reborrow 6,
   [*] dereference 4. Shapes: field chain 245, bare identifier
   173, index/slice place 49 (slice range 12, index expression
   itself calling 7, tuple field [.0] 11), [::] path 28.
   Patterns: plain identifier 339, struct destructure 77,
   [mut] identifier 67, tuple destructure 9, constructor
   destructure 2, slice destructure 1; no type-ascribed,
   discard or let-else form remains in the family. Binding
   names led by [manager] 13, [turn] 10, [expected] 8,
   [agent_id] 8, [process_id] 8; same-name shadow rebinds
   [let x = x;] 20, [self] places 36. Test-file 129,
   production-file 366; 16 of 18 crates carry any: core/tools
   203, rmcp-client 84, codex-mcp 56, core/unified_exec 54,
   code-mode-runtime 27, shell-command 25, ext/goal 7,
   exec-server-protocol 6, apply-patch 5, code-mode 5,
   file-search 5, file-watcher 5, tools 5, code-mode-host 4,
   git-utils 3, file-system 1; execpolicy and file-watcher
   carry none in this family beyond the file-watcher 5
   counted above, and no occurrence sits in execpolicy.
   Contexts: after [;] 273, block head after [{] 190, after
   [}] 30, after an attribute 2. Terminator [;] throughout.
   Bodies: 426 single-line, spans total 929 lines, longest
   21. Verbatim full-text presence in prior body text
   (OCaml-escaped, whitespace-normalised): 43 of 495 already
   present inside earlier bodies and re-bodied here so the
   cluster denominator closes.

   Semantics, as Rust defines them. A place expression names
   storage, not a fresh value: a plain binding (322) moves
   the value out of the place when its type is not [Copy]
   (the source place is then unusable until reinitialised)
   and copies it when it is, which is why the same-name
   shadow rebinds (20, [let turn = turn;]) and the struct
   destructures (77, [let Self { .. } = self;] and the
   macro-template [let $request { $($field,)+ sandbox } =
   request;] that forces a wire-conversion update when a
   field is added) are ownership transfers, not aliases. A
   [&] borrow (157) binds a shared reference to the place
   without moving it -- [let arg = &args[idx];] in the
   windows dangerous-command scan, [let inner_lines =
   &original_lines[1..original_lines.len() - 1];] slicing
   the heredoc wrapper off a patch -- and an index place
   (49) panics on an out-of-bounds index or a slice range
   that is not on a char boundary, the output-collection
   [let tail = &text[prefix_len..];] / [let mut suffix =
   &tail[omitted..];] eviction pair being the production
   shape. A [&mut] borrow (6) is exclusive for its lifetime,
   a [&*] reborrow (6) reborrows through a dereference
   ([&*self.observer.0]), and a [*] dereference (4) reads
   through the pointer place. The index expression inside
   an index place may itself call (7, [&src[node.byte_range()]]);
   the place grammar only fixes that nothing outside the
   brackets produces the bound value. This module is the
   shared semantic core; the four sibling registry modules
   body all 495 occurrences semantic 1:1 (source, line,
   end_line, pattern_kind, place_kind, context, terminator,
   binding text verbatim with whitespace outside string
   literals collapsed and comments dropped, since collapsing
   would let a line comment swallow the following code):
   codex_core_body_let_place_semantics.ml (core 257),
   codex_mcp_body_let_place_semantics.ml (codex-mcp 56),
   codex_rmcp_client_body_let_place_semantics.ml (rmcp-client
   84), codex_tools_body_let_place_semantics.ml (remaining
   crates 98). [pattern] / [binding_name] / [initializer_text]
   split the text at the binding [=], [pattern_kind] and
   [place_kind] (agreeing with every registry field) classify
   the pattern and the masked initializer, [prefix_kind] /
   [shape_kind] / [root_name] / [is_self_place] /
   [is_shadow_rebind] / [has_index] / [is_slice_index] /
   [has_tuple_field] / [segment_count] read the place's own
   shape; host effects stay with the caller via [run]'s check
   callback. ococ overlap: OCaml rebinds values and record
   fields with [let] too but has no Rust place/borrow
   distinction, [&mut] exclusive reborrow or index-place
   surface; registered only, no replacement.
*)

type place_let = {
  source : string;
  line : int;
  end_line : int;
  pattern_kind : string;
  place_kind : string;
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
   scans run on this so string contents inside an
   index place never count as fields or operators. *)
let masked_initializer occurrence =
  trim (mask (initializer_text occurrence))

(* How the place is taken: moved/copied plain, shared
   or exclusive borrow, reborrow through a
   dereference, or read through a dereference. *)
let prefix_kind occurrence =
  let masked = masked_initializer occurrence in
  if starts_with masked "&mut " || masked = "&mut" then "ref-mut"
  else if starts_with masked "&*" then "reborrow"
  else if starts_with masked "&" then "ref"
  else if starts_with masked "*" then "deref"
  else "plain"

(* The place shape: an index/slice place if it carries
   brackets, else a field chain, a [::] path, or a
   bare identifier. *)
let shape_kind occurrence =
  let masked = masked_initializer occurrence in
  if contains masked "[" then "index"
  else if contains masked "." then "field"
  else if contains masked "::" then "path"
  else "ident"

let place_kind occurrence =
  prefix_kind occurrence ^ "-" ^ shape_kind occurrence

let is_place occurrence =
  place_kind occurrence = occurrence.place_kind
  && masked_initializer occurrence <> "None"
  && not (ends_with (masked_initializer occurrence) ".await")

let is_plain occurrence = prefix_kind occurrence = "plain"
let is_ref occurrence = prefix_kind occurrence = "ref"
let is_ref_mut occurrence = prefix_kind occurrence = "ref-mut"
let is_reborrow occurrence = prefix_kind occurrence = "reborrow"
let is_deref occurrence = prefix_kind occurrence = "deref"
let is_borrow occurrence =
  is_ref occurrence || is_ref_mut occurrence
  || is_reborrow occurrence

(* The root identifier of the place, after any
   borrow/dereference prefix: [self] for a receiver
   place, the variable or type name otherwise. *)
let root_name occurrence =
  let masked = masked_initializer occurrence in
  let stripped =
    if starts_with masked "&mut " then
      trim (String.sub masked 5 (String.length masked - 5))
    else if starts_with masked "&*" || starts_with masked "&"
            || starts_with masked "*"
    then
      let skip = if starts_with masked "&*" then 2 else 1 in
      trim (String.sub masked skip (String.length masked - skip))
    else masked
  in
  let n = String.length stripped in
  let rec go i =
    if i < n && is_ident_char stripped.[i] then go (i + 1) else i
  in
  String.sub stripped 0 (go 0)

let is_self_place occurrence = root_name occurrence = "self"

(* [let x = x;] / [let mut x = x;]: the binding
   shadows its own source place, taking ownership
   (or a copy) under the same name. *)
let is_shadow_rebind occurrence =
  is_plain occurrence
  && is_ident_text (binding_name occurrence)
  && binding_name occurrence = masked_initializer occurrence

let has_index occurrence = shape_kind occurrence = "index"

(* A [..] range inside the index brackets: the place
   is a slice, not a single element. *)
let is_slice_index occurrence =
  let masked = masked_initializer occurrence in
  let n = String.length masked in
  let rec go i depth =
    if i >= n then false
    else if masked.[i] = '[' then go (i + 1) (depth + 1)
    else if masked.[i] = ']' then go (i + 1) (depth - 1)
    else if
      depth > 0 && masked.[i] = '.' && i + 1 < n
      && masked.[i + 1] = '.'
    then true
    else go (i + 1) depth
  in
  go 0 0

(* A tuple field [.0] outside the index brackets. *)
let has_tuple_field occurrence =
  let masked = masked_initializer occurrence in
  let n = String.length masked in
  let rec go i depth =
    if i >= n then false
    else if masked.[i] = '[' then go (i + 1) (depth + 1)
    else if masked.[i] = ']' then go (i + 1) (depth - 1)
    else if
      depth = 0 && masked.[i] = '.' && i + 1 < n
      && masked.[i + 1] >= '0' && masked.[i + 1] <= '9'
    then true
    else go (i + 1) depth
  in
  go 0 0

(* Place segments after the root: field, path and
   index steps outside the index brackets (the index
   expression itself is not counted). *)
let segment_count occurrence =
  let masked = masked_initializer occurrence in
  let n = String.length masked in
  let rec go i depth acc =
    if i >= n then acc
    else if masked.[i] = '[' then
      go (i + 1) (depth + 1) (if depth = 0 then acc + 1 else acc)
    else if masked.[i] = ']' then go (i + 1) (depth - 1) acc
    else if depth > 0 then go (i + 1) depth acc
    else if masked.[i] = '.' && not (i + 1 < n && masked.[i + 1] = '.')
    then go (i + 1) depth (acc + 1)
    else if
      masked.[i] = ':' && i + 1 < n && masked.[i + 1] = ':'
    then go (i + 2) depth (acc + 1)
    else go (i + 1) depth acc
  in
  go 0 0 0

let count_where pred occurrences =
  List.length (List.filter pred occurrences)

let count_pattern_kind name occurrences =
  count_where (fun o -> o.pattern_kind = name) occurrences

let count_place_kind name occurrences =
  count_where (fun o -> o.place_kind = name) occurrences

let count_context name occurrences =
  count_where (fun o -> o.context = name) occurrences

let count_terminator name occurrences =
  count_where (fun o -> o.terminator = name) occurrences

let count_test_source occurrences =
  count_where is_test_source occurrences

let count_single_line occurrences =
  count_where is_single_line occurrences

let count_mutable occurrences = count_where is_mutable occurrences

let count_place occurrences = count_where is_place occurrences

let count_prefix name occurrences =
  count_where (fun o -> prefix_kind o = name) occurrences

let count_shape name occurrences =
  count_where (fun o -> shape_kind o = name) occurrences

let count_self_place occurrences =
  count_where is_self_place occurrences

let count_shadow_rebind occurrences =
  count_where is_shadow_rebind occurrences

let count_slice_index occurrences =
  count_where is_slice_index occurrences

let count_tuple_field occurrences =
  count_where has_tuple_field occurrences

let count_borrow occurrences = count_where is_borrow occurrences

(* Every registry [pattern_kind] / [place_kind]
   agrees with the kind derived from the bodied
   text. *)
let count_pattern_kind_agree occurrences =
  count_where
    (fun o -> pattern_kind o = o.pattern_kind)
    occurrences

let count_place_kind_agree occurrences =
  count_where
    (fun o -> place_kind o = o.place_kind)
    occurrences

let find ~source ~line occurrences =
  List.find_opt
    (fun o -> o.source = source && o.line = line)
    occurrences
