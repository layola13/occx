(* Completeness deepening round 39 (2026-12-25, tools
   line): body-level surface opened in round 30
   (primary-lens total 64,250; predicate macros 769
   bodied round 30, anyhow error macros 391 round 31,
   panic macros 509 round 32, runtime macros 553 round
   33, loop-transfer keywords 439 round 34, [async
   move] blocks 417 round 35, success-constructor
   returns 463 round 36, empty returns 541 round 37,
   error-constructor returns 619 round 38, 59,549
   remaining); this round bodies the next coherent
   family, the plain-value early returns
   [return <expr>] -- the last partition of the
   abrupt-transfer [return] lens, closing it to zero.
   Masked census as in round 30 (string/comment/
   char-literal masked for detection, original text
   kept for verbatim excerpts; 636 files), reproducing
   round 30's [matches!] 703, [while] 117, [loop] 101,
   [.await] 6,995, [?] 5,795 and rounds 36-38's
   [return Ok] 372 (370 plain + 2 turbofish) /
   [return Some(] 91 / [return None] 277 / bare
   [return] 264 / [return Err(..)] 619 sub-counts
   exactly as census checks; the recount finds 575
   plain-value returns, one more than the 574 the
   registered lens arithmetic carried (return total
   2,198 recounted vs 2,197 registered), and all 575
   are bodied here so the denominator closes by
   recount, not by the registered figure.  Test-file
   47, production-file 528; 17 of 18 crates carry any:
   rmcp-client 122, core/tools 111, shell-command 81,
   codex-mcp 76, code-mode-protocol 46,
   core/unified_exec 25, code-mode-runtime 23,
   git-utils 20, tools 18, apply-patch 12,
   code-mode-host 11, code-mode 8, file-watcher 8,
   file-search 6, ext/goal 3, file-system 3,
   execpolicy 2; exec-server-protocol none.  Contexts
   (what immediately precedes the return): block head
   after [{] 448, after [;] 65, match/select arm after
   [=>] 41, after [}] 21.  Terminators: [;] 532,
   match-arm [,] 41, enclosing [}] 2 (let-else guards
   in code-mode grpc_session/mod.rs:234 and codex-mcp
   tools.rs:86).  Payload forms: call/method
   expression 241, boolean literal 163 ([false] 116,
   [true] 47 -- the guard-decision half of this
   family), plain identifier 49, path/field 41, struct
   literal 22, tuple/parenthesised 21, macro
   invocation 18, control expression ([if]/[match]) 8,
   integer literal 6 (the apply-patch standalone exit
   codes), string literal 4, other 2 ([*decision],
   [remaining / 2]).  Bodies: 496 single-line, 3
   contain a [?] try operator, 38 contain an [.await]
   suspension inside the payload.  Verbatim full-text
   presence in prior body text: 154 of 575 already
   present inside earlier bodies and re-bodied here so
   the cluster denominator closes.

   Semantics, as Rust defines them.  [return <expr>]
   evaluates [<expr>] first -- including any [.await]
   suspension or [?] propagation inside it, either of
   which can still divert -- then exits the enclosing
   function immediately with that value: locals drop
   in reverse declaration order, no further statement
   or arm runs, and the caller observes the plain
   value (a boolean guard decision, an enum variant,
   a computed struct, an exit code) rather than a
   constructor-wrapped [Ok]/[Some]/[Err], an empty
   [None]/bare exit, or the tail expression.  This
   module is the shared semantic core; the three
   sibling registry modules body all 575 occurrences
   semantic 1:1 (source, line, end_line, kind,
   context, terminator, return text verbatim with
   whitespace outside string literals collapsed).
   [payload] strips the [return] keyword,
   [payload_form] classifies the expression,
   [caller_observes] is [value] throughout,
   [has_question_mark] / [has_await] scan the masked
   text; host effects stay with the caller via [run]'s
   check callback.  ococ overlap: ococ is OCaml with
   no Rust [return] keyword surface (its early exits
   are tail expressions and exceptions); registered
   only, no replacement. *)

