(* Tool-surface long tail: hook names, lifecycle/call-trace
   shapes, analytics facts, namespace inventory, native-review
   decision mapping, user-messaging predicates, multi-agent v2
   catalog overrides, JsonToolOutput, response-history tail
   retention, exec-output model formatting, code-mode output
   header / response adapter / telemetry shapes.
   Upstream: core/src/tools/{hook_names,lifecycle,call_trace,
   metadata_metrics,control_tool_analytics,tool_namespaces_info,
   native_tool_review,user_messaging,multi_agent_tool,mod}.rs,
   core/src/tools/code_mode/{output,response_adapter,
   telemetry}.rs, tools/src/{tool_output,response_history}.rs.
   Session/analytics/extension transports stay with their lines;
   every pure decision, wording and record shape is transcribed
   here so wiring is a direct call.
   ococ reuse: none for these surfaces (opencode hook/analytics
   names differ; lion criterion). Truncation reuses
   codex_truncation (utils/output-truncation transcription). *)

module Json = Codex_json
module Spec = Codex_tool_spec
module Trunc = Codex_truncation
module Prefixes = Codex_namespace_prefixes

(* ---- hook_names.rs ---- *)

type hook_tool_name = { name : string; matcher_aliases : string list }

let hook_tool_name name = { name; matcher_aliases = [] }

(* Serialized name stays apply_patch; Write/Edit are matcher
   aliases for Claude Code-style hook configurations. *)
let hook_apply_patch =
  { name = "apply_patch"; matcher_aliases = [ "Write"; "Edit" ] }

let hook_spawn_agent = { name = "spawn_agent"; matcher_aliases = [ "Agent" ] }
let hook_bash = hook_tool_name "Bash"

let hook_matcher_inputs h = h.name :: h.matcher_aliases

(* ---- context.rs ToolCallSource + lifecycle.rs ---- *)

type tool_call_source =
  | Direct
  | Direct_plaintext_message
  | Code_mode of { cell_id : string; runtime_tool_call_id : string }

type extension_tool_call_source =
  | Ext_direct
  | Ext_code_mode of { cell_id : string; runtime_tool_call_id : string }

let extension_tool_call_source = function
  | Direct | Direct_plaintext_message -> Ext_direct
  | Code_mode { cell_id; runtime_tool_call_id } ->
      Ext_code_mode { cell_id; runtime_tool_call_id }

type tool_call_outcome = Completed | Failed | Aborted

(* Lifecycle notification payloads (extension-api inputs minus
   the store handles, which are session-line). *)
type tool_start_input = {
  turn_id : string;
  root_turn_id : string option;
  call_id : string;
  originating_item_id : string option;
  tool_name : Spec.tool_name;
  source : extension_tool_call_source;
  serving_assessment_requires_review : bool option;
  guardian_probe : bool;
}

type command_start_input = {
  turn_id : string;
  call_id : string;
  command : string list;
  cwd : string;
}

type tool_finish_input = {
  turn_id : string;
  call_id : string;
  tool_name : Spec.tool_name;
  source : extension_tool_call_source;
  outcome : tool_call_outcome;
}

(* ---- call_trace.rs ---- *)

type trace_source = Trace_direct | Trace_code_mode

let trace_source_as_str = function
  | Trace_direct -> "direct"
  | Trace_code_mode -> "code_mode"

type trace_receipt =
  | Model_turn of string
  | Code_mode_broker of {
      cell_id : string option;
      runtime_tool_call_id : string option;
    }

type tool_call_received_event = {
  event_name : string; (* "codex.tool_call_received" *)
  conversation_id : string;
  turn_id : string option;
  call_id : string;
  tool_name : string;
  tool_namespace : string;
  tool_source : string;
  cell_id : string option;
  runtime_tool_call_id : string option;
}

let trace_namespace (tool_name : Spec.tool_name) = Prefixes.namespace_name tool_name

