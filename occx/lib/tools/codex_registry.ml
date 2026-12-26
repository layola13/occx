(* Tool registry and dispatch semantics, transcribed 1:1.
   Upstream: codex-rs/core/src/tools/registry.rs (ToolRegistry,
   RegisteredTool, register_trusted/prepend_trusted/
   register_external, dispatch_any_with_state, pre/post tool
   use application, hook-input rewrite selector preservation),
   codex-rs/tools/src/tool_payload.rs (ToolPayload),
   codex-rs/tools/src/tool_executor.rs (ToolExecutor,
   ToolExposure), ext/extension-api/src/tool_policy.rs
   (ToolPolicy), core/src/tools/handlers/tool_search.rs
   (handler + ToolSearchHandlerCache).
   Session-owned pieces (active-turn accounting, telemetry,
   hook processes, guardian review, lifecycle observers) are
   injection points in [dispatch_hooks]; the ordering and
   outcome mapping around them is the transcribed logic.
   ococ reuse: checked lib/tool_namespace.ml / permission.ml —
   opencode routing/approval semantics, not codex dispatch;
   re-transcribed per the reuse criterion. *)

module Spec = Codex_tool_spec
module Json = Codex_json

type tool_payload =
  | Function_payload of { arguments : string }
  | Custom_payload of { input : string }
  | Tool_search_payload of { arguments : string }

(* ToolPayload::log_payload *)
let payload_log_payload = function
  | Function_payload { arguments } -> arguments
  | Custom_payload { input } -> input
  | Tool_search_payload { arguments } -> (
      match Codex_tool_search.parse_tool_search_args arguments with
      | Ok args -> args.Codex_tool_search.query
      | Error _ -> arguments)

(* FunctionCallOutputPayload: Text body, or ContentItems
   body (MCP results without structured content).  [text]
   is the log/text rendering; [content_items], when
   present, is the model-visible output array and the
   root must emit it instead of the string. *)
type tool_output = {
  text : string;
  success : bool option;
  content_items : Json.t list option;
}

let tool_output_of_text text success =
  { text; success; content_items = None }

(* FunctionToolOutput::success_for_logging: success.unwrap_or(true) *)
let success_for_logging output = match output.success with Some b -> b | None -> true

type handler = {
  tool_name : Spec.tool_name;
  spec : Spec.tool_spec;
  supports_parallel_tool_calls : bool;
  handle : tool_payload -> (tool_output, string) result;
}

(* ToolExposure (tools/src/tool_executor.rs) *)
type tool_exposure =
  | Direct
  | Deferred
  | Deferred_model_only
  | Direct_model_only
  | Code_mode_only
  | Hidden

let exposure_is_direct = function
  | Direct | Direct_model_only -> true
  | Deferred | Deferred_model_only | Code_mode_only | Hidden -> false

let exposure_is_deferred = function
  | Deferred | Deferred_model_only -> true
  | Direct | Direct_model_only | Code_mode_only | Hidden -> false

let exposure_is_model_visible = exposure_is_direct

let exposure_is_available_in_code_mode = function
  | Direct | Deferred | Code_mode_only -> true
  | Direct_model_only | Deferred_model_only | Hidden -> false

(* FunctionCallError (tools/src/function_call_error.rs) *)
type function_call_error =
  | Respond_to_model of string
  | Failed_before_execution of string
  | Blocked of string
  | Fatal of string

let function_call_error_to_string = function
  | Respond_to_model message
  | Failed_before_execution message
  | Blocked message ->
      message
  | Fatal message -> "Fatal error: " ^ message

(* Handler [handle] returns bare strings (the first-pass
   surface); a leading "Fatal error: " round-trips to Fatal so
   dispatch outcome mapping stays exact. *)
let function_call_error_of_string message =
  let prefix = "Fatal error: " in
  let n = String.length prefix in
  if String.length message >= n && String.sub message 0 n = prefix then
    Fatal (String.sub message n (String.length message - n))
  else Respond_to_model message

(* NativeReview (registry.rs) *)
type native_review = Review_disabled | Review_required

(* ToolPolicy (ext/extension-api/src/tool_policy.rs) *)
type tool_policy = {
  allowed_tools : Spec.tool_name list option;
  dynamic_tools_only : bool;
  require_managed_sandbox : bool;
  require_unified_exec : bool;
  expose_additional_permissions : bool;
}

let default_tool_policy =
  {
    allowed_tools = None;
    dynamic_tools_only = false;
    require_managed_sandbox = false;
    require_unified_exec = false;
    expose_additional_permissions = true;
  }

let tool_policy_allows policy (tool : Spec.tool_name) =
  match policy.allowed_tools with
  | None -> true
  | Some allowed ->
      List.exists
        (fun (allowed : Spec.tool_name) ->
          allowed.Spec.name = tool.Spec.name
          && (allowed.Spec.namespace = tool.Spec.namespace
             || (Spec.is_default_namespace allowed
                && Spec.is_default_namespace tool)))
        allowed

(* intersect: combine restrictions without granting access
   denied by either policy *)
let tool_policy_intersect a b =
  let allowed_tools =
    match a.allowed_tools with
    | Some tools -> Some (List.filter (tool_policy_allows b) tools)
    | None -> b.allowed_tools
  in
  {
    allowed_tools;
    dynamic_tools_only = a.dynamic_tools_only || b.dynamic_tools_only;
    require_managed_sandbox =
      a.require_managed_sandbox || b.require_managed_sandbox;
    require_unified_exec = a.require_unified_exec || b.require_unified_exec;
    expose_additional_permissions =
      a.expose_additional_permissions && b.expose_additional_permissions;
  }

