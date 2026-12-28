(* Tool declaration model.
   Upstream: codex-rs/tools/src/tool_spec.rs (ToolSpec),
   codex-rs/tools/src/responses_api.rs (ResponsesApiTool,
   FreeformTool, ResponsesApiNamespace, LoadableToolSpec),
   codex-rs/tools/src/json_schema/types.rs (JsonSchema),
   codex-rs/protocol/src/tool_name.rs (ToolName,
   DEFAULT_FUNCTION_NAMESPACE).
   Serialization field order and skip-if-none behaviour mirror
   the serde derives upstream. *)

module Json = Codex_json

(* ---- ToolName (protocol/src/tool_name.rs) ---- *)

let default_function_namespace = "functions"

type tool_name = { namespace : string option; name : string }

let plain name = { namespace = None; name }
let namespaced namespace name = { namespace = Some namespace; name }

(* with_default_namespace: a missing or empty namespace becomes
   the default function namespace; any other namespace is kept
   verbatim (namespaces carry their own separator upstream,
   e.g. "mcp__server__"). *)
let with_default_namespace tn =
  match tn.namespace with
  | None | Some "" -> { tn with namespace = Some default_function_namespace }
  | Some _ -> tn

let is_default_namespace tn =
  match tn.namespace with
  | None | Some "" -> true
  | Some ns -> ns = default_function_namespace

(* Display (protocol/src/tool_name.rs): default-namespace tools
   print bare; other namespaces concatenate with no added
   separator. *)
let tool_name_to_string tn =
  match tn.namespace with
  | Some _ when is_default_namespace tn -> tn.name
  | Some ns -> ns ^ tn.name
  | None -> tn.name

(* flat_tool_name (core/src/tools/mod.rs): same rendering as
   Display, used for hook names and code-mode identifiers. *)
let flat_tool_name = tool_name_to_string

(* Ord (protocol/src/tool_name.rs): compare (namespace, Some
   name) against (name, None) for plain tools, so a plain tool
   sorts by its bare name among namespaces. *)
let compare_tool_name a b =
  let key tn =
    match tn.namespace with
    | Some ns -> (ns, Some tn.name)
    | None -> (tn.name, None)
  in
  compare (key a) (key b)

(* ---- JsonSchema (tools/src/json_schema/types.rs) ---- *)

type primitive_type =
  | TString
  | TNumber
  | TBoolean
  | TInteger
  | TObject
  | TArray
  | TNull

let primitive_type_to_string = function
  | TString -> "string"
  | TNumber -> "number"
  | TBoolean -> "boolean"
  | TInteger -> "integer"
  | TObject -> "object"
  | TArray -> "array"
  | TNull -> "null"

type schema_type = Single of primitive_type | Multiple of primitive_type list

type additional_properties =
  | Additional_bool of bool
  | Additional_schema of json_schema

and code_mode_schema_hint = {
  hint_path : string;
  hint_inferred_type : bool;
  hint_minimum : Json.t option;
  hint_maximum : Json.t option;
}

and json_schema = {
  schema_ref : string option;
  schema_type : schema_type option;
  description : string option;
  encrypted : bool option;
  enum_values : Json.t list option;
  items : json_schema option;
  min_items : int option;
  (* BTreeMap upstream: kept sorted by key. *)
  properties : (string * json_schema) list option;
  required : string list option;
  additional_properties : additional_properties option;
  any_of : json_schema list option;
  one_of : json_schema list option;
  all_of : json_schema list option;
  defs : (string * json_schema) list option;
  definitions : (string * json_schema) list option;
  (* serde-skipped internal fields (types.rs) *)
  code_mode_hints : code_mode_schema_hint list;
  mcp_input_schema_max_bytes : int option;
}

let empty_schema =
  {
    schema_ref = None;
    schema_type = None;
    description = None;
    encrypted = None;
    enum_values = None;
    items = None;
    min_items = None;
    properties = None;
    required = None;
    additional_properties = None;
    any_of = None;
    one_of = None;
    all_of = None;
    defs = None;
    definitions = None;
    code_mode_hints = [];
    mcp_input_schema_max_bytes = None;
  }

let typed ty description =
  { empty_schema with schema_type = Some (Single ty); description }

let schema_string description = typed TString description
let schema_number description = typed TNumber description
let schema_boolean description = typed TBoolean description
let schema_integer description = typed TInteger description
let schema_null description = typed TNull description

let schema_string_enum values description =
  {
    empty_schema with
    schema_type = Some (Single TString);
    description;
    enum_values = Some values;
  }

let schema_array items description =
  {
    empty_schema with
    schema_type = Some (Single TArray);
    description;
    items = Some items;
  }

