(* Remaining tools-crate surface.  Upstream: tools/src/
   {responses_api,code_mode,request_plugin_install,
   output_schema,image_detail,response_history,tool_config,
   dynamic_tool,mcp_tool}.rs.  Semantic 1:1 transcription;
   completeness round (2026-12-24). *)

module Json = Codex_json
module Spec = Codex_tool_spec
module Mcp = Codex_mcp_tools
module Runtime = Codex_code_mode_runtime
module Ts = Codex_json_schema_typescript_body
module Extra = Codex_plan_view_image_context_tools

(* ---- responses_api.rs conversions ---- *)

let max_serialized_mcp_tool_bytes = 8_000

let tool_definition_to_responses_api_tool (definition : Mcp.tool_definition) :
    Spec.responses_api_tool =
  {
    Spec.name = definition.name;
    description = definition.description;
    strict = false;
    defer_loading = (if definition.defer_loading then Some true else None);
    parameters = definition.input_schema;
    output_schema = definition.output_schema;
  }

let dynamic_tool_to_responses_api_tool tool =
  tool_definition_to_responses_api_tool (Mcp.parse_dynamic_tool tool)

(* mcp_tool_to_responses_api_tool: renamed to the callable
   name, MCP schema budget recorded on the parameters *)
let mcp_tool_to_responses_api_tool (tool_name : Spec.tool_name) info schema_max_bytes =
  let definition =
    Mcp.parse_mcp_tool ?schema_max_bytes info
    |> fun definition -> Mcp.definition_renamed definition tool_name.Spec.name
  in
  let tool = tool_definition_to_responses_api_tool definition in
  {
    tool with
    Spec.parameters =
      {
        tool.Spec.parameters with
        Spec.mcp_input_schema_max_bytes = schema_max_bytes;
      };
  }

let parse_mcp_tool_with_schema_max_bytes info max_bytes =
  Mcp.parse_mcp_tool ~schema_max_bytes:max_bytes info

let mcp_tool_to_deferred_responses_api_tool (tool_name : Spec.tool_name) info =
  Mcp.parse_mcp_tool info
  |> fun definition -> Mcp.definition_renamed definition tool_name.Spec.name
  |> Mcp.definition_into_deferred
  |> tool_definition_to_responses_api_tool

(* agent_plugin_mcp_tool_to_responses_api_tool: a serialized
   declaration over 8_000 bytes falls back to an open object
   schema, unless encrypted arguments make that an error *)
let agent_plugin_mcp_tool_to_responses_api_tool (tool_name : Spec.tool_name) info =
  let declaration =
    Mcp.parse_agent_plugin_mcp_tool info
    |> fun definition -> Mcp.definition_renamed definition tool_name.Spec.name
    |> tool_definition_to_responses_api_tool
  in
  let serialized =
    Json.to_string (Spec.function_tool_to_json declaration)
  in
  if String.length serialized > max_serialized_mcp_tool_bytes then
    if Codex_json_schema.has_encrypted_arguments info.Mcp.input_schema then
      Error "encrypted MCP tool parameters exceed the plugin tool size limit"
    else
      Ok
        {
          declaration with
          Spec.parameters =
            Spec.schema_object [] None (Some (Spec.Additional_bool true));
        }
  else Ok declaration

(* ---- code_mode.rs spec conversion ---- *)

type code_mode_schema_options = Runtime.schema_options

let effective_input_schema_max_bytes =
  Runtime.effective_input_schema_max_bytes

(* CodeModeSchemaOptions::input_schema: restore hinted
   provider constraints the normalized schema dropped *)
let input_schema_with_hints options (parameters : Spec.json_schema) =
  let schema = Spec.schema_to_json parameters in
  let rec update_at_pointer value tokens f =
    match (value, tokens) with
    | Json.Object fields, [] -> f fields
    | Json.Object fields, token :: rest ->
        Json.Object
          (List.map
             (fun (key, child) ->
               if key = token then
                 (key, update_at_pointer child rest f)
               else (key, child))
             fields)
    | Json.Array items, token :: rest -> (
        match int_of_string_opt token with
        | Some index ->
            Json.Array
              (List.mapi
                 (fun i child ->
                   if i = index then update_at_pointer child rest f
                   else child)
                 items)
        | None -> value)
    | _ -> value
  in
  let unescape token =
    let buf = Buffer.create (String.length token) in
    let rec go i =
      if i < String.length token then
        if
          token.[i] = '~' && i + 1 < String.length token
          && token.[i + 1] = '1'
        then begin
          Buffer.add_char buf '/';
          go (i + 2)
        end
        else if
          token.[i] = '~' && i + 1 < String.length token
          && token.[i + 1] = '0'
        then begin
          Buffer.add_char buf '~';
          go (i + 2)
        end
        else begin
          Buffer.add_char buf token.[i];
          go (i + 1)
        end
    in
    go 0;
    Buffer.contents buf
  in
  List.fold_left
    (fun schema hint ->
      let tokens =
        if hint.Spec.hint_path = "" then []
        else
          String.split_on_char '/' hint.Spec.hint_path
          |> List.tl |> List.map unescape
      in
      update_at_pointer schema tokens (fun fields ->
          let fields =
            if
              hint.Spec.hint_inferred_type
              && options.Runtime.composition = Ts.Intersect_siblings
            then List.remove_assoc "type" fields
            else fields
          in
          let fields =
            match hint.Spec.hint_minimum with
            | Some minimum ->
                List.remove_assoc "minimum" fields
                @ [ ("minimum", minimum) ]
            | None -> fields
          in
          let fields =
            match hint.Spec.hint_maximum with
            | Some maximum ->
                List.remove_assoc "maximum" fields
                @ [ ("maximum", maximum) ]
            | None -> fields
          in
          Json.Object fields))
    schema parameters.Spec.code_mode_hints

