(* Completeness deepening round 3 (appserver line): behavioral 1:1
   transcription of generic-note Partial modules client_tool_catalog,
   tools, resource_client, auth_elicitation, tool_catalog_cache,
   server (codex-mcp, openai/codex 52baeae).  Pure logic, revision/
   cooldown state machines, name normalization and identity rules;
   live MCP connections stay in COVERAGE.md. *)

module J = Codex_json

let trim = String.trim
let is_blank s = trim s = ""

let starts_with prefix s =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let ends_with suffix s =
  let n = String.length suffix and h = String.length s in
  h >= n && String.sub s (h - n) n = suffix

(* ---------- tools.rs ---------- *)

let legacy_mcp_tool_name_prefix = "mcp__"
let mcp_tool_name_delimiter = "__"
let max_tool_name_length = 128
let callable_name_hash_len = 12

type tool_info = {
  server_name : string;
  callable_namespace : string;
  callable_name : string;
  raw_tool_name : string;
  connector_id : string option;
  environment_id : string option;
  meta : J.t option;
}

let tool_meta_field tool key =
  match tool.meta with Some meta -> J.find key meta | None -> None

let tool_requires_explicit_link_id tool =
  match tool_meta_field tool "_codex_apps" with
  | Some routing -> J.bool_field "requires_explicit_link_id" routing = Some true
  | None -> false

let tool_catalog_link_id tool =
  match tool_meta_field tool "link_id" with
  | Some (J.String id) when not (is_blank id) -> Some id
  | _ -> None

let tool_allows_resource_link tool link_id =
  if not (tool_requires_explicit_link_id tool) then
    tool_catalog_link_id tool = link_id
  else
    match link_id with
    | None -> false
    | Some link_id -> (
        match tool_meta_field tool "link_accounts" with
        | Some (J.Array accounts) ->
            List.exists
              (fun account -> J.string_field "link_id" account = Some link_id)
              accounts
        | _ -> false)

let tool_unavailable_to_model_error tool =
  Printf.sprintf "MCP tool `%s/%s` is not available to the model"
    tool.server_name tool.raw_tool_name

let tool_canonical_name tool =
  (tool.callable_namespace, tool.callable_name)

type tool_filter = {
  enabled : string list option;
  disabled : string list;
}

let tool_filter_allows filter tool_name =
  (match filter.enabled with
   | Some enabled -> List.mem tool_name enabled
   | None -> true)
  && not (List.mem tool_name filter.disabled)

let filter_tools tools filter =
  List.filter (fun t -> tool_filter_allows filter t.raw_tool_name) tools

let sha1_hex = Codex_transport.sha1_hex

let callable_name_hash_suffix raw_identity =
  "_" ^ String.sub (sha1_hex raw_identity) 0 callable_name_hash_len

let append_hash_suffix value raw_identity =
  value ^ callable_name_hash_suffix raw_identity

let append_namespace_hash_suffix namespace raw_identity =
  if ends_with mcp_tool_name_delimiter namespace then
    String.sub namespace 0
      (String.length namespace - String.length mcp_tool_name_delimiter)
    ^ callable_name_hash_suffix raw_identity
    ^ mcp_tool_name_delimiter
  else append_hash_suffix namespace raw_identity

let callable_namespace_with_prefix namespace prefix =
  if (not prefix) || starts_with legacy_mcp_tool_name_prefix namespace then
    namespace
  else legacy_mcp_tool_name_prefix ^ namespace

let truncate_name value max_len =
  if String.length value <= max_len then value
  else String.sub value 0 (max 0 max_len)

let fit_callable_parts_with_hash ~namespace ~tool_name ~raw_identity
    ~reserved_len =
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

