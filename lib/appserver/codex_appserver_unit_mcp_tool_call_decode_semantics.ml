(* Unit-test transcription round (appserver line): the
   mcpServer/tool/call parameter semantics,
   transcribed semantic-1:1 from the upstream types and
   processor bodies (not line-by-line test copies):
   - app-server-protocol/src/protocol/v2/mcp.rs
     McpServerToolCallParams { threadId: String, server:
     String, environmentId: Option<String>, tool: String,
     arguments: Option<JsonValue> (serde default),
     _meta: Option<JsonValue> (serde default) } and
     app-server/src/request_processors/mcp_processor.rs
     call_mcp_server_tool -> load_thread: ThreadId::from_string
     parses before the store lookup ("invalid thread id: {err}"),
     unknown well-formed id is "thread not found: {id}", and
     environmentId is the exact registration scope (omission
     preserves legacy name-only selection).
   Fail-open found by transcription: codex_mcp.ml
   mcp_server_tool_call_params_of_json read a wrong-typed
   threadId/server/tool as "missing field", silently dropped a
   wrong-typed environmentId (widening an exact-scope call to
   legacy name-only server selection), collapsed non-object
   params to {}, and the arm looked the raw threadId up
   without the ThreadId parse.
   Decisions transcribed here, wired fail-closed in
   codex_processors.ml before any thread load, server lookup
   or tool call; negative probes resident in
   codex_selftest.ml.  Live MCP tool execution, approval
   elicitation stays behind these
   decisions (blocked-live, not fake-converted); the 14
   blocked census arms (13 windows / 1 macOS native) are
   unchanged.  ococ overlap: none (no app-server MCP tool-call
   surface); registered only. *)

module J = Codex_json

let blocked_count = 14
let blocked_windows_count = 13
let blocked_macos_count = 1
let blocked_converted_this_round = 0

let transcribed_modules =
  [
    ("app-server-protocol/src/protocol/v2/mcp.rs", 0);
    ("app-server/src/request_processors/mcp_processor.rs", 0);
  ]

let type_error name expected =
  Printf.sprintf "invalid type for `%s`: expected %s" name expected

let missing name = Printf.sprintf "missing field `%s`" name

let ( let* ) = Result.bind

(* Required String field: absent is the serde missing-field
   error, a wrong-typed value is a type error, never read as
   absent. *)
let required_string params name =
  match J.find name params with
  | None -> Error (missing name)
  | Some (J.String value) -> Ok value
  | Some _ -> Error (type_error name "a string")

(* Option<String> field: absent/null is None; a wrong-typed
   value rejects instead of being dropped (for environmentId
   dropping would widen the exact registration scope to
   legacy name-only selection). *)
let optional_string params name =
  match J.find name params with
  | None | Some J.Null -> Ok None
  | Some (J.String value) -> Ok (Some value)
  | Some _ -> Error (type_error name "a string")

(* Option<JsonValue> with serde default (arguments, _meta):
   absent and null both decode to None upstream; any other
   JSON value passes through verbatim. *)
let optional_json params name =
  match J.find name params with
  | None | Some J.Null -> None
  | Some value -> Some value

type tool_call = {
  thread_id : string;
  server : string;
  environment_id : string option;
  tool : string;
  arguments : J.t option;
  meta : J.t option;
}

(* McpServerToolCallParams decode over the raw params value:
   a non-object params value is the serde struct error, not
   an empty map.  Field order mirrors the struct declaration
   (threadId, server, environmentId, tool). *)
let tool_call_of_raw = function
  | Some (J.Object _ as params) ->
      let* thread_id = required_string params "threadId" in
      let* server = required_string params "server" in
      let* environment_id = optional_string params "environmentId" in
      let* tool = required_string params "tool" in
      Ok
        {
          thread_id;
          server;
          environment_id;
          tool;
          arguments = optional_json params "arguments";
          meta = optional_json params "_meta";
        }
  | Some _ -> Error (type_error "params" "an object")
  | None -> Error (missing "threadId")

