(*
   Completeness deepening round 57 (2026-12-25, tools line):
   body-level surface opened in round 30 (primary-lens total
   64,250, predicate macros 769 bodied round 30, anyhow error
   macros 391 round 31, panic macros 509 round 32, runtime macros
   553 round 33, loop-transfer keywords 439 round 34, [async
   move] blocks 417 round 35, success-constructor returns 463
   round 36, empty returns 541 round 37, error-constructor
   returns 619 round 38, plain-value returns 575 round 39 closing
   the [return] lens, Option/Result constructor let-else bindings
   482 round 40, let-match bindings 532 round 41, let
   conditional/block bindings 514 round 42, type-ascribed let
   bindings 457 round 43, discard-pattern let bindings 453 round
   44, struct-literal let bindings 534 round 45, Arc::new let
   bindings 547 round 46, conversion-constructor let bindings 490
   round 47, remaining let-else destructure bindings 336 round 48
   closing the let-else lens, literal-construction macro let
   bindings 586 round 49, self-receiver let bindings 465 round
   50, clone-tail let bindings 631 round 51, literal-value let
   bindings 476 round 52, plain place-expression let bindings 495
   round 53, panic-variant extraction let bindings 517 round 54,
   error-supplying combinator let bindings 501 round 55, value-
   combinator let bindings 486 round 56, 50,473 remaining); this
   round bodies the next coherent family, the remaining zero-
   argument associated-constructor let bindings -- the
   initializer partition of the [let] primary lens where the
   bound value is built by a [Type::new()] call taking no
   arguments: [let <pat> = <Path>::new();] (578) and its fallible
   form [let <pat> = <Path>::new()?;] (25), 603 occurrences. The
   argument-carrying [::new(..)] constructions and the
   [::default()] constructions are their own later families.
   Masked census as in round 30 (string/comment/char-literal
   masked for detection, original text kept for verbatim excerpts
   and to verify the argument list is really empty, since a
   masked string argument would also read as empty; 636 files);
   if-let / while-let / let-chain heads excluded from this family
   as in earlier rounds (none carries a zero-argument [::new()]
   initializer). A zero-argument-new let occurrence is a [let]
   statement whose whole initializer, after stripping a trailing
   [?] try operator, is exactly [<Path>::new()] with an empty
   argument list in the original text: 662 in all, of which 59
   were already bodied in rounds 40-56 under their pattern or
   initializer partitions; this round bodies the remaining 603
   and no occurrence is deducted twice. Patterns: plain
   identifier 222, [mut] identifier 366, tuple destructure 15; no
   struct, slice, discard, type-ascribed or let-else form remains
   in the family. Binding names led by [service] 52 (the in-
   process code-mode sessions), [parser] 30, [host] 23, [env] 20.
   Test-file 313, production-file 290; all 18 crates carry any:
   rmcp-client 111, core/tools 110, code-mode-runtime 85, codex-
   mcp 68, code-mode-host 48, shell-command 44, apply-patch 40,
   execpolicy 31, git-utils 18, tools 15, code-mode-protocol 13,
   core/unified_exec 6, code-mode 3, exec-server-protocol 3,
   ext/goal 3, file-watcher 3, file-search 1, file-system 1.
   Contexts: after [;] 328, block head after [{] 235, after [}]
   40. Terminator [;] throughout and every occurrence is single-
   line. Constructor paths: 68 distinct, led by [Vec] 158,
   [InProcessCodeModeSession] 57, [CancellationToken] 51,
   [HashMap] 50, [PolicyParser] 27, [String] 24,
   [GrpcCodeModeHost] 23, [BTreeMap] 19, [TempCodexHome] 18,
   [TempDir] 17, [HashSet] 13, [HeaderMap] 10; 577 are a bare
   type name, 11 carry one [::] qualifier and 15 carry two.
   Constructor kinds: collection 289, service 123,
   synchronization 62, temporary 39, parser 30, delegate 26,
   buffer 25, hasher 9. The 25 fallible sites are
   [TempDir::new()?] 17, [TestExecutableEnv::new()?] 4,
   [PipeSecurity::new()?] 2, [IsolateExecutionWatchdog::new()?]
   and [tokio::runtime::Runtime::new()?].

   Semantics, as Rust defines them. [Type::new()] is the
   conventional zero-argument associated constructor: the value
   starts in the type's empty or fresh state and everything it
   needs arrives later -- a [Vec::new()] / [HashMap::new()]
   collection starts empty with no allocation and its element
   type is inferred from the pushes and inserts that follow,
   which is why 366 of the 603 bindings are [mut] (the empty
   collection, [String] buffer or [PolicyParser] is filled in
   place) while the 222 plain identifiers bind handles whose
   state lives behind interior mutability or shared ownership
   ([CancellationToken::new()] starts uncancelled,
   [OnceLock::new()] / [OnceCell::new()] start uninitialized,
   [InProcessCodeModeSession::new()] and
   [GrpcCodeModeHost::new()] start a fresh session or host). The
   15 tuple patterns destructure the delegate-plus-events pair a
   [BlockingDelegate::new()] / [CredentialGate::new()] returns.
   The fallible form returns a [Result] and the trailing [?]
   propagates the construction failure before the binding exists
   -- [TempDir::new()?] creates the directory on disk, so its
   failure is an io error the caller never sees a half-built
   value for; the other 578 constructions are infallible. This
   module is the shared semantic core; the four sibling registry
   modules body all 603 occurrences semantic 1:1 (source, line,
   end_line, pattern_kind, ctor_kind, context, terminator,
   binding text verbatim with whitespace outside string literals
   collapsed and comments dropped, since collapsing would let a
   line comment swallow the following code):
   codex_core_body_let_zero_arg_new_semantics.ml (core 116),
   codex_mcp_body_let_zero_arg_new_semantics.ml (codex-mcp 68),
   codex_rmcp_client_body_let_zero_arg_new_semantics.ml (rmcp-
   client 111), codex_tools_body_let_zero_arg_new_semantics.ml
   (remaining crates 308). [pattern] / [binding_name] /
   [initializer_text] split the text at the binding [=],
   [pattern_kind] and [ctor_kind] (agreeing with every registry
   field) classify the pattern and the constructor's last path
   segment, [ctor_path] / [ctor_name] / [path_segments] /
   [is_zero_arg_new] / [is_fallible] / [try_suffix_count] and the
   kind predicates read the construction's own shape; host
   effects stay with the caller via [run]'s check callback. ococ
   overlap: OCaml builds the same values with [[]] /
   [Buffer.create] / [Hashtbl.create] (which takes a size
   argument) and has no [::new()] convention or element-type
   inference from later pushes; registered only, no replacement.
*)

