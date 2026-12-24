(* Completeness deepening round 28 (2026-12-25, tools
   line): named/fn/non-fn/impl/module-declaration/
   re-export/derive/serde/cfg/allow/expect/thiserror/
   instrument layers are closed, so this round clears
   #[cfg_attr(...)] (5 non-derive, plus the 10 derive
   ones bodied in round 22 re-bodied here so the
   cfg_attr denominator closes at 15) and the next
   sibling-attribute layer -- every remaining residual
   attribute path in the masked census over the 18
   owning crates (upstream 52baeae; string/comment/
   char-literal masked; 4,837 attributes over 33 paths,
   the rest already bodied or the test-marker layer
   test/tokio::test/test_case closed in earlier
   rounds): default 21, ignore 10, arg 10,
   traced_test 6 + tracing_test::traced_test 1,
   serial 5, tokio::main 5, clap 4, must_use 3,
   track_caller 3, divan::bench 2, link 2, command 2,
   serde_as 2, should_panic 1, starlark_module 1,
   recursion_limit 1 (inner).  With cfg_attr 15 this
   round bodies 94 occurrences semantic 1:1, closing
   the attribute surface; private [use] imports
   (~10,960 rough grep) remain the largest later
   declaration layer and are not claimed.  This module
   bodies the remaining crates share (25 occurrences,
   12 files; arg 6, default 4, clap 4, track_caller 3, divan::bench 2, command 2, must_use 1, tokio::main 1, starlark_module 1, recursion_limit 1; owners field 10, fn 7, variant 4, struct 2, enum 1, inner 1)
   semantic 1:1: each attribute is a real binding
   returning its source, header verbatim (whitespace
   outside string literals collapsed), path, argument
   text verbatim (whitespace collapsed), ordered
   top-level argument keys, cfg_attr condition and
   applied attribute, the named string value where the
   attribute carries one (must_use/ignore message,
   link/command name, should_panic expected,
   serde_as conversion, tokio::main flavor,
   recursion_limit), owner kind and owner declaration
   line verbatim (whitespace collapsed; the inner
   attribute owns its file).  [category] classifies
   each path, [applies] evaluates cfg_attr conditions
   under a caller-supplied leaf predicate as rustc
   does, [runs_by_default]/[serial_group]/
   [recursion_limit] are the test/compiler decisions;
   host effects stay with the caller via [run]'s check
   callback.  ococ overlap: ococ has no cfg_attr or
   residual-attribute surface; registered only, no
   replacement. *)

type residual_attr = {
  source : string; header : string; path : string;
  args : string; keys : string list;
  condition : string option; applied : string option;
  value : string option; owner_kind : string; owner : string; }
let run ~check attr = check attr
let count_path path attrs =
  List.length (List.filter (fun a -> a.path = path) attrs)
let count_owner_kind kind attrs =
  List.length (List.filter (fun a -> a.owner_kind = kind) attrs)
let has_key key attr = List.mem key attr.keys
let count_with_key key attrs =
  List.length (List.filter (has_key key) attrs)
(* Semantic category of each residual attribute path:
   cfg_attr is conditional application of another
   attribute; default picks the derived-Default variant;
   must_use/track_caller are usage diagnostics;
   ignore/serial/traced_test/should_panic govern test
   execution; divan::bench registers a benchmark;
   tokio::main builds the async runtime entry point;
   link names the native library of an extern block;
   arg/clap/command are clap's CLI surface; serde_as
   selects serde_with conversions; starlark_module
   registers Starlark globals; recursion_limit raises
   the compiler recursion limit for its file. *)
let category attr =
  match attr.path with
  | "cfg_attr" -> "conditional"
  | "default" -> "derive-default"
  | "must_use" -> "usage"
  | "track_caller" -> "caller-location"
  | "ignore" | "serial" | "traced_test"
  | "tracing_test::traced_test" | "should_panic" -> "test"
  | "divan::bench" -> "bench"
  | "tokio::main" -> "runtime-entry"
  | "link" -> "ffi"
  | "arg" | "clap" | "command" -> "cli"
  | "serde_as" -> "serialization"
  | "starlark_module" -> "macro-registration"
  | "recursion_limit" -> "compiler-limit"
  | _ -> "other"
