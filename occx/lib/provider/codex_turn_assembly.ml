(* Provider/session wiring semantics: turn request assembly.
   Upstream: core/src/client.rs (build_responses_request,
   build_reasoning, prompt_cache_key, client_metadata wiring,
   guardian metadata, uses_codex_backend), core/src/
   client_common.rs (Prompt, normalize_image_details,
   service_tier_for_request, sampling_output),
   core/src/responses_metadata.rs (client_metadata keys),
   core/src/session/context_window.rs (token status),
   core/src/session/turn.rs (compaction trigger decisions),
   core/src/compact.rs (summary/history assembly),
   prompts/src/{model_instructions,update_plan_instructions,
   compact}.rs, protocol openai_models reasoning_effort.rs.
   Input items are raw JSON (protocol ResponseItem); transforms
   below are the request-copy projections upstream applies.
   Reuse: ococ lib/provider_responses.ml + lib/responses_ws.ml
   are the mechanism reference (request shaping / WS framing via
   sqrequest); every semantic rule here is codex-transcribed,
   no opencode names or defaults carried. *)

module J = Codex_json
module M = Codex_models
module R = Codex_responses
module Info = Codex_provider_info

(* ---------- Personality (protocol config_types.rs) ----------
   Compatibility only at this baseline: the catalog field
   supports_personality is retained for preset consumers and
   personality selection no longer changes instructions; the
   model instructions_template is literal text (a
   "{{ personality }}" placeholder is NOT substituted). *)

type personality = Personality_none | Friendly | Pragmatic

let personality_to_string = function
  | Personality_none -> "none"
  | Friendly -> "friendly"
  | Pragmatic -> "pragmatic"

let personality_of_string = function
  | "none" -> Some Personality_none
  | "friendly" -> Some Friendly
  | "pragmatic" -> Some Pragmatic
  | _ -> None

(* render_model_instructions with its missing-template warning
   surfaced as data (prompts/model_instructions.rs). *)
let render_model_instructions_with_warning (model : M.model_info) =
  match M.instructions_template model with
  | Some template -> (template, None)
  | None ->
      ( "",
        Some
          (Printf.sprintf
             "Model has no instruction template; returning empty \
              instructions. (model=%s)"
             model.slug) )

(* get_prompt_base_instructions gate: update-plan guidance is
   stripped only for model-provenance instructions when the
   feature is off and no explicit catalog is configured. *)
type base_instructions_provenance = Provenance_model | Provenance_other

let prompt_base_instructions ~update_plan_enabled ~has_model_catalog
    ~provenance ~text =
  if
    (not update_plan_enabled)
    && (not has_model_catalog)
    && provenance = Some Provenance_model
  then `Strip_update_plan text
  else `Verbatim text

(* without_update_plan_instructions
   (prompts/update_plan_instructions.rs): purely omits
   checklist-tool guidance sections/lines. *)
let without_update_plan_instructions instructions =
  let split_inclusive s =
    let rec go start acc =
      match String.index_from_opt s start '\n' with
      | None ->
          if start < String.length s then
            List.rev (String.sub s start (String.length s - start) :: acc)
          else List.rev acc
      | Some i ->
          go (i + 1) (String.sub s start (i - start + 1) :: acc)
    in
    go 0 []
  in
  let lines = Array.of_list (split_inclusive instructions) in
  let n = Array.length lines in
  let trim_end s =
    let rec go i =
      if i > 0 && (s.[i - 1] = ' ' || s.[i - 1] = '\t' || s.[i - 1] = '\n'
                   || s.[i - 1] = '\r')
      then go (i - 1)
      else i
    in
    String.sub s 0 (go (String.length s))
  in
  let starts prefix s =
    String.length s >= String.length prefix
    && String.sub s 0 (String.length prefix) = prefix
  in
  let buf = Buffer.create (String.length instructions) in
  let index = ref 0 in
  while !index < n do
    let line = trim_end lines.(!index) in
    let section_heading =
      List.mem line
        [
          "## Planning";
          "## `update_plan`";
          "## Plan tool";
          "## Plan Mode vs update_plan tool";
        ]
    in
    let handled = ref false in
    if section_heading then begin
      let rec find_end i =
        if i >= n then n
        else if starts "# " lines.(i) || starts "## " lines.(i) then i
        else find_end (i + 1)
      in
      let section_end = find_end (!index + 1) in
      let is_checklist_section =
        line <> "## Planning"
        ||
        let rec any i =
          i < section_end
          && (starts "You have access to an `update_plan` tool" lines.(i)
              || starts "When `update_plan` is available, follow this section"
                   lines.(i)
              || any (i + 1))
        in
        any !index
      in
      if is_checklist_section then begin
        index := section_end;
        handled := true
      end
    end;
    if not !handled then begin
      if
        line = "Progress visibility:"
        && !index + 1 < n
        && starts "If update_plan is available" lines.(!index + 1)
      then begin
        index := !index + 2;
        if !index < n && trim_end lines.(!index) = "" then
          index := !index + 1
      end
      else if
        starts "- Use the plan tool " line
        || starts "- If you create a checklist or task list," line
      then begin
        index := !index + 1;
        while
          !index < n
          && (starts " " lines.(!index) || starts "\t" lines.(!index))
        do
          index := !index + 1
        done
      end
      else begin
        Buffer.add_string buf lines.(!index);
        index := !index + 1
      end
    end
  done;
  Buffer.contents buf

(* ---------- Prompt (client_common.rs) ---------- *)

