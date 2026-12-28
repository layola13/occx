(* Completeness round 44 (2026-12-25), protocol line:
   inherent-method body let semantics, residual
   cluster.  The let lens is bodied further: every
   remaining crate except state, 552 of the 1,738
   occurrences (app-server-protocol 264,
   utils/path-uri 108, history 85, prompts 48,
   utils/json-equality 17, utils/absolute-path 15,
   utils/model-facing-id 14, utils/output-truncation
   1) in 174 bodies, registered verbatim in
   codex_inherent_body_let_residual_registry.ml and
   counted in
   codex_inherent_body_let_residual_census.ml.  With
   round 43's protocol/rollout cluster (558) the let
   lens is bodied except state (628).  With the
   macro (324), loop/transfer (659), effect (569),
   match (366) and state-question (642) clusters
   bodied, the primary body occurrences remaining
   are 1,787 of 5,457 (let 628, if 840, question
   319), a raw occurrence sum across lenses with no
   equivalent deduction for already-bodied asserts;
   the secondary overlapping lenses stay registered,
   never added in.

   Corpus shape, audited occurrence by occurrence.
   Context: let_statement 412, if_let 81, let_chain
   20, let_else 39, while_let 0 -- no while-let and
   no await initializer anywhere in this cluster
   (the await lens over these crates is 0; these
   are the synchronous projection, path and prompt
   bodies).  Patterns: ident 387, tuple_variant 118
   (Some 105, Ok 6, Self::Resumed 2), tuple 23
   (arity two 19, three 4), struct_pattern 20
   (ResponseItem::Message and
   ThreadItemPayload::Reasoning 3 each), slice 3,
   wildcard 1.  The context/pattern agreement of
   round 43 mostly holds -- refutable contexts bind
   tuple_variant (117) or struct_pattern (19) --
   with three audited exceptions the earlier cluster
   did not have: the three slice patterns are all
   let-else (let [ContentItem::InputText { text }]
   = content.as_slice() else { return None; },
   history heartbeat and lib, twice), one if-let
   binds a refutable tuple (let (Some(path), None)
   = (foreign, &image.saved_path_uri), item.rs),
   and two plain statements bind variant patterns
   that are irrefutable for their types (let
   Key(key) = keys.next()?.ok()?, the json-equality
   newtype, and let CoreRealtimeItem { .. } = item,
   a single-variant struct).  The one wildcard is
   let _ = params; -- a parameter accepted and
   dropped at once.  17 struct patterns carry a
   [..] rest and 3 patterns bind a mut inside
   (let (mut left, mut right), Some(mut
   path_segments), Ok(mut segments)).  Every let
   mut (58) and type annotation (7: Vec, String and
   usize pins) is on a plain statement, and the
   let_mut, if_let and while_let secondary lenses
   agree body for body.  The let_else secondary
   lens was again approximate and undercounts this
   cluster by 15 (24 registered, 39 exact: the
   slice and struct let-elses and long initializers
   its pattern missed, concentrated in history and
   thread_history), now superseded by the exact
   count, not a production deviation.
   Initializers: method_call 220 and call 92
   (callees led by and_then 16, collect 12, new 11,
   unwrap_or 10 over 129 distinct names), question
   63 (utils/path-uri 28 of them), ident 32,
   reference 27, match 24, if 22, struct_literal
   19, operator 15, macro 8 (matches 4, json 2, vec
   and format 1 each), closure 7, block 7 (the
   cfg-split path_bytes blocks of path-uri and the
   existing_item_change blocks of thread_history,
   each a block whose tail value is bound), field
   6, literal 6, tuple 3, array 1.  Continuations:
   semicolon 451, body_brace 79, chain_and 22 --
   four chain_and are followed by a boolean
   conjunct (if let Some(turn) = .. && !turn.
   opened_explicitly) and two let chains follow a
   boolean conjunct, so chain_and and let_chain
   counts differ by design.  Of the 39 let-else
   else blocks, 30 head with return, 5 reach
   continue (one after assigning), 1 breaks and 3
   diverge by unreachable! -- every one diverges.
   23 registered texts contain a further let inside
   the initializer or else block, each its own
   occurrence.

   This module is the semantic home for the cluster.
   The site parser and evaluation model are round
   43's (codex_inherent_body_let_surface.ml): the
   initializer is evaluated once, then the pattern
   is matched; a statement pattern is irrefutable
   and always binds, a refutable context binds only
   on a match and otherwise skips the branch, ends
   the loop, short-circuits the chain or runs the
   diverging else block.  Two production deviations
   of that parser surfaced against this corpus and
   are fixed here, without touching round 43's
   registry or pins: a tuple initializer
   ((self.members(), other.members()), 3 sites) was
   classified other because the call branch claimed
   every initializer ending in [)] before the tuple
   branch could run -- here a parenthesised
   initializer with a top-level comma spanning the
   whole initializer is a tuple; and an else block
   diverging by unreachable! (3 sites) was not
   recognised as diverging, since only return,
   continue and break were known -- here
   unreachable! and panic! diverge too, and the
   else block's divergence is named.

   ococ overlap registered only; nothing reused. *)

