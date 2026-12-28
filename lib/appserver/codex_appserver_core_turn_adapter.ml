(* Core turn adapter: the real wiring between app-server
   thread/turn handling and the core turn runner
   (occx/lib/codex_turn.ml run_turn, provider + tool rounds).

   Why an adapter instead of a direct call: codex_appserver is a
   leaf library (unix only) and occx_lib links it, so appserver
   cannot depend on codex_turn without a cycle.  The integrator
   (bin/main, root-owned) supplies a [runner] with the exact
   codex_turn shape and installs [core_hook_of_runner runner] as
   entry_options.core_hook, replacing mock_core_hook:

     let runner ~thread_id ~turn_id:_ ~cwd:_ ~sandbox_policy:_
         ~approval_policy:_ ~input ~on_text_delta =
       match Codex_turn.run_turn ~target ~thread_id ~input
               ~tools ~run_tool ~on_text_delta
               ~on_tool_call:(fun _ -> ()) with
       | Ok r -> Ok { text = r.text; output_items = r.output_items;
                      usage = Option.map usage_of_sse r.usage;
                      response_id = r.response_id }
       | Error msg -> Error msg
     core_hook = Some (Adapter.core_hook_of_runner runner)

   Upstream correspondence: turn_processor submission ->
   core Op::UserInput -> bespoke_event_handling fan-out
   (item started/delta/completed, token usage, turn terminal).
   This module owns the synchronous projection of that fan-out:
   UserInput -> Responses input items, streamed text deltas
   collected in arrival order, Responses output items ->
   ThreadItems (message/reasoning/function_call), usage ->
   thread/tokenUsage/updated trailing notification.  Tool
   execution itself stays inside the runner (codex_turn
   run_tool / codex_tools_runtime), exactly as upstream core
   executes tools below the app-server surface.

   Reuse note: ococ lib/ai_core.ml carries opencode provider
   semantics (lion criterion: rewrite surface); only the
   delta-collecting hook shape is shared. *)

module J = Codex_json
module Store = Codex_thread_store

(* Token usage breakdown (v2/thread.rs TokenUsageBreakdown);
   mirrors provider SSE token_usage plus cache-write count. *)
type usage = {
  total_tokens : int;
  input_tokens : int;
  cached_input_tokens : int;
  cache_write_input_tokens : int;
  output_tokens : int;
  reasoning_output_tokens : int;
  model_context_window : int option;
}

let usage_breakdown_json usage =
  J.Object
    [
      ("totalTokens", J.int usage.total_tokens);
      ("inputTokens", J.int usage.input_tokens);
      ("cachedInputTokens", J.int usage.cached_input_tokens);
      ("cacheWriteInputTokens", J.int usage.cache_write_input_tokens);
      ("outputTokens", J.int usage.output_tokens);
      ("reasoningOutputTokens", J.int usage.reasoning_output_tokens);
    ]

(* ThreadTokenUsageUpdatedNotification params.  [total] is the
   thread-cumulative usage; the synchronous runner reports one
   turn, so total = last until the integrator threads the
   cumulative counters through (core TokenUsageInfo). *)
let token_usage_notification ~thread_id ~turn_id usage =
  ( "thread/tokenUsage/updated",
    J.Object
      [
        ("threadId", J.String thread_id);
        ("turnId", J.String turn_id);
        ( "tokenUsage",
          J.Object
            [
              ("total", usage_breakdown_json usage);
              ("last", usage_breakdown_json usage);
              ( "modelContextWindow",
                match usage.model_context_window with
                | Some n -> J.int n
                (* fallback model metadata usable window:
                   272_000 context, 95% usable = 258_400
                   (openai_models fallback ModelInfo) *)
                | None -> J.int 258400 );
            ] );
      ] )

type runner_result = {
  text : string;
  output_items : J.t list; (* Responses output items, in order *)
  usage : usage option;
  response_id : string option;
}

