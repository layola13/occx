(* Code-mode tool semantics (tools side): exec/wait handlers,
   cell lifecycle, dispatch broker/delegate, and the JS
   runtime surface.
   Upstream: core/src/tools/code_mode/{mod,delegate,
   execute_handler,wait_handler,tool_definitions}.rs,
   code-mode-protocol/src/{lib,runtime,session,description}.rs
   (ExecuteRequest/WaitRequest/TerminateRequest/RuntimeResponse,
   CodeModeSession/Delegate traits, parse_exec_source pragma,
   ToolDefinition, helper surface), tools/src/code_mode.rs
   (collect_code_mode_tool_definitions). Specs stay in
   codex_code_mode_tools.ml; output header/response adapter/
   telemetry shapes in codex_tool_lifecycle_analytics_surface.ml.
   The JS engine itself (V8 isolate / codex-code-mode-host)
   is NOT run here, per task instruction and AGENTS.md (no
   new JS hosts): the runtime surface is transcribed as
   types, the helper catalog, store/load semantics and the
   session trait shape; cell execution enters through the
   [session] injection record, and every ordering / gating /
   error-wording decision around it is real logic here.
   ococ reuse: none — ococ code mode is a legacy JS host
   (AGENTS.md: to be removed, not extended). *)

module Json = Codex_json
module Spec = Codex_tool_spec
module Registry = Codex_registry
module Surface = Codex_tool_lifecycle_analytics_surface
module Tools = Codex_code_mode_tools

let public_tool_name = Tools.public_tool_name
let wait_tool_name = Tools.wait_tool_name
let default_exec_yield_time_ms = 10_000
let default_wait_yield_time_ms = 10_000
let default_max_output_tokens_per_exec_call = 10_000
let code_mode_pragma_prefix = "// @exec:"
let max_js_safe_integer = 9_007_199_254_740_991

let is_exec_tool_name (tool_name : Spec.tool_name) =
  Spec.is_default_namespace tool_name && tool_name.Spec.name = public_tool_name

let is_code_mode_nested_tool name =
  name <> public_tool_name && name <> wait_tool_name

(* ---- parse_exec_source (description.rs) ---- *)

type parsed_exec_source = {
  code : string;
  yield_time_ms : int option;
  max_output_tokens : int option;
}

let parse_exec_source input =
  if String.trim input = "" then
    Error
      "exec expects raw JavaScript source text (non-empty). Provide JS only, \
       optionally with first-line `// @exec: {\"yield_time_ms\": 10000, \
       \"max_output_tokens\": 1000}`."
  else
    let first_line, rest =
      match String.index_opt input '\n' with
      | Some index ->
          ( String.sub input 0 index,
            String.sub input (index + 1) (String.length input - index - 1) )
      | None -> (input, "")
    in
    let trimmed =
      let rec strip i =
        if i < String.length first_line
           && (first_line.[i] = ' ' || first_line.[i] = '\t')
        then strip (i + 1)
        else i
      in
      let start = strip 0 in
      String.sub first_line start (String.length first_line - start)
    in
    let prefix = code_mode_pragma_prefix in
    if
      String.length trimmed < String.length prefix
      || String.sub trimmed 0 (String.length prefix) <> prefix
    then Ok { code = input; yield_time_ms = None; max_output_tokens = None }
    else if String.trim rest = "" then
      Error "exec pragma must be followed by JavaScript source on subsequent lines"
    else
      let directive =
        String.trim
          (String.sub trimmed (String.length prefix)
             (String.length trimmed - String.length prefix))
      in
      if directive = "" then
        Error
          "exec pragma must be a JSON object with supported fields \
           `yield_time_ms` and `max_output_tokens`"
      else
        match Json.of_string directive with
        | Error err ->
            Error
              (Printf.sprintf
                 "exec pragma must be valid JSON with supported fields \
                  `yield_time_ms` and `max_output_tokens`: %s"
                 err)
        | Ok (Json.Object fields) -> (
            match
              List.find_opt
                (fun (name, _) ->
                  name <> "yield_time_ms" && name <> "max_output_tokens")
                fields
            with
            | Some (name, _) ->
                Error
                  (Printf.sprintf
                     "exec pragma only supports `yield_time_ms` and \
                      `max_output_tokens`; got `%s`"
                     name)
            | None ->
                let field name =
                  match List.assoc_opt name fields with
                  | None | Some Json.Null -> Ok None
                  | Some (Json.Int value) when value >= 0 ->
                      if value > max_js_safe_integer then
                        Error
                          (Printf.sprintf
                             "exec pragma field `%s` must be a non-negative \
                              safe integer"
                             name)
                      else Ok (Some value)
                  | Some _ ->
                      Error
                        (Printf.sprintf
                           "exec pragma fields `yield_time_ms` and \
                            `max_output_tokens` must be non-negative safe \
                            integers: invalid type for field `%s`"
                           name)
                in
                (match (field "yield_time_ms", field "max_output_tokens") with
                 | Ok yield_time_ms, Ok max_output_tokens ->
                     Ok { code = rest; yield_time_ms; max_output_tokens }
                 | Error e, _ | _, Error e -> Error e))
        | Ok _ ->
            Error
              "exec pragma must be a JSON object with supported fields \
               `yield_time_ms` and `max_output_tokens`"

(* ---- tool definitions (description.rs / tools code_mode) ---- *)

type tool_kind = Function_kind | Freeform_kind

let tool_kind_to_string = function
  | Function_kind -> "function"
  | Freeform_kind -> "freeform"

