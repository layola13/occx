(* Tool-output context shapes (core/src/tools/context.rs):
   FunctionToolOutput, ApplyPatchToolOutput,
   AbortedToolOutput, ToolSearchOutput and the
   ExecCommandToolOutput response/log/code-mode surfaces,
   plus function_tool_response.  McpToolOutput lives in
   Codex_mcp_dispatch (its CallToolResult conversion);
   ExecCommandToolOutput rendering lives in Codex_exec
   (response_header/response_text/log_output over the
   captured stream) and is composed here.  Content items
   reuse the MCP dispatch item shape, which is the
   FunctionCallOutputContentItem wire shape.

   Upstream ToolPayload is Codex_registry.payload here.
   ococ overlap: none (opencode tool results are a
   different shape); registered only. *)

module Json = Codex_json
module Registry = Codex_registry
module Spec = Codex_tool_spec
module Exec = Codex_exec
module Mcp_dispatch = Codex_mcp_dispatch

type content_item = Mcp_dispatch.content_item

(* FunctionCallOutputBody / FunctionCallOutputPayload
   (protocol models.rs): a lone text item collapses to
   the Text body in function_tool_response; MCP payloads
   keep their own body shape in Codex_mcp_dispatch. *)
type output_body =
  | Text_body of string
  | Items_body of content_item list

type output_payload = { body : output_body; success : bool option }

let payload_content_items payload =
  match payload.body with
  | Text_body _ -> None
  | Items_body items -> Some items

(* FunctionCallOutputBody::to_text *)
let body_to_text = function
  | Text_body text -> Some text
  | Items_body items -> Mcp_dispatch.content_items_to_text items

let payload_to_text payload = body_to_text payload.body

type response_item =
  | Function_call_output of { call_id : string; output : output_payload }
  | Custom_tool_call_output of {
      call_id : string;
      name : string option;
      output : output_payload;
    }
  | Tool_search_output of {
      call_id : string;
      status : string;
      execution : string;
      tools : Json.t list;
    }

(* function_tool_response (context.rs) *)
let function_tool_response ~call_id payload body success =
  let body =
    match body with
    | [ Mcp_dispatch.Input_text text ] -> Text_body text
    | items -> Items_body items
  in
  let output = { body; success } in
  match payload with
  | Registry.Custom_payload _ ->
      Custom_tool_call_output { call_id; name = None; output }
  | Registry.Function_payload _ | Registry.Tool_search_payload _ ->
      Function_call_output { call_id; output }

(* ---- FunctionToolOutput ---- *)

type function_tool_output = {
  body : content_item list;
  success : bool option;
  post_tool_use_response : Json.t option;
}

let function_from_text text success =
  {
    body = [ Mcp_dispatch.Input_text text ];
    success;
    post_tool_use_response = None;
  }

let function_from_content body success =
  { body; success; post_tool_use_response = None }

let function_log_output output =
  match Mcp_dispatch.content_items_to_text output.body with
  | Some text -> text
  | None -> ""

let function_success_for_logging output =
  match output.success with Some success -> success | None -> true

let function_to_response_item output ~call_id payload =
  function_tool_response ~call_id payload output.body output.success

(* ---- ApplyPatchToolOutput ---- *)

type apply_patch_tool_output = { text : string }

let apply_patch_from_text text = { text }
let apply_patch_log_output output = output.text
let apply_patch_success_for_logging _output = true

let apply_patch_to_response_item output ~call_id payload =
  function_tool_response ~call_id payload
    [ Mcp_dispatch.Input_text output.text ]
    (Some true)

let apply_patch_post_tool_use_response output =
  Some (Json.String output.text)

(* code_mode_result: empty object, never the patch text *)
let apply_patch_code_mode_result _output = Json.Object []

(* ---- AbortedToolOutput ---- *)

type aborted_tool_output = { message : string }

let aborted_user secs =
  { message = Printf.sprintf "aborted by user after %.1fs" secs }