let unique_callable_parts ~namespace ~tool_name ~raw_identity ~used
    ~reserved_len =
  let model_name = namespace ^ tool_name in
  if
    String.length model_name + reserved_len <= max_tool_name_length
    && not (List.mem model_name !used)
  then (
    used := model_name :: !used;
    (namespace, tool_name))
  else
    let rec attempt n =
      let hash_input =
        if n = 0 then raw_identity
        else raw_identity ^ "\x00" ^ string_of_int n
      in
      let namespace, tool_name =
        fit_callable_parts_with_hash ~namespace ~tool_name
          ~raw_identity:hash_input ~reserved_len
      in
      let model_name = namespace ^ tool_name in
      if List.mem model_name !used then attempt (n + 1)
      else (
        used := model_name :: !used;
        (namespace, tool_name))
    in
    attempt 0

(* normalize_tools_for_model_with_prefix: dedupe exact raw identity,
   environment hash prefix, sanitize, collision hash suffixes for
   namespaces then tools, sort by raw identity, unique-fit to 128. *)
let normalize_tools_for_model tools ~prefix_mcp_tool_names
    ~non_prefixed_servers =
  let seen = ref [] in
  let candidates =
    List.filter_map
      (fun tool ->
        let namespace_server_identity =
          match tool.environment_id with
          | Some environment ->
              J.to_string
                (J.Array [ J.String environment; J.String tool.server_name ])
          | None -> tool.server_name
        in
        let raw_namespace_identity =
          namespace_server_identity ^ "\x00" ^ tool.callable_namespace
          ^ "\x00"
          ^ Option.value tool.connector_id ~default:""
        in
        let raw_tool_identity =
          raw_namespace_identity ^ "\x00" ^ tool.callable_name ^ "\x00"
          ^ tool.raw_tool_name
        in
        if List.mem raw_tool_identity !seen then None
        else (
          seen := raw_tool_identity :: !seen;
          let namespace =
            match tool.environment_id with
            | Some environment ->
                String.sub (sha1_hex environment) 0 callable_name_hash_len
                ^ mcp_tool_name_delimiter ^ tool.callable_namespace
            | None -> tool.callable_namespace
          in
          let callable_namespace =
            callable_namespace_with_prefix
              (Codex_mcp.sanitize_responses_api_tool_name namespace)
              (prefix_mcp_tool_names
              && not (List.mem tool.server_name non_prefixed_servers))
          in
          Some
            ( tool,
              raw_namespace_identity,
              raw_tool_identity,
              callable_namespace,
              Codex_mcp.sanitize_responses_api_tool_name tool.callable_name )))
      tools
  in
  let colliding key_of =
    List.filter_map
      (fun c ->
        let key = key_of c in
        let identities =
          List.sort_uniq compare
            (List.filter_map
               (fun other ->
                 if key_of other = key then Some (let _, ns, _, _, _ = other in ns)
                 else None)
               candidates)
        in
        if List.length identities > 1 then Some key else None)
      candidates
    |> List.sort_uniq compare
  in
  let colliding_namespaces =
    colliding (fun (_, _, _, ns, _) -> ns)
  in
  let candidates =
    List.map
      (fun (tool, raw_ns, raw_tool, ns, name) ->
        let ns =
          if List.mem ns colliding_namespaces then
            append_namespace_hash_suffix ns raw_ns
          else ns
        in
        (tool, raw_ns, raw_tool, ns, name))
      candidates
  in
  let colliding_tools =
    List.filter_map
      (fun (_, _, raw_tool, ns, name) ->
        let identities =
          List.sort_uniq compare
            (List.filter_map
               (fun (_, _, other_raw, other_ns, other_name) ->
                 if other_ns = ns && other_name = name then Some other_raw
                 else None)
               candidates)
        in
        ignore raw_tool;
        if List.length identities > 1 then Some (ns, name) else None)
      candidates
    |> List.sort_uniq compare
  in
  let candidates =
    List.map
      (fun (tool, raw_ns, raw_tool, ns, name) ->
        let name =
          if List.mem (ns, name) colliding_tools then
            append_hash_suffix name raw_tool
          else name
        in
        (tool, raw_ns, raw_tool, ns, name))
      candidates
  in
  let candidates =
    List.sort
      (fun (_, _, a, _, _) (_, _, b, _, _) -> compare a b)
      candidates
  in
  let used = ref [] in
  List.map
    (fun (tool, _, raw_tool, ns, name) ->
      let callable_namespace, callable_name =
        unique_callable_parts ~namespace:ns ~tool_name:name
          ~raw_identity:raw_tool ~used
          ~reserved_len:(String.length mcp_tool_name_delimiter)
      in
      { tool with callable_namespace; callable_name })
    candidates