type tool_definition = {
  name : string;
  tool_name : Spec.tool_name;
  description : string;
  kind : tool_kind;
  signature : string option;
  input_schema : Json.t option;
  (* internal rendering budget, never serialized *)
  input_schema_max_bytes : int option;
  output_schema : Json.t option;
}

let tool_definition_to_json definition =
  Json.Object
    (( "name", Json.String definition.name )
    :: ("description", Json.String definition.description)
    :: ("kind", Json.String (tool_kind_to_string definition.kind))
    :: (match definition.signature with
        | None -> []
        | Some signature -> [ ("signature", Json.String signature) ])
    @ [
        ( "input_schema",
          match definition.input_schema with
          | None -> Json.Null
          | Some schema -> schema );
        ( "output_schema",
          match definition.output_schema with
          | None -> Json.Null
          | Some schema -> schema );
      ])

let normalize_code_mode_identifier =
  Codex_json_schema_typescript_body.normalize_code_mode_identifier

type catalog_format = Legacy | Structured

type schema_options = {
  input_schema_max_bytes : int option;
  composition : Codex_json_schema_typescript_body.schema_composition;
}

let default_schema_options =
  {
    input_schema_max_bytes = None;
    composition = Codex_json_schema_typescript_body.Legacy;
  }

(* effective_input_schema_max_bytes (tools/src/code_mode.rs):
   the larger of the default, code-mode and MCP budgets *)
let effective_input_schema_max_bytes mcp_max_bytes code_mode_max_bytes =
  max
    Codex_json_schema_typescript_body.default_input_schema_max_bytes
    (max (Option.value code_mode_max_bytes ~default:0)
       (Option.value mcp_max_bytes ~default:0))

let tool_search_guidance =
  "Use `await tools.tool_search({query: \"...\", limit: 8})` for \
   BM25-ranked discovery of deferred tools (up to `limit` matches; 8 by \
   default). It returns `{tools: [{name, description}]}` with callable \
   names and full TypeScript declarations. Print results with `text()` \
   and inspect unfamiliar declarations before calling \
   `tools[result.name](arguments)` in a later execution."

let code_mode_schema_options ~input_schema_max_bytes
    ~schema_composition_feature =
  {
    input_schema_max_bytes;
    composition =
      (if schema_composition_feature then
         Codex_json_schema_typescript_body.Intersect_siblings
       else Codex_json_schema_typescript_body.Legacy);
  }

(* collect_code_mode_tool_definitions over specs: flatten
   namespaces, drop exec/wait themselves, sort + dedup by
   code-mode name (first wins after sort) *)
let definitions_for_spec_with_options options spec : tool_definition list =
  let budget =
    Some
      (effective_input_schema_max_bytes None options.input_schema_max_bytes)
  in
  match spec with
  | Spec.Function tool ->
      [
        {
          name = tool.Spec.name;
          tool_name = Spec.plain tool.Spec.name;
          description = tool.Spec.description;
          kind = Function_kind;
          signature = None;
          input_schema = Some (Spec.schema_to_json tool.Spec.parameters);
          input_schema_max_bytes = budget;
          output_schema = tool.Spec.output_schema;
        };
      ]
  | Spec.Freeform tool ->
      [
        {
          name = tool.Spec.name;
          tool_name = Spec.plain tool.Spec.name;
          description = tool.Spec.description;
          kind = Freeform_kind;
          signature = None;
          input_schema = None;
          input_schema_max_bytes = None;
          output_schema = None;
        };
      ]
  | Spec.Namespace namespace ->
      List.map
        (function
          | Spec.Namespace_function tool ->
              let tool_name =
                Spec.namespaced namespace.Spec.name tool.Spec.name
              in
              {
                name = Tools.code_mode_name_for_tool_name tool_name;
                tool_name;
                description = tool.Spec.description;
                kind = Function_kind;
                signature = None;
                input_schema = Some (Spec.schema_to_json tool.Spec.parameters);
                input_schema_max_bytes = budget;
                output_schema = tool.Spec.output_schema;
              }
          | Spec.Namespace_custom tool ->
              let tool_name =
                Spec.namespaced namespace.Spec.name tool.Spec.name
              in
              {
                name = Tools.code_mode_name_for_tool_name tool_name;
                tool_name;
                description = tool.Spec.description;
                kind = Freeform_kind;
                signature = None;
                input_schema = None;
                input_schema_max_bytes = None;
                output_schema = None;
              })
        namespace.Spec.tools
  | Spec.Tool_search { parameters; _ } ->
      [
        {
          name = Spec.tool_search_tool_name;
          tool_name = Spec.plain Spec.tool_search_tool_name;
          description = tool_search_guidance;
          kind = Function_kind;
          signature = None;
          input_schema = Some (Spec.schema_to_json parameters);
          input_schema_max_bytes = budget;
          output_schema =
            Some
              (Json.Object
                 [
                   ("type", Json.String "object");
                   ( "properties",
                     Json.Object
                       [
                         ( "tools",
                           Json.Object
                             [
                               ("type", Json.String "array");
                               ( "items",
                                 Json.Object
                                   [
                                     ("type", Json.String "object");
                                     ( "properties",
                                       Json.Object
                                         [
                                           ("name", Json.Object [ ("type", Json.String "string") ]);
                                           ("description", Json.Object [ ("type", Json.String "string") ]);
                                         ] );
                                     ( "required",
                                       Json.Array
                                         [ Json.String "name"; Json.String "description" ] );
                                   ] );
                             ] );
                       ] );
                   ("required", Json.Array [ Json.String "tools" ]);
                 ]);
        };
      ]
  | Spec.Web_search _ -> []