let aborted_exec_command secs =
  {
    message =
      Printf.sprintf "Wall time: %.1f seconds\naborted by user" secs;
  }

(* by_user: only the default-namespace exec_command gets
   the wall-time shape *)
let aborted_by_user ~is_default_namespace ~name secs =
  if is_default_namespace && name = "exec_command" then
    aborted_exec_command secs
  else aborted_user secs

let aborted_was_aborted _output = true
let aborted_log_output output = output.message
let aborted_success_for_logging _output = false

let aborted_to_response_item output ~call_id payload =
  match payload with
  | Registry.Tool_search_payload _ ->
      Tool_search_output
        {
          call_id;
          status = "completed";
          execution = "client";
          tools = [];
        }
  | _ ->
      function_tool_response ~call_id payload
        [ Mcp_dispatch.Input_text output.message ]
        None

(* ---- ToolSearchOutput ---- *)

type tool_search_output = { tools : Spec.loadable_tool_spec list }

let tool_search_tools_json output =
  List.map
    (fun tool -> Spec.spec_to_json (Spec.loadable_to_tool_spec tool))
    output.tools

let tool_search_log_output output =
  Json.to_string (Json.Array (tool_search_tools_json output))

let tool_search_success_for_logging _output = true

let tool_search_to_response_item output ~call_id _payload =
  Tool_search_output
    {
      call_id;
      status = "completed";
      execution = "client";
      tools = tool_search_tools_json output;
    }

(* ---- ExecCommandToolOutput (rendering in Codex_exec) ---- *)

let exec_log_output = Exec.log_output
let exec_success_for_logging _output = true

let exec_to_response_item output ~call_id payload =
  function_tool_response ~call_id payload
    [ Mcp_dispatch.Input_text (Exec.response_text output) ]
    (Some true)

let exec_post_tool_use_id (output : Exec.exec_output) ~call_id =
  if output.Exec.event_call_id = "" then call_id
  else output.Exec.event_call_id

let exec_post_tool_use_input (output : Exec.exec_output) =
  match output.Exec.hook_command with
  | Some command -> Some (Json.Object [ ("command", Json.String command) ])
  | None -> None

let exec_post_tool_use_cwd (output : Exec.exec_output) = output.Exec.tool_cwd

(* model_output_policy: the requested token policy wins
   only when its byte budget is smaller *)
let exec_model_output_policy (output : Exec.exec_output) =
  let requested =
    Codex_truncation.Tokens
      (Exec.resolve_max_tokens output.Exec.max_output_tokens)
  in
  if
    Codex_truncation.byte_budget requested
    < Codex_truncation.byte_budget output.Exec.truncation_policy
  then requested
  else output.Exec.truncation_policy

let exec_post_tool_use_response (output : Exec.exec_output) =
  if output.Exec.process_id <> None || output.Exec.hook_command = None
  then None
  else
    Some
      (Json.String
         (Exec.truncated_output_with_policy output
            (exec_model_output_policy output)))

(* UnifiedExecCodeModeResult: empty chunk id and absent
   fields are skipped, never serialized as null *)
let exec_code_mode_result (output : Exec.exec_output) =
  let fields =
    (if output.Exec.chunk_id = "" then []
     else [ ("chunk_id", Json.String output.Exec.chunk_id) ])
    @ [
        ("wall_time_seconds", Json.Float output.Exec.wall_time_seconds);
      ]
    @ (match output.Exec.exit_code with
       | Some code -> [ ("exit_code", Json.Int code) ]
       | None -> [])
    @ (match output.Exec.process_id with
       | Some id -> [ ("session_id", Json.Int id) ]
       | None -> [])
    @ (match output.Exec.original_token_count with
       | Some count -> [ ("original_token_count", Json.Int count) ]
       | None -> [])
    @ [
        ( "output",
          Json.String
            (match output.Exec.max_output_tokens with
             | Some max_tokens -> Exec.truncated_output output max_tokens
             | None -> output.Exec.raw_output) );
      ]
  in
  Json.Object fields
