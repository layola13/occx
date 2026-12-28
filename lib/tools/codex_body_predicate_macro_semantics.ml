(* Completeness deepening round 30 (2026-12-25, tools
   line): declaration surface closed in round 29, so
   this round opens the body-level surface.  Census
   definition (masked census over the 18 owning crates,
   upstream 52baeae; string/comment/char-literal masked
   for detection, original text kept for verbatim
   excerpts; 636 files, 235,882 lines): a body
   occurrence is one masked-source occurrence of a
   primary body lens -- let binding, macro invocation,
   control-flow head (if/match/for-loop/while/loop),
   abrupt transfer (return/break/continue/[?]),
   async/closure head ([.await]/async block/closure),
   or unsafe block.  Subset lenses (let mut, if-let,
   while-let, let-else, individual macro families,
   move closures) are registered inside their primary
   lens, not double-counted in the total.  Primary
   total 64,250: let 21,822 (mut 2,851, if-let 1,036,
   while-let 56, let-else approx 643), macro
   invocations 13,403 over 70 distinct paths (assert
   family 5,997, vec 1,588, format 1,539, json 1,895,
   matches 703, panic family 509, bail/anyhow/ensure
   391, tracing 229, cfg 66, select/join/pin 314),
   if 4,867, match 1,502, for-loop 1,233, while 117,
   loop 101, return 2,197, break 135, continue 304,
   [?] 5,795, [.await] 6,995, async block 719,
   closure approx 5,012, unsafe block 48.  Secondary
   overlapping expression lenses are registered, not
   in the total: method calls 53,698, call expressions
   113,138, semicolons 53,821, match arms ([=>]) 4,466,
   line-start assignments 2,979, [.expect] 2,939,
   [.unwrap] 1,213, [.clone] 3,628, [.to_string] 5,617;
   expression statements as a partitioned layer remain
   the next census, not claimed here.

   First bodied cluster: the predicate macros
   [matches!] and [cfg!] -- the boolean-decision macro
   surface, 769 occurrences (matches 703, cfg 66;
   negated by a preceding [!] 88; test-file 253;
   17 of 18 crates, file-system none).  Verbatim-prefix
   presence in prior body text: matches 177 of 703 and
   cfg 44 of 66 already present inside earlier
   assertion/production bodies and re-bodied here so
   the cluster denominator closes; the rest absent.
   This module is the shared semantic core; the three
   sibling registry modules body all 769 occurrences
   semantic 1:1 (source, line, kind, invocation text
   verbatim with whitespace outside string literals
   collapsed, negated flag from the preceding token).
   [scrutinee]/[pattern]/[guard] split a [matches!]
   at its first top-level comma and top-level [if]
   guard, [alternatives] counts top-level or-pattern
   arms, [has_rest] is the [..] rest pattern,
   [eval_cfg] evaluates a [cfg!] condition
   (all/any/not over leaf predicates, [name = "value"]
   leaves keyed [name=value]) under a caller-supplied
   leaf predicate as rustc does; host effects stay
   with the caller via [run]'s check callback.  ococ
   overlap: ococ is OCaml and has no Rust
   [matches!]/[cfg!] macro surface; registered only,
   no replacement. *)

type predicate_macro = {
  source : string;
  line : int;
  kind : string;
  text : string;
  negated : bool;
}

let run ~check occurrence = check occurrence

let contains haystack needle =
  let n = String.length haystack and m = String.length needle in
  let rec go i =
    i + m <= n && (String.sub haystack i m = needle || go (i + 1))
  in
  m = 0 || go 0

(* Test context by source path: a test file, a tests/
   directory, or a benches/ directory.  Inline
   #[cfg(test)] modules in production files count as
   production-file here; the path is the registered
   granularity, as in earlier rounds. *)
