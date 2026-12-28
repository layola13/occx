(* Completeness round 39 (2026-12-25), protocol line:
   inherent-method body iteration and abrupt-transfer
   semantics, the second bodied cluster of the round-38
   body occurrence layer.  Six primary lenses are
   cleared whole as one cluster: the iteration family
   (for 141, while 9, loop 7) and the abrupt-transfer
   family without the question lens (return 446, break
   14, continue 42) -- 659 occurrences, registered
   verbatim in
   codex_inherent_body_loop_transfer_registry.ml and
   counted in
   codex_inherent_body_loop_transfer_census.ml.  With
   the round-38 macro lens (324) bodied, the primary
   body occurrences remaining are 4,474 of 5,457
   (let 1,738, if 840, match 366, question 961, await
   557, async block 8, unsafe 4), a raw occurrence sum
   across lenses with no equivalent deduction for
   already-bodied asserts; the secondary overlapping
   lenses stay registered, never added in.

   Corpus shape, audited occurrence by occurrence: no
   loop in the owned crates carries a label and no
   break or continue names one, so every break and
   continue targets the innermost enclosing loop; every
   break and continue is bare (no break value, as
   for/while loops cannot yield one and the plain
   loops here break bare too); 44 returns are bare
   (unit), 422 end at a semicolon and 24 at a match-arm
   comma (the diverging arm form); break splits 12
   semicolon / 2 comma, continue 39 / 3.  Return values
   classify as Ok 121, Err 87, None 61, bare 44, bool
   44, plain expression 23, self/Self 20, path 18,
   Some 16, struct literal 4, parenthesised 4, macro
   2, if/match conditional 2 -- the early-exit idiom is
   dominated by Result and Option exits.  For patterns
   are a single identifier 121 or a pair destructure
   20; iterables borrow shared 27, borrow mutably 9,
   and move by value 105 (one of them the range
   [0..4]).  While splits into while-let 3 (the
   secondary while_let lens of round 38) and plain
   condition 6.  The 7 plain loops sit in rollout (5)
   and state (2) and exit only through break, return,
   or the question lens.

   This module is the semantic home: loop-header and
   transfer parsing, return-value classification,
   pattern and iterable shape, transfer-target
   resolution over a loop-nesting stack (labelled forms
   included, though the corpus has none), and the
   control-flow execution model -- sequencing
   short-circuits on any abrupt transfer, a loop
   consumes its own break and continue, and return
   propagates through every loop to the function.

   ococ overlap registered only; nothing reused. *)

module Body = Codex_inherent_body_surface

let starts_with = Body.starts_with
let trim = Body.trim

let is_ident_char c =
  (c >= 'a' && c <= 'z')
  || (c >= 'A' && c <= 'Z')
  || (c >= '0' && c <= '9')
  || c = '_'

let is_upper c = c >= 'A' && c <= 'Z'

(* The identifier at the head of [s], and the rest. *)
let split_head_ident s =
  let n = String.length s in
  let rec go i =
    if i < n && is_ident_char s.[i] then go (i + 1) else i
  in
  let j = go 0 in
  (String.sub s 0 j, trim (String.sub s j (n - j)))

(* Index of a top-level occurrence of the word [word]
   (depth zero in (), [] and {}, word boundaries on
   both sides), or -1.  String literals are skipped
   whole. *)
let find_top_level_word word s =
  let n = String.length s and w = String.length word in
  let rec go i depth =
    if i >= n then -1
    else
      match s.[i] with
      | '"' -> go (Body.skip_string s i) depth
      | '(' | '[' | '{' -> go (i + 1) (depth + 1)
      | ')' | ']' | '}' -> go (i + 1) (depth - 1)
      | _ ->
          if
            depth = 0 && i + w <= n
            && String.sub s i w = word
            && (i = 0 || not (is_ident_char s.[i - 1]))
            && (i + w >= n || not (is_ident_char s.[i + w]))
          then i
          else go (i + 1) depth
  in
  go 0 0