let definitions_for_spec spec =
  definitions_for_spec_with_options default_schema_options spec

let sort_dedup_definitions definitions =
  let sorted =
    List.stable_sort
      (fun left right -> String.compare left.name right.name)
      definitions
  in
  let rec dedup acc = function
    | [] -> List.rev acc
    | definition :: rest ->
        if List.exists (fun kept -> kept.name = definition.name) acc then
          dedup acc rest
        else dedup (definition :: acc) rest
  in
  dedup [] sorted

(* mcp_structured_content_schema (description.rs): an output
   schema shaped like CallToolResult exposes structuredContent *)
let mcp_structured_content_schema output_schema =
  let object_member name value =
    match Json.member name value with
    | Some (Json.Object _ as member) -> Some member
    | _ -> None
  in
  let type_is expected value =
    Json.member "type" value = Some (Json.String expected)
  in
  match output_schema with
  | None -> None
  | Some schema -> (
      match object_member "properties" schema with
      | None -> None
      | Some properties -> (
          match object_member "content" properties with
          | Some content when type_is "array" content -> (
              let items_ok =
                match object_member "items" content with
                | Some items -> type_is "object" items
                | None -> false
              in
              let flag_ok name expected =
                match object_member name properties with
                | Some flag -> type_is expected flag
                | None -> false
              in
              if
                items_ok && flag_ok "isError" "boolean"
                && flag_ok "_meta" "object"
              then
                Some
                  (match Json.member "structuredContent" properties with
                   | Some structured -> structured
                   | None -> Json.Bool true)
              else None)
          | _ -> None))

let render_method_signature tool_name input_name input_type output_type =
  Printf.sprintf "%s(%s: %s): Promise<%s>;"
    (normalize_code_mode_identifier tool_name)
    input_name input_type output_type

(* render_code_mode_signature (description.rs) *)
let render_code_mode_signature definition composition =
  let module Ts = Codex_json_schema_typescript_body in
  let input_name =
    match definition.kind with
    | Function_kind -> "args"
    | Freeform_kind -> "input"
  in
  let input_type =
    match definition.kind with
    | Function_kind -> (
        match definition.input_schema with
        | Some schema ->
            Ts.render_json_schema_to_typescript_with_budget schema
              (Option.value definition.input_schema_max_bytes
                 ~default:Ts.default_input_schema_max_bytes)
              composition ~show_numeric_bounds:true
        | None -> "unknown")
    | Freeform_kind -> "string"
  in
  let render_output schema =
    Ts.render_json_schema_to_typescript_with_budget schema
      Ts.default_input_schema_max_bytes composition
      ~show_numeric_bounds:false
  in
  let output_type =
    match mcp_structured_content_schema definition.output_schema with
    | Some structured ->
        let structured_type = render_output structured in
        if structured_type = "unknown" then "CallToolResult"
        else Printf.sprintf "CallToolResult<%s>" structured_type
    | None -> (
        match definition.output_schema with
        | Some schema -> render_output schema
        | None -> "unknown")
  in
  render_method_signature definition.name input_name input_type output_type

let declaration_header = "\n\nexec tool declaration:\n```ts\ndeclare const tools: "

let render_description_with_signature description signature =
  Printf.sprintf "%s%s{ %s };\n```" description declaration_header signature

(* render_code_mode_sample (description.rs) *)
let render_code_mode_sample description tool_name input_name input_type
    output_type =
  render_description_with_signature description
    (render_method_signature tool_name input_name input_type output_type)

let render_code_mode_sample_for_definition definition composition =
  render_description_with_signature definition.description
    (render_code_mode_signature definition composition)

(* augment_tool_definition (description.rs): exec itself is
   never augmented *)
let augment_tool_definition definition composition =
  if definition.name <> public_tool_name then
    {
      definition with
      description =
        render_code_mode_sample_for_definition definition composition;
    }
  else definition

type enabled_tool_metadata = {
  metadata_signature : string option;
  metadata_tool_name : Spec.tool_name;
  global_name : string;
  namespace_instructions : string option;
  metadata_description : string;
  metadata_kind : tool_kind;
}

let enabled_tool_metadata definition =
  {
    metadata_signature = definition.signature;
    metadata_tool_name = definition.tool_name;
    global_name = normalize_code_mode_identifier definition.name;
    namespace_instructions = None;
    metadata_description = definition.description;
    metadata_kind = definition.kind;
  }

(* collect_code_mode_tool_definitions (tools/src/code_mode.rs):
   Legacy embeds the declaration in the description, Structured
   carries it as the signature field *)
let collect_code_mode_tool_definitions_with_options specs options
    catalog_format =
  specs
  |> List.concat_map (definitions_for_spec_with_options options)
  |> List.filter (fun definition -> is_code_mode_nested_tool definition.name)
  |> List.map (fun definition ->
         match catalog_format with
         | Legacy -> augment_tool_definition definition options.composition
         | Structured ->
             {
               definition with
               signature =
                 Some
                   (render_code_mode_signature definition
                      options.composition);
             })
  |> sort_dedup_definitions

(* collect_code_mode_exec_prompt_tool_definitions: no
   augmentation, the exec prompt renders samples itself *)
let collect_code_mode_exec_prompt_tool_definitions specs options =
  specs
  |> List.concat_map (definitions_for_spec_with_options options)
  |> List.filter (fun definition -> is_code_mode_nested_tool definition.name)
  |> sort_dedup_definitions

let collect_code_mode_tool_definitions specs =
  collect_code_mode_tool_definitions_with_options specs
    default_schema_options Legacy

