(* Typed plugins-config TOML (config/src/types.rs
   PluginsConfigToml cluster, round 68).

   The config.toml shape check lived in the generic field-check
   table in Codex_config_toml_types (FPlugins, round 28 flatten
   buffering; PluginConfig.apps joined it in round 67); this
   module carries the typed serde surface that had no exact
   bodies: PluginsConfigToml / PluginsDefaultConfig (protocol
   config_types.rs) / PluginConfig / PluginMcpServerConfig /
   McpServerToolConfig (config mcp_types.rs) decode, encode and
   Debug, plus PluginsConfigToml::allows_plugin and
   McpServerToolConfig::restrict_output_token_limit.  The
   AppConfig values under PluginConfig.apps and the
   AppToolApproval enum reuse the round-67 apps module bodies.

   Serde shape:
   - Every struct carries only #[schemars(deny_unknown_fields)]:
     unknown keys are ignored by serde even repeated or
     ill-typed, and their values never decode -- except inside
     the flatten plugins map, where every key is a plugin id.
     The Rust field name has_unsupported_ema_auth is not a serde
     key (renamed to ema_auth), so it is an ignored unknown key.
   - Known fields decode in document order; a duplicate known
     field errors before its second value decodes (duplicate
     `ema_auth` included), and an ill-typed first sighting
     errors first.  No field is required: PluginsDefaultConfig
     .enabled defaults to true, has_unsupported_ema_auth to
     false, everything else to None / an empty map.  Neither
     PluginsDefaultConfig nor PluginConfig derives Default
     upstream; the default_* values here are the empty-table
     decode.
   - ema_auth has a custom deserialize_with: IgnoredAny, so any
     value at all (table, sequence, ill-typed scalar) decodes
     to has_unsupported_ema_auth = true.  Presence alone retires
     the overlay; the value is never inspected.
   - PluginsConfigToml._default is the one named field beside a
     #[serde(flatten)] HashMap<String, PluginConfig>: _default
     decodes during the entry walk (a duplicate _default is a
     duplicate-field error before its second value decodes),
     while per-plugin entries are buffered and decode after the
     walk, in document order among themselves, however the
     document interleaves them.  A duplicate map key (plugin
     id, mcp_servers / apps / tools entry) decodes every
     sighting and keeps the last.
   - output_token_limit is Option<NonZeroUsize>: zero and
     negative integers are "invalid value: integer `N`, expected
     a nonzero usize", a non-integer is "invalid type: ...,
     expected a nonzero usize".  String fields and string-list
     elements accept a TOML datetime as its string spelling.
   - Serialize: PluginsDefaultConfig.enabled always
     materializes; ema_auth materializes as `ema_auth = true`
     exactly when has_unsupported_ema_auth holds
     (skip_serializing_if = Not::not, renamed key); every Option
     field skips when None; mcp_servers / apps / tools skip
     when empty; present fields encode in declaration order,
     _default first.  Unknown keys drop on encode; encode does
     not re-validate.
   - Debug is derived; the HashMaps print in canonical sorted
     key order here (upstream iteration order is unspecified).

   Reuse note: ococ has no plugins-config surface (registration
   only, no linking). *)

module T = Codex_toml
module Apps = Codex_config_apps_config_toml

type plugins_default = { pd_enabled : bool }

type mcp_server_tool = {
  mst_approval_mode : Apps.app_tool_approval option;
  mst_output_token_limit : int64 option;
}

type plugin_mcp_server = {
  pms_enabled : bool option;
  pms_has_unsupported_ema_auth : bool;
  pms_default_tools_approval_mode : Apps.app_tool_approval option;
  pms_enabled_tools : string list option;
  pms_disabled_tools : string list option;
  pms_tools : (string * mcp_server_tool) list;
}

type plugin_config = {
  pc_enabled : bool option;
  pc_remote_plugin_id : string option;
  pc_release_id : string option;
  pc_auto_provision : bool option;
  pc_mcp_servers : (string * plugin_mcp_server) list;
  pc_apps : (string * Apps.app_config) list;
}