(* The codex_turn.run_turn shape, minus target/tools/run_tool
   which the integrator closes over.  [input] is the Responses
   input item array built by [responses_input_of_user_input].
   [turn_id]/[cwd]/[sandbox_policy]/[approval_policy] are the
   thread's resolved settings (thread/start sandbox +
   approvalPolicy, turn/start overrides, thread/settings/update
   all land on the thread record): the integrator must run the
   turn under them, not under the process-global config, and
   approval requests carry the real turn id. *)
type runner =
  thread_id:string ->
  turn_id:string ->
  cwd:string ->
  sandbox_policy:J.t ->
  approval_policy:J.t ->
  input:J.t list ->
  on_text_delta:(string -> unit) ->
  (runner_result, string) result

(* ---------- UserInput -> Responses input ---------- *)

(* v2/turn.rs UserInput variants onto Responses input items
   (core build_user_input): text/image/localImage ride in one
   user message; skill/mention become text references the core
   expands (name/path preserved verbatim here). *)
let responses_input_of_user_input (input : J.t) : J.t list =
  let content_of_item item =
    match J.string_field "type" item with
    | Some "text" ->
        Some
          (J.Object
             [
               ("type", J.String "input_text");
               ( "text",
                 J.String
                   (Option.value (J.string_field "text" item)
                      ~default:"") );
             ])
    | Some "image" -> (
        match J.string_field "url" item with
        | Some url ->
            Some
              (J.Object
                 [
                   ("type", J.String "input_image");
                   ("image_url", J.String url);
                 ])
        | None -> None)
    | Some "localImage" -> (
        match J.string_field "path" item with
        | Some path ->
            Some
              (J.Object
                 [
                   ("type", J.String "input_image");
                   ("image_url", J.String ("file://" ^ path));
                 ])
        | None -> None)
    | Some ("skill" | "mention") ->
        let name =
          Option.value (J.string_field "name" item) ~default:""
        in
        let path =
          Option.value (J.string_field "path" item) ~default:""
        in
        Some
          (J.Object
             [
               ("type", J.String "input_text");
               ("text", J.String (Printf.sprintf "$%s (%s)" name path));
             ])
    | _ -> None
  in
  match input with
  | J.Array items ->
      let content = List.filter_map content_of_item items in
      if content = [] then []
      else
        [
          J.Object
            [
              ("type", J.String "message");
              ("role", J.String "user");
              ("content", J.Array content);
            ];
        ]
  | _ -> []

(* ---------- Responses output items -> ThreadItems ---------- *)

let agent_message_item ~id ~text ~phase =
  J.Object
    [
      ("type", J.String "agentMessage");
      ("moderation", J.Null);
      ("id", J.String id);
      ("text", J.String text);
      ("phase", J.opt_string phase);
      ("memoryCitation", J.Null);
      ("delivery", J.Null);
      ("questions", J.Null);
      ("fileEnvironment", J.Null);
    ]

let message_text item =
  match J.find "content" item with
  | Some (J.Array parts) ->
      parts
      |> List.filter_map (fun part ->
             match J.string_field "type" part with
             | Some ("output_text" | "text") ->
                 J.string_field "text" part
             | _ -> None)
      |> String.concat ""
  | _ -> ""

(* One Responses output item onto its ThreadItem, or None for
   items app-server does not surface (function_call_output is
   folded into the call item by the runner's tool round;
   unknown kinds stay in rollout history only). *)