(* prepare_code_mode_tool_definitions: cached definitions stay
   borrowed; rendered schemas are dropped after augmentation *)
let prepare_definitions (definitions : tool_definition list) : tool_definition list =
  List.map
    (fun (definition : tool_definition) ->
      { definition with input_schema = None; output_schema = None })
    definitions

(* description_with_instructions: namespace guidance splices
   before the declaration block *)
let split_tool_declaration description signature =
  match signature with
  | Some _ -> (description, "")
  | None ->
      let header = declaration_header in
      let rec find_last i found =
        if i + String.length header > String.length description then found
        else
          find_last (i + 1)
            (if String.sub description i (String.length header) = header
             then Some i
             else found)
      in
      (match find_last 0 None with
       | Some index ->
           ( String.sub description 0 index,
             String.sub description index
               (String.length description - index) )
       | None -> (description, ""))

let description_with_instructions description signature instructions =
  let text, declaration = split_tool_declaration description signature in
  Printf.sprintf "%s\n\n%s%s" text instructions declaration

(* namespace_instructions sharing (execute_handler::new): only
   identical trimmed text per namespace is shared *)
let shared_namespace_instructions specs =
  let shared = ref [] in
  List.iter
    (fun spec ->
      match spec with
      | Spec.Namespace namespace ->
          let instructions = String.trim namespace.Spec.description in
          (match List.assoc_opt namespace.Spec.name !shared with
           | None ->
               shared :=
                 (namespace.Spec.name, Some instructions) :: !shared
           | Some (Some existing) when existing <> instructions ->
               shared :=
                 (namespace.Spec.name, None)
                 :: List.remove_assoc namespace.Spec.name !shared
           | Some _ -> ())
      | _ -> ())
    specs;
  List.filter_map
    (fun (name, text) ->
      match text with
      | Some text when text <> "" -> Some (name, text)
      | _ -> None)
    !shared

(* ---- runtime protocol (runtime.rs / session.rs) ---- *)

type cell_id = string

type execute_request = {
  tool_call_id : string;
  enabled_tools : tool_definition list;
  namespace_instructions : (string * string) list;
  source : string;
  yield_time_ms : int option;
  max_output_tokens : int option;
}

type wait_request = {
  cell_id : cell_id;
  yield_time_ms : int;
  max_output_tokens : int option;
}

type terminate_request = {
  cell_id : cell_id;
  max_output_tokens : int option;
}

type content_item = Surface.code_mode_content_item

type runtime_response =
  | Yielded of {
      cell_id : cell_id;
      content_items : content_item list;
      host_duration_seconds : float option;
    }
  | Terminated of {
      cell_id : cell_id;
      content_items : content_item list;
      host_duration_seconds : float option;
    }
  | Result of {
      cell_id : cell_id;
      content_items : content_item list;
      error_text : string option;
      result_buffered_for_seconds : float;
      host_duration_seconds : float option;
    }

let response_cell_id = function
  | Yielded { cell_id; _ } | Terminated { cell_id; _ } | Result { cell_id; _ } ->
      cell_id

let response_host_duration = function
  | Yielded { host_duration_seconds; _ }
  | Terminated { host_duration_seconds; _ }
  | Result { host_duration_seconds; _ } ->
      host_duration_seconds

let response_with_host_duration response duration =
  match response with
  | Yielded fields ->
      Yielded { fields with host_duration_seconds = Some duration }
  | Terminated fields ->
      Terminated { fields with host_duration_seconds = Some duration }
  | Result fields -> Result { fields with host_duration_seconds = Some duration }

let missing_host_duration_message =
  "code-mode response is missing host duration"

type wait_outcome =
  | Live_cell of runtime_response
  | Missing_cell of runtime_response

let wait_outcome_response = function
  | Live_cell response | Missing_cell response -> response

let wait_outcome_result_buffered_for = function
  | Live_cell (Result { result_buffered_for_seconds; _ }) ->
      Some result_buffered_for_seconds
  | Live_cell _ | Missing_cell _ -> None

(* CodeModeToolResult *)
type tool_result = Json_result of Json.t | Mcp_result of Json.t

let tool_result_into_json = function
  | Json_result value | Mcp_result value -> value

type nested_tool_call = {
  cell_id : cell_id;
  runtime_tool_call_id : string;
  tool_name : Spec.tool_name;
  tool_kind : tool_kind;
  input : Json.t option;
}

type output_truncation = Client_truncation | Server_truncation

type session_options = {
  max_yield_time_ms : int option;
  max_heap_size_bytes : int option;
  output_truncation : output_truncation;
  heartbeat_interval_s : int;
}

let default_session_options =
  {
    max_yield_time_ms = None;
    max_heap_size_bytes = None;
    output_truncation = Client_truncation;
    heartbeat_interval_s = 0;
  }

(* CodeModeSession trait shape: the host line implements this;
   no JS runs in this library *)
type session = {
  output_truncation : output_truncation;
  execute :
    execute_request ->
    delegate:(nested_tool_call -> (tool_result, string) result) ->
    notify:(call_id:string -> cell_id:cell_id -> text:string -> (unit, string) result) ->
    (cell_id * (unit -> (runtime_response, string) result), string) result;
  wait : wait_request -> (wait_outcome, string) result;
  terminate : terminate_request -> (wait_outcome, string) result;
  shutdown : unit -> (unit, string) result;
}

(* NoopCodeModeSessionDelegate *)
let noop_invoke_tool _call = Error "code mode nested tools are unavailable"
let noop_notify ~call_id:_ ~cell_id:_ ~text:_ = Ok ()

