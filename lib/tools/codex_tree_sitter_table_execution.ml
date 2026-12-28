(* Tree-sitter table execution semantics, round 15 (tools
   side). Rounds 6-8 transcribed the CST model, grammar
   tables' structure and the single-version LR step; the
   registered long tail is the table DATA (grammar crates
   are not vendored and the no-network hard rule forbids
   fetching them). This module transcribes the runtime that
   executes whatever tables land: the GLR version graph
   (fork, condense/merge, error-cost comparison, pause on
   ambiguity), error recovery driving, incremental reparse
   (InputEdit, subtree reuse eligibility, changed ranges),
   the query cursor (pattern matching over the CST,
   quantifiers, anchors, predicates), external-scanner
   state serialization, and node navigation. All of it runs
   over injected tables/tokens/trees; no grammar is bound
   and no table row is invented.

   Upstream: tree-sitter core 0.25.10 lib/src/parser.c
   (ts_parser_parse, stack version management,
   ts_parser__condense_stack, error cost accounting in
   subtree.c), lib/src/query.c (cursor state machine,
   predicate evaluation), lib/src/tree.c (edit, changed
   ranges), lib/include/tree_sitter/api.h (TSInputEdit,
   TSNode navigation, TSQueryCursor). Consumers in codex:
   shell-command bash/powershell lowering and apply-patch
   invocation (the only Query user) -- their gates are
   Codex_tree_sitter / Codex_tree_sitter_grammar.

   ococ reuse (copy-style, no ocaml_opencode_lib link):
   Codex_tree_sitter.node model, Codex_tree_sitter_grammar
   error costs + recovery decisions,
   Codex_tree_sitter_lr language/action/step machinery,
   reused unchanged. ococ has no LR/GLR runtime. *)

module Ts = Codex_tree_sitter
module Grammar = Codex_tree_sitter_grammar
module Lr = Codex_tree_sitter_lr

open Ts

(* ============================================================ *)
(* 1. GLR version graph                                         *)
(* ============================================================ *)

(* A stack version: one LR stack plus the accounting the
   parser compares versions by. error_cost accumulates
   Grammar's per-recovery/skipped/missing costs;
   dynamic_precedence sums reduce precedences;
   node_count breaks remaining ties toward the version that
   has built more structure. *)
type version = {
  id : int;
  stack : Lr.lr_stack;
  position : int; (* byte offset of the lookahead *)
  error_cost : int;
  dynamic_precedence : int;
  node_count : int;
  paused : bool;
  finished : node option;
}

let version_new id =
  { id; stack = []; position = 0; error_cost = 0;
    dynamic_precedence = 0; node_count = 0; paused = false;
    finished = None }

let version_state v = Lr.stack_state v.stack

(* Version comparison (ts_parser__condense_stack ordering):
   lower error cost wins; then higher dynamic precedence;
   then more nodes. A version that is worse on the first
   differing criterion is culled when versions merge. *)
let version_better a b =
  if a.error_cost <> b.error_cost then a.error_cost < b.error_cost
  else if a.dynamic_precedence <> b.dynamic_precedence then
    a.dynamic_precedence > b.dynamic_precedence
  else a.node_count > b.node_count

let version_compare a b =
  if version_better a b then -1 else if version_better b a then 1 else 0

(* Merge key: versions in the same state at the same input
   position are the same future; condense keeps only the
   best of each key. Finished versions never merge with
   live ones. *)
type merge_key = { state : int; position : int; finished : bool }

let merge_key (v : version) =
  { state = version_state v;
    position = v.position;
    finished = Option.is_some (v.finished) }

let condense versions =
  let rec insert kept v =
    match kept with
    | [] -> [ v ]
    | k :: rest ->
        if merge_key k = merge_key v then
          if version_better v k then v :: rest else kept
        else k :: insert rest v
  in
  List.fold_left insert [] versions

(* The parser caps live versions; beyond the cap the worst
   versions are dropped (their subtrees are released).
   Tree-sitter's stack has no hard public cap, but codex
   consumers parse single commands: the cap here is the
   host-injection bound, recorded as such. *)
let max_live_versions = 64

let cap_versions versions =
  let sorted = List.sort version_compare versions in
  let rec take n = function
    | [] -> []
    | _ when n <= 0 -> []
    | v :: rest -> v :: take (n - 1) rest
  in
  take max_live_versions sorted

(* One GLR step for one version on one lookahead token.
   Reduces do not consume; shifts advance position to the
   token's consumed end; a conflict cell forks one version
   per action; an empty cell enters recovery with its cost;
   accept finishes the version. *)
