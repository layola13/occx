(* Completeness round 27 (2026-12-25), protocol line: attribute /
   impl / field layer audit.  This module ontologizes the pub
   types and constants of protocol/src/config_types.rs,
   protocol/src/mcp_policy.rs, protocol/src/mcp_approval_meta.rs
   and protocol/src/mcp.rs whose names occurred nowhere in
   occx/lib/protocol (census in
   Codex_attribute_impl_field_census): ToolResultLogConfig,
   WebSearchFilters / WebSearchUserLocation /
   WebSearchUserLocationType / WebSearchConfig,
   ShellEnvironmentPolicyFilter, WindowsSandboxProxySettingsMode,
   TrustLevel, AltScreenMode, the whole mcp_policy matcher tree
   (EnvironmentMcpPolicy was an opaque wire record in
   Codex_protocol_types; it is now this typed form), the
   mcp_approval_meta key constants + McpApprovalCancellationReason,
   and ENTERPRISE_MANAGED_AUTHORIZATION_EXTENSION_ID.
   Serde attributes are the semantics: rename_all spellings,
   #[serde(default)] container/field defaults, untagged and
   internally-tagged matcher forms, deny_unknown_fields where
   upstream declares it (schemars(deny_unknown_fields) is schema
   only and does NOT reject unknown fields on decode).
   Matcher *evaluation* (exact/prefix/regex against a live MCP
   server) lives in the config crate upstream
   (config/src/mcp_requirements.rs), not in protocol; only the
   protocol-owned shapes and their decode rules are here.
   ococ overlap registered only: ococ has no codex config_types /
   mcp_policy surface; nothing reused. *)

module J = Codex_json
module Cfg = Codex_config_types

let ( let* ) = Result.bind

let missing ctx field =
  Error (Printf.sprintf "%s: missing field `%s`" ctx field)

let req_string ctx j field =
  match J.find field j with
  | Some (J.String s) -> Ok s
  | Some _ -> Error (Printf.sprintf "%s.%s: expected string" ctx field)
  | None -> missing ctx field

let opt_string_strict ctx j field =
  match J.find field j with
  | None | Some J.Null -> Ok None
  | Some (J.String s) -> Ok (Some s)
  | Some _ -> Error (Printf.sprintf "%s.%s: expected string or null" ctx field)

let opt_string_list ctx j field =
  match J.find field j with
  | None | Some J.Null -> Ok None
  | Some (J.Array xs) ->
      let rec go acc = function
        | [] -> Ok (Some (List.rev acc))
        | J.String s :: rest -> go (s :: acc) rest
        | _ :: _ ->
            Error (Printf.sprintf "%s.%s: expected string array" ctx field)
      in
      go [] xs
  | Some _ -> Error (Printf.sprintf "%s.%s: expected array or null" ctx field)

let deny_unknown ctx allowed j =
  match j with
  | J.Object fields ->
      (match
         List.find_opt (fun (name, _) -> not (List.mem name allowed)) fields
       with
       | Some (name, _) ->
           Error (Printf.sprintf "%s: unknown field `%s`" ctx name)
       | None -> Ok ())
  | _ -> Error (ctx ^ ": expected object")

let opt_or_null f = function None -> J.Null | Some v -> f v

(* Serde derive rejects a duplicated known field instead of
   letting the first spelling win (J.find is first-match);
   duplicated unknown fields stay ignored where upstream has
   no deny_unknown_fields (round 86 negative probes). *)
let no_duplicate_known ctx allowed j =
  match j with
  | J.Object fields -> (
      match
        List.find_opt
          (fun name ->
            List.length (List.filter (fun (k, _) -> k = name) fields) > 1)
          allowed
      with
      | Some name ->
          Error (Printf.sprintf "%s: duplicate field `%s`" ctx name)
      | None -> Ok ())
  | _ -> Error (ctx ^ ": expected object")

let field_occurrences j name =
  match j with
  | J.Object fields ->
      List.filter_map
        (fun (k, v) -> if k = name then Some v else None)
        fields
  | _ -> []

(* ---- config_types.rs: ToolResultLogConfig ----
   #[serde(default)] container: missing max_bytes fills from
   Default (2 * 1024); unknown fields are ignored (no
   deny_unknown_fields upstream). *)
type tool_result_log_config = { max_bytes : int }

