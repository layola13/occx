(* Completeness round 46 (2026-12-25), protocol line:
   inherent-method body if semantics,
   protocol/rollout/state cluster.  The if lens of
   the round-38 body occurrence census is bodied in
   part: the three core crates whole, 569 of the
   840 occurrences in 274 bodies over 66 files
   (protocol 211, rollout 127, state 231;
   permissions.rs 71 and recorder.rs 60 lead, the
   busiest body ThreadMetadata::diff_fields
   branches 32 times), registered verbatim as the
   if head in codex_inherent_body_if_registry.ml
   and counted in codex_inherent_body_if_census.ml.
   With the macro (324), loop/transfer (659),
   effect (569), match (366), state-question (642)
   and let (1,738) clusters bodied, the primary
   body occurrences remaining are 590 of 5,457
   (if 271, question 319), a raw occurrence sum
   across lenses with no equivalent deduction for
   already-bodied asserts; the secondary
   overlapping lenses stay registered, never added
   in.

   Corpus shape, audited occurrence by occurrence.
   Context: if 517, else_if 11, match_guard 33,
   matches_guard 8 -- 41 occurrences are pattern
   guards, where the [if] introduces no branch of
   its own but gates a match arm (33, head ending
   at the fat arrow) or a matches! pattern (8,
   head ending at the closing paren); the other
   528 heads end at the then-block brace.  Branch:
   no_else 445, else_block 72, else_if 11 (every
   else-if is the branch of the if before it, so
   the two 11s are the same chain links seen from
   both sides), guard_arm 33, guard_macro 8.  The
   else secondary lens closes exactly over the
   cluster: its 161 occurrences are the 72 else
   blocks, the 11 else-ifs and the 78 let-else
   else blocks bodied in rounds 43 and 45 (56
   protocol/rollout, 22 state), nothing else.
   Condition: comparison 135 (== 60, != 50, a bare
   angle 16, >= 7, <= 2; a top-level operator
   outranks the call or field it compares),
   let 111, method_call 109 (callees led by
   is_empty 28, is_some_and 14, is_some 12,
   is_none 8), logic 79 (&& and || over
   comparisons and calls, one head mixing both),
   negation 54 (seven of them [!matches!], two
   negating a parenthesised range contains),
   let_chain 29, path 18, call 11, field 9,
   macro 8 (matches! 6, cfg! 2) and question 6
   (the condition itself propagates: three plain
   [?] and three [.await?], all in state).  The
   let conditions reconcile with the secondary
   lenses only when read carefully: let and
   let_chain together are 140 heads carrying a
   let segment, but the if_let lens registers 130,
   because it counts a head that opens [if let]
   (111 let, 19 let_chain opening with the let)
   and misses the 10 chains whose let follows a
   boolean conjunct (if self.success() && let
   Some(..) = ..), one of those in a match guard
   (if role == "user" && let Self::Unavailable(..)
   = self).  Chains run to two segments 22 times
   and three 7 times; 22 carry one let segment
   and 7 carry two.  36 heads contain an await
   and 33 a [?] somewhere inside the condition,
   each its own occurrence in its own lens.  No
   literal, parenthesised or other condition
   occurs: every condition is one of the eleven
   forms above.

   This module is the semantic home for the
   cluster.  The evaluation model: the condition
   is evaluated once, left to right; a let segment
   binds only if its pattern matches, and its
   bindings live in the then branch (and in later
   chain segments) but not in the else branch; &&
   and || short-circuit, so a later segment --
   let or boolean -- runs only when every earlier
   segment held (for &&) or none did (for ||); a
   true condition runs the then block, a false
   one the else block or the else-if chain link,
   or nothing when there is no else; a guard
   condition runs after its pattern has matched
   and only decides whether the arm is taken, so
   a false guard falls through to the next arm
   rather than to an else.  A question condition
   propagates out of the enclosing function
   before any branch is chosen.  The parser below
   classifies every registered head; it reuses the
   let rounds' literal masking and top-level
   tracking and round 45's bare-angle comparison
   (a turbofish is never a comparison), with the
   guard terminators and the let-after-conjunct
   chain as the shapes earlier lenses had not
   had to name.  The absent forms are classified
   too, and pinning them caught two ordering
   deviations in this parser before registration
   closed: [if true] read as a path and
   [if (ready)] as a call, because the path and
   trailing-call branches ran first -- here a
   literal outranks a path, and a condition whose
   opening paren matches its closing one is
   parenthesised, while [(self.is_cancelled)()]
   stays a call.

   ococ overlap registered only; nothing reused. *)

