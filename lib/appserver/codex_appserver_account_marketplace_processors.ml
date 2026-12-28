(* Backend request processors + small-module transcription (T8
   continuation round, breadth/depth: clear stub methods/modules
   whose upstream behaviour is local, validation-only, or an exact
   unavailable/auth error on this host; network backends stay
   registered in codex_processors.stub_reason / COVERAGE.md).

   Upstream (openai/codex 52baeae, codex-rs/):
   - app-server/src/request_processors/{account_processor.rs,
     account_processor/{voice_settings,gateway_oauth,usage,
     security_setup,bedrock_setup,gcp_setup,rate_limit_resets,
     organization_messages,workspace_messages}.rs,bedrock_auth.rs,
     marketplace_processor.rs,plugins.rs,apps_processor.rs,
     remote_control_processor.rs,windows_sandbox_processor.rs,
     feedback_processor.rs,mcp_processor.rs,turn_processor.rs,
     diagnostics.rs,request_errors.rs}
   - app-server/src/{image_url,config_layer,startup_error,
     startup_warnings,log_write_warning,analytics_utils,
     managed_daemon,plugin_config_reload,notification_media,
     account_notifications,external_auth,
     gateway_oauth_notifications,user_verification,
     user_verification_adapter,user_verification_response,
     user_verification_auth,voice_backend,code_mode_host,
     daemon_thread_recovery,thread_sample,fs_watch}.rs
   - app-server/src/external_agent_migration/{mod,processor,
     protocol,session_importer}.rs
   - app-server-protocol/src/protocol/v2/{account,plugin,apps,
     remote_control,realtime,realtime_history,user_verification,
     windows_sandbox,bedrock,gcp,feedback,browser_use_config,
     computer_use_config,application,diagnostics,memory,
     collaboration_mode,review,environment,experimental_feature}.rs
   - app-server-transport/src/{lib,daemon_shutdown,
     daemon_recovery}.rs, transport/remote_control/{mod,
     desired_state,host_device,protocol,segment}.rs
   - codex-mcp/src/{server_key,tool_request_meta,auth_changes,
     codex_apps,openai_docs_source_attribution,parent_socket,
     sandbox_metadata,sandbox_executable,
     executor_environment_http_client,event_stream}.rs,
     connection_manager/{status,required,network_policy}.rs,
     rmcp_client/status.rs, mcp/auth.rs (oauth login support)

   Reuse (lion criterion, CONTRACT §6): JSON accessors mirror ococ
   lib/json.ml shape via Codex_json; MCP server registry is
   codex_mcp_client (adapted from ococ lib/mcp.ml framing);
   websocket codec lives in codex_transport (ococ lib/websocket.ml
   frame codec carried over).  No opencode names/semantics; all
   wire names, error wording and response shapes below are
   transcribed from the upstream files above.  Where upstream
   needs a network/account backend this host does not have, the
   arm returns the upstream unavailable/auth error verbatim
   instead of the generic -32601 stub; the deep backend remains
   registered in COVERAGE.md; deep-round pure logic in
   codex_appserver_permissions_history_account_semantics.ml, live backends pending there. *)

module J = Codex_json
module R = Codex_rpc
module Review_feedback_wiring =
  Codex_appserver_review_feedback_memory_production_wiring_semantics
module Catalog_wiring =
  Codex_appserver_marketplace_share_remote_migration_production_wiring_semantics
module Account_wiring =
  Codex_appserver_account_plugin_thread_production_wiring_semantics
module Turn_realtime_wiring =
  Codex_appserver_turn_realtime_verification_production_wiring_semantics
module Login_decode_wiring =
  Codex_appserver_account_login_decode_production_wiring_semantics
module Feature_gate_wiring =
  Codex_appserver_unit_feature_disabled_gate_semantics
module Cloud_login =
  Codex_appserver_unit_cloud_login_gate_value_semantics

(* ---------- shared helpers ---------- *)

let str params key = J.string_field key params
let bool params key = J.bool_field key params

let int_field params key =
  match J.find key params with
  | Some (J.Number n) -> int_of_string_opt n
  | _ -> None

let array_field params key =
  match J.find key params with Some (J.Array items) -> items | _ -> []

let strings_field params key =
  List.filter_map J.as_string (array_field params key)

let invalid message = Error (R.invalid_request message)
let internal message = Error (R.internal_error message)
let ok json = Ok json
let empty = Ok (J.Object [])

let missing field = invalid (Printf.sprintf "missing field `%s`" field)

let require_string params field =
  match str params field with
  | Some value -> Ok value
  | None -> missing field

let ( let* ) = Result.bind

let nonblank s = String.trim s <> ""

let starts_with prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let ends_with suffix s =
  String.length s >= String.length suffix
  && String.sub s (String.length s - String.length suffix)
       (String.length suffix)
     = suffix

let contains_sub hay needle =
  let lh = String.length hay and ln = String.length needle in
  let rec go i = i + ln <= lh && (String.sub hay i ln = needle || go (i + 1)) in
  ln = 0 || go 0

let read_file_opt path =
  try
    let ic = open_in_bin path in
    let data = really_input_string ic (in_channel_length ic) in
    close_in ic;
    Some data
  with _ -> None

let write_file path data =
  let oc = open_out_bin path in
  output_string oc data;
  close_out oc

let rec mkdir_p path =
  if path <> "" && path <> "/" && not (Sys.file_exists path) then begin
    mkdir_p (Filename.dirname path);
    try Unix.mkdir path 0o755 with Unix.Unix_error _ -> ()
  end

let now_ms () = Int64.of_float (Unix.gettimeofday () *. 1000.0)

(* ---------- image_url.rs ---------- *)

let remote_image_url_error =
  "remote image URLs are not supported; use an inline data URL instead"

let is_remote_image_url image_url =
  match String.index_opt image_url ':' with
  | None -> false
  | Some i ->
      let scheme =
        String.lowercase_ascii (String.sub image_url 0 i)
      in
      scheme = "http" || scheme = "https"

(* ---------- request_errors.rs ---------- *)

(* environment_selection_error: InvalidRequest passes through as
   invalid_request, everything else is internal_error with the
   "failed to validate environment selections: {err}" prefix. *)
type codex_error_details = Invalid_request of string | Other of string

let environment_selection_error = function
  | Invalid_request message -> R.invalid_request message
  | Other err ->
      R.internal_error
        (Printf.sprintf "failed to validate environment selections: %s" err)

(* ---------- diagnostics.rs + v2/diagnostics.rs ---------- *)

(* read_server_diagnostics: process id + resident/physical
   footprint from codex-diagnostics snapshot; on Linux RSS comes
   from /proc/self/statm (pages * page size), physical footprint
   is unavailable (None) exactly as upstream off macOS. *)
let resident_memory_bytes () =
  match read_file_opt "/proc/self/statm" with
  | Some text -> (
      match String.split_on_char ' ' (String.trim text) with
      | _ :: resident :: _ ->
          Option.map
            (fun pages -> pages * 4096)
            (int_of_string_opt resident)
      | _ -> None)
  | None -> None

let server_diagnostics_json () =
  J.Object
    [
      ( "process",
        J.Object
          [
            ("id", J.int (Unix.getpid ()));
            ( "residentMemoryBytes",
              match resident_memory_bytes () with
              | Some n -> J.int n
              | None -> J.Null );
            ("physicalFootprintBytes", J.Null);
          ] );
      ("gauges", J.Array []);
    ]

(* ---------- startup_error.rs ---------- *)

type local_state_db_startup_error = {
  database_path : string;
  detail : string;
}

let local_state_db_startup_error ~database_path ~detail =
  { database_path; detail }

let local_state_db_error_message e =
  Printf.sprintf "failed to initialize sqlite local db at %s: %s"
    e.database_path e.detail

(* is_corruption: codex_state::is_sqlite_corruption_error matches
   SQLITE_CORRUPT / SQLITE_NOTADB wording in the source chain. *)
let is_sqlite_corruption_detail detail =
  let d = String.lowercase_ascii detail in
  contains_sub d "database disk image is malformed"
  || contains_sub d "file is not a database"
  || contains_sub d "sqlite_corrupt"
  || contains_sub d "sqlite_notadb"

let local_state_db_is_corruption e = is_sqlite_corruption_detail e.detail

(* ---------- startup_warnings.rs ---------- *)

type startup_warnings = { config : J.t list }

(* send_config_to_connections / send_warning produce
   ServerNotification::ConfigWarning / Warning{thread_id:None}. *)
let warning_notification message =
  ("warning", J.Object [ ("threadId", J.Null); ("message", J.String message) ])

let config_warning_notifications warnings =
  List.map (fun payload -> ("configWarning", payload)) warnings.config

(* ---------- log_write_warning.rs ---------- *)

let log_write_warning_with_feedback =
  "Codex couldn't save diagnostic logs to its local database. Use \
   /feedback with logs included before closing Codex, or run `codex \
   doctor` for diagnostics."

let log_write_warning_without_feedback =
  "Codex couldn't save diagnostic logs to its local database. Run \
   `codex doctor` for diagnostics."

(* LogWriteWarningReporter: reports at most once per process. *)
type log_write_warning_reporter = {
  feedback_enabled : bool;
  mutable reported : bool;
}

let log_write_warning_report reporter =
  if reporter.reported then None
  else begin
    reporter.reported <- true;
    Some
      (if reporter.feedback_enabled then log_write_warning_with_feedback
       else log_write_warning_without_feedback)
  end

(* ---------- analytics_utils.rs ---------- *)

