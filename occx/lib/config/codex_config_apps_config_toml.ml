(* Typed apps-config TOML (config/src/types.rs AppsConfigToml
   cluster, round 67).

   The config.toml shape check lived in the generic field-check
   table in Codex_config_toml_types (round 28 flatten buffering);
   this module carries the typed serde surface that had no exact
   bodies: AppsConfigToml / AppsDefaultConfig / AppConfig /
   AppToolsConfig / AppToolConfig / AppLinksConfig /
   AppLinkConfig decode, encode and Debug, plus the
   ApprovalsReviewer (protocol config_types.rs), AppToolApproval
   (config mcp_types.rs) and ToolExposureSurface (protocol
   config_types.rs) enums, AppToolsConfig::for_tool,
   AppsConfigToml::remove_tool_preapprovals and
   AppToolApproval::restrict_to.

   Serde shape:
   - Every struct carries only #[schemars(deny_unknown_fields)]:
     unknown keys are ignored by serde even repeated or
     ill-typed, and their values never decode -- except inside
     the flatten maps, where every key is an entry name.
   - Known fields decode in document order; a duplicate known
     field errors before its second value decodes, and an
     ill-typed first sighting errors first.  No field is
     required: AppsDefaultConfig.enabled / destructive_enabled /
     open_world_enabled and AppConfig.enabled default to true,
     everything else defaults to None.
   - AppsConfigToml._default is the one named field beside a
     #[serde(flatten)] HashMap<String, AppConfig>: _default
     decodes during the entry walk (a duplicate _default is a
     duplicate-field error before its second value decodes),
     while per-app entries are buffered and decode after the
     walk, in document order among themselves, however the
     document interleaves them.  AppToolsConfig / AppLinksConfig
     are flatten HashMaps outright.  A duplicate map key decodes
     every sighting and keeps the last.
   - All three enums are derive enums: an unknown string is the
     unknown-variant wording (ApprovalsReviewer lists only the
     canonical user / auto_review, the guardian_subagent alias
     decodes but is not listed), a non-string is "invalid type:
     ..., expected enum <Name>".  A TOML datetime deserializes
     as its string spelling.
   - Serialize: AppsDefaultConfig.enabled and AppConfig.enabled
     always materialize; destructive_enabled / open_world_enabled
     skip when true (skip_serializing_if = Clone::clone); every
     Option field skips when None; present fields encode in
     declaration order, _default first.  Unknown keys drop on
     encode; encode does not re-validate.
   - Debug is derived; the HashMaps print in canonical sorted
     key order here (upstream iteration order is unspecified).

   Reuse note: ococ has no apps-config surface (registration
   only, no linking). *)

module T = Codex_toml

type approvals_reviewer = User | Auto_review
type app_tool_approval = Auto | Prompt | Writes | Approve
type tool_exposure_surface = Code_mode | Deferred | Direct

type apps_default = {
  ad_enabled : bool;
  ad_approvals_reviewer : approvals_reviewer option;
  ad_destructive_enabled : bool;
  ad_open_world_enabled : bool;
  ad_default_tools_approval_mode : app_tool_approval option;
}

type app_tool = {
  at_enabled : bool option;
  at_approval_mode : app_tool_approval option;
  at_approvals_reviewer : approvals_reviewer option;
}

type app_tools = { tools_map : (string * app_tool) list }

type app_link = {
  al_approvals_reviewer : approvals_reviewer option;
  al_default_tools_approval_mode : app_tool_approval option;
}

type app_links = { links_map : (string * app_link) list }

type app_config = {
  ac_enabled : bool;
  ac_omit_tools_from : tool_exposure_surface list option;
  ac_approvals_reviewer : approvals_reviewer option;
  ac_destructive_enabled : bool option;
  ac_open_world_enabled : bool option;
  ac_default_tools_approval_mode : app_tool_approval option;
  ac_default_tools_enabled : bool option;
  ac_tools : app_tools option;
  ac_links : app_links option;
}

type apps_config = {
  cfg_default : apps_default option;
  cfg_apps : (string * app_config) list;
}

let default_approvals_reviewer = User
let default_app_tool_approval = Auto

let default_apps_default =
  {
    ad_enabled = true;
    ad_approvals_reviewer = None;
    ad_destructive_enabled = true;
    ad_open_world_enabled = true;
    ad_default_tools_approval_mode = None;
  }

let default_app_tool =
  {
    at_enabled = None;
    at_approval_mode = None;
    at_approvals_reviewer = None;
  }

let default_app_tools = { tools_map = [] }

let default_app_link =
  { al_approvals_reviewer = None; al_default_tools_approval_mode = None }