let count_category cat attrs =
  List.length (List.filter (fun a -> category a = cat) attrs)
let is_cfg_attr attr = attr.path = "cfg_attr"
let count_cfg_attr attrs =
  List.length (List.filter is_cfg_attr attrs)
(* The attribute cfg_attr applies when its condition
   holds, e.g. [allow(dead_code)] or [derive(PartialEq)];
   its path is the leading path of [applied]. *)
let applied_path attr =
  match attr.applied with
  | None -> None
  | Some applied ->
      let n = String.length applied in
      let rec go i =
        if i < n
           && (match applied.[i] with
               | 'a' .. 'z' | 'A' .. 'Z' | '0' .. '9' | '_' | ':'
                 -> true
               | _ -> false)
        then go (i + 1)
        else i
      in
      Some (String.sub applied 0 (go 0))
let count_applied_path path attrs =
  List.length
    (List.filter (fun a -> applied_path a = Some path) attrs)
(* cfg condition evaluation, upstream grammar: a leaf
   predicate ([test], [windows], [target_os = "linux"])
   or [all(...)] / [any(...)] / [not(...)] over nested
   conditions.  The caller supplies leaf truth, exactly
   as rustc supplies the target/test configuration. *)
type cfg_expr =
  | Leaf of string
  | All of cfg_expr list
  | Any of cfg_expr list
  | Not of cfg_expr
let parse_condition condition =
  let n = String.length condition in
  let pos = ref 0 in
  let skip () =
    while !pos < n && condition.[!pos] = ' ' do incr pos done
  in
  let ident () =
    skip ();
    let start = !pos in
    while !pos < n
          && (match condition.[!pos] with
              | 'a' .. 'z' | 'A' .. 'Z' | '0' .. '9' | '_' -> true
              | _ -> false)
    do incr pos done;
    String.sub condition start (!pos - start)
  in
  let expect c =
    skip ();
    if !pos < n && condition.[!pos] = c then incr pos
    else failwith ("cfg condition: expected " ^ String.make 1 c)
  in
  let rec expr () =
    let name = ident () in
    skip ();
    if !pos < n && condition.[!pos] = '(' then begin
      incr pos;
      let args = args () in
      expect ')';
      match name with
      | "all" -> All args
      | "any" -> Any args
      | "not" ->
        (match args with
         | [ single ] -> Not single
         | _ -> failwith "cfg condition: not takes one argument")
      | _ -> failwith ("cfg condition: unknown combinator " ^ name)
    end else if !pos < n && condition.[!pos] = '=' then begin
      incr pos; skip (); expect '"';
      let start = !pos in
      while !pos < n && condition.[!pos] <> '"' do incr pos done;
      let value = String.sub condition start (!pos - start) in
      expect '"';
      Leaf (name ^ " = \"" ^ value ^ "\"")
    end else Leaf name
  and args () =
    skip ();
    if !pos < n && condition.[!pos] = ')' then []
    else
      let first = expr () in
      skip ();
      if !pos < n && condition.[!pos] = ',' then begin
        incr pos; first :: args ()
      end else [ first ]
  in
  let parsed = expr () in
  skip ();
  if !pos <> n then failwith "cfg condition: trailing input";
  parsed
let rec eval_expr ~predicate = function
  | Leaf leaf -> predicate leaf
  | All args -> List.for_all (eval_expr ~predicate) args
  | Any args -> List.exists (eval_expr ~predicate) args
  | Not arg -> not (eval_expr ~predicate arg)
(* Whether the attribute is in effect under the caller's
   cfg configuration: unconditional attributes always
   apply; cfg_attr applies exactly when its condition
   holds, and then its [applied] attribute takes effect
   on the owner. *)
let applies ~predicate attr =
  match attr.condition with
  | None -> true
  | Some condition ->
      eval_expr ~predicate (parse_condition condition)
