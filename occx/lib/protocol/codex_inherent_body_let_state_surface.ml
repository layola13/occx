(* Completeness round 45 (2026-12-25), protocol line:
   inherent-method body let semantics, state cluster.
   The let lens is bodied whole: state, 628 of the
   1,738 occurrences in 157 bodies over 34 files
   (runtime/memories.rs 112, runtime/threads.rs 72,
   runtime/projects.rs 52, runtime/logs.rs 39,
   nfs_migration.rs 38, runtime.rs 37,
   runtime/thread_attachments.rs 36, sqlite.rs 32,
   runtime/goals.rs 31 and twenty-five smaller
   files), registered verbatim in
   codex_inherent_body_let_state_registry.ml and
   counted in
   codex_inherent_body_let_state_census.ml.  With
   round 43's protocol/rollout cluster (558) and
   round 44's residual cluster (552) the let lens
   is complete.  With the macro (324),
   loop/transfer (659), effect (569), match (366)
   and state-question (642) clusters bodied, the
   primary body occurrences remaining are 1,159 of
   5,457 (if 840, question 319), a raw occurrence
   sum across lenses with no equivalent deduction
   for already-bodied asserts; the secondary
   overlapping lenses stay registered, never added
   in.

   Corpus shape, audited occurrence by occurrence.
   Context: let_statement 550, if_let 51, let_else
   22, let_chain 5, while_let 0.  Patterns: ident
   537, tuple_variant 76 (Some 61, Err 12, Ok 3),
   tuple 9 (every one arity two: channel ends and
   pool pairs), struct_pattern 3, wildcard 2, path
   1.  The context/pattern agreement of rounds 43
   and 44 mostly holds -- a plain statement binds
   ident (537), tuple (9), wildcard (2) or an
   irrefutable struct_pattern (2: GoalUpdate and
   Stage1StartupClaimParams destructured whole),
   a refutable context binds tuple_variant (76)
   or struct_pattern (1:
   Stage1JobClaimOutcome::Claimed) -- with one
   audited exception new to this cluster: the one
   path pattern is a unit variant in an if-let
   (let Recovery::Installed =
   replacement.resume(check_access).await?,
   nfs_migration.rs), binding nothing and testing
   the variant alone.  The two wildcards are both
   awaited completion signals (let _ = rx.await;
   and a changed() wait in reclamation), evaluated
   and dropped at once.  No struct pattern carries
   a [..] rest -- all three name every field -- and
   3 patterns bind a mut inside (let (shutdown, mut
   receiver) and Some(mut metadata) twice).  Every
   let mut (108) and type annotation (42: String
   14, Option<i64> 8 and i64 7 lead, the sqlx
   try_get column types pinned at the binding) is
   on a plain statement, and the let_mut, if_let
   and while_let secondary lenses agree body for
   body.  The let_else secondary lens was again
   approximate and undercounts this cluster by 1
   (21 registered, 22 exact: the long awaited
   query in get_phase2_input_selection), now
   superseded by the exact count, not a production
   deviation.  Initializers: question 254 (149 of
   them [.await?] -- this is the async database
   cluster, and 233 registered texts contain an
   await somewhere) and await 21, method_call 163
   and call 86 (callees led by new 36, to_string
   22, timestamp 18 and rows_affected 13 over 83
   distinct names), ident 41, match 20, if 10,
   literal 7 (false and true flags, zero counters
   and one SQL status filter string), reference 6,
   unsafe_block 4 (the libsqlite3 FFI in
   nfs_migration), struct_literal 3, operator 3
   (an as cast and two rows_affected comparisons),
   async_block 2 (the typed anyhow::Result<bool>
   inspections), block 2 (the cfg-split same_file
   and DirBuilder blocks), field 2, closure 2,
   array 1 ([0u8; 20], the database header buffer)
   and macro 1 (matches!).  Continuations:
   semicolon 572, body_brace 46, chain_and 10 --
   eight chain_and are followed by a boolean
   conjunct (if let Ok(pass) = result && pass.
   outcome == ...) and three let chains follow a
   boolean conjunct (if has_memories_v2 && let
   Err(err) = ...), so chain_and and let_chain
   counts differ by design.  Of the 22 let-else
   else blocks, 17 head with or reach return (five
   after a rollback or commit await), 2 diverge by
   anyhow::bail! after a rollback, 1 breaks, 1
   continues and 1 diverges by unreachable!: every
   one diverges.  12 registered texts contain a
   further let inside the initializer or else
   block, each its own occurrence.

   This module is the semantic home for the
   cluster.  The site parser and evaluation model
   are round 43's
   (codex_inherent_body_let_surface.ml) with round
   44's tuple-initializer and unreachable! fixes
   (codex_inherent_body_let_residual_surface.ml):
   the initializer is evaluated once, then the
   pattern is matched; a statement pattern is
   irrefutable and always binds, a refutable
   context binds only on a match and otherwise
   skips the branch, ends the loop, short-circuits
   the chain or runs the diverging else block.
   Two production deviations of that parser
   surfaced against this corpus and are fixed
   here, without touching the earlier registries
   or pins: a bare angle comparison was not an
   operator, so let deleted = sqlx::query(...)
   .execute(...).await?.rows_affected() > 0; was
   classified other (the parser knew >=, <=, == and
   != but had left < and > alone for fear of
   turbofish and generics) -- here a top-level
   single < or > with an operand before it is a
   comparison, while a [::<...>] turbofish is
   tracked by angle depth and never counts, and
   an if or match initializer keeps its form
   however its condition compares; and an else
   block diverging by anyhow::bail! (2 sites,
   after a transaction rollback) was not
   recognised as diverging -- here bail diverges
   alongside return, continue, break, unreachable!
   and panic!.

   ococ overlap registered only; nothing reused. *)

