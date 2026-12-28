(* MCP tool surface: naming, definitions, resource tools,
   plugin-install discovery, dynamic tools.
   Upstream: codex-rs/codex-mcp/src/tools.rs (ToolInfo,
   normalize_tools_for_model_with_prefix, ToolFilter),
   codex-mcp/src/mcp/mod.rs (sanitize_responses_api_tool_name),
   tools/src/{mcp_tool,dynamic_tool,tool_definition,
   tool_discovery,request_plugin_install}.rs,
   core/src/tools/handlers/{mcp,mcp_resource_spec,
   list_available_plugins_to_install_spec,
   request_plugin_install_spec}.rs, core/src/tools/mod.rs
   (flat_tool_name), core/src/tools/hook_names.rs (hook name).
   ococ reuse: sha1_hex copied unchanged from lib/project_id.ml
   (also lib/mcp_wiring.ml); ococ MCP wiring itself is
   opencode-shaped and not reused. Execution of MCP calls
   (handlers/mcp.rs handle, mcp_tool_call.rs) is session/MCP
   transport wiring — surface only here. *)

module Json = Codex_json
module Spec = Codex_tool_spec

(* SHA-1 hex, copied from ococ lib/project_id.ml. *)
let sha1_hex text =
  let module I = Int32 in
  let ( +: ) = I.add in
  let ( ^: ) = I.logxor in
  let ( &: ) = I.logand in
  let ( |: ) = I.logor in
  let ( ~: ) = I.lognot in
  let rol x n = I.logor (I.shift_left x n) (I.shift_right_logical x (32 - n)) in
  let len = String.length text in
  let bitlen = Int64.mul (Int64.of_int len) 8L in
  let pad_len = (56 - ((len + 1) mod 64) + 64) mod 64 in
  let total = len + 1 + pad_len + 8 in
  let msg = Bytes.make total '\x00' in
  Bytes.blit_string text 0 msg 0 len;
  Bytes.set msg len '\x80';
  for i = 0 to 7 do
    Bytes.set msg (total - 1 - i)
      (Char.chr
         (Int64.to_int (Int64.logand (Int64.shift_right_logical bitlen (8 * i)) 0xffL)))
  done;
  let h =
    [|
      0x67452301l; 0xefcdab89l; 0x98badcfel; 0x10325476l; 0xc3d2e1f0l;
    |]
  in
  let w = Array.make 80 0l in
  for block = 0 to total / 64 - 1 do
    for i = 0 to 15 do
      let o = block * 64 + i * 4 in
      w.(i) <-
        I.logor
          (I.shift_left (I.of_int (Char.code (Bytes.get msg o))) 24)
          (I.logor
             (I.shift_left (I.of_int (Char.code (Bytes.get msg (o + 1)))) 16)
             (I.logor
                (I.shift_left (I.of_int (Char.code (Bytes.get msg (o + 2)))) 8)
                (I.of_int (Char.code (Bytes.get msg (o + 3))))))
    done;
    for i = 16 to 79 do
      w.(i) <- rol (w.(i - 3) ^: w.(i - 8) ^: w.(i - 14) ^: w.(i - 16)) 1
    done;
    let a = ref h.(0) and b = ref h.(1) and c = ref h.(2) in
    let d = ref h.(3) and e = ref h.(4) in
    for i = 0 to 79 do
      let f, k =
        if i < 20 then
          ((!b &: !c) |: (~: !b &: !d), 0x5a827999l)
        else if i < 40 then (!b ^: !c ^: !d, 0x6ed9eba1l)
        else if i < 60 then
          ((!b &: !c) |: (!b &: !d) |: (!c &: !d), 0x8f1bbcdcl)
        else (!b ^: !c ^: !d, 0xca62c1d6l)
      in
      let tmp = rol !a 5 +: f +: !e +: k +: w.(i) in
      e := !d;
      d := !c;
      c := rol !b 30;
      b := !a;
      a := tmp
    done;
    h.(0) <- h.(0) +: !a;
    h.(1) <- h.(1) +: !b;
    h.(2) <- h.(2) +: !c;
    h.(3) <- h.(3) +: !d;
    h.(4) <- h.(4) +: !e
  done;
  let buf = Buffer.create 40 in
  Array.iter (fun x -> Buffer.add_string buf (Printf.sprintf "%08lx" x)) h;
  Buffer.contents buf


