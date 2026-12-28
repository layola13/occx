(* Exec JSONL event types (OCCX-015), transcribed from
   codex-rs/exec/src/exec_events.rs (ThreadEvent / ThreadItemDetails,
   serde tag = "type", snake_case item types).  8 event variants,
   13 item variants.  Serialization is hand-rolled JSON (stdlib only);
   field order follows the Rust struct declaration order, matching
   serde_json output for these types.

   WebSearchItem.action is the typed WebSearchAction of
   codex-rs/protocol/src/models.rs (serde tag = "type", snake_case,
   #[serde(other)] Other); McpToolCallItem arguments/result carry
   serde_json::Value payloads (exec_events.rs McpToolCallItemResult:
   content / _meta / structured_content), represented by the
   json_value type below with a lossless parser/serializer (numbers
   keep their source spelling, object order preserved).  AgentMessage
   phase is the wire string of MessagePhase.

   Reuse note (ococ): ococ lib/json.ml is an opencode-shaped JSON
   helper; the wire shapes here are codex's, so the small Value type
   is transcribed fresh (serde_json::Value semantics). *)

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

(* serde_json::Value (JsonValue in exec_events.rs). *)
type json_value =
  | Json_null
  | Json_bool of bool
  | Json_number of string (* source spelling, serde Number *)
  | Json_string of string
  | Json_array of json_value list
  | Json_object of (string * json_value) list

(* codex_protocol::models::WebSearchAction (protocol/src/models.rs). *)
type web_search_action =
  | Search of { query : string option; queries : string list option }
  | Open_page of { url : string option }
  | Find_in_page of { url : string option; pattern : string option }
  | Other_action (* #[serde(other)] *)

(* exec_events.rs McpToolCallItemResult: _meta skipped when absent,
   structured_content always serialized (null when absent). *)
type mcp_tool_call_item_result = {
  content : json_value list;
  meta : json_value option;
  structured_content : json_value option;
}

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
      arguments : json_value; (* #[serde(default)] upstream *)
      progress : string option;
      result : mcp_tool_call_item_result option;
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
      action : web_search_action;
      results : json_value list option;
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

let rec json_value_json = function
  | Json_null -> "null"
  | Json_bool b -> bool b
  | Json_number n -> n
  | Json_string s -> str s
  | Json_array xs -> arr (List.map json_value_json xs)
  | Json_object fields ->
      obj (List.map (fun (k, v) -> (k, json_value_json v)) fields)

let web_search_action_json = function
  | Search { query; queries } ->
      obj
        ([ ("type", str "search") ]
        @ (match query with Some q -> [ ("query", str q) ] | None -> [])
        @
        match queries with
        | Some qs -> [ ("queries", arr (List.map str qs)) ]
        | None -> [])
  | Open_page { url } ->
      obj
        ([ ("type", str "open_page") ]
        @ match url with Some u -> [ ("url", str u) ] | None -> [])
  | Find_in_page { url; pattern } ->
      obj
        ([ ("type", str "find_in_page") ]
        @ (match url with Some u -> [ ("url", str u) ] | None -> [])
        @ match pattern with Some p -> [ ("pattern", str p) ] | None -> [])
  | Other_action -> obj [ ("type", str "other") ]

let mcp_result_json r =
  obj
    ([ ("content", arr (List.map json_value_json r.content)) ]
    @ (match r.meta with
      | Some m -> [ ("_meta", json_value_json m) ]
      | None -> [])
    @ [
        ( "structured_content",
          match r.structured_content with
          | Some v -> json_value_json v
          | None -> "null" );
      ])

(* Lossless JSON parser for integrator-supplied payloads.
   Error wording/positions follow serde_json::from_str:
   "<message> at line <line> column <column>". *)
let json_value_of_string input =
  let n = String.length input in
  let pos = ref 0 in
  let line_col index =
    let line = ref 1 and line_start = ref 0 in
    for i = 0 to min index n - 1 do
      if input.[i] = '\n' then (
        incr line;
        line_start := i + 1)
    done;
    (!line, index - !line_start)
  in
  let fail msg =
    (* offending byte is at !pos (or EOF) *)
    let index = !pos in
    let line, col = line_col index in
    let column = if index >= n then col else col + 1 in
    raise
      (Failure (Printf.sprintf "%s at line %d column %d" msg line column))
  in
  let peek () = if !pos < n then Some input.[!pos] else None in
  let skip_ws () =
    while
      !pos < n
      &&
      match input.[!pos] with ' ' | '\t' | '\n' | '\r' -> true | _ -> false
    do
      incr pos
    done
  in
  let expect_lit lit =
    let m = String.length lit in
    let rec go i =
      if i = m then pos := !pos + m
      else if !pos + i >= n then (
        pos := n;
        fail "EOF while parsing a value")
      else if input.[!pos + i] <> lit.[i] then (
        pos := !pos + i;
        fail "expected value")
      else go (i + 1)
    in
    go 0
  in
  let utf8 buf cp =
    if cp < 0x80 then Buffer.add_char buf (Char.chr cp)
    else if cp < 0x800 then (
      Buffer.add_char buf (Char.chr (0xC0 lor (cp lsr 6)));
      Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3F))))
    else if cp < 0x10000 then (
      Buffer.add_char buf (Char.chr (0xE0 lor (cp lsr 12)));
      Buffer.add_char buf (Char.chr (0x80 lor ((cp lsr 6) land 0x3F)));
      Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3F))))
    else (
      Buffer.add_char buf (Char.chr (0xF0 lor (cp lsr 18)));
      Buffer.add_char buf (Char.chr (0x80 lor ((cp lsr 12) land 0x3F)));
      Buffer.add_char buf (Char.chr (0x80 lor ((cp lsr 6) land 0x3F)));
      Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3F))))
  in
  let parse_string () =
    (* caller verified the opening quote *)
    incr pos;
    let buf = Buffer.create 16 in
    let hex4 () =
      if !pos + 4 > n then (
        pos := n;
        fail "EOF while parsing a string");
      let v = int_of_string_opt ("0x" ^ String.sub input !pos 4) in
      pos := !pos + 4;
      match v with
      | Some v -> v
      | None -> fail "invalid escape"
    in
    let rec go () =
      match peek () with
      | None -> fail "EOF while parsing a string"
      | Some '"' ->
          incr pos;
          Buffer.contents buf
      | Some '\\' -> (
          incr pos;
          match peek () with
          | Some ('"' | '\\' | '/' as c) ->
              Buffer.add_char buf c;
              incr pos;
              go ()
          | Some 'b' ->
              Buffer.add_char buf '\b';
              incr pos;
              go ()
          | Some 'f' ->
              Buffer.add_char buf '\012';
              incr pos;
              go ()
          | Some 'n' ->
              Buffer.add_char buf '\n';
              incr pos;
              go ()
          | Some 'r' ->
              Buffer.add_char buf '\r';
              incr pos;
              go ()
          | Some 't' ->
              Buffer.add_char buf '\t';
              incr pos;
              go ()
          | Some 'u' ->
              incr pos;
              let cp = hex4 () in
              let cp =
                if cp >= 0xD800 && cp <= 0xDBFF then (
                  if !pos + 2 <= n && String.sub input !pos 2 = "\\u" then (
                    pos := !pos + 2;
                    let lo = hex4 () in
                    if lo >= 0xDC00 && lo <= 0xDFFF then
                      0x10000 + ((cp - 0xD800) lsl 10) + (lo - 0xDC00)
                    else fail "lone leading surrogate in hex escape")
                  else fail "lone leading surrogate in hex escape")
                else if cp >= 0xDC00 && cp <= 0xDFFF then
                  fail "lone leading surrogate in hex escape"
                else cp
              in
              utf8 buf cp;
              go ()
          | Some _ -> fail "invalid escape"
          | None -> fail "EOF while parsing a string")
      | Some c when Char.code c < 0x20 ->
          fail
            "control character (\\u0000-\\u001F) found while parsing a \
             string"
      | Some c ->
          Buffer.add_char buf c;
          incr pos;
          go ()
    in
    go ()
  in
  let parse_number () =
    let start = !pos in
    let digit () =
      match peek () with Some c -> c >= '0' && c <= '9' | None -> false
    in
    if peek () = Some '-' then incr pos;
    if not (digit ()) then fail "invalid number";
    (* serde_json rejects leading zeros *)
    if input.[!pos] = '0' then incr pos
    else
      while digit () do
        incr pos
      done;
    if peek () = Some '.' then (
      incr pos;
      if not (digit ()) then fail "invalid number";
      while digit () do
        incr pos
      done);
    (match peek () with
    | Some ('e' | 'E') ->
        incr pos;
        (match peek () with Some ('+' | '-') -> incr pos | _ -> ());
        if not (digit ()) then fail "invalid number";
        while digit () do
          incr pos
        done
    | _ -> ());
    Json_number (String.sub input start (!pos - start))
  in
  let rec parse_value () =
    skip_ws ();
    match peek () with
    | None -> fail "EOF while parsing a value"
    | Some '{' ->
        incr pos;
        skip_ws ();
        if peek () = Some '}' then (
          incr pos;
          Json_object [])
        else
          let rec fields acc =
            skip_ws ();
            (match peek () with
            | None -> fail "EOF while parsing an object"
            | Some '"' -> ()
            | Some _ -> fail "key must be a string");
            let key = parse_string () in
            skip_ws ();
            (match peek () with
            | None -> fail "EOF while parsing an object"
            | Some ':' -> incr pos
            | Some _ -> fail "expected `:`");
            let value =
              skip_ws ();
              match peek () with
              | None -> fail "EOF while parsing an object"
              | Some _ -> parse_value ()
            in
            skip_ws ();
            match peek () with
            | Some ',' ->
                incr pos;
                fields ((key, value) :: acc)
            | Some '}' ->
                incr pos;
                Json_object (List.rev ((key, value) :: acc))
            | None -> fail "EOF while parsing an object"
            | Some _ -> fail "expected `,` or `}`"
          in
          fields []
    | Some '[' ->
        incr pos;
        skip_ws ();
        if peek () = Some ']' then (
          incr pos;
          Json_array [])
        else
          let rec items acc =
            skip_ws ();
            (match peek () with
            | None -> fail "EOF while parsing a list"
            | Some _ -> ());
            let value = parse_value () in
            skip_ws ();
            match peek () with
            | Some ',' ->
                incr pos;
                items (value :: acc)
            | Some ']' ->
                incr pos;
                Json_array (List.rev (value :: acc))
            | None -> fail "EOF while parsing a list"
            | Some _ -> fail "expected `,` or `]`"
          in
          items []
    | Some '"' -> Json_string (parse_string ())
    | Some 't' ->
        expect_lit "true";
        Json_bool true
    | Some 'f' ->
        expect_lit "false";
        Json_bool false
    | Some 'n' ->
        expect_lit "null";
        Json_null
    | Some ('-' | '0' .. '9') -> parse_number ()
    | Some _ -> fail "expected value"
  in
  try
    let value = parse_value () in
    skip_ws ();
    if !pos <> n then fail "trailing characters" else Ok value
  with Failure msg -> Error msg

