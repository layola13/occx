(* Enterprise-managed MCP auth authority (config/src/mcp_ema.rs,
   baseline 52baeae), completeness round 6.

   Only host/user/managed configuration selects the IdP: the profile
   is taken whole from one trusted layer (managed sources first,
   then any non-project source, highest priority first), project
   layers cannot add/replace/downgrade an enterprise registration,
   and enabling XAA requires a non-project selection.  Credential
   names bind account scope + issuer + client through the upstream
   length-prefixed SHA-256 framing. *)

module T = Codex_toml
module LS = Codex_config_layer_source
module Mcp = Codex_config_mcp
module Merge = Codex_config_merge
module State = Codex_config_layer_stack_state

let ( let* ) = Result.bind
let entries_of = function T.Table entries -> entries | _ -> []

type idp_config = {
  issuer : string;
  client_id : string;
  client_secret : string option;
  token_endpoint_auth_method : Mcp.mcp_ema_token_endpoint_auth_method option;
}

type enterprise_managed_auth_config = { idp : idp_config }

type registration = {
  idp : idp_config;
  server_url : string;
  resource : string option;
  client_id : string option;
  client_secret : string option;
  token_endpoint_auth_method : Mcp.mcp_ema_token_endpoint_auth_method option;
  authorization_server_issuer : string option;
  scopes : string list;
}

let token_method_of_string = function
  | "client_secret_basic" -> Some Mcp.Client_secret_basic
  | "client_secret_post" -> Some Mcp.Client_secret_post
  | _ -> None

let token_method_to_string = function
  | Mcp.Client_secret_basic -> "client_secret_basic"
  | Mcp.Client_secret_post -> "client_secret_post"
  | Mcp.Private_key_jwt -> "private_key_jwt"
  | Mcp.None_auth_method -> "none"

(* McpServerIdpOAuthConfig / McpEnterpriseManagedAuthConfig serde:
   deny_unknown_fields on both tables, issuer+client_id required,
   secret/method optional, method is the two-variant EMA enum. *)
let decode_idp raw =
  let fields = [ "issuer"; "client_id"; "client_secret";
                 "token_endpoint_auth_method" ] in
  match
    List.find_opt (fun (k, _) -> not (List.mem k fields)) (entries_of raw)
  with
  | Some (k, _) -> Error (Printf.sprintf "unknown field `%s`" k)
  | None -> (
      let string_field key =
        match T.get key raw with
        | Some (T.String s) -> Ok (Some s)
        | Some v ->
            Error
              (Printf.sprintf "invalid type: %s, expected a string for key `%s`"
                 (T.unexpected v) key)
        | None -> Ok None
      in
      let* issuer = string_field "issuer" in
      let* client_id = string_field "client_id" in
      let* client_secret = string_field "client_secret" in
      let* token_endpoint_auth_method =
        match T.get "token_endpoint_auth_method" raw with
        | None -> Ok None
        | Some (T.String s) -> (
            match token_method_of_string s with
            | Some m -> Ok (Some m)
            | None ->
                Error
                  (Printf.sprintf
                     "unknown variant `%s`, expected \
                      `client_secret_basic` or `client_secret_post`"
                     s))
        | Some (T.Datetime (s, _)) ->
            Error
              (Printf.sprintf
                 "unknown variant `%s`, expected `client_secret_basic` or \
                  `client_secret_post`"
                 s)
        | Some v ->
            Error
              (Printf.sprintf
                 "invalid type: %s, expected enum McpEmaTokenEndpointAuthMethod"
                 (T.unexpected v))
      in
      match (issuer, client_id) with
      | Some issuer, Some client_id ->
          Ok { issuer; client_id; client_secret; token_endpoint_auth_method }
      | None, _ -> Error "missing field `issuer`"
      | _, None -> Error "missing field `client_id`")

let decode_enterprise_managed_auth raw =
  match
    List.find_opt (fun (k, _) -> k <> "idp") (entries_of raw)
  with
  | Some (k, _) -> Error (Printf.sprintf "unknown field `%s`" k)
  | None -> (
      match T.get "idp" raw with
      | Some (T.Table _ as idp) ->
          Result.map (fun idp -> { idp }) (decode_idp idp)
      | Some v ->
          Error
            (Printf.sprintf
               "invalid type: %s, expected struct McpServerIdpOAuthConfig"
               (T.unexpected v))
      | None -> Error "missing field `idp`")

let is_project = function LS.Project _ -> true | _ -> false

let is_managed = function
  | LS.Mdm _ | LS.System _ | LS.Enterprise_managed _
  | LS.Legacy_managed_config_toml_from_file _
  | LS.Legacy_managed_config_toml_from_mdm ->
      true
  | _ -> false

(* from_config_layers: [layers_high_to_low] carries (source, config).
   An empty stack yields the fallback; otherwise the first managed
   section wins, else the first non-project section; a project-only
   section selects nothing (not even the fallback). *)