(* provider defaults: resource limits / server truncation are
   opt-in capabilities with upstream error wording *)
let provider_create_session_with_limits ~limits ~create_session =
  if limits = (None, None) then create_session ()
  else Error "code-mode session provider does not support resource limits"

let provider_create_session_with_options ~(options : session_options) ~create_session =
  match options.output_truncation with
  | Client_truncation ->
      provider_create_session_with_limits
        ~limits:(options.max_yield_time_ms, options.max_heap_size_bytes)
        ~create_session
  | Server_truncation ->
      Error "code-mode session provider does not support server output truncation"

(* ---- JS runtime surface (description.rs helpers) ---- *)

type js_helper = {
  helper_name : string;
  helper_signature : string;
  helper_description : string;
}

let js_helpers =
  [
    {
      helper_name = "exit";
      helper_signature = "exit()";
      helper_description =
        "Immediately ends the current script successfully (like an early \
         return from the top level).";
    };
    {
      helper_name = "text";
      helper_signature = "text(value: string | number | boolean | undefined | null)";
      helper_description =
        "Appends a text item. Non-string values are stringified with \
         JSON.stringify(...) when possible.";
    };
    {
      helper_name = "image";
      helper_signature =
        "image(imageUrlOrItem: string | { image_url: string } | \
         ImageContent)";
      helper_description =
        "Appends an image item. `image_url` should be a base64-encoded \
         `data:` URL.";
    };
    {
      helper_name = "audio";
      helper_signature =
        "audio(audioUrlOrItem: string | { audio_url: string } | \
         AudioContent)";
      helper_description =
        "Appends an audio item. `audio_url` should be a base64-encoded \
         `data:` URL.";
    };
    {
      helper_name = "generatedImage";
      helper_signature =
        "generatedImage(result: { image_url: string; output_hint?: string })";
      helper_description =
        "Appends an image-generation result and its optional output hint. \
         HTTP(S) URLs are not supported.";
    };
    {
      helper_name = "store";
      helper_signature = "store(key: string, value: any)";
      helper_description =
        "stores a serializable value under a string key for later `exec` \
         calls in the same session.";
    };
    {
      helper_name = "load";
      helper_signature = "load(key: string)";
      helper_description =
        "returns the stored value for a string key, or `undefined` if it \
         is missing.";
    };
    {
      helper_name = "notify";
      helper_signature = "notify(value: string | number | boolean | undefined | null)";
      helper_description =
        "immediately injects an extra `custom_tool_call_output` for the \
         current `exec` call. Values are stringified like `text(...)`.";
    };
    {
      helper_name = "setTimeout";
      helper_signature = "setTimeout(callback: () => void, delayMs?: number)";
      helper_description =
        "schedules a callback to run later and returns a timeout id. \
         Pending timeouts do not keep `exec` alive by themselves.";
    };
    {
      helper_name = "clearTimeout";
      helper_signature = "clearTimeout(timeoutId?: number)";
      helper_description = "cancels a timeout created by `setTimeout`.";
    };
    {
      helper_name = "yield_control";
      helper_signature = "yield_control()";
      helper_description =
        "yields the accumulated output to the model immediately while the \
         script keeps running.";
    };
    {
      helper_name = "ALL_TOOLS";
      helper_signature = "ALL_TOOLS";
      helper_description =
        "metadata for the enabled nested tools as `{ name, description }` \
         entries.";
    };
    {
      helper_name = "tools";
      helper_signature = "tools.<name>(input)";
      helper_description =
        "All nested tools are available on the global `tools` object. Tool \
         names are exposed as normalized JavaScript identifiers.";
    };
  ]

let exec_description_intro =
  "Run JavaScript code to orchestrate/compose tool calls\n\
   - Evaluates the provided JavaScript code in a fresh V8 isolate as an \
   async module.\n\
   - All nested tools are available on the global `tools` object, for \
   example `await tools.exec_command(...)`. Tool names are exposed as \
   normalized JavaScript identifiers, for example `await \
   tools.mcp__ologs__get_profile(...)`."

(* store/load: values shared by cells in one session, isolated
   across sessions; only serializable values may be stored *)
type value_store = (string, Json.t) Hashtbl.t

let create_value_store () : value_store = Hashtbl.create 16
let store_value store key value = Hashtbl.replace store key value
let load_value store key = Hashtbl.find_opt store key

(* text()/notify() stringification *)
let stringify_helper_value = function
  | Json.String text -> text
  | Json.Null -> "null"
  | value -> Json.to_string value

(* ---- dispatch broker (delegate.rs) ---- *)

type yielded_cell = {
  call_id : string;
  cell_id : cell_id;
  mutable collected : bool;
}

type dispatch_gate = {
  mutable ready : bool;
  mutable yielded : yielded_cell option;
  mutable originating_call : string option;
}

type broker = {
  gates : (cell_id, dispatch_gate) Hashtbl.t;
  mutable finished_cells : cell_id list;
}

let create_broker () = { gates = Hashtbl.create 8; finished_cells = [] }

let gate_for broker cell_id =
  match Hashtbl.find_opt broker.gates cell_id with
  | Some gate -> gate
  | None ->
      let gate = { ready = false; yielded = None; originating_call = None } in
      Hashtbl.replace broker.gates cell_id gate;
      gate

(* mark_cell_ready_for_dispatch: returns the starting guard;
   dropping it without record_yield closes dispatch *)
type starting_cell = {
  broker : broker;
  cell_id : cell_id;
  mutable handed_off : bool;
}