(* RESERVED_EXTERNAL_TOOL_NAMES *)
let reserved_external_tool_names = [ "exec_command"; "shell_command" ]

type tool_call_source = Direct_source | Direct_plaintext_message | Code_mode_source

type invocation = {
  call_id : string;
  tool_name : Spec.tool_name;
  payload : tool_payload;
  source : tool_call_source;
}

(* CoreToolRuntime defaults: matches_kind accepts Function and
   ToolSearch payloads; control/third-party flags false. *)
let default_matches_kind = function
  | Function_payload _ | Tool_search_payload _ -> true
  | Custom_payload _ -> false

(* HookToolName (core/src/tools/hook_names.rs): canonical name
   serialized into hook stdin plus internal matcher aliases. *)
type hook_tool_name = { hook_name : string; matcher_aliases : string list }

let hook_tool_name_new name = { hook_name = name; matcher_aliases = [] }

let hook_tool_name_apply_patch =
  { hook_name = "apply_patch"; matcher_aliases = [ "Write"; "Edit" ] }

let hook_tool_name_spawn_agent =
  { hook_name = "spawn_agent"; matcher_aliases = [ "Agent" ] }

let hook_tool_name_bash = hook_tool_name_new "Bash"

(* PreToolUsePayload / PostToolUsePayload (registry.rs) *)
type pre_tool_use_payload = {
  pre_tool_name : hook_tool_name;
  pre_tool_input : Json.t;
}

type post_tool_use_payload = {
  post_tool_cwd : string option;
  post_tool_name : hook_tool_name;
  post_tool_use_id : string;
  post_parent_tool_use_id : string option;
  post_tool_input : Json.t;
  post_tool_response : Json.t;
}

type runtime = {
  handler : handler;
  mutable exposure : tool_exposure;
  mutable native_review : native_review;
  mutable is_trusted : bool;
  (* per-step description override; never written back *)
  mutable model_spec : Spec.tool_spec option;
  matches_kind : tool_payload -> bool;
  is_builtin_control_tool : bool;
  is_third_party_tool : bool;
  mcp_server_name : string option;
  finishes_on_cancellation : bool;
  handle_invocation :
    (invocation -> (tool_output, function_call_error) result) option;
  on_tool_result_accepted : invocation -> tool_output -> unit;
  (* CoreToolRuntime::wait_until_ready: None = no readiness
     wait (the default); Some thunk is the awaited wait. *)
  wait_until_ready : (unit -> unit) option;
  (* CoreToolRuntime pre/post payload overrides: None = the
     default function payloads below; Some f replaces them
     (code-mode wait: both None; write_stdin: pre None). *)
  pre_tool_use_payload_override :
    (invocation -> pre_tool_use_payload option) option;
  post_tool_use_payload_override :
    (invocation -> tool_output -> post_tool_use_payload option) option;
}

let make_runtime ?(exposure = Direct) ?(native_review = Review_disabled)
    ?(matches_kind = default_matches_kind) ?(is_builtin_control_tool = false)
    ?(is_third_party_tool = false) ?mcp_server_name
    ?(finishes_on_cancellation = false) ?handle_invocation
    ?(on_tool_result_accepted = fun _ _ -> ()) ?wait_until_ready
    ?pre_tool_use_payload_override ?post_tool_use_payload_override handler =
  {
    handler;
    exposure;
    native_review;
    is_trusted = false;
    model_spec = None;
    matches_kind;
    is_builtin_control_tool;
    is_third_party_tool;
    mcp_server_name;
    finishes_on_cancellation;
    handle_invocation;
    on_tool_result_accepted;
    wait_until_ready;
    pre_tool_use_payload_override;
    post_tool_use_payload_override;
  }

(* RegisteredTool::spec: model override wins over runtime spec *)
let runtime_spec runtime =
  match runtime.model_spec with
  | Some spec -> spec
  | None -> runtime.handler.spec

type registry = {
  mutable entries : (Spec.tool_name * runtime) list; (* insertion order *)
  mutable first_collision : Spec.tool_name option;
  tool_policy : tool_policy;
  (* error_or_panic: panic under debug_assertions, log+continue
     in release *)
  debug_assertions : bool;
  (* deferred tools loaded through tool_search this session *)
  mutable activated : Spec.tool_name list;
  mutable tool_call_count : int;
}

let create_registry ?(tool_policy = default_tool_policy)
    ?(debug_assertions = false) () =
  {
    entries = [];
    first_collision = None;
    tool_policy;
    debug_assertions;
    activated = [];
    tool_call_count = 0;
  }

let create_registry_with_policy tool_policy = create_registry ~tool_policy ()

let error_or_panic registry message =
  if registry.debug_assertions then failwith message
  else Printf.eprintf "ERROR %s\n%!" message

let registered_tool registry name =
  List.assoc_opt (Spec.with_default_namespace name) registry.entries

let find registry name =
  match registered_tool registry name with
  | Some runtime -> Some runtime.handler
  | None -> None

let exposure_of registry name =
  match registered_tool registry name with
  | Some runtime -> runtime.exposure
  | None -> Direct

let set_exposure registry name exposure =
  match registered_tool registry name with
  | Some runtime -> runtime.exposure <- exposure
  | None -> ()