type zero_arg_new_let = {
  source : string;
  line : int;
  end_line : int;
  pattern_kind : string;
  ctor_kind : string;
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

(* Position of the binding [=]: no pattern in this
   family contains a top-level [=], so the first [=]
   that is not part of [==] / [=>] and does not follow
   [!] / [<] / [>] is it.  The bodied texts carry no
   string literal, so no masking is needed. *)
let binding_eq occurrence =
  let m = occurrence.text in
  let n = String.length m in
  let rec go i =
    if i >= n then None
    else if
      m.[i] = '=' && i > 0
      && not (i + 1 < n && (m.[i + 1] = '=' || m.[i + 1] = '>'))
      && not (m.[i - 1] = '=' || m.[i - 1] = '!'
              || m.[i - 1] = '<' || m.[i - 1] = '>')
    then Some i
    else go (i + 1)
  in
  go 3

(* The pattern between [let] and the binding [=]. *)
let pattern occurrence =
  match binding_eq occurrence with
  | Some eq -> trim (String.sub occurrence.text 3 (eq - 3))
  | None -> ""

(* The bound name for identifier patterns, without a
   leading [mut]; destructure patterns return the
   whole pattern. *)
let binding_name occurrence =
  let p = pattern occurrence in
  if starts_with p "mut " then trim (String.sub p 4 (String.length p - 4))
  else p

let is_mutable occurrence = starts_with (pattern occurrence) "mut "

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

(* The pattern kind, derived as the census classified
   it; the registry [pattern_kind] field carries the
   same value. *)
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
   construction (25 of 603, the fallible [TempDir] /
   [TestExecutableEnv] / [PipeSecurity] /
   [IsolateExecutionWatchdog] / [Runtime] sites). *)
let try_suffix_count occurrence =
  let s = initializer_text occurrence in
  let rec go i count =
    if i >= 0 && s.[i] = '?' then go (i - 1) (count + 1)
    else count
  in
  go (String.length s - 1) 0

let is_fallible occurrence = try_suffix_count occurrence > 0

(* The constructor path: the initializer with any
   trailing [?] and the final [::new()] removed, so
   [tokio::task::JoinSet::new()] reads
   [tokio::task::JoinSet]; empty when the initializer
   is not a zero-argument [::new()] call. *)
let ctor_path occurrence =
  let s = initializer_text occurrence in
  let s =
    let rec strip t =
      let t = trim t in
      if ends_with t "?" then strip (String.sub t 0 (String.length t - 1))
      else t
    in
    strip s
  in
  if ends_with s "::new()" then
    trim (String.sub s 0 (String.length s - 7))
  else ""

(* A [::] path of identifiers: [Vec],
   [tokio::task::JoinSet]. *)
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
  let rec go i segments =
    match segment i with
    | None -> false
    | Some j ->
        if j = n then segments >= 0
        else if j + 1 < n && s.[j] = ':' && s.[j + 1] = ':' then
          go (j + 2) (segments + 1)
        else false
  in
  go 0 0

let is_zero_arg_new occurrence =
  is_path_text (ctor_path occurrence)

(* The constructor's type name: the last [::] segment
   of the path ([JoinSet] for [tokio::task::JoinSet]). *)
let ctor_name occurrence =
  let p = ctor_path occurrence in
  let n = String.length p in
  let rec last_segment i start =
    if i + 1 < n && p.[i] = ':' && p.[i + 1] = ':' then
      last_segment (i + 2) (i + 2)
    else if i < n then last_segment (i + 1) start
    else start
  in
  let start = last_segment 0 0 in
  if start < n then String.sub p start (n - start) else p