let sort_properties props =
  List.sort (fun (a, _) (b, _) -> String.compare a b) props

let schema_object properties required additional_properties =
  {
    empty_schema with
    schema_type = Some (Single TObject);
    properties = Some (sort_properties properties);
    required;
    additional_properties;
  }

let schema_any_of variants description =
  { empty_schema with description; any_of = Some variants }

let schema_one_of variants description =
  { empty_schema with description; one_of = Some variants }

let schema_all_of variants description =
  { empty_schema with description; all_of = Some variants }

let with_description schema description = { schema with description }
let with_encrypted schema = { schema with encrypted = Some true }

let rec schema_to_json s =
  let fields = ref [] in
  let push k v = fields := (k, v) :: !fields in
  let push_opt k f = function Some v -> push k (f v) | None -> () in
  (* serde field order in types.rs *)
  push_opt "$ref" (fun v -> Json.String v) s.schema_ref;
  push_opt "type"
    (function
      | Single ty -> Json.String (primitive_type_to_string ty)
      | Multiple tys ->
          Json.Array
            (List.map
               (fun ty -> Json.String (primitive_type_to_string ty))
               tys))
    s.schema_type;
  push_opt "description" (fun v -> Json.String v) s.description;
  push_opt "encrypted" (fun v -> Json.Bool v) s.encrypted;
  push_opt "enum" (fun vs -> Json.Array vs) s.enum_values;
  push_opt "items" schema_to_json s.items;
  push_opt "minItems" (fun v -> Json.Int v) s.min_items;
  push_opt "properties"
    (fun props ->
      Json.Object (List.map (fun (k, v) -> (k, schema_to_json v)) props))
    s.properties;
  push_opt "required"
    (fun rs -> Json.Array (List.map (fun r -> Json.String r) rs))
    s.required;
  push_opt "additionalProperties"
    (function
      | Additional_bool b -> Json.Bool b
      | Additional_schema s -> schema_to_json s)
    s.additional_properties;
  push_opt "anyOf" (fun vs -> Json.Array (List.map schema_to_json vs)) s.any_of;
  push_opt "oneOf" (fun vs -> Json.Array (List.map schema_to_json vs)) s.one_of;
  push_opt "allOf" (fun vs -> Json.Array (List.map schema_to_json vs)) s.all_of;
  push_opt "$defs"
    (fun props ->
      Json.Object (List.map (fun (k, v) -> (k, schema_to_json v)) props))
    s.defs;
  push_opt "definitions"
    (fun props ->
      Json.Object (List.map (fun (k, v) -> (k, schema_to_json v)) props))
    s.definitions;
  Json.Object (List.rev !fields)

(* ---- ToolSpec (tools/src/tool_spec.rs, responses_api.rs) ---- *)

type responses_api_tool = {
  name : string;
  description : string;
  strict : bool;
  defer_loading : bool option;
  parameters : json_schema;
  (* #[serde(skip)] upstream: never serialized. Kept as raw JSON
     (upstream ToolOutputSchema wraps a serde_json::Value). *)
  output_schema : Json.t option;
}

type freeform_tool_format = {
  format_type : string;
  syntax : string;
  definition : string;
}

type freeform_tool = {
  name : string;
  description : string;
  defer_loading : bool option;
  format : freeform_tool_format;
}

type namespace_tool =
  | Namespace_function of responses_api_tool
  | Namespace_custom of freeform_tool

type responses_api_namespace = {
  name : string;
  description : string;
  tools : namespace_tool list;
}

type web_search_filters = { allowed_domains : string list option }

type web_search_user_location = {
  location_type : string;
  country : string option;
  region : string option;
  city : string option;
  timezone : string option;
}

type tool_spec =
  | Function of responses_api_tool
  | Namespace of responses_api_namespace
  | Tool_search of {
      execution : string;
      description : string;
      parameters : json_schema;
    }
  | Web_search of {
      external_web_access : bool option;
      indexed_web_access : bool option;
      filters : web_search_filters option;
      user_location : web_search_user_location option;
      search_context_size : string option;
      search_content_types : string list option;
    }
  | Freeform of freeform_tool

(* LoadableToolSpec: deferred-loading specs (tool_search results). *)
type loadable_tool_spec =
  | Loadable_function of responses_api_tool
  | Loadable_namespace of responses_api_namespace

let loadable_to_tool_spec = function
  | Loadable_function tool -> Function tool
  | Loadable_namespace ns -> Namespace ns

let tool_search_tool_name = "tool_search"

let spec_name = function
  | Function tool -> tool.name
  | Namespace ns -> ns.name
  | Tool_search _ -> "tool_search"
  | Web_search _ -> "web_search"
  | Freeform tool -> tool.name