let record_collision registry name =
  if registry.first_collision = None then
    registry.first_collision <- Some name

let first_collision registry = registry.first_collision

(* ToolRegistry::tool_exposure *)
let tool_exposure registry name =
  match registered_tool registry name with
  | Some runtime -> Some runtime.exposure
  | None -> None

(* register_trusted_with_native_review: policy gate, default
   namespace normalization, collision is error_or_panic and
   the original registration is kept (never replaced). *)
let register_runtime_trusted registry runtime =
  let tool_name = Spec.with_default_namespace runtime.handler.tool_name in
  if not (tool_policy_allows registry.tool_policy tool_name) then ()
  else if List.mem_assoc tool_name registry.entries then
    error_or_panic registry
      (Printf.sprintf "tool %s already registered"
         (Spec.tool_name_to_string tool_name))
  else begin
    runtime.is_trusted <- true;
    registry.entries <- registry.entries @ [ (tool_name, runtime) ]
  end

let prepend_runtime_trusted registry runtime =
  let tool_name = Spec.with_default_namespace runtime.handler.tool_name in
  if not (tool_policy_allows registry.tool_policy tool_name) then ()
  else if List.mem_assoc tool_name registry.entries then
    error_or_panic registry
      (Printf.sprintf "tool %s already registered"
         (Spec.tool_name_to_string tool_name))
  else begin
    runtime.is_trusted <- true;
    registry.entries <- (tool_name, runtime) :: registry.entries
  end

(* register_external_with_exposure: policy gate, reserved
   default-namespace names refused (collision recorded only
   when a tool already holds the name), duplicates refused
   with first-collision recording. *)
let register_runtime_external registry runtime =
  let tool_name = Spec.with_default_namespace runtime.handler.tool_name in
  if not (tool_policy_allows registry.tool_policy tool_name) then false
  else if
    Spec.is_default_namespace tool_name
    && List.mem tool_name.Spec.name reserved_external_tool_names
  then begin
    if List.mem_assoc tool_name registry.entries then
      record_collision registry tool_name;
    false
  end
  else if List.mem_assoc tool_name registry.entries then begin
    record_collision registry tool_name;
    false
  end
  else begin
    registry.entries <- registry.entries @ [ (tool_name, runtime) ];
    true
  end

let register_trusted registry handler =
  register_runtime_trusted registry (make_runtime handler)

let prepend_trusted registry handler =
  prepend_runtime_trusted registry (make_runtime handler)

let register_trusted_with_exposure registry handler exposure =
  register_runtime_trusted registry (make_runtime ~exposure handler)

let register_trusted_with_native_review registry handler exposure native_review
    =
  register_runtime_trusted registry
    (make_runtime ~exposure ~native_review handler)

let register_external registry handler =
  register_runtime_external registry (make_runtime handler)

let register_external_with_exposure registry handler exposure =
  register_runtime_external registry (make_runtime ~exposure handler)

let remove registry name =
  let key = Spec.with_default_namespace name in
  match List.assoc_opt key registry.entries with
  | None -> None
  | Some runtime ->
      registry.entries <-
        List.filter (fun (n, _) -> n <> key) registry.entries;
      Some runtime.handler

let entries registry = List.map snd registry.entries
let tool_names registry = List.map fst registry.entries
let specs registry = List.map (fun (_, r) -> runtime_spec r) registry.entries
let exposes_tool registry name = registered_tool registry name <> None

(* router.rs model_visible_specs / deferred views *)
let model_visible_specs registry =
  List.filter_map
    (fun (_, runtime) ->
      if exposure_is_model_visible runtime.exposure then
        Some (runtime_spec runtime)
      else None)
    registry.entries

let deferred_handlers registry =
  List.filter_map
    (fun (name, runtime) ->
      if exposure_is_deferred runtime.exposure then
        Some (name, runtime.handler)
      else None)
    registry.entries

let deferred_runtimes registry =
  List.filter
    (fun (_, runtime) -> exposure_is_deferred runtime.exposure)
    registry.entries

(* supports_parallel_tool_calls: Hidden exposure forces false *)
let supports_parallel_tool_calls registry name =
  match registered_tool registry name with
  | Some runtime ->
      Some
        (runtime.exposure <> Hidden
        && runtime.handler.supports_parallel_tool_calls)
  | None -> None

(* mcp_namespaces: (server name, callable namespace) pairs *)
let mcp_namespaces registry =
  List.filter_map
    (fun (name, runtime) ->
      match (runtime.mcp_server_name, name.Spec.namespace) with
      | Some server, Some namespace -> Some (server, namespace)
      | _ -> None)
    registry.entries

(* deferred_tool_namespaces: first non-blank namespace
   description wins, default namespace skipped *)
let deferred_tool_namespaces registry =
  let acc = ref [] in
  List.iter
    (fun (name, runtime) ->
      if
        exposure_is_deferred runtime.exposure
        && not (Spec.is_default_namespace name)
      then
        match name.Spec.namespace with
        | None -> ()
        | Some namespace ->
            let existing =
              match List.assoc_opt namespace !acc with
              | Some d -> d
              | None -> ""
            in
            if String.trim existing = "" then begin
              let description =
                match runtime_spec runtime with
                | Spec.Namespace ns -> ns.Spec.description
                | _ -> ""
              in
              if String.trim description <> "" then
                acc :=
                  (namespace, description)
                  :: List.filter (fun (n, _) -> n <> namespace) !acc
              else if not (List.mem_assoc namespace !acc) then
                acc := (namespace, "") :: !acc
            end)
    registry.entries;
  List.rev !acc

