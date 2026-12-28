(* Upstream unit-test surface, eighteenth round (tools
   line): core/src/tools/handlers/mcp_resource_tests.rs
   (all 10 named cases) and mcp_resource_spec_tests.rs
   (all 3 named cases) truly run semantic 1:1 against
   Codex_mcp_resource_payload (new this round:
   ResourceWithServer / list payloads / deferred servers /
   parse_arguments / argument normalization),
   Codex_mcp_dispatch (call_tool_result_from_content,
   serialize_function_output, run_resource_operation) and
   Codex_mcp_tools spec constructors (messages=None is the
   identity, per with_catalog_tool_message).  Assertions
   are upstream-verbatim; a failure means the production
   body deviates, not the assertion.  Lion classification
   is registered in DIFFERENTIAL_SCAN_VERDICTS.md. *)

module Json = Codex_tools.Codex_json
module Registry = Codex_tools.Codex_registry
module Spec = Codex_tools.Codex_tool_spec
module Trunc = Codex_tools.Codex_truncation
module Mcp = Codex_tools.Codex_mcp_tools
module Dispatch = Codex_tools.Codex_mcp_dispatch
module Payload = Codex_tools.Codex_mcp_resource_payload
module Ctx = Codex_tools.Codex_tool_output_context

let total = ref 0
let failures = ref 0

let check name condition =
  incr total;
  if not condition then begin
    incr failures;
    Printf.printf "FAIL %s\n%!" name
  end

let json_of text =
  match Json.of_string text with Ok value -> value | Error _ -> Json.Null

let resource uri name =
  Json.Object [ ("uri", Json.String uri); ("name", Json.String name) ]

let template uri_template name =
  Json.Object
    [ ("uriTemplate", Json.String uri_template); ("name", Json.String name) ]

let member name json = Json.member name json

(* resource_with_server_serializes_server_field: Legacy
   exposure hides the scoped environment *)
let () =
  let entry =
    Payload.resource_with_server_new
      (Payload.in_environment "remote" "test")
      (resource "memo://id" "memo") Payload.Legacy
  in
  check "resource_with_server_serializes_server_field"
    (Payload.resource_with_server_to_json entry
    = json_of {|{"server":"test","uri":"memo://id","name":"memo"}|})

(* list_resources_payload_from_single_server_copies_next_cursor *)
let () =
  let payload =
    Payload.list_resources_payload_from_single_server
      (Payload.unscoped "srv")
      ~resources:[ resource "memo://id" "memo" ]
      ~next_cursor:(Some "cursor-1") Payload.Legacy
  in
  let resources =
    match member "resources" payload with
    | Some (Json.Array items) -> items
    | _ -> []
  in
  check "list_resources_payload_from_single_server_copies_next_cursor"
    (member "server" payload = Some (Json.String "srv")
    && member "nextCursor" payload = Some (Json.String "cursor-1")
    && List.length resources = 1
    && member "server" (List.hd resources) = Some (Json.String "srv"))

(* list_resources_payload_from_all_servers_is_sorted *)
let () =
  let payload =
    Payload.list_resources_payload_from_all_servers
      {
        Payload.by_server =
          [
            (Payload.unscoped "beta", [ resource "memo://b-1" "b-1" ]);
            ( Payload.unscoped "alpha",
              [ resource "memo://a-1" "a-1"; resource "memo://a-2" "a-2" ] );
          ];
        deferred_servers = [];
      }
      Payload.Legacy
  in
  let uris =
    match member "resources" payload with
    | Some (Json.Array items) ->
        List.filter_map
          (fun entry ->
            match member "uri" entry with
            | Some (Json.String uri) -> Some uri
            | _ -> None)
          items
    | _ -> []
  in
  check "list_resources_payload_from_all_servers_is_sorted"
    (uris = [ "memo://a-1"; "memo://a-2"; "memo://b-1" ])