let tool_result_log_config_default = { max_bytes = 2 * 1024 }

let tool_result_log_config_to_json c =
  J.obj [ ("max_bytes", J.some (J.int c.max_bytes)) ]

let tool_result_log_config_of_json j =
  match J.find "max_bytes" j with
  | None -> Ok tool_result_log_config_default
  | Some v -> (
      match J.as_int v with
      | Some n when n >= 0 -> Ok { max_bytes = n }
      | _ -> Error "tool_result_log_config.max_bytes: expected usize")

(* ---- config_types.rs: web search config tree ----
   WebSearchUserLocationType: rename_all lowercase, strum
   lowercase, #[default] Approximate (the only variant).
   WebSearchUserLocation.type is #[serde(default)]; the four
   Option fields are required-but-nullable on the wire (no
   default, no skip).  schemars(deny_unknown_fields) does not
   affect serde decode. *)
type web_search_user_location_type = Web_search_location_approximate

let web_search_user_location_type_default = Web_search_location_approximate

let web_search_user_location_type_to_string = function
  | Web_search_location_approximate -> "approximate"

let web_search_user_location_type_of_string = function
  | "approximate" -> Ok Web_search_location_approximate
  | s ->
      Error
        (Printf.sprintf
           "unknown variant `%s`, expected `approximate`" s)

(* Display (strum serialize_all lowercase) *)
let web_search_user_location_type_display =
  web_search_user_location_type_to_string

type web_search_filters = { allowed_domains : string list option }

let web_search_filters_default = { allowed_domains = None }

let web_search_filters_to_json f =
  J.obj
    [
      ( "allowed_domains",
        J.some
          (opt_or_null
             (fun xs -> J.Array (List.map (fun s -> J.String s) xs))
             f.allowed_domains) );
    ]

let web_search_filters_of_json j =
  let* allowed_domains =
    opt_string_list "web_search_filters" j "allowed_domains"
  in
  (* required field: present-or-null, missing is an error *)
  match J.find "allowed_domains" j with
  | None -> missing "web_search_filters" "allowed_domains"
  | Some _ -> Ok { allowed_domains }

type web_search_user_location = {
  location_type : web_search_user_location_type;
  country : string option;
  region : string option;
  city : string option;
  timezone : string option;
}

let web_search_user_location_default =
  {
    location_type = web_search_user_location_type_default;
    country = None;
    region = None;
    city = None;
    timezone = None;
  }

(* impl From<WebSearchLocation> *)
let web_search_user_location_of_location (location : Cfg.web_search_location) =
  {
    location_type = Web_search_location_approximate;
    country = location.Cfg.wsl_country;
    region = location.Cfg.wsl_region;
    city = location.Cfg.wsl_city;
    timezone = location.Cfg.wsl_timezone;
  }

let web_search_user_location_to_json l =
  J.obj
    [
      ( "type",
        J.some
          (J.String (web_search_user_location_type_to_string l.location_type))
      );
      ("country", J.some (opt_or_null (fun s -> J.String s) l.country));
      ("region", J.some (opt_or_null (fun s -> J.String s) l.region));
      ("city", J.some (opt_or_null (fun s -> J.String s) l.city));
      ("timezone", J.some (opt_or_null (fun s -> J.String s) l.timezone));
    ]

let web_search_user_location_of_json j =
  let* location_type =
    match J.find "type" j with
    | None -> Ok web_search_user_location_type_default
    | Some (J.String s) -> web_search_user_location_type_of_string s
    | Some _ -> Error "web_search_user_location.type: expected string"
  in
  let required_opt field =
    match J.find field j with
    | None -> missing "web_search_user_location" field
    | Some _ -> opt_string_strict "web_search_user_location" j field
  in
  let* country = required_opt "country" in
  let* region = required_opt "region" in
  let* city = required_opt "city" in
  let* timezone = required_opt "timezone" in
  Ok { location_type; country; region; city; timezone }

type web_search_config = {
  filters : web_search_filters option;
  user_location : web_search_user_location option;
  search_context_size : Cfg.web_search_context_size option;
}

let web_search_config_default =
  { filters = None; user_location = None; search_context_size = None }

(* impl From<WebSearchToolConfig>: allowed_domains wraps into
   filters with Some(domains) even when the list is empty. *)