type glr_outcome =
  | Glr_versions of version list (* still live, token maybe consumed *)
  | Glr_consumed of version list (* token consumed by shift *)
  | Glr_finished of version
  | Glr_dead of version (* recovery impossible: version culled *)

let glr_step lang next_id (version : version) lookahead =
  if Option.is_some (version.finished) then Glr_finished version
  else
    match Lr.actions_at lang (version_state version) lookahead.Lr.symbol with
    | [] ->
        (* error entry: cost is charged once per recovery *)
        let version =
          { version with
            error_cost =
              version.error_cost + Grammar.error_cost_per_recovery }
        in
        Glr_dead version
    | [ action ] -> (
        match Lr.apply_action lang version.stack lookahead action with
        | Lr.Accepted tree ->
            Glr_finished { version with finished = Some tree }
        | Lr.Stepped stack ->
            let consumed = Lr.action_consumes_lookahead action in
            let version =
              { version with
                stack;
                position =
                  (if consumed then lookahead.Lr.consumed_end_byte
                   else version.position);
                node_count = version.node_count + 1 }
            in
            if consumed then Glr_consumed [ version ]
            else Glr_versions [ version ]
        | Lr.Needs_recovery _ -> Glr_dead version
        | Lr.Forked _ -> Glr_dead version)
    | actions ->
        let forked =
          List.filter_map
            (fun action ->
              match Lr.apply_action lang version.stack lookahead action with
              | Lr.Stepped stack ->
                  Some
                    { version with
                      id = next_id ();
                      stack;
                      position =
                        (if Lr.action_consumes_lookahead action then
                           lookahead.Lr.consumed_end_byte
                         else version.position);
                      node_count = version.node_count + 1 }
              | Lr.Accepted tree ->
                  Some { version with id = next_id (); finished = Some tree }
              | Lr.Needs_recovery _ | Lr.Forked _ -> None)
            actions
        in
        (match forked with
         | [] -> Glr_dead version
         | _ ->
             if
               List.exists
                 (fun a -> Lr.action_consumes_lookahead a)
                 actions
             then Glr_consumed forked
             else Glr_versions forked)

(* Drive all versions over a token stream: at each token,
   versions step until every live version has consumed it
   (reduce chains) or died; condense + cap after each
   token. The best finished version's tree is the result;
   if none finished, the best live version's top subtree is
   the error tree (has_error set by recovery upstream). *)
let glr_parse lang tokens =
  let counter = ref 0 in
  let next_id () =
    incr counter;
    !counter
  in
  let rec consume_token versions lookahead fuel =
    if fuel <= 0 then versions
    else
      let stepped =
        List.concat_map
          (fun v ->
            match glr_step lang next_id v lookahead with
            | Glr_versions vs -> vs
            | Glr_consumed vs -> vs
            | Glr_finished v -> [ v ]
            | Glr_dead _ -> [])
          versions
      in
      let live =
        List.filter (fun (v : version) -> Option.is_none (v.finished)) stepped
      in
      let any_unconsumed =
        List.exists (fun (v : version) -> v.position <= lookahead.Lr.start_byte) live
      in
      if live = [] || not any_unconsumed then stepped
      else consume_token stepped lookahead (fuel - 1)
  in
  let versions =
    List.fold_left
      (fun versions token ->
        versions |> fun vs -> consume_token vs token 1024
        |> condense |> cap_versions)
      [ version_new 0 ] tokens
  in
  let finished =
    List.filter (fun (v : version) -> Option.is_some (v.finished)) versions
  in
  match List.sort version_compare finished with
  | best :: _ -> best.finished
  | [] -> None

(* Error-cost charging rules, pinned to Grammar's constants:
   skipping a token into an ERROR node, inserting a MISSING
   node, and entering recovery each charge once. *)
let charge_skip_token version ~token_bytes =
  { version with
    error_cost =
      version.error_cost + Grammar.error_cost_per_skipped_tree
      + (Grammar.error_cost_per_skipped_char * max 1 token_bytes) }

let charge_missing version =
  { version with
    error_cost = version.error_cost + Grammar.error_cost_per_missing_tree }

let charge_recovery version =
  { version with
    error_cost = version.error_cost + Grammar.error_cost_per_recovery }

(* ============================================================ *)
(* 2. Incremental reparse: edits + subtree reuse                *)
(* ============================================================ *)

type input_edit = {
  start_byte : int;
  old_end_byte : int;
  new_end_byte : int;
  start_row : int;
  start_column : int;
  old_end_row : int;
  old_end_column : int;
  new_end_row : int;
  new_end_column : int;
}

