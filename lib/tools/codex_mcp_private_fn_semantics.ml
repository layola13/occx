(* Completeness deepening round 12 (2026-12-24, tools
   line): semantic 1:1 bodies for the private fn layer,
   codex-mcp (60 occurrences).  Host effects are
   callbacks; literals and decision order upstream-
   verbatim (codex 52baeae). *)
module Json = Codex_json
let bodied_occurrences = 60
let opt_map f = function None -> None | Some v -> Some (f v)
let starts_with prefix value =
  String.length value >= String.length prefix
  && String.sub value 0 (String.length prefix) = prefix
let strip_prefix prefix value =
  if starts_with prefix value then
    Some
      (String.sub value (String.length prefix)
         (String.length value - String.length prefix))
  else None
let find_sub needle haystack =
  let n = String.length haystack and m = String.length needle in
  let rec go i =
    if i + m > n then None
    else if String.sub haystack i m = needle then Some i
    else go (i + 1)
  in
  go 0

(* agent_plugin_config.rs *)
let plugin_mcp_json_error message = `Invalid_data message
let parse_agent_plugin_mcp_config_from ~parse_file ~supported_schemas
    ~normalize contents =
  match parse_file contents with
  | Error err -> Error err
  | Ok (schema, servers) ->
      if not (List.mem schema supported_schemas) then
        Error
          (Printf.sprintf
             "unsupported Agent Plugins MCP schema `%s`; supported schemas: %s"
             schema (String.concat ", " supported_schemas))
      else
        let servers_ok, errors =
          List.fold_left
            (fun (ok, errors) (name, value) ->
              match normalize value with
              | Ok config -> ((name, config) :: ok, errors)
              | Error message -> (ok, (name, message) :: errors))
            ([], []) servers
        in
        Ok (List.rev servers_ok, List.rev errors)
let normalize_agent_plugin_mcp_server ~reject_explicit_null
    ~deserialize ~normalize_stdio ~normalize_http ~from_object value =
  match value with
  | Json.Object fields ->
      let reject =
        match List.assoc_opt "type" fields with
        | Some (Json.String "stdio") -> reject_explicit_null fields "cwd"
        | Some (Json.String ("streamable-http" | "sse")) ->
            reject_explicit_null fields "headers"
        | _ -> Ok ()
      in
      (match reject with
       | Error err -> Error err
       | Ok () -> (
           match deserialize value with
           | Error err -> Error err
           | Ok (`Stdio args) -> (
               match normalize_stdio args with
               | Ok object_ -> from_object object_
               | Error err -> Error err)
           | Ok (`Streamable_http args) -> (
               match normalize_http args with
               | Ok object_ -> from_object object_
               | Error err -> Error err)
           | Ok `Sse ->
               Error
                 "Agent Plugins legacy SSE transport is not supported by Codex"))
  | _ -> Error "Agent Plugins MCP server must be an object"
let environment_variable_names_match ~is_windows left right =
  if is_windows then
    String.lowercase_ascii left = String.lowercase_ascii right
  else left = right
let string_map_value values =
  Json.Object (List.map (fun (name, value) -> (name, Json.String value)) values)
let parse_agent_plugin_cwd ~is_portable_path_suffix value =
  if value = "./" then Some `Package
  else
    match strip_prefix "./" value with
    | Some relative when is_portable_path_suffix relative -> Some `Package
    | _ ->
        let check placeholder root =
          if value = placeholder then Some root
          else
            match strip_prefix (placeholder ^ "/") value with
            | Some relative
              when relative = "" || is_portable_path_suffix relative ->
                Some root
            | _ -> None
        in
        (match check "${PLUGIN_ROOT}" `Package with
         | Some _ as found -> found
         | None -> check "${PLUGIN_DATA}" `Data)
