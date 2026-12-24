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
   (155 total). This module bodies the the remaining crates
   share (46 occurrences, 7 files; error 36, from 7, source
   3; 6 transparent, 0 with extra format args; owners variant
   33, field 10, struct 3) semantic 1:1: each attribute is a
   real binding returning its source, header verbatim
   (whitespace collapsed), kind, Display template (unescaped)
   or transparent delegation, extra format arguments
   verbatim, owner kind and owner declaration line verbatim
   (whitespace collapsed). [render] is the Display impl
   thiserror derives, [generates_from]/[exposes_source] the
   From/Error::source surface; host effects stay with the
   caller via [run]'s check callback. ococ overlap: ococ
   formats errors ad hoc with no thiserror surface;
   registered only, no replacement. cfg_attr attributes and
   private [use] imports are later layers, not claimed. *)

type thiserror_attr = {
  source : string; header : string; kind : string;
  display : string option; transparent : bool;
  fmt_args : string list; owner_kind : string; owner : string; }
let bodied_occurrences = 46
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


module ToolsSrcFunctionCallError = struct
  let error_respond_to_model () : thiserror_attr =
    { source = "tools/src/function_call_error.rs";
      header = "#[error(\"{0}\")]";
      kind = "error"; display = Some "{0}";
      transparent = false; fmt_args = [];
      owner_kind = "variant";
      owner = "RespondToModel(String)," }
  let error_failed_before_execution () : thiserror_attr =
    { source = "tools/src/function_call_error.rs";
      header = "#[error(\"{0}\")]";
      kind = "error"; display = Some "{0}";
      transparent = false; fmt_args = [];
      owner_kind = "variant";
      owner = "FailedBeforeExecution(String)," }
  let error_blocked () : thiserror_attr =
    { source = "tools/src/function_call_error.rs";
      header = "#[error(\"{0}\")]";
      kind = "error"; display = Some "{0}";
      transparent = false; fmt_args = [];
      owner_kind = "variant";
      owner = "Blocked(String)," }
  let error_fatal () : thiserror_attr =
    { source = "tools/src/function_call_error.rs";
      header = "#[error(\"Fatal error: {0}\")]";
      kind = "error"; display = Some "Fatal error: {0}";
      transparent = false; fmt_args = [];
      owner_kind = "variant";
      owner = "Fatal(String)," }
  let all = [
    error_respond_to_model ();
    error_failed_before_execution ();
    error_blocked ();
    error_fatal ();
  ]
end

module ToolsSrcIndirectNamespacePrefixes = struct
  let error_indirect_namespace_prefix_conflict () : thiserror_attr =
    { source = "tools/src/indirect_namespace_prefixes.rs";
      header = "#[error( \"Conflicting indirect description prefixes for namespace `{namespace}`: `{first_source}` and `{second_source}`\" )]";
      kind = "error"; display = Some "Conflicting indirect description prefixes for namespace `{namespace}`: `{first_source}` and `{second_source}`";
      transparent = false; fmt_args = [];
      owner_kind = "struct";
      owner = "pub struct IndirectNamespacePrefixConflict {" }
  let all = [
    error_indirect_namespace_prefix_conflict ();
  ]
end