(* How many [::] qualifiers precede the type name
   (577 bare, 11 with one, 15 with two). *)
let path_segments occurrence =
  let p = ctor_path occurrence in
  let n = String.length p in
  let rec go i count =
    if i + 1 < n && p.[i] = ':' && p.[i + 1] = ':' then
      go (i + 2) (count + 1)
    else if i < n then go (i + 1) count
    else count
  in
  go 0 0

(* The constructor kind, by type name: an empty
   collection or map, a text/path buffer, a
   synchronization handle that starts uncancelled or
   uninitialized, a parser that starts with no rules,
   a temporary directory or home created on disk, a
   hasher with no input yet, a delegate/gate pair, or
   a domain service/session/host built fresh.  The
   registry [ctor_kind] field carries the same
   value. *)
let ctor_kind occurrence =
  match ctor_name occurrence with
  | "Vec" | "HashMap" | "BTreeMap" | "HashSet" | "BTreeSet" | "Map"
  | "HeaderMap" | "VecDeque" | "BinaryHeap" | "MultiMap" | "JsonMap"
  | "FuturesUnordered" | "JoinSet" | "MetaObject" | "RequestMetaObject" ->
      "collection"
  | "String" | "PathBuf" -> "buffer"
  | "CancellationToken" | "Notify" | "OnceLock" | "OnceCell"
  | "TaskTracker" ->
      "synchronization"
  | "PolicyParser" | "Parser" -> "parser"
  | "TempDir" | "TempCodexHome" | "TestExecutableEnv" -> "temporary"
  | "Sha1" | "Sha256" | "DefaultHasher" -> "hasher"
  | "BlockingDelegate" | "CredentialGate" | "CancellationDelegate"
  | "HeldNotificationDelegate" | "ElicitationPauseState"
  | "RecoveryHandshakeGuard" ->
      "delegate"
  | _ -> "service"

let is_collection occurrence = ctor_kind occurrence = "collection"
let is_buffer occurrence = ctor_kind occurrence = "buffer"

let is_synchronization occurrence =
  ctor_kind occurrence = "synchronization"

let is_parser occurrence = ctor_kind occurrence = "parser"
let is_temporary occurrence = ctor_kind occurrence = "temporary"
let is_hasher occurrence = ctor_kind occurrence = "hasher"
let is_delegate occurrence = ctor_kind occurrence = "delegate"
let is_service occurrence = ctor_kind occurrence = "service"

let is_cancellation_token occurrence =
  ctor_name occurrence = "CancellationToken"

(* An empty collection or buffer bound [mut] is
   filled in place after construction (the [Vec] /
   [String] / [HashMap] accumulation sites); a plain
   identifier binds a handle instead. *)
let is_mutable_accumulator occurrence =
  is_mutable occurrence
  && (is_collection occurrence || is_buffer occurrence
      || is_parser occurrence)

let count_where pred occurrences =
  List.length (List.filter pred occurrences)

let count_pattern_kind name occurrences =
  count_where (fun o -> o.pattern_kind = name) occurrences

let count_ctor_kind name occurrences =
  count_where (fun o -> o.ctor_kind = name) occurrences

let count_context name occurrences =
  count_where (fun o -> o.context = name) occurrences

let count_terminator name occurrences =
  count_where (fun o -> o.terminator = name) occurrences

let count_ctor_name name occurrences =
  count_where (fun o -> ctor_name o = name) occurrences

let count_test_source occurrences =
  count_where is_test_source occurrences

let count_single_line occurrences =
  count_where is_single_line occurrences

let count_mutable occurrences = count_where is_mutable occurrences

let count_zero_arg_new occurrences =
  count_where is_zero_arg_new occurrences

let count_fallible occurrences = count_where is_fallible occurrences

let count_collection occurrences =
  count_where is_collection occurrences

let count_buffer occurrences = count_where is_buffer occurrences

let count_synchronization occurrences =
  count_where is_synchronization occurrences

let count_parser occurrences = count_where is_parser occurrences

let count_temporary occurrences =
  count_where is_temporary occurrences

let count_hasher occurrences = count_where is_hasher occurrences
let count_delegate occurrences = count_where is_delegate occurrences
let count_service occurrences = count_where is_service occurrences

let count_cancellation_token occurrences =
  count_where is_cancellation_token occurrences

let count_mutable_accumulator occurrences =
  count_where is_mutable_accumulator occurrences

(* Every registry [pattern_kind] / [ctor_kind] agrees
   with the kind derived from the bodied text. *)
let count_pattern_kind_agree occurrences =
  count_where
    (fun o -> pattern_kind o = o.pattern_kind)
    occurrences

let count_ctor_kind_agree occurrences =
  count_where (fun o -> ctor_kind o = o.ctor_kind) occurrences

let find ~source ~line occurrences =
  List.find_opt
    (fun o -> o.source = source && o.line = line)
    occurrences
