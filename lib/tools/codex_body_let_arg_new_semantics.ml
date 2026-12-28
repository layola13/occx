(*
   Completeness deepening round 58 (2026-12-25, tools line): body-level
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
   associated-constructor let bindings 603 round 57, 49,870 remaining);
   this round bodies the next coherent family, the remaining argument-
   carrying associated-constructor let bindings -- the initializer
   partition of the [let] primary lens where the bound value is built
   by a [Type::new(..)] call taking at least one argument: [let <pat> =
   <Path>::new(<args>);] (548) and its fallible form [let <pat> =
   <Path>::new(<args>)?;] (14), 562 occurrences. The [::default()]
   constructions are their own later family. Masked census as in round
   30 (string/comment/char-literal masked for detection, original text
   kept for verbatim excerpts and to verify the argument list is really
   non-empty, since a lone masked string argument would also read as
   empty; 636 files); if-let / while-let / let-chain heads excluded
   from this family as in earlier rounds. An argument-carrying-new let
   occurrence is a [let] statement whose whole initializer, after
   stripping a trailing [?] try operator, is exactly
   [<Path>::new(<args>)] with a non-empty argument list in the original
   text: 1,129 in all, of which 567 were already bodied in rounds 40-57
   under their pattern or initializer partitions; this round bodies the
   remaining 562 and no occurrence is deducted twice. Patterns: plain
   identifier 394, [mut] identifier 155, tuple destructure 13; no
   struct, slice, discard, type-ascribed or let-else form remains in
   the family. Binding names led by [provider] 33, [cell] 30, [client]
   21, [context] 19, [runtime_context] 18. Test-file 414, production-
   file 148; 16 of 18 crates carry any: rmcp-client 158, core/tools
   139, codex-mcp 84, code-mode-host 42, code-mode-runtime 39, code-
   mode 19, core/unified_exec 18, ext/goal 13, file-watcher 13, file-
   search 10, git-utils 9, shell-command 5, tools 5, code-mode-protocol
   3, execpolicy 3, apply-patch 2 (file-system and exec-server-protocol
   none). Contexts: after [;] 397, block head after [{] 142, after [}]
   23. Terminator [;] throughout; 355 single-line, the widest span 112
   lines (a [Tool::new] in file_params_tests.rs). Constructor paths:
   143 distinct type names, led by [CellId] 63,
   [GrpcCodeModeSessionProvider] 29, [McpRuntimeContext] 21, [Tool] 18,
   [Command] 17, [ExecutedToolCall] 16, [ElicitationRequestManager] 14,
   [ExecutedToolCalls] 13, [ExtensionData] 12, [SseEventSizeLimit] 12;
   487 are a bare type name, 50 carry one [::] qualifier, 22 carry two
   and 3 carry three. Argument counts: 1 argument 267, 2 arguments 147,
   3 arguments 72, 4 arguments 47, 5 arguments 6, 6 arguments 17, and 7
   / 11 / 14 / 15 / 25 arguments once or twice each (the wide tail is
   the MCP connection-identity and managed-client constructors
   threading server, store, keyring and runtime state). Constructor
   kinds: service 205, protocol-value 107, identity 69, context 53,
   credential 49, synchronization 47, process 24, path 8. The 14
   fallible sites are led by [ConfigLayerStack::new(..)?] 3 and
   [Hooks::new(..)?] 2, with [WaitRegistration], [v8::PromiseResolver],
   [v8::String], [regex_lite::Regex], [ExecServerRuntimeOptions],
   [ToolCatalogIdentity], [ToolCatalogTransportIdentity], [ConfigState]
   and [HttpHeadersProvider] once each.
   Semantics, as Rust defines them. [Type::new(args)] is the
   conventional associated constructor with its inputs handed over at
   construction: unlike the zero-argument form bodied in round 57,
   which starts empty and is filled later, the value is born carrying
   its dependencies -- a [CellId::new(value)] identity wraps the string
   it will answer to, a [Command::new(program)] process builder is
   seeded with the program it will spawn (the [mut] bindings then add
   arguments and environment in place, which is why 155 of the 562 are
   [mut]), a [McpRuntimeContext::new(..)] /
   [UnifiedExecContext::new(..)] context captures the session state its
   tool calls will read, and an [AtomicUsize::new(0)] /
   [Mutex::new(value)] synchronization handle starts from the supplied
   initial state rather than a default. Arguments are evaluated left to
   right and moved or copied into the constructor; the 13 tuple
   patterns destructure the pair a delegate-style constructor returns.
   The fallible form returns a [Result] and the trailing [?] propagates
   the construction failure before the binding exists --
   [Regex::new(pattern)?] rejects a malformed pattern,
   [HttpHeadersProvider::new(..)?] rejects a non-absolute helper
   executable when helper environment variables are configured -- so
   the caller never sees a half-built value; the other 548
   constructions are infallible. This module is the shared semantic
   core; the four sibling registry modules body all 562 occurrences
   semantic 1:1 (source, line, end_line, pattern_kind, ctor_kind,
   context, terminator, binding text verbatim with whitespace outside
   string literals collapsed and comments dropped, since collapsing
   would let a line comment swallow the following code):
   codex_core_body_let_arg_new_semantics.ml (core 157),
   codex_mcp_body_let_arg_new_semantics.ml (codex-mcp 84),
   codex_rmcp_client_body_let_arg_new_semantics.ml (rmcp-client 158),
   codex_tools_body_let_arg_new_semantics.ml (remaining crates 163).
   [pattern] / [binding_name] / [initializer_text] split the text at
   the binding [=], [pattern_kind] and [ctor_kind] (agreeing with every
   registry field) classify the pattern and the constructor's last path
   segment, [ctor_path] / [ctor_name] / [path_segments] / [arg_text] /
   [argc] / [is_arg_new] / [is_fallible] / [try_suffix_count] and the
   kind predicates read the construction's own shape; [argc] counts
   top-level commas only, skipping string, char and raw-string
   literals, so a comma inside a string argument or a nested call never
   inflates the count. Host effects stay with the caller via [run]'s
   check callback. ococ overlap: OCaml builds the same values with
   record literals and [create]/[make] functions taking labelled
   arguments, with no [::new(..)] convention and no move-into-
   constructor ownership transfer; registered only, no replacement.