type prompt = {
  input : J.t list;
  tools : J.t list;
  parallel_tool_calls : bool;
  base_instructions : string;
  output_schema : J.t option;
  output_schema_strict : bool;
  prompt_cache_ttl : R.prompt_cache_ttl option;
  cyber_access_program : string option;
}

let default_prompt =
  {
    input = [];
    tools = [];
    parallel_tool_calls = false;
    base_instructions = "";
    output_schema = None;
    output_schema_strict = true;
    prompt_cache_ttl = None;
    cyber_access_program = None;
  }

(* ---------- JSON item helpers ---------- *)

let item_type item = J.get_string "type" item

let map_fields f = function
  | J.Obj fields -> J.obj (f fields)
  | other -> other

let remove_field name fields = List.remove_assoc name fields

let set_field name value fields =
  (name, value) :: List.remove_assoc name fields

(* normalize_image_detail: Responses Lite drops detail;
   "original" downgrades to the default ("high") when the model
   does not support it. DEFAULT_IMAGE_DETAIL = High. *)
let default_image_detail = "high"

let normalize_image_detail (model : M.model_info) detail =
  if model.use_responses_lite then None
  else if detail = Some "original" && not model.supports_image_detail_original
  then Some default_image_detail
  else detail

let normalize_content_image_details model content =
  List.map
    (fun part ->
      if J.get_string "type" part = Some "input_image" then
        map_fields
          (fun fields ->
            match
              normalize_image_detail model (J.get_string "detail" part)
            with
            | Some detail -> set_field "detail" (J.str detail) fields
            | None -> remove_field "detail" fields)
          part
      else part)
    content

(* get_formatted_input_for_request: image details in message
   content and in function/custom tool call outputs. *)
let formatted_input_for_request (model : M.model_info) input =
  List.map
    (fun item ->
      match item_type item with
      | Some "message" -> (
          match J.get_list "content" item with
          | Some content ->
              map_fields
                (fun fields ->
                  set_field "content"
                    (J.arr (normalize_content_image_details model content))
                    fields)
                item
          | None -> item)
      | Some ("function_call_output" | "custom_tool_call_output") -> (
          match J.get "output" item with
          | Some (J.Arr content) ->
              map_fields
                (fun fields ->
                  set_field "output"
                    (J.arr (normalize_content_image_details model content))
                    fields)
                item
          | _ -> item)
      | _ -> item)
    input

(* ---------- service tier (client_common + openai_models) ---------- *)

let service_tier_default_request_value = "default"
let service_tier_fast_request_value = "priority"
let service_tier_flex_request_value = "flex"

let service_tier_of_request_value = function
  | "fast" | "priority" -> Some `Fast
  | "flex" -> Some `Flex
  | _ -> None

(* Flex is an API request option even when unadvertised. *)
let model_supports_service_tier (model : M.model_info) tier =
  tier = service_tier_flex_request_value
  || List.exists
       (fun (t : M.model_service_tier) -> t.id = tier)
       model.service_tiers

let model_service_tier_for_request (model : M.model_info) = function
  | Some tier
    when tier <> service_tier_default_request_value
         && model_supports_service_tier model tier ->
      Some tier
  | _ -> None

(* Bedrock requires an advertised tier, even for Flex. *)
let provider_allows_service_tier (provider : Info.t) (model : M.model_info)
    tier =
  (not (Info.is_amazon_bedrock provider))
  || List.exists (fun (t : M.model_service_tier) -> t.id = tier)
       model.service_tiers

let service_tier_for_request provider model tier =
  match model_service_tier_for_request model tier with
  | Some tier when provider_allows_service_tier provider model tier ->
      Some tier
  | _ -> None

(* ---------- reasoning (build_reasoning + reasoning_effort.rs) ---------- *)

let resolve_reasoning_effort (model : M.model_info) effort =
  match effort with
  | M.Ultra ->
      let from_multi_agent =
        match model.multi_agent_reasoning_effort with
        | Some e
          when e <> M.Ultra
               && List.exists
                    (fun (p : M.reasoning_effort_preset) -> p.effort = e)
                    model.supported_reasoning_levels ->
            Some e
        | _ -> None
      in
      (match from_multi_agent with
      | Some e -> e
      | None -> (
          let has_max =
            List.exists
              (fun (p : M.reasoning_effort_preset) -> p.effort = M.Max)
              model.supported_reasoning_levels
          in
          if has_max then M.Max
          else
            match
              List.find_opt
                (fun (p : M.reasoning_effort_preset) -> p.effort <> M.Ultra)
                (List.rev model.supported_reasoning_levels)
            with
            | Some p -> p.effort
            | None -> M.Medium))
  | M.Persistent -> M.Custom "disabled"
  | effort -> effort

(* summary only when provider + model support it and the config
   summary is not None; context AllTurns only under Responses
   Lite (otherwise omitted = server default current_turn). *)
let build_reasoning ~provider_reasoning_summaries (model : M.model_info)
    ~effort ~summary =
  {
    R.effort =
      Option.map (resolve_reasoning_effort model)
        (match effort with
        | Some _ as e -> e
        | None -> model.default_reasoning_level);
    summary =
      (if
         provider_reasoning_summaries
         && model.supports_reasoning_summary_parameter
         && summary <> M.Summary_none
       then Some summary
       else None);
    context =
      (if model.use_responses_lite then Some R.All_turns else None);
  }

let reasoning_effort_override_enabled ~state_enabled (provider : Info.t)
    (model : M.model_info) =
  state_enabled && Info.is_openai provider
  && model.supports_reasoning_effort_updates