let web_search_config_of_tool_config (config : Cfg.web_search_tool_config) =
  {
    filters =
      Option.map
        (fun allowed_domains -> { allowed_domains = Some allowed_domains })
        config.Cfg.wstc_allowed_domains;
    user_location =
      Option.map web_search_user_location_of_location config.Cfg.wstc_location;
    search_context_size = config.Cfg.wstc_context_size;
  }

let web_search_config_to_json c =
  J.obj
    [
      ("filters", J.some (opt_or_null web_search_filters_to_json c.filters));
      ( "user_location",
        J.some (opt_or_null web_search_user_location_to_json c.user_location)
      );
      ( "search_context_size",
        J.some
          (opt_or_null
             (fun s -> J.String (Cfg.web_search_context_size_to_string s))
             c.search_context_size) );
    ]

let web_search_config_of_json j =
  let nested field decode =
    match J.find field j with
    | None -> missing "web_search_config" field
    | Some J.Null -> Ok None
    | Some v -> (
        match decode v with Ok x -> Ok (Some x) | Error e -> Error e)
  in
  let* filters = nested "filters" web_search_filters_of_json in
  let* user_location =
    nested "user_location" web_search_user_location_of_json
  in
  let* search_context_size =
    match J.find "search_context_size" j with
    | None -> missing "web_search_config" "search_context_size"
    | Some J.Null -> Ok None
    | Some (J.String s) -> (
        match Cfg.web_search_context_size_of_string s with
        | Ok v -> Ok (Some v)
        | Error e -> Error e)
    | Some _ -> Error "web_search_config.search_context_size: expected string"
  in
  Ok { filters; user_location; search_context_size }

(* ---- config_types.rs: ShellEnvironmentPolicyFilter ----
   rename_all lowercase.  Includes do not re-add variables
   removed by another exclude pattern (upstream doc); the
   assignment semantics live with the shell-environment policy
   body, this is the wire label. *)
type shell_environment_policy_filter =
  | Shell_env_include
  | Shell_env_exclude

let shell_environment_policy_filter_to_string = function
  | Shell_env_include -> "include"
  | Shell_env_exclude -> "exclude"

let shell_environment_policy_filter_of_string = function
  | "include" -> Ok Shell_env_include
  | "exclude" -> Ok Shell_env_exclude
  | s ->
      Error
        (Printf.sprintf
           "unknown variant `%s`, expected `include` or `exclude`" s)