let from_config_layers ~layers_high_to_low ~fallback =
  if layers_high_to_low = [] then Ok fallback
  else
    let sections =
      List.filter_map
        (fun (source, config) ->
          Option.map
            (fun section -> (source, section))
            (T.get "mcp_enterprise_managed_auth" config))
        layers_high_to_low
    in
    let selected =
      match List.find_opt (fun (source, _) -> is_managed source) sections with
      | Some _ as hit -> hit
      | None -> List.find_opt (fun (source, _) -> not (is_project source)) sections
    in
    match selected with
    | None -> Ok None
    | Some (_, section) -> (
        match decode_enterprise_managed_auth section with
        | Ok profile -> Ok (Some profile)
        | Error e ->
            Error
              (Printf.sprintf
                 "enterprise IdP must be complete in one trusted config \
                  layer: %s"
                 e))

(* McpEmaAuthScope::new + credential_name: both scope parts must be
   non-blank after trim (values themselves are not trimmed); digest
   input is the v1 domain separator then u64-BE length + bytes per
   part; output is URL_SAFE_NO_PAD base64 of the digest. *)
let base64_url_no_pad input =
  let alphabet =
    "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_"
  in
  let n = String.length input in
  let buf = Buffer.create ((n * 4 / 3) + 4) in
  let rec go i =
    if i < n then begin
      let remaining = n - i in
      let b0 = Char.code input.[i] in
      let b1 = if remaining > 1 then Char.code input.[i + 1] else 0 in
      let b2 = if remaining > 2 then Char.code input.[i + 2] else 0 in
      Buffer.add_char buf alphabet.[b0 lsr 2];
      Buffer.add_char buf alphabet.[((b0 land 3) lsl 4) lor (b1 lsr 4)];
      if remaining > 1 then
        Buffer.add_char buf alphabet.[((b1 land 15) lsl 2) lor (b2 lsr 6)];
      if remaining > 2 then Buffer.add_char buf alphabet.[b2 land 63];
      go (i + 3)
    end
  in
  go 0;
  Buffer.contents buf

let credential_name ~user_id ~workspace_id (idp : idp_config) =
  if String.trim user_id = "" || String.trim workspace_id = "" then None
  else
    let buf = Buffer.create 128 in
    Buffer.add_string buf "codex-ema-idp-credential-v1\000";
    List.iter
      (fun part ->
        let len = String.length part in
        for shift = 56 downto 0 do
          if shift mod 8 = 0 then
            Buffer.add_char buf (Char.chr ((len lsr shift) land 0xff))
        done;
        Buffer.add_string buf part)
      [ user_id; workspace_id; idp.issuer; idp.client_id ];
    Some
      ("ema-idp:"
      ^ base64_url_no_pad (State.sha256_bytes (Buffer.contents buf)))

(* validate_ema_auth_transport over the decoded server config. *)
let validate_ema_auth_transport (server : Mcp.mcp_server_config) =
  if server.environment_id <> Mcp.default_mcp_server_environment_id then
    Error "ema_auth requires a host-owned MCP connection"
  else
    let secret =
      Option.bind server.oauth (fun oauth -> oauth.Mcp.client_secret)
    in
    match secret with
    | Some secret when String.trim secret = "" ->
        Error "ema_auth oauth.client_secret must not be empty"
    | Some _ when
        (match server.oauth with
        | Some oauth -> (
            match oauth.Mcp.authorization_server_issuer with
            | Some issuer -> String.trim issuer = ""
            | None -> true)
        | None -> true) ->
        Error "confidential ema_auth requires oauth.authorization_server_issuer"
    | _ -> (
        match server.transport with
        | Mcp.Stdio _ -> Error "ema_auth requires streamable HTTP"
        | Mcp.Streamable_http
            { bearer_token_env_var; http_headers; env_http_headers;
              http_headers_helper; _ } ->
            if
              bearer_token_env_var <> None
              || (match http_headers with Some (_ :: _) -> true | _ -> false)
              || (match env_http_headers with
                  | Some (_ :: _) -> true
                  | _ -> false)
              || http_headers_helper <> None
            then
              Error "ema_auth cannot be combined with alternate HTTP credentials"
            else Ok ())

