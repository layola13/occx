(* Multi-agent tool handler semantics (tools side).
   Default features at the baseline (features/src/lib.rs):
   multi_agent (Collab) default_enabled=true, multi_agent_v2
   default_enabled=false — so the v1 surface
   (multi_agent_v1 namespace: spawn_agent / send_input /
   resume_agent / wait_agent / close_agent) is the default
   dispatch, and the v2 surface (collaboration namespace,
   plain names) is transcribed behind the same host for when
   the feature is enabled.
   Upstream: core/src/tools/handlers/multi_agents.rs +
   multi_agents/{spawn,send_input,wait,close_agent,
   resume_agent}.rs, multi_agents_common.rs,
   multi_agents_v2.rs + multi_agents_v2/{spawn,message_tool,
   send_message,followup_task,wait,list_agents,
   interrupt_agent}.rs, protocol AgentStatus, agent/status.rs
   is_final, agent/registry.rs depth limits,
   agent/control.rs render_input_preview. Specs and common
   error/input logic stay in codex_multi_agents.ml.
   AgentControl itself (thread spawn/resume/mailbox) is the
   session/agent line: it enters through the [host] record;
   argument validation order, depth gate, item emission
   order, status/result shaping and error mapping are
   transcribed here.
   ococ reuse: lib/tool_task.ml is opencode's task tool
   (different name/semantics — lion criterion: rewrite);
   no engine reuse. *)

module Json = Codex_json
module Spec = Codex_tool_spec
module Registry = Codex_registry
module Multi = Codex_multi_agents

(* ---- AgentStatus (protocol/src/protocol.rs) ---- *)

type agent_status =
  | Pending_init
  | Running
  | Interrupted
  | Completed of string option
  | Errored of string
  | Shutdown
  | Not_found

let agent_status_to_json = function
  | Pending_init -> Json.String "pending_init"
  | Running -> Json.String "running"
  | Interrupted -> Json.String "interrupted"
  | Completed None -> Json.Object [ ("completed", Json.Null) ]
  | Completed (Some message) ->
      Json.Object [ ("completed", Json.String message) ]
  | Errored message -> Json.Object [ ("errored", Json.String message) ]
  | Shutdown -> Json.String "shutdown"
  | Not_found -> Json.String "not_found"

(* agent/status.rs is_final *)
let status_is_final = function
  | Pending_init | Running | Interrupted -> false
  | Completed _ | Errored _ | Shutdown | Not_found -> true

(* CollabAgentToolCallStatus mapping *)
type collab_call_status = In_progress | Call_completed | Call_failed

let collab_call_status_to_string = function
  | In_progress -> "in_progress"
  | Call_completed -> "completed"
  | Call_failed -> "failed"

let collab_tool_call_status status receiver_thread_id =
  match status with
  | Errored _ | Not_found -> Call_failed
  | _ when receiver_thread_id <> None -> Call_completed
  | _ -> Call_failed

(* ---- depth (agent/registry.rs) ---- *)

let next_thread_spawn_depth session_depth = session_depth + 1
let exceeds_thread_spawn_depth_limit depth max_depth = depth > max_depth

let depth_limit_message = "Agent depth limit reached. Solve the task yourself."

(* ---- ids / input ---- *)

(* ThreadId::from_string: UUID shape; error wording keeps the
   debug rendering slot *)
let is_uuid_shape s =
  String.length s = 36
  && List.for_all
       (fun i ->
         let c = s.[i] in
         if List.mem i [ 8; 13; 18; 23 ] then c = '-'
         else
           (c >= '0' && c <= '9')
           || (c >= 'a' && c <= 'f')
           || (c >= 'A' && c <= 'F'))
       (List.init 36 Fun.id)

let parse_agent_id_target target =
  if is_uuid_shape target then Ok target
  else
    Error
      (Registry.Respond_to_model
         (Printf.sprintf "invalid agent id %s: invalid UUID" target))

let parse_agent_id_targets targets =
  if targets = [] then
    Error (Registry.Respond_to_model "agent ids must be non-empty")
  else
    let rec go acc = function
      | [] -> Ok (List.rev acc)
      | target :: rest -> (
          match parse_agent_id_target target with
          | Ok id -> go (id :: acc) rest
          | Error _ as e -> e)
    in
    go [] targets

let function_arguments payload =
  match payload with
  | Registry.Function_payload { arguments } -> Ok arguments
  | _ -> Error (Registry.Respond_to_model Multi.collab_unsupported_payload)

let parse_arguments arguments =
  match Json.of_string arguments with
  | Ok (Json.Object _ as json) -> Ok json
  | Ok _ ->
      Error
        (Registry.Respond_to_model
           "failed to parse function arguments: invalid type")
  | Error err ->
      Error
        (Registry.Respond_to_model
           ("failed to parse function arguments: " ^ err))

let opt_string json name =
  match Json.member name json with
  | Some (Json.String value) -> Some value
  | _ -> None

let opt_bool json name =
  match Json.member name json with
  | Some (Json.Bool value) -> Some value
  | _ -> None

let opt_int json name =
  match Json.member name json with
  | Some (Json.Int value) -> Some value
  | _ -> None

