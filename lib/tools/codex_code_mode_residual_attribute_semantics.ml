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
   bodies the code-mode x4 share (21 occurrences,
   10 files; cfg_attr 9, arg 4, default 4, serde_as 2, tokio::main 1, ignore 1; owners struct 6, field 5, variant 4, enum 4, fn 2)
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

let bodied_occurrences = 21

module CodeModeHostSrcMain = struct
  let arg_codex_ui_plugin_process () : residual_attr =
    { source = "code-mode-host/src/main.rs";
      header = "#[arg( long, hide = true, conflicts_with_all = [\"listen\", \"otel_trace_listen\", \"otel_trace_exporter\"] )]";
      path = "arg"; args = "long, hide = true, conflicts_with_all = [\"listen\", \"otel_trace_listen\", \"otel_trace_exporter\"]";
      keys = ["long"; "hide"; "conflicts_with_all"];
      condition = None;
      applied = None;
      value = None;
      owner_kind = "field";
      owner = "codex_ui_plugin_process: bool," }
  let arg_listen () : residual_attr =
    { source = "code-mode-host/src/main.rs";
      header = "#[arg( long, value_name = \"URL\", default_value = codex_code_mode_host::DEFAULT_LISTEN_URL )]";
      path = "arg"; args = "long, value_name = \"URL\", default_value = codex_code_mode_host::DEFAULT_LISTEN_URL";
      keys = ["long"; "value_name"; "default_value"];
      condition = None;
      applied = None;
      value = None;
      owner_kind = "field";
      owner = "listen: String," }
  let arg_otel_trace_listen () : residual_attr =
    { source = "code-mode-host/src/main.rs";
      header = "#[arg(long, value_name = \"URL\")]";
      path = "arg"; args = "long, value_name = \"URL\"";
      keys = ["long"; "value_name"];
      condition = None;
      applied = None;
      value = None;
      owner_kind = "field";
      owner = "otel_trace_listen: Option<String>," }
  let arg_otel_trace_exporter () : residual_attr =
    { source = "code-mode-host/src/main.rs";
      header = "#[arg(long, value_name = \"URL\", conflicts_with = \"otel_trace_listen\")]";
      path = "arg"; args = "long, value_name = \"URL\", conflicts_with = \"otel_trace_listen\"";
      keys = ["long"; "value_name"; "conflicts_with"];
      condition = None;
      applied = None;
      value = None;
      owner_kind = "field";
      owner = "otel_trace_exporter: Option<String>," }
  let tokio_main_run () : residual_attr =
    { source = "code-mode-host/src/main.rs";
      header = "#[tokio::main(flavor = \"current_thread\")]";
      path = "tokio::main"; args = "flavor = \"current_thread\"";
      keys = ["flavor"];
      condition = None;
      applied = None;
      value = Some "current_thread";
      owner_kind = "fn";
      owner = "async fn run(cli: Cli) -> anyhow::Result<()> {" }
  let all = [
    arg_codex_ui_plugin_process ();
    arg_listen ();
    arg_otel_trace_listen ();
    arg_otel_trace_exporter ();
    tokio_main_run ();
  ]
end

module CodeModeHostTestsCapacity = struct
  let ignore_grpc_full_host_capacity () : residual_attr =
    { source = "code-mode-host/tests/capacity.rs";
      header = "#[ignore = \"requires resources for 2,048 live V8 isolates and OS threads\"]";
      path = "ignore"; args = "= \"requires resources for 2,048 live V8 isolates and OS threads\"";
      keys = [];
      condition = None;
      applied = None;
      value = Some "requires resources for 2,048 live V8 isolates and OS threads";
      owner_kind = "fn";
      owner = "async fn grpc_full_host_capacity() {" }
  let all = [
    ignore_grpc_full_host_capacity ();
  ]
end

