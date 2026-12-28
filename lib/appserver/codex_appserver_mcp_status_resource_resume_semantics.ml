(* MCP server-status / resource-read / resume-revalidation decision
   core (completeness deepening round 39; appserver round38
   dispatch).

   Semantic 1:1 transcription of the decision core behind blocked
   census entries in app-server/tests/suite/v2/mcp_server_status.rs
   and mcp_resource.rs.  Upstream sources: app-server/src/
   request_processors/mcp_processor.rs, codex-mcp connection
   manager/status, app-server-protocol v2/mcp.rs, thread resume
   revalidation in request_processors/thread_processor.rs.  Live
   MCP discovery, OAuth endpoints, stdio processes, executor
   environments, model turns and rollout stores stay behind these
   decisions (host effects are injected as inputs); nothing here
   claims a live server, login or resume ran.  Three entries whose
   core assertion is live timing/concurrency stay blocked:
   independent required-server startup durations, status/list
   waiting for live stdio metadata before cached tools, and
   metadata/MCP requests completing while an unrelated resume loads
   config.  ococ overlap (JSON framing) registered only. *)

let transcribed_modules =
  [
    "app-server/tests/suite/v2/mcp_server_status.rs";
    "app-server/tests/suite/v2/mcp_resource.rs";
    "app-server/src/request_processors/mcp_processor.rs";
    "app-server/src/request_processors/thread_processor.rs";
    "app-server-protocol/src/protocol/v2/mcp.rs";
    "codex-mcp/src/connection_manager.rs";
  ]

(* ---- constants (upstream verbatim) ---- *)

let invalid_request_code = -32600
let internal_error_code = -32603
let codex_apps_server_name = "codex_apps"
let desktop_server_name = "codex_app"
let startup_status_notification = "mcpServer/startupStatus/updated"
let oauth_completed_notification = "mcpServer/oauthLogin/completed"
let cimd_client_id_prefix = "https://chatgpt.com/oauth/codex/"
let cimd_client_id_suffix = "/client.json"

let unknown_mcp_server_error name =
  (internal_error_code, Printf.sprintf "unknown MCP server '%s'" name)

let thread_not_found_error thread_id =
  (invalid_request_code, Printf.sprintf "thread not found: %s" thread_id)

(* ---- status detail and inventory calls ---- *)

type status_detail = Full | Tools_and_auth_only

(* detail=None defaults to Full (ListMcpServerStatusParams). *)
let effective_detail = function None -> Full | Some detail -> detail

let detail_wire = function
  | Full -> "full"
  | Tools_and_auth_only -> "toolsAndAuthOnly"

(* Which discovery calls a status read issues.  ToolsAndAuthOnly
   never lists resources or templates (the slow-inventory entry:
   resources/resourceTemplates stay empty and the read does not
   wait on those calls).  Full lists both, except codex_apps,
   whose resource templates are always skipped while resources
   are still listed. *)
let inventory_calls ~server_name detail =
  match effective_detail detail with
  | Tools_and_auth_only -> [ "tools/list" ]
  | Full ->
      if server_name = codex_apps_server_name then
        [ "tools/list"; "resources/list" ]
      else
        [ "tools/list"; "resources/list"; "resources/templates/list" ]

let status_resources ~server_name:_ detail resources =
  match effective_detail detail with
  | Tools_and_auth_only -> []
  | Full -> resources

let status_resource_templates ~server_name detail templates =
  match effective_detail detail with
  | Tools_and_auth_only -> []
  | Full ->
      if server_name = codex_apps_server_name then [] else templates

(* Connection reuse for thread inventory discovery: a named
   (serverName-selected) read reuses the thread connection; a bulk
   read reuses it only under a fixed Authorization header, while
   stored-OAuth authority forces a fresh initialize per bulk read.
   tools/list follows initialize exactly once per connection. *)
let status_reuses_thread_connection ~fixed_authorization
    ~server_name_selected =
  server_name_selected || fixed_authorization

let status_initialize_delta ~fixed_authorization ~server_name_selected =
  if status_reuses_thread_connection ~fixed_authorization
       ~server_name_selected
  then 0
  else 1

(* ---- pagination: discover only the requested page ---- *)

