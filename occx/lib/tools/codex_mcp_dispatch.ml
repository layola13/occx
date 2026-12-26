(* MCP tool execution dispatch semantics (tools side).
   Upstream: core/src/tools/handlers/mcp.rs (McpHandler /
   McpHandlerDefinition, handle_call order, hook payloads,
   search info/text, parallel gate, environments, cached
   code-mode definitions), core/src/mcp_tool_call.rs
   (handle_mcp_tool_call / handle_approved_mcp_tool_call
   decision order: argument parse, prepared-call binding,
   approval policy, approval decision mapping, admission,
   transport error shaping, skip/completed events),
   core/src/tools/handlers/mcp_resource.rs +
   mcp_resource/{list_mcp_resources,list_mcp_resource_templates,
   read_mcp_resource}.rs, core/src/tools/handlers/dynamic.rs,
   core/src/tools/context.rs (McpToolOutput, mcp_output_mode),
   protocol/src/models.rs (CallToolResult conversion,
   McpOutputMode) and protocol/src/models/mcp_content.rs
   (content block projection). Naming/spec construction stays
   in codex_mcp_tools.ml.
   The MCP transport itself (rmcp client, server processes,
   elicitation transport, guardian review) is the session/MCP
   line: it enters here only through the [host] injection
   record, and every ordering / error-wording / outcome
   decision around it is transcribed.
   ococ reuse: sha1_hex already copied in codex_mcp_tools.ml
   from lib/project_id.ml; ococ lib/mcp_wiring.ml is
   opencode-shaped (different server/tool semantics) and is
   not reused, per the reuse criterion. *)

module Json = Codex_json
module Spec = Codex_tool_spec
module Registry = Codex_registry
module Mcp = Codex_mcp_tools
module Trunc = Codex_truncation
module Text_body = Codex_utils_text_body

let legacy_mcp_tool_name_prefix = "mcp__"
let mcp_tool_name_delimiter = "__"
let max_agent_plugin_mcp_namespace_description_bytes = 1_000
let max_mcp_namespace_description_bytes = 512 * 1024
let codex_apps_mcp_server_name = "codex_apps"

(* ---- CallToolResult (protocol/src/mcp.rs, models.rs) ---- *)

type call_tool_result = {
  content : Json.t list;
  structured_content : Json.t option;
  is_error : bool option;
  meta : Json.t option;
}

let call_tool_result_of_json json =
  {
    content =
      (match Json.member "content" json with
       | Some (Json.Array items) -> items
       | _ -> []);
    structured_content =
      (match Json.member "structuredContent" json with
       | Some Json.Null | None -> (
           match Json.member "structured_content" json with
           | Some Json.Null | None -> None
           | other -> other)
       | other -> other);
    is_error =
      (match Json.member "isError" json with
       | Some (Json.Bool value) -> Some value
       | _ -> (
           match Json.member "is_error" json with
           | Some (Json.Bool value) -> Some value
           | _ -> None));
    meta = Json.member "_meta" json;
  }

let call_tool_result_to_json result =
  Json.Object
    (( "content", Json.Array result.content )
    :: (match result.structured_content with
        | None -> []
        | Some value -> [ ("structuredContent", value) ])
    @ (match result.is_error with
       | None -> []
       | Some value -> [ ("isError", Json.Bool value) ])
    @ match result.meta with None -> [] | Some meta -> [ ("_meta", meta) ])

let result_from_error_text text =
  {
    content =
      [ Json.Object [ ("type", Json.String "text"); ("text", Json.String text) ] ];
    structured_content = None;
    is_error = Some true;
    meta = None;
  }

let result_from_result = function
  | Ok result -> result
  | Error error -> result_from_error_text error

let result_success result = result.is_error <> Some true

(* without_auth_challenge: strip mcp/www_authenticate from _meta *)
let result_without_auth_challenge result =
  match result.meta with
  | Some (Json.Object fields)
    when List.mem_assoc "mcp/www_authenticate" fields ->
      {
        result with
        meta =
          Some
            (Json.Object
               (List.filter
                  (fun (name, _) -> name <> "mcp/www_authenticate")
                  fields));
      }
  | _ -> result

(* plain_output_text: bare two-field text blocks only, and not
   JSON/fenced payloads history must keep inline *)
let plain_output_text block =
  match block with
  | Json.Object fields when List.length fields = 2 -> (
      match (Json.member "type" block, Json.member "text" block) with
      | Some (Json.String "text"), Some (Json.String text) ->
          let trimmed =
            let rec strip i =
              if i < String.length text then
                let c = text.[i] in
                if
                  c = ' ' || c = '\t' || c = '\n' || c = '\r'
                  || (Char.code c = 0xef && i + 2 < String.length text)
                then strip (i + 1)
                else i
              else i
            in
            String.sub text (strip 0) (String.length text - strip 0)
          in
          if
            String.length trimmed > 0
            && (trimmed.[0] = '{' || trimmed.[0] = '['
               || (String.length trimmed >= 3
                   && (String.sub trimmed 0 3 = "```"
                      || String.sub trimmed 0 3 = "~~~")))
          then None
          else Some text
      | _ -> None)
  | _ -> None

(* ---- content block projection (models/mcp_content.rs) ---- *)

type content_item =
  | Input_text of string
  | Encrypted_content of string
  | Input_image of { image_url : string; detail : string }
  | Input_audio of string

let default_image_detail = "high"

let media_data_url data mime_type =
  if
    String.length data >= 5
    && String.lowercase_ascii (String.sub data 0 5) = "data:"
  then data
  else
    Printf.sprintf "data:%s;base64,%s"
      (match mime_type with Some mime -> mime | None -> "application/octet-stream")
      data

