(* Completeness deepening round 45 (2026-12-25, tools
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
   discard-pattern let bindings 453 round 44, 56,537
   remaining); this round bodies the next coherent
   family, the remaining struct-literal let bindings
   [let <name> = <Path> { <fields> };] -- the
   initializer-head partition of the [let] primary
   lens where the bound value is constructed field by
   field in place, so the statement fixes the whole
   record/variant shape at the binding site -- 534
   occurrences.  Masked census as in round 30
   (string/comment/char-literal masked for detection,
   original text kept for verbatim excerpts; 636
   files, hashless raw strings masked as raw strings
   as corrected in round 42), reproducing round 30's
   [matches!] 703, [while] 117, [loop] 101, [.await]
   6,995, [?] 5,795, [break] 135, [continue] 304,
   unsafe blocks 48 and [let] 21,822 exactly as census
   checks ([if] recounts 4,868, [match] 1,504 and the
   macro total 13,406 over 70 distinct paths after the
   3 [macro_rules!] definitions, each a few over the
   registered figure, so registered figures are kept
   for the lens arithmetic).  A struct-literal let
   occurrence is a [let] statement (not an [if let] /
   [while let] / let-chain head) whose initializer
   head is a struct or struct-variant literal path
   [<Path> { .. }] (one turbofish [Buffer::<8> { .. }]),
   keyword heads ([loop]/[async]/[unsafe] blocks)
   excluded: 537 in all, of which 3 were already
   bodied under their pattern in rounds 43-44 (the
   type-ascribed [let mut output: Buffer = Buffer
   { .. }] and the discard guards
   [let _pending_request = ElicitationRequestGuard
   { .. }] / [let _lease = CredentialLease { .. }]);
   this round bodies the remaining 534 and no
   occurrence is deducted twice.  Patterns: plain
   identifier 493, [mut] identifier 41; no
   destructuring, discard, type-ascribed or let-else
   form remains in the family.  Heads: plain path
   396, qualified path 128, [Self] 9, turbofish 1,
   over 244 distinct paths (ToolPayload::Function 20,
   ToolCall 16, ToolCallSource::CodeMode 14,
   ResponsesApiTool 14, ExecCommandToolOutput 11,
   ToolInvocation 11, StoredOAuthTokens 11,
   ToolDefinition 10, Self 9, HostApprovalKey 9,
   ApplyGitRequest 9).  Fields: 2,401 top-level
   entries (named-value 2,098, shorthand 239, spread
   [..] 64; 120 bindings use shorthand, 64 use a
   spread, 49 are single-field, the widest 20
   fields); 6 bindings chain a postfix call after
   the literal ([.to_response_item(..)],
   [.code_mode_result(..)], [.handle(..).await],
   [.deserialize(..)?],
   [.refresh_if_needed().await.expect_err(..)]).
   Initializers: 127 contain a macro invocation, 113
   a [.clone()], 19 a [?] try operator, 5 an [.await]
   suspension.  Test-file 315, production-file 219;
   17 of 18 crates carry any: core/tools 229,
   codex-mcp 60, rmcp-client 50, core/unified_exec
   33, tools 28, code-mode-runtime 24, code-mode 24,
   exec-server-protocol 20, code-mode-host 17,
   git-utils 15, code-mode-protocol 10, file-watcher
   7, apply-patch 6, file-search 5, ext/goal 4,
   execpolicy 1, shell-command 1; file-system none.
   Contexts (what immediately precedes the binding):
   after [;] 373, block head after [{] 145, after
   [}] 16.  Terminators: plain [;] 533, the try
   operator [?;] 1.  Bodies: 6 single-line, spans
   total 4,590 lines, longest 36.  Verbatim full-text
   presence in prior body text (OCaml-escaped,
   whitespace-normalised): 1 of 534 already present
   inside earlier bodies and re-bodied here so the
   cluster denominator closes.

   Semantics, as Rust defines them.  A struct
   literal evaluates its field expressions in written
   order, moves or copies each into the new value,
   and binds the whole; every field of the struct
   (or struct variant) must be supplied exactly once
   unless a [..] spread fills the rest from another
   value of the same type ([..Default::default()],
   [..tokens.clone()], [..approval_context()]),
   which moves the remaining fields out of the
   spread base -- a partial move when the base is
   not [Copy].  A shorthand field [name] is
   [name: name], moving the in-scope binding of that
   name; a named field [name: <expr>] evaluates
   <expr> under the field's type, which is where
   coercions and [Into]/[Some(..)] wrapping are
   decided at the binding site.  [Self { .. }]
   constructs the enclosing impl's type without
   naming it, a qualified head
   ([ToolPayload::Function { arguments }]) selects
   the variant, and the turbofish head
   ([Buffer::<8> { .. }]) pins the const generic
   the fields alone would leave ambiguous.  The
   literal is not a block: in statement position it
   needs the binding (or parentheses) because a bare
   [<Path> { .. };] would parse the braces as a
   block, which is why this family sits under [let]
   and why the 6 postfix chains
   ([let value = BoundedValueSeed { .. }
   .deserialize(deserializer)?;]) bind the call's
   result, not the literal.  A [mut] binding makes
   the constructed value mutable as a whole; field
   mutability is not per-field.  This module is the
   shared semantic core; the five sibling registry
   modules body all 534 occurrences semantic 1:1
   (source, line, end_line, pattern_kind, head_kind,
   context, terminator, binding text verbatim with
   whitespace outside string literals collapsed and
   comments dropped, since collapsing would let a
   line comment swallow the following code):
   codex_core_handlers_body_let_struct_literal_
   semantics.ml (589 lines, core/tools handlers 72),
   codex_core_body_let_struct_literal_semantics.ml
   (1,461 lines, remaining core 190),
   codex_mcp_body_let_struct_literal_semantics.ml
   (473 lines, codex-mcp 60),
   codex_rmcp_client_body_let_struct_literal_
   semantics.ml (358 lines, rmcp-client 50),
   codex_tools_body_let_struct_literal_semantics.ml
   (1,149 lines, remaining crates 162).  [pattern] /
   [binding_name] / [initializer_text] split the text
   at the binding [=] on the masked text,
   [struct_path] / [struct_name] / [head_kind]
   (agreeing with every registry [head_kind]) read
   the literal head, [field_entries] splits the
   outer braces at top-level commas on the masked
   initializer and [field_names] / [field_count] /
   [shorthand_count] / [named_count] / [spread_count]
   / [has_spread] / [has_postfix_chain] classify
   them, [has_await] / [has_question_mark] /
   [has_macro] / [has_clone] scan the masked
   initializer; host effects stay with the caller
   via [run]'s check callback.  ococ overlap: OCaml
   record construction [{ field = value; .. }] has
   no struct-update spread (a functional update
   [{ base with field = value }] is the nearest
   form, and it copies rather than partially moves)
   and no struct-variant literal; registered only,
   no replacement. *)

