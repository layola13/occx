(* app-server dispatch skeleton (OCCX-021 minimal closed loop),
   transcribed from upstream (baseline 52baeae):
   - app-server/src/message_processor.rs: deserialize_client_request
     ("Invalid request: {err}"), reject_removed_permission_profile,
     handle_client_request / dispatch_initialized_client_request
     ("Not initialized", experimental gate), process_notification
     (log-only), process_response / process_error routing.
   - app-server/src/request_processors/initialize_processor.rs:
     "Already initialized", clientInfo.name header validation
     wording, InitializeResponse construction.
   - app-server-transport/src/transport/stdio.rs + mod.rs: stdio
     newline-delimited JSON, parse_incoming_message drops
     undecodable lines, DEFAULT_LISTEN_URL "stdio://", listen URL
     error wording.
   Second pass: thread/turn state lives in codex_thread_store
   (core execution via its core_hook, wired by the integrator to
   codex_turn), the other ~190 methods dispatch to
   codex_processors, transports to codex_transport (stdio/unix/
   websocket).  Permissions_history-backend methods keep the upstream stub shape
   -32601 "{wire} is not implemented yet" with reasons registered
   in codex_processors.stub_reason / codex_inventory.
   Rollout persistence in codex_thread_store (deep round);
   model catalog, resolved config
   (core/config/provider tracks). *)

module J = Codex_json
module R = Codex_rpc
module P = Codex_protocol
module M = Codex_methods
module Store = Codex_thread_store
module Processors = Codex_processors
module Transport = Codex_transport
module Dispatch_semantics = Codex_appserver_dispatch_semantics
module Params = Codex_params
module Settings_value_wiring =
  Codex_appserver_unit_settings_value_semantics
module Turn_input_value_wiring =
  Codex_appserver_unit_turn_input_value_semantics
module Remote_image_wiring =
  Codex_appserver_unit_remote_image_gate_semantics
module List_cursor_wiring =
  Codex_appserver_unit_list_cursor_value_semantics
module Turn_roots_wiring =
  Codex_appserver_unit_turn_roots_override_semantics
module Permissions_profile_wiring =
  Codex_appserver_unit_permissions_profile_gate_semantics
module Disabled_plugins_wiring =
  Codex_appserver_unit_disabled_plugin_ids_semantics

type config = {
  codex_home : string;
  user_agent : string;
  cli_version : string;
  cwd : string;
  default_model : string option;
  default_model_provider : string;
  (* Depth pass: integrator-supplied resolved-config JSON object
     (v2/config.rs Config shape, camelCase fields) served by
     config/read over the all-null base, and model catalog entries
     (v2/model.rs Model JSON) served by model/list.  None/[] keep
     the previous empty shapes. *)
  resolved_config : J.t option;
  model_catalog : J.t list;
  approval_policy : string;
  approvals_reviewer : string;
  sandbox_policy : J.t;
}

let default_config =
  {
    codex_home =
      (match Sys.getenv_opt "CODEX_HOME" with
      | Some dir -> dir
      | None ->
          Filename.concat
            (match Sys.getenv_opt "HOME" with Some h -> h | None -> ".")
            ".codex");
    (* upstream get_codex_user_agent() is
       "{originator}/{version} ({os} {os_version}; {arch}) {ua}"
       plus "; {client_name}; {client_version}" suffix
       (login/src/auth/default_client.rs); exact value needs the
       version/originator tracks. *)
    user_agent = "codex_cli_rs/0.0.0-p0";
    cli_version = "0.0.0-p0";
    cwd = Sys.getcwd ();
    default_model = None;
    default_model_provider = "openai";
    resolved_config = None;
    model_catalog = [];
    approval_policy = "on-request";
    approvals_reviewer = "user";
    sandbox_policy = Store.default_sandbox_policy;
  }

type thread_state = Store.thread

type session = {
  config : config;
  mutable initialized : P.initialize_params option;
  mutable received_initialized_notification : bool;
  store : Store.store;
  mutable processors : Processors.context option;
  pending_server_responses : (string, (J.t, R.error) result) Hashtbl.t;
  mutable remote_status_sent : bool;
  mutable next_server_request_id : int;
  mutable mcp_registry : Codex_mcp_client.registry;
}

let create_session config =
  let store = Store.create () in
  Store.hydrate_from_rollouts store ~codex_home:config.codex_home;
  {
    config;
    initialized = None;
    received_initialized_notification = false;
    store;
    processors = None;
    pending_server_responses = Hashtbl.create 16;
    remote_status_sent = false;
    next_server_request_id = 0;
    mcp_registry = Codex_mcp_client.create_registry [];
  }

let experimental_api_enabled session =
  match session.initialized with
  | Some params -> params.P.capabilities.P.experimental_api
  | None -> false

let now_seconds () = int_of_float (Unix.time ())

let fresh_id session prefix = Store.fresh_id session.store prefix

(* Outgoing messages produced while handling one incoming message,
   in wire order (notifications may precede the response, as with
   thread/started and turn/started upstream). *)
type outcome = { messages : R.message list }

let respond id result = R.Response { id; result }
let respond_error id error = R.Error_message { id; error }

let notify method_ params = R.Notification { method_; params = Some params }

(* DeliveryPolicy filtering (transport.rs select, via
   codex_appserver_dispatch_semantics): experimental notifications dropped when
   the connection did not opt in (checked before opt-out),
   then optOutNotificationMethods.  emittedAtMs envelope
   applied by codex_transport. *)
let server_notification session wire params =
  let policy =
    match session.initialized with
    | Some parsed ->
        Some
          {
            Dispatch_semantics.experimental_api = parsed.P.capabilities.P.experimental_api;
            opted_out =
              Option.value
                parsed.P.capabilities.P.opt_out_notification_methods
                ~default:[];
            broadcasts_open = true;
          }
    | None -> None
  in
  if
    Dispatch_semantics.delivery_select ~policy ~audience:Dispatch_semantics.Targeted
      ~kind:(Dispatch_semantics.Outgoing_notification wire)
  then [ notify wire params ]
  else []

(* ---------- initialize ---------- *)

(* HeaderValue::from_str validation, exact predicate in
   codex_appserver_dispatch_semantics (empty and obs-text are valid).  Wording
   verbatim from initialize_processor.rs. *)
let valid_header_value = Dispatch_semantics.valid_header_value

(* get_codex_user_agent (login/src/auth/default_client.rs):
   "{originator}/{version} ({os} {os_version}; {arch}) {term}"
   + " ({client_name}; {client_version})" suffix, originator =
   clientInfo.name for originating clients.  OS from
   /etc/os-release (os_info crate: NAME + VERSION_ID normalized
   to x.y.z), arch from uname -m, term from TERM_PROGRAM[/_VERSION]
   else TERM (terminal-detection user_agent_token). *)
let os_release_field key =
  match open_in "/etc/os-release" with
  | exception Sys_error _ -> None
  | ic ->
      let found = ref None in
      (try
         while !found = None do
           let line = input_line ic in
           match String.index_opt line '=' with
           | Some i when String.sub line 0 i = key ->
               let value =
                 String.sub line (i + 1) (String.length line - i - 1)
               in
               let value =
                 if
                   String.length value >= 2
                   && value.[0] = '"'
                   && value.[String.length value - 1] = '"'
                 then String.sub value 1 (String.length value - 2)
                 else value
               in
               found := Some value
           | _ -> ()
         done
       with End_of_file -> ());
      close_in ic;
      !found

let normalize_os_version version =
  let parts =
    String.split_on_char '.' version
    |> List.map (fun part ->
           match int_of_string_opt part with
           | Some n -> string_of_int n
           | None -> part)
  in
  let parts =
    match parts with
    | [ a ] -> [ a; "0"; "0" ]
    | [ a; b ] -> [ a; b; "0" ]
    | a :: b :: c :: _ -> [ a; b; c ]
    | [] -> [ "0"; "0"; "0" ]
  in
  String.concat "." parts

let machine_arch () =
  match
    Unix.open_process_args_in "uname" [| "uname"; "-m" |]
  with
  | exception Unix.Unix_error _ -> "unknown"
  | ic ->
      let arch =
        match input_line ic with
        | line -> String.trim line
        | exception End_of_file -> "unknown"
      in
      ignore (Unix.close_process_in ic);
      if arch = "" then "unknown" else arch

let terminal_token () =
  match Sys.getenv_opt "TERM_PROGRAM" with
  | Some program when program <> "" -> (
      match Sys.getenv_opt "TERM_PROGRAM_VERSION" with
      | Some version when version <> "" -> program ^ "/" ^ version
      | _ -> program)
  | _ -> (
      match Sys.getenv_opt "TERM" with
      | Some term when term <> "" -> term
      | _ -> "unknown")

let codex_user_agent session (parsed : P.initialize_params) =
  (* initialize_processor sets the default originator from
     clientInfo.name (unless CODEX_INTERNAL_ORIGINATOR_OVERRIDE
     is set, then set_default_originator is a no-op) and the
     "{name}; {version}" suffix, then get_codex_user_agent()
     builds "{originator}/{cli_version} ({os} {ver}; {arch})
     {term} ({name}; {version})".  A prebuilt
     config.user_agent from the integrator carries the
     codex_cli_rs originator and no suffix, so it is never
     echoed verbatim here. *)
  let originator =
    match Sys.getenv_opt "CODEX_INTERNAL_ORIGINATOR_OVERRIDE" with
    | Some value when value <> "" -> value
    | _ -> parsed.P.client_info.P.name
  in
  let os_name =
      Option.value (os_release_field "NAME") ~default:"Linux"
    in
    let os_version =
      normalize_os_version
        (Option.value (os_release_field "VERSION_ID") ~default:"0")
    in
    Printf.sprintf "%s/%s (%s %s; %s) %s (%s; %s)" originator
      session.config.cli_version os_name
      os_version (machine_arch ()) (terminal_token ())
      parsed.P.client_info.P.name parsed.P.client_info.P.version

(* RemoteControlStatusChangedNotification queued by
   finish_json_initialize after the initialized notification:
   status disabled until remote control enrolls, serverName is
   the hostname, installationId persists in
   CODEX_HOME/installation_id (uuid, created on first use). *)
let installation_id codex_home =
  let path = Filename.concat codex_home "installation_id" in
  match open_in path with
  | ic ->
      let id =
        match input_line ic with
        | line -> String.trim line
        | exception End_of_file -> ""
      in
      close_in ic;
      if id <> "" then id else Store.uuid_v7 ()
  | exception Sys_error _ ->
      let id = Store.uuid_v7 () in
      (try
         Store.mkdir_p_rollout codex_home;
         let oc = open_out path in
         output_string oc id;
         output_char oc '\n';
         close_out oc
       with Sys_error _ -> ());
      id

let remote_control_status_notification session =
  J.Object
    [
      ("status", J.String "disabled");
      ("serverName", J.String (Unix.gethostname ()));
      ( "installationId",
        J.String (installation_id session.config.codex_home) );
      ("environmentId", J.Null);
    ]

let handle_initialize session id params =
  (* deserialize first (message_processor), then Already, then
     clientInfo.name header validation (initialize_processor) *)
  match P.initialize_params_of_json params with
  | Error err ->
      [ respond_error id (R.invalid_request ("Invalid request: " ^ err)) ]
  | Ok parsed -> (
      match session.initialized with
      | Some _ -> [ respond_error id (R.invalid_request "Already initialized") ]
      | None ->
          let name = parsed.P.client_info.P.name in
          if not (valid_header_value name) then
            [
              respond_error id
                (R.invalid_request
                   (Printf.sprintf
                      "Invalid clientInfo.name: '%s'. Must be a valid HTTP \
                       header value."
                      name));
            ]
          else begin
            session.initialized <- Some parsed;
            let response : P.initialize_response =
              {
                user_agent = codex_user_agent session parsed;
                codex_home = session.config.codex_home;
                platform_family = "unix";
                platform_os = "linux";
              }
            in
            [ respond id (P.initialize_response_to_json response) ]
          end)

(* ---------- core method skeletons ---------- *)

let thread_json session (thread : thread_state) =
  Store.thread_json ~cli_version:session.config.cli_version thread

(* ThreadStartResponse / ThreadResumeResponse shared tail.  Defaults
   transcribed: approvalPolicy "on-request" (AskForApproval::OnRequest
   default, kebab-case), approvalsReviewer "user"
   (ApprovalsReviewer::User default), sandbox
   {"type":"workspace-write"} (SandboxPolicy tagged kebab-case,
   default fields skipped), multiAgentMode "explicitRequestOnly"
   (MultiAgentMode default).  Values must come from resolved
   config (OCCX-006/023), not constants. *)
(* ThreadStartResponse / ThreadResumeResponse shared tail, in
   declaration order.  Values come from the thread's resolved
   settings (thread/start overrides over session config), the
   config_snapshot upstream. *)
let thread_response_tail session (thread : thread_state) =
  ignore session;
  [
    ("model", J.String (Option.value thread.Store.model ~default:""));
    ("modelProvider", J.String thread.Store.model_provider);
    ("serviceTier", J.Null);
    ( "disabledPluginIds",
      Disabled_plugins_wiring.to_json thread.Store.disabled_plugin_ids
    );
    ("cwd", J.String thread.Store.cwd);
    ( "runtimeWorkspaceRoots",
      J.Array
        (List.map (fun root -> J.String root)
           (Store.effective_roots thread)) );
    ("instructionSources", J.Array []);
    ("approvalPolicy", thread.Store.approval_policy);
    ("approvalsReviewer", J.String thread.Store.approvals_reviewer);
    ("sandbox", thread.Store.sandbox_policy);
    ("activePermissionProfile", thread.Store.active_permission_profile);
    ("reasoningEffort", J.opt_string thread.Store.reasoning_effort);
  ]

(* UserInput::Text serializes text_elements (snake_case wire,
   default []) in ThreadItem userMessage content; client input
   may omit it or send textElements. *)