type plugins_config = {
  cfg_default : plugins_default option;
  cfg_plugins : (string * plugin_config) list;
}

(* Empty-table decodes (PluginsDefaultConfig / PluginConfig
   derive no Default upstream; every field defaults). *)
let default_plugins_default = { pd_enabled = true }

let default_mcp_server_tool =
  { mst_approval_mode = None; mst_output_token_limit = None }

let default_plugin_mcp_server =
  {
    pms_enabled = None;
    pms_has_unsupported_ema_auth = false;
    pms_default_tools_approval_mode = None;
    pms_enabled_tools = None;
    pms_disabled_tools = None;
    pms_tools = [];
  }

let default_plugin_config =
  {
    pc_enabled = None;
    pc_remote_plugin_id = None;
    pc_release_id = None;
    pc_auto_provision = None;
    pc_mcp_servers = [];
    pc_apps = [];
  }

let default_plugins_config = { cfg_default = None; cfg_plugins = [] }

(* PluginsConfigToml::allows_plugin: only plugins without an
   explicit `enabled` inherit _default; absence of both allows. *)
let allows_plugin config plugin_id =
  match
    Option.bind (List.assoc_opt plugin_id config.cfg_plugins) (fun plugin ->
        plugin.pc_enabled)
  with
  | Some enabled -> enabled
  | None -> (
      match config.cfg_default with
      | Some default -> default.pd_enabled
      | None -> true)

(* McpServerToolConfig::restrict_output_token_limit: the
   stricter explicit budget wins, approval policy untouched. *)
let restrict_output_token_limit tool limit =
  let output_token_limit =
    match (tool.mst_output_token_limit, limit) with
    | Some current, Some limit -> Some (Int64.min current limit)
    | (Some _ as current), None -> current
    | None, limit -> limit
  in
  { tool with mst_output_token_limit = output_token_limit }

(* ---------- decode ---------- *)

let decode_string value =
  match Apps.string_of_value value with
  | Some s -> Ok s
  | None -> Apps.invalid_type value "a string"

let decode_string_list value =
  match value with
  | T.Array xs ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | x :: rest -> (
            match decode_string x with
            | Ok s -> go (s :: acc) rest
            | Error _ as e -> e)
      in
      go [] xs
  | _ -> Apps.invalid_type value "a sequence"

let decode_nonzero_usize value =
  match value with
  | T.Integer i when i > 0L -> Ok i
  | T.Integer i ->
      Error
        (Printf.sprintf
           "invalid value: integer `%Ld`, expected a nonzero usize" i)
  | _ -> Apps.invalid_type value "a nonzero usize"

(* unsupported_plugin_ema_auth: IgnoredAny, presence is true. *)
let decode_ema_auth _value = Ok true

let decode_plugins_default value =
  match value with
  | T.Table entries ->
      Apps.decode_struct entries default_plugins_default
        [
          ( "enabled",
            Apps.field Apps.decode_bool (fun _acc b ->
                { pd_enabled = b }) );
        ]
  | _ -> Apps.invalid_type value "struct PluginsDefaultConfig"

let decode_mcp_server_tool value =
  match value with
  | T.Table entries ->
      Apps.decode_struct entries default_mcp_server_tool
        [
          ( "approval_mode",
            Apps.opt_field Apps.decode_app_tool_approval (fun acc m ->
                { acc with mst_approval_mode = m }) );
          ( "output_token_limit",
            Apps.opt_field decode_nonzero_usize (fun acc n ->
                { acc with mst_output_token_limit = n }) );
        ]
  | _ -> Apps.invalid_type value "struct McpServerToolConfig"

