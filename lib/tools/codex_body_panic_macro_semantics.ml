(* Completeness deepening round 32 (2026-12-25, tools
   line): body-level surface opened in round 30
   (primary-lens total 64,250, predicate macros 769
   bodied round 30, anyhow error macros 391 bodied
   round 31, 63,090 remaining).  This round bodies
   the next coherent macro family inside the macro
   lens: the panic macros [panic!]/[unreachable!],
   509 occurrences, exactly the round-30 census
   panic-family sub-count (panic 463, unreachable 46;
   [todo!]/[unimplemented!] none; no path-qualified
   form; test-file 430, production-file 79; 14 of 18
   owning crates carry any: core/tools 168,
   rmcp-client 105, codex-mcp 89, code-mode-runtime
   65, code-mode-host 29, code-mode 12, ext/goal 12,
   apply-patch 11, core/unified_exec 9, tools 3,
   execpolicy 2, git-utils 2, exec-server-protocol
   1, file-search 1; file-system, file-watcher,
   code-mode-protocol and shell-command none).
   Masked census as in round 30 (string/comment/
   char-literal masked for detection, original text
   kept for verbatim excerpts; 636 files),
   reproducing round 30's [matches!] 703 exactly as
   a census check.  Forms: message form (format
   string first) 497, empty [unreachable!()] 12,
   [panic!()] none; only 2 occurrences carry a
   positional format argument after the string, the
   rest capture named variables in the format string;
   149 occurrences carry 156 format placeholders.
   Verbatim full-text presence in prior body text
   (OCaml-escaped form): 6 of 509 already present
   inside earlier bodies and re-bodied here so the
   cluster denominator closes.

   Semantics, as std defines them: both macros
   diverge -- they begin unwinding with a panic
   payload and never return.  [panic!("msg", ...)]
   payload is the formatted message ([panic!()] with
   no argument, absent here, is "explicit panic").
   [unreachable!()] payload is "internal error:
   entered unreachable code"; [unreachable!("msg",
   ...)] appends ": " plus the formatted message.
   This module is the shared semantic core; the
   three sibling registry modules body all 509
   occurrences semantic 1:1 (source, line, kind,
   invocation text verbatim with whitespace outside
   string literals collapsed).  [arguments] splits
   the invocation at top-level commas,
   [message_format] the format string when present,
   [format_arguments] the remaining arguments,
   [placeholders] the [{...}] captures of the format
   string ({{ and }} are literal braces),
   [render_message] substitutes positional/named
   captures as [format!] does (format specs after
   [:] are stripped, not interpreted),
   [panic_payload] is the full std payload text for
   caller-supplied capture values; host effects stay
   with the caller via [run]'s check callback.  ococ
   overlap: ococ is OCaml and has no Rust panic
   macro surface; registered only, no replacement. *)

type panic_macro = {
  source : string;
  line : int;
  kind : string;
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
   (with backslash escapes) so commas inside literals
   or nested invocations do not split.  A trailing
   comma yields a final empty argument, dropped
   here. *)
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

(* Both macros diverge: control never returns to the
   caller; unwinding begins with the panic payload. *)
let diverges _occurrence = true

let is_unreachable occurrence = occurrence.kind = "unreachable"

let is_string_literal s =
  String.length s >= 2 && s.[0] = '"' && s.[String.length s - 1] = '"'

(* Message form: the first argument is a format
   string literal.  Its contents, unquoted but with
   escapes kept verbatim as written.  Empty
   [unreachable!()] has no message format. *)
let message_format occurrence =
  match arguments occurrence with
  | message :: _ when is_string_literal message ->
      Some (String.sub message 1 (String.length message - 2))
  | _ -> None

(* Arguments after the message format string, bound
   to its positional placeholders; empty when the
   captures are named variables only. *)
let format_arguments occurrence =
  if message_format occurrence = None then []
  else match arguments occurrence with _ :: rest -> rest | [] -> []

(* [{...}] captures of the format string in order,
   each capture's text without braces ([{}] is [""],
   [{other:?}] is ["other:?"]); [{{] and [}}] are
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
   positional values in order, [{name}] takes a
   named value (the captured variable), a [:spec]
   suffix ([{other:?}]) is stripped rather than
   interpreted, [{{]/[}}] render as literal braces.
   Unknown captures render verbatim.  Empty
   [unreachable!()] has no message to render. *)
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

(* The full std panic payload: [panic!] is the
   rendered message alone ("explicit panic" with no
   argument, absent in this census); [unreachable!]
   prefixes "internal error: entered unreachable
   code", with ": " plus the rendered message when
   one is given. *)
let panic_payload ~positional ~named occurrence =
  match (occurrence.kind, render_message ~positional ~named occurrence) with
  | "unreachable", None -> "internal error: entered unreachable code"
  | "unreachable", Some message ->
      "internal error: entered unreachable code: " ^ message
  | _, None -> "explicit panic"
  | _, Some message -> message

let count_where pred occurrences =
  List.length (List.filter pred occurrences)

let count_kind kind occurrences =
  count_where (fun o -> o.kind = kind) occurrences

let count_test_source occurrences =
  count_where is_test_source occurrences

let count_message_form occurrences =
  count_where (fun o -> message_format o <> None) occurrences

let count_empty occurrences =
  count_where (fun o -> arguments o = []) occurrences

let count_with_placeholders occurrences =
  count_where (fun o -> placeholders o <> []) occurrences

let find ~source ~line occurrences =
  List.find_opt
    (fun o -> o.source = source && o.line = line)
    occurrences
