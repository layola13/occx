(* Provider surface completion: upstream pub items in
   codex-api, codex-client whose names had no occx counterpart.
   Constants carry upstream values; structs/enums carry
   upstream fields/variants; functions carry upstream
   parameter names; bodies delegate to
   codex_provider_surface_semantics with the literals,
   numeric constants and callee chain transcribed from
   the upstream body at baseline 52baeae (semantic
   deepening pass, 2026-12-24). *)

(* codex-api/src/auth.rs: type AuthProviderFuture *)
type auth_provider_future = Codex_json.t

(* codex-api/src/auth.rs: type AuthHeadersFuture *)
type auth_headers_future = Codex_json.t

(* codex-api/src/auth.rs: type AuthRefreshFuture *)
type auth_refresh_future = Codex_json.t

(* codex-api/src/auth.rs: type SharedAuthProvider *)
type shared_auth_provider = Codex_json.t

(* codex-api/src/endpoint/images.rs: struct ImagesClient *)
type images_client = {
  images_client_session : Codex_json.t;
}

(* codex-api/src/endpoint/images.rs: struct ImageRequestError *)
type image_request_error = {
  image_request_error_error : Codex_json.t;
  image_request_error_imagegen_request_id : string option;
}

(* codex-api/src/endpoint/images.rs: fn into_parts *)
let into_parts  () =
  Codex_provider_surface_semantics.apply ~crate:"codex-api" ~file:"codex-api/src/endpoint/images.rs" ~name:"into_parts" ~params:[] ~literals:[] ~numbers:[] ~calls:[]

(* codex-api/src/endpoint/images.rs: fn with_telemetry *)
let with_telemetry ~request:request () =
  Codex_provider_surface_semantics.apply ~crate:"codex-api" ~file:"codex-api/src/endpoint/images.rs" ~name:"with_telemetry" ~params:[("request", request)] ~literals:[] ~numbers:[] ~calls:["with_request_telemetry"]

(* codex-api/src/endpoint/memories.rs: struct MemoriesClient *)
type memories_client = {
  memories_client_session : Codex_json.t;
}

(* codex-api/src/endpoint/memories.rs: fn summarize_input *)
let summarize_input ~input:input ~extra_headers:extra_headers () =
  Codex_provider_surface_semantics.apply ~crate:"codex-api" ~file:"codex-api/src/endpoint/memories.rs" ~name:"summarize_input" ~params:[("input", input); ("extra_headers", extra_headers)] ~literals:["failed to encode memory summarize input: {e}"] ~numbers:[] ~calls:["to_value"; "map_err"; "summarize"]

(* codex-api/src/endpoint/models.rs: fn list_models_raw *)
let list_models_raw ~request_url:request_url ~extra_headers:extra_headers ~response_body_limit_bytes:response_body_limit_bytes () =
  Codex_provider_surface_semantics.apply ~crate:"codex-api" ~file:"codex-api/src/endpoint/models.rs" ~name:"list_models_raw" ~params:[("request_url", request_url); ("extra_headers", extra_headers); ("response_body_limit_bytes", response_body_limit_bytes)] ~literals:[] ~numbers:[] ~calls:["execute_with"; "path"; "clone_from"; "get"; "and_then"; "to_str"; "ok"; "map"]

(* codex-api/src/endpoint/realtime_call.rs: struct RealtimeCallClient *)
type realtime_call_client = {
  realtime_call_client_session : Codex_json.t;
}

(* codex-api/src/endpoint/realtime_call.rs: struct RealtimeCallResponse *)
type realtime_call_response = {
  realtime_call_response_sdp : string;
  realtime_call_response_call_id : string;
}

(* codex-api/src/endpoint/realtime_call.rs: fn create_with_session *)
let create_with_session ~sdp:sdp ~session_config:session_config () =
  Codex_provider_surface_semantics.apply ~crate:"codex-api" ~file:"codex-api/src/endpoint/realtime_call.rs" ~name:"create_with_session" ~params:[("sdp", sdp); ("session_config", session_config)] ~literals:[] ~numbers:[] ~calls:["create_with_session_and_headers"; "new"]

(* codex-api/src/endpoint/realtime_call.rs: fn create_with_headers *)
let create_with_headers ~sdp:sdp ~extra_headers:extra_headers () =
  Codex_provider_surface_semantics.apply ~crate:"codex-api" ~file:"codex-api/src/endpoint/realtime_call.rs" ~name:"create_with_headers" ~params:[("sdp", sdp); ("extra_headers", extra_headers)] ~literals:["application/sdp"] ~numbers:[] ~calls:["execute_with"; "path"; "insert"; "from_static"; "from"; "clone"; "decode_sdp_response"; "as_ref"; "decode_call_id_from_location"]

(* codex-api/src/endpoint/realtime_call.rs: fn create_with_session_and_headers *)
let create_with_session_and_headers ~sdp:sdp ~session_config:session_config ~extra_headers:extra_headers () =
  Codex_provider_surface_semantics.apply ~crate:"codex-api" ~file:"codex-api/src/endpoint/realtime_call.rs" ~name:"create_with_session_and_headers" ~params:[("sdp", sdp); ("session_config", session_config); ("extra_headers", extra_headers)] ~literals:["id"; "failed to encode realtime call: {err}"; "--{MULTIPART_BOUNDARY}\\r\\n"; "Content-Disposition: form-data; name=\\\"sdp\\\"\\r\\n"; "Content-Type: application/sdp\\r\\n\\r\\n"; "\\r\\n"; "Content-Disposition: form-data; name=\\\"session\\\"\\r\\n"; "Content-Type: application/json\\r\\n\\r\\n"; "--{MULTIPART_BOUNDARY}--\\r\\n"] ~numbers:[] ~calls:["validate_avas_session_config"; "path_for_session"; "realtime_session_json"; "as_object_mut"; "remove"; "uses_backend_request_shape"; "to_value"; "map_err"; "execute_with"; "configure_realtime_call_request"; "decode_sdp_response"; "as_ref"]

(* codex-api/src/endpoint/realtime_websocket/methods.rs: struct RealtimeWebsocketConnection *)
type realtime_websocket_connection = {
  realtime_websocket_connection_writer : Codex_json.t;
  realtime_websocket_connection_events : Codex_json.t;
}