module Base = Codex_inherent_body_let_surface
module Let = Codex_inherent_body_let_residual_surface

type context = Let.context =
  | Let_statement
  | Let_else
  | If_let
  | While_let
  | Let_chain

let context_of_keyword = Let.context_of_keyword
let context_name = Let.context_name
let is_refutable_context = Let.is_refutable_context
let pattern_of = Let.pattern_of
let initializer_of = Let.initializer_of
let is_mut = Let.is_mut
let is_typed = Let.is_typed
let has_else = Let.has_else
let else_block_of = Let.else_block_of
let pattern_head = Let.pattern_head
let pattern_has_rest = Let.pattern_has_rest
let pattern_binds_mut = Let.pattern_binds_mut
let callee_name = Let.callee_name
let macro_name_of = Let.macro_name_of
let contains_word = Let.contains_word
let ends_with = Let.ends_with
let eval_context = Let.eval_context
let eval_chain = Let.eval_chain
let eval_while_let = Let.eval_while_let
let can_reassign = Let.can_reassign
let drops_immediately = Let.drops_immediately
let pattern_form_name = Let.pattern_form_name
let is_tuple_initializer = Let.is_tuple_initializer

type outcome = Let.outcome =
  | Bound
  | Skipped_branch
  | Loop_ended
  | Chain_short_circuit
  | Diverged_else

let outcome_name = Let.outcome_name

(* A top-level single [<] or [>] with an operand
   before it and an operand after it is a
   comparison.  A [::<...>] turbofish is tracked
   by angle depth so its brackets never count, and
   [<=], [>=], [<<], [>>], [->] and [=>] are not
   single angles.  The initializer is masked, so
   literals hold no angles. *)
let has_angle_comparison init =
  let n = String.length init in
  let top = Base.top_level init in
  let operand_before i =
    let rec go j =
      if j < 0 then false
      else if init.[j] = ' ' then go (j - 1)
      else
        Base.is_ident_char init.[j]
        || init.[j] = ')' || init.[j] = ']'
        || init.[j] = '}'
    in
    go (i - 1)
  in
  let operand_after i =
    let rec go j =
      if j >= n then false
      else if init.[j] = ' ' then go (j + 1)
      else
        Base.is_ident_char init.[j]
        || init.[j] = '(' || init.[j] = '&'
        || init.[j] = '-' || init.[j] = '!'
    in
    go (i + 1)
  in
  let rec scan i depth =
    if i >= n then false
    else if not top.(i) then scan (i + 1) depth
    else if depth = 0 && Base.starts_with_at init i "::<"
    then scan (i + 3) 1
    else if depth > 0 then
      if init.[i] = '<' then scan (i + 1) (depth + 1)
      else if init.[i] = '>' then scan (i + 1) (depth - 1)
      else scan (i + 1) depth
    else if
      (init.[i] = '<' || init.[i] = '>')
      && operand_before i && operand_after i
      && not (Base.starts_with_at init i "<=")
      && not (Base.starts_with_at init i ">=")
      && not (Base.starts_with_at init i "<<")
      && not (Base.starts_with_at init i ">>")
      && not (Base.starts_with_at init i "->")
      && not (Base.starts_with_at init i "=>")
      && (i = 0
          || (init.[i - 1] <> '-' && init.[i - 1] <> '='
              && init.[i - 1] <> '<' && init.[i - 1] <> '>'))
    then true
    else scan (i + 1) depth
  in
  scan 0 0

(* The round-44 form, with a bare angle comparison
   promoted to operator unless the initializer is
   a construct whose own condition or arms may
   compare: if, match, loop, unsafe and async
   blocks, closure and block keep their form, as
   does a tuple initializer. *)