let definition_for_function_tool options tool_name
    (tool : Spec.responses_api_tool) : Runtime.tool_definition =
  {
    Runtime.name =
      Codex_code_mode_tools.code_mode_name_for_tool_name tool_name;
    tool_name;
    description = tool.Spec.description;
    kind = Runtime.Function_kind;
    signature = None;
    input_schema = Some (input_schema_with_hints options tool.Spec.parameters);
    input_schema_max_bytes =
      Some
        (effective_input_schema_max_bytes
           tool.Spec.parameters.Spec.mcp_input_schema_max_bytes
           options.Runtime.input_schema_max_bytes);
    output_schema = tool.Spec.output_schema;
  }

let definition_for_freeform_tool tool_name (tool : Spec.freeform_tool) :
    Runtime.tool_definition =
  {
    Runtime.name =
      Codex_code_mode_tools.code_mode_name_for_tool_name tool_name;
    tool_name;
    description = tool.Spec.description;
    kind = Runtime.Freeform_kind;
    signature = None;
    input_schema = None;
    input_schema_max_bytes = None;
    output_schema = None;
  }

let code_mode_tool_definitions_for_spec options spec =
  match spec with
  | Spec.Function tool ->
      [ definition_for_function_tool options (Spec.plain tool.Spec.name) tool ]
  | Spec.Freeform tool ->
      [ definition_for_freeform_tool (Spec.plain tool.Spec.name) tool ]
  | Spec.Namespace namespace ->
      List.map
        (function
          | Spec.Namespace_function tool ->
              definition_for_function_tool options
                (Spec.namespaced namespace.Spec.name tool.Spec.name)
                tool
          | Spec.Namespace_custom tool ->
              definition_for_freeform_tool
                (Spec.namespaced namespace.Spec.name tool.Spec.name)
                tool)
        namespace.Spec.tools
  | Spec.Tool_search { parameters; _ } ->
      let definition =
        definition_for_function_tool options
          (Spec.plain Spec.tool_search_tool_name)
          {
            Spec.name = Spec.tool_search_tool_name;
            description = Runtime.tool_search_guidance;
            strict = false;
            defer_loading = None;
            parameters;
            output_schema = None;
          }
      in
      [
        {
          definition with
          Runtime.output_schema =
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
                                           ( "name",
                                             Json.Object
                                               [ ("type", Json.String "string") ] );
                                           ( "description",
                                             Json.Object
                                               [ ("type", Json.String "string") ] );
                                         ] );
                                     ( "required",
                                       Json.Array
                                         [
                                           Json.String "name";
                                           Json.String "description";
                                         ] );
                                   ] );
                             ] );
                       ] );
                   ("required", Json.Array [ Json.String "tools" ]);
                 ]);
        };
      ]
  | Spec.Web_search _ -> []

let tool_spec_to_code_mode_tool_definition spec =
  match
    code_mode_tool_definitions_for_spec Runtime.default_schema_options spec
  with
  | definition :: _
    when Runtime.is_code_mode_nested_tool definition.Runtime.name ->
      Some
        (Runtime.augment_tool_definition definition Ts.Legacy)
  | _ -> None

let collect_code_mode_tool_definitions specs options catalog_format =
  specs
  |> List.concat_map (code_mode_tool_definitions_for_spec options)
  |> List.filter (fun definition ->
         Runtime.is_code_mode_nested_tool definition.Runtime.name)
  |> List.map (fun definition ->
         match catalog_format with
         | Runtime.Legacy ->
             Runtime.augment_tool_definition definition options.Runtime.composition
         | Runtime.Structured ->
             {
               definition with
               Runtime.signature =
                 Some
                   (Runtime.render_code_mode_signature definition
                      options.Runtime.composition);
             })
  |> Runtime.sort_dedup_definitions

