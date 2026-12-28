(* Completeness deepening round 33 (2026-12-25, tools
   line): body-level surface opened in round 30
   (primary-lens total 64,250; predicate macros 769
   bodied round 30, anyhow error macros 391 round 31,
   panic macros 509 round 32, 62,581 remaining).  This
   round bodies the next two coherent macro families
   inside the macro lens -- the runtime macros: the
   tracing observability macros (level events
   [warn!]/[debug!]/[info!]/[error!]/[trace!] bare or
   [tracing::]-qualified, span constructors
   [info_span!]/[trace_span!], [tracing::event!] and
   [tracing::enabled!], 238 occurrences) and the async
   coordination macros ([tokio::select!] plus the one
   crossbeam [select!], [tokio::join!]/[try_join!],
   [tokio::pin!]/[std::pin::pin!]/[pin!]/
   [futures::pin_mut!], [futures::poll!]/[poll!], 315
   occurrences), 553 in all.  The round-30 census
   registered tracing 229 (level + span macros) and
   select/join/pin 314 (excluding the crossbeam
   [select!]); the 10 further occurrences here
   ([event!] 7, [enabled!] 2, crossbeam [select!] 1)
   sat in the census macro remainder, so the whole
   553 subtracts from the macro lens.  Masked census
   as in round 30 (string/comment/char-literal masked
   for detection, original text kept for verbatim
   excerpts; 636 files), reproducing round 30's
   [matches!] 703 and the 70 distinct macro paths
   exactly as census checks (13,406 raw invocations,
   13,403 after the 3 [macro_rules!] definitions).
   Test-file 211, production-file 342; 12 of 18
   crates carry any: codex-mcp 159, rmcp-client 151,
   core/tools 76, core/unified_exec 42,
   code-mode-host 30, code-mode-runtime 29, ext/goal
   23, code-mode 20, git-utils 16, file-watcher 5,
   tools 1, file-search 1; apply-patch, code-mode-
   protocol, exec-server-protocol, execpolicy,
   file-system and shell-command none.  Forms: 229
   of 238 tracing occurrences carry a message/
   span-name string, 16 an explicit [target:], 213
   emit events and 23 create spans; 56 of 119
   selects are [biased;], 270 select branches in
   all.  Verbatim full-text presence in prior body
   text (OCaml-escaped form): 92 of 553 already
   present inside earlier bodies (mostly short
   [futures::poll!(&mut x)] test steps) and re-bodied
   here so the cluster denominator closes.

   Semantics, as tracing/tokio/futures define them.
   A level macro emits one event at its level when a
   subscriber enables it: [target: "..."] overrides
   the module-path target, field assignments and
   [%]/[?] shorthand captures precede the optional
   message format string, and the message is the
   event's [message] field.  A span macro creates
   (does not enter) a span named by its first string
   at the span level.  [event!] is the level macro
   with the level spelled [tracing::Level::X];
   [enabled!] emits nothing and evaluates whether an
   event at that level/target would be enabled.
   [select!] polls its branch futures concurrently
   and runs exactly one ready branch's handler,
   dropping the rest; [biased;] polls in written
   order instead of random order, so an earlier ready
   branch always wins.  [join!] polls all futures to
   completion and returns the tuple of outputs;
   [try_join!] completes early with the first error.
   [pin!]/[pin_mut!] stack-pin a future in place;
   [poll!] polls a pinned future once, yielding
   [Ready]/[Pending] without awaiting.  This module
   is the shared semantic core; the three sibling
   registry modules body all 553 occurrences
   semantic 1:1 (source, line, macro path, invocation
   text verbatim with whitespace outside string
   literals collapsed).  [arguments] splits at
   top-level commas, [level]/[target]/[message_format]/
   [field_names] derive the tracing surface,
   [is_biased]/[branch_count] the select surface,
   [argument_count] the join surface and
   [inner_expression] the pin/poll operand; host
   effects (subscriber, executor) stay with the
   caller via [run]'s check callback.  ococ overlap:
   ococ is OCaml with no Rust tracing/tokio macro
   surface (its log/select effects live behind
   lib/permission.ml-style host callbacks);
   registered only, no replacement. *)

type runtime_macro = {
  source : string;
  line : int;
  path : string;
  text : string;
}

let run ~check occurrence = check occurrence

let contains haystack needle =
  let n = String.length haystack and m = String.length needle in
  let rec go i =
    i + m <= n && (String.sub haystack i m = needle || go (i + 1))
  in
  m = 0 || go 0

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

(* Leaf macro name: [tokio::select] is ["select"],
   [tracing::warn] is ["warn"]. *)
let kind occurrence =
  match String.rindex_opt occurrence.path ':' with
  | Some i ->
      String.sub occurrence.path (i + 1)
        (String.length occurrence.path - i - 1)
  | None -> occurrence.path