let expand_agent_plugin_placeholders value plugin_root plugin_data =
  let root_placeholder = "${PLUGIN_ROOT}" in
  let data_placeholder = "${PLUGIN_DATA}" in
  let rec go remaining =
    match
      (find_sub root_placeholder remaining, find_sub data_placeholder remaining)
    with
    | None, None -> remaining
    | Some index, None ->
        String.sub remaining 0 index ^ plugin_root
        ^ go
            (String.sub remaining
               (index + String.length root_placeholder)
               (String.length remaining - index
                - String.length root_placeholder))
    | None, Some index ->
        String.sub remaining 0 index ^ plugin_data
        ^ go
            (String.sub remaining
               (index + String.length data_placeholder)
               (String.length remaining - index
                - String.length data_placeholder))
    | Some root_index, Some data_index ->
        if root_index <= data_index then
          String.sub remaining 0 root_index ^ plugin_root
          ^ go
              (String.sub remaining
                 (root_index + String.length root_placeholder)
                 (String.length remaining - root_index
                  - String.length root_placeholder))
        else
          String.sub remaining 0 data_index ^ plugin_data
          ^ go
              (String.sub remaining
                 (data_index + String.length data_placeholder)
                 (String.length remaining - data_index
                  - String.length data_placeholder))
  in
  go value
let host_path_string ~is_windows rendered =
  if not is_windows then rendered
  else
    match strip_prefix "\\\\?\\" rendered with
    | None -> rendered
    | Some path -> (
        match strip_prefix "UNC\\" path with
        | Some rest -> "\\\\" ^ rest
        | None -> path)
let is_valid_http_header_name name =
  name <> ""
  && String.for_all
       (fun ch ->
         (ch >= 'a' && ch <= 'z')
         || (ch >= 'A' && ch <= 'Z')
         || (ch >= '0' && ch <= '9')
         || String.contains "!#$%&'*+-.^_`|~" ch)
       name
let validate_agent_plugin_headers headers =
  let rec go seen = function
    | [] -> Ok ()
    | (name, value) :: rest ->
        let lowered = String.lowercase_ascii name in
        if List.mem lowered seen then
          Error
            (Printf.sprintf
               "duplicate case-insensitive Agent Plugins HTTP header `%s`"
               name)
        else if not (is_valid_http_header_name name) then
          Error
            (Printf.sprintf "invalid Agent Plugins HTTP header name `%s`"
               name)
        else if
          String.exists
            (fun ch ->
              let byte = Char.code ch in
              (byte < 32 && ch <> '\t') || byte = 127)
            value
        then
          Error
            (Printf.sprintf
               "invalid Agent Plugins HTTP header value for `%s`" name)
        else go (lowered :: seen) rest
  in
  go [] headers
let validate_agent_plugin_url ~parse raw_url =
  if raw_url = "" then
    Error "Agent Plugins HTTP server requires a non-empty `url`"
  else
    match parse raw_url with
    | Error err ->
        Error (Printf.sprintf "invalid Agent Plugins MCP URL `%s`: %s" raw_url err)
    | Ok (scheme, host, username, has_password, has_fragment, is_loopback) ->
        if not (scheme = "http" || scheme = "https") || host = None then
          Error "Agent Plugins MCP URL must be absolute HTTP or HTTPS"
        else if username <> "" || has_password || has_fragment then
          Error
            "Agent Plugins MCP URL must not contain user information or a fragment"
        else if scheme = "http" && not is_loopback then
          Error "non-loopback Agent Plugins MCP endpoints must use HTTPS"
        else Ok ()
let normalize_agent_plugin_http_server ~validate_url ~client_owned
    url headers =
  match validate_url url with
  | Error err -> Error err
  | Ok () -> (
      match headers with
      | None -> Ok [ ("url", Json.String url) ]
      | Some headers -> (
          match validate_agent_plugin_headers headers with
          | Error err -> Error err
          | Ok () ->
              let kept =
                List.filter
                  (fun (name, _) ->
                    not
                      (List.exists
                         (fun owned ->
                           String.lowercase_ascii name
                           = String.lowercase_ascii owned)
                         client_owned))
                  headers
              in
              Ok
                ([ ("url", Json.String url) ]
                 @
                 if kept = [] then []
                 else [ ("http_headers", string_map_value kept) ])))
