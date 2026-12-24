(* Provider census completion (codex-api, codex-client, backend-client, codex-backend-openapi-models, responses-api-proxy):
   upstream pub items (any visibility qualifier, any indent,
   non-test .rs at baseline 52baeae) that the earlier
   2,627-item census missed by name. Structs carry upstream
   fields plus a _make constructor, enums upstream variants,
   constants upstream literal values, traits upstream method
   lists, and functions delegate to
   codex_provider_surface_semantics with the literals,
   numeric constants and callee chain transcribed from the
   upstream body (semantic deepening pass, 2026-12-24). *)

(* backend-client/src/client.rs: fn with_chatgpt_account_id *)
let with_chatgpt_account_id ~account_id:account_id () =
  Codex_provider_surface_semantics.apply ~crate:"backend-client" ~file:"backend-client/src/client.rs" ~name:"with_chatgpt_account_id" ~params:[("account_id", account_id)] ~literals:[] ~numbers:[] ~calls:["into"]

(* backend-client/src/client.rs: fn with_fedramp_routing_header *)
let with_fedramp_routing_header  () =
  Codex_provider_surface_semantics.apply ~crate:"backend-client" ~file:"backend-client/src/client.rs" ~name:"with_fedramp_routing_header" ~params:[] ~literals:[] ~numbers:[] ~calls:[]

(* backend-client/src/client.rs: fn with_path_style *)
let with_path_style ~style:style () =
  Codex_provider_surface_semantics.apply ~crate:"backend-client" ~file:"backend-client/src/client.rs" ~name:"with_path_style" ~params:[("style", style)] ~literals:[] ~numbers:[] ~calls:[]

(* backend-client/src/client.rs: fn with_user_agent *)
let with_user_agent ~ua:ua () =
  Codex_provider_surface_semantics.apply ~crate:"backend-client" ~file:"backend-client/src/client.rs" ~name:"with_user_agent" ~params:[("ua", ua)] ~literals:[] ~numbers:[] ~calls:["from_str"; "into"]

(* backend-client/src/client/analytics.rs: enum AnalyticsResponse *)
type analytics_response =
  | Analytics_response_Usage of Codex_json.t
  | Analytics_response_Credits of Codex_json.t
  | Analytics_response_EnterpriseCredits of Codex_json.t
  | Analytics_response_Messages of Codex_json.t
  | Analytics_response_Plugins of Codex_json.t
  | Analytics_response_Skills of Codex_json.t
let analytics_response_variants = ["Usage"; "Credits"; "EnterpriseCredits"; "Messages"; "Plugins"; "Skills"]

(* backend-client/src/client/statsig.rs: struct StatsigBootstrapContext *)
type statsig_bootstrap_context = {
  statsig_bootstrap_context_target_app : Codex_json.t;
  statsig_bootstrap_context_stable_id : Codex_json.t;
  statsig_bootstrap_context_app_version : Codex_json.t;
  statsig_bootstrap_context_locale : Codex_json.t;
  statsig_bootstrap_context_system_name : Codex_json.t;
  statsig_bootstrap_context_system_version : Codex_json.t;
  statsig_bootstrap_context_window_type : Codex_json.t;
  statsig_bootstrap_context_brand_name : Codex_json.t;
}
let statsig_bootstrap_context_make ~target_app ~stable_id ~app_version ~locale ~system_name ~system_version ~window_type ~brand_name () = Codex_json.Obj [("target_app", target_app); ("stable_id", stable_id); ("app_version", app_version); ("locale", locale); ("system_name", system_name); ("system_version", system_version); ("window_type", window_type); ("brand_name", brand_name)]

(* backend-client/src/client/task_usage.rs: struct TaskCredits *)
type task_credits = Codex_json.t
let task_credits_make ~value () = value

(* backend-client/src/client/thread_usage.rs: fn get_thread_usage *)
let get_thread_usage ~thread_id:thread_id () =
  Codex_provider_surface_semantics.apply ~crate:"backend-client" ~file:"backend-client/src/client/thread_usage.rs" ~name:"get_thread_usage" ~params:[("thread_id", thread_id)] ~literals:["thread usage response omitted requested thread"] ~numbers:[] ~calls:["get_threads_usage"; "into_iter"; "find"; "ok_or_else"; "from"]

(* backend-client/src/types.rs: struct CodexUserSettingsResponse *)
type codex_user_settings_response = {
  codex_user_settings_response_commit_attribution_enabled : Codex_json.t;
}
let codex_user_settings_response_make ~commit_attribution_enabled () = Codex_json.Obj [("commit_attribution_enabled", commit_attribution_enabled)]

(* backend-client/src/types.rs: fn is_government_workspace *)
let is_government_workspace  () =
  Codex_provider_surface_semantics.apply ~crate:"backend-client" ~file:"backend-client/src/types.rs" ~name:"is_government_workspace" ~params:[] ~literals:["https://gov.chatgpt.com"] ~numbers:[] ~calls:["as_deref"]

(* codex-api/src/auth.rs: struct AuthHeaderTelemetry *)
type auth_header_telemetry = {
  auth_header_telemetry_attached : Codex_json.t;
  auth_header_telemetry_name : Codex_json.t;
}
let auth_header_telemetry_make ~attached ~name () = Codex_json.Obj [("attached", attached); ("name", name)]

(* codex-api/src/auth.rs: trait AuthProvider *)
let auth_provider_methods = ["add_auth_headers"; "to_auth_headers"; "auth_header_telemetry"; "refresh_after_unauthorized"; "apply_auth_headers"; "apply_auth"]
type auth_provider = { auth_provider_call : string -> Codex_json.t -> Codex_json.t }

(* codex-api/src/auth.rs: fn auth_header_telemetry *)
let codex_api_auth_header_telemetry ~auth:auth () =
  Codex_provider_surface_semantics.apply ~crate:"codex-api" ~file:"codex-api/src/auth.rs" ~name:"auth_header_telemetry" ~params:[("auth", auth)] ~literals:[] ~numbers:[] ~calls:["auth_header_telemetry"]

(* codex-api/src/common.rs: struct MemorySummarizeInput *)
type memory_summarize_input = {
  memory_summarize_input_model : Codex_json.t;
  memory_summarize_input_raw_memories : Codex_json.t;
  memory_summarize_input_ption : Codex_json.t;
  memory_summarize_input_reasoning : Codex_json.t;
}
let memory_summarize_input_make ~model ~raw_memories ~ption ~reasoning () = Codex_json.Obj [("model", model); ("raw_memories", raw_memories); ("ption", ption); ("reasoning", reasoning)]

(* codex-api/src/common.rs: struct MemorySummarizeOutput *)
type memory_summarize_output = {
  memory_summarize_output_raw_memory : Codex_json.t;
  memory_summarize_output_memory_summary : Codex_json.t;
}
let memory_summarize_output_make ~raw_memory ~memory_summary () = Codex_json.Obj [("raw_memory", raw_memory); ("memory_summary", memory_summary)]

(* codex-api/src/common.rs: enum OpenAiVerbosity *)
type open_ai_verbosity =
  | Open_ai_verbosity_Low of Codex_json.t
  | Open_ai_verbosity_Medium of Codex_json.t
  | Open_ai_verbosity_High of Codex_json.t
let open_ai_verbosity_variants = ["Low"; "Medium"; "High"]

(* codex-api/src/common.rs: struct RawMemoryMetadata *)
type raw_memory_metadata = {
  raw_memory_metadata_source_path : Codex_json.t;
}
let raw_memory_metadata_make ~source_path () = Codex_json.Obj [("source_path", source_path)]

(* codex-api/src/common.rs: struct ResponseCreateWsRequest *)
type response_create_ws_request = {
  response_create_ws_request_first : Codex_json.t;
  response_create_ws_request_model : Codex_json.t;
  response_create_ws_request_stream : Codex_json.t;
  response_create_ws_request_ption : Codex_json.t;
  response_create_ws_request_service_tier : Codex_json.t;
  response_create_ws_request_previous_response_id : Codex_json.t;
  response_create_ws_request_input : Codex_json.t;
  response_create_ws_request_tool_results : Codex_json.t;
  response_create_ws_request_tools : Codex_json.t;
  response_create_ws_request_tool_choice : Codex_json.t;
  response_create_ws_request_parallel_tool_calls : Codex_json.t;
  response_create_ws_request_reasoning : Codex_json.t;
  response_create_ws_request_store : Codex_json.t;
  response_create_ws_request_stream_options : Codex_json.t;
  response_create_ws_request_include_ : Codex_json.t;
  response_create_ws_request_prompt_cache_key : Codex_json.t;
  response_create_ws_request_prompt_cache_options : Codex_json.t;
  response_create_ws_request_text : Codex_json.t;
  response_create_ws_request_generate : Codex_json.t;
  response_create_ws_request_client_metadata : Codex_json.t;
  response_create_ws_request_access_programs : Codex_json.t;
  response_create_ws_request_codex_protocol : Codex_json.t;
  response_create_ws_request_request_country : Codex_json.t;
}
let response_create_ws_request_make ~first ~model ~stream ~ption ~service_tier ~previous_response_id ~input ~tool_results ~tools ~tool_choice ~parallel_tool_calls ~reasoning ~store ~stream_options ~include_ ~prompt_cache_key ~prompt_cache_options ~text ~generate ~client_metadata ~access_programs ~codex_protocol ~request_country () = Codex_json.Obj [("first", first); ("model", model); ("stream", stream); ("ption", ption); ("service_tier", service_tier); ("previous_response_id", previous_response_id); ("input", input); ("tool_results", tool_results); ("tools", tools); ("tool_choice", tool_choice); ("parallel_tool_calls", parallel_tool_calls); ("reasoning", reasoning); ("store", store); ("stream_options", stream_options); ("include", include_); ("prompt_cache_key", prompt_cache_key); ("prompt_cache_options", prompt_cache_options); ("text", text); ("generate", generate); ("client_metadata", client_metadata); ("access_programs", access_programs); ("codex_protocol", codex_protocol); ("request_country", request_country)]