(* codex-api/src/endpoint/realtime_websocket/methods.rs: struct RealtimeWebsocketWriter *)
type realtime_websocket_writer = {
  realtime_websocket_writer_stream : Codex_json.t;
  realtime_websocket_writer_is_closed : Codex_json.t;
  realtime_websocket_writer_event_parser : Codex_json.t;
  realtime_websocket_writer_context_append_channel : Codex_json.t option;
}

(* codex-api/src/endpoint/realtime_websocket/methods.rs: struct RealtimeWebsocketEvents *)
type realtime_websocket_events = {
  realtime_websocket_events_rx_message : Codex_json.t;
  realtime_websocket_events_pending_events : Codex_json.t;
  realtime_websocket_events_transcript_state : Codex_json.t;
  realtime_websocket_events_event_parser : Codex_json.t;
  realtime_websocket_events_is_closed : Codex_json.t;
}

(* codex-api/src/endpoint/realtime_websocket/methods.rs: struct RealtimeTranscriptState *)
type realtime_transcript_state = {
  realtime_transcript_state_active : Codex_json.t;
}

(* codex-api/src/endpoint/realtime_websocket/methods.rs: fn send_session_history *)
let send_session_history ~items:items () =
  Codex_provider_surface_semantics.apply ~crate:"codex-api" ~file:"codex-api/src/endpoint/realtime_websocket/methods.rs" ~name:"send_session_history" ~params:[("items", items)] ~literals:["role"; "text"; "type"; "session.history"; "items"] ~numbers:[] ~calls:["iter"; "map"; "send"; "to_string"; "into"; "map_err"]

(* codex-api/src/endpoint/realtime_websocket/methods.rs: fn send_audio_frame *)
let send_audio_frame ~frame:frame () =
  Codex_provider_surface_semantics.apply ~crate:"codex-api" ~file:"codex-api/src/endpoint/realtime_websocket/methods.rs" ~name:"send_audio_frame" ~params:[("frame", frame)] ~literals:[] ~numbers:[] ~calls:["send_audio_frame"]

(* codex-api/src/endpoint/realtime_websocket/methods.rs: fn send_conversation_item_create *)
let send_conversation_item_create ~text:text ~role:role () =
  Codex_provider_surface_semantics.apply ~crate:"codex-api" ~file:"codex-api/src/endpoint/realtime_websocket/methods.rs" ~name:"send_conversation_item_create" ~params:[("text", text); ("role", role)] ~literals:[] ~numbers:[] ~calls:["send_conversation_item_create"]

(* codex-api/src/endpoint/realtime_websocket/methods.rs: fn send_conversation_function_call_output *)
let send_conversation_function_call_output ~call_id:call_id ~output_text:output_text () =
  Codex_provider_surface_semantics.apply ~crate:"codex-api" ~file:"codex-api/src/endpoint/realtime_websocket/methods.rs" ~name:"send_conversation_function_call_output" ~params:[("call_id", call_id); ("output_text", output_text)] ~literals:[] ~numbers:[] ~calls:["send_conversation_function_call_output"]

(* codex-api/src/endpoint/realtime_websocket/methods.rs: fn next_event *)
let next_event  () =
  Codex_provider_surface_semantics.apply ~crate:"codex-api" ~file:"codex-api/src/endpoint/realtime_websocket/methods.rs" ~name:"next_event" ~params:[] ~literals:[] ~numbers:[] ~calls:["next_event"]

(* codex-api/src/endpoint/realtime_websocket/methods.rs: fn with_context_append_channel *)
let with_context_append_channel ~channel:channel () =
  Codex_provider_surface_semantics.apply ~crate:"codex-api" ~file:"codex-api/src/endpoint/realtime_websocket/methods.rs" ~name:"with_context_append_channel" ~params:[("channel", channel)] ~literals:[] ~numbers:[] ~calls:[]

(* codex-api/src/endpoint/realtime_websocket/methods.rs: fn send_conversation_handoff_append *)
let send_conversation_handoff_append ~handoff_id:handoff_id ~output_text:output_text () =
  Codex_provider_surface_semantics.apply ~crate:"codex-api" ~file:"codex-api/src/endpoint/realtime_websocket/methods.rs" ~name:"send_conversation_handoff_append" ~params:[("handoff_id", handoff_id); ("output_text", output_text)] ~literals:[] ~numbers:[] ~calls:["send_json"; "conversation_handoff_append_message"]

(* codex-api/src/endpoint/realtime_websocket/methods.rs: fn send_standalone_handoff *)
let send_standalone_handoff ~handoff_id:handoff_id ~output_text:output_text () =
  Codex_provider_surface_semantics.apply ~crate:"codex-api" ~file:"codex-api/src/endpoint/realtime_websocket/methods.rs" ~name:"send_standalone_handoff" ~params:[("handoff_id", handoff_id); ("output_text", output_text)] ~literals:[] ~numbers:[] ~calls:["send_json"; "standalone_handoff_message"]

(* codex-api/src/endpoint/realtime_websocket/methods.rs: fn send_response_create *)
let send_response_create  () =
  Codex_provider_surface_semantics.apply ~crate:"codex-api" ~file:"codex-api/src/endpoint/realtime_websocket/methods.rs" ~name:"send_response_create" ~params:[] ~literals:[] ~numbers:[] ~calls:["send_json"]

(* codex-api/src/endpoint/realtime_websocket/methods.rs: fn send_session_update *)
let send_session_update ~instructions:instructions ~initial_items:initial_items ~session_mode:session_mode ~output_modality:output_modality ~delegation_ack_filler:delegation_ack_filler () =
  Codex_provider_surface_semantics.apply ~crate:"codex-api" ~file:"codex-api/src/endpoint/realtime_websocket/methods.rs" ~name:"send_session_update" ~params:[("instructions", instructions); ("initial_items", initial_items); ("session_mode", session_mode); ("output_modality", output_modality); ("delegation_ack_filler", delegation_ack_filler)] ~literals:[] ~numbers:[] ~calls:["normalized_session_mode"; "session_update_message"; "send_json"]

(* codex-api/src/endpoint/realtime_websocket/methods.rs: fn close_transport *)
let close_transport  () =
  Codex_provider_surface_semantics.apply ~crate:"codex-api" ~file:"codex-api/src/endpoint/realtime_websocket/methods.rs" ~name:"close_transport" ~params:[] ~literals:["failed to close websocket transport: {err}"] ~numbers:[] ~calls:["swap"; "close"; "into"; "map_err"]