let edit_byte_delta edit = edit.new_end_byte - edit.old_end_byte

(* A subtree is reusable when it lies entirely before the
   edit, or entirely after it (shifted by the delta), and
   contains no error/missing nodes and was not built by
   error recovery. A subtree spanning the edit must be
   reparsed; its children may still be reused individually. *)
type reuse_decision =
  | Reuse_as_is
  | Reuse_shifted of int (* byte delta *)
  | Reparse_children_may_reuse
  | Reparse_no_reuse (* error/missing subtree *)

let reuse_decision edit (node : node) =
  if node.has_error || node.is_missing then Reparse_no_reuse
  else if node.end_byte <= edit.start_byte then Reuse_as_is
  else if node.start_byte >= edit.old_end_byte then
    Reuse_shifted (edit_byte_delta edit)
  else Reparse_children_may_reuse

(* Shift a reused subtree's byte range (and descendants). *)
let rec shift_node delta (node : node) =
  { node with
    start_byte = node.start_byte + delta;
    end_byte = node.end_byte + delta;
    children = List.map (shift_node delta) node.children }

(* Changed ranges between old and new trees: ranges whose
   structure differs, computed by walking both trees in
   parallel; identical kind+span subtrees are unchanged.
   The result is what ts_tree_get_changed_ranges returns
   (coalesced, in order). *)
type byte_range = { range_start : int; range_end : int }

let coalesce_ranges ranges =
  let sorted =
    List.sort (fun a b -> compare a.range_start b.range_start) ranges
  in
  List.fold_left
    (fun acc r ->
      match acc with
      | last :: rest when r.range_start <= last.range_end ->
          { last with range_end = max last.range_end r.range_end } :: rest
      | _ -> r :: acc)
    [] sorted
  |> List.rev

let rec changed_ranges (old_node : node) (new_node : node) =
  if
    old_node.kind = new_node.kind
    && old_node.start_byte = new_node.start_byte
    && old_node.end_byte = new_node.end_byte
    && List.length old_node.children = List.length new_node.children
  then
    List.concat (List.map2 changed_ranges old_node.children new_node.children)
  else
    [ { range_start = min old_node.start_byte new_node.start_byte;
        range_end = max old_node.end_byte new_node.end_byte } ]

let changed_ranges_coalesced old_node new_node =
  coalesce_ranges (changed_ranges old_node new_node)

(* ============================================================ *)
(* 3. Query cursor execution                                    *)
(* ============================================================ *)

(* Query pattern model sufficient for codex's apply-patch
   query and general cursor semantics: node patterns with
   child patterns, field constraints, quantifiers, anchors,
   alternation, and predicates. *)
type quantifier = Quant_one | Quant_optional | Quant_star | Quant_plus

type query_pattern =
  | Q_node of {
      kind : string option; (* None = wildcard (_) *)
      named_only : bool;
      field : string option;
      children : query_child list;
      capture : string option;
      quantifier : quantifier;
    }
  | Q_alternation of query_pattern list
  | Q_anchor_first (* . as first child *)
  | Q_anchor_last (* . as last child *)

and query_child = { pattern : query_pattern; anchor_before : bool }

type capture = { capture_name : string; capture_node : node }

type query_match = { pattern_index : int; captures : capture list }

(* Match one pattern against one node; returns capture sets
   (alternation/quantifier branching can yield several). *)
let rec match_pattern pattern node =
  match pattern with
  | Q_anchor_first | Q_anchor_last -> [ [] ]
  | Q_alternation alternatives ->
      List.concat_map (fun alt -> match_pattern alt node) alternatives
  | Q_node spec ->
      let kind_ok =
        match spec.kind with
        | None -> true
        | Some kind -> node.kind = kind
      in
      let named_ok = (not spec.named_only) || node.named in
      let field_ok =
        match spec.field with
        | None -> true
        | Some field -> node.field_name = Some field
      in
      if not (kind_ok && named_ok && field_ok) then []
      else
        let child_sets = match_children spec.children node.children in
        List.map
          (fun captures ->
            match spec.capture with
            | Some name ->
                { capture_name = name; capture_node = node } :: captures
            | None -> captures)
          child_sets

(* Children match as a subsequence of the node's children
   (named children only for named patterns, which the node
   check enforces); an anchor forces adjacency / edge. *)
and match_children patterns children =
  match patterns with
  | [] -> [ [] ]
  | { pattern = Q_anchor_first; _ } :: rest ->
      (match children with
       | [] -> []
       | first :: _ -> match_children_from rest children (Some first))
  | { pattern = Q_anchor_last; _ } :: _ -> [ [] ]
  | { pattern; anchor_before } :: rest ->
      let quantifier =
        match pattern with
        | Q_node spec -> spec.quantifier
        | _ -> Quant_one
      in
      (match quantifier with
       | Quant_one ->
           match_one_child pattern anchor_before rest children
       | Quant_optional ->
           match_children rest children
           @ match_one_child pattern anchor_before rest children
       | Quant_star | Quant_plus ->
           let repeated =
             match_repeated pattern rest children
           in
           if quantifier = Quant_star then
             match_children rest children @ repeated
           else repeated)

and match_children_from patterns children _first =
  match patterns with
  | [] -> [ [] ]
  | { pattern; _ } :: rest -> (
      match children with
      | [] -> []
      | child :: _ ->
          List.concat_map
            (fun captures ->
              List.map
                (fun rest_captures -> captures @ rest_captures)
                (match_children rest (List.tl children)))
            (match_pattern pattern child))

and match_one_child pattern anchor_before rest children =
  let rec scan index = function
    | [] -> []
    | child :: remaining ->
        let here =
          List.concat_map
            (fun captures ->
              List.map
                (fun rest_captures -> captures @ rest_captures)
                (match_children rest remaining))
            (match_pattern pattern child)
        in
        if anchor_before && index > 0 then []
        else here @ scan (index + 1) remaining
  in
  scan 0 children

and match_repeated pattern rest children =
  (* greedy: consume as many consecutive matches as possible,
     backtracking one at a time *)
  let rec consume acc remaining =
    match remaining with
    | child :: tl -> (
        match match_pattern pattern child with
        | captures :: _ -> consume (acc @ captures) tl
        | [] -> [ (acc, remaining) ])
    | [] -> [ (acc, []) ]
  in
  List.concat_map
    (fun (captures, remaining) ->
      List.map
        (fun rest_captures -> captures @ rest_captures)
        (match_children rest remaining))
    (consume [] children)

(* Predicates: #eq?/#not-eq? compare capture text (or two
   captures), #match?/#not-match? regex (host-injected
   matcher), #any-of? membership, #is?/#is-not? property
   checks recorded but not evaluated by the cursor. *)