module ApplyPatchSrcLib = struct
  let error_parse_error () : thiserror_attr =
    { source = "apply-patch/src/lib.rs";
      header = "#[error(transparent)]";
      kind = "error"; display = None;
      transparent = true; fmt_args = [];
      owner_kind = "variant";
      owner = "ParseError(#[from] ParseError)," }
  let from_parse_error () : thiserror_attr =
    { source = "apply-patch/src/lib.rs";
      header = "#[from]";
      kind = "from"; display = None;
      transparent = false; fmt_args = [];
      owner_kind = "field";
      owner = "ParseError(#[from] ParseError)," }
  let error_io_error () : thiserror_attr =
    { source = "apply-patch/src/lib.rs";
      header = "#[error(transparent)]";
      kind = "error"; display = None;
      transparent = true; fmt_args = [];
      owner_kind = "variant";
      owner = "IoError(#[from] IoError)," }
  let from_io_error () : thiserror_attr =
    { source = "apply-patch/src/lib.rs";
      header = "#[from]";
      kind = "from"; display = None;
      transparent = false; fmt_args = [];
      owner_kind = "field";
      owner = "IoError(#[from] IoError)," }
  let error_compute_replacements () : thiserror_attr =
    { source = "apply-patch/src/lib.rs";
      header = "#[error(\"{0}\")]";
      kind = "error"; display = Some "{0}";
      transparent = false; fmt_args = [];
      owner_kind = "variant";
      owner = "ComputeReplacements(String)," }
  let error_path_uri () : thiserror_attr =
    { source = "apply-patch/src/lib.rs";
      header = "#[error(transparent)]";
      kind = "error"; display = None;
      transparent = true; fmt_args = [];
      owner_kind = "variant";
      owner = "PathUri(#[from] PathUriParseError)," }
  let from_path_uri () : thiserror_attr =
    { source = "apply-patch/src/lib.rs";
      header = "#[from]";
      kind = "from"; display = None;
      transparent = false; fmt_args = [];
      owner_kind = "field";
      owner = "PathUri(#[from] PathUriParseError)," }
  let error_implicit_invocation () : thiserror_attr =
    { source = "apply-patch/src/lib.rs";
      header = "#[error( \"patch detected without explicit call to apply_patch. Rerun as [\\\"apply_patch\\\", \\\"<patch>\\\"]\" )]";
      kind = "error"; display = Some "patch detected without explicit call to apply_patch. Rerun as [\"apply_patch\", \"<patch>\"]";
      transparent = false; fmt_args = [];
      owner_kind = "variant";
      owner = "ImplicitInvocation," }
  let error_io_error_2 () : thiserror_attr =
    { source = "apply-patch/src/lib.rs";
      header = "#[error(\"{context}: {source}\")]";
      kind = "error"; display = Some "{context}: {source}";
      transparent = false; fmt_args = [];
      owner_kind = "struct";
      owner = "pub struct IoError {" }
  let source_source () : thiserror_attr =
    { source = "apply-patch/src/lib.rs";
      header = "#[source]";
      kind = "source"; display = None;
      transparent = false; fmt_args = [];
      owner_kind = "field";
      owner = "source: std::io::Error," }
  let error_apply_patch_failure () : thiserror_attr =
    { source = "apply-patch/src/lib.rs";
      header = "#[error(\"{error}\")]";
      kind = "error"; display = Some "{error}";
      transparent = false; fmt_args = [];
      owner_kind = "struct";
      owner = "pub struct ApplyPatchFailure {" }
  let source_error () : thiserror_attr =
    { source = "apply-patch/src/lib.rs";
      header = "#[source]";
      kind = "source"; display = None;
      transparent = false; fmt_args = [];
      owner_kind = "field";
      owner = "error: ApplyPatchError," }
  let all = [
    error_parse_error ();
    from_parse_error ();
    error_io_error ();
    from_io_error ();
    error_compute_replacements ();
    error_path_uri ();
    from_path_uri ();
    error_implicit_invocation ();
    error_io_error_2 ();
    source_source ();
    error_apply_patch_failure ();
    source_error ();
  ]
end

module ApplyPatchSrcParser = struct
  let error_invalid_patch_error () : thiserror_attr =
    { source = "apply-patch/src/parser.rs";
      header = "#[error(\"invalid patch: {0}\")]";
      kind = "error"; display = Some "invalid patch: {0}";
      transparent = false; fmt_args = [];
      owner_kind = "variant";
      owner = "InvalidPatchError(String)," }
  let error_invalid_hunk_error () : thiserror_attr =
    { source = "apply-patch/src/parser.rs";
      header = "#[error(\"invalid hunk at line {line_number}, {message}\")]";
      kind = "error"; display = Some "invalid hunk at line {line_number}, {message}";
      transparent = false; fmt_args = [];
      owner_kind = "variant";
      owner = "InvalidHunkError { message: String, line_number: usize }," }
  let all = [
    error_invalid_patch_error ();
    error_invalid_hunk_error ();
  ]
end