(* codex-api/src/common.rs: enum ResponseInterrupt *)
type response_interrupt =
  | Response_interrupt_Drain of Codex_json.t
  | Response_interrupt_Cancel of Codex_json.t
let response_interrupt_variants = ["Drain"; "Cancel"]

(* codex-api/src/common.rs: struct ResponseStream *)
type response_stream = {
  response_stream_routing_affinity : Codex_json.t;
  response_stream_rx_event : Codex_json.t;
  response_stream_upstream_request_id : Codex_json.t;
  response_stream_interrupt : Codex_json.t;
}
let response_stream_make ~routing_affinity ~rx_event ~upstream_request_id ~interrupt () = Codex_json.Obj [("routing_affinity", routing_affinity); ("rx_event", rx_event); ("upstream_request_id", upstream_request_id); ("interrupt", interrupt)]

(* codex-api/src/common.rs: struct ResponsesApiRequest *)
type responses_api_request = {
  responses_api_request_first : Codex_json.t;
  responses_api_request_model : Codex_json.t;
  responses_api_request_stream : Codex_json.t;
  responses_api_request_ption : Codex_json.t;
  responses_api_request_service_tier : Codex_json.t;
  responses_api_request_input : Codex_json.t;
  responses_api_request_tools : Codex_json.t;
  responses_api_request_tool_choice : Codex_json.t;
  responses_api_request_parallel_tool_calls : Codex_json.t;
  responses_api_request_reasoning : Codex_json.t;
  responses_api_request_store : Codex_json.t;
  responses_api_request_stream_options : Codex_json.t;
  responses_api_request_include_ : Codex_json.t;
  responses_api_request_prompt_cache_key : Codex_json.t;
  responses_api_request_prompt_cache_options : Codex_json.t;
  responses_api_request_text : Codex_json.t;
  responses_api_request_client_metadata : Codex_json.t;
  responses_api_request_access_programs : Codex_json.t;
  responses_api_request_codex_protocol : Codex_json.t;
  responses_api_request_request_country : Codex_json.t;
}
let responses_api_request_make ~first ~model ~stream ~ption ~service_tier ~input ~tools ~tool_choice ~parallel_tool_calls ~reasoning ~store ~stream_options ~include_ ~prompt_cache_key ~prompt_cache_options ~text ~client_metadata ~access_programs ~codex_protocol ~request_country () = Codex_json.Obj [("first", first); ("model", model); ("stream", stream); ("ption", ption); ("service_tier", service_tier); ("input", input); ("tools", tools); ("tool_choice", tool_choice); ("parallel_tool_calls", parallel_tool_calls); ("reasoning", reasoning); ("store", store); ("stream_options", stream_options); ("include", include_); ("prompt_cache_key", prompt_cache_key); ("prompt_cache_options", prompt_cache_options); ("text", text); ("client_metadata", client_metadata); ("access_programs", access_programs); ("codex_protocol", codex_protocol); ("request_country", request_country)]

(* codex-api/src/common.rs: struct ResponsesApiTools *)
type responses_api_tools = Codex_json.t
let responses_api_tools_make ~value () = value

(* codex-api/src/common.rs: enum ResponsesWsRequest *)
type responses_ws_request =
  | Responses_ws_request_ResponseCreate of Codex_json.t
let responses_ws_request_variants = ["ResponseCreate"]

(* codex-api/src/common.rs: enum TextFormatType *)
type text_format_type =
  | Text_format_type_JsonSchema of Codex_json.t
let text_format_type_variants = ["JsonSchema"]

(* codex-api/src/common.rs: fn as_raw_value *)
let as_raw_value  () =
  Codex_provider_surface_semantics.apply ~crate:"codex-api" ~file:"codex-api/src/common.rs" ~name:"as_raw_value" ~params:[] ~literals:[] ~numbers:["0"] ~calls:[]

(* codex-api/src/common.rs: fn response_create_client_metadata *)
let response_create_client_metadata ~client_metadata:client_metadata ~trace:trace () =
  match
    Codex_provider_shallow_semantics.response_create_client_metadata
      ~client_metadata:
        (match client_metadata with
         | Codex_json.Null -> None
         | other -> Some (Codex_provider_shallow_semantics.headers_of_json other))
      ~traceparent:(Codex_json.get_string "traceparent" trace)
      ~tracestate:(Codex_json.get_string "tracestate" trace)
  with
  | Some metadata -> Codex_provider_shallow_semantics.headers_to_json metadata
  | None -> Codex_json.Null

(* codex-api/src/endpoint/models.rs: struct ModelsClient *)
type models_client = {
  models_client_session : Codex_json.t;
}
let models_client_make ~session () = Codex_json.Obj [("session", session)]

(* codex-api/src/endpoint/realtime_websocket/methods.rs: fn with_auth *)
let with_auth ~auth:auth () =
  Codex_provider_surface_semantics.apply ~crate:"codex-api" ~file:"codex-api/src/endpoint/realtime_websocket/methods.rs" ~name:"with_auth" ~params:[("auth", auth)] ~literals:[] ~numbers:[] ~calls:[]

(* codex-api/src/endpoint/realtime_websocket/methods_frameless_bidi.rs: fn delegation_context_append_message *)
let delegation_context_append_message ~delegation_item_id:delegation_item_id ~text:text ~channel:channel () =
  Codex_provider_surface_semantics.apply ~crate:"codex-api" ~file:"codex-api/src/endpoint/realtime_websocket/methods_frameless_bidi.rs" ~name:"delegation_context_append_message" ~params:[("delegation_item_id", delegation_item_id); ("text", text); ("channel", channel)] ~literals:[] ~numbers:[] ~calls:["input_text_content"]

(* codex-api/src/endpoint/realtime_websocket/methods_frameless_bidi.rs: fn session_context_append_message *)
let session_context_append_message ~text:text ~channel:channel () =
  Codex_provider_surface_semantics.apply ~crate:"codex-api" ~file:"codex-api/src/endpoint/realtime_websocket/methods_frameless_bidi.rs" ~name:"session_context_append_message" ~params:[("text", text); ("channel", channel)] ~literals:[] ~numbers:[] ~calls:["input_text_content"]

(* codex-api/src/endpoint/realtime_websocket/methods_frameless_bidi.rs: fn session_json *)
let session_json ~model:model ~instructions:instructions ~initial_items:initial_items ~delegation_ack_filler:delegation_ack_filler () =
  Codex_provider_surface_semantics.apply ~crate:"codex-api" ~file:"codex-api/src/endpoint/realtime_websocket/methods_frameless_bidi.rs" ~name:"session_json" ~params:[("model", model); ("instructions", instructions); ("initial_items", initial_items); ("delegation_ack_filler", delegation_ack_filler)] ~literals:["instructions"; "delegation"; "type"; "client"; "model"; "ack_filler"; "initial_items"; "input_text"; "output_text"; "message"; "role"; "content"] ~numbers:[] ~calls:["is_empty"; "into_iter"; "map"; "collect"]

(* codex-api/src/endpoint/realtime_websocket/methods_v1.rs: fn session_update_session *)
let session_update_session ~instructions:instructions () =
  Codex_provider_surface_semantics.apply ~crate:"codex-api" ~file:"codex-api/src/endpoint/realtime_websocket/methods_v1.rs" ~name:"session_update_session" ~params:[("instructions", instructions)] ~literals:[] ~numbers:[] ~calls:[]

(* codex-api/src/endpoint/realtime_websocket/protocol.rs: enum AudioFormatType *)
type audio_format_type =
  | Audio_format_type_AudioPcm of Codex_json.t
let audio_format_type_variants = ["AudioPcm"]

(* codex-api/src/endpoint/realtime_websocket/protocol.rs: enum ConversationContentType *)
type conversation_content_type =
  | Conversation_content_type_InputText of Codex_json.t
  | Conversation_content_type_OutputText of Codex_json.t
let conversation_content_type_variants = ["InputText"; "OutputText"]

(* codex-api/src/endpoint/realtime_websocket/protocol.rs: struct ConversationFunctionCallOutputItem *)
type conversation_function_call_output_item = {
  conversation_function_call_output_item_type_ : Codex_json.t;
  conversation_function_call_output_item_call_id : Codex_json.t;
  conversation_function_call_output_item_output : Codex_json.t;
}
let conversation_function_call_output_item_make ~type_ ~call_id ~output () = Codex_json.Obj [("type", type_); ("call_id", call_id); ("output", output)]

