(*
   Completeness deepening round 49 (2026-12-25, tools line):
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
   let-else lens, 54,630 remaining); this round bodies the
   next coherent family, the remaining literal-construction
   macro let bindings [let <pat> = format!(..);] /
   [vec![..]] / [json!(..)] / [concat!(..)] -- the
   initializer-head partition of the [let] primary lens where
   the bound value is spelled out literally at the binding
   site by one of the four std/serde_json literal macros --
   586 occurrences.
   Masked census as in round 30 (string/comment/char-literal
   masked for detection, original text kept for verbatim
   excerpts; 636 files, hashless raw strings masked as raw
   strings as corrected in round 42), reproducing round 30's
   [matches!] 703, [while] 117, [loop] 101, [.await] 6,995,
   [break] 135, [continue] 304, unsafe blocks 48 and [if]
   4,867 exactly as census checks ([let] recounts 21,815,
   [?] 5,797 and [match] 1,504, each a few off the registered
   figure, so registered figures are kept for the lens
   arithmetic). A literal-macro let occurrence is a [let]
   statement (not an [if let] / [while let] / let-chain head)
   whose initializer head is [format!] / [vec!] / [json!] /
   [serde_json::json!] / [concat!]: 592 in all, of which 6
   were already bodied as type-ascribed bindings in round 43
   (the [let args: Vec<String> = vec![..]] form); this round
   bodies the remaining 586 and no occurrence is deducted
   twice. Macro kinds: [format!] 258, [vec!] 181, [json!] 142
   (bare [json!] 107, qualified [serde_json::json!] 35),
   [concat!] 5. Patterns: plain identifier 474, [mut]
   identifier 112; no tuple, discard, type-ascribed or
   let-else form remains in the family. Delimiters: [(..)]
   405 (every [format!] / [json!] / [concat!]), [[..]] 181
   (every [vec!]). [format!] explicit-argument commas at the
   top level: none 126 (captured identifiers only, as in
   [format!("tool-{cell_id}")]), one 108, two 17, three 5,
   four 1, five 1. [vec!] bodies: element lists 178, the
   repeat form [vec![value; count]] 3, empty none. [json!]
   bodies: object literals 137, array literals 5. Postfix
   after the macro invocation: none 581, a method chain 5
   ([.to_string()] 3, [.into_bytes()] 1,
   [.as_bytes().to_vec()] 1). Initializers: 49 contain a
   nested macro invocation inside the literal, 22 a
   [.clone()], 13 a [?] try operator, 1 an [.await]
   suspension. Binding names are led by [command] 42,
   [metadata] 20, [schema] 19, [expected] 16 and [tools] 14.
   Test-file 434, production-file 152; 17 of 18 crates carry
   any: rmcp-client 176, core/tools 142, codex-mcp 55,
   shell-command 54, apply-patch 26, code-mode-runtime 25,
   tools 20, code-mode-protocol 19, execpolicy 15,
   code-mode-host 12, git-utils 12, exec-server-protocol 10,
   core/unified_exec 6, code-mode 5, ext/goal 4, file-search
   4, file-watcher 1; file-system none. Contexts (what
   immediately precedes the binding): after [;] 415, block
   head after [{] 158, after [}] 13. Terminator [;]
   throughout. Bodies: 309 single-line, spans total 2,166
   lines, longest 68 (a json-schema compaction fixture).
   Verbatim full-text presence in prior body text (OCaml-
   escaped, whitespace-normalised): 1 of 586 already present
   inside earlier bodies and re-bodied here so the cluster
   denominator closes.

   Semantics, as Rust defines them. Each of the four macros
   expands at the binding site and evaluates its interpolated
   pieces exactly once, in written order, before the binding
   is observed: [format!] renders its format string (126 of
   the 258 rely on captured identifiers, so the captured
   locals are read, not moved, unless a [?] / [.clone()]
   inside an explicit argument says otherwise) and binds a
   fresh [String]; [vec!] binds a fresh [Vec] whose elements
   are the listed expressions (178) or, in the repeat form
   (3), [count] clones of the one value, which is why the
   repeat occurrences bind byte buffers
   ([vec![0; buffer_len]]); [json!] binds a
   [serde_json::Value] built from the literal tree (object
   137, array 5), evaluating each interpolated expression
   once and converting it through [Serialize], so a [json!]
   binding is where a tool schema, an elicitation result or
   an OAuth metadata document is spelled out in full;
   [concat!] (5) is the compile-time form, joining string
   literals (and [include_str!] pieces, as in the code-mode
   runtime helpers) into one [&'static str] with no runtime
   allocation. The [mut] bindings (112) are the ones the
   following code pushes into or extends -- the [command]
   argv vectors and [metadata] objects above all -- while
   the plain bindings (474) hand the literal straight to its
   consumer. Unlike the round 47 conversion constructors,
   nothing here converts an existing value: the bound value
   did not exist before the statement. This module is the
   shared semantic core; the four sibling registry modules
   body all 586 occurrences semantic 1:1 (source, line,
   end_line, pattern_kind, macro_kind, context, terminator,
   binding text verbatim with whitespace outside string
   literals collapsed and comments dropped, since collapsing
   would let a line comment swallow the following code):
   codex_core_body_let_literal_macro_semantics.ml (core 148),
   codex_mcp_body_let_literal_macro_semantics.ml (codex-mcp
   55),
   codex_rmcp_client_body_let_literal_macro_semantics.ml
   (rmcp-client 176),
   codex_tools_body_let_literal_macro_semantics.ml (remaining
   crates 207). [pattern] / [binding_name] /
   [initializer_text] split the text at the binding [=],
   [macro_head] / [macro_kind] (agreeing with every registry
   [macro_kind]) read the macro path, [delimiter] /
   [argument_text] / [postfix_text] / [postfix_kind] split
   the invocation at its matching delimiter on the masked
   text, [top_level_commas] counts the explicit arguments,
   [is_repeat_vec] / [json_value_kind] classify the literal
   body, [has_nested_macro] / [has_await] /
   [has_question_mark] / [has_clone] scan the masked
   initializer; host effects stay with the caller via [run]'s
   check callback. ococ overlap: OCaml spells these values
   with [Printf.sprintf], list literals, its own JSON
   constructors and [^] concatenation; there is no Rust
   [format!] / [vec!] / [json!] / [concat!] macro surface to
   reuse, registered only, no replacement.
*)

