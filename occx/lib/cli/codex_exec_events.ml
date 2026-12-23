(* Exec JSONL event types (OCCX-015), transcribed from
   codex-rs/exec/src/exec_events.rs (ThreadEvent / ThreadItemDetails,
   serde tag = "type", snake_case item types).  8 event variants,
   13 item variants.  Serialization is hand-rolled JSON (stdlib only);
   field order follows the Rust struct declaration order, matching
   serde_json output for these types.

   STUB: WebSearchItem.action (codex_protocol::models::WebSearchAction)
   and McpToolCallItem arguments/result payloads are carried as raw
   JSON strings until the protocol types land (OCCX-007); AgentMessage
   phase is the wire string of MessagePhase. *)

type usage = {
  input_tokens : int64;
  cached_input_tokens : int64;
  cache_write_input_tokens : int64;
  output_tokens : int64;
  reasoning_output_tokens : int64;
}

let zero_usage =
  {
    input_tokens = 0L;
    cached_input_tokens = 0L;
    cache_write_input_tokens = 0L;
    output_tokens = 0L;
    reasoning_output_tokens = 0L;
  }

type command_execution_status =
  | In_progress
  | Completed
  | Failed
  | Declined

type patch_apply_status = Patch_in_progress | Patch_completed | Patch_failed
type patch_change_kind = Add | Delete | Update
type mcp_tool_call_status = Mcp_in_progress | Mcp_completed | Mcp_failed

type collab_tool_call_status =
  | Collab_in_progress
  | Collab_completed
  | Collab_failed
  | Collab_interrupted

type sub_agent_activity_kind = Interacted | Interrupted | Activity_completed

type collab_tool =
  | Spawn_agent
  | Send_input
  | Wait
  | Close_agent
  | Send_message
  | Followup_task
  | Interrupt_agent
  | List_agents

type collab_agent_status =
  | Pending_init
  | Running
  | Agent_interrupted
  | Agent_completed
  | Errored
  | Shutdown
  | Not_found

type collab_agent_state = { status : collab_agent_status; message : string option }

type file_update_change = {
  path : string;
  path_uri : string option;
  move_path_uri : string option;
  kind : patch_change_kind;
}

type error_severity = Warning

type todo_item = { text : string; completed : bool }

type thread_item_details =
  | Agent_message of { text : string; phase : string option }
  | Reasoning of { text : string }
  | Command_execution of {
      command : string;
      aggregated_output : string;
      exit_code : int option;
      status : command_execution_status;
    }
  | File_change of {
      changes : file_update_change list;
      status : patch_apply_status;
    }
  | Mcp_tool_call of {
      server : string;
      tool : string;
      arguments_json : string; (* STUB: raw JSON, see header *)
      progress : string option;
      result_json : string option; (* STUB: McpToolCallItemResult *)
      error_message : string option;
      status : mcp_tool_call_status;
    }
  | Tool_call of { tool : string }
  | Function_call_output of { name : string }
  | Hook_prompt
  | Sub_agent_activity of { kind : sub_agent_activity_kind }
  | Collab_tool_call of {
      tool : collab_tool;
      sender_thread_id : string;
      receiver_thread_ids : string list;
      prompt : string option;
      agents_states : (string * collab_agent_state) list;
      status : collab_tool_call_status;
    }
  | Web_search of {
      call_id : string;
      query : string;
      action_json : string; (* STUB: WebSearchAction, see header *)
      results_json : string option;
    }
  | Todo_list of { items : todo_item list }
  | Error_item of { message : string; severity : error_severity option }

type thread_item = { id : string; details : thread_item_details }

type thread_error = { message : string }

type thread_event =
  | Thread_started of { thread_id : string }
  | Turn_started
  | Turn_completed of { usage : usage }
  | Turn_failed of { error : thread_error }
  | Item_started of { item : thread_item }
  | Item_updated of { item : thread_item }
  | Item_completed of { item : thread_item }
  | Error of thread_error