module CodeModeProtocolSrcCatalog = struct
  let default_legacy () : residual_attr =
    { source = "code-mode-protocol/src/catalog.rs";
      header = "#[default]";
      path = "default"; args = "";
      keys = [];
      condition = None;
      applied = None;
      value = None;
      owner_kind = "variant";
      owner = "Legacy," }
  let all = [
    default_legacy ();
  ]
end

module CodeModeProtocolSrcJsonSchemaTypes = struct
  let default_legacy () : residual_attr =
    { source = "code-mode-protocol/src/json_schema_types.rs";
      header = "#[default]";
      path = "default"; args = "";
      keys = [];
      condition = None;
      applied = None;
      value = None;
      owner_kind = "variant";
      owner = "Legacy," }
  let all = [
    default_legacy ();
  ]
end

module CodeModeProtocolSrcSession = struct
  let default_client () : residual_attr =
    { source = "code-mode-protocol/src/session.rs";
      header = "#[default]";
      path = "default"; args = "";
      keys = [];
      condition = None;
      applied = None;
      value = None;
      owner_kind = "variant";
      owner = "Client," }
  let all = [
    default_client ();
  ]
end

module CodeModeRuntimeSrcV8Init = struct
  let default_enabled () : residual_attr =
    { source = "code-mode-runtime/src/v8_init.rs";
      header = "#[default]";
      path = "default"; args = "";
      keys = [];
      condition = None;
      applied = None;
      value = None;
      owner_kind = "variant";
      owner = "Enabled," }
  let all = [
    default_enabled ();
  ]
end

module CodeModeRuntimeSrcOutputMod = struct
  let cfg_attr_output_collector () : residual_attr =
    { source = "code-mode-runtime/src/output/mod.rs";
      header = "#[cfg_attr(test, derive(PartialEq))]";
      path = "cfg_attr"; args = "test, derive(PartialEq)";
      keys = ["PartialEq"];
      condition = Some "test";
      applied = Some "derive(PartialEq)";
      value = None;
      owner_kind = "enum";
      owner = "pub(crate) enum OutputCollector {" }
  let all = [
    cfg_attr_output_collector ();
  ]
end

module CodeModeRuntimeSrcOutputOutputCollection = struct
  let cfg_attr_retained_item () : residual_attr =
    { source = "code-mode-runtime/src/output/output_collection.rs";
      header = "#[cfg_attr(test, derive(PartialEq))]";
      path = "cfg_attr"; args = "test, derive(PartialEq)";
      keys = ["PartialEq"];
      condition = Some "test";
      applied = Some "derive(PartialEq)";
      value = None;
      owner_kind = "enum";
      owner = "enum RetainedItem {" }
  let cfg_attr_partial_text () : residual_attr =
    { source = "code-mode-runtime/src/output/output_collection.rs";
      header = "#[cfg_attr(test, derive(PartialEq))]";
      path = "cfg_attr"; args = "test, derive(PartialEq)";
      keys = ["PartialEq"];
      condition = Some "test";
      applied = Some "derive(PartialEq)";
      value = None;
      owner_kind = "struct";
      owner = "struct PartialText {" }
  let cfg_attr_open_output () : residual_attr =
    { source = "code-mode-runtime/src/output/output_collection.rs";
      header = "#[cfg_attr(test, derive(PartialEq))]";
      path = "cfg_attr"; args = "test, derive(PartialEq)";
      keys = ["PartialEq"];
      condition = Some "test";
      applied = Some "derive(PartialEq)";
      value = None;
      owner_kind = "struct";
      owner = "struct OpenOutput {" }
  let cfg_attr_bounded_output () : residual_attr =
    { source = "code-mode-runtime/src/output/output_collection.rs";
      header = "#[cfg_attr(test, derive(PartialEq))]";
      path = "cfg_attr"; args = "test, derive(PartialEq)";
      keys = ["PartialEq"];
      condition = Some "test";
      applied = Some "derive(PartialEq)";
      value = None;
      owner_kind = "struct";
      owner = "pub(crate) struct BoundedOutput {" }
  let cfg_attr_media_bytes () : residual_attr =
    { source = "code-mode-runtime/src/output/output_collection.rs";
      header = "#[cfg_attr(test, derive(PartialEq))]";
      path = "cfg_attr"; args = "test, derive(PartialEq)";
      keys = ["PartialEq"];
      condition = Some "test";
      applied = Some "derive(PartialEq)";
      value = None;
      owner_kind = "struct";
      owner = "struct MediaBytes {" }
  let cfg_attr_retention () : residual_attr =
    { source = "code-mode-runtime/src/output/output_collection.rs";
      header = "#[cfg_attr(test, derive(PartialEq))]";
      path = "cfg_attr"; args = "test, derive(PartialEq)";
      keys = ["PartialEq"];
      condition = Some "test";
      applied = Some "derive(PartialEq)";
      value = None;
      owner_kind = "enum";
      owner = "enum Retention {" }
  let cfg_attr_head_tail_output () : residual_attr =
    { source = "code-mode-runtime/src/output/output_collection.rs";
      header = "#[cfg_attr(test, derive(PartialEq))]";
      path = "cfg_attr"; args = "test, derive(PartialEq)";
      keys = ["PartialEq"];
      condition = Some "test";
      applied = Some "derive(PartialEq)";
      value = None;
      owner_kind = "struct";
      owner = "struct HeadTailOutput {" }
  let all = [
    cfg_attr_retained_item ();
    cfg_attr_partial_text ();
    cfg_attr_open_output ();
    cfg_attr_bounded_output ();
    cfg_attr_media_bytes ();
    cfg_attr_retention ();
    cfg_attr_head_tail_output ();
  ]