(* ---- naming (codex-mcp/src/tools.rs, mcp/mod.rs) ---- *)

let legacy_mcp_tool_name_prefix = "mcp__"
let mcp_tool_name_delimiter = "__"
let max_tool_name_length = 128
let callable_name_hash_len = 12
let max_mcp_tool_description_bytes = 1_000
let max_mcp_namespace_description_bytes = 512 * 1024
let max_agent_plugin_mcp_namespace_description_bytes = 1_000

(* Responses API tool names must match ^[a-zA-Z0-9_-]+$ upstream;
   sanitize replaces every other char with '_' (note: '-' is
   also replaced by this implementation). *)
let sanitize_responses_api_tool_name name =
  let buf = Buffer.create (String.length name) in
  String.iter
    (fun c ->
      if
        (c >= 'a' && c <= 'z')
        || (c >= 'A' && c <= 'Z')
        || (c >= '0' && c <= '9')
        || c = '_'
      then Buffer.add_char buf c
      else Buffer.add_char buf '_')
    name;
  let sanitized = Buffer.contents buf in
  if sanitized = "" then "_" else sanitized

let callable_namespace_with_prefix namespace prefix_mcp_tool_names =
  if
    (not prefix_mcp_tool_names)
    || String.length namespace >= 5
       && String.sub namespace 0 5 = legacy_mcp_tool_name_prefix
  then namespace
  else legacy_mcp_tool_name_prefix ^ namespace

let callable_name_hash_suffix raw_identity =
  "_" ^ String.sub (sha1_hex raw_identity) 0 callable_name_hash_len

let append_hash_suffix value raw_identity =
  value ^ callable_name_hash_suffix raw_identity

let append_namespace_hash_suffix namespace raw_identity =
  let n = String.length namespace in
  if n >= 2 && String.sub namespace (n - 2) 2 = mcp_tool_name_delimiter then
    String.sub namespace 0 (n - 2)
    ^ callable_name_hash_suffix raw_identity
    ^ mcp_tool_name_delimiter
  else append_hash_suffix namespace raw_identity

let truncate_name value max_len =
  if String.length value <= max_len then value
  else String.sub value 0 (max 0 max_len)

let fit_callable_parts_with_hash namespace tool_name raw_identity reserved_len
    =
  let suffix = callable_name_hash_suffix raw_identity in
  let max_tool_len =
    max 0 (max_tool_name_length - (String.length namespace + reserved_len))
  in
  if max_tool_len >= String.length suffix then
    ( namespace,
      truncate_name tool_name (max_tool_len - String.length suffix) ^ suffix )
  else
    let max_namespace_len =
      max 0
        (max_tool_name_length - (String.length suffix + reserved_len))
    in
    (truncate_name namespace max_namespace_len, suffix)

let unique_callable_parts namespace tool_name raw_identity used_names
    reserved_len =
  let model_name = namespace ^ tool_name in
  if
    String.length model_name + reserved_len <= max_tool_name_length
    && not (Hashtbl.mem used_names model_name)
  then begin
    Hashtbl.add used_names model_name ();
    (namespace, tool_name)
  end
  else
    let rec attempt n =
      let hash_input =
        if n = 0 then raw_identity
        else raw_identity ^ "\000" ^ string_of_int n
      in
      let namespace, tool_name =
        fit_callable_parts_with_hash namespace tool_name hash_input
          reserved_len
      in
      let model_name = namespace ^ tool_name in
      if Hashtbl.mem used_names model_name then attempt (n + 1)
      else begin
        Hashtbl.add used_names model_name ();
        (namespace, tool_name)
      end
    in
    attempt 0

type tool_info = {
  server_name : string;
  raw_tool_name : string;
  callable_namespace : string;
  callable_name : string;
  namespace_description : string option;
  description : string option;
  input_schema : Json.t;
  output_schema : Json.t option;
  supports_parallel_tool_calls : bool;
  connector_id : string option;
  environment_id : string option;
}

let canonical_tool_name info =
  Spec.namespaced info.callable_namespace info.callable_name

let unavailable_to_model_error info =
  Printf.sprintf "MCP tool `%s/%s` is not available to the model"
    info.server_name info.raw_tool_name

type tool_filter = {
  enabled : string list option;
  disabled : string list;
}