(* ---- config_types.rs: WindowsSandboxProxySettingsMode ----
   rename_all camelCase, #[default] Reconcile. *)
type windows_sandbox_proxy_settings_mode =
  | Windows_sandbox_proxy_reconcile
  | Windows_sandbox_proxy_preserve

let windows_sandbox_proxy_settings_mode_default =
  Windows_sandbox_proxy_reconcile

let windows_sandbox_proxy_settings_mode_to_string = function
  | Windows_sandbox_proxy_reconcile -> "reconcile"
  | Windows_sandbox_proxy_preserve -> "preserve"

let windows_sandbox_proxy_settings_mode_of_string = function
  | "reconcile" -> Ok Windows_sandbox_proxy_reconcile
  | "preserve" -> Ok Windows_sandbox_proxy_preserve
  | s ->
      Error
        (Printf.sprintf
           "unknown variant `%s`, expected `reconcile` or `preserve`" s)

(* ---- config_types.rs: TrustLevel ----
   rename_all lowercase + strum Display lowercase. *)
type trust_level = Trust_trusted | Trust_untrusted

let trust_level_to_string = function
  | Trust_trusted -> "trusted"
  | Trust_untrusted -> "untrusted"

let trust_level_display = trust_level_to_string

let trust_level_of_string = function
  | "trusted" -> Ok Trust_trusted
  | "untrusted" -> Ok Trust_untrusted
  | s ->
      Error
        (Printf.sprintf
           "unknown variant `%s`, expected `trusted` or `untrusted`" s)

(* ---- config_types.rs: AltScreenMode ----
   rename_all lowercase + strum Display lowercase,
   #[default] Auto. *)
type alt_screen_mode =
  | Alt_screen_auto
  | Alt_screen_always
  | Alt_screen_never

let alt_screen_mode_default = Alt_screen_auto

let alt_screen_mode_to_string = function
  | Alt_screen_auto -> "auto"
  | Alt_screen_always -> "always"
  | Alt_screen_never -> "never"

let alt_screen_mode_display = alt_screen_mode_to_string

let alt_screen_mode_of_string = function
  | "auto" -> Ok Alt_screen_auto
  | "always" -> Ok Alt_screen_always
  | "never" -> Ok Alt_screen_never
  | s ->
      Error
        (Printf.sprintf
           "unknown variant `%s`, expected one of `auto`, `always`, `never`"
           s)

(* ---- mcp.rs ---- *)
let enterprise_managed_authorization_extension_id =
  "io.modelcontextprotocol/enterprise-managed-authorization"

(* ---- mcp_approval_meta.rs ----
   Privileged-approval discriminator keys.  Changing
   APPROVAL_KIND_KEY or adding another privileged discriminator
   requires updating the MCP elicitation router's
   form-forwarding safeguards (upstream doc). *)
let approval_kind_key = "codex_approval_kind"
let approval_kind_mcp_tool_call = "mcp_tool_call"
let conversation_grant_key = "codex_conversation_grant"
let approval_kind_browser_auth = "browser_auth"
let approval_kind_tool_suggestion = "tool_suggestion"
let requires_user_input_key = "codex_requires_user_input"
let request_type_key = "codex_request_type"
let request_type_approval_request = "approval_request"
let strict_auto_review_key = "codex_strict_auto_review"
let sensitive_action_key = "codex_sensitive_action"
let approvals_reviewer_key = "approvals_reviewer"
let persist_key = "persist"
let persist_session = "session"
let persist_always = "always"
let cancellation_reason_key = "codex_approval_cancellation_reason"
let source_key = "source"
let source_connector = "connector"
let connector_id_key = "connector_id"
let connector_name_key = "connector_name"
let connector_description_key = "connector_description"
let tool_name_key = "tool_name"
let tool_annotations_key = "tool_annotations"
let tool_title_key = "tool_title"
let tool_description_key = "tool_description"
let tool_params_key = "tool_params"
let tool_params_display_key = "tool_params_display"

(* McpApprovalCancellationReason: rename_all snake_case. *)
type mcp_approval_cancellation_reason =
  | Cancellation_user
  | Cancellation_interrupted
  | Cancellation_non_interactive

let mcp_approval_cancellation_reason_to_string = function
  | Cancellation_user -> "user"
  | Cancellation_interrupted -> "interrupted"
  | Cancellation_non_interactive -> "non_interactive"

let mcp_approval_cancellation_reason_of_string = function
  | "user" -> Ok Cancellation_user
  | "interrupted" -> Ok Cancellation_interrupted
  | "non_interactive" -> Ok Cancellation_non_interactive
  | s ->
      Error
        (Printf.sprintf
           "unknown variant `%s`, expected one of `user`, `interrupted`, \
            `non_interactive`"
           s)

(* ---- mcp_policy.rs ----
   McpServerIdentity: untagged {command} | {url}; untagged
   decode tries variants in declaration order, so an object
   carrying both keys decodes as Command (extra keys ignored:
   no deny_unknown_fields on the identity variants).
   McpServerValueMatcher: tag = "match", rename_all snake_case,
   deny_unknown_fields.
   McpServerCommandMatcher / raw identity wrappers:
   deny_unknown_fields.
   McpServerRequirement: manual Deserialize over
   {identity: RawMcpServerIdentity} where the raw identity is
   untagged Exact | Command{command: matcher} |
   Url{url: matcher}; note the exact form wins over the matcher
   forms when both could parse (e.g. {"command": "x"} is Exact,
   {"command": {...matcher...}} falls through to Command). *)
type mcp_server_identity =
  | Mcp_identity_command of { command : string }
  | Mcp_identity_url of { url : string }

let mcp_server_identity_to_json = function
  | Mcp_identity_command { command } ->
      J.obj [ ("command", J.some (J.String command)) ]
  | Mcp_identity_url { url } -> J.obj [ ("url", J.some (J.String url)) ]

(* Untagged variant trial (round 86): a variant succeeds
   only when its own field occurs exactly once as a string;
   a duplicated or wrong-typed own field fails that variant
   and the next is tried, while foreign keys (duplicated or
   not) are ignored by the succeeding variant. *)
let mcp_server_identity_of_json j =
  match field_occurrences j "command" with
  | [ J.String command ] -> Ok (Mcp_identity_command { command })
  | _ -> (
      match field_occurrences j "url" with
      | [ J.String url ] -> Ok (Mcp_identity_url { url })
      | _ ->
          Error
            "mcp_server_identity: data did not match any variant of \
             untagged enum McpServerIdentity")

type mcp_server_value_matcher =
  | Mcp_matcher_exact of { value : string }
  | Mcp_matcher_prefix of { value : string }
  | Mcp_matcher_regex of { expression : string }

let mcp_server_value_matcher_to_json = function
  | Mcp_matcher_exact { value } ->
      J.obj
        [ ("match", J.some (J.String "exact")); ("value", J.some (J.String value)) ]
  | Mcp_matcher_prefix { value } ->
      J.obj
        [
          ("match", J.some (J.String "prefix"));
          ("value", J.some (J.String value));
        ]
  | Mcp_matcher_regex { expression } ->
      J.obj
        [
          ("match", J.some (J.String "regex"));
          ("expression", J.some (J.String expression));
        ]

let mcp_server_value_matcher_of_json j =
  let* () =
    no_duplicate_known "mcp_server_value_matcher"
      [ "match"; "value"; "expression" ] j
  in
  let* tag = req_string "mcp_server_value_matcher" j "match" in
  match tag with
  | "exact" ->
      let* () = deny_unknown "mcp_server_value_matcher" [ "match"; "value" ] j in
      let* value = req_string "mcp_server_value_matcher" j "value" in
      Ok (Mcp_matcher_exact { value })
  | "prefix" ->
      let* () = deny_unknown "mcp_server_value_matcher" [ "match"; "value" ] j in
      let* value = req_string "mcp_server_value_matcher" j "value" in
      Ok (Mcp_matcher_prefix { value })
  | "regex" ->
      let* () =
        deny_unknown "mcp_server_value_matcher" [ "match"; "expression" ] j
      in
      let* expression = req_string "mcp_server_value_matcher" j "expression" in
      Ok (Mcp_matcher_regex { expression })
  | other ->
      Error
        (Printf.sprintf
           "unknown variant `%s`, expected one of `exact`, `prefix`, `regex`"
           other)

type mcp_server_command_matcher = {
  executable : string;
  args : mcp_server_value_matcher list;
}

let mcp_server_command_matcher_to_json m =
  J.obj
    [
      ("executable", J.some (J.String m.executable));
      ( "args",
        J.some (J.Array (List.map mcp_server_value_matcher_to_json m.args)) );
    ]

let mcp_server_command_matcher_of_json j =
  let* () =
    no_duplicate_known "mcp_server_command_matcher" [ "executable"; "args" ] j
  in
  let* () =
    deny_unknown "mcp_server_command_matcher" [ "executable"; "args" ] j
  in
  let* executable = req_string "mcp_server_command_matcher" j "executable" in
  match J.find "args" j with
  | Some (J.Array xs) ->
      let rec go acc = function
        | [] -> Ok { executable; args = List.rev acc }
        | x :: rest -> (
            match mcp_server_value_matcher_of_json x with
            | Ok m -> go (m :: acc) rest
            | Error e -> Error e)
      in
      go [] xs
  | Some _ -> Error "mcp_server_command_matcher.args: expected array"
  | None -> missing "mcp_server_command_matcher" "args"

type mcp_server_requirement =
  | Mcp_requirement_identity of { identity : mcp_server_identity }
  | Mcp_requirement_command of mcp_server_command_matcher
  | Mcp_requirement_url of mcp_server_value_matcher

(* Serialize is not derived upstream (Deserialize only); the
   encoder below is the inverse of the manual Deserialize:
   every variant renders under the "identity" key. *)
let mcp_server_requirement_to_json = function
  | Mcp_requirement_identity { identity } ->
      J.obj [ ("identity", J.some (mcp_server_identity_to_json identity)) ]
  | Mcp_requirement_command matcher ->
      J.obj
        [
          ( "identity",
            J.some
              (J.obj
                 [
                   ( "command",
                     J.some (mcp_server_command_matcher_to_json matcher) );
                 ]) );
        ]
  | Mcp_requirement_url matcher ->
      J.obj
        [
          ( "identity",
            J.some
              (J.obj
                 [ ("url", J.some (mcp_server_value_matcher_to_json matcher)) ])
          );
        ]

let mcp_server_requirement_of_json j =
  let* () = no_duplicate_known "mcp_server_requirement" [ "identity" ] j in
  match J.find "identity" j with
  | None -> missing "mcp_server_requirement" "identity"
  | Some identity -> (
      (* untagged RawMcpServerIdentity: Exact, then Command, then Url.
         The matcher wrappers are deny_unknown_fields structs, so
         each succeeds only as the sole field occurring once
         (round 86: a duplicated matcher key is rejected, never
         first-wins). *)
      match mcp_server_identity_of_json identity with
      | Ok exact -> Ok (Mcp_requirement_identity { identity = exact })
      | Error _ -> (
          let sole_field ctx name =
            match identity with
            | J.Object [ (key, value) ] when key = name -> Ok value
            | J.Object _ -> Error (ctx ^ ": unknown or duplicate field")
            | _ -> Error (ctx ^ ": expected object")
          in
          let command_form =
            let* matcher =
              sole_field "raw_mcp_server_command_identity" "command"
            in
            mcp_server_command_matcher_of_json matcher
          in
          match command_form with
          | Ok matcher -> Ok (Mcp_requirement_command matcher)
          | Error _ -> (
              let url_form =
                let* matcher =
                  sole_field "raw_mcp_server_url_identity" "url"
                in
                mcp_server_value_matcher_of_json matcher
              in
              match url_form with
              | Ok matcher -> Ok (Mcp_requirement_url matcher)
              | Error e -> Error e)))

(* BTreeMap<String, _>: keys sorted, duplicates last-wins. *)
let sorted_map pairs =
  let tbl = Hashtbl.create 16 in
  List.iter (fun (k, v) -> Hashtbl.replace tbl k v) pairs;
  Hashtbl.fold (fun k v acc -> (k, v) :: acc) tbl []
  |> List.sort (fun (a, _) (b, _) -> String.compare a b)

let map_of_json ctx decode j =
  match j with
  | J.Object fields ->
      let rec go acc = function
        | [] -> Ok (sorted_map (List.rev acc))
        | (name, value) :: rest -> (
            match decode value with
            | Ok v -> go ((name, v) :: acc) rest
            | Error e -> Error (ctx ^ "." ^ name ^ ": " ^ e))
      in
      go [] fields
  | _ -> Error (ctx ^ ": expected object")

type plugin_mcp_requirements = {
  mcp_servers : (string * mcp_server_requirement) list option;
}

let plugin_mcp_requirements_default = { mcp_servers = None }

(* impl PluginMcpRequirements::is_empty *)
let plugin_mcp_requirements_is_empty p =
  match p.mcp_servers with None -> true | Some servers -> servers = []

let plugin_mcp_requirements_to_json p =
  J.obj
    [
      ( "mcp_servers",
        J.some
          (opt_or_null
             (fun servers ->
               J.Object
                 (List.map
                    (fun (name, req) ->
                      (name, mcp_server_requirement_to_json req))
                    servers))
             p.mcp_servers) );
    ]

let plugin_mcp_requirements_of_json j =
  let* () =
    no_duplicate_known "plugin_mcp_requirements" [ "mcp_servers" ] j
  in
  match J.find "mcp_servers" j with
  | None -> missing "plugin_mcp_requirements" "mcp_servers"
  | Some J.Null -> Ok { mcp_servers = None }
  | Some v -> (
      match
        map_of_json "plugin_mcp_requirements.mcp_servers"
          mcp_server_requirement_of_json v
      with
      | Ok servers -> Ok { mcp_servers = Some servers }
      | Error e -> Error e)

(* EnvironmentMcpPolicy: no serde derive upstream (in-process
   owner-supplied policy); the JSON form is the field shape. *)
type environment_mcp_policy = {
  servers : (string * mcp_server_requirement) list option;
  plugins : (string * plugin_mcp_requirements) list option;
}

let environment_mcp_policy_default = { servers = None; plugins = None }

let environment_mcp_policy_to_json p =
  let map_json encode = function
    | None -> J.Null
    | Some pairs ->
        J.Object (List.map (fun (name, v) -> (name, encode v)) pairs)
  in
  J.obj
    [
      ( "servers",
        J.some (map_json mcp_server_requirement_to_json p.servers) );
      ("plugins", J.some (map_json plugin_mcp_requirements_to_json p.plugins));
    ]

let environment_mcp_policy_of_json j =
  (* Strict form (round 86): a non-object policy never
     fabricates the empty default, and duplicated
     servers/plugins fields are rejected, never first-wins. *)
  let* () =
    no_duplicate_known "environment_mcp_policy" [ "servers"; "plugins" ] j
  in
  let field name decode =
    match J.find name j with
    | None | Some J.Null -> Ok None
    | Some v -> (
        match map_of_json ("environment_mcp_policy." ^ name) decode v with
        | Ok pairs -> Ok (Some pairs)
        | Error e -> Error e)
  in
  let* servers = field "servers" mcp_server_requirement_of_json in
  let* plugins = field "plugins" plugin_mcp_requirements_of_json in
  Ok { servers; plugins }

(* ---- executable pins ---- *)

let is_error = function Error _ -> true | Ok _ -> false

let checks =
  [
    ( "tool_result_log_config_default_and_serde_default",
      tool_result_log_config_default.max_bytes = 2048
      && tool_result_log_config_of_json (J.Object [])
         = Ok tool_result_log_config_default
      && tool_result_log_config_of_json
           (J.Object [ ("max_bytes", J.int 10); ("unknown", J.Bool true) ])
         = Ok { max_bytes = 10 }
      && is_error
           (tool_result_log_config_of_json
              (J.Object [ ("max_bytes", J.int (-1)) ])) );
    ( "web_search_config_from_tool_config",
      let config =
        web_search_config_of_tool_config
          {
            Cfg.wstc_context_size = Some Cfg.Web_search_context_high;
            wstc_allowed_domains = Some [];
            wstc_location =
              Some
                {
                  Cfg.wsl_country = Some "US";
                  wsl_region = None;
                  wsl_city = Some "SF";
                  wsl_timezone = None;
                };
          }
      in
      config.filters = Some { allowed_domains = Some [] }
      && config.search_context_size = Some Cfg.Web_search_context_high
      && (match config.user_location with
          | Some l ->
              l.location_type = Web_search_location_approximate
              && l.country = Some "US" && l.city = Some "SF"
          | None -> false)
      && web_search_config_of_tool_config Cfg.web_search_tool_config_default
         = web_search_config_default );
    ( "web_search_wire_required_nullable_and_type_default",
      (* Option fields render null and are required on decode;
         location type defaults when absent. *)
      let json = web_search_config_to_json web_search_config_default in
      J.find "filters" json = Some J.Null
      && is_error (web_search_config_of_json (J.Object []))
      && (match
            web_search_user_location_of_json
              (J.Object
                 [
                   ("country", J.Null);
                   ("region", J.Null);
                   ("city", J.Null);
                   ("timezone", J.Null);
                 ])
          with
          | Ok l -> l = web_search_user_location_default
          | Error _ -> false)
      && is_error
           (web_search_user_location_of_json
              (J.Object [ ("country", J.Null) ]))
      && web_search_config_of_json json = Ok web_search_config_default );
    ( "config_enum_labels_and_defaults",
      shell_environment_policy_filter_to_string Shell_env_include = "include"
      && shell_environment_policy_filter_of_string "exclude"
         = Ok Shell_env_exclude
      && windows_sandbox_proxy_settings_mode_default
         = Windows_sandbox_proxy_reconcile
      && windows_sandbox_proxy_settings_mode_of_string "preserve"
         = Ok Windows_sandbox_proxy_preserve
      && trust_level_display Trust_untrusted = "untrusted"
      && trust_level_of_string "trusted" = Ok Trust_trusted
      && alt_screen_mode_default = Alt_screen_auto
      && alt_screen_mode_display Alt_screen_never = "never"
      && is_error (alt_screen_mode_of_string "Auto")
      && is_error (trust_level_of_string "Trusted") );
    ( "mcp_approval_meta_keys",
      approval_kind_key = "codex_approval_kind"
      && approval_kind_browser_auth = "browser_auth"
      && approval_kind_tool_suggestion = "tool_suggestion"
      && requires_user_input_key = "codex_requires_user_input"
      && request_type_approval_request = "approval_request"
      && strict_auto_review_key = "codex_strict_auto_review"
      && sensitive_action_key = "codex_sensitive_action"
      && approvals_reviewer_key = "approvals_reviewer"
      && cancellation_reason_key = "codex_approval_cancellation_reason"
      && connector_id_key = "connector_id"
      && tool_params_display_key = "tool_params_display"
      && enterprise_managed_authorization_extension_id
         = "io.modelcontextprotocol/enterprise-managed-authorization"
      && mcp_approval_cancellation_reason_to_string
           Cancellation_non_interactive
         = "non_interactive"
      && mcp_approval_cancellation_reason_of_string "interrupted"
         = Ok Cancellation_interrupted );
    ( "mcp_server_identity_untagged_order",
      (* both keys present: Command wins (declaration order) *)
      mcp_server_identity_of_json
        (J.Object [ ("url", J.String "u"); ("command", J.String "c") ])
      = Ok (Mcp_identity_command { command = "c" })
      && mcp_server_identity_of_json (J.Object [ ("url", J.String "u") ])
         = Ok (Mcp_identity_url { url = "u" })
      && is_error (mcp_server_identity_of_json (J.Object [])) );
    ( "mcp_server_value_matcher_tagged_deny_unknown",
      mcp_server_value_matcher_of_json
        (J.of_string "{\"match\":\"prefix\",\"value\":\"git\"}")
      = Ok (Mcp_matcher_prefix { value = "git" })
      && is_error
           (mcp_server_value_matcher_of_json
              (J.of_string "{\"match\":\"exact\",\"value\":\"x\",\"extra\":1}"))
      && is_error
           (mcp_server_value_matcher_of_json
              (J.of_string "{\"match\":\"regex\",\"value\":\"x\"}"))
      && mcp_server_value_matcher_to_json
           (Mcp_matcher_regex { expression = "^a" })
         = J.of_string "{\"match\":\"regex\",\"expression\":\"^a\"}" );
    ( "mcp_server_requirement_manual_deserialize_forms",
      (* exact string command, matcher command, matcher url *)
      mcp_server_requirement_of_json
        (J.of_string "{\"identity\":{\"command\":\"git\"}}")
      = Ok
          (Mcp_requirement_identity
             { identity = Mcp_identity_command { command = "git" } })
      && mcp_server_requirement_of_json
           (J.of_string
              "{\"identity\":{\"command\":{\"executable\":\"git\",\"args\":[{\"match\":\"exact\",\"value\":\"status\"}]}}}")
         = Ok
             (Mcp_requirement_command
                {
                  executable = "git";
                  args = [ Mcp_matcher_exact { value = "status" } ];
                })
      && mcp_server_requirement_of_json
           (J.of_string
              "{\"identity\":{\"url\":{\"match\":\"prefix\",\"value\":\"https://\"}}}")
         = Ok (Mcp_requirement_url (Mcp_matcher_prefix { value = "https://" }))
      && is_error (mcp_server_requirement_of_json (J.Object []))
      && is_error
           (mcp_server_requirement_of_json
              (J.of_string "{\"identity\":{\"command\":{\"executable\":\"git\"}}}")) );
    ( "plugin_and_environment_mcp_policy_btree_and_is_empty",
      plugin_mcp_requirements_is_empty plugin_mcp_requirements_default
      && plugin_mcp_requirements_is_empty { mcp_servers = Some [] }
      && not
           (plugin_mcp_requirements_is_empty
              {
                mcp_servers =
                  Some
                    [
                      ( "a",
                        Mcp_requirement_identity
                          { identity = Mcp_identity_url { url = "u" } } );
                    ];
              })
      &&
      let policy =
        match
          environment_mcp_policy_of_json
            (J.of_string
               "{\"servers\":{\"b\":{\"identity\":{\"url\":\"u2\"}},\"a\":{\"identity\":{\"command\":\"c1\"}}},\"plugins\":null}")
        with
        | Ok p -> p
        | Error _ -> environment_mcp_policy_default
      in
      (match policy.servers with
       | Some [ ("a", _); ("b", _) ] -> true
       | _ -> false)
      && environment_mcp_policy_of_json
           (environment_mcp_policy_to_json policy)
         = Ok policy );
  ]

let check_count = List.length checks