let tool_call_received ~thread_id ~(tool_name : Spec.tool_name) ~call_id receipt =
  let turn_id, source, cell_id, runtime_tool_call_id =
    match receipt with
    | Model_turn turn_id -> (Some turn_id, Trace_direct, None, None)
    | Code_mode_broker { cell_id; runtime_tool_call_id } ->
        (None, Trace_code_mode, cell_id, runtime_tool_call_id)
  in
  {
    event_name = "codex.tool_call_received";
    conversation_id = thread_id;
    turn_id;
    call_id;
    tool_name = tool_name.Spec.name;
    tool_namespace = trace_namespace tool_name;
    tool_source = trace_source_as_str source;
    cell_id;
    runtime_tool_call_id;
  }

type tool_result_ready_event = {
  event_name : string; (* "codex.tool_result_ready" *)
  dispatch_to_result_ready_ms : float;
  conversation_id : string;
  turn_id : string;
  call_id : string;
  tool_name : string;
  tool_namespace : string;
  tool_source : string;
}

let tool_result_ready ~thread_id ~turn_id ~(tool_name : Spec.tool_name) ~call_id ~source
    ~dispatch_to_result_ready_seconds =
  {
    event_name = "codex.tool_result_ready";
    dispatch_to_result_ready_ms = dispatch_to_result_ready_seconds *. 1000.0;
    conversation_id = thread_id;
    turn_id;
    call_id;
    tool_name = tool_name.Spec.name;
    tool_namespace = trace_namespace tool_name;
    tool_source = trace_source_as_str source;
  }

(* telemetry.rs trace_id: bounded id for span fields. *)
let trace_id id =
  if id <> "" && String.length id <= 256 then Some id else None

(* ---- metadata_metrics.rs ---- *)

let shed_bytes_metric = "codex.tool_metadata.shed_bytes"

let byte_buckets =
  [
    1024.0; 4096.0; 16384.0; 32768.0; 65536.0; 131072.0; 262144.0;
    524288.0; 1048576.0; 2097152.0; 4194304.0; 8388608.0; 16777216.0;
  ]

(* record_shedding decision: None = do not emit. *)
let shedding_sample ~before ~after =
  let shed = max 0 (before - after) in
  if shed = 0 || before = max_int || after = max_int then None
  else Some (shed_bytes_metric, shed, byte_buckets)

(* ---- control_tool_analytics.rs ---- *)

type control_tool_call_status = Control_completed | Control_failed
  | Control_interrupted

type control_tool_call_fact = {
  thread_id : string;
  turn_id : string;
  call_id : string;
  cell_id : string option;
  tool_name : string;
  started_at_ms : int;
  completed_at_ms : int;
  status : control_tool_call_status;
}

let control_tool_display_name (tool_name : Spec.tool_name) =
  match tool_name.namespace with
  | Some namespace when not (Prefixes.is_default_namespace tool_name) ->
      namespace ^ "." ^ tool_name.name
  | _ -> tool_name.name

let control_cell_id = function
  | Code_mode { cell_id; _ } -> Some cell_id
  | Direct | Direct_plaintext_message -> None

(* ---- tool_namespaces_info.rs ---- *)

let tool_search_function_name = "tool_search_tool"

type turn_tool_source = Harness | Mcp of { server_name : string }

type turn_tool_function_info = {
  name : string;
  direct : bool;
  code_mode_name : string option;
  deferred : bool;
  source : turn_tool_source;
}

type turn_tool_namespace_info = {
  name : string;
  functions : turn_tool_function_info list; (* BTreeMap order *)
}

type registry_entry_view = {
  tool_name : Spec.tool_name;
  exposure : Codex_registry.tool_exposure;
  is_tool_search_spec : bool;
  has_immutable_spec : bool;
  has_search_info : bool;
  mcp_server_name : string option;
}

let with_default_namespace (name : Spec.tool_name) =
  if Prefixes.is_default_namespace name then
    { name with namespace = Some Spec.default_function_namespace }
  else name

