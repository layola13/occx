(* Completeness round 28 (2026-12-25), protocol line: private
   (non-pub) declaration layer, protocol + history crates.
   Round 27 censused pub decls / attributes / impls / pub fields
   and homed every absent pub name; this round censuses the next
   layers (see Codex_private_variant_derive_cfg_census): private
   decls, enum variant payloads/discriminants, field types,
   derive-trait sets and cfg(target_os) surface.  Of 453 private
   type/const/static/trait decls (indent <= 4, non-test), 135
   occurrences (133 unique names; two cfg(test)/cfg(not(test))
   constant pairs) had no exact-name home in occx/lib/protocol.
   This module ontologizes the protocol (28) + history (3) share
   with serde/wire semantics; bodies already present under
   prefixed names are delegated to, missing pieces are bodied
   here (LegacyDynamicToolSpec normalize, HookPromptXml,
   Tool/Resource/ResourceTemplate serde adapters, McpMedia
   data_url, permission-profile de enums).  ococ overlap
   registered only; nothing reused. *)

module J = Codex_json
module Models = Codex_models
module Mcp_policy = Codex_protocol_config_mcp_policy_surface

let is_error = function Error _ -> true | Ok _ -> false

let trim = J.rust_trim

(* ---- agent_path.rs: ROOT_SEGMENT ---- *)
let root_segment = "root"

let agent_path_name path =
  if path = "/root" then root_segment
  else
    match List.rev (String.split_on_char '/' path) with
    | segment :: _ when segment <> "" -> segment
    | _ -> root_segment

let validate_agent_name name =
  if name = "" then Error "agent_name must not be empty"
  else if name = root_segment then
    Error "agent_name `root` is reserved"
  else if name = "." || name = ".." then
    Error (Printf.sprintf "agent_name `%s` is reserved" name)
  else if String.contains name '/' then
    Error "agent_name must not contain `/`"
  else if
    not
      (String.for_all
         (fun ch ->
           (ch >= 'a' && ch <= 'z')
           || (ch >= '0' && ch <= '9')
           || ch = '_')
         name)
  then
    Error
      "agent_name must use only lowercase letters, digits, and underscores"
  else Ok ()

(* ---- codex_error_info.rs: CodexErrorInfoWire ----
   #[serde(remote = "CodexErrorInfo", rename_all = "snake_case")]
   with #[serde(other)] Other.  Deserialize probes the tag first:
   a single-key object whose key is unknown (and not "other")
   decodes as Other discarding the payload; known tags keep
   strict payload validation. *)
type codex_error_info_wire =
  | Wire_context_window_exceeded
  | Wire_session_budget_exceeded
  | Wire_usage_limit_exceeded
  | Wire_api_key_spend_limit_exceeded
  | Wire_project_spend_limit_exceeded
  | Wire_organization_spend_limit_exceeded
  | Wire_gateway_spend_limit_exceeded
  | Wire_rate_limit_exceeded
  | Wire_flex_unavailable
  | Wire_server_overloaded
  | Wire_model_not_found
  | Wire_policy_capacity_unavailable
  | Wire_inference_hook_denied
  | Wire_cyber_policy
  | Wire_bio_policy
  | Wire_misalignment_policy_violation
  | Wire_too_many_denials
  | Wire_http_connection_failed of int option
  | Wire_response_stream_connection_failed of int option
  | Wire_internal_server_error
  | Wire_unauthorized
  | Wire_bad_request
  | Wire_invalid_prompt
  | Wire_sandbox_error
  | Wire_response_stream_disconnected of int option
  | Wire_response_too_many_failed_attempts of int option
  | Wire_active_turn_not_steerable of string
  | Wire_thread_rollback_failed
  | Wire_other

let codex_error_info_wire_unit_tags =
  [
    ("context_window_exceeded", Wire_context_window_exceeded);
    ("session_budget_exceeded", Wire_session_budget_exceeded);
    ("usage_limit_exceeded", Wire_usage_limit_exceeded);
    ("api_key_spend_limit_exceeded", Wire_api_key_spend_limit_exceeded);
    ("project_spend_limit_exceeded", Wire_project_spend_limit_exceeded);
    ( "organization_spend_limit_exceeded",
      Wire_organization_spend_limit_exceeded );
    ("gateway_spend_limit_exceeded", Wire_gateway_spend_limit_exceeded);
    ("rate_limit_exceeded", Wire_rate_limit_exceeded);
    ("flex_unavailable", Wire_flex_unavailable);
    ("server_overloaded", Wire_server_overloaded);
    ("model_not_found", Wire_model_not_found);
    ("policy_capacity_unavailable", Wire_policy_capacity_unavailable);
    ("inference_hook_denied", Wire_inference_hook_denied);
    ("cyber_policy", Wire_cyber_policy);
    ("bio_policy", Wire_bio_policy);
    ("misalignment_policy_violation", Wire_misalignment_policy_violation);
    ("too_many_denials", Wire_too_many_denials);
    ("internal_server_error", Wire_internal_server_error);
    ("unauthorized", Wire_unauthorized);
    ("bad_request", Wire_bad_request);
    ("invalid_prompt", Wire_invalid_prompt);
    ("sandbox_error", Wire_sandbox_error);
    ("thread_rollback_failed", Wire_thread_rollback_failed);
    ("other", Wire_other);
  ]

let codex_error_info_wire_http_tags =
  [
    "http_connection_failed";
    "response_stream_connection_failed";
    "response_stream_disconnected";
    "response_too_many_failed_attempts";
  ]

let codex_error_info_wire_http_of_tag tag code =
  match tag with
  | "http_connection_failed" -> Wire_http_connection_failed code
  | "response_stream_connection_failed" ->
      Wire_response_stream_connection_failed code
  | "response_stream_disconnected" ->
      Wire_response_stream_disconnected code
  | _ -> Wire_response_too_many_failed_attempts code