(* UserInput items ride as JSON; render_input_preview *)
let render_input_preview items =
  items
  |> List.map (fun item ->
         match Json.member "type" item with
         | Some (Json.String "text") -> (
             match Json.member "text" item with
             | Some (Json.String text) -> text
             | _ -> "[input]")
         | Some (Json.String "image") -> "[image]"
         | Some (Json.String "local_image") -> (
             match Json.member "path" item with
             | Some (Json.String path) -> "[local_image:" ^ path ^ "]"
             | _ -> "[input]")
         | Some (Json.String "audio") -> "[audio]"
         | Some (Json.String "local_audio") -> (
             match Json.member "path" item with
             | Some (Json.String path) -> "[local_audio:" ^ path ^ "]"
             | _ -> "[input]")
         | Some (Json.String "skill") -> (
             match (Json.member "name" item, Json.member "path" item) with
             | Some (Json.String name), Some (Json.String path) ->
                 Printf.sprintf "[skill:$%s](%s)" name path
             | _ -> "[input]")
         | Some (Json.String "mention") -> (
             match (Json.member "name" item, Json.member "path" item) with
             | Some (Json.String name), Some (Json.String path) ->
                 Printf.sprintf "[mention:$%s](%s)" name path
             | _ -> "[input]")
         | _ -> "[input]")
  |> String.concat "\n"

let collab_input_items json =
  let message = opt_string json "message" in
  let items =
    match Json.member "items" json with
    | Some (Json.Array items) -> Some items
    | _ -> None
  in
  match
    Multi.parse_collab_input message
      (Option.map (List.map (fun item -> Multi.Structured_item item)) items)
  with
  | Error message -> Error (Registry.Respond_to_model message)
  | Ok parsed ->
      Ok
        (List.map
           (function
             | Multi.Text_item text ->
                 Json.Object
                   [ ("type", Json.String "text"); ("text", Json.String text) ]
             | Multi.Structured_item item -> item)
           parsed)

(* thread_spawn_source / AgentPath join validation *)
let agent_path_join parent_path task_name =
  if
    task_name = ""
    || String.contains task_name '/'
    || String.trim task_name <> task_name
  then
    Error
      (Registry.Respond_to_model
         (Printf.sprintf "invalid agent task name `%s`" task_name))
  else
    Ok
      (match parent_path with
       | None | Some "" | Some "/" -> "/" ^ task_name
       | Some parent -> parent ^ "/" ^ task_name)

type agent_metadata = {
  agent_nickname : string option;
  agent_role : string option;
  agent_path : string option;
}

let empty_metadata =
  { agent_nickname = None; agent_role = None; agent_path = None }

(* CollabAgentToolCallItem emission shape *)
type collab_item = {
  id : string;
  tool : string;
  status : collab_call_status;
  sender_thread_id : string;
  receiver_thread_ids : string list;
  receiver_agents : (string * agent_metadata) list;
  prompt : string option;
  model : string option;
  reasoning_effort : string option;
  agents_states : (string * agent_status) list;
}

let collab_item_to_json item =
  Json.Object
    [
      ("id", Json.String item.id);
      ("tool", Json.String item.tool);
      ("status", Json.String (collab_call_status_to_string item.status));
      ("sender_thread_id", Json.String item.sender_thread_id);
      ( "receiver_thread_ids",
        Json.Array (List.map (fun id -> Json.String id) item.receiver_thread_ids) );
      ( "receiver_agents",
        Json.Array
          (List.map
             (fun (thread_id, metadata) ->
               Json.Object
                 (( "thread_id", Json.String thread_id )
                 :: (match metadata.agent_nickname with
                     | None -> []
                     | Some nickname -> [ ("agent_nickname", Json.String nickname) ])
                 @
                 match metadata.agent_role with
                 | None -> []
                 | Some role -> [ ("agent_role", Json.String role) ]))
             item.receiver_agents) );
      ( "prompt",
        match item.prompt with None -> Json.Null | Some p -> Json.String p );
      ( "model",
        match item.model with None -> Json.Null | Some m -> Json.String m );
      ( "reasoning_effort",
        match item.reasoning_effort with
        | None -> Json.Null
        | Some effort -> Json.String effort );
      ( "agents_states",
        Json.Object
          (List.map
             (fun (id, status) -> (id, agent_status_to_json status))
             item.agents_states) );
    ]

(* ---- host (AgentControl injection) ---- *)

type spawn_outcome = {
  thread_id : string;
  status : agent_status;
  nickname : string option;
  role : string option;
  model : string;
  reasoning_effort : string;
}

type host = {
  sender_thread_id : string;
  session_depth : int;
  agent_max_depth : int;
  selected_environment_count : int;
  (* prepare_agent_spawn_config: role/model/effort resolution *)
  prepare_spawn :
    role_name:string option ->
    model:string option ->
    reasoning_effort:string option ->
    service_tier:string option ->
    fork_context:bool ->
    (string option, string) result;
  spawn :
    input_items:Json.t list ->
    role_name:string option ->
    fork_context:bool ->
    (spawn_outcome, Multi.collab_error_kind) result;
  get_agent_metadata : string -> agent_metadata option;
  (* owned_live_thread authorization *)
  owned_live_thread : string -> (unit, Multi.collab_error_kind) result;
  ensure_agent_in_session : string -> (unit, Multi.collab_error_kind) result;
  ensure_v2_agent_loaded : string -> (unit, Multi.collab_error_kind) result;
  interrupt_thread : string -> (unit, Multi.collab_error_kind) result;
  send_input :
    target:string ->
    input_items:Json.t list ->
    (string, Multi.collab_error_kind) result;
  agent_status : string -> agent_status;
  (* wait: subscribe + collect final statuses within timeout;
     returns (id, status) pairs that reached final *)
  wait_final :
    targets:string list ->
    timeout_ms:int ->
    ((string * agent_status) list, Registry.function_call_error) result;
  resolve_owner_session : string -> (string option, Multi.collab_error_kind) result;
  session_id : string;
  close_agent :
    string -> (agent_status * agent_metadata, Multi.collab_error_kind) result;
  close_unloaded_agent :
    string -> (agent_status * agent_metadata, Multi.collab_error_kind) result;
  resume_agent :
    string -> (agent_status * agent_metadata, Multi.collab_error_kind) result;
  emit_started : collab_item -> unit;
  emit_completed : collab_item -> unit;
}