let default_app_links = { links_map = [] }

let default_app_config =
  {
    ac_enabled = true;
    ac_omit_tools_from = None;
    ac_approvals_reviewer = None;
    ac_destructive_enabled = None;
    ac_open_world_enabled = None;
    ac_default_tools_approval_mode = None;
    ac_default_tools_enabled = None;
    ac_tools = None;
    ac_links = None;
  }

let default_apps_config = { cfg_default = None; cfg_apps = [] }

let approvals_reviewer_to_string = function
  | User -> "user"
  | Auto_review -> "auto_review"

let approvals_reviewer_of_string = function
  | "user" -> Some User
  | "auto_review" | "guardian_subagent" -> Some Auto_review
  | _ -> None

let app_tool_approval_to_string = function
  | Auto -> "auto"
  | Prompt -> "prompt"
  | Writes -> "writes"
  | Approve -> "approve"

let app_tool_approval_of_string = function
  | "auto" -> Some Auto
  | "prompt" -> Some Prompt
  | "writes" -> Some Writes
  | "approve" -> Some Approve
  | _ -> None

let tool_exposure_surface_to_string = function
  | Code_mode -> "code_mode"
  | Deferred -> "deferred"
  | Direct -> "direct"

let tool_exposure_surface_of_string = function
  | "code_mode" -> Some Code_mode
  | "deferred" -> Some Deferred
  | "direct" -> Some Direct
  | _ -> None

(* AppToolApproval::restrict_to (mcp_types.rs): Auto and Writes
   are incomparable, their conservative intersection is Prompt. *)
let restrict_to self requested =
  match (self, requested) with
  | Prompt, _ | _, Prompt -> Prompt
  | Approve, mode | mode, Approve -> mode
  | Auto, Auto -> Auto
  | Writes, Writes -> Writes
  | Auto, Writes | Writes, Auto -> Prompt

(* AppToolsConfig::for_tool: raw name first, title as fallback. *)
let for_tool tools ~name ~title =
  match List.assoc_opt name tools.tools_map with
  | Some _ as found -> found
  | None -> (
      match title with
      | None -> None
      | Some title -> List.assoc_opt title tools.tools_map)

(* AppsConfigToml::remove_tool_preapprovals: Approve becomes
   Auto at every scope; omitted modes stay omitted. *)
let remove_tool_preapprovals config =
  let normalize = function
    | Some Approve -> Some Auto
    | other -> other
  in
  {
    cfg_default =
      Option.map
        (fun d ->
          {
            d with
            ad_default_tools_approval_mode =
              normalize d.ad_default_tools_approval_mode;
          })
        config.cfg_default;
    cfg_apps =
      List.map
        (fun (name, app) ->
          ( name,
            {
              app with
              ac_default_tools_approval_mode =
                normalize app.ac_default_tools_approval_mode;
              ac_tools =
                Option.map
                  (fun tools ->
                    {
                      tools_map =
                        List.map
                          (fun (tool_name, tool) ->
                            ( tool_name,
                              {
                                tool with
                                at_approval_mode =
                                  normalize tool.at_approval_mode;
                              } ))
                          tools.tools_map;
                    })
                  app.ac_tools;
              ac_links =
                Option.map
                  (fun links ->
                    {
                      links_map =
                        List.map
                          (fun (link_id, link) ->
                            ( link_id,
                              {
                                link with
                                al_default_tools_approval_mode =
                                  normalize
                                    link.al_default_tools_approval_mode;
                              } ))
                          links.links_map;
                    })
                  app.ac_links;
            } ))
        config.cfg_apps;
  }

(* ---------- decode helpers ---------- *)

let invalid_type value expected =
  Error
    (Printf.sprintf "invalid type: %s, expected %s" (T.unexpected value)
       expected)

let duplicate_field key =
  Error (Printf.sprintf "duplicate field `%s`" key)

(* toml Datetime deserializes into a String field upstream. *)
let string_of_value = function
  | T.String s -> Some s
  | T.Datetime (s, _) -> Some s
  | _ -> None

let decode_bool value =
  match value with
  | T.Boolean b -> Ok b
  | _ -> invalid_type value "a boolean"

let unknown_variant value variants =
  Error
    (Printf.sprintf "unknown variant `%s`, expected %s" value
       (match variants with
       | [ one ] -> Printf.sprintf "`%s`" one
       | [ first; second ] ->
           Printf.sprintf "`%s` or `%s`" first second
       | many ->
           "one of "
           ^ String.concat ", " (List.map (Printf.sprintf "`%s`") many)))