let filter_allows filter tool_name =
  (match filter.enabled with
   | Some enabled -> List.mem tool_name enabled
   | None -> true)
  && not (List.mem tool_name filter.disabled)

let filter_tools tools filter =
  List.filter (fun info -> filter_allows filter info.raw_tool_name) tools

(* normalize_tools_for_model_with_prefix: sanitize, prefix,
   hash-disambiguate colliding namespaces/tools, sort by raw
   identity, enforce the 128-byte model-name budget. *)
let normalize_tools_for_model ~prefix_mcp_tool_names
    ~non_prefixed_mcp_tool_servers tools =
  let seen_raw = Hashtbl.create 64 in
  let candidates = ref [] in
  List.iter
    (fun info ->
      let namespace_server_identity =
        match info.environment_id with
        | Some environment ->
            Json.to_string
              (Json.Array [ Json.String environment; Json.String info.server_name ])
        | None -> info.server_name
      in
      let raw_namespace_identity =
        Printf.sprintf "%s\000%s\000%s" namespace_server_identity
          info.callable_namespace
          (match info.connector_id with Some id -> id | None -> "")
      in
      let raw_tool_identity =
        Printf.sprintf "%s\000%s\000%s" raw_namespace_identity
          info.callable_name info.raw_tool_name
      in
      if not (Hashtbl.mem seen_raw raw_tool_identity) then begin
        Hashtbl.add seen_raw raw_tool_identity ();
        let namespace =
          match info.environment_id with
          | Some environment ->
              String.sub (sha1_hex environment) 0 callable_name_hash_len
              ^ mcp_tool_name_delimiter ^ info.callable_namespace
          | None -> info.callable_namespace
        in
        let callable_namespace =
          callable_namespace_with_prefix
            (sanitize_responses_api_tool_name namespace)
            (prefix_mcp_tool_names
            && not (List.mem info.server_name non_prefixed_mcp_tool_servers))
        in
        candidates :=
          ( info,
            callable_namespace,
            sanitize_responses_api_tool_name info.callable_name,
            raw_namespace_identity,
            raw_tool_identity )
          :: !candidates
      end)
    tools;
  let candidates = List.rev !candidates in
  let colliding key_of =
    let by_base = Hashtbl.create 64 in
    List.iter
      (fun cand ->
        let base, identity = key_of cand in
        let existing =
          match Hashtbl.find_opt by_base base with
          | Some ids -> ids
          | None -> []
        in
        if not (List.mem identity existing) then
          Hashtbl.replace by_base base (identity :: existing))
      candidates;
    Hashtbl.fold
      (fun base ids acc -> if List.length ids > 1 then base :: acc else acc)
      by_base []
  in
  let colliding_namespaces =
    colliding (fun (_, ns, _, raw_ns, _) -> (ns, raw_ns))
  in
  let candidates =
    List.map
      (fun (info, ns, name, raw_ns, raw_tool) ->
        let ns =
          if List.mem ns colliding_namespaces then
            append_namespace_hash_suffix ns raw_ns
          else ns
        in
        (info, ns, name, raw_ns, raw_tool))
      candidates
  in
  let colliding_tools =
    colliding (fun (_, ns, name, _, raw_tool) -> (ns ^ "\000" ^ name, raw_tool))
  in
  let candidates =
    List.map
      (fun (info, ns, name, raw_ns, raw_tool) ->
        let name =
          if List.mem (ns ^ "\000" ^ name) colliding_tools then
            append_hash_suffix name raw_tool
          else name
        in
        (info, ns, name, raw_ns, raw_tool))
      candidates
  in
  let candidates =
    List.sort
      (fun (_, _, _, _, a) (_, _, _, _, b) -> String.compare a b)
      candidates
  in
  let used_names = Hashtbl.create 64 in
  List.map
    (fun (info, ns, name, _, raw_tool) ->
      let callable_namespace, callable_name =
        unique_callable_parts ns name raw_tool used_names
          (String.length mcp_tool_name_delimiter)
      in
      { info with callable_namespace; callable_name })
    candidates

(* flat_tool_name (core/src/tools/mod.rs): namespace concatenated
   directly (MCP namespaces carry their trailing delimiter in
   legacy shapes); default namespace is the bare name. *)