let content_item_of_block block =
  let meta = Json.member "_meta" block in
  let meta_string key =
    match meta with
    | Some meta -> (
        match Json.member key meta with
        | Some (Json.String value) -> Some value
        | _ -> None)
    | None -> None
  in
  match Json.member "type" block with
  | Some (Json.String "text") -> (
      match Json.member "text" block with
      | Some (Json.String text) ->
          let encrypted =
            match meta with
            | Some meta ->
                Json.member "codex/encryptedContent" meta = Some (Json.Bool true)
            | None -> false
          in
          Ok (if encrypted then Encrypted_content text else Input_text text)
      | _ -> Error ())
  | Some (Json.String ("image" | "audio" as kind)) -> (
      match Json.member "data" block with
      | Some (Json.String data) ->
          let mime_type =
            match Json.member "mimeType" block with
            | Some (Json.String mime) -> Some mime
            | _ -> (
                match Json.member "mime_type" block with
                | Some (Json.String mime) -> Some mime
                | _ -> None)
          in
          let url = media_data_url data mime_type in
          if kind = "image" then
            let detail =
              match meta_string "codex/imageDetail" with
              | Some ("low" | "high" | "original" | "auto" as detail) -> detail
              | _ -> default_image_detail
            in
            Ok (Input_image { image_url = url; detail })
          else Ok (Input_audio url)
      | _ -> Error ())
  | Some (Json.String ("resource_link" | "resource")) ->
      Ok (Input_text (Json.to_string block))
  | _ -> Error ()

let convert_mcp_content_to_items contents =
  List.map
    (fun block ->
      match content_item_of_block block with
      | Ok item -> item
      | Error () -> Input_text (Json.to_string block))
    contents

let content_item_to_json = function
  | Input_text text ->
      Json.Object [ ("type", Json.String "input_text"); ("text", Json.String text) ]
  | Encrypted_content encrypted_content ->
      Json.Object
        [
          ("type", Json.String "encrypted_content");
          ("encrypted_content", Json.String encrypted_content);
        ]
  | Input_image { image_url; detail } ->
      Json.Object
        [
          ("type", Json.String "input_image");
          ("image_url", Json.String image_url);
          ("detail", Json.String detail);
        ]
  | Input_audio audio_url ->
      Json.Object
        [ ("type", Json.String "input_audio"); ("audio_url", Json.String audio_url) ]

(* function_call_output_content_items_to_text: blank text
   segments are dropped; no segment at all is None. *)
let content_items_to_text items =
  let texts =
    List.filter_map
      (function
        | Input_text text when String.trim text <> "" -> Some text
        | _ -> None)
      items
  in
  if texts = [] then None else Some (String.concat "\n" texts)

(* is_json_fallback: bare text block whose JSON equals the
   structured content (semantic JSON equality) *)
let rec json_equivalent left right =
  match (left, right) with
  | Json.Object left_fields, Json.Object right_fields ->
      List.length left_fields = List.length right_fields
      && List.for_all
           (fun (name, value) ->
             match List.assoc_opt name right_fields with
             | Some other -> json_equivalent value other
             | None -> false)
           left_fields
  | Json.Array left_items, Json.Array right_items ->
      List.length left_items = List.length right_items
      && List.for_all2 json_equivalent left_items right_items
  | (Json.Int _ | Json.Float _ | Json.Raw_number _),
    (Json.Int _ | Json.Float _ | Json.Raw_number _) ->
      Json.number_equal left right
  | _ -> left = right

let is_json_fallback block structured =
  match block with
  | Json.Object fields when List.length fields = 2 -> (
      match (Json.member "type" block, Json.member "text" block) with
      | Some (Json.String "text"), Some (Json.String text) -> (
          match Json.of_string text with
          | Ok fallback -> json_equivalent structured fallback
          | Error _ -> false)
      | _ -> false)
  | _ -> false

type output_mode = Prefer_structured | Preserve_both

(* mcp_output_mode: McpDirectCallMixedOutput feature *)
let mcp_output_mode ~direct_call_mixed_output =
  if direct_call_mixed_output then Preserve_both else Prefer_structured

type output_body = Text_body of string | Items_body of content_item list

type output_payload = { body : output_body; success : bool option }

let as_function_call_output_payload result mode =
  let content_items = convert_mcp_content_to_items result.content in
  if
    List.exists
      (function Encrypted_content _ -> true | _ -> false)
      content_items
  then { body = Items_body content_items; success = Some (result_success result) }
  else
    match result.structured_content with
    | Some structured when structured <> Json.Null ->
        let text = Json.to_string structured in
        if mode = Preserve_both && content_items <> [] then begin
          let items =
            List.filter_map
              (fun (block, item) ->
                if result_success result && is_json_fallback block structured
                then None
                else Some item)
              (List.combine result.content content_items)
          in
          match items with
          | [] -> { body = Text_body text; success = Some (result_success result) }
          | items ->
              {
                body = Items_body (Input_text text :: items);
                success = Some (result_success result);
              }
        end
        else { body = Text_body text; success = Some (result_success result) }
    | _ ->
        { body = Items_body content_items; success = Some (result_success result) }

(* McpToolOutput::response_payload / log_output: wall-time
   header, resource_link retention on the text body *)
type mcp_tool_output = {
  result : call_tool_result;
  output_mode : output_mode;
  tool_input : Json.t;
  result_metadata_capture_allowed : bool;
  wall_time_seconds : float;
  original_image_detail_supported : bool;
  truncation_policy : Trunc.policy;
}

let wall_time_header wall_time_seconds =
  Printf.sprintf "Wall time: %.4f seconds\nOutput:" wall_time_seconds

let log_output output =
  let payload = as_function_call_output_payload output.result output.output_mode in
  let text =
    match payload.body with
    | Text_body text -> text
    | Items_body items -> (
        match content_items_to_text items with Some text -> text | None -> "")
  in
  let header = wall_time_header output.wall_time_seconds in
  if text = "" then header else header ^ "\n" ^ text

