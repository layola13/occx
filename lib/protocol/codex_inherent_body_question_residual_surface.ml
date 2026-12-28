(* Completeness round 47 (2026-12-25), protocol line:
   inherent-method body question semantics,
   residual cluster.  The question ([?]) lens of
   the round-38 body occurrence census is bodied
   whole: round 42's state cluster (642) plus this
   residual cluster, 319 occurrences in 155 bodies
   over 52 files (rollout 94, utils/path-uri 62,
   protocol 53, prompts 33, utils/json-equality
   33, history 22, app-server-protocol 13,
   utils/absolute-path 5, utils/model-facing-id
   4; recorder.rs 42, json-equality lib.rs 33,
   model_messages.rs 32; the busiest body
   Json::compare_fields propagates 15 times),
   registered verbatim (operand expression plus
   its [?]) in
   codex_inherent_body_question_residual_registry.ml
   and counted in
   codex_inherent_body_question_residual_census.ml.
   With the residual if cluster bodied in the same
   round, the primary body occurrences remaining
   are 0 of 5,457: macro 324, loop/transfer 659,
   effect 569, match 366, question 961, let 1,738
   and if 840 are all bodied, a raw occurrence sum
   across lenses with no equivalent deduction for
   already-bodied asserts; the secondary
   overlapping lenses stay registered, never
   added in.

   Corpus shape, audited occurrence by occurrence.
   The error family is nothing like state's: no
   anyhow at all.  Option 156 (in 66 bodies --
   these crates' inherent methods mostly answer
   Option, and the commonest callee is ok, 27
   sites converting a Result to Option so the [?]
   can discard the error, then as_ref 23), io 104
   (53 bodies; every await operand, 24, is io,
   and both double propagations are io), custom
   Result<T, E> 52 (31 bodies; String,
   PathUriParseError, LegacyAppPathStringError,
   RestoreError and friends as E), serde_json 6
   (5 bodies, all plain calls), and one
   macro-repetition [?] that propagates nothing.
   Operand: method_call 209, call 63, await 24,
   field 16 (self.catalog_messages? 13 of them,
   the prompts catalog gate), ident 2, double 2,
   reference 1 ([&line?], a reference to the
   unwrapped value), match_block 1 (a match
   expression as operand) and macro_fragment 1.
   Field, double, reference, match_block and
   macro_fragment are the forms round 42's parser
   read as other -- in state none of them occurs,
   and its surface said the lens's 2 double
   propagations sit outside state; they are here,
   both [map_err(... )??] over a spawned task or
   a shutdown receiver, where the first [?]
   propagates the join/receive error converted to
   io and the second the inner io::Result.
   Continuation: semicolon 171, chain 75, comma
   24, close_paren 20, close_brace 12, open_brace
   10, else 2 (let-else), question 2 (the first
   [?] of each double), comparison 2 and operator
   1 ([value.find(',')? + 1]).  No logic or
   assign continuation occurs; an assign
   continuation cannot occur in Rust at all, since
   a [?] expression is not a place, which is how
   round 42's two assign sites are known to be
   mislabelled [==] comparisons -- a production
   deviation in that round's extraction, fixed
   here by naming comparison its own continuation
   without touching round 42's registry or pins.
   Two further round-42 bounding artefacts are
   not repeated: its operand text twice swallowed
   a preceding #[cfg] attribute and once the [if]
   keyword of a plain question condition; here
   the operand is the expression alone.  15 sites
   sit inside a closure and 1 inside an async
   block; at 4 of them the closure's family
   differs from the enclosing method's -- two
   find_map closures in a method returning
   InitialContextIds, a filter_map closure in a
   method returning Vec, and a find_map closure
   in an io::Result method, all propagating
   Option -- so the keyword records the enclosing
   callable's family, not always the method's.
   The macro-repetition site is the [?] of
   [$( ( $($serialization_args)* ) )?] inside
   the macro_rules definition of
   ClientRequest::serialization_scope: the lens
   counts it as a question occurrence in that
   body, but it is macro syntax making the
   repetition optional, evaluated at macro
   definition time, and no value propagates.
   Its neighbour in the same macro,
   ServerRequest::response_from_result, carries a
   real serde_json propagation.

   This module is the semantic home for the
   cluster.  The evaluation model is round 42's,
   extended to the families here: [expr?]
   evaluates expr once; on Ok(v) or Some(v) the
   site's value is v and evaluation continues at
   the continuation; on Err(e) the enclosing
   callable returns at once with
   Err(From::from(e)) -- identity for io and
   serde_json errors already of the family, the
   custom E's From otherwise -- and on None it
   returns None; the rest of the statement, chain
   and body never runs, and locals drop in
   reverse declaration order.  A double [??]
   propagates twice in sequence, inner error
   first.  The macro-repetition [?] has no
   evaluation.  The parser below delegates to
   round 42's classifier and names the forms it
   read as other.

   ococ overlap registered only; nothing reused. *)

module Core = Codex_inherent_body_question_surface
module Let = Codex_inherent_body_let_surface