let decode_derive_enum name variants of_string value =
  match string_of_value value with
  | Some s -> (
      match of_string s with
      | Some decoded -> Ok decoded
      | None -> unknown_variant s variants)
  | None -> invalid_type value ("enum " ^ name)

let decode_approvals_reviewer =
  decode_derive_enum "ApprovalsReviewer" [ "user"; "auto_review" ]
    approvals_reviewer_of_string

let decode_app_tool_approval =
  decode_derive_enum "AppToolApproval"
    [ "auto"; "prompt"; "writes"; "approve" ]
    app_tool_approval_of_string

let decode_tool_exposure_surface =
  decode_derive_enum "ToolExposureSurface"
    [ "code_mode"; "deferred"; "direct" ]
    tool_exposure_surface_of_string

let decode_surface_list value =
  match value with
  | T.Array xs ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | x :: rest -> (
            match decode_tool_exposure_surface x with
            | Ok surface -> go (surface :: acc) rest
            | Error _ as e -> e)
      in
      go [] xs
  | _ -> invalid_type value "a sequence"

(* Plain struct walk: known fields decode in document order,
   unknown keys are ignored without decoding their values, a
   duplicate known field errors before its second value. *)
let decode_struct entries initial handlers =
  let rec go seen acc = function
    | [] -> Ok acc
    | (k, v) :: rest -> (
        match List.assoc_opt k handlers with
        | None -> go seen acc rest
        | Some handler ->
            if List.mem k seen then duplicate_field k
            else (
              match handler acc v with
              | Ok acc -> go (k :: seen) acc rest
              | Error _ as e -> e))
  in
  go [] initial entries

let field decode_value apply acc value =
  match decode_value value with
  | Ok decoded -> Ok (apply acc decoded)
  | Error _ as e -> e

let opt_field decode_value apply =
  field decode_value (fun acc decoded -> apply acc (Some decoded))

(* Flatten HashMap walk: every sighting decodes in document
   order, the last sighting of a key wins, canonical sorted. *)
let decode_map entries decode_entry =
  let rec go acc = function
    | [] ->
        Ok
          (List.sort (fun (a, _) (b, _) -> String.compare a b) acc)
    | (k, v) :: rest -> (
        match decode_entry v with
        | Ok decoded ->
            go ((k, decoded) :: List.remove_assoc k acc) rest
        | Error _ as e -> e)
  in
  go [] entries

(* ---------- struct decoders ---------- *)

let decode_apps_default value =
  match value with
  | T.Table entries ->
      decode_struct entries default_apps_default
        [
          ( "enabled",
            field decode_bool (fun acc b -> { acc with ad_enabled = b })
          );
          ( "approvals_reviewer",
            opt_field decode_approvals_reviewer (fun acc r ->
                { acc with ad_approvals_reviewer = r }) );
          ( "destructive_enabled",
            field decode_bool (fun acc b ->
                { acc with ad_destructive_enabled = b }) );
          ( "open_world_enabled",
            field decode_bool (fun acc b ->
                { acc with ad_open_world_enabled = b }) );
          ( "default_tools_approval_mode",
            opt_field decode_app_tool_approval (fun acc m ->
                { acc with ad_default_tools_approval_mode = m }) );
        ]
  | _ -> invalid_type value "struct AppsDefaultConfig"

let decode_app_tool value =
  match value with
  | T.Table entries ->
      decode_struct entries default_app_tool
        [
          ( "enabled",
            opt_field decode_bool (fun acc b ->
                { acc with at_enabled = b }) );
          ( "approval_mode",
            opt_field decode_app_tool_approval (fun acc m ->
                { acc with at_approval_mode = m }) );
          ( "approvals_reviewer",
            opt_field decode_approvals_reviewer (fun acc r ->
                { acc with at_approvals_reviewer = r }) );
        ]
  | _ -> invalid_type value "struct AppToolConfig"

let decode_app_tools value =
  match value with
  | T.Table entries -> (
      match decode_map entries decode_app_tool with
      | Ok tools_map -> Ok { tools_map }
      | Error _ as e -> e)
  | _ -> invalid_type value "struct AppToolsConfig"

let decode_app_link value =
  match value with
  | T.Table entries ->
      decode_struct entries default_app_link
        [
          ( "approvals_reviewer",
            opt_field decode_approvals_reviewer (fun acc r ->
                { acc with al_approvals_reviewer = r }) );
          ( "default_tools_approval_mode",
            opt_field decode_app_tool_approval (fun acc m ->
                { acc with al_default_tools_approval_mode = m }) );
        ]
  | _ -> invalid_type value "struct AppLinkConfig"

