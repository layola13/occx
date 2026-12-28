(* Completeness deepening round 41 (2026-12-25, tools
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
   round 40, 58,493 remaining); this round bodies the
   next coherent family, the let-match bindings
   [let <pattern> = match <scrutinee> { <arms> };] --
   the value-selection partition of the [let] primary
   lens, where the bound value is produced by
   exhaustively matching a scrutinee -- 532
   occurrences.  Masked census as in round 30
   (string/comment/char-literal masked for detection,
   original text kept for verbatim excerpts; 636
   files), reproducing round 30's [matches!] 703,
   [while] 117, [loop] 101, [.await] 6,995, [?] 5,795,
   [if] 4,867, [break] 135, [continue] 304, unsafe
   blocks 48, the [return] total 2,197 and the macro
   total 13,403 over 70 distinct paths exactly as
   census checks ([let] recounts 21,821, one under
   the registered 21,822, and [match] 1,503, one over
   the registered 1,502; registered figures kept for
   the lens arithmetic).  A let-match occurrence is a
   [let] statement whose right-hand side head is the
   [match] keyword, whatever the pattern: plain
   identifier 424, tuple destructuring 72, [mut]
   identifier 22, type-ascribed identifier 12, struct
   destructuring 2; no constructor-pattern
   ([Some]/[Ok]/[Err]) let-match exists outside the
   let-else family bodied in round 40, so the two
   families do not overlap.  Test-file 74,
   production-file 458; 16 of 18 crates carry any:
   rmcp-client 146, core/tools 142, codex-mcp 80,
   code-mode-runtime 28, shell-command 24, code-mode
   18, apply-patch 17, ext/goal 15, git-utils 12,
   core/unified_exec 11, code-mode-protocol 10,
   code-mode-host 9, file-search 8, tools 6,
   execpolicy 5, file-system 1; file-watcher and
   exec-server-protocol none.  Contexts (what
   immediately precedes the binding): after [;] 307,
   block head after [{] 170, after [}] 51, after a
   [#[cfg(..)]] attribute 4.  What follows the match
   block: plain [;] 525, a method chain
   ([.unwrap_or_else(..)], [.filter(..)], [.ok_or]
   and kin) 6, the try operator [?;] 1.  Arms: 1,373
   in all (two-arm 338, three-arm 118, four-arm 44,
   five-arm 19, six-arm 7, one-arm 3, seven-arm 2,
   thirteen-arm 1), 65 bindings carry a plain [_]
   wildcard arm; 13 occurrences nest inside another
   let-match binding's arms and are counted as their
   own occurrences, as the census counts them.
   Scrutinees: 36 contain an [.await] suspension
   (one is itself an [async] block handed to
   [.or_cancel(..).await]), 15 a [?] try operator.
   Bodies: none single-line, spans total 6,769 lines,
   longest 201.  Verbatim full-text presence in prior
   body text (OCaml-escaped, whitespace-normalised):
   39 of 532 already present inside earlier bodies
   and re-bodied here so the cluster denominator
   closes.

   Semantics, as Rust defines them.  [let <pattern> =
   match <scrutinee> { <arms> };] evaluates the
   scrutinee once -- including any [.await]
   suspension or [?] propagation inside it, either of
   which can still divert before any arm commits --
   then tries the arms top to bottom: the first arm
   whose pattern matches (and whose guard, if any,
   holds) evaluates its expression, and that value,
   optionally transformed by the method-chain or [?]
   suffix, is bound to <pattern> (by value, [mut],
   type-ascribed, or destructured tuple/struct as
   written) for the rest of the enclosing block.
   Arms are exhaustive, so exactly one value is
   always produced unless an arm itself diverges
   ([return]/[continue]/[panic!] arms are common in
   the two-arm [Some]/[None] and [Ok]/[Err] shapes
   that dominate this family); bindings made inside
   an arm pattern are scoped to that arm and never
   leak into the bound name.  Unlike let-else, the
   failure shape is an ordinary arm producing a
   fallback value, not a diverging block; unlike a
   plain [let], the value's provenance is a
   case split the compiler checks for exhaustiveness
   and unreachable arms.  This module is the shared
   semantic core; the four sibling registry modules
   body all 532 occurrences semantic 1:1 (source,
   line, end_line, kind, context, terminator, binding
   text verbatim with whitespace outside string
   literals collapsed and comments dropped, since
   collapsing would let a line comment swallow the
   following code).  [pattern] / [scrutinee] /
   [match_block] / [suffix] split the text at the
   top-level [=], the [match] keyword and the match
   body's braces (skipping a scrutinee [async]/
   [unsafe]/[loop]/closure block, whose braces are
   not the match body), [arm_count] counts top-level
   [=>] inside the block, [has_wildcard_arm] spots a
   plain [_] arm, [is_mutable] / [is_typed] read the
   pattern, [has_await] / [has_question_mark] scan
   the masked scrutinee; host effects stay with the
   caller via [run]'s check callback.  ococ overlap:
   OCaml spells this [let .. = match .. with] and
   checks exhaustiveness with different surface
   (guards are [when], no [mut]/type-ascription in
   the same positions); registered only, no
   replacement. *)