let is_test_attr attr = category attr = "test"
(* #[ignore] tests do not run unless explicitly
   requested (the child-process and capacity tests);
   every other residual attribute leaves its owner
   running by default. *)
let runs_by_default attr = attr.path <> "ignore"
let serial_group attr =
  if attr.path = "serial" then
    match attr.keys with group :: _ -> Some group | [] -> None
  else None
let is_default_variant attr = attr.path = "default"
let recursion_limit attr =
  if attr.path = "recursion_limit" then
    match attr.value with
    | Some v -> int_of_string_opt v
    | None -> None
  else None

let bodied_occurrences = 25

module ToolsBenchesToolCatalog = struct
  let divan_bench_prepare_connector_schema () : residual_attr =
    { source = "tools/benches/tool_catalog.rs";
      header = "#[divan::bench(args = SCHEMAS)]";
      path = "divan::bench"; args = "args = SCHEMAS";
      keys = ["args"];
      condition = None;
      applied = None;
      value = None;
      owner_kind = "fn";
      owner = "fn prepare_connector_schema(bencher: Bencher, name: &str) {" }
  let divan_bench_encode_responses_lite_catalog () : residual_attr =
    { source = "tools/benches/tool_catalog.rs";
      header = "#[divan::bench(args = [1, 64])]";
      path = "divan::bench"; args = "args = [1, 64]";
      keys = ["args"];
      condition = None;
      applied = None;
      value = None;
      owner_kind = "fn";
      owner = "fn encode_responses_lite_catalog(bencher: Bencher, count: usize) {" }
  let all = [
    divan_bench_prepare_connector_schema ();
    divan_bench_encode_responses_lite_catalog ();
  ]
end

module ApplyPatchSrcInvocation = struct
  let track_caller_assert_match_args () : residual_attr =
    { source = "apply-patch/src/invocation.rs";
      header = "#[track_caller]";
      path = "track_caller"; args = "";
      keys = [];
      condition = None;
      applied = None;
      value = None;
      owner_kind = "fn";
      owner = "fn assert_match_args(args: Vec<String>, expected_workdir: Option<&str>) {" }
  let track_caller_assert_match_args_with_cwd () : residual_attr =
    { source = "apply-patch/src/invocation.rs";
      header = "#[track_caller]";
      path = "track_caller"; args = "";
      keys = [];
      condition = None;
      applied = None;
      value = None;
      owner_kind = "fn";
      owner = "fn assert_match_args_with_cwd(" }
  let track_caller_assert_match () : residual_attr =
    { source = "apply-patch/src/invocation.rs";
      header = "#[track_caller]";
      path = "track_caller"; args = "";
      keys = [];
      condition = None;
      applied = None;
      value = None;
      owner_kind = "fn";
      owner = "fn assert_match(script: &str, expected_workdir: Option<&str>) {" }
  let all = [
    track_caller_assert_match_args ();
    track_caller_assert_match_args_with_cwd ();
    track_caller_assert_match ();
  ]
end

module ApplyPatchSrcStreamingParser = struct
  let default_not_started () : residual_attr =
    { source = "apply-patch/src/streaming_parser.rs";
      header = "#[default]";
      path = "default"; args = "";
      keys = [];
      condition = None;
      applied = None;
      value = None;
      owner_kind = "variant";
      owner = "NotStarted," }
  let all = [
    default_not_started ();
  ]
end

module FileSystemSrcLib = struct
  let default_disabled () : residual_attr =
    { source = "file-system/src/lib.rs";
      header = "#[default]";
      path = "default"; args = "";
      keys = [];
      condition = None;
      applied = None;
      value = None;
      owner_kind = "variant";
      owner = "Disabled," }
  let all = [
    default_disabled ();
  ]
end

module FileSystemSrcLocalLogs = struct
  let must_use_local_logs_dir () : residual_attr =
    { source = "file-system/src/local_logs.rs";
      header = "#[must_use = \"keep the guard until all log connections close\"]";
      path = "must_use"; args = "= \"keep the guard until all log connections close\"";
      keys = [];
      condition = None;
      applied = None;
      value = Some "keep the guard until all log connections close";
      owner_kind = "struct";
      owner = "pub struct LocalLogsDir {" }
  let all = [
    must_use_local_logs_dir ();
  ]
