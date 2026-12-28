(* Completeness deepening round 27 (2026-12-25, tools line):
   named/fn/non-fn/impl/module-declaration/re-export/derive/serde/cfg/allow/expect
   layers are closed, so this round opens the next two
   sibling-attribute layers -- every thiserror
   #[error]/#[from]/#[source] and every tracing
   #[instrument]. Masked census over the 18 owning crates
   (upstream 52baeae; string/comment/char-literal masked)
   finds 97 thiserror attributes (#[error] 77, #[from] 12,
   #[source] 8; 16 source files; 12 transparent, 5 with extra
   format args; owners variant 73, field 20, struct 4) and 58
   instrument attributes (#[instrument] 36,
   #[tracing::instrument] 22; 24 source files; all fn owners,
   all skip_all). This round bodies both layers semantic 1:1
   (155 total). This module bodies the core/tools +
   core/unified_exec share (10 occurrences, 1 files; error
   10; 0 transparent, 1 with extra format args; owners
   variant 10) semantic 1:1: each attribute is a real binding
   returning its source, header verbatim (whitespace
   collapsed), kind, Display template (unescaped) or
   transparent delegation, extra format arguments verbatim,
   owner kind and owner declaration line verbatim (whitespace
   collapsed). [render] is the Display impl thiserror
   derives, [generates_from]/[exposes_source] the
   From/Error::source surface; host effects stay with the
   caller via [run]'s check callback. ococ overlap: ococ
   formats errors ad hoc with no thiserror surface;
   registered only, no replacement. cfg_attr attributes and
   private [use] imports are later layers, not claimed. *)

type thiserror_attr = {
  source : string; header : string; kind : string;
  display : string option; transparent : bool;
  fmt_args : string list; owner_kind : string; owner : string; }
let bodied_occurrences = 10
let run ~check attr = check attr
let count_kind kind attrs =
  List.length (List.filter (fun a -> a.kind = kind) attrs)
let count_owner_kind kind attrs =
  List.length (List.filter (fun a -> a.owner_kind = kind) attrs)
let is_transparent attr = attr.transparent
let count_transparent attrs =
  List.length (List.filter is_transparent attrs)
(* #[from] generates the From impl and implies the field
   is the error source; #[source] only exposes it via
   Error::source.  A field merely named [source] is also
   treated as the source by thiserror, but that is not an
   attribute occurrence and is not counted here. *)
let generates_from attr = attr.kind = "from"
let exposes_source attr = attr.kind = "from" || attr.kind = "source"
let count_exposes_source attrs =
  List.length (List.filter exposes_source attrs)
let has_display attr = attr.display <> None
(* Placeholders thiserror passes to write!: {field},
   {0}, {field:?}, {field:.0?} and bare {} fed by the
   extra format arguments in order. *)
let placeholders attr =
  match attr.display with
  | None -> []
  | Some tpl ->
      let n = String.length tpl in
      let rec go i acc =
        if i >= n then List.rev acc
        else if tpl.[i] = '{' && i + 1 < n && tpl.[i + 1] = '{'
        then go (i + 2) acc
        else if tpl.[i] = '{' then
          match String.index_from_opt tpl i '}' with
          | Some j -> go (j + 1) (String.sub tpl (i + 1) (j - i - 1) :: acc)
          | None -> List.rev acc
        else go (i + 1) acc
      in
      go 0 []
let placeholder_key ph =
  match String.index_opt ph ':' with
  | Some i -> String.sub ph 0 i
  | None -> ph