let init_form_name text =
  let base = Let.init_form_name text in
  if
    List.mem base
      [ "tuple"; "if"; "match"; "loop"; "unsafe_block";
        "async_block"; "closure"; "block" ]
  then base
  else if has_angle_comparison (initializer_of text) then
    "operator"
  else base

(* The divergence an else block performs, by the
   first diverging keyword in it: return, continue,
   break, unreachable!, panic!, or the bail! the
   earlier parser did not know (anyhow::bail!
   returns an error from the enclosing function,
   so it diverges like return).  Empty when the
   block does not diverge, which a let-else block
   may not be. *)
let else_divergence_name text =
  let block = Base.mask_literals (else_block_of text) in
  let n = String.length block in
  let keywords =
    [ "return"; "continue"; "break"; "unreachable";
      "panic"; "bail" ]
  in
  let rec scan i =
    if i >= n then ""
    else
      let word = Base.word_at block i in
      if word = "" then scan (i + 1)
      else if List.mem word keywords then word
      else scan (i + String.length word)
  in
  scan 0

let else_diverges text = else_divergence_name text <> ""

let checks =
  [ ( "unit variant path if-let",
      pattern_form_name
        "let Recovery::Installed = replacement.resume(check_access).await?"
      = "path"
      && pattern_head
           "let Recovery::Installed = replacement.resume(check_access).await?"
         = "Recovery::Installed"
      && init_form_name
           "let Recovery::Installed = replacement.resume(check_access).await?"
         = "question" );
    ( "bare angle comparison is operator",
      init_form_name
        "let deleted = sqlx::query(\"DELETE FROM thread_sections WHERE id = ?\") .bind(id) .execute(&mut *tx) .await? .rows_affected() > 0;"
      = "operator"
      && init_form_name
           "let changed = query.execute(&mut *tx).await?.rows_affected() != 0;"
         = "operator"
      && init_form_name "let max_running_jobs = max_running_jobs as i64;"
         = "operator" );
    ( "turbofish angles are not comparisons",
      init_form_name
        "let Some(parent_thread_id) = row.try_get::<Option<String>, _>(\"parent_thread_id\")?"
      = "question"
      && init_form_name
           "let thread_ids: BTreeSet<&str> = entries.iter().collect();"
         = "method_call"
      && not
           (has_angle_comparison
              "row.try_get::<Option<String>, _>(\"parent_thread_id\")?") );
    ( "if initializer comparison keeps if form",
      init_form_name
        "let next_cursor = if threads.len() > limit { threads.pop(); None } else { None };"
      = "if"
      && not
           (has_else
              "let next_cursor = if threads.len() > limit { None } else { None };") );
    ( "bail else diverges after rollback",
      else_divergence_name
        "let Some(row) = row else { tx.rollback().await?; anyhow::bail!(\"idempotency key refers to deleted project: {idempotency_key}\"); };"
      = "bail"
      && else_diverges
           "let Some(row) = row else { tx.rollback().await?; anyhow::bail!(\"idempotency key refers to deleted project: {idempotency_key}\"); };"
      && pattern_form_name
           "let Some(row) = row else { tx.rollback().await?; anyhow::bail!(\"gone\"); };"
         = "tuple_variant" );
    ( "return and unreachable else",
      else_divergence_name
        "let Some(path) = self.legacy_logs_db_path() else { return Ok(None); };"
      = "return"
      && else_divergence_name
           "let Some(connection) = connection.as_mut() else { unreachable!(\"queue change-version connection was initialized\"); };"
         = "unreachable"
      && else_divergence_name
           "let Some(runtime) = runtime.upgrade() else { break; };"
         = "break" );
    ( "await and await-question initializers",
      init_form_name
        "let Err(error) = connection.close().await"
      = "await"
      && init_form_name
           "let Some(mut metadata) = self.get_thread(thread_id).await? else { return Ok(()); };"
         = "question"
      && pattern_binds_mut
           "let Some(mut metadata) = self.get_thread(thread_id).await? else { return Ok(()); };" );
    ( "unsafe block initializer",
      init_form_name
        "let methods = unsafe { (*file).pMethods };"
      = "unsafe_block"
      && pattern_form_name
           "let methods = unsafe { (*file).pMethods };"
         = "ident" );
    ( "typed async block initializer",
      init_form_name
        "let inspected: anyhow::Result<bool> = async { let status = unsafe { read() }; status };"
      = "async_block"
      && is_typed
           "let inspected: anyhow::Result<bool> = async { true };"
      && not
           (is_mut
              "let inspected: anyhow::Result<bool> = async { true };") );
    ( "wildcard await drops immediately",
      pattern_form_name "let _ = rx.await;" = "wildcard"
      && drops_immediately "let _ = rx.await;"
      && init_form_name "let _ = rx.await;" = "await"
      && drops_immediately
           "let _ = self.finished.clone().changed().await;" );
    ( "matches macro initializer",
      init_form_name
        "let create = matches!(access, Access::Create | Access::Export);"
      = "macro"
      && macro_name_of
           (initializer_of
              "let create = matches!(access, Access::Create | Access::Export);")
         = "matches" );
    ( "struct pattern statement names every field",
      pattern_form_name
        "let GoalUpdate { objective, status, token_budget, expected_goal_id, } = update;"
      = "struct_pattern"
      && pattern_head
           "let GoalUpdate { objective, status, token_budget, expected_goal_id, } = update;"
         = "GoalUpdate"
      && not
           (pattern_has_rest
              "let GoalUpdate { objective, status, token_budget, expected_goal_id, } = update;")
      && init_form_name
           "let GoalUpdate { objective, status, token_budget, expected_goal_id, } = update;"
         = "ident" );
    ( "struct pattern if-let",
      pattern_form_name
        "let Stage1JobClaimOutcome::Claimed { ownership_token } = self.try_claim_stage1_job(item.id).await?"
      = "struct_pattern"
      && pattern_head
           "let Stage1JobClaimOutcome::Claimed { ownership_token } = self.try_claim_stage1_job(item.id).await?"
         = "Stage1JobClaimOutcome::Claimed" );
    ( "tuple channel pattern binds mut inside",
      pattern_form_name
        "let (shutdown, mut receiver) = watch::channel(());"
      = "tuple"
      && pattern_binds_mut
           "let (shutdown, mut receiver) = watch::channel(());"
      && init_form_name
           "let (sender, receiver) = mpsc::channel(config.queue_capacity);"
         = "call"
      && callee_name
           "let (sender, receiver) = mpsc::channel(config.queue_capacity);"
         = "channel" );
    ( "typed try_get pins column type",
      is_typed "let status: String = row.try_get(\"status\")?;"
      && init_form_name
           "let status: String = row.try_get(\"status\")?;"
         = "question"
      && is_typed
           "let bytes: Option<Option<Vec<u8>>> = sqlx::query_scalar(\"SELECT 1\").fetch_one(&pool).await?;" );
    ( "mut statement reassignment",
      is_mut "let mut cleared = false;"
      && can_reassign "let mut cleared = false;"
      && init_form_name "let mut cleared = false;" = "literal"
      && init_form_name
           "let active_or_stopped_status_filter = \"status IN ('active', 'paused')\";"
         = "literal" );
    ( "closure and block initializers",
      init_form_name
        "let physical_parent = |path: &Path| { let parent = path.parent()?; Some(parent) };"
      = "closure"
      && init_form_name
           "let builder = { use std::os::unix::fs::DirBuilderExt; let mut builder = builder; builder.mode(0o700); builder };"
         = "block" );
    ( "array header buffer",
      init_form_name "let mut header = [0u8; 20];" = "array"
      && is_mut "let mut header = [0u8; 20];" );
    ( "field and struct literal initializers",
      init_form_name "let thread_id = metadata.id;" = "field"
      && init_form_name
           "let section = ThreadSection { id: Uuid::now_v7().to_string(), name: name.to_string(), appearance, };"
         = "struct_literal"
      && init_form_name
           "let Some(limit) = query.limit"
         = "field" );
    ( "context of keyword",
      context_of_keyword "let_statement" = Some Let_statement
      && context_of_keyword "let_else" = Some Let_else
      && context_of_keyword "if_let" = Some If_let
      && context_of_keyword "let_chain" = Some Let_chain
      && context_of_keyword "while_let" = Some While_let
      && is_refutable_context Let_chain
      && not (is_refutable_context Let_statement) );
    ( "statement and branch outcomes",
      eval_context Let_statement true = Bound
      && eval_context If_let false = Skipped_branch
      && eval_context Let_else false = Diverged_else
      && eval_context Let_chain false = Chain_short_circuit );
    ( "chain and form names",
      eval_chain [ true; false; true ]
      = (Chain_short_circuit, 2)
      && eval_while_let [ true; false ] = 1
      && pattern_form_name
           "let Recovery::Installed = replacement.resume(check_access).await?"
         = "path"
      && init_form_name "let deleted = query.execute().await?.rows_affected() > 0;"
         = "operator"
      && context_name Let_else = "let_else"
      && outcome_name Diverged_else = "diverged_else"
      && else_divergence_name
           "let Some(x) = slot else { anyhow::bail!(\"empty\"); };"
         = "bail" ) ]

let check_count = List.length checks