(* collect_tool_namespaces_info over registry entry views. *)
let collect_tool_namespaces_info ~entries ~code_mode_tool_names
    ~model_visible_specs =
  let direct_functions = ref [] in
  let native_tool_search_visible = ref false in
  List.iter
    (function
      | Spec.Function _ | Spec.Freeform _ as spec ->
          direct_functions :=
            (Spec.default_function_namespace, Spec.spec_name spec)
            :: !direct_functions
      | Spec.Namespace ns ->
          List.iter
            (fun tool ->
              let function_name =
                match tool with
                | Spec.Namespace_function tool -> tool.Spec.name
                | Spec.Namespace_custom tool -> tool.Spec.name
              in
              direct_functions := (ns.name, function_name) :: !direct_functions)
            ns.tools
      | Spec.Tool_search _ ->
          native_tool_search_visible := true;
          direct_functions :=
            (Spec.tool_search_tool_name, tool_search_function_name)
            :: !direct_functions
      | Spec.Web_search _ -> ())
    model_visible_specs;
  let namespaces = ref [] in
  List.iter
    (fun entry ->
      if entry.exposure <> Codex_registry.Hidden then begin
        let tool_name = with_default_namespace entry.tool_name in
        let is_tool_search =
          tool_name.name = Spec.tool_search_tool_name
          && entry.is_tool_search_spec
        in
        let namespace_name, function_name =
          if is_tool_search then
            (Spec.tool_search_tool_name, tool_search_function_name)
          else (Prefixes.namespace_name tool_name, tool_name.name)
        in
        let direct = List.mem (namespace_name, function_name) !direct_functions in
        let code_mode_name =
          List.find_map
            (fun (code_mode_name, name) ->
              if with_default_namespace name = tool_name then
                Some code_mode_name
              else None)
            code_mode_tool_names
        in
        let deferred =
          Codex_registry.exposure_is_deferred entry.exposure
          && !native_tool_search_visible
          && (entry.has_immutable_spec || entry.has_search_info)
        in
        if direct || deferred || code_mode_name <> None then begin
          let info =
            {
              name = function_name;
              direct;
              code_mode_name;
              deferred;
              source =
                (match entry.mcp_server_name with
                 | Some server_name -> Mcp { server_name }
                 | None -> Harness);
            }
          in
          match List.assoc_opt namespace_name !namespaces with
          | Some existing ->
              if
                not
                  (List.exists
                     (fun (f : turn_tool_function_info) ->
                       f.name = function_name)
                     existing.functions)
              then
                namespaces :=
                  ( namespace_name,
                    { existing with functions = existing.functions @ [ info ] }
                  )
                  :: List.remove_assoc namespace_name !namespaces
          | None ->
              namespaces :=
                ( namespace_name,
                  { name = namespace_name; functions = [ info ] } )
                :: !namespaces
        end
      end)
    entries;
  !namespaces
  |> List.map (fun (_, ns) ->
         {
           ns with
           functions =
             List.sort
               (fun (a : turn_tool_function_info) b ->
                 String.compare a.name b.name)
               ns.functions;
         })
  |> List.sort (fun a b -> String.compare a.name b.name)

(* ---- native_tool_review.rs ---- *)

type review_decision =
  | Approved
  | Approved_for_session
  | Denied of { rejection : string }
  | Timed_out
  | Abort
  | Approved_execpolicy_amendment
  | Approved_mcp_policy_amendment
  | Network_policy_amendment

(* prepare_native_review_request gate + hook-rewrite rule. *)
let native_review_requires_function_call =
  "Native review requires a function call"

let native_review_arguments_after_hook ~reviewed_arguments ~arguments
    ~encrypted_content =
  if reviewed_arguments <> arguments then (arguments, None)
  else (reviewed_arguments, encrypted_content)