let agent_error agent_id error =
  Registry.Respond_to_model (Multi.collab_agent_error agent_id error)

let output_of_json tool_name result =
  let output = Multi.agent_tool_output tool_name result in
  { Registry.text = Multi.agent_tool_output_text output; success = output.success; content_items = None }

let wait_output_of_json result =
  let output = Multi.wait_agent_output result in
  { Registry.text = Multi.agent_tool_output_text output; success = output.success; content_items = None }

(* ---- v1 spawn_agent ---- *)

let spawn_search_text =
  "spawn_agent spawn agent subagent sub-agent delegate delegation parallel \
   work worker explorer no-apps fork model reasoning"

let handle_spawn_v1 host ~call_id payload =
  match function_arguments payload with
  | Error _ as e -> e
  | Ok arguments -> (
      match parse_arguments arguments with
      | Error _ as e -> e
      | Ok json -> (
          let role_name =
            match opt_string json "agent_type" with
            | Some role when String.trim role <> "" -> Some (String.trim role)
            | _ -> None
          in
          match collab_input_items json with
          | Error _ as e -> e
          | Ok input_items ->
              let prompt = render_input_preview input_items in
              let fork_context_early =
                match opt_bool json "fork_context" with
                | Some value -> value
                | None -> false
              in
              if fork_context_early && role_name <> None then
                Error
                  (Registry.Respond_to_model
                     "Full-history forked agents inherit the parent \
                      agent type; omit agent_type, or spawn without \
                      a full-history fork.")
              else if
                host.selected_environment_count <> 1
                && List.exists
                     (fun item ->
                       match Json.member "type" item with
                       | Some
                           (Json.String ("local_image" | "local_audio")) ->
                           true
                       | _ -> false)
                     input_items
              then
                Error
                  (Registry.Respond_to_model
                     "Local attachments require exactly one selected \
                      environment.")
              else
              let child_depth = next_thread_spawn_depth host.session_depth in
              if exceeds_thread_spawn_depth_limit child_depth host.agent_max_depth
              then Error (Registry.Respond_to_model depth_limit_message)
              else
                let fork_context =
                  match opt_bool json "fork_context" with
                  | Some value -> value
                  | None -> false
                in
                (match
                   host.prepare_spawn ~role_name
                     ~model:(opt_string json "model")
                     ~reasoning_effort:(opt_string json "reasoning_effort")
                     ~service_tier:(opt_string json "service_tier")
                     ~fork_context
                 with
                 | Error message -> Error (Registry.Respond_to_model message)
                 | Ok prepared_role ->
                     host.emit_started
                       {
                         id = call_id;
                         tool = "spawn_agent";
                         status = In_progress;
                         sender_thread_id = host.sender_thread_id;
                         receiver_thread_ids = [];
                         receiver_agents = [];
                         prompt = Some prompt;
                         model =
                           Some
                             (match opt_string json "model" with
                              | Some model -> model
                              | None -> "");
                         reasoning_effort =
                           Some
                             (match opt_string json "reasoning_effort" with
                              | Some effort -> effort
                              | None -> "");
                         agents_states = [];
                       };
                     let result =
                       host.spawn ~input_items ~role_name:prepared_role
                         ~fork_context
                     in
                     let new_thread_id, status, nickname, role, model, effort =
                       match result with
                       | Ok outcome ->
                           ( Some outcome.thread_id,
                             outcome.status,
                             outcome.nickname,
                             outcome.role,
                             outcome.model,
                             outcome.reasoning_effort )
                       | Error _ ->
                           ( None,
                             Not_found,
                             None,
                             None,
                             (match opt_string json "model" with
                              | Some model -> model
                              | None -> ""),
                             match opt_string json "reasoning_effort" with
                             | Some effort -> effort
                             | None -> "" )
                     in
                     host.emit_completed
                       {
                         id = call_id;
                         tool = "spawn_agent";
                         status = collab_tool_call_status status new_thread_id;
                         sender_thread_id = host.sender_thread_id;
                         receiver_thread_ids =
                           (match new_thread_id with
                            | Some id -> [ id ]
                            | None -> []);
                         receiver_agents =
                           (match new_thread_id with
                            | Some id ->
                                [
                                  ( id,
                                    {
                                      agent_nickname = nickname;
                                      agent_role = role;
                                      agent_path = None;
                                    } );
                                ]
                            | None -> []);
                         prompt = Some prompt;
                         model = Some model;
                         reasoning_effort = Some effort;
                         agents_states =
                           (match new_thread_id with
                            | Some id -> [ (id, status) ]
                            | None -> []);
                       };
                     (match result with
                      | Error error ->
                          Error
                            (Registry.Respond_to_model
                               (Multi.collab_spawn_error error))
                      | Ok outcome ->
                          Ok
                            (output_of_json "spawn_agent"
                               (Json.Object
                                  [
                                    ("agent_id", Json.String outcome.thread_id);
                                    ( "nickname",
                                      match outcome.nickname with
                                      | None -> Json.Null
                                      | Some nickname -> Json.String nickname );
                                  ]))))))

(* ---- v1 send_input ---- *)

let send_input_search_text =
  "send_input send message existing agent subagent follow up interrupt \
   redirect queue target"