(* ---------- client_tool_catalog.rs ---------- *)
(* CALL_PERMITS = u32::MAX>>3; notification cooldown 5s; revision
   starts 0, listed_notification_revision starts 0 so initial
   notifications stay pending; explicit refresh bumps revision and
   last_refresh_revision; stale call rejected when a hard refresh
   landed after its snapshot, or revision moved with a different
   catalog (order-insensitive complete-definition compare). *)

let catalog_call_permits = 0x1fffffff (* u32::MAX >> 3 *)
let catalog_notification_cooldown_seconds = 5

type client_catalog = {
  mutable revision : int;
  mutable last_refresh_revision : int;
  mutable listed_notification_revision : int;
  mutable tools : string list;
  mutable live_tools_version : int option;
}

let client_catalog_new ~tools ~live_tools_version =
  {
    revision = 0;
    last_refresh_revision = 0;
    listed_notification_revision = 0;
    tools;
    live_tools_version;
  }

(* Live read: adopt shared publication only when version changed. *)
let client_catalog_adopt_live catalog ~version ~tools =
  match catalog.live_tools_version with
  | Some current when current <> version ->
      catalog.live_tools_version <- Some version;
      catalog.tools <- tools;
      catalog.revision <- catalog.revision + 1;
      true
  | Some _ -> false
  | None -> false

let catalog_notifications_current catalog current =
  catalog.listed_notification_revision = current

type notification_refresh_decision =
  | Refresh_skip_current
  | Refresh_skip_cooldown
  | Refresh_fetch

let catalog_notification_refresh_decide catalog ~current ~now ~retry_after =
  if catalog_notifications_current catalog current then Refresh_skip_current
  else if Option.is_some retry_after && now < Option.get retry_after then
    Refresh_skip_cooldown
  else Refresh_fetch

(* At most two fetch attempts; a notification arriving mid-fetch
   retries once, persistent churn errors and sets cooldown. *)
let catalog_notification_refresh_attempts = 2
let catalog_refresh_changed_error = "MCP tool list changed during catalog refresh"
let catalog_refresh_timeout_error = "MCP tool catalog refresh timed out"

let catalog_publish_notification_refresh catalog ~revision ~tools =
  catalog.tools <- tools;
  catalog.revision <- catalog.revision + 1;
  catalog.listed_notification_revision <- revision

let catalog_publish_explicit_refresh catalog ~tools ~valid =
  if not valid then None
  else (
    catalog.tools <- tools;
    catalog.revision <- catalog.revision + 1;
    catalog.last_refresh_revision <- catalog.revision;
    Some catalog.revision)

let catalogs_match left right =
  left = right
  || (List.length left = List.length right
     && List.sort compare left = List.sort compare right)

let catalog_call_admitted catalog ~expected_revision ~expected_tools =
  not
    (catalog.last_refresh_revision > expected_revision
    || (catalog.revision <> expected_revision
       && not (catalogs_match catalog.tools expected_tools)))

let catalog_revision_key_equal ~same_catalog ~left ~right =
  same_catalog && left = right

(* ---------- resource_client.rs ---------- *)

let codex_apps_mime_is_catalog mime =
  mime = "mcp/plugin" || mime = "mcp/skill"

let codex_apps_resource_list_params ~cursor ~mime_type =
  J.Object
    ((match cursor with
      | Some cursor -> [ ("cursor", J.String cursor) ]
      | None -> [])
    @ [ ("mimeType", J.String mime_type) ])

let resource_unknown_server_error server =
  Printf.sprintf "unknown MCP server '%s'" server

