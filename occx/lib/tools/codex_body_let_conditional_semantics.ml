(* Completeness deepening round 42 (2026-12-25, tools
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
   round 40, let-match bindings 532 round 41, 57,961
   remaining); this round bodies the next coherent
   family, the let conditional/block bindings
   [let <pattern> = if <condition> { .. } else { .. };]
   and [let <pattern> = { .. };] -- the block-headed
   value-selection partition of the [let] primary lens,
   where the bound value is produced by a conditional
   expression or a bare block (the [match]-headed
   sibling was bodied in round 41) -- 514 occurrences
   (if-headed 440, block-headed 74).  Masked census as
   in round 30 (string/comment/char-literal masked for
   detection, original text kept for verbatim excerpts;
   636 files), with one masking correction: a hashless
   raw string [r".."] (and [br".."]) is now masked as a
   raw string instead of an escaped string, which had
   let one [r"C:.."] in execpolicy tests swallow the
   following code.  Census checks reproduce round 30's
   [matches!] 703, [while] 117, [loop] 101, [.await]
   6,995, [?] 5,795, [break] 135, [continue] 304 and
   unsafe blocks 48 exactly, and [let] recounts 21,822,
   exactly the registered figure (round 41's mask had
   it one under); the same correction moves [if] to
   4,868, [return] to 2,198, [match] to 1,504 and the
   macro total to 13,406 over 70 distinct paths after
   the 3 [macro_rules!] definitions, each a few over
   the registered figure, so registered figures are
   kept for the lens arithmetic.  A let conditional/
   block occurrence is a [let] statement whose
   right-hand side head is the [if] keyword or an
   opening brace, whatever the pattern: plain
   identifier 442, tuple destructuring 41, [mut]
   identifier 16, type-ascribed identifier 14, struct
   destructuring 1; no constructor-pattern
   ([Some]/[Ok]/[Err]) occurrence exists, so this
   family does not overlap the let-else family bodied
   in round 40, and its right-hand side head differs
   from round 41's [match], so no occurrence is
   deducted twice.  Every if-headed occurrence carries
   an [else] (a value-producing [if] must), 53 open
   with an [if let] condition (let-chains included),
   42 [else if] links join the chains: two-branch
   410, three-branch 25, four-branch 3, five-branch 1,
   ten-branch 1, plus the 74 single block bodies.
   Test-file 132, production-file 382; 17 of 18 crates
   carry any: core/tools 146, rmcp-client 134,
   codex-mcp 73, shell-command 36, code-mode-runtime
   31, core/unified_exec 29, git-utils 15,
   code-mode-host 13, ext/goal 9, code-mode-protocol
   8, code-mode 7, file-watcher 4, apply-patch 3,
   exec-server-protocol 2, file-search 2, execpolicy
   1, file-system 1; tools none.  Contexts (what
   immediately precedes the binding): after [;] 339,
   block head after [{] 121, after [}] 45, after a
   [#[cfg(..)]] attribute 9.  What follows the
   conditional/block: plain [;] 504, a method chain
   ([.unwrap_or_else(..)], [.ok_or_else(..)] and kin)
   8, the try operator [?;] 2.  Conditions: 7 contain
   an [.await] suspension, 2 a [?] try operator; 11
   occurrences nest inside another such binding's
   branches and are counted as their own occurrences,
   as the census counts them.  Bodies: 23 single-line,
   spans total 6,214 lines, longest 112.  Verbatim
   full-text presence in prior body text
   (OCaml-escaped, whitespace-normalised): 30 of 514
   already present inside earlier bodies and re-bodied
   here so the cluster denominator closes.

   Semantics, as Rust defines them.  [let <pattern> =
   if <condition> { <then> } else { <else> };]
   evaluates the condition once -- including any
   [.await] suspension, [?] propagation or [let]
   pattern binding in an [if let] / let-chain
   condition, whose bindings are scoped to the
   then-branch (and to later chain links) and never
   leak into the bound name -- then evaluates exactly
   one branch: the then-branch when the condition
   holds, otherwise the next [else if] link's
   condition and branch in order, finally the [else]
   branch, which a value-producing [if] always
   carries and whose type must agree with every other
   branch.  [let <pattern> = { <body> };] evaluates
   the block as a fresh scope -- its inner [let]
   bindings, [let .. else] guards and early [return]s
   stay inside, locks taken in it drop at its close,
   which is why most block-headed bindings are
   lock-scope extractions -- and binds the block's
   tail expression.  In both forms the resulting
   value, optionally transformed by the method-chain
   or [?] suffix, is bound to <pattern> (by value,
   [mut], type-ascribed, or destructured tuple/struct
   as written) for the rest of the enclosing block.
   Unlike let-match, the case split is a boolean (or
   pattern) condition rather than exhaustiveness over
   a scrutinee; unlike let-else, the fallback is an
   ordinary branch producing a value, not a diverging
   block.  This module is the shared semantic core;
   the four sibling registry modules body all 514
   occurrences semantic 1:1 (source, line, end_line,
   kind, pattern_kind, context, terminator, binding
   text verbatim with whitespace outside string
   literals collapsed and comments dropped, since
   collapsing would let a line comment swallow the
   following code).  [pattern] / [condition] /
   [first_branch_block] / [suffix] split the text at
   the top-level [=], the [if] keyword and the branch
   braces (candidate then-braces are tried in order
   and a parse is accepted only when the then/else
   chain plus a [;] / [?;] / method-chain suffix
   reaches the statement end, so a struct-pattern,
   closure, [matches!] or [select!] brace inside the
   condition is not mistaken for the then-branch, as
   the census scan did), [branch_count] /
   [else_if_count] / [has_else] read the chain,
   [is_if_let] reads the condition head, [is_mutable]
   / [is_typed] read the pattern, [has_await] /
   [has_question_mark] scan the masked condition;
   host effects stay with the caller via [run]'s
   check callback.  ococ overlap: OCaml spells the
   conditional [let .. = if .. then .. else ..] with
   no branch braces and the block [let .. = (..)] /
   [begin .. end], and has no [if let] condition
   form; registered only, no replacement. *)

type let_conditional = {
  source : string;
  line : int;
  end_line : int;
  kind : string;
  pattern_kind : string;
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
let is_if occurrence = occurrence.kind = "if"
let is_block occurrence = occurrence.kind = "block"
let is_ident occurrence =
  occurrence.pattern_kind = "ident"
  || occurrence.pattern_kind = "ident-mut"
  || occurrence.pattern_kind = "ident-typed"
let is_tuple occurrence = occurrence.pattern_kind = "tuple"
let is_struct occurrence = occurrence.pattern_kind = "struct"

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
   copy: the top-level [=] separating pattern from the
   conditional/block right-hand side, and the parse of
   that right-hand side.  For a block head the parse
   is its brace pair; for an [if] head each depth-0
   brace is tried as the then-branch and a parse is
   accepted only when the then/else chain plus a [;] /
   [?;] / method-chain suffix reaches the statement
   end, so braces inside the condition (struct
   patterns, closures, [matches!] / [select!] macro
   bodies) are skipped, as the census scan did.
   Among accepted parses the longest chain wins, then
   the most branches, then the earliest then-brace. *)
type rhs_parse = {
  condition_span : (int * int) option;
  branches : (int * int) list;
  else_ifs : int;
  has_else : bool;
  pos : int;
}

let parse occurrence =
  let m = mask occurrence.text in
  let n = String.length m in
  let is_ident c =
    (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
    || (c >= '0' && c <= '9') || c = '_'
  in
  let skip_ws i =
    let rec go j =
      if j < n && (m.[j] = ' ' || m.[j] = '\n' || m.[j] = '\t')
      then go (j + 1)
      else j
    in
    go i
  in
  let word_at i word =
    let len = String.length word in
    i + len <= n
    && String.sub m i len = word
    && (i = 0 || not (is_ident m.[i - 1]))
    && (i + len >= n || not (is_ident m.[i + len]))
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
  let suffix_ok pos =
    let s = trim (String.sub m pos (n - pos)) in
    s = ";" || s = "?;" || starts_with s "."
  in
  let rec parse_if kw =
    (* Candidate then-braces at paren/bracket depth 0
       and brace depth 0 before the statement [;]. *)
    let rec candidates i depth bdepth acc =
      if i >= n then List.rev acc
      else if m.[i] = '(' || m.[i] = '[' then
        candidates (i + 1) (depth + 1) bdepth acc
      else if m.[i] = ')' || m.[i] = ']' then
        candidates (i + 1) (depth - 1) bdepth acc
      else if m.[i] = '{' && depth = 0 then
        candidates (i + 1) depth (bdepth + 1)
          (if bdepth = 0 then i :: acc else acc)
      else if m.[i] = '}' && depth = 0 then
        candidates (i + 1) depth (bdepth - 1) acc
      else if m.[i] = ';' && depth = 0 && bdepth = 0 then
        List.rev acc
      else candidates (i + 1) depth bdepth acc
    in
    let try_brace brace =
      let bend = brace_end brace in
      let k = skip_ws bend in
      if word_at k "else" then begin
        let k2 = skip_ws (k + 4) in
        if word_at k2 "if" then
          match parse_if k2 with
          | Some sub ->
              Some
                { condition_span = Some (kw + 2, brace);
                  branches = (brace, bend) :: sub.branches;
                  else_ifs = 1 + sub.else_ifs;
                  has_else = sub.has_else;
                  pos = sub.pos }
          | None -> None
        else if k2 < n && m.[k2] = '{' then
          let e2 = brace_end k2 in
          if suffix_ok e2 then
            Some
              { condition_span = Some (kw + 2, brace);
                branches = [ (brace, bend); (k2, e2) ];
                else_ifs = 0;
                has_else = true;
                pos = e2 }
          else None
        else None
      end
      else if suffix_ok bend then
        Some
          { condition_span = Some (kw + 2, brace);
            branches = [ (brace, bend) ];
            else_ifs = 0;
            has_else = false;
            pos = bend }
      else None
    in
    let accepted =
      List.filter_map try_brace (candidates (kw + 2) 0 0 [])
    in
    match accepted with
    | [] -> None
    | first :: rest ->
        Some
          (List.fold_left
             (fun best cand ->
               if cand.pos > best.pos
                  || (cand.pos = best.pos
                      && List.length cand.branches
                         > List.length best.branches)
               then cand
               else best)
             first rest)
  in
  match find_eq 0 0 with
  | None -> (None, None)
  | Some eq ->
      let rhs = skip_ws (eq + 1) in
      if rhs < n && m.[rhs] = '{' then
        let bend = brace_end rhs in
        ( Some eq,
          Some
            { condition_span = None;
              branches = [ (rhs, bend) ];
              else_ifs = 0;
              has_else = false;
              pos = bend } )
      else if word_at rhs "if" then (Some eq, parse_if rhs)
      else (Some eq, None)

(* The pattern between [let] and [=]. *)
let pattern occurrence =
  match parse occurrence with
  | Some eq, _ -> trim (String.sub occurrence.text 3 (eq - 3))
  | None, _ -> ""

(* The condition between [if] and the then-branch
   brace; empty for a block-headed binding. *)
let condition occurrence =
  match parse occurrence with
  | _, Some { condition_span = Some (a, b); _ } ->
      trim (String.sub occurrence.text a (b - a))
  | _ -> ""

(* The first branch block, braces included: the
   then-branch of an [if], or the bare block. *)
let first_branch_block occurrence =
  match parse occurrence with
  | _, Some { branches = (a, b) :: _; _ } ->
      String.sub occurrence.text a (b - a)
  | _ -> ""

(* What follows the conditional/block: [;], a method
   chain ending in [;], or [?;]. *)
let suffix occurrence =
  match parse occurrence with
  | _, Some { pos; _ } ->
      trim
        (String.sub occurrence.text pos
           (String.length occurrence.text - pos))
  | _ -> ""

(* Branches of the chain: then + [else if] branches
   + [else]; 1 for a bare block. *)
let branch_count occurrence =
  match parse occurrence with
  | _, Some { branches; _ } -> List.length branches
  | _ -> 0

let else_if_count occurrence =
  match parse occurrence with
  | _, Some { else_ifs; _ } -> else_ifs
  | _ -> 0

let has_else occurrence =
  match parse occurrence with
  | _, Some { has_else; _ } -> has_else
  | _ -> false

(* The condition opens with [let] ([if let] or a
   let-chain head): its bindings scope to the
   then-branch. *)
let is_if_let occurrence =
  let c = condition occurrence in
  c = "let" || starts_with c "let " || starts_with c "let\n"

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

let remove_spaces s =
  let buf = Buffer.create (String.length s) in
  String.iter
    (fun c -> if c <> ' ' && c <> '\n' && c <> '\t' then Buffer.add_char buf c)
    s;
  Buffer.contents buf

(* An [.await] suspension inside the condition,
   evaluated before either branch commits. *)
let has_await occurrence =
  contains (remove_spaces (mask (condition occurrence))) ".await"

(* A [?] try operator inside the condition: its
   propagation can divert before either branch. *)
let has_question_mark occurrence =
  contains (mask (condition occurrence)) "?"

let count_where pred occurrences =
  List.length (List.filter pred occurrences)

let count_kind name occurrences =
  count_where (fun o -> o.kind = name) occurrences

let count_pattern_kind name occurrences =
  count_where (fun o -> o.pattern_kind = name) occurrences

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

let count_if_let occurrences = count_where is_if_let occurrences

let count_with_else occurrences = count_where has_else occurrences

let count_mutable occurrences = count_where is_mutable occurrences

let count_typed occurrences = count_where is_typed occurrences

let total_branches occurrences =
  List.fold_left (fun acc o -> acc + branch_count o) 0 occurrences

let total_else_ifs occurrences =
  List.fold_left (fun acc o -> acc + else_if_count o) 0 occurrences

let find ~source ~line occurrences =
  List.find_opt
    (fun o -> o.source = source && o.line = line)
    occurrences
