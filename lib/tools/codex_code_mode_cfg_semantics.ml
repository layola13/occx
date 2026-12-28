(* Completeness deepening round 24 (2026-12-25, tools
   line): named/fn/non-fn/impl/module-declaration/
   re-export/derive/serde layers are closed, so this
   round opens the next sibling-attribute layer --
   every #[cfg(...)] / #![cfg(...)] gate, the
   conditional-compilation surface each owning-crate
   module, fn, import, item, field and statement
   declares.  Masked census over the 18 owning crates
   (upstream 52baeae; string/comment/char-literal
   masked) finds 543 cfg attributes (514 outer + 29
   inner, 258 source files; conditions test 272,
   unix 118, windows 83, not(windows) 19,
   target_os = "macos" 15, target_os = "linux" 10,
   the rest nested all/any/not or codex_bazel;
   owners module 222, fn 120, use 48, statement 47,
   inner 29, item 26, block 20, expression 14,
   field 13, arm 3, variant 1; every attribute
   single-line at line start after indent, no inline
   remainder; 94 headers absent verbatim from prior
   body text, 449 already present in production
   bodies and re-bodied here so the layer denominator
   closes; 1 duplicate (source, header, owner)
   triple bodied as separate bindings).  This module
   bodies the code-mode x4 share
   (54 occurrences, 39 files, 7 inner;
   owners module 33, use 8, inner 7, fn 3, field 1, variant 1, arm 1; predicate slots
   54: test 44, unix 8, codex_bazel 2)
   semantic 1:1: each gate is a real binding
   returning its source, header verbatim (whitespace
   outside string literals collapsed), condition,
   ordered leaf predicates, top combinator, owner
   kind and owner declaration line verbatim
   (whitespace collapsed; inner gates own their
   file).  [eval] evaluates the condition under a
   caller-supplied leaf predicate, as rustc does.
   Host effects stay with the caller via [run]'s
   check callback.  ococ overlap: ococ has no
   cfg-attribute surface; registered only, no
   replacement.  allow/expect/error/instrument/
   cfg_attr attributes and private [use] imports are
   later layers, not claimed. *)

type cfg_gate = {
  source : string; header : string; condition : string;
  predicates : string list; combinator : string;
  owner_kind : string; owner : string; }
let bodied_occurrences = 54
let run ~check gate = check gate
let count_kind kind gates =
  List.length (List.filter (fun g -> g.owner_kind = kind) gates)
let count_combinator comb gates =
  List.length (List.filter (fun g -> g.combinator = comb) gates)
let has_predicate pred gate = List.mem pred gate.predicates
let count_predicate pred gates =
  List.length (List.filter (has_predicate pred) gates)
let total_predicates_of gates =
  List.fold_left (fun acc g -> acc + List.length g.predicates) 0 gates
let is_test_gate gate = has_predicate "test" gate
let is_platform_gate gate =
  List.exists
    (fun p ->
      p = "unix" || p = "windows"
      || (String.length p > 9 && String.sub p 0 9 = "target_os"))
    gate.predicates