(* call_tool_result_from_content_marks_success *)
let () =
  let result = Dispatch.call_tool_result_from_content "{}" (Some true) in
  check "call_tool_result_from_content_marks_success"
    (result.Dispatch.is_error = Some false
    && List.length result.Dispatch.content = 1)

(* parse_arguments_handles_empty_and_json *)
let () =
  let empty = Payload.parse_arguments " \n\t" in
  let null = Payload.parse_arguments "null" in
  let value = Payload.parse_arguments {|{"server":"figma"}|} in
  check "parse_arguments_handles_empty_and_json"
    (empty = Ok None && null = Ok None
    &&
    match value with
    | Ok (Some value) -> member "server" value = Some (Json.String "figma")
    | _ -> false)

(* list_resource_args_normalizes_server_and_cursor *)
let () =
  let args =
    Payload.parse_list_resource_args
      (Some
         (json_of {|{"server":"  hosted  ","cursor":"  next-page  "}|}))
  in
  check "list_resource_args_normalizes_server_and_cursor"
    (args
    = Ok
        {
          Payload.server = Some "hosted";
          cursor = Some "next-page";
          environment_id = None;
        })

(* template_with_server_serializes_server_field *)
let () =
  let entry =
    Payload.resource_with_server_new (Payload.unscoped "srv")
      (template "memo://{id}" "memo") Payload.Legacy
  in
  check "template_with_server_serializes_server_field"
    (Payload.resource_with_server_to_json entry
    = json_of
        {|{"server":"srv","uriTemplate":"memo://{id}","name":"memo"}|})

(* list_resource_templates_payload_from_all_servers_is_sorted *)
let () =
  let payload =
    Payload.list_resource_templates_payload_from_all_servers
      {
        Payload.by_server =
          [
            (Payload.unscoped "beta", [ template "memo://beta/{id}" "beta" ]);
            (Payload.unscoped "alpha", [ template "memo://alpha/{id}" "alpha" ]);
          ];
        deferred_servers =
          [
            Payload.unscoped "shared";
            Payload.in_environment "env-a" "docs";
            Payload.in_environment "env-b" "docs";
          ];
      }
      Payload.Environment_qualified
  in
  check "list_resource_templates_payload_from_all_servers_is_sorted"
    (payload
    = json_of
        {|{"resourceTemplates":[{"server":"alpha","uriTemplate":"memo://alpha/{id}","name":"alpha"},{"server":"beta","uriTemplate":"memo://beta/{id}","name":"beta"}],"deferredServers":["shared",{"server":"docs","environment_id":"env-a"},{"server":"docs","environment_id":"env-b"}]}|})

(* serialize_function_output_preserves_small_payload *)
let () =
  let payload = json_of {|{"server":"hosted","resources":[]}|} in
  let expected = Json.to_string payload in
  let output = Dispatch.serialize_function_output payload (Trunc.Bytes 1024) in
  check "serialize_function_output_preserves_small_payload"
    (Dispatch.resource_output_log_output output = expected)

(* serialize_function_output_caps_read_resource_payload *)
let () =
  let truncation_policy = Trunc.Bytes 8000 in
  let payload =
    Payload.read_resource_payload_json (Payload.unscoped "hosted")
      ~uri:"skill://large/SKILL.md"
      ~result:
        (Json.Object
           [
             ( "contents",
               Json.Array
                 [
                   Json.Object
                     [
                       ("uri", Json.String "skill://large/SKILL.md");
                       ("mimeType", Json.String "text/markdown");
                       ("text", Json.String (String.make 16000 'x'));
                     ];
                 ] );
           ])
      Payload.Legacy
  in
  let serialized = Json.to_string payload in
  let expected =
    Trunc.truncate_text serialized
      (Trunc.with_serialization_allowance truncation_policy)
  in
  let output =
    Dispatch.serialize_function_output payload truncation_policy
  in
  let args = Registry.Function_payload { arguments = "{}" } in
  let bounded_item =
    Ctx.function_to_response_item
      (Ctx.function_from_text
         (Dispatch.resource_output_log_output output)
         output.Dispatch.bounded_success)
      ~call_id:"read" args
  in
  let expected_item =
    Ctx.function_to_response_item
      (Ctx.function_from_text expected (Some true))
      ~call_id:"read" args
  in
  check "serialize_function_output_caps_read_resource_payload"
    (expected <> serialized
    && Dispatch.resource_output_log_output output = expected
    && bounded_item = expected_item
    && Dispatch.resource_output_post_tool_use_response output
       = Some (Json.String serialized)
    && Dispatch.resource_output_code_mode_result output
       = Json.String serialized
    && Dispatch.resource_output_success_for_logging output)