let close_cell broker cell_id =
  Hashtbl.remove broker.gates cell_id;
  broker.finished_cells <- cell_id :: broker.finished_cells

let mark_cell_ready_for_dispatch broker cell_id originating_call =
  let gate = gate_for broker cell_id in
  gate.originating_call <- originating_call;
  gate.ready <- true;
  { broker; cell_id; handed_off = false }

let record_yield starting ~call_id =
  let cell = { call_id; cell_id = starting.cell_id; collected = false } in
  match Hashtbl.find_opt starting.broker.gates starting.cell_id with
  | Some gate when gate.ready ->
      gate.yielded <- Some cell;
      starting.handed_off <- true;
      Some cell
  | _ -> None

let drop_starting_cell starting =
  if not starting.handed_off then close_cell starting.broker starting.cell_id

let cell_originating_call broker cell_id =
  match Hashtbl.find_opt broker.gates cell_id with
  | Some gate -> gate.originating_call
  | None -> None

let yielded_cell broker cell_id =
  match Hashtbl.find_opt broker.gates cell_id with
  | Some gate -> gate.yielded
  | None -> None

let active_cell_ids broker =
  Hashtbl.fold (fun cell_id _ acc -> cell_id :: acc) broker.gates []

(* wait_until_cell_ready_for_dispatch outcome *)
let dispatch_admission broker cell_id ~cancelled =
  if cancelled then Error Surface.Cancelled
  else
    match Hashtbl.find_opt broker.gates cell_id with
    | Some gate when gate.ready -> Ok ()
    | _ -> Error Surface.Cell_closed

let remove_dispatch_gate broker cell_id =
  match Hashtbl.find_opt broker.gates cell_id with
  | Some gate when not gate.ready -> Hashtbl.remove broker.gates cell_id
  | _ -> ()

(* ---- nested tool dispatch (mod.rs submit_nested_tool) ---- *)

let build_nested_tool_payload tool_kind tool_name input =
  match tool_kind with
  | Function_kind -> (
      match input with
      | None -> Ok (Registry.Function_payload { arguments = "{}" })
      | Some (Json.Object _ as value) ->
          Ok (Registry.Function_payload { arguments = Json.to_string value })
      | Some _ ->
          Error
            (Printf.sprintf "tool `%s` expects a JSON object for arguments"
               (Spec.tool_name_to_string tool_name)))
  | Freeform_kind -> (
      match input with
      | Some (Json.String input) -> Ok (Registry.Custom_payload { input })
      | _ ->
          Error
            (Printf.sprintf "tool `%s` expects a string input"
               (Spec.tool_name_to_string tool_name)))

type nested_dispatch_host = {
  dispatch :
    tool_name:Spec.tool_name ->
    payload:Registry.tool_payload ->
    source:Registry.tool_call_source ->
    (tool_result * bool (* was_aborted *), Registry.function_call_error) result;
  dedup_mcp_result : bool;
}

let submit_nested_tool host (call : nested_tool_call) =
  let tool_name = Spec.with_default_namespace call.tool_name in
  if is_exec_tool_name tool_name then
    Error
      (Registry.Respond_to_model
         (Printf.sprintf "%s cannot invoke itself" public_tool_name))
  else
    match build_nested_tool_payload call.tool_kind tool_name call.input with
    | Error message -> Error (Registry.Respond_to_model message)
    | Ok payload -> (
        let is_write_stdin =
          Spec.is_default_namespace tool_name
          && tool_name.Spec.name = "write_stdin"
        in
        match
          host.dispatch ~tool_name ~payload
            ~source:Registry.Code_mode_source
        with
        | Error _ as e -> e
        | Ok (result, was_aborted) -> (
            match result with
            | Json_result (Json.String message)
              when is_write_stdin && was_aborted ->
                (* a surviving cell must not treat the abort
                   message as a successful write *)
                Error (Registry.Respond_to_model message)
            | Mcp_result value when not host.dedup_mcp_result ->
                Ok (Json_result value)
            | result -> Ok result))

(* ---- service (mod.rs CodeModeService) ---- *)

type service = {
  mutable session : session option;
  create_session : unit -> (session, string) result;
  availability : (unit, string) result;
  broker : broker;
  default_exec_yield_time_ms : int;
  heartbeat_interval_s : int;
  mutable shutdown_requested : bool;
  mutable unavailable_warning_emitted : bool;
  mutable executed : bool;
}

let create_service ~create_session ~availability ~default_exec_yield_time_ms
    ~heartbeat_interval_s =
  {
    session = None;
    create_session;
    availability;
    broker = create_broker ();
    default_exec_yield_time_ms;
    heartbeat_interval_s;
    shutdown_requested = false;
    unavailable_warning_emitted = false;
    executed = false;
  }

let service_has_executed service = service.executed
let service_is_available service = service.availability = Ok ()

let take_unavailable_warning service tool_mode =
  match service.availability with
  | Ok () -> None
  | Error error ->
      if service.unavailable_warning_emitted then None
      else begin
        service.unavailable_warning_emitted <- true;
        let behavior =
          match tool_mode with
          | Surface.Mode_direct -> "Falling back to direct tools"
          | Surface.Mode_code_mode | Surface.Mode_code_mode_only ->
              "Code mode will fail closed"
        in
        Some
          (Printf.sprintf
             "Code Mode is unavailable because %s. %s; enable \
              `features.code_mode_host` and install `codex-code-mode-host`."
             error behavior)
      end

let service_output_truncation service =
  match service.session with
  | Some session -> session.output_truncation
  | None -> Client_truncation