(* sanitize_original_image_detail (tools/image_detail.rs):
   original detail falls back to the default unless the
   model can request it. *)
let sanitize_original_image_detail ~supported items =
  if supported then items
  else
    List.map
      (function
        | Input_image ({ detail = "original"; _ } as image) ->
            Input_image { image with detail = default_image_detail }
        | item -> item)
      items

(* truncate_function_output_payload over the MCP payload
   shape: text truncates in place, items take the mixed
   budget path (images/encrypted uncharged, audio charged
   by estimated tokens -- encoded-size fallback here, the
   decoded-duration probe cache is a host seam). *)
let truncate_payload payload policy =
  match payload.body with
  | Text_body text ->
      { payload with body = Text_body (Trunc.truncate_text text policy) }
  | Items_body items ->
      let measured =
        List.map
          (fun item ->
            let shape, charge =
              match item with
              | Input_text text -> (Text_body.Input_text text, 0)
              | Input_image _ -> (Text_body.Input_image, 0)
              | Input_audio url ->
                  let tokens = Trunc.approx_token_count url in
                  (Text_body.Input_audio tokens, tokens)
              | Encrypted_content _ -> (Text_body.Encrypted_content, 0)
            in
            (shape, charge, item))
          items
      in
      let truncated =
        Text_body.truncate_measured_items_gen
          ~text_payload:(fun text -> Input_text text)
          measured policy []
      in
      {
        payload with
        body = Items_body (List.map (fun (_, _, item) -> item) truncated);
      }

let response_payload output =
  let payload = as_function_call_output_payload output.result output.output_mode in
  let payload =
    match payload.body with
    | Items_body items ->
        {
          payload with
          body =
            Items_body
              (sanitize_original_image_detail
                 ~supported:output.original_image_detail_supported items);
        }
    | Text_body _ -> payload
  in
  let header = wall_time_header output.wall_time_seconds in
  let payload =
    match payload.body with
    | Text_body text ->
        let text = ref text in
        List.iter
          (fun block ->
            match
              ( Json.member "type" block,
                Json.member "origin_call_id" block )
            with
            | Some (Json.String "resource_link"), Some (Json.String origin_call_id) ->
                let uri =
                  match Json.member "uri" block with
                  | Some uri -> uri
                  | None -> Json.Null
                in
                text :=
                  !text ^ "\n"
                  ^ Json.to_string
                      (Json.Object
                         [
                           ("type", Json.String "resource_link");
                           ("uri", uri);
                           ("origin_call_id", Json.String origin_call_id);
                         ])
            | _ -> ())
          output.result.content;
        let body =
          if !text = "" then header else header ^ "\n" ^ !text
        in
        { payload with body = Text_body body }
    | Items_body items ->
        { payload with body = Items_body (Input_text header :: items) }
  in
  (* History receives this budget in tokens.  Code Mode
     keeps the raw result. *)
  truncate_payload payload
    (Trunc.with_serialization_allowance output.truncation_policy)

(* fallback_token_limit_override *)
let fallback_token_limit_override output =
  Trunc.token_budget
    (Trunc.with_serialization_allowance output.truncation_policy)

let output_success_for_logging output = result_success output.result
let output_budget_applied = true

(* code_mode_result: full result JSON minus private _meta *)
let code_mode_result_value result =
  Codex_tool_lifecycle_analytics_surface.mcp_result_code_mode_value
    (call_tool_result_to_json result)

(* ---- handler definition (handlers/mcp.rs) ---- *)

type server_exposure = Environment_qualified | Unscoped

type handler_definition = {
  exposure : server_exposure;
  tool_info : Mcp.tool_info;
  agent_plugin : bool;
  schema_max_bytes : int option;
  read_only_hint : bool option;
  server_origin : string option;
  connector_name : string option;
  title : string option;
  plugin_display_names : string list;
  spec : Spec.tool_spec;
}

let effective_namespace_description_of ~agent_plugin tool_info =
  match tool_info.Mcp.namespace_description with
  | None -> None
  | Some description ->
      Some
        (if agent_plugin then
           Mcp.take_bytes_at_char_boundary description
             max_agent_plugin_mcp_namespace_description_bytes
         else description)

let effective_namespace_description definition =
  effective_namespace_description_of ~agent_plugin:definition.agent_plugin
    definition.tool_info

let create_tool_spec ~agent_plugin ~connector_name tool_info =
  let tool = Mcp.mcp_tool_to_spec tool_info in
  let description =
    match effective_namespace_description_of ~agent_plugin tool_info with
    | Some description when String.trim description <> "" ->
        String.trim description
    | _ -> (
        match connector_name with
        | Some connector_name when String.trim connector_name <> "" ->
            Printf.sprintf "Tools for working with %s."
              (String.trim connector_name)
        | _ -> "")
  in
  match tool with
  | Spec.Namespace namespace ->
      Spec.Namespace
        {
          namespace with
          Spec.description =
            Mcp.take_bytes_at_char_boundary description
              max_mcp_namespace_description_bytes;
        }
  | other -> other

let make_definition ~exposure ~agent_plugin ~schema_max_bytes
    ?(read_only_hint = None) ?(server_origin = None) ?(connector_name = None)
    ?(title = None) ?(plugin_display_names = []) tool_info =
  {
    exposure;
    tool_info;
    agent_plugin;
    schema_max_bytes;
    read_only_hint;
    server_origin;
    connector_name;
    title;
    plugin_display_names;
    spec = create_tool_spec ~agent_plugin ~connector_name tool_info;
  }

(* McpHandlerDefinition::matches: catalog refresh reuse gate *)
let definition_matches definition ~tool_info ~agent_plugin ~schema_max_bytes
    ~exposure =
  definition.tool_info = tool_info
  && definition.exposure = exposure
  && definition.agent_plugin = agent_plugin
  && definition.schema_max_bytes = schema_max_bytes

let handler_tool_name definition = Mcp.canonical_tool_name definition.tool_info