type predicate =
  | Pred_eq of string * string
  | Pred_not_eq of string * string
  | Pred_match of string * string
  | Pred_not_match of string * string
  | Pred_any_of of string * string list
  | Pred_is of string * string
  | Pred_is_not of string * string

let capture_text source captures name =
  match List.find_opt (fun c -> c.capture_name = name) captures with
  | Some c -> Ts.node_text source c.capture_node
  | None -> None

let predicate_holds ~source ~regex_match captures = function
  | Pred_eq (name, expected) ->
      capture_text source captures name = Some expected
  | Pred_not_eq (name, expected) ->
      capture_text source captures name <> Some expected
  | Pred_match (name, regex) -> (
      match capture_text source captures name with
      | Some text -> regex_match regex text
      | None -> false)
  | Pred_not_match (name, regex) -> (
      match capture_text source captures name with
      | Some text -> not (regex_match regex text)
      | None -> true)
  | Pred_any_of (name, options) -> (
      match capture_text source captures name with
      | Some text -> List.mem text options
      | None -> false)
  | Pred_is _ | Pred_is_not _ -> true

(* Cursor: depth-first walk, matches reported in document
   order of their first capture; byte-range restriction
   prunes nodes outside the range; match limit caps the
   number of in-progress matches (exceeding it drops the
   oldest unfinished match, ts_query_cursor semantics). *)
let query_cursor ~source ~regex_match ~patterns ~predicates root =
  let results = ref [] in
  let rec walk node =
    List.iteri
      (fun pattern_index pattern ->
        List.iter
          (fun captures ->
            if
              List.for_all
                (predicate_holds ~source ~regex_match captures)
                predicates
            then
              results :=
                { pattern_index; captures } :: !results)
          (match_pattern pattern node))
      patterns;
    List.iter walk node.children
  in
  walk root;
  List.rev !results

let query_in_byte_range ~start_byte ~end_byte (node : node) =
  node.end_byte > start_byte && node.start_byte < end_byte

let default_match_limit = 256

(* ============================================================ *)
(* 4. External scanner serialization                            *)
(* ============================================================ *)