let default_namespace_description namespace_name =
  if namespace_name = default_function_namespace then ""
  else Printf.sprintf "Tools in the %s namespace." namespace_name

let function_tool_to_json (tool : responses_api_tool) =
  let fields =
    [
      ("name", Json.String tool.name);
      ("description", Json.String tool.description);
      ("strict", Json.Bool tool.strict);
    ]
  in
  let fields =
    match tool.defer_loading with
    | Some d -> fields @ [ ("defer_loading", Json.Bool d) ]
    | None -> fields
  in
  Json.Object (fields @ [ ("parameters", schema_to_json tool.parameters) ])

let freeform_tool_to_json (tool : freeform_tool) =
  let fields =
    [
      ("name", Json.String tool.name);
      ("description", Json.String tool.description);
    ]
  in
  let fields =
    match tool.defer_loading with
    | Some d -> fields @ [ ("defer_loading", Json.Bool d) ]
    | None -> fields
  in
  Json.Object
    (fields
    @ [
        ( "format",
          Json.Object
            [
              ("type", Json.String tool.format.format_type);
              ("syntax", Json.String tool.format.syntax);
              ("definition", Json.String tool.format.definition);
            ] );
      ])

let namespace_tool_to_json = function
  | Namespace_function tool ->
      (match function_tool_to_json tool with
       | Json.Object fields -> Json.Object (("type", Json.String "function") :: fields)
       | _ -> assert false)
  | Namespace_custom tool ->
      (match freeform_tool_to_json tool with
       | Json.Object fields -> Json.Object (("type", Json.String "custom") :: fields)
       | _ -> assert false)

let namespace_to_json (ns : responses_api_namespace) =
  Json.Object
    [
      ("name", Json.String ns.name);
      ("description", Json.String ns.description);
      ("tools", Json.Array (List.map namespace_tool_to_json ns.tools));
    ]

let with_type_tag tag = function
  | Json.Object fields -> Json.Object (("type", Json.String tag) :: fields)
  | _ -> assert false

let opt_field name f = function Some v -> [ (name, f v) ] | None -> []

let spec_to_json = function
  | Function tool -> with_type_tag "function" (function_tool_to_json tool)
  | Namespace ns -> with_type_tag "namespace" (namespace_to_json ns)
  | Tool_search { execution; description; parameters } ->
      Json.Object
        [
          ("type", Json.String "tool_search");
          ("execution", Json.String execution);
          ("description", Json.String description);
          ("parameters", schema_to_json parameters);
        ]
  | Web_search
      {
        external_web_access;
        indexed_web_access;
        filters;
        user_location;
        search_context_size;
        search_content_types;
      } ->
      Json.Object
        (("type", Json.String "web_search")
        :: opt_field "external_web_access" (fun b -> Json.Bool b)
             external_web_access
        @ opt_field "indexed_web_access" (fun b -> Json.Bool b)
            indexed_web_access
        @ opt_field "filters"
            (fun f ->
              Json.Object
                (opt_field "allowed_domains"
                   (fun ds -> Json.Array (List.map (fun d -> Json.String d) ds))
                   f.allowed_domains))
            filters
        @ opt_field "user_location"
            (fun loc ->
              Json.Object
                (("type", Json.String loc.location_type)
                :: opt_field "country" (fun s -> Json.String s) loc.country
                @ opt_field "region" (fun s -> Json.String s) loc.region
                @ opt_field "city" (fun s -> Json.String s) loc.city
                @ opt_field "timezone" (fun s -> Json.String s) loc.timezone))
            user_location
        @ opt_field "search_context_size" (fun s -> Json.String s)
            search_context_size
        @ opt_field "search_content_types"
            (fun ts -> Json.Array (List.map (fun t -> Json.String t) ts))
            search_content_types)
  | Freeform tool -> with_type_tag "custom" (freeform_tool_to_json tool)

(* create_tools_json_for_responses_api *)
let create_tools_json_for_responses_api tools =
  Json.Array (List.map spec_to_json tools)

(* coalesce_loadable_tool_specs (responses_api.rs) *)
let coalesce_loadable_tool_specs specs =
  let rec go acc = function
    | [] -> List.rev acc
    | Loadable_function _ as spec :: rest -> go (spec :: acc) rest
    | Loadable_namespace ns :: rest ->
        let rec merge acc_rev = function
          | [] -> None
          | Loadable_namespace existing :: tl
            when existing.name = ns.name ->
              Some
                (List.rev_append acc_rev
                   (Loadable_namespace
                      { existing with tools = existing.tools @ ns.tools }
                   :: tl))
          | spec :: tl -> merge (spec :: acc_rev) tl
        in
        (match merge [] acc with
         | Some acc' -> go acc' rest
         | None -> go (Loadable_namespace ns :: acc) rest)
  in
  go [] specs