let handle_send_input_v1 host ~call_id payload =
  match function_arguments payload with
  | Error _ as e -> e
  | Ok arguments -> (
      match parse_arguments arguments with
      | Error _ as e -> e
      | Ok json -> (
          match opt_string json "target" with
          | None ->
              Error
                (Registry.Respond_to_model
                   "failed to parse function arguments: missing field `target`")
          | Some target -> (
              match parse_agent_id_target target with
              | Error _ as e -> e
              | Ok receiver_thread_id -> (
                  match collab_input_items json with
                  | Error _ as e -> e
                  | Ok input_items ->
                      let prompt = render_input_preview input_items in
                      let receiver_agent =
                        host.get_agent_metadata receiver_thread_id
                      in
                      let residency =
                        match receiver_agent with
                        | None -> Ok ()
                        | Some _ -> (
                            match
                              host.ensure_agent_in_session receiver_thread_id
                            with
                            | Error error ->
                                Error (agent_error receiver_thread_id error)
                            | Ok () -> (
                                match
                                  host.ensure_v2_agent_loaded
                                    receiver_thread_id
                                with
                                | Error error ->
                                    Error (agent_error receiver_thread_id error)
                                | Ok () -> Ok ()))
                      in
                      (match residency with
                       | Error _ as e -> e
                       | Ok () -> (
                           match host.owned_live_thread receiver_thread_id with
                           | Error error ->
                               Error (agent_error receiver_thread_id error)
                           | Ok () ->
                               let interrupt =
                                 match opt_bool json "interrupt" with
                                 | Some value -> value
                                 | None -> false
                               in
                               let interrupted =
                                 if interrupt then
                                   match
                                     host.interrupt_thread receiver_thread_id
                                   with
                                   | Error error ->
                                       Error
                                         (agent_error receiver_thread_id error)
                                   | Ok () -> Ok ()
                                 else Ok ()
                               in
                               (match interrupted with
                                | Error _ as e -> e
                                | Ok () ->
                                    host.emit_started
                                      {
                                        id = call_id;
                                        tool = "send_input";
                                        status = In_progress;
                                        sender_thread_id =
                                          host.sender_thread_id;
                                        receiver_thread_ids =
                                          [ receiver_thread_id ];
                                        receiver_agents = [];
                                        prompt = Some prompt;
                                        model = None;
                                        reasoning_effort = None;
                                        agents_states = [];
                                      };
                                    let result =
                                      host.send_input
                                        ~target:receiver_thread_id
                                        ~input_items
                                    in
                                    let status =
                                      match result with
                                      | Error Multi.Internal_agent_died ->
                                          Not_found
                                      | _ -> host.agent_status receiver_thread_id
                                    in
                                    let metadata =
                                      match receiver_agent with
                                      | Some metadata -> metadata
                                      | None -> empty_metadata
                                    in
                                    host.emit_completed
                                      {
                                        id = call_id;
                                        tool = "send_input";
                                        status =
                                          collab_tool_call_status status
                                            (Some receiver_thread_id);
                                        sender_thread_id =
                                          host.sender_thread_id;
                                        receiver_thread_ids =
                                          [ receiver_thread_id ];
                                        receiver_agents =
                                          [ (receiver_thread_id, metadata) ];
                                        prompt = Some prompt;
                                        model = None;
                                        reasoning_effort = None;
                                        agents_states =
                                          [ (receiver_thread_id, status) ];
                                      };
                                    (match result with
                                     | Error error ->
                                         Error
                                           (agent_error receiver_thread_id
                                              error)
                                     | Ok submission_id ->
                                         Ok
                                           (output_of_json "send_input"
                                              (Json.Object
                                                 [
                                                   ( "submission_id",
                                                     Json.String submission_id );
                                                 ]))))))))))

(* ---- v1 wait_agent ---- *)

let wait_search_text =
  "wait_agent wait agent subagent status final result complete timeout targets"

let wait_tool_call_status statuses =
  if
    List.exists
      (fun (_, status) ->
        match status with Errored _ | Not_found -> true | _ -> false)
      statuses
  then Call_failed
  else Call_completed

let handle_wait_v1 host ~call_id ~options payload =
  match function_arguments payload with
  | Error _ as e -> e
  | Ok arguments -> (
      match parse_arguments arguments with
      | Error _ as e -> e
      | Ok json -> (
          let targets =
            match Json.member "targets" json with
            | Some (Json.Array items) ->
                List.filter_map
                  (function Json.String s -> Some s | _ -> None)
                  items
            | _ -> []
          in
          match parse_agent_id_targets targets with
          | Error _ as e -> e
          | Ok receiver_thread_ids -> (
              let timeout_ms =
                match opt_int json "timeout_ms" with
                | Some ms -> ms
                | None -> Multi.default_wait_timeout_ms
              in
              if timeout_ms <= 0 then
                Error
                  (Registry.Respond_to_model
                     "timeout_ms must be greater than zero")
              else
                let timeout_ms = Multi.clamp_wait_timeout options timeout_ms in
                (* authorization: only owned live threads appear as
                   receivers; unauthorized targets still report
                   NotFound in the result map *)
                let receiver_agents =
                  List.filter_map
                    (fun id ->
                      match host.owned_live_thread id with
                      | Ok () ->
                          let metadata =
                            match host.get_agent_metadata id with
                            | Some metadata -> metadata
                            | None -> empty_metadata
                          in
                          Some (id, metadata)
                      | Error _ -> None)
                    receiver_thread_ids
                in
                let target_name id =
                  match List.assoc_opt id receiver_agents with
                  | Some metadata -> (
                      match metadata.agent_path with
                      | Some path -> path
                      | None -> id)
                  | None -> id
                in
                host.emit_started
                  {
                    id = call_id;
                    tool = "wait";
                    status = In_progress;
                    sender_thread_id = host.sender_thread_id;
                    receiver_thread_ids = List.map fst receiver_agents;
                    receiver_agents;
                    prompt = None;
                    model = None;
                    reasoning_effort = None;
                    agents_states = [];
                  };
                match host.wait_final ~targets:receiver_thread_ids ~timeout_ms with
                | Error _ as e -> e
                | Ok statuses ->
                    let timed_out = statuses = [] in
                    let status = wait_tool_call_status statuses in
                    let retained =
                      List.filter
                        (fun (id, status) ->
                          List.mem_assoc id receiver_agents
                          && status <> Not_found)
                        statuses
                    in
                    host.emit_completed
                      {
                        id = call_id;
                        tool = "wait";
                        status;
                        sender_thread_id = host.sender_thread_id;
                        receiver_thread_ids = List.map fst retained;
                        receiver_agents =
                          List.filter
                            (fun (id, _) -> List.mem_assoc id retained)
                            receiver_agents;
                        prompt = None;
                        model = None;
                        reasoning_effort = None;
                        agents_states = retained;
                      };
                    Ok
                      (wait_output_of_json
                         (Json.Object
                            [
                              ( "status",
                                Json.Object
                                  (List.map
                                     (fun (id, status) ->
                                       ( target_name id,
                                         agent_status_to_json status ))
                                     statuses) );
                              ("timed_out", Json.Bool timed_out);
                            ])))))