type literal_macro_let = {
  source : string;
  line : int;
  end_line : int;
  pattern_kind : string;
  macro_kind : string;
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
let is_mutable_pattern occurrence =
  occurrence.pattern_kind = "mut-ident"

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

(* The macro path heading the initializer, up to
   the [!]: [format], [vec], [json],
   [serde_json::json] or [concat]. *)
let macro_head occurrence =
  let m = masked_initializer occurrence in
  let n = String.length m in
  let rec take i =
    if i < n && (is_ident_char m.[i] || m.[i] = ':') then take (i + 1)
    else i
  in
  String.sub m 0 (take 0)

(* The macro kind, derived as the census classified
   it; the registry [macro_kind] field carries the
   same value.  The qualified [serde_json::json]
   head is the [json] kind. *)
let macro_kind occurrence =
  let head = macro_head occurrence in
  match String.rindex_opt head ':' with
  | Some i -> String.sub head (i + 1) (String.length head - i - 1)
  | None -> head

(* The invocation delimiter: [(] for [format!] /
   [json!] / [concat!], [[] for [vec!]. *)
let delimiter occurrence =
  let m = masked_initializer occurrence in
  let n = String.length m in
  let rec go i =
    if i >= n then ""
    else if m.[i] = '(' || m.[i] = '[' || m.[i] = '{' then
      String.sub m i 1
    else go (i + 1)
  in
  go 0

(* Span of the macro invocation inside the masked
   initializer: from its opening delimiter to the
   matching close, as (open, close) indices. *)
let invocation_span occurrence =
  let m = masked_initializer occurrence in
  let n = String.length m in
  let rec find_open i =
    if i >= n then None
    else if m.[i] = '(' || m.[i] = '[' || m.[i] = '{' then Some i
    else find_open (i + 1)
  in
  match find_open 0 with
  | None -> None
  | Some open_pos ->
      let rec go i depth =
        if i >= n then None
        else if m.[i] = '(' || m.[i] = '[' || m.[i] = '{' then
          go (i + 1) (depth + 1)
        else if m.[i] = ')' || m.[i] = ']' || m.[i] = '}' then
          if depth = 1 then Some (open_pos, i) else go (i + 1) (depth - 1)
        else go (i + 1) depth
      in
      go open_pos 0

(* The literal body inside the macro delimiters,
   verbatim. *)
let argument_text occurrence =
  let init = initializer_text occurrence in
  match invocation_span occurrence with
  | Some (open_pos, close_pos) ->
      String.sub init (open_pos + 1) (close_pos - open_pos - 1)
  | None -> ""

let masked_argument_text occurrence = mask (argument_text occurrence)

(* Whatever follows the macro invocation: empty
   for 581 of the 586, a method chain for 5. *)
let postfix_text occurrence =
  let init = initializer_text occurrence in
  match invocation_span occurrence with
  | Some (_, close_pos) ->
      trim
        (String.sub init (close_pos + 1)
           (String.length init - close_pos - 1))
  | None -> ""

let postfix_kind occurrence =
  let pf = trim (mask (postfix_text occurrence)) in
  if pf = "" then "none"
  else if starts_with pf ".await" then "await"
  else if starts_with pf "?" then "question"
  else if starts_with pf "." then "method"
  else if starts_with pf "[" then "index"
  else "other"

(* Top-level commas in the literal body: for
   [format!] the explicit arguments beyond the
   format string, for [vec!] / [json!] the element
   or member separators. *)
let top_level_commas occurrence =
  let m = masked_argument_text occurrence in
  let n = String.length m in
  let rec go i depth acc =
    if i >= n then acc
    else if m.[i] = '(' || m.[i] = '[' || m.[i] = '{' then
      go (i + 1) (depth + 1) acc
    else if m.[i] = ')' || m.[i] = ']' || m.[i] = '}' then
      go (i + 1) (depth - 1) acc
    else if m.[i] = ',' && depth = 0 then go (i + 1) depth (acc + 1)
    else go (i + 1) depth acc
  in
  go 0 0 0

(* The [vec![value; count]] repeat form: a
   top-level [;] and no top-level comma. *)
let is_repeat_vec occurrence =
  macro_kind occurrence = "vec"
  && top_level_commas occurrence = 0
  &&
  let m = masked_argument_text occurrence in
  let n = String.length m in
  let rec go i depth =
    if i >= n then false
    else if m.[i] = '(' || m.[i] = '[' || m.[i] = '{' then
      go (i + 1) (depth + 1)
    else if m.[i] = ')' || m.[i] = ']' || m.[i] = '}' then
      go (i + 1) (depth - 1)
    else if m.[i] = ';' && depth = 0 then true
    else go (i + 1) depth
  in
  go 0 0

(* The [json!] literal shape: [object] for a
   [{..}] body, [array] for [[..]], [other]
   otherwise (and for non-[json!] kinds). *)
let json_value_kind occurrence =
  if macro_kind occurrence <> "json" then "other"
  else
    let body = trim (masked_argument_text occurrence) in
    if starts_with body "{" then "object"
    else if starts_with body "[" then "array"
    else "other"

let remove_spaces s =
  let buf = Buffer.create (String.length s) in
  String.iter
    (fun c ->
      if c <> ' ' && c <> '\n' && c <> '\t' then Buffer.add_char buf c)
    s;
  Buffer.contents buf

(* A nested macro invocation inside the literal
   body: an identifier immediately followed by [!]
   and a delimiter, so [!=] never counts. *)
let has_nested_macro occurrence =
  let m = masked_argument_text occurrence in
  let n = String.length m in
  let rec delimiter_at j =
    j < n
    && (m.[j] = '(' || m.[j] = '[' || m.[j] = '{'
        || (m.[j] = ' ' && delimiter_at (j + 1)))
  in
  let rec go i =
    i + 2 < n
    && ((is_ident_char m.[i] && m.[i + 1] = '!' && delimiter_at (i + 2))
        || go (i + 1))
  in
  go 0

(* An [.await] suspension inside the initializer. *)
let has_await occurrence =
  contains (remove_spaces (masked_initializer occurrence)) ".await"

(* A [?] try operator inside the initializer: its
   propagation can divert before the binding. *)
let has_question_mark occurrence =
  contains (masked_initializer occurrence) "?"

let has_clone occurrence =
  contains (remove_spaces (masked_initializer occurrence)) ".clone("

let count_where pred occurrences =
  List.length (List.filter pred occurrences)

let count_pattern_kind name occurrences =
  count_where (fun o -> o.pattern_kind = name) occurrences

let count_macro_kind name occurrences =
  count_where (fun o -> o.macro_kind = name) occurrences

let count_context name occurrences =
  count_where (fun o -> o.context = name) occurrences

let count_terminator name occurrences =
  count_where (fun o -> o.terminator = name) occurrences

let count_postfix_kind name occurrences =
  count_where (fun o -> postfix_kind o = name) occurrences

let count_test_source occurrences =
  count_where is_test_source occurrences

let count_single_line occurrences =
  count_where is_single_line occurrences

let count_mutable occurrences = count_where is_mutable occurrences
let count_repeat_vec occurrences = count_where is_repeat_vec occurrences

let count_json_value_kind name occurrences =
  count_where (fun o -> json_value_kind o = name) occurrences

let count_with_nested_macro occurrences =
  count_where has_nested_macro occurrences

let count_with_await occurrences = count_where has_await occurrences

let count_with_question_mark occurrences =
  count_where has_question_mark occurrences

let count_with_clone occurrences = count_where has_clone occurrences

(* Every registry [macro_kind] agrees with the
   head derived from the bodied text. *)
let count_macro_kind_agree occurrences =
  count_where (fun o -> macro_kind o = o.macro_kind) occurrences

let find ~source ~line occurrences =
  List.find_opt
    (fun o -> o.source = source && o.line = line)
    occurrences