end

module FileSearchSrcCli = struct
  let command_cli () : residual_attr =
    { source = "file-search/src/cli.rs";
      header = "#[command(version)]";
      path = "command"; args = "version";
      keys = ["version"];
      condition = None;
      applied = None;
      value = None;
      owner_kind = "struct";
      owner = "pub struct Cli {" }
  let clap_json () : residual_attr =
    { source = "file-search/src/cli.rs";
      header = "#[clap(long, default_value = \"false\")]";
      path = "clap"; args = "long, default_value = \"false\"";
      keys = ["long"; "default_value"];
      condition = None;
      applied = None;
      value = None;
      owner_kind = "field";
      owner = "pub json: bool," }
  let clap_limit () : residual_attr =
    { source = "file-search/src/cli.rs";
      header = "#[clap(long, short = 'l', default_value = \"64\")]";
      path = "clap"; args = "long, short = 'l', default_value = \"64\"";
      keys = ["long"; "short"; "default_value"];
      condition = None;
      applied = None;
      value = None;
      owner_kind = "field";
      owner = "pub limit: NonZero<usize>," }
  let clap_cwd () : residual_attr =
    { source = "file-search/src/cli.rs";
      header = "#[clap(long, short = 'C')]";
      path = "clap"; args = "long, short = 'C'";
      keys = ["long"; "short"];
      condition = None;
      applied = None;
      value = None;
      owner_kind = "field";
      owner = "pub cwd: Option<PathBuf>," }
  let arg_compute_indices () : residual_attr =
    { source = "file-search/src/cli.rs";
      header = "#[arg(long, default_value = \"false\")]";
      path = "arg"; args = "long, default_value = \"false\"";
      keys = ["long"; "default_value"];
      condition = None;
      applied = None;
      value = None;
      owner_kind = "field";
      owner = "pub compute_indices: bool," }
  let clap_threads () : residual_attr =
    { source = "file-search/src/cli.rs";
      header = "#[clap(long, default_value = \"2\")]";
      path = "clap"; args = "long, default_value = \"2\"";
      keys = ["long"; "default_value"];
      condition = None;
      applied = None;
      value = None;
      owner_kind = "field";
      owner = "pub threads: NonZero<usize>," }
  let arg_exclude () : residual_attr =
    { source = "file-search/src/cli.rs";
      header = "#[arg(short, long, action = ArgAction::Append)]";
      path = "arg"; args = "short, long, action = ArgAction::Append";
      keys = ["short"; "long"; "action"];
      condition = None;
      applied = None;
      value = None;
      owner_kind = "field";
      owner = "pub exclude: Vec<String>," }
  let all = [
    command_cli ();
    clap_json ();
    clap_limit ();
    clap_cwd ();
    arg_compute_indices ();
    clap_threads ();
    arg_exclude ();
  ]
end

module FileSearchSrcMain = struct
  let tokio_main_main () : residual_attr =
    { source = "file-search/src/main.rs";
      header = "#[tokio::main]";
      path = "tokio::main"; args = "";
      keys = [];
      condition = None;
      applied = None;
      value = None;
      owner_kind = "fn";
      owner = "async fn main() -> anyhow::Result<()> {" }
  let all = [
    tokio_main_main ();
  ]
end

module ExecServerProtocolSrcProtocol = struct
  let default_read () : residual_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[default]";
      path = "default"; args = "";
      keys = [];
      condition = None;
      applied = None;
      value = None;
      owner_kind = "variant";
      owner = "Read," }
  let default_follow () : residual_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[default]";
      path = "default"; args = "";
      keys = [];
      condition = None;
      applied = None;
      value = None;
      owner_kind = "variant";
      owner = "Follow," }
  let all = [
    default_read ();
    default_follow ();
  ]
end