type let_struct_literal = {
  source : string;
  line : int;
  end_line : int;
  pattern_kind : string;
  head_kind : string;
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
   the pattern is an identifier (optionally [mut]),
   so the first [=] that is not part of [==] / [=>]
   and does not follow [!] / [<] / [>] is it. *)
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

(* The initializer between [=] and the final [;]
   (a trailing [?] try operator stays, as written). *)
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
   as fields, macros or operators. *)
let masked_initializer occurrence =
  trim (mask (initializer_text occurrence))

(* The struct/variant path at the initializer head,
   without any turbofish arguments:
   [ToolPayload::Function], [Self], [Buffer] for
   [Buffer::<8> { .. }]. *)
let struct_path occurrence =
  let t = masked_initializer occurrence in
  let n = String.length t in
  let rec take i =
    if i < n && (is_ident_char t.[i] || t.[i] = ':') then take (i + 1)
    else i
  in
  let j = take 0 in
  let raw = String.sub t 0 j in
  (* A trailing [::] belongs to the turbofish. *)
  let m = String.length raw in
  if m >= 2 && String.sub raw (m - 2) 2 = "::" then
    String.sub raw 0 (m - 2)
  else raw

(* The last path segment: the struct or variant
   name itself. *)
let struct_name occurrence =
  let p = struct_path occurrence in
  let n = String.length p in
  let rec find i =
    if i + 1 >= n then None
    else if p.[i] = ':' && p.[i + 1] = ':' then
      match find (i + 2) with
      | Some _ as hit -> hit
      | None -> Some (i + 2)
    else find (i + 1)
  in
  match find 0 with
  | Some i -> String.sub p i (n - i)
  | None -> p