(* ---------- request-copy item projections (models.rs) ---------- *)

let metadata_passthrough_field = "internal_chat_message_metadata_passthrough"

(* Item kinds carrying internal_chat_message_metadata_passthrough. *)
let carries_metadata_passthrough = function
  | Some
      ( "message" | "agent_message" | "reasoning" | "local_shell_call"
      | "function_call" | "tool_search_call" | "function_call_output"
      | "custom_tool_call" | "custom_tool_call_output"
      | "tool_search_output" | "web_search_call" | "image_generation_call"
      | "compaction" | "context_compaction" ) ->
      true
  | _ -> false

let clear_internal_chat_message_metadata_passthrough item =
  if carries_metadata_passthrough (item_type item) then
    map_fields (remove_field metadata_passthrough_field) item
  else item

(* Removes one sub-field of the passthrough metadata; when the
   metadata becomes default (empty) the whole field is removed.
   clear_content_item_metadata drops content_item_metadata;
   clear_content_item_kinds also drops content_item_kinds. *)
let clear_passthrough_subfields names item =
  if not (carries_metadata_passthrough (item_type item)) then item
  else
    match J.get metadata_passthrough_field item with
    | Some (J.Obj fields) ->
        let fields =
          List.fold_left
            (fun acc name -> List.remove_assoc name acc)
            fields names
        in
        map_fields
          (fun item_fields ->
            if fields = [] then
              remove_field metadata_passthrough_field item_fields
            else
              set_field metadata_passthrough_field (J.obj fields)
                item_fields)
          item
    | _ -> item

let clear_content_item_metadata item =
  clear_passthrough_subfields [ "content_item_metadata" ] item

let clear_content_item_kinds item =
  clear_passthrough_subfields
    [ "content_item_kinds"; "content_item_metadata" ]
    item

(* clear_encrypted_content: top-level field on the kinds that
   carry it; compaction clears to "" (String field), the
   output/additional-tools/configuration kinds are untouched.
   Callers in build_responses_request skip reasoning/compaction/
   context_compaction entirely for non-OpenAI providers. *)
let clear_encrypted_content item =
  match item_type item with
  | Some
      ( "message" | "reasoning" | "local_shell_call" | "function_call"
      | "tool_search_call" | "custom_tool_call" | "web_search_call"
      | "image_generation_call" | "context_compaction" ) ->
      map_fields (remove_field "encrypted_content") item
  | Some "compaction" ->
      map_fields
        (fun fields ->
          if List.mem_assoc "encrypted_content" fields then
            set_field "encrypted_content" (J.str "") fields
          else fields)
        item
  | _ -> item

let clear_encrypted_function_args item =
  if item_type item = Some "function_call" then
    map_fields (remove_field "encrypted_function_args") item
  else item

(* Tool-result metadata/id clearing for non-internal requests
   (clear_tool_result_metadata / clear_tool_result_ids). *)
let clear_tool_result_metadata item =
  clear_passthrough_subfields [ "tool_result_metadata" ] item

let clear_tool_result_ids item =
  match item_type item with
  | Some ("function_call_output" | "custom_tool_call_output") ->
      map_fields (remove_field "id") item
  | _ -> item