(* codex-api/src/endpoint/realtime_websocket/methods.rs: fn send_payload *)
let send_payload ~payload:payload () =
  Codex_provider_surface_semantics.apply ~crate:"codex-api" ~file:"codex-api/src/endpoint/realtime_websocket/methods.rs" ~name:"send_payload" ~params:[("payload", payload)] ~literals:[] ~numbers:[] ~calls:["load"; "map_realtime_websocket_connect_error"; "closed_error"; "send"; "into"; "map_err"]

(* codex-api/src/endpoint/realtime_websocket/methods.rs: fn take_transcript_tail *)
let take_transcript_tail  () =
  Codex_provider_surface_semantics.apply ~crate:"codex-api" ~file:"codex-api/src/endpoint/realtime_websocket/methods.rs" ~name:"take_transcript_tail" ~params:[] ~literals:[] ~numbers:[] ~calls:["take_transcript_tail"]

(* codex-api/src/endpoint/realtime_websocket/methods.rs: fn take_completed_transcript *)
let take_completed_transcript ~event:event ~threshold:threshold () =
  Codex_provider_surface_semantics.apply ~crate:"codex-api" ~file:"codex-api/src/endpoint/realtime_websocket/methods.rs" ~name:"take_completed_transcript" ~params:[("event", event); ("threshold", threshold)] ~literals:["assistant"; "user"] ~numbers:["0"] ~calls:["new"; "lock"; "and_then"; "iter"; "rposition"; "unwrap_or"; "len"; "transcript_entries_bytes"; "drain"; "collect"; "hasher"; "clone"]

(* codex-api/src/endpoint/realtime_websocket/methods.rs: struct RealtimeWebsocketClient *)
type realtime_websocket_client = {
  realtime_websocket_client_provider : Codex_json.t;
  realtime_websocket_client_http_client_factory : Codex_json.t;
  realtime_websocket_client_auth : Codex_json.t option;
  realtime_websocket_client_webrtc_sideband_base_url : string;
}

(* codex-api/src/endpoint/realtime_websocket/methods.rs: fn with_http_client_factory *)
let with_http_client_factory ~factory:factory () =
  Codex_provider_surface_semantics.apply ~crate:"codex-api" ~file:"codex-api/src/endpoint/realtime_websocket/methods.rs" ~name:"with_http_client_factory" ~params:[("factory", factory)] ~literals:[] ~numbers:[] ~calls:[]

(* codex-api/src/endpoint/realtime_websocket/methods.rs: fn with_webrtc_sideband_base_url *)
let with_webrtc_sideband_base_url ~base_url:base_url () =
  Codex_provider_surface_semantics.apply ~crate:"codex-api" ~file:"codex-api/src/endpoint/realtime_websocket/methods.rs" ~name:"with_webrtc_sideband_base_url" ~params:[("base_url", base_url)] ~literals:[] ~numbers:[] ~calls:[]

(* codex-api/src/endpoint/realtime_websocket/methods.rs: fn connect_webrtc_sideband *)
let connect_webrtc_sideband ~config:config ~call_id:call_id ~extra_headers:extra_headers ~default_headers:default_headers ~transcript_state:transcript_state () =
  Codex_provider_surface_semantics.apply ~crate:"codex-api" ~file:"codex-api/src/endpoint/realtime_websocket/methods.rs" ~name:"connect_webrtc_sideband" ~params:[("config", config); ("call_id", call_id); ("extra_headers", extra_headers); ("default_headers", default_headers); ("transcript_state", transcript_state)] ~literals:[] ~numbers:[] ~calls:["connect_sideband"]

(* codex-api/src/endpoint/realtime_websocket/methods/sideband.rs: fn from_sideband *)
let from_sideband ~transport:transport ~event_parser:event_parser () =
  Codex_provider_surface_semantics.apply ~crate:"codex-api" ~file:"codex-api/src/endpoint/realtime_websocket/methods/sideband.rs" ~name:"from_sideband" ~params:[("transport", transport); ("event_parser", event_parser)] ~literals:["sideband message too large"; "sideband requires JSON text"] ~numbers:["32"] ~calls:["let"; "bounded"; "channel"; "clone"; "spawn"; "try_recv"; "ok"; "changed"; "close"; "closed"; "recv"; "len"]

(* codex-api/src/endpoint/realtime_websocket/methods/sideband.rs: fn close_sideband_input *)
let close_sideband_input  () =
  Codex_provider_surface_semantics.apply ~crate:"codex-api" ~file:"codex-api/src/endpoint/realtime_websocket/methods/sideband.rs" ~name:"close_sideband_input" ~params:[] ~literals:[] ~numbers:[] ~calls:["send_replace"]

(* codex-api/src/endpoint/realtime_websocket/protocol.rs: type RealtimeWireAdapter *)
type realtime_wire_adapter = Codex_json.t

(* codex-api/src/endpoint/realtime_websocket/protocol.rs: enum RealtimeContextAppendChannel *)
type realtime_context_append_channel =
  | Realtime_context_append_channel_Speakable of Codex_json.t
  | Realtime_context_append_channel_Commentary of Codex_json.t

(* codex-api/src/endpoint/responses.rs: struct ResponsesClient *)
type responses_client = {
  responses_client_session : Codex_json.t;
  responses_client_sse_telemetry : Codex_json.t option;
}

(* codex-api/src/endpoint/responses.rs: struct ResponsesOptions *)
type responses_options = {
  responses_options_session_id : string option;
  responses_options_thread_id : string option;
  responses_options_session_source : Codex_json.t option;
  responses_options_extra_headers : Codex_json.t;
  responses_options_compression : Codex_json.t;
  responses_options_tool_results : Codex_json.t;
  responses_options_turn_state : Codex_json.t option;
}

(* codex-api/src/endpoint/responses.rs: fn stream_request_with_observer *)
let stream_request_with_observer ~request:request ~options:options ~on_encoded:on_encoded () =
  Codex_provider_surface_semantics.apply ~crate:"codex-api" ~file:"codex-api/src/endpoint/responses.rs" ~name:"stream_request_with_observer" ~params:[("request", request); ("options", options); ("on_encoded", on_encoded)] ~literals:["failed to encode responses request: {e}"; "x-client-request-id"; "x-openai-subagent"] ~numbers:[] ~calls:["encode"; "map_err"; "on_encoded"; "shared_bytes"; "insert_header"; "extend"; "build_session_headers"; "subagent_header"; "is_empty"; "from_utf8"; "as_bytes"; "with_tool_results"]

