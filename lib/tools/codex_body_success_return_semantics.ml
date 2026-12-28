(* Completeness deepening round 36 (2026-12-25, tools
   line): body-level surface opened in round 30
   (primary-lens total 64,250; predicate macros 769
   bodied round 30, anyhow error macros 391 round 31,
   panic macros 509 round 32, runtime macros 553 round
   33, loop-transfer keywords 439 round 34, [async
   move] blocks 417 round 35, 61,172 remaining).  This
   round bodies the next coherent family, the
   success-constructor early returns [return Ok(..)]
   and [return Some(..)] -- the success/present half
   of the abrupt-transfer [return] lens (2,197), the
   [return Err(..)] (619), [return None] (277), bare
   [return;] (245) and plain-value returns staying
   their own remainder: 463 occurrences (Ok 372, Some
   91).  Masked census as in round 30 (string/comment/
   char-literal masked for detection, original text
   kept for verbatim excerpts; 636 files), reproducing
   round 30's [matches!] 703, the 70 distinct macro
   paths, the async-block total 719, [while] 117,
   [loop] 101, unsafe blocks 48, [return] 2,197,
   [.await] 6,995 and [?] 5,795 exactly as census
   checks.  Test-file 51 (all [Ok]; every [Some] is
   production), production-file 412; all 18 crates
   carry any: rmcp-client 151, codex-mcp 70,
   core/tools 48, shell-command 41, apply-patch 29,
   code-mode-runtime 24, ext/goal 24, code-mode 21,
   git-utils 17, code-mode-host 9, core/unified_exec
   8, execpolicy 6, file-watcher 4,
   code-mode-protocol 3, exec-server-protocol 3,
   file-search 3, file-system 1, tools 1.  Contexts
   (what immediately precedes the return): block head
   after [{] 306, after [;] 94, match/select arm after
   [=>] 41, after [}] 22.  Terminators: [;] 422,
   match-arm [,] 41; no return is terminated by the
   enclosing [}] -- every one is an explicit statement
   or arm.  Payload forms (the constructor argument):
   plain identifier 150, unit [()] 139, call/method
   expression 62, constructor call 59, struct literal
   28, path/field 21, string literal 2, other 2
   ([Some(124)], a deref payload); 2 carry a
   turbofish ([Ok::<_, anyhow::Error>(())],
   [Ok::<_, async_channel::RecvError>(item)], both
   test-file).  Bodies: 406 single-line, 4 contain a
   [?] try operator, 4 an [.await], 6 a [format!], 8
   a [json!] and 6 a closure bar.  Verbatim full-text
   presence in prior body text: 222 of 463 already
   present inside earlier bodies (mostly the short
   [return Ok(())]/[return Ok(x)] forms) and re-bodied
   here so the cluster denominator closes.

   Semantics, as Rust defines them.  [return Ok(e)] /
   [return Some(e)] evaluates [e] first -- including
   any [?] or [.await] inside it, which can still
   divert -- wraps it in the [Result::Ok] /
   [Option::Some] variant (the turbofish form pinning
   the otherwise-inferred error type), then exits the
   enclosing function immediately: locals drop in
   reverse declaration order, no further statement or
   arm runs, and the caller observes the success /
   present value, so these are the points where a
   function commits to its happy path early (guard
   clauses, cache hits, already-satisfied checks)
   rather than falling through to the tail expression.
   This module is the shared semantic core; the three
   sibling registry modules body all 463 occurrences
   semantic 1:1 (source, line, end_line, kind,
   context, terminator, return text verbatim with
   whitespace outside string literals collapsed).
   [payload] strips the [return Ok(] / [return Some(]
   wrapper (turbofish included), [payload_form]
   classifies the argument, [is_unit_payload] /
   [has_turbofish] / [has_question_mark] / [has_await]
   scan the masked text; host effects stay with the
   caller via [run]'s check callback.  ococ overlap:
   ococ is OCaml with no Rust [Result]/[Option]
   constructor-return surface (its results are
   [Ok]/[Error] variants returned as tail expressions);
   registered only, no replacement. *)

type success_return = {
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
let is_ok occurrence = occurrence.kind = "Ok"
let is_some occurrence = occurrence.kind = "Some"
let is_arm occurrence = occurrence.context = "arm"

let has_turbofish occurrence = contains occurrence.text "::<"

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

(* The constructor argument: text between the outer
   parentheses, skipping a turbofish [::<..>] (angle
   brackets balanced) when present. *)
let payload occurrence =
  let s = occurrence.text in
  let n = String.length s in
  let rec find_paren i =
    if i >= n then None
    else if
      i + 2 < n && s.[i] = ':' && s.[i + 1] = ':' && s.[i + 2] = '<'
    then begin
      let rec angles j depth =
        if j >= n then j
        else if s.[j] = '<' then angles (j + 1) (depth + 1)
        else if s.[j] = '>' then
          if depth = 1 then j + 1 else angles (j + 1) (depth - 1)
        else angles (j + 1) depth
      in
      find_paren (angles (i + 2) 0)
    end
    else if s.[i] = '(' then Some i
    else find_paren (i + 1)
  in
  match find_paren 0 with
  | Some i when n > i + 1 && s.[n - 1] = ')' ->
      trim (String.sub s (i + 1) (n - i - 2))
  | _ -> ""

let is_unit_payload occurrence = payload occurrence = "()"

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

(* A path/field chain: [foo], [Foo::Bar], [self.field],
   [a.b.c] -- identifier, [::] and [.] segments only. *)
let is_path s =
  let n = String.length s in
  n > 0
  && (not (s.[0] >= '0' && s.[0] <= '9'))
  && (let rec go i =
        i >= n
        || ((is_ident_char s.[i] || s.[i] = ':' || s.[i] = '.')
            && go (i + 1))
      in
      go 0)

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

(* Payload classification, as the census counted it:
   unit, identifier, path/field, string literal,
   struct literal, constructor call, other call/method
   expression, or other. *)
let payload_form occurrence =
  let p = payload occurrence in
  if p = "()" then "unit"
  else if is_ident p then "ident"
  else if is_path p then "path"
  else if String.length p > 0 && p.[0] = '"' then "string"
  else if ctor_head_suffix p = Some '{' then "struct"
  else if ctor_head_suffix p = Some '(' then "ctor"
  else if contains p "(" then "call"
  else "other"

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

let count_unit_payload occurrences =
  count_where is_unit_payload occurrences

let count_turbofish occurrences =
  count_where has_turbofish occurrences

let count_with_question_mark occurrences =
  count_where has_question_mark occurrences

let count_with_await occurrences = count_where has_await occurrences

let find ~source ~line occurrences =
  List.find_opt
    (fun o -> o.source = source && o.line = line)
    occurrences