(* ---- v1 close_agent / resume_agent ---- *)

let close_search_text =
  "close_agent close shutdown stop agent subagent thread status target"

let handle_close_v1 host ~call_id payload =
  match function_arguments payload with
  | Error _ as e -> e
  | Ok arguments -> (
      match parse_arguments arguments with
      | Error _ as e -> e
      | Ok json -> (
          match opt_string json "target" with
          | None ->
              Error
                (Registry.Respond_to_model
                   "failed to parse function arguments: missing field `target`")
          | Some target -> (
              match parse_agent_id_target target with
              | Error _ as e -> e
              | Ok agent_id -> (
                  let receiver_agent = host.get_agent_metadata agent_id in
                  match host.resolve_owner_session agent_id with
                  | Error error -> Error (agent_error agent_id error)
                  | Ok owner ->
                      let close_unloaded =
                        owner = None && receiver_agent <> None
                      in
                      if owner <> Some host.session_id && not close_unloaded
                      then
                        Error
                          (agent_error agent_id
                             (Multi.Thread_not_found agent_id))
                      else begin
                        host.emit_started
                          {
                            id = call_id;
                            tool = "close_agent";
                            status = In_progress;
                            sender_thread_id = host.sender_thread_id;
                            receiver_thread_ids = [ agent_id ];
                            receiver_agents = [];
                            prompt = None;
                            model = None;
                            reasoning_effort = None;
                            agents_states = [];
                          };
                        let previous_status =
                          if close_unloaded then Not_found
                          else
                            match host.owned_live_thread agent_id with
                            | Ok () -> host.agent_status agent_id
                            | Error _ -> Not_found
                        in
                        let result =
                          if close_unloaded then
                            host.close_unloaded_agent agent_id
                          else host.close_agent agent_id
                        in
                        let status, metadata =
                          match result with
                          | Ok (status, metadata) -> (status, metadata)
                          | Error _ ->
                              ( previous_status,
                                match receiver_agent with
                                | Some metadata -> metadata
                                | None -> empty_metadata )
                        in
                        host.emit_completed
                          {
                            id = call_id;
                            tool = "close_agent";
                            status =
                              collab_tool_call_status status (Some agent_id);
                            sender_thread_id = host.sender_thread_id;
                            receiver_thread_ids = [ agent_id ];
                            receiver_agents = [ (agent_id, metadata) ];
                            prompt = None;
                            model = None;
                            reasoning_effort = None;
                            agents_states = [ (agent_id, status) ];
                          };
                        match result with
                        | Error error -> Error (agent_error agent_id error)
                        | Ok _ ->
                            Ok
                              (output_of_json "close_agent"
                                 (Json.Object
                                    [
                                      ( "previous_status",
                                        agent_status_to_json status );
                                    ]))
                      end))))

let resume_search_text =
  "resume_agent resume reopen closed agent subagent thread id target"

let handle_resume_v1 host ~call_id payload =
  match function_arguments payload with
  | Error _ as e -> e
  | Ok arguments -> (
      match parse_arguments arguments with
      | Error _ as e -> e
      | Ok json -> (
          match opt_string json "id" with
          | None ->
              Error
                (Registry.Respond_to_model
                   "failed to parse function arguments: missing field `id`")
          | Some id -> (
              match parse_agent_id_target id with
              | Error _ as e -> e
              | Ok receiver_thread_id ->
                  let receiver_agent =
                    match host.get_agent_metadata receiver_thread_id with
                    | Some metadata -> metadata
                    | None -> empty_metadata
                  in
                  let child_depth =
                    next_thread_spawn_depth host.session_depth
                  in
                  if
                    exceeds_thread_spawn_depth_limit child_depth
                      host.agent_max_depth
                  then Error (Registry.Respond_to_model depth_limit_message)
                  else
                    (match host.ensure_agent_in_session receiver_thread_id with
                     | Error error ->
                         Error (agent_error receiver_thread_id error)
                     | Ok () ->
                         host.emit_started
                           {
                             id = call_id;
                             tool = "resume_agent";
                             status = In_progress;
                             sender_thread_id = host.sender_thread_id;
                             receiver_thread_ids = [ receiver_thread_id ];
                             receiver_agents =
                               [ (receiver_thread_id, receiver_agent) ];
                             prompt = None;
                             model = None;
                             reasoning_effort = None;
                             agents_states = [];
                           };
                         let result = host.resume_agent receiver_thread_id in
                         let status, metadata, error =
                           match result with
                           | Ok (status, metadata) -> (status, metadata, None)
                           | Error error ->
                               let status =
                                 match
                                   host.owned_live_thread receiver_thread_id
                                 with
                                 | Ok () ->
                                     host.agent_status receiver_thread_id
                                 | Error _ -> Not_found
                               in
                               (status, receiver_agent, Some error)
                         in
                         host.emit_completed
                           {
                             id = call_id;
                             tool = "resume_agent";
                             status =
                               collab_tool_call_status status
                                 (Some receiver_thread_id);
                             sender_thread_id = host.sender_thread_id;
                             receiver_thread_ids = [ receiver_thread_id ];
                             receiver_agents =
                               [ (receiver_thread_id, metadata) ];
                             prompt = None;
                             model = None;
                             reasoning_effort = None;
                             agents_states = [ (receiver_thread_id, status) ];
                           };
                         (match error with
                          | Some error ->
                              Error (agent_error receiver_thread_id error)
                          | None ->
                              Ok
                                (output_of_json "resume_agent"
                                   (Json.Object
                                      [
                                        ( "status",
                                          agent_status_to_json status );
                                      ])))))))