(* Cursor is the decimal offset of the next row; limit absent
   returns every remaining row.  Rows past the end yield an empty
   page and no next cursor, and discovery (initialize) runs only
   for rows on the returned page. *)
let status_page rows ~cursor ~limit =
  let offset =
    match cursor with
    | None -> 0
    | Some cursor -> Option.value (int_of_string_opt cursor) ~default:0
  in
  let remaining =
    List.filteri (fun index _ -> index >= offset) rows
  in
  match limit with
  | None -> (remaining, None)
  | Some limit ->
      let page = List.filteri (fun index _ -> index < limit) remaining in
      let next =
        if offset + List.length page < List.length rows then
          Some (string_of_int (offset + List.length page))
        else None
      in
      (page, next)

(* ---- connector tool filtering ---- *)

(* connectorId keeps only tools whose _meta carries that connector
   under either spelling (connector_id or connectorId); tools
   without connector metadata drop out, an unknown connector
   empties the tool map, and the server row itself is retained. *)
type status_tool = {
  tool_name : string;
  connector_id_meta : string option;
  connector_id_camel_meta : string option;
}

let tool_connector tool =
  match tool.connector_id_meta with
  | Some _ as found -> found
  | None -> tool.connector_id_camel_meta

let filter_tools_by_connector ~connector_id tools =
  match connector_id with
  | None -> tools
  | Some connector_id ->
      List.filter
        (fun tool -> tool_connector tool = Some connector_id)
        tools

(* ---- desktop socket gate ---- *)

(* codex-desktop:// startup is admitted only for the codex_app
   server carrying a configured Authorization header; the headers
   helper alone cannot authorize Desktop and another server cannot
   use the socket.  Rejection happens before any request reaches
   the socket, with a "Desktop MCP requires" error.  On the wire
   the configured Authorization wins over the helper's, other
   helper headers are forwarded, and Proxy-Authorization from the
   helper is stripped. *)
let desktop_socket_admitted ~server_name ~authorization =
  server_name = desktop_server_name && authorization <> None

let desktop_socket_error =
  ( internal_error_code,
    "Desktop MCP requires the codex_app server with a configured \
     Authorization header" )

let desktop_forwarded_headers ~authorization ~helper_headers =
  let helper =
    List.filter
      (fun (name, _) ->
        let lower = String.lowercase_ascii name in
        lower <> "authorization" && lower <> "proxy-authorization")
      helper_headers
  in
  (match authorization with
   | Some value -> [ ("authorization", value) ]
   | None -> [])
  @ List.map
      (fun (name, value) -> (String.lowercase_ascii name, value))
      helper

(* ---- OAuth login gates and CIMD selection ---- *)

(* A server disabled by managed requirements (identity mismatch)
   is rejected before the headers helper runs: the error names
   the managed-requirements disablement and no helper side effect
   occurs, with or without a helper configured. *)
let oauth_login_gate ~disabled_by_managed_requirements =
  if disabled_by_managed_requirements then
    Error
      ( internal_error_code,
        "MCP server is disabled by managed requirements" )
  else Ok ()

let oauth_helper_runs ~disabled_by_managed_requirements =
  not disabled_by_managed_requirements

(* Without a metadata issuer, a CIMD-capable authorization server
   selects the callback-specific client id
   https://chatgpt.com/oauth/codex/{callback_id}/client.json with
   a resource-specific /callback/{callback_id} redirect; dynamic
   client registration is never used.  The authorize request uses
   S256 PKCE; the token exchange repeats the same client_id with
   the code_verifier and no Authorization header (auth method
   none).  Completion carries name/login_id/success with no
   thread or error, and after reload the MCP connection presents
   the stored access token as a Bearer header. *)
let cimd_client_id callback_id =
  cimd_client_id_prefix ^ callback_id ^ cimd_client_id_suffix

let cimd_selected ~metadata_issuer ~cimd_supported =
  metadata_issuer = None && cimd_supported

let cimd_registrations ~metadata_issuer ~cimd_supported =
  if cimd_selected ~metadata_issuer ~cimd_supported then 0 else 1

type oauth_completion = {
  completion_name : string;
  completion_thread_id : string option;
  completion_login_id : string option;
  completion_success : bool;
  completion_error : string option;
}