(* registry.rs unsupported_tool_call_message *)
let unsupported_tool_call_message payload tool_name =
  match payload with
  | Custom_payload _ ->
      Printf.sprintf "unsupported custom tool call: %s"
        (Spec.tool_name_to_string tool_name)
  | _ ->
      Printf.sprintf "unsupported call: %s"
        (Spec.tool_name_to_string tool_name)

(* ---- hook-input rewrite (registry.rs with_updated_function_input) ---- *)

type tool_environments =
  | Environments_all
  | Environments_arguments of (string * string) list
      (* field -> selected environment_id *)
  | Environments_mcp of {
      server : string;
      environment_id : string option;
      environment_qualified : bool;
    }
  | Environments_terminal of int (* process_id *)

(* function_hook_tool_input: blank -> {}, JSON -> value,
   unparseable -> string *)
let function_hook_tool_input arguments =
  if String.trim arguments = "" then Json.Object []
  else
    match Json.of_string arguments with
    | Ok value -> value
    | Error _ -> Json.String arguments

(* function_hook_tool_name (registry.rs): request/MCP-resource
   tools moved out of the default namespace and goal tools keep
   their bare name; spawn_agent in the default or multi-agent
   v1 namespace keeps the spawn_agent identity with the Agent
   matcher alias; everything else is the flat name. *)
let function_hook_tool_name (tool_name : Spec.tool_name) =
  let name = tool_name.Spec.name in
  let moved_namespace =
    match name with
    | "request_user_input" | "request_user_input_async"
    | "send_message_to_user_async" ->
        Some "message_user"
    | "request_permissions" -> Some "permissions"
    | "list_mcp_resources" | "list_mcp_resource_templates"
    | "read_mcp_resource" ->
        Some "mcp_utils"
    | _ -> None
  in
  if moved_namespace <> None && tool_name.Spec.namespace = moved_namespace
  then hook_tool_name_new name
  else if
    name = "spawn_agent"
    && (Spec.is_default_namespace tool_name
       || tool_name.Spec.namespace = Some "multi_agent_v1")
  then hook_tool_name_spawn_agent
  else if
    tool_name.Spec.namespace = Some "goals"
    && List.mem name [ "get_goal"; "create_goal"; "update_goal" ]
  then hook_tool_name_new name
  else hook_tool_name_new (Spec.flat_tool_name tool_name)

(* CoreToolRuntime::pre_tool_use_payload default: function
   payloads only. *)
let default_pre_tool_use_payload invocation =
  match invocation.payload with
  | Function_payload { arguments } ->
      Some
        {
          pre_tool_name = function_hook_tool_name invocation.tool_name;
          pre_tool_input = function_hook_tool_input arguments;
        }
  | Custom_payload _ | Tool_search_payload _ -> None

let pre_tool_use_payload runtime invocation =
  match runtime.pre_tool_use_payload_override with
  | Some override -> override invocation
  | None -> default_pre_tool_use_payload invocation

(* function_post_tool_use_payload: function payloads with a
   successful result only, and only when a PostToolUse hook
   matches the hook name/aliases ([has_post_tool_use_match] is
   the session hook-engine seam; an unmatched hook must not
   build the response).  The response is the model-facing
   output body as JSON (content items when present, else the
   text string). *)
let default_post_tool_use_payload ~has_post_tool_use_match invocation output =
  match invocation.payload with
  | Function_payload { arguments } ->
      if not (success_for_logging output) then None
      else
        let tool_name = function_hook_tool_name invocation.tool_name in
        if not (has_post_tool_use_match tool_name) then None
        else
          Some
            {
              post_tool_cwd = None;
              post_tool_name = tool_name;
              post_tool_use_id = invocation.call_id;
              post_parent_tool_use_id = None;
              post_tool_input = function_hook_tool_input arguments;
              post_tool_response =
                (match output.content_items with
                 | Some items -> Json.Array items
                 | None -> Json.String output.text);
            }
  | Custom_payload _ | Tool_search_payload _ -> None

let post_tool_use_payload ~has_post_tool_use_match runtime invocation output =
  match runtime.post_tool_use_payload_override with
  | Some override -> override invocation output
  | None ->
      default_post_tool_use_payload ~has_post_tool_use_match invocation output

(* preserve_hook_selector: a rewrite may omit the selector or
   repeat its original value; changing it is rejected. *)
let preserve_hook_selector input field expected =
  match input with
  | Json.Object fields -> (
      match List.assoc_opt field fields with
      | Some value when value <> expected ->
          Error
            (Respond_to_model
               (Printf.sprintf
                  "PreToolUse hook cannot change the tool environment (%s)"
                  field))
      | _ ->
          if expected = Json.Null then Ok input
          else
            Ok
              (Json.Object
                 (List.filter (fun (n, _) -> n <> field) fields
                 @ [ (field, expected) ])))
  | _ ->
      Error
        (Respond_to_model "expected an object for rewritten tool arguments")