module Let = Codex_inherent_body_let_surface
module State = Codex_inherent_body_let_state_surface

let trim = Let.trim
let mask_literals = Let.mask_literals
let top_level = Let.top_level
let word_at = Let.word_at
let contains_word = Let.contains_word
let ends_with = Let.ends_with

(* ---------- keyword and branch ---------- *)

type keyword =
  | If
  | Else_if
  | Match_guard
  | Matches_guard

let keyword_of_name = function
  | "if" -> Some If
  | "else_if" -> Some Else_if
  | "match_guard" -> Some Match_guard
  | "matches_guard" -> Some Matches_guard
  | _ -> None

let keyword_name = function
  | If -> "if"
  | Else_if -> "else_if"
  | Match_guard -> "match_guard"
  | Matches_guard -> "matches_guard"

let is_guard = function
  | Match_guard | Matches_guard -> true
  | If | Else_if -> false

type branch =
  | No_else
  | Else_block
  | Else_if_branch
  | Guard_arm
  | Guard_macro

let branch_of_name = function
  | "no_else" -> Some No_else
  | "else_block" -> Some Else_block
  | "else_if" -> Some Else_if_branch
  | "guard_arm" -> Some Guard_arm
  | "guard_macro" -> Some Guard_macro
  | _ -> None

let branch_name = function
  | No_else -> "no_else"
  | Else_block -> "else_block"
  | Else_if_branch -> "else_if"
  | Guard_arm -> "guard_arm"
  | Guard_macro -> "guard_macro"

let has_else_branch = function
  | Else_block | Else_if_branch -> true
  | No_else | Guard_arm | Guard_macro -> false

(* ---------- condition parsing ---------- *)

(* The condition is the head past the [if] keyword,
   trimmed; the terminator was excluded at
   registration, so nothing follows it. *)
let condition_of text =
  let t = trim text in
  if Let.starts_with "if " t then
    trim (String.sub t 3 (String.length t - 3))
  else if t = "if" then ""
  else t

(* Top-level [&&] segments of the condition, in
   order.  A let chain is a condition one of whose
   segments is a let, wherever it sits; the
   if_let secondary lens sees only a chain whose
   first segment is the let. *)
let segments_of text =
  let cond = condition_of text in
  let masked = mask_literals cond in
  let top = top_level masked in
  let n = String.length masked in
  let rec go start i acc =
    if i >= n then
      List.rev (trim (String.sub cond start (n - start)) :: acc)
    else if top.(i) && Let.starts_with_at masked i "&&"
    then
      go (i + 2) (i + 2)
        (trim (String.sub cond start (i - start)) :: acc)
    else go start (i + 1) acc
  in
  go 0 0 []

let segment_is_let segment = Let.head_word segment = "let"

let let_segment_count text =
  List.fold_left
    (fun acc segment ->
      if segment_is_let segment then acc + 1 else acc)
    0 (segments_of text)

let chain_length text = List.length (segments_of text)

let opens_with_let text =
  match segments_of text with
  | first :: _ -> segment_is_let first
  | [] -> false

let has_top_op cond ops =
  let masked = mask_literals cond in
  let top = top_level masked in
  let n = String.length masked in
  let rec go i =
    if i >= n then false
    else if
      top.(i)
      && List.exists (Let.starts_with_at masked i) ops
    then true
    else go (i + 1)
  in
  go 0

let has_top_logic cond = has_top_op cond [ "&&"; "||" ]

let has_top_comparison cond =
  has_top_op cond [ "=="; "!="; "<="; ">=" ]
  || State.has_angle_comparison cond