let flat_tool_name (tool_name : Spec.tool_name) =
  match tool_name.Spec.namespace with
  | None -> tool_name.Spec.name
  | Some ns when ns = Spec.default_function_namespace -> tool_name.Spec.name
  | Some ns -> ns ^ tool_name.Spec.name

(* HookToolName for MCP (handlers/mcp.rs): mcp__<server>__<tool>
   shape — namespace and name joined with "__" unless the
   namespace already ends with it. *)
let hook_tool_name (tool_name : Spec.tool_name) =
  match tool_name.Spec.namespace with
  | None -> tool_name.Spec.name
  | Some ns ->
      let n = String.length ns in
      if n >= 2 && String.sub ns (n - 2) 2 = mcp_tool_name_delimiter then
        ns ^ tool_name.Spec.name
      else ns ^ mcp_tool_name_delimiter ^ tool_name.Spec.name

(* ---- tool definitions (tools/src/{tool_definition,mcp_tool,
   dynamic_tool}.rs) ---- *)

type tool_definition = {
  name : string;
  description : string;
  input_schema : Spec.json_schema;
  output_schema : Json.t option;
  defer_loading : bool;
}

let definition_renamed definition name = { definition with name }

let definition_into_deferred definition =
  { definition with output_schema = None; defer_loading = true }

let take_bytes_at_char_boundary s max_bytes =
  if String.length s <= max_bytes then s
  else
    let rec back i =
      if i > 0 && Char.code s.[i] land 0xC0 = 0x80 then back (i - 1) else i
    in
    String.sub s 0 (back max_bytes)

(* mcp_call_tool_result_output_schema (tools/src/mcp_tool.rs),
   property order preserved. *)
let mcp_call_tool_result_output_schema structured_content_schema =
  Json.Object
    [
      ("type", Json.String "object");
      ( "properties",
        Json.Object
          [
            ( "content",
              Json.Object
                [
                  ("type", Json.String "array");
                  ("items", Json.Object [ ("type", Json.String "object") ]);
                ] );
            ("structuredContent", structured_content_schema);
            ( "isError",
              Json.Object [ ("type", Json.String "boolean") ] );
            ("_meta", Json.Object [ ("type", Json.String "object") ]);
          ] );
      ("required", Json.Array [ Json.String "content" ]);
      ("additionalProperties", Json.Bool false);
    ]

let ensure_properties_field schema =
  match schema with
  | Json.Object fields -> (
      match List.assoc_opt "properties" fields with
      | Some Json.Null ->
          Json.Object
            (List.map
               (fun (k, v) ->
                 if k = "properties" then (k, Json.Object []) else (k, v))
               fields)
      | Some _ -> schema
      | None -> Json.Object (fields @ [ ("properties", Json.Object []) ]))
  | other -> other

let parse_mcp_tool ?description_limit ?schema_max_bytes (info : tool_info) : tool_definition =
  let ({ input_schema = raw_input_schema; _ } : tool_info) = info in
  let input_schema = ensure_properties_field raw_input_schema in
  {
    name = info.raw_tool_name;
    description =
      (match info.description with
       | Some description -> (
           match description_limit with
           | Some limit -> take_bytes_at_char_boundary description limit
           | None -> description)
       | None -> "");
    input_schema =
      Codex_json_schema.parse_external_tool_input_schema
        ?max_bytes:schema_max_bytes input_schema;
    output_schema =
      Some
        (mcp_call_tool_result_output_schema
           (match info.output_schema with
            | Some schema -> schema
            (* from_mcp_output_schema: absent structured
               schema materializes as {}, not null *)
            | None -> Json.Object []));
    defer_loading = false;
  }

let parse_agent_plugin_mcp_tool info =
  parse_mcp_tool ~description_limit:max_mcp_tool_description_bytes info

type dynamic_tool_spec = {
  name : string;
  description : string;
  input_schema : Json.t;
  output_schema : Json.t option;
  defer_loading : bool;
}

(* Upstream parse_dynamic_tool returns
   Result<ToolDefinition, serde_json::Error>: an input
   schema that fails to parse is an error, never a
   silently substituted schema.  The result variant is
   the faithful surface; the wrapper below keeps the
   prior signature for existing callers. *)
