(* Completeness round 41 (2026-12-25), protocol line:
   inherent-method body match semantics, the fourth
   bodied cluster of the round-38 body occurrence
   layer.  One primary lens is cleared whole: the
   match lens, 366 occurrences in 300 of the 1,458
   inherent bodies, registered verbatim (whole match
   expression, whitespace outside string literals
   collapsed, comments removed) in
   codex_inherent_body_match_registry.ml and counted
   in codex_inherent_body_match_census.ml.  With the
   round-38 macro lens (324), the round-39
   loop/transfer cluster (659) and the round-40 effect
   cluster (569) bodied, the primary body occurrences
   remaining are 3,539 of 5,457 (let 1,738, if 840,
   question 961), a raw occurrence sum across lenses
   with no equivalent deduction for already-bodied
   asserts; the secondary overlapping lenses stay
   registered, never added in.  The secondary
   match_arm lens (1,215) is accounted for by this
   cluster: 1,213 arms as written inside the 366
   matches, plus the 2 arms of the one tokio::select!
   in a body with no match keyword
   (SqliteReclamationWorker::spawn).

   Corpus shape, audited occurrence by occurrence:
   protocol 162, app-server-protocol 61, rollout 51,
   history 37, state 33, utils/path-uri 11, prompts 6,
   utils/json-equality 2, utils/model-facing-id 2,
   utils/absolute-path 1, and none in utils/string,
   utils/output-truncation or utils/redacted-string.
   353 occurrences sit in source bodies and 13 in
   macro_rules definition bodies, counted as written:
   12 of those 13 are a single repetition arm
   [$(Pattern => body,)*] (11 in app-server-protocol
   common.rs, 1 in v2/shared.rs), so their arm count
   as written is 1 however many variants they expand
   to; the thirteenth (into_client_response) is a
   repetition arm plus 2 concrete arms.  The other 6
   single-arm matches are source matches with one
   exhaustive arm.  Arm counts as
   written: 1 arm 18, 2 arms 193, 3 arms 82, 4 arms
   34, 5 arms 11, 6 arms 7, 7 arms 6, and a long tail
   to the widest, 43 arms
   (ThreadHistoryBuilder::handle_event); 1,213 arms
   in all, 240 of them with a block body.  The
   busiest body matches 6 times
   (StateRuntime::init_inner); 42 matches sit inside
   another match, 2 of those at nesting depth 2.
   Scrutinees: [self] 125, a bare identifier 120
   (item 16, part 8, value and c 7 each), a reference
   37, a method call 34, a field path 21, a plain
   call 15, a tuple 11, and a [?] propagation 3 --
   the match is overwhelmingly over a value already
   in hand, not over a fresh computation.  Arm
   patterns: tuple variant 359, plain path 313,
   struct variant 207, or-pattern 128, wildcard 76,
   string literal 51, binding-or-const 30, tuple 30,
   macro metavariable 13, at-binding 2, slice 1,
   numeric literal 3 (0, 1 and the 2.. range); 197 arms carry a [..] rest,
   46 arms in 39 matches carry a guard, and no arm
   uses a [ref] or [mut] binding -- match ergonomics
   (default binding modes) does that work.  The
   commonest single pattern is the wildcard (76),
   then [Err(err)] 28 and [None] 27: the
   Result/Option two-arm match is the idiom of the
   owned crates.

   This module is the semantic home: match-expression
   parsing (scrutinee, arm segmentation with pattern,
   guard and body, macro-repetition arms), scrutinee
   and pattern shape classification, and the
   evaluation model -- arms are tried in written
   order, the first whose pattern matches and whose
   guard (if any) holds wins, a failing guard falls
   through to the next arm, bindings from the winning
   pattern are in scope in its guard and body, a
   wildcard or binding arm is a catch-all that makes
   later arms unreachable, and a match with no
   catch-all is exhaustive by compiler check rather
   than by a default arm, so evaluation never falls
   off the end of a well-typed match.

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

let is_space c = c = ' ' || c = '\t' || c = '\n' || c = '\r'

(* ---------- literal-aware scanning ---------- *)

(* If a string, raw-string, byte-string or char literal
   starts at [i], the index just past it; otherwise
   [None].  A lifetime tick is not a char literal. *)
let rec literal_end s i =
  let n = String.length s in
  let string_from j =
    let rec go k =
      if k >= n then n
      else if s.[k] = '\\' then go (k + 2)
      else if s.[k] = '"' then k + 1
      else go (k + 1)
    in
    go j
  in
  let raw_from j =
    (* j at the opening quote, hashes counted before it *)
    let rec hashes k acc =
      if k < i then acc
      else if s.[k] = '#' then hashes (k - 1) (acc + 1)
      else acc
    in
    let h = hashes (j - 1) 0 in
    let closing = "\"" ^ String.make h '#' in
    let rec go k =
      if k + String.length closing > n then n
      else if String.sub s k (String.length closing) = closing
      then k + String.length closing
      else go (k + 1)
    in
    go (j + 1)
  in
  if i >= n then None
  else if s.[i] = '"' then Some (string_from (i + 1))
  else if
    s.[i] = 'b' && i + 1 < n && s.[i + 1] = '"'
    && (i = 0 || not (is_ident_char s.[i - 1]))
  then Some (string_from (i + 2))
  else if
    (s.[i] = 'r'
     || (s.[i] = 'b' && i + 1 < n && s.[i + 1] = 'r'))
    && (i = 0 || not (is_ident_char s.[i - 1]))
  then begin
    let j = if s.[i] = 'r' then i + 1 else i + 2 in
    let rec skip_hashes k =
      if k < n && s.[k] = '#' then skip_hashes (k + 1) else k
    in
    let q = skip_hashes j in
    if q < n && s.[q] = '"' then Some (raw_from q) else None
  end
  else if s.[i] = '\'' then begin
    if i + 2 < n && s.[i + 2] = '\'' && s.[i + 1] <> '\\'
    then Some (i + 3)
    else if i + 1 < n && s.[i + 1] = '\\' then begin
      let rec go k =
        if k >= n then n
        else if s.[k] = '\'' then k + 1
        else go (k + 1)
      in
      Some (go (i + 2))
    end
    else None
  end
  else if
    s.[i] = 'b' && i + 1 < n && s.[i + 1] = '\''
    && (i = 0 || not (is_ident_char s.[i - 1]))
  then begin
    match literal_end s (i + 1) with
    | Some _ as r -> r
    | None -> None
  end
  else None

(* Count [match] keywords outside literals, as whole
   words: [matches!] and a field or method named match
   after a dot do not count. *)
let count_match_keywords s =
  let n = String.length s in
  let rec go i acc =
    if i >= n then acc
    else
      match literal_end s i with
      | Some j -> go j acc
      | None ->
          if
            i + 5 <= n
            && String.sub s i 5 = "match"
            && (i = 0
                || (not (is_ident_char s.[i - 1]))
                   && s.[i - 1] <> '.')
            && (i + 5 = n || not (is_ident_char s.[i + 5]))
          then go (i + 5) (acc + 1)
          else go (i + 1) acc
  in
  go 0 0

(* ---------- scrutinee shape ---------- *)

type scrutinee_shape =
  | Scrut_self
  | Scrut_ident
  | Scrut_ref
  | Scrut_method_call
  | Scrut_field_path
  | Scrut_call
  | Scrut_tuple
  | Scrut_question
  | Scrut_other

let scrutinee_shape_name = function
  | Scrut_self -> "self"
  | Scrut_ident -> "ident"
  | Scrut_ref -> "ref"
  | Scrut_method_call -> "method_call"
  | Scrut_field_path -> "field_path"
  | Scrut_call -> "call"
  | Scrut_tuple -> "tuple"
  | Scrut_question -> "question"
  | Scrut_other -> "other"

let is_ident s =
  let n = String.length s in
  n > 0
  && (let c = s.[0] in
      (c >= 'a' && c <= 'z')
      || (c >= 'A' && c <= 'Z') || c = '_')
  &&
  let rec go i = i >= n || (is_ident_char s.[i] && go (i + 1)) in
  go 1

let is_path_chars s =
  let n = String.length s in
  n > 0
  &&
  let rec go i =
    i >= n
    || ((is_ident_char s.[i] || s.[i] = ':' || s.[i] = '.')
        && go (i + 1))
  in
  go 0

(* A [.name(] method-call head anywhere in the text,
   outside literals. *)
let has_method_call s =
  let n = String.length s in
  let rec go i =
    if i >= n then false
    else
      match literal_end s i with
      | Some j -> go j
      | None ->
          if s.[i] = '.' && i + 1 < n && is_ident_char s.[i + 1]
          then begin
            let rec ident_end k =
              if k < n && is_ident_char s.[k] then ident_end (k + 1)
              else k
            in
            let e = ident_end (i + 1) in
            let rec skip_ws k =
              if k < n && is_space s.[k] then skip_ws (k + 1) else k
            in
            let p = skip_ws e in
            (p < n && s.[p] = '(') || go (i + 1)
          end
          else go (i + 1)
  in
  go 0

let scrutinee_shape scrutinee =
  let s = trim scrutinee in
  let n = String.length s in
  if s = "self" then Scrut_self
  else if n > 0 && s.[0] = '&' then Scrut_ref
  else if n > 0 && s.[0] = '(' then Scrut_tuple
  else if n > 0 && s.[n - 1] = '?' then Scrut_question
  else if is_ident s then Scrut_ident
  else if has_method_call s then Scrut_method_call
  else if contains_sub "(" s then Scrut_call
  else if is_path_chars s then Scrut_field_path
  else Scrut_other

(* ---------- arm segmentation ---------- *)

type match_arm = {
  ma_pattern : string;
  ma_guard : string option;
  ma_body : string;
}

type match_expr = {
  mx_scrutinee : string;
  mx_shape : scrutinee_shape;
  mx_arms : match_arm list;
  mx_macro_repetition : bool;
}

(* Split a pattern head into pattern and guard at the
   top-level [ if ]. *)
let split_guard head =
  let n = String.length head in
  let rec go i brace paren bracket =
    if i >= n then (trim head, None)
    else
      match literal_end head i with
      | Some j -> go j brace paren bracket
      | None ->
          let c = head.[i] in
          if
            brace = 0 && paren = 0 && bracket = 0
            && i + 4 <= n
            && String.sub head i 4 = " if "
          then
            ( trim (String.sub head 0 i),
              Some (trim (String.sub head (i + 4) (n - i - 4))) )
          else if c = '{' then go (i + 1) (brace + 1) paren bracket
          else if c = '}' then go (i + 1) (brace - 1) paren bracket
          else if c = '(' then go (i + 1) brace (paren + 1) bracket
          else if c = ')' then go (i + 1) brace (paren - 1) bracket
          else if c = '[' then go (i + 1) brace paren (bracket + 1)
          else if c = ']' then go (i + 1) brace paren (bracket - 1)
          else go (i + 1) brace paren bracket
  in
  go 0 0 0 0

(* Parse a whole match expression as registered:
   [match <scrutinee> { <arms> }].  Macro-repetition
   arms [$(Pattern => body,)*] segment as the single
   arm they are as written. *)
let parse_match text =
  let s = trim text in
  let n = String.length s in
  let scrutinee, open_i =
    if starts_with "match" s then begin
      let rec find_open i paren bracket =
        if i >= n then (trim (String.sub s 5 (n - 5)), n)
        else
          match literal_end s i with
          | Some j -> find_open j paren bracket
          | None ->
              let c = s.[i] in
              if c = '(' then find_open (i + 1) (paren + 1) bracket
              else if c = ')' then
                find_open (i + 1) (paren - 1) bracket
              else if c = '[' then
                find_open (i + 1) paren (bracket + 1)
              else if c = ']' then
                find_open (i + 1) paren (bracket - 1)
              else if c = '{' && paren = 0 && bracket = 0 then
                (trim (String.sub s 5 (i - 5)), i)
              else find_open (i + 1) paren bracket
      in
      find_open 5 0 0
    end
    else ("", n)
  in
  let macro_repetition = ref false in
  let rec skip_separators i =
    if i < n && (is_space s.[i] || s.[i] = ',') then
      skip_separators (i + 1)
    else if i + 1 < n && s.[i] = '$' && s.[i + 1] = '(' then begin
      macro_repetition := true;
      skip_separators (i + 2)
    end
    else if
      i + 1 < n && s.[i] = ')'
      && (s.[i + 1] = '*' || s.[i + 1] = '+' || s.[i + 1] = '?')
    then skip_separators (i + 2)
    else i
  in
  let rec arms_from i acc =
    let i = skip_separators i in
    if i >= n || s.[i] = '}' then List.rev acc
    else begin
      (* pattern head, to the top-level [=>] *)
      let rec find_arrow j brace paren =
        if j >= n then j
        else
          match literal_end s j with
          | Some k -> find_arrow k brace paren
          | None ->
              let c = s.[j] in
              if
                brace = 0 && j + 1 < n && c = '=' && s.[j + 1] = '>'
              then j
              else if c = '{' then find_arrow (j + 1) (brace + 1) paren
              else if c = '}' then
                if brace = 0 then j
                else find_arrow (j + 1) (brace - 1) paren
              else if c = '(' then find_arrow (j + 1) brace (paren + 1)
              else if c = ')' then
                if paren = 0 then j
                else find_arrow (j + 1) brace (paren - 1)
              else find_arrow (j + 1) brace paren
      in
      let arrow = find_arrow i 0 0 in
      if arrow + 1 >= n || s.[arrow] <> '=' then List.rev acc
      else begin
        let pattern, guard =
          split_guard (String.sub s i (arrow - i))
        in
        let body_start =
          let rec skip_ws j =
            if j < n && is_space s.[j] then skip_ws (j + 1) else j
          in
          skip_ws (arrow + 2)
        in
        let body_end =
          if body_start < n && s.[body_start] = '{' then begin
            let rec block j brace =
              if j >= n then n
              else
                match literal_end s j with
                | Some k -> block k brace
                | None ->
                    if s.[j] = '{' then block (j + 1) (brace + 1)
                    else if s.[j] = '}' then
                      if brace = 1 then j + 1
                      else block (j + 1) (brace - 1)
                    else block (j + 1) brace
            in
            block body_start 0
          end
          else begin
            let rec expr j brace paren bracket =
              if j >= n then n
              else
                match literal_end s j with
                | Some k -> expr k brace paren bracket
                | None ->
                    let c = s.[j] in
                    if
                      c = ',' && brace = 0 && paren = 0
                      && bracket = 0
                    then j
                    else if c = '{' then
                      expr (j + 1) (brace + 1) paren bracket
                    else if c = '}' then
                      if brace = 0 then j
                      else expr (j + 1) (brace - 1) paren bracket
                    else if c = '(' then
                      expr (j + 1) brace (paren + 1) bracket
                    else if c = ')' then
                      if paren = 0 then j
                      else expr (j + 1) brace (paren - 1) bracket
                    else if c = '[' then
                      expr (j + 1) brace paren (bracket + 1)
                    else if c = ']' then
                      expr (j + 1) brace paren (bracket - 1)
                    else expr (j + 1) brace paren bracket
            in
            expr body_start 0 0 0
          end
        in
        let arm =
          { ma_pattern = pattern;
            ma_guard = guard;
            ma_body =
              trim (String.sub s body_start (body_end - body_start))
          }
        in
        arms_from body_end (arm :: acc)
      end
    end
  in
  let arms =
    if open_i < n then arms_from (open_i + 1) [] else []
  in
  { mx_scrutinee = scrutinee;
    mx_shape = scrutinee_shape scrutinee;
    mx_arms = arms;
    mx_macro_repetition = !macro_repetition }

(* ---------- pattern shape ---------- *)

type pattern_shape =
  | Pat_wildcard
  | Pat_or
  | Pat_string_literal
  | Pat_tuple
  | Pat_slice
  | Pat_ref
  | Pat_binding_or_const
  | Pat_macro_metavar
  | Pat_at_binding
  | Pat_struct
  | Pat_tuple_variant
  | Pat_path
  | Pat_numeric_literal
  | Pat_other

let pattern_shape_name = function
  | Pat_wildcard -> "wildcard"
  | Pat_or -> "or"
  | Pat_string_literal -> "string_literal"
  | Pat_tuple -> "tuple"
  | Pat_slice -> "slice"
  | Pat_ref -> "ref"
  | Pat_binding_or_const -> "binding_or_const"
  | Pat_macro_metavar -> "macro_metavar"
  | Pat_at_binding -> "at_binding"
  | Pat_struct -> "struct"
  | Pat_tuple_variant -> "tuple_variant"
  | Pat_path -> "path"
  | Pat_numeric_literal -> "numeric_literal"
  | Pat_other -> "other"

(* A single [|] that is not part of [||], outside
   literals: an or-pattern separator. *)
let has_or_separator s =
  let n = String.length s in
  let rec go i =
    if i >= n then false
    else
      match literal_end s i with
      | Some j -> go j
      | None ->
          if
            s.[i] = '|'
            && (i = 0 || s.[i - 1] <> '|')
            && (i + 1 >= n || s.[i + 1] <> '|')
          then true
          else go (i + 1)
  in
  go 0

let has_at_binding s =
  let n = String.length s in
  let rec go i =
    if i >= n then false
    else
      match literal_end s i with
      | Some j -> go j
      | None ->
          if
            s.[i] = '@' && i > 0
            && (is_ident_char s.[i - 1] || s.[i - 1] = ' ')
          then true
          else go (i + 1)
  in
  go 0

let pattern_shape pattern =
  let p = trim pattern in
  let n = String.length p in
  if p = "_" then Pat_wildcard
  else if has_or_separator p then Pat_or
  else if
    starts_with "\"" p || starts_with "b\"" p
    || starts_with "r\"" p || starts_with "r#\"" p
    || starts_with "br\"" p || starts_with "br#\"" p
  then Pat_string_literal
  else if n > 0 && p.[0] = '(' then Pat_tuple
  else if n > 0 && p.[0] = '[' then Pat_slice
  else if n > 0 && p.[0] = '&' then Pat_ref
  else if is_ident p then Pat_binding_or_const
  else if contains_sub "$" p then Pat_macro_metavar
  else if has_at_binding p then Pat_at_binding
  else if contains_sub "{" p then Pat_struct
  else if contains_sub "(" p then Pat_tuple_variant
  else if
    n > 0
    && ((p.[0] >= '0' && p.[0] <= '9')
        || (p.[0] = '-' && n > 1 && p.[1] >= '0' && p.[1] <= '9'))
  then Pat_numeric_literal
  else if is_path_chars p then Pat_path
  else Pat_other

let arm_is_wildcard arm = pattern_shape arm.ma_pattern = Pat_wildcard

let arm_has_guard arm = arm.ma_guard <> None

let arm_is_or arm = pattern_shape arm.ma_pattern = Pat_or

let arm_has_rest arm = contains_sub ".." arm.ma_pattern

let arm_is_block_body arm = starts_with "{" arm.ma_body

(* A catch-all arm matches every scrutinee value: a
   wildcard or a plain binding (a binding-or-const
   pattern in catch-all position binds). *)
let arm_is_catch_all arm =
  match pattern_shape arm.ma_pattern with
  | Pat_wildcard -> arm.ma_guard = None
  | Pat_binding_or_const ->
      (* a lowercase identifier binds; an uppercase one
         is a constant pattern and matches one value *)
      let p = trim arm.ma_pattern in
      arm.ma_guard = None && String.length p > 0
      && ((p.[0] >= 'a' && p.[0] <= 'z') || p.[0] = '_')
  | _ -> false

let match_has_catch_all mx = List.exists arm_is_catch_all mx.mx_arms

(* Arms after the first catch-all can never run. *)
let unreachable_arm_count mx =
  let rec go seen_catch_all acc = function
    | [] -> acc
    | arm :: rest ->
        if seen_catch_all then go true (acc + 1) rest
        else go (arm_is_catch_all arm) acc rest
  in
  go false 0 mx.mx_arms

(* ---------- evaluation model ---------- *)

type value =
  | V_variant of string * value list
  | V_tuple of value list
  | V_int of int
  | V_str of string

type pattern =
  | P_wildcard
  | P_binding of string
  | P_variant of string * pattern list
  | P_tuple of pattern list
  | P_or of pattern list
  | P_int of int
  | P_str of string

type bindings = (string * value) list

let rec match_pattern pattern value : bindings option =
  match (pattern, value) with
  | P_wildcard, _ -> Some []
  | P_binding name, v -> Some [ (name, v) ]
  | P_variant (name, sub), V_variant (name', args)
    when name = name' && List.length sub = List.length args ->
      match_all sub args
  | P_tuple sub, V_tuple args
    when List.length sub = List.length args ->
      match_all sub args
  | P_or alternatives, v ->
      let rec try_each = function
        | [] -> None
        | alt :: rest -> (
            match match_pattern alt v with
            | Some _ as hit -> hit
            | None -> try_each rest)
      in
      try_each alternatives
  | P_int n, V_int m -> if n = m then Some [] else None
  | P_str s, V_str t -> if s = t then Some [] else None
  | _ -> None

and match_all patterns values =
  match (patterns, values) with
  | [], [] -> Some []
  | p :: ps, v :: vs -> (
      match (match_pattern p v, match_all ps vs) with
      | Some a, Some b -> Some (a @ b)
      | _ -> None)
  | _ -> None

type 'a eval_arm = {
  ea_pattern : pattern;
  ea_guard : (bindings -> bool) option;
  ea_body : bindings -> 'a;
}

(* Arms are tried in written order; the first whose
   pattern matches and whose guard holds wins, and a
   failing guard falls through.  [None] is the
   non-exhaustive case the compiler rejects, so a
   well-typed match never evaluates to it. *)
let eval_match arms value =
  let rec go = function
    | [] -> None
    | arm :: rest -> (
        match match_pattern arm.ea_pattern value with
        | None -> go rest
        | Some bound -> (
            match arm.ea_guard with
            | Some guard when not (guard bound) -> go rest
            | _ -> Some (arm.ea_body bound)))
  in
  go arms

let lookup_binding name bound = List.assoc_opt name bound

(* ---------- checks ---------- *)

let checks =
  [ ( "parse self scrutinee with two arms",
      let mx =
        parse_match
          "match self { Self::Disabled => 0, Self::Enabled => 1 }"
      in
      mx.mx_scrutinee = "self"
      && mx.mx_shape = Scrut_self
      && List.length mx.mx_arms = 2
      && (List.hd mx.mx_arms).ma_pattern = "Self::Disabled"
      && not mx.mx_macro_repetition );
    ( "parse ref, tuple and question scrutinees",
      (parse_match "match &entry.path { _ => 1 }").mx_shape
      = Scrut_ref
      && (parse_match "match (a, b) { _ => 1 }").mx_shape
         = Scrut_tuple
      && (parse_match "match McpContent::deserialize(block)? { _ => 1 }")
           .mx_shape
         = Scrut_question
      && (parse_match "match item { _ => 1 }").mx_shape
         = Scrut_ident
      && (parse_match "match file.try_lock() { _ => 1 }").mx_shape
         = Scrut_method_call
      && (parse_match "match self.details { _ => 1 }").mx_shape
         = Scrut_field_path
      && (parse_match "match decode(value) { _ => 1 }").mx_shape
         = Scrut_call );
    ( "guard splits from pattern",
      let mx =
        parse_match
          "match value { Some(path) if is_glob => 1, _ => 0 }"
      in
      let arm = List.hd mx.mx_arms in
      arm.ma_pattern = "Some(path)"
      && arm.ma_guard = Some "is_glob"
      && arm_has_guard arm
      && not (arm_has_guard (List.nth mx.mx_arms 1)) );
    ( "guard text inside a string pattern is not a guard",
      let mx =
        parse_match "match s { \"a if b\" => 1, _ => 0 }"
      in
      let arm = List.hd mx.mx_arms in
      arm.ma_pattern = "\"a if b\"" && arm.ma_guard = None
      && pattern_shape arm.ma_pattern = Pat_string_literal );
    ( "macro repetition is one arm as written",
      let mx =
        parse_match
          "match self { $(Self::$variant { request_id, .. } => \
           request_id,)* }"
      in
      mx.mx_macro_repetition
      && List.length mx.mx_arms = 1
      && pattern_shape (List.hd mx.mx_arms).ma_pattern
         = Pat_macro_metavar );
    ( "block bodies segment whole",
      let mx =
        parse_match
          "match x { A => { let y = 1; y }, B => 2 }"
      in
      List.length mx.mx_arms = 2
      && arm_is_block_body (List.hd mx.mx_arms)
      && not (arm_is_block_body (List.nth mx.mx_arms 1)) );
    ( "nested match arms are not outer arms",
      let mx =
        parse_match
          "match x { A => match y { C => 1, D => 2 }, B => 3 }"
      in
      List.length mx.mx_arms = 2
      && count_match_keywords
           "match x { A => match y { C => 1 }, B => 3 }"
         = 2 );
    ( "pattern shape classification",
      pattern_shape "_" = Pat_wildcard
      && pattern_shape "Self::New | Self::Cleared" = Pat_or
      && pattern_shape "\"free\"" = Pat_string_literal
      && pattern_shape "b\"..\"" = Pat_string_literal
      && pattern_shape "(a, b)" = Pat_tuple
      && pattern_shape "[drive, rest @ ..]" = Pat_slice
      && pattern_shape "effort" = Pat_binding_or_const
      && pattern_shape "Self::Message { role, .. }" = Pat_struct
      && pattern_shape "Err(err)" = Pat_tuple_variant
      && pattern_shape "Self::Disabled" = Pat_path
      && pattern_shape "None" = Pat_binding_or_const
      && pattern_shape "slot @ None" = Pat_at_binding
      && pattern_shape "0" = Pat_numeric_literal );
    ( "rest and or arm predicates",
      let mx =
        parse_match
          "match x { Self::Message { role, .. } => 1, \
           Self::New | Self::Cleared => 2, _ => 3 }"
      in
      arm_has_rest (List.hd mx.mx_arms)
      && arm_is_or (List.nth mx.mx_arms 1)
      && arm_is_wildcard (List.nth mx.mx_arms 2) );
    ( "catch-all and unreachable arms",
      let mx =
        parse_match "match x { A => 1, _ => 2, B => 3 }"
      in
      match_has_catch_all mx && unreachable_arm_count mx = 1
      && not
           (match_has_catch_all
              (parse_match "match x { A => 1, B => 2 }")) );
    ( "guarded wildcard is not a catch-all",
      not
        (match_has_catch_all
           (parse_match "match x { _ if ready => 1, A => 2 }"))
      && match_has_catch_all
           (parse_match "match x { _ if ready => 1, _ => 2 }") );
    ( "first matching arm wins",
      eval_match
        [ { ea_pattern = P_variant ("Some", [ P_binding "v" ]);
            ea_guard = None;
            ea_body = (fun _ -> "some") };
          { ea_pattern = P_wildcard;
            ea_guard = None;
            ea_body = (fun _ -> "other") } ]
        (V_variant ("Some", [ V_int 3 ]))
      = Some "some" );
    ( "failing guard falls through",
      eval_match
        [ { ea_pattern = P_variant ("Some", [ P_binding "v" ]);
            ea_guard =
              Some
                (fun bound ->
                  lookup_binding "v" bound = Some (V_int 9));
            ea_body = (fun _ -> "nine") };
          { ea_pattern = P_variant ("Some", [ P_wildcard ]);
            ea_guard = None;
            ea_body = (fun _ -> "some") } ]
        (V_variant ("Some", [ V_int 3 ]))
      = Some "some" );
    ( "bindings reach the body",
      eval_match
        [ { ea_pattern = P_variant ("Ok", [ P_binding "v" ]);
            ea_guard = None;
            ea_body =
              (fun bound ->
                match lookup_binding "v" bound with
                | Some (V_int n) -> n + 1
                | _ -> -1) } ]
        (V_variant ("Ok", [ V_int 41 ]))
      = Some 42 );
    ( "or-pattern matches any alternative",
      match_pattern
        (P_or
           [ P_variant ("New", []); P_variant ("Cleared", []) ])
        (V_variant ("Cleared", []))
      = Some []
      && match_pattern
           (P_or
              [ P_variant ("New", []); P_variant ("Cleared", []) ])
           (V_variant ("Resumed", []))
         = None );
    ( "tuple and literal patterns",
      match_pattern
        (P_tuple [ P_int 1; P_str "a" ])
        (V_tuple [ V_int 1; V_str "a" ])
      = Some []
      && match_pattern (P_int 1) (V_int 2) = None
      && match_pattern (P_str "free") (V_str "go") = None );
    ( "nested variant pattern",
      match_pattern
        (P_variant
           ("Some", [ P_variant ("Ok", [ P_binding "v" ]) ]))
        (V_variant ("Some", [ V_variant ("Ok", [ V_int 7 ]) ]))
      = Some [ ("v", V_int 7) ]
      && match_pattern
           (P_variant ("Some", [ P_wildcard ]))
           (V_variant ("None", []))
         = None );
    ( "non-exhaustive evaluation falls off the end",
      eval_match
        [ { ea_pattern = P_variant ("Some", [ P_wildcard ]);
            ea_guard = None;
            ea_body = (fun _ -> 1) } ]
        (V_variant ("None", []))
      = None );
    ( "match keyword counting excludes matches macro and strings",
      count_match_keywords "matches!(x, Some(_))" = 0
      && count_match_keywords "match x { _ => \"match\" }" = 1
      && count_match_keywords "self.match_count" = 0 );
    ( "shape names",
      scrutinee_shape_name Scrut_method_call = "method_call"
      && scrutinee_shape_name Scrut_question = "question"
      && pattern_shape_name Pat_tuple_variant = "tuple_variant"
      && pattern_shape_name Pat_macro_metavar = "macro_metavar" );
    ( "arm body keeps commas inside calls and tuples",
      let mx =
        parse_match "match x { A => f(1, 2), B => (3, 4) }"
      in
      List.length mx.mx_arms = 2
      && (List.hd mx.mx_arms).ma_body = "f(1, 2)"
      && (List.nth mx.mx_arms 1).ma_body = "(3, 4)" );
    ( "struct pattern braces do not end the arm head",
      let mx =
        parse_match
          "match x { Self::Message { role, .. } if ready => 1, \
           _ => 0 }"
      in
      List.length mx.mx_arms = 2
      && (List.hd mx.mx_arms).ma_guard = Some "ready" ) ]

let check_count = List.length checks