let native_review_encrypted_function_args source =
  match source with
  | Direct_plaintext_message | Code_mode _ -> Some []
  | Direct -> None

(* review(): decision -> dispatch result. No user-approval
   fallback; unsuccessful required review stops dispatch. *)
let native_review_outcome ~timeout_instructions = function
  | None | Some Approved | Some Approved_for_session -> Ok ()
  | Some (Denied { rejection }) -> Error rejection
  | Some Timed_out -> Error timeout_instructions
  | Some Abort -> Error "automatic approval review was cancelled"
  | Some
      ( Approved_execpolicy_amendment | Approved_mcp_policy_amendment
      | Network_policy_amendment ) ->
      Error "automatic approval review returned an unsupported decision"

let native_review_incomplete = "automatic approval review did not complete"

(* ---- user_messaging.rs ---- *)

let message_user_namespace = "message_user"
let send_message_to_user_async_tool_name = "send_message_to_user_async"

let is_builtin_async_send ~is_trusted (name : Spec.tool_name) =
  is_trusted
  && name.name = send_message_to_user_async_tool_name
  && (Prefixes.is_default_namespace name
      || name.namespace = Some message_user_namespace)

let ends_with s suffix =
  let n = String.length s and m = String.length suffix in
  n >= m && String.sub s (n - m) m = suffix

(* admit_code_mode_send gate (token tracking is session-line). *)
let code_mode_send_needs_tracking ~source ~(tool_name : Spec.tool_name) ~is_trusted =
  match source with
  | Code_mode _ ->
      ends_with tool_name.Spec.name "send_message"
      || is_builtin_async_send ~is_trusted tool_name
  | Direct | Direct_plaintext_message -> false

let code_mode_nested_cancelled = "code mode nested tool call cancelled"

let host_owned_send_names =
  [
    "user_message_send_message";
    "user_messaging_send_message";
    "user_message.send_message";
    "user_messaging.send_message";
  ]

let mcp_send_hook_names =
  [
    "mcp__codex_apps__user_messaging__send_message";
    "mcp__codex_apps__user_messaging_send_message";
    "mcp__codex_apps__user_message__send_message";
    "mcp__codex_apps__user_message_send_message";
  ]

(* delivered_mcp_message / record_confirmed_code_mode_send text
   extraction: non-empty trimmed text only. *)
let delivered_message_text ~hook_name input =
  if not (List.mem hook_name mcp_send_hook_names) then None
  else
    match Json.member "text" input with
    | Some (Json.String text) when String.trim text <> "" -> Some text
    | _ -> None

let confirmed_code_mode_send_text ~source ~is_error ~is_host_owned_apps
    ~tool_name input =
  match source with
  | Code_mode _
    when (not is_error) && is_host_owned_apps
         && List.mem tool_name host_owned_send_names -> (
      match Json.member "text" input with
      | Some (Json.String text) when String.trim text <> "" -> Some text
      | _ -> None)
  | _ -> None

(* ---- mod.rs helpers ---- *)

let goals_namespace = "goals"
let goal_tool_names = [ "get_goal"; "create_goal"; "update_goal" ]

let is_goal_tool (tool_name : Spec.tool_name) =
  tool_name.namespace = Some goals_namespace
  && List.mem tool_name.name goal_tool_names

type tool_mode = Mode_direct | Mode_code_mode | Mode_code_mode_only

let requested_tool_mode ~model_tool_mode ~code_mode_only_feature
    ~code_mode_feature =
  match model_tool_mode with
  | Some mode -> mode
  | None ->
      if code_mode_only_feature then Mode_code_mode_only
      else if code_mode_feature then Mode_code_mode
      else Mode_direct

let effective_tool_mode ~requested ~code_mode_available
    ~disable_in_process_fallback =
  if
    (not code_mode_available) && requested = Mode_code_mode
    && not disable_in_process_fallback
  then Mode_direct
  else requested