let trim_end_underscores s =
  let rec go i =
    if i > 0 && s.[i - 1] = '_' then go (i - 1) else i
  in
  String.sub s 0 (go (String.length s))

let trim_start_underscores s =
  let rec go i =
    if i < String.length s && s.[i] = '_' then go (i + 1) else i
  in
  let start = go 0 in
  String.sub s start (String.length s - start)

let join_tool_name (tool_name : Spec.tool_name) =
  match tool_name.Spec.namespace with
  | Some namespace ->
      trim_end_underscores namespace
      ^ mcp_tool_name_delimiter
      ^ trim_start_underscores tool_name.Spec.name
  | None -> tool_name.Spec.name

let ensure_mcp_prefix name =
  if
    String.length name >= String.length legacy_mcp_tool_name_prefix
    && String.sub name 0 (String.length legacy_mcp_tool_name_prefix)
       = legacy_mcp_tool_name_prefix
  then name
  else legacy_mcp_tool_name_prefix ^ name

let hook_tool_name definition =
  ensure_mcp_prefix (join_tool_name (handler_tool_name definition))

(* supports_parallel_tool_calls: server opt-in or read-only hint *)
let supports_parallel_tool_calls definition =
  definition.tool_info.Mcp.supports_parallel_tool_calls
  || definition.read_only_hint = Some true

let build_mcp_search_text definition =
  let info = definition.tool_info in
  let schema_properties =
    match Json.member "properties" info.Mcp.input_schema with
    | Some (Json.Object fields) ->
        List.sort String.compare (List.map fst fields)
    | _ -> []
  in
  let parts =
    ref
      [
        Mcp.flat_tool_name (handler_tool_name definition);
        info.Mcp.callable_name;
        info.Mcp.raw_tool_name;
        info.Mcp.server_name;
      ]
  in
  let push_trimmed = function
    | Some value when String.trim value <> "" ->
        parts := !parts @ [ String.trim value ]
    | _ -> ()
  in
  push_trimmed definition.title;
  push_trimmed info.Mcp.description;
  push_trimmed definition.connector_name;
  push_trimmed (effective_namespace_description definition);
  List.iter
    (fun name -> push_trimmed (Some name))
    definition.plugin_display_names;
  String.concat " " (!parts @ schema_properties)

type search_info = {
  search_text : string;
  source_name : string option;
  source_description : string option;
}

let search_info definition =
  let info = definition.tool_info in
  let source_name =
    match definition.connector_name with
    | Some name when String.trim name <> "" -> String.trim name
    | _ -> String.trim info.Mcp.server_name
  in
  let source_name =
    if info.Mcp.environment_id <> None then info.Mcp.callable_namespace
    else source_name
  in
  {
    search_text = build_mcp_search_text definition;
    source_name = (if source_name = "" then None else Some source_name);
    source_description =
      (match effective_namespace_description definition with
       | Some description when String.trim description <> "" ->
           Some (String.trim description)
       | _ -> None);
  }

let telemetry_tags definition =
  ("mcp_server", definition.tool_info.Mcp.server_name)
  :: (match definition.server_origin with
      | Some origin -> [ ("mcp_server_origin", origin) ]
      | None -> [])

let is_third_party_tool = true

let environments_for_input definition ~server_environment_id =
  Registry.Environments_mcp
    {
      server = definition.tool_info.Mcp.server_name;
      environment_id = server_environment_id;
      environment_qualified = definition.exposure = Environment_qualified;
    }

(* hook payloads *)
let mcp_hook_tool_input raw_arguments =
  if String.trim raw_arguments = "" then Json.Object []
  else
    match Json.of_string raw_arguments with
    | Ok value -> value
    | Error _ -> Json.String raw_arguments

let pre_tool_use_payload definition payload =
  match payload with
  | Registry.Function_payload { arguments } ->
      Some (hook_tool_name definition, mcp_hook_tool_input arguments)
  | _ -> None

let with_updated_hook_input definition payload updated_input =
  match payload with
  | Registry.Function_payload _ ->
      Ok (Registry.Function_payload { arguments = Json.to_string updated_input })
  | _ ->
      Error
        (Registry.Respond_to_model
           (Printf.sprintf
              "tool %s does not support hook input rewriting for payload"
              (Spec.tool_name_to_string (handler_tool_name definition))))

let post_tool_use_payload definition payload output =
  match payload with
  | Registry.Function_payload _ ->
      Some
        ( hook_tool_name definition,
          output.tool_input,
          call_tool_result_to_json output.result )
  | _ -> None

(* ---- execution dispatch (mcp_tool_call.rs) ---- *)

let parse_mcp_tool_arguments arguments =
  if String.trim arguments = "" then Ok None
  else
    match Json.of_string arguments with
    | Ok value -> Ok (Some value)
    | Error err -> Error err

type invocation_record = {
  server : string;
  environment_id : string option;
  tool : string;
  arguments : Json.t option;
}

let invocation_to_json invocation =
  Json.Object
    (( "server", Json.String invocation.server )
    :: (match invocation.environment_id with
        | None -> []
        | Some id -> [ ("environment_id", Json.String id) ])
    @ [
        ("tool", Json.String invocation.tool);
        ( "arguments",
          match invocation.arguments with None -> Json.Null | Some v -> v );
      ])

type approval_decision =
  | Approved
  | Approved_for_session
  | Approved_mcp_policy_amendment
  | Approved_execpolicy_amendment
  | Network_policy_amendment
  | Denied of string
  | Timed_out
  | Abort of cancellation_reason

and cancellation_reason = User_cancelled | Interrupted | Non_interactive

let abort_message = function
  | Some User_cancelled | None -> "user cancelled MCP tool call"
  | Some Interrupted -> "MCP tool call cancelled before approval"
  | Some Non_interactive ->
      "MCP tool call cancelled: interactive approval is unavailable in exec \
       mode"