let normalize_user_input = function
  | J.Array items ->
      J.Array
        (List.map
           (fun item ->
             match item with
             | J.Object fields
               when J.string_field "type" item = Some "text" ->
                 let elements =
                   match J.find "text_elements" item with
                   | Some _ as found -> found
                   | None -> J.find "textElements" item
                 in
                 J.Object
                   (List.filter
                      (fun (key, _) ->
                        key <> "text_elements"
                        && key <> "textElements")
                      fields
                   @ [
                       ( "text_elements",
                         Option.value elements ~default:(J.Array []) );
                     ])
             | other -> other)
           items)
  | other -> other

let originator_of_session session =
  match session.initialized with
  | Some parsed -> Some parsed.P.client_info.P.name
  | None -> None

(* ---------- thread/start inner gates (fix round 7) ----------
   thread_start_task loads config in a background task and any
   failure is reported as the request error (526); implicit
   project trust persists [projects."<git-root>"] trust_level
   to config.toml when the five upstream conditions hold (527;
   disableImplicitProjectTrust is source-new, oracle alpha.9
   ignores the field and still trusts -- CONTRACT section 7
   drift, source behavior copied). *)
let read_text_opt path =
  try
    let ic = open_in_bin path in
    let text = really_input_string ic (in_channel_length ic) in
    close_in ic;
    Some text
  with Sys_error _ | End_of_file -> None

let config_toml_text session =
  Option.value
    (read_text_opt
       (Filename.concat session.config.codex_home "config.toml"))
    ~default:""

let git_root_of cwd =
  let rec go dir =
    if Sys.file_exists (Filename.concat dir ".git") then Some dir
    else
      let parent = Filename.dirname dir in
      if parent = dir then None else go parent
  in
  go cwd

let toml_section_trust_set text root =
  let header = Printf.sprintf "[projects.%S]" root in
  let lines = String.split_on_char '\n' text in
  let rec go in_section = function
    | [] -> false
    | line :: rest ->
        let trimmed = String.trim line in
        if trimmed = header then go true rest
        else if in_section && String.length trimmed > 0 && trimmed.[0] = '['
        then false
        else if
          in_section
          && String.length trimmed >= 11
          && String.sub trimmed 0 11 = "trust_level"
        then true
        else go in_section rest
  in
  go false lines

let configured_provider_ids text =
  let prefix = "[model_providers." in
  String.split_on_char '\n' text
  |> List.filter_map (fun line ->
         let trimmed = String.trim line in
         if
           String.length trimmed > String.length prefix
           && String.sub trimmed 0 (String.length prefix) = prefix
           && trimmed.[String.length trimmed - 1] = ']'
         then
           let name =
             String.sub trimmed (String.length prefix)
               (String.length trimmed - String.length prefix - 1)
           in
           let name = String.trim name in
           let name =
             if
               String.length name >= 2
               && name.[0] = '"'
               && name.[String.length name - 1] = '"'
             then String.sub name 1 (String.length name - 2)
             else name
           in
           (* sub-tables [model_providers.x.auth] belong to x *)
           Some
             (match String.index_opt name '.' with
             | Some i -> String.sub name 0 i
             | None -> name)
         else None)

let builtin_provider_ids =
  [
    "openai";
    "amazon-bedrock";
    "amazon-bedrock-runtime";
    "gcp";
    "ollama";
    "lmstudio";
  ]

let provider_known session provider =
  List.mem provider builtin_provider_ids
  || List.mem provider
       (configured_provider_ids (config_toml_text session))

let serde_type_name = function
  | J.Number text ->
      if String.contains text '.' || String.contains text 'e'
         || String.contains text 'E'
      then Printf.sprintf "floating point `%s`" text
      else Printf.sprintf "integer `%s`" text
  | J.Bool b -> Printf.sprintf "boolean `%b`" b
  | J.String s -> Printf.sprintf "string %S" s
  | J.Array _ -> "sequence"
  | J.Object _ -> "map"
  | J.Null -> "unit"

(* config override typed validation for the scalar keys the
   config loader deserializes first (config.toml schema);
   wording is the toml/serde error the oracle surfaces *)
let config_override_error raw =
  match J.find "config" raw with
  | Some (J.Object fields) ->
      let string_keys =
        [
          "model";
          "model_provider";
          "approval_policy";
          "approvals_reviewer";
          "sandbox_mode";
          "personality";
          "service_tier";
          "model_reasoning_effort";
          "model_reasoning_summary";
          "model_verbosity";
          "web_search";
          "chatgpt_base_url";
          "openai_base_url";
          "oss_provider";
          "profile";
          "cli_auth_credentials_store";
          "mcp_oauth_credentials_store";
          "forced_login_method";
          "forced_chatgpt_workspace_id";
          "history_persistence";
          "file_opener";
          "tui_notification_method";
          "tui_notification_condition";
        ]
      in
      let bool_keys =
        [
          "hide_agent_reasoning";
          "show_raw_agent_reasoning";
          "disable_paste_burst";
          "check_for_update_on_startup";
          "allow_login_shell";
          "project_doc_fallback_filenames";
        ]
      in
      List.find_map
        (fun (key, value) ->
          if List.mem key string_keys then
            match value with
            | J.String _ | J.Null -> None
            | other ->
                Some
                  (Printf.sprintf
                     "failed to load configuration: invalid type: \
                      %s, expected a string\nin `%s`\n"
                     (serde_type_name other) key)
          else if List.mem key bool_keys && key <> "project_doc_fallback_filenames"
          then
            match value with
            | J.Bool _ | J.Null -> None
            | other ->
                Some
                  (Printf.sprintf
                     "failed to load configuration: invalid type: \
                      %s, expected a boolean\nin `%s`\n"
                     (serde_type_name other) key)
          else None)
        fields
  | _ -> None


(* Resolved-config defaults for thread/start (fix round 13,
   entry 645): upstream loads the full config per thread
   (core config/mod.rs) -- model falls back to the catalog
   default (models-manager get_default_model), the implicit
   built-in permission profile is :workspace only for a
   project with an explicit trust_level (trusted or
   untrusted) and :read-only otherwise
   (default_builtin_permission_profile_name), a legacy
   sandbox_mode / sandbox param clears the active profile,
   and default_permissions / permissions select a named or
   built-in profile.  Precedence: explicit params >
   params.config overrides > config.toml user layer >
   integrator session defaults > built-in/catalog/trust. *)
let user_config_json session =
  match
    Codex_appserver_config_origins.load_user_layer
      ~codex_home:session.config.codex_home
  with
  | Some layer -> layer.Codex_appserver_config_origins.value
  | None -> J.Object []

let project_trust_level config cwd =
  let lookup path =
    match J.find "projects" config with
    | Some projects -> (
        match J.find path projects with
        | Some entry -> J.string_field "trust_level" entry
        | None -> None)
    | None -> None
  in
  match lookup cwd with
  | Some _ as found -> found
  | None -> (
      match git_root_of cwd with
      | Some root -> lookup root
      | None -> None)

type resolved_thread_defaults = {
  model : string option;
  model_provider : string;
  approval_policy : J.t;
  approvals_reviewer : string;
  sandbox_policy : J.t;
  active_permission_profile : J.t;
  reasoning_effort : string option;
}

let resolve_thread_defaults session raw cwd =
  let user = user_config_json session in
  let overrides =
    match J.find "config" raw with
    | Some (J.Object _ as config) -> config
    | _ -> J.Object []
  in
  let pick key =
    match J.string_field key overrides with
    | Some _ as found -> found
    | None -> J.string_field key user
  in
  let catalog =
    if session.config.model_catalog = [] then
      Codex_appserver_catalog_registry.bundled_model_catalog
    else session.config.model_catalog
  in
  let model =
    match J.string_field "model" raw with
    | Some _ as found -> found
    | None -> (
        match pick "model" with
        | Some _ as found -> found
        | None -> (
            match session.config.default_model with
            | Some _ as found -> found
            | None ->
                Codex_appserver_catalog_registry
                .default_model_of_catalog catalog))
  in
  let model_provider =
    match J.string_field "modelProvider" raw with
    | Some provider -> provider
    | None ->
        Option.value (pick "model_provider")
          ~default:session.config.default_model_provider
  in
  let approval_policy =
    match J.find "approvalPolicy" raw with
    | Some (J.String _ as policy) -> policy
    | Some (J.Object _ as policy) -> policy
    | _ -> (
        match pick "approval_policy" with
        | Some policy -> J.String policy
        | None -> J.String session.config.approval_policy)
  in
  let approvals_reviewer =
    match J.string_field "approvalsReviewer" raw with
    | Some reviewer -> reviewer
    | None ->
        Option.value (pick "approvals_reviewer")
          ~default:session.config.approvals_reviewer
  in
  (* Protected-model auto review (requirements.toml
     [auto_review] required_on_models, config constraint.rs):
     the reviewer is forced to auto_review on start/resume/fork
     defaults, and with guardian_approval disabled the load
     fails naming the model (deepening61). *)
  let protected_model =
    match model with
    | None -> None
    | Some model_name -> (
        let requirements =
          match
            read_text_opt
              (Filename.concat session.config.codex_home
                 "requirements.toml")
          with
          | None -> J.Object []
          | Some text -> (
              match
                Codex_appserver_config_origins.parse_toml text
              with
              | Ok value -> value
              | Error _ -> J.Object [])
        in
        match J.find "auto_review" requirements with
        | Some review -> (
            match J.find "required_on_models" review with
            | Some (J.Array models)
              when List.exists
                     (function
                       | J.String name -> name = model_name | _ -> false)
                     models ->
                Some model_name
            | _ -> None)
        | None -> None)
  in
  let guardian_enabled =
    let feature_value config =
      match J.find "features" config with
      | Some features -> (
          match J.find "guardian_approval" features with
          | Some (J.Bool enabled) -> Some enabled
          | Some (J.Object inner) -> (
              match List.assoc_opt "enabled" inner with
              | Some (J.Bool enabled) -> Some enabled
              | _ -> None)
          | _ -> None)
      | None -> None
    in
    match feature_value overrides with
    | Some enabled -> enabled
    | None -> Option.value (feature_value user) ~default:true
  in
  let approvals_reviewer =
    if protected_model <> None && guardian_enabled then "auto_review"
    else approvals_reviewer
  in
  let reasoning_effort =
    match J.string_field "model_reasoning_effort" overrides with
    | Some _ as found -> found
    | None -> J.string_field "model_reasoning_effort" user
  in
  (* merged config view for named-profile resolution:
     params.config [permissions] wins over the user layer *)
  let profile_config =
    match J.find "permissions" overrides with
    | Some _ ->
        J.Object
          [ ("permissions", Option.get (J.find "permissions" overrides)) ]
    | None -> user
  in
  let sandbox_result =
    match J.string_field "sandbox" raw with
    | Some mode -> Ok (Store.sandbox_policy_of_mode mode, J.Null)
    | None -> (
        match J.string_field "permissions" raw with
        | Some profile ->
            Store.resolve_permission_profile profile_config profile
        | None -> (
            match pick "default_permissions" with
            | Some profile ->
                Store.resolve_permission_profile profile_config profile
            | None -> (
                match pick "sandbox_mode" with
                | Some mode ->
                    Ok (Store.sandbox_policy_of_mode mode, J.Null)
                | None ->
                    if
                      session.config.sandbox_policy
                      <> Store.default_sandbox_policy
                    then
                      Ok (session.config.sandbox_policy, J.Null)
                    else
                      let profile =
                        match project_trust_level user cwd with
                        | Some ("trusted" | "untrusted") ->
                            ":workspace"
                        | _ -> ":read-only"
                      in
                      Store.resolve_permission_profile user profile)))
  in
  match sandbox_result with
  | _ when protected_model <> None && not guardian_enabled ->
      Error
        (Codex_appserver_requirements_policy_decision_semantics
         .auto_review_error (Option.get protected_model))
  | Error message ->
      Error ("failed to load configuration: " ^ message)
  | Ok (sandbox_policy, active_permission_profile) ->
      Ok
        {
          model;
          model_provider;
          approval_policy;
          approvals_reviewer;
          sandbox_policy;
          active_permission_profile;
          reasoning_effort;
        }

(* resolve_turn_environment_requests + validate_environment_ids_
   and_cwds (request_processors.rs / environment_selection.rs):
   per-environment cwd/root absolute-path syntax first (in
   request order), then cwd size (8 KiB), duplicate ids and
   registered-id checks.  The local environment is always
   registered; environment/add registrations live on the
   processors context.  Upstream tests:
   thread_start_rejects_{unknown,relative,oversized}_
   environment_*, turn_start_rejects_unknown_environment_*;
   oracle alpha.9 wording byte-identical. *)
let absolute_path_syntax path =
  let len = String.length path in
  (len > 0 && path.[0] = '/')
  || (len >= 3
      && ((path.[0] >= 'A' && path.[0] <= 'Z')
         || (path.[0] >= 'a' && path.[0] <= 'z'))
      && path.[1] = ':'
      && (path.[2] = '\\' || path.[2] = '/'))
  || (len >= 2 && path.[0] = '\\' && path.[1] = '\\')