let resource_error_context = function
  | `Serialize_params -> "failed to serialize Codex Apps resource params"
  | `List_failed -> "resources/list failed for `codex_apps`"
  | `Invalid_resources -> "resources/list returned invalid resources"
  | `Unexpected_list -> "resources/list returned an unexpected MCP result"
  | `Events_list_failed -> "events/list request failed"
  | `Unexpected_events -> "events/list returned an unexpected MCP result"
  | `Invalid_events -> "events/list returned invalid event definitions"
  | `Event_stream_failed -> "events/stream request failed"
  | `Serialize_resource -> "failed to serialize MCP resource"
  | `Convert_resource -> "failed to convert MCP resource"
  | `Serialize_content -> "failed to serialize MCP resource content"
  | `Convert_content -> "failed to convert MCP resource content"

let event_stream_params ~name ~arguments ~request_meta =
  J.Object
    ([ ("name", J.String name); ("arguments", arguments) ]
    @ (match request_meta with
       | Some meta -> [ ("_meta", meta) ]
       | None -> []))

(* Notification params gain _meta only when metadata non-empty;
   missing params become an object holding just _meta. *)
let event_notification_params ~params ~metadata_fields =
  if metadata_fields = [] then params
  else
    let fields =
      match params with Some (J.Object fields) -> fields | _ -> []
    in
    Some (J.Object (fields @ [ ("_meta", J.Object metadata_fields) ]))

type event_stream_recv =
  | Event_notification
  | Event_ended (* ok / cancelled / transport closed / dropped *)
  | Event_server_removed
  | Event_error of string

let event_stream_cancel_reason = "event subscription closed"
let event_stream_cancel_timeout_seconds = 30
let event_server_removed_error = "hosted MCP event server was removed"

let resource_cache_key_equal ~same_connection ~left_generation
    ~right_generation =
  same_connection && left_generation = right_generation

let resource_auth_key_equal ~same_generation ~left_server ~right_server
    ~left_available ~right_available =
  same_generation && left_server = right_server
  && left_available = right_available

(* ---------- auth_elicitation.rs ---------- *)

type connector_auth_failure = {
  connector_id : string;
  connector_name : string;
  install_url : string;
  auth_reason : string option;
  link_id : string option;
  error_code : string option;
  error_http_status_code : int option;
  error_action : string option;
}

let auth_failure_string_field meta key =
  match J.string_field key meta with
  | Some value when not (is_blank value) -> Some (trim value)
  | _ -> None

let connector_auth_failure_metadata ~is_error ~meta ~connector_id =
  if is_error <> Some true then None
  else
    match meta with
    | Some meta -> (
        match J.find "_codex_apps" meta with
        | Some apps -> (
            match J.find "connector_auth_failure" apps with
            | Some failure -> (
                if J.bool_field "is_auth_failure" failure <> Some true then
                  None
                else
                  match
                    auth_failure_string_field failure "connector_id"
                  with
                  | Some id when id <> connector_id -> None
                  | _ -> Some failure)
            | None -> None)
        | None -> None)
    | None -> None

let trimmed_nonempty = function
  | Some value when not (is_blank value) -> Some (trim value)
  | _ -> None

let connector_auth_failure_from_tool_result ~is_error ~meta ~connector_id
    ~connector_name ~install_url =
  match trimmed_nonempty connector_id with
  | None -> None
  | Some connector_id -> (
      match connector_auth_failure_metadata ~is_error ~meta ~connector_id with
      | None -> None
      | Some failure -> (
          match install_url with
          | None -> None
          | Some install_url ->
              Some
                {
                  connector_id;
                  connector_name =
                    Option.value (trimmed_nonempty connector_name)
                      ~default:connector_id;
                  install_url;
                  auth_reason =
                    auth_failure_string_field failure "auth_reason";
                  link_id = auth_failure_string_field failure "link_id";
                  error_code =
                    auth_failure_string_field failure "error_code";
                  error_http_status_code =
                    (match J.find "error_http_status_code" failure with
                     | Some value -> J.as_int value
                     | None -> None);
                  error_action =
                    auth_failure_string_field failure "error_action";
                }))