(* A path or bare identifier: ident segments joined
   by [::], nothing else. *)
let is_path_text s =
  let n = String.length s in
  let rec go i expect_ident =
    if i >= n then not expect_ident
    else if expect_ident then
      let word = word_at s i in
      if word = "" then false
      else go (i + String.length word) false
    else if Let.starts_with_at s i "::" then go (i + 2) true
    else false
  in
  n > 0 && go 0 true

(* The macro a condition opens with, path included,
   or empty: an ident path followed by [!] and a
   delimiter. *)
let macro_name_of text =
  let cond = condition_of text in
  let n = String.length cond in
  let rec path_end i =
    let word = word_at cond i in
    if word = "" then -1
    else
      let j = i + String.length word in
      if Let.starts_with_at cond j "::" then path_end (j + 2)
      else j
  in
  let j = path_end 0 in
  if
    j > 0 && j + 1 < n && cond.[j] = '!'
    && (cond.[j + 1] = '(' || cond.[j + 1] = '['
        || cond.[j + 1] = '{')
  then String.sub cond 0 j
  else ""

(* Index of the [(] matching the final [)] of a
   masked condition, or -1. *)
let matching_open_paren masked =
  let n = String.length masked in
  let rec go i depth =
    if i < 0 then -1
    else if masked.[i] = ')' then go (i - 1) (depth + 1)
    else if masked.[i] = '(' then
      if depth = 1 then i else go (i - 1) (depth - 1)
    else go (i - 1) depth
  in
  if n > 0 && masked.[n - 1] = ')' then go (n - 1) 0 else -1

(* The callee of a condition that ends in a call:
   the identifier before the matching open paren,
   empty when the callee is a parenthesised
   expression. *)
let callee_name text =
  let cond = condition_of text in
  let masked = mask_literals cond in
  let open_index = matching_open_paren masked in
  if open_index < 0 then ""
  else
    let rec back i =
      if i >= 0 && masked.[i] = ' ' then back (i - 1)
      else i
    in
    let stop = back (open_index - 1) in
    let rec start i =
      if i >= 0 && Let.is_ident_char masked.[i] then
        start (i - 1)
      else i + 1
    in
    let first = start stop in
    if stop < first then ""
    else String.sub cond first (stop - first + 1)

let is_method_call cond =
  let masked = mask_literals cond in
  let open_index = matching_open_paren masked in
  if open_index < 0 then false
  else
    let rec back i =
      if i >= 0 && masked.[i] = ' ' then back (i - 1)
      else i
    in
    let stop = back (open_index - 1) in
    let rec start i =
      if i >= 0 && Let.is_ident_char masked.[i] then
        start (i - 1)
      else i + 1
    in
    let first = start stop in
    first >= 2 && masked.[first - 1] = '.'
    && masked.[first - 2] <> '.'

let ends_with_field cond =
  let n = String.length cond in
  let rec start i =
    if i >= 0 && Let.is_ident_char cond.[i] then start (i - 1)
    else i + 1
  in
  let first = start (n - 1) in
  first < n && first >= 2 && cond.[first - 1] = '.'
  && cond.[first - 2] <> '.'

(* Condition classification, in priority order: a
   let segment anywhere makes a let or let chain;
   then top-level logic, then a top-level
   comparison (bare angles included, turbofish
   excluded), then negation, a macro head, a
   propagating [?], a trailing call (method when
   the callee is dotted), a path, a field read,
   and the literal/parenthesised/other forms no
   head in this cluster takes. *)
let condition_form_name text =
  let cond = condition_of text in
  if let_segment_count text > 0 then
    if chain_length text > 1 then "let_chain" else "let"
  else if has_top_logic cond then "logic"
  else if has_top_comparison cond then "comparison"
  else if Let.starts_with "!" cond then "negation"
  else if macro_name_of text <> "" then "macro"
  else if ends_with "?" cond then "question"
  else if
    cond = "true" || cond = "false"
    || (String.length cond > 0
        && cond.[0] >= '0' && cond.[0] <= '9')
    || Let.starts_with "\"" cond
  then "literal"
  else if
    Let.starts_with "(" cond && ends_with ")" cond
    && matching_open_paren (mask_literals cond) = 0
  then "paren"
  else if ends_with ")" cond then
    if is_method_call cond then "method_call" else "call"
  else if is_path_text cond then "path"
  else if ends_with_field cond then "field"
  else "other"

