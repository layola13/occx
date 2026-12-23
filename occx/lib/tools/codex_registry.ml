(* Tool registry and dispatch skeleton.
   Upstream: codex-rs/core/src/tools/registry.rs (ToolRegistry,
   RegisteredTool, register_trusted/register_external, collision
   recording, unsupported_tool_call_message),
   codex-rs/tools/src/tool_payload.rs (ToolPayload),
   codex-rs/tools/src/tool_executor.rs (ToolExecutor).
   Exposure tiers (tools/src/tool_executor.rs ToolExposure) and
   model-visible/deferred views (router.rs) are transcribed
   below. STUB: native review, hooks, parallel-call scheduling
   and telemetry are not transcribed yet; dispatch is a direct
   synchronous call. *)

module Spec = Codex_tool_spec

type tool_payload =
  | Function_payload of { arguments : string }
  | Custom_payload of { input : string }
  | Tool_search_payload of { arguments : string }

type tool_output = {
  text : string;
  success : bool option;
}

type handler = {
  tool_name : Spec.tool_name;
  spec : Spec.tool_spec;
  supports_parallel_tool_calls : bool;
  handle : tool_payload -> (tool_output, string) result;
}

(* ToolExposure (tools/src/tool_executor.rs) *)
type tool_exposure =
  | Direct
  | Deferred
  | Deferred_model_only
  | Direct_model_only
  | Code_mode_only
  | Hidden

let exposure_is_deferred = function
  | Deferred | Deferred_model_only -> true
  | Direct | Direct_model_only | Code_mode_only | Hidden -> false

let exposure_is_model_visible = function
  | Direct | Direct_model_only -> true
  | Deferred | Deferred_model_only | Code_mode_only | Hidden -> false

(* FunctionCallError (tools/src/function_call_error.rs) *)
type function_call_error =
  | Respond_to_model of string
  | Failed_before_execution of string
  | Blocked of string
  | Fatal of string

let function_call_error_to_string = function
  | Respond_to_model message
  | Failed_before_execution message
  | Blocked message ->
      message
  | Fatal message -> "Fatal error: " ^ message

type registry = {
  mutable tools : (Spec.tool_name * handler) list; (* insertion order *)
  mutable exposures : (Spec.tool_name * tool_exposure) list;
  mutable first_collision : Spec.tool_name option;
}

let create_registry () =
  { tools = []; exposures = []; first_collision = None }

let exposure_of registry name =
  match List.assoc_opt name registry.exposures with
  | Some exposure -> exposure
  | None -> Direct

let set_exposure registry name exposure =
  registry.exposures <-
    (name, exposure)
    :: List.filter (fun (n, _) -> n <> name) registry.exposures

let record_collision registry name =
  if registry.first_collision = None then
    registry.first_collision <- Some name

let first_collision registry = registry.first_collision

let find registry name =
  List.assoc_opt name registry.tools

(* register_trusted: replaces on collision, records first collision *)
let register_trusted registry handler =
  (match find registry handler.tool_name with
   | Some _ -> record_collision registry handler.tool_name
   | None -> ());
  registry.tools <-
    List.filter (fun (name, _) -> name <> handler.tool_name) registry.tools
    @ [ (handler.tool_name, handler) ]

(* register_external: refuses to shadow an existing tool *)
let register_external registry handler =
  match find registry handler.tool_name with
  | Some _ ->
      record_collision registry handler.tool_name;
      false
  | None ->
      registry.tools <- registry.tools @ [ (handler.tool_name, handler) ];
      true

let register_trusted_with_exposure registry handler exposure =
  register_trusted registry handler;
  set_exposure registry handler.tool_name exposure

let register_external_with_exposure registry handler exposure =
  let registered = register_external registry handler in
  if registered then set_exposure registry handler.tool_name exposure;
  registered

(* router.rs model_visible_specs / deferred_tools views *)
let model_visible_specs registry =
  List.filter_map
    (fun (name, handler) ->
      if exposure_is_model_visible (exposure_of registry name) then
        Some handler.spec
      else None)
    registry.tools

let deferred_handlers registry =
  List.filter
    (fun (name, _) -> exposure_is_deferred (exposure_of registry name))
    registry.tools

let exposes_tool registry name = find registry name <> None

let remove registry name =
  match find registry name with
  | None -> None
  | Some handler ->
      registry.tools <-
        List.filter (fun (n, _) -> n <> name) registry.tools;
      Some handler

let tool_names registry = List.map fst registry.tools

let specs registry = List.map (fun (_, h) -> h.spec) registry.tools

let supports_parallel_tool_calls registry name =
  match find registry name with
  | Some handler -> Some handler.supports_parallel_tool_calls
  | None -> None

(* registry.rs unsupported_tool_call_message *)
let unsupported_tool_call_message payload tool_name =
  match payload with
  | Custom_payload _ ->
      Printf.sprintf "unsupported custom tool call: %s"
        (Spec.tool_name_to_string tool_name)
  | _ ->
      Printf.sprintf "unsupported call: %s"
        (Spec.tool_name_to_string tool_name)

let dispatch registry name payload =
  match find registry name with
  | None -> Error (unsupported_tool_call_message payload name)
  | Some handler -> handler.handle payload
