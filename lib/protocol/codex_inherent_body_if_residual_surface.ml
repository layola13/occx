(* Completeness round 47 (2026-12-25), protocol line:
   inherent-method body if semantics, residual
   cluster.  The if lens of the round-38 body
   occurrence census is bodied whole: round 46's
   core cluster (569) plus this residual cluster,
   271 occurrences in 128 bodies over 30 files
   (app-server-protocol 118, utils/path-uri 80,
   history 44, prompts 13, utils/absolute-path 8,
   utils/json-equality 4, utils/model-facing-id
   4; thread_history.rs 76, utils/path-uri lib.rs
   49, live_thread_projection.rs 22,
   retained_context.rs 21; the busiest body
   PathUri::join branches 12 times), registered
   verbatim as the if head in
   codex_inherent_body_if_residual_registry.ml and
   counted in
   codex_inherent_body_if_residual_census.ml.
   With the question residual cluster bodied in
   the same round, the primary body occurrences
   remaining are 0 of 5,457: macro 324,
   loop/transfer 659, effect 569, match 366,
   question 961, let 1,738 and if 840 are all
   bodied, a raw occurrence sum across lenses
   with no equivalent deduction for already-bodied
   asserts; the secondary overlapping lenses stay
   registered, never added in.

   Corpus shape, audited occurrence by occurrence.
   Context: if 238, else_if 14, match_guard 13,
   matches_guard 6 -- 19 pattern guards, against
   the core cluster's 41.  Branch: no_else 194,
   else_block 44, else_if 14, guard_arm 13,
   guard_macro 6.  The else secondary lens closes
   exactly over the residual crates: its 97
   occurrences are the 44 else blocks, the 14
   else-ifs and the 39 let-else else blocks of
   the round-44 residual let cluster, nothing
   else; with round 46's 161 the whole-lens else
   count is 258, the round-38 census figure.
   Condition: let 71, logic 47 (22 &&-only, 18
   ||-only, 7 mixing both -- the core cluster had
   one mixed head), method_call 44 (callees led
   by is_empty 12, is_some 11, any 5), comparison
   41 (== 20, != 16, a bare angle 2, >= 2,
   <= 1), path 20, let_chain 18, negation 17
   (one [!matches!], over a byte-slice pattern),
   macro 7 (matches! 4, cfg! 3), field 3, call 2
   (both contains_glob_metacharacter) and deref
   1.  The deref head, [if *network_access] in
   SandboxPolicy::permission_profile, is the one
   condition form neither cluster's earlier
   parser named: round 46's classifier read it as
   other, because a leading [*] matched no branch.
   That is a production deviation, fixed here
   without touching round 46's registry or pins:
   a condition the core parser leaves as other
   and that opens with [*] is a deref, while a
   deref inside a comparison or a call keeps that
   form, as the pins below show.  No literal,
   parenthesised, question or other condition
   occurs: the 4 heads containing a [?] carry it
   inside a let initializer, a matches! scrutinee
   or a logic segment, never as the condition's
   own form, and no head contains an await --
   these crates' inherent bodies are synchronous
   projection and path code, where the core
   cluster's 36 await heads were state's async
   database work.  Let conditions reconcile as in
   round 46: let and let_chain together are 89
   heads carrying a let segment, but the if_let
   secondary lens registers 81, the heads opening
   [if let], missing the 8 chains whose let
   follows a boolean conjunct.  Chains run longer
   than the core cluster's: two segments 7 times,
   three 7, four 3 and five once (the
   thread_history turn-item chain, three of its
   segments lets), carrying one let segment 11
   times, two 3, three 3 and four once (the
   json-equality structured-content chain, every
   segment a let).  One chain opens with a cfg!
   macro segment before its let.

   This module is the semantic home for the
   cluster.  The evaluation model is round 46's,
   reused whole: the condition is evaluated once,
   left to right; a let segment binds only if its
   pattern matches, and its bindings live in the
   then branch and later chain segments, not the
   else; && and || short-circuit; a guard decides
   its arm and falls through on false, never to
   an else.  The deref condition reads through
   the reference once, before any branch, and
   binds nothing.  The parser below delegates to
   round 46's classifier and adds the deref form;
   the absent forms are classified too.

   ococ overlap registered only; nothing reused. *)