(* ---- JSON serialization ---- *)

let escape s =
  let buf = Buffer.create (String.length s + 8) in
  Buffer.add_char buf '"';
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string buf "\\\""
      | '\\' -> Buffer.add_string buf "\\\\"
      | '\n' -> Buffer.add_string buf "\\n"
      | '\r' -> Buffer.add_string buf "\\r"
      | '\t' -> Buffer.add_string buf "\\t"
      | '\b' -> Buffer.add_string buf "\\b"
      | '\012' -> Buffer.add_string buf "\\f"
      | c when Char.code c < 0x20 ->
          Buffer.add_string buf (Printf.sprintf "\\u%04x" (Char.code c))
      | c -> Buffer.add_char buf c)
    s;
  Buffer.add_char buf '"';
  Buffer.contents buf

let obj fields =
  "{"
  ^ String.concat ","
      (List.map (fun (k, v) -> escape k ^ ":" ^ v) fields)
  ^ "}"

let arr items = "[" ^ String.concat "," items ^ "]"
let str s = escape s
let opt_str = function None -> "null" | Some s -> escape s
let bool b = if b then "true" else "false"

let usage_json u =
  obj
    [
      ("input_tokens", Int64.to_string u.input_tokens);
      ("cached_input_tokens", Int64.to_string u.cached_input_tokens);
      ("cache_write_input_tokens", Int64.to_string u.cache_write_input_tokens);
      ("output_tokens", Int64.to_string u.output_tokens);
      ("reasoning_output_tokens", Int64.to_string u.reasoning_output_tokens);
    ]

let command_status_str = function
  | In_progress -> "in_progress"
  | Completed -> "completed"
  | Failed -> "failed"
  | Declined -> "declined"

let patch_status_str = function
  | Patch_in_progress -> "in_progress"
  | Patch_completed -> "completed"
  | Patch_failed -> "failed"

let patch_kind_str = function Add -> "add" | Delete -> "delete" | Update -> "update"

let mcp_status_str = function
  | Mcp_in_progress -> "in_progress"
  | Mcp_completed -> "completed"
  | Mcp_failed -> "failed"

let collab_status_str = function
  | Collab_in_progress -> "in_progress"
  | Collab_completed -> "completed"
  | Collab_failed -> "failed"
  | Collab_interrupted -> "interrupted"

let activity_kind_str = function
  | Interacted -> "interacted"
  | Interrupted -> "interrupted"
  | Activity_completed -> "completed"

let collab_tool_str = function
  | Spawn_agent -> "spawn_agent"
  | Send_input -> "send_input"
  | Wait -> "wait"
  | Close_agent -> "close_agent"
  | Send_message -> "send_message"
  | Followup_task -> "followup_task"
  | Interrupt_agent -> "interrupt_agent"
  | List_agents -> "list_agents"

let agent_status_str = function
  | Pending_init -> "pending_init"
  | Running -> "running"
  | Agent_interrupted -> "interrupted"
  | Agent_completed -> "completed"
  | Errored -> "errored"
  | Shutdown -> "shutdown"
  | Not_found -> "not_found"