let thread_item_of_output_item item : J.t option =
  match J.string_field "type" item with
  | Some "message" ->
      let id =
        Option.value (J.string_field "id" item)
          ~default:(Store.uuid_v7 ())
      in
      Some
        (agent_message_item ~id ~text:(message_text item)
           ~phase:(J.string_field "phase" item))
  | Some "reasoning" ->
      let id =
        Option.value (J.string_field "id" item)
          ~default:(Store.uuid_v7 ())
      in
      let texts key =
        match J.find key item with
        | Some (J.Array parts) ->
            J.Array
              (List.filter_map
                 (fun part ->
                   match J.string_field "text" part with
                   | Some text -> Some (J.String text)
                   | None -> None)
                 parts)
        | _ -> J.Array []
      in
      Some
        (J.Object
           [
             ("type", J.String "reasoning");
             ("id", J.String id);
             ("summary", texts "summary");
             ("content", texts "content");
           ])
  | Some ("function_call" | "custom_tool_call") ->
      let id =
        Option.value
          (match J.string_field "call_id" item with
          | Some _ as call_id -> call_id
          | None -> J.string_field "id" item)
          ~default:(Store.uuid_v7 ())
      in
      let arguments =
        match J.string_field "arguments" item with
        | Some raw -> (
            match J.parse raw with Ok json -> json | Error _ -> J.String raw)
        | None -> (
            match J.find "input" item with
            | Some input -> input
            | None -> J.Object [])
      in
      Some
        (J.Object
           [
             ("type", J.String "dynamicToolCall");
             ("id", J.String id);
             ("namespace", J.opt_string (J.string_field "namespace" item));
             ( "tool",
               J.String
                 (Option.value (J.string_field "name" item) ~default:"")
             );
             ("arguments", arguments);
             ("status", J.String "completed");
             ("contentItems", J.Null);
             ("success", J.Bool true);
             ("durationMs", J.Null);
           ])
  | _ -> None

(* Split runner output into (items before the final agent
   message, final agent item option).  The last message item is
   the turn's final agent message (bespoke last_agent_message);
   earlier message/reasoning/tool items surface as item events
   in order. *)
let split_output_items output_items =
  let items = List.filter_map thread_item_of_output_item output_items in
  let rec split acc = function
    | [] -> (List.rev acc, None)
    | [ last ] when J.string_field "type" last = Some "agentMessage" ->
        (List.rev acc, Some last)
    | item :: rest -> split (item :: acc) rest
  in
  split [] items

(* ---------- the hook ---------- *)

(* Build the Store.core_hook the integrator installs instead of
   mock_core_hook.  Deltas stream through [on_text_delta] in
   arrival order and are replayed as item/agentMessage/delta
   chunks; usage becomes the trailing tokenUsage notification;
   a runner error fails the turn with the upstream error
   notification shape (codex_server turn/start arm). *)
let core_hook_of_runner (runner : runner) : Store.core_hook =
  {
    Store.run_turn =
      (fun thread turn ->
        let deltas = ref [] in
        let input = responses_input_of_user_input turn.Store.input in
        match
          runner ~thread_id:thread.Store.id ~turn_id:turn.Store.id
            ~cwd:thread.Store.cwd
            ~sandbox_policy:thread.Store.sandbox_policy
            ~approval_policy:thread.Store.approval_policy ~input
            ~on_text_delta:(fun delta -> deltas := delta :: !deltas)
        with
        | Error message -> Store.core_error message
        | Ok result ->
            let items, final_item = split_output_items result.output_items in
            let text =
              if result.text <> "" then result.text
              else
                match final_item with
                | Some item ->
                    Option.value (J.string_field "text" item) ~default:""
                | None -> ""
            in
            (* bespoke fan-out order: thread/tokenUsage/updated
               then account/rateLimits/updated (snapshot from
               response headers; the default snapshot is limitId
               "codex" with every window null) *)
            let trailing_notifications =
              match result.usage with
              | Some usage ->
                  [
                    token_usage_notification ~thread_id:thread.Store.id
                      ~turn_id:turn.Store.id usage;
                    ( "account/rateLimits/updated",
                      J.Object
                        [
                          ( "rateLimits",
                            J.Object
                              [
                                ("limitId", J.String "codex");
                                ("limitName", J.Null);
                                ("normalModelSlug", J.Null);
                                ("primary", J.Null);
                                ("secondary", J.Null);
                                ("credits", J.Null);
                                ("individualLimit", J.Null);
                                ("spendControlReached", J.Null);
                                ("planType", J.Null);
                                ("rateLimitReachedType", J.Null);
                              ] );
                        ] );
                  ]
              | None -> []
            in
            Store.core_text ~items ~deltas:(List.rev !deltas)
              ~trailing_notifications ?final_item text);
  }