let collect_code_mode_exec_prompt_tool_definitions specs options =
  specs
  |> List.concat_map (code_mode_tool_definitions_for_spec options)
  |> List.filter (fun definition ->
         Runtime.is_code_mode_nested_tool definition.Runtime.name)
  |> Runtime.sort_dedup_definitions

(* augment_tool_spec_for_code_mode *)
let augment_tool_spec_for_code_mode spec options =
  let augmented_description spec =
    match code_mode_tool_definitions_for_spec options spec with
    | definition :: _ ->
        Some
          (Runtime.augment_tool_definition definition
             options.Runtime.composition)
            .Runtime.description
    | [] -> None
  in
  match spec with
  | Spec.Function tool -> (
      match augmented_description spec with
      | Some description -> Spec.Function { tool with Spec.description }
      | None -> spec)
  | Spec.Freeform tool -> (
      match augmented_description spec with
      | Some description -> Spec.Freeform { tool with Spec.description }
      | None -> spec)
  | Spec.Namespace namespace ->
      Spec.Namespace
        {
          namespace with
          Spec.tools =
            List.map
              (function
                | Spec.Namespace_function tool ->
                    let definition =
                      definition_for_function_tool options
                        (Spec.namespaced namespace.Spec.name tool.Spec.name)
                        tool
                    in
                    Spec.Namespace_function
                      {
                        tool with
                        Spec.description =
                          (Runtime.augment_tool_definition definition
                             options.Runtime.composition)
                            .Runtime.description;
                      }
                | Spec.Namespace_custom tool ->
                    let definition =
                      definition_for_freeform_tool
                        (Spec.namespaced namespace.Spec.name tool.Spec.name)
                        tool
                    in
                    Spec.Namespace_custom
                      {
                        tool with
                        Spec.description =
                          (Runtime.augment_tool_definition definition
                             options.Runtime.composition)
                            .Runtime.description;
                      })
              namespace.Spec.tools;
        }
  | other -> other

(* ---- request_plugin_install.rs meta / elicitation ---- *)

type request_plugin_install_meta = {
  codex_approval_kind : string;
  persist : string;
  tool_type : Mcp.discoverable_tool_type;
  suggest_type : Mcp.discoverable_tool_action;
  suggest_reason : string;
  tool_id : string;
  tool_name : string;
  suggestion_id : string option;
  install_url : string option;
  remote_plugin_id : string option;
  app_connector_ids : string list option;
}

let discoverable_tool_id = function
  | Mcp.Discoverable_connector connector -> connector.Mcp.id
  | Mcp.Discoverable_plugin plugin -> plugin.Mcp.id

let discoverable_tool_name = function
  | Mcp.Discoverable_connector connector -> connector.Mcp.name
  | Mcp.Discoverable_plugin plugin -> plugin.Mcp.name

let discoverable_tool_install_url = function
  | Mcp.Discoverable_connector connector -> connector.Mcp.install_url
  | Mcp.Discoverable_plugin _ -> None

let build_request_plugin_install_meta suggest_reason tool suggestion_id =
  let tool_type, suggestion_id, remote_plugin_id, app_connector_ids =
    match tool with
    | Mcp.Discoverable_connector _ -> (Mcp.Connector, None, None, None)
    | Mcp.Discoverable_plugin plugin ->
        ( Mcp.Plugin,
          Some suggestion_id,
          plugin.Mcp.remote_plugin_id,
          Some plugin.Mcp.app_connector_ids )
  in
  {
    codex_approval_kind = Mcp.request_plugin_install_approval_kind_value;
    persist = Mcp.request_plugin_install_persist_always_value;
    tool_type;
    suggest_type = Mcp.Install;
    suggest_reason;
    tool_id = discoverable_tool_id tool;
    tool_name = discoverable_tool_name tool;
    suggestion_id;
    install_url = discoverable_tool_install_url tool;
    remote_plugin_id;
    app_connector_ids;
  }

let request_plugin_install_meta_to_json meta =
  let opt_string name = function
    | Some value -> [ (name, Json.String value) ]
    | None -> []
  in
  Json.Object
    ([
       ("codex_approval_kind", Json.String meta.codex_approval_kind);
       ("persist", Json.String meta.persist);
       ( "tool_type",
         Json.String (Mcp.discoverable_tool_type_to_string meta.tool_type) );
       ( "suggest_type",
         Json.String (Mcp.discoverable_tool_action_to_string meta.suggest_type) );
       ("suggest_reason", Json.String meta.suggest_reason);
       ("tool_id", Json.String meta.tool_id);
       ("tool_name", Json.String meta.tool_name);
     ]
    @ opt_string "suggestion_id" meta.suggestion_id
    @ opt_string "install_url" meta.install_url
    @ opt_string "remote_plugin_id" meta.remote_plugin_id
    @
    match meta.app_connector_ids with
    | Some ids ->
        [ ("app_connector_ids", Json.Array (List.map (fun id -> Json.String id) ids)) ]
    | None -> [])

