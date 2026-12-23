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
    sandbox_policy = J.Object [ ("type", J.String "workspace-write") ];
  }

type thread_state = Store.thread

type session = {
  config : config;
  mutable initialized : P.initialize_params option;
  mutable received_initialized_notification : bool;
  store : Store.store;
  mutable processors : Processors.context option;
  pending_server_responses : (string, (J.t, R.error) result) Hashtbl.t;
  mutable next_server_request_id : int;
  mutable mcp_registry : Codex_mcp_client.registry;
}

let create_session config =
  {
    config;
    initialized = None;
    received_initialized_notification = false;
    store = Store.create ();
    processors = None;
    pending_server_responses = Hashtbl.create 16;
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
                user_agent = session.config.user_agent;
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
let thread_response_tail session (thread : thread_state) =
  [
    ("model", J.String (Option.value thread.Store.model ~default:""));
    ("modelProvider", J.String thread.Store.model_provider);
    ("serviceTier", J.Null);
    ("disabledPluginIds", J.Array []);
    ("cwd", J.String thread.Store.cwd);
    ("runtimeWorkspaceRoots", J.Array [ J.String thread.Store.cwd ]);
    ("instructionSources", J.Array []);
    ("approvalPolicy", J.String session.config.approval_policy);
    ("approvalsReviewer", J.String session.config.approvals_reviewer);
    ("sandbox", session.config.sandbox_policy);
    ("activePermissionProfile", J.Null);
    ("reasoningEffort", J.Null);
  ]
  |> fun fields -> fields

let handle_thread_start session id params =
  let p = P.thread_start_params_of_json params in
  let thread =
    Store.create_thread session.store
      ~model:
        (match p.P.model with
        | Some _ as m -> m
        | None -> session.config.default_model)
      ~model_provider:
        (Option.value p.P.model_provider
           ~default:session.config.default_model_provider)
      ~cwd:(Option.value p.P.cwd ~default:session.config.cwd)
      ~ephemeral:(Option.value p.P.ephemeral ~default:false)
      ()
  in
  let result =
    J.Object
      ([
         ("isolatedDynamicTools", J.Bool false);
         ("thread", thread_json session thread);
       ]
      @ thread_response_tail session thread
      @ [ ("multiAgentMode", J.String "explicitRequestOnly") ])
  in
  server_notification session "thread/started"
    (J.Object [ ("thread", thread_json session thread) ])
  @ [ respond id result ]

let handle_thread_resume session id params =
  match P.thread_resume_params_of_json params with
  | Error err ->
      [ respond_error id (R.invalid_request ("Invalid request: " ^ err)) ]
  | Ok p -> (
      match Store.find session.store p.P.thread_id with
      | None ->
          (* upstream loads from rollout storage;
          codex_thread_store.thread_of_rollout_lines reconstructs
             (thread_processor.rs); in-memory miss only. *)
          [
            respond_error id
              (R.invalid_request
                 (Printf.sprintf "thread not found: %s" p.P.thread_id));
          ]
      | Some thread ->
          let result =
            J.Object
              ([ ("thread", thread_json session thread) ]
              @ thread_response_tail session thread
              @ [
                  ("collaborationMode", J.Null);
                  ("multiAgentMode", J.String "explicitRequestOnly");
                  ("initialTurnsPage", J.Null);
                  ("turnsBackwardsCursor", J.Null);
                  ("itemsBackwardsCursor", J.Null);
                  ("itemsRevision", J.Null);
                ])
          in
          [ respond id result ])

(* turn/start (depth pass, real core path): creates the turn,
   emits turn/started, the userMessage item (item/started +
   item/completed, v2/item.rs UserMessage { id, clientId,
   content }), the response, then runs the core hook
   synchronously (integrator wires codex_turn provider+tools;
   see run_entry / COVERAGE.md wiring).  Hook result mapping:
   notifications -> server notifications in order; items ->
   item/started+item/completed each, appended to turn.items;
   final_text -> agentMessage item/started ->
   item/agentMessage/delta -> item/completed -> turn/completed
   (completed); error -> "error" notification
   (ErrorNotification { error: TurnError { message,
   codexErrorInfo, additionalDetails }, willRetry, threadId,
   turnId }) + turn/completed (failed).  All-empty hook result
   (no core wired) leaves the turn inProgress for
   turn/steer|interrupt. *)
let handle_turn_start session id params =
  match P.turn_start_params_of_json params with
  | Error err ->
      [ respond_error id (R.invalid_request ("Invalid request: " ^ err)) ]
  | Ok p -> (
      match Store.find session.store p.P.thread_id with
      | None ->
          [
            respond_error id
              (R.invalid_request
                 (Printf.sprintf "thread not found: %s" p.P.thread_id));
          ]
      | Some thread ->
          let input_json =
            match params with
            | Some json -> (
                match J.find "input" json with
                | Some input -> input
                | None -> J.Array [])
            | None -> J.Array []
          in
          if thread.Store.preview = "" then
            thread.Store.preview <- Store.preview_of_input input_json;
          let turn = Store.start_turn session.store thread input_json in
          let item_event wire item =
            server_notification session wire
              (J.Object
                 [
                   ("threadId", J.String p.P.thread_id);
                   ("turnId", J.String turn.Store.id);
                   ("item", item);
                 ])
          in
          let user_item =
            J.Object
              [
                ("type", J.String "userMessage");
                ("id", J.String (fresh_id session "item"));
                ("clientId", J.Null);
                ("content", input_json);
              ]
          in
          turn.Store.items <- turn.Store.items @ [ user_item ];
          let started =
            server_notification session "turn/started"
              (J.Object
                 [
                   ("threadId", J.String p.P.thread_id);
                   ("turn", Store.turn_json turn);
                 ])
            @ item_event "item/started" user_item
            @ item_event "item/completed" user_item
          in
          let response =
            respond id (J.Object [ ("turn", Store.turn_json turn) ])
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
                item_event "item/started" item
                @ item_event "item/completed" item)
              result.Store.items
          in
          let turn_completed () =
            server_notification session "turn/completed"
              (J.Object
                 [
                   ("threadId", J.String p.P.thread_id);
                   ("turn", Store.turn_json turn);
                 ])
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
                server_notification session "error"
                  (J.Object
                     [
                       ("error", turn_error);
                       ("willRetry", J.Bool false);
                       ("threadId", J.String p.P.thread_id);
                       ("turnId", J.String turn.Store.id);
                     ])
                @ turn_completed ()
            | None, Some text ->
                let item_id = fresh_id session "item" in
                let item =
                  J.Object
                    [
                      ("type", J.String "agentMessage");
                      ("id", J.String item_id);
                      ("text", J.String text);
                      ("phase", J.Null);
                      ("memoryCitation", J.Null);
                    ]
                in
                turn.Store.items <- turn.Store.items @ [ item ];
                Store.finish_turn thread turn Store.Completed;
                item_event "item/started" item
                @ server_notification session "item/agentMessage/delta"
                    (J.Object
                       [
                         ("threadId", J.String p.P.thread_id);
                         ("turnId", J.String turn.Store.id);
                         ("itemId", J.String item_id);
                         ("delta", J.String text);
                       ])
                @ item_event "item/completed" item @ turn_completed ()
            | None, None -> []
          in
          started @ [ response ] @ hook_messages @ item_messages
          @ completion)