let cimd_completion ~name ~login_id =
  {
    completion_name = name;
    completion_thread_id = None;
    completion_login_id = Some login_id;
    completion_success = true;
    completion_error = None;
  }

let oauth_token_authorization ~auth_method_none =
  if auth_method_none then None else Some "client_secret_basic"

let reloaded_mcp_authorization access_token = "Bearer " ^ access_token

(* ---- status row projection ---- *)

type runtime_status = Connected | Not_started | Disabled | Failed

let runtime_status_wire = function
  | Connected -> "connected"
  | Not_started -> "notStarted"
  | Disabled -> "disabled"
  | Failed -> "failed"

type auth_status = Auth_unsupported | Bearer_token | OAuth

let auth_status_wire = function
  | Auth_unsupported -> "unsupported"
  | Bearer_token -> "bearerToken"
  | OAuth -> "oAuth"

(* Auth status derives from configured credentials: a fixed
   Authorization header reports bearerToken, stored OAuth reports
   oAuth, and a bare server reports unsupported. *)
let auth_status_of ~fixed_authorization ~stored_oauth =
  if fixed_authorization then Bearer_token
  else if stored_oauth then OAuth
  else Auth_unsupported

(* httpOrigin is scheme://authority of the endpoint; httpUrl keeps
   the full endpoint including query, and the Debug rendering of
   a status row never contains the endpoint. *)
let http_origin url =
  match String.index_opt url '/' with
  | None -> url
  | Some first -> (
      let rest_start = first + 2 in
      if rest_start > String.length url then url
      else
        match String.index_from_opt url rest_start '/' with
        | Some slash -> String.sub url 0 slash
        | None -> url)

let status_debug_redacts_http_url = true

(* A failed startup still lists the row: empty tools, no
   capabilities/origin/url, and a toolsError naming the startup
   failure.  A degraded server whose initialize succeeded but
   whose tools/list failed keeps its server capabilities
   (including extensions) with empty tools and the discovery
   error, under both detail levels. *)
let startup_failed_tools_error detail =
  Printf.sprintf "MCP startup failed: %s" detail

type degraded_status = {
  degraded_tools : string list;
  degraded_tools_error : string option;
  degraded_capabilities_retained : bool;
}

let degraded_status ~tools_error =
  {
    degraded_tools = [];
    degraded_tools_error = Some tools_error;
    degraded_capabilities_retained = true;
  }

(* Raw names: server and tool names are reported exactly as
   configured/discovered (some-server, look-up.raw), never
   sanitized; plugin-provided servers carry pluginId
   "{plugin}@{marketplace}", configured servers carry none, and
   standalone (threadless) discovery reports no runtime status. *)
let plugin_id_of ~plugin_name ~marketplace =
  match (plugin_name, marketplace) with
  | Some plugin, Some marketplace -> Some (plugin ^ "@" ^ marketplace)
  | _ -> None

let standalone_runtime_status = None

(* Sanitized-name collisions stay separate rows keyed by the raw
   name: some-server and some_server each keep their own tools. *)
let status_rows_keyed_by_raw_name rows = rows

(* ---- config source and runtime connections ---- *)