let environment_request_error session raw =
  match J.find "environments" raw with
  | Some (J.Array environments) ->
      let parsed =
        List.filter_map
          (fun env ->
            match J.string_field "environmentId" env with
            | Some environment_id ->
                Some
                  ( environment_id,
                    Option.value (J.string_field "cwd" env)
                      ~default:"",
                    match J.find "runtimeWorkspaceRoots" env with
                    | Some (J.Array roots) ->
                        List.filter_map
                          (function
                            | J.String root -> Some root | _ -> None)
                          roots
                    | _ -> [] )
            | None -> None)
          environments
      in
      let syntax_error =
        List.find_map
          (fun (environment_id, cwd, roots) ->
            if not (absolute_path_syntax cwd) then
              Some
                (Printf.sprintf
                   "invalid cwd for environment `%s`: path `%s` \
                    does not use absolute POSIX or Windows path \
                    syntax"
                   environment_id cwd)
            else
              List.find_map
                (fun root ->
                  if absolute_path_syntax root then None
                  else
                    Some
                      (Printf.sprintf
                         "invalid runtime workspace root for \
                          environment `%s`: path `%s` does not \
                          use absolute POSIX or Windows path \
                          syntax"
                         environment_id root))
                roots)
          parsed
      in
      (match syntax_error with
      | Some _ as error -> error
      | None ->
          let known environment_id =
            environment_id = "local"
            ||
            match session.processors with
            | Some ctx ->
                Hashtbl.mem ctx.Processors.environments
                  environment_id
            | None -> false
          in
          let rec validate seen = function
            | [] -> None
            | (environment_id, cwd, _) :: rest ->
                if String.length cwd > 8 * 1024 then
                  Some
                    "turn environment working directory exceeds \
                     the maximum size"
                else if List.mem environment_id seen then
                  Some
                    (Printf.sprintf
                       "duplicate turn environment id `%s`"
                       environment_id)
                else if not (known environment_id) then
                  Some
                    (Printf.sprintf
                       "unknown turn environment id `%s`"
                       environment_id)
                else validate (environment_id :: seen) rest
          in
          validate [] parsed)
  | _ -> None

(* validate_dynamic_tools (thread_processor.rs): identifier
   pattern/length, reserved mcp + Responses namespaces,
   duplicate names/namespaces, deferLoading needs a namespace,
   singleton-null input schema.  Upstream tests:
   validate_dynamic_tools_* (thread_processor_tests);
   oracle alpha.9 wording byte-identical. *)
let dynamic_tools_error raw =
  let reserved_namespaces =
    [
      "api_tool"; "browser"; "computer"; "container";
      "file_search"; "functions"; "image_gen"; "multi_tool_use";
      "python"; "python_user_visible"; "submodel_delegator";
      "terminal"; "tool_search"; "web";
    ]
  in
  let identifier_error label max_len value =
    let valid_char c =
      (c >= 'a' && c <= 'z')
      || (c >= 'A' && c <= 'Z')
      || (c >= '0' && c <= '9')
      || c = '_' || c = '-'
    in
    if not (String.for_all valid_char value) then
      Some
        (Printf.sprintf
           "%s must match ^[a-zA-Z0-9_-]+$ to match Responses \
            API: %s"
           label value)
    else if String.length value > max_len then
      Some
        (Printf.sprintf
           "%s must be at most %d characters to match Responses \
            API: %s"
           label max_len value)
    else None
  in
  let validate_tool namespace seen tool =
    let name =
      Option.value (J.string_field "name" tool) ~default:""
    in
    let trimmed = String.trim name in
    if trimmed = "" then
      Error "dynamic tool name must not be empty"
    else if trimmed <> name then
      Error
        (Printf.sprintf
           "dynamic tool name has leading/trailing whitespace: %s"
           name)
    else
      match
        identifier_error "dynamic tool name" 128 name
      with
      | Some error -> Error error
      | None ->
          if name = "mcp" || String.starts_with ~prefix:"mcp__" name
          then
            Error
              (Printf.sprintf "dynamic tool name is reserved: %s"
                 name)
          else if List.mem name seen then
            Error
              (match namespace with
              | Some namespace ->
                  Printf.sprintf
                    "duplicate dynamic tool name in namespace \
                     %s: %s"
                    namespace name
              | None ->
                  Printf.sprintf "duplicate dynamic tool name: %s"
                    name)
          else if
            J.bool_field "deferLoading" tool = Some true
            && namespace = None
          then
            Error
              (Printf.sprintf
                 "deferred dynamic tool must include a namespace: \
                  %s"
                 name)
          else if
            match J.find "inputSchema" tool with
            | Some schema ->
                J.string_field "type" schema = Some "null"
            | None -> false
          then
            Error
              (Printf.sprintf
                 "dynamic tool input schema is not supported for \
                  %s: tool input schema must not be a singleton \
                  null type"
                 name)
          else Ok (name :: seen)
  in
  match J.find "dynamicTools" raw with
  | Some (J.Array specs) ->
      let rec loop seen_tools seen_namespaces = function
        | [] -> None
        | spec :: rest -> (
            match J.string_field "type" spec with
            | Some "namespace" -> (
                let name =
                  Option.value (J.string_field "name" spec)
                    ~default:""
                in
                let trimmed = String.trim name in
                let description =
                  Option.value
                    (J.string_field "description" spec)
                    ~default:""
                in
                let tools =
                  match J.find "tools" spec with
                  | Some (J.Array tools) -> tools
                  | _ -> []
                in
                if trimmed = "" then
                  Some "dynamic tool namespace must not be empty"
                else if trimmed <> name then
                  Some
                    (Printf.sprintf
                       "dynamic tool namespace has \
                        leading/trailing whitespace: %s"
                       name)
                else
                  match
                    identifier_error "dynamic tool namespace" 64
                      name
                  with
                  | Some error -> Some error
                  | None ->
                      if String.length description > 1024 then
                        Some
                          "dynamic tool namespace description \
                           must be at most 1024 characters"
                      else if
                        name = "mcp"
                        || String.starts_with ~prefix:"mcp__" name
                      then
                        Some
                          (Printf.sprintf
                             "dynamic tool namespace is \
                              reserved: %s"
                             name)
                      else if List.mem name reserved_namespaces
                      then
                        Some
                          (Printf.sprintf
                             "dynamic tool namespace collides \
                              with a reserved Responses API \
                              namespace: %s"
                             name)
                      else if List.mem name seen_namespaces then
                        Some
                          (Printf.sprintf
                             "duplicate dynamic tool namespace: \
                              %s"
                             name)
                      else if tools = [] then
                        Some
                          (Printf.sprintf
                             "dynamic tool namespace must \
                              contain at least one tool: %s"
                             name)
                      else
                        let rec validate_all seen = function
                          | [] -> Ok seen
                          | tool :: tools -> (
                              match
                                validate_tool (Some name) seen
                                  tool
                              with
                              | Ok seen ->
                                  validate_all seen tools
                              | Error _ as error -> error)
                        in
                        match validate_all [] tools with
                        | Error error -> Some error
                        | Ok _ ->
                            loop seen_tools
                              (name :: seen_namespaces) rest)
            | _ -> (
                match validate_tool None seen_tools spec with
                | Error error -> Some error
                | Ok seen_tools ->
                    loop seen_tools seen_namespaces rest))
      in
      loop [] [] specs
  | _ -> None

let rec handle_thread_start session id params =
  match
    Codex_appserver_unit_thread_start_decode_semantics.start_gate_error
      params
  with
  | Some message -> [ respond_error id (R.invalid_request message) ]
  | None -> handle_thread_start_gated session id params

and handle_thread_start_gated session id params =
  let p = P.thread_start_params_of_json params in
  let raw = match params with Some json -> json | None -> J.Object [] in
  (* sandbox + permissions conflict, verbatim (thread_start_inner) *)
  if
    J.find "sandbox" raw <> None
    && J.find "permissions" raw <> None
    && J.find "sandbox" raw <> Some J.Null
    && J.find "permissions" raw <> Some J.Null
  then
    [
      respond_error id
        (R.invalid_request "`permissions` cannot be combined with `sandbox`");
    ]
  else if
    match J.string_field "projectId" raw with
    | Some "" -> true
    | _ -> false
  then
    [ respond_error id (R.invalid_request "projectId must not be empty") ]
  else if
    match J.string_field "projectId" raw with
    | Some project_id ->
        not (Hashtbl.mem session.store.Store.projects project_id)
    | None -> false
  then
    [
      respond_error id
        (R.invalid_request
           (Printf.sprintf "project not found: %s"
              (Option.value (J.string_field "projectId" raw)
                 ~default:"")));
    ]
  else if
    (* daybreakEnabled is staged until persistence; ephemeral
       threads reject it (cyber_access_program.rs) *)
    Option.value p.P.ephemeral ~default:false
    && J.bool_field "daybreakEnabled" raw <> None
  then
    [
      respond_error id
        (R.invalid_request
           "daybreakEnabled is not supported for ephemeral threads");
    ]
  else if environment_request_error session raw <> None then
    [
      respond_error id
        (R.invalid_request
           (Option.value
              (environment_request_error session raw)
              ~default:""));
    ]
  else if dynamic_tools_error raw <> None then
    [
      respond_error id
        (R.invalid_request
           (Option.value (dynamic_tools_error raw) ~default:""));
    ]
  else if config_override_error raw <> None then
    [
      respond_error id
        (R.invalid_request
           (Option.value (config_override_error raw) ~default:""));
    ]
  else if
    match
      match p.P.model_provider with
      | Some _ as provider -> provider
      | None -> (
          match J.find "config" raw with
          | Some config -> J.string_field "model_provider" config
          | None -> None)
    with
    | Some provider -> not (provider_known session provider)
    | None -> false
  then
    let provider =
      match p.P.model_provider with
      | Some provider -> provider
      | None -> (
          match J.find "config" raw with
          | Some config ->
              Option.value
                (J.string_field "model_provider" config)
                ~default:""
          | None -> "")
    in
    [
      respond_error id
        (R.invalid_request
           (Printf.sprintf
              "failed to load configuration: Model provider `%s` \
               not found"
              provider));
    ]
  else if
    (* implicit trust gate: explicit cwd, no explicit isolated
       instructions, project (git root) without a trust_level,
       permissions that can write the cwd (workspace-write /
       danger-full-access / external); read-only never trusts *)
    let cwd = p.P.cwd in
    let isolated =
      J.bool_field "isolatedDynamicTools" raw = Some true
      && J.string_field "baseInstructions" raw <> None
      && J.string_field "developerInstructions" raw <> None
    in
    let sandbox_mode =
      match J.string_field "sandbox" raw with
      | Some mode -> mode
      | None -> (
          (* resolved default is :read-only unless the project
             carries a trust_level or config selects a writable
             profile/mode (entry 645) *)
          match
            resolve_thread_defaults session raw
              (Option.value p.P.cwd ~default:session.config.cwd)
          with
          | Ok defaults -> (
              match J.string_field "type" defaults.sandbox_policy with
              | Some "workspaceWrite" -> "workspace-write"
              | Some "dangerFullAccess" -> "danger-full-access"
              | _ -> "read-only")
          | Error _ -> "read-only")
    in
    (match cwd with
    | Some cwd when not isolated && sandbox_mode <> "read-only" -> (
        match git_root_of cwd with
        | Some root ->
            not
              (toml_section_trust_set (config_toml_text session) root)
        | None -> false)
    | _ -> false)
    && J.bool_field "disableImplicitProjectTrust" raw = Some true
  then
    [
      respond_error id
        (R.invalid_request
           "thread start would implicitly trust the project");
    ]
  else
    let () =
      (* persist implicit trust (set_project_trust_level):
         append the projects table for the git root; failure
         continues with in-memory trust upstream, so ignore *)
      match p.P.cwd with
      | Some cwd
        when J.bool_field "disableImplicitProjectTrust" raw <> Some true
             && (match
                   resolve_thread_defaults session raw cwd
                 with
                | Ok defaults ->
                    J.string_field "type" defaults.sandbox_policy
                    <> Some "readOnly"
                | Error _ -> false) -> (
          match git_root_of cwd with
          | Some root
            when not
                   (toml_section_trust_set
                      (config_toml_text session) root) -> (
              try
                let path =
                  Filename.concat session.config.codex_home
                    "config.toml"
                in
                let oc =
                  open_out_gen
                    [ Open_append; Open_creat; Open_binary ]
                    0o644 path
                in
                Printf.fprintf oc
                  "\n[projects.%S]\ntrust_level = \"trusted\"\n" root;
                close_out oc
              with Sys_error _ -> ())
          | _ -> ())
      | _ -> ()
    in
    let cwd = Option.value p.P.cwd ~default:session.config.cwd in
    match resolve_thread_defaults session raw cwd with
    | Error message -> [ respond_error id (R.invalid_request message) ]
    | Ok defaults ->
    let thread =
      Store.create_thread session.store ~model:defaults.model
        ~model_provider:defaults.model_provider ~cwd
        ~ephemeral:(Option.value p.P.ephemeral ~default:false)
        ~approval_policy:defaults.approval_policy
        ~approvals_reviewer:defaults.approvals_reviewer
        ~sandbox_policy:defaults.sandbox_policy
        ~active_permission_profile:
          defaults.active_permission_profile
        ?reasoning_effort:defaults.reasoning_effort
        ?history_mode:(J.string_field "historyMode" raw)
        ?originator:(originator_of_session session)
        ?daybreak_enabled:(J.bool_field "daybreakEnabled" raw)
        ()
    in
    thread.Store.rollout_path <-
      Store.rollout_path_for ~codex_home:session.config.codex_home
        thread;
    (match
       Codex_appserver_unit_thread_resume_decode_semantics
       .native_roots_of_params raw
     with
    | Ok (Some roots) ->
        thread.Store.runtime_workspace_roots <- Some roots;
        thread.Store.saved_roots_cwd <- Some thread.Store.cwd
    | _ -> ());
    (* explicit environment selection is the live selection
       reported by start/read/list/resume (deepening64) *)
    (match J.find "environments" raw with
    | Some (J.Array _ as selection) ->
        thread.Store.environment_selection <-
          Some (Store.normalize_environment_selection selection)
    | _ -> ());
    thread.Store.isolated <-
      J.bool_field "isolatedDynamicTools" raw = Some true
      && J.string_field "baseInstructions" raw <> None
      && J.string_field "developerInstructions" raw <> None;
    let result =
      J.Object
        ([ ("thread", thread_json session thread) ]
        @ thread_response_tail session thread
        @ [ ("multiAgentMode", J.String "explicitRequestOnly") ])
    in
    (* send_response before ThreadStarted (thread_start_task) *)
    [ respond id result ]
    @ server_notification session "thread/started"
        (J.Object [ ("thread", thread_json session thread) ])