let decode_plugin_mcp_server value =
  match value with
  | T.Table entries ->
      Apps.decode_struct entries default_plugin_mcp_server
        [
          ( "enabled",
            Apps.opt_field Apps.decode_bool (fun acc b ->
                { acc with pms_enabled = b }) );
          ( "ema_auth",
            Apps.field decode_ema_auth (fun acc present ->
                { acc with pms_has_unsupported_ema_auth = present }) );
          ( "default_tools_approval_mode",
            Apps.opt_field Apps.decode_app_tool_approval (fun acc m ->
                { acc with pms_default_tools_approval_mode = m }) );
          ( "enabled_tools",
            Apps.opt_field decode_string_list (fun acc xs ->
                { acc with pms_enabled_tools = xs }) );
          ( "disabled_tools",
            Apps.opt_field decode_string_list (fun acc xs ->
                { acc with pms_disabled_tools = xs }) );
          ( "tools",
            Apps.field
              (fun v ->
                match v with
                | T.Table tools ->
                    Apps.decode_map tools decode_mcp_server_tool
                | _ -> Apps.invalid_type v "a map")
              (fun acc tools -> { acc with pms_tools = tools }) );
        ]
  | _ -> Apps.invalid_type value "struct PluginMcpServerConfig"

let decode_plugin_config value =
  match value with
  | T.Table entries ->
      Apps.decode_struct entries default_plugin_config
        [
          ( "enabled",
            Apps.opt_field Apps.decode_bool (fun acc b ->
                { acc with pc_enabled = b }) );
          ( "remote_plugin_id",
            Apps.opt_field decode_string (fun acc s ->
                { acc with pc_remote_plugin_id = s }) );
          ( "release_id",
            Apps.opt_field decode_string (fun acc s ->
                { acc with pc_release_id = s }) );
          ( "auto_provision",
            Apps.opt_field Apps.decode_bool (fun acc b ->
                { acc with pc_auto_provision = b }) );
          ( "mcp_servers",
            Apps.field
              (fun v ->
                match v with
                | T.Table servers ->
                    Apps.decode_map servers decode_plugin_mcp_server
                | _ -> Apps.invalid_type v "a map")
              (fun acc servers -> { acc with pc_mcp_servers = servers })
          );
          ( "apps",
            Apps.field
              (fun v ->
                match v with
                | T.Table apps -> Apps.decode_map apps Apps.decode_app_config
                | _ -> Apps.invalid_type v "a map")
              (fun acc apps -> { acc with pc_apps = apps }) );
        ]
  | _ -> Apps.invalid_type value "struct PluginConfig"

(* PluginsConfigToml: _default decodes during the walk
   (duplicate _default errors before its second value),
   per-plugin entries are flatten-buffered and decode after the
   walk in document order. *)
let decode value =
  match value with
  | T.Table entries ->
      let rec go seen_default default buffered = function
        | [] -> (
            match Apps.decode_map (List.rev buffered) decode_plugin_config with
            | Ok cfg_plugins -> Ok { cfg_default = default; cfg_plugins }
            | Error _ as e -> e)
        | ("_default", v) :: rest ->
            if seen_default then Apps.duplicate_field "_default"
            else (
              match decode_plugins_default v with
              | Ok decoded -> go true (Some decoded) buffered rest
              | Error _ as e -> e)
        | entry :: rest -> go seen_default default (entry :: buffered) rest
      in
      go false None [] entries
  | _ -> Apps.invalid_type value "struct PluginsConfigToml"

(* ---------- encode (derived Serialize) ---------- *)

let encode_plugins_default default =
  T.Table [ ("enabled", T.Boolean default.pd_enabled) ]

let encode_mcp_server_tool tool =
  T.Table
    (Apps.opt_entry "approval_mode" Apps.encode_app_tool_approval
       tool.mst_approval_mode
    @ Apps.opt_entry "output_token_limit"
        (fun n -> T.Integer n)
        tool.mst_output_token_limit)

let encode_plugin_mcp_server server =
  T.Table
    (Apps.opt_entry "enabled" (fun b -> T.Boolean b) server.pms_enabled
    @ (if server.pms_has_unsupported_ema_auth then
         [ ("ema_auth", T.Boolean true) ]
       else [])
    @ Apps.opt_entry "default_tools_approval_mode"
        Apps.encode_app_tool_approval
        server.pms_default_tools_approval_mode
    @ Apps.opt_entry "enabled_tools"
        (fun xs -> T.Array (List.map (fun s -> T.String s) xs))
        server.pms_enabled_tools
    @ Apps.opt_entry "disabled_tools"
        (fun xs -> T.Array (List.map (fun s -> T.String s) xs))
        server.pms_disabled_tools
    @ (if server.pms_tools = [] then []
       else
         [
           ( "tools",
             T.Table
               (List.map
                  (fun (name, tool) -> (name, encode_mcp_server_tool tool))
                  (Apps.sorted server.pms_tools)) );
         ]))