let decode_app_links value =
  match value with
  | T.Table entries -> (
      match decode_map entries decode_app_link with
      | Ok links_map -> Ok { links_map }
      | Error _ as e -> e)
  | _ -> invalid_type value "struct AppLinksConfig"

let decode_app_config value =
  match value with
  | T.Table entries ->
      decode_struct entries default_app_config
        [
          ( "enabled",
            field decode_bool (fun acc b -> { acc with ac_enabled = b })
          );
          ( "omit_tools_from",
            opt_field decode_surface_list (fun acc xs ->
                { acc with ac_omit_tools_from = xs }) );
          ( "approvals_reviewer",
            opt_field decode_approvals_reviewer (fun acc r ->
                { acc with ac_approvals_reviewer = r }) );
          ( "destructive_enabled",
            opt_field decode_bool (fun acc b ->
                { acc with ac_destructive_enabled = b }) );
          ( "open_world_enabled",
            opt_field decode_bool (fun acc b ->
                { acc with ac_open_world_enabled = b }) );
          ( "default_tools_approval_mode",
            opt_field decode_app_tool_approval (fun acc m ->
                { acc with ac_default_tools_approval_mode = m }) );
          ( "default_tools_enabled",
            opt_field decode_bool (fun acc b ->
                { acc with ac_default_tools_enabled = b }) );
          ( "tools",
            opt_field decode_app_tools (fun acc tools ->
                { acc with ac_tools = tools }) );
          ( "links",
            opt_field decode_app_links (fun acc links ->
                { acc with ac_links = links }) );
        ]
  | _ -> invalid_type value "struct AppConfig"

(* AppsConfigToml: _default decodes during the walk (duplicate
   _default errors before its second value), per-app entries are
   flatten-buffered and decode after the walk in document order. *)
let decode value =
  match value with
  | T.Table entries ->
      let rec go seen_default default buffered = function
        | [] -> (
            match decode_map (List.rev buffered) decode_app_config with
            | Ok cfg_apps -> Ok { cfg_default = default; cfg_apps }
            | Error _ as e -> e)
        | ("_default", v) :: rest ->
            if seen_default then duplicate_field "_default"
            else (
              match decode_apps_default v with
              | Ok decoded -> go true (Some decoded) buffered rest
              | Error _ as e -> e)
        | entry :: rest -> go seen_default default (entry :: buffered) rest
      in
      go false None [] entries
  | _ -> invalid_type value "struct AppsConfigToml"

(* ---------- encode (derived Serialize) ---------- *)

let opt_entry name encode_value = function
  | None -> []
  | Some value -> [ (name, encode_value value) ]

let encode_approvals_reviewer reviewer =
  T.String (approvals_reviewer_to_string reviewer)

let encode_app_tool_approval mode =
  T.String (app_tool_approval_to_string mode)

let sorted entries =
  List.sort (fun (a, _) (b, _) -> String.compare a b) entries

let encode_apps_default default =
  T.Table
    ([ ("enabled", T.Boolean default.ad_enabled) ]
    @ opt_entry "approvals_reviewer" encode_approvals_reviewer
        default.ad_approvals_reviewer
    @ (if default.ad_destructive_enabled then []
       else [ ("destructive_enabled", T.Boolean false) ])
    @ (if default.ad_open_world_enabled then []
       else [ ("open_world_enabled", T.Boolean false) ])
    @ opt_entry "default_tools_approval_mode" encode_app_tool_approval
        default.ad_default_tools_approval_mode)

let encode_app_tool tool =
  T.Table
    (opt_entry "enabled" (fun b -> T.Boolean b) tool.at_enabled
    @ opt_entry "approval_mode" encode_app_tool_approval
        tool.at_approval_mode
    @ opt_entry "approvals_reviewer" encode_approvals_reviewer
        tool.at_approvals_reviewer)

let encode_app_tools tools =
  T.Table
    (List.map
       (fun (name, tool) -> (name, encode_app_tool tool))
       (sorted tools.tools_map))

let encode_app_link link =
  T.Table
    (opt_entry "approvals_reviewer" encode_approvals_reviewer
       link.al_approvals_reviewer
    @ opt_entry "default_tools_approval_mode" encode_app_tool_approval
        link.al_default_tools_approval_mode)

let encode_app_links links =
  T.Table
    (List.map
       (fun (name, link) -> (name, encode_app_link link))
       (sorted links.links_map))