let with_updated_function_input invocation environments updated_input =
  match invocation.payload with
  | Function_payload { arguments } ->
      let updated = ref (Ok updated_input) in
      let preserve field expected =
        match !updated with
        | Ok input -> updated := preserve_hook_selector input field expected
        | Error _ -> ()
      in
      (match environments with
       | Environments_arguments selectors ->
           let original = function_hook_tool_input arguments in
           List.iter
             (fun (field, environment_id) ->
               match Json.member field original with
               | Some (Json.Array _ as value) ->
                   (* array selectors stay whole: a hook cannot
                      change which file goes with which computer *)
                   preserve field value
               | _ -> preserve field (Json.String environment_id))
             selectors
       | Environments_mcp { server; environment_id; environment_qualified } ->
           (* trim server/environment_id strings, empty -> null,
              before preserving the resolved server *)
           (match !updated with
            | Ok (Json.Object fields) ->
                let trim_field fields field =
                  List.map
                    (fun (n, v) ->
                      if n = field then
                        match v with
                        | Json.String s ->
                            let s = String.trim s in
                            (n, if s = "" then Json.Null else Json.String s)
                        | _ -> (n, v)
                      else (n, v))
                    fields
                in
                updated :=
                  Ok
                    (Json.Object
                       (trim_field (trim_field fields "server")
                          "environment_id"))
            | _ -> ());
           preserve "server" (Json.String server);
           if environment_qualified then
             preserve "environment_id"
               (match environment_id with
                | Some id -> Json.String id
                | None -> Json.Null)
       | Environments_terminal process_id ->
           preserve "session_id" (Json.Int process_id)
       | Environments_all -> ());
      (match !updated with
       | Error e -> Error e
       | Ok updated ->
           Ok
             (Function_payload { arguments = Json.to_string updated }))
  | _ ->
      Error
        (Respond_to_model
           "hook input rewrite received unsupported function tool payload")

(* CoreToolRuntime::with_updated_hook_input default *)
let with_updated_hook_input invocation environments updated_input =
  with_updated_function_input invocation environments updated_input

(* ---- dispatch (dispatch_any_with_state) ---- *)

type tool_call_outcome =
  | Outcome_completed of bool (* success *)
  | Outcome_blocked
  | Outcome_failed of bool (* handler_executed *)
  | Outcome_aborted

type pre_tool_use_outcome =
  | Pre_continue of tool_payload option (* rewritten payload *)
  | Pre_blocked of string
  | Pre_failed of function_call_error
  | Pre_cancelled of function_call_error

type post_tool_use_outcome = {
  should_block : bool;
  feedback_message : string option;
  additional_contexts : string list;
}

type dispatch_hooks = {
  resolve_environments :
    invocation -> (tool_environments, function_call_error) result;
  pre_tool_use : invocation -> pre_tool_use_outcome;
  native_review : invocation -> (unit, function_call_error) result;
  (* tool_start_denial: Ok None = start, Ok (Some reason) =
     aborted-before-start result, Error = Fatal *)
  start_denial : unit -> (string option, string) result;
  notify_start : invocation -> unit;
  notify_finish : invocation -> tool_call_outcome -> unit;
  post_tool_use :
    invocation -> tool_output -> (post_tool_use_outcome option, function_call_error) result;
  (* otel tool_result: success, output-or-error text *)
  tool_result : invocation -> bool -> string -> unit;
  is_cancelled : unit -> bool;
}

let default_dispatch_hooks =
  {
    resolve_environments = (fun _ -> Ok Environments_all);
    pre_tool_use = (fun _ -> Pre_continue None);
    native_review = (fun _ -> Ok ());
    start_denial = (fun () -> Ok None);
    notify_start = (fun _ -> ());
    notify_finish = (fun _ _ -> ());
    post_tool_use = (fun _ _ -> Ok None);
    tool_result = (fun _ _ _ -> ());
    is_cancelled = (fun () -> false);
  }

(* ToolCallState: terminal outcome is claimed exactly once *)
type call_state = {
  mutable terminal_outcome : tool_call_outcome option;
  mutable handler_started : bool;
  (* ToolCallState::delivered_assistant_message (context.rs):
     set only by the confirmed async-send capture, never by
     dispatch itself, so an external lookalike tool named like
     send_message_to_user_async records no delivery. *)
  mutable delivered_assistant_message : string option;
}

let create_call_state () =
  {
    terminal_outcome = None;
    handler_started = false;
    delivered_assistant_message = None;
  }

(* OnceLock::set: the first confirmed delivery wins. *)
let record_delivered_assistant_message state message =
  if state.delivered_assistant_message = None then
    state.delivered_assistant_message <- Some message

(* ---- user_messaging.rs: confirmed-delivery capture ---- *)

type context_budgeting = Budgeting_fixed | Budgeting_elastic

let guardian_max_root_message_tokens = 900

(* guardian_truncate_text (ext/guardian-reviewer) over
   guardian-context truncate_text: prefix + XML marker +
   suffix inside the token byte budget. *)
let guardian_truncate_text text token_cap =
  let max_bytes = Codex_truncation.approx_bytes_for_tokens token_cap in
  if String.length text <= max_bytes then text
  else
    let omitted_tokens =
      Codex_truncation.approx_tokens_from_byte_count
        (String.length text - max_bytes)
    in
    let marker =
      Printf.sprintf "<truncated omitted_approx_tokens=\"%d\" />"
        omitted_tokens
    in
    if max_bytes <= String.length marker then marker
    else
      let available = max_bytes - String.length marker in
      let prefix_bytes = available / 2 in
      let suffix_bytes = available - prefix_bytes in
      let prefix_end =
        Codex_truncation.floor_char_boundary text prefix_bytes
      in
      let suffix_start =
        Codex_truncation.ceil_char_boundary text
          (String.length text - suffix_bytes)
      in
      String.sub text 0 prefix_end ^ marker
      ^ String.sub text suffix_start (String.length text - suffix_start)

