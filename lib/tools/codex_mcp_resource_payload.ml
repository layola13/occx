(* MCP resource payload shapes (core/src/tools/handlers/
   mcp_resource.rs): McpServerKey ordering and exposure
   (codex-mcp/src/server_key.rs + catalog.rs),
   ResourceWithServer / DeferredResourceServer /
   ListResourcesPayload / ListResourceTemplatesPayload /
   ReadResourcePayload serialization, parse_arguments and
   the ListResourceArgs / ReadResourceArgs normalization.
   The operation runner (run_resource_operation /
   serialize_function_output / call_tool_result_from_content)
   lives in Codex_mcp_dispatch, which owns the CallToolResult
   shape; the spec constructors live in Codex_mcp_tools
   (mcp_resource_spec.rs, messages=None is the identity
   there, per with_catalog_tool_message).
   ococ overlap: none (opencode has no MCP resource listing
   payload); registered only. *)

module Json = Codex_json
module Registry = Codex_registry

(* ---- McpServerKey (server_key.rs) ---- *)

type server_key = {
  name : string;
  scoped_environment_id : string option;
}

let unscoped name = { name; scoped_environment_id = None }

let in_environment environment name =
  { name; scoped_environment_id = Some environment }

(* Derived Ord: name first, then scoped_environment_id with
   None < Some, then the environment string. *)
let compare_server_key left right =
  match String.compare left.name right.name with
  | 0 -> (
      match (left.scoped_environment_id, right.scoped_environment_id) with
      | None, None -> 0
      | None, Some _ -> -1
      | Some _, None -> 1
      | Some a, Some b -> String.compare a b)
  | order -> order

(* ---- McpServerExposure (catalog.rs) ---- *)

type exposure = Legacy | Environment_qualified

let exposure_environment_id exposure key =
  match exposure with
  | Legacy -> None
  | Environment_qualified -> key.scoped_environment_id

(* ---- ResourceWithServer<T> ---- *)

type 'a resource_with_server = {
  server : string;
  environment_id : string option;
  resource : 'a;
}

let resource_with_server_new key resource exposure =
  {
    server = key.name;
    environment_id = exposure_environment_id exposure key;
    resource;
  }

let resource_with_server_from_server key resources exposure =
  List.map
    (fun resource -> resource_with_server_new key resource exposure)
    resources