(* codex-api/src/endpoint/responses_websocket.rs: struct ResponsesWebsocketConnection *)
type responses_websocket_connection = {
  responses_websocket_connection_routing_affinity : Codex_json.t option;
  responses_websocket_connection_stream : Codex_json.t;
  responses_websocket_connection_idle_timeout : Codex_json.t;
  responses_websocket_connection_server_reasoning_included : bool;
  responses_websocket_connection_server_model : string option;
  responses_websocket_connection_uses_url_host : bool;
  responses_websocket_connection_telemetry : Codex_json.t option;
}

(* codex-api/src/endpoint/responses_websocket.rs: fn uses_url_host *)
let uses_url_host  () =
  Codex_provider_surface_semantics.apply ~crate:"codex-api" ~file:"codex-api/src/endpoint/responses_websocket.rs" ~name:"uses_url_host" ~params:[] ~literals:[] ~numbers:[] ~calls:[]

(* codex-api/src/endpoint/responses_websocket.rs: fn is_closed *)
let is_closed  () =
  Codex_provider_surface_semantics.apply ~crate:"codex-api" ~file:"codex-api/src/endpoint/responses_websocket.rs" ~name:"is_closed" ~params:[] ~literals:[] ~numbers:[] ~calls:["acquire"; "idle"; "as_ref"; "is_none_or"; "is_finished"]

(* codex-api/src/endpoint/responses_websocket.rs: struct ResponsesWebsocketClient *)
type responses_websocket_client = {
  responses_websocket_client_provider : Codex_json.t;
  responses_websocket_client_auth : Codex_json.t;
}

(* codex-api/src/endpoint/responses_websocket.rs: fn probe_handshake *)
let probe_handshake ~http_client_factory:http_client_factory ~extra_headers:extra_headers ~default_headers:default_headers ~immediate_close_timeout:immediate_close_timeout () =
  Codex_provider_surface_semantics.apply ~crate:"codex-api" ~file:"codex-api/src/endpoint/responses_websocket.rs" ~name:"probe_handshake" ~params:[("http_client_factory", http_client_factory); ("extra_headers", extra_headers); ("default_headers", default_headers); ("immediate_close_timeout", immediate_close_timeout)] ~literals:["failed to build websocket URL: {err}"; "failed to configure websocket TLS: {err}"] ~numbers:[] ~calls:["websocket_url_for_path"; "map_err"; "before_upgrade"; "merge_request_headers"; "apply_auth_headers"; "into"; "new"; "let"; "connect_websocket"; "clone"; "status"; "from_http"]

(* codex-api/src/endpoint/responses_websocket/connector.rs: fn connect_with_connector *)
let connect_with_connector ~connector:connector ~extra_headers:extra_headers ~default_headers:default_headers ~turn_state:turn_state ~telemetry:telemetry () =
  Codex_provider_surface_semantics.apply ~crate:"codex-api" ~file:"codex-api/src/endpoint/responses_websocket/connector.rs" ~name:"connect_with_connector" ~params:[("connector", connector); ("extra_headers", extra_headers); ("default_headers", default_headers); ("turn_state", turn_state); ("telemetry", telemetry)] ~literals:["failed to build websocket URL: {err}"] ~numbers:[] ~calls:["websocket_url_for_path"; "map_err"; "merge_request_headers"; "apply_auth_headers"; "contains_key"; "let"; "connect_websocket"; "new"]

(* codex-api/src/endpoint/responses_websocket_probe.rs: struct ResponsesWebsocketClose *)
type responses_websocket_close = {
  responses_websocket_close_code : string;
  responses_websocket_close_reason : string;
}

(* codex-api/src/endpoint/responses_websocket_probe.rs: enum ResponsesWebsocketProbeFailureStage *)
type responses_websocket_probe_failure_stage =
  | Responses_websocket_probe_failure_stage_Tls of Codex_json.t
  | Responses_websocket_probe_failure_stage_Unknown of Codex_json.t

(* codex-api/src/endpoint/responses_websocket_probe.rs: struct ResponsesWebsocketProbeError *)
type responses_websocket_probe_error = {
  responses_websocket_probe_error_error : Codex_json.t;
  responses_websocket_probe_error_stage : Codex_json.t;
  responses_websocket_probe_error_status : Codex_json.t option;
  responses_websocket_probe_error_headers : Codex_json.t option;
}

(* codex-api/src/endpoint/responses_websocket_probe.rs: fn before_upgrade *)
let before_upgrade ~error:error ~stage:stage () =
  Codex_provider_surface_semantics.apply ~crate:"codex-api" ~file:"codex-api/src/endpoint/responses_websocket_probe.rs" ~name:"before_upgrade" ~params:[("error", error); ("stage", stage)] ~literals:[] ~numbers:[] ~calls:["new"]

(* codex-api/src/endpoint/search.rs: struct SearchClient *)
type search_client = {
  search_client_session : Codex_json.t;
}

(* codex-api/src/endpoint/session.rs: fn with_request_telemetry *)
let with_request_telemetry ~request:request () =
  Codex_provider_surface_semantics.apply ~crate:"codex-api" ~file:"codex-api/src/endpoint/session.rs" ~name:"with_request_telemetry" ~params:[("request", request)] ~literals:[] ~numbers:[] ~calls:[]

(* codex-api/src/endpoint/session.rs: fn stream_encoded_json_with *)
let stream_encoded_json_with ~method_:method_ ~path:path ~extra_headers:extra_headers ~body:body ~configure:configure () =
  Codex_provider_surface_semantics.apply ~crate:"codex-api" ~file:"codex-api/src/endpoint/session.rs" ~name:"stream_encoded_json_with" ~params:[("method_", method_); ("path", path); ("extra_headers", extra_headers); ("body", body); ("configure", configure)] ~literals:[] ~numbers:[] ~calls:["map"; "make_request"; "as_ref"; "configure"; "into_prepared"; "map_err"; "clone"; "run_with_request_telemetry"; "to_policy"; "apply_auth"; "on_dispatch"; "now"]

(* codex-api/src/endpoint/usage.rs: fn get_current_user_usage *)
let get_current_user_usage ~transport:transport ~provider:provider ~auth:auth ~request_url:request_url () =
  Codex_provider_surface_semantics.apply ~crate:"codex-api" ~file:"codex-api/src/endpoint/usage.rs" ~name:"get_current_user_usage" ~params:[("transport", transport); ("provider", provider); ("auth", auth); ("request_url", request_url)] ~literals:["usage/me"; "Invalid monthly usage response from the gateway"] ~numbers:[] ~calls:["new"; "execute_with"; "clone_from"; "decode_usage"; "ok_or_else"; "into"]