module Let = Codex_inherent_body_let_surface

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

type outcome = Let.outcome =
  | Bound
  | Skipped_branch
  | Loop_ended
  | Chain_short_circuit
  | Diverged_else

let outcome_name = Let.outcome_name

let pattern_form_name text =
  Let.pattern_form_name (Let.pattern_form text)

(* A parenthesised initializer spanning the whole
   initializer with a top-level comma is a tuple
   value, not a call: the round-43 parser's call
   branch claimed it first and reported other.
   A parenthesised single expression keeps the
   base classification. *)
let is_tuple_initializer text =
  let init = initializer_of text in
  let n = String.length init in
  n >= 2
  && init.[0] = '('
  && Let.matching_delim init 0 = n - 1
  &&
  (* a comma at paren depth one, outside any nested
     delimiter, separates tuple elements *)
  let rec go i paren bracket brace =
    if i >= n then false
    else
      match init.[i] with
      | '(' -> go (i + 1) (paren + 1) bracket brace
      | ')' -> go (i + 1) (paren - 1) bracket brace
      | '[' -> go (i + 1) paren (bracket + 1) brace
      | ']' -> go (i + 1) paren (bracket - 1) brace
      | '{' -> go (i + 1) paren bracket (brace + 1)
      | '}' -> go (i + 1) paren bracket (brace - 1)
      | ',' when paren = 1 && bracket = 0 && brace = 0 ->
          true
      | _ -> go (i + 1) paren bracket brace
  in
  go 0 0 0 0

let init_form_name text =
  if is_tuple_initializer text then "tuple"
  else Let.init_form_name (Let.init_form text)

(* The divergence an else block performs, by the
   first diverging keyword in it: return, continue
   (possibly after an assignment), break, or the
   unreachable!/panic! macros the round-43 parser
   did not know.  Empty when the block does not
   diverge, which a let-else block may not be. *)
let else_divergence_name text =
  let block = Let.mask_literals (else_block_of text) in
  let n = String.length block in
  let keywords =
    [ "return"; "continue"; "break"; "unreachable";
      "panic" ]
  in
  let rec scan i =
    if i >= n then ""
    else
      let word = Let.word_at block i in
      if word = "" then scan (i + 1)
      else if List.mem word keywords then word
      else scan (i + String.length word)
  in
  scan 0

let else_diverges text = else_divergence_name text <> ""