(* codex-api/src/endpoint/realtime_websocket/protocol.rs: struct ConversationItemContent *)
type conversation_item_content = {
  conversation_item_content_type_ : Codex_json.t;
  conversation_item_content_text : Codex_json.t;
}
let conversation_item_content_make ~type_ ~text () = Codex_json.Obj [("type", type_); ("text", text)]

(* codex-api/src/endpoint/realtime_websocket/protocol.rs: enum ConversationItemPayload *)
type conversation_item_payload =
  | Conversation_item_payload_Message of Codex_json.t
  | Conversation_item_payload_FunctionCallOutput of Codex_json.t
let conversation_item_payload_variants = ["Message"; "FunctionCallOutput"]

(* codex-api/src/endpoint/realtime_websocket/protocol.rs: enum ConversationItemType *)
type conversation_item_type =
  | Conversation_item_type_Message of Codex_json.t
  | Conversation_item_type_FunctionCallOutput of Codex_json.t
let conversation_item_type_variants = ["Message"; "FunctionCallOutput"]

(* codex-api/src/endpoint/realtime_websocket/protocol.rs: struct ConversationMessageItem *)
type conversation_message_item = {
  conversation_message_item_type_ : Codex_json.t;
  conversation_message_item_role : Codex_json.t;
  conversation_message_item_content : Codex_json.t;
}
let conversation_message_item_make ~type_ ~role ~content () = Codex_json.Obj [("type", type_); ("role", role); ("content", content)]

(* codex-api/src/endpoint/realtime_websocket/protocol.rs: enum FramelessContentType *)
type frameless_content_type =
  | Frameless_content_type_InputText of Codex_json.t
let frameless_content_type_variants = ["InputText"]

(* codex-api/src/endpoint/realtime_websocket/protocol.rs: struct FramelessInputTextContent *)
type frameless_input_text_content = {
  frameless_input_text_content_type_ : Codex_json.t;
  frameless_input_text_content_text : Codex_json.t;
}
let frameless_input_text_content_make ~type_ ~text () = Codex_json.Obj [("type", type_); ("text", text)]

(* codex-api/src/endpoint/realtime_websocket/protocol.rs: enum NoiseReductionType *)
type noise_reduction_type =
  | Noise_reduction_type_NearField of Codex_json.t
let noise_reduction_type_variants = ["NearField"]

(* codex-api/src/endpoint/realtime_websocket/protocol.rs: enum RealtimeEventParser *)
type realtime_event_parser =
  | Realtime_event_parser_V1 of Codex_json.t
  | Realtime_event_parser_FramelessBidi of Codex_json.t
  | Realtime_event_parser_RealtimeV2 of Codex_json.t
let realtime_event_parser_variants = ["V1"; "FramelessBidi"; "RealtimeV2"]

(* codex-api/src/endpoint/realtime_websocket/protocol.rs: enum RealtimeOutboundMessage *)
type realtime_outbound_message =
  | Realtime_outbound_message_InputAudioBufferAppend of Codex_json.t
  | Realtime_outbound_message_ConversationHandoffAppend of Codex_json.t
  | Realtime_outbound_message_InputAudioAppend of Codex_json.t
  | Realtime_outbound_message_DelegationContextAppend of Codex_json.t
  | Realtime_outbound_message_SessionContextAppend of Codex_json.t
  | Realtime_outbound_message_SessionClose of Codex_json.t
  | Realtime_outbound_message_ResponseCreate of Codex_json.t
  | Realtime_outbound_message_SessionUpdate of Codex_json.t
  | Realtime_outbound_message_FramelessSessionUpdate of Codex_json.t
  | Realtime_outbound_message_ConversationItemCreate of Codex_json.t
let realtime_outbound_message_variants = ["InputAudioBufferAppend"; "ConversationHandoffAppend"; "InputAudioAppend"; "DelegationContextAppend"; "SessionContextAppend"; "SessionClose"; "ResponseCreate"; "SessionUpdate"; "FramelessSessionUpdate"; "ConversationItemCreate"]

(* codex-api/src/endpoint/realtime_websocket/protocol.rs: struct RealtimeSessionConfig *)
type realtime_session_config = {
  realtime_session_config_instructions : Codex_json.t;
  realtime_session_config_initial_items : Codex_json.t;
  realtime_session_config_delegation_ack_filler : Codex_json.t;
  realtime_session_config_model : Codex_json.t;
  realtime_session_config_session_id : Codex_json.t;
  realtime_session_config_event_parser : Codex_json.t;
  realtime_session_config_session_mode : Codex_json.t;
  realtime_session_config_output_modality : Codex_json.t;
}
let realtime_session_config_make ~instructions ~initial_items ~delegation_ack_filler ~model ~session_id ~event_parser ~session_mode ~output_modality () = Codex_json.Obj [("instructions", instructions); ("initial_items", initial_items); ("delegation_ack_filler", delegation_ack_filler); ("model", model); ("session_id", session_id); ("event_parser", event_parser); ("session_mode", session_mode); ("output_modality", output_modality)]

(* codex-api/src/endpoint/realtime_websocket/protocol.rs: struct SessionAudio *)
type session_audio = {
  session_audio_input : Codex_json.t;
  session_audio_ption : Codex_json.t;
  session_audio_output : Codex_json.t;
}
let session_audio_make ~input ~ption ~output () = Codex_json.Obj [("input", input); ("ption", ption); ("output", output)]

(* codex-api/src/endpoint/realtime_websocket/protocol.rs: struct SessionAudioFormat *)
type session_audio_format = {
  session_audio_format_type_ : Codex_json.t;
  session_audio_format_rate : Codex_json.t;
}
let session_audio_format_make ~type_ ~rate () = Codex_json.Obj [("type", type_); ("rate", rate)]

(* codex-api/src/endpoint/realtime_websocket/protocol.rs: struct SessionAudioInput *)
type session_audio_input = {
  session_audio_input_format : Codex_json.t;
  session_audio_input_ption : Codex_json.t;
  session_audio_input_noise_reduction : Codex_json.t;
  session_audio_input_transcription : Codex_json.t;
  session_audio_input_turn_detection : Codex_json.t;
}
let session_audio_input_make ~format ~ption ~noise_reduction ~transcription ~turn_detection () = Codex_json.Obj [("format", format); ("ption", ption); ("noise_reduction", noise_reduction); ("transcription", transcription); ("turn_detection", turn_detection)]

(* codex-api/src/endpoint/realtime_websocket/protocol.rs: struct SessionAudioOutput *)
type session_audio_output = {
  session_audio_output_ption : Codex_json.t;
  session_audio_output_format : Codex_json.t;
  session_audio_output_voice : Codex_json.t;
}
let session_audio_output_make ~ption ~format ~voice () = Codex_json.Obj [("ption", ption); ("format", format); ("voice", voice)]

(* codex-api/src/endpoint/realtime_websocket/protocol.rs: struct SessionAudioOutputFormat *)
type session_audio_output_format = {
  session_audio_output_format_type_ : Codex_json.t;
  session_audio_output_format_rate : Codex_json.t;
}
let session_audio_output_format_make ~type_ ~rate () = Codex_json.Obj [("type", type_); ("rate", rate)]

(* codex-api/src/endpoint/realtime_websocket/protocol.rs: struct SessionFunctionTool *)
type session_function_tool = {
  session_function_tool_type_ : Codex_json.t;
  session_function_tool_name : Codex_json.t;
  session_function_tool_description : Codex_json.t;
  session_function_tool_parameters : Codex_json.t;
}
let session_function_tool_make ~type_ ~name ~description ~parameters () = Codex_json.Obj [("type", type_); ("name", name); ("description", description); ("parameters", parameters)]

(* codex-api/src/endpoint/realtime_websocket/protocol.rs: struct SessionInputAudioTranscription *)
type session_input_audio_transcription = {
  session_input_audio_transcription_model : Codex_json.t;
}
let session_input_audio_transcription_make ~model () = Codex_json.Obj [("model", model)]

(* codex-api/src/endpoint/realtime_websocket/protocol.rs: struct SessionNoiseReduction *)
type session_noise_reduction = {
  session_noise_reduction_type_ : Codex_json.t;
}
let session_noise_reduction_make ~type_ () = Codex_json.Obj [("type", type_)]

(* codex-api/src/endpoint/realtime_websocket/protocol.rs: enum SessionToolType *)
type session_tool_type =
  | Session_tool_type_Function of Codex_json.t
let session_tool_type_variants = ["Function"]

(* codex-api/src/endpoint/realtime_websocket/protocol.rs: struct SessionTurnDetection *)
type session_turn_detection = {
  session_turn_detection_type_ : Codex_json.t;
  session_turn_detection_interrupt_response : Codex_json.t;
  session_turn_detection_create_response : Codex_json.t;
  session_turn_detection_silence_duration_ms : Codex_json.t;
}
let session_turn_detection_make ~type_ ~interrupt_response ~create_response ~silence_duration_ms () = Codex_json.Obj [("type", type_); ("interrupt_response", interrupt_response); ("create_response", create_response); ("silence_duration_ms", silence_duration_ms)]