(* codex-api/src/error.rs: fn parse_http_provider_error *)
let parse_http_provider_error ~body:body ~status:status () =
  Codex_provider_surface_semantics.apply ~crate:"codex-api" ~file:"codex-api/src/error.rs" ~name:"parse_http_provider_error" ~params:[("body", body); ("status", status)] ~literals:["error"; "response_id"; "daybreak_recovery"; "response"] ~numbers:[] ~calls:["parse_terminal_provider_error"; "get"; "bind_cyber_failure"; "is_some"]

(* codex-api/src/error.rs: fn bind_cyber_failure *)
let bind_cyber_failure ~id:id ~ambiguous:ambiguous () =
  Codex_provider_surface_semantics.apply ~crate:"codex-api" ~file:"codex-api/src/error.rs" ~name:"bind_cyber_failure" ~params:[("id", id); ("ambiguous", ambiguous)] ~literals:[] ~numbers:[] ~calls:["and_then"; "filter"; "trim"; "is_empty"; "map"; "is_some"; "is_none"]

(* codex-api/src/files.rs: struct HostedFileUploadContext *)
type hosted_file_upload_context = {
  hosted_file_upload_context_thread_id : string option;
  hosted_file_upload_context_connector_id : string;
  hosted_file_upload_context_action_name : string;
  hosted_file_upload_context_model : string;
}

(* codex-api/src/files.rs: struct UploadedOpenAiFile *)
type uploaded_open_ai_file = {
  uploaded_open_ai_file_file_id : string;
  uploaded_open_ai_file_uri : string;
  uploaded_open_ai_file_download_url : string;
  uploaded_open_ai_file_file_name : string;
  uploaded_open_ai_file_file_size_bytes : int64;
  uploaded_open_ai_file_mime_type : string option;
}

(* codex-api/src/files.rs: enum OpenAiFileError *)
type open_ai_file_error =
  | Open_ai_file_error_ReadContents of Codex_json.t
  | Open_ai_file_error_Auth of Codex_json.t
  | Open_ai_file_error_FileTooLarge of Codex_json.t
  | Open_ai_file_error_Request of Codex_json.t
  | Open_ai_file_error_BlobUploadRequest of Codex_json.t
  | Open_ai_file_error_BlobUploadStatus of Codex_json.t
  | Open_ai_file_error_UnexpectedStatus of Codex_json.t
  | Open_ai_file_error_Decode of Codex_json.t
  | Open_ai_file_error_UploadNotReady of Codex_json.t
  | Open_ai_file_error_UploadFailed of Codex_json.t

(* codex-api/src/images.rs: struct ImageEditRequest *)
type image_edit_request = {
  image_edit_request_images : Codex_json.t list;
  image_edit_request_prompt : string;
  image_edit_request_output : Codex_json.t option;
  image_edit_request_background : Codex_json.t option;
  image_edit_request_model : string;
  image_edit_request_n : int64 option;
  image_edit_request_quality : Codex_json.t option;
  image_edit_request_size : string option;
}

(* codex-api/src/images.rs: enum ImageOutput *)
type image_output =
  | Image_output_Gif of Codex_json.t

(* codex-api/src/requests/headers.rs: fn insert_header *)
let insert_header ~headers:headers ~name:name ~value:value () =
  match (Codex_provider_shallow_semantics.string_of_json name, Codex_provider_shallow_semantics.string_of_json value) with
  | Some name, Some value ->
      Codex_provider_shallow_semantics.headers_to_json
        (Codex_provider_shallow_semantics.insert_header (Codex_provider_shallow_semantics.headers_of_json headers) ~name ~value)
  | _ -> headers

(* codex-api/src/search.rs: fn search_mcp_resource_action *)
let search_mcp_resource_action ~uri:uri () =
  match Codex_provider_shallow_semantics.string_of_json uri with
  | Some uri -> (
      match Codex_provider_shallow_semantics.search_mcp_resource_action uri with
      | Some action -> Codex_json.str action
      | None -> Codex_json.Null)
  | None -> Codex_json.Null

(* codex-api/src/search.rs: struct SearchMcpSettings *)
type search_mcp_settings = {
  search_mcp_settings_allowed_domains : string list option;
  search_mcp_settings_ephemeral : bool;
}

(* codex-api/src/search.rs: struct SearchRequest *)
type search_request = {
  search_request_id : string;
  search_request_model : string;
  search_request_reasoning : Codex_json.t option;
  search_request_input : Codex_json.t option;
  search_request_commands : Codex_json.t option;
  search_request_settings : Codex_json.t option;
  search_request_max_output_tokens : int64 option;
}

(* codex-api/src/search.rs: enum SearchInput *)
type search_input =
  | Search_input_Text of Codex_json.t
  | Search_input_Items of Codex_json.t

(* codex-api/src/search.rs: struct SearchCommands *)
type search_commands = {
  search_commands_search_query : Codex_json.t list option;
  search_commands_literature_search_query : Codex_json.t list option;
  search_commands_image_query : Codex_json.t list option;
  search_commands_open_ : Codex_json.t list option;
  search_commands_click : Codex_json.t list option;
  search_commands_find : Codex_json.t list option;
  search_commands_screenshot : Codex_json.t list option;
  search_commands_finance : Codex_json.t list option;
  search_commands_weather : Codex_json.t list option;
  search_commands_sports : Codex_json.t list option;
  search_commands_time : Codex_json.t list option;
  search_commands_response_length : Codex_json.t option;
}

(* codex-api/src/search.rs: struct OpenOperation *)
type open_operation = {
  open_operation_ref_id : string;
  open_operation_lineno : int64 option;
}

(* codex-api/src/search.rs: struct ClickOperation *)
type click_operation = {
  click_operation_ref_id : string;
  click_operation_id : int64;
}

(* codex-api/src/search.rs: struct FindOperation *)
type find_operation = {
  find_operation_ref_id : string;
  find_operation_pattern : string;
}

(* codex-api/src/search.rs: struct ScreenshotOperation *)
type screenshot_operation = {
  screenshot_operation_ref_id : string;
  screenshot_operation_pageno : int64;
}

(* codex-api/src/search.rs: struct FinanceOperation *)
type finance_operation = {
  finance_operation_ticker : string;
  finance_operation_type_ : Codex_json.t;
  finance_operation_market : string option;
}