let service_session service =
  if service.shutdown_requested then
    Error "code mode session is shutting down"
  else
    match service.session with
    | Some session -> Ok session
    | None -> (
        match service.create_session () with
        | Error _ as e -> e
        | Ok session ->
            if service.shutdown_requested then begin
              ignore (session.shutdown ());
              Error "code mode session is shutting down"
            end
            else begin
              service.session <- Some session;
              Ok session
            end)

let service_execute service (request : execute_request) ~delegate ~notify =
  let request =
    match request.yield_time_ms with
    | Some _ -> request
    | None ->
        { request with yield_time_ms = Some service.default_exec_yield_time_ms }
  in
  match service_session service with
  | Error _ as e -> e
  | Ok session ->
      service.executed <- true;
      session.execute request ~delegate ~notify

let service_wait service request =
  match service_session service with
  | Error _ as e -> e
  | Ok session -> session.wait request

let service_terminate service request =
  match service_session service with
  | Error _ as e -> e
  | Ok session -> session.terminate request

let service_interrupt_active_cells service =
  match service.session with
  | None -> ()
  | Some session ->
      List.iter
        (fun cell_id ->
          match
            session.terminate { cell_id; max_output_tokens = None }
          with
          | Ok _ -> close_cell service.broker cell_id
          | Error _ -> ())
        (active_cell_ids service.broker)

let service_shutdown service =
  service.shutdown_requested <- true;
  match service.session with
  | Some session -> session.shutdown ()
  | None -> Ok ()

let finish_cell_dispatch service cell_id = close_cell service.broker cell_id

(* ---- runtime response handling (mod.rs) ---- *)

let format_script_status = function
  | Yielded { cell_id; _ } ->
      Printf.sprintf "Script running with cell ID %s" cell_id
  | Terminated _ -> "Script terminated"
  | Result { error_text = None; _ } -> "Script completed"
  | Result { error_text = Some _; _ } -> "Script failed"

type tool_output = {
  status : string;
  content_items : content_item list;
  success : bool;
  wall_time_seconds : float;
  host_duration_seconds : float option;
}

let handle_runtime_response ~output_truncation ~max_output_tokens:_
    ~wall_time_seconds ~show_cell_overhead response =
  let status = format_script_status response in
  let host_duration =
    if show_cell_overhead then response_host_duration response else None
  in
  let content_items, error_text =
    match response with
    | Yielded { content_items; _ } | Terminated { content_items; _ } ->
        (content_items, None)
    | Result { content_items; error_text; _ } -> (content_items, error_text)
  in
  let success = error_text = None in
  let content_items =
    match (output_truncation, error_text) with
    | Client_truncation, Some error_text ->
        content_items
        @ [ Surface.Cm_input_text { text = "Script error:\n" ^ error_text } ]
    | _ -> content_items
  in
  {
    status;
    content_items;
    success;
    wall_time_seconds;
    host_duration_seconds = host_duration;
  }

let tool_output_text output =
  let header =
    match output.host_duration_seconds with
    | Some host_duration ->
        Surface.code_mode_output_header_with_overhead ~status:output.status
          ~handler_duration_ms:
            (int_of_float (output.wall_time_seconds *. 1000.0))
          ~host_duration_seconds:host_duration
    | None ->
        Surface.code_mode_output_header ~status:output.status
          ~wall_time_seconds:output.wall_time_seconds
  in
  let body =
    output.content_items
    |> List.filter_map (function
         | Surface.Cm_input_text { text } -> Some text
         | _ -> None)
    |> String.concat "\n"
  in
  header ^ body

(* ---- execute handler ---- *)

type execute_handler = {
  spec : Spec.tool_spec;
  nested_specs : Spec.tool_spec list;
  catalog_format : catalog_format;
  namespace_instructions : (string * string) list;
}

let make_execute_handler ~spec ~nested_specs ~catalog_format =
  {
    spec;
    nested_specs;
    catalog_format;
    namespace_instructions = shared_namespace_instructions nested_specs;
  }

let build_request handler ~tool_call_id ~code =
  match parse_exec_source code with
  | Error message -> Error (Registry.Respond_to_model message)
  | Ok args ->
      let enabled_tools =
        handler.nested_specs
        |> List.concat_map (fun spec ->
               let definitions = definitions_for_spec spec in
               let definitions = prepare_definitions definitions in
               match spec with
               | Spec.Namespace namespace
                 when (not
                         (List.mem_assoc namespace.Spec.name
                            handler.namespace_instructions))
                      && String.trim namespace.Spec.description <> "" ->
                   List.map
                     (fun (definition : tool_definition) ->
                       {
                         definition with
                         description =
                           description_with_instructions definition.description
                             definition.signature
                             (String.trim namespace.Spec.description);
                       })
                     definitions
               | _ -> definitions)
        |> List.filter (fun definition ->
               is_code_mode_nested_tool definition.name)
        |> sort_dedup_definitions
      in
      Ok
        {
          tool_call_id;
          enabled_tools;
          namespace_instructions = handler.namespace_instructions;
          source = args.code;
          yield_time_ms = args.yield_time_ms;
          max_output_tokens = args.max_output_tokens;
        }