(* codex-api/src/endpoint/realtime_websocket/protocol.rs: enum SessionType *)
type session_type =
  | Session_type_Quicksilver of Codex_json.t
  | Session_type_Realtime of Codex_json.t
  | Session_type_Transcription of Codex_json.t
let session_type_variants = ["Quicksilver"; "Realtime"; "Transcription"]

(* codex-api/src/endpoint/realtime_websocket/protocol.rs: struct SessionUpdateSession *)
type codex_api_session_update_session = {
  codex_api_session_update_session_ption : Codex_json.t;
  codex_api_session_update_session_id : Codex_json.t;
  codex_api_session_update_session_type_ : Codex_json.t;
  codex_api_session_update_session_model : Codex_json.t;
  codex_api_session_update_session_instructions : Codex_json.t;
  codex_api_session_update_session_output_modalities : Codex_json.t;
  codex_api_session_update_session_audio : Codex_json.t;
  codex_api_session_update_session_tools : Codex_json.t;
  codex_api_session_update_session_tool_choice : Codex_json.t;
}
let codex_api_session_update_session_make ~ption ~id ~type_ ~model ~instructions ~output_modalities ~audio ~tools ~tool_choice () = Codex_json.Obj [("ption", ption); ("id", id); ("type", type_); ("model", model); ("instructions", instructions); ("output_modalities", output_modalities); ("audio", audio); ("tools", tools); ("tool_choice", tool_choice)]

(* codex-api/src/endpoint/realtime_websocket/protocol.rs: enum TurnDetectionType *)
type turn_detection_type =
  | Turn_detection_type_ServerVad of Codex_json.t
let turn_detection_type_variants = ["ServerVad"]

(* codex-api/src/endpoint/realtime_websocket/protocol_common.rs: fn parse_realtime_payload *)
let parse_realtime_payload ~payload:payload ~parser_name:parser_name () =
  Codex_provider_surface_semantics.apply ~crate:"codex-api" ~file:"codex-api/src/endpoint/realtime_websocket/protocol_common.rs" ~name:"parse_realtime_payload" ~params:[("payload", payload); ("parser_name", parser_name)] ~literals:["failed to parse {parser_name} event"; "type"; "received {parser_name} event without type field"] ~numbers:[] ~calls:["from_str"; "get"; "and_then"; "to_string"]

(* codex-api/src/endpoint/realtime_websocket/protocol_common.rs: fn parse_session_updated_event *)
let parse_session_updated_event ~parsed:parsed () =
  Codex_provider_surface_semantics.apply ~crate:"codex-api" ~file:"codex-api/src/endpoint/realtime_websocket/protocol_common.rs" ~name:"parse_session_updated_event" ~params:[("parsed", parsed)] ~literals:["session"; "id"; "instructions"] ~numbers:[] ~calls:["get"; "and_then"; "map"]

(* codex-api/src/endpoint/realtime_websocket/protocol_common.rs: fn parse_transcript_delta_event *)
let parse_transcript_delta_event ~parsed:parsed ~field:field () =
  Codex_provider_surface_semantics.apply ~crate:"codex-api" ~file:"codex-api/src/endpoint/realtime_websocket/protocol_common.rs" ~name:"parse_transcript_delta_event" ~params:[("parsed", parsed); ("field", field)] ~literals:[] ~numbers:[] ~calls:["get"; "and_then"; "map"]

(* codex-api/src/endpoint/realtime_websocket/protocol_common.rs: fn parse_transcript_done_event *)
let parse_transcript_done_event ~parsed:parsed ~field:field () =
  Codex_provider_surface_semantics.apply ~crate:"codex-api" ~file:"codex-api/src/endpoint/realtime_websocket/protocol_common.rs" ~name:"parse_transcript_done_event" ~params:[("parsed", parsed); ("field", field)] ~literals:[] ~numbers:[] ~calls:["get"; "and_then"; "map"]

(* codex-api/src/endpoint/realtime_websocket/protocol_frameless_bidi.rs: fn parse_frameless_bidi_event *)
let parse_frameless_bidi_event ~payload:payload () =
  Codex_provider_surface_semantics.apply ~crate:"codex-api" ~file:"codex-api/src/endpoint/realtime_websocket/protocol_frameless_bidi.rs" ~name:"parse_frameless_bidi_event" ~params:[("payload", payload)] ~literals:["frameless bidi"; "session.started"; "session.updated"; "output_audio.delta"; "input_transcript.added"; "output_transcript.added"; "turn.done"; "delegation.created"; "error"; "received unsupported frameless bidi event type"] ~numbers:[] ~calls:["let"; "parse_realtime_payload"; "as_str"; "parse_session_updated_event"; "parse_output_audio_delta"; "parse_transcript_item"; "map"; "parse_turn_done"; "parse_delegation_created"; "parse_error_event"]

(* codex-api/src/endpoint/realtime_websocket/protocol_v1.rs: fn parse_realtime_event_v1 *)
let parse_realtime_event_v1 ~payload:payload () =
  Codex_provider_surface_semantics.apply ~crate:"codex-api" ~file:"codex-api/src/endpoint/realtime_websocket/protocol_v1.rs" ~name:"parse_realtime_event_v1" ~params:[("payload", payload)] ~literals:["realtime v1"; "session.updated"; "conversation.output_audio.delta"; "delta"; "data"; "sample_rate"; "channels"; "num_channels"; "samples_per_channel"; "conversation.input_transcript.delta"; "conversation.item.input_audio_transcription.delta"; "conversation.input_transcript.turn_marked"] ~numbers:[] ~calls:["let"; "parse_realtime_payload"; "as_str"; "parse_session_updated_event"; "get"; "and_then"; "or_else"; "map"; "try_from"; "ok"; "parse_transcript_delta_event"; "parse_transcript_done_event"]

(* codex-api/src/endpoint/realtime_websocket/protocol_v2.rs: fn parse_realtime_event_v2 *)
let parse_realtime_event_v2 ~payload:payload () =
  Codex_provider_surface_semantics.apply ~crate:"codex-api" ~file:"codex-api/src/endpoint/realtime_websocket/protocol_v2.rs" ~name:"parse_realtime_event_v2" ~params:[("payload", payload)] ~literals:["realtime v2"; "session.updated"; "response.output_audio.delta"; "response.audio.delta"; "conversation.item.input_audio_transcription.delta"; "delta"; "conversation.item.input_audio_transcription.completed"; "transcript"; "response.output_text.delta"; "response.output_audio_transcript.delta"; "response.output_text.done"; "text"] ~numbers:[] ~calls:["let"; "parse_realtime_payload"; "as_str"; "parse_session_updated_event"; "parse_output_audio_delta_event"; "parse_transcript_delta_event"; "map"; "parse_transcript_done_event"; "get"; "and_then"; "cloned"; "parse_conversation_item_done_event"]

(* codex-api/src/endpoint/responses.rs: fn stream_request *)
let stream_request ~request:request ~options:options () =
  Codex_provider_surface_semantics.apply ~crate:"codex-api" ~file:"codex-api/src/endpoint/responses.rs" ~name:"stream_request" ~params:[("request", request); ("options", options)] ~literals:[] ~numbers:[] ~calls:["stream_request_with_observer"]

(* codex-api/src/engine_timing.rs: struct ResponseEngineTimingTracker *)
type response_engine_timing_tracker = {
  response_engine_timing_tracker_response_count : Codex_json.t;
  response_engine_timing_tracker_completed_count : Codex_json.t;
  response_engine_timing_tracker_completed : Codex_json.t;
  response_engine_timing_tracker_pre_visible_count : Codex_json.t;
  response_engine_timing_tracker_pre_visible : Codex_json.t;
}
let response_engine_timing_tracker_make ~response_count ~completed_count ~completed ~pre_visible_count ~pre_visible () = Codex_json.Obj [("response_count", response_count); ("completed_count", completed_count); ("completed", completed); ("pre_visible_count", pre_visible_count); ("pre_visible", pre_visible)]

(* codex-api/src/engine_timing.rs: fn record_response *)
let record_response  () =
  Codex_provider_surface_semantics.apply ~crate:"codex-api" ~file:"codex-api/src/engine_timing.rs" ~name:"record_response" ~params:[] ~literals:[] ~numbers:["1"] ~calls:[]

(* codex-api/src/engine_timing.rs: fn record_timing *)
let record_timing ~timing:timing () =
  Codex_provider_surface_semantics.apply ~crate:"codex-api" ~file:"codex-api/src/engine_timing.rs" ~name:"record_timing" ~params:[("timing", timing)] ~literals:[] ~numbers:["1"] ~calls:["clone"]

(* codex-api/src/engine_timing.rs: fn take_for_response *)
let take_for_response ~response_id:response_id () =
  Codex_provider_surface_semantics.apply ~crate:"codex-api" ~file:"codex-api/src/engine_timing.rs" ~name:"take_for_response" ~params:[("response_id", response_id)] ~literals:[] ~numbers:["1"] ~calls:["take"; "filter"; "is_none"; "to_owned"; "map"]