type approval_outcome =
  | Approval_not_required
  | Approval_granted of approval_decision (* approved family *)
  | Approval_skipped of string (* skip message for the event *)

(* maybe_request_mcp_tool_approval decision mapping *)
let approval_outcome_of_decision ~timeout_instructions = function
  | Approved | Approved_for_session | Approved_mcp_policy_amendment
  | Approved_execpolicy_amendment | Network_policy_amendment as decision ->
      Approval_granted decision
  | Denied rejection -> Approval_skipped rejection
  | Timed_out -> Approval_skipped timeout_instructions
  | Abort reason -> Approval_skipped (abort_message (Some reason))

(* Host injection: prepare (catalog binding), approval policy
   + prompt, transport call, lifecycle events. Errors from
   [call] are (message, rpc_error_code option); admission
   failures are function_call_error values preserved through
   the transport error context (McpAdmissionError). *)
type host = {
  prepare : Mcp.tool_info -> (unit, string) result;
  approval_policy_error : unit -> string option;
  request_approval : invocation_record -> approval_decision option;
  timeout_instructions : string;
  tool_start_denial : unit -> string option;
  call :
    invocation_record ->
    tool_input:Json.t ->
    (call_tool_result, [ `Admission of Registry.function_call_error
                       | `Transport of string * int option ])
    result;
  notify_started : invocation_record -> unit;
  notify_completed :
    invocation_record -> (call_tool_result, string) result -> unit;
  notify_skip :
    invocation_record -> already_started:bool -> string -> call_tool_result;
  observe_server_result : call_tool_result -> unit;
  output_mode : output_mode;
  original_image_detail_supported : bool;
  truncation_policy : Trunc.policy;
  now_seconds : unit -> float;
}

type completed_call = { result : call_tool_result; tool_input : Json.t }

let handle_mcp_tool_call host definition arguments =
  let info = definition.tool_info in
  match parse_mcp_tool_arguments arguments with
  | Error err ->
      Ok
        {
          result = result_from_error_text ("err: " ^ err);
          tool_input = Json.Object [];
        }
  | Ok arguments_value ->
      let invocation =
        {
          server = info.Mcp.server_name;
          environment_id = info.Mcp.environment_id;
          tool = info.Mcp.raw_tool_name;
          arguments = arguments_value;
        }
      in
      let tool_input =
        match arguments_value with Some value -> value | None -> Json.Object []
      in
      (match host.prepare info with
       | Error error ->
           let result =
             host.notify_skip invocation ~already_started:false error
           in
           Ok { result; tool_input }
       | Ok () -> (
           match host.approval_policy_error () with
           | Some error ->
               let result =
                 host.notify_skip invocation ~already_started:false error
               in
               Ok { result; tool_input }
           | None ->
               host.notify_started invocation;
               let run_approved () =
                 (* admission: tool-start denial aborts before handoff *)
                 match host.tool_start_denial () with
                 | Some reason ->
                     let error =
                       Registry.Respond_to_model
                         ("aborted before MCP handoff: " ^ reason)
                     in
                     host.notify_completed invocation
                       (Error (Registry.function_call_error_to_string error));
                     Error error
                 | None -> (
                     match host.call invocation ~tool_input with
                     | Ok result ->
                         host.observe_server_result result;
                         host.notify_completed invocation (Ok result);
                         Ok { result; tool_input }
                     | Error (`Admission error) ->
                         host.notify_completed invocation
                           (Error
                              (Registry.function_call_error_to_string error));
                         Error error
                     | Error (`Transport (message, _rpc_code)) ->
                         let result =
                           result_from_error_text
                             (Printf.sprintf "tool call error: %s" message)
                         in
                         host.notify_completed invocation (Error message);
                         Ok { result; tool_input })
               in
               (match host.request_approval invocation with
                | None -> run_approved ()
                | Some decision -> (
                    match
                      approval_outcome_of_decision
                        ~timeout_instructions:host.timeout_instructions decision
                    with
                    | Approval_granted _ -> run_approved ()
                    | Approval_skipped message ->
                        let result =
                          host.notify_skip invocation ~already_started:true
                            message
                        in
                        Ok { result; tool_input }
                    | Approval_not_required -> run_approved ()))))

(* McpHandler::handle_call: payload gate, encrypted-call
   binding checks, RespondToModel becomes AbortedToolOutput *)
type encrypted_call_check = {
  native_arguments : string;
  native_call_id : string;
  native_tool_name : Spec.tool_name;
  prepared_input_schema : Json.t option;
  declaration_present : bool;
}

let handle_call host definition ~call_id ~encrypted payload =
  match payload with
  | Registry.Function_payload { arguments } -> (
      let encrypted_error =
        match encrypted with
        | None -> None
        | Some check ->
            if
              check.native_arguments <> arguments
              || check.native_call_id <> call_id
              || Spec.with_default_namespace check.native_tool_name
                 <> handler_tool_name definition
              || (match check.prepared_input_schema with
                  | Some schema -> schema <> definition.tool_info.Mcp.input_schema
                  | None -> false)
            then Some "Encrypted MCP call or schema changed before approval"
            else if not check.declaration_present then
              Some "Missing encrypted MCP declaration"
            else None
      in
      match encrypted_error with
      | Some message -> Error (Registry.Respond_to_model message)
      | None -> (
          let started = host.now_seconds () in
          match handle_mcp_tool_call host definition arguments with
          | Ok completed ->
              Ok
                {
                  result = completed.result;
                  output_mode = host.output_mode;
                  tool_input = completed.tool_input;
                  result_metadata_capture_allowed = false;
                  wall_time_seconds = host.now_seconds () -. started;
                  original_image_detail_supported =
                    host.original_image_detail_supported;
                  truncation_policy = host.truncation_policy;
                }
          | Error (Registry.Respond_to_model message) ->
              (* AbortedToolOutput: model-visible, not an error *)
              Ok
                {
                  result = result_from_error_text message;
                  output_mode = host.output_mode;
                  tool_input = Json.Object [];
                  result_metadata_capture_allowed = false;
                  wall_time_seconds = host.now_seconds () -. started;
                  original_image_detail_supported =
                    host.original_image_detail_supported;
                  truncation_policy = host.truncation_policy;
                }
          | Error error -> Error error))
  | _ ->
      Error (Registry.Respond_to_model "mcp handler received unsupported payload")