let is_connector_auth_failure ~is_error ~meta ~connector_id =
  match trimmed_nonempty connector_id with
  | None -> false
  | Some connector_id ->
      Option.is_some
        (connector_auth_failure_metadata ~is_error ~meta ~connector_id)

let auth_elicitation_id call_id = "codex_apps_auth_" ^ call_id

let auth_elicitation_message failure =
  match failure.auth_reason with
  | Some "oauth_upgrade_required" ->
      Printf.sprintf
        "Reconnect %s on ChatGPT to grant the permissions needed for this \
         request."
        failure.connector_name
  | Some "reauthentication_required" ->
      Printf.sprintf
        "Reconnect %s on ChatGPT to restore access for this request."
        failure.connector_name
  | Some "missing_link" ->
      Printf.sprintf "Sign in to %s on ChatGPT to use it in Codex."
        failure.connector_name
  | _ ->
      Printf.sprintf "Sign in to %s on ChatGPT to continue."
        failure.connector_name

let build_auth_elicitation ~call_id failure =
  let opt key = function
    | Some value -> [ (key, J.String value) ]
    | None -> []
  in
  let meta =
    J.Object
      [
        ( "_codex_apps",
          J.Object
            [
              ( "connector_auth_failure",
                J.Object
                  ([
                     ("is_auth_failure", J.Bool true);
                     ("connector_id", J.String failure.connector_id);
                     ("connector_name", J.String failure.connector_name);
                     ("install_url", J.String failure.install_url);
                   ]
                  @ opt "auth_reason" failure.auth_reason
                  @ opt "link_id" failure.link_id
                  @ opt "error_code" failure.error_code
                  @ (match failure.error_http_status_code with
                     | Some code -> [ ("error_http_status_code", J.int code) ]
                     | None -> [])
                  @ opt "error_action" failure.error_action) );
            ] );
      ]
  in
  (meta, auth_elicitation_message failure, failure.install_url,
   auth_elicitation_id call_id)

let auth_elicitation_completed_result failure ~meta =
  J.Object
    [
      ( "content",
        J.Array
          [
            J.Object
              [
                ("type", J.String "text");
                ( "text",
                  J.String
                    (Printf.sprintf
                       "Authentication for %s was requested and accepted. \
                        Retry this tool call now."
                       failure.connector_name) );
              ];
          ] );
      ("structuredContent", J.Null);
      ("isError", J.Bool true);
      ("meta", Option.value meta ~default:J.Null);
    ]

(* ---------- tool_catalog_cache.rs ---------- *)
(* LRU capacity 32, TTL 30min; publish only newest generation and
   never when disabled; annotations stripped from cached tools;
   modern discovery invalidates pre-discovery legacy reuse. *)

let tool_catalog_cache_capacity = 32
let tool_catalog_cache_ttl_seconds = 30 * 60

type catalog_cache_entry = {
  mutable snapshot_tools : string list option;
  mutable snapshot_age_seconds : int;
  mutable snapshot_revision_current : int option;
  mutable last_catalog_generation : int;
  mutable last_modern_discovery_generation : int;
  mutable disabled_by_server : bool;
  mutable next_fetch_generation : int;
  mutable optional_deadline : (int * int) option; (* grace, deadline *)
}

let catalog_cache_entry_new () =
  {
    snapshot_tools = None;
    snapshot_age_seconds = 0;
    snapshot_revision_current = None;
    last_catalog_generation = 0;
    last_modern_discovery_generation = 0;
    disabled_by_server = false;
    next_fetch_generation = 0;
    optional_deadline = None;
  }

let catalog_cache_accepts entry ~before_stdio_discovery
    ~track_tool_list_changes =
  if
    before_stdio_discovery
    && entry.last_modern_discovery_generation
       > entry.last_catalog_generation
  then false
  else
    match entry.snapshot_revision_current with
    | None -> not track_tool_list_changes
    | Some current -> current = 0

