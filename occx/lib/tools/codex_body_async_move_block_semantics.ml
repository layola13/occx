(* Completeness deepening round 35 (2026-12-25, tools
   line): body-level surface opened in round 30
   (primary-lens total 64,250; predicate macros 769
   bodied round 30, anyhow error macros 391 round 31,
   panic macros 509 round 32, runtime macros 553
   round 33, loop-transfer keywords 439 round 34,
   61,589 remaining).  This round bodies the next
   coherent family, the [async move] blocks -- the
   move-capture half of the async-block lens (719),
   the plain [async] blocks (302) staying their own
   remainder: 417 occurrences, a subset-lens count
   the round-30 census registered inside the async
   lens.  Masked census as in round 30
   (string/comment/char-literal masked for detection,
   original text kept for verbatim excerpts; 636
   files), reproducing round 30's [matches!] 703, the
   70 distinct macro paths and the async-block total
   719 (417 move + 302 plain) exactly as census
   checks.  Test-file 196, production-file 221; 12 of
   18 crates carry any: rmcp-client 124, codex-mcp
   91, core/tools 58, code-mode-host 35,
   code-mode-runtime 24, git-utils 24,
   core/unified_exec 20, code-mode 19, ext/goal 12,
   file-system 6, code-mode-protocol 3, file-watcher
   1; apply-patch, exec-server-protocol, execpolicy,
   file-search, shell-command and tools none.
   Contexts (what immediately precedes the block):
   [Box::pin(] 109, [tokio::spawn(] 108, tail
   position after [;] 97, closure body 40, bound by
   [=] 23, [spawn(] 19, argument after [,] 8, block
   head 5, [push(] 3, [AssertUnwindSafe(] 2,
   [Ok(]/[spawn_on(]/[Some(] 1 each.  Suffixes (what
   immediately follows): [)] 275, [}] 64, [.boxed()]
   48, [;] 13, [,] 11, [.instrument(..)] 3,
   [.map(..)] 3; no block is immediately [.await]ed
   -- every one is handed off (spawned, pinned,
   boxed, returned or bound) before it runs.
   Bodies: 343 contain an [.await] (539 in all), 74
   a [return], 111 a [?] (try operator or [?Sized]
   bound), 36 nest a further async block (40 in
   all); 55 are single-line.  Verbatim full-text
   presence in prior body text: 7 of 417 already
   present inside earlier bodies and re-bodied here
   so the cluster denominator closes.

   Semantics, as Rust defines them.  [async move {
   .. }] is an expression of an anonymous [Future]
   type: evaluating it captures every free variable
   of the body by move (ownership transfers into the
   future at creation, unlike a plain [async] block
   which borrows), and does not run the body -- the
   body runs only when the future is polled, each
   [.await] inside suspending until its future is
   ready, and the block's tail expression (or an
   early [return]) is the future's output.  Dropping
   the future before completion drops the captures
   and cancels the body at its current await point,
   which is why the census contexts matter:
   [tokio::spawn] detaches it onto the runtime (the
   caller keeps only a join handle), [Box::pin] and
   [.boxed()] erase it to a pinned trait object the
   caller polls or hands off, a closure body makes
   each call build a fresh future owning fresh
   clones, and tail/bound positions pass ownership
   to the enclosing function or variable.  This
   module is the shared semantic core; the three
   sibling registry modules body all 417 occurrences
   semantic 1:1 (source, line, end_line, context,
   suffix, block text verbatim with whitespace
   outside string literals collapsed, line comments
   keeping their terminating newline).  [call_target]
   and [disposition] derive how the future is handed
   off, [await_count]/[has_return]/
   [has_question_mark]/[nested_async_count] scan the
   masked body; host effects (polling, spawning)
   stay with the caller via [run]'s check callback.
   ococ overlap: ococ is OCaml with no Rust
   [async move] surface (its concurrency is threads
   and callbacks behind host effects); registered
   only, no replacement. *)

type async_move_block = {
  source : string;
  line : int;
  end_line : int;
  context : string;
  suffix : string;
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

(* Every occurrence of this family captures by move;
   the plain [async] remainder borrows. *)
let captures_by_move _occurrence = true

let span_lines occurrence = occurrence.end_line - occurrence.line + 1
let is_single_line occurrence = occurrence.line = occurrence.end_line

(* The call the block is passed to, when the context
   is [call:<path>]: [Box::pin], [tokio::spawn], ... *)
let call_target occurrence =
  let prefix = "call:" in
  let p = String.length prefix in
  if
    String.length occurrence.context > p
    && String.sub occurrence.context 0 p = prefix
  then
    Some
      (String.sub occurrence.context p
         (String.length occurrence.context - p))
  else None

let is_spawned occurrence =
  match call_target occurrence with
  | Some ("tokio::spawn" | "spawn" | "spawn_on") -> true
  | _ -> false

let is_pinned occurrence = call_target occurrence = Some "Box::pin"
let is_boxed occurrence = occurrence.suffix = "boxed"
let is_closure_body occurrence = occurrence.context = "closure"
let is_tail occurrence = occurrence.context = "tail"
let is_bound occurrence = occurrence.context = "bound"

(* How the future leaves the expression: spawned
   onto a runtime, pinned for polling, boxed to a
   trait object, or the raw context kind ([closure],
   [tail], [bound], [argument], [block], [call]). *)
let disposition occurrence =
  if is_spawned occurrence then "spawned"
  else if is_pinned occurrence then "pinned"
  else if is_boxed occurrence then "boxed"
  else if call_target occurrence <> None then "call"
  else occurrence.context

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

let is_ident_char c =
  (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
  || (c >= '0' && c <= '9') || c = '_'

(* Whole-word occurrences of [word] in masked text. *)
let count_word word masked =
  let n = String.length masked and m = String.length word in
  let rec go i acc =
    if i + m > n then acc
    else if
      String.sub masked i m = word
      && (i = 0 || not (is_ident_char masked.[i - 1]))
      && (i + m = n || not (is_ident_char masked.[i + m]))
    then go (i + m) (acc + 1)
    else go (i + 1) acc
  in
  go 0 0

(* [.await] suspensions in the body, nested blocks
   included, as the census counted them. *)
let await_count occurrence =
  let masked = mask occurrence.text in
  let n = String.length masked in
  let rec go i acc =
    if i >= n then acc
    else if masked.[i] = '.' then begin
      let rec skip_spaces j =
        if j < n && masked.[j] = ' ' then skip_spaces (j + 1) else j
      in
      let j = skip_spaces (i + 1) in
      if
        j + 5 <= n
        && String.sub masked j 5 = "await"
        && (j + 5 = n || not (is_ident_char masked.[j + 5]))
      then go (j + 5) (acc + 1)
      else go (i + 1) acc
    end
    else go (i + 1) acc
  in
  go 0 0

let has_await occurrence = await_count occurrence > 0

let has_return occurrence =
  count_word "return" (mask occurrence.text) > 0

(* A [?] in code position: the try operator, or a
   [?Sized] bound. *)
let has_question_mark occurrence =
  contains (mask occurrence.text) "?"

(* Further async blocks nested inside this one (the
   occurrence itself excluded). *)
let nested_async_count occurrence =
  let masked = mask occurrence.text in
  let n = String.length masked in
  let rec go i acc =
    if i + 5 > n then acc
    else if
      String.sub masked i 5 = "async"
      && (i = 0 || not (is_ident_char masked.[i - 1]))
      && (i + 5 = n || not (is_ident_char masked.[i + 5]))
    then begin
      let rec skip_spaces j =
        if j < n && (masked.[j] = ' ' || masked.[j] = '\n') then
          skip_spaces (j + 1)
        else j
      in
      let j = skip_spaces (i + 5) in
      let j =
        if
          j + 4 <= n
          && String.sub masked j 4 = "move"
          && (j + 4 = n || not (is_ident_char masked.[j + 4]))
        then skip_spaces (j + 4)
        else j
      in
      if j < n && masked.[j] = '{' then go (j + 1) (acc + 1)
      else go (i + 5) acc
    end
    else go (i + 1) acc
  in
  (* The first match is the occurrence itself. *)
  max 0 (go 0 0 - 1)

let has_nested_async occurrence = nested_async_count occurrence > 0

let count_where pred occurrences =
  List.length (List.filter pred occurrences)

let count_context name occurrences =
  count_where (fun o -> o.context = name) occurrences

let count_suffix name occurrences =
  count_where (fun o -> o.suffix = name) occurrences

let count_disposition name occurrences =
  count_where (fun o -> disposition o = name) occurrences

let count_test_source occurrences =
  count_where is_test_source occurrences

let count_with_await occurrences = count_where has_await occurrences
let count_with_return occurrences = count_where has_return occurrences

let count_with_question_mark occurrences =
  count_where has_question_mark occurrences

let count_with_nested_async occurrences =
  count_where has_nested_async occurrences

let count_single_line occurrences =
  count_where is_single_line occurrences

let total_await_count occurrences =
  List.fold_left (fun acc o -> acc + await_count o) 0 occurrences

let total_nested_async_count occurrences =
  List.fold_left
    (fun acc o -> acc + nested_async_count o)
    0 occurrences

let find ~source ~line occurrences =
  List.find_opt
    (fun o -> o.source = source && o.line = line)
    occurrences