type exec_tool_call_output = {
  exit_code : int;
  duration_seconds : float;
  timed_out : bool;
  aggregated_output : string;
}

let build_content_with_timeout output =
  if output.timed_out then
    Printf.sprintf "command timed out after %d milliseconds\n%s"
      (int_of_float (output.duration_seconds *. 1000.0))
      output.aggregated_output
  else output.aggregated_output

(* format_exec_output_for_model: duration rounded to 1 decimal,
   Rust f32 Display (no trailing .0 beyond one digit here). *)
let format_exec_output_for_model output policy =
  let duration_seconds =
    Float.round (output.duration_seconds *. 10.0) /. 10.0
  in
  let content = build_content_with_timeout output in
  let total_lines = Trunc.count_lines content in
  let formatted_output = Trunc.truncate_text content policy in
  let sections = ref [] in
  let push s = sections := s :: !sections in
  push (Printf.sprintf "Exit code: %d" output.exit_code);
  push
    (if Float.is_integer duration_seconds then
       Printf.sprintf "Wall time: %.0f seconds" duration_seconds
     else Printf.sprintf "Wall time: %.1f seconds" duration_seconds);
  if total_lines <> Trunc.count_lines formatted_output then
    push (Printf.sprintf "Total output lines: %d" total_lines);
  push "Output:";
  push formatted_output;
  String.concat "\n" (List.rev !sections)

let format_exec_output_str output policy =
  Trunc.formatted_truncate_text (build_content_with_timeout output) policy

(* ---- multi_agent_tool.rs catalog overrides ---- *)

let multi_agent_v2_namespace_description =
  "Tools for spawning and managing sub-agents."

(* multi_agent_v2_handler parameter-override merge: catalog
   cannot enable/require environment_ids, service_tier only
   alongside model, encrypted markers retained. Operates on the
   typed schemas; returns Error reason on invalid override. *)
let merge_spawn_catalog_parameters ~handler_name ~handler_parameters
    ~catalog_parameters =
  let catalog = ref catalog_parameters in
  let handler_props =
    match handler_parameters.Spec.properties with
    | Some props -> props
    | None -> []
  in
  let catalog_props () =
    match !catalog.Spec.properties with Some props -> props | None -> []
  in
  let set_catalog_props props =
    catalog := { !catalog with properties = Some (Spec.sort_properties props) }
  in
  let result = ref (Ok ()) in
  if handler_name = "spawn_agent" && !catalog.Spec.properties <> None then begin
    (match List.assoc_opt "environment_ids" handler_props with
     | Some schema ->
         set_catalog_props
           (("environment_ids", schema)
            :: List.remove_assoc "environment_ids" (catalog_props ()))
     | None ->
         set_catalog_props
           (List.remove_assoc "environment_ids" (catalog_props ())));
    (match List.assoc_opt "service_tier" handler_props with
     | Some tier when List.mem_assoc "model" (catalog_props ()) ->
         if not (List.mem_assoc "service_tier" (catalog_props ())) then
           set_catalog_props (("service_tier", tier) :: catalog_props ())
     | _ -> set_catalog_props (List.remove_assoc "service_tier" (catalog_props ())));
    (match !catalog.Spec.required with
     | Some required ->
         let kept =
           List.filter
             (fun name ->
               name <> "environment_ids"
               && (name <> "service_tier"
                   || List.mem_assoc name (catalog_props ())))
             required
         in
         catalog := { !catalog with required = Some kept }
     | None -> ())
  end;
  List.iter
    (fun (name, schema) ->
      if schema.Spec.encrypted = Some true then
        match List.assoc_opt name (catalog_props ()) with
        | Some property ->
            set_catalog_props
              ((name, { property with encrypted = Some true })
               :: List.remove_assoc name (catalog_props ()))
        | None -> result := Error "schema omits an encrypted parameter")
    handler_props;
  match !result with Ok () -> Ok !catalog | Error e -> Error e

