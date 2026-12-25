(* Completeness round 40 (2026-12-25), protocol line:
   inherent-method body effect semantics, the third
   bodied cluster of the round-38 body occurrence
   layer.  Three primary lenses are cleared whole as
   one cluster: the async-effect family (await 557,
   async block 8) and the unsafe-effect lens (unsafe
   4) -- 569 occurrences in 230 of the 1,458 inherent
   bodies, registered verbatim in
   codex_inherent_body_effect_registry.ml and counted
   in codex_inherent_body_effect_census.ml.  With the
   round-38 macro lens (324) and the round-39
   loop/transfer cluster (659) bodied, the primary
   body occurrences remaining are 3,905 of 5,457 (let
   1,738, if 840, match 366, question 961), a raw
   occurrence sum across lenses with no equivalent
   deduction for already-bodied asserts; the secondary
   overlapping lenses stay registered, never added in.

   Corpus shape, audited occurrence by occurrence:
   every effect occurrence sits in state (488) or
   rollout (81); no inherent body in protocol,
   app-server-protocol, history, prompts or the named
   utils subcrates awaits, opens an async block, or
   opens an unsafe block -- the async surface of the
   owned crates is concentrated in the SQLite runtime
   and the rollout recorder.  Every await is the
   postfix [.await] form.  What follows the site:
   question 363 (the [await?] early-exit idiom, whose
   [?] is also counted in the question lens), close
   brace 66 (tail position), semicolon 55, a chained
   method call 43 (map_err 27, context 6, map 3,
   is_ok 2, is_ok_and 2, cloned/take/insert 1 each),
   open brace 23 (match/if scrutinee), comma 3, close
   paren 2, else 2.  The awaited receiver is a call
   547, an async block 3, or a bare identifier 7 (rx
   3, result/rx_done/done/handle 1 each); receiver
   roots are a local 203, sqlx:: 155, self 136, other
   path 23, Self:: 20, tokio:: 17, async block 3.
   Final call names are led by execute 50,
   execute_with_busy_retry 46, commit 42,
   fetch_optional 35, fetch_all 28, close 27,
   begin_immediate 21, fetch_one 18 and rollback 12
   over 153 distinct final call names -- the transaction
   lifecycle (begin/commit/rollback/close) and the
   sqlx query verbs dominate.  The busiest body awaits
   17 times (StateRuntime::init_inner).  18 awaits sit
   inside the 8 async blocks; no await sits inside an
   unsafe block.

   The 8 async blocks split plain 5 / move 3, and by
   disposition: all 3 move blocks are spawned
   (tokio::task::spawn in the rollout recorder,
   tokio::spawn for logs maintenance and for the
   SQLite reclamation worker); 3 plain blocks are
   awaited in place (the compression reader and the
   two NFS-migration inspections, each bound to a
   Result-typed local first); 2 plain blocks are
   closure factories (get_or_try_init for the v2
   memory store, and the connect closure handed to
   retry_on_busy, which may call it once per attempt).
   The 4 unsafe blocks are all in
   state/src/nfs_migration.rs, in 2 bodies, all inside
   async blocks, each immediately preceded by a
   SAFETY comment: two FFI calls into libsqlite3_sys
   (sqlite3_file_control, sqlite3_db_config), one raw
   dereference (the pMethods field read), and one call
   through the xRead function pointer.

   This module is the semantic home: await-site,
   async-block and unsafe-block parsing, receiver
   shape and root classification, final-call naming,
   disposition and capture semantics, the unsafe
   proof obligations per content class, and the
   future execution model -- an async block is lazy
   until first poll, await suspends the enclosing
   task on Pending and resumes with the Ready value,
   [await?] propagates Err as an early return, a
   chained call applies only to the Ready value, and
   dropping a suspended future cancels it so the code
   after the await never runs.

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
  let ls = String.length suffix and n = String.length s in
  n >= ls && String.sub s (n - ls) ls = suffix

(* ---------- await sites ---------- *)

(* What follows an [.await] site in the enclosing
   expression, as registered in the form field. *)
type await_following =
  | Follow_question (* [await?]: propagate Err *)
  | Follow_semicolon (* statement, value discarded *)
  | Follow_close_brace (* tail of a block or arm *)
  | Follow_chain (* [.await.method(..)] *)
  | Follow_open_brace (* match/if scrutinee *)
  | Follow_comma (* tuple/argument element *)
  | Follow_close_paren (* parenthesised *)
  | Follow_else (* let-else scrutinee *)

let await_following_of_form = function
  | "question" -> Some Follow_question
  | "semicolon" -> Some Follow_semicolon
  | "close_brace" -> Some Follow_close_brace
  | "chain" -> Some Follow_chain
  | "open_brace" -> Some Follow_open_brace
  | "comma" -> Some Follow_comma
  | "close_paren" -> Some Follow_close_paren
  | "else" -> Some Follow_else
  | _ -> None

let await_following_name = function
  | Follow_question -> "question"
  | Follow_semicolon -> "semicolon"
  | Follow_close_brace -> "close_brace"
  | Follow_chain -> "chain"
  | Follow_open_brace -> "open_brace"
  | Follow_comma -> "comma"
  | Follow_close_paren -> "close_paren"
  | Follow_else -> "else"

type await_site = {
  aw_receiver : string;
  aw_following : await_following option;
}

(* Registry text is [receiver.await]; the receiver may
   itself contain [.await] (an async block, or a
   chained [x.await?.y()]), so only the final suffix
   is stripped. *)
let parse_await_site ~form text =
  let s = trim text in
  let receiver =
    if ends_with ".await" s then
      trim (String.sub s 0 (String.length s - 6))
    else s
  in
  { aw_receiver = receiver;
    aw_following = await_following_of_form form }

(* Index of the [(] matching the final [)] of [s],
   string- and raw-string-aware, or -1. *)
let matching_open_paren s =
  let n = String.length s in
  let rec go i stack =
    if i >= n then
      match stack with [] -> -1 | top :: _ -> top
    else
      match s.[i] with
      | '"' -> go (Body.skip_string s i) stack
      | 'r' | 'b' when Body.skip_raw_string s i > i ->
          go (Body.skip_raw_string s i) stack
      | '(' | '[' | '{' -> go (i + 1) (i :: stack)
      | ')' | ']' | '}' -> (
          match stack with
          | _ :: rest ->
              if i = n - 1 then
                match stack with top :: _ -> top | [] -> -1
              else go (i + 1) rest
          | [] -> -1)
      | _ -> go (i + 1) stack
  in
  go 0 []

(* The trailing identifier of [s], or "" if it does
   not end in one. *)
let trailing_ident s =
  let n = String.length s in
  let rec go i =
    if i >= 0 && is_ident_char s.[i] then go (i - 1) else i
  in
  let j = go (n - 1) in
  if j = n - 1 then "" else String.sub s (j + 1) (n - j - 1)

type receiver_shape =
  | Receiver_call of string (* final call name *)
  | Receiver_async_block
  | Receiver_ident of string

let receiver_shape receiver =
  let s = trim receiver in
  if starts_with "async {" s || starts_with "async move {" s
  then Receiver_async_block
  else if ends_with ")" s then begin
    let open_i = matching_open_paren s in
    if open_i < 0 then Receiver_ident s
    else
      Receiver_call
        (trailing_ident (trim (String.sub s 0 open_i)))
  end
  else Receiver_ident s

let receiver_shape_name = function
  | Receiver_call _ -> "call"
  | Receiver_async_block -> "async_block"
  | Receiver_ident _ -> "ident"

(* Where the awaited expression is rooted. *)
type receiver_root =
  | Root_self
  | Root_self_path (* Self:: *)
  | Root_sqlx
  | Root_tokio
  | Root_other_path
  | Root_local
  | Root_async_block

let receiver_root receiver =
  let s = trim receiver in
  if starts_with "async {" s || starts_with "async move {" s
  then Root_async_block
  else if starts_with "self." s || starts_with "self " s
  then Root_self
  else if starts_with "Self::" s then Root_self_path
  else if starts_with "sqlx::" s then Root_sqlx
  else if starts_with "tokio::" s then Root_tokio
  else begin
    (* a lowercase path head [name::] is a module path;
       anything else is rooted in a local binding *)
    let n = String.length s in
    let rec go i =
      if i < n && is_ident_char s.[i] then go (i + 1) else i
    in
    let j = go 0 in
    if
      j > 0 && j + 1 < n && s.[j] = ':' && s.[j + 1] = ':'
      && s.[0] >= 'a' && s.[0] <= 'z'
    then Root_other_path
    else Root_local
  end

let receiver_root_name = function
  | Root_self -> "self"
  | Root_self_path -> "Self_path"
  | Root_sqlx -> "sqlx_path"
  | Root_tokio -> "tokio_path"
  | Root_other_path -> "other_path"
  | Root_local -> "local"
  | Root_async_block -> "async_block"

(* ---------- async blocks ---------- *)

type async_disposition =
  | Async_spawned (* tokio::spawn: independent task *)
  | Async_awaited (* awaited in the enclosing task *)
  | Async_closure_factory
      (* a closure returning the block, called by a
         retry/init combinator *)

type async_block = {
  ab_move : bool;
  ab_disposition : async_disposition option;
  ab_body : string;
}

let async_disposition_of_form = function
  | "move_spawned" -> Some Async_spawned
  | "plain_awaited" -> Some Async_awaited
  | "plain_closure" -> Some Async_closure_factory
  | _ -> None

let async_disposition_name = function
  | Async_spawned -> "spawned"
  | Async_awaited -> "awaited"
  | Async_closure_factory -> "closure_factory"

let parse_async_block ~form text =
  let s = trim text in
  let move = starts_with "async move {" s in
  let header_len =
    if move then String.length "async move {"
    else String.length "async {"
  in
  let body =
    if String.length s > header_len && ends_with "}" s then
      trim
        (String.sub s header_len
           (String.length s - header_len - 1))
    else ""
  in
  { ab_move = move;
    ab_disposition = async_disposition_of_form form;
    ab_body = body }

(* Capture semantics: [async move] takes ownership of
   every captured variable (required for a spawned
   ['static] task); a plain block borrows, so it can
   only run while the enclosing frame lives -- which
   is exactly the awaited and closure-factory cases
   in the corpus. *)
let async_captures_by_value block = block.ab_move

let async_requires_static block =
  block.ab_disposition = Some Async_spawned

(* When the body runs, by disposition.  In every case
   creating the block runs nothing: a future is lazy
   until polled. *)
type async_run_timing =
  | Run_on_scheduler (* spawned task *)
  | Run_at_await_point (* awaited in place *)
  | Run_per_factory_call (* retry/init combinator *)

let async_run_timing = function
  | Async_spawned -> Run_on_scheduler
  | Async_awaited -> Run_at_await_point
  | Async_closure_factory -> Run_per_factory_call

(* ---------- unsafe blocks ---------- *)

type unsafe_class =
  | Unsafe_ffi_call (* libsqlite3_sys C call *)
  | Unsafe_raw_deref (* raw pointer field read *)
  | Unsafe_fn_pointer_call (* xRead fn-pointer call *)

let unsafe_class_name = function
  | Unsafe_ffi_call -> "ffi_call"
  | Unsafe_raw_deref -> "raw_deref"
  | Unsafe_fn_pointer_call -> "fn_pointer_call"

type unsafe_block = {
  ub_class : unsafe_class;
  ub_body : string;
}

let classify_unsafe_body body =
  if contains_sub "libsqlite3_sys::sqlite3_" body then
    Unsafe_ffi_call
  else if contains_sub ".xRead" body then
    Unsafe_fn_pointer_call
  else Unsafe_raw_deref

let parse_unsafe_block text =
  let s = trim text in
  let header_len = String.length "unsafe {" in
  let body =
    if starts_with "unsafe {" s && ends_with "}" s then
      trim
        (String.sub s header_len
           (String.length s - header_len - 1))
    else s
  in
  { ub_class = classify_unsafe_body body; ub_body = body }

(* The proof obligations the caller discharges, per
   content class.  Every block in the corpus carries
   a SAFETY comment naming the argument; the comment
   is part of the discipline, not decoration. *)
let unsafe_obligations = function
  | Unsafe_ffi_call ->
      [ "pointer arguments valid for the C contract";
        "out-parameters writable and correctly typed";
        "guarded connection alive for the call" ]
  | Unsafe_raw_deref ->
      [ "pointer non-null and aligned";
        "pointee live and owned by the guard";
        "no aliasing mutable borrow" ]
  | Unsafe_fn_pointer_call ->
      [ "function pointer present and non-null";
        "signature matches the C ABI";
        "buffer space as the contract states" ]

let unsafe_requires_safety_comment _block = true

(* ---------- future execution model ---------- *)

type 'a poll = Poll_pending | Poll_ready of 'a

(* A future is a resumable computation: each poll
   runs it to its next await point (Pending) or to
   completion (Ready).  Polling after Ready is a
   contract violation; dropping before Ready cancels
   it. *)
type future_state =
  | Fut_unpolled
  | Fut_suspended of int (* polls so far *)
  | Fut_ready
  | Fut_dropped

type 'a future = {
  mutable fut_state : future_state;
  fut_step : int -> 'a poll;
}

let make_future step =
  { fut_state = Fut_unpolled; fut_step = step }

let poll_future future =
  match future.fut_state with
  | Fut_ready | Fut_dropped -> None
  | Fut_unpolled | Fut_suspended _ ->
      let polls =
        match future.fut_state with
        | Fut_suspended n -> n + 1
        | _ -> 1
      in
      (match future.fut_step polls with
       | Poll_pending ->
           future.fut_state <- Fut_suspended polls;
           Some Poll_pending
       | Poll_ready value ->
           future.fut_state <- Fut_ready;
           Some (Poll_ready value))

(* Cancellation: dropping a suspended future runs
   the destructors of its captured state and the code
   after the current await never executes. *)
let drop_future future =
  match future.fut_state with
  | Fut_ready -> ()
  | _ -> future.fut_state <- Fut_dropped

(* An async block is lazy: constructing it runs no
   body code; the first poll runs to the first await
   point. *)
let make_async_block body = make_future body

(* Drive a future to completion, bounded by fuel.
   Returns the value (if any) and the number of
   suspensions. *)
let run_future ~fuel future =
  let rec go fuel suspensions =
    if fuel <= 0 then (None, suspensions)
    else
      match poll_future future with
      | Some Poll_pending -> go (fuel - 1) (suspensions + 1)
      | Some (Poll_ready value) -> (Some value, suspensions)
      | None -> (None, suspensions)
  in
  go fuel 0

(* The [await?] decision (363 sites): Pending
   suspends the enclosing task; Ready (Ok v) resumes
   with [v]; Ready (Err e) returns [Err e] from the
   enclosing function at once. *)
type 'a await_question_outcome =
  | Await_suspend
  | Await_resume of 'a
  | Await_return_err of string

let await_question = function
  | Poll_pending -> Await_suspend
  | Poll_ready (Ok value) -> Await_resume value
  | Poll_ready (Error message) -> Await_return_err message

(* A chained call after [.await] (43 sites: map_err,
   context, map, ...) applies to the Ready value
   only; on Pending the chain does not run. *)
let await_chain f = function
  | Poll_pending -> Poll_pending
  | Poll_ready value -> Poll_ready (f value)

(* A spawned task is polled by the scheduler, not by
   the spawner; awaiting its handle yields the task
   output, and aborting the handle drops the future
   at its current await point. *)
type 'a join_outcome =
  | Join_completed of 'a
  | Join_aborted
  | Join_panicked of string

let join_outcome_of_poll = function
  | Poll_ready value -> Some (Join_completed value)
  | Poll_pending -> None

(* ---------- checks ---------- *)

let checks =
  [ ( "await site strips only the final suffix",
      (parse_await_site ~form:"question"
         "self.pool.begin().await")
        .aw_receiver
      = "self.pool.begin()"
      && (parse_await_site ~form:"question"
            "tokio::fs::File::open(directory).await?.sync_all().await")
           .aw_receiver
         = "tokio::fs::File::open(directory).await?.sync_all()" );
    ( "await following forms round-trip",
      List.for_all
        (fun name ->
          match await_following_of_form name with
          | Some following ->
              await_following_name following = name
          | None -> false)
        [ "question"; "semicolon"; "close_brace"; "chain";
          "open_brace"; "comma"; "close_paren"; "else" ]
      && await_following_of_form "bogus" = None );
    ( "receiver shape call names the final call",
      receiver_shape
        "sqlx::query(\"SELECT 1\").bind(id).fetch_one(&pool)"
      = Receiver_call "fetch_one"
      && receiver_shape "tx.commit()" = Receiver_call "commit"
      && receiver_shape "self.diagnostic_logs_pool()?.begin()"
         = Receiver_call "begin" );
    ( "receiver shape async block and ident",
      receiver_shape "async { self.next_line().await }"
      = Receiver_async_block
      && receiver_shape "async move { work().await }"
         = Receiver_async_block
      && receiver_shape "rx" = Receiver_ident "rx"
      && receiver_shape "handle" = Receiver_ident "handle" );
    ( "final call name survives raw-string SQL",
      receiver_shape
        "sqlx::query( r#\"INSERT INTO t (a, b) VALUES (?, ?)\"# ) .bind(x) .execute(&pool)"
      = Receiver_call "execute" );
    ( "receiver roots",
      receiver_root "self.pool.begin()" = Root_self
      && receiver_root "self .memories_v2 .get_or_try_init(f)"
         = Root_self
      && receiver_root "Self::scan_paths(vec![], None)"
         = Root_self_path
      && receiver_root "sqlx::query(\"SELECT 1\").execute(p)"
         = Root_sqlx
      && receiver_root "tokio::fs::try_exists(path)"
         = Root_tokio
      && receiver_root "state_db::list_threads_db(ctx)"
         = Root_other_path
      && receiver_root "tx.commit()" = Root_local
      && receiver_root "async { work().await }"
         = Root_async_block );
    ( "async block parse plain and move",
      let plain =
        parse_async_block ~form:"plain_awaited"
          "async { let x = work().await?; Ok(x) }"
      in
      let moved =
        parse_async_block ~form:"move_spawned"
          "async move { writer(&mut state, rx).await }"
      in
      (not plain.ab_move)
      && plain.ab_disposition = Some Async_awaited
      && plain.ab_body = "let x = work().await?; Ok(x)"
      && moved.ab_move
      && moved.ab_disposition = Some Async_spawned );
    ( "async capture and static requirements",
      let spawned =
        parse_async_block ~form:"move_spawned"
          "async move { work().await }"
      in
      let awaited =
        parse_async_block ~form:"plain_awaited"
          "async { work().await }"
      in
      async_captures_by_value spawned
      && async_requires_static spawned
      && not (async_captures_by_value awaited)
      && not (async_requires_static awaited) );
    ( "async run timing by disposition",
      async_run_timing Async_spawned = Run_on_scheduler
      && async_run_timing Async_awaited = Run_at_await_point
      && async_run_timing Async_closure_factory
         = Run_per_factory_call
      && async_disposition_name Async_closure_factory
         = "closure_factory" );
    ( "unsafe block classification",
      (parse_unsafe_block
         "unsafe { libsqlite3_sys::sqlite3_db_config(handle, 1) }")
        .ub_class
      = Unsafe_ffi_call
      && (parse_unsafe_block "unsafe { (*file).pMethods }")
           .ub_class
         = Unsafe_raw_deref
      && (parse_unsafe_block
            "unsafe { let read = (*methods).xRead.context(\"x\")?; read(file) }")
           .ub_class
         = Unsafe_fn_pointer_call );
    ( "unsafe obligations per class",
      List.length (unsafe_obligations Unsafe_ffi_call) = 3
      && List.length (unsafe_obligations Unsafe_raw_deref) = 3
      && List.length
           (unsafe_obligations Unsafe_fn_pointer_call)
         = 3
      && unsafe_requires_safety_comment
           (parse_unsafe_block "unsafe { (*file).pMethods }")
      && unsafe_class_name Unsafe_ffi_call = "ffi_call" );
    ( "future polls pending then ready",
      let future =
        make_future (fun polls ->
            if polls < 3 then Poll_pending else Poll_ready 7)
      in
      poll_future future = Some Poll_pending
      && future.fut_state = Fut_suspended 1
      && poll_future future = Some Poll_pending
      && poll_future future = Some (Poll_ready 7)
      && future.fut_state = Fut_ready );
    ( "polling after ready is a contract violation",
      let future = make_future (fun _ -> Poll_ready 1) in
      poll_future future = Some (Poll_ready 1)
      && poll_future future = None );
    ( "async block is lazy until first poll",
      let ran = ref 0 in
      let block =
        make_async_block (fun _ ->
            incr ran;
            Poll_ready ())
      in
      !ran = 0
      && poll_future block = Some (Poll_ready ())
      && !ran = 1 );
    ( "dropping a suspended future cancels it",
      let future = make_future (fun _ -> Poll_pending) in
      poll_future future = Some Poll_pending
      && (drop_future future;
          future.fut_state = Fut_dropped
          && poll_future future = None) );
    ( "run_future counts suspensions",
      let future =
        make_future (fun polls ->
            if polls <= 2 then Poll_pending
            else Poll_ready "done")
      in
      run_future ~fuel:10 future = (Some "done", 2) );
    ( "run_future fuel bounds a stuck future",
      let future = make_future (fun _ -> Poll_pending) in
      run_future ~fuel:3 future = (None, 3) );
    ( "await question suspends, resumes, propagates",
      await_question Poll_pending = Await_suspend
      && await_question (Poll_ready (Ok 5)) = Await_resume 5
      && await_question (Poll_ready (Error "busy"))
         = Await_return_err "busy" );
    ( "await chain applies only to the ready value",
      await_chain (fun n -> n + 1) Poll_pending = Poll_pending
      && await_chain (fun n -> n + 1) (Poll_ready 1)
         = Poll_ready 2 );
    ( "join outcome only on completion",
      join_outcome_of_poll (Poll_ready 3)
      = Some (Join_completed 3)
      && join_outcome_of_poll Poll_pending = None );
    ( "shape and root names",
      receiver_shape_name (Receiver_call "execute") = "call"
      && receiver_shape_name Receiver_async_block
         = "async_block"
      && receiver_shape_name (Receiver_ident "rx") = "ident"
      && receiver_root_name Root_sqlx = "sqlx_path"
      && receiver_root_name Root_self_path = "Self_path" );
    ( "trailing ident and matching paren",
      trailing_ident "sqlx::query" = "query"
      && trailing_ident "tx.commit" = "commit"
      && trailing_ident "foo()" = ""
      && matching_open_paren "f(g(1), 2)" = 1 ) ]

let check_count = List.length checks