(* ---- mcp_resource_spec_tests.rs ---- *)

let mcp_namespace_spec tool : Spec.tool_spec =
  Spec.Namespace
    {
      Spec.name = "mcp_utils";
      description =
        "Discover MCP resources and resource templates, and read resource \
         contents.";
      tools = [ Spec.Namespace_function tool ];
    }

let expected_tool name description properties required : Spec.responses_api_tool
    =
  {
    Spec.name;
    description;
    strict = false;
    defer_loading = None;
    parameters =
      Spec.schema_object properties required (Some (Spec.Additional_bool false));
    output_schema = None;
  }

let () =
  check "list_mcp_resources_tool_matches_expected_spec"
    (Mcp.create_list_mcp_resources_tool Mcp.Mcp_utils false
    = mcp_namespace_spec
        (expected_tool "list_mcp_resources"
           "Lists resources provided by MCP servers. Resources allow servers \
            to share data that provides context to language models, such as \
            files, database schemas, or application-specific information. \
            Prefer resources over web search when possible."
           [
             ( "server",
               Spec.schema_string
                 (Some
                    "MCP server name. Omit to list resources from every \
                     configured server.") );
             ( "cursor",
               Spec.schema_string
                 (Some
                    "Opaque cursor from a previous list_mcp_resources call; \
                     omit for the first page.") );
           ]
           None))

let () =
  check "list_mcp_resource_templates_tool_matches_expected_spec"
    (Mcp.create_list_mcp_resource_templates_tool Mcp.Mcp_utils false
    = mcp_namespace_spec
        (expected_tool "list_mcp_resource_templates"
           "Lists resource templates provided by MCP servers. Parameterized \
            resource templates allow servers to share data that takes \
            parameters and provides context to language models, such as \
            files, database schemas, or application-specific information. \
            Prefer resource templates over web search when possible."
           [
             ( "server",
               Spec.schema_string
                 (Some
                    "MCP server name. Omit to list resource templates from \
                     every configured server.") );
             ( "cursor",
               Spec.schema_string
                 (Some
                    "Opaque cursor from a previous \
                     list_mcp_resource_templates call; omit for the first \
                     page.") );
           ]
           None))

let () =
  check "read_mcp_resource_tool_matches_expected_spec"
    (Mcp.create_read_mcp_resource_tool Mcp.Mcp_utils false true
    = mcp_namespace_spec
        (expected_tool "read_mcp_resource"
           "Read a specific resource from an MCP server given the server \
            name and resource URI."
           [
             ( "server",
               Spec.schema_string (Some "MCP server name exactly as configured.")
             );
             ( "origin_call_id",
               Spec.schema_string
                 (Some
                    "For a resource_link with origin_call_id, copy that ID \
                     and URI and use server 'codex_apps'. Omit for listed \
                     resources.") );
             ( "uri",
               Spec.schema_string
                 (Some
                    "Resource URI from a resource listing or resource_link.")
             );
           ]
           (Some [ "server"; "uri" ])))

(* ---- resident negative probes (fail-open shapes) ---- *)

