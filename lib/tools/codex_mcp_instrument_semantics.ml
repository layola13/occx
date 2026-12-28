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
   module bodies the codex-mcp share (14 occurrences, 6
   files; instrument 10, tracing::instrument 4; levels trace
   8, info(default) 6; 7 named, 0 err, 7 with fields (9 field
   slots), 0 explicit parent) semantic 1:1: each attribute is
   a real binding returning its source, header verbatim
   (whitespace collapsed), path, optional span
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
let bodied_occurrences = 14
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


module CodexMcpSrcClientToolCatalog = struct
  let instrument_read_current () : instrument_attr =
    { source = "codex-mcp/src/client_tool_catalog.rs";
      header = "#[tracing::instrument(name = \"mcp.catalog.read_snapshot\", skip_all)]";
      path = "tracing::instrument"; name = Some "mcp.catalog.read_snapshot";
      level = None; skip_all = true;
      skip = []; fields = [];
      err = false; ret = false;
      parent = None; owner_kind = "fn";
      owner = "async fn read_current(&self) -> (RwLockReadGuard<'_, CatalogState>, ToolCatalogSnapshot) {" }
  let all = [
    instrument_read_current ();
  ]
end

module CodexMcpSrcConnectionManager = struct
  let instrument_prepare_tools_for_model () : instrument_attr =
    { source = "codex-mcp/src/connection_manager.rs";
      header = "#[tracing::instrument(name = \"mcp.tools.prepare_for_model\", skip_all)]";
      path = "tracing::instrument"; name = Some "mcp.tools.prepare_for_model";
      level = None; skip_all = true;
      skip = []; fields = [];
      err = false; ret = false;
      parent = None; owner_kind = "fn";
      owner = "fn prepare_tools_for_model(" }
  let all = [
    instrument_prepare_tools_for_model ();
  ]
end

module CodexMcpSrcRmcpClient = struct
  let instrument_new () : instrument_attr =
    { source = "codex-mcp/src/rmcp_client.rs";
      header = "#[instrument(level = \"trace\", skip_all, fields(server_name = %server_key.name()))]";
      path = "instrument"; name = None;
      level = Some "trace"; skip_all = true;
      skip = []; fields = ["server_name"];
      err = false; ret = false;
      parent = None; owner_kind = "fn";
      owner = "pub(crate) fn new(" }
  let instrument_list_tools_for_client_uncached () : instrument_attr =
    { source = "codex-mcp/src/rmcp_client.rs";
      header = "#[instrument(level = \"trace\", skip_all, fields(server_name = %server_name))]";
      path = "instrument"; name = None;
      level = Some "trace"; skip_all = true;
      skip = []; fields = ["server_name"];
      err = false; ret = false;
      parent = None; owner_kind = "fn";
      owner = "pub(crate) async fn list_tools_for_client_uncached(" }
  let instrument_start_server_task () : instrument_attr =
    { source = "codex-mcp/src/rmcp_client.rs";
      header = "#[instrument(level = \"trace\", skip_all, fields(server_name = %server_name))]";
      path = "instrument"; name = None;
      level = Some "trace"; skip_all = true;
      skip = []; fields = ["server_name"];
      err = false; ret = false;
      parent = None; owner_kind = "fn";
      owner = "async fn start_server_task(" }
  let instrument_make_rmcp_client () : instrument_attr =
    { source = "codex-mcp/src/rmcp_client.rs";
      header = "#[instrument(level = \"trace\", skip_all, fields(server_name = %server_key.name()))]";
      path = "instrument"; name = None;
      level = Some "trace"; skip_all = true;
      skip = []; fields = ["server_name"];
      err = false; ret = false;
      parent = None; owner_kind = "fn";
      owner = "pub(crate) async fn make_rmcp_client(" }
  let all = [
    instrument_new ();
    instrument_list_tools_for_client_uncached ();
    instrument_start_server_task ();
    instrument_make_rmcp_client ();
  ]
end

module CodexMcpSrcRuntime = struct
  let instrument_binding_from_published_runtime () : instrument_attr =
    { source = "codex-mcp/src/runtime.rs";
      header = "#[tracing::instrument( name = \"mcp.binding.capture\", skip_all, fields(cache_hit, catalog_reused) )]";
      path = "tracing::instrument"; name = Some "mcp.binding.capture";
      level = None; skip_all = true;
      skip = []; fields = ["cache_hit"; "catalog_reused"];
      err = false; ret = false;
      parent = None; owner_kind = "fn";
      owner = "async fn binding_from_published_runtime(" }
  let all = [
    instrument_binding_from_published_runtime ();
  ]