type elicitation_request = {
  meta : Json.t option;
  message : string;
  requested_schema : Json.t;
}

let build_request_plugin_install_elicitation_request suggest_reason tool
    suggestion_id =
  {
    meta =
      Some
        (request_plugin_install_meta_to_json
           (build_request_plugin_install_meta suggest_reason tool
              suggestion_id));
    message = suggest_reason;
    requested_schema =
      Json.Object
        [ ("type", Json.String "object"); ("properties", Json.Object []) ];
  }

let filter_request_plugin_install_discoverable_tools_for_client =
  Mcp.filter_discoverable_tools_for_client

(* ---- output_schema.rs ToolOutputSchema ---- *)

type tool_output_schema =
  | Output_json of Json.t
  | Output_mcp_call_tool_result of (string * Json.t) list option

let tool_output_schema_of_value value = Output_json value

let tool_output_schema_from_mcp_output_schema structured_content =
  Output_mcp_call_tool_result structured_content

let tool_output_schema_to_value = function
  | Output_json schema -> schema
  | Output_mcp_call_tool_result structured_content ->
      Mcp.mcp_call_tool_result_output_schema
        (Json.Object (Option.value structured_content ~default:[]))

let tool_output_schema_into_value = tool_output_schema_to_value

let tool_output_schema_equal left right =
  match (left, right) with
  | Output_json a, Output_json b -> a = b
  | Output_mcp_call_tool_result a, Output_mcp_call_tool_result b -> (
      match (a, b) with
      | Some a, Some b -> a = b
      | None, None -> true
      | Some schema, None | None, Some schema -> schema = [])
  | Output_json a, Output_mcp_call_tool_result _ ->
      a = tool_output_schema_to_value right
  | Output_mcp_call_tool_result _, Output_json b ->
      tool_output_schema_to_value left = b

(* ---- image_detail.rs ---- *)

let default_image_detail = Extra.High

let can_request_original_image_detail ~supports_image_detail_original =
  supports_image_detail_original

type output_content_item =
  | Output_text_item of string
  | Output_image_item of { image_url : string; detail : Extra.image_detail option }

let sanitize_original_image_detail ~can_request_original items =
  if can_request_original then items
  else
    List.map
      (function
        | Output_image_item ({ detail = Some Extra.Original; _ } as image) ->
            Output_image_item { image with detail = Some default_image_detail }
        | item -> item)
      items

(* ---- tool_config.rs ---- *)

let request_user_input_available_modes ~default_mode_feature =
  if default_mode_feature then [ Extra.Default_mode; Extra.Plan_mode ]
  else [ Extra.Plan_mode ]

(* ---- response_history.rs ---- *)

type history_item = {
  role : string;
  is_user_message : bool;
  content : history_content list;
}

and history_content =
  | History_input_text of string
  | History_output_text of string
  | History_other

let retain_tail_from_last_n_user_messages items user_message_count =
  if user_message_count = 0 then []
  else
    let indexed = List.mapi (fun i item -> (i, item)) items in
    let user_indices =
      List.filter_map
        (fun (i, item) -> if item.is_user_message then Some i else None)
        indexed
    in
    match List.rev user_indices with
    | [] -> []
    | latest :: _ ->
        let retained_users =
          user_indices
          |> List.filter (fun i -> i <= latest)
          |> List.rev
          |> List.filteri (fun i _ -> i < user_message_count)
        in
        let earliest =
          match List.rev retained_users with
          | first :: _ -> first
          | [] -> latest
        in
        List.filter_map
          (fun (i, item) ->
            if i >= earliest && i <= latest then Some item else None)
          indexed

let truncate_assistant_output_text_to_token_budget items max_tokens =
  let remaining = ref max_tokens in
  List.filter_map
    (fun item ->
      if item.role <> "assistant" then Some item
      else
        let content =
          List.filter_map
            (function
              | History_output_text text ->
                  if !remaining = 0 then None
                  else
                    let token_count =
                      Codex_truncation.approx_token_count text
                    in
                    if token_count <= !remaining then begin
                      remaining := !remaining - token_count;
                      Some (History_output_text text)
                    end
                    else
                      let truncated =
                        Codex_truncation.truncate_text text
                          (Codex_truncation.Tokens !remaining)
                      in
                      remaining := 0;
                      Some (History_output_text truncated)
              | other -> Some other)
            item.content
        in
        if content = [] then None else Some { item with content })
    items