(* a numeric server must not widen into an aggregate list *)
let () =
  check "probe numeric server rejected"
    (match
       Payload.parse_list_resource_args (Some (json_of {|{"server":123}|}))
     with
    | Error (Registry.Respond_to_model message) ->
        message
        = "failed to parse function arguments: invalid type: integer `123`, \
           expected a string"
    | _ -> false);
  check "probe non-object list args rejected"
    (match Payload.parse_list_resource_args (Some (json_of {|"srv"|})) with
    | Error (Registry.Respond_to_model _) -> true
    | _ -> false);
  check "probe blank server normalizes to aggregate"
    (Payload.parse_list_resource_args (Some (json_of {|{"server":"  "}|}))
    = Ok { Payload.server = None; cursor = None; environment_id = None });
  check "probe read missing uri rejected"
    (match
       Payload.parse_read_resource_args (Some (json_of {|{"server":"srv"}|}))
     with
    | Error (Registry.Respond_to_model message) ->
        message = "failed to parse function arguments: missing field `uri`"
    | _ -> false);
  check "probe invalid json arguments rejected"
    (match Payload.parse_arguments "{nope" with
    | Error (Registry.Respond_to_model _) -> true
    | _ -> false)

(* environment-qualified entry carries environment_id;
   same-name servers sort unscoped before scoped *)
let () =
  let payload =
    Payload.list_resources_payload_from_all_servers
      {
        Payload.by_server =
          [
            ( Payload.in_environment "env-a" "docs",
              [ resource "memo://scoped" "scoped" ] );
            (Payload.unscoped "docs", [ resource "memo://plain" "plain" ]);
          ];
        deferred_servers = [];
      }
      Payload.Environment_qualified
  in
  check "probe scoped sorting and environment_id"
    (payload
    = json_of
        {|{"resources":[{"server":"docs","uri":"memo://plain","name":"plain"},{"server":"docs","environment_id":"env-a","uri":"memo://scoped","name":"scoped"}]}|})

(* run_resource_operation: model text and completed-event
   content are bounded, full text only in the second
   return (code mode / post tool use) *)
let () =
  let completed = ref None in
  let host : Dispatch.resource_host =
    {
      Dispatch.list_resources = (fun _ ~cursor:_ -> Ok Json.Null);
      list_resource_templates = (fun _ ~cursor:_ -> Ok Json.Null);
      read_resource =
        (fun _ ~uri:_ ~origin_call_id:_ ->
          Ok
            (Json.Object
               [
                 ( "contents",
                   Json.Array
                     [
                       Json.Object
                         [ ("text", Json.String (String.make 16000 'y')) ];
                     ] );
               ]));
      notify_started = (fun _ -> ());
      notify_completed = (fun _ result -> completed := Some result);
      truncation_policy = Trunc.Bytes 8000;
    }
  in
  let invocation : Dispatch.invocation_record =
    {
      Dispatch.server = "hosted";
      environment_id = None;
      tool = "read_mcp_resource";
      arguments = None;
    }
  in
  let result =
    Dispatch.run_resource_operation host invocation (fun () ->
        match
          host.Dispatch.read_resource
            { Dispatch.server_name = "hosted"; environment_id = None }
            ~uri:"memo://big" ~origin_call_id:None
        with
        | Ok result ->
            Ok
              (Dispatch.read_resource_payload_json ~exposure:Dispatch.Unscoped
                 { Dispatch.server_name = "hosted"; environment_id = None }
                 ~uri:"memo://big" result)
        | Error message -> Error (Registry.Respond_to_model message))
  in
  let event_text =
    match !completed with
    | Some (Ok result) -> (
        match result.Dispatch.content with
        | [ item ] -> (
            match member "text" item with
            | Some (Json.String text) -> text
            | _ -> "")
        | _ -> "")
    | _ -> ""
  in
  check "probe run_resource_operation bounds model and event text"
    (match result with
    | Ok (output, full) ->
        String.length full > 16000
        && output.Registry.text = event_text
        && String.length output.Registry.text < String.length full
        && output.Registry.success = Some true
    | Error _ -> false)

let () =
  Printf.printf "%d/%d checks passed\n%!" (!total - !failures) !total;
  if !failures > 0 then exit 1
