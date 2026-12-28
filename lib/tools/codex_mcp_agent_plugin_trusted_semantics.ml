(* Completeness deepening round 3 (2026-12-24, tools line):
   semantic 1:1 bodies for 4 registry-only codex-mcp
   occurrences: agent_plugin_config parse_agent_plugin_mcp_config
   and trusted_access add_trusted_access_context /
   from_runtime / add_context (upstream codex 52baeae).
   Filesystem canonicalization and the verified-access HTTP
   fetch are host parameters; validation order, error wording
   and metadata shaping are upstream-verbatim. *)

module Json = Codex_json
module Base = Codex_mcp_binding_catalog_auth_semantics

let starts_with = Base.starts_with
let strip_prefix = Base.strip_prefix
let contains_sub = Base.contains_sub
let eq_ignore_case = Base.eq_ignore_case

(* ============ agent_plugin_config.rs ============ *)

module Agent_plugin_config = struct
  let schema_uri = "https://agent-plugins.org/schemas/1.0.0/mcp.schema.json"
  let plugin_root_variable = "PLUGIN_ROOT"
  let plugin_data_variable = "PLUGIN_DATA"

  let client_owned_http_headers =
    [ "accept"; "authorization"; "connection"; "content-encoding";
      "content-length"; "content-type"; "host"; "last-event-id";
      "mcp-protocol-version"; "mcp-session-id"; "proxy-authorization";
      "te"; "trailer"; "transfer-encoding"; "upgrade"; "user-agent" ]

  type outcome = {
    servers : (string * Json.t) list;
    errors : (string * string) list;
  }

  let is_portable_path_suffix value =
    value <> "" && not (contains_sub value "\\")

  let is_portable_relative_path value =
    match strip_prefix value "./" with
    | Some suffix -> is_portable_path_suffix suffix
    | None -> false

  let reject_explicit_null fields field =
    match List.assoc_opt field fields with
    | Some Json.Null ->
        Error
          (Printf.sprintf
             "Agent Plugins MCP `%s` must use its declared type when present"
             field)
    | _ -> Ok ()

  let string_map fields key =
    match List.assoc_opt key fields with
    | None -> Ok []
    | Some (Json.Object entries) ->
        let rec go = function
          | [] -> Ok []
          | (name, Json.String value) :: rest -> (
              match go rest with
              | Ok tail -> Ok ((name, value) :: tail)
              | Error _ as error -> error)
          | _ -> Error "invalid type: expected a string"
        in
        go entries
    | Some _ -> Error "invalid type: expected a map"

  let string_list fields key =
    match List.assoc_opt key fields with
    | None -> Ok []
    | Some (Json.Array values) ->
        let rec go = function
          | [] -> Ok []
          | Json.String value :: rest -> (
              match go rest with
              | Ok tail -> Ok (value :: tail)
              | Error _ as error -> error)
          | _ -> Error "invalid type: expected a string"
        in
        go values
    | Some _ -> Error "invalid type: expected a sequence"

  let expand_placeholders value root data_root =
    let root_placeholder = "${PLUGIN_ROOT}" in
    let data_placeholder = "${PLUGIN_DATA}" in
    let find_from s needle start =
      let n = String.length s and m = String.length needle in
      let rec go i =
        if i + m > n then None
        else if String.sub s i m = needle then Some i
        else go (i + 1)
      in
      go start
    in
    let buf = Buffer.create (String.length value) in
    let rec go index =
      if index < String.length value then
        let next_root = find_from value root_placeholder index in
        let next_data = find_from value data_placeholder index in
        let next =
          match (next_root, next_data) with
          | Some r, Some d when r <= d ->
              Some (r, root_placeholder, root)
          | Some _, Some d -> Some (d, data_placeholder, data_root)
          | Some r, None -> Some (r, root_placeholder, root)
          | None, Some d -> Some (d, data_placeholder, data_root)
          | None, None -> None
        in
        match next with
        | None ->
            Buffer.add_string buf
              (String.sub value index (String.length value - index))
        | Some (position, placeholder, replacement) ->
            Buffer.add_string buf
              (String.sub value index (position - index));
            Buffer.add_string buf replacement;
            go (position + String.length placeholder)
    in
    go 0;
    Buffer.contents buf

  type cwd_root = Package | Data

  let parse_cwd value =
    if value = "./" then Some Package
    else
      match strip_prefix value "./" with
      | Some relative when is_portable_path_suffix relative ->
          Some Package
      | _ ->
          let check placeholder root =
            if value = placeholder then Some root
            else
              match strip_prefix value (placeholder ^ "/") with
              | Some relative
                when relative = "" || is_portable_path_suffix relative ->
                  Some root
              | _ -> None
          in
          (match check "${PLUGIN_ROOT}" Package with
           | Some _ as found -> found
           | None -> check "${PLUGIN_DATA}" Data)

  let lexical_normalize path =
    let absolute = starts_with path "/" in
    let parts =
      List.fold_left
        (fun acc part ->
          match part with
          | "" | "." -> acc
          | ".." -> ( match acc with [] -> [] | _ :: rest -> rest)
          | part -> part :: acc)
        [] (String.split_on_char '/' path)
    in
    (if absolute then "/" else "") ^ String.concat "/" (List.rev parts)

  (* resolve_existing_path_prefix with the host canonicalize
     effect: canonicalize the longest existing prefix, then
     append missing components and lexically normalize. *)
  let resolve_existing_path_prefix ~canonicalize ~is_symlink path =
    let rec go existing missing =
      match canonicalize existing with
      | Ok resolved ->
          Ok
            (lexical_normalize
               (List.fold_left Filename.concat resolved missing))
      | Error `Not_found ->
          if is_symlink existing then
            Error (Printf.sprintf "failed to resolve symlinked path `%s`" path)
          else
            let parent = Filename.dirname existing in
            if parent = existing || existing = "/" then
              Error (Printf.sprintf "failed to resolve path `%s`" path)
            else go parent (Filename.basename existing :: missing)
      | Error (`Other message) ->
          Error (Printf.sprintf "failed to resolve path `%s`: %s" path message)
    in
    go path []

  let absolute_plugin_path ~current_dir ~canonicalize ~is_symlink path =
    let absolute =
      if starts_with path "/" then Ok path
      else
        match current_dir () with
        | Ok cwd -> Ok (Filename.concat cwd path)
        | Error error ->
            Error (Printf.sprintf "failed to resolve plugin path: %s" error)
    in
    match absolute with
    | Error _ as error -> error
    | Ok absolute ->
        resolve_existing_path_prefix ~canonicalize ~is_symlink absolute

  let resolve_contained_host_path ~canonicalize ~is_symlink value root
      allowed_root =
    let path =
      if starts_with value "/" then value else Filename.concat root value
    in
    match resolve_existing_path_prefix ~canonicalize ~is_symlink path with
    | Error _ as error -> error
    | Ok resolved ->
        if resolved = allowed_root || starts_with resolved (allowed_root ^ "/")
        then Ok resolved
        else
          Error
            (Printf.sprintf "expanded path `%s` must remain within `%s`"
               value allowed_root)

  let normalize_stdio host fields plugin_root plugin_data_root =
    let ( let* ) = Result.bind in
    let* command =
      match List.assoc_opt "command" fields with
      | Some (Json.String command) -> Ok command
      | _ -> Error "missing field `command`"
    in
    let* args = string_list fields "args" in
    let* env = string_map fields "env" in
    let cwd =
      match List.assoc_opt "cwd" fields with
      | Some (Json.String cwd) -> Some cwd
      | _ -> None
    in
    let is_bare =
      command <> "" && not (contains_sub command "/")
      && not (contains_sub command "\\")
    in
    let is_relative =
      starts_with command "./" && is_portable_relative_path command
    in
    if not (is_bare || is_relative) then
      Error
        "Agent Plugins stdio command must be a bare executable name or a contained `./` path"
    else
      let reserved =
        List.find_opt
          (fun reserved ->
            List.exists (fun (name, _) -> name = reserved) env)
          [ plugin_root_variable; plugin_data_variable ]
      in
      match reserved with
      | Some reserved ->
          Error
            (Printf.sprintf
               "Agent Plugins stdio `env` cannot override reserved variable `%s`"
               reserved)
      | None ->
          let* root_path =
            absolute_plugin_path ~current_dir:host#current_dir
              ~canonicalize:host#canonicalize ~is_symlink:host#is_symlink
              plugin_root
          in
          let* data_root_path =
            absolute_plugin_path ~current_dir:host#current_dir
              ~canonicalize:host#canonicalize ~is_symlink:host#is_symlink
              plugin_data_root
          in
          let* command =
            if starts_with command "./" then
              resolve_contained_host_path ~canonicalize:host#canonicalize
                ~is_symlink:host#is_symlink command root_path root_path
            else Ok command
          in
          let args =
            List.map
              (fun arg -> expand_placeholders arg root_path data_root_path)
              args
          in
          let env =
            List.map
              (fun (name, value) ->
                (name, expand_placeholders value root_path data_root_path))
              env
          in
          let cwd_value =
            match cwd with Some cwd -> cwd | None -> "${PLUGIN_ROOT}"
          in
          (match parse_cwd cwd_value with
           | None ->
               Error
                 "Agent Plugins stdio `cwd` must be a contained `./`, `${PLUGIN_ROOT}`, or `${PLUGIN_DATA}` path"
           | Some cwd_root ->
               let expanded =
                 expand_placeholders cwd_value root_path data_root_path
               in
               let cwd_root_path =
                 match cwd_root with
                 | Package -> root_path
                 | Data -> data_root_path
               in
               let* cwd =
                 resolve_contained_host_path
                   ~canonicalize:host#canonicalize
                   ~is_symlink:host#is_symlink expanded cwd_root_path
                   cwd_root_path
               in
               let env =
                 env
                 @ [ (plugin_root_variable, root_path);
                     (plugin_data_variable, data_root_path) ]
               in
               Ok
                 (Json.Object
                    [ ("command", Json.String command);
                      ( "args",
                        Json.Array (List.map (fun a -> Json.String a) args) );
                      ( "env",
                        Json.Object
                          (List.map
                             (fun (name, value) ->
                               (name, Json.String value))
                             env) );
                      ("cwd", Json.String cwd) ]))

  let is_valid_header_name name =
    name <> ""
    && String.for_all
         (fun c ->
           (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
           || (c >= '0' && c <= '9')
           || contains_sub "!#$%&'*+-.^_`|~" (String.make 1 c))
         name

  let rec validate_url raw_url =
    if raw_url = "" then
      Error "Agent Plugins HTTP server requires a non-empty `url`"
    else
      match strip_prefix raw_url "https://" with
      | Some rest -> validate_url_rest raw_url "https" rest
      | None -> (
          match strip_prefix raw_url "http://" with
          | Some rest -> validate_url_rest raw_url "http" rest
          | None ->
              if contains_sub raw_url "://" then
                Error "Agent Plugins MCP URL must be absolute HTTP or HTTPS"
              else
                Error
                  (Printf.sprintf "invalid Agent Plugins MCP URL `%s`: %s"
                     raw_url "relative URL without a base"))

  and validate_url_rest raw_url scheme rest =
    let authority =
      let end_index =
        List.fold_left
          (fun acc c ->
            match String.index_opt rest c with
            | Some index -> min acc index
            | None -> acc)
          (String.length rest) [ '/'; '?'; '#' ]
      in
      String.sub rest 0 end_index
    in
    let has_fragment = contains_sub rest "#" in
    let userinfo, host_port =
      match String.rindex_opt authority '@' with
      | Some index ->
          ( Some (String.sub authority 0 index),
            String.sub authority (index + 1)
              (String.length authority - index - 1) )
      | None -> (None, authority)
    in
    let host =
      if starts_with host_port "[" then
        match String.index_opt host_port ']' with
        | Some index -> String.sub host_port 1 (index - 1)
        | None -> host_port
      else
        match String.index_opt host_port ':' with
        | Some index -> String.sub host_port 0 index
        | None -> host_port
    in
    if host = "" then
      Error "Agent Plugins MCP URL must be absolute HTTP or HTTPS"
    else if userinfo <> None || has_fragment then
      Error
        "Agent Plugins MCP URL must not contain user information or a fragment"
    else
      let is_loopback =
        host = "localhost" || host = "::1" || starts_with host "127."
      in
      if scheme = "http" && not is_loopback then
        Error "non-loopback Agent Plugins MCP endpoints must use HTTPS"
      else Ok raw_url

  let normalize_http fields =
    let ( let* ) = Result.bind in
    let* url =
      match List.assoc_opt "url" fields with
      | Some (Json.String url) -> Ok url
      | _ -> Error "missing field `url`"
    in
    let* _ = validate_url url in
    let* headers =
      match List.assoc_opt "headers" fields with
      | None -> Ok None
      | Some _ -> (
          match string_map fields "headers" with
          | Ok headers -> Ok (Some headers)
          | Error _ as error -> error)
    in
    let* headers =
      match headers with
      | None -> Ok None
      | Some headers ->
          let rec validate seen = function
            | [] -> Ok ()
            | (name, value) :: rest ->
                let lowered = String.lowercase_ascii name in
                if List.mem lowered seen then
                  Error
                    (Printf.sprintf
                       "duplicate case-insensitive Agent Plugins HTTP header `%s`"
                       name)
                else if not (is_valid_header_name name) then
                  Error
                    (Printf.sprintf
                       "invalid Agent Plugins HTTP header name `%s`" name)
                else if
                  String.exists
                    (fun c ->
                      let code = Char.code c in
                      (code < 32 && c <> '\t') || code = 127)
                    value
                then
                  Error
                    (Printf.sprintf
                       "invalid Agent Plugins HTTP header value for `%s`"
                       name)
                else validate (lowered :: seen) rest
          in
          (match validate [] headers with
           | Error _ as error -> error
           | Ok () ->
               Ok
                 (Some
                    (List.filter
                       (fun (name, _) ->
                         not
                           (List.exists (eq_ignore_case name)
                              client_owned_http_headers))
                       headers)))
    in
    Ok
      (Json.Object
         ([ ("url", Json.String url) ]
          @
          match headers with
          | Some headers when headers <> [] ->
              [ ( "http_headers",
                  Json.Object
                    (List.map
                       (fun (name, value) -> (name, Json.String value))
                       headers) ) ]
          | _ -> []))

  let normalize_server host value plugin_root plugin_data_root =
    match value with
    | Json.Object fields -> (
        let server_type =
          match List.assoc_opt "type" fields with
          | Some (Json.String kind) -> Some kind
          | _ -> None
        in
        let null_check =
          match server_type with
          | Some "stdio" -> reject_explicit_null fields "cwd"
          | Some ("streamable-http" | "sse") ->
              reject_explicit_null fields "headers"
          | _ -> Ok ()
        in
        match null_check with
        | Error _ as error -> error
        | Ok () -> (
            match server_type with
            | Some "stdio" ->
                normalize_stdio host fields plugin_root plugin_data_root
            | Some "streamable-http" -> normalize_http fields
            | Some "sse" ->
                Error
                  "Agent Plugins legacy SSE transport is not supported by Codex"
            | _ -> Error "unknown variant `type`"))
    | _ -> Error "Agent Plugins MCP server must be an object"

  (* [host] supplies current_dir / canonicalize / is_symlink and
     the final McpServerConfig serde validation. *)
  let parse_agent_plugin_mcp_config host ~plugin_root ~plugin_data_root
      contents =
    match Json.of_string contents with
    | Error error -> Error error
    | Ok (Json.Object fields) -> (
        let schema =
          match List.assoc_opt "$schema" fields with
          | Some (Json.String schema) -> Some schema
          | _ -> None
        in
        match schema with
        | None -> Error "missing field `$schema`"
        | Some schema when schema <> schema_uri ->
            Error
              (Printf.sprintf
                 "unsupported Agent Plugins MCP schema `%s`; supported schemas: %s"
                 schema schema_uri)
        | Some _ -> (
            match List.assoc_opt "mcpServers" fields with
            | Some (Json.Object servers) ->
                let servers =
                  List.sort
                    (fun (a, _) (b, _) -> String.compare a b)
                    servers
                in
                let outcome =
                  List.fold_left
                    (fun outcome (name, value) ->
                      match
                        normalize_server host value plugin_root
                          plugin_data_root
                      with
                      | Error message ->
                          { outcome with
                            errors = outcome.errors @ [ (name, message) ] }
                      | Ok config -> (
                          match host#validate_config config with
                          | Ok config ->
                              { outcome with
                                servers = outcome.servers @ [ (name, config) ] }
                          | Error message ->
                              { outcome with
                                errors =
                                  outcome.errors @ [ (name, message) ] }))
                    { servers = []; errors = [] }
                    servers
                in
                Ok outcome
            | _ -> Error "missing field `mcpServers`"))
    | Ok _ -> Error "invalid type: expected struct AgentPluginMcpFile"
end

(* ============ trusted_access.rs ============ *)

module Trusted_access = struct
  let entitlement_context_key = "openai/entitlementContext"
  let requested_entitlements_key = "openai/requestedEntitlements"
  let cyber_entitlement = "cyber_trusted_access"
  let timeout_ms = 2_500
  let max_response_bytes = 1024 * 1024

  type tool_facts = {
    meta : (string * Json.t) list option;
    plugin_id : string option;
    arguments : Json.t option;
    environment_id : string;
    origin_is_stdio : bool;
    read_only_hint : bool option;
  }

  let add_trusted_access_context tool ~add_context meta =
    let requested =
      match tool.meta with
      | None -> false
      | Some fields -> (
          match List.assoc_opt requested_entitlements_key fields with
          | Some (Json.Array entitlements) ->
              List.for_all
                (function Json.String _ -> true | _ -> false)
                entitlements
              && List.exists
                   (function
                     | Json.String value -> value = cyber_entitlement
                     | _ -> false)
                   entitlements
          | _ -> false)
    in
    let arguments_ok =
      match tool.arguments with
      | None -> true
      | Some (Json.Object []) -> true
      | Some _ -> false
    in
    if
      requested && tool.plugin_id <> None && arguments_ok
      && tool.environment_id = "local" && tool.origin_is_stdio
      && tool.read_only_hint = Some true
    then
      match add_context with
      | Some add_context -> add_context meta
      | None -> meta
    else meta

  type context = {
    account_id : string;
    chatgpt_base_url : string;
    runtime_auth : bool;
  }

  (* from_runtime: ChatGPT-mode auth with an auth manager; the
     runtime-auth attachment only for OpenAI destinations. *)
  let from_runtime ~auth_mode ~has_auth_manager ~account_id
      ~chatgpt_base_url ~has_runtime_auth ~destination_is_openai =
    if auth_mode <> "chatgpt" && auth_mode <> "chatgpt_auth_tokens" then None
    else if not has_auth_manager then None
    else
      Some
        { account_id; chatgpt_base_url;
          runtime_auth = has_runtime_auth && destination_is_openai }

  let unknown_status =
    Json.Object
      [ ("schemaVersion", Json.Int 1); ("status", Json.String "unknown");
        ("grants", Json.Array []); ("stale", Json.Bool false) ]

  (* add_context: non-object meta passes through; the caller
     key is always replaced by a fresh verified result (or the
     unknown status on timeout/failure). *)
  let rec add_context ~fetch_status meta =
    match meta with
    | Some (Json.Object fields) ->
        let fields = List.remove_assoc entitlement_context_key fields in
        let status =
          match fetch_status timeout_ms with
          | Some status -> status
          | None -> unknown_status
        in
        Some
          (Json.Object
             (fields
              @ [ ( entitlement_context_key,
                    Json.Object
                      [ ("schemaVersion", Json.Int 1);
                        ( "entitlements",
                          Json.Object [ (cyber_entitlement, status) ] ) ] )
                ]))
    | None -> add_context ~fetch_status (Some (Json.Object []))
    | Some other -> Some other

  type identity = {
    auth_mode : string;
    account_id : string option;
    user_id : string option;
    workspace : bool;
    fedramp : bool;
  }

  let trimmed_non_empty = function
    | Some value when Base.trim_ascii value <> "" -> Some value
    | _ -> None

  let identity_matches expected actual =
    (expected.auth_mode = "chatgpt"
    || expected.auth_mode = "chatgpt_auth_tokens")
    && (actual.auth_mode = "chatgpt"
       || actual.auth_mode = "chatgpt_auth_tokens")
    && trimmed_non_empty actual.account_id
       = trimmed_non_empty expected.account_id
    && trimmed_non_empty expected.account_id <> None
    && actual.user_id = expected.user_id
    && actual.workspace = expected.workspace
    && actual.fedramp = expected.fedramp

  (* fetch_status decision sequence over host effects:
     [current_auth] (manager), [http_get] returning status and
     body chunks, [cached_auth] recheck after the fetch. *)
  let fetch_status context ~expected ~current_auth ~http_get ~cached_auth =
    match current_auth () with
    | None -> None
    | Some auth ->
        if not (identity_matches expected auth) then None
        else
          let url =
            let base = context.chatgpt_base_url in
            let rec strip s =
              if
                String.length s > 0
                && s.[String.length s - 1] = '/'
              then strip (String.sub s 0 (String.length s - 1))
              else s
            in
            strip base ^ "/accounts/verified_access"
          in
          (match http_get ~url ~timeout_ms with
           | None -> None
           | Some (status, chunks) ->
               if status <> 200 then None
               else
                 let total =
                   List.fold_left
                     (fun acc chunk -> acc + String.length chunk)
                     0 chunks
                 in
                 if total > max_response_bytes then None
                 else
                   let body = String.concat "" chunks in
                   (match Json.of_string body with
                    | Error _ -> None
                    | Ok response -> (
                        match Json.member "programs" response with
                        | Some (Json.Array programs) -> (
                            let cyber =
                              List.filter
                                (fun program ->
                                  Json.member "program" program
                                  = Some (Json.String "cyber"))
                                programs
                            in
                            match cyber with
                            | [ program ] -> (
                                let state =
                                  match Json.member "state" program with
                                  | Some (Json.String state) -> Some state
                                  | _ -> None
                                in
                                let grants =
                                  match Json.member "grants" program with
                                  | Some (Json.Array grants) -> Some grants
                                  | _ -> None
                                in
                                match (state, grants) with
                                | Some state, Some grants ->
                                    let cached_ok =
                                      match cached_auth () with
                                      | None -> false
                                      | Some current ->
                                          identity_matches auth current
                                    in
                                    if not cached_ok then None
                                    else
                                      let status =
                                        match (state, grants) with
                                        | "active", _ :: _ ->
                                            Some "granted"
                                        | "inactive", [] ->
                                            Some "not_granted"
                                        | "unavailable", [] ->
                                            Some "unknown"
                                        | _ -> None
                                      in
                                      (match status with
                                       | None -> None
                                       | Some status ->
                                           let grants =
                                             List.filter_map
                                               (fun grant ->
                                                 match
                                                   ( Json.member "level"
                                                       grant,
                                                     Json.member "source"
                                                       grant )
                                                 with
                                                 | Some (Json.String level),
                                                   Some (Json.String source)
                                                   ->
                                                     let source =
                                                       match source with
                                                       | "individual" ->
                                                           "user"
                                                       | "organization" ->
                                                           "current_account"
                                                       | _ -> source
                                                     in
                                                     Some
                                                       (Json.Object
                                                          [ ( "level",
                                                              Json.String
                                                                level );
                                                            ( "source",
                                                              Json.String
                                                                source ) ])
                                                 | _ -> None)
                                               grants
                                           in
                                           Some
                                             (Json.Object
                                                [ ( "schemaVersion",
                                                    Json.Int 1 );
                                                  ( "status",
                                                    Json.String status );
                                                  ( "grants",
                                                    Json.Array grants );
                                                  ( "stale",
                                                    Json.Bool false ) ]))
                                | _ -> None)
                            | _ -> None)
                        | _ -> None)))
end

let deepened_occurrences = 4