let execute_handle_call handler service ~call_id ~tool_name ~delegate ~notify
    ~now_seconds ~show_cell_overhead payload =
  match payload with
  | Registry.Custom_payload { input } when is_exec_tool_name tool_name -> (
      match build_request handler ~tool_call_id:call_id ~code:input with
      | Error _ as e -> e
      | Ok request -> (
          let max_output_tokens = request.max_output_tokens in
          let started_at = now_seconds () in
          match service_execute service request ~delegate ~notify with
          | Error message -> Error (Registry.Respond_to_model message)
          | Ok (cell_id, initial_response) ->
              let starting =
                mark_cell_ready_for_dispatch service.broker cell_id
                  (Some call_id)
              in
              (match initial_response () with
               | Error message ->
                   drop_starting_cell starting;
                   Error (Registry.Respond_to_model message)
               | Ok response ->
                   (match response with
                    | Yielded _ ->
                        ignore (record_yield starting ~call_id)
                    | Terminated _ | Result _ ->
                        drop_starting_cell starting);
                   let wall_time =
                     match response_host_duration response with
                     | Some duration -> duration
                     | None -> now_seconds () -. started_at
                   in
                   Ok
                     (handle_runtime_response
                        ~output_truncation:(service_output_truncation service)
                        ~max_output_tokens ~wall_time_seconds:wall_time
                        ~show_cell_overhead response))))
  | _ ->
      Error
        (Registry.Respond_to_model
           (Printf.sprintf "%s expects raw JavaScript source text"
              public_tool_name))

let execute_matches_kind = function
  | Registry.Custom_payload _ -> true
  | _ -> false

(* ---- wait handler ---- *)

type wait_args = {
  cell_id : string;
  yield_time_ms : int;
  max_tokens : int option;
  terminate : bool;
}

let parse_wait_args arguments =
  match Json.of_string arguments with
  | Error err ->
      Error
        (Registry.Respond_to_model
           ("failed to parse function arguments: " ^ err))
  | Ok json -> (
      match Json.member "cell_id" json with
      | Some (Json.String cell_id) ->
          let yield_time_ms =
            match Json.member "yield_time_ms" json with
            | Some (Json.Int value) when value >= 0 -> value
            | _ -> default_wait_yield_time_ms
          in
          let max_tokens =
            match Json.member "max_tokens" json with
            | Some (Json.Int value) when value >= 0 -> Some value
            | _ -> None
          in
          let terminate =
            match Json.member "terminate" json with
            | Some (Json.Bool value) -> value
            | _ -> false
          in
          Ok { cell_id; yield_time_ms; max_tokens; terminate }
      | _ ->
          Error
            (Registry.Respond_to_model
               "failed to parse function arguments: missing field `cell_id`"))

(* wait has no pre/post tool-use hooks upstream *)
let wait_pre_tool_use_payload = None
let wait_post_tool_use_payload = None

let wait_handle_call service ~tool_name ~now_seconds ~show_cell_overhead
    payload =
  match payload with
  | Registry.Function_payload { arguments }
    when Spec.is_default_namespace tool_name
         && tool_name.Spec.name = wait_tool_name -> (
      match parse_wait_args arguments with
      | Error _ as e -> e
      | Ok args -> (
          let started_at = now_seconds () in
          let yielded = yielded_cell service.broker args.cell_id in
          let outcome =
            if args.terminate then
              service_terminate service
                { cell_id = args.cell_id; max_output_tokens = args.max_tokens }
            else
              service_wait service
                {
                  cell_id = args.cell_id;
                  yield_time_ms = args.yield_time_ms;
                  max_output_tokens = args.max_tokens;
                }
          in
          match outcome with
          | Error message -> Error (Registry.Respond_to_model message)
          | Ok outcome ->
              let response = wait_outcome_response outcome in
              (match outcome with
               | Live_cell (Yielded _) -> ()
               | Live_cell _ ->
                   finish_cell_dispatch service (response_cell_id response)
               | Missing_cell _ -> ());
              (match yielded with
               | Some cell
                 when not
                        (match outcome with
                         | Live_cell (Yielded _) -> true
                         | _ -> false) ->
                   cell.collected <- true
               | _ -> ());
              let wall_time =
                match response_host_duration response with
                | Some duration -> duration
                | None -> now_seconds () -. started_at
              in
              Ok
                (handle_runtime_response
                   ~output_truncation:(service_output_truncation service)
                   ~max_output_tokens:args.max_tokens
                   ~wall_time_seconds:wall_time ~show_cell_overhead response)))
  | _ ->
      Error
        (Registry.Respond_to_model
           (Printf.sprintf "%s expects JSON arguments" wait_tool_name))

let registry_handlers handler service ~call_id ~delegate ~notify ~now_seconds
    ~show_cell_overhead =
  let execute_handler : Registry.handler =
    {
      Registry.tool_name = Spec.plain public_tool_name;
      spec = handler.spec;
      supports_parallel_tool_calls = false;
      handle =
        (fun payload ->
          match
            execute_handle_call handler service ~call_id
              ~tool_name:(Spec.plain public_tool_name) ~delegate ~notify
              ~now_seconds ~show_cell_overhead payload
          with
          | Ok output ->
              Ok
                {
                  Registry.text = tool_output_text output;
                  success = Some output.success;
                  content_items = None;
                }
          | Error err -> Error (Registry.function_call_error_to_string err));
    }
  in
  let wait_handler : Registry.handler =
    {
      Registry.tool_name = Spec.plain wait_tool_name;
      spec = Tools.create_wait_tool ();
      supports_parallel_tool_calls = false;
      handle =
        (fun payload ->
          match
            wait_handle_call service ~tool_name:(Spec.plain wait_tool_name)
              ~now_seconds ~show_cell_overhead payload
          with
          | Ok output ->
              Ok
                {
                  Registry.text = tool_output_text output;
                  success = Some output.success;
                  content_items = None;
                }
          | Error err -> Error (Registry.function_call_error_to_string err));
    }
  in
  [ execute_handler; wait_handler ]
