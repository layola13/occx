(* Tool registry and dispatch skeleton.
   Upstream: codex-rs/core/src/tools/registry.rs (ToolRegistry,
   RegisteredTool, register_trusted/register_external, collision
   recording, unsupported_tool_call_message),
   codex-rs/tools/src/tool_payload.rs (ToolPayload),
   codex-rs/tools/src/tool_executor.rs (ToolExecutor).
   Exposure tiers (tools/src/tool_executor.rs ToolExposure) and
   model-visible/deferred views (router.rs) are transcribed
   below, plus the tool_search handler wiring over deferred
   handlers (handlers/tool_search.rs). Native-review decision
   mapping, hook names and telemetry shapes are in
   codex_tool_surface_ext.ml; parallel-call scheduling is the
   session line's, dispatch here is a direct synchronous
   call. *)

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
  (* deferred tools loaded through tool_search this session *)
  mutable activated : Spec.tool_name list;
}

let create_registry () =
  { tools = []; exposures = []; first_collision = None; activated = [] }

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

(* ---- tool_search dispatch over deferred handlers
   (handlers/tool_search.rs + router.rs deferred views) ---- *)

module Search = Codex_tool_search
module Json = Codex_json

let activated_tool_names registry = registry.activated

let is_activated registry name = List.mem name registry.activated

(* Specs the model may see: direct tools plus deferred tools
   already loaded through tool_search. *)
let model_visible_specs_with_activated registry =
  List.filter_map
    (fun (name, handler) ->
      let exposure = exposure_of registry name in
      if
        exposure_is_model_visible exposure
        || (exposure_is_deferred exposure && is_activated registry name)
      then Some handler.spec
      else None)
    registry.tools

let deferred_search_entries registry =
  deferred_handlers registry
  |> List.filter_map (fun (_name, handler) ->
         Search.entry_of_spec handler.spec)

(* Run one tool_search call against the registry's current
   deferred set: ranked loadable specs, and the matched tool
   names become activated for subsequent model calls. Select
   rejections (model-only filtering, plugin budget upstream) do
   not consume the limit. *)
let run_tool_search_on_registry ?(model_only = false) registry arguments =
  match Search.parse_tool_search_args arguments with
  | Error e -> Error e
  | Ok args -> (
      match Search.validate_tool_search_args args with
      | Error e -> Error e
      | Ok (query, limit) ->
          let entries = deferred_search_entries registry in
          let handler = Search.create_handler entries in
          let select entry =
            if model_only then
              let names = Search.entry_tool_names entry in
              if
                List.for_all
                  (fun name ->
                    exposure_of registry name = Deferred_model_only)
                  names
              then Some (Search.entry_to_loadable_spec entry)
              else None
            else Some (Search.entry_to_loadable_spec entry)
          in
          (match
             Search.handler_search ~select handler query limit
           with
           | Error e -> Error e
           | Ok loadable_specs ->
               (* activate every tool named by the returned specs *)
               List.iter
                 (fun spec ->
                   match spec with
                   | Spec.Loadable_function tool ->
                       let name = Spec.plain tool.Spec.name in
                       if not (List.mem name registry.activated) then
                         registry.activated <- registry.activated @ [ name ]
                   | Spec.Loadable_namespace namespace ->
                       List.iter
                         (fun ns_tool ->
                           let tool_name =
                             match ns_tool with
                             | Spec.Namespace_function tool -> tool.Spec.name
                             | Spec.Namespace_custom tool -> tool.Spec.name
                           in
                           let name =
                             if namespace.Spec.name
                                = Spec.default_function_namespace
                             then Spec.plain tool_name
                             else Spec.namespaced namespace.Spec.name tool_name
                           in
                           if not (List.mem name registry.activated) then
                             registry.activated <-
                               registry.activated @ [ name ])
                         namespace.Spec.tools)
                 loadable_specs;
               Ok loadable_specs))

let loadable_specs_to_json specs =
  Json.Array
    (List.map
       (fun spec -> Spec.spec_to_json (Spec.loadable_to_tool_spec spec))
       specs)

(* The tool_search handler itself: Direct exposure, parallel
   calls allowed, ToolSearch payload (Function payload accepted
   for code-mode nested calls upstream). *)
let tool_search_handler registry ~source_listing =
  let sources =
    deferred_handlers registry
    |> List.filter_map (fun (_name, handler) ->
           match Search.entry_of_spec handler.spec with
           | Some entry ->
               Some
                 {
                   Codex_extra_tools.name =
                     (match entry.Search.source_name with
                      | Some name -> name
                      | None -> Spec.spec_name handler.spec);
                   description = entry.Search.source_description;
                 }
           | None -> None)
  in
  {
    tool_name = Spec.plain Search.tool_search_tool_name;
    spec =
      Codex_extra_tools.create_tool_search_tool sources
        Search.tool_search_default_limit source_listing;
    supports_parallel_tool_calls = true;
    handle =
      (fun payload ->
        let arguments =
          match payload with
          | Tool_search_payload { arguments } -> Some arguments
          | Function_payload { arguments } -> Some arguments
          | Custom_payload _ -> None
        in
        match arguments with
        | None ->
            Error Search.tool_search_unsupported_payload_message
        | Some arguments -> (
            match run_tool_search_on_registry registry arguments with
            | Error e -> Error e
            | Ok loadable_specs ->
                Ok
                  {
                    text =
                      Json.to_string (loadable_specs_to_json loadable_specs);
                    success = Some true;
                  }));
  }

let register_tool_search registry ~source_listing =
  register_trusted_with_exposure registry
    (tool_search_handler registry ~source_listing)
    Direct
