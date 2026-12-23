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
   Implemented here: initialize/initialized handshake, experimental
   gate, unknown-method error, and dispatch skeletons for
   thread/start, thread/resume, turn/start, turn/steer,
   turn/interrupt, model/list, config/read (in-memory only).
   Every other registered method returns the upstream stub shape
   method_not_found "{wire} is not implemented yet" (verbatim
   pattern from message_processor.rs ThreadPredictionRequest arm).
   STUB: thread/turn execution, persistence, model catalog and
   config loading belong to core/config/provider tracks
   (OCCX-008/013/014/023/038); handlers below only shape responses. *)

module J = Codex_json
module R = Codex_rpc
module P = Codex_protocol
module M = Codex_methods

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

type thread_state = {
  id : string;
  model : string option;
  model_provider : string;
  cwd : string;
  ephemeral : bool;
  created_at : int;
  mutable active_turn_id : string option;
}

type session = {
  config : config;
  mutable initialized : P.initialize_params option;
  mutable received_initialized_notification : bool;
  threads : (string, thread_state) Hashtbl.t;
  mutable next_id : int;
  (* Responses/errors to server-initiated requests, keyed by id
     string; upstream routes these to OutgoingMessageSender
     (process_response/process_error). *)
  pending_server_responses : (string, (J.t, R.error) result) Hashtbl.t;
  mutable next_server_request_id : int;
}

let create_session config =
  {
    config;
    initialized = None;
    received_initialized_notification = false;
    threads = Hashtbl.create 16;
    next_id = 0;
    pending_server_responses = Hashtbl.create 16;
    next_server_request_id = 0;
  }

let experimental_api_enabled session =
  match session.initialized with
  | Some params -> params.P.capabilities.P.experimental_api
  | None -> false

let now_seconds () = int_of_float (Unix.time ())

(* STUB: upstream thread/turn ids are UUIDv7 (thread_data.rs doc
   comments); sequential ids until the core id generator lands. *)
let fresh_id session prefix =
  session.next_id <- session.next_id + 1;
  Printf.sprintf "%s-%d" prefix session.next_id

(* Outgoing messages produced while handling one incoming message,
   in wire order (notifications may precede the response, as with
   thread/started and turn/started upstream). *)
type outcome = { messages : R.message list }

let respond id result = R.Response { id; result }
let respond_error id error = R.Error_message { id; error }

let notify method_ params = R.Notification { method_; params = Some params }

(* ServerNotificationEnvelope adds emittedAtMs on transports
   (common.rs); the plain notification shape is used here and the
   envelope is applied by the transport layer.  STUB: wire the
   envelope + optOutNotificationMethods filtering (DeliveryPolicy
   in app-server-transport) in OCCX-038/039. *)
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
  P.thread_to_json ~id:thread.id ~session_id:thread.id
    ~model_provider:thread.model_provider ~model:thread.model
    ~cwd:thread.cwd ~cli_version:session.config.cli_version
    ~created_at:thread.created_at ~updated_at:thread.created_at
    ~status:P.thread_status_idle ~ephemeral:thread.ephemeral ~preview:""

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
    ("model", J.String (Option.value thread.model ~default:""));
    ("modelProvider", J.String thread.model_provider);
    ("serviceTier", J.Null);
    ("disabledPluginIds", J.Array []);
    ("cwd", J.String thread.cwd);
    ("runtimeWorkspaceRoots", J.Array [ J.String thread.cwd ]);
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
  let thread_id = fresh_id session "thread" in
  let thread : thread_state =
    {
      id = thread_id;
      model =
        (match p.P.model with
        | Some _ as m -> m
        | None -> session.config.default_model);
      model_provider =
        Option.value p.P.model_provider
          ~default:session.config.default_model_provider;
      cwd = Option.value p.P.cwd ~default:session.config.cwd;
      ephemeral = Option.value p.P.ephemeral ~default:false;
      created_at = now_seconds ();
      active_turn_id = None;
    }
  in
  Hashtbl.replace session.threads thread_id thread;
  let result =
    J.Object
      ([
         ("isolatedDynamicTools", J.Bool false);
         ("thread", thread_json session thread);
       ]
      @ thread_response_tail session thread
      @ [ ("multiAgentMode", J.String "explicitRequestOnly") ])
  in
  (* thread/started { thread } (v2/thread.rs
     ThreadStartedNotification) *)
  server_notification session "thread/started"
    (J.Object [ ("thread", thread_json session thread) ])
  @ [ respond id result ]