(* codex-api/src/search.rs: enum FinanceAssetType *)
type finance_asset_type =
  | Finance_asset_type_Equity of Codex_json.t
  | Finance_asset_type_Fund of Codex_json.t
  | Finance_asset_type_Crypto of Codex_json.t
  | Finance_asset_type_Index of Codex_json.t

(* codex-api/src/search.rs: struct WeatherOperation *)
type weather_operation = {
  weather_operation_location : string;
  weather_operation_start : string option;
  weather_operation_duration : int64 option;
}

(* codex-api/src/search.rs: struct SportsOperation *)
type sports_operation = {
  sports_operation_tool : Codex_json.t option;
  sports_operation_fn : Codex_json.t;
  sports_operation_league : Codex_json.t;
  sports_operation_team : string option;
  sports_operation_opponent : string option;
  sports_operation_date_from : string option;
  sports_operation_date_to : string option;
  sports_operation_num_games : int64 option;
  sports_operation_locale : string option;
}

(* codex-api/src/search.rs: enum SportsToolName *)
type sports_tool_name =
  | Sports_tool_name_Sports of Codex_json.t

(* codex-api/src/search.rs: enum SportsFunction *)
type sports_function =
  | Sports_function_Schedule of Codex_json.t
  | Sports_function_Standings of Codex_json.t

(* codex-api/src/search.rs: enum SportsLeague *)
type sports_league =
  | Sports_league_Nba of Codex_json.t
  | Sports_league_Wnba of Codex_json.t
  | Sports_league_Nfl of Codex_json.t
  | Sports_league_Nhl of Codex_json.t
  | Sports_league_Mlb of Codex_json.t
  | Sports_league_Epl of Codex_json.t
  | Sports_league_Ncaamb of Codex_json.t
  | Sports_league_Ncaawb of Codex_json.t
  | Sports_league_Ipl of Codex_json.t

(* codex-api/src/search.rs: struct TimeOperation *)
type time_operation = {
  time_operation_utc_offset : string;
}

(* codex-api/src/search.rs: enum SearchResponseLength *)
type search_response_length =
  | Search_response_length_Short of Codex_json.t
  | Search_response_length_Medium of Codex_json.t
  | Search_response_length_Long of Codex_json.t

(* codex-api/src/search.rs: struct SearchSettings *)
type search_settings = {
  search_settings_user_location : Codex_json.t option;
  search_settings_search_context_size : Codex_json.t option;
  search_settings_filters : Codex_json.t option;
  search_settings_image_settings : Codex_json.t option;
  search_settings_allowed_callers : Codex_json.t list option;
  search_settings_external_web_access : Codex_json.t option;
}

(* codex-api/src/search.rs: struct ApproximateLocation *)
type approximate_location = {
  approximate_location_type_ : Codex_json.t;
  approximate_location_country : string option;
  approximate_location_region : string option;
  approximate_location_city : string option;
  approximate_location_timezone : string option;
}

(* codex-api/src/search.rs: enum LocationType *)
type location_type =
  | Location_type_Approximate of Codex_json.t

(* codex-api/src/search.rs: struct SearchFilters *)
type search_filters = {
  search_filters_allowed_domains : string list option;
  search_filters_blocked_domains : string list option;
}

(* codex-api/src/search.rs: struct SearchImageSettings *)
type search_image_settings = {
  search_image_settings_max_results : int64 option;
  search_image_settings_caption : bool option;
}

(* codex-api/src/search.rs: enum AllowedCaller *)
type allowed_caller =
  | Allowed_caller_Direct of Codex_json.t
  | Allowed_caller_Shell of Codex_json.t
  | Allowed_caller_CodeInterpreter of Codex_json.t

(* codex-api/src/search.rs: struct SearchResponse *)
type search_response = {
  search_response_encrypted_output : string option;
  search_response_output : string;
  search_response_results : Codex_json.t list option;
}

(* codex-api/src/sse/cyber_refusal.rs: fn take_pending *)
let take_pending  () =
  Codex_provider_surface_semantics.apply ~crate:"codex-api" ~file:"codex-api/src/sse/cyber_refusal.rs" ~name:"take_pending" ~params:[] ~literals:[] ~numbers:[] ~calls:["take"; "map"]

(* codex-api/src/sse/cyber_refusal.rs: fn handle_error *)
let handle_error ~error:error ~advisory:advisory () =
  Codex_provider_surface_semantics.apply ~crate:"codex-api" ~file:"codex-api/src/sse/cyber_refusal.rs" ~name:"handle_error" ~params:[("error", error); ("advisory", advisory)] ~literals:[] ~numbers:["3"] ~calls:["is_some"; "default"; "take_pending"; "is_none"; "take"; "new"; "now"; "from_secs"]

(* codex-api/src/sse/responses.rs: enum ResponsesEventError *)
type responses_event_error =
  | Responses_event_error_Api of Codex_json.t

(* codex-api/src/sse/responses.rs: fn into_api_error *)
let into_api_error  () =
  Codex_provider_surface_semantics.apply ~crate:"codex-api" ~file:"codex-api/src/sse/responses.rs" ~name:"into_api_error" ~params:[] ~literals:[] ~numbers:[] ~calls:[]

(* codex-api/src/telemetry.rs: trait WithStatus *)
let with_status_methods = [ "status" ]
type with_status = { with_status_call : string -> Codex_json.t -> Codex_json.t }

(* codex-api/src/telemetry.rs: fn run_with_request_telemetry *)
let run_with_request_telemetry ~policy:policy ~telemetry:telemetry ~make_request:make_request () =
  Codex_provider_surface_semantics.apply ~crate:"codex-api" ~file:"codex-api/src/telemetry.rs" ~name:"run_with_request_telemetry" ~params:[("policy", policy); ("telemetry", telemetry); ("make_request", make_request)] ~literals:[] ~numbers:[] ~calls:["run_with_retry"; "clone"; "now"; "send"; "as_ref"; "let"; "status"; "http_status"; "on_request"; "elapsed"]

(* codex-client/src/sse.rs: fn sse_stream *)
let sse_stream ~stream:stream ~idle_timeout:idle_timeout ~tx:tx () =
  Codex_provider_surface_semantics.apply ~crate:"codex-client" ~file:"codex-client/src/sse.rs" ~name:"sse_stream" ~params:[("stream", stream); ("idle_timeout", idle_timeout); ("tx", tx)] ~literals:["stream closed before completion"] ~numbers:[] ~calls:["spawn"; "map"; "map_err"; "to_string"; "eventsource"; "timeout"; "next"; "send"; "clone"; "is_err"; "into"]