let handle_thread_resume_inner session id params =
  match P.thread_resume_params_of_json params with
  | Error err ->
      [ respond_error id (R.invalid_request ("Invalid request: " ^ err)) ]
  | Ok p -> (
      (* thread_resume_inner precedence (thread_processor.rs):
         history > non-empty path > thread_id for a non-running
         thread; a running thread is rejoined only after its
         stored rollout is read, so an ephemeral running thread
         has no rollout to resume and an archived stored thread
         reports the unarchive wording.  A non-empty path on a
         running thread is a consistency check against the
         active rollout path. *)
      let raw = p.P.raw in
      let history = J.find "history" raw in
      let requested_path =
        match p.P.path with Some "" | None -> None | Some path -> Some path
      in
      let existing = Store.find session.store p.P.thread_id in
      let no_rollout thread_id =
        Printf.sprintf "no rollout found for thread id %s" thread_id
      in
      let archived_message thread_id =
        Printf.sprintf
          "session %s is archived. Run `codex unarchive %s` to \
           unarchive it first."
          thread_id thread_id
      in
      let normalize_path path =
        let absolute =
          if Filename.is_relative path then
            Filename.concat (Sys.getcwd ()) path
          else path
        in
        let rec go acc = function
          | [] -> List.rev acc
          | ("" | ".") :: rest -> go acc rest
          | ".." :: rest ->
              go (match acc with _ :: tail -> tail | [] -> []) rest
          | part :: rest -> go (part :: acc) rest
        in
        "/" ^ String.concat "/" (go [] (String.split_on_char '/' absolute))
      in
      let path_is_archived path =
        let archived_root =
          normalize_path
            (Filename.concat session.config.codex_home
               Store.archived_sessions_subdir)
        in
        let normalized = normalize_path path in
        String.length normalized > String.length archived_root
        && String.sub normalized 0 (String.length archived_root + 1)
           = archived_root ^ "/"
      in
      let load_rollout path =
        match Store.read_rollout_lines path with
        | Error _ -> Error (no_rollout p.P.thread_id)
        | Ok (lines, _skipped) -> (
            match Store.thread_of_rollout_lines lines with
            | Error _ -> Error (no_rollout p.P.thread_id)
            | Ok parsed ->
                let archived = path_is_archived path in
                let thread =
                  match Store.find session.store parsed.Store.id with
                  | Some existing_thread -> existing_thread
                  | None ->
                      if archived then parsed
                      else Store.add_thread session.store parsed
                in
                thread.Store.rollout_path <- Some path;
                if archived then thread.Store.archived <- true;
                if thread.Store.name = None then
                  thread.Store.name <-
                    Store.find_thread_name
                      ~codex_home:session.config.codex_home
                      thread.Store.id;
                Ok thread)
      in
      let candidate =
        match history with
        | Some (J.Array items) -> (
            match existing with
            | Some thread when thread.Store.loaded ->
                Error
                  (Printf.sprintf
                     "cannot resume thread %s with history while it \
                      is already running"
                     thread.Store.id)
            | _ ->
                if items = [] then Error "history must not be empty"
                else if
                  Codex_appserver_unit_thread_resume_decode_semantics
                  .roots_gate_error raw
                  <> None
                then
                  (* native_runtime_workspace_roots runs after
                     the history load, before the fresh thread
                     is created or persisted (round 5) *)
                  Error
                    (Option.value
                       (Codex_appserver_unit_thread_resume_decode_semantics
                        .roots_gate_error raw)
                       ~default:"")
                else if
                  (* config load for the fresh thread (unit
                     round 22): an unresolvable permissions
                     profile (or other defaults error) rejects
                     before creation/persistence instead of
                     being swallowed into read-only defaults *)
                  match
                    resolve_thread_defaults session raw
                      (Option.value p.P.cwd
                         ~default:session.config.cwd)
                  with
                  | Error _ -> true
                  | Ok _ -> false
                then
                  Error
                    (match
                       resolve_thread_defaults session raw
                         (Option.value p.P.cwd
                            ~default:session.config.cwd)
                     with
                    | Error message -> message
                    | Ok _ -> "")
                else
                  (* InitialHistory::Forked: history instantiates a
                     fresh thread and ignores thread_id.  Turn
                     reconstruction from ResponseItems remains the
                     registered 537/549 inner-body residual. *)
                  let approval_policy =
                    match J.find "approvalPolicy" raw with
                    | Some (J.String _ as policy)
                    | Some (J.Object _ as policy) ->
                        policy
                    | _ -> J.String session.config.approval_policy
                  in
                  let defaults =
                    match
                      resolve_thread_defaults session raw
                        (Option.value p.P.cwd
                           ~default:session.config.cwd)
                    with
                    | Ok defaults -> defaults
                    | Error _ ->
                        {
                          model = session.config.default_model;
                          model_provider =
                            session.config.default_model_provider;
                          approval_policy;
                          approvals_reviewer =
                            session.config.approvals_reviewer;
                          sandbox_policy =
                            Store.sandbox_policy_of_mode "read-only";
                          active_permission_profile =
                            Store.active_profile_json ":read-only"
                              None;
                          reasoning_effort = None;
                        }
                  in
                  let thread =
                    Store.create_thread session.store
                      ~model:
                        (match p.P.model with
                        | Some _ as model -> model
                        | None -> defaults.model)
                      ~model_provider:
                        (Option.value
                           (J.string_field "modelProvider" raw)
                           ~default:
                             session.config.default_model_provider)
                      ~cwd:
                        (Option.value p.P.cwd
                           ~default:session.config.cwd)
                      ~ephemeral:false ~approval_policy
                      ~approvals_reviewer:
                        (Option.value
                           (J.string_field "approvalsReviewer" raw)
                           ~default:session.config.approvals_reviewer)
                      ~sandbox_policy:defaults.sandbox_policy
                      ~active_permission_profile:
                        defaults.active_permission_profile
                      ?reasoning_effort:defaults.reasoning_effort
                      ?originator:(originator_of_session session)
                      ()
                  in
                  (match
                     Codex_appserver_unit_thread_resume_decode_semantics
                     .native_roots_of_params raw
                   with
                  | Ok (Some roots) ->
                      thread.Store.runtime_workspace_roots <-
                        Some roots;
                      thread.Store.saved_roots_cwd <-
                        Some thread.Store.cwd
                  | _ -> ());
                  thread.Store.rollout_path <-
                    Store.rollout_path_for
                      ~codex_home:session.config.codex_home thread;
                  (* preview from the first user ResponseItem
                     (preview_from_rollout_items) appears only in
                     the resume response thread object; the stored
                     preview stays empty, so thread/read, list
                     and later resumes report "" (oracle probe,
                     entry 621).  History resume materializes the
                     fresh rollout incl. the response_items. *)
                  let history_preview =
                    (match
                       List.find_map
                         (fun item ->
                           if
                             J.string_field "type" item
                             = Some "message"
                             && J.string_field "role" item
                                = Some "user"
                           then
                             match J.find "content" item with
                             | Some (J.Array parts) ->
                                 List.find_map
                                   (fun part ->
                                     match
                                       J.string_field "text" part
                                     with
                                     | Some _ as text -> text
                                     | None ->
                                         J.string_field "input_text"
                                           part)
                                   parts
                             | _ -> None
                           else None)
                         items
                     with
                    | Some text -> text
                    | None -> "")
                  in
                  ignore
                    (Store.persist_thread
                       ~codex_home:session.config.codex_home
                       ~cli_version:session.config.cli_version
                       ~originator:
                         (Option.value
                            (originator_of_session session)
                            ~default:"codex_cli_rs")
                       thread);
                  Store.append_history_rollout_items thread items;
                  Ok (thread, false, true, history_preview))
        | Some J.Null | None -> (
            match existing with
            | Some thread when thread.Store.loaded ->
                if
                  thread.Store.list_turns_unsupported
                  && thread.Store.turns = []
                then
                  (* read includeTurns persisted the session_meta
                     but no turn rows: resume (either turns
                     mode) hits the unsupported list_turns,
                     deprecation notice first when full-history
                     hydration was requested (entry 656) *)
                  Error
                    ("\x00list-turns\x00"
                    ^ if p.P.exclude_turns then "0" else "1")
                else if thread.Store.ephemeral then
                  Error (no_rollout thread.Store.id)
                else if thread.Store.archived then
                  Error (archived_message thread.Store.id)
                else if
                  (* a running thread that never materialized
                     (no turn/goal/name yet) has no rollout to
                     resume from (resume_running_thread probe) *)
                  match thread.Store.rollout_path with
                  | Some path -> not (Sys.file_exists path)
                  | None ->
                      Store.find_rollout_path
                        ~codex_home:session.config.codex_home
                        thread.Store.id
                      = None
                then Error (no_rollout thread.Store.id)
                else if thread.Store.isolated then
                  Error "cannot resume an explicitly isolated thread"
                else (
                  match requested_path with
                  | None ->
                      Ok
                        ( thread,
                          thread.Store.history_mode = "paginated",
                          false, "" )
                  | Some requested -> (
                      let active_path =
                        match thread.Store.rollout_path with
                        | Some _ as path -> path
                        | None ->
                            Store.find_rollout_path
                              ~codex_home:session.config.codex_home
                              thread.Store.id
                      in
                      match active_path with
                      | Some active
                        when normalize_path requested
                             <> normalize_path active ->
                          Error
                            (Printf.sprintf
                               "cannot resume running thread %s \
                                with stale path: requested `%s`, \
                                active `%s`"
                               thread.Store.id requested active)
                      | _ ->
                          Ok
                            ( thread,
                              thread.Store.history_mode = "paginated",
                              false, "" )))
            | _ -> (
                let path =
                  match requested_path with
                  | Some _ as path -> path
                  | None ->
                      Store.find_rollout_path
                        ~codex_home:session.config.codex_home
                        p.P.thread_id
                in
                match path with
                | None -> Error (no_rollout p.P.thread_id)
                | Some path -> (
                    match load_rollout path with
                    | Error _ as error -> error
                    | Ok thread ->
                        if
                          thread.Store.history_mode = "paginated"
                          && requested_path <> None
                        then
                          match
                            Store.find_rollout_path
                              ~codex_home:session.config.codex_home
                              thread.Store.id
                          with
                          | Some current
                            when normalize_path path
                                 <> normalize_path current ->
                              Error
                                (Printf.sprintf
                                   "cannot resume paginated thread \
                                    %s with stale path: requested \
                                    %s, current %s; omit path and \
                                    resume by thread id"
                                   thread.Store.id path current)
                          | _ ->
                              if thread.Store.archived then
                                Error
                                  (archived_message thread.Store.id)
                              else if thread.Store.ephemeral then
                                Error (no_rollout thread.Store.id)
                              else Ok (thread, true, false, "")
                        else if thread.Store.archived then
                          Error (archived_message thread.Store.id)
                        else if thread.Store.ephemeral then
                          Error (no_rollout thread.Store.id)
                        else
                          Ok
                            ( thread,
                              thread.Store.history_mode = "paginated",
                              false, "" ))))
        | Some _ ->
            Error
              "Invalid request: invalid type: expected a sequence \
               for field `history`"
      in
      let candidate =
        match candidate with
        | Ok (thread, _, history_instantiated, _)
          when (not history_instantiated)
               && (not thread.Store.loaded)
               && thread.Store.subagent_thread_spawn
               && thread.Store.multi_agent_version = Some "v2" ->
            (* ensure_multi_agent_v2_child_loaded: a child that
               is not in the parent's live agent graph cannot be
               attached even when the parent thread is loaded
               (oracle crafted-rollout probe); the live-spawn
               attach itself is core supply *)
            Error
              "cannot resume an unloaded multi-agent v2 \
               sub-agent through its parent; resume the parent \
               first, or use thread/read to inspect it"
        | other -> other
      in
      (* round 5: native_runtime_workspace_roots fail-closed on
         the cold arm (after history/source load, so no-rollout
         wording wins) and the running arm (inside
         collect_resume_override_mismatches, after stale-path
         and isolated checks); the history arm gates before
         thread creation above.  A relative root rejects
         instead of resuming under the stored roots. *)
      let candidate =
        match candidate with
        | Ok _
          when Codex_appserver_unit_thread_resume_decode_semantics
               .roots_gate_error raw
               <> None ->
            Error
              (Option.value
                 (Codex_appserver_unit_thread_resume_decode_semantics
                  .roots_gate_error raw)
                 ~default:"")
        | other -> other
      in
      (* 542 workspace-root restore: explicit runtimeWorkspaceRoots
         win; otherwise saved roots retarget from the saved cwd
         to an explicit resume cwd (replace_path_and_deduplicate)
         and validate as absolute local paths, wording verbatim.
         Running-thread resume keeps its live snapshot. *)
      let candidate =
        match candidate with
        | Ok (thread, _, history_instantiated, _)
          when (not history_instantiated) && not thread.Store.loaded -> (
            match
              Codex_appserver_unit_thread_resume_decode_semantics
              .native_roots_of_params raw
            with
            | Ok (Some roots) ->
                thread.Store.runtime_workspace_roots <- Some roots;
                thread.Store.saved_roots_cwd <-
                  Some
                    (Option.value p.P.cwd ~default:thread.Store.cwd);
                candidate
            | _ -> (
                match thread.Store.runtime_workspace_roots with
                | None -> candidate
                | Some saved_roots ->
                    let saved_cwd =
                      Option.value thread.Store.saved_roots_cwd
                        ~default:thread.Store.cwd
                    in
                    let resume_cwd =
                      Option.value p.P.cwd ~default:saved_cwd
                    in
                    let retarget root =
                      if root = saved_cwd then resume_cwd
                      else if
                        String.length root > String.length saved_cwd
                        && String.sub root 0
                             (String.length saved_cwd + 1)
                           = saved_cwd ^ "/"
                      then
                        resume_cwd
                        ^ String.sub root (String.length saved_cwd)
                            (String.length root
                           - String.length saved_cwd)
                      else root
                    in
                    let restored =
                      List.fold_right
                        (fun root acc ->
                          let root = retarget root in
                          if List.mem root acc then acc else root :: acc)
                        saved_roots []
                    in
                    match
                      List.find_opt
                        (fun root -> Filename.is_relative root)
                        restored
                    with
                    | Some root ->
                        Error
                          ("\x00invalid-params\x00"
                          ^ Printf.sprintf
                             "cannot restore workspace root `%s` on \
                              this host: path is not absolute: %s. \
                              Pass `runtimeWorkspaceRoots` with \
                              valid local paths or an empty list."
                             root root)
                    | None ->
                        thread.Store.runtime_workspace_roots <-
                          Some restored;
                        thread.Store.saved_roots_cwd <-
                          Some resume_cwd;
                        candidate))
        | other -> other
      in
      (* unit round 22: a cold resume loads config with
         default_permissions = permissions (after the roots
         guards, config_load_error wording); an unresolvable
         profile rejects before the thread is loaded or
         approval/cwd/sandbox overrides land.  A running
         resume ignores the override under its live snapshot
         (collect_resume_override_mismatches); the history
         arm already propagated its config-load error
         before creation above. *)
      let candidate =
        match candidate with
        | Ok (thread, _, history_instantiated, _)
          when (not history_instantiated)
               && Permissions_profile_wiring
                  .resume_permissions_arm
                    ~running:thread.Store.loaded
                    ~history_instantiated
                  = Permissions_profile_wiring.Resume_loads_config
               && Permissions_profile_wiring
                  .permissions_gate_error
                    ~honor_config_override:true
                    ~user_config:(user_config_json session) raw
                  <> None ->
            Error
              (Option.value
                 (Permissions_profile_wiring.permissions_gate_error
                    ~honor_config_override:true
                    ~user_config:(user_config_json session) raw)
                 ~default:"")
        | other -> other
      in
      match candidate with
      | Error message ->
          let list_turns_marker = "\x00list-turns\x00" in
          if
            String.length message > String.length list_turns_marker
            && String.sub message 0 (String.length list_turns_marker)
               = list_turns_marker
          then
            (if
               String.sub message (String.length list_turns_marker)
                 (String.length message
                - String.length list_turns_marker)
               = "1"
             then
               server_notification session "deprecationNotice"
                 (J.Object
                    [
                      ( "summary",
                        J.String
                          "Full-history hydration is deprecated                            for paginated threads; use                            `excludeTurns: true`, then page with                            `thread/turns/list` and                            `thread/items/list`." );
                      ("details", J.Null);
                    ])
             else [])
            @ [
                respond_error id
                  (R.method_not_found
                     "list_turns is not supported yet");
              ]
          else
          let marker = "\x00invalid-params\x00" in
          if
            String.length message > String.length marker
            && String.sub message 0 (String.length marker) = marker
          then
            [
              respond_error id
                (R.invalid_params
                   (String.sub message (String.length marker)
                      (String.length message - String.length marker)));
            ]
          else [ respond_error id (R.invalid_request message) ]
      | Ok (thread, paginated_resume, history_instantiated, history_preview) ->
          (* overrides restore only on a fresh load; resuming a
             running thread keeps its live snapshot
             (thread_resume_running isolated) *)
          let was_loaded = thread.Store.loaded in
          if not was_loaded then begin
            (* cold resume selects fresh environment defaults
               rather than reviving the old selection *)
            thread.Store.environment_selection <- None;
            let raw =
              match params with Some json -> json | None -> J.Object []
            in
            (match J.string_field "model" raw with
            | Some model -> thread.Store.model <- Some model
            | None -> ());
            (match J.string_field "modelProvider" raw with
            | Some provider -> thread.Store.model_provider <- provider
            | None -> ());
            (match J.string_field "cwd" raw with
            | Some cwd -> thread.Store.cwd <- cwd
            | None -> ());
            (match J.find "approvalPolicy" raw with
            | Some (J.String _ as policy) ->
                thread.Store.approval_policy <- policy
            | Some (J.Object _ as policy) ->
                thread.Store.approval_policy <- policy
            | _ -> ());
            (match J.string_field "approvalsReviewer" raw with
            | Some reviewer ->
                thread.Store.approvals_reviewer <- reviewer
            | None -> ());
            (match J.string_field "sandbox" raw with
            | Some mode ->
                thread.Store.sandbox_policy <-
                  Store.sandbox_policy_of_mode mode;
                thread.Store.active_permission_profile <- J.Null
            | None -> (
                match J.string_field "permissions" raw with
                | Some profile -> (
                    match
                      Store.resolve_permission_profile
                        (Permissions_profile_wiring
                         .profile_config_of_params
                           ~honor_config_override:true
                           ~user_config:(user_config_json session)
                           raw)
                        profile
                    with
                    | Ok (sandbox, active) ->
                        thread.Store.sandbox_policy <- sandbox;
                        thread.Store.active_permission_profile <-
                          active
                    | Error _ -> ())
                | None -> ()))
          end;
          (* a resumed thread's model resolves against the
             catalog default when persisted metadata has none,
             and the resume writes it back to stored metadata
             (cold read then reports it; entry 656) *)
          if thread.Store.model = None then
            thread.Store.model <- session.config.default_model;
          thread.Store.stored_model <- thread.Store.model;
          thread.Store.loaded <- true;
          let include_turns = not p.P.exclude_turns in
          let stored_preview = thread.Store.preview in
          if history_preview <> "" then
            thread.Store.preview <- history_preview;
          let result =
            J.Object
              ([
                 ( "thread",
                   Store.thread_json
                     ~cli_version:session.config.cli_version
                     ~include_turns thread );
               ]
              @ thread_response_tail session thread
              @ [
                  ( "collaborationMode",
                    J.Object
                      [
                        ("mode", J.String "default");
                        ( "settings",
                          J.Object
                            [
                              ( "model",
                                J.String
                                  (Option.value thread.Store.model
                                     ~default:"") );
                              ("reasoning_effort", J.Null);
                              ("developer_instructions", J.Null);
                            ] );
                      ] );
                  ("multiAgentMode", J.String "explicitRequestOnly");
                  ("initialTurnsPage", J.Null);
                  ( "turnsBackwardsCursor",
                    match List.rev thread.Store.turns with
                    | last :: _ when last.Store.ordinal >= 0 ->
                        J.String
                          (J.to_string
                             (J.Object
                                [
                                  ( "requestedThreadId",
                                    J.String thread.Store.id );
                                  ( "rolloutOrdinal",
                                    J.int last.Store.ordinal );
                                  ("includeAnchor", J.Bool true);
                                  ( "scope",
                                    J.Object
                                      [
                                        ( "kind",
                                          J.String "turns" );
                                      ] );
                                ]))
                    | _ -> J.Null );
                  ( "itemsBackwardsCursor",
                    match List.rev thread.Store.turns with
                    | last :: _ when last.Store.ordinal >= 0 ->
                        J.String
                          (J.to_string
                             (J.Object
                                [
                                  ( "requestedThreadId",
                                    J.String thread.Store.id );
                                  ( "rolloutOrdinal",
                                    J.int
                                      (last.Store.ordinal
                                      + List.length last.Store.items) );
                                  ("includeAnchor", J.Bool true);
                                  ( "scope",
                                    J.Object
                                      [
                                        ( "kind",
                                          J.String
                                            "itemsByCreatedAtOrdinal" );
                                      ] );
                                ]))
                    | _ -> J.Null );
                  ("itemsRevision", J.Null);
                ])
          in
          thread.Store.preview <- stored_preview;
          (* history-instantiated resume announces idle status
             before the response and emits no goal snapshot *)
          (if history_instantiated || not was_loaded then
             server_notification session "thread/status/changed"
               (J.Object
                  [
                    ("threadId", J.String thread.Store.id);
                    ( "status",
                      J.Object [ ("type", J.String "idle") ] );
                  ])
           else [])
          @
          (* paginated full-history hydration deprecation notice
             precedes the response (thread_resume) *)
          (if include_turns && paginated_resume
           then
             server_notification session "deprecationNotice"
               (J.Object
                  [
                    ( "summary",
                      J.String
                        "Full-history hydration is deprecated for \
                         paginated threads; use `excludeTurns: true`, \
                         then page with `thread/turns/list` and \
                         `thread/items/list`." );
                    ("details", J.Null);
                  ])
           else [])
          @ [ respond id result ]
          (* restored-usage replay + goal snapshot follow the
             response (send_thread_token_usage_update_to_
             connection, emit_resume_goal_snapshot);
             excludeTurns is the cheap path and skips usage *)
          @ (if include_turns then
               match
                 ( thread.Store.last_token_usage,
                   List.rev thread.Store.turns )
               with
               | Some usage, last :: _ ->
                   server_notification session
                     "thread/tokenUsage/updated"
                     (J.Object
                        [
                          ("threadId", J.String thread.Store.id);
                          ("turnId", J.String last.Store.id);
                          ("tokenUsage", usage);
                        ])
               | _ -> []
             else [])
          @ (match thread.Store.goal with
               | Some goal ->
                   server_notification session "thread/goal/updated"
                  (J.Object
                     [
                       ("threadId", J.String thread.Store.id);
                       ("turnId", J.Null);
                       ("goal", Store.goal_json thread.Store.id goal);
                     ])
               | None ->
                   server_notification session "thread/goal/cleared"
                     (J.Object
                        [ ("threadId", J.String thread.Store.id) ])))

