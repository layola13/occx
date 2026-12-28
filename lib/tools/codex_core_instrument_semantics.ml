(* Completeness deepening round 27 (2026-12-25, tools line):
   named/fn/non-fn/impl/module-declaration/re-export/derive/serde/cfg/allow/expect
   layers are closed, so this round opens the next two
   sibling-attribute layers -- every thiserror
   #[error]/#[from]/#[source] and every tracing
   #[instrument]. Masked census over the 18 owning crates
   (upstream 52baeae; string/comment/char-literal masked)
   finds 58 instrument attributes (#[instrument] 36,
   #[tracing::instrument] 22; 24 source files; all fn owners,
   all skip_all; levels trace 33, info 13 explicit + 11
   default, debug 1; 26 named, 4 err, 27 with fields / 73
   field slots, 2 explicit parent) and 97 thiserror
   attributes (#[error] 77, #[from] 12, #[source] 8). This
   round bodies both layers semantic 1:1 (155 total). This
   module bodies the core/tools + core/unified_exec share (31
   occurrences, 9 files; instrument 23, tracing::instrument
   8; levels trace 23, info 8; 9 named, 3 err, 12 with fields
   (43 field slots), 0 explicit parent) semantic 1:1: each
   attribute is a real binding returning its source, header
   verbatim (whitespace collapsed), path, optional span
   name/level/parent, skip_all/skip, ordered field names,
   err/ret flags, owner kind and owner declaration line
   verbatim (whitespace collapsed).
   [effective_level]/[span_name] apply the tracing defaults
   (INFO, fn name); host effects stay with the caller via
   [run]'s check callback. ococ overlap: ococ has no
   tracing-instrument surface; registered only, no
   replacement. cfg_attr attributes and private [use] imports
   are later layers, not claimed. *)

type instrument_attr = {
  source : string; header : string; path : string;
  name : string option; level : string option;
  skip_all : bool; skip : string list;
  fields : string list; err : bool; ret : bool;
  parent : string option; owner_kind : string; owner : string; }
let bodied_occurrences = 31
let run ~check attr = check attr
let count_path path attrs =
  List.length (List.filter (fun a -> a.path = path) attrs)
(* tracing::instrument defaults: level INFO, span name is
   the fn name, parent is the current span; [err] records
   an Err return as an ERROR event, [ret] records Ok. *)
let effective_level attr =
  match attr.level with Some l -> l | None -> "info"
let count_level level attrs =
  List.length
    (List.filter (fun a -> effective_level a = level) attrs)
let span_name ~fn_name attr =
  match attr.name with Some n -> n | None -> fn_name
let is_named attr = attr.name <> None
let count_named attrs = List.length (List.filter is_named attrs)
let records_err attr = attr.err
let count_err attrs = List.length (List.filter records_err attrs)
let has_fields attr = attr.fields <> []
let count_with_fields attrs =
  List.length (List.filter has_fields attrs)
let total_fields_of attrs =
  List.fold_left (fun acc a -> acc + List.length a.fields) 0 attrs
let skips_all_args attr = attr.skip_all
let count_skip_all attrs =
  List.length (List.filter skips_all_args attrs)
let has_explicit_parent attr = attr.parent <> None


module CoreSrcToolsParallel = struct
  let instrument_handle_tool_call () : instrument_attr =
    { source = "core/src/tools/parallel.rs";
      header = "#[instrument(level = \"trace\", skip_all)]";
      path = "instrument"; name = None;
      level = Some "trace"; skip_all = true;
      skip = []; fields = [];
      err = false; ret = false;
      parent = None; owner_kind = "fn";
      owner = "pub(crate) fn handle_tool_call(" }
  let instrument_handle_tool_call_with_source () : instrument_attr =
    { source = "core/src/tools/parallel.rs";
      header = "#[instrument(level = \"trace\", skip_all)]";
      path = "instrument"; name = None;
      level = Some "trace"; skip_all = true;
      skip = []; fields = [];
      err = false; ret = false;
      parent = None; owner_kind = "fn";
      owner = "pub(crate) fn handle_tool_call_with_source(" }
  let all = [
    instrument_handle_tool_call ();
    instrument_handle_tool_call_with_source ();
  ]
end

module CoreSrcToolsRouter = struct
  let instrument_build_tool_call () : instrument_attr =
    { source = "core/src/tools/router.rs";
      header = "#[instrument(level = \"trace\", skip_all, err)]";
      path = "instrument"; name = None;
      level = Some "trace"; skip_all = true;
      skip = []; fields = [];
      err = true; ret = false;
      parent = None; owner_kind = "fn";
      owner = "pub fn build_tool_call(" }
  let instrument_dispatch_tool_call_with_code_mode_result () : instrument_attr =
    { source = "core/src/tools/router.rs";
      header = "#[instrument(level = \"trace\", skip_all, err)]";
      path = "instrument"; name = None;
      level = Some "trace"; skip_all = true;
      skip = []; fields = [];
      err = true; ret = false;
      parent = None; owner_kind = "fn";
      owner = "pub async fn dispatch_tool_call_with_code_mode_result(" }
  let instrument_dispatch_tool_call_with_state () : instrument_attr =
    { source = "core/src/tools/router.rs";
      header = "#[instrument(level = \"trace\", skip_all, err)]";
      path = "instrument"; name = None;
      level = Some "trace"; skip_all = true;
      skip = []; fields = [];
      err = true; ret = false;
      parent = None; owner_kind = "fn";
      owner = "pub(crate) async fn dispatch_tool_call_with_state(" }
  let all = [
    instrument_build_tool_call ();
    instrument_dispatch_tool_call_with_code_mode_result ();
    instrument_dispatch_tool_call_with_state ();
  ]
end

module CoreSrcToolsSpecPlan = struct
  let instrument_build_tool_router () : instrument_attr =
    { source = "core/src/tools/spec_plan.rs";
      header = "#[instrument(level = \"trace\", skip_all)]";
      path = "instrument"; name = None;
      level = Some "trace"; skip_all = true;
      skip = []; fields = [];
      err = false; ret = false;
      parent = None; owner_kind = "fn";
      owner = "pub(crate) fn build_tool_router(" }
  let instrument_build_core_tool_registry () : instrument_attr =
    { source = "core/src/tools/spec_plan.rs";
      header = "#[instrument(level = \"trace\", skip_all)]";
      path = "instrument"; name = None;
      level = Some "trace"; skip_all = true;
      skip = []; fields = [];
      err = false; ret = false;
      parent = None; owner_kind = "fn";
      owner = "pub(crate) fn build_core_tool_registry(" }
  let instrument_append_source_tools () : instrument_attr =
    { source = "core/src/tools/spec_plan.rs";
      header = "#[instrument(level = \"trace\", skip_all)]";
      path = "instrument"; name = None;
      level = Some "trace"; skip_all = true;
      skip = []; fields = [];
      err = false; ret = false;
      parent = None; owner_kind = "fn";
      owner = "pub(crate) fn append_source_tools(" }
  let instrument_extension_tool_executors () : instrument_attr =
    { source = "core/src/tools/spec_plan.rs";
      header = "#[instrument(level = \"trace\", skip_all)]";
      path = "instrument"; name = None;
      level = Some "trace"; skip_all = true;
      skip = []; fields = [];
      err = false; ret = false;
      parent = None; owner_kind = "fn";
      owner = "pub(crate) fn extension_tool_executors<'a>(" }
  let instrument_finalize_tool_router () : instrument_attr =
    { source = "core/src/tools/spec_plan.rs";
      header = "#[instrument(level = \"trace\", skip_all)]";
      path = "instrument"; name = None;
      level = Some "trace"; skip_all = true;
      skip = []; fields = [];
      err = false; ret = false;
      parent = None; owner_kind = "fn";
      owner = "pub(crate) fn finalize_tool_router(" }
  let instrument_build_model_visible_specs () : instrument_attr =
    { source = "core/src/tools/spec_plan.rs";
      header = "#[instrument(level = \"trace\", skip_all)]";
      path = "instrument"; name = None;
      level = Some "trace"; skip_all = true;
      skip = []; fields = [];
      err = false; ret = false;
      parent = None; owner_kind = "fn";
      owner = "fn build_model_visible_specs(" }
  let instrument_hosted_model_tool_specs () : instrument_attr =
    { source = "core/src/tools/spec_plan.rs";
      header = "#[instrument(level = \"trace\", skip_all)]";
      path = "instrument"; name = None;
      level = Some "trace"; skip_all = true;
      skip = []; fields = [];
      err = false; ret = false;
      parent = None; owner_kind = "fn";
      owner = "fn hosted_model_tool_specs(" }
  let instrument_merge_into_namespaces () : instrument_attr =
    { source = "core/src/tools/spec_plan.rs";
      header = "#[instrument(level = \"trace\", skip_all, fields(tool_spec_count = specs.len()))]";
      path = "instrument"; name = None;
      level = Some "trace"; skip_all = true;
      skip = []; fields = ["tool_spec_count"];
      err = false; ret = false;
      parent = None; owner_kind = "fn";
      owner = "fn merge_into_namespaces(specs: Vec<ToolSpec>, mcp_namespaces: &HashSet<&str>) -> Vec<ToolSpec> {" }
  let instrument_add_core_tool_sources () : instrument_attr =
    { source = "core/src/tools/spec_plan.rs";
      header = "#[instrument(level = \"trace\", skip_all)]";
      path = "instrument"; name = None;
      level = Some "trace"; skip_all = true;
      skip = []; fields = [];
      err = false; ret = false;
      parent = None; owner_kind = "fn";
      owner = "fn add_core_tool_sources(context: &CoreToolPlanContext<'_>, registry: &mut ToolRegistry) {" }
  let instrument_add_shell_tools () : instrument_attr =
    { source = "core/src/tools/spec_plan.rs";
      header = "#[instrument(level = \"trace\", skip_all)]";
      path = "instrument"; name = None;
      level = Some "trace"; skip_all = true;
      skip = []; fields = [];
      err = false; ret = false;
      parent = None; owner_kind = "fn";
      owner = "fn add_shell_tools(context: &CoreToolPlanContext<'_>, registry: &mut ToolRegistry) {" }
  let instrument_add_mcp_resource_tools () : instrument_attr =
    { source = "core/src/tools/spec_plan.rs";
      header = "#[instrument(level = \"trace\", skip_all)]";
      path = "instrument"; name = None;
      level = Some "trace"; skip_all = true;
      skip = []; fields = [];
      err = false; ret = false;
      parent = None; owner_kind = "fn";
      owner = "fn add_mcp_resource_tools(context: &CoreToolPlanContext<'_>, registry: &mut ToolRegistry) {" }
  let instrument_add_core_utility_tools () : instrument_attr =
    { source = "core/src/tools/spec_plan.rs";
      header = "#[instrument(level = \"trace\", skip_all)]";
      path = "instrument"; name = None;
      level = Some "trace"; skip_all = true;
      skip = []; fields = [];
      err = false; ret = false;
      parent = None; owner_kind = "fn";
      owner = "fn add_core_utility_tools(" }
  let instrument_add_collaboration_tools () : instrument_attr =
    { source = "core/src/tools/spec_plan.rs";
      header = "#[instrument(level = \"trace\", skip_all)]";
      path = "instrument"; name = None;
      level = Some "trace"; skip_all = true;
      skip = []; fields = [];
      err = false; ret = false;
      parent = None; owner_kind = "fn";
      owner = "fn add_collaboration_tools(context: &CoreToolPlanContext<'_>, registry: &mut ToolRegistry) {" }
  let instrument_append_dynamic_tool_runtimes () : instrument_attr =
    { source = "core/src/tools/spec_plan.rs";
      header = "#[instrument(level = \"trace\", skip_all, fields(dynamic_tool_count = dynamic_tools.len()))]";
      path = "instrument"; name = None;
      level = Some "trace"; skip_all = true;
      skip = []; fields = ["dynamic_tool_count"];
      err = false; ret = false;
      parent = None; owner_kind = "fn";
      owner = "fn append_dynamic_tool_runtimes(dynamic_tools: &[DynamicToolSpec], registry: &mut ToolRegistry) {" }
  let instrument_append_tool_search_executor () : instrument_attr =
    { source = "core/src/tools/spec_plan.rs";
      header = "#[instrument(level = \"trace\", skip_all)]";
      path = "instrument"; name = None;
      level = Some "trace"; skip_all = true;
      skip = []; fields = [];
      err = false; ret = false;
      parent = None; owner_kind = "fn";
      owner = "fn append_tool_search_executor(" }
  let all = [
    instrument_build_tool_router ();
    instrument_build_core_tool_registry ();
    instrument_append_source_tools ();
    instrument_extension_tool_executors ();
    instrument_finalize_tool_router ();
    instrument_build_model_visible_specs ();
    instrument_hosted_model_tool_specs ();
    instrument_merge_into_namespaces ();
    instrument_add_core_tool_sources ();
    instrument_add_shell_tools ();
    instrument_add_mcp_resource_tools ();
    instrument_add_core_utility_tools ();
    instrument_add_collaboration_tools ();
    instrument_append_dynamic_tool_runtimes ();
    instrument_append_tool_search_executor ();
  ]
end

module CoreSrcToolsCodeModeDelegate = struct
  let instrument_invoke_tool () : instrument_attr =
    { source = "core/src/tools/code_mode/delegate.rs";
      header = "#[tracing::instrument( name = \"code_mode.broker.invoke_tool\", level = \"info\", skip_all, fields( conversation.id = %self.broker.thread_id, cell.id = %invocation.cell_id, runtime_tool_call_id = invocation.runtime_tool_call_id.as_str(), tool_name = invocation.tool_name.name.as_str(), tool_namespace = invocation.tool_name.namespace.as_deref(), ) )]";
      path = "tracing::instrument"; name = Some "code_mode.broker.invoke_tool";
      level = Some "info"; skip_all = true;
      skip = []; fields = ["conversation.id"; "cell.id"; "runtime_tool_call_id"; "tool_name"; "tool_namespace"];
      err = false; ret = false;
      parent = None; owner_kind = "fn";
      owner = "fn invoke_tool<'a>(" }
  let all = [
    instrument_invoke_tool ();
  ]
end

module CoreSrcToolsCodeModeExecuteHandler = struct
  let instrument_handle_call () : instrument_attr =
    { source = "core/src/tools/code_mode/execute_handler.rs";
      header = "#[tracing::instrument( name = \"code_mode.handler.execute\", level = \"info\", skip_all, fields( conversation.id = %invocation.session.thread_id, turn_id = invocation.step_context.turn.sub_id.as_str(), call_id = trace_id(&invocation.call_id), cell.id = tracing::field::Empty, outcome = \"interrupted\", ) )]";
      path = "tracing::instrument"; name = Some "code_mode.handler.execute";
      level = Some "info"; skip_all = true;
      skip = []; fields = ["conversation.id"; "turn_id"; "call_id"; "cell.id"; "outcome"];
      err = false; ret = false;
      parent = None; owner_kind = "fn";
      owner = "async fn handle_call(" }
  let all = [
    instrument_handle_call ();
  ]
end

module CoreSrcToolsCodeModeWaitHandler = struct
  let instrument_handle_call () : instrument_attr =
    { source = "core/src/tools/code_mode/wait_handler.rs";
      header = "#[tracing::instrument( name = \"code_mode.handler.wait\", level = \"info\", skip_all, fields( conversation.id = %invocation.session.thread_id, turn_id = invocation.step_context.turn.sub_id.as_str(), call_id = trace_id(&invocation.call_id), cell.id = tracing::field::Empty, outcome = \"interrupted\", ) )]";
      path = "tracing::instrument"; name = Some "code_mode.handler.wait";
      level = Some "info"; skip_all = true;
      skip = []; fields = ["conversation.id"; "turn_id"; "call_id"; "cell.id"; "outcome"];
      err = false; ret = false;
      parent = None; owner_kind = "fn";
      owner = "async fn handle_call(" }
  let all = [
    instrument_handle_call ();
  ]
end

module CoreSrcToolsHandlersToolSearch = struct
  let instrument_get_or_build () : instrument_attr =
    { source = "core/src/tools/handlers/tool_search.rs";
      header = "#[instrument(level = \"trace\", skip_all)]";
      path = "instrument"; name = None;
      level = Some "trace"; skip_all = true;
      skip = []; fields = [];
      err = false; ret = false;
      parent = None; owner_kind = "fn";
      owner = "pub(crate) fn get_or_build(" }
  let instrument_new () : instrument_attr =
    { source = "core/src/tools/handlers/tool_search.rs";
      header = "#[instrument( level = \"trace\", skip_all, fields(search_info_count = search_infos.len()) )]";
      path = "instrument"; name = None;
      level = Some "trace"; skip_all = true;
      skip = []; fields = ["search_info_count"];
      err = false; ret = false;
      parent = None; owner_kind = "fn";
      owner = "pub(crate) fn new(" }
  let instrument_new_2 () : instrument_attr =
    { source = "core/src/tools/handlers/tool_search.rs";
      header = "#[instrument( name = \"tool_search.build_index\", level = \"trace\", skip_all, fields(search_info_count = search_infos.len()) )]";
      path = "instrument"; name = Some "tool_search.build_index";
      level = Some "trace"; skip_all = true;
      skip = []; fields = ["search_info_count"];
      err = false; ret = false;
      parent = None; owner_kind = "fn";
      owner = "fn new(search_infos: &[ToolSearchInfo]) -> Self {" }
  let all = [
    instrument_get_or_build ();
    instrument_new ();
    instrument_new_2 ();
  ]
end

module CoreSrcUnifiedExecOneshot = struct
  let instrument_exec_command_to_completion () : instrument_attr =
    { source = "core/src/unified_exec/oneshot.rs";
      header = "#[tracing::instrument( name = \"unified_exec.exec_command\", level = \"info\", skip_all, fields( conversation.id = %context.session.thread_id, turn_id = trace_id(&context.step_context.turn.sub_id), call_id = trace_id(&context.call_id), unified_exec_process_id = request.reservation.id, mode = \"oneshot\", outcome = tracing::field::Empty, ) )]";
      path = "tracing::instrument"; name = Some "unified_exec.exec_command";
      level = Some "info"; skip_all = true;
      skip = []; fields = ["conversation.id"; "turn_id"; "call_id"; "unified_exec_process_id"; "mode"; "outcome"];
      err = false; ret = false;
      parent = None; owner_kind = "fn";
      owner = "pub(crate) async fn exec_command_to_completion(" }
  let all = [
    instrument_exec_command_to_completion ();
  ]
end

module CoreSrcUnifiedExecProcessManager = struct
  let instrument_exec_command () : instrument_attr =
    { source = "core/src/unified_exec/process_manager.rs";
      header = "#[tracing::instrument( name = \"unified_exec.exec_command\", level = \"info\", skip_all, fields( conversation.id = %context.session.thread_id, turn_id = trace_id(&context.step_context.turn.sub_id), call_id = trace_id(&context.call_id), unified_exec_process_id = request.reservation.id, mode = \"resumable\", outcome = tracing::field::Empty, ) )]";
      path = "tracing::instrument"; name = Some "unified_exec.exec_command";
      level = Some "info"; skip_all = true;
      skip = []; fields = ["conversation.id"; "turn_id"; "call_id"; "unified_exec_process_id"; "mode"; "outcome"];
      err = false; ret = false;
      parent = None; owner_kind = "fn";
      owner = "pub(crate) async fn exec_command(" }
  let instrument_write_stdin () : instrument_attr =
    { source = "core/src/unified_exec/process_manager.rs";
      header = "#[tracing::instrument( name = \"unified_exec.write_stdin\", level = \"info\", skip_all, fields( conversation.id = %context.session.thread_id, turn_id = trace_id(&context.step_context.turn.sub_id), call_id = trace_id(&context.call_id), original_exec_call_id = tracing::field::Empty, unified_exec_process_id = request.terminal.process_id, interaction = if request.input.is_empty() { \"poll\" } else { \"write\" }, outcome = tracing::field::Empty, ) )]";
      path = "tracing::instrument"; name = Some "unified_exec.write_stdin";
      level = Some "info"; skip_all = true;
      skip = []; fields = ["conversation.id"; "turn_id"; "call_id"; "original_exec_call_id"; "unified_exec_process_id"; "interaction"; "outcome"];
      err = false; ret = false;
      parent = None; owner_kind = "fn";
      owner = "pub(crate) async fn write_stdin(" }
  let instrument_open_session_with_sandbox () : instrument_attr =
    { source = "core/src/unified_exec/process_manager.rs";
      header = "#[tracing::instrument( name = \"unified_exec.open_session\", level = \"info\", skip_all, fields(outcome = tracing::field::Empty) )]";
      path = "tracing::instrument"; name = Some "unified_exec.open_session";
      level = Some "info"; skip_all = true;
      skip = []; fields = ["outcome"];
      err = false; ret = false;
      parent = None; owner_kind = "fn";
      owner = "pub(super) async fn open_session_with_sandbox(" }
  let instrument_collect_output_until_deadline () : instrument_attr =
    { source = "core/src/unified_exec/process_manager.rs";
      header = "#[tracing::instrument( name = \"unified_exec.collect_output\", level = \"info\", skip_all, fields( outcome = tracing::field::Empty, stop_reason = tracing::field::Empty, exit_signaled = tracing::field::Empty, output_closed = tracing::field::Empty, ) )]";
      path = "tracing::instrument"; name = Some "unified_exec.collect_output";
      level = Some "info"; skip_all = true;
      skip = []; fields = ["outcome"; "stop_reason"; "exit_signaled"; "output_closed"];
      err = false; ret = false;
      parent = None; owner_kind = "fn";
      owner = "pub(super) async fn collect_output_until_deadline<const MAX_BYTES: usize>(" }
  let all = [
    instrument_exec_command ();
    instrument_write_stdin ();
    instrument_open_session_with_sandbox ();
    instrument_collect_output_until_deadline ();
  ]
end

let all_attrs =
  CoreSrcToolsParallel.all @ CoreSrcToolsRouter.all @ CoreSrcToolsSpecPlan.all @ CoreSrcToolsCodeModeDelegate.all @ CoreSrcToolsCodeModeExecuteHandler.all @ CoreSrcToolsCodeModeWaitHandler.all @ CoreSrcToolsHandlersToolSearch.all @ CoreSrcUnifiedExecOneshot.all @ CoreSrcUnifiedExecProcessManager.all
let total_fields = total_fields_of all_attrs