let is_qualified occurrence = contains (struct_path occurrence) "::"
let is_self_head occurrence = struct_path occurrence = "Self"

(* A turbofish generic/const argument pins the type
   at the head: [Buffer::<8> { .. }]. *)
let has_turbofish occurrence =
  let t = masked_initializer occurrence in
  let p = struct_path occurrence in
  starts_with t (p ^ "::<")

(* The head form, derived from the masked
   initializer as the census classified it; the
   registry [head_kind] field carries the same
   value. *)
let head_kind occurrence =
  if has_turbofish occurrence then "turbofish"
  else if is_self_head occurrence then "self"
  else if is_qualified occurrence then "qualified"
  else "plain"

(* The outer-brace span of the literal in the masked
   initializer: [(open, close)] positions of the
   field braces, skipping a turbofish argument list
   first.  [None] if the head is malformed. *)
let outer_braces occurrence =
  let t = masked_initializer occurrence in
  let n = String.length t in
  let start =
    if has_turbofish occurrence then begin
      let rec angle i depth =
        if i >= n then n
        else if t.[i] = '<' then angle (i + 1) (depth + 1)
        else if t.[i] = '>' then
          if depth = 1 then i + 1 else angle (i + 1) (depth - 1)
        else angle (i + 1) depth
      in
      angle (String.length (struct_path occurrence) + 2) 0
    end
    else String.length (struct_path occurrence)
  in
  let rec find_open i =
    if i >= n then None
    else if t.[i] = '{' then Some i
    else find_open (i + 1)
  in
  match find_open start with
  | None -> None
  | Some open_pos ->
      let rec find_close i depth =
        if i >= n then None
        else if t.[i] = '{' then find_close (i + 1) (depth + 1)
        else if t.[i] = '}' then
          if depth = 1 then Some i else find_close (i + 1) (depth - 1)
        else find_close (i + 1) depth
      in
      (match find_close open_pos 0 with
       | Some close_pos -> Some (open_pos, close_pos)
       | None -> None)

(* The top-level field entries inside the outer
   braces, split at commas that sit at brace depth
   one and outside any nested (), [] or {} -- the
   census split.  Entries are masked text, trimmed,
   empty trailing entries dropped. *)
let field_entries occurrence =
  let t = masked_initializer occurrence in
  match outer_braces occurrence with
  | None -> []
  | Some (open_pos, close_pos) ->
      let rec go i depth start acc =
        if i >= close_pos then
          let entry = trim (String.sub t start (close_pos - start)) in
          List.rev (if entry = "" then acc else entry :: acc)
        else if t.[i] = '(' || t.[i] = '[' || t.[i] = '{' then
          go (i + 1) (depth + 1) start acc
        else if t.[i] = ')' || t.[i] = ']' || t.[i] = '}' then
          go (i + 1) (depth - 1) start acc
        else if t.[i] = ',' && depth = 0 then
          let entry = trim (String.sub t start (i - start)) in
          go (i + 1) depth (i + 1)
            (if entry = "" then acc else entry :: acc)
        else go (i + 1) depth start acc
      in
      go (open_pos + 1) 0 (open_pos + 1) []