(* MultiAgentV2ToolOverrides spec shaping. *)
let apply_multi_agent_v2_overrides ~namespace ~description_override
    ~parameters_override spec =
  let spec =
    match spec with
    | Spec.Function tool ->
        let tool =
          match description_override with
          | Some description -> { tool with Spec.description }
          | None -> tool
        in
        let tool =
          match parameters_override with
          | Some parameters -> { tool with parameters }
          | None -> tool
        in
        Spec.Function tool
    | other -> other
  in
  match (namespace, spec) with
  | Some namespace, Spec.Function tool ->
      Spec.Namespace
        {
          Spec.name = namespace;
          description = multi_agent_v2_namespace_description;
          tools = [ Spec.Namespace_function tool ];
        }
  | _, spec -> spec

(* ---- tool_output.rs JsonToolOutput + code-mode conversion ---- *)

type json_tool_output = {
  value : Json.t;
  success : bool option;
  contains_external_context : bool;
}

let json_tool_output value =
  { value; success = Some true; contains_external_context = false }

let json_tool_output_with_success value success =
  { value; success; contains_external_context = false }

let json_tool_output_with_external_context output =
  { output with contains_external_context = true }

let json_tool_output_log output = Json.to_string output.value

let json_tool_output_success output =
  match output.success with Some s -> s | None -> true

(* to_response_item shape: custom payload -> custom_tool_call_output. *)
type tool_output_item =
  | Function_call_output of {
      call_id : string;
      body_text : string;
      success : bool option;
    }
  | Custom_tool_call_output of {
      call_id : string;
      name : string option;
      body_text : string;
      success : bool option;
    }
  | Tool_search_output of { call_id : string; tools : Json.t list }
  | Mcp_tool_call_output of { call_id : string; output : Json.t }
  | Message_output of { content_items : Json.t list }

let json_tool_output_to_item output ~call_id ~is_custom_payload =
  if is_custom_payload then
    Custom_tool_call_output
      {
        call_id;
        name = None;
        body_text = Json.to_string output.value;
        success = output.success;
      }
  else
    Function_call_output
      {
        call_id;
        body_text = Json.to_string output.value;
        success = output.success;
      }

(* MCP result -> code-mode: strip private _meta. *)
let mcp_result_code_mode_value result =
  match result with
  | Json.Object fields ->
      Json.Object (List.filter (fun (k, _) -> k <> "_meta") fields)
  | other -> other

(* content_items_to_code_mode_result over wire-shaped items. *)
let content_items_to_code_mode_text items =
  items
  |> List.filter_map (fun item ->
         let text_field name =
           match Json.member name item with
           | Some (Json.String s) when String.trim s <> "" -> Some s
           | _ -> None
         in
         match Json.member "type" item with
         | Some (Json.String ("input_text" | "output_text")) ->
             text_field "text"
         | Some (Json.String "input_image") -> (
             match text_field "image_url" with
             | Some _ as v -> v
             | None -> text_field "file_id")
         | Some (Json.String "input_audio") -> (
             match text_field "audio_url" with
             | Some _ as v -> v
             | None -> text_field "file_id")
         | _ -> None)
  |> String.concat "\n"

let response_item_to_code_mode_value = function
  | Message_output { content_items } ->
      Json.String (content_items_to_code_mode_text content_items)
  | Function_call_output { body_text; _ }
  | Custom_tool_call_output { body_text; _ } ->
      Json.String body_text
  | Tool_search_output { tools; _ } -> Json.Array tools
  | Mcp_tool_call_output { output; _ } -> output

(* ---- response_history.rs (generic over item views) ---- *)

type history_item_view = {
  is_user_message : bool;
  is_assistant_message : bool;
  output_texts : string list;
}