let catalog_cache_current_revision entry ~before_stdio_discovery
    ~track_tool_list_changes ~accepts_tools =
  match entry.snapshot_tools with
  | None -> None
  | Some tools ->
      if
        (not entry.disabled_by_server)
        && catalog_cache_accepts entry ~before_stdio_discovery
             ~track_tool_list_changes
        && tools <> []
        && entry.snapshot_age_seconds <= tool_catalog_cache_ttl_seconds
        && accepts_tools tools
      then Some entry.last_catalog_generation
      else None

let catalog_cache_has_tools entry ~before_stdio_discovery
    ~track_tool_list_changes =
  Option.is_some
    (catalog_cache_current_revision entry ~before_stdio_discovery
       ~track_tool_list_changes ~accepts_tools:(fun _ -> true))

let catalog_cache_current_or entry ~before_stdio_discovery
    ~track_tool_list_changes ~fallback =
  if
    entry.disabled_by_server
    || (Option.is_some entry.snapshot_tools
       && not
            (catalog_cache_accepts entry ~before_stdio_discovery
               ~track_tool_list_changes))
  then None
  else
    match entry.snapshot_tools with
    | Some tools
      when entry.snapshot_age_seconds <= tool_catalog_cache_ttl_seconds ->
        Some tools
    | _ -> fallback

let catalog_cache_begin_fetch entry =
  entry.next_fetch_generation <- entry.next_fetch_generation + 1;
  entry.next_fetch_generation

let catalog_cache_disable entry =
  entry.disabled_by_server <- true;
  entry.snapshot_tools <- None

let catalog_cache_record_modern_discovery entry ~generation =
  if
    generation
    > max entry.last_catalog_generation
        entry.last_modern_discovery_generation
  then (
    entry.last_modern_discovery_generation <- generation;
    entry.optional_deadline <- None)

let catalog_cache_publish entry ~generation ~tools ~revision_current =
  if entry.disabled_by_server || generation <= entry.last_catalog_generation
  then false
  else (
    entry.last_catalog_generation <- generation;
    entry.optional_deadline <- None;
    entry.snapshot_tools <- Some tools;
    entry.snapshot_age_seconds <- 0;
    entry.snapshot_revision_current <- revision_current;
    true)

let catalog_cache_optional_deadline entry ~before_stdio_discovery
    ~track_tool_list_changes ~default_deadline ~startup_grace =
  if
    entry.disabled_by_server
    || (Option.is_some entry.snapshot_tools
       && catalog_cache_accepts entry ~before_stdio_discovery
            ~track_tool_list_changes
       && entry.snapshot_age_seconds <= tool_catalog_cache_ttl_seconds)
  then default_deadline
  else
    match entry.optional_deadline with
    | Some (grace, deadline) when grace = startup_grace -> deadline
    | _ ->
        entry.optional_deadline <- Some (startup_grace, default_deadline);
        default_deadline

(* Identity eligibility: HTTP helper / oauth / scopes / resource /
   ChatGPT-auth without explicit authorization / stored oauth
   without explicit authorization are uncacheable; stdio remote
   env vars and DiscoverLocalStdio are uncacheable. *)
let catalog_http_cacheable ~has_headers_helper ~has_oauth ~has_scopes
    ~has_oauth_resource ~chatgpt_auth ~explicit_authorization
    ~has_stored_oauth =
  (not has_headers_helper) && (not has_oauth) && (not has_scopes)
  && (not has_oauth_resource)
  && not (chatgpt_auth && not explicit_authorization)
  && not ((not explicit_authorization) && has_stored_oauth)

let catalog_stdio_cacheable ~discover_local_stdio ~has_remote_env_var =
  (not discover_local_stdio) && not has_remote_env_var

(* ---------- server.rs ---------- *)

let credential_policy_fingerprint_label = function
  | `Host_fallback_allowed -> "host-fallback"
  | `Executor_only -> "executor-only"

let referenced_env_vars_for_policy policy names =
  match policy with `Host_fallback_allowed -> names | `Executor_only -> []