let trim = Core.trim
let ends_with = Core.ends_with
let starts_with = Core.starts_with
let contains_sub = Core.contains_sub
let operand_of = Core.operand_of
let callee_name = Core.callee_name
let wrapper_of = Core.wrapper_of
let is_sqlx_chain = Core.is_sqlx_chain
let propagate_option = Core.propagate_option
let continuation_uses_value = Core.continuation_uses_value

(* ---------- error family ---------- *)

type family =
  | Family_option
  | Family_io
  | Family_result
  | Family_serde_json
  | Family_macro_repetition

let family_of_keyword = function
  | "question_option" -> Some Family_option
  | "question_io" -> Some Family_io
  | "question_result" -> Some Family_result
  | "question_serde_json" -> Some Family_serde_json
  | "question_macro_repetition" -> Some Family_macro_repetition
  | _ -> None

let family_name = function
  | Family_option -> "question_option"
  | Family_io -> "question_io"
  | Family_result -> "question_result"
  | Family_serde_json -> "question_serde_json"
  | Family_macro_repetition -> "question_macro_repetition"

(* Every family but the macro repetition propagates
   a value or returns from the enclosing callable. *)
let is_propagation = function
  | Family_macro_repetition -> false
  | Family_option | Family_io | Family_result
  | Family_serde_json ->
      true

(* ---------- operand classification ---------- *)

let is_ident_text s =
  let n = String.length s in
  n > 0
  && Let.is_ident_char s.[0]
  && not (s.[0] >= '0' && s.[0] <= '9')
  && (let rec go i =
        i >= n || (Let.is_ident_char s.[i] && go (i + 1))
      in
      go 1)

(* The trailing field name of an operand, or empty:
   [.ident] at the end, [.await] excluded. *)
let trailing_field operand =
  let n = String.length operand in
  let rec start i =
    if i >= 0 && Let.is_ident_char operand.[i] then
      start (i - 1)
    else i + 1
  in
  let first = start (n - 1) in
  if
    first < n && first >= 2 && operand.[first - 1] = '.'
    && operand.[first - 2] <> '.'
  then String.sub operand first (n - first)
  else ""

(* Operand form: round 42's classifier, with the
   forms it read as other named here -- double,
   match_block, macro_fragment, reference and
   field. *)
let operand_form_name text =
  let core =
    Core.operand_form_name (Core.operand_form text)
  in
  if core <> "other" then core
  else
    let operand = trim (operand_of text) in
    if ends_with "??" (trim text) then "double"
    else if contains_sub "$" operand then "macro_fragment"
    else if starts_with "match " operand && ends_with "}" operand
    then "match_block"
    else if
      starts_with "&" operand
      && is_ident_text
           (trim
              (String.sub operand 1 (String.length operand - 1)))
    then "reference"
    else if trailing_field operand <> "" then "field"
    else "other"

(* Continuations this cluster takes; comparison is
   named here where round 42's extraction read a
   leading [=] of [==] as assign. *)
let continuation_names =
  [ "semicolon"; "chain"; "comma"; "close_paren";
    "close_brace"; "open_brace"; "else"; "question";
    "comparison"; "operator" ]

let is_continuation_name name =
  List.mem name continuation_names

(* ---------- evaluation model ---------- *)

type propagation = Core.propagation =
  | Propagate_value of string
  | Propagate_error of string
  | Propagate_none

(* What the propagation does to an error value, by
   family: io and serde_json pass their own error
   through, a custom Result converts through
   From into E, Option returns None, and the macro
   repetition never evaluates. *)
let propagate_result family convert = function
  | Ok value -> Propagate_value value
  | Error err ->
      Propagate_error
        (match family with
         | Family_io -> "io:" ^ err
         | Family_serde_json -> "serde_json:" ^ err
         | Family_result -> convert err
         | Family_option -> "none"
         | Family_macro_repetition -> "macro")

(* A double [??]: the inner propagation runs
   first, and only its unwrapped value reaches
   the outer one; either error returns at once. *)
let eval_double family convert inner outer =
  match propagate_result family convert inner with
  | Propagate_value _ -> propagate_result family convert outer
  | outcome -> outcome

let eval_chain family convert sites =
  let rec go evaluated = function
    | [] -> (Propagate_value "done", evaluated)
    | site :: rest -> (
        match propagate_result family convert site with
        | Propagate_value _ -> go (evaluated + 1) rest
        | outcome -> (outcome, evaluated + 1))
  in
  go 0 sites