let handle_thread_resume session id params =
  match P.thread_resume_params_of_json params with
  | Error err ->
      [ respond_error id (R.invalid_request ("Invalid request: " ^ err)) ]
  | Ok p -> (
      match Hashtbl.find_opt session.threads p.P.thread_id with
      | None ->
          (* STUB: upstream loads from rollout storage and errors
             with its own wording (thread_processor.rs); in-memory
             miss wording is provisional.  Todo OCCX-008/038. *)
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

let handle_turn_start session id params =
  match P.turn_start_params_of_json params with
  | Error err ->
      [ respond_error id (R.invalid_request ("Invalid request: " ^ err)) ]
  | Ok p -> (
      match Hashtbl.find_opt session.threads p.P.thread_id with
      | None ->
          [
            respond_error id
              (R.invalid_request
                 (Printf.sprintf "thread not found: %s" p.P.thread_id));
          ]
      | Some thread ->
          let turn_id = fresh_id session "turn" in
          thread.active_turn_id <- Some turn_id;
          let turn =
            P.turn_to_json ~id:turn_id ~status:`In_progress
              ~started_at:(Some (now_seconds ()))
          in
          (* STUB: no model execution; turn stays inProgress until
             turn/interrupt.  Real loop is OCCX-014/015. *)
          server_notification session "turn/started"
            (J.Object
               [ ("threadId", J.String p.P.thread_id); ("turn", turn) ])
          @ [ respond id (J.Object [ ("turn", turn) ]) ])

let handle_turn_steer session id params =
  match P.turn_steer_params_of_json params with
  | Error err ->
      [ respond_error id (R.invalid_request ("Invalid request: " ^ err)) ]
  | Ok p -> (
      match Hashtbl.find_opt session.threads p.P.thread_id with
      | Some thread when thread.active_turn_id = Some p.P.expected_turn_id ->
          (* TurnSteerResponse { turnId } *)
          [ respond id (J.Object [ ("turnId", J.String p.P.expected_turn_id) ]) ]
      | _ ->
          (* STUB: upstream wording for steer with no active turn
             lives in turn_processor.rs; provisional. *)
          [
            respond_error id
              (R.invalid_request "no active turn to steer");
          ])

let handle_turn_interrupt session id params =
  match P.turn_interrupt_params_of_json params with
  | Error err ->
      [ respond_error id (R.invalid_request ("Invalid request: " ^ err)) ]
  | Ok p -> (
      match Hashtbl.find_opt session.threads p.P.thread_id with
      | Some thread when thread.active_turn_id = Some p.P.turn_id ->
          thread.active_turn_id <- None;
          let turn =
            P.turn_to_json ~id:p.P.turn_id ~status:`Interrupted
              ~started_at:None
          in
          server_notification session "turn/completed"
            (J.Object
               [ ("threadId", J.String p.P.thread_id); ("turn", turn) ])
          @ [ respond id (J.Object []) ]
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

(* Unknown method: upstream ClientRequest::try_from fails serde
   decoding and deserialize_client_request wraps it as
   invalid_request "Invalid request: unknown variant `..`, expected
   one of .." (code -32600).  The expected-list is truncated here
   to the first entries plus a count; STUB: reproduce serde's full
   list byte-for-byte if a golden demands it (OCCX-038). *)
let unknown_method_error method_ =
  let expected =
    M.client_requests
    |> List.filteri (fun i _ -> i < 5)
    |> List.map (fun (r : M.client_request) -> "`" ^ r.M.wire ^ "`")
    |> String.concat ", "
  in
  R.invalid_request
    (Printf.sprintf
       "Invalid request: unknown variant `%s`, expected one of %s, ... (%d \
        methods)"
       method_ expected (List.length M.client_requests))

let stub_error wire =
  R.method_not_found (wire ^ " is not implemented yet")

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
          | wire -> [ respond_error id (stub_error wire) ]))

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
   requestUserInput etc. from Codex_methods.server_requests).
   STUB: awaiting the client response / replay to compatible
   clients is OCCX-021 follow-up in outgoing_message.rs terms. *)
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

(* ---------- stdio transport ---------- *)

(* AppServerTransport::from_listen_url (transport/mod.rs), wording
   verbatim.  Only stdio is implemented; unix/ws/off parse but are
   STUB transports (OCCX-039). *)
type transport = Stdio | Unix_socket of string | Web_socket of string | Off

let transport_of_listen_url listen_url =
  if listen_url = "stdio://" then Ok Stdio
  else if listen_url = "off" then Ok Off
  else if
    String.length listen_url >= 7 && String.sub listen_url 0 7 = "unix://"
  then Ok (Unix_socket (String.sub listen_url 7 (String.length listen_url - 7)))
  else if
    String.length listen_url >= 5 && String.sub listen_url 0 5 = "ws://"
  then Ok (Web_socket (String.sub listen_url 5 (String.length listen_url - 5)))
  else
    Error
      (Printf.sprintf
         "unsupported --listen URL `%s`; expected `stdio://`, `unix://`, \
          `unix://PATH`, `ws://IP:PORT`, or `off`"
         listen_url)

(* Newline-delimited stdio loop mirroring transport/stdio.rs:
   read lines, drop undecodable ones (parse_incoming_message),
   write each outgoing message as one JSON line + '\n', flush.
   STUB: SIGTERM watchdog / 45s shutdown deadline and channel
   overload (-32001) behaviour are OCCX-039. *)
let run_stdio session ic oc =
  let rec loop () =
    match input_line ic with
    | exception End_of_file -> ()
    | line -> (
        (match J.parse line with
        | Error _ -> ()
        | Ok json -> (
            match R.message_of_json json with
            | None -> ()
            | Some message ->
                let { messages } = handle_message session message in
                List.iter
                  (fun outgoing ->
                    output_string oc (J.to_string (R.message_to_json outgoing));
                    output_char oc '\n')
                  messages;
                flush oc));
        loop ())
  in
  loop ()