(* v1 registry handlers: Function payloads only
   (matches_kind), search source "Multi-agent tools" *)
let multi_agent_tool_search_source_name = "Multi-agent tools"
let multi_agent_tool_search_source_description = "Spawn and manage sub-agents."

let matches_function_payload = function
  | Registry.Function_payload _ -> true
  | _ -> false

let v1_registry_handlers host ~call_id ~spawn_options ~wait_options =
  let make name spec handle : Registry.handler =
    {
      Registry.tool_name =
        Spec.namespaced Multi.multi_agent_v1_namespace name;
      spec;
      supports_parallel_tool_calls = false;
      handle =
        (fun payload ->
          match handle payload with
          | Ok output -> Ok output
          | Error err -> Error (Registry.function_call_error_to_string err));
    }
  in
  [
    make "spawn_agent"
      (Multi.create_spawn_agent_tool_v1 spawn_options)
      (handle_spawn_v1 host ~call_id);
    make "send_input" (Multi.create_send_input_tool_v1 ())
      (handle_send_input_v1 host ~call_id);
    make "resume_agent" (Multi.create_resume_agent_tool ())
      (handle_resume_v1 host ~call_id);
    make "wait_agent"
      (Multi.create_wait_agent_tool_v1 wait_options)
      (handle_wait_v1 host ~call_id ~options:wait_options);
    make "close_agent" (Multi.create_close_agent_tool_v1 ())
      (handle_close_v1 host ~call_id);
  ]


(* serde deny_unknown_fields on every v2 argument struct:
   legacy fields (items, interrupt) are rejected, never
   silently ignored. *)
let reject_unknown_fields json allowed =
  match json with
  | Json.Object fields -> (
      match
        List.find_opt (fun (name, _) -> not (List.mem name allowed)) fields
      with
      | Some (name, _) ->
          Error
            (Registry.Respond_to_model
               (Printf.sprintf
                  "failed to parse function arguments: unknown field \
                   `%s`"
                  name))
      | None -> Ok ())
  | _ -> Ok ()