(* RegisteredTool::is_builtin_async_send: trusted registration
   only, default or message_user namespace.  An external
   lookalike never qualifies. *)
let is_builtin_async_send runtime (tool_name : Spec.tool_name) =
  runtime.is_trusted
  && tool_name.Spec.name = "send_message_to_user_async"
  && (Spec.is_default_namespace tool_name
     || tool_name.Spec.namespace = Some "message_user")

(* AnyToolResult::delivered_mcp_message: only the four
   codex_apps user-messaging hook-name spellings, only the
   post-hook (rewritten) input text, blank text is no
   delivery. *)
let delivered_mcp_message post_payload =
  match post_payload with
  | None -> None
  | Some payload ->
      if
        not
          (List.mem payload.post_tool_name.hook_name
             [
               "mcp__codex_apps__user_messaging__send_message";
               "mcp__codex_apps__user_messaging_send_message";
               "mcp__codex_apps__user_message__send_message";
               "mcp__codex_apps__user_message_send_message";
             ])
      then None
      else
        match Json.member "text" payload.post_tool_input with
        | Some (Json.String text) when String.trim text <> "" -> Some text
        | _ -> None

(* record_direct_delivery: Fixed budgeting truncates to the
   guardian root-message cap, Elastic keeps the full text;
   first confirmed delivery wins. *)
let record_direct_delivery ~budgeting call_state text =
  match call_state with
  | None -> ()
  | Some state ->
      let delivery =
        match budgeting with
        | Budgeting_fixed ->
            guardian_truncate_text text guardian_max_root_message_tokens
        | Budgeting_elastic -> text
      in
      record_delivered_assistant_message state delivery

(* capture_delivery: a failed result records nothing; the
   built-in async send parses its own payload (seam: the
   handler parser lives above this module) and code-mode
   sends record through the session seam; MCP sends capture
   from the post-hook payload. *)
let capture_delivery ~budgeting ~parse_builtin_message
    ~record_code_mode_delivery runtime invocation output post_payload
    call_state =
  if not (success_for_logging output) then ()
  else if is_builtin_async_send runtime invocation.tool_name then
    match parse_builtin_message invocation.payload with
    | Error _ -> ()
    | Ok message -> (
        match invocation.source with
        | Code_mode_source -> record_code_mode_delivery message
        | Direct_source | Direct_plaintext_message ->
            record_direct_delivery ~budgeting call_state message)
  else
    match delivered_mcp_message post_payload with
    | Some text -> record_direct_delivery ~budgeting call_state text
    | None -> ()

type dispatch_result = {
  call_id : string;
  payload : tool_payload;
  output : tool_output;
  outcome : tool_call_outcome;
  was_aborted : bool;
}