let registry_handler host definition ~call_id : Registry.handler =
  {
    Registry.tool_name = handler_tool_name definition;
    spec = definition.spec;
    supports_parallel_tool_calls = supports_parallel_tool_calls definition;
    handle =
      (fun payload ->
        match handle_call host definition ~call_id ~encrypted:None payload with
        | Ok output ->
            let payload = response_payload output in
            let text, content_items =
              match payload.body with
              | Text_body text -> (text, None)
              | Items_body items ->
                  (* model-visible output is the content-item
                     array (header item first); text is the
                     log rendering *)
                  let text =
                    match content_items_to_text items with
                    | Some text -> text
                    | None ->
                        Json.to_string
                          (Json.Array
                             (List.map content_item_to_json items))
                  in
                  (text, Some (List.map content_item_to_json items))
            in
            Ok { Registry.text; success = payload.success; content_items }
        | Error err -> Error (Registry.function_call_error_to_string err));
  }

let registry_runtime host definition ~call_id =
  Registry.make_runtime ~is_third_party_tool:true
    ~mcp_server_name:definition.tool_info.Mcp.server_name
    (registry_handler host definition ~call_id)

(* ---- resource tools (handlers/mcp_resource.rs) ---- *)

let normalize_optional_string = function
  | None -> None
  | Some value ->
      let trimmed = String.trim value in
      if trimmed = "" then None else Some trimmed

let normalize_required_string field value =
  match normalize_optional_string (Some value) with
  | Some normalized -> Ok normalized
  | None ->
      Error (Registry.Respond_to_model (Printf.sprintf "%s must be provided" field))

let model_can_access_mcp_server ~orchestrator_mcp_enabled server =
  orchestrator_mcp_enabled || server <> codex_apps_mcp_server_name

let ensure_model_can_access_mcp_server ~orchestrator_mcp_enabled server =
  if model_can_access_mcp_server ~orchestrator_mcp_enabled server then Ok ()
  else
    Error
      (Registry.Respond_to_model
         (Printf.sprintf
            "MCP server '%s' is disabled by `orchestrator.mcp.enabled`" server))

type server_registration = {
  server_name : string;
  environment_id : string option;
}

(* resolve_resource_server over the step catalog *)
let resolve_resource_server ~exposure ~registrations ~selected_environments
    ~orchestrator_mcp_enabled ~server ~environment_id =
  let multi_environment = exposure = Environment_qualified in
  let environment_id =
    if multi_environment then environment_id else None
  in
  let registration =
    match environment_id with
    | Some environment_id -> (
        match
          List.find_opt
            (fun registration ->
              registration.server_name = server
              && registration.environment_id = Some environment_id)
            registrations
        with
        | Some _ as found -> found
        | None ->
            List.find_opt
              (fun registration ->
                registration.server_name = server
                && registration.environment_id = Some environment_id)
              registrations)
    | None ->
        List.find_opt
          (fun registration -> registration.server_name = server)
          registrations
  in
  match registration with
  | None ->
      Error
        (Registry.Respond_to_model
           (Printf.sprintf
              "unknown MCP server '%s' for the selected environment" server))
  | Some registration -> (
      match
        ensure_model_can_access_mcp_server ~orchestrator_mcp_enabled
          registration.server_name
      with
      | Error _ as e -> e
      | Ok () ->
          if
            exposure = Environment_qualified
            && registration.environment_id <> None
            && environment_id = None && selected_environments > 1
          then
            Error
              (Registry.Respond_to_model
                 (Printf.sprintf
                    "environment_id is required for MCP server '%s' when \
                     multiple environments are selected"
                    server))
          else Ok registration)

let resource_arguments payload =
  match payload with
  | Registry.Function_payload { arguments } ->
      if String.trim arguments = "" then Ok None
      else
        (match Json.of_string arguments with
         | Ok Json.Null -> Ok None
         | Ok value -> Ok (Some value)
         | Error err ->
             Error
               (Registry.Respond_to_model
                  ("failed to parse function arguments: " ^ err)))
  | _ ->
      Error
        (Registry.Fatal "expected function arguments for MCP resource operation")

type list_resource_args = {
  server : string option;
  cursor : string option;
  environment_id : string option;
}

let parse_list_resource_args arguments =
  match arguments with
  | None -> Ok { server = None; cursor = None; environment_id = None }
  | Some json ->
      let field name =
        match Json.member name json with
        | Some (Json.String value) -> Some value
        | _ -> None
      in
      Ok
        {
          server = normalize_optional_string (field "server");
          cursor = normalize_optional_string (field "cursor");
          environment_id = normalize_optional_string (field "environment_id");
        }

type read_resource_args = {
  server : string;
  uri : string;
  origin_call_id : string option;
  environment_id : string option;
}

