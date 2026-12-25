(* Completeness deepening round 43 (2026-12-25, tools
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
   conditional/block bindings 514 round 42, 57,447
   remaining); this round bodies the next coherent
   family, the remaining type-ascribed let bindings
   [let <pattern>: <type> = <initializer>;] -- the
   explicit-type partition of the [let] primary lens,
   where the annotation, not inference from the
   initializer alone, fixes the bound type and drives
   coercion, generic instantiation and deserialization
   target selection.  Masked census as in round 30
   (string/comment/char-literal masked for detection,
   original text kept for verbatim excerpts; 636
   files, hashless raw strings masked as raw strings
   as corrected in round 42), reproducing round 30's
   [matches!] 703, [while] 117, [loop] 101, [.await]
   6,995, [?] 5,795, [break] 135, [continue] 304,
   unsafe blocks 48 and [let] 21,822 exactly as
   census checks ([if] recounts 4,868, [match] 1,504
   and the macro total 13,406 over 70 distinct paths
   after the 3 [macro_rules!] definitions, each a
   few over the registered figure, so registered
   figures are kept for the lens arithmetic).  A
   type-ascribed let occurrence is a [let] statement
   (not an [if let] / [while let] / let-chain head)
   whose pattern carries a top-level [: <type>]
   ascription before the top-level [=]: 485 in all.
   28 of them were already bodied under their
   right-hand-side head in rounds 41-42 ([match]-
   headed 14, [if]-headed 12, block-headed 2) and no
   type-ascribed let-else binding exists, so this
   round bodies the remaining 457 and no occurrence
   is deducted twice; no deferred-initialization
   [let x: T;] form exists in the census either.
   Patterns: plain identifier 372, [mut] identifier
   83, tuple destructuring 1, slice destructuring 1.
   Ascribed types by head: named struct/enum 184,
   collection ([Vec]/[HashMap]/[Map] and kin) 103,
   JSON value ([Value]/[JsonObject]) 97,
   [Option]/[Result] 25, [dyn] trait object 16,
   reference 8, smart pointer 8, scalar/string/path
   8, array 7, tuple 1; 166 carry generic arguments,
   56 a qualified path, 41 an inference placeholder
   [_] the initializer must fill.  Test-file 268,
   production-file 189; 17 of 18 crates carry any:
   rmcp-client 160, core/tools 112, codex-mcp 40,
   shell-command 30, git-utils 25,
   exec-server-protocol 19, code-mode-runtime 18,
   tools 9, apply-patch 8, core/unified_exec 7,
   execpolicy 7, code-mode-protocol 5,
   code-mode-host 4, file-search 4, file-watcher 4,
   ext/goal 3, code-mode 2; file-system none.
   Contexts (what immediately precedes the binding):
   after [;] 251, block head after [{] 153, after
   [}] 33, after an attribute 19, file head 1.
   Terminators: plain [;] 367, the try operator
   [?;] 90.  Initializers: 102 open or contain a
   macro invocation ([json!]/[vec!]/[format!] and
   kin), 101 contain a [?] try operator, 73 end in
   a [.collect()] whose element/container type the
   ascription selects, 14 contain an [.await]
   suspension.  Bodies: 216 single-line, spans
   total 1,510 lines, longest 35.  Verbatim
   full-text presence in prior body text
   (OCaml-escaped, whitespace-normalised): 4 of 457
   already present inside earlier bodies and
   re-bodied here so the cluster denominator closes.

   Semantics, as Rust defines them.  [let <pattern>:
   <type> = <initializer>;] evaluates the
   initializer once -- including any [.await]
   suspension, [?] propagation or macro expansion
   inside it -- then checks and coerces its value
   against <type> before binding <pattern>: unsized
   coercions fire here ([&Vec<T>] to [&[T]], a
   concrete [Arc<T>] to [Arc<dyn Trait>]), generic
   parameters left as [_] or named only in the
   ascription are inferred from it (the container
   and element type of a [.collect()], the target
   type of a [serde_json::from_value] /
   [from_str]), and integer/float literals take the
   ascribed width.  The binding then has exactly
   <type> for the rest of the enclosing block,
   [mut] or not as written; unlike an inferred
   [let], later uses cannot re-infer it, and unlike
   an [as] cast the ascription never truncates or
   reinterprets -- a mismatch is a compile error.
   This module is the shared semantic core; the four
   sibling registry modules body all 457 occurrences
   semantic 1:1 (source, line, end_line,
   pattern_kind, type_kind, context, terminator,
   binding text verbatim with whitespace outside
   string literals collapsed and comments dropped,
   since collapsing would let a line comment
   swallow the following code).  [pattern] /
   [type_ascription] / [initializer_text] split the text
   at the top-level pattern colon and the top-level
   [=] after it (angle-bracket depth tracked so an
   associated-type binding inside [<..>] is not the
   initializer equals), [type_head] / [type_category]
   read the ascription head, [is_mutable] reads the
   pattern, [has_placeholder_type] finds a bare [_]
   type argument, [has_await] / [has_question_mark]
   / [has_macro] / [has_collect] scan the masked
   initializer; host effects stay with the caller
   via [run]'s check callback.  ococ overlap: OCaml
   spells this [let (x : t) = ..] and drives the
   same coercion/inference selection, but its
   annotation sits inside the pattern parentheses
   and it has no [dyn] trait-object or [_]
   placeholder surface in this position; registered
   only, no replacement. *)

