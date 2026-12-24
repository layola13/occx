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
   module bodies the rmcp-client share (6 occurrences, 4
   files; tracing::instrument 3, instrument 3; levels
   info(default) 3, trace 2, debug 1; 3 named, 1 err, 2 with
   fields (3 field slots), 2 explicit parent) semantic 1:1:
   each attribute is a real binding returning its source,
   header verbatim (whitespace collapsed), path, optional
   span name/level/parent, skip_all/skip, ordered field
   names, err/ret flags, owner kind and owner declaration
   line verbatim (whitespace collapsed).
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
let bodied_occurrences = 6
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


module RmcpClientSrcOauthRefreshTelemetry = struct
  let instrument_observe () : instrument_attr =
    { source = "rmcp-client/src/oauth_refresh_telemetry.rs";
      header = "#[tracing::instrument(name = \"codex.mcp.oauth.refresh\", skip_all, parent = None)]";
      path = "tracing::instrument"; name = Some "codex.mcp.oauth.refresh";
      level = None; skip_all = true;
      skip = []; fields = [];
      err = false; ret = false;
      parent = Some "None"; owner_kind = "fn";
      owner = "pub(crate) async fn observe(" }
  let all = [
    instrument_observe ();
  ]
end

module RmcpClientSrcRmcpClient = struct
  let instrument_initialize () : instrument_attr =
    { source = "rmcp-client/src/rmcp_client.rs";
      header = "#[instrument(level = \"trace\", skip_all)]";
      path = "instrument"; name = None;
      level = Some "trace"; skip_all = true;
      skip = []; fields = [];
      err = false; ret = false;
      parent = None; owner_kind = "fn";
      owner = "pub async fn initialize(" }
  let instrument_list_tools () : instrument_attr =
    { source = "rmcp-client/src/rmcp_client.rs";
      header = "#[instrument( name = \"mcp.tools.list_page\", skip_all, fields(mcp.has_cursor = params.as_ref().is_some_and(|params| params.cursor.is_some())) )]";
      path = "instrument"; name = Some "mcp.tools.list_page";
      level = None; skip_all = true;
      skip = []; fields = ["mcp.has_cursor"];
      err = false; ret = false;
      parent = None; owner_kind = "fn";
      owner = "pub async fn list_tools(" }
  let instrument_list_tools_with_connector_ids () : instrument_attr =
    { source = "rmcp-client/src/rmcp_client.rs";
      header = "#[instrument(level = \"trace\", skip_all)]";
      path = "instrument"; name = None;
      level = Some "trace"; skip_all = true;
      skip = []; fields = [];
      err = false; ret = false;
      parent = None; owner_kind = "fn";
      owner = "pub async fn list_tools_with_connector_ids(" }
  let all = [
    instrument_initialize ();
    instrument_list_tools ();
    instrument_list_tools_with_connector_ids ();
  ]
end

module RmcpClientSrcTraceContext = struct
  let instrument_scope () : instrument_attr =
    { source = "rmcp-client/src/trace_context.rs";
      header = "#[tracing::instrument(name = \"mcp.request\", parent = &self.parent, skip_all)]";
      path = "tracing::instrument"; name = Some "mcp.request";
      level = None; skip_all = true;
      skip = []; fields = [];
      err = false; ret = false;
      parent = Some "&self.parent"; owner_kind = "fn";
      owner = "pub async fn scope<F: Future>(self, future: F) -> F::Output {" }
  let all = [
    instrument_scope ();
  ]
end

module RmcpClientSrcOauthRefreshTransaction = struct
  let instrument_refresh_transaction () : instrument_attr =
    { source = "rmcp-client/src/oauth/refresh_transaction.rs";
      header = "#[tracing::instrument( level = \"debug\", skip_all, fields( server_name = %self.inner.server_name, refresh_reason = \"expiry\", ), err )]";
      path = "tracing::instrument"; name = None;
      level = Some "debug"; skip_all = true;
      skip = []; fields = ["server_name"; "refresh_reason"];
      err = true; ret = false;
      parent = None; owner_kind = "fn";
      owner = "async fn refresh_transaction<K: KeyringStore + Clone + 'static>(" }
  let all = [
    instrument_refresh_transaction ();
  ]
end

let all_attrs =
  RmcpClientSrcOauthRefreshTelemetry.all @ RmcpClientSrcRmcpClient.all @ RmcpClientSrcTraceContext.all @ RmcpClientSrcOauthRefreshTransaction.all
let total_fields = total_fields_of all_attrs