let is_test_source occurrence =
  let base =
    match String.rindex_opt occurrence.source '/' with
    | Some i ->
        String.sub occurrence.source (i + 1)
          (String.length occurrence.source - i - 1)
    | None -> occurrence.source
  in
  contains base "test" || contains occurrence.source "/tests/"
  || contains occurrence.source "/benches/"

let trim s =
  let n = String.length s in
  let rec first i = if i < n && s.[i] = ' ' then first (i + 1) else i in
  let rec last i = if i >= 0 && s.[i] = ' ' then last (i - 1) else i in
  let a = first 0 and b = last (n - 1) in
  if b < a then "" else String.sub s a (b - a + 1)

(* Text between the invocation's outer parentheses. *)
let inner_text occurrence =
  let s = occurrence.text in
  match String.index_opt s '(' with
  | Some i when String.length s > i + 1 ->
      String.sub s (i + 1) (String.length s - i - 2)
  | _ -> ""

(* Split at the first occurrence of [sep] at bracket
   depth zero, skipping double-quoted string literals
   (with backslash escapes) so separators inside
   literals or nested invocations do not split. *)
let split_top_level sep s =
  let n = String.length s and m = String.length sep in
  let rec skip_string i =
    if i >= n then n
    else if s.[i] = '\\' then skip_string (i + 2)
    else if s.[i] = '"' then i + 1
    else skip_string (i + 1)
  in
  let rec go i depth =
    if i >= n then (s, None)
    else if s.[i] = '"' then go (skip_string (i + 1)) depth
    else if s.[i] = '(' || s.[i] = '[' || s.[i] = '{' then
      go (i + 1) (depth + 1)
    else if s.[i] = ')' || s.[i] = ']' || s.[i] = '}' then
      go (i + 1) (depth - 1)
    else if
      depth = 0 && i + m <= n && String.sub s i m = sep
    then
      ( String.sub s 0 i,
        Some (String.sub s (i + m) (n - i - m)) )
    else go (i + 1) depth
  in
  go 0 0

(* [matches!(scrutinee, pattern)]: the scrutinee is
   evaluated once, the pattern decides the boolean.
   [cfg!] has neither. *)
let scrutinee occurrence =
  if occurrence.kind <> "matches" then None
  else
    match split_top_level "," (inner_text occurrence) with
    | scrutinee, Some _ -> Some (trim scrutinee)
    | _, None -> None

let pattern occurrence =
  if occurrence.kind <> "matches" then None
  else
    match split_top_level "," (inner_text occurrence) with
    | _, Some pattern -> Some (trim pattern)
    | _, None -> None

(* The [if] guard of a [matches!] pattern, evaluated
   only when the pattern itself matches. *)
let guard occurrence =
  match pattern occurrence with
  | None -> None
  | Some pattern -> (
      match split_top_level " if " pattern with
      | _, Some guard -> Some (trim guard)
      | _, None -> None)

let pattern_without_guard occurrence =
  match pattern occurrence with
  | None -> None
  | Some pattern -> (
      match split_top_level " if " pattern with
      | head, _ -> Some (trim head))

(* Top-level or-pattern arms: [A | B | C] is 3, a
   single pattern is 1, [cfg!] is 0.  [||] inside a
   guard is not an arm (the guard is split off first)
   and [|] inside string literals or nested patterns
   does not count. *)
let alternatives occurrence =
  match pattern_without_guard occurrence with
  | None -> 0
  | Some pattern ->
      let n = String.length pattern in
      let rec skip_string i =
        if i >= n then n
        else if pattern.[i] = '\\' then skip_string (i + 2)
        else if pattern.[i] = '"' then i + 1
        else skip_string (i + 1)
      in
      let rec go i depth count =
        if i >= n then count
        else if pattern.[i] = '"' then go (skip_string (i + 1)) depth count
        else if pattern.[i] = '(' || pattern.[i] = '[' || pattern.[i] = '{'
        then go (i + 1) (depth + 1) count
        else if pattern.[i] = ')' || pattern.[i] = ']' || pattern.[i] = '}'
        then go (i + 1) (depth - 1) count
        else if
          depth = 0 && pattern.[i] = '|'
          && (i + 1 >= n || pattern.[i + 1] <> '|')
          && (i = 0 || pattern.[i - 1] <> '|')
        then go (i + 1) depth (count + 1)
        else go (i + 1) depth count
      in
      go 0 0 1

(* The [..] rest pattern: remaining fields/elements
   are ignored by the decision. *)
let has_rest occurrence =
  match pattern_without_guard occurrence with
  | None -> false
  | Some pattern -> contains pattern ".."

let cfg_condition occurrence =
  if occurrence.kind = "cfg" then Some (trim (inner_text occurrence))
  else None

(* Evaluate a [cfg!] condition as rustc does: leaves
   are [name] or [name = "value"] (keyed [name=value]
   for the caller's predicate), combinators are
   [all]/[any]/[not].  [matches!] occurrences and
   unparseable conditions are None. *)
let eval_cfg ~leaf occurrence =
  match cfg_condition occurrence with
  | None -> None
  | Some condition ->
      let s = condition in
      let n = String.length s in
      let pos = ref 0 in
      let skip_spaces () =
        while !pos < n && s.[!pos] = ' ' do
          incr pos
        done
      in
      let is_ident c =
        (c >= 'a' && c <= 'z')
        || (c >= 'A' && c <= 'Z')
        || (c >= '0' && c <= '9')
        || c = '_'
      in
      let parse_ident () =
        skip_spaces ();
        let start = !pos in
        while !pos < n && is_ident s.[!pos] do
          incr pos
        done;
        if !pos = start then None
        else Some (String.sub s start (!pos - start))
      in
      let rec parse_expr () =
        match parse_ident () with
        | None -> None
        | Some ("all" | "any" | "not" as combinator) ->
            skip_spaces ();
            if !pos < n && s.[!pos] = '(' then begin
              incr pos;
              match parse_list () with
              | None -> None
              | Some values ->
                  skip_spaces ();
                  if !pos < n && s.[!pos] = ')' then begin
                    incr pos;
                    match combinator with
                    | "all" -> Some (List.for_all (fun v -> v) values)
                    | "any" -> Some (List.exists (fun v -> v) values)
                    | _ -> (
                        match values with
                        | [ v ] -> Some (not v)
                        | _ -> None)
                  end
                  else None
            end
            else None
        | Some name ->
            skip_spaces ();
            if !pos < n && s.[!pos] = '=' then begin
              incr pos;
              skip_spaces ();
              if !pos < n && s.[!pos] = '"' then begin
                incr pos;
                let start = !pos in
                while !pos < n && s.[!pos] <> '"' do
                  incr pos
                done;
                if !pos < n then begin
                  let value = String.sub s start (!pos - start) in
                  incr pos;
                  Some (leaf (name ^ "=" ^ value))
                end
                else None
              end
              else None
            end
            else Some (leaf name)
      and parse_list () =
        skip_spaces ();
        if !pos < n && s.[!pos] = ')' then Some []
        else
          match parse_expr () with
          | None -> None
          | Some value ->
              skip_spaces ();
              if !pos < n && s.[!pos] = ',' then begin
                incr pos;
                match parse_list () with
                | None -> None
                | Some rest -> Some (value :: rest)
              end
              else Some [ value ]
      in
      (match parse_expr () with
       | Some value ->
           skip_spaces ();
           if !pos = n then Some value else None
       | None -> None)

let count_where pred occurrences =
  List.length (List.filter pred occurrences)

let count_kind kind occurrences =
  count_where (fun o -> o.kind = kind) occurrences

let count_negated occurrences =
  count_where (fun o -> o.negated) occurrences

let count_guard occurrences =
  count_where (fun o -> guard o <> None) occurrences

let count_test_source occurrences =
  count_where is_test_source occurrences

let find ~source ~line occurrences =
  List.find_opt
    (fun o -> o.source = source && o.line = line)
    occurrences