(* Strip leading field attributes ([#[cfg(unix)]]
   and friends) from a field entry. *)
let strip_attributes entry =
  let rec go s =
    let s = trim s in
    if starts_with s "#[" then begin
      let n = String.length s in
      let rec find i depth =
        if i >= n then n
        else if s.[i] = '[' then find (i + 1) (depth + 1)
        else if s.[i] = ']' then
          if depth = 1 then i + 1 else find (i + 1) (depth - 1)
        else find (i + 1) depth
      in
      let j = find 1 0 in
      go (String.sub s j (n - j))
    end
    else s
  in
  go entry

(* One field entry's kind: [spread] for [..base],
   [named] for [name: <expr>], [shorthand] for a
   bare [name] (which is [name: name]). *)
let field_kind entry =
  let e = strip_attributes entry in
  if starts_with e ".." then "spread"
  else begin
    let n = String.length e in
    let start = if starts_with e "r#" then 2 else 0 in
    let rec take i =
      if i < n && is_ident_char e.[i] then take (i + 1) else i
    in
    let j = take start in
    if j = start then "other"
    else begin
      let rec skip i =
        if i < n && e.[i] = ' ' then skip (i + 1) else i
      in
      let k = skip j in
      if k >= n then "shorthand"
      else if e.[k] = ':' && not (k + 1 < n && e.[k + 1] = ':') then
        "named"
      else "other"
    end
  end

(* The field name of a named/shorthand entry, as
   written ([r#set] keeps its raw prefix); [None]
   for a spread. *)
let field_name entry =
  let e = strip_attributes entry in
  if starts_with e ".." then None
  else begin
    let n = String.length e in
    let rec take i =
      if i < n && (is_ident_char e.[i] || e.[i] = '#') then
        take (i + 1)
      else i
    in
    let j = take 0 in
    if j = 0 then None else Some (String.sub e 0 j)
  end

let field_names occurrence =
  List.filter_map field_name (field_entries occurrence)

let field_count occurrence = List.length (field_entries occurrence)

let count_field_kind kind occurrence =
  List.length
    (List.filter (fun e -> field_kind e = kind) (field_entries occurrence))

let named_count occurrence = count_field_kind "named" occurrence
let shorthand_count occurrence = count_field_kind "shorthand" occurrence
let spread_count occurrence = count_field_kind "spread" occurrence
let has_spread occurrence = spread_count occurrence > 0
let has_shorthand occurrence = shorthand_count occurrence > 0

(* A postfix chain after the literal binds the
   call's result, not the literal itself:
   [BoundedValueSeed { .. }.deserialize(..)?]. *)
let has_postfix_chain occurrence =
  let t = masked_initializer occurrence in
  match outer_braces occurrence with
  | None -> false
  | Some (_, close_pos) ->
      trim (String.sub t (close_pos + 1)
              (String.length t - close_pos - 1))
      <> ""

let remove_spaces s =
  let buf = Buffer.create (String.length s) in
  String.iter
    (fun c ->
      if c <> ' ' && c <> '\n' && c <> '\t' then Buffer.add_char buf c)
    s;
  Buffer.contents buf

(* An [.await] suspension inside the initializer,
   evaluated while the fields are built. *)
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

let count_head_kind name occurrences =
  count_where (fun o -> o.head_kind = name) occurrences

let count_context name occurrences =
  count_where (fun o -> o.context = name) occurrences

let count_terminator name occurrences =
  count_where (fun o -> o.terminator = name) occurrences

let count_test_source occurrences =
  count_where is_test_source occurrences

let count_single_line occurrences =
  count_where is_single_line occurrences

let count_mutable occurrences = count_where is_mutable occurrences

let count_with_spread occurrences =
  count_where has_spread occurrences

let count_with_shorthand occurrences =
  count_where has_shorthand occurrences

let count_with_postfix_chain occurrences =
  count_where has_postfix_chain occurrences

let count_total_fields occurrences =
  List.fold_left (fun acc o -> acc + field_count o) 0 occurrences

let count_total_named occurrences =
  List.fold_left (fun acc o -> acc + named_count o) 0 occurrences

let count_total_shorthand occurrences =
  List.fold_left (fun acc o -> acc + shorthand_count o) 0 occurrences

let count_total_spread occurrences =
  List.fold_left (fun acc o -> acc + spread_count o) 0 occurrences

let count_with_await occurrences = count_where has_await occurrences

let count_with_question_mark occurrences =
  count_where has_question_mark occurrences

let count_with_macro occurrences = count_where has_macro occurrences

let count_with_clone occurrences = count_where has_clone occurrences

(* Every registry [head_kind] agrees with the head
   form derived from the bodied text. *)
let count_head_kind_agree occurrences =
  count_where (fun o -> head_kind o = o.head_kind) occurrences

let find ~source ~line occurrences =
  List.find_opt
    (fun o -> o.source = source && o.line = line)
    occurrences