let codex_error_info_wire_of_json = function
  | J.String tag -> (
      match List.assoc_opt tag codex_error_info_wire_unit_tags with
      | Some wire -> Ok wire
      | None -> Ok Wire_other)
  | J.Object [ (tag, payload) ] ->
      if List.mem tag codex_error_info_wire_http_tags then
        match J.find "http_status_code" payload with
        | None | Some J.Null ->
            Ok (codex_error_info_wire_http_of_tag tag None)
        | Some (J.Number _) as code ->
            Ok
              (codex_error_info_wire_http_of_tag tag
                 (Option.bind code J.as_int))
        | Some _ -> Error "http_status_code: expected u16 or null"
      else if tag = "active_turn_not_steerable" then
        match J.opt_string payload "turn_kind" with
        | Some kind -> Ok (Wire_active_turn_not_steerable kind)
        | None -> Error "active_turn_not_steerable: missing turn_kind"
      else if tag = "other" then
        (* serde(other) unit variant rejects a payload *)
        Error "other: unexpected payload"
      else if List.mem_assoc tag codex_error_info_wire_unit_tags then
        Error (tag ^ ": unit variant rejects payload")
      else Ok Wire_other
  | _ -> Error "codex_error_info: expected string or single-key object"

let codex_error_info_wire_to_json wire =
  let unit tag = J.String tag in
  let http tag code =
    J.obj
      [
        ( tag,
          J.some
            (J.obj
               [
                 ( "http_status_code",
                   J.opt J.int code );
               ]) );
      ]
  in
  match wire with
  | Wire_http_connection_failed code -> http "http_connection_failed" code
  | Wire_response_stream_connection_failed code ->
      http "response_stream_connection_failed" code
  | Wire_response_stream_disconnected code ->
      http "response_stream_disconnected" code
  | Wire_response_too_many_failed_attempts code ->
      http "response_too_many_failed_attempts" code
  | Wire_active_turn_not_steerable kind ->
      J.obj
        [
          ( "active_turn_not_steerable",
            J.some (J.obj [ ("turn_kind", J.some (J.String kind)) ]) );
        ]
  | _ ->
      let tag =
        List.find (fun (_, w) -> w = wire) codex_error_info_wire_unit_tags
        |> fst
      in
      unit tag

(* ---- config_types.rs: MultiAgentModeWire + provider auth
   default constants ---- *)
type multi_agent_mode_wire =
  | Multi_agent_mode_wire_none
  | Multi_agent_mode_wire_custom of string
  | Multi_agent_mode_wire_explicit_request_only
  | Multi_agent_mode_wire_proactive

type multi_agent_mode =
  | Multi_agent_mode_custom of string
  | Multi_agent_mode_explicit_request_only
  | Multi_agent_mode_proactive

let multi_agent_mode_of_wire = function
  | Multi_agent_mode_wire_none -> Multi_agent_mode_custom ""
  | Multi_agent_mode_wire_custom hint -> Multi_agent_mode_custom hint
  | Multi_agent_mode_wire_explicit_request_only ->
      Multi_agent_mode_explicit_request_only
  | Multi_agent_mode_wire_proactive -> Multi_agent_mode_proactive

let multi_agent_mode_wire_of_json = function
  | J.String "none" -> Ok Multi_agent_mode_wire_none
  | J.String "explicitRequestOnly" ->
      Ok Multi_agent_mode_wire_explicit_request_only
  | J.String "proactive" -> Ok Multi_agent_mode_wire_proactive
  | J.Object [ ("custom", J.String hint) ] ->
      Ok (Multi_agent_mode_wire_custom hint)
  | _ -> Error "unknown variant for MultiAgentMode"

let multi_agent_mode_of_json json =
  Result.map multi_agent_mode_of_wire (multi_agent_mode_wire_of_json json)

let multi_agent_mode_to_json = function
  | Multi_agent_mode_custom hint ->
      J.obj [ ("custom", J.some (J.String hint)) ]
  | Multi_agent_mode_explicit_request_only ->
      J.String "explicitRequestOnly"
  | Multi_agent_mode_proactive -> J.String "proactive"

let default_provider_auth_timeout_ms = 5_000
let default_provider_auth_refresh_interval_ms = 300_000

(* ModelProviderAuthInfo defaults: timeout_ms NonZeroU64 via
   non_zero_u64 (panics on zero with the field name),
   refresh_interval_ms plain u64; refresh_interval() is
   NonZeroU64::new(..).map(Duration::from_millis). *)
let non_zero_u64 value field_name =
  if value = 0 then
    invalid_arg (field_name ^ " must be non-zero")
  else value

let default_provider_auth_timeout () =
  non_zero_u64 default_provider_auth_timeout_ms
    "model_providers.<id>.auth.timeout_ms"

let provider_auth_refresh_interval_ms_of refresh_interval_ms =
  if refresh_interval_ms = 0 then None else Some refresh_interval_ms

(* ---- dynamic_tools.rs: LegacyDynamicToolSpec ----
   Former flat SessionMeta shape; normalize_dynamic_tool_specs
   rejects mixed canonical/legacy lists with
   "dynamic tools must use either canonical or legacy format
   consistently", groups legacy tools by namespace, and derives
   defer_loading = deferLoading ?? exposeToContext.map(!) ??
   false. *)
type legacy_dynamic_tool_spec = {
  legacy_namespace : string option;
  legacy_name : string;
  legacy_description : string;
  legacy_input_schema : J.t;
  legacy_output_schema : J.t option;
  legacy_defer_loading : bool option;
  legacy_expose_to_context : bool option;
}