let parse_dynamic_tool_result (tool : dynamic_tool_spec) :
    (tool_definition, string) result =
  let ({ name; description; input_schema = raw_input_schema; _ } : dynamic_tool_spec) = tool in
  match
    Codex_json_schema.parse_external_tool_input_schema_result
      raw_input_schema
  with
  | Error e -> Error e
  | Ok (input_schema, _hints) ->
      Ok
        {
          name;
          description;
          input_schema;
          output_schema =
            (match tool.output_schema with
             | Some schema ->
                 Some (mcp_call_tool_result_output_schema schema)
             | None -> None);
          defer_loading = tool.defer_loading;
        }

let parse_dynamic_tool (tool : dynamic_tool_spec) : tool_definition =
  let ({ name; description; input_schema = raw_input_schema; _ } : dynamic_tool_spec) = tool in
  {
    name;
    description;
    input_schema =
      Codex_json_schema.parse_external_tool_input_schema raw_input_schema;
    output_schema =
      (match tool.output_schema with
       | Some schema -> Some (mcp_call_tool_result_output_schema schema)
       | None -> None);
    defer_loading = tool.defer_loading;
  }

(* mcp_tool_to_responses_api_tool / deferred variant
   (tools/src/responses_api.rs): namespace spec carrying the
   single function tool. *)
let mcp_tool_to_spec ?(deferred = false) (info : tool_info) =
  let definition = parse_mcp_tool info in
  let tool : Spec.responses_api_tool =
    {
      Spec.name = info.callable_name;
      description = definition.description;
      strict = false;
      defer_loading = (if deferred then Some true else None);
      parameters = definition.input_schema;
      output_schema = (if deferred then None else definition.output_schema);
    }
  in
  Spec.Namespace
    {
      Spec.name = info.callable_namespace;
      description =
        (match info.namespace_description with
         | Some description ->
             take_bytes_at_char_boundary description
               max_mcp_namespace_description_bytes
         | None -> Spec.default_namespace_description info.callable_namespace);
      tools = [ Spec.Namespace_function tool ];
    }

(* ---- MCP resource tools (handlers/mcp_resource_spec.rs) ---- *)

let mcp_resource_namespace = "mcp_utils"
let deferred_mcp_resource_tools = "deferred_mcp_resource_tools"
let list_resources_tool_name = "list_mcp_resources"
let list_resource_templates_tool_name = "list_mcp_resource_templates"
let read_resource_tool_name = "read_mcp_resource"

type mcp_resource_tool_namespace = Functions | Mcp_utils

let mcp_resource_tool_namespace_of_name name =
  if
    name = list_resources_tool_name
    || name = list_resource_templates_tool_name
    || name = read_resource_tool_name
  then Some mcp_resource_namespace
  else None

let resource_tool_spec namespace (tool : Spec.responses_api_tool)
    include_environment_id =
  let tool =
    if include_environment_id then
      let properties =
        match tool.Spec.parameters.Spec.properties with
        | Some props -> props
        | None -> []
      in
      {
        tool with
        Spec.parameters =
          {
            tool.Spec.parameters with
            Spec.properties =
              Some
                (Spec.sort_properties
                   (("environment_id",
                     Spec.schema_string
                       (Some
                          "Environment ID from resource listings or \
                           environment context. Use with a server name. \
                           Required for environment-owned servers when \
                           multiple environments are attached. Omit for \
                           shared servers."))
                   :: properties));
          };
      }
    else tool
  in
  match namespace with
  | Functions -> Spec.Function tool
  | Mcp_utils ->
      Spec.Namespace
        {
          Spec.name = mcp_resource_namespace;
          description =
            "Discover MCP resources and resource templates, and read \
             resource contents.";
          tools = [ Spec.Namespace_function tool ];
        }

let string_tool name description properties required : Spec.responses_api_tool =
  {
    Spec.name;
    description;
    strict = false;
    defer_loading = None;
    parameters =
      Spec.schema_object properties required
        (Some (Spec.Additional_bool false));
    output_schema = None;
  }

let create_list_mcp_resources_tool namespace include_environment_id =
  resource_tool_spec namespace
    (string_tool list_resources_tool_name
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
       None)
    include_environment_id

let create_list_mcp_resource_templates_tool namespace include_environment_id =
  resource_tool_spec namespace
    (string_tool list_resource_templates_tool_name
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
                 list_mcp_resource_templates call; omit for the first page.") );
       ]
       None)
    include_environment_id