let is_tracing occurrence =
  match kind occurrence with
  | "warn" | "debug" | "info" | "error" | "trace" | "event"
  | "enabled" | "info_span" | "trace_span" ->
      true
  | _ -> false

let is_span occurrence =
  kind occurrence = "info_span" || kind occurrence = "trace_span"

let is_select occurrence = kind occurrence = "select"

let is_join occurrence =
  kind occurrence = "join" || kind occurrence = "try_join"

let is_pin occurrence =
  kind occurrence = "pin" || kind occurrence = "pin_mut"

let is_poll occurrence = kind occurrence = "poll"

(* Level macros and [event!] emit an event; span
   macros create a span; [enabled!] only queries;
   the async family emits nothing. *)
let emits_event occurrence =
  is_tracing occurrence && not (is_span occurrence)
  && kind occurrence <> "enabled"

let creates_span = is_span

let trim s =
  let n = String.length s in
  let rec first i = if i < n && s.[i] = ' ' then first (i + 1) else i in
  let rec last i = if i >= 0 && s.[i] = ' ' then last (i - 1) else i in
  let a = first 0 and b = last (n - 1) in
  if b < a then "" else String.sub s a (b - a + 1)

(* Text between the invocation's outer delimiters,
   [()] for most macros, [{}] for [select!]. *)
let inner_text occurrence =
  let s = occurrence.text in
  let n = String.length s in
  let rec first_delim i =
    if i >= n then None
    else if s.[i] = '(' || s.[i] = '{' || s.[i] = '[' then Some i
    else first_delim (i + 1)
  in
  match first_delim 0 with
  | Some i when n > i + 1 -> String.sub s (i + 1) (n - i - 2)
  | _ -> ""

(* The pinned/polled operand of [pin!]/[poll!], and
   generally the whole inner text trimmed. *)
let inner_expression occurrence = trim (inner_text occurrence)

(* Top-level arguments: split at commas at bracket
   depth zero, skipping double-quoted string literals
   (with backslash escapes) so commas inside literals
   or nested invocations do not split.  A trailing
   comma yields a final empty argument, dropped
   here. *)
let split_arguments s =
  let n = String.length s in
  let rec skip_string i =
    if i >= n then n
    else if s.[i] = '\\' then skip_string (i + 2)
    else if s.[i] = '"' then i + 1
    else skip_string (i + 1)
  in
  let rec go i depth start acc =
    if i >= n then
      List.rev (trim (String.sub s start (n - start)) :: acc)
    else if s.[i] = '"' then go (skip_string (i + 1)) depth start acc
    else if s.[i] = '(' || s.[i] = '[' || s.[i] = '{' then
      go (i + 1) (depth + 1) start acc
    else if s.[i] = ')' || s.[i] = ']' || s.[i] = '}' then
      go (i + 1) (depth - 1) start acc
    else if s.[i] = ',' && depth = 0 then
      go (i + 1) depth (i + 1)
        (trim (String.sub s start (i - start)) :: acc)
    else go (i + 1) depth start acc
  in
  if trim s = "" then []
  else
    match go 0 0 0 [] with
    | [] -> []
    | args -> (
        match List.rev args with
        | "" :: rest -> List.rev rest
        | _ -> args)

let arguments occurrence = split_arguments (inner_text occurrence)

let argument_count occurrence = List.length (arguments occurrence)

(* Event/span level, lowercase as tracing spells it
   in filters: from the macro name, from the span
   prefix, or from an explicit [Level::X] argument
   of [event!]/[enabled!].  [None] for the async
   family. *)
let level occurrence =
  match kind occurrence with
  | "warn" | "debug" | "info" | "error" | "trace" ->
      Some (kind occurrence)
  | "info_span" -> Some "info"
  | "trace_span" -> Some "trace"
  | "event" | "enabled" ->
      List.find_map
        (fun arg ->
          match
            List.find_opt
              (fun name -> contains arg ("Level::" ^ name))
              [ "ERROR"; "WARN"; "INFO"; "DEBUG"; "TRACE" ]
          with
          | Some name -> Some (String.lowercase_ascii name)
          | None -> None)
        (arguments occurrence)
  | _ -> None

let is_string_literal s =
  String.length s >= 2 && s.[0] = '"' && s.[String.length s - 1] = '"'

(* Explicit [target: ...] override, unquoted when a
   string literal and verbatim when a constant
   ([target: LOCK_CONTENTION_EVENT_TARGET]); [None]
   means the default module-path target. *)
let target occurrence =
  List.find_map
    (fun arg ->
      let arg = trim arg in
      if
        String.length arg > 7
        && String.sub arg 0 7 = "target:"
      then
        let value = trim (String.sub arg 7 (String.length arg - 7)) in
        if is_string_literal value then
          Some (String.sub value 1 (String.length value - 2))
        else if value <> "" then Some value
        else None
      else None)
    (arguments occurrence)