let encode_app_config app =
  T.Table
    ([ ("enabled", T.Boolean app.ac_enabled) ]
    @ opt_entry "omit_tools_from"
        (fun surfaces ->
          T.Array
            (List.map
               (fun surface ->
                 T.String (tool_exposure_surface_to_string surface))
               surfaces))
        app.ac_omit_tools_from
    @ opt_entry "approvals_reviewer" encode_approvals_reviewer
        app.ac_approvals_reviewer
    @ opt_entry "destructive_enabled" (fun b -> T.Boolean b)
        app.ac_destructive_enabled
    @ opt_entry "open_world_enabled" (fun b -> T.Boolean b)
        app.ac_open_world_enabled
    @ opt_entry "default_tools_approval_mode" encode_app_tool_approval
        app.ac_default_tools_approval_mode
    @ opt_entry "default_tools_enabled" (fun b -> T.Boolean b)
        app.ac_default_tools_enabled
    @ opt_entry "tools" encode_app_tools app.ac_tools
    @ opt_entry "links" encode_app_links app.ac_links)

let encode config =
  T.Table
    (opt_entry "_default" encode_apps_default config.cfg_default
    @ List.map
        (fun (name, app) -> (name, encode_app_config app))
        (sorted config.cfg_apps))

(* ---------- Debug (derived) ---------- *)

let approvals_reviewer_debug = function
  | User -> "User"
  | Auto_review -> "AutoReview"

let app_tool_approval_debug = function
  | Auto -> "Auto"
  | Prompt -> "Prompt"
  | Writes -> "Writes"
  | Approve -> "Approve"

let tool_exposure_surface_debug = function
  | Code_mode -> "CodeMode"
  | Deferred -> "Deferred"
  | Direct -> "Direct"

let debug_opt debug = function
  | None -> "None"
  | Some value -> "Some(" ^ debug value ^ ")"

let debug_map debug_value entries =
  "{"
  ^ String.concat ", "
      (List.map
         (fun (name, value) ->
           T.rust_debug_string name ^ ": " ^ debug_value value)
         (sorted entries))
  ^ "}"

let debug_apps_default default =
  Printf.sprintf
    "AppsDefaultConfig { enabled: %b, approvals_reviewer: %s, \
     destructive_enabled: %b, open_world_enabled: %b, \
     default_tools_approval_mode: %s }"
    default.ad_enabled
    (debug_opt approvals_reviewer_debug default.ad_approvals_reviewer)
    default.ad_destructive_enabled default.ad_open_world_enabled
    (debug_opt app_tool_approval_debug
       default.ad_default_tools_approval_mode)

let debug_app_tool tool =
  Printf.sprintf
    "AppToolConfig { enabled: %s, approval_mode: %s, \
     approvals_reviewer: %s }"
    (debug_opt string_of_bool tool.at_enabled)
    (debug_opt app_tool_approval_debug tool.at_approval_mode)
    (debug_opt approvals_reviewer_debug tool.at_approvals_reviewer)

let debug_app_tools tools =
  Printf.sprintf "AppToolsConfig { tools: %s }"
    (debug_map debug_app_tool tools.tools_map)

let debug_app_link link =
  Printf.sprintf
    "AppLinkConfig { approvals_reviewer: %s, \
     default_tools_approval_mode: %s }"
    (debug_opt approvals_reviewer_debug link.al_approvals_reviewer)
    (debug_opt app_tool_approval_debug
       link.al_default_tools_approval_mode)

let debug_app_links links =
  Printf.sprintf "AppLinksConfig { links: %s }"
    (debug_map debug_app_link links.links_map)

let debug_app_config app =
  Printf.sprintf
    "AppConfig { enabled: %b, omit_tools_from: %s, \
     approvals_reviewer: %s, destructive_enabled: %s, \
     open_world_enabled: %s, default_tools_approval_mode: %s, \
     default_tools_enabled: %s, tools: %s, links: %s }"
    app.ac_enabled
    (debug_opt
       (fun surfaces ->
         "["
         ^ String.concat ", "
             (List.map tool_exposure_surface_debug surfaces)
         ^ "]")
       app.ac_omit_tools_from)
    (debug_opt approvals_reviewer_debug app.ac_approvals_reviewer)
    (debug_opt string_of_bool app.ac_destructive_enabled)
    (debug_opt string_of_bool app.ac_open_world_enabled)
    (debug_opt app_tool_approval_debug
       app.ac_default_tools_approval_mode)
    (debug_opt string_of_bool app.ac_default_tools_enabled)
    (debug_opt debug_app_tools app.ac_tools)
    (debug_opt debug_app_links app.ac_links)

let debug config =
  Printf.sprintf "AppsConfigToml { default: %s, apps: %s }"
    (debug_opt debug_apps_default config.cfg_default)
    (debug_map debug_app_config config.cfg_apps)