(* Item lifecycle notifications (v2/item.rs
   ItemStarted/CompletedNotification { item, threadId, turnId,
   startedAtMs/completedAtMs }). *)
(* round 5: resume head guard -- sandbox+permissions conflict
   precedes the running probe and history load
   (thread_resume_inner), so it rejects before no-rollout
   wording instead of sandbox silently winning. *)
let handle_thread_resume session id params =
  let raw = match params with Some json -> json | None -> J.Object [] in
  if
    Codex_appserver_unit_thread_resume_decode_semantics
    .sandbox_permissions_conflict raw
  then
    [
      respond_error id
        (R.invalid_request
           Codex_appserver_unit_thread_resume_decode_semantics
           .conflict_error);
    ]
  else handle_thread_resume_inner session id params

let now_ms () = Int64.of_float (Unix.gettimeofday () *. 1000.0)

let item_event session thread_id turn_id wire item =
  let stamp_field =
    if wire = "item/started" then "startedAtMs" else "completedAtMs"
  in
  server_notification session wire
    (J.Object
       [
         ("item", item);
         ("threadId", J.String thread_id);
         ("turnId", J.String turn_id);
         (stamp_field, J.Number (Int64.to_string (now_ms ())));
       ])

let thread_status_changed session thread =
  server_notification session "thread/status/changed"
    (J.Object
       [
         ("threadId", J.String thread.Store.id);
         ("status", Store.thread_status_json thread);
       ])

(* turn_processor load_thread resolves only a running thread
   from ThreadManager; a stored but unloaded (archived or
   unarchived-not-resumed) thread is "thread not found", never
   auto-resumed by turn/start|steer|interrupt. *)
let loaded_thread session thread_id =
  match Store.find session.store thread_id with
  | Some thread when thread.Store.loaded && not thread.Store.archived ->
      Some thread
  | _ -> None

let thread_not_found id thread_id =
  [
    respond_error id
      (R.invalid_request
         (Printf.sprintf "thread not found: %s" thread_id));
  ]

(* turn/start upstream order (turn_processor submission +
   bespoke_event_handling fan-out): response first (turn
   notLoaded, items [], startedAt null), then
   thread/status/changed active, turn/started (notLoaded,
   startedAt set), userMessage item/started+completed, hook
   notifications, hook items, agentMessage item/started (text
   "") -> item/agentMessage/delta chunks -> item/completed,
   trailing notifications (tokenUsage/rateLimits),
   thread/status/changed idle, turn/completed (summary view,
   last agent item only).  Error: "error" notification then
   status idle + turn/completed (failed).  All-empty hook
   result (no core wired) leaves the turn inProgress after
   turn/started + user item, for turn/steer|interrupt.
   The finished turn is persisted to rollout and marked unread
   before turn/completed is emitted. *)
(* Shared turn execution for turn/start and queue auto-start /
   queue/start (entry 646): returns the turn, pre-response
   model warnings, and the post-response fan-out. *)