(* resolve_ema_registration: clears any prior registration first,
   requires ema_auth + a valid transport, then binds the trusted
   IdP to the server's own url/resource/oauth/scopes. *)
let resolve_ema_registration (server : Mcp.mcp_server_config) idp =
  if server.auth <> Mcp.Auth_ema then
    Error "enterprise registration requires ema_auth"
  else
    let* () = validate_ema_auth_transport server in
    match server.transport with
    | Mcp.Streamable_http { url; _ } ->
        let oauth = server.oauth in
        Ok
          {
            idp;
            server_url = url;
            resource = server.oauth_resource;
            client_id =
              Option.bind oauth (fun o -> o.Mcp.client_id);
            client_secret =
              Option.bind oauth (fun o -> o.Mcp.client_secret);
            token_endpoint_auth_method =
              Option.bind oauth (fun o -> o.Mcp.token_endpoint_auth_method);
            authorization_server_issuer =
              Option.bind oauth (fun o -> o.Mcp.authorization_server_issuer);
            scopes = Option.value server.scopes ~default:[];
          }
    | Mcp.Stdio _ -> Error "ema_auth requires streamable HTTP"

let oauth_idp_of_registration registration = registration.idp

(* Effective servers from a low-to-high layer stack: merge all
   layers, decode each mcp_servers entry (undecodable entries are
   skipped here; decode errors surface at config load upstream). *)
let effective_servers layers_low_to_high =
  let merged =
    List.fold_left
      (fun acc (_, config) -> Merge.merge_toml_values acc config)
      (T.Table []) layers_low_to_high
  in
  match T.get "mcp_servers" merged with
  | Some servers ->
      List.filter_map
        (fun (name, raw) ->
          match Mcp.decode_mcp_server name raw with
          | Ok server -> Some (name, server)
          | Error _ -> None)
        (entries_of servers)
  | None -> []

let authorization_matches (effective : Mcp.mcp_server_config)
    (candidate : Mcp.mcp_server_config) =
  candidate.auth = Mcp.Auth_ema
  && candidate.auth = effective.auth
  && candidate.transport = effective.transport
  && candidate.scopes = effective.scopes
  && candidate.oauth = effective.oauth
  && candidate.oauth_resource = effective.oauth_resource

(* validate_ema_auth_sources: [layers_low_to_high] is the full
   stack, [servers] the effective decoded servers. *)
let validate_ema_auth_sources ~layers_low_to_high ~servers =
  if layers_low_to_high = [] then Ok ()
  else
    let non_project =
      List.fold_left
        (fun acc (source, config) ->
          if is_project source then acc
          else Merge.merge_toml_values acc config)
        (T.Table []) layers_low_to_high
    in
    let server_in config name =
      Option.bind (T.get "mcp_servers" config) (T.get name)
    in
    let rec go = function
      | [] -> Ok ()
      | (name, (effective : Mcp.mcp_server_config)) :: rest ->
          let non_project_server = server_in non_project name in
          let inherited_ema =
            match
              Option.bind non_project_server (T.get "auth")
            with
            | Some (T.String "ema_auth") -> true
            | _ -> false
          in
          if effective.auth <> Mcp.Auth_ema && not inherited_ema then go rest
          else if
            effective.enabled
            && (match
                  Option.bind non_project_server (T.get "enabled")
                with
               | Some (T.Boolean false) -> true
               | _ -> false)
          then
            Error
              (Printf.sprintf
                 "project configuration cannot re-enable enterprise MCP \
                  server `%s`"
                 name)
          else
            let matches config =
              match server_in config name with
              | Some raw -> (
                  match Mcp.decode_mcp_server name raw with
                  | Ok candidate -> authorization_matches effective candidate
                  | Error _ -> false)
              | None -> false
            in
            if
              matches non_project
              && List.exists
                   (fun (source, config) ->
                     (not (is_project source)) && matches config)
                   layers_low_to_high
            then go rest
            else
              Error
                (Printf.sprintf
                   "enterprise MCP server `%s` must define its transport, \
                    authorization, scopes, and resource in one non-project \
                    config layer"
                   name)
    in
    go servers

(* validate_xaa_opt_in_source: a managed feature requirement wins
   over configured layers; otherwise the highest non-project layer
   that sets features.use_xaa as a bool decides. *)
let validate_xaa_opt_in_source ~layers_high_to_low ~required ~xaa_enabled =
  if (not xaa_enabled) || layers_high_to_low = [] then Ok ()
  else
    let configured =
      List.find_map
        (fun (source, config) ->
          if is_project source then None
          else
            match T.get_path [ "features"; "use_xaa" ] config with
            | Some (T.Boolean b) -> Some b
            | _ -> None)
        layers_high_to_low
    in
    let selected =
      match required with Some _ as r -> r | None -> configured
    in
    if selected = Some true then Ok ()
    else
      Error
        "`[features].use_xaa = true` must be selected in a non-project \
         config layer"

(* resolve: source validation, XAA validation, profile selection,
   then confidential-client shape checks, in upstream order. *)
let resolve ~layers_low_to_high ~fallback ~servers ~xaa_enabled
    ~xaa_required =
  let layers_high_to_low = List.rev layers_low_to_high in
  let* () = validate_ema_auth_sources ~layers_low_to_high ~servers in
  let* () =
    validate_xaa_opt_in_source ~layers_high_to_low ~required:xaa_required
      ~xaa_enabled
  in
  let* profile = from_config_layers ~layers_high_to_low ~fallback in
  match profile with
  | None -> Ok None
  | Some profile -> (
      match profile.idp.client_secret with
      | Some secret when String.trim secret = "" ->
          Error "enterprise IdP client_secret must not be empty"
      | None when profile.idp.token_endpoint_auth_method <> None ->
          Error "enterprise IdP token_endpoint_auth_method requires client_secret"
      | _ -> Ok (Some profile))