(* Render the Display impl: named/indexed placeholders
   resolve through [values], bare {} through [positional]
   (the evaluated fmt_args); transparent delegates to the
   inner error's Display. *)
let render ~values ~positional ~inner attr =
  if attr.transparent then inner
  else
    match attr.display with
    | None -> inner
    | Some tpl ->
        let buf = Buffer.create (String.length tpl + 16) in
        let n = String.length tpl in
        let pos = ref positional in
        let rec go i =
          if i < n then
            if tpl.[i] = '{' && i + 1 < n && tpl.[i + 1] = '{' then begin
              Buffer.add_char buf '{'; go (i + 2)
            end
            else if tpl.[i] = '}' && i + 1 < n && tpl.[i + 1] = '}' then begin
              Buffer.add_char buf '}'; go (i + 2)
            end
            else if tpl.[i] = '{' then begin
              match String.index_from_opt tpl i '}' with
              | Some j ->
                  let key =
                    placeholder_key (String.sub tpl (i + 1) (j - i - 1))
                  in
                  let v =
                    if key = "" then
                      match !pos with
                      | v :: rest -> pos := rest; v
                      | [] -> ""
                    else
                      match List.assoc_opt key values with
                      | Some v -> v
                      | None -> "{" ^ key ^ "}"
                  in
                  Buffer.add_string buf v; go (j + 1)
              | None -> Buffer.add_char buf tpl.[i]; go (i + 1)
            end
            else begin Buffer.add_char buf tpl.[i]; go (i + 1) end
        in
        go 0; Buffer.contents buf


module CoreSrcUnifiedExecErrors = struct
  let error_cancelled () : thiserror_attr =
    { source = "core/src/unified_exec/errors.rs";
      header = "#[error(\"command cancelled\")]";
      kind = "error"; display = Some "command cancelled";
      transparent = false; fmt_args = [];
      owner_kind = "variant";
      owner = "Cancelled," }
  let error_create_process () : thiserror_attr =
    { source = "core/src/unified_exec/errors.rs";
      header = "#[error(\"Failed to create unified exec process: {message}\")]";
      kind = "error"; display = Some "Failed to create unified exec process: {message}";
      transparent = false; fmt_args = [];
      owner_kind = "variant";
      owner = "CreateProcess { message: String }," }
  let error_process_failed () : thiserror_attr =
    { source = "core/src/unified_exec/errors.rs";
      header = "#[error(\"Unified exec process failed: {message}\")]";
      kind = "error"; display = Some "Unified exec process failed: {message}";
      transparent = false; fmt_args = [];
      owner_kind = "variant";
      owner = "ProcessFailed { message: String }," }
  let error_unknown_process_id () : thiserror_attr =
    { source = "core/src/unified_exec/errors.rs";
      header = "#[error(\"Unknown process id {process_id}\")]";
      kind = "error"; display = Some "Unknown process id {process_id}";
      transparent = false; fmt_args = [];
      owner_kind = "variant";
      owner = "UnknownProcessId { process_id: i32 }," }
  let error_stdin_approval () : thiserror_attr =
    { source = "core/src/unified_exec/errors.rs";
      header = "#[error(\"stdin approval failed: {0:?}\")]";
      kind = "error"; display = Some "stdin approval failed: {0:?}";
      transparent = false; fmt_args = [];
      owner_kind = "variant";
      owner = "StdinApproval(crate::tools::sandboxing::ToolError)," }
  let error_write_to_stdin () : thiserror_attr =
    { source = "core/src/unified_exec/errors.rs";
      header = "#[error(\"failed to write to stdin\")]";
      kind = "error"; display = Some "failed to write to stdin";
      transparent = false; fmt_args = [];
      owner_kind = "variant";
      owner = "WriteToStdin," }
  let error_stdin_closed () : thiserror_attr =
    { source = "core/src/unified_exec/errors.rs";
      header = "#[error( \"stdin is closed for this session; rerun exec_command with tty=true to keep stdin open\" )]";
      kind = "error"; display = Some "stdin is closed for this session; rerun exec_command with tty=true to keep stdin open";
      transparent = false; fmt_args = [];
      owner_kind = "variant";
      owner = "StdinClosed," }
  let error_missing_command_line () : thiserror_attr =
    { source = "core/src/unified_exec/errors.rs";
      header = "#[error(\"missing command line for unified exec request\")]";
      kind = "error"; display = Some "missing command line for unified exec request";
      transparent = false; fmt_args = [];
      owner_kind = "variant";
      owner = "MissingCommandLine," }
  let error_sandbox_denied () : thiserror_attr =
    { source = "core/src/unified_exec/errors.rs";
      header = "#[error(\"Command denied by sandbox: {message}\")]";
      kind = "error"; display = Some "Command denied by sandbox: {message}";
      transparent = false; fmt_args = [];
      owner_kind = "variant";
      owner = "SandboxDenied {" }
  let error_foreign_path () : thiserror_attr =
    { source = "core/src/unified_exec/errors.rs";
      header = "#[error(\"{path} is not valid on {}\", std::env::consts::OS)]";
      kind = "error"; display = Some "{path} is not valid on {}";
      transparent = false; fmt_args = ["std::env::consts::OS"];
      owner_kind = "variant";
      owner = "ForeignPath { path: PathUri }," }
  let all = [
    error_cancelled ();
    error_create_process ();
    error_process_failed ();
    error_unknown_process_id ();
    error_stdin_approval ();
    error_write_to_stdin ();
    error_stdin_closed ();
    error_missing_command_line ();
    error_sandbox_denied ();
    error_foreign_path ();
  ]
end

let all_attrs =
  CoreSrcUnifiedExecErrors.all