let codex_provider_surface_api_registry = [
  ("codex-api", "codex-api/src/auth.rs", "type", "AuthProviderFuture", "auth_provider_future");
  ("codex-api", "codex-api/src/auth.rs", "type", "AuthHeadersFuture", "auth_headers_future");
  ("codex-api", "codex-api/src/auth.rs", "type", "AuthRefreshFuture", "auth_refresh_future");
  ("codex-api", "codex-api/src/auth.rs", "type", "SharedAuthProvider", "shared_auth_provider");
  ("codex-api", "codex-api/src/endpoint/images.rs", "struct", "ImagesClient", "images_client");
  ("codex-api", "codex-api/src/endpoint/images.rs", "struct", "ImageRequestError", "image_request_error");
  ("codex-api", "codex-api/src/endpoint/images.rs", "fn", "into_parts", "into_parts");
  ("codex-api", "codex-api/src/endpoint/images.rs", "fn", "with_telemetry", "with_telemetry");
  ("codex-api", "codex-api/src/endpoint/memories.rs", "struct", "MemoriesClient", "memories_client");
  ("codex-api", "codex-api/src/endpoint/memories.rs", "fn", "summarize_input", "summarize_input");
  ("codex-api", "codex-api/src/endpoint/models.rs", "fn", "list_models_raw", "list_models_raw");
  ("codex-api", "codex-api/src/endpoint/realtime_call.rs", "struct", "RealtimeCallClient", "realtime_call_client");
  ("codex-api", "codex-api/src/endpoint/realtime_call.rs", "struct", "RealtimeCallResponse", "realtime_call_response");
  ("codex-api", "codex-api/src/endpoint/realtime_call.rs", "fn", "create_with_session", "create_with_session");
  ("codex-api", "codex-api/src/endpoint/realtime_call.rs", "fn", "create_with_headers", "create_with_headers");
  ("codex-api", "codex-api/src/endpoint/realtime_call.rs", "fn", "create_with_session_and_headers", "create_with_session_and_headers");
  ("codex-api", "codex-api/src/endpoint/realtime_websocket/methods.rs", "struct", "RealtimeWebsocketConnection", "realtime_websocket_connection");
  ("codex-api", "codex-api/src/endpoint/realtime_websocket/methods.rs", "struct", "RealtimeWebsocketWriter", "realtime_websocket_writer");
  ("codex-api", "codex-api/src/endpoint/realtime_websocket/methods.rs", "struct", "RealtimeWebsocketEvents", "realtime_websocket_events");
  ("codex-api", "codex-api/src/endpoint/realtime_websocket/methods.rs", "struct", "RealtimeTranscriptState", "realtime_transcript_state");
  ("codex-api", "codex-api/src/endpoint/realtime_websocket/methods.rs", "fn", "send_session_history", "send_session_history");
  ("codex-api", "codex-api/src/endpoint/realtime_websocket/methods.rs", "fn", "send_audio_frame", "send_audio_frame");
  ("codex-api", "codex-api/src/endpoint/realtime_websocket/methods.rs", "fn", "send_conversation_item_create", "send_conversation_item_create");
  ("codex-api", "codex-api/src/endpoint/realtime_websocket/methods.rs", "fn", "send_conversation_function_call_output", "send_conversation_function_call_output");
  ("codex-api", "codex-api/src/endpoint/realtime_websocket/methods.rs", "fn", "next_event", "next_event");
  ("codex-api", "codex-api/src/endpoint/realtime_websocket/methods.rs", "fn", "with_context_append_channel", "with_context_append_channel");
  ("codex-api", "codex-api/src/endpoint/realtime_websocket/methods.rs", "fn", "send_conversation_handoff_append", "send_conversation_handoff_append");
  ("codex-api", "codex-api/src/endpoint/realtime_websocket/methods.rs", "fn", "send_standalone_handoff", "send_standalone_handoff");
  ("codex-api", "codex-api/src/endpoint/realtime_websocket/methods.rs", "fn", "send_response_create", "send_response_create");
  ("codex-api", "codex-api/src/endpoint/realtime_websocket/methods.rs", "fn", "send_session_update", "send_session_update");
  ("codex-api", "codex-api/src/endpoint/realtime_websocket/methods.rs", "fn", "close_transport", "close_transport");
  ("codex-api", "codex-api/src/endpoint/realtime_websocket/methods.rs", "fn", "send_payload", "send_payload");
  ("codex-api", "codex-api/src/endpoint/realtime_websocket/methods.rs", "fn", "take_transcript_tail", "take_transcript_tail");
  ("codex-api", "codex-api/src/endpoint/realtime_websocket/methods.rs", "fn", "take_completed_transcript", "take_completed_transcript");
  ("codex-api", "codex-api/src/endpoint/realtime_websocket/methods.rs", "struct", "RealtimeWebsocketClient", "realtime_websocket_client");
  ("codex-api", "codex-api/src/endpoint/realtime_websocket/methods.rs", "fn", "with_http_client_factory", "with_http_client_factory");
  ("codex-api", "codex-api/src/endpoint/realtime_websocket/methods.rs", "fn", "with_webrtc_sideband_base_url", "with_webrtc_sideband_base_url");
  ("codex-api", "codex-api/src/endpoint/realtime_websocket/methods.rs", "fn", "connect_webrtc_sideband", "connect_webrtc_sideband");
  ("codex-api", "codex-api/src/endpoint/realtime_websocket/methods/sideband.rs", "fn", "from_sideband", "from_sideband");
  ("codex-api", "codex-api/src/endpoint/realtime_websocket/methods/sideband.rs", "fn", "close_sideband_input", "close_sideband_input");
  ("codex-api", "codex-api/src/endpoint/realtime_websocket/protocol.rs", "type", "RealtimeWireAdapter", "realtime_wire_adapter");
  ("codex-api", "codex-api/src/endpoint/realtime_websocket/protocol.rs", "enum", "RealtimeContextAppendChannel", "realtime_context_append_channel");
  ("codex-api", "codex-api/src/endpoint/responses.rs", "struct", "ResponsesClient", "responses_client");
  ("codex-api", "codex-api/src/endpoint/responses.rs", "struct", "ResponsesOptions", "responses_options");
  ("codex-api", "codex-api/src/endpoint/responses.rs", "fn", "stream_request_with_observer", "stream_request_with_observer");
  ("codex-api", "codex-api/src/endpoint/responses_websocket.rs", "struct", "ResponsesWebsocketConnection", "responses_websocket_connection");
  ("codex-api", "codex-api/src/endpoint/responses_websocket.rs", "fn", "uses_url_host", "uses_url_host");
  ("codex-api", "codex-api/src/endpoint/responses_websocket.rs", "fn", "is_closed", "is_closed");
  ("codex-api", "codex-api/src/endpoint/responses_websocket.rs", "struct", "ResponsesWebsocketClient", "responses_websocket_client");
  ("codex-api", "codex-api/src/endpoint/responses_websocket.rs", "fn", "probe_handshake", "probe_handshake");
  ("codex-api", "codex-api/src/endpoint/responses_websocket/connector.rs", "fn", "connect_with_connector", "connect_with_connector");
  ("codex-api", "codex-api/src/endpoint/responses_websocket_probe.rs", "struct", "ResponsesWebsocketClose", "responses_websocket_close");
  ("codex-api", "codex-api/src/endpoint/responses_websocket_probe.rs", "enum", "ResponsesWebsocketProbeFailureStage", "responses_websocket_probe_failure_stage");
  ("codex-api", "codex-api/src/endpoint/responses_websocket_probe.rs", "struct", "ResponsesWebsocketProbeError", "responses_websocket_probe_error");
  ("codex-api", "codex-api/src/endpoint/responses_websocket_probe.rs", "fn", "before_upgrade", "before_upgrade");
  ("codex-api", "codex-api/src/endpoint/search.rs", "struct", "SearchClient", "search_client");
  ("codex-api", "codex-api/src/endpoint/session.rs", "fn", "with_request_telemetry", "with_request_telemetry");
  ("codex-api", "codex-api/src/endpoint/session.rs", "fn", "stream_encoded_json_with", "stream_encoded_json_with");
  ("codex-api", "codex-api/src/endpoint/usage.rs", "fn", "get_current_user_usage", "get_current_user_usage");
  ("codex-api", "codex-api/src/error.rs", "fn", "parse_http_provider_error", "parse_http_provider_error");
  ("codex-api", "codex-api/src/error.rs", "fn", "bind_cyber_failure", "bind_cyber_failure");
  ("codex-api", "codex-api/src/files.rs", "struct", "HostedFileUploadContext", "hosted_file_upload_context");
  ("codex-api", "codex-api/src/files.rs", "struct", "UploadedOpenAiFile", "uploaded_open_ai_file");
  ("codex-api", "codex-api/src/files.rs", "enum", "OpenAiFileError", "open_ai_file_error");
  ("codex-api", "codex-api/src/images.rs", "struct", "ImageEditRequest", "image_edit_request");
  ("codex-api", "codex-api/src/images.rs", "enum", "ImageOutput", "image_output");
  ("codex-api", "codex-api/src/requests/headers.rs", "fn", "insert_header", "insert_header");
  ("codex-api", "codex-api/src/search.rs", "fn", "search_mcp_resource_action", "search_mcp_resource_action");
  ("codex-api", "codex-api/src/search.rs", "struct", "SearchMcpSettings", "search_mcp_settings");
  ("codex-api", "codex-api/src/search.rs", "struct", "SearchRequest", "search_request");
  ("codex-api", "codex-api/src/search.rs", "enum", "SearchInput", "search_input");
  ("codex-api", "codex-api/src/search.rs", "struct", "SearchCommands", "search_commands");
  ("codex-api", "codex-api/src/search.rs", "struct", "OpenOperation", "open_operation");
  ("codex-api", "codex-api/src/search.rs", "struct", "ClickOperation", "click_operation");
  ("codex-api", "codex-api/src/search.rs", "struct", "FindOperation", "find_operation");
  ("codex-api", "codex-api/src/search.rs", "struct", "ScreenshotOperation", "screenshot_operation");
  ("codex-api", "codex-api/src/search.rs", "struct", "FinanceOperation", "finance_operation");
  ("codex-api", "codex-api/src/search.rs", "enum", "FinanceAssetType", "finance_asset_type");
  ("codex-api", "codex-api/src/search.rs", "struct", "WeatherOperation", "weather_operation");
  ("codex-api", "codex-api/src/search.rs", "struct", "SportsOperation", "sports_operation");
  ("codex-api", "codex-api/src/search.rs", "enum", "SportsToolName", "sports_tool_name");
  ("codex-api", "codex-api/src/search.rs", "enum", "SportsFunction", "sports_function");
  ("codex-api", "codex-api/src/search.rs", "enum", "SportsLeague", "sports_league");
  ("codex-api", "codex-api/src/search.rs", "struct", "TimeOperation", "time_operation");
  ("codex-api", "codex-api/src/search.rs", "enum", "SearchResponseLength", "search_response_length");
  ("codex-api", "codex-api/src/search.rs", "struct", "SearchSettings", "search_settings");
  ("codex-api", "codex-api/src/search.rs", "struct", "ApproximateLocation", "approximate_location");
  ("codex-api", "codex-api/src/search.rs", "enum", "LocationType", "location_type");
  ("codex-api", "codex-api/src/search.rs", "struct", "SearchFilters", "search_filters");
  ("codex-api", "codex-api/src/search.rs", "struct", "SearchImageSettings", "search_image_settings");
  ("codex-api", "codex-api/src/search.rs", "enum", "AllowedCaller", "allowed_caller");
  ("codex-api", "codex-api/src/search.rs", "struct", "SearchResponse", "search_response");
  ("codex-api", "codex-api/src/sse/cyber_refusal.rs", "fn", "take_pending", "take_pending");
  ("codex-api", "codex-api/src/sse/cyber_refusal.rs", "fn", "handle_error", "handle_error");
  ("codex-api", "codex-api/src/sse/responses.rs", "enum", "ResponsesEventError", "responses_event_error");
  ("codex-api", "codex-api/src/sse/responses.rs", "fn", "into_api_error", "into_api_error");
  ("codex-api", "codex-api/src/telemetry.rs", "trait", "WithStatus", "with_status");
  ("codex-api", "codex-api/src/telemetry.rs", "fn", "run_with_request_telemetry", "run_with_request_telemetry");
  ("codex-client", "codex-client/src/sse.rs", "fn", "sse_stream", "sse_stream");
]
let codex_provider_surface_api_registry_count = 99