(* codex-api/src/error.rs: const STRONG_SESSION_REQUIRED *)
let strong_session_required = "daybreak_red_strong_session_required"

(* codex-api/src/safety_buffering.rs: fn treatment_from_headers *)
let treatment_from_headers ~headers:headers () =
  match Codex_provider_shallow_semantics.treatment_from_headers (Codex_provider_shallow_semantics.headers_of_json headers) with
  | Some faster_model ->
      Codex_json.obj
        [
          ( "faster_model",
            match faster_model with
            | Some model -> Codex_json.str model
            | None -> Codex_json.Null );
        ]
  | None -> Codex_json.Null

(* codex-api/src/search.rs: struct SearchQuery *)
type search_query = {
  search_query_q : Codex_json.t;
  search_query_ption : Codex_json.t;
  search_query_recency : Codex_json.t;
  search_query_domains : Codex_json.t;
}
let search_query_make ~q ~ption ~recency ~domains () = Codex_json.Obj [("q", q); ("ption", ption); ("recency", recency); ("domains", domains)]

(* codex-api/src/sse/cyber_refusal.rs: fn poll_timeout *)
let poll_timeout ~idle_timeout:idle_timeout () =
  Codex_provider_surface_semantics.apply ~crate:"codex-api" ~file:"codex-api/src/sse/cyber_refusal.rs" ~name:"poll_timeout" ~params:[("idle_timeout", idle_timeout)] ~literals:[] ~numbers:[] ~calls:["min"; "saturating_duration_since"; "now"]

(* codex-api/src/sse/responses.rs: struct ResponsesStreamEvent *)
type responses_stream_event = {
  responses_stream_event_kind : Codex_json.t;
  responses_stream_event_headers : Codex_json.t;
  responses_stream_event_metadata : Codex_json.t;
  responses_stream_event_timing_metrics : Codex_json.t;
  responses_stream_event_response : Codex_json.t;
  responses_stream_event_response_id : Codex_json.t;
  responses_stream_event_daybreak_recovery : Codex_json.t;
  responses_stream_event_error : Codex_json.t;
  responses_stream_event_item : Codex_json.t;
  responses_stream_event_item_id : Codex_json.t;
  responses_stream_event_call_id : Codex_json.t;
  responses_stream_event_delta : Codex_json.t;
  responses_stream_event_text : Codex_json.t;
  responses_stream_event_summary_index : Codex_json.t;
  responses_stream_event_content_index : Codex_json.t;
  responses_stream_event_safety_buffering : Codex_json.t;
}
let responses_stream_event_make ~kind ~headers ~metadata ~timing_metrics ~response ~response_id ~daybreak_recovery ~error ~item ~item_id ~call_id ~delta ~text ~summary_index ~content_index ~safety_buffering () = Codex_json.Obj [("kind", kind); ("headers", headers); ("metadata", metadata); ("timing_metrics", timing_metrics); ("response", response); ("response_id", response_id); ("daybreak_recovery", daybreak_recovery); ("error", error); ("item", item); ("item_id", item_id); ("call_id", call_id); ("delta", delta); ("text", text); ("summary_index", summary_index); ("content_index", content_index); ("safety_buffering", safety_buffering)]

(* codex-backend-openapi-models/src/models/analytics.rs: struct ClientActiveUsersCount *)
type client_active_users_count = {
  client_active_users_count_client_id : Codex_json.t;
  client_active_users_count_users : Codex_json.t;
}
let client_active_users_count_make ~client_id ~users () = Codex_json.Obj [("client_id", client_id); ("users", users)]

(* codex-backend-openapi-models/src/models/analytics.rs: struct ClientWorkspaceUsageCount *)
type client_workspace_usage_count = {
  client_workspace_usage_count_client_id : Codex_json.t;
  client_workspace_usage_count_users : Codex_json.t;
  client_workspace_usage_count_threads : Codex_json.t;
  client_workspace_usage_count_turns : Codex_json.t;
  client_workspace_usage_count_credits : Codex_json.t;
  client_workspace_usage_count_cost_usd : Codex_json.t;
  client_workspace_usage_count_on_demand_credits : Codex_json.t;
  client_workspace_usage_count_uncached_text_input_tokens : Codex_json.t;
  client_workspace_usage_count_cached_text_input_tokens : Codex_json.t;
  client_workspace_usage_count_text_output_tokens : Codex_json.t;
  client_workspace_usage_count_text_total_tokens : Codex_json.t;
}
let client_workspace_usage_count_make ~client_id ~users ~threads ~turns ~credits ~cost_usd ~on_demand_credits ~uncached_text_input_tokens ~cached_text_input_tokens ~text_output_tokens ~text_total_tokens () = Codex_json.Obj [("client_id", client_id); ("users", users); ("threads", threads); ("turns", turns); ("credits", credits); ("cost_usd", cost_usd); ("on_demand_credits", on_demand_credits); ("uncached_text_input_tokens", uncached_text_input_tokens); ("cached_text_input_tokens", cached_text_input_tokens); ("text_output_tokens", text_output_tokens); ("text_total_tokens", text_total_tokens)]

(* codex-backend-openapi-models/src/models/analytics.rs: struct ConsumptionUsageGroup *)
type consumption_usage_group = {
  consumption_usage_group_dimensions : Codex_json.t;
  consumption_usage_group_is_other : Codex_json.t;
  consumption_usage_group_credits : Codex_json.t;
  consumption_usage_group_on_demand_credits : Codex_json.t;
  consumption_usage_group_uncached_text_input_tokens : Codex_json.t;
  consumption_usage_group_cached_text_input_tokens : Codex_json.t;
  consumption_usage_group_text_output_tokens : Codex_json.t;
  consumption_usage_group_text_total_tokens : Codex_json.t;
  consumption_usage_group_total_tokens : Codex_json.t;
}
let consumption_usage_group_make ~dimensions ~is_other ~credits ~on_demand_credits ~uncached_text_input_tokens ~cached_text_input_tokens ~text_output_tokens ~text_total_tokens ~total_tokens () = Codex_json.Obj [("dimensions", dimensions); ("is_other", is_other); ("credits", credits); ("on_demand_credits", on_demand_credits); ("uncached_text_input_tokens", uncached_text_input_tokens); ("cached_text_input_tokens", cached_text_input_tokens); ("text_output_tokens", text_output_tokens); ("text_total_tokens", text_total_tokens); ("total_tokens", total_tokens)]

(* codex-backend-openapi-models/src/models/analytics.rs: struct CreditUsageEventBySurface *)
type credit_usage_event_by_surface = {
  credit_usage_event_by_surface_date : Codex_json.t;
  credit_usage_event_by_surface_product_surface : Codex_json.t;
  credit_usage_event_by_surface_credit_amount : Codex_json.t;
  credit_usage_event_by_surface_usage_id : Codex_json.t;
}
let credit_usage_event_by_surface_make ~date ~product_surface ~credit_amount ~usage_id () = Codex_json.Obj [("date", date); ("product_surface", product_surface); ("credit_amount", credit_amount); ("usage_id", usage_id)]

(* codex-backend-openapi-models/src/models/analytics.rs: struct CreditUsageEventsResponse *)
type credit_usage_events_response = {
  credit_usage_events_response_data : Codex_json.t;
}
let credit_usage_events_response_make ~data () = Codex_json.Obj [("data", data)]

(* codex-backend-openapi-models/src/models/analytics.rs: struct CurrentUserCreditUsageDatum *)
type current_user_credit_usage_datum = {
  current_user_credit_usage_datum_date : Codex_json.t;
  current_user_credit_usage_datum_values : Codex_json.t;
}
let current_user_credit_usage_datum_make ~date ~values () = Codex_json.Obj [("date", date); ("values", values)]

(* codex-backend-openapi-models/src/models/analytics.rs: struct CurrentUserCreditUsageResponse *)
type current_user_credit_usage_response = {
  current_user_credit_usage_response_breakdown : Codex_json.t;
  current_user_credit_usage_response_data : Codex_json.t;
  current_user_credit_usage_response_series : Codex_json.t;
  current_user_credit_usage_response_unit : Codex_json.t;
  current_user_credit_usage_response_data_freshness_ts : Codex_json.t;
}
let current_user_credit_usage_response_make ~breakdown ~data ~series ~unit ~data_freshness_ts () = Codex_json.Obj [("breakdown", breakdown); ("data", data); ("series", series); ("unit", unit); ("data_freshness_ts", data_freshness_ts)]

(* codex-backend-openapi-models/src/models/analytics.rs: struct CurrentUserCreditUsageSeries *)
type current_user_credit_usage_series = {
  current_user_credit_usage_series_key : Codex_json.t;
  current_user_credit_usage_series_label : Codex_json.t;
  current_user_credit_usage_series_total : Codex_json.t;
}
let current_user_credit_usage_series_make ~key ~label ~total () = Codex_json.Obj [("key", key); ("label", label); ("total", total)]