(* create_tools_json_for_responses_lite (tool_spec.rs):
   top-level function/custom tools and any existing
   default-namespace members collect into one "functions"
   namespace inserted at the first such tool's position;
   other specs keep their order around it.  A non-blank
   existing functions description wins (last one); an
   empty collection adds no namespace.  Member JSON is
   the namespace-tool wire shape. *)
let create_tools_json_for_responses_lite tools =
  let members = ref [] in
  let description = ref None in
  let functions_index = ref None in
  let tools_json = ref [] in
  let note_functions () =
    match !functions_index with
    | Some _ -> ()
    | None -> functions_index := Some (List.length !tools_json)
  in
  List.iter
    (fun tool ->
      match tool with
      | Function _ | Freeform _ ->
          members := spec_to_json tool :: !members;
          note_functions ()
      | Namespace ns when ns.name = default_function_namespace ->
          if String.trim ns.description <> "" then
            description := Some ns.description;
          members :=
            List.rev_append
              (List.map namespace_tool_to_json ns.tools)
              !members;
          note_functions ()
      | tool -> tools_json := spec_to_json tool :: !tools_json)
    tools;
  let tools_json = List.rev !tools_json in
  match (!functions_index, List.rev !members) with
  | Some index, (_ :: _ as members) ->
      let namespace =
        spec_to_json
          (Namespace
             {
               name = default_function_namespace;
               description =
                 (match !description with
                  | Some description -> description
                  | None ->
                      default_namespace_description
                        default_function_namespace);
               tools = [];
             })
      in
      let namespace =
        match namespace with
        | Json.Object fields ->
            Json.Object
              (List.map
                 (fun (key, value) ->
                   if key = "tools" then (key, Json.Array members)
                   else (key, value))
                 fields)
        | other -> other
      in
      let rec insert i = function
        | [] -> [ namespace ]
        | _ :: _ as rest when i = 0 -> namespace :: rest
        | head :: rest -> head :: insert (i - 1) rest
      in
      Json.Array (insert index tools_json)
  | _ -> Json.Array tools_json

(* create_tools_raw_json_for_responses_api: the same
   array serialized, embeddable verbatim. *)
let create_tools_raw_json_for_responses_api tools =
  Json.to_string (create_tools_json_for_responses_api tools)

(* core/src/tools/hosted_spec.rs create_web_search_tool
   semantic 1:1 (unit-test round 12).  Before this round
   only the spec_plan gate existed; the mode-to-access
   mapping itself had no production body, so Disabled
   absence and Cached/Indexed access shaping were
   unpinned.  Config values enter as the upstream
   protocol shapes; filters/location convert field for
   field (Into), context size serializes lowercase. *)
type web_search_mode = Ws_disabled | Ws_cached | Ws_indexed | Ws_live

type web_search_tool_type = Ws_text | Ws_text_and_image

type web_search_context_size = Ws_low | Ws_medium | Ws_high

let web_search_context_size_to_string = function
  | Ws_low -> "low"
  | Ws_medium -> "medium"
  | Ws_high -> "high"

type web_search_config = {
  config_filters : web_search_filters option;
  config_user_location : web_search_user_location option;
  config_search_context_size : web_search_context_size option;
}

type web_search_tool_options = {
  options_web_search_mode : web_search_mode option;
  options_web_search_config : web_search_config option;
  options_web_search_tool_type : web_search_tool_type;
}

let web_search_text_and_image_content_types = [ "text"; "image" ]

let create_web_search_tool options =
  let access =
    match options.options_web_search_mode with
    | Some Ws_cached -> Some (false, None)
    | Some Ws_indexed -> Some (true, Some true)
    | Some Ws_live -> Some (true, None)
    | Some Ws_disabled | None -> None
  in
  match access with
  | None -> None
  | Some (external_web_access, indexed_web_access) ->
      let search_content_types =
        match options.options_web_search_tool_type with
        | Ws_text -> None
        | Ws_text_and_image ->
            Some web_search_text_and_image_content_types
      in
      let config_field pick =
        match options.options_web_search_config with
        | None -> None
        | Some config -> pick config
      in
      Some
        (Web_search
           {
             external_web_access = Some external_web_access;
             indexed_web_access;
             filters = config_field (fun c -> c.config_filters);
             user_location =
               config_field (fun c -> c.config_user_location);
             search_context_size =
               config_field (fun c ->
                   Option.map web_search_context_size_to_string
                     c.config_search_context_size);
             search_content_types;
           })