let validate_agent_name name =
  if name = "" then Error "agent_name must not be empty"
  else if name = "root" then Error "agent_name `root` is reserved"
  else if name = "." || name = ".." then
    Error (Printf.sprintf "agent_name `%s` is reserved" name)
  else if String.contains name '/' then
    Error "agent_name must not contain `/`"
  else if
    not
      (String.for_all
         (fun c ->
           (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9') || c = '_')
         name)
  then
    Error
      "agent_name must use only lowercase letters, digits, and \
       underscores"
  else Ok ()

(* ---- v2 surface (feature multi_agent_v2, default off) ---- *)

type message_delivery_mode = Queue_only | Trigger_turn

(* agent_message_from_tool: plaintext sources stay plaintext,
   direct function calls are encrypted *)
type agent_message = Plaintext of string | Encrypted of string

let agent_message_from_tool ~source message =
  match source with
  | Registry.Direct_plaintext_message | Registry.Code_mode_source ->
      Plaintext message
  | Registry.Direct_source -> Encrypted message

let message_content message =
  if String.trim message = "" then
    Error (Registry.Respond_to_model "Empty message can't be sent to an agent")
  else Ok message

type v2_host = {
  resolve_agent_target : string -> (string, Registry.function_call_error) result;
  send_message :
    target:string ->
    message:agent_message ->
    mode:message_delivery_mode ->
    (agent_metadata, Multi.collab_error_kind) result;
  emit_activity : agent_thread_id:string -> agent_path:string -> unit;
  wait_activity :
    timeout_ms:int -> [ `Mailbox | `Steered | `Timed_out ];
  list_agents :
    path_prefix:string option -> (string * agent_status) list;
  interrupt_agent :
    string -> (agent_status, Multi.collab_error_kind) result;
}

let handle_message_tool_v2 host ~source ~mode payload =
  match function_arguments payload with
  | Error _ as e -> e
  | Ok arguments -> (
      match parse_arguments arguments with
      | Error _ as e -> e
      | Ok json -> (
          match reject_unknown_fields json [ "target"; "message" ] with
          | Error _ as e -> e
          | Ok () -> (
              match (opt_string json "target", opt_string json "message") with
              | Some target, Some message -> (
                  match message_content message with
                  | Error _ as e -> e
                  | Ok message -> (
                      match host.resolve_agent_target target with
                      | Error _ as e -> e
                      | Ok receiver_thread_id -> (
                          match
                            host.send_message ~target:receiver_thread_id
                              ~message:
                                (agent_message_from_tool ~source message)
                              ~mode
                          with
                          | Error error ->
                              Error
                                (Registry.Respond_to_model
                                   (Multi.collab_v2_agent_error
                                      receiver_thread_id error))
                          | Ok metadata -> (
                              match metadata.agent_path with
                              | None ->
                                  Error
                                    (Registry.Respond_to_model
                                       "target agent is missing an \
                                        agent_path")
                              | Some agent_path ->
                                  host.emit_activity
                                    ~agent_thread_id:receiver_thread_id
                                    ~agent_path;
                                  Ok
                                    { Registry.text = "";
                                      success = Some true;
                                      content_items = None }))))
              | _ ->
                  Error
                    (Registry.Respond_to_model
                       "failed to parse function arguments: missing \
                        field"))))

type v2_wait_options = {
  min_timeout_ms : int;
  max_timeout_ms : int;
  default_timeout_ms : int;
}

let handle_wait_v2 host ~options payload =
  match function_arguments payload with
  | Error _ as e -> e
  | Ok arguments -> (
      match parse_arguments arguments with
      | Error _ as e -> e
      | Ok json -> (
          match reject_unknown_fields json [ "timeout_ms" ] with
          | Error _ as e -> e
          | Ok () ->
              let requested = opt_int json "timeout_ms" in
              (match requested with
               | Some ms when ms > options.max_timeout_ms ->
                   Error
                     (Registry.Respond_to_model
                        (Printf.sprintf "timeout_ms must be at most %d"
                           options.max_timeout_ms))
               | _ ->
                   let timeout_ms =
                     match requested with
                     | Some ms -> max ms options.min_timeout_ms
                     | None -> options.default_timeout_ms
                   in
                   let outcome = host.wait_activity ~timeout_ms in
                   let message =
                     match outcome with
                     | `Mailbox -> "Wait completed."
                     | `Steered -> "Wait interrupted by new input."
                     | `Timed_out -> "Wait timed out."
                   in
                   let message =
                     match requested with
                     | Some requested when requested < timeout_ms ->
                         Printf.sprintf
                           "%s\n\nRequested timeout of %dms was \
                            clamped to the minimum of %dms."
                           message requested timeout_ms
                     | _ -> message
                   in
                   Ok
                     (wait_output_of_json
                        (Json.Object
                           [ ("message", Json.String message);
                             ( "timed_out",
                               Json.Bool (outcome = `Timed_out) ) ])))))

let handle_list_agents_v2 host payload =
  match function_arguments payload with
  | Error _ as e -> e
  | Ok arguments -> (
      match parse_arguments arguments with
      | Error _ as e -> e
      | Ok json -> (
          match reject_unknown_fields json [ "path_prefix" ] with
          | Error _ as e -> e
          | Ok () ->
              let agents =
                host.list_agents
                  ~path_prefix:(opt_string json "path_prefix")
              in
              Ok
                (output_of_json "list_agents"
                   (Json.Object
                      [ ( "agents",
                          Json.Array
                            (List.map
                               (fun (agent_name, status) ->
                                 Json.Object
                                   [ ("agent_name", Json.String agent_name);
                                     ( "agent_status",
                                       agent_status_to_json status ) ])
                               agents) ) ]))))

let handle_interrupt_v2 host payload =
  match function_arguments payload with
  | Error _ as e -> e
  | Ok arguments -> (
      match parse_arguments arguments with
      | Error _ as e -> e
      | Ok json -> (
          match reject_unknown_fields json [ "target" ] with
          | Error _ as e -> e
          | Ok () -> (
              match opt_string json "target" with
              | None ->
                  Error
                    (Registry.Respond_to_model
                       "failed to parse function arguments: missing \
                        field `target`")
              | Some target -> (
                  match host.resolve_agent_target target with
                  | Error _ as e -> e
                  | Ok receiver_thread_id -> (
                      match host.interrupt_agent receiver_thread_id with
                      | Error error ->
                          Error
                            (Registry.Respond_to_model
                               (Multi.collab_v2_agent_error
                                  receiver_thread_id error))
                      | Ok previous_status ->
                          Ok
                            (output_of_json "interrupt_agent"
                               (Json.Object
                                  [ ( "previous_status",
                                      agent_status_to_json
                                        previous_status ) ])))))))

(* ---- v2 spawn_agent (multi_agents_v2/spawn.rs) ---- *)

type fork_mode = No_fork | Full_history_fork

type v2_spawn_outcome = {
  spawn_thread_id : string;
  spawn_task_name : string;
  spawn_nickname : string option;
  spawn_status : agent_status;
}

type v2_spawn_host = {
  expose_spawn_environment_ids : bool;
  hide_spawn_agent_metadata : bool;
  spawn_v2 :
    task_name:string ->
    message:agent_message ->
    fork_mode:fork_mode option ->
    agent_type:string option ->
    model:string option ->
    reasoning_effort:string option ->
    service_tier:string option ->
    environment_ids:string list option ->
    (v2_spawn_outcome, string) result;
}

(* SpawnAgentArgs::fork_mode: legacy fork_context is
   rejected outright; fork_turns defaults to all, none
   disables the fork, a positive count is accepted as
   full-history (legacy), anything else is rejected. *)
let v2_fork_mode json =
  if Json.member "fork_context" json <> None then
    Error
      (Registry.Respond_to_model
         "fork_context is not supported in MultiAgentV2; use \
          fork_turns instead")
  else
    let fork_turns =
      match opt_string json "fork_turns" with
      | Some value when String.trim value <> "" -> String.trim value
      | _ -> "all"
    in
    let lower = String.lowercase_ascii fork_turns in
    if lower = "none" then Ok None
    else if
      lower = "all"
      || (fork_turns <> ""
          && String.for_all (fun c -> c >= '0' && c <= '9') fork_turns
          && int_of_string_opt fork_turns <> Some 0)
    then Ok (Some Full_history_fork)
    else
      Error
        (Registry.Respond_to_model "fork_turns must be `none` or `all`")

let handle_spawn_v2 host ~source payload =
  match function_arguments payload with
  | Error _ as e -> e
  | Ok arguments -> (
      match parse_arguments arguments with
      | Error _ as e -> e
      | Ok json -> (
          match
            reject_unknown_fields json
              [ "message"; "task_name"; "agent_type"; "model";
                "reasoning_effort"; "service_tier"; "environment_ids";
                "fork_turns"; "fork_context" ]
          with
          | Error _ as e -> e
          | Ok () -> (
              match
                (opt_string json "message", opt_string json "task_name")
              with
              | None, _ ->
                  Error
                    (Registry.Respond_to_model
                       "failed to parse function arguments: missing \
                        field `message`")
              | _, None ->
                  Error
                    (Registry.Respond_to_model
                       "failed to parse function arguments: missing \
                        field `task_name`")
              | Some message, Some task_name -> (
                  let environment_ids =
                    match Json.member "environment_ids" json with
                    | Some (Json.Array items) ->
                        Some
                          (List.filter_map
                             (function
                               | Json.String s -> Some s | _ -> None)
                             items)
                    | Some _ -> Some []
                    | None -> None
                  in
                  if
                    environment_ids <> None
                    && not host.expose_spawn_environment_ids
                  then
                    Error
                      (Registry.Respond_to_model
                         "environment_ids is disabled")
                  else
                    match v2_fork_mode json with
                    | Error _ as e -> e
                    | Ok fork_mode -> (
                        match message_content message with
                        | Error _ as e -> e
                        | Ok message -> (
                            match validate_agent_name task_name with
                            | Error message ->
                                Error (Registry.Respond_to_model message)
                            | Ok () -> (
                                match
                                  host.spawn_v2 ~task_name
                                    ~message:
                                      (agent_message_from_tool ~source
                                         message)
                                    ~fork_mode
                                    ~agent_type:
                                      (opt_string json "agent_type")
                                    ~model:(opt_string json "model")
                                    ~reasoning_effort:
                                      (opt_string json "reasoning_effort")
                                    ~service_tier:
                                      (opt_string json "service_tier")
                                    ~environment_ids
                                with
                                | Error message ->
                                    Error
                                      (Registry.Respond_to_model message)
                                | Ok outcome ->
                                    Ok
                                      (output_of_json "spawn_agent"
                                         (Json.Object
                                            (("task_name",
                                              Json.String
                                                outcome.spawn_task_name)
                                             ::
                                             if
                                               host
                                                 .hide_spawn_agent_metadata
                                             then []
                                             else
                                               [ ( "nickname",
                                                   match
                                                     outcome.spawn_nickname
                                                   with
                                                   | Some nickname ->
                                                       Json.String nickname
                                                   | None -> Json.Null )
                                               ]))))))))))

(* v2 registry handlers: collaboration namespace, Function
   payloads only.  The invocation source reaches the message
   and spawn handlers (direct function calls encrypt,
   plaintext/code-mode sources stay plaintext), so these are
   runtimes with handle_invocation, not plain handlers. *)
let v2_registry_handlers ~message_host ~spawn_host ~spawn_options
    ~wait_options =
  let wrap_spec = function
    | Spec.Function tool ->
        Spec.Namespace
          {
            Spec.name = Multi.multi_agent_v2_namespace;
            description = Multi.multi_agent_v2_namespace_description;
            tools = [ Spec.Namespace_function tool ];
          }
    | spec -> spec
  in
  let make name spec handle =
    let handler : Registry.handler =
      {
        Registry.tool_name =
          Spec.namespaced Multi.multi_agent_v2_namespace name;
        spec = wrap_spec spec;
        supports_parallel_tool_calls = false;
        handle =
          (fun payload ->
            match handle Registry.Direct_source payload with
            | Ok output -> Ok output
            | Error err ->
                Error (Registry.function_call_error_to_string err));
      }
    in
    Registry.make_runtime
      ~matches_kind:matches_function_payload
      ~handle_invocation:(fun invocation ->
        handle invocation.Registry.source invocation.Registry.payload)
      handler
  in
  let wait : v2_wait_options =
    {
      min_timeout_ms = wait_options.Multi.min_timeout_ms;
      max_timeout_ms = wait_options.Multi.max_timeout_ms;
      default_timeout_ms = wait_options.Multi.default_timeout_ms;
    }
  in
  [
    make "spawn_agent"
      (Multi.create_spawn_agent_tool_v2 spawn_options None)
      (fun source payload -> handle_spawn_v2 spawn_host ~source payload);
    make "send_message" (Multi.create_send_message_tool ())
      (fun source payload ->
        handle_message_tool_v2 message_host ~source ~mode:Queue_only
          payload);
    make "followup_task" (Multi.create_followup_task_tool ())
      (fun source payload ->
        handle_message_tool_v2 message_host ~source ~mode:Trigger_turn
          payload);
    make "wait_agent" (Multi.create_wait_agent_tool_v2 wait_options)
      (fun _source payload ->
        handle_wait_v2 message_host ~options:wait payload);
    make "list_agents" (Multi.create_list_agents_tool ())
      (fun _source payload -> handle_list_agents_v2 message_host payload);
    make "interrupt_agent" (Multi.create_interrupt_agent_tool_v2 ())
      (fun _source payload -> handle_interrupt_v2 message_host payload);
  ]