let create_read_mcp_resource_tool namespace include_environment_id
    include_origin_call_id =
  let server, uri =
    if include_origin_call_id then
      ( "MCP server name exactly as configured.",
        "Resource URI from a resource listing or resource_link." )
    else
      ( "MCP server name exactly as configured. Must match the 'server' \
         field returned by list_mcp_resources.",
        "Resource URI to read. Must be one of the URIs returned by \
         list_mcp_resources." )
  in
  let properties =
    [
      ("server", Spec.schema_string (Some server));
      ("uri", Spec.schema_string (Some uri));
    ]
  in
  let properties =
    if include_origin_call_id then
      ( "origin_call_id",
        Spec.schema_string
          (Some
             "For a resource_link with origin_call_id, copy that ID and \
              URI and use server 'codex_apps'. Omit for listed resources.") )
      :: properties
    else properties
  in
  resource_tool_spec namespace
    (string_tool read_resource_tool_name
       "Read a specific resource from an MCP server given the server name \
        and resource URI."
       properties (Some [ "server"; "uri" ]))
    include_environment_id

(* ---- plugin-install discovery (tools/src/tool_discovery.rs,
   request_plugin_install.rs; handlers/*_spec.rs) ---- *)

let list_available_plugins_to_install_tool_name =
  "list_available_plugins_to_install"

let request_plugin_install_tool_name = "request_plugin_install"
let request_plugin_install_approval_kind_value = "tool_suggestion"
let request_plugin_install_persist_key = "persist"
let request_plugin_install_persist_always_value = "always"
let tui_client_name = "codex-tui"

type discoverable_tool_type = Connector | Plugin
type discoverable_tool_action = Install | Enable

let discoverable_tool_type_to_string = function
  | Connector -> "connector"
  | Plugin -> "plugin"

let discoverable_tool_action_to_string = function
  | Install -> "install"
  | Enable -> "enable"

type discoverable_connector_info = {
  id : string;
  name : string;
  description : string option;
  install_url : string option;
}

type discoverable_plugin_info = {
  id : string;
  remote_plugin_id : string option;
  name : string;
  description : string option;
  has_skills : bool;
  mcp_server_names : string list;
  app_connector_ids : string list;
}

type discoverable_tool =
  | Discoverable_connector of discoverable_connector_info
  | Discoverable_plugin of discoverable_plugin_info

let filter_discoverable_tools_for_client tools app_server_client_name =
  if app_server_client_name <> Some tui_client_name then tools
  else
    List.filter
      (function Discoverable_plugin _ -> false | Discoverable_connector _ -> true)
      tools

type request_plugin_install_entry = {
  id : string;
  name : string;
  description : string option;
  tool_type : discoverable_tool_type;
  has_skills : bool;
  mcp_server_names : string list;
  app_connector_ids : string list;
}

let collect_request_plugin_install_entries tools =
  List.map
    (function
      | Discoverable_connector connector ->
          {
            id = connector.id;
            name = connector.name;
            description = connector.description;
            tool_type = Connector;
            has_skills = false;
            mcp_server_names = [];
            app_connector_ids = [];
          }
      | Discoverable_plugin plugin ->
          {
            id = plugin.id;
            name = plugin.name;
            description = plugin.description;
            tool_type = Plugin;
            has_skills = plugin.has_skills;
            mcp_server_names = plugin.mcp_server_names;
            app_connector_ids = plugin.app_connector_ids;
          })
    tools

let entry_to_json entry =
  Json.Object
    [
      ("id", Json.String entry.id);
      ("name", Json.String entry.name);
      ( "description",
        match entry.description with
        | Some d -> Json.String d
        | None -> Json.Null );
      ( "tool_type",
        Json.String (discoverable_tool_type_to_string entry.tool_type) );
      ("has_skills", Json.Bool entry.has_skills);
      ( "mcp_server_names",
        Json.Array (List.map (fun s -> Json.String s) entry.mcp_server_names) );
      ( "app_connector_ids",
        Json.Array (List.map (fun s -> Json.String s) entry.app_connector_ids) );
    ]

let create_list_available_plugins_to_install_tool () =
  Spec.Function
    {
      Spec.name = list_available_plugins_to_install_tool_name;
      description =
        Printf.sprintf
          "# List plugin/connector install candidates\n\n\
           Use this tool only when both are true:\n\
           - The user explicitly asks to use a specific plugin or \
           connector that is not already available in the current context \
           or active `tools` list.\n\
           - `%s` is not available, or it has already been called and did \
           not find or make the requested tool callable.\n\n\
           Returns known plugins and connectors that can be passed to \
           `%s`. When both a plugin and a connector match, prefer the \
           plugin; use the connector only when its corresponding plugin \
           is already installed.\n"
          Codex_tool_search.tool_search_tool_name
          request_plugin_install_tool_name;
      strict = false;
      defer_loading = None;
      parameters =
        Spec.schema_object [] (Some [])
          (Some (Spec.Additional_bool false));
      output_schema = None;
    }

type tool_suggest_presentation = List_tool | Recommendation_context

let create_request_plugin_install_tool presentation =
  let properties, required, description =
    match presentation with
    | List_tool ->
        ( [
            ( "tool_type",
              Spec.schema_string
                (Some
                   "Type of discoverable tool to suggest. Use \"connector\" \
                    or \"plugin\".") );
            ( "action_type",
              Spec.schema_string
                (Some "Suggested action for the tool. Use \"install\".") );
            ( "tool_id",
              Spec.schema_string (Some "Connector or plugin id to suggest.") );
            ( "suggest_reason",
              Spec.schema_string
                (Some
                   "Concise one-line user-facing reason why this plugin or \
                    connector can help with the current request.") );
          ],
          [ "tool_type"; "action_type"; "tool_id"; "suggest_reason" ],
          Printf.sprintf
            "# Request plugin/connector install\n\n\
             Use this tool only after `%s` returns a plugin or connector \
             that exactly matches the user's explicit request.\n\n\
             Do not use it for adjacent capabilities, broad \
             recommendations, or tools that merely seem useful. Pass the \
             returned `tool_type` through directly, and pass the returned \
             `id` as `tool_id`.\n\n\
             IMPORTANT: DO NOT call this tool in parallel with other tools."
            list_available_plugins_to_install_tool_name )
    | Recommendation_context ->
        ( [
            ( "plugin_id",
              Spec.schema_string
                (Some
                   "The parenthesized plugin ID from the \
                    `<recommended_plugins>` list.") );
            ( "suggest_reason",
              Spec.schema_string
                (Some
                   "Concise one-line user-facing reason why this plugin can \
                    help with the current request.") );
          ],
          [ "plugin_id"; "suggest_reason" ],
          "# Suggest a recommended plugin installation\n\n\
           Use this tool only when all of the following are true:\n\
           - The user explicitly asks to use a specific plugin that is \
           not already available in the current context or active `tools` \
           list.\n\
           - Tool search has already been exhausted and did not find or \
           make the requested tool callable.\n\
           - The plugin is listed in `<recommended_plugins>`.\n\n\
           Do not use it for adjacent capabilities, broad recommendations, \
           or plugins that merely seem useful. Briefly explain why the \
           plugin can help with the current request in `suggest_reason`.\n\n\
           IMPORTANT: DO NOT call this tool in parallel with other tools." )
  in
  Spec.Function
    {
      Spec.name = request_plugin_install_tool_name;
      description;
      strict = false;
      defer_loading = None;
      parameters =
        Spec.schema_object properties (Some required)
          (Some (Spec.Additional_bool false));
      output_schema = None;
    }

type request_plugin_install_args = {
  tool_type : discoverable_tool_type;
  action_type : discoverable_tool_action;
  tool_id : string;
  suggest_reason : string;
}

type request_plugin_install_result = {
  completed : bool;
  user_confirmed : bool;
  tool_type : discoverable_tool_type;
  action_type : discoverable_tool_action;
  tool_id : string;
  tool_name : string;
  suggest_reason : string;
}

let result_to_json result =
  Json.Object
    [
      ("completed", Json.Bool result.completed);
      ("user_confirmed", Json.Bool result.user_confirmed);
      ( "tool_type",
        Json.String (discoverable_tool_type_to_string result.tool_type) );
      ( "action_type",
        Json.String (discoverable_tool_action_to_string result.action_type) );
      ("tool_id", Json.String result.tool_id);
      ("tool_name", Json.String result.tool_name);
      ("suggest_reason", Json.String result.suggest_reason);
    ]