let dispatch_any_with_state registry hooks call_state invocation =
  registry.tool_call_count <- registry.tool_call_count + 1;
  let notify_finish outcome =
    let claimed =
      match call_state with
      | None -> true
      | Some state ->
          if state.terminal_outcome = None then begin
            state.terminal_outcome <- Some outcome;
            true
          end
          else false
    in
    if claimed then hooks.notify_finish invocation outcome
  in
  let fail_before_execution err =
    hooks.tool_result invocation false (function_call_error_to_string err);
    notify_finish (Outcome_failed false);
    Error err
  in
  match registered_tool registry invocation.tool_name with
  | None ->
      let message =
        unsupported_tool_call_message invocation.payload invocation.tool_name
      in
      hooks.tool_result invocation false message;
      notify_finish (Outcome_failed false);
      Error (Respond_to_model message)
  | Some runtime ->
      if not (runtime.matches_kind invocation.payload) then begin
        let message =
          Printf.sprintf "tool %s invoked with incompatible payload"
            (Spec.tool_name_to_string invocation.tool_name)
        in
        hooks.tool_result invocation false message;
        notify_finish (Outcome_failed false);
        Error (Fatal message)
      end
      else
        match hooks.resolve_environments invocation with
        | Error err -> fail_before_execution err
        | Ok _environments -> (
            match hooks.pre_tool_use invocation with
            | Pre_blocked message ->
                notify_finish Outcome_blocked;
                Error (Respond_to_model message)
            | Pre_failed err -> fail_before_execution err
            | Pre_cancelled err -> Error err
            | Pre_continue rewritten -> (
                let invocation =
                  match rewritten with
                  | Some payload -> { invocation with payload }
                  | None -> invocation
                in
                let review_result =
                  if runtime.native_review = Review_required then
                    hooks.native_review invocation
                  else Ok ()
                in
                match review_result with
                | Error err -> fail_before_execution err
                | Ok () -> (
                    (* hooks/review may have waited: re-check the
                       start denial after notify_start *)
                    let denial = ref (hooks.start_denial ()) in
                    (match !denial with
                     | Ok None ->
                         if runtime.mcp_server_name = None then
                           hooks.notify_start invocation;
                         denial := hooks.start_denial ()
                     | _ -> ());
                    match !denial with
                    | Error message ->
                        fail_before_execution (Fatal message)
                    | Ok (Some reason) ->
                        let output =
                          {
                            text =
                              Printf.sprintf "aborted before handler start: %s"
                                reason;
                            success = None;
                            content_items = None;
                          }
                        in
                        notify_finish Outcome_aborted;
                        Ok
                          {
                            call_id = invocation.call_id;
                            payload = invocation.payload;
                            output;
                            outcome = Outcome_aborted;
                            was_aborted = true;
                          }
                    | Ok None -> (
                        (match call_state with
                         | Some state -> state.handler_started <- true
                         | None -> ());
                        let result =
                          match runtime.handle_invocation with
                          | Some handle -> handle invocation
                          | None -> (
                              match runtime.handler.handle invocation.payload with
                              | Ok output -> Ok output
                              | Error message ->
                                  Error (function_call_error_of_string message))
                        in
                        let success =
                          match result with
                          | Ok output -> success_for_logging output
                          | Error _ -> false
                        in
                        hooks.tool_result invocation success
                          (match result with
                           | Ok output -> output.text
                           | Error err -> function_call_error_to_string err);
                        let lifecycle_outcome =
                          match result with
                          | Ok _ -> Outcome_completed success
                          | Error (Blocked _) -> Outcome_blocked
                          | Error (Failed_before_execution _) ->
                              Outcome_failed false
                          | Error _ -> Outcome_failed true
                        in
                        let finish () =
                          let outcome =
                            if
                              runtime.finishes_on_cancellation
                              && hooks.is_cancelled ()
                            then Outcome_aborted
                            else lifecycle_outcome
                          in
                          notify_finish outcome
                        in
                        (* PostToolUse runs only on a successful
                           result; a block rejects the result, not
                           the completed execution. *)
                        let post_result =
                          match result with
                          | Ok output when success ->
                              hooks.post_tool_use invocation output
                          | _ -> Ok None
                        in
                        match post_result with
                        | Error err ->
                            finish ();
                            Error err
                        | Ok post -> (
                            finish ();
                            match result with
                            | Error err -> Error err
                            | Ok output -> (
                                match post with
                                | Some outcome when outcome.should_block ->
                                    let message =
                                      match outcome.feedback_message with
                                      | Some m -> m
                                      | None ->
                                          "PostToolUse hook blocked the tool \
                                           result"
                                    in
                                    Error (Respond_to_model message)
                                | Some outcome -> (
                                    let output =
                                      match outcome.feedback_message with
                                      | Some feedback ->
                                          { text = feedback; success = None; content_items = None }
                                      | None -> output
                                    in
                                    runtime.on_tool_result_accepted invocation
                                      output;
                                    Ok
                                      {
                                        call_id = invocation.call_id;
                                        payload = invocation.payload;
                                        output;
                                        outcome = lifecycle_outcome;
                                        was_aborted = false;
                                      })
                                | None ->
                                    runtime.on_tool_result_accepted invocation
                                      output;
                                    Ok
                                      {
                                        call_id = invocation.call_id;
                                        payload = invocation.payload;
                                        output;
                                        outcome = lifecycle_outcome;
                                        was_aborted = false;
                                      }))))))

let dispatch_any registry hooks invocation =
  dispatch_any_with_state registry hooks None invocation

(* First-pass synchronous surface kept for existing callers. *)
let dispatch registry name payload =
  let invocation =
    { call_id = ""; tool_name = name; payload; source = Direct_source }
  in
  match dispatch_any registry default_dispatch_hooks invocation with
  | Ok result -> Ok result.output
  | Error err -> Error (function_call_error_to_string err)

(* ---- tool_search dispatch over deferred handlers
   (handlers/tool_search.rs + router.rs deferred views) ---- *)

module Search = Codex_tool_search

let activated_tool_names registry = registry.activated

let is_activated registry name =
  List.mem (Spec.with_default_namespace name) registry.activated

(* Specs the model may see: direct tools plus deferred tools
   already loaded through tool_search. *)
let model_visible_specs_with_activated registry =
  List.filter_map
    (fun (name, runtime) ->
      if
        exposure_is_model_visible runtime.exposure
        || (exposure_is_deferred runtime.exposure && is_activated registry name)
      then Some (runtime_spec runtime)
      else None)
    registry.entries

(* search_info per deferred runtime: the model_spec override
   (description prefixes) is what search returns, while the
   search text derives from the spec as registered. *)
let deferred_search_entries registry =
  deferred_runtimes registry
  |> List.filter_map (fun (_name, runtime) ->
         Search.entry_of_spec (runtime_spec runtime))

let activate_spec registry spec =
  let activate name =
    let name = Spec.with_default_namespace name in
    if not (List.mem name registry.activated) then
      registry.activated <- registry.activated @ [ name ]
  in
  match spec with
  | Spec.Loadable_function tool -> activate (Spec.plain tool.Spec.name)
  | Spec.Loadable_namespace namespace ->
      List.iter
        (fun ns_tool ->
          let tool_name =
            match ns_tool with
            | Spec.Namespace_function tool -> tool.Spec.name
            | Spec.Namespace_custom tool -> tool.Spec.name
          in
          activate (Spec.namespaced namespace.Spec.name tool_name))
        namespace.Spec.tools

(* Run one tool_search call against the registry's current
   deferred set. [model_only] (code-mode-only sessions keeping
   top-level search for model-only tools) rejects entries whose
   tools are not all DeferredModelOnly; [select_extra] is the
   plugin-budget / indirect-prefix injection point. Rejections
   do not consume the limit. *)