(* ---------- evaluation model ---------- *)

type outcome =
  | Then_branch
  | Else_branch
  | Skipped
  | Guard_passed
  | Guard_failed

let outcome_name = function
  | Then_branch -> "then_branch"
  | Else_branch -> "else_branch"
  | Skipped -> "skipped"
  | Guard_passed -> "guard_passed"
  | Guard_failed -> "guard_failed"

(* One condition value against one branch shape: a
   guard never reaches an else, and a no-else if
   simply skips. *)
let eval_branch branch condition =
  match branch with
  | Guard_arm | Guard_macro ->
      if condition then Guard_passed else Guard_failed
  | No_else -> if condition then Then_branch else Skipped
  | Else_block | Else_if_branch ->
      if condition then Then_branch else Else_branch

(* Short-circuit conjunction over segment values,
   let segments included: the result and how many
   segments were evaluated. *)
let eval_and values =
  let rec go evaluated = function
    | [] -> (true, evaluated)
    | false :: _ -> (false, evaluated + 1)
    | true :: rest -> go (evaluated + 1) rest
  in
  go 0 values

let eval_or values =
  let rec go evaluated = function
    | [] -> (false, evaluated)
    | true :: _ -> (true, evaluated + 1)
    | false :: rest -> go (evaluated + 1) rest
  in
  go 0 values