end

module CodexMcpSrcTools = struct
  let instrument_normalize_tools_for_model_with_prefix () : instrument_attr =
    { source = "codex-mcp/src/tools.rs";
      header = "#[tracing::instrument(name = \"mcp.binding.normalize_tools\", skip_all)]";
      path = "tracing::instrument"; name = Some "mcp.binding.normalize_tools";
      level = None; skip_all = true;
      skip = []; fields = [];
      err = false; ret = false;
      parent = None; owner_kind = "fn";
      owner = "pub(crate) fn normalize_tools_for_model_with_prefix<I>(" }
  let all = [
    instrument_normalize_tools_for_model_with_prefix ();
  ]
end

module CodexMcpSrcConnectionManagerToolCatalog = struct
  let instrument_stable_catalog_revisions () : instrument_attr =
    { source = "codex-mcp/src/connection_manager/tool_catalog.rs";
      header = "#[instrument(name = \"mcp.binding.catalog_revision_wait\", skip_all)]";
      path = "instrument"; name = Some "mcp.binding.catalog_revision_wait";
      level = None; skip_all = true;
      skip = []; fields = [];
      err = false; ret = false;
      parent = None; owner_kind = "fn";
      owner = "pub(crate) async fn stable_catalog_revisions(" }
  let instrument_list_tools_with_errors () : instrument_attr =
    { source = "codex-mcp/src/connection_manager/tool_catalog.rs";
      header = "#[instrument(level = \"trace\", skip_all, fields(mcp_server_count = self.servers.len()))]";
      path = "instrument"; name = None;
      level = Some "trace"; skip_all = true;
      skip = []; fields = ["mcp_server_count"];
      err = false; ret = false;
      parent = None; owner_kind = "fn";
      owner = "pub(crate) async fn list_tools_with_errors(" }
  let instrument_wait_for_binding_startup () : instrument_attr =
    { source = "codex-mcp/src/connection_manager/tool_catalog.rs";
      header = "#[instrument( name = \"mcp.binding.server_startup_wait\", skip_all, fields(mcp.server.name = server_name.name(), outcome), )]";
      path = "instrument"; name = Some "mcp.binding.server_startup_wait";
      level = None; skip_all = true;
      skip = []; fields = ["mcp.server.name"; "outcome"];
      err = false; ret = false;
      parent = None; owner_kind = "fn";
      owner = "async fn wait_for_binding_startup(" }
  let instrument_capture_binding_for_model () : instrument_attr =
    { source = "codex-mcp/src/connection_manager/tool_catalog.rs";
      header = "#[instrument(name = \"capture_binding_with_metadata\", level = \"trace\", skip_all)]";
      path = "instrument"; name = Some "capture_binding_with_metadata";
      level = Some "trace"; skip_all = true;
      skip = []; fields = [];
      err = false; ret = false;
      parent = None; owner_kind = "fn";
      owner = "pub(crate) async fn capture_binding_for_model(" }
  let instrument_prepare_call_for_tool () : instrument_attr =
    { source = "codex-mcp/src/connection_manager/tool_catalog.rs";
      header = "#[instrument(level = \"trace\", skip_all)]";
      path = "instrument"; name = None;
      level = Some "trace"; skip_all = true;
      skip = []; fields = [];
      err = false; ret = false;
      parent = None; owner_kind = "fn";
      owner = "pub(crate) async fn prepare_call_for_tool(" }
  let instrument_prepare_app_hook_call () : instrument_attr =
    { source = "codex-mcp/src/connection_manager/tool_catalog.rs";
      header = "#[instrument(level = \"trace\", skip_all)]";
      path = "instrument"; name = None;
      level = Some "trace"; skip_all = true;
      skip = []; fields = [];
      err = false; ret = false;
      parent = None; owner_kind = "fn";
      owner = "pub(crate) async fn prepare_app_hook_call(" }
  let all = [
    instrument_stable_catalog_revisions ();
    instrument_list_tools_with_errors ();
    instrument_wait_for_binding_startup ();
    instrument_capture_binding_for_model ();
    instrument_prepare_call_for_tool ();
    instrument_prepare_app_hook_call ();
  ]
end

let all_attrs =
  CodexMcpSrcClientToolCatalog.all @ CodexMcpSrcConnectionManager.all @ CodexMcpSrcRmcpClient.all @ CodexMcpSrcRuntime.all @ CodexMcpSrcTools.all @ CodexMcpSrcConnectionManagerToolCatalog.all
let total_fields = total_fields_of all_attrs