let run_tool_search_on_registry ?(model_only = false)
    ?(select_extra = fun entry -> Some (Search.entry_to_loadable_spec entry))
    registry arguments =
  match Search.parse_tool_search_args arguments with
  | Error e -> Error e
  | Ok args -> (
      match Search.validate_tool_search_args args with
      | Error e -> Error e
      | Ok (query, limit) ->
          let entries = deferred_search_entries registry in
          let handler = Search.create_handler entries in
          let select entry =
            if model_only then
              let names = Search.entry_tool_names entry in
              if
                List.for_all
                  (fun name ->
                    match registered_tool registry name with
                    | Some runtime -> runtime.exposure = Deferred_model_only
                    | None -> false)
                  names
              then select_extra entry
              else None
            else select_extra entry
          in
          (match Search.handler_search ~select handler query limit with
           | Error e -> Error e
           | Ok loadable_specs ->
               List.iter (activate_spec registry) loadable_specs;
               Ok loadable_specs))

let loadable_specs_to_json specs =
  Json.Array
    (List.map
       (fun spec -> Spec.spec_to_json (Spec.loadable_to_tool_spec spec))
       specs)

(* ToolSearchHandlerCache: reuse the handler (and its lazily
   built index) while the deferred source set and source
   listing are unchanged; rebuild when either changes.
   Upstream compares immutable runtimes by identity and dynamic
   infos by value; here sources compare by (name, search text,
   spec) value, which rebuilds at least as often. *)
type tool_search_cache = {
  mutable cached :
    (Codex_plan_view_image_context_tools.tool_search_source_listing
    * (Spec.tool_name * string * string) list
    * Search.handler)
    option;
}

let create_tool_search_cache () = { cached = None }

let tool_search_sources registry =
  deferred_runtimes registry
  |> List.filter_map (fun (name, runtime) ->
         match Search.entry_of_spec (runtime_spec runtime) with
         | Some entry ->
             Some
               ( name,
                 entry.Search.search_text,
                 Json.to_string (Spec.spec_to_json (runtime_spec runtime)) )
         | None -> None)

let tool_search_handler_of_cache cache registry ~source_listing =
  let sources = tool_search_sources registry in
  match cache.cached with
  | Some (cached_listing, cached_sources, handler)
    when cached_listing = source_listing && cached_sources = sources ->
      handler
  | _ ->
      let handler = Search.create_handler (deferred_search_entries registry) in
      cache.cached <- Some (source_listing, sources, handler);
      handler

(* handle_call: ToolSearch payload always; Function payload
   only for nested code-mode calls, whose result is
   {"tools":[{name,description}]}; anything else is Fatal.
   Direct results activate the loaded tools. *)
let tool_search_handle_call ?(model_only = false) registry ~nested payload =
  let arguments =
    match payload with
    | Tool_search_payload { arguments } -> Ok arguments
    | Function_payload { arguments } when nested -> Ok arguments
    | _ ->
        Error
          (Fatal Search.tool_search_unsupported_payload_message)
  in
  match arguments with
  | Error e -> Error e
  | Ok arguments -> (
      match Search.parse_tool_search_args arguments with
      | Error e -> Error (Respond_to_model e)
      | Ok args -> (
          match Search.validate_tool_search_args args with
          | Error e -> Error (Respond_to_model e)
          | Ok (query, limit) ->
              if nested then
                let handler =
                  Search.create_handler (deferred_search_entries registry)
                in
                let tools = Search.handler_search_code_mode handler query limit in
                Ok
                  {
                    text =
                      Json.to_string
                        (Json.Object
                           [
                             ( "tools",
                               Json.Array
                                 (List.map Search.code_mode_search_result_to_json
                                    tools) );
                           ]);
                    success = Some true;
                    content_items = None;
                  }
              else
                (match
                   run_tool_search_on_registry ~model_only registry arguments
                 with
                 | Error e -> Error (Respond_to_model e)
                 | Ok loadable_specs ->
                     Ok
                       {
                         text =
                           Json.to_string (loadable_specs_to_json loadable_specs);
                         success = Some true;
                         content_items = None;
                       })))

(* The tool_search handler itself: Direct exposure, parallel
   calls allowed. [handle] is the direct surface; nested
   code-mode calls route through the runtime's
   handle_invocation, which sees the call source. *)
let tool_search_handler registry ~source_listing =
  let sources =
    deferred_runtimes registry
    |> List.filter_map (fun (_name, runtime) ->
           match Search.entry_of_spec (runtime_spec runtime) with
           | Some entry ->
               Some
                 {
                   Codex_plan_view_image_context_tools.name =
                     (match entry.Search.source_name with
                      | Some name -> name
                      | None -> Spec.spec_name (runtime_spec runtime));
                   description = entry.Search.source_description;
                 }
           | None -> None)
  in
  {
    tool_name = Spec.plain Search.tool_search_tool_name;
    spec =
      Codex_plan_view_image_context_tools.create_tool_search_tool sources
        Search.tool_search_default_limit source_listing;
    supports_parallel_tool_calls = true;
    handle =
      (fun payload ->
        match tool_search_handle_call registry ~nested:false payload with
        | Ok output -> Ok output
        | Error err -> Error (function_call_error_to_string err));
  }

let tool_search_runtime registry ~source_listing =
  make_runtime ~exposure:Direct
    ~handle_invocation:(fun invocation ->
      tool_search_handle_call registry
        ~nested:(invocation.source = Code_mode_source)
        invocation.payload)
    (tool_search_handler registry ~source_listing)

let register_tool_search registry ~source_listing =
  register_runtime_trusted registry
    (tool_search_runtime registry ~source_listing)