module ExecpolicySrcAmend = struct
  let error_empty_prefix () : thiserror_attr =
    { source = "execpolicy/src/amend.rs";
      header = "#[error(\"prefix rule requires at least one token\")]";
      kind = "error"; display = Some "prefix rule requires at least one token";
      transparent = false; fmt_args = [];
      owner_kind = "variant";
      owner = "EmptyPrefix," }
  let error_invalid_network_rule () : thiserror_attr =
    { source = "execpolicy/src/amend.rs";
      header = "#[error(\"invalid network rule: {0}\")]";
      kind = "error"; display = Some "invalid network rule: {0}";
      transparent = false; fmt_args = [];
      owner_kind = "variant";
      owner = "InvalidNetworkRule(String)," }
  let error_missing_parent () : thiserror_attr =
    { source = "execpolicy/src/amend.rs";
      header = "#[error(\"policy path has no parent: {path}\")]";
      kind = "error"; display = Some "policy path has no parent: {path}";
      transparent = false; fmt_args = [];
      owner_kind = "variant";
      owner = "MissingParent { path: PathBuf }," }
  let error_create_policy_dir () : thiserror_attr =
    { source = "execpolicy/src/amend.rs";
      header = "#[error(\"failed to create policy directory {dir}: {source}\")]";
      kind = "error"; display = Some "failed to create policy directory {dir}: {source}";
      transparent = false; fmt_args = [];
      owner_kind = "variant";
      owner = "CreatePolicyDir {" }
  let error_serialize_prefix () : thiserror_attr =
    { source = "execpolicy/src/amend.rs";
      header = "#[error(\"failed to format prefix tokens: {source}\")]";
      kind = "error"; display = Some "failed to format prefix tokens: {source}";
      transparent = false; fmt_args = [];
      owner_kind = "variant";
      owner = "SerializePrefix { source: serde_json::Error }," }
  let error_serialize_network_rule () : thiserror_attr =
    { source = "execpolicy/src/amend.rs";
      header = "#[error(\"failed to serialize network rule field: {source}\")]";
      kind = "error"; display = Some "failed to serialize network rule field: {source}";
      transparent = false; fmt_args = [];
      owner_kind = "variant";
      owner = "SerializeNetworkRule { source: serde_json::Error }," }
  let error_open_policy_file () : thiserror_attr =
    { source = "execpolicy/src/amend.rs";
      header = "#[error(\"failed to open policy file {path}: {source}\")]";
      kind = "error"; display = Some "failed to open policy file {path}: {source}";
      transparent = false; fmt_args = [];
      owner_kind = "variant";
      owner = "OpenPolicyFile {" }
  let error_write_policy_file () : thiserror_attr =
    { source = "execpolicy/src/amend.rs";
      header = "#[error(\"failed to write to policy file {path}: {source}\")]";
      kind = "error"; display = Some "failed to write to policy file {path}: {source}";
      transparent = false; fmt_args = [];
      owner_kind = "variant";
      owner = "WritePolicyFile {" }
  let error_lock_policy_file () : thiserror_attr =
    { source = "execpolicy/src/amend.rs";
      header = "#[error(\"failed to lock policy file {path}: {source}\")]";
      kind = "error"; display = Some "failed to lock policy file {path}: {source}";
      transparent = false; fmt_args = [];
      owner_kind = "variant";
      owner = "LockPolicyFile {" }
  let error_seek_policy_file () : thiserror_attr =
    { source = "execpolicy/src/amend.rs";
      header = "#[error(\"failed to seek policy file {path}: {source}\")]";
      kind = "error"; display = Some "failed to seek policy file {path}: {source}";
      transparent = false; fmt_args = [];
      owner_kind = "variant";
      owner = "SeekPolicyFile {" }
  let error_read_policy_file () : thiserror_attr =
    { source = "execpolicy/src/amend.rs";
      header = "#[error(\"failed to read policy file {path}: {source}\")]";
      kind = "error"; display = Some "failed to read policy file {path}: {source}";
      transparent = false; fmt_args = [];
      owner_kind = "variant";
      owner = "ReadPolicyFile {" }
  let error_policy_metadata () : thiserror_attr =
    { source = "execpolicy/src/amend.rs";
      header = "#[error(\"failed to read metadata for policy file {path}: {source}\")]";
      kind = "error"; display = Some "failed to read metadata for policy file {path}: {source}";
      transparent = false; fmt_args = [];
      owner_kind = "variant";
      owner = "PolicyMetadata {" }
  let all = [
    error_empty_prefix ();
    error_invalid_network_rule ();
    error_missing_parent ();
    error_create_policy_dir ();
    error_serialize_prefix ();
    error_serialize_network_rule ();
    error_open_policy_file ();
    error_write_policy_file ();
    error_lock_policy_file ();
    error_seek_policy_file ();
    error_read_policy_file ();
    error_policy_metadata ();
  ]
end

module ExecpolicySrcError = struct
  let error_starlark () : thiserror_attr =
    { source = "execpolicy/src/error.rs";
      header = "#[error(\"starlark error: {0}\")]";
      kind = "error"; display = Some "starlark error: {0}";
      transparent = false; fmt_args = [];
      owner_kind = "variant";
      owner = "Starlark(starlark::Error)," }
  let error_rule () : thiserror_attr =
    { source = "execpolicy/src/error.rs";
      header = "#[error(transparent)]";
      kind = "error"; display = None;
      transparent = true; fmt_args = [];
      owner_kind = "variant";
      owner = "Rule(#[from] RuleError)," }
  let from_rule () : thiserror_attr =
    { source = "execpolicy/src/error.rs";
      header = "#[from]";
      kind = "from"; display = None;
      transparent = false; fmt_args = [];
      owner_kind = "field";
      owner = "Rule(#[from] RuleError)," }
  let all = [
    error_starlark ();
    error_rule ();
    from_rule ();
  ]