let encode_plugin_config plugin =
  T.Table
    (Apps.opt_entry "enabled" (fun b -> T.Boolean b) plugin.pc_enabled
    @ Apps.opt_entry "remote_plugin_id" (fun s -> T.String s)
        plugin.pc_remote_plugin_id
    @ Apps.opt_entry "release_id" (fun s -> T.String s)
        plugin.pc_release_id
    @ Apps.opt_entry "auto_provision" (fun b -> T.Boolean b)
        plugin.pc_auto_provision
    @ (if plugin.pc_mcp_servers = [] then []
       else
         [
           ( "mcp_servers",
             T.Table
               (List.map
                  (fun (name, server) ->
                    (name, encode_plugin_mcp_server server))
                  (Apps.sorted plugin.pc_mcp_servers)) );
         ])
    @ (if plugin.pc_apps = [] then []
       else
         [
           ( "apps",
             T.Table
               (List.map
                  (fun (name, app) -> (name, Apps.encode_app_config app))
                  (Apps.sorted plugin.pc_apps)) );
         ]))

let encode config =
  T.Table
    (Apps.opt_entry "_default" encode_plugins_default config.cfg_default
    @ List.map
        (fun (name, plugin) -> (name, encode_plugin_config plugin))
        (Apps.sorted config.cfg_plugins))

(* ---------- Debug (derived) ---------- *)

let debug_plugins_default default =
  Printf.sprintf "PluginsDefaultConfig { enabled: %b }" default.pd_enabled

let debug_mcp_server_tool tool =
  Printf.sprintf
    "McpServerToolConfig { approval_mode: %s, output_token_limit: %s }"
    (Apps.debug_opt Apps.app_tool_approval_debug tool.mst_approval_mode)
    (Apps.debug_opt Int64.to_string tool.mst_output_token_limit)

let debug_string_list xs =
  "["
  ^ String.concat ", " (List.map T.rust_debug_string xs)
  ^ "]"

let debug_plugin_mcp_server server =
  Printf.sprintf
    "PluginMcpServerConfig { enabled: %s, \
     has_unsupported_ema_auth: %b, default_tools_approval_mode: %s, \
     enabled_tools: %s, disabled_tools: %s, tools: %s }"
    (Apps.debug_opt string_of_bool server.pms_enabled)
    server.pms_has_unsupported_ema_auth
    (Apps.debug_opt Apps.app_tool_approval_debug
       server.pms_default_tools_approval_mode)
    (Apps.debug_opt debug_string_list server.pms_enabled_tools)
    (Apps.debug_opt debug_string_list server.pms_disabled_tools)
    (Apps.debug_map debug_mcp_server_tool server.pms_tools)

let debug_plugin_config plugin =
  Printf.sprintf
    "PluginConfig { enabled: %s, remote_plugin_id: %s, \
     release_id: %s, auto_provision: %s, mcp_servers: %s, apps: %s }"
    (Apps.debug_opt string_of_bool plugin.pc_enabled)
    (Apps.debug_opt T.rust_debug_string plugin.pc_remote_plugin_id)
    (Apps.debug_opt T.rust_debug_string plugin.pc_release_id)
    (Apps.debug_opt string_of_bool plugin.pc_auto_provision)
    (Apps.debug_map debug_plugin_mcp_server plugin.pc_mcp_servers)
    (Apps.debug_map Apps.debug_app_config plugin.pc_apps)

let debug config =
  Printf.sprintf "PluginsConfigToml { default: %s, plugins: %s }"
    (Apps.debug_opt debug_plugins_default config.cfg_default)
    (Apps.debug_map debug_plugin_config config.cfg_plugins)