(* Index of a top-level assignment [=] (not [==], [<=],
   [>=] or [!=]), or -1. *)
let find_top_level_assign s =
  let n = String.length s in
  let rec go i depth =
    if i >= n then -1
    else
      match s.[i] with
      | '"' -> go (Body.skip_string s i) depth
      | '(' | '[' | '{' -> go (i + 1) (depth + 1)
      | ')' | ']' | '}' -> go (i + 1) (depth - 1)
      | '=' when depth = 0 ->
          let prev_ok =
            i = 0
            || not
                 (List.mem s.[i - 1] [ '='; '<'; '>'; '!' ])
          in
          let next_ok = i + 1 >= n || s.[i + 1] <> '=' in
          if prev_ok && next_ok then i else go (i + 1) depth
      | _ -> go (i + 1) depth
  in
  go 0 0

(* ---------- loop headers ---------- *)

type loop_kind = Loop_for | Loop_while | Loop_plain

type loop_header = {
  lh_kind : loop_kind;
  lh_label : string; (* empty when unlabelled *)
  lh_pattern : string option;
    (* for pattern, or while-let pattern *)
  lh_source : string option;
    (* for iterable, or while-let scrutinee *)
  lh_condition : string option; (* plain while *)
  lh_is_while_let : bool;
}

let parse_loop_header ~label text =
  let s = trim text in
  if starts_with "for " s || s = "for" then begin
    let rest = trim (String.sub s 3 (String.length s - 3)) in
    let i = find_top_level_word "in" rest in
    if i < 0 then
      { lh_kind = Loop_for; lh_label = label;
        lh_pattern = Some rest; lh_source = None;
        lh_condition = None; lh_is_while_let = false }
    else
      { lh_kind = Loop_for; lh_label = label;
        lh_pattern =
          Some (trim (String.sub rest 0 i));
        lh_source =
          Some
            (trim
               (String.sub rest (i + 2)
                  (String.length rest - i - 2)));
        lh_condition = None; lh_is_while_let = false }
  end
  else if starts_with "while " s || s = "while" then begin
    let rest = trim (String.sub s 5 (String.length s - 5)) in
    if starts_with "let " rest then begin
      let body = trim (String.sub rest 4 (String.length rest - 4)) in
      let i = find_top_level_assign body in
      if i < 0 then
        { lh_kind = Loop_while; lh_label = label;
          lh_pattern = Some body; lh_source = None;
          lh_condition = None; lh_is_while_let = true }
      else
        { lh_kind = Loop_while; lh_label = label;
          lh_pattern = Some (trim (String.sub body 0 i));
          lh_source =
            Some
              (trim
                 (String.sub body (i + 1)
                    (String.length body - i - 1)));
          lh_condition = None; lh_is_while_let = true }
    end
    else
      { lh_kind = Loop_while; lh_label = label;
        lh_pattern = None; lh_source = None;
        lh_condition = Some rest; lh_is_while_let = false }
  end
  else
    { lh_kind = Loop_plain; lh_label = label;
      lh_pattern = None; lh_source = None;
      lh_condition = None; lh_is_while_let = false }

(* For-pattern shape: a single identifier, a tuple
   destructure of the given arity, or anything else
   (struct patterns and the like, absent here). *)
type pattern_shape =
  | Pattern_ident of string
  | Pattern_tuple of int
  | Pattern_other

let pattern_shape pattern =
  let s = trim pattern in
  let n = String.length s in
  if n >= 2 && s.[0] = '(' && s.[n - 1] = ')' then
    Pattern_tuple
      (List.length
         (Body.split_top_level_args
            (String.sub s 1 (n - 2))))
  else begin
    let head, rest = split_head_ident s in
    if head <> "" && rest = "" then Pattern_ident head
    else Pattern_other
  end

(* How a for iterable is taken: shared borrow, mutable
   borrow, or by value (into_iter). *)
type iterable_borrow =
  | Borrow_shared
  | Borrow_mut
  | Borrow_value

