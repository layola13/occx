(* Completeness deepening round 31 (2026-12-25, tools
   line): body-level surface opened in round 30
   (primary-lens total 64,250, predicate macros 769
   bodied, 63,481 remaining).  This round bodies the
   next coherent macro family inside the macro lens:
   the anyhow error-construction macros [bail!],
   [anyhow!] and [ensure!] -- 391 occurrences, exactly
   the round-30 census sub-count (bail 161, anyhow 203,
   ensure 27; path-qualified [anyhow::...] 172, bare
   219; test-file 126; only 8 of the 18 owning crates
   carry any: rmcp-client 216, codex-mcp 121,
   code-mode-host 24, ext/goal 22, core/tools 4,
   git-utils 2, apply-patch 1, file-search 1; core/
   unified_exec, tools, file-system, file-watcher,
   exec-server-protocol, code-mode, code-mode-protocol,
   code-mode-runtime, shell-command and execpolicy
   none).  Masked census as in round 30 (string/
   comment/char-literal masked for detection, original
   text kept for verbatim excerpts; 636 files); the
   same census reproduces round 30's [matches!] 703
   exactly.  Forms: message form (first argument a
   format string; for [ensure!] the second) 354,
   error-expression form ([bail!(err)] / [anyhow!(err)]
   wrapping an existing error value) 37, [ensure!]
   with a message 27 of 27; 94 occurrences carry 109
   format placeholders.  Verbatim presence in prior
   body text: full invocation text 4 of 391 already
   present inside earlier assertion/production bodies
   and re-bodied here so the cluster denominator
   closes; the rest absent/shallow.

   Semantics, as anyhow defines them: [anyhow!(...)]
   constructs an [anyhow::Error] value -- from a format
   string plus arguments, or by wrapping an existing
   error expression -- without transferring control.
   [bail!(...)] is [return Err(anyhow!(...))]: an
   abrupt transfer out of the enclosing function.
   [ensure!(cond, ...)] is [if !cond { bail!(...) }]:
   the condition decides, the message is only built on
   failure.  This module is the shared semantic core;
   the three sibling registry modules body all 391
   occurrences semantic 1:1 (source, line, kind,
   path-qualified flag, invocation text verbatim with
   whitespace outside string literals collapsed).
   [arguments] splits the invocation at top-level
   commas, [condition] is the [ensure!] guard,
   [message_format] the format string when the message
   form is used, [format_arguments] the remaining
   arguments, [error_expression] the wrapped error of
   the expression form, [placeholders] the [{...}]
   captures of the format string ({{ and }} are
   literal braces), [render_message] substitutes
   positional/named captures as [format!] does (format
   specs after [:] are stripped, not interpreted),
   [ensure_outcome] decides pass/bail from a caller-
   supplied condition value; host effects stay with
   the caller via [run]'s check callback.  ococ
   overlap: ococ is OCaml and has no Rust anyhow macro
   surface; registered only, no replacement. *)

type error_macro = {
  source : string;
  line : int;
  kind : string;
  qualified : bool;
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

(* Top-level arguments: split at commas at bracket
   depth zero, skipping double-quoted string literals
   (with backslash escapes) so commas inside literals,
   nested invocations or struct literals do not split.
   A trailing comma yields a final empty argument,
   dropped here. *)
let arguments occurrence =
  let s = inner_text occurrence in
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

(* [bail!] returns early with the error; [ensure!]
   bails when its condition fails; [anyhow!] only
   constructs the error value. *)
let transfers_control occurrence =
  occurrence.kind = "bail" || occurrence.kind = "ensure"

(* The [ensure!] guard condition, evaluated first;
   the message arguments are built only on failure.
   [bail!]/[anyhow!] have no condition. *)
let condition occurrence =
  if occurrence.kind <> "ensure" then None
  else
    match arguments occurrence with
    | cond :: _ -> Some cond
    | [] -> None

(* The message argument: first for [bail!]/[anyhow!],
   second for [ensure!] (after the condition). *)
let message_argument occurrence =
  let args = arguments occurrence in
  if occurrence.kind = "ensure" then
    match args with _ :: message :: _ -> Some message | _ -> None
  else match args with message :: _ -> Some message | [] -> None

let is_string_literal s =
  String.length s >= 2 && s.[0] = '"' && s.[String.length s - 1] = '"'

(* Message form: the message argument is a format
   string literal.  Its contents, unquoted but with
   escapes kept verbatim as written. *)
let message_format occurrence =
  match message_argument occurrence with
  | Some message when is_string_literal message ->
      Some (String.sub message 1 (String.length message - 2))
  | _ -> None

(* Error-expression form: [bail!(err)] / [anyhow!(err)]
   wraps an existing error value instead of formatting
   a message.  [ensure!] always carries a message in
   this census, so it has no error expression. *)
let error_expression occurrence =
  if occurrence.kind = "ensure" then None
  else
    match message_argument occurrence with
    | Some message when not (is_string_literal message) ->
        Some message
    | _ -> None

(* Arguments after the message format string, bound to
   its positional/named placeholders. *)
let format_arguments occurrence =
  let args = arguments occurrence in
  let rest =
    if occurrence.kind = "ensure" then
      match args with _ :: _ :: rest -> rest | _ -> []
    else match args with _ :: rest -> rest | [] -> []
  in
  if message_format occurrence = None then [] else rest

(* [{...}] captures of the format string in order,
   each capture's text without braces ([{}] is [""],
   [{name:?}] is ["name:?"]); [{{] and [}}] are
   literal braces, not captures. *)