let handle_turn_steer session id params =
  match P.turn_steer_params_of_json params with
  | Error err ->
      [ respond_error id (R.invalid_request ("Invalid request: " ^ err)) ]
  | Ok p -> (
      match Store.find session.store p.P.thread_id with
      | Some thread
        when thread.Store.active_turn_id = Some p.P.expected_turn_id ->
          [ respond id (J.Object [ ("turnId", J.String p.P.expected_turn_id) ]) ]
      | _ ->
          [ respond_error id (R.invalid_request "no active turn to steer") ])

let handle_turn_interrupt session id params =
  match P.turn_interrupt_params_of_json params with
  | Error err ->
      [ respond_error id (R.invalid_request ("Invalid request: " ^ err)) ]
  | Ok p -> (
      match Store.find session.store p.P.thread_id with
      | Some thread when thread.Store.active_turn_id = Some p.P.turn_id -> (
          match Store.find_turn thread p.P.turn_id with
          | Some turn ->
              Store.finish_turn thread turn Store.Interrupted;
              server_notification session "turn/completed"
                (J.Object
                   [
                     ("threadId", J.String p.P.thread_id);
                     ("turn", Store.turn_json turn);
                   ])
              @ [ respond id (J.Object []) ]
          | None ->
              [ respond_error id (R.invalid_request "no active turn to interrupt") ])
      | _ ->
          [ respond_error id (R.invalid_request "no active turn to interrupt") ])