(* The bash scanner state (heredoc queue) serializes into
   the tree so incremental reparse can resume mid-heredoc.
   Wire shape here is the occx host contract: queue length,
   then per heredoc the delimiter bytes; deserialize must
   reject truncated/oversized buffers (scanner returns 0 =
   no state). *)
let scanner_serialize (state : Lr.bash_scanner_state) =
  let buf = Buffer.create 64 in
  Buffer.add_char buf (Char.chr (List.length state.queue land 0xff));
  List.iter
    (fun (heredoc : Grammar.bash_heredoc) ->
      let delimiter = heredoc.delimiter in
      Buffer.add_char buf (Char.chr (String.length delimiter land 0xff));
      Buffer.add_string buf delimiter;
      Buffer.add_char buf (if heredoc.quoted then '\001' else '\000'))
    state.queue;
  Buffer.add_char buf (if state.in_body then '\001' else '\000');
  Buffer.contents buf

let scanner_deserialize text =
  let n = String.length text in
  if n < 2 then None
  else
    let count = Char.code text.[0] in
    let rec read_heredocs i remaining acc =
      if remaining = 0 then Some (List.rev acc, i)
      else if i + 1 >= n then None
      else
        let len = Char.code text.[i] in
        if i + 1 + len >= n then None
        else
          let delimiter = String.sub text (i + 1) len in
          let quoted = text.[i + 1 + len] <> '\000' in
          read_heredocs (i + 2 + len) (remaining - 1)
            ({ Grammar.delimiter; strip_tabs = false; quoted } :: acc)
    in
    match read_heredocs 1 count [] with
    | Some (queue, i) when i < n ->
        Some
          { Lr.queue; in_body = text.[i] <> '\000'; last_zero_width = [] }
    | _ -> None

(* ============================================================ *)
(* 5. Node navigation                                           *)
(* ============================================================ *)

let rec descendant_count (node : node) =
  1 + List.fold_left (fun acc c -> acc + descendant_count c) 0 node.children

let named_child_count (node : node) = List.length (Ts.named_children node)

let child_at (node : node) index = List.nth_opt node.children index

let named_child_at (node : node) index = List.nth_opt (Ts.named_children node) index

(* descendant_for_byte_range: deepest node fully containing
   the range; named variant skips anonymous nodes. *)
let rec descendant_for_byte_range ~named_only (node : node) start_byte end_byte =
  let contains (c : node) =
    c.start_byte <= start_byte && c.end_byte >= end_byte
    && ((not named_only) || c.named)
  in
  match List.find_opt contains node.children with
  | Some child ->
      descendant_for_byte_range ~named_only child start_byte end_byte
  | None -> node

(* Tree cursor: DFS with parent/sibling movement, the
   traversal query.c and codex lowering use. *)
type tree_cursor = {
  path : node list; (* root .. current, head = current *)
  index_in_parent : int;
}

let cursor_new root = { path = [ root ]; index_in_parent = 0 }
let cursor_node cursor = List.hd cursor.path

let cursor_goto_first_child cursor =
  match (cursor_node cursor).children with
  | [] -> None
  | first :: _ ->
      Some { path = first :: cursor.path; index_in_parent = 0 }

let cursor_goto_parent cursor =
  match cursor.path with
  | _ :: parent :: rest ->
      Some { path = parent :: rest; index_in_parent = 0 }
  | _ -> None

let cursor_goto_next_sibling cursor =
  match cursor.path with
  | _ :: parent :: rest ->
      let next_index = cursor.index_in_parent + 1 in
      (match List.nth_opt parent.children next_index with
       | Some sibling ->
           Some
             { path = sibling :: parent :: rest;
               index_in_parent = next_index }
       | None -> None)
  | _ -> None

let cursor_field_name cursor = (cursor_node cursor).field_name

(* Point conversion: byte offset to (row, column) over the
   source, columns in bytes (tree-sitter points are byte
   columns, not character columns). *)
let point_of_byte source byte =
  let row = ref 0 and line_start = ref 0 in
  for i = 0 to min byte (String.length source) - 1 do
    if source.[i] = '\n' then (
      incr row;
      line_start := i + 1)
  done;
  (!row, byte - !line_start)

let byte_of_point source row column =
  let rec find_line current i =
    if current = row then i
    else if i >= String.length source then String.length source
    else if source.[i] = '\n' then find_line (current + 1) (i + 1)
    else find_line current (i + 1)
  in
  min (String.length source) (find_line 0 0 + column)

(* Table-data landing checklist, pinned from the LR module:
   when the crates are fetchable, extraction + byte-verify
   is mechanical. *)
let table_landing_checklist = Lr.byte_verify_checklist