type let_typed = {
  source : string;
  line : int;
  end_line : int;
  pattern_kind : string;
  type_kind : string;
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
let is_ident occurrence =
  occurrence.pattern_kind = "ident"
  || occurrence.pattern_kind = "ident-mut"
let is_tuple occurrence = occurrence.pattern_kind = "tuple"
let is_slice occurrence = occurrence.pattern_kind = "slice"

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

(* Split [let <pattern>: <type> = <initializer>;] at
   the top-level pattern colon and the top-level
   [=] after it, scanning the masked text so
   separators inside literals or nested brackets do
   not split.  Returns (colon, equals) positions. *)
let split occurrence =
  let m = mask occurrence.text in
  let n = String.length m in
  let rec find_colon i depth =
    if i >= n then None
    else if m.[i] = '(' || m.[i] = '[' || m.[i] = '{'
    then find_colon (i + 1) (depth + 1)
    else if m.[i] = ')' || m.[i] = ']' || m.[i] = '}'
    then find_colon (i + 1) (depth - 1)
    else if
      m.[i] = ':' && depth = 0
      && not (i + 1 < n && m.[i + 1] = ':')
      && not (i > 0 && m.[i - 1] = ':')
    then Some i
    else find_colon (i + 1) depth
  in
  let rec find_eq i depth angle =
    if i >= n then None
    else if m.[i] = '(' || m.[i] = '[' || m.[i] = '{'
    then find_eq (i + 1) (depth + 1) angle
    else if m.[i] = ')' || m.[i] = ']' || m.[i] = '}'
    then find_eq (i + 1) (depth - 1) angle
    else if m.[i] = '<' && depth = 0
    then find_eq (i + 1) depth (angle + 1)
    else if m.[i] = '>' && depth = 0 && angle > 0
    then find_eq (i + 1) depth (angle - 1)
    else if
      m.[i] = '=' && depth = 0 && angle = 0
      && not (i + 1 < n && (m.[i + 1] = '=' || m.[i + 1] = '>'))
    then Some i
    else find_eq (i + 1) depth angle
  in
  match find_colon 3 0 with
  | None -> (None, None)
  | Some colon -> (Some colon, find_eq (colon + 1) 0 0)

(* The pattern between [let] and the ascription
   colon. *)
let pattern occurrence =
  match split occurrence with
  | Some colon, _ ->
      trim (String.sub occurrence.text 3 (colon - 3))
  | None, _ -> ""

(* The ascribed type between the colon and [=]. *)
let type_ascription occurrence =
  match split occurrence with
  | Some colon, Some eq ->
      trim
        (String.sub occurrence.text (colon + 1) (eq - colon - 1))
  | _ -> ""

(* The initializer between [=] and the final [;]
   (a trailing [?] try operator stays, as written). *)
let initializer_text occurrence =
  match split occurrence with
  | _, Some eq ->
      let len = String.length occurrence.text in
      let stop =
        if len > eq + 1 && occurrence.text.[len - 1] = ';'
        then len - 1
        else len
      in
      trim (String.sub occurrence.text (eq + 1) (stop - eq - 1))
  | _ -> ""

(* The binding is declared [mut] ([let mut x: T]). *)
let is_mutable occurrence = starts_with (pattern occurrence) "mut "

(* Last segment of the ascription's leading path
   ([serde_json::Value] -> [Value]); empty when the
   type opens with [&] / [[] / [(]. *)
let type_head occurrence =
  let t = type_ascription occurrence in
  let n = String.length t in
  let is_path c =
    (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
    || (c >= '0' && c <= '9') || c = '_' || c = ':'
  in
  let rec take i =
    if i < n && is_path t.[i] then take (i + 1) else i
  in
  let path = String.sub t 0 (take 0) in
  let rec last_segment s =
    let len = String.length s in
    let rec find i =
      if i + 1 < len && s.[i] = ':' && s.[i + 1] = ':' then
        last_segment (String.sub s (i + 2) (len - i - 2))
      else if i + 1 < len then find (i + 1)
      else s
    in
    find 0
  in
  last_segment path

(* The ascription category, derived from the type
   head as the census classified it; the registry
   [type_kind] field carries the same value. *)
let type_category occurrence =
  let t = type_ascription occurrence in
  if starts_with t "&" then "reference"
  else if starts_with t "[" then "array"
  else if starts_with t "(" then "tuple"
  else if contains t "dyn " then "dyn-trait-object"
  else
    match type_head occurrence with
    | "Vec" | "HashMap" | "HashSet" | "BTreeMap" | "BTreeSet"
    | "Map" -> "collection"
    | "Option" | "Result" -> "option-result"
    | "Arc" | "Box" | "Rc" | "Mutex" | "RwLock" ->
        "smart-pointer"
    | "String" | "str" | "bool" | "usize" | "u8" | "u16"
    | "u32" | "u64" | "i32" | "i64" | "f64" | "char"
    | "PathBuf" | "Path" -> "scalar-string-path"
    | "Value" | "JsonObject" -> "json-value"
    | _ -> "named-struct-enum"

(* The ascription carries a bare [_] inference
   placeholder ([Vec<_>], [BTreeMap<_, _>]) that
   the initializer must fill; underscores inside
   identifiers ([serde_json]) do not count. *)
let has_placeholder_type occurrence =
  let t = type_ascription occurrence in
  let n = String.length t in
  let is_ident c =
    (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
    || (c >= '0' && c <= '9') || c = '_'
  in
  let rec go i =
    i < n
    && ((t.[i] = '_'
         && (i = 0 || not (is_ident t.[i - 1]))
         && (i + 1 >= n || not (is_ident t.[i + 1])))
        || go (i + 1))
  in
  go 0

let is_generic_type occurrence =
  contains (type_ascription occurrence) "<"

let is_qualified_type occurrence =
  contains (type_ascription occurrence) "::"

let remove_spaces s =
  let buf = Buffer.create (String.length s) in
  String.iter
    (fun c ->
      if c <> ' ' && c <> '\n' && c <> '\t' then Buffer.add_char buf c)
    s;
  Buffer.contents buf

(* An [.await] suspension inside the initializer,
   evaluated before the binding commits. *)
let has_await occurrence =
  contains (remove_spaces (mask (initializer_text occurrence))) ".await"

(* A [?] try operator inside the initializer: its
   propagation can divert before the binding. *)
let has_question_mark occurrence =
  contains (mask (initializer_text occurrence)) "?"

(* A macro invocation inside the initializer
   ([json!{..}], [vec![..]], [format!(..)]): an
   identifier immediately followed by [!] and a
   delimiter, so [!=] never counts. *)
let has_macro occurrence =
  let m = mask (initializer_text occurrence) in
  let n = String.length m in
  let is_ident c =
    (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
    || (c >= '0' && c <= '9') || c = '_'
  in
  let rec go i =
    i + 2 < n
    && ((is_ident m.[i] && m.[i + 1] = '!'
         && (m.[i + 2] = '(' || m.[i + 2] = '[' || m.[i + 2] = '{'))
        || go (i + 1))
  in
  go 0

(* A [.collect()] inside the initializer, whose
   container/element type the ascription selects. *)
let has_collect occurrence =
  contains (remove_spaces (mask (initializer_text occurrence))) ".collect"

let count_where pred occurrences =
  List.length (List.filter pred occurrences)

let count_pattern_kind name occurrences =
  count_where (fun o -> o.pattern_kind = name) occurrences

let count_type_kind name occurrences =
  count_where (fun o -> o.type_kind = name) occurrences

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

let count_with_macro occurrences = count_where has_macro occurrences

let count_with_collect occurrences =
  count_where has_collect occurrences

let count_placeholder_type occurrences =
  count_where has_placeholder_type occurrences

let count_generic_type occurrences =
  count_where is_generic_type occurrences

let count_qualified_type occurrences =
  count_where is_qualified_type occurrences

(* Every registry [type_kind] agrees with the
   category derived from the bodied text. *)
let count_type_kind_agree occurrences =
  count_where
    (fun o -> type_category o = o.type_kind)
    occurrences

let find ~source ~line occurrences =
  List.find_opt
    (fun o -> o.source = source && o.line = line)
    occurrences