let parse_read_resource_args arguments =
  match arguments with
  | None ->
      Error
        (Registry.Respond_to_model
           "failed to parse function arguments: expected value")
  | Some json -> (
      let field name =
        match Json.member name json with
        | Some (Json.String value) -> Some value
        | _ -> None
      in
      match (field "server", field "uri") with
      | Some server, Some uri -> (
          match
            ( normalize_required_string "server" server,
              normalize_required_string "uri" uri )
          with
          | Ok server, Ok uri ->
              let origin_call_id =
                match field "origin_call_id" with
                | None -> Ok None
                | Some id -> (
                    match normalize_required_string "origin_call_id" id with
                    | Ok id -> Ok (Some id)
                    | Error _ as e -> e)
              in
              (match origin_call_id with
               | Error _ as e -> e
               | Ok origin_call_id ->
                   Ok
                     {
                       server;
                       uri;
                       origin_call_id;
                       environment_id =
                         normalize_optional_string (field "environment_id");
                     })
          | Error e, _ | _, Error e -> Error e)
      | None, _ ->
          Error
            (Registry.Respond_to_model
               "failed to parse function arguments: missing field `server`")
      | _, None ->
          Error
            (Registry.Respond_to_model
               "failed to parse function arguments: missing field `uri`"))

(* ListResourceArgs::target validation *)
let list_resource_target ~exposure (args : list_resource_args) =
  match args.server with
  | Some server -> Ok (Some (server, args.cursor))
  | None when args.cursor <> None ->
      Error
        (Registry.Respond_to_model
           "cursor can only be used when a server is specified")
  | None
    when args.environment_id <> None && exposure = Environment_qualified ->
      Error
        (Registry.Respond_to_model
           "environment_id can only be used when a server is specified")
  | None -> Ok None

let resource_with_server_json ~exposure (registration : server_registration) resource =
  match resource with
  | Json.Object fields ->
      Json.Object
        (( "server", Json.String registration.server_name )
        :: (match (exposure, registration.environment_id) with
            | Environment_qualified, Some id -> [ ("environment_id", Json.String id) ]
            | _ -> [])
        @ fields)
  | other -> other

let deferred_server_json ~exposure (registration : server_registration) =
  match (exposure, registration.environment_id) with
  | Environment_qualified, Some environment_id ->
      Json.Object
        [
          ("server", Json.String registration.server_name);
          ("environment_id", Json.String environment_id);
        ]
  | _ -> Json.String registration.server_name

let list_resources_payload_json ~exposure ~server ~resources ~next_cursor
    ~deferred_servers =
  Json.Object
    ((match server with
      | None -> []
      | Some registration ->
          ("server", Json.String registration.server_name)
          :: (match (exposure, registration.environment_id) with
              | Environment_qualified, Some id ->
                  [ ("environment_id", Json.String id) ]
              | _ -> []))
    @ [ ("resources", Json.Array resources) ]
    @ (match next_cursor with
       | None -> []
       | Some cursor -> [ ("nextCursor", Json.String cursor) ])
    @
    if deferred_servers = [] then []
    else
      [
        ( "deferredServers",
          Json.Array (List.map (deferred_server_json ~exposure) deferred_servers)
        );
      ])

let read_resource_payload_json ~exposure (registration : server_registration) ~uri result =
  match result with
  | Json.Object fields ->
      Json.Object
        (( "server", Json.String registration.server_name )
        :: (match (exposure, registration.environment_id) with
            | Environment_qualified, Some id -> [ ("environment_id", Json.String id) ]
            | _ -> [])
        @ ("uri", Json.String uri) :: fields)
  | other -> other

(* run_resource_operation: started/completed events around the
   operation, full text kept for code mode, bounded for model *)
type resource_host = {
  list_resources :
    server_registration option ->
    cursor:string option ->
    (Json.t, string) result;
  list_resource_templates :
    server_registration option ->
    cursor:string option ->
    (Json.t, string) result;
  read_resource :
    server_registration -> uri:string -> origin_call_id:string option ->
    (Json.t, string) result;
  notify_started : invocation_record -> unit;
  notify_completed :
    invocation_record -> (call_tool_result, string) result -> unit;
  truncate : string -> string;
}

let run_resource_operation host invocation operation =
  host.notify_started invocation;
  let result =
    match operation () with
    | Ok payload -> Ok (Json.to_string payload)
    | Error _ as e -> e
  in
  let event_result =
    match result with
    | Ok content ->
        Ok
          {
            content =
              [
                Json.Object
                  [ ("type", Json.String "text"); ("text", Json.String content) ];
              ];
            structured_content = None;
            is_error = Some false;
            meta = None;
          }
    | Error error ->
        Error (Registry.function_call_error_to_string error)
  in
  host.notify_completed invocation event_result;
  match result with
  | Ok full ->
      Ok
        ( { Registry.text = host.truncate full; success = Some true; content_items = None },
          full )
  | Error _ as e -> e

let list_resources_handle host ~exposure ~registrations ~selected_environments
    ~orchestrator_mcp_enabled payload =
  match resource_arguments payload with
  | Error _ as e -> e
  | Ok arguments -> (
      match parse_list_resource_args arguments with
      | Error _ as e -> e
      | Ok args -> (
          let target = list_resource_target ~exposure args in
          let invocation =
            {
              server =
                (match args.server with Some server -> server | None -> "codex");
              environment_id = None;
              tool = Mcp.list_resources_tool_name;
              arguments;
            }
          in
          run_resource_operation host invocation (fun () ->
              match target with
              | Error _ as e -> e
              | Ok None -> (
                  match host.list_resources None ~cursor:None with
                  | Ok payload -> Ok payload
                  | Error err ->
                      Error
                        (Registry.Respond_to_model
                           ("resources/list failed: " ^ err)))
              | Ok (Some (server, cursor)) -> (
                  match
                    resolve_resource_server ~exposure ~registrations
                      ~selected_environments ~orchestrator_mcp_enabled ~server
                      ~environment_id:args.environment_id
                  with
                  | Error _ as e -> e
                  | Ok registration -> (
                      match
                        host.list_resources (Some registration) ~cursor
                      with
                      | Ok payload -> Ok payload
                      | Error err ->
                          Error
                            (Registry.Respond_to_model
                               ("resources/list failed: " ^ err)))))))

(* list_mcp_resource_templates.rs handle_call: same shape as
   list_resources, error wording resources/templates/list. *)