(* retain_tail_from_last_n_user_messages: indices kept. *)
let retain_tail_indices ~is_user_message ~count user_message_count =
  if user_message_count = 0 then []
  else
    let latest = ref None in
    List.iteri
      (fun i is_user -> if is_user then latest := Some i)
      is_user_message;
    match !latest with
    | None -> []
    | Some latest_idx ->
        let user_indices =
          is_user_message
          |> List.mapi (fun i is_user -> (i, is_user))
          |> List.filter (fun (i, is_user) -> is_user && i <= latest_idx)
          |> List.map fst
        in
        let retained_users =
          let n = List.length user_indices in
          List.filteri (fun i _ -> i >= n - user_message_count) user_indices
        in
        let earliest =
          match retained_users with [] -> latest_idx | first :: _ -> first
        in
        List.init (latest_idx - earliest + 1) (fun i -> earliest + i)
        |> fun indices -> if count = 0 then [] else indices

(* truncate_assistant_output_text_to_token_budget over text
   lists: returns per-item kept texts (None = item dropped). *)
let truncate_assistant_texts_to_budget ~max_tokens items =
  let remaining = ref max_tokens in
  List.map
    (fun (is_assistant, texts) ->
      if not is_assistant then Some texts
      else
        let kept =
          List.filter_map
            (fun text ->
              if !remaining = 0 then None
              else
                let token_count = Trunc.approx_token_count text in
                if token_count <= !remaining then begin
                  remaining := !remaining - token_count;
                  Some text
                end
                else begin
                  let truncated =
                    Trunc.truncate_text text (Trunc.Tokens !remaining)
                  in
                  remaining := 0;
                  Some truncated
                end)
            texts
        in
        if kept = [] && texts <> [] then None else Some kept)
    items

(* ---- code_mode/output.rs header ---- *)

let code_mode_output_header ~status ~wall_time_seconds =
  let wall_time_seconds =
    Float.round (wall_time_seconds *. 10.0) /. 10.0
  in
  Printf.sprintf "%s\nWall time %.1f seconds\nOutput:\n" status
    wall_time_seconds

let code_mode_output_header_with_overhead ~status ~handler_duration_ms
    ~host_duration_seconds =
  let total_seconds = float_of_int handler_duration_ms /. 1000.0 in
  let overhead_seconds = total_seconds -. host_duration_seconds in
  Printf.sprintf
    "%s\nWall time %.3f seconds (code-mode %.3f seconds; overhead %.3f \
     seconds)\nOutput:\n"
    status total_seconds host_duration_seconds overhead_seconds

(* ---- code_mode/response_adapter.rs ---- *)

type code_mode_content_item =
  | Cm_input_text of { text : string }
  | Cm_input_image of { image_url : string; detail : string option }
  | Cm_input_audio of { audio_url : string }

let default_image_detail = "high"

let into_protocol_content_item = function
  | Cm_input_text { text } ->
      Json.Object
        [ ("type", Json.String "input_text"); ("text", Json.String text) ]
  | Cm_input_image { image_url; detail } ->
      Json.Object
        [
          ("type", Json.String "input_image");
          ("image_url", Json.String image_url);
          ( "detail",
            Json.String
              (match detail with Some d -> d | None -> default_image_detail) );
        ]
  | Cm_input_audio { audio_url } ->
      Json.Object
        [
          ("type", Json.String "input_audio");
          ("audio_url", Json.String audio_url);
        ]

(* ---- code_mode/telemetry.rs shapes ---- *)

type code_mode_tool_call_status =
  | Cm_completed
  | Cm_failed
  | Cm_interrupted

let code_mode_finish_outcome success =
  if success then (Cm_completed, "completed") else (Cm_failed, "failed")

type dispatch_interruption = Cancelled | Cell_closed | Abandoned

let dispatch_interruption_outcome = function
  | Cancelled -> "cancelled"
  | Cell_closed -> "cell_closed"
  | Abandoned -> "abandoned"

let nested_dispatch_interrupted_event = "codex.code_mode.nested_tool_dispatch_interrupted"
let code_mode_host_timing_event = "codex.code_mode.host_timing"