module Core = Codex_inherent_body_if_surface
module Let = Codex_inherent_body_let_surface

let trim = Core.trim
let condition_of = Core.condition_of
let segments_of = Core.segments_of
let let_segment_count = Core.let_segment_count
let chain_length = Core.chain_length
let opens_with_let = Core.opens_with_let
let macro_name_of = Core.macro_name_of
let callee_name = Core.callee_name
let contains_word = Core.contains_word
let keyword_of_name = Core.keyword_of_name
let keyword_name = Core.keyword_name
let is_guard = Core.is_guard
let branch_of_name = Core.branch_of_name
let branch_name = Core.branch_name
let has_else_branch = Core.has_else_branch
let eval_branch = Core.eval_branch
let eval_and = Core.eval_and
let eval_or = Core.eval_or
let outcome_name = Core.outcome_name

(* Condition classification: round 46's parser,
   with the deref form it read as other named
   here.  A deref that is compared, called or
   chained keeps the form the core parser gives
   it; only a bare deref condition is deref. *)
let condition_form_name text =
  let core = Core.condition_form_name text in
  if core = "other" && Let.starts_with "*" (condition_of text)
  then "deref"
  else core

let is_deref_condition text =
  condition_form_name text = "deref"

let checks =
  [ ( "deref condition named",
      condition_form_name "if *network_access" = "deref"
      && is_deref_condition "if *network_access"
      && Core.condition_form_name "if *network_access" = "other" );
    ( "deref inside comparison keeps form",
      condition_form_name "if *latest > order" = "comparison"
      && condition_form_name "if *separator == b'/'"
         = "comparison"
      && not (is_deref_condition "if *latest > order") );
    ( "let after conjunct chain",
      condition_form_name
        "if entry.turn_id == turn.turn.id && let Some(item) = turn.item_mut(id) && result.as_ref() == Some(saved)"
      = "let_chain"
      && chain_length
           "if entry.turn_id == turn.turn.id && let Some(item) = turn.item_mut(id) && result.as_ref() == Some(saved)"
         = 3
      && let_segment_count
           "if entry.turn_id == turn.turn.id && let Some(item) = turn.item_mut(id) && result.as_ref() == Some(saved)"
         = 1
      && not
           (opens_with_let
              "if entry.turn_id == turn.turn.id && let Some(item) = turn.item_mut(id)") );
    ( "all let chain",
      let_segment_count
        "if let Some(blocks) = structured[\"content\"].as_array() && let Some(is_error) = structured[\"isError\"].as_bool()"
      = 2
      && opens_with_let
           "if let Some(blocks) = structured[\"content\"].as_array() && let Some(is_error) = structured[\"isError\"].as_bool()" );
    ( "cfg macro segment before let",
      condition_form_name
        "if cfg!(windows) && let Some(rest) = rest.strip_prefix('~')"
      = "let_chain"
      && chain_length
           "if cfg!(windows) && let Some(rest) = rest.strip_prefix('~')"
         = 2 );
    ( "let after boolean conjuncts",
      condition_form_name
        "if message.complete && message.origin == crate::UserInputOrigin::Heartbeat && let Some(current) = crate::Heartbeat::parse(&message.text)"
      = "let_chain"
      && not
           (opens_with_let
              "if message.complete && let Some(current) = slot") );
    ( "mixed logic head",
      condition_form_name
        "if self.infer_path_convention() != Some(PathConvention::Windows) || self.opaque_fallback_bytes().is_some()"
      = "logic"
      && condition_form_name
           "if windows && drive.is_ascii_alphabetic()"
         = "logic" );
    ( "match guard forms",
      condition_form_name "if is_windows" = "path"
      && condition_form_name
           "if meta.meta.id == resumed.conversation_id"
         = "comparison"
      && condition_form_name "if !notification.will_retry"
         = "negation"
      && eval_branch Core.Guard_arm false = Core.Guard_failed );
    ( "matches guard forms",
      condition_form_name "if drive.is_ascii_alphabetic()"
      = "method_call"
      && callee_name "if drive.is_ascii_alphabetic()"
         = "is_ascii_alphabetic"
      && condition_form_name
           "if a.is_ascii_hexdigit() && b.is_ascii_hexdigit()"
         = "logic"
      && eval_branch Core.Guard_macro true = Core.Guard_passed );
    ( "negated matches over byte pattern",
      condition_form_name
        "if !matches!(rest, [b'\\\\' | b'/', ..])"
      = "negation" );
    ( "macro conditions",
      condition_form_name "if matches!(convention, PathConvention::Posix)"
      = "macro"
      && macro_name_of "if matches!(convention, PathConvention::Posix)"
         = "matches"
      && macro_name_of "if cfg!(target_os = \"macos\")" = "cfg" );
    ( "question inside let initializer",
      condition_form_name "if let Some(id) = map.lookup(&self.key)?"
      = "let"
      && condition_form_name
           "if matches!(convention.path_segments(path).next_back()?, \"\" | \".\" | \"..\")"
         = "macro" );
    ( "method call callees",
      condition_form_name "if entries.is_empty()" = "method_call"
      && callee_name "if entries.is_empty()" = "is_empty"
      && condition_form_name "if self.current_turn.is_some()"
         = "method_call"
      && callee_name "if items.iter().any(|item| item.done)" = "any" );
    ( "plain call condition",
      condition_form_name "if contains_glob_metacharacter(input)"
      = "call"
      && callee_name "if contains_glob_metacharacter(input)"
         = "contains_glob_metacharacter" );
    ( "path and field conditions",
      condition_form_name "if inherited" = "path"
      && condition_form_name "if has_complete_image_order" = "path"
      && condition_form_name "if self.inherited" = "field"
      && condition_form_name "if payload.success" = "field" );
    ( "comparison operators",
      condition_form_name "if path_convention == convention"
      = "comparison"
      && condition_form_name "if error.kind() != io::ErrorKind::NotFound"
         = "comparison"
      && condition_form_name "if depth >= limit" = "comparison"
      && condition_form_name "if depth <= limit" = "comparison" );
    ( "struct pattern let chain",
      condition_form_name
        "if let ThreadItemPayload::McpToolCall { id, status: McpToolCallStatus::Completed, .. } = &entry.item.payload && id == turn.id"
      = "let_chain"
      && chain_length
           "if let ThreadItemPayload::McpToolCall { id, status: McpToolCallStatus::Completed, .. } = &entry.item.payload && id == turn.id"
         = 2 );
    ( "keyword and branch names",
      keyword_of_name "else_if" = Some Core.Else_if
      && keyword_of_name "matches_guard" = Some Core.Matches_guard
      && is_guard Core.Match_guard
      && branch_of_name "guard_macro" = Some Core.Guard_macro
      && has_else_branch Core.Else_block
      && not (has_else_branch Core.Guard_arm)
      && keyword_name Core.If = "if"
      && branch_name Core.No_else = "no_else" );
    ( "branch outcomes",
      eval_branch Core.No_else true = Core.Then_branch
      && eval_branch Core.No_else false = Core.Skipped
      && eval_branch Core.Else_if_branch false = Core.Else_branch
      && outcome_name Core.Guard_passed = "guard_passed" );
    ( "short circuit counts",
      eval_and [ true; true; false; true ] = (false, 3)
      && eval_and [ true; true; true; true; true ] = (true, 5)
      && eval_or [ false; false; true ] = (true, 3) );
    ( "condition extraction and await absence shape",
      condition_of "if *network_access" = "*network_access"
      && not (contains_word "await" "if *network_access")
      && contains_word "matches" "if matches!(x, Some(_))" );
    ( "absent forms still classify",
      condition_form_name "if true" = "literal"
      && condition_form_name "if (ready)" = "paren"
      && condition_form_name "if ready.await?" = "question"
      && condition_form_name "if *ready" = "deref" ) ]

let check_count = List.length checks