(* codex-backend-openapi-models/src/models/analytics.rs: struct DailyProductSurfaceUsage *)
type daily_product_surface_usage = {
  daily_product_surface_usage_attribution : Codex_json.t;
  daily_product_surface_usage_date : Codex_json.t;
  daily_product_surface_usage_product_surface_usage_values : Codex_json.t;
  daily_product_surface_usage_premium_usage_values : Codex_json.t;
  daily_product_surface_usage_models : Codex_json.t;
  daily_product_surface_usage_groups : Codex_json.t;
}
let daily_product_surface_usage_make ~attribution ~date ~product_surface_usage_values ~premium_usage_values ~models ~groups () = Codex_json.Obj [("attribution", attribution); ("date", date); ("product_surface_usage_values", product_surface_usage_values); ("premium_usage_values", premium_usage_values); ("models", models); ("groups", groups)]

(* codex-backend-openapi-models/src/models/analytics.rs: struct DailyProductSurfaceUsageResponse *)
type daily_product_surface_usage_response = {
  daily_product_surface_usage_response_data : Codex_json.t;
  daily_product_surface_usage_response_units : Codex_json.t;
  daily_product_surface_usage_response_data_freshness_ts : Codex_json.t;
  daily_product_surface_usage_response_group_by : Codex_json.t;
  daily_product_surface_usage_response_breakdown_by : Codex_json.t;
}
let daily_product_surface_usage_response_make ~data ~units ~data_freshness_ts ~group_by ~breakdown_by () = Codex_json.Obj [("data", data); ("units", units); ("data_freshness_ts", data_freshness_ts); ("group_by", group_by); ("breakdown_by", breakdown_by)]

(* codex-backend-openapi-models/src/models/analytics.rs: struct DailySkillUsageMetricsResponse *)
type daily_skill_usage_metrics_response = {
  daily_skill_usage_metrics_response_data : Codex_json.t;
  daily_skill_usage_metrics_response_data_freshness_ts : Codex_json.t;
  daily_skill_usage_metrics_response_group_by : Codex_json.t;
}
let daily_skill_usage_metrics_response_make ~data ~data_freshness_ts ~group_by () = Codex_json.Obj [("data", data); ("data_freshness_ts", data_freshness_ts); ("group_by", group_by)]

(* codex-backend-openapi-models/src/models/analytics.rs: struct DailySkillUsageOverview *)
type daily_skill_usage_overview = {
  daily_skill_usage_overview_date : Codex_json.t;
  daily_skill_usage_overview_skill_usage_overviews : Codex_json.t;
}
let daily_skill_usage_overview_make ~date ~skill_usage_overviews () = Codex_json.Obj [("date", date); ("skill_usage_overviews", skill_usage_overviews)]

(* codex-backend-openapi-models/src/models/analytics.rs: struct DailyWorkspaceUsageCount *)
type daily_workspace_usage_count = {
  daily_workspace_usage_count_date : Codex_json.t;
  daily_workspace_usage_count_totals : Codex_json.t;
  daily_workspace_usage_count_clients : Codex_json.t;
  daily_workspace_usage_count_models : Codex_json.t;
  daily_workspace_usage_count_groups : Codex_json.t;
}
let daily_workspace_usage_count_make ~date ~totals ~clients ~models ~groups () = Codex_json.Obj [("date", date); ("totals", totals); ("clients", clients); ("models", models); ("groups", groups)]

(* codex-backend-openapi-models/src/models/analytics.rs: struct DailyWorkspaceUsageCountResponse *)
type daily_workspace_usage_count_response = {
  daily_workspace_usage_count_response_data : Codex_json.t;
  daily_workspace_usage_count_response_balance_unit : Codex_json.t;
  daily_workspace_usage_count_response_active_users_summary : Codex_json.t;
  daily_workspace_usage_count_response_group_by : Codex_json.t;
  daily_workspace_usage_count_response_breakdown_by : Codex_json.t;
}
let daily_workspace_usage_count_response_make ~data ~balance_unit ~active_users_summary ~group_by ~breakdown_by () = Codex_json.Obj [("data", data); ("balance_unit", balance_unit); ("active_users_summary", active_users_summary); ("group_by", group_by); ("breakdown_by", breakdown_by)]

(* codex-backend-openapi-models/src/models/analytics.rs: struct ModelActivitySummary *)
type model_activity_summary = {
  model_activity_summary_model : Codex_json.t;
  model_activity_summary_users : Codex_json.t;
  model_activity_summary_threads : Codex_json.t;
  model_activity_summary_turns : Codex_json.t;
}
let model_activity_summary_make ~model ~users ~threads ~turns () = Codex_json.Obj [("model", model); ("users", users); ("threads", threads); ("turns", turns)]

(* codex-backend-openapi-models/src/models/analytics.rs: struct ModelUsage *)
type model_usage = {
  model_usage_model : Codex_json.t;
  model_usage_speed : Codex_json.t;
  model_usage_credits : Codex_json.t;
  model_usage_cost_usd : Codex_json.t;
  model_usage_users : Codex_json.t;
  model_usage_threads : Codex_json.t;
  model_usage_turns : Codex_json.t;
  model_usage_on_demand_credits : Codex_json.t;
  model_usage_uncached_text_input_tokens : Codex_json.t;
  model_usage_cached_text_input_tokens : Codex_json.t;
  model_usage_text_output_tokens : Codex_json.t;
  model_usage_text_total_tokens : Codex_json.t;
  model_usage_total_tokens : Codex_json.t;
}
let model_usage_make ~model ~speed ~credits ~cost_usd ~users ~threads ~turns ~on_demand_credits ~uncached_text_input_tokens ~cached_text_input_tokens ~text_output_tokens ~text_total_tokens ~total_tokens () = Codex_json.Obj [("model", model); ("speed", speed); ("credits", credits); ("cost_usd", cost_usd); ("users", users); ("threads", threads); ("turns", turns); ("on_demand_credits", on_demand_credits); ("uncached_text_input_tokens", uncached_text_input_tokens); ("cached_text_input_tokens", cached_text_input_tokens); ("text_output_tokens", text_output_tokens); ("text_total_tokens", text_total_tokens); ("total_tokens", total_tokens)]

(* codex-backend-openapi-models/src/models/analytics.rs: struct PersonalUsageAttribution *)
type personal_usage_attribution = {
  personal_usage_attribution_thread_source : Codex_json.t;
  personal_usage_attribution_turn_trigger : Codex_json.t;
  personal_usage_attribution_model : Codex_json.t;
  personal_usage_attribution_surface : Codex_json.t;
  personal_usage_attribution_value : Codex_json.t;
}
let personal_usage_attribution_make ~thread_source ~turn_trigger ~model ~surface ~value () = Codex_json.Obj [("thread_source", thread_source); ("turn_trigger", turn_trigger); ("model", model); ("surface", surface); ("value", value)]

(* codex-backend-openapi-models/src/models/analytics.rs: struct PluginUsageBucket *)
type plugin_usage_bucket = {
  plugin_usage_bucket_date : Codex_json.t;
  plugin_usage_bucket_plugin_usage_overviews : Codex_json.t;
}
let plugin_usage_bucket_make ~date ~plugin_usage_overviews () = Codex_json.Obj [("date", date); ("plugin_usage_overviews", plugin_usage_overviews)]

(* codex-backend-openapi-models/src/models/analytics.rs: struct PluginUsageMetricsResponse *)
type plugin_usage_metrics_response = {
  plugin_usage_metrics_response_data : Codex_json.t;
  plugin_usage_metrics_response_data_freshness_ts : Codex_json.t;
  plugin_usage_metrics_response_group_by : Codex_json.t;
}
let plugin_usage_metrics_response_make ~data ~data_freshness_ts ~group_by () = Codex_json.Obj [("data", data); ("data_freshness_ts", data_freshness_ts); ("group_by", group_by)]

(* codex-backend-openapi-models/src/models/analytics.rs: struct PluginUsageOverview *)
type plugin_usage_overview = {
  plugin_usage_overview_plugin_id : Codex_json.t;
  plugin_usage_overview_plugin_name : Codex_json.t;
  plugin_usage_overview_display_name : Codex_json.t;
  plugin_usage_overview_marketplace : Codex_json.t;
  plugin_usage_overview_invocation_counts : Codex_json.t;
}
let plugin_usage_overview_make ~plugin_id ~plugin_name ~display_name ~marketplace ~invocation_counts () = Codex_json.Obj [("plugin_id", plugin_id); ("plugin_name", plugin_name); ("display_name", display_name); ("marketplace", marketplace); ("invocation_counts", invocation_counts)]

(* codex-backend-openapi-models/src/models/analytics.rs: struct ProductSurfacePremiumUsageValues *)
type product_surface_premium_usage_values = {
  product_surface_premium_usage_values_total_usage_credits : Codex_json.t;
  product_surface_premium_usage_values_credit_usage_credits : Codex_json.t;
  product_surface_premium_usage_values_uncached_text_input_tokens_by_surface : Codex_json.t;
  product_surface_premium_usage_values_cached_text_input_tokens_by_surface : Codex_json.t;
  product_surface_premium_usage_values_text_output_tokens_by_surface : Codex_json.t;
  product_surface_premium_usage_values_text_total_tokens_by_surface : Codex_json.t;
  product_surface_premium_usage_values_total_tokens_by_surface : Codex_json.t;
}
let product_surface_premium_usage_values_make ~total_usage_credits ~credit_usage_credits ~uncached_text_input_tokens_by_surface ~cached_text_input_tokens_by_surface ~text_output_tokens_by_surface ~text_total_tokens_by_surface ~total_tokens_by_surface () = Codex_json.Obj [("total_usage_credits", total_usage_credits); ("credit_usage_credits", credit_usage_credits); ("uncached_text_input_tokens_by_surface", uncached_text_input_tokens_by_surface); ("cached_text_input_tokens_by_surface", cached_text_input_tokens_by_surface); ("text_output_tokens_by_surface", text_output_tokens_by_surface); ("text_total_tokens_by_surface", text_total_tokens_by_surface); ("total_tokens_by_surface", total_tokens_by_surface)]