let checks =
  [ ( "match guard comparison",
      condition_form_name "if is_glob" = "path"
      && condition_form_name
           "if err.kind() == io::ErrorKind::NotFound"
         = "comparison"
      && eval_branch Guard_arm false = Guard_failed
      && is_guard Match_guard );
    ( "matches guard call",
      condition_form_name "if has_workspace_root_rules(entries)"
      = "call"
      && callee_name "if has_workspace_root_rules(entries)"
         = "has_workspace_root_rules"
      && eval_branch Guard_macro true = Guard_passed );
    ( "guard let after conjunct",
      condition_form_name
        "if role == \"user\" && let Self::Unavailable(images) = self"
      = "let_chain"
      && let_segment_count
           "if role == \"user\" && let Self::Unavailable(images) = self"
         = 1
      && not
           (opens_with_let
              "if role == \"user\" && let Self::Unavailable(images) = self") );
    ( "chain let after boolean",
      condition_form_name
        "if self.success() && let Some(structured) = structured && is_json_fallback(block, structured)"
      = "let_chain"
      && chain_length
           "if self.success() && let Some(structured) = structured && is_json_fallback(block, structured)"
         = 3
      && opens_with_let
           "if let Some(meta) = &self.meta && meta.get(CHALLENGE).is_some()" );
    ( "two let segments",
      let_segment_count
        "if let Some(metadata) = self.internal_chat_message_metadata_passthrough_mut() && let Some(value) = metadata.get(CHALLENGE)"
      = 2
      && condition_form_name
           "if let Some(metadata) = self.internal_chat_message_metadata_passthrough_mut() && let Some(value) = metadata.get(CHALLENGE)"
         = "let_chain" );
    ( "struct pattern let",
      condition_form_name
        "if let UserInput::Text { text, text_elements, .. } = input"
      = "let"
      && chain_length
           "if let UserInput::Text { text, text_elements, .. } = input"
         = 1 );
    ( "unit variant let await question",
      condition_form_name
        "if let Recovery::Installed = replacement.resume(check_access).await?"
      = "let" );
    ( "comparison outranks call and field",
      condition_form_name "if reference == Self::ROOT"
      = "comparison"
      && condition_form_name "if units >= 0.0" = "comparison"
      && condition_form_name "if entries.len() > limit"
         = "comparison" );
    ( "turbofish is not comparison",
      condition_form_name
        "if row.try_get::<Option<String>, _>(\"parent_thread_id\").is_some()"
      = "method_call"
      && callee_name
           "if row.try_get::<Option<String>, _>(\"parent_thread_id\").is_some()"
         = "is_some" );
    ( "logic outranks comparison",
      condition_form_name
        "if mode == McpOutputMode::PreserveBoth && !content_items.is_empty()"
      = "logic"
      && condition_form_name
           "if turn_id.is_empty() || metadata.is_some_and(|metadata| !metadata.turn_id.is_empty())"
         = "logic" );
    ( "negation forms",
      condition_form_name
        "if !matches!(rebuilt.kind, FileSystemSandboxKind::Restricted)"
      = "negation"
      && condition_form_name
           "if !(1..=MAX_THREAD_ATTACHMENT_LIST_PAGE_SIZE).contains(&limit)"
         = "negation"
      && condition_form_name "if !self.is_empty()" = "negation" );
    ( "macro conditions",
      condition_form_name
        "if matches!(self.status, DynamicToolCallStatus::InProgress)"
      = "macro"
      && macro_name_of
           "if matches!(self.status, DynamicToolCallStatus::InProgress)"
         = "matches"
      && macro_name_of "if cfg!(target_os = \"macos\")" = "cfg" );
    ( "question condition propagates",
      condition_form_name
        "if tokio::fs::try_exists(self.sqlite.memories_v2_db_path()).await?"
      = "question"
      && condition_form_name
           "if self.backup_directory.try_exists()?"
         = "question"
      && condition_form_name
           "if regular_file_exists(&source)?"
         = "question" );
    ( "method call callees",
      condition_form_name "if self.is_root()" = "method_call"
      && callee_name "if self.is_root()" = "is_root"
      && condition_form_name
           "if network_approval_context.is_some()"
         = "method_call"
      && callee_name "if entries.is_empty()" = "is_empty" );
    ( "plain and parenthesised calls",
      condition_form_name "if optional_read(entry)" = "call"
      && condition_form_name "if (self.is_cancelled)()" = "call"
      && callee_name "if (self.is_cancelled)()" = "" );
    ( "path and field conditions",
      condition_form_name "if show_raw_agent_reasoning" = "path"
      && condition_form_name "if self.trigger_turn" = "field"
      && condition_form_name "if paths.has_ambiguous_root"
         = "field" );
    ( "literal in string is masked",
      condition_form_name "if role == \"user && admin\""
      = "comparison"
      && condition_form_name "if name.starts_with('/') "
         = "method_call" );
    ( "keyword and branch names",
      keyword_of_name "else_if" = Some Else_if
      && keyword_of_name "matches_guard" = Some Matches_guard
      && keyword_of_name "while" = None
      && branch_of_name "guard_arm" = Some Guard_arm
      && has_else_branch Else_if_branch
      && not (has_else_branch No_else)
      && keyword_name Match_guard = "match_guard"
      && branch_name Guard_macro = "guard_macro" );
    ( "branch outcomes",
      eval_branch No_else true = Then_branch
      && eval_branch No_else false = Skipped
      && eval_branch Else_block false = Else_branch
      && eval_branch Else_if_branch true = Then_branch
      && outcome_name Guard_failed = "guard_failed" );
    ( "short circuit counts",
      eval_and [ true; false; true ] = (false, 2)
      && eval_and [ true; true ] = (true, 2)
      && eval_or [ false; true; false ] = (true, 2)
      && eval_or [ false; false ] = (false, 2) );
    ( "condition extraction",
      condition_of "if let Some(prefix) = proposed_execpolicy_amendment"
      = "let Some(prefix) = proposed_execpolicy_amendment"
      && contains_word "await"
           "if let Err(err) = connection.close().await" );
    ( "absent forms still classify",
      condition_form_name "if true" = "literal"
      && condition_form_name "if (ready)" = "paren"
      && condition_form_name "if ready && let Some(x) = slot"
         = "let_chain"
      && eval_branch Guard_macro false = Guard_failed ) ]

let check_count = List.length checks