let iterable_borrow iterable =
  let s = trim iterable in
  if starts_with "&mut " s then Borrow_mut
  else if starts_with "&" s then Borrow_shared
  else Borrow_value

(* A range iterable ([0..4], [a..=b]) at top level. *)
let iterable_is_range iterable =
  Body.contains_sub ".." iterable
  && not (starts_with "&" (trim iterable))

(* ---------- transfers ---------- *)

type transfer_kind =
  | Transfer_return
  | Transfer_break
  | Transfer_continue

type transfer = {
  tr_kind : transfer_kind;
  tr_label : string; (* empty when unlabelled *)
  tr_value : string option;
    (* return value, or break value; None when bare *)
}

let parse_transfer text =
  let s = trim text in
  let head, rest = split_head_ident s in
  let kind =
    match head with
    | "return" -> Transfer_return
    | "break" -> Transfer_break
    | _ -> Transfer_continue
  in
  if kind <> Transfer_return && starts_with "'" rest then begin
    (* A labelled break/continue: ['label] then an
       optional break value. *)
    let label, value = split_head_ident (String.sub rest 1 (String.length rest - 1)) in
    { tr_kind = kind;
      tr_label = "'" ^ label;
      tr_value = (if value = "" then None else Some value) }
  end
  else
    { tr_kind = kind; tr_label = "";
      tr_value = (if rest = "" then None else Some rest) }

type return_value_class =
  | Rv_bare
  | Rv_ok
  | Rv_err
  | Rv_some
  | Rv_none
  | Rv_bool
  | Rv_macro
  | Rv_conditional
  | Rv_paren
  | Rv_self
  | Rv_path
  | Rv_struct_literal
  | Rv_tuple_ctor
  | Rv_expr

let classify_return_value = function
  | None -> Rv_bare
  | Some value ->
      let v = trim value in
      let head, rest = split_head_ident v in
      if starts_with "Ok(" v then Rv_ok
      else if starts_with "Err(" v then Rv_err
      else if starts_with "Some(" v then Rv_some
      else if v = "None" then Rv_none
      else if v = "true" || v = "false" then Rv_bool
      else if head <> "" && starts_with "!" rest then Rv_macro
      else if starts_with "if " v || starts_with "match " v
      then Rv_conditional
      else if starts_with "(" v then Rv_paren
      else if head = "self" || head = "Self" then Rv_self
      else if
        head <> "" && is_upper head.[0]
        && starts_with "::" rest
      then Rv_path
      else if
        head <> "" && is_upper head.[0]
        && starts_with "{" rest
      then Rv_struct_literal
      else if
        head <> "" && is_upper head.[0]
        && starts_with "(" rest
      then Rv_tuple_ctor
      else Rv_expr

let return_value_class_name = function
  | Rv_bare -> "bare"
  | Rv_ok -> "ok"
  | Rv_err -> "err"
  | Rv_some -> "some"
  | Rv_none -> "none"
  | Rv_bool -> "bool"
  | Rv_macro -> "macro"
  | Rv_conditional -> "conditional"
  | Rv_paren -> "paren"
  | Rv_self -> "self"
  | Rv_path -> "path"
  | Rv_struct_literal -> "struct_literal"
  | Rv_tuple_ctor -> "tuple_ctor"
  | Rv_expr -> "expr"

(* ---------- transfer targets ---------- *)

(* Where a transfer lands, over the stack of enclosing
   loops (innermost first, each with its label).
   Return always targets the function; an unlabelled
   break/continue the innermost loop; a labelled one
   the named loop, counted out from the innermost.
   Break/continue outside any loop, or naming an
   absent label, is invalid Rust and reported as such
   (the corpus contains neither). *)
type transfer_target =
  | Target_function
  | Target_loop of int (* 0 = innermost *)
  | Target_invalid

let transfer_target ~loops transfer =
  match transfer.tr_kind with
  | Transfer_return -> Target_function
  | Transfer_break | Transfer_continue ->
      if transfer.tr_label = "" then
        match loops with
        | [] -> Target_invalid
        | _ :: _ -> Target_loop 0
      else begin
        let rec go depth = function
          | [] -> Target_invalid
          | label :: rest ->
              if label = transfer.tr_label then
                Target_loop depth
              else go (depth + 1) rest
        in
        go 0 loops
      end

(* ---------- execution model ---------- *)

(* The outcome of executing a statement or block: fall
   through, or one of the three abrupt transfers.
   The payload is the return value, or the break value
   of a plain loop (bare breaks carry None). *)
type 'a flow =
  | Flow_normal
  | Flow_break of 'a option
  | Flow_continue
  | Flow_return of 'a

(* Sequencing: an abrupt outcome short-circuits the
   rest of the block; only fall-through proceeds. *)
let seq_flow first rest =
  match first with
  | Flow_normal -> rest ()
  | abrupt -> abrupt

(* The outcome of a whole loop: it ran to completion,
   was broken out of (with the break value, for a
   plain loop), returned from the function, or -- in
   this bounded model only -- exhausted its fuel.
   Continue never escapes a loop. *)
type 'a loop_result =
  | Loop_completed
  | Loop_broke of 'a option
  | Loop_returned of 'a
  | Loop_fuel_exhausted

(* [for] over a list: the body runs once per element;
   continue skips to the next element, break ends the
   loop early, return leaves the function.  Returns
   the result and the number of body executions. *)
let run_for items body =
  let rec go count = function
    | [] -> (Loop_completed, count)
    | item :: rest -> (
        match body item with
        | Flow_normal | Flow_continue -> go (count + 1) rest
        | Flow_break value -> (Loop_broke value, count + 1)
        | Flow_return value ->
            (Loop_returned value, count + 1))
  in
  go 0 items

(* [while]: the condition is tested before each
   iteration, so a false first test runs the body
   zero times.  Fuel bounds the model; real Rust
   while loops are unbounded. *)
let run_while ~fuel condition body =
  let rec go fuel count =
    if not (condition ()) then (Loop_completed, count)
    else if fuel <= 0 then (Loop_fuel_exhausted, count)
    else
      match body () with
      | Flow_normal | Flow_continue ->
          go (fuel - 1) (count + 1)
      | Flow_break value -> (Loop_broke value, count + 1)
      | Flow_return value -> (Loop_returned value, count + 1)
  in
  go fuel 0

(* [while let]: each step draws an option; [None] is
   the pattern mismatch that ends the loop, [Some x]
   binds and runs the body. *)
let run_while_let draws body =
  let rec go count = function
    | [] -> (Loop_completed, count)
    | None :: _ -> (Loop_completed, count)
    | Some item :: rest -> (
        match body item with
        | Flow_normal | Flow_continue -> go (count + 1) rest
        | Flow_break value -> (Loop_broke value, count + 1)
        | Flow_return value ->
            (Loop_returned value, count + 1))
  in
  go 0 draws

(* Plain [loop]: no test at all; only break, return
   (or the question lens, outside this cluster) ends
   it.  Fuel bounds the model. *)
let run_loop ~fuel body =
  let rec go fuel count =
    if fuel <= 0 then (Loop_fuel_exhausted, count)
    else
      match body () with
      | Flow_normal | Flow_continue ->
          go (fuel - 1) (count + 1)
      | Flow_break value -> (Loop_broke value, count + 1)
      | Flow_return value -> (Loop_returned value, count + 1)
  in
  go fuel 0

(* A loop as a statement in an enclosing block: break
   and completion fall through, return keeps
   propagating.  Fuel exhaustion is a model artefact
   and also falls through here; callers that care
   inspect the loop_result directly. *)
let loop_as_statement = function
  | Loop_completed | Loop_broke _ | Loop_fuel_exhausted ->
      Flow_normal
  | Loop_returned value -> Flow_return value

(* ---------- checks ---------- *)

let checks =
  [ ( "for header split",
      let h =
        parse_loop_header ~label:""
          "for (key, value) in &self.entries"
      in
      h.lh_kind = Loop_for
      && h.lh_pattern = Some "(key, value)"
      && h.lh_source = Some "&self.entries"
      && h.lh_condition = None
      && not h.lh_is_while_let );
    ( "for header in-word inside pattern depth",
      let h =
        parse_loop_header ~label:""
          "for entry in rows.iter().filter(|r| r.in_window)"
      in
      h.lh_pattern = Some "entry"
      && h.lh_source
         = Some "rows.iter().filter(|r| r.in_window)" );
    ( "while-let header split",
      let h =
        parse_loop_header ~label:""
          "while let Some(line) = self.next_line().await?"
      in
      h.lh_kind = Loop_while && h.lh_is_while_let
      && h.lh_pattern = Some "Some(line)"
      && h.lh_source = Some "self.next_line().await?" );
    ( "while condition header",
      let h =
        parse_loop_header ~label:""
          "while selected_keys.len() < n"
      in
      h.lh_kind = Loop_while && not h.lh_is_while_let
      && h.lh_condition = Some "selected_keys.len() < n"
      && h.lh_pattern = None );
    ( "plain loop header",
      let h = parse_loop_header ~label:"" "loop" in
      h.lh_kind = Loop_plain && h.lh_pattern = None
      && h.lh_source = None && h.lh_condition = None );
    ( "labelled header keeps its label",
      let h =
        parse_loop_header ~label:"'outer" "loop"
      in
      h.lh_label = "'outer" && h.lh_kind = Loop_plain );
    ( "pattern shapes",
      pattern_shape "entry" = Pattern_ident "entry"
      && pattern_shape "(key, value)" = Pattern_tuple 2
      && pattern_shape "Some(line)" = Pattern_other );
    ( "iterable borrow and range",
      iterable_borrow "&roots" = Borrow_shared
      && iterable_borrow "&mut policy" = Borrow_mut
      && iterable_borrow "thread_ids" = Borrow_value
      && iterable_is_range "0..4"
      && not (iterable_is_range "&roots") );
    ( "bare transfers",
      let b = parse_transfer "break" in
      let c = parse_transfer "continue" in
      let r = parse_transfer "return" in
      b.tr_kind = Transfer_break && b.tr_value = None
      && b.tr_label = ""
      && c.tr_kind = Transfer_continue
      && c.tr_value = None
      && r.tr_kind = Transfer_return && r.tr_value = None );
    ( "valued and labelled transfers",
      let r = parse_transfer "return Ok(value)" in
      let b = parse_transfer "break 'outer 42" in
      r.tr_value = Some "Ok(value)" && r.tr_label = ""
      && b.tr_kind = Transfer_break
      && b.tr_label = "'outer" && b.tr_value = Some "42" );
    ( "return value classes",
      classify_return_value None = Rv_bare
      && classify_return_value (Some "Ok(x)") = Rv_ok
      && classify_return_value (Some "Err(e)") = Rv_err
      && classify_return_value (Some "Some(x)") = Rv_some
      && classify_return_value (Some "None") = Rv_none
      && classify_return_value (Some "false") = Rv_bool
      && classify_return_value (Some "vec![x]") = Rv_macro
      && classify_return_value (Some "match x { _ => 1 }")
         = Rv_conditional
      && classify_return_value (Some "(a, b)") = Rv_paren
      && classify_return_value (Some "self.clone()")
         = Rv_self
      && classify_return_value (Some "Self::default()")
         = Rv_self
      && classify_return_value (Some "Cow::Borrowed(s)")
         = Rv_path
      && classify_return_value
           (Some "FunctionCallOutputPayload { body }")
         = Rv_struct_literal
      && classify_return_value (Some "Wrapper(x)")
         = Rv_tuple_ctor
      && classify_return_value (Some "dedup(paths)")
         = Rv_expr );
    ( "transfer targets",
      transfer_target ~loops:[ ""; "" ]
        (parse_transfer "break")
      = Target_loop 0
      && transfer_target ~loops:[ ""; "'outer" ]
           (parse_transfer "continue 'outer")
         = Target_loop 1
      && transfer_target ~loops:[ "" ]
           (parse_transfer "return None")
         = Target_function
      && transfer_target ~loops:[]
           (parse_transfer "break")
         = Target_invalid
      && transfer_target ~loops:[ "" ]
           (parse_transfer "break 'missing")
         = Target_invalid );
    ( "sequencing short-circuits",
      seq_flow Flow_normal (fun () -> Flow_return 1)
      = Flow_return 1
      && seq_flow (Flow_return 2) (fun () -> Flow_return 3)
         = Flow_return 2
      && seq_flow Flow_continue (fun () -> Flow_normal)
         = Flow_continue
      && seq_flow (Flow_break None) (fun () -> Flow_normal)
         = Flow_break None );
    ( "for completes and counts",
      run_for [ 1; 2; 3 ] (fun _ -> Flow_normal)
      = (Loop_completed, 3) );
    ( "for continue skips, break ends",
      let seen = ref [] in
      let result, count =
        run_for [ 1; 2; 3; 4 ] (fun x ->
            seen := x :: !seen;
            if x = 2 then Flow_continue
            else if x = 3 then Flow_break None
            else Flow_normal)
      in
      result = Loop_broke None && count = 3
      && List.rev !seen = [ 1; 2; 3 ] );
    ( "for return propagates",
      run_for [ 1; 2; 3 ] (fun x ->
          if x = 2 then Flow_return "early" else Flow_normal)
      = (Loop_returned "early", 2) );
    ( "while tests before first iteration",
      run_while ~fuel:10 (fun () -> false)
        (fun () -> Flow_normal)
      = (Loop_completed, 0) );
    ( "while break and fuel",
      let n = ref 0 in
      let broke, count =
        run_while ~fuel:10
          (fun () -> true)
          (fun () ->
            incr n;
            if !n >= 3 then Flow_break None else Flow_normal)
      in
      broke = Loop_broke None && count = 3
      && run_while ~fuel:2 (fun () -> true)
           (fun () -> Flow_normal)
         = (Loop_fuel_exhausted, 2) );
    ( "while-let ends on mismatch",
      run_while_let [ Some 1; Some 2; None; Some 3 ]
        (fun _ -> Flow_normal)
      = (Loop_completed, 2)
      && run_while_let [ Some 1; Some 2 ] (fun x ->
             if x = 2 then Flow_return x else Flow_normal)
         = (Loop_returned 2, 2) );
    ( "plain loop break value and fuel",
      let n = ref 0 in
      let result, count =
        run_loop ~fuel:10 (fun () ->
            incr n;
            if !n >= 4 then Flow_break (Some !n)
            else Flow_continue)
      in
      result = Loop_broke (Some 4) && count = 4
      && run_loop ~fuel:3 (fun () -> Flow_normal)
         = (Loop_fuel_exhausted, 3) );
    ( "loop as statement",
      loop_as_statement Loop_completed = Flow_normal
      && loop_as_statement (Loop_broke (Some 1))
         = Flow_normal
      && loop_as_statement (Loop_returned 9)
         = Flow_return 9 );
    ( "nested loops: inner break, outer return",
      (* Inner for breaks on its second element; the
         outer for then returns on its second pass. *)
      let outer =
        run_for [ 1; 2; 3 ] (fun pass ->
            let inner, _ =
              run_for [ 10; 20; 30 ] (fun x ->
                  if x = 20 then Flow_break None
                  else Flow_normal)
            in
            match loop_as_statement inner with
            | Flow_normal ->
                if pass = 2 then Flow_return pass
                else Flow_normal
            | abrupt -> abrupt)
      in
      outer = (Loop_returned 2, 2) ) ]

let check_count = List.length checks