let placeholders occurrence =
  match message_format occurrence with
  | None -> []
  | Some format ->
      let n = String.length format in
      let rec go i acc =
        if i >= n then List.rev acc
        else if format.[i] = '{' && i + 1 < n && format.[i + 1] = '{'
        then go (i + 2) acc
        else if format.[i] = '}' && i + 1 < n && format.[i + 1] = '}'
        then go (i + 2) acc
        else if format.[i] = '{' then
          match String.index_from_opt format i '}' with
          | Some j ->
              go (j + 1)
                (String.sub format (i + 1) (j - i - 1) :: acc)
          | None -> List.rev acc
        else go (i + 1) acc
      in
      go 0 []

(* Render the message as [format!] does for the
   captures this census carries: [{}] and [{N}] take
   positional values in order, [{name}] takes a named
   value (the captured variable), a [:spec] suffix
   ([{x:?}], [{x:#}]) is stripped rather than
   interpreted, [{{]/[}}] render as literal braces.
   Unknown captures render verbatim.  Error-expression
   form has no message to render. *)
let render_message ~positional ~named occurrence =
  match message_format occurrence with
  | None -> None
  | Some format ->
      let n = String.length format in
      let buf = Buffer.create n in
      let next_positional = ref 0 in
      let lookup capture =
        let name =
          match String.index_opt capture ':' with
          | Some i -> String.sub capture 0 i
          | None -> capture
        in
        if name = "" then begin
          let i = !next_positional in
          incr next_positional;
          List.nth_opt positional i
        end
        else if
          String.for_all (fun c -> c >= '0' && c <= '9') name
        then List.nth_opt positional (int_of_string name)
        else List.assoc_opt name named
      in
      let rec go i =
        if i >= n then ()
        else if format.[i] = '{' && i + 1 < n && format.[i + 1] = '{'
        then begin
          Buffer.add_char buf '{';
          go (i + 2)
        end
        else if format.[i] = '}' && i + 1 < n && format.[i + 1] = '}'
        then begin
          Buffer.add_char buf '}';
          go (i + 2)
        end
        else if format.[i] = '{' then
          match String.index_from_opt format i '}' with
          | Some j ->
              let capture =
                String.sub format (i + 1) (j - i - 1)
              in
              (match lookup capture with
               | Some value -> Buffer.add_string buf value
               | None ->
                   Buffer.add_string buf
                     (String.sub format i (j - i + 1)));
              go (j + 1)
          | None ->
              Buffer.add_char buf format.[i];
              go (i + 1)
        else begin
          Buffer.add_char buf format.[i];
          go (i + 1)
        end
      in
      go 0;
      Some (Buffer.contents buf)

(* [ensure!] outcome under a caller-supplied condition
   value: true passes (execution continues), false
   bails with the message.  Other kinds have no
   outcome. *)
let ensure_outcome ~condition_value occurrence =
  if occurrence.kind <> "ensure" then None
  else Some (if condition_value then `Pass else `Bail)

let count_where pred occurrences =
  List.length (List.filter pred occurrences)

let count_kind kind occurrences =
  count_where (fun o -> o.kind = kind) occurrences

let count_qualified occurrences =
  count_where (fun o -> o.qualified) occurrences

let count_test_source occurrences =
  count_where is_test_source occurrences

let count_message_form occurrences =
  count_where (fun o -> message_format o <> None) occurrences

let count_error_expression occurrences =
  count_where (fun o -> error_expression o <> None) occurrences

let count_with_placeholders occurrences =
  count_where (fun o -> placeholders o <> []) occurrences

let find ~source ~line occurrences =
  List.find_opt
    (fun o -> o.source = source && o.line = line)
    occurrences