(* Message format string (span name for span macros):
   the first top-level argument that is a whole string
   literal, unquoted with escapes kept verbatim.
   Field values that are string literals sit inside
   assignment arguments and do not count; [enabled!]
   and field-only events have none. *)
let message_format occurrence =
  if not (is_tracing occurrence) then None
  else
    List.find_map
      (fun arg ->
        let arg = trim arg in
        if is_string_literal arg then
          Some (String.sub arg 1 (String.length arg - 2))
        else None)
      (arguments occurrence)

let is_ident_char c =
  (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
  || (c >= '0' && c <= '9') || c = '_' || c = '.'

(* Structured field names in written order: [name =
   value] assignments (dotted names kept whole),
   [%name]/[?name] display/debug shorthand and bare
   [name] shorthand captures.  The [target:] and
   [name:] span/event parameters, [Level::X], the
   message string and its format arguments are not
   fields. *)
let field_names occurrence =
  if not (is_tracing occurrence) then []
  else
    let seen_message = ref false in
    let rec of_arg arg =
      let arg = trim arg in
      if is_string_literal arg then begin
        seen_message := true;
        []
      end
      else if !seen_message then []
      else if contains arg "Level::" then []
      else if
        String.length arg > 7
        && (String.sub arg 0 7 = "target:"
            || String.sub arg 0 5 = "name:")
      then []
      else if
        (* brace field group: [{ event.name = ..., x }] *)
        String.length arg > 1 && arg.[0] = '{'
        && arg.[String.length arg - 1] = '}'
      then
        List.concat_map of_arg
          (split_arguments
             (String.sub arg 1 (String.length arg - 2)))
      else
        let arg =
          if
            String.length arg > 0
            && (arg.[0] = '%' || arg.[0] = '?')
          then String.sub arg 1 (String.length arg - 1)
          else arg
        in
        let n = String.length arg in
        let rec name_end i =
          if i < n && is_ident_char arg.[i] then name_end (i + 1)
          else i
        in
        let e = name_end 0 in
        if e = 0 then []
        else
          let rest = trim (String.sub arg e (n - e)) in
          if rest = "" then [ String.sub arg 0 e ]
          else if
            String.length rest > 0 && rest.[0] = '='
            && (String.length rest = 1 || rest.[1] <> '=')
          then [ String.sub arg 0 e ]
          else []
    in
    List.concat_map of_arg (arguments occurrence)

(* [biased;] as the first select token (comments may
   precede it): branches poll in written order, so
   the earliest ready branch wins; without it tokio
   polls in random order.  The crossbeam [select!]
   has no biased form. *)
let is_biased occurrence =
  if not (is_select occurrence) then false
  else
    let inner = inner_text occurrence in
    match String.index_opt inner '=' with
    | Some first_arrow ->
        contains (String.sub inner 0 first_arrow) "biased;"
    | None -> contains inner "biased;"

(* Select branches: [pattern = future => handler]
   arms, counted by top-level [=>] (nested match arms
   inside a handler sit at bracket depth above zero
   or after the branch's own arrow... a handler that
   is a bare match expression can still add arrows;
   the census texts keep handlers braced or simple,
   and the count is the written arm count for them). *)
let branch_count occurrence =
  if not (is_select occurrence) then 0
  else
    let s = inner_text occurrence in
    let n = String.length s in
    let rec skip_string i =
      if i >= n then n
      else if s.[i] = '\\' then skip_string (i + 2)
      else if s.[i] = '"' then i + 1
      else skip_string (i + 1)
    in
    let rec go i depth count =
      if i >= n then count
      else if s.[i] = '"' then go (skip_string (i + 1)) depth count
      else if s.[i] = '(' || s.[i] = '[' || s.[i] = '{' then
        go (i + 1) (depth + 1) count
      else if s.[i] = ')' || s.[i] = ']' || s.[i] = '}' then
        go (i + 1) (depth - 1) count
      else if
        depth = 0 && s.[i] = '=' && i + 1 < n && s.[i + 1] = '>'
      then go (i + 2) depth (count + 1)
      else go (i + 1) depth count
    in
    go 0 0 0

(* [try_join!] completes with the first error instead
   of waiting for every future. *)
let short_circuits_on_error occurrence =
  kind occurrence = "try_join"

let count_where pred occurrences =
  List.length (List.filter pred occurrences)

let count_kind name occurrences =
  count_where (fun o -> kind o = name) occurrences

let count_path path occurrences =
  count_where (fun o -> o.path = path) occurrences

let count_test_source occurrences =
  count_where is_test_source occurrences

let count_tracing occurrences = count_where is_tracing occurrences

let count_biased occurrences = count_where is_biased occurrences

let count_with_target occurrences =
  count_where (fun o -> target o <> None) occurrences

let count_with_message occurrences =
  count_where (fun o -> message_format o <> None) occurrences

let find ~source ~line occurrences =
  List.find_opt
    (fun o -> o.source = source && o.line = line)
    occurrences