*)

type arg_new_let = {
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

let is_ident_char c =
  (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
  || (c >= '0' && c <= '9') || c = '_'

(* Scan [s] once, calling [f i c depth] for every
   character that is code at bracket [depth]: string,
   char and raw-string literal contents are skipped,
   so a comma or bracket inside a literal never
   counts as structure.  A ['] that does not form a
   char literal is a lifetime tick and stays code. *)
let scan_code s f =
  let n = String.length s in
  let rec skip_string i =
    if i >= n then n
    else if s.[i] = '\\' then skip_string (i + 2)
    else if s.[i] = '"' then i + 1
    else skip_string (i + 1)
  in
  let raw_string_end i =
    (* [s.[i] = 'r']; [r"..." ] or [r#"..."#] *)
    let rec hashes j =
      if j < n && s.[j] = '#' then hashes (j + 1) else j
    in
    let j = hashes (i + 1) in
    if j < n && s.[j] = '"' then
      let h = j - i - 1 in
      let rec find k =
        if k >= n then n
        else if s.[k] = '"' then
          let rec count_hashes m =
            if m < n && s.[m] = '#' then count_hashes (m + 1) else m
          in
          let e = count_hashes (k + 1) in
          if e - k - 1 >= h then k + 1 + h else find (k + 1)
        else find (k + 1)
      in
      Some (find (j + 1))
    else None
  in
  let char_literal_end i =
    (* [s.[i] = '\'']; ['x'] or ['\n'] shapes only *)
    if i + 3 < n && s.[i + 1] = '\\' && s.[i + 3] = '\'' then
      Some (i + 4)
    else if
      i + 2 < n && s.[i + 1] <> '\'' && s.[i + 1] <> '\\'
      && s.[i + 2] = '\''
    then Some (i + 3)
    else None
  in
  let rec go i depth =
    if i < n then
      let c = s.[i] in
      if c = '"' then go (skip_string (i + 1)) depth
      else if
        c = 'r'
        && (i = 0 || not (is_ident_char s.[i - 1]))
        && raw_string_end i <> None
      then
        match raw_string_end i with
        | Some e -> go e depth
        | None -> go (i + 1) depth
      else if c = '\'' then
        match char_literal_end i with
        | Some e -> go e depth
        | None ->
            f i c depth;
            go (i + 1) depth
      else begin
        f i c depth;
        let depth =
          if c = '(' || c = '[' || c = '{' then depth + 1
          else if c = ')' || c = ']' || c = '}' then depth - 1
          else depth
        in
        go (i + 1) depth
      end
  in
  go 0 0

(* Position of the binding [=]: the first top-level
   [=] that is not part of [==] / [=>] and does not
   follow [!] / [<] / [>].  String contents are
   skipped, so an [=] inside a string argument in a
   pattern-side default never splits early. *)
let binding_eq occurrence =
  let found = ref None in
  scan_code occurrence.text (fun i c depth ->
      if !found = None && c = '=' && depth = 0 && i > 3 then
        let m = occurrence.text in
        let n = String.length m in
        if
          not (i + 1 < n && (m.[i + 1] = '=' || m.[i + 1] = '>'))
          && not
               (m.[i - 1] = '=' || m.[i - 1] = '!' || m.[i - 1] = '<'
               || m.[i - 1] = '>')
        then found := Some i);
  !found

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
   construction (14 of 562, the fallible
   [ConfigLayerStack] / [Hooks] / [Regex] /
   [HttpHeadersProvider] and sibling sites). *)
let try_suffix_count occurrence =
  let s = initializer_text occurrence in
  let rec go i count =
    if i >= 0 && s.[i] = '?' then go (i - 1) (count + 1)
    else count
  in
  go (String.length s - 1) 0

let is_fallible occurrence = try_suffix_count occurrence > 0

(* The initializer with any trailing [?] stripped:
   the construction proper. *)
let construction_text occurrence =
  let s = initializer_text occurrence in
  let rec strip t =
    let t = trim t in
    if ends_with t "?" then strip (String.sub t 0 (String.length t - 1))
    else t
  in
  strip s

(* Position of the [::new(] call head: the first
   top-level [::new(] whose argument list closes at
   the very end of the construction, so a nested
   [Foo::new(..)] inside another call, or a method
   chained after the construction, is not this
   family. *)
let new_call occurrence =
  let s = construction_text occurrence in
  let n = String.length s in
  let found = ref None in
  scan_code s (fun i c depth ->
      if
        !found = None && depth = 0 && c = ':'
        && i + 6 < n
        && String.sub s i 6 = "::new("
      then
        (* the matching close must be the last char *)
        let first_close = ref None in
        scan_code
          (String.sub s (i + 5) (n - i - 5))
          (fun j cj dj ->
            if !first_close = None && cj = ')' && dj = 1 then
              first_close := Some (i + 5 + j));
        if !first_close = Some (n - 1) then found := Some i);
  !found

(* The constructor path: the construction up to
   [::new(], so [v8::String::new(scope, name)] reads
   [v8::String]; empty when the initializer is not
   an argument-carrying [::new(..)] call. *)
let ctor_path occurrence =
  match new_call occurrence with
  | Some i -> trim (String.sub (construction_text occurrence) 0 i)
  | None -> ""

(* The argument list text between [::new(] and its
   closing [)]. *)
let arg_text occurrence =
  match new_call occurrence with
  | Some i ->
      let s = construction_text occurrence in
      let n = String.length s in
      trim (String.sub s (i + 6) (n - i - 7))
  | None -> ""

(* A [::] path of identifiers: [CellId],
   [v8::String], [regex_lite::Regex]. *)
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

(* How many arguments the constructor receives:
   top-level commas in the argument list plus one,
   with string/char/raw-string contents and nested
   brackets skipped, and a trailing comma (the
   rustfmt multi-line shape) not counting as an
   extra argument.  Zero when the list is empty --
   the round-57 zero-argument family, not this one. *)
let argc occurrence =
  let args = arg_text occurrence in
  if args = "" then 0
  else
    let commas = ref 0 in
    scan_code args (fun _ c depth ->
        if c = ',' && depth = 0 then incr commas);
    (* A trailing comma is code only when the trimmed
       list itself ends in one: a final string or char
       argument ends in a quote instead. *)
    if ends_with args "," then !commas else !commas + 1

let is_arg_new occurrence =
  is_path_text (ctor_path occurrence) && argc occurrence >= 1

(* The constructor's type name: the last [::] segment
   of the path ([String] for [v8::String]). *)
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
   (487 bare, 50 with one, 22 with two, 3 with
   three). *)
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

(* The constructor kind, by type name: an identity
   wrapping its name, a context capturing session
   state, a synchronization handle seeded with its
   initial value, a process builder seeded with its
   program, a credential store or OAuth value, a
   filesystem path, a protocol request/response or
   plain value, or a domain service/provider/manager
   built from its dependencies.  The registry
   [ctor_kind] field carries the same value. *)
let ctor_kind occurrence =
  match ctor_name occurrence with
  | "CellId" | "McpServerConnectionIdentity" | "ToolCatalogIdentity"
  | "ToolCatalogTransportIdentity" | "ToolName" ->
      "identity"
  | "Context" | "McpRuntimeContext" | "UnifiedExecContext"
  | "RequestContext" | "ToolEventCtx" | "ExtensionData" ->
      "context"
  | "AtomicBool" | "AtomicUsize" | "Mutex" | "StdMutex" | "Semaphore"
  | "Cell" | "LazyCell" | "AbortOnDropHandle" | "KillProcessGroupOnDrop"
  | "ThrottledWatchReceiver" | "DebouncedWatchReceiver" | "CellState" ->
      "synchronization"
  | "Command" | "StdioServerCommand" | "LocalStdioServerLauncher"
  | "LocalStdioTransport" | "ExecutorProcessTransport"
  | "OrderedByteTransport" | "GatedGit" ->
      "process"
  | "OAuthCredentialStore" | "OAuthHttpClientAdapter" | "OAuthPersistor"
  | "OAuthStreamableHttpClient" | "OAuthTokenResponse" | "CachedToken"
  | "ClientSecret" | "PkceCodeVerifier" | "GatedKeyringStore"
  | "StoredOAuthCredentialSnapshot" | "EmaAuthenticatedHttpClient" ->
      "credential"
  | "Path" | "RegisteredPath" -> "path"
  | "ElicitResult" | "Error" | "ErrorData" | "Event" | "Status"
  | "Object" | "KeyValue" | "Source" | "CodeModeToolOutput"
  | "JsonToolOutput" | "ExecutedToolCall" | "ExecutedToolCalls"
  | "ToolCallAnalytics" | "SocketAddr" | "Global" | "Local" | "String"
  | "Arc" | "Box" | "Self" | "NonZeroUsize" | "EnvironmentAttachment"
  | "FileSystemSandboxEntry" | "McpServerMetadata" | "ServerConfig"
  | "ExecServerRuntimeOptions" | "ConfigLayerStack" | "ConfigState"
  | "Hooks" | "RequirementsExecPolicy"
  | "FunctionsNamespaceFunctionPrefixes" ->
      "protocol-value"
  | name
    when ends_with name "Request" || ends_with name "Response"
         || ends_with name "Params" ->
      "protocol-value"
  | _ -> "service"

let is_identity occurrence = ctor_kind occurrence = "identity"
let is_context occurrence = ctor_kind occurrence = "context"

let is_synchronization occurrence =
  ctor_kind occurrence = "synchronization"

let is_process occurrence = ctor_kind occurrence = "process"
let is_credential occurrence = ctor_kind occurrence = "credential"
let is_path occurrence = ctor_kind occurrence = "path"

let is_protocol_value occurrence =
  ctor_kind occurrence = "protocol-value"

let is_service occurrence = ctor_kind occurrence = "service"

let is_cell_id occurrence = ctor_name occurrence = "CellId"
let is_command occurrence = ctor_name occurrence = "Command"

(* A [mut] process builder or service is configured
   in place after construction (the [Command::new]
   argument/environment accumulation sites); a plain
   identifier binds the finished value instead. *)
let is_mutable_builder occurrence =
  is_mutable occurrence && (is_process occurrence || is_service occurrence)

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

let count_argc n occurrences =
  count_where (fun o -> argc o = n) occurrences

let count_test_source occurrences =
  count_where is_test_source occurrences

let count_single_line occurrences =
  count_where is_single_line occurrences

let count_mutable occurrences = count_where is_mutable occurrences
let count_arg_new occurrences = count_where is_arg_new occurrences
let count_fallible occurrences = count_where is_fallible occurrences
let count_identity occurrences = count_where is_identity occurrences
let count_context_kind occurrences = count_where is_context occurrences

let count_synchronization occurrences =
  count_where is_synchronization occurrences

let count_process occurrences = count_where is_process occurrences
let count_credential occurrences = count_where is_credential occurrences
let count_path occurrences = count_where is_path occurrences

let count_protocol_value occurrences =
  count_where is_protocol_value occurrences

let count_service occurrences = count_where is_service occurrences
let count_cell_id occurrences = count_where is_cell_id occurrences
let count_command occurrences = count_where is_command occurrences

let count_mutable_builder occurrences =
  count_where is_mutable_builder occurrences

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