let valid_http_header_value value =
  let rec go i =
    i >= String.length value
    ||
    let code = Char.code value.[i] in
    (code = 9 || (code >= 32 && code <> 127)) && go (i + 1)
  in
  go 0

(* Explicit authorization: static header only; bearer env var or
   env headers disqualify (dynamic), value nonblank + valid bytes. *)
let has_explicit_http_authorization ~is_http ~bearer_token_env_var
    ~env_http_headers ~http_headers =
  if not is_http then false
  else if bearer_token_env_var <> None then false
  else if Option.is_some env_http_headers && env_http_headers <> Some [] then
    false
  else
    match http_headers with
    | None -> false
    | Some headers ->
        List.exists
          (fun (name, value) ->
            String.lowercase_ascii name = "authorization"
            && not (is_blank value)
            && valid_http_header_value value)
          headers

let can_discover_local_stdio ~server_name ~is_local_environment
    ~has_runtime_auth_provider ~ema_auth ~stdio_mode_available =
  server_name <> "codex_apps" && is_local_environment
  && not has_runtime_auth_provider && not ema_auth && stdio_mode_available

let stdio_protocol_mode_available ~is_stdio ~version_valid =
  is_stdio && version_valid

let stored_oauth_url_eligible ~has_runtime_auth_provider ~ema_auth
    ~chatgpt_auth ~is_local_environment ~is_http ~has_bearer_env
    ~has_valid_static_authorization ~has_valid_env_authorization =
  (not has_runtime_auth_provider) && (not ema_auth)
  && ((not chatgpt_auth) || is_local_environment)
  && is_http && not has_bearer_env
  && not has_valid_static_authorization
  && not has_valid_env_authorization

let local_stdio_fallback_cwd_applies ~is_local_environment ~stdio_without_cwd
    ~http_with_headers_helper =
  is_local_environment && (stdio_without_cwd || http_with_headers_helper)

let has_fixed_credentials ~has_request_hook ~has_request_auth_provider
    ~has_runtime_auth ~oauth_store_mode ~ema_auth ~transport =
  if
    has_request_hook || has_request_auth_provider || has_runtime_auth
    || ema_auth
    || (match oauth_store_mode with
        | Some mode -> mode <> "disabled"
        | None -> false)
  then false
  else
    match transport with
    | `Stdio env_vars -> env_vars = []
    | `Http (bearer, env_headers_empty, has_helper) ->
        bearer = None && env_headers_empty && not has_helper

let has_fixed_status_credentials ~oauth_store_mode ~requested_store
    ~fixed_for_config =
  (match oauth_store_mode with
   | None -> true
   | Some mode -> mode = requested_store)
  && fixed_for_config

let same_resolved_environment left right =
  match (left, right) with
  | `Some a, `Some b -> a = b (* pointer identity upstream *)
  | `None, `None -> true
  | `Error a, `Error b -> a = b
  | _ -> false

let referenced_environment_variable_names ~transport =
  let names =
    match transport with
    | `Stdio env_vars ->
        List.filter_map
          (fun (name, remote) -> if remote then None else Some name)
          env_vars
    | `Http (bearer, bearer_included, env_header_values) ->
        (match bearer with
         | Some name when bearer_included -> [ name ]
         | _ -> [])
        @ env_header_values
  in
  List.sort_uniq compare names

let mcp_server_origin = function
  | `Stdio -> Some "stdio"
  | `Http origin -> origin

let tool_approval_mode ~per_tool ~default =
  match per_tool with
  | Some mode -> mode
  | None -> Option.value default ~default:"auto"

let transcribed_modules =
  [
    ("codex-mcp/src/client_tool_catalog.rs", 384);
    ("codex-mcp/src/tools.rs", 395);
    ("codex-mcp/src/resource_client.rs", 431);
    ("codex-mcp/src/auth_elicitation.rs", 435);
    ("codex-mcp/src/tool_catalog_cache.rs", 493);
    ("codex-mcp/src/server.rs", 625);
  ]
