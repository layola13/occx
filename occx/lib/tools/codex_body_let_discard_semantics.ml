(* Completeness deepening round 44 (2026-12-25, tools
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
   type-ascribed let bindings 457 round 43, 56,990
   remaining); this round bodies the next coherent
   family, the remaining discard-pattern let bindings
   [let _ = <initializer>;] and [let _<name> =
   <initializer>;] -- the partition of the [let]
   primary lens where the pattern deliberately binds
   nothing usable, so the whole point of the statement
   is the initializer's effect and the drop timing of
   its value -- 453 occurrences.  Masked census as in
   round 30 (string/comment/char-literal masked for
   detection, original text kept for verbatim excerpts;
   636 files, hashless raw strings masked as raw
   strings as corrected in round 42), reproducing round
   30's [matches!] 703, [while] 117, [loop] 101,
   [.await] 6,995, [?] 5,795, [break] 135, [continue]
   304, unsafe blocks 48 and [let] 21,822 exactly as
   census checks ([if] recounts 4,868, [match] 1,504
   and the macro total 13,406 over 70 distinct paths
   after the 3 [macro_rules!] definitions, each a few
   over the registered figure, so registered figures
   are kept for the lens arithmetic).  A discard-pattern
   let occurrence is a [let] statement (not an
   [if let] / [while let] / let-chain head, not a
   let-else, not type-ascribed) whose pattern is [_]
   or an underscore-prefixed identifier (optionally
   [mut]): 458 in all, of which 5 were already bodied
   under their right-hand-side head in rounds 41-42
   ([match]-headed 2, [if]-headed 2, block-headed 1),
   so this round bodies the remaining 453 and no
   occurrence is deducted twice.  Patterns: bare [_]
   228, underscore identifier 225 (one [mut]).  The
   split is the semantics: every channel-send
   initializer (92) sits under a bare [_], while the
   guard-like names (138 bindings named for a
   guard/permit/lock/env/home/registration/cancel)
   sit under underscore identifiers.  Initializers by
   head form: method call 258, function call 156,
   plain path 15, field access 12, macro 3, reference
   3, tuple/paren 2, struct literal 2, literal 1,
   deref 1; 114 contain an [.await] suspension, 66 a
   [?] try operator (65 as the terminator), 8 a macro
   invocation, 33 a [.clone()].  Test-file 205,
   production-file 248; 15 of 18 crates carry any:
   rmcp-client 153, core/tools 61, code-mode-runtime
   52, code-mode-host 38, codex-mcp 38,
   core/unified_exec 27, git-utils 22, file-watcher
   18, ext/goal 15, code-mode 10, file-search 10,
   shell-command 4, apply-patch 2, file-system 2,
   code-mode-protocol 1; tools, exec-server-protocol
   and execpolicy none.  Contexts (what immediately
   precedes the binding): after [;] 229, block head
   after [{] 200, after [}] 22, after an attribute 2.
   Terminators: plain [;] 388, the try operator [?;]
   65.  Bodies: 334 single-line, spans total 994
   lines, longest 44.  Verbatim full-text presence in
   prior body text (OCaml-escaped,
   whitespace-normalised): 54 of 453 already present
   inside earlier bodies and re-bodied here so the
   cluster denominator closes.

   Semantics, as Rust defines them.  Both forms
   evaluate the initializer exactly once, including
   any [.await] suspension, [?] propagation or macro
   expansion inside it, and neither binds a usable
   name, so neither draws an unused-variable warning.
   They differ only in drop timing, and that
   difference is load-bearing.  [let _ = <expr>;]
   binds nothing: temporaries in <expr> live to the
   end of the statement and the resulting value is
   dropped immediately, which is how a [Result] is
   deliberately ignored -- a channel [send] to a
   possibly-closed receiver, a [flush], a [kill] /
   [wait] during cleanup -- without the
   [#[must_use]] warning a bare expression statement
   would draw.  [let _<name> = <expr>;] binds a real
   variable whose name merely suppresses the warning:
   the value lives until the end of the enclosing
   scope and drops then, in reverse declaration order
   with its siblings, which is how RAII guards are
   held -- semaphore permits, lock guards, env/home
   test guards, tempdir guards, span entries,
   cancel-on-drop tokens.  Writing [_] where
   [_<name>] was meant releases the guard at once;
   writing [_<name>] where [_] was meant keeps a
   receiver, registration or lock alive past its
   intended end.  The single [mut] form
   ([let mut _queued_registration = None;]) is an
   ordinary mutable binding that is later assigned,
   its underscore only silencing the warning until
   then.  This module is the shared semantic core;
   the four sibling registry modules body all 453
   occurrences semantic 1:1 (source, line, end_line,
   pattern_kind, init_kind, context, terminator,
   binding text verbatim with whitespace outside
   string literals collapsed and comments dropped,
   since collapsing would let a line comment swallow
   the following code).  [pattern] / [binding_name] /
   [initializer_text] split the text at the binding
   [=] on the masked text, [drop_timing] reads the
   pattern ([immediate] for [_], [scope-end] for
   [_<name>]), [init_kind] classifies the masked
   initializer head (agreeing with every registry
   [init_kind]), [is_guard_like_name] reads the
   binding name, [has_await] / [has_question_mark] /
   [has_macro] / [has_send] / [has_clone] scan the
   masked initializer; host effects stay with the
   caller via [run]'s check callback.  ococ overlap:
   OCaml spells the immediate form [let _ = ..] /
   [ignore (..)] and the held form [let _name = ..],
   but OCaml has no deterministic drop, so a held
   guard needs an explicit release or a [Fun.protect]
   bracket where Rust drops at scope end; registered
   only, no replacement. *)

type let_discard = {
  source : string;
  line : int;
  end_line : int;
  pattern_kind : string;
  init_kind : string;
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
let is_underscore occurrence = occurrence.pattern_kind = "underscore"

let is_underscore_ident occurrence =
  occurrence.pattern_kind = "underscore-ident"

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
   the pattern is [_] / [_<name>] (optionally [mut]),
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

(* The bound name without a leading [mut]: [_] for
   the bare form, [_<name>] for the held form. *)
let binding_name occurrence =
  let p = pattern occurrence in
  if starts_with p "mut " then trim (String.sub p 4 (String.length p - 4))
  else p

let is_mutable occurrence = starts_with (pattern occurrence) "mut "

(* When the initializer's value drops: [immediate]
   at the end of the statement for [let _ = ..],
   [scope-end] for [let _<name> = ..], whose binding
   holds the value (permit, lock, guard) until the
   enclosing scope ends. *)
let drop_timing occurrence =
  if is_underscore occurrence then "immediate" else "scope-end"

let holds_until_scope_end occurrence =
  drop_timing occurrence = "scope-end"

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

let remove_spaces s =
  let buf = Buffer.create (String.length s) in
  String.iter
    (fun c ->
      if c <> ' ' && c <> '\n' && c <> '\t' then Buffer.add_char buf c)
    s;
  Buffer.contents buf

(* The initializer head form, derived from the
   masked initializer as the census classified it;
   the registry [init_kind] field carries the same
   value. *)
let init_kind occurrence =
  let t = trim (mask (initializer_text occurrence)) in
  let n = String.length t in
  let is_ident c =
    (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
    || (c >= '0' && c <= '9') || c = '_'
  in
  let head_word =
    let rec take i =
      if i < n && is_ident t.[i] then take (i + 1) else i
    in
    String.sub t 0 (take 0)
  in
  (* Character after the leading path ([a::b::c]),
     skipping spaces; ['\000'] when there is none. *)
  let after_path =
    let rec take i =
      if i < n && (is_ident t.[i] || t.[i] = ':') then take (i + 1)
      else i
    in
    let rec skip i =
      if i < n && t.[i] = ' ' then skip (i + 1) else i
    in
    let j = skip (take 0) in
    if j < n then t.[j] else '\000'
  in
  let compact = remove_spaces t in
  let has_method_call =
    let m = String.length compact in
    let rec go i =
      i + 2 < m
      && ((compact.[i] = '.' && is_ident compact.[i + 1]
           && not (compact.[i + 1] >= '0' && compact.[i + 1] <= '9')
           && (let rec scan j =
                 if j < m && is_ident compact.[j] then scan (j + 1)
                 else j
               in
               let j = scan (i + 1) in
               j < m && compact.[j] = '('))
          || go (i + 1))
    in
    go 0
  in
  if n = 0 then "plain-path"
  else if after_path = '!' && head_word <> "" then "macro"
  else if t.[0] = '&' then "reference"
  else if t.[0] = '*' then "deref"
  else if t.[0] = '(' then "tuple-paren"
  else if t.[0] = '[' then "array"
  else if
    (t.[0] >= '0' && t.[0] <= '9')
    || head_word = "true" || head_word = "false"
    || head_word = "None"
  then "literal"
  else if after_path = '{' && head_word <> "" then "struct-literal"
  else if after_path = '(' && head_word <> "" then "function-call"
  else if has_method_call then "method-call"
  else if contains t "." then "field-access"
  else "plain-path"

(* The binding name announces a held guard: a
   permit, lock, env/home override, registration or
   cancel-on-drop token kept alive by the binding. *)
let is_guard_like_name occurrence =
  let name = binding_name occurrence in
  List.exists (contains name)
    [ "guard"; "permit"; "lock"; "env"; "home";
      "registration"; "cancel" ]

(* An [.await] suspension inside the initializer,
   evaluated before the value is dropped or held. *)
let has_await occurrence =
  contains (remove_spaces (mask (initializer_text occurrence))) ".await"

(* A [?] try operator inside the initializer: its
   propagation can divert before the binding. *)
let has_question_mark occurrence =
  contains (mask (initializer_text occurrence)) "?"

(* A macro invocation inside the initializer: an
   identifier immediately followed by [!] and a
   delimiter, so [!=] never counts. *)
let has_macro occurrence =
  let m = mask (initializer_text occurrence) in
  let n = String.length m in
  let is_ident c =
    (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
    || (c >= '0' && c <= '9') || c = '_'
  in
  let rec delimiter j =
    j < n
    && (m.[j] = '(' || m.[j] = '[' || m.[j] = '{'
        || (m.[j] = ' ' && delimiter (j + 1)))
  in
  let rec go i =
    i + 2 < n
    && ((is_ident m.[i] && m.[i + 1] = '!' && delimiter (i + 2))
        || go (i + 1))
  in
  go 0

(* A channel send inside the initializer, whose
   [Result] the bare [_] form deliberately ignores
   when the receiver may already be gone. *)
let has_send occurrence =
  let compact =
    remove_spaces (mask (initializer_text occurrence))
  in
  contains compact ".send(" || contains compact ".try_send("
  || contains compact ".blocking_send("
  || contains compact ".send_"

let has_clone occurrence =
  contains (remove_spaces (mask (initializer_text occurrence))) ".clone("

let count_where pred occurrences =
  List.length (List.filter pred occurrences)

let count_pattern_kind name occurrences =
  count_where (fun o -> o.pattern_kind = name) occurrences

let count_init_kind name occurrences =
  count_where (fun o -> o.init_kind = name) occurrences

let count_context name occurrences =
  count_where (fun o -> o.context = name) occurrences

let count_terminator name occurrences =
  count_where (fun o -> o.terminator = name) occurrences

let count_test_source occurrences =
  count_where is_test_source occurrences

let count_single_line occurrences =
  count_where is_single_line occurrences

let count_mutable occurrences = count_where is_mutable occurrences

let count_immediate_drop occurrences =
  count_where is_underscore occurrences

let count_scope_hold occurrences =
  count_where holds_until_scope_end occurrences

let count_guard_like_name occurrences =
  count_where is_guard_like_name occurrences

let count_with_await occurrences = count_where has_await occurrences

let count_with_question_mark occurrences =
  count_where has_question_mark occurrences

let count_with_macro occurrences = count_where has_macro occurrences

let count_with_send occurrences = count_where has_send occurrences

let count_with_clone occurrences = count_where has_clone occurrences

(* Every registry [init_kind] agrees with the head
   form derived from the bodied text. *)
let count_init_kind_agree occurrences =
  count_where (fun o -> init_kind o = o.init_kind) occurrences

let find ~source ~line occurrences =
  List.find_opt
    (fun o -> o.source = source && o.line = line)
    occurrences