(* from_all_servers: entries sorted by McpServerKey, each
   server's resources kept in their listed order. *)
let resource_with_server_from_all_servers resources_by_server exposure =
  let entries =
    List.sort
      (fun (left, _) (right, _) -> compare_server_key left right)
      resources_by_server
  in
  List.concat_map
    (fun (key, resources) ->
      resource_with_server_from_server key resources exposure)
    entries

(* serde flatten: server, then environment_id when present,
   then the resource's own fields. *)
let resource_with_server_to_json entry =
  let head =
    ("server", Json.String entry.server)
    :: (match entry.environment_id with
        | Some id -> [ ("environment_id", Json.String id) ]
        | None -> [])
  in
  match entry.resource with
  | Json.Object fields -> Json.Object (head @ fields)
  | _ -> Json.Object head

(* ---- DeferredResourceServer (untagged) ---- *)

let deferred_server_to_json key exposure =
  match exposure_environment_id exposure key with
  | Some environment_id ->
      Json.Object
        [
          ("server", Json.String key.name);
          ("environment_id", Json.String environment_id);
        ]
  | None -> Json.String key.name

(* ---- McpResourceListing<T> (codex-mcp) ---- *)

type resource_listing = {
  by_server : (server_key * Json.t list) list;
  deferred_servers : server_key list;
}

(* ---- ListResourcesPayload / ListResourceTemplatesPayload ---- *)

let list_payload_json ~field ~server ~environment_id ~entries ~next_cursor
    ~deferred_servers =
  Json.Object
    ((match server with
      | None -> []
      | Some server -> [ ("server", Json.String server) ])
    @ (match environment_id with
       | None -> []
       | Some id -> [ ("environment_id", Json.String id) ])
    @ [ (field, Json.Array (List.map resource_with_server_to_json entries)) ]
    @ (match next_cursor with
       | None -> []
       | Some cursor -> [ ("nextCursor", Json.String cursor) ])
    @
    if deferred_servers = [] then []
    else [ ("deferredServers", Json.Array deferred_servers) ])

let list_resources_payload_from_single_server key ~resources ~next_cursor
    exposure =
  list_payload_json ~field:"resources" ~server:(Some key.name)
    ~environment_id:(exposure_environment_id exposure key)
    ~entries:(resource_with_server_from_server key resources exposure)
    ~next_cursor ~deferred_servers:[]

let list_resources_payload_from_all_servers listing exposure =
  list_payload_json ~field:"resources" ~server:None ~environment_id:None
    ~entries:
      (resource_with_server_from_all_servers listing.by_server exposure)
    ~next_cursor:None
    ~deferred_servers:
      (List.map
         (fun key -> deferred_server_to_json key exposure)
         listing.deferred_servers)

let list_resource_templates_payload_from_single_server key ~templates
    ~next_cursor exposure =
  list_payload_json ~field:"resourceTemplates" ~server:(Some key.name)
    ~environment_id:(exposure_environment_id exposure key)
    ~entries:(resource_with_server_from_server key templates exposure)
    ~next_cursor ~deferred_servers:[]

let list_resource_templates_payload_from_all_servers listing exposure =
  list_payload_json ~field:"resourceTemplates" ~server:None
    ~environment_id:None
    ~entries:
      (resource_with_server_from_all_servers listing.by_server exposure)
    ~next_cursor:None
    ~deferred_servers:
      (List.map
         (fun key -> deferred_server_to_json key exposure)
         listing.deferred_servers)

(* ---- ReadResourcePayload ---- *)

let read_resource_payload_json key ~uri ~result exposure =
  let head =
    ("server", Json.String key.name)
    :: (match exposure_environment_id exposure key with
        | Some id -> [ ("environment_id", Json.String id) ]
        | None -> [])
    @ [ ("uri", Json.String uri) ]
  in
  match result with
  | Json.Object fields -> Json.Object (head @ fields)
  | _ -> Json.Object head

(* ---- parse_arguments / argument normalization ---- *)

let parse_arguments raw_args =
  if String.trim raw_args = "" then Ok None
  else
    match Json.of_string raw_args with
    | Ok Json.Null -> Ok None
    | Ok value -> Ok (Some value)
    | Error err ->
        Error
          (Registry.Respond_to_model
             ("failed to parse function arguments: " ^ err))

let normalize_optional_string = function
  | None -> None
  | Some value ->
      let trimmed = String.trim value in
      if trimmed = "" then None else Some trimmed

let normalize_required_string field value =
  match normalize_optional_string (Some value) with
  | Some normalized -> Ok normalized
  | None ->
      Error
        (Registry.Respond_to_model (Printf.sprintf "%s must be provided" field))

(* serde field typing: an Option<String> field accepts a
   missing field or null, rejects any other JSON type --
   never silently drops it to None (a numeric [server]
   must not widen into an aggregate list). *)
let invalid_type_wording = function
  | Json.Null -> "null"
  | Json.Bool value -> Printf.sprintf "boolean `%b`" value
  | Json.Int value -> Printf.sprintf "integer `%d`" value
  | Json.Float value -> Printf.sprintf "floating point `%g`" value
  | Json.String value -> Printf.sprintf "string \"%s\"" value
  | Json.Array _ -> "sequence"
  | Json.Object _ -> "map"
  | Json.Raw_number text -> Printf.sprintf "number `%s`" text

let parse_error message =
  Error
    (Registry.Respond_to_model
       ("failed to parse function arguments: " ^ message))

let optional_string_field name json =
  match Json.member name json with
  | None | Some Json.Null -> Ok None
  | Some (Json.String value) -> Ok (Some value)
  | Some other ->
      parse_error
        (Printf.sprintf "invalid type: %s, expected a string"
           (invalid_type_wording other))

let required_string_field name json =
  match Json.member name json with
  | None -> parse_error (Printf.sprintf "missing field `%s`" name)
  | Some (Json.String value) -> Ok value
  | Some other ->
      parse_error
        (Printf.sprintf "invalid type: %s, expected a string"
           (invalid_type_wording other))

type list_resource_args = {
  server : string option;
  cursor : string option;
  environment_id : string option;
}

let list_resource_args_normalized args =
  {
    server = normalize_optional_string args.server;
    cursor = normalize_optional_string args.cursor;
    environment_id = normalize_optional_string args.environment_id;
  }

(* ListResourceArgs::parse = parse_args_with_default +
   normalized.  A non-object argument value is a serde type
   error, not the default. *)
let parse_list_resource_args arguments =
  match arguments with
  | None -> Ok { server = None; cursor = None; environment_id = None }
  | Some (Json.Object _ as json) -> (
      match
        ( optional_string_field "server" json,
          optional_string_field "cursor" json,
          optional_string_field "environment_id" json )
      with
      | Ok server, Ok cursor, Ok environment_id ->
          Ok (list_resource_args_normalized { server; cursor; environment_id })
      | Error _ as e, _, _ | _, (Error _ as e), _ | _, _, (Error _ as e) -> e)
  | Some other ->
      parse_error
        (Printf.sprintf "invalid type: %s, expected struct ListResourceArgs"
           (invalid_type_wording other))

type read_resource_args = {
  server : string;
  uri : string;
  origin_call_id : string option;
  environment_id : string option;
}

(* ReadResourceArgs::parse = parse_args + required-string
   normalization (server, then origin_call_id, then uri, in
   upstream field order). *)
let parse_read_resource_args arguments =
  match arguments with
  | None -> parse_error "expected value"
  | Some (Json.Object _ as json) -> (
      match
        ( required_string_field "server" json,
          required_string_field "uri" json,
          optional_string_field "origin_call_id" json,
          optional_string_field "environment_id" json )
      with
      | Ok server, Ok uri, Ok origin_call_id, Ok environment_id -> (
          match normalize_required_string "server" server with
          | Error _ as e -> e
          | Ok server -> (
              let origin_call_id =
                match origin_call_id with
                | None -> Ok None
                | Some id -> (
                    match normalize_required_string "origin_call_id" id with
                    | Ok id -> Ok (Some id)
                    | Error _ as e -> e)
              in
              match origin_call_id with
              | Error _ as e -> e
              | Ok origin_call_id -> (
                  match normalize_required_string "uri" uri with
                  | Error _ as e -> e
                  | Ok uri ->
                      Ok
                        {
                          server;
                          uri;
                          origin_call_id;
                          environment_id =
                            normalize_optional_string environment_id;
                        })))
      | Error _ as e, _, _, _
      | _, (Error _ as e), _, _
      | _, _, (Error _ as e), _
      | _, _, _, (Error _ as e) ->
          e)
  | Some other ->
      parse_error
        (Printf.sprintf "invalid type: %s, expected struct ReadResourceArgs"
           (invalid_type_wording other))
