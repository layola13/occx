(*
   Completeness deepening round 59 (2026-12-25, tools line): body-level
   surface opened in round 30 (primary-lens total 64,250, predicate
   macros 769 bodied round 30, anyhow error macros 391 round 31, panic
   macros 509 round 32, runtime macros 553 round 33, loop-transfer
   keywords 439 round 34, [async move] blocks 417 round 35, success-
   constructor returns 463 round 36, empty returns 541 round 37, error-
   constructor returns 619 round 38, plain-value returns 575 round 39
   closing the [return] lens, Option/Result constructor let-else
   bindings 482 round 40, let-match bindings 532 round 41, let
   conditional/block bindings 514 round 42, type-ascribed let bindings
   457 round 43, discard-pattern let bindings 453 round 44, struct-
   literal let bindings 534 round 45, Arc::new let bindings 547 round
   46, conversion-constructor let bindings 490 round 47, remaining let-
   else destructure bindings 336 round 48 closing the let-else lens,
   literal-construction macro let bindings 586 round 49, self-receiver
   let bindings 465 round 50, clone-tail let bindings 631 round 51,
   literal-value let bindings 476 round 52, plain place-expression let
   bindings 495 round 53, panic-variant extraction let bindings 517
   round 54, error-supplying combinator let bindings 501 round 55,
   value-combinator let bindings 486 round 56, zero-argument
   associated-constructor let bindings 603 round 57, argument-carrying
   associated-constructor let bindings 562 round 58, 49,308 remaining);
   this round bodies the next coherent family, the remaining single-
   binding zero-argument associated-factory let bindings -- the
   initializer partition of the [let] primary lens where the bound
   value is obtained from a type or module with no inputs at all,
   through a named factory other than [new]: [let <pat> =
   <Path>::<factory>();] (467) and its fallible form [let <pat> =
   <Path>::<factory>()?;] (50), 517 occurrences, the pattern a plain
   or [mut] identifier. The tuple-destructure zero-argument factories
   (140, the [channel] / [unbounded_channel] / [unbounded] / [pending]
   pair constructors) are their own later family. Masked census as in
   round 30 (string/comment/char-literal masked for detection,
   original text kept for verbatim excerpts; 636 files, reproducing
   round 30's [let] 21,822 exactly as a census check); if-let /
   while-let / let-chain heads excluded from this family as in earlier
   rounds. A single-binding zero-argument-factory let occurrence is a
   [let] statement with an identifier pattern whose whole initializer,
   after stripping a trailing [?] try operator, is exactly
   [<Path>::<factory>()] with [<factory>] other than [new]: 517 in
   all, none of them already bodied in rounds 40-58 under their
   pattern or initializer partitions, so this round bodies all 517
   and no occurrence is deducted twice. Patterns: plain identifier
   302, [mut] identifier 215; no tuple, struct, slice, discard, type-
   ascribed or let-else form remains in the family. Binding names led
   by [parser] 30, [catalog] 27, [state] 24, [builder] 21, [keyring]
   21. Test-file 341, production-file 176; 17 of 18 crates carry any:
   core/tools 126, rmcp-client 125, codex-mcp 122, apply-patch 37,
   core/unified_exec 27, code-mode-host 22, code-mode 16, code-mode-
   runtime 10, ext/goal 7, exec-server-protocol 5, execpolicy 5,
   git-utils 5, shell-command 4, file-watcher 3, code-mode-protocol
   1, file-search 1, tools 1 (file-system none). Contexts: after [;]
   279, block head after [{] 207, after [}] 27, after an attribute 4.
   Terminator [;] throughout; all 517 single-line. Factory names: 36
   distinct, led by [default] 273, [now] 75, [builder] 50, [tempdir]
   43, [new_v4] 11, [current] 8,
   [create_dummy_chatgpt_auth_for_testing] 6, [empty] 5, [read_only]
   4; type segments 96 distinct, led by [Instant] 75,
   [ResolvedMcpCatalog] 51, [tempfile] 44, [MockKeyringStore] 40,
   [StreamingPatchParser] 30, [NetworkApprovalService] 23; 455 paths
   are a bare type name, 33 carry one [::] qualifier, 27 carry two and
   2 carry three. Factory kinds: default 273, clock 77, builder 50,
   temporary 44, preset 22, environment 17, identity 13, current-
   context 9, test-fixture 8, empty-handle 4. The 50 fallible sites
   are [tempfile::tempdir()?] 43 and [tempfile::tempfile()?] 1 (the
   temporary kind entire) plus the environment reads
   [super::fallback_file_path()?] 3, [std::env::current_dir()?] 2 and
   [std::env::current_exe()?] 1.
   Semantics, as Rust defines them. A zero-argument associated
   factory is how a type names its canonical starting value when no
   caller input is needed: [Type::default()] is the [Default] trait's
   empty state (a [StreamingPatchParser::default()] with no partial
   patch buffered, a [MockKeyringStore::default()] with no stored
   credentials), [Instant::now()] reads the monotonic clock at the
   binding site so later elapsed measurements anchor there,
   [ResolvedMcpCatalog::builder()] starts the catalog builder that
   the following [register] calls fill -- all 50 builder bindings are
   [mut], as are 147 of the 273 default bindings, because the value
   is configured in place after creation -- [tempfile::tempdir()?]
   creates a fresh temporary directory whose creation can fail, hence
   the [?] before the binding exists, [Uuid::new_v4()] mints a random
   identity, [PermissionProfile::read_only()] / [workspace_write()]
   select a named permission preset, and [Cli::parse()] /
   [std::env::args_os()] read the process environment. Unlike the
   [::new()] form bodied in round 57, the factory name itself carries
   the semantics: the same type can offer [default] and [builder]
   and [empty_for_test] starting points, and the binding site chooses
   among them by name alone. This module is the shared semantic core;
   the four sibling registry modules body all 517 occurrences
   semantic 1:1 (source, line, end_line, pattern_kind, factory_kind,
   context, terminator, binding text verbatim with whitespace outside
   string literals collapsed and comments dropped, since collapsing
   would let a line comment swallow the following code):
   codex_core_body_let_zero_arg_factory_semantics.ml (core 153),
   codex_mcp_body_let_zero_arg_factory_semantics.ml (codex-mcp 122),
   codex_rmcp_client_body_let_zero_arg_factory_semantics.ml
   (rmcp-client 125), codex_tools_body_let_zero_arg_factory_semantics.ml
   (remaining crates 117). [pattern] / [binding_name] /
   [initializer_text] split the text at the binding [=], [pattern_kind]
   and [factory_kind] (agreeing with every registry field) classify
   the pattern and the factory name, [factory_path] / [factory_name] /
   [type_name] / [path_segments] / [is_zero_arg_factory] /
   [is_fallible] / [try_suffix_count] / [is_mutable_accumulator] and
   the kind predicates read the factory call's own shape. Host effects
   stay with the caller via [run]'s check callback. ococ overlap:
   OCaml builds the same starting values with [create]/[make]
   functions and module-level values, with no [Default] trait or
   associated-factory convention; registered only, no replacement.
*)

type zero_arg_factory_let = {
  source : string;
  line : int;
  end_line : int;
  pattern_kind : string;
  factory_kind : string;
  context : string;
  terminator : string;
  text : string;
}

let run ~check occurrence = check occurrence

let contains haystack needle =
  let n = String.length haystack and m = String.length needle in
  let rec go i =
    i + m <= n && (String.sub haystack i m = needle || go (i + 1))
  in
  m = 0 || go 0

let starts_with s prefix =
  let n = String.length s and m = String.length prefix in
  n >= m && String.sub s 0 m = prefix

let ends_with s suffix =
  let n = String.length s and m = String.length suffix in
  n >= m && String.sub s (n - m) m = suffix

(* Test context by source path, same granularity as
   round 30. *)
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

let span_lines occurrence = occurrence.end_line - occurrence.line + 1
let is_single_line occurrence = occurrence.line = occurrence.end_line

let trim s =
  let n = String.length s in
  let rec first i =
    if i < n && (s.[i] = ' ' || s.[i] = '\n' || s.[i] = '\t')
    then first (i + 1)
    else i
  in
  let rec last i =
    if i >= 0 && (s.[i] = ' ' || s.[i] = '\n' || s.[i] = '\t')
    then last (i - 1)
    else i
  in
  let a = first 0 and b = last (n - 1) in
  if b < a then "" else String.sub s a (b - a + 1)

let is_ident_char c =
  (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
  || (c >= '0' && c <= '9') || c = '_'

let is_ident_text s =
  String.length s > 0
  && not (s.[0] >= '0' && s.[0] <= '9')
  && (let rec go i =
        i >= String.length s || (is_ident_char s.[i] && go (i + 1))
      in
      go 0)

(* Position of the binding [=]: the first [=] that is
   not part of [==] / [=>] and does not follow [!] /
   [<] / [>].  The family text carries no string
   literal, so no literal-aware scan is needed. *)
let binding_eq occurrence =
  let s = occurrence.text in
  let n = String.length s in
  let rec go i =
    if i >= n then None
    else if
      s.[i] = '=' && i > 3
      && not (i + 1 < n && (s.[i + 1] = '=' || s.[i + 1] = '>'))
      && not
           (s.[i - 1] = '=' || s.[i - 1] = '!' || s.[i - 1] = '<'
           || s.[i - 1] = '>')
    then Some i
    else go (i + 1)
  in
  go 0

(* The pattern between [let] and the binding [=]. *)
let pattern occurrence =
  match binding_eq occurrence with
  | Some eq -> trim (String.sub occurrence.text 3 (eq - 3))
  | None -> ""

(* The bound name, without a leading [mut]. *)
let binding_name occurrence =
  let p = pattern occurrence in
  if starts_with p "mut " then trim (String.sub p 4 (String.length p - 4))
  else p

let is_mutable occurrence = starts_with (pattern occurrence) "mut "

(* The pattern kind, derived as the census classified
   it; the registry [pattern_kind] field carries the
   same value.  Only the single-binding shapes are
   this family: a tuple pattern is the channel-pair
   family, not this one. *)
let pattern_kind occurrence =
  let p = pattern occurrence in
  if starts_with p "mut " && is_ident_text (binding_name occurrence)
  then "mut-ident"
  else if is_ident_text p then "ident"
  else if starts_with p "(" then "tuple"
  else if starts_with p "[" then "slice"
  else if contains p "{" then "struct"
  else if contains p "(" then "ctor"
  else "other"

(* The initializer between [=] and the final [;]. *)
let initializer_text occurrence =
  match binding_eq occurrence with
  | Some eq ->
      let len = String.length occurrence.text in
      let stop =
        if len > eq + 1 && occurrence.text.[len - 1] = ';'
        then len - 1
        else len
      in
      trim (String.sub occurrence.text (eq + 1) (stop - eq - 1))
  | None -> ""

(* How many trailing [?] propagations follow the
   factory call (50 of 517, the [tempfile::tempdir()]
   and environment-read sites). *)
let try_suffix_count occurrence =
  let s = initializer_text occurrence in
  let rec go i count =
    if i >= 0 && s.[i] = '?' then go (i - 1) (count + 1)
    else count
  in
  go (String.length s - 1) 0

let is_fallible occurrence = try_suffix_count occurrence > 0

(* The initializer with any trailing [?] stripped:
   the factory call proper. *)
let factory_text occurrence =
  let s = initializer_text occurrence in
  let rec strip t =
    let t = trim t in
    if ends_with t "?" then strip (String.sub t 0 (String.length t - 1))
    else t
  in
  strip s

(* A [::] path of identifiers: [Instant],
   [tempfile], [tokio::time::Instant],
   [crate::catalog::ResolvedMcpCatalog]. *)
let is_path_text s =
  let n = String.length s in
  let segment i =
    if i >= n || not (is_ident_char s.[i]) then None
    else
      let rec go j =
        if j < n && is_ident_char s.[j] then go (j + 1) else j
      in
      Some (go i)
  in
  let rec go i =
    match segment i with
    | None -> false
    | Some j ->
        if j = n then true
        else if j + 1 < n && s.[j] = ':' && s.[j + 1] = ':' then
          go (j + 2)
        else false
  in
  n > 0 && go 0

(* The factory path: the call up to the final [()],
   so [tokio::time::Instant::now()] reads
   [tokio::time::Instant::now]; empty when the
   initializer is not a zero-argument call. *)
let factory_path occurrence =
  let s = factory_text occurrence in
  if ends_with s "()" then
    trim (String.sub s 0 (String.length s - 2))
  else ""

(* The factory name: the last [::] segment of the
   path ([now] for [tokio::time::Instant::now],
   [default] for [MockKeyringStore::default]). *)
let factory_name occurrence =
  let p = factory_path occurrence in
  let n = String.length p in
  let rec last_segment i start =
    if i + 1 < n && p.[i] = ':' && p.[i + 1] = ':' then
      last_segment (i + 2) (i + 2)
    else if i < n then last_segment (i + 1) start
    else start
  in
  let start = last_segment 0 0 in
  if start < n then String.sub p start (n - start) else p

(* The type or module segment the factory hangs off:
   the second-to-last [::] segment ([Instant] for
   [tokio::time::Instant::now], [tempfile] for
   [tempfile::tempdir]); empty for a bare factory. *)
let type_name occurrence =
  let p = factory_path occurrence in
  let n = String.length p in
  let rec segments i start acc =
    if i + 1 < n && p.[i] = ':' && p.[i + 1] = ':' then
      segments (i + 2) (i + 2) (String.sub p start (i - start) :: acc)
    else if i < n then segments (i + 1) start acc
    else String.sub p start (n - start) :: acc
  in
  match segments 0 0 [] with
  | _factory :: ty :: _ -> ty
  | _ -> ""

(* How many [::] qualifiers precede the type segment
   (455 bare, 33 with one, 27 with two, 2 with
   three). *)
let path_segments occurrence =
  let p = factory_path occurrence in
  let n = String.length p in
  let rec go i count =
    if i + 1 < n && p.[i] = ':' && p.[i + 1] = ':' then
      go (i + 2) (count + 1)
    else if i < n then go (i + 1) count
    else count
  in
  max 0 (go 0 0 - 1)

(* This family: a single identifier binding whose
   whole initializer is a zero-argument associated
   call [<Path>::<factory>()] (optionally fallible)
   with the factory name other than [new] -- the
   round-57 [::new()] family, an argument-carrying
   call, a tuple-pattern channel pair and a method
   chained after the factory are all rejected. *)
let is_zero_arg_factory occurrence =
  (pattern_kind occurrence = "ident"
  || pattern_kind occurrence = "mut-ident")
  && is_path_text (factory_path occurrence)
  && contains (factory_path occurrence) "::"
  && factory_name occurrence <> "new"
  && is_ident_text (factory_name occurrence)

(* The factory kind, by factory name: the [Default]
   empty state, a clock read, a builder start, a
   temporary file or directory, a minted identity, a
   process-environment read, the current ambient
   context, a named preset, a test fixture, or an
   empty handle.  The registry [factory_kind] field
   carries the same value. *)
let factory_kind occurrence =
  match factory_name occurrence with
  | "default" -> "default"
  | "now" | "now_unix_timestamp_ms" -> "clock"
  | "builder" -> "builder"
  | "tempdir" | "tempfile" -> "temporary"
  | "new_v4" | "try_id" | "next_process_id" -> "identity"
  | "parse" | "fallback_file_path" | "local" | "current_dir"
  | "current_exe" | "args_os" | "stdout" | "stderr" | "parent_pid"
  | "default_user_shell" | "is_available" ->
      "environment"
  | "current" | "for_task" -> "current-context"
  | "read_only" | "workspace_write" | "empty" | "no_options"
  | "with_defaults" | "apply_patch" | "bash" | "sync_tool"
  | "transport_default_auth_route_config" ->
      "preset"
  | "create_dummy_chatgpt_auth_for_testing" | "empty_for_test"
  | "default_for_tests" ->
      "test-fixture"
  | "null_mut" | "noop" -> "empty-handle"
  | _ -> "other"

let is_default occurrence = factory_kind occurrence = "default"
let is_clock occurrence = factory_kind occurrence = "clock"
let is_builder occurrence = factory_kind occurrence = "builder"
let is_temporary occurrence = factory_kind occurrence = "temporary"
let is_identity occurrence = factory_kind occurrence = "identity"
let is_environment occurrence = factory_kind occurrence = "environment"

let is_current_context occurrence =
  factory_kind occurrence = "current-context"

let is_preset occurrence = factory_kind occurrence = "preset"
let is_test_fixture occurrence = factory_kind occurrence = "test-fixture"
let is_empty_handle occurrence = factory_kind occurrence = "empty-handle"
let is_instant_now occurrence = factory_name occurrence = "now"

let is_tempdir occurrence =
  factory_name occurrence = "tempdir"
  || factory_name occurrence = "tempfile"

(* A [mut] default or builder value is filled in
   place after creation (all 50 builder bindings and
   147 of the default bindings); a plain identifier
   binds the finished starting value instead. *)
let is_mutable_accumulator occurrence =
  is_mutable occurrence && (is_builder occurrence || is_default occurrence)

let count_where pred occurrences =
  List.length (List.filter pred occurrences)

let count_pattern_kind name occurrences =
  count_where (fun o -> o.pattern_kind = name) occurrences

let count_factory_kind name occurrences =
  count_where (fun o -> o.factory_kind = name) occurrences

let count_context name occurrences =
  count_where (fun o -> o.context = name) occurrences

let count_terminator name occurrences =
  count_where (fun o -> o.terminator = name) occurrences

let count_factory_name name occurrences =
  count_where (fun o -> factory_name o = name) occurrences

let count_type_name name occurrences =
  count_where (fun o -> type_name o = name) occurrences

let count_test_source occurrences =
  count_where is_test_source occurrences

let count_single_line occurrences =
  count_where is_single_line occurrences

let count_mutable occurrences = count_where is_mutable occurrences

let count_zero_arg_factory occurrences =
  count_where is_zero_arg_factory occurrences

let count_fallible occurrences = count_where is_fallible occurrences
let count_default occurrences = count_where is_default occurrences
let count_clock occurrences = count_where is_clock occurrences
let count_builder occurrences = count_where is_builder occurrences
let count_temporary occurrences = count_where is_temporary occurrences
let count_identity occurrences = count_where is_identity occurrences
let count_environment occurrences = count_where is_environment occurrences

let count_current_context occurrences =
  count_where is_current_context occurrences

let count_preset occurrences = count_where is_preset occurrences

let count_test_fixture occurrences =
  count_where is_test_fixture occurrences

let count_empty_handle occurrences =
  count_where is_empty_handle occurrences

let count_instant_now occurrences =
  count_where is_instant_now occurrences

let count_tempdir occurrences = count_where is_tempdir occurrences

let count_mutable_accumulator occurrences =
  count_where is_mutable_accumulator occurrences

(* Every registry [pattern_kind] / [factory_kind]
   agrees with the kind derived from the bodied
   text. *)
let count_pattern_kind_agree occurrences =
  count_where
    (fun o -> pattern_kind o = o.pattern_kind)
    occurrences

let count_factory_kind_agree occurrences =
  count_where
    (fun o -> factory_kind o = o.factory_kind)
    occurrences

let find ~source ~line occurrences =
  List.find_opt
    (fun o -> o.source = source && o.line = line)
    occurrences