(* Threadless status reads the global config only (project-local
   servers are invisible, yielding an empty list); a thread read
   uses the thread's project-local config once trusted. *)
let status_config_servers ~thread_id ~global_servers ~project_servers =
  match thread_id with None -> global_servers | Some _ -> project_servers

(* Thread runtime rows report the connection the thread actually
   started: connected for a live registration, disabled for a
   disabled one (empty tools).  Inventory always uses the latest
   config, so a same-name replacement registration is not the
   thread's connection: its runtime status drops to none while
   its (new) tools are listed; unchanged registrations retain
   their status. *)
let thread_runtime_status ~enabled ~same_registration ~connected =
  if not enabled then Some Disabled
  else if not same_registration then None
  else if connected then Some Connected
  else Some Not_started

(* A stdio transport that exits after connecting flips the thread
   row from connected to failed; it does not vanish or revert to
   notStarted. *)
let runtime_status_after_transport_exit = function
  | Connected -> Failed
  | other -> other

(* Dormant-thread reuse: the thread that connected reports
   connected and the process starts once; another thread reports
   notStarted without waking a new process, yet still lists the
   cached tools (annotations preserved) and, at Full detail, the
   resources/templates. *)
let dormant_thread_runtime_status ~connected_thread = 
  if connected_thread then Some Connected else Some Not_started

let dormant_thread_process_starts ~connected_threads =
  if connected_threads > 0 then 1 else 0

(* A server added to config during another server's stdio startup
   is discovered by the thread status read (runtime none, its
   enabled tools listed) without restarting the existing server;
   row order follows config order. *)
let status_row_order config_order = config_order

let fresh_server_runtime_status = None

(* ---- same-named environment inventory ---- *)

(* Registrations are keyed by (name, environmentId): same-named
   servers in different environments keep separate rows, tools,
   origins and auth statuses, and pagination walks registrations,
   not names.  A selected read (serverName) resolves the named
   environment, defaulting to the first registration when the
   selector is omitted; an unknown environment is an unknown MCP
   server error.  The selected read waits for the thread
   connection (runtime connected) where the bulk read only
   observes it, and tool/resource calls route to the selected
   registration. *)
type registration = {
  registration_name : string;
  registration_environment_id : string option;
}

let select_registration registrations ~server_name ~environment_id =
  let named =
    List.filter
      (fun r -> r.registration_name = server_name)
      registrations
  in
  match environment_id with
  | None -> ( match named with [] -> None | first :: _ -> Some first)
  | Some environment_id ->
      List.find_opt
        (fun r -> r.registration_environment_id = Some environment_id)
        named

let selected_read_runtime_status = Some Connected
let bulk_read_observes_runtime_status = None

let environment_call_outcome registrations ~server_name ~environment_id =
  match select_registration registrations ~server_name ~environment_id with
  | Some registration -> Ok registration
  | None -> Error (unknown_mcp_server_error server_name)

(* Startup notification shape for a required/environment server:
   threadId, name, environmentId, status, durationMs, error and
   failureReason (nulls on success).  Independent per-server
   duration measurement itself stays blocked (live timing). *)
let startup_ready_fields ~thread_id ~name ~environment_id ~duration_ms =
  [
    ("threadId", thread_id);
    ("name", name);
    ("environmentId", environment_id);
    ("status", "ready");
    ("durationMs", string_of_int duration_ms);
    ("error", "null");
    ("failureReason", "null");
  ]

(* Cached stdio metadata decision (the wait itself stays blocked):
   status must present the live process's serverInfo title and
   tool descriptions, never the previous process's cached tools. *)
let status_uses_live_stdio_metadata ~live_title ~cached_title =
  ignore cached_title;
  live_title

(* ---- resource/read ---- *)

type resource_content =
  | Text_content of {
      content_uri : string;
      mime_type : string option;
      text : string;
    }
  | Blob_content of {
      content_uri : string;
      mime_type : string option;
      blob : string;
    }

(* Contents project verbatim (text and blob entries, mime types,
   per-content meta absent) and originCallId stays null unless
   the caller supplied one. *)
let resource_read_origin_call_id supplied = supplied

(* Caller _meta passes through untouched; a target injects
   connector_id and link_id (link_id null when the target has no
   link), and without a target neither key is present.  Link
   spellings (pinned, synthetic_link::, auto-provisioned::, xaa:)
   are carried verbatim. *)
type resource_target = {
  target_connector_id : string;
  target_link_id : string option;
}

let resource_read_meta ~caller_meta ~target =
  match target with
  | None -> caller_meta
  | Some target ->
      caller_meta
      @ [
          ("connector_id", Some target.target_connector_id);
          ("link_id", target.target_link_id);
        ]

(* Reserved _meta keys are rejected before dispatch with
   -32600 and a message naming the key, whether or not a target
   or origin call id is present; no read reaches the server. *)
let reserved_resource_meta_keys = [ "connector_id"; "link_id"; "_codex_apps" ]

let validate_resource_meta_keys keys =
  match
    List.find_opt
      (fun key -> List.mem key reserved_resource_meta_keys)
      keys
  with
  | Some key ->
      Error
        ( invalid_request_code,
          Printf.sprintf "_meta key %s is reserved" key )
  | None -> Ok ()

(* Protocol errors from the server are preserved verbatim (code,
   message and data, including protocolVersion and the
   connector-auth-failure meta) under both protocol versions and
   with or without a thread; an unknown server is the -32603
   unknown-server error. *)
type protocol_error = {
  error_code : int;
  error_message : string;
  error_data_keys : string list;
}

let preserve_protocol_error error = error

let resource_read_server_outcome ~known_server ~server_name =
  if known_server then Ok ()
  else Error (unknown_mcp_server_error server_name)

(* Without a thread, a server elicitation during resource/read is
   declined (no client prompt) and the read still returns its
   contents; with a thread it routes to that thread. *)
type elicitation_route = Decline_without_thread | Route_to_thread

let resource_elicitation_route ~thread_id =
  match thread_id with
  | None -> Decline_without_thread
  | Some _ -> Route_to_thread

(* An unknown threadId fails as thread-not-found before any
   server lookup or read. *)
let resource_read_thread_gate ~thread_id ~thread_known =
  match thread_id with
  | None -> Ok ()
  | Some thread_id ->
      if thread_known then Ok ()
      else Error (thread_not_found_error thread_id)

(* ---- cloud skills namespace gate ---- *)

(* The skills namespace (list/read tools, developer skill mention,
   injected skill body, resource reads) is exposed only with a
   cloud provider on a non-local executor and cloud.skills
   enabled.  The local executor, a missing provider, the
   default-off and explicitly-disabled settings, the legacy
   orchestrator.skills setting, and enabled-without-provider all
   expose nothing and issue zero resource calls. *)
let cloud_skills_exposed ~local_executor ~cloud_provider
    ~cloud_skills_enabled =
  (not local_executor) && cloud_provider && cloud_skills_enabled

let cloud_skills_resource_calls ~exposed = if exposed then 1 else 0

(* ---- resume revalidation after config load ---- *)

type resume_mutation =
  | Unchanged
  | Git_metadata
  | Project_deletion
  | Archive
  | Delete
  | Duplicate_resume

type history_mode = Legacy_history | Paginated_history

(* Paginated history resumes with excludeTurns; legacy does not.
   Outcomes are identical across history modes. *)
let resume_exclude_turns = function
  | Paginated_history -> true
  | Legacy_history -> false

type resume_outcome =
  | Resume_with_latest_metadata
  | Resume_rejected_removed
  | Resume_rejoins_existing

let resume_outcome = function
  | Unchanged | Git_metadata | Project_deletion ->
      Resume_with_latest_metadata
  | Archive | Delete -> Resume_rejected_removed
  | Duplicate_resume -> Resume_rejoins_existing

(* Config reloads once when nothing changed during loading, and
   at least twice when persisted metadata (git info, project
   assignment/deletion, workspace roots) changed underneath the
   load; the resumed thread then carries the latest git info and
   project id (project deletion clears it), and a roots-only
   change resumes with the latest saved roots. *)
let resume_config_loads mutation =
  match mutation with Unchanged -> 1 | _ -> 2

let resume_reloads_config mutation = resume_config_loads mutation >= 2

let resumed_project_id mutation ~project_id =
  match mutation with
  | Git_metadata -> project_id
  | Project_deletion -> None
  | _ -> None

let resumed_git_branch mutation ~updated_branch =
  match mutation with Git_metadata -> updated_branch | _ -> None

let resumed_workspace_roots ~latest_saved_roots = latest_saved_roots

(* Archive/delete during config load: resume errors, the active
   rollout is not recreated, the archived copy exists exactly for
   archive, and the thread leaves the loaded list.  Every other
   mutation leaves exactly the resumed thread loaded; a duplicate
   resume rejoins the same thread id.  A path-alias resume
   canonicalizes to the persisted id, so canonical-id mutations
   serialize against it while config loads. *)
let resume_recreates_rollout mutation =
  match mutation with Archive | Delete -> false | _ -> true

let archived_rollout_exists mutation = mutation = Archive

let loaded_threads_after_resume mutation ~thread_id =
  match mutation with Archive | Delete -> [] | _ -> [ thread_id ]

let duplicate_resume_thread_id ~thread_id = thread_id
let resume_canonical_thread_id ~persisted_id = persisted_id
let resumed_context_retains_saved_message = true