(* stdio: bare name or contained ./ path only; reserved
   env vars cannot be overridden; windows env names
   upper-cased with duplicate detection; placeholders
   expanded in args/env/cwd; reserved vars inserted. *)
let normalize_agent_plugin_stdio_server ~is_windows
    ~has_windows_path_prefix ~is_portable_relative_path
    ~reserved_variables ~absolute_path ~resolve_contained
    ~is_portable_path_suffix command args env cwd =
  let is_bare =
    command <> ""
    && not (String.contains command '/')
    && not (String.contains command '\\')
    && not has_windows_path_prefix
  in
  let is_relative =
    starts_with "./" command && is_portable_relative_path command
  in
  if (not is_bare) && not is_relative then
    Error
      "Agent Plugins stdio command must be a bare executable name or a contained `./` path"
  else
    match
      List.find_opt
        (fun reserved ->
          List.exists
            (fun (name, _) ->
              environment_variable_names_match ~is_windows name reserved)
            env)
        reserved_variables
    with
    | Some reserved ->
        Error
          (Printf.sprintf
             "Agent Plugins stdio `env` cannot override reserved variable `%s`"
             reserved)
    | None -> (
        let env_result =
          if not is_windows then Ok env
          else
            List.fold_left
              (fun acc (name, value) ->
                match acc with
                | Error _ as err -> err
                | Ok entries ->
                    let normalized = String.uppercase_ascii name in
                    if List.mem_assoc normalized entries then
                      Error
                        (Printf.sprintf
                           "duplicate case-insensitive Agent Plugins environment variable `%s`"
                           name)
                    else Ok (entries @ [ (normalized, value) ]))
              (Ok []) env
        in
        match env_result with
        | Error err -> Error err
        | Ok env -> (
            match (absolute_path `Root, absolute_path `Data) with
            | Error err, _ | _, Error err -> Error err
            | Ok root_path, Ok data_path ->
                let root = host_path_string ~is_windows root_path in
                let data_root = host_path_string ~is_windows data_path in
                let command_result =
                  if starts_with "./" command then
                    opt_map
                      (host_path_string ~is_windows)
                      (resolve_contained command root_path)
                    |> (function
                         | Some resolved -> Ok resolved
                         | None -> Error "contained path resolution failed")
                  else Ok command
                in
                (match command_result with
                 | Error err -> Error err
                 | Ok command ->
                     let args =
                       List.map
                         (fun arg ->
                           expand_agent_plugin_placeholders arg root
                             data_root)
                         args
                     in
                     let env =
                       List.map
                         (fun (name, value) ->
                           ( name,
                             expand_agent_plugin_placeholders value root
                               data_root ))
                         env
                     in
                     let cwd_value =
                       match cwd with
                       | Some cwd -> cwd
                       | None -> "${PLUGIN_ROOT}"
                     in
                     (match
                        parse_agent_plugin_cwd ~is_portable_path_suffix
                          cwd_value
                      with
                      | None ->
                          Error
                            "Agent Plugins stdio `cwd` must be a contained `./`, `${PLUGIN_ROOT}`, or `${PLUGIN_DATA}` path"
                      | Some cwd_root ->
                          let expanded_cwd =
                            expand_agent_plugin_placeholders cwd_value root
                              data_root
                          in
                          let cwd_base =
                            match cwd_root with
                            | `Package -> root_path
                            | `Data -> data_path
                          in
                          (match resolve_contained expanded_cwd cwd_base with
                           | None ->
                               Error "contained path resolution failed"
                           | Some resolved_cwd ->
                               let env =
                                 env
                                 @ [ (List.nth reserved_variables 0, root);
                                     (List.nth reserved_variables 1,
                                      data_root) ]
                               in
                               Ok
                                 [ ("command", Json.String command);
                                   ("args",
                                    Json.Array
                                      (List.map
                                         (fun arg -> Json.String arg)
                                         args));
                                   ("env", string_map_value env);
                                   ("cwd",
                                    Json.String
                                      (host_path_string ~is_windows
                                         resolved_cwd)) ])))))
