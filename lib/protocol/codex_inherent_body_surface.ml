(* Completeness round 38 (2026-12-25), protocol line:
   inherent-method body occurrence layer, the second
   successor layer named at the end of round 36 and left
   open by round 37.  Census
   (codex_inherent_body_census.ml): the bodies of the
   1,458 inherent methods of round 37, 21,597 body-span
   lines in all (median span 8, largest
   FileSystemSandboxPolicy::writable_roots at 381), carry
   5,457 primary-lens occurrences: let 1,738, macro 324,
   if 840, match 366, for 141, while 9, loop 7, return
   446, break 14, continue 42, question ([?]) 961, await
   557, async block 8, unsafe 4.  Secondary overlapping
   lenses, registered but not in the primary total: let
   mut 245, if-let 211, while-let 3, let-else approx 96,
   semicolons 3,204, match arms 1,215, method calls
   7,194, clone 484, to_string 209, unwrap 0, expect 0,
   closure approx 953, move closures 12, else 258.  549
   bodies carry no primary occurrence at all (field
   reads, constructor expressions and the like), 774
   carry no semicolon (a single tail expression), and
   207 bodies carry the 324 macro occurrences (at most 7
   in one body).

   Body definition: the textual span between the
   method's braces in masked source (comments and
   string/raw-string/char literals masked for detection;
   original text kept for the macro registry), counted
   once as written.  13 bodies sit inside macro_rules
   definitions (the ClientRequest/ServerRequest
   generators in app-server-protocol common.rs and one
   in v2/shared.rs) and are counted as written, not per
   expansion; nested macro invocations inside a body
   (a matches! inside another matches! guard) are their
   own occurrences.  The 31 CodexErr macro-generated
   items are counted from their expanded bodies: 17
   tuple-constructor fns ([CodexErrorDetails::Variant
   (value).into()], one method call each) and 14
   associated consts (a struct-literal initializer with
   details/subreason/retry_after/agent_context, one
   semicolon each, no primary occurrence).  Round 37 had
   registered those 14 consts as [pub fn Name() -> Self]
   with allow(non_snake_case); the audit for this layer
   found the deviation and it is corrected in place
   (registry entries now [pub const Name: Self] with
   allow(non_upper_case_globals), the signature parser
   carries ms_is_associated_const, and the round-37
   census const count is 33 = 19 const fn + 14 const).

   Overlap rules: the primary total is an occurrence sum
   across lenses, not a partition.  An if-let counts in
   both let and if (211 such), a while-let in let and
   while (3 of the 9 whiles), an else-if in if, a
   let-else in let; subset lenses (let mut, if-let,
   while-let, let-else, move closure, clone/to_string/
   unwrap/expect inside method calls) register inside
   their primary or secondary parent and are never added
   to the primary total.  [?] counts every question mark
   in the masked body; the audit of preceding characters
   shows all 961 follow an expression (566 after [)],
   367 after an identifier, 2 the second [?] of a [??]
   double-propagation), none is a [?Sized] bound.
   Closure approx counts a [|...|] head after [= ( , : ;]
   or return on one line; it is an approximation (a
   multi-line parameter list or a closure in tail
   position is missed, an or-pattern after [=] can be
   counted) and is labelled as such wherever used.
   let-else approx counts a let whose [else {] follows
   within the same statement head.  unwrap and expect
   are exact zero lenses: no inherent body in the owned
   crates calls either (clippy discipline); panic! and
   todo!/unimplemented! likewise never occur, the only
   panic-family macros are unreachable! 8, assert! 1 and
   debug_assert! 3.

   First bodied cluster: the macro lens, all 324
   occurrences in 207 bodies over 24 distinct paths
   (matches 103, format 52, vec 42, ensure 20, warn 17,
   anyhow::bail 17, cfg 15, anyhow::anyhow 13,
   unreachable 8, error 6, tracing::warn 6,
   serde_json::json 4, format_description 4,
   tracing::error 3, trace 3, debug_assert 3, env 1,
   tracing::debug 1, info 1, anyhow::ensure 1,
   tokio::select 1, include_str 1, assert 1,
   serialization_scope_expr 1; delimiters paren 281,
   bracket 42 -- every vec! -- brace 1, the select!).
   This module is their semantic home: invocation
   parsing, family classification, and the decision
   each family makes (matches scrutinee/pattern/guard,
   cfg predicate evaluation, format placeholders, vec
   element/repeat form, ensure pass/bail, bail/anyhow
   error construction, unreachable/assert panic,
   tracing level, json shape, select arms, compile-time
   env/include_str/format_description arguments).
   Remaining primary occurrences after this cluster:
   5,133 of 5,457, registered by lens in the census.

   ococ overlap registered only; nothing reused. *)

(* ---------- string helpers ---------- *)

let starts_with prefix s =
  let lp = String.length prefix in
  String.length s >= lp && String.sub s 0 lp = prefix

let trim = String.trim

let contains_sub sub s =
  let ls = String.length sub and n = String.length s in
  let rec go i =
    i + ls <= n && (String.sub s i ls = sub || go (i + 1))
  in
  ls = 0 || go 0

let find_sub sub s =
  let ls = String.length sub and n = String.length s in
  let rec go i =
    if i + ls > n then -1
    else if String.sub s i ls = sub then i
    else go (i + 1)
  in
  if ls = 0 then 0 else go 0

(* ---------- lens registry ---------- *)

type occurrence_class =
  | Class_binding (* let *)
  | Class_control_flow (* if/match/for/while/loop *)
  | Class_abrupt_transfer (* return/break/continue/[?] *)
  | Class_async_effect (* await, async block *)
  | Class_unsafe_effect (* unsafe *)
  | Class_macro_expansion (* macro invocation *)
  | Class_secondary (* overlapping expression lenses *)

(* The 28 lens counts of every registry entry, in order:
   14 primary, then 14 secondary. *)
let lens_order =
  [ ("let", true, Class_binding);
    ("macro", true, Class_macro_expansion);
    ("if", true, Class_control_flow);
    ("match", true, Class_control_flow);
    ("for", true, Class_control_flow);
    ("while", true, Class_control_flow);
    ("loop", true, Class_control_flow);
    ("return", true, Class_abrupt_transfer);
    ("break", true, Class_abrupt_transfer);
    ("continue", true, Class_abrupt_transfer);
    ("question", true, Class_abrupt_transfer);
    ("await", true, Class_async_effect);
    ("async_block", true, Class_async_effect);
    ("unsafe", true, Class_unsafe_effect);
    ("let_mut", false, Class_secondary);
    ("if_let", false, Class_secondary);
    ("while_let", false, Class_secondary);
    ("let_else", false, Class_secondary);
    ("semicolon", false, Class_secondary);
    ("match_arm", false, Class_secondary);
    ("method_call", false, Class_secondary);
    ("clone", false, Class_secondary);
    ("to_string", false, Class_secondary);
    ("unwrap", false, Class_secondary);
    ("expect", false, Class_secondary);
    ("closure_approx", false, Class_secondary);
    ("move_closure", false, Class_secondary);
    ("else", false, Class_secondary) ]

let lens_index name =
  let rec go i = function
    | [] -> -1
    | (n, _, _) :: rest -> if n = name then i else go (i + 1) rest
  in
  go 0 lens_order

let lens_is_primary name =
  match List.find_opt (fun (n, _, _) -> n = name) lens_order with
  | Some (_, primary, _) -> primary
  | None -> false

let lens_class name =
  match List.find_opt (fun (n, _, _) -> n = name) lens_order with
  | Some (_, _, cls) -> Some cls
  | None -> None

let primary_lens_names =
  List.filter_map
    (fun (n, primary, _) -> if primary then Some n else None)
    lens_order

let count_of counts name =
  let i = lens_index name in
  if i < 0 then 0 else try List.nth counts i with _ -> 0

let primary_total_of counts =
  List.fold_left
    (fun acc (n, primary, _) ->
      if primary then acc + count_of counts n else acc)
    0 lens_order

(* ---------- invocation parsing ---------- *)

(* Index just past the string literal starting at [i]
   (s.[i] = '"'), honouring backslash escapes. *)
let skip_string s i =
  let n = String.length s in
  let rec go j =
    if j >= n then n
    else if s.[j] = '\\' then go (j + 2)
    else if s.[j] = '"' then j + 1
    else go (j + 1)
  in
  go (i + 1)

(* If a raw string starts at [i] ([r"..."#], [r#"..."#],
   [br#"..."#]), the index just past it, else -1. *)
let skip_raw_string s i =
  let n = String.length s in
  let j = if i < n && s.[i] = 'b' then i + 1 else i in
  if j < n && s.[j] = 'r' then begin
    let rec hashes k =
      if k < n && s.[k] = '#' then hashes (k + 1) else k
    in
    let k = hashes (j + 1) in
    if k < n && s.[k] = '"' then begin
      let closing = "\"" ^ String.sub s (j + 1) (k - j - 1) in
      let idx = find_sub closing (String.sub s (k + 1) (n - k - 1)) in
      if idx < 0 then n else k + 1 + idx + String.length closing
    end
    else -1
  end
  else -1

(* Split on top-level commas: paren/bracket/brace depth
   and turbofish angle depth ([::<...>]) are tracked,
   string and raw-string literals are skipped whole, and
   a comparison [<] does not open an angle bracket.
   Empty pieces (trailing comma) drop out. *)
let split_top_level_args s =
  let n = String.length s in
  let rec go i start depth angle acc =
    if i >= n then
      let tail = trim (String.sub s start (n - start)) in
      List.rev (if tail = "" then acc else tail :: acc)
    else
      match s.[i] with
      | '"' -> go (skip_string s i) start depth angle acc
      | 'r' | 'b' when skip_raw_string s i > i ->
          go (skip_raw_string s i) start depth angle acc
      | '(' | '[' | '{' -> go (i + 1) start (depth + 1) angle acc
      | ')' | ']' | '}' -> go (i + 1) start (depth - 1) angle acc
      | '<' when i >= 2 && s.[i - 1] = ':' && s.[i - 2] = ':' ->
          go (i + 1) start depth (angle + 1) acc
      | '>' when angle > 0 && not (i > 0 && s.[i - 1] = '-') ->
          go (i + 1) start depth (angle - 1) acc
      | ',' when depth = 0 && angle = 0 ->
          let piece = trim (String.sub s start (i - start)) in
          go (i + 1) (i + 1) depth angle
            (if piece = "" then acc else piece :: acc)
      | _ -> go (i + 1) start depth angle acc
  in
  go 0 0 0 0 []

type macro_invocation = {
  mi_path : string;
  mi_delimiter : char; (* '(', '[' or '{' *)
  mi_inner : string;
  mi_args : string list;
}

(* Parse [path!delim inner delim].  The closing delimiter
   is the matching one at depth zero, string-aware. *)
let parse_invocation text =
  let s = trim text in
  let bang = find_sub "!" s in
  if bang < 0 then
    { mi_path = s; mi_delimiter = '('; mi_inner = ""; mi_args = [] }
  else begin
    let path = trim (String.sub s 0 bang) in
    let n = String.length s in
    let rec skip_ws i =
      if i < n && (s.[i] = ' ' || s.[i] = '\t') then skip_ws (i + 1)
      else i
    in
    let open_i = skip_ws (bang + 1) in
    if open_i >= n then
      { mi_path = path; mi_delimiter = '('; mi_inner = ""; mi_args = [] }
    else begin
      let open_c = s.[open_i] in
      let close_c =
        match open_c with '(' -> ')' | '[' -> ']' | _ -> '}'
      in
      let rec scan i depth =
        if i >= n then n
        else
          match s.[i] with
          | '"' -> scan (skip_string s i) depth
          | 'r' | 'b' when skip_raw_string s i > i ->
              scan (skip_raw_string s i) depth
          | c when c = open_c -> scan (i + 1) (depth + 1)
          | c when c = close_c ->
              if depth = 1 then i else scan (i + 1) (depth - 1)
          | _ -> scan (i + 1) depth
      in
      let close_i = scan (open_i + 1) 1 in
      let inner =
        trim (String.sub s (open_i + 1) (max 0 (close_i - open_i - 1)))
      in
      { mi_path = path;
        mi_delimiter = open_c;
        mi_inner = inner;
        mi_args = split_top_level_args inner }
    end
  end

(* The leaf of a macro path: [anyhow::bail] -> [bail]. *)
let macro_leaf path =
  let rec last_colons i =
    if i + 1 >= String.length path then -1
    else if path.[i] = ':' && path.[i + 1] = ':' then
      let rest = last_colons (i + 2) in
      if rest >= 0 then rest else i
    else last_colons (i + 1)
  in
  match last_colons 0 with
  | -1 -> path
  | i -> String.sub path (i + 2) (String.length path - i - 2)

type macro_family =
  | Fam_predicate (* matches!, cfg! *)
  | Fam_format (* format! *)
  | Fam_vec (* vec! *)
  | Fam_error (* bail!/anyhow!/ensure!, qualified or not *)
  | Fam_tracing (* warn!/error!/trace!/info!/debug! *)
  | Fam_panic (* unreachable!/assert!/debug_assert! *)
  | Fam_json (* serde_json::json! *)
  | Fam_compile_time (* env!/include_str!/format_description! *)
  | Fam_select (* tokio::select! *)
  | Fam_other (* serialization_scope_expr! *)

let macro_family path =
  match macro_leaf path with
  | "matches" | "cfg" -> Fam_predicate
  | "format" -> Fam_format
  | "vec" -> Fam_vec
  | "bail" | "anyhow" | "ensure" -> Fam_error
  | "warn" | "error" | "trace" | "info" | "debug" -> Fam_tracing
  | "unreachable" | "assert" | "debug_assert" -> Fam_panic
  | "json" -> Fam_json
  | "env" | "include_str" | "format_description" -> Fam_compile_time
  | "select" -> Fam_select
  | _ -> Fam_other

(* All three delimiters carry the same token tree; the
   choice is convention (vec! brackets, select! braces,
   everything else parens in this layer). *)
let delimiter_is_conventional mi =
  match macro_leaf mi.mi_path with
  | "vec" -> mi.mi_delimiter = '['
  | "select" -> mi.mi_delimiter = '{'
  | _ -> mi.mi_delimiter = '('

(* The raw content of the first string literal in [s]
   (escapes kept as written), or None. *)
let first_string_literal s =
  let n = String.length s in
  let rec go i =
    if i >= n then None
    else if s.[i] = '"' then
      let j = skip_string s i in
      Some (String.sub s (i + 1) (max 0 (j - i - 2)))
    else if (s.[i] = 'r' || s.[i] = 'b') && skip_raw_string s i > i then
      go (skip_raw_string s i)
    else go (i + 1)
  in
  go 0

(* ---------- predicate macros ---------- *)

type matches_parts = {
  mp_scrutinee : string;
  mp_pattern : string;
  mp_guard : string option;
  mp_alternatives : int; (* top-level or-pattern arms *)
  mp_has_rest : bool; (* a [..] rest pattern *)
}

(* Split [pattern if guard] at the top-level [ if ]:
   depth and string literals are honoured, so a guard
   inside a nested matches! does not split. *)
let split_guard s =
  let n = String.length s in
  let rec go i depth =
    if i + 4 > n then (trim s, None)
    else
      match s.[i] with
      | '"' -> go (skip_string s i) depth
      | '(' | '[' | '{' -> go (i + 1) (depth + 1)
      | ')' | ']' | '}' -> go (i + 1) (depth - 1)
      | ' '
        when depth = 0 && String.sub s i 4 = " if "
             && i + 4 < n ->
          ( trim (String.sub s 0 i),
            Some (trim (String.sub s (i + 4) (n - i - 4))) )
      | _ -> go (i + 1) depth
  in
  go 0 0

let count_top_level_alternatives pattern =
  let n = String.length pattern in
  let rec go i depth acc =
    if i >= n then acc
    else
      match pattern.[i] with
      | '"' -> go (skip_string pattern i) depth acc
      | '(' | '[' | '{' -> go (i + 1) (depth + 1) acc
      | ')' | ']' | '}' -> go (i + 1) (depth - 1) acc
      | '|'
        when depth = 0
             && not (i + 1 < n && pattern.[i + 1] = '|')
             && not (i > 0 && pattern.[i - 1] = '|') ->
          go (i + 1) depth (acc + 1)
      | _ -> go (i + 1) depth acc
  in
  go 0 0 1

let matches_parts mi =
  match mi.mi_args with
  | scrutinee :: pattern_args ->
      let pattern_text = String.concat ", " pattern_args in
      let pattern, guard = split_guard pattern_text in
      { mp_scrutinee = scrutinee;
        mp_pattern = pattern;
        mp_guard = guard;
        mp_alternatives = count_top_level_alternatives pattern;
        mp_has_rest = contains_sub ".." pattern }
  | [] ->
      { mp_scrutinee = "";
        mp_pattern = "";
        mp_guard = None;
        mp_alternatives = 0;
        mp_has_rest = false }

(* cfg! predicate evaluation.  Facts are ["unix"] for a
   bare name and ["target_os=macos"] for a name/value
   pair, as the compiler would set them for the target.
   The layer's 15 cfg! texts are unix 4, windows 1,
   target_os = "macos" 5, target_os = "linux" 2,
   target_os = "windows" 1 and
   any(target_os = "linux", target_os = "macos") 2. *)
let rec eval_cfg facts predicate =
  let p = trim predicate in
  let strip_call name =
    if starts_with (name ^ "(") p && p.[String.length p - 1] = ')' then
      Some
        (String.sub p (String.length name + 1)
           (String.length p - String.length name - 2))
    else None
  in
  match strip_call "all" with
  | Some inner ->
      List.for_all (eval_cfg facts) (split_top_level_args inner)
  | None -> (
      match strip_call "any" with
      | Some inner ->
          List.exists (eval_cfg facts) (split_top_level_args inner)
      | None -> (
          match strip_call "not" with
          | Some inner -> not (eval_cfg facts inner)
          | None -> (
              match find_sub "=" p with
              | -1 -> List.mem p facts
              | eq ->
                  let name = trim (String.sub p 0 eq) in
                  let value =
                    match
                      first_string_literal
                        (String.sub p (eq + 1)
                           (String.length p - eq - 1))
                    with
                    | Some v -> v
                    | None -> ""
                  in
                  List.mem (name ^ "=" ^ value) facts)))

(* ---------- format! ---------- *)

type format_placeholders = {
  fp_positional : int; (* [{}], [{:?}], [{0}] *)
  fp_named : string list; (* [{name}], [{name:?}] captures *)
  fp_debug : int; (* [{:?}] / [{name:?}] *)
}

(* Placeholders of the format string (the first string
   literal); [{{] and [}}] are literal braces.  A named
   capture reads the in-scope variable of that name; a
   positional placeholder consumes the next argument. *)
let format_placeholders mi =
  match first_string_literal mi.mi_inner with
  | None -> { fp_positional = 0; fp_named = []; fp_debug = 0 }
  | Some fmt ->
      let n = String.length fmt in
      let rec go i pos named debug =
        if i >= n then
          { fp_positional = pos;
            fp_named = List.rev named;
            fp_debug = debug }
        else if fmt.[i] = '{' && i + 1 < n && fmt.[i + 1] = '{' then
          go (i + 2) pos named debug
        else if fmt.[i] = '}' && i + 1 < n && fmt.[i + 1] = '}' then
          go (i + 2) pos named debug
        else if fmt.[i] = '{' then begin
          let rec close j =
            if j >= n || fmt.[j] = '}' then j else close (j + 1)
          in
          let j = close (i + 1) in
          let spec = String.sub fmt (i + 1) (max 0 (j - i - 1)) in
          let name, is_debug =
            match find_sub ":" spec with
            | -1 -> (spec, false)
            | colon ->
                ( String.sub spec 0 colon,
                  contains_sub "?" (String.sub spec colon
                                       (String.length spec - colon)) )
          in
          let is_named =
            name <> ""
            && not
                 (String.length name > 0
                 && name.[0] >= '0' && name.[0] <= '9')
          in
          go (j + 1)
            (if is_named then pos else pos + 1)
            (if is_named then name :: named else named)
            (if is_debug then debug + 1 else debug)
        end
        else go (i + 1) pos named debug
      in
      go 0 0 [] 0

(* Arguments a format! still needs after named captures:
   the positional placeholders, in order. *)
let format_positional_argument_count mi =
  (format_placeholders mi).fp_positional

(* ---------- vec! ---------- *)

type vec_form =
  | Vec_elements of int (* vec![a, b, c] *)
  | Vec_repeat of string * string (* vec![elem; count] *)
  | Vec_empty

let vec_form mi =
  (* A top-level [;] separates element from count; a [;]
     inside an element expression is at depth > 0 or in a
     string, and the argument splitter has already kept
     such elements whole. *)
  let inner = mi.mi_inner in
  let n = String.length inner in
  let rec find_semi i depth =
    if i >= n then -1
    else
      match inner.[i] with
      | '"' -> find_semi (skip_string inner i) depth
      | '(' | '[' | '{' -> find_semi (i + 1) (depth + 1)
      | ')' | ']' | '}' -> find_semi (i + 1) (depth - 1)
      | ';' when depth = 0 -> i
      | _ -> find_semi (i + 1) depth
  in
  match find_semi 0 0 with
  | -1 ->
      if mi.mi_args = [] then Vec_empty
      else Vec_elements (List.length mi.mi_args)
  | semi ->
      Vec_repeat
        ( trim (String.sub inner 0 semi),
          trim (String.sub inner (semi + 1) (n - semi - 1)) )

(* ---------- error macros ---------- *)

(* ensure!(condition, "message", args...): the condition
   is the first argument, the message format the first
   string literal after it.  Evaluation: a true condition
   passes through, a false one returns the formatted
   error from the enclosing function (anyhow bail). *)
type ensure_parts = {
  ep_condition : string;
  ep_message : string option;
}

let ensure_parts mi =
  match mi.mi_args with
  | condition :: rest ->
      { ep_condition = condition;
        ep_message =
          first_string_literal (String.concat ", " rest) }
  | [] -> { ep_condition = ""; ep_message = None }

type ensure_outcome = Ensure_pass | Ensure_bail of string

let ensure_outcome ~condition_holds mi =
  if condition_holds then Ensure_pass
  else
    Ensure_bail
      (match (ensure_parts mi).ep_message with
       | Some m -> m
       | None -> "")

(* bail!("message", args...) and anyhow!("message", ...)
   construct the error immediately; bail! additionally
   returns it.  The message format is the first string
   literal. *)
let error_message_format mi = first_string_literal mi.mi_inner

let error_macro_returns path = macro_leaf path = "bail"

(* ---------- panic macros ---------- *)

(* unreachable!("message") panics with the message when
   reached; assert!(condition, "message") panics when
   the condition is false; debug_assert! is compiled out
   unless debug assertions are enabled, so in a release
   build its condition is not evaluated at all. *)
let unreachable_message mi = first_string_literal mi.mi_inner

type assert_parts = {
  ap_condition : string;
  ap_message : string option;
  ap_debug_only : bool;
}

let assert_parts mi =
  match mi.mi_args with
  | condition :: rest ->
      { ap_condition = condition;
        ap_message =
          first_string_literal (String.concat ", " rest);
        ap_debug_only = macro_leaf mi.mi_path = "debug_assert" }
  | [] ->
      { ap_condition = "";
        ap_message = None;
        ap_debug_only = macro_leaf mi.mi_path = "debug_assert" }

let assert_evaluated ~debug_assertions mi =
  (not (assert_parts mi).ap_debug_only) || debug_assertions

(* ---------- tracing macros ---------- *)

(* Severity order: error > warn > info > debug > trace.
   The message format is the first string literal;
   structured fields (key = value / ?value / %value)
   may precede it in general, though every occurrence
   in this layer starts with the message. *)
let tracing_level path =
  match macro_leaf path with
  | "error" -> Some 1
  | "warn" -> Some 2
  | "info" -> Some 3
  | "debug" -> Some 4
  | "trace" -> Some 5
  | _ -> None

let tracing_message_format mi = first_string_literal mi.mi_inner

(* ---------- json! / select! / compile-time ---------- *)

type json_form = Json_object | Json_array | Json_scalar

let json_form mi =
  let inner = trim mi.mi_inner in
  if inner = "" then Json_scalar
  else
    match inner.[0] with
    | '{' -> Json_object
    | '[' -> Json_array
    | _ -> Json_scalar

(* tokio::select! arms: [pattern = future => body]
   separated by top-level commas; exactly one ready arm
   runs, the rest are cancelled.  The layer's single
   select! races a watch-channel change (which breaks
   the maintenance loop) against a sleep. *)
let select_arms mi =
  List.filter (fun arm -> contains_sub "=>" arm) mi.mi_args

(* env!("CARGO_PKG_VERSION") reads the compile-time
   environment, include_str! embeds a file's contents,
   format_description! parses a time format description
   at compile time; all three take one string literal. *)
let compile_time_argument mi = first_string_literal mi.mi_inner

(* ---------- checks ---------- *)

let checks =
  let p = parse_invocation in
  [ ( "lens order shape",
      List.length lens_order = 28
      && List.length primary_lens_names = 14
      && lens_index "let" = 0 && lens_index "macro" = 1
      && lens_index "unsafe" = 13 && lens_index "else" = 27
      && lens_is_primary "question"
      && not (lens_is_primary "closure_approx") );
    ( "occurrence classes",
      lens_class "let" = Some Class_binding
      && lens_class "match" = Some Class_control_flow
      && lens_class "return" = Some Class_abrupt_transfer
      && lens_class "await" = Some Class_async_effect
      && lens_class "unsafe" = Some Class_unsafe_effect
      && lens_class "macro" = Some Class_macro_expansion
      && lens_class "clone" = Some Class_secondary
      && lens_class "nope" = None );
    ( "primary total of a counts vector",
      primary_total_of
        [ 2; 1; 1; 0; 0; 0; 0; 1; 0; 0; 3; 0; 0; 0;
          1; 1; 0; 0; 4; 0; 5; 1; 0; 0; 0; 0; 0; 0 ]
      = 8
      && count_of [ 2; 1 ] "macro" = 1 );
    ( "parse qualified invocation",
      let mi = p "anyhow::bail!(\"project not found: {project_id}\")" in
      mi.mi_path = "anyhow::bail" && mi.mi_delimiter = '('
      && macro_leaf mi.mi_path = "bail"
      && macro_family mi.mi_path = Fam_error
      && error_message_format mi
         = Some "project not found: {project_id}"
      && error_macro_returns mi.mi_path
      && delimiter_is_conventional mi );
    ( "matches or-pattern",
      let mi =
        p
          "matches!( self, Self::Business | Self::EnterpriseCbpUsageBased | Self::EnterpriseCbpAutomation )"
      in
      let parts = matches_parts mi in
      macro_family mi.mi_path = Fam_predicate
      && parts.mp_scrutinee = "self"
      && parts.mp_alternatives = 3 && parts.mp_guard = None
      && not parts.mp_has_rest );
    ( "matches guard and rest",
      let mi =
        p "matches!(self, Self::Message { role, .. } if role == \"user\")"
      in
      let parts = matches_parts mi in
      parts.mp_pattern = "Self::Message { role, .. }"
      && parts.mp_guard = Some "role == \"user\""
      && parts.mp_has_rest && parts.mp_alternatives = 1 );
    ( "matches nested guard does not split",
      let mi =
        p
          "matches!( &entry.path, FileSystemPath::Special { value } if matches!(value, FileSystemSpecialPath::Root) && predicate(entry.access) )"
      in
      let parts = matches_parts mi in
      parts.mp_pattern = "FileSystemPath::Special { value }"
      && (match parts.mp_guard with
          | Some g -> contains_sub "matches!(value" g
          | None -> false) );
    ( "cfg evaluation",
      eval_cfg [ "unix"; "target_os=macos" ] "unix"
      && eval_cfg [ "unix"; "target_os=macos" ]
           "target_os = \"macos\""
      && eval_cfg [ "unix"; "target_os=macos" ]
           "any(target_os = \"linux\", target_os = \"macos\")"
      && not (eval_cfg [ "unix"; "target_os=macos" ] "windows")
      && not
           (eval_cfg [ "windows"; "target_os=windows" ]
              "any(target_os = \"linux\", target_os = \"macos\")")
      && eval_cfg [ "windows" ] "not(unix)"
      && eval_cfg [ "unix" ] "all(unix, not(windows))" );
    ( "format named captures",
      let mi = p "format!(\"{self}/{agent_name}\")" in
      let fp = format_placeholders mi in
      macro_family mi.mi_path = Fam_format
      && fp.fp_positional = 0
      && fp.fp_named = [ "self"; "agent_name" ]
      && format_positional_argument_count mi = 0 );
    ( "format positional and debug",
      let mi =
        p
          "format!( \"Message Type: {message_type}\\nTask name: {}\\nSender: {}\\nPayload:\\n\", self.recipient, self.author )"
      in
      let fp = format_placeholders mi in
      fp.fp_positional = 2 && fp.fp_named = [ "message_type" ]
      && (format_placeholders (p "format!(\"{path:?}\")")).fp_debug
         = 1
      && (format_placeholders
            (p "format!(\"app://{{connector_id}}\")"))
           .fp_positional
         = 0 );
    ( "vec elements and repeat",
      vec_form (p "vec![ReviewDecision::Approved, ReviewDecision::ApprovedForSession]")
      = Vec_elements 2
      && vec_form (p "vec![0; READ_CHUNK_SIZE]")
         = Vec_repeat ("0", "READ_CHUNK_SIZE")
      && (p "vec![0; READ_CHUNK_SIZE]").mi_delimiter = '['
      && delimiter_is_conventional (p "vec![0; READ_CHUNK_SIZE]") );
    ( "ensure pass and bail",
      let mi =
        p
          "ensure!( status == libsqlite3_sys::SQLITE_OK && !file.is_null(), \"cannot inspect database header\" )"
      in
      let parts = ensure_parts mi in
      parts.ep_condition
      = "status == libsqlite3_sys::SQLITE_OK && !file.is_null()"
      && parts.ep_message = Some "cannot inspect database header"
      && ensure_outcome ~condition_holds:true mi = Ensure_pass
      && ensure_outcome ~condition_holds:false mi
         = Ensure_bail "cannot inspect database header" );
    ( "ensure comparison does not swallow message",
      let mi =
        p
          "anyhow::ensure!( record.record.len() < MAX_GUARDIAN_REVIEW_BYTES, \"Guardian feedback record exceeds its size limit\" )"
      in
      List.length mi.mi_args = 2
      && (ensure_parts mi).ep_message
         = Some "Guardian feedback record exceeds its size limit" );
    ( "anyhow constructs without returning",
      let mi = p "anyhow::anyhow!(\"invalid backfill status: {value}\")" in
      macro_family mi.mi_path = Fam_error
      && not (error_macro_returns mi.mi_path)
      && error_message_format mi
         = Some "invalid backfill status: {value}" );
    ( "unreachable message",
      let mi =
        p
          "unreachable!( \"external filesystem policies are represented by PermissionProfile::External\" )"
      in
      macro_family mi.mi_path = Fam_panic
      && unreachable_message mi
         = Some
             "external filesystem policies are represented by PermissionProfile::External" );
    ( "assert and debug_assert",
      let a =
        p "assert!(!salt.is_empty(), \"a model ID salt must be nonempty\")"
      in
      let d =
        p
          "debug_assert!( p.is_absolute(), \"parent of AbsolutePathBuf must be absolute\" )"
      in
      (assert_parts a).ap_condition = "!salt.is_empty()"
      && not (assert_parts a).ap_debug_only
      && assert_evaluated ~debug_assertions:false a
      && (assert_parts d).ap_debug_only
      && not (assert_evaluated ~debug_assertions:false d)
      && assert_evaluated ~debug_assertions:true d );
    ( "tracing levels",
      tracing_level "error" = Some 1
      && tracing_level "tracing::warn" = Some 2
      && tracing_level "info" = Some 3
      && tracing_level "tracing::debug" = Some 4
      && tracing_level "trace" = Some 5
      && tracing_level "matches" = None
      && macro_family "tracing::error" = Fam_tracing
      && tracing_message_format
           (p "warn!(\"failed to parse line as JSON: {line:?}, error: {e}\")")
         = Some "failed to parse line as JSON: {line:?}, error: {e}" );
    ( "json object form",
      let mi =
        p "serde_json::json!({ \"type\": \"text\", \"text\": text, })"
      in
      macro_family mi.mi_path = Fam_json
      && json_form mi = Json_object
      && json_form (p "serde_json::json!([1, 2])") = Json_array );
    ( "select arms",
      let mi =
        p
          "tokio::select! { _ = receiver.changed() => break, _ = tokio::time::sleep(delay) => {} }"
      in
      macro_family mi.mi_path = Fam_select
      && mi.mi_delimiter = '{' && delimiter_is_conventional mi
      && List.length (select_arms mi) = 2 );
    ( "compile-time arguments",
      compile_time_argument (p "env!(\"CARGO_PKG_VERSION\")")
      = Some "CARGO_PKG_VERSION"
      && compile_time_argument
           (p
              "include_str!(\"../../templates/permissions/approved_prefixes.md\")")
         = Some "../../templates/permissions/approved_prefixes.md"
      && macro_family "format_description" = Fam_compile_time
      && compile_time_argument
           (p
              "format_description!( \"[year]-[month]-[day]T[hour]:[minute]:[second].[subsecond digits:3]Z\" )")
         = Some
             "[year]-[month]-[day]T[hour]:[minute]:[second].[subsecond digits:3]Z" );
    ( "other family for local macro",
      let mi =
        p
          "serialization_scope_expr!( params, $serialization $( ( $($serialization_args)* ) )? )"
      in
      macro_family mi.mi_path = Fam_other
      && mi.mi_args
         = [ "params"; "$serialization $( ( $($serialization_args)* ) )?" ] );
    ( "cfg inside ensure stays one argument",
      let mi =
        p
          "ensure!( cfg!(unix), \"NFS database migration requires Unix filesystem locking and directory fsync\" )"
      in
      List.length mi.mi_args = 2
      && (ensure_parts mi).ep_condition = "cfg!(unix)" );
    ( "byte string argument",
      let mi =
        p
          "ensure!( &header[..16] == b\"SQLite format 3\\0\", \"invalid database header\" )"
      in
      List.length mi.mi_args = 2
      && (ensure_parts mi).ep_message = Some "invalid database header" );
    ( "turbofish comma does not split",
      split_top_level_args "foo::<A, B>(), \"msg\""
      = [ "foo::<A, B>()"; "\"msg\"" ] ) ]

let check_count = List.length checks