let list_resource_templates_handle host ~exposure ~registrations
    ~selected_environments ~orchestrator_mcp_enabled payload =
  match resource_arguments payload with
  | Error _ as e -> e
  | Ok arguments -> (
      match parse_list_resource_args arguments with
      | Error _ as e -> e
      | Ok args -> (
          let target = list_resource_target ~exposure args in
          let invocation =
            {
              server =
                (match args.server with Some server -> server | None -> "codex");
              environment_id = None;
              tool = Mcp.list_resource_templates_tool_name;
              arguments;
            }
          in
          run_resource_operation host invocation (fun () ->
              match target with
              | Error _ as e -> e
              | Ok None -> (
                  match host.list_resource_templates None ~cursor:None with
                  | Ok payload -> Ok payload
                  | Error err ->
                      Error
                        (Registry.Respond_to_model
                           ("resources/templates/list failed: " ^ err)))
              | Ok (Some (server, cursor)) -> (
                  match
                    resolve_resource_server ~exposure ~registrations
                      ~selected_environments ~orchestrator_mcp_enabled ~server
                      ~environment_id:args.environment_id
                  with
                  | Error _ as e -> e
                  | Ok registration -> (
                      match
                        host.list_resource_templates (Some registration)
                          ~cursor
                      with
                      | Ok payload -> Ok payload
                      | Error err ->
                          Error
                            (Registry.Respond_to_model
                               ("resources/templates/list failed: " ^ err)))))))

let read_resource_handle host ~exposure ~registrations ~selected_environments
    ~orchestrator_mcp_enabled ~include_origin_call_id payload =
  match resource_arguments payload with
  | Error _ as e -> e
  | Ok arguments -> (
      match parse_read_resource_args arguments with
      | Error _ as e -> e
      | Ok args ->
          let invocation =
            {
              server = args.server;
              environment_id = None;
              tool = Mcp.read_resource_tool_name;
              arguments;
            }
          in
          run_resource_operation host invocation (fun () ->
              match
                resolve_resource_server ~exposure ~registrations
                  ~selected_environments ~orchestrator_mcp_enabled
                  ~server:args.server ~environment_id:args.environment_id
              with
              | Error _ as e -> e
              | Ok registration ->
                  if
                    args.origin_call_id <> None
                    && ((not include_origin_call_id)
                        || registration.server_name
                           <> codex_apps_mcp_server_name
                        || registration.environment_id <> None)
                  then
                    Error
                      (Registry.Respond_to_model
                         "origin_call_id requires codex_apps")
                  else
                    (match
                       host.read_resource registration ~uri:args.uri
                         ~origin_call_id:args.origin_call_id
                     with
                     | Ok result ->
                         Ok
                           (read_resource_payload_json ~exposure registration
                              ~uri:args.uri result)
                     | Error err ->
                         Error
                           (Registry.Respond_to_model
                              ("resources/read failed: " ^ err)))))

let resource_supports_parallel_tool_calls = true

(* ---- dynamic tools (handlers/dynamic.rs) ---- *)

type dynamic_response =
  | Dynamic_content_items of { items : Json.t list; success : bool }
  | Dynamic_structured of { structured_content : Json.t; success : bool }
  | Dynamic_error of string

let dynamic_native_result structured_content text success =
  let result =
    Json.Object
      (( "content",
         Json.Array
           [
             Json.Object
               [ ("type", Json.String "text"); ("text", Json.String text) ];
           ] )
      :: ("isError", Json.Bool (not success))
      :: (match structured_content with
          | None -> []
          | Some value -> [ ("structuredContent", value) ]))
  in
  (result, text)

(* DynamicToolOutput::from_response: (code-mode value, model
   text, success) *)
let dynamic_output_of_response = function
  | Dynamic_content_items { items; success } ->
      let text =
        items
        |> List.filter_map (fun item ->
               match Json.member "text" item with
               | Some (Json.String text) -> Some text
               | _ -> None)
        |> String.concat "\n"
      in
      (None, text, success)
  | Dynamic_structured { structured_content; success } ->
      let result, text =
        dynamic_native_result (Some structured_content)
          (Json.to_string structured_content) success
      in
      (Some result, text, success)
  | Dynamic_error error_message ->
      let result, text = dynamic_native_result None error_message false in
      (Some result, text, false)

type dynamic_host = {
  request :
    tool_name:Spec.tool_name ->
    arguments:Json.t ->
    dynamic_response option;
  emit_started : tool_name:Spec.tool_name -> arguments:Json.t -> unit;
  emit_completed :
    tool_name:Spec.tool_name -> success:bool -> error:string option -> unit;
}

let dynamic_cancelled_message =
  "dynamic tool call was cancelled before receiving a response"

let dynamic_handle_call host ~tool_name payload =
  match payload with
  | Registry.Function_payload { arguments } -> (
      match Json.of_string arguments with
      | Error err ->
          Error
            (Registry.Respond_to_model
               ("failed to parse function arguments: " ^ err))
      | Ok args ->
          host.emit_started ~tool_name ~arguments:args;
          (match host.request ~tool_name ~arguments:args with
           | None ->
               host.emit_completed ~tool_name ~success:false
                 ~error:(Some dynamic_cancelled_message);
               Error (Registry.Respond_to_model dynamic_cancelled_message)
           | Some response ->
               let _code_mode_value, text, success =
                 dynamic_output_of_response response
               in
               host.emit_completed ~tool_name ~success ~error:None;
               Ok { Registry.text; success = Some success; content_items = None }))
  | _ ->
      Error
        (Registry.Respond_to_model
           "dynamic tool handler received unsupported payload")

let dynamic_supports_parallel_tool_calls = true
let dynamic_finishes_on_cancellation = true
let dynamic_is_third_party_tool = true
let dynamic_search_source_name = "Dynamic tools"

let dynamic_search_source_description =
  "Tools provided by the current Codex thread."