module Mcp_request_auth_provider = struct
  let fmt () = "McpRequestAuthProvider"
end
module Mcp_request_auth_session = struct
  let fmt provider =
    Printf.sprintf "McpRequestAuthSession { provider: %s, .. }" provider
end
let string_auth_failure_field fields key =
  match List.assoc_opt key fields with
  | Some (Json.String value) ->
      let trimmed = String.trim value in
      if trimmed = "" then None else Some trimmed
  | _ -> None

module Mcp_binding_debug = struct
  let fmt ~tools ~server_count =
    Printf.sprintf "McpBinding { tools: %s, server_count: %d, .. }" tools
      server_count
end
let collect_resource_results ~warn kind results =
  List.fold_left
    (fun acc result ->
      match result with
      | Ok (server, Ok resources) -> (server, resources) :: acc
      | Ok (server, Error error) ->
          warn
            (Printf.sprintf "Failed to list %s for MCP server '%s': %s"
               kind server error);
          acc
      | Error error ->
          warn
            (Printf.sprintf "Task panic when listing %s for MCP server: %s"
               kind error);
          acc)
    [] results
  |> List.rev
(* connection_manager.rs *)
let may_use_legacy_fallback ~has_fallback ~fallback_ready
    ~client_peek_none =
  has_fallback && (fallback_ready || client_peek_none)
(* retain_on_failed_discovery: only Failed (non-auth)
   outcomes fall back, after shutdown wait, to a ready
   unclosed previous client; cancellation wins. *)
let retain_on_failed_discovery ~outcome ~is_auth_required
    ~wait_for_shutdown ~ready_client ~is_closed ~is_cancelled
    ~select_previous =
  match outcome with
  | `Ok client -> Ok client
  | `Failed error ->
      if is_auth_required error then Error error
      else begin
        wait_for_shutdown error;
        match ready_client () with
        | None -> Error error
        | Some client ->
            if is_closed client then Error error
            else if is_cancelled () then Error `Cancelled
            else begin
              select_previous ();
              Ok client
            end
      end
let reusable_client ~has_identity ~same_config ~startup_complete
    ~client ~is_closed ~equal_identity ~desired_credentials_none
    ~live_has_credentials ~desired_credentials ~live_credentials
    ~startup_credentials =
  if not has_identity then None
  else if not same_config then None
  else if not startup_complete then None
  else
    match client with
    | None -> None
    | Some client ->
        if is_closed client then None
        else if equal_identity then
          if desired_credentials_none && live_has_credentials then None
          else Some client
        else
          (match desired_credentials with
           | Error _ -> Some client
           | Ok desired ->
               let reusable =
                 match live_credentials with
                 | Some live -> live = desired
                 | None -> startup_credentials = Ok desired
               in
               if reusable then Some client else None)
let startup_is_dormant ~has_trigger ~trigger_value =
  has_trigger && not trigger_value
let is_dormant_and_private ~dormant ~cancelled ~has_connection_slot
    ~has_legacy_fallback =
  dormant && not cancelled && not has_connection_slot
  && not has_legacy_fallback
let accepts_cached_tools ~is_codex_apps ~readiness ~allows ~dormant
    ~model_visible tools =
  is_codex_apps
  ||
  match readiness with
  | `Connection -> tools <> []
  | `Catalog ->
      List.exists
        (fun tool -> allows tool && (dormant || model_visible tool))
        tools
(* connection_pool.rs *)
let remove_from_pool ~pool_alive ~retain entries self_id =
  if pool_alive then
    retain (List.filter (fun entry -> entry <> self_id) entries)
  else entries
(* Creator reads snapshot; others list uncached
   ("shared_connection") and publish if newest; catalog
   replaced only when tools/meta differ. *)
let tool_catalog_for_chat ~is_creator ~read_snapshot ~list_uncached
    ~publish ~cached ~store =
  let listed =
    if is_creator then read_snapshot ()
    else
      match list_uncached "shared_connection" with
      | Error err -> Error err
      | Ok listed -> publish listed; Ok listed
  in
  match listed with
  | Error err -> Error err
  | Ok listed ->
      let catalog =
        match cached with
        | None -> listed
        | Some catalog -> if catalog <> listed then listed else catalog
      in
      store catalog;
      Ok catalog
let open_on_server ~owner_present ~publish_lease ~await_opened
    ~remove_from_pool =
  if not owner_present then Error `Cancelled
  else
    let opened = publish_lease "codex/connection/open" in
    match await_opened opened with
    | Ok () -> Ok ()
    | Error `Timeout ->
        remove_from_pool ();
        Error
          (`Message
             "timed out waiting for the MCP server to open a connection lease")
    | Error (`Other err) -> Error (`Other err)