(* cfg condition evaluation, upstream grammar: a leaf
   predicate ([test], [unix], [target_os = "macos"]) or
   [all(...)] / [any(...)] / [not(...)] over nested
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
let eval ~predicate gate =
  eval_expr ~predicate (parse_condition gate.condition)
let find_owner name gates =
  List.filter
    (fun g ->
      let o = g.owner in
      let rec contains i =
        i + String.length name <= String.length o
        && (String.sub o i (String.length name) = name
            || contains (i + 1))
      in
      contains 0)
    gates

module CodeModeSrcToolCatalog = struct
  let cfg_tests () : cfg_gate =
    { source = "code-mode/src/tool_catalog.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CodeModeSrcToolCatalogTests = struct
  let cfg_tool_catalog_tests_inner () : cfg_gate =
    { source = "code-mode/src/tool_catalog_tests.rs";
      header = "#![cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "inner";
      owner = "code-mode/src/tool_catalog_tests.rs" }
  let all = [
    cfg_tool_catalog_tests_inner ();
  ]
end

module CodeModeSrcGrpcSessionCallbacks = struct
  let cfg_tests () : cfg_gate =
    { source = "code-mode/src/grpc_session/callbacks.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CodeModeSrcGrpcSessionCompletion = struct
  let cfg_tests () : cfg_gate =
    { source = "code-mode/src/grpc_session/completion.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CodeModeSrcGrpcSessionConversion = struct
  let cfg_tests () : cfg_gate =
    { source = "code-mode/src/grpc_session/conversion.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CodeModeSrcGrpcSessionDeadline = struct
  let cfg_tests () : cfg_gate =
    { source = "code-mode/src/grpc_session/deadline.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CodeModeSrcGrpcSessionGeneration = struct
  let cfg_tests () : cfg_gate =
    { source = "code-mode/src/grpc_session/generation.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CodeModeSrcGrpcSessionState = struct
  let cfg_tests () : cfg_gate =
    { source = "code-mode/src/grpc_session/state.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CodeModeHostSrcTransport = struct
  let cfg_tests () : cfg_gate =
    { source = "code-mode-host/src/transport.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CodeModeHostSrcGrpcCapacityTests = struct
  let cfg_capacity_tests_inner () : cfg_gate =
    { source = "code-mode-host/src/grpc/capacity_tests.rs";
      header = "#![cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "inner";
      owner = "code-mode-host/src/grpc/capacity_tests.rs" }
  let all = [
    cfg_capacity_tests_inner ();
  ]
end

module CodeModeHostSrcGrpcConversions = struct
  let cfg_tests () : cfg_gate =
    { source = "code-mode-host/src/grpc/conversions.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CodeModeHostSrcGrpcMod = struct
  let cfg_tests () : cfg_gate =
    { source = "code-mode-host/src/grpc/mod.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let cfg_robustness_tests () : cfg_gate =
    { source = "code-mode-host/src/grpc/mod.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod robustness_tests;" }
  let cfg_capacity_tests () : cfg_gate =
    { source = "code-mode-host/src/grpc/mod.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod capacity_tests;" }
  let all = [
    cfg_tests (); cfg_robustness_tests (); cfg_capacity_tests ();
  ]
end

module CodeModeHostTestsGrpc = struct
  let cfg_grpc_code_mode_host () : cfg_gate =
    { source = "code-mode-host/tests/grpc.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "use";
      owner = "use codex_code_mode_host::GrpcCodeModeHost;" }
  let cfg_code_mode_host_server () : cfg_gate =
    { source = "code-mode-host/tests/grpc.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "use";
      owner = "use codex_code_mode_protocol::grpc::code_mode_host_server::CodeModeHostServer;" }
  let cfg_unix_listener () : cfg_gate =
    { source = "code-mode-host/tests/grpc.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "use";
      owner = "use tokio::net::UnixListener;" }
  let cfg_unix_listener_stream () : cfg_gate =
    { source = "code-mode-host/tests/grpc.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "use";
      owner = "use tokio_stream::wrappers::UnixListenerStream;" }
  let cfg_server () : cfg_gate =
    { source = "code-mode-host/tests/grpc.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "use";
      owner = "use tonic::transport::Server;" }
  let cfg_unix_socket_endpoints_execute_code_mode_cells () : cfg_gate =
    { source = "code-mode-host/tests/grpc.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "async fn unix_socket_endpoints_execute_code_mode_cells() -> Result<()> {" }
  let all = [
    cfg_grpc_code_mode_host (); cfg_code_mode_host_server ();
    cfg_unix_listener (); cfg_unix_listener_stream (); cfg_server ();
    cfg_unix_socket_endpoints_execute_code_mode_cells ();
  ]
end

module CodeModeHostTestsStdio = struct
  let cfg_permissions_ext () : cfg_gate =
    { source = "code-mode-host/tests/stdio.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "use";
      owner = "use std::os::unix::fs::PermissionsExt;" }
  let cfg_child_process_loss_cleans_up_and_rebuilds_the_shared_host () : cfg_gate =
    { source = "code-mode-host/tests/stdio.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "async fn child_process_loss_cleans_up_and_rebuilds_the_shared_host() {" }
  let all = [
    cfg_permissions_ext ();
    cfg_child_process_loss_cleans_up_and_rebuilds_the_shared_host ();
  ]
end

module CodeModeProtocolSrcDescription = struct
  let cfg_description_override_tests () : cfg_gate =
    { source = "code-mode-protocol/src/description.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod description_override_tests;" }
  let cfg_tests () : cfg_gate =
    { source = "code-mode-protocol/src/description.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests {" }
  let all = [
    cfg_description_override_tests (); cfg_tests ();
  ]
end

module CodeModeProtocolSrcJsonSchemaTypes = struct
  let cfg_tests () : cfg_gate =
    { source = "code-mode-protocol/src/json_schema_types.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CodeModeProtocolSrcRuntime = struct
  let cfg_tests () : cfg_gate =
    { source = "code-mode-protocol/src/runtime.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CodeModeProtocolSrcSession = struct
  let cfg_tests () : cfg_gate =
    { source = "code-mode-protocol/src/session.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CodeModeProtocolSrcGrpcMod = struct
  let cfg_v1 () : cfg_gate =
    { source = "code-mode-protocol/src/grpc/mod.rs";
      header = "#[cfg(codex_bazel)]";
      condition = "codex_bazel";
      predicates = ["codex_bazel"]; combinator = "leaf";
      owner_kind = "use";
      owner = "pub use code_mode_proto::codex::code_mode::v1::*;" }
  let cfg_tonic () : cfg_gate =
    { source = "code-mode-protocol/src/grpc/mod.rs";
      header = "#[cfg(not(codex_bazel))]";
      condition = "not(codex_bazel)";
      predicates = ["codex_bazel"]; combinator = "not";
      owner_kind = "field";
      owner = "tonic::include_proto!(\"codex.code_mode.v1\");" }
  let all = [
    cfg_v1 (); cfg_tonic ();
  ]
end

module CodeModeRuntimeSrcService = struct
  let cfg_tests () : cfg_gate =
    { source = "code-mode-runtime/src/service.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let cfg_contract_tests () : cfg_gate =
    { source = "code-mode-runtime/src/service.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod contract_tests;" }
  let cfg_output_collection_tests () : cfg_gate =
    { source = "code-mode-runtime/src/service.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod output_collection_tests;" }
  let all = [
    cfg_tests (); cfg_contract_tests (); cfg_output_collection_tests ();
  ]
end

module CodeModeRuntimeSrcCellActorCallbacks = struct
  let cfg_tests () : cfg_gate =
    { source = "code-mode-runtime/src/cell_actor/callbacks.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CodeModeRuntimeSrcCellActorMod = struct
  let cfg_tests () : cfg_gate =
    { source = "code-mode-runtime/src/cell_actor/mod.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CodeModeRuntimeSrcOutputMod = struct
  let cfg_max_output_items () : cfg_gate =
    { source = "code-mode-runtime/src/output/mod.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "use";
      owner = "pub(crate) use output_collection::MAX_OUTPUT_ITEMS;" }
  let all = [
    cfg_max_output_items ();
  ]
end

module CodeModeRuntimeSrcOutputOutputCollection = struct
  let cfg_tests () : cfg_gate =
    { source = "code-mode-runtime/src/output/output_collection.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CodeModeRuntimeSrcOutputOutputCollectionTests = struct
  let cfg_output_collection_tests_inner () : cfg_gate =
    { source = "code-mode-runtime/src/output/output_collection_tests.rs";
      header = "#![cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "inner";
      owner = "code-mode-runtime/src/output/output_collection_tests.rs" }
  let all = [
    cfg_output_collection_tests_inner ();
  ]
end

module CodeModeRuntimeSrcOutputOutputRender = struct
  let cfg_tests () : cfg_gate =
    { source = "code-mode-runtime/src/output/output_render.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CodeModeRuntimeSrcOutputOutputRenderTests = struct
  let cfg_output_render_tests_inner () : cfg_gate =
    { source = "code-mode-runtime/src/output/output_render_tests.rs";
      header = "#![cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "inner";
      owner = "code-mode-runtime/src/output/output_render_tests.rs" }
  let all = [
    cfg_output_render_tests_inner ();
  ]
end

module CodeModeRuntimeSrcRuntimeCallbacks = struct
  let cfg_tests () : cfg_gate =
    { source = "code-mode-runtime/src/runtime/callbacks.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CodeModeRuntimeSrcRuntimeEventChannel = struct
  let cfg_tests () : cfg_gate =
    { source = "code-mode-runtime/src/runtime/event_channel.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CodeModeRuntimeSrcRuntimeMcpResult = struct
  let cfg_tests () : cfg_gate =
    { source = "code-mode-runtime/src/runtime/mcp_result.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CodeModeRuntimeSrcRuntimeMod = struct
  let cfg_continue () : cfg_gate =
    { source = "code-mode-runtime/src/runtime/mod.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "variant";
      owner = "Continue," }
  let cfg_pending_runtime_mode_continue () : cfg_gate =
    { source = "code-mode-runtime/src/runtime/mod.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "arm";
      owner = "PendingRuntimeMode::Continue => return command_rx.recv().ok()," }
  let cfg_tests () : cfg_gate =
    { source = "code-mode-runtime/src/runtime/mod.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests {" }
  let all = [
    cfg_continue (); cfg_pending_runtime_mode_continue (); cfg_tests ();
  ]
end

module CodeModeRuntimeSrcRuntimeModuleLoader = struct
  let cfg_tests () : cfg_gate =
    { source = "code-mode-runtime/src/runtime/module_loader.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CodeModeRuntimeSrcSessionRuntimeMod = struct
  let cfg_new_ () : cfg_gate =
    { source = "code-mode-runtime/src/session_runtime/mod.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "pub(crate) fn new() -> Self {" }
  let cfg_tests () : cfg_gate =
    { source = "code-mode-runtime/src/session_runtime/mod.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_new_ (); cfg_tests ();
  ]
end

module CodeModeRuntimeSrcUiTransport = struct
  let cfg_tests () : cfg_gate =
    { source = "code-mode-runtime/src/ui/transport.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CodeModeRuntimeSrcUiTransportTests = struct
  let cfg_transport_tests_inner () : cfg_gate =
    { source = "code-mode-runtime/src/ui/transport_tests.rs";
      header = "#![cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "inner";
      owner = "code-mode-runtime/src/ui/transport_tests.rs" }
  let all = [
    cfg_transport_tests_inner ();
  ]
end

module CodeModeRuntimeSrcUiWatchdog = struct
  let cfg_tests () : cfg_gate =
    { source = "code-mode-runtime/src/ui/watchdog.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CodeModeRuntimeSrcUiWatchdogTests = struct
  let cfg_watchdog_tests_inner () : cfg_gate =
    { source = "code-mode-runtime/src/ui/watchdog_tests.rs";
      header = "#![cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "inner";
      owner = "code-mode-runtime/src/ui/watchdog_tests.rs" }
  let all = [
    cfg_watchdog_tests_inner ();
  ]
end

module CodeModeRuntimeSrcUiWorkers = struct
  let cfg_tests () : cfg_gate =
    { source = "code-mode-runtime/src/ui/workers.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CodeModeRuntimeSrcUiWorkersTests = struct
  let cfg_workers_tests_inner () : cfg_gate =
    { source = "code-mode-runtime/src/ui/workers_tests.rs";
      header = "#![cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "inner";
      owner = "code-mode-runtime/src/ui/workers_tests.rs" }
  let all = [
    cfg_workers_tests_inner ();
  ]
end

let all_gates =
  CodeModeSrcToolCatalog.all @ CodeModeSrcToolCatalogTests.all @ CodeModeSrcGrpcSessionCallbacks.all @ CodeModeSrcGrpcSessionCompletion.all @ CodeModeSrcGrpcSessionConversion.all @ CodeModeSrcGrpcSessionDeadline.all @ CodeModeSrcGrpcSessionGeneration.all @ CodeModeSrcGrpcSessionState.all @ CodeModeHostSrcTransport.all @ CodeModeHostSrcGrpcCapacityTests.all @ CodeModeHostSrcGrpcConversions.all @ CodeModeHostSrcGrpcMod.all @ CodeModeHostTestsGrpc.all @ CodeModeHostTestsStdio.all @ CodeModeProtocolSrcDescription.all @ CodeModeProtocolSrcJsonSchemaTypes.all @ CodeModeProtocolSrcRuntime.all @ CodeModeProtocolSrcSession.all @ CodeModeProtocolSrcGrpcMod.all @ CodeModeRuntimeSrcService.all @ CodeModeRuntimeSrcCellActorCallbacks.all @ CodeModeRuntimeSrcCellActorMod.all @ CodeModeRuntimeSrcOutputMod.all @ CodeModeRuntimeSrcOutputOutputCollection.all @ CodeModeRuntimeSrcOutputOutputCollectionTests.all @ CodeModeRuntimeSrcOutputOutputRender.all @ CodeModeRuntimeSrcOutputOutputRenderTests.all @ CodeModeRuntimeSrcRuntimeCallbacks.all @ CodeModeRuntimeSrcRuntimeEventChannel.all @ CodeModeRuntimeSrcRuntimeMcpResult.all @ CodeModeRuntimeSrcRuntimeMod.all @ CodeModeRuntimeSrcRuntimeModuleLoader.all @ CodeModeRuntimeSrcSessionRuntimeMod.all @ CodeModeRuntimeSrcUiTransport.all @ CodeModeRuntimeSrcUiTransportTests.all @ CodeModeRuntimeSrcUiWatchdog.all @ CodeModeRuntimeSrcUiWatchdogTests.all @ CodeModeRuntimeSrcUiWorkers.all @ CodeModeRuntimeSrcUiWorkersTests.all
let total_predicates = total_predicates_of all_gates