end

module GitUtilsSrcErrors = struct
  let error_git_command () : thiserror_attr =
    { source = "git-utils/src/errors.rs";
      header = "#[error(\"git command `{command}` failed with status {status}: {stderr}\")]";
      kind = "error"; display = Some "git command `{command}` failed with status {status}: {stderr}";
      transparent = false; fmt_args = [];
      owner_kind = "variant";
      owner = "GitCommand {" }
  let error_git_output_utf8 () : thiserror_attr =
    { source = "git-utils/src/errors.rs";
      header = "#[error(\"git command `{command}` produced non-UTF-8 output\")]";
      kind = "error"; display = Some "git command `{command}` produced non-UTF-8 output";
      transparent = false; fmt_args = [];
      owner_kind = "variant";
      owner = "GitOutputUtf8 {" }
  let source_source () : thiserror_attr =
    { source = "git-utils/src/errors.rs";
      header = "#[source]";
      kind = "source"; display = None;
      transparent = false; fmt_args = [];
      owner_kind = "field";
      owner = "source: FromUtf8Error," }
  let error_not_a_git_repository () : thiserror_attr =
    { source = "git-utils/src/errors.rs";
      header = "#[error(\"{path:?} is not a git repository\")]";
      kind = "error"; display = Some "{path:?} is not a git repository";
      transparent = false; fmt_args = [];
      owner_kind = "variant";
      owner = "NotAGitRepository { path: PathBuf }," }
  let error_non_relative_path () : thiserror_attr =
    { source = "git-utils/src/errors.rs";
      header = "#[error(\"path {path:?} must be relative to the repository root\")]";
      kind = "error"; display = Some "path {path:?} must be relative to the repository root";
      transparent = false; fmt_args = [];
      owner_kind = "variant";
      owner = "NonRelativePath { path: PathBuf }," }
  let error_path_escapes_repository () : thiserror_attr =
    { source = "git-utils/src/errors.rs";
      header = "#[error(\"path {path:?} escapes the repository root\")]";
      kind = "error"; display = Some "path {path:?} escapes the repository root";
      transparent = false; fmt_args = [];
      owner_kind = "variant";
      owner = "PathEscapesRepository { path: PathBuf }," }
  let error_path_prefix () : thiserror_attr =
    { source = "git-utils/src/errors.rs";
      header = "#[error(\"failed to process path inside worktree\")]";
      kind = "error"; display = Some "failed to process path inside worktree";
      transparent = false; fmt_args = [];
      owner_kind = "variant";
      owner = "PathPrefix(#[from] std::path::StripPrefixError)," }
  let from_path_prefix () : thiserror_attr =
    { source = "git-utils/src/errors.rs";
      header = "#[from]";
      kind = "from"; display = None;
      transparent = false; fmt_args = [];
      owner_kind = "field";
      owner = "PathPrefix(#[from] std::path::StripPrefixError)," }
  let error_walkdir () : thiserror_attr =
    { source = "git-utils/src/errors.rs";
      header = "#[error(transparent)]";
      kind = "error"; display = None;
      transparent = true; fmt_args = [];
      owner_kind = "variant";
      owner = "Walkdir(#[from] WalkdirError)," }
  let from_walkdir () : thiserror_attr =
    { source = "git-utils/src/errors.rs";
      header = "#[from]";
      kind = "from"; display = None;
      transparent = false; fmt_args = [];
      owner_kind = "field";
      owner = "Walkdir(#[from] WalkdirError)," }
  let error_io () : thiserror_attr =
    { source = "git-utils/src/errors.rs";
      header = "#[error(transparent)]";
      kind = "error"; display = None;
      transparent = true; fmt_args = [];
      owner_kind = "variant";
      owner = "Io(#[from] std::io::Error)," }
  let from_io () : thiserror_attr =
    { source = "git-utils/src/errors.rs";
      header = "#[from]";
      kind = "from"; display = None;
      transparent = false; fmt_args = [];
      owner_kind = "field";
      owner = "Io(#[from] std::io::Error)," }
  let all = [
    error_git_command ();
    error_git_output_utf8 ();
    source_source ();
    error_not_a_git_repository ();
    error_non_relative_path ();
    error_path_escapes_repository ();
    error_path_prefix ();
    from_path_prefix ();
    error_walkdir ();
    from_walkdir ();
    error_io ();
    from_io ();
  ]
end

let all_attrs =
  ToolsSrcFunctionCallError.all @ ToolsSrcIndirectNamespacePrefixes.all @ ApplyPatchSrcLib.all @ ApplyPatchSrcParser.all @ ExecpolicySrcAmend.all @ ExecpolicySrcError.all @ GitUtilsSrcErrors.all