(* elicitation.rs *)
let emit_abandonment ~events ~try_send server_name request_id =
  match events with
  | None -> ()
  | Some () -> (
      let event =
        ( "mcp_elicitation_abandoned", server_name,
          match request_id with
          | `String id -> `String id
          | `Number id -> `Integer id )
      in
      match try_send event with
      | Ok () | Error `Closed -> ()
      | Error `Full ->
          failwith
            "validated unbounded elicitation event channel became full")
(* No events channel declines; unbounded channels publish
   atomically under admission lock with abandonment,
   bounded keep request-only async send. *)
let request_user_interaction ~has_events ~unbounded
    ~is_user_verification ~next_id ~start_lifecycle ~admit_and_send
    ~send_legacy ~await_response =
  if not has_events then Ok (`Decline, None, None)
  else
    let delivery_context, response_context =
      if is_user_verification then
        ( "failed to deliver user-verification request",
          "user-verification response channel closed" )
      else
        ( "failed to deliver MCP elicitation request",
          "elicitation request channel closed unexpectedly" )
    in
    let public_id =
      Printf.sprintf "codex-mcp-elicitation-%d" (next_id ())
    in
    start_lifecycle ();
    let sent =
      if unbounded then admit_and_send public_id delivery_context
      else send_legacy public_id delivery_context
    in
    match sent with
    | Error err -> Error err
    | Ok () -> await_response response_context
module Ema_state_debug = struct
  let fmt () = "EmaState { .. }"
end
(* ema_token_source.rs *)
let account_grant ~check_account ~lease ~usable ~provenance_client_id
    ~client_id ~requires_sign_in ~release =
  match check_account () with
  | Error err -> Error (`Message err)
  | Ok () -> (
      match lease () with
      | Error _ ->
          Error (`Message "enterprise MCP account credential read failed")
      | Ok None -> Error `Reauthentication_required
      | Ok (Some grant) ->
          if
            (not (usable grant))
            || provenance_client_id grant <> Some client_id
          then Error `Reauthentication_required
          else if requires_sign_in grant then
            Error `Insufficient_user_authentication_enterprise
          else Ok (release grant))
let idp_rejected = function
  | `Invalid_grant_enterprise
  | `Insufficient_user_authentication_enterprise
  | `Identity_client_rejected -> true
  | _ -> false
(* acquire_token: account source retries once on rotated
   credential; repeated rotation is transient-unexpected;
   same-credential IdP rejection publishes reject marker
   under lease; keyring invalid-grant clears if current. *)
let acquire_token ~check_account ~source ~account_grant ~exchange
    ~same_credential ~lease_revision ~grant_revision ~reject
    ~invalidate_keyring ~warn =
  match check_account () with
  | Error err -> Error err
  | Ok () -> (
      match source with
      | `Keyring ->
          let result = exchange None in
          (match result with
           | Error `Invalid_grant_enterprise ->
               if not (invalidate_keyring ()) then
                 warn "failed to clear rejected enterprise credentials"
           | _ -> ());
          result
      | `Account -> (
          match account_grant () with
          | Error err -> Error err
          | Ok grant ->
              let rec attempt grant attempt_index =
                match exchange (Some grant) with
                | Ok token -> Ok token
                | Error error ->
                    if
                      idp_rejected error
                      || error = `Reauthentication_required
                    then
                      match account_grant () with
                      | Error err -> Error err
                      | Ok current ->
                          if not (same_credential current grant) then
                            if attempt_index = 0 then
                              attempt current 1
                            else Error `Unexpected_account
                          else if idp_rejected error then
                            match lease_revision () with
                            | Error _ ->
                                Error
                                  (`Message
                                     "enterprise MCP account credential read failed")
                            | Ok None -> Error error
                            | Ok (Some revision) ->
                                if revision <> grant_revision grant then
                                  Error `Unexpected_account
                                else begin
                                  reject grant;
                                  Error error
                                end
                          else Error error
                    else Error error
              in
              attempt grant 0))
let attach_authorization headers bearer_token_env_var =
  List.filter
    (fun (name, _, _) -> String.lowercase_ascii name <> "authorization")
    headers
  @ [ ("authorization", "Bearer ", Some bearer_token_env_var) ]
let into_mcp_servers = function
  | `Mcp_servers_object servers -> servers
  | `Server_map servers -> servers
module Mcp_resource_client_debug = struct
  let fmt () = "McpResourceClient { .. }"
end
let resource_from_rmcp ~serialize ~convert resource =
  match serialize resource with
  | Error _ -> Error "failed to serialize MCP resource"
  | Ok value -> (
      match convert value with
      | Ok resource -> Ok resource
      | Error _ -> Error "failed to convert MCP resource")
let resource_content_from_rmcp ~serialize ~convert content =
  match serialize content with
  | Error _ -> Error "failed to serialize MCP resource content"
  | Ok value -> (
      match convert value with
      | Ok content -> Ok content
      | Error _ -> Error "failed to convert MCP resource content")
let with_startup_status_context ~submit_id ~server_key tx_event =
  opt_map (fun tx_event -> (submit_id, server_key, tx_event)) tx_event
let codex_apps_tool_info_from_listed_tool ~server_name
    ~server_instructions ~normalize_name ~normalize_namespace
    ~normalize_title ~title ~connector_id ~connector_name
    ~connector_description ~tool =
  let title =
    opt_map
      (fun title ->
        let normalized = normalize_title connector_name title in
        normalized)
      title
  in
  let has_metadata =
    connector_id <> None || connector_name <> None
    || connector_description <> None
  in
  ( server_name, false, None,
    normalize_name connector_id connector_name,
    normalize_namespace server_name connector_name,
    (if has_metadata then connector_description else server_instructions),
    tool, title, connector_id, connector_name, [] )
let regular_mcp_tool_info_from_listed_tool ~server_name
    ~server_instructions ~strip_untrusted ~tool_name tool =
  let tool = strip_untrusted tool in
  ( server_name, false, None, tool_name, server_name,
    server_instructions, tool, None, None, [] )
let is_untrusted_connector_meta_key ~keys key = List.mem key keys
let validate_mcp_server_name server_name =
  let valid =
    server_name <> ""
    && String.for_all
         (fun ch ->
           (ch >= 'a' && ch <= 'z')
           || (ch >= 'A' && ch <= 'Z')
           || (ch >= '0' && ch <= '9')
           || String.contains "_:@/.-" ch)
         server_name
  in
  if valid then Ok ()
  else
    Error
      (Printf.sprintf
         "Invalid MCP server name '%s': must match pattern ^[a-zA-Z0-9_:@/.-]+$"
         server_name)
(* start_server_task phase order: sharing negotiation +
   lease/auth-change capabilities, initialize (metrics
   recorded before error propagation), modern-stdio
   discovery record, capabilities stored, auth-change
   notifications, catalog-cache disable + live scope,
   publish apps, list tools ("initial", startup timeout
   wins ties), publish catalog, duration metric. *)
let start_server_task ~initialize ~record_metrics ~after_initialize
    ~list_tools ~publish_catalog ~emit_duration ~build_managed =
  match initialize () with
  | Error err -> record_metrics (Error err); Error err
  | Ok initialized ->
      record_metrics (Ok initialized);
      (match after_initialize initialized with
       | Error err -> Error err
       | Ok context -> (
           match list_tools context "initial" with
           | Error err -> Error err
           | Ok tools ->
               publish_catalog tools;
               emit_duration "miss";
               Ok (build_managed initialized tools)))
let record_protocol_discovery_metrics ~has_metrics ~counter
    ~record_duration ~mode ~is_codex_apps ~session_tags ~result =
  if not has_metrics then ()
  else
    let mode =
      match mode with `Legacy -> "legacy" | `Auto -> "auto"
    in
    let outcome =
      match result with
      | Ok `Modern_version -> "modern"
      | Ok `Other_version -> "legacy"
      | Error _ -> "failure"
    in
    let tags =
      [ ("mode", mode); ("outcome", outcome) ]
      @
      if is_codex_apps then [ ("server_kind", "openai_codex_apps") ]
      else session_tags
    in
    counter "codex.mcp.protocol_discovery" 1 tags;
    record_duration "codex.mcp.protocol_discovery.duration_ms" tags
let mcp_server_info_from_implementation ~server_name ~serialize_icon
    server_info =
  let name, title, version, description, icons, website_url =
    match server_info with
    | Some info -> info
    | None -> (server_name, None, "", None, None, None)
  in
  ( name, title, version, description,
    opt_map
      (fun icons ->
        List.filter_map serialize_icon icons)
      icons,
    website_url )
let probe_sandbox_state ~run_status =
  match
    run_status
      [ "sandbox"; "--sandbox-state-json"; "{}"; "--help" ]
      `Null `Null `Null true
  with
  | Ok success -> Ok success
  | Error err -> Error err
module Mcp_server_origin = struct
  let from_transport ~parse_origin = function
    | `Streamable_http url ->
        opt_map (fun origin -> `Streamable_http origin) (parse_origin url)
    | `Stdio -> Some `Stdio
end
module Mcp_server_key = struct
  let fmt ~name ~scoped_environment_id =
    match scoped_environment_id with
    | Some environment ->
        Printf.sprintf "%s (environment %s)" name environment
    | None -> name
end
let lock_unpoisoned ~lock = lock ()
let rewrite_input_property_schema_as_local_file_path schema =
  match schema with
  | Json.Object fields ->
      let guidance =
        "This parameter expects an absolute local file path. If you want to upload a file, provide the absolute path to that file here."
      in
      let description =
        match List.assoc_opt "description" fields with
        | Some (Json.String description) -> description
        | _ -> ""
      in
      let description =
        if description = "" then guidance
        else if find_sub guidance description <> None then description
        else description ^ " " ^ guidance
      in
      let is_array =
        List.assoc_opt "type" fields = Some (Json.String "array")
        || List.mem_assoc "items" fields
      in
      Json.Object
        ([ ("description", Json.String description) ]
         @
         if is_array then
           [ ("type", Json.String "array");
             ("items",
              Json.Object [ ("type", Json.String "string") ]) ]
         else [ ("type", Json.String "string") ])
  | other -> other
let rewrite_input_schema_for_local_file_paths input_schema file_params =
  match input_schema with
  | Json.Object fields -> (
      match List.assoc_opt "properties" fields with
      | Some (Json.Object properties) ->
          let properties =
            List.map
              (fun (name, property) ->
                if List.mem name file_params then
                  ( name,
                    rewrite_input_property_schema_as_local_file_path
                      property )
                else (name, property))
              properties
          in
          Json.Object
            (List.map
               (fun (name, value) ->
                 if name = "properties" then
                   (name, Json.Object properties)
                 else (name, value))
               fields)
      | _ -> input_schema)
  | other -> other
let is_search_tool ~connector_id ~search_connector_id =
  connector_id = Some search_connector_id
(* compute_auth_status decision tree: disabled ->
   Unsupported; EMA registration/scope/owner checks,
   account usable -> BearerToken, stored usable -> OAuth,
   stored unusable -> Reauthentication, none -> Login;
   ChatGpt non-local -> BearerToken only with explicit
   authorization; runtime auth -> BearerToken; stdio ->
   Unsupported; headers helper never executed (Unknown
   fallback); else discovery with local/requested
   timeout. *)
let compute_auth_status ~enabled ~auth_kind ~ema ~has_runtime_auth
    ~is_local ~has_explicit_authorization ~transport
    ~has_headers_helper ~from_credentials ~discover =
  if not enabled then Ok `Unsupported
  else
    match auth_kind with
    | `Ema -> ema ()
    | `Chat_gpt when not is_local ->
        Ok (if has_explicit_authorization then `Bearer_token else `Unsupported)
    | _ ->
        if has_runtime_auth then Ok `Bearer_token
        else
          (match transport with
           | `Stdio -> Ok `Unsupported
           | `Streamable_http ->
               if has_headers_helper then
                 match from_credentials () with
                 | Error err -> Error err
                 | Ok status ->
                     Ok (match status with Some s -> s | None -> `Unknown)
               else discover (if is_local then `Local else `Requested))
let include_resources = function `Full -> true | _ -> false
let protocol_tool_from_rmcp_tool ~serialize ~convert ~warn name tool =
  match serialize tool with
  | Error err ->
      warn (Printf.sprintf "Failed to serialize MCP tool '%s': %s" name err);
      None
  | Ok value -> (
      match convert value with
      | Ok tool -> Some tool
      | Error err ->
          warn
            (Printf.sprintf "Failed to convert MCP tool '%s': %s" name err);
          None)
let auth_statuses_from_entries ~from_state entries =
  List.map (fun (name, state) -> (name, from_state state)) entries
let convert_mcp_resources ~serialize ~convert ~warn resources_by_server =
  List.map
    (fun (name, resources) ->
      ( name,
        List.filter_map
          (fun resource ->
            match serialize resource with
            | Error err ->
                warn ("Failed to serialize MCP resource: " ^ err);
                None
            | Ok value -> (
                match convert value with
                | Ok resource -> Some resource
                | Error err ->
                    let uri, resource_name =
                      match value with
                      | Json.Object fields ->
                          ( (match List.assoc_opt "uri" fields with
                             | Some (Json.String uri) -> Some uri
                             | _ -> None),
                            match List.assoc_opt "name" fields with
                            | Some (Json.String name) -> Some name
                            | _ -> None )
                      | _ -> (None, None)
                    in
                    warn
                      (Printf.sprintf
                         "Failed to convert MCP resource (uri=%s, name=%s): %s"
                         (match uri with Some u -> "Some \"" ^ u ^ "\"" | None -> "None")
                         (match resource_name with
                          | Some n -> "Some \"" ^ n ^ "\""
                          | None -> "None")
                         err);
                    None))
          resources ))
    resources_by_server
let convert_mcp_resource_templates ~serialize ~convert ~warn
    templates_by_server =
  List.map
    (fun (name, templates) ->
      ( name,
        List.filter_map
          (fun template ->
            match serialize template with
            | Error err ->
                warn ("Failed to serialize MCP resource template: " ^ err);
                None
            | Ok value -> (
                match convert value with
                | Ok template -> Some template
                | Error err ->
                    let uri_template, template_name =
                      match value with
                      | Json.Object fields ->
                          ( (match
                               ( List.assoc_opt "uriTemplate" fields,
                                 List.assoc_opt "uri_template" fields )
                             with
                             | Some (Json.String uri), _
                             | _, Some (Json.String uri) -> Some uri
                             | _ -> None),
                            match List.assoc_opt "name" fields with
                            | Some (Json.String name) -> Some name
                            | _ -> None )
                      | _ -> (None, None)
                    in
                    warn
                      (Printf.sprintf
                         "Failed to convert MCP resource template (uri_template=%s, name=%s): %s"
                         (match uri_template with
                          | Some u -> "Some \"" ^ u ^ "\""
                          | None -> "None")
                         (match template_name with
                          | Some n -> "Some \"" ^ n ^ "\""
                          | None -> "None")
                         err);
                    None))
          templates ))
    templates_by_server
let with_lease_request ~with_active_shared_lease ~server_lease
    ~scope operation =
  with_active_shared_lease (fun () ->
      match server_lease with
      | Some lease -> scope lease operation
      | None -> operation ())
