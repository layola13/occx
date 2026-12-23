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
   websocket).  Deep-backend methods keep the upstream stub shape
   -32601 "{wire} is not implemented yet" with reasons registered
   in codex_processors.stub_reason / codex_inventory.
   STUB: rollout persistence, model catalog, resolved config
   (core/config/provider tracks). *)

module J = Codex_json
module R = Codex_rpc
module P = Codex_protocol
module M = Codex_methods
module Store = Codex_thread_store
module Processors = Codex_processors
module Transport = Codex_transport

type config = {
  codex_home : string;
  user_agent : string;
  cli_version : string;
  cwd : string;
  default_model : string option;
  default_model_provider : string;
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
    (* STUB: upstream get_codex_user_agent() is
       "{originator}/{version} ({os} {os_version}; {arch}) {ua}"
       plus "; {client_name}; {client_version}" suffix
       (login/src/auth/default_client.rs); exact value needs the
       version/originator tracks. *)
    user_agent = "codex_cli_rs/0.0.0-p0";
    cli_version = "0.0.0-p0";
    cwd = Sys.getcwd ();
    default_model = None;
    default_model_provider = "openai";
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
  mcp_registry : Codex_mcp_client.registry;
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

(* optOutNotificationMethods filtering (DeliveryPolicy);
   emittedAtMs envelope applied by codex_transport. *)
let server_notification session wire params =
  let opted_out =
    match session.initialized with
    | Some { P.capabilities = { P.opt_out_notification_methods = Some ms; _ }; _ }
      ->
        List.mem wire ms
    | _ -> false
  in
  if opted_out then [] else [ notify wire params ]

(* ---------- initialize ---------- *)

(* HeaderValue::from_str validation, approximated: visible ASCII
   plus space/tab, no CR/LF.  Wording verbatim from
   initialize_processor.rs. *)
let valid_header_value s =
  let ok = ref (String.length s > 0) in
  String.iter
    (fun c ->
      let code = Char.code c in
      if not ((code >= 0x20 && code <= 0x7E) || c = '\t') then ok := false)
    s;
  !ok

let handle_initialize session id params =
  match session.initialized with
  | Some _ -> [ respond_error id (R.invalid_request "Already initialized") ]
  | None -> (
      match P.initialize_params_of_json params with
      | Error err ->
          [ respond_error id (R.invalid_request ("Invalid request: " ^ err)) ]
      | Ok parsed ->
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
   (MultiAgentMode default).  STUB: values must come from resolved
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
    ("approvalPolicy", J.String "on-request");
    ("approvalsReviewer", J.String "user");
    ("sandbox", J.Object [ ("type", J.String "workspace-write") ]);
    ("activePermissionProfile", J.Null);
    ("reasoningEffort", J.Null);
  ]
  |> fun fields ->
  ignore session;
  fields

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
          (* STUB: upstream loads from rollout storage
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

(* turn/start: creates the turn, emits turn/started, then runs the
   core hook.  With a wired core (integrator: codex_turn) the hook
   returns agent text and the item/turn completion notifications
   follow the response in upstream order; without one the turn
   stays inProgress until turn/interrupt (STUB: core wiring). *)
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
          let started =
            server_notification session "turn/started"
              (J.Object
                 [
                   ("threadId", J.String p.P.thread_id);
                   ("turn", Store.turn_json turn);
                 ])
          in
          let response =
            respond id (J.Object [ ("turn", Store.turn_json turn) ])
          in
          let hook_notifications, final_text =
            session.store.Store.core.Store.run_turn thread turn
          in
          let hook_messages =
            List.concat_map
              (fun (wire, payload) ->
                server_notification session wire payload)
              hook_notifications
          in
          let completion =
            match final_text with
            | None -> []
            | Some text ->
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
                server_notification session "item/started"
                  (J.Object
                     [
                       ("threadId", J.String p.P.thread_id);
                       ("turnId", J.String turn.Store.id);
                       ("item", item);
                     ])
                @ server_notification session "item/agentMessage/delta"
                    (J.Object
                       [
                         ("threadId", J.String p.P.thread_id);
                         ("turnId", J.String turn.Store.id);
                         ("itemId", J.String item_id);
                         ("delta", J.String text);
                       ])
                @ server_notification session "item/completed"
                    (J.Object
                       [
                         ("threadId", J.String p.P.thread_id);
                         ("turnId", J.String turn.Store.id);
                         ("item", item);
                       ])
                @ server_notification session "turn/completed"
                    (J.Object
                       [
                         ("threadId", J.String p.P.thread_id);
                         ("turn", Store.turn_json turn);
                       ])
          in
          started @ [ response ] @ hook_messages @ completion)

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
  ignore session;
  (* STUB: model catalog (models.json + remote refresh) is
     OCCX-013/025; empty page keeps the wire shape
     ModelListResponse { data, nextCursor }. *)
  [
    respond id
      (J.Object [ ("data", J.Array []); ("nextCursor", J.Null) ]);
  ]

let handle_config_read session id params =
  let p = P.config_read_params_of_json params in
  ignore session;
  (* STUB: resolved config is OCCX-006/023.  Shape:
     ConfigReadResponse { config, origins, layers } with every
     Config field null (v2/config.rs). *)
  let config =
    J.Object (List.map (fun field -> (field, J.Null)) P.config_fields)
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
   expected list (common.rs client_request_definitions!). *)
let unknown_method_error method_ =
  let expected =
    M.client_requests
    |> List.map (fun (r : M.client_request) -> "`" ^ r.M.wire ^ "`")
    |> String.concat ", "
  in
  R.invalid_request
    (Printf.sprintf "Invalid request: unknown variant `%s`, expected one of %s"
       method_ expected)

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

let dispatch_initialized session id method_ params =
  match M.find_client_request method_ with
  | None -> [ respond_error id (unknown_method_error method_) ]
  | Some entry -> (
      match entry.M.experimental with
      | Some reason when not (experimental_api_enabled session) ->
          [
            respond_error id
              (R.invalid_request (R.experimental_required_message reason));
          ]
      | _ -> (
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
                params))

let handle_message session (message : R.message) : outcome =
  let messages =
    match message with
    | R.Request { id; method_; params; trace = _ } -> (
        match reject_removed_permission_profile method_ params with
        | Some error -> [ respond_error id error ]
        | None ->
            if method_ = "initialize" then handle_initialize session id params
            else if session.initialized = None then
              (* dispatch_initialized_client_request gate, verbatim *)
              [ respond_error id (R.invalid_request "Not initialized") ]
            else dispatch_initialized session id method_ params)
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
   STUB: replay to compatible clients (outgoing_message.rs). *)
let make_server_request session wire params =
  match M.find_server_request wire with
  | None -> None
  | Some _ ->
      session.next_server_request_id <- session.next_server_request_id + 1;
      Some
        (R.Request
           {
             id = R.Integer_id (Int64.of_int session.next_server_request_id);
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