module ExecpolicySrcExecpolicycheck = struct
  let arg_rules () : residual_attr =
    { source = "execpolicy/src/execpolicycheck.rs";
      header = "#[arg(short = 'r', long = \"rules\", value_name = \"PATH\", required = true)]";
      path = "arg"; args = "short = 'r', long = \"rules\", value_name = \"PATH\", required = true";
      keys = ["short"; "long"; "value_name"; "required"];
      condition = None;
      applied = None;
      value = None;
      owner_kind = "field";
      owner = "pub rules: Vec<PathBuf>," }
  let arg_pretty () : residual_attr =
    { source = "execpolicy/src/execpolicycheck.rs";
      header = "#[arg(long)]";
      path = "arg"; args = "long";
      keys = ["long"];
      condition = None;
      applied = None;
      value = None;
      owner_kind = "field";
      owner = "pub pretty: bool," }
  let arg_resolve_host_executables () : residual_attr =
    { source = "execpolicy/src/execpolicycheck.rs";
      header = "#[arg(long)]";
      path = "arg"; args = "long";
      keys = ["long"];
      condition = None;
      applied = None;
      value = None;
      owner_kind = "field";
      owner = "pub resolve_host_executables: bool," }
  let arg_command () : residual_attr =
    { source = "execpolicy/src/execpolicycheck.rs";
      header = "#[arg( value_name = \"COMMAND\", required = true, trailing_var_arg = true, allow_hyphen_values = true )]";
      path = "arg"; args = "value_name = \"COMMAND\", required = true, trailing_var_arg = true, allow_hyphen_values = true";
      keys = ["value_name"; "required"; "trailing_var_arg"; "allow_hyphen_values"];
      condition = None;
      applied = None;
      value = None;
      owner_kind = "field";
      owner = "pub command: Vec<String>," }
  let all = [
    arg_rules ();
    arg_pretty ();
    arg_resolve_host_executables ();
    arg_command ();
  ]
end

module ExecpolicySrcMain = struct
  let command_cli () : residual_attr =
    { source = "execpolicy/src/main.rs";
      header = "#[command(name = \"codex-execpolicy\")]";
      path = "command"; args = "name = \"codex-execpolicy\"";
      keys = ["name"];
      condition = None;
      applied = None;
      value = Some "codex-execpolicy";
      owner_kind = "enum";
      owner = "enum Cli {" }
  let all = [
    command_cli ();
  ]
end

module ExecpolicySrcParser = struct
  let starlark_module_policy_builtins () : residual_attr =
    { source = "execpolicy/src/parser.rs";
      header = "#[starlark_module]";
      path = "starlark_module"; args = "";
      keys = [];
      condition = None;
      applied = None;
      value = None;
      owner_kind = "fn";
      owner = "fn policy_builtins(builder: &mut GlobalsBuilder) {" }
  let all = [
    starlark_module_policy_builtins ();
  ]
end

module ExtGoalTestsGoalExtensionBackend = struct
  let recursion_limit_file () : residual_attr =
    { source = "ext/goal/tests/goal_extension_backend.rs";
      header = "#![recursion_limit = \"256\"]";
      path = "recursion_limit"; args = "= \"256\"";
      keys = [];
      condition = None;
      applied = None;
      value = Some "256";
      owner_kind = "inner";
      owner = "ext/goal/tests/goal_extension_backend.rs" }
  let all = [
    recursion_limit_file ();
  ]
end

let all_attrs =
  ToolsBenchesToolCatalog.all
  @ ApplyPatchSrcInvocation.all
  @ ApplyPatchSrcStreamingParser.all
  @ FileSystemSrcLib.all
  @ FileSystemSrcLocalLogs.all
  @ FileSearchSrcCli.all
  @ FileSearchSrcMain.all
  @ ExecServerProtocolSrcProtocol.all
  @ ExecpolicySrcExecpolicycheck.all
  @ ExecpolicySrcMain.all
  @ ExecpolicySrcParser.all
  @ ExtGoalTestsGoalExtensionBackend.all
