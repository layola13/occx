(* Completeness round 42 (2026-12-25), protocol line:
   inherent-method body question semantics, the fifth
   bodied cluster of the round-38 body occurrence
   layer.  The question ([?]) lens is bodied in part:
   its state-crate cluster, 642 of the 961 occurrences
   (168 of state's 294 inherent bodies, 31 files),
   registered verbatim (operand expression plus its
   [?], whitespace outside string literals collapsed,
   comments removed) in
   codex_inherent_body_question_registry.ml and counted
   in codex_inherent_body_question_census.ml.  The
   remaining 319 question occurrences (rollout 94,
   utils/path-uri 62, protocol 53, prompts 33,
   utils/json-equality 33, history 22,
   app-server-protocol 13, utils/absolute-path 5,
   utils/model-facing-id 4) stay registered by lens.
   With the macro (324), loop/transfer (659), effect
   (569) and match (366) clusters bodied, the primary
   body occurrences remaining are 2,897 of 5,457 (let
   1,738, if 840, question 319), a raw occurrence sum
   across lenses with no equivalent deduction for
   already-bodied asserts; the secondary overlapping
   lenses stay registered, never added in.

   Corpus shape, audited occurrence by occurrence.
   Operand: an awaited future 339 ([.await?], over
   half the cluster -- state's bodies are async
   database work), a method call 199, a plain or path
   call 94, a bare identifier 10; no field, index,
   block or double-[??] operand occurs in state (the
   lens's 2 double propagations sit outside it), and
   no operand is an Option: every state [?] propagates
   a Result, because the 168 bodies return
   anyhow::Result (155 bodies, 597 occurrences) or
   io::Result (13 bodies, 45) and none returns Option.
   Continuation: semicolon 426 (the propagated value
   is the statement's value or is discarded), comma
   89 (a struct field or argument), chain 47 (a method
   call on the unwrapped value), close_paren 39,
   open_brace 22 (an if/while condition, 17 of them
   directly after the [if] keyword), close_brace 9
   (tail position), else 4 (let-else: the [?] runs
   before the else divergence is tested), logic 2,
   assign 2, operator 2 (both [try_from(...)? + 1]
   style arithmetic on the unwrapped value).  The
   commonest callee is try_get (108, the sqlx row
   column reads of the model layer, 38 of them in
   ThreadRow::try_from_row alone), then
   regular_file_exists 18, try_from 17, context 16
   and map_err 15: the last two are the error-shaping
   wrappers applied immediately before propagation --
   context attaches an anyhow layer, map_err converts
   into the io family (io::Error::other) that the
   enclosing io::Result body can propagate.  154
   operands are sqlx:: query chains.  transpose (9)
   turns Option<Result> into Result<Option> so the
   [?] can propagate the inner error while keeping
   the Option.

   This module is the semantic home: operand and
   continuation classification of a registered site,
   callee naming (turbofish-aware), and the evaluation
   model -- [expr?] evaluates expr once; on Ok(v) the
   site's value is v and evaluation continues at the
   continuation; on Err(e) the enclosing function
   returns at once with Err(From::from(e)), the rest
   of the statement, chain and body never runs, and
   locals drop in reverse declaration order.  For the
   anyhow family From is the blanket conversion into
   anyhow::Error, which preserves the source error
   and its chain; for the io family only io::Error
   propagates directly, so sqlx and other errors are
   converted first (map_err(io::Error::other)) or the
   site does not compile.  The Option form (None
   returns None from an Option-returning function) is
   modelled for completeness; it does not occur in
   this cluster.

   ococ overlap registered only; nothing reused. *)

module Body = Codex_inherent_body_surface

let starts_with = Body.starts_with
let trim = Body.trim
let contains_sub = Body.contains_sub

let is_ident_char c =
  (c >= 'a' && c <= 'z')
  || (c >= 'A' && c <= 'Z')
  || (c >= '0' && c <= '9')
  || c = '_'

let ends_with suffix s =
  let n = String.length s and m = String.length suffix in
  n >= m && String.sub s (n - m) m = suffix

(* ---------- site classification ---------- *)

type operand_form =
  | Op_await
  | Op_method_call
  | Op_call
  | Op_ident
  | Op_other

let operand_form_name = function
  | Op_await -> "await"
  | Op_method_call -> "method_call"
  | Op_call -> "call"
  | Op_ident -> "ident"
  | Op_other -> "other"

(* The operand of a registered text: everything before
   the final [?]. *)
let operand_of text =
  let t = trim text in
  if ends_with "?" t then String.sub t 0 (String.length t - 1)
  else t

(* Index of the [(] matching the final [)] of [s], or
   -1.  String literals are not expected to hold
   unbalanced parentheses in a callee tail; the scan
   is over the whole operand and literals in this
   corpus are balanced. *)
let matching_open_paren s =
  let n = String.length s in
  let rec go i depth =
    if i < 0 then -1
    else if s.[i] = ')' then go (i - 1) (depth + 1)
    else if s.[i] = '(' then
      if depth = 1 then i else go (i - 1) (depth - 1)
    else go (i - 1) depth
  in
  go (n - 1) 0

(* The identifier ending at the end of [s], with the
   index where it starts. *)
let trailing_ident s =
  let n = String.length s in
  let rec go i =
    if i >= 0 && is_ident_char s.[i] then go (i - 1) else i + 1
  in
  let start = go (n - 1) in
  (String.sub s start (n - start), start)

(* Strip a turbofish [::<...>] tail so the callee name
   is exposed: [row.try_get::<String, _>("id")] has
   callee try_get. *)
let strip_turbofish s =
  let t = trim s in
  if ends_with ">" t then begin
    let n = String.length t in
    let rec go i depth =
      if i < 0 then -1
      else if t.[i] = '>' then go (i - 1) (depth + 1)
      else if t.[i] = '<' then
        if depth = 1 then i else go (i - 1) (depth - 1)
      else go (i - 1) depth
    in
    let lt = go (n - 1) 0 in
    if lt >= 2 && String.sub t (lt - 2) 2 = "::" then
      trim (String.sub t 0 (lt - 2))
    else t
  end
  else t

(* Callee name and whether it is a method call, for an
   operand ending in [)]; [None] otherwise. *)
let callee_of operand =
  let t = trim operand in
  if not (ends_with ")" t) then None
  else
    let open_idx = matching_open_paren t in
    if open_idx < 0 then None
    else
      let head = strip_turbofish (String.sub t 0 open_idx) in
      let name, start = trailing_ident head in
      if name = "" then None
      else
        let before = trim (String.sub head 0 start) in
        Some (name, ends_with "." before)

let operand_form text =
  let operand = trim (operand_of text) in
  if ends_with ".await" operand then Op_await
  else if ends_with ")" operand then
    match callee_of operand with
    | Some (_, true) -> Op_method_call
    | Some (_, false) -> Op_call
    | None -> Op_other
  else
    let name, start = trailing_ident operand in
    if name <> "" && start = 0 then Op_ident else Op_other

let callee_name text =
  match callee_of (operand_of text) with
  | Some (name, _) -> name
  | None -> ""

(* The error-shaping wrappers applied immediately
   before propagation. *)
type wrapper = Wrap_context | Wrap_map_err | Wrap_transpose | Wrap_none

let wrapper_of text =
  match callee_name text with
  | "context" -> Wrap_context
  | "map_err" -> Wrap_map_err
  | "transpose" -> Wrap_transpose
  | _ -> Wrap_none

let is_sqlx_chain text = starts_with "sqlx::" (trim text)

(* ---------- evaluation model ---------- *)

type error_family = Family_anyhow | Family_io

let family_of_keyword = function
  | "question_anyhow" -> Some Family_anyhow
  | "question_io" -> Some Family_io
  | _ -> None

(* What the propagation does to an error value: the
   anyhow family wraps any error preserving its source
   chain; the io family passes io::Error through and
   rejects anything not converted beforehand. *)
type propagation =
  | Propagate_value of string
  | Propagate_error of string
  | Propagate_none

let propagate_result family convert = function
  | Ok value -> Propagate_value value
  | Error err ->
      Propagate_error
        (match family with
         | Family_anyhow -> "anyhow:" ^ err
         | Family_io -> convert err)

let propagate_option = function
  | Some value -> Propagate_value value
  | None -> Propagate_none

(* A chain of sites in one statement: evaluation stops
   at the first error and later sites never run; the
   count of sites actually evaluated is returned with
   the outcome. *)
let eval_chain family convert sites =
  let rec go evaluated = function
    | [] -> (Propagate_value "done", evaluated)
    | site :: rest -> (
        match propagate_result family convert site with
        | Propagate_value _ -> go (evaluated + 1) rest
        | outcome -> (outcome, evaluated + 1))
  in
  go 0 sites

(* Continuations that discard the unwrapped value
   versus use it. *)
let continuation_uses_value = function
  | "semicolon" | "close_brace" -> false
  | _ -> true

(* ---------- checks ---------- *)

let checks =
  [ ( "await operand",
      operand_form "tx.commit().await?" = Op_await
      && operand_of "tx.commit().await?" = "tx.commit().await" );
    ( "method call operand and callee",
      operand_form "row.try_get(\"status\")?" = Op_method_call
      && callee_name "row.try_get(\"status\")?" = "try_get" );
    ( "turbofish method callee",
      operand_form "row.try_get::<String, _>(\"thread_id\")?"
      = Op_method_call
      && callee_name "row.try_get::<String, _>(\"thread_id\")?"
         = "try_get" );
    ( "path call operand and callee",
      operand_form "ThreadId::try_from(thread_id.as_str())?" = Op_call
      && callee_name "ThreadId::try_from(thread_id.as_str())?"
         = "try_from" );
    ( "negated call operand",
      operand_form "!regular_file_exists(source)?" = Op_call
      && callee_name "!regular_file_exists(source)?"
         = "regular_file_exists" );
    ( "ident operand",
      operand_form "inspected?" = Op_ident
      && callee_name "inspected?" = "" );
    ( "nested question operand is the outer call",
      operand_form "ThreadId::try_from(row.try_get(\"id\")?)?" = Op_call
      && callee_name "ThreadId::try_from(row.try_get(\"id\")?)?"
         = "try_from" );
    ( "sqlx chain detection",
      is_sqlx_chain "sqlx::query(\"SELECT 1\").execute(&pool).await?"
      && not (is_sqlx_chain "row.try_get(\"id\")?") );
    ( "context wrapper",
      wrapper_of "lock.try_lock().context(\"busy\")?" = Wrap_context );
    ( "map_err wrapper",
      wrapper_of "pool.acquire().await.map_err(io::Error::other)?"
      = Wrap_map_err );
    ( "transpose wrapper",
      wrapper_of "row.try_get(\"x\")?.map(f).transpose()?"
      = Wrap_transpose );
    ( "no wrapper on plain site",
      wrapper_of "tx.commit().await?" = Wrap_none );
    ( "family of keyword",
      family_of_keyword "question_anyhow" = Some Family_anyhow
      && family_of_keyword "question_io" = Some Family_io
      && family_of_keyword "question" = None );
    ( "ok value continues",
      propagate_result Family_anyhow (fun e -> e) (Ok "v")
      = Propagate_value "v" );
    ( "anyhow error wraps preserving source",
      propagate_result Family_anyhow (fun e -> e) (Error "sqlx: locked")
      = Propagate_error "anyhow:sqlx: locked" );
    ( "io error passes through conversion",
      propagate_result Family_io
        (fun e -> "io::Error::other(" ^ e ^ ")")
        (Error "sqlx: locked")
      = Propagate_error "io::Error::other(sqlx: locked)" );
    ( "option propagation",
      propagate_option (Some "v") = Propagate_value "v"
      && propagate_option None = Propagate_none );
    ( "chain stops at first error",
      eval_chain Family_anyhow (fun e -> e)
        [ Ok "a"; Error "boom"; Ok "never" ]
      = (Propagate_error "anyhow:boom", 2) );
    ( "chain of oks runs whole",
      eval_chain Family_io (fun e -> e) [ Ok "a"; Ok "b" ]
      = (Propagate_value "done", 2) );
    ( "continuation value use",
      (not (continuation_uses_value "semicolon"))
      && (not (continuation_uses_value "close_brace"))
      && continuation_uses_value "chain"
      && continuation_uses_value "comma"
      && continuation_uses_value "else" );
    ( "operand form names",
      operand_form_name Op_await = "await"
      && operand_form_name Op_method_call = "method_call"
      && operand_form_name Op_call = "call"
      && operand_form_name Op_ident = "ident" );
    ( "strip turbofish only at tail",
      strip_turbofish "sqlx::query_scalar::<_, i64>" = "sqlx::query_scalar"
      && strip_turbofish "row.try_get" = "row.try_get" ) ]

let check_count = List.length checks