let execute_turn session thread input_json client_turn_id
    root_turn_id =
          if thread.Store.preview = "" then
            thread.Store.preview <- Store.preview_of_input input_json;
          let turn =
            (* clientUserMessageId is the userMessage clientId
               only; Turn.clientTurnId stays None on turn/start
               and queue paths (turn_processor /
               thread_queue_processor client_turn_id: None) *)
            Store.start_turn session.store thread ?root_turn_id
              input_json
          in
          let user_item =
            J.Object
              [
                ("type", J.String "userMessage");
                ("id", J.String (fresh_id session "item"));
                ("clientId", J.opt_string client_turn_id);
                ("content", normalize_user_input input_json);
              ]
          in
          turn.Store.items <- turn.Store.items @ [ user_item ];
          (* maybe_emit_model_warnings_for_turn (turn_context.rs):
             a model slug with no catalog metadata is Synthetic
             origin and warns before the turn/start response.
             Known = integrator model catalog, else the bundled
             catalog families; the catalog itself is the
             provider track's. *)
          let model_warnings =
            match thread.Store.model with
            | None -> []
            | Some slug ->
                let in_catalog =
                  List.exists
                    (fun entry ->
                      J.string_field "id" entry = Some slug
                      || J.string_field "model" entry = Some slug)
                    session.config.model_catalog
                in
                let bundled_family =
                  List.exists
                    (fun prefix ->
                      String.length slug >= String.length prefix
                      && String.sub slug 0 (String.length prefix)
                         = prefix)
                    [ "gpt-5"; "gpt-6"; "gpt-4.1"; "o3"; "o4";
                      "codex-" ]
                in
                if in_catalog || bundled_family then []
                else
                  server_notification session "warning"
                    (J.Object
                       [
                         ("threadId", J.String thread.Store.id);
                         ( "message",
                           J.String
                             (Printf.sprintf
                                "Model metadata for `%s` not found. \
                                 Defaulting to fallback metadata; \
                                 this can degrade performance and \
                                 cause issues."
                                slug) );
                       ])
          in
          let started =
            thread_status_changed session thread
            @ server_notification session "turn/started"
                (J.Object
                   [
                     ("threadId", J.String thread.Store.id);
                     ( "turn",
                       Store.turn_json ~view:Store.Not_loaded turn );
                   ])
            @ item_event session thread.Store.id turn.Store.id
                "item/started" user_item
            @ item_event session thread.Store.id turn.Store.id
                "item/completed" user_item
          in
          let result =
            try session.store.Store.core.Store.run_turn thread turn
            with exn -> Store.core_error (Printexc.to_string exn)
          in
          let hook_messages =
            List.concat_map
              (fun (wire, payload) ->
                server_notification session wire payload)
              result.Store.notifications
          in
          let item_messages =
            List.concat_map
              (fun item ->
                turn.Store.items <- turn.Store.items @ [ item ];
                item_event session thread.Store.id turn.Store.id
                  "item/started" item
                @ item_event session thread.Store.id turn.Store.id
                    "item/completed" item)
              result.Store.items
          in
          let trailing_messages =
            List.concat_map
              (fun (wire, payload) ->
                server_notification session wire payload)
              result.Store.trailing_notifications
          in
          let finish_and_persist () =
            (* thread/tokenUsage/updated total feeds the
               state_5.threads.tokens_used projection *)
            List.iter
              (fun (wire, payload) ->
                if wire = "thread/tokenUsage/updated" then
                  match J.find "tokenUsage" payload with
                  | Some usage -> (
                      thread.Store.last_token_usage <- Some usage;
                      match J.find "total" usage with
                      | Some total -> (
                          match J.find "totalTokens" total with
                          | Some (J.Number n) ->
                              thread.Store.tokens_used <-
                                Option.value (int_of_string_opt n)
                                  ~default:thread.Store.tokens_used
                          | _ -> ())
                      | None -> ())
                  | None -> ())
              result.Store.trailing_notifications;
            (* goal progress accounting: tokensUsed tracks the
               thread total, timeUsedSeconds accrues turn wall
               time while the goal is active *)
            (match thread.Store.goal with
            | Some goal when goal.Store.status = "active" ->
                thread.Store.goal <-
                  Some
                    {
                      goal with
                      Store.tokens_used = thread.Store.tokens_used;
                      time_used_seconds =
                        goal.Store.time_used_seconds
                        + Option.value turn.Store.duration_ms
                            ~default:0
                          / 1000;
                      updated_at = Store.now_seconds ();
                    }
            | _ -> ());
            ignore
              (Store.persist_thread
                 ~codex_home:session.config.codex_home
                 ~cli_version:session.config.cli_version
                 ~originator:
                   (Option.value (originator_of_session session)
                      ~default:"codex_cli_rs")
                 thread);
            Store.mark_unread_turn thread turn.Store.id
          in
          let completion =
            match (result.Store.error, result.Store.final_text) with
            | Some message, _ ->
                let turn_error =
                  J.Object
                    [
                      ("message", J.String message);
                      ("codexErrorInfo", J.Null);
                      ("additionalDetails", J.Null);
                    ]
                in
                turn.Store.error <- Some turn_error;
                Store.finish_turn thread turn Store.Failed;
                finish_and_persist ();
                server_notification session "error"
                  (J.Object
                     [
                       ("error", turn_error);
                       ("willRetry", J.Bool false);
                       ("threadId", J.String thread.Store.id);
                       ("turnId", J.String turn.Store.id);
                     ])
                @ trailing_messages
                @ thread_status_changed session thread
                @ server_notification session "turn/completed"
                    (J.Object
                       [
                         ("threadId", J.String thread.Store.id);
                         ("turn", Store.turn_completed_json turn);
                       ])
            | None, Some text ->
                let item =
                  match result.Store.final_item with
                  | Some item -> item
                  | None ->
                      Codex_appserver_core_turn_adapter
                      .agent_message_item
                        ~id:(fresh_id session "item") ~text ~phase:None
                in
                let item_id =
                  Option.value (J.string_field "id" item) ~default:""
                in
                let started_item =
                  match item with
                  | J.Object fields ->
                      J.Object
                        (List.map
                           (fun (k, v) ->
                             if k = "text" then (k, J.String "")
                             else (k, v))
                           fields)
                  | other -> other
                in
                turn.Store.items <- turn.Store.items @ [ item ];
                Store.finish_turn thread turn Store.Completed;
                finish_and_persist ();
                let deltas =
                  if result.Store.deltas = [] then [ text ]
                  else result.Store.deltas
                in
                item_event session thread.Store.id turn.Store.id
                  "item/started" started_item
                @ List.concat_map
                    (fun delta ->
                      server_notification session
                        "item/agentMessage/delta"
                        (J.Object
                           [
                             ("threadId", J.String thread.Store.id);
                             ("turnId", J.String turn.Store.id);
                             ("itemId", J.String item_id);
                             ("delta", J.String delta);
                           ]))
                    deltas
                @ item_event session thread.Store.id turn.Store.id
                    "item/completed" item
                @ trailing_messages
                @ (match thread.Store.goal with
                  | Some goal when goal.Store.status = "active" ->
                      server_notification session
                        "thread/goal/updated"
                        (J.Object
                           [
                             ("threadId", J.String thread.Store.id);
                             ("turnId", J.String turn.Store.id);
                             ( "goal",
                               Store.goal_json thread.Store.id goal );
                           ])
                  | _ -> [])
                @ server_notification session "thread/readState/changed"
                    (J.Object
                       [
                         ("threadId", J.String thread.Store.id);
                         ("readState", Store.read_state_json thread);
                       ])
                @ thread_status_changed session thread
                @ server_notification session "turn/completed"
                    (J.Object
                       [
                         ("threadId", J.String thread.Store.id);
                         ("turn", Store.turn_completed_json turn);
                       ])
            | None, None -> []
          in
          ( turn,
            model_warnings,
            started @ hook_messages @ item_messages @ completion )


(* additionalContext validation (turn_processor.rs +
   protocol AdditionalContextEntry::validate, deepening35):
   entries are validated in key order before any turn state or
   MCP policy changes; a named application entry or a name
   outside [a-z][a-z0-9_]{0,63} rejects the whole request with
   the verbatim upstream message at -32600. *)
let additional_context_error params =
  let module T =
    Codex_appserver_turn_input_client_metadata_semantics
  in
  match params with
  | None -> None
  | Some json -> (
      match J.find "additionalContext" json with
      | None | Some J.Null -> None
      | Some (J.Object fields) ->
          let entries =
            List.map
              (fun (key, entry) ->
                ( key,
                  {
                    T.value =
                      Option.value (J.string_field "value" entry)
                        ~default:"";
                    T.kind =
                      (if J.string_field "kind" entry
                          = Some "application"
                       then T.Application
                       else T.Untrusted);
                    T.name = J.string_field "name" entry;
                  } ))
              fields
          in
          (match T.validate_context_map entries with
          | Ok () -> None
          | Error message -> Some message)
      | Some _ -> None)

(* Unit-test round 7: turn/start + turn/steer input value
   gate (turn_processor.rs): direct-input gate after load,
   then toolOutput validation and the 1<<20 text char cap
   before additionalContext, sticky overrides or execution;
   steer adds expectedTurnId non-empty and the core
   check_steer order (mismatch, non-steerable, empty). *)
let turn_direct_input_blocked (thread : Store.thread) =
  Turn_input_value_wiring.direct_input_blocked
    ~subagent_thread_spawn:thread.Store.subagent_thread_spawn
    ~multi_agent_version:thread.Store.multi_agent_version

let turn_value_error_response id = function
  | Turn_input_value_wiring.Invalid_request message ->
      [ respond_error id (R.invalid_request message) ]
  | Turn_input_value_wiring.Input_too_large actual_chars ->
      [
        respond_error id
          {
            (R.invalid_params
               Turn_input_value_wiring.input_too_large_message)
            with
            R.data =
              Some
                (Turn_input_value_wiring.input_too_large_data
                   actual_chars);
          };
      ]

let params_json = function
  | Some json -> json
  | None -> J.Object []

let handle_turn_start_decoded session id params =
  match P.turn_start_params_of_json params with
  | Error err ->
      [ respond_error id (R.invalid_request ("Invalid request: " ^ err)) ]
  | Ok p -> (
      match loaded_thread session p.P.thread_id with
      | None -> thread_not_found id p.P.thread_id
      | Some thread when turn_direct_input_blocked thread ->
          [
            respond_error id
              (R.invalid_request
                 Turn_input_value_wiring.direct_input_error);
          ]
      | Some _thread
        when Turn_input_value_wiring.turn_start_value_error
               (params_json params)
             <> None ->
          turn_value_error_response id
            (Option.get
               (Turn_input_value_wiring.turn_start_value_error
                  (params_json params)))
      | Some _thread when additional_context_error params <> None ->
          [
            respond_error id
              (R.invalid_request
                 (Option.value (additional_context_error params)
                    ~default:""));
          ]
      | Some _thread
        when environment_request_error session
               (match params with
               | Some json -> json
               | None -> J.Object [])
             <> None ->
          (* turn_start_inner resolves environments before
             starting the turn: no turn/started on rejection *)
          [
            respond_error id
              (R.invalid_request
                 (Option.value
                    (environment_request_error session
                       (match params with
                       | Some json -> json
                       | None -> J.Object []))
                    ~default:""));
          ]
      | Some _thread
        when Remote_image_wiring.tool_output_remote_image_error
               (params_json params)
             <> None ->
          (* validate_response_item_image_urls on the
             synthesized toolOutput item (round 8): after
             environment resolution, before cwd/settings
             overrides land or the turn executes *)
          [
            respond_error id
              (R.invalid_request
                 Remote_image_wiring.remote_image_url_error);
          ]
      | Some _thread
        when (match params with
              | Some json ->
                  J.find "permissions" json <> None
                  && J.find "permissions" json <> Some J.Null
                  && J.find "sandboxPolicy" json <> None
                  && J.find "sandboxPolicy" json <> Some J.Null
              | None -> false) ->
          (* build_thread_settings_overrides conflict, verbatim *)
          [
            respond_error id
              (R.invalid_request
                 "`permissions` cannot be combined with \
                  `sandboxPolicy`");
          ]
      | Some _thread
        when (match params with
              | Some json ->
                  Settings_value_wiring.sandbox_policy_gate_error json
                  <> None
              | None -> false) ->
          (* SandboxPolicy::try_to_core (round 6): relative
             writableRoots reject before sticky overrides land
             or the turn executes under the old policy *)
          [
            respond_error id
              (R.invalid_request
                 (Option.value
                    (match params with
                    | Some json ->
                        Settings_value_wiring.sandbox_policy_gate_error
                          json
                    | None -> None)
                    ~default:""));
          ]
      | Some _thread
        when (match params with
              | Some json ->
                  Permissions_profile_wiring
                  .permissions_gate_error
                    ~honor_config_override:false
                    ~user_config:(user_config_json session) json
                  <> None
              | None -> false) ->
          (* build_thread_settings_overrides profile load
             (unit round 22): an unresolvable permissions
             profile rejects via config_load_error before
             sticky overrides land or the turn executes
             under the previous sandbox *)
          [
            respond_error id
              (R.invalid_request
                 (Option.value
                    (match params with
                    | Some json ->
                        Permissions_profile_wiring
                        .permissions_gate_error
                          ~honor_config_override:false
                          ~user_config:(user_config_json session)
                          json
                    | None -> None)
                    ~default:""));
          ]
      | Some thread ->
          (* turn/start thread-settings overrides are sticky
             upstream (Op::ThreadSettings before the turn):
             cwd/approvalPolicy/approvalsReviewer/sandboxPolicy/
             permissions land on the thread record so execution
             (core hook) and later turns see them. *)
          (match params with
          | Some raw ->
              (* a turn/start environments override replaces the
                 live selection, including [] (deepening64) *)
              (match J.find "environments" raw with
              | Some (J.Array _ as selection) ->
                  thread.Store.environment_selection <-
                    Some
                      (Store.normalize_environment_selection selection)
              | _ -> ());
              let previous_cwd = thread.Store.cwd in
              let previous_roots = Store.effective_roots thread in
              let resolved_cwd =
                Settings_value_wiring.resolve_cwd_of_params
                  ~current_dir:(Sys.getcwd ())
                  ~home:(Sys.getenv_opt "HOME") raw
              in
              (* runtimeWorkspaceRoots sticky override (unit
                 round 21): explicit environments own their
                 roots and ignore the top-level input; a
                 present list (including []) replaces the
                 sticky roots deduped; absent/null preserves,
                 except a cwd-only override rewrites the
                 previous cwd in the roots.  Malformed roots
                 never reach here: typed decode rejects the
                 whole request first. *)
              (match
                 Turn_roots_wiring.roots_override_of_params
                   ~previous_cwd ~previous_roots ~resolved_cwd raw
               with
              | Turn_roots_wiring.Replace roots ->
                  thread.Store.runtime_workspace_roots <- Some roots;
                  (* default-environment override replaces any
                     previous explicit selection; None projects
                     the local default (cwd + effective roots) *)
                  thread.Store.environment_selection <- None
              | Turn_roots_wiring.Preserve
              | Turn_roots_wiring.Ignore_explicit_environments ->
                  ());
              (match resolved_cwd with
              | Some cwd -> thread.Store.cwd <- cwd
              | None -> ());
              (match J.find "approvalPolicy" raw with
              | Some (J.String _ as policy) ->
                  thread.Store.approval_policy <- policy
              | Some (J.Object _ as policy) ->
                  thread.Store.approval_policy <- policy
              | _ -> ());
              (match J.string_field "approvalsReviewer" raw with
              | Some reviewer ->
                  thread.Store.approvals_reviewer <- reviewer
              | None -> ());
              (* disabledPluginIds sticky override (unit round
                 23): present replaces (empty clears),
                 absent/null preserves; malformed values never
                 reach here (typed decode rejects first). *)
              thread.Store.disabled_plugin_ids <-
                Disabled_plugins_wiring.apply_patch
                  ~current:thread.Store.disabled_plugin_ids raw;
              (match Settings_value_wiring.sandbox_policy_core raw with
              | Ok (Some policy) ->
                  thread.Store.sandbox_policy <- policy;
                  thread.Store.active_permission_profile <- J.Null
              | _ -> (
                  match J.string_field "permissions" raw with
                  | Some profile -> (
                      match
                        Store.resolve_permission_profile
                          (user_config_json session) profile
                      with
                      | Ok (sandbox, active) ->
                          thread.Store.sandbox_policy <- sandbox;
                          thread.Store.active_permission_profile <-
                            active
                      | Error _ -> ())
                  | None -> ()))
          | None -> ());
          let input_json =
            match params with
            | Some json -> (
                match J.find "input" json with
                | Some input -> input
                | None -> J.Array [])
            | None -> J.Array []
          in
          let client_turn_id =
            match params with
            | Some json -> J.string_field "clientUserMessageId" json
            | None -> None
          in
          let root_turn_id =
            match params with
            | Some json -> J.string_field "rootTurnId" json
            | None -> None
          in
          let turn, model_warnings, rest =
            execute_turn session thread input_json client_turn_id
              root_turn_id
          in
          model_warnings
          @ [
              respond id
                (J.Object
                   [
                     ( "turn",
                       Store.turn_json ~view:Store.Not_loaded
                         ~started_at_override:None turn );
                   ]);
            ]
          @ rest)


let handle_turn_steer_decoded session id params =
  match P.turn_steer_params_of_json params with
  | Error err ->
      [ respond_error id (R.invalid_request ("Invalid request: " ^ err)) ]
  | Ok p -> (
      match loaded_thread session p.P.thread_id with
      | Some thread when turn_direct_input_blocked thread ->
          [
            respond_error id
              (R.invalid_request
                 Turn_input_value_wiring.direct_input_error);
          ]
      | Some _thread
        when Turn_input_value_wiring.turn_steer_value_error
               ~expected_turn_id:p.P.expected_turn_id
               (params_json params)
             <> None ->
          turn_value_error_response id
            (Option.get
               (Turn_input_value_wiring.turn_steer_value_error
                  ~expected_turn_id:p.P.expected_turn_id
                  (params_json params)))
      | Some _thread when additional_context_error params <> None ->
          [
            respond_error id
              (R.invalid_request
                 (Option.value (additional_context_error params)
                    ~default:""));
          ]
      | Some thread -> (
          match thread.Store.active_turn_id with
          | Some active
            when active = p.P.expected_turn_id
                 && (match Store.find_turn thread active with
                     | Some turn ->
                         Turn_input_value_wiring.non_steerable_error
                           turn.Store.kind
                         <> None
                     | None -> false) ->
              let message, data =
                Option.get
                  (Turn_input_value_wiring.non_steerable_error
                     (Option.get (Store.find_turn thread active))
                       .Store.kind)
              in
              [
                respond_error id
                  {
                    (R.invalid_request message) with
                    R.data = Some data;
                  };
              ]
          | Some active
            when active = p.P.expected_turn_id
                 && Turn_input_value_wiring
                      .empty_steer_input_error (params_json params)
                    <> None ->
              [
                respond_error id
                  (R.invalid_request "input must not be empty");
              ]
          | Some active when active = p.P.expected_turn_id ->
              let input_json =
                match params with
                | Some json -> (
                    match J.find "input" json with
                    | Some input -> input
                    | None -> J.Array [])
                | None -> J.Array []
              in
              let user_item =
                J.Object
                  [
                    ("type", J.String "userMessage");
                    ("id", J.String (fresh_id session "item"));
                    ( "clientId",
                      J.opt_string
                        (match params with
                         | Some json ->
                             J.string_field "clientUserMessageId" json
                         | None -> None) );
                    ("content", normalize_user_input input_json);
                  ]
              in
              (match Store.find_turn thread active with
              | Some turn ->
                  turn.Store.items <- turn.Store.items @ [ user_item ]
              | None -> ());
              [ respond id (J.Object [ ("turnId", J.String active) ]) ]
              @ item_event session p.P.thread_id active "item/started"
                  user_item
              @ item_event session p.P.thread_id active
                  "item/completed" user_item
          | Some active ->
              [
                respond_error id
                  (R.invalid_request
                     (Printf.sprintf
                        "expected active turn id `%s` but found `%s`"
                        p.P.expected_turn_id active));
              ]
          | None ->
              [
                respond_error id
                  (R.invalid_request "no active turn to steer");
              ])
      | None -> thread_not_found id p.P.thread_id)

let handle_turn_interrupt_decoded session id params =
  match P.turn_interrupt_params_of_json params with
  | Error err ->
      [ respond_error id (R.invalid_request ("Invalid request: " ^ err)) ]
  | Ok p -> (
      match loaded_thread session p.P.thread_id with
      | Some thread -> (
          match thread.Store.active_turn_id with
          | Some active when active <> p.P.turn_id && p.P.turn_id <> "" ->
              [
                respond_error id
                  (R.invalid_request
                     (Printf.sprintf
                        "expected active turn id %s but found %s"
                        p.P.turn_id active));
              ]
          | Some active -> (
              match Store.find_turn thread active with
              | Some turn ->
                  Store.finish_turn thread turn Store.Interrupted;
                  ignore
                    (Store.persist_thread
                       ~codex_home:session.config.codex_home
                       ~cli_version:session.config.cli_version
                       ~originator:
                         (Option.value
                            (originator_of_session session)
                            ~default:"codex_cli_rs")
                       thread);
                  (* interrupt reply precedes the TurnAborted
                     fan-out: status idle, then turn/completed *)
                  [ respond id (J.Object []) ]
                  @ thread_status_changed session thread
                  @ server_notification session "turn/completed"
                      (J.Object
                         [
                           ("threadId", J.String p.P.thread_id);
                           ("turn", Store.turn_completed_json turn);
                         ])
              | None ->
                  [
                    respond_error id
                      (R.invalid_request "no active turn to interrupt");
                  ])
          | None ->
              if p.P.turn_id = "" then
                (* startup interrupt: acknowledged on submission *)
                [ respond id (J.Object []) ]
              else
                [
                  respond_error id
                    (R.invalid_request "no active turn to interrupt");
                ])
      | None -> thread_not_found id p.P.thread_id)

(* Unit-test round 3: strict TurnStart/Steer/InterruptParams
   decode (serde derive upstream) before thread load, sticky
   approval/sandbox overrides or turn execution; a malformed
   approvalPolicy/sandboxPolicy/cwd/environments rejects
   instead of executing under the previous settings. *)
let turn_decode_gate decode params =
  match decode params with
  | Ok () -> None
  | Error err ->
      Some (R.invalid_request ("Invalid request: " ^ err))

(* Unit-test round 8: validate_user_input_image_urls runs at
   the turn/start and turn/steer entry points, after params
   decode and before load_thread -- a remote image rejects
   even on an unknown thread and lands no sticky override. *)
let remote_image_entry_gate params =
  match
    Remote_image_wiring.user_input_remote_image_error
      (params_json params)
  with
  | Some message -> Some (R.invalid_request message)
  | None -> None

let handle_turn_start session id params =
  match
    turn_decode_gate
      Codex_appserver_unit_turn_lifecycle_decode_semantics
      .turn_start_of_raw params
  with
  | Some err -> [ respond_error id err ]
  | None -> (
      match remote_image_entry_gate params with
      | Some err -> [ respond_error id err ]
      | None -> handle_turn_start_decoded session id params)

let handle_turn_steer session id params =
  match
    turn_decode_gate
      Codex_appserver_unit_turn_lifecycle_decode_semantics
      .turn_steer_of_raw params
  with
  | Some err -> [ respond_error id err ]
  | None -> (
      match remote_image_entry_gate params with
      | Some err -> [ respond_error id err ]
      | None -> handle_turn_steer_decoded session id params)

let handle_turn_interrupt session id params =
  match
    turn_decode_gate
      Codex_appserver_unit_turn_lifecycle_decode_semantics
      .turn_interrupt_of_raw params
  with
  | Some err -> [ respond_error id err ]
  | None -> handle_turn_interrupt_decoded session id params

let handle_model_list session id params =
  let p = P.model_list_params_of_json params in
  (* model_list_reports_an_unconfigured_provider: a named provider
     that is neither builtin nor configured (config.toml or
     requirements.toml [model_providers.<id>]) rejects -32600
     with modelProviderNotConfigured data instead of silently
     serving the startup catalog (deepening51). *)
  let unconfigured_provider =
    match p.P.model_provider with
    | Some provider
      when not (provider_known session provider)
           && not
                (List.mem provider
                   (configured_provider_ids
                      (Option.value
                         (read_text_opt
                            (Filename.concat session.config.codex_home
                               "requirements.toml"))
                         ~default:""))) ->
        Some provider
    | _ -> None
  in
  match unconfigured_provider with
  | Some provider ->
      [
        respond_error id
          {
            R.code = -32600;
            message =
              Printf.sprintf
                "This chat uses model provider \xe2\x80\x9c%s\xe2\
                 \x80\x9d, which is no longer configured. Restore \
                 this provider\xe2\x80\x99s configuration to \
                 continue."
                provider;
            data =
              Some
                (J.Object
                   [
                     ("type", J.String "modelProviderNotConfigured");
                     ("modelProvider", J.String provider);
                   ]);
          };
      ]
  | None ->
  (* Model catalog entries are integrator-supplied
     (config.model_catalog, v2/model.rs Model JSON from the
     provider track's models.json).  Pagination algebra
     transcribed from catalog_processor list_models: cursor is
     a decimal start offset, limit defaults to total (min 1),
     includeHidden filters hidden models. *)
  (* Bundled catalog fallback (models-manager/models.json via
     codex_appserver_catalog_registry) when the integrator
     supplied none: upstream list_models serves the bundled
     snapshot, never an empty catalog. *)
  let catalog =
    if session.config.model_catalog = [] then
      Codex_appserver_catalog_registry.bundled_model_catalog
    else session.config.model_catalog
  in
  let models =
    if p.P.include_hidden = Some true then catalog
    else
      List.filter
        (fun model -> J.bool_field "hidden" model <> Some true)
        catalog
  in
  let total = List.length models in
  if total = 0 then
    [
      respond id
        (J.Object [ ("data", J.Array []); ("nextCursor", J.Null) ]);
    ]
  else
    (* cursor.parse::<usize>() (unit round 15): hex/underscore/
       "-0" cursors reject instead of paging, and an in-usize
       cursor past the OCaml int range keeps the exceeds-total
       wording instead of "invalid cursor". *)
    match
      List_cursor_wiring.paginate ~noun:"models" ~total
        ~cursor:p.P.cursor ~limit:p.P.limit
    with
    | Error message ->
        [ respond_error id (R.invalid_request message) ]
    | Ok (start, end_, next_cursor) ->
        let items =
          models
          |> List.filteri (fun i _ -> i >= start && i < end_)
        in
        [
          respond id
            (J.Object
               [
                 ("data", J.Array items);
                 ( "nextCursor",
                   match next_cursor with
                   | Some cursor -> J.String cursor
                   | None -> J.Null );
               ]);
        ]

let handle_config_read session id params =
  let p = P.config_read_params_of_json params in
  (* ConfigReadResponse { config, origins, layers? }
     (config_manager_service.rs::config_read_response): effective
     config = packaged defaults under the user layer
     (config.toml), typed Config prefix in declaration order plus
     flattened additional keys; origins = per-leaf-path user
     layer metadata (fingerprint::record_origins), empty when
     excludeOrigins; layers high-to-low only when includeLayers
     (skip_serializing_if None).  Session values
     (model/provider/approval/sandbox from entry options) fill
     keys the user layer leaves unset; the integrator-supplied
     resolved_config (config track loader result) overlays last.
     Project/managed layers remain the config track's. *)
  let module Origins = Codex_appserver_config_origins in
  let sandbox_mode =
    match J.string_field "type" session.config.sandbox_policy with
    | Some "workspaceWrite" -> "workspace-write"
    | Some "readOnly" -> "read-only"
    | Some "dangerFullAccess" -> "danger-full-access"
    | _ -> "workspace-write"
  in
  (* config_read reads the config layers only: entry defaults
     for provider/approval/sandbox are not layered values and
     stay null when config.toml is silent (oracle probe);
     resolved_config overlay still carries integrator values. *)
  ignore sandbox_mode;
  let session_values =
    [ ("model", J.opt_string session.config.default_model) ]
  in
  let layer =
    Origins.load_user_layer ~codex_home:session.config.codex_home
  in
  let runtime_enablement =
    match session.processors with
    | Some ctx ->
        Hashtbl.fold
          (fun key value acc -> (key, value) :: acc)
          ctx.Processors.experimental []
    | None -> []
  in
  let config =
    Origins.effective_config ~runtime_enablement
      ~user:
        (Option.map
           (fun (l : Origins.user_layer) -> l.Origins.value)
           layer)
      ~session_values ~resolved:session.config.resolved_config
  in
  let origins =
    if p.P.exclude_origins = Some true then J.Object []
    else
      match layer with
      | Some layer ->
          Origins.origins_of_value ~file:layer.Origins.file
            ~version:layer.Origins.version layer.Origins.value
      | None -> J.Object []
  in
  [
    respond id
      (J.Object
         ([ ("config", config); ("origins", origins) ]
         @
         if p.P.include_layers then
           [ ("layers", Origins.layers_json layer) ]
         else []));
  ]

(* ---------- dispatch ---------- *)

(* message_processor.rs::reject_removed_permission_profile,
   wording verbatim. *)
let reject_removed_permission_profile method_ params =
  if
    List.mem method_
      [ "thread/start"; "thread/resume"; "thread/fork"; "turn/start" ]
  then
    match params with
    | Some (J.Object fields) when List.mem_assoc "permissionProfile" fields ->
        Some
          (R.invalid_params
             (Printf.sprintf
                "`permissionProfile` is no longer supported for `%s`; use \
                 `permissions` with a named profile id instead"
                method_))
    | _ -> None
  else None

(* Unknown method: serde unknown-variant message with the full
   expected list (common.rs client_request_definitions!;
   codex_params). *)
let unknown_method_error = Params.unknown_method_error

let processors_context session =
  match session.processors with
  | Some ctx -> ctx
  | None ->
      let ctx =
        Processors.create_context ~store:session.store
          ~codex_home:session.config.codex_home ~cwd:session.config.cwd
          ~cli_version:session.config.cli_version
          ~default_model_provider:session.config.default_model_provider
          ~notify:(server_notification session)
          ~mcp_registry:session.mcp_registry
          ?originator:(originator_of_session session) ()
      in
      ctx.Processors.start_queued_turn <-
        Some
          (fun thread input client_user_message_id ->
            let turn, warnings, rest =
              execute_turn session thread input
                (Some client_user_message_id) None
            in
            ( Store.turn_json ~view:Store.Not_loaded
                ~started_at_override:None turn,
              warnings @ rest ));
      session.processors <- Some ctx;
      ctx

(* [spec] / [normalized] come from Params.decode_client_params
   in handle_message (deserialize_client_request): typed params
   are already validated before the Not-initialized check and
   this experimental gate, upstream order.  Handlers still read
   the raw params JSON; the gate walks the normalized typed
   value (codex_params experimental_reason). *)
let dispatch_initialized session id method_ params spec normalized =
      match
        Params.experimental_gate
          ~experimental_api_enabled:(experimental_api_enabled session)
          spec normalized
      with
      | Error error -> [ respond_error id error ]
      | Ok () -> (
          match method_ with
          | "thread/start" -> handle_thread_start session id params
          | "thread/resume" -> handle_thread_resume session id params
          | "turn/start" -> handle_turn_start session id params
          | "turn/steer" -> handle_turn_steer session id params
          | "turn/interrupt" -> handle_turn_interrupt session id params
          | "model/list" -> handle_model_list session id params
          | "config/read" -> handle_config_read session id params
          | wire ->
              Processors.dispatch (processors_context session) id wire
                params)

let handle_message session (message : R.message) : outcome =
  let messages =
    match message with
    | R.Request { id; method_; params; trace = _ } -> (
        match reject_removed_permission_profile method_ params with
        | Some error -> [ respond_error id error ]
        | None -> (
            (* deserialize_client_request (typed params for all
               200 methods, codex_params) runs before the
               initialized gate upstream: an unknown method or
               malformed params is "Invalid request: ..." even
               on an uninitialized connection, and before the
               experimentalApi gate (codex_appserver_dispatch_semantics
               dispatch_decision order) *)
            match Params.decode_client_params method_ params with
            | Error err ->
                [
                  respond_error id
                    (R.invalid_request ("Invalid request: " ^ err));
                ]
            | Ok (spec, normalized, buffered) ->
                (* handlers read the buffered params value
                   (unit round 18), not the raw wire tree *)
                if method_ = "initialize" then
                  handle_initialize session id buffered
                else if session.initialized = None then
                  (* dispatch_initialized_client_request gate, verbatim *)
                  [ respond_error id (R.invalid_request "Not initialized") ]
                else
                  dispatch_initialized session id method_ buffered spec
                    normalized))
    | R.Notification { method_; params = _ } ->
        (* process_notification: log-only upstream.  The single
           client notification is "initialized"
           (client_notification_definitions!). *)
        if method_ = "initialized" then begin
          session.received_initialized_notification <- true;
          if session.remote_status_sent then []
          else begin
            session.remote_status_sent <- true;
            server_notification session "remoteControl/status/changed"
              (remote_control_status_notification session)
          end
        end
        else []
    | R.Response { id; result } ->
        Hashtbl.replace session.pending_server_responses
          (R.request_id_to_string id) (Ok result);
        []
    | R.Error_message { id; error } ->
        Hashtbl.replace session.pending_server_responses
          (R.request_id_to_string id) (Error error);
        []
  in
  { messages }

(* Build a server-initiated request (approval three-piece set +
   requestUserInput + mcpServer/elicitation/request from
   Codex_methods.server_requests); responses land in
   pending_server_responses via process_response/process_error.
   replay projection in codex_appserver_permissions_history_account_semantics Live_projection;
   outgoing_message.rs fan-out is integrator wiring. *)
let make_server_request session wire params =
  match M.find_server_request wire with
  | None -> None
  | Some _ ->
      (* AtomicI64 fetch_add from 0: first server request id is 0 *)
      let request_id = session.next_server_request_id in
      session.next_server_request_id <- session.next_server_request_id + 1;
      Some
        (R.Request
           {
             id = R.Integer_id (Int64.of_int request_id);
             method_ = wire;
             params = Some params;
             trace = None;
           })

(* ---------- transports (codex_transport) ---------- *)

type transport = Transport.transport =
  | Stdio
  | Unix_socket of string
  | Web_socket of string * int
  | Off

let transport_of_listen_url listen_url =
  Transport.transport_of_listen_url
    ~codex_home:(Some default_config.codex_home) listen_url

(* Client approval ask for the connection currently serving a
   turn (stdio transport registers it; websocket/unix transports
   do not yet, so approvals there reject explicitly rather than
   opening /dev/tty).  The integrator's core runner reads this
   while building its tool runtime. *)
let current_client_approval : Transport.client_approval_ask option ref =
  ref None

let run_stdio session ic oc =
  Transport.run_ndjson
    ~register_client_approval:(fun ask ->
      current_client_approval := Some ask)
    (fun message -> (handle_message session message).messages)
    ic oc;
  current_client_approval := None

(* Per-connection session: initialize state is connection-local
   upstream, the thread store and MCP registry are shared. *)
let session_for_connection session =
  {
    session with
    initialized = None;
    received_initialized_notification = false;
    processors = None;
    pending_server_responses = Hashtbl.create 16;
    remote_status_sent = false;
    next_server_request_id = 0;
  }

let run_transport session transport =
  Transport.run_with_factory
    (fun () ->
      let connection = session_for_connection session in
      fun message -> (handle_message connection message).messages)
    transport

(* ---------- depth pass: integrator entry point ---------- *)

(* Install the real core execution hook (codex_turn provider +
   tools round).  See Store.core_turn_result for the contract. *)
let install_core_hook session hook = session.store.Store.core <- hook

(* Populate the MCP registry from decoded config [mcp_servers]
   inputs; invalidates the cached processors context so
   mcpServerStatus/list, mcpServer/tool/call and
   mcpServer/resource/read see the new registry.  Returns
   per-entry validation errors (empty = clean). *)
let set_mcp_servers session inputs =
  let registry, errors = Codex_mcp_client.registry_of_inputs inputs in
  session.mcp_registry <- registry;
  session.processors <- None;
  errors

(* Connect enabled stdio MCP servers now (initialize + tools/list
   cache).  Returns (connected, failures, required_failures);
   required failures are the integrator's to treat as fatal. *)
let connect_mcp_servers ?handlers session =
  Codex_mcp_client.connect_all ?handlers session.mcp_registry

(* Mock provider hook for smoke/integration bring-up: echoes the
   first user text input back as the agent message, prefixed.
   Not upstream behaviour -- integrator replaces with the real
   codex_turn adapter; kept here so bin/main can prove the
   thread/turn path before provider wiring lands. *)
let mock_core_hook ?(prefix = "mock: ") () : Store.core_hook =
  {
    Store.run_turn =
      (fun _thread turn ->
        Store.core_text
          (prefix ^ Store.preview_of_input turn.Store.input));
  }

(* Everything bin/main needs to run `codex app-server` in one
   call.  Field sources (see COVERAGE.md for the exact snippet):
   listen_url <- --listen/--stdio CLI args (default "stdio://");
   codex_home/cwd/default_model/default_model_provider/
   resolved_config/mcp_servers <- config loader result;
   cli_version/user_agent <- version track; core_hook <-
   codex_turn adapter (None = turns stay inProgress);
   connect_mcp <- connect stdio MCP servers at startup. *)
type entry_options = {
  listen_url : string;
  codex_home : string;
  cwd : string;
  cli_version : string;
  user_agent : string;
  default_model : string option;
  default_model_provider : string;
  resolved_config : J.t option;
  model_catalog : J.t list;
  approval_policy : string;
  approvals_reviewer : string;
  sandbox_policy : J.t;
  mcp_servers : Codex_mcp.mcp_server_input list;
  core_hook : Store.core_hook option;
  connect_mcp : bool;
}

let default_entry_options =
  {
    listen_url = "stdio://";
    codex_home = default_config.codex_home;
    cwd = default_config.cwd;
    cli_version = default_config.cli_version;
    user_agent = default_config.user_agent;
    default_model = None;
    default_model_provider = "openai";
    resolved_config = None;
    model_catalog = [];
    approval_policy = "on-request";
    approvals_reviewer = "user";
    sandbox_policy = Store.default_sandbox_policy;
    mcp_servers = [];
    core_hook = None;
    connect_mcp = true;
  }

(* Build a ready-to-run session from entry options without
   starting a transport (tests / embedding).  MCP validation
   errors are fatal here, matching upstream config-load
   semantics; required-server connect failures likewise. *)
let make_session (options : entry_options) : (session, string) result =
  (* session defaults resolve from config.toml when the
     integrator left them at the built-in defaults
     (approval_policy/approvals_reviewer/sandbox_mode are
     config keys; thread/start overrides still win) *)
  let user_config =
    match
      Codex_appserver_config_origins.load_user_layer
        ~codex_home:options.codex_home
    with
    | Some layer -> layer.Codex_appserver_config_origins.value
    | None -> J.Object []
  in
  let approval_policy =
    if options.approval_policy <> "on-request" then
      options.approval_policy
    else
      Option.value
        (J.string_field "approval_policy" user_config)
        ~default:options.approval_policy
  in
  let approvals_reviewer =
    if options.approvals_reviewer <> "user" then
      options.approvals_reviewer
    else
      Option.value
        (J.string_field "approvals_reviewer" user_config)
        ~default:options.approvals_reviewer
  in
  let sandbox_policy =
    if options.sandbox_policy <> Store.default_sandbox_policy then
      options.sandbox_policy
    else
      match J.string_field "sandbox_mode" user_config with
      | Some mode -> Store.sandbox_policy_of_mode mode
      | None -> options.sandbox_policy
  in
  let session =
    create_session
      {
        codex_home = options.codex_home;
        user_agent = options.user_agent;
        cli_version = options.cli_version;
        cwd = options.cwd;
        default_model =
          (match options.default_model with
          | Some _ as found -> found
          | None -> (
              match J.string_field "model" user_config with
              | Some _ as found -> found
              | None ->
                  Codex_appserver_catalog_registry
                  .default_model_of_catalog
                    (if options.model_catalog = [] then
                       Codex_appserver_catalog_registry
                       .bundled_model_catalog
                     else options.model_catalog)));
        default_model_provider =
          (if options.default_model_provider <> "openai" then
             options.default_model_provider
           else
             Option.value
               (J.string_field "model_provider" user_config)
               ~default:options.default_model_provider);
        resolved_config = options.resolved_config;
        model_catalog = options.model_catalog;
        approval_policy;
        approvals_reviewer;
        sandbox_policy;
      }
  in
  match set_mcp_servers session options.mcp_servers with
  | _ :: _ as errors -> Error (String.concat "\n" errors)
  | [] -> (
      (match options.core_hook with
      | Some hook -> install_core_hook session hook
      | None -> ());
      if options.connect_mcp then
        let _connected, _failures, required_failures =
          connect_mcp_servers session
        in
        match required_failures with
        | _ :: _ -> Error (String.concat "\n" required_failures)
        | [] -> Ok session
      else Ok session)

(* `codex app-server` entry: parse --listen, build session,
   serve until the transport ends (stdio EOF / off).  [ic]/[oc]
   override stdio channels for embedding; other transports
   ignore them.  Errors are upstream-worded strings for
   bin/main to print to stderr with exit 1. *)
let run_entry ?ic ?oc (options : entry_options) : (unit, string) result =
  match
    Transport.transport_of_listen_url
      ~codex_home:(Some options.codex_home) options.listen_url
  with
  | Error _ as e -> e
  | Ok transport -> (
      (* unix transport: acquire app-server-startup.lock under
         CODEX_HOME/app-server-control before session/sqlite
         init and hold it for the process lifetime
         (app-server/src/lib.rs unix_socket_startup_lock) *)
      let startup_lock =
        match transport with
        | Unix_socket _ ->
            Transport.acquire_app_server_startup_lock
              (Transport.app_server_startup_lock_path
                 options.codex_home)
        | _ -> Ok Unix.stdin
      in
      match startup_lock with
      | Error _ as e -> e
      | Ok _startup_lock_fd -> (
      match make_session options with
      | Error _ as e -> e
      | Ok session -> (
          match (transport, ic, oc) with
          | Stdio, Some ic, Some oc ->
              Transport.install_stdio_shutdown_handlers ();
              run_stdio session ic oc;
              Ok ()
          | _ -> run_transport session transport)))