(* prepare_response_items_for_request: a bare reserved-prefix or
   opaque id is dropped; content item kinds cleared unless the
   feature is on. Id allocation/prefix rules live in protocol;
   [id_is_prefixed] is the caller's predicate. *)
let prepare_response_items_for_request ~content_item_kinds_enabled
    ~id_is_prefixed input =
  List.map
    (fun item ->
      let item =
        match J.get_string "id" item with
        | Some id when not (id_is_prefixed id) ->
            map_fields (remove_field "id") item
        | _ -> item
      in
      if content_item_kinds_enabled then item
      else clear_content_item_kinds item)
    input

(* ConfigurationUpdate handling: filtered out when reasoning
   effort overrides are disabled; otherwise consecutive updates
   dedup keeping the latest (dedup_by swap semantics). *)
let is_configuration_update item =
  item_type item = Some "configuration_update"

let filter_configuration_updates input =
  List.filter (fun item -> not (is_configuration_update item)) input

let dedup_configuration_updates input =
  let rec go acc = function
    | [] -> List.rev acc
    | item :: rest -> (
        match acc with
        | prev :: acc_rest
          when is_configuration_update item
               && is_configuration_update prev ->
            (* keep latest at the earlier position *)
            go (item :: acc_rest) rest
        | _ -> go (item :: acc) rest)
  in
  go [] input

(* ---------- client_metadata (responses_metadata.rs) ---------- *)

type responses_metadata = {
  installation_id : string;
  session_id : string;
  thread_id : string;
  window_id : string;
  turn_id : string option;
  subagent_header : string option;
  parent_thread_id : string option;
  parent_turn_id : string option;
  root_turn_id : string option;
  turn_metadata_json : string option;
  request_kind : string option;
  client_session : string option;
}

let client_metadata (md : responses_metadata) ~originator =
  let fields =
    [
      ("x-codex-installation-id", md.installation_id);
      ("originator", originator);
      ("session_id", md.session_id);
      ("thread_id", md.thread_id);
      ("x-codex-window-id", md.window_id);
    ]
  in
  let add name = function
    | Some value -> [ (name, value) ]
    | None -> []
  in
  fields @ add "turn_id" md.turn_id
  @ add "x-openai-subagent" md.subagent_header
  @ add "x-codex-parent-thread-id" md.parent_thread_id
  @ add "parent_turn_id" md.parent_turn_id
  @ add "root_turn_id" md.root_turn_id
  @ add "x-codex-turn-metadata" md.turn_metadata_json

let client_session_virtual_header = "ws_request_header_oai_client_session"
let ws_responses_lite_metadata_key = "ws_request_header_x_openai_internal_codex_responses_lite"

(* build_ws_client_metadata: Turn requests on an allowed route
   carry the client session; Responses Lite adds its marker. *)
let build_ws_client_metadata (md : responses_metadata) ~originator
    ~use_responses_lite ~session_attribution_route_allowed =
  let fields = client_metadata md ~originator in
  let fields =
    if
      md.request_kind = Some "turn"
      && session_attribution_route_allowed
    then
      match md.client_session with
      | Some session -> fields @ [ (client_session_virtual_header, session) ]
      | None -> fields
    else fields
  in
  if use_responses_lite then
    fields @ [ (ws_responses_lite_metadata_key, "true") ]
  else fields

(* ---------- prompt cache key policy ---------- *)

type prompt_cache_key_policy =
  | Session_derived
  | Custom_cache_key of string
  | Omit_cache_key

(* session_derived_cache_key: override wins; internal sessions
   key on "source:parent_thread_id"; else the session id. *)
let session_derived_cache_key ~session_id_override ~internal_source
    ~parent_thread_id ~session_id =
  match session_id_override with
  | Some id -> id
  | None -> (
      match (internal_source, parent_thread_id) with
      | Some source, Some parent -> source ^ ":" ^ parent
      | _ -> session_id)

let prompt_cache_key policy ~session_id_override ~internal_source
    ~parent_thread_id ~session_id =
  match policy with
  | Session_derived ->
      Some
        (session_derived_cache_key ~session_id_override ~internal_source
           ~parent_thread_id ~session_id)
  | Custom_cache_key key -> Some key
  | Omit_cache_key -> None

(* ---------- uses_codex_backend / guardian metadata ---------- *)

let uses_codex_backend ~auth_uses_codex_backend (provider : Info.t) =
  auth_uses_codex_backend && Info.is_openai provider
  && provider.requires_openai_auth && provider.env_key = None
  && provider.experimental_bearer_token = None && provider.auth = None
  && provider.aws = None

(* set_guardian_metadata: stale keys are removed first; a
   guardian reviewer gets parent_response_id; a basic ChatGPT
   session on the codex backend requests guardian credits. *)
let set_guardian_metadata metadata ~guardian_reviewer ~parent_response_id
    ~basic_session_source ~chatgpt_auth ~uses_backend =
  let metadata =
    List.remove_assoc "guardian_credits_requested"
      (List.remove_assoc "parent_response_id" metadata)
  in
  if guardian_reviewer then
    match parent_response_id with
    | Some id -> metadata @ [ ("parent_response_id", id) ]
    | None -> metadata
  else if (not basic_session_source) && chatgpt_auth && uses_backend then
    metadata @ [ ("guardian_credits_requested", "true") ]
  else metadata

(* responses_headers selection: configured headers apply only
   for the matching model on the codex backend. *)
let select_responses_headers ~configured ~model ~uses_backend =
  match configured with
  | Some (configured_model, headers)
    when configured_model = model && uses_backend ->
      headers
  | _ -> []

(* ---------- build_responses_request (client.rs) ---------- *)

type turn_request_inputs = {
  provider : Info.t;
  provider_reasoning_summaries : bool;
  reasoning_effort_override_state : bool;
  concurrent_reasoning_summaries_enabled : bool;
  output_token_replay_enabled : bool;
  model_verbosity : M.verbosity option;
  include_internal : bool;
  captures_result_bodies : bool;
  prompt_cache_key : string option;
  (* guardian replay tool declaration (raw JSON) when replaying *)
  guardian_replay_tool : J.t option;
  (* additional_tools / base-instructions item ids, content
     addressed upstream (request_ids.id_by_content) *)
  additional_tools_id : string option;
  base_instructions_id : string option;
}

type turn_request_result = {
  request : R.request;
  warnings : string list;
}

let additional_tools_item ~id ~tools =
  let fields =
    [ ("type", J.str "additional_tools"); ("role", J.str "developer") ]
  in
  let fields =
    match id with
    | Some id -> fields @ [ ("id", J.str id) ]
    | None -> fields
  in
  J.obj (fields @ [ ("tools", J.arr tools) ])

let has_additional_tools input =
  List.exists (fun item -> item_type item = Some "additional_tools") input

(* build_responses_request_base. [tools_json] is the already
   shaped tool array (create_tools_*_for_responses_api output);
   under Responses Lite / guardian replay it moves into an
   additional_tools developer item and the top-level tools
   field carries only the replay declaration (or is absent). *)
let build_responses_request_base (inputs : turn_request_inputs)
    (prompt : prompt) (model : M.model_info) ~effort ~summary
    ~service_tier =
  let provider = inputs.provider in
  let is_openai = Info.is_openai provider in
  if inputs.guardian_replay_tool <> None && not is_openai then
    Error "Encrypted MCP review requires OpenAI Responses"
  else
    let input = formatted_input_for_request model prompt.input in
    let input =
      if
        reasoning_effort_override_enabled
          ~state_enabled:inputs.reasoning_effort_override_state provider
          model
      then dedup_configuration_updates input
      else filter_configuration_updates input
    in
    let prefix = ref [] in
    let tools =
      if model.use_responses_lite || inputs.guardian_replay_tool <> None
      then begin
        let needs_activation =
          inputs.guardian_replay_tool <> None
          && not (has_additional_tools input)
        in
        if prompt.tools <> [] || needs_activation then
          prefix :=
            !prefix
            @ [
                additional_tools_item ~id:inputs.additional_tools_id
                  ~tools:prompt.tools;
              ];
        inputs.guardian_replay_tool
      end
      else Some (J.arr prompt.tools)
    in
    if prompt.base_instructions <> "" then begin
      let item = R.developer_message prompt.base_instructions in
      let item =
        match inputs.base_instructions_id with
        | Some id ->
            map_fields (fun fields -> set_field "id" (J.str id) fields) item
        | None -> item
      in
      prefix := !prefix @ [ item ]
    end;
    let input = !prefix @ input in
    let input =
      if model.use_responses_lite then input
      else List.map clear_content_item_metadata input
    in
    let input =
      if is_openai then input
      else
        List.map
          (fun item ->
            let item =
              clear_internal_chat_message_metadata_passthrough item
            in
            let item =
              match item_type item with
              | Some ("reasoning" | "compaction" | "context_compaction") ->
                  item
              | _ -> clear_encrypted_content item
            in
            clear_encrypted_function_args item)
          input
    in
    let reasoning =
      build_reasoning
        ~provider_reasoning_summaries:inputs.provider_reasoning_summaries
        model ~effort ~summary
    in
    let stream_options =
      if
        inputs.concurrent_reasoning_summaries_enabled && is_openai
        && reasoning.R.summary <> None
      then Some "sequential_cutoff"
      else None
    in
    let include_ =
      [ "reasoning.encrypted_content" ]
      @
      if inputs.output_token_replay_enabled && is_openai then
        [ "output.encrypted_content" ]
      else []
    in
    let warnings = ref [] in
    let verbosity =
      if model.support_verbosity then
        match inputs.model_verbosity with
        | Some _ as v -> v
        | None -> model.default_verbosity
      else begin
        if inputs.model_verbosity <> None then
          warnings :=
            Printf.sprintf
              "model_verbosity is set but ignored as the model does not \
               support verbosity: %s"
              model.slug
            :: !warnings;
        None
      end
    in
    let text =
      R.create_text_param_for_request ~verbosity
        ~output_schema:prompt.output_schema
        ~output_schema_strict:prompt.output_schema_strict
    in
    let service_tier = service_tier_for_request provider model service_tier in
    let input =
      if inputs.include_internal then input
      else
        List.map
          (fun item ->
            let item = clear_tool_result_metadata item in
            if inputs.captures_result_bodies then
              clear_tool_result_ids item
            else item)
          input
    in
    Ok
      {
        request =
          {
            R.model = model.slug;
            stream = true;
            service_tier;
            input;
            tools;
            tool_choice = "auto";
            parallel_tool_calls =
              prompt.parallel_tool_calls && not model.use_responses_lite;
            reasoning = Some reasoning;
            store = false;
            stream_options_reasoning_summary_delivery = stream_options;
            include_;
            prompt_cache_key = inputs.prompt_cache_key;
            prompt_cache_ttl = prompt.prompt_cache_ttl;
            text;
            client_metadata = None;
            access_programs =
              Option.map
                (fun cyber -> { R.cyber })
                prompt.cyber_access_program;
            request_country = R.Country_omitted;
          };
        warnings = List.rev !warnings;
      }

(* build_responses_request: base + client_metadata. *)
let build_responses_request inputs prompt model ~effort ~summary
    ~service_tier ~metadata ~originator =
  match
    build_responses_request_base inputs prompt model ~effort ~summary
      ~service_tier
  with
  | Error _ as e -> e
  | Ok result ->
      Ok
        {
          result with
          request =
            {
              result.request with
              R.client_metadata =
                Some (client_metadata metadata ~originator);
            };
        }

(* WebSocket warmup/continuation shaping (client.rs stream):
   warmup is generate=false; a continuation sends only the
   incremental items with previous_response_id. *)
type ws_continuation = {
  previous_response_id : string option;
  incremental_input : J.t list option;
  from_untraced_warmup : bool;
}

let ws_request_json (request : R.request) ~warmup ~continuation =
  let request =
    match continuation with
    | Some { incremental_input = Some items; _ } ->
        { request with R.input = items }
    | _ -> request
  in
  R.ws_request_to_json
    ?previous_response_id:
      (match continuation with
      | Some c -> c.previous_response_id
      | None -> None)
    ?generate:(if warmup then Some false else None)
    request

(* responses_websocket_enabled: provider capability and no
   session fallback recorded. *)
let responses_websocket_enabled (provider : Info.t) ~fallback_recorded =
  provider.supports_websockets && not fallback_recorded

(* ---------- sampling_output (client_common.rs) ---------- *)

type sampling_output = Sampling_status | Sampling_provisional | Sampling_accepted

let response_item_records_turn_ttft item =
  (* turn_timing::response_item_records_turn_ttft *)
  let any_text name =
    match J.get_list name item with
    | Some entries ->
        List.exists
          (fun entry ->
            Option.value (J.get_string "text" entry) ~default:"" <> "")
          entries
    | None -> false
  in
  match item_type item with
  | Some "message" ->
      (match J.get_list "content" item with
      | Some parts ->
          List.exists
            (fun part ->
              J.get_string "type" part = Some "output_text"
              && Option.value (J.get_string "text" part) ~default:"" <> "")
            parts
      | None -> false)
  | Some "reasoning" -> any_text "summary" || any_text "content"
  | Some
      ( "local_shell_call" | "function_call" | "custom_tool_call"
      | "tool_search_call" | "web_search_call" | "image_generation_call"
      | "compaction" | "context_compaction" ) ->
      true
  | _ -> false

let sampling_output (event : Codex_sse.response_event) =
  let open Codex_sse in
  match event with
  | Server_model _ | Model_verifications _ | Safety_buffering _
  | Server_reasoning_included _ | Rate_limits _ | Models_etag _
  | Model_etag _ ->
      Sampling_status
  | Created _ | Turn_moderation_metadata _ | Guardian_assessment _
  | Reasoning_summary_part_added _ ->
      Sampling_provisional
  | Completed _ | Output_item_done _ -> Sampling_accepted
  | Output_item_added item ->
      let accepted =
        match item_type item with
        | Some "function_call" ->
            Option.value (J.get_string "arguments" item) ~default:"" <> ""
        | Some "custom_tool_call" ->
            Option.value (J.get_string "input" item) ~default:"" <> ""
        | _ -> response_item_records_turn_ttft item
      in
      if accepted then Sampling_accepted else Sampling_provisional
  | Output_text_delta delta
  | Tool_call_input_delta { delta; _ }
  | Reasoning_summary_delta { delta; _ }
  | Reasoning_content_delta { delta; _ } ->
      if delta <> "" then Sampling_accepted else Sampling_provisional
  | Reasoning_summary_done { text; _ } ->
      if text <> "" then Sampling_accepted else Sampling_provisional

(* ---------- compaction trigger semantics ----------
   session/context_window.rs + session/turn.rs + compact.rs.
   Token counts are i64; arithmetic saturates as upstream. *)

let sat_add a b =
  let r = Int64.add a b in
  if b > 0L && r < a then Int64.max_int
  else if b < 0L && r > a then Int64.min_int
  else r

let sat_sub a b =
  let r = Int64.sub a b in
  if b < 0L && r < a then Int64.max_int
  else if b > 0L && r > a then Int64.min_int
  else r

let sat_mul a b =
  if a = 0L || b = 0L then 0L
  else
    let r = Int64.mul a b in
    if Int64.div r a <> b then
      if (a > 0L) = (b > 0L) then Int64.max_int else Int64.min_int
    else r

type auto_compact_token_limit_scope = Scope_total | Scope_body_after_prefix

type pending_input_policy =
  | Pending_ignore
  | Pending_full_window_only
  | Pending_full_window_and_scope of { buffered_limit : int64 }

type context_window_token_status = {
  active_context_tokens : int64;
  auto_compact_scope_tokens : int64;
  auto_compact_scope_limit : int64 option;
  full_context_window_limit : int64 option;
  base_window_tokens_remaining : int64 option;
  auto_compact_window_prefill_tokens : int64 option;
  full_context_window_limit_reached : bool;
  token_limit_reached : bool;
  turn_end_compaction_threshold_reached : bool;
  pending_input_policy : pending_input_policy;
}

let tokens_remaining limit used =
  Option.map
    (fun limit -> max 0L (sat_sub limit used))
    limit

(* context_window_token_status_with_config, pure inputs:
   [prefill_input_tokens] is the window snapshot baseline,
   [fallback_buffer_tokens] the token-budget fallback buffer
   (0 without token budget), [can_compact_for_input] the
   history-shape gate computed by the caller. *)
let context_window_token_status (model : M.model_info) ~scope
    ~config_auto_compact_limit ~active_context_tokens
    ~prefill_input_tokens ~fallback_buffer_tokens
    ~post_turn_compact_threshold_percent ~can_compact_for_input =
  let scope_tokens, scope_limit, prefill =
    match scope with
    | Scope_total ->
        (active_context_tokens, M.auto_compact_token_limit model, None)
    | Scope_body_after_prefix ->
        let baseline =
          Option.value prefill_input_tokens ~default:active_context_tokens
        in
        let scope_limit =
          match config_auto_compact_limit with
          | Some _ as limit -> limit
          | None -> M.auto_compact_token_limit model
        in
        ( sat_sub active_context_tokens baseline,
          scope_limit,
          prefill_input_tokens )
  in
  let full_limit =
    Option.map
      (fun window ->
        Int64.div
          (sat_mul window model.effective_context_window_percent)
          100L)
      (M.resolved_context_window model)
  in
  let base_remaining =
    match
      ( tokens_remaining scope_limit scope_tokens,
        tokens_remaining full_limit active_context_tokens )
    with
    | Some a, Some b -> Some (min a b)
    | Some _ as a, None -> a
    | None, b -> b
  in
  let buffered_limit =
    Option.map (fun limit -> sat_add limit fallback_buffer_tokens) scope_limit
  in
  let full_reached =
    match full_limit with
    | Some limit -> active_context_tokens >= limit
    | None -> false
  in
  let token_limit_reached =
    (match buffered_limit with
    | Some limit -> scope_tokens >= limit
    | None -> false)
    || full_reached
  in
  let turn_end_reached =
    post_turn_compact_threshold_percent > 0L
    && (token_limit_reached
       ||
       match full_limit with
       | Some limit ->
           (* i128 comparison upstream *)
           sat_mul active_context_tokens 100L
           >= sat_mul limit post_turn_compact_threshold_percent
           || active_context_tokens >= limit
       | None -> false)
  in
  let pending_input_policy =
    match (can_compact_for_input, buffered_limit) with
    | false, _ -> Pending_ignore
    | true, None -> Pending_full_window_only
    | true, Some buffered_limit ->
        Pending_full_window_and_scope { buffered_limit }
  in
  {
    active_context_tokens;
    auto_compact_scope_tokens = scope_tokens;
    auto_compact_scope_limit = scope_limit;
    full_context_window_limit = full_limit;
    base_window_tokens_remaining = base_remaining;
    auto_compact_window_prefill_tokens = prefill;
    full_context_window_limit_reached = full_reached;
    token_limit_reached;
    turn_end_compaction_threshold_reached = turn_end_reached;
    pending_input_policy;
  }

(* can_compact_for_input history gate: non-empty history and no
   developer message / proposed_plan output since last usage. *)
let can_compact_for_input ~history_nonempty ~items_since_last_usage =
  history_nonempty
  && not
       (List.exists
          (fun item ->
            (item_type item = Some "message"
             && J.get_string "role" item = Some "developer")
            || (item_type item = Some "function_call_output"
                && J.get "call_id" item = None
                && J.get_string "name" item = Some "proposed_plan"))
          items_since_last_usage)

let input_reaches_limit status ~tokens ~already_compacted =
  let full_window_reached =
    match status.full_context_window_limit with
    | Some limit -> sat_add status.active_context_tokens tokens >= limit
    | None -> false
  in
  match status.pending_input_policy with
  | Pending_ignore -> false
  | Pending_full_window_only -> full_window_reached
  | Pending_full_window_and_scope { buffered_limit } ->
      let skip_scope =
        already_compacted
        &&
        match status.auto_compact_scope_limit with
        | Some limit -> tokens >= limit
        | None -> false
      in
      full_window_reached
      || ((not skip_scope)
          && sat_add status.auto_compact_scope_tokens tokens
             >= buffered_limit)

type compaction_reason =
  | Reason_context_limit
  | Reason_comp_hash_changed
  | Reason_model_downshift
  | Reason_manual

type compaction_phase = Phase_pre_turn | Phase_post_turn | Phase_mid_turn

type compaction_fallback =
  | Fallback_foreground
  | Fallback_before_input of int64
  | Fallback_skip

(* Pre-turn fallback decision (run_pre_sampling_compact). *)
let pre_turn_fallback status ~pending_tokens ~already_compacted
    ~sync_user_prompt_submit_hook =
  if
    pending_tokens > 0L
    && input_reaches_limit status ~tokens:pending_tokens ~already_compacted
    && not sync_user_prompt_submit_hook
  then Fallback_before_input pending_tokens
  else if status.token_limit_reached then Fallback_foreground
  else Fallback_skip

let should_run_pre_turn_compact ~fallback ~has_candidate =
  fallback <> Fallback_skip || has_candidate

(* comp_hash_changed: only when both hashes exist and differ. *)
let comp_hash_changed previous current =
  match (previous, current) with
  | Some previous, Some current -> previous <> current
  | _ -> false

(* maybe_run_previous_model_inline_compact decision. Returns the
   reason to compact with the previous model, or None. *)
let previous_model_compact_reason ~previous_model ~current_model
    ~previous_comp_hash ~current_comp_hash ~old_context_window
    ~new_context_window ~active_context_tokens ~scope
    ~new_auto_compact_limit =
  if comp_hash_changed previous_comp_hash current_comp_hash then
    Some Reason_comp_hash_changed
  else if previous_model = current_model then None
  else
    match (old_context_window, new_context_window) with
    | Some old_window, Some new_window ->
        let limit_reached =
          match scope with
          | Scope_total ->
              active_context_tokens
              > Option.value new_auto_compact_limit ~default:Int64.max_int
              || active_context_tokens >= new_window
          | Scope_body_after_prefix ->
              active_context_tokens >= new_window
        in
        if
          (not limit_reached) || previous_model = current_model
          || old_window <= new_window
        then None
        else Some Reason_model_downshift
    | _ -> None

type compaction_dispatch =
  | Dispatch_skip
  | Dispatch_token_budget_reset
  | Dispatch_remote_v2
  | Dispatch_local

(* run_auto_compact dispatch: inline gate, guardian pre-turn
   gate, token-budget reset wins over provider compaction,
   then remote v2 vs local by provider capability. The metric
   kind strings are "remote_v2" / "local". *)
let compaction_dispatch ~inline_allowed ~phase ~guardian_basic_source
    ~guardian_should_compact ~token_budget_enabled ~remote_compaction =
  if not inline_allowed then Dispatch_skip
  else if
    phase = Phase_pre_turn && guardian_basic_source
    && not guardian_should_compact
  then Dispatch_skip
  else if token_budget_enabled then Dispatch_token_budget_reset
  else
    match remote_compaction with
    | Info.V2 -> Dispatch_remote_v2
    | Info.Unsupported -> Dispatch_local

let compaction_metric_kind = function
  | Dispatch_remote_v2 -> Some "remote_v2"
  | Dispatch_local -> Some "local"
  | Dispatch_skip | Dispatch_token_budget_reset -> None

(* Auto-compaction enablement: allowed && not token-budget for
   summarization; pending user text only counts then. *)
let auto_summarization_enabled ~auto_compaction_allowed
    ~token_budget_enabled =
  auto_compaction_allowed && not token_budget_enabled

(* approx token count: ceil(bytes/4) (utils-string). *)
let approx_tokens_from_byte_count bytes =
  Int64.div (Int64.add bytes 3L) 4L

let approx_token_count text =
  approx_tokens_from_byte_count (Int64.of_int (String.length text))

(* ---------- compact prompts + history assembly ---------- *)

let summarization_prompt =
  "You are performing a CONTEXT CHECKPOINT COMPACTION. Create a handoff \
   summary for another LLM that will resume the task.\n\n\
   Include:\n\
   - Current progress and key decisions made\n\
   - Important context, constraints, or user preferences\n\
   - What remains to be done (clear next steps)\n\
   - Any critical data, examples, or references needed to continue\n\n\
   Be concise, structured, and focused on helping the next LLM seamlessly \
   continue the work.\n"

let summary_prefix =
  "Another language model started to solve this problem and produced a \
   summary of its thinking process. You also have access to the state of \
   the tools that were used by that language model. Use this to build on \
   the work that has already been done and avoid duplicating work. Here \
   is the summary produced by the other language model, use the \
   information in this summary to assist with your own analysis:"

let compact_user_message_max_tokens = 20_000L

let is_summary_message message =
  let prefix = summary_prefix ^ "\n" in
  String.length message >= String.length prefix
  && String.sub message 0 (String.length prefix) = prefix

(* Summary suffix selection: post-turn requires a non-blank
   assistant summary; other phases fall back to the last
   assistant message or empty. *)
let compaction_summary_text ~phase ~last_assistant_message =
  match phase with
  | Phase_post_turn -> (
      match last_assistant_message with
      | Some summary when String.trim summary <> "" ->
          Ok (summary_prefix ^ "\n" ^ summary)
      | _ ->
          Error
            "Post-turn compaction completed without an assistant summary")
  | _ ->
      Ok
        (summary_prefix ^ "\n"
        ^ Option.value last_assistant_message ~default:"")

let user_message_text item =
  if item_type item <> Some "message" || J.get_string "role" item <> Some "user"
  then None
  else
    match J.get_list "content" item with
    | Some parts ->
        let texts =
          List.filter_map
            (fun part ->
              if J.get_string "type" part = Some "input_text" then
                J.get_string "text" part
              else None)
            parts
        in
        Some (String.concat "" texts)
    | None -> None

let is_real_user_or_agent_message item =
  match item_type item with
  | Some "agent_message" -> (
      match J.get_list "content" item with
      | Some (first :: _) ->
          not
            (J.get_string "type" first = Some "input_text"
             &&
             match J.get_string "text" first with
             | Some text ->
                 let prefix = "Message Type: FINAL_ANSWER\n" in
                 String.length text >= String.length prefix
                 && String.sub text 0 (String.length prefix) = prefix
             | None -> false)
      | _ -> true)
  | Some "message" -> (
      match user_message_text item with
      | Some text -> not (is_summary_message text)
      | None -> false)
  | _ -> false

(* insert_initial_context_before_last_real_user_or_summary:
   prefer before the last real user/agent/retained output, else
   before the last user-or-summary, else before the last
   compaction item, else append. *)
let insert_initial_context ~is_retained_tool_output compacted_history
    initial_context =
  let indexed = List.mapi (fun i item -> (i, item)) compacted_history in
  let last_real =
    List.fold_left
      (fun acc (i, item) ->
        if is_retained_tool_output item || is_real_user_or_agent_message item
        then Some i
        else acc)
      None indexed
  in
  let last_user_or_summary =
    (* tracked only while scanning back past the real message *)
    List.fold_left
      (fun acc (i, item) ->
        match acc with
        | Some _ -> acc
        | None ->
            if
              (match last_real with
              | Some real -> i > real
              | None -> true)
              && user_message_text item <> None
            then Some i
            else None)
      None (List.rev indexed)
  in
  let last_compaction =
    List.fold_left
      (fun acc (i, item) ->
        match item_type item with
        | Some ("compaction" | "context_compaction") -> Some i
        | _ -> acc)
      None indexed
  in
  let insertion =
    match last_real with
    | Some _ as i -> i
    | None -> (
        match last_user_or_summary with
        | Some _ as i -> i
        | None -> last_compaction)
  in
  match insertion with
  | None -> compacted_history @ initial_context
  | Some index ->
      let rec splice i = function
        | [] -> initial_context
        | item :: rest ->
            if i = index then initial_context @ (item :: rest)
            else item :: splice (i + 1) rest
      in
      splice 0 compacted_history

(* build_compacted_history core: newest user messages retained
   under the token budget (summary messages excluded), then the
   summary item last; empty summary becomes the placeholder.
   Retained/pinned selection is the caller's [pinned] set of
   positions, already retained upstream. *)
let build_compacted_history ~pinned_positions ~max_tokens items summary_text =
  let selected = ref pinned_positions in
  if max_tokens > 0L then begin
    let remaining = ref max_tokens in
    let indexed = List.mapi (fun i item -> (i, item)) items in
    List.iter
      (fun (position, item) ->
        if !remaining > 0L && not (List.mem position !selected) then
          match user_message_text item with
          | Some text when not (is_summary_message text) ->
              let tokens = approx_token_count text in
              selected := position :: !selected;
              remaining :=
                if tokens >= !remaining then 0L
                else Int64.sub !remaining tokens
          | _ -> ())
      (List.rev indexed)
  end;
  let history =
    List.filter_map
      (fun (i, item) -> if List.mem i !selected then Some item else None)
      (List.mapi (fun i item -> (i, item)) items)
  in
  let summary_text =
    if summary_text = "" then "(no summary available)" else summary_text
  in
  history @ [ R.user_message summary_text ]