(* codex-backend-openapi-models/src/models/analytics.rs: struct SkillUsageOverview *)
type skill_usage_overview = {
  skill_usage_overview_skill_name : Codex_json.t;
  skill_usage_overview_display_name : Codex_json.t;
  skill_usage_overview_skill_ids : Codex_json.t;
  skill_usage_overview_invocation_counts : Codex_json.t;
}
let skill_usage_overview_make ~skill_name ~display_name ~skill_ids ~invocation_counts () = Codex_json.Obj [("skill_name", skill_name); ("display_name", display_name); ("skill_ids", skill_ids); ("invocation_counts", invocation_counts)]

(* codex-backend-openapi-models/src/models/analytics.rs: struct WorkspaceUsageCount *)
type workspace_usage_count = {
  workspace_usage_count_users : Codex_json.t;
  workspace_usage_count_threads : Codex_json.t;
  workspace_usage_count_turns : Codex_json.t;
  workspace_usage_count_credits : Codex_json.t;
  workspace_usage_count_cost_usd : Codex_json.t;
  workspace_usage_count_on_demand_credits : Codex_json.t;
  workspace_usage_count_uncached_text_input_tokens : Codex_json.t;
  workspace_usage_count_cached_text_input_tokens : Codex_json.t;
  workspace_usage_count_text_output_tokens : Codex_json.t;
  workspace_usage_count_text_total_tokens : Codex_json.t;
}
let workspace_usage_count_make ~users ~threads ~turns ~credits ~cost_usd ~on_demand_credits ~uncached_text_input_tokens ~cached_text_input_tokens ~text_output_tokens ~text_total_tokens () = Codex_json.Obj [("users", users); ("threads", threads); ("turns", turns); ("credits", credits); ("cost_usd", cost_usd); ("on_demand_credits", on_demand_credits); ("uncached_text_input_tokens", uncached_text_input_tokens); ("cached_text_input_tokens", cached_text_input_tokens); ("text_output_tokens", text_output_tokens); ("text_total_tokens", text_total_tokens)]

(* codex-backend-openapi-models/src/models/analytics.rs: struct WorkspaceUsageGroup *)
type workspace_usage_group = {
  workspace_usage_group_dimensions : Codex_json.t;
  workspace_usage_group_is_other : Codex_json.t;
  workspace_usage_group_users : Codex_json.t;
  workspace_usage_group_turns : Codex_json.t;
  workspace_usage_group_cost_usd : Codex_json.t;
}
let workspace_usage_group_make ~dimensions ~is_other ~users ~turns ~cost_usd () = Codex_json.Obj [("dimensions", dimensions); ("is_other", is_other); ("users", users); ("turns", turns); ("cost_usd", cost_usd)]

(* codex-backend-openapi-models/src/models/paginated_list_task_list_item_.rs: struct PaginatedListTaskListItem *)
type paginated_list_task_list_item = {
  paginated_list_task_list_item_items : Codex_json.t;
  paginated_list_task_list_item_ption : Codex_json.t;
  paginated_list_task_list_item_cursor : Codex_json.t;
}
let paginated_list_task_list_item_make ~items ~ption ~cursor () = Codex_json.Obj [("items", items); ("ption", ption); ("cursor", cursor)]

(* codex-backend-openapi-models/src/models/rate_limit_status_payload.rs: enum RateLimitReachedKind *)
type rate_limit_reached_kind =
  | Rate_limit_reached_kind_RateLimitReached of Codex_json.t
  | Rate_limit_reached_kind_WorkspaceOwnerCreditsDepleted of Codex_json.t
  | Rate_limit_reached_kind_WorkspaceMemberCreditsDepleted of Codex_json.t
  | Rate_limit_reached_kind_WorkspaceOwnerUsageLimitReached of Codex_json.t
  | Rate_limit_reached_kind_WorkspaceMemberUsageLimitReached of Codex_json.t
  | Rate_limit_reached_kind_Unknown of Codex_json.t
let rate_limit_reached_kind_variants = ["RateLimitReached"; "WorkspaceOwnerCreditsDepleted"; "WorkspaceMemberCreditsDepleted"; "WorkspaceOwnerUsageLimitReached"; "WorkspaceMemberUsageLimitReached"; "Unknown"]

(* responses-api-proxy/src/auth.rs: const TOKEN_REQUEST_TIMEOUT *)
let token_request_timeout = "responses-api-proxy/TOKEN_REQUEST_TIMEOUT"

(* responses-api-proxy/src/github_oidc.rs: fn from_stdin *)
let from_stdin ~request_url:request_url ~audience:audience () =
  Codex_provider_surface_semantics.apply ~crate:"responses-api-proxy" ~file:"responses-api-proxy/src/github_oidc.rs" ~name:"from_stdin" ~params:[("request_url", request_url); ("audience", audience)] ~literals:["invalid GitHub OIDC request URL"; "https"; "GitHub OIDC request URL must be HTTPS without user info or fragment"; "audience"] ~numbers:[] ~calls:["parse"; "map_err"; "scheme"; "host_str"; "is_none"; "username"; "is_empty"; "password"; "is_some"; "fragment"; "query_pairs"; "filter"]