end

module CodeModeRuntimeSrcRuntimeMcpResult = struct
  let serde_as_object () : residual_attr =
    { source = "code-mode-runtime/src/runtime/mcp_result.rs";
      header = "#[serde_as]";
      path = "serde_as"; args = "";
      keys = [];
      condition = None;
      applied = None;
      value = None;
      owner_kind = "struct";
      owner = "struct Object<'a>(" }
  let serde_as_tuple_field () : residual_attr =
    { source = "code-mode-runtime/src/runtime/mcp_result.rs";
      header = "#[serde_as(as = \"Map<_, _>\")]";
      path = "serde_as"; args = "as = \"Map<_, _>\"";
      keys = ["as"];
      condition = None;
      applied = None;
      value = Some "Map<_, _>";
      owner_kind = "field";
      owner = "Vec<(String, &'a RawValue)>," }
  let all = [
    serde_as_object ();
    serde_as_tuple_field ();
  ]
end

module CodeModeRuntimeSrcSessionRuntimeTypes = struct
  let cfg_attr_cell_event () : residual_attr =
    { source = "code-mode-runtime/src/session_runtime/types.rs";
      header = "#[cfg_attr(test, derive(PartialEq))]";
      path = "cfg_attr"; args = "test, derive(PartialEq)";
      keys = ["PartialEq"];
      condition = Some "test";
      applied = Some "derive(PartialEq)";
      value = None;
      owner_kind = "enum";
      owner = "pub(crate) enum CellEvent {" }
  let all = [
    cfg_attr_cell_event ();
  ]
end

let all_attrs =
  CodeModeHostSrcMain.all
  @ CodeModeHostTestsCapacity.all
  @ CodeModeProtocolSrcCatalog.all
  @ CodeModeProtocolSrcJsonSchemaTypes.all
  @ CodeModeProtocolSrcSession.all
  @ CodeModeRuntimeSrcV8Init.all
  @ CodeModeRuntimeSrcOutputMod.all
  @ CodeModeRuntimeSrcOutputOutputCollection.all
  @ CodeModeRuntimeSrcRuntimeMcpResult.all
  @ CodeModeRuntimeSrcSessionRuntimeTypes.all