type dynamic_tool_function_spec = {
  dtf_name : string;
  dtf_description : string;
  dtf_input_schema : J.t;
  dtf_output_schema : J.t option;
  dtf_defer_loading : bool;
}

type dynamic_tool_spec =
  | Dynamic_tool_function of dynamic_tool_function_spec
  | Dynamic_tool_namespace of {
      dtn_name : string;
      dtn_description : string;
      dtn_tools : dynamic_tool_function_spec list;
    }

let legacy_dynamic_tool_spec_of_json json =
  match (J.opt_string json "name", J.opt_string json "description") with
  | Some name, Some description ->
      Ok
        {
          legacy_namespace = J.opt_string json "namespace";
          legacy_name = name;
          legacy_description = description;
          legacy_input_schema =
            (match J.find "inputSchema" json with
             | Some schema -> schema
             | None -> (
                 match J.find "input_schema" json with
                 | Some schema -> schema
                 | None -> J.Null));
          legacy_output_schema = J.find "outputSchema" json;
          legacy_defer_loading = J.opt_bool json "deferLoading";
          legacy_expose_to_context = J.opt_bool json "exposeToContext";
        }
  | _ -> Error "legacy dynamic tool: missing name/description"

let dynamic_tool_function_of_legacy (tool : legacy_dynamic_tool_spec) =
  {
    dtf_name = tool.legacy_name;
    dtf_description = tool.legacy_description;
    dtf_input_schema = tool.legacy_input_schema;
    dtf_output_schema = tool.legacy_output_schema;
    dtf_defer_loading =
      (match tool.legacy_defer_loading with
       | Some defer -> defer
       | None -> (
           match tool.legacy_expose_to_context with
           | Some visible -> not visible
           | None -> false));
  }

let group_dynamic_tools_by_namespace tools =
  (* HashMap<String, usize> index + insertion order, as upstream *)
  let order = ref [] in
  let groups = ref [] in
  List.iter
    (fun (namespace, function_) ->
      match namespace with
      | None -> order := Dynamic_tool_function function_ :: !order
      | Some name -> (
          match List.assoc_opt name !groups with
          | Some tools_ref -> tools_ref := function_ :: !tools_ref
          | None ->
              let tools_ref = ref [ function_ ] in
              groups := (name, tools_ref) :: !groups;
              order :=
                Dynamic_tool_namespace
                  {
                    dtn_name = name;
                    dtn_description = "";
                    dtn_tools = [];
                  }
                :: !order))
    tools;
  List.rev_map
    (function
      | Dynamic_tool_namespace ns ->
          Dynamic_tool_namespace
            {
              ns with
              dtn_tools =
                List.rev !(List.assoc ns.dtn_name !groups);
            }
      | other -> other)
    !order

let normalize_dynamic_tool_specs values =
  let has_legacy_fields value =
    J.find "namespace" value <> None
    || J.find "exposeToContext" value <> None
    || J.find "type" value = None
  in
  let has_legacy_format =
    List.exists
      (fun value ->
        has_legacy_fields value
        ||
        match J.opt_array value "tools" with
        | Some tools -> List.exists has_legacy_fields tools
        | None -> false)
      values
  in
  let has_canonical_format =
    List.exists (fun value -> J.find "type" value <> None) values
  in
  if has_legacy_format && has_canonical_format then
    Error
      "dynamic tools must use either canonical or legacy format \
       consistently"
  else if not has_legacy_format then
    (* canonical list: function/namespace tagged specs *)
    let rec go acc = function
      | [] -> Ok (List.rev acc)
      | value :: rest -> (
          match J.opt_string value "type" with
          | Some "function" -> (
              match legacy_dynamic_tool_spec_of_json value with
              | Ok tool ->
                  go
                    (Dynamic_tool_function
                       (dynamic_tool_function_of_legacy tool)
                    :: acc)
                    rest
              | Error e -> Error e)
          | Some "namespace" ->
              let tools =
                J.array_or value "tools"
                |> List.filter_map (fun tool ->
                       match legacy_dynamic_tool_spec_of_json tool with
                       | Ok tool ->
                           Some (dynamic_tool_function_of_legacy tool)
                       | Error _ -> None)
              in
              go
                (Dynamic_tool_namespace
                   {
                     dtn_name =
                       Option.value (J.opt_string value "name")
                         ~default:"";
                     dtn_description =
                       Option.value (J.opt_string value "description")
                         ~default:"";
                     dtn_tools = tools;
                   }
                :: acc)
                rest
          | _ -> Error "unknown variant for DynamicToolSpec")
    in
    go [] values
  else
    let rec go acc = function
      | [] -> Ok (group_dynamic_tools_by_namespace (List.rev acc))
      | value :: rest -> (
          match legacy_dynamic_tool_spec_of_json value with
          | Ok tool ->
              go
                ( ( tool.legacy_namespace,
                    dynamic_tool_function_of_legacy tool )
                :: acc )
                rest
          | Error e -> Error e)
    in
    go [] values

