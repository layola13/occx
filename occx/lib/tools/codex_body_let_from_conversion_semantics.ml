(* Completeness deepening round 47 (2026-12-25, tools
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
   struct-literal let bindings 534 round 45,
   Arc::new let bindings 547 round 46, 55,456
   remaining); this round bodies the next coherent
   family, the remaining conversion-constructor let
   bindings [let <pat> = <Path>::from..(<args>);] --
   the initializer-head partition of the [let] primary
   lens where the bound value is produced by a
   [from]-family associated constructor, so the
   binding site is where one representation is
   converted into the bound type -- 490 occurrences.
   Masked census as in round 30 (string/comment/
   char-literal masked for detection, original text
   kept for verbatim excerpts; 636 files, hashless
   raw strings masked as raw strings as corrected in
   round 42), reproducing round 30's [matches!] 703,
   [while] 117, [loop] 101, [.await] 6,995, [break]
   135, [continue] 304, unsafe blocks 48 and [if]
   4,867 exactly as census checks ([let] recounts
   21,815, [?] 5,797 and [match] 1,504, each a few
   off the registered figure, so registered figures
   are kept for the lens arithmetic).  A conversion-
   constructor let occurrence is a [let] statement
   (not an [if let] / [while let] / let-chain head)
   whose initializer head is [<Path>::from..(] with
   constructor name [from] or [from_<suffix>]: 674 in
   all, of which 184 were already bodied under their
   pattern in rounds 40-46 (chiefly the type-ascribed
   [let config: McpServerConfig =
   serde_json::from_value(..)] bindings of round 43);
   this round bodies the remaining 490 and no
   occurrence is deducted twice.  Patterns: plain
   identifier 415, [mut] identifier 71, tuple 3,
   struct-pattern 1; no discard, type-ascribed or
   let-else form remains in the family.  Constructor
   families: named domain [from_<suffix>] 166, plain
   [From::from] 161 (HashMap::from 62, BTreeMap::from
   45, PathBuf forms 8, OsString::from 8, usize::from
   4), path constructors 48 (PathUri::
   from_host_native_path 30, from_abs_path 9,
   from_absolute_path 7), [from_utf8] 40
   (String::from_utf8 36, std::str::from_utf8 4),
   duration units 34 (from_secs 20, from_millis 13,
   from_nanos 1), serde_json deserialisation 26
   (from_value 18, from_slice 4, from_str 4),
   [from_utf8_lossy] 15; 117 distinct heads over 95
   type paths.  Arguments (masked): array literal
   121 (the map-from-array entries), expression 105,
   bare path 82, reference 70, call 44, macro 25,
   numeric 19, string/byte literal 13, struct
   literal 10, parenthesised 1.  Postfix after the
   constructor call: none 325, method chain 57,
   [.expect(..)] 39, [?] 39, [.unwrap()] 25,
   [?]-then-chain 3, arithmetic 2.  Initializers: 54
   contain a macro invocation, 41 a [.clone()], 83 a
   [?] try operator, 14 an [.await] suspension.
   Binding names are led by [properties] 32, [cwd]
   25, [env] 18 and [original] 13.  Test-file 287,
   production-file 203; 17 of 18 crates carry any:
   core/tools 177, rmcp-client 72, codex-mcp 58,
   shell-command 49, apply-patch 30, tools 20,
   core/unified_exec 19, git-utils 16,
   exec-server-protocol 13, code-mode 11,
   code-mode-host 9, code-mode-protocol 4,
   code-mode-runtime 4, ext/goal 3, file-search 2,
   file-system 2, execpolicy 1; file-watcher none.
   Contexts (what immediately precedes the binding):
   after [;] 346, block head after [{] 109, after
   [}] 35.  Terminators: plain [;] 490.  Bodies: 272
   single-line, spans total 1,961 lines, longest 75
   (a HashMap::from server table).  Verbatim
   full-text presence in prior body text
   (OCaml-escaped, whitespace-normalised): 1 of 490
   already present inside earlier bodies and
   re-bodied here so the cluster denominator closes.

   Semantics, as Rust defines them.  A [::from..]
   associated constructor evaluates its arguments and
   builds the bound value by conversion rather than
   by naming its fields: plain [From::from] (161) is
   the infallible trait conversion, total by
   contract, so [HashMap::from([(k, v), ..])] and
   [BTreeMap::from([..])] (107 together) collect the
   array of pairs into the map at the binding site,
   duplicate keys keeping the last entry, and
   [PathBuf::from]/[OsString::from] take ownership of
   the string or path they wrap.  The fallible
   siblings return a [Result] the postfix must
   discharge: [String::from_utf8] (36) fails with the
   bytes handed back inside [FromUtf8Error] when the
   input is not UTF-8, which is why its bindings
   chain [.unwrap()] on tool output the producer
   already validated, while [from_utf8_lossy] (15)
   never fails, borrowing unchanged when the input
   is valid and substituting U+FFFD for each invalid
   sequence otherwise, with [.into_owned()] fixing
   the owned [String] the binding keeps.  Duration
   units (34) scale the integer argument into the
   [Duration] the timeout arithmetic then saturates
   or clamps.  serde_json [from_value]/[from_slice]/
   [from_str] (26) deserialise into the type the
   binding context fixes, failing on shape mismatch,
   so the postfix [.expect(..)] / [?] / [map_err]
   decides whether a malformed payload panics,
   propagates or is reworded.  Path constructors
   (48) validate absoluteness at conversion time
   ([PathUri::from_host_native_path] errors on a
   relative path, hence the test-helper [.expect(
   "absolute test path")]).  Named domain
   constructors (166: [ToolRouter::from_registry],
   [EffectiveMcpServer::from_host_config],
   [ResolvedModelMessages::from_model], ..) assemble
   the bound aggregate from its parts, the one
   place that assembly order and defaults are fixed.
   A [mut] binding (71, mostly the map tables) makes
   the converted value itself extendable after
   construction; the tuple (3) and struct-pattern
   (1) bindings destructure the converted value at
   the same site.  This module is the shared
   semantic core; the four sibling registry modules
   body all 490 occurrences semantic 1:1 (source,
   line, end_line, pattern_kind, ctor_kind, context,
   terminator, binding text verbatim with whitespace
   outside string literals collapsed and comments
   dropped, since collapsing would let a line
   comment swallow the following code):
   codex_core_body_let_from_conversion_semantics.ml
   (core 196), codex_mcp_body_let_from_conversion_
   semantics.ml (codex-mcp 58),
   codex_rmcp_client_body_let_from_conversion_
   semantics.ml (rmcp-client 72),
   codex_tools_body_let_from_conversion_semantics.ml
   (remaining crates 164).  [pattern] /
   [binding_name] / [initializer_text] split the text
   at the binding [=] on the masked text,
   [head_path] / [ctor_name] read the [<Path>::
   from..] head and [ctor_kind] (agreeing with every
   registry [ctor_kind]) classifies the conversion
   family, [argument_text] / [argument_kind] read
   the masked constructor argument, [postfix_text] /
   [postfix_kind] read what discharges or extends
   the converted value, [has_await] /
   [has_question_mark] / [has_macro] / [has_clone]
   scan the masked initializer; host effects stay
   with the caller via [run]'s check callback.  ococ
   overlap: OCaml conversions are plain functions
   with no [From] trait, [from_utf8] error type or
   [::from..] constructor convention to transcribe;
   registered only, no replacement. *)

type let_from_conversion = {
  source : string;
  line : int;
  end_line : int;
  pattern_kind : string;
  ctor_kind : string;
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


(* The [<Path>::from..] head of the masked
   initializer: [head_path] is the type path before
   the final [::], [ctor_name] the [from] /
   [from_<suffix>] constructor.  The head is the
   leading identifier/qualified path up to the
   constructor call's [(]. *)
let head_segments occurrence =
  let t = masked_initializer occurrence in
  let n = String.length t in
  let rec take i =
    if i < n && (is_ident_char t.[i] || t.[i] = ':') then take (i + 1)
    else i
  in
  let head = String.sub t 0 (take 0) in
  match String.rindex_opt head ':' with
  | Some i when i > 0 && head.[i - 1] = ':' ->
      ( String.sub head 0 (i - 1),
        String.sub head (i + 1) (String.length head - i - 1) )
  | _ -> (head, "")

let head_path occurrence = fst (head_segments occurrence)
let ctor_name occurrence = snd (head_segments occurrence)

(* The conversion family of the head, derived as the
   census classified it; the registry [ctor_kind]
   field carries the same value. *)
let ctor_kind occurrence =
  let head = head_path occurrence and ctor = ctor_name occurrence in
  if ctor = "from" then "plain-from"
  else if ctor = "from_utf8" then "utf8"
  else if ctor = "from_utf8_lossy" then "utf8-lossy"
  else if
    ctor = "from_secs" || ctor = "from_millis" || ctor = "from_nanos"
  then "duration-unit"
  else if head = "serde_json" || starts_with head "serde_json::"
  then "json-deserialize"
  else if
    List.mem ctor
      [ "from_host_native_path"; "from_abs_path";
        "from_absolute_path"; "from_absolute_path_checked";
        "from_path_uri" ]
  then "path"
  else "named-from"

(* The masked argument of the constructor call: the
   text between its parentheses, trimmed.  The
   matching close is found by depth on the masked
   initializer, so nested calls, arrays and struct
   literals stay inside.  A string/byte literal
   argument masks to empty. *)
let argument_text occurrence =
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

(* Whatever follows the constructor call in the
   initializer: empty, a discharge such as
   [.expect(..)] / [?], or a further chain. *)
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

let postfix_kind occurrence =
  let p = postfix_text occurrence in
  if p = "" then "none"
  else if p = "?" then "question"
  else if starts_with p "?" then "question-chain"
  else if starts_with p ".expect(" then "expect"
  else if starts_with p ".unwrap(" then "unwrap"
  else if starts_with p "." then "method-chain"
  else if starts_with p "+" then "arithmetic"
  else "other"

let has_postfix occurrence = postfix_text occurrence <> ""

(* The shape of the masked constructor argument, as
   the census classified it; an empty masked
   argument is a string/byte literal, blanked by the
   mask. *)
let argument_kind occurrence =
  let a = argument_text occurrence in
  let n = String.length a in
  let rec take_path i =
    if i < n && (is_ident_char a.[i] || a.[i] = ':') then take_path (i + 1)
    else i
  in
  let path_end = take_path 0 in
  let rest = trim (String.sub a path_end (n - path_end)) in
  let bare_path =
    n > 0
    && (let rec go i =
          i >= n
          || ((is_ident_char a.[i] || a.[i] = ':' || a.[i] = '.')
              && go (i + 1))
        in
        go 0)
  in
  if a = "" then "literal"
  else if starts_with a "[" then "array-literal"
  else if starts_with a "&" then "reference"
  else if
    (a.[0] >= '0' && a.[0] <= '9')
    || (a.[0] = '-' && n > 1 && a.[1] >= '0' && a.[1] <= '9')
  then "numeric"
  else if path_end > 0 && starts_with rest "!" then "macro"
  else if path_end > 0 && starts_with rest "{" then "struct-literal"
  else if path_end > 0 && starts_with rest "(" then "call"
  else if bare_path then "bare-path"
  else if starts_with a "(" then "paren"
  else "expression"

let remove_spaces s =
  let buf = Buffer.create (String.length s) in
  String.iter
    (fun c ->
      if c <> ' ' && c <> '\n' && c <> '\t' then Buffer.add_char buf c)
    s;
  Buffer.contents buf

(* An [.await] suspension inside the initializer:
   the conversion argument or its discharge suspends
   before the binding. *)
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

let count_where pred occurrences =
  List.length (List.filter pred occurrences)

let count_pattern_kind name occurrences =
  count_where (fun o -> o.pattern_kind = name) occurrences

let count_ctor_kind name occurrences =
  count_where (fun o -> o.ctor_kind = name) occurrences

let count_context name occurrences =
  count_where (fun o -> o.context = name) occurrences

let count_terminator name occurrences =
  count_where (fun o -> o.terminator = name) occurrences

let count_postfix_kind name occurrences =
  count_where (fun o -> postfix_kind o = name) occurrences

let count_argument_kind name occurrences =
  count_where (fun o -> argument_kind o = name) occurrences

let count_test_source occurrences =
  count_where is_test_source occurrences

let count_single_line occurrences =
  count_where is_single_line occurrences

let count_mutable occurrences = count_where is_mutable occurrences

let count_with_postfix occurrences =
  count_where has_postfix occurrences

let count_with_await occurrences = count_where has_await occurrences

let count_with_question_mark occurrences =
  count_where has_question_mark occurrences

let count_with_macro occurrences = count_where has_macro occurrences

let count_with_clone occurrences = count_where has_clone occurrences

(* Every registry [ctor_kind] agrees with the
   conversion family derived from the bodied text. *)
let count_ctor_kind_agree occurrences =
  count_where (fun o -> ctor_kind o = o.ctor_kind) occurrences

let find ~source ~line occurrences =
  List.find_opt
    (fun o -> o.source = source && o.line = line)
    occurrences