let checks =
  [ ( "slice pattern let-else",
      pattern_form_name
        "let [ContentItem::InputText { text }] = content.as_slice() else { return None; };"
      = "slice"
      && has_else
           "let [ContentItem::InputText { text }] = content.as_slice() else { return None; };"
      && else_divergence_name
           "let [ContentItem::InputText { text }] = content.as_slice() else { return None; };"
         = "return" );
    ( "tuple initializer is not other",
      init_form_name
        "let (mut left, mut right) = (self.members(), other.members());"
      = "tuple"
      && pattern_form_name
           "let (mut left, mut right) = (self.members(), other.members());"
         = "tuple"
      && pattern_binds_mut
           "let (mut left, mut right) = (self.members(), other.members());"
      && is_tuple_initializer
           "let key = (change.turn_id.clone(), change.item.id().to_string());" );
    ( "parenthesised expression is not tuple",
      not
        (is_tuple_initializer
           "let total = (previous + units) * 2;")
      && init_form_name "let total = (previous + units) * 2;"
         = "operator" );
    ( "refutable tuple if-let",
      pattern_form_name
        "let (Some(path), None) = (foreign, &image.saved_path_uri)"
      = "tuple"
      && init_form_name
           "let (Some(path), None) = (foreign, &image.saved_path_uri)"
         = "tuple"
      && not
           (has_else
              "let (Some(path), None) = (foreign, &image.saved_path_uri)") );
    ( "irrefutable newtype statement",
      pattern_form_name "let Key(key) = keys.next()?.ok()?;"
      = "tuple_variant"
      && pattern_head "let Key(key) = keys.next()?.ok()?;"
         = "Key"
      && init_form_name "let Key(key) = keys.next()?.ok()?;"
         = "question" );
    ( "irrefutable struct statement",
      pattern_form_name
        "let CoreRealtimeItem { id, realtime_session_id, observed_at_ms, content, } = item;"
      = "struct_pattern"
      && pattern_head
           "let CoreRealtimeItem { id, realtime_session_id, observed_at_ms, content, } = item;"
         = "CoreRealtimeItem"
      && not
           (pattern_has_rest
              "let CoreRealtimeItem { id, realtime_session_id, observed_at_ms, content, } = item;") );
    ( "unreachable else diverges",
      else_diverges
        "let Ok(uri) = Self::parse(&encoded_path) else { unreachable!(\"URL-safe base64 always produces a valid fallback path URI\"); };"
      && else_divergence_name
           "let Ok(uri) = Self::parse(&encoded_path) else { unreachable!(\"URL-safe base64 always produces a valid fallback path URI\"); };"
         = "unreachable"
      && pattern_binds_mut
           "let Ok(mut segments) = url.path_segments_mut() else { unreachable!(\"validated file URLs support hierarchical path segments\"); };" );
    ( "assign then continue else",
      else_divergence_name
        "let Some(order) = order.map(RetainedContextOrder::Local) else { missing_user_messages = true; continue; };"
      = "continue"
      && else_diverges
           "let Some(order) = order.map(RetainedContextOrder::Local) else { missing_user_messages = true; continue; };" );
    ( "break else",
      else_divergence_name
        "let Some(previous) = crate::Heartbeat::parse(&entry.value.text) else { break; };"
      = "break" );
    ( "block initializer",
      init_form_name
        "let path_bytes = { use std::os::unix::ffi::OsStrExt; path.as_path().as_os_str().as_bytes().to_vec() };"
      = "block"
      && pattern_form_name
           "let path_bytes = { use std::os::unix::ffi::OsStrExt; path.as_path().as_os_str().as_bytes().to_vec() };"
         = "ident" );
    ( "wildcard parameter drop",
      pattern_form_name "let _ = params;" = "wildcard"
      && drops_immediately "let _ = params;"
      && init_form_name "let _ = params;" = "ident" );
    ( "matches macro initializer",
      init_form_name
        "let inherited = matches!(order, RetainedContextOrder::Inherited(_));"
      = "macro"
      && macro_name_of
           (initializer_of
              "let inherited = matches!(order, RetainedContextOrder::Inherited(_));")
         = "matches" );
    ( "json macro initializer",
      init_form_name
        "let record_envelope = serde_json::json!({ \"sourceItemId\": item_id, \"record\": 0, })"
      = "macro"
      && macro_name_of
           (initializer_of
              "let record_envelope = serde_json::json!({ \"sourceItemId\": item_id, \"record\": 0, })")
         = "json" );
    ( "typed statement pins inference",
      is_typed "let a: String = serde_json::from_str(self.text).ok()?;"
      && is_mut
           "let mut receiver_thread_ids: Vec<String> = payload.statuses.keys().map(ToString::to_string).collect();"
      && can_reassign
           "let mut receiver_thread_ids: Vec<String> = payload.statuses.keys().map(ToString::to_string).collect();" );
    ( "struct pattern rest in chain",
      pattern_form_name
        "let ThreadItemPayload::McpToolCall { id, status: McpToolCallStatus::Completed, result: Some(saved), .. } = &entry.item.payload"
      = "struct_pattern"
      && pattern_has_rest
           "let ThreadItemPayload::McpToolCall { id, status: McpToolCallStatus::Completed, result: Some(saved), .. } = &entry.item.payload"
      && pattern_head
           "let ThreadItemPayload::McpToolCall { id, status: McpToolCallStatus::Completed, result: Some(saved), .. } = &entry.item.payload"
         = "ThreadItemPayload::McpToolCall" );
    ( "and_then method callee",
      init_form_name
        "let Some(grant) = compacted.resume_metadata.as_ref().and_then(|metadata| metadata.spawn_environment_grant.as_ref())"
      = "method_call"
      && callee_name
           "let Some(grant) = compacted.resume_metadata.as_ref().and_then(|metadata| metadata.spawn_environment_grant.as_ref())"
         = "and_then" );
    ( "question initializer in path-uri",
      init_form_name "let Ok(url) = Url::from_file_path(path.as_path())"
      = "call"
      && pattern_head
           "let Ok(url) = Url::from_file_path(path.as_path())"
         = "Ok" );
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
    ( "chain short-circuits past boolean",
      eval_chain [ true; false; true ]
      = (Chain_short_circuit, 2)
      && eval_chain [ true; true; true ] = (Bound, 3) );
    ( "while-let model kept though absent",
      eval_while_let [ true; true; false ] = 2
      && eval_context While_let false = Loop_ended );
    ( "form and outcome names",
      pattern_form_name "let [first] = items.as_slice() else { return; };"
      = "slice"
      && init_form_name "let pair = (left, right);" = "tuple"
      && context_name Let_else = "let_else"
      && outcome_name Diverged_else = "diverged_else"
      && else_divergence_name "let Some(x) = slot else { panic!(\"empty\"); };"
         = "panic" ) ]

let check_count = List.length checks