(* ---- error.rs: NOW_OVERRIDE (#[cfg(test)] thread_local) ----
   Test-only clock seam for now_for_retry; production arm is
   Utc::now.  Modelled as a ref cell of epoch seconds. *)
let now_override : float option ref = ref None

let now_for_retry () =
  match !now_override with Some now -> now | None -> Unix.time ()

(* ---- items.rs: HookPromptXml ----
   #[serde(rename = "hook_prompt")] with @hook_run_id attribute
   and $text body; empty/whitespace hook_run_id rejects both
   directions. *)
type hook_prompt_xml = {
  hook_prompt_hook_run_id : string;
  hook_prompt_text : string;
}

let xml_escape_text s =
  let buf = Buffer.create (String.length s) in
  String.iter
    (function
      | '&' -> Buffer.add_string buf "&amp;"
      | '<' -> Buffer.add_string buf "&lt;"
      | '>' -> Buffer.add_string buf "&gt;"
      | c -> Buffer.add_char buf c)
    s;
  Buffer.contents buf

let xml_escape_attr s =
  let buf = Buffer.create (String.length s) in
  String.iter
    (function
      | '&' -> Buffer.add_string buf "&amp;"
      | '<' -> Buffer.add_string buf "&lt;"
      | '>' -> Buffer.add_string buf "&gt;"
      | '"' -> Buffer.add_string buf "&quot;"
      | c -> Buffer.add_char buf c)
    s;
  Buffer.contents buf

let xml_unescape s =
  let replacements =
    [
      ("&lt;", "<");
      ("&gt;", ">");
      ("&quot;", "\"");
      ("&apos;", "'");
      ("&amp;", "&");
    ]
  in
  List.fold_left
    (fun acc (from, to_) ->
      let buf = Buffer.create (String.length acc) in
      let lf = String.length from and la = String.length acc in
      let rec go i =
        if i >= la then ()
        else if i + lf <= la && String.sub acc i lf = from then begin
          Buffer.add_string buf to_;
          go (i + lf)
        end
        else begin
          Buffer.add_char buf acc.[i];
          go (i + 1)
        end
      in
      go 0;
      Buffer.contents buf)
    s replacements

let hook_prompt_xml_to_string xml =
  if trim xml.hook_prompt_hook_run_id = "" then None
  else
    Some
      (Printf.sprintf "<hook_prompt hook_run_id=\"%s\">%s</hook_prompt>"
         (xml_escape_attr xml.hook_prompt_hook_run_id)
         (xml_escape_text xml.hook_prompt_text))

let hook_prompt_xml_of_string text =
  let trimmed = trim text in
  let prefix = "<hook_prompt hook_run_id=\"" in
  let suffix = "</hook_prompt>" in
  let lp = String.length prefix
  and lt = String.length trimmed
  and ls = String.length suffix in
  if
    lt < lp + ls
    || String.sub trimmed 0 lp <> prefix
    || String.sub trimmed (lt - ls) ls <> suffix
  then None
  else
    match String.index_from_opt trimmed lp '"' with
    | None -> None
    | Some close ->
        if close + 1 >= lt - ls || trimmed.[close + 1] <> '>' then None
        else
          let hook_run_id =
            xml_unescape (String.sub trimmed lp (close - lp))
          in
          if trim hook_run_id = "" then None
          else
            Some
              {
                hook_prompt_hook_run_id = hook_run_id;
                hook_prompt_text =
                  xml_unescape
                    (String.sub trimmed (close + 2)
                       (lt - ls - close - 2));
              }

(* ---- mcp.rs: ToolSerde / ResourceSerde /
   ResourceTemplateSerde + deserialize_lossy_opt_i64 ---- *)
let deserialize_lossy_opt_i64 = function
  | None | Some J.Null -> Ok None
  | Some (J.Number raw) -> (
      match Int64.of_string_opt raw with
      | Some v -> Ok (Some v)
      | None -> (
          (* u64 that does not fit i64, or a float: lossy None *)
          match float_of_string_opt raw with
          | Some _ -> Ok None
          | None -> Error "size: expected number"))
  | Some _ -> Error "size: expected number"

type tool_serde = {
  tool_serde_name : string;
  tool_serde_title : string option;
  tool_serde_description : string option;
  tool_serde_input_schema : J.t;
  tool_serde_output_schema : J.t option;
  tool_serde_annotations : J.t option;
  tool_serde_icons : J.t list option;
  tool_serde_meta : J.t option;
}

let find_alias json primary alias =
  match J.find primary json with
  | Some _ as v -> v
  | None -> J.find alias json

let tool_serde_of_json json =
  match J.opt_string json "name" with
  | None -> Error "tool: missing field `name`"
  | Some name ->
      Ok
        {
          tool_serde_name = name;
          tool_serde_title = J.opt_string json "title";
          tool_serde_description = J.opt_string json "description";
          tool_serde_input_schema =
            Option.value
              (find_alias json "inputSchema" "input_schema")
              ~default:J.Null;
          tool_serde_output_schema =
            find_alias json "outputSchema" "output_schema";
          tool_serde_annotations = J.find "annotations" json;
          tool_serde_icons = J.opt_array json "icons";
          tool_serde_meta = J.find "_meta" json;
        }

type resource_serde = {
  resource_serde_annotations : J.t option;
  resource_serde_description : string option;
  resource_serde_mime_type : string option;
  resource_serde_name : string;
  resource_serde_size : int64 option;
  resource_serde_title : string option;
  resource_serde_uri : string;
  resource_serde_icons : J.t list option;
  resource_serde_meta : J.t option;
}

let resource_serde_of_json json =
  match (J.opt_string json "name", J.opt_string json "uri") with
  | Some name, Some uri -> (
      match deserialize_lossy_opt_i64 (J.find "size" json) with
      | Error e -> Error e
      | Ok size ->
          Ok
            {
              resource_serde_annotations = J.find "annotations" json;
              resource_serde_description =
                J.opt_string json "description";
              resource_serde_mime_type =
                (match find_alias json "mimeType" "mime_type" with
                 | Some v -> J.as_string v
                 | None -> None);
              resource_serde_name = name;
              resource_serde_size = size;
              resource_serde_title = J.opt_string json "title";
              resource_serde_uri = uri;
              resource_serde_icons = J.opt_array json "icons";
              resource_serde_meta = J.find "_meta" json;
            })
  | _ -> Error "resource: missing field `name` or `uri`"

type resource_template_serde = {
  resource_template_serde_annotations : J.t option;
  resource_template_serde_uri_template : string;
  resource_template_serde_name : string;
  resource_template_serde_title : string option;
  resource_template_serde_description : string option;
  resource_template_serde_mime_type : string option;
}

let resource_template_serde_of_json json =
  let uri_template =
    match find_alias json "uriTemplate" "uri_template" with
    | Some v -> J.as_string v
    | None -> None
  in
  match (uri_template, J.opt_string json "name") with
  | Some uri_template, Some name ->
      Ok
        {
          resource_template_serde_annotations =
            J.find "annotations" json;
          resource_template_serde_uri_template = uri_template;
          resource_template_serde_name = name;
          resource_template_serde_title = J.opt_string json "title";
          resource_template_serde_description =
            J.opt_string json "description";
          resource_template_serde_mime_type =
            (match find_alias json "mimeType" "mime_type" with
             | Some v -> J.as_string v
             | None -> None);
        }
  | _ -> Error "resource template: missing uriTemplate/name"

(* ---- mcp_policy.rs: RawMcpServerRequirement ----
   { identity: RawMcpServerIdentity } untagged exact > command >
   url; the typed matcher tree is round 27's
   Codex_protocol_config_mcp_policy_surface. *)
type raw_mcp_server_requirement = {
  raw_identity : Mcp_policy.mcp_server_requirement;
}

let raw_mcp_server_requirement_of_json json =
  match J.find "identity" json with
  | None -> Error "mcp server requirement: missing field `identity`"
  | Some identity ->
      Result.map
        (fun raw_identity -> { raw_identity })
        (Mcp_policy.mcp_server_requirement_of_json
           (J.obj [ ("identity", J.some identity) ]))

(* ---- models.rs: FileSystemPermissionsDe /
   SerializedManagedFileSystemPermissions / TaggedPermissionProfile
   / PermissionProfileDe ---- *)
type file_system_permissions_de =
  | File_system_permissions_canonical of Models.file_system_permissions
  | File_system_permissions_legacy of {
      legacy_read : string list option;
      legacy_write : string list option;
    }

let file_system_permissions_de_of_json json =
  (* untagged: canonical {entries, glob_scan_max_depth} first,
     legacy {read, write} (deny_unknown_fields) second *)
  let keys =
    match json with J.Object fields -> List.map fst fields | _ -> []
  in
  if
    List.for_all
      (fun k -> k = "entries" || k = "glob_scan_max_depth")
      keys
  then
    Result.map
      (fun p -> File_system_permissions_canonical p)
      (Models.fsp_of_json json)
  else if List.for_all (fun k -> k = "read" || k = "write") keys then
    Ok
      (File_system_permissions_legacy
         {
           legacy_read =
             (match J.find "read" json with
              | None | Some J.Null -> None
              | Some _ -> Some (J.string_list json "read"));
           legacy_write =
             (match J.find "write" json with
              | None | Some J.Null -> None
              | Some _ -> Some (J.string_list json "write"));
         })
  else Error "data did not match any variant of untagged enum"

let file_system_permissions_of_de = function
  | File_system_permissions_canonical p -> p
  | File_system_permissions_legacy { legacy_read; legacy_write } ->
      Models.fsp_from_read_write_roots legacy_read legacy_write

type serialized_managed_file_system_permissions =
  | Serialized_managed_restricted of {
      serialized_entries : J.t list;
      serialized_glob_scan_max_depth : int option;
    }
  | Serialized_managed_unrestricted

let serialized_managed_file_system_permissions_of_json json =
  match J.opt_string json "type" with
  | Some "restricted" -> (
      match J.opt_int64 json "glob_scan_max_depth" with
      | Some n when n <= 0L ->
          Error
            (Printf.sprintf
               "invalid value: integer `%Ld`, expected a nonzero usize"
               n)
      | depth ->
          Ok
            (Serialized_managed_restricted
               {
                 serialized_entries = J.array_or json "entries";
                 serialized_glob_scan_max_depth =
                   Option.map Int64.to_int depth;
               }))
  | Some "unrestricted" -> Ok Serialized_managed_unrestricted
  | Some other -> Error ("unknown variant `" ^ other ^ "`")
  | None -> Error "missing field `type`"

let serialized_managed_file_system_permissions_to_json = function
  | Serialized_managed_restricted
      { serialized_entries; serialized_glob_scan_max_depth } ->
      J.obj
        [
          ("type", J.some (J.String "restricted"));
          ("entries", J.some (J.Array serialized_entries));
          ( "glob_scan_max_depth",
            J.opt J.int serialized_glob_scan_max_depth );
        ]
  | Serialized_managed_unrestricted ->
      J.obj [ ("type", J.some (J.String "unrestricted")) ]

type tagged_permission_profile =
  | Tagged_managed of {
      tagged_file_system : J.t;
      tagged_network : J.t;
    }
  | Tagged_disabled
  | Tagged_external of { tagged_network : J.t }

let tagged_permission_profile_of_json json =
  match J.opt_string json "type" with
  | Some "managed" -> (
      match (J.find "file_system" json, J.find "network" json) with
      | Some fs, Some network ->
          Ok
            (Tagged_managed
               { tagged_file_system = fs; tagged_network = network })
      | _ -> Error "managed: missing file_system/network")
  | Some "disabled" -> Ok Tagged_disabled
  | Some "external" -> (
      match J.find "network" json with
      | Some network -> Ok (Tagged_external { tagged_network = network })
      | None -> Error "external: missing network")
  | Some other -> Error ("unknown variant `" ^ other ^ "`")
  | None -> Error "missing field `type`"

type permission_profile_de =
  | Permission_profile_tagged of tagged_permission_profile
  | Permission_profile_legacy of J.t

let permission_profile_de_of_json json =
  (* untagged: tagged first, legacy sandbox-policy shape second *)
  match tagged_permission_profile_of_json json with
  | Ok tagged -> Ok (Permission_profile_tagged tagged)
  | Error _ -> Ok (Permission_profile_legacy json)

(* ---- models.rs: TRUNCATED_MARKER ---- *)
let truncated_marker = "...\n[Some commands were truncated]"

(* ---- openai_models.rs: ModelInfoWithLegacyBaseInstructionsRef /
   ModelInfoWithLegacyBaseInstructions ----
   Serialize: flatten model + base_instructions (literal template
   or "" with a warning upstream).  Deserialize: promote legacy
   base_instructions into model_messages.instructions_template
   only when no canonical template is present. *)
type model_info_with_legacy_base_instructions_ref = {
  legacy_ref_model : J.t;
  legacy_ref_base_instructions : string;
}

let model_info_with_legacy_base_instructions_ref_to_json ref_ =
  match ref_.legacy_ref_model with
  | J.Object fields ->
      J.Object
        (fields
        @ [ ("base_instructions", J.String ref_.legacy_ref_base_instructions) ])
  | other -> other

type model_info_with_legacy_base_instructions = {
  legacy_base_instructions : string option;
  legacy_model : J.t;
}

let model_info_with_legacy_base_instructions_of_json json =
  let base_instructions = J.opt_string json "base_instructions" in
  let model =
    match json with
    | J.Object fields ->
        J.Object
          (List.filter (fun (k, _) -> k <> "base_instructions") fields)
    | other -> other
  in
  { legacy_base_instructions = base_instructions; legacy_model = model }

let promote_legacy_base_instructions legacy =
  match legacy.legacy_base_instructions with
  | None -> legacy.legacy_model
  | Some base -> (
      let has_template =
        match J.find "model_messages" legacy.legacy_model with
        | Some messages ->
            J.find "instructions_template" messages <> None
            && J.find "instructions_template" messages <> Some J.Null
        | None -> false
      in
      if has_template then legacy.legacy_model
      else
        match legacy.legacy_model with
        | J.Object fields ->
            let messages =
              match J.find "model_messages" legacy.legacy_model with
              | Some (J.Object mf) -> mf
              | _ -> []
            in
            J.Object
              (List.filter (fun (k, _) -> k <> "model_messages") fields
              @ [
                  ( "model_messages",
                    J.Object
                      (messages
                      @ [ ("instructions_template", J.String base) ]) );
                ])
        | other -> other)

(* ---- permission_profile_intersection.rs: METADATA_LINKS ----
   cfg!(any(target_os = "linux", target_os = "macos")) *)
let metadata_links_for_os = function
  | "linux" | "macos" -> true
  | _ -> false

let metadata_links =
  metadata_links_for_os
    (if Sys.os_type = "Unix" then "linux" else Sys.os_type)

(* ---- permissions.rs: ResolvedFileSystemEntry /
   PreparedFileSystemEntry ---- *)
type resolved_file_system_entry = {
  resolved_path : string;
  resolved_access : Models.file_system_access_mode;
  resolved_ambient_temp_root : bool;
  resolved_optional_read : bool;
}

type prepared_file_system_entry = {
  prepared_entry : resolved_file_system_entry;
  prepared_effective_path : string;
}

let prepared_file_system_entry entry effective_path =
  { prepared_entry = entry; prepared_effective_path = effective_path }

(* ---- protocol.rs: StoredTargetedModeration ----
   { item_id, #[serde(flatten)] decision: AgentMessageModeration }
   -> TargetedAnswerModeration *)
type stored_targeted_moderation = {
  stored_item_id : string;
  stored_prompt_wellbeing_results : J.t option;
  stored_moderated : bool;
  stored_display : J.t option;
}

let stored_targeted_moderation_of_json json =
  match (J.opt_string json "item_id", J.opt_bool json "moderated") with
  | Some item_id, Some moderated ->
      Ok
        {
          stored_item_id = item_id;
          stored_prompt_wellbeing_results =
            J.find "promptWellbeingResults" json;
          stored_moderated = moderated;
          stored_display = J.find "display" json;
        }
  | _ -> Error "stored targeted moderation: missing item_id/moderated"

(* ---- models/executed_tool_calls.rs:
   INTERNAL_CHAT_MESSAGE_METADATA_PASSTHROUGH_FIELD_BYTES +
   ResultMetadataEntry ---- *)
let internal_chat_message_metadata_passthrough_field_bytes =
  String.length "\"internal_chat_message_metadata_passthrough\":"

type 'a result_metadata_entry = int * int * int * 'a

(* ---- models/mcp_content.rs: McpMedia ---- *)
type mcp_media = {
  mcp_media_data : string;
  mcp_media_mime_type : string option;
}

let mcp_media_of_json json =
  match J.opt_string json "data" with
  | None -> Error "mcp media: missing field `data`"
  | Some data ->
      Ok
        {
          mcp_media_data = data;
          mcp_media_mime_type =
            (match find_alias json "mimeType" "mime_type" with
             | Some v -> J.as_string v
             | None -> None);
        }

let mcp_media_data_url media =
  let data = media.mcp_media_data in
  if
    String.length data >= 5
    && String.lowercase_ascii (String.sub data 0 5) = "data:"
  then data
  else
    let mime =
      Option.value media.mcp_media_mime_type
        ~default:"application/octet-stream"
    in
    Printf.sprintf "data:%s;base64,%s" mime data

(* ---- permissions/path_access.rs: ResolvedPaths ---- *)
type 'entry resolved_paths = {
  resolved_entries : 'entry list;
  resolved_has_ambiguous_root : bool;
  resolved_protected_metadata : (string * string) list option ref;
}

let resolved_paths entries has_ambiguous_root =
  {
    resolved_entries = entries;
    resolved_has_ambiguous_root = has_ambiguous_root;
    resolved_protected_metadata = ref None;
  }

(* OnceLock get_or_init semantics *)
let resolved_paths_protected_metadata paths init =
  match !(paths.resolved_protected_metadata) with
  | Some value -> value
  | None ->
      let value = init () in
      paths.resolved_protected_metadata := Some value;
      value

(* ---- permissions/target.rs: INVALID_PATH ---- *)
let invalid_path =
  "managed filesystem denial cannot be materialized safely"

(* ---- history/rollout_payload.rs:
   CODE_MODE_DELIVERY_INCOMPLETE, RolloutEventVisitor,
   RolloutEventMap ---- *)
let code_mode_delivery_incomplete =
  "codex:code-mode-delivery:v1:incomplete:"

type rollout_event_visitor = Rollout_event_visitor

let rollout_event_visitor_expecting = "a rollout event payload"

(* MapAccess wrapper: forwards fields, intercepts only the
   legacy "error" field to capture rejected_audio_file_ids;
   the ids survive only on turn_complete events. *)
type rollout_event_map = {
  mutable rollout_error_field : bool;
  mutable rollout_rejected_audio_file_ids : J.t option;
}

let rollout_event_map_create () =
  { rollout_error_field = false; rollout_rejected_audio_file_ids = None }

let rollout_event_map_next_key map key =
  map.rollout_error_field <- key = "error";
  key

let rollout_event_map_next_value map value =
  if map.rollout_error_field then
    map.rollout_rejected_audio_file_ids <-
      J.find "rejected_audio_file_ids" value;
  value

let rollout_event_rejected_audio_file_ids map ~is_turn_complete =
  if not is_turn_complete then []
  else
    match map.rollout_rejected_audio_file_ids with
    | Some (J.Array ids) -> List.filter_map J.as_string ids
    | _ -> []

let checks =
  [
    ( "root_segment_agent_path_name_and_reserved",
      root_segment = "root"
      && agent_path_name "/root" = "root"
      && agent_path_name "/root/worker" = "worker"
      && is_error (validate_agent_name "root")
      && is_error (validate_agent_name "")
      && validate_agent_name "worker" = Ok () );
    ( "codex_error_info_wire_other_and_strict_known",
      codex_error_info_wire_of_json (J.String "future_error")
      = Ok Wire_other
      && codex_error_info_wire_of_json
           (J.obj
              [ ("future_error", J.some (J.obj [ ("x", J.some (J.int 1)) ])) ])
         = Ok Wire_other
      && is_error
           (codex_error_info_wire_of_json
              (J.obj
                 [
                   ( "http_connection_failed",
                     J.some
                       (J.obj
                          [ ("http_status_code", J.some (J.String "x")) ]) );
                 ]))
      && codex_error_info_wire_to_json
           (Wire_http_connection_failed (Some 503))
         = J.obj
             [
               ( "http_connection_failed",
                 J.some
                   (J.obj [ ("http_status_code", J.some (J.int 503)) ]) );
             ]
      && List.length codex_error_info_wire_unit_tags = 24 );
    ( "multi_agent_mode_wire_none_becomes_custom_empty",
      multi_agent_mode_of_json (J.String "none")
      = Ok (Multi_agent_mode_custom "")
      && multi_agent_mode_to_json (Multi_agent_mode_custom "")
         = J.obj [ ("custom", J.some (J.String "")) ]
      && multi_agent_mode_of_json (J.String "explicitRequestOnly")
         = Ok Multi_agent_mode_explicit_request_only
      && is_error (multi_agent_mode_of_json (J.String "bogus")) );
    ( "provider_auth_defaults",
      default_provider_auth_timeout_ms = 5_000
      && default_provider_auth_refresh_interval_ms = 300_000
      && default_provider_auth_timeout () = 5_000
      && provider_auth_refresh_interval_ms_of 0 = None
      && provider_auth_refresh_interval_ms_of 300_000 = Some 300_000 );
    ( "legacy_dynamic_tool_spec_normalize_and_mixed_reject",
      (match
         normalize_dynamic_tool_specs
           [
             J.obj
               [
                 ("namespace", J.some (J.String "ns"));
                 ("name", J.some (J.String "tool"));
                 ("description", J.some (J.String "d"));
                 ("inputSchema", J.some (J.obj []));
                 ("exposeToContext", J.some (J.Bool false));
               ];
           ]
       with
       | Ok
           [
             Dynamic_tool_namespace
               { dtn_name = "ns"; dtn_tools = [ tool ]; _ };
           ] ->
           tool.dtf_defer_loading = true
       | _ -> false)
      && is_error
           (normalize_dynamic_tool_specs
              [
                J.obj [ ("type", J.some (J.String "function")) ];
                J.obj [ ("name", J.some (J.String "legacy")) ];
              ]) );
    ( "now_override_test_seam",
      begin
        now_override := Some 42.0;
        let ok = now_for_retry () = 42.0 in
        now_override := None;
        ok
      end );
    ( "hook_prompt_xml_roundtrip_and_empty_id_reject",
      (match
         hook_prompt_xml_to_string
           {
             hook_prompt_hook_run_id = "hook-run-1";
             hook_prompt_text = "Retry <with> tests.";
           }
       with
       | Some s ->
           hook_prompt_xml_of_string s
           = Some
               {
                 hook_prompt_hook_run_id = "hook-run-1";
                 hook_prompt_text = "Retry <with> tests.";
               }
       | None -> false)
      && hook_prompt_xml_of_string
           "<hook_prompt hook_run_id=\"  \">x</hook_prompt>"
         = None );
    ( "mcp_serde_adapters_aliases_and_lossy_size",
      (match
         tool_serde_of_json
           (J.obj
              [
                ("name", J.some (J.String "t"));
                ("input_schema", J.some (J.obj []));
              ])
       with
       | Ok tool -> tool.tool_serde_input_schema = J.obj []
       | Error _ -> false)
      && (match
            resource_serde_of_json
              (J.obj
                 [
                   ("name", J.some (J.String "r"));
                   ("uri", J.some (J.String "file:///r"));
                   ("mime_type", J.some (J.String "text/plain"));
                   ("size", J.some (J.Number "1.5"));
                 ])
          with
          | Ok resource ->
              resource.resource_serde_mime_type = Some "text/plain"
              && resource.resource_serde_size = None
          | Error _ -> false)
      && (match
            resource_template_serde_of_json
              (J.obj
                 [
                   ("uri_template", J.some (J.String "file:///{id}"));
                   ("name", J.some (J.String "tpl"));
                 ])
          with
          | Ok tpl ->
              tpl.resource_template_serde_uri_template = "file:///{id}"
          | Error _ -> false) );
    ( "raw_mcp_server_requirement_identity",
      (match
         raw_mcp_server_requirement_of_json
           (J.obj
              [
                ( "identity",
                  J.some
                    (J.obj
                       [
                         ("command", J.some (J.String "server"));
                       ]) );
              ])
       with
       | Ok _ -> true
       | Error _ -> false)
      && is_error (raw_mcp_server_requirement_of_json (J.obj [])) );
    ( "permission_de_enums_untagged_and_tagged",
      (match
         file_system_permissions_de_of_json
           (J.obj
              [
                ( "read",
                  J.some (J.Array [ J.String "/tmp/read" ]) );
              ])
       with
       | Ok (File_system_permissions_legacy { legacy_read; _ }) ->
           legacy_read = Some [ "/tmp/read" ]
       | _ -> false)
      && is_error
           (serialized_managed_file_system_permissions_of_json
              (J.obj
                 [
                   ("type", J.some (J.String "restricted"));
                   ("entries", J.some (J.Array []));
                   ("glob_scan_max_depth", J.some (J.int 0));
                 ]))
      && tagged_permission_profile_of_json
           (J.obj [ ("type", J.some (J.String "disabled")) ])
         = Ok Tagged_disabled
      && (match
            permission_profile_de_of_json
              (J.obj [ ("type", J.some (J.String "read-only")) ])
          with
          | Ok (Permission_profile_legacy _) -> true
          | _ -> false) );
    ( "truncated_marker_and_legacy_model_instructions",
      truncated_marker = "...\n[Some commands were truncated]"
      && (let legacy =
            model_info_with_legacy_base_instructions_of_json
              (J.obj
                 [
                   ("slug", J.some (J.String "m"));
                   ("base_instructions", J.some (J.String "be nice"));
                 ])
          in
          J.find "model_messages" (promote_legacy_base_instructions legacy)
          <> None)
      && model_info_with_legacy_base_instructions_ref_to_json
           {
             legacy_ref_model = J.obj [ ("slug", J.some (J.String "m")) ];
             legacy_ref_base_instructions = "be nice";
           }
         = J.obj
             [
               ("slug", J.some (J.String "m"));
               ("base_instructions", J.some (J.String "be nice"));
             ] );
    ( "metadata_links_cfg_and_resolved_entries",
      metadata_links_for_os "linux"
      && metadata_links_for_os "macos"
      && not (metadata_links_for_os "windows")
      && (let entry =
            {
              resolved_path = "/tmp";
              resolved_access = Models.Access_read;
              resolved_ambient_temp_root = false;
              resolved_optional_read = true;
            }
          in
          (prepared_file_system_entry entry "/tmp").prepared_entry
          = entry)
      && invalid_path
         = "managed filesystem denial cannot be materialized safely" );
    ( "stored_targeted_moderation_and_result_metadata_entry",
      (match
         stored_targeted_moderation_of_json
           (J.obj
              [
                ("item_id", J.some (J.String "item-1"));
                ("moderated", J.some (J.Bool true));
              ])
       with
       | Ok stored -> stored.stored_moderated
       | Error _ -> false)
      && internal_chat_message_metadata_passthrough_field_bytes
         = String.length "\"internal_chat_message_metadata_passthrough\":"
      && (let entry : string result_metadata_entry = (1, 2, 3, "meta") in
          entry = (1, 2, 3, "meta")) );
    ( "mcp_media_data_url_and_resolved_paths_oncelock",
      mcp_media_data_url
        { mcp_media_data = "Zm9v"; mcp_media_mime_type = Some "image/png" }
      = "data:image/png;base64,Zm9v"
      && mcp_media_data_url
           {
             mcp_media_data = "DATA:image/png;base64,Zm9v";
             mcp_media_mime_type = None;
           }
         = "DATA:image/png;base64,Zm9v"
      && (let paths = resolved_paths [ 1; 2 ] false in
          resolved_paths_protected_metadata paths (fun () ->
              [ ("/tmp", "protected") ])
          = [ ("/tmp", "protected") ]
          && resolved_paths_protected_metadata paths (fun () -> []) = [
               ("/tmp", "protected");
             ]) );
    ( "history_rollout_event_visitor_map",
      code_mode_delivery_incomplete
      = "codex:code-mode-delivery:v1:incomplete:"
      && rollout_event_visitor_expecting = "a rollout event payload"
      && (let map = rollout_event_map_create () in
          ignore (rollout_event_map_next_key map "error");
          ignore
            (rollout_event_map_next_value map
               (J.obj
                  [
                    ( "rejected_audio_file_ids",
                      J.some (J.Array [ J.String "file-1" ]) );
                  ]));
          rollout_event_rejected_audio_file_ids map
            ~is_turn_complete:true
          = [ "file-1" ]
          && rollout_event_rejected_audio_file_ids map
               ~is_turn_complete:false
             = []) );
  ]

let check_count = List.length checks