let checks =
  [ ( "field operand",
      operand_form_name "self.catalog_messages?" = "field"
      && operand_form_name "entry.depth?" = "field"
      && operand_form_name "item.started_at_ms?" = "field"
      && trailing_field "self.catalog_messages"
         = "catalog_messages" );
    ( "double operand",
      operand_form_name
        "tokio::task::spawn_blocking(move || canonical_rollout_path(&path)) .await .map_err(IoError::other)??"
      = "double"
      && operand_form_name "rx_done.await.map_err(|e| e)??"
         = "double" );
    ( "match block operand",
      operand_form_name
        "match convention { PathConvention::Posix => parse_posix_path(path), PathConvention::Windows => parse_windows_path(path), }?"
      = "match_block" );
    ( "macro fragment operand",
      operand_form_name "( ( $($serialization_args)* ) )?"
      = "macro_fragment"
      && not (is_propagation Family_macro_repetition) );
    ( "reference operand",
      operand_form_name "&line?" = "reference"
      && operand_form_name "line?" = "ident"
      && operand_form_name "entry?" = "ident" );
    ( "await operand is io shape",
      operand_form_name "self.next_line().await?" = "await"
      && operand_form_name "entries.next_entry().await?"
         = "await" );
    ( "ok conversion callee",
      operand_form_name "Self::from_host_native_path(path).ok()?"
      = "method_call"
      && callee_name "Self::from_host_native_path(path).ok()?"
         = "ok"
      && callee_name "self.metadata.as_ref()?" = "as_ref" );
    ( "map_err wrapper callee",
      callee_name "logical.strip_prefix(prefix).map_err(io::Error::other)?"
      = "map_err"
      && wrapper_of "logical.strip_prefix(prefix).map_err(io::Error::other)?"
         = Core.Wrap_map_err );
    ( "plain and path calls",
      operand_form_name "serde_json::from_str(json)?" = "call"
      && callee_name "serde_json::from_str(json)?" = "from_str"
      && operand_form_name "dunce::canonicalize(top_level)?"
         = "call" );
    ( "turbofish collect callee",
      operand_form_name
        "writable_roots .iter() .cloned() .map(PathUri::try_from) .collect::<Result<Vec<_>, _>>() .map_err(io::Error::other)?"
      = "method_call"
      && callee_name
           "writable_roots .iter() .cloned() .map(PathUri::try_from) .collect::<Result<Vec<_>, _>>() .map_err(io::Error::other)?"
         = "map_err" );
    ( "family of keyword",
      family_of_keyword "question_option" = Some Family_option
      && family_of_keyword "question_io" = Some Family_io
      && family_of_keyword "question_result" = Some Family_result
      && family_of_keyword "question_serde_json"
         = Some Family_serde_json
      && family_of_keyword "question_macro_repetition"
         = Some Family_macro_repetition
      && family_of_keyword "question_anyhow" = None
      && family_name Family_option = "question_option" );
    ( "option propagation",
      propagate_option (Some "v") = Propagate_value "v"
      && propagate_option None = Propagate_none );
    ( "io error passes through",
      propagate_result Family_io (fun e -> e) (Error "not found")
      = Propagate_error "io:not found"
      && propagate_result Family_io (fun e -> e) (Ok "v")
         = Propagate_value "v" );
    ( "custom result converts through from",
      propagate_result Family_result
        (fun e -> "PathUriParseError::from(" ^ e ^ ")")
        (Error "bad uri")
      = Propagate_error "PathUriParseError::from(bad uri)" );
    ( "serde json error passes through",
      propagate_result Family_serde_json (fun e -> e)
        (Error "expected value")
      = Propagate_error "serde_json:expected value" );
    ( "double propagation inner first",
      eval_double Family_io (fun e -> e) (Error "join")
        (Ok "never")
      = Propagate_error "io:join"
      && eval_double Family_io (fun e -> e) (Ok "inner")
           (Error "inner io")
         = Propagate_error "io:inner io"
      && eval_double Family_io (fun e -> e) (Ok "a") (Ok "b")
         = Propagate_value "b" );
    ( "chain stops at first error",
      eval_chain Family_option (fun e -> e)
        [ Ok "a"; Error "none"; Ok "never" ]
      = (Propagate_error "none", 2)
      && eval_chain Family_result (fun e -> e) [ Ok "a"; Ok "b" ]
         = (Propagate_value "done", 2) );
    ( "continuation names and value use",
      is_continuation_name "comparison"
      && is_continuation_name "question"
      && not (is_continuation_name "assign")
      && not (is_continuation_name "logic")
      && continuation_uses_value "comparison"
      && continuation_uses_value "question"
      && not (continuation_uses_value "semicolon")
      && not (continuation_uses_value "close_brace") );
    ( "comparison continuation shape",
      operand_form_name "core.get(19..20)?" = "method_call"
      && operand_form_name "decimal_parts(self.text)?" = "call"
      && operand_form_name "value.find(',')?" = "method_call" );
    ( "let else continuation shape",
      operand_form_name "normalize_metadata_case_alias(&native_path, &root)?"
      = "call"
      && continuation_uses_value "else" );
    ( "closure option shape",
      operand_form_name "checkpoint.window_id.as_ref()?"
      = "method_call"
      && callee_name "checkpoint.window_id.as_ref()?" = "as_ref"
      && is_propagation Family_option );
    ( "absent forms still classify",
      operand_form_name "foo[0]?" = "other"
      && operand_form_name "{ expr }?" = "other"
      && family_of_keyword "question" = None
      && is_continuation_name "operator" ) ]

let check_count = List.length checks