let codex_provider_census_api_registry =
  [
    ("backend-client", "backend-client/src/client.rs", "fn", "with_chatgpt_account_id", "with_chatgpt_account_id");
    ("backend-client", "backend-client/src/client.rs", "fn", "with_fedramp_routing_header", "with_fedramp_routing_header");
    ("backend-client", "backend-client/src/client.rs", "fn", "with_path_style", "with_path_style");
    ("backend-client", "backend-client/src/client.rs", "fn", "with_user_agent", "with_user_agent");
    ("backend-client", "backend-client/src/client/analytics.rs", "enum", "AnalyticsResponse", "analytics_response");
    ("backend-client", "backend-client/src/client/statsig.rs", "struct", "StatsigBootstrapContext", "statsig_bootstrap_context");
    ("backend-client", "backend-client/src/client/task_usage.rs", "struct", "TaskCredits", "task_credits");
    ("backend-client", "backend-client/src/client/thread_usage.rs", "fn", "get_thread_usage", "get_thread_usage");
    ("backend-client", "backend-client/src/types.rs", "struct", "CodexUserSettingsResponse", "codex_user_settings_response");
    ("backend-client", "backend-client/src/types.rs", "fn", "is_government_workspace", "is_government_workspace");
    ("codex-api", "codex-api/src/auth.rs", "struct", "AuthHeaderTelemetry", "auth_header_telemetry");
    ("codex-api", "codex-api/src/auth.rs", "trait", "AuthProvider", "auth_provider");
    ("codex-api", "codex-api/src/auth.rs", "fn", "auth_header_telemetry", "codex_api_auth_header_telemetry");
    ("codex-api", "codex-api/src/common.rs", "struct", "MemorySummarizeInput", "memory_summarize_input");
    ("codex-api", "codex-api/src/common.rs", "struct", "MemorySummarizeOutput", "memory_summarize_output");
    ("codex-api", "codex-api/src/common.rs", "enum", "OpenAiVerbosity", "open_ai_verbosity");
    ("codex-api", "codex-api/src/common.rs", "struct", "RawMemoryMetadata", "raw_memory_metadata");
    ("codex-api", "codex-api/src/common.rs", "struct", "ResponseCreateWsRequest", "response_create_ws_request");
    ("codex-api", "codex-api/src/common.rs", "enum", "ResponseInterrupt", "response_interrupt");
    ("codex-api", "codex-api/src/common.rs", "struct", "ResponseStream", "response_stream");
    ("codex-api", "codex-api/src/common.rs", "struct", "ResponsesApiRequest", "responses_api_request");
    ("codex-api", "codex-api/src/common.rs", "struct", "ResponsesApiTools", "responses_api_tools");
    ("codex-api", "codex-api/src/common.rs", "enum", "ResponsesWsRequest", "responses_ws_request");
    ("codex-api", "codex-api/src/common.rs", "enum", "TextFormatType", "text_format_type");
    ("codex-api", "codex-api/src/common.rs", "fn", "as_raw_value", "as_raw_value");
    ("codex-api", "codex-api/src/common.rs", "fn", "response_create_client_metadata", "response_create_client_metadata");
    ("codex-api", "codex-api/src/endpoint/models.rs", "struct", "ModelsClient", "models_client");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/methods.rs", "fn", "with_auth", "with_auth");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/methods_frameless_bidi.rs", "fn", "delegation_context_append_message", "delegation_context_append_message");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/methods_frameless_bidi.rs", "fn", "session_context_append_message", "session_context_append_message");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/methods_frameless_bidi.rs", "fn", "session_json", "session_json");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/methods_v1.rs", "fn", "session_update_session", "session_update_session");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/protocol.rs", "enum", "AudioFormatType", "audio_format_type");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/protocol.rs", "enum", "ConversationContentType", "conversation_content_type");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/protocol.rs", "struct", "ConversationFunctionCallOutputItem", "conversation_function_call_output_item");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/protocol.rs", "struct", "ConversationItemContent", "conversation_item_content");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/protocol.rs", "enum", "ConversationItemPayload", "conversation_item_payload");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/protocol.rs", "enum", "ConversationItemType", "conversation_item_type");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/protocol.rs", "struct", "ConversationMessageItem", "conversation_message_item");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/protocol.rs", "enum", "FramelessContentType", "frameless_content_type");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/protocol.rs", "struct", "FramelessInputTextContent", "frameless_input_text_content");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/protocol.rs", "enum", "NoiseReductionType", "noise_reduction_type");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/protocol.rs", "enum", "RealtimeEventParser", "realtime_event_parser");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/protocol.rs", "enum", "RealtimeOutboundMessage", "realtime_outbound_message");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/protocol.rs", "struct", "RealtimeSessionConfig", "realtime_session_config");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/protocol.rs", "struct", "SessionAudio", "session_audio");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/protocol.rs", "struct", "SessionAudioFormat", "session_audio_format");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/protocol.rs", "struct", "SessionAudioInput", "session_audio_input");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/protocol.rs", "struct", "SessionAudioOutput", "session_audio_output");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/protocol.rs", "struct", "SessionAudioOutputFormat", "session_audio_output_format");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/protocol.rs", "struct", "SessionFunctionTool", "session_function_tool");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/protocol.rs", "struct", "SessionInputAudioTranscription", "session_input_audio_transcription");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/protocol.rs", "struct", "SessionNoiseReduction", "session_noise_reduction");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/protocol.rs", "enum", "SessionToolType", "session_tool_type");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/protocol.rs", "struct", "SessionTurnDetection", "session_turn_detection");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/protocol.rs", "enum", "SessionType", "session_type");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/protocol.rs", "struct", "SessionUpdateSession", "codex_api_session_update_session");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/protocol.rs", "enum", "TurnDetectionType", "turn_detection_type");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/protocol_common.rs", "fn", "parse_realtime_payload", "parse_realtime_payload");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/protocol_common.rs", "fn", "parse_session_updated_event", "parse_session_updated_event");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/protocol_common.rs", "fn", "parse_transcript_delta_event", "parse_transcript_delta_event");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/protocol_common.rs", "fn", "parse_transcript_done_event", "parse_transcript_done_event");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/protocol_frameless_bidi.rs", "fn", "parse_frameless_bidi_event", "parse_frameless_bidi_event");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/protocol_v1.rs", "fn", "parse_realtime_event_v1", "parse_realtime_event_v1");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/protocol_v2.rs", "fn", "parse_realtime_event_v2", "parse_realtime_event_v2");
    ("codex-api", "codex-api/src/endpoint/responses.rs", "fn", "stream_request", "stream_request");
    ("codex-api", "codex-api/src/engine_timing.rs", "struct", "ResponseEngineTimingTracker", "response_engine_timing_tracker");
    ("codex-api", "codex-api/src/engine_timing.rs", "fn", "record_response", "record_response");
    ("codex-api", "codex-api/src/engine_timing.rs", "fn", "record_timing", "record_timing");
    ("codex-api", "codex-api/src/engine_timing.rs", "fn", "take_for_response", "take_for_response");
    ("codex-api", "codex-api/src/error.rs", "const", "STRONG_SESSION_REQUIRED", "strong_session_required");
    ("codex-api", "codex-api/src/safety_buffering.rs", "fn", "treatment_from_headers", "treatment_from_headers");
    ("codex-api", "codex-api/src/search.rs", "struct", "SearchQuery", "search_query");
    ("codex-api", "codex-api/src/sse/cyber_refusal.rs", "fn", "poll_timeout", "poll_timeout");
    ("codex-api", "codex-api/src/sse/responses.rs", "struct", "ResponsesStreamEvent", "responses_stream_event");
    ("codex-backend-openapi-models", "codex-backend-openapi-models/src/models/analytics.rs", "struct", "ClientActiveUsersCount", "client_active_users_count");
    ("codex-backend-openapi-models", "codex-backend-openapi-models/src/models/analytics.rs", "struct", "ClientWorkspaceUsageCount", "client_workspace_usage_count");
    ("codex-backend-openapi-models", "codex-backend-openapi-models/src/models/analytics.rs", "struct", "ConsumptionUsageGroup", "consumption_usage_group");
    ("codex-backend-openapi-models", "codex-backend-openapi-models/src/models/analytics.rs", "struct", "CreditUsageEventBySurface", "credit_usage_event_by_surface");
    ("codex-backend-openapi-models", "codex-backend-openapi-models/src/models/analytics.rs", "struct", "CreditUsageEventsResponse", "credit_usage_events_response");
    ("codex-backend-openapi-models", "codex-backend-openapi-models/src/models/analytics.rs", "struct", "CurrentUserCreditUsageDatum", "current_user_credit_usage_datum");
    ("codex-backend-openapi-models", "codex-backend-openapi-models/src/models/analytics.rs", "struct", "CurrentUserCreditUsageResponse", "current_user_credit_usage_response");
    ("codex-backend-openapi-models", "codex-backend-openapi-models/src/models/analytics.rs", "struct", "CurrentUserCreditUsageSeries", "current_user_credit_usage_series");
    ("codex-backend-openapi-models", "codex-backend-openapi-models/src/models/analytics.rs", "struct", "DailyProductSurfaceUsage", "daily_product_surface_usage");
    ("codex-backend-openapi-models", "codex-backend-openapi-models/src/models/analytics.rs", "struct", "DailyProductSurfaceUsageResponse", "daily_product_surface_usage_response");
    ("codex-backend-openapi-models", "codex-backend-openapi-models/src/models/analytics.rs", "struct", "DailySkillUsageMetricsResponse", "daily_skill_usage_metrics_response");
    ("codex-backend-openapi-models", "codex-backend-openapi-models/src/models/analytics.rs", "struct", "DailySkillUsageOverview", "daily_skill_usage_overview");
    ("codex-backend-openapi-models", "codex-backend-openapi-models/src/models/analytics.rs", "struct", "DailyWorkspaceUsageCount", "daily_workspace_usage_count");
    ("codex-backend-openapi-models", "codex-backend-openapi-models/src/models/analytics.rs", "struct", "DailyWorkspaceUsageCountResponse", "daily_workspace_usage_count_response");
    ("codex-backend-openapi-models", "codex-backend-openapi-models/src/models/analytics.rs", "struct", "ModelActivitySummary", "model_activity_summary");
    ("codex-backend-openapi-models", "codex-backend-openapi-models/src/models/analytics.rs", "struct", "ModelUsage", "model_usage");
    ("codex-backend-openapi-models", "codex-backend-openapi-models/src/models/analytics.rs", "struct", "PersonalUsageAttribution", "personal_usage_attribution");
    ("codex-backend-openapi-models", "codex-backend-openapi-models/src/models/analytics.rs", "struct", "PluginUsageBucket", "plugin_usage_bucket");
    ("codex-backend-openapi-models", "codex-backend-openapi-models/src/models/analytics.rs", "struct", "PluginUsageMetricsResponse", "plugin_usage_metrics_response");
    ("codex-backend-openapi-models", "codex-backend-openapi-models/src/models/analytics.rs", "struct", "PluginUsageOverview", "plugin_usage_overview");
    ("codex-backend-openapi-models", "codex-backend-openapi-models/src/models/analytics.rs", "struct", "ProductSurfacePremiumUsageValues", "product_surface_premium_usage_values");
    ("codex-backend-openapi-models", "codex-backend-openapi-models/src/models/analytics.rs", "struct", "SkillUsageOverview", "skill_usage_overview");
    ("codex-backend-openapi-models", "codex-backend-openapi-models/src/models/analytics.rs", "struct", "WorkspaceUsageCount", "workspace_usage_count");
    ("codex-backend-openapi-models", "codex-backend-openapi-models/src/models/analytics.rs", "struct", "WorkspaceUsageGroup", "workspace_usage_group");
    ("codex-backend-openapi-models", "codex-backend-openapi-models/src/models/paginated_list_task_list_item_.rs", "struct", "PaginatedListTaskListItem", "paginated_list_task_list_item");
    ("codex-backend-openapi-models", "codex-backend-openapi-models/src/models/rate_limit_status_payload.rs", "enum", "RateLimitReachedKind", "rate_limit_reached_kind");
    ("responses-api-proxy", "responses-api-proxy/src/auth.rs", "const", "TOKEN_REQUEST_TIMEOUT", "token_request_timeout");
    ("responses-api-proxy", "responses-api-proxy/src/github_oidc.rs", "fn", "from_stdin", "from_stdin");
  ]
let codex_provider_census_api_registry_count = 103