type let_match = {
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
  occurrence.kind = "ident" || occurrence.kind = "ident-mut"
  || occurrence.kind = "ident-typed"
let is_tuple occurrence = occurrence.kind = "tuple"
let is_struct occurrence = occurrence.kind = "struct"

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


(* Split points of the binding text on the masked
   copy: the top-level [=] separating pattern from
   the [match] right-hand side, the match body's
   opening brace and its matching close.  A scrutinee
   block construct ([async { .. }], [unsafe { .. }],
   [loop { .. }], a closure body, or a bare block)
   is skipped: its braces are not the match body, as
   the census scan did.  Depth counts every bracket
   kind together. *)
let split_points occurrence =
  let m = mask occurrence.text in
  let n = String.length m in
  let is_ident c =
    (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
    || (c >= '0' && c <= '9') || c = '_'
  in
  let rec find_eq i depth =
    if i >= n then None
    else if m.[i] = '(' || m.[i] = '[' || m.[i] = '{' then
      find_eq (i + 1) (depth + 1)
    else if m.[i] = ')' || m.[i] = ']' || m.[i] = '}' then
      find_eq (i + 1) (depth - 1)
    else if depth = 0 && m.[i] = '='
            && (i + 1 >= n || (m.[i + 1] <> '=' && m.[i + 1] <> '>'))
            && (i = 0
                || not
                     (List.mem m.[i - 1]
                        [ '<'; '>'; '!'; '+'; '-'; '*'; '/'; '%'; '&';
                          '|'; '^' ]))
    then Some i
    else find_eq (i + 1) depth
  in
  let brace_end i =
    let rec go j depth =
      if j >= n then n
      else if m.[j] = '{' then go (j + 1) (depth + 1)
      else if m.[j] = '}' then
        if depth = 1 then j + 1 else go (j + 1) (depth - 1)
      else go (j + 1) depth
    in
    go i 0
  in
  let scrutinee_is_block_head a b =
    let s = trim (String.sub m a (b - a)) in
    s = "" || s = "async" || s = "async move" || s = "unsafe"
    || s = "loop"
    || (String.length s >= 2
        && String.sub s (String.length s - 2) 2 = "||")
  in
  match find_eq 0 0 with
  | None -> (None, None, None, None)
  | Some eq ->
      (* The [match] keyword after [=], then its body. *)
      let rec find_match i =
        if i + 5 > n then None
        else if String.sub m i 5 = "match"
                && (i = 0 || not (is_ident m.[i - 1]))
                && (i + 5 >= n || not (is_ident m.[i + 5]))
        then Some i
        else find_match (i + 1)
      in
      (match find_match (eq + 1) with
       | None -> (Some eq, None, None, None)
       | Some kw ->
           let rec find_brace i depth =
             if i >= n then None
             else if m.[i] = '(' || m.[i] = '[' then
               find_brace (i + 1) (depth + 1)
             else if m.[i] = ')' || m.[i] = ']' then
               find_brace (i + 1) (depth - 1)
             else if m.[i] = '{' && depth = 0 then
               if scrutinee_is_block_head (kw + 5) i then
                 find_brace (brace_end i) depth
               else Some i
             else if (m.[i] = '}' || m.[i] = ';') && depth = 0 then
               None
             else find_brace (i + 1) depth
           in
           (match find_brace (kw + 5) 0 with
            | None -> (Some eq, Some kw, None, None)
            | Some brace ->
                (Some eq, Some kw, Some brace, Some (brace_end brace))))

(* The pattern between [let] and [=]. *)
let pattern occurrence =
  match split_points occurrence with
  | Some eq, _, _, _ -> trim (String.sub occurrence.text 3 (eq - 3))
  | None, _, _, _ -> ""

(* The scrutinee between [match] and the body brace:
   evaluated once, before any arm commits. *)
let scrutinee occurrence =
  match split_points occurrence with
  | _, Some kw, Some brace, _ ->
      trim (String.sub occurrence.text (kw + 5) (brace - kw - 5))
  | _ -> ""

(* The match body block, braces included. *)
let match_block occurrence =
  match split_points occurrence with
  | _, _, Some brace, Some bend ->
      String.sub occurrence.text brace (bend - brace)
  | _ -> ""

(* What follows the match block: [;], a method chain
   ending in [;], or [?;]. *)
let suffix occurrence =
  match split_points occurrence with
  | _, _, _, Some bend ->
      trim
        (String.sub occurrence.text bend
           (String.length occurrence.text - bend))
  | _ -> ""

(* Arms of the match: top-level [=>] inside the body
   block, as the census counted them. *)
let arm_count occurrence =
  let m = mask (match_block occurrence) in
  let n = String.length m in
  let rec go i depth count =
    if i >= n then count
    else if m.[i] = '(' || m.[i] = '[' || m.[i] = '{' then
      go (i + 1) (depth + 1) count
    else if m.[i] = ')' || m.[i] = ']' || m.[i] = '}' then
      go (i + 1) (depth - 1) count
    else if depth = 1 && i + 1 < n && m.[i] = '=' && m.[i + 1] = '>'
    then go (i + 2) depth (count + 1)
    else go (i + 1) depth count
  in
  go 0 0 0

(* A plain [_] wildcard arm: [_] at arm position
   (after the opening brace or an arm comma) directly
   followed by [=>], as the census counted it. *)
let has_wildcard_arm occurrence =
  let m = mask (match_block occurrence) in
  let n = String.length m in
  let rec prev_non_ws i =
    if i < 0 then None
    else if m.[i] = ' ' || m.[i] = '\n' || m.[i] = '\t' then
      prev_non_ws (i - 1)
    else Some m.[i]
  in
  let rec next_non_ws i =
    if i >= n then i
    else if m.[i] = ' ' || m.[i] = '\n' || m.[i] = '\t' then
      next_non_ws (i + 1)
    else i
  in
  let rec go i depth =
    if i >= n then false
    else if m.[i] = '(' || m.[i] = '[' || m.[i] = '{' then
      go (i + 1) (depth + 1)
    else if m.[i] = ')' || m.[i] = ']' || m.[i] = '}' then
      go (i + 1) (depth - 1)
    else if depth = 1 && m.[i] = '_'
            && (prev_non_ws (i - 1) = Some '{'
               || prev_non_ws (i - 1) = Some ',')
    then
      let j = next_non_ws (i + 1) in
      (j + 1 < n && m.[j] = '=' && m.[j + 1] = '>') || go (i + 1) depth
    else go (i + 1) depth
  in
  go 0 0

(* The binding is declared [mut] somewhere in the
   pattern ([let mut x], [let (mut x, y)] and kin). *)
let is_mutable occurrence = contains (pattern occurrence) "mut "

(* The pattern carries a top-level type ascription
   ([let x: T = ..], [let (a, b): (T, U) = ..]); a
   colon inside struct-pattern braces does not
   count. *)
let is_typed occurrence =
  let p = pattern occurrence in
  let n = String.length p in
  let rec go i depth =
    if i >= n then false
    else if p.[i] = '(' || p.[i] = '[' || p.[i] = '{' then
      go (i + 1) (depth + 1)
    else if p.[i] = ')' || p.[i] = ']' || p.[i] = '}' then
      go (i + 1) (depth - 1)
    else if p.[i] = ':' && depth = 0 then true
    else go (i + 1) depth
  in
  go 0 0

(* An [.await] suspension inside the scrutinee,
   evaluated before any arm commits. *)
let has_await occurrence =
  contains (mask (scrutinee occurrence)) ".await"

(* A [?] try operator inside the scrutinee: its
   propagation can divert before any arm is tried. *)
let has_question_mark occurrence =
  contains (mask (scrutinee occurrence)) "?"

let count_where pred occurrences =
  List.length (List.filter pred occurrences)

let count_kind name occurrences =
  count_where (fun o -> o.kind = name) occurrences

let count_context name occurrences =
  count_where (fun o -> o.context = name) occurrences

let count_terminator name occurrences =
  count_where (fun o -> o.terminator = name) occurrences

let count_test_source occurrences =
  count_where is_test_source occurrences

let count_single_line occurrences =
  count_where is_single_line occurrences

let count_with_await occurrences = count_where has_await occurrences

let count_with_question_mark occurrences =
  count_where has_question_mark occurrences

let count_with_wildcard_arm occurrences =
  count_where has_wildcard_arm occurrences

let count_mutable occurrences = count_where is_mutable occurrences

let count_typed occurrences = count_where is_typed occurrences

let total_arms occurrences =
  List.fold_left (fun acc o -> acc + arm_count o) 0 occurrences

let find ~source ~line occurrences =
  List.find_opt
    (fun o -> o.source = source && o.line = line)
    occurrences