(* WebSearchAction from its wire object; unknown type -> Other_action
   (#[serde(other)] drops the payload upstream too). *)
let web_search_action_of_json = function
  | Json_object fields -> (
      let get_string name =
        match List.assoc_opt name fields with
        | Some (Json_string s) -> Some s
        | _ -> None
      in
      match get_string "type" with
      | Some "search" ->
          Search
            {
              query = get_string "query";
              queries =
                (match List.assoc_opt "queries" fields with
                | Some (Json_array xs) ->
                    Some
                      (List.filter_map
                         (function Json_string s -> Some s | _ -> None)
                         xs)
                | _ -> None);
            }
      | Some "open_page" -> Open_page { url = get_string "url" }
      | Some "find_in_page" ->
          Find_in_page
            { url = get_string "url"; pattern = get_string "pattern" }
      | _ -> Other_action)
  | _ -> Other_action

let mcp_result_of_json = function
  | Json_object fields ->
      Ok
        {
          content =
            (match List.assoc_opt "content" fields with
            | Some (Json_array xs) -> xs
            | _ -> []);
          meta = List.assoc_opt "_meta" fields;
          structured_content =
            (match List.assoc_opt "structured_content" fields with
            | Some Json_null | None -> None
            | Some v -> Some v);
        }
  | _ -> Error "McpToolCallItemResult must be a JSON object"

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
        { server; tool; arguments; progress; result; error_message; status } ->
        [ ("type", str "mcp_tool_call"); ("server", str server); ("tool", str tool);
          ("arguments", json_value_json arguments) ]
        @ (match progress with
          | Some p -> [ ("progress", str p) ]
          | None -> [])
        @ [
            ( "result",
              match result with
              | Some r -> mcp_result_json r
              | None -> "null" );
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
    | Web_search { call_id; query; action; results } ->
        [
          ("type", str "web_search");
          ("call_id", str call_id);
          ("query", str query);
          ("action", web_search_action_json action);
        ]
        @ (match results with
          | Some rs -> [ ("results", arr (List.map json_value_json rs)) ]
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