let handle_model_list session id params =
  let _p = P.model_list_params_of_json params in
  (* Model catalog entries are integrator-supplied
     (config.model_catalog, v2/model.rs Model JSON from the
     provider track's models.json); pagination cursor is not
     honoured yet (single page, nextCursor null). *)
  [
    respond id
      (J.Object
         [
           ("data", J.Array session.config.model_catalog);
           ("nextCursor", J.Null);
         ]);
  ]

let handle_config_read session id params =
  let p = P.config_read_params_of_json params in
  (* ConfigReadResponse { config, origins, layers }: every
     Config field null (v2/config.rs) overlaid with the
     integrator-supplied resolved config (config.resolved_config,
     built by bin/main from the config track's loader result).
     origins/layers stay empty until the config track exposes
     layer metadata in wire shape. *)
  let base =
    List.map (fun field -> (field, J.Null)) P.config_fields
  in
  let config =
    match session.config.resolved_config with
    | Some (J.Object fields) ->
        J.Object
          (List.fold_left
             (fun acc (key, value) ->
               (key, value) :: List.remove_assoc key acc)
             base fields)
    | _ -> J.Object base
  in
  [
    respond id
      (J.Object
         [
           ("config", config);
           ("origins", J.Object []);
           ("layers", if p.P.include_layers then J.Array [] else J.Null);
         ]);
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
      in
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
            | Ok (spec, normalized) ->
                if method_ = "initialize" then
                  handle_initialize session id params
                else if session.initialized = None then
                  (* dispatch_initialized_client_request gate, verbatim *)
                  [ respond_error id (R.invalid_request "Not initialized") ]
                else
                  dispatch_initialized session id method_ params spec
                    normalized))
    | R.Notification { method_; params = _ } ->
        (* process_notification: log-only upstream.  The single
           client notification is "initialized"
           (client_notification_definitions!). *)
        if method_ = "initialized" then
          session.received_initialized_notification <- true;
        []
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

let run_stdio session ic oc =
  Transport.run_ndjson
    (fun message -> (handle_message session message).messages)
    ic oc

let run_transport session transport =
  Transport.run
    (fun message -> (handle_message session message).messages)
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
    sandbox_policy = J.Object [ ("type", J.String "workspace-write") ];
    mcp_servers = [];
    core_hook = None;
    connect_mcp = true;
  }

(* Build a ready-to-run session from entry options without
   starting a transport (tests / embedding).  MCP validation
   errors are fatal here, matching upstream config-load
   semantics; required-server connect failures likewise. *)
let make_session (options : entry_options) : (session, string) result =
  let session =
    create_session
      {
        codex_home = options.codex_home;
        user_agent = options.user_agent;
        cli_version = options.cli_version;
        cwd = options.cwd;
        default_model = options.default_model;
        default_model_provider = options.default_model_provider;
        resolved_config = options.resolved_config;
        model_catalog = options.model_catalog;
        approval_policy = options.approval_policy;
        approvals_reviewer = options.approvals_reviewer;
        sandbox_policy = options.sandbox_policy;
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
      match make_session options with
      | Error _ as e -> e
      | Ok session -> (
          match (transport, ic, oc) with
          | Stdio, Some ic, Some oc ->
              run_stdio session ic oc;
              Ok ()
          | _ -> run_transport session transport))