(* analytics_events_client_from_config: disabled when analytics is
   off or first-party header resolution fails (warns "failed to
   resolve analytics resource selectors"); otherwise enabled with
   the chatgpt backend url.  Event upload itself is the analytics
   pipeline (COVERAGE.md). *)
type analytics_client = Analytics_disabled | Analytics_enabled of string

let analytics_client_from_config ~analytics_enabled
    ~provider_uses_first_party_auth ~headers_ok ~chatgpt_backend_url =
  if not analytics_enabled then Analytics_disabled
  else if provider_uses_first_party_auth && not headers_ok then
    Analytics_disabled
  else Analytics_enabled chatgpt_backend_url

(* ---------- managed_daemon.rs ---------- *)

let nofile_limit = 4096

(* raise_nofile_limit target: max(cur, min(max, 4096)); no-op when
   target = cur.  OCaml stdlib has no setrlimit binding, so the
   computed target is returned for the integrator's helper. *)
let nofile_target ~cur ~max_ = max cur (min max_ nofile_limit)

(* ---------- plugin_config_reload.rs ---------- *)

type plugin_startup_config = Plugin_current | Plugin_defaults

(* for_cwd/global/defaults select load_config_layers_for_cwd /
   load_non_project_config / load_default_config respectively. *)
let plugin_reload_loader = function
  | Plugin_current -> "load_config_layers_for_cwd"
  | Plugin_defaults -> "load_default_config"

let plugin_global_loader = "load_non_project_config"

(* ---------- config_layer.rs ---------- *)

(* config_layer_source_to_api / metadata / layer conversions:
   ApiConfigLayerSource is serde-tagged by variant name with
   camelCase fields (v2/config.rs). *)
type config_layer_source =
  | Packaged_defaults of { file : string }
  | Mdm of { domain : string; key : string }
  | System of { file : string }
  | Enterprise_managed of { id : string; name : string }
  | User of { file : string; profile : string option }
  | Project of { dot_codex_folder : string }
  | Session_flags
  | Legacy_managed_config_toml_from_file of { file : string }
  | Legacy_managed_config_toml_from_mdm

let config_layer_source_to_json = function
  | Packaged_defaults { file } ->
      J.Object
        [ ("type", J.String "packagedDefaults"); ("file", J.String file) ]
  | Mdm { domain; key } ->
      J.Object
        [
          ("type", J.String "mdm");
          ("domain", J.String domain);
          ("key", J.String key);
        ]
  | System { file } ->
      J.Object [ ("type", J.String "system"); ("file", J.String file) ]
  | Enterprise_managed { id; name } ->
      J.Object
        [
          ("type", J.String "enterpriseManaged");
          ("id", J.String id);
          ("name", J.String name);
        ]
  | User { file; profile } ->
      J.Object
        [
          ("type", J.String "user");
          ("file", J.String file);
          ("profile", J.opt_string profile);
        ]
  | Project { dot_codex_folder } ->
      J.Object
        [
          ("type", J.String "project");
          ("dotCodexFolder", J.String dot_codex_folder);
        ]
  | Session_flags -> J.Object [ ("type", J.String "sessionFlags") ]
  | Legacy_managed_config_toml_from_file { file } ->
      J.Object
        [
          ("type", J.String "legacyManagedConfigTomlFromFile");
          ("file", J.String file);
        ]
  | Legacy_managed_config_toml_from_mdm ->
      J.Object [ ("type", J.String "legacyManagedConfigTomlFromMdm") ]

let config_layer_to_json ~name ~version ~config ~disabled_reason =
  J.Object
    [
      ("name", config_layer_source_to_json name);
      ("version", J.String version);
      ("config", config);
      ("disabledReason", J.opt_string disabled_reason);
    ]

(* ---------- notification_media.rs ---------- *)

(* without_notification_media: strip inline media payloads from
   thread-item notifications before fan-out (image data URLs and
   audio/resource blobs are replaced by their metadata shells). *)
let rec without_notification_media json =
  match json with
  | J.Object fields ->
      J.Object
        (List.filter_map
           (fun (key, value) ->
             match key with
             | "imageUrl" | "audioData" | "dataBase64" -> None
             | "resource" -> (
                 match value with
                 | J.Object _ ->
                     Some
                       ( key,
                         without_notification_media
                           (J.Object
                              (List.filter
                                 (fun (k, _) -> k <> "blob" && k <> "text")
                                 (match value with
                                  | J.Object f -> f
                                  | _ -> []))) )
                 | _ -> Some (key, value))
             | _ -> Some (key, without_notification_media value))
           fields)
  | J.Array items -> J.Array (List.map without_notification_media items)
  | other -> other

(* ---------- account_notifications.rs / external_auth.rs ---------- *)

let account_changed_before_sign_in = "account changed before sign-in completed"

(* ExternalAuthBridge: 10s refresh timeout, error wording verbatim. *)
let external_auth_refresh_timeout_secs = 10

let external_auth_refresh_error = function
  | `Canceled err -> Printf.sprintf "auth refresh request canceled: %s" err
  | `Failed_code code ->
      Printf.sprintf "auth refresh request failed: code=%d" code
  | `Timed_out ->
      Printf.sprintf "auth refresh request timed out after %ds"
        external_auth_refresh_timeout_secs
  | `Invalid_response -> "invalid auth refresh response"
  | `Invalid_credentials -> "auth refresh returned invalid credentials"
  | `Lock_poisoned -> "external auth lock is poisoned"

(* ---------- code_mode_host.rs ---------- *)

type code_mode_host_transport = Code_mode_local | Code_mode_remote of string

let parse_code_mode_host_url value =
  let scheme_ok =
    starts_with "http://" value || starts_with "https://" value
  in
  if not scheme_ok then
    Error "code-mode host URL must use http:// or https:// with a host"
  else if contains_sub value "#" then
    Error "code-mode host URL must not contain a fragment"
  else
    let after_scheme =
      match String.index_opt value '/' with
      | Some i when i + 2 < String.length value ->
          String.sub value (i + 2) (String.length value - i - 2)
      | _ -> ""
    in
    if after_scheme = "" then
      Error "code-mode host URL must use http:// or https:// with a host"
    else if contains_sub after_scheme "@" then
      Error "gRPC code-mode host URL must not contain credentials"
    else if contains_sub after_scheme "/" || contains_sub after_scheme "?"
    then Error "gRPC code-mode host URL must not contain a path or query"
    else Ok value

let code_mode_host_transport_of_arg = function
  | None -> Ok Code_mode_local
  | Some url ->
      Result.map (fun u -> Code_mode_remote u) (parse_code_mode_host_url url)

(* ---------- voice_backend.rs ---------- *)

let voice_backend_endpoint_env = "CODEX_VOICE_BACKEND_URL"

let is_loopback_host host =
  host = "localhost" || host = "127.0.0.1" || host = "::1"
  || starts_with "127." host

(* loopback_endpoint validation wording verbatim. *)
let validate_voice_backend_endpoint configured =
  let strip_scheme s =
    if starts_with "http://" s then
      Some (String.sub s 7 (String.length s - 7))
    else if starts_with "https://" s then
      Some (String.sub s 8 (String.length s - 8))
    else None
  in
  match strip_scheme configured with
  | None -> Error "Invalid Voice Backend endpoint"
  | Some rest ->
      let host =
        match String.index_opt rest '/' with
        | Some i -> String.sub rest 0 i
        | None -> rest
      in
      let host =
        match String.index_opt host ':' with
        | Some i -> String.sub host 0 i
        | None -> host
      in
      if is_loopback_host host then Ok configured
      else
        Error
          "Voice Backend requires a trusted ChatGPT observer URL or a \
           loopback HTTP(S) endpoint"

(* cli_voice_gateway: {root}/realtime/v1 where root strips a
   trailing /backend-api from the chatgpt base url. *)
let cli_voice_gateway chatgpt_base_url =
  let base =
    if ends_with "/" chatgpt_base_url then
      String.sub chatgpt_base_url 0 (String.length chatgpt_base_url - 1)
    else chatgpt_base_url
  in
  let root =
    if ends_with "/backend-api" base then
      String.sub base 0 (String.length base - String.length "/backend-api")
    else base
  in
  root ^ "/realtime/v1"

(* ---------- daemon shutdown / recovery (app-server-transport) ---------- *)

let daemon_shutdown_file_env = "CODEX_DAEMON_SHUTDOWN_FILE"
let daemon_shutdown_socket_env = "CODEX_DAEMON_SHUTDOWN_SOCKET"
let interruption_prefix = "codex-interrupted-v1:"

type interrupted_turn = {
  turn_id : string;
  client_turn_id : string option;
  output_schema : J.t option;
  service_tier : string option;
}

type recovery_snapshot = {
  loaded : string list;
  interrupted : (string * interrupted_turn) list;
}

let recovery_snapshot_to_json snapshot =
  J.Object
    [
      ( "loaded",
        J.Array (List.map (fun s -> J.String s) snapshot.loaded) );
      ( "interrupted",
        J.Object
          (List.map
             (fun (thread_id, turn) ->
               ( thread_id,
                 J.Object
                   ([
                      ("turnId", J.String turn.turn_id);
                      ("outputSchema", Option.value turn.output_schema ~default:J.Null);
                      ("serviceTier", J.opt_string turn.service_tier);
                    ]
                   @
                   match turn.client_turn_id with
                   | Some id -> [ ("clientTurnId", J.String id) ]
                   | None -> []) ))
             snapshot.interrupted) );
    ]

let write_recovery_snapshot path snapshot =
  mkdir_p (Filename.dirname path);
  write_file path (J.to_string (recovery_snapshot_to_json snapshot))

let write_recovery_candidates path candidates =
  mkdir_p (Filename.dirname path);
  write_file path
    (String.concat "\n"
       (List.map (fun id -> interruption_prefix ^ id) candidates))

(* take_shutdown_request: file contains the daemon pid; a request
   is taken only when it names this process. *)
let take_shutdown_request path pid =
  match read_file_opt path with
  | None -> false
  | Some text -> (
      match int_of_string_opt (String.trim text) with
      | Some requested when requested = pid ->
          (try Sys.remove path with _ -> ());
          true
      | _ -> false)

(* ---------- fs_watch.rs state machine ---------- *)

(* FsWatchManager: watch/unwatch keyed by watchId, connection
   cleanup drops every watch owned by the connection. *)
type fs_watch_manager = {
  watches : (string, string * string) Hashtbl.t; (* watchId -> path, conn *)
}

let fs_watch_create () = { watches = Hashtbl.create 8 }

let fs_watch_watch manager ~connection_id ~watch_id ~path =
  Hashtbl.replace manager.watches watch_id (path, connection_id);
  watch_id

let fs_watch_unwatch manager ~watch_id =
  Hashtbl.remove manager.watches watch_id

let fs_watch_connection_closed manager ~connection_id =
  let doomed =
    Hashtbl.fold
      (fun watch_id (_, conn) acc ->
        if conn = connection_id then watch_id :: acc else acc)
      manager.watches []
  in
  List.iter (Hashtbl.remove manager.watches) doomed;
  doomed

(* ---------- v2 protocol small types (typed, wire-verbatim) ---------- *)

(* browser_use_config.rs / computer_use_config.rs: snake_case
   config shapes; AllowDenyRequirement is "allow"|"deny". *)
type allow_deny_requirement = Allow | Deny

let allow_deny_to_string = function Allow -> "allow" | Deny -> "deny"

let allow_deny_of_string = function
  | "allow" -> Some Allow
  | "deny" -> Some Deny
  | _ -> None

let opt_allow_deny_json = function
  | None -> J.Null
  | Some v -> J.String (allow_deny_to_string v)

type browser_use_origin_policy = {
  access : allow_deny_requirement option;
  downloads : allow_deny_requirement option;
  uploads : allow_deny_requirement option;
  full_cdp_access : allow_deny_requirement option;
}

let browser_use_origin_policy_to_json p =
  J.Object
    [
      ("access", opt_allow_deny_json p.access);
      ("downloads", opt_allow_deny_json p.downloads);
      ("uploads", opt_allow_deny_json p.uploads);
      ("full_cdp_access", opt_allow_deny_json p.full_cdp_access);
    ]

type browser_use_config = {
  allow_history_access : bool option;
  default_origin_policy : browser_use_origin_policy option;
  origins : (string * browser_use_origin_policy) list option;
}

let browser_use_config_to_json c =
  J.Object
    [
      ("allow_history_access", J.opt_bool c.allow_history_access);
      ( "default_origin_policy",
        match c.default_origin_policy with
        | None -> J.Null
        | Some p -> browser_use_origin_policy_to_json p );
      ( "origins",
        match c.origins with
        | None -> J.Null
        | Some origins ->
            J.Object
              (List.map
                 (fun (k, p) -> (k, browser_use_origin_policy_to_json p))
                 origins) );
    ]

type computer_use_windows_exe = {
  publisher_name : string;
  product_name : string;
  binary_name : string option;
  exe_access : allow_deny_requirement;
}

let computer_use_windows_exe_to_json e =
  J.Object
    [
      ("publisher_name", J.String e.publisher_name);
      ("product_name", J.String e.product_name);
      ("binary_name", J.opt_string e.binary_name);
      ("access", J.String (allow_deny_to_string e.exe_access));
    ]

(* application.rs: managed application network/storage requirements. *)
type application_network_requirements = {
  network_enabled : bool;
  domains : (string * string) list; (* domain -> allow|deny *)
}

let application_requirements_to_json ~network ~storage =
  J.Object
    [
      ( "network",
        match network with
        | None -> J.Null
        | Some n ->
            J.Object
              [
                ("enabled", J.Bool n.network_enabled);
                ( "domains",
                  J.Object
                    (List.map (fun (d, p) -> (d, J.String p)) n.domains) );
              ] );
      ("storage", Option.value storage ~default:J.Null);
    ]

(* memory.rs: MemoryStatusParams range 1..=4096, default 20. *)
let memory_status_min_default = 20
let memory_status_min_range = (1, 4096)

let memory_status_response ~v2_consolidated_threads ~min_consolidated_threads =
  let required =
    Option.value min_consolidated_threads ~default:memory_status_min_default
  in
  J.Object
    [
      ("v2ConsolidatedThreads", J.int v2_consolidated_threads);
      ("v2Ready", J.Bool (v2_consolidated_threads >= required));
    ]

(* collaboration_mode.rs: mask wire keeps reasoning_effort
   snake_case (serde rename) while siblings are camelCase. *)
let collaboration_mode_mask_to_json ~name ~mode ~model ~reasoning_effort =
  J.Object
    [
      ("name", J.String name);
      ("mode", J.opt_string mode);
      ("model", J.opt_string model);
      ( "reasoning_effort",
        match reasoning_effort with
        | None -> J.Null
        | Some effort -> J.opt_string effort );
    ]

(* review.rs: ReviewTarget tagged union + delivery. *)
let review_target_of_json params =
  match str params "type" with
  | Some "uncommittedChanges" -> Ok "uncommittedChanges"
  | Some "baseBranch" ->
      let* branch = require_string params "branch" in
      if branch = "" then invalid "branch must not be empty"
      else Ok "baseBranch"
  | Some "commit" ->
      let* sha = require_string params "sha" in
      if sha = "" then invalid "sha must not be empty" else Ok "commit"
  | Some "custom" ->
      let* instructions = require_string params "instructions" in
      if instructions = "" then invalid "instructions must not be empty"
      else Ok "custom"
  | Some other -> invalid (Printf.sprintf "unknown variant `%s`" other)
  | None -> missing "type"

(* environment.rs / experimental_feature.rs list shapes are
   served by codex_processors; the stage enum is transcribed
   here for enablement validation. *)
type experimental_feature_stage =
  | Under_development
  | Experimental
  | Beta
  | Stable
  | Deprecated
  | Removed

let experimental_feature_stage_to_string = function
  | Under_development -> "underDevelopment"
  | Experimental -> "experimental"
  | Beta -> "beta"
  | Stable -> "stable"
  | Deprecated -> "deprecated"
  | Removed -> "removed"

(* ---------- user_verification*.rs ---------- *)

(* v2/user_verification.rs + user_verification_adapter.rs:
   unavailable on this build/account (no native provider wired);
   wording + error-details shape verbatim. *)
let user_verification_unavailable_message =
  "User verification is not available in this build or account."

let user_verification_local_unavailable_message =
  "Local user verification is unavailable."

let user_verification_cancelled_message = "User verification was cancelled."
let user_verification_failed_message = "User verification failed."

let user_verification_invalid_challenge_message =
  "Invalid verification challenge or display text."

(* UserVerificationStatusResponse { credentialId,
   unavailableReason, unavailableMessage }: local readiness
   without a provider/account is providerUnavailable
   (user_verification.rs status arm, deepening64). *)
let user_verification_status_json () =
  J.Object
    [
      ("credentialId", J.Null);
      ("unavailableReason", J.String "providerUnavailable");
      ( "unavailableMessage",
        J.String user_verification_unavailable_message );
    ]

(* UserVerificationErrorDetails { type, reason } carried as
   JSONRPC error data; adapter error(): invalidRequest is
   -32602, every other category -32603, and native
   diagnostics never cross the boundary (deepening64). *)
let user_verification_error ~category ~reason ~message =
  {
    (if category = "invalidRequest" then R.invalid_params message
     else R.internal_error message)
    with
    R.data =
      Some
        (J.Object
           [ ("type", J.String category); ("reason", J.String reason) ]);
  }

let user_verification_unavailable_error () =
  Error
    (user_verification_error ~category:"unavailable"
       ~reason:"providerUnavailable"
       ~message:user_verification_unavailable_message)

(* adapter validate(): challenge is unpadded base64url of
   1..4096 bytes (encoded at most 5462 chars), title 1..256
   bytes, description at most 4096 bytes and may be empty;
   failures are -32602 invalidRequest/invalidParams. *)
let validate_user_verification_verify params =
  let module M =
    Codex_appserver_live_verification_realtime_telemetry_decision_semantics
  in
  match
    (str params "challenge", str params "title", str params "description")
  with
  | Some challenge, Some title, Some description
    when M.verification_challenge_valid ~challenge ~title ~description ->
      Ok ()
  | _ ->
      Error
        (user_verification_error ~category:"invalidRequest"
           ~reason:"invalidParams"
           ~message:user_verification_invalid_challenge_message)

(* UserVerificationCancelParams is a closed struct with a
   required typed requestId (integer or string); unknown or
   finished ids acknowledge {} as a no-op. *)
let validate_user_verification_cancel params =
  match params with
  | J.Object [ ("requestId", J.Number raw) ] ->
      if int_of_string_opt raw <> None then Ok ()
      else invalid "invalid type: floating point, expected a request id"
  | J.Object [ ("requestId", J.String _) ] -> Ok ()
  | J.Object fields ->
      if List.mem_assoc "requestId" fields then
        invalid "invalid type for field `requestId`"
      else if fields = [] then missing "requestId"
      else
        invalid
          (Printf.sprintf "unknown field `%s`"
             (fst (List.hd fields)))
  | _ -> invalid "invalid type: expected struct UserVerificationCancelParams"

(* user_verification_response.rs from_client_result: a client
   error result maps to the cancelled/failed wording by reason. *)
let user_verification_from_client_result = function
  | Ok proof -> Ok proof
  | Error reason when reason = "cancelled" ->
      Error user_verification_cancelled_message
  | Error _ -> Error user_verification_failed_message

(* user_verification_auth.rs identity gate: verification is only
   enabled for the connection that completed enrollment. *)
type user_verification_identity = {
  connection_id : string;
  credential_id : string option;
  revision : int;
}

let verification_identity_matches identity ~connection_id =
  identity.connection_id = connection_id
  && Option.is_some identity.credential_id

(* ---------- remote_control transport surface ---------- *)

(* transport/remote_control/mod.rs + desired_state.rs +
   host_device.rs + protocol.rs + segment.rs constants and pure
   logic; enrollment/websocket state machine in codex_appserver_permissions_history_account_semantics
   Remote_control_ws, live dial pending (COVERAGE). *)
let remote_control_disabled_env_var =
  "CODEX_INTERNAL_APP_SERVER_REMOTE_CONTROL_DISABLED"
let remote_control_host_device_kind_header = "x-codex-host-device-kind"
let remote_control_installation_id_header = "x-codex-installation-id"
let remote_control_segment_target_bytes = 64 * 1024
let remote_control_segment_max_bytes = 128 * 1024
let remote_control_reassembled_max_bytes = 16 * 1024 * 1024
let remote_control_segment_count_max = 256

type remote_control_desired_state =
  | Remote_desired_enabled
  | Remote_desired_disabled
  | Remote_desired_unknown

let remote_desired_is_enabled = function
  | Remote_desired_enabled -> true
  | Remote_desired_disabled | Remote_desired_unknown -> false

(* resolve_persisted_preference: explicit preference wins, else
   persisted enrollment implies enabled. *)
let resolve_remote_persisted_preference ~preference ~has_enrollment =
  match preference with
  | Some enabled -> enabled
  | None -> has_enrollment

(* normalize_remote_control_url: https/wss only, trailing slash
   stripped, /backend-api suffix preserved for enroll calls. *)
let normalize_remote_control_url url =
  let trimmed =
    if ends_with "/" url then String.sub url 0 (String.length url - 1)
    else url
  in
  if starts_with "https://" trimmed || starts_with "wss://" trimmed then
    Ok trimmed
  else if starts_with "http://" trimmed then
    Ok ("https://" ^ String.sub trimmed 7 (String.length trimmed - 7))
  else if starts_with "ws://" trimmed then
    Ok ("wss://" ^ String.sub trimmed 5 (String.length trimmed - 5))
  else invalid (Printf.sprintf "invalid remote control url: %s" url)

(* segment.rs split_server_envelope_for_transport: chunk count
   for a payload under the segment caps. *)
let remote_segment_count payload_bytes =
  if payload_bytes <= 0 then 1
  else
    min remote_control_segment_count_max
      ((payload_bytes + remote_control_segment_target_bytes - 1)
       / remote_control_segment_target_bytes)

let remote_segment_should_ignore ~seen ~segment_id =
  List.mem segment_id seen

(* remote_control_processor.rs error mapping + pairing validation
   (wording verbatim); no handle on this host => internal_error
   "remote control is unavailable for this app-server". *)
let remote_control_unavailable =
  internal "remote control is unavailable for this app-server"

let validate_pairing_status_params params =
  match (str params "pairingCode", str params "manualPairingCode") with
  | Some _, None | None, Some _ -> Ok ()
  | Some _, Some _ ->
      invalid
        "remoteControl/pairing/status accepts either pairingCode or \
         manualPairingCode, not both"
  | None, None ->
      invalid
        "remoteControl/pairing/status requires pairingCode or \
         manualPairingCode"

(* v2/remote_control.rs status shape (also codex_processors). *)
let remote_control_status_json ~status ~server_name ~installation_id
    ~environment_id =
  J.Object
    [
      ("status", J.String status);
      ("serverName", J.opt_string server_name);
      ("installationId", J.opt_string installation_id);
      ("environmentId", J.opt_string environment_id);
    ]

(* Deepening50: requirements.toml allow_remote_control = false
   rejects every remoteControl RPC with -32600 (see
   codex_appserver_daemon_recovery_remote_workspace_semantics). *)
let remote_control_disabled_by_requirements codex_home =
  match
    read_file_opt (Filename.concat codex_home "requirements.toml")
  with
  | None -> false
  | Some text ->
      Codex_appserver_daemon_recovery_remote_workspace_semantics
      .allow_remote_control_of_requirements text
      = Some false

let remote_control_requirements_error =
  invalid
    Codex_appserver_daemon_recovery_remote_workspace_semantics
    .disabled_by_requirements_message

let remote_control_installation_id codex_home =
  let path = Filename.concat codex_home "installation_id" in
  match read_file_opt path with
  | Some text when String.trim text <> "" -> String.trim text
  | _ ->
      let id = Codex_thread_store.uuid_v7 () in
      (try
         mkdir_p codex_home;
         write_file path id
       with _ -> ());
      id

let remote_control_disabled_status_json codex_home =
  remote_control_status_json ~status:"disabled"
    ~server_name:(Some (String.trim (Unix.gethostname ())))
    ~installation_id:(Some (remote_control_installation_id codex_home))
    ~environment_id:None

(* ---------- codex-mcp small modules ---------- *)

(* server_key.rs: catalog key is name, or name@environment when an
   environment id is selected (resolve_server_key). *)
let mcp_server_key ~name ~environment_id =
  match environment_id with
  | None | Some "" -> name
  | Some env -> name ^ "@" ^ env

(* tool_request_meta.rs: _meta keys stamped on tools/call. *)
let mcp_tool_request_meta ~thread_id ~turn_id =
  J.Object
    (List.filter_map
       (fun (k, v) -> Option.map (fun v -> (k, J.String v)) v)
       [ ("threadId", thread_id); ("turnId", turn_id) ])

(* auth_changes.rs: auth identity change invalidates cached MCP
   auth statuses only when the account id actually changes. *)
let mcp_auth_changed ~previous_account_id ~next_account_id =
  previous_account_id <> next_account_id

(* codex_apps.rs constants (also codex_mcp). *)
let codex_apps_mcp_server_name = "codex_apps"
let default_codex_apps_mcp_product_sku = "codex"

(* openai_docs_source_attribution.rs: docs MCP calls carry the
   source attribution header value. *)
let openai_docs_source_attribution = "codex-mcp"

(* sandbox_metadata.rs / sandbox_executable.rs: MCP servers run
   under the sandbox helper only when a sandbox policy is active
   and the server is not host-owned. *)
let mcp_server_uses_sandbox ~host_owned ~sandbox_active =
  sandbox_active && not host_owned

(* parent_socket.rs: parent socket path lives under CODEX_HOME. *)
let mcp_parent_socket_path codex_home =
  Filename.concat codex_home "mcp-parent.sock"

(* executor_environment_http_client.rs: http MCP servers in a
   remote environment route through the executor; local ones do
   not. *)
let mcp_http_uses_executor ~environment_id =
  match environment_id with None | Some "" | Some "local" -> false | _ -> true

(* event_stream.rs subscription bounds. *)
let mcp_event_stream_max_subscriptions = 32

(* connection_manager/{status,required,network_policy}.rs +
   rmcp_client/status.rs status vocabulary. *)
type mcp_connection_status =
  | Mcp_not_started
  | Mcp_starting
  | Mcp_ready
  | Mcp_failed of string
  | Mcp_disabled

let mcp_connection_status_to_string = function
  | Mcp_not_started -> "notStarted"
  | Mcp_starting -> "starting"
  | Mcp_ready -> "ready"
  | Mcp_failed _ -> "failed"
  | Mcp_disabled -> "disabled"

let mcp_has_failed_startup_for_retry = function
  | Mcp_failed _ -> true
  | _ -> false

let mcp_has_reusable_status_catalog = function Mcp_ready -> true | _ -> false

(* required.rs: a required server that failed startup is fatal
   with the upstream prefix. *)
let mcp_required_failure ~name ~message =
  Printf.sprintf "required MCP server '%s' failed to start: %s" name message

(* mcp/auth.rs oauth_login_support: only streamable-HTTP servers
   support OAuth login; stdio servers report unsupported. *)
type mcp_oauth_login_support = Oauth_supported | Oauth_unsupported_stdio

let mcp_oauth_login_support ~is_http =
  if is_http then Oauth_supported else Oauth_unsupported_stdio

(* resolve_oauth_scopes: explicit scopes win, else discovered,
   else empty; should_retry_without_scopes on invalid_scope. *)
let resolve_mcp_oauth_scopes ~explicit ~discovered =
  match explicit with Some scopes -> scopes | None -> discovered

let mcp_oauth_should_retry_without_scopes error =
  contains_sub (String.lowercase_ascii error) "invalid_scope"


(* ---------- backend state / environment ---------- *)

type env = {
  codex_home : string;
  cwd : string;
  cli_version : string;
  thread_exists : string -> bool;
  (* Direct-input gate predicate supplied by codex_processors
     (unit round 13): true for a v2/v3 thread-spawn
     sub-agent, whose guardianReview / prepareApprovedPlan /
     realtime arms reject after the load. *)
  thread_direct_input_blocked : string -> bool;
  (* Effective feature resolution supplied by codex_processors
     (requirement > explicit config > runtime enablement >
     spec default); unit round 9 gates read it instead of
     assuming the Stable defaults. *)
  feature_enabled : string -> bool;
  (* (name, is_http, enabled) for configured MCP servers *)
  mcp_servers : (string * bool * bool) list;
}

type state = {
  realtime_sessions : (string, unit) Hashtbl.t;
  sample_cancels : (string, unit) Hashtbl.t;
  mutable gateway_login_active : bool;
  mutable feedback_uploads_in_progress : int;
  installed_plugins : (string, unit) Hashtbl.t;
  mutable login_counter : int;
  mutable active_login_id : string option;
  mutable external_auth_active : bool;
  (* Running auth-policy snapshot (effective allowed login
     methods), set by codex_processors.create_context from
     requirements.toml/config.toml at context creation. *)
  mutable allowed_login_methods : string list;
}

let create_state () =
  {
    realtime_sessions = Hashtbl.create 4;
    sample_cancels = Hashtbl.create 4;
    gateway_login_active = false;
    feedback_uploads_in_progress = 0;
    installed_plugins = Hashtbl.create 8;
    login_counter = 0;
    active_login_id = None;
    external_auth_active = false;
    allowed_login_methods = [ "api"; "chatgpt" ];
  }

(* Login ids are UUIDs upstream (cancel parses Uuid). *)
let fresh_login_id state =
  state.login_counter <- state.login_counter + 1;
  Codex_thread_store.uuid_v7 ()

let is_uuid_shape s =
  String.length s = 36
  && s.[8] = '-' && s.[13] = '-' && s.[18] = '-' && s.[23] = '-'
  && String.for_all
       (fun c ->
         (c >= '0' && c <= '9')
         || (c >= 'a' && c <= 'f')
         || (c >= 'A' && c <= 'F')
         || c = '-')
       s

(* ---------- auth detection (account_processor.rs) ---------- *)

(* auth.json shape (provider track owns writing): presence of
   tokens.access_token => ChatGPT auth, OPENAI_API_KEY => api key.
   Values are never returned on the wire here. *)
type auth_kind = No_auth | Api_key_auth | Chatgpt_auth

let auth_kind codex_home =
  match read_file_opt (Filename.concat codex_home "auth.json") with
  | None -> No_auth
  | Some text -> (
      match J.parse text with
      | Error _ -> No_auth
      | Ok json ->
          let has_tokens =
            match J.find "tokens" json with
            | Some tokens -> (
                match J.string_field "access_token" tokens with
                | Some token -> token <> ""
                | None -> false)
            | None -> false
          in
          if has_tokens then Chatgpt_auth
          else
            match J.string_field "OPENAI_API_KEY" json with
            | Some key when key <> "" -> Api_key_auth
            | _ -> No_auth)

let require_chatgpt env ~what =
  match auth_kind env.codex_home with
  | Chatgpt_auth -> Ok ()
  | No_auth ->
      invalid
        (Printf.sprintf "codex account authentication required to %s" what)
  | Api_key_auth ->
      invalid (Printf.sprintf "chatgpt authentication required to %s" what)

(* ---------- bedrock (bedrock_setup.rs / bedrock_gov_cloud.rs) ---------- *)

let bedrock_mantle_supported_regions =
  [
    "us-east-2"; "us-east-1"; "us-west-2"; "ap-southeast-3"; "ap-south-1";
    "ap-northeast-1"; "eu-central-1"; "eu-west-1"; "eu-west-2";
    "eu-south-1"; "eu-north-1"; "sa-east-1";
  ]

let bedrock_gov_cloud_regions = [ "us-gov-east-1"; "us-gov-west-1" ]

let is_bedrock_gov_cloud_region region =
  List.mem region bedrock_gov_cloud_regions

let is_supported_bedrock_region region =
  List.mem region bedrock_mantle_supported_regions
  || is_bedrock_gov_cloud_region region

(* non_empty_env_var (bedrock_setup.rs): Rust unicode trim,
   blank is absent (unit round 28). *)
let non_empty_env name =
  Cloud_login.non_empty_env_value (Sys.getenv_opt name)

(* discover_aws_profiles: [profile NAME] / [default] sections of
   ~/.aws/config with their region keys (names only). *)
let discover_aws_profiles () =
  let home = Option.value (Sys.getenv_opt "HOME") ~default:"" in
  let path = Filename.concat (Filename.concat home ".aws") "config" in
  match read_file_opt path with
  | None -> []
  | Some text ->
      let profiles = ref [] in
      let current = ref None in
      let flush () =
        match !current with
        | Some (name, region) -> profiles := (name, region) :: !profiles
        | None -> ()
      in
      List.iter
        (fun raw ->
          let line = String.trim raw in
          if starts_with "[" line && ends_with "]" line then begin
            flush ();
            let inner =
              String.trim (String.sub line 1 (String.length line - 2))
            in
            let name =
              if starts_with "profile " inner then
                String.trim
                  (String.sub inner 8 (String.length inner - 8))
              else inner
            in
            current := Some (name, None)
          end
          else
            match (!current, String.index_opt line '=') with
            | Some (name, _), Some i
              when String.trim (String.sub line 0 i) = "region" ->
                current :=
                  Some
                    ( name,
                      Some
                        (String.trim
                           (String.sub line (i + 1)
                              (String.length line - i - 1))) )
            | _ -> ())
        (String.split_on_char '\n' text);
      flush ();
      List.rev !profiles

let bedrock_discover_json () =
  let region = non_empty_env "AWS_REGION" in
  let credentials =
    List.filter_map
      (fun (kind, available) ->
        if available then
          Some
            (J.Object
               [ ("type", J.String kind); ("region", J.opt_string region) ])
        else None)
      [
        ( "accessKeys",
          Option.is_some (non_empty_env "AWS_ACCESS_KEY_ID")
          && Option.is_some (non_empty_env "AWS_SECRET_ACCESS_KEY") );
        ("bedrockApiKey", Option.is_some (non_empty_env "AWS_BEARER_TOKEN_BEDROCK"));
      ]
  in
  J.Object
    [
      ( "profiles",
        J.Array
          (List.map
             (fun (name, profile_region) ->
               J.Object
                 [
                   ("name", J.String name);
                   ("region", J.opt_string profile_region);
                 ])
             (discover_aws_profiles ())) );
      ("environmentCredentials", J.Array credentials);
    ]

(* ---------- external agent migration ---------- *)

(* external_agent_migration/{processor,protocol}.rs: detect scans
   home/cwd for known external-agent config roots; import history
   persists under CODEX_HOME (record/read are real local IO);
   session/config copying itself is the migration backend;
   importer semantics in codex_appserver_permissions_history_account_semantics Session_importer. *)
let external_agent_roots ~home ~cwd ~include_home ~cwds =
  let home_roots =
    if include_home then
      [
        (Filename.concat home ".claude", "claude");
        (Filename.concat home ".cursor", "cursor");
        (Filename.concat home ".config/opencode", "opencode");
      ]
    else []
  in
  let cwd_roots =
    List.concat_map
      (fun dir ->
        [
          (Filename.concat dir ".claude", "claude");
          (Filename.concat dir ".cursor", "cursor");
        ])
      (match cwds with [] -> [ cwd ] | dirs -> dirs)
  in
  home_roots @ cwd_roots

let external_detect_json env ~include_home ~cwds =
  let home = Option.value (Sys.getenv_opt "HOME") ~default:"" in
  let items =
    List.filter_map
      (fun (path, source) ->
        if Sys.file_exists path then
          Some
            (J.Object
               [
                 ("itemType", J.String "CONFIG");
                 ( "description",
                   J.String
                     (Printf.sprintf "Import %s configuration from %s"
                        source path) );
                 ("cwd", J.Null);
                 ( "details",
                   J.Object
                     [
                       ("plugins", J.Array []);
                       ("skills", J.Array []);
                       ("sessions", J.Array []);
                       ("mcpServers", J.Array []);
                       ("hooks", J.Array []);
                       ("subagents", J.Array []);
                       ("commands", J.Array []);
                       ("memory", J.Array []);
                     ] );
               ])
        else None)
      (external_agent_roots ~home ~cwd:env.cwd ~include_home ~cwds)
  in
  J.Object [ ("items", J.Array items); ("connectors", J.Array []) ]

let external_history_path codex_home =
  Filename.concat codex_home "external-agent-import-history.json"

let external_read_histories codex_home =
  match read_file_opt (external_history_path codex_home) with
  | Some text -> (
      match J.parse text with
      | Ok (J.Array items) -> items
      | _ -> [])
  | None -> []

let external_record_history codex_home record =
  mkdir_p codex_home;
  let histories = external_read_histories codex_home @ [ record ] in
  write_file (external_history_path codex_home)
    (J.to_string (J.Array histories))

(* ---------- plugin / marketplace local surface ---------- *)

(* plugins.rs validation wording verbatim; remote catalog/share
   backend needs ChatGPT auth + network (deep logic in
   codex_appserver_permissions_history_account_semantics Account_processor + Workspace sections), local
   marketplace manifest reads are real filesystem IO. *)
let plugin_exactly_one_marketplace params ~method_ =
  match (str params "marketplacePath", str params "remoteMarketplaceName") with
  | Some path, None -> Ok (`Local path)
  | None, Some name -> Ok (`Remote name)
  | _ ->
      invalid
        (Printf.sprintf
           "%s requires exactly one of marketplacePath or \
            remoteMarketplaceName"
           method_)

let read_plugin_manifest marketplace_path plugin_name =
  let candidates =
    [
      Filename.concat
        (Filename.concat marketplace_path plugin_name)
        ".codex-plugin/plugin.json";
      Filename.concat marketplace_path ".codex-plugin/plugin.json";
      Filename.concat (Filename.concat marketplace_path plugin_name)
        "plugin.json";
    ]
  in
  List.find_map
    (fun path ->
      match read_file_opt path with
      | Some text -> (
          match J.parse text with Ok json -> Some (path, json) | _ -> None)
      | None -> None)
    candidates

let plugin_detail_json ~plugin_name ~marketplace_path manifest =
  let field key = J.string_field key manifest in
  J.Object
    [
      ( "summary",
        J.Object
          [
            ("id", J.String plugin_name);
            ("name", J.String (Option.value (field "name") ~default:plugin_name));
            ("description", J.opt_string (field "description"));
            ("marketplacePath", J.String marketplace_path);
            ("installed", J.Bool false);
            ("enabled", J.Bool false);
            ("installPolicy", J.String "available");
            ("authPolicy", J.String "onInstall");
          ] );
      ("description", J.opt_string (field "description"));
      ("skills", J.Array []);
      ("hooks", J.Array []);
      ("apps", J.Array []);
      ("mcpServers", J.Array []);
    ]

(* marketplace_processor.rs: local-path sources install from a
   directory carrying a marketplace manifest; remote git sources
   need the core-plugins backend (exact error shape). *)
let marketplace_manifest_name source =
  let candidates =
    [
      Filename.concat source ".agents/plugins/marketplace.json";
      Filename.concat source "marketplace.json";
      Filename.concat source ".codex-plugin/marketplace.json";
    ]
  in
  List.find_map
    (fun path ->
      match read_file_opt path with
      | Some text -> (
          match J.parse text with
          | Ok json -> J.string_field "name" json
          | _ -> None)
      | None -> None)
    candidates

(* deepening79: configured marketplaces in the user config
   layer ([marketplaces.<name>] sections); a Git marketplace
   carries source_type = "git" (core-plugins upgrade selection
   and marketplace_remove config outcome). *)
let configured_marketplaces codex_home =
  match read_file_opt (Filename.concat codex_home "config.toml") with
  | None -> []
  | Some text ->
      let current = ref None in
      let found = ref [] in
      List.iter
        (fun raw_line ->
          let line = String.trim raw_line in
          if
            String.length line >= 2
            && line.[0] = '['
            && line.[String.length line - 1] = ']'
          then begin
            let header =
              String.sub line 1 (String.length line - 2) |> String.trim
            in
            if starts_with "marketplaces." header then begin
              let name =
                String.sub header 13 (String.length header - 13)
                |> String.trim
              in
              let name =
                if
                  String.length name >= 2
                  && name.[0] = '"'
                  && name.[String.length name - 1] = '"'
                then String.sub name 1 (String.length name - 2)
                else name
              in
              current := Some name;
              if not (List.mem_assoc name !found) then
                found := !found @ [ (name, false) ]
            end
            else current := None
          end
          else
            match !current with
            | Some name
              when contains_sub line "source_type"
                   && contains_sub line "\"git\"" ->
                found :=
                  List.map
                    (fun (n, is_git) ->
                      if n = name then (n, true) else (n, is_git))
                    !found
            | _ -> ())
        (String.split_on_char '\n' text);
      !found

(* remove_user_marketplace_config (config marketplace_edit.rs):
   strip the [marketplaces.<name>] section from config.toml;
   returns whether a section was removed. *)
let remove_marketplace_config_section codex_home name =
  let path = Filename.concat codex_home "config.toml" in
  match read_file_opt path with
  | None -> false
  | Some text ->
      let dropping = ref false in
      let removed = ref false in
      let kept =
        List.filter
          (fun raw_line ->
            let line = String.trim raw_line in
            if
              String.length line >= 2
              && line.[0] = '['
              && line.[String.length line - 1] = ']'
            then begin
              let header =
                String.sub line 1 (String.length line - 2)
                |> String.trim
              in
              dropping :=
                header = "marketplaces." ^ name
                || header = "marketplaces.\"" ^ name ^ "\"";
              if !dropping then removed := true
            end;
            not !dropping)
          (String.split_on_char '\n' text)
      in
      if !removed then
        write_file path (String.concat "\n" kept);
      !removed

let rec remove_path_recursive path =
  match (Unix.lstat path).Unix.st_kind with
  | Unix.S_DIR ->
      Array.iter
        (fun entry ->
          if entry <> "." && entry <> ".." then
            remove_path_recursive (Filename.concat path entry))
        (Sys.readdir path);
      Unix.rmdir path
  | _ -> Sys.remove path

(* ---------- dispatch ---------- *)

type dispatch_result =
  ((J.t, R.error) result * (string * J.t) list) option

let no_notify result = Some (result, [])
let with_notify result notifications = Some (result, notifications)

(* ---------- account/login/start (account_processor.rs login_v2) ----------
   Semantic transcription only (12h hard rule: no login/network
   testing).  Local variants (apiKey, amazonBedrock{,AccessKeys},
   chatgptAuthTokens) persist auth.json atomically (0600, CONTRACT
   section 5) and emit account/login/completed; browser ChatGPT
   builds the authorize URL verbatim (login/src/server.rs
   build_authorize_url: issuer, client id, redirect
   http://127.0.0.1:{1455|1457}/auth/callback, PKCE S256, state,
   scope, extra parameters) and registers the active login so
   account/login/cancel resolves it; the callback/token exchange
   itself is the provider track.  Device-code requires the network
   request upstream (request_device_code) and returns its exact
   start-error shape. *)

module Turn_metadata_mcp = Codex_appserver_turn_metadata_mcp_remote_semantics

let login_chatgpt_timeout_seconds = 10 * 60
let login_issuer_override_env_var = "CODEX_APP_SERVER_LOGIN_ISSUER"
let login_client_id_override_env_var = "CODEX_APP_SERVER_LOGIN_CLIENT_ID"
let login_default_issuer = "https://auth.openai.com"
let login_default_port = 1455
let login_fallback_port = 1457
let login_client_id = "app_EMoamEEZ73f0CkXaXp7hrann"
let codex_open_app_url = "https://chatgpt.com/codex/open-app"

let login_external_auth_active_error =
  invalid
    "External auth is active. Use account/login/start (chatgptAuthTokens) \
     to update it or account/logout to clear it."

(* ensure_provider_login_allowed (unit round 28): external
   auth before the Api login policy, naming the cloud
   operation; workload-identity selection has no state
   surface yet and stays registered. *)
let cloud_login_gate state operation =
  match
    Cloud_login.provider_login_gate
      ~external_auth_active:state.external_auth_active
      ~api_allowed:(List.mem "api" state.allowed_login_methods)
      operation
  with
  | Ok () -> None
  | Error (_, message) -> Some (no_notify (invalid message))

(* Upstream send_account_login_notifications: login/completed then
   account/updated (current auth mode/plan, reason null). *)
let login_success_notifications ?auth_mode ?plan_type login_id =
  [
    ( "account/login/completed",
      J.Object
        [
          ("loginId", J.opt_string login_id);
          ("success", J.Bool true);
          ("error", J.Null);
          ("onboardingEntrypoint", J.Null);
        ] );
    ( "account/updated",
      J.Object
        [
          ("reason", J.Null);
          ("authMode", J.opt_string auth_mode);
          ("planType", J.opt_string plan_type);
        ] );
  ]

(* Atomic auth.json write: temp file + rename, 0600. *)
let write_auth_json codex_home json =
  mkdir_p codex_home;
  let path = Filename.concat codex_home "auth.json" in
  let temp = path ^ ".tmp" in
  let oc = open_out_bin temp in
  output_string oc (J.to_string json);
  close_out oc;
  Unix.chmod temp 0o600;
  Unix.rename temp path

let random_token state prefix =
  state.login_counter <- state.login_counter + 1;
  Printf.sprintf "%s-%d-%Ld-%d" prefix state.login_counter (now_ms ())
    (Random.int 1_000_000_000)

let url_encode value =
  let buf = Buffer.create (String.length value) in
  String.iter
    (fun c ->
      match c with
      | 'a' .. 'z' | 'A' .. 'Z' | '0' .. '9' | '-' | '_' | '.' | '~' ->
          Buffer.add_char buf c
      | c -> Buffer.add_string buf (Printf.sprintf "%%%02X" (Char.code c)))
    value;
  Buffer.contents buf

(* build_authorize_url (login/src/server.rs): parameter order and
   values verbatim; originator defaults to codex_cli_rs. *)
let build_authorize_url ~issuer ~client_id ~redirect_uri ~challenge ~state
    ~streamlined =
  let params =
    [
      ("response_type", "code");
      ("client_id", client_id);
      ("redirect_uri", redirect_uri);
      ( "scope",
        "openid profile email offline_access api.connectors.read \
         api.connectors.invoke" );
      ("code_challenge", challenge);
      ("code_challenge_method", "S256");
      ("state", state);
      ("id_token_add_organizations", "true");
      ("codex_cli_simplified_flow", "true");
      ("originator", "codex_cli_rs");
    ]
    @ if streamlined then [ ("codex_streamlined_login", "true") ] else []
  in
  issuer ^ "/oauth/authorize?"
  ^ String.concat "&"
      (List.map
         (fun (k, v) -> url_encode k ^ "=" ^ url_encode v)
         params)

let login_start env state params =
  (* strict decode first (deepening88): the internally-tagged
     LoginAccountParams enum rejects a wrong-typed tag,
     credential, defaulted bool or enum field before the
     policy/external-auth gates, any auth.json write or
     external-auth activation, as serde decode precedes the
     processor upstream. *)
  match Login_decode_wiring.login_start_of_params params with
  | Error message -> no_notify (invalid message)
  | Ok _kind ->
  (* Managed/forced login policy gate (account_processor.rs):
     a disabled method rejects before any credential write or
     authorize URL, naming the surviving alternative. *)
  let policy_gate method_ =
    if List.mem method_ state.allowed_login_methods then None
    else
      Some
        (no_notify
           (invalid
              (match
                 Codex_appserver_account_enterprise_access_semantics
                 .login_disabled_error method_
               with
              | Some message -> message
              | None -> "login is disabled")))
  in
  match
    match str params "type" with
    | Some "apiKey" -> policy_gate "api"
    | Some ("chatgpt" | "chatgptDeviceCode") -> policy_gate "chatgpt"
    | _ -> None
  with
  | Some rejected -> rejected
  | None -> (
  match str params "type" with
  | None -> no_notify (missing "type")
  | Some "apiKey" -> (
      if state.external_auth_active then
        no_notify login_external_auth_active_error
      else
        match str params "apiKey" with
        | None -> no_notify (missing "apiKey")
        | Some api_key -> (
            state.active_login_id <- None;
            try
              write_auth_json env.codex_home
                (J.Object [ ("OPENAI_API_KEY", J.String api_key) ]);
              with_notify
                (ok (J.Object [ ("type", J.String "apiKey") ]))
                (login_success_notifications ~auth_mode:"apiKey" None)
            with exn ->
              no_notify
                (internal
                   (Printf.sprintf "failed to save api key: %s"
                      (Printexc.to_string exn)))))
  | Some "chatgpt" ->
      if state.external_auth_active then
        no_notify login_external_auth_active_error
      else
        let issuer =
          match non_empty_env login_issuer_override_env_var with
          | Some issuer -> issuer
          | None -> login_default_issuer
        in
        let client_id =
          match non_empty_env login_client_id_override_env_var with
          | Some client_id -> client_id
          | None -> login_client_id
        in
        let streamlined =
          bool params "codexStreamlinedLogin" = Some true
        in
        let login_id = fresh_login_id state in
        let verifier = random_token state "verifier" in
        let oauth_state = random_token state "state" in
        let redirect_uri =
          Printf.sprintf "http://127.0.0.1:%d/auth/callback"
            login_default_port
        in
        let auth_url =
          build_authorize_url ~issuer ~client_id ~redirect_uri
            ~challenge:(Turn_metadata_mcp.pkce_challenge verifier)
            ~state:oauth_state ~streamlined
        in
        state.active_login_id <- Some login_id;
        no_notify
          (ok
             (J.Object
                [
                  ("type", J.String "chatgpt");
                  ("loginId", J.String login_id);
                  ("authUrl", J.String auth_url);
                ]))
  | Some "chatgptDeviceCode" ->
      if state.external_auth_active then
        no_notify login_external_auth_active_error
      else
        (* request_device_code is a network call to the issuer;
           upstream maps NotFound to invalid_request and everything
           else to this internal error (login_chatgpt_device_code_
           start_error).  No network under the hard rule. *)
        no_notify
          (internal
             "failed to request device code: device code request requires \
              network access to the login issuer")
  | Some "chatgptAuthTokens" -> (
      match (str params "accessToken", str params "chatgptAccountId") with
      | None, _ -> no_notify (missing "accessToken")
      | _, None -> no_notify (missing "chatgptAccountId")
      | Some _access_token, Some _account_id ->
          (* External auth is held in memory only upstream
             (set_external_auth); never persisted to auth.json.
             Starting it cancels any active login. *)
          state.active_login_id <- None;
          state.external_auth_active <- true;
          with_notify
            (ok (J.Object [ ("type", J.String "chatgptAuthTokens") ]))
            (login_success_notifications ~auth_mode:"chatgptAuthTokens"
               ?plan_type:(str params "chatgptPlanType") None))
  | Some ("amazonBedrock" | "amazonBedrockAccessKeys" as kind) -> (
      (* unit round 28: ensure_provider_login_allowed first
         (external, then Api policy), then credential
         blankness and the region gate on the unicode trim *)
      match cloud_login_gate state Cloud_login.bedrock_login_operation with
      | Some rejected -> rejected
      | None ->
        let credential_error =
          if kind = "amazonBedrock" then
            match str params "apiKey" with
            | None -> Some (missing "apiKey")
            | Some key -> (
                match Cloud_login.bedrock_api_key key with
                | Ok _ -> None
                | Error (_, message) -> Some (invalid message))
          else
            match (str params "accessKeyId", str params "secretAccessKey") with
            | None, _ -> Some (missing "accessKeyId")
            | _, None -> Some (missing "secretAccessKey")
            | Some id, Some secret -> (
                match Cloud_login.bedrock_access_keys id secret with
                | Ok _ -> None
                | Error (_, message) -> Some (invalid message))
        in
        match credential_error with
        | Some error -> no_notify error
        | None -> (
            match str params "region" with
            | None -> no_notify (missing "region")
            | Some region_raw -> (
                match
                  Cloud_login.bedrock_region
                    ~is_supported:is_supported_bedrock_region region_raw
                with
                | Error (_, message) -> no_notify (invalid message)
                | Ok region -> begin
                  state.active_login_id <- None;
                  (* Persist bedrock auth replacing primary auth,
                     credentials trimmed, blank session token
                     dropped. *)
                  let auth_mode, auth_json =
                    if kind = "amazonBedrock" then
                      ( "bedrockApiKey",
                        J.Object
                          [
                            ("auth_mode", J.String "bedrockApiKey");
                            ("OPENAI_API_KEY", J.Null);
                            ( "bedrock_api_key",
                              J.Object
                                [
                                  ( "api_key",
                                    J.String
                                      (Cloud_login.trim
                                         (Option.value
                                            (str params "apiKey")
                                            ~default:"")) );
                                  ("region", J.String region);
                                ] );
                          ] )
                    else
                      let session_token =
                        match str params "sessionToken" with
                        | Some token when not (Cloud_login.is_blank token) ->
                            [
                              ( "session_token",
                                J.String (Cloud_login.trim token) );
                            ]
                        | _ -> []
                      in
                      ( "bedrockAccessKeys",
                        J.Object
                          [
                            ("auth_mode", J.String "bedrockAccessKeys");
                            ("OPENAI_API_KEY", J.Null);
                            ( "bedrock_access_keys",
                              J.Object
                                ([
                                   ( "access_key_id",
                                     J.String
                                       (Cloud_login.trim
                                          (Option.value
                                             (str params "accessKeyId")
                                             ~default:"")) );
                                   ( "secret_access_key",
                                     J.String
                                       (Cloud_login.trim
                                          (Option.value
                                             (str params
                                                "secretAccessKey")
                                             ~default:"")) );
                                 ]
                                @ session_token) );
                          ] )
                  in
                  try
                    write_auth_json env.codex_home auth_json;
                    with_notify
                      (ok
                         (J.Object
                            [ ("type", J.String "amazonBedrock") ]))
                      (login_success_notifications ~auth_mode None)
                  with exn ->
                    no_notify
                      (internal
                         (Printf.sprintf
                            "failed to save Amazon Bedrock auth: %s"
                            (Printexc.to_string exn)))
                end)))
  | Some other ->
      no_notify
        (invalid
           (Printf.sprintf
              "unknown variant `%s`, expected one of `apiKey`, `chatgpt`, \
               `chatgptDeviceCode`, `chatgptAuthTokens`, `amazonBedrock`, \
               `amazonBedrockAccessKeys`"
              other)))

(* ---------- feedback/upload (feedback_processor.rs) ----------
   Validation, concurrency cap, tag normalization and response
   shape transcribed; the upload itself is a network call
   (snapshot.upload_feedback) and returns the upstream
   "failed to upload feedback: ..." internal-error shape.  No
   network under the hard rule. *)

(* config.feedback_enabled (core config/mod.rs): [feedback]
   enabled in the user config layer, default true.  Upstream
   feedback_upload checks it before acquiring the concurrency
   permit; feedback/save does not check it at all
   (deepening57). *)
let feedback_enabled env =
  match
    Codex_appserver_config_origins.load_user_layer ~codex_home:env.codex_home
  with
  | Some layer -> (
      match J.find "feedback" layer.Codex_appserver_config_origins.value with
      | Some feedback -> (
          match J.bool_field "enabled" feedback with
          | Some enabled -> enabled
          | None -> true)
      | None -> true)
  | None -> true

let feedback_upload env state params =
  (* strict decode (deepening76): flattened FeedbackParams +
     modelRequestShare reject malformed entries before the
     enabled check / concurrency permit, as serde decode
     precedes the processor upstream. *)
  match
    ( Review_feedback_wiring.feedback_of_params params,
      Review_feedback_wiring.model_request_share_of_params params )
  with
  | Error message, _ | _, Error message ->
      no_notify (invalid message)
  | Ok feedback, Ok _share ->
  if not (feedback_enabled env) then
    no_notify (invalid "sending feedback is disabled by configuration")
  else
      let _classification = feedback.classification in
      if state.feedback_uploads_in_progress
         >= Turn_metadata_mcp.feedback_max_concurrent_uploads
      then
        Some
          ( Error
              {
                R.code = R.overloaded_error_code;
                message =
                  "Three feedback uploads are already in progress; try \
                   again after one finishes";
                data = None;
              },
            [] )
      else
        let thread_id = feedback.thread_id in
        let valid_thread_id =
          match thread_id with
          | None -> true
          | Some id -> String.length id >= 32
        in
        if not valid_thread_id then
          no_notify
            (invalid
               (Printf.sprintf "invalid thread id: %s"
                  (Option.value thread_id ~default:"")))
        else begin
          state.feedback_uploads_in_progress <-
            state.feedback_uploads_in_progress + 1;
          let result =
            internal
              "failed to upload feedback: feedback upload requires network \
               access to the feedback backend"
          in
          state.feedback_uploads_in_progress <-
            state.feedback_uploads_in_progress - 1;
          no_notify result
        end


(* Feature-disabled gates (unit round 9): plugin/share/* arms
   stop at Feature::Plugins ("is not enabled", every arm)
   then Feature::PluginSharing ("is disabled", save /
   updateTargets / checkout only), after strict decode and
   before the remote-id shape check; external memory import
   stops at Feature::ExternalAgentMemoryImport before the
   empty-selection check, and a malformed config.toml
   resolves include_memory to false (upstream config load
   failure in memory_import_settings). *)
let share_gate_error env method_ =
  Feature_gate_wiring.share_gate_error
    ~plugins_enabled:(env.feature_enabled "plugins")
    ~plugin_sharing_enabled:(env.feature_enabled "plugin_sharing")
    method_

let memory_import_enabled env =
  match read_file_opt (Filename.concat env.codex_home "config.toml") with
  | Some text -> (
      match
        Codex_appserver_config_origins.parse_toml text
      with
      | Error _ -> false
      | Ok _ -> env.feature_enabled "external_agent_memory_import")
  | None -> env.feature_enabled "external_agent_memory_import"

let handled_wires =
  [
    "userVerification/status"; "userVerification/enroll";
    "userVerification/delete"; "userVerification/verify";
    "userVerification/cancel"; "marketplace/add"; "marketplace/remove";
    "marketplace/upgrade"; "plugin/reconcile"; "plugin/read";
    "plugin/skill/read"; "plugin/share/save";
    "plugin/share/updateTargets"; "plugin/share/list";
    "plugin/share/checkout"; "plugin/share/delete"; "app/read";
    "plugin/install"; "plugin/uninstall"; "thread/realtime/start";
    "thread/realtime/appendAudio"; "thread/realtime/appendText";
    "thread/realtime/appendSpeech"; "thread/realtime/stop";
    "thread/realtime/list"; "account/gatewayOAuth/read";
    "account/gatewayOAuth/login"; "account/gatewayOAuth/cancel";
    "remoteControl/enable"; "remoteControl/disable";
    "remoteControl/pairing/start"; "remoteControl/pairing/status";
    "remoteControl/client/list"; "remoteControl/client/revoke";
    "mcpServer/oauth/login"; "windowsSandbox/setupStart";
    "account/bedrock/discover"; "account/bedrock/setup";
    "account/gcp/setup"; "account/bedrock/checkGovCloudRequirements";
    "account/login/cancel"; "accountSession/add"; "accountSession/list";
    "accountSession/switch"; "account/securitySetup/read";
    "account/rateLimits/read"; "account/rateLimitResetCredit/consume";
    "account/usage/read"; "account/voiceSettings/read";
    "account/voiceSettings/write"; "account/workspaceMessages/read";
    "account/organizationMessages/dismiss";
    "account/sendAddCreditsNudgeEmail"; "externalAgentConfig/detect";
    "externalAgentConfig/import";
    "externalAgentConfig/import/recordHistory";
    "externalAgentConfig/import/readHistories"; "thread/sample";
    "thread/sample/cancel"; "thread/prediction/request";
    "thread/guardianReview"; "thread/prepareApprovedPlan"; "account/login/start";
    "feedback/upload";
  ]

let handles wire = List.mem wire handled_wires

let dispatch env state wire params : dispatch_result =
  match wire with
  (* ----- user verification ----- *)
  (* strict decode (deepening82): status/enroll/delete params
     are closed empty structs, verify is a closed struct;
     unknown fields reject before the unavailable gate *)
  | "userVerification/status" -> (
      match
        Turn_realtime_wiring.user_verification_empty_of_params params
      with
      | Error message -> no_notify (invalid message)
      | Ok () -> no_notify (ok (user_verification_status_json ())))
  | "userVerification/enroll" | "userVerification/delete" -> (
      match
        Turn_realtime_wiring.user_verification_empty_of_params params
      with
      | Error message -> no_notify (invalid message)
      | Ok () -> no_notify (user_verification_unavailable_error ()))
  | "userVerification/verify" -> (
      match
        Turn_realtime_wiring.user_verification_verify_fields_of_params
          params
      with
      | Error _ ->
          no_notify
            (Error
               (user_verification_error ~category:"invalidRequest"
                  ~reason:"invalidParams"
                  ~message:
                    user_verification_invalid_challenge_message))
      | Ok () -> (
          match validate_user_verification_verify params with
          | Error _ as e -> no_notify e
          | Ok () -> no_notify (user_verification_unavailable_error ())))
  | "userVerification/cancel" -> (
      match validate_user_verification_cancel params with
      | Ok () -> no_notify empty
      | Error _ as e -> no_notify e)
  (* ----- marketplace ----- *)
  | "marketplace/add" -> (
      (* strict decode (deepening79): source required string,
         refName/sparsePaths entries reject instead of dropping *)
      match Catalog_wiring.marketplace_add_of_params params with
      | Error message -> no_notify (invalid message)
      | Ok (source, _ref_name, _sparse_paths)
        when not (nonblank source) ->
          no_notify (invalid "marketplace source must not be empty")
      | Ok (source, _ref_name, _sparse_paths) ->
          if Sys.file_exists source && Sys.is_directory source then
            match marketplace_manifest_name source with
            | Some name ->
                let installed_root =
                  Filename.concat
                    (Filename.concat env.codex_home "plugins/marketplaces")
                    name
                in
                let already_added = Sys.file_exists installed_root in
                mkdir_p installed_root;
                no_notify
                  (ok
                     (J.Object
                        [
                          ("marketplaceName", J.String name);
                          ("installedRoot", J.String installed_root);
                          ("alreadyAdded", J.Bool already_added);
                        ]))
            | None ->
                no_notify
                  (invalid
                     (Printf.sprintf
                        "no marketplace manifest found at %s" source))
          else
            no_notify
              (invalid
                 (Printf.sprintf
                    "failed to add marketplace from %s: source is not a \
                     local directory"
                    source)))
  | "marketplace/remove" -> (
      (* deepening79: validate_plugin_segment before the
         install-root join, then actually remove the installed
         root and the user-config section; unknown names reject
         with the upstream wording instead of empty success *)
      match Catalog_wiring.marketplace_remove_of_params params with
      | Error message -> no_notify (invalid message)
      | Ok name ->
          let installed_root =
            Filename.concat
              (Filename.concat env.codex_home "plugins/marketplaces")
              name
          in
          let removed_config =
            remove_marketplace_config_section env.codex_home name
          in
          if Sys.file_exists installed_root then begin
            (try remove_path_recursive installed_root with _ -> ());
            no_notify
              (ok
                 (J.Object
                    [
                      ("marketplaceName", J.String name);
                      ("installedRoot", J.String installed_root);
                    ]))
          end
          else if removed_config then
            no_notify
              (ok
                 (J.Object
                    [
                      ("marketplaceName", J.String name);
                      ("installedRoot", J.Null);
                    ]))
          else
            no_notify
              (invalid
                 (Catalog_wiring.marketplace_not_configured_error name)))
  | "marketplace/upgrade" -> (
      (* deepening79: a named marketplace that is not a
         configured Git marketplace rejects instead of an empty
         success; unnamed selects the configured Git ones *)
      match Catalog_wiring.marketplace_upgrade_of_params params with
      | Error message -> no_notify (invalid message)
      | Ok (Some name) -> (
          match
            List.assoc_opt name (configured_marketplaces env.codex_home)
          with
          | Some true ->
              no_notify
                (ok
                   (J.Object
                      [
                        ( "selectedMarketplaces",
                          J.Array [ J.String name ] );
                        ("upgradedRoots", J.Array []);
                        ("errors", J.Array []);
                      ]))
          | _ ->
              no_notify
                (invalid
                   (Catalog_wiring.marketplace_not_git_error name)))
      | Ok None ->
          let selected =
            configured_marketplaces env.codex_home
            |> List.filter_map (fun (name, is_git) ->
                   if is_git then Some (J.String name) else None)
          in
          no_notify
            (ok
               (J.Object
                  [
                    ("selectedMarketplaces", J.Array selected);
                    ("upgradedRoots", J.Array []);
                    ("errors", J.Array []);
                  ])))
  (* ----- plugins / apps ----- *)
  | "plugin/reconcile" -> (
      match Catalog_wiring.plugin_reconcile_of_params params with
      | Error message -> no_notify (invalid message)
      | Ok _reason ->
          no_notify
            (ok
               (J.Object
                  [
                    ("changedPlugins", J.Array []);
                    ("failedRemotePluginIds", J.Array []);
                    ( "failedMaterializationRemotePluginIds",
                      J.Array [] );
                  ])))
  | "plugin/read" -> (
      (* strict decode first (deepening80) *)
      match Account_wiring.plugin_read_of_params params with
      | Error message -> no_notify (invalid message)
      | Ok (`Remote name, _plugin_name) ->
          no_notify
            (invalid
               (Printf.sprintf
                  "remote plugin read is not enabled for marketplace %s"
                  name))
      | Ok (`Local marketplace_path, plugin_name) -> (
              match read_plugin_manifest marketplace_path plugin_name with
              | Some (_, manifest) ->
                  no_notify
                    (ok
                       (J.Object
                          [
                            ( "plugin",
                              plugin_detail_json ~plugin_name
                                ~marketplace_path manifest );
                          ]))
              | None ->
                  no_notify
                    (invalid
                       (Printf.sprintf
                          "plugin `%s` not found in marketplace %s"
                          plugin_name marketplace_path))))
  | "plugin/skill/read" -> (
      (* strict decode first (deepening80): remotePluginId is
         required upstream and was previously ignored *)
      match Account_wiring.plugin_skill_read_of_params params with
      | Error message -> no_notify (invalid message)
      | Ok (remote_marketplace_name, _remote_plugin_id, skill_name) ->
          if not (nonblank skill_name) then
            no_notify
              (invalid "invalid remote plugin skill name: cannot be empty")
          else
            no_notify
              (invalid
                 (Printf.sprintf
                    "remote plugin skill read is not enabled for \
                     marketplace %s"
                    remote_marketplace_name)))
  | "plugin/share/save" -> (
      (* plugins.rs plugin_share_save_response order: strict
         decode, Plugins gate ("is not enabled"),
         PluginSharing gate ("is disabled", unit round 9),
         then remote-id shape, access-policy-only-on-create,
         LISTED, workspace targets; a valid request reaches the
         remote share service, which needs ChatGPT auth. *)
      (* strict decode first (deepening79): required absolute
         pluginPath, discoverability enum, share target shapes *)
      match Catalog_wiring.share_save_of_params params with
      | Error message -> no_notify (invalid message)
      | Ok _decoded when share_gate_error env "plugin/share/save" <> None
        ->
          no_notify
            (invalid
               (Option.value
                  (share_gate_error env "plugin/share/save")
                  ~default:""))
      | Ok decoded ->
      let discoverability = decoded.Catalog_wiring.discoverability in
      let has_share_targets =
        Option.is_some decoded.Catalog_wiring.share_targets
      in
      let has_workspace_principal =
        Catalog_wiring.has_workspace_principal
          (Option.value decoded.Catalog_wiring.share_targets
             ~default:[])
      in
      let remote_plugin_id = decoded.Catalog_wiring.remote_plugin_id in
      if
        match remote_plugin_id with
        | Some id ->
            not
              (Codex_appserver_plugin_app_catalog_sync_semantics
               .valid_remote_plugin_id id)
        | None -> false
      then no_notify (invalid "invalid remote plugin id")
      else if
        Option.is_some remote_plugin_id
        && (Option.is_some discoverability || has_share_targets)
      then
        no_notify
          (invalid
             "discoverability and shareTargets are only supported when \
              creating a plugin share; use plugin/share/updateTargets to \
              update share settings")
      else if discoverability = Some "LISTED" then
        no_notify
          (invalid
             "discoverability LISTED is not supported for \
              plugin/share/save; use UNLISTED or PRIVATE")
      else if has_workspace_principal then
        no_notify
          (invalid
             "shareTargets cannot include workspace principals; use \
              discoverability UNLISTED for workspace link access")
      else
        no_notify
          (invalid
             "save remote plugin share: chatgpt authentication required \
              for remote plugin catalog"))
  | "plugin/share/updateTargets" -> (
      (* plugins.rs plugin_share_update_targets_response:
         Plugins + PluginSharing gates (unit round 9), remote
         id shape, then workspace targets, then remote service. *)
      match Catalog_wiring.share_update_targets_of_params params with
      | Error message -> no_notify (invalid message)
      | Ok _
        when share_gate_error env "plugin/share/updateTargets" <> None ->
          no_notify
            (invalid
               (Option.value
                  (share_gate_error env "plugin/share/updateTargets")
                  ~default:""))
      | Ok (id, _discoverability, targets)
        when Codex_appserver_plugin_app_catalog_sync_semantics
             .valid_remote_plugin_id id ->
          if Catalog_wiring.has_workspace_principal targets then
            no_notify
              (invalid
                 "shareTargets cannot include workspace principals; use \
                  discoverability UNLISTED for workspace link access")
          else
            no_notify
              (invalid
                 "update remote plugin share targets: chatgpt \
                  authentication required for remote plugin catalog")
      | _ -> no_notify (invalid "invalid remote plugin id"))
  | "plugin/share/checkout" -> (
      (* Plugins + PluginSharing gates before id shape
         (unit round 9) *)
      match Catalog_wiring.share_remote_id_of_params params with
      | Error message -> no_notify (invalid message)
      | Ok _
        when share_gate_error env "plugin/share/checkout" <> None ->
          no_notify
            (invalid
               (Option.value
                  (share_gate_error env "plugin/share/checkout")
                  ~default:""))
      | Ok id
        when Codex_appserver_plugin_app_catalog_sync_semantics
             .valid_remote_plugin_id id ->
          no_notify
            (invalid
               "checkout plugin share: chatgpt authentication required \
                for remote plugin catalog")
      | _ -> no_notify (invalid "invalid remote plugin id"))
  | "plugin/share/delete" -> (
      (* delete gates only on Feature::Plugins, not
         PluginSharing (unit round 9). *)
      match Catalog_wiring.share_remote_id_of_params params with
      | Error message -> no_notify (invalid message)
      | Ok _
        when share_gate_error env "plugin/share/delete" <> None ->
          no_notify
            (invalid
               (Option.value
                  (share_gate_error env "plugin/share/delete")
                  ~default:""))
      | Ok id
        when Codex_appserver_plugin_app_catalog_sync_semantics
             .valid_remote_plugin_id id ->
          no_notify
            (invalid
               "delete remote plugin share: chatgpt authentication \
                required for remote plugin catalog")
      | _ -> no_notify (invalid "invalid remote plugin id"))
  | "plugin/share/list" -> (
      (* list gates only on Feature::Plugins, not
         PluginSharing (unit round 9) *)
      match share_gate_error env "plugin/share/list" with
      | Some message -> no_notify (invalid message)
      | None ->
          no_notify
            (invalid
               "list remote plugin shares: chatgpt authentication \
                required for remote plugin catalog"))
  | "app/read" -> (
      (* apps.rs AppsReadParams: at most 100 ids, dedupe keeping
         first-request order; unknown ids land in missingAppIds.
         Strict decode (deepening79): appIds required string
         array (cap counts raw ids), then a named thread loads
         before the apps gate. *)
      match Catalog_wiring.app_read_of_params params with
      | Error message -> no_notify (invalid message)
      | Ok (app_ids, thread_id, _include_tools) ->
          if List.length app_ids > Catalog_wiring.app_read_max_ids
          then no_notify (invalid Catalog_wiring.app_read_cap_error)
          else
            match thread_id with
            | Some thread_id when not (env.thread_exists thread_id) ->
                no_notify
                  (invalid
                     (Printf.sprintf "thread not found: %s" thread_id))
            | _ ->
                let missing_ids =
                  Catalog_wiring.dedupe_preserving_order app_ids
                in
                no_notify
                  (ok
                     (J.Object
                        [
                          ("apps", J.Array []);
                          ( "missingAppIds",
                            J.Array
                              (List.map
                                 (fun id -> J.String id)
                                 missing_ids) );
                        ])))
  | "plugin/install" -> (
      (* strict decode first (deepening80) *)
      match Account_wiring.plugin_install_of_params params with
      | Error message -> no_notify (invalid message)
      | Ok (`Remote _, _plugin_name) ->
          no_notify (invalid "remote plugin install failed")
      | Ok (`Local marketplace_path, plugin_name) -> (
              match read_plugin_manifest marketplace_path plugin_name with
              | Some _ ->
                  Hashtbl.replace state.installed_plugins plugin_name ();
                  no_notify
                    (ok
                       (J.Object
                          [
                            ("authPolicy", J.String "onInstall");
                            ("appsNeedingAuth", J.Array []);
                          ]))
              | None ->
                  no_notify
                    (invalid
                       (Printf.sprintf "failed to install plugin: plugin \
                                         `%s` not found"
                          plugin_name))))
  | "plugin/uninstall" -> (
      (* plugins.rs plugin_uninstall_response: an id that is
         neither a parseable <plugin>@<marketplace> key nor a
         valid remote plugin id is rejected up front. *)
      match Account_wiring.plugin_uninstall_of_params params with
      | Error message -> no_notify (invalid message)
      | Ok plugin_id -> (
          match
            Codex_appserver_plugin_app_catalog_sync_semantics
            .uninstall_route plugin_id
          with
          | Codex_appserver_plugin_app_catalog_sync_semantics
            .Reject_invalid_remote_id ->
              no_notify (invalid "invalid remote plugin id")
          | Remote | Local ->
              Hashtbl.remove state.installed_plugins plugin_id;
              no_notify empty))
  (* ----- realtime ----- *)
  (* strict decode first (deepening82) for every realtime arm:
     malformed payloads reject before thread loads, observer /
     existingCall guards and the no-active-session check *)
  | "thread/realtime/list" -> (
      match Turn_realtime_wiring.realtime_list_of_params params with
      | Error message -> no_notify (invalid message)
      | Ok () -> (
      match str params "threadId" with
      | None -> no_notify (missing "threadId")
      | Some thread_id ->
          if not (env.thread_exists thread_id) then
            no_notify (invalid (Printf.sprintf "thread not found: %s" thread_id))
          else
            no_notify
              (ok
                 (J.Object
                    [
                      ("data", J.Array []);
                      ("nextCursor", J.Null);
                      ("snapshotEnd", J.int 0);
                      ("projectedThroughItemIndex", J.int 0);
                      ("coverage", J.String "unsupported");
                    ]))))
  | "thread/realtime/start" -> (
      match Turn_realtime_wiring.realtime_start_of_params params with
      | Error message -> no_notify (invalid message)
      | Ok () -> (
      (* turn_processor.rs thread_realtime_start_inner: an
         existingCall attach rejects client-owned session
         configuration before the thread is loaded, in this
         order; initialItems are allowed only for a live_ call
         with a voice-backend sideband base URL. *)
      let existing_call_id =
        match J.find "transport" params with
        | Some transport
          when str transport "type" = Some "existingCall" ->
            str transport "callId"
        | _ -> None
      in
      let unsupported_option =
        match existing_call_id with
        | None -> None
        | Some call_id ->
            if bool params "includeStartupContext" = Some true then
              Some "includeStartupContext"
            else if Option.is_some (J.find "prompt" params) then
              Some "prompt"
            else if
              array_field params "initialItems" <> []
              && not
                   (Option.is_some
                      (non_empty_env voice_backend_endpoint_env)
                   && starts_with "live_" call_id)
            then Some "initialItems"
            else if Option.is_some (J.find "model" params) then
              Some "model"
            else if
              Option.is_some (J.find "delegationAckFiller" params)
            then Some "delegationAckFiller"
            else None
      in
      (* voice_backend observer_endpoint (deepening64): an
         existingCall observer opt-in is admitted before the
         thread is loaded -- host opt-in endpoint first (the
         trusted live gateway covers live_ calls), then the
         v3 requirement; an omitted version defaults to v3. *)
      let observer_error =
        match J.find "transport" params with
        | Some transport
          when str transport "type" = Some "existingCall"
               && bool transport "useVoiceBackendObserver" = Some true -> (
            let call_id =
              Option.value (str transport "callId") ~default:""
            in
            let configured = non_empty_env voice_backend_endpoint_env in
            let endpoint_error =
              match configured with
              | None ->
                  if starts_with "live_" call_id then None
                  else
                    Some "Voice Backend is not configured on this host"
              | Some url
                when url
                     = "https://chatgpt.com/backend-api/codex-voice/live" ->
                  None
              | Some url -> (
                  match validate_voice_backend_endpoint url with
                  | Ok _ -> None
                  | Error message -> Some message)
            in
            match endpoint_error with
            | Some _ as error -> error
            | None -> (
                match str params "version" with
                | Some ("v1" | "v2") ->
                    Some "Voice Backend requires realtime v3"
                | _ -> None))
        | _ -> None
      in
      match (observer_error, unsupported_option) with
      | Some message, _ -> no_notify (invalid message)
      | None, Some option ->
          no_notify
            (invalid
               (Printf.sprintf
                  "existingCall transport does not support %s" option))
      | None, None -> (
          match str params "threadId" with
          | None -> no_notify (missing "threadId")
          | Some thread_id ->
              if not (env.thread_exists thread_id) then
            no_notify (invalid (Printf.sprintf "thread not found: %s" thread_id))
          else if env.thread_direct_input_blocked thread_id then
            (* prepare_realtime_conversation_thread (unit
               round 13): direct-input gate after load,
               before the backend start *)
            no_notify
              (invalid
                 Codex_appserver_unit_direct_input_gate_arms_semantics
                 .direct_input_error)
          else
            no_notify
              (invalid
                 "failed to start realtime conversation: realtime \
                  backend requires ChatGPT authentication"))))
  | "thread/realtime/appendAudio" | "thread/realtime/appendText"
  | "thread/realtime/appendSpeech" | "thread/realtime/stop" -> (
      match
        (match wire with
        | "thread/realtime/appendAudio" ->
            Turn_realtime_wiring.realtime_append_audio_of_params params
        | "thread/realtime/appendText" ->
            Turn_realtime_wiring.realtime_append_text_of_params params
        | "thread/realtime/appendSpeech" ->
            Turn_realtime_wiring.realtime_append_speech_of_params params
        | _ -> Turn_realtime_wiring.realtime_stop_of_params params)
      with
      | Error message -> no_notify (invalid message)
      | Ok () -> (
      match str params "threadId" with
      | None -> no_notify (missing "threadId")
      | Some thread_id ->
          if not (env.thread_exists thread_id) then
            (* prepare_realtime_conversation_thread (unit
               round 13): load, then direct-input gate,
               before the session check *)
            no_notify
              (invalid (Printf.sprintf "thread not found: %s" thread_id))
          else if env.thread_direct_input_blocked thread_id then
            no_notify
              (invalid
                 Codex_appserver_unit_direct_input_gate_arms_semantics
                 .direct_input_error)
          else if not (Hashtbl.mem state.realtime_sessions thread_id) then
            let action =
              match wire with
              | "thread/realtime/appendAudio" -> "append realtime conversation audio"
              | "thread/realtime/appendText" -> "append realtime conversation text"
              | "thread/realtime/appendSpeech" ->
                  "append realtime conversation speech"
              | _ -> "stop realtime conversation"
            in
            no_notify
              (invalid
                 (Printf.sprintf "failed to %s: no active realtime session"
                    action))
          else no_notify empty))
  (* ----- gateway OAuth ----- *)
  | "account/gatewayOAuth/read" -> (
      (* strict decode first (deepening80) *)
      match Account_wiring.gateway_read_of_params params with
      | Error message -> no_notify (invalid message)
      | Ok model_provider ->
          no_notify
            (ok
               (J.Object
                  [
                    ( "providerId",
                      J.String
                        (Option.value model_provider ~default:"openai") );
                    ("providerName", J.String "OpenAI");
                    ("required", J.Bool false);
                    ("supportsDeviceAuth", J.Bool false);
                    ("status", J.Null);
                    ("error", J.Null);
                  ])))
  | "account/gatewayOAuth/login" -> (
      (* read_and_cancel_without_gateway_oauth (deepening51): with
         no gateway_oauth configured in config.toml or
         requirements.toml the selected provider does not use
         gateway OAuth and login rejects instead of succeeding
         with a null prompt; device authorization additionally
         requires a configured device endpoint. *)
      match Account_wiring.gateway_login_of_params params with
      | Error message -> no_notify (invalid message)
      | Ok (_model_provider, _target, device_auth) ->
      let config_text =
        Option.value
          (read_file_opt (Filename.concat env.codex_home "config.toml"))
          ~default:""
        ^ Option.value
            (read_file_opt
               (Filename.concat env.codex_home "requirements.toml"))
            ~default:""
      in
      if not (contains_sub config_text "gateway_oauth") then
        no_notify
          (invalid
             Codex_appserver_gateway_model_analytics_semantics
             .no_gateway_login_error)
      else if
        device_auth
        && not (contains_sub config_text "device_authorization_url")
      then
        no_notify
          (invalid "The gateway does not support device authorization")
      else
        no_notify
          (ok (J.Object [ ("prompt", J.Null) ])))
  | "account/gatewayOAuth/cancel" ->
      state.gateway_login_active <- false;
      no_notify empty
  (* ----- remote control ----- *)
  | "remoteControl/pairing/status" -> (
      (* strict decode before the requirements gate (deepening79) *)
      match Catalog_wiring.remote_pairing_status_of_params params with
      | Error message -> no_notify (invalid message)
      | Ok _codes ->
          if remote_control_disabled_by_requirements env.codex_home
          then no_notify remote_control_requirements_error
          else (
            match validate_pairing_status_params params with
            | Error _ as e -> no_notify e
            | Ok () -> no_notify remote_control_unavailable))
  | "remoteControl/disable" -> (
      match Catalog_wiring.remote_ephemeral_of_params params with
      | Error message -> no_notify (invalid message)
      | Ok _ephemeral ->
          if remote_control_disabled_by_requirements env.codex_home
          then no_notify remote_control_requirements_error
          else
            no_notify
              (ok (remote_control_disabled_status_json env.codex_home)))
  | "remoteControl/enable" | "remoteControl/pairing/start"
  | "remoteControl/client/list" | "remoteControl/client/revoke" -> (
      (* deepening79: each arm decodes its params (ephemeral /
         manualCode defaulted bools; client/list required
         environmentId + u32 limit + asc|desc; client/revoke
         required environmentId/clientId) before the
         requirements/unavailable gates *)
      let decoded =
        match wire with
        | "remoteControl/enable" ->
            Result.map ignore
              (Catalog_wiring.remote_ephemeral_of_params params)
        | "remoteControl/pairing/start" ->
            Result.map ignore
              (Catalog_wiring.remote_pairing_start_of_params params)
        | "remoteControl/client/list" ->
            Result.map ignore
              (Catalog_wiring.remote_client_list_of_params params)
        | _ ->
            Result.map ignore
              (Catalog_wiring.remote_client_revoke_of_params params)
      in
      match decoded with
      | Error message -> no_notify (invalid message)
      | Ok () ->
          if remote_control_disabled_by_requirements env.codex_home
          then no_notify remote_control_requirements_error
          else no_notify remote_control_unavailable)
  (* ----- MCP OAuth ----- *)
  | "mcpServer/oauth/login" -> (
      (* strict decode first (deepening80) *)
      match Account_wiring.mcp_oauth_login_of_params params with
      | Error message -> no_notify (invalid message)
      | Ok (name, environment_id, _thread_id, _registration, _scopes,
            _timeout_secs) -> (
          let key =
            mcp_server_key ~name ~environment_id
          in
          match
            List.find_opt (fun (n, _, _) -> n = name || n = key)
              env.mcp_servers
          with
          | None ->
              no_notify
                (invalid
                   (Printf.sprintf "No MCP server named '%s' found." key))
          | Some (_, is_http, enabled) ->
              if not enabled then
                no_notify
                  (invalid
                     (Printf.sprintf "MCP server '%s' is disabled." name))
              else if not is_http then
                no_notify
                  (invalid
                     (Printf.sprintf
                        "MCP server '%s' does not support OAuth login: \
                         only streamable HTTP servers support OAuth"
                        name))
              else
                no_notify
                  (internal
                     (Printf.sprintf
                        "failed to start MCP OAuth login for '%s': OAuth \
                         flow requires a browser callback"
                        name))))
  (* ----- windows sandbox ----- *)
  | "windowsSandbox/setupStart" -> (
      (* Linux host: upstream acknowledges started:true, then the
         setup task fails off-Windows and reports
         windowsSandbox/setupCompleted{success:false}.  Strict
         decode first (deepening80): mode enum and cwd
         AbsolutePathBuf (relative or ~/... rejects before
         acknowledgement). *)
      match Account_wiring.windows_setup_start_of_params params with
      | Error message -> no_notify (invalid message)
      | Ok (mode, _cwd) ->
          with_notify
            (ok (J.Object [ ("started", J.Bool true) ]))
            [
              ( "windowsSandbox/setupCompleted",
                J.Object
                  [
                    ("mode", J.String mode);
                    ("success", J.Bool false);
                    ( "error",
                      J.String
                        "windows sandbox setup is only available on \
                         Windows" );
                  ] );
            ])
  (* ----- account: bedrock / gcp ----- *)
  | "account/bedrock/discover" -> (
      (* unit round 28: ensure_provider_login_allowed first *)
      match cloud_login_gate state Cloud_login.bedrock_login_operation with
      | Some rejected -> rejected
      | None -> no_notify (ok (bedrock_discover_json ())))
  | "account/bedrock/setup" -> (
      (* strict tagged decode first (deepening80), then
         ensure_provider_login_allowed (unit round 28), then
         the region support gate on the unicode trim *)
      match Account_wiring.bedrock_setup_of_params params with
      | Error message -> no_notify (invalid message)
      | Ok (kind, profile, region_raw, _provider_id) -> (
          match
            cloud_login_gate state Cloud_login.bedrock_login_operation
          with
          | Some rejected -> rejected
          | None -> (
              match
                Cloud_login.bedrock_region
                  ~is_supported:is_supported_bedrock_region region_raw
              with
              | Error (_, message) -> no_notify (invalid message)
              | Ok _region ->
          if kind = "profile" then
            let profile = Option.value profile ~default:"" in
            match Cloud_login.bedrock_profile profile with
            | Error (_, message) -> no_notify (invalid message)
            | Ok profile ->
            if
              List.exists
                (fun (name, _) -> name = profile)
                (discover_aws_profiles ())
            then no_notify empty
            else
              no_notify
                (invalid
                   (Printf.sprintf
                      "failed to load credentials for AWS profile `%s`: \
                       profile not found"
                      profile))
          else
            let has_credentials =
              Option.is_some (non_empty_env "AWS_BEARER_TOKEN_BEDROCK")
              || (Option.is_some (non_empty_env "AWS_ACCESS_KEY_ID")
                  && Option.is_some
                       (non_empty_env "AWS_SECRET_ACCESS_KEY"))
            in
            if has_credentials then no_notify empty
            else
              no_notify
                (invalid
                   "No AWS credentials found. Please Configure AWS \
                    credentials or complete AWS sign-in, then try again."))))
  | "account/bedrock/checkGovCloudRequirements" ->
      (* Non-Bedrock provider (default openai) is exact upstream:
         {isGovCloud:false, shouldWarn:false}. *)
      let region = non_empty_env "AWS_REGION" in
      let is_gov =
        match region with
        | Some r -> is_bedrock_gov_cloud_region r
        | None -> false
      in
      no_notify
        (ok
           (J.Object
              [
                ("isGovCloud", J.Bool is_gov);
                ("shouldWarn", J.Bool is_gov);
              ]))
  | "account/gcp/setup" -> (
      (* strict decode first (deepening80): a wrong-typed
         credentialFile must not read as the clear-override
         null path *)
      match Account_wiring.gcp_setup_of_params params with
      | Error message -> no_notify (invalid message)
      | Ok (project_id, _location, credential_file) -> (
          (* unit round 28: ensure_provider_login_allowed
             before any config/credential work *)
          match cloud_login_gate state Cloud_login.gcp_setup_operation with
          | Some rejected -> rejected
          | None ->
          if not (nonblank project_id) then
            no_notify (invalid "GCP project id must not be empty.")
          else
            match credential_file with
            | Some path when Filename.is_relative path ->
                no_notify
                  (invalid
                     "GCP credential file must be an absolute host path")
            | Some path when not (Sys.file_exists path) ->
                no_notify
                  (invalid
                     (Printf.sprintf
                        "GCP credential file not found: %s" path))
            | _ -> no_notify empty))
  (* ----- account: login cancel / sessions ----- *)
  | "account/login/cancel" -> (
      match Account_wiring.login_cancel_of_params params with
      | Error message -> no_notify (invalid message)
      | Ok login_id ->
          if not (is_uuid_shape login_id) then
            no_notify
              (invalid (Printf.sprintf "invalid login id: %s" login_id))
          else if state.active_login_id = Some login_id then begin
            state.active_login_id <- None;
            no_notify
              (ok (J.Object [ ("status", J.String "canceled") ]))
          end
          else
            no_notify
              (ok (J.Object [ ("status", J.String "notFound") ])))
  | "accountSession/list" -> (
      match Account_wiring.account_session_list_of_params params with
      | Error message -> no_notify (invalid message)
      | Ok _refresh ->
          no_notify
            (ok
               (J.Object
                  [
                    ("supportsChatgptAccountSwitching", J.Bool false);
                    ("activeSessionId", J.Null);
                    ("sessions", J.Array []);
                  ])))
  | "accountSession/add" -> (
      match Account_wiring.account_session_add_of_params params with
      | Error message -> no_notify (invalid message)
      | Ok _switch_to_added ->
          no_notify
            (invalid
               "ChatGPT account switching is not available for this account"))
  | "accountSession/switch" -> (
      match Account_wiring.account_session_switch_of_params params with
      | Error message -> no_notify (invalid message)
      | Ok (session_id, _account_id, _allow_browser_login) ->
          no_notify
            (invalid
               (Printf.sprintf "account session not found: %s" session_id)))
  (* ----- account: chatgpt-gated reads ----- *)
  | "account/securitySetup/read" ->
      (* Upstream returns {notice:null} on every non-ChatGPT /
         failure path (security_setup.rs). *)
      no_notify (ok (J.Object [ ("notice", J.Null) ]))
  | "account/rateLimits/read" -> (
      (* strict decode before the auth gate (deepening80) *)
      match Account_wiring.rate_limits_read_of_params params with
      | Error message -> no_notify (invalid message)
      | Ok _decoded -> (
      match require_chatgpt env ~what:"read rate limits" with
      | Error _ as e -> no_notify e
      | Ok () ->
          no_notify
            (internal
               "failed to fetch codex rate limits: no snapshots returned")))
  | "account/rateLimitResetCredit/consume" -> (
      (* strict decode first (deepening80): a wrong-typed
         creditId rejects instead of redeeming an arbitrary
         credit; then empty idempotencyKey/creditId reject
         naming the field before the backend/auth gate
         (deepening62). *)
      match Account_wiring.rate_limit_consume_of_params params with
      | Error message -> no_notify (invalid message)
      | Ok (idempotency_key, credit_id) -> (
          match
            Codex_appserver_account_mcp_runtime_decision_semantics
            .consume_validation_error
              ~idempotency_key:(Some idempotency_key) ~credit_id
          with
          | Some message -> no_notify (invalid message)
          | None -> (
              match require_chatgpt env ~what:"read rate limits" with
              | Error _ as e -> no_notify e
              | Ok () ->
                  no_notify
                    (ok (J.Object [ ("outcome", J.String "noCredit") ])))))
  | "account/usage/read" -> (
      match Account_wiring.usage_read_of_params params with
      | Error message -> no_notify (invalid message)
      | Ok _thread_id -> (
      match require_chatgpt env ~what:"read token usage" with
      | Error _ as e -> no_notify e
      | Ok () ->
          no_notify
            (ok
               (J.Object
                  [
                    ( "summary",
                      J.Object
                        [
                          ("lifetimeTokens", J.Null);
                          ("peakDailyTokens", J.Null);
                          ("longestRunningTurnSec", J.Null);
                          ("currentStreakDays", J.Null);
                          ("longestStreakDays", J.Null);
                        ] );
                    ("dailyUsageBuckets", J.Null);
                    ("threadUsage", J.Null);
                  ]))))
  | "account/voiceSettings/read" | "account/voiceSettings/write" -> (
      (* strict decode before the auth gate (deepening80) *)
      let decoded =
        if wire = "account/voiceSettings/write" then
          Result.map
            (fun _voice -> ())
            (Account_wiring.voice_settings_write_of_params params)
        else
          Result.map
            (fun _spoken_language -> ())
            (Account_wiring.voice_settings_read_of_params params)
      in
      match decoded with
      | Error message -> no_notify (invalid message)
      | Ok () -> (
          match auth_kind env.codex_home with
          | Chatgpt_auth ->
              if wire = "account/voiceSettings/write" then
                no_notify empty
              else
                no_notify
                  (ok
                     (J.Object
                        [ ("selected", J.Null); ("voices", J.Array []) ]))
          | _ ->
              no_notify
                (invalid
                   "ChatGPT authentication required for voice settings")))
  | "account/workspaceMessages/read" -> (
      match require_chatgpt env ~what:"read workspace messages" with
      | Error _ as e -> no_notify e
      | Ok () ->
          no_notify
            (ok
               (J.Object
                  [
                    ("gateway", J.Null);
                    ("featureEnabled", J.Bool false);
                    ("messages", J.Array []);
                  ])))
  | "account/organizationMessages/dismiss" -> (
      match Account_wiring.dismiss_message_of_params params with
      | Error message -> no_notify (invalid message)
      | Ok (_scope_id, _message_id) -> no_notify empty)
  | "account/sendAddCreditsNudgeEmail" -> (
      (* strict decode before the auth gate (deepening80):
         creditType is a required enum, never ignored *)
      match Account_wiring.nudge_email_of_params params with
      | Error message -> no_notify (invalid message)
      | Ok _credit_type -> (
          match require_chatgpt env ~what:"notify workspace owner" with
          | Error _ as e -> no_notify e
          | Ok () ->
              no_notify
                (ok (J.Object [ ("status", J.String "sent") ]))))
  (* ----- external agent migration ----- *)
  | "externalAgentConfig/detect" -> (
      match Catalog_wiring.external_detect_of_params params with
      | Error message -> no_notify (invalid message)
      | Ok (include_home, cwds) ->
          no_notify
            (ok (external_detect_json env ~include_home ~cwds)))
  | "externalAgentConfig/import" -> (
      (* strict decode (deepening79): migrationItems required,
         itemType enum + details shapes; a rejected import
         writes no history and sends no completion.  A MEMORY
         item while external_agent_memory_import is disabled
         rejects verbatim before the empty-selection check
         (unit round 9). *)
      match Catalog_wiring.external_import_of_params params with
      | Error message -> no_notify (invalid message)
      | Ok (items, provider_id) ->
      if
        Feature_gate_wiring.memory_import_gate_error
          ~memory_import_enabled:(memory_import_enabled env)
          ~has_memory_item:
            (List.exists
               (fun item ->
                 J.string_field "itemType" item = Some "MEMORY")
               items)
          ~has_unselected_memory:
            (Catalog_wiring.memory_without_selection items)
        <> None
      then
        no_notify
          (invalid
             (Option.value
                (Feature_gate_wiring.memory_import_gate_error
                   ~memory_import_enabled:(memory_import_enabled env)
                   ~has_memory_item:
                     (List.exists
                        (fun item ->
                          J.string_field "itemType" item = Some "MEMORY")
                        items)
                   ~has_unselected_memory:
                     (Catalog_wiring.memory_without_selection items))
                ~default:""))
      else
        let import_id = fresh_login_id state in
        let record =
          J.Object
            [
              ("importId", J.String import_id);
              ("providerId", J.opt_string provider_id);
              ("completedAtMs", J.Number (Int64.to_string (now_ms ())));
              ("successes", J.Array []);
              ("failures", J.Array []);
            ]
        in
        (try external_record_history env.codex_home record with _ -> ());
        with_notify
          (ok (J.Object [ ("importId", J.String import_id) ]))
          [
            ( "externalAgentConfig/import/completed",
              J.Object
                [
                  ("importId", J.String import_id);
                  ("itemTypeResults", J.Array []);
                ] );
          ])
  | "externalAgentConfig/import/recordHistory" -> (
      (* strict decode (deepening79): rejected records write
         no history *)
      match Catalog_wiring.record_history_of_params params with
      | Error message -> no_notify (invalid message)
      | Ok (provider_id, results) ->
          let import_id = fresh_login_id state in
          let flatten key =
            List.concat_map (fun r -> array_field r key) results
          in
          let record =
            J.Object
              [
                ("importId", J.String import_id);
                ("providerId", J.String provider_id);
                ("completedAtMs", J.Number (Int64.to_string (now_ms ())));
                ("successes", J.Array (flatten "successes"));
                ("failures", J.Array (flatten "failures"));
              ]
          in
          (try external_record_history env.codex_home record
           with exn ->
             ignore exn);
          no_notify (ok (J.Object [ ("importId", J.String import_id) ])))
  | "externalAgentConfig/import/readHistories" ->
      no_notify
        (ok
           (J.Object
              [
                ( "data",
                  J.Array (external_read_histories env.codex_home) );
                ("connectors", J.Array []);
              ]))
  (* ----- thread sample / prediction / guardian / plan ----- *)
  | "thread/sample" -> (
      (* strict decode first (deepening80), then the
         thread_sample.rs validation wording verbatim *)
      match Account_wiring.thread_sample_of_params params with
      | Error message -> no_notify (invalid message)
      | Ok decoded ->
          let thread_id = decoded.Account_wiring.thread_id in
          if
            not
              (nonblank decoded.Account_wiring.expected_turn_id
              && nonblank decoded.Account_wiring.prompt)
          then
            no_notify
              (invalid
                 "thread/sample requires a nonblank expectedTurnId and \
                  prompt")
          else if not (env.thread_exists thread_id) then
            no_notify
              (invalid (Printf.sprintf "thread not found: %s" thread_id))
          else
            no_notify
              (invalid "sample source must be a persistent root thread"))
  | "thread/sample/cancel" -> (
      (* ThreadSampleCancelParams { requestId } (deny_unknown_fields);
         RequestId is string or integer.  Cancel is idempotent:
         unknown/repeated ids still return the empty response,
         but a missing/wrong-typed requestId rejects (deepening79)
         and records nothing. *)
      match Catalog_wiring.sample_cancel_of_params params with
      | Error message -> no_notify (invalid message)
      | Ok request_id ->
          Hashtbl.replace state.sample_cancels request_id ();
          no_notify empty)
  | "thread/prediction/request" -> (
      (* strict decode first (deepening80); upstream then
         answers method-not-found, never a fabricated
         prediction payload *)
      match Account_wiring.thread_prediction_of_params params with
      | Error message -> no_notify (invalid message)
      | Ok (_thread_id, _source_turn_id) ->
          no_notify
            (Error
               (R.method_not_found
                  Account_wiring.prediction_not_implemented_error)))
  | "thread/guardianReview" -> (
      (* strict decode first (deepening80): toolCall required,
         null rootEvidence is absent; then load_thread, then
         the Guardian V3 rootEvidence rejection *)
      match Account_wiring.guardian_review_of_params params with
      | Error message -> no_notify (invalid message)
      | Ok (thread_id, root_evidence) ->
          if not (env.thread_exists thread_id) then
            no_notify
              (invalid (Printf.sprintf "thread not found: %s" thread_id))
          else if env.thread_direct_input_blocked thread_id then
            (* thread_guardian_review (unit round 13):
               direct-input gate after load, before the
               provider check / rootEvidence rejection *)
            no_notify
              (invalid
                 Codex_appserver_unit_direct_input_gate_arms_semantics
                 .direct_input_error)
          else if Option.is_some root_evidence then
            no_notify
              (invalid
                 "Guardian V3 recorded review does not support rootEvidence")
          else
            no_notify
              (internal "Guardian review failed: no guardian session"))
  | "thread/prepareApprovedPlan" -> (
      (* strict decode first (deepening80); upstream order is
         load_thread, markdown 1<<20 cap, then the
         attachmentPath absolute check *)
      match Account_wiring.prepare_approved_plan_of_params params with
      | Error message -> no_notify (invalid message)
      | Ok (thread_id, markdown, attachment_path) ->
          if not (env.thread_exists thread_id) then
            no_notify
              (invalid
                 (Printf.sprintf "thread not found: %s" thread_id))
          else if env.thread_direct_input_blocked thread_id then
            (* thread_prepare_approved_plan (unit round 13):
               direct-input gate after load, before the
               markdown cap / attachmentPath check *)
            no_notify
              (invalid
                 Codex_appserver_unit_direct_input_gate_arms_semantics
                 .direct_input_error)
          else if
            String.length markdown
            > Account_wiring.max_user_input_text_chars
          then
            no_notify
              (invalid
                 (Account_wiring.markdown_too_large_error
                    (String.length markdown)))
          else if
            match attachment_path with
            | Some path -> Filename.is_relative path
            | None -> false
          then
            no_notify
              (invalid
                 "`attachmentPath` must be absolute on the app server")
          else
            no_notify
              (invalid
                 "failed to prepare the approved plan: no approved \
                  plan"))
  | "account/login/start" -> login_start env state params
  | "feedback/upload" -> feedback_upload env state params
  | _ -> None

(* ---------- gateway_oauth_notifications.rs ---------- *)

(* provider_status: Succeeded only when every session succeeded;
   status_fields projects (status, error) for the changed
   notification. *)
type gateway_auth_status =
  | Gateway_not_required
  | Gateway_pending
  | Gateway_succeeded
  | Gateway_failed of string

let gateway_provider_status statuses =
  match statuses with
  | [] -> None
  | _ ->
      if List.for_all (fun s -> s = Gateway_succeeded) statuses then
        Some Gateway_succeeded
      else if
        List.exists
          (function Gateway_failed _ -> true | _ -> false)
          statuses
      then
        List.find_opt
          (function Gateway_failed _ -> true | _ -> false)
          statuses
      else Some Gateway_pending

let gateway_status_fields = function
  | Gateway_not_required -> ("notRequired", None)
  | Gateway_pending -> ("pending", None)
  | Gateway_succeeded -> ("succeeded", None)
  | Gateway_failed error -> ("failed", Some error)

(* ---------- account_notifications.rs payload ---------- *)

let account_login_completed_notification ~login_id ~success ~error =
  ( "account/login/completed",
    J.Object
      [
        ("loginId", J.opt_string login_id);
        ("success", J.Bool success);
        ("error", J.opt_string error);
      ] )

(* ---------- external_agent_migration/protocol.rs ---------- *)

let external_detect_response items connectors =
  J.Object [ ("items", J.Array items); ("connectors", J.Array connectors) ]

let external_completed_notification ~import_id ~item_type_results =
  ( "externalAgentConfig/import/completed",
    J.Object
      [
        ("importId", J.String import_id);
        ("itemTypeResults", J.Array item_type_results);
      ] )

(* ---------- thread_sample.rs registry ---------- *)

(* SampleResponseRegistry: cancel marks the sample id; a late
   generate_sample completion for a cancelled id is dropped with
   "sample canceled". *)
let sample_is_cancelled state sample_id =
  Hashtbl.mem state.sample_cancels sample_id

let sample_completion_error state sample_id =
  if sample_is_cancelled state sample_id then Some "sample canceled"
  else None