let item_json item =
  let fields =
    match item.details with
    | Agent_message { text; phase } ->
        [ ("type", str "agent_message"); ("text", str text) ]
        @ (match phase with
          | Some p -> [ ("phase", str p) ]
          | None -> [])
    | Reasoning { text } -> [ ("type", str "reasoning"); ("text", str text) ]
    | Command_execution { command; aggregated_output; exit_code; status } ->
        [
          ("type", str "command_execution");
          ("command", str command);
          ("aggregated_output", str aggregated_output);
          ( "exit_code",
            match exit_code with None -> "null" | Some n -> string_of_int n );
          ("status", str (command_status_str status));
        ]
    | File_change { changes; status } ->
        [
          ("type", str "file_change");
          ( "changes",
            arr
              (List.map
                 (fun c ->
                   obj
                     ([ ("path", str c.path) ]
                     @ (match c.path_uri with
                       | Some u -> [ ("path_uri", str u) ]
                       | None -> [])
                     @ (match c.move_path_uri with
                       | Some u -> [ ("move_path_uri", str u) ]
                       | None -> [])
                     @ [ ("kind", str (patch_kind_str c.kind)) ]))
                 changes) );
          ("status", str (patch_status_str status));
        ]
    | Mcp_tool_call
        { server; tool; arguments_json; progress; result_json; error_message; status } ->
        [ ("type", str "mcp_tool_call"); ("server", str server); ("tool", str tool);
          ("arguments", arguments_json) ]
        @ (match progress with
          | Some p -> [ ("progress", str p) ]
          | None -> [])
        @ [
            ("result", Option.value result_json ~default:"null");
            ( "error",
              match error_message with
              | None -> "null"
              | Some m -> obj [ ("message", str m) ] );
            ("status", str (mcp_status_str status));
          ]
    | Tool_call { tool } -> [ ("type", str "tool_call"); ("tool", str tool) ]
    | Function_call_output { name } ->
        [ ("type", str "function_call_output"); ("name", str name) ]
    | Hook_prompt -> [ ("type", str "hook_prompt") ]
    | Sub_agent_activity { kind } ->
        [
          ("type", str "sub_agent_activity");
          ("kind", str (activity_kind_str kind));
        ]
    | Collab_tool_call
        { tool; sender_thread_id; receiver_thread_ids; prompt; agents_states; status } ->
        [
          ("type", str "collab_tool_call");
          ("tool", str (collab_tool_str tool));
          ("sender_thread_id", str sender_thread_id);
          ("receiver_thread_ids", arr (List.map str receiver_thread_ids));
          ("prompt", opt_str prompt);
          ( "agents_states",
            obj
              (List.map
                 (fun (id, st) ->
                   ( id,
                     obj
                       [
                         ("status", str (agent_status_str st.status));
                         ("message", opt_str st.message);
                       ] ))
                 agents_states) );
          ("status", str (collab_status_str status));
        ]
    | Web_search { call_id; query; action_json; results_json } ->
        [
          ("type", str "web_search");
          ("call_id", str call_id);
          ("query", str query);
          ("action", action_json);
        ]
        @ (match results_json with
          | Some r -> [ ("results", r) ]
          | None -> [])
    | Todo_list { items } ->
        [
          ("type", str "todo_list");
          ( "items",
            arr
              (List.map
                 (fun i ->
                   obj [ ("text", str i.text); ("completed", bool i.completed) ])
                 items) );
        ]
    | Error_item { message; severity } ->
        [ ("type", str "error"); ("message", str message) ]
        @ (match severity with
          | Some Warning -> [ ("severity", str "warning") ]
          | None -> [])
  in
  obj (("id", str item.id) :: fields)

let event_to_json = function
  | Thread_started { thread_id } ->
      obj [ ("type", str "thread.started"); ("thread_id", str thread_id) ]
  | Turn_started -> obj [ ("type", str "turn.started") ]
  | Turn_completed { usage } ->
      obj [ ("type", str "turn.completed"); ("usage", usage_json usage) ]
  | Turn_failed { error } ->
      obj
        [
          ("type", str "turn.failed");
          ("error", obj [ ("message", str error.message) ]);
        ]
  | Item_started { item } ->
      obj [ ("type", str "item.started"); ("item", item_json item) ]
  | Item_updated { item } ->
      obj [ ("type", str "item.updated"); ("item", item_json item) ]
  | Item_completed { item } ->
      obj [ ("type", str "item.completed"); ("item", item_json item) ]
  | Error { message } ->
      obj [ ("type", str "error"); ("message", str message) ]

(* JSONL: one event per line, as printed by `codex exec --json`
   (event_processor_with_jsonl_output.rs). *)
let event_to_jsonl_line ev = event_to_json ev ^ "\n"