type value_return = {
  source : string;
  line : int;
  end_line : int;
  kind : string;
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
let is_value occurrence = occurrence.kind = "value"
let caller_observes _occurrence = "value"
let is_arm occurrence = occurrence.context = "arm"

let trim s =
  let n = String.length s in
  let rec first i =
    if i < n && (s.[i] = ' ' || s.[i] = '\n') then first (i + 1)
    else i
  in
  let rec last i =
    if i >= 0 && (s.[i] = ' ' || s.[i] = '\n') then last (i - 1)
    else i
  in
  let a = first 0 and b = last (n - 1) in
  if b < a then "" else String.sub s a (b - a + 1)

(* Mask string/char literals and comments (blanked,
   newlines kept) so body scans count code only, as
   the census did. *)
let mask text =
  let n = String.length text in
  let out = Bytes.of_string text in
  let blank i = if Bytes.get out i <> '\n' then Bytes.set out i ' ' in
  let is_ident c =
    (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
    || (c >= '0' && c <= '9') || c = '_'
  in
  let rec go i =
    if i >= n then ()
    else if i + 1 < n && text.[i] = '/' && text.[i + 1] = '/' then begin
      let rec line j =
        if j < n && text.[j] <> '\n' then begin
          blank j;
          line (j + 1)
        end
        else j
      in
      go (line i)
    end
    else if i + 1 < n && text.[i] = '/' && text.[i + 1] = '*' then begin
      let rec block j depth =
        if j >= n then j
        else if depth = 0 then j
        else if j + 1 < n && text.[j] = '/' && text.[j + 1] = '*' then begin
          blank j;
          blank (j + 1);
          block (j + 2) (depth + 1)
        end
        else if j + 1 < n && text.[j] = '*' && text.[j + 1] = '/' then begin
          blank j;
          blank (j + 1);
          block (j + 2) (depth - 1)
        end
        else begin
          blank j;
          block (j + 1) depth
        end
      in
      blank i;
      blank (i + 1);
      go (block (i + 2) 1)
    end
    else if
      text.[i] = 'r'
      && i + 1 < n
      && (text.[i + 1] = '"' || text.[i + 1] = '#')
      && (i = 0 || not (is_ident text.[i - 1])
         || (text.[i - 1] = 'b'
            && (i < 2 || not (is_ident text.[i - 2]))))
    then begin
      (* Raw string r#"..."# (the [b] of br#.. is kept,
         harmless). *)
      let rec hashes j =
        if j < n && text.[j] = '#' then hashes (j + 1) else j
      in
      let h_end = hashes (i + 1) in
      if h_end < n && text.[h_end] = '"' then begin
        let hashes_count = h_end - (i + 1) in
        let rec find_close j =
          if j >= n then n
          else if text.[j] = '"' then begin
            let rec count_hashes k c =
              if k < n && text.[k] = '#' then count_hashes (k + 1) (c + 1)
              else c
            in
            if count_hashes (j + 1) 0 >= hashes_count then
              j + 1 + hashes_count
            else find_close (j + 1)
          end
          else find_close (j + 1)
        in
        let stop = find_close (h_end + 1) in
        for k = i to stop - 1 do
          blank k
        done;
        go stop
      end
      else go (i + 1)
    end
    else if text.[i] = '"' then begin
      let rec string j =
        if j >= n then j
        else if text.[j] = '\\' then string (j + 2)
        else if text.[j] = '"' then j + 1
        else string (j + 1)
      in
      let stop = string (i + 1) in
      for k = i to stop - 1 do
        blank k
      done;
      go stop
    end
    else if text.[i] = '\'' then begin
      (* Char literal vs lifetime: a literal closes
         after one (possibly escaped) character. *)
      let stop =
        if i + 2 < n && text.[i + 1] = '\\' then begin
          let rec escape j =
            if j >= n then None
            else if text.[j] = '\\' then escape (j + 2)
            else if text.[j] = '\'' then Some (j + 1)
            else if text.[j] = '\n' then None
            else escape (j + 1)
          in
          escape (i + 3)
        end
        else if i + 2 < n && text.[i + 2] = '\'' && text.[i + 1] <> '\n'
        then Some (i + 3)
        else None
      in
      match stop with
      | Some stop ->
          for k = i to stop - 1 do
            blank k
          done;
          go stop
      | None -> go (i + 1)
    end
    else go (i + 1)
  in
  go 0;
  Bytes.to_string out

(* The returned expression: the return text with the
   [return] keyword stripped. *)
let payload occurrence =
  let s = occurrence.text in
  if String.length s >= 6 && String.sub s 0 6 = "return" then
    trim (String.sub s 6 (String.length s - 6))
  else trim s

let is_ident_char c =
  (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
  || (c >= '0' && c <= '9') || c = '_'

let is_upper c = c >= 'A' && c <= 'Z'

let is_ident s =
  let n = String.length s in
  n > 0
  && (not (s.[0] >= '0' && s.[0] <= '9'))
  && (let rec go i = i >= n || (is_ident_char s.[i] && go (i + 1)) in
      go 0)

let is_int_literal s =
  let n = String.length s in
  n > 0 && s.[0] >= '0' && s.[0] <= '9'
  && (let rec go i =
        i >= n
        || ((s.[i] >= '0' && s.[i] <= '9') || s.[i] = '_')
           && go (i + 1)
      in
      go 0)

(* A path/field chain: [Foo::Bar], [self.field],
   [a.b.c] -- identifier, [::] and [.] segments only,
   with at least one separator. *)
let is_path_chars s =
  let n = String.length s in
  let rec go i =
    i >= n
    || ((is_ident_char s.[i] || s.[i] = ':' || s.[i] = '.')
        && go (i + 1))
  in
  n > 0 && go 0

let is_path s =
  String.length s > 0
  && (not (s.[0] >= '0' && s.[0] <= '9'))
  && is_path_chars s
  && (contains s ":" || contains s ".")

(* What immediately follows an uppercase path head:
   [Some '{'] for a struct literal, [Some '('] for a
   constructor call, [None] otherwise. *)
let ctor_head_suffix s =
  let n = String.length s in
  if n = 0 || not (is_upper s.[0]) then None
  else begin
    let rec scan i =
      if i < n && (is_ident_char s.[i] || s.[i] = ':') then
        scan (i + 1)
      else i
    in
    let rec skip_spaces i =
      if i < n && s.[i] = ' ' then skip_spaces (i + 1) else i
    in
    let j = skip_spaces (scan 0) in
    if j < n && (s.[j] = '{' || s.[j] = '(') then Some s.[j]
    else None
  end

(* A macro invocation head: a path immediately
   followed by [!] ([vec![..]], [json!{..}],
   [format!(..)]). *)
let is_macro_head s =
  let n = String.length s in
  let rec scan i =
    if i < n && (is_ident_char s.[i] || s.[i] = ':') then
      scan (i + 1)
    else i
  in
  let rec skip_spaces i =
    if i < n && s.[i] = ' ' then skip_spaces (i + 1) else i
  in
  n > 0
  && (not (s.[0] >= '0' && s.[0] <= '9'))
  && (let j = skip_spaces (scan 0) in
      j < n && s.[j] = '!' && (j + 1 >= n || s.[j + 1] <> '='))

let starts_with s prefix =
  let n = String.length s and m = String.length prefix in
  n >= m && String.sub s 0 m = prefix

(* Payload classification, as the census counted it:
   boolean, integer, identifier, path/field, string
   literal, tuple/parenthesised, control ([if]/
   [match]) expression, struct literal, macro
   invocation, other call/method expression, or
   other. *)
let payload_form occurrence =
  let p = payload occurrence in
  if p = "true" || p = "false" then "bool"
  else if is_int_literal p then "int"
  else if is_ident p then "ident"
  else if is_path_chars p && is_path p then "path"
  else if String.length p > 0 && p.[0] = '"' then "string"
  else if starts_with p "r\"" || starts_with p "r#\"" then "string"
  else if String.length p > 0 && p.[0] = '(' then "tuple"
  else if starts_with p "if " || starts_with p "match " then
    "control"
  else if ctor_head_suffix p = Some '{' then "struct"
  else if is_macro_head p then "macro"
  else if contains p "(" then "call"
  else "other"

let is_bool_payload occurrence = payload_form occurrence = "bool"

let bool_value occurrence =
  match payload occurrence with
  | "true" -> Some true
  | "false" -> Some false
  | _ -> None

(* A [?] in code position: the try operator inside the
   payload, evaluated before the return commits. *)
let has_question_mark occurrence =
  contains (mask occurrence.text) "?"

(* An [.await] suspension inside the payload. *)
let has_await occurrence = contains (mask occurrence.text) ".await"

let count_where pred occurrences =
  List.length (List.filter pred occurrences)

let count_kind name occurrences =
  count_where (fun o -> o.kind = name) occurrences

let count_context name occurrences =
  count_where (fun o -> o.context = name) occurrences

let count_terminator name occurrences =
  count_where (fun o -> o.terminator = name) occurrences

let count_payload_form name occurrences =
  count_where (fun o -> payload_form o = name) occurrences

let count_test_source occurrences =
  count_where is_test_source occurrences

let count_single_line occurrences =
  count_where is_single_line occurrences

let count_bool_payload occurrences =
  count_where is_bool_payload occurrences

let count_with_question_mark occurrences =
  count_where has_question_mark occurrences

let count_with_await occurrences = count_where has_await occurrences

let count_caller_observes name occurrences =
  count_where (fun o -> caller_observes o = name) occurrences

let find ~source ~line occurrences =
  List.find_opt
    (fun o -> o.source = source && o.line = line)
    occurrences
