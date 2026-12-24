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
   module bodies the code-mode x4 share (7 occurrences, 5
   files; tracing::instrument 7; levels info 5, info(default)
   2; 7 named, 0 err, 6 with fields (18 field slots), 0
   explicit parent) semantic 1:1: each attribute is a real
   binding returning its source, header verbatim (whitespace
   collapsed), path, optional span name/level/parent,
   skip_all/skip, ordered field names, err/ret flags, owner
   kind and owner declaration line verbatim (whitespace
   collapsed). [effective_level]/[span_name] apply the
   tracing defaults (INFO, fn name); host effects stay with
   the caller via [run]'s check callback. ococ overlap: ococ
   has no tracing-instrument surface; registered only, no
   replacement. cfg_attr attributes and private [use] imports
   are later layers, not claimed. *)

type instrument_attr = {
  source : string; header : string; path : string;
  name : string option; level : string option;
  skip_all : bool; skip : string list;
  fields : string list; err : bool; ret : bool;
  parent : string option; owner_kind : string; owner : string; }
let bodied_occurrences = 7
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


module CodeModeSrcGrpcSessionCallbacks = struct
  let instrument_invoke_tool () : instrument_attr =
    { source = "code-mode/src/grpc_session/callbacks.rs";
      header = "#[tracing::instrument( name = \"code_mode.grpc.callback\", skip_all, fields( session.id = %call.session_id, execution.id = %call.execution_id, cell.id = %call.cell_id, invocation.id = %call.invocation_id, ) )]";
      path = "tracing::instrument"; name = Some "code_mode.grpc.callback";
      level = None; skip_all = true;
      skip = []; fields = ["session.id"; "execution.id"; "cell.id"; "invocation.id"];
      err = false; ret = false;
      parent = None; owner_kind = "fn";
      owner = "async fn invoke_tool(" }
  let instrument_deliver_notification () : instrument_attr =
    { source = "code-mode/src/grpc_session/callbacks.rs";
      header = "#[tracing::instrument( name = \"code_mode.grpc.notify\", skip_all, fields( session.id = %self.id, execution.id = %notification.execution_id, cell.id = %notification.cell_id, ) )]";
      path = "tracing::instrument"; name = Some "code_mode.grpc.notify";
      level = None; skip_all = true;
      skip = []; fields = ["session.id"; "execution.id"; "cell.id"];
      err = false; ret = false;
      parent = None; owner_kind = "fn";
      owner = "async fn deliver_notification(" }
  let all = [
    instrument_invoke_tool ();
    instrument_deliver_notification ();
  ]
end

module CodeModeSrcGrpcSessionMod = struct
  let instrument_open_binding () : instrument_attr =
    { source = "code-mode/src/grpc_session/mod.rs";
      header = "#[tracing::instrument(name = \"code_mode.grpc.open_binding\", level = \"info\", skip_all)]";
      path = "tracing::instrument"; name = Some "code_mode.grpc.open_binding";
      level = Some "info"; skip_all = true;
      skip = []; fields = [];
      err = false; ret = false;
      parent = None; owner_kind = "fn";
      owner = "async fn open_binding(" }
  let all = [
    instrument_open_binding ();
  ]
end

module CodeModeHostSrcLib = struct
  let instrument_run_main_with_tool_preloads () : instrument_attr =
    { source = "code-mode-host/src/lib.rs";
      header = "#[tracing::instrument( name = \"code_mode_host.run_main\", level = \"info\", skip_all, fields(otel.name = \"code_mode_host.run_main\") )]";
      path = "tracing::instrument"; name = Some "code_mode_host.run_main";
      level = Some "info"; skip_all = true;
      skip = []; fields = ["otel.name"];
      err = false; ret = false;
      parent = None; owner_kind = "fn";
      owner = "pub async fn run_main_with_tool_preloads(" }
  let all = [
    instrument_run_main_with_tool_preloads ();
  ]
end

module CodeModeHostSrcGrpcMod = struct
  let instrument_close_session_request () : instrument_attr =
    { source = "code-mode-host/src/grpc/mod.rs";
      header = "#[tracing::instrument( name = \"code_mode_host.grpc.close_session\", level = \"info\", skip_all, fields( otel.name = \"code_mode_host.grpc.close_session\", session.id = %request.session_id, ) )]";
      path = "tracing::instrument"; name = Some "code_mode_host.grpc.close_session";
      level = Some "info"; skip_all = true;
      skip = []; fields = ["otel.name"; "session.id"];
      err = false; ret = false;
      parent = None; owner_kind = "fn";
      owner = "async fn close_session_request(" }
  let instrument_wait_request () : instrument_attr =
    { source = "code-mode-host/src/grpc/mod.rs";
      header = "#[tracing::instrument( name = \"code_mode_host.grpc.wait\", level = \"info\", skip_all, fields( otel.name = \"code_mode_host.grpc.wait\", session.id = %request.session_id, cell.id = %request.cell_id, wait.id = %request.wait_id, ) )]";
      path = "tracing::instrument"; name = Some "code_mode_host.grpc.wait";
      level = Some "info"; skip_all = true;
      skip = []; fields = ["otel.name"; "session.id"; "cell.id"; "wait.id"];
      err = false; ret = false;
      parent = None; owner_kind = "fn";
      owner = "async fn wait_request(" }
  let all = [
    instrument_close_session_request ();
    instrument_wait_request ();
  ]
end

module CodeModeRuntimeSrcService = struct
  let instrument_invoke_tool () : instrument_attr =
    { source = "code-mode-runtime/src/service.rs";
      header = "#[tracing::instrument( name = \"code_mode.runtime.invoke_tool\", level = \"info\", skip_all, fields( cell.id = %invocation.cell_id, runtime_tool_call_id = invocation.runtime_tool_call_id.as_str(), tool_name = invocation.tool_name.name.as_str(), tool_namespace = invocation.tool_name.namespace.as_deref(), ) )]";
      path = "tracing::instrument"; name = Some "code_mode.runtime.invoke_tool";
      level = Some "info"; skip_all = true;
      skip = []; fields = ["cell.id"; "runtime_tool_call_id"; "tool_name"; "tool_namespace"];
      err = false; ret = false;
      parent = None; owner_kind = "fn";
      owner = "async fn invoke_tool(" }
  let all = [
    instrument_invoke_tool ();
  ]
end

let all_attrs =
  CodeModeSrcGrpcSessionCallbacks.all @ CodeModeSrcGrpcSessionMod.all @ CodeModeHostSrcLib.all @ CodeModeHostSrcGrpcMod.all @ CodeModeRuntimeSrcService.all
let total_fields = total_fields_of all_attrs
